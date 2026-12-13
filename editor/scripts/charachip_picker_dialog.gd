extends AcceptDialog
class_name CharachipPickerDialog

## キャラチップ一覧からプレビュー付きで選択できる共通ダイアログ。
## マップエディタのイベント画像／プレイヤー画像選択、データベースエディタの歩行画像選択で共用する。

signal charachip_selected(path: String)

const PREVIEW_FRAME_SIZE := Vector2(144, 144)
const SHEET_PREVIEW_SIZE := Vector2(144, 112)
const ANIM_INTERVAL_SEC := 0.16

var _all_paths: PackedStringArray = PackedStringArray()
var _filtered_entries: Array[Dictionary] = []
var _allow_none: bool = true
var _selected_path: String = ""
var _preview_direction: int = MapEventData.Direction.DOWN
var _animate_preview: bool = true
var _anim_timer: float = 0.0
var _anim_seq_index: int = 0
var _on_picked_callback: Callable = Callable()
var _icon_cache: Dictionary = {}
var _current_sheet_tex: Texture2D = null
var _open_generation: int = 0

var _root_vbox: VBoxContainer = null
var _split: HSplitContainer = null
var _search_edit: LineEdit = null
var _item_list: ItemList = null
var _preview_texture_rect: TextureRect = null
var _preview_empty_label: Label = null
var _sheet_texture_rect: TextureRect = null
var _info_name_label: Label = null
var _info_meta_label: Label = null
var _info_path_label: Label = null
var _dir_buttons: Dictionary = {}
var _anim_check: CheckBox = null


func _init() -> void:
	title = "キャラチップ選択"
	ok_button_text = "決定"
	min_size = Vector2i(680, 460)
	size = Vector2i(860, 560)


func _ready() -> void:
	add_cancel_button("キャンセル")
	_build_ui()
	confirmed.connect(_on_confirmed)
	canceled.connect(_on_closed)
	close_requested.connect(_on_closed)
	set_process(false)


func _process(delta: float) -> void:
	if not visible or not _animate_preview or _selected_path.is_empty():
		return
	_anim_timer += delta
	if _anim_timer >= ANIM_INTERVAL_SEC:
		_anim_timer -= ANIM_INTERVAL_SEC
		_anim_seq_index = (_anim_seq_index + 1) % MapCharacterNode.STEP_SEQUENCE.size()
		_update_preview_frame_only()


func _build_ui() -> void:
	_root_vbox = VBoxContainer.new()
	_root_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_root_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root_vbox.add_theme_constant_override("separation", 8)
	add_child(_root_vbox)

	# 絞り込みバー
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 6)
	_root_vbox.add_child(top_row)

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

	# メイン2ペイン（左: 一覧 / 右: 選択中プレビュー）
	_split = HSplitContainer.new()
	_split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_split.split_offset = 0
	_root_vbox.add_child(_split)

	_item_list = ItemList.new()
	_item_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_item_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_item_list.size_flags_stretch_ratio = 1.15
	_item_list.custom_minimum_size = Vector2(260, 0)
	_item_list.fixed_icon_size = Vector2i(28, 28)
	_item_list.item_selected.connect(_on_list_item_selected)
	_item_list.item_activated.connect(_on_list_item_activated)
	_split.add_child(_item_list)

	# 右ペイン: 選択中キャラチップのプレビュー（ScrollContainerで初回縦膨張を防止）
	var right_panel := PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_stretch_ratio = 1.0
	right_panel.custom_minimum_size = Vector2(280, 0)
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
	hdr.text = "現在選択中のキャラチップ プレビュー"
	hdr.add_theme_font_size_override("font_size", 14)
	hdr.add_theme_color_override("font_color", Color(0.68, 0.88, 1.0))
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rvb.add_child(hdr)

	var preview_center := CenterContainer.new()
	preview_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rvb.add_child(preview_center)

	var preview_box := create_preview_box(PREVIEW_FRAME_SIZE, false)
	preview_center.add_child(preview_box["panel"])
	_preview_texture_rect = preview_box["texture_rect"]
	_preview_empty_label = preview_box["empty_label"]

	# 向き切替 + アニメーション切替
	var dir_row := HBoxContainer.new()
	dir_row.alignment = BoxContainer.ALIGNMENT_CENTER
	dir_row.add_theme_constant_override("separation", 4)
	rvb.add_child(dir_row)

	var dir_defs := [
		{ "dir": MapEventData.Direction.DOWN, "label": "下" },
		{ "dir": MapEventData.Direction.LEFT, "label": "左" },
		{ "dir": MapEventData.Direction.RIGHT, "label": "右" },
		{ "dir": MapEventData.Direction.UP, "label": "上" },
	]
	for d in dir_defs:
		var dir_val: int = int(d["dir"])
		var btn := Button.new()
		btn.text = str(d["label"])
		btn.toggle_mode = true
		btn.custom_minimum_size = Vector2(40, 28)
		btn.pressed.connect(func() -> void:
			_preview_direction = dir_val
			_sync_dir_buttons()
			_update_preview_frame_only()
		)
		dir_row.add_child(btn)
		_dir_buttons[dir_val] = btn

	_anim_check = CheckBox.new()
	_anim_check.text = "歩行アニメ"
	_anim_check.button_pressed = _animate_preview
	_anim_check.toggled.connect(func(pressed: bool) -> void:
		_animate_preview = pressed
		_anim_timer = 0.0
		_anim_seq_index = 0
		_update_preview_frame_only()
	)
	dir_row.add_child(_anim_check)
	_sync_dir_buttons()

	# 3x4 シート全体プレビュー
	var sheet_lbl := Label.new()
	sheet_lbl.text = "シート全体 (3x4):"
	sheet_lbl.add_theme_font_size_override("font_size", 11)
	sheet_lbl.modulate = Color(0.78, 0.85, 0.94)
	sheet_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rvb.add_child(sheet_lbl)

	var sheet_center := CenterContainer.new()
	sheet_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rvb.add_child(sheet_center)

	var sheet_panel := PanelContainer.new()
	sheet_panel.custom_minimum_size = SHEET_PREVIEW_SIZE
	var sheet_sb := StyleBoxFlat.new()
	sheet_sb.bg_color = Color(0.11, 0.13, 0.19, 1.0)
	sheet_sb.border_color = Color(0.32, 0.42, 0.56, 0.85)
	sheet_sb.set_border_width_all(1)
	sheet_sb.set_corner_radius_all(4)
	sheet_panel.add_theme_stylebox_override("panel", sheet_sb)
	sheet_center.add_child(sheet_panel)

	var sheet_margin := MarginContainer.new()
	sheet_margin.add_theme_constant_override("margin_left", 4)
	sheet_margin.add_theme_constant_override("margin_top", 4)
	sheet_margin.add_theme_constant_override("margin_right", 4)
	sheet_margin.add_theme_constant_override("margin_bottom", 4)
	sheet_panel.add_child(sheet_margin)

	_sheet_texture_rect = TextureRect.new()
	_sheet_texture_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sheet_texture_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sheet_texture_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_sheet_texture_rect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sheet_texture_rect.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sheet_margin.add_child(_sheet_texture_rect)

	# メタ情報（autowrapは初回レイアウト前に縦へ膨張するため省略表示を使用）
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
	_info_meta_label.modulate = Color(0.75, 0.88, 0.98)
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


func open_picker(
		paths: PackedStringArray,
		current_path: String,
		allow_none: bool = true,
		initial_direction: int = MapEventData.Direction.DOWN,
		dialog_title: String = "キャラチップ選択",
		on_picked: Callable = Callable()) -> void:
	_open_generation += 1
	var gen := _open_generation
	title = dialog_title
	_all_paths = paths.duplicate()
	_allow_none = allow_none
	_selected_path = current_path.strip_edges()
	if not _selected_path.is_empty() and not _all_paths.has(_selected_path):
		_all_paths.push_back(_selected_path)
	_preview_direction = clampi(initial_direction, 0, MapCharacterNode.SHEET_ROWS - 1)
	_on_picked_callback = on_picked
	_icon_cache.clear()
	_current_sheet_tex = null
	_anim_timer = 0.0
	_anim_seq_index = 0
	if _search_edit != null:
		_search_edit.text = ""
	if _split != null:
		_split.split_offset = 0
	_sync_dir_buttons()

	# 先にダイアログを論理ビューポート比で表示してレイアウトサイズを確定させる
	popup_centered_ratio(0.78)
	_refresh_item_list(_selected_path)
	_update_preview_panel()
	set_process(true)
	_sync_after_open(gen)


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
		_update_preview_frame_only()
		if _preview_texture_rect != null:
			_preview_texture_rect.queue_redraw()
		if _sheet_texture_rect != null:
			_sheet_texture_rect.queue_redraw()


func _sync_dir_buttons() -> void:
	for dir_key in _dir_buttons.keys():
		var btn: Button = _dir_buttons[dir_key]
		if btn != null:
			btn.set_pressed_no_signal(int(dir_key) == _preview_direction)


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
		var disp := MapViewNode.format_asset_display_name(p)
		if not query.is_empty():
			if not disp.to_lower().contains(query) and not p.to_lower().contains(query):
				continue
		var idx := _filtered_entries.size()
		_filtered_entries.append({ "path": p, "label": disp })
		var icon: Texture2D = null
		if _icon_cache.has(p):
			icon = _icon_cache[p] as Texture2D
		else:
			icon = create_charachip_frame_texture(p, MapEventData.Direction.DOWN, 1)
			_icon_cache[p] = icon
		_item_list.add_item(disp, icon)
		_item_list.set_item_tooltip(idx, p)
		if p == select_path:
			sel_idx = idx

	if _filtered_entries.is_empty():
		_item_list.add_item("（該当するキャラチップがありません）")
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
	_anim_timer = 0.0
	_anim_seq_index = 0
	_update_preview_panel()


func _on_list_item_activated(idx: int) -> void:
	if idx < 0 or idx >= _filtered_entries.size():
		return
	_selected_path = str(_filtered_entries[idx]["path"])
	_emit_and_close()


func _on_confirmed() -> void:
	_emit_and_close()


func _on_closed() -> void:
	set_process(false)


func _emit_and_close() -> void:
	set_process(false)
	var chosen := _selected_path
	hide()
	charachip_selected.emit(chosen)
	if _on_picked_callback.is_valid():
		_on_picked_callback.call(chosen)


func _update_preview_panel() -> void:
	if _selected_path.is_empty():
		_current_sheet_tex = null
		_update_preview_frame_only()
		if _sheet_texture_rect != null:
			_sheet_texture_rect.texture = null
		if _info_name_label != null:
			_info_name_label.text = "(表示なし)"
			_info_name_label.tooltip_text = ""
		if _info_meta_label != null:
			_info_meta_label.text = "画像を設定しません"
		if _info_path_label != null:
			_info_path_label.text = ""
			_info_path_label.tooltip_text = ""
		return

	var full_tex := DatabaseStorage.load_texture_from_path(_selected_path)
	_current_sheet_tex = full_tex
	_update_preview_frame_only()
	if _sheet_texture_rect != null:
		_sheet_texture_rect.texture = full_tex
	if _info_name_label != null:
		var disp_name := MapViewNode.format_asset_display_name(_selected_path)
		_info_name_label.text = disp_name
		_info_name_label.tooltip_text = disp_name
	if _info_meta_label != null:
		if full_tex != null:
			var w := full_tex.get_width()
			var h := full_tex.get_height()
			var fw := int(w / MapCharacterNode.SHEET_COLS)
			var fh := int(h / MapCharacterNode.SHEET_ROWS)
			_info_meta_label.text = "全体: %dx%d / 1コマ: %dx%d" % [w, h, fw, fh]
		else:
			_info_meta_label.text = "画像を読み込めませんでした"
	if _info_path_label != null:
		_info_path_label.text = _selected_path
		_info_path_label.tooltip_text = _selected_path


func _update_preview_frame_only() -> void:
	if _preview_texture_rect == null or _preview_empty_label == null:
		return
	if _selected_path.is_empty():
		_preview_texture_rect.texture = null
		_preview_texture_rect.visible = false
		_preview_empty_label.text = "表示なし"
		_preview_empty_label.visible = true
		return

	var col: int = MapCharacterNode.STEP_SEQUENCE[_anim_seq_index] if _animate_preview else 1
	var frame_tex := create_charachip_frame_from_texture(_current_sheet_tex, _preview_direction, col)
	if frame_tex != null:
		_preview_texture_rect.texture = frame_tex
		_preview_texture_rect.visible = true
		_preview_empty_label.visible = false
	else:
		_preview_texture_rect.texture = null
		_preview_texture_rect.visible = false
		_preview_empty_label.text = "読込不可"
		_preview_empty_label.visible = true


# ============================================================================
# 静的プレビュー生成ユーティリティ（入力欄プレビュー・他エディタ共用）
# ============================================================================

## 読み込み済みキャラチップ Texture2D から指定向き・指定コマの AtlasTexture を生成する。
static func create_charachip_frame_from_texture(
		tex: Texture2D,
		direction: int = MapEventData.Direction.DOWN,
		col: int = 1) -> Texture2D:
	if tex == null:
		return null
	var tex_w := tex.get_width()
	var tex_h := tex.get_height()
	if tex_w < MapCharacterNode.SHEET_COLS or tex_h < MapCharacterNode.SHEET_ROWS:
		return tex

	var frame_w := float(tex_w) / float(MapCharacterNode.SHEET_COLS)
	var frame_h := float(tex_h) / float(MapCharacterNode.SHEET_ROWS)
	var clamped_col := clampi(col, 0, MapCharacterNode.SHEET_COLS - 1)
	var clamped_row := clampi(direction, 0, MapCharacterNode.SHEET_ROWS - 1)

	var atlas := AtlasTexture.new()
	atlas.atlas = tex
	atlas.region = Rect2(clamped_col * frame_w, clamped_row * frame_h, frame_w, frame_h)
	return atlas


## キャラチップ画像パスから指定向き・指定コマの AtlasTexture を生成する。
static func create_charachip_frame_texture(
		chip_path: String,
		direction: int = MapEventData.Direction.DOWN,
		col: int = 1) -> Texture2D:
	var trimmed := chip_path.strip_edges()
	if trimmed.is_empty():
		return null
	var tex := DatabaseStorage.load_texture_from_path(trimmed)
	return create_charachip_frame_from_texture(tex, direction, col)


## 通常タイルID (0以上) に対応するプレビュー用 AtlasTexture を生成する。
static func create_tile_preview_texture(
		tileset_data: MapTilesetData,
		tileset_texture: Texture2D,
		tile_id: int) -> Texture2D:
	if tileset_data == null or tile_id < 0:
		return null
	var tex := tileset_texture if tileset_texture != null else tileset_data.load_texture()
	if tex == null:
		return null
	var ts := maxi(2, tileset_data.tile_size)
	var cols := maxi(1, tileset_data.columns)
	var rows := tileset_data.get_row_count(tex)
	var src_col := tile_id % cols
	var src_row := tile_id / cols
	if src_row >= rows:
		return null

	var atlas := AtlasTexture.new()
	atlas.atlas = tex
	atlas.region = Rect2(src_col * ts, src_row * ts, ts, ts)
	return atlas


## 枠付きキャラチップ／タイルプレビューボックスを生成する。
## 戻り値: { "panel": PanelContainer, "texture_rect": TextureRect, "empty_label": Label }
static func create_preview_box(
		box_size: Vector2 = Vector2(56, 56),
		clickable: bool = false,
		on_click: Callable = Callable()) -> Dictionary:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = box_size
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.11, 0.14, 0.21, 1.0)
	sb.border_color = Color(0.42, 0.56, 0.78, 0.9)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	panel.add_theme_stylebox_override("panel", sb)

	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 4)
	pad.add_theme_constant_override("margin_top", 4)
	pad.add_theme_constant_override("margin_right", 4)
	pad.add_theme_constant_override("margin_bottom", 4)
	pad.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.add_child(pad)

	var tex_rect := TextureRect.new()
	tex_rect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tex_rect.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tex_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(tex_rect)

	var empty_lbl := Label.new()
	empty_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	empty_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	empty_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	empty_lbl.text = "なし"
	empty_lbl.add_theme_font_size_override("font_size", 11)
	empty_lbl.modulate = Color(0.62, 0.68, 0.78)
	empty_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(empty_lbl)

	if clickable and on_click.is_valid():
		attach_preview_click(panel, on_click)

	return {
		"panel": panel,
		"texture_rect": tex_rect,
		"empty_label": empty_lbl,
	}


## プレビューパネルにクリック時のコールバックを後から接続する。
static func attach_preview_click(panel: PanelContainer, on_click: Callable) -> void:
	if panel == null or not on_click.is_valid():
		return
	panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	panel.tooltip_text = "クリックしてキャラチップ選択ウィンドウを開きます"
	panel.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			on_click.call()
	)
