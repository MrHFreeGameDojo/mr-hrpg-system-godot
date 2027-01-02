extends Control

## 戦闘シーン (battle_test_scene.tscn) の UI 構築・操作を制御するスクリプト。
## 行動順バー・敵表示エリア・味方ステータスグリッド（最大10人）・ポップアップコマンドウィンドウを管理する。

## イベントバトル完了時にマップ側へ結果を返すシグナル ("win" | "escape" | "lose")
signal event_battle_finished(outcome: String)

## 単体テスト起動時は自動でテスト戦闘を開始（マップ内オーバーレイ時は false にする）
@export var auto_start_test_battle: bool = true

const _EnemyGraphicHelper := preload("res://core/scripts/common/enemy_graphic_helper.gd")
const _IconGraphicHelper := preload("res://core/scripts/common/icon_graphic_helper.gd")
const _PagedSkillItemListView := preload("res://core/scripts/common/paged_skill_item_list_view.gd")
const _TwoStepButtonList := preload("res://core/scripts/common/two_step_button_list.gd")
const _DisplayWindowHelper := preload("res://core/scripts/common/display_window_helper.gd")

const CHARACHIP_COLS := 3
const CHARACHIP_ROWS := 4
const STATUS_ROTATE_INTERVAL_SEC := 1.0
const STATUS_ICON_BASE_SIZE := 24
const STATUS_ICON_DISPLAY_SCALE := 1.5
const STATUS_ICON_DISPLAY_SIZE := 36
const STATUS_BADGE_BORDER := 1
const TURN_ICON_SIZE := 48
const TURN_ICON_SEPARATION := 6
const ALLY_CARD_MIN_SIZE := Vector2(204, 138)
const COMMAND_POPUP_WIDTH := 380.0
const COMMAND_POPUP_MAX_HEIGHT := 260.0
const TARGET_POPUP_WIDTH := 420.0
const TARGET_POPUP_MAX_HEIGHT := 340.0
const SKILL_ITEM_POPUP_WIDTH := 620.0
const SKILL_ITEM_POPUP_MAX_HEIGHT := 460.0
const SKILL_ITEM_GRID_COLS := 2
const SKILL_ITEM_GRID_ROWS := 5
const SKILL_ITEM_PER_PAGE := 10
const SKILL_ITEM_ICON_SIZE := 36
const SKILL_ITEM_SLOT_HEIGHT := 44
## 画面上部に重ねて表示する蓄積型戦闘ログの最大行数（超えたら古い行から削除）
const BATTLE_LOG_MAX_LINES := 5
## 味方コマンド入力へ移ってから戦闘ログを自動消去するまでのデフォルト経過フレーム数
const BATTLE_LOG_AUTO_CLEAR_FRAMES := 60

## 味方コマンド入力へ移ってから戦闘ログを自動消去するまでのフレーム数（0以下で自動消去なし）
@export var battle_log_auto_clear_frames: int = BATTLE_LOG_AUTO_CLEAR_FRAMES

@onready var controller: BattleSceneController = $BattleSceneController
@onready var mode_label: Label = $MarginContainer/RootVBox/HeaderBar/ModeLabel
@onready var target_detail_label: Label = $MarginContainer/RootVBox/HeaderBar/TargetDetailLabel
@onready var restart_button: Button = $MarginContainer/RootVBox/HeaderBar/RestartButton
@onready var back_to_title_button: Button = $MarginContainer/RootVBox/HeaderBar/BackToTitleButton
@onready var turn_order_bar: PanelContainer = $MarginContainer/RootVBox/TurnOrderBar
@onready var turn_order_hbox: HBoxContainer = $MarginContainer/RootVBox/TurnOrderBar/TurnOrderClip/TurnOrderHBox
@onready var enemy_field_area: Control = $MarginContainer/RootVBox/EnemyFieldContainer/EnemyFieldArea

@onready var bottom_area: HBoxContainer = $MarginContainer/RootVBox/BottomArea
@onready var party_grid: GridContainer = $MarginContainer/RootVBox/BottomArea/PartyGrid
@onready var log_panel: PanelContainer = $MarginContainer/RootVBox/EnemyFieldContainer/LogPanel
@onready var battle_log: RichTextLabel = $MarginContainer/RootVBox/EnemyFieldContainer/LogPanel/LogVBox/BattleLog

@onready var command_panel: PanelContainer = $CommandPanel
@onready var command_vbox: VBoxContainer = $CommandPanel/CommandVBox
@onready var actor_prompt_label: Label = $CommandPanel/CommandVBox/ActorPromptLabel
@onready var command_scroll: ScrollContainer = $CommandPanel/CommandVBox/CommandScroll
@onready var command_buttons_box: GridContainer = $CommandPanel/CommandVBox/CommandScroll/CommandButtons

var _active_player_id: int = -1
var _active_player_state: BattlerState = null
var _selected_enemy_id: int = -1
var _selected_ally_id: int = -1
var _hovered_battler_id: int = -1
var _command_menu_mode: String = "main" # "main" | "skill" | "item" | "target"
const AUTO_CANCEL_HOLD_SEC := 0.5
var _main_command_cursor_idx: int = 0
var _auto_battle_enabled: bool = false
var _auto_cancel_holding: bool = false
var _auto_cancel_hold_elapsed: float = 0.0
var _pending_action_kind: String = "" # "" | "attack" | "skill"
var _pending_skill: SkillData = null
var _pending_equipment: EquipmentData = null
var _pending_item_slot_index: int = -1
var _target_return_mode: String = "main"
var _target_select_box: VBoxContainer = null
var _target_list_scroll: ScrollContainer = null
var _target_list: _TwoStepButtonList = null
var _target_back_btn: Button = null

# スキル・アイテム選択（2×5グリッド・ページ切替・説明文・2段階決定）用UIと状態
var _skill_item_view: _PagedSkillItemListView = null
var _skill_item_box: VBoxContainer = null
var _skill_item_grid: GridContainer = null
var _skill_item_slot_buttons: Array[Button] = []
var _skill_item_prev_btn: Button = null
var _skill_item_next_btn: Button = null
var _skill_item_page_label: Label = null
var _skill_item_back_btn: Button = null
var _skill_item_desc_panel: PanelContainer = null
var _skill_item_desc_label: Label = null
var _skill_item_entries: Array[Dictionary] = []
var _skill_item_page: int = 0
var _skill_item_cursor_slot: int = -1

# テスト戦闘条件設定 UI 用状態
var _test_setup_button: Button = null
var _test_setup_overlay: PanelContainer = null
var _test_troop_opt: OptionButton = null
var _test_bg_opt: OptionButton = null
var _test_bg_entries: Array[Dictionary] = []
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
var _current_troop_id: String = ""
var _had_post_battle_level_up: bool = false

const DEFEAT_NORMAL_FLASH_SEC := BattleSceneController.DEFEAT_NORMAL_FLASH_SEC
const DEFEAT_NORMAL_FADE_SEC := BattleSceneController.DEFEAT_NORMAL_FADE_SEC
const DEFEAT_BOSS_FLASH_SEC := BattleSceneController.DEFEAT_BOSS_FLASH_SEC
const DEFEAT_BOSS_COLLAPSE_SEC := BattleSceneController.DEFEAT_BOSS_COLLAPSE_SEC
const DEFEAT_BOSS_LOOP_SE_INTERVAL_SEC := BattleSceneController.DEFEAT_BOSS_LOOP_SE_INTERVAL_SEC
var _enemy_defeat_anim_states: Dictionary = {} # battler_id -> Dictionary

# バトラーID -> UI 参照キャッシュ
var _battler_cards: Dictionary = {}
var _cached_ally_card_rects: Dictionary = {} # battler_id -> Rect2（再構築直後の同一フレーム座標ズレ防止）
var _cached_status_entries: Dictionary = {} # battler_id -> Array[Dictionary]（アニメーション中の状態アイコン維持）
var _party_grid_layout_frame: int = -1
var _enemy_nodes: Dictionary = {}
var _turn_order_nodes: Dictionary = {}
var _enemy_suffix_map: Dictionary = {} # battler_id -> String ("A", "B", ... or "")
var _texture_cache: Dictionary = {}
var _status_rotate_timer: float = 0.0
var _status_rotate_step: int = 0
var _battler_status_loop_indices: Dictionary = {} # battler_id -> int
var _fallback_icon_set_db: IconSetDatabase = null
var _fallback_face_graphic_db: FaceGraphicDatabase = null
var _fallback_battle_bg_db: BattleBackgroundDatabase = null
var _battle_bg_canvas: Dictionary = {}
var _timeline_resize_queued: bool = false
var _enemy_field_resize_queued: bool = false
var _animation_player: Node2D = null
var _popup_layer: Control = null
var _scan_overlay: Control = null
var _scan_entries: Array = []
var _scan_page_idx: int = 0
var _scan_show_normal: bool = false
var _scan_title_lbl: Label = null
var _scan_hp_lbl: Label = null
var _scan_content_vbox: VBoxContainer = null
var _scan_prev_btn: Button = null
var _scan_next_btn: Button = null
var _scan_page_lbl: Label = null
var _scan_close_btn: Button = null
var _cached_se_db: AudioDatabase = null
var _battle_event_runner: MapEventRunner = null
var _battle_picture_manager: PictureManager = null
var _battle_msg_panel: PanelContainer = null
var _battle_msg_speaker_lbl: Label = null
var _battle_msg_body_lbl: Label = null
var _battle_msg_close_btn: Button = null
var _pending_common_event_queue: Array[String] = []
var _is_running_battle_common_events: bool = false
var _fallback_battle_session: MapRuntimeSession = null
var _cutin_overlay: Control = null
var _cutin_band: PanelContainer = null
var _cutin_portrait: TextureRect = null
var _cutin_actor_lbl: Label = null
var _cutin_skill_lbl: Label = null
var _cutin_tween: Tween = null
var _battle_log_lines: Array[String] = []
var _battle_log_clear_countdown_frames: int = -1
const _BattleAnimationPlayer := preload("res://core/scripts/battle/battle_animation_player.gd")
const _BattlePopupLayer := preload("res://core/scripts/battle/battle_popup_layer.gd")


func _ready() -> void:
	_DisplayWindowHelper.apply_game_window_mode(get_tree())
	GameOptionsManager.ensure_initialized(true)
	preload("res://core/scripts/common/touch_ui_helper.gd").apply_scrollbar_theme(self)
	preload("res://core/scripts/common/system_se_ui_helper.gd").attach_to_scene(self)
	restart_button.pressed.connect(_on_restart_pressed)
	if back_to_title_button != null:
		back_to_title_button.pressed.connect(_on_back_to_title_pressed)

	controller.player_command_opened.connect(_on_player_command_opened)
	controller.battle_ui_refresh_requested.connect(_refresh_all_ui)
	controller.atb_bars_updated.connect(_on_atb_bars_updated)
	controller.battle_log_emitted.connect(_append_log)
	controller.battle_finished.connect(_on_battle_finished)
	controller.reward_gold_earned.connect(_on_reward_gold_earned)
	controller.reward_loot_earned.connect(_on_reward_loot_earned)
	controller.reward_exp_earned.connect(_on_reward_exp_earned)
	controller.party_resources_changed.connect(_on_party_resources_changed)
	controller.party_transform_resources_changed.connect(_on_party_transform_resources_changed)
	controller.runtime_int_vars_changed.connect(_on_runtime_int_vars_changed)
	controller.action_animation_requested.connect(_on_action_animation_requested)
	controller.action_popup_ready.connect(_on_action_popup_ready)
	controller.scan_results_ready.connect(_on_scan_results_ready)
	controller.battle_initiative_announced.connect(_on_battle_initiative_announced)
	controller.battle_started_notified.connect(_on_battle_started_notified)
	controller.turn_started_notified.connect(_on_turn_started_notified)
	controller.turn_ended_notified.connect(_on_turn_ended_notified)
	controller.action_starting_notified.connect(_on_action_starting_notified)
	controller.action_executed_notified.connect(_on_action_executed_notified)
	controller.battler_knocked_out_notified.connect(_on_battler_knocked_out_notified)
	controller.chain_battle_requested.connect(_on_chain_battle_requested)
	controller.chain_battle_ended_notified.connect(_on_chain_battle_ended_notified)
	controller.cutin_requested.connect(_on_cutin_requested)
	controller.level_ups_awarded.connect(_on_level_ups_awarded)
	controller.defer_level_up_me_to_victory_sequence = true
	controller.boss_defeat_handled_by_ui = true
	controller.cutin_handled_by_ui = true

	_animation_player = _BattleAnimationPlayer.new()
	_animation_player.name = "BattleAnimationPlayer"
	add_child(_animation_player)

	_popup_layer = _BattlePopupLayer.new()
	_popup_layer.name = "BattlePopupLayer"
	add_child(_popup_layer)

	_setup_battle_common_event_overlay()

	_apply_panel_styles()
	_setup_battle_background_layers()
	if turn_order_bar != null:
		turn_order_bar.resized.connect(_on_turn_order_bar_resized)
	if enemy_field_area != null:
		enemy_field_area.resized.connect(_on_enemy_field_resized)

	if auto_start_test_battle:
		controller.battle_manager.can_escape = true
		_setup_test_config_header_button()
		_open_test_setup_overlay(false)


func _process(delta: float) -> void:
	if not visible:
		return
	_update_enemy_defeat_animations(delta)
	_status_rotate_timer += delta
	if _status_rotate_timer >= STATUS_ROTATE_INTERVAL_SEC:
		_status_rotate_timer = fmod(_status_rotate_timer, STATUS_ROTATE_INTERVAL_SEC)
		_advance_status_icon_rotations()

	# オートバトル中：マウス長押し／ロングタップで手動入力へ戻す
	if _auto_battle_enabled and _auto_cancel_holding:
		_auto_cancel_hold_elapsed += delta
		if _auto_cancel_hold_elapsed >= AUTO_CANCEL_HOLD_SEC:
			_cancel_auto_battle_to_manual()

	# 味方コマンド入力中：一定フレーム経過で蓄積型戦闘ログを自動消去する
	if _battle_log_clear_countdown_frames >= 0:
		if _active_player_id < 0:
			_battle_log_clear_countdown_frames = -1
		else:
			_battle_log_clear_countdown_frames -= 1
			if _battle_log_clear_countdown_frames <= 0:
				_battle_log_clear_countdown_frames = -1
				_clear_battle_log()

	# ターン進行中・ATB進行中にコマンドが閉じている場合はパネル非表示を維持
	if command_panel != null and command_panel.visible and _active_player_id >= 0:
		_reposition_command_panel_near_active_actor()


func _apply_panel_styles() -> void:
	if turn_order_bar != null:
		WindowSkinHelper.apply_window_style(turn_order_bar, 8.0, 4.0, 8.0, 4.0)

	if log_panel != null:
		# 行動順UIの直下・敵画像の上に重なるツクールMV/MZ風の半透明オーバーレイログ
		var log_style := StyleBoxFlat.new()
		log_style.bg_color = Color(0.03, 0.05, 0.10, 0.62)
		log_style.border_color = Color(0.55, 0.68, 0.90, 0.35)
		log_style.border_width_bottom = 1
		log_style.content_margin_left = 12.0
		log_style.content_margin_right = 12.0
		log_style.content_margin_top = 4.0
		log_style.content_margin_bottom = 5.0
		log_panel.add_theme_stylebox_override("panel", log_style)
		log_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		log_panel.z_index = 15
	if battle_log != null:
		battle_log.mouse_filter = Control.MOUSE_FILTER_IGNORE
		battle_log.fit_content = true
		battle_log.scroll_active = false
		battle_log.scroll_following = false
		battle_log.bbcode_enabled = false
		battle_log.add_theme_font_size_override("normal_font_size", 15)
		battle_log.add_theme_color_override("default_color", Color(0.96, 0.98, 1.0, 1.0))
		battle_log.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
		battle_log.add_theme_constant_override("shadow_offset_x", 1)
		battle_log.add_theme_constant_override("shadow_offset_y", 1)
		battle_log.add_theme_constant_override("line_separation", 2)

	if command_panel != null:
		WindowSkinHelper.apply_window_style(command_panel, 10.0, 8.0, 10.0, 8.0)
		if command_scroll != null:
			WindowSkinHelper.attach_scroll_arrows(command_scroll, command_panel)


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
	_current_troop_id = str(audio_config.get("troop_id", ""))
	_battle_audio_seq_id += 1
	_had_post_battle_level_up = false
	_enemy_defeat_anim_states.clear()
	_cached_ally_card_rects.clear()
	_cached_status_entries.clear()
	_party_grid_layout_frame = -1
	if controller != null:
		controller.se_db_override = session.se_db if session != null else null
		controller.me_db_override = session.me_db if session != null else null
		controller.skip_next_battle_start_se = bool(audio_config.get("battle_start_se_played", false))
	_active_player_id = -1
	_active_player_state = null
	_auto_battle_enabled = false
	_auto_cancel_holding = false
	_auto_cancel_hold_elapsed = 0.0
	_pending_common_event_queue.clear()
	_is_running_battle_common_events = false
	_fallback_battle_session = null
	_selected_enemy_id = -1
	_selected_ally_id = -1
	_hovered_battler_id = -1
	_command_menu_mode = "main"
	_battler_status_loop_indices.clear()
	_status_rotate_timer = 0.0
	_status_rotate_step = 0
	_clear_command_buttons()
	if command_panel != null:
		command_panel.visible = false
	actor_prompt_label.text = "待機中..."
	_clear_battle_log()
	_stop_cutin_overlay()

	if restart_button != null:
		restart_button.visible = false
	if _test_setup_button != null:
		_test_setup_button.visible = false
	if _test_setup_overlay != null:
		_test_setup_overlay.visible = false
	if back_to_title_button != null:
		back_to_title_button.visible = false

	visible = true
	_apply_battle_background_by_id(str(audio_config.get("resolved_battle_background_id", "")))
	_play_battle_start_bgm()
	var max_enemies := int(audio_config.get("max_enemy_count", EnemyTroopData.MAX_TROOP_ENEMIES))
	var esc_rate := float(audio_config.get("escape_success_rate", 1.0))
	var esc_lv_affected := bool(audio_config.get("escape_affected_by_enemy_level", false))
	var pre_mode_val: Variant = audio_config.get("preemptive_mode", "none")
	var slot_indices := PackedInt32Array()
	var raw_slots: Variant = audio_config.get("enemy_slot_indices", PackedInt32Array())
	if raw_slots is PackedInt32Array:
		slot_indices = raw_slots
	elif raw_slots is Array:
		for sv in raw_slots:
			slot_indices.push_back(int(sv))
	var lv_ov_fixed := PackedInt32Array()
	var raw_lv_fixed: Variant = audio_config.get("enemy_level_override_fixed", PackedInt32Array())
	if raw_lv_fixed is PackedInt32Array:
		lv_ov_fixed = raw_lv_fixed
	elif raw_lv_fixed is Array:
		for lv in raw_lv_fixed:
			lv_ov_fixed.push_back(int(lv))
	var lv_ov_vars := PackedStringArray()
	var raw_lv_vars: Variant = audio_config.get("enemy_level_override_var_keys", PackedStringArray())
	if raw_lv_vars is PackedStringArray:
		lv_ov_vars = raw_lv_vars
	elif raw_lv_vars is Array:
		for vk in raw_lv_vars:
			lv_ov_vars.push_back(str(vk))
	var victory_cond := int(audio_config.get("victory_condition", BattleManager.TROOP_VICTORY_ALL_ENEMIES))
	var victory_slots := PackedInt32Array()
	var raw_vslots: Variant = audio_config.get("victory_target_slot_indices", PackedInt32Array())
	if raw_vslots is PackedInt32Array:
		victory_slots = raw_vslots
	elif raw_vslots is Array:
		for vs in raw_vslots:
			victory_slots.push_back(int(vs))
	var turn_limit_res := int(audio_config.get("turn_limit_result", BattleManager.TROOP_TURN_RESULT_VICTORY))
	var turn_limit_turns := int(audio_config.get("turn_limit_turns", 0))
	var exp_mult := maxf(0.0, float(audio_config.get("exp_rate_multiplier", 1.0)))
	var gold_mult := maxf(0.0, float(audio_config.get("gold_rate_multiplier", 1.0)))
	var drop_mult := maxf(0.0, float(audio_config.get("drop_rate_multiplier", 1.0)))
	controller.start_event_encounter(session.party, enemy_ids, can_escape, session, max_enemies, esc_rate, esc_lv_affected, slot_indices, pre_mode_val, lv_ov_fixed, lv_ov_vars, victory_cond, victory_slots, turn_limit_res, turn_limit_turns, _current_troop_id, exp_mult, gold_mult, drop_mult)
	_refresh_all_ui()


func _on_reward_gold_earned(total_gold: int) -> void:
	if _is_event_battle and _event_session != null and total_gold > 0:
		_event_session.add_gold(total_gold)


func _on_reward_exp_earned(total_exp: int) -> void:
	if not _is_event_battle or _event_session == null or total_exp <= 0:
		return
	if _event_session.system_db == null:
		return
	var reserve_rate := maxf(0.0, float(_event_session.system_db.reserve_member_exp_rate))
	if reserve_rate <= 0.0 or _event_session.reserve_actors.is_empty():
		return
	var reserve_exp := int(round(float(total_exp) * reserve_rate))
	if reserve_exp <= 0:
		return
	var any_awarded := false
	var any_reserve_level_up := false
	for aid in _event_session.reserve_actors.keys():
		var rm = _event_session.reserve_actors[aid]
		if rm is BattlerState:
			var bst := rm as BattlerState
			bst.set_ally_level_cap(_event_session.ally_level_cap)
			var gained_lv := bst.gain_experience(reserve_exp)
			any_awarded = true
			if gained_lv > 0:
				any_reserve_level_up = true
				_event_session.refresh_member_skills(bst, false)
				_append_log("  [控え LEVEL UP!] %s は Lv.%d に上がった！" % [bst.get_display_name(), bst.get_level()])
	if any_reserve_level_up:
		var was_lv := _had_post_battle_level_up
		_had_post_battle_level_up = true
		if not was_lv:
			var sys_db := _get_battle_system_db()
			if sys_db != null:
				AudioManager.play_system_se_direct(&"level_up_se_id", sys_db, _get_battle_se_db())
	if any_awarded:
		_append_log("[控え報酬] 控えメンバーは %d EXP を獲得した！" % reserve_exp)


func _on_reward_loot_earned(loot_items: Dictionary, loot_equipments: Dictionary) -> void:
	if not _is_event_battle or _event_session == null:
		return
	for item_id in loot_items.keys():
		var cnt := int(loot_items[item_id])
		if cnt > 0:
			_event_session.add_item(str(item_id), cnt)
	for equip_id in loot_equipments.keys():
		var cnt := int(loot_equipments[equip_id])
		if cnt > 0:
			_event_session.add_equipment(str(equip_id), cnt)


func _on_party_resources_changed(gold_delta: int, consumed_items: Dictionary) -> void:
	if not _is_event_battle or _event_session == null:
		return
	if gold_delta != 0:
		_event_session.add_gold(gold_delta)
	for item_id in consumed_items.keys():
		var cnt := int(consumed_items[item_id])
		if cnt > 0:
			_event_session.add_item(str(item_id), -cnt)


func _on_party_transform_resources_changed(consumed_equips: Dictionary, gained_items: Dictionary, gained_equips: Dictionary) -> void:
	if not _is_event_battle or _event_session == null:
		return
	for eq_id in consumed_equips.keys():
		var cnt := int(consumed_equips[eq_id])
		if cnt > 0:
			_event_session.add_equipment(str(eq_id), -cnt)
	for item_id in gained_items.keys():
		var cnt := int(gained_items[item_id])
		if cnt > 0:
			_event_session.add_item(str(item_id), cnt)
	for eq_id in gained_equips.keys():
		var cnt := int(gained_equips[eq_id])
		if cnt > 0:
			_event_session.add_equipment(str(eq_id), cnt)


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
	GameSessionManager.boot_logo_shown = true
	get_tree().change_scene_to_file(BuildMode.get_entry_scene_path())


func _is_auto_battle_active_for_actor(actor_state: BattlerState) -> bool:
	if _auto_battle_enabled:
		return true
	if actor_state != null and (bool(actor_state.auto_battle_enabled) or actor_state.is_always_auto_battle()):
		return true
	return false


func _on_player_command_opened(actor_id: int, actor_state: BattlerState) -> void:
	_active_player_id = actor_id
	_active_player_state = actor_state
	_command_menu_mode = "main"
	_main_command_cursor_idx = 0
	_pending_action_kind = ""
	_pending_skill = null
	_target_return_mode = "main"
	_reset_skill_item_navigation()
	_ensure_valid_targets()
	_refresh_all_ui()
	if controller != null and controller.battle_manager != null and actor_state != null:
		if _is_auto_battle_active_for_actor(actor_state):
			if command_panel != null:
				command_panel.visible = false
			var auto_act := controller.battle_manager.choose_auto_battle_action(actor_state)
			if auto_act != null:
				_on_command_submitted()
				controller.battle_manager.submit_action(auto_act)
				return
	_rebuild_command_buttons()
	_schedule_battle_log_auto_clear()


func _on_battle_finished(result_state: int) -> void:
	# 戦闘終了時はオートバトルを解除し、次戦は手動入力に戻す
	_auto_battle_enabled = false
	_auto_cancel_holding = false
	_auto_cancel_hold_elapsed = 0.0
	if _animation_player != null:
		_animation_player.call("clear_all")
	_active_player_id = -1
	_active_player_state = null
	_command_menu_mode = "main"
	_pending_action_kind = ""
	_pending_skill = null
	_target_return_mode = "main"
	_reset_skill_item_navigation()
	_clear_command_buttons()

	# 敵グループの「戦闘終了時コモンイベント」を実行
	var end_troop := _get_current_troop_data()
	if end_troop != null and not end_troop.common_event_battle_end.strip_edges().is_empty():
		_enqueue_battle_common_events(PackedStringArray([end_troop.common_event_battle_end.strip_edges()]))

	if _is_event_battle:
		# パーティの習得スキル（レベルアップ反映分含む）を再同期 ＆ 控えメンバーの戦闘回数CTを1減算
		if _event_session != null:
			_event_session.tick_reserve_battle_cooldowns_on_battle_end()
			for m: BattlerState in _event_session.party:
				if m != null:
					_event_session.refresh_member_skills(m, false)

		if result_state == BattleManager.BATTLE_STATE_VICTORY:
			if _event_session != null and _event_session.system_db != null and bool(_event_session.system_db.encyclopedia_register_on_enemy_defeat):
				if controller != null and controller.battle_manager != null:
					for bs_raw in controller.battle_manager.get_all_battler_states():
						var bs := bs_raw as BattlerState
						if bs != null and bs.get_team() == BattleManager.BATTLE_TEAM_ENEMY and not bs.is_alive() and not bs.is_escaped():
							var src := bs.get_source_data()
							if src != null and not src.battler_id.is_empty():
								_event_session.register_enemy_encyclopedia(src.battler_id)
			_pending_event_outcome = "win"
			var job_exp_msg := ""
			if _event_session != null and not _current_troop_id.is_empty():
				var jres := _event_session.grant_battle_job_exp(_current_troop_id)
				if bool(jres.get("ok", false)) and int(jres.get("granted", 0)) > 0:
					job_exp_msg = "（職業EXP +%d 獲得）" % int(jres.get("job_exp", 0))
			actor_prompt_label.text = "戦闘に勝利しました！%s「続ける」でイベントへ戻ります。" % job_exp_msg
			_battle_audio_seq_id += 1
			_play_victory_audio_sequence(_battle_audio_seq_id)
		elif result_state == BattleManager.BATTLE_STATE_ESCAPED:
			_pending_event_outcome = "escape"
			actor_prompt_label.text = "戦闘から逃げ出しました！「続ける」でイベントへ戻ります。"
			_battle_audio_seq_id += 1
			AudioManager.stop_bgm()
		elif result_state == BattleManager.BATTLE_STATE_ABORTED:
			_pending_event_outcome = "abort"
			actor_prompt_label.text = "戦闘が中断されました！「続ける」でマップへ戻ります。"
			_battle_audio_seq_id += 1
			AudioManager.stop_bgm()
		elif result_state == BattleManager.BATTLE_STATE_DRAW:
			_pending_event_outcome = "lose"
			_battle_audio_seq_id += 1
			AudioManager.stop_bgm()
			if _event_continue_on_lose:
				actor_prompt_label.text = "引き分け（相打ち）になりました……「続ける」でイベントを続行します。"
			else:
				actor_prompt_label.text = "相打ちになってしまった……「ゲームオーバーへ」を押してください。"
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
		command_buttons_box.columns = 1
		command_buttons_box.add_child(cont_btn)
		if command_panel != null:
			command_panel.visible = true
			_position_command_panel_centered()
			call_deferred("_position_command_panel_centered")
		cont_btn.grab_focus()
		return

	if result_state == BattleManager.BATTLE_STATE_VICTORY:
		_battle_audio_seq_id += 1
		_play_victory_audio_sequence(_battle_audio_seq_id)
	else:
		_battle_audio_seq_id += 1
		AudioManager.stop_bgm()
	actor_prompt_label.text = "戦闘終了（右上の「再戦」ボタンで再テストできます）"
	if command_panel != null:
		command_panel.visible = true
		_position_command_panel_centered()
		call_deferred("_position_command_panel_centered")


func _finish_event_battle_overlay() -> void:
	if not _is_event_battle:
		return
	if _is_running_battle_common_events:
		return
	_battle_audio_seq_id += 1
	_had_post_battle_level_up = false
	_enemy_defeat_anim_states.clear()
	_cached_ally_card_rects.clear()
	_cached_status_entries.clear()
	_party_grid_layout_frame = -1
	AudioManager.stop_me(false)
	var outcome := _pending_event_outcome if not _pending_event_outcome.is_empty() else "win"
	_is_event_battle = false
	_pending_event_outcome = ""
	_active_player_id = -1
	_active_player_state = null
	_command_menu_mode = "main"
	_pending_action_kind = ""
	_pending_skill = null
	_target_return_mode = "main"
	_reset_skill_item_navigation()
	_clear_command_buttons()
	if command_panel != null:
		command_panel.visible = false
	actor_prompt_label.text = "待機中..."
	visible = false
	if controller != null and controller.battle_manager != null:
		controller.battle_manager.reset_battle()
	if _battle_picture_manager != null:
		_battle_picture_manager.clear_all_pictures()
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


func _on_level_ups_awarded(level_ups: Array) -> void:
	if not level_ups.is_empty():
		_had_post_battle_level_up = true


func _get_battle_system_db() -> GameSystemDatabase:
	if controller != null and controller.battle_manager != null and controller.battle_manager.game_system_database != null:
		return controller.battle_manager.game_system_database
	if _event_session != null and _event_session.system_db != null:
		return _event_session.system_db
	return DatabaseStorage.load_database(DatabaseStorage.SYSTEM_DB_FILE) as GameSystemDatabase


func _get_battle_se_db() -> AudioDatabase:
	if _event_session != null and _event_session.se_db != null:
		return _event_session.se_db
	if controller != null and controller.se_db_override != null:
		return controller.se_db_override
	return _cached_se_db


func _play_victory_audio_sequence(seq_id: int) -> void:
	AudioManager.stop_me(false)
	AudioManager.stop_bgm()
	var v_me := str(_battle_audio_config.get("victory_me_id", "")).strip_edges()
	var v_bgm := str(_battle_audio_config.get("victory_bgm_id", "")).strip_edges()
	var me_db: AudioDatabase = _event_session.me_db if _event_session != null else (controller.me_db_override if controller != null else null)
	var bgm_db: AudioDatabase = _event_session.bgm_db if _event_session != null else null

	if not v_me.is_empty() and v_me != AudioManager.NONE_AUDIO_ID:
		await AudioManager.play_me_and_wait(v_me, false, me_db)
	if seq_id != _battle_audio_seq_id:
		return
	if _had_post_battle_level_up:
		var sys_db := _get_battle_system_db()
		var lv_me := sys_db.level_up_me_id.strip_edges() if sys_db != null else ""
		if not lv_me.is_empty() and lv_me != AudioManager.NONE_AUDIO_ID:
			await AudioManager.play_me_and_wait(lv_me, false, me_db)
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
		mode_label.text = "ターン: %d" % bm.get_turn_number()
	else:
		mode_label.text = "現在モード: %s（ゲームシステムDB設定） | ターン: %d" % [
			"ATB（入力中ゲージ停止）" if is_atb else "ターン制",
			bm.get_turn_number(),
		]

	_ensure_valid_targets()
	_compute_enemy_suffixes()
	_rebuild_party_grid()
	_rebuild_enemy_field()
	_refresh_timeline_preview()
	_refresh_target_detail_label()
	if _active_player_id >= 0:
		call_deferred("_reposition_command_panel_near_active_actor")


func _compute_enemy_suffixes() -> void:
	_enemy_suffix_map.clear()
	var bm: BattleManager = controller.battle_manager
	if bm == null:
		return
	var states: Array[BattlerState] = bm.get_all_battler_states()
	var name_counts: Dictionary = {}
	for st in states:
		if st == null or st.get_team() != BattleManager.BATTLE_TEAM_ENEMY:
			continue
		var src: BattlerData = st.get_source_data()
		if src != null and src.hide_name_suffix:
			continue
		var key := _get_enemy_group_key(st)
		name_counts[key] = int(name_counts.get(key, 0)) + 1

	var seen_counts: Dictionary = {}
	for st in states:
		if st == null or st.get_team() != BattleManager.BATTLE_TEAM_ENEMY:
			continue
		var id := st.get_instance_id()
		var src: BattlerData = st.get_source_data()
		if src != null and src.hide_name_suffix:
			_enemy_suffix_map[id] = ""
			continue
		var key := _get_enemy_group_key(st)
		if int(name_counts.get(key, 0)) >= 2:
			var idx := int(seen_counts.get(key, 0))
			seen_counts[key] = idx + 1
			_enemy_suffix_map[id] = _index_to_alpha_suffix(idx)
		else:
			_enemy_suffix_map[id] = ""


func _get_enemy_group_key(state: BattlerState) -> String:
	var src: BattlerData = state.get_source_data()
	if src != null and not src.battler_id.is_empty():
		return src.battler_id
	return state.get_display_name()


func _index_to_alpha_suffix(idx: int) -> String:
	if idx < 26:
		return char(65 + idx) # 'A' .. 'Z'
	return str(idx + 1)


func _get_battler_display_with_suffix(state: BattlerState) -> String:
	if state == null:
		return "-"
	var base := state.get_display_name()
	if state.get_team() != BattleManager.BATTLE_TEAM_ENEMY:
		return base
	var src: BattlerData = state.get_source_data()
	var hide_suffix := (src != null and src.hide_name_suffix)
	var hide_level := (src == null or src.hide_name_level)
	var suffix := "" if hide_suffix else str(_enemy_suffix_map.get(state.get_instance_id(), ""))
	var out := base if suffix.is_empty() else ("%s%s" % [base, suffix])
	if not hide_level:
		out += " Lv%d" % state.get_level()
	return out


# ============================================================================
# テクスチャ・グラフィック解決ヘルパー
# ============================================================================

func _load_cached_texture(path: String) -> Texture2D:
	var clean := path.strip_edges()
	if clean.is_empty():
		return null
	if _texture_cache.has(clean):
		return _texture_cache[clean] as Texture2D
	if not ResourceLoader.exists(clean):
		_texture_cache[clean] = null
		return null
	var res := ResourceLoader.load(clean)
	if res is Texture2D:
		_texture_cache[clean] = res
		return res as Texture2D
	_texture_cache[clean] = null
	return null


func _extract_charachip_front_texture(chip_path: String) -> Texture2D:
	var cache_key := "__charachip_front__:" + chip_path.strip_edges()
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key] as Texture2D
	var sheet := _load_cached_texture(chip_path)
	if sheet == null:
		_texture_cache[cache_key] = null
		return null
	var tex_w := sheet.get_width()
	var tex_h := sheet.get_height()
	if tex_w < CHARACHIP_COLS or tex_h < CHARACHIP_ROWS:
		_texture_cache[cache_key] = sheet
		return sheet
	var cell_w := int(tex_w / CHARACHIP_COLS)
	var cell_h := int(tex_h / CHARACHIP_ROWS)
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = Rect2(cell_w, 0, cell_w, cell_h) # 中央列・下向き正面
	_texture_cache[cache_key] = atlas
	return atlas


func _get_safe_object_string(obj: Object, prop_names: PackedStringArray) -> String:
	if obj == null:
		return ""
	for pname in prop_names:
		var val: Variant = obj.get(pname)
		if val is String and not str(val).strip_edges().is_empty():
			return str(val).strip_edges()
	return ""


func _get_battler_face_texture(state: BattlerState, prefer_battle_face: bool = true) -> Texture2D:
	if state == null:
		return null
	var src: BattlerData = state.get_source_data()
	if src == null:
		return null

	if state.get_team() == BattleManager.BATTLE_TEAM_ENEMY:
		var enemy_path := _get_safe_object_string(src, PackedStringArray([
			"enemy_graphic_path", "battle_graphic_path", "graphic_path", "face_graphic_path"
		]))
		var e_tex := _EnemyGraphicHelper.load_enemy_texture(enemy_path)
		if e_tex != null:
			return e_tex
		if not src.walk_graphic_path.strip_edges().is_empty():
			return _extract_charachip_front_texture(src.walk_graphic_path)
		return null

	var face_db: FaceGraphicDatabase = null
	if _event_session != null and _event_session.face_graphic_db != null:
		face_db = _event_session.face_graphic_db
	else:
		if _fallback_face_graphic_db == null:
			_fallback_face_graphic_db = DatabaseStorage.load_face_graphic_database()
		face_db = _fallback_face_graphic_db
	var resolved_ally_face := FaceGraphicHelper.resolve_ally_face_texture(src, prefer_battle_face, face_db)
	if resolved_ally_face != null:
		return resolved_ally_face
	return null


func _get_enemy_sprite_texture(state: BattlerState) -> Texture2D:
	return _get_battler_face_texture(state, false)


func _get_battler_shield_value(state: BattlerState) -> int:
	if state == null:
		return 0
	for pname in ["current_shield", "shield", "shield_value", "guard_shield"]:
		var val: Variant = state.get(pname)
		if val is int or val is float:
			return int(val)
	return 0


func _get_icon_set_database() -> IconSetDatabase:
	var bm: BattleManager = controller.battle_manager if controller != null else null
	if bm != null and bm.icon_set_database != null:
		return bm.icon_set_database
	if _event_session != null and _event_session.icon_set_db != null:
		return _event_session.icon_set_db
	if _fallback_icon_set_db == null:
		_fallback_icon_set_db = DatabaseStorage.load_database(DatabaseStorage.ICON_SET_DB_FILE) as IconSetDatabase
	return _fallback_icon_set_db


func _get_displayable_status_entries(state: BattlerState) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	if state == null:
		return entries

	var mods: Array = state.get_active_modifiers(false)
	var bm: BattleManager = controller.battle_manager
	var status_db: StatusEffectDatabase = bm.status_effect_database if bm != null else null
	var icon_set_db: IconSetDatabase = _get_icon_set_database()
	if status_db == null or icon_set_db == null:
		return entries

	for mod in mods:
		if typeof(mod) != TYPE_DICTIONARY:
			continue
		var sid := str(mod.get("status_id", mod.get("modifier_id", mod.get("id", ""))))
		if sid.is_empty():
			continue
		var sdata: StatusEffectData = status_db.get_status_effect_by_id(sid)
		if sdata == null:
			continue
		var icon_atlas: AtlasTexture = _IconGraphicHelper.get_icon_atlas_for_data(icon_set_db, sdata)
		if icon_atlas == null:
			continue
		var disp := str(mod.get("display_name", sdata.display_name))
		var is_buff := bool(mod.get("is_buff", not sdata.is_debuff))
		var rem_t := int(mod.get("remaining_turns", -1))
		var turn_txt := "永続" if rem_t < 0 else ("%dT" % rem_t)
		entries.append({
			"status_id": sid,
			"name": disp,
			"is_buff": is_buff,
			"icon": icon_atlas,
			"tooltip": "%s (%s)" % [disp, turn_txt],
		})
	return entries


# ============================================================================
# 1. 最上部：行動順バー
# ============================================================================

func _on_turn_order_bar_resized() -> void:
	if _timeline_resize_queued:
		return
	_timeline_resize_queued = true
	call_deferred("_flush_timeline_resize")


func _flush_timeline_resize() -> void:
	_timeline_resize_queued = false
	_refresh_timeline_preview()


func _on_enemy_field_resized() -> void:
	if _enemy_field_resize_queued:
		return
	_enemy_field_resize_queued = true
	call_deferred("_flush_enemy_field_resize")


func _flush_enemy_field_resize() -> void:
	_enemy_field_resize_queued = false
	_rebuild_enemy_field()


func _refresh_timeline_preview() -> void:
	if turn_order_hbox == null:
		return
	for child in turn_order_hbox.get_children():
		turn_order_hbox.remove_child(child)
		child.queue_free()
	_turn_order_nodes.clear()

	var bm: BattleManager = controller.battle_manager
	if bm == null:
		return

	var bar_w := 0.0
	if turn_order_bar != null and turn_order_bar.size.x > 20.0:
		bar_w = turn_order_bar.size.x - 16.0
	else:
		var vp_w := get_viewport_rect().size.x
		bar_w = (vp_w - 40.0) if vp_w > 0.0 else 1240.0
	var slot_step := TURN_ICON_SIZE + TURN_ICON_SEPARATION
	var max_visible_icons := maxi(1, int(floor((bar_w + TURN_ICON_SEPARATION) / float(slot_step))))

	var order: PackedInt32Array = bm.get_timeline_preview()
	var shown := 0
	for id in order:
		if shown >= max_visible_icons:
			break
		var state: BattlerState = bm.get_battler_state(id)
		if state == null or not state.is_alive():
			continue
		var icon_card := _create_turn_order_icon(state, shown == 0)
		turn_order_hbox.add_child(icon_card)
		_turn_order_nodes[id] = icon_card
		shown += 1

	_refresh_highlight_states()


func _create_turn_order_icon(state: BattlerState, is_next_actor: bool) -> PanelContainer:
	var id := state.get_instance_id()
	var is_ally := (state.get_team() == BattleManager.BATTLE_TEAM_PLAYER)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(TURN_ICON_SIZE, TURN_ICON_SIZE)
	panel.pivot_offset = Vector2(TURN_ICON_SIZE * 0.5, TURN_ICON_SIZE * 0.5)
	panel.tooltip_text = _get_battler_display_with_suffix(state)
	panel.mouse_entered.connect(_on_battler_hover_entered.bind(id))
	panel.mouse_exited.connect(_on_battler_hover_exited.bind(id))
	panel.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_on_select_target(id, state.get_team())
	)

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.12, 0.20, 0.36, 0.95) if is_ally else Color(0.32, 0.12, 0.14, 0.95)
	style.border_color = Color(0.35, 0.68, 1.0) if is_ally else Color(0.95, 0.35, 0.35)
	style.border_width_left = 3 if is_next_actor else 2
	style.border_width_top = 3 if is_next_actor else 2
	style.border_width_right = 3 if is_next_actor else 2
	style.border_width_bottom = 3 if is_next_actor else 2
	style.corner_radius_top_left = 6
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_left = 6
	style.corner_radius_bottom_right = 6
	style.content_margin_left = 2
	style.content_margin_right = 2
	style.content_margin_top = 2
	style.content_margin_bottom = 2
	panel.add_theme_stylebox_override("panel", style)
	panel.set_meta("base_style", style)
	panel.set_meta("is_ally", is_ally)
	panel.set_meta("is_next", is_next_actor)

	var inner := Control.new()
	inner.set_anchors_preset(Control.PRESET_FULL_RECT)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(inner)

	var tex := _get_battler_face_texture(state, true)
	if tex != null:
		var trect := TextureRect.new()
		trect.set_anchors_preset(Control.PRESET_FULL_RECT)
		trect.texture = tex
		trect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		trect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		trect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		trect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not is_ally:
			_EnemyGraphicHelper.apply_color_material(trect, state.get_source_data())
		inner.add_child(trect)
	else:
		var init_lbl := Label.new()
		init_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
		init_lbl.text = state.get_display_name().left(2)
		init_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		init_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		init_lbl.add_theme_font_size_override("font_size", 14)
		init_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(init_lbl)

	var suffix := str(_enemy_suffix_map.get(id, ""))
	if not suffix.is_empty():
		var badge := Label.new()
		badge.text = suffix
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		badge.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		badge.set_anchors_preset(Control.PRESET_FULL_RECT)
		badge.add_theme_font_size_override("font_size", 11)
		badge.add_theme_color_override("font_color", Color(1.0, 0.95, 0.65))
		badge.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.95))
		badge.add_theme_constant_override("outline_size", 3)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(badge)

	return panel


# ============================================================================
# 2. 中央部：敵表示エリア
# ============================================================================

func _rebuild_enemy_field() -> void:
	if enemy_field_area == null:
		return
	for id_var in _enemy_nodes.keys():
		var prev_en: Control = _enemy_nodes[id_var] as Control
		if prev_en != null and is_instance_valid(prev_en) and prev_en.has_meta("status_entries"):
			_cached_status_entries[int(id_var)] = prev_en.get_meta("status_entries")
	for child in enemy_field_area.get_children():
		enemy_field_area.remove_child(child)
		child.queue_free()
	_enemy_nodes.clear()

	var bm: BattleManager = controller.battle_manager
	if bm == null:
		return

	var enemies: Array[BattlerState] = []
	for st: BattlerState in bm.get_all_battler_states():
		if st != null and st.get_team() == BattleManager.BATTLE_TEAM_ENEMY:
			enemies.append(st)

	if enemies.is_empty():
		return

	var field_size := enemy_field_area.size
	if field_size.x < 100.0 or field_size.y < 100.0:
		var vp := get_viewport_rect().size
		field_size = Vector2(vp.x - 24.0 if vp.x > 0.0 else 1256.0, 320.0)

	var db_positions := _resolve_troop_enemy_positions(EnemyTroopData.MAX_TROOP_ENEMIES)
	var sprite_sizes: Array[Vector2] = []
	var node_sizes: Array[Vector2] = []
	var slot_indices: Array[int] = []
	for i in range(enemies.size()):
		var st := enemies[i]
		var s_sz := _compute_enemy_sprite_size(st, field_size)
		sprite_sizes.append(s_sz)
		var w := maxf(s_sz.x, 108.0)
		var h := s_sz.y + 48.0 # 頭上名 + 足元HPバー・数値の領域
		node_sizes.append(Vector2(w, h))
		var sidx := st.get_troop_slot_index()
		slot_indices.append(sidx if sidx >= 0 else i)

	var positions := _compute_all_enemy_positions(enemies.size(), field_size, db_positions, node_sizes, slot_indices)
	var draw_items: Array[Dictionary] = []
	for i in range(enemies.size()):
		var st := enemies[i]
		var enemy_node := _create_enemy_field_node(st, sprite_sizes[i], node_sizes[i])
		enemy_node.position = positions[i]
		enemy_field_area.add_child(enemy_node)
		_enemy_nodes[st.get_instance_id()] = enemy_node
		var feet_y := positions[i].y + node_sizes[i].y - ENEMY_SPRITE_FEET_OFFSET_FROM_BOTTOM
		draw_items.append({
			"node": enemy_node,
			"feet_y": feet_y,
			"slot_index": slot_indices[i],
		})

	_apply_enemy_draw_order(draw_items)
	_refresh_highlight_states()


func _apply_enemy_draw_order(draw_items: Array[Dictionary]) -> void:
	# 足元Y座標が大きいほど手前（前面）に描画し、同値の場合はスロット番号が大きい方を手前にする。
	# z_index は相対値 0..9 の範囲内に収め、エフェクト (50) / ポップアップ (80) より背面を維持する。
	draw_items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ay: float = float(a["feet_y"])
		var by: float = float(b["feet_y"])
		if not is_equal_approx(ay, by):
			return ay < by
		return int(a["slot_index"]) < int(b["slot_index"])
	)
	for order_idx in range(draw_items.size()):
		var node := draw_items[order_idx]["node"] as Control
		if node == null or not is_instance_valid(node):
			continue
		node.z_as_relative = true
		node.z_index = order_idx
		if enemy_field_area != null and node.get_parent() == enemy_field_area:
			enemy_field_area.move_child(node, order_idx)


func _compute_enemy_sprite_size(state: BattlerState, field_size: Vector2) -> Vector2:
	var tex := _get_enemy_sprite_texture(state)
	if tex == null:
		return Vector2(64.0, 64.0)
	var sc := _EnemyGraphicHelper.get_enemy_scale(state.get_source_data())
	var raw_w := maxf(16.0, float(tex.get_width()) * sc)
	var raw_h := maxf(16.0, float(tex.get_height()) * sc)
	var max_w := maxf(80.0, field_size.x - 32.0)
	var max_h := maxf(80.0, field_size.y - 56.0)
	var fit_ratio := minf(1.0, minf(max_w / raw_w, max_h / raw_h))
	return Vector2(raw_w * fit_ratio, raw_h * fit_ratio)


const ENEMY_FOOT_UI_HEIGHT := 26.0
const ENEMY_VB_SEPARATION := 2.0
const ENEMY_SPRITE_FEET_OFFSET_FROM_BOTTOM := ENEMY_FOOT_UI_HEIGHT + ENEMY_VB_SEPARATION


func _compute_all_enemy_positions(
		total: int,
		field_size: Vector2,
		db_positions: Array[Vector2],
		node_sizes: Array[Vector2],
		slot_indices: Array[int] = []) -> Array[Vector2]:
	var positions: Array[Vector2] = []
	positions.resize(total)

	# 自動整列位置を計算（後列/上段 = スロット6〜10 (5..9)、前列/下段 = スロット1〜5 (0..4)）
	var back_row: Array[int] = []
	var front_row: Array[int] = []
	for i in range(total):
		var sidx_for_row: int = slot_indices[i] if i < slot_indices.size() else i
		if sidx_for_row >= 5:
			back_row.append(i)
		else:
			front_row.append(i)

	var sort_by_slot := func(a: int, b: int) -> bool:
		var sa: int = slot_indices[a] if a < slot_indices.size() else a
		var sb: int = slot_indices[b] if b < slot_indices.size() else b
		return sa < sb
	back_row.sort_custom(sort_by_slot)
	front_row.sort_custom(sort_by_slot)

	var row_groups: Array = []
	if not back_row.is_empty():
		row_groups.append(back_row)
	if not front_row.is_empty():
		row_groups.append(front_row)

	var row_heights: Array[float] = []
	for grp in row_groups:
		var max_h := 0.0
		for idx_var in grp:
			var idx_i: int = int(idx_var)
			max_h = maxf(max_h, node_sizes[idx_i].y)
		row_heights.append(max_h)

	var total_rows_h := 0.0
	for h in row_heights:
		total_rows_h += h
	if row_groups.size() > 1:
		total_rows_h += 10.0

	var cur_y := maxf(4.0, (field_size.y - total_rows_h) * 0.5)
	for r in range(row_groups.size()):
		var grp: Array = row_groups[r]
		var count_in_row := grp.size()
		var sum_w := 0.0
		for idx_var in grp:
			sum_w += node_sizes[int(idx_var)].x
		var usable_w := maxf(120.0, field_size.x - 32.0)
		var gap_x := clampf((usable_w - sum_w) / float(count_in_row + 1), 6.0, 56.0)
		if sum_w + gap_x * float(maxi(0, count_in_row - 1)) > usable_w and count_in_row > 1:
			gap_x = (usable_w - sum_w) / float(count_in_row - 1)
		var row_w := sum_w + gap_x * float(maxi(0, count_in_row - 1))
		# 千鳥配置: 複数段ある場合、後列（上段）を少し横にずらして前列との画像重なりを軽減
		var stagger_offset := 0.0
		if row_groups.size() >= 2:
			stagger_offset = 18.0 if r == 0 else -18.0
		var cur_x := (field_size.x - row_w) * 0.5 + stagger_offset
		var row_h := row_heights[r]

		for idx_var in grp:
			var idx: int = int(idx_var)
			var nsz := node_sizes[idx]
			# 同行内では足元基準で揃える（背の高い敵・低い敵が並んでも地面が揃う）
			var y := cur_y + (row_h - nsz.y)
			y = clampf(y, 2.0, maxf(2.0, field_size.y - nsz.y - 2.0))
			var x := clampf(cur_x, 4.0, maxf(4.0, field_size.x - nsz.x - 4.0))
			positions[idx] = Vector2(x, y)
			cur_x += nsz.x + gap_x
		cur_y += row_h + 10.0

	# DB座標が設定されているスロットは該当スロット番号 (0..9) のDB座標優先（足元・下端中央基準）
	for i in range(total):
		var sidx: int = slot_indices[i] if i < slot_indices.size() else i
		if sidx < 0 or sidx >= db_positions.size():
			continue
		var p := db_positions[sidx]
		if p != Vector2.ZERO:
			var nsz := node_sizes[i]
			var feet_from_top := nsz.y - ENEMY_SPRITE_FEET_OFFSET_FROM_BOTTOM
			var cx := clampf(p.x - nsz.x * 0.5, 4.0, maxf(4.0, field_size.x - nsz.x - 4.0))
			var cy := clampf(p.y - feet_from_top, 2.0, maxf(2.0, field_size.y - nsz.y - 2.0))
			positions[i] = Vector2(cx, cy)

	return positions


func _resolve_troop_enemy_positions(enemy_count: int) -> Array[Vector2]:
	var result: Array[Vector2] = []
	var bm: BattleManager = controller.battle_manager
	if bm == null or bm.enemy_troop_database == null or _current_troop_id.is_empty():
		return result
	var troop: EnemyTroopData = bm.enemy_troop_database.get_troop_by_id(_current_troop_id)
	if troop == null:
		return result

	var count := mini(maxi(enemy_count, 0), EnemyTroopData.MAX_TROOP_ENEMIES)
	for i in range(count):
		result.append(troop.get_enemy_position(i))
	return result


func _create_enemy_field_node(state: BattlerState, sprite_size: Vector2, node_size: Vector2) -> Control:
	var id := state.get_instance_id()
	var alive := state.is_alive()

	# 敵画像の周りに外枠を持たない透明ルートコンテナ
	var root_ctrl := Control.new()
	root_ctrl.custom_minimum_size = node_size
	root_ctrl.size = node_size
	root_ctrl.modulate = Color(1, 1, 1, 1) if alive else Color(0.55, 0.55, 0.60, 0.45)
	root_ctrl.mouse_entered.connect(_on_battler_hover_entered.bind(id))
	root_ctrl.mouse_exited.connect(_on_battler_hover_exited.bind(id))
	root_ctrl.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			if state.is_alive():
				_on_select_target(id, BattleManager.BATTLE_TEAM_ENEMY)
	)

	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.alignment = BoxContainer.ALIGNMENT_END
	vb.add_theme_constant_override("separation", int(ENEMY_VB_SEPARATION))
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctrl.add_child(vb)

	# 頭上情報：名前 + 識別記号（背景ピルのみ、画像周りの枠なし）
	var head_center := CenterContainer.new()
	head_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(head_center)

	var name_pill := PanelContainer.new()
	name_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pill_style := StyleBoxFlat.new()
	pill_style.bg_color = Color(0.05, 0.07, 0.12, 0.72)
	pill_style.border_color = Color(0.35, 0.40, 0.52, 0.0)
	pill_style.set_border_width_all(1)
	pill_style.set_corner_radius_all(4)
	pill_style.content_margin_left = 6
	pill_style.content_margin_right = 6
	pill_style.content_margin_top = 1
	pill_style.content_margin_bottom = 1
	name_pill.add_theme_stylebox_override("panel", pill_style)
	head_center.add_child(name_pill)

	var name_lbl := Label.new()
	var base_name := _get_battler_display_with_suffix(state)
	var max_sh: int = state.get_max_shield()
	name_lbl.text = ("%s [盾:%d]" % [base_name, state.get_current_shield()]) if (max_sh > 0 and alive) else base_name
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.add_theme_font_size_override("font_size", 12)
	name_lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.95))
	name_lbl.add_theme_constant_override("outline_size", 3)
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_pill.add_child(name_lbl)

	# 中央：一枚絵（枠なし・実寸×拡大率、ドット絵くっきり表示）
	var sprite_center := CenterContainer.new()
	sprite_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(sprite_center)

	var sprite_box := Control.new()
	sprite_box.custom_minimum_size = sprite_size
	sprite_box.size = sprite_size
	sprite_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sprite_center.add_child(sprite_box)

	var visual_node: CanvasItem = null
	var enemy_tex := _get_enemy_sprite_texture(state)
	if enemy_tex != null:
		var trect := TextureRect.new()
		trect.set_anchors_preset(Control.PRESET_FULL_RECT)
		trect.texture = enemy_tex
		trect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		trect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		trect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		trect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_EnemyGraphicHelper.apply_color_material(trect, state.get_source_data())
		sprite_box.add_child(trect)
		visual_node = trect
	else:
		var placeholder := PanelContainer.new()
		placeholder.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		placeholder.custom_minimum_size = Vector2(64, 64)
		placeholder.offset_left = -32
		placeholder.offset_top = -64
		placeholder.offset_right = 32
		placeholder.offset_bottom = 0
		placeholder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ph_style := StyleBoxFlat.new()
		ph_style.bg_color = Color(0.28, 0.14, 0.18, 0.85)
		ph_style.border_color = Color(0.75, 0.35, 0.38, 0.9)
		ph_style.set_border_width_all(1)
		ph_style.set_corner_radius_all(10)
		placeholder.add_theme_stylebox_override("panel", ph_style)
		sprite_box.add_child(placeholder)

		var ph_lbl := Label.new()
		ph_lbl.text = state.get_display_name().left(3)
		ph_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ph_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		ph_lbl.add_theme_font_size_override("font_size", 14)
		ph_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		placeholder.add_child(ph_lbl)
		visual_node = placeholder

	# 状態アイコン（敵スプライト左下）
	var enemy_status_entries: Array = _resolve_displayable_status_entries_for_ui(state)
	var badge_sz := STATUS_ICON_DISPLAY_SIZE + STATUS_BADGE_BORDER * 2
	var status_badge := _create_status_badge_widget(state, enemy_status_entries)
	status_badge.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	status_badge.offset_left = 0
	status_badge.offset_bottom = 0
	status_badge.offset_top = -badge_sz
	status_badge.offset_right = badge_sz
	sprite_box.add_child(status_badge)

	# 足元情報：HPゲージ + HP/シールド値
	var foot_center := CenterContainer.new()
	foot_center.custom_minimum_size = Vector2(0.0, ENEMY_FOOT_UI_HEIGHT)
	foot_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(foot_center)

	var foot_vb := VBoxContainer.new()
	foot_vb.custom_minimum_size = Vector2(clampf(sprite_size.x, 88.0, 160.0), 0.0)
	foot_vb.add_theme_constant_override("separation", 1)
	foot_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot_center.add_child(foot_vb)

	var ui_snap: Dictionary = controller.get_ui_display_snapshot(id) if controller != null else {}
	var disp_alive: bool = bool(ui_snap.get("alive", alive))
	var disp_hp: int = int(ui_snap.get("hp", state.get_current_hp()))
	var disp_max_hp: int = int(ui_snap.get("max_hp", state.get_max_hp()))
	var disp_shield: int = int(ui_snap.get("shield", state.get_current_shield()))
	var disp_max_shield: int = int(ui_snap.get("max_shield", state.get_max_shield()))
	var hp_bar := ProgressBar.new()
	hp_bar.min_value = 0
	hp_bar.max_value = max(1, disp_max_hp)
	hp_bar.value = disp_hp
	hp_bar.show_percentage = false
	hp_bar.custom_minimum_size = Vector2(0, 6)
	hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hp_bg := StyleBoxFlat.new()
	hp_bg.bg_color = Color(0.06, 0.08, 0.12, 0.85)
	hp_bg.set_corner_radius_all(2)
	hp_bar.add_theme_stylebox_override("background", hp_bg)
	var hp_fill := StyleBoxFlat.new()
	hp_fill.bg_color = Color(0.86, 0.28, 0.28)
	hp_fill.set_corner_radius_all(2)
	hp_bar.add_theme_stylebox_override("fill", hp_fill)
	foot_vb.add_child(hp_bar)

	var foot_lbl := Label.new()
	var shield_val := disp_shield if not ui_snap.is_empty() else _get_battler_shield_value(state)
	var hp_text := "HP %d" % disp_hp
	if shield_val > 0 and disp_max_shield > 0:
		hp_text += " | 盾:%d" % shield_val
	if not disp_alive:
		hp_text = "[撃破]"
	foot_lbl.text = hp_text
	foot_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot_lbl.add_theme_font_size_override("font_size", 11)
	foot_lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.95))
	foot_lbl.add_theme_constant_override("outline_size", 3)
	foot_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot_vb.add_child(foot_lbl)

	root_ctrl.set_meta("sprite_box", sprite_box)
	root_ctrl.set_meta("status_badge", status_badge)
	root_ctrl.set_meta("status_entries", enemy_status_entries)
	root_ctrl.set_meta("foot_lbl", foot_lbl)
	root_ctrl.set_meta("name_pill_style", pill_style)
	root_ctrl.set_meta("name_lbl", name_lbl)
	root_ctrl.set_meta("base_name", base_name)
	root_ctrl.set_meta("visual_node", visual_node)
	if visual_node is Control:
		var vc := visual_node as Control
		root_ctrl.set_meta("base_visual_offsets", Vector4(vc.offset_left, vc.offset_top, vc.offset_right, vc.offset_bottom))
	root_ctrl.set_meta("sprite_height", sprite_size.y)

	if state.is_escaped():
		_enemy_defeat_anim_states.erase(id)
		root_ctrl.visible = false
	elif alive or (controller != null and controller.is_ko_visual_deferred(id)):
		# 生存中、またはダメージポップアップ待ち（撃破演出の開始前）は通常表示を維持する
		_enemy_defeat_anim_states.erase(id)
		_reset_enemy_node_visual_to_alive(root_ctrl)
	else:
		var anim_state: Dictionary = _enemy_defeat_anim_states.get(id, {})
		if anim_state.is_empty():
			var src_data: BattlerData = state.get_source_data()
			var eff: int = src_data.defeat_effect if src_data != null else BattlerData.DEFEAT_EFFECT_NORMAL
			anim_state = {
				"effect": eff,
				"elapsed": 999.0,
				"finished": true,
				"collapse_started": true,
				"next_loop_se_time": 999.0,
			}
		_apply_enemy_defeat_visual_to_node(root_ctrl, anim_state)
	return root_ctrl


func _reset_enemy_node_visual_to_alive(enode: Control) -> void:
	if enode == null or not is_instance_valid(enode):
		return
	enode.visible = true
	enode.modulate = Color(1.0, 1.0, 1.0, 1.0)
	var sprite_box: Control = enode.get_meta("sprite_box", null) as Control
	if sprite_box != null and is_instance_valid(sprite_box):
		sprite_box.clip_contents = false
	var visual_node: CanvasItem = enode.get_meta("visual_node", null) as CanvasItem
	if visual_node != null and is_instance_valid(visual_node):
		visual_node.modulate = Color(1.0, 1.0, 1.0, 1.0)
		if visual_node is Control and enode.has_meta("base_visual_offsets"):
			var vc := visual_node as Control
			var offs: Vector4 = enode.get_meta("base_visual_offsets")
			vc.offset_left = offs.x
			vc.offset_top = offs.y
			vc.offset_right = offs.z
			vc.offset_bottom = offs.w


func _start_enemy_defeat_animation(battler_id: int, state: BattlerState) -> void:
	if state == null or state.get_team() != BattleManager.BATTLE_TEAM_ENEMY or state.is_escaped():
		return
	var src: BattlerData = state.get_source_data()
	var eff: int = src.defeat_effect if src != null else BattlerData.DEFEAT_EFFECT_NORMAL
	var anim_state := {
		"effect": eff,
		"elapsed": 0.0,
		"finished": (eff == BattlerData.DEFEAT_EFFECT_INSTANT or eff == BattlerData.DEFEAT_EFFECT_KEEP),
		"collapse_started": false,
		"next_loop_se_time": DEFEAT_BOSS_FLASH_SEC + DEFEAT_BOSS_LOOP_SE_INTERVAL_SEC,
	}
	_enemy_defeat_anim_states[battler_id] = anim_state
	if eff == BattlerData.DEFEAT_EFFECT_BOSS:
		var sys_db := _get_battle_system_db()
		if sys_db != null:
			AudioManager.play_system_se_direct(&"boss_defeat_flash_se_id", sys_db, _get_battle_se_db())
	if _enemy_nodes.has(battler_id):
		_apply_enemy_defeat_visual_to_node(_enemy_nodes[battler_id] as Control, anim_state)


func _update_enemy_defeat_animations(delta: float) -> void:
	if _enemy_defeat_anim_states.is_empty():
		return
	var bm: BattleManager = controller.battle_manager if controller != null else null
	var to_erase: Array[int] = []
	for id_var in _enemy_defeat_anim_states.keys():
		var bid: int = int(id_var)
		var st: BattlerState = bm.get_battler_state(bid) if bm != null else null
		if st == null or st.is_alive() or st.is_escaped():
			to_erase.append(bid)
			if _enemy_nodes.has(bid):
				var enode_alive: Control = _enemy_nodes[bid] as Control
				if st != null and st.is_alive():
					_reset_enemy_node_visual_to_alive(enode_alive)
				elif enode_alive != null and is_instance_valid(enode_alive):
					enode_alive.visible = false
			continue
		var anim_state: Dictionary = _enemy_defeat_anim_states[bid]
		if bool(anim_state.get("finished", false)):
			continue
		var eff: int = int(anim_state.get("effect", BattlerData.DEFEAT_EFFECT_NORMAL))
		var elapsed: float = float(anim_state.get("elapsed", 0.0)) + delta
		anim_state["elapsed"] = elapsed
		if eff == BattlerData.DEFEAT_EFFECT_NORMAL:
			if elapsed >= DEFEAT_NORMAL_FLASH_SEC + DEFEAT_NORMAL_FADE_SEC:
				anim_state["finished"] = true
		elif eff == BattlerData.DEFEAT_EFFECT_BOSS:
			var sys_db := _get_battle_system_db()
			var se_db := _get_battle_se_db()
			if not bool(anim_state.get("collapse_started", false)) and elapsed >= DEFEAT_BOSS_FLASH_SEC:
				anim_state["collapse_started"] = true
				anim_state["next_loop_se_time"] = DEFEAT_BOSS_FLASH_SEC + DEFEAT_BOSS_LOOP_SE_INTERVAL_SEC
				if sys_db != null:
					AudioManager.play_system_se_direct(&"boss_defeat_collapse_start_se_id", sys_db, se_db)
					AudioManager.play_system_se_direct(&"boss_defeat_collapse_loop_se_id", sys_db, se_db)
			var total_boss_sec := DEFEAT_BOSS_FLASH_SEC + DEFEAT_BOSS_COLLAPSE_SEC
			if bool(anim_state.get("collapse_started", false)) and elapsed < total_boss_sec:
				var next_loop_t: float = float(anim_state.get("next_loop_se_time", total_boss_sec))
				while elapsed >= next_loop_t and next_loop_t < total_boss_sec:
					if sys_db != null:
						AudioManager.play_system_se_direct(&"boss_defeat_collapse_loop_se_id", sys_db, se_db)
					next_loop_t += DEFEAT_BOSS_LOOP_SE_INTERVAL_SEC
				anim_state["next_loop_se_time"] = next_loop_t
			if elapsed >= total_boss_sec:
				anim_state["finished"] = true
		else:
			anim_state["finished"] = true

		if _enemy_nodes.has(bid):
			_apply_enemy_defeat_visual_to_node(_enemy_nodes[bid] as Control, anim_state)

	for bid in to_erase:
		_enemy_defeat_anim_states.erase(bid)


func _apply_enemy_defeat_visual_to_node(enode: Control, anim_state: Dictionary) -> void:
	if enode == null or not is_instance_valid(enode):
		return
	var eff: int = int(anim_state.get("effect", BattlerData.DEFEAT_EFFECT_NORMAL))
	var elapsed: float = float(anim_state.get("elapsed", 0.0))
	var finished: bool = bool(anim_state.get("finished", false))
	var sprite_box: Control = enode.get_meta("sprite_box", null) as Control
	var visual_node: CanvasItem = enode.get_meta("visual_node", null) as CanvasItem
	var offs: Vector4 = enode.get_meta("base_visual_offsets", Vector4.ZERO)
	var sprite_h: float = maxf(32.0, float(enode.get_meta("sprite_height", 64.0)))
	if sprite_box != null and is_instance_valid(sprite_box) and sprite_box.size.y > 8.0:
		sprite_h = sprite_box.size.y

	match eff:
		BattlerData.DEFEAT_EFFECT_INSTANT:
			enode.visible = false
			enode.modulate = Color(1.0, 1.0, 1.0, 0.0)
		BattlerData.DEFEAT_EFFECT_KEEP:
			enode.visible = true
			enode.modulate = Color(0.55, 0.55, 0.60, 0.85)
			if sprite_box != null and is_instance_valid(sprite_box):
				sprite_box.clip_contents = false
			if visual_node != null and is_instance_valid(visual_node):
				visual_node.modulate = Color(1.0, 1.0, 1.0, 1.0)
				if visual_node is Control:
					var vc_k := visual_node as Control
					vc_k.offset_left = offs.x
					vc_k.offset_top = offs.y
					vc_k.offset_right = offs.z
					vc_k.offset_bottom = offs.w
		BattlerData.DEFEAT_EFFECT_BOSS:
			if finished:
				enode.visible = false
				enode.modulate = Color(1.0, 1.0, 1.0, 0.0)
				if sprite_box != null and is_instance_valid(sprite_box):
					sprite_box.clip_contents = true
				return
			enode.visible = true
			if elapsed < DEFEAT_BOSS_FLASH_SEC:
				enode.modulate = Color(1.0, 1.0, 1.0, 1.0)
				if sprite_box != null and is_instance_valid(sprite_box):
					sprite_box.clip_contents = false
				if visual_node != null and is_instance_valid(visual_node):
					var flash_on := sin(elapsed * 42.0) >= 0.0
					visual_node.modulate = Color(3.2, 3.2, 3.2, 1.0) if flash_on else Color(2.4, 0.40, 0.40, 1.0)
					if visual_node is Control:
						var vc_bf := visual_node as Control
						var shake_x := sin(elapsed * 65.0) * 4.0
						vc_bf.offset_left = offs.x + shake_x
						vc_bf.offset_right = offs.z + shake_x
						vc_bf.offset_top = offs.y
						vc_bf.offset_bottom = offs.w
			else:
				var progress := clampf((elapsed - DEFEAT_BOSS_FLASH_SEC) / DEFEAT_BOSS_COLLAPSE_SEC, 0.0, 1.0)
				enode.modulate = Color(1.0, 1.0, 1.0, 1.0 - progress * 0.25)
				if sprite_box != null and is_instance_valid(sprite_box):
					sprite_box.clip_contents = true
				if visual_node != null and is_instance_valid(visual_node):
					visual_node.modulate = Color(
						lerpf(1.6, 0.9, progress),
						lerpf(0.7, 0.35, progress),
						lerpf(0.7, 0.35, progress),
						1.0
					)
					if visual_node is Control:
						var vc_bc := visual_node as Control
						var sink_y := progress * sprite_h
						var shake_x := sin(elapsed * 55.0) * 5.0 * (1.0 - progress * 0.4)
						vc_bc.offset_left = offs.x + shake_x
						vc_bc.offset_right = offs.z + shake_x
						vc_bc.offset_top = offs.y + sink_y
						vc_bc.offset_bottom = offs.w + sink_y
		_:
			# DEFEAT_EFFECT_NORMAL: 一瞬真っ赤 → フェードアウト → 消滅
			if finished:
				enode.visible = false
				enode.modulate = Color(1.0, 1.0, 1.0, 0.0)
				return
			enode.visible = true
			if sprite_box != null and is_instance_valid(sprite_box):
				sprite_box.clip_contents = false
			if elapsed < DEFEAT_NORMAL_FLASH_SEC:
				enode.modulate = Color(1.0, 1.0, 1.0, 1.0)
				if visual_node != null and is_instance_valid(visual_node):
					visual_node.modulate = Color(3.0, 0.12, 0.12, 1.0)
			else:
				var fade_t := clampf((elapsed - DEFEAT_NORMAL_FLASH_SEC) / DEFEAT_NORMAL_FADE_SEC, 0.0, 1.0)
				enode.modulate = Color(1.0, 1.0, 1.0, 1.0 - fade_t)
				if visual_node != null and is_instance_valid(visual_node):
					visual_node.modulate = Color(
						lerpf(2.2, 1.0, fade_t),
						lerpf(0.25, 0.45, fade_t),
						lerpf(0.25, 0.45, fade_t),
						1.0
					)


# ============================================================================
# 3. 下部：味方ステータスウィンドウ（5列×2段、左右2ペイン）
# ============================================================================

func _rebuild_party_grid() -> void:
	if party_grid == null:
		return
	# 再構築前の確定済みグローバル矩形・状態アイコン一覧を退避
	var cur_frame := Engine.get_process_frames()
	for id_var in _battler_cards.keys():
		var prev_entry: Dictionary = _battler_cards[id_var]
		if prev_entry.has("status_entries"):
			_cached_status_entries[int(id_var)] = prev_entry["status_entries"]
	if _party_grid_layout_frame != cur_frame:
		for id_var in _battler_cards.keys():
			var prev_card: Control = _battler_cards[id_var].get("wrapper", null) as Control
			if prev_card != null and is_instance_valid(prev_card):
				var pr := prev_card.get_global_rect()
				if pr.size.x > 10.0 and pr.size.y > 10.0:
					_cached_ally_card_rects[int(id_var)] = pr
	_party_grid_layout_frame = cur_frame
	for child in party_grid.get_children():
		party_grid.remove_child(child)
		child.queue_free()
	_battler_cards.clear()

	var bm: BattleManager = controller.battle_manager
	if bm == null:
		return

	var allies: Array[BattlerState] = []
	for st: BattlerState in bm.get_all_battler_states():
		if st != null and st.get_team() == BattleManager.BATTLE_TEAM_PLAYER:
			allies.append(st)
			if allies.size() >= 10:
				break

	# システムDBの横列・縦列設定（formation_row / formation_col）に従ってグリッド配置する
	if allies.is_empty():
		party_grid.columns = 1
		_refresh_highlight_states()
		_update_status_icon_rotations()
		return

	var max_row := 0
	var max_col := 0
	var cell_map: Dictionary = {}
	for st in allies:
		var r := maxi(st.get_formation_row(), 0)
		var c := clampi(st.get_formation_col(), 0, 4)
		max_row = maxi(max_row, r)
		max_col = maxi(max_col, c)
		var key := Vector2i(r, c)
		if not cell_map.has(key):
			cell_map[key] = []
		(cell_map[key] as Array).append(st)

	var grid_cols := clampi(max_col + 1, 1, 5)
	party_grid.columns = grid_cols
	for r in range(max_row + 1):
		for c in range(grid_cols):
			var key := Vector2i(r, c)
			if not cell_map.has(key):
				var spacer := Control.new()
				spacer.custom_minimum_size = Vector2(ALLY_CARD_MIN_SIZE.x, 1.0)
				spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
				party_grid.add_child(spacer)
				continue
			var members: Array = cell_map[key]
			if members.size() == 1:
				var wrapper := _create_ally_status_window(members[0] as BattlerState)
				party_grid.add_child(wrapper)
			else:
				var stack := VBoxContainer.new()
				stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				stack.add_theme_constant_override("separation", 4)
				for st_var in members:
					stack.add_child(_create_ally_status_window(st_var as BattlerState))
				party_grid.add_child(stack)

	_refresh_highlight_states()
	_update_status_icon_rotations()


func _create_ally_status_window(state: BattlerState) -> Control:
	var id := state.get_instance_id()
	var is_atb := (controller.battle_manager != null and controller.battle_manager.battle_mode == BattleManager.BATTLE_MODE_ATB)

	var wrapper := Control.new()
	wrapper.custom_minimum_size = ALLY_CARD_MIN_SIZE
	wrapper.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.mouse_entered.connect(_on_battler_hover_entered.bind(id))
	panel.mouse_exited.connect(_on_battler_hover_exited.bind(id))
	panel.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_on_select_target(id, BattleManager.BATTLE_TEAM_PLAYER)
	)
	wrapper.add_child(panel)

	var style := WindowSkinHelper.create_window_stylebox(
		12.0,
		9.0,
		12.0,
		12.0,
		"",
		Color.WHITE if state.is_alive() else Color(0.62, 0.62, 0.68, 0.88)
	)
	panel.add_theme_stylebox_override("panel", style)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", -3)
	root_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(root_vb)

	# --- 上ペイン：名前（横幅いっぱい・左詰め、自動縮小/クリッピング） ---
	var upper_pane := VBoxContainer.new()
	upper_pane.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	upper_pane.add_theme_constant_override("separation", 2)
	upper_pane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_vb.add_child(upper_pane)

	var name_lbl := Label.new()
	var suffix_tag := ""
	if state.is_escaped():
		suffix_tag = " [逃]"
	elif not state.is_alive():
		suffix_tag = " [不能]"
	elif state.get_is_guarding():
		suffix_tag = " [防]"
	var row_tag := "[後]" if state.is_back_row() else "[前]"
	name_lbl.text = "%s %s%s" % [row_tag, state.get_display_name(), suffix_tag]
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	name_lbl.clip_text = true
	name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fit_label_font_to_width(name_lbl, ALLY_CARD_MIN_SIZE.x - 24.0, 16, 11)
	upper_pane.add_child(name_lbl)

	# --- 下段：左ペイン（顔画像+状態異常）＋右ペイン（ゲージ4種） ---
	var root_hb := HBoxContainer.new()
	root_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_hb.add_theme_constant_override("separation", 3)
	root_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_vb.add_child(root_hb)

	# --- 左ペイン：正方形の顔画像 + 左下隅の状態異常アイコン ---
	var left_pane := Control.new()
	left_pane.custom_minimum_size = Vector2(88, 88)
	left_pane.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	left_pane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_hb.add_child(left_pane)

	var face_bg := PanelContainer.new()
	face_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	face_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var face_style := StyleBoxFlat.new()
	face_style.bg_color = Color(0.08, 0.10, 0.16, 0.9)
	face_style.border_color = Color(0.22, 0.45, 0.85, 0.8)
	face_style.border_width_left = 1
	face_style.border_width_top = 1
	face_style.border_width_right = 1
	face_style.border_width_bottom = 1
	face_style.corner_radius_top_left = 4
	face_style.corner_radius_top_right = 4
	face_style.corner_radius_bottom_left = 4
	face_style.corner_radius_bottom_right = 4
	face_bg.add_theme_stylebox_override("panel", face_style)
	left_pane.add_child(face_bg)

	var face_tex := _get_battler_face_texture(state, true)
	if face_tex != null:
		var face_rect := TextureRect.new()
		face_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		face_rect.texture = face_tex
		face_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		face_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		face_bg.add_child(face_rect)
	else:
		var face_lbl := Label.new()
		face_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
		face_lbl.text = state.get_display_name().left(2)
		face_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		face_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		face_lbl.add_theme_font_size_override("font_size", 18)
		face_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		face_bg.add_child(face_lbl)

	var badge_sz := STATUS_ICON_DISPLAY_SIZE + STATUS_BADGE_BORDER * 2
	var status_badge := _create_status_badge_widget(state)
	status_badge.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	status_badge.offset_left = 2
	status_badge.offset_bottom = -2
	status_badge.offset_top = -2 - badge_sz
	status_badge.offset_right = 2 + badge_sz
	left_pane.add_child(status_badge)

	# --- 右ペイン：ATB + HP + MP + TP の4段構成 ---
	var right_pane := VBoxContainer.new()
	right_pane.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_pane.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_pane.add_theme_constant_override("separation",-2)
	right_pane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_hb.add_child(right_pane)

	# 2段目：ATBゲージ
	var has_acted: bool = bool(state.call(&"get_has_acted_this_turn")) if state.has_method(&"get_has_acted_this_turn") else false
	var atb_block := _create_compact_gauge_block(
		"ATB",
		"",
		state.get_atb_ratio() if is_atb else (0.0 if has_acted else 1.0),
		1.0,
		Color(0.24, 0.78, 0.96) if is_atb else (Color(0.35, 0.42, 0.52) if has_acted else Color(0.40, 0.85, 0.72)),
		false
	)
	var atb_val_lbl: Label = atb_block["value_label"]
	var atb_bar: ProgressBar = atb_block["bar"]
	if not is_atb:
		atb_val_lbl.text = "済" if has_acted else "待機"
		atb_val_lbl.add_theme_font_size_override("font_size", 12)
	right_pane.add_child(atb_block["container"])

	var ally_snap: Dictionary = controller.get_ui_display_snapshot(id) if controller != null else {}
	var a_hp: int = int(ally_snap.get("hp", state.get_current_hp()))
	var a_mhp: int = int(ally_snap.get("max_hp", state.get_max_hp()))
	var a_mp: int = int(ally_snap.get("mp", state.get_current_mp()))
	var a_mmp: int = int(ally_snap.get("max_mp", state.get_max_mp()))
	var a_tp: float = float(ally_snap.get("tp", state.get_current_tp()))
	var a_mtp: float = float(ally_snap.get("max_tp", state.get_max_tp()))
	# 3段目：HPゲージ（現在値右詰め）
	var hp_block := _create_compact_gauge_block(
		"HP",
		str(a_hp),
		float(a_hp),
		float(max(1, a_mhp)),
		Color(0.20, 0.78, 0.46),
		true
	)
	right_pane.add_child(hp_block["container"])

	# 4段目：MPゲージ（現在値右詰め）
	var mp_block := _create_compact_gauge_block(
		"MP",
		str(a_mp),
		float(a_mp),
		float(max(1, a_mmp)),
		Color(0.28, 0.56, 0.96),
		true
	)
	right_pane.add_child(mp_block["container"])

	# 5段目：TPゲージ（現在値右詰め）
	var tp_str := ("%.1f" % a_tp) if absf(a_tp - roundf(a_tp)) >= 0.05 else ("%d" % int(roundf(a_tp)))
	var tp_block := _create_compact_gauge_block(
		"TP",
		tp_str,
		a_tp,
		float(max(1, a_mtp)),
		Color(0.95, 0.62, 0.18),
		true
	)
	right_pane.add_child(tp_block["container"])

	_battler_cards[id] = {
		"wrapper": wrapper,
		"panel": panel,
		"style": style,
		"atb_bar": atb_bar,
		"atb_val_lbl": atb_val_lbl,
		"status_badge": status_badge,
		"status_entries": _resolve_displayable_status_entries_for_ui(state),
	}
	return wrapper


func _create_compact_gauge_block(
		title: String,
		value_text: String,
		cur_val: float,
		max_val: float,
		fill_color: Color,
		fit_numeric: bool) -> Dictionary:
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", -3)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var top_hb := HBoxContainer.new()
	top_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.add_theme_constant_override("separation", 2)
	top_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(top_hb)

	var title_lbl := Label.new()
	title_lbl.text = title
	title_lbl.add_theme_font_size_override("font_size", 13)
	title_lbl.add_theme_color_override("font_color", Color(0.76, 0.84, 0.96))
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_hb.add_child(title_lbl)

	var val_lbl := Label.new()
	val_lbl.text = value_text
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	val_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if fit_numeric and not value_text.is_empty():
		_fit_label_font_to_width(val_lbl, 76.0, 15, 8)
	else:
		val_lbl.add_theme_font_size_override("font_size", 13)
	top_hb.add_child(val_lbl)

	var bar := ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = maxf(1.0, max_val)
	bar.value = clampf(cur_val, 0.0, maxf(1.0, max_val))
	bar.show_percentage = false
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.custom_minimum_size = Vector2(0, 6)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var bg_style := StyleBoxFlat.new()
	bg_style.bg_color = Color(0.06, 0.08, 0.13, 0.9)
	bg_style.corner_radius_top_left = 2
	bg_style.corner_radius_top_right = 2
	bg_style.corner_radius_bottom_left = 2
	bg_style.corner_radius_bottom_right = 2
	bar.add_theme_stylebox_override("background", bg_style)

	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.corner_radius_top_left = 2
	fill.corner_radius_top_right = 2
	fill.corner_radius_bottom_left = 2
	fill.corner_radius_bottom_right = 2
	bar.add_theme_stylebox_override("fill", fill)
	vb.add_child(bar)

	return {
		"container": vb,
		"value_label": val_lbl,
		"bar": bar,
	}


## 高桁数（64bit整数）の数値ラベル等が左ラベルと重ならないようフォントサイズを自動縮小する
func _fit_label_font_to_width(lbl: Label, max_width: float, default_size: int, min_size: int) -> void:
	if lbl == null:
		return
	var font := lbl.get_theme_font("font")
	if font == null:
		font = ThemeDB.fallback_font
	var chosen := default_size
	if font != null:
		while chosen > min_size:
			var sz := font.get_string_size(lbl.text, HORIZONTAL_ALIGNMENT_LEFT, -1, chosen)
			if sz.x <= max_width:
				break
			chosen -= 1
	lbl.add_theme_font_size_override("font_size", chosen)


func _sync_battler_status_loop_index(battler_id: int, entry_count: int) -> int:
	if entry_count <= 1:
		if battler_id >= 0:
			_battler_status_loop_indices[battler_id] = 0
		return 0
	if battler_id < 0:
		return _status_rotate_step % entry_count
	var cur := int(_battler_status_loop_indices.get(battler_id, 0))
	if cur < 0 or cur >= entry_count:
		cur = 0
	_battler_status_loop_indices[battler_id] = cur
	return cur


func _resolve_displayable_status_entries_for_ui(state: BattlerState) -> Array:
	if state == null:
		return []
	var bid := state.get_instance_id()
	if controller != null and controller.is_ui_snapshot_held() and _cached_status_entries.has(bid):
		return _cached_status_entries[bid] as Array
	var fresh := _get_displayable_status_entries(state)
	_cached_status_entries[bid] = fresh
	return fresh


func _create_status_badge_widget(state: BattlerState, entries_override: Variant = null) -> PanelContainer:
	var badge := PanelContainer.new()
	var badge_sz := STATUS_ICON_DISPLAY_SIZE + STATUS_BADGE_BORDER * 2
	badge.custom_minimum_size = Vector2(badge_sz, badge_sz)
	badge.mouse_filter = Control.MOUSE_FILTER_STOP

	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.07, 0.09, 0.14, 0.85)
	st.border_color = Color(0.85, 0.85, 0.95, 0.9)
	st.set_border_width_all(STATUS_BADGE_BORDER)
	st.set_corner_radius_all(4)
	st.content_margin_left = STATUS_BADGE_BORDER
	st.content_margin_right = STATUS_BADGE_BORDER
	st.content_margin_top = STATUS_BADGE_BORDER
	st.content_margin_bottom = STATUS_BADGE_BORDER
	badge.add_theme_stylebox_override("panel", st)

	var trect := TextureRect.new()
	trect.custom_minimum_size = Vector2(STATUS_ICON_DISPLAY_SIZE, STATUS_ICON_DISPLAY_SIZE)
	trect.set_anchors_preset(Control.PRESET_FULL_RECT)
	trect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	trect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	trect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	trect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_child(trect)

	var lbl := Label.new()
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 10)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.visible = false
	badge.add_child(lbl)

	var battler_id := state.get_instance_id() if state != null else -1
	badge.set_meta("style", st)
	badge.set_meta("icon_rect", trect)
	badge.set_meta("text_lbl", lbl)
	badge.set_meta("battler_id", battler_id)

	var entries: Array = (entries_override as Array) if (entries_override is Array) else _resolve_displayable_status_entries_for_ui(state)
	_apply_status_badge_entry(badge, entries, battler_id)
	return badge


func _apply_status_badge_entry(badge: PanelContainer, entries: Array, battler_id: int = -1) -> void:
	if badge == null or not is_instance_valid(badge):
		return
	var trect: TextureRect = badge.get_meta("icon_rect")
	var lbl: Label = badge.get_meta("text_lbl")
	var bid := battler_id if battler_id >= 0 else int(badge.get_meta("battler_id", -1))

	if entries.is_empty():
		badge.visible = false
		if trect != null:
			trect.texture = null
			trect.visible = false
		if lbl != null:
			lbl.visible = false
		badge.tooltip_text = ""
		if bid >= 0:
			_battler_status_loop_indices.erase(bid)
		return

	var idx := _sync_battler_status_loop_index(bid, entries.size())
	var entry: Dictionary = entries[idx]
	var tex: Texture2D = entry.get("icon", null) as Texture2D
	if tex == null:
		badge.visible = false
		if trect != null:
			trect.texture = null
			trect.visible = false
		if lbl != null:
			lbl.visible = false
		badge.tooltip_text = ""
		return

	badge.visible = true
	var st: StyleBoxFlat = badge.get_meta("style")
	var is_buff := bool(entry.get("is_buff", false))
	if st != null:
		st.border_color = Color(0.35, 0.78, 1.0) if is_buff else Color(0.96, 0.36, 0.36)
	if trect != null:
		trect.texture = tex
		trect.visible = true
	if lbl != null:
		lbl.visible = false

	var tips: PackedStringArray = []
	for e in entries:
		tips.push_back(str(e.get("tooltip", "")))
	badge.tooltip_text = "\n".join(tips)


func _advance_status_icon_rotations() -> void:
	_status_rotate_step += 1
	for id_var in _battler_cards.keys():
		var bid := int(id_var)
		var card: Dictionary = _battler_cards[id_var]
		var entries: Array = card.get("status_entries", [])
		if entries.size() >= 2:
			_battler_status_loop_indices[bid] = (int(_battler_status_loop_indices.get(bid, 0)) + 1) % entries.size()
	for id_var in _enemy_nodes.keys():
		var bid := int(id_var)
		var node: Control = _enemy_nodes[id_var] as Control
		if node != null and is_instance_valid(node):
			var entries: Array = node.get_meta("status_entries", [])
			if entries.size() >= 2:
				_battler_status_loop_indices[bid] = (int(_battler_status_loop_indices.get(bid, 0)) + 1) % entries.size()
	_update_status_icon_rotations()


func _update_status_icon_rotations() -> void:
	for id in _battler_cards.keys():
		var card: Dictionary = _battler_cards[id]
		_apply_status_badge_entry(card.get("status_badge", null), card.get("status_entries", []), int(id))
	for id in _enemy_nodes.keys():
		var node: Control = _enemy_nodes[id] as Control
		if node != null and is_instance_valid(node):
			_apply_status_badge_entry(node.get_meta("status_badge", null), node.get_meta("status_entries", []), int(id))


# ============================================================================
# ハイライト・ホバー連動・ターゲット詳細
# ============================================================================

func _on_battler_hover_entered(battler_id: int) -> void:
	_hovered_battler_id = battler_id
	_refresh_highlight_states()
	_refresh_target_detail_label()


func _on_battler_hover_exited(battler_id: int) -> void:
	if _hovered_battler_id == battler_id:
		_hovered_battler_id = -1
		_refresh_highlight_states()
		_refresh_target_detail_label()


func _refresh_highlight_states() -> void:
	var bm: BattleManager = controller.battle_manager
	var active_id: int = bm.get_active_actor_id() if bm != null else -1

	# 1. 味方ウィンドウ：行動中は枠発光＋上方向スライド、ターゲット対象時はシアン強調
	for id_var in _battler_cards.keys():
		var id: int = int(id_var)
		var card: Dictionary = _battler_cards[id]
		var panel: PanelContainer = card.get("panel", null)
		var style: StyleBox = card.get("style", null)
		if panel == null or not is_instance_valid(panel) or style == null:
			continue
		var is_active: bool = (id == active_id)
		var is_selected: bool = (id == _selected_ally_id)
		var is_hovered: bool = (id == _hovered_battler_id)

		if style is WindowSkinStyleBox:
			var ws := style as WindowSkinStyleBox
			var b_st := bm.get_battler_state(id) if bm != null else null
			var alive := (b_st == null or b_st.is_alive())
			if is_active:
				ws.modulate_color = Color(1.20, 1.12, 0.82, 1.0)
				panel.position.y = -8.0
			elif is_selected or is_hovered:
				ws.modulate_color = Color(0.90, 1.14, 1.25, 1.0)
				panel.position.y = -3.0 if is_hovered else 0.0
			else:
				ws.modulate_color = Color.WHITE if alive else Color(0.62, 0.62, 0.68, 0.88)
				panel.position.y = 0.0
			panel.queue_redraw()
		elif style is StyleBoxFlat:
			var fs := style as StyleBoxFlat
			if is_active:
				fs.border_color = Color(1.0, 0.84, 0.28)
				fs.border_width_left = 3
				fs.border_width_top = 3
				fs.border_width_right = 3
				fs.border_width_bottom = 3
				panel.position.y = -8.0
			elif is_selected or is_hovered:
				fs.border_color = Color(0.32, 0.86, 1.0)
				fs.border_width_left = 3
				fs.border_width_top = 3
				fs.border_width_right = 3
				fs.border_width_bottom = 3
				panel.position.y = -3.0 if is_hovered else 0.0
			else:
				fs.border_color = Color(0.28, 0.36, 0.52)
				fs.border_width_left = 2
				fs.border_width_top = 2
				fs.border_width_right = 2
				fs.border_width_bottom = 2
				panel.position.y = 0.0

	# 2. 敵表示エリア：外枠なし・名前ピルとスプライト色調でターゲット中／ホバー中を強調表示
	for id_var in _enemy_nodes.keys():
		var id: int = int(id_var)
		var enode: Control = _enemy_nodes[id] as Control
		if enode == null or not is_instance_valid(enode):
			continue
		var enemy_st := bm.get_battler_state(id) if bm != null else null
		if enemy_st != null and not enemy_st.is_alive() and not (controller != null and controller.is_ko_visual_deferred(id)):
			continue
		var pill_style: StyleBoxFlat = enode.get_meta("name_pill_style", null)
		var name_lbl: Label = enode.get_meta("name_lbl", null)
		var base_name: String = str(enode.get_meta("base_name", ""))
		var visual_node: CanvasItem = enode.get_meta("visual_node", null)
		var is_selected: bool = (id == _selected_enemy_id)
		var is_hovered: bool = (id == _hovered_battler_id)
		if is_hovered:
			if pill_style != null:
				pill_style.bg_color = Color(0.28, 0.20, 0.08, 0.90)
				pill_style.border_color = Color(1.0, 0.85, 0.35, 1.0)
			if name_lbl != null:
				name_lbl.text = "▼ " + base_name
				name_lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.62))
			if visual_node != null:
				visual_node.modulate = Color(1.18, 1.15, 1.04, 1.0)
		elif is_selected:
			if pill_style != null:
				pill_style.bg_color = Color(0.32, 0.10, 0.12, 0.88)
				pill_style.border_color = Color(0.98, 0.42, 0.42, 0.95)
			if name_lbl != null:
				name_lbl.text = "▶ " + base_name
				name_lbl.add_theme_color_override("font_color", Color(1.0, 0.82, 0.82))
			if visual_node != null:
				visual_node.modulate = Color(1.08, 1.04, 1.04, 1.0)
		else:
			if pill_style != null:
				pill_style.bg_color = Color(0.05, 0.07, 0.12, 0.72)
				pill_style.border_color = Color(0.35, 0.40, 0.52, 0.0)
			if name_lbl != null:
				name_lbl.text = base_name
				name_lbl.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0))
			if visual_node != null:
				visual_node.modulate = Color(1.0, 1.0, 1.0, 1.0)

	# 3. 行動順バー：ターゲット選択中／ホバー中のアイコンを連動拡大・枠発光
	for id_var in _turn_order_nodes.keys():
		var id: int = int(id_var)
		var tpanel: PanelContainer = _turn_order_nodes[id] as PanelContainer
		if tpanel == null or not is_instance_valid(tpanel):
			continue
		var tstyle: StyleBoxFlat = tpanel.get_meta("base_style", null)
		if tstyle == null:
			continue
		var is_ally := bool(tpanel.get_meta("is_ally", true))
		var is_next := bool(tpanel.get_meta("is_next", false))
		var is_highlighted: bool = (id == _hovered_battler_id or id == _selected_enemy_id or id == _selected_ally_id)
		if id == _hovered_battler_id or id == _selected_enemy_id:
			tstyle.border_color = Color(1.0, 0.88, 0.32)
			tpanel.scale = Vector2(1.12, 1.12)
		elif is_highlighted:
			tstyle.border_color = Color(0.45, 0.92, 1.0)
			tpanel.scale = Vector2(1.06, 1.06)
		else:
			tstyle.border_color = Color(0.35, 0.68, 1.0) if is_ally else Color(0.95, 0.35, 0.35)
			tpanel.scale = Vector2.ONE
		var bw := 3 if (is_next or is_highlighted) else 2
		tstyle.border_width_left = bw
		tstyle.border_width_top = bw
		tstyle.border_width_right = bw
		tstyle.border_width_bottom = bw


func _refresh_target_detail_label() -> void:
	if target_detail_label == null:
		return
	var bm: BattleManager = controller.battle_manager
	if bm == null:
		target_detail_label.text = "ターゲット: -"
		return
	var focus_id := _hovered_battler_id if _hovered_battler_id >= 0 else _selected_enemy_id
	var st: BattlerState = bm.get_battler_state(focus_id)
	if st == null:
		target_detail_label.text = "ターゲット: -"
		return
	var dname := _get_battler_display_with_suffix(st)
	var shield := _get_battler_shield_value(st)
	if shield > 0:
		target_detail_label.text = "%s (HP:%d/%d 盾:%d)" % [dname, st.get_current_hp(), st.get_max_hp(), shield]
	else:
		target_detail_label.text = "%s (HP:%d/%d)" % [dname, st.get_current_hp(), st.get_max_hp()]


func _on_select_target(battler_id: int, team: int) -> void:
	if _active_player_id >= 0 and _command_menu_mode == "target" and _target_list != null:
		var idx := _target_list.find_index_by_meta_dict("battler_id", battler_id)
		if idx >= 0:
			if _target_list.get_cursor_index() != idx:
				_target_list.set_cursor_index(idx, false)
			else:
				_target_list.activate_index(idx)
			return
	if team == BattleManager.BATTLE_TEAM_ENEMY:
		_selected_enemy_id = battler_id
	else:
		_selected_ally_id = battler_id
	_refresh_highlight_states()
	_refresh_target_detail_label()
	if _active_player_id >= 0 and _command_menu_mode == "main":
		_rebuild_command_buttons()


func _resolve_battler_animation_anchor(battler_id: int, anchor_pos: int) -> Vector2:
	var target_ctrl: Control = null
	var is_enemy_sprite := false
	if _enemy_nodes.has(battler_id):
		var enode: Control = _enemy_nodes[battler_id] as Control
		if enode != null and is_instance_valid(enode) and enode.has_meta("sprite_box"):
			var sbox: Control = enode.get_meta("sprite_box") as Control
			if sbox != null and is_instance_valid(sbox):
				target_ctrl = sbox
				is_enemy_sprite = true
		if target_ctrl == null:
			target_ctrl = enode
	elif _battler_cards.has(battler_id):
		var grect_ally := _resolve_ally_card_global_rect(battler_id)
		if grect_ally.size.x > 1.0 and grect_ally.size.y > 1.0:
			var cx_a := grect_ally.position.x + grect_ally.size.x * 0.5
			match anchor_pos:
				AnimationPartData.ANIM_ANCHOR_HEAD:
					return Vector2(cx_a, grect_ally.position.y + 8.0)
				AnimationPartData.ANIM_ANCHOR_FEET:
					return Vector2(cx_a, grect_ally.end.y - 8.0)
				_:
					return grect_ally.position + grect_ally.size * 0.5
	if target_ctrl == null or not is_instance_valid(target_ctrl):
		var vp := get_viewport_rect().size
		return vp * 0.5
	var grect := target_ctrl.get_global_rect()
	var cx := grect.position.x + grect.size.x * 0.5
	match anchor_pos:
		AnimationPartData.ANIM_ANCHOR_HEAD:
			return Vector2(cx, grect.position.y if is_enemy_sprite else (grect.position.y + 8.0))
		AnimationPartData.ANIM_ANCHOR_FEET:
			return Vector2(cx, grect.end.y if is_enemy_sprite else (grect.end.y - 8.0))
		_:
			return grect.position + grect.size * 0.5


func _on_action_animation_requested(result: Dictionary) -> void:
	if _animation_player == null or controller == null or controller.battle_manager == null:
		return
	var bm: BattleManager = controller.battle_manager
	var actor_id: int = int(result.get("actor_id", -1))
	var actor_state: BattlerState = bm.get_battler_state(actor_id)
	if actor_state == null:
		return
	var target_states: Array[BattlerState] = []
	var seen_ids := {}
	var raw_targets: Array = result.get("targets", [])
	for t_entry in raw_targets:
		if t_entry is Dictionary:
			var tid: int = int(t_entry.get("target_id", -1))
			if tid >= 0 and not seen_ids.has(tid):
				seen_ids[tid] = true
				var tst: BattlerState = bm.get_battler_state(tid)
				if tst != null:
					target_states.append(tst)
	if _cached_se_db == null:
		_cached_se_db = DatabaseStorage.load_audio_database(DatabaseStorage.AUDIO_CATEGORY_SE)
	var vp := get_viewport_rect().size
	var screen_center := vp * 0.5
	_animation_player.call(
		"play_for_action_result",
		result,
		actor_state,
		target_states,
		Callable(self, "_resolve_battler_animation_anchor"),
		screen_center,
		bm.animation_set_database,
		bm.animation_part_database,
		bm.skill_database,
		_cached_se_db
	)


func _resolve_ally_card_global_rect(battler_id: int) -> Rect2:
	# 同一フレームで party_grid を再構築した直後はレイアウト未確定のため退避済みの確定矩形を使う
	if _party_grid_layout_frame == Engine.get_process_frames() and _cached_ally_card_rects.has(battler_id):
		return _cached_ally_card_rects[battler_id] as Rect2
	if _battler_cards.has(battler_id):
		var card: Control = _battler_cards[battler_id].get("wrapper", null) as Control
		if card != null and is_instance_valid(card):
			var crect := card.get_global_rect()
			if crect.size.x > 10.0 and crect.size.y > 10.0:
				_cached_ally_card_rects[battler_id] = crect
				return crect
	if _cached_ally_card_rects.has(battler_id):
		return _cached_ally_card_rects[battler_id] as Rect2
	return Rect2()


func _resolve_battler_popup_anchor(battler_id: int) -> Vector2:
	if _enemy_nodes.has(battler_id):
		var enode: Control = _enemy_nodes[battler_id] as Control
		if enode != null and is_instance_valid(enode):
			if enode.has_meta("sprite_box"):
				var sbox: Control = enode.get_meta("sprite_box") as Control
				if sbox != null and is_instance_valid(sbox):
					var srect := sbox.get_global_rect()
					# 足元原点化された敵キャラの中央〜やや上に表示
					return Vector2(srect.position.x + srect.size.x * 0.5, srect.position.y + srect.size.y * 0.38)
			var erect := enode.get_global_rect()
			return Vector2(erect.position.x + erect.size.x * 0.5, erect.position.y + erect.size.y * 0.38)
	elif _battler_cards.has(battler_id) or _cached_ally_card_rects.has(battler_id):
		var crect := _resolve_ally_card_global_rect(battler_id)
		if crect.size.x > 1.0 and crect.size.y > 1.0:
			return Vector2(crect.position.x + crect.size.x * 0.5, crect.position.y + crect.size.y * 0.35)
	return get_viewport_rect().size * 0.5


func _on_action_popup_ready(result: Dictionary) -> void:
	if _popup_layer == null or controller == null or controller.battle_manager == null:
		return
	var bm: BattleManager = controller.battle_manager
	_popup_layer.call(
		"spawn_for_action_result",
		result,
		Callable(self, "_resolve_battler_popup_anchor"),
		bm.status_effect_database
	)


func _on_atb_bars_updated(battler_ids: PackedInt32Array, gauges: PackedFloat64Array) -> void:
	var count := mini(battler_ids.size(), gauges.size())
	for i in range(count):
		var id := battler_ids[i]
		if _battler_cards.has(id):
			var bar: ProgressBar = _battler_cards[id]["atb_bar"]
			if is_instance_valid(bar):
				bar.value = gauges[i]


# ============================================================================
# コマンド選択ポップアップウィンドウ
# ============================================================================

func _clear_command_buttons() -> void:
	for child in command_buttons_box.get_children():
		command_buttons_box.remove_child(child)
		child.queue_free()
	if _skill_item_box != null:
		_skill_item_box.visible = false
	if _target_select_box != null:
		_target_select_box.visible = false
	if command_scroll != null:
		command_scroll.custom_minimum_size.y = 0.0
		command_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		command_scroll.scroll_vertical = 0
		command_scroll.visible = true


func _reposition_command_panel_near_active_actor() -> void:
	if command_panel == null or _active_player_id < 0:
		return
	var vp := get_viewport_rect().size
	var vp_w := vp.x if vp.x > 0.0 else 1280.0
	var vp_h := vp.y if vp.y > 0.0 else 720.0

	var is_grid_mode := (_command_menu_mode == "skill" or _command_menu_mode == "item")
	var is_target_mode := (_command_menu_mode == "target")
	var base_w := SKILL_ITEM_POPUP_WIDTH if is_grid_mode else (TARGET_POPUP_WIDTH if is_target_mode else COMMAND_POPUP_WIDTH)
	var max_h := SKILL_ITEM_POPUP_MAX_HEIGHT if is_grid_mode else (TARGET_POPUP_MAX_HEIGHT if is_target_mode else COMMAND_POPUP_MAX_HEIGHT)
	var min_h_floor := 240.0 if is_grid_mode else (180.0 if is_target_mode else 156.0)

	var min_top := 72.0
	if turn_order_bar != null:
		min_top = maxf(min_top, turn_order_bar.get_global_rect().end.y + 6.0)

	var target_w := minf(base_w, vp_w - 24.0)
	command_panel.size.x = target_w
	var min_h := command_panel.get_combined_minimum_size().y
	var avail_h := maxf(min_h_floor, vp_h - min_top - 12.0)
	var target_h := clampf(min_h, min_h_floor, minf(max_h, avail_h))
	command_panel.size.y = target_h

	var px := 16.0
	var py := vp_h - target_h - 260.0
	if _battler_cards.has(_active_player_id):
		var wrapper: Control = _battler_cards[_active_player_id].get("wrapper", null)
		if wrapper != null and is_instance_valid(wrapper):
			var rect := wrapper.get_global_rect()
			px = rect.position.x + (rect.size.x - target_w) * 0.5
			py = rect.position.y - target_h - 10.0

	px = clampf(px, 12.0, maxf(12.0, vp_w - target_w - 12.0))
	py = clampf(py, min_top, maxf(min_top, vp_h - target_h - 12.0))
	command_panel.position = Vector2(px, py)


func _position_command_panel_centered() -> void:
	if command_panel == null:
		return
	var vp := get_viewport_rect().size
	var vp_w := vp.x if vp.x > 0.0 else 1280.0
	var vp_h := vp.y if vp.y > 0.0 else 720.0
	var target_w := minf(420.0, vp_w - 24.0)
	# 一度も表示されていない状態で autowrap 付きラベルの幅が 0px のまま縦に伸びるのを防ぐ
	if actor_prompt_label != null and actor_prompt_label.size.x < 10.0:
		actor_prompt_label.size.x = maxf(120.0, target_w - 24.0)
	command_panel.size.x = target_w
	var min_h := command_panel.get_combined_minimum_size().y
	var max_h := minf(260.0, maxf(130.0, vp_h - 120.0))
	var target_h := clampf(maxf(130.0, min_h), 130.0, max_h)
	command_panel.size = Vector2(target_w, target_h)
	command_panel.position = Vector2((vp_w - target_w) * 0.5, maxf(80.0, (vp_h - target_h) * 0.46))


func _rebuild_command_buttons() -> void:
	_clear_command_buttons()

	if _active_player_id < 0 or _active_player_state == null or _is_auto_battle_active_for_actor(_active_player_state):
		actor_prompt_label.text = "オートバトル中..." if _auto_battle_enabled else "待機中..."
		if command_panel != null:
			command_panel.visible = false
		return

	if command_panel != null:
		command_panel.visible = true

	var bm: BattleManager = controller.battle_manager
	var enemy_st := bm.get_battler_state(_selected_enemy_id) if bm != null else null
	var ally_st := bm.get_battler_state(_selected_ally_id) if bm != null else null
	var enemy_name := _get_battler_display_with_suffix(enemy_st) if enemy_st != null else "-"
	var ally_name := ally_st.get_display_name() if ally_st != null else "-"
	var menu_suffix := ""
	if _command_menu_mode == "skill":
		menu_suffix = " [スキル選択]"
	elif _command_menu_mode == "item":
		menu_suffix = " [アイテム選択]"
	elif _command_menu_mode == "target":
		var action_title := "攻撃"
		if _pending_action_kind == "skill" and _pending_skill != null:
			action_title = _pending_skill.display_name
		menu_suffix = " [対象選択: %s]" % action_title
	_ensure_bottom_area_resize_hook()
	var max_btn_w := _get_command_button_max_width()

	actor_prompt_label.text = "【%s の行動%s】 敵対象: %s / 味方対象: %s" % [
		_active_player_state.get_display_name(),
		menu_suffix,
		enemy_name,
		ally_name,
	]

	if _command_menu_mode == "target":
		if command_scroll != null:
			command_scroll.visible = false
		if _skill_item_box != null:
			_skill_item_box.visible = false
		_ensure_target_select_ui()
		_target_select_box.visible = true
		_populate_target_select_list()
		if _target_list != null:
			if not _target_list.focus_first_enabled() and _target_back_btn != null and is_instance_valid(_target_back_btn):
				_target_back_btn.grab_focus()
		_reposition_command_panel_near_active_actor()
		call_deferred("_reposition_command_panel_near_active_actor")
		return

	if _target_select_box != null:
		_target_select_box.visible = false

	if _command_menu_mode == "skill" or _command_menu_mode == "item":
		if command_scroll != null:
			command_scroll.visible = false
		_ensure_skill_item_ui()
		_skill_item_view.visible = true
		_skill_item_view.set_icon_set_database(_get_icon_set_database())
		_skill_item_entries = _collect_skill_entries() if _command_menu_mode == "skill" else _collect_item_entries()
		_skill_item_view.model.set_current_page(_skill_item_page)
		_skill_item_view.model.set_cursor_slot(_skill_item_cursor_slot)
		_skill_item_view.set_entries(_skill_item_entries, false)
		if not _skill_item_view.focus_first_or_current_slot() and _skill_item_view.back_btn != null and is_instance_valid(_skill_item_view.back_btn):
			_skill_item_view.back_btn.grab_focus()
		_sync_skill_item_state_from_view()
		_reposition_command_panel_near_active_actor()
		call_deferred("_reposition_command_panel_near_active_actor")
		return

	if _skill_item_box != null:
		_skill_item_box.visible = false
	if command_scroll != null:
		command_scroll.visible = true

	# メインコマンド（横3列 × 縦2行グリッド）
	# 上段: 攻撃 / スキル / アイテム
	# 下段: 防御 / 逃げる / (空き)
	command_buttons_box.columns = 3
	var has_alive_enemy := (bm != null and not bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY).is_empty())

	var attack_btn := Button.new()
	attack_btn.name = "CommandAttackButton"
	attack_btn.text = "攻撃"
	attack_btn.disabled = not has_alive_enemy
	attack_btn.pressed.connect(func() -> void:
		AudioManager.play_system_ok()
		_main_command_cursor_idx = 0
		_on_attack_pressed()
	)

	var skill_menu_btn := Button.new()
	skill_menu_btn.name = "CommandSkillButton"
	skill_menu_btn.text = "スキル"
	skill_menu_btn.tooltip_text = "覚えているスキルの一覧を開いて選択します。"
	skill_menu_btn.pressed.connect(func() -> void:
		AudioManager.play_system_ok()
		_main_command_cursor_idx = 1
		_command_menu_mode = "skill"
		_reset_skill_item_navigation()
		_rebuild_command_buttons()
	)

	var item_btn := Button.new()
	item_btn.name = "CommandItemButton"
	item_btn.text = "アイテム"
	item_btn.tooltip_text = "所持しているアイテムの一覧を開いて選択します。"
	item_btn.pressed.connect(func() -> void:
		AudioManager.play_system_ok()
		_main_command_cursor_idx = 2
		_on_item_pressed()
	)

	var guard_btn := Button.new()
	guard_btn.name = "CommandGuardButton"
	guard_btn.text = "防御"
	guard_btn.tooltip_text = "防御状態になり、被ダメージを軽減しつつ TP を 15 獲得します。"
	guard_btn.pressed.connect(func() -> void:
		AudioManager.play_system_ok()
		_main_command_cursor_idx = 3
		_on_guard_pressed()
	)

	var can_esc := controller.battle_manager.is_escape_allowed() if controller.battle_manager != null else true
	var esc_locked_by_surprise := controller.battle_manager.is_surprise_escape_locked() if controller.battle_manager != null else false
	var escape_btn := Button.new()
	escape_btn.name = "CommandEscapeButton"
	escape_btn.text = "逃げる" if can_esc else "逃げる (不可)"
	escape_btn.disabled = not can_esc
	if can_esc:
		escape_btn.tooltip_text = "戦闘から逃走します。"
	elif esc_locked_by_surprise:
		escape_btn.tooltip_text = "不意打ちを受けたため、この戦闘からは逃げられません。"
	else:
		escape_btn.tooltip_text = "この戦闘からは逃げられません。"
	escape_btn.pressed.connect(func() -> void:
		AudioManager.play_system_ok()
		_main_command_cursor_idx = 4
		_on_escape_pressed()
	)

	var grid_buttons: Array[Button] = [attack_btn, skill_menu_btn, item_btn, guard_btn, escape_btn]
	for idx in range(grid_buttons.size()):
		var b := grid_buttons[idx]
		b.custom_minimum_size = Vector2(96, 40)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE if b.disabled else Control.FOCUS_ALL
		b.set_meta(&"system_se_kind", "none")
		b.gui_input.connect(func(ev: InputEvent) -> void:
			if not b.disabled:
				return
			if ev is InputEventMouseButton:
				var mb := ev as InputEventMouseButton
				if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
					AudioManager.play_system_buzzer()
			elif ev is InputEventScreenTouch and (ev as InputEventScreenTouch).pressed:
				AudioManager.play_system_buzzer()
		)
		WindowSkinHelper.apply_runtime_button_style(b, false, b.disabled, 10.0, 6.0, 10.0, 6.0)
		var cell_idx := idx
		b.focus_entered.connect(func() -> void:
			_main_command_cursor_idx = cell_idx
		)
		command_buttons_box.add_child(b)

	# 6マス目（下段右）: システム設定でONならオートコマンドボタン、OFFなら空きマス
	var show_auto := (bm != null and bm.game_system_database != null and bool(bm.game_system_database.show_battle_auto_command))
	var auto_btn: Button = null
	if show_auto:
		auto_btn = Button.new()
		auto_btn.name = "CommandAutoButton"
		auto_btn.text = "オート: ON" if _auto_battle_enabled else "オート"
		auto_btn.custom_minimum_size = Vector2(96, 40)
		auto_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		auto_btn.tooltip_text = "オートバトルのON/OFFを切り替えます。"
		auto_btn.pressed.connect(func() -> void:
			AudioManager.play_system_ok()
			_main_command_cursor_idx = 5
			_auto_battle_enabled = not _auto_battle_enabled
			if _auto_battle_enabled:
				if command_panel != null:
					command_panel.visible = false
				if _active_player_state != null and bm != null:
					var auto_act := bm.choose_auto_battle_action(_active_player_state)
					if auto_act != null:
						_on_command_submitted()
						bm.submit_action(auto_act)
						return
			_rebuild_command_buttons()
		)
		WindowSkinHelper.apply_runtime_button_style(auto_btn, _auto_battle_enabled, false, 10.0, 6.0, 10.0, 6.0)
		auto_btn.focus_entered.connect(func() -> void:
			_main_command_cursor_idx = 5
		)
		command_buttons_box.add_child(auto_btn)
	else:
		var empty_slot := Control.new()
		empty_slot.name = "CommandEmptySlot"
		empty_slot.custom_minimum_size = Vector2(96, 40)
		empty_slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		empty_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		empty_slot.focus_mode = Control.FOCUS_NONE
		command_buttons_box.add_child(empty_slot)

	var cells: Array[Button] = [attack_btn, skill_menu_btn, item_btn, guard_btn, escape_btn, auto_btn]
	_bind_main_command_grid_neighbors(cells)

	if command_scroll != null:
		var grid_min_h := maxf(86.0, command_buttons_box.get_combined_minimum_size().y)
		command_scroll.custom_minimum_size.y = grid_min_h + 2.0
		command_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		command_scroll.scroll_vertical = 0

	var initial_focus_btn: Button = null
	if _main_command_cursor_idx >= 0 and _main_command_cursor_idx < cells.size():
		var cand := cells[_main_command_cursor_idx]
		if cand != null and not cand.disabled:
			initial_focus_btn = cand
	if initial_focus_btn == null:
		for b: Button in grid_buttons:
			if not b.disabled:
				initial_focus_btn = b
				break
	if initial_focus_btn != null:
		initial_focus_btn.grab_focus()
	_reposition_command_panel_near_active_actor()
	call_deferred("_reposition_command_panel_near_active_actor")


func _bind_main_command_grid_neighbors(cells: Array[Button]) -> void:
	for idx in range(cells.size()):
		var btn := cells[idx]
		if btn == null or btn.disabled:
			continue
		var row := idx / 3
		var col := idx % 3

		# 左方向（同行内）
		var left_target := btn
		for c in range(col - 1, -1, -1):
			var cand := cells[row * 3 + c]
			if cand != null and not cand.disabled:
				left_target = cand
				break
		btn.focus_neighbor_left = btn.get_path_to(left_target)

		# 右方向（同行内）
		var right_target := btn
		for c in range(col + 1, 3):
			var cand := cells[row * 3 + c]
			if cand != null and not cand.disabled:
				right_target = cand
				break
		btn.focus_neighbor_right = btn.get_path_to(right_target)

		# 上方向（上段がある場合、同列優先で無効時のみ上段の最寄り有効セル）
		var up_target := btn
		if row > 0:
			var same_col_up := cells[(row - 1) * 3 + col]
			if same_col_up != null and not same_col_up.disabled:
				up_target = same_col_up
			else:
				for c in range(3):
					var cand := cells[(row - 1) * 3 + c]
					if cand != null and not cand.disabled:
						up_target = cand
						break
		btn.focus_neighbor_top = btn.get_path_to(up_target)

		# 下方向（下段がある場合、同列に有効ボタンがあるときのみ移動）
		var down_target := btn
		if row == 0:
			var same_col_dn := cells[3 + col]
			if same_col_dn != null and not same_col_dn.disabled:
				down_target = same_col_dn
		btn.focus_neighbor_bottom = btn.get_path_to(down_target)


func _on_escape_pressed() -> void:
	if _active_player_id < 0:
		return
	var actor_id := _active_player_id
	if controller.submit_player_escape(actor_id):
		var bm: BattleManager = controller.battle_manager
		var st := bm.get_current_state() if bm != null else BattleManager.BATTLE_STATE_ESCAPED
		if st != BattleManager.BATTLE_STATE_ESCAPED and st != BattleManager.BATTLE_STATE_VICTORY and st != BattleManager.BATTLE_STATE_DEFEAT and st != BattleManager.BATTLE_STATE_DRAW and st != BattleManager.BATTLE_STATE_ABORTED:
			_on_command_submitted()


func _on_item_pressed() -> void:
	_command_menu_mode = "item"
	_reset_skill_item_navigation()
	_rebuild_command_buttons()


func _on_attack_pressed() -> void:
	if _active_player_id < 0:
		return
	var bm: BattleManager = controller.battle_manager
	if bm == null or bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY).is_empty():
		return
	_pending_action_kind = "attack"
	_pending_skill = null
	_target_return_mode = "main"
	_command_menu_mode = "target"
	_rebuild_command_buttons()


func _on_guard_pressed() -> void:
	if _active_player_id < 0:
		return
	if controller.submit_player_guard(_active_player_id):
		_on_command_submitted()


func _on_skill_pressed(skill: SkillData, equipment: EquipmentData = null, item_slot_index: int = -1) -> void:
	if _active_player_id < 0 or skill == null:
		return
	_pending_action_kind = "skill"
	_pending_skill = skill
	_pending_equipment = equipment
	_pending_item_slot_index = item_slot_index
	_target_return_mode = _command_menu_mode if (_command_menu_mode == "skill" or _command_menu_mode == "item") else "main"
	_command_menu_mode = "target"
	_rebuild_command_buttons()


func _cancel_target_selection() -> void:
	var ret_mode := _target_return_mode if not _target_return_mode.is_empty() else "main"
	_pending_action_kind = ""
	_pending_skill = null
	_pending_equipment = null
	_pending_item_slot_index = -1
	_command_menu_mode = ret_mode
	_rebuild_command_buttons()


func _execute_pending_action_with_target_meta(meta: Variant) -> void:
	if _active_player_id < 0 or typeof(meta) != TYPE_DICTIONARY:
		return
	var dict := meta as Dictionary
	var targets: PackedInt32Array = dict.get("targets", PackedInt32Array())
	if _pending_action_kind == "attack":
		var tid := int(targets[0]) if not targets.is_empty() else _selected_enemy_id
		if tid >= 0 and controller.submit_player_attack(_active_player_id, tid):
			_on_command_submitted()
	elif _pending_action_kind == "skill" and _pending_skill != null:
		var submitted := false
		if _pending_equipment != null:
			submitted = controller.submit_player_equipment_item(_active_player_id, _pending_equipment, _pending_skill, targets)
		else:
			submitted = controller.submit_player_skill(_active_player_id, _pending_skill, targets, _pending_item_slot_index)
		if submitted:
			_on_command_submitted()


func _on_command_submitted() -> void:
	var bm: BattleManager = controller.battle_manager
	if bm != null:
		var st := bm.get_current_state()
		if st == BattleManager.BATTLE_STATE_VICTORY or st == BattleManager.BATTLE_STATE_DEFEAT or st == BattleManager.BATTLE_STATE_ESCAPED or st == BattleManager.BATTLE_STATE_DRAW or st == BattleManager.BATTLE_STATE_ABORTED:
			return
	_active_player_id = -1
	_active_player_state = null
	_command_menu_mode = "main"
	_pending_action_kind = ""
	_pending_skill = null
	_pending_equipment = null
	_pending_item_slot_index = -1
	_target_return_mode = "main"
	_reset_skill_item_navigation()
	_clear_command_buttons()
	if command_panel != null:
		command_panel.visible = false
	actor_prompt_label.text = "行動実行中..."


func _get_battler_name(battler_id: int) -> String:
	if battler_id < 0 or controller.battle_manager == null:
		return "-"
	var state: BattlerState = controller.battle_manager.get_battler_state(battler_id)
	return state.get_display_name() if state != null else "-"


func _append_log(message: String) -> void:
	if battle_log == null:
		return
	var raw_lines := message.split("\n", false)
	if raw_lines.is_empty():
		return
	for line: String in raw_lines:
		_battle_log_lines.append(line)
	while _battle_log_lines.size() > BATTLE_LOG_MAX_LINES:
		_battle_log_lines.pop_front()
	_refresh_battle_log_display()
	# 味方コマンド入力中に新規ログが出た場合は、自動消去カウントをリセットする
	if _active_player_id >= 0 and battle_log_auto_clear_frames > 0:
		_battle_log_clear_countdown_frames = battle_log_auto_clear_frames


func _schedule_battle_log_auto_clear() -> void:
	if _battle_log_lines.is_empty() or battle_log_auto_clear_frames <= 0:
		_battle_log_clear_countdown_frames = -1
		return
	_battle_log_clear_countdown_frames = battle_log_auto_clear_frames


func _clear_battle_log() -> void:
	_battle_log_clear_countdown_frames = -1
	_battle_log_lines.clear()
	_refresh_battle_log_display()


func _refresh_battle_log_display() -> void:
	if battle_log == null:
		return
	if _battle_log_lines.is_empty():
		battle_log.text = ""
		if log_panel != null:
			log_panel.visible = false
		return
	battle_log.text = "\n".join(_battle_log_lines)
	if log_panel != null:
		log_panel.visible = true
		log_panel.offset_bottom = 0.0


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

	var bg_row := HBoxContainer.new()
	bg_row.add_theme_constant_override("separation", 10)
	troop_vb.add_child(bg_row)

	var bg_lbl := Label.new()
	bg_lbl.text = "使用する戦闘背景:"
	bg_row.add_child(bg_lbl)

	_test_bg_opt = OptionButton.new()
	_test_bg_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bg_row.add_child(_test_bg_opt)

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

	# 1.5. 戦闘背景リスト構築
	_test_bg_entries.clear()
	if _test_bg_opt != null:
		_test_bg_opt.clear()
		_test_bg_entries.append({ "bg_id": "", "label": "（なし / 単色背景）" })
		_fallback_battle_bg_db = DatabaseStorage.load_battle_background_database()
		if _fallback_battle_bg_db != null:
			for bg: BattleBackgroundData in _fallback_battle_bg_db.backgrounds:
				if bg != null and not bg.bg_id.is_empty():
					_test_bg_entries.append({
						"bg_id": bg.bg_id,
						"label": "%s (%s)" % [bg.display_name, bg.bg_id],
					})
		var saved_bg_id := str(_saved_test_config.get("battle_background_id", ""))
		var sel_bg_idx := 0
		for i in range(_test_bg_entries.size()):
			_test_bg_opt.add_item(str(_test_bg_entries[i]["label"]), i)
			if str(_test_bg_entries[i]["bg_id"]) == saved_bg_id:
				sel_bg_idx = i
		_test_bg_opt.select(sel_bg_idx)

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
	var use_item_slots := bm.game_system_database != null and bm.game_system_database.use_item_slots
	var item_candidates: Array[Dictionary] = [{ "id": "", "label": "(なし)" }]
	if use_item_slots and bm.skill_database != null:
		for sk: SkillData in bm.skill_database.skills:
			if sk != null and sk.action_type == SkillData.ACTION_TYPE_ITEM and not sk.skill_id.is_empty():
				item_candidates.append({
					"id": sk.skill_id,
					"label": "%s (%s)" % [sk.display_name, sk.skill_id],
				})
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

			var item_slot_opts: Array[OptionButton] = []
			if use_item_slots and b.max_item_slots > 0:
				var saved_islots: Array = saved_info.get("item_slots", [])
				for is_i in range(b.max_item_slots):
					var is_lbl := Label.new()
					is_lbl.text = "アイテム枠%d:" % (is_i + 1)
					is_lbl.custom_minimum_size = Vector2(120, 0)
					eq_grid.add_child(is_lbl)

					var is_opt := OptionButton.new()
					is_opt.name = "TestItemSlotOption_%s_%d" % [b.battler_id, is_i]
					is_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					var cur_iid := str(saved_islots[is_i]).strip_edges() if is_i < saved_islots.size() else ""
					var sel_ii := 0
					for ci in range(item_candidates.size()):
						is_opt.add_item(str(item_candidates[ci]["label"]), ci)
						if str(item_candidates[ci]["id"]) == cur_iid:
							sel_ii = ci
					is_opt.select(sel_ii)
					eq_grid.add_child(is_opt)
					item_slot_opts.append(is_opt)

			_test_ally_rows.append({
				"battler": b,
				"check": chk,
				"lv_spin": lv_spin,
				"slot_opts": slot_opts,
				"item_slot_opts": item_slot_opts,
				"item_candidates": item_candidates,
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
		var item_slots_cfg: Array[String] = []
		var is_opts: Array = row.get("item_slot_opts", [])
		var is_cands: Array = row.get("item_candidates", [])
		for opt_v in is_opts:
			var iopt := opt_v as OptionButton
			var ii := iopt.selected if iopt != null else 0
			if ii >= 0 and ii < is_cands.size():
				item_slots_cfg.append(str(is_cands[ii]["id"]))
			else:
				item_slots_cfg.append("")
		sel_allies.append({
			"battler_id": b.battler_id,
			"level": int(lv_spin.value),
			"equips": eq_map,
			"item_slots": item_slots_cfg,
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

	var bg_id := ""
	var b_idx := _test_bg_opt.selected if _test_bg_opt != null else 0
	if b_idx >= 0 and b_idx < _test_bg_entries.size():
		bg_id = str(_test_bg_entries[b_idx]["bg_id"])

	_saved_test_config = {
		"troop_id": tid,
		"battle_background_id": bg_id,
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
	_auto_battle_enabled = false
	_auto_cancel_holding = false
	_auto_cancel_hold_elapsed = 0.0
	_pending_common_event_queue.clear()
	_is_running_battle_common_events = false
	_fallback_battle_session = null
	_selected_enemy_id = -1
	_selected_ally_id = -1
	_hovered_battler_id = -1
	_command_menu_mode = "main"
	_battler_status_loop_indices.clear()
	_status_rotate_timer = 0.0
	_status_rotate_step = 0
	_clear_command_buttons()
	if command_panel != null:
		command_panel.visible = false
	actor_prompt_label.text = "待機中..."
	_clear_battle_log()
	_stop_cutin_overlay()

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
				if eq != null and not st.equip_item_force(str(sid), eq):
					deferred.append({ "slot": str(sid), "eq": eq })
			for d in deferred:
				st.equip_item_force(str(d["slot"]), d["eq"] as EquipmentData)

		var saved_islots: Array = a_cfg.get("item_slots", [])
		if not saved_islots.is_empty():
			var packed_islots := PackedStringArray()
			for raw_iid in saved_islots:
				packed_islots.push_back(str(raw_iid).strip_edges())
			st.set_item_slots(packed_islots)

		st.restore_runtime_state(st.get_level(), 0, st.get_max_hp(), st.get_max_mp(), float(b_data.initial_tp))
		party_states.append(st)

	var enemy_ids := PackedStringArray()
	var slot_indices := PackedInt32Array()
	var lv_ov_fixed := PackedInt32Array()
	var lv_ov_vars := PackedStringArray()
	var max_enemies := EnemyTroopData.MAX_TROOP_ENEMIES
	var esc_rate := 1.0
	var esc_lv_affected := false
	var victory_cond := BattleManager.TROOP_VICTORY_ALL_ENEMIES
	var victory_slots := PackedInt32Array()
	var turn_limit_res := BattleManager.TROOP_TURN_RESULT_VICTORY
	var turn_limit_turns := 0
	var tid := str(_saved_test_config.get("troop_id", ""))
	_current_troop_id = tid if tid != "__fallback__" else ""
	if not tid.is_empty() and tid != "__fallback__" and bm.enemy_troop_database != null:
		var tr: EnemyTroopData = bm.enemy_troop_database.get_troop_by_id(tid)
		if tr != null:
			var spawned_slots: Array = tr.roll_initial_spawn_slots()
			for entry in spawned_slots:
				if entry is Dictionary:
					var eid := str(entry.get("enemy_id", "")).strip_edges()
					if not eid.is_empty():
						enemy_ids.push_back(eid)
						slot_indices.push_back(int(entry.get("slot_index", -1)))
						lv_ov_fixed.push_back(int(entry.get("override_level_fixed", 0)))
						lv_ov_vars.push_back(str(entry.get("override_level_var_key", "")))
			max_enemies = tr.max_enemy_count
			esc_rate = tr.escape_success_rate
			esc_lv_affected = tr.escape_affected_by_enemy_level
			victory_cond = tr.victory_condition
			victory_slots = tr.victory_target_slot_indices
			turn_limit_res = tr.turn_limit_result
			turn_limit_turns = tr.turn_limit_turns

	_had_post_battle_level_up = false
	_enemy_defeat_anim_states.clear()
	_cached_ally_card_rects.clear()
	_cached_status_entries.clear()
	_party_grid_layout_frame = -1
	if controller != null:
		controller.se_db_override = null
		controller.me_db_override = null
		controller.skip_next_battle_start_se = false
	controller.start_custom_test_encounter(party_states, enemy_ids, max_enemies, esc_rate, esc_lv_affected, slot_indices, lv_ov_fixed, lv_ov_vars, victory_cond, victory_slots, turn_limit_res, turn_limit_turns, _current_troop_id)
	_apply_battle_background_by_id(str(_saved_test_config.get("battle_background_id", "")))
	for st: BattlerState in bm.get_all_battler_states():
		if st != null and st.get_team() == BattleManager.BATTLE_TEAM_PLAYER:
			st.restore_runtime_state(st.get_level(), st.get_experience(), st.get_max_hp(), st.get_max_mp(), st.get_current_tp())
	_start_test_battle_audio()
	_refresh_all_ui()


func _setup_battle_background_layers() -> void:
	if not _battle_bg_canvas.is_empty():
		return
	var bg_node := get_node_or_null("Background") as Control
	var parent_ctrl: Control = self
	_battle_bg_canvas = BattleBackgroundHelper.create_layered_canvas(parent_ctrl)
	var bg_root := _battle_bg_canvas.get("root", null) as Control
	if bg_root != null and bg_node != null:
		move_child(bg_root, bg_node.get_index() + 1)


func _apply_battle_background_by_id(bg_id: String) -> void:
	_setup_battle_background_layers()
	var clean := bg_id.strip_edges()
	if clean.is_empty() or clean == BattleBackgroundHelper.NONE_BG_ID:
		BattleBackgroundHelper.apply_background_to_canvas(_battle_bg_canvas, null)
		return
	var db: BattleBackgroundDatabase = null
	if _event_session != null and _event_session.battle_background_db != null:
		db = _event_session.battle_background_db
	else:
		if _fallback_battle_bg_db == null:
			_fallback_battle_bg_db = DatabaseStorage.load_battle_background_database()
		db = _fallback_battle_bg_db
	var bg_data := db.get_background_by_id(clean) if db != null else null
	BattleBackgroundHelper.apply_background_to_canvas(_battle_bg_canvas, bg_data)


func _ensure_bottom_area_resize_hook() -> void:
	if bottom_area != null and not bottom_area.resized.is_connected(_refresh_command_buttons_wrapping):
		bottom_area.resized.connect(_refresh_command_buttons_wrapping)


## ポップアップコマンドパネルの幅からボタン1個あたりの最大横幅を算出
func _get_command_button_max_width() -> float:
	var vp_w := get_viewport_rect().size.x
	var panel_w := minf(COMMAND_POPUP_WIDTH, vp_w - 24.0) if vp_w > 0.0 else COMMAND_POPUP_WIDTH
	if command_panel != null and command_panel.size.x > 40.0:
		panel_w = command_panel.size.x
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
	return maxf(120.0, panel_w - chrome_w - vbar_w)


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
		btn.custom_minimum_size.x = 96.0 if (command_buttons_box != null and command_buttons_box.columns > 1) else 0.0


func _refresh_command_buttons_wrapping() -> void:
	if command_buttons_box == null:
		return
	var max_w := _get_command_button_max_width()
	var cols := maxi(1, command_buttons_box.columns)
	var col_max_w := maxf(80.0, max_w / float(cols) - 6.0) if cols > 1 else max_w
	for ch in command_buttons_box.get_children():
		if ch is Button:
			_apply_command_button_wrapping(ch as Button, col_max_w)


# ============================================================================
# スキル・アイテム選択（共通コンポーネント PagedSkillItemListView による 2×5 グリッド）
# ============================================================================

func _reset_skill_item_navigation() -> void:
	_skill_item_page = 0
	_skill_item_cursor_slot = -1
	if _skill_item_view != null:
		_skill_item_view.reset_navigation()


func _sync_skill_item_state_from_view() -> void:
	if _skill_item_view == null:
		return
	_skill_item_page = _skill_item_view.get_current_page()
	_skill_item_cursor_slot = _skill_item_view.get_cursor_slot()


func _cancel_auto_battle_to_manual() -> void:
	if not _auto_battle_enabled:
		return
	_auto_battle_enabled = false
	_auto_cancel_holding = false
	_auto_cancel_hold_elapsed = 0.0
	AudioManager.play_system_cancel()
	_append_log("[オート] オートバトルを解除し、手動入力に戻りました。")
	if _active_player_id < 0 and controller != null and controller.battle_manager != null:
		var bm: BattleManager = controller.battle_manager
		if bm.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND:
			var aid := bm.get_active_actor_id()
			var ast := bm.get_battler_state(aid)
			if ast != null and ast.get_team() == BattleManager.BATTLE_TEAM_PLAYER and not _is_auto_battle_active_for_actor(ast):
				_active_player_id = aid
				_active_player_state = ast
	if _active_player_id >= 0 and _active_player_state != null:
		_rebuild_command_buttons()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	# オートバトル中の解除（キャンセルキー / マウス左長押し / ロングタップ）
	if _auto_battle_enabled:
		if GameOptionsManager.is_cancel_pressed_event(event, false):
			_cancel_auto_battle_to_manual()
			get_viewport().set_input_as_handled()
			return
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT:
				if mb.pressed:
					_auto_cancel_holding = true
					_auto_cancel_hold_elapsed = 0.0
				else:
					_auto_cancel_holding = false
					_auto_cancel_hold_elapsed = 0.0
		elif event is InputEventScreenTouch:
			var st := event as InputEventScreenTouch
			if st.pressed:
				_auto_cancel_holding = true
				_auto_cancel_hold_elapsed = 0.0
			else:
				_auto_cancel_holding = false
				_auto_cancel_hold_elapsed = 0.0
	if _battle_msg_panel != null and _battle_msg_panel.visible:
		if event.is_action_pressed("ui_accept", false):
			if _battle_event_runner != null:
				_battle_event_runner.notify_message_confirmed()
			get_viewport().set_input_as_handled()
		return
	if _battle_event_runner != null and _battle_event_runner.is_running():
		return
	if _scan_overlay != null and _scan_overlay.visible:
		if event.is_action_pressed("ui_cancel", false) or event.is_action_pressed("ui_accept", false):
			AudioManager.play_system_cancel()
			_close_scan_overlay()
			get_viewport().set_input_as_handled()
			return
		if _scan_entries.size() > 1:
			if event.is_action_pressed("ui_left", false):
				_scan_page_idx = posmod(_scan_page_idx - 1, _scan_entries.size())
				_render_scan_overlay()
				get_viewport().set_input_as_handled()
				return
			if event.is_action_pressed("ui_right", false):
				_scan_page_idx = posmod(_scan_page_idx + 1, _scan_entries.size())
				_render_scan_overlay()
				get_viewport().set_input_as_handled()
				return
		return
	if command_panel == null or not command_panel.visible:
		return
	if _active_player_id < 0:
		return
	if _test_setup_overlay != null and _test_setup_overlay.visible:
		return

	if _command_menu_mode == "target":
		if event.is_action_pressed("ui_cancel", false):
			AudioManager.play_system_cancel()
			_cancel_target_selection()
			get_viewport().set_input_as_handled()
			return
		if _target_list != null and _target_list.handle_vertical_navigation(event, _target_back_btn):
			get_viewport().set_input_as_handled()
		return

	if _command_menu_mode != "skill" and _command_menu_mode != "item":
		return

	if event.is_action_pressed("ui_cancel", false):
		AudioManager.play_system_cancel()
		_command_menu_mode = "main"
		_reset_skill_item_navigation()
		_rebuild_command_buttons()
		get_viewport().set_input_as_handled()
		return

	if _skill_item_view != null and _skill_item_view.handle_grid_navigation_input(event, true):
		_sync_skill_item_state_from_view()
		get_viewport().set_input_as_handled()


func _ensure_target_select_ui() -> void:
	if _target_select_box != null:
		return

	_target_select_box = VBoxContainer.new()
	_target_select_box.name = "TargetSelectBox"
	_target_select_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_target_select_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_target_select_box.add_theme_constant_override("separation", 6)
	_target_select_box.visible = false
	command_vbox.add_child(_target_select_box)

	var hint_lbl := Label.new()
	hint_lbl.text = "対象を選択（1回目で選択 / 同じ対象を2回目で決定）"
	hint_lbl.add_theme_font_size_override("font_size", 12)
	hint_lbl.add_theme_color_override("font_color", Color(0.75, 0.90, 1.0))
	hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_target_select_box.add_child(hint_lbl)

	var target_list_host := Control.new()
	target_list_host.name = "TargetListHost"
	target_list_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	target_list_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	target_list_host.custom_minimum_size = Vector2(0, 110)
	_target_select_box.add_child(target_list_host)

	_target_list_scroll = ScrollContainer.new()
	_target_list_scroll.name = "TargetListScroll"
	_target_list_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	_target_list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_target_list_scroll.follow_focus = true
	target_list_host.add_child(_target_list_scroll)
	WindowSkinHelper.attach_scroll_arrows(_target_list_scroll, target_list_host)

	_target_list = _TwoStepButtonList.new()
	_target_list.name = "TargetButtonList"
	_target_list.selection_changed.connect(func(idx: int, meta: Variant) -> void:
		var btns := _target_list.get_buttons()
		if idx >= 0 and idx < btns.size() and is_instance_valid(btns[idx]):
			WindowSkinHelper.ensure_control_visible_in_scroll_safe(_target_list_scroll, btns[idx], btns[idx], 4, 4, idx == 0)
		if typeof(meta) != TYPE_DICTIONARY:
			return
		var dict := meta as Dictionary
		var bid := int(dict.get("battler_id", -1))
		var team := int(dict.get("team", -1))
		if bid >= 0:
			if team == BattleManager.BATTLE_TEAM_ENEMY:
				_selected_enemy_id = bid
			elif team == BattleManager.BATTLE_TEAM_PLAYER:
				_selected_ally_id = bid
			_refresh_highlight_states()
			_refresh_target_detail_label()
	)
	_target_list.item_activated.connect(func(_idx: int, meta: Variant) -> void:
		_execute_pending_action_with_target_meta(meta)
	)
	_target_list_scroll.add_child(_target_list)

	_target_back_btn = Button.new()
	_target_back_btn.name = "TargetBackButton"
	_target_back_btn.text = "← 戻る"
	_target_back_btn.custom_minimum_size = Vector2(0, 32)
	WindowSkinHelper.apply_runtime_button_style(_target_back_btn, false, false, 8.0, 4.0, 8.0, 4.0)
	_target_back_btn.pressed.connect(_cancel_target_selection)
	_target_select_box.add_child(_target_back_btn)


func _populate_target_select_list() -> void:
	if _target_list == null:
		return
	_target_list.clear_items()
	var bm: BattleManager = controller.battle_manager
	if bm == null:
		return

	if _pending_action_kind == "attack":
		var alive_enemies := bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)
		for eid: int in alive_enemies:
			var st := bm.get_battler_state(eid)
			if st == null:
				continue
			var dname := _get_battler_display_with_suffix(st)
			var shield := _get_battler_shield_value(st)
			var label := "%s  (HP: %d/%d 盾:%d)" % [dname, st.get_current_hp(), st.get_max_hp(), shield] if shield > 0 else "%s  (HP: %d/%d)" % [dname, st.get_current_hp(), st.get_max_hp()]
			_target_list.add_option(label, {
				"battler_id": eid,
				"team": BattleManager.BATTLE_TEAM_ENEMY,
				"targets": PackedInt32Array([eid]),
			}, false, 36)
		return

	if _pending_action_kind != "skill" or _pending_skill == null:
		return

	var scope := _pending_skill.target_scope
	var alive_enemies := bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)
	match scope:
		SkillData.TARGET_SCOPE_SINGLE_ENEMY, SkillData.TARGET_SCOPE_SELF_AND_SINGLE_ENEMY:
			for eid: int in alive_enemies:
				var st := bm.get_battler_state(eid)
				if st == null:
					continue
				var dname := _get_battler_display_with_suffix(st)
				var shield := _get_battler_shield_value(st)
				var label := "%s  (HP: %d/%d 盾:%d)" % [dname, st.get_current_hp(), st.get_max_hp(), shield] if shield > 0 else "%s  (HP: %d/%d)" % [dname, st.get_current_hp(), st.get_max_hp()]
				_target_list.add_option(label, {
					"battler_id": eid,
					"team": BattleManager.BATTLE_TEAM_ENEMY,
					"targets": PackedInt32Array([eid]),
				}, false, 36)
		SkillData.TARGET_SCOPE_ALL_ENEMIES, SkillData.TARGET_SCOPE_SELF_AND_ALL_ENEMIES:
			_target_list.add_option("敵全体 (%d体)" % alive_enemies.size(), {
				"battler_id": -1,
				"team": BattleManager.BATTLE_TEAM_ENEMY,
				"targets": PackedInt32Array(),
			}, alive_enemies.is_empty(), 38)
		SkillData.TARGET_SCOPE_RANDOM_ENEMY:
			_target_list.add_option("敵全体からランダム (%d体)" % alive_enemies.size(), {
				"battler_id": -1,
				"team": BattleManager.BATTLE_TEAM_ENEMY,
				"targets": PackedInt32Array(),
			}, alive_enemies.is_empty(), 38)
		SkillData.TARGET_SCOPE_ENEMY_ROW:
			var row_groups: Dictionary = {}
			for eid: int in alive_enemies:
				var st := bm.get_battler_state(eid)
				if st == null:
					continue
				var r := st.get_formation_row()
				if not row_groups.has(r):
					row_groups[r] = []
				(row_groups[r] as Array).append(st)
			var sorted_rows: Array = row_groups.keys()
			sorted_rows.sort()
			for r_var in sorted_rows:
				var r := int(r_var)
				var members: Array = row_groups[r]
				var names: Array[String] = []
				var first_id := -1
				for st_var in members:
					var st := st_var as BattlerState
					if st == null:
						continue
					if first_id < 0:
						first_id = st.get_instance_id()
					names.append(_get_battler_display_with_suffix(st))
				var rname := "横%d列(前列)" % (r + 1) if r == 0 else ("横%d列(後列)" % (r + 1) if r == 1 else "横%d列" % (r + 1))
				_target_list.add_option("%s (%d体): %s" % [rname, members.size(), ", ".join(names)], {
					"battler_id": first_id,
					"team": BattleManager.BATTLE_TEAM_ENEMY,
					"targets": PackedInt32Array([first_id]),
				}, false, 36)
		SkillData.TARGET_SCOPE_ENEMY_COL:
			var col_groups: Dictionary = {}
			for eid: int in alive_enemies:
				var st := bm.get_battler_state(eid)
				if st == null:
					continue
				var c := st.get_formation_col()
				if not col_groups.has(c):
					col_groups[c] = []
				(col_groups[c] as Array).append(st)
			var sorted_cols: Array = col_groups.keys()
			sorted_cols.sort()
			for c_var in sorted_cols:
				var c := int(c_var)
				var members: Array = col_groups[c]
				var names: Array[String] = []
				var first_id := -1
				for st_var in members:
					var st := st_var as BattlerState
					if st == null:
						continue
					if first_id < 0:
						first_id = st.get_instance_id()
					names.append(_get_battler_display_with_suffix(st))
				_target_list.add_option("縦%d列 (%d体): %s" % [c + 1, members.size(), ", ".join(names)], {
					"battler_id": first_id,
					"team": BattleManager.BATTLE_TEAM_ENEMY,
					"targets": PackedInt32Array([first_id]),
				}, false, 36)
		SkillData.TARGET_SCOPE_RANDOM_ENEMY_ROW:
			var alive_rows: Dictionary = {}
			for eid: int in alive_enemies:
				var st := bm.get_battler_state(eid)
				if st != null:
					alive_rows[st.get_formation_row()] = true
			_target_list.add_option("敵横ランダム一列 (%d列候補)" % alive_rows.size(), {
				"battler_id": -1,
				"team": BattleManager.BATTLE_TEAM_ENEMY,
				"targets": PackedInt32Array(),
			}, alive_rows.is_empty(), 38)
		SkillData.TARGET_SCOPE_RANDOM_ENEMY_COL:
			var alive_cols: Dictionary = {}
			for eid: int in alive_enemies:
				var st := bm.get_battler_state(eid)
				if st != null:
					alive_cols[st.get_formation_col()] = true
			_target_list.add_option("敵縦ランダム一列 (%d列候補)" % alive_cols.size(), {
				"battler_id": -1,
				"team": BattleManager.BATTLE_TEAM_ENEMY,
				"targets": PackedInt32Array(),
			}, alive_cols.is_empty(), 38)
		SkillData.TARGET_SCOPE_SINGLE_ALLY, SkillData.TARGET_SCOPE_SINGLE_ALLY_EXCEPT_SELF:
			for st: BattlerState in bm.get_all_battler_states():
				if st == null or st.get_team() != BattleManager.BATTLE_TEAM_PLAYER or st.is_escaped():
					continue
				var aid: int = st.get_instance_id()
				if scope == SkillData.TARGET_SCOPE_SINGLE_ALLY_EXCEPT_SELF and aid == _active_player_id:
					continue
				if not st.is_alive() and not _pending_skill.revive_target:
					continue
				var state_tag := " [戦闘不能]" if not st.is_alive() else ""
				var label := "%s%s  (HP: %d/%d / MP: %d/%d)" % [
					st.get_display_name(),
					state_tag,
					st.get_current_hp(),
					st.get_max_hp(),
					st.get_current_mp(),
					st.get_max_mp(),
				]
				_target_list.add_option(label, {
					"battler_id": aid,
					"team": BattleManager.BATTLE_TEAM_PLAYER,
					"targets": PackedInt32Array([aid]),
				}, false, 36)
		SkillData.TARGET_SCOPE_ALL_ALLIES, SkillData.TARGET_SCOPE_ALL_ALLIES_EXCEPT_SELF:
			var all_label := "自分以外の味方全体" if scope == SkillData.TARGET_SCOPE_ALL_ALLIES_EXCEPT_SELF else "味方全体"
			_target_list.add_option(all_label, {
				"battler_id": -1,
				"team": BattleManager.BATTLE_TEAM_PLAYER,
				"targets": PackedInt32Array(),
			}, false, 38)
		SkillData.TARGET_SCOPE_RANDOM_ALLY:
			_target_list.add_option("味方からランダム", {
				"battler_id": -1,
				"team": BattleManager.BATTLE_TEAM_PLAYER,
				"targets": PackedInt32Array(),
			}, false, 38)
		SkillData.TARGET_SCOPE_SELF:
			var self_name := _active_player_state.get_display_name() if _active_player_state != null else "自分"
			_target_list.add_option("%s（自分）" % self_name, {
				"battler_id": _active_player_id,
				"team": BattleManager.BATTLE_TEAM_PLAYER,
				"targets": PackedInt32Array([_active_player_id]),
			}, false, 38)


func _ensure_skill_item_ui() -> void:
	if _skill_item_view != null:
		return

	_skill_item_view = _PagedSkillItemListView.new()
	_skill_item_view.name = "SkillItemPanelBox"
	_skill_item_view.visible = false
	_skill_item_view.configure_layout(SKILL_ITEM_GRID_COLS, SKILL_ITEM_GRID_ROWS, true)
	_skill_item_view.set_icon_set_database(_get_icon_set_database())
	_skill_item_view.cursor_changed.connect(func(_slot_idx: int, _global_idx: int, _entry: Dictionary) -> void:
		_sync_skill_item_state_from_view()
	)
	_skill_item_view.page_changed.connect(func(_page: int, _total_pages: int) -> void:
		_sync_skill_item_state_from_view()
	)
	_skill_item_view.entry_activated.connect(func(_global_idx: int, entry: Dictionary) -> void:
		var skill := entry.get("skill", null) as SkillData
		var eq := entry.get("equipment", null) as EquipmentData
		var slot_idx := int(entry.get("item_slot_index", -1))
		if skill != null:
			_on_skill_pressed(skill, eq, slot_idx)
	)
	_skill_item_view.back_requested.connect(func() -> void:
		_command_menu_mode = "main"
		_reset_skill_item_navigation()
		_rebuild_command_buttons()
	)
	command_vbox.add_child(_skill_item_view)

	# 既存テスト・内部参照用のプロパティエイリアスを同期
	_skill_item_box = _skill_item_view
	_skill_item_grid = _skill_item_view.grid
	_skill_item_slot_buttons = _skill_item_view.slot_buttons
	_skill_item_prev_btn = _skill_item_view.prev_btn
	_skill_item_next_btn = _skill_item_view.next_btn
	_skill_item_page_label = _skill_item_view.page_label
	_skill_item_back_btn = _skill_item_view.back_btn
	_skill_item_desc_panel = _skill_item_view.desc_panel
	_skill_item_desc_label = _skill_item_view.desc_label


func _collect_skill_entries() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	if _active_player_state == null:
		return entries
	var bm: BattleManager = controller.battle_manager
	var icon_set_db: IconSetDatabase = _get_icon_set_database()
	var cur_gold: int = bm.get_party_gold() if bm != null else 0
	var int_vars: Dictionary = bm.get_runtime_int_vars() if bm != null else {}

	for skill in _active_player_state.get_skills():
		if skill == null or skill.action_type == SkillData.ACTION_TYPE_PASSIVE or skill.action_type == SkillData.ACTION_TYPE_ITEM:
			continue
		if bm != null and not bm.is_skill_visible_for_battler(_active_player_id, skill):
			continue
		var effective_hp: int = _active_player_state.get_effective_skill_hp_cost(skill)
		var effective_mp: int = _active_player_state.get_effective_skill_mp_cost(skill)
		var effective_tp: float = _active_player_state.get_effective_skill_tp_cost(skill)
		var effective_gold: int = _active_player_state.get_effective_skill_gold_cost(skill, cur_gold)
		var rem_cd := _active_player_state.get_skill_remaining_cooldown(skill)
		var rem_bcd := _active_player_state.get_skill_remaining_battle_cooldown(skill)
		var cost_parts: PackedStringArray = PackedStringArray()
		if effective_hp > 0:
			cost_parts.push_back("HP:%d" % effective_hp)
		if effective_mp > 0:
			cost_parts.push_back("MP:%d" % effective_mp)
		if effective_tp > 0.0:
			cost_parts.push_back("TP:%.1f" % effective_tp)
		if effective_gold > 0:
			var c_unit := bm.game_system_database.currency_unit.strip_edges() if (bm != null and bm.game_system_database != null and not bm.game_system_database.currency_unit.strip_edges().is_empty()) else "G"
			cost_parts.push_back("%d%s" % [effective_gold, c_unit])
		if not skill.var_cost_key.is_empty():
			var cur_v := int(int_vars.get(skill.var_cost_key, 0))
			var eff_var: int = _active_player_state.get_effective_skill_var_cost(skill, cur_v)
			if eff_var > 0:
				cost_parts.push_back("変数[%s]:%d" % [skill.var_cost_key, eff_var])
		if not skill.item_costs.is_empty():
			cost_parts.push_back("ｱｲﾃﾑ:%d種" % skill.item_costs.size())
		if rem_cd > 0:
			cost_parts.push_back("CT:%d" % rem_cd)
		if rem_bcd > 0:
			cost_parts.push_back("戦闘CT:%d" % rem_bcd)
		var cost_text := " ".join(cost_parts)
		var label_text := "%s (%s)" % [skill.display_name, cost_text] if not cost_text.is_empty() else skill.display_name
		var can_use: bool = bm.can_battler_use_skill(_active_player_id, skill) if bm != null else _active_player_state.can_use_skill(skill)
		entries.append({
			"skill": skill,
			"label_text": label_text,
			"description": skill.description,
			"icon": _IconGraphicHelper.get_icon_atlas_for_data(icon_set_db, skill),
			"can_use": can_use,
		})
	return entries


func _collect_item_entries() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	if _active_player_state == null:
		return entries
	var bm: BattleManager = controller.battle_manager
	var skill_db: SkillDatabase = bm.skill_database if bm != null else null
	if skill_db == null:
		return entries
	var icon_set_db: IconSetDatabase = _get_icon_set_database()
	var cur_gold: int = bm.get_party_gold() if bm != null else 0
	var int_vars: Dictionary = bm.get_runtime_int_vars() if bm != null else {}
	var inv: Dictionary = bm.get_party_inventory() if bm != null else {}
	var enforce_inv: bool = (bm != null and not bm.is_test_battle)
	var use_item_slots: bool = (bm != null and bm.game_system_database != null and bm.game_system_database.use_item_slots)

	if use_item_slots:
		# アイテムスロット制ON時：共有インベントリ残数が0でもスロット内の各枠を独立に表示・使用可能とする
		var slots: PackedStringArray = _active_player_state.get_item_slots()
		for sidx in range(slots.size()):
			var iid := str(slots[sidx]).strip_edges()
			if iid.is_empty():
				continue
			var item := skill_db.get_skill_by_id(iid)
			if item == null or item.action_type != SkillData.ACTION_TYPE_ITEM:
				continue
			if bm != null and not bm.is_skill_visible_for_battler(_active_player_id, item):
				continue
			var effective_hp: int = _active_player_state.get_effective_skill_hp_cost(item)
			var effective_mp: int = _active_player_state.get_effective_skill_mp_cost(item)
			var effective_tp: float = _active_player_state.get_effective_skill_tp_cost(item)
			var effective_gold: int = _active_player_state.get_effective_skill_gold_cost(item, cur_gold)
			var rem_cd := _active_player_state.get_skill_remaining_cooldown(item)
			var cost_parts: PackedStringArray = PackedStringArray()
			if not enforce_inv:
				cost_parts.push_back("テスト")
			if effective_hp > 0:
				cost_parts.push_back("HP:%d" % effective_hp)
			if effective_mp > 0:
				cost_parts.push_back("MP:%d" % effective_mp)
			if effective_tp > 0.0:
				cost_parts.push_back("TP:%.1f" % effective_tp)
			if effective_gold > 0:
				var c_unit := bm.game_system_database.currency_unit.strip_edges() if (bm != null and bm.game_system_database != null and not bm.game_system_database.currency_unit.strip_edges().is_empty()) else "G"
				cost_parts.push_back("%d%s" % [effective_gold, c_unit])
			if not item.var_cost_key.is_empty():
				var cur_v := int(int_vars.get(item.var_cost_key, 0))
				var eff_var: int = _active_player_state.get_effective_skill_var_cost(item, cur_v)
				if eff_var > 0:
					cost_parts.push_back("変数[%s]:%d" % [item.var_cost_key, eff_var])
			if rem_cd > 0:
				cost_parts.push_back("CT:%d" % rem_cd)
			var info_text := " ".join(cost_parts)
			var label_text := "枠%d: %s (%s)" % [sidx + 1, item.display_name, info_text] if not info_text.is_empty() else "枠%d: %s" % [sidx + 1, item.display_name]
			var can_use: bool = bm.can_battler_use_skill(_active_player_id, item) if bm != null else _active_player_state.can_use_skill(item)
			entries.append({
				"skill": item,
				"item_slot_index": sidx,
				"label_text": label_text,
				"description": item.description,
				"icon": _IconGraphicHelper.get_icon_atlas_for_data(icon_set_db, item),
				"can_use": can_use,
			})
	else:
		for item in skill_db.skills:
			if item == null or item.action_type != SkillData.ACTION_TYPE_ITEM:
				continue
			if bm != null and not bm.is_skill_visible_for_battler(_active_player_id, item):
				continue
			var owned := int(inv.get(item.skill_id, 0))
			if enforce_inv and owned <= 0:
				continue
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
				var c_unit := bm.game_system_database.currency_unit.strip_edges() if (bm != null and bm.game_system_database != null and not bm.game_system_database.currency_unit.strip_edges().is_empty()) else "G"
				cost_parts.push_back("%d%s" % [effective_gold, c_unit])
			if not item.var_cost_key.is_empty():
				var cur_v := int(int_vars.get(item.var_cost_key, 0))
				var eff_var: int = _active_player_state.get_effective_skill_var_cost(item, cur_v)
				if eff_var > 0:
					cost_parts.push_back("変数[%s]:%d" % [item.var_cost_key, eff_var])
			if rem_cd > 0:
				cost_parts.push_back("CT:%d" % rem_cd)
			var info_text := " ".join(cost_parts)
			var label_text := "%s (%s)" % [item.display_name, info_text]
			var can_use: bool = bm.can_battler_use_skill(_active_player_id, item) if bm != null else _active_player_state.can_use_skill(item)
			entries.append({
				"skill": item,
				"item_slot_index": -1,
				"label_text": label_text,
				"description": item.description,
				"icon": _IconGraphicHelper.get_icon_atlas_for_data(icon_set_db, item),
				"can_use": can_use,
			})

	# アイテムとして使用可能な装備も一覧へ追加（使用スキル指定または戦闘時コモンイベント設定あり）
	var equip_db: EquipmentDatabase = bm.equipment_database if bm != null else null
	var eq_inv: Dictionary = bm.get_party_equipments() if bm != null else {}
	if equip_db != null:
		for eq: EquipmentData in equip_db.equipments:
			if eq == null:
				continue
			var has_battle_ce := (not eq.battle_pre_common_event_id.strip_edges().is_empty()) or (not eq.battle_post_common_event_id.strip_edges().is_empty())
			var eq_item: SkillData = null
			if not eq.use_item_skill_id.is_empty():
				eq_item = skill_db.get_skill_by_id(eq.use_item_skill_id)
				if eq_item != null and eq_item.action_type != SkillData.ACTION_TYPE_ITEM:
					eq_item = null
				if eq_item != null and bm != null and not bm.is_skill_visible_for_battler(_active_player_id, eq_item):
					continue
			if eq_item == null and not has_battle_ce:
				continue
			if eq_item == null:
				eq_item = SkillData.new()
				eq_item.skill_id = ""
				eq_item.display_name = eq.display_name
				eq_item.description = eq.description
				eq_item.action_type = SkillData.ACTION_TYPE_ITEM
				eq_item.target_scope = SkillData.TARGET_SCOPE_SELF
				eq_item.use_message = "%2 は %1 を使った！"
			var eq_owned := int(eq_inv.get(eq.equipment_id, 0))
			if enforce_inv and eq_owned <= 0:
				continue
			var eq_label := "[装]%s (%s)" % [eq.display_name, ("所持:%d" % eq_owned) if enforce_inv else "テスト"]
			var eq_can_use := (not enforce_inv or eq_owned > 0)
			entries.append({
				"skill": eq_item,
				"equipment": eq,
				"label_text": eq_label,
				"description": eq.description if not eq.description.is_empty() else eq_item.description,
				"icon": _IconGraphicHelper.get_icon_atlas_for_data(icon_set_db, eq),
				"can_use": eq_can_use,
			})
	return entries


# エントリ収集（_collect_skill_entries / _collect_item_entries）はそのまま維持し、
# 下部のページング描画メソッドを共通コンポーネント委譲へ置き換える


func _on_battle_initiative_announced(initiative: int, escape_locked: bool) -> void:
	if actor_prompt_label == null:
		return
	if initiative == BattleManager.INITIATIVE_PREEMPTIVE:
		actor_prompt_label.text = "★ 先制攻撃！ 味方の先手！"
	elif initiative == BattleManager.INITIATIVE_SURPRISE:
		actor_prompt_label.text = "⚠ 不意打ち！（逃走不可）" if escape_locked else "⚠ 不意打ち！ 敵の先手！"


func _on_scan_results_ready(scan_entries: Array) -> void:
	if scan_entries.is_empty():
		return
	_scan_entries = scan_entries.duplicate(true)
	_scan_page_idx = 0
	_ensure_scan_overlay()
	_render_scan_overlay()
	_scan_overlay.visible = true
	if _scan_close_btn != null:
		_scan_close_btn.grab_focus()


func _ensure_scan_overlay() -> void:
	if _scan_overlay != null:
		return
	var backdrop := ColorRect.new()
	backdrop.name = "ScanResultOverlay"
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.0, 0.0, 0.0, 0.58)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	backdrop.z_index = 90
	backdrop.visible = false
	add_child(backdrop)
	_scan_overlay = backdrop

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(640, 440)
	WindowSkinHelper.apply_window_style(panel, 10.0, 8.0, 10.0, 8.0)
	center.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	panel.add_child(margin)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 8)
	margin.add_child(root_vb)

	var header_hb := HBoxContainer.new()
	root_vb.add_child(header_hb)

	_scan_title_lbl = Label.new()
	_scan_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scan_title_lbl.add_theme_font_size_override("font_size", 18)
	_scan_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.62))
	header_hb.add_child(_scan_title_lbl)

	var show_all_cb := CheckBox.new()
	show_all_cb.text = "通常耐性も表示"
	show_all_cb.button_pressed = _scan_show_normal
	show_all_cb.toggled.connect(func(pressed: bool) -> void:
		_scan_show_normal = pressed
		_render_scan_overlay()
	)
	header_hb.add_child(show_all_cb)

	_scan_hp_lbl = Label.new()
	_scan_hp_lbl.add_theme_font_size_override("font_size", 15)
	_scan_hp_lbl.add_theme_color_override("font_color", Color(0.85, 0.95, 1.0))
	root_vb.add_child(_scan_hp_lbl)

	var sep := HSeparator.new()
	root_vb.add_child(sep)

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.custom_minimum_size = Vector2(0, 280)
	root_vb.add_child(sc)

	_scan_content_vbox = VBoxContainer.new()
	_scan_content_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scan_content_vbox.add_theme_constant_override("separation", 8)
	sc.add_child(_scan_content_vbox)

	var footer_hb := HBoxContainer.new()
	footer_hb.add_theme_constant_override("separation", 8)
	root_vb.add_child(footer_hb)

	_scan_prev_btn = Button.new()
	_scan_prev_btn.text = "◀ 前の敵"
	_scan_prev_btn.pressed.connect(func() -> void:
		if _scan_entries.size() > 1:
			_scan_page_idx = posmod(_scan_page_idx - 1, _scan_entries.size())
			_render_scan_overlay()
	)
	footer_hb.add_child(_scan_prev_btn)

	_scan_page_lbl = Label.new()
	_scan_page_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scan_page_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer_hb.add_child(_scan_page_lbl)

	_scan_next_btn = Button.new()
	_scan_next_btn.text = "次の敵 ▶"
	_scan_next_btn.pressed.connect(func() -> void:
		if _scan_entries.size() > 1:
			_scan_page_idx = posmod(_scan_page_idx + 1, _scan_entries.size())
			_render_scan_overlay()
	)
	footer_hb.add_child(_scan_next_btn)

	_scan_close_btn = Button.new()
	_scan_close_btn.text = "閉じる (決定/キャンセル)"
	_scan_close_btn.custom_minimum_size = Vector2(180, 36)
	_scan_close_btn.pressed.connect(_close_scan_overlay)
	footer_hb.add_child(_scan_close_btn)


func _render_scan_overlay() -> void:
	if _scan_content_vbox == null or _scan_entries.is_empty():
		return
	for ch in _scan_content_vbox.get_children():
		_scan_content_vbox.remove_child(ch)
		ch.queue_free()

	var idx := clampi(_scan_page_idx, 0, _scan_entries.size() - 1)
	var data: Dictionary = _scan_entries[idx]
	var dname := str(data.get("display_name", "敵"))
	var lv := int(data.get("level", 1))
	var cur_hp := int(data.get("current_hp", 0))
	var max_hp := int(data.get("max_hp", 0))
	var cur_sh := int(data.get("current_shield", 0))
	var max_sh := int(data.get("max_shield", 0))

	_scan_title_lbl.text = "【みやぶる】%s  Lv.%d" % [dname, lv]
	var hp_text := "残りHP: %d / %d" % [cur_hp, max_hp]
	if max_sh > 0:
		hp_text += "    シールド: %d / %d" % [cur_sh, max_sh]
	_scan_hp_lbl.text = hp_text

	var multi := _scan_entries.size() > 1
	_scan_prev_btn.visible = multi
	_scan_next_btn.visible = multi
	_scan_page_lbl.text = ("%d / %d 体" % [idx + 1, _scan_entries.size()]) if multi else ""

	# 属性耐性セクション
	var elem_header := Label.new()
	elem_header.text = "■ 属性耐性"
	elem_header.add_theme_color_override("font_color", Color(0.55, 0.85, 1.0))
	_scan_content_vbox.add_child(elem_header)

	var elem_grid := GridContainer.new()
	elem_grid.columns = 2
	elem_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	elem_grid.add_theme_constant_override("h_separation", 18)
	elem_grid.add_theme_constant_override("v_separation", 4)
	_scan_content_vbox.add_child(elem_grid)

	var elem_added := 0
	for row in data.get("element_resistances", []):
		if typeof(row) != TYPE_DICTIONARY:
			continue
		var ename := str(row.get("name", ""))
		var mult := float(row.get("damage_multiplier", 1.0))
		var is_normal := absf(mult - 1.0) <= 0.005
		if is_normal and not _scan_show_normal:
			continue
		var tag_str := "通常 (100%)"
		var col := Color(0.82, 0.84, 0.88)
		if mult > 1.005:
			tag_str = "弱点 (%.0f%%)" % (mult * 100.0)
			col = Color(1.0, 0.48, 0.42)
		elif mult < -0.005:
			tag_str = "吸収 (%.0f%%)" % (absf(mult) * 100.0)
			col = Color(0.45, 0.95, 0.62)
		elif absf(mult) <= 0.005:
			tag_str = "無効 (0%)"
			col = Color(0.68, 0.72, 0.78)
		elif mult < 0.995:
			tag_str = "耐性 (%.0f%%)" % (mult * 100.0)
			col = Color(0.50, 0.78, 1.0)
		var lbl := Label.new()
		lbl.text = "%s: %s" % [ename, tag_str]
		lbl.add_theme_color_override("font_color", col)
		elem_grid.add_child(lbl)
		elem_added += 1
	if elem_added == 0:
		var empty_el := Label.new()
		empty_el.text = "（弱点・耐性なし／すべて通常）"
		empty_el.add_theme_color_override("font_color", Color(0.70, 0.74, 0.80))
		elem_grid.add_child(empty_el)

	# 状態異常耐性セクション
	var st_header := Label.new()
	st_header.text = "■ 状態耐性"
	st_header.add_theme_color_override("font_color", Color(0.55, 0.85, 1.0))
	_scan_content_vbox.add_child(st_header)

	var st_grid := GridContainer.new()
	st_grid.columns = 2
	st_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	st_grid.add_theme_constant_override("h_separation", 18)
	st_grid.add_theme_constant_override("v_separation", 4)
	_scan_content_vbox.add_child(st_grid)

	var st_added := 0
	for row in data.get("status_resistances", []):
		if typeof(row) != TYPE_DICTIONARY:
			continue
		var sname := str(row.get("name", ""))
		var res := float(row.get("resistance", 0.0))
		var is_normal := absf(res) <= 0.005
		if is_normal and not _scan_show_normal:
			continue
		var tag_str := "通常 (0%)"
		var col := Color(0.82, 0.84, 0.88)
		if res < -0.005:
			tag_str = "弱点 (%.0f%%)" % ((1.0 - res) * 100.0)
			col = Color(1.0, 0.48, 0.42)
		elif res >= 0.995:
			tag_str = "無効 (100%)"
			col = Color(0.68, 0.72, 0.78)
		elif res > 0.005:
			tag_str = "耐性 (+%.0f%%)" % (res * 100.0)
			col = Color(0.50, 0.78, 1.0)
		var lbl := Label.new()
		lbl.text = "%s: %s" % [sname, tag_str]
		lbl.add_theme_color_override("font_color", col)
		st_grid.add_child(lbl)
		st_added += 1
	if st_added == 0:
		var empty_st := Label.new()
		empty_st.text = "（弱点・耐性なし／すべて通常）"
		empty_st.add_theme_color_override("font_color", Color(0.70, 0.74, 0.80))
		st_grid.add_child(empty_st)


func _close_scan_overlay() -> void:
	if _scan_overlay != null:
		_scan_overlay.visible = false
	_scan_entries.clear()


# ============================================================================
# 戦闘中コモンイベント実行連携（敵グループ7種・スキル/アイテム/装備の前後）
# ============================================================================

func _setup_battle_common_event_overlay() -> void:
	if _battle_event_runner != null:
		return
	_battle_picture_manager = PictureManager.new()
	_battle_picture_manager.name = "BattlePictureManager"
	_battle_picture_manager.z_index = 94
	add_child(_battle_picture_manager)

	_battle_event_runner = MapEventRunner.new()
	_battle_event_runner.name = "BattleCommonEventRunner"
	_battle_event_runner.z_index = 95
	_battle_event_runner.message_requested.connect(_on_battle_common_message_requested)
	_battle_event_runner.message_hidden.connect(_on_battle_common_message_hidden)
	_battle_picture_manager.picture_wait_finished.connect(_battle_event_runner.notify_picture_effect_finished)
	_battle_event_runner.show_picture_requested.connect(func(cfg: Dictionary) -> void:
		if _battle_picture_manager != null:
			_battle_picture_manager.show_picture(cfg)
	)
	_battle_event_runner.move_picture_requested.connect(func(cfg: Dictionary) -> void:
		if _battle_picture_manager != null:
			_battle_picture_manager.move_picture(cfg)
	)
	_battle_event_runner.rotate_picture_requested.connect(func(cfg: Dictionary) -> void:
		if _battle_picture_manager != null:
			_battle_picture_manager.rotate_picture(cfg)
	)
	_battle_event_runner.tint_picture_requested.connect(func(cfg: Dictionary) -> void:
		if _battle_picture_manager != null:
			_battle_picture_manager.tint_picture(cfg)
	)
	_battle_event_runner.erase_picture_requested.connect(func(cfg: Dictionary) -> void:
		if _battle_picture_manager != null:
			_battle_picture_manager.erase_picture(int(cfg.get("picture_id", 1)))
	)
	add_child(_battle_event_runner)

	_battle_msg_panel = PanelContainer.new()
	_battle_msg_panel.name = "BattleCommonMessagePanel"
	_battle_msg_panel.z_index = 96
	_battle_msg_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_battle_msg_panel.offset_left = 48.0
	_battle_msg_panel.offset_right = -48.0
	_battle_msg_panel.offset_top = -170.0
	_battle_msg_panel.offset_bottom = -20.0
	_battle_msg_panel.visible = false
	WindowSkinHelper.apply_window_style(_battle_msg_panel, 14.0, 10.0, 14.0, 10.0)
	add_child(_battle_msg_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	_battle_msg_panel.add_child(vb)

	_battle_msg_speaker_lbl = Label.new()
	_battle_msg_speaker_lbl.add_theme_font_size_override("font_size", 16)
	_battle_msg_speaker_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.62))
	vb.add_child(_battle_msg_speaker_lbl)

	_battle_msg_body_lbl = Label.new()
	_battle_msg_body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_battle_msg_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_battle_msg_body_lbl.add_theme_font_size_override("font_size", 15)
	vb.add_child(_battle_msg_body_lbl)

	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_END
	vb.add_child(foot)

	_battle_msg_close_btn = Button.new()
	_battle_msg_close_btn.text = "次へ (Enter)"
	_battle_msg_close_btn.custom_minimum_size = Vector2(130, 34)
	_battle_msg_close_btn.pressed.connect(func() -> void:
		if _battle_event_runner != null:
			_battle_event_runner.notify_message_confirmed()
	)
	foot.add_child(_battle_msg_close_btn)


func _on_battle_common_message_requested(speaker: String, body: String, options: Dictionary) -> void:
	if _battle_msg_panel == null:
		if _battle_event_runner != null:
			_battle_event_runner.notify_message_confirmed()
		return
	# 連続コマンドでも1コマンドごとに内容をクリアして表示
	_battle_msg_speaker_lbl.text = ""
	_battle_msg_body_lbl.text = ""
	_battle_msg_speaker_lbl.text = speaker
	_battle_msg_speaker_lbl.visible = not speaker.strip_edges().is_empty()
	_battle_msg_body_lbl.text = body
	var win_style := clampi(int(options.get("window_style", 0)), 0, 3)
	match win_style:
		1:
			var empty_sb := StyleBoxEmpty.new()
			empty_sb.content_margin_left = 14.0
			empty_sb.content_margin_right = 14.0
			empty_sb.content_margin_top = 12.0
			empty_sb.content_margin_bottom = 12.0
			_battle_msg_panel.add_theme_stylebox_override("panel", empty_sb)
		2:
			var dim_sb := StyleBoxFlat.new()
			dim_sb.bg_color = Color(0.02, 0.03, 0.06, 0.68)
			dim_sb.content_margin_left = 16.0
			dim_sb.content_margin_right = 16.0
			dim_sb.content_margin_top = 12.0
			dim_sb.content_margin_bottom = 12.0
			_battle_msg_panel.add_theme_stylebox_override("panel", dim_sb)
		3:
			var novel_sb := StyleBoxFlat.new()
			novel_sb.bg_color = Color(0.02, 0.03, 0.07, 0.78)
			novel_sb.content_margin_left = 24.0
			novel_sb.content_margin_right = 24.0
			novel_sb.content_margin_top = 18.0
			novel_sb.content_margin_bottom = 18.0
			_battle_msg_panel.add_theme_stylebox_override("panel", novel_sb)
		_:
			WindowSkinHelper.apply_window_style(_battle_msg_panel, 12.0, 10.0, 12.0, 10.0)
	_battle_msg_panel.visible = true
	if _battle_msg_close_btn != null:
		_battle_msg_close_btn.grab_focus()


func _on_battle_common_message_hidden() -> void:
	if _battle_msg_panel != null:
		_battle_msg_panel.visible = false


func _get_current_troop_data() -> EnemyTroopData:
	if _current_troop_id.is_empty() or controller == null or controller.battle_manager == null:
		return null
	var tdb: EnemyTroopDatabase = controller.battle_manager.enemy_troop_database
	if tdb == null:
		return null
	return tdb.get_troop_by_id(_current_troop_id)


func _get_or_create_battle_event_session() -> MapRuntimeSession:
	if _event_session != null:
		return _event_session
	if _fallback_battle_session == null:
		_fallback_battle_session = MapRuntimeSession.new()
		_fallback_battle_session.initialize_from_databases(false)
	return _fallback_battle_session


func _sync_battle_manager_to_session(sess: MapRuntimeSession) -> void:
	if sess == null or controller == null or controller.battle_manager == null:
		return
	var bm := controller.battle_manager
	if _battle_event_runner != null:
		var allies: Array = []
		var enemies: Array = []
		for st: BattlerState in bm.get_all_battler_states():
			if st == null:
				continue
			if st.get_team() == BattleManager.BATTLE_TEAM_PLAYER:
				allies.append(st)
			elif st.get_team() == BattleManager.BATTLE_TEAM_ENEMY:
				enemies.append(st)
		_battle_event_runner.set_battle_context(allies, enemies, bm)
	if sess == _fallback_battle_session:
		sess.party.clear()
		for st: BattlerState in bm.get_all_battler_states():
			if st != null and st.get_team() == BattleManager.BATTLE_TEAM_PLAYER:
				sess.party.append(st)
		sess.flags = bm.get_runtime_flags().duplicate(true)
		sess.int_vars = bm.get_runtime_int_vars().duplicate(true)
		sess.float_vars = bm.get_runtime_float_vars().duplicate(true)


func _sync_session_to_battle_manager(sess: MapRuntimeSession) -> void:
	if sess == null or controller == null or controller.battle_manager == null:
		return
	var bm := controller.battle_manager
	bm.set_runtime_flags(sess.flags.duplicate(true))
	bm.set_runtime_int_vars(sess.int_vars.duplicate(true))
	bm.set_runtime_float_vars(sess.float_vars.duplicate(true))
	bm.ally_level_cap = sess.ally_level_cap
	bm.enemy_level_cap = sess.enemy_level_cap
	bm.current_difficulty_id = sess.current_difficulty_id
	if _is_event_battle:
		bm.set_party_resources(sess.gold, sess.inventory_items.duplicate(true), true)
		bm.set_party_equipments(sess.inventory_equipments.duplicate(true))


func _enqueue_battle_common_events(common_event_ids: PackedStringArray) -> void:
	if common_event_ids.is_empty() or _battle_event_runner == null:
		return
	var sess := _get_or_create_battle_event_session()
	var ce_db: CommonEventDatabase = sess.common_event_db if (sess != null and sess.common_event_db != null) else DatabaseStorage.load_common_event_database()
	if ce_db == null:
		return
	var added := false
	for raw_id: String in common_event_ids:
		var cid := raw_id.strip_edges()
		if cid.is_empty():
			continue
		var ev := ce_db.get_event_by_id(cid)
		if ev == null or ev.commands.is_empty():
			continue
		_pending_common_event_queue.append(cid)
		added = true
	if added:
		_pump_battle_common_event_queue()


func _pump_battle_common_event_queue() -> void:
	if _is_running_battle_common_events or _pending_common_event_queue.is_empty():
		return
	var bm: BattleManager = controller.battle_manager if controller != null else null
	_is_running_battle_common_events = true
	if bm != null:
		bm.set_event_paused(true)
	var sess := _get_or_create_battle_event_session()
	_sync_battle_manager_to_session(sess)
	while not _pending_common_event_queue.is_empty():
		var next_id: String = _pending_common_event_queue.pop_front()
		# 戦闘中（敵グループ・スキル・アイテム・装備）からの呼び出しはマップイベント以外のため event_scope_key="" とする
		await _battle_event_runner.run_common_event(next_id, sess, "")
	_sync_session_to_battle_manager(sess)
	if _battle_event_runner != null:
		_battle_event_runner.clear_battle_context()
	_is_running_battle_common_events = false
	if bm != null:
		bm.set_event_paused(false)
	_refresh_all_ui()


func _on_battle_started_notified(_mode: int) -> void:
	var tr := _get_current_troop_data()
	if tr != null and not tr.common_event_battle_start.strip_edges().is_empty():
		_enqueue_battle_common_events(PackedStringArray([tr.common_event_battle_start.strip_edges()]))


func _on_turn_started_notified(_turn_number: int) -> void:
	var tr := _get_current_troop_data()
	if tr != null and not tr.common_event_turn_start.strip_edges().is_empty():
		_enqueue_battle_common_events(PackedStringArray([tr.common_event_turn_start.strip_edges()]))


func _on_turn_ended_notified(_turn_number: int) -> void:
	var tr := _get_current_troop_data()
	if tr != null and not tr.common_event_turn_end.strip_edges().is_empty():
		_enqueue_battle_common_events(PackedStringArray([tr.common_event_turn_end.strip_edges()]))


func _on_action_starting_notified(action_info: Dictionary) -> void:
	var ids := PackedStringArray()
	var tr := _get_current_troop_data()
	if tr != null:
		var astart := tr.common_event_action_start.strip_edges()
		if not astart.is_empty():
			ids.push_back(astart)
	var bm: BattleManager = controller.battle_manager if controller != null else null
	var sid := str(action_info.get("skill_id", "")).strip_edges()
	if not sid.is_empty() and bm != null and bm.skill_database != null:
		var sk: SkillData = bm.skill_database.get_skill_by_id(sid)
		if sk != null and not sk.is_passive():
			var pre_id := sk.battle_pre_common_event_id.strip_edges()
			if not pre_id.is_empty() and not ids.has(pre_id):
				ids.push_back(pre_id)
	var eq_id := str(action_info.get("used_equipment_id", "")).strip_edges()
	if not eq_id.is_empty() and bm != null and bm.equipment_database != null:
		var eq: EquipmentData = bm.equipment_database.get_equipment_by_id(eq_id)
		if eq != null:
			var eq_pre := eq.battle_pre_common_event_id.strip_edges()
			if not eq_pre.is_empty() and not ids.has(eq_pre):
				ids.push_back(eq_pre)
	if not ids.is_empty():
		_enqueue_battle_common_events(ids)


func _on_action_executed_notified(result: Dictionary) -> void:
	var ids := PackedStringArray()
	var bm: BattleManager = controller.battle_manager if controller != null else null
	var sid := str(result.get("skill_id", "")).strip_edges()
	if not sid.is_empty() and bm != null and bm.skill_database != null:
		var sk: SkillData = bm.skill_database.get_skill_by_id(sid)
		if sk != null and not sk.is_passive():
			var post_id := sk.battle_post_common_event_id.strip_edges()
			if not post_id.is_empty():
				ids.push_back(post_id)
	var eq_id := str(result.get("used_equipment_id", "")).strip_edges()
	if not eq_id.is_empty() and bm != null and bm.equipment_database != null:
		var eq: EquipmentData = bm.equipment_database.get_equipment_by_id(eq_id)
		if eq != null:
			var eq_post := eq.battle_post_common_event_id.strip_edges()
			if not eq_post.is_empty() and not ids.has(eq_post):
				ids.push_back(eq_post)
	var tr := _get_current_troop_data()
	if tr != null:
		var aend := tr.common_event_action_end.strip_edges()
		if not aend.is_empty() and not ids.has(aend):
			ids.push_back(aend)
	if not ids.is_empty():
		_enqueue_battle_common_events(ids)


func _on_battler_knocked_out_notified(battler_id: int, state: BattlerState) -> void:
	if state != null and state.get_team() == BattleManager.BATTLE_TEAM_ENEMY:
		_start_enemy_defeat_animation(battler_id, state)
	var tr := _get_current_troop_data()
	if tr != null and not tr.common_event_ko.strip_edges().is_empty():
		_enqueue_battle_common_events(PackedStringArray([tr.common_event_ko.strip_edges()]))


# ============================================================================
# 敵グループ連戦・カットイン演出ハンドラ
# ============================================================================

func _run_battle_common_event_blocking(common_event_id: String) -> void:
	var cid := common_event_id.strip_edges()
	if cid.is_empty() or _battle_event_runner == null:
		return
	var sess := _get_or_create_battle_event_session()
	var ce_db: CommonEventDatabase = sess.common_event_db if (sess != null and sess.common_event_db != null) else DatabaseStorage.load_common_event_database()
	if ce_db == null:
		return
	var ev := ce_db.get_event_by_id(cid)
	if ev == null or ev.commands.is_empty():
		return
	_sync_battle_manager_to_session(sess)
	# 連戦前後コモンはマップイベント以外からの呼び出しのため event_scope_key="" とする
	await _battle_event_runner.run_common_event(cid, sess, "")
	_sync_session_to_battle_manager(sess)
	if _battle_event_runner != null:
		_battle_event_runner.clear_battle_context()


func _on_chain_battle_requested(chain_info: Dictionary) -> void:
	var bm: BattleManager = controller.battle_manager if controller != null else null
	if bm == null:
		return
	var next_tid := str(chain_info.get("next_troop_id", "")).strip_edges()
	var pre_ce := str(chain_info.get("pre_common_event_id", "")).strip_edges()
	var post_ce := str(chain_info.get("post_common_event_id", "")).strip_edges()

	bm.set_event_paused(true)
	if not pre_ce.is_empty():
		await _run_battle_common_event_blocking(pre_ce)

	_current_troop_id = next_tid
	_enemy_defeat_anim_states.clear()
	bm.proceed_to_chain_battle(next_tid)
	_selected_enemy_id = -1
	_ensure_valid_targets()
	_refresh_all_ui()

	if not post_ce.is_empty():
		_enqueue_battle_common_events(PackedStringArray([post_ce]))


func _on_chain_battle_ended_notified(chain_end_ce_id: String) -> void:
	var cid := chain_end_ce_id.strip_edges()
	if not cid.is_empty():
		_enqueue_battle_common_events(PackedStringArray([cid]))


func _ensure_cutin_overlay() -> void:
	if _cutin_overlay != null:
		return
	_cutin_overlay = Control.new()
	_cutin_overlay.name = "CutinOverlay"
	_cutin_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cutin_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cutin_overlay.z_index = 85
	_cutin_overlay.visible = false
	add_child(_cutin_overlay)

	_cutin_band = PanelContainer.new()
	_cutin_band.name = "CutinBand"
	_cutin_band.set_anchors_preset(Control.PRESET_HCENTER_WIDE)
	_cutin_band.anchor_top = 0.24
	_cutin_band.anchor_bottom = 0.56
	_cutin_band.offset_left = 0.0
	_cutin_band.offset_right = 0.0
	_cutin_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var band_style := StyleBoxFlat.new()
	band_style.bg_color = Color(0.04, 0.08, 0.18, 0.86)
	band_style.border_color = Color(1.0, 0.84, 0.35, 0.95)
	band_style.border_width_top = 3
	band_style.border_width_bottom = 3
	band_style.content_margin_left = 28
	band_style.content_margin_right = 28
	band_style.content_margin_top = 8
	band_style.content_margin_bottom = 8
	_cutin_band.add_theme_stylebox_override("panel", band_style)
	_cutin_overlay.add_child(_cutin_band)

	var hb := HBoxContainer.new()
	hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", 24)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cutin_band.add_child(hb)

	_cutin_portrait = TextureRect.new()
	_cutin_portrait.name = "CutinPortraitTexture"
	_cutin_portrait.custom_minimum_size = Vector2(200, 180)
	_cutin_portrait.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cutin_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cutin_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_cutin_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(_cutin_portrait)

	var text_vb := VBoxContainer.new()
	text_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	text_vb.add_theme_constant_override("separation", 6)
	text_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(text_vb)

	_cutin_actor_lbl = Label.new()
	_cutin_actor_lbl.name = "CutinActorLabel"
	_cutin_actor_lbl.add_theme_font_size_override("font_size", 20)
	_cutin_actor_lbl.add_theme_color_override("font_color", Color(0.82, 0.92, 1.0))
	text_vb.add_child(_cutin_actor_lbl)

	_cutin_skill_lbl = Label.new()
	_cutin_skill_lbl.name = "CutinSkillLabel"
	_cutin_skill_lbl.add_theme_font_size_override("font_size", 32)
	_cutin_skill_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42))
	text_vb.add_child(_cutin_skill_lbl)


func _on_cutin_requested(actor_state: BattlerState, action_name: String, cutin_tex: Texture2D) -> void:
	_ensure_cutin_overlay()
	if _cutin_tween != null and _cutin_tween.is_valid():
		_cutin_tween.kill()
	_cutin_actor_lbl.text = actor_state.get_display_name() if actor_state != null else ""
	_cutin_skill_lbl.text = action_name
	_cutin_portrait.texture = cutin_tex
	_cutin_portrait.visible = (cutin_tex != null)
	# 敵画像フォールバック時のみ敵色調シェーダーを適用
	var src: BattlerData = actor_state.get_source_data() if actor_state != null else null
	if src != null and not src.is_ally and src.cutin_graphic_path.strip_edges().is_empty():
		_EnemyGraphicHelper.apply_color_material(_cutin_portrait, src)
	else:
		_cutin_portrait.material = null
	_cutin_overlay.visible = true
	_cutin_overlay.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_cutin_tween = create_tween()
	_cutin_tween.tween_property(_cutin_overlay, "modulate:a", 1.0, BattleSceneController.CUTIN_FADE_IN_SEC)
	_cutin_tween.tween_interval(BattleSceneController.CUTIN_HOLD_SEC)
	_cutin_tween.tween_property(_cutin_overlay, "modulate:a", 0.0, BattleSceneController.CUTIN_FADE_OUT_SEC)
	_cutin_tween.tween_callback(func() -> void:
		if _cutin_overlay != null:
			_cutin_overlay.visible = false
		if controller != null:
			controller.notify_cutin_finished()
	)


func _stop_cutin_overlay() -> void:
	if _cutin_tween != null and _cutin_tween.is_valid():
		_cutin_tween.kill()
	_cutin_tween = null
	if _cutin_overlay != null:
		_cutin_overlay.visible = false
	if controller != null:
		controller.notify_cutin_finished()
