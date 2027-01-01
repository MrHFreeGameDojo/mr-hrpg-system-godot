extends Control

## 簡易マップ＆タイル通行判定 (○/✕/☆) エディター。
## レイヤー1/2/3の描画、タイル通行判定設定、プレイヤー初期位置・イベント配置を統合編集できる。

const TITLE_SCENE_PATH := "res://editor/scenes/title_scene.tscn"
const MAP_TEST_SCENE_PATH := "res://core/scenes/map/map_prototype_scene.tscn"
const _DisplayWindowHelper := preload("res://core/scripts/common/display_window_helper.gd")
const _EditorUiThemeHelper := preload("res://editor/scripts/editor_ui_theme_helper.gd")
const _TouchUiHelper := preload("res://core/scripts/common/touch_ui_helper.gd")
const _EditorTouchAndKeyboardHelper := preload("res://editor/scripts/editor_touch_and_keyboard_helper.gd")
const ZOOM_LEVELS: Array[float] = [0.25, 0.5, 0.75, 1.0, 1.25, 1.5, 2.0, 3.0]
const UNIFIED_SIDE_PANEL_WIDTH := 300

enum EditMode {
	LAYER1 = 1,
	LAYER2 = 2,
	LAYER3 = 3,
	PASSABILITY = 4,
	ENTITIES = 5,
	REGION = 6,
}

enum DrawTool {
	PENCIL = 0,
	RECT = 1,
	FILL = 2,
}

@onready var status_label: Label = $MarginContainer/RootVBox/HeaderBar/StatusLabel
@onready var scan_ref_btn: Button = $MarginContainer/RootVBox/HeaderBar/ScanRefButton
@onready var save_btn: Button = $MarginContainer/RootVBox/HeaderBar/SaveButton
@onready var test_btn: Button = $MarginContainer/RootVBox/HeaderBar/TestButton
@onready var back_btn: Button = $MarginContainer/RootVBox/HeaderBar/BackButton

@onready var mode_layer1_btn: Button = $MarginContainer/RootVBox/MainHBox/LeftPanel/LeftVBox/ModeGrid/Layer1Btn
@onready var mode_layer2_btn: Button = $MarginContainer/RootVBox/MainHBox/LeftPanel/LeftVBox/ModeGrid/Layer2Btn
@onready var mode_layer3_btn: Button = $MarginContainer/RootVBox/MainHBox/LeftPanel/LeftVBox/ModeGrid/Layer3Btn
@onready var mode_pass_btn: Button = $MarginContainer/RootVBox/MainHBox/LeftPanel/LeftVBox/ModeGrid/PassBtn
@onready var mode_entity_btn: Button = $MarginContainer/RootVBox/MainHBox/LeftPanel/LeftVBox/ModeGrid/EntityBtn

@onready var tile_tools_box: VBoxContainer = $MarginContainer/RootVBox/MainHBox/LeftPanel/LeftVBox/TileToolsBox
@onready var tileset_source_box: VBoxContainer = $MarginContainer/RootVBox/MainHBox/LeftPanel/LeftVBox/TileToolsBox/TilesetSourceBox
@onready var tileset_image_opt: OptionButton = $MarginContainer/RootVBox/MainHBox/LeftPanel/LeftVBox/TileToolsBox/TilesetSourceBox/TilesetImageOpt
@onready var tileset_browse_btn: Button = $MarginContainer/RootVBox/MainHBox/LeftPanel/LeftVBox/TileToolsBox/TilesetSourceBox/TilesetHeaderRow/TilesetBrowseBtn
@onready var tileset_path_edit: LineEdit = $MarginContainer/RootVBox/MainHBox/LeftPanel/LeftVBox/TileToolsBox/TilesetSourceBox/TilesetPathRow/TilesetPathEdit
@onready var tileset_apply_btn: Button = $MarginContainer/RootVBox/MainHBox/LeftPanel/LeftVBox/TileToolsBox/TilesetSourceBox/TilesetPathRow/TilesetApplyBtn
@onready var tile_size_spin: SpinBox = $MarginContainer/RootVBox/MainHBox/LeftPanel/LeftVBox/TileToolsBox/TilesetSourceBox/TilesetSpecRow/TileSizeSpin
@onready var tileset_cols_spin: SpinBox = $MarginContainer/RootVBox/MainHBox/LeftPanel/LeftVBox/TileToolsBox/TilesetSourceBox/TilesetSpecRow/TilesetColsSpin
@onready var draw_tool_row: HBoxContainer = $MarginContainer/RootVBox/MainHBox/LeftPanel/LeftVBox/TileToolsBox/DrawToolRow
@onready var tool_pencil_btn: Button = $MarginContainer/RootVBox/MainHBox/LeftPanel/LeftVBox/TileToolsBox/DrawToolRow/PencilBtn
@onready var tool_rect_btn: Button = $MarginContainer/RootVBox/MainHBox/LeftPanel/LeftVBox/TileToolsBox/DrawToolRow/RectBtn
@onready var tool_fill_btn: Button = $MarginContainer/RootVBox/MainHBox/LeftPanel/LeftVBox/TileToolsBox/DrawToolRow/FillBtn
@onready var eraser_btn: Button = $MarginContainer/RootVBox/MainHBox/LeftPanel/LeftVBox/TileToolsBox/ToolRow/EraserBtn
@onready var dim_other_check: CheckBox = $MarginContainer/RootVBox/MainHBox/LeftPanel/LeftVBox/TileToolsBox/ToolRow/DimOtherCheck
@onready var pass_hint_label: Label = $MarginContainer/RootVBox/MainHBox/LeftPanel/LeftVBox/TileToolsBox/PassHintLabel
@onready var pass_quick_row: HBoxContainer = $MarginContainer/RootVBox/MainHBox/LeftPanel/LeftVBox/TileToolsBox/PassQuickRow
@onready var pass_allow_btn: Button = $MarginContainer/RootVBox/MainHBox/LeftPanel/LeftVBox/TileToolsBox/PassQuickRow/AllowBtn
@onready var pass_block_btn: Button = $MarginContainer/RootVBox/MainHBox/LeftPanel/LeftVBox/TileToolsBox/PassQuickRow/BlockBtn
@onready var pass_over_btn: Button = $MarginContainer/RootVBox/MainHBox/LeftPanel/LeftVBox/TileToolsBox/PassQuickRow/OverBtn
@onready var counter_quick_row: HBoxContainer = $MarginContainer/RootVBox/MainHBox/LeftPanel/LeftVBox/TileToolsBox/CounterQuickRow
@onready var counter_toggle_btn: Button = $MarginContainer/RootVBox/MainHBox/LeftPanel/LeftVBox/TileToolsBox/CounterQuickRow/CounterToggleBtn
@onready var counter_click_mode_btn: Button = $MarginContainer/RootVBox/MainHBox/LeftPanel/LeftVBox/TileToolsBox/CounterQuickRow/CounterClickModeBtn
@onready var palette_scroll: ScrollContainer = $MarginContainer/RootVBox/MainHBox/LeftPanel/LeftVBox/TileToolsBox/PaletteScroll
@onready var tileset_palette: TilesetPaletteControl = $MarginContainer/RootVBox/MainHBox/LeftPanel/LeftVBox/TileToolsBox/PaletteScroll/TilesetPalette

@onready var entity_tools_box: ScrollContainer = $MarginContainer/RootVBox/MainHBox/LeftPanel/LeftVBox/EntityToolsScroll
@onready var place_target_opt: OptionButton = $MarginContainer/RootVBox/MainHBox/LeftPanel/LeftVBox/EntityToolsScroll/EntityVBox/PlaceTargetOpt
@onready var player_chip_opt: OptionButton = $MarginContainer/RootVBox/MainHBox/LeftPanel/LeftVBox/EntityToolsScroll/EntityVBox/PlayerChipOpt
@onready var refresh_chips_btn: Button = $MarginContainer/RootVBox/MainHBox/LeftPanel/LeftVBox/EntityToolsScroll/EntityVBox/ChipActionRow/RefreshChipsBtn
@onready var import_chip_btn: Button = $MarginContainer/RootVBox/MainHBox/LeftPanel/LeftVBox/EntityToolsScroll/EntityVBox/ChipActionRow/ImportChipBtn
@onready var event_list: ItemList = $MarginContainer/RootVBox/MainHBox/LeftPanel/LeftVBox/EntityToolsScroll/EntityVBox/EventList
@onready var add_event_btn: Button = $MarginContainer/RootVBox/MainHBox/LeftPanel/LeftVBox/EntityToolsScroll/EntityVBox/EventBtnRow/AddEventBtn
@onready var del_event_btn: Button = $MarginContainer/RootVBox/MainHBox/LeftPanel/LeftVBox/EntityToolsScroll/EntityVBox/EventBtnRow/DelEventBtn
@onready var ev_name_edit: LineEdit = $MarginContainer/RootVBox/MainHBox/LeftPanel/LeftVBox/EntityToolsScroll/EntityVBox/EvNameEdit
@onready var ev_pos_label: Label = $MarginContainer/RootVBox/MainHBox/LeftPanel/LeftVBox/EntityToolsScroll/EntityVBox/EvPosLabel
@onready var ev_chip_opt: OptionButton = $MarginContainer/RootVBox/MainHBox/LeftPanel/LeftVBox/EntityToolsScroll/EntityVBox/EvChipOpt
@onready var ev_dir_opt: OptionButton = $MarginContainer/RootVBox/MainHBox/LeftPanel/LeftVBox/EntityToolsScroll/EntityVBox/EvDirOpt
@onready var ev_move_opt: OptionButton = $MarginContainer/RootVBox/MainHBox/LeftPanel/LeftVBox/EntityToolsScroll/EntityVBox/EvMoveOpt
var _ev_move_speed_opt: OptionButton = null
var _ev_move_freq_opt: OptionButton = null
@onready var ev_through_check: CheckBox = $MarginContainer/RootVBox/MainHBox/LeftPanel/LeftVBox/EntityToolsScroll/EntityVBox/EvThroughCheck
@onready var ev_msg_edit: TextEdit = $MarginContainer/RootVBox/MainHBox/LeftPanel/LeftVBox/EntityToolsScroll/EntityVBox/EvMsgEdit

@onready var map_name_edit: LineEdit = $MarginContainer/RootVBox/MainHBox/RightVBox/CanvasToolBar/MapNameEdit
@onready var map_tileset_opt: OptionButton = $MarginContainer/RootVBox/MainHBox/RightVBox/CanvasToolBar/MapTilesetOpt
@onready var open_tileset_db_btn: Button = $MarginContainer/RootVBox/MainHBox/RightVBox/CanvasToolBar/OpenTilesetDbBtn
@onready var width_spin: SpinBox = $MarginContainer/RootVBox/MainHBox/RightVBox/CanvasToolBar2/WidthSpin
@onready var height_spin: SpinBox = $MarginContainer/RootVBox/MainHBox/RightVBox/CanvasToolBar2/HeightSpin
@onready var resize_btn: Button = $MarginContainer/RootVBox/MainHBox/RightVBox/CanvasToolBar2/ResizeBtn
@onready var zoom_btn: Button = $MarginContainer/RootVBox/MainHBox/RightVBox/CanvasToolBar2/ZoomBtn
@onready var pass_overlay_check: CheckBox = $MarginContainer/RootVBox/MainHBox/RightVBox/CanvasToolBar2/PassOverlayCheck
@onready var pan_mode_check: CheckBox = $MarginContainer/RootVBox/MainHBox/RightVBox/CanvasToolBar2/PanModeCheck

@onready var viewport_container: SubViewportContainer = $MarginContainer/RootVBox/MainHBox/RightVBox/ViewportPanel/SubViewportContainer
@onready var sub_viewport: SubViewport = $MarginContainer/RootVBox/MainHBox/RightVBox/ViewportPanel/SubViewportContainer/SubViewport
@onready var map_view: MapViewNode = $MarginContainer/RootVBox/MainHBox/RightVBox/ViewportPanel/SubViewportContainer/SubViewport/MapViewNode
@onready var editor_overlay: MapEditorOverlayNode = $MarginContainer/RootVBox/MainHBox/RightVBox/ViewportPanel/SubViewportContainer/SubViewport/EditorOverlay
@onready var canvas_camera: Camera2D = $MarginContainer/RootVBox/MainHBox/RightVBox/ViewportPanel/SubViewportContainer/SubViewport/Camera2D

var _map_data: MapData = null
var _tileset_db: TilesetDatabase = null
var _tileset_data: MapTilesetData = null
var _system_db: GameSystemDatabase = null
var _map_entries: Array[Dictionary] = []
var _current_map_id: String = ""
var _edit_mode: int = EditMode.LAYER1
var _draw_tool: int = DrawTool.PENCIL
var _selected_tile_id: int = 3
var _selected_region_id: int = 1
var _is_eraser: bool = false

# リージョン編集・通行拡張 UI
var _mode_region_btn: Button = null
var _region_overlay_check: CheckBox = null
var _pass_quick_row2: HBoxContainer = null
var _region_panel_box: VBoxContainer = null
var _region_id_spin: SpinBox = null
var _region_color_swatch: ColorRect = null
var _region_quick_buttons: Dictionary = {}
var _encounter_region_dialog: AcceptDialog = null
var _encounter_region_entry_idx: int = -1
var _encounter_region_checks: Dictionary = {}
var _encounter_region_custom_spin: SpinBox = null
var _encounter_region_selected_set: Dictionary = {}
var _is_dirty: bool = false
var _is_rebuilding_ui: bool = false
var _selected_event_idx: int = -1
var _selected_page_idx: int = 0
var _charachip_paths: PackedStringArray = PackedStringArray()
var _tileset_paths: PackedStringArray = PackedStringArray()
var _tileset_file_dialog: FileDialog = null
var _chip_import_dialog: FileDialog = null
var _scan_ref_dialog: AcceptDialog = null
var _scan_ref_include_code_check: CheckBox = null
var _scan_ref_text: TextEdit = null
var _material_manager_btn: Button = null
var _material_manager_dialog: MaterialManagerDialog = null
var _tileset_db_dialog: AcceptDialog = null
var _tileset_db_panel: TilesetDatabaseEditorPanel = null
var _event_cmd_editor: MapEventCommandEditor = null
var _ev_edit_commands_btn: Button = null
var _unsaved_dialog: AcceptDialog = null
var _charachip_picker_dialog: CharachipPickerDialog = null
var _player_chip_preview_tex: TextureRect = null
var _player_chip_preview_empty: Label = null
var _player_chip_preview_name: Label = null
var _player_chip_pick_btn: Button = null
var _ev_graphic_preview_row: HBoxContainer = null
var _ev_graphic_preview_tex: TextureRect = null
var _ev_graphic_preview_empty: Label = null
var _ev_graphic_preview_name: Label = null
var _ev_chip_pick_btn: Button = null

# 複数マップ管理 UI
var _map_list: ItemList = null
var _map_id_label: Label = null
var _del_map_btn: Button = null
var _set_start_map_btn: Button = null

# エンカウント設定 UI
var _encounter_btn: Button = null
var _encounter_dialog: AcceptDialog = null
var _encounter_steps_spin: SpinBox = null
var _encounter_list_box: VBoxContainer = null
var _enemy_troop_db: EnemyTroopDatabase = null
# マップ BGM / BGS 設定 UI
var _bgm_db: AudioDatabase = null
var _bgs_db: AudioDatabase = null
var _map_bgm_btn: Button = null
var _map_battle_bg_btn: Button = null
var _map_battle_bg_dialog: AcceptDialog = null
var _map_battle_bg_default_opt: OptionButton = null
var _map_battle_bg_opt_ids: PackedStringArray = PackedStringArray()
var _map_battle_bg_tag_spin: SpinBox = null
var _map_battle_bg_tag_opt: OptionButton = null
var _map_battle_bg_tag_list_box: VBoxContainer = null
var _battle_bg_db: BattleBackgroundDatabase = null
var _map_bgm_dialog: AcceptDialog = null
var _map_bgm_opt: OptionButton = null
var _map_bgm_opt_ids: PackedStringArray = PackedStringArray()
var _map_bgs_mode_opt: OptionButton = null
var _map_bgs_db_row: HBoxContainer = null
var _map_bgs_opt: OptionButton = null
var _map_bgs_opt_ids: PackedStringArray = PackedStringArray()
# マップ 遠景・フォグ設定 UI
var _map_backdrop_btn: Button = null
var _map_backdrop_dialog: AcceptDialog = null
var _map_backdrop_tab: TabContainer = null
var _backdrop_rows: Dictionary = {} # "panorama" | "fog" -> Array[Dictionary]
# マップ設定（統合ダイアログ：天候・ループ / BGM / 遠景・フォグ / エンカウント / 戦闘背景）UI
var _map_settings_btn: Button = null
var _map_settings_dialog: AcceptDialog = null
var _map_settings_tabs: TabContainer = null
var _map_weather_opt: OptionButton = null
var _map_weather_power_spin: SpinBox = null
var _map_loop_h_check: CheckBox = null
var _map_loop_v_check: CheckBox = null

# イベントページ・拡張設定 UI
var _ev_page_opt: OptionButton = null
var _ev_page_add_btn: Button = null
var _ev_page_dup_btn: Button = null
var _ev_page_del_btn: Button = null
var _ev_graphic_type_opt: OptionButton = null
var _ev_tile_row: HBoxContainer = null
var _ev_tile_id_spin: SpinBox = null
var _ev_tile_pick_btn: Button = null
var _ev_half_left_check: CheckBox = null
var _ev_half_up_check: CheckBox = null
var _ev_trigger_opt: OptionButton = null
var _ev_hit_expand_box: VBoxContainer = null
var _ev_hit_up_spin: SpinBox = null
var _ev_hit_down_spin: SpinBox = null
var _ev_hit_left_spin: SpinBox = null
var _ev_hit_right_spin: SpinBox = null
var _ev_cond_btn: Button = null
var _ev_cond_dialog: AcceptDialog = null
var _ev_cond_list_box: VBoxContainer = null
var _ev_cond_add_opt: OptionButton = null
var _cond_db_cache: Dictionary = {}
var _zoom_150: bool = true
var _zoom_index: int = 5 # ZOOM_LEVELS[5] == 1.5
var _is_painting: bool = false
var _is_rect_dragging: bool = false
var _rect_start_pos: Vector2i = Vector2i.ZERO
var _rect_end_pos: Vector2i = Vector2i.ZERO
var _paint_erase: bool = false
var _is_panning: bool = false
var _space_pan_held: bool = false
var _last_pan_mouse: Vector2 = Vector2.ZERO
var _side_split: VSplitContainer = null
var _map_list_panel: PanelContainer = null
var _toggle_side_btn: Button = null
var _toggle_map_list_btn: Button = null
var _toggle_toolbar_btn: Button = null
var _tileset_source_toggle_btn: Button = null
var _viewport_hscroll: HScrollBar = null
var _viewport_vscroll: VScrollBar = null
var _is_syncing_scrollbars: bool = false


func _ready() -> void:
	_DisplayWindowHelper.apply_editor_window_mode(get_tree())
	_EditorUiThemeHelper.apply_editor_theme(self)
	_TouchUiHelper.apply_scrollbar_theme(self)
	_EditorTouchAndKeyboardHelper.attach_to(self)
	_setup_material_manager_ui()
	scan_ref_btn.pressed.connect(_on_scan_ref_pressed)
	save_btn.pressed.connect(_save_all)
	test_btn.pressed.connect(func() -> void:
		AudioManager.stop_all_audio()
		if _save_all():
			GameSessionManager.launched_from_game_title = false
			get_tree().change_scene_to_file(MAP_TEST_SCENE_PATH)
	)
	back_btn.pressed.connect(_on_back_pressed)

	mode_layer1_btn.pressed.connect(func() -> void: _set_edit_mode(EditMode.LAYER1))
	mode_layer2_btn.pressed.connect(func() -> void: _set_edit_mode(EditMode.LAYER2))
	mode_layer3_btn.pressed.connect(func() -> void: _set_edit_mode(EditMode.LAYER3))
	mode_pass_btn.pressed.connect(func() -> void: _set_edit_mode(EditMode.PASSABILITY))
	mode_entity_btn.pressed.connect(func() -> void: _set_edit_mode(EditMode.ENTITIES))

	tool_pencil_btn.pressed.connect(func() -> void: _set_draw_tool(DrawTool.PENCIL))
	tool_rect_btn.pressed.connect(func() -> void: _set_draw_tool(DrawTool.RECT))
	tool_fill_btn.pressed.connect(func() -> void: _set_draw_tool(DrawTool.FILL))

	eraser_btn.toggled.connect(func(pressed: bool) -> void:
		_is_eraser = pressed
		_sync_region_palette_selection()
		_update_pass_hint()
	)
	dim_other_check.toggled.connect(func(_pressed: bool) -> void:
		_apply_layer_dimming()
	)
	pass_allow_btn.pressed.connect(func() -> void: _apply_pass_to_selected_tile(MapTilesetData.Passability.ALLOW))
	pass_block_btn.pressed.connect(func() -> void: _apply_pass_to_selected_tile(MapTilesetData.Passability.BLOCK))
	pass_over_btn.pressed.connect(func() -> void: _apply_pass_to_selected_tile(MapTilesetData.Passability.OVER))
	counter_toggle_btn.toggled.connect(_on_counter_toggle_btn_toggled)
	counter_click_mode_btn.toggled.connect(func(pressed: bool) -> void:
		tileset_palette.counter_edit_mode = pressed
		_update_pass_hint()
	)

	tileset_palette.tile_selected.connect(func(tid: int) -> void:
		_selected_tile_id = tid
		_is_eraser = false
		eraser_btn.set_pressed_no_signal(false)
		_update_pass_hint()
	)
	tileset_palette.tile_passability_cycled.connect(func(_tid: int, _new_p: int) -> void:
		_mark_dirty()
		map_view.refresh_tile_layers()
		editor_overlay.queue_redraw()
		_update_pass_hint()
	)
	tileset_palette.tile_counter_toggled.connect(func(_tid: int, _enabled: bool) -> void:
		_mark_dirty()
		map_view.refresh_tile_layers()
		editor_overlay.queue_redraw()
		_update_pass_hint()
	)

	_setup_map_list_panel()
	_setup_region_and_pass_controls()
	_setup_tileset_controls()
	_setup_entity_controls()
	_setup_canvas_toolbar()
	_setup_viewport_scrollbars()
	_setup_auxiliary_dialogs()
	_setup_unsaved_confirm_dialog()
	map_view.show_editor_special_tiles = true
	map_view.is_editor_preview = true
	viewport_container.gui_input.connect(_on_viewport_gui_input)

	_load_data()
	_sync_unified_side_panel_width()
	_set_edit_mode(EditMode.LAYER1)
	_center_camera()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var kev := event as InputEventKey
		if kev.keycode == KEY_SPACE:
			var focus_owner := get_viewport().gui_get_focus_owner()
			var typing := (focus_owner is LineEdit or focus_owner is TextEdit)
			if not typing:
				_space_pan_held = kev.pressed
		if kev.pressed and not kev.echo:
			if kev.ctrl_pressed and kev.keycode == KEY_S:
				_save_all()
				get_viewport().set_input_as_handled()


func _setup_tileset_controls() -> void:
	tileset_image_opt.item_selected.connect(func(idx: int) -> void:
		if _is_rebuilding_ui or _tileset_data == null:
			return
		if idx >= 0 and idx < _tileset_paths.size():
			_apply_tileset_texture_path(_tileset_paths[idx])
	)
	tileset_browse_btn.pressed.connect(func() -> void:
		if _tileset_file_dialog != null:
			_tileset_file_dialog.popup_centered_ratio(0.7)
	)
	tileset_apply_btn.pressed.connect(func() -> void:
		_apply_tileset_texture_path(tileset_path_edit.text)
	)
	tileset_path_edit.text_submitted.connect(func(new_text: String) -> void:
		_apply_tileset_texture_path(new_text)
	)
	tile_size_spin.value_changed.connect(func(val: float) -> void:
		if _is_rebuilding_ui or _tileset_data == null:
			return
		_tileset_data.tile_size = maxi(8, int(val))
		_refresh_after_tileset_change()
	)
	tileset_cols_spin.value_changed.connect(func(val: float) -> void:
		if _is_rebuilding_ui or _tileset_data == null:
			return
		_tileset_data.columns = maxi(1, int(val))
		_refresh_after_tileset_change()
	)


func _setup_auxiliary_dialogs() -> void:
	_tileset_file_dialog = FileDialog.new()
	_tileset_file_dialog.title = "タイルセット画像を選択"
	_tileset_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_tileset_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_tileset_file_dialog.filters = PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp ; 画像ファイル"])
	_tileset_file_dialog.file_selected.connect(_on_tileset_file_selected)
	add_child(_tileset_file_dialog)

	_chip_import_dialog = FileDialog.new()
	_chip_import_dialog.title = "ゲームフォルダへ追加するキャラチップ画像を選択"
	_chip_import_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_chip_import_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_chip_import_dialog.filters = PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp ; 画像ファイル"])
	_chip_import_dialog.file_selected.connect(_on_charachip_file_imported)
	add_child(_chip_import_dialog)

	_scan_ref_dialog = AcceptDialog.new()
	_scan_ref_dialog.title = "参照検索: rtp/notprodact"
	_scan_ref_dialog.min_size = Vector2(760, 460)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	_scan_ref_include_code_check = CheckBox.new()
	_scan_ref_include_code_check.text = "スクリプト・シーン (.gd / .tscn) 内の定義やデフォルト値も含める"
	_scan_ref_include_code_check.button_pressed = false
	_scan_ref_include_code_check.toggled.connect(func(_pressed: bool) -> void:
		_run_notprodact_reference_scan()
	)
	vbox.add_child(_scan_ref_include_code_check)

	_scan_ref_text = TextEdit.new()
	_scan_ref_text.editable = false
	_scan_ref_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scan_ref_text.custom_minimum_size = Vector2(720, 360)
	vbox.add_child(_scan_ref_text)
	_scan_ref_dialog.add_child(vbox)
	add_child(_scan_ref_dialog)

	_tileset_db_dialog = AcceptDialog.new()
	_tileset_db_dialog.title = "タイルセット設定データベース (ベース画像 0以上 / オートタイル -8〜-79)"
	_tileset_db_dialog.ok_button_text = "閉じる"
	_tileset_db_dialog.min_size = Vector2(760, 500)
	_tileset_db_panel = TilesetDatabaseEditorPanel.new()
	_tileset_db_panel.modified.connect(_on_tileset_db_modified)
	_tileset_db_dialog.add_child(_tileset_db_panel)
	_tileset_db_dialog.confirmed.connect(_sync_after_tileset_db_dialog)
	_tileset_db_dialog.canceled.connect(_sync_after_tileset_db_dialog)
	add_child(_tileset_db_dialog)

	_event_cmd_editor = MapEventCommandEditor.new()
	_event_cmd_editor.commands_modified.connect(func() -> void:
		var ev := _get_selected_event()
		if ev != null:
			ev.sync_legacy_fields_from_first_page()
		_mark_dirty()
		_refresh_event_detail()
	)
	add_child(_event_cmd_editor)

	_charachip_picker_dialog = CharachipPickerDialog.new()
	add_child(_charachip_picker_dialog)

	_setup_map_settings_dialog()
	_setup_event_condition_dialog()


func _setup_unsaved_confirm_dialog() -> void:
	_unsaved_dialog = AcceptDialog.new()
	_unsaved_dialog.title = "未保存の変更があります"
	_unsaved_dialog.dialog_text = "マップまたはタイルセットに未保存の変更があります。\nタイトル画面へ戻る前に保存しますか？"
	_unsaved_dialog.ok_button_text = "保存してタイトルに戻る"
	_unsaved_dialog.add_button("保存しないでタイトルに戻る", false, "discard")
	_unsaved_dialog.add_cancel_button("エディター編集を続ける")
	_unsaved_dialog.confirmed.connect(func() -> void:
		if _save_all():
			AudioManager.stop_all_audio()
			get_tree().change_scene_to_file(TITLE_SCENE_PATH)
	)
	_unsaved_dialog.custom_action.connect(func(action_name: StringName) -> void:
		if action_name == &"discard":
			# 未保存の変更が ResourceLoader のキャッシュに残らないようディスクから巻き戻す
			_load_data()
			_is_dirty = false
			_unsaved_dialog.hide()
			AudioManager.stop_all_audio()
			get_tree().change_scene_to_file(TITLE_SCENE_PATH)
	)
	add_child(_unsaved_dialog)


func _on_back_pressed() -> void:
	if _is_dirty and _unsaved_dialog != null:
		_unsaved_dialog.popup_centered()
		return
	AudioManager.stop_all_audio()
	get_tree().change_scene_to_file(TITLE_SCENE_PATH)


func _setup_entity_controls() -> void:
	place_target_opt.clear()
	place_target_opt.add_item("選択中のイベントを配置・移動", 0)
	place_target_opt.add_item("プレイヤー初期位置を配置", 1)

	_rebuild_charachip_options()

	refresh_chips_btn.pressed.connect(func() -> void:
		_rebuild_charachip_options()
		_update_status("キャラチップ一覧を再読み込みしました（%d件）" % _charachip_paths.size())
	)
	import_chip_btn.pressed.connect(func() -> void:
		if _chip_import_dialog != null:
			_chip_import_dialog.popup_centered_ratio(0.7)
	)

	player_chip_opt.item_selected.connect(func(idx: int) -> void:
		if _is_rebuilding_ui or _map_data == null:
			return
		if idx >= 0 and idx < _charachip_paths.size():
			_map_data.player_charachip_path = _charachip_paths[idx]
			map_view.rebuild_characters()
			_update_player_chip_preview()
			_mark_dirty()
	)

	ev_dir_opt.clear()
	ev_dir_opt.add_item("下向き (0行目)", MapEventData.Direction.DOWN)
	ev_dir_opt.add_item("左向き (1行目)", MapEventData.Direction.LEFT)
	ev_dir_opt.add_item("右向き (2行目)", MapEventData.Direction.RIGHT)
	ev_dir_opt.add_item("上向き (3行目)", MapEventData.Direction.UP)

	ev_move_opt.clear()
	ev_move_opt.add_item("固定", MapEventData.MoveType.FIXED)
	ev_move_opt.add_item("ランダム移動", MapEventData.MoveType.RANDOM)

	_setup_move_speed_and_frequency_ui()

	event_list.item_selected.connect(func(idx: int) -> void:
		_selected_event_idx = idx
		editor_overlay.selected_event_index = idx
		editor_overlay.queue_redraw()
		_refresh_event_detail()
	)

	add_event_btn.pressed.connect(_on_add_event_pressed)
	del_event_btn.pressed.connect(_on_delete_event_pressed)

	ev_name_edit.text_changed.connect(func(t: String) -> void:
		var ev := _get_selected_event()
		if _is_rebuilding_ui or ev == null:
			return
		ev.event_name = t
		_update_selected_event_list_item_text()
		_mark_dirty()
	)
	ev_chip_opt.item_selected.connect(func(idx: int) -> void:
		var ev := _get_selected_event()
		var page := _get_selected_page()
		if _is_rebuilding_ui or ev == null or page == null:
			return
		page.charachip_path = "" if idx <= 0 else _charachip_paths[idx - 1]
		if page.charachip_path.is_empty():
			page.graphic_type = MapEventPageData.GraphicType.NONE
		else:
			page.graphic_type = MapEventPageData.GraphicType.CHARACHIP
		ev.sync_legacy_fields_from_first_page()
		_rebuild_map_characters_preview()
		_refresh_event_detail()
		_mark_dirty()
	)
	ev_dir_opt.item_selected.connect(func(idx: int) -> void:
		var ev := _get_selected_event()
		var page := _get_selected_page()
		if _is_rebuilding_ui or ev == null or page == null:
			return
		page.direction = ev_dir_opt.get_item_id(idx)
		ev.sync_legacy_fields_from_first_page()
		_rebuild_map_characters_preview()
		_update_event_graphic_preview()
		_mark_dirty()
	)
	ev_move_opt.item_selected.connect(func(idx: int) -> void:
		var ev := _get_selected_event()
		var page := _get_selected_page()
		if _is_rebuilding_ui or ev == null or page == null:
			return
		page.move_type = ev_move_opt.get_item_id(idx)
		ev.sync_legacy_fields_from_first_page()
		_mark_dirty()
	)
	ev_through_check.toggled.connect(func(pressed: bool) -> void:
		var ev := _get_selected_event()
		var page := _get_selected_page()
		if _is_rebuilding_ui or ev == null or page == null:
			return
		page.through = pressed
		ev.sync_legacy_fields_from_first_page()
		_rebuild_map_characters_preview()
		_mark_dirty()
	)
	ev_msg_edit.text_changed.connect(func() -> void:
		var ev := _get_selected_event()
		var page := _get_selected_page()
		if _is_rebuilding_ui or ev == null or page == null:
			return
		page.message = ev_msg_edit.text
		ev.sync_legacy_fields_from_first_page()
		_mark_dirty()
	)

	_setup_extended_event_controls()


func _setup_canvas_toolbar() -> void:
	map_name_edit.text_changed.connect(func(t: String) -> void:
		if _is_rebuilding_ui or _map_data == null:
			return
		_map_data.map_name = t
		_update_current_map_entry_name(t)
		_mark_dirty()
	)
	var toolbar := map_name_edit.get_parent() as Container
	if toolbar != null:
		_map_settings_btn = Button.new()
		_map_settings_btn.name = "MapSettingsButton"
		_map_settings_btn.text = "マップ設定..."
		_map_settings_btn.tooltip_text = "このマップの基本設定（天候・ループ）、BGM、遠景・フォグ、エンカウント、戦闘背景をまとめて設定します。"
		_map_settings_btn.pressed.connect(func() -> void: _open_map_settings_dialog(0))
		toolbar.add_child(_map_settings_btn)
		# 後方互換用エイリアス（ツールバー上には重複ボタンを配置せず統合ボタン1つのみ表示）
		_map_bgm_btn = _map_settings_btn
		_encounter_btn = null
		_map_battle_bg_btn = null
		_map_backdrop_btn = null
	map_tileset_opt.item_selected.connect(func(idx: int) -> void:
		if _is_rebuilding_ui or _map_data == null or _tileset_db == null:
			return
		if idx >= 0 and idx < _tileset_db.tilesets.size():
			var next_ts := _tileset_db.tilesets[idx]
			if next_ts != null:
				_map_data.tileset_id = next_ts.tileset_id
				_tileset_data = next_ts
				_rebuild_tileset_options()
				_refresh_after_tileset_change()
				_update_status("マップの使用タイルセットを切り替えました: %s [%s]" % [next_ts.tileset_name, next_ts.tileset_id])
	)
	open_tileset_db_btn.pressed.connect(func() -> void:
		if _tileset_db == null or _tileset_db_dialog == null or _tileset_db_panel == null:
			return
		var cur_id := _map_data.tileset_id if _map_data != null else ""
		_tileset_db_panel.set_database(_tileset_db, cur_id)
		_DisplayWindowHelper.popup_dialog_responsive(_tileset_db_dialog, 0.88, Vector2i(780, 520))
	)
	resize_btn.pressed.connect(func() -> void:
		if _map_data == null:
			return
		_map_data.resize_map(int(width_spin.value), int(height_spin.value))
		map_view.load_map(_map_data, _tileset_data, true)
		editor_overlay.queue_redraw()
		_sync_viewport_scrollbars()
		_mark_dirty()
	)
	zoom_btn.tooltip_text = "クリックで標準ズーム (100% / 150% / 200%) を切り替えます（キャンバス上でマウスホイールでも拡縮可能）"
	zoom_btn.pressed.connect(func() -> void:
		if _zoom_index == 3:
			_set_zoom_index(5) # 150%
		elif _zoom_index == 5:
			_set_zoom_index(6) # 200%
		else:
			_set_zoom_index(3) # 100%
	)
	pass_overlay_check.toggled.connect(func(pressed: bool) -> void:
		editor_overlay.show_passability_overlay = pressed
		editor_overlay.queue_redraw()
	)
	var tb2 := pass_overlay_check.get_parent() as Container
	if tb2 != null:
		var zoom_out_btn := Button.new()
		zoom_out_btn.text = "－"
		zoom_out_btn.tooltip_text = "マップ表示を縮小します"
		zoom_out_btn.pressed.connect(func() -> void:
			_set_zoom_index(_zoom_index - 1)
		)
		tb2.add_child(zoom_out_btn)
		tb2.move_child(zoom_out_btn, zoom_btn.get_index())

		var zoom_in_btn := Button.new()
		zoom_in_btn.text = "＋"
		zoom_in_btn.tooltip_text = "マップ表示を拡大します"
		zoom_in_btn.pressed.connect(func() -> void:
			_set_zoom_index(_zoom_index + 1)
		)
		tb2.add_child(zoom_in_btn)
		tb2.move_child(zoom_in_btn, zoom_btn.get_index() + 1)

		var fit_btn := Button.new()
		fit_btn.text = "全体表示"
		fit_btn.tooltip_text = "マップ全体が表示領域に収まるようにズームとカメラ位置を調整します"
		fit_btn.pressed.connect(_fit_map_to_viewport)
		tb2.add_child(fit_btn)
		tb2.move_child(fit_btn, zoom_in_btn.get_index() + 1)

		_region_overlay_check = CheckBox.new()
		_region_overlay_check.text = "リージョン表示"
		_region_overlay_check.tooltip_text = "設定済みのリージョン番号を半透明カラーで重ね表示します（リージョン編集時は常時表示）"
		_region_overlay_check.toggled.connect(func(_pressed: bool) -> void:
			_sync_region_overlay_visibility()
		)
		tb2.add_child(_region_overlay_check)
		tb2.move_child(_region_overlay_check, pass_overlay_check.get_index() + 1)

		_toggle_side_btn = Button.new()
		_toggle_side_btn.text = "◀ サイドパネル"
		_toggle_side_btn.toggle_mode = true
		_toggle_side_btn.button_pressed = true
		_toggle_side_btn.tooltip_text = "左側のパレット・マップ一覧パネルの表示/非表示を切り替えて編集領域を最大化します"
		_toggle_side_btn.toggled.connect(func(shown: bool) -> void:
			if _side_split != null:
				_side_split.visible = shown
			_toggle_side_btn.text = "◀ サイドパネル" if shown else "▶ サイドパネル"
		)
		tb2.add_child(_toggle_side_btn)

		_toggle_map_list_btn = Button.new()
		_toggle_map_list_btn.text = "マップ一覧"
		_toggle_map_list_btn.toggle_mode = true
		_toggle_map_list_btn.button_pressed = true
		_toggle_map_list_btn.tooltip_text = "左下のマップ一覧パネルの表示/非表示を切り替えます"
		_toggle_map_list_btn.toggled.connect(func(shown: bool) -> void:
			if _map_list_panel != null:
				_map_list_panel.visible = shown
		)
		tb2.add_child(_toggle_map_list_btn)

		_toggle_toolbar_btn = Button.new()
		_toggle_toolbar_btn.text = "マップ設定バー"
		_toggle_toolbar_btn.toggle_mode = true
		_toggle_toolbar_btn.button_pressed = true
		_toggle_toolbar_btn.tooltip_text = "上部のマップ名・タイルセット・BGM等の設定バーを折りたたんでマップ領域を広げます"
		_toggle_toolbar_btn.toggled.connect(func(shown: bool) -> void:
			var tb1 := map_name_edit.get_parent() as Control
			if tb1 != null:
				tb1.visible = shown
		)
		tb2.add_child(_toggle_toolbar_btn)


func _load_data(target_map_id: String = "") -> void:
	_tileset_db = DatabaseStorage.load_tileset_database().duplicate_database()
	_system_db = DatabaseStorage.load_database(DatabaseStorage.SYSTEM_DB_FILE) as GameSystemDatabase
	_enemy_troop_db = DatabaseStorage.load_database(DatabaseStorage.ENEMY_TROOP_DB_FILE) as EnemyTroopDatabase
	_bgm_db = DatabaseStorage.load_audio_database(DatabaseStorage.AUDIO_CATEGORY_BGM)
	_map_entries = DatabaseStorage.list_map_entries()

	var resolved_id := target_map_id.strip_edges()
	if resolved_id.is_empty():
		resolved_id = DatabaseStorage.get_default_start_map_id()
	_current_map_id = resolved_id

	var loaded := DatabaseStorage.load_map_by_id(_current_map_id, true)
	if loaded == null:
		_map_data = MapDefaultPreset.create_prototype_map()
		_map_data.map_id = _current_map_id
	else:
		_map_data = loaded.duplicate(true) as MapData
		if _map_data.map_id.strip_edges().is_empty():
			_map_data.map_id = _current_map_id
		for i in range(_map_data.events.size()):
			if _map_data.events[i] != null:
				_map_data.events[i] = _map_data.events[i].duplicate_event()

	_selected_event_idx = -1
	_selected_page_idx = 0
	_tileset_data = _tileset_db.get_tileset_or_default(_map_data.tileset_id)
	if _tileset_data != null:
		_map_data.tileset_id = _tileset_data.tileset_id

	_is_rebuilding_ui = true
	map_name_edit.text = _map_data.map_name
	width_spin.value = _map_data.width
	height_spin.value = _map_data.height
	_is_rebuilding_ui = false

	_refresh_map_list_ui()
	_update_encounter_button_label()
	_update_map_bgm_button_label()
	_update_map_battle_bg_button_label()
	_update_map_backdrop_button_label()
	_update_map_settings_button_label()
	_rebuild_map_tileset_selector()
	_rebuild_tileset_options()
	_rebuild_charachip_options()

	tileset_palette.setup(_tileset_data)
	map_view.load_map(_map_data, _tileset_data, true)
	map_view.sync_editor_vehicle_previews(_system_db)
	editor_overlay.map_data = _map_data
	editor_overlay.tileset_data = _tileset_data
	editor_overlay.system_db = _system_db
	editor_overlay.selected_page_index = _selected_page_idx
	_sync_region_overlay_visibility()
	editor_overlay.queue_redraw()
	_refresh_event_list(true)
	_apply_zoom()
	_is_dirty = false
	_update_status("読み込み完了（マップ: %s [%s] / 保存先: %s）" % [_map_data.map_name, _map_data.map_id, DatabaseStorage.get_map_storage_display_path()])


func _rebuild_map_tileset_selector() -> void:
	if _tileset_db == null or map_tileset_opt == null:
		return
	var prev := _is_rebuilding_ui
	_is_rebuilding_ui = true
	map_tileset_opt.clear()
	var target_id := _map_data.tileset_id if _map_data != null else ""
	var sel_idx := 0
	for i in range(_tileset_db.tilesets.size()):
		var ts := _tileset_db.tilesets[i]
		if ts == null:
			continue
		map_tileset_opt.add_item("%s [%s]" % [ts.tileset_name, ts.tileset_id], i)
		if ts.tileset_id == target_id:
			sel_idx = i
	if map_tileset_opt.item_count > 0:
		map_tileset_opt.select(sel_idx)
	_is_rebuilding_ui = prev


func _on_tileset_db_modified() -> void:
	_mark_dirty()


func _sync_after_tileset_db_dialog() -> void:
	if _tileset_db == null or _map_data == null:
		return
	_tileset_db.ensure_valid_entries()
	_tileset_data = _tileset_db.get_tileset_or_default(_map_data.tileset_id)
	if _tileset_data != null:
		_map_data.tileset_id = _tileset_data.tileset_id
	_rebuild_map_tileset_selector()
	_rebuild_tileset_options()
	tileset_palette.setup(_tileset_data)
	map_view.load_map(_map_data, _tileset_data, true)
	editor_overlay.tileset_data = _tileset_data
	editor_overlay.queue_redraw()
	_update_pass_hint()


func _rebuild_tileset_options() -> void:
	_tileset_paths = MapViewNode.list_tileset_paths()
	var current_path := _tileset_data.texture_path if _tileset_data != null else ""
	if not current_path.is_empty() and not _tileset_paths.has(current_path):
		_tileset_paths.push_back(current_path)

	_is_rebuilding_ui = true
	tileset_image_opt.clear()
	var sel_idx := -1
	for i in range(_tileset_paths.size()):
		var p: String = _tileset_paths[i]
		tileset_image_opt.add_item(MapViewNode.format_asset_display_name(p), i)
		tileset_image_opt.set_item_tooltip(i, p)
		if p == current_path:
			sel_idx = i
	if sel_idx >= 0:
		tileset_image_opt.select(sel_idx)
	if _tileset_data != null:
		tileset_path_edit.text = _tileset_data.texture_path
		tile_size_spin.value = _tileset_data.tile_size
		tileset_cols_spin.value = _tileset_data.columns
	_is_rebuilding_ui = false


func _rebuild_charachip_options() -> void:
	_charachip_paths = MapViewNode.list_charachip_paths()
	if _map_data != null:
		if not _map_data.player_charachip_path.is_empty() and not _charachip_paths.has(_map_data.player_charachip_path):
			_charachip_paths.push_back(_map_data.player_charachip_path)
		for ev: MapEventData in _map_data.events:
			if ev == null:
				continue
			if not ev.charachip_path.is_empty() and not _charachip_paths.has(ev.charachip_path):
				_charachip_paths.push_back(ev.charachip_path)
			for p: MapEventPageData in ev.pages:
				if p != null and not p.charachip_path.is_empty() and not _charachip_paths.has(p.charachip_path):
					_charachip_paths.push_back(p.charachip_path)

	var was_rebuilding := _is_rebuilding_ui
	_is_rebuilding_ui = true
	player_chip_opt.clear()
	ev_chip_opt.clear()
	ev_chip_opt.add_item("(表示なし)", 0)
	for i in range(_charachip_paths.size()):
		var p: String = _charachip_paths[i]
		var label_name := MapViewNode.format_asset_display_name(p)
		player_chip_opt.add_item(label_name, i)
		player_chip_opt.set_item_tooltip(i, p)
		ev_chip_opt.add_item(label_name, i + 1)
		ev_chip_opt.set_item_tooltip(i + 1, p)

	if _map_data != null:
		var player_sel := -1
		for i in range(_charachip_paths.size()):
			if _charachip_paths[i] == _map_data.player_charachip_path:
				player_sel = i
				break
		if player_sel >= 0:
			player_chip_opt.select(player_sel)
	_is_rebuilding_ui = was_rebuilding
	_update_player_chip_preview()
	if _map_data != null:
		_refresh_event_detail()


func _normalize_selected_asset_path(selected_path: String) -> String:
	var trimmed := selected_path.strip_edges()
	if trimmed.is_empty():
		return ""
	var localized := ProjectSettings.localize_path(trimmed)
	if localized.begins_with("res://") or localized.begins_with("user://"):
		return localized
	return trimmed


func _on_tileset_file_selected(selected_path: String) -> void:
	var normalized := _normalize_selected_asset_path(selected_path)
	_apply_tileset_texture_path(normalized)


func _apply_tileset_texture_path(raw_path: String) -> void:
	if _tileset_data == null:
		return
	var next_path := _normalize_selected_asset_path(raw_path)
	if next_path.is_empty():
		_update_status("タイルセット画像パスが空です。")
		return
	var tex := DatabaseStorage.load_texture_from_path(next_path)
	if tex == null:
		_update_status("タイルセット画像を読み込めませんでした: %s" % next_path)
		return
	_tileset_data.texture_path = next_path
	_refresh_after_tileset_change()
	_rebuild_tileset_options()
	_mark_dirty()
	_update_status("タイルセットのベース画像を変更しました: %s" % next_path)


func _refresh_after_tileset_change() -> void:
	if _tileset_data == null:
		return
	var tex := _tileset_data.load_texture()
	_tileset_data.ensure_size_for_texture(tex)
	tileset_palette.setup(_tileset_data)
	map_view.load_map(_map_data, _tileset_data, true)
	editor_overlay.tileset_data = _tileset_data
	editor_overlay.queue_redraw()
	_update_pass_hint()
	_update_event_graphic_preview()
	_mark_dirty()


func _on_charachip_file_imported(selected_path: String) -> void:
	if selected_path.is_empty() or not FileAccess.file_exists(selected_path):
		_update_status("選択されたキャラチップファイルが見つかりません。")
		return
	var target_dir := DatabaseStorage.get_res_charachip_dir() if DatabaseStorage.is_using_res_master() else DatabaseStorage.get_user_charachip_dir()
	var mk_err := DirAccess.make_dir_recursive_absolute(target_dir)
	if mk_err != OK and mk_err != ERR_ALREADY_EXISTS:
		_update_status("キャラチップフォルダを作成できませんでした (Error %d)" % mk_err)
		return
	var dst_path := target_dir + selected_path.get_file()
	if ProjectSettings.globalize_path(dst_path) != ProjectSettings.globalize_path(selected_path):
		var bytes := FileAccess.get_file_as_bytes(selected_path)
		if bytes.is_empty():
			_update_status("画像ファイルを読み込めませんでした: %s" % selected_path)
			return
		var f := FileAccess.open(dst_path, FileAccess.WRITE)
		if f == null:
			_update_status("キャラチップの保存に失敗しました: %s" % dst_path)
			return
		f.store_buffer(bytes)
		f.close()

	_rebuild_charachip_options()
	_update_status("ゲームフォルダへキャラチップを追加しました: %s" % dst_path)


func _setup_material_manager_ui() -> void:
	var header_bar := get_node_or_null("MarginContainer/RootVBox/HeaderBar") as HBoxContainer
	if header_bar == null or scan_ref_btn == null:
		return
	_material_manager_btn = Button.new()
	_material_manager_btn.name = "MaterialManagerButton"
	_material_manager_btn.text = "素材管理"
	_material_manager_btn.tooltip_text = "プロジェクト内の音声・エフェクト・画像素材を一覧表示・プレビュー・インポート・エクスポート・削除します。"
	_material_manager_btn.pressed.connect(_on_material_manager_pressed)
	header_bar.add_child(_material_manager_btn)
	header_bar.move_child(_material_manager_btn, scan_ref_btn.get_index())


func _on_material_manager_pressed() -> void:
	if _material_manager_dialog == null:
		_material_manager_dialog = MaterialManagerDialog.new()
		_material_manager_dialog.materials_changed.connect(func(_cat: String, _sub: String) -> void:
			_rebuild_charachip_options()
			_rebuild_tileset_options()
			_update_status("素材一覧およびキャッシュを更新しました。")
		)
		add_child(_material_manager_dialog)
	_material_manager_dialog.open_manager()


func _on_scan_ref_pressed() -> void:
	_run_notprodact_reference_scan()
	if _scan_ref_dialog != null:
		_scan_ref_dialog.popup_centered()


func _run_notprodact_reference_scan() -> void:
	var include_code := _scan_ref_include_code_check != null and _scan_ref_include_code_check.button_pressed
	var matches := DatabaseStorage.find_notprodact_references(include_code, true)
	if _scan_ref_text != null:
		_scan_ref_text.text = DatabaseStorage.format_reference_scan_report(matches, DatabaseStorage.NOTPRODACT_REF_KEYWORD)


func _save_all() -> bool:
	if _map_data != null:
		for ev: MapEventData in _map_data.events:
			if ev != null:
				ev.sync_legacy_fields_from_first_page()
	var err_ts := DatabaseStorage.save_tileset_database(_tileset_db)
	var err_map := DatabaseStorage.save_map_by_id(_map_data)
	if err_ts == OK and err_map == OK:
		_is_dirty = false
		_map_entries = DatabaseStorage.list_map_entries()
		_refresh_map_list_ui()
		_update_status("タイルセットDBとマップ [%s] を保存しました（%s）" % [_map_data.map_id, DatabaseStorage.get_map_storage_display_path()])
		return true
	_update_status("保存失敗: tileset_db=%d, map=%d" % [err_ts, err_map])
	return false


func _setup_region_and_pass_controls() -> void:
	# 1. モード切替バーに「リージョン」ボタンを追加＆通行ボタン名更新
	if mode_pass_btn != null:
		mode_pass_btn.text = "通行設定"
	var mode_grid := mode_entity_btn.get_parent() as Container
	if mode_grid != null:
		_mode_region_btn = Button.new()
		_mode_region_btn.text = "リージョン"
		_mode_region_btn.toggle_mode = true
		_mode_region_btn.tooltip_text = "マップのリージョン（1レイヤー・番号1〜255）を設定します"
		_mode_region_btn.pressed.connect(func() -> void: _set_edit_mode(EditMode.REGION))
		mode_grid.add_child(_mode_region_btn)
		mode_grid.move_child(_mode_region_btn, mode_layer3_btn.get_index() + 1)

	# 2. 通行クイックボタン2行目（水 / 高山 / 森）
	_pass_quick_row2 = HBoxContainer.new()
	_pass_quick_row2.visible = false
	_pass_quick_row2.add_theme_constant_override("separation", 4)
	var btn_water := Button.new()
	btn_water.text = "水"
	btn_water.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_water.tooltip_text = "水: 海上船・飛行船通行可 / 徒歩不可 / 着陸不可"
	btn_water.pressed.connect(func() -> void: _apply_pass_to_selected_tile(MapTilesetData.Passability.WATER))
	_pass_quick_row2.add_child(btn_water)

	var btn_mountain := Button.new()
	btn_mountain.text = "高山"
	btn_mountain.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_mountain.tooltip_text = "高山: 徒歩・海上船・飛行船すべて通行不可・着陸不可"
	btn_mountain.pressed.connect(func() -> void: _apply_pass_to_selected_tile(MapTilesetData.Passability.MOUNTAIN))
	_pass_quick_row2.add_child(btn_mountain)

	var btn_forest := Button.new()
	btn_forest.text = "森"
	btn_forest.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_forest.tooltip_text = "森: 徒歩・飛行船通行可 / 海上船不可 / 海上船降船可 / 飛行船着陸不可"
	btn_forest.pressed.connect(func() -> void: _apply_pass_to_selected_tile(MapTilesetData.Passability.FOREST))
	_pass_quick_row2.add_child(btn_forest)

	tile_tools_box.add_child(_pass_quick_row2)
	tile_tools_box.move_child(_pass_quick_row2, pass_quick_row.get_index() + 1)

	# 3. リージョン編集パネル（TileToolsBox 内に配置し、リージョンモード時のみ表示）
	_region_panel_box = VBoxContainer.new()
	_region_panel_box.visible = false
	_region_panel_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_region_panel_box.add_theme_constant_override("separation", 6)
	tile_tools_box.add_child(_region_panel_box)

	var r_row := HBoxContainer.new()
	r_row.add_theme_constant_override("separation", 6)
	_region_panel_box.add_child(r_row)

	var r_lbl := Label.new()
	r_lbl.text = "リージョン番号:"
	r_row.add_child(r_lbl)

	_region_color_swatch = ColorRect.new()
	_region_color_swatch.custom_minimum_size = Vector2(24, 24)
	_region_color_swatch.color = MapEditorOverlayNode.get_region_color(_selected_region_id, 0.85)
	r_row.add_child(_region_color_swatch)

	_region_id_spin = SpinBox.new()
	_region_id_spin.min_value = MapData.REGION_MIN
	_region_id_spin.max_value = MapData.REGION_MAX
	_region_id_spin.step = 1
	_region_id_spin.value = _selected_region_id
	_region_id_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_region_id_spin.value_changed.connect(func(v: float) -> void:
		if _is_rebuilding_ui:
			return
		_select_region_id(int(v), true)
	)
	r_row.add_child(_region_id_spin)

	var r_note := Label.new()
	r_note.text = "よく使うリージョン (1〜32) — クリックで選択:"
	r_note.add_theme_font_size_override("font_size", 11)
	r_note.modulate = Color(0.78, 0.88, 0.98)
	_region_panel_box.add_child(r_note)

	var r_scroll := ScrollContainer.new()
	r_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_region_panel_box.add_child(r_scroll)

	var r_grid := GridContainer.new()
	r_grid.columns = 4
	r_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r_grid.add_theme_constant_override("h_separation", 4)
	r_grid.add_theme_constant_override("v_separation", 4)
	r_scroll.add_child(r_grid)

	_region_quick_buttons.clear()
	for rid in range(1, 33):
		var btn := Button.new()
		btn.text = str(rid)
		btn.toggle_mode = true
		btn.custom_minimum_size = Vector2(0, 30)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var rc := MapEditorOverlayNode.get_region_color(rid, 0.72)
		var sb := StyleBoxFlat.new()
		sb.bg_color = rc
		sb.border_color = Color(1.0, 1.0, 1.0, 0.45)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(3)
		var sb_pressed := StyleBoxFlat.new()
		sb_pressed.bg_color = Color(rc.r, rc.g, rc.b, 0.95)
		sb_pressed.border_color = Color(1.0, 0.95, 0.25, 1.0)
		sb_pressed.set_border_width_all(2)
		sb_pressed.set_corner_radius_all(3)
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", sb_pressed)
		btn.add_theme_stylebox_override("pressed", sb_pressed)
		var cap_rid := rid
		btn.pressed.connect(func() -> void:
			_select_region_id(cap_rid, true)
		)
		r_grid.add_child(btn)
		_region_quick_buttons[rid] = btn

	_sync_region_palette_selection()


func _select_region_id(rid: int, disable_eraser: bool = true) -> void:
	_selected_region_id = clampi(rid, MapData.REGION_MIN, MapData.REGION_MAX)
	if disable_eraser:
		_is_eraser = false
		if eraser_btn != null:
			eraser_btn.set_pressed_no_signal(false)
	_sync_region_palette_selection()
	_update_pass_hint()


func _sync_region_palette_selection() -> void:
	if _region_id_spin != null:
		var prev := _is_rebuilding_ui
		_is_rebuilding_ui = true
		_region_id_spin.value = _selected_region_id
		_is_rebuilding_ui = prev
	if _region_color_swatch != null:
		_region_color_swatch.color = MapEditorOverlayNode.get_region_color(_selected_region_id, 0.88)
	for k in _region_quick_buttons.keys():
		var b := _region_quick_buttons[k] as Button
		if b != null:
			b.set_pressed_no_signal(int(k) == _selected_region_id and not _is_eraser)


func _sync_region_overlay_visibility() -> void:
	if editor_overlay == null:
		return
	var check_on := (_region_overlay_check != null and _region_overlay_check.button_pressed)
	editor_overlay.show_region_overlay = (_edit_mode == EditMode.REGION) or check_on
	editor_overlay.queue_redraw()


func _sync_unified_side_panel_width() -> void:
	if _side_split == null:
		return
	var left_panel := _side_split.get_node_or_null("LeftPanel") as PanelContainer
	if left_panel == null:
		return
	# 「キャラ/イベント」表示時の必要幅を基準に全モードでサイドパネル幅を統一する
	var prev_tile_vis := tile_tools_box.visible
	var prev_ent_vis := entity_tools_box.visible
	tile_tools_box.visible = false
	entity_tools_box.visible = true
	var target_w := maxf(float(UNIFIED_SIDE_PANEL_WIDTH), left_panel.get_combined_minimum_size().x)
	tile_tools_box.visible = prev_tile_vis
	entity_tools_box.visible = prev_ent_vis

	_side_split.custom_minimum_size = Vector2(target_w, _side_split.custom_minimum_size.y)
	left_panel.custom_minimum_size = Vector2(target_w, left_panel.custom_minimum_size.y)
	if _map_list_panel != null:
		_map_list_panel.custom_minimum_size = Vector2(target_w, _map_list_panel.custom_minimum_size.y)
	var main_split := $MarginContainer/RootVBox/MainHBox as HSplitContainer
	if main_split != null:
		main_split.split_offset = 0


func _set_edit_mode(mode: int) -> void:
	_edit_mode = mode
	mode_layer1_btn.button_pressed = (mode == EditMode.LAYER1)
	mode_layer2_btn.button_pressed = (mode == EditMode.LAYER2)
	mode_layer3_btn.button_pressed = (mode == EditMode.LAYER3)
	if _mode_region_btn != null:
		_mode_region_btn.button_pressed = (mode == EditMode.REGION)
	mode_pass_btn.button_pressed = (mode == EditMode.PASSABILITY)
	mode_entity_btn.button_pressed = (mode == EditMode.ENTITIES)

	var is_tile_or_region := (mode != EditMode.ENTITIES)
	var is_pass_mode := (mode == EditMode.PASSABILITY)
	var is_region_mode := (mode == EditMode.REGION)
	var is_layer_mode := (mode == EditMode.LAYER1 or mode == EditMode.LAYER2 or mode == EditMode.LAYER3)

	tile_tools_box.visible = is_tile_or_region
	entity_tools_box.visible = not is_tile_or_region

	if _tileset_source_toggle_btn != null:
		_tileset_source_toggle_btn.visible = not is_region_mode
	if tileset_source_box != null:
		tileset_source_box.visible = (not is_region_mode) and (_tileset_source_toggle_btn == null or _tileset_source_toggle_btn.button_pressed)
	tileset_palette.passability_edit_mode = is_pass_mode
	tileset_palette.queue_redraw()
	palette_scroll.visible = not is_region_mode
	if _region_panel_box != null:
		_region_panel_box.visible = is_region_mode

	draw_tool_row.visible = is_layer_mode or is_region_mode
	pass_quick_row.visible = is_pass_mode
	if _pass_quick_row2 != null:
		_pass_quick_row2.visible = is_pass_mode
	counter_quick_row.visible = is_pass_mode
	eraser_btn.visible = is_layer_mode or is_region_mode
	dim_other_check.visible = is_layer_mode

	_cancel_active_draw_stroke()
	_apply_layer_dimming()
	_sync_region_overlay_visibility()
	_sync_region_palette_selection()
	_update_pass_hint()


func _set_draw_tool(tool: int) -> void:
	_draw_tool = tool
	tool_pencil_btn.set_pressed_no_signal(tool == DrawTool.PENCIL)
	tool_rect_btn.set_pressed_no_signal(tool == DrawTool.RECT)
	tool_fill_btn.set_pressed_no_signal(tool == DrawTool.FILL)
	_cancel_active_draw_stroke()
	_update_pass_hint()


func _cancel_active_draw_stroke() -> void:
	_is_painting = false
	_is_rect_dragging = false
	if editor_overlay != null and editor_overlay.rect_preview_active:
		editor_overlay.rect_preview_active = false
		editor_overlay.queue_redraw()


func _apply_layer_dimming() -> void:
	if dim_other_check.button_pressed and (_edit_mode == EditMode.LAYER1 or _edit_mode == EditMode.LAYER2 or _edit_mode == EditMode.LAYER3):
		map_view.set_layer_dimming(_edit_mode)
	else:
		map_view.set_layer_dimming(0)


func _apply_pass_to_selected_tile(pass_val: int) -> void:
	if _tileset_data == null or not MapTilesetData.can_edit_passability(_selected_tile_id):
		_update_pass_hint()
		return
	_tileset_data.set_passability(_selected_tile_id, pass_val)
	tileset_palette.queue_redraw()
	map_view.refresh_tile_layers()
	editor_overlay.queue_redraw()
	_mark_dirty()
	_update_pass_hint()


func _on_counter_toggle_btn_toggled(pressed: bool) -> void:
	if _is_rebuilding_ui or _tileset_data == null or not MapTilesetData.can_edit_counter(_selected_tile_id):
		_update_pass_hint()
		return
	_tileset_data.set_counter(_selected_tile_id, pressed)
	tileset_palette.queue_redraw()
	map_view.refresh_tile_layers()
	editor_overlay.queue_redraw()
	_mark_dirty()
	_update_pass_hint()


func _update_pass_hint() -> void:
	var tile_title := MapTilesetData.get_tile_display_label(_selected_tile_id)
	var can_cnt := MapTilesetData.can_edit_counter(_selected_tile_id)
	var is_cnt := _tileset_data != null and _tileset_data.is_counter(_selected_tile_id)
	if counter_toggle_btn != null:
		counter_toggle_btn.disabled = not can_cnt
		counter_toggle_btn.set_pressed_no_signal(is_cnt)

	if _edit_mode == EditMode.REGION:
		var tool_name := _get_draw_tool_name()
		if _is_eraser:
			var action_hint := "左ドラッグで範囲消去" if _draw_tool == DrawTool.RECT else ("左クリックで一括消去" if _draw_tool == DrawTool.FILL else "左ドラッグで消去")
			pass_hint_label.text = "リージョン | %s: 消しゴム中 (0)\n（%s / 右クリックでスポイト）" % [tool_name, action_hint]
		else:
			pass_hint_label.text = "リージョン | %s | 番号: %d\n（左で塗る / 右クリックでスポイト）" % [tool_name, _selected_region_id]
		return

	if _edit_mode == EditMode.PASSABILITY:
		var label_str := MapTilesetData.get_passability_label(_tileset_data.get_passability(_selected_tile_id)) if _tileset_data != null else ""
		if not MapTilesetData.can_edit_passability(_selected_tile_id):
			pass_hint_label.text = "%s\n（全タイルセット共通固定: %s）" % [tile_title, label_str]
		else:
			var click_desc := "左クリックで◆切替 / 右クリックでも切替" if tileset_palette.counter_edit_mode else "左クリックで○→✕→☆→水→山→森 / 右クリックで◆切替"
			var cnt_str := " | ◆カウンター" if is_cnt else ""
			pass_hint_label.text = "%s\n%s: %s%s" % [click_desc, tile_title, label_str, cnt_str]
	elif _is_eraser:
		var tool_name := _get_draw_tool_name()
		var action_hint := "左ドラッグで範囲消去" if _draw_tool == DrawTool.RECT else ("左クリックで一括消去" if _draw_tool == DrawTool.FILL else "左ドラッグで消去")
		pass_hint_label.text = "レイヤー%d | %s: 消しゴム中\n（%s / 右クリックでスポイト）" % [_edit_mode, tool_name, action_hint]
	else:
		var sym := MapTilesetData.get_passability_symbol(_tileset_data.get_passability(_selected_tile_id)) if _tileset_data != null else "○"
		var cnt_tag := " ◆" if is_cnt else ""
		var tool_name := _get_draw_tool_name()
		pass_hint_label.text = "レイヤー%d | %s | %s (%s%s)\n（右クリックでスポイト）" % [_edit_mode, tool_name, tile_title, sym, cnt_tag]


func _get_draw_tool_name() -> String:
	match _draw_tool:
		DrawTool.RECT:
			return "四角形"
		DrawTool.FILL:
			return "塗りつぶし"
		_:
			return "鉛筆"


func _set_zoom_index(new_idx: int, anchor_vp_pos: Variant = null) -> void:
	var clamped := clampi(new_idx, 0, ZOOM_LEVELS.size() - 1)
	if clamped == _zoom_index and canvas_camera != null and is_equal_approx(canvas_camera.zoom.x, ZOOM_LEVELS[clamped]):
		return
	var old_zoom := canvas_camera.zoom.x if canvas_camera != null else 1.0
	var vp_size := Vector2(sub_viewport.size) if sub_viewport != null else Vector2.ZERO
	var world_anchor := Vector2.ZERO
	if anchor_vp_pos != null and vp_size.x > 0.0 and vp_size.y > 0.0 and old_zoom > 0.0:
		var ap := anchor_vp_pos as Vector2
		world_anchor = (ap - vp_size * 0.5) / old_zoom + canvas_camera.position

	_zoom_index = clamped
	_apply_zoom()

	if anchor_vp_pos != null and vp_size.x > 0.0 and vp_size.y > 0.0:
		var ap := anchor_vp_pos as Vector2
		var new_zoom := canvas_camera.zoom.x
		if new_zoom > 0.0:
			canvas_camera.position = world_anchor - (ap - vp_size * 0.5) / new_zoom
	_sync_viewport_scrollbars()


func _apply_zoom() -> void:
	var z: float = ZOOM_LEVELS[clampi(_zoom_index, 0, ZOOM_LEVELS.size() - 1)]
	_zoom_150 = is_equal_approx(z, 1.5)
	canvas_camera.zoom = Vector2(z, z)
	zoom_btn.text = "ズーム: %d%%" % int(round(z * 100.0))
	_sync_viewport_scrollbars()


func _fit_map_to_viewport() -> void:
	if _map_data == null or sub_viewport == null:
		return
	var ts := float(_tileset_data.tile_size if _tileset_data != null else 32)
	var map_px := Vector2(float(_map_data.width) * ts, float(_map_data.height) * ts)
	var vp_size := Vector2(sub_viewport.size)
	if map_px.x > 0.0 and map_px.y > 0.0 and vp_size.x > 32.0 and vp_size.y > 32.0:
		var ideal := minf((vp_size.x - 24.0) / map_px.x, (vp_size.y - 24.0) / map_px.y)
		var best_idx := 0
		for i in range(ZOOM_LEVELS.size()):
			if ZOOM_LEVELS[i] <= ideal + 0.02:
				best_idx = i
		_zoom_index = best_idx
		_apply_zoom()
	_center_camera()


func _center_camera() -> void:
	if _map_data == null:
		return
	var ts := _tileset_data.tile_size if _tileset_data != null else 32
	canvas_camera.position = Vector2(_map_data.width * ts * 0.5, _map_data.height * ts * 0.5)
	_sync_viewport_scrollbars()


func _setup_viewport_scrollbars() -> void:
	if viewport_container == null:
		return
	var vp_panel := viewport_container.get_parent() as PanelContainer
	if vp_panel == null:
		return
	var grid := GridContainer.new()
	grid.name = "ViewportScrollGrid"
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 2)
	grid.add_theme_constant_override("v_separation", 2)

	vp_panel.remove_child(viewport_container)
	vp_panel.add_child(grid)
	viewport_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	viewport_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_child(viewport_container)

	_viewport_vscroll = VScrollBar.new()
	_viewport_vscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_viewport_vscroll.value_changed.connect(_on_viewport_scrollbar_changed)
	grid.add_child(_viewport_vscroll)

	_viewport_hscroll = HScrollBar.new()
	_viewport_hscroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_viewport_hscroll.value_changed.connect(_on_viewport_scrollbar_changed)
	grid.add_child(_viewport_hscroll)

	var corner := Control.new()
	corner.custom_minimum_size = Vector2(12, 12)
	grid.add_child(corner)

	viewport_container.resized.connect(_sync_viewport_scrollbars)


func _on_viewport_scrollbar_changed(_val: float) -> void:
	if _is_syncing_scrollbars or canvas_camera == null or _viewport_hscroll == null or _viewport_vscroll == null:
		return
	canvas_camera.position = Vector2(
		_viewport_hscroll.value + _viewport_hscroll.page * 0.5,
		_viewport_vscroll.value + _viewport_vscroll.page * 0.5
	)


func _sync_viewport_scrollbars() -> void:
	if _viewport_hscroll == null or _viewport_vscroll == null or _map_data == null or canvas_camera == null or sub_viewport == null:
		return
	var ts := float(_tileset_data.tile_size if _tileset_data != null else 32)
	var map_w := maxf(ts, float(_map_data.width) * ts)
	var map_h := maxf(ts, float(_map_data.height) * ts)
	var z := maxf(0.1, canvas_camera.zoom.x)
	var vp_size := Vector2(sub_viewport.size)
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		return
	var view_w := vp_size.x / z
	var view_h := vp_size.y / z
	var pad_x := maxf(ts * 4.0, view_w * 0.25)
	var pad_y := maxf(ts * 4.0, view_h * 0.25)

	_is_syncing_scrollbars = true
	_viewport_hscroll.min_value = -pad_x
	_viewport_hscroll.max_value = map_w + pad_x
	_viewport_hscroll.page = minf(view_w, _viewport_hscroll.max_value - _viewport_hscroll.min_value)
	_viewport_hscroll.value = clampf(canvas_camera.position.x - view_w * 0.5, _viewport_hscroll.min_value, _viewport_hscroll.max_value - _viewport_hscroll.page)

	_viewport_vscroll.min_value = -pad_y
	_viewport_vscroll.max_value = map_h + pad_y
	_viewport_vscroll.page = minf(view_h, _viewport_vscroll.max_value - _viewport_vscroll.min_value)
	_viewport_vscroll.value = clampf(canvas_camera.position.y - view_h * 0.5, _viewport_vscroll.min_value, _viewport_vscroll.max_value - _viewport_vscroll.page)
	_is_syncing_scrollbars = false


func _viewport_pos_to_tile(vp_pos: Vector2) -> Vector2i:
	var vp_size := Vector2(sub_viewport.size)
	var world_pos := (vp_pos - vp_size * 0.5) / canvas_camera.zoom + canvas_camera.position
	var ts := _tileset_data.tile_size if _tileset_data != null else 32
	return Vector2i(floori(world_pos.x / float(ts)), floori(world_pos.y / float(ts)))


func _on_viewport_gui_input(event: InputEvent) -> void:
	if _map_data == null:
		return

	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			_set_zoom_index(_zoom_index + 1, event.position)
			return
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			_set_zoom_index(_zoom_index - 1, event.position)
			return

		if event.button_index == MOUSE_BUTTON_MIDDLE or (event.button_index == MOUSE_BUTTON_LEFT and (pan_mode_check.button_pressed or _space_pan_held)):
			_is_panning = event.pressed
			_last_pan_mouse = event.position
			if event.pressed:
				_cancel_active_draw_stroke()
			return

		if event.button_index == MOUSE_BUTTON_RIGHT:
			if event.pressed and (_edit_mode == EditMode.LAYER1 or _edit_mode == EditMode.LAYER2 or _edit_mode == EditMode.LAYER3):
				_cancel_active_draw_stroke()
				var pick_pos := _viewport_pos_to_tile(event.position)
				_eyedropper_at(pick_pos)
			elif event.pressed and _edit_mode == EditMode.REGION:
				_cancel_active_draw_stroke()
				var pick_pos := _viewport_pos_to_tile(event.position)
				_eyedropper_region_at(pick_pos)
			return

		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				var tile_pos := _viewport_pos_to_tile(event.position)
				if _edit_mode == EditMode.ENTITIES:
					_handle_entity_canvas_click(tile_pos)
				elif _edit_mode == EditMode.LAYER1 or _edit_mode == EditMode.LAYER2 or _edit_mode == EditMode.LAYER3 or _edit_mode == EditMode.REGION:
					_paint_erase = _is_eraser
					if _draw_tool == DrawTool.PENCIL:
						_is_painting = true
						if _edit_mode == EditMode.REGION:
							_paint_region_at(tile_pos)
						else:
							_paint_tile_at(tile_pos)
					elif _draw_tool == DrawTool.RECT:
						if _map_data.is_in_bounds(tile_pos):
							_is_rect_dragging = true
							_rect_start_pos = tile_pos
							_rect_end_pos = tile_pos
							editor_overlay.rect_preview_active = true
							editor_overlay.rect_preview_start = _rect_start_pos
							editor_overlay.rect_preview_end = _rect_end_pos
							editor_overlay.rect_preview_erase = _paint_erase
							editor_overlay.queue_redraw()
					elif _draw_tool == DrawTool.FILL:
						if _edit_mode == EditMode.REGION:
							_flood_fill_region_at(tile_pos)
						else:
							_flood_fill_at(tile_pos)
			else:
				_is_painting = false
				if _is_rect_dragging:
					_is_rect_dragging = false
					editor_overlay.rect_preview_active = false
					if _edit_mode == EditMode.REGION:
						_paint_region_rect(_rect_start_pos, _rect_end_pos)
					else:
						_paint_rect(_rect_start_pos, _rect_end_pos)

	elif event is InputEventMouseMotion:
		if _is_panning:
			var delta_screen: Vector2 = event.position - _last_pan_mouse
			_last_pan_mouse = event.position
			canvas_camera.position -= delta_screen / canvas_camera.zoom
			_sync_viewport_scrollbars()
			return

		var hover_pos := _viewport_pos_to_tile(event.position)
		if editor_overlay.hover_tile != hover_pos:
			editor_overlay.hover_tile = hover_pos
			editor_overlay.queue_redraw()

		if _edit_mode == EditMode.LAYER1 or _edit_mode == EditMode.LAYER2 or _edit_mode == EditMode.LAYER3 or _edit_mode == EditMode.REGION:
			if _is_painting and _draw_tool == DrawTool.PENCIL:
				if _edit_mode == EditMode.REGION:
					_paint_region_at(hover_pos)
				else:
					_paint_tile_at(hover_pos)
			elif _is_rect_dragging and _draw_tool == DrawTool.RECT:
				var clamped := Vector2i(
					clampi(hover_pos.x, 0, _map_data.width - 1),
					clampi(hover_pos.y, 0, _map_data.height - 1)
				)
				if _rect_end_pos != clamped:
					_rect_end_pos = clamped
					editor_overlay.rect_preview_end = clamped
					editor_overlay.queue_redraw()


func _paint_tile_at(pos: Vector2i) -> void:
	if not _map_data.is_in_bounds(pos):
		return
	var target_tid := MapData.EMPTY_TILE if _paint_erase else _selected_tile_id
	if _map_data.get_tile(_edit_mode, pos) == target_tid:
		return
	_map_data.set_tile(_edit_mode, pos, target_tid)
	map_view.refresh_tile_layers()
	editor_overlay.queue_redraw()
	_mark_dirty()


func _paint_rect(start_pos: Vector2i, end_pos: Vector2i) -> void:
	if _map_data == null or _map_data.width <= 0 or _map_data.height <= 0:
		editor_overlay.queue_redraw()
		return
	var min_x := clampi(mini(start_pos.x, end_pos.x), 0, _map_data.width - 1)
	var max_x := clampi(maxi(start_pos.x, end_pos.x), 0, _map_data.width - 1)
	var min_y := clampi(mini(start_pos.y, end_pos.y), 0, _map_data.height - 1)
	var max_y := clampi(maxi(start_pos.y, end_pos.y), 0, _map_data.height - 1)
	var target_tid := MapData.EMPTY_TILE if _paint_erase else _selected_tile_id
	var changed := false
	for y in range(min_y, max_y + 1):
		for x in range(min_x, max_x + 1):
			var pos := Vector2i(x, y)
			if _map_data.get_tile(_edit_mode, pos) != target_tid:
				_map_data.set_tile(_edit_mode, pos, target_tid)
				changed = true
	if changed:
		map_view.refresh_tile_layers()
		_mark_dirty()
	editor_overlay.queue_redraw()


func _flood_fill_at(start_pos: Vector2i) -> void:
	if _map_data == null or not _map_data.is_in_bounds(start_pos):
		return
	var target_tid := MapData.EMPTY_TILE if _paint_erase else _selected_tile_id
	var source_tid := _map_data.get_tile(_edit_mode, start_pos)
	if source_tid == target_tid:
		return

	var queue: Array[Vector2i] = [start_pos]
	_map_data.set_tile(_edit_mode, start_pos, target_tid)
	var head := 0
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	while head < queue.size():
		var cur := queue[head]
		head += 1
		for d: Vector2i in dirs:
			var nxt := cur + d
			if not _map_data.is_in_bounds(nxt):
				continue
			if _map_data.get_tile(_edit_mode, nxt) == source_tid:
				_map_data.set_tile(_edit_mode, nxt, target_tid)
				queue.append(nxt)

	map_view.refresh_tile_layers()
	editor_overlay.queue_redraw()
	_mark_dirty()


func _eyedropper_at(pos: Vector2i) -> void:
	if _map_data == null or not _map_data.is_in_bounds(pos):
		return
	var picked_tid := _map_data.get_tile(_edit_mode, pos)
	_selected_tile_id = picked_tid
	_is_eraser = false
	eraser_btn.set_pressed_no_signal(false)
	tileset_palette.selected_tile_id = picked_tid
	tileset_palette.queue_redraw()
	_update_pass_hint()
	_update_status("スポイト: レイヤー%d (%d, %d) から %s をコピーしました" % [
		_edit_mode,
		pos.x,
		pos.y,
		MapTilesetData.get_tile_display_label(picked_tid),
	])


func _paint_region_at(pos: Vector2i) -> void:
	if _map_data == null or not _map_data.is_in_bounds(pos):
		return
	var target_rid := MapData.REGION_EMPTY if _paint_erase else _selected_region_id
	if _map_data.get_region(pos) == target_rid:
		return
	_map_data.set_region(pos, target_rid)
	editor_overlay.queue_redraw()
	_mark_dirty()


func _paint_region_rect(start_pos: Vector2i, end_pos: Vector2i) -> void:
	if _map_data == null or _map_data.width <= 0 or _map_data.height <= 0:
		editor_overlay.queue_redraw()
		return
	var min_x := clampi(mini(start_pos.x, end_pos.x), 0, _map_data.width - 1)
	var max_x := clampi(maxi(start_pos.x, end_pos.x), 0, _map_data.width - 1)
	var min_y := clampi(mini(start_pos.y, end_pos.y), 0, _map_data.height - 1)
	var max_y := clampi(maxi(start_pos.y, end_pos.y), 0, _map_data.height - 1)
	var target_rid := MapData.REGION_EMPTY if _paint_erase else _selected_region_id
	var changed := false
	for y in range(min_y, max_y + 1):
		for x in range(min_x, max_x + 1):
			var pos := Vector2i(x, y)
			if _map_data.get_region(pos) != target_rid:
				_map_data.set_region(pos, target_rid)
				changed = true
	if changed:
		_mark_dirty()
	editor_overlay.queue_redraw()


func _flood_fill_region_at(start_pos: Vector2i) -> void:
	if _map_data == null or not _map_data.is_in_bounds(start_pos):
		return
	var target_rid := MapData.REGION_EMPTY if _paint_erase else _selected_region_id
	var source_rid := _map_data.get_region(start_pos)
	if source_rid == target_rid:
		return

	var queue: Array[Vector2i] = [start_pos]
	_map_data.set_region(start_pos, target_rid)
	var head := 0
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	while head < queue.size():
		var cur := queue[head]
		head += 1
		for d: Vector2i in dirs:
			var nxt := cur + d
			if not _map_data.is_in_bounds(nxt):
				continue
			if _map_data.get_region(nxt) == source_rid:
				_map_data.set_region(nxt, target_rid)
				queue.append(nxt)

	editor_overlay.queue_redraw()
	_mark_dirty()


func _eyedropper_region_at(pos: Vector2i) -> void:
	if _map_data == null or not _map_data.is_in_bounds(pos):
		return
	var picked_rid := _map_data.get_region(pos)
	if picked_rid <= MapData.REGION_EMPTY:
		_is_eraser = true
		eraser_btn.set_pressed_no_signal(true)
		_sync_region_palette_selection()
		_update_pass_hint()
		_update_status("スポイト: リージョン (%d, %d) は未設定(0)のため消しゴムに切り替えました" % [pos.x, pos.y])
	else:
		_select_region_id(picked_rid, true)
		_update_status("スポイト: リージョン (%d, %d) から番号 %d をコピーしました" % [pos.x, pos.y, picked_rid])


func _handle_entity_canvas_click(pos: Vector2i) -> void:
	if not _map_data.is_in_bounds(pos):
		return
	var target_mode := place_target_opt.get_selected_id()
	if target_mode == 1:
		_map_data.player_start_pos = pos
		map_view.rebuild_characters()
		editor_overlay.queue_redraw()
		_mark_dirty()
		return

	# クリック先に既存イベントがいれば選択、いなければ選択中イベントを移動
	for i in range(_map_data.events.size()):
		if _map_data.events[i] != null and _map_data.events[i].grid_pos == pos:
			_selected_event_idx = i
			event_list.select(i)
			editor_overlay.selected_event_index = i
			editor_overlay.queue_redraw()
			_refresh_event_detail()
			return

	var ev := _get_selected_event()
	if ev != null:
		ev.grid_pos = pos
		map_view.rebuild_characters()
		editor_overlay.queue_redraw()
		_refresh_event_list(false)
		_refresh_event_detail()
		_mark_dirty()


func _get_selected_event() -> MapEventData:
	if _map_data == null or _selected_event_idx < 0 or _selected_event_idx >= _map_data.events.size():
		return null
	var ev := _map_data.events[_selected_event_idx]
	if ev != null:
		ev.ensure_pages_initialized()
	return ev


func _get_selected_page() -> MapEventPageData:
	var ev := _get_selected_event()
	if ev == null or ev.pages.is_empty():
		return null
	_selected_page_idx = clampi(_selected_page_idx, 0, ev.pages.size() - 1)
	return ev.pages[_selected_page_idx]


func _rebuild_map_characters_preview() -> void:
	if map_view != null:
		map_view.rebuild_characters(null, _selected_event_idx, _selected_page_idx)
	if editor_overlay != null:
		editor_overlay.selected_event_index = _selected_event_idx
		editor_overlay.selected_page_index = _selected_page_idx
		editor_overlay.queue_redraw()


func _update_selected_event_list_item_text() -> void:
	if _map_data == null or event_list == null:
		return
	if _selected_event_idx < 0 or _selected_event_idx >= _map_data.events.size() or _selected_event_idx >= event_list.item_count:
		return
	var ev := _map_data.events[_selected_event_idx]
	if ev == null:
		return
	ev.ensure_pages_initialized()
	event_list.set_item_text(
		_selected_event_idx,
		"E%d: %s (%d,%d) [%dP]" % [_selected_event_idx + 1, ev.event_name, ev.grid_pos.x, ev.grid_pos.y, ev.pages.size()]
	)
	editor_overlay.queue_redraw()


func _refresh_event_list(reselect: bool) -> void:
	event_list.clear()
	if _map_data == null:
		return
	for i in range(_map_data.events.size()):
		var ev := _map_data.events[i]
		if ev != null:
			ev.ensure_pages_initialized()
			event_list.add_item("E%d: %s (%d,%d) [%dP]" % [i + 1, ev.event_name, ev.grid_pos.x, ev.grid_pos.y, ev.pages.size()])
	if reselect:
		if _map_data.events.is_empty():
			_selected_event_idx = -1
			_selected_page_idx = 0
		else:
			_selected_event_idx = clampi(_selected_event_idx, 0, _map_data.events.size() - 1)
			event_list.select(_selected_event_idx)
			var sel_ev := _map_data.events[_selected_event_idx]
			_selected_page_idx = clampi(_selected_page_idx, 0, maxi(0, sel_ev.pages.size() - 1)) if sel_ev != null else 0
	elif _selected_event_idx >= 0 and _selected_event_idx < event_list.item_count:
		event_list.select(_selected_event_idx)
	editor_overlay.selected_event_index = _selected_event_idx
	editor_overlay.selected_page_index = _selected_page_idx
	editor_overlay.queue_redraw()
	_refresh_event_detail()


func _refresh_event_detail() -> void:
	var ev := _get_selected_event()
	var page := _get_selected_page()
	var has_ev := (ev != null and page != null)
	del_event_btn.disabled = not has_ev
	ev_name_edit.editable = has_ev
	ev_chip_opt.disabled = not has_ev
	ev_dir_opt.disabled = not has_ev
	ev_move_opt.disabled = not has_ev
	if _ev_move_speed_opt != null:
		_ev_move_speed_opt.disabled = not has_ev
	if _ev_move_freq_opt != null:
		_ev_move_freq_opt.disabled = not has_ev
	ev_through_check.disabled = not has_ev
	ev_msg_edit.editable = has_ev
	if _ev_edit_commands_btn != null:
		_ev_edit_commands_btn.disabled = not has_ev
		_ev_edit_commands_btn.text = "ページ%d イベントコマンドを編集... (%d件)" % [_selected_page_idx + 1, page.commands.size()] if has_ev else "イベントコマンドを編集..."
	if _ev_page_opt != null:
		_ev_page_opt.disabled = not has_ev
	if _ev_page_add_btn != null:
		_ev_page_add_btn.disabled = not has_ev
	if _ev_page_dup_btn != null:
		_ev_page_dup_btn.disabled = not has_ev
	if _ev_page_del_btn != null:
		_ev_page_del_btn.disabled = (not has_ev) or (ev.pages.size() <= 1)
	if _ev_graphic_type_opt != null:
		_ev_graphic_type_opt.disabled = not has_ev
	if _ev_chip_pick_btn != null:
		_ev_chip_pick_btn.disabled = not has_ev
	if _ev_tile_id_spin != null:
		_ev_tile_id_spin.editable = has_ev
	if _ev_tile_pick_btn != null:
		_ev_tile_pick_btn.disabled = not has_ev
	if _ev_half_left_check != null:
		_ev_half_left_check.disabled = not has_ev
	if _ev_half_up_check != null:
		_ev_half_up_check.disabled = not has_ev
	if _ev_trigger_opt != null:
		_ev_trigger_opt.disabled = not has_ev
	if _ev_cond_btn != null:
		_ev_cond_btn.disabled = not has_ev
		_ev_cond_btn.text = "ページ%d 出現条件を編集... (%d件)" % [_selected_page_idx + 1, page.conditions.size()] if has_ev else "出現条件を編集..."

	_is_rebuilding_ui = true
	if has_ev:
		if _ev_page_opt != null:
			_ev_page_opt.clear()
			for pi in range(ev.pages.size()):
				var pp := ev.pages[pi]
				var cond_tag := " (%d条件)" % pp.conditions.size() if not pp.conditions.is_empty() else ""
				_ev_page_opt.add_item("Page %d%s" % [pi + 1, cond_tag], pi)
			_ev_page_opt.select(_selected_page_idx)

		if ev_name_edit.text != ev.event_name:
			var saved_caret := ev_name_edit.caret_column
			ev_name_edit.text = ev.event_name
			if ev_name_edit.has_focus():
				ev_name_edit.caret_column = mini(saved_caret, ev_name_edit.text.length())
		ev_pos_label.text = "ID: %s | 位置: (%d, %d) ※キャンバスクリックで移動" % [ev.event_id, ev.grid_pos.x, ev.grid_pos.y]

		if _ev_graphic_type_opt != null:
			_ev_graphic_type_opt.select(clampi(page.graphic_type, 0, 2))
		var is_tile_g := (page.graphic_type == MapEventPageData.GraphicType.TILE)
		if _ev_tile_row != null:
			_ev_tile_row.visible = is_tile_g
		if _ev_tile_id_spin != null:
			_ev_tile_id_spin.value = maxi(0, page.tile_id)
		ev_chip_opt.visible = not is_tile_g
		if _ev_chip_pick_btn != null:
			_ev_chip_pick_btn.visible = not is_tile_g

		var chip_sel := 0
		if page.graphic_type == MapEventPageData.GraphicType.CHARACHIP:
			for i in range(_charachip_paths.size()):
				if _charachip_paths[i] == page.charachip_path:
					chip_sel = i + 1
					break
		ev_chip_opt.select(chip_sel)
		ev_dir_opt.select(clampi(page.direction, 0, 3))
		ev_move_opt.select(clampi(page.move_type, 0, 1))
		if _ev_move_speed_opt != null:
			_ev_move_speed_opt.select(clampi(page.move_speed, 1, 5) - 1)
		if _ev_move_freq_opt != null:
			_ev_move_freq_opt.select(clampi(page.move_frequency, 1, 5) - 1)
		ev_through_check.button_pressed = page.through
		if ev_msg_edit.text != page.message:
			ev_msg_edit.text = page.message

		if _ev_half_left_check != null:
			_ev_half_left_check.button_pressed = page.offset_half_left
		if _ev_half_up_check != null:
			_ev_half_up_check.button_pressed = page.offset_half_up
		if _ev_trigger_opt != null:
			_ev_trigger_opt.select(clampi(page.trigger, 0, 3))
		var show_hit_expand := (page.trigger != MapEventPageData.Trigger.AUTORUN)
		if _ev_hit_expand_box != null:
			_ev_hit_expand_box.visible = show_hit_expand
		if _ev_hit_up_spin != null:
			_ev_hit_up_spin.value = maxi(0, page.hit_expand_up)
		if _ev_hit_down_spin != null:
			_ev_hit_down_spin.value = maxi(0, page.hit_expand_down)
		if _ev_hit_left_spin != null:
			_ev_hit_left_spin.value = maxi(0, page.hit_expand_left)
		if _ev_hit_right_spin != null:
			_ev_hit_right_spin.value = maxi(0, page.hit_expand_right)
	else:
		if _ev_page_opt != null:
			_ev_page_opt.clear()
		ev_name_edit.text = ""
		ev_pos_label.text = "位置: -"
		ev_chip_opt.select(0)
		ev_dir_opt.select(0)
		ev_move_opt.select(0)
		ev_through_check.button_pressed = false
		ev_msg_edit.text = ""
		if _ev_tile_row != null:
			_ev_tile_row.visible = false
		if _ev_chip_pick_btn != null:
			_ev_chip_pick_btn.visible = true
		if _ev_hit_expand_box != null:
			_ev_hit_expand_box.visible = false
	_is_rebuilding_ui = false
	_update_event_graphic_preview()


func _on_add_event_pressed() -> void:
	if _map_data == null:
		return
	var ev := MapEventData.new()
	var n := _map_data.events.size() + 1
	ev.event_id = "event_%d" % n
	ev.event_name = "イベント%d" % n
	ev.grid_pos = Vector2i(clampi(_map_data.player_start_pos.x + 1, 0, _map_data.width - 1), _map_data.player_start_pos.y)
	if not _charachip_paths.is_empty():
		ev.charachip_path = _charachip_paths[0]
	ev.ensure_pages_initialized()
	_map_data.events.append(ev)
	_selected_event_idx = _map_data.events.size() - 1
	_selected_page_idx = 0
	_rebuild_map_characters_preview()
	_refresh_event_list(true)
	_mark_dirty()


func _on_delete_event_pressed() -> void:
	if _map_data == null or _selected_event_idx < 0 or _selected_event_idx >= _map_data.events.size():
		return
	_map_data.events.remove_at(_selected_event_idx)
	_selected_event_idx = mini(_selected_event_idx, _map_data.events.size() - 1)
	_selected_page_idx = 0
	_rebuild_map_characters_preview()
	_refresh_event_list(true)
	_mark_dirty()


func _mark_dirty() -> void:
	_is_dirty = true
	_update_status("未保存の変更があります（マップ: %s / 保存先: %s）" % [
		_map_data.map_id if _map_data != null else "-",
		DatabaseStorage.get_map_storage_display_path(),
	])


func _update_status(msg: String) -> void:
	if status_label != null:
		var prefix := "* " if _is_dirty else ""
		status_label.text = prefix + msg


# ============================================================================
# 複数マップ管理パネル
# ============================================================================

func _setup_map_list_panel() -> void:
	var main_split := $MarginContainer/RootVBox/MainHBox as HSplitContainer
	if main_split == null:
		return
	var left_panel := main_split.get_node_or_null("LeftPanel") as PanelContainer
	if left_panel == null:
		return

	# 左ペイン（パレット/イベント）とマップ一覧を VSplitContainer に縦積みし、
	# キャンバスとの境界を HSplitContainer で自由にドラッグ拡縮できるようにする
	var is_android := _TouchUiHelper.is_android_environment()
	_side_split = VSplitContainer.new()
	_side_split.name = "SideSplit"
	_side_split.clip_contents = true
	_side_split.custom_minimum_size = Vector2(UNIFIED_SIDE_PANEL_WIDTH, 0)
	_side_split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_side_split.split_offset = 0 if is_android else 80
	main_split.add_child(_side_split)
	main_split.move_child(_side_split, 0)

	main_split.remove_child(left_panel)
	left_panel.clip_contents = true
	left_panel.custom_minimum_size = Vector2(UNIFIED_SIDE_PANEL_WIDTH, 180)
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_side_split.add_child(left_panel)

	# タイルセット画像詳細設定を折りたたみ可能にしてパレット表示領域を拡大
	if tileset_source_box != null and tileset_source_box.get_parent() == tile_tools_box:
		_tileset_source_toggle_btn = Button.new()
		_tileset_source_toggle_btn.text = "▶ タイルセット画像詳細設定"
		_tileset_source_toggle_btn.toggle_mode = true
		_tileset_source_toggle_btn.button_pressed = false
		_tileset_source_toggle_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_tileset_source_toggle_btn.tooltip_text = "タイルセット画像のパス・サイズ・列数の詳細設定を開閉します"
		_tileset_source_toggle_btn.toggled.connect(func(expanded: bool) -> void:
			tileset_source_box.visible = expanded
			_tileset_source_toggle_btn.text = "▼ タイルセット画像詳細設定" if expanded else "▶ タイルセット画像詳細設定"
		)
		tileset_source_box.visible = false
		tile_tools_box.add_child(_tileset_source_toggle_btn)
		tile_tools_box.move_child(_tileset_source_toggle_btn, tileset_source_box.get_index())

	_map_list_panel = PanelContainer.new()
	_map_list_panel.name = "MapListPanel"
	_map_list_panel.clip_contents = true
	_map_list_panel.custom_minimum_size = Vector2(200, 220 if is_android else 170)
	_map_list_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_list_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_side_split.add_child(_map_list_panel)

	main_split.split_offset = 60

	var pad := MarginContainer.new()
	var pad_px := 4 if is_android else 6
	pad.add_theme_constant_override("margin_left", pad_px)
	pad.add_theme_constant_override("margin_top", pad_px)
	pad.add_theme_constant_override("margin_right", pad_px)
	pad.add_theme_constant_override("margin_bottom", pad_px)
	_map_list_panel.add_child(pad)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4 if is_android else 6)
	pad.add_child(vb)

	var hdr := Label.new()
	hdr.text = "マップ一覧 (複数マップ)"
	hdr.add_theme_color_override("font_color", Color(0.65, 0.88, 1.0))
	vb.add_child(hdr)

	_map_list = ItemList.new()
	_map_list.custom_minimum_size = Vector2(0, 108 if is_android else 84)
	_map_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_map_list.item_selected.connect(_on_map_list_selected)
	vb.add_child(_map_list)

	_map_id_label = Label.new()
	_map_id_label.text = "ID: -"
	_map_id_label.add_theme_font_size_override("font_size", 11)
	_map_id_label.modulate = Color(0.75, 0.85, 0.95)
	_map_id_label.clip_text = true
	vb.add_child(_map_id_label)

	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 4)
	vb.add_child(row1)

	var add_btn := Button.new()
	add_btn.text = "+ 新規"
	add_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_btn.pressed.connect(_on_add_map_pressed)
	row1.add_child(add_btn)

	var dup_btn := Button.new()
	dup_btn.text = "複製"
	dup_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dup_btn.pressed.connect(_on_dup_map_pressed)
	row1.add_child(dup_btn)

	_del_map_btn = Button.new()
	_del_map_btn.text = "削除"
	_del_map_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_del_map_btn.pressed.connect(_on_delete_map_pressed)
	row1.add_child(_del_map_btn)

	_set_start_map_btn = Button.new()
	_set_start_map_btn.text = "★開始マップに設定"
	_set_start_map_btn.pressed.connect(_on_set_start_map_pressed)
	vb.add_child(_set_start_map_btn)


func _refresh_map_list_ui() -> void:
	if _map_list == null:
		return
	var start_id := DatabaseStorage.get_default_start_map_id()
	var prev := _is_rebuilding_ui
	_is_rebuilding_ui = true
	_map_list.clear()
	var sel_idx := 0
	for i in range(_map_entries.size()):
		var e: Dictionary = _map_entries[i]
		var mid := str(e.get("map_id", ""))
		var mname := str(e.get("map_name", mid))
		var prefix := "★" if mid == start_id else ""
		_map_list.add_item("%s%s [%s]" % [prefix, mname, mid])
		if mid == _current_map_id:
			sel_idx = i
	if _map_list.item_count > 0:
		_map_list.select(sel_idx)
	if _map_id_label != null:
		_map_id_label.text = "ID: %s" % _current_map_id
	if _del_map_btn != null:
		_del_map_btn.disabled = (_map_entries.size() <= 1)
	_is_rebuilding_ui = prev


func _update_current_map_entry_name(new_name: String) -> void:
	for i in range(_map_entries.size()):
		if str(_map_entries[i].get("map_id", "")) == _current_map_id:
			_map_entries[i]["map_name"] = new_name
			break
	_refresh_map_list_ui()


func _on_map_list_selected(idx: int) -> void:
	if _is_rebuilding_ui or idx < 0 or idx >= _map_entries.size():
		return
	var next_id := str(_map_entries[idx].get("map_id", ""))
	if next_id.is_empty() or next_id == _current_map_id:
		return
	if _is_dirty:
		_save_all()
	_load_data(next_id)
	_center_camera()


func _on_add_map_pressed() -> void:
	if _is_dirty:
		_save_all()
	var new_id := DatabaseStorage.generate_unique_map_id("map")
	var nm := MapData.new()
	nm.map_id = new_id
	nm.map_name = "新規マップ (%s)" % new_id
	nm.width = 20
	nm.height = 15
	nm.tileset_id = _tileset_data.tileset_id if _tileset_data != null else "default"
	nm.ensure_layer_sizes()
	# 初期床タイル(0)で敷き詰める
	for y in range(nm.height):
		for x in range(nm.width):
			nm.set_tile(1, Vector2i(x, y), 0)
	nm.player_start_pos = Vector2i(int(floor(float(nm.width) * 0.5)), int(floor(float(nm.height) * 0.5)))
	DatabaseStorage.save_map_by_id(nm)
	_load_data(new_id)
	_center_camera()
	_update_status("新規マップを作成しました: %s [%s]" % [nm.map_name, new_id])


func _on_dup_map_pressed() -> void:
	if _map_data == null:
		return
	if _is_dirty:
		_save_all()
	var new_id := DatabaseStorage.generate_unique_map_id(_map_data.map_id)
	var copy := _map_data.duplicate(true) as MapData
	copy.map_id = new_id
	copy.map_name = _map_data.map_name + " (複製)"
	for i in range(copy.events.size()):
		if copy.events[i] != null:
			copy.events[i] = copy.events[i].duplicate_event()
	DatabaseStorage.save_map_by_id(copy)
	_load_data(new_id)
	_center_camera()
	_update_status("マップを複製しました: %s [%s]" % [copy.map_name, new_id])


func _on_delete_map_pressed() -> void:
	if _map_entries.size() <= 1 or _current_map_id.is_empty():
		return
	if DatabaseStorage.delete_map_by_id(_current_map_id):
		var next_id := DatabaseStorage.get_default_start_map_id()
		_load_data(next_id)
		_center_camera()
		_update_status("マップを削除しました。")


func _on_set_start_map_pressed() -> void:
	if _current_map_id.is_empty():
		return
	DatabaseStorage.set_default_start_map_id(_current_map_id)
	_refresh_map_list_ui()
	_update_status("開始マップを [%s] に設定しました。" % _current_map_id)


# ============================================================================
# エンカウント設定ダイアログ
# ============================================================================

func _setup_encounter_dialog() -> void:
	_encounter_dialog = _map_settings_dialog
	if _map_settings_tabs == null:
		return
	var scroll := ScrollContainer.new()
	scroll.name = "エンカウント"
	scroll.clip_contents = true
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_map_settings_tabs.add_child(scroll)

	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_left", 10)
	pad.add_theme_constant_override("margin_top", 10)
	pad.add_theme_constant_override("margin_right", 10)
	pad.add_theme_constant_override("margin_bottom", 10)
	scroll.add_child(pad)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	pad.add_child(vb)

	var steps_row := HBoxContainer.new()
	steps_row.add_theme_constant_override("separation", 8)
	vb.add_child(steps_row)

	var slbl := Label.new()
	slbl.text = "エンカウント基準歩数（0 = エンカウントなし）:"
	slbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	steps_row.add_child(slbl)

	_encounter_steps_spin = SpinBox.new()
	_encounter_steps_spin.min_value = 0
	_encounter_steps_spin.max_value = 9999
	_encounter_steps_spin.step = 1
	_encounter_steps_spin.custom_minimum_size = Vector2(110, 0)
	_encounter_steps_spin.value_changed.connect(func(v: float) -> void:
		if _is_rebuilding_ui or _map_data == null:
			return
		_map_data.encounter_steps = maxi(0, int(v))
		_update_encounter_button_label()
		_mark_dirty()
	)
	steps_row.add_child(_encounter_steps_spin)

	var note := Label.new()
	note.text = "※基準歩数分を歩いたタイミングで確定エンカウントが発生します（エンカウント減少率に応じて必要歩数が増加し、100%以上で発生なし）。\n※出現敵グループは「出現重み（優先度）」に応じた重み付きランダム抽選で選ばれます。\n※出現リージョンを1つ以上指定すると該当リージョン上でのみ出現候補になり、未設定の場合はマップ全体で出現候補になります。"
	note.modulate = Color(0.75, 0.88, 0.98)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(note)

	var hdr_row := HBoxContainer.new()
	hdr_row.add_theme_constant_override("separation", 8)
	vb.add_child(hdr_row)

	var hdr := Label.new()
	hdr.text = "■ 出現敵グループリスト"
	hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_theme_color_override("font_color", Color(0.65, 0.88, 1.0))
	hdr_row.add_child(hdr)

	var add_enc_btn := Button.new()
	add_enc_btn.text = "+ 敵グループを追加"
	add_enc_btn.pressed.connect(func() -> void:
		if _map_data == null:
			return
		var first_id := ""
		if _enemy_troop_db != null and not _enemy_troop_db.troops.is_empty() and _enemy_troop_db.troops[0] != null:
			first_id = _enemy_troop_db.troops[0].troop_id
		_map_data.encounter_entries.append({ "troop_id": first_id, "weight": 10, "region_ids": [] })
		_mark_dirty()
		_rebuild_encounter_list()
		_update_encounter_button_label()
	)
	hdr_row.add_child(add_enc_btn)

	_encounter_list_box = VBoxContainer.new()
	_encounter_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_encounter_list_box.add_theme_constant_override("separation", 6)
	vb.add_child(_encounter_list_box)


func _refresh_encounter_tab_values() -> void:
	if _map_data == null or _encounter_steps_spin == null:
		return
	_enemy_troop_db = DatabaseStorage.load_database(DatabaseStorage.ENEMY_TROOP_DB_FILE) as EnemyTroopDatabase
	var prev := _is_rebuilding_ui
	_is_rebuilding_ui = true
	_encounter_steps_spin.value = maxi(0, _map_data.encounter_steps)
	_is_rebuilding_ui = prev
	_rebuild_encounter_list()


func _open_encounter_dialog() -> void:
	_open_map_settings_dialog(3)


func _rebuild_encounter_list() -> void:
	if _encounter_list_box == null or _map_data == null:
		return
	for ch in _encounter_list_box.get_children():
		ch.queue_free()

	var troop_list: Array[EnemyTroopData] = []
	if _enemy_troop_db != null:
		for tr: EnemyTroopData in _enemy_troop_db.troops:
			if tr != null:
				troop_list.append(tr)

	if _map_data.encounter_entries.is_empty():
		var lbl := Label.new()
		lbl.text = "（出現敵グループが登録されていません。「+ 敵グループを追加」で追加してください）"
		lbl.modulate = Color(0.7, 0.75, 0.82)
		_encounter_list_box.add_child(lbl)
		return

	for i in range(_map_data.encounter_entries.size()):
		var entry = _map_data.encounter_entries[i]
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var row_i := i
		var card := PanelContainer.new()
		_encounter_list_box.add_child(card)
		var card_vb := VBoxContainer.new()
		card_vb.add_theme_constant_override("separation", 4)
		card.add_child(card_vb)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		card_vb.add_child(row)

		var opt := OptionButton.new()
		opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		opt.clip_text = true
		var cur_tid := str(entry.get("troop_id", ""))
		var sel := 0
		if troop_list.is_empty():
			opt.add_item("(敵グループDBが空です)", 0)
			opt.set_item_metadata(0, "")
		else:
			for j in range(troop_list.size()):
				var tr := troop_list[j]
				opt.add_item("%s [%s]" % [tr.display_name, tr.troop_id], j)
				opt.set_item_metadata(j, tr.troop_id)
				if tr.troop_id == cur_tid:
					sel = j
			opt.select(sel)
			if cur_tid.is_empty():
				entry["troop_id"] = str(opt.get_item_metadata(sel))
		opt.item_selected.connect(func(idx: int) -> void:
			_map_data.encounter_entries[row_i]["troop_id"] = str(opt.get_item_metadata(idx))
			_mark_dirty()
			_update_encounter_button_label()
		)
		row.add_child(opt)

		var wlbl := Label.new()
		wlbl.text = "重み:"
		row.add_child(wlbl)

		var wspin := SpinBox.new()
		wspin.min_value = 1
		wspin.max_value = 9999
		wspin.step = 1
		wspin.value = maxi(1, int(entry.get("weight", 10)))
		wspin.custom_minimum_size = Vector2(86, 0)
		wspin.value_changed.connect(func(v: float) -> void:
			_map_data.encounter_entries[row_i]["weight"] = maxi(1, int(v))
			_mark_dirty()
		)
		row.add_child(wspin)

		var del_btn := Button.new()
		del_btn.text = "削除"
		del_btn.pressed.connect(func() -> void:
			_map_data.encounter_entries.remove_at(row_i)
			_mark_dirty()
			_rebuild_encounter_list()
			_update_encounter_button_label()
		)
		row.add_child(del_btn)

		# 2段目: 出現リージョン複数指定（未設定=マップ全体）
		var reg_row := HBoxContainer.new()
		reg_row.add_theme_constant_override("separation", 6)
		card_vb.add_child(reg_row)

		var r_lbl := Label.new()
		r_lbl.text = "出現リージョン:"
		r_lbl.add_theme_font_size_override("font_size", 12)
		reg_row.add_child(r_lbl)

		var cur_regions := MapData.normalize_encounter_region_ids(entry.get("region_ids", []))
		var reg_edit := LineEdit.new()
		reg_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		reg_edit.placeholder_text = "未設定（マップ全体で出現） 例: 1, 2, 5"
		reg_edit.text = _format_region_id_list(cur_regions)
		var commit_regions := func(raw_txt: String) -> void:
			if _map_data == null or not is_instance_valid(reg_edit):
				return
			if row_i < 0 or row_i >= _map_data.encounter_entries.size():
				return
			if _map_data.encounter_entries[row_i] != entry:
				return
			var parsed := _parse_region_id_list(raw_txt)
			_map_data.encounter_entries[row_i]["region_ids"] = parsed
			reg_edit.text = _format_region_id_list(parsed)
			_mark_dirty()
		reg_edit.text_submitted.connect(commit_regions)
		reg_edit.focus_exited.connect(func() -> void:
			if is_instance_valid(reg_edit):
				commit_regions.call(reg_edit.text)
		)
		reg_row.add_child(reg_edit)

		var pick_reg_btn := Button.new()
		pick_reg_btn.text = "複数選択..."
		pick_reg_btn.pressed.connect(func() -> void:
			_open_encounter_region_picker(row_i)
		)
		reg_row.add_child(pick_reg_btn)

		var clear_reg_btn := Button.new()
		clear_reg_btn.text = "全域"
		clear_reg_btn.tooltip_text = "リージョン指定を解除してマップ全体で出現するようにします"
		clear_reg_btn.pressed.connect(func() -> void:
			_map_data.encounter_entries[row_i]["region_ids"] = []
			_mark_dirty()
			_rebuild_encounter_list()
		)
		reg_row.add_child(clear_reg_btn)


static func _format_region_id_list(regions: Array[int]) -> String:
	if regions.is_empty():
		return ""
	var parts := PackedStringArray()
	for r: int in regions:
		parts.push_back(str(r))
	return ", ".join(parts)


static func _parse_region_id_list(raw_text: String) -> Array[int]:
	var tokens := raw_text.replace("、", ",").replace(" ", ",").split(",", false)
	var raw_arr: Array = []
	for tok: String in tokens:
		var s := tok.strip_edges()
		if s.is_valid_int():
			raw_arr.append(int(s))
	return MapData.normalize_encounter_region_ids(raw_arr)


func _open_encounter_region_picker(entry_idx: int) -> void:
	if _map_data == null or entry_idx < 0 or entry_idx >= _map_data.encounter_entries.size():
		return
	var entry = _map_data.encounter_entries[entry_idx]
	if typeof(entry) != TYPE_DICTIONARY:
		return
	_encounter_region_entry_idx = entry_idx
	_encounter_region_selected_set.clear()
	for r: int in MapData.normalize_encounter_region_ids(entry.get("region_ids", [])):
		_encounter_region_selected_set[r] = true

	if _encounter_region_dialog != null:
		_encounter_region_dialog.queue_free()
		_encounter_region_dialog = null

	_encounter_region_dialog = AcceptDialog.new()
	_encounter_region_dialog.title = "出現リージョンの複数選択（未選択=マップ全体）"
	_encounter_region_dialog.ok_button_text = "適用"
	_encounter_region_dialog.add_cancel_button("キャンセル")
	_encounter_region_dialog.min_size = Vector2(500, 420)
	_encounter_region_dialog.confirmed.connect(func() -> void:
		if _map_data == null or _encounter_region_entry_idx < 0 or _encounter_region_entry_idx >= _map_data.encounter_entries.size():
			return
		var chosen: Array = []
		for k in _encounter_region_selected_set.keys():
			if bool(_encounter_region_selected_set[k]):
				chosen.append(int(k))
		_map_data.encounter_entries[_encounter_region_entry_idx]["region_ids"] = MapData.normalize_encounter_region_ids(chosen)
		_mark_dirty()
		_rebuild_encounter_list()
	)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	_encounter_region_dialog.add_child(vb)

	# 現在のマップで使用されているリージョンを収集
	var used_regions: Dictionary = {}
	for y in range(_map_data.height):
		for x in range(_map_data.width):
			var rid := _map_data.get_region(Vector2i(x, y))
			if rid >= MapData.REGION_MIN:
				used_regions[rid] = true

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 6)
	vb.add_child(top_row)

	var add_lbl := Label.new()
	add_lbl.text = "番号指定追加 (1〜255):"
	top_row.add_child(add_lbl)

	_encounter_region_custom_spin = SpinBox.new()
	_encounter_region_custom_spin.min_value = MapData.REGION_MIN
	_encounter_region_custom_spin.max_value = MapData.REGION_MAX
	_encounter_region_custom_spin.step = 1
	_encounter_region_custom_spin.value = 1
	top_row.add_child(_encounter_region_custom_spin)

	var add_num_btn := Button.new()
	add_num_btn.text = "チェック追加"
	top_row.add_child(add_num_btn)

	var clear_all_btn := Button.new()
	clear_all_btn.text = "すべて解除 (全域)"
	top_row.add_child(clear_all_btn)

	var scroll := ScrollContainer.new()
	scroll.clip_contents = true
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	vb.add_child(scroll)

	var grid := GridContainer.new()
	grid.columns = 4
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 4)
	scroll.add_child(grid)

	var rebuild_checks := func() -> void:
		for ch in grid.get_children():
			ch.queue_free()
		_encounter_region_checks.clear()
		var display_set: Dictionary = {}
		for rid in range(1, 33):
			display_set[rid] = true
		for k in used_regions.keys():
			display_set[int(k)] = true
		for k in _encounter_region_selected_set.keys():
			if bool(_encounter_region_selected_set[k]):
				display_set[int(k)] = true
		var ids: Array[int] = []
		for k in display_set.keys():
			ids.append(int(k))
		ids.sort()
		for rid: int in ids:
			var cb := CheckBox.new()
			var used_mark := " ★" if used_regions.has(rid) else ""
			cb.text = "%d%s" % [rid, used_mark]
			cb.button_pressed = bool(_encounter_region_selected_set.get(rid, false))
			cb.add_theme_color_override("font_color", MapEditorOverlayNode.get_region_color(rid, 1.0).lightened(0.35))
			var cap_r := rid
			cb.toggled.connect(func(p: bool) -> void:
				_encounter_region_selected_set[cap_r] = p
			)
			grid.add_child(cb)
			_encounter_region_checks[rid] = cb

	add_num_btn.pressed.connect(func() -> void:
		var r := clampi(int(_encounter_region_custom_spin.value), MapData.REGION_MIN, MapData.REGION_MAX)
		_encounter_region_selected_set[r] = true
		rebuild_checks.call()
	)
	clear_all_btn.pressed.connect(func() -> void:
		_encounter_region_selected_set.clear()
		rebuild_checks.call()
	)

	var hint_l := Label.new()
	hint_l.text = "※ ★ は現在のマップに配置されているリージョン番号です。チェックが0件の場合はマップ全体が出現対象になります。"
	hint_l.add_theme_font_size_override("font_size", 11)
	hint_l.modulate = Color(0.75, 0.86, 0.96)
	hint_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(hint_l)

	rebuild_checks.call()
	add_child(_encounter_region_dialog)
	_encounter_region_dialog.popup_centered()


func _update_encounter_button_label() -> void:
	_update_map_settings_button_label()


# ============================================================================
# マップ BGM 設定タブ（マップ設定ウィンドウ内）
# ============================================================================

func _setup_map_bgm_dialog() -> void:
	_map_bgm_dialog = _map_settings_dialog
	if _map_settings_tabs == null:
		return
	var bgm_scroll := ScrollContainer.new()
	bgm_scroll.name = "マップBGM"
	bgm_scroll.clip_contents = true
	bgm_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bgm_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bgm_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bgm_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_map_settings_tabs.add_child(bgm_scroll)

	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_left", 10)
	pad.add_theme_constant_override("margin_top", 10)
	pad.add_theme_constant_override("margin_right", 10)
	pad.add_theme_constant_override("margin_bottom", 10)
	bgm_scroll.add_child(pad)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	pad.add_child(vb)

	var lbl := Label.new()
	lbl.text = "別のマップからこのマップへ移動した時に再生するBGM:"
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(lbl)

	_map_bgm_opt = OptionButton.new()
	_map_bgm_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_bgm_opt.clip_text = true
	_map_bgm_opt.item_selected.connect(func(idx: int) -> void:
		if _is_rebuilding_ui or _map_data == null:
			return
		if idx < 0 or idx >= _map_bgm_opt_ids.size():
			return
		var chosen := _map_bgm_opt_ids[idx]
		if _map_data.bgm_id != chosen:
			_map_data.bgm_id = chosen
			_update_map_bgm_button_label()
			_mark_dirty()
	)
	vb.add_child(_map_bgm_opt)

	var preview_row := HBoxContainer.new()
	preview_row.add_theme_constant_override("separation", 8)
	vb.add_child(preview_row)

	var play_btn := Button.new()
	play_btn.text = "▶ テスト再生"
	play_btn.pressed.connect(func() -> void:
		var sel := _map_bgm_opt.selected
		if sel < 0 or sel >= _map_bgm_opt_ids.size():
			return
		var chosen := _map_bgm_opt_ids[sel]
		if chosen.is_empty() or chosen == AudioManager.NONE_AUDIO_ID:
			AudioManager.stop_bgm()
			return
		AudioManager.play_bgm(chosen, true, _bgm_db)
	)
	preview_row.add_child(play_btn)

	var stop_btn := Button.new()
	stop_btn.text = "■ 停止"
	stop_btn.pressed.connect(func() -> void:
		AudioManager.stop_bgm()
	)
	preview_row.add_child(stop_btn)

	var sep_bgs := HSeparator.new()
	vb.add_child(sep_bgs)

	var bgs_lbl := Label.new()
	bgs_lbl.text = "別のマップからこのマップに移動した時に再生するBGS:"
	bgs_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(bgs_lbl)

	_map_bgs_mode_opt = OptionButton.new()
	_map_bgs_mode_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_bgs_mode_opt.clip_text = true
	_map_bgs_mode_opt.add_item("変更しない/前のBGSを維持", 0)
	_map_bgs_mode_opt.add_item("なし/BGSを停止", 1)
	_map_bgs_mode_opt.add_item("BGSDBを参照", 2)
	_map_bgs_mode_opt.item_selected.connect(func(mode_idx: int) -> void:
		if _is_rebuilding_ui or _map_data == null:
			return
		var use_db := (mode_idx == 2)
		if _map_bgs_db_row != null:
			_map_bgs_db_row.visible = use_db
		var next_bgs := ""
		if mode_idx == 1:
			next_bgs = AudioManager.NONE_AUDIO_ID
		elif mode_idx == 2:
			if _map_bgs_opt != null and _map_bgs_opt_ids.size() > 0:
				var bgs_sel := _map_bgs_opt.selected
				if bgs_sel < 0 or bgs_sel >= _map_bgs_opt_ids.size():
					bgs_sel = 0
					_map_bgs_opt.selected = 0
				next_bgs = _map_bgs_opt_ids[bgs_sel]
		if _map_data.bgs_id != next_bgs:
			_map_data.bgs_id = next_bgs
			_update_map_bgm_button_label()
			_mark_dirty()
	)
	vb.add_child(_map_bgs_mode_opt)

	_map_bgs_db_row = HBoxContainer.new()
	_map_bgs_db_row.add_theme_constant_override("separation", 8)
	_map_bgs_db_row.visible = false
	vb.add_child(_map_bgs_db_row)

	var bgs_db_lbl := Label.new()
	bgs_db_lbl.text = "BGSDB:"
	bgs_db_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_map_bgs_db_row.add_child(bgs_db_lbl)

	_map_bgs_opt = OptionButton.new()
	_map_bgs_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_bgs_opt.clip_text = true
	_map_bgs_opt.item_selected.connect(func(idx: int) -> void:
		if _is_rebuilding_ui or _map_data == null:
			return
		if _map_bgs_mode_opt == null or _map_bgs_mode_opt.selected != 2:
			return
		if idx < 0 or idx >= _map_bgs_opt_ids.size():
			return
		var chosen := _map_bgs_opt_ids[idx]
		if _map_data.bgs_id != chosen:
			_map_data.bgs_id = chosen
			_update_map_bgm_button_label()
			_mark_dirty()
	)
	_map_bgs_db_row.add_child(_map_bgs_opt)

	var bgs_preview_row := HBoxContainer.new()
	bgs_preview_row.add_theme_constant_override("separation", 8)
	vb.add_child(bgs_preview_row)

	var bgs_play_btn := Button.new()
	bgs_play_btn.text = "▶ BGSテスト再生"
	bgs_play_btn.pressed.connect(func() -> void:
		if _map_bgs_mode_opt == null or _map_bgs_mode_opt.selected != 2:
			AudioManager.stop_bgs()
			return
		if _map_bgs_opt == null:
			return
		var sel := _map_bgs_opt.selected
		if sel < 0 or sel >= _map_bgs_opt_ids.size():
			return
		var chosen := _map_bgs_opt_ids[sel]
		if chosen.is_empty() or chosen == AudioManager.NONE_AUDIO_ID:
			AudioManager.stop_bgs()
			return
		AudioManager.play_bgs(chosen, true, _bgs_db)
	)
	bgs_preview_row.add_child(bgs_play_btn)

	var bgs_stop_btn := Button.new()
	bgs_stop_btn.text = "■ BGS停止"
	bgs_stop_btn.pressed.connect(func() -> void:
		AudioManager.stop_bgs()
	)
	bgs_preview_row.add_child(bgs_stop_btn)

	var note := Label.new()
	note.text = "※BGM・BGSともマップ移動時（およびニューゲーム／周回開始時）のみ適用されます（同マップ内の移動や再描画では再生し直しません）。"
	note.modulate = Color(0.75, 0.88, 0.98)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(note)


func _refresh_map_bgm_tab_values() -> void:
	if _map_data == null or _map_bgm_opt == null:
		return
	_bgm_db = DatabaseStorage.load_audio_database(DatabaseStorage.AUDIO_CATEGORY_BGM)
	_bgs_db = DatabaseStorage.load_audio_database(DatabaseStorage.AUDIO_CATEGORY_BGS)
	var prev := _is_rebuilding_ui
	_is_rebuilding_ui = true
	_map_bgm_opt.clear()
	_map_bgm_opt_ids.clear()
	_map_bgm_opt.add_item("（変更しない / 前のBGMを維持）")
	_map_bgm_opt_ids.append("")
	_map_bgm_opt.add_item("（なし / BGMを停止）")
	_map_bgm_opt_ids.append(AudioManager.NONE_AUDIO_ID)
	var cur_id := _map_data.bgm_id
	var sel_idx := 0
	if cur_id == AudioManager.NONE_AUDIO_ID:
		sel_idx = 1
	if _bgm_db != null:
		for entry in _bgm_db.entries:
			if entry == null:
				continue
			var eid := entry.audio_id
			var disp := entry.display_name if not entry.display_name.is_empty() else eid
			_map_bgm_opt.add_item("%s [%s]" % [disp, eid])
			_map_bgm_opt_ids.append(eid)
			if eid == cur_id:
				sel_idx = _map_bgm_opt_ids.size() - 1
	if not cur_id.is_empty() and cur_id != AudioManager.NONE_AUDIO_ID and sel_idx == 0:
		_map_bgm_opt.add_item("（未登録: %s）" % cur_id)
		_map_bgm_opt_ids.append(cur_id)
		sel_idx = _map_bgm_opt_ids.size() - 1
	_map_bgm_opt.selected = sel_idx

	if _map_bgs_mode_opt != null and _map_bgs_opt != null:
		_map_bgs_opt.clear()
		_map_bgs_opt_ids.clear()
		var cur_bgs_id := _map_data.bgs_id.strip_edges()
		var bgs_sel_idx := -1
		if _bgs_db != null:
			for entry in _bgs_db.entries:
				if entry == null:
					continue
				var eid := entry.audio_id
				var disp := entry.display_name if not entry.display_name.is_empty() else eid
				_map_bgs_opt.add_item("%s [%s]" % [disp, eid])
				_map_bgs_opt_ids.append(eid)
				if not cur_bgs_id.is_empty() and cur_bgs_id != AudioManager.NONE_AUDIO_ID and eid == cur_bgs_id:
					bgs_sel_idx = _map_bgs_opt_ids.size() - 1
		if not cur_bgs_id.is_empty() and cur_bgs_id != AudioManager.NONE_AUDIO_ID and bgs_sel_idx < 0:
			_map_bgs_opt.add_item("（未登録: %s）" % cur_bgs_id)
			_map_bgs_opt_ids.append(cur_bgs_id)
			bgs_sel_idx = _map_bgs_opt_ids.size() - 1
		if _map_bgs_opt_ids.is_empty():
			_map_bgs_opt.add_item("（BGSDBに未登録）")
			_map_bgs_opt_ids.append("")
			bgs_sel_idx = 0
		elif bgs_sel_idx < 0:
			bgs_sel_idx = 0
		_map_bgs_opt.selected = bgs_sel_idx

		var bgs_mode := 0
		if cur_bgs_id == AudioManager.NONE_AUDIO_ID:
			bgs_mode = 1
		elif not cur_bgs_id.is_empty():
			bgs_mode = 2
		_map_bgs_mode_opt.selected = bgs_mode
		if _map_bgs_db_row != null:
			_map_bgs_db_row.visible = (bgs_mode == 2)

	_is_rebuilding_ui = prev


func _open_map_bgm_dialog() -> void:
	_open_map_settings_dialog(1)


func _update_map_bgm_button_label() -> void:
	_update_map_settings_button_label()


# ============================================================================
# 統合マップ設定ダイアログ（天候・ループ / マップBGM / 遠景・フォグ / エンカウント / 戦闘背景）
# ============================================================================

func _setup_map_settings_dialog() -> void:
	_map_settings_dialog = AcceptDialog.new()
	_map_settings_dialog.name = "MapSettingsDialog"
	_map_settings_dialog.title = "マップ設定"
	_map_settings_dialog.ok_button_text = "閉じる"
	_map_settings_dialog.min_size = Vector2(720, 460)
	_map_settings_dialog.wrap_controls = false
	var on_close := func() -> void:
		AudioManager.stop_bgm()
		_update_map_settings_button_label()
	_map_settings_dialog.confirmed.connect(on_close)
	_map_settings_dialog.canceled.connect(on_close)
	_EditorUiThemeHelper.apply_editor_theme(_map_settings_dialog)

	_map_settings_tabs = TabContainer.new()
	_map_settings_tabs.name = "MapSettingsTabs"
	_map_settings_tabs.clip_contents = true
	_map_settings_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_settings_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_map_settings_tabs.clip_tabs = true
	_map_settings_dialog.add_child(_map_settings_tabs)

	var basic_scroll := ScrollContainer.new()
	basic_scroll.name = "基本（天候・ループ）"
	basic_scroll.clip_contents = true
	basic_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	basic_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	basic_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	basic_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_map_settings_tabs.add_child(basic_scroll)

	var basic_pad := MarginContainer.new()
	basic_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	basic_pad.add_theme_constant_override("margin_left", 10)
	basic_pad.add_theme_constant_override("margin_top", 10)
	basic_pad.add_theme_constant_override("margin_right", 10)
	basic_pad.add_theme_constant_override("margin_bottom", 10)
	basic_scroll.add_child(basic_pad)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 12)
	basic_pad.add_child(vb)

	# 1. 天候の設定
	var weather_hdr := Label.new()
	weather_hdr.text = "■ 天候の設定（マップ遷移時に適用）"
	weather_hdr.add_theme_color_override("font_color", Color(0.55, 0.85, 1.0))
	vb.add_child(weather_hdr)

	var weather_grid := GridContainer.new()
	weather_grid.columns = 2
	weather_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	weather_grid.add_theme_constant_override("h_separation", 10)
	weather_grid.add_theme_constant_override("v_separation", 8)
	vb.add_child(weather_grid)

	var w_lbl := Label.new()
	w_lbl.text = "天候:"
	weather_grid.add_child(w_lbl)

	_map_weather_opt = OptionButton.new()
	_map_weather_opt.name = "MapWeatherOption"
	_map_weather_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for opt_entry: Dictionary in MapData.WEATHER_SETTING_OPTIONS:
		_map_weather_opt.add_item(str(opt_entry["label"]), int(opt_entry["id"]))
	_map_weather_opt.item_selected.connect(func(idx: int) -> void:
		if _is_rebuilding_ui or _map_data == null:
			return
		var chosen_id := _map_weather_opt.get_item_id(idx)
		if _map_data.weather_type != chosen_id:
			_map_data.weather_type = chosen_id
			_update_map_settings_button_label()
			_mark_dirty()
	)
	weather_grid.add_child(_map_weather_opt)

	var p_lbl := Label.new()
	p_lbl.text = "強さ (0〜9):"
	weather_grid.add_child(p_lbl)

	_map_weather_power_spin = SpinBox.new()
	_map_weather_power_spin.name = "MapWeatherPowerSpin"
	_map_weather_power_spin.min_value = MapData.WEATHER_POWER_MIN
	_map_weather_power_spin.max_value = MapData.WEATHER_POWER_MAX
	_map_weather_power_spin.step = 1
	_map_weather_power_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_weather_power_spin.value_changed.connect(func(v: float) -> void:
		if _is_rebuilding_ui or _map_data == null:
			return
		var clamped := clampi(int(round(v)), MapData.WEATHER_POWER_MIN, MapData.WEATHER_POWER_MAX)
		if _map_data.weather_power != clamped:
			_map_data.weather_power = clamped
			_update_map_settings_button_label()
			_mark_dirty()
	)
	weather_grid.add_child(_map_weather_power_spin)

	var weather_note := Label.new()
	weather_note.text = "※「変更なし」の場合は遷移前の天候を維持します。それ以外はマップ遷移時に指定の天候・強さを適用します。"
	weather_note.modulate = Color(0.75, 0.88, 0.98)
	weather_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(weather_note)

	vb.add_child(HSeparator.new())

	# 2. マップをループするか
	var loop_hdr := Label.new()
	loop_hdr.text = "■ マップをループするか（複数選択可）"
	loop_hdr.add_theme_color_override("font_color", Color(0.55, 0.85, 1.0))
	vb.add_child(loop_hdr)

	var loop_row := HBoxContainer.new()
	loop_row.add_theme_constant_override("separation", 18)
	vb.add_child(loop_row)

	_map_loop_h_check = CheckBox.new()
	_map_loop_h_check.name = "MapLoopHorizontalCheck"
	_map_loop_h_check.text = "横にループ"
	_map_loop_h_check.toggled.connect(func(pressed: bool) -> void:
		if _is_rebuilding_ui or _map_data == null:
			return
		if _map_data.loop_horizontal != pressed:
			_map_data.loop_horizontal = pressed
			_update_map_settings_button_label()
			_mark_dirty()
	)
	loop_row.add_child(_map_loop_h_check)

	_map_loop_v_check = CheckBox.new()
	_map_loop_v_check.name = "MapLoopVerticalCheck"
	_map_loop_v_check.text = "縦にループ"
	_map_loop_v_check.toggled.connect(func(pressed: bool) -> void:
		if _is_rebuilding_ui or _map_data == null:
			return
		if _map_data.loop_vertical != pressed:
			_map_data.loop_vertical = pressed
			_update_map_settings_button_label()
			_mark_dirty()
	)
	loop_row.add_child(_map_loop_v_check)

	add_child(_map_settings_dialog)

	# 統合タブ（1: マップBGM, 2: 遠景・フォグ, 3: エンカウント, 4: 戦闘背景）を構築
	_setup_map_bgm_dialog()
	_setup_map_backdrop_dialog()
	_setup_encounter_dialog()
	_setup_map_battle_bg_dialog()

	_TouchUiHelper.apply_tab_container_touch_style(_map_settings_tabs)
	_EditorTouchAndKeyboardHelper.attach_to(_map_settings_dialog)


func _open_map_settings_dialog(initial_tab: int = 0) -> void:
	if _map_data == null or _map_settings_dialog == null:
		return
	_is_rebuilding_ui = true
	var sel_idx := 0
	for i in range(_map_weather_opt.item_count):
		if _map_weather_opt.get_item_id(i) == _map_data.weather_type:
			sel_idx = i
			break
	_map_weather_opt.select(sel_idx)
	_map_weather_power_spin.value = _map_data.get_clamped_weather_power()
	_map_loop_h_check.button_pressed = _map_data.loop_horizontal
	_map_loop_v_check.button_pressed = _map_data.loop_vertical
	_is_rebuilding_ui = false

	# 全統合タブの最新DB内容・設定値を同期
	_refresh_map_bgm_tab_values()
	_map_data.ensure_backdrop_layers()
	_refresh_backdrop_dialog_values(MapBackdropHelper.KIND_PANORAMA, false)
	_refresh_backdrop_dialog_values(MapBackdropHelper.KIND_FOG, true)
	_refresh_encounter_tab_values()
	_refresh_map_battle_bg_tab_values()

	if _map_settings_tabs != null and _map_settings_tabs.get_tab_count() > 0:
		_map_settings_tabs.current_tab = clampi(initial_tab, 0, _map_settings_tabs.get_tab_count() - 1)
	_DisplayWindowHelper.popup_dialog_responsive(_map_settings_dialog, 0.84, Vector2i(780, 520))


func _update_map_settings_button_label() -> void:
	if _map_settings_btn == null or _map_data == null:
		return
	var w_txt := _map_data.get_weather_setting_label()
	if _map_data.weather_type == MapData.WEATHER_RAIN or _map_data.weather_type == MapData.WEATHER_SNOW:
		w_txt = "%s(%d)" % [w_txt, _map_data.get_clamped_weather_power()]
	var loop_parts: Array[String] = []
	if _map_data.loop_horizontal:
		loop_parts.append("横")
	if _map_data.loop_vertical:
		loop_parts.append("縦")
	var loop_txt := "".join(loop_parts) if not loop_parts.is_empty() else "なし"

	var bgm_txt := "未設定"
	if _map_data.bgm_id == AudioManager.NONE_AUDIO_ID:
		bgm_txt = "なし(停止)"
	elif not _map_data.bgm_id.is_empty():
		bgm_txt = _map_data.bgm_id
		if _bgm_db != null:
			for entry in _bgm_db.entries:
				if entry != null and entry.audio_id == _map_data.bgm_id:
					bgm_txt = entry.display_name if not entry.display_name.is_empty() else _map_data.bgm_id
					break

	var bgs_txt := "維持"
	var cur_bgs_id := _map_data.bgs_id.strip_edges()
	if cur_bgs_id == AudioManager.NONE_AUDIO_ID:
		bgs_txt = "なし(停止)"
	elif not cur_bgs_id.is_empty():
		bgs_txt = cur_bgs_id
		if _bgs_db != null:
			for entry in _bgs_db.entries:
				if entry != null and entry.audio_id == cur_bgs_id:
					bgs_txt = entry.display_name if not entry.display_name.is_empty() else cur_bgs_id
					break

	_map_data.ensure_backdrop_layers()
	var p_cnt := 0
	var f_cnt := 0
	for i in range(1, MapBackdropHelper.LAYER_COUNT + 1):
		if not str(_map_data.get_panorama_layer(i).get("image_path", "")).strip_edges().is_empty():
			p_cnt += 1
		if not str(_map_data.get_fog_layer(i).get("image_path", "")).strip_edges().is_empty():
			f_cnt += 1

	var enc_txt := "なし"
	if _map_data.has_encounters():
		enc_txt = "%d歩 (%d種)" % [_map_data.encounter_steps, _map_data.encounter_entries.size()]
	elif _map_data.encounter_steps > 0:
		enc_txt = "%d歩 (敵未登録)" % _map_data.encounter_steps

	if _battle_bg_db == null:
		_battle_bg_db = DatabaseStorage.load_battle_background_database()
	var cur_def := _map_data.default_battle_background_id.strip_edges()
	var bg_txt := "未設定"
	if not cur_def.is_empty():
		bg_txt = _battle_bg_db.get_background_display_name(cur_def) if _battle_bg_db != null else cur_def
	var tag_cnt := _map_data.background_tag_battlebacks.size()
	if tag_cnt > 0:
		bg_txt += " (+タグ%d)" % tag_cnt

	_map_settings_btn.text = "マップ設定..."
	_map_settings_btn.tooltip_text = "マップ設定（天候:%s / ループ:%s）\nBGM: %s / BGS: %s\n遠景/フォグ: %d/%d\nエンカウント: %s\n戦闘背景: %s" % [
		w_txt, loop_txt, bgm_txt, bgs_txt, p_cnt, f_cnt, enc_txt, bg_txt
	]


# ============================================================================
# マップ 戦闘背景設定タブ（マップ設定ウィンドウ内）
# ============================================================================

func _setup_map_battle_bg_dialog() -> void:
	_map_battle_bg_dialog = _map_settings_dialog
	if _map_settings_tabs == null:
		return
	var bg_scroll := ScrollContainer.new()
	bg_scroll.name = "戦闘背景"
	bg_scroll.clip_contents = true
	bg_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bg_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bg_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bg_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_map_settings_tabs.add_child(bg_scroll)

	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_left", 10)
	pad.add_theme_constant_override("margin_top", 10)
	pad.add_theme_constant_override("margin_right", 10)
	pad.add_theme_constant_override("margin_bottom", 10)
	bg_scroll.add_child(pad)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	pad.add_child(vb)

	var def_lbl := Label.new()
	def_lbl.text = "■ マップ全体の戦闘背景（足元タイルの背景タグに一致しない場合に使用）"
	def_lbl.add_theme_color_override("font_color", Color(0.68, 0.88, 1.0))
	vb.add_child(def_lbl)

	_map_battle_bg_default_opt = OptionButton.new()
	_map_battle_bg_default_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_battle_bg_default_opt.clip_text = true
	_map_battle_bg_default_opt.item_selected.connect(func(idx: int) -> void:
		if _is_rebuilding_ui or _map_data == null:
			return
		if idx < 0 or idx >= _map_battle_bg_opt_ids.size():
			return
		var chosen := _map_battle_bg_opt_ids[idx]
		if _map_data.default_battle_background_id != chosen:
			_map_data.default_battle_background_id = chosen
			_update_map_battle_bg_button_label()
			_mark_dirty()
	)
	vb.add_child(_map_battle_bg_default_opt)

	vb.add_child(HSeparator.new())

	var tag_lbl := Label.new()
	tag_lbl.text = "■ 背景タグごとの戦闘背景設定（タグ 1〜99 / タイルセット設定よりマップ設定を優先）"
	tag_lbl.add_theme_color_override("font_color", Color(0.68, 0.88, 1.0))
	vb.add_child(tag_lbl)

	var add_row := HBoxContainer.new()
	add_row.add_theme_constant_override("separation", 8)
	vb.add_child(add_row)

	var n_lbl := Label.new()
	n_lbl.text = "背景タグ:"
	add_row.add_child(n_lbl)

	_map_battle_bg_tag_spin = SpinBox.new()
	_map_battle_bg_tag_spin.min_value = 1
	_map_battle_bg_tag_spin.max_value = 99
	_map_battle_bg_tag_spin.step = 1
	_map_battle_bg_tag_spin.value = 1
	_map_battle_bg_tag_spin.custom_minimum_size = Vector2(76, 0)
	add_row.add_child(_map_battle_bg_tag_spin)

	_map_battle_bg_tag_opt = OptionButton.new()
	_map_battle_bg_tag_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_battle_bg_tag_opt.clip_text = true
	add_row.add_child(_map_battle_bg_tag_opt)

	var set_btn := Button.new()
	set_btn.text = "設定 / 更新"
	set_btn.pressed.connect(func() -> void:
		if _map_data == null or _map_battle_bg_tag_opt == null:
			return
		var sel := _map_battle_bg_tag_opt.selected
		if sel < 0 or sel >= _map_battle_bg_opt_ids.size():
			return
		var tag_n := clampi(int(_map_battle_bg_tag_spin.value), 1, 99)
		_map_data.set_battle_background_for_tag(tag_n, _map_battle_bg_opt_ids[sel])
		_refresh_map_battle_bg_tag_list()
		_update_map_battle_bg_button_label()
		_mark_dirty()
	)
	add_row.add_child(set_btn)

	_map_battle_bg_tag_list_box = VBoxContainer.new()
	_map_battle_bg_tag_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_battle_bg_tag_list_box.add_theme_constant_override("separation", 4)
	vb.add_child(_map_battle_bg_tag_list_box)


func _refresh_map_battle_bg_tab_values() -> void:
	if _map_data == null or _map_battle_bg_default_opt == null:
		return
	_battle_bg_db = DatabaseStorage.load_battle_background_database()
	var prev := _is_rebuilding_ui
	_is_rebuilding_ui = true
	_map_battle_bg_default_opt.clear()
	_map_battle_bg_tag_opt.clear()
	_map_battle_bg_opt_ids.clear()
	_map_battle_bg_default_opt.add_item("（未設定 / なし）")
	_map_battle_bg_tag_opt.add_item("（未設定 / 解除）")
	_map_battle_bg_opt_ids.append("")
	var cur_def := _map_data.default_battle_background_id.strip_edges()
	var sel_def := 0
	if _battle_bg_db != null:
		for bg: BattleBackgroundData in _battle_bg_db.backgrounds:
			if bg != null and not bg.bg_id.is_empty():
				var lbl := "%s (%s)" % [bg.display_name, bg.bg_id]
				_map_battle_bg_default_opt.add_item(lbl)
				_map_battle_bg_tag_opt.add_item(lbl)
				_map_battle_bg_opt_ids.append(bg.bg_id)
				if bg.bg_id == cur_def:
					sel_def = _map_battle_bg_opt_ids.size() - 1
	if not cur_def.is_empty() and sel_def == 0:
		var missing_lbl := "（未登録: %s）" % cur_def
		_map_battle_bg_default_opt.add_item(missing_lbl)
		_map_battle_bg_tag_opt.add_item(missing_lbl)
		_map_battle_bg_opt_ids.append(cur_def)
		sel_def = _map_battle_bg_opt_ids.size() - 1
	_map_battle_bg_default_opt.select(sel_def)
	_map_battle_bg_tag_opt.select(0)
	_is_rebuilding_ui = prev
	_refresh_map_battle_bg_tag_list()


func _open_map_battle_bg_dialog() -> void:
	_open_map_settings_dialog(4)


func _refresh_map_battle_bg_tag_list() -> void:
	if _map_battle_bg_tag_list_box == null or _map_data == null:
		return
	for ch in _map_battle_bg_tag_list_box.get_children():
		ch.queue_free()
	var tags: Array[int] = []
	for k in _map_data.background_tag_battlebacks.keys():
		var ti := int(str(k))
		if ti >= 1 and ti <= 99 and not _map_data.get_battle_background_for_tag(ti).is_empty():
			if not tags.has(ti):
				tags.append(ti)
	tags.sort()
	if tags.is_empty():
		var l := Label.new()
		l.text = "（背景タグ別の戦闘背景は未設定です）"
		l.modulate = Color(0.75, 0.78, 0.85)
		_map_battle_bg_tag_list_box.add_child(l)
		return
	for tag_n: int in tags:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_map_battle_bg_tag_list_box.add_child(row)
		var bg_id := _map_data.get_battle_background_for_tag(tag_n)
		var bg_disp := _battle_bg_db.get_background_display_name(bg_id) if _battle_bg_db != null else bg_id
		var lbl := Label.new()
		lbl.text = "背景タグ %02d → %s (%s)" % [tag_n, bg_disp, bg_id]
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(lbl)
		var del_b := Button.new()
		del_b.text = "解除"
		var cap_tag := tag_n
		del_b.pressed.connect(func() -> void:
			_map_data.set_battle_background_for_tag(cap_tag, "")
			_refresh_map_battle_bg_tag_list()
			_update_map_battle_bg_button_label()
			_mark_dirty()
		)
		row.add_child(del_b)


func _update_map_battle_bg_button_label() -> void:
	_update_map_settings_button_label()


# ============================================================================
# 遠景・フォグ（各5レイヤー）設定タブ（マップ設定ウィンドウ内）
# ============================================================================

func _setup_map_backdrop_dialog() -> void:
	_map_backdrop_dialog = _map_settings_dialog
	if _map_settings_tabs == null:
		return
	var outer_scroll := ScrollContainer.new()
	outer_scroll.name = "遠景・フォグ"
	outer_scroll.clip_contents = true
	outer_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_map_settings_tabs.add_child(outer_scroll)

	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_left", 10)
	pad.add_theme_constant_override("margin_top", 10)
	pad.add_theme_constant_override("margin_right", 10)
	pad.add_theme_constant_override("margin_bottom", 10)
	outer_scroll.add_child(pad)

	var root := VBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 8)
	pad.add_child(root)

	var desc := Label.new()
	desc.text = "遠景はマップタイルの背面（1が最奥、5が手前）、フォグはキャラクターの手前（1が奥、5が最前面）に描画されます。\n「エディタ表示」はマップエディタ上のプレビューのみ切り替え、ゲーム本編では画像が設定されていれば常時表示されます。"
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.modulate = Color(0.82, 0.88, 0.96)
	root.add_child(desc)

	_map_backdrop_tab = TabContainer.new()
	_map_backdrop_tab.clip_contents = true
	_map_backdrop_tab.clip_tabs = true
	_map_backdrop_tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_backdrop_tab.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	root.add_child(_map_backdrop_tab)

	_backdrop_rows[MapBackdropHelper.KIND_PANORAMA] = _build_backdrop_tab_page(
		MapBackdropHelper.KIND_PANORAMA,
		"遠景 (graphics/panorama)",
		false
	)
	_backdrop_rows[MapBackdropHelper.KIND_FOG] = _build_backdrop_tab_page(
		MapBackdropHelper.KIND_FOG,
		"フォグ (graphics/fog)",
		true
	)


func _build_backdrop_tab_page(kind: String, tab_title: String, is_fog: bool) -> Array:
	var hscroll := ScrollContainer.new()
	hscroll.name = tab_title
	hscroll.clip_contents = true
	hscroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	hscroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_map_backdrop_tab.add_child(hscroll)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 8)
	hscroll.add_child(vbox)

	var rows: Array = []
	for i in range(MapBackdropHelper.LAYER_COUNT):
		var layer_num := i + 1
		var panel := PanelContainer.new()
		vbox.add_child(panel)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		panel.add_child(row)

		var title_lbl := Label.new()
		title_lbl.text = "レイヤー %d" % layer_num
		title_lbl.custom_minimum_size = Vector2(72, 0)
		row.add_child(title_lbl)

		var img_opt := OptionButton.new()
		img_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		img_opt.custom_minimum_size = Vector2(220, 0)
		row.add_child(img_opt)

		var sx_lbl := Label.new()
		sx_lbl.text = "X速度:"
		row.add_child(sx_lbl)
		var sx_spin := SpinBox.new()
		sx_spin.min_value = -50.0
		sx_spin.max_value = 50.0
		sx_spin.step = 0.5
		sx_spin.custom_minimum_size = Vector2(82, 0)
		row.add_child(sx_spin)

		var sy_lbl := Label.new()
		sy_lbl.text = "Y速度:"
		row.add_child(sy_lbl)
		var sy_spin := SpinBox.new()
		sy_spin.min_value = -50.0
		sy_spin.max_value = 50.0
		sy_spin.step = 0.5
		sy_spin.custom_minimum_size = Vector2(82, 0)
		row.add_child(sy_spin)

		var blend_opt: OptionButton = null
		if is_fog:
			var bl_lbl := Label.new()
			bl_lbl.text = "合成:"
			row.add_child(bl_lbl)
			blend_opt = OptionButton.new()
			blend_opt.custom_minimum_size = Vector2(80, 0)
			for bopt: Dictionary in MapBackdropHelper.BLEND_MODE_OPTIONS:
				blend_opt.add_item(str(bopt["label"]), int(bopt["id"]))
			row.add_child(blend_opt)

		var vis_check := CheckBox.new()
		vis_check.text = "エディタ表示"
		vis_check.button_pressed = true
		row.add_child(vis_check)

		var row_info := {
			"layer_num": layer_num,
			"img_opt": img_opt,
			"img_paths": PackedStringArray(),
			"sx_spin": sx_spin,
			"sy_spin": sy_spin,
			"blend_opt": blend_opt,
			"vis_check": vis_check,
		}
		rows.append(row_info)

		var apply_cb := func() -> void:
			if _is_rebuilding_ui or _map_data == null:
				return
			var paths: PackedStringArray = row_info["img_paths"]
			var sel_i := img_opt.selected
			var chosen_path := paths[sel_i] if (sel_i >= 0 and sel_i < paths.size()) else ""
			var cfg := {
				"image_path": chosen_path,
				"scroll_x": sx_spin.value,
				"scroll_y": sy_spin.value,
				"editor_visible": vis_check.button_pressed,
			}
			if is_fog and blend_opt != null:
				cfg["blend_mode"] = blend_opt.get_selected_id()
				_map_data.set_fog_layer(layer_num, cfg)
				map_view.apply_fog_layer(layer_num, cfg)
			else:
				_map_data.set_panorama_layer(layer_num, cfg)
				map_view.apply_panorama_layer(layer_num, cfg)
			_update_map_backdrop_button_label()
			_mark_dirty()

		img_opt.item_selected.connect(func(_idx: int) -> void: apply_cb.call())
		sx_spin.value_changed.connect(func(_v: float) -> void: apply_cb.call())
		sy_spin.value_changed.connect(func(_v: float) -> void: apply_cb.call())
		vis_check.toggled.connect(func(_p: bool) -> void: apply_cb.call())
		if blend_opt != null:
			blend_opt.item_selected.connect(func(_idx: int) -> void: apply_cb.call())

	return rows


func _open_map_backdrop_dialog() -> void:
	_open_map_settings_dialog(2)


func _refresh_backdrop_dialog_values(kind: String, is_fog: bool) -> void:
	var rows: Array = _backdrop_rows.get(kind, [])
	var available := MapBackdropHelper.list_fog_paths() if is_fog else MapBackdropHelper.list_panorama_paths()
	var prev_rebuild := _is_rebuilding_ui
	_is_rebuilding_ui = true
	for r_var in rows:
		var r := r_var as Dictionary
		var layer_num := int(r["layer_num"])
		var cfg := _map_data.get_fog_layer(layer_num) if is_fog else _map_data.get_panorama_layer(layer_num)
		var cur_path := str(cfg.get("image_path", "")).strip_edges()

		var img_opt := r["img_opt"] as OptionButton
		img_opt.clear()
		var paths := PackedStringArray([""])
		img_opt.add_item("(なし)", 0)
		var sel_idx := 0
		for p: String in available:
			var idx := paths.size()
			paths.push_back(p)
			img_opt.add_item(MapBackdropHelper.format_asset_display_name(p, kind), idx)
			if p == cur_path:
				sel_idx = idx
		if not cur_path.is_empty() and sel_idx == 0:
			var extra_idx := paths.size()
			paths.push_back(cur_path)
			img_opt.add_item(MapBackdropHelper.format_asset_display_name(cur_path, kind), extra_idx)
			sel_idx = extra_idx
		r["img_paths"] = paths
		img_opt.select(sel_idx)

		(r["sx_spin"] as SpinBox).value = float(cfg.get("scroll_x", 0.0))
		(r["sy_spin"] as SpinBox).value = float(cfg.get("scroll_y", 0.0))
		(r["vis_check"] as CheckBox).button_pressed = bool(cfg.get("editor_visible", true))
		if is_fog:
			var blend_opt := r["blend_opt"] as OptionButton
			var bm := clampi(int(cfg.get("blend_mode", MapBackdropHelper.BLEND_NORMAL)), MapBackdropHelper.BLEND_NORMAL, MapBackdropHelper.BLEND_SUB)
			for bi in range(blend_opt.item_count):
				if blend_opt.get_item_id(bi) == bm:
					blend_opt.select(bi)
					break
	_is_rebuilding_ui = prev_rebuild


func _update_map_backdrop_button_label() -> void:
	_update_map_settings_button_label()


# ============================================================================
# イベント複数ページ・グラフィック拡張・半歩ずらし・起動条件・拡張範囲・出現条件 UI
# ============================================================================

func _setup_extended_event_controls() -> void:
	var entity_vbox := ev_msg_edit.get_parent() as VBoxContainer
	if entity_vbox == null:
		return

	# プレイヤーキャラチップのプレビュー＋選択ウィンドウ起動ボタン
	var p_prev_row := HBoxContainer.new()
	p_prev_row.add_theme_constant_override("separation", 8)
	var p_prev_box := CharachipPickerDialog.create_preview_box(Vector2(48, 48), true, _open_player_charachip_picker)
	_player_chip_preview_tex = p_prev_box["texture_rect"]
	_player_chip_preview_empty = p_prev_box["empty_label"]
	p_prev_row.add_child(p_prev_box["panel"])

	var p_prev_right := VBoxContainer.new()
	p_prev_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_prev_right.add_theme_constant_override("separation", 4)
	p_prev_row.add_child(p_prev_right)

	_player_chip_preview_name = Label.new()
	_player_chip_preview_name.add_theme_font_size_override("font_size", 11)
	_player_chip_preview_name.modulate = Color(0.84, 0.92, 1.0)
	_player_chip_preview_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	p_prev_right.add_child(_player_chip_preview_name)

	_player_chip_pick_btn = Button.new()
	_player_chip_pick_btn.text = "一覧から選択..."
	_player_chip_pick_btn.tooltip_text = "プレビュー付きのキャラチップ選択ウィンドウを開きます"
	_player_chip_pick_btn.pressed.connect(_open_player_charachip_picker)
	p_prev_right.add_child(_player_chip_pick_btn)

	entity_vbox.add_child(p_prev_row)
	entity_vbox.move_child(p_prev_row, player_chip_opt.get_index() + 1)

	# プレイヤー歩行画像参照の注記
	var p_note := Label.new()
	p_note.text = "※プレイ時は味方バトラーDBの「歩行画像」を優先参照します。"
	p_note.add_theme_font_size_override("font_size", 11)
	p_note.modulate = Color(0.70, 0.86, 1.0)
	p_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	entity_vbox.add_child(p_note)
	entity_vbox.move_child(p_note, p_prev_row.get_index() + 1)

	# ページ選択バーをイベント名の下に挿入
	var page_hdr := Label.new()
	page_hdr.text = "イベントページ（条件合致する最後のページが出現）:"
	page_hdr.add_theme_font_size_override("font_size", 12)
	page_hdr.add_theme_color_override("font_color", Color(0.65, 0.88, 1.0))
	entity_vbox.add_child(page_hdr)
	entity_vbox.move_child(page_hdr, ev_pos_label.get_index() + 1)

	var page_row := HBoxContainer.new()
	page_row.add_theme_constant_override("separation", 4)
	entity_vbox.add_child(page_row)
	entity_vbox.move_child(page_row, page_hdr.get_index() + 1)

	_ev_page_opt = OptionButton.new()
	_ev_page_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ev_page_opt.clip_text = true
	_ev_page_opt.item_selected.connect(func(idx: int) -> void:
		if _is_rebuilding_ui:
			return
		_selected_page_idx = idx
		_rebuild_map_characters_preview()
		_refresh_event_detail()
	)
	page_row.add_child(_ev_page_opt)

	_ev_page_add_btn = Button.new()
	_ev_page_add_btn.text = "+"
	_ev_page_add_btn.tooltip_text = "新規ページを追加"
	_ev_page_add_btn.pressed.connect(func() -> void:
		var ev := _get_selected_event()
		if ev == null:
			return
		var np := MapEventPageData.new()
		ev.pages.append(np)
		_selected_page_idx = ev.pages.size() - 1
		_rebuild_map_characters_preview()
		_refresh_event_list(false)
		_mark_dirty()
	)
	page_row.add_child(_ev_page_add_btn)

	_ev_page_dup_btn = Button.new()
	_ev_page_dup_btn.text = "複製"
	_ev_page_dup_btn.pressed.connect(func() -> void:
		var ev := _get_selected_event()
		var p := _get_selected_page()
		if ev == null or p == null:
			return
		ev.pages.append(p.duplicate_page())
		_selected_page_idx = ev.pages.size() - 1
		_rebuild_map_characters_preview()
		_refresh_event_list(false)
		_mark_dirty()
	)
	page_row.add_child(_ev_page_dup_btn)

	_ev_page_del_btn = Button.new()
	_ev_page_del_btn.text = "削除"
	_ev_page_del_btn.pressed.connect(func() -> void:
		var ev := _get_selected_event()
		if ev == null or ev.pages.size() <= 1:
			return
		ev.pages.remove_at(_selected_page_idx)
		_selected_page_idx = clampi(_selected_page_idx, 0, ev.pages.size() - 1)
		ev.sync_legacy_fields_from_first_page()
		_rebuild_map_characters_preview()
		_refresh_event_list(false)
		_mark_dirty()
	)
	page_row.add_child(_ev_page_del_btn)

	# 出現条件ボタン
	_ev_cond_btn = Button.new()
	_ev_cond_btn.text = "出現条件を編集... (0件)"
	_ev_cond_btn.pressed.connect(_open_event_condition_dialog)
	entity_vbox.add_child(_ev_cond_btn)
	entity_vbox.move_child(_ev_cond_btn, page_row.get_index() + 1)

	# グラフィック種別 + 通常タイルID行（ev_chip_opt の直前に挿入）
	var gtype_lbl := Label.new()
	gtype_lbl.text = "イベント画像種別:"
	entity_vbox.add_child(gtype_lbl)
	entity_vbox.move_child(gtype_lbl, ev_chip_opt.get_index())

	_ev_graphic_type_opt = OptionButton.new()
	_ev_graphic_type_opt.clip_text = true
	_ev_graphic_type_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ev_graphic_type_opt.add_item("キャラチップ (3x4)", MapEventPageData.GraphicType.CHARACHIP)
	_ev_graphic_type_opt.add_item("通常タイル (タイルID 0以上)", MapEventPageData.GraphicType.TILE)
	_ev_graphic_type_opt.add_item("表示なし", MapEventPageData.GraphicType.NONE)
	_ev_graphic_type_opt.item_selected.connect(func(idx: int) -> void:
		var ev := _get_selected_event()
		var page := _get_selected_page()
		if _is_rebuilding_ui or ev == null or page == null:
			return
		page.graphic_type = _ev_graphic_type_opt.get_item_id(idx)
		if page.graphic_type == MapEventPageData.GraphicType.CHARACHIP and page.charachip_path.is_empty() and not _charachip_paths.is_empty():
			page.charachip_path = _charachip_paths[0]
		ev.sync_legacy_fields_from_first_page()
		_rebuild_map_characters_preview()
		_refresh_event_detail()
		_mark_dirty()
	)
	entity_vbox.add_child(_ev_graphic_type_opt)
	entity_vbox.move_child(_ev_graphic_type_opt, gtype_lbl.get_index() + 1)

	# イベント画像プレビュー＋キャラチップ選択ウィンドウ起動ボタン
	_ev_graphic_preview_row = HBoxContainer.new()
	_ev_graphic_preview_row.add_theme_constant_override("separation", 8)
	var ev_prev_box := CharachipPickerDialog.create_preview_box(Vector2(56, 56), true, _open_event_charachip_picker)
	_ev_graphic_preview_tex = ev_prev_box["texture_rect"]
	_ev_graphic_preview_empty = ev_prev_box["empty_label"]
	_ev_graphic_preview_row.add_child(ev_prev_box["panel"])

	var ev_prev_right := VBoxContainer.new()
	ev_prev_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ev_prev_right.add_theme_constant_override("separation", 4)
	_ev_graphic_preview_row.add_child(ev_prev_right)

	_ev_graphic_preview_name = Label.new()
	_ev_graphic_preview_name.add_theme_font_size_override("font_size", 11)
	_ev_graphic_preview_name.modulate = Color(0.84, 0.92, 1.0)
	_ev_graphic_preview_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	ev_prev_right.add_child(_ev_graphic_preview_name)

	_ev_chip_pick_btn = Button.new()
	_ev_chip_pick_btn.text = "キャラチップ選択..."
	_ev_chip_pick_btn.tooltip_text = "プレビュー付きのキャラチップ選択ウィンドウを開きます"
	_ev_chip_pick_btn.pressed.connect(_open_event_charachip_picker)
	ev_prev_right.add_child(_ev_chip_pick_btn)

	entity_vbox.add_child(_ev_graphic_preview_row)
	entity_vbox.move_child(_ev_graphic_preview_row, _ev_graphic_type_opt.get_index() + 1)

	_ev_tile_row = HBoxContainer.new()
	_ev_tile_row.add_theme_constant_override("separation", 4)
	_ev_tile_row.visible = false
	var t_lbl := Label.new()
	t_lbl.text = "タイルID:"
	_ev_tile_row.add_child(t_lbl)

	_ev_tile_id_spin = SpinBox.new()
	_ev_tile_id_spin.min_value = 0
	_ev_tile_id_spin.max_value = 9999
	_ev_tile_id_spin.step = 1
	_ev_tile_id_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ev_tile_id_spin.value_changed.connect(func(v: float) -> void:
		var page := _get_selected_page()
		if _is_rebuilding_ui or page == null:
			return
		page.tile_id = maxi(0, int(v))
		_rebuild_map_characters_preview()
		_update_event_graphic_preview()
		_mark_dirty()
	)
	_ev_tile_row.add_child(_ev_tile_id_spin)

	_ev_tile_pick_btn = Button.new()
	_ev_tile_pick_btn.text = "パレット選択値"
	_ev_tile_pick_btn.tooltip_text = "タイルパレットで選択中の通常タイルID (0以上) をセットします。"
	_ev_tile_pick_btn.pressed.connect(func() -> void:
		var page := _get_selected_page()
		if page == null:
			return
		if _selected_tile_id >= 0:
			page.tile_id = _selected_tile_id
			_ev_tile_id_spin.value = _selected_tile_id
			_rebuild_map_characters_preview()
			_update_event_graphic_preview()
			_mark_dirty()
		else:
			_update_status("通常タイル（ID 0以上）をタイルパレットで選択してください。")
	)
	_ev_tile_row.add_child(_ev_tile_pick_btn)
	entity_vbox.add_child(_ev_tile_row)
	entity_vbox.move_child(_ev_tile_row, ev_chip_opt.get_index() + 1)

	# 半歩ずらし・起動条件・接触判定拡張・コマンド編集ボタンを末尾に追加
	_ev_half_left_check = CheckBox.new()
	_ev_half_left_check.text = "表示を左に半歩 (0.5タイル) ずらす"
	_ev_half_left_check.toggled.connect(func(pressed: bool) -> void:
		var page := _get_selected_page()
		if _is_rebuilding_ui or page == null:
			return
		page.offset_half_left = pressed
		_rebuild_map_characters_preview()
		_mark_dirty()
	)
	entity_vbox.add_child(_ev_half_left_check)

	_ev_half_up_check = CheckBox.new()
	_ev_half_up_check.text = "表示を上に半歩 (0.5タイル) ずらす"
	_ev_half_up_check.toggled.connect(func(pressed: bool) -> void:
		var page := _get_selected_page()
		if _is_rebuilding_ui or page == null:
			return
		page.offset_half_up = pressed
		_rebuild_map_characters_preview()
		_mark_dirty()
	)
	entity_vbox.add_child(_ev_half_up_check)

	var trig_lbl := Label.new()
	trig_lbl.text = "起動条件（トリガー）:"
	entity_vbox.add_child(trig_lbl)

	_ev_trigger_opt = OptionButton.new()
	_ev_trigger_opt.clip_text = true
	_ev_trigger_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ev_trigger_opt.add_item("決定キー", MapEventPageData.Trigger.ACTION_BUTTON)
	_ev_trigger_opt.add_item("プレイヤーから接触", MapEventPageData.Trigger.PLAYER_TOUCH)
	_ev_trigger_opt.add_item("イベントから接触", MapEventPageData.Trigger.EVENT_TOUCH)
	_ev_trigger_opt.add_item("自動実行", MapEventPageData.Trigger.AUTORUN)
	_ev_trigger_opt.item_selected.connect(func(idx: int) -> void:
		var page := _get_selected_page()
		if _is_rebuilding_ui or page == null:
			return
		page.trigger = _ev_trigger_opt.get_item_id(idx)
		_refresh_event_detail()
		_mark_dirty()
	)
	entity_vbox.add_child(_ev_trigger_opt)

	_ev_hit_expand_box = VBoxContainer.new()
	_ev_hit_expand_box.add_theme_constant_override("separation", 4)
	entity_vbox.add_child(_ev_hit_expand_box)

	var exp_lbl := Label.new()
	exp_lbl.text = "接触判定拡張範囲（マス数: 上/下/左/右）:"
	exp_lbl.add_theme_font_size_override("font_size", 12)
	_ev_hit_expand_box.add_child(exp_lbl)

	var exp_grid := GridContainer.new()
	exp_grid.columns = 4
	exp_grid.add_theme_constant_override("h_separation", 4)
	exp_grid.add_theme_constant_override("v_separation", 4)
	_ev_hit_expand_box.add_child(exp_grid)

	var add_exp_spin := func(lbl_t: String, prop: String) -> SpinBox:
		var l := Label.new()
		l.text = lbl_t
		exp_grid.add_child(l)
		var sp := SpinBox.new()
		sp.min_value = 0
		sp.max_value = 5
		sp.step = 1
		sp.custom_minimum_size = Vector2(58, 0)
		sp.value_changed.connect(func(v: float) -> void:
			var page := _get_selected_page()
			if _is_rebuilding_ui or page == null:
				return
			page.set(prop, maxi(0, int(v)))
			_rebuild_map_characters_preview()
			_mark_dirty()
		)
		exp_grid.add_child(sp)
		return sp

	_ev_hit_up_spin = add_exp_spin.call("上:", "hit_expand_up")
	_ev_hit_down_spin = add_exp_spin.call("下:", "hit_expand_down")
	_ev_hit_left_spin = add_exp_spin.call("左:", "hit_expand_left")
	_ev_hit_right_spin = add_exp_spin.call("右:", "hit_expand_right")

	_ev_edit_commands_btn = Button.new()
	_ev_edit_commands_btn.text = "イベントコマンドを編集... (0件)"
	_ev_edit_commands_btn.custom_minimum_size = Vector2(0, 38)
	_ev_edit_commands_btn.pressed.connect(func() -> void:
		var ev := _get_selected_event()
		var page := _get_selected_page()
		if ev != null and page != null and _event_cmd_editor != null:
			_event_cmd_editor.open_for_command_list(
				"%s (%s) — Page %d" % [ev.event_name, ev.event_id, _selected_page_idx + 1],
				page.commands,
				false,
				{
					"current_map_id": _current_map_id,
					"current_map_data": _map_data,
					"current_tileset_data": _tileset_data,
					"tileset_db": _tileset_db,
				}
			)
	)
	entity_vbox.add_child(_ev_edit_commands_btn)

	# 「イベントのメモ」を設定項目の末尾（「イベントコマンドを編集」の下）へ移動
	var ev_msg_lbl := entity_vbox.get_node_or_null("EvMsgLbl") as Label
	if ev_msg_lbl != null:
		ev_msg_lbl.text = "イベントのメモ:"
		ev_msg_lbl.tooltip_text = "開発者用のメモ欄です（ゲーム実行時には表示されません）。"
		entity_vbox.move_child(ev_msg_lbl, entity_vbox.get_child_count() - 1)
	if ev_msg_edit != null:
		ev_msg_edit.placeholder_text = "開発用メモ（ゲーム実行時には表示されません）"
		ev_msg_edit.tooltip_text = "開発者用のメモ欄です（ゲーム実行時には表示されません）。"
		entity_vbox.move_child(ev_msg_edit, entity_vbox.get_child_count() - 1)

	_update_player_chip_preview()
	_update_event_graphic_preview()


func _update_player_chip_preview() -> void:
	if _player_chip_preview_tex == null or _player_chip_preview_empty == null:
		return
	var chip_path := _map_data.player_charachip_path.strip_edges() if _map_data != null else ""
	if chip_path.is_empty():
		_player_chip_preview_tex.texture = null
		_player_chip_preview_tex.visible = false
		_player_chip_preview_empty.text = "未設定"
		_player_chip_preview_empty.visible = true
		if _player_chip_preview_name != null:
			_player_chip_preview_name.text = "プレイヤー画像: 未設定"
		return
	var frame_tex := CharachipPickerDialog.create_charachip_frame_texture(chip_path, MapEventData.Direction.DOWN, 1)
	if frame_tex != null:
		_player_chip_preview_tex.texture = frame_tex
		_player_chip_preview_tex.visible = true
		_player_chip_preview_empty.visible = false
	else:
		_player_chip_preview_tex.texture = null
		_player_chip_preview_tex.visible = false
		_player_chip_preview_empty.text = "読込不可"
		_player_chip_preview_empty.visible = true
	if _player_chip_preview_name != null:
		_player_chip_preview_name.text = MapViewNode.format_asset_display_name(chip_path)


func _update_event_graphic_preview() -> void:
	if _ev_graphic_preview_tex == null or _ev_graphic_preview_empty == null:
		return
	var page := _get_selected_page()
	if page == null:
		_ev_graphic_preview_tex.texture = null
		_ev_graphic_preview_tex.visible = false
		_ev_graphic_preview_empty.text = "-"
		_ev_graphic_preview_empty.visible = true
		if _ev_graphic_preview_name != null:
			_ev_graphic_preview_name.text = "イベント未選択"
		return

	match page.graphic_type:
		MapEventPageData.GraphicType.TILE:
			var tile_tex := CharachipPickerDialog.create_tile_preview_texture(
				_tileset_data,
				map_view.tileset_texture if map_view != null else null,
				page.tile_id
			)
			if tile_tex != null:
				_ev_graphic_preview_tex.texture = tile_tex
				_ev_graphic_preview_tex.visible = true
				_ev_graphic_preview_empty.visible = false
			else:
				_ev_graphic_preview_tex.texture = null
				_ev_graphic_preview_tex.visible = false
				_ev_graphic_preview_empty.text = "タイル無"
				_ev_graphic_preview_empty.visible = true
			if _ev_graphic_preview_name != null:
				_ev_graphic_preview_name.text = "通常タイル ID: %d" % maxi(0, page.tile_id)
		MapEventPageData.GraphicType.NONE:
			_ev_graphic_preview_tex.texture = null
			_ev_graphic_preview_tex.visible = false
			_ev_graphic_preview_empty.text = "表示なし"
			_ev_graphic_preview_empty.visible = true
			if _ev_graphic_preview_name != null:
				_ev_graphic_preview_name.text = "(表示なし)"
		_:
			var chip_path := page.charachip_path.strip_edges()
			if chip_path.is_empty():
				_ev_graphic_preview_tex.texture = null
				_ev_graphic_preview_tex.visible = false
				_ev_graphic_preview_empty.text = "表示なし"
				_ev_graphic_preview_empty.visible = true
				if _ev_graphic_preview_name != null:
					_ev_graphic_preview_name.text = "(表示なし)"
			else:
				var frame_tex := CharachipPickerDialog.create_charachip_frame_texture(chip_path, page.direction, 1)
				if frame_tex != null:
					_ev_graphic_preview_tex.texture = frame_tex
					_ev_graphic_preview_tex.visible = true
					_ev_graphic_preview_empty.visible = false
				else:
					_ev_graphic_preview_tex.texture = null
					_ev_graphic_preview_tex.visible = false
					_ev_graphic_preview_empty.text = "読込不可"
					_ev_graphic_preview_empty.visible = true
				if _ev_graphic_preview_name != null:
					_ev_graphic_preview_name.text = MapViewNode.format_asset_display_name(chip_path)


func _open_player_charachip_picker() -> void:
	if _map_data == null or _charachip_picker_dialog == null:
		return
	var on_picked := func(picked_path: String) -> void:
		if _map_data == null or picked_path.is_empty():
			return
		_map_data.player_charachip_path = picked_path
		if not _charachip_paths.has(picked_path):
			_rebuild_charachip_options()
		else:
			var was_rebuilding := _is_rebuilding_ui
			_is_rebuilding_ui = true
			for i in range(_charachip_paths.size()):
				if _charachip_paths[i] == picked_path:
					player_chip_opt.select(i)
					break
			_is_rebuilding_ui = was_rebuilding
		map_view.rebuild_characters()
		_update_player_chip_preview()
		_mark_dirty()
	_charachip_picker_dialog.open_picker(
		_charachip_paths,
		_map_data.player_charachip_path,
		false,
		MapEventData.Direction.DOWN,
		"プレイヤー キャラチップ選択",
		on_picked
	)


func _open_event_charachip_picker() -> void:
	var ev := _get_selected_event()
	var page := _get_selected_page()
	if ev == null or page == null or _charachip_picker_dialog == null:
		return
	if page.graphic_type == MapEventPageData.GraphicType.TILE:
		return
	var cur_path := page.charachip_path if page.graphic_type == MapEventPageData.GraphicType.CHARACHIP else ""
	var on_picked := func(picked_path: String) -> void:
		var sel_ev := _get_selected_event()
		var sel_page := _get_selected_page()
		if sel_ev == null or sel_page == null:
			return
		sel_page.charachip_path = picked_path
		if picked_path.is_empty():
			sel_page.graphic_type = MapEventPageData.GraphicType.NONE
		else:
			sel_page.graphic_type = MapEventPageData.GraphicType.CHARACHIP
		sel_ev.sync_legacy_fields_from_first_page()
		if not picked_path.is_empty() and not _charachip_paths.has(picked_path):
			_rebuild_charachip_options()
		_rebuild_map_characters_preview()
		_refresh_event_detail()
		_mark_dirty()
	_charachip_picker_dialog.open_picker(
		_charachip_paths,
		cur_path,
		true,
		page.direction,
		"イベント画像 キャラチップ選択",
		on_picked
	)


func _setup_event_condition_dialog() -> void:
	_ev_cond_dialog = AcceptDialog.new()
	_ev_cond_dialog.title = "イベントページ出現条件（すべて満たした場合に出現）"
	_ev_cond_dialog.ok_button_text = "閉じる"
	_ev_cond_dialog.min_size = Vector2(760, 500)
	_ev_cond_dialog.confirmed.connect(_refresh_event_detail)
	_ev_cond_dialog.canceled.connect(_refresh_event_detail)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	_ev_cond_dialog.add_child(vb)

	var add_row := HBoxContainer.new()
	add_row.add_theme_constant_override("separation", 6)
	vb.add_child(add_row)

	_ev_cond_add_opt = OptionButton.new()
	_ev_cond_add_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in range(MapEventPageData.CONDITION_TYPES.size()):
		var ct := MapEventPageData.CONDITION_TYPES[i]
		_ev_cond_add_opt.add_item(str(ct["label"]), i)
		_ev_cond_add_opt.set_item_metadata(i, str(ct["id"]))
	add_row.add_child(_ev_cond_add_opt)

	var add_btn := Button.new()
	add_btn.text = "+ 条件を追加"
	add_btn.pressed.connect(func() -> void:
		var page := _get_selected_page()
		if page == null:
			return
		var ctype := str(_ev_cond_add_opt.get_item_metadata(_ev_cond_add_opt.selected))
		page.conditions.append(MapEventPageData.create_default_condition(ctype))
		_mark_dirty()
		_rebuild_event_condition_list()
		_refresh_event_detail()
	)
	add_row.add_child(add_btn)

	var scroll := ScrollContainer.new()
	scroll.clip_contents = true
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	vb.add_child(scroll)

	_ev_cond_list_box = VBoxContainer.new()
	_ev_cond_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ev_cond_list_box.add_theme_constant_override("separation", 6)
	scroll.add_child(_ev_cond_list_box)

	add_child(_ev_cond_dialog)


func _open_event_condition_dialog() -> void:
	var page := _get_selected_page()
	if page == null or _ev_cond_dialog == null:
		return
	_cond_db_cache = {
		"battler_db": DatabaseStorage.load_database(DatabaseStorage.BATTLER_DB_FILE) as BattlerDatabase,
		"skill_db": DatabaseStorage.load_database(DatabaseStorage.SKILL_DB_FILE) as SkillDatabase,
		"equipment_db": DatabaseStorage.load_database(DatabaseStorage.EQUIPMENT_DB_FILE) as EquipmentDatabase,
		"flag_name_db": DatabaseStorage.load_database(DatabaseStorage.FLAG_NAME_DB_FILE) as FlagNameDatabase,
		"int_var_name_db": DatabaseStorage.load_database(DatabaseStorage.INT_VAR_NAME_DB_FILE) as IntVarNameDatabase,
		"float_var_name_db": DatabaseStorage.load_database(DatabaseStorage.FLOAT_VAR_NAME_DB_FILE) as FloatVarNameDatabase,
		"string_var_name_db": DatabaseStorage.load_database(DatabaseStorage.STRING_VAR_NAME_DB_FILE) as StringVarNameDatabase,
	}
	_rebuild_event_condition_list()
	_ev_cond_dialog.popup_centered()


func _add_named_db_key_selector(parent: Control, db_obj: Object, current_key: String, on_selected: Callable) -> void:
	var opt := OptionButton.new()
	opt.custom_minimum_size = Vector2(180, 0)
	opt.clip_text = true
	var sel := 0
	var found := false
	if db_obj != null and db_obj.get("entries") is Array:
		var entries: Array = db_obj.get("entries")
		for i in range(entries.size()):
			var e = entries[i]
			if e == null:
				continue
			var eid := str(e.get("key_id"))
			var ename := str(e.get("display_name"))
			opt.add_item("%s: %s" % [eid, ename], i)
			opt.set_item_metadata(i, eid)
			if eid == current_key:
				sel = opt.item_count - 1
				found = true
	if not found:
		var k := current_key if not current_key.is_empty() else "1"
		opt.add_item(k, opt.item_count)
		opt.set_item_metadata(opt.item_count - 1, k)
		sel = opt.item_count - 1
	opt.select(sel)
	opt.item_selected.connect(func(idx: int) -> void:
		on_selected.call(str(opt.get_item_metadata(idx)))
	)
	parent.add_child(opt)


func _rebuild_event_condition_list() -> void:
	if _ev_cond_list_box == null:
		return
	for ch in _ev_cond_list_box.get_children():
		ch.queue_free()
	var page := _get_selected_page()
	if page == null:
		return
	if page.conditions.is_empty():
		var lbl := Label.new()
		lbl.text = "（条件なし — 常にこのページが出現対象になります）"
		lbl.modulate = Color(0.72, 0.78, 0.86)
		_ev_cond_list_box.add_child(lbl)
		return

	for i in range(page.conditions.size()):
		var c = page.conditions[i]
		if typeof(c) != TYPE_DICTIONARY:
			continue
		var row_i := i
		var panel := PanelContainer.new()
		_ev_cond_list_box.add_child(panel)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 6)
		panel.add_child(hb)

		var ctype := str(c.get("type", "flag"))
		var tag := Label.new()
		tag.text = "#%d" % (i + 1)
		hb.add_child(tag)

		match ctype:
			"flag":
				_add_named_db_key_selector(hb, _cond_db_cache.get("flag_name_db", null), str(c.get("flag_key", "1")), func(k: String) -> void:
					c["flag_key"] = k
					_mark_dirty()
				)
				var bopt := OptionButton.new()
				bopt.add_item("ON", 1)
				bopt.add_item("OFF", 0)
				bopt.select(0 if bool(c.get("expected_bool", true)) else 1)
				bopt.item_selected.connect(func(idx: int) -> void:
					c["expected_bool"] = (bopt.get_item_id(idx) == 1)
					_mark_dirty()
				)
				hb.add_child(bopt)
			"self_flag":
				var sopt := OptionButton.new()
				for sl in range(1, 6):
					sopt.add_item("セルフフラグ %d" % sl, sl)
				sopt.select(clampi(int(c.get("self_slot", 1)) - 1, 0, 4))
				sopt.item_selected.connect(func(idx: int) -> void:
					c["self_slot"] = sopt.get_item_id(idx)
					_mark_dirty()
				)
				hb.add_child(sopt)
				var bopt := OptionButton.new()
				bopt.add_item("ON", 1)
				bopt.add_item("OFF", 0)
				bopt.select(0 if bool(c.get("expected_bool", true)) else 1)
				bopt.item_selected.connect(func(idx: int) -> void:
					c["expected_bool"] = (bopt.get_item_id(idx) == 1)
					_mark_dirty()
				)
				hb.add_child(bopt)
			"int_var", "self_int_var":
				if ctype == "int_var":
					_add_named_db_key_selector(hb, _cond_db_cache.get("int_var_name_db", null), str(c.get("var_key", "1")), func(k: String) -> void:
						c["var_key"] = k
						_mark_dirty()
					)
				else:
					var sopt := OptionButton.new()
					for sl in range(1, 6):
						sopt.add_item("セルフ通常変数 %d" % sl, sl)
					sopt.select(clampi(int(c.get("self_slot", 1)) - 1, 0, 4))
					sopt.item_selected.connect(func(idx: int) -> void:
						c["self_slot"] = sopt.get_item_id(idx)
						_mark_dirty()
					)
					hb.add_child(sopt)
				var op_opt := OptionButton.new()
				var cur_op := str(c.get("op", ">="))
				var op_sel := 0
				for oi in range(MapEventCommand.COMPARE_OPS.size()):
					var oe := MapEventCommand.COMPARE_OPS[oi]
					op_opt.add_item(str(oe["id"]), oi)
					if str(oe["id"]) == cur_op:
						op_sel = oi
				op_opt.select(op_sel)
				op_opt.item_selected.connect(func(idx: int) -> void:
					c["op"] = str(MapEventCommand.COMPARE_OPS[idx]["id"])
					_mark_dirty()
				)
				hb.add_child(op_opt)
				var sp := SpinBox.new()
				sp.min_value = -99999999
				sp.max_value = 99999999
				sp.step = 1
				sp.value = int(c.get("int_value", 0))
				sp.value_changed.connect(func(v: float) -> void:
					c["int_value"] = int(v)
					_mark_dirty()
				)
				hb.add_child(sp)
			"float_var":
				_add_named_db_key_selector(hb, _cond_db_cache.get("float_var_name_db", null), str(c.get("var_key", "1")), func(k: String) -> void:
					c["var_key"] = k
					_mark_dirty()
				)
				var op_opt := OptionButton.new()
				var cur_op := str(c.get("op", ">="))
				var op_sel := 0
				for oi in range(MapEventCommand.COMPARE_OPS.size()):
					var oe := MapEventCommand.COMPARE_OPS[oi]
					op_opt.add_item(str(oe["id"]), oi)
					if str(oe["id"]) == cur_op:
						op_sel = oi
				op_opt.select(op_sel)
				op_opt.item_selected.connect(func(idx: int) -> void:
					c["op"] = str(MapEventCommand.COMPARE_OPS[idx]["id"])
					_mark_dirty()
				)
				hb.add_child(op_opt)
				var sp := SpinBox.new()
				sp.min_value = -99999999.0
				sp.max_value = 99999999.0
				sp.step = 0.1
				sp.value = float(c.get("float_value", 0.0))
				sp.value_changed.connect(func(v: float) -> void:
					c["float_value"] = v
					_mark_dirty()
				)
				hb.add_child(sp)
			"string_var":
				_add_named_db_key_selector(hb, _cond_db_cache.get("string_var_name_db", null), str(c.get("var_key", "1")), func(k: String) -> void:
					c["var_key"] = k
					_mark_dirty()
				)
				var op_opt := OptionButton.new()
				var cur_op := str(c.get("op", "=="))
				var op_sel := 0
				for oi in range(MapEventCommand.STRING_COMPARE_OPS.size()):
					var oe := MapEventCommand.STRING_COMPARE_OPS[oi]
					op_opt.add_item(str(oe["id"]), oi)
					if str(oe["id"]) == cur_op:
						op_sel = oi
				op_opt.select(op_sel)
				op_opt.item_selected.connect(func(idx: int) -> void:
					c["op"] = str(MapEventCommand.STRING_COMPARE_OPS[idx]["id"])
					_mark_dirty()
				)
				hb.add_child(op_opt)
				var le := LineEdit.new()
				le.text = str(c.get("string_value", ""))
				le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				le.text_changed.connect(func(v: String) -> void:
					c["string_value"] = v
					_mark_dirty()
				)
				hb.add_child(le)
			"item":
				var kind_opt := OptionButton.new()
				kind_opt.add_item("アイテム", 0)
				kind_opt.add_item("装備", 1)
				var is_eq := (str(c.get("item_kind", "item")) == "equipment")
				kind_opt.select(1 if is_eq else 0)
				kind_opt.item_selected.connect(func(idx: int) -> void:
					c["item_kind"] = "equipment" if idx == 1 else "item"
					c["item_id"] = ""
					_mark_dirty()
					call_deferred("_rebuild_event_condition_list")
				)
				hb.add_child(kind_opt)

				var id_opt := OptionButton.new()
				id_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				id_opt.clip_text = true
				var cur_iid := str(c.get("item_id", ""))
				var isel := 0
				if is_eq:
					var edb: EquipmentDatabase = _cond_db_cache.get("equipment_db", null) as EquipmentDatabase
					if edb != null:
						for eq: EquipmentData in edb.equipments:
							if eq != null:
								id_opt.add_item("%s [%s]" % [eq.display_name, eq.equipment_id], id_opt.item_count)
								id_opt.set_item_metadata(id_opt.item_count - 1, eq.equipment_id)
								if eq.equipment_id == cur_iid:
									isel = id_opt.item_count - 1
				else:
					var skdb: SkillDatabase = _cond_db_cache.get("skill_db", null) as SkillDatabase
					if skdb != null:
						for sk: SkillData in skdb.skills:
							if sk != null and sk.action_type == BattleAction.ACTION_TYPE_ITEM:
								id_opt.add_item("%s [%s]" % [sk.display_name, sk.skill_id], id_opt.item_count)
								id_opt.set_item_metadata(id_opt.item_count - 1, sk.skill_id)
								if sk.skill_id == cur_iid:
									isel = id_opt.item_count - 1
				if id_opt.item_count > 0:
					id_opt.select(isel)
					if cur_iid.is_empty():
						c["item_id"] = str(id_opt.get_item_metadata(isel))
				id_opt.item_selected.connect(func(idx: int) -> void:
					c["item_id"] = str(id_opt.get_item_metadata(idx))
					_mark_dirty()
				)
				hb.add_child(id_opt)

				var hopt := OptionButton.new()
				hopt.add_item("所持", 1)
				hopt.add_item("非所持", 0)
				hopt.select(0 if bool(c.get("must_have", true)) else 1)
				hopt.item_selected.connect(func(idx: int) -> void:
					c["must_have"] = (hopt.get_item_id(idx) == 1)
					_mark_dirty()
				)
				hb.add_child(hopt)
			"party":
				var aopt := OptionButton.new()
				aopt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				aopt.clip_text = true
				var bdb: BattlerDatabase = _cond_db_cache.get("battler_db", null) as BattlerDatabase
				var cur_aid := str(c.get("actor_id", ""))
				var asel := 0
				if bdb != null:
					for b: BattlerData in bdb.battlers:
						if b != null and b.is_ally:
							aopt.add_item("%s [%s]" % [b.display_name, b.battler_id], aopt.item_count)
							aopt.set_item_metadata(aopt.item_count - 1, b.battler_id)
							if b.battler_id == cur_aid:
								asel = aopt.item_count - 1
				if aopt.item_count > 0:
					aopt.select(asel)
					if cur_aid.is_empty():
						c["actor_id"] = str(aopt.get_item_metadata(asel))
				aopt.item_selected.connect(func(idx: int) -> void:
					c["actor_id"] = str(aopt.get_item_metadata(idx))
					_mark_dirty()
				)
				hb.add_child(aopt)

				var popt := OptionButton.new()
				popt.add_item("加入済み", 1)
				popt.add_item("未加入", 0)
				popt.select(0 if bool(c.get("must_be_in_party", true)) else 1)
				popt.item_selected.connect(func(idx: int) -> void:
					c["must_be_in_party"] = (popt.get_item_id(idx) == 1)
					_mark_dirty()
				)
				hb.add_child(popt)

		var del_btn := Button.new()
		del_btn.text = "削除"
		del_btn.pressed.connect(func() -> void:
			page.conditions.remove_at(row_i)
			_mark_dirty()
			_rebuild_event_condition_list()
			_refresh_event_detail()
		)
		hb.add_child(del_btn)


func _setup_move_speed_and_frequency_ui() -> void:
	if ev_move_opt == null or _ev_move_speed_opt != null:
		return
	var parent_box := ev_move_opt.get_parent()
	if parent_box == null:
		return
	var insert_idx := ev_move_opt.get_index() + 1

	var spd_lbl := Label.new()
	spd_lbl.text = "移動速度 (1:最遅 〜 3:通常 〜 5:最速)"
	parent_box.add_child(spd_lbl)
	parent_box.move_child(spd_lbl, insert_idx)
	insert_idx += 1

	_ev_move_speed_opt = OptionButton.new()
	for opt: Dictionary in MapEventPageData.MOVE_SPEED_OPTIONS:
		_ev_move_speed_opt.add_item(str(opt["label"]), int(opt["id"]))
	_ev_move_speed_opt.select(2)
	_ev_move_speed_opt.item_selected.connect(func(idx: int) -> void:
		var ev := _get_selected_event()
		var page := _get_selected_page()
		if _is_rebuilding_ui or ev == null or page == null:
			return
		page.move_speed = clampi(_ev_move_speed_opt.get_item_id(idx), 1, 5)
		_rebuild_map_characters_preview()
		_mark_dirty()
	)
	parent_box.add_child(_ev_move_speed_opt)
	parent_box.move_child(_ev_move_speed_opt, insert_idx)
	insert_idx += 1

	var freq_lbl := Label.new()
	freq_lbl.text = "移動頻度 (1:最長 〜 3:通常 〜 5:毎回)"
	parent_box.add_child(freq_lbl)
	parent_box.move_child(freq_lbl, insert_idx)
	insert_idx += 1

	_ev_move_freq_opt = OptionButton.new()
	for opt: Dictionary in MapEventPageData.MOVE_FREQUENCY_OPTIONS:
		_ev_move_freq_opt.add_item(str(opt["label"]), int(opt["id"]))
	_ev_move_freq_opt.select(2)
	_ev_move_freq_opt.item_selected.connect(func(idx: int) -> void:
		var ev := _get_selected_event()
		var page := _get_selected_page()
		if _is_rebuilding_ui or ev == null or page == null:
			return
		page.move_frequency = clampi(_ev_move_freq_opt.get_item_id(idx), 1, 5)
		_mark_dirty()
	)
	parent_box.add_child(_ev_move_freq_opt)
	parent_box.move_child(_ev_move_freq_opt, insert_idx)
