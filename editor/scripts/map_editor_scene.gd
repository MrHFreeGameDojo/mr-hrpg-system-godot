extends Control

## 簡易マップ＆タイル通行判定 (○/✕/☆) エディター。
## レイヤー1/2/3の描画、タイル通行判定設定、プレイヤー初期位置・イベント配置を統合編集できる。

const TITLE_SCENE_PATH := "res://editor/scenes/title_scene.tscn"
const MAP_TEST_SCENE_PATH := "res://core/scenes/map/map_prototype_scene.tscn"

enum EditMode {
	LAYER1 = 1,
	LAYER2 = 2,
	LAYER3 = 3,
	PASSABILITY = 4,
	ENTITIES = 5,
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
var _map_entries: Array[Dictionary] = []
var _current_map_id: String = ""
var _edit_mode: int = EditMode.LAYER1
var _draw_tool: int = DrawTool.PENCIL
var _selected_tile_id: int = 3
var _is_eraser: bool = false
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
# マップ BGM 設定 UI
var _bgm_db: AudioDatabase = null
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
var _is_painting: bool = false
var _is_rect_dragging: bool = false
var _rect_start_pos: Vector2i = Vector2i.ZERO
var _rect_end_pos: Vector2i = Vector2i.ZERO
var _paint_erase: bool = false
var _is_panning: bool = false
var _last_pan_mouse: Vector2 = Vector2.ZERO


func _ready() -> void:
	preload("res://core/scripts/common/touch_ui_helper.gd").apply_scrollbar_theme(self)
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
	_setup_tileset_controls()
	_setup_entity_controls()
	_setup_canvas_toolbar()
	_setup_auxiliary_dialogs()
	_setup_unsaved_confirm_dialog()
	map_view.show_editor_special_tiles = true
	viewport_container.gui_input.connect(_on_viewport_gui_input)

	_load_data()
	_set_edit_mode(EditMode.LAYER1)
	_center_camera()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.ctrl_pressed and event.keycode == KEY_S:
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
	_tileset_db_dialog.min_size = Vector2(960, 620)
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

	_setup_encounter_dialog()
	_setup_map_bgm_dialog()
	_setup_map_battle_bg_dialog()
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
		_refresh_event_list(false)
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
		_encounter_btn = Button.new()
		_encounter_btn.text = "エンカウント: なし"
		_encounter_btn.tooltip_text = "このマップのエンカウント歩数と出現敵グループ（優先度重み）を設定します。"
		_encounter_btn.pressed.connect(_open_encounter_dialog)
		toolbar.add_child(_encounter_btn)
		_map_bgm_btn = Button.new()
		_map_bgm_btn.text = "BGM: 未設定"
		_map_bgm_btn.tooltip_text = "このマップに入った時に再生するBGMを設定します。"
		_map_bgm_btn.pressed.connect(_open_map_bgm_dialog)
		toolbar.add_child(_map_bgm_btn)

		_map_battle_bg_btn = Button.new()
		_map_battle_bg_btn.text = "戦闘背景: 未設定"
		_map_battle_bg_btn.tooltip_text = "マップ全体の戦闘背景および背景タグ(1〜99)ごとの戦闘背景を設定します。"
		_map_battle_bg_btn.pressed.connect(_open_map_battle_bg_dialog)
		toolbar.add_child(_map_battle_bg_btn)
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
		_tileset_db_dialog.popup_centered_ratio(0.88)
	)
	resize_btn.pressed.connect(func() -> void:
		if _map_data == null:
			return
		_map_data.resize_map(int(width_spin.value), int(height_spin.value))
		map_view.load_map(_map_data, _tileset_data, true)
		editor_overlay.queue_redraw()
		_mark_dirty()
	)
	zoom_btn.pressed.connect(func() -> void:
		_zoom_150 = not _zoom_150
		_apply_zoom()
	)
	pass_overlay_check.toggled.connect(func(pressed: bool) -> void:
		editor_overlay.show_passability_overlay = pressed
		editor_overlay.queue_redraw()
	)


func _load_data(target_map_id: String = "") -> void:
	_tileset_db = DatabaseStorage.load_tileset_database().duplicate_database()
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
	_rebuild_map_tileset_selector()
	_rebuild_tileset_options()
	_rebuild_charachip_options()

	tileset_palette.setup(_tileset_data)
	map_view.load_map(_map_data, _tileset_data, true)
	editor_overlay.map_data = _map_data
	editor_overlay.tileset_data = _tileset_data
	editor_overlay.selected_page_index = _selected_page_idx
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


func _set_edit_mode(mode: int) -> void:
	_edit_mode = mode
	mode_layer1_btn.button_pressed = (mode == EditMode.LAYER1)
	mode_layer2_btn.button_pressed = (mode == EditMode.LAYER2)
	mode_layer3_btn.button_pressed = (mode == EditMode.LAYER3)
	mode_pass_btn.button_pressed = (mode == EditMode.PASSABILITY)
	mode_entity_btn.button_pressed = (mode == EditMode.ENTITIES)

	var is_tile_mode := (mode != EditMode.ENTITIES)
	tile_tools_box.visible = is_tile_mode
	entity_tools_box.visible = not is_tile_mode

	var is_pass_mode := (mode == EditMode.PASSABILITY)
	tileset_palette.passability_edit_mode = is_pass_mode
	tileset_palette.queue_redraw()
	draw_tool_row.visible = not is_pass_mode
	pass_quick_row.visible = is_pass_mode
	counter_quick_row.visible = is_pass_mode
	eraser_btn.visible = not is_pass_mode
	dim_other_check.visible = not is_pass_mode

	_cancel_active_draw_stroke()
	_apply_layer_dimming()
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

	if _edit_mode == EditMode.PASSABILITY:
		var label_str := MapTilesetData.get_passability_label(_tileset_data.get_passability(_selected_tile_id)) if _tileset_data != null else ""
		if not MapTilesetData.can_edit_passability(_selected_tile_id):
			pass_hint_label.text = "%s\n（全タイルセット共通固定: %s）" % [tile_title, label_str]
		else:
			var click_desc := "左クリックで◆切替 / 右クリックでも切替" if tileset_palette.counter_edit_mode else "左クリックで○→✕→☆ / 右クリックで◆切替"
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


func _apply_zoom() -> void:
	canvas_camera.zoom = Vector2(1.5, 1.5) if _zoom_150 else Vector2(1.0, 1.0)
	zoom_btn.text = "ズーム: 150%" if _zoom_150 else "ズーム: 100%"


func _center_camera() -> void:
	if _map_data == null:
		return
	var ts := _tileset_data.tile_size if _tileset_data != null else 32
	canvas_camera.position = Vector2(_map_data.width * ts * 0.5, _map_data.height * ts * 0.5)


func _viewport_pos_to_tile(vp_pos: Vector2) -> Vector2i:
	var vp_size := Vector2(sub_viewport.size)
	var world_pos := (vp_pos - vp_size * 0.5) / canvas_camera.zoom + canvas_camera.position
	var ts := _tileset_data.tile_size if _tileset_data != null else 32
	return Vector2i(floori(world_pos.x / float(ts)), floori(world_pos.y / float(ts)))


func _on_viewport_gui_input(event: InputEvent) -> void:
	if _map_data == null:
		return

	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_MIDDLE or (event.button_index == MOUSE_BUTTON_LEFT and pan_mode_check.button_pressed):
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
			return

		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				var tile_pos := _viewport_pos_to_tile(event.position)
				if _edit_mode == EditMode.ENTITIES:
					_handle_entity_canvas_click(tile_pos)
				elif _edit_mode == EditMode.LAYER1 or _edit_mode == EditMode.LAYER2 or _edit_mode == EditMode.LAYER3:
					_paint_erase = _is_eraser
					if _draw_tool == DrawTool.PENCIL:
						_is_painting = true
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
						_flood_fill_at(tile_pos)
			else:
				_is_painting = false
				if _is_rect_dragging:
					_is_rect_dragging = false
					editor_overlay.rect_preview_active = false
					_paint_rect(_rect_start_pos, _rect_end_pos)

	elif event is InputEventMouseMotion:
		if _is_panning:
			var delta_screen: Vector2 = event.position - _last_pan_mouse
			_last_pan_mouse = event.position
			canvas_camera.position -= delta_screen / canvas_camera.zoom
			return

		var hover_pos := _viewport_pos_to_tile(event.position)
		if editor_overlay.hover_tile != hover_pos:
			editor_overlay.hover_tile = hover_pos
			editor_overlay.queue_redraw()

		if _edit_mode == EditMode.LAYER1 or _edit_mode == EditMode.LAYER2 or _edit_mode == EditMode.LAYER3:
			if _is_painting and _draw_tool == DrawTool.PENCIL:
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

		ev_name_edit.text = ev.event_name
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
		ev_through_check.button_pressed = page.through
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
	var main_hbox := $MarginContainer/RootVBox/MainHBox as HBoxContainer
	if main_hbox == null:
		return

	var map_panel := PanelContainer.new()
	map_panel.name = "MapListPanel"
	map_panel.custom_minimum_size = Vector2(205, 0)
	main_hbox.add_child(map_panel)
	main_hbox.move_child(map_panel, 0)

	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 6)
	pad.add_theme_constant_override("margin_top", 6)
	pad.add_theme_constant_override("margin_right", 6)
	pad.add_theme_constant_override("margin_bottom", 6)
	map_panel.add_child(pad)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	pad.add_child(vb)

	var hdr := Label.new()
	hdr.text = "マップ一覧 (複数マップ)"
	hdr.add_theme_color_override("font_color", Color(0.65, 0.88, 1.0))
	vb.add_child(hdr)

	_map_list = ItemList.new()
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
	nm.player_start_pos = Vector2i(nm.width / 2, nm.height / 2)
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
	_encounter_dialog = AcceptDialog.new()
	_encounter_dialog.title = "マップ エンカウント設定（固定歩数カウント方式）"
	_encounter_dialog.ok_button_text = "閉じる"
	_encounter_dialog.min_size = Vector2(620, 460)
	_encounter_dialog.confirmed.connect(_update_encounter_button_label)
	_encounter_dialog.canceled.connect(_update_encounter_button_label)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_encounter_dialog.add_child(vb)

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
	note.text = "※基準歩数分を歩いたタイミングで確定エンカウントが発生します（エンカウント減少率に応じて必要歩数が増加し、100%以上で発生なし）。\n※出現敵グループは「出現重み（優先度）」に応じた重み付きランダム抽選で選ばれます。"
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
		_map_data.encounter_entries.append({ "troop_id": first_id, "weight": 10 })
		_mark_dirty()
		_rebuild_encounter_list()
		_update_encounter_button_label()
	)
	hdr_row.add_child(add_enc_btn)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)

	_encounter_list_box = VBoxContainer.new()
	_encounter_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_encounter_list_box.add_theme_constant_override("separation", 6)
	scroll.add_child(_encounter_list_box)

	add_child(_encounter_dialog)


func _open_encounter_dialog() -> void:
	if _map_data == null or _encounter_dialog == null:
		return
	_enemy_troop_db = DatabaseStorage.load_database(DatabaseStorage.ENEMY_TROOP_DB_FILE) as EnemyTroopDatabase
	_is_rebuilding_ui = true
	_encounter_steps_spin.value = maxi(0, _map_data.encounter_steps)
	_is_rebuilding_ui = false
	_rebuild_encounter_list()
	_encounter_dialog.popup_centered()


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
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		_encounter_list_box.add_child(row)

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
		var row_i := i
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


func _update_encounter_button_label() -> void:
	if _encounter_btn == null or _map_data == null:
		return
	if _map_data.has_encounters():
		_encounter_btn.text = "エンカウント: %d歩 (%d種)" % [_map_data.encounter_steps, _map_data.encounter_entries.size()]
	elif _map_data.encounter_steps > 0:
		_encounter_btn.text = "エンカウント: %d歩 (敵未登録)" % _map_data.encounter_steps
	else:
		_encounter_btn.text = "エンカウント: なし"


# ============================================================================
# マップ BGM 設定ダイアログ
# ============================================================================

func _setup_map_bgm_dialog() -> void:
	_map_bgm_dialog = AcceptDialog.new()
	_map_bgm_dialog.title = "マップ BGM 設定"
	_map_bgm_dialog.ok_button_text = "閉じる"
	_map_bgm_dialog.min_size = Vector2(480, 220)
	var on_close := func() -> void:
		AudioManager.stop_bgm()
		_update_map_bgm_button_label()
	_map_bgm_dialog.confirmed.connect(on_close)
	_map_bgm_dialog.canceled.connect(on_close)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_map_bgm_dialog.add_child(vb)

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

	var note := Label.new()
	note.text = "※マップ移動時のみ再生されます（同マップ内の移動や再描画では再生し直しません）。"
	note.modulate = Color(0.75, 0.88, 0.98)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(note)

	add_child(_map_bgm_dialog)


func _open_map_bgm_dialog() -> void:
	if _map_data == null or _map_bgm_dialog == null:
		return
	_bgm_db = DatabaseStorage.load_audio_database(DatabaseStorage.AUDIO_CATEGORY_BGM)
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
	_is_rebuilding_ui = false
	_map_bgm_dialog.popup_centered()


func _update_map_bgm_button_label() -> void:
	if _map_bgm_btn == null or _map_data == null:
		return
	var cur_id := _map_data.bgm_id
	if cur_id.is_empty():
		_map_bgm_btn.text = "BGM: 未設定"
		return
	if cur_id == AudioManager.NONE_AUDIO_ID:
		_map_bgm_btn.text = "BGM: なし(停止)"
		return
	var disp := cur_id
	if _bgm_db != null:
		for entry in _bgm_db.entries:
			if entry != null and entry.audio_id == cur_id:
				disp = entry.display_name if not entry.display_name.is_empty() else cur_id
				break
	_map_bgm_btn.text = "BGM: %s" % disp


# ============================================================================
# マップ 戦闘背景設定ダイアログ（マップ全体 + 背景タグ1〜99別）
# ============================================================================

func _setup_map_battle_bg_dialog() -> void:
	_map_battle_bg_dialog = AcceptDialog.new()
	_map_battle_bg_dialog.title = "マップ 戦闘背景の設定"
	_map_battle_bg_dialog.ok_button_text = "閉じる"
	_map_battle_bg_dialog.min_size = Vector2(560, 420)
	_map_battle_bg_dialog.confirmed.connect(_update_map_battle_bg_button_label)
	_map_battle_bg_dialog.canceled.connect(_update_map_battle_bg_button_label)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_map_battle_bg_dialog.add_child(vb)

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

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(0, 180)
	vb.add_child(scroll)

	_map_battle_bg_tag_list_box = VBoxContainer.new()
	_map_battle_bg_tag_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_battle_bg_tag_list_box.add_theme_constant_override("separation", 4)
	scroll.add_child(_map_battle_bg_tag_list_box)

	add_child(_map_battle_bg_dialog)


func _open_map_battle_bg_dialog() -> void:
	if _map_data == null or _map_battle_bg_dialog == null:
		return
	_battle_bg_db = DatabaseStorage.load_battle_background_database()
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
	_is_rebuilding_ui = false
	_refresh_map_battle_bg_tag_list()
	_map_battle_bg_dialog.popup_centered()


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
	if _map_battle_bg_btn == null or _map_data == null:
		return
	if _battle_bg_db == null:
		_battle_bg_db = DatabaseStorage.load_battle_background_database()
	var cur_def := _map_data.default_battle_background_id.strip_edges()
	var tag_cnt := _map_data.background_tag_battlebacks.size()
	var def_disp := "未設定"
	if not cur_def.is_empty():
		def_disp = _battle_bg_db.get_background_display_name(cur_def) if _battle_bg_db != null else cur_def
	if tag_cnt > 0:
		_map_battle_bg_btn.text = "戦闘背景: %s (+タグ%d)" % [def_disp, tag_cnt]
	else:
		_map_battle_bg_btn.text = "戦闘背景: %s" % def_disp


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
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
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
