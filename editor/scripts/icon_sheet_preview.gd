extends Control
class_name IconSheetPreview

## アイコンシート画像を縦横分割グリッド付きで描画し、
## パターン番号 (0始まり row-major) の確認・マウスホバー・クリック選択を提供するプレビューコントロール。

signal pattern_clicked(pattern_index: int)
signal pattern_double_clicked(pattern_index: int)
signal pattern_hovered(pattern_index: int, row: int, col: int)

var _texture: Texture2D = null
var _h_frames: int = 1
var _v_frames: int = 1
var _selected_index: int = -1
var _hovered_index: int = -1
var _zoom_scale: float = 1.5
var _show_grid: bool = true
var _show_numbers: bool = true


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_exited.connect(func() -> void:
		if _hovered_index != -1:
			_hovered_index = -1
			queue_redraw()
	)
	_update_min_size()


func set_sheet(p_texture: Texture2D, p_h_frames: int, p_v_frames: int, p_selected_index: int = -1) -> void:
	_texture = p_texture
	_h_frames = maxi(1, p_h_frames)
	_v_frames = maxi(1, p_v_frames)
	_selected_index = p_selected_index
	if _hovered_index >= _h_frames * _v_frames:
		_hovered_index = -1
	_update_min_size()
	queue_redraw()


func set_selected_index(p_index: int) -> void:
	if _selected_index == p_index:
		return
	_selected_index = p_index
	queue_redraw()


func set_zoom_scale(p_zoom: float) -> void:
	var clamped := clampf(p_zoom, 0.5, 4.0)
	if is_equal_approx(_zoom_scale, clamped):
		return
	_zoom_scale = clamped
	_update_min_size()
	queue_redraw()


func set_show_grid(p_show: bool) -> void:
	_show_grid = p_show
	queue_redraw()


func set_show_numbers(p_show: bool) -> void:
	_show_numbers = p_show
	queue_redraw()


func get_cell_pixel_size() -> Vector2i:
	if _texture == null:
		return Vector2i.ZERO
	var tw := _texture.get_width()
	var th := _texture.get_height()
	if tw < _h_frames or th < _v_frames:
		return Vector2i.ZERO
	return Vector2i(int(tw / _h_frames), int(th / _v_frames))


func _get_draw_cell_size() -> Vector2:
	var raw_cell := get_cell_pixel_size()
	if raw_cell.x <= 0 or raw_cell.y <= 0:
		return Vector2.ZERO
	return Vector2(float(raw_cell.x) * _zoom_scale, float(raw_cell.y) * _zoom_scale)


func _update_min_size() -> void:
	var raw_cell := get_cell_pixel_size()
	if _texture != null and raw_cell.x > 0 and raw_cell.y > 0:
		custom_minimum_size = Vector2(
			float(raw_cell.x * _h_frames) * _zoom_scale,
			float(raw_cell.y * _v_frames) * _zoom_scale
		)
	elif _texture != null:
		custom_minimum_size = Vector2(
			float(_texture.get_width()) * _zoom_scale,
			float(_texture.get_height()) * _zoom_scale
		)
	else:
		custom_minimum_size = Vector2(240, 96)


func _pos_to_pattern_index(local_pos: Vector2) -> Dictionary:
	var dcell := _get_draw_cell_size()
	if dcell.x <= 0.0 or dcell.y <= 0.0:
		return { "idx": -1, "row": -1, "col": -1 }
	var col := int(floor(local_pos.x / dcell.x))
	var row := int(floor(local_pos.y / dcell.y))
	if col < 0 or col >= _h_frames or row < 0 or row >= _v_frames:
		return { "idx": -1, "row": -1, "col": -1 }
	return { "idx": row * _h_frames + col, "row": row, "col": col }


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		var hit := _pos_to_pattern_index(mm.position)
		var idx: int = int(hit["idx"])
		if idx != _hovered_index:
			_hovered_index = idx
			if idx >= 0:
				tooltip_text = "パターン番号: %d (列: %d, 行: %d)" % [idx, int(hit["col"]), int(hit["row"])]
				pattern_hovered.emit(idx, int(hit["row"]), int(hit["col"]))
			else:
				tooltip_text = ""
			queue_redraw()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			var hit := _pos_to_pattern_index(mb.position)
			var idx: int = int(hit["idx"])
			if idx >= 0:
				_selected_index = idx
				queue_redraw()
				pattern_clicked.emit(idx)
				if mb.double_click:
					pattern_double_clicked.emit(idx)


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, Color(0.08, 0.10, 0.15, 1.0), true)

	if _texture == null:
		var font := get_theme_font("font")
		if font != null:
			draw_string(
				font,
				Vector2(12, size.y * 0.5 + 5.0),
				"画像未指定 または 読み込み不可",
				HORIZONTAL_ALIGNMENT_LEFT,
				-1,
				13,
				Color(0.68, 0.74, 0.85)
			)
		return

	var raw_cell := get_cell_pixel_size()
	if raw_cell.x <= 0 or raw_cell.y <= 0:
		var fallback_sz := Vector2(float(_texture.get_width()) * _zoom_scale, float(_texture.get_height()) * _zoom_scale)
		draw_texture_rect(_texture, Rect2(Vector2.ZERO, fallback_sz), false)
		return

	var dcell := Vector2(float(raw_cell.x) * _zoom_scale, float(raw_cell.y) * _zoom_scale)
	var sheet_draw_size := Vector2(dcell.x * float(_h_frames), dcell.y * float(_v_frames))

	# 背景市松模様（透過確認用）
	var bg_col_a := Color(0.12, 0.14, 0.20, 1.0)
	var bg_col_b := Color(0.16, 0.19, 0.26, 1.0)
	for r in range(_v_frames):
		for c in range(_h_frames):
			var c_rect := Rect2(Vector2(float(c) * dcell.x, float(r) * dcell.y), dcell)
			draw_rect(c_rect, bg_col_a if ((r + c) % 2 == 0) else bg_col_b, true)

	var src_rect := Rect2(0.0, 0.0, float(raw_cell.x * _h_frames), float(raw_cell.y * _v_frames))
	draw_texture_rect_region(_texture, Rect2(Vector2.ZERO, sheet_draw_size), src_rect)

	if _show_grid:
		var grid_col := Color(0.45, 0.72, 0.96, 0.42)
		for c in range(_h_frames + 1):
			var x := float(c) * dcell.x
			draw_line(Vector2(x, 0.0), Vector2(x, sheet_draw_size.y), grid_col, 1.0)
		for r in range(_v_frames + 1):
			var y := float(r) * dcell.y
			draw_line(Vector2(0.0, y), Vector2(sheet_draw_size.x, y), grid_col, 1.0)

	if _show_numbers and dcell.x >= 18.0 and dcell.y >= 16.0:
		var font := get_theme_font("font")
		if font != null:
			var font_sz := 9 if dcell.x < 30.0 else 10
			for r in range(_v_frames):
				for c in range(_h_frames):
					var idx := r * _h_frames + c
					var pos := Vector2(float(c) * dcell.x + 2.0, float(r) * dcell.y + float(font_sz) + 1.0)
					var txt := str(idx)
					draw_string(font, pos + Vector2(1.0, 1.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz, Color(0.0, 0.0, 0.0, 0.85))
					draw_string(font, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz, Color(0.92, 0.96, 1.0, 0.88))

	if _hovered_index >= 0 and _hovered_index < _h_frames * _v_frames:
		var hc := _hovered_index % _h_frames
		var hr := int(_hovered_index / _h_frames)
		var hrect := Rect2(Vector2(float(hc) * dcell.x, float(hr) * dcell.y), dcell)
		draw_rect(hrect, Color(0.35, 0.88, 1.0, 0.22), true)
		draw_rect(hrect, Color(0.45, 0.92, 1.0, 0.95), false, 2.0)

	if _selected_index >= 0 and _selected_index < _h_frames * _v_frames:
		var sc := _selected_index % _h_frames
		var sr := int(_selected_index / _h_frames)
		var srect := Rect2(Vector2(float(sc) * dcell.x, float(sr) * dcell.y), dcell)
		draw_rect(srect, Color(1.0, 0.86, 0.25, 0.20), true)
		draw_rect(srect, Color(1.0, 0.86, 0.25, 1.0), false, 2.0)
