extends Control

## テスト用戦闘シーン (battle_test_scene.tscn) の UI 構築・操作を制御するスクリプト。
## ターン制 / ATB モード切替、スキル発動、バフ/デバフの適用と残りターン表示を即確認できる。

const TITLE_SCENE_PATH := "res://scenes/title/title_scene.tscn"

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

@onready var actor_prompt_label: Label = $MarginContainer/RootVBox/BottomArea/CommandPanel/CommandVBox/ActorPromptLabel
@onready var command_buttons_box: HFlowContainer = $MarginContainer/RootVBox/BottomArea/CommandPanel/CommandVBox/CommandScroll/CommandButtons
@onready var battle_log: RichTextLabel = $MarginContainer/RootVBox/BottomArea/LogPanel/BattleLog

var _active_player_id: int = -1
var _active_player_state: BattlerState = null
var _selected_enemy_id: int = -1
var _selected_ally_id: int = -1
var _command_menu_mode: String = "main" # "main" | "skill"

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

	if auto_start_test_battle:
		controller.battle_manager.can_escape = true
		controller.restart_initial_encounter()
		_start_test_battle_audio()
		_refresh_all_ui()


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
	battle_log.clear()

	if restart_button != null:
		restart_button.visible = false
	if back_to_title_button != null:
		back_to_title_button.visible = false

	visible = true
	_play_battle_start_bgm()
	controller.start_event_encounter(session.party, enemy_ids, can_escape, session)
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


func _on_restart_pressed() -> void:
	_active_player_id = -1
	_active_player_state = null
	_selected_enemy_id = -1
	_selected_ally_id = -1
	_command_menu_mode = "main"
	battle_log.clear()
	controller.restart_initial_encounter()
	_start_test_battle_audio()


func _on_back_to_title_pressed() -> void:
	_battle_audio_seq_id += 1
	AudioManager.stop_all_audio()
	get_tree().change_scene_to_file(TITLE_SCENE_PATH)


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
	_battle_audio_seq_id += 1
	AudioManager.stop_me(false)
	var outcome := _pending_event_outcome if not _pending_event_outcome.is_empty() else "win"
	_is_event_battle = false
	_pending_event_outcome = ""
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
	if not state.is_alive():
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
	var menu_suffix := " [スキル選択]" if _command_menu_mode == "skill" else ""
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
		var skill_count := 0
		for skill in _active_player_state.get_skills():
			if skill == null or skill.action_type == SkillData.ACTION_TYPE_PASSIVE:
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

		if skill_count == 0:
			var empty_lbl := Label.new()
			empty_lbl.text = "（使用できるスキルを覚えていません）"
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
	item_btn.tooltip_text = "アイテムコマンドは後日実装予定です。"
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
	_append_log("[システム] アイテムコマンドは後日実装予定です。")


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
