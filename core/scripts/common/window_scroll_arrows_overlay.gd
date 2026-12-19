extends Control
class_name WindowScrollArrowsOverlay

## ScrollContainer の上下左右スクロール可能状態に応じて、ウィンドウスキン中央の
## 16×16 スクロール矢印（上・右・下・左、拡大縮小なし）を描画するオーバーレイ。

var skin_path: String = ""
var _scroll_container: ScrollContainer = null
var _prev_flags: int = -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_preset(Control.PRESET_FULL_RECT)
	z_index = 5
	set_process(true)


func bind_scroll_container(sc: ScrollContainer) -> void:
	_scroll_container = sc
	_prev_flags = -1
	queue_redraw()


func get_active_arrow_flags() -> Dictionary:
	var flags := {
		"up": false,
		"right": false,
		"down": false,
		"left": false,
	}
	if _scroll_container == null or not is_instance_valid(_scroll_container):
		return flags

	var vbar := _scroll_container.get_v_scroll_bar()
	if vbar != null and _scroll_container.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
		var v_max_scroll := vbar.max_value - vbar.page
		if v_max_scroll > vbar.min_value + 0.5:
			flags["up"] = vbar.value > vbar.min_value + 0.5
			flags["down"] = vbar.value < v_max_scroll - 0.5

	var hbar := _scroll_container.get_h_scroll_bar()
	if hbar != null and _scroll_container.horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
		var h_max_scroll := hbar.max_value - hbar.page
		if h_max_scroll > hbar.min_value + 0.5:
			flags["left"] = hbar.value > hbar.min_value + 0.5
			flags["right"] = hbar.value < h_max_scroll - 0.5

	return flags


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	var f := get_active_arrow_flags()
	var bitmask := (1 if f["up"] else 0) | (2 if f["right"] else 0) | (4 if f["down"] else 0) | (8 if f["left"] else 0)
	if bitmask != _prev_flags:
		_prev_flags = bitmask
		queue_redraw()


func _draw() -> void:
	if _scroll_container == null or not is_instance_valid(_scroll_container):
		return
	var f := get_active_arrow_flags()
	var arrow_sz := float(WindowSkinHelper.ARROW_SIZE) * WindowSkinHelper.SKIN_RENDER_SCALE
	var half := arrow_sz * 0.5

	if f["up"]:
		var up_tex := WindowSkinHelper.get_arrow_texture(WindowSkinHelper.ArrowDirection.UP, skin_path)
		if up_tex != null:
			draw_texture_rect(up_tex, Rect2(floorf(size.x * 0.5 - half), 0.0, arrow_sz, arrow_sz), false)
	if f["down"]:
		var down_tex := WindowSkinHelper.get_arrow_texture(WindowSkinHelper.ArrowDirection.DOWN, skin_path)
		if down_tex != null:
			draw_texture_rect(down_tex, Rect2(floorf(size.x * 0.5 - half), floorf(size.y - arrow_sz), arrow_sz, arrow_sz), false)
	if f["left"]:
		var left_tex := WindowSkinHelper.get_arrow_texture(WindowSkinHelper.ArrowDirection.LEFT, skin_path)
		if left_tex != null:
			draw_texture_rect(left_tex, Rect2(0.0, floorf(size.y * 0.5 - half), arrow_sz, arrow_sz), false)
	if f["right"]:
		var right_tex := WindowSkinHelper.get_arrow_texture(WindowSkinHelper.ArrowDirection.RIGHT, skin_path)
		if right_tex != null:
			draw_texture_rect(right_tex, Rect2(floorf(size.x - arrow_sz), floorf(size.y * 0.5 - half), arrow_sz, arrow_sz), false)
