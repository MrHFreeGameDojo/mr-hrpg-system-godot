extends Control
class_name WindowPauseSign

## メッセージウィンドウ用のアニメーションポーズサイン（16×16 拡大縮小なし）。
## ウィンドウスキン右下ブロック内の右上 32×32（x: 96..127, y: 64..95）を 16×16 の 2×2 に分割し、
## 左上 (0) → 右上 (1) → 左下 (2) → 右下 (3) → 左上 (0) … の順でループ再生する。

const DEFAULT_FRAME_INTERVAL_SEC := 0.18
const FRAME_COUNT := 4

var skin_path: String = ""
var frame_interval: float = DEFAULT_FRAME_INTERVAL_SEC

var _elapsed: float = 0.0
var _frame_index: int = 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var draw_sz := float(WindowSkinHelper.PAUSE_FRAME_SIZE) * WindowSkinHelper.SKIN_RENDER_SCALE
	custom_minimum_size = Vector2(draw_sz, draw_sz)
	set_process(true)


func reset_animation() -> void:
	_elapsed = 0.0
	_frame_index = 0
	queue_redraw()


func get_current_frame() -> int:
	return _frame_index


func advance_time(delta: float) -> void:
	if delta <= 0.0 or frame_interval <= 0.0:
		return
	_elapsed += delta
	var advanced := false
	while _elapsed >= frame_interval:
		_elapsed -= frame_interval
		_frame_index = (_frame_index + 1) % FRAME_COUNT
		advanced = true
	if advanced:
		queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	advance_time(delta)


func _draw() -> void:
	var frame_tex := WindowSkinHelper.get_pause_frame_texture(_frame_index, skin_path)
	if frame_tex == null:
		return
	var sz := float(WindowSkinHelper.PAUSE_FRAME_SIZE) * WindowSkinHelper.SKIN_RENDER_SCALE
	var ox := floorf((size.x - sz) * 0.5)
	var oy := floorf((size.y - sz) * 0.5)
	draw_texture_rect(frame_tex, Rect2(ox, oy, sz, sz), false)
