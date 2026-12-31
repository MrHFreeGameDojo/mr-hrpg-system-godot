extends RefCounted
class_name FaceGraphicHelper

## 顔画像設定DBの読み込み・画像探索・分割/トリミング AtlasTexture 生成・歩行画像フォールバックを担うヘルパー。

const IMAGE_EXTENSIONS: PackedStringArray = [".png", ".webp", ".jpg", ".jpeg"]
const CHARACHIP_COLS := 3
const CHARACHIP_ROWS := 4

const RTP_STANDARD_FACE_DIR := "res://resources/rtp/standard/graphics/face/"
const RTP_NOTPRODACT_FACE_DIR := "res://resources/rtp/notprodact/graphics/face/"
const RTP_SYSTEM_FACE_DIR := "res://resources/rtp/system/graphics/face/"
const RTP_STANDARD_CHARAPIC_DIR := "res://resources/rtp/standard/graphics/charapic/"
const RTP_KEMOPLE_CHARAPIC_DIR := "res://resources/rtp/kemople/graphics/charapic/"
const RTP_NOTPRODACT_CHARAPIC_DIR := "res://resources/rtp/notprodact/graphics/charapic/"
const RTP_SYSTEM_CHARAPIC_DIR := "res://resources/rtp/system/graphics/charapic/"
const RTP_STANDARD_CHARACHIP_DIR := "res://resources/rtp/standard/graphics/charachip/"
const RTP_KEMOPLE_CHARACHIP_DIR := "res://resources/rtp/kemople/graphics/charachip/"
const RTP_NOTPRODACT_CHARACHIP_DIR := "res://resources/rtp/notprodact/graphics/charachip/"
const RTP_SYSTEM_CHARACHIP_DIR := "res://resources/rtp/system/graphics/charachip/"

static var _atlas_cache: Dictionary = {}
static var _cached_face_db: FaceGraphicDatabase = null


static func clear_cache() -> void:
	_atlas_cache.clear()
	_cached_face_db = null


static func get_face_database(override_db: FaceGraphicDatabase = null) -> FaceGraphicDatabase:
	if override_db != null:
		return override_db
	if _cached_face_db == null:
		_cached_face_db = DatabaseStorage.load_face_graphic_database()
	return _cached_face_db


static func list_face_graphic_paths(game_id: String = "") -> PackedStringArray:
	var gid := game_id if not game_id.is_empty() else DatabaseStorage.get_active_game_id()
	var user_root := DatabaseStorage.get_user_game_dir(gid)
	var res_root := DatabaseStorage.get_res_game_dir(gid)
	var dirs: Array[String] = [
		# Graphics/Face (小文字・大文字両対応)
		user_root + "graphics/face/",
		user_root + "Graphics/Face/",
		res_root + "graphics/face/",
		res_root + "Graphics/Face/",
		RTP_STANDARD_FACE_DIR,
		"res://resources/rtp/standard/Graphics/Face/",
		RTP_NOTPRODACT_FACE_DIR,
		RTP_SYSTEM_FACE_DIR,
		# Graphics/CharaPic
		user_root + "graphics/charapic/",
		user_root + "Graphics/CharaPic/",
		res_root + "graphics/charapic/",
		res_root + "Graphics/CharaPic/",
		RTP_STANDARD_CHARAPIC_DIR,
		"res://resources/rtp/standard/Graphics/CharaPic/",
		RTP_KEMOPLE_CHARAPIC_DIR,
		"res://resources/rtp/kemople/Graphics/CharaPic/",
		RTP_NOTPRODACT_CHARAPIC_DIR,
		RTP_SYSTEM_CHARAPIC_DIR,
		# Graphics/CharaChip
		user_root + "graphics/charachip/",
		user_root + "Graphics/CharaChip/",
		res_root + "graphics/charachip/",
		res_root + "Graphics/CharaChip/",
		RTP_STANDARD_CHARACHIP_DIR,
		"res://resources/rtp/standard/Graphics/CharaChip/",
		RTP_KEMOPLE_CHARACHIP_DIR,
		"res://resources/rtp/kemople/Graphics/CharaChip/",
		RTP_NOTPRODACT_CHARACHIP_DIR,
		RTP_SYSTEM_CHARACHIP_DIR,
	]
	var out := PackedStringArray()
	var seen := {}
	for d: String in dirs:
		for p: String in _list_image_assets(d):
			var key := p.to_lower() if OS.get_name() == "Windows" else p
			if not seen.has(key):
				seen[key] = true
				out.push_back(p)
	return out


static func format_asset_display_name(asset_path: String, game_id: String = "") -> String:
	var clean := asset_path.strip_edges()
	if clean.is_empty():
		return "(未設定)"
	var base := clean.get_file().get_basename()
	var lower := clean.to_lower()
	var cat := "画像"
	if lower.contains("/face/"):
		cat = "Face"
	elif lower.contains("/charapic/"):
		cat = "CharaPic"
	elif lower.contains("/charachip/"):
		cat = "CharaChip"
	var gid := game_id if not game_id.is_empty() else DatabaseStorage.get_active_game_id()
	if clean.begins_with(DatabaseStorage.get_user_game_dir(gid)):
		return "[%s/%s] %s" % [gid, cat, base]
	if clean.begins_with(DatabaseStorage.get_res_game_dir(gid)):
		return "[%s(res)/%s] %s" % [gid, cat, base]
	if lower.contains("/rtp/standard/"):
		return "[rtp/standard/%s] %s" % [cat, base]
	if lower.contains("/rtp/kemople/"):
		return "[rtp/kemople/%s] %s" % [cat, base]
	if lower.contains("/rtp/system/"):
		return "[rtp/system/%s] %s" % [cat, base]
	if lower.contains("/rtp/notprodact/"):
		return "[rtp/notprodact/%s] %s" % [cat, base]
	if lower.contains("/rtp/"):
		return "[rtp/%s] %s" % [cat, base]
	return "[%s] %s" % [cat, base]


static func _list_image_assets(dir_path: String) -> PackedStringArray:
	var seen := {}
	if dir_path.is_empty():
		return PackedStringArray()
	var normalized := dir_path if dir_path.ends_with("/") else (dir_path + "/")
	var dir := DirAccess.open(normalized)
	if dir != null:
		dir.list_dir_begin()
		var fname := dir.get_next()
		while not fname.is_empty():
			if not dir.current_is_dir():
				var clean := fname
				if clean.to_lower().ends_with(".import"):
					clean = clean.substr(0, clean.length() - ".import".length())
				var lower := clean.to_lower()
				for ext: String in IMAGE_EXTENSIONS:
					if lower.ends_with(ext):
						seen[normalized + clean] = true
						break
			fname = dir.get_next()
		dir.list_dir_end()
	var out := PackedStringArray()
	for k in seen.keys():
		out.push_back(str(k))
	out.sort()
	return out


static func extract_charachip_front_texture(chip_path: String) -> Texture2D:
	var clean := chip_path.strip_edges()
	if clean.is_empty():
		return null
	var cache_key := "walk:" + clean
	if _atlas_cache.has(cache_key):
		return _atlas_cache[cache_key] as Texture2D
	var sheet := DatabaseStorage.load_texture_from_path(clean)
	if sheet == null:
		return null
	var tw := sheet.get_width()
	var th := sheet.get_height()
	if tw < CHARACHIP_COLS or th < CHARACHIP_ROWS:
		_atlas_cache[cache_key] = sheet
		return sheet
	var cell_w := int(tw / CHARACHIP_COLS)
	var cell_h := int(th / CHARACHIP_ROWS)
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = Rect2(cell_w, 0, cell_w, cell_h)
	_atlas_cache[cache_key] = atlas
	return atlas


static func build_face_texture_from_data(face_data: FaceGraphicData) -> Texture2D:
	if face_data == null:
		return null
	var clean := face_data.image_path.strip_edges()
	if clean.is_empty():
		return null
	var cols := maxi(1, face_data.cols)
	var rows := maxi(1, face_data.rows)
	var total := cols * rows
	var p_idx := clampi(face_data.pattern_index, 0, total - 1)
	var tx := maxi(0, face_data.trim_x)
	var ty := maxi(0, face_data.trim_y)
	var tw := maxi(0, face_data.trim_width)
	var th := maxi(0, face_data.trim_height)
	var cache_key := "face:%s|%d|%d|%d|%d|%d|%d|%d" % [clean, cols, rows, p_idx, tx, ty, tw, th]
	if _atlas_cache.has(cache_key):
		return _atlas_cache[cache_key] as Texture2D

	var base_tex := DatabaseStorage.load_texture_from_path(clean)
	if base_tex == null:
		return null
	var img_w := float(base_tex.get_width())
	var img_h := float(base_tex.get_height())
	if img_w <= 0.0 or img_h <= 0.0:
		return null

	var cell_w := maxf(1.0, floor(img_w / float(cols)))
	var cell_h := maxf(1.0, floor(img_h / float(rows)))
	var col_idx := p_idx % cols
	var row_idx := int(p_idx / cols)
	var origin_x := float(col_idx) * cell_w
	var origin_y := float(row_idx) * cell_h

	var eff_tx := clampf(float(tx), 0.0, maxf(0.0, cell_w - 1.0))
	var eff_ty := clampf(float(ty), 0.0, maxf(0.0, cell_h - 1.0))
	var max_w := maxf(1.0, cell_w - eff_tx)
	var max_h := maxf(1.0, cell_h - eff_ty)
	var eff_w := max_w if tw <= 0 else clampf(float(tw), 1.0, max_w)
	var eff_h := max_h if th <= 0 else clampf(float(th), 1.0, max_h)

	var atlas := AtlasTexture.new()
	atlas.atlas = base_tex
	atlas.region = Rect2(origin_x + eff_tx, origin_y + eff_ty, eff_w, eff_h)
	_atlas_cache[cache_key] = atlas
	return atlas


## 味方バトラーの顔画像テクスチャを解決する。
## use_battle_face=true の場合は battle_face_id、false の場合は map_face_id を参照し、
## 未指定または解決不可の場合はフォールバックとして歩行画像正面テクスチャを返す。
static func resolve_ally_face_texture(
		battler_data: BattlerData,
		use_battle_face: bool = false,
		face_db: FaceGraphicDatabase = null) -> Texture2D:
	if battler_data == null:
		return null
	var target_face_id := battler_data.battle_face_id.strip_edges() if use_battle_face else battler_data.map_face_id.strip_edges()
	if not target_face_id.is_empty():
		var db := get_face_database(face_db)
		if db != null:
			var fdata := db.get_face_by_id(target_face_id)
			var ftex := build_face_texture_from_data(fdata)
			if ftex != null:
				return ftex
	if not battler_data.walk_graphic_path.strip_edges().is_empty():
		return extract_charachip_front_texture(battler_data.walk_graphic_path)
	return null


## 文章の表示コマンドのオプションから表示顔画像テクスチャを解決する。
## face_source_type:
##   "actor" (既定): バトラー（味方）の顔画像マップ／未指定時は歩行画像
##   "face_db"     : 顔画像設定DBから直接表示
##   "charachip"   : graphics/charachip の歩行画像正面から直接表示
static func resolve_message_face_texture(
		options: Dictionary,
		battler_db: BattlerDatabase = null,
		face_db: FaceGraphicDatabase = null) -> Texture2D:
	var source_type := str(options.get("face_source_type", "actor")).strip_edges()
	match source_type:
		"face_db":
			var face_id := str(options.get("face_graphic_id", "")).strip_edges()
			if face_id.is_empty():
				return null
			var db := get_face_database(face_db)
			if db == null:
				return null
			var fdata := db.get_face_by_id(face_id)
			return build_face_texture_from_data(fdata)
		"charachip":
			var chip_path := str(options.get("face_charachip_path", "")).strip_edges()
			if chip_path.is_empty():
				return null
			return extract_charachip_front_texture(chip_path)
		_:
			var face_actor_id := str(options.get("face_actor_id", "")).strip_edges()
			if face_actor_id.is_empty() or battler_db == null:
				return null
			var actor_data: BattlerData = battler_db.get_battler_by_id(face_actor_id)
			if actor_data != null and actor_data.is_ally:
				return resolve_ally_face_texture(actor_data, false, face_db)
			return null


static func create_fitted_face_rect(tex: Texture2D, box_size: Vector2) -> TextureRect:
	var trect := TextureRect.new()
	trect.custom_minimum_size = box_size
	trect.size = box_size
	trect.texture = tex
	trect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	trect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	trect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	trect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return trect
