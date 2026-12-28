extends Node2D

## マッププロトタイプテストシーン（プレイ用フィールドシーン）。
## 複数マップ切替・場所移動演出・固定歩数エンカウント・エンカウント減少率連携・
## バトラーDB歩行画像連携・イベント4種トリガー＆出現条件・文章表示拡張・
## システム禁止フラグ・共通ゲームオーバー画面を統合管理する。

const GAME_TITLE_SCENE_PATH := "res://core/scenes/title/game_title_scene.tscn"
const MAP_ZOOM := Vector2(1.5, 1.5) # 150% ズーム仕様

@onready var ui_layer: CanvasLayer = $UILayer
@onready var map_view: MapViewNode = $MapViewNode
@onready var camera: Camera2D = $Camera2D
@onready var top_bar_panel: PanelContainer = $UILayer/TopBar/PanelContainer
@onready var status_label: Label = $UILayer/TopBar/PanelContainer/HBox/StatusLabel
@onready var chip_label: Label = $UILayer/TopBar/PanelContainer/HBox/ChipLabel
@onready var chip_select_opt: OptionButton = $UILayer/TopBar/PanelContainer/HBox/ChipSelectOption
@onready var menu_btn: Button = $UILayer/TopBar/PanelContainer/HBox/MenuButton
@onready var editor_btn: Button = $UILayer/TopBar/PanelContainer/HBox/EditorButton
@onready var back_btn: Button = $UILayer/TopBar/PanelContainer/HBox/BackButton

@onready var btn_up: Button = $UILayer/TouchControls/DPadGrid/UpButton
@onready var btn_left: Button = $UILayer/TouchControls/DPadGrid/LeftButton
@onready var btn_right: Button = $UILayer/TouchControls/DPadGrid/RightButton
@onready var btn_down: Button = $UILayer/TouchControls/DPadGrid/DownButton
@onready var btn_touch_menu: Button = $UILayer/TouchControls/TouchMenuButton
@onready var btn_interact: Button = $UILayer/TouchControls/InteractButton

@onready var message_panel: PanelContainer = $UILayer/MessagePanel
@onready var message_speaker_label: Label = $UILayer/MessagePanel/VBox/SpeakerLabel
@onready var message_body_label: Label = $UILayer/MessagePanel/VBox/BodyLabel
@onready var message_close_btn: Button = $UILayer/MessagePanel/VBox/CloseButton
@onready var map_menu: MapMenuScene = $UILayer/MapMenuScene
@onready var map_shop: MapShopScene = $UILayer/MapShopScene
@onready var event_battle: Control = $UILayer/EventBattleScene
@onready var event_runner: MapEventRunner = $UILayer/MapEventRunner

var _map_data: MapData = null
var _tileset_data: MapTilesetData = null
var _charachip_paths: PackedStringArray = PackedStringArray()
var _held_pad_dir: int = -1
var _event_move_timers: Dictionary = {}
var _is_message_open: bool = false
var _is_menu_open: bool = false
var _menu_opened_for_save: bool = false
var _timer_panel: PanelContainer = null
var _timer_label: Label = null
var _is_shop_open: bool = false
var _is_battle_open: bool = false
var _is_encounter_battle: bool = false
var _event_battle_continue_on_lose: bool = false
var _pre_battle_bgm_snapshot: Dictionary = {}
var _is_transferring: bool = false
var _teleport_overlay: TeleportSelectOverlay = null
var _encyclopedia_overlay: EncyclopediaOverlay = null
var _name_input_overlay: NameInputOverlay = null
var _forged_equipment_overlay: ForgedEquipmentOverlay = null
var _is_returning_to_title: bool = false
var _runtime_session: MapRuntimeSession = null

# 場所移動トランジション用ノード
var _fade_rect: ColorRect = null
var _crossfade_rect: TextureRect = null
var _default_message_panel_style: StyleBox = null
var _message_face_panel: PanelContainer = null
var _message_face_rect: TextureRect = null
var _message_pause_sign: Control = null


func _ready() -> void:
	GameOptionsManager.ensure_initialized(true)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	camera.zoom = MAP_ZOOM
	camera.position_smoothing_enabled = false

	_setup_transition_overlays()
	if top_bar_panel != null:
		WindowSkinHelper.apply_window_style(top_bar_panel, 10.0, 6.0, 10.0, 6.0)
	if message_panel != null:
		_default_message_panel_style = WindowSkinHelper.create_window_stylebox(16.0, 12.0, 16.0, 12.0)
		message_panel.add_theme_stylebox_override("panel", _default_message_panel_style)
		_setup_message_face_slot()
		var pause_overlay := Control.new()
		pause_overlay.name = "MessagePauseOverlay"
		pause_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pause_overlay.z_index = 10
		message_panel.add_child(pause_overlay)
		_message_pause_sign = WindowSkinHelper.create_pause_sign()
		if _message_pause_sign != null:
			_message_pause_sign.name = "MessagePauseSign"
			_message_pause_sign.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
			_message_pause_sign.offset_left = -12.0
			_message_pause_sign.offset_right = 12.0
			_message_pause_sign.offset_top = -20.0
			_message_pause_sign.offset_bottom = 4.0
			_message_pause_sign.visible = false
			pause_overlay.add_child(_message_pause_sign)
	if message_close_btn != null:
		WindowSkinHelper.apply_runtime_button_style(message_close_btn, false, false, 10.0, 4.0, 10.0, 4.0)

	menu_btn.pressed.connect(_open_map_menu)
	btn_touch_menu.pressed.connect(_open_map_menu)
	editor_btn.pressed.connect(func() -> void:
		if not BuildMode.is_editor_available():
			return
		AudioManager.stop_all_audio()
		GameOptionsManager.set_runtime_input_enabled(false)
		get_tree().change_scene_to_file(BuildMode.MAP_EDITOR_SCENE_PATH)
	)
	if GameSessionManager.launched_from_game_title or BuildMode.is_player_runtime_build():
		back_btn.text = "ゲームタイトルへ"
		back_btn.pressed.connect(_return_to_game_title)
		# ゲーム側タイトルからのニューゲーム／ロード時およびプレイヤー用ビルド時は上部の開発用操作UI・メニューボタンを非表示
		if chip_label != null:
			chip_label.visible = false
		if chip_select_opt != null:
			chip_select_opt.visible = false
		if menu_btn != null:
			menu_btn.visible = false
		if editor_btn != null:
			editor_btn.visible = false
		if back_btn != null:
			back_btn.visible = false
	else:
		back_btn.text = "エディタータイトルへ"
		back_btn.pressed.connect(func() -> void:
			AudioManager.stop_all_audio()
			get_tree().change_scene_to_file(BuildMode.get_entry_scene_path())
		)
	message_close_btn.pressed.connect(_on_message_confirm_pressed)
	btn_interact.pressed.connect(_on_interact_pressed)

	# 共有ゲームセッションを取得（ゲーム側タイトル画面で再生成済み or テスト直起動時は新規生成）
	_runtime_session = GameSessionManager.get_or_create_session()
	if map_menu != null:
		map_menu.visible = false
		map_menu.menu_closed.connect(_on_map_menu_closed)
		map_menu.return_to_title_requested.connect(_return_to_game_title)
		map_menu.save_loaded.connect(_on_save_loaded)
		map_menu.common_event_requested.connect(_on_map_menu_common_event_requested)
		map_menu.teleport_transfer_requested.connect(_on_teleport_transfer_requested)

	if map_shop != null:
		map_shop.visible = false
		map_shop.shop_closed.connect(_on_map_shop_closed)

	if event_battle != null:
		event_battle.visible = false
		if event_battle.has_signal("event_battle_finished"):
			event_battle.event_battle_finished.connect(_on_event_battle_finished)

	if event_runner != null:
		event_runner.event_started.connect(func() -> void:
			_held_pad_dir = -1
		)
		event_runner.event_finished.connect(func() -> void:
			_held_pad_dir = -1
			_refresh_after_state_change()
		)
		event_runner.message_requested.connect(_open_message)
		event_runner.message_hidden.connect(_close_message)
		event_runner.shop_requested.connect(_open_map_shop)
		event_runner.menu_requested.connect(_open_map_menu_from_event)
		event_runner.save_requested.connect(_open_save_menu_from_event)
		event_runner.erase_event_requested.connect(_on_event_erase_requested)
		event_runner.battle_requested.connect(_start_event_battle)
		event_runner.battle_with_audio_requested.connect(_start_event_battle)
		event_runner.transfer_requested.connect(_on_transfer_requested)
		event_runner.teleport_requested.connect(_on_event_teleport_requested)
		event_runner.enemy_encyclopedia_requested.connect(_on_event_enemy_encyclopedia_requested)
		event_runner.item_encyclopedia_requested.connect(_on_event_item_encyclopedia_requested)
		event_runner.name_input_requested.connect(_on_event_name_input_requested)
		event_runner.forged_equipment_ui_requested.connect(_on_event_forged_equipment_ui_requested)
		event_runner.new_game_plus_reset_requested.connect(_on_event_new_game_plus_reset_requested)
		event_runner.return_to_game_title_requested.connect(_return_to_game_title)

	_bind_pad_button(btn_up, MapEventData.Direction.UP)
	_bind_pad_button(btn_left, MapEventData.Direction.LEFT)
	_bind_pad_button(btn_right, MapEventData.Direction.RIGHT)
	_bind_pad_button(btn_down, MapEventData.Direction.DOWN)

	# タイトル画面から「ロードゲーム」で遷移してきた場合は保存マップ・座標・向きを即復元
	var pending_ctx := GameSessionManager.consume_pending_load_map_context()
	var loaded_from_save := not pending_ctx.is_empty()
	var start_map_id := str(pending_ctx.get("map_id", "")) if loaded_from_save else (_runtime_session.current_map_id if _runtime_session != null else "")
	_load_map_and_tileset(start_map_id)

	if loaded_from_save:
		_on_save_loaded(pending_ctx)
	else:
		_apply_map_bgm_on_enter(_map_data)

	_setup_charachip_selector()
	_refresh_after_state_change()
	_sync_camera_immediately()

	# ニューゲーム開始時のみ、システムDBに設定された「ゲーム開始時自動実行イベント」を実行する
	if not loaded_from_save and _runtime_session != null and not _runtime_session.has_run_game_start_event:
		call_deferred("_run_game_start_event_if_needed")


func _setup_transition_overlays() -> void:
	if ui_layer == null:
		return
	_timer_panel = PanelContainer.new()
	_timer_panel.name = "EventTimerPanel"
	_timer_panel.anchor_left = 1.0
	_timer_panel.anchor_right = 1.0
	_timer_panel.anchor_top = 0.0
	_timer_panel.anchor_bottom = 0.0
	_timer_panel.offset_left = -152.0
	_timer_panel.offset_top = 56.0
	_timer_panel.offset_right = -16.0
	_timer_panel.offset_bottom = 104.0
	_timer_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_timer_panel.visible = false
	WindowSkinHelper.apply_window_style(_timer_panel, 8.0, 6.0, 8.0, 6.0)
	_timer_label = Label.new()
	_timer_label.name = "EventTimerLabel"
	_timer_label.text = "00:00"
	_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_timer_label.add_theme_font_size_override("font_size", 24)
	_timer_label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.85))
	_timer_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_timer_panel.add_child(_timer_label)
	ui_layer.add_child(_timer_panel)

	_crossfade_rect = TextureRect.new()
	_crossfade_rect.name = "CrossfadeOverlay"
	_crossfade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_crossfade_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_crossfade_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_crossfade_rect.visible = false
	_crossfade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	ui_layer.add_child(_crossfade_rect)

	_fade_rect = ColorRect.new()
	_fade_rect.name = "FadeOverlay"
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade_rect.visible = false
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	ui_layer.add_child(_fade_rect)


func _run_game_start_event_if_needed() -> void:
	if _runtime_session == null or _runtime_session.has_run_game_start_event:
		return
	_runtime_session.has_run_game_start_event = true
	var sys_db: GameSystemDatabase = _runtime_session.system_db
	if sys_db == null:
		sys_db = DatabaseStorage.load_database(DatabaseStorage.SYSTEM_DB_FILE) as GameSystemDatabase
	if sys_db == null:
		return
	var start_cmds: Array = sys_db.game_start_event_commands
	if start_cmds.is_empty() or event_runner == null:
		_refresh_after_state_change()
		return
	event_runner.run_game_start_event(start_cmds, _runtime_session)


func _bind_pad_button(btn: Button, dir: int) -> void:
	btn.button_down.connect(func() -> void:
		_held_pad_dir = dir
	)
	btn.button_up.connect(func() -> void:
		if _held_pad_dir == dir:
			_held_pad_dir = -1
	)
	btn.mouse_exited.connect(func() -> void:
		if _held_pad_dir == dir and not btn.button_pressed:
			_held_pad_dir = -1
	)


func _load_map_and_tileset(target_map_id: String = "") -> void:
	var resolved_id := target_map_id.strip_edges()
	if resolved_id.is_empty():
		resolved_id = DatabaseStorage.get_default_start_map_id()

	_map_data = DatabaseStorage.load_map_by_id(resolved_id, true)
	if _map_data == null:
		_map_data = MapDefaultPreset.create_prototype_map()
	if _runtime_session != null:
		_runtime_session.current_map_id = _map_data.map_id

	var tileset_db := DatabaseStorage.load_tileset_database()
	_tileset_data = DatabaseStorage.resolve_tileset_for_map(_map_data, tileset_db)
	if _tileset_data == null:
		_tileset_data = MapDefaultPreset.create_default_tileset()

	# プレイ画面では共通透明チップ (-2/-3) を透明のまま表示する
	map_view.show_editor_special_tiles = false
	map_view.load_map(_map_data, _tileset_data, false)
	map_view.rebuild_characters(_runtime_session)

	_event_move_timers.clear()
	for ev_node: MapCharacterNode in map_view.get_event_nodes():
		ev_node.step_finished.connect(_on_character_step_finished)
		_event_move_timers[ev_node] = randf_range(0.6, 1.5)

	var player := map_view.get_player_node()
	if player != null:
		player.step_finished.connect(_on_character_step_finished)


func _setup_charachip_selector() -> void:
	chip_select_opt.clear()
	_charachip_paths = MapViewNode.list_charachip_paths()
	var current_path := map_view.resolve_default_player_walk_graphic(_runtime_session) if map_view != null else ""
	if not current_path.is_empty() and not _charachip_paths.has(current_path):
		_charachip_paths.push_back(current_path)
	var sel_idx := 0
	for i in range(_charachip_paths.size()):
		var p: String = _charachip_paths[i]
		chip_select_opt.add_item(MapViewNode.format_asset_display_name(p), i)
		if p == current_path:
			sel_idx = i
	if not _charachip_paths.is_empty():
		chip_select_opt.select(sel_idx)
	chip_select_opt.item_selected.connect(func(idx: int) -> void:
		if idx >= 0 and idx < _charachip_paths.size():
			var p: String = _charachip_paths[idx]
			var player := map_view.get_player_node()
			if player != null:
				player.set_charachip_path(p)
	)


func _is_map_input_locked() -> bool:
	return (
		_is_message_open
		or _is_menu_open
		or _is_shop_open
		or _is_battle_open
		or _is_transferring
		or _is_returning_to_title
		or (event_runner != null and event_runner.is_running())
	)


func _refresh_after_state_change() -> void:
	if _is_returning_to_title or not is_inside_tree():
		return
	if map_view != null and _map_data != null:
		map_view.refresh_event_pages(_runtime_session, _map_data.map_id)
		var player := map_view.get_player_node()
		if player != null and _runtime_session != null:
			player.visible = not _runtime_session.player_transparent
	_sync_player_walk_graphic_from_party()
	_sync_menu_restriction_ui()
	_update_status_label()
	_update_timer_ui()


func _update_timer_ui() -> void:
	if _timer_panel == null or _timer_label == null:
		return
	var active := (_runtime_session != null and _runtime_session.timer_active)
	_timer_panel.visible = active
	if not active:
		return
	_timer_label.text = _runtime_session.get_timer_formatted_text()
	if _runtime_session.timer_seconds <= 10.0:
		_timer_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.42))
	else:
		_timer_label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.85))


func _sync_menu_restriction_ui() -> void:
	var menu_banned := (_runtime_session != null and _runtime_session.menu_disabled)
	if menu_btn != null:
		menu_btn.disabled = menu_banned
		menu_btn.text = "メニュー禁止" if menu_banned else "メニュー (Esc)"
	if btn_touch_menu != null:
		btn_touch_menu.disabled = menu_banned


func _unhandled_input(event: InputEvent) -> void:
	if _is_returning_to_title or not is_inside_tree():
		return
	if _is_menu_open or _is_shop_open or _is_battle_open or _is_transferring:
		return
	if _name_input_overlay != null and _name_input_overlay.visible:
		return
	if _forged_equipment_overlay != null and _forged_equipment_overlay.visible:
		return
	if event_runner != null and (event_runner.is_showing_choices() or event_runner.is_scrolling_text() or event_runner.is_showing_staff_roll() or event_runner.is_showing_game_over()):
		return
	if GameOptionsManager.is_accept_pressed_event(event, false):
		_on_interact_pressed()
		if is_inside_tree():
			var accept_vp := get_viewport()
			if accept_vp != null:
				accept_vp.set_input_as_handled()
	elif GameOptionsManager.is_cancel_pressed_event(event, false):
		if _is_message_open:
			_on_message_confirm_pressed()
		elif not _is_map_input_locked():
			_open_map_menu()
		if is_inside_tree():
			var cancel_vp := get_viewport()
			if cancel_vp != null:
				cancel_vp.set_input_as_handled()


func _process(delta: float) -> void:
	if _is_returning_to_title or not is_inside_tree():
		return
	if _runtime_session != null:
		_runtime_session.play_time_seconds += delta
		if _runtime_session.timer_active and not _is_menu_open:
			_runtime_session.tick_timer(delta)
		_update_timer_ui()

	if _is_map_input_locked():
		_sync_camera_immediately()
		return

	# 自動実行イベントが条件成立していれば即座に起動
	if _try_trigger_autorun_event():
		_sync_camera_immediately()
		return

	var player := map_view.get_player_node()
	if player != null and not player.is_moving:
		var req_dir := _read_input_direction()
		if req_dir >= 0:
			var moved := map_view.try_move_character(player, req_dir)
			if not moved:
				# 移動先マスに「プレイヤーから接触」「イベントから接触」のイベントがいれば起動
				var front_pos := player.grid_pos + MapCharacterNode.dir_to_vec(req_dir)
				var touch_ev := map_view.get_touch_event_at(front_pos, [
					MapEventPageData.Trigger.PLAYER_TOUCH,
					MapEventPageData.Trigger.EVENT_TOUCH,
				])
				if touch_ev != null:
					_trigger_event_node(touch_ev, player)
					_sync_camera_immediately()
					return
			_update_status_label()

	# ランダム移動イベントの更新（プレイヤーや他イベントとはすり抜け不可・イベントから接触判定対応）
	for ev_node: MapCharacterNode in map_view.get_event_nodes():
		if ev_node == null or ev_node.event_data == null or not ev_node.is_active_on_map:
			continue
		if ev_node.get_effective_move_type() != MapEventData.MoveType.RANDOM:
			continue
		if ev_node.is_moving:
			continue
		var remain: float = float(_event_move_timers.get(ev_node, 1.0)) - delta
		if remain <= 0.0:
			var rand_dir := randi() % 4
			var ev_moved := map_view.try_move_character(ev_node, rand_dir)
			_event_move_timers[ev_node] = randf_range(0.9, 1.8)
			if not ev_moved and player != null and ev_node.get_effective_trigger() == MapEventPageData.Trigger.EVENT_TOUCH:
				var next_ev_pos := ev_node.grid_pos + MapCharacterNode.dir_to_vec(rand_dir)
				if player.occupies_pos(next_ev_pos):
					_trigger_event_node(ev_node, player)
					_sync_camera_immediately()
					return
		else:
			_event_move_timers[ev_node] = remain

	_sync_camera_immediately()


func _sync_player_walk_graphic_from_party() -> void:
	if map_view == null:
		return
	var resolved_path := map_view.resolve_default_player_walk_graphic(_runtime_session)
	if resolved_path.is_empty():
		return
	var player := map_view.get_player_node()
	if player != null and player.get_charachip_path() != resolved_path:
		player.set_charachip_path(resolved_path)
	if chip_select_opt != null:
		if not _charachip_paths.has(resolved_path):
			_charachip_paths.push_back(resolved_path)
			chip_select_opt.add_item(MapViewNode.format_asset_display_name(resolved_path), _charachip_paths.size() - 1)
		var idx := _charachip_paths.find(resolved_path)
		if idx >= 0:
			chip_select_opt.select(idx)


func _try_trigger_autorun_event() -> bool:
	if map_view == null or event_runner == null or _is_map_input_locked():
		return false
	for ev_node: MapCharacterNode in map_view.get_event_nodes():
		if ev_node == null or not ev_node.is_active_on_map or ev_node.active_page == null:
			continue
		if ev_node.active_page.trigger == MapEventPageData.Trigger.AUTORUN:
			_trigger_event_node(ev_node, map_view.get_player_node(), false)
			return true
	return false


func _trigger_event_node(ev_node: MapCharacterNode, player: MapCharacterNode, face_player: bool = true) -> void:
	if ev_node == null or ev_node.event_data == null or not ev_node.is_active_on_map:
		return
	if face_player and player != null and ev_node.graphic_type == MapEventPageData.GraphicType.CHARACHIP:
		var diff := player.grid_pos - ev_node.grid_pos
		if diff != Vector2i.ZERO:
			ev_node.set_direction(MapCharacterNode.vec_to_dir(diff))

	var ev := ev_node.event_data
	if event_runner != null:
		var map_id := _map_data.map_id if _map_data != null else "default_map"
		event_runner.run_event_page(ev, ev_node.active_page, _runtime_session, map_id)


func _on_character_step_finished(character: MapCharacterNode) -> void:
	if character == null:
		return
	if character.is_player:
		if _runtime_session != null:
			_runtime_session.on_player_map_step()
		_update_status_label()

		# 1. 足元の接触イベント（すり抜け可能イベント等）を最優先判定
		if not _is_map_input_locked():
			var touch_here := map_view.get_touch_event_at(character.grid_pos, [
				MapEventPageData.Trigger.PLAYER_TOUCH,
				MapEventPageData.Trigger.EVENT_TOUCH,
			])
			if touch_here != null:
				_trigger_event_node(touch_here, character, false)
				return

		# 2. 固定歩数エンカウント判定
		if not _is_map_input_locked() and _try_trigger_step_encounter():
			return

		# 3. 連続移動入力の継続
		if not _is_map_input_locked():
			var req_dir := _read_input_direction()
			if req_dir >= 0:
				map_view.try_move_character(character, req_dir)
	else:
		# イベント移動完了時にプレイヤーと接触（同マス）していれば「イベントから接触」起動
		if not _is_map_input_locked() and character.is_active_on_map and character.get_effective_trigger() == MapEventPageData.Trigger.EVENT_TOUCH:
			var player := map_view.get_player_node()
			if player != null and character.occupies_pos(player.grid_pos):
				_trigger_event_node(character, player, false)


## 固定歩数カウント方式によるエンカウント判定（エンカウント禁止フラグ＆減少率を考慮）
func _try_trigger_step_encounter() -> bool:
	if _runtime_session == null or _map_data == null:
		return false
	if _runtime_session.encounter_disabled or not _map_data.has_encounters():
		return false
	if _runtime_session.party.is_empty():
		return false

	var req_steps := _runtime_session.get_effective_encounter_steps(_map_data.encounter_steps)
	if req_steps <= 0:
		return false

	_runtime_session.encounter_step_counter += 1
	if _runtime_session.encounter_step_counter < req_steps:
		return false

	# 必要歩数に到達：カウントをリセットして重み付きランダム抽選で確定エンカウント
	_runtime_session.encounter_step_counter = 0
	var troop_id := _map_data.roll_encounter_troop_id()
	if troop_id.is_empty():
		return false

	var eids := PackedStringArray()
	var slot_indices := PackedInt32Array()
	var lv_override_fixed := PackedInt32Array()
	var lv_override_var_keys := PackedStringArray()
	var max_enemy_cnt := EnemyTroopData.MAX_TROOP_ENEMIES
	var esc_rate := 1.0
	var esc_lv_affected := false
	if _runtime_session.enemy_troop_db != null:
		var troop: EnemyTroopData = _runtime_session.enemy_troop_db.get_troop_by_id(troop_id)
		if troop != null:
			var spawned_slots: Array = troop.roll_initial_spawn_slots()
			for entry in spawned_slots:
				if entry is Dictionary:
					var eid := str(entry.get("enemy_id", "")).strip_edges()
					if not eid.is_empty():
						eids.push_back(eid)
						slot_indices.push_back(int(entry.get("slot_index", -1)))
						lv_override_fixed.push_back(int(entry.get("override_level_fixed", 0)))
						lv_override_var_keys.push_back(str(entry.get("override_level_var_key", "")))
			max_enemy_cnt = troop.max_enemy_count
			esc_rate = troop.escape_success_rate
			esc_lv_affected = troop.escape_affected_by_enemy_level
	if eids.is_empty():
		return false

	_start_encounter_battle(eids, max_enemy_cnt, esc_rate, esc_lv_affected, troop_id, slot_indices, lv_override_fixed, lv_override_var_keys)
	return true


func _read_input_direction() -> int:
	if _held_pad_dir >= 0:
		return _held_pad_dir
	if Input.is_action_pressed(&"ui_down"):
		return MapEventData.Direction.DOWN
	if Input.is_action_pressed(&"ui_left"):
		return MapEventData.Direction.LEFT
	if Input.is_action_pressed(&"ui_right"):
		return MapEventData.Direction.RIGHT
	if Input.is_action_pressed(&"ui_up"):
		return MapEventData.Direction.UP
	return -1


func _on_interact_pressed() -> void:
	if _is_message_open:
		_on_message_confirm_pressed()
		return
	if _is_map_input_locked():
		return
	var player := map_view.get_player_node()
	if player == null or player.is_moving:
		return
	var ev_node := map_view.get_interactable_event(player.grid_pos, player.direction)
	if ev_node == null or ev_node.event_data == null:
		return
	_trigger_event_node(ev_node, player, true)


func _on_message_confirm_pressed() -> void:
	if event_runner != null and event_runner.is_waiting_message():
		event_runner.notify_message_confirmed()
	else:
		_close_message()


func _setup_message_face_slot() -> void:
	if message_panel == null or _message_face_panel != null:
		return
	var vbox := message_panel.get_node_or_null("VBox") as VBoxContainer
	if vbox == null:
		return
	var hbox := HBoxContainer.new()
	hbox.name = "MessageContentHBox"
	hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hbox.add_theme_constant_override("separation", 12)
	message_panel.add_child(hbox)
	message_panel.move_child(hbox, 0)

	_message_face_panel = PanelContainer.new()
	_message_face_panel.name = "FacePanel"
	_message_face_panel.custom_minimum_size = Vector2(96, 96)
	_message_face_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_message_face_panel.visible = false
	var fstyle := StyleBoxFlat.new()
	fstyle.bg_color = Color(0.06, 0.08, 0.14, 0.78)
	fstyle.border_color = Color(0.45, 0.56, 0.78, 0.75)
	fstyle.set_border_width_all(1)
	fstyle.set_corner_radius_all(4)
	_message_face_panel.add_theme_stylebox_override("panel", fstyle)
	hbox.add_child(_message_face_panel)

	_message_face_rect = FaceGraphicHelper.create_fitted_face_rect(null, Vector2(92, 92))
	_message_face_rect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_message_face_rect.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_message_face_panel.add_child(_message_face_rect)

	vbox.reparent(hbox)
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL


func _open_message(speaker: String, body: String, options: Dictionary = {}) -> void:
	_is_message_open = true
	message_speaker_label.text = speaker
	message_speaker_label.visible = not speaker.strip_edges().is_empty()
	message_body_label.text = body

	if _message_face_panel != null and _message_face_rect != null:
		var face_tex: Texture2D = FaceGraphicHelper.resolve_message_face_texture(
			options,
			_runtime_session.battler_db if _runtime_session != null else null,
			_runtime_session.face_graphic_db if _runtime_session != null else null
		)
		_message_face_rect.texture = face_tex
		_message_face_panel.visible = (face_tex != null)

	var pos_mode := clampi(int(options.get("position", 0)), 0, 3)
	var win_style := clampi(int(options.get("window_style", 0)), 0, 1)
	_apply_message_panel_layout(pos_mode, win_style)
	if _message_pause_sign != null:
		_message_pause_sign.visible = true
		_message_pause_sign.call("reset_animation")
	message_panel.visible = true


func _apply_message_panel_layout(pos_mode: int, win_style: int) -> void:
	if message_panel == null:
		return
	# 表示位置: 0=下, 1=中, 2=上, 3=全画面（ノベルゲーム風）
	match pos_mode:
		1: # 中
			message_panel.anchor_left = 0.0
			message_panel.anchor_right = 1.0
			message_panel.anchor_top = 0.5
			message_panel.anchor_bottom = 0.5
			message_panel.offset_left = 140.0
			message_panel.offset_right = -140.0
			message_panel.offset_top = -95.0
			message_panel.offset_bottom = 95.0
		2: # 上
			message_panel.anchor_left = 0.0
			message_panel.anchor_right = 1.0
			message_panel.anchor_top = 0.0
			message_panel.anchor_bottom = 0.0
			message_panel.offset_left = 140.0
			message_panel.offset_right = -140.0
			message_panel.offset_top = 66.0
			message_panel.offset_bottom = 226.0
		3: # 全画面（ノベルゲーム風）
			message_panel.anchor_left = 0.0
			message_panel.anchor_right = 1.0
			message_panel.anchor_top = 0.0
			message_panel.anchor_bottom = 1.0
			message_panel.offset_left = 48.0
			message_panel.offset_right = -48.0
			message_panel.offset_top = 64.0
			message_panel.offset_bottom = -32.0
		_: # 0: 下（既定）
			message_panel.anchor_left = 0.0
			message_panel.anchor_right = 1.0
			message_panel.anchor_top = 1.0
			message_panel.anchor_bottom = 1.0
			message_panel.offset_left = 190.0
			message_panel.offset_right = -150.0
			message_panel.offset_top = -170.0
			message_panel.offset_bottom = -20.0

	# ウィンドウ種別: 0=デフォルト, 1=透明
	if win_style == 1:
		var empty_sb := StyleBoxEmpty.new()
		empty_sb.content_margin_left = 14.0
		empty_sb.content_margin_right = 14.0
		empty_sb.content_margin_top = 12.0
		empty_sb.content_margin_bottom = 12.0
		message_panel.add_theme_stylebox_override("panel", empty_sb)
		message_body_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
		message_body_label.add_theme_constant_override("shadow_outline_size", 3)
	else:
		_default_message_panel_style = WindowSkinHelper.create_window_stylebox(16.0, 12.0, 16.0, 12.0)
		message_panel.add_theme_stylebox_override("panel", _default_message_panel_style)
		message_body_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.75))
		message_body_label.add_theme_constant_override("shadow_outline_size", 2)


func _close_message() -> void:
	_is_message_open = false
	if _message_pause_sign != null:
		_message_pause_sign.visible = false
	message_panel.visible = false


# ============================================================================
# 場所移動（黒フェード / 白フェード / クロスフェード切替 / 瞬間切替）
# ============================================================================

func _on_transfer_requested(config: Dictionary) -> void:
	_execute_transfer(config)


func _ensure_encyclopedia_overlay() -> EncyclopediaOverlay:
	if _encyclopedia_overlay == null:
		_encyclopedia_overlay = EncyclopediaOverlay.new()
		_encyclopedia_overlay.name = "EncyclopediaOverlay"
		add_child(_encyclopedia_overlay)
	return _encyclopedia_overlay


func _on_event_enemy_encyclopedia_requested() -> void:
	var overlay := _ensure_encyclopedia_overlay()
	var on_closed := Callable()
	on_closed = func() -> void:
		if overlay.closed.is_connected(on_closed):
			overlay.closed.disconnect(on_closed)
		if event_runner != null:
			event_runner.notify_encyclopedia_closed()
	overlay.closed.connect(on_closed)
	overlay.open_enemy_encyclopedia(_runtime_session)


func _on_event_item_encyclopedia_requested() -> void:
	var overlay := _ensure_encyclopedia_overlay()
	var on_closed := Callable()
	on_closed = func() -> void:
		if overlay.closed.is_connected(on_closed):
			overlay.closed.disconnect(on_closed)
		if event_runner != null:
			event_runner.notify_encyclopedia_closed()
	overlay.closed.connect(on_closed)
	overlay.open_item_encyclopedia(_runtime_session)


func _ensure_name_input_overlay() -> NameInputOverlay:
	if _name_input_overlay == null:
		_name_input_overlay = NameInputOverlay.new()
		_name_input_overlay.name = "NameInputOverlay"
		if ui_layer != null:
			ui_layer.add_child(_name_input_overlay)
		else:
			add_child(_name_input_overlay)
	return _name_input_overlay


func _on_event_name_input_requested(config: Dictionary) -> void:
	if _runtime_session == null:
		if event_runner != null:
			event_runner.notify_name_input_finished()
		return
	var overlay := _ensure_name_input_overlay()
	var finished := [false]
	var on_confirmed := Callable()
	var on_cancelled := Callable()
	var cleanup := func() -> void:
		if overlay.name_confirmed.is_connected(on_confirmed):
			overlay.name_confirmed.disconnect(on_confirmed)
		if overlay.name_cancelled.is_connected(on_cancelled):
			overlay.name_cancelled.disconnect(on_cancelled)
	on_confirmed = func(_aid: String, _new_name: String) -> void:
		if finished[0]:
			return
		finished[0] = true
		cleanup.call()
		_refresh_after_state_change()
		if event_runner != null:
			event_runner.notify_name_input_finished()
	on_cancelled = func() -> void:
		if finished[0]:
			return
		finished[0] = true
		cleanup.call()
		if event_runner != null:
			event_runner.notify_name_input_finished()
	overlay.name_confirmed.connect(on_confirmed)
	overlay.name_cancelled.connect(on_cancelled)
	overlay.open_for_actor(
		_runtime_session,
		str(config.get("actor_id", "")),
		int(config.get("max_length", 8)),
		bool(config.get("use_initial_name", true)),
		bool(config.get("allow_cancel", true))
	)


func _ensure_forged_equipment_overlay() -> ForgedEquipmentOverlay:
	if _forged_equipment_overlay == null:
		_forged_equipment_overlay = ForgedEquipmentOverlay.new()
		_forged_equipment_overlay.name = "ForgedEquipmentOverlay"
		if ui_layer != null:
			ui_layer.add_child(_forged_equipment_overlay)
		else:
			add_child(_forged_equipment_overlay)
	return _forged_equipment_overlay


func _on_event_forged_equipment_ui_requested(mode: String) -> void:
	if _runtime_session == null:
		if event_runner != null:
			event_runner.notify_forged_equipment_ui_finished()
		return
	var overlay := _ensure_forged_equipment_overlay()
	var finished := [false]
	var on_done := Callable()
	on_done = func(_res: Dictionary) -> void:
		if finished[0]:
			return
		finished[0] = true
		if overlay.finished.is_connected(on_done):
			overlay.finished.disconnect(on_done)
		_refresh_after_state_change()
		if event_runner != null:
			event_runner.notify_forged_equipment_ui_finished()
	overlay.finished.connect(on_done)
	overlay.open(_runtime_session, mode)


func _on_event_new_game_plus_reset_requested() -> void:
	if _runtime_session == null or _is_transferring:
		return
	_is_transferring = true
	_held_pad_dir = -1

	# ① 画面を黒く暗転
	if _fade_rect != null:
		_fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)
		_fade_rect.visible = true
		var tw_out := create_tween()
		tw_out.tween_property(_fade_rect, "color:a", 1.0, 0.28)
		await tw_out.finished

	# ② データ初期化・一時退避・周回数更新・全セルフ状態リセット
	var res := _runtime_session.execute_new_game_plus_reset()
	var start_map_id := str(res.get("start_map_id", _runtime_session.resolve_initial_start_map_id()))

	# ③ ゲーム開始位置（初期マップ・初期座標）へ移動
	_load_map_and_tileset(start_map_id)
	var player := map_view.get_player_node()
	if player != null and _runtime_session.system_db != null:
		var sx := int(_runtime_session.system_db.start_pos_x)
		var sy := int(_runtime_session.system_db.start_pos_y)
		if _map_data != null:
			sx = clampi(sx, 0, maxi(0, _map_data.width - 1))
			sy = clampi(sy, 0, maxi(0, _map_data.height - 1))
		var pchip := map_view.resolve_default_player_walk_graphic(_runtime_session)
		player.setup_character(Vector2i(sx, sy), pchip, MapEventData.Direction.DOWN, false, true, null)
	_refresh_after_state_change()
	_sync_camera_immediately()
	await get_tree().process_frame

	# 暗転解除（フェードイン）
	if _fade_rect != null:
		var tw_in := create_tween()
		tw_in.tween_property(_fade_rect, "color:a", 0.0, 0.28)
		await tw_in.finished
		_fade_rect.visible = false

	_is_transferring = false

	# ④ ゲーム開始時の自動実行イベントを起動
	_run_game_start_event_if_needed()


func _ensure_teleport_overlay() -> TeleportSelectOverlay:
	if _teleport_overlay == null:
		_teleport_overlay = TeleportSelectOverlay.new()
		_teleport_overlay.name = "TeleportSelectOverlay"
		add_child(_teleport_overlay)
	return _teleport_overlay


func _on_teleport_transfer_requested(config: Dictionary) -> void:
	_execute_transfer(config)


func _on_event_teleport_requested() -> void:
	if _runtime_session == null:
		if event_runner != null:
			event_runner.notify_teleport_finished()
		return
	var overlay := _ensure_teleport_overlay()
	var locs := _runtime_session.get_available_teleport_locations()
	var on_confirm := Callable()
	var on_cancel := Callable()
	var finished := [false]
	on_confirm = func(loc: LocationData) -> void:
		if finished[0]:
			return
		finished[0] = true
		if overlay.location_confirmed.is_connected(on_confirm):
			overlay.location_confirmed.disconnect(on_confirm)
		if overlay.cancelled.is_connected(on_cancel):
			overlay.cancelled.disconnect(on_cancel)
		_runtime_session.reset_escape_state_after_travel()
		await _execute_transfer(_runtime_session.build_transfer_config_from_location(loc))
		if event_runner != null:
			event_runner.notify_teleport_finished()
	on_cancel = func() -> void:
		if finished[0]:
			return
		finished[0] = true
		if overlay.location_confirmed.is_connected(on_confirm):
			overlay.location_confirmed.disconnect(on_confirm)
		if overlay.cancelled.is_connected(on_cancel):
			overlay.cancelled.disconnect(on_cancel)
		if event_runner != null:
			event_runner.notify_teleport_finished()
	overlay.location_confirmed.connect(on_confirm)
	overlay.cancelled.connect(on_cancel)
	overlay.open_with_locations(locs)


func _execute_transfer(config: Dictionary) -> void:
	_is_transferring = true
	_held_pad_dir = -1

	var target_map_id := str(config.get("map_id", "")).strip_edges()
	var target_x := int(config.get("target_x", 0))
	var target_y := int(config.get("target_y", 0))
	var target_dir := int(config.get("direction", -1))
	var fade_type := clampi(int(config.get("fade_type", 0)), 0, 3)

	var current_id := _map_data.map_id if _map_data != null else ""
	var is_same_map := target_map_id.is_empty() or target_map_id == current_id
	var player := map_view.get_player_node()
	var kept_dir := player.direction if player != null else MapEventData.Direction.DOWN
	var next_dir := kept_dir if target_dir < 0 else clampi(target_dir, 0, 3)

	var apply_move := func() -> void:
		if not is_same_map:
			_load_map_and_tileset(target_map_id)
			_apply_map_bgm_on_enter(_map_data)
			if _runtime_session != null:
				_runtime_session.encounter_step_counter = 0
		var p := map_view.get_player_node()
		if p != null and _map_data != null:
			var cx := clampi(target_x, 0, maxi(0, _map_data.width - 1))
			var cy := clampi(target_y, 0, maxi(0, _map_data.height - 1))
			var chip := map_view.resolve_default_player_walk_graphic(_runtime_session)
			p.setup_character(Vector2i(cx, cy), chip, next_dir, false, true, null)
		_refresh_after_state_change()
		_sync_camera_immediately()

	match fade_type:
		0, 1: # 0:黒フェード / 1:白フェード
			var base_col := Color(1.0, 1.0, 1.0, 0.0) if fade_type == 1 else Color(0.0, 0.0, 0.0, 0.0)
			if _fade_rect != null:
				_fade_rect.color = base_col
				_fade_rect.visible = true
				var tw_out := create_tween()
				tw_out.tween_property(_fade_rect, "color:a", 1.0, 0.22)
				await tw_out.finished
			apply_move.call()
			if _fade_rect != null:
				var tw_in := create_tween()
				tw_in.tween_property(_fade_rect, "color:a", 0.0, 0.22)
				await tw_in.finished
				_fade_rect.visible = false
		2: # クロスフェード切り替え
			var snapshot_tex: Texture2D = null
			var vp := get_viewport()
			if vp != null and vp.get_texture() != null:
				var img := vp.get_texture().get_image()
				if img != null and not img.is_empty():
					snapshot_tex = ImageTexture.create_from_image(img)
			if snapshot_tex != null and _crossfade_rect != null:
				_crossfade_rect.texture = snapshot_tex
				_crossfade_rect.modulate = Color(1.0, 1.0, 1.0, 1.0)
				_crossfade_rect.visible = true
				apply_move.call()
				var tw_cf := create_tween()
				tw_cf.tween_property(_crossfade_rect, "modulate:a", 0.0, 0.35)
				await tw_cf.finished
				_crossfade_rect.visible = false
				_crossfade_rect.texture = null
			else:
				apply_move.call()
		_: # 3: 瞬間切り替え
			apply_move.call()

	_is_transferring = false
	if event_runner != null:
		event_runner.notify_transfer_finished()


func _open_map_menu() -> void:
	if _is_map_input_locked() or map_menu == null:
		return
	if _runtime_session != null and _runtime_session.menu_disabled:
		return
	_open_map_menu_internal()


func _open_map_menu_from_event() -> void:
	if _is_menu_open or map_menu == null:
		return
	_open_map_menu_internal()


func _open_save_menu_from_event() -> void:
	if _is_menu_open or map_menu == null:
		return
	_open_map_menu_internal(true)


func _on_event_erase_requested(event_scope_key: String) -> void:
	if map_view != null:
		map_view.erase_event_by_scope_key(event_scope_key)


func _open_map_menu_internal(open_save_directly: bool = false) -> void:
	_held_pad_dir = -1
	_is_menu_open = true
	_menu_opened_for_save = open_save_directly
	var player := map_view.get_player_node()
	var pos := player.grid_pos if player != null else (_map_data.player_start_pos if _map_data != null else Vector2i.ZERO)
	var dir := player.direction if player != null else MapEventData.Direction.DOWN
	var chip := player.get_charachip_path() if player != null else ""
	var ctx := {
		"map_id": _map_data.map_id if _map_data != null else "prototype_map",
		"map_name": _map_data.map_name if _map_data != null else "マップ",
		"player_x": pos.x,
		"player_y": pos.y,
		"player_dir": dir,
		"player_charachip": chip,
		"playing_bgm_id": AudioManager.get_current_bgm_id(),
		"playing_bgs_id": AudioManager.get_current_bgs_id(),
	}
	if open_save_directly and map_menu.has_method("open_save_menu"):
		map_menu.open_save_menu(_runtime_session, ctx)
	else:
		map_menu.open_menu(_runtime_session, ctx)


func _on_map_menu_closed() -> void:
	var closed_save := _menu_opened_for_save
	_is_menu_open = false
	_menu_opened_for_save = false
	_held_pad_dir = -1
	_refresh_after_state_change()
	if event_runner != null and event_runner.is_running():
		if closed_save:
			event_runner.notify_save_closed()
		else:
			event_runner.notify_menu_closed()


func _on_map_menu_common_event_requested(common_event_ids: PackedStringArray) -> void:
	if common_event_ids.is_empty() or event_runner == null or _runtime_session == null:
		return
	# マップイベント以外（メニューのスキル・アイテム・装備使用）からの呼び出しのため event_scope_key は空文字とする
	if event_runner.is_running():
		# イベントコマンド「メニューの呼び出し」経由でメニューが開かれていた場合は終了待ち後に実行
		call_deferred("_run_deferred_menu_common_events", common_event_ids)
		return
	event_runner.run_common_events(common_event_ids, _runtime_session, "")


func _run_deferred_menu_common_events(common_event_ids: PackedStringArray) -> void:
	if event_runner == null or _runtime_session == null:
		return
	if event_runner.is_running():
		await event_runner.event_finished
	event_runner.run_common_events(common_event_ids, _runtime_session, "")


func _open_map_shop(config: Dictionary) -> void:
	if map_shop == null:
		if event_runner != null:
			event_runner.notify_shop_closed()
		return
	_held_pad_dir = -1
	_is_shop_open = true
	map_shop.open_shop(_runtime_session, config)


func _on_map_shop_closed() -> void:
	_is_shop_open = false
	_held_pad_dir = -1
	_refresh_after_state_change()
	if event_runner != null and event_runner.is_running():
		event_runner.notify_shop_closed()


func _resolve_effective_battle_background_id(battle_config: Dictionary) -> String:
	# 優先順位1: イベントコマンド「バトルの実行」で「なし」または特定の「戦闘背景DB」が指定されている場合は最優先
	var mode := str(battle_config.get("battle_background_mode", "map")).strip_edges().to_lower()
	if mode == "none":
		return ""
	if mode == "db":
		return str(battle_config.get("battle_background_id", "")).strip_edges()

	# 優先順位2: 「マップの戦闘背景」（および通常エンカウント時）
	# 2-1. イベントコマンド「戦闘背景の変更」で上書きされている場合
	if _runtime_session != null:
		var override_id := _runtime_session.current_battle_background_override_id.strip_edges()
		if override_id == BattleBackgroundHelper.NONE_BG_ID:
			return ""
		if not override_id.is_empty():
			return override_id

	# 2-2. プレイヤー足元タイルの背景タグ（マップ設定 > タイルセット設定） -> 2-3. マップ全体の戦闘背景
	if _map_data != null:
		var player := map_view.get_player_node() if map_view != null else null
		var pos := player.grid_pos if player != null else _map_data.player_start_pos
		return _map_data.resolve_map_battle_background_id(pos, _tileset_data)
	return ""


func _start_event_battle(
		enemy_ids: PackedStringArray,
		can_escape: bool,
		continue_on_lose: bool,
		audio_config: Dictionary = {}) -> void:
	if event_battle == null or not event_battle.has_method("start_event_battle"):
		if event_runner != null:
			event_runner.notify_battle_finished("win")
		return
	_held_pad_dir = -1
	_is_battle_open = true
	_is_encounter_battle = false
	_event_battle_continue_on_lose = continue_on_lose
	_pre_battle_bgm_snapshot = AudioManager.capture_bgm_state()
	var resolved_cfg := audio_config.duplicate(true)
	resolved_cfg["resolved_battle_background_id"] = _resolve_effective_battle_background_id(resolved_cfg)
	event_battle.start_event_battle(_runtime_session, enemy_ids, can_escape, continue_on_lose, resolved_cfg)


func _start_encounter_battle(
		enemy_ids: PackedStringArray,
		max_enemy_count: int = 10,
		escape_success_rate: float = 1.0,
		escape_affected_by_enemy_level: bool = false,
		troop_id: String = "",
		enemy_slot_indices: PackedInt32Array = PackedInt32Array(),
		enemy_level_override_fixed: PackedInt32Array = PackedInt32Array(),
		enemy_level_override_var_keys: PackedStringArray = PackedStringArray()) -> void:
	if event_battle == null or not event_battle.has_method("start_event_battle"):
		return
	_held_pad_dir = -1
	_is_battle_open = true
	_is_encounter_battle = true
	_event_battle_continue_on_lose = false
	_pre_battle_bgm_snapshot = AudioManager.capture_bgm_state()
	var audio_cfg := {
		"troop_id": troop_id,
		"enemy_slot_indices": enemy_slot_indices,
		"enemy_level_override_fixed": enemy_level_override_fixed,
		"enemy_level_override_var_keys": enemy_level_override_var_keys,
		"max_enemy_count": max_enemy_count,
		"escape_success_rate": escape_success_rate,
		"escape_affected_by_enemy_level": escape_affected_by_enemy_level,
		"preemptive_mode": "random",
	}
	if _runtime_session != null:
		audio_cfg = {
			"troop_id": troop_id,
			"enemy_slot_indices": enemy_slot_indices,
			"enemy_level_override_fixed": enemy_level_override_fixed,
			"enemy_level_override_var_keys": enemy_level_override_var_keys,
			"battle_bgm_id": _runtime_session.current_battle_bgm_id,
			"victory_me_id": _runtime_session.current_victory_me_id,
			"victory_bgm_id": _runtime_session.current_victory_bgm_id,
			"max_enemy_count": max_enemy_count,
			"escape_success_rate": escape_success_rate,
			"escape_affected_by_enemy_level": escape_affected_by_enemy_level,
			"preemptive_mode": "random",
		}
	if _runtime_session != null and not troop_id.is_empty() and _runtime_session.enemy_troop_db != null:
		var enc_troop: EnemyTroopData = _runtime_session.enemy_troop_db.get_troop_by_id(troop_id)
		if enc_troop != null:
			audio_cfg["victory_condition"] = enc_troop.victory_condition
			audio_cfg["victory_target_slot_indices"] = enc_troop.victory_target_slot_indices
			audio_cfg["turn_limit_result"] = enc_troop.turn_limit_result
			audio_cfg["turn_limit_turns"] = enc_troop.turn_limit_turns
	audio_cfg["resolved_battle_background_id"] = _resolve_effective_battle_background_id({ "battle_background_mode": "map" })
	event_battle.start_event_battle(_runtime_session, enemy_ids, true, false, audio_cfg)


func _on_event_battle_finished(outcome: String) -> void:
	var was_encounter := _is_encounter_battle
	var was_cont_lose := _event_battle_continue_on_lose
	_is_battle_open = false
	_is_encounter_battle = false
	_event_battle_continue_on_lose = false
	_held_pad_dir = -1

	var is_defeat_or_draw := (outcome == "lose" or outcome == "draw")
	var will_gameover := is_defeat_or_draw and (was_encounter or not was_cont_lose)
	if not will_gameover:
		var bgm_db: AudioDatabase = _runtime_session.bgm_db if _runtime_session != null else null
		AudioManager.restore_bgm_state(_pre_battle_bgm_snapshot, bgm_db)
	_pre_battle_bgm_snapshot = {}

	if was_encounter:
		if is_defeat_or_draw and event_runner != null:
			event_runner.show_game_over_and_return_to_title({ "title_text": "GAMEOVER" }, _runtime_session)
		else:
			_refresh_after_state_change()
		return
	if event_runner != null and event_runner.is_running():
		event_runner.notify_battle_finished(outcome)


func _return_to_game_title() -> void:
	if _is_returning_to_title:
		return
	_is_returning_to_title = true
	_held_pad_dir = -1
	var tree := get_tree()
	if tree != null:
		tree.change_scene_to_file.call_deferred(GAME_TITLE_SCENE_PATH)


func _on_save_loaded(map_ctx: Dictionary) -> void:
	var saved_map_id := str(map_ctx.get("map_id", "")).strip_edges()
	if not saved_map_id.is_empty() and (_map_data == null or _map_data.map_id != saved_map_id):
		_load_map_and_tileset(saved_map_id)

	var player := map_view.get_player_node()
	if player != null:
		var px := int(map_ctx.get("player_x", player.grid_pos.x))
		var py := int(map_ctx.get("player_y", player.grid_pos.y))
		var pdir := int(map_ctx.get("player_dir", player.direction))
		var pchip := map_view.resolve_default_player_walk_graphic(_runtime_session)
		if pchip.is_empty():
			pchip = str(map_ctx.get("player_charachip", ""))
		if _map_data != null:
			px = clampi(px, 0, maxi(0, _map_data.width - 1))
			py = clampi(py, 0, maxi(0, _map_data.height - 1))
		player.setup_character(Vector2i(px, py), pchip, pdir, false, true, null)
		_refresh_after_state_change()
		_sync_camera_immediately()

	var saved_bgm_id := str(map_ctx.get("playing_bgm_id", "")).strip_edges()
	var saved_bgs_id := str(map_ctx.get("playing_bgs_id", "")).strip_edges()
	var bgm_db: AudioDatabase = _runtime_session.bgm_db if _runtime_session != null else null
	var bgs_db: AudioDatabase = _runtime_session.bgs_db if _runtime_session != null else null
	if saved_bgm_id.is_empty():
		AudioManager.stop_bgm()
	else:
		AudioManager.play_bgm(saved_bgm_id, true, bgm_db)
	if saved_bgs_id.is_empty():
		AudioManager.stop_bgs()
	else:
		AudioManager.play_bgs(saved_bgs_id, true, bgs_db)


func _apply_map_bgm_on_enter(m_data: MapData) -> void:
	if m_data == null:
		return
	var target_bgm := m_data.bgm_id.strip_edges()
	if target_bgm.is_empty():
		return
	if target_bgm == AudioManager.NONE_AUDIO_ID:
		AudioManager.stop_bgm()
		return
	var bgm_db: AudioDatabase = _runtime_session.bgm_db if _runtime_session != null else null
	AudioManager.play_bgm(target_bgm, false, bgm_db)


func _sync_camera_immediately() -> void:
	var player := map_view.get_player_node()
	if player == null or _map_data == null:
		return
	var ts := _tileset_data.tile_size if _tileset_data != null else 32
	var center := player.position + Vector2(ts * 0.5, ts * 0.5)
	camera.position = center


func _update_status_label() -> void:
	if status_label == null or _map_data == null:
		return
	# プレイヤー用ランタイムビルド時はマップ名のみを表示（マップサイズ・座標・ズーム・操作案内を非表示）
	if BuildMode.is_player_runtime_build():
		status_label.text = _map_data.map_name
		return
	var player := map_view.get_player_node()
	var pos := player.grid_pos if player != null else _map_data.player_start_pos
	status_label.text = "%s (%dx%d) | 位置: (%d, %d) | ズーム: 150%% | 移動: 矢印/WASD | 調べる: Enter | メニュー: Esc/X" % [
		_map_data.map_name,
		_map_data.width,
		_map_data.height,
		pos.x,
		pos.y,
	]
