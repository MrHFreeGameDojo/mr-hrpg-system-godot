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
			"戦闘フィールド基準サイズ: %.0f x %.0f（足元・下端中央基準）" % [BATTLE_FIELD_SIZE.x, BATTLE_FIELD_SIZE.y],
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			small_sz,
			Color(0.68, 0.80, 0.96, 0.85)
		)

	_sync_slot_visuals(canvas_rect, scale_factor, font_sz, small_sz)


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

	match mode:
		"empty":
			_draw_empty_slot_placeholder(overlay, feet_pos, scale_factor, slot_index, logical_pos, is_custom, font, small_sz)
		"random":
			_draw_random_group_slot(overlay, feet_pos, scale_factor, slot_index, int(data.get("group_index", 1)), logical_pos, is_custom, font, font_sz, small_sz)
		"enemy":
			var rect: Rect2 = data.get("rect", Rect2()) as Rect2
			var has_tex: bool = bool(data.get("has_tex", false))
			var display_name: String = str(data.get("display_name", ""))
			_draw_enemy_slot_overlay(overlay, rect, feet_pos, slot_index, display_name, has_tex, logical_pos, is_custom, font, font_sz, small_sz)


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
