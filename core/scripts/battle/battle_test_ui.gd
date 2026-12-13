extends Control

## 戦闘シーン (battle_test_scene.tscn) の UI 構築・操作を制御するスクリプト。
## ターン制 / ATB モード、スキル発動、バフ/デバフの適用と残りターン表示を管理する。

## イベントバトル完了時にマップ側へ結果を返すシグナル ("win" | "escape" | "lose")
signal event_battle_finished(outcome: String)

## 単体テスト起動時は自動でテスト戦闘を開始（マップ内オーバーレイ時は false にする）
@export var auto_start_test_battle: bool = true

@onready var controller: BattleSceneController = $BattleSceneController
@onready var mode_label: Label = $MarginContainer/RootVBox/HeaderBar/ModeLabel
@onready var restart_button: Button = $MarginContainer/RootVBox/HeaderBar/RestartButton
@onready var back_to_title_button: Button = $MarginContainer/RootVBox/HeaderBar/BackToTitleButton
@onready var timeline_label: Label = $MarginContainer/RootVBox/TimelineBar/TimelineLabel

@onready var party_list: VBoxContainer = $MarginContainer/RootVBox/BattleArea/PartyColumn/PartyScroll/PartyList
@onready var enemy_list: VBoxContainer = $MarginContainer/RootVBox/BattleArea/EnemyColumn/EnemyScroll/EnemyList

@onready var bottom_area: HBoxContainer = $MarginContainer/RootVBox/BottomArea
@onready var command_panel: PanelContainer = $MarginContainer/RootVBox/BottomArea/CommandPanel
@onready var actor_prompt_label: Label = $MarginContainer/RootVBox/BottomArea/CommandPanel/CommandVBox/ActorPromptLabel
@onready var command_scroll: ScrollContainer = $MarginContainer/RootVBox/BottomArea/CommandPanel/CommandVBox/CommandScroll
@onready var command_buttons_box: HFlowContainer = $MarginContainer/RootVBox/BottomArea/CommandPanel/CommandVBox/CommandScroll/CommandButtons
@onready var battle_log: RichTextLabel = $MarginContainer/RootVBox/BottomArea/LogPanel/BattleLog

var _active_player_id: int = -1
var _active_player_state: BattlerState = null
var _selected_enemy_id: int = -1
var _selected_ally_id: int = -1
var _command_menu_mode: String = "main" # "main" | "skill" | "item"

# テスト戦闘条件設定 UI 用状態
var _test_setup_button: Button = null
var _test_setup_overlay: PanelContainer = null
var _test_troop_opt: OptionButton = null
var _test_troop_preview_lbl: Label = null
var _test_ally_rows: Array[Dictionary] = []
var _test_setup_error_lbl: Label = null
var _test_troop_entries: Array[Dictionary] = []
var _has_test_config: bool = false
var _saved_test_config: Dictionary = {} # { "troop_id": String, "allies": Array[{ "battler_id", "level", "equips": Dictionary }] }

# イベントバトル連携用状態
var _is_event_battle: bool = false
var _event_session: MapRuntimeSession = null
var _event_can_escape: bool = true
var _event_continue_on_lose: bool = false
var _pending_event_outcome: String = ""
var _battle_audio_config: Dictionary = {}
var _battle_audio_seq_id: int = 0

# バトラーID -> カード内 UI 参照の辞書（ATB 毎フレーム更新を軽量化するためキャッシュ）
var _battler_cards: Dictionary = {}


func _ready() -> void:
	restart_button.pressed.connect(_on_restart_pressed)
	if back_to_title_button != null:
		back_to_title_button.pressed.connect(_on_back_to_title_pressed)

	controller.player_command_opened.connect(_on_player_command_opened)
	controller.battle_ui_refresh_requested.connect(_refresh_all_ui)
	controller.atb_bars_updated.connect(_on_atb_bars_updated)
	controller.battle_log_emitted.connect(_append_log)
	controller.battle_finished.connect(_on_battle_finished)
	controller.reward_gold_earned.connect(_on_reward_gold_earned)
	controller.party_resources_changed.connect(_on_party_resources_changed)
	controller.runtime_int_vars_changed.connect(_on_runtime_int_vars_changed)

	if auto_start_test_battle:
		controller.battle_manager.can_escape = true
		_setup_test_config_header_button()
		_open_test_setup_overlay(false)


## マップのイベントコマンド「バトルの実行」から呼び出されるエントリポイント
func start_event_battle(
		session: MapRuntimeSession,
		enemy_ids: PackedStringArray,
		can_escape: bool,
		continue_on_lose: bool,
		audio_config: Dictionary = {}) -> void:
	_is_event_battle = true
	_event_session = session
	_event_can_escape = can_escape
	_event_continue_on_lose = continue_on_lose
	_pending_event_outcome = ""
	_battle_audio_config = audio_config.duplicate(true)
	_battle_audio_seq_id += 1
	_active_player_id = -1
	_active_player_state = null
	_selected_enemy_id = -1
	_selected_ally_id = -1
	_command_menu_mode = "main"
	_clear_command_buttons()
	actor_prompt_label.text = "待機中..."
	battle_log.clear()

	if restart_button != null:
		restart_button.visible = false
	if _test_setup_button != null:
		_test_setup_button.visible = false
	if _test_setup_overlay != null:
		_test_setup_overlay.visible = false
	if back_to_title_button != null:
		back_to_title_button.visible = false

	visible = true
	_play_battle_start_bgm()
	var max_enemies := int(audio_config.get("max_enemy_count", EnemyTroopData.MAX_TROOP_ENEMIES))
	var esc_rate := float(audio_config.get("escape_success_rate", 1.0))
	var esc_lv_affected := bool(audio_config.get("escape_affected_by_enemy_level", false))
	controller.start_event_encounter(session.party, enemy_ids, can_escape, session, max_enemies, esc_rate, esc_lv_affected)
	_refresh_all_ui()


func _on_reward_gold_earned(total_gold: int) -> void:
	if _is_event_battle and _event_session != null and total_gold > 0:
		_event_session.add_gold(total_gold)


func _on_party_resources_changed(gold_delta: int, consumed_items: Dictionary) -> void:
	if not _is_event_battle or _event_session == null:
		return
	if gold_delta != 0:
		_event_session.add_gold(gold_delta)
	for item_id in consumed_items.keys():
		var cnt := int(consumed_items[item_id])
		if cnt > 0:
			_event_session.add_item(str(item_id), -cnt)


func _on_runtime_int_vars_changed(var_key: String, delta: int) -> void:
	if not _is_event_battle or _event_session == null or var_key.is_empty() or delta == 0:
		return
	_event_session.set_int_var(var_key, _event_session.get_int_var(var_key) + delta)


func _on_restart_pressed() -> void:
	if not _has_test_config:
		_open_test_setup_overlay(false)
		return
	_launch_configured_test_battle()


func _on_back_to_title_pressed() -> void:
	_battle_audio_seq_id += 1
	AudioManager.stop_all_audio()
	get_tree().change_scene_to_file(BuildMode.get_entry_scene_path())


func _on_player_command_opened(actor_id: int, actor_state: BattlerState) -> void:
	_active_player_id = actor_id
	_active_player_state = actor_state
	_command_menu_mode = "main"
	_ensure_valid_targets()
	_rebuild_command_buttons()
	_refresh_all_ui()


func _on_battle_finished(result_state: int) -> void:
	_active_player_id = -1
	_active_player_state = null
	_command_menu_mode = "main"
	_clear_command_buttons()

	if _is_event_battle:
		# パーティの習得スキル（レベルアップ反映分含む）を再同期
		if _event_session != null:
			for m: BattlerState in _event_session.party:
				if m != null:
					_event_session.refresh_member_skills(m, false)

		if result_state == BattleManager.BATTLE_STATE_VICTORY:
			_pending_event_outcome = "win"
			actor_prompt_label.text = "戦闘に勝利しました！「続ける」でイベントへ戻ります。"
			_battle_audio_seq_id += 1
			_play_victory_audio_sequence(_battle_audio_seq_id)
		elif result_state == BattleManager.BATTLE_STATE_ESCAPED:
			_pending_event_outcome = "escape"
			actor_prompt_label.text = "戦闘から逃げ出しました！「続ける」でイベントへ戻ります。"
			_battle_audio_seq_id += 1
			AudioManager.stop_bgm()
		else:
			_pending_event_outcome = "lose"
			_battle_audio_seq_id += 1
			AudioManager.stop_bgm()
			if _event_continue_on_lose:
				actor_prompt_label.text = "戦闘に敗北しました……「続ける」でイベントを続行します。"
			else:
				actor_prompt_label.text = "全滅してしまった……「ゲームオーバーへ」を押してください。"

		var cont_btn := Button.new()
		cont_btn.custom_minimum_size = Vector2(220, 44)
		cont_btn.text = "ゲームオーバーへ" if (_pending_event_outcome == "lose" and not _event_continue_on_lose) else "続ける（マップへ戻る）"
		cont_btn.pressed.connect(_finish_event_battle_overlay)
		command_buttons_box.add_child(cont_btn)
		cont_btn.grab_focus()
		return

	if result_state == BattleManager.BATTLE_STATE_VICTORY:
		_battle_audio_seq_id += 1
		_play_victory_audio_sequence(_battle_audio_seq_id)
	else:
		_battle_audio_seq_id += 1
		AudioManager.stop_bgm()
	actor_prompt_label.text = "戦闘終了（右上の「再戦」ボタンで再テストできます）"


func _finish_event_battle_overlay() -> void:
	if not _is_event_battle:
		return
	_battle_audio_seq_id += 1
	AudioManager.stop_me(false)
	var outcome := _pending_event_outcome if not _pending_event_outcome.is_empty() else "win"
	_is_event_battle = false
	_pending_event_outcome = ""
	_active_player_id = -1
	_active_player_state = null
	_command_menu_mode = "main"
	_clear_command_buttons()
	actor_prompt_label.text = "待機中..."
	visible = false
	if controller != null and controller.battle_manager != null:
		controller.battle_manager.reset_battle()
	event_battle_finished.emit(outcome)


func _start_test_battle_audio() -> void:
	AudioManager.invalidate_database_caches()
	var sys_db: GameSystemDatabase = controller.battle_manager.game_system_database if (controller != null and controller.battle_manager != null) else null
	if sys_db == null:
		sys_db = DatabaseStorage.load_database(DatabaseStorage.SYSTEM_DB_FILE) as GameSystemDatabase
	_battle_audio_config = {
		"battle_bgm_id": sys_db.battle_bgm_id if sys_db != null else "",
		"victory_me_id": sys_db.victory_me_id if sys_db != null else "",
		"victory_bgm_id": sys_db.victory_bgm_id if sys_db != null else "",
	}
	_battle_audio_seq_id += 1
	_play_battle_start_bgm()


func _play_battle_start_bgm() -> void:
	var b_bgm := str(_battle_audio_config.get("battle_bgm_id", "")).strip_edges()
	var bgm_db: AudioDatabase = _event_session.bgm_db if _event_session != null else null
	if b_bgm.is_empty() or b_bgm == AudioManager.NONE_AUDIO_ID:
		AudioManager.stop_bgm()
	else:
		AudioManager.play_bgm(b_bgm, true, bgm_db)


func _play_victory_audio_sequence(seq_id: int) -> void:
	AudioManager.stop_me(false)
	AudioManager.stop_bgm()
	var v_me := str(_battle_audio_config.get("victory_me_id", "")).strip_edges()
	var v_bgm := str(_battle_audio_config.get("victory_bgm_id", "")).strip_edges()
	var me_db: AudioDatabase = _event_session.me_db if _event_session != null else null
	var bgm_db: AudioDatabase = _event_session.bgm_db if _event_session != null else null

	if not v_me.is_empty() and v_me != AudioManager.NONE_AUDIO_ID:
		await AudioManager.play_me_and_wait(v_me, false, me_db)
	if seq_id != _battle_audio_seq_id:
		return
	if not v_bgm.is_empty() and v_bgm == AudioManager.NONE_AUDIO_ID:
		return
	if not v_bgm.is_empty():
		AudioManager.play_bgm(v_bgm, true, bgm_db)


func _ensure_valid_targets() -> void:
	var bm: BattleManager = controller.battle_manager
	if bm == null:
		return

	var alive_enemies: PackedInt32Array = bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)
	if not alive_enemies.has(_selected_enemy_id):
		_selected_enemy_id = alive_enemies[0] if not alive_enemies.is_empty() else -1

	var alive_allies: PackedInt32Array = bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_PLAYER)
	if not alive_allies.has(_selected_ally_id):
		_selected_ally_id = alive_allies[0] if not alive_allies.is_empty() else -1


func _refresh_all_ui() -> void:
	var bm: BattleManager = controller.battle_manager
	if bm == null:
		return

	var is_atb := (bm.battle_mode == BattleManager.BATTLE_MODE_ATB)
	if BuildMode.is_player_runtime_build():
		# プレイヤー用ランタイムビルド時は現在モード（ATB/ターン）および「ゲームシステムDB設定」表示を削除
		mode_label.text = "ターン: %d" % bm.get_turn_number()
	else:
		mode_label.text = "現在モード: %s（ゲームシステムDB設定） | ターン: %d" % [
			"ATB（入力中ゲージ停止）" if is_atb else "ターン制",
			bm.get_turn_number(),
		]

	_ensure_valid_targets()
	_rebuild_battler_cards()
	_refresh_timeline_preview()


func _rebuild_battler_cards() -> void:
	for child in party_list.get_children():
		child.queue_free()
	for child in enemy_list.get_children():
		child.queue_free()
	_battler_cards.clear()

	var bm: BattleManager = controller.battle_manager
	if bm == null:
		return

	var states: Array[BattlerState] = bm.get_all_battler_states()
	for state in states:
		if state == null:
			continue
		var card := _create_battler_card(state)
		if state.get_team() == BattleManager.BATTLE_TEAM_PLAYER:
			party_list.add_child(card)
		else:
			enemy_list.add_child(card)


func _create_battler_card(state: BattlerState) -> PanelContainer:
	var id := state.get_instance_id()
	var is_active := (id == controller.battle_manager.get_active_actor_id())
	var is_selected_target := (id == _selected_enemy_id or id == _selected_ally_id)

	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.14, 0.17, 0.24) if state.is_alive() else Color(0.12, 0.12, 0.14, 0.65)
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.corner_radius_top_left = 6
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_left = 6
	style.corner_radius_bottom_right = 6
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 8
	style.content_margin_bottom = 8

	if is_active:
		style.border_color = Color(0.98, 0.80, 0.25)
	elif is_selected_target:
		style.border_color = Color(0.28, 0.78, 0.98)
	else:
		style.border_color = Color(0.28, 0.33, 0.42)
	panel.add_theme_stylebox_override("panel", style)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	panel.add_child(vbox)

	# 1行目: 名前・状態タグ・ターゲット選択ボタン
	var top_row := HBoxContainer.new()
	vbox.add_child(top_row)

	var status_tag := ""
	if state.is_escaped():
		status_tag = " [逃走]"
	elif not state.is_alive():
		status_tag = " [戦闘不能]"
	elif state.get_is_guarding():
		status_tag = " [防御中]"
	if is_active:
		status_tag += " ★行動中"

	var exp_text := ""
	if state.is_ally_character():
		exp_text = " (EXP:%d/%d)" % [state.get_experience(), state.get_required_exp_for_next_level()]

	var name_label := Label.new()
	name_label.text = "%s Lv.%d%s%s" % [state.get_display_name(), state.get_level(), exp_text, status_tag]
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(name_label)

	var select_btn := Button.new()
	select_btn.text = "対象中" if is_selected_target else "対象選択"
	# 味方は蘇生スキル対象にできるよう戦闘不能でも選択可能にする
	select_btn.disabled = (not state.is_alive()) and (state.get_team() == BattleManager.BATTLE_TEAM_ENEMY)
	select_btn.pressed.connect(_on_select_target.bind(id, state.get_team()))
	top_row.add_child(select_btn)

	# 2行目: HP / MP / TP バー
	var hp_bar := _create_stat_bar("HP", state.get_current_hp(), state.get_max_hp(), Color(0.20, 0.75, 0.45))
	vbox.add_child(hp_bar)

	var mp_bar := _create_stat_bar("MP", state.get_current_mp(), state.get_max_mp(), Color(0.25, 0.55, 0.95))
	vbox.add_child(mp_bar)

	# 現在TPは小数点1桁まで表示
	var tp_bar := _create_float_stat_bar("TP", state.get_current_tp(), state.get_max_tp(), Color(0.95, 0.62, 0.18))
	vbox.add_child(tp_bar)

	# 3行目: ATB ゲージ
	var atb_row := HBoxContainer.new()
	vbox.add_child(atb_row)
	var atb_label := Label.new()
	atb_label.text = "ATB"
	atb_label.custom_minimum_size = Vector2(34, 0)
	atb_row.add_child(atb_label)

	var atb_bar := ProgressBar.new()
	atb_bar.min_value = 0.0
	atb_bar.max_value = 1.0
	atb_bar.value = state.get_atb_ratio()
	atb_bar.show_percentage = true
	atb_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	atb_bar.custom_minimum_size = Vector2(0, 18)
	atb_row.add_child(atb_bar)

	# 4行目: 実効ステータス・物理限定4率・各種効果率・バフ/デバフ一覧
	var stats_label := Label.new()
	stats_label.text = "ATK:%d DEF:%d MAT:%d MDF:%d AGI:%d Pri:%d | 命:%.0f%% 避:%.0f%% 会:%.0f%% 盾:%.0f%%" % [
		state.get_effective_attack(),
		state.get_effective_defense(),
		state.get_effective_magic_attack(),
		state.get_effective_magic_defense(),
		state.get_effective_agility(),
		state.get_effective_action_priority(),
		state.get_effective_hit_rate() * 100.0,
		state.get_effective_evasion_rate() * 100.0,
		state.get_effective_critical_rate() * 100.0,
		state.get_effective_guard_rate() * 100.0,
	]
	stats_label.add_theme_font_size_override("font_size", 11)
	stats_label.modulate = Color(0.80, 0.85, 0.92)
	vbox.add_child(stats_label)

	var rate_label := Label.new()
	rate_label.text = "物%+.0f%% 魔%+.0f%% 回%+.0f%% 物効%.0f%% MP-%.0f%% TP%.0f%% | C:[%d,%d,%d,%d,%d]" % [
		state.get_effective_physical_damage_bonus_rate() * 100.0,
		state.get_effective_magic_damage_bonus_rate() * 100.0,
		state.get_effective_heal_bonus_rate() * 100.0,
		state.get_effective_item_effect_rate() * 100.0,
		state.get_effective_mp_cost_reduction_rate() * 100.0,
		state.get_effective_tp_charge_rate() * 100.0,
		state.get_effective_custom_stat_1(),
		state.get_effective_custom_stat_2(),
		state.get_effective_custom_stat_3(),
		state.get_effective_custom_stat_4(),
		state.get_effective_custom_stat_5(),
	]
	rate_label.add_theme_font_size_override("font_size", 11)
	rate_label.modulate = Color(0.68, 0.78, 0.88)
	vbox.add_child(rate_label)

	var modifiers: Array = state.get_active_modifiers(false)
	var mod_texts: PackedStringArray = []
	for mod in modifiers:
		var prefix := "▲" if mod.get("is_buff", false) else "▼"
		var rem_t: int = mod.get("remaining_turns", 0)
		var is_auto: bool = mod.get("is_auto_status", false)
		var turn_label := "永続(自動)" if is_auto else ("永続" if rem_t < 0 else ("%dT" % rem_t))
		mod_texts.push_back("%s%s(%s)" % [prefix, mod.get("display_name", ""), turn_label])

	var mod_label := Label.new()
	mod_label.text = "効果: " + (", ".join(mod_texts) if not mod_texts.is_empty() else "なし")
	mod_label.add_theme_font_size_override("font_size", 12)
	mod_label.modulate = Color(0.95, 0.88, 0.55) if not mod_texts.is_empty() else Color(0.55, 0.60, 0.68)
	vbox.add_child(mod_label)

	var passive_names: PackedStringArray = []
	for sk in state.get_skills():
		if sk != null and sk.action_type == SkillData.ACTION_TYPE_PASSIVE and not sk.is_hidden:
			if state.is_passive_skill_active(sk):
				passive_names.push_back(sk.display_name)
			else:
				passive_names.push_back("%s(条件未達)" % sk.display_name)
	if not passive_names.is_empty():
		var passive_label := Label.new()
		passive_label.text = "パッシブ: " + ", ".join(passive_names)
		passive_label.add_theme_font_size_override("font_size", 12)
		passive_label.modulate = Color(0.55, 0.90, 0.72)
		vbox.add_child(passive_label)

	var eq_dict: Dictionary = state.get_equipped_items()
	if not eq_dict.is_empty() or state.is_ally_character():
		var eq_names: PackedStringArray = []
		for eq in eq_dict.values():
			if eq != null:
				eq_names.push_back(eq.display_name)
		var eq_label := Label.new()
		eq_label.text = "EP:%d/%d | 装備: %s" % [state.get_used_ep(), state.get_max_ep(), ", ".join(eq_names) if not eq_names.is_empty() else "なし"]
		eq_label.add_theme_font_size_override("font_size", 12)
		eq_label.modulate = Color(0.72, 0.84, 0.98)
		eq_label.clip_text = true
		eq_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		vbox.add_child(eq_label)

	_battler_cards[id] = {
		"atb_bar": atb_bar,
	}
	return panel


func _create_stat_bar(title: String, current_val: int, max_val: int, fill_color: Color) -> HBoxContainer:
	var row := HBoxContainer.new()

	var lbl := Label.new()
	lbl.text = title
	lbl.custom_minimum_size = Vector2(34, 0)
	row.add_child(lbl)

	var bar := ProgressBar.new()
	bar.min_value = 0
	bar.max_value = max(1, max_val)
	bar.value = current_val
	bar.show_percentage = false
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.custom_minimum_size = Vector2(0, 18)

	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	bar.add_theme_stylebox_override("fill", fill)
	row.add_child(bar)

	var val_lbl := Label.new()
	val_lbl.text = "%d/%d" % [current_val, max_val]
	val_lbl.custom_minimum_size = Vector2(72, 0)
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(val_lbl)

	return row


func _create_float_stat_bar(title: String, current_val: float, max_val: int, fill_color: Color) -> HBoxContainer:
	var row := HBoxContainer.new()

	var lbl := Label.new()
	lbl.text = title
	lbl.custom_minimum_size = Vector2(34, 0)
	row.add_child(lbl)

	var bar := ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = float(max(1, max_val))
	bar.value = current_val
	bar.step = 0.1
	bar.show_percentage = false
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.custom_minimum_size = Vector2(0, 18)

	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	bar.add_theme_stylebox_override("fill", fill)
	row.add_child(bar)

	var val_lbl := Label.new()
	val_lbl.text = "%.1f/%d" % [current_val, max_val]
	val_lbl.custom_minimum_size = Vector2(82, 0)
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(val_lbl)

	return row


func _on_select_target(battler_id: int, team: int) -> void:
	if team == BattleManager.BATTLE_TEAM_ENEMY:
		_selected_enemy_id = battler_id
	else:
		_selected_ally_id = battler_id
	_refresh_all_ui()
	if _active_player_id >= 0:
		_rebuild_command_buttons()


func _refresh_timeline_preview() -> void:
	var bm: BattleManager = controller.battle_manager
	if bm == null:
		return

	var order: PackedInt32Array = bm.get_timeline_preview()
	var names: PackedStringArray = []
	for id in order:
		var state: BattlerState = bm.get_battler_state(id)
		if state != null:
			names.push_back(state.get_display_name())

	timeline_label.text = "次の行動順: " + (" → ".join(names) if not names.is_empty() else "-")


func _on_atb_bars_updated(battler_ids: PackedInt32Array, gauges: PackedFloat64Array) -> void:
	var count := mini(battler_ids.size(), gauges.size())
	for i in range(count):
		var id := battler_ids[i]
		if _battler_cards.has(id):
			var bar: ProgressBar = _battler_cards[id]["atb_bar"]
			if is_instance_valid(bar):
				bar.value = gauges[i]


func _clear_command_buttons() -> void:
	for child in command_buttons_box.get_children():
		command_buttons_box.remove_child(child)
		child.queue_free()


func _rebuild_command_buttons() -> void:
	_clear_command_buttons()

	if _active_player_id < 0 or _active_player_state == null:
		actor_prompt_label.text = "待機中..."
		return

	var enemy_name := _get_battler_name(_selected_enemy_id)
	var ally_name := _get_battler_name(_selected_ally_id)
	var menu_suffix := ""
	if _command_menu_mode == "skill":
		menu_suffix = " [スキル選択]"
	elif _command_menu_mode == "item":
		menu_suffix = " [アイテム選択]"
	_ensure_bottom_area_resize_hook()
	var max_btn_w := _get_command_button_max_width()

	actor_prompt_label.text = "【%s の行動%s】 敵対象: %s / 味方対象: %s" % [
		_active_player_state.get_display_name(),
		menu_suffix,
		enemy_name,
		ally_name,
	]

	if _command_menu_mode == "skill":
		# 戻るボタン
		var back_btn := Button.new()
		back_btn.text = "← 戻る"
		back_btn.pressed.connect(func() -> void:
			_command_menu_mode = "main"
			_rebuild_command_buttons()
		)
		command_buttons_box.add_child(back_btn)

		# 覚えているスキル一覧（パッシブ・表示条件未達・テスト時限定等は除外）
		var bm: BattleManager = controller.battle_manager
		var cur_gold: int = bm.get_party_gold() if bm != null else 0
		var int_vars: Dictionary = bm.get_runtime_int_vars() if bm != null else {}
		var skill_count := 0
		for skill in _active_player_state.get_skills():
			if skill == null or skill.action_type == SkillData.ACTION_TYPE_PASSIVE or skill.action_type == SkillData.ACTION_TYPE_ITEM:
				continue
			if bm != null and not bm.is_skill_visible_for_battler(_active_player_id, skill):
				continue
			skill_count += 1
			var btn := Button.new()
			var effective_hp: int = _active_player_state.get_effective_skill_hp_cost(skill)
			var effective_mp: int = _active_player_state.get_effective_skill_mp_cost(skill)
			var effective_tp: float = _active_player_state.get_effective_skill_tp_cost(skill)
			var effective_gold: int = _active_player_state.get_effective_skill_gold_cost(skill, cur_gold)
			var rem_cd := _active_player_state.get_skill_remaining_cooldown(skill)
			var cost_parts: PackedStringArray = PackedStringArray()
			if effective_hp > 0:
				cost_parts.push_back("HP:%d" % effective_hp)
			if effective_mp > 0:
				cost_parts.push_back("MP:%d" % effective_mp)
			if effective_tp > 0.0:
				cost_parts.push_back("TP:%.1f" % effective_tp)
			if effective_gold > 0:
				cost_parts.push_back("%dG" % effective_gold)
			if not skill.var_cost_key.is_empty():
				var cur_v := int(int_vars.get(skill.var_cost_key, 0))
				var eff_var: int = _active_player_state.get_effective_skill_var_cost(skill, cur_v)
				if eff_var > 0:
					cost_parts.push_back("変数[%s]:%d" % [skill.var_cost_key, eff_var])
			if not skill.item_costs.is_empty():
				cost_parts.push_back("ｱｲﾃﾑ:%d種" % skill.item_costs.size())
			if rem_cd > 0:
				cost_parts.push_back("CT:%d" % rem_cd)
			var cost_text := " ".join(cost_parts)

			btn.text = "%s (%s)" % [skill.display_name, cost_text] if not cost_text.is_empty() else skill.display_name
			btn.tooltip_text = skill.description
			btn.disabled = not (bm.can_battler_use_skill(_active_player_id, skill) if bm != null else _active_player_state.can_use_skill(skill))
			btn.pressed.connect(_on_skill_pressed.bind(skill))
			command_buttons_box.add_child(btn)
			_apply_command_button_wrapping(btn, max_btn_w)

		if skill_count == 0:
			var empty_lbl := Label.new()
			empty_lbl.text = "（使用できるスキルを覚えていません）"
			empty_lbl.modulate = Color(0.68, 0.72, 0.80)
			command_buttons_box.add_child(empty_lbl)
		return

	if _command_menu_mode == "item":
		var back_btn := Button.new()
		back_btn.text = "← 戻る"
		back_btn.pressed.connect(func() -> void:
			_command_menu_mode = "main"
			_rebuild_command_buttons()
		)
		command_buttons_box.add_child(back_btn)

		var bm: BattleManager = controller.battle_manager
		var skill_db: SkillDatabase = bm.skill_database if bm != null else null
		var cur_gold: int = bm.get_party_gold() if bm != null else 0
		var int_vars: Dictionary = bm.get_runtime_int_vars() if bm != null else {}
		var inv: Dictionary = bm.get_party_inventory() if bm != null else {}
		var enforce_inv: bool = (bm != null and not bm.is_test_battle)
		var item_count := 0

		if skill_db != null:
			for item in skill_db.skills:
				if item == null or item.action_type != SkillData.ACTION_TYPE_ITEM:
					continue
				if bm != null and not bm.is_skill_visible_for_battler(_active_player_id, item):
					continue
				var owned := int(inv.get(item.skill_id, 0))
				if enforce_inv and owned <= 0:
					continue
				item_count += 1
				var btn := Button.new()
				var effective_hp: int = _active_player_state.get_effective_skill_hp_cost(item)
				var effective_mp: int = _active_player_state.get_effective_skill_mp_cost(item)
				var effective_tp: float = _active_player_state.get_effective_skill_tp_cost(item)
				var effective_gold: int = _active_player_state.get_effective_skill_gold_cost(item, cur_gold)
				var rem_cd := _active_player_state.get_skill_remaining_cooldown(item)
				var cost_parts: PackedStringArray = PackedStringArray()
				if enforce_inv:
					cost_parts.push_back("所持:%d" % owned)
				else:
					cost_parts.push_back("テスト")
				if effective_hp > 0:
					cost_parts.push_back("HP:%d" % effective_hp)
				if effective_mp > 0:
					cost_parts.push_back("MP:%d" % effective_mp)
				if effective_tp > 0.0:
					cost_parts.push_back("TP:%.1f" % effective_tp)
				if effective_gold > 0:
					cost_parts.push_back("%dG" % effective_gold)
				if not item.var_cost_key.is_empty():
					var cur_v := int(int_vars.get(item.var_cost_key, 0))
					var eff_var: int = _active_player_state.get_effective_skill_var_cost(item, cur_v)
					if eff_var > 0:
						cost_parts.push_back("変数[%s]:%d" % [item.var_cost_key, eff_var])
				if rem_cd > 0:
					cost_parts.push_back("CT:%d" % rem_cd)
				var info_text := " ".join(cost_parts)
				btn.text = "%s (%s)" % [item.display_name, info_text]
				btn.tooltip_text = item.description
				btn.disabled = not (bm.can_battler_use_skill(_active_player_id, item) if bm != null else _active_player_state.can_use_skill(item))
				btn.pressed.connect(_on_skill_pressed.bind(item))
				command_buttons_box.add_child(btn)
				_apply_command_button_wrapping(btn, max_btn_w)

		if item_count == 0:
			var empty_lbl := Label.new()
			empty_lbl.text = "（使用できるアイテムがありません）"
			empty_lbl.modulate = Color(0.68, 0.72, 0.80)
			command_buttons_box.add_child(empty_lbl)
		return

	# メインコマンド4項目: 攻撃 / 防御 / スキル / アイテム（後日実装予定）
	var attack_btn := Button.new()
	attack_btn.text = "攻撃"
	attack_btn.disabled = (_selected_enemy_id < 0)
	attack_btn.pressed.connect(_on_attack_pressed)
	command_buttons_box.add_child(attack_btn)

	var guard_btn := Button.new()
	guard_btn.text = "防御"
	guard_btn.tooltip_text = "防御状態になり、被ダメージを軽減しつつ TP を 15 獲得します。"
	guard_btn.pressed.connect(_on_guard_pressed)
	command_buttons_box.add_child(guard_btn)

	var skill_menu_btn := Button.new()
	skill_menu_btn.text = "スキル"
	skill_menu_btn.tooltip_text = "覚えているスキルの一覧を開いて選択します。"
	skill_menu_btn.pressed.connect(func() -> void:
		_command_menu_mode = "skill"
		_rebuild_command_buttons()
	)
	command_buttons_box.add_child(skill_menu_btn)

	var item_btn := Button.new()
	item_btn.text = "アイテム"
	item_btn.tooltip_text = "所持しているアイテムの一覧を開いて選択します。"
	item_btn.pressed.connect(_on_item_pressed)
	command_buttons_box.add_child(item_btn)

	var can_esc := controller.battle_manager.can_escape if controller.battle_manager != null else true
	var escape_btn := Button.new()
	escape_btn.text = "逃げる" if can_esc else "逃げる (不可)"
	escape_btn.disabled = not can_esc
	escape_btn.tooltip_text = "戦闘から逃走します。" if can_esc else "この戦闘からは逃げられません。"
	escape_btn.pressed.connect(_on_escape_pressed)
	command_buttons_box.add_child(escape_btn)


func _on_escape_pressed() -> void:
	if _active_player_id < 0:
		return
	var actor_id := _active_player_id
	if controller.submit_player_escape(actor_id):
		# attempt_escape() は同期的に battle_ended(BATTLE_STATE_ESCAPED) を発火するため、
		# 戦闘終了済みであれば _on_battle_finished() で構築した「続ける」ボタン等を上書きしない。
		var bm: BattleManager = controller.battle_manager
		var st := bm.get_current_state() if bm != null else BattleManager.BATTLE_STATE_ESCAPED
		if st != BattleManager.BATTLE_STATE_ESCAPED and st != BattleManager.BATTLE_STATE_VICTORY and st != BattleManager.BATTLE_STATE_DEFEAT:
			_on_command_submitted()


func _on_item_pressed() -> void:
	_command_menu_mode = "item"
	_rebuild_command_buttons()


func _on_attack_pressed() -> void:
	if _active_player_id < 0 or _selected_enemy_id < 0:
		return
	if controller.submit_player_attack(_active_player_id, _selected_enemy_id):
		_on_command_submitted()


func _on_guard_pressed() -> void:
	if _active_player_id < 0:
		return
	if controller.submit_player_guard(_active_player_id):
		_on_command_submitted()


func _on_skill_pressed(skill: SkillData) -> void:
	if _active_player_id < 0 or skill == null:
		return

	var targets := PackedInt32Array()
	match skill.target_scope:
		SkillData.TARGET_SCOPE_SINGLE_ENEMY, SkillData.TARGET_SCOPE_SELF_AND_SINGLE_ENEMY:
			if _selected_enemy_id >= 0:
				targets.push_back(_selected_enemy_id)
		SkillData.TARGET_SCOPE_SINGLE_ALLY, SkillData.TARGET_SCOPE_SINGLE_ALLY_EXCEPT_SELF:
			if _selected_ally_id >= 0:
				targets.push_back(_selected_ally_id)
		SkillData.TARGET_SCOPE_SELF:
			targets.push_back(_active_player_id)
		# その他（全体・ランダム・自分以外全体等）は空配列を渡すと BattleManager が自動解決

	if controller.submit_player_skill(_active_player_id, skill, targets):
		_on_command_submitted()


func _on_command_submitted() -> void:
	var bm: BattleManager = controller.battle_manager
	if bm != null:
		var st := bm.get_current_state()
		if st == BattleManager.BATTLE_STATE_VICTORY or st == BattleManager.BATTLE_STATE_DEFEAT or st == BattleManager.BATTLE_STATE_ESCAPED:
			return
	_active_player_id = -1
	_active_player_state = null
	_command_menu_mode = "main"
	_clear_command_buttons()
	actor_prompt_label.text = "行動実行中..."


func _get_battler_name(battler_id: int) -> String:
	if battler_id < 0 or controller.battle_manager == null:
		return "-"
	var state: BattlerState = controller.battle_manager.get_battler_state(battler_id)
	return state.get_display_name() if state != null else "-"


func _append_log(message: String) -> void:
	battle_log.append_text(message + "\n")
	battle_log.scroll_to_line(battle_log.get_line_count())


# ============================================================================
# エディターの戦闘テスト用 条件設定パネル（味方編成・レベル・装備・敵グループ）
# ============================================================================

func _setup_test_config_header_button() -> void:
	var header_bar := get_node_or_null("MarginContainer/RootVBox/HeaderBar") as HBoxContainer
	if header_bar == null or _test_setup_button != null:
		return
	_test_setup_button = Button.new()
	_test_setup_button.name = "TestSetupButton"
	_test_setup_button.text = "テスト条件設定"
	_test_setup_button.pressed.connect(func() -> void:
		_open_test_setup_overlay(true)
	)
	header_bar.add_child(_test_setup_button)
	var r_idx := restart_button.get_index() if restart_button != null else header_bar.get_child_count() - 1
	header_bar.move_child(_test_setup_button, r_idx)


func _ensure_test_setup_overlay() -> void:
	if _test_setup_overlay != null:
		return
	_test_setup_overlay = PanelContainer.new()
	_test_setup_overlay.name = "TestSetupOverlay"
	_test_setup_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_test_setup_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var bg_style := StyleBoxFlat.new()
	bg_style.bg_color = Color(0.06, 0.08, 0.13, 0.96)
	bg_style.content_margin_left = 24
	bg_style.content_margin_top = 18
	bg_style.content_margin_right = 24
	bg_style.content_margin_bottom = 18
	_test_setup_overlay.add_theme_stylebox_override("panel", bg_style)
	add_child(_test_setup_overlay)

	var root_vb := VBoxContainer.new()
	root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_theme_constant_override("separation", 10)
	_test_setup_overlay.add_child(root_vb)

	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 10)
	root_vb.add_child(top_bar)

	var title_lbl := Label.new()
	title_lbl.text = "戦闘テスト条件設定（味方編成・レベル・装備・敵グループ）"
	title_lbl.add_theme_font_size_override("font_size", 18)
	title_lbl.add_theme_color_override("font_color", Color(0.75, 0.90, 1.0))
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(title_lbl)

	var to_title_btn := Button.new()
	to_title_btn.text = "タイトルへ戻る"
	to_title_btn.pressed.connect(_on_back_to_title_pressed)
	top_bar.add_child(to_title_btn)

	# 敵グループ選択エリア
	var troop_panel := PanelContainer.new()
	root_vb.add_child(troop_panel)
	var troop_vb := VBoxContainer.new()
	troop_vb.add_theme_constant_override("separation", 6)
	troop_panel.add_child(troop_vb)

	var troop_row := HBoxContainer.new()
	troop_row.add_theme_constant_override("separation", 10)
	troop_vb.add_child(troop_row)

	var troop_lbl := Label.new()
	troop_lbl.text = "出現対象の敵グループ:"
	troop_row.add_child(troop_lbl)

	_test_troop_opt = OptionButton.new()
	_test_troop_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_test_troop_opt.item_selected.connect(func(_idx: int) -> void:
		_refresh_test_troop_preview()
	)
	troop_row.add_child(_test_troop_opt)

	_test_troop_preview_lbl = Label.new()
	_test_troop_preview_lbl.modulate = Color(0.82, 0.88, 0.96)
	_test_troop_preview_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	troop_vb.add_child(_test_troop_preview_lbl)

	# 味方編成スクロールエリア
	var ally_hdr := Label.new()
	ally_hdr.text = "戦闘に参加する味方・レベル・装備:"
	ally_hdr.add_theme_color_override("font_color", Color(0.70, 0.92, 0.80))
	root_vb.add_child(ally_hdr)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_vb.add_child(scroll)

	var ally_box := VBoxContainer.new()
	ally_box.name = "AllyConfigList"
	ally_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ally_box.add_theme_constant_override("separation", 8)
	scroll.add_child(ally_box)

	_test_setup_error_lbl = Label.new()
	_test_setup_error_lbl.modulate = Color(1.0, 0.45, 0.45)
	_test_setup_error_lbl.visible = false
	root_vb.add_child(_test_setup_error_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	btn_row.alignment = BoxContainer.ALIGNMENT_END
	root_vb.add_child(btn_row)

	var cancel_btn := Button.new()
	cancel_btn.name = "CancelSetupButton"
	cancel_btn.text = "キャンセル（現在の戦闘へ戻る）"
	cancel_btn.pressed.connect(func() -> void:
		if _test_setup_overlay != null:
			_test_setup_overlay.visible = false
	)
	btn_row.add_child(cancel_btn)

	var start_btn := Button.new()
	start_btn.name = "StartTestBattleButton"
	start_btn.text = "この設定で戦闘開始"
	start_btn.custom_minimum_size = Vector2(200, 40)
	start_btn.pressed.connect(_on_confirm_test_setup)
	btn_row.add_child(start_btn)


func _open_test_setup_overlay(allow_cancel: bool) -> void:
	if controller == null or controller.battle_manager == null:
		return
	DatabaseStorage.load_all_into_battle_manager(controller.battle_manager)
	_ensure_test_setup_overlay()
	_populate_test_setup_ui(allow_cancel)
	_test_setup_overlay.visible = true


func _populate_test_setup_ui(allow_cancel: bool) -> void:
	var bm := controller.battle_manager
	var cancel_btn := _test_setup_overlay.find_child("CancelSetupButton", true, false) as Button
	if cancel_btn != null:
		cancel_btn.visible = allow_cancel and _has_test_config
	if _test_setup_error_lbl != null:
		_test_setup_error_lbl.visible = false

	# 1. 敵グループリスト構築
	_test_troop_entries.clear()
	_test_troop_opt.clear()
	if bm.enemy_troop_database != null:
		for tr: EnemyTroopData in bm.enemy_troop_database.troops:
			if tr != null:
				_test_troop_entries.append({
					"troop_id": tr.troop_id,
					"label": "%s (%s)" % [tr.display_name, tr.troop_id],
					"troop": tr,
				})
	if _test_troop_entries.is_empty():
		_test_troop_entries.append({
			"troop_id": "__fallback__",
			"label": "(敵グループ未登録：DB内の先頭敵を使用)",
			"troop": null,
		})
	var saved_tid := str(_saved_test_config.get("troop_id", ""))
	var sel_troop_idx := 0
	for i in range(_test_troop_entries.size()):
		_test_troop_opt.add_item(str(_test_troop_entries[i]["label"]), i)
		if str(_test_troop_entries[i]["troop_id"]) == saved_tid:
			sel_troop_idx = i
	_test_troop_opt.select(sel_troop_idx)
	_refresh_test_troop_preview()

	# 2. 味方リスト構築
	var ally_box := _test_setup_overlay.find_child("AllyConfigList", true, false) as VBoxContainer
	if ally_box == null:
		return
	for ch in ally_box.get_children():
		ch.queue_free()
	_test_ally_rows.clear()

	var saved_ally_map := {}
	for entry in _saved_test_config.get("allies", []):
		if typeof(entry) == TYPE_DICTIONARY:
			saved_ally_map[str(entry.get("battler_id", ""))] = entry

	var max_party := bm.game_system_database.max_party_members if bm.game_system_database != null else 4
	var slot_list: Array[EquipmentSlotData] = []
	if bm.equipment_slot_database != null:
		for sl: EquipmentSlotData in bm.equipment_slot_database.slots:
			if sl != null:
				slot_list.append(sl)

	var ally_idx := 0
	if bm.battler_database != null:
		for b: BattlerData in bm.battler_database.battlers:
			if b == null or not b.is_ally:
				continue
			var has_saved := saved_ally_map.has(b.battler_id)
			var saved_info: Dictionary = saved_ally_map.get(b.battler_id, {})
			var is_checked: bool = (not saved_ally_map.is_empty() and has_saved) or (saved_ally_map.is_empty() and ally_idx < max_party)
			var init_lv: int = int(saved_info.get("level", clampi(maxi(b.initial_level, b.level), 1, b.max_level)))
			var saved_eqs: Dictionary = saved_info.get("equips", b.initial_equipment)

			var card := PanelContainer.new()
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ally_box.add_child(card)

			var c_vb := VBoxContainer.new()
			c_vb.add_theme_constant_override("separation", 6)
			card.add_child(c_vb)

			var head_row := HBoxContainer.new()
			head_row.add_theme_constant_override("separation", 12)
			c_vb.add_child(head_row)

			var chk := CheckBox.new()
			chk.text = "%s (%s)" % [b.display_name, b.battler_id]
			chk.button_pressed = is_checked
			chk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			head_row.add_child(chk)

			var lv_lbl := Label.new()
			lv_lbl.text = "Lv:"
			head_row.add_child(lv_lbl)

			var lv_spin := SpinBox.new()
			lv_spin.min_value = 1
			lv_spin.max_value = maxi(1, b.max_level)
			lv_spin.value = clampi(init_lv, 1, maxi(1, b.max_level))
			head_row.add_child(lv_spin)

			var eq_grid := GridContainer.new()
			eq_grid.columns = 2
			eq_grid.add_theme_constant_override("h_separation", 10)
			eq_grid.add_theme_constant_override("v_separation", 4)
			c_vb.add_child(eq_grid)

			var slot_opts: Dictionary = {}
			for sl in slot_list:
				var sl_lbl := Label.new()
				sl_lbl.text = "%s:" % sl.display_name
				sl_lbl.custom_minimum_size = Vector2(120, 0)
				eq_grid.add_child(sl_lbl)

				var eq_opt := OptionButton.new()
				eq_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				var eq_candidates: Array[Dictionary] = [{ "id": "", "label": "(なし)" }]
				if bm.equipment_database != null:
					for eq: EquipmentData in bm.equipment_database.equipments:
						if eq != null and eq.equipable_slot_ids.has(sl.slot_id):
							eq_candidates.append({
								"id": eq.equipment_id,
								"label": "%s (EP:%d)" % [eq.display_name, eq.required_ep],
							})
				var cur_eq_id := str(saved_eqs.get(sl.slot_id, ""))
				var sel_eq_i := 0
				for ci in range(eq_candidates.size()):
					eq_opt.add_item(str(eq_candidates[ci]["label"]), ci)
					if str(eq_candidates[ci]["id"]) == cur_eq_id:
						sel_eq_i = ci
				eq_opt.select(sel_eq_i)
				eq_grid.add_child(eq_opt)
				slot_opts[sl.slot_id] = { "opt": eq_opt, "candidates": eq_candidates }

			_test_ally_rows.append({
				"battler": b,
				"check": chk,
				"lv_spin": lv_spin,
				"slot_opts": slot_opts,
			})
			ally_idx += 1


func _refresh_test_troop_preview() -> void:
	if _test_troop_opt == null or _test_troop_preview_lbl == null:
		return
	var idx := _test_troop_opt.selected
	if idx < 0 or idx >= _test_troop_entries.size():
		_test_troop_preview_lbl.text = ""
		return
	var tr := _test_troop_entries[idx].get("troop", null) as EnemyTroopData
	if tr == null:
		_test_troop_preview_lbl.text = "出現敵: DB内の先頭敵バトラーを使用"
		return
	var bm := controller.battle_manager
	var names: PackedStringArray = PackedStringArray()
	var max_n := mini(tr.max_enemy_count, tr.enemy_ids.size())
	for i in range(max_n):
		var eid := str(tr.enemy_ids[i])
		var disp := eid
		var grp_idx := EnemyTroopData.get_random_group_index_from_token(eid)
		if grp_idx >= 1:
			disp = "%s(候補%d)" % [EnemyTroopData.get_random_group_display_name(grp_idx), tr.get_random_group_entries(grp_idx).size()]
		elif bm != null and bm.battler_database != null:
			var eb := bm.battler_database.get_battler_by_id(eid)
			if eb != null:
				disp = "%s(Lv.%d)" % [eb.display_name, eb.level]
		var rate := tr.get_enemy_spawn_rate(i)
		if rate < 0.99995:
			disp += "[%.2f%%]" % (rate * 100.0)
		names.push_back(disp)
	var esc_info := "基本逃走率: %.1f%%" % (tr.escape_success_rate * 100.0)
	if tr.escape_affected_by_enemy_level:
		esc_info += " / 敵Lv影響ON"
	_test_troop_preview_lbl.text = "出現敵 (%d体 / 上限%d体 / %s): %s" % [
		names.size(),
		tr.max_enemy_count,
		esc_info,
		", ".join(names) if not names.is_empty() else "(なし)",
	]


func _on_confirm_test_setup() -> void:
	var sel_allies: Array[Dictionary] = []
	for row in _test_ally_rows:
		var chk := row["check"] as CheckBox
		if chk == null or not chk.button_pressed:
			continue
		var b := row["battler"] as BattlerData
		var lv_spin := row["lv_spin"] as SpinBox
		var eq_map := {}
		var slot_opts: Dictionary = row["slot_opts"]
		for sid in slot_opts.keys():
			var s_info: Dictionary = slot_opts[sid]
			var opt := s_info["opt"] as OptionButton
			var cands: Array = s_info["candidates"]
			var si := opt.selected
			if si >= 0 and si < cands.size():
				var eid := str(cands[si]["id"])
				if not eid.is_empty():
					eq_map[str(sid)] = eid
		sel_allies.append({
			"battler_id": b.battler_id,
			"level": int(lv_spin.value),
			"equips": eq_map,
		})

	if sel_allies.is_empty():
		if _test_setup_error_lbl != null:
			_test_setup_error_lbl.text = "戦闘に参加する味方を1人以上選択してください。"
			_test_setup_error_lbl.visible = true
		return

	var tid := ""
	var t_idx := _test_troop_opt.selected if _test_troop_opt != null else 0
	if t_idx >= 0 and t_idx < _test_troop_entries.size():
		tid = str(_test_troop_entries[t_idx]["troop_id"])

	_saved_test_config = {
		"troop_id": tid,
		"allies": sel_allies,
	}
	_has_test_config = true
	if _test_setup_overlay != null:
		_test_setup_overlay.visible = false
	_launch_configured_test_battle()


func _launch_configured_test_battle() -> void:
	if controller == null or controller.battle_manager == null:
		return
	var bm := controller.battle_manager
	DatabaseStorage.load_all_into_battle_manager(bm)

	_active_player_id = -1
	_active_player_state = null
	_selected_enemy_id = -1
	_selected_ally_id = -1
	_command_menu_mode = "main"
	_clear_command_buttons()
	actor_prompt_label.text = "待機中..."
	battle_log.clear()

	var party_states: Array[BattlerState] = []
	var seq := 1
	for a_cfg in _saved_test_config.get("allies", []):
		if typeof(a_cfg) != TYPE_DICTIONARY or bm.battler_database == null:
			continue
		var b_data: BattlerData = bm.battler_database.get_battler_by_id(str(a_cfg.get("battler_id", "")))
		if b_data == null:
			continue
		var st := BattlerState.new()
		st.initialize_from_data(b_data, seq, BattleManager.BATTLE_TEAM_PLAYER)
		seq += 1
		st.set_condition_context(bm.condition_database, bm.tag_condition_database, 1)
		st.set_database_context(bm.status_effect_database, bm.element_database)
		st.set_equipment_slot_database(bm.equipment_slot_database)
		st.set_level_direct(int(a_cfg.get("level", b_data.level)), true)

		var eq_map: Dictionary = a_cfg.get("equips", {})
		if bm.equipment_database != null:
			var deferred: Array[Dictionary] = []
			for sid in eq_map.keys():
				var eq: EquipmentData = bm.equipment_database.get_equipment_by_id(str(eq_map[sid]))
				if eq != null and not st.equip_item(str(sid), eq):
					deferred.append({ "slot": str(sid), "eq": eq })
			for d in deferred:
				st.equip_item(str(d["slot"]), d["eq"] as EquipmentData)

		st.restore_runtime_state(st.get_level(), 0, st.get_max_hp(), st.get_max_mp(), float(b_data.initial_tp))
		party_states.append(st)

	var enemy_ids := PackedStringArray()
	var max_enemies := EnemyTroopData.MAX_TROOP_ENEMIES
	var esc_rate := 1.0
	var esc_lv_affected := false
	var tid := str(_saved_test_config.get("troop_id", ""))
	if not tid.is_empty() and tid != "__fallback__" and bm.enemy_troop_database != null:
		var tr: EnemyTroopData = bm.enemy_troop_database.get_troop_by_id(tid)
		if tr != null:
			enemy_ids = tr.roll_initial_spawn_enemy_ids()
			max_enemies = tr.max_enemy_count
			esc_rate = tr.escape_success_rate
			esc_lv_affected = tr.escape_affected_by_enemy_level

	controller.start_custom_test_encounter(party_states, enemy_ids, max_enemies, esc_rate, esc_lv_affected)
	for st: BattlerState in bm.get_all_battler_states():
		if st != null and st.get_team() == BattleManager.BATTLE_TEAM_PLAYER:
			st.restore_runtime_state(st.get_level(), st.get_experience(), st.get_max_hp(), st.get_max_mp(), st.get_current_tp())
	_start_test_battle_audio()
	_refresh_all_ui()


func _ensure_bottom_area_resize_hook() -> void:
	if bottom_area != null and not bottom_area.resized.is_connected(_refresh_command_buttons_wrapping):
		bottom_area.resized.connect(_refresh_command_buttons_wrapping)


## 下部コマンドパネルの均等幅からボタン1個あたりの最大横幅を算出
func _get_command_button_max_width() -> float:
	var vp_w := get_viewport_rect().size.x
	var area_w := bottom_area.size.x if (bottom_area != null and bottom_area.size.x > 0.0) else (maxf(320.0, vp_w - 32.0) if vp_w > 0.0 else 1248.0)
	var sep := float(bottom_area.get_theme_constant("separation")) if bottom_area != null else 12.0
	var target_panel_w := (area_w - sep) * 0.5
	var chrome_w := 0.0
	if command_panel != null:
		var sb: StyleBox = command_panel.get_theme_stylebox("panel")
		if sb != null:
			chrome_w = sb.get_margin(SIDE_LEFT) + sb.get_margin(SIDE_RIGHT)
	var vbar_w := 16.0
	if command_scroll != null:
		var vscroll: VScrollBar = command_scroll.get_v_scroll_bar()
		if vscroll != null:
			vbar_w = maxf(vbar_w, vscroll.get_combined_minimum_size().x + 4.0)
	return maxf(120.0, target_panel_w - chrome_w - vbar_w)


## コマンドボタンの自然幅が上限を超える場合のみ自動改行と横幅制限を適用
func _apply_command_button_wrapping(btn: Button, max_w: float) -> void:
	if btn == null:
		return
	if not btn.has_meta("_natural_min_width"):
		btn.set_meta("_natural_min_width", btn.get_combined_minimum_size().x)
	var natural_w := float(btn.get_meta("_natural_min_width"))
	if natural_w > max_w:
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.custom_minimum_size.x = max_w
	else:
		btn.autowrap_mode = TextServer.AUTOWRAP_OFF
		btn.custom_minimum_size.x = 0.0


func _refresh_command_buttons_wrapping() -> void:
	if command_buttons_box == null:
		return
	var max_w := _get_command_button_max_width()
	for ch in command_buttons_box.get_children():
		if ch is Button:
			_apply_command_button_wrapping(ch as Button, max_w)
