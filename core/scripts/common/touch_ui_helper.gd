extends RefCounted
class_name TouchUiHelper

## Android / タッチ操作環境向けのスクロールバー・タブ操作UIサイズ調整ヘルパー。
## PC環境の見栄えを崩さず、タッチ操作環境では指で確実に操作・ドラッグできる太さ／大きさを適用する。

const TOUCH_SCROLLBAR_THICKNESS := 30
const TOUCH_TAB_MIN_HEIGHT := 48
const TOUCH_TAB_H_PADDING := 18
const TOUCH_TAB_V_PADDING := 10
const TOUCH_SCROLL_BUTTON_WIDTH := 56
const TOUCH_SCROLL_BUTTON_HEIGHT := 48

const DESKTOP_SCROLL_BUTTON_WIDTH := 36
const DESKTOP_SCROLL_BUTTON_HEIGHT := 30


static func is_touch_environment() -> bool:
	return OS.get_name() == "Android" or DisplayServer.is_touchscreen_available()


static func create_touch_scrollbar_theme(base_theme: Theme = null, thickness: int = TOUCH_SCROLLBAR_THICKNESS) -> Theme:
	var th: Theme = base_theme.duplicate() as Theme if base_theme != null else Theme.new()
	var w := float(maxi(18, thickness))
	var half_pad := w * 0.5

	var v_track := _make_track_stylebox(half_pad, 2.0, Color(0.10, 0.13, 0.19, 0.85))
	var h_track := _make_track_stylebox(2.0, half_pad, Color(0.10, 0.13, 0.19, 0.85))

	var v_grab := _make_grabber_stylebox(half_pad, 4.0, Color(0.42, 0.56, 0.78, 0.90))
	var v_grab_hi := _make_grabber_stylebox(half_pad, 4.0, Color(0.56, 0.72, 0.94, 0.95))
	var v_grab_press := _make_grabber_stylebox(half_pad, 4.0, Color(0.32, 0.68, 0.96, 1.0))

	var h_grab := _make_grabber_stylebox(4.0, half_pad, Color(0.42, 0.56, 0.78, 0.90))
	var h_grab_hi := _make_grabber_stylebox(4.0, half_pad, Color(0.56, 0.72, 0.94, 0.95))
	var h_grab_press := _make_grabber_stylebox(4.0, half_pad, Color(0.32, 0.68, 0.96, 1.0))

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
		th.set_font_size("font_size", type_name, 16)
		th.set_constant("h_separation", type_name, 8)
		th.set_constant("side_margin", type_name, 8)

	tabs.theme = th
	if tab_bar != null:
		tab_bar.custom_minimum_size = Vector2(0, TOUCH_TAB_MIN_HEIGHT)
	return true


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
