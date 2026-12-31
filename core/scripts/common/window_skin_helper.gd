extends RefCounted
class_name WindowSkinHelper

## 128×128 ウィンドウスキン画像（Window.png 準拠）の解決・キャッシュ・分割切り出し・
## カスタム描画ジオメトリ計算およびゲームランタイムUIへのスタイル適用を担う共通ヘルパー。

enum ArrowDirection {
	UP = 0,
	RIGHT = 1,
	DOWN = 2,
	LEFT = 3,
}

const IMAGE_EXTENSIONS: PackedStringArray = [".png", ".webp", ".jpg", ".jpeg"]

const SKIN_PIXEL_SIZE := 128
const QUADRANT_PIXEL_SIZE := 64
const SKIN_RENDER_SCALE := 1.5

# 領域①②: 左上 / 左下 64×64（上下左右3px内側に描画、①は透明度192/255、②は150%タイリング）
const BASE_RECT := Rect2i(0, 0, 64, 64)
const PATTERN_RECT := Rect2i(0, 64, 64, 64)
const INNER_INSET_PX := 3.0
const BASE_ALPHA := 192.0 / 255.0

# 領域③: 右上 64×64 枠・スクロール矢印（150%拡大描画）
const CORNER_SIZE := 16
const EDGE_LONG_SIZE := 32
const EDGE_THICK_SIZE := 16

const CORNER_TL_RECT := Rect2i(64, 0, 16, 16)
const CORNER_TR_RECT := Rect2i(112, 0, 16, 16)
const CORNER_BL_RECT := Rect2i(64, 48, 16, 16)
const CORNER_BR_RECT := Rect2i(112, 48, 16, 16)

const EDGE_TOP_RECT := Rect2i(80, 0, 32, 16)
const EDGE_BOTTOM_RECT := Rect2i(80, 48, 32, 16)
const EDGE_LEFT_RECT := Rect2i(64, 16, 16, 32)
const EDGE_RIGHT_RECT := Rect2i(112, 16, 16, 32)

# スクロール矢印 4方向（各16×16・時計回り: 上→右→下→左）
const ARROW_SIZE := 16
const ARROW_RECTS: Array[Rect2i] = [
	Rect2i(88, 16, 16, 16), # UP
	Rect2i(96, 24, 16, 16), # RIGHT
	Rect2i(88, 32, 16, 16), # DOWN
	Rect2i(80, 24, 16, 16), # LEFT
]

# 領域④: 右下 64×64 カーソル / ポーズサイン / 選択可能背景 / 選択不能背景（150%拡大描画）
const NINE_SLICE_BLOCK_SIZE := 32
const NINE_SLICE_BORDER_PX := 2
const CURSOR_ORIGIN := Vector2i(64, 64)
const SELECTABLE_ORIGIN := Vector2i(64, 96)
const DISABLED_ORIGIN := Vector2i(96, 96)

# ポーズサイン（96,64 から 32×32 を 16×16 × 2×2 に分割、左上→右上→左下→右下の順）
const PAUSE_FRAME_SIZE := 16
const PAUSE_FRAME_RECTS: Array[Rect2i] = [
	Rect2i(96, 64, 16, 16),  # 左上
	Rect2i(112, 64, 16, 16), # 右上
	Rect2i(96, 80, 16, 16),  # 左下
	Rect2i(112, 80, 16, 16), # 右下
]

const STYLEBOX_SCRIPT_PATH := "res://core/scripts/common/window_skin_stylebox.gd"
const PAUSE_SIGN_SCRIPT_PATH := "res://core/scripts/common/window_pause_sign.gd"
const SCROLL_ARROWS_SCRIPT_PATH := "res://core/scripts/common/window_scroll_arrows_overlay.gd"

const DEFAULT_OUTLINE_COLOR := Color(0.05, 0.08, 0.16, 0.94)
const DEFAULT_TEXT_COLOR := Color(0.95, 0.97, 1.0, 1.0)
const DEFAULT_DISABLED_TEXT_COLOR := Color(0.65, 0.69, 0.78, 0.90)

static var _texture_cache: Dictionary = {}
static var _bundle_cache: Dictionary = {}
static var _cached_stylebox_script: Script = null
static var _cached_pause_sign_script: Script = null
static var _cached_scroll_arrows_script: Script = null
static var runtime_window_skin_override: String = ""


static func clear_cache() -> void:
	_texture_cache.clear()
	_bundle_cache.clear()


static func set_runtime_window_skin_override(skin_path: String) -> void:
	runtime_window_skin_override = skin_path.strip_edges()


## 指定ノード配下の WindowSkinStyleBox 使用コントロールを再描画する。
static func refresh_window_skins_in_tree(root_node: Node) -> void:
	if root_node == null:
		return
	var stack: Array[Node] = [root_node]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is Control:
			var ctrl := cur as Control
			var has_skin_sb := false
			for slot_name: String in ["panel", "normal", "hover", "pressed", "focus", "disabled"]:
				if ctrl.has_theme_stylebox_override(slot_name):
					var sb := ctrl.get_theme_stylebox(slot_name)
					if sb is WindowSkinStyleBox:
						has_skin_sb = true
						break
			if has_skin_sb:
				ctrl.queue_redraw()
		for child: Node in cur.get_children():
			stack.append(child)


static func _has_image_extension(fname: String) -> bool:
	var lower := fname.to_lower()
	for ext: String in IMAGE_EXTENSIONS:
		if lower.ends_with(ext):
			return true
	return false


static func _extract_window_relative_path(raw_path: String) -> String:
	var norm := raw_path.strip_edges().replace("\\", "/")
	if norm.is_empty():
		return ""
	var marker := "/" + DatabaseStorage.WINDOW_REL_DIR
	var idx := norm.find(marker)
	if idx >= 0:
		return norm.substr(idx + marker.length())
	if norm.begins_with(DatabaseStorage.WINDOW_REL_DIR):
		return norm.substr(DatabaseStorage.WINDOW_REL_DIR.length())
	if not norm.begins_with("res://") and not norm.begins_with("user://") and not norm.contains("/"):
		return norm
	return norm.get_file()


static func resolve_window_skin_candidate_paths(image_path: String, game_id: String = "") -> PackedStringArray:
	var raw := image_path.strip_edges().replace("\\", "/")
	if raw.is_empty():
		raw = DatabaseStorage.DEFAULT_WINDOW_SKIN_PATH

	var gid := game_id if not game_id.is_empty() else DatabaseStorage.get_active_game_id()
	var rel := _extract_window_relative_path(raw)
	var out := PackedStringArray()

	# プロジェクト固有素材（user:// -> res://<game_id>/graphics/window/）を RTP より優先する
	if not rel.is_empty():
		var user_cand := DatabaseStorage.get_user_window_dir(gid) + rel
		var res_cand := DatabaseStorage.get_res_window_dir(gid) + rel
		if not out.has(user_cand):
			out.push_back(user_cand)
		if not out.has(res_cand):
			out.push_back(res_cand)

	if not out.has(raw):
		out.push_back(raw)

	if not rel.is_empty():
		var rtp_cand := DatabaseStorage.RTP_STANDARD_WINDOW_DIR + rel
		if not out.has(rtp_cand):
			out.push_back(rtp_cand)

	if not out.has(DatabaseStorage.DEFAULT_WINDOW_SKIN_PATH):
		out.push_back(DatabaseStorage.DEFAULT_WINDOW_SKIN_PATH)

	return out


static func _list_image_assets(dir_path: String) -> PackedStringArray:
	var files := PackedStringArray()
	if dir_path.is_empty():
		return files
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return files
	dir.include_hidden = false
	dir.include_navigational = false
	dir.list_dir_begin()
	var fname := dir.get_next()
	while not fname.is_empty():
		if not dir.current_is_dir() and not fname.ends_with(".import") and not fname.ends_with(".uid") and _has_image_extension(fname):
			files.push_back(dir_path + fname)
		fname = dir.get_next()
	dir.list_dir_end()
	files.sort()
	return files


static func list_window_skin_paths(game_id: String = "") -> PackedStringArray:
	var gid := game_id if not game_id.is_empty() else DatabaseStorage.get_active_game_id()
	var dirs: Array[String] = [
		DatabaseStorage.get_user_window_dir(gid),
		DatabaseStorage.get_res_window_dir(gid),
		DatabaseStorage.RTP_STANDARD_WINDOW_DIR,
	]
	var out := PackedStringArray()
	var seen := {}
	for dir_path: String in dirs:
		for full_path: String in _list_image_assets(dir_path):
			if not seen.has(full_path):
				seen[full_path] = true
				out.push_back(full_path)

	if VirtualGameDataLoader.is_active():
		for vfname: String in VirtualGameDataLoader.list_files_in_dir(DatabaseStorage.WINDOW_REL_DIR):
			if _has_image_extension(vfname):
				var vfull := DatabaseStorage.WINDOW_REL_DIR + vfname
				if not seen.has(vfull):
					seen[vfull] = true
					out.push_back(vfull)

	return out


static func format_window_skin_display_name(asset_path: String, game_id: String = "") -> String:
	var raw := asset_path.strip_edges()
	if raw.is_empty():
		return "(既定: Window.png)"
	var gid := game_id if not game_id.is_empty() else DatabaseStorage.get_active_game_id()
	var fname := raw.get_file()
	var user_dir := DatabaseStorage.get_user_window_dir(gid)
	var res_dir := DatabaseStorage.get_res_window_dir(gid)
	if raw.begins_with(user_dir):
		return "[%s/window] %s" % [gid, fname]
	if raw.begins_with(res_dir):
		return "[%s (res)/window] %s" % [gid, fname]
	if raw.begins_with(DatabaseStorage.RTP_STANDARD_WINDOW_DIR):
		return "[rtp/standard/window] %s" % fname
	if raw.begins_with(DatabaseStorage.WINDOW_REL_DIR):
		return "[pkg/window] %s" % fname
	return fname


static func resolve_active_window_skin_path(override_path: String = "") -> String:
	var trimmed := override_path.strip_edges()
	if not trimmed.is_empty():
		return trimmed
	var runtime_ov := runtime_window_skin_override.strip_edges()
	if not runtime_ov.is_empty():
		return runtime_ov
	var sys_db := DatabaseStorage.load_database(DatabaseStorage.SYSTEM_DB_FILE) as GameSystemDatabase
	if sys_db != null:
		var db_path := sys_db.window_skin_path.strip_edges()
		if not db_path.is_empty():
			return db_path
	return DatabaseStorage.DEFAULT_WINDOW_SKIN_PATH


static func load_window_skin_texture(skin_path: String = "", game_id: String = "") -> Texture2D:
	var raw := resolve_active_window_skin_path(skin_path).replace("\\", "/")
	var gid := game_id if not game_id.is_empty() else DatabaseStorage.get_active_game_id()
	var cache_key := "%s|%s" % [gid, raw]
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key] as Texture2D

	var tex: Texture2D = null
	if VirtualGameDataLoader.is_active():
		var rel := _extract_window_relative_path(raw)
		var v_candidates := PackedStringArray()
		if not rel.is_empty():
			v_candidates.push_back(DatabaseStorage.WINDOW_REL_DIR + rel)
		if raw.begins_with(DatabaseStorage.WINDOW_REL_DIR) and not v_candidates.has(raw):
			v_candidates.push_back(raw)
		for vp: String in v_candidates:
			if VirtualGameDataLoader.has_file(vp):
				tex = VirtualGameDataLoader.load_texture(vp)
				if tex != null:
					break

	if tex == null:
		for candidate: String in resolve_window_skin_candidate_paths(raw, gid):
			if ResourceLoader.exists(candidate):
				var loaded := ResourceLoader.load(candidate)
				if loaded is Texture2D:
					tex = loaded as Texture2D
					break
			var direct_tex := DatabaseStorage._load_image_texture_direct(candidate)
			if direct_tex != null:
				tex = direct_tex
				break

	_texture_cache[cache_key] = tex
	return tex


static func _make_slice_texture(img: Image, rect: Rect2i) -> ImageTexture:
	var sub := img.get_region(rect)
	return ImageTexture.create_from_image(sub)


static func _build_nine_slice_textures(img: Image, origin: Vector2i) -> Dictionary:
	var sx := origin.x
	var sy := origin.y
	var b := NINE_SLICE_BORDER_PX
	var c := NINE_SLICE_BLOCK_SIZE - b * 2
	return {
		"tl": _make_slice_texture(img, Rect2i(sx, sy, b, b)),
		"t": _make_slice_texture(img, Rect2i(sx + b, sy, c, b)),
		"tr": _make_slice_texture(img, Rect2i(sx + b + c, sy, b, b)),
		"l": _make_slice_texture(img, Rect2i(sx, sy + b, b, c)),
		"c": _make_slice_texture(img, Rect2i(sx + b, sy + b, c, c)),
		"r": _make_slice_texture(img, Rect2i(sx + b + c, sy + b, b, c)),
		"bl": _make_slice_texture(img, Rect2i(sx, sy + b + c, b, b)),
		"b": _make_slice_texture(img, Rect2i(sx + b, sy + b + c, c, b)),
		"br": _make_slice_texture(img, Rect2i(sx + b + c, sy + b + c, b, b)),
	}


static func get_skin_bundle(texture: Texture2D) -> Dictionary:
	if texture == null:
		return {}
	var tid := texture.get_instance_id()
	if _bundle_cache.has(tid):
		return _bundle_cache[tid] as Dictionary

	var img := texture.get_image()
	if img == null or img.is_empty():
		return {}
	if img.get_width() != SKIN_PIXEL_SIZE or img.get_height() != SKIN_PIXEL_SIZE:
		img = img.duplicate()
		img.resize(SKIN_PIXEL_SIZE, SKIN_PIXEL_SIZE, Image.INTERPOLATE_NEAREST)

	var bundle := {
		"source_texture": texture,
		"base": _make_slice_texture(img, BASE_RECT),
		"pattern": _make_slice_texture(img, PATTERN_RECT),
		"corner_tl": _make_slice_texture(img, CORNER_TL_RECT),
		"corner_tr": _make_slice_texture(img, CORNER_TR_RECT),
		"corner_bl": _make_slice_texture(img, CORNER_BL_RECT),
		"corner_br": _make_slice_texture(img, CORNER_BR_RECT),
		"edge_top": _make_slice_texture(img, EDGE_TOP_RECT),
		"edge_bottom": _make_slice_texture(img, EDGE_BOTTOM_RECT),
		"edge_left": _make_slice_texture(img, EDGE_LEFT_RECT),
		"edge_right": _make_slice_texture(img, EDGE_RIGHT_RECT),
		"arrows": [
			_make_slice_texture(img, ARROW_RECTS[ArrowDirection.UP]),
			_make_slice_texture(img, ARROW_RECTS[ArrowDirection.RIGHT]),
			_make_slice_texture(img, ARROW_RECTS[ArrowDirection.DOWN]),
			_make_slice_texture(img, ARROW_RECTS[ArrowDirection.LEFT]),
		],
		"cursor": _build_nine_slice_textures(img, CURSOR_ORIGIN),
		"selectable": _build_nine_slice_textures(img, SELECTABLE_ORIGIN),
		"disabled": _build_nine_slice_textures(img, DISABLED_ORIGIN),
		"pause_frames": [
			_make_slice_texture(img, PAUSE_FRAME_RECTS[0]),
			_make_slice_texture(img, PAUSE_FRAME_RECTS[1]),
			_make_slice_texture(img, PAUSE_FRAME_RECTS[2]),
			_make_slice_texture(img, PAUSE_FRAME_RECTS[3]),
		],
	}
	_bundle_cache[tid] = bundle
	return bundle


static func get_arrow_texture(dir: int, skin_path: String = "") -> Texture2D:
	var tex := load_window_skin_texture(skin_path)
	var bundle := get_skin_bundle(tex)
	if bundle.is_empty():
		return null
	var arrows: Array = bundle.get("arrows", [])
	if dir < 0 or dir >= arrows.size():
		return null
	return arrows[dir] as Texture2D


static func get_pause_frame_texture(frame_idx: int, skin_path: String = "") -> Texture2D:
	var tex := load_window_skin_texture(skin_path)
	var bundle := get_skin_bundle(tex)
	if bundle.is_empty():
		return null
	var frames: Array = bundle.get("pause_frames", [])
	if frames.is_empty():
		return null
	var safe_idx := posmod(frame_idx, frames.size())
	return frames[safe_idx] as Texture2D


## ウィンドウ本体（①ベース 3px内側・透明度192 / ②パターン 3px内側・150%タイリング / ③枠四隅・辺 150%拡大）の正確な描画コマンドを計算する。
static func compute_window_draw_ops(rect: Rect2, scale: float = SKIN_RENDER_SCALE) -> Dictionary:
	var x := rect.position.x
	var y := rect.position.y
	var w := rect.size.x
	var h := rect.size.y
	if w <= 0.0 or h <= 0.0:
		return {}

	var s := maxf(0.1, scale)
	var inset := INNER_INSET_PX
	var ix := x + inset
	var iy := y + inset
	var iw := maxf(0.0, w - inset * 2.0)
	var ih := maxf(0.0, h - inset * 2.0)
	var inner_rect := Rect2(ix, iy, iw, ih)

	var pat_dst_unit := float(QUADRANT_PIXEL_SIZE) * s
	var pattern_tiles: Array[Dictionary] = []
	if iw > 0.0 and ih > 0.0:
		var ty := 0.0
		while ty < ih:
			var tile_h := minf(pat_dst_unit, ih - ty)
			var src_tile_h := tile_h / s
			var tx := 0.0
			while tx < iw:
				var tile_w := minf(pat_dst_unit, iw - tx)
				var src_tile_w := tile_w / s
				pattern_tiles.append({
					"local_src": Rect2(0.0, 0.0, src_tile_w, src_tile_h),
					"sheet_src": Rect2(0.0, float(QUADRANT_PIXEL_SIZE), src_tile_w, src_tile_h),
					"dst": Rect2(ix + tx, iy + ty, tile_w, tile_h),
				})
				tx += pat_dst_unit
			ty += pat_dst_unit

	var corner_dst := float(CORNER_SIZE) * s
	var cw := minf(corner_dst, w * 0.5)
	var ch := minf(corner_dst, h * 0.5)
	var src_cw := cw / s
	var src_ch := ch / s
	var corners := {
		"tl": { "local_src": Rect2(0.0, 0.0, src_cw, src_ch), "sheet_src": Rect2(CORNER_TL_RECT), "dst": Rect2(x, y, cw, ch) },
		"tr": { "local_src": Rect2(float(CORNER_SIZE) - src_cw, 0.0, src_cw, src_ch), "sheet_src": Rect2(CORNER_TR_RECT), "dst": Rect2(x + w - cw, y, cw, ch) },
		"bl": { "local_src": Rect2(0.0, float(CORNER_SIZE) - src_ch, src_cw, src_ch), "sheet_src": Rect2(CORNER_BL_RECT), "dst": Rect2(x, y + h - ch, cw, ch) },
		"br": { "local_src": Rect2(float(CORNER_SIZE) - src_cw, float(CORNER_SIZE) - src_ch, src_cw, src_ch), "sheet_src": Rect2(CORNER_BR_RECT), "dst": Rect2(x + w - cw, y + h - ch, cw, ch) },
	}

	var edge_inner_w := maxf(0.0, w - cw * 2.0)
	var edge_inner_h := maxf(0.0, h - ch * 2.0)
	var edge_dst_long := float(EDGE_LONG_SIZE) * s

	var top_tiles: Array[Dictionary] = []
	var bottom_tiles: Array[Dictionary] = []
	if edge_inner_w > 0.0:
		var ox := 0.0
		while ox < edge_inner_w:
			var seg_w := minf(edge_dst_long, edge_inner_w - ox)
			var src_seg_w := seg_w / s
			top_tiles.append({
				"local_src": Rect2(0.0, 0.0, src_seg_w, src_ch),
				"sheet_src": Rect2(float(EDGE_TOP_RECT.position.x), float(EDGE_TOP_RECT.position.y), src_seg_w, src_ch),
				"dst": Rect2(x + cw + ox, y, seg_w, ch),
			})
			bottom_tiles.append({
				"local_src": Rect2(0.0, float(EDGE_THICK_SIZE) - src_ch, src_seg_w, src_ch),
				"sheet_src": Rect2(float(EDGE_BOTTOM_RECT.position.x), float(EDGE_BOTTOM_RECT.position.y) + (float(EDGE_THICK_SIZE) - src_ch), src_seg_w, src_ch),
				"dst": Rect2(x + cw + ox, y + h - ch, seg_w, ch),
			})
			ox += edge_dst_long

	var left_tiles: Array[Dictionary] = []
	var right_tiles: Array[Dictionary] = []
	if edge_inner_h > 0.0:
		var oy := 0.0
		while oy < edge_inner_h:
			var seg_h := minf(edge_dst_long, edge_inner_h - oy)
			var src_seg_h := seg_h / s
			left_tiles.append({
				"local_src": Rect2(0.0, 0.0, src_cw, src_seg_h),
				"sheet_src": Rect2(float(EDGE_LEFT_RECT.position.x), float(EDGE_LEFT_RECT.position.y), src_cw, src_seg_h),
				"dst": Rect2(x, y + ch + oy, cw, seg_h),
			})
			right_tiles.append({
				"local_src": Rect2(float(EDGE_THICK_SIZE) - src_cw, 0.0, src_cw, src_seg_h),
				"sheet_src": Rect2(float(EDGE_RIGHT_RECT.position.x) + (float(EDGE_THICK_SIZE) - src_cw), float(EDGE_RIGHT_RECT.position.y), src_cw, src_seg_h),
				"dst": Rect2(x + w - cw, y + ch + oy, cw, seg_h),
			})
			oy += edge_dst_long

	return {
		"inner_rect": inner_rect,
		"base_alpha": BASE_ALPHA,
		"base": { "sheet_src": Rect2(BASE_RECT), "dst": inner_rect },
		"pattern_tiles": pattern_tiles,
		"corners": corners,
		"edge_top": top_tiles,
		"edge_bottom": bottom_tiles,
		"edge_left": left_tiles,
		"edge_right": right_tiles,
	}


## カーソル / 選択可能背景 / 選択不能背景の 9スライス描画コマンド（150%拡大＝周囲3px枠）を計算する。
static func compute_nine_slice_ops(
		rect: Rect2,
		block_origin: Vector2i,
		block_size: int = NINE_SLICE_BLOCK_SIZE,
		border_px: int = NINE_SLICE_BORDER_PX,
		scale: float = SKIN_RENDER_SCALE) -> Array[Dictionary]:
	var w := rect.size.x
	var h := rect.size.y
	if w <= 0.0 or h <= 0.0:
		return []

	var x := rect.position.x
	var y := rect.position.y
	var b := float(border_px)
	var b_dst := b * maxf(0.1, scale)
	var c := float(block_size - border_px * 2)
	var mx := minf(b_dst, w * 0.5)
	var my := minf(b_dst, h * 0.5)
	var cw := maxf(0.0, w - mx * 2.0)
	var ch := maxf(0.0, h - my * 2.0)
	var sx := float(block_origin.x)
	var sy := float(block_origin.y)

	var ops: Array[Dictionary] = [
		{ "slice": "tl", "sheet_src": Rect2(sx, sy, b, b), "dst": Rect2(x, y, mx, my) },
		{ "slice": "tr", "sheet_src": Rect2(sx + b + c, sy, b, b), "dst": Rect2(x + w - mx, y, mx, my) },
		{ "slice": "bl", "sheet_src": Rect2(sx, sy + b + c, b, b), "dst": Rect2(x, y + h - my, mx, my) },
		{ "slice": "br", "sheet_src": Rect2(sx + b + c, sy + b + c, b, b), "dst": Rect2(x + w - mx, y + h - my, mx, my) },
	]
	if cw > 0.0:
		ops.append({ "slice": "t", "sheet_src": Rect2(sx + b, sy, c, b), "dst": Rect2(x + mx, y, cw, my) })
		ops.append({ "slice": "b", "sheet_src": Rect2(sx + b, sy + b + c, c, b), "dst": Rect2(x + mx, y + h - my, cw, my) })
	if ch > 0.0:
		ops.append({ "slice": "l", "sheet_src": Rect2(sx, sy + b, b, c), "dst": Rect2(x, y + my, mx, ch) })
		ops.append({ "slice": "r", "sheet_src": Rect2(sx + b + c, sy + b, b, c), "dst": Rect2(x + w - mx, y + my, mx, ch) })
	if cw > 0.0 and ch > 0.0:
		ops.append({ "slice": "c", "sheet_src": Rect2(sx + b, sy + b, c, c), "dst": Rect2(x + mx, y + my, cw, ch) })
	return ops


static func draw_window_to_canvas_item(
		to_canvas_item: RID,
		rect: Rect2,
		bundle: Dictionary,
		modulate: Color = Color.WHITE) -> void:
	if bundle.is_empty():
		return
	var ops := compute_window_draw_ops(rect, SKIN_RENDER_SCALE)
	if ops.is_empty():
		return

	var inner_rect: Rect2 = ops["inner_rect"]
	if inner_rect.size.x > 0.0 and inner_rect.size.y > 0.0:
		var base_tex := bundle.get("base", null) as Texture2D
		if base_tex != null:
			var base_mod := Color(modulate.r, modulate.g, modulate.b, modulate.a * float(ops.get("base_alpha", BASE_ALPHA)))
			RenderingServer.canvas_item_add_texture_rect(to_canvas_item, inner_rect, base_tex.get_rid(), false, base_mod)

		var pat_tex := bundle.get("pattern", null) as Texture2D
		if pat_tex != null:
			var pat_rid := pat_tex.get_rid()
			for tile: Dictionary in ops["pattern_tiles"]:
				RenderingServer.canvas_item_add_texture_rect_region(
					to_canvas_item,
					tile["dst"],
					pat_rid,
					tile["local_src"],
					modulate,
					false,
					true
				)

	for pair: Array in [
		["edge_top", "edge_top"],
		["edge_bottom", "edge_bottom"],
		["edge_left", "edge_left"],
		["edge_right", "edge_right"],
	]:
		var tex := bundle.get(pair[0], null) as Texture2D
		if tex == null:
			continue
		var tex_rid := tex.get_rid()
		for seg: Dictionary in ops[pair[1]]:
			RenderingServer.canvas_item_add_texture_rect_region(
				to_canvas_item,
				seg["dst"],
				tex_rid,
				seg["local_src"],
				modulate,
				false,
				true
			)

	var corners: Dictionary = ops["corners"]
	for pair: Array in [
		["corner_tl", "tl"],
		["corner_tr", "tr"],
		["corner_bl", "bl"],
		["corner_br", "br"],
	]:
		var ctex := bundle.get(pair[0], null) as Texture2D
		if ctex == null:
			continue
		var cinfo: Dictionary = corners[pair[1]]
		RenderingServer.canvas_item_add_texture_rect_region(
			to_canvas_item,
			cinfo["dst"],
			ctex.get_rid(),
			cinfo["local_src"],
			modulate,
			false,
			true
		)


static func draw_nine_slice_to_canvas_item(
		to_canvas_item: RID,
		rect: Rect2,
		slices: Dictionary,
		block_origin: Vector2i,
		modulate: Color = Color.WHITE) -> void:
	if slices.is_empty():
		return
	var ops := compute_nine_slice_ops(rect, block_origin)
	for op: Dictionary in ops:
		var slice_key := str(op["slice"])
		var tex := slices.get(slice_key, null) as Texture2D
		if tex != null:
			RenderingServer.canvas_item_add_texture_rect(to_canvas_item, op["dst"], tex.get_rid(), false, modulate)


static func _get_stylebox_script() -> Script:
	if _cached_stylebox_script == null:
		_cached_stylebox_script = ResourceLoader.load(STYLEBOX_SCRIPT_PATH) as Script
	return _cached_stylebox_script


static func create_window_stylebox(
		left: float = 12.0,
		top: float = 10.0,
		right: float = 12.0,
		bottom: float = 10.0,
		skin_path: String = "",
		modulate: Color = Color.WHITE) -> StyleBox:
	var script := _get_stylebox_script()
	if script == null:
		return StyleBoxFlat.new()
	var sb: StyleBox = script.new()
	sb.set("draw_mode", 0)
	sb.set("skin_path", skin_path)
	sb.set("modulate_color", modulate)
	sb.content_margin_left = left
	sb.content_margin_top = top
	sb.content_margin_right = right
	sb.content_margin_bottom = bottom
	return sb


static func create_cursor_stylebox(
		left: float = 8.0,
		top: float = 6.0,
		right: float = 8.0,
		bottom: float = 6.0,
		skin_path: String = "",
		include_disabled_underlay: bool = false,
		modulate: Color = Color.WHITE,
		include_selectable_underlay: bool = true) -> StyleBox:
	var script := _get_stylebox_script()
	if script == null:
		return StyleBoxFlat.new()
	var sb: StyleBox = script.new()
	var mode := 1
	if include_disabled_underlay:
		mode = 3
	elif include_selectable_underlay:
		mode = 5
	sb.set("draw_mode", mode)
	sb.set("skin_path", skin_path)
	sb.set("modulate_color", modulate)
	sb.content_margin_left = left
	sb.content_margin_top = top
	sb.content_margin_right = right
	sb.content_margin_bottom = bottom
	return sb


static func create_selectable_stylebox(
		left: float = 8.0,
		top: float = 6.0,
		right: float = 8.0,
		bottom: float = 6.0,
		skin_path: String = "",
		modulate: Color = Color.WHITE) -> StyleBox:
	var script := _get_stylebox_script()
	if script == null:
		return StyleBoxFlat.new()
	var sb: StyleBox = script.new()
	sb.set("draw_mode", 4)
	sb.set("skin_path", skin_path)
	sb.set("modulate_color", modulate)
	sb.content_margin_left = left
	sb.content_margin_top = top
	sb.content_margin_right = right
	sb.content_margin_bottom = bottom
	return sb


static func create_disabled_stylebox(
		left: float = 8.0,
		top: float = 6.0,
		right: float = 8.0,
		bottom: float = 6.0,
		skin_path: String = "",
		modulate: Color = Color.WHITE) -> StyleBox:
	var script := _get_stylebox_script()
	if script == null:
		return StyleBoxFlat.new()
	var sb: StyleBox = script.new()
	sb.set("draw_mode", 2)
	sb.set("skin_path", skin_path)
	sb.set("modulate_color", modulate)
	sb.content_margin_left = left
	sb.content_margin_top = top
	sb.content_margin_right = right
	sb.content_margin_bottom = bottom
	return sb


static func create_empty_button_stylebox(
		left: float = 8.0,
		top: float = 6.0,
		right: float = 8.0,
		bottom: float = 6.0) -> StyleBoxEmpty:
	var sb := StyleBoxEmpty.new()
	sb.content_margin_left = left
	sb.content_margin_top = top
	sb.content_margin_right = right
	sb.content_margin_bottom = bottom
	return sb


static func apply_window_style(
		panel: PanelContainer,
		left: float = 12.0,
		top: float = 10.0,
		right: float = 12.0,
		bottom: float = 10.0,
		skin_path: String = "",
		modulate: Color = Color.WHITE) -> StyleBox:
	if panel == null:
		return null
	var sb := create_window_stylebox(left, top, right, bottom, skin_path, modulate)
	panel.add_theme_stylebox_override("panel", sb)
	return sb


static func apply_button_text_contrast(btn: Button, unusable: bool = false) -> void:
	if btn == null:
		return
	var fg := DEFAULT_DISABLED_TEXT_COLOR if unusable else DEFAULT_TEXT_COLOR
	btn.add_theme_color_override("font_color", fg)
	btn.add_theme_color_override("font_hover_color", DEFAULT_TEXT_COLOR)
	btn.add_theme_color_override("font_focus_color", DEFAULT_TEXT_COLOR)
	btn.add_theme_color_override("font_pressed_color", DEFAULT_TEXT_COLOR)
	btn.add_theme_color_override("font_disabled_color", DEFAULT_DISABLED_TEXT_COLOR)
	btn.add_theme_color_override("font_outline_color", DEFAULT_OUTLINE_COLOR)
	btn.add_theme_constant_override("outline_size", 3)


static func apply_runtime_button_style(
		btn: Button,
		is_selected: bool = false,
		is_unusable: bool = false,
		left: float = 8.0,
		top: float = 6.0,
		right: float = 8.0,
		bottom: float = 6.0,
		skin_path: String = "") -> void:
	if btn == null:
		return
	var normal_sb: StyleBox
	var hover_sb: StyleBox
	var unusable := (is_unusable or btn.disabled)
	var focus_sb := create_cursor_stylebox(left, top, right, bottom, skin_path, unusable, Color.WHITE, not unusable)
	var disabled_sb := create_disabled_stylebox(left, top, right, bottom, skin_path)
	var selectable_sb := create_selectable_stylebox(left, top, right, bottom, skin_path)

	if is_selected:
		normal_sb = create_cursor_stylebox(left, top, right, bottom, skin_path, unusable, Color.WHITE, not unusable)
		hover_sb = normal_sb
	elif unusable:
		normal_sb = disabled_sb
		hover_sb = create_cursor_stylebox(left, top, right, bottom, skin_path, true)
	else:
		normal_sb = selectable_sb
		hover_sb = create_cursor_stylebox(left, top, right, bottom, skin_path, false, Color(1.0, 1.0, 1.0, 0.55), true)

	btn.add_theme_stylebox_override("normal", normal_sb)
	btn.add_theme_stylebox_override("hover", hover_sb)
	btn.add_theme_stylebox_override("pressed", focus_sb)
	btn.add_theme_stylebox_override("focus", focus_sb)
	btn.add_theme_stylebox_override("disabled", disabled_sb)
	apply_button_text_contrast(btn, is_unusable or btn.disabled)


static func create_pause_sign(skin_path: String = "") -> Control:
	if _cached_pause_sign_script == null:
		_cached_pause_sign_script = ResourceLoader.load(PAUSE_SIGN_SCRIPT_PATH) as Script
	if _cached_pause_sign_script == null:
		return null
	var node: Control = _cached_pause_sign_script.new()
	node.set("skin_path", skin_path)
	return node


static func attach_scroll_arrows(scroll: ScrollContainer, host_control: Control = null, skin_path: String = "") -> Control:
	if scroll == null:
		return null
	var host := host_control if host_control != null else (scroll.get_parent() as Control)
	if host == null:
		return null
	if _cached_scroll_arrows_script == null:
		_cached_scroll_arrows_script = ResourceLoader.load(SCROLL_ARROWS_SCRIPT_PATH) as Script
	if _cached_scroll_arrows_script == null:
		return null
	var overlay: Control = _cached_scroll_arrows_script.new()
	overlay.name = "WindowScrollArrowsOverlay"
	overlay.set("skin_path", skin_path)
	overlay.call("bind_scroll_container", scroll)
	host.add_child(overlay)
	return overlay


static func ensure_control_visible_in_scroll(
		scroll: ScrollContainer,
		target: Control,
		top_margin: int = 4,
		bottom_margin: int = 4,
		align_top_to_zero: bool = false) -> void:
	if scroll == null or target == null or not is_instance_valid(scroll) or not is_instance_valid(target):
		return
	var scroll_rect := scroll.get_global_rect()
	var target_rect := target.get_global_rect()
	if scroll_rect.size.y <= 1.0 or target_rect.size.y <= 1.0:
		return

	var cur_scroll := scroll.scroll_vertical
	var rel_top := target_rect.position.y - scroll_rect.position.y + float(cur_scroll)
	var rel_bottom := target_rect.end.y - scroll_rect.position.y + float(cur_scroll)

	if target_rect.position.y < scroll_rect.position.y + float(top_margin):
		scroll.scroll_vertical = 0 if align_top_to_zero else maxi(0, int(floor(rel_top)) - top_margin)
	elif target_rect.end.y > scroll_rect.end.y - float(bottom_margin):
		scroll.scroll_vertical = maxi(0, int(ceil(rel_bottom - scroll_rect.size.y)) + bottom_margin)
	elif align_top_to_zero and cur_scroll > 0 and rel_top <= scroll_rect.size.y - float(bottom_margin):
		# 先頭項目へ戻った際は上の案内ラベルまで含めて先頭表示に戻す
		scroll.scroll_vertical = 0


static func ensure_control_visible_in_scroll_safe(
		scroll: ScrollContainer,
		target: Control,
		focus_scope: Control = null,
		top_margin: int = 4,
		bottom_margin: int = 4,
		align_top_to_zero: bool = false) -> void:
	ensure_control_visible_in_scroll(scroll, target, top_margin, bottom_margin, align_top_to_zero)
	ensure_control_visible_in_scroll.call_deferred(scroll, target, top_margin, bottom_margin, align_top_to_zero)
	if scroll == null or not is_instance_valid(scroll) or not scroll.is_inside_tree():
		return
	var tree := scroll.get_tree()
	if tree == null:
		return
	var retry_cb := func() -> void:
		if scroll == null or not is_instance_valid(scroll) or target == null or not is_instance_valid(target):
			return
		if not scroll.is_visible_in_tree():
			return
		if focus_scope != null and is_instance_valid(focus_scope):
			var vp := scroll.get_viewport()
			var cur_focus: Control = vp.gui_get_focus_owner() if vp != null else null
			if cur_focus != focus_scope and not focus_scope.is_ancestor_of(cur_focus):
				return
		ensure_control_visible_in_scroll(scroll, target, top_margin, bottom_margin, align_top_to_zero)
	# ScrollContainer内の子要素再構築直後は1フレーム目で位置が確定していない場合があるため2フレーム目にも追従する
	tree.process_frame.connect(func() -> void:
		retry_cb.call()
		if is_instance_valid(tree):
			tree.process_frame.connect(retry_cb, CONNECT_ONE_SHOT)
	, CONNECT_ONE_SHOT)


static func bind_vertical_button_neighbors(buttons: Array[Button], allow_wrap: bool = false) -> void:
	var enabled: Array[Button] = []
	for btn: Button in buttons:
		if btn != null and btn.visible and not btn.disabled and btn.focus_mode != Control.FOCUS_NONE:
			enabled.append(btn)
		elif btn != null:
			btn.focus_neighbor_top = NodePath()
			btn.focus_neighbor_bottom = NodePath()
			btn.focus_neighbor_left = NodePath()
			btn.focus_neighbor_right = NodePath()

	var cnt := enabled.size()
	for i in range(cnt):
		var btn := enabled[i]
		var prev_idx := (i - 1 + cnt) % cnt if allow_wrap else maxi(0, i - 1)
		var next_idx := (i + 1) % cnt if allow_wrap else mini(cnt - 1, i + 1)
		btn.focus_neighbor_top = btn.get_path_to(enabled[prev_idx])
		btn.focus_neighbor_bottom = btn.get_path_to(enabled[next_idx])
		btn.focus_neighbor_left = btn.get_path_to(btn)
		btn.focus_neighbor_right = btn.get_path_to(btn)
