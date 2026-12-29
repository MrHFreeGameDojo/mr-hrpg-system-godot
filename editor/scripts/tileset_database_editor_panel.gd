extends HSplitContainer
class_name TilesetDatabaseEditorPanel

## マップのタイルセット設定専用データベース (TilesetDatabase) を編集するパネル。
## タイルセットごとのベースマップチップ画像 (0以上)、オートタイル画像 (-8〜-79 個別指定)、
## タイル通行判定 (○/✕/☆) の追加・複製・削除・編集を一元的に行える。

signal modified()

var _db: TilesetDatabase = null
var _selected_idx: int = -1
var _selected_autotile_slot: int = 0
var _is_rebuilding: bool = false
var _ui_built: bool = false

var _tileset_list: ItemList = null
var _del_btn: Button = null
var _status_label: Label = null
var _clipboard_tileset: MapTilesetData = null
var _clipboard_is_cut: bool = false

var _id_edit: LineEdit = null
var _name_edit: LineEdit = null
var _base_img_opt: OptionButton = null
var _base_path_edit: LineEdit = null
var _tile_size_spin: SpinBox = null
var _columns_spin: SpinBox = null
var _base_paths: PackedStringArray = PackedStringArray()

var _auto_slot_opt: OptionButton = null
var _auto_img_opt: OptionButton = null
var _auto_path_edit: LineEdit = null
var _auto_pass_opt: OptionButton = null
var _auto_counter_check: CheckBox = null
var _auto_preview_rect: TextureRect = null
var _auto_paths: PackedStringArray = PackedStringArray()

var _palette: TilesetPaletteControl = null
var _palette_hint_label: Label = null
var _pal_mode_pass_btn: Button = null
var _pal_mode_counter_btn: Button = null
var _pal_selected_counter_check: CheckBox = null
var _pal_terrain_tag_spin: SpinBox = null
var _pal_bg_tag_spin: SpinBox = null
var _ts_bg_tag_num_spin: SpinBox = null
var _ts_bg_tag_opt: OptionButton = null
var _ts_bg_tag_opt_ids: PackedStringArray = PackedStringArray()
var _ts_bg_tag_list_box: VBoxContainer = null

var _base_file_dialog: FileDialog = null
var _auto_file_dialog: FileDialog = null


func _ready() -> void:
	_ensure_ui_built()
	if _db != null:
		_refresh_tileset_list()
		_rebuild_detail()


func set_database(db: TilesetDatabase, select_tileset_id: String = "") -> void:
	_ensure_ui_built()
	_db = db
	if _db != null:
		_db.ensure_valid_entries()
		if not select_tileset_id.is_empty():
			var idx := _db.find_index_by_id(select_tileset_id)
			_selected_idx = idx if idx >= 0 else 0
		elif _selected_idx < 0 or _selected_idx >= _db.tilesets.size():
			_selected_idx = 0
	else:
		_selected_idx = -1
	_refresh_tileset_list()
	_rebuild_detail()


func get_selected_tileset_id() -> String:
	var ts := _get_selected_tileset()
	return ts.tileset_id if ts != null else ""


func _get_selected_tileset() -> MapTilesetData:
	if _db == null or _selected_idx < 0 or _selected_idx >= _db.tilesets.size():
		return null
	return _db.tilesets[_selected_idx]


func _ensure_ui_built() -> void:
	if _ui_built:
		return
	_ui_built = true
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	split_offset = 240

	# ---- 左ペイン: タイルセット一覧 ----
	var left_vbox := VBoxContainer.new()
	left_vbox.custom_minimum_size = Vector2(220, 0)
	left_vbox.add_theme_constant_override("separation", 6)
	add_child(left_vbox)

	var left_title := Label.new()
	left_title.text = "タイルセット一覧"
	left_vbox.add_child(left_title)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 4)
	left_vbox.add_child(btn_row)

	var add_btn := Button.new()
	add_btn.text = "追加"
	add_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_btn.pressed.connect(_on_add_tileset_pressed)
	btn_row.add_child(add_btn)

	var insert_btn := Button.new()
	insert_btn.text = "挿入"
	insert_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	insert_btn.pressed.connect(_on_insert_tileset_pressed)
	btn_row.add_child(insert_btn)

	var dup_btn := Button.new()
	dup_btn.text = "複製"
	dup_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dup_btn.pressed.connect(_on_duplicate_tileset_pressed)
	btn_row.add_child(dup_btn)

	_del_btn = Button.new()
	_del_btn.text = "削除"
	_del_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_del_btn.pressed.connect(_on_delete_tileset_pressed)
	btn_row.add_child(_del_btn)

	var sort_row := HBoxContainer.new()
	sort_row.add_theme_constant_override("separation", 4)
	left_vbox.add_child(sort_row)

	var up_btn := Button.new()
	up_btn.text = "上へ"
	up_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	up_btn.pressed.connect(func() -> void: _move_selected_tileset(-1))
	sort_row.add_child(up_btn)

	var down_btn := Button.new()
	down_btn.text = "下へ"
	down_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	down_btn.pressed.connect(func() -> void: _move_selected_tileset(1))
	sort_row.add_child(down_btn)

	_tileset_list = ItemList.new()
	_tileset_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tileset_list.allow_rmb_select = true
	_tileset_list.icon_mode = ItemList.ICON_MODE_TOP
	_tileset_list.max_text_lines = 4
	_tileset_list.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_tileset_list.fixed_column_width = 216
	_tileset_list.resized.connect(func() -> void:
		var target_w := maxi(140, int(_tileset_list.size.x) - 24)
		if _tileset_list.fixed_column_width != target_w:
			_tileset_list.fixed_column_width = target_w
	)
	_tileset_list.item_selected.connect(func(idx: int) -> void:
		_selected_idx = idx
		_rebuild_detail()
	)
	left_vbox.add_child(_tileset_list)
	_setup_tileset_context_menu()

	# ---- 右ペイン: 選択タイルセットの詳細編集 ----
	var right_scroll := ScrollContainer.new()
	right_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(right_scroll)

	var right_margin := MarginContainer.new()
	right_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_margin.add_theme_constant_override("margin_left", 10)
	right_margin.add_theme_constant_override("margin_right", 10)
	right_margin.add_theme_constant_override("margin_top", 6)
	right_margin.add_theme_constant_override("margin_bottom", 12)
	right_scroll.add_child(right_margin)

	var detail_vbox := VBoxContainer.new()
	detail_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_vbox.add_theme_constant_override("separation", 8)
	right_margin.add_child(detail_vbox)

	_status_label = Label.new()
	_status_label.add_theme_color_override("font_color", Color(0.78, 0.88, 1.0))
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.text = "タイルセット設定を編集します。"
	detail_vbox.add_child(_status_label)

	# 基本情報
	var basic_grid := GridContainer.new()
	basic_grid.columns = 2
	basic_grid.add_theme_constant_override("h_separation", 8)
	basic_grid.add_theme_constant_override("v_separation", 6)
	detail_vbox.add_child(basic_grid)

	var id_lbl := Label.new()
	id_lbl.text = "タイルセットID:"
	basic_grid.add_child(id_lbl)

	_id_edit = LineEdit.new()
	_id_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_id_edit.placeholder_text = "例: default, town, dungeon"
	_id_edit.text_submitted.connect(func(new_id: String) -> void:
		_apply_tileset_id(new_id)
	)
	_id_edit.focus_exited.connect(func() -> void:
		_apply_tileset_id(_id_edit.text)
	)
	basic_grid.add_child(_id_edit)

	var name_lbl := Label.new()
	name_lbl.text = "タイルセット名:"
	basic_grid.add_child(name_lbl)

	_name_edit = LineEdit.new()
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_edit.text_changed.connect(func(new_name: String) -> void:
		var ts := _get_selected_tileset()
		if _is_rebuilding or ts == null:
			return
		ts.tileset_name = new_name
		_refresh_tileset_list()
		modified.emit()
	)
	basic_grid.add_child(_name_edit)

	detail_vbox.add_child(HSeparator.new())

	# ベースマップチップ (0以上) 設定
	var base_title := Label.new()
	base_title.text = "■ ベースマップチップ画像（タイルID 0 以上）"
	base_title.add_theme_color_override("font_color", Color(0.95, 0.9, 0.65))
	detail_vbox.add_child(base_title)

	var base_select_row := HBoxContainer.new()
	base_select_row.add_theme_constant_override("separation", 6)
	detail_vbox.add_child(base_select_row)

	_base_img_opt = OptionButton.new()
	_base_img_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_base_img_opt.clip_text = true
	_base_img_opt.item_selected.connect(func(idx: int) -> void:
		if _is_rebuilding:
			return
		if idx >= 0 and idx < _base_paths.size():
			_apply_base_texture_path(_base_paths[idx])
	)
	base_select_row.add_child(_base_img_opt)

	var base_browse_btn := Button.new()
	base_browse_btn.text = "画像選択..."
	base_browse_btn.pressed.connect(func() -> void:
		if _base_file_dialog != null:
			_base_file_dialog.popup_centered_ratio(0.7)
	)
	base_select_row.add_child(base_browse_btn)

	var base_path_row := HBoxContainer.new()
	base_path_row.add_theme_constant_override("separation", 6)
	detail_vbox.add_child(base_path_row)

	_base_path_edit = LineEdit.new()
	_base_path_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_base_path_edit.placeholder_text = "ベース画像パス (res:// / user://)"
	_base_path_edit.text_submitted.connect(func(t: String) -> void:
		_apply_base_texture_path(t)
	)
	base_path_row.add_child(_base_path_edit)

	var base_apply_btn := Button.new()
	base_apply_btn.text = "適用"
	base_apply_btn.pressed.connect(func() -> void:
		_apply_base_texture_path(_base_path_edit.text)
	)
	base_path_row.add_child(base_apply_btn)

	var spec_row := HBoxContainer.new()
	spec_row.add_theme_constant_override("separation", 8)
	detail_vbox.add_child(spec_row)

	var ts_lbl := Label.new()
	ts_lbl.text = "タイルサイズ(px):"
	spec_row.add_child(ts_lbl)

	_tile_size_spin = SpinBox.new()
	_tile_size_spin.min_value = 8
	_tile_size_spin.max_value = 128
	_tile_size_spin.value = 32
	_tile_size_spin.value_changed.connect(func(v: float) -> void:
		var ts := _get_selected_tileset()
		if _is_rebuilding or ts == null:
			return
		ts.tile_size = maxi(8, int(v))
		_refresh_palette()
		modified.emit()
	)
	spec_row.add_child(_tile_size_spin)

	var col_lbl := Label.new()
	col_lbl.text = "横列数:"
	spec_row.add_child(col_lbl)

	_columns_spin = SpinBox.new()
	_columns_spin.min_value = 1
	_columns_spin.max_value = 64
	_columns_spin.value = 8
	_columns_spin.value_changed.connect(func(v: float) -> void:
		var ts := _get_selected_tileset()
		if _is_rebuilding or ts == null:
			return
		ts.columns = maxi(1, int(v))
		_refresh_palette()
		modified.emit()
	)
	spec_row.add_child(_columns_spin)

	# 共通透明タイル注記
	var common_note := Label.new()
	common_note.add_theme_font_size_override("font_size", 12)
	common_note.add_theme_color_override("font_color", Color(0.75, 0.82, 0.92))
	common_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	common_note.text = "※ 全タイルセット共通仕様: タイルID -1 = 透明(空) / -2 = 透明・通行不可(✕) / -3 = 透明・通行可能(○)"
	detail_vbox.add_child(common_note)

	detail_vbox.add_child(HSeparator.new())

	# オートタイル (-8 〜 -79) 個別設定
	var auto_title := Label.new()
	auto_title.text = "■ オートタイル個別設定（タイルID -8 〜 -79 / 計72枠）"
	auto_title.add_theme_color_override("font_color", Color(0.95, 0.9, 0.65))
	detail_vbox.add_child(auto_title)

	var auto_spec_lbl := Label.new()
	auto_spec_lbl.add_theme_font_size_override("font_size", 12)
	auto_spec_lbl.add_theme_color_override("font_color", Color(0.75, 0.82, 0.92))
	auto_spec_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	auto_spec_lbl.text = "1コマ32×32正方形×縦5コマ（1:中央接続 / 2:縦接続 / 3:横接続 / 4:外向き接続 / 5:周囲塗りつぶし）"
	detail_vbox.add_child(auto_spec_lbl)

	var auto_hbox := HBoxContainer.new()
	auto_hbox.add_theme_constant_override("separation", 12)
	detail_vbox.add_child(auto_hbox)

	var auto_form := VBoxContainer.new()
	auto_form.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	auto_form.add_theme_constant_override("separation", 6)
	auto_hbox.add_child(auto_form)

	var slot_row := HBoxContainer.new()
	slot_row.add_theme_constant_override("separation", 6)
	auto_form.add_child(slot_row)

	var slot_lbl := Label.new()
	slot_lbl.text = "対象オートタイル:"
	slot_row.add_child(slot_lbl)

	_auto_slot_opt = OptionButton.new()
	_auto_slot_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_auto_slot_opt.clip_text = true
	_auto_slot_opt.item_selected.connect(func(idx: int) -> void:
		if _is_rebuilding:
			return
		_selected_autotile_slot = clampi(idx, 0, MapTilesetData.AUTOTILE_COUNT - 1)
		_refresh_autotile_slot_detail()
	)
	slot_row.add_child(_auto_slot_opt)

	var auto_img_row := HBoxContainer.new()
	auto_img_row.add_theme_constant_override("separation", 6)
	auto_form.add_child(auto_img_row)

	_auto_img_opt = OptionButton.new()
	_auto_img_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_auto_img_opt.clip_text = true
	_auto_img_opt.item_selected.connect(func(idx: int) -> void:
		if _is_rebuilding:
			return
		if idx <= 0:
			_apply_autotile_texture_path("")
		elif idx - 1 < _auto_paths.size():
			_apply_autotile_texture_path(_auto_paths[idx - 1])
	)
	auto_img_row.add_child(_auto_img_opt)

	var auto_browse_btn := Button.new()
	auto_browse_btn.text = "画像選択..."
	auto_browse_btn.pressed.connect(func() -> void:
		if _auto_file_dialog != null:
			_auto_file_dialog.popup_centered_ratio(0.7)
	)
	auto_img_row.add_child(auto_browse_btn)

	var auto_clear_btn := Button.new()
	auto_clear_btn.text = "解除"
	auto_clear_btn.pressed.connect(func() -> void:
		_apply_autotile_texture_path("")
	)
	auto_img_row.add_child(auto_clear_btn)

	var auto_path_row := HBoxContainer.new()
	auto_path_row.add_theme_constant_override("separation", 6)
	auto_form.add_child(auto_path_row)

	_auto_path_edit = LineEdit.new()
	_auto_path_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_auto_path_edit.placeholder_text = "オートタイル画像パス (未設定可)"
	_auto_path_edit.text_submitted.connect(func(t: String) -> void:
		_apply_autotile_texture_path(t)
	)
	auto_path_row.add_child(_auto_path_edit)

	var auto_apply_btn := Button.new()
	auto_apply_btn.text = "適用"
	auto_apply_btn.pressed.connect(func() -> void:
		_apply_autotile_texture_path(_auto_path_edit.text)
	)
	auto_path_row.add_child(auto_apply_btn)

	var auto_pass_row := HBoxContainer.new()
	auto_pass_row.add_theme_constant_override("separation", 6)
	auto_form.add_child(auto_pass_row)

	var auto_pass_lbl := Label.new()
	auto_pass_lbl.text = "通行判定:"
	auto_pass_row.add_child(auto_pass_lbl)

	_auto_pass_opt = OptionButton.new()
	_auto_pass_opt.add_item("○ 通行可", MapTilesetData.Passability.ALLOW)
	_auto_pass_opt.add_item("✕ 通行不可", MapTilesetData.Passability.BLOCK)
	_auto_pass_opt.add_item("☆ 上層表示(隠れる)", MapTilesetData.Passability.OVER)
	_auto_pass_opt.add_item("水 (海上船可/徒歩不可)", MapTilesetData.Passability.WATER)
	_auto_pass_opt.add_item("高山 (全通行不可)", MapTilesetData.Passability.MOUNTAIN)
	_auto_pass_opt.add_item("森 (徒歩可/飛行船着陸不可)", MapTilesetData.Passability.FOREST)
	_auto_pass_opt.item_selected.connect(func(idx: int) -> void:
		var ts := _get_selected_tileset()
		if _is_rebuilding or ts == null:
			return
		var aid := MapTilesetData.slot_to_autotile_id(_selected_autotile_slot)
		ts.set_passability(aid, _auto_pass_opt.get_item_id(idx))
		_refresh_autotile_slot_list()
		_refresh_palette()
		modified.emit()
	)
	auto_pass_row.add_child(_auto_pass_opt)

	_auto_counter_check = CheckBox.new()
	_auto_counter_check.text = "カウンター属性 (◆)"
	_auto_counter_check.tooltip_text = "ONにすると、通行不可(✕)のときに1マス挟んだ先のイベントに話しかけられます"
	_auto_counter_check.toggled.connect(func(pressed: bool) -> void:
		var ts := _get_selected_tileset()
		if _is_rebuilding or ts == null:
			return
		var aid := MapTilesetData.slot_to_autotile_id(_selected_autotile_slot)
		ts.set_counter(aid, pressed)
		_refresh_autotile_slot_list()
		_refresh_palette()
		_update_palette_hint(_palette.selected_tile_id if _palette != null else aid)
		modified.emit()
	)
	auto_pass_row.add_child(_auto_counter_check)

	var preview_panel := PanelContainer.new()
	preview_panel.custom_minimum_size = Vector2(84, 168)
	auto_hbox.add_child(preview_panel)

	_auto_preview_rect = TextureRect.new()
	_auto_preview_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_auto_preview_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_auto_preview_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_auto_preview_rect.custom_minimum_size = Vector2(76, 160)
	preview_panel.add_child(_auto_preview_rect)

	detail_vbox.add_child(HSeparator.new())

	# 通行判定・カウンター属性パレット
	var pal_title := Label.new()
	pal_title.text = "■ 通行判定・カウンター属性パレット（左クリックで編集 / 右クリックでカウンター◆切替）"
	pal_title.add_theme_color_override("font_color", Color(0.95, 0.9, 0.65))
	pal_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_vbox.add_child(pal_title)

	var pal_mode_row := HBoxContainer.new()
	pal_mode_row.add_theme_constant_override("separation", 6)
	detail_vbox.add_child(pal_mode_row)

	var pal_mode_lbl := Label.new()
	pal_mode_lbl.text = "左クリック編集:"
	pal_mode_row.add_child(pal_mode_lbl)

	_pal_mode_pass_btn = Button.new()
	_pal_mode_pass_btn.text = "通行 (○/✕/☆/水/山/森)"
	_pal_mode_pass_btn.toggle_mode = true
	_pal_mode_pass_btn.button_pressed = true
	_pal_mode_pass_btn.pressed.connect(func() -> void:
		_set_palette_counter_mode(false)
	)
	pal_mode_row.add_child(_pal_mode_pass_btn)

	_pal_mode_counter_btn = Button.new()
	_pal_mode_counter_btn.text = "カウンター (◆)"
	_pal_mode_counter_btn.toggle_mode = true
	_pal_mode_counter_btn.pressed.connect(func() -> void:
		_set_palette_counter_mode(true)
	)
	pal_mode_row.add_child(_pal_mode_counter_btn)

	_pal_selected_counter_check = CheckBox.new()
	_pal_selected_counter_check.text = "選択タイルをカウンター(◆)にする"
	_pal_selected_counter_check.toggled.connect(func(pressed: bool) -> void:
		var ts := _get_selected_tileset()
		if _is_rebuilding or ts == null or _palette == null:
			return
		var tid := _palette.selected_tile_id
		if not MapTilesetData.can_edit_counter(tid):
			return
		ts.set_counter(tid, pressed)
		if MapTilesetData.is_autotile_id(tid):
			_selected_autotile_slot = MapTilesetData.autotile_id_to_slot(tid)
			_refresh_autotile_slot_list()
			_refresh_autotile_slot_detail()
		_palette.queue_redraw()
		_update_palette_hint(tid)
		modified.emit()
	)
	pal_mode_row.add_child(_pal_selected_counter_check)

	_palette_hint_label = Label.new()
	_palette_hint_label.add_theme_font_size_override("font_size", 12)
	_palette_hint_label.text = "タイルをクリックして通行判定・カウンター属性・地形タグ・背景タグを設定してください。"
	detail_vbox.add_child(_palette_hint_label)

	# 選択タイルの地形タグ・背景タグ設定（ベースタイル・オートタイル共通、0=未設定, 1〜99）
	var tag_row := HBoxContainer.new()
	tag_row.add_theme_constant_override("separation", 10)
	detail_vbox.add_child(tag_row)

	var ttag_lbl := Label.new()
	ttag_lbl.text = "選択タイルの地形タグ (0=未設定, 1〜99):"
	tag_row.add_child(ttag_lbl)

	_pal_terrain_tag_spin = SpinBox.new()
	_pal_terrain_tag_spin.min_value = 0
	_pal_terrain_tag_spin.max_value = 99
	_pal_terrain_tag_spin.step = 1
	_pal_terrain_tag_spin.custom_minimum_size = Vector2(78, 0)
	_pal_terrain_tag_spin.value_changed.connect(func(v: float) -> void:
		var ts := _get_selected_tileset()
		if _is_rebuilding or ts == null or _palette == null:
			return
		var tid := _palette.selected_tile_id
		if not MapTilesetData.can_edit_passability(tid):
			return
		ts.set_terrain_tag(tid, int(v))
		_update_palette_hint(tid)
		modified.emit()
	)
	tag_row.add_child(_pal_terrain_tag_spin)

	var btag_lbl := Label.new()
	btag_lbl.text = "背景タグ (0=未設定, 1〜99):"
	tag_row.add_child(btag_lbl)

	_pal_bg_tag_spin = SpinBox.new()
	_pal_bg_tag_spin.min_value = 0
	_pal_bg_tag_spin.max_value = 99
	_pal_bg_tag_spin.step = 1
	_pal_bg_tag_spin.custom_minimum_size = Vector2(78, 0)
	_pal_bg_tag_spin.value_changed.connect(func(v: float) -> void:
		var ts := _get_selected_tileset()
		if _is_rebuilding or ts == null or _palette == null:
			return
		var tid := _palette.selected_tile_id
		if not MapTilesetData.can_edit_passability(tid):
			return
		ts.set_background_tag(tid, int(v))
		_update_palette_hint(tid)
		modified.emit()
	)
	tag_row.add_child(_pal_bg_tag_spin)

	var pal_scroll := ScrollContainer.new()
	pal_scroll.custom_minimum_size = Vector2(0, 320)
	pal_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pal_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_vbox.add_child(pal_scroll)

	_palette = TilesetPaletteControl.new()
	_palette.passability_edit_mode = true
	_palette.tile_selected.connect(_on_palette_tile_selected)
	_palette.tile_passability_cycled.connect(func(tid: int, _new_p: int) -> void:
		if MapTilesetData.is_autotile_id(tid):
			_selected_autotile_slot = MapTilesetData.autotile_id_to_slot(tid)
			_refresh_autotile_slot_list()
			_refresh_autotile_slot_detail()
		_update_palette_hint(tid)
		modified.emit()
	)
	_palette.tile_counter_toggled.connect(func(tid: int, _enabled: bool) -> void:
		if MapTilesetData.is_autotile_id(tid):
			_selected_autotile_slot = MapTilesetData.autotile_id_to_slot(tid)
			_refresh_autotile_slot_list()
			_refresh_autotile_slot_detail()
		_update_palette_hint(tid)
		modified.emit()
	)
	pal_scroll.add_child(_palette)

	detail_vbox.add_child(HSeparator.new())

	# 背景タグごとの戦闘背景設定（1〜99 -> 戦闘背景DB）
	var bgtag_title := Label.new()
	bgtag_title.text = "■ 背景タグごとの戦闘背景設定（タグ番号 1〜99 に対して戦闘背景DBを指定）"
	bgtag_title.add_theme_color_override("font_color", Color(0.68, 0.88, 1.0))
	detail_vbox.add_child(bgtag_title)

	var bgtag_add_row := HBoxContainer.new()
	bgtag_add_row.add_theme_constant_override("separation", 8)
	detail_vbox.add_child(bgtag_add_row)

	var bgtag_num_lbl := Label.new()
	bgtag_num_lbl.text = "背景タグ番号:"
	bgtag_add_row.add_child(bgtag_num_lbl)

	_ts_bg_tag_num_spin = SpinBox.new()
	_ts_bg_tag_num_spin.min_value = 1
	_ts_bg_tag_num_spin.max_value = 99
	_ts_bg_tag_num_spin.step = 1
	_ts_bg_tag_num_spin.value = 1
	_ts_bg_tag_num_spin.custom_minimum_size = Vector2(76, 0)
	bgtag_add_row.add_child(_ts_bg_tag_num_spin)

	_ts_bg_tag_opt = OptionButton.new()
	_ts_bg_tag_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ts_bg_tag_opt.clip_text = true
	bgtag_add_row.add_child(_ts_bg_tag_opt)

	var bgtag_set_btn := Button.new()
	bgtag_set_btn.text = "設定 / 更新"
	bgtag_set_btn.pressed.connect(func() -> void:
		var ts := _get_selected_tileset()
		if ts == null or _ts_bg_tag_opt == null:
			return
		var sel := _ts_bg_tag_opt.selected
		if sel < 0 or sel >= _ts_bg_tag_opt_ids.size():
			return
		var tag_n := clampi(int(_ts_bg_tag_num_spin.value), 1, 99)
		ts.set_battle_background_for_tag(tag_n, _ts_bg_tag_opt_ids[sel])
		_refresh_tileset_bg_tag_list()
		modified.emit()
	)
	bgtag_add_row.add_child(bgtag_set_btn)

	_ts_bg_tag_list_box = VBoxContainer.new()
	_ts_bg_tag_list_box.add_theme_constant_override("separation", 4)
	detail_vbox.add_child(_ts_bg_tag_list_box)

	# ファイル選択ダイアログ
	_base_file_dialog = FileDialog.new()
	_base_file_dialog.title = "ベースマップチップ画像を選択"
	_base_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_base_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_base_file_dialog.filters = PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp ; 画像ファイル"])
	_base_file_dialog.file_selected.connect(func(path: String) -> void:
		_apply_base_texture_path(_normalize_path(path))
	)
	add_child(_base_file_dialog)

	_auto_file_dialog = FileDialog.new()
	_auto_file_dialog.title = "オートタイル画像を選択 (32x32×縦5コマ)"
	_auto_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_auto_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_auto_file_dialog.filters = PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp ; 画像ファイル"])
	_auto_file_dialog.file_selected.connect(func(path: String) -> void:
		_apply_autotile_texture_path(_normalize_path(path))
	)
	add_child(_auto_file_dialog)


func _refresh_tileset_list() -> void:
	if _tileset_list == null:
		return
	_tileset_list.clear()
	if _db == null:
		return
	for i in range(_db.tilesets.size()):
		var ts := _db.tilesets[i]
		if ts == null:
			continue
		_tileset_list.add_item("%d: %s [%s]" % [i + 1, ts.tileset_name, ts.tileset_id])
	if _selected_idx >= 0 and _selected_idx < _tileset_list.item_count:
		_tileset_list.select(_selected_idx)
	if _del_btn != null:
		_del_btn.disabled = (_db.tilesets.size() <= 1)


func _rebuild_detail() -> void:
	var ts := _get_selected_tileset()
	if ts == null:
		return
	ts.ensure_autotile_arrays()
	_is_rebuilding = true
	_id_edit.text = ts.tileset_id
	_name_edit.text = ts.tileset_name
	_tile_size_spin.value = ts.tile_size
	_columns_spin.value = ts.columns
	_is_rebuilding = false

	_refresh_base_image_options()
	_refresh_autotile_slot_list()
	_refresh_autotile_slot_detail()
	_refresh_palette()


func _refresh_base_image_options() -> void:
	var ts := _get_selected_tileset()
	if ts == null:
		return
	_base_paths = MapViewNode.list_tileset_paths()
	if not ts.texture_path.is_empty() and not _base_paths.has(ts.texture_path):
		_base_paths.push_back(ts.texture_path)

	var prev := _is_rebuilding
	_is_rebuilding = true
	_base_img_opt.clear()
	var sel_idx := -1
	for i in range(_base_paths.size()):
		var p: String = _base_paths[i]
		_base_img_opt.add_item(MapViewNode.format_asset_display_name(p), i)
		_base_img_opt.set_item_tooltip(i, p)
		if p == ts.texture_path:
			sel_idx = i
	if sel_idx >= 0:
		_base_img_opt.select(sel_idx)
	_base_path_edit.text = ts.texture_path
	_is_rebuilding = prev


func _refresh_autotile_slot_list() -> void:
	var ts := _get_selected_tileset()
	if ts == null:
		return
	var prev := _is_rebuilding
	_is_rebuilding = true
	_auto_slot_opt.clear()
	for slot in range(MapTilesetData.AUTOTILE_COUNT):
		var aid := MapTilesetData.slot_to_autotile_id(slot)
		var p := ts.get_autotile_texture_path(aid)
		var sym := MapTilesetData.get_passability_symbol(ts.get_passability(aid))
		var counter_tag := " ◆" if ts.is_counter(aid) else ""
		var name_part := p.get_file().get_basename() if not p.is_empty() else "(未設定)"
		_auto_slot_opt.add_item("ID %d (枠%d) [%s%s] %s" % [aid, slot + 1, sym, counter_tag, name_part], slot)
	_selected_autotile_slot = clampi(_selected_autotile_slot, 0, MapTilesetData.AUTOTILE_COUNT - 1)
	_auto_slot_opt.select(_selected_autotile_slot)
	_is_rebuilding = prev


func _refresh_autotile_slot_detail() -> void:
	var ts := _get_selected_tileset()
	if ts == null:
		return
	var aid := MapTilesetData.slot_to_autotile_id(_selected_autotile_slot)
	var cur_path := ts.get_autotile_texture_path(aid)
	_auto_paths = MapViewNode.list_autotile_paths()
	if not cur_path.is_empty() and not _auto_paths.has(cur_path):
		_auto_paths.push_back(cur_path)

	var prev := _is_rebuilding
	_is_rebuilding = true
	_auto_img_opt.clear()
	_auto_img_opt.add_item("(未設定)", 0)
	var sel_idx := 0
	for i in range(_auto_paths.size()):
		var p: String = _auto_paths[i]
		_auto_img_opt.add_item(MapViewNode.format_asset_display_name(p), i + 1)
		_auto_img_opt.set_item_tooltip(i + 1, p)
		if p == cur_path:
			sel_idx = i + 1
	_auto_img_opt.select(sel_idx)
	_auto_path_edit.text = cur_path
	_auto_pass_opt.select(clampi(ts.get_passability(aid), 0, MapTilesetData.Passability.FOREST))
	if _auto_counter_check != null:
		_auto_counter_check.button_pressed = ts.is_counter(aid)
	_auto_preview_rect.texture = ts.load_autotile_texture(aid)
	_is_rebuilding = prev


func _refresh_palette() -> void:
	var ts := _get_selected_tileset()
	if _palette != null:
		_palette.setup(ts)
		_update_palette_hint(_palette.selected_tile_id)
	_refresh_tileset_bg_tag_list()


func _refresh_tileset_bg_tag_list() -> void:
	if _ts_bg_tag_opt == null or _ts_bg_tag_list_box == null:
		return
	var bg_db := DatabaseStorage.load_battle_background_database()
	_ts_bg_tag_opt.clear()
	_ts_bg_tag_opt_ids.clear()
	_ts_bg_tag_opt.add_item("（未設定 / 解除）")
	_ts_bg_tag_opt_ids.append("")
	if bg_db != null:
		for bg: BattleBackgroundData in bg_db.backgrounds:
			if bg != null and not bg.bg_id.is_empty():
				_ts_bg_tag_opt.add_item("%s (%s)" % [bg.display_name, bg.bg_id])
				_ts_bg_tag_opt_ids.append(bg.bg_id)
	_ts_bg_tag_opt.select(0)

	for ch in _ts_bg_tag_list_box.get_children():
		ch.queue_free()
	var ts := _get_selected_tileset()
	if ts == null:
		return
	var tags: Array[int] = []
	for k in ts.background_tag_battlebacks.keys():
		var ti := int(str(k))
		if ti >= 1 and ti <= 99 and not ts.get_battle_background_for_tag(ti).is_empty():
			if not tags.has(ti):
				tags.append(ti)
	tags.sort()
	if tags.is_empty():
		var empty_l := Label.new()
		empty_l.text = "（背景タグ別の戦闘背景は未設定です）"
		empty_l.modulate = Color(0.75, 0.78, 0.85)
		_ts_bg_tag_list_box.add_child(empty_l)
		return
	for tag_n: int in tags:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_ts_bg_tag_list_box.add_child(row)
		var bg_id := ts.get_battle_background_for_tag(tag_n)
		var bg_lbl := bg_db.get_background_display_name(bg_id) if bg_db != null else bg_id
		var lbl := Label.new()
		lbl.text = "背景タグ %02d → %s (%s)" % [tag_n, bg_lbl, bg_id]
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(lbl)
		var del_b := Button.new()
		del_b.text = "解除"
		var cap_tag := tag_n
		del_b.pressed.connect(func() -> void:
			ts.set_battle_background_for_tag(cap_tag, "")
			_refresh_tileset_bg_tag_list()
			modified.emit()
		)
		row.add_child(del_b)


func _set_palette_counter_mode(counter_mode: bool) -> void:
	if _palette != null:
		_palette.counter_edit_mode = counter_mode
	if _pal_mode_pass_btn != null:
		_pal_mode_pass_btn.set_pressed_no_signal(not counter_mode)
	if _pal_mode_counter_btn != null:
		_pal_mode_counter_btn.set_pressed_no_signal(counter_mode)


func _on_palette_tile_selected(tid: int) -> void:
	var ts := _get_selected_tileset()
	if ts == null:
		return
	if MapTilesetData.is_autotile_id(tid):
		_selected_autotile_slot = MapTilesetData.autotile_id_to_slot(tid)
		_refresh_autotile_slot_list()
		_refresh_autotile_slot_detail()
	_update_palette_hint(tid)


func _update_palette_hint(tid: int) -> void:
	var ts := _get_selected_tileset()
	if ts == null or _palette_hint_label == null:
		return
	var p_label := MapTilesetData.get_passability_label(ts.get_passability(tid))
	var can_counter := MapTilesetData.can_edit_counter(tid)
	var is_cnt := ts.is_counter(tid)
	if _pal_selected_counter_check != null:
		var prev := _is_rebuilding
		_is_rebuilding = true
		_pal_selected_counter_check.disabled = not can_counter
		_pal_selected_counter_check.button_pressed = is_cnt
		if _pal_terrain_tag_spin != null:
			_pal_terrain_tag_spin.editable = MapTilesetData.can_edit_passability(tid)
			_pal_terrain_tag_spin.value = ts.get_terrain_tag(tid)
		if _pal_bg_tag_spin != null:
			_pal_bg_tag_spin.editable = MapTilesetData.can_edit_passability(tid)
			_pal_bg_tag_spin.value = ts.get_background_tag(tid)
		_is_rebuilding = prev
	if not MapTilesetData.can_edit_passability(tid):
		_palette_hint_label.text = "%s（全タイルセット共通固定: %s）" % [MapTilesetData.get_tile_display_label(tid), p_label]
	else:
		var cnt_label := MapTilesetData.get_counter_label(is_cnt)
		var tt := ts.get_terrain_tag(tid)
		var bt := ts.get_background_tag(tid)
		_palette_hint_label.text = "%s: %s / %s / 地形タグ:%d / 背景タグ:%d" % [MapTilesetData.get_tile_display_label(tid), p_label, cnt_label, tt, bt]


func _apply_tileset_id(raw_id: String) -> void:
	var ts := _get_selected_tileset()
	if _is_rebuilding or ts == null or _db == null:
		return
	var trimmed := raw_id.strip_edges()
	if trimmed.is_empty():
		_id_edit.text = ts.tileset_id
		_status_label.text = "タイルセットIDは空にできません。"
		return
	if trimmed == ts.tileset_id:
		return
	var dup_idx := _db.find_index_by_id(trimmed)
	if dup_idx >= 0 and dup_idx != _selected_idx:
		_id_edit.text = ts.tileset_id
		_status_label.text = "同じタイルセットID (%s) が既に存在します。" % trimmed
		return
	ts.tileset_id = trimmed
	_refresh_tileset_list()
	_status_label.text = "タイルセットIDを変更しました: %s" % trimmed
	modified.emit()


func _apply_base_texture_path(raw_path: String) -> void:
	var ts := _get_selected_tileset()
	if ts == null:
		return
	var path := _normalize_path(raw_path)
	if path.is_empty():
		_status_label.text = "ベースマップチップ画像パスが空です。"
		return
	var tex := DatabaseStorage.load_texture_from_path(path)
	if tex == null:
		_status_label.text = "ベース画像を読み込めませんでした: %s" % path
		return
	ts.texture_path = path
	ts.ensure_size_for_texture(tex)
	_refresh_base_image_options()
	_refresh_palette()
	_status_label.text = "ベース画像を変更しました: %s" % path
	modified.emit()


func _apply_autotile_texture_path(raw_path: String) -> void:
	var ts := _get_selected_tileset()
	if ts == null:
		return
	var aid := MapTilesetData.slot_to_autotile_id(_selected_autotile_slot)
	var path := _normalize_path(raw_path)
	if not path.is_empty():
		var tex := DatabaseStorage.load_texture_from_path(path)
		if tex == null:
			_status_label.text = "オートタイル画像を読み込めませんでした: %s" % path
			return
	ts.set_autotile_texture_path(aid, path)
	_refresh_autotile_slot_list()
	_refresh_autotile_slot_detail()
	_refresh_palette()
	_status_label.text = "オートタイル %d の画像を更新しました。" % aid
	modified.emit()


func _on_add_tileset_pressed() -> void:
	if _db == null:
		return
	var ts := MapTilesetData.new()
	ts.tileset_id = _db.generate_unique_id("tileset")
	ts.tileset_name = "新規タイルセット %d" % (_db.tilesets.size() + 1)
	ts.ensure_size_for_texture(ts.load_texture())
	_db.tilesets.append(ts)
	_selected_idx = _db.tilesets.size() - 1
	_refresh_tileset_list()
	_rebuild_detail()
	_status_label.text = "新しいタイルセットを追加しました: %s" % ts.tileset_id
	modified.emit()


func _on_duplicate_tileset_pressed() -> void:
	if _db == null:
		return
	var src := _get_selected_tileset()
	if src == null:
		return
	var copy := src.duplicate(true) as MapTilesetData
	if copy == null:
		return
	copy.tileset_id = _db.generate_unique_id(src.tileset_id)
	copy.tileset_name = src.tileset_name + " (複製)"
	copy.ensure_autotile_arrays()
	_db.tilesets.append(copy)
	_selected_idx = _db.tilesets.size() - 1
	_refresh_tileset_list()
	_rebuild_detail()
	_status_label.text = "タイルセットを複製しました: %s" % copy.tileset_id
	modified.emit()


func _on_insert_tileset_pressed() -> void:
	if _db == null:
		return
	var ts := MapTilesetData.new()
	ts.tileset_id = _db.generate_unique_id("tileset")
	ts.tileset_name = "新規タイルセット %d" % (_db.tilesets.size() + 1)
	ts.ensure_size_for_texture(ts.load_texture())
	var insert_idx := _selected_idx if (_selected_idx >= 0 and _selected_idx < _db.tilesets.size()) else _db.tilesets.size()
	_db.tilesets.insert(insert_idx, ts)
	_selected_idx = insert_idx
	_refresh_tileset_list()
	_rebuild_detail()
	_status_label.text = "選択位置にタイルセットを挿入しました: %s" % ts.tileset_id
	modified.emit()


func _move_selected_tileset(delta: int) -> void:
	if _db == null:
		return
	var target_idx := _selected_idx + delta
	if _selected_idx < 0 or _selected_idx >= _db.tilesets.size() or target_idx < 0 or target_idx >= _db.tilesets.size():
		return
	var tmp := _db.tilesets[target_idx]
	_db.tilesets[target_idx] = _db.tilesets[_selected_idx]
	_db.tilesets[_selected_idx] = tmp
	_selected_idx = target_idx
	_refresh_tileset_list()
	_rebuild_detail()
	modified.emit()


func _copy_selected_tileset() -> void:
	var src := _get_selected_tileset()
	if src == null:
		return
	var copy := src.duplicate(true) as MapTilesetData
	if copy == null:
		return
	copy.ensure_autotile_arrays()
	_clipboard_tileset = copy
	_clipboard_is_cut = false


func _cut_selected_tileset() -> void:
	if _db == null or _db.tilesets.size() <= 1:
		return
	var src := _get_selected_tileset()
	if src == null:
		return
	var copy := src.duplicate(true) as MapTilesetData
	if copy == null:
		return
	copy.ensure_autotile_arrays()
	_clipboard_tileset = copy
	_clipboard_is_cut = true
	_db.tilesets.remove_at(_selected_idx)
	_selected_idx = clampi(_selected_idx, 0, _db.tilesets.size() - 1)
	_refresh_tileset_list()
	_rebuild_detail()
	modified.emit()


func _paste_tileset_at_selection() -> void:
	if _db == null or _clipboard_tileset == null:
		return
	var pasted := _clipboard_tileset.duplicate(true) as MapTilesetData
	if pasted == null:
		return
	pasted.ensure_autotile_arrays()
	if not _clipboard_is_cut:
		pasted.tileset_id = _db.generate_unique_id(pasted.tileset_id)
		pasted.tileset_name = pasted.tileset_name + " (コピー)"
	_clipboard_is_cut = false
	var insert_idx := _selected_idx if (_selected_idx >= 0 and _selected_idx < _db.tilesets.size()) else _db.tilesets.size()
	_db.tilesets.insert(insert_idx, pasted)
	_selected_idx = insert_idx
	_refresh_tileset_list()
	_rebuild_detail()
	_status_label.text = "タイルセットを貼り付けました: %s" % pasted.tileset_id
	modified.emit()


func _setup_tileset_context_menu() -> void:
	if _tileset_list == null:
		return
	var popup := PopupMenu.new()
	popup.add_item("選択位置に挿入", 0)
	popup.add_item("コピー", 1)
	popup.add_item("切り取り", 2)
	popup.add_item("貼り付け", 3)
	_tileset_list.add_child(popup)

	popup.id_pressed.connect(func(id: int) -> void:
		match id:
			0:
				_on_insert_tileset_pressed()
			1:
				_copy_selected_tileset()
			2:
				_cut_selected_tileset()
			3:
				_paste_tileset_at_selection()
	)

	var open_ctx := func(local_pos: Vector2) -> void:
		if _db != null:
			var hit_idx := _tileset_list.get_item_at_position(local_pos, true)
			if hit_idx >= 0 and hit_idx < _db.tilesets.size():
				_tileset_list.select(hit_idx)
				if _selected_idx != hit_idx:
					_selected_idx = hit_idx
					_rebuild_detail()
		var has_sel := (_get_selected_tileset() != null)
		var can_cut := has_sel and _db != null and _db.tilesets.size() > 1
		popup.set_item_disabled(1, not has_sel)
		popup.set_item_disabled(2, not can_cut)
		popup.set_item_disabled(3, _clipboard_tileset == null)
		popup.position = Vector2i(_tileset_list.get_screen_position() + local_pos)
		popup.reset_size()
		popup.popup()

	var press_state := {
		"seq": 0,
		"active": false,
		"start_pos": Vector2.ZERO,
		"pos": Vector2.ZERO,
	}
	_tileset_list.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
				press_state["active"] = false
				press_state["seq"] = int(press_state["seq"]) + 1
				open_ctx.call(mb.position)
				_tileset_list.accept_event()
			elif mb.button_index == MOUSE_BUTTON_LEFT:
				if mb.pressed:
					press_state["active"] = true
					press_state["start_pos"] = mb.position
					press_state["pos"] = mb.position
					var cur_seq := int(press_state["seq"]) + 1
					press_state["seq"] = cur_seq
					get_tree().create_timer(0.55).timeout.connect(func() -> void:
						if bool(press_state["active"]) and int(press_state["seq"]) == cur_seq:
							press_state["active"] = false
							open_ctx.call(press_state["pos"])
					)
				else:
					press_state["active"] = false
					press_state["seq"] = int(press_state["seq"]) + 1
		elif event is InputEventMouseMotion:
			if bool(press_state["active"]):
				var mm := event as InputEventMouseMotion
				press_state["pos"] = mm.position
				if mm.position.distance_to(press_state["start_pos"]) > 12.0:
					press_state["active"] = false
		elif event is InputEventScreenTouch:
			var st := event as InputEventScreenTouch
			if st.pressed:
				press_state["active"] = true
				press_state["start_pos"] = st.position
				press_state["pos"] = st.position
				var cur_seq := int(press_state["seq"]) + 1
				press_state["seq"] = cur_seq
				get_tree().create_timer(0.55).timeout.connect(func() -> void:
					if bool(press_state["active"]) and int(press_state["seq"]) == cur_seq:
						press_state["active"] = false
						open_ctx.call(press_state["pos"])
				)
			else:
				press_state["active"] = false
				press_state["seq"] = int(press_state["seq"]) + 1
		elif event is InputEventScreenDrag:
			if bool(press_state["active"]):
				var sd := event as InputEventScreenDrag
				press_state["pos"] = sd.position
				if sd.position.distance_to(press_state["start_pos"]) > 12.0:
					press_state["active"] = false
	)


func _on_delete_tileset_pressed() -> void:
	if _db == null or _db.tilesets.size() <= 1:
		return
	if _selected_idx < 0 or _selected_idx >= _db.tilesets.size():
		return
	var removed_id := _db.tilesets[_selected_idx].tileset_id
	_db.tilesets.remove_at(_selected_idx)
	_selected_idx = clampi(_selected_idx, 0, _db.tilesets.size() - 1)
	_refresh_tileset_list()
	_rebuild_detail()
	_status_label.text = "タイルセットを削除しました: %s" % removed_id
	modified.emit()


static func _normalize_path(raw_path: String) -> String:
	var trimmed := raw_path.strip_edges()
	if trimmed.is_empty():
		return ""
	var localized := ProjectSettings.localize_path(trimmed)
	if localized.begins_with("res://") or localized.begins_with("user://"):
		return localized
	return trimmed
