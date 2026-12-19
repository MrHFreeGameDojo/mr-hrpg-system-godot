extends AcceptDialog
class_name IconPatternPickerDialog

## アイコン設定DB と パターン番号（row-major）をグリッドプレビュー上で視覚選択する共通ダイアログ。

const _IconGraphicHelper := preload("res://core/scripts/common/icon_graphic_helper.gd")
const _IconSheetPreview := preload("res://editor/scripts/icon_sheet_preview.gd")

signal icon_picked(icon_set_id: int, pattern_index: int)

var _icon_set_db: IconSetDatabase = null
var _selected_set_id: int = -1
var _selected_pattern_index: int = 0
var _on_picked_callback: Callable = Callable()
var _is_syncing: bool = false

var _set_opt: OptionButton = null
var _pattern_spin: SpinBox = null
var _zoom_opt: OptionButton = null
var _numbers_check: CheckBox = null
var _sheet_preview: _IconSheetPreview = null
var _mini_preview_rect: TextureRect = null
var _mini_status_lbl: Label = null
var _info_lbl: Label = null


func _init() -> void:
	title = "アイコン選択"
	ok_button_text = "決定"
	min_size = Vector2i(660, 480)
	size = Vector2i(820, 580)


func _ready() -> void:
	add_cancel_button("キャンセル")
	_build_ui()
	confirmed.connect(_on_confirmed)


func _build_ui() -> void:
	var root_vb := VBoxContainer.new()
	root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_theme_constant_override("separation", 8)
	add_child(root_vb)

	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 8)
	root_vb.add_child(top_bar)

	var set_lbl := Label.new()
	set_lbl.text = "アイコン設定:"
	top_bar.add_child(set_lbl)

	_set_opt = OptionButton.new()
	_set_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_set_opt.fit_to_longest_item = false
	_set_opt.clip_text = true
	_set_opt.item_selected.connect(func(idx: int) -> void:
		if _is_syncing:
			return
		_selected_set_id = int(_set_opt.get_item_metadata(idx))
		_refresh_sheet_and_preview()
	)
	top_bar.add_child(_set_opt)

	var pat_lbl := Label.new()
	pat_lbl.text = "パターン番号:"
	top_bar.add_child(pat_lbl)

	_pattern_spin = SpinBox.new()
	_pattern_spin.min_value = 0
	_pattern_spin.max_value = 999999
	_pattern_spin.step = 1
	_pattern_spin.rounded = true
	_pattern_spin.custom_minimum_size = Vector2(88, 0)
	_pattern_spin.value_changed.connect(func(v: float) -> void:
		if _is_syncing:
			return
		_selected_pattern_index = int(round(v))
		_update_selection_preview()
	)
	top_bar.add_child(_pattern_spin)

	var zoom_lbl := Label.new()
	zoom_lbl.text = "倍率:"
	top_bar.add_child(zoom_lbl)

	_zoom_opt = OptionButton.new()
	_zoom_opt.add_item("100%", 0)
	_zoom_opt.set_item_metadata(0, 1.0)
	_zoom_opt.add_item("150%", 1)
	_zoom_opt.set_item_metadata(1, 1.5)
	_zoom_opt.add_item("200%", 2)
	_zoom_opt.set_item_metadata(2, 2.0)
	_zoom_opt.select(1)
	_zoom_opt.item_selected.connect(func(idx: int) -> void:
		if _sheet_preview != null:
			_sheet_preview.set_zoom_scale(float(_zoom_opt.get_item_metadata(idx)))
	)
	top_bar.add_child(_zoom_opt)

	_numbers_check = CheckBox.new()
	_numbers_check.text = "番号表示"
	_numbers_check.button_pressed = true
	_numbers_check.toggled.connect(func(pressed: bool) -> void:
		if _sheet_preview != null:
			_sheet_preview.set_show_numbers(pressed)
	)
	top_bar.add_child(_numbers_check)

	var mid_hb := HBoxContainer.new()
	mid_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_hb.add_theme_constant_override("separation", 10)
	root_vb.add_child(mid_hb)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_hb.add_child(scroll)

	_sheet_preview = _IconSheetPreview.new()
	_sheet_preview.pattern_clicked.connect(func(idx: int) -> void:
		_selected_pattern_index = idx
		_is_syncing = true
		_pattern_spin.value = idx
		_is_syncing = false
		_update_selection_preview()
	)
	_sheet_preview.pattern_double_clicked.connect(func(idx: int) -> void:
		_selected_pattern_index = idx
		_on_confirmed()
		hide()
	)
	_sheet_preview.pattern_hovered.connect(func(idx: int, row: int, col: int) -> void:
		if _info_lbl != null:
			_info_lbl.text = "選択中: ID=%d / パターン=%d  |  カーソル: #%d (列 %d, 行 %d)" % [
				_selected_set_id, _selected_pattern_index, idx, col, row
			]
	)
	scroll.add_child(_sheet_preview)

	# 右側プレビュー（150% = 36x36 実寸確認）
	var side_panel := PanelContainer.new()
	side_panel.custom_minimum_size = Vector2(160, 0)
	mid_hb.add_child(side_panel)

	var side_margin := MarginContainer.new()
	side_margin.add_theme_constant_override("margin_left", 10)
	side_margin.add_theme_constant_override("margin_top", 10)
	side_margin.add_theme_constant_override("margin_right", 10)
	side_margin.add_theme_constant_override("margin_bottom", 10)
	side_panel.add_child(side_margin)

	var side_vb := VBoxContainer.new()
	side_vb.add_theme_constant_override("separation", 8)
	side_margin.add_child(side_vb)

	var preview_title := Label.new()
	preview_title.text = "選択アイコン\n(150% / 36×36)"
	preview_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preview_title.add_theme_font_size_override("font_size", 12)
	side_vb.add_child(preview_title)

	var center := CenterContainer.new()
	side_vb.add_child(center)

	var preview_box := PanelContainer.new()
	preview_box.custom_minimum_size = Vector2(44, 44)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.10, 0.12, 0.18, 1.0)
	sb.border_color = Color(0.45, 0.60, 0.85, 0.9)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	preview_box.add_theme_stylebox_override("panel", sb)
	center.add_child(preview_box)

	var icon_center := CenterContainer.new()
	preview_box.add_child(icon_center)

	_mini_preview_rect = TextureRect.new()
	_mini_preview_rect.custom_minimum_size = Vector2(36, 36)
	_mini_preview_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_mini_preview_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_mini_preview_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_center.add_child(_mini_preview_rect)

	_mini_status_lbl = Label.new()
	_mini_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mini_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_mini_status_lbl.add_theme_font_size_override("font_size", 11)
	side_vb.add_child(_mini_status_lbl)

	var clear_btn := Button.new()
	clear_btn.text = "アイコンなし (-1)"
	clear_btn.pressed.connect(func() -> void:
		_selected_set_id = -1
		_selected_pattern_index = 0
		_on_confirmed()
		hide()
	)
	side_vb.add_child(clear_btn)

	_info_lbl = Label.new()
	_info_lbl.add_theme_font_size_override("font_size", 12)
	_info_lbl.modulate = Color(0.76, 0.88, 0.98)
	root_vb.add_child(_info_lbl)


func open_picker(
		icon_set_db: IconSetDatabase,
		current_set_id: int,
		current_pattern_index: int,
		on_picked: Callable = Callable()) -> void:
	_icon_set_db = icon_set_db
	_selected_set_id = current_set_id
	_selected_pattern_index = maxi(0, current_pattern_index)
	_on_picked_callback = on_picked

	_is_syncing = true
	_set_opt.clear()
	_set_opt.add_item("（アイコンなし / -1）", 0)
	_set_opt.set_item_metadata(0, -1)

	var sel_opt_idx := 0
	if _icon_set_db != null:
		for entry: IconSetData in _icon_set_db.icon_sets:
			if entry == null:
				continue
			var opt_i := _set_opt.item_count
			_set_opt.add_item("[ID:%d] %s (%dx%d)" % [entry.icon_set_id, entry.display_name, entry.h_frames, entry.v_frames], opt_i)
			_set_opt.set_item_metadata(opt_i, entry.icon_set_id)
			if entry.icon_set_id == _selected_set_id:
				sel_opt_idx = opt_i

	if _selected_set_id >= 0 and sel_opt_idx == 0 and _icon_set_db != null and not _icon_set_db.icon_sets.is_empty():
		var first_entry := _icon_set_db.icon_sets[0] as IconSetData
		if first_entry != null and _icon_set_db.get_icon_set_by_id(_selected_set_id) == null:
			_selected_set_id = first_entry.icon_set_id
			sel_opt_idx = 1
	elif _selected_set_id < 0 and _icon_set_db != null and not _icon_set_db.icon_sets.is_empty():
		var first_entry := _icon_set_db.icon_sets[0] as IconSetData
		if first_entry != null:
			_selected_set_id = first_entry.icon_set_id
			sel_opt_idx = 1

	_set_opt.select(sel_opt_idx)
	_pattern_spin.value = _selected_pattern_index
	_is_syncing = false

	_refresh_sheet_and_preview()
	popup_centered()


func _refresh_sheet_and_preview() -> void:
	var entry: IconSetData = _icon_set_db.get_icon_set_by_id(_selected_set_id) if (_icon_set_db != null and _selected_set_id >= 0) else null
	if entry == null:
		_sheet_preview.set_sheet(null, 1, 1, -1)
		_pattern_spin.editable = false
	else:
		var tex := _IconGraphicHelper.load_icon_sheet_texture(entry.image_path)
		var max_pat := maxi(0, entry.get_total_frames() - 1)
		_pattern_spin.editable = true
		_pattern_spin.max_value = max_pat
		_selected_pattern_index = clampi(_selected_pattern_index, 0, max_pat)
		_is_syncing = true
		_pattern_spin.value = _selected_pattern_index
		_is_syncing = false
		_sheet_preview.set_sheet(tex, entry.h_frames, entry.v_frames, _selected_pattern_index)
	_update_selection_preview()


func _update_selection_preview() -> void:
	if _sheet_preview != null:
		_sheet_preview.set_selected_index(_selected_pattern_index if _selected_set_id >= 0 else -1)
	var atlas := _IconGraphicHelper.get_icon_atlas_texture(_icon_set_db, _selected_set_id, _selected_pattern_index)
	_mini_preview_rect.texture = atlas
	if _selected_set_id < 0:
		_mini_status_lbl.text = "アイコンなし"
		_info_lbl.text = "アイコンなし (-1)"
	elif atlas == null:
		_mini_status_lbl.text = "読込不可 / 範囲外"
		_info_lbl.text = "ID=%d / パターン=%d（無効）" % [_selected_set_id, _selected_pattern_index]
	else:
		var r := atlas.region
		_mini_status_lbl.text = "#%d (%dx%d)" % [_selected_pattern_index, int(r.size.x), int(r.size.y)]
		_info_lbl.text = "選択中: ID=%d / パターン=%d" % [_selected_set_id, _selected_pattern_index]


func _on_confirmed() -> void:
	icon_picked.emit(_selected_set_id, _selected_pattern_index)
	if _on_picked_callback.is_valid():
		_on_picked_callback.call(_selected_set_id, _selected_pattern_index)
