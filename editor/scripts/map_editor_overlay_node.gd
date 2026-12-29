extends Node2D
class_name MapEditorOverlayNode

## マップエディター用のグリッド線・通行記号・リージョン・プレイヤー開始位置・乗り物初期位置・イベント枠を描画するオーバーレイノード。

var map_data: MapData = null
var tileset_data: MapTilesetData = null
var system_db: GameSystemDatabase = null
var show_grid: bool = true
var show_passability_overlay: bool = false
var show_region_overlay: bool = false
var selected_event_index: int = -1
var selected_page_index: int = 0
var hover_tile: Vector2i = Vector2i(-1, -1)
var rect_preview_active: bool = false
var rect_preview_start: Vector2i = Vector2i.ZERO
var rect_preview_end: Vector2i = Vector2i.ZERO
var rect_preview_erase: bool = false


## リージョン番号 (1〜255) に対応する視認しやすい半透明カラーを返す。
static func get_region_color(region_id: int, alpha: float = 0.42) -> Color:
	if region_id <= 0:
		return Color(0.0, 0.0, 0.0, 0.0)
	var hue := fmod(float(region_id - 1) * 0.38196601125, 1.0)
	var sat := 0.72 if ((region_id / 8) % 2 == 0) else 0.88
	var val := 0.92 if ((region_id / 16) % 2 == 0) else 0.76
	return Color.from_hsv(hue, sat, val, alpha)


func _draw() -> void:
	if map_data == null:
		return
	var ts := tileset_data.tile_size if tileset_data != null else 32
	var w := map_data.width
	var h := map_data.height
	var font := ThemeDB.fallback_font

	# リージョン半透明色分け＋番号表示
	if show_region_overlay:
		for y in range(h):
			for x in range(w):
				var rid := map_data.get_region(Vector2i(x, y))
				if rid <= 0:
					continue
				var r_rect := Rect2(x * ts, y * ts, ts, ts)
				var fill_c := get_region_color(rid, 0.42)
				var edge_c := Color(fill_c.r, fill_c.g, fill_c.b, 0.92)
				draw_rect(r_rect, fill_c, true)
				draw_rect(Rect2(r_rect.position + Vector2(0.5, 0.5), r_rect.size - Vector2(1.0, 1.0)), edge_c, false, 1.0)
				if font != null:
					var num_txt := str(rid)
					var fsize := 11 if num_txt.length() <= 2 else 9
					var text_pos := Vector2(x * ts + 2, y * ts + ts * 0.65)
					draw_string(font, text_pos + Vector2(1, 1), num_txt, HORIZONTAL_ALIGNMENT_CENTER, ts - 4, fsize, Color(0.0, 0.0, 0.0, 0.9))
					draw_string(font, text_pos, num_txt, HORIZONTAL_ALIGNMENT_CENTER, ts - 4, fsize, Color(1.0, 1.0, 1.0, 0.98))

	# マップ外枠
	draw_rect(Rect2(0, 0, w * ts, h * ts), Color(0.75, 0.85, 1.0, 0.7), false, 1.5)

	if show_grid:
		var grid_col := Color(1.0, 1.0, 1.0, 0.18)
		for x in range(1, w):
			draw_line(Vector2(x * ts, 0), Vector2(x * ts, h * ts), grid_col, 1.0)
		for y in range(1, h):
			draw_line(Vector2(0, y * ts), Vector2(w * ts, y * ts), grid_col, 1.0)

	if show_passability_overlay and tileset_data != null and font != null:
		for y in range(h):
			for x in range(w):
				var pos := Vector2i(x, y)
				var eff := map_data.get_effective_passability(pos, tileset_data)
				var has_over := false
				for l in [1, 2, 3]:
					var tid := map_data.get_tile(l, pos)
					if (tid >= 0 or MapTilesetData.is_autotile_id(tid)) and tileset_data.get_passability(tid) == MapTilesetData.Passability.OVER:
						has_over = true
						break
				var sym := "✕"
				var col := Color(1.0, 0.42, 0.42)
				if eff >= 0:
					if eff == MapTilesetData.Passability.ALLOW and has_over:
						sym = "☆"
						col = Color(1.0, 0.92, 0.35)
					else:
						sym = MapTilesetData.get_passability_symbol(eff)
						col = TilesetPaletteControl._pass_color(eff)
				draw_string(font, Vector2(x * ts + 8, y * ts + 22), sym, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, col)
				if map_data.is_counter_tile_at(pos, tileset_data):
					draw_string(font, Vector2(x * ts + ts - 12, y * ts + 11), "◆", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.35, 0.9, 1.0))

	# プレイヤー開始位置マーカー
	var p_rect := Rect2(map_data.player_start_pos.x * ts + 2, map_data.player_start_pos.y * ts + 2, ts - 4, ts - 4)
	draw_rect(p_rect, Color(0.25, 0.8, 1.0, 0.95), false, 2.0)
	if font != null:
		draw_string(font, p_rect.position + Vector2(2, 12), "P", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.25, 0.8, 1.0))

	# 乗り物初期位置マーカー（システム設定がこのマップと一致する場合）
	if system_db != null:
		var cur_mid := map_data.map_id.strip_edges()
		if not cur_mid.is_empty():
			if system_db.ship_start_map_id.strip_edges() == cur_mid and system_db.ship_start_pos_x >= 0 and system_db.ship_start_pos_y >= 0:
				var sx := clampi(int(system_db.ship_start_pos_x), 0, maxi(0, w - 1))
				var sy := clampi(int(system_db.ship_start_pos_y), 0, maxi(0, h - 1))
				var s_rect := Rect2(sx * ts + 2, sy * ts + 2, ts - 4, ts - 4)
				draw_rect(s_rect, Color(0.25, 0.85, 1.0, 0.9), false, 1.8)
				if font != null:
					draw_string(font, s_rect.position + Vector2(2, 12), "船", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.35, 0.92, 1.0))
			if system_db.airship_start_map_id.strip_edges() == cur_mid and system_db.airship_start_pos_x >= 0 and system_db.airship_start_pos_y >= 0:
				var ax := clampi(int(system_db.airship_start_pos_x), 0, maxi(0, w - 1))
				var ay := clampi(int(system_db.airship_start_pos_y), 0, maxi(0, h - 1))
				var a_rect := Rect2(ax * ts + 2, ay * ts + 2, ts - 4, ts - 4)
				draw_rect(a_rect, Color(0.95, 0.85, 0.3, 0.9), false, 1.8)
				if font != null:
					draw_string(font, a_rect.position + Vector2(2, 12), "飛", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.92, 0.35))

	# イベントマーカー（接触判定拡張範囲も可視化）
	for i in range(map_data.events.size()):
		var ev := map_data.events[i]
		if ev == null:
			continue
		ev.ensure_pages_initialized()
		var is_sel := (i == selected_event_index)
		var page: MapEventPageData = null
		if is_sel and selected_page_index >= 0 and selected_page_index < ev.pages.size():
			page = ev.pages[selected_page_index]
		elif not ev.pages.is_empty():
			page = ev.pages[0]

		var border := Color(1.0, 0.85, 0.2) if is_sel else Color(1.0, 0.55, 0.25, 0.9)
		if page != null and (page.hit_expand_left > 0 or page.hit_expand_right > 0 or page.hit_expand_up > 0 or page.hit_expand_down > 0):
			var ex_rect := Rect2(
				(ev.grid_pos.x - page.hit_expand_left) * ts + 2,
				(ev.grid_pos.y - page.hit_expand_up) * ts + 2,
				(1 + page.hit_expand_left + page.hit_expand_right) * ts - 4,
				(1 + page.hit_expand_up + page.hit_expand_down) * ts - 4
			)
			draw_rect(ex_rect, Color(1.0, 0.82, 0.25, 0.16 if is_sel else 0.08), true)
			draw_rect(ex_rect, Color(1.0, 0.85, 0.25, 0.85 if is_sel else 0.45), false, 1.5)

		var e_rect := Rect2(ev.grid_pos.x * ts + 3, ev.grid_pos.y * ts + 3, ts - 6, ts - 6)
		draw_rect(e_rect, border, false, 2.5 if is_sel else 1.5)
		if font != null:
			draw_string(font, e_rect.position + Vector2(2, 22), "E%d" % (i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, border)

	# 四角形描画プレビュー
	if rect_preview_active and w > 0 and h > 0:
		var min_x := clampi(mini(rect_preview_start.x, rect_preview_end.x), 0, w - 1)
		var max_x := clampi(maxi(rect_preview_start.x, rect_preview_end.x), 0, w - 1)
		var min_y := clampi(mini(rect_preview_start.y, rect_preview_end.y), 0, h - 1)
		var max_y := clampi(maxi(rect_preview_start.y, rect_preview_end.y), 0, h - 1)
		var preview_rect := Rect2(
			min_x * ts,
			min_y * ts,
			(max_x - min_x + 1) * ts,
			(max_y - min_y + 1) * ts
		)
		var fill_col := Color(1.0, 0.35, 0.35, 0.28) if rect_preview_erase else Color(0.35, 0.85, 1.0, 0.25)
		var border_col := Color(1.0, 0.45, 0.45, 0.95) if rect_preview_erase else Color(0.45, 0.92, 1.0, 0.95)
		draw_rect(preview_rect, fill_col, true)
		draw_rect(preview_rect, border_col, false, 2.0)

	# ホバー中タイルのハイライト
	if map_data.is_in_bounds(hover_tile):
		var h_rect := Rect2(hover_tile.x * ts + 1, hover_tile.y * ts + 1, ts - 2, ts - 2)
		draw_rect(h_rect, Color(1.0, 1.0, 1.0, 0.75), false, 1.5)
