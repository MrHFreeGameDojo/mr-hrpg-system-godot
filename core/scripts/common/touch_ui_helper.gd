extends RefCounted
class_name TouchUiHelper

## Android / タッチ操作環境向けのスクロールバー・タブ・上下スクロールボタン調整ヘルパー。
## PC環境の見栄えを崩さず、タッチ操作環境では指で確実に操作・ドラッグできる太さ／大きさを適用する。

const TOUCH_SCROLLBAR_THICKNESS := 22
const TOUCH_TAB_MIN_HEIGHT := 42
const TOUCH_TAB_H_PADDING := 12
const TOUCH_TAB_V_PADDING := 6
const TOUCH_SCROLL_BUTTON_WIDTH := 34
const TOUCH_SCROLL_BUTTON_HEIGHT := 32
const TOUCH_SCROLL_DEADZONE := 18
const TOUCH_TAB_ARROW_WIDTH := 46
const TOUCH_TAB_ARROW_HEIGHT := 40

const DESKTOP_SCROLL_BUTTON_WIDTH := 36
const DESKTOP_SCROLL_BUTTON_HEIGHT := 30
const DESKTOP_TAB_ARROW_WIDTH := 34
const DESKTOP_TAB_ARROW_HEIGHT := 28

# 自動テスト用オーバーライド（null = 実環境判定）
static var _test_android_override: Variant = null
static var _test_touch_override: Variant = null
static var _tab_arrow_icon_cache: Dictionary = {}


static func set_test_overrides(android_override: Variant = null, touch_override: Variant = null) -> void:
	_test_android_override = android_override
	_test_touch_override = touch_override


static func clear_test_overrides() -> void:
	_test_android_override = null
	_test_touch_override = null


static func is_android_environment() -> bool:
	if _test_android_override != null:
		return bool(_test_android_override)
	return OS.has_feature("android") or OS.get_name() == "Android"


static func is_touch_environment() -> bool:
	if _test_touch_override != null:
		return bool(_test_touch_override)
	return is_android_environment() or DisplayServer.is_touchscreen_available()


static func create_touch_scrollbar_theme(base_theme: Theme = null, thickness: int = TOUCH_SCROLLBAR_THICKNESS) -> Theme:
	var th: Theme = base_theme.duplicate() as Theme if base_theme != null else Theme.new()
	var w := float(maxi(16, thickness))
	var half_pad := w * 0.5

	var v_track := _make_track_stylebox(half_pad, 2.0, Color(0.09, 0.12, 0.18, 0.65))
	var h_track := _make_track_stylebox(2.0, half_pad, Color(0.09, 0.12, 0.18, 0.65))

	var v_grab := _make_grabber_stylebox(half_pad, 4.0, Color(0.45, 0.60, 0.84, 0.92))
	var v_grab_hi := _make_grabber_stylebox(half_pad, 4.0, Color(0.60, 0.76, 0.96, 0.98))
	var v_grab_press := _make_grabber_stylebox(half_pad, 4.0, Color(0.32, 0.70, 1.0, 1.0))

	var h_grab := _make_grabber_stylebox(4.0, half_pad, Color(0.45, 0.60, 0.84, 0.92))
	var h_grab_hi := _make_grabber_stylebox(4.0, half_pad, Color(0.60, 0.76, 0.96, 0.98))
	var h_grab_press := _make_grabber_stylebox(4.0, half_pad, Color(0.32, 0.70, 1.0, 1.0))

	var empty_arrow := StyleBoxEmpty.new()

	for type_name: String in ["VScrollBar"]:
		th.set_stylebox("scroll", type_name, v_track)
		th.set_stylebox("scroll_focus", type_name, v_track)
		th.set_stylebox("grabber", type_name, v_grab)
		th.set_stylebox("grabber_highlight", type_name, v_grab_hi)
		th.set_stylebox("grabber_pressed", type_name, v_grab_press)
		th.set_stylebox("increment", type_name, empty_arrow)
		th.set_stylebox("decrement", type_name, empty_arrow)

	for type_name: String in ["HScrollBar"]:
		th.set_stylebox("scroll", type_name, h_track)
		th.set_stylebox("scroll_focus", type_name, h_track)
		th.set_stylebox("grabber", type_name, h_grab)
		th.set_stylebox("grabber_highlight", type_name, h_grab_hi)
		th.set_stylebox("grabber_pressed", type_name, h_grab_press)
		th.set_stylebox("increment", type_name, empty_arrow)
		th.set_stylebox("decrement", type_name, empty_arrow)

	return th


static func apply_scrollbar_theme(target: Control, force_touch_size: bool = false, thickness: int = TOUCH_SCROLLBAR_THICKNESS) -> bool:
	if target == null or not is_instance_valid(target):
		return false
	if not force_touch_size and not is_touch_environment():
		return false
	target.theme = create_touch_scrollbar_theme(target.theme, thickness)
	return true


static func apply_tab_container_touch_style(tabs: TabContainer, force_touch_size: bool = false) -> bool:
	if tabs == null or not is_instance_valid(tabs):
		return false
	if not force_touch_size and not is_touch_environment():
		return false

	var th: Theme = tabs.theme.duplicate() as Theme if tabs.theme != null else Theme.new()
	var tab_bar := tabs.get_tab_bar()
	var pad_h := TOUCH_TAB_H_PADDING
	var pad_v := TOUCH_TAB_V_PADDING

	var st_unselected := _make_tab_stylebox(pad_h, pad_v, Color(0.14, 0.18, 0.25, 0.96), Color(0.30, 0.38, 0.50, 0.85))
	var st_hovered := _make_tab_stylebox(pad_h, pad_v, Color(0.20, 0.26, 0.36, 0.98), Color(0.45, 0.58, 0.78, 0.95))
	var st_selected := _make_tab_stylebox(pad_h, pad_v, Color(0.24, 0.35, 0.52, 1.0), Color(0.58, 0.76, 1.0, 1.0))

	for type_name: String in ["TabContainer", "TabBar"]:
		th.set_stylebox("tab_unselected", type_name, st_unselected)
		th.set_stylebox("tab_hovered", type_name, st_hovered)
		th.set_stylebox("tab_selected", type_name, st_selected)
		th.set_font_size("font_size", type_name, 15)
		th.set_constant("h_separation", type_name, 6)
		th.set_constant("side_margin", type_name, 6)

	_apply_tab_arrow_icons_to_theme(th, TOUCH_TAB_ARROW_WIDTH, TOUCH_TAB_ARROW_HEIGHT)
	tabs.theme = th
	if tab_bar != null:
		tab_bar.custom_minimum_size = Vector2(0, TOUCH_TAB_MIN_HEIGHT)
	return true


static func apply_tab_scroll_arrow_icons(tabs: TabContainer, force_touch_size: bool = false) -> bool:
	if tabs == null or not is_instance_valid(tabs):
		return false
	var use_touch: bool = force_touch_size or is_touch_environment()
	var arrow_w: int = TOUCH_TAB_ARROW_WIDTH if use_touch else DESKTOP_TAB_ARROW_WIDTH
	var arrow_h: int = TOUCH_TAB_ARROW_HEIGHT if use_touch else DESKTOP_TAB_ARROW_HEIGHT
	var th: Theme = tabs.theme.duplicate() as Theme if tabs.theme != null else Theme.new()
	_apply_tab_arrow_icons_to_theme(th, arrow_w, arrow_h)
	tabs.theme = th
	var tab_bar := tabs.get_tab_bar()
	if tab_bar != null:
		var min_h: float = float(TOUCH_TAB_MIN_HEIGHT) if use_touch else float(arrow_h + 4)
		if tab_bar.custom_minimum_size.y < min_h:
			tab_bar.custom_minimum_size = Vector2(tab_bar.custom_minimum_size.x, min_h)
	return true


static func _apply_tab_arrow_icons_to_theme(th: Theme, width: int, height: int) -> void:
	var dec_normal := _get_or_create_tab_arrow_icon(width, height, false, "normal")
	var dec_hi := _get_or_create_tab_arrow_icon(width, height, false, "highlight")
	var dec_dis := _get_or_create_tab_arrow_icon(width, height, false, "disabled")
	var inc_normal := _get_or_create_tab_arrow_icon(width, height, true, "normal")
	var inc_hi := _get_or_create_tab_arrow_icon(width, height, true, "highlight")
	var inc_dis := _get_or_create_tab_arrow_icon(width, height, true, "disabled")
	for type_name: String in ["TabContainer", "TabBar"]:
		th.set_icon("decrement", type_name, dec_normal)
		th.set_icon("decrement_highlight", type_name, dec_hi)
		th.set_icon("decrement_disabled", type_name, dec_dis)
		th.set_icon("increment", type_name, inc_normal)
		th.set_icon("increment_highlight", type_name, inc_hi)
		th.set_icon("increment_disabled", type_name, inc_dis)


static func _get_or_create_tab_arrow_icon(width: int, height: int, pointing_right: bool, state: String) -> ImageTexture:
	var key: String = "%dx%d_%s_%s" % [width, height, "R" if pointing_right else "L", state]
	if _tab_arrow_icon_cache.has(key):
		var cached: ImageTexture = _tab_arrow_icon_cache[key] as ImageTexture
		if cached != null:
			return cached

	var bg := Color(0.18, 0.24, 0.34, 0.96)
	var border := Color(0.42, 0.56, 0.76, 0.95)
	var arrow_col := Color(0.95, 0.98, 1.0, 1.0)
	if state == "highlight":
		bg = Color(0.26, 0.38, 0.56, 1.0)
		border = Color(0.62, 0.80, 1.0, 1.0)
		arrow_col = Color(1.0, 1.0, 1.0, 1.0)
	elif state == "disabled":
		bg = Color(0.13, 0.16, 0.22, 0.65)
		border = Color(0.26, 0.31, 0.40, 0.60)
		arrow_col = Color(0.48, 0.54, 0.62, 0.65)

	var img := Image.create_empty(width, height, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	var pad: int = 2
	var x0: int = pad
	var y0: int = pad
	var x1: int = width - 1 - pad
	var y1: int = height - 1 - pad
	for y: int in range(y0, y1 + 1):
		for x: int in range(x0, x1 + 1):
			var is_corner: bool = (x == x0 or x == x1) and (y == y0 or y == y1)
			if is_corner:
				continue
			var is_border: bool = (x == x0 or x == x1 or y == y0 or y == y1)
			img.set_pixel(x, y, border if is_border else bg)

	var cy: float = float(height - 1) * 0.5
	var half_h: float = float(mini(width, height)) * 0.26
	var tri_w: float = float(width) * 0.28
	var cx: float = float(width - 1) * 0.5
	var left_x: float = cx - tri_w * 0.5
	var right_x: float = cx + tri_w * 0.5
	for y: int in range(int(floor(cy - half_h)), int(ceil(cy + half_h)) + 1):
		var dy: float = absf(float(y) - cy)
		if dy > half_h or half_h <= 0.0:
			continue
		var t: float = 1.0 - (dy / half_h)
		var span_min: int
		var span_max: int
		if pointing_right:
			span_min = int(round(left_x))
			span_max = int(round(left_x + (right_x - left_x) * t))
		else:
			span_min = int(round(right_x - (right_x - left_x) * t))
			span_max = int(round(right_x))
		for x: int in range(maxi(x0 + 1, span_min), mini(x1 - 1, span_max) + 1):
			img.set_pixel(x, y, arrow_col)

	var tex := ImageTexture.create_from_image(img)
	_tab_arrow_icon_cache[key] = tex
	return tex


static func _make_track_stylebox(pad_x: float, pad_y: float, bg: Color) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.set_corner_radius_all(6)
	st.content_margin_left = pad_x
	st.content_margin_right = pad_x
	st.content_margin_top = pad_y
	st.content_margin_bottom = pad_y
	return st


static func _make_grabber_stylebox(pad_x: float, pad_y: float, bg: Color) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.set_corner_radius_all(8)
	st.content_margin_left = pad_x
	st.content_margin_right = pad_x
	st.content_margin_top = pad_y
	st.content_margin_bottom = pad_y
	return st


static func _make_tab_stylebox(pad_h: int, pad_v: int, bg: Color, border: Color) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_color = border
	st.border_width_left = 1
	st.border_width_right = 1
	st.border_width_top = 2
	st.border_width_bottom = 0
	st.corner_radius_top_left = 6
	st.corner_radius_top_right = 6
	st.content_margin_left = float(pad_h)
	st.content_margin_right = float(pad_h)
	st.content_margin_top = float(pad_v)
	st.content_margin_bottom = float(pad_v)
	return st
