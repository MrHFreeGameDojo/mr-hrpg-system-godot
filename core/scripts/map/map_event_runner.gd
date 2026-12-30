extends Control
class_name MapEventRunner

const _ScreenTransitionHelper := preload("res://core/scripts/common/screen_transition_helper.gd")

## マップイベントコマンドを順次・再帰的に実行するイベントインタプリタ兼オーバーレイUI。
## 対応コマンド:
##   文章の表示 / 選択肢 / 文章のスクロール表示 / バトルの実行 / ショップの実行 /
##   メニューの呼び出し / タイトルへ / フラグ操作 / 通常変数操作 / 小数点変数操作 /
##   文字列変数操作 / 条件分岐

signal event_started()
signal event_finished()
signal message_requested(speaker: String, body: String, options: Dictionary)
signal message_hidden()
signal shop_requested(config: Dictionary)
signal bank_requested(config: Dictionary)
signal item_storage_requested(config: Dictionary)
signal menu_requested()
signal save_requested()
signal auto_save_requested()
signal erase_event_requested(event_scope_key: String)
signal change_tileset_requested(tileset_id: String)
signal get_location_info_requested(cmd: Dictionary)
signal set_event_location_requested(cmd: Dictionary, event_scope_key: String)
signal set_move_route_requested(config: Dictionary, event_scope_key: String)
signal gather_followers_requested()
signal scroll_map_requested(config: Dictionary)
signal change_panorama_requested(config: Dictionary)
signal change_fog_requested(config: Dictionary)
signal set_weather_requested(config: Dictionary)
signal fadeout_screen_requested(config: Dictionary)
signal fadein_screen_requested(config: Dictionary)
signal tint_screen_requested(config: Dictionary)
signal flash_screen_requested(config: Dictionary)
signal shake_screen_requested(config: Dictionary)
signal show_picture_requested(config: Dictionary)
signal move_picture_requested(config: Dictionary)
signal rotate_picture_requested(config: Dictionary)
signal tint_picture_requested(config: Dictionary)
signal erase_picture_requested(config: Dictionary)
signal enable_picture_mask_requested(config: Dictionary)
signal show_mask_requested(config: Dictionary)
signal clear_mask_requested(config: Dictionary)
signal play_map_bgm_requested()
signal quick_notice_requested(top_text: String, main_text: String)
signal recollection_effect_requested(config: Dictionary)
signal letterbox_effect_requested(config: Dictionary)
signal map_light_changed()
signal show_animation_requested(config: Dictionary, event_scope_key: String)
signal battle_show_animation_requested(config: Dictionary)
signal teleport_requested()
signal party_formation_requested()
signal job_screen_requested(actor_id: String)
signal enemy_encyclopedia_requested()
signal item_encyclopedia_requested()
signal name_input_requested(config: Dictionary)
signal forged_equipment_ui_requested(mode: String)
signal new_game_plus_reset_requested()
signal battle_requested(enemy_ids: PackedStringArray, can_escape: bool, continue_on_lose: bool)
signal battle_with_audio_requested(enemy_ids: PackedStringArray, can_escape: bool, continue_on_lose: bool, audio_config: Dictionary)
signal transfer_requested(config: Dictionary)
signal vehicle_boarding_requested(vehicle_type: String)
signal return_to_game_title_requested()
signal battle_abort_requested(result: String)
signal state_command_applied(cmd_type: String)

signal _sig_message_done()
signal _sig_choice_picked(choice_idx: int)
signal _sig_number_input_done(accepted: bool, value: int)
signal _sig_scroll_done()
signal _sig_staff_roll_done()
signal _sig_shop_done()
signal _sig_bank_done()
signal _sig_item_storage_done()
signal _sig_menu_done()
signal _sig_save_done()
signal _sig_teleport_done()
signal _sig_party_formation_done()
signal _sig_job_screen_done()
signal _sig_encyclopedia_done()
signal _sig_name_input_done()
signal _sig_forged_ui_done()
signal _sig_battle_done(outcome: String)
signal _sig_transfer_done()
signal _sig_vehicle_boarding_done()
signal _sig_gameover_done()
signal _sig_scroll_map_done()
signal _sig_move_route_done(wait_key: String)
signal _sig_weather_done()
signal _sig_screen_effect_done(effect_kind: String)
signal _sig_picture_effect_done(wait_key: String)
signal _sig_animation_done(wait_key: String)

var _animation_wait_seq: int = 0
var _pending_animation_wait_keys: Dictionary = {}
var _completed_animation_wait_keys: Dictionary = {}

var _picture_wait_seq: int = 0
var _pending_picture_wait_keys: Dictionary = {}
var _completed_picture_wait_keys: Dictionary = {}
var _move_route_wait_seq: int = 0
var _pending_move_route_wait_keys: Dictionary = {}
var _completed_move_route_wait_keys: Dictionary = {}

const MAX_COMMON_EVENT_DEPTH := 32
const MAX_SYNC_FLOW_STEPS := 10000

const _FLOW_NONE := ""
const _FLOW_BREAK_LOOP := "break_loop"
const _FLOW_EXIT_EVENT := "exit_event"
const _FLOW_JUMP_LABEL := "jump_label"

var _running: bool = false
var _abort_requested: bool = false
var _sync_flow_steps: int = 0
var _waiting_message: bool = false
var _waiting_choice: bool = false
var _waiting_number_input: bool = false
var _waiting_scroll: bool = false
var _waiting_staff_roll: bool = false
var _waiting_gameover: bool = false
var _gameover_audio_seq_id: int = 0
var _active_session: MapRuntimeSession = null
var _battle_ally_states: Array = []
var _battle_enemy_states: Array = []
var _battle_manager_ref: Object = null
var _map_view_ref: Object = null
var _character_resolver: Callable = Callable()

var _choice_cancel_type: int = -1
var _choice_count: int = 0
var _choice_focused_index: int = -1
var _choice_suppress_cursor_se: bool = false
var _choice_last_input_was_pointer: bool = false

var _number_input_digits: int = 4
var _number_input_allow_cancel: bool = true
var _number_input_value_str: String = "0"
var _number_input_focused_index: int = -1
var _number_input_suppress_cursor_se: bool = false
var _number_input_last_input_was_pointer: bool = false

# UI ノード（選択肢 / 数値入力 / 文章スクロール / スタッフロール / 共通ゲームオーバー）
var _choice_backdrop: ColorRect = null
var _choice_panel: PanelContainer = null
var _choice_prompt_label: Label = null
var _choice_scroll: ScrollContainer = null
var _choice_buttons_box: VBoxContainer = null

var _number_backdrop: ColorRect = null
var _number_panel: PanelContainer = null
var _number_prompt_label: Label = null
var _number_value_label: Label = null
var _number_keypad_btns: Array[Button] = []
var _number_cancel_btn: Button = null
var _number_ok_btn: Button = null

var _scroll_overlay: Control = null
var _scroll_clip: Control = null
var _scroll_title_label: Label = null
var _scroll_text_label: Label = null
var _scroll_hint_label: Label = null
var _scroll_speed: float = 48.0
var _scroll_allow_ff: bool = true
var _scroll_y: float = 0.0
var _scroll_pointer_ff: bool = false

var _staff_roll_overlay: StaffRollOverlay = null
var _gameover_overlay: GameOverOverlay = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_overlays()


func is_running() -> bool:
	return _running


func is_waiting_message() -> bool:
	return _waiting_message


func is_showing_choices() -> bool:
	return _waiting_choice


func is_showing_number_input() -> bool:
	return _waiting_number_input


func is_scrolling_text() -> bool:
	return _waiting_scroll or _waiting_staff_roll


func is_showing_staff_roll() -> bool:
	return _waiting_staff_roll


func is_showing_game_over() -> bool:
	return _waiting_gameover


func notify_message_confirmed() -> void:
	if _waiting_message:
		_waiting_message = false
		message_hidden.emit()
		_sig_message_done.emit()


func notify_shop_closed() -> void:
	_sig_shop_done.emit()


func notify_bank_closed() -> void:
	_sig_bank_done.emit()


func notify_item_storage_closed() -> void:
	_sig_item_storage_done.emit()


func notify_menu_closed() -> void:
	_sig_menu_done.emit()


func notify_save_closed() -> void:
	_sig_save_done.emit()


func notify_teleport_finished() -> void:
	_sig_teleport_done.emit()


func notify_party_formation_closed() -> void:
	_sig_party_formation_done.emit()


func notify_job_screen_closed() -> void:
	_sig_job_screen_done.emit()


func notify_encyclopedia_closed() -> void:
	_sig_encyclopedia_done.emit()


func notify_name_input_finished() -> void:
	_sig_name_input_done.emit()


func notify_forged_equipment_ui_finished() -> void:
	_sig_forged_ui_done.emit()


func notify_battle_finished(outcome: String) -> void:
	_sig_battle_done.emit(outcome)


func notify_transfer_finished() -> void:
	_sig_transfer_done.emit()


func notify_vehicle_boarding_finished() -> void:
	_sig_vehicle_boarding_done.emit()


func notify_scroll_map_finished() -> void:
	_sig_scroll_map_done.emit()


func notify_move_route_finished(wait_key: String = "") -> void:
	if not wait_key.is_empty() and _pending_move_route_wait_keys.has(wait_key):
		_completed_move_route_wait_keys[wait_key] = true
	_sig_move_route_done.emit(wait_key)


func _next_move_route_wait_key() -> String:
	_move_route_wait_seq += 1
	return "ev_mroute_%d" % _move_route_wait_seq


func _await_move_route(wait_key: String) -> void:
	if wait_key.is_empty():
		return
	if _completed_move_route_wait_keys.has(wait_key):
		_pending_move_route_wait_keys.erase(wait_key)
		_completed_move_route_wait_keys.erase(wait_key)
		_reset_sync_flow_steps()
		return
	while is_inside_tree():
		var finished_key: String = await _sig_move_route_done
		if finished_key.is_empty() or finished_key == wait_key:
			break
	_pending_move_route_wait_keys.erase(wait_key)
	_completed_move_route_wait_keys.erase(wait_key)
	_reset_sync_flow_steps()


func notify_weather_finished() -> void:
	_sig_weather_done.emit()


func notify_screen_effect_finished(effect_kind: String = "") -> void:
	_sig_screen_effect_done.emit(effect_kind)


func _await_screen_effect(effect_kind: String) -> void:
	while is_inside_tree():
		var finished_kind: String = await _sig_screen_effect_done
		if finished_kind.is_empty() or finished_kind == effect_kind:
			break
	_reset_sync_flow_steps()


func notify_picture_effect_finished(wait_key: String = "") -> void:
	if not wait_key.is_empty() and _pending_picture_wait_keys.has(wait_key):
		_completed_picture_wait_keys[wait_key] = true
	_sig_picture_effect_done.emit(wait_key)


func _next_picture_wait_key(kind: String, picture_id: int) -> String:
	_picture_wait_seq += 1
	return "ev_pic_%s_%d_%d" % [kind, picture_id, _picture_wait_seq]


func _await_picture_effect(wait_key: String) -> void:
	if wait_key.is_empty():
		return
	if _completed_picture_wait_keys.has(wait_key):
		_pending_picture_wait_keys.erase(wait_key)
		_completed_picture_wait_keys.erase(wait_key)
		_reset_sync_flow_steps()
		return
	while is_inside_tree():
		var finished_key: String = await _sig_picture_effect_done
		if finished_key.is_empty() or finished_key == wait_key:
			break
	_pending_picture_wait_keys.erase(wait_key)
	_completed_picture_wait_keys.erase(wait_key)
	_reset_sync_flow_steps()


func _resolve_picture_xy(cmd: Dictionary) -> Vector2:
	if str(cmd.get("coord_mode", "direct")) == "variable" and _active_session != null:
		var vx := float(_active_session.get_int_var(str(cmd.get("x_var_key", "1"))))
		var vy := float(_active_session.get_int_var(str(cmd.get("y_var_key", "1"))))
		return Vector2(vx, vy)
	return Vector2(float(cmd.get("x", 0.0)), float(cmd.get("y", 0.0)))


func notify_animation_finished(wait_key: String = "") -> void:
	if not wait_key.is_empty() and _pending_animation_wait_keys.has(wait_key):
		_completed_animation_wait_keys[wait_key] = true
		_pending_animation_wait_keys.erase(wait_key)
	_sig_animation_done.emit(wait_key)


func _next_animation_wait_key(is_battle: bool) -> String:
	_animation_wait_seq += 1
	return "%s_anim_%d" % ["battle" if is_battle else "map", _animation_wait_seq]


func _await_animation_effect(wait_key: String) -> void:
	if wait_key.is_empty():
		return
	if _completed_animation_wait_keys.has(wait_key):
		_completed_animation_wait_keys.erase(wait_key)
		_pending_animation_wait_keys.erase(wait_key)
		_reset_sync_flow_steps()
		return
	while _pending_animation_wait_keys.has(wait_key):
		var finished_key: String = await _sig_animation_done
		if finished_key.is_empty() or finished_key == wait_key:
			break
	_pending_animation_wait_keys.erase(wait_key)
	_completed_animation_wait_keys.erase(wait_key)
	_reset_sync_flow_steps()


func _run_show_animation_command(cmd: Dictionary, is_battle: bool, event_scope_key: String) -> void:
	var anim_set_id := str(cmd.get("animation_set_id", "")).strip_edges()
	var wait_flag := bool(cmd.get("wait_for_completion", true))
	var sig_name: StringName = &"battle_show_animation_requested" if is_battle else &"show_animation_requested"
	var has_listener := not get_signal_connection_list(sig_name).is_empty()
	var payload := {
		"animation_set_id": anim_set_id,
		"start_point": MapEventCommand.normalize_animation_point(cmd.get("start_point", {}), "start", is_battle),
		"mid_enabled": bool(cmd.get("mid_enabled", false)),
		"mid_point": MapEventCommand.normalize_animation_point(cmd.get("mid_point", {}), "mid", is_battle),
		"end_point": MapEventCommand.normalize_animation_point(cmd.get("end_point", {}), "end", is_battle),
		"wait_for_completion": wait_flag,
		"is_battle": is_battle,
	}
	var wait_key := ""
	if wait_flag and not anim_set_id.is_empty() and has_listener:
		wait_key = _next_animation_wait_key(is_battle)
		payload["wait_key"] = wait_key
		_pending_animation_wait_keys[wait_key] = true
		_completed_animation_wait_keys.erase(wait_key)
	if is_battle:
		battle_show_animation_requested.emit(payload)
	else:
		show_animation_requested.emit(payload, event_scope_key)
	if not wait_key.is_empty():
		await _await_animation_effect(wait_key)


## 戦闘中イベントコマンド実行用のバトラー配列・BattleManager参照を設定する
func set_battle_context(ally_states: Array, enemy_states: Array, battle_manager: Object = null) -> void:
	_battle_ally_states = ally_states
	_battle_enemy_states = enemy_states
	_battle_manager_ref = battle_manager


func clear_battle_context() -> void:
	_battle_ally_states = []
	_battle_enemy_states = []
	_battle_manager_ref = null


## マップキャラクター情報取得用の MapViewNode 参照を設定する
func set_map_view_ref(map_view: Object) -> void:
	_map_view_ref = map_view


## キャラクター情報解決用のカスタムリゾルバを設定する（テスト・拡張用）
func set_character_resolver(resolver: Callable) -> void:
	_character_resolver = resolver


func _build_state_runtime_context() -> Dictionary:
	return {
		"battle_ally_states": _battle_ally_states,
		"battle_enemy_states": _battle_enemy_states,
		"battle_manager": _battle_manager_ref,
		"map_view": _map_view_ref,
		"character_resolver": _character_resolver,
	}


## エンカウント戦闘敗北など、イベント実行外からも共通のゲームオーバー画面＆タイトル遷移を実行する
func show_game_over_and_return_to_title(config: Dictionary = {}, session: MapRuntimeSession = null) -> void:
	if _waiting_gameover:
		return
	var prev_session := _active_session
	if session != null:
		_active_session = session
	var was_running := _running
	_running = true
	await _show_game_over_and_wait(config)
	_running = was_running
	_active_session = prev_session
	return_to_game_title_requested.emit()


func run_event(ev: MapEventData, session: MapRuntimeSession, map_id: String = "") -> void:
	if ev == null:
		return
	ev.ensure_pages_initialized()
	var scope_key := MapRuntimeSession.build_event_scope_key(map_id, ev.event_id)
	var page := ev.resolve_active_page(session, scope_key)
	if page == null and not ev.pages.is_empty():
		page = ev.pages[0]
	await run_event_page(ev, page, session, map_id)


func _reset_wait_states() -> void:
	_running = false
	_waiting_message = false
	_waiting_choice = false
	_waiting_number_input = false
	_number_input_focused_index = -1
	_number_input_suppress_cursor_se = false
	_waiting_scroll = false
	_waiting_staff_roll = false
	_waiting_gameover = false
	_pending_animation_wait_keys.clear()
	_completed_animation_wait_keys.clear()
	if _number_backdrop != null:
		_number_backdrop.visible = false
	if _choice_backdrop != null:
		_choice_backdrop.visible = false


func run_event_page(ev: MapEventData, page: MapEventPageData, session: MapRuntimeSession, map_id: String = "") -> void:
	if _running or ev == null:
		return
	var cmd_list: Array = page.commands if page != null else ev.commands
	if cmd_list.is_empty():
		return
	_running = true
	_abort_requested = false
	_sync_flow_steps = 0
	_active_session = session
	event_started.emit()

	var scope_key := MapRuntimeSession.build_event_scope_key(map_id, ev.event_id)
	await _execute_event_scope(cmd_list, ev.event_name, session, scope_key, 0)

	_reset_wait_states()
	event_finished.emit()


## ゲーム開始時に自動実行されるイベント（セルフフラグ・セルフ通常変数は一切実行されない）
func run_game_start_event(commands: Array, session: MapRuntimeSession) -> void:
	if _running or commands.is_empty():
		return
	_running = true
	_abort_requested = false
	_sync_flow_steps = 0
	_active_session = session
	event_started.emit()

	# event_scope_key を空文字にすることで、セルフフラグ・セルフ通常変数の操作を完全無効化する
	await _execute_event_scope(commands, "システム", session, "", 0)

	_reset_wait_states()
	event_finished.emit()


## 指定されたコモンイベントIDを単体実行する（マップイベント以外からの呼び出し時は event_scope_key="" を渡す）
func run_common_event(common_event_id: String, session: MapRuntimeSession, event_scope_key: String = "") -> void:
	var clean_id := common_event_id.strip_edges()
	if clean_id.is_empty():
		return
	await run_common_events(PackedStringArray([clean_id]), session, event_scope_key)


## 複数のコモンイベントIDを順番に実行する（存在しないID・未指定IDはエラーなくスキップ）
func run_common_events(common_event_ids: PackedStringArray, session: MapRuntimeSession, event_scope_key: String = "") -> void:
	if _running or common_event_ids.is_empty():
		return
	var ce_db: CommonEventDatabase = session.common_event_db if (session != null and session.common_event_db != null) else DatabaseStorage.load_common_event_database()
	if ce_db == null:
		return
	var resolved_events: Array[CommonEventData] = []
	for raw_id: String in common_event_ids:
		var clean_id := raw_id.strip_edges()
		if clean_id.is_empty():
			continue
		var ev := ce_db.get_event_by_id(clean_id)
		if ev != null and not ev.commands.is_empty():
			resolved_events.append(ev)
	if resolved_events.is_empty():
		return

	_running = true
	_abort_requested = false
	_sync_flow_steps = 0
	_active_session = session
	event_started.emit()

	for ev: CommonEventData in resolved_events:
		if _abort_requested:
			break
		var speaker := ev.display_name if not ev.display_name.strip_edges().is_empty() else "システム"
		await _execute_event_scope(ev.commands, speaker, session, event_scope_key, 1)

	_reset_wait_states()
	event_finished.emit()


static func _flow_none() -> Dictionary:
	return { "action": _FLOW_NONE }


func _reset_sync_flow_steps() -> void:
	_sync_flow_steps = 0


func _consume_sync_flow_step(context_label: String) -> bool:
	_sync_flow_steps += 1
	if _sync_flow_steps > MAX_SYNC_FLOW_STEPS:
		push_warning("MapEventRunner: %s の同期連続実行上限 (%d) を超えたためイベント処理を安全に中断しました。" % [context_label, MAX_SYNC_FLOW_STEPS])
		return false
	return true


func _execute_event_scope(
		root_commands: Array,
		default_speaker: String,
		session: MapRuntimeSession,
		event_scope_key: String = "",
		common_depth: int = 0) -> void:
	var flow: Dictionary = await _execute_command_list(
		root_commands, default_speaker, session, event_scope_key, common_depth, root_commands, 0, 0
	)
	while not _abort_requested and str(flow.get("action", _FLOW_NONE)) == _FLOW_JUMP_LABEL:
		if not _consume_sync_flow_step("ラベルジャンプ"):
			return
		var jump_path: Array = flow.get("path", [])
		if jump_path.is_empty():
			return
		flow = await _execute_along_label_path(
			jump_path, 0, default_speaker, session, event_scope_key, common_depth, root_commands, 0
		)


func _execute_along_label_path(
		jump_path: Array,
		depth: int,
		default_speaker: String,
		session: MapRuntimeSession,
		event_scope_key: String,
		common_depth: int,
		scope_root_commands: Array,
		loop_depth: int = 0) -> Dictionary:
	if _abort_requested or depth < 0 or depth >= jump_path.size():
		return _flow_none()
	var node: Dictionary = jump_path[depth]
	var cmds: Array = node["commands"]
	var idx: int = int(node["index"])
	var is_loop: bool = bool(node["is_loop"])
	var next_loop_depth := loop_depth + (1 if is_loop else 0)

	var flow := _flow_none()
	if depth == jump_path.size() - 1:
		flow = await _execute_command_list(
			cmds, default_speaker, session, event_scope_key, common_depth, scope_root_commands, idx, next_loop_depth
		)
	else:
		flow = await _execute_along_label_path(
			jump_path, depth + 1, default_speaker, session, event_scope_key, common_depth, scope_root_commands, next_loop_depth
		)
		if not _abort_requested and str(flow.get("action", _FLOW_NONE)) == _FLOW_NONE:
			flow = await _execute_command_list(
				cmds, default_speaker, session, event_scope_key, common_depth, scope_root_commands, idx + 1, next_loop_depth
			)

	if is_loop:
		while not _abort_requested:
			var act := str(flow.get("action", _FLOW_NONE))
			if act == _FLOW_BREAK_LOOP:
				return _flow_none()
			if act != _FLOW_NONE:
				return flow
			if not _consume_sync_flow_step("ループ"):
				return { "action": _FLOW_EXIT_EVENT }
			flow = await _execute_command_list(
				cmds, default_speaker, session, event_scope_key, common_depth, scope_root_commands, 0, next_loop_depth
			)
	return flow


func _execute_command_list(
		commands: Array,
		default_speaker: String,
		session: MapRuntimeSession,
		event_scope_key: String = "",
		common_depth: int = 0,
		scope_root_commands: Array = [],
		start_index: int = 0,
		loop_depth: int = 0) -> Dictionary:
	var effective_root: Array = scope_root_commands if not scope_root_commands.is_empty() else commands
	for cmd_idx in range(maxi(0, start_index), commands.size()):
		if _abort_requested:
			return _flow_none()
		var raw_cmd = commands[cmd_idx]
		if typeof(raw_cmd) != TYPE_DICTIONARY:
			continue
		var cmd: Dictionary = raw_cmd
		var t := str(cmd.get("type", ""))
		match t:
			MapEventCommand.TYPE_SHOW_TEXT:
				var face_source_type := str(cmd.get("face_source_type", MapEventCommand.TEXT_FACE_SOURCE_ACTOR)).strip_edges()
				if not face_source_type in [
					MapEventCommand.TEXT_FACE_SOURCE_ACTOR,
					MapEventCommand.TEXT_FACE_SOURCE_FACE_DB,
					MapEventCommand.TEXT_FACE_SOURCE_CHARACHIP,
				]:
					face_source_type = MapEventCommand.TEXT_FACE_SOURCE_ACTOR
				var face_actor_id := str(cmd.get("face_actor_id", "")).strip_edges()
				var face_graphic_id := str(cmd.get("face_graphic_id", "")).strip_edges()
				var face_charachip_path := str(cmd.get("face_charachip_path", "")).strip_edges()
				var sp := str(cmd.get("speaker", "")).strip_edges()
				if sp.is_empty():
					if face_source_type == MapEventCommand.TEXT_FACE_SOURCE_ACTOR and not face_actor_id.is_empty() and session != null and session.battler_db != null:
						var ab: BattlerData = session.battler_db.get_battler_by_id(face_actor_id)
						if ab != null and not ab.display_name.is_empty():
							sp = ab.display_name
					if sp.is_empty():
						sp = default_speaker
				var raw_body := str(cmd.get("text", ""))
				var body := session.expand_text_placeholders(raw_body, event_scope_key) if session != null else raw_body
				var text_opts := {
					"position": clampi(int(cmd.get("position", 0)), 0, 3),
					"window_style": clampi(int(cmd.get("window_style", 0)), 0, 3),
					"face_source_type": face_source_type,
					"face_actor_id": face_actor_id,
					"face_graphic_id": face_graphic_id,
					"face_charachip_path": face_charachip_path,
				}
				_waiting_message = true
				message_requested.emit(sp, body, text_opts)
				await _sig_message_done
				_reset_sync_flow_steps()

			MapEventCommand.TYPE_TRANSFER_PLAYER:
				transfer_requested.emit(cmd.duplicate(true))
				await _sig_transfer_done
				_reset_sync_flow_steps()

			MapEventCommand.TYPE_VEHICLE_BOARDING:
				if vehicle_boarding_requested.get_connections().is_empty():
					continue
				vehicle_boarding_requested.emit(str(cmd.get("vehicle_type", "ship")))
				await _sig_vehicle_boarding_done
				_reset_sync_flow_steps()

			MapEventCommand.TYPE_STAFF_ROLL:
				var srid := str(cmd.get("staff_roll_id", ""))
				var sr_db: StaffRollDatabase = session.staff_roll_db if (session != null and session.staff_roll_db != null) else DatabaseStorage.load_staff_roll_database()
				var sr_data: StaffRollData = sr_db.get_staff_roll_by_id(srid) if sr_db != null else null
				var sr_speed := maxf(8.0, float(cmd.get("speed", 52.0)))
				var sr_skip := clampi(int(cmd.get("skip_mode", StaffRollOverlay.SkipMode.FAST_FORWARD)), 0, 2)
				var sr_ff_rate := maxf(1.0, float(cmd.get("fast_forward_rate", 2.5)))
				var sr_bgm_id := str(cmd.get("bgm_id", "")).strip_edges()
				if sr_bgm_id == AudioManager.NONE_AUDIO_ID:
					AudioManager.stop_bgm()
				elif not sr_bgm_id.is_empty():
					AudioManager.play_bgm(sr_bgm_id, true, session.bgm_db if session != null else null)
				await _show_staff_roll_and_wait(sr_data, sr_speed, sr_skip, sr_ff_rate)
				_reset_sync_flow_steps()
				if _abort_requested:
					return _flow_none()
				# 終了後〜タイトル遷移前に挿入された後続イベントコマンドを実行
				var post_cmds: Array = cmd.get("post_commands", [])
				if not post_cmds.is_empty():
					var post_flow: Dictionary = await _execute_command_list(post_cmds, default_speaker, session, event_scope_key, common_depth, effective_root, 0, loop_depth)
					if _abort_requested:
						return _flow_none()
					if str(post_flow.get("action", _FLOW_NONE)) != _FLOW_NONE:
						return post_flow
				if _abort_requested:
					return _flow_none()
				if int(cmd.get("after_action", 0)) == 1:
					_abort_requested = true
					return_to_game_title_requested.emit()
					return _flow_none()

			MapEventCommand.TYPE_PLAY_BGM:
				AudioManager.play_bgm(str(cmd.get("audio_id", "")), true, session.bgm_db if session != null else null)

			MapEventCommand.TYPE_PLAY_MAP_BGM:
				play_map_bgm_requested.emit()

			MapEventCommand.TYPE_PLAY_BGS:
				AudioManager.play_bgs(str(cmd.get("audio_id", "")), false, session.bgs_db if session != null else null)

			MapEventCommand.TYPE_PLAY_ME:
				AudioManager.play_me(str(cmd.get("audio_id", "")), session.me_db if session != null else null)

			MapEventCommand.TYPE_PLAY_SE:
				AudioManager.play_se(str(cmd.get("audio_id", "")), session.se_db if session != null else null)

			MapEventCommand.TYPE_STOP_SE:
				AudioManager.stop_all_se()

			MapEventCommand.TYPE_FADEOUT_BGM:
				AudioManager.fadeout_bgm(maxf(0.0, float(cmd.get("duration_sec", 1.0))))

			MapEventCommand.TYPE_FADEOUT_BGS:
				AudioManager.fadeout_bgs(maxf(0.0, float(cmd.get("duration_sec", 1.0))))

			MapEventCommand.TYPE_SAVE_BGM:
				AudioManager.save_bgm()

			MapEventCommand.TYPE_REPLAY_BGM:
				AudioManager.replay_bgm(session.bgm_db if session != null else null)

			MapEventCommand.TYPE_WAIT:
				var wait_frames := maxi(0, int(cmd.get("frames", 60)))
				if wait_frames > 0 and is_inside_tree():
					await get_tree().create_timer(float(wait_frames) / 60.0).timeout
					_reset_sync_flow_steps()
					if _abort_requested:
						return _flow_none()

			MapEventCommand.TYPE_GAME_OVER:
				await _show_game_over_and_wait({
					"title_text": str(cmd.get("title_text", "GAMEOVER")),
				})
				_abort_requested = true
				return_to_game_title_requested.emit()
				return _flow_none()

			MapEventCommand.TYPE_SHOW_CHOICES:
				var raw_choices: Array = cmd.get("choices", [])
				if raw_choices.is_empty():
					continue
				var prompt_raw := str(cmd.get("prompt", ""))
				var prompt := session.expand_text_placeholders(prompt_raw, event_scope_key) if session != null else prompt_raw
				var cancel_type := int(cmd.get("cancel_type", -1))
				var picked_idx := await _show_choices_and_wait(prompt, raw_choices, cancel_type, session, event_scope_key)
				_reset_sync_flow_steps()
				if _abort_requested:
					return _flow_none()
				if picked_idx >= 0 and picked_idx < raw_choices.size():
					var ch_dict = raw_choices[picked_idx]
					if typeof(ch_dict) == TYPE_DICTIONARY:
						var sub_cmds: Array = ch_dict.get("commands", [])
						if not sub_cmds.is_empty():
							var ch_flow: Dictionary = await _execute_command_list(sub_cmds, default_speaker, session, event_scope_key, common_depth, effective_root, 0, loop_depth)
							if str(ch_flow.get("action", _FLOW_NONE)) != _FLOW_NONE:
								return ch_flow
				elif picked_idx == -2:
					var cancel_cmds: Array = cmd.get("cancel_commands", [])
					if not cancel_cmds.is_empty():
						var cancel_flow: Dictionary = await _execute_command_list(cancel_cmds, default_speaker, session, event_scope_key, common_depth, effective_root, 0, loop_depth)
						if str(cancel_flow.get("action", _FLOW_NONE)) != _FLOW_NONE:
							return cancel_flow

			MapEventCommand.TYPE_INPUT_NUMBER:
				var ni_var_key := str(cmd.get("var_key", "1")).strip_edges()
				var ni_digits := MapEventCommand.clamp_number_input_digits(int(cmd.get("digits", 4)))
				var ni_prompt_raw := str(cmd.get("prompt", ""))
				var ni_prompt := session.expand_text_placeholders(ni_prompt_raw, event_scope_key) if session != null else ni_prompt_raw
				if ni_prompt.strip_edges().is_empty():
					ni_prompt = "数値を入力してください（1〜%d桁）" % ni_digits
				var ni_allow_cancel := bool(cmd.get("allow_cancel", true))
				var ni_init := session.get_int_var(ni_var_key) if session != null else 0
				var ni_res: Dictionary = await _show_number_input_and_wait(ni_prompt, ni_digits, ni_init, ni_allow_cancel)
				_reset_sync_flow_steps()
				if _abort_requested:
					return _flow_none()
				if bool(ni_res.get("accepted", false)) and session != null and not ni_var_key.is_empty():
					session.set_int_var(ni_var_key, int(ni_res.get("value", 0)))
					state_command_applied.emit(t)

			MapEventCommand.TYPE_SELECT_ITEM:
				var si_var_key := str(cmd.get("var_key", "1")).strip_edges()
				var si_items := MapEventCommand.collect_selectable_items(session)
				if si_items.is_empty():
					if session != null and not si_var_key.is_empty():
						session.set_string_var(si_var_key, "")
						state_command_applied.emit(t)
					continue
				var si_prompt_raw := str(cmd.get("prompt", ""))
				var si_prompt := session.expand_text_placeholders(si_prompt_raw, event_scope_key) if session != null else si_prompt_raw
				if si_prompt.strip_edges().is_empty():
					si_prompt = "アイテムを選択してください"
				var si_cancel_mode := -2 if bool(cmd.get("allow_cancel", true)) else -1
				var picked_item_idx := await _show_choices_and_wait(si_prompt, si_items, si_cancel_mode, session, event_scope_key, false)
				_reset_sync_flow_steps()
				if _abort_requested:
					return _flow_none()
				if session != null and not si_var_key.is_empty():
					if picked_item_idx >= 0 and picked_item_idx < si_items.size():
						session.set_string_var(si_var_key, str(si_items[picked_item_idx].get("id", "")))
					else:
						session.set_string_var(si_var_key, "")
					state_command_applied.emit(t)

			MapEventCommand.TYPE_SCROLL_TEXT:
				var title_raw := str(cmd.get("title", ""))
				var body_raw := str(cmd.get("text", ""))
				var title_txt := session.expand_text_placeholders(title_raw, event_scope_key) if session != null else title_raw
				var body_txt := session.expand_text_placeholders(body_raw, event_scope_key) if session != null else body_raw
				var speed := maxf(12.0, float(cmd.get("speed", 48.0)))
				var allow_ff := bool(cmd.get("allow_fast_forward", true))
				await _show_scroll_text_and_wait(title_txt, body_txt, speed, allow_ff)
				_reset_sync_flow_steps()

			MapEventCommand.TYPE_BATTLE:
				var eids := PackedStringArray()
				var slot_indices := PackedInt32Array()
				var lv_override_fixed := PackedInt32Array()
				var lv_override_var_keys := PackedStringArray()
				var max_enemy_cnt := EnemyTroopData.MAX_TROOP_ENEMIES
				var esc_rate := 1.0
				var esc_lv_affected := false
				var victory_cond := BattleManager.TROOP_VICTORY_ALL_ENEMIES
				var victory_target_slots := PackedInt32Array()
				var turn_limit_res := BattleManager.TROOP_TURN_RESULT_VICTORY
				var turn_limit_turns := 0
				var troop_id := str(cmd.get("enemy_troop_id", "")).strip_edges()
				var use_map_encounter := (troop_id == MapEventCommand.BATTLE_TROOP_MAP_ENCOUNTER)
				if not use_map_encounter and not troop_id.is_empty() and session != null and session.enemy_troop_db != null:
					var troop: EnemyTroopData = session.enemy_troop_db.get_troop_by_id(troop_id)
					if troop != null:
						var spawned_slots: Array = troop.roll_initial_spawn_slots()
						for entry in spawned_slots:
							if entry is Dictionary:
								var se := str(entry.get("enemy_id", "")).strip_edges()
								if not se.is_empty():
									eids.push_back(se)
									slot_indices.push_back(int(entry.get("slot_index", -1)))
									lv_override_fixed.push_back(int(entry.get("override_level_fixed", 0)))
									lv_override_var_keys.push_back(str(entry.get("override_level_var_key", "")))
						max_enemy_cnt = troop.max_enemy_count
						esc_rate = troop.escape_success_rate
						esc_lv_affected = troop.escape_affected_by_enemy_level
						victory_cond = troop.victory_condition
						victory_target_slots = troop.victory_target_slot_indices
						turn_limit_res = troop.turn_limit_result
						turn_limit_turns = troop.turn_limit_turns
				if not use_map_encounter and eids.is_empty():
					var eids_raw: Array = cmd.get("enemy_ids", [])
					for eid in eids_raw:
						var s := str(eid).strip_edges()
						if not s.is_empty():
							eids.push_back(s)
				var can_escape := bool(cmd.get("can_escape", true))
				var continue_on_lose := bool(cmd.get("continue_on_lose", false))
				var battle_audio := _resolve_battle_audio_config(cmd, session)
				battle_audio["troop_id"] = troop_id
				battle_audio["enemy_slot_indices"] = slot_indices
				battle_audio["enemy_level_override_fixed"] = lv_override_fixed
				battle_audio["enemy_level_override_var_keys"] = lv_override_var_keys
				battle_audio["max_enemy_count"] = max_enemy_cnt
				battle_audio["escape_success_rate"] = esc_rate
				battle_audio["escape_affected_by_enemy_level"] = esc_lv_affected
				battle_audio["victory_condition"] = victory_cond
				battle_audio["victory_target_slot_indices"] = victory_target_slots
				battle_audio["turn_limit_result"] = turn_limit_res
				battle_audio["turn_limit_turns"] = turn_limit_turns
				battle_audio["preemptive_mode"] = str(cmd.get("preemptive_mode", "none"))
				battle_audio["battle_background_mode"] = str(cmd.get("battle_background_mode", "map"))
				battle_audio["battle_background_id"] = str(cmd.get("battle_background_id", ""))
				battle_audio["battle_transition_type"] = int(cmd.get("battle_transition_type", _ScreenTransitionHelper.TRANSITION_USE_SYSTEM_DEFAULT))
				battle_audio["battle_fade_color_use_custom"] = bool(cmd.get("battle_fade_color_use_custom", false))
				battle_audio["battle_fade_color_r"] = clampi(int(cmd.get("battle_fade_color_r", 0)), 0, 255)
				battle_audio["battle_fade_color_g"] = clampi(int(cmd.get("battle_fade_color_g", 0)), 0, 255)
				battle_audio["battle_fade_color_b"] = clampi(int(cmd.get("battle_fade_color_b", 0)), 0, 255)
				battle_audio["use_map_encounter"] = use_map_encounter
				battle_audio["exp_rate_multiplier"] = MapEventCommand.resolve_rate_multiplier(cmd, "exp_rate_mode", "exp_rate_percent", "exp_rate_var_key", session, 100.0)
				battle_audio["gold_rate_multiplier"] = MapEventCommand.resolve_rate_multiplier(cmd, "gold_rate_mode", "gold_rate_percent", "gold_rate_var_key", session, 100.0)
				battle_audio["drop_rate_multiplier"] = MapEventCommand.resolve_rate_multiplier(cmd, "drop_rate_mode", "drop_rate_percent", "drop_rate_var_key", session, 100.0)
				if battle_with_audio_requested.get_connections().is_empty():
					battle_requested.emit(eids, can_escape, continue_on_lose)
				else:
					battle_with_audio_requested.emit(eids, can_escape, continue_on_lose, battle_audio)
				var outcome: String = await _sig_battle_done
				_reset_sync_flow_steps()
				if _abort_requested:
					return _flow_none()
				if outcome == "win":
					var win_cmds: Array = cmd.get("win_commands", [])
					if not win_cmds.is_empty():
						var win_flow: Dictionary = await _execute_command_list(win_cmds, default_speaker, session, event_scope_key, common_depth, effective_root, 0, loop_depth)
						if str(win_flow.get("action", _FLOW_NONE)) != _FLOW_NONE:
							return win_flow
				elif outcome == "escape":
					var esc_cmds: Array = cmd.get("escape_commands", [])
					if not esc_cmds.is_empty():
						var esc_flow: Dictionary = await _execute_command_list(esc_cmds, default_speaker, session, event_scope_key, common_depth, effective_root, 0, loop_depth)
						if str(esc_flow.get("action", _FLOW_NONE)) != _FLOW_NONE:
							return esc_flow
				elif outcome == "abort":
					# ターン経過での中断：勝敗分岐に入らずイベントを続行
					pass
				else:
					# 戦闘敗北時（引き分け含む）: イベント続行 or ゲームオーバー
					if continue_on_lose:
						var lose_cmds: Array = cmd.get("lose_commands", [])
						if not lose_cmds.is_empty():
							var lose_flow: Dictionary = await _execute_command_list(lose_cmds, default_speaker, session, event_scope_key, common_depth, effective_root, 0, loop_depth)
							if str(lose_flow.get("action", _FLOW_NONE)) != _FLOW_NONE:
								return lose_flow
					else:
						await _show_game_over_and_wait()
						_abort_requested = true
						return_to_game_title_requested.emit()
						return _flow_none()

			MapEventCommand.TYPE_SHOP:
				var shop_cfg := cmd.duplicate(true)
				shop_cfg["buy_price_multiplier"] = MapEventCommand.resolve_rate_multiplier(cmd, "buy_price_rate_mode", "buy_price_rate_percent", "buy_price_rate_var_key", session, 100.0)
				shop_cfg["sell_price_multiplier"] = MapEventCommand.resolve_rate_multiplier(cmd, "sell_price_rate_mode", "sell_price_rate_percent", "sell_price_rate_var_key", session, 100.0)
				shop_requested.emit(shop_cfg)
				await _sig_shop_done
				_reset_sync_flow_steps()

			MapEventCommand.TYPE_BANK:
				bank_requested.emit(cmd.duplicate(true))
				await _sig_bank_done
				_reset_sync_flow_steps()

			MapEventCommand.TYPE_ITEM_STORAGE:
				item_storage_requested.emit(cmd.duplicate(true))
				await _sig_item_storage_done
				_reset_sync_flow_steps()

			MapEventCommand.TYPE_OPEN_MENU:
				menu_requested.emit()
				await _sig_menu_done
				_reset_sync_flow_steps()

			MapEventCommand.TYPE_OPEN_SAVE:
				save_requested.emit()
				await _sig_save_done
				_reset_sync_flow_steps()

			MapEventCommand.TYPE_AUTO_SAVE:
				# セーブ禁止状態でも必ずオートセーブを実行する
				auto_save_requested.emit()

			MapEventCommand.TYPE_OPERATE_SAVE_DATA:
				if session != null:
					var sd_target_kind := str(cmd.get("target_kind", "slot"))
					var sd_slot_idx := int(cmd.get("slot_idx", 1))
					var sd_op_kind := str(cmd.get("op_kind", "flag"))
					match sd_op_kind:
						"flag":
							session.operate_save_data_entry(sd_target_kind, sd_slot_idx, "flag", str(cmd.get("flag_key", "1")), bool(cmd.get("flag_value", true)))
						"int_var":
							session.operate_save_data_entry(sd_target_kind, sd_slot_idx, "int_var", str(cmd.get("int_var_key", "1")), int(cmd.get("int_value", 0)))
						"float_var":
							session.operate_save_data_entry(sd_target_kind, sd_slot_idx, "float_var", str(cmd.get("float_var_key", "1")), float(cmd.get("float_value", 0.0)))
						"string_var":
							session.operate_save_data_entry(sd_target_kind, sd_slot_idx, "string_var", str(cmd.get("string_var_key", "1")), str(cmd.get("string_value", "")))

			MapEventCommand.TYPE_ERASE_EVENT:
				if not event_scope_key.strip_edges().is_empty():
					erase_event_requested.emit(event_scope_key)
				_abort_requested = true
				return _flow_none()

			MapEventCommand.TYPE_CHANGE_TILESET:
				change_tileset_requested.emit(str(cmd.get("tileset_id", "")).strip_edges())

			MapEventCommand.TYPE_GET_LOCATION_INFO:
				get_location_info_requested.emit(cmd)

			MapEventCommand.TYPE_SET_EVENT_LOCATION:
				set_event_location_requested.emit(cmd, event_scope_key)

			MapEventCommand.TYPE_SET_MOVE_ROUTE:
				var mr_cfg := MapEventCommand.normalize_move_route_command(cmd)
				var mr_route: Array = mr_cfg.get("route", [])
				var mr_wait := bool(mr_cfg.get("wait_for_completion", false)) and (not bool(mr_cfg.get("repeat", false))) and (not mr_route.is_empty())
				var mr_wait_key := ""
				var mr_has_listener := not get_signal_connection_list(&"set_move_route_requested").is_empty()
				if mr_wait and mr_has_listener:
					mr_wait_key = _next_move_route_wait_key()
					mr_cfg["wait_key"] = mr_wait_key
					_pending_move_route_wait_keys[mr_wait_key] = true
					_completed_move_route_wait_keys.erase(mr_wait_key)
				else:
					mr_cfg["wait_key"] = ""
				set_move_route_requested.emit(mr_cfg, event_scope_key)
				if not mr_wait_key.is_empty():
					await _await_move_route(mr_wait_key)

			MapEventCommand.TYPE_GATHER_FOLLOWERS:
				gather_followers_requested.emit()

			MapEventCommand.TYPE_SCROLL_MAP:
				var wait_flag := bool(cmd.get("wait_for_completion", true))
				scroll_map_requested.emit(cmd.duplicate(true))
				if wait_flag:
					await _sig_scroll_map_done
					_reset_sync_flow_steps()

			MapEventCommand.TYPE_CHANGE_PANORAMA:
				var p_layer := clampi(int(cmd.get("layer_index", 1)), 1, MapBackdropHelper.LAYER_COUNT)
				var p_cfg := MapBackdropHelper.normalize_layer_entry(cmd, false)
				if _active_session != null:
					_active_session.set_panorama_override(p_layer, p_cfg)
				var p_payload := p_cfg.duplicate(true)
				p_payload["layer_index"] = p_layer
				change_panorama_requested.emit(p_payload)

			MapEventCommand.TYPE_CHANGE_FOG:
				var f_layer := clampi(int(cmd.get("layer_index", 1)), 1, MapBackdropHelper.LAYER_COUNT)
				var f_cfg := MapBackdropHelper.normalize_layer_entry(cmd, true)
				if _active_session != null:
					_active_session.set_fog_override(f_layer, f_cfg)
				var f_payload := f_cfg.duplicate(true)
				f_payload["layer_index"] = f_layer
				change_fog_requested.emit(f_payload)

			MapEventCommand.TYPE_SET_WEATHER:
				var w_type := clampi(int(cmd.get("weather_type", MapWeatherLayer.WEATHER_NONE)), MapWeatherLayer.WEATHER_NONE, MapWeatherLayer.WEATHER_SNOW)
				var w_pow := 0 if w_type == MapWeatherLayer.WEATHER_NONE else clampi(int(cmd.get("power", 5)), MapWeatherLayer.POWER_MIN, MapWeatherLayer.POWER_MAX)
				var w_dur := maxi(0, int(cmd.get("duration_frames", 60)))
				var w_wait := bool(cmd.get("wait_for_completion", false))
				if _active_session != null:
					if w_dur <= 0:
						_active_session.set_weather_state({
							"weather_type": w_type,
							"target_type": w_type,
							"target_power": w_pow,
							"current_strength": 0.0 if w_type == MapWeatherLayer.WEATHER_NONE else float(w_pow),
							"remaining_frames": 0,
						})
					else:
						var prev_ws := _active_session.get_weather_state()
						_active_session.set_weather_state({
							"weather_type": int(prev_ws.get("weather_type", w_type)),
							"target_type": w_type,
							"target_power": w_pow,
							"current_strength": float(prev_ws.get("current_strength", 0.0)),
							"remaining_frames": w_dur,
						})
				set_weather_requested.emit({
					"weather_type": w_type,
					"power": w_pow,
					"duration_frames": w_dur,
					"wait_for_completion": w_wait,
				})
				if w_wait and w_dur > 0:
					await _sig_weather_done
					_reset_sync_flow_steps()

			MapEventCommand.TYPE_FADEOUT_SCREEN:
				var fo_dur := maxi(0, int(cmd.get("duration_frames", 30)))
				var fo_wait := bool(cmd.get("wait_for_completion", true))
				var fo_tr := _ScreenTransitionHelper.clamp_transition_type(int(cmd.get("transition_type", _ScreenTransitionHelper.TransitionType.SIMPLE_SWITCH)))
				fadeout_screen_requested.emit(cmd.duplicate(true))
				if fo_wait and fo_dur > 0 and fo_tr != _ScreenTransitionHelper.TransitionType.INSTANT_SWITCH:
					await _await_screen_effect("fade")

			MapEventCommand.TYPE_FADEIN_SCREEN:
				var fi_dur := maxi(0, int(cmd.get("duration_frames", 30)))
				var fi_wait := bool(cmd.get("wait_for_completion", true))
				var fi_tr := _ScreenTransitionHelper.clamp_transition_type(int(cmd.get("transition_type", _ScreenTransitionHelper.TransitionType.SIMPLE_SWITCH)))
				fadein_screen_requested.emit(cmd.duplicate(true))
				if fi_wait and fi_dur > 0 and fi_tr != _ScreenTransitionHelper.TransitionType.INSTANT_SWITCH:
					await _await_screen_effect("fade")

			MapEventCommand.TYPE_TINT_SCREEN:
				var ts_dur := maxi(0, int(cmd.get("duration_frames", 60)))
				var ts_wait := bool(cmd.get("wait_for_completion", true))
				tint_screen_requested.emit(cmd.duplicate(true))
				if ts_wait and ts_dur > 0:
					await _await_screen_effect("tint")

			MapEventCommand.TYPE_FLASH_SCREEN:
				var fl_dur := maxi(0, int(cmd.get("duration_frames", 30)))
				var fl_wait := bool(cmd.get("wait_for_completion", true))
				flash_screen_requested.emit(cmd.duplicate(true))
				if fl_wait and fl_dur > 0:
					await _await_screen_effect("flash")

			MapEventCommand.TYPE_SHAKE_SCREEN:
				var sh_dur := maxi(0, int(cmd.get("duration_frames", 60)))
				var sh_wait := bool(cmd.get("wait_for_completion", true))
				shake_screen_requested.emit(cmd.duplicate(true))
				if sh_wait and sh_dur > 0:
					await _await_screen_effect("shake")

			MapEventCommand.TYPE_SHOW_PICTURE:
				var sp_id := PictureManager.clamp_picture_id(int(cmd.get("picture_id", 1)))
				var sp_xy := _resolve_picture_xy(cmd)
				var sp_dur := maxi(0, int(cmd.get("duration_frames", 0)))
				var sp_wait := bool(cmd.get("wait_for_completion", false))
				var sp_payload := cmd.duplicate(true)
				sp_payload["picture_id"] = sp_id
				sp_payload["x"] = sp_xy.x
				sp_payload["y"] = sp_xy.y
				var sp_wait_key := ""
				var sp_has_listener := not get_signal_connection_list(&"show_picture_requested").is_empty()
				if sp_wait and sp_dur > 0 and sp_has_listener:
					sp_wait_key = _next_picture_wait_key("show", sp_id)
					sp_payload["wait_key"] = sp_wait_key
					_pending_picture_wait_keys[sp_wait_key] = true
					_completed_picture_wait_keys.erase(sp_wait_key)
				show_picture_requested.emit(sp_payload)
				if not sp_wait_key.is_empty():
					await _await_picture_effect(sp_wait_key)

			MapEventCommand.TYPE_MOVE_PICTURE:
				var mp_id := PictureManager.clamp_picture_id(int(cmd.get("picture_id", 1)))
				var mp_xy := _resolve_picture_xy(cmd)
				var mp_dur := maxi(0, int(cmd.get("duration_frames", 60)))
				var mp_wait := bool(cmd.get("wait_for_completion", true))
				var mp_payload := cmd.duplicate(true)
				mp_payload["picture_id"] = mp_id
				mp_payload["x"] = mp_xy.x
				mp_payload["y"] = mp_xy.y
				var mp_wait_key := ""
				var mp_has_listener := not get_signal_connection_list(&"move_picture_requested").is_empty()
				if mp_wait and mp_dur > 0 and mp_has_listener:
					mp_wait_key = _next_picture_wait_key("move", mp_id)
					mp_payload["wait_key"] = mp_wait_key
					_pending_picture_wait_keys[mp_wait_key] = true
					_completed_picture_wait_keys.erase(mp_wait_key)
				move_picture_requested.emit(mp_payload)
				if not mp_wait_key.is_empty():
					await _await_picture_effect(mp_wait_key)

			MapEventCommand.TYPE_ROTATE_PICTURE:
				var rp_payload := cmd.duplicate(true)
				rp_payload["picture_id"] = PictureManager.clamp_picture_id(int(cmd.get("picture_id", 1)))
				rotate_picture_requested.emit(rp_payload)

			MapEventCommand.TYPE_TINT_PICTURE:
				var tp_id := PictureManager.clamp_picture_id(int(cmd.get("picture_id", 1)))
				var tp_dur := maxi(0, int(cmd.get("duration_frames", 60)))
				var tp_wait := bool(cmd.get("wait_for_completion", true))
				var tp_payload := cmd.duplicate(true)
				tp_payload["picture_id"] = tp_id
				var tp_wait_key := ""
				var tp_has_listener := not get_signal_connection_list(&"tint_picture_requested").is_empty()
				if tp_wait and tp_dur > 0 and tp_has_listener:
					tp_wait_key = _next_picture_wait_key("tint", tp_id)
					tp_payload["wait_key"] = tp_wait_key
					_pending_picture_wait_keys[tp_wait_key] = true
					_completed_picture_wait_keys.erase(tp_wait_key)
				tint_picture_requested.emit(tp_payload)
				if not tp_wait_key.is_empty():
					await _await_picture_effect(tp_wait_key)

			MapEventCommand.TYPE_ERASE_PICTURE:
				var ep_payload := {
					"picture_id": PictureManager.clamp_picture_id(int(cmd.get("picture_id", 1))),
				}
				erase_picture_requested.emit(ep_payload)

			MapEventCommand.TYPE_ENABLE_PICTURE_MASK:
				enable_picture_mask_requested.emit({
					"picture_id": PictureManager.clamp_picture_id(int(cmd.get("picture_id", 1))),
					"mask_layer": PictureManager.clamp_mask_layer(int(cmd.get("mask_layer", 1))),
				})

			MapEventCommand.TYPE_SHOW_MASK:
				show_mask_requested.emit({
					"mask_layer": PictureManager.clamp_mask_layer(int(cmd.get("mask_layer", 1))),
					"image_path": str(cmd.get("image_path", "")).strip_edges(),
					"blend_mode": PictureManager.clamp_mask_blend_mode(int(cmd.get("blend_mode", PictureManager.MASK_BLEND_ADD_VISIBLE))),
				})

			MapEventCommand.TYPE_CLEAR_MASK:
				clear_mask_requested.emit({
					"mask_layer": PictureManager.clamp_mask_layer(int(cmd.get("mask_layer", 1))),
				})

			MapEventCommand.TYPE_QUICK_NOTICE:
				var q_top := MapEventCommand.resolve_text_or_string_var(
					str(cmd.get("top_text", "")),
					str(cmd.get("top_mode", "direct")),
					str(cmd.get("top_var_key", "1")),
					session
				)
				var q_main := MapEventCommand.resolve_text_or_string_var(
					str(cmd.get("main_text", "")),
					str(cmd.get("main_mode", "direct")),
					str(cmd.get("main_var_key", "1")),
					session
				)
				quick_notice_requested.emit(q_top, q_main)

			MapEventCommand.TYPE_RECOLLECTION_EFFECT:
				var rc_dur := maxi(0, int(cmd.get("duration_frames", 30)))
				var rc_wait := bool(cmd.get("wait_for_completion", true))
				var rc_has_listener := not get_signal_connection_list(&"recollection_effect_requested").is_empty()
				var rc_action := "hide" if str(cmd.get("action", "show")) == "hide" else "show"
				if _active_session != null:
					_active_session.set_recollection_effect_enabled(rc_action == "show")
				recollection_effect_requested.emit({
					"action": rc_action,
					"duration_frames": rc_dur,
					"wait_for_completion": rc_wait,
				})
				if rc_wait and rc_dur > 0 and rc_has_listener:
					await _await_screen_effect("recollection")

			MapEventCommand.TYPE_LETTERBOX_EFFECT:
				var lb_dur := maxi(0, int(cmd.get("duration_frames", 30)))
				var lb_wait := bool(cmd.get("wait_for_completion", true))
				var lb_has_listener := not get_signal_connection_list(&"letterbox_effect_requested").is_empty()
				var lb_action := "hide" if str(cmd.get("action", "show")) == "hide" else "show"
				if _active_session != null:
					_active_session.set_letterbox_effect_enabled(lb_action == "show")
				letterbox_effect_requested.emit({
					"action": lb_action,
					"duration_frames": lb_dur,
					"wait_for_completion": lb_wait,
				})
				if lb_wait and lb_dur > 0 and lb_has_listener:
					await _await_screen_effect("letterbox")

			MapEventCommand.TYPE_MAP_LIGHT:
				if _active_session != null:
					var ml_mode := str(cmd.get("mode", "base")).strip_edges()
					if ml_mode == "init":
						_active_session.reset_map_light_state()
					elif ml_mode == "add":
						var ml_target := str(cmd.get("target_type", "player")).strip_edges()
						var ml_eid := ""
						if ml_target == "this_event":
							ml_target = "event_id"
							var parts := event_scope_key.split("::")
							if parts.size() >= 2:
								ml_eid = parts[parts.size() - 1]
						elif ml_target == "event_id":
							ml_eid = str(cmd.get("event_id", "")).strip_edges()
						else:
							ml_target = "player"
						var ml_radius := MapEventCommand.clamp_light_radius(int(cmd.get("radius_tiles", 4)))
						if ml_target == "player" or not ml_eid.is_empty():
							_active_session.add_map_light(ml_target, ml_eid, ml_radius)
					else:
						_active_session.set_map_light_base_mode(str(cmd.get("base_mode", "dark")))
				map_light_changed.emit()

			MapEventCommand.TYPE_SHOW_ANIMATION:
				await _run_show_animation_command(cmd, false, event_scope_key)

			MapEventCommand.TYPE_BATTLE_SHOW_ANIMATION:
				await _run_show_animation_command(cmd, true, event_scope_key)

			MapEventCommand.TYPE_COMMENT:
				# 実行時は何もしない（エディタ用メモ）
				pass

			MapEventCommand.TYPE_EXECUTE_TELEPORT:
				teleport_requested.emit()
				await _sig_teleport_done
				_reset_sync_flow_steps()

			MapEventCommand.TYPE_EXECUTE_PARTY_FORMATION:
				party_formation_requested.emit()
				await _sig_party_formation_done
				_reset_sync_flow_steps()

			MapEventCommand.TYPE_OPEN_JOB_SCREEN:
				job_screen_requested.emit(str(cmd.get("actor_id", "")).strip_edges())
				await _sig_job_screen_done
				_reset_sync_flow_steps()

			MapEventCommand.TYPE_EXECUTE_ENEMY_ENCYCLOPEDIA:
				enemy_encyclopedia_requested.emit()
				await _sig_encyclopedia_done
				_reset_sync_flow_steps()

			MapEventCommand.TYPE_EXECUTE_ITEM_ENCYCLOPEDIA:
				item_encyclopedia_requested.emit()
				await _sig_encyclopedia_done
				_reset_sync_flow_steps()

			MapEventCommand.TYPE_NAME_INPUT:
				var ni_cfg := {
					"actor_id": str(cmd.get("actor_id", "")).strip_edges(),
					"max_length": clampi(int(cmd.get("max_length", 8)), NameInputOverlay.MIN_NAME_LENGTH, NameInputOverlay.MAX_NAME_LENGTH),
					"use_initial_name": bool(cmd.get("use_initial_name", true)),
					"allow_cancel": bool(cmd.get("allow_cancel", true)),
				}
				name_input_requested.emit(ni_cfg)
				await _sig_name_input_done
				_reset_sync_flow_steps()

			MapEventCommand.TYPE_FORGED_RECYCLE:
				forged_equipment_ui_requested.emit("recycle")
				await _sig_forged_ui_done
				_reset_sync_flow_steps()

			MapEventCommand.TYPE_FORGED_REFORGE:
				forged_equipment_ui_requested.emit("reforge")
				await _sig_forged_ui_done
				_reset_sync_flow_steps()

			MapEventCommand.TYPE_FORGED_SALVAGE:
				forged_equipment_ui_requested.emit("salvage")
				await _sig_forged_ui_done
				_reset_sync_flow_steps()

			MapEventCommand.TYPE_NG_PLUS_RESET:
				# マップ移動・開始イベント起動はシーン側が制御するため、このコマンド発行で現イベントは終了する
				_abort_requested = true
				new_game_plus_reset_requested.emit()
				return _flow_none()

			MapEventCommand.TYPE_SELECT_DIFFICULTY:
				if session != null:
					var selectable := session.get_selectable_difficulties()
					if not selectable.is_empty():
						var prompt_raw := str(cmd.get("prompt", "戦闘難易度を選択してください"))
						var prompt_txt := session.expand_text_placeholders(prompt_raw, event_scope_key)
						var diff_choices: Array = []
						for d: BattleDifficultyData in selectable:
							var mark := "★ " if d.difficulty_id == session.current_difficulty_id else ""
							var desc := d.description.strip_edges()
							var lbl := "%s%s" % [mark, d.display_name]
							if not desc.is_empty():
								lbl += "  - %s" % desc
							diff_choices.append({ "label": lbl })
						var allow_cancel := bool(cmd.get("allow_cancel", true))
						var cancel_mode := -2 if allow_cancel else -1
						var picked_diff := await _show_choices_and_wait(prompt_txt, diff_choices, cancel_mode, session, event_scope_key)
						_reset_sync_flow_steps()
						if picked_diff >= 0 and picked_diff < selectable.size():
							session.set_current_difficulty_id(selectable[picked_diff].difficulty_id)

			MapEventCommand.TYPE_RETURN_TO_TITLE:
				_abort_requested = true
				return_to_game_title_requested.emit()
				return _flow_none()

			MapEventCommand.TYPE_CALL_COMMON_EVENT:
				var ce_id := str(cmd.get("common_event_id", "")).strip_edges()
				if ce_id.is_empty():
					continue
				if common_depth >= MAX_COMMON_EVENT_DEPTH:
					push_warning("MapEventRunner: コモンイベントの呼び出しネスト上限 (%d) を超えたため '%s' をスキップしました。" % [MAX_COMMON_EVENT_DEPTH, ce_id])
					continue
				var ce_db: CommonEventDatabase = session.common_event_db if (session != null and session.common_event_db != null) else DatabaseStorage.load_common_event_database()
				if ce_db == null:
					continue
				var ce_data: CommonEventData = ce_db.get_event_by_id(ce_id)
				if ce_data == null or ce_data.commands.is_empty():
					continue
				# 呼び出し元の event_scope_key を引き継ぎ、コモンイベント自身のスコープで実行する
				await _execute_event_scope(ce_data.commands, default_speaker, session, event_scope_key, common_depth + 1)

			MapEventCommand.TYPE_CONDITIONAL_BRANCH:
				# マップイベント以外（event_scope_key 空）ではセルフフラグ・セルフ通常変数の参照自体を無視してスキップする
				if not MapEventCommand.is_self_var_context_valid(event_scope_key) and MapEventCommand.is_self_scoped_condition(cmd):
					continue
				var matched := MapEventCommand.evaluate_condition(cmd, session, event_scope_key, _build_state_runtime_context())
				var branch_cmds: Array = cmd.get("then_commands", []) if matched else cmd.get("else_commands", [])
				if not branch_cmds.is_empty():
					var branch_flow: Dictionary = await _execute_command_list(branch_cmds, default_speaker, session, event_scope_key, common_depth, effective_root, 0, loop_depth)
					if str(branch_flow.get("action", _FLOW_NONE)) != _FLOW_NONE:
						return branch_flow

			MapEventCommand.TYPE_LOOP:
				var loop_cmds: Array = cmd.get("commands", []) if typeof(cmd.get("commands", [])) == TYPE_ARRAY else []
				if loop_cmds.is_empty():
					push_warning("MapEventRunner: 空のループコマンドを検出したためスキップしました。")
					continue
				while not _abort_requested:
					var loop_flow: Dictionary = await _execute_command_list(loop_cmds, default_speaker, session, event_scope_key, common_depth, effective_root, 0, loop_depth + 1)
					if _abort_requested:
						return _flow_none()
					var loop_act := str(loop_flow.get("action", _FLOW_NONE))
					if loop_act == _FLOW_BREAK_LOOP:
						break
					if loop_act != _FLOW_NONE:
						return loop_flow
					if not _consume_sync_flow_step("ループ"):
						return { "action": _FLOW_EXIT_EVENT }

			MapEventCommand.TYPE_BREAK_LOOP:
				if loop_depth > 0:
					return { "action": _FLOW_BREAK_LOOP }
				continue

			MapEventCommand.TYPE_EXIT_EVENT:
				return { "action": _FLOW_EXIT_EVENT }

			MapEventCommand.TYPE_LABEL:
				# 実行時は何もしない（ラベルジャンプ用の目印）
				pass

			MapEventCommand.TYPE_JUMP_TO_LABEL:
				var target_label := str(cmd.get("label_name", "")).strip_edges()
				if target_label.is_empty():
					continue
				var target_path := MapEventCommand.find_label_path(effective_root, target_label)
				if target_path.is_empty():
					continue
				return {
					"action": _FLOW_JUMP_LABEL,
					"path": target_path,
				}

			_:
				if MapEventCommand.is_battle_command_type(t):
					var b_res := MapEventCommand.apply_battle_command(cmd, session, _battle_ally_states, _battle_enemy_states, _battle_manager_ref)
					var abort_res := str(b_res.get("abort_result", ""))
					if not abort_res.is_empty():
						_abort_requested = true
						battle_abort_requested.emit(abort_res)
						return _flow_none()
				elif MapEventCommand.is_state_command_type(t):
					MapEventCommand.apply_state_command(cmd, session, event_scope_key, _build_state_runtime_context())
					state_command_applied.emit(t)
	return _flow_none()


# ============================================================================
# UI 構築（選択肢 / スクロール文章 / ゲームオーバー）
# ============================================================================

func _build_overlays() -> void:
	# 1. 選択肢オーバーレイ
	_choice_backdrop = ColorRect.new()
	_choice_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_choice_backdrop.color = Color(0.02, 0.04, 0.08, 0.55)
	_choice_backdrop.visible = false
	_choice_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_choice_backdrop)

	var choice_center := CenterContainer.new()
	choice_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_choice_backdrop.add_child(choice_center)

	_choice_panel = PanelContainer.new()
	_choice_panel.custom_minimum_size = Vector2(460, 0)
	WindowSkinHelper.apply_window_style(_choice_panel, 8.0, 8.0, 8.0, 8.0)
	choice_center.add_child(_choice_panel)

	var cpad := MarginContainer.new()
	cpad.add_theme_constant_override("margin_left", 18)
	cpad.add_theme_constant_override("margin_top", 16)
	cpad.add_theme_constant_override("margin_right", 18)
	cpad.add_theme_constant_override("margin_bottom", 16)
	_choice_panel.add_child(cpad)

	var cvb := VBoxContainer.new()
	cvb.add_theme_constant_override("separation", 10)
	cpad.add_child(cvb)

	_choice_prompt_label = Label.new()
	_choice_prompt_label.add_theme_font_size_override("font_size", 17)
	_choice_prompt_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.68))
	_choice_prompt_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cvb.add_child(_choice_prompt_label)

	_choice_scroll = ScrollContainer.new()
	_choice_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_choice_scroll.follow_focus = true
	_choice_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cvb.add_child(_choice_scroll)

	_choice_buttons_box = VBoxContainer.new()
	_choice_buttons_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_choice_buttons_box.add_theme_constant_override("separation", 8)
	_choice_scroll.add_child(_choice_buttons_box)

	# 1.5. 数値入力オーバーレイ（1〜12桁）
	_number_backdrop = ColorRect.new()
	_number_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_number_backdrop.color = Color(0.02, 0.04, 0.08, 0.55)
	_number_backdrop.visible = false
	_number_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_number_backdrop)

	var num_center := CenterContainer.new()
	num_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_number_backdrop.add_child(num_center)

	_number_panel = PanelContainer.new()
	_number_panel.custom_minimum_size = Vector2(360, 0)
	WindowSkinHelper.apply_window_style(_number_panel, 8.0, 8.0, 8.0, 8.0)
	num_center.add_child(_number_panel)

	var npad := MarginContainer.new()
	npad.add_theme_constant_override("margin_left", 18)
	npad.add_theme_constant_override("margin_top", 16)
	npad.add_theme_constant_override("margin_right", 18)
	npad.add_theme_constant_override("margin_bottom", 16)
	_number_panel.add_child(npad)

	var nvb := VBoxContainer.new()
	nvb.add_theme_constant_override("separation", 10)
	npad.add_child(nvb)

	_number_prompt_label = Label.new()
	_number_prompt_label.add_theme_font_size_override("font_size", 16)
	_number_prompt_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.68))
	_number_prompt_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nvb.add_child(_number_prompt_label)

	var val_panel := PanelContainer.new()
	WindowSkinHelper.apply_window_style(val_panel, 4.0, 4.0, 4.0, 4.0)
	nvb.add_child(val_panel)

	_number_value_label = Label.new()
	_number_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_number_value_label.add_theme_font_size_override("font_size", 28)
	_number_value_label.custom_minimum_size = Vector2(0, 44)
	_number_value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	val_panel.add_child(_number_value_label)

	var keypad := GridContainer.new()
	keypad.columns = 3
	keypad.add_theme_constant_override("h_separation", 8)
	keypad.add_theme_constant_override("v_separation", 8)
	nvb.add_child(keypad)

	_number_keypad_btns.clear()
	var key_labels: Array[String] = ["7", "8", "9", "4", "5", "6", "1", "2", "3", "C", "0", "⌫"]
	for i in range(key_labels.size()):
		var kl: String = key_labels[i]
		var kb := Button.new()
		kb.text = kl
		kb.custom_minimum_size = Vector2(96, 40)
		kb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		kb.focus_mode = Control.FOCUS_ALL
		kb.set_meta(&"system_se_kind", "none")
		kb.set_meta(&"system_cursor_se", false)
		WindowSkinHelper.apply_runtime_button_style(kb, false, false, 6.0, 4.0, 6.0, 4.0)
		var btn_idx := i
		kb.focus_entered.connect(func() -> void:
			_on_number_input_button_focus_entered(btn_idx)
		)
		kb.pressed.connect(func() -> void:
			_on_number_keypad_pressed(kl)
		)
		keypad.add_child(kb)
		_number_keypad_btns.append(kb)

	var num_actions := HBoxContainer.new()
	num_actions.add_theme_constant_override("separation", 8)
	nvb.add_child(num_actions)

	_number_cancel_btn = Button.new()
	_number_cancel_btn.text = "キャンセル"
	_number_cancel_btn.custom_minimum_size = Vector2(0, 40)
	_number_cancel_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_number_cancel_btn.focus_mode = Control.FOCUS_ALL
	_number_cancel_btn.set_meta(&"system_se_kind", "none")
	_number_cancel_btn.set_meta(&"system_cursor_se", false)
	WindowSkinHelper.apply_runtime_button_style(_number_cancel_btn, false, false, 6.0, 4.0, 6.0, 4.0)
	_number_cancel_btn.focus_entered.connect(func() -> void:
		_on_number_input_button_focus_entered(12)
	)
	_number_cancel_btn.pressed.connect(func() -> void:
		_finish_number_input(false)
	)
	num_actions.add_child(_number_cancel_btn)

	_number_ok_btn = Button.new()
	_number_ok_btn.text = "決定"
	_number_ok_btn.custom_minimum_size = Vector2(0, 40)
	_number_ok_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_number_ok_btn.focus_mode = Control.FOCUS_ALL
	_number_ok_btn.set_meta(&"system_se_kind", "none")
	_number_ok_btn.set_meta(&"system_cursor_se", false)
	WindowSkinHelper.apply_runtime_button_style(_number_ok_btn, false, false, 6.0, 4.0, 6.0, 4.0)
	_number_ok_btn.focus_entered.connect(func() -> void:
		_on_number_input_button_focus_entered(13)
	)
	_number_ok_btn.pressed.connect(func() -> void:
		_finish_number_input(true)
	)
	num_actions.add_child(_number_ok_btn)

	# 2. 文章のスクロール表示オーバーレイ
	_scroll_overlay = Control.new()
	_scroll_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scroll_overlay.visible = false
	_scroll_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_scroll_overlay.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
			_scroll_pointer_ff = ev.pressed
	)
	add_child(_scroll_overlay)

	var scroll_bg := ColorRect.new()
	scroll_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll_bg.color = Color(0.02, 0.03, 0.07, 0.92)
	scroll_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll_overlay.add_child(scroll_bg)

	_scroll_clip = Control.new()
	_scroll_clip.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scroll_clip.offset_left = 120.0
	_scroll_clip.offset_top = 48.0
	_scroll_clip.offset_right = -120.0
	_scroll_clip.offset_bottom = -72.0
	_scroll_clip.clip_contents = true
	_scroll_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll_overlay.add_child(_scroll_clip)

	var scroll_content := VBoxContainer.new()
	scroll_content.name = "ScrollContent"
	scroll_content.anchor_left = 0.0
	scroll_content.anchor_right = 1.0
	scroll_content.offset_left = 0.0
	scroll_content.offset_right = 0.0
	scroll_content.add_theme_constant_override("separation", 16)
	scroll_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll_clip.add_child(scroll_content)

	_scroll_title_label = Label.new()
	_scroll_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_scroll_title_label.add_theme_font_size_override("font_size", 26)
	_scroll_title_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.65))
	_scroll_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scroll_content.add_child(_scroll_title_label)

	_scroll_text_label = Label.new()
	_scroll_text_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_scroll_text_label.add_theme_font_size_override("font_size", 20)
	_scroll_text_label.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0))
	_scroll_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scroll_content.add_child(_scroll_text_label)

	var scroll_bar := HBoxContainer.new()
	scroll_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	scroll_bar.offset_left = 24.0
	scroll_bar.offset_top = -54.0
	scroll_bar.offset_right = -24.0
	scroll_bar.offset_bottom = -14.0
	scroll_bar.add_theme_constant_override("separation", 12)
	_scroll_overlay.add_child(scroll_bar)

	_scroll_hint_label = Label.new()
	_scroll_hint_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll_hint_label.text = "決定キー / クリック長押しで早送り | Esc でスキップ"
	_scroll_hint_label.modulate = Color(0.72, 0.82, 0.94)
	scroll_bar.add_child(_scroll_hint_label)

	var skip_btn := Button.new()
	skip_btn.text = "スキップ (Esc)"
	skip_btn.custom_minimum_size = Vector2(140, 36)
	skip_btn.pressed.connect(_finish_scroll_text)
	scroll_bar.add_child(skip_btn)

	# 3. スタッフロールオーバーレイ
	_staff_roll_overlay = StaffRollOverlay.new()
	_staff_roll_overlay.staff_roll_finished.connect(func() -> void:
		if _waiting_staff_roll:
			_waiting_staff_roll = false
			_sig_staff_roll_done.emit()
	)
	add_child(_staff_roll_overlay)
	_staff_roll_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# 4. 共通ゲームオーバー画面オーバーレイ（拡張可能設計）
	_gameover_overlay = GameOverOverlay.new()
	_gameover_overlay.finished.connect(func(_action: String) -> void:
		if _waiting_gameover:
			_waiting_gameover = false
			_sig_gameover_done.emit()
	)
	add_child(_gameover_overlay)
	_gameover_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _show_choices_and_wait(prompt: String, choices: Array, cancel_type: int, session: MapRuntimeSession, event_scope_key: String = "", expand_placeholders: bool = true) -> int:
	_waiting_choice = true
	_choice_cancel_type = cancel_type
	_choice_count = choices.size()

	_choice_prompt_label.text = prompt
	_choice_prompt_label.visible = not prompt.strip_edges().is_empty()

	if _choice_scroll != null:
		# 項目数が多い場合（アイテム選択など）でも画面外に溢れないようスクロール高さを制限
		var target_h := mini(choices.size(), 8) * 50
		_choice_scroll.custom_minimum_size = Vector2(0, mini(target_h, 400))
		_choice_scroll.scroll_vertical = 0

	for child in _choice_buttons_box.get_children():
		child.queue_free()

	var first_btn: Button = null
	_choice_focused_index = -1
	_choice_last_input_was_pointer = false
	_choice_suppress_cursor_se = true
	var choice_btns: Array[Button] = []
	for i in range(choices.size()):
		var ch = choices[i]
		var lbl := str(ch.get("label", "選択肢%d" % (i + 1))) if typeof(ch) == TYPE_DICTIONARY else str(ch)
		if expand_placeholders and session != null:
			lbl = session.expand_text_placeholders(lbl, event_scope_key)
		var btn := Button.new()
		btn.text = "%d. %s" % [i + 1, lbl]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(0, 42)
		btn.focus_mode = Control.FOCUS_ALL
		btn.set_meta(&"system_se_kind", "none")
		btn.set_meta(&"system_cursor_se", false)
		WindowSkinHelper.apply_runtime_button_style(btn, false, false, 10.0, 6.0, 10.0, 6.0)
		var idx := i
		btn.focus_entered.connect(func() -> void:
			_on_choice_button_focus_entered(idx)
		)
		btn.pressed.connect(func() -> void:
			_finish_choice(idx, "ok")
		)
		_choice_buttons_box.add_child(btn)
		choice_btns.append(btn)
		if first_btn == null:
			first_btn = btn

	# 上下キーで選択肢内を確実に移動できるように隣り合わせを設定（端はループせず停止）
	for i in range(choice_btns.size()):
		var b := choice_btns[i]
		b.focus_neighbor_top = b.get_path_to(choice_btns[i - 1]) if i > 0 else b.get_path_to(b)
		b.focus_neighbor_bottom = b.get_path_to(choice_btns[i + 1]) if i + 1 < choice_btns.size() else b.get_path_to(b)
		b.focus_neighbor_left = b.get_path_to(b)
		b.focus_neighbor_right = b.get_path_to(b)

	_choice_backdrop.visible = true
	if first_btn != null:
		first_btn.grab_focus()
		_choice_focused_index = 0
	_choice_suppress_cursor_se = false

	var picked: int = await _sig_choice_picked
	return picked


func _on_choice_button_focus_entered(idx: int) -> void:
	if not _waiting_choice:
		return
	var prev_idx := _choice_focused_index
	_choice_focused_index = idx
	if _choice_suppress_cursor_se or _choice_last_input_was_pointer:
		return
	if prev_idx >= 0 and prev_idx != idx:
		_play_choice_system_se(AudioManager.SYSTEM_SE_KIND_CURSOR)


func _play_choice_system_se(kind: String) -> void:
	var sys_db: GameSystemDatabase = _active_session.system_db if (_active_session != null and _active_session.system_db != null) else null
	var se_db: AudioDatabase = _active_session.se_db if (_active_session != null and _active_session.se_db != null) else null
	match kind:
		AudioManager.SYSTEM_SE_KIND_CURSOR:
			AudioManager.play_system_cursor(sys_db, se_db)
		AudioManager.SYSTEM_SE_KIND_OK:
			AudioManager.play_system_ok(sys_db, se_db)
		AudioManager.SYSTEM_SE_KIND_CANCEL:
			AudioManager.play_system_cancel(sys_db, se_db)


func _finish_choice(idx: int, se_kind: String = "ok") -> void:
	if not _waiting_choice:
		return
	_waiting_choice = false
	_choice_focused_index = -1
	_choice_suppress_cursor_se = false
	if not se_kind.is_empty():
		_play_choice_system_se(se_kind)
	_choice_backdrop.visible = false
	_sig_choice_picked.emit(idx)


func _show_number_input_and_wait(prompt: String, digits: int, initial_value: int, allow_cancel: bool) -> Dictionary:
	_waiting_number_input = true
	_number_input_digits = MapEventCommand.clamp_number_input_digits(digits)
	_number_input_allow_cancel = allow_cancel
	var clamped_init := MapEventCommand.clamp_number_input_value(initial_value, _number_input_digits)
	_number_input_value_str = str(clamped_init)

	_number_prompt_label.text = prompt
	_number_prompt_label.visible = not prompt.strip_edges().is_empty()
	_number_cancel_btn.visible = allow_cancel
	_wire_number_input_focus(allow_cancel)
	_update_number_input_display()
	_number_input_focused_index = -1
	_number_input_last_input_was_pointer = false
	_number_input_suppress_cursor_se = true
	_number_backdrop.visible = true
	if _number_ok_btn != null:
		_number_ok_btn.grab_focus()
		_number_input_focused_index = 13
	_number_input_suppress_cursor_se = false

	var result_state: Array = [false, 0]
	var conn := func(accepted: bool, val: int) -> void:
		result_state[0] = accepted
		result_state[1] = val
	_sig_number_input_done.connect(conn, CONNECT_ONE_SHOT)
	await _sig_number_input_done
	return {
		"accepted": bool(result_state[0]),
		"value": int(result_state[1]),
	}


func _wire_number_input_focus(allow_cancel: bool) -> void:
	if _number_keypad_btns.size() != 12 or _number_cancel_btn == null or _number_ok_btn == null:
		return
	for i in range(12):
		var b := _number_keypad_btns[i]
		var col := i % 3
		var row := i / 3
		b.focus_neighbor_left = b.get_path_to(_number_keypad_btns[i - 1]) if col > 0 else b.get_path_to(b)
		b.focus_neighbor_right = b.get_path_to(_number_keypad_btns[i + 1]) if col < 2 else b.get_path_to(b)
		b.focus_neighbor_top = b.get_path_to(_number_keypad_btns[i - 3]) if row > 0 else b.get_path_to(b)
		if row < 3:
			b.focus_neighbor_bottom = b.get_path_to(_number_keypad_btns[i + 3])
		else:
			if allow_cancel and col < 2:
				b.focus_neighbor_bottom = b.get_path_to(_number_cancel_btn)
			else:
				b.focus_neighbor_bottom = b.get_path_to(_number_ok_btn)

	if allow_cancel:
		_number_cancel_btn.focus_neighbor_top = _number_cancel_btn.get_path_to(_number_keypad_btns[9])
		_number_cancel_btn.focus_neighbor_bottom = _number_cancel_btn.get_path_to(_number_cancel_btn)
		_number_cancel_btn.focus_neighbor_left = _number_cancel_btn.get_path_to(_number_cancel_btn)
		_number_cancel_btn.focus_neighbor_right = _number_cancel_btn.get_path_to(_number_ok_btn)

		_number_ok_btn.focus_neighbor_top = _number_ok_btn.get_path_to(_number_keypad_btns[11])
		_number_ok_btn.focus_neighbor_bottom = _number_ok_btn.get_path_to(_number_ok_btn)
		_number_ok_btn.focus_neighbor_left = _number_ok_btn.get_path_to(_number_cancel_btn)
		_number_ok_btn.focus_neighbor_right = _number_ok_btn.get_path_to(_number_ok_btn)
	else:
		_number_ok_btn.focus_neighbor_top = _number_ok_btn.get_path_to(_number_keypad_btns[10])
		_number_ok_btn.focus_neighbor_bottom = _number_ok_btn.get_path_to(_number_ok_btn)
		_number_ok_btn.focus_neighbor_left = _number_ok_btn.get_path_to(_number_ok_btn)
		_number_ok_btn.focus_neighbor_right = _number_ok_btn.get_path_to(_number_ok_btn)


func _on_number_input_button_focus_entered(idx: int) -> void:
	if not _waiting_number_input:
		return
	var prev_idx := _number_input_focused_index
	_number_input_focused_index = idx
	if _number_input_suppress_cursor_se or _number_input_last_input_was_pointer:
		return
	if prev_idx >= 0 and prev_idx != idx:
		_play_choice_system_se(AudioManager.SYSTEM_SE_KIND_CURSOR)


func _update_number_input_display() -> void:
	if _number_value_label != null:
		_number_value_label.text = _number_input_value_str.lpad(_number_input_digits, "0")


func _on_number_keypad_pressed(key_label: String) -> void:
	if not _waiting_number_input:
		return
	if key_label == "C":
		_number_input_value_str = "0"
		_play_choice_system_se(AudioManager.SYSTEM_SE_KIND_OK)
	elif key_label == "⌫":
		if _number_input_value_str.length() <= 1:
			_number_input_value_str = "0"
		else:
			_number_input_value_str = _number_input_value_str.left(_number_input_value_str.length() - 1)
		_play_choice_system_se(AudioManager.SYSTEM_SE_KIND_OK)
	elif key_label.length() == 1 and key_label.is_valid_int():
		if _number_input_value_str == "0":
			_number_input_value_str = key_label
		elif _number_input_value_str.length() < _number_input_digits:
			_number_input_value_str += key_label
		_play_choice_system_se(AudioManager.SYSTEM_SE_KIND_OK)
	_update_number_input_display()


func _finish_number_input(accepted: bool) -> void:
	if not _waiting_number_input:
		return
	if not accepted and not _number_input_allow_cancel:
		return
	_waiting_number_input = false
	_number_input_focused_index = -1
	_number_input_suppress_cursor_se = false
	var val := MapEventCommand.clamp_number_input_value(int(_number_input_value_str), _number_input_digits)
	_play_choice_system_se(AudioManager.SYSTEM_SE_KIND_OK if accepted else AudioManager.SYSTEM_SE_KIND_CANCEL)
	_number_backdrop.visible = false
	_sig_number_input_done.emit(accepted, val)


func _show_scroll_text_and_wait(title_txt: String, body_txt: String, speed: float, allow_ff: bool) -> void:
	_waiting_scroll = true
	_scroll_speed = speed
	_scroll_allow_ff = allow_ff
	_scroll_pointer_ff = false

	_scroll_title_label.text = title_txt
	_scroll_title_label.visible = not title_txt.strip_edges().is_empty()
	_scroll_text_label.text = body_txt
	_scroll_hint_label.text = "決定キー / クリック長押しで早送り | Esc でスキップ" if allow_ff else "Esc でスキップ"

	_scroll_overlay.visible = true
	await get_tree().process_frame

	var content := _scroll_clip.get_node("ScrollContent") as VBoxContainer
	if content != null:
		_scroll_y = _scroll_clip.size.y + 16.0
		content.position = Vector2(0.0, _scroll_y)

	await _sig_scroll_done


func _finish_scroll_text() -> void:
	if not _waiting_scroll:
		return
	_waiting_scroll = false
	_scroll_pointer_ff = false
	_scroll_overlay.visible = false
	_sig_scroll_done.emit()


func _show_staff_roll_and_wait(data: StaffRollData, speed: float, skip_mode: int, ff_rate: float) -> void:
	if _staff_roll_overlay == null:
		return
	_waiting_staff_roll = true
	_staff_roll_overlay.play_staff_roll(data, speed, skip_mode, ff_rate)
	await _sig_staff_roll_done


func _show_game_over_and_wait(config: Dictionary = {}) -> void:
	if _gameover_overlay == null:
		return
	var merged_cfg := config.duplicate(true)
	if merged_cfg.get("background_texture", null) == null:
		var sys_db: GameSystemDatabase = _active_session.system_db if (_active_session != null and _active_session.system_db != null) else (DatabaseStorage.load_database(DatabaseStorage.SYSTEM_DB_FILE) as GameSystemDatabase)
		if sys_db != null:
			var img_path := sys_db.gameover_image_path.strip_edges()
			if not img_path.is_empty():
				var tex := DatabaseStorage.resolve_graphics_subdir_texture(img_path, "gameover")
				if tex != null:
					merged_cfg["background_texture"] = tex
	_waiting_gameover = true
	_gameover_audio_seq_id += 1
	var seq_id := _gameover_audio_seq_id
	_start_gameover_audio_sequence(seq_id)
	_gameover_overlay.show_game_over(merged_cfg)
	await _sig_gameover_done
	_gameover_audio_seq_id += 1
	AudioManager.stop_me(false)
	AudioManager.stop_bgm()


func _start_gameover_audio_sequence(seq_id: int) -> void:
	AudioManager.stop_me(false)
	AudioManager.stop_bgm()
	var sys_db: GameSystemDatabase = _active_session.system_db if (_active_session != null and _active_session.system_db != null) else (DatabaseStorage.load_database(DatabaseStorage.SYSTEM_DB_FILE) as GameSystemDatabase)
	var go_me_id := sys_db.gameover_me_id.strip_edges() if sys_db != null else ""
	var go_bgm_id := sys_db.gameover_bgm_id.strip_edges() if sys_db != null else ""
	var me_db: AudioDatabase = _active_session.me_db if (_active_session != null and _active_session.me_db != null) else DatabaseStorage.load_audio_database(DatabaseStorage.AUDIO_CATEGORY_ME)
	var bgm_db: AudioDatabase = _active_session.bgm_db if (_active_session != null and _active_session.bgm_db != null) else DatabaseStorage.load_audio_database(DatabaseStorage.AUDIO_CATEGORY_BGM)

	if not go_me_id.is_empty() and go_me_id != AudioManager.NONE_AUDIO_ID:
		await AudioManager.play_me_and_wait(go_me_id, false, me_db)
	if not _waiting_gameover or seq_id != _gameover_audio_seq_id:
		return
	if not go_bgm_id.is_empty() and go_bgm_id != AudioManager.NONE_AUDIO_ID:
		AudioManager.play_bgm(go_bgm_id, true, bgm_db)


func _resolve_battle_audio_config(cmd: Dictionary, session: MapRuntimeSession) -> Dictionary:
	var b_bgm := str(cmd.get("battle_bgm_id", "")).strip_edges()
	var v_me := str(cmd.get("victory_me_id", "")).strip_edges()
	var v_bgm := str(cmd.get("victory_bgm_id", "")).strip_edges()

	var def_b_bgm := ""
	var def_v_me := ""
	var def_v_bgm := ""
	if session != null:
		def_b_bgm = session.current_battle_bgm_id
		def_v_me = session.current_victory_me_id
		def_v_bgm = session.current_victory_bgm_id
	else:
		var sys_db := DatabaseStorage.load_database(DatabaseStorage.SYSTEM_DB_FILE) as GameSystemDatabase
		if sys_db != null:
			def_b_bgm = sys_db.battle_bgm_id
			def_v_me = sys_db.victory_me_id
			def_v_bgm = sys_db.victory_bgm_id

	return {
		"battle_bgm_id": b_bgm if not b_bgm.is_empty() else def_b_bgm,
		"victory_me_id": v_me if not v_me.is_empty() else def_v_me,
		"victory_bgm_id": v_bgm if not v_bgm.is_empty() else def_v_bgm,
	}


func _process(delta: float) -> void:
	if not _waiting_scroll or _scroll_clip == null:
		return
	var content := _scroll_clip.get_node_or_null("ScrollContent") as VBoxContainer
	if content == null:
		return

	var mult := 1.0
	if _scroll_allow_ff:
		if _scroll_pointer_ff or Input.is_action_pressed(&"ui_accept"):
			mult = 3.5

	_scroll_y -= _scroll_speed * mult * delta
	content.position = Vector2(0.0, _scroll_y)

	var content_h := maxf(content.size.y, content.get_combined_minimum_size().y)
	if _scroll_y + content_h < -24.0:
		_finish_scroll_text()


func _input(event: InputEvent) -> void:
	if not _waiting_choice and not _waiting_number_input:
		return
	if event is InputEventMouseButton or event is InputEventMouseMotion or event is InputEventScreenTouch or event is InputEventScreenDrag:
		_choice_last_input_was_pointer = true
		_number_input_last_input_was_pointer = true
	elif event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion:
		if event is InputEventKey and not (event as InputEventKey).pressed:
			return
		if event is InputEventJoypadButton and not (event as InputEventJoypadButton).pressed:
			return
		_choice_last_input_was_pointer = false
		_number_input_last_input_was_pointer = false


func _unhandled_input(event: InputEvent) -> void:
	if _waiting_number_input:
		if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
			var ke := event as InputEventKey
			var digit := -1
			if ke.keycode >= KEY_0 and ke.keycode <= KEY_9:
				digit = ke.keycode - KEY_0
			elif ke.keycode >= KEY_KP_0 and ke.keycode <= KEY_KP_9:
				digit = ke.keycode - KEY_KP_0
			if digit >= 0:
				_on_number_keypad_pressed(str(digit))
				get_viewport().set_input_as_handled()
				return
			if ke.keycode == KEY_BACKSPACE:
				_on_number_keypad_pressed("⌫")
				get_viewport().set_input_as_handled()
				return
			if ke.keycode == KEY_DELETE:
				_on_number_keypad_pressed("C")
				get_viewport().set_input_as_handled()
				return
			if ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER:
				_finish_number_input(true)
				get_viewport().set_input_as_handled()
				return
		if GameOptionsManager.is_cancel_pressed_event(event, false):
			if _number_input_allow_cancel:
				_finish_number_input(false)
			get_viewport().set_input_as_handled()
			return
	if GameOptionsManager.is_cancel_pressed_event(event, false):
		if _waiting_scroll:
			_finish_scroll_text()
			get_viewport().set_input_as_handled()
		elif _waiting_choice:
			if _choice_cancel_type == -2:
				_finish_choice(-2, "cancel")
				get_viewport().set_input_as_handled()
			elif _choice_cancel_type >= 0 and _choice_cancel_type < _choice_count:
				_finish_choice(_choice_cancel_type, "cancel")
				get_viewport().set_input_as_handled()
