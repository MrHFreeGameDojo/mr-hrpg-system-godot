extends Control
class_name StaffRollOverlay

## スタッフロールデータベース (StaffRollData) の内容をスクロール再生するオーバーレイ UI。
## DB設定の表示終了後、同梱のライセンスファイル（MrHRPGSystem / M+ FONTS / Godot MIT）も続けてスクロール表示する。
## URL を含む全項目は純粋なテキスト（Label）として描画され、クリック・タップしても外部ブラウザ等は開かない。

const LICENSE_SCROLL_ENTRIES: Array = [
	{
		"title": "license_MrH/MrHRPGSystem_Credit.txt",
		"path": "res://resources/license_MrH/MrHRPGSystem_Credit.txt",
	},
	{
		"title": "license_MrH/Effekseer_LICENSE.txt",
		"path": "res://resources/license_MrH/Effekseer_LICENSE.txt",
	},
	{
		"title": "license_MrH/Mplus_OFL.txt",
		"path": "res://resources/license_MrH/Mplus_OFL.txt",
	},
	{
		"title": "license/MIT_License.txt",
		"path": "res://resources/license/MIT_License.txt",
	},
]

enum SkipMode {
	FORBID = 0,          ## スキップ禁止
	FAST_FORWARD = 1,    ## 早送り（決定キー / クリック長押し中に倍率加速）
	FADE_OUT_SKIP = 2,   ## ゆっくり消えてスキップ
}

signal staff_roll_finished()

var _active: bool = false
var _speed: float = 52.0
var _skip_mode: int = SkipMode.FAST_FORWARD
var _fast_forward_rate: float = 2.5
var _pointer_held: bool = false
var _fading_out: bool = false
var _fade_alpha: float = 1.0
var _scroll_y: float = 0.0
var _scroll_ready: bool = false

var _bg_rect: ColorRect = null
var _clip_area: Control = null
var _content_box: VBoxContainer = null
var _hint_label: Label = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()


func _build_ui() -> void:
	_bg_rect = ColorRect.new()
	_bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg_rect.color = Color(0.02, 0.02, 0.05, 0.96)
	_bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg_rect)

	_clip_area = Control.new()
	_clip_area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_clip_area.offset_left = 100.0
	_clip_area.offset_top = 40.0
	_clip_area.offset_right = -100.0
	_clip_area.offset_bottom = -56.0
	_clip_area.clip_contents = true
	_clip_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_clip_area)

	_content_box = VBoxContainer.new()
	_content_box.anchor_left = 0.0
	_content_box.anchor_right = 1.0
	_content_box.offset_left = 0.0
	_content_box.offset_right = 0.0
	_content_box.add_theme_constant_override("separation", 14)
	_content_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clip_area.add_child(_content_box)

	_hint_label = Label.new()
	_hint_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_hint_label.offset_left = 24.0
	_hint_label.offset_top = -38.0
	_hint_label.offset_right = -24.0
	_hint_label.offset_bottom = -10.0
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint_label.add_theme_font_size_override("font_size", 13)
	_hint_label.modulate = Color(0.68, 0.76, 0.88, 0.85)
	_hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hint_label)


func is_active() -> bool:
	return _active


func play_staff_roll(
		data: StaffRollData,
		speed: float = 52.0,
		skip_mode: int = SkipMode.FAST_FORWARD,
		fast_forward_rate: float = 2.5) -> void:
	_speed = maxf(8.0, speed)
	_skip_mode = clampi(skip_mode, SkipMode.FORBID, SkipMode.FADE_OUT_SKIP)
	_fast_forward_rate = maxf(1.0, fast_forward_rate)
	_pointer_held = false
	_fading_out = false
	_fade_alpha = 1.0
	_scroll_ready = false
	_scroll_y = 0.0
	modulate = Color(1.0, 1.0, 1.0, 1.0)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_rebuild_credit_nodes(data)

	match _skip_mode:
		SkipMode.FORBID:
			_hint_label.text = ""
			_hint_label.visible = false
		SkipMode.FAST_FORWARD:
			_hint_label.text = "決定キー / クリック長押しで早送り (x%.1f)" % _fast_forward_rate
			_hint_label.visible = true
		SkipMode.FADE_OUT_SKIP:
			_hint_label.text = "決定キー / Esc / クリックでスキップ"
			_hint_label.visible = true

	_active = true
	_content_box.position = Vector2(0.0, 99999.0)
	visible = true
	# 1フレーム目でクリップ領域の幅、2フレーム目で折り返し済み Label 群の高さを確定させる
	await get_tree().process_frame
	if not _active:
		return
	await get_tree().process_frame
	if not _active:
		return
	var clip_h := _clip_area.size.y
	if clip_h <= 0.0:
		clip_h = maxf(240.0, size.y - 96.0)
	_scroll_y = clip_h + 24.0
	_content_box.position = Vector2(0.0, _scroll_y)
	_scroll_ready = true


func _rebuild_credit_nodes(data: StaffRollData) -> void:
	for ch in _content_box.get_children():
		_content_box.remove_child(ch)
		ch.queue_free()
	_content_box.anchor_left = 0.0
	_content_box.anchor_right = 1.0
	_content_box.offset_left = 0.0
	_content_box.offset_right = 0.0
	_content_box.size.y = 0.0

	if data == null:
		var fallback := Label.new()
		fallback.text = "STAFF ROLL"
		fallback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		fallback.add_theme_font_size_override("font_size", 32)
		fallback.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_content_box.add_child(fallback)
		_append_license_nodes()
		return

	var main_title := Label.new()
	main_title.text = data.display_name if not data.display_name.strip_edges().is_empty() else "STAFF ROLL"
	main_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main_title.add_theme_font_size_override("font_size", 34)
	main_title.add_theme_color_override("font_color", Color(1.0, 0.92, 0.65))
	main_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	main_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content_box.add_child(main_title)

	var top_sp := Control.new()
	top_sp.custom_minimum_size = Vector2(0, 28)
	top_sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content_box.add_child(top_sp)

	for sec: StaffRollSectionData in data.sections:
		if sec == null:
			continue
		var sec_lbl := Label.new()
		sec_lbl.text = "— %s —" % sec.section_title
		sec_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sec_lbl.add_theme_font_size_override("font_size", 24)
		sec_lbl.add_theme_color_override("font_color", Color(0.65, 0.88, 1.0))
		sec_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sec_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_content_box.add_child(sec_lbl)

		for it: StaffRollItemData in sec.items:
			if it == null:
				continue
			var item_vb := VBoxContainer.new()
			item_vb.add_theme_constant_override("separation", 3)
			item_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_content_box.add_child(item_vb)

			var header_parts: PackedStringArray = PackedStringArray()
			if not it.site_name.strip_edges().is_empty():
				header_parts.push_back(it.site_name.strip_edges())
			if not it.person_name.strip_edges().is_empty():
				header_parts.push_back(it.person_name.strip_edges())
			if not header_parts.is_empty():
				var h_lbl := Label.new()
				h_lbl.text = " / ".join(header_parts)
				h_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				h_lbl.add_theme_font_size_override("font_size", 20)
				h_lbl.add_theme_color_override("font_color", Color(0.96, 0.97, 1.0))
				h_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				h_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
				item_vb.add_child(h_lbl)

			# URL は純粋なテキスト表示のみ（Label + MOUSE_FILTER_IGNORE のため一切リンク反応しない）
			if not it.url.strip_edges().is_empty():
				var url_lbl := Label.new()
				url_lbl.text = it.url.strip_edges()
				url_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				url_lbl.add_theme_font_size_override("font_size", 14)
				url_lbl.add_theme_color_override("font_color", Color(0.70, 0.78, 0.88))
				url_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				url_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
				item_vb.add_child(url_lbl)

			# 備考（複数行改行対応）
			if not it.notes.strip_edges().is_empty():
				var notes_lbl := Label.new()
				notes_lbl.text = it.notes
				notes_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				notes_lbl.add_theme_font_size_override("font_size", 15)
				notes_lbl.add_theme_color_override("font_color", Color(0.84, 0.88, 0.94))
				notes_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				notes_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
				item_vb.add_child(notes_lbl)

			var item_sp := Control.new()
			item_sp.custom_minimum_size = Vector2(0, 12)
			item_sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_content_box.add_child(item_sp)

		var sec_sp := Control.new()
		sec_sp.custom_minimum_size = Vector2(0, 26)
		sec_sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_content_box.add_child(sec_sp)

	_append_license_nodes()


func _load_license_text(path: String) -> String:
	if not FileAccess.file_exists(path):
		push_warning("StaffRollOverlay: ライセンスファイルが見つかりません: %s" % path)
		return "(ライセンスファイルが見つかりません: %s)" % path
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		var err := FileAccess.get_open_error()
		push_warning("StaffRollOverlay: ライセンスファイルを開けませんでした: %s (error=%d)" % [path, err])
		return "(ライセンスファイルを開けませんでした: %s (error=%d))" % [path, err]
	var text := f.get_as_text()
	f.close()
	var normalized := text.replace("\r\n", "\n").replace("\r", "\n").strip_edges()
	if normalized.is_empty():
		push_warning("StaffRollOverlay: ライセンスファイルが空です: %s" % path)
		return "(ライセンスファイルが空です: %s)" % path
	return normalized


func _append_license_nodes() -> void:
	var loaded_entries: Array[Dictionary] = []
	for entry: Dictionary in LICENSE_SCROLL_ENTRIES:
		var path := str(entry.get("path", ""))
		var body := _load_license_text(path)
		if body.is_empty():
			continue
		loaded_entries.append({
			"title": str(entry.get("title", path.get_file())),
			"body": body,
		})

	if loaded_entries.is_empty():
		return

	var pre_sp := Control.new()
	pre_sp.custom_minimum_size = Vector2(0, 48)
	pre_sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content_box.add_child(pre_sp)

	var header_lbl := Label.new()
	header_lbl.text = "— LICENSES —"
	header_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header_lbl.add_theme_font_size_override("font_size", 24)
	header_lbl.add_theme_color_override("font_color", Color(0.65, 0.88, 1.0))
	header_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	header_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content_box.add_child(header_lbl)

	var header_sp := Control.new()
	header_sp.custom_minimum_size = Vector2(0, 12)
	header_sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content_box.add_child(header_sp)

	for item: Dictionary in loaded_entries:
		var title_lbl := Label.new()
		title_lbl.text = str(item.get("title", ""))
		title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title_lbl.add_theme_font_size_override("font_size", 18)
		title_lbl.add_theme_color_override("font_color", Color(0.96, 0.97, 1.0))
		title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_content_box.add_child(title_lbl)

		var body_margin := MarginContainer.new()
		body_margin.add_theme_constant_override("margin_left", 24)
		body_margin.add_theme_constant_override("margin_right", 24)
		body_margin.add_theme_constant_override("margin_top", 4)
		body_margin.add_theme_constant_override("margin_bottom", 8)
		body_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_content_box.add_child(body_margin)

		# ライセンス本文も純粋な Label + MOUSE_FILTER_IGNORE とし、本文中の URL には一切リンク反応しない
		var body_lbl := Label.new()
		body_lbl.text = str(item.get("body", ""))
		body_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		body_lbl.add_theme_font_size_override("font_size", 14)
		body_lbl.add_theme_color_override("font_color", Color(0.84, 0.88, 0.94))
		body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		body_margin.add_child(body_lbl)

		var lic_sp := Control.new()
		lic_sp.custom_minimum_size = Vector2(0, 36)
		lic_sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_content_box.add_child(lic_sp)


func _finish_immediately() -> void:
	if not _active:
		return
	_active = false
	_scroll_ready = false
	_fading_out = false
	_pointer_held = false
	visible = false
	modulate = Color(1.0, 1.0, 1.0, 1.0)
	staff_roll_finished.emit()


func _begin_fade_out_skip() -> void:
	if not _active or _skip_mode != SkipMode.FADE_OUT_SKIP or _fading_out:
		return
	_fading_out = true


func _process(delta: float) -> void:
	if not _active:
		return
	if _fading_out:
		_fade_alpha -= delta * 1.65
		if _fade_alpha <= 0.0:
			_finish_immediately()
		else:
			modulate = Color(1.0, 1.0, 1.0, _fade_alpha)
		return
	if not _scroll_ready:
		return

	var mult := 1.0
	if _skip_mode == SkipMode.FAST_FORWARD:
		var held := _pointer_held or Input.is_action_pressed(&"ui_accept")
		if held:
			mult = _fast_forward_rate

	_scroll_y -= _speed * mult * delta
	_content_box.position = Vector2(0.0, _scroll_y)

	var content_h := maxf(_content_box.size.y, _content_box.get_combined_minimum_size().y)
	if _scroll_y + content_h < -32.0:
		_finish_immediately()


func _gui_input(event: InputEvent) -> void:
	if not _active:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if _skip_mode == SkipMode.FAST_FORWARD:
			_pointer_held = event.pressed
		elif _skip_mode == SkipMode.FADE_OUT_SKIP and event.pressed:
			_begin_fade_out_skip()


func _unhandled_input(event: InputEvent) -> void:
	if not _active:
		return
	if _skip_mode == SkipMode.FADE_OUT_SKIP:
		if GameOptionsManager.is_accept_pressed_event(event, false) or GameOptionsManager.is_cancel_pressed_event(event, false):
			var vp := get_viewport()
			if vp != null:
				vp.set_input_as_handled()
			_begin_fade_out_skip()
