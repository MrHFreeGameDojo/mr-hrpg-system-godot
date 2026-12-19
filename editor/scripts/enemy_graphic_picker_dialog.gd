extends AcceptDialog
class_name EnemyGraphicPickerDialog

## 敵画像一覧から色相・彩度・明度・RGB の色合いをリアルタイムに確認しながら選択できるダイアログ。

const _EnemyGraphicHelper := preload("res://core/scripts/common/enemy_graphic_helper.gd")
const _CharachipPickerDialog := preload("res://editor/scripts/charachip_picker_dialog.gd")

signal enemy_graphic_selected(path: String, color_params: Dictionary)

const PREVIEW_BOX_SIZE := Vector2(184, 184)

var _all_paths: PackedStringArray = PackedStringArray()
var _filtered_entries: Array[Dictionary] = []
var _allow_none: bool = true
var _selected_path: String = ""
var _color_params: Dictionary = _EnemyGraphicHelper.default_color_params()
var _category_filter: String = "all" # "all" | "enemy" | "charachip"
var _on_picked_callback: Callable = Callable()
var _icon_cache: Dictionary = {}
var _open_generation: int = 0

var _root_vbox: VBoxContainer = null
var _split: HSplitContainer = null
var _category_opt: OptionButton = null
var _search_edit: LineEdit = null
var _item_list: ItemList = null
var _preview_panel: PanelContainer = null
var _preview_texture_rect: TextureRect = null
var _preview_empty_label: Label = null
var _info_name_label: Label = null
var _info_meta_label: Label = null
var _info_path_label: Label = null
var _color_controls: Dictionary = {}


func _init() -> void:
	title = "敵画像・色合い選択"
	ok_button_text = "決定"
	min_size = Vector2i(740, 520)
	size = Vector2i(920, 600)


func _ready() -> void:
	add_cancel_button("キャンセル")
	_build_ui()
	confirmed.connect(_on_confirmed)
	canceled.connect(_on_closed)
	close_requested.connect(_on_closed)


func _build_ui() -> void:
	_root_vbox = VBoxContainer.new()
	_root_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_root_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root_vbox.add_theme_constant_override("separation", 8)
	add_child(_root_vbox)

	# 絞り込み＆カテゴリ切替バー
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 6)
	_root_vbox.add_child(top_row)

	var cat_lbl := Label.new()
	cat_lbl.text = "種別:"
	top_row.add_child(cat_lbl)

	_category_opt = OptionButton.new()
	_category_opt.add_item("すべて (charapic＋敵画像)", 0)
	_category_opt.set_item_metadata(0, "all")
	_category_opt.add_item("charapic のみ", 1)
	_category_opt.set_item_metadata(1, "charapic")
	_category_opt.add_item("敵画像フォルダのみ", 2)
	_category_opt.set_item_metadata(2, "enemy")
	_category_opt.item_selected.connect(func(idx: int) -> void:
		_category_filter = str(_category_opt.get_item_metadata(idx))
		_reload_paths_for_category()
		_refresh_item_list(_selected_path)
		_update_preview_panel()
	)
	top_row.add_child(_category_opt)

	var search_lbl := Label.new()
	search_lbl.text = "絞込:"
	top_row.add_child(search_lbl)

	_search_edit = LineEdit.new()
	_search_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search_edit.placeholder_text = "ファイル名・フォルダ名で検索..."
	_search_edit.text_changed.connect(func(_t: String) -> void:
		_refresh_item_list(_selected_path)
		_update_preview_panel()
	)
	top_row.add_child(_search_edit)

	var clear_btn := Button.new()
	clear_btn.text = "クリア"
	clear_btn.pressed.connect(func() -> void:
		if _search_edit != null:
			_search_edit.text = ""
			_refresh_item_list(_selected_path)
			_update_preview_panel()
	)
	top_row.add_child(clear_btn)

	# メイン2ペイン（左: 画像一覧 / 右: リアルタイム色反映プレビュー＋色相/彩度/明度/RGB調整）
	_split = HSplitContainer.new()
	_split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_split.split_offset = 0
	_root_vbox.add_child(_split)

	_item_list = ItemList.new()
	_item_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_item_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_item_list.size_flags_stretch_ratio = 1.05
	_item_list.custom_minimum_size = Vector2(260, 0)
	_item_list.fixed_icon_size = Vector2i(32, 32)
	_item_list.item_selected.connect(_on_list_item_selected)
	_item_list.item_activated.connect(_on_list_item_activated)
	_split.add_child(_item_list)

	var right_panel := PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_stretch_ratio = 1.1
	right_panel.custom_minimum_size = Vector2(340, 0)
	_split.add_child(right_panel)

	var rpad := MarginContainer.new()
	rpad.add_theme_constant_override("margin_left", 10)
	rpad.add_theme_constant_override("margin_top", 8)
	rpad.add_theme_constant_override("margin_right", 10)
	rpad.add_theme_constant_override("margin_bottom", 8)
	right_panel.add_child(rpad)

	var rscroll := ScrollContainer.new()
	rscroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rpad.add_child(rscroll)

	var rvb := VBoxContainer.new()
	rvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rvb.add_theme_constant_override("separation", 8)
	rscroll.add_child(rvb)

	var hdr := Label.new()
	hdr.text = "敵画像プレビュー（拡大率・色相・色合い反映）"
	hdr.add_theme_font_size_override("font_size", 14)
	hdr.add_theme_color_override("font_color", Color(1.0, 0.78, 0.58))
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rvb.add_child(hdr)

	var preview_center := CenterContainer.new()
	preview_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rvb.add_child(preview_center)

	_preview_panel = PanelContainer.new()
	_preview_panel.custom_minimum_size = PREVIEW_BOX_SIZE
	_preview_panel.clip_contents = true
	var p_sb := StyleBoxFlat.new()
	p_sb.bg_color = Color(0.11, 0.14, 0.21, 1.0)
	p_sb.border_color = Color(0.42, 0.56, 0.78, 0.9)
	p_sb.set_border_width_all(1)
	p_sb.set_corner_radius_all(4)
	_preview_panel.add_theme_stylebox_override("panel", p_sb)
	preview_center.add_child(_preview_panel)

	var preview_holder := CenterContainer.new()
	preview_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_preview_panel.add_child(preview_holder)

	_preview_texture_rect = TextureRect.new()
	_preview_texture_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_preview_texture_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview_texture_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_preview_texture_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview_holder.add_child(_preview_texture_rect)

	_preview_empty_label = Label.new()
	_preview_empty_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_preview_empty_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_preview_empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preview_empty_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_preview_empty_label.text = "表示なし"
	_preview_empty_label.add_theme_font_size_override("font_size", 12)
	_preview_empty_label.modulate = Color(0.62, 0.68, 0.78)
	_preview_empty_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_panel.add_child(_preview_empty_label)

	_info_name_label = Label.new()
	_info_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info_name_label.clip_text = true
	_info_name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	rvb.add_child(_info_name_label)

	_info_meta_label = Label.new()
	_info_meta_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info_meta_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info_meta_label.add_theme_font_size_override("font_size", 11)
	_info_meta_label.modulate = Color(0.78, 0.86, 0.96)
	_info_meta_label.clip_text = true
	_info_meta_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	rvb.add_child(_info_meta_label)

	_info_path_label = Label.new()
	_info_path_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info_path_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info_path_label.add_theme_font_size_override("font_size", 10)
	_info_path_label.modulate = Color(0.65, 0.72, 0.82)
	_info_path_label.clip_text = true
	_info_path_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	rvb.add_child(_info_path_label)

	var sep := HSeparator.new()
	rvb.add_child(sep)

	var color_hdr := Label.new()
	color_hdr.text = "拡大率・色相・彩度・明度・RGB 調整"
	color_hdr.add_theme_font_size_override("font_size", 13)
	color_hdr.add_theme_color_override("font_color", Color(0.70, 0.90, 1.0))
	rvb.add_child(color_hdr)

	_color_controls = _EnemyGraphicHelper.create_color_controls(_color_params, func(new_params: Dictionary) -> void:
		_color_params = new_params
		_apply_preview_color()
	, 90.0)
	rvb.add_child(_color_controls["container"])


func open_picker(
		current_path: String,
		initial_color_params: Dictionary = {},
		allow_none: bool = true,
		dialog_title: String = "敵画像・色合い選択",
		on_picked: Callable = Callable()) -> void:
	_open_generation += 1
	var gen := _open_generation
	title = dialog_title
	_allow_none = allow_none
	_selected_path = current_path.strip_edges()
	_color_params = _EnemyGraphicHelper.default_color_params()
	for k: String in _color_params.keys():
		if initial_color_params.has(k):
			_color_params[k] = float(initial_color_params[k])
	_on_picked_callback = on_picked
	_icon_cache.clear()

	if _category_opt != null:
		_category_opt.select(0)
	_category_filter = "all"
	_reload_paths_for_category()

	if _search_edit != null:
		_search_edit.text = ""
	if _color_controls.has("set_params"):
		(_color_controls["set_params"] as Callable).call(_color_params)
	if _split != null:
		_split.split_offset = 0

	popup_centered_ratio(0.80)
	_refresh_item_list(_selected_path)
	_update_preview_panel()
	_sync_after_open(gen)


func _reload_paths_for_category() -> void:
	_all_paths = _EnemyGraphicHelper.list_enemy_graphic_paths(_category_filter)
	if not _selected_path.is_empty() and not _all_paths.has(_selected_path):
		_all_paths.push_back(_selected_path)


func _sync_after_open(gen: int) -> void:
	if get_tree() == null:
		return
	for _step in range(2):
		await get_tree().process_frame
		if not visible or gen != _open_generation:
			return
		if _root_vbox != null:
			_root_vbox.queue_sort()
		if _split != null:
			_split.split_offset = 0
			_split.queue_sort()
		if _item_list != null:
			_item_list.ensure_current_is_visible()
		_apply_preview_color()
		if _preview_texture_rect != null:
			_preview_texture_rect.queue_redraw()


func _refresh_item_list(select_path: String) -> void:
	if _item_list == null:
		return
	_item_list.clear()
	_filtered_entries.clear()

	var query := _search_edit.text.strip_edges().to_lower() if _search_edit != null else ""
	var sel_idx := -1

	if _allow_none:
		var none_label := "(表示なし)"
		if query.is_empty() or none_label.to_lower().contains(query):
			var idx := _filtered_entries.size()
			_filtered_entries.append({ "path": "", "label": none_label })
			_item_list.add_item(none_label)
			if select_path.is_empty():
				sel_idx = idx

	for p: String in _all_paths:
		var disp := _EnemyGraphicHelper.format_asset_display_name(p)
		if not query.is_empty():
			if not disp.to_lower().contains(query) and not p.to_lower().contains(query):
				continue
		var idx := _filtered_entries.size()
		_filtered_entries.append({ "path": p, "label": disp })
		var icon: Texture2D = null
		if _icon_cache.has(p):
			icon = _icon_cache[p] as Texture2D
		else:
			icon = _EnemyGraphicHelper.load_enemy_texture(p)
			_icon_cache[p] = icon
		_item_list.add_item(disp, icon)
		_item_list.set_item_tooltip(idx, p)
		if p == select_path:
			sel_idx = idx

	if _filtered_entries.is_empty():
		_item_list.add_item("（該当する敵画像がありません）")
		_item_list.set_item_disabled(0, true)
	elif sel_idx >= 0:
		_item_list.select(sel_idx)
		_item_list.ensure_current_is_visible()
		_selected_path = str(_filtered_entries[sel_idx]["path"])
	else:
		_item_list.select(0)
		_selected_path = str(_filtered_entries[0]["path"])


func _on_list_item_selected(idx: int) -> void:
	if idx < 0 or idx >= _filtered_entries.size():
		return
	_selected_path = str(_filtered_entries[idx]["path"])
	_update_preview_panel()


func _on_list_item_activated(idx: int) -> void:
	if idx < 0 or idx >= _filtered_entries.size():
		return
	_selected_path = str(_filtered_entries[idx]["path"])
	_emit_and_close()


func _on_confirmed() -> void:
	_emit_and_close()


func _on_closed() -> void:
	pass


func _emit_and_close() -> void:
	var chosen := _selected_path
	var chosen_colors := _color_params.duplicate()
	hide()
	enemy_graphic_selected.emit(chosen, chosen_colors)
	if _on_picked_callback.is_valid():
		_on_picked_callback.call(chosen, chosen_colors)


func _update_preview_panel() -> void:
	if _preview_texture_rect == null or _preview_empty_label == null:
		return
	if _selected_path.is_empty():
		_preview_texture_rect.texture = null
		_preview_texture_rect.visible = false
		_preview_texture_rect.material = null
		_preview_empty_label.text = "表示なし"
		_preview_empty_label.visible = true
		if _info_name_label != null:
			_info_name_label.text = "(表示なし)"
			_info_name_label.tooltip_text = ""
		if _info_meta_label != null:
			_info_meta_label.text = "敵画像を設定しません"
		if _info_path_label != null:
			_info_path_label.text = ""
			_info_path_label.tooltip_text = ""
		return

	var tex := _EnemyGraphicHelper.load_enemy_texture(_selected_path)
	if tex != null:
		_preview_texture_rect.texture = tex
		_preview_texture_rect.visible = true
		_preview_empty_label.visible = false
		_apply_preview_color()
	else:
		_preview_texture_rect.texture = null
		_preview_texture_rect.visible = false
		_preview_texture_rect.material = null
		_preview_empty_label.text = "読込不可"
		_preview_empty_label.visible = true
		if _info_meta_label != null:
			_info_meta_label.text = "画像を読み込めませんでした"

	if _info_name_label != null:
		var disp_name := _EnemyGraphicHelper.format_asset_display_name(_selected_path)
		_info_name_label.text = disp_name
		_info_name_label.tooltip_text = disp_name
	if _info_path_label != null:
		_info_path_label.text = _selected_path
		_info_path_label.tooltip_text = _selected_path


func _apply_preview_color() -> void:
	if _preview_texture_rect == null:
		return
	_EnemyGraphicHelper.apply_color_material(_preview_texture_rect, _color_params)
	var tex := _preview_texture_rect.texture
	if tex == null:
		return
	var sc := clampf(float(_color_params.get("scale", 1.0)), 0.1, 10.0)
	var raw_w := float(tex.get_width())
	var raw_h := float(tex.get_height())
	var disp_w := raw_w * sc
	var disp_h := raw_h * sc
	var max_box := PREVIEW_BOX_SIZE.x - 12.0
	var fit_ratio := minf(1.0, max_box / maxf(1.0, maxf(disp_w, disp_h)))
	_preview_texture_rect.custom_minimum_size = Vector2(disp_w * fit_ratio, disp_h * fit_ratio)
	if _info_meta_label != null:
		_info_meta_label.text = "元: %dx%d / 描画: %dx%d (×%.2f)" % [
			int(raw_w), int(raw_h), int(roundf(disp_w)), int(roundf(disp_h)), sc
		]
