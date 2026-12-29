extends Control
class_name TilesetPaletteControl

## 特殊透明タイル (-1/-2/-3)・オートタイル (-8〜-79)・ベースマップチップ (0以上) を
## 一覧描画し、タイル選択または通行判定 ○/✕/☆ トグルを行うカスタムパレットコントロール。

signal tile_selected(tile_id: int)
signal tile_passability_cycled(tile_id: int, new_passability: int)
signal tile_counter_toggled(tile_id: int, enabled: bool)

const CELL_DRAW_SIZE := 34
const HEADER_HEIGHT := 18
const INVALID_TILE_ID := -9999

var tileset_data: MapTilesetData = null
var tileset_texture: Texture2D = null
var autotile_textures: Dictionary = {}
var _mark_block_texture: Texture2D = null
var _mark_allow_texture: Texture2D = null
var selected_tile_id: int = 0
var passability_edit_mode: bool = false
var counter_edit_mode: bool = false
var show_passability_badges: bool = true


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ensure_mark_textures()


func _ensure_mark_textures() -> void:
	if _mark_block_texture == null:
		_mark_block_texture = DatabaseStorage.load_texture_from_path(MapTilesetData.MARK_BLOCK_ICON_PATH)
	if _mark_allow_texture == null:
		_mark_allow_texture = DatabaseStorage.load_texture_from_path(MapTilesetData.MARK_ALLOW_ICON_PATH)


func setup(p_tileset: MapTilesetData) -> void:
	_ensure_mark_textures()
	tileset_data = p_tileset
	autotile_textures.clear()
	if tileset_data != null:
		tileset_texture = tileset_data.load_texture()
		tileset_data.ensure_size_for_texture(tileset_texture)
		for slot in range(MapTilesetData.AUTOTILE_COUNT):
			var tid := MapTilesetData.slot_to_autotile_id(slot)
			var auto_tex := tileset_data.load_autotile_texture(tid)
			if auto_tex != null:
				autotile_textures[tid] = auto_tex
	else:
		tileset_texture = null
	_update_min_size()
	queue_redraw()


func _get_cols() -> int:
	return maxi(1, tileset_data.columns) if tileset_data != null else 8


func _get_autotile_rows() -> int:
	return ceili(float(MapTilesetData.AUTOTILE_COUNT) / float(_get_cols()))


func _get_base_rows() -> int:
	if tileset_data == null or tileset_texture == null:
		return 1
	return tileset_data.get_row_count(tileset_texture)


func _get_common_origin_y() -> int:
	return HEADER_HEIGHT


func _get_autotile_origin_y() -> int:
	return _get_common_origin_y() + CELL_DRAW_SIZE + HEADER_HEIGHT


func _get_base_origin_y() -> int:
	return _get_autotile_origin_y() + _get_autotile_rows() * CELL_DRAW_SIZE + HEADER_HEIGHT


func _update_min_size() -> void:
	var cols := _get_cols()
	var total_h := _get_base_origin_y() + _get_base_rows() * CELL_DRAW_SIZE
	custom_minimum_size = Vector2(cols * CELL_DRAW_SIZE, total_h)


func _pos_to_tile_id(pos: Vector2) -> int:
	if tileset_data == null:
		return INVALID_TILE_ID
	var cols := _get_cols()
	var col := int(floor(pos.x / float(CELL_DRAW_SIZE)))
	if col < 0 or col >= cols:
		return INVALID_TILE_ID

	# 1) 共通特殊タイル行 (-1, -2, -3)
	var common_y := _get_common_origin_y()
	if pos.y >= common_y and pos.y < common_y + CELL_DRAW_SIZE:
		if col == 0:
			return MapTilesetData.EMPTY_TILE_ID
		if col == 1:
			return MapTilesetData.TRANSPARENT_BLOCK_TILE_ID
		if col == 2:
			return MapTilesetData.TRANSPARENT_ALLOW_TILE_ID
		return INVALID_TILE_ID

	# 2) オートタイル領域 (-8 〜 -79)
	var auto_y := _get_autotile_origin_y()
	var auto_h := _get_autotile_rows() * CELL_DRAW_SIZE
	if pos.y >= auto_y and pos.y < auto_y + auto_h:
		var a_row := int(floor((pos.y - auto_y) / float(CELL_DRAW_SIZE)))
		var slot := a_row * cols + col
		if slot >= 0 and slot < MapTilesetData.AUTOTILE_COUNT:
			return MapTilesetData.slot_to_autotile_id(slot)
		return INVALID_TILE_ID

	# 3) ベースタイル領域 (0 〜)
	var base_y := _get_base_origin_y()
	var base_rows := _get_base_rows()
	var base_h := base_rows * CELL_DRAW_SIZE
	if pos.y >= base_y and pos.y < base_y + base_h:
		var b_row := int(floor((pos.y - base_y) / float(CELL_DRAW_SIZE)))
		if b_row >= 0 and b_row < base_rows:
			return b_row * cols + col

	return INVALID_TILE_ID


func _tile_id_to_rect(tid: int) -> Rect2:
	var cols := _get_cols()
	if tid == MapTilesetData.EMPTY_TILE_ID:
		return Rect2(0, _get_common_origin_y(), CELL_DRAW_SIZE, CELL_DRAW_SIZE)
	if tid == MapTilesetData.TRANSPARENT_BLOCK_TILE_ID:
		return Rect2(CELL_DRAW_SIZE, _get_common_origin_y(), CELL_DRAW_SIZE, CELL_DRAW_SIZE)
	if tid == MapTilesetData.TRANSPARENT_ALLOW_TILE_ID:
		return Rect2(2 * CELL_DRAW_SIZE, _get_common_origin_y(), CELL_DRAW_SIZE, CELL_DRAW_SIZE)
	if MapTilesetData.is_autotile_id(tid):
		var slot := MapTilesetData.autotile_id_to_slot(tid)
		var col := slot % cols
		var row := slot / cols
		return Rect2(col * CELL_DRAW_SIZE, _get_autotile_origin_y() + row * CELL_DRAW_SIZE, CELL_DRAW_SIZE, CELL_DRAW_SIZE)
	if tid >= 0:
		var col := tid % cols
		var row := tid / cols
		return Rect2(col * CELL_DRAW_SIZE, _get_base_origin_y() + row * CELL_DRAW_SIZE, CELL_DRAW_SIZE, CELL_DRAW_SIZE)
	return Rect2()


func _gui_input(event: InputEvent) -> void:
	if tileset_data == null:
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index != MOUSE_BUTTON_LEFT and event.button_index != MOUSE_BUTTON_RIGHT:
			return
		var tid := _pos_to_tile_id(event.position)
		if tid == INVALID_TILE_ID:
			return
		selected_tile_id = tid
		if passability_edit_mode:
			if event.button_index == MOUSE_BUTTON_RIGHT or counter_edit_mode:
				if MapTilesetData.can_edit_counter(tid):
					var next_c := tileset_data.toggle_counter(tid)
					tile_counter_toggled.emit(tid, next_c)
			elif MapTilesetData.can_edit_passability(tid):
				var next_p := tileset_data.cycle_passability(tid)
				tile_passability_cycled.emit(tid, next_p)
		tile_selected.emit(tid)
		queue_redraw()


func _draw() -> void:
	if tileset_data == null:
		return
	var cols := _get_cols()
	var total_w := float(cols * CELL_DRAW_SIZE)
	var ts := maxi(2, tileset_data.tile_size)
	var font := ThemeDB.fallback_font

	# 背景
	draw_rect(Rect2(Vector2.ZERO, custom_minimum_size), Color(0.12, 0.14, 0.2))

	# ---- セクション1: 共通透明タイル (-1, -2, -3) ----
	_draw_section_header(0, total_w, "共通透明 (-1:空 / -2:✕ / -3:○)", font)
	var common_y := _get_common_origin_y()
	var common_ids: Array[int] = [
		MapTilesetData.EMPTY_TILE_ID,
		MapTilesetData.TRANSPARENT_BLOCK_TILE_ID,
		MapTilesetData.TRANSPARENT_ALLOW_TILE_ID,
	]
	for i in range(common_ids.size()):
		var cid := common_ids[i]
		var dst := Rect2(i * CELL_DRAW_SIZE, common_y, CELL_DRAW_SIZE, CELL_DRAW_SIZE)
		draw_rect(dst, Color(0.18, 0.2, 0.28), true)
		if cid == MapTilesetData.TRANSPARENT_BLOCK_TILE_ID and _mark_block_texture != null:
			draw_texture_rect(_mark_block_texture, dst, false)
		elif cid == MapTilesetData.TRANSPARENT_ALLOW_TILE_ID and _mark_allow_texture != null:
			draw_texture_rect(_mark_allow_texture, dst, false)
		draw_rect(dst, Color(1, 1, 1, 0.22), false, 1.0)
		if font != null:
			draw_string(font, dst.position + Vector2(3, CELL_DRAW_SIZE - 4), str(cid), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.95, 0.95, 1.0))
		if cid != MapTilesetData.EMPTY_TILE_ID and (show_passability_badges or passability_edit_mode):
			_draw_passability_badge(dst, tileset_data.get_passability(cid), font)

	# ---- セクション2: オートタイル (-8 〜 -79) ----
	var auto_header_y := _get_autotile_origin_y() - HEADER_HEIGHT
	_draw_section_header(auto_header_y, total_w, "オートタイル (-8 〜 -79)", font)
	var auto_y := _get_autotile_origin_y()
	for slot in range(MapTilesetData.AUTOTILE_COUNT):
		var aid := MapTilesetData.slot_to_autotile_id(slot)
		var col := slot % cols
		var row := slot / cols
		var dst := Rect2(col * CELL_DRAW_SIZE, auto_y + row * CELL_DRAW_SIZE, CELL_DRAW_SIZE, CELL_DRAW_SIZE)
		draw_rect(dst, Color(0.16, 0.17, 0.24), true)
		var auto_tex: Texture2D = autotile_textures.get(aid, null) as Texture2D
		if auto_tex != null:
			var src_w := mini(ts, int(auto_tex.get_width()))
			var src_h := mini(ts, int(auto_tex.get_height()))
			draw_texture_rect_region(auto_tex, dst, Rect2(0, 0, src_w, src_h))
		draw_rect(dst, Color(0.75, 0.8, 1.0, 0.22), false, 1.0)
		if font != null:
			var id_col := Color(1.0, 1.0, 1.0, 0.9) if auto_tex != null else Color(0.65, 0.7, 0.8, 0.75)
			draw_string(font, dst.position + Vector2(3, CELL_DRAW_SIZE - 3), str(aid), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, id_col)
		if show_passability_badges or passability_edit_mode:
			_draw_passability_badge(dst, tileset_data.get_passability(aid), font)
			if tileset_data.is_counter(aid):
				_draw_counter_badge(dst, font)

	# ---- セクション3: ベースマップチップ (0 以上) ----
	var base_header_y := _get_base_origin_y() - HEADER_HEIGHT
	_draw_section_header(base_header_y, total_w, "ベースマップチップ (0 以上)", font)
	var base_y := _get_base_origin_y()
	var base_rows := _get_base_rows()
	if tileset_texture != null:
		for row in range(base_rows):
			for col in range(cols):
				var tid := row * cols + col
				var dst := Rect2(col * CELL_DRAW_SIZE, base_y + row * CELL_DRAW_SIZE, CELL_DRAW_SIZE, CELL_DRAW_SIZE)
				var src := Rect2(col * ts, row * ts, ts, ts)
				draw_texture_rect_region(tileset_texture, dst, src)
				draw_rect(dst, Color(1, 1, 1, 0.15), false, 1.0)
				if show_passability_badges or passability_edit_mode:
					_draw_passability_badge(dst, tileset_data.get_passability(tid), font)
					if tileset_data.is_counter(tid):
						_draw_counter_badge(dst, font)

	# 選択枠ハイライト
	var sel_rect := _tile_id_to_rect(selected_tile_id)
	if sel_rect.size.x > 0.0:
		var inner := Rect2(sel_rect.position + Vector2(1, 1), sel_rect.size - Vector2(2, 2))
		draw_rect(inner, Color(1.0, 0.9, 0.2), false, 2.5)


func _draw_section_header(y: int, width: float, title: String, font: Font) -> void:
	draw_rect(Rect2(0, y, width, HEADER_HEIGHT), Color(0.2, 0.24, 0.34))
	if font != null:
		draw_string(font, Vector2(6, y + 13), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.85, 0.92, 1.0))


func _draw_passability_badge(dst: Rect2, pass_val: int, font: Font) -> void:
	var sym := MapTilesetData.get_passability_symbol(pass_val)
	var sym_color := _pass_color(pass_val)
	var badge_rect := Rect2(dst.position + Vector2(1, 1), Vector2(15, 15))
	draw_rect(badge_rect, Color(0.05, 0.06, 0.09, 0.78))
	if font != null:
		draw_string(font, dst.position + Vector2(3, 13), sym, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, sym_color)


func _draw_counter_badge(dst: Rect2, font: Font) -> void:
	var badge_rect := Rect2(dst.position + Vector2(CELL_DRAW_SIZE - 14, 1), Vector2(13, 14))
	draw_rect(badge_rect, Color(0.04, 0.1, 0.16, 0.85))
	if font != null:
		draw_string(font, dst.position + Vector2(CELL_DRAW_SIZE - 13, 12), "◆", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.35, 0.9, 1.0))


static func _pass_color(pass_val: int) -> Color:
	match pass_val:
		MapTilesetData.Passability.BLOCK:
			return Color(1.0, 0.42, 0.42)
		MapTilesetData.Passability.OVER:
			return Color(1.0, 0.92, 0.32)
		MapTilesetData.Passability.WATER:
			return Color(0.35, 0.78, 1.0)
		MapTilesetData.Passability.MOUNTAIN:
			return Color(0.95, 0.62, 0.32)
		MapTilesetData.Passability.FOREST:
			return Color(0.32, 0.88, 0.48)
		_:
			return Color(0.45, 0.95, 0.55)
