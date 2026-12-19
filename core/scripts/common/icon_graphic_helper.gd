extends RefCounted
class_name IconGraphicHelper

## アイコン設定DBのシート画像列挙・RTP/プロジェクト優先フォールバック読込・
## AtlasTexture（row-major 分割切り出し）キャッシュを統一管理するヘルパー。

const IMAGE_EXTENSIONS: PackedStringArray = [".png", ".webp", ".jpg", ".jpeg"]
const DEFAULT_ICON_PIXEL_SIZE := 24

static var _sheet_texture_cache: Dictionary = {}
static var _atlas_cache: Dictionary = {}


static func clear_cache() -> void:
	_sheet_texture_cache.clear()
	_atlas_cache.clear()


static func _extract_icons_relative_path(raw_path: String) -> String:
	var norm := raw_path.strip_edges().replace("\\", "/")
	if norm.is_empty():
		return ""
	for rel_dir: String in [DatabaseStorage.ICONS_REL_DIR, DatabaseStorage.GRAPHICS_SUBDIR + "icons/"]:
		var marker := "/" + rel_dir
		var idx := norm.find(marker)
		if idx >= 0:
			return norm.substr(idx + marker.length())
		if norm.begins_with(rel_dir):
			return norm.substr(rel_dir.length())
	if not norm.begins_with("res://") and not norm.begins_with("user://") and not norm.contains("/"):
		return norm
	return norm.get_file()


static func resolve_icon_sheet_candidate_paths(image_path: String, game_id: String = "") -> PackedStringArray:
	var raw := image_path.strip_edges().replace("\\", "/")
	if raw.is_empty():
		return PackedStringArray()

	var gid := game_id if not game_id.is_empty() else DatabaseStorage.get_active_game_id()
	var rel := _extract_icons_relative_path(raw)
	var out := PackedStringArray()

	# プロジェクト固有素材（user:// -> res://<game_id>/graphics/icon/）を RTP より優先する
	if not rel.is_empty():
		var user_cand := DatabaseStorage.get_user_icons_dir(gid) + rel
		var res_cand := DatabaseStorage.get_res_icons_dir(gid) + rel
		if not out.has(user_cand):
			out.push_back(user_cand)
		if not out.has(res_cand):
			out.push_back(res_cand)

	if not out.has(raw):
		out.push_back(raw)

	if not rel.is_empty():
		var rtp_cand := DatabaseStorage.RTP_STANDARD_ICONS_DIR + rel
		if not out.has(rtp_cand):
			out.push_back(rtp_cand)

	return out


static func list_icon_image_paths(game_id: String = "") -> PackedStringArray:
	var gid := game_id if not game_id.is_empty() else DatabaseStorage.get_active_game_id()
	var dirs: Array[String] = [
		DatabaseStorage.get_user_icons_dir(gid),
		DatabaseStorage.get_res_icons_dir(gid),
		DatabaseStorage.RTP_STANDARD_ICONS_DIR,
	]
	var out := PackedStringArray()
	var seen_paths := {}
	for dir_path: String in dirs:
		for full_path: String in _list_image_assets(dir_path):
			if not seen_paths.has(full_path):
				seen_paths[full_path] = true
				out.push_back(full_path)

	if VirtualGameDataLoader.is_active():
		for vfname: String in VirtualGameDataLoader.list_files_in_dir(DatabaseStorage.ICONS_REL_DIR):
			if _has_image_extension(vfname):
				var vfull := DatabaseStorage.ICONS_REL_DIR + vfname
				if not seen_paths.has(vfull):
					seen_paths[vfull] = true
					out.push_back(vfull)

	return out


static func format_icon_asset_display_name(asset_path: String, game_id: String = "") -> String:
	var raw := asset_path.strip_edges()
	if raw.is_empty():
		return "(未設定)"
	var gid := game_id if not game_id.is_empty() else DatabaseStorage.get_active_game_id()
	var fname := raw.get_file()
	var user_dir := DatabaseStorage.get_user_icons_dir(gid)
	var res_dir := DatabaseStorage.get_res_icons_dir(gid)
	if raw.begins_with(user_dir):
		return "[%s/icon] %s" % [gid, fname]
	if raw.begins_with(res_dir):
		return "[%s (res)/icon] %s" % [gid, fname]
	if raw.begins_with(DatabaseStorage.RTP_STANDARD_ICONS_DIR):
		return "[rtp/standard/icon] %s" % fname
	if raw.begins_with(DatabaseStorage.ICONS_REL_DIR):
		return "[pkg/icon] %s" % fname
	return fname


static func load_icon_sheet_texture(image_path: String, game_id: String = "") -> Texture2D:
	var raw := image_path.strip_edges().replace("\\", "/")
	if raw.is_empty():
		return null

	var gid := game_id if not game_id.is_empty() else DatabaseStorage.get_active_game_id()
	var cache_key := "%s|%s" % [gid, raw]
	if _sheet_texture_cache.has(cache_key):
		return _sheet_texture_cache[cache_key] as Texture2D

	var tex: Texture2D = null
	if VirtualGameDataLoader.is_active():
		var rel := _extract_icons_relative_path(raw)
		var v_candidates := PackedStringArray()
		if not rel.is_empty():
			v_candidates.push_back(DatabaseStorage.ICONS_REL_DIR + rel)
		if raw.begins_with(DatabaseStorage.ICONS_REL_DIR) and not v_candidates.has(raw):
			v_candidates.push_back(raw)
		for vp: String in v_candidates:
			if VirtualGameDataLoader.has_file(vp):
				tex = VirtualGameDataLoader.load_texture(vp)
				if tex != null:
					break

	if tex == null:
		for candidate: String in resolve_icon_sheet_candidate_paths(raw, gid):
			if ResourceLoader.exists(candidate):
				var loaded := ResourceLoader.load(candidate)
				if loaded is Texture2D:
					tex = loaded as Texture2D
					break
			var direct_tex := DatabaseStorage._load_image_texture_direct(candidate)
			if direct_tex != null:
				tex = direct_tex
				break

	_sheet_texture_cache[cache_key] = tex
	return tex


static func get_icon_atlas_for_set(
		icon_set: IconSetData,
		pattern_index: int,
		game_id: String = "") -> AtlasTexture:
	if icon_set == null:
		return null
	var h := maxi(1, int(icon_set.h_frames))
	var v := maxi(1, int(icon_set.v_frames))
	var total := h * v
	if pattern_index < 0 or pattern_index >= total:
		return null
	var raw := icon_set.image_path.strip_edges().replace("\\", "/")
	if raw.is_empty():
		return null

	var gid := game_id if not game_id.is_empty() else DatabaseStorage.get_active_game_id()
	var cache_key := "%s|%s|%d|%d|%d" % [gid, raw, h, v, pattern_index]
	if _atlas_cache.has(cache_key):
		return _atlas_cache[cache_key] as AtlasTexture

	var sheet := load_icon_sheet_texture(raw, gid)
	if sheet == null:
		_atlas_cache[cache_key] = null
		return null

	var tex_w := sheet.get_width()
	var tex_h := sheet.get_height()
	if tex_w < h or tex_h < v:
		_atlas_cache[cache_key] = null
		return null

	var cell_w := int(tex_w / h)
	var cell_h := int(tex_h / v)
	if cell_w <= 0 or cell_h <= 0:
		_atlas_cache[cache_key] = null
		return null

	var col := pattern_index % h
	var row := int(pattern_index / h)
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = Rect2(col * cell_w, row * cell_h, cell_w, cell_h)
	atlas.filter_clip = true
	_atlas_cache[cache_key] = atlas
	return atlas


static func get_icon_atlas_texture(
		icon_set_db: IconSetDatabase,
		icon_set_id: int,
		pattern_index: int,
		game_id: String = "") -> AtlasTexture:
	if icon_set_db == null or icon_set_id < 0 or pattern_index < 0:
		return null
	var icon_set := icon_set_db.get_icon_set_by_id(icon_set_id)
	return get_icon_atlas_for_set(icon_set, pattern_index, game_id)


static func get_icon_atlas_for_data(
		icon_set_db: IconSetDatabase,
		data_obj: Object,
		game_id: String = "") -> AtlasTexture:
	if icon_set_db == null or data_obj == null:
		return null
	var set_id_var: Variant = data_obj.get("icon_set_id")
	if not (set_id_var is int):
		return null
	var set_id: int = int(set_id_var)
	if set_id < 0:
		return null
	var pat_var: Variant = data_obj.get("icon_pattern_index")
	var pat_idx: int = int(pat_var) if (pat_var is int) else 0
	return get_icon_atlas_texture(icon_set_db, set_id, pat_idx, game_id)


static func _has_image_extension(file_name: String) -> bool:
	var lower := file_name.to_lower()
	for ext: String in IMAGE_EXTENSIONS:
		if lower.ends_with(ext):
			return true
	return false


static func _list_image_assets(dir_path: String) -> PackedStringArray:
	var seen := {}
	if dir_path.is_empty():
		return PackedStringArray()
	var normalized_dir := dir_path if dir_path.ends_with("/") else (dir_path + "/")
	var dir := DirAccess.open(normalized_dir)
	if dir != null:
		dir.list_dir_begin()
		var fname := dir.get_next()
		while not fname.is_empty():
			if not dir.current_is_dir():
				var clean := fname
				if clean.to_lower().ends_with(".import"):
					clean = clean.substr(0, clean.length() - ".import".length())
				if _has_image_extension(clean):
					seen[normalized_dir + clean] = true
			fname = dir.get_next()
		dir.list_dir_end()
	var out := PackedStringArray()
	for k in seen.keys():
		out.push_back(str(k))
	out.sort()
	return out
