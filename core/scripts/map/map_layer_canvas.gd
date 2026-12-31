extends Node2D
class_name MapLayerCanvas

## 単一レイヤー（通常描画層 または ☆上層オーバーレイ層）を 32x32 タイル単位で高速描画する Canvas ノード。
## ベースタイル (0以上)、オートタイル (-8〜-79: 32x32×5コマ・4クォーター接続)、
## 共通透明タイル (-2: 通行不可 / -3: 通行可、エディター時のみマーク表示) に対応する。

var map_data: MapData = null
var tileset_data: MapTilesetData = null
var tileset_texture: Texture2D = null
var autotile_textures: Dictionary = {}
var mark_block_texture: Texture2D = null
var mark_allow_texture: Texture2D = null
var show_editor_special_tiles: bool = false
var autotile_anim_frame: int = 0
var layer_index: int = 1
var render_over_passability: bool = false
var repeat_x_min: int = 0
var repeat_x_max: int = 0
var repeat_y_min: int = 0
var repeat_y_max: int = 0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func configure(
		p_map: MapData,
		p_tileset: MapTilesetData,
		p_tex: Texture2D,
		p_layer_index: int,
		p_over_only: bool,
		p_autotile_textures: Dictionary = {},
		p_show_editor_special: bool = false,
		p_mark_block_tex: Texture2D = null,
		p_mark_allow_tex: Texture2D = null,
		p_anim_frame: int = 0) -> void:
	map_data = p_map
	tileset_data = p_tileset
	tileset_texture = p_tex
	layer_index = p_layer_index
	render_over_passability = p_over_only
	autotile_textures = p_autotile_textures
	show_editor_special_tiles = p_show_editor_special
	mark_block_texture = p_mark_block_tex
	mark_allow_texture = p_mark_allow_tex
	autotile_anim_frame = p_anim_frame
	queue_redraw()


func set_autotile_anim_frame(frame: int) -> void:
	if autotile_anim_frame != frame:
		autotile_anim_frame = frame
		queue_redraw()


func set_loop_repeat_bounds(rx_min: int, rx_max: int, ry_min: int, ry_max: int) -> void:
	if repeat_x_min == rx_min and repeat_x_max == rx_max and repeat_y_min == ry_min and repeat_y_max == ry_max:
		return
	repeat_x_min = rx_min
	repeat_x_max = rx_max
	repeat_y_min = ry_min
	repeat_y_max = ry_max
	queue_redraw()


func _draw() -> void:
	if map_data == null or tileset_data == null:
		return

	var ts := maxi(2, tileset_data.tile_size)
	var cols := maxi(1, tileset_data.columns)
	var base_rows := tileset_data.get_row_count(tileset_texture) if tileset_texture != null else 0
	var w := map_data.width
	var h := map_data.height
	var map_w_px := float(w * ts)
	var map_h_px := float(h * ts)

	for ry in range(repeat_y_min, repeat_y_max + 1):
		for rx in range(repeat_x_min, repeat_x_max + 1):
			if rx != 0 or ry != 0:
				draw_set_transform(Vector2(float(rx) * map_w_px, float(ry) * map_h_px))
			else:
				draw_set_transform(Vector2.ZERO)
			_draw_map_pass(ts, cols, base_rows, w, h)
	draw_set_transform(Vector2.ZERO)


func _draw_map_pass(ts: int, cols: int, base_rows: int, w: int, h: int) -> void:
	for y in range(h):
		for x in range(w):
			var tid := map_data.get_tile(layer_index, Vector2i(x, y))
			if tid == MapData.EMPTY_TILE:
				continue

			# 全タイルセット共通の透明チップ (-2: 通行不可, -3: 通行可能)
			if tid == MapTilesetData.TRANSPARENT_BLOCK_TILE_ID or tid == MapTilesetData.TRANSPARENT_ALLOW_TILE_ID:
				if show_editor_special_tiles and not render_over_passability:
					_draw_editor_transparent_mark(x, y, ts, tid)
				continue

			# オートタイル (-8 〜 -79)
			if MapTilesetData.is_autotile_id(tid):
				var is_over_auto := (tileset_data.get_passability(tid) == MapTilesetData.Passability.OVER)
				if is_over_auto != render_over_passability:
					continue
				_draw_autotile(x, y, ts, tid)
				continue

			# ベースマップチップ (0 以上)
			if tid < 0 or tileset_texture == null:
				continue
			var is_over := (tileset_data.get_passability(tid) == MapTilesetData.Passability.OVER)
			if is_over != render_over_passability:
				continue
			var src_col := tid % cols
			var src_row := tid / cols
			if src_row >= base_rows:
				continue
			var src_rect := Rect2(src_col * ts, src_row * ts, ts, ts)
			var dst_rect := Rect2(x * ts, y * ts, ts, ts)
			draw_texture_rect_region(tileset_texture, dst_rect, src_rect)


func _draw_editor_transparent_mark(x: int, y: int, ts: int, tid: int) -> void:
	var dst := Rect2(x * ts, y * ts, ts, ts)
	var tex: Texture2D = mark_block_texture if tid == MapTilesetData.TRANSPARENT_BLOCK_TILE_ID else mark_allow_texture
	if tex != null:
		draw_texture_rect(tex, dst, false, Color(1.0, 1.0, 1.0, 0.78))
	else:
		var col := Color(1.0, 0.25, 0.25, 0.45) if tid == MapTilesetData.TRANSPARENT_BLOCK_TILE_ID else Color(0.25, 0.95, 0.35, 0.45)
		draw_rect(dst, col, true)
		draw_rect(dst, Color(1.0, 1.0, 1.0, 0.7), false, 1.0)


func _draw_autotile(x: int, y: int, ts: int, tid: int) -> void:
	var auto_tex: Texture2D = autotile_textures.get(tid, null) as Texture2D
	if auto_tex == null:
		if show_editor_special_tiles:
			var empty_dst := Rect2(x * ts, y * ts, ts, ts)
			draw_rect(empty_dst, Color(0.45, 0.35, 0.65, 0.38), true)
			draw_rect(empty_dst, Color(0.85, 0.75, 1.0, 0.8), false, 1.0)
			var font := ThemeDB.fallback_font
			if font != null:
				draw_string(font, empty_dst.position + Vector2(3, ts - 6), str(tid), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1, 1, 1, 0.9))
		return

	# オートタイル仕様:
	# 1コマ = ts x ts (32x32 正方形)
	# 上から1コマ目(0): 中央への接続 (縦・横とも未接続)
	# 上から2コマ目(1): 縦方向への接続 (縦接続・横未接続)
	# 上から3コマ目(2): 横方向への接続 (縦未接続・横接続)
	# 上から4コマ目(3): 外向きの接続 (縦・横接続、斜め未接続)
	# 上から5コマ目(4): 周囲が塗りつぶされた状態 (縦・横・斜めすべて接続)
	var half := float(ts) * 0.5
	var frames := maxi(1, int(auto_tex.get_width()) / ts)
	var frame_x := float((autotile_anim_frame % frames) * ts)
	var max_pattern_row := maxi(0, (int(auto_tex.get_height()) / ts) - 1)

	for qy in range(2):
		for qx in range(2):
			var dx := -1 if qx == 0 else 1
			var dy := -1 if qy == 0 else 1
			var v := _is_same_autotile(x, y + dy, tid)
			var h := _is_same_autotile(x + dx, y, tid)
			var d := _is_same_autotile(x + dx, y + dy, tid)
			var pattern_row := _resolve_autotile_pattern_row(v, h, d)
			pattern_row = mini(pattern_row, max_pattern_row)

			var src_rect := Rect2(
				frame_x + float(qx) * half,
				float(pattern_row * ts) + float(qy) * half,
				half,
				half
			)
			var dst_rect := Rect2(
				float(x * ts) + float(qx) * half,
				float(y * ts) + float(qy) * half,
				half,
				half
			)
			draw_texture_rect_region(auto_tex, dst_rect, src_rect)


func _is_same_autotile(nx: int, ny: int, tid: int) -> bool:
	var npos := map_data.wrap_pos(Vector2i(nx, ny))
	if not map_data.is_in_bounds(npos):
		return true
	return map_data.get_tile(layer_index, npos) == tid


static func _resolve_autotile_pattern_row(v: bool, h: bool, d: bool) -> int:
	if not v and not h:
		return 0 # 1コマ目: 中央への接続
	if v and not h:
		return 1 # 2コマ目: 縦方向への接続
	if not v and h:
		return 2 # 3コマ目: 横方向への接続
	if not d:
		return 3 # 4コマ目: 外向きの接続
	return 4     # 5コマ目: 周囲が塗りつぶされた状態
