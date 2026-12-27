extends Control
class_name EncyclopediaOverlay

## エネミー図鑑・アイテム図鑑の共通オーバーレイUI。
## モード "enemy" / "item" で表示内容を切り替える。

signal closed()

var _mode: String = "enemy"
var _session: MapRuntimeSession = null
var _category_filter_tag: String = "" # "" = すべて
var _entries: Array[Dictionary] = []
var _filtered_entries: Array[Dictionary] = []
var _selected_idx: int = -1

var _title_label: Label = null
var _completion_label: Label = null
var _category_row: HBoxContainer = null
var _category_opt: OptionButton = null
var _list_box: VBoxContainer = null
var _item_buttons: Array[Button] = []
var _detail_name_label: Label = null
var _detail_meta_label: Label = null
var _detail_desc_label: Label = null
var _detail_icon_rect: TextureRect = null
var _close_btn: Button = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()


func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.0, 0.0, 0.0, 0.68)
	add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(920, 540)
	WindowSkinHelper.apply_window_style(panel, 14.0, 14.0, 14.0, 14.0)
	center.add_child(panel)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 10)
	panel.add_child(root_vb)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	root_vb.add_child(header)

	_title_label = Label.new()
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.add_theme_font_size_override("font_size", 22)
	_title_label.add_theme_color_override("font_color", Color(0.84, 0.93, 1.0))
	header.add_child(_title_label)

	_completion_label = Label.new()
	_completion_label.add_theme_font_size_override("font_size", 16)
	_completion_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56))
	header.add_child(_completion_label)

	_category_row = HBoxContainer.new()
	_category_row.add_theme_constant_override("separation", 8)
	root_vb.add_child(_category_row)
	var cat_lbl := Label.new()
	cat_lbl.text = "分類:"
	_category_row.add_child(cat_lbl)
	_category_opt = OptionButton.new()
	_category_opt.custom_minimum_size = Vector2(220, 32)
	_category_opt.item_selected.connect(func(sel: int) -> void:
		_category_filter_tag = str(_category_opt.get_item_metadata(sel))
		_apply_filter_and_rebuild_list()
	)
	_category_row.add_child(_category_opt)

	root_vb.add_child(HSeparator.new())

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 16)
	root_vb.add_child(body)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(320, 360)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(scroll)

	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 5)
	scroll.add_child(_list_box)

	var detail_panel := PanelContainer.new()
	detail_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	WindowSkinHelper.apply_window_style(detail_panel, 12.0, 12.0, 12.0, 12.0)
	body.add_child(detail_panel)

	var detail_vb := VBoxContainer.new()
	detail_vb.add_theme_constant_override("separation", 10)
	detail_panel.add_child(detail_vb)

	_detail_name_label = Label.new()
	_detail_name_label.add_theme_font_size_override("font_size", 20)
	_detail_name_label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.72))
	detail_vb.add_child(_detail_name_label)

	_detail_icon_rect = TextureRect.new()
	_detail_icon_rect.custom_minimum_size = Vector2(180, 140)
	_detail_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_detail_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	detail_vb.add_child(_detail_icon_rect)

	_detail_meta_label = Label.new()
	_detail_meta_label.add_theme_font_size_override("font_size", 14)
	_detail_meta_label.modulate = Color(0.80, 0.89, 1.0)
	_detail_meta_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_vb.add_child(_detail_meta_label)

	_detail_desc_label = Label.new()
	_detail_desc_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_desc_label.add_theme_font_size_override("font_size", 14)
	_detail_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_vb.add_child(_detail_desc_label)

	root_vb.add_child(HSeparator.new())

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	root_vb.add_child(footer)

	_close_btn = Button.new()
	_close_btn.name = "EncyclopediaCloseButton"
	_close_btn.text = "閉じる (Esc)"
	_close_btn.custom_minimum_size = Vector2(140, 38)
	WindowSkinHelper.apply_runtime_button_style(_close_btn, false, false, 8.0, 4.0, 8.0, 4.0)
	_close_btn.pressed.connect(close_overlay)
	footer.add_child(_close_btn)


func open_enemy_encyclopedia(session: MapRuntimeSession) -> void:
	_open("enemy", session)


func open_item_encyclopedia(session: MapRuntimeSession) -> void:
	_open("item", session)


func _open(mode: String, session: MapRuntimeSession) -> void:
	_mode = mode
	_session = session
	_category_filter_tag = ""
	if _title_label != null:
		_title_label.text = "エネミー図鑑" if _mode == "enemy" else "アイテム図鑑"
	if _session == null:
		_entries.clear()
	elif _mode == "enemy":
		_entries = _session.get_enemy_encyclopedia_entries()
	else:
		_entries = _session.get_item_encyclopedia_entries()

	# 完成率表示（システム設定 ON 時のみ表示）
	var show_rate := (_session != null and _session.system_db != null and bool(_session.system_db.encyclopedia_show_completion_rate))
	if _completion_label != null:
		_completion_label.visible = show_rate
		if show_rate:
			var comp := _session.get_enemy_encyclopedia_completion() if _mode == "enemy" else _session.get_item_encyclopedia_completion()
			_completion_label.text = "完成率: %.1f%% (%d / %d)" % [float(comp.get("rate", 0.0)) * 100.0, int(comp.get("registered", 0)), int(comp.get("total", 0))]

	# エネミー図鑑のみ分類フィルタを構築（分類タグ名で同一分類を識別、表示は分類表示名）
	if _category_row != null and _category_opt != null:
		_category_opt.clear()
		if _mode == "enemy":
			var tag_to_label := {}
			for e: Dictionary in _entries:
				var ctag := str(e.get("category_tag", "")).strip_edges()
				if ctag.is_empty():
					continue
				if not tag_to_label.has(ctag):
					var cname := str(e.get("category_display_name", "")).strip_edges()
					tag_to_label[ctag] = cname if not cname.is_empty() else ctag
			_category_row.visible = not tag_to_label.is_empty()
			_category_opt.add_item("すべて", 0)
			_category_opt.set_item_metadata(0, "")
			var idx := 1
			for tag_k in tag_to_label.keys():
				_category_opt.add_item(str(tag_to_label[tag_k]), idx)
				_category_opt.set_item_metadata(idx, str(tag_k))
				idx += 1
			_category_opt.selected = 0
		else:
			_category_row.visible = false

	_apply_filter_and_rebuild_list()
	visible = true
	if not _item_buttons.is_empty():
		_item_buttons[0].grab_focus()
	elif _close_btn != null:
		_close_btn.grab_focus()


func _apply_filter_and_rebuild_list() -> void:
	_filtered_entries.clear()
	for e: Dictionary in _entries:
		if _mode == "enemy" and not _category_filter_tag.is_empty():
			if str(e.get("category_tag", "")).strip_edges() != _category_filter_tag:
				continue
		_filtered_entries.append(e)

	_item_buttons.clear()
	if _list_box != null:
		for ch in _list_box.get_children():
			ch.queue_free()
		for i in range(_filtered_entries.size()):
			var entry: Dictionary = _filtered_entries[i]
			var reg := bool(entry.get("registered", false))
			var b := Button.new()
			b.text = "%03d: %s" % [i + 1, str(entry.get("display_name", "")) if reg else "？？？？"]
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.custom_minimum_size = Vector2(0, 34)
			var idx := i
			b.pressed.connect(func() -> void:
				_select_index(idx)
			)
			_list_box.add_child(b)
			_item_buttons.append(b)
	_selected_idx = 0 if not _filtered_entries.is_empty() else -1
	_update_detail()


func _select_index(idx: int) -> void:
	if idx < 0 or idx >= _filtered_entries.size():
		return
	_selected_idx = idx
	_update_detail()


func _update_detail() -> void:
	if _detail_icon_rect != null:
		_detail_icon_rect.texture = null
	if _selected_idx < 0 or _selected_idx >= _filtered_entries.size():
		if _detail_name_label != null:
			_detail_name_label.text = ""
		if _detail_meta_label != null:
			_detail_meta_label.text = ""
		if _detail_desc_label != null:
			_detail_desc_label.text = "（登録項目がありません）"
		return
	for i in range(_item_buttons.size()):
		WindowSkinHelper.apply_runtime_button_style(_item_buttons[i], i == _selected_idx, false, 8.0, 4.0, 8.0, 4.0)
	var e: Dictionary = _filtered_entries[_selected_idx]
	var reg := bool(e.get("registered", false))
	if not reg:
		if _detail_name_label != null:
			_detail_name_label.text = "？？？？"
		if _detail_meta_label != null:
			_detail_meta_label.text = "未登録"
		if _detail_desc_label != null:
			_detail_desc_label.text = "まだ記録されていません。"
		return
	if _detail_name_label != null:
		_detail_name_label.text = str(e.get("display_name", ""))
	if _detail_meta_label != null:
		_detail_meta_label.text = str(e.get("meta_text", ""))
	if _detail_desc_label != null:
		var desc := str(e.get("description", ""))
		_detail_desc_label.text = desc if not desc.is_empty() else "（説明なし）"
	if _detail_icon_rect != null:
		var tex: Texture2D = e.get("texture", null) as Texture2D
		_detail_icon_rect.texture = tex


func close_overlay() -> void:
	if not visible:
		return
	visible = false
	AudioManager.play_system_cancel()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if GameOptionsManager.is_cancel_pressed_event(event, false):
		close_overlay()
		var vp := get_viewport()
		if vp != null:
			vp.set_input_as_handled()
