extends Control
class_name EnemyTroopPreviewControl

## 敵グループDB用のリアルタイム配置プレビューUI。
## 戦闘画面の敵描画領域 (1256 x 320 基準) をアスペクト比維持で縮小描画し、
## 敵1～10スロットの足元（下端中央）基準座標（未設定の空スロットには「✕」入りの「□」プレースホルダー）を表示する。
## バトラーに設定された色相・彩度・明度・R/G/B（EnemyGraphicHelper シェーダー）も戦闘画面と同一に反映する。

const BATTLE_FIELD_SIZE := Vector2(1256.0, 320.0)
const PLACEHOLDER_BOX_SIZE := 56.0

var _troop: EnemyTroopData = null
var _battler_db: BattlerDatabase = null
var _slot_nodes: Array[Control] = []
var _slot_textures: Array[TextureRect] = []
var _slot_overlays: Array[Control] = []
var _slot_draw_data: Array[Dictionary] = []
var _slot_nodes_initialized: bool = false


func _ready() -> void:
	custom_minimum_size = Vector2(640.0, 220.0)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clip_contents = true
	_ensure_slot_nodes()
	resized.connect(queue_redraw)


func set_preview_data(troop: EnemyTroopData, battler_db: BattlerDatabase) -> void:
	_troop = troop
	_battler_db = battler_db
	_ensure_slot_nodes()
	_refresh_slot_visuals()
	queue_redraw()


func _refresh_slot_visuals() -> void:
	var canvas_rect := _compute_canvas_rect()
	var scale_factor := canvas_rect.size.x / BATTLE_FIELD_SIZE.x
	var font_sz := maxi(10, int(round(12.0 * maxf(0.75, scale_factor))))
	var small_sz := maxi(9, int(round(10.0 * maxf(0.75, scale_factor))))
	_sync_slot_visuals(canvas_rect, scale_factor, font_sz, small_sz)


func get_slot_texture_rect(slot_index: int) -> TextureRect:
	_ensure_slot_nodes()
	if slot_index < 0 or slot_index >= _slot_textures.size():
		return null
	return _slot_textures[slot_index]


func _ensure_slot_nodes() -> void:
	if _slot_nodes_initialized:
		return
	_slot_nodes_initialized = true
	_slot_nodes.clear()
	_slot_textures.clear()
	_slot_overlays.clear()
	_slot_draw_data.clear()

	for i in range(EnemyTroopData.MAX_TROOP_ENEMIES):
		var slot_root := Control.new()
		slot_root.name = "PreviewSlot_%02d" % (i + 1)
		slot_root.set_anchors_preset(Control.PRESET_FULL_RECT)
		slot_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot_root.z_as_relative = true
		add_child(slot_root)

		# 敵画像本体（色相・彩度・明度・R/G/Bシェーダー適用対象）
		var trect := TextureRect.new()
		trect.name = "EnemyTexture"
		trect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		trect.stretch_mode = TextureRect.STRETCH_SCALE
		trect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		trect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		trect.visible = false
		slot_root.add_child(trect)

		# 枠線・プレースホルダー・ラベル・足元マーカー描画用オーバーレイ（シェーダー影響外）
		var overlay := Control.new()
		overlay.name = "SlotOverlay"
		overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
		overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var idx := i
		overlay.draw.connect(func() -> void:
			_draw_slot_overlay(overlay, idx)
		)
		slot_root.add_child(overlay)

		_slot_nodes.append(slot_root)
		_slot_textures.append(trect)
		_slot_overlays.append(overlay)
		_slot_draw_data.append({})


static func get_default_slot_position(slot_index: int) -> Vector2:
	# 前列（下段）: スロット1〜5 (0..4) / 後列（上段）: スロット6〜10 (5..9)
	var row: int = slot_index / 5
	var col: int = slot_index % 5
	var x: float = BATTLE_FIELD_SIZE.x * ((float(col) + 1.0) / 6.0)
	var y: float = 264.0 if row == 0 else 136.0
	return Vector2(round(x), round(y))


static func sort_slot_draw_entries(entries: Array[Dictionary]) -> void:
	# Y座標（足元基準）が大きいほど手前（配列の後ろ）に描画する。同値時はスロット番号が大きい方が手前。
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ay: float = (a["logical_pos"] as Vector2).y
		var by: float = (b["logical_pos"] as Vector2).y
		if not is_equal_approx(ay, by):
			return ay < by
		return int(a["slot_index"]) < int(b["slot_index"])
	)


func _get_effective_slot_position(slot_index: int) -> Vector2:
	if _troop != null and _troop.has_custom_enemy_position(slot_index):
		return _troop.get_enemy_position(slot_index)
	return get_default_slot_position(slot_index)


func _compute_canvas_rect() -> Rect2:
	var pad := Vector2(10.0, 10.0)
	var avail := Vector2(maxf(64.0, size.x - pad.x * 2.0), maxf(48.0, size.y - pad.y * 2.0))
	var scale_ratio := minf(avail.x / BATTLE_FIELD_SIZE.x, avail.y / BATTLE_FIELD_SIZE.y)
	var draw_size := BATTLE_FIELD_SIZE * scale_ratio
	var origin := (size - draw_size) * 0.5
	return Rect2(origin, draw_size)


func _draw() -> void:
	_ensure_slot_nodes()

	var bg_rect := Rect2(Vector2.ZERO, size)
	draw_rect(bg_rect, Color(0.06, 0.08, 0.13, 1.0), true)

	var canvas_rect := _compute_canvas_rect()
	var scale_factor := canvas_rect.size.x / BATTLE_FIELD_SIZE.x

	# 戦闘フィールド枠と背景
	draw_rect(canvas_rect, Color(0.10, 0.13, 0.20, 1.0), true)

	# 補助グリッド（100px間隔）
	var grid_col := Color(0.24, 0.30, 0.42, 0.35)
	var gx := 100.0
	while gx < BATTLE_FIELD_SIZE.x:
		var sx := canvas_rect.position.x + gx * scale_factor
		draw_line(Vector2(sx, canvas_rect.position.y), Vector2(sx, canvas_rect.end.y), grid_col, 1.0)
		gx += 100.0
	var gy := 80.0
	while gy < BATTLE_FIELD_SIZE.y:
		var sy := canvas_rect.position.y + gy * scale_factor
		draw_line(Vector2(canvas_rect.position.x, sy), Vector2(canvas_rect.end.x, sy), grid_col, 1.0)
		gy += 80.0

	draw_rect(canvas_rect, Color(0.45, 0.62, 0.85, 0.9), false, 1.5)

	var font: Font = ThemeDB.fallback_font
	var font_sz := maxi(10, int(round(12.0 * maxf(0.75, scale_factor))))
	var small_sz := maxi(9, int(round(10.0 * maxf(0.75, scale_factor))))

	if font != null:
		draw_string(
			font,
			canvas_rect.position + Vector2(6.0, 14.0),
			"戦闘フィールド基準サイズ: %.0f x %.0f（足元・下端中央基準 / 緑=自動判定・橙=手動設定）" % [BATTLE_FIELD_SIZE.x, BATTLE_FIELD_SIZE.y],
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			small_sz,
			Color(0.68, 0.80, 0.96, 0.85)
		)

	_draw_formation_guides(canvas_rect, scale_factor, font, small_sz)
	_sync_slot_visuals(canvas_rect, scale_factor, font_sz, small_sz)


func _draw_formation_guides(canvas_rect: Rect2, scale_factor: float, font: Font, small_sz: int) -> void:
	if _troop == null:
		return
	var fdict: Dictionary = _troop.compute_effective_formations(false)
	var rows: PackedInt32Array = fdict.get("rows", PackedInt32Array())
	var cols: PackedInt32Array = fdict.get("cols", PackedInt32Array())
	if rows.is_empty() or cols.is_empty():
		return

	var row_points: Dictionary = {}
	var col_points: Dictionary = {}
	for i in range(EnemyTroopData.MAX_TROOP_ENEMIES):
		var raw_id := _troop.enemy_ids[i].strip_edges() if i < _troop.enemy_ids.size() else ""
		if raw_id.is_empty():
			continue
		var lpos := _get_effective_slot_position(i)
		var fpos := canvas_rect.position + lpos * scale_factor
		var r := int(rows[i]) if i < rows.size() else 0
		var c := int(cols[i]) if i < cols.size() else 0
		if not row_points.has(r):
			row_points[r] = []
		(row_points[r] as Array).append(fpos)
		if not col_points.has(c):
			col_points[c] = []
		(col_points[c] as Array).append(fpos)

	# 同じ横列（row）の水平ガイドラインとラベル
	var row_colors: Array[Color] = [
		Color(0.35, 0.85, 0.65, 0.42),
		Color(0.55, 0.72, 1.0, 0.42),
		Color(0.88, 0.65, 1.0, 0.42),
		Color(1.0, 0.75, 0.45, 0.42),
	]
	var sorted_rows: Array = row_points.keys()
	sorted_rows.sort()
	for r_var in sorted_rows:
		var r := int(r_var)
		var pts: Array = row_points[r]
		var avg_y := 0.0
		for p in pts:
			avg_y += (p as Vector2).y
		avg_y /= maxf(1.0, float(pts.size()))
		var rcol: Color = row_colors[r % row_colors.size()]
		draw_line(Vector2(canvas_rect.position.x + 2.0, avg_y), Vector2(canvas_rect.end.x - 2.0, avg_y), rcol, 1.2)
		if font != null:
			var rlabel := "横%d(前)" % (r + 1) if r == 0 else ("横%d(後)" % (r + 1) if r == 1 else "横%d" % (r + 1))
			draw_string(font, Vector2(canvas_rect.position.x + 6.0, avg_y - 4.0), rlabel, HORIZONTAL_ALIGNMENT_LEFT, -1, small_sz, Color(rcol.r, rcol.g, rcol.b, 0.95))

	# 同じ縦列（col）の接続線とラベル
	var col_colors: Array[Color] = [
		Color(0.95, 0.85, 0.35, 0.45),
		Color(0.45, 0.92, 0.95, 0.45),
		Color(0.98, 0.55, 0.72, 0.45),
		Color(0.68, 0.95, 0.52, 0.45),
		Color(0.85, 0.68, 1.0, 0.45),
	]
	var sorted_cols: Array = col_points.keys()
	sorted_cols.sort()
	for c_var in sorted_cols:
		var c := int(c_var)
		var pts: Array = col_points[c]
		var ccol: Color = col_colors[c % col_colors.size()]
		if pts.size() >= 2:
			pts.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.y < b.y)
			for k in range(pts.size() - 1):
				draw_dashed_line(pts[k] as Vector2, pts[k + 1] as Vector2, ccol, 1.5, 5.0)
		var avg_x := 0.0
		var top_y := canvas_rect.end.y
		for p in pts:
			var pv := p as Vector2
			avg_x += pv.x
			top_y = minf(top_y, pv.y)
		avg_x /= maxf(1.0, float(pts.size()))
		if font != null:
			draw_string(font, Vector2(avg_x - 24.0, canvas_rect.position.y + 28.0), "縦%d" % (c + 1), HORIZONTAL_ALIGNMENT_CENTER, 48.0, small_sz, Color(ccol.r, ccol.g, ccol.b, 0.95))


func _sync_slot_visuals(canvas_rect: Rect2, scale_factor: float, font_sz: int, small_sz: int) -> void:
	if _troop == null:
		for i in range(_slot_nodes.size()):
			_slot_nodes[i].visible = false
			_slot_textures[i].texture = null
			_slot_textures[i].material = null
			_slot_textures[i].visible = false
			_slot_draw_data[i] = {}
			_slot_overlays[i].queue_redraw()
		return

	var enemy_ids: PackedStringArray = _troop.enemy_ids
	var fdict: Dictionary = _troop.compute_effective_formations(false)
	var f_rows: PackedInt32Array = fdict.get("rows", PackedInt32Array())
	var f_cols: PackedInt32Array = fdict.get("cols", PackedInt32Array())
	var f_row_auto: Array = fdict.get("row_auto", [])
	var f_col_auto: Array = fdict.get("col_auto", [])
	var draw_entries: Array[Dictionary] = []
	for i in range(EnemyTroopData.MAX_TROOP_ENEMIES):
		var logical_pos := _get_effective_slot_position(i)
		var is_custom := _troop.has_custom_enemy_position(i)
		var raw_id := enemy_ids[i].strip_edges() if i < enemy_ids.size() else ""
		draw_entries.append({
			"slot_index": i,
			"logical_pos": logical_pos,
			"is_custom": is_custom,
			"raw_id": raw_id,
		})
	sort_slot_draw_entries(draw_entries)

	for order_idx in range(draw_entries.size()):
		var entry: Dictionary = draw_entries[order_idx]
		var i: int = int(entry["slot_index"])
		var logical_pos: Vector2 = entry["logical_pos"] as Vector2
		var is_custom: bool = bool(entry["is_custom"])
		var raw_id: String = str(entry["raw_id"])
		var feet_pos := canvas_rect.position + logical_pos * scale_factor

		var slot_root := _slot_nodes[i]
		var trect := _slot_textures[i]
		var overlay := _slot_overlays[i]
		var f_row: int = int(f_rows[i]) if i < f_rows.size() else (i / 5)
		var f_col: int = int(f_cols[i]) if i < f_cols.size() else (i % 5)
		var is_row_auto: bool = bool(f_row_auto[i]) if i < f_row_auto.size() else true
		var is_col_auto: bool = bool(f_col_auto[i]) if i < f_col_auto.size() else true
		var is_manual_any: bool = (not is_row_auto) or (not is_col_auto)
		slot_root.visible = true
		if slot_root.z_index != order_idx:
			slot_root.z_index = order_idx
		if slot_root.get_index() != order_idx:
			move_child(slot_root, order_idx)

		if raw_id.is_empty():
			trect.texture = null
			trect.material = null
			trect.visible = false
			_slot_draw_data[i] = {
				"mode": "empty",
				"feet_pos": feet_pos,
				"scale_factor": scale_factor,
				"slot_index": i,
				"logical_pos": logical_pos,
				"is_custom": is_custom,
				"font_sz": font_sz,
				"small_sz": small_sz,
				"f_row": f_row,
				"f_col": f_col,
				"is_row_auto": is_row_auto,
				"is_col_auto": is_col_auto,
				"is_manual_any": is_manual_any,
			}
			overlay.queue_redraw()
			continue

		var grp_idx := EnemyTroopData.get_random_group_index_from_token(raw_id)
		if grp_idx >= 1 and grp_idx <= 3:
			trect.texture = null
			trect.material = null
			trect.visible = false
			_slot_draw_data[i] = {
				"mode": "random",
				"feet_pos": feet_pos,
				"scale_factor": scale_factor,
				"slot_index": i,
				"group_index": grp_idx,
				"logical_pos": logical_pos,
				"is_custom": is_custom,
				"font_sz": font_sz,
				"small_sz": small_sz,
				"f_row": f_row,
				"f_col": f_col,
				"is_row_auto": is_row_auto,
				"is_col_auto": is_col_auto,
				"is_manual_any": is_manual_any,
			}
			overlay.queue_redraw()
			continue

		var battler: BattlerData = _battler_db.get_battler_by_id(raw_id) if _battler_db != null else null
		var tex: Texture2D = null
		var sc := 1.0
		var display_name := raw_id
		if battler != null:
			display_name = battler.display_name
			sc = EnemyGraphicHelper.get_enemy_scale(battler)
			if not battler.enemy_graphic_path.strip_edges().is_empty():
				tex = EnemyGraphicHelper.load_enemy_texture(battler.enemy_graphic_path)

		var draw_size := Vector2(PLACEHOLDER_BOX_SIZE, PLACEHOLDER_BOX_SIZE) * scale_factor
		if tex != null:
			var raw_w := maxf(16.0, float(tex.get_width()) * sc)
			var raw_h := maxf(16.0, float(tex.get_height()) * sc)
			var max_w := BATTLE_FIELD_SIZE.x - 32.0
			var max_h := BATTLE_FIELD_SIZE.y - 56.0
			var fit := minf(1.0, minf(max_w / raw_w, max_h / raw_h))
			draw_size = Vector2(raw_w * fit, raw_h * fit) * scale_factor

		var rect := Rect2(feet_pos.x - draw_size.x * 0.5, feet_pos.y - draw_size.y, draw_size.x, draw_size.y)
		if tex != null:
			trect.texture = tex
			trect.position = rect.position
			trect.size = rect.size
			trect.visible = true
			EnemyGraphicHelper.apply_color_material(trect, battler)
		else:
			trect.texture = null
			trect.material = null
			trect.visible = false

		_slot_draw_data[i] = {
			"mode": "enemy",
			"has_tex": tex != null,
			"rect": rect,
			"feet_pos": feet_pos,
			"scale_factor": scale_factor,
			"slot_index": i,
			"display_name": display_name,
			"logical_pos": logical_pos,
			"is_custom": is_custom,
			"font_sz": font_sz,
			"small_sz": small_sz,
			"f_row": f_row,
			"f_col": f_col,
			"is_row_auto": is_row_auto,
			"is_col_auto": is_col_auto,
			"is_manual_any": is_manual_any,
		}
		overlay.queue_redraw()


func _draw_slot_overlay(overlay: Control, slot_index: int) -> void:
	if slot_index < 0 or slot_index >= _slot_draw_data.size():
		return
	var data: Dictionary = _slot_draw_data[slot_index]
	if data.is_empty():
		return
	var font: Font = ThemeDB.fallback_font
	var mode := str(data.get("mode", ""))
	var feet_pos: Vector2 = data.get("feet_pos", Vector2.ZERO) as Vector2
	var scale_factor: float = float(data.get("scale_factor", 1.0))
	var logical_pos: Vector2 = data.get("logical_pos", Vector2.ZERO) as Vector2
	var is_custom: bool = bool(data.get("is_custom", false))
	var font_sz: int = int(data.get("font_sz", 12))
	var small_sz: int = int(data.get("small_sz", 10))
	var f_row: int = int(data.get("f_row", 0))
	var f_col: int = int(data.get("f_col", 0))
	var is_manual_any: bool = bool(data.get("is_manual_any", false))

	match mode:
		"empty":
			_draw_empty_slot_placeholder(overlay, feet_pos, scale_factor, slot_index, logical_pos, is_custom, font, small_sz)
		"random":
			_draw_random_group_slot(overlay, feet_pos, scale_factor, slot_index, int(data.get("group_index", 1)), logical_pos, is_custom, font, font_sz, small_sz)
			_draw_formation_badge(overlay, feet_pos, small_sz, f_row, f_col, is_manual_any, font)
		"enemy":
			var rect: Rect2 = data.get("rect", Rect2()) as Rect2
			var has_tex: bool = bool(data.get("has_tex", false))
			var display_name: String = str(data.get("display_name", ""))
			_draw_enemy_slot_overlay(overlay, rect, feet_pos, slot_index, display_name, has_tex, logical_pos, is_custom, font, font_sz, small_sz)
			_draw_formation_badge(overlay, feet_pos, small_sz, f_row, f_col, is_manual_any, font)


func _draw_formation_badge(
		canvas: CanvasItem,
		feet_pos: Vector2,
		small_sz: int,
		f_row: int,
		f_col: int,
		is_manual: bool,
		font: Font) -> void:
	if font == null:
		return
	var badge_sz := maxi(8, small_sz - 1)
	var tag := "手動" if is_manual else "自動"
	var text := "横%d・縦%d %s" % [f_row + 1, f_col + 1, tag]
	var bg_col := Color(0.55, 0.30, 0.06, 0.90) if is_manual else Color(0.08, 0.32, 0.28, 0.90)
	var bd_col := Color(1.0, 0.72, 0.28, 0.95) if is_manual else Color(0.42, 0.92, 0.78, 0.95)
	var w := maxf(68.0, float(text.length()) * float(badge_sz) * 0.78)
	var h := float(badge_sz) + 5.0
	var bx := feet_pos.x - w * 0.5
	var by := feet_pos.y + float(small_sz) + 4.0
	var brect := Rect2(bx, by, w, h)
	canvas.draw_rect(brect, bg_col, true)
	canvas.draw_rect(brect, bd_col, false, 1.0)
	canvas.draw_string(font, Vector2(bx, by + float(badge_sz) + 1.0), text, HORIZONTAL_ALIGNMENT_CENTER, w, badge_sz, Color(1.0, 0.98, 0.92, 1.0))


func _draw_feet_origin_marker(canvas: CanvasItem, feet_pos: Vector2, color: Color) -> void:
	canvas.draw_line(feet_pos + Vector2(-8.0, 0.0), feet_pos + Vector2(8.0, 0.0), color, 1.8)
	canvas.draw_line(feet_pos + Vector2(0.0, -4.0), feet_pos + Vector2(0.0, 4.0), color, 1.8)
	canvas.draw_circle(feet_pos, 2.5, color)


func _draw_empty_slot_placeholder(
		canvas: CanvasItem,
		feet_pos: Vector2,
		scale_factor: float,
		slot_index: int,
		logical_pos: Vector2,
		is_custom: bool,
		font: Font,
		small_sz: int) -> void:
	var box_sz := maxf(24.0, PLACEHOLDER_BOX_SIZE * scale_factor)
	var half := box_sz * 0.5
	var rect := Rect2(feet_pos.x - half, feet_pos.y - box_sz, box_sz, box_sz)
	var fill_col := Color(0.18, 0.20, 0.26, 0.55)
	var border_col := Color(0.75, 0.80, 0.90, 0.78) if is_custom else Color(0.55, 0.60, 0.70, 0.58)
	canvas.draw_rect(rect, fill_col, true)
	canvas.draw_rect(rect, border_col, false, 1.5)
	# □ の中の ✕ 印
	canvas.draw_line(rect.position + Vector2(4.0, 4.0), rect.end - Vector2(4.0, 4.0), border_col, 1.5)
	canvas.draw_line(Vector2(rect.end.x - 4.0, rect.position.y + 4.0), Vector2(rect.position.x + 4.0, rect.end.y - 4.0), border_col, 1.5)
	_draw_feet_origin_marker(canvas, feet_pos, border_col)
	if font != null:
		var lbl := "空%02d" % (slot_index + 1)
		canvas.draw_string(font, Vector2(rect.position.x - 10.0, rect.position.y - 3.0), lbl, HORIZONTAL_ALIGNMENT_CENTER, box_sz + 20.0, small_sz, Color(0.78, 0.82, 0.90, 0.9))
		if is_custom:
			canvas.draw_string(font, Vector2(rect.position.x - 18.0, feet_pos.y + small_sz + 2.0), "(%.0f,%.0f)" % [logical_pos.x, logical_pos.y], HORIZONTAL_ALIGNMENT_CENTER, box_sz + 36.0, maxi(8, small_sz - 1), Color(0.65, 0.76, 0.92, 0.8))


func _draw_random_group_slot(
		canvas: CanvasItem,
		feet_pos: Vector2,
		scale_factor: float,
		slot_index: int,
		group_index: int,
		logical_pos: Vector2,
		is_custom: bool,
		font: Font,
		font_sz: int,
		small_sz: int) -> void:
	var box_sz := maxf(30.0, PLACEHOLDER_BOX_SIZE * scale_factor)
	var half := box_sz * 0.5
	var rect := Rect2(feet_pos.x - half, feet_pos.y - box_sz, box_sz, box_sz)
	var fill_col := Color(0.28, 0.22, 0.44, 0.85)
	var border_col := Color(0.82, 0.68, 1.0, 0.95) if is_custom else Color(0.68, 0.55, 0.88, 0.85)
	canvas.draw_rect(rect, fill_col, true)
	canvas.draw_rect(rect, border_col, false, 2.0)
	_draw_feet_origin_marker(canvas, feet_pos, border_col)
	if font != null:
		canvas.draw_string(font, Vector2(rect.position.x, rect.position.y + half + font_sz * 0.35), "R%d" % group_index, HORIZONTAL_ALIGNMENT_CENTER, box_sz, font_sz, Color(0.95, 0.90, 1.0, 1.0))
		canvas.draw_string(font, Vector2(rect.position.x - 16.0, rect.position.y - 3.0), "敵%02d[R%d]" % [slot_index + 1, group_index], HORIZONTAL_ALIGNMENT_CENTER, box_sz + 32.0, small_sz, Color(0.92, 0.84, 1.0, 0.95))
		canvas.draw_string(font, Vector2(rect.position.x - 18.0, feet_pos.y + small_sz + 2.0), "(%.0f,%.0f)" % [logical_pos.x, logical_pos.y], HORIZONTAL_ALIGNMENT_CENTER, box_sz + 36.0, maxi(8, small_sz - 1), Color(0.75, 0.84, 0.96, 0.85))


func _draw_enemy_slot_overlay(
		canvas: CanvasItem,
		rect: Rect2,
		feet_pos: Vector2,
		slot_index: int,
		display_name: String,
		has_tex: bool,
		logical_pos: Vector2,
		is_custom: bool,
		font: Font,
		font_sz: int,
		small_sz: int) -> void:
	var border_col := Color(0.98, 0.78, 0.35, 0.95) if is_custom else Color(0.50, 0.82, 0.98, 0.75)

	if has_tex:
		canvas.draw_rect(rect, border_col, false, 1.5)
	else:
		canvas.draw_rect(rect, Color(0.32, 0.16, 0.20, 0.88), true)
		canvas.draw_rect(rect, border_col, false, 1.5)
		if font != null:
			canvas.draw_string(font, Vector2(rect.position.x, rect.position.y + rect.size.y * 0.5 + font_sz * 0.35), display_name.left(3), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, font_sz, Color(1.0, 0.92, 0.92, 1.0))

	_draw_feet_origin_marker(canvas, feet_pos, border_col)

	if font != null:
		var lbl := "敵%02d:%s" % [slot_index + 1, display_name.left(6)]
		canvas.draw_string(font, Vector2(feet_pos.x - 56.0, rect.position.y - 3.0), lbl, HORIZONTAL_ALIGNMENT_CENTER, 112.0, small_sz, Color(1.0, 0.96, 0.85, 0.98))
		canvas.draw_string(font, Vector2(feet_pos.x - 42.0, feet_pos.y + small_sz + 2.0), "(%.0f,%.0f)" % [logical_pos.x, logical_pos.y], HORIZONTAL_ALIGNMENT_CENTER, 84.0, maxi(8, small_sz - 1), border_col)
