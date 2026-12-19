extends StyleBox
class_name WindowSkinStyleBox

## 128×128 ウィンドウスキン（Window.png 準拠）によるカスタム StyleBox。
## draw_mode:
##   0 = ウィンドウ本体（背景3px内側・α192 + パターン150%タイリング + 枠四隅/辺 150%拡大）
##   1 = カーソル（150%・周囲3px 9スライス）
##   2 = 選択不能項目の背景（右下32×32、150%・周囲3px 9スライス）
##   3 = 選択不能背景の上にカーソル重ね描き
##   4 = 選択可能項目の背景（左下32×32、150%・周囲3px 9スライス）
##   5 = 選択可能背景の上にカーソル重ね描き

enum DrawMode {
	WINDOW = 0,
	CURSOR = 1,
	DISABLED = 2,
	DISABLED_WITH_CURSOR = 3,
	SELECTABLE = 4,
	SELECTABLE_WITH_CURSOR = 5,
}

var draw_mode: int = DrawMode.WINDOW
var skin_path: String = ""
var modulate_color: Color = Color.WHITE


func _draw(to_canvas_item: RID, rect: Rect2) -> void:
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return
	var tex := WindowSkinHelper.load_window_skin_texture(skin_path)
	var bundle := WindowSkinHelper.get_skin_bundle(tex)
	if bundle.is_empty():
		return

	match draw_mode:
		DrawMode.CURSOR:
			WindowSkinHelper.draw_nine_slice_to_canvas_item(
				to_canvas_item,
				rect,
				bundle.get("cursor", {}),
				WindowSkinHelper.CURSOR_ORIGIN,
				modulate_color
			)
		DrawMode.DISABLED:
			WindowSkinHelper.draw_nine_slice_to_canvas_item(
				to_canvas_item,
				rect,
				bundle.get("disabled", {}),
				WindowSkinHelper.DISABLED_ORIGIN,
				modulate_color
			)
		DrawMode.DISABLED_WITH_CURSOR:
			WindowSkinHelper.draw_nine_slice_to_canvas_item(
				to_canvas_item,
				rect,
				bundle.get("disabled", {}),
				WindowSkinHelper.DISABLED_ORIGIN,
				modulate_color
			)
			WindowSkinHelper.draw_nine_slice_to_canvas_item(
				to_canvas_item,
				rect,
				bundle.get("cursor", {}),
				WindowSkinHelper.CURSOR_ORIGIN,
				modulate_color
			)
		DrawMode.SELECTABLE:
			WindowSkinHelper.draw_nine_slice_to_canvas_item(
				to_canvas_item,
				rect,
				bundle.get("selectable", {}),
				WindowSkinHelper.SELECTABLE_ORIGIN,
				modulate_color
			)
		DrawMode.SELECTABLE_WITH_CURSOR:
			WindowSkinHelper.draw_nine_slice_to_canvas_item(
				to_canvas_item,
				rect,
				bundle.get("selectable", {}),
				WindowSkinHelper.SELECTABLE_ORIGIN,
				modulate_color
			)
			WindowSkinHelper.draw_nine_slice_to_canvas_item(
				to_canvas_item,
				rect,
				bundle.get("cursor", {}),
				WindowSkinHelper.CURSOR_ORIGIN,
				modulate_color
			)
		_:
			WindowSkinHelper.draw_window_to_canvas_item(to_canvas_item, rect, bundle, modulate_color)
