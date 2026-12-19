extends Control
class_name BattleFittedTextLabel

## フォントの縦サイズ（高さ）を維持したまま、横幅が領域を超える場合のみ
## 水平方向（Xスケール）を縮小して1行に収めるテキスト描画コントロール。

var text: String = "":
	set(value):
		if text != value:
			text = value
			queue_redraw()

var font_size: int = 24:
	set(value):
		var clamped := maxi(8, value)
		if font_size != clamped:
			font_size = clamped
			queue_redraw()

var font_color: Color = Color(0.95, 0.97, 1.0, 1.0):
	set(value):
		if font_color != value:
			font_color = value
			queue_redraw()

var last_x_scale: float = 1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


static func resolve_font_size_for_height(font: Font, target_height: float, min_size: int = 12, max_size: int = 36) -> int:
	if font == null:
		return clampi(int(target_height * 0.72), min_size, max_size)
	for fs in range(max_size, min_size - 1, -1):
		if font.get_height(fs) <= target_height + 0.5:
			return fs
	return min_size


func _draw() -> void:
	if text.is_empty() or size.x <= 1.0 or size.y <= 1.0:
		last_x_scale = 1.0
		return
	var font := get_theme_font("font")
	if font == null:
		font = ThemeDB.fallback_font
	if font == null:
		last_x_scale = 1.0
		return

	var text_sz := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var x_scale := 1.0
	if text_sz.x > size.x and text_sz.x > 0.0:
		x_scale = maxf(0.05, size.x / text_sz.x)
	last_x_scale = x_scale

	var ascent := font.get_ascent(font_size)
	var total_h := font.get_height(font_size)
	var baseline_y := (size.y - total_h) * 0.5 + ascent

	draw_set_transform(Vector2(0.0, baseline_y), 0.0, Vector2(x_scale, 1.0))
	draw_string_outline(font, Vector2.ZERO, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 3, Color(0.05, 0.08, 0.16, 0.94))
	draw_string(font, Vector2.ZERO, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, font_color)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
