extends Node2D

## マッププロトタイプテストシーン（プレイ用フィールドシーン）。
## 複数マップ切替・場所移動演出・固定歩数エンカウント・エンカウント減少率連携・
## バトラーDB歩行画像連携・イベント4種トリガー＆出現条件・文章表示拡張・
## システム禁止フラグ・共通ゲームオーバー画面を統合管理する。

const GAME_TITLE_SCENE_PATH := "res://core/scenes/title/game_title_scene.tscn"
const MAP_ZOOM := Vector2(1.5, 1.5) # 150% ズーム仕様
const _ScreenTransitionHelper := preload("res://core/scripts/common/screen_transition_helper.gd")
const _ScreenTransitionOverlay := preload("res://core/scripts/common/screen_transition_overlay.gd")

@onready var ui_layer: CanvasLayer = $UILayer
@onready var map_view: MapViewNode = $MapViewNode
@onready var camera: Camera2D = $Camera2D
@onready var top_bar_margin: MarginContainer = $UILayer/TopBar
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
var _map_scroll_offset: Vector2 = Vector2.ZERO
var _map_scroll_tween: Tween = null
var _map_scroll_waiting: bool = false
var _is_message_open: bool = false
var _is_menu_open: bool = false
var _menu_opened_for_save: bool = false
var _menu_opened_for_job: bool = false
var _timer_panel: PanelContainer = null
var _timer_label: Label = null
var _is_shop_open: bool = false
var _is_battle_open: bool = false
var _is_encounter_battle: bool = false
var _event_battle_continue_on_lose: bool = false
var _pre_battle_bgm_snapshot: Dictionary = {}
var _is_transferring: bool = false
var _pending_auto_save: bool = false
var _is_vehicle_transitioning: bool = false
var _pending_vehicle_step_mode: String = "" # "board_ship" | "disembark_ship" | ""
var _pending_vehicle_from_event: bool = false
const _PartyFormationOverlay := preload("res://core/scripts/map/party_formation_overlay.gd")
const _BankOverlay := preload("res://core/scripts/map/bank_overlay.gd")
const _ItemStorageOverlay := preload("res://core/scripts/map/item_storage_overlay.gd")

var _teleport_overlay: TeleportSelectOverlay = null
var _party_formation_overlay: Control = null
var _encyclopedia_overlay: EncyclopediaOverlay = null
var _name_input_overlay: NameInputOverlay = null
var _forged_equipment_overlay: ForgedEquipmentOverlay = null
var _bank_overlay: Control = null
var _item_storage_overlay: Control = null
var _is_returning_to_title: bool = false
var _runtime_session: MapRuntimeSession = null

# 場所移動・バトル開始トランジション・天候・画面演出用ノード
var _transition_overlay: _ScreenTransitionOverlay = null
var _weather_layer: MapWeatherLayer = null
var _picture_manager: PictureManager = null
var _map_light_rect: ColorRect = null
var _map_light_mat: ShaderMaterial = null
var _recollection_rect: ColorRect = null
var _recollection_mat: ShaderMaterial = null
var _recollection_copy: BackBufferCopy = null
var _screen_tone_copy: BackBufferCopy = null
var _letterbox_root: Control = null
var _letterbox_top: ColorRect = null
var _letterbox_bottom: ColorRect = null
var _quick_notice_panel: PanelContainer = null
var _quick_notice_top_label: Label = null
var _quick_notice_main_label: Label = null
var _quick_notice_tween: Tween = null
var _event_animation_layer: CanvasLayer = null
var _event_animation_player: BattleAnimationPlayer = null
var _event_anim_set_db: AnimationSetDatabase = null
var _event_anim_part_db: AnimationPartDatabase = null
var _event_anim_se_db: AudioDatabase = null
var _screen_tone_rect: ColorRect = null
var _screen_tone_mat: ShaderMaterial = null
var _screen_flash_rect: ColorRect = null
var _event_fade_overlay: _ScreenTransitionOverlay = null
var _screen_effect_wait_count: int = 0
# 色変更補間状態
var _tone_current: Vector4 = Vector4.ZERO # x=R, y=G, z=B (-255..255), w=Gray (0..255)
var _tone_start: Vector4 = Vector4.ZERO
var _tone_target: Vector4 = Vector4.ZERO
var _tone_dur_frames: float = 0.0
var _tone_elapsed_frames: float = 0.0
var _tone_active: bool = false
var _tone_notify_wait: bool = false
# フラッシュ状態
var _flash_color: Color = Color.WHITE
var _flash_start_alpha: float = 0.0
var _flash_dur_frames: float = 0.0
var _flash_elapsed_frames: float = 0.0
var _flash_active: bool = false
var _flash_notify_wait: bool = false
# フェードアウト／イン状態
var _ev_fade_is_fade_in: bool = false
var _ev_fade_transition_type: int = _ScreenTransitionHelper.TransitionType.SIMPLE_SWITCH
var _ev_fade_color: Color = Color.BLACK
var _ev_fade_dur_frames: float = 0.0
var _ev_fade_elapsed_frames: float = 0.0
var _ev_fade_active: bool = false
var _ev_fade_notify_wait: bool = false
# シェイク状態
var _shake_power: float = 0.0
var _shake_speed: float = 0.0
var _shake_dur_frames: float = 0.0
var _shake_elapsed_frames: float = 0.0
var _shake_offset: Vector2 = Vector2.ZERO
var _shake_active: bool = false
var _shake_notify_wait: bool = false
# 回想シーン演出状態
var _recollection_current: float = 0.0
var _recollection_start: float = 0.0
var _recollection_target: float = 0.0
var _recollection_dur_frames: float = 0.0
var _recollection_elapsed_frames: float = 0.0
var _recollection_active: bool = false
var _recollection_notify_wait: bool = false
# 上下黒帯演出状態
var _letterbox_current: float = 0.0
var _letterbox_start: float = 0.0
var _letterbox_target: float = 0.0
var _letterbox_dur_frames: float = 0.0
var _letterbox_elapsed_frames: float = 0.0
var _letterbox_active: bool = false
var _letterbox_notify_wait: bool = false
var _map_name_tween: Tween = null
var _last_displayed_map_name: String = ""
var _default_message_panel_style: StyleBox = null
var _message_face_panel: PanelContainer = null
var _message_face_rect: TextureRect = null
var _message_pause_sign: Control = null


func _ready() -> void:
	preload("res://core/scripts/common/display_window_helper.gd").apply_game_window_mode(get_tree())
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
		event_runner.set_map_view_ref(map_view)
		event_runner.event_started.connect(func() -> void:
			_held_pad_dir = -1
		)
		event_runner.event_finished.connect(func() -> void:
			_held_pad_dir = -1
			_refresh_after_state_change()
			_try_flush_pending_auto_save()
		)
		event_runner.auto_save_requested.connect(func() -> void:
			_execute_auto_save(true)
		)
		event_runner.state_command_applied.connect(_on_event_state_command_applied)
		event_runner.message_requested.connect(_open_message)
		event_runner.message_hidden.connect(_close_message)
		event_runner.shop_requested.connect(_open_map_shop)
		event_runner.bank_requested.connect(_on_event_bank_requested)
		event_runner.item_storage_requested.connect(_on_event_item_storage_requested)
		event_runner.menu_requested.connect(_open_map_menu_from_event)
		event_runner.save_requested.connect(_open_save_menu_from_event)
		event_runner.erase_event_requested.connect(_on_event_erase_requested)
		event_runner.change_tileset_requested.connect(_on_event_change_tileset_requested)
		event_runner.get_location_info_requested.connect(_on_event_get_location_info_requested)
		event_runner.set_event_location_requested.connect(_on_event_set_event_location_requested)
		event_runner.set_move_route_requested.connect(_on_event_set_move_route_requested)
		event_runner.gather_followers_requested.connect(_on_event_gather_followers_requested)
		event_runner.scroll_map_requested.connect(_on_event_scroll_map_requested)
		event_runner.change_panorama_requested.connect(_on_event_change_panorama_requested)
		event_runner.change_fog_requested.connect(_on_event_change_fog_requested)
		event_runner.set_weather_requested.connect(_on_event_set_weather_requested)
		event_runner.fadeout_screen_requested.connect(_on_event_fadeout_screen_requested)
		event_runner.fadein_screen_requested.connect(_on_event_fadein_screen_requested)
		event_runner.tint_screen_requested.connect(_on_event_tint_screen_requested)
		event_runner.flash_screen_requested.connect(_on_event_flash_screen_requested)
		event_runner.shake_screen_requested.connect(_on_event_shake_screen_requested)
		event_runner.show_picture_requested.connect(_on_event_show_picture_requested)
		event_runner.move_picture_requested.connect(_on_event_move_picture_requested)
		event_runner.rotate_picture_requested.connect(_on_event_rotate_picture_requested)
		event_runner.tint_picture_requested.connect(_on_event_tint_picture_requested)
		event_runner.erase_picture_requested.connect(_on_event_erase_picture_requested)
		event_runner.enable_picture_mask_requested.connect(_on_event_enable_picture_mask_requested)
		event_runner.show_mask_requested.connect(_on_event_show_mask_requested)
		event_runner.clear_mask_requested.connect(_on_event_clear_mask_requested)
		event_runner.play_map_bgm_requested.connect(_on_event_play_map_bgm_requested)
		event_runner.quick_notice_requested.connect(_on_event_quick_notice_requested)
		event_runner.recollection_effect_requested.connect(_on_event_recollection_effect_requested)
		event_runner.letterbox_effect_requested.connect(_on_event_letterbox_effect_requested)
		event_runner.map_light_changed.connect(_on_event_map_light_changed)
		event_runner.show_animation_requested.connect(_on_event_show_animation_requested)
		event_runner.battle_requested.connect(_start_event_battle)
		event_runner.battle_with_audio_requested.connect(_start_event_battle)
		event_runner.transfer_requested.connect(_on_transfer_requested)
		event_runner.vehicle_boarding_requested.connect(_on_event_vehicle_boarding_requested)
		event_runner.teleport_requested.connect(_on_event_teleport_requested)
		event_runner.party_formation_requested.connect(_on_event_party_formation_requested)
		event_runner.job_screen_requested.connect(_open_job_menu_from_event)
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

	if map_view != null and not map_view.move_route_finished.is_connected(_on_map_view_move_route_finished):
		map_view.move_route_finished.connect(_on_map_view_move_route_finished)

	# タイトル画面から「ロードゲーム」で遷移してきた場合は保存マップ・座標・向きを即復元
	var pending_ctx := GameSessionManager.consume_pending_load_map_context()
	var loaded_from_save := not pending_ctx.is_empty()
	var start_map_id := str(pending_ctx.get("map_id", "")) if loaded_from_save else (_runtime_session.current_map_id if _runtime_session != null else "")
	_load_map_and_tileset(start_map_id)

	if loaded_from_save:
		_on_save_loaded(pending_ctx)
	else:
		_apply_map_bgm_on_enter(_map_data)
		_apply_map_bgs_on_enter(_map_data)
		if _weather_layer != null and _runtime_session != null:
			_weather_layer.apply_weather_state(_runtime_session.get_weather_state())
		_apply_map_weather_on_enter(_map_data)
		_restore_screen_effects_from_session()

	_setup_charachip_selector()
	_refresh_after_state_change(true)
	_sync_camera_immediately()

	# ニューゲーム開始時のみ、システムDBに設定された「ゲーム開始時自動実行イベント」を実行する
	if not loaded_from_save and _runtime_session != null and not _runtime_session.has_run_game_start_event:
		call_deferred("_run_game_start_event_if_needed")


func _setup_transition_overlays() -> void:
	if ui_layer == null:
		return
	# 天候レイヤーはフォグの前面、ウィンドウUIの背面に配置する
	_weather_layer = MapWeatherLayer.new()
	_weather_layer.name = "WeatherLayer"
	_weather_layer.weather_transition_finished.connect(_on_weather_transition_finished)
	ui_layer.add_child(_weather_layer)
	ui_layer.move_child(_weather_layer, 0)
	_setup_screen_effect_overlays()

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

	_setup_quick_notice_overlay()

	_transition_overlay = _ScreenTransitionOverlay.new(true)
	_transition_overlay.name = "ScreenTransitionOverlay"
	ui_layer.add_child(_transition_overlay)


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
	var prev_map_id := ""
	if _runtime_session != null:
		prev_map_id = _runtime_session.current_map_id.strip_edges()
		if not prev_map_id.is_empty() and prev_map_id != _map_data.map_id:
			_runtime_session.clear_tileset_id_override()
			_runtime_session.clear_backdrop_overrides()
		_runtime_session.current_map_id = _map_data.map_id
	_map_scroll_offset = Vector2.ZERO
	_cancel_map_scroll_tween(true)

	var tileset_db := DatabaseStorage.load_tileset_database()
	_tileset_data = _resolve_tileset_for_current_map(tileset_db)

	# プレイ画面では共通透明チップ (-2/-3) を透明のまま表示する
	map_view.show_editor_special_tiles = false
	map_view.is_editor_preview = false
	map_view.load_map(_map_data, _tileset_data, false)
	map_view.sync_backdrop_from_map_and_session(_runtime_session)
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
		or _is_vehicle_transitioning
		or _is_returning_to_title
		or (_party_formation_overlay != null and _party_formation_overlay.visible)
		or (_bank_overlay != null and _bank_overlay.visible)
		or (_item_storage_overlay != null and _item_storage_overlay.visible)
		or (event_runner != null and event_runner.is_running())
	)


func _refresh_after_state_change(is_map_changed: bool = false) -> void:
	if _is_returning_to_title or not is_inside_tree():
		return
	if map_view != null and _map_data != null:
		map_view.refresh_event_pages(_runtime_session, _map_data.map_id)
		map_view.sync_followers_from_session(_runtime_session, false)
		map_view.sync_vehicles_from_session(_runtime_session)
	_sync_player_walk_graphic_from_party()
	_sync_menu_restriction_ui()
	_refresh_map_name_window(is_map_changed)
	_update_timer_ui()


func _on_event_state_command_applied(cmd_type: String) -> void:
	if _is_returning_to_title or not is_inside_tree():
		return
	match cmd_type:
		MapEventCommand.TYPE_CHANGE_FOLLOWERS, MapEventCommand.TYPE_CHANGE_TRANSPARENCY, MapEventCommand.TYPE_CHANGE_PARTY:
			if map_view != null:
				map_view.sync_followers_from_session(_runtime_session, false)
				map_view.sync_vehicles_from_session(_runtime_session)
			_sync_player_walk_graphic_from_party()
		MapEventCommand.TYPE_SET_VEHICLE_LOCATION:
			if map_view != null:
				var was_vehicle := map_view.get_active_vehicle_type()
				var now_vehicle := _runtime_session.current_vehicle if _runtime_session != null else MapRuntimeSession.VEHICLE_NONE
				map_view.sync_vehicles_from_session(_runtime_session)
				if was_vehicle != now_vehicle:
					map_view.sync_followers_from_session(_runtime_session, true)
			_sync_player_walk_graphic_from_party()
		MapEventCommand.TYPE_CHANGE_MAP_NAME_DISPLAY:
			_refresh_map_name_window(false)
		MapEventCommand.TYPE_CHANGE_MENU_ACCESS:
			_sync_menu_restriction_ui()
		MapEventCommand.TYPE_CHANGE_WINDOW_SKIN:
			if get_tree() != null and get_tree().root != null:
				WindowSkinHelper.refresh_window_skins_in_tree(get_tree().root)
		MapEventCommand.TYPE_CHANGE_ACTOR_GRAPHIC:
			if map_view != null:
				map_view.sync_followers_from_session(_runtime_session, false)
			_sync_player_walk_graphic_from_party()
		MapEventCommand.TYPE_CHANGE_VEHICLE_GRAPHIC:
			if map_view != null:
				map_view.sync_vehicles_from_session(_runtime_session)
			_sync_player_walk_graphic_from_party()
		MapEventCommand.TYPE_CONTROL_TIMER:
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
	if _bank_overlay != null and _bank_overlay.visible:
		return
	if _item_storage_overlay != null and _item_storage_overlay.visible:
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
		if _weather_layer != null and _weather_layer.is_transitioning():
			_runtime_session.set_weather_state(_weather_layer.get_weather_state())
		_update_timer_ui()
	_update_screen_effects(delta)
	if map_view != null and not (_is_menu_open or _is_shop_open or _is_battle_open or _is_transferring or (_bank_overlay != null and _bank_overlay.visible) or (_item_storage_overlay != null and _item_storage_overlay.visible)):
		map_view.tick_move_routes(delta, _runtime_session)

	if _is_map_input_locked():
		_sync_camera_immediately()
		return

	# 自動実行イベントが条件成立していれば即座に起動
	if _try_trigger_autorun_event():
		_sync_camera_immediately()
		return

	var player := map_view.get_player_node()
	if player != null and not player.is_moving and not map_view.has_active_move_route(player):
		var req_dir := _read_input_direction()
		if req_dir >= 0:
			var moved := map_view.try_move_character(player, req_dir)
			if not moved:
				# 移動先マスに「プレイヤーから接触」「イベントから接触」のイベントがいれば起動
				var raw_front := player.grid_pos + MapCharacterNode.dir_to_vec(req_dir)
				var front_pos := _map_data.wrap_pos(raw_front) if _map_data != null else raw_front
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
		if ev_node.is_moving or map_view.has_active_move_route(ev_node):
			continue
		var remain: float = float(_event_move_timers.get(ev_node, 1.0)) - delta
		if remain <= 0.0:
			var rand_dir := randi() % 4
			var ev_moved := map_view.try_move_character(ev_node, rand_dir)
			var freq := ev_node.get_effective_move_frequency()
			var wait_base := MapEventPageData.move_frequency_to_wait_sec(freq)
			_event_move_timers[ev_node] = 0.0 if wait_base <= 0.0 else wait_base * randf_range(0.8, 1.2)
			if not ev_moved and player != null and ev_node.get_effective_trigger() == MapEventPageData.Trigger.EVENT_TOUCH:
				var raw_ev_next := ev_node.grid_pos + MapCharacterNode.dir_to_vec(rand_dir)
				var next_ev_pos := _map_data.wrap_pos(raw_ev_next) if _map_data != null else raw_ev_next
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
	var resolved_path := map_view.resolve_effective_player_walk_graphic(_runtime_session)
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
		var diff := _map_data.shortest_delta(ev_node.grid_pos, player.grid_pos) if _map_data != null else (player.grid_pos - ev_node.grid_pos)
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
		# 乗り物の乗降に伴う1マス移動の完了ハンドリング
		if _is_vehicle_transitioning:
			var step_mode := _pending_vehicle_step_mode
			var from_ev := _pending_vehicle_from_event
			_is_vehicle_transitioning = false
			_pending_vehicle_step_mode = ""
			_pending_vehicle_from_event = false
			if step_mode == "board_ship":
				if _runtime_session != null and _map_data != null:
					_runtime_session.current_vehicle = MapRuntimeSession.VEHICLE_SHIP
					_runtime_session.sync_boarded_vehicle_position(_map_data.map_id, character.grid_pos, character.direction)
				map_view.sync_vehicles_from_session(_runtime_session)
				_sync_player_walk_graphic_from_party()
			elif step_mode == "disembark_ship":
				map_view.sync_vehicles_from_session(_runtime_session)
				map_view.sync_followers_from_session(_runtime_session, true)
				_sync_player_walk_graphic_from_party()
			_update_status_label()
			if from_ev and event_runner != null:
				event_runner.notify_vehicle_boarding_finished()
			return

		if _runtime_session != null:
			_runtime_session.on_player_map_step()
			if _map_data != null and _runtime_session.current_vehicle != MapRuntimeSession.VEHICLE_NONE:
				_runtime_session.sync_boarded_vehicle_position(_map_data.map_id, character.grid_pos, character.direction)
		_update_status_label()

		var is_airship := (_runtime_session != null and _runtime_session.current_vehicle == MapRuntimeSession.VEHICLE_AIRSHIP)

		# 1. 足元の接触イベント（すり抜け可能イベント等）を最優先判定（飛行船飛行中は地上イベントをスキップ）
		if not is_airship and not _is_map_input_locked():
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
		if not _is_map_input_locked() and not map_view.has_active_move_route(character):
			var req_dir := _read_input_direction()
			if req_dir >= 0:
				map_view.try_move_character(character, req_dir)
	else:
		# イベント移動完了時にプレイヤーと接触（同マス）していれば「イベントから接触」起動
		var is_airship := (_runtime_session != null and _runtime_session.current_vehicle == MapRuntimeSession.VEHICLE_AIRSHIP)
		if not is_airship and not _is_map_input_locked() and character.is_active_on_map and character.get_effective_trigger() == MapEventPageData.Trigger.EVENT_TOUCH:
			var player := map_view.get_player_node()
			if player != null and character.occupies_pos(player.grid_pos):
				_trigger_event_node(character, player, false)


## 固定歩数カウント方式によるエンカウント判定（エンカウント禁止フラグ・飛行船乗船中・減少率・リージョン指定を考慮）
func _try_trigger_step_encounter() -> bool:
	if _runtime_session == null or _map_data == null:
		return false
	# 飛行船に乗船中はエンカウントしない（徒歩・海上船の挙動は変更しない）
	if _runtime_session.current_vehicle == MapRuntimeSession.VEHICLE_AIRSHIP:
		return false
	var player := map_view.get_player_node() if map_view != null else null
	var cur_region := _map_data.get_region(player.grid_pos) if player != null else MapData.REGION_EMPTY
	if _runtime_session.encounter_disabled or not _map_data.has_encounters_for_region(cur_region):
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
	var troop_id := _map_data.roll_encounter_troop_id(cur_region)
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

	# 乗り物に乗船中の処理
	if _runtime_session != null and _runtime_session.current_vehicle != MapRuntimeSession.VEHICLE_NONE:
		if _runtime_session.current_vehicle == MapRuntimeSession.VEHICLE_SHIP:
			# 海上船時: 目の前に決定キーイベントがあれば優先して起動
			var ship_ev := map_view.get_interactable_event(player.grid_pos, player.direction)
			if ship_ev != null and ship_ev.event_data != null:
				_trigger_event_node(ship_ev, player, true)
				return
			# 目の前1マスが着陸可なら降船
			var raw_land := player.grid_pos + MapCharacterNode.dir_to_vec(player.direction)
			var land_pos := _map_data.wrap_pos(raw_land) if _map_data != null else raw_land
			if map_view.can_vehicle_disembark_to(MapRuntimeSession.VEHICLE_SHIP, land_pos):
				_start_disembark_ship(land_pos, false)
			return
		elif _runtime_session.current_vehicle == MapRuntimeSession.VEHICLE_AIRSHIP:
			# 飛行船時: 足元タイルが着陸可ならその場で降船
			if map_view.can_vehicle_disembark_to(MapRuntimeSession.VEHICLE_AIRSHIP, player.grid_pos):
				_disembark_airship_immediately()
			return

	# 徒歩時: 1) 通常イベント判定を優先
	var ev_node := map_view.get_interactable_event(player.grid_pos, player.direction)
	if ev_node != null and ev_node.event_data != null:
		_trigger_event_node(ev_node, player, true)
		return

	# 徒歩時: 2) 飛行船（同座標で決定ボタン）または海上船（目の前1マスで決定ボタン）へ乗船
	if _runtime_session != null and _map_data != null:
		var mid := _map_data.map_id
		if _runtime_session.is_vehicle_placed_on_map(MapRuntimeSession.VEHICLE_AIRSHIP, mid):
			if _runtime_session.get_vehicle_pos(MapRuntimeSession.VEHICLE_AIRSHIP) == player.grid_pos:
				_board_airship_immediately()
				return
		if _runtime_session.is_vehicle_placed_on_map(MapRuntimeSession.VEHICLE_SHIP, mid):
			var front_pos := _map_data.wrap_pos(player.grid_pos + MapCharacterNode.dir_to_vec(player.direction))
			if _runtime_session.get_vehicle_pos(MapRuntimeSession.VEHICLE_SHIP) == front_pos:
				_start_board_ship(front_pos, false)
				return


func _start_board_ship(ship_pos: Vector2i, from_event: bool) -> void:
	var player := map_view.get_player_node() if map_view != null else null
	if player == null:
		if from_event and event_runner != null:
			event_runner.notify_vehicle_boarding_finished()
		return
	_held_pad_dir = -1
	_is_vehicle_transitioning = true
	_pending_vehicle_step_mode = "board_ship"
	_pending_vehicle_from_event = from_event
	player.start_step_to(ship_pos, player.direction)


func _start_disembark_ship(land_pos: Vector2i, from_event: bool) -> void:
	var player := map_view.get_player_node() if map_view != null else null
	if player == null or _runtime_session == null or _map_data == null:
		if from_event and event_runner != null:
			event_runner.notify_vehicle_boarding_finished()
		return
	_held_pad_dir = -1
	# 船を現在座標へ残し、プレイヤーを徒歩状態へ切り替えて陸地1マス先へ移動
	_runtime_session.set_vehicle_location(
		MapRuntimeSession.VEHICLE_SHIP,
		_map_data.map_id,
		player.grid_pos.x,
		player.grid_pos.y,
		player.direction
	)
	_runtime_session.current_vehicle = MapRuntimeSession.VEHICLE_NONE
	# 降船1マス移動完了までフォロワー表示を抑止し、水タイル上に一瞬表示されるのを防ぐ
	map_view.sync_vehicles_from_session(_runtime_session, true)
	_sync_player_walk_graphic_from_party()
	_is_vehicle_transitioning = true
	_pending_vehicle_step_mode = "disembark_ship"
	_pending_vehicle_from_event = from_event
	player.start_step_to(land_pos, player.direction)


func _board_airship_immediately() -> void:
	var player := map_view.get_player_node() if map_view != null else null
	if player == null or _runtime_session == null or _map_data == null:
		return
	_runtime_session.current_vehicle = MapRuntimeSession.VEHICLE_AIRSHIP
	_runtime_session.sync_boarded_vehicle_position(_map_data.map_id, player.grid_pos, player.direction)
	map_view.sync_vehicles_from_session(_runtime_session)
	_sync_player_walk_graphic_from_party()
	_update_status_label()


func _disembark_airship_immediately() -> void:
	var player := map_view.get_player_node() if map_view != null else null
	if player == null or _runtime_session == null or _map_data == null:
		return
	_runtime_session.set_vehicle_location(
		MapRuntimeSession.VEHICLE_AIRSHIP,
		_map_data.map_id,
		player.grid_pos.x,
		player.grid_pos.y,
		player.direction
	)
	_runtime_session.current_vehicle = MapRuntimeSession.VEHICLE_NONE
	map_view.sync_vehicles_from_session(_runtime_session)
	map_view.sync_followers_from_session(_runtime_session, true)
	_sync_player_walk_graphic_from_party()
	_update_status_label()


## イベントコマンド「乗り物の乗降」の実行ハンドラ
func _on_event_vehicle_boarding_requested(vehicle_key: String) -> void:
	var player := map_view.get_player_node() if map_view != null else null
	if player == null or _runtime_session == null or _map_data == null:
		if event_runner != null:
			event_runner.notify_vehicle_boarding_finished()
		return

	var target_vtype := MapRuntimeSession.vehicle_key_to_type(vehicle_key)
	if target_vtype == MapRuntimeSession.VEHICLE_NONE:
		if event_runner != null:
			event_runner.notify_vehicle_boarding_finished()
		return

	if _runtime_session.current_vehicle == MapRuntimeSession.VEHICLE_NONE:
		# 未乗船時（強制乗船）
		if target_vtype == MapRuntimeSession.VEHICLE_SHIP:
			var front_pos := _map_data.wrap_pos(player.grid_pos + MapCharacterNode.dir_to_vec(player.direction))
			if _map_data.get_effective_passability(front_pos, _tileset_data) == MapTilesetData.Passability.WATER:
				_start_board_ship(front_pos, true)
				return
		elif target_vtype == MapRuntimeSession.VEHICLE_AIRSHIP:
			if _map_data.is_in_bounds(player.grid_pos) and _map_data.get_effective_passability(player.grid_pos, _tileset_data) != MapTilesetData.Passability.FOREST:
				_board_airship_immediately()
	elif _runtime_session.current_vehicle == target_vtype:
		# 乗船中（降船）
		if target_vtype == MapRuntimeSession.VEHICLE_SHIP:
			var front_pos := _map_data.wrap_pos(player.grid_pos + MapCharacterNode.dir_to_vec(player.direction))
			if map_view.can_vehicle_disembark_to(MapRuntimeSession.VEHICLE_SHIP, front_pos):
				_start_disembark_ship(front_pos, true)
				return
		elif target_vtype == MapRuntimeSession.VEHICLE_AIRSHIP:
			if map_view.can_vehicle_disembark_to(MapRuntimeSession.VEHICLE_AIRSHIP, player.grid_pos):
				_disembark_airship_immediately()

	if event_runner != null:
		event_runner.notify_vehicle_boarding_finished()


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
	# 連続した文章コマンドであっても1コマンドごとに内容をクリアして表示する
	message_speaker_label.text = ""
	message_body_label.text = ""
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
	var win_style := clampi(int(options.get("window_style", 0)), 0, 3)
	_apply_message_panel_layout(pos_mode, win_style)
	if _message_pause_sign != null:
		_message_pause_sign.visible = true
		_message_pause_sign.call("reset_animation")
	message_panel.visible = true


func _apply_message_panel_layout(pos_mode: int, win_style: int) -> void:
	if message_panel == null:
		return
	# 表示種別が 3=ノベル風 の場合は全画面レイアウトを強制適用する
	var effective_pos := 3 if win_style == 3 else pos_mode
	# 表示位置: 0=下, 1=中, 2=上, 3=全画面（ノベル風）
	match effective_pos:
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
			if win_style == 3:
				message_panel.offset_left = 24.0
				message_panel.offset_right = -24.0
				message_panel.offset_top = 24.0
				message_panel.offset_bottom = -24.0
			else:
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

	# 表示種別: 0=デフォルト, 1=透明, 2=暗くする, 3=ノベル風
	match win_style:
		1:
			var empty_sb := StyleBoxEmpty.new()
			empty_sb.content_margin_left = 14.0
			empty_sb.content_margin_right = 14.0
			empty_sb.content_margin_top = 12.0
			empty_sb.content_margin_bottom = 12.0
			message_panel.add_theme_stylebox_override("panel", empty_sb)
			message_body_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
			message_body_label.add_theme_constant_override("shadow_outline_size", 3)
		2:
			var dim_sb := StyleBoxFlat.new()
			dim_sb.bg_color = Color(0.02, 0.03, 0.06, 0.68)
			dim_sb.content_margin_left = 18.0
			dim_sb.content_margin_right = 18.0
			dim_sb.content_margin_top = 14.0
			dim_sb.content_margin_bottom = 14.0
			message_panel.add_theme_stylebox_override("panel", dim_sb)
			message_body_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.88))
			message_body_label.add_theme_constant_override("shadow_outline_size", 2)
		3:
			var novel_sb := StyleBoxFlat.new()
			novel_sb.bg_color = Color(0.02, 0.03, 0.07, 0.78)
			novel_sb.content_margin_left = 36.0
			novel_sb.content_margin_right = 36.0
			novel_sb.content_margin_top = 28.0
			novel_sb.content_margin_bottom = 28.0
			message_panel.add_theme_stylebox_override("panel", novel_sb)
			message_body_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
			message_body_label.add_theme_constant_override("shadow_outline_size", 2)
		_:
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

	var apply_reset := func() -> void:
		# ② データ初期化・一時退避・周回数更新・全セルフ状態リセット
		var res := _runtime_session.execute_new_game_plus_reset()
		var start_map_id := str(res.get("start_map_id", _runtime_session.resolve_initial_start_map_id()))

		# 周回前のBGM・BGS・画面演出・ウィンドウ画像を初期状態へリセット（初期マップのBGM/BGS適用より先に停止する）
		AudioManager.stop_bgm()
		AudioManager.stop_bgs()
		if get_tree() != null and get_tree().root != null:
			WindowSkinHelper.refresh_window_skins_in_tree(get_tree().root)

		# ③ ゲーム開始位置（初期マップ・初期座標）へ移動
		_load_map_and_tileset(start_map_id)
		_apply_map_bgm_on_enter(_map_data)
		_apply_map_bgs_on_enter(_map_data)
		if _weather_layer != null:
			_weather_layer.apply_weather_state(_runtime_session.get_weather_state())
		_apply_map_weather_on_enter(_map_data)
		_restore_screen_effects_from_session()
		var player := map_view.get_player_node()
		if player != null and _runtime_session.system_db != null:
			var sx := int(_runtime_session.system_db.start_pos_x)
			var sy := int(_runtime_session.system_db.start_pos_y)
			if _map_data != null:
				sx = clampi(sx, 0, maxi(0, _map_data.width - 1))
				sy = clampi(sy, 0, maxi(0, _map_data.height - 1))
			var pchip := map_view.resolve_default_player_walk_graphic(_runtime_session)
			player.setup_character(Vector2i(sx, sy), pchip, MapEventData.Direction.DOWN, false, true, null)
			map_view.sync_followers_from_session(_runtime_session, true)
			map_view.sync_vehicles_from_session(_runtime_session)
		_refresh_after_state_change(true)
		_sync_camera_immediately()

	# ① 暗転→リセット・移動→明転（共通トランジション処理を使用）
	await _play_screen_transition(
		_ScreenTransitionHelper.TransitionType.SIMPLE_SWITCH,
		Color.BLACK,
		apply_reset,
		0.28,
		0.28
	)

	_is_transferring = false

	# ④ ゲーム開始時の自動実行イベントを起動
	_run_game_start_event_if_needed()


func _ensure_party_formation_overlay() -> Control:
	if _party_formation_overlay == null:
		_party_formation_overlay = _PartyFormationOverlay.new()
		_party_formation_overlay.name = "PartyFormationOverlay"
		if $UILayer != null:
			$UILayer.add_child(_party_formation_overlay)
		else:
			add_child(_party_formation_overlay)
	return _party_formation_overlay


func _on_event_party_formation_requested() -> void:
	if _runtime_session == null:
		if event_runner != null:
			event_runner.call_deferred("notify_party_formation_closed")
		return
	_held_pad_dir = -1
	var overlay := _ensure_party_formation_overlay()
	var on_closed := Callable()
	on_closed = func() -> void:
		if overlay.closed.is_connected(on_closed):
			overlay.closed.disconnect(on_closed)
		_held_pad_dir = -1
		_refresh_after_state_change(false)
		if event_runner != null:
			event_runner.notify_party_formation_closed()
	overlay.closed.connect(on_closed)
	overlay.open_formation(_runtime_session)


func _ensure_teleport_overlay() -> TeleportSelectOverlay:
	if _teleport_overlay == null:
		_teleport_overlay = TeleportSelectOverlay.new()
		_teleport_overlay.name = "TeleportSelectOverlay"
		add_child(_teleport_overlay)
	return _teleport_overlay


func _on_teleport_transfer_requested(config: Dictionary) -> void:
	_execute_transfer(config, true)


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
		await _execute_transfer(_runtime_session.build_transfer_config_from_location(loc), true)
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


func _execute_transfer(config: Dictionary, mark_auto_save: bool = false) -> void:
	_is_transferring = true
	_held_pad_dir = -1

	var target_map_id := str(config.get("map_id", "")).strip_edges()
	var target_x := int(config.get("target_x", 0))
	var target_y := int(config.get("target_y", 0))
	var target_dir := int(config.get("direction", -1))
	var tr_cfg := _ScreenTransitionHelper.resolve_transfer_transition(config)
	var transition_type := int(tr_cfg["transition_type"])
	var fade_color: Color = tr_cfg["color"]

	var current_id := _map_data.map_id if _map_data != null else ""
	var is_same_map := target_map_id.is_empty() or target_map_id == current_id
	var player := map_view.get_player_node()
	var kept_dir := player.direction if player != null else MapEventData.Direction.DOWN
	var next_dir := kept_dir if target_dir < 0 else clampi(target_dir, 0, 3)

	var apply_move := func() -> void:
		if not is_same_map:
			_load_map_and_tileset(target_map_id)
			_apply_map_bgm_on_enter(_map_data)
			_apply_map_bgs_on_enter(_map_data)
			_apply_map_weather_on_enter(_map_data)
			if _runtime_session != null:
				_runtime_session.encounter_step_counter = 0
		var p := map_view.get_player_node()
		if p != null and _map_data != null:
			var cx := clampi(target_x, 0, maxi(0, _map_data.width - 1))
			var cy := clampi(target_y, 0, maxi(0, _map_data.height - 1))
			if _runtime_session != null and _runtime_session.current_vehicle != MapRuntimeSession.VEHICLE_NONE:
				_runtime_session.sync_boarded_vehicle_position(_map_data.map_id, Vector2i(cx, cy), next_dir)
			var chip := map_view.resolve_effective_player_walk_graphic(_runtime_session)
			p.setup_character(Vector2i(cx, cy), chip, next_dir, false, true, null)
			map_view.sync_followers_from_session(_runtime_session, true)
			map_view.sync_vehicles_from_session(_runtime_session)
		_refresh_after_state_change(not is_same_map)
		_sync_camera_immediately()

	var out_sec := 0.35 if transition_type == _ScreenTransitionHelper.TransitionType.CROSSFADE else 0.30
	await _play_screen_transition(transition_type, fade_color, apply_move, out_sec, 0.28)

	if mark_auto_save or not is_same_map:
		_pending_auto_save = true

	_is_transferring = false
	if event_runner != null:
		event_runner.notify_transfer_finished()
	if (event_runner == null or not event_runner.is_running()) and not _is_menu_open:
		_try_flush_pending_auto_save()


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


func _open_job_menu_from_event(actor_id: String = "") -> void:
	if _is_menu_open or map_menu == null:
		if event_runner != null:
			event_runner.call_deferred("notify_job_screen_closed")
		return
	_held_pad_dir = -1
	_is_menu_open = true
	_menu_opened_for_save = false
	_menu_opened_for_job = true
	var ctx := _build_current_map_context()
	if map_menu.has_method("open_job_menu"):
		map_menu.open_job_menu(_runtime_session, ctx, actor_id)
	else:
		map_menu.open_menu(_runtime_session, ctx, MapMenuScene.Section.JOB)


func _on_event_erase_requested(event_scope_key: String) -> void:
	if map_view != null:
		map_view.erase_event_by_scope_key(event_scope_key)


func _on_event_change_tileset_requested(tileset_id: String) -> void:
	var clean_id := tileset_id.strip_edges()
	if clean_id.is_empty():
		return
	var tileset_db := DatabaseStorage.load_tileset_database()
	var next_tileset := tileset_db.find_by_id(clean_id)
	if next_tileset == null:
		return
	_tileset_data = next_tileset
	if _runtime_session != null:
		_runtime_session.set_tileset_id_override(clean_id)
	if map_view != null:
		map_view.change_tileset(_tileset_data)


func _on_event_get_location_info_requested(cmd: Dictionary) -> void:
	if _runtime_session == null:
		return
	var var_key := str(cmd.get("var_key", "1"))
	var info_type := str(cmd.get("info_type", "terrain_tag"))
	var coord_mode := str(cmd.get("coord_mode", "direct"))
	var target_x: int = 0
	var target_y: int = 0
	if coord_mode == "variable":
		target_x = _runtime_session.get_int_var(str(cmd.get("x_var_key", "1")))
		target_y = _runtime_session.get_int_var(str(cmd.get("y_var_key", "1")))
	else:
		target_x = int(cmd.get("target_x", 0))
		target_y = int(cmd.get("target_y", 0))
	var pos := Vector2i(target_x, target_y)
	var live_event_id: int = map_view.get_event_numeric_id_at(pos) if map_view != null else -1
	var result_val := MapEventCommand.resolve_location_info_value(info_type, pos, _map_data, _tileset_data, live_event_id)
	_runtime_session.set_int_var(var_key, result_val)


func _on_event_set_event_location_requested(cmd: Dictionary, event_scope_key: String) -> void:
	if map_view == null or _map_data == null:
		return
	var target_id := str(cmd.get("target_event_id", "")).strip_edges()
	var target_node: MapCharacterNode = null
	if target_id.is_empty():
		var parts := event_scope_key.split("::")
		if parts.size() >= 2:
			target_id = parts[parts.size() - 1]
	target_node = map_view.find_event_node_by_id(target_id)
	if target_node == null:
		return
	var mode := str(cmd.get("mode", "direct"))
	var dir := int(cmd.get("direction", -1))
	var pos := Vector2i.ZERO
	var swap_node: MapCharacterNode = null
	if mode == "swap":
		swap_node = map_view.find_event_node_by_id(str(cmd.get("swap_event_id", "")))
	elif mode == "variable" and _runtime_session != null:
		pos = Vector2i(
			_runtime_session.get_int_var(str(cmd.get("x_var_key", "1"))),
			_runtime_session.get_int_var(str(cmd.get("y_var_key", "1")))
		)
	else:
		pos = Vector2i(int(cmd.get("target_x", 0)), int(cmd.get("target_y", 0)))
	map_view.set_event_location_or_swap(target_node, mode, pos, swap_node, dir)


func _resolve_move_route_target(config: Dictionary, event_scope_key: String) -> MapCharacterNode:
	if map_view == null:
		return null
	var target_type := str(config.get("target_type", MapEventCommand.MOVE_ROUTE_TARGET_THIS_EVENT)).strip_edges()
	if target_type == MapEventCommand.MOVE_ROUTE_TARGET_PLAYER:
		return map_view.get_player_node()
	var target_id := ""
	if target_type == MapEventCommand.MOVE_ROUTE_TARGET_EVENT_ID:
		target_id = str(config.get("target_event_id", "")).strip_edges()
	else:
		var parts := event_scope_key.split("::")
		if parts.size() >= 2:
			target_id = parts[parts.size() - 1]
	return map_view.find_event_node_by_id(target_id)


func _on_event_set_move_route_requested(config: Dictionary, event_scope_key: String) -> void:
	var wait_key := str(config.get("wait_key", ""))
	if map_view == null:
		if not wait_key.is_empty() and event_runner != null:
			event_runner.notify_move_route_finished(wait_key)
		return
	var target_node := _resolve_move_route_target(config, event_scope_key)
	if target_node == null:
		if not wait_key.is_empty() and event_runner != null:
			event_runner.notify_move_route_finished(wait_key)
		return
	map_view.start_move_route(target_node, config, _runtime_session, wait_key)


func _on_map_view_move_route_finished(_character: MapCharacterNode, wait_key: String) -> void:
	if not wait_key.is_empty() and event_runner != null:
		event_runner.notify_move_route_finished(wait_key)


func _on_event_gather_followers_requested() -> void:
	if map_view != null:
		map_view.gather_followers_to_player()


func _cancel_map_scroll_tween(notify_runner: bool = true) -> void:
	if _map_scroll_tween != null and _map_scroll_tween.is_valid():
		_map_scroll_tween.kill()
	_map_scroll_tween = null
	if _map_scroll_waiting:
		_map_scroll_waiting = false
		if notify_runner and event_runner != null:
			event_runner.notify_scroll_map_finished()


func _on_event_scroll_map_requested(config: Dictionary) -> void:
	var dir := clampi(int(config.get("direction", 0)), 0, 3)
	var distance_tiles := maxi(0, int(config.get("distance", 0)))
	var speed_lv := clampi(int(config.get("speed", 3)), 1, 5)
	var wait_flag := bool(config.get("wait_for_completion", true))
	var ts := _tileset_data.tile_size if _tileset_data != null else 32
	var delta_vec := Vector2(MapCharacterNode.dir_to_vec(dir)) * float(distance_tiles * ts)
	var target_offset := _map_scroll_offset + delta_vec
	_cancel_map_scroll_tween(true)
	var tps := MapEventPageData.move_speed_to_tiles_per_sec(speed_lv)
	var duration := float(distance_tiles) / maxf(0.1, tps) if distance_tiles > 0 else 0.0
	if duration <= 0.0:
		_map_scroll_offset = target_offset
		_sync_camera_immediately()
		if wait_flag and event_runner != null:
			event_runner.notify_scroll_map_finished()
		return
	_map_scroll_waiting = wait_flag
	_map_scroll_tween = create_tween()
	_map_scroll_tween.tween_method(func(v: Vector2) -> void:
		_map_scroll_offset = v
		_sync_camera_immediately()
	, _map_scroll_offset, target_offset, duration)
	if wait_flag:
		_map_scroll_tween.finished.connect(func() -> void:
			_map_scroll_tween = null
			_map_scroll_waiting = false
			if event_runner != null:
				event_runner.notify_scroll_map_finished()
		)
	else:
		_map_scroll_tween.finished.connect(func() -> void:
			_map_scroll_tween = null
		)


func _build_current_map_context() -> Dictionary:
	var player := map_view.get_player_node() if map_view != null else null
	var pos := player.grid_pos if player != null else (_map_data.player_start_pos if _map_data != null else Vector2i.ZERO)
	var dir := player.direction if player != null else MapEventData.Direction.DOWN
	var chip := player.get_charachip_path() if player != null else ""
	return {
		"map_id": _map_data.map_id if _map_data != null else "prototype_map",
		"map_name": _map_data.map_name if _map_data != null else "マップ",
		"player_x": pos.x,
		"player_y": pos.y,
		"player_dir": dir,
		"player_charachip": chip,
		"playing_bgm_id": AudioManager.get_current_bgm_id(),
		"playing_bgs_id": AudioManager.get_current_bgs_id(),
	}


func _execute_auto_save(force: bool = false) -> void:
	if _runtime_session == null:
		return
	if not force and _runtime_session.save_disabled:
		return
	_runtime_session.save_to_slot(MapRuntimeSession.AUTO_SAVE_SLOT_ID, _build_current_map_context())


func _try_flush_pending_auto_save() -> void:
	if not _pending_auto_save:
		return
	if _is_transferring or _is_menu_open:
		return
	if event_runner != null and event_runner.is_running():
		return
	_pending_auto_save = false
	_execute_auto_save(false)


func _open_map_menu_internal(open_save_directly: bool = false) -> void:
	_held_pad_dir = -1
	_is_menu_open = true
	_menu_opened_for_save = open_save_directly
	var ctx := _build_current_map_context()
	if open_save_directly and map_menu.has_method("open_save_menu"):
		map_menu.open_save_menu(_runtime_session, ctx)
	else:
		map_menu.open_menu(_runtime_session, ctx)


func _on_map_menu_closed() -> void:
	var closed_save := _menu_opened_for_save
	var closed_job := _menu_opened_for_job
	_is_menu_open = false
	_menu_opened_for_save = false
	_menu_opened_for_job = false
	_held_pad_dir = -1
	_refresh_after_state_change()
	if event_runner != null and event_runner.is_running():
		if closed_save:
			event_runner.notify_save_closed()
		elif closed_job:
			event_runner.notify_job_screen_closed()
		else:
			event_runner.notify_menu_closed()
	else:
		_try_flush_pending_auto_save()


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


func _ensure_bank_overlay() -> Control:
	if _bank_overlay == null:
		_bank_overlay = _BankOverlay.new()
		_bank_overlay.name = "BankOverlay"
		if ui_layer != null:
			ui_layer.add_child(_bank_overlay)
		else:
			add_child(_bank_overlay)
	return _bank_overlay


func _on_event_bank_requested(config: Dictionary) -> void:
	if _runtime_session == null:
		if event_runner != null:
			event_runner.call_deferred("notify_bank_closed")
		return
	_held_pad_dir = -1
	var overlay := _ensure_bank_overlay()
	var finished := [false]
	var on_closed := Callable()
	on_closed = func() -> void:
		if finished[0]:
			return
		finished[0] = true
		if overlay.bank_closed.is_connected(on_closed):
			overlay.bank_closed.disconnect(on_closed)
		_held_pad_dir = -1
		_refresh_after_state_change(false)
		if event_runner != null and event_runner.is_running():
			event_runner.notify_bank_closed()
	overlay.bank_closed.connect(on_closed)
	overlay.open_bank(_runtime_session, config)


func _ensure_item_storage_overlay() -> Control:
	if _item_storage_overlay == null:
		_item_storage_overlay = _ItemStorageOverlay.new()
		_item_storage_overlay.name = "ItemStorageOverlay"
		if ui_layer != null:
			ui_layer.add_child(_item_storage_overlay)
		else:
			add_child(_item_storage_overlay)
	return _item_storage_overlay


func _on_event_item_storage_requested(config: Dictionary) -> void:
	if _runtime_session == null:
		if event_runner != null:
			event_runner.call_deferred("notify_item_storage_closed")
		return
	_held_pad_dir = -1
	var overlay := _ensure_item_storage_overlay()
	var finished := [false]
	var on_closed := Callable()
	on_closed = func() -> void:
		if finished[0]:
			return
		finished[0] = true
		if overlay.storage_closed.is_connected(on_closed):
			overlay.storage_closed.disconnect(on_closed)
		_held_pad_dir = -1
		_refresh_after_state_change(false)
		if event_runner != null and event_runner.is_running():
			event_runner.notify_item_storage_closed()
	overlay.storage_closed.connect(on_closed)
	overlay.open_storage(_runtime_session, config)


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
			event_runner.call_deferred("notify_battle_finished", "win")
		return
	var resolved_cfg := audio_config.duplicate(true)
	var effective_enemy_ids := enemy_ids.duplicate()

	# 「マップのエンカウントと同じ」が指定された場合、現在マップ＆リージョンから敵グループを抽選する
	if bool(resolved_cfg.get("use_map_encounter", false)):
		var rolled_eids := PackedStringArray()
		var rolled_slots := PackedInt32Array()
		var rolled_lv_fixed := PackedInt32Array()
		var rolled_lv_vars := PackedStringArray()
		var rolled_troop_id := ""
		if _map_data != null and _runtime_session != null and _runtime_session.enemy_troop_db != null:
			var player := map_view.get_player_node() if map_view != null else null
			var cur_region := _map_data.get_region(player.grid_pos) if player != null else MapData.REGION_EMPTY
			if _map_data.has_encounters_for_region(cur_region):
				rolled_troop_id = _map_data.roll_encounter_troop_id(cur_region)
			if not rolled_troop_id.is_empty():
				var troop: EnemyTroopData = _runtime_session.enemy_troop_db.get_troop_by_id(rolled_troop_id)
				if troop != null:
					var spawned_slots: Array = troop.roll_initial_spawn_slots()
					for entry in spawned_slots:
						if entry is Dictionary:
							var se := str(entry.get("enemy_id", "")).strip_edges()
							if not se.is_empty():
								rolled_eids.push_back(se)
								rolled_slots.push_back(int(entry.get("slot_index", -1)))
								rolled_lv_fixed.push_back(int(entry.get("override_level_fixed", 0)))
								rolled_lv_vars.push_back(str(entry.get("override_level_var_key", "")))
					resolved_cfg["troop_id"] = rolled_troop_id
					resolved_cfg["enemy_slot_indices"] = rolled_slots
					resolved_cfg["enemy_level_override_fixed"] = rolled_lv_fixed
					resolved_cfg["enemy_level_override_var_keys"] = rolled_lv_vars
					resolved_cfg["max_enemy_count"] = troop.max_enemy_count
					resolved_cfg["escape_success_rate"] = troop.escape_success_rate
					resolved_cfg["escape_affected_by_enemy_level"] = troop.escape_affected_by_enemy_level
					resolved_cfg["victory_condition"] = troop.victory_condition
					resolved_cfg["victory_target_slot_indices"] = troop.victory_target_slot_indices
					resolved_cfg["turn_limit_result"] = troop.turn_limit_result
					resolved_cfg["turn_limit_turns"] = troop.turn_limit_turns
		if not rolled_eids.is_empty():
			effective_enemy_ids = rolled_eids
		elif effective_enemy_ids.is_empty():
			# マップにエンカウント設定がない場合は安全にバトルを中断してイベントへ戻す
			# （battle_with_audio_requested 同期発火直後の await _sig_battle_done 空振りを防ぐため call_deferred で通知）
			if event_runner != null:
				event_runner.call_deferred("notify_battle_finished", "abort")
			return

	_held_pad_dir = -1
	_is_battle_open = true
	_is_encounter_battle = false
	_event_battle_continue_on_lose = continue_on_lose
	_pre_battle_bgm_snapshot = AudioManager.capture_bgm_state()
	resolved_cfg["resolved_battle_background_id"] = _resolve_effective_battle_background_id(resolved_cfg)
	var sys_db: GameSystemDatabase = _runtime_session.system_db if _runtime_session != null else null
	var se_db: AudioDatabase = _runtime_session.se_db if _runtime_session != null else null
	if sys_db != null and AudioManager.play_system_se_direct(&"battle_start_se_id", sys_db, se_db):
		resolved_cfg["battle_start_se_played"] = true
	var battle_tr := _ScreenTransitionHelper.resolve_battle_transition(resolved_cfg, sys_db)
	var b_tr_type := int(battle_tr["transition_type"])
	var b_fade_col: Color = battle_tr["color"]
	var launch_battle := func() -> void:
		if event_battle != null and event_battle.has_method("start_event_battle"):
			event_battle.start_event_battle(_runtime_session, effective_enemy_ids, can_escape, continue_on_lose, resolved_cfg)
	var out_sec := 0.35 if b_tr_type == _ScreenTransitionHelper.TransitionType.CROSSFADE else 0.45
	await _play_screen_transition(b_tr_type, b_fade_col, launch_battle, out_sec, 0.32)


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
	var sys_db: GameSystemDatabase = _runtime_session.system_db if _runtime_session != null else null
	var se_db: AudioDatabase = _runtime_session.se_db if _runtime_session != null else null
	if sys_db != null and AudioManager.play_system_se_direct(&"battle_start_se_id", sys_db, se_db):
		audio_cfg["battle_start_se_played"] = true
	var battle_tr := _ScreenTransitionHelper.resolve_battle_transition({}, sys_db)
	var b_tr_type := int(battle_tr["transition_type"])
	var b_fade_col: Color = battle_tr["color"]
	var launch_battle := func() -> void:
		if event_battle != null and event_battle.has_method("start_event_battle"):
			event_battle.start_event_battle(_runtime_session, enemy_ids, true, false, audio_cfg)
	var out_sec := 0.35 if b_tr_type == _ScreenTransitionHelper.TransitionType.CROSSFADE else 0.45
	await _play_screen_transition(b_tr_type, b_fade_col, launch_battle, out_sec, 0.32)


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
	GameSessionManager.boot_logo_shown = true
	var tree := get_tree()
	if tree != null:
		tree.change_scene_to_file.call_deferred(GAME_TITLE_SCENE_PATH)


func _resolve_tileset_for_current_map(tileset_db: TilesetDatabase = null) -> MapTilesetData:
	var db := tileset_db if tileset_db != null else DatabaseStorage.load_tileset_database()
	var resolved: MapTilesetData = null
	if _runtime_session != null:
		var override_ts_id := _runtime_session.get_tileset_id_override()
		if not override_ts_id.is_empty():
			resolved = db.find_by_id(override_ts_id)
	if resolved == null:
		resolved = DatabaseStorage.resolve_tileset_for_map(_map_data, db)
	if resolved == null:
		resolved = MapDefaultPreset.create_default_tileset()
	return resolved


func _on_save_loaded(map_ctx: Dictionary) -> void:
	_pending_auto_save = false
	var saved_map_id := str(map_ctx.get("map_id", "")).strip_edges()
	if not saved_map_id.is_empty() and (_map_data == null or _map_data.map_id != saved_map_id):
		_load_map_and_tileset(saved_map_id)
	else:
		var next_ts := _resolve_tileset_for_current_map()
		if next_ts != _tileset_data:
			_tileset_data = next_ts
			if map_view != null:
				map_view.change_tileset(_tileset_data)

	var player := map_view.get_player_node()
	if player != null:
		var px := int(map_ctx.get("player_x", player.grid_pos.x))
		var py := int(map_ctx.get("player_y", player.grid_pos.y))
		var pdir := int(map_ctx.get("player_dir", player.direction))
		var pchip := map_view.resolve_effective_player_walk_graphic(_runtime_session)
		if pchip.is_empty():
			pchip = str(map_ctx.get("player_charachip", ""))
		if _map_data != null:
			px = clampi(px, 0, maxi(0, _map_data.width - 1))
			py = clampi(py, 0, maxi(0, _map_data.height - 1))
		player.setup_character(Vector2i(px, py), pchip, pdir, false, true, null)
		map_view.sync_followers_from_session(_runtime_session, true)
		map_view.sync_vehicles_from_session(_runtime_session)
		_refresh_after_state_change(true)
		_sync_camera_immediately()

	var saved_bgm_id := str(map_ctx.get("playing_bgm_id", "")).strip_edges()
	var saved_bgs_id := str(map_ctx.get("playing_bgs_id", "")).strip_edges()
	if map_view != null:
		map_view.sync_backdrop_from_map_and_session(_runtime_session)
	if _weather_layer != null and _runtime_session != null:
		_weather_layer.apply_weather_state(_runtime_session.get_weather_state())
	_restore_screen_effects_from_session()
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


func _on_event_change_panorama_requested(config: Dictionary) -> void:
	var layer_num := clampi(int(config.get("layer_index", 1)), 1, MapBackdropHelper.LAYER_COUNT)
	if map_view != null:
		map_view.apply_panorama_layer(layer_num, config)


func _on_event_change_fog_requested(config: Dictionary) -> void:
	var layer_num := clampi(int(config.get("layer_index", 1)), 1, MapBackdropHelper.LAYER_COUNT)
	if map_view != null:
		map_view.apply_fog_layer(layer_num, config)


func _on_event_set_weather_requested(config: Dictionary) -> void:
	var w_type := clampi(int(config.get("weather_type", MapWeatherLayer.WEATHER_NONE)), MapWeatherLayer.WEATHER_NONE, MapWeatherLayer.WEATHER_SNOW)
	var w_pow := clampi(int(config.get("power", 5)), MapWeatherLayer.POWER_MIN, MapWeatherLayer.POWER_MAX)
	var w_dur := maxi(0, int(config.get("duration_frames", 60)))
	if _weather_layer != null:
		_weather_layer.set_weather(w_type, w_pow, w_dur)
		if _runtime_session != null:
			_runtime_session.set_weather_state(_weather_layer.get_weather_state())
	if w_dur <= 0 and bool(config.get("wait_for_completion", false)) and event_runner != null:
		event_runner.notify_weather_finished()


func _on_weather_transition_finished() -> void:
	if _runtime_session != null and _weather_layer != null:
		_runtime_session.set_weather_state(_weather_layer.get_weather_state())
	if event_runner != null:
		event_runner.notify_weather_finished()


const SCREEN_TONE_SHADER_CODE := """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform vec4 tone = vec4(0.0);
void fragment() {
	vec4 c = texture(screen_tex, SCREEN_UV);
	float gray_amt = clamp(tone.w / 255.0, 0.0, 1.0);
	float lum = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	vec3 rgb = mix(c.rgb, vec3(lum), gray_amt);
	rgb += tone.rgb / 255.0;
	COLOR = vec4(clamp(rgb, 0.0, 1.0), 1.0);
}
"""

const RECOLLECTION_SHADER_CODE := """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float intensity = 0.0;

void fragment() {
	vec4 src = texture(screen_tex, SCREEN_UV);
	float lum = dot(src.rgb, vec3(0.299, 0.587, 0.114));
	vec3 sepia = vec3(lum * 1.08 + 0.05, lum * 0.94 + 0.02, lum * 0.72);
	vec3 mixed = mix(src.rgb, clamp(sepia, 0.0, 1.0), clamp(intensity * 0.9, 0.0, 1.0));
	vec2 centered = SCREEN_UV - vec2(0.5);
	float dist = length(centered * vec2(1.15, 1.0));
	float vignette = smoothstep(0.32, 0.78, dist);
	mixed = mix(mixed, vec3(0.18, 0.13, 0.08), vignette * intensity * 0.58);
	// 画面縁を淡い白霧の回想フレームで包む
	float edge = smoothstep(0.42, 0.72, max(abs(centered.x), abs(centered.y)));
	mixed = mix(mixed, vec3(0.95, 0.90, 0.78), edge * intensity * 0.25);
	COLOR = vec4(clamp(mixed, 0.0, 1.0), clamp(intensity, 0.0, 1.0));
}
"""

const MAP_LIGHT_MAX_COUNT := 32
const MAP_LIGHT_SHADER_CODE := """
shader_type canvas_item;
uniform vec4 dark_color = vec4(0.0, 0.0, 0.0, 0.0);
uniform vec2 viewport_size = vec2(1280.0, 720.0);
uniform int light_count = 0;
uniform vec4 lights[32]; // x=screen_x, y=screen_y, z=radius_px, w=softness(0..1)
uniform bool is_black_mode = false;

void fragment() {
	vec2 px = UV * viewport_size;
	float visibility = 0.0;
	for (int i = 0; i < 32; i++) {
		if (i >= light_count) {
			break;
		}
		vec4 lt = lights[i];
		float radius = max(1.0, lt.z);
		float dist = distance(px, lt.xy);
		float soft = clamp(lt.w, 0.1, 1.0);
		float inner = radius * (1.0 - soft * 0.65);
		float v = 1.0 - smoothstep(inner, radius, dist);
		visibility = max(visibility, v);
	}
	float alpha = dark_color.a * (1.0 - visibility);
	vec3 rgb = dark_color.rgb;
	if (!is_black_mode && visibility > 0.001) {
		rgb = mix(dark_color.rgb, vec3(1.0, 0.93, 0.75), visibility * 0.12);
	}
	COLOR = vec4(rgb, clamp(alpha, 0.0, 1.0));
}
"""


func _setup_screen_effect_overlays() -> void:
	if ui_layer == null:
		return
	var light_shader := Shader.new()
	light_shader.code = MAP_LIGHT_SHADER_CODE
	_map_light_mat = ShaderMaterial.new()
	_map_light_mat.shader = light_shader
	_map_light_mat.set_shader_parameter("light_count", 0)
	_map_light_rect = ColorRect.new()
	_map_light_rect.name = "MapLightOverlay"
	_map_light_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_map_light_rect.color = Color.WHITE
	_map_light_rect.material = _map_light_mat
	_map_light_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_light_rect.visible = false
	ui_layer.add_child(_map_light_rect)
	ui_layer.move_child(_map_light_rect, 0)

	# 天候レイヤーはマップ明かりの前面（インデックス1）
	if _weather_layer != null:
		ui_layer.move_child(_weather_layer, 1)

	# ピクチャレイヤーは天候の前面、画面色調・フェード・メッセージUIの背面に配置する
	_picture_manager = PictureManager.new()
	_picture_manager.name = "PictureManager"
	_picture_manager.picture_wait_finished.connect(_on_picture_wait_finished)
	_picture_manager.pictures_changed.connect(_sync_pictures_to_session)
	ui_layer.add_child(_picture_manager)
	ui_layer.move_child(_picture_manager, 2)

	_recollection_copy = BackBufferCopy.new()
	_recollection_copy.name = "RecollectionBackBufferCopy"
	_recollection_copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	_recollection_copy.visible = false
	ui_layer.add_child(_recollection_copy)
	ui_layer.move_child(_recollection_copy, 3)

	var rec_shader := Shader.new()
	rec_shader.code = RECOLLECTION_SHADER_CODE
	_recollection_mat = ShaderMaterial.new()
	_recollection_mat.shader = rec_shader
	_recollection_mat.set_shader_parameter("intensity", 0.0)
	_recollection_rect = ColorRect.new()
	_recollection_rect.name = "RecollectionOverlay"
	_recollection_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_recollection_rect.color = Color.WHITE
	_recollection_rect.material = _recollection_mat
	_recollection_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_recollection_rect.visible = false
	ui_layer.add_child(_recollection_rect)
	ui_layer.move_child(_recollection_rect, 4)

	_letterbox_root = Control.new()
	_letterbox_root.name = "LetterboxOverlay"
	_letterbox_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_letterbox_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_letterbox_root.visible = false
	_letterbox_top = ColorRect.new()
	_letterbox_top.name = "LetterboxTop"
	_letterbox_top.color = Color.BLACK
	_letterbox_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_letterbox_root.add_child(_letterbox_top)
	_letterbox_bottom = ColorRect.new()
	_letterbox_bottom.name = "LetterboxBottom"
	_letterbox_bottom.color = Color.BLACK
	_letterbox_bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_letterbox_root.add_child(_letterbox_bottom)
	ui_layer.add_child(_letterbox_root)
	ui_layer.move_child(_letterbox_root, 5)

	_screen_tone_copy = BackBufferCopy.new()
	_screen_tone_copy.name = "ScreenToneBackBufferCopy"
	_screen_tone_copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	_screen_tone_copy.visible = false
	ui_layer.add_child(_screen_tone_copy)
	ui_layer.move_child(_screen_tone_copy, 6)

	var tone_shader := Shader.new()
	tone_shader.code = SCREEN_TONE_SHADER_CODE
	_screen_tone_mat = ShaderMaterial.new()
	_screen_tone_mat.shader = tone_shader
	_screen_tone_mat.set_shader_parameter("tone", Vector4.ZERO)

	_screen_tone_rect = ColorRect.new()
	_screen_tone_rect.name = "ScreenToneOverlay"
	_screen_tone_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen_tone_rect.color = Color.WHITE
	_screen_tone_rect.material = _screen_tone_mat
	_screen_tone_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen_tone_rect.visible = false
	ui_layer.add_child(_screen_tone_rect)
	ui_layer.move_child(_screen_tone_rect, 7)

	_screen_flash_rect = ColorRect.new()
	_screen_flash_rect.name = "ScreenFlashOverlay"
	_screen_flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen_flash_rect.color = Color(1.0, 1.0, 1.0, 0.0)
	_screen_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen_flash_rect.visible = false
	ui_layer.add_child(_screen_flash_rect)
	ui_layer.move_child(_screen_flash_rect, 8)

	_event_fade_overlay = _ScreenTransitionOverlay.new(false)
	_event_fade_overlay.name = "EventScreenFadeOverlay"
	ui_layer.add_child(_event_fade_overlay)
	ui_layer.move_child(_event_fade_overlay, 9)


func _setup_quick_notice_overlay() -> void:
	if ui_layer == null:
		return
	_quick_notice_panel = PanelContainer.new()
	_quick_notice_panel.name = "QuickNoticePanel"
	_quick_notice_panel.anchor_left = 0.5
	_quick_notice_panel.anchor_right = 0.5
	_quick_notice_panel.anchor_top = 0.0
	_quick_notice_panel.anchor_bottom = 0.0
	_quick_notice_panel.offset_left = -260.0
	_quick_notice_panel.offset_right = 260.0
	_quick_notice_panel.offset_top = 64.0
	_quick_notice_panel.offset_bottom = 128.0
	_quick_notice_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_quick_notice_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quick_notice_panel.visible = false
	WindowSkinHelper.apply_window_style(_quick_notice_panel, 16.0, 8.0, 16.0, 8.0)

	var vbox := VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 2)
	_quick_notice_panel.add_child(vbox)

	_quick_notice_top_label = Label.new()
	_quick_notice_top_label.name = "QuickNoticeTopLabel"
	_quick_notice_top_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_quick_notice_top_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quick_notice_top_label.add_theme_font_size_override("font_size", 13)
	_quick_notice_top_label.add_theme_color_override("font_color", Color(0.95, 0.85, 0.52))
	_quick_notice_top_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_quick_notice_top_label)

	_quick_notice_main_label = Label.new()
	_quick_notice_main_label.name = "QuickNoticeMainLabel"
	_quick_notice_main_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_quick_notice_main_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quick_notice_main_label.add_theme_font_size_override("font_size", 17)
	_quick_notice_main_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	_quick_notice_main_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_quick_notice_main_label)

	ui_layer.add_child(_quick_notice_panel)


func _apply_recollection_visual(intensity: float) -> void:
	_recollection_current = clampf(intensity, 0.0, 1.0)
	if _recollection_rect == null or _recollection_mat == null:
		return
	var active := (_recollection_current > 0.001)
	_recollection_mat.set_shader_parameter("intensity", _recollection_current)
	if _recollection_copy != null:
		_recollection_copy.visible = active
	_recollection_rect.visible = active


func _apply_letterbox_visual(progress: float) -> void:
	_letterbox_current = clampf(progress, 0.0, 1.0)
	if _letterbox_root == null or _letterbox_top == null or _letterbox_bottom == null:
		return
	var active := (_letterbox_current > 0.001)
	_letterbox_root.visible = active
	if not active:
		return
	var vp_size := get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(1280.0, 720.0)
	var bar_h := vp_size.y * 0.125 * _letterbox_current
	_letterbox_top.position = Vector2.ZERO
	_letterbox_top.size = Vector2(vp_size.x, bar_h)
	_letterbox_bottom.position = Vector2(0.0, vp_size.y - bar_h)
	_letterbox_bottom.size = Vector2(vp_size.x, bar_h)


func _update_map_light_visual() -> void:
	if _map_light_rect == null or _map_light_mat == null:
		return
	if _runtime_session == null:
		_map_light_rect.visible = false
		return
	var st := _runtime_session.get_map_light_state()
	var base_mode := str(st.get("base_mode", "reset"))
	if base_mode != "black" and base_mode != "dark":
		_map_light_rect.visible = false
		return

	_map_light_rect.visible = true
	var is_black := (base_mode == "black")
	var dark_col := Color(0.0, 0.0, 0.0, 1.0) if is_black else Color(0.02, 0.03, 0.08, 0.68)
	var vp_size := get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(1280.0, 720.0)
	var ts := float(_tileset_data.tile_size if _tileset_data != null else 32)
	var zoom_x := camera.zoom.x if camera != null else MAP_ZOOM.x
	var xform := map_view.get_canvas_transform() if map_view != null else Transform2D.IDENTITY

	var light_arr := PackedVector4Array()
	light_arr.resize(MAP_LIGHT_MAX_COUNT)
	var count := 0
	var raw_lights: Array = st.get("lights", [])
	for entry in raw_lights:
		if count >= MAP_LIGHT_MAX_COUNT:
			break
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var d := entry as Dictionary
		var t_type := str(d.get("target_type", "player"))
		var target_node: MapCharacterNode = null
		if map_view != null:
			if t_type == "player":
				target_node = map_view.get_player_node()
			elif t_type == "event_id":
				target_node = map_view.find_event_node_by_id(str(d.get("event_id", "")).strip_edges())
		if target_node == null:
			continue
		var world_center := target_node.position + Vector2(ts * 0.5, ts * 0.5)
		var screen_pos := xform * world_center
		var rad_tiles := MapEventCommand.clamp_light_radius(int(d.get("radius_tiles", 4)))
		var radius_px := (float(rad_tiles) + 0.5) * ts * zoom_x
		light_arr[count] = Vector4(screen_pos.x, screen_pos.y, radius_px, 0.85)
		count += 1

	_map_light_mat.set_shader_parameter("dark_color", dark_col)
	_map_light_mat.set_shader_parameter("viewport_size", vp_size)
	_map_light_mat.set_shader_parameter("light_count", count)
	_map_light_mat.set_shader_parameter("lights", light_arr)
	_map_light_mat.set_shader_parameter("is_black_mode", is_black)


func _apply_screen_tone_visual(tone: Vector4) -> void:
	_tone_current = tone
	if _screen_tone_rect == null or _screen_tone_mat == null:
		return
	var active := (absf(tone.x) > 0.01 or absf(tone.y) > 0.01 or absf(tone.z) > 0.01 or absf(tone.w) > 0.01)
	_screen_tone_mat.set_shader_parameter("tone", tone)
	if _screen_tone_copy != null:
		_screen_tone_copy.visible = active
	_screen_tone_rect.visible = active


func _restore_screen_effects_from_session() -> void:
	if _runtime_session == null:
		return
	var t := _runtime_session.get_screen_tone_state()
	_tone_active = false
	_tone_notify_wait = false
	_apply_screen_tone_visual(Vector4(
		float(t.get("red", 0.0)),
		float(t.get("green", 0.0)),
		float(t.get("blue", 0.0)),
		float(t.get("gray", 0.0))
	))
	_ev_fade_active = false
	_ev_fade_notify_wait = false
	if _event_fade_overlay != null:
		var fc: Dictionary = _runtime_session.screen_fade_color
		var col := _ScreenTransitionHelper.make_color_from_rgb(
			int(fc.get("r", 0)),
			int(fc.get("g", 0)),
			int(fc.get("b", 0))
		)
		_ev_fade_color = col
		_event_fade_overlay.set_solid_color(col, _runtime_session.screen_faded_out)
	if _picture_manager != null:
		# import時のpictures_changedコールバックによる相互上書きを防ぐため、先に退避しマスク→ピクチャの順で復元する
		var saved_pics := _runtime_session.get_picture_states()
		var saved_masks := _runtime_session.get_mask_layer_states()
		_picture_manager.import_mask_states(saved_masks)
		_picture_manager.import_states(saved_pics)
	_recollection_active = false
	_recollection_notify_wait = false
	_apply_recollection_visual(1.0 if _runtime_session.recollection_effect_enabled else 0.0)
	_letterbox_active = false
	_letterbox_notify_wait = false
	_apply_letterbox_visual(1.0 if _runtime_session.letterbox_effect_enabled else 0.0)
	_update_map_light_visual()


func _sync_pictures_to_session() -> void:
	if _runtime_session != null and _picture_manager != null:
		_runtime_session.set_picture_states(_picture_manager.export_states())
		_runtime_session.set_mask_layer_states(_picture_manager.export_mask_states())


func _on_picture_wait_finished(wait_key: String) -> void:
	if event_runner != null:
		event_runner.notify_picture_effect_finished(wait_key)


func _on_event_show_picture_requested(config: Dictionary) -> void:
	if _picture_manager != null:
		_picture_manager.show_picture(config)
	elif event_runner != null and not str(config.get("wait_key", "")).is_empty():
		event_runner.notify_picture_effect_finished(str(config.get("wait_key", "")))


func _on_event_move_picture_requested(config: Dictionary) -> void:
	if _picture_manager != null:
		_picture_manager.move_picture(config)
	elif event_runner != null and not str(config.get("wait_key", "")).is_empty():
		event_runner.notify_picture_effect_finished(str(config.get("wait_key", "")))


func _on_event_rotate_picture_requested(config: Dictionary) -> void:
	if _picture_manager != null:
		_picture_manager.rotate_picture(config)


func _on_event_tint_picture_requested(config: Dictionary) -> void:
	if _picture_manager != null:
		_picture_manager.tint_picture(config)
	elif event_runner != null and not str(config.get("wait_key", "")).is_empty():
		event_runner.notify_picture_effect_finished(str(config.get("wait_key", "")))


func _on_event_erase_picture_requested(config: Dictionary) -> void:
	if _picture_manager != null:
		_picture_manager.erase_picture(int(config.get("picture_id", 1)))


func _on_event_enable_picture_mask_requested(config: Dictionary) -> void:
	if _picture_manager != null:
		_picture_manager.set_picture_mask(
			int(config.get("picture_id", 1)),
			int(config.get("mask_layer", 1))
		)


func _on_event_show_mask_requested(config: Dictionary) -> void:
	if _picture_manager != null:
		_picture_manager.show_mask(
			int(config.get("mask_layer", 1)),
			str(config.get("image_path", "")),
			int(config.get("blend_mode", PictureManager.MASK_BLEND_ADD_VISIBLE))
		)


func _on_event_clear_mask_requested(config: Dictionary) -> void:
	if _picture_manager != null:
		_picture_manager.clear_mask(int(config.get("mask_layer", 1)))


func _on_event_play_map_bgm_requested() -> void:
	_apply_map_bgm_on_enter(_map_data)


func _on_event_quick_notice_requested(top_text: String, main_text: String) -> void:
	if _quick_notice_panel == null:
		return
	var top_clean := top_text.strip_edges()
	var main_clean := main_text.strip_edges()
	if top_clean.is_empty() and main_clean.is_empty():
		return
	if _quick_notice_tween != null and _quick_notice_tween.is_valid():
		_quick_notice_tween.kill()
		_quick_notice_tween = null
	if _quick_notice_top_label != null:
		_quick_notice_top_label.text = top_clean
		_quick_notice_top_label.visible = not top_clean.is_empty()
	if _quick_notice_main_label != null:
		_quick_notice_main_label.text = main_clean
		_quick_notice_main_label.visible = not main_clean.is_empty()
	_quick_notice_panel.visible = true
	_quick_notice_panel.modulate.a = 0.0
	if is_inside_tree():
		_quick_notice_tween = create_tween()
		_quick_notice_tween.tween_property(_quick_notice_panel, "modulate:a", 1.0, 0.2)
		_quick_notice_tween.tween_interval(2.4)
		_quick_notice_tween.tween_property(_quick_notice_panel, "modulate:a", 0.0, 0.4)
		_quick_notice_tween.tween_callback(func() -> void:
			if _quick_notice_panel != null:
				_quick_notice_panel.visible = false
		)
	else:
		_quick_notice_panel.modulate.a = 1.0


func _on_event_recollection_effect_requested(config: Dictionary) -> void:
	if _recollection_active and _recollection_notify_wait and event_runner != null:
		_recollection_notify_wait = false
		event_runner.notify_screen_effect_finished("recollection")
	var action := "hide" if str(config.get("action", "show")) == "hide" else "show"
	var dur := maxi(0, int(config.get("duration_frames", 30)))
	var wait_flag := bool(config.get("wait_for_completion", true))
	var target := 1.0 if action == "show" else 0.0
	if dur <= 0:
		_recollection_active = false
		_recollection_notify_wait = false
		_apply_recollection_visual(target)
		if wait_flag and event_runner != null:
			event_runner.notify_screen_effect_finished("recollection")
		return
	_recollection_start = _recollection_current
	_recollection_target = target
	_recollection_dur_frames = float(dur)
	_recollection_elapsed_frames = 0.0
	_recollection_active = true
	_recollection_notify_wait = wait_flag


func _on_event_letterbox_effect_requested(config: Dictionary) -> void:
	if _letterbox_active and _letterbox_notify_wait and event_runner != null:
		_letterbox_notify_wait = false
		event_runner.notify_screen_effect_finished("letterbox")
	var action := "hide" if str(config.get("action", "show")) == "hide" else "show"
	var dur := maxi(0, int(config.get("duration_frames", 30)))
	var wait_flag := bool(config.get("wait_for_completion", true))
	var target := 1.0 if action == "show" else 0.0
	if dur <= 0:
		_letterbox_active = false
		_letterbox_notify_wait = false
		_apply_letterbox_visual(target)
		if wait_flag and event_runner != null:
			event_runner.notify_screen_effect_finished("letterbox")
		return
	_letterbox_start = _letterbox_current
	_letterbox_target = target
	_letterbox_dur_frames = float(dur)
	_letterbox_elapsed_frames = 0.0
	_letterbox_active = true
	_letterbox_notify_wait = wait_flag


func _on_event_map_light_changed() -> void:
	_update_map_light_visual()


func _ensure_event_animation_player() -> BattleAnimationPlayer:
	if _event_animation_player != null and is_instance_valid(_event_animation_player):
		return _event_animation_player
	_event_animation_layer = CanvasLayer.new()
	_event_animation_layer.name = "EventAnimationLayer"
	_event_animation_layer.layer = 40
	add_child(_event_animation_layer)
	_event_animation_player = BattleAnimationPlayer.new()
	_event_animation_player.name = "EventAnimationPlayer"
	_event_animation_layer.add_child(_event_animation_player)
	return _event_animation_player


func _resolve_map_animation_anchor(pt: Dictionary, anchor_pos: int, event_scope_key: String) -> Variant:
	if map_view == null:
		return null
	var mode := str(pt.get("mode", ""))
	var target_node: MapCharacterNode = null
	match mode:
		"player":
			target_node = map_view.get_player_node()
		"this_event":
			var parts := event_scope_key.split("::")
			if parts.size() >= 2:
				target_node = map_view.find_event_node_by_id(parts[parts.size() - 1])
		"event_id":
			target_node = map_view.find_event_node_by_id(str(pt.get("event_id", "")).strip_edges())
		_:
			return null
	if target_node == null:
		return null
	return target_node.get_animation_anchor_canvas_pos(anchor_pos)


func _on_event_show_animation_requested(config: Dictionary, event_scope_key: String) -> void:
	var wait_key := str(config.get("wait_key", ""))
	var anim_set_id := str(config.get("animation_set_id", "")).strip_edges()
	var notify_done := func() -> void:
		if not wait_key.is_empty() and event_runner != null:
			event_runner.notify_animation_finished(wait_key)

	if anim_set_id.is_empty():
		notify_done.call()
		return
	if _event_anim_set_db == null:
		_event_anim_set_db = DatabaseStorage.load_database(DatabaseStorage.ANIMATION_SET_DB_FILE) as AnimationSetDatabase
	if _event_anim_part_db == null:
		_event_anim_part_db = DatabaseStorage.load_database(DatabaseStorage.ANIMATION_PART_DB_FILE) as AnimationPartDatabase
	if _event_anim_se_db == null:
		_event_anim_se_db = DatabaseStorage.load_audio_database(DatabaseStorage.AUDIO_CATEGORY_SE)
	if _event_anim_set_db == null or _event_anim_part_db == null:
		notify_done.call()
		return
	var anim_set: AnimationSetData = _event_anim_set_db.get_set_by_id(anim_set_id)
	if anim_set == null:
		notify_done.call()
		return

	var screen_center := get_viewport().get_visible_rect().size * 0.5
	var resolver := func(pt: Dictionary, anchor_pos: int) -> Variant:
		return _resolve_map_animation_anchor(pt, anchor_pos, event_scope_key)
	var sp := MapEventCommand.normalize_animation_point(config.get("start_point", {}), "start", false)
	var mid_on := bool(config.get("mid_enabled", false))
	var mp := MapEventCommand.normalize_animation_point(config.get("mid_point", {}), "mid", false)
	var ep := MapEventCommand.normalize_animation_point(config.get("end_point", {}), "end", false)

	var p_start := MapEventCommand.resolve_animation_point_position(sp, false, _runtime_session, resolver, screen_center, screen_center)
	var p_mid := MapEventCommand.resolve_animation_point_position(mp, false, _runtime_session, resolver, screen_center, p_start) if mid_on else p_start
	var p_end := MapEventCommand.resolve_animation_point_position(ep, false, _runtime_session, resolver, screen_center, p_start, p_mid, mid_on)

	var player := _ensure_event_animation_player()
	player.play_animation_set_with_points(anim_set, p_start, mid_on, p_mid, p_end, _event_anim_part_db, _event_anim_se_db, notify_done)


## 場所移動・バトル開始・周回リセット共通の画面遷移演出実行ヘルパ
func _play_screen_transition(
		transition_type: int,
		fade_color: Color,
		midpoint_callback: Callable,
		out_duration_sec: float = 0.35,
		in_duration_sec: float = 0.30) -> void:
	if _transition_overlay == null:
		if midpoint_callback.is_valid():
			midpoint_callback.call()
		return
	if ui_layer != null and _transition_overlay.get_parent() == ui_layer:
		ui_layer.move_child(_transition_overlay, ui_layer.get_child_count() - 1)
	await _transition_overlay.play_transition(
		transition_type,
		fade_color,
		midpoint_callback,
		out_duration_sec,
		in_duration_sec
	)


func _on_event_fadeout_screen_requested(config: Dictionary) -> void:
	if _ev_fade_active and _ev_fade_notify_wait and event_runner != null:
		_ev_fade_notify_wait = false
		event_runner.notify_screen_effect_finished("fade")
	var dur := maxi(0, int(config.get("duration_frames", 30)))
	var wait_flag := bool(config.get("wait_for_completion", true))
	var tr_type := _ScreenTransitionHelper.clamp_transition_type(int(config.get("transition_type", _ScreenTransitionHelper.TransitionType.SIMPLE_SWITCH)))
	var r := clampi(int(config.get("color_r", 0)), 0, 255)
	var g := clampi(int(config.get("color_g", 0)), 0, 255)
	var b := clampi(int(config.get("color_b", 0)), 0, 255)
	_ev_fade_color = _ScreenTransitionHelper.make_color_from_rgb(r, g, b)
	_ev_fade_transition_type = tr_type
	_ev_fade_is_fade_in = false
	if _runtime_session != null:
		_runtime_session.set_screen_faded_out(true, r, g, b)
	if dur <= 0 or tr_type == _ScreenTransitionHelper.TransitionType.INSTANT_SWITCH:
		_ev_fade_active = false
		_ev_fade_notify_wait = false
		if _event_fade_overlay != null:
			_event_fade_overlay.set_solid_color(_ev_fade_color, true)
		if wait_flag and event_runner != null:
			event_runner.notify_screen_effect_finished("fade")
		return
	_ev_fade_dur_frames = float(dur)
	_ev_fade_elapsed_frames = 0.0
	_ev_fade_active = true
	_ev_fade_notify_wait = wait_flag
	if _event_fade_overlay != null:
		_event_fade_overlay.begin_effect(tr_type, _ev_fade_color, false, null, false)


func _on_event_fadein_screen_requested(config: Dictionary) -> void:
	if _ev_fade_active and _ev_fade_notify_wait and event_runner != null:
		_ev_fade_notify_wait = false
		event_runner.notify_screen_effect_finished("fade")
	var dur := maxi(0, int(config.get("duration_frames", 30)))
	var wait_flag := bool(config.get("wait_for_completion", true))
	var tr_type := _ScreenTransitionHelper.clamp_transition_type(int(config.get("transition_type", _ScreenTransitionHelper.TransitionType.SIMPLE_SWITCH)))
	var base_col := _event_fade_overlay.get_current_color() if _event_fade_overlay != null else _ev_fade_color
	if _runtime_session != null:
		var fc: Dictionary = _runtime_session.screen_fade_color
		base_col = _ScreenTransitionHelper.make_color_from_rgb(
			int(fc.get("r", 0)),
			int(fc.get("g", 0)),
			int(fc.get("b", 0))
		)
		_runtime_session.set_screen_faded_out(false)
	_ev_fade_color = Color(base_col.r, base_col.g, base_col.b, 1.0)
	_ev_fade_transition_type = tr_type
	_ev_fade_is_fade_in = true
	if dur <= 0 or tr_type == _ScreenTransitionHelper.TransitionType.INSTANT_SWITCH:
		_ev_fade_active = false
		_ev_fade_notify_wait = false
		if _event_fade_overlay != null:
			_event_fade_overlay.finish_effect(false)
		if wait_flag and event_runner != null:
			event_runner.notify_screen_effect_finished("fade")
		return
	_ev_fade_dur_frames = float(dur)
	_ev_fade_elapsed_frames = 0.0
	_ev_fade_active = true
	_ev_fade_notify_wait = wait_flag
	if _event_fade_overlay != null:
		_event_fade_overlay.begin_effect(tr_type, _ev_fade_color, true, null, false)


func _on_event_tint_screen_requested(config: Dictionary) -> void:
	if _tone_active and _tone_notify_wait and event_runner != null:
		_tone_notify_wait = false
		event_runner.notify_screen_effect_finished("tint")
	var target := Vector4(
		clampf(float(config.get("red", 0.0)), -255.0, 255.0),
		clampf(float(config.get("green", 0.0)), -255.0, 255.0),
		clampf(float(config.get("blue", 0.0)), -255.0, 255.0),
		clampf(float(config.get("gray", 0.0)), 0.0, 255.0)
	)
	var dur := maxi(0, int(config.get("duration_frames", 60)))
	var wait_flag := bool(config.get("wait_for_completion", true))
	if _runtime_session != null:
		_runtime_session.set_screen_tone_state({
			"red": target.x,
			"green": target.y,
			"blue": target.z,
			"gray": target.w,
		})
	if dur <= 0:
		_tone_active = false
		_tone_notify_wait = false
		_apply_screen_tone_visual(target)
		if wait_flag and event_runner != null:
			event_runner.notify_screen_effect_finished("tint")
		return
	_tone_start = _tone_current
	_tone_target = target
	_tone_dur_frames = float(dur)
	_tone_elapsed_frames = 0.0
	_tone_active = true
	_tone_notify_wait = wait_flag


func _on_event_flash_screen_requested(config: Dictionary) -> void:
	if _flash_active and _flash_notify_wait and event_runner != null:
		_flash_notify_wait = false
		event_runner.notify_screen_effect_finished("flash")
	var r := clampi(int(config.get("red", 255)), 0, 255)
	var g := clampi(int(config.get("green", 255)), 0, 255)
	var b := clampi(int(config.get("blue", 255)), 0, 255)
	var strength := clampi(int(config.get("strength", 170)), 0, 255)
	var dur := maxi(0, int(config.get("duration_frames", 30)))
	var wait_flag := bool(config.get("wait_for_completion", true))
	_flash_color = Color(r / 255.0, g / 255.0, b / 255.0, 1.0)
	_flash_start_alpha = strength / 255.0
	if dur <= 0:
		_flash_active = false
		_flash_notify_wait = false
		if _screen_flash_rect != null:
			_screen_flash_rect.visible = false
		if wait_flag and event_runner != null:
			event_runner.notify_screen_effect_finished("flash")
		return
	_flash_dur_frames = float(dur)
	_flash_elapsed_frames = 0.0
	_flash_active = true
	_flash_notify_wait = wait_flag
	if _screen_flash_rect != null:
		_screen_flash_rect.color = Color(_flash_color.r, _flash_color.g, _flash_color.b, _flash_start_alpha)
		_screen_flash_rect.visible = true


func _on_event_shake_screen_requested(config: Dictionary) -> void:
	if _shake_active and _shake_notify_wait and event_runner != null:
		_shake_notify_wait = false
		event_runner.notify_screen_effect_finished("shake")
	var power := clampf(float(config.get("power", 5)), 1.0, 9.0)
	var speed := clampf(float(config.get("speed", 5)), 1.0, 9.0)
	var dur := maxi(0, int(config.get("duration_frames", 60)))
	var wait_flag := bool(config.get("wait_for_completion", true))
	if dur <= 0:
		_shake_active = false
		_shake_notify_wait = false
		_shake_offset = Vector2.ZERO
		if wait_flag and event_runner != null:
			event_runner.notify_screen_effect_finished("shake")
		return
	_shake_power = power
	_shake_speed = speed
	_shake_dur_frames = float(dur)
	_shake_elapsed_frames = 0.0
	_shake_active = true
	_shake_notify_wait = wait_flag


func _update_screen_effects(delta: float) -> void:
	var df := delta * 60.0
	if _ev_fade_active:
		_ev_fade_elapsed_frames += df
		var t := clampf(_ev_fade_elapsed_frames / maxf(1.0, _ev_fade_dur_frames), 0.0, 1.0)
		if _event_fade_overlay != null:
			_event_fade_overlay.set_effect_progress(t)
		if t >= 1.0:
			_ev_fade_active = false
			if _event_fade_overlay != null:
				_event_fade_overlay.finish_effect(not _ev_fade_is_fade_in)
			if _ev_fade_notify_wait and event_runner != null:
				_ev_fade_notify_wait = false
				event_runner.notify_screen_effect_finished("fade")

	if _tone_active:
		_tone_elapsed_frames += df
		var t := clampf(_tone_elapsed_frames / maxf(1.0, _tone_dur_frames), 0.0, 1.0)
		_apply_screen_tone_visual(_tone_start.lerp(_tone_target, t))
		if t >= 1.0:
			_tone_active = false
			if _tone_notify_wait and event_runner != null:
				_tone_notify_wait = false
				event_runner.notify_screen_effect_finished("tint")

	if _flash_active:
		_flash_elapsed_frames += df
		var t := clampf(_flash_elapsed_frames / maxf(1.0, _flash_dur_frames), 0.0, 1.0)
		var alpha := lerpf(_flash_start_alpha, 0.0, t)
		if _screen_flash_rect != null:
			_screen_flash_rect.color = Color(_flash_color.r, _flash_color.g, _flash_color.b, alpha)
			_screen_flash_rect.visible = (alpha > 0.001)
		if t >= 1.0:
			_flash_active = false
			if _screen_flash_rect != null:
				_screen_flash_rect.visible = false
			if _flash_notify_wait and event_runner != null:
				_flash_notify_wait = false
				event_runner.notify_screen_effect_finished("flash")

	if _shake_active:
		_shake_elapsed_frames += df
		var t := clampf(_shake_elapsed_frames / maxf(1.0, _shake_dur_frames), 0.0, 1.0)
		var amp := _shake_power * 2.2 * (1.0 - t * 0.25)
		var freq := 8.0 + _shake_speed * 6.0
		var sec := _shake_elapsed_frames / 60.0
		_shake_offset = Vector2(sin(sec * freq * TAU) * amp, cos(sec * freq * 0.65 * TAU) * amp * 0.25)
		if t >= 1.0:
			_shake_active = false
			_shake_offset = Vector2.ZERO
			if _shake_notify_wait and event_runner != null:
				_shake_notify_wait = false
				event_runner.notify_screen_effect_finished("shake")

	if _recollection_active:
		_recollection_elapsed_frames += df
		var rt := clampf(_recollection_elapsed_frames / maxf(1.0, _recollection_dur_frames), 0.0, 1.0)
		_apply_recollection_visual(lerpf(_recollection_start, _recollection_target, rt))
		if rt >= 1.0:
			_recollection_active = false
			if _recollection_notify_wait and event_runner != null:
				_recollection_notify_wait = false
				event_runner.notify_screen_effect_finished("recollection")

	if _letterbox_active:
		_letterbox_elapsed_frames += df
		var lt := clampf(_letterbox_elapsed_frames / maxf(1.0, _letterbox_dur_frames), 0.0, 1.0)
		_apply_letterbox_visual(lerpf(_letterbox_start, _letterbox_target, lt))
		if lt >= 1.0:
			_letterbox_active = false
			if _letterbox_notify_wait and event_runner != null:
				_letterbox_notify_wait = false
				event_runner.notify_screen_effect_finished("letterbox")
	elif _letterbox_current > 0.001:
		# ウィンドウサイズ変更時にも黒帯幅・高さを追従させる
		_apply_letterbox_visual(_letterbox_current)

	_update_map_light_visual()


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


func _apply_map_bgs_on_enter(m_data: MapData) -> void:
	if m_data == null:
		return
	var target_bgs := m_data.bgs_id.strip_edges()
	if target_bgs.is_empty():
		return
	if target_bgs == AudioManager.NONE_AUDIO_ID:
		AudioManager.stop_bgs()
		return
	var bgs_db: AudioDatabase = _runtime_session.bgs_db if _runtime_session != null else null
	AudioManager.play_bgs(target_bgs, false, bgs_db)


func _apply_map_weather_on_enter(m_data: MapData) -> void:
	if m_data == null or _weather_layer == null:
		return
	if m_data.weather_type == MapData.WEATHER_KEEP:
		return
	var w_type := clampi(m_data.weather_type, MapWeatherLayer.WEATHER_NONE, MapWeatherLayer.WEATHER_SNOW)
	var w_pow := m_data.get_clamped_weather_power()
	_weather_layer.set_weather(w_type, w_pow, 0)
	if _runtime_session != null:
		_runtime_session.set_weather_state(_weather_layer.get_weather_state())


func _sync_camera_immediately() -> void:
	var player := map_view.get_player_node()
	if player == null or _map_data == null:
		return
	var ts := _tileset_data.tile_size if _tileset_data != null else 32
	var center := player.get_logical_pixel_pos() + Vector2(ts * 0.5, ts * 0.5) + _map_scroll_offset + _shake_offset
	camera.position = center
	var vp_size := get_viewport_rect().size
	if vp_size.x <= 1.0 or vp_size.y <= 1.0:
		vp_size = Vector2(1280.0, 720.0)
	var zoom_x := maxf(0.1, camera.zoom.x)
	var zoom_y := maxf(0.1, camera.zoom.y)
	map_view.sync_loop_render_for_camera(center, Vector2(vp_size.x / zoom_x, vp_size.y / zoom_y))


func _update_status_label() -> void:
	_refresh_map_name_window(false)


## 画面上部の既存横長ウィンドウ（TopBar/PanelContainer）によるマップ名表示を更新する。
## ・初期状態は ON（MapRuntimeSession.map_name_display_enabled = true）
## ・マップ名が空文字または表示無効フラグOFFのときはウィンドウを非表示にする
## ・別マップへ移動した場合は新しいマップ名で即座に上書きする
func _refresh_map_name_window(is_map_changed: bool = false) -> void:
	if status_label == null:
		return
	var raw_map_name := _map_data.map_name.strip_edges() if _map_data != null else ""
	var display_enabled := (_runtime_session == null or _runtime_session.map_name_display_enabled)
	var should_show := display_enabled and (not raw_map_name.is_empty())
	var has_dev_controls := (editor_btn != null and editor_btn.visible)

	if not should_show:
		if _map_name_tween != null and _map_name_tween.is_valid():
			_map_name_tween.kill()
			_map_name_tween = null
		_last_displayed_map_name = ""
		status_label.text = ""
		if not has_dev_controls:
			if top_bar_panel != null:
				top_bar_panel.visible = false
			if top_bar_margin != null:
				top_bar_margin.visible = false
		return

	if top_bar_margin != null:
		top_bar_margin.visible = true
	if top_bar_panel != null:
		top_bar_panel.visible = true

	# プレイヤー用ランタイムビルド時またはゲームタイトルからのプレイ時はマップ名のみを表示
	if BuildMode.is_player_runtime_build() or GameSessionManager.launched_from_game_title:
		status_label.text = raw_map_name
	elif _map_data != null:
		var player := map_view.get_player_node() if map_view != null else null
		var pos := player.grid_pos if player != null else _map_data.player_start_pos
		status_label.text = "%s (%dx%d) | 位置: (%d, %d) | ズーム: 150%% | 移動: 矢印/WASD | 調べる: Enter | メニュー: Esc/X" % [
			raw_map_name,
			_map_data.width,
			_map_data.height,
			pos.x,
			pos.y,
		]

	if is_map_changed or raw_map_name != _last_displayed_map_name:
		_last_displayed_map_name = raw_map_name
		if _map_name_tween != null and _map_name_tween.is_valid():
			_map_name_tween.kill()
			_map_name_tween = null
		if top_bar_panel != null and not has_dev_controls and is_inside_tree():
			top_bar_panel.modulate.a = 0.25
			_map_name_tween = create_tween()
			_map_name_tween.tween_property(top_bar_panel, "modulate:a", 1.0, 0.18)
		elif top_bar_panel != null:
			top_bar_panel.modulate.a = 1.0
