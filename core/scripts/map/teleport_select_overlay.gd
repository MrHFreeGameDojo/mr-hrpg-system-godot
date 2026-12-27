extends Control
class_name TeleportSelectOverlay

## テレポート先選択画面の共通オーバーレイUI。
## 登録された位置設定からテレポート先を選択して確定すると黒暗転移動用シグナルを発火する。
## キャンセルした場合は何もせず閉じる（スキルコストは支払わない）。

signal location_confirmed(location: LocationData)
signal cancelled()

var _locations: Array[LocationData] = []
var _selected_idx: int = -1
var _panel: PanelContainer = null
var _list_box: VBoxContainer = null
var _preview_rect: TextureRect = null
var _preview_caption: Label = null
var _info_label: Label = null
var _confirm_btn: Button = null
var _cancel_btn: Button = null
var _item_buttons: Array[Button] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()


func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.0, 0.0, 0.0, 0.62)
	add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(760, 440)
	WindowSkinHelper.apply_window_style(_panel, 14.0, 14.0, 14.0, 14.0)
	center.add_child(_panel)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 10)
	_panel.add_child(root_vb)

	var title := Label.new()
	title.text = "テレポート先を選択"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(0.82, 0.92, 1.0))
	root_vb.add_child(title)
	root_vb.add_child(HSeparator.new())

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14)
	root_vb.add_child(body)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(300, 280)
	body.add_child(scroll)

	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 6)
	scroll.add_child(_list_box)

	var preview_vb := VBoxContainer.new()
	preview_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_vb.custom_minimum_size = Vector2(380, 280)
	preview_vb.add_theme_constant_override("separation", 8)
	body.add_child(preview_vb)

	var preview_frame := PanelContainer.new()
	preview_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview_frame.custom_minimum_size = Vector2(360, 220)
	WindowSkinHelper.apply_window_style(preview_frame, 6.0, 6.0, 6.0, 6.0)
	preview_vb.add_child(preview_frame)

	_preview_rect = TextureRect.new()
	_preview_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_preview_rect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_preview_rect.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview_frame.add_child(_preview_rect)

	_preview_caption = Label.new()
	_preview_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preview_caption.add_theme_font_size_override("font_size", 13)
	_preview_caption.modulate = Color(0.78, 0.85, 0.94)
	preview_vb.add_child(_preview_caption)

	_info_label = Label.new()
	_info_label.add_theme_font_size_override("font_size", 13)
	_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	preview_vb.add_child(_info_label)

	root_vb.add_child(HSeparator.new())

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_END
	btn_row.add_theme_constant_override("separation", 10)
	root_vb.add_child(btn_row)

	_cancel_btn = Button.new()
	_cancel_btn.name = "TeleportCancelButton"
	_cancel_btn.text = "キャンセル"
	_cancel_btn.custom_minimum_size = Vector2(130, 38)
	WindowSkinHelper.apply_runtime_button_style(_cancel_btn, false, false, 8.0, 4.0, 8.0, 4.0)
	_cancel_btn.pressed.connect(cancel_selection)
	btn_row.add_child(_cancel_btn)

	_confirm_btn = Button.new()
	_confirm_btn.name = "TeleportConfirmButton"
	_confirm_btn.text = "テレポートする"
	_confirm_btn.custom_minimum_size = Vector2(160, 38)
	WindowSkinHelper.apply_runtime_button_style(_confirm_btn, true, false, 8.0, 4.0, 8.0, 4.0)
	_confirm_btn.pressed.connect(confirm_selection)
	btn_row.add_child(_confirm_btn)


func open_with_locations(locations: Array[LocationData]) -> void:
	_locations = locations.duplicate()
	_selected_idx = 0 if not _locations.is_empty() else -1
	_item_buttons.clear()
	if _list_box != null:
		for ch in _list_box.get_children():
			ch.queue_free()
		if _locations.is_empty():
			var empty_lbl := Label.new()
			empty_lbl.text = "（移動可能なテレポート先がありません）"
			empty_lbl.modulate = Color(0.85, 0.72, 0.72)
			_list_box.add_child(empty_lbl)
		else:
			for i in range(_locations.size()):
				var loc := _locations[i]
				var b := Button.new()
				b.text = loc.display_name if (loc != null and not loc.display_name.is_empty()) else (loc.location_id if loc != null else "")
				b.custom_minimum_size = Vector2(0, 38)
				b.alignment = HORIZONTAL_ALIGNMENT_LEFT
				var idx := i
				b.pressed.connect(func() -> void:
					_select_index(idx)
				)
				_list_box.add_child(b)
				_item_buttons.append(b)
	_update_preview()
	visible = true
	if _selected_idx >= 0 and _selected_idx < _item_buttons.size():
		_item_buttons[_selected_idx].grab_focus()
	elif _cancel_btn != null:
		_cancel_btn.grab_focus()


func _select_index(idx: int) -> void:
	if idx < 0 or idx >= _locations.size():
		return
	_selected_idx = idx
	_update_preview()


func _update_preview() -> void:
	if _confirm_btn != null:
		_confirm_btn.disabled = (_selected_idx < 0 or _selected_idx >= _locations.size())
	if _preview_rect != null:
		_preview_rect.texture = null
	if _selected_idx < 0 or _selected_idx >= _locations.size():
		if _preview_caption != null:
			_preview_caption.text = "イメージ画像なし"
		if _info_label != null:
			_info_label.text = ""
		return
	var loc := _locations[_selected_idx]
	if loc == null:
		return
	for i in range(_item_buttons.size()):
		WindowSkinHelper.apply_runtime_button_style(_item_buttons[i], i == _selected_idx, false, 8.0, 4.0, 8.0, 4.0)
	if _info_label != null:
		_info_label.text = "行き先: %s  (Map: %s / X:%d, Y:%d)" % [loc.display_name, loc.map_id, loc.pos_x, loc.pos_y]
	var tex := _load_picture_texture(loc.picture_image_path)
	if tex != null and _preview_rect != null:
		_preview_rect.texture = tex
		if _preview_caption != null:
			_preview_caption.text = loc.picture_image_path.get_file()
	elif _preview_caption != null:
		_preview_caption.text = "（イメージ画像なし）"


func _load_picture_texture(path: String) -> Texture2D:
	var clean := path.strip_edges()
	if clean.is_empty():
		return null
	if clean.begins_with("res://") and ResourceLoader.exists(clean):
		var res := ResourceLoader.load(clean)
		if res is Texture2D:
			return res as Texture2D
	if FileAccess.file_exists(clean):
		var img := Image.load_from_file(clean)
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return null


func confirm_selection() -> void:
	if not visible or _selected_idx < 0 or _selected_idx >= _locations.size():
		return
	var picked := _locations[_selected_idx]
	visible = false
	AudioManager.play_system_ok()
	location_confirmed.emit(picked)


func cancel_selection() -> void:
	if not visible:
		return
	visible = false
	AudioManager.play_system_cancel()
	cancelled.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if GameOptionsManager.is_cancel_pressed_event(event, false):
		cancel_selection()
		var vp := get_viewport()
		if vp != null:
			vp.set_input_as_handled()
