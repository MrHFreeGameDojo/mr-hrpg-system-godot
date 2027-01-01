extends RefCounted
class_name EffectAnimationHelper

## Effekseer エフェクトファイル (.efkefc / .efk) の列挙・パス解決・安全ロードを行う共通ヘルパー。
## 参照優先度:
##   1. user://game_data/<game_id>/effects/
##   2. res://resources/<game_id>/effects/
##   3. res://resources/rtp/standard/effects/

const EFFECTS_REL_DIR := "effects/"
const RTP_STANDARD_EFFECTS_DIR := "res://resources/rtp/standard/effects/"
const EFFECT_EXTENSIONS: PackedStringArray = [".efkefc", ".efk"]
const EXCLUDED_SUBDIRS: PackedStringArray = ["material", "model", "texture", "materials", "models", "textures"]
const DEFAULT_EFFECT_SCALE: float = 25.0

static var _effect_cache: Dictionary = {} # resolved_path -> EffekseerEffect or null


static func clear_cache() -> void:
	for cached_val in _effect_cache.values():
		var eff := cached_val as Resource
		if eff != null and eff.has_method("release"):
			eff.call("release")
	_effect_cache.clear()


static func roll_safe_range(min_val: float, max_val: float) -> float:
	if is_equal_approx(min_val, max_val):
		return min_val
	var lo := minf(min_val, max_val)
	var hi := maxf(min_val, max_val)
	return randf_range(lo, hi)


static func get_search_dirs(game_id: String = "") -> Array[String]:
	var gid := game_id if not game_id.is_empty() else DatabaseStorage.get_active_game_id()
	return [
		DatabaseStorage.get_user_game_dir(gid) + EFFECTS_REL_DIR,
		DatabaseStorage.get_res_game_dir(gid) + EFFECTS_REL_DIR,
		RTP_STANDARD_EFFECTS_DIR,
	]


static func _list_effect_files_in_dir(base_dir: String, rel_prefix: String, out_map: Dictionary) -> void:
	var normalized := base_dir if base_dir.ends_with("/") else (base_dir + "/")
	var dir := DirAccess.open(normalized)
	if dir == null:
		return
	dir.list_dir_begin()
	var fname := dir.get_next()
	while not fname.is_empty():
		if not fname.begins_with("."):
			if dir.current_is_dir():
				if not EXCLUDED_SUBDIRS.has(fname.to_lower()):
					var sub_rel := fname + "/" if rel_prefix.is_empty() else (rel_prefix + fname + "/")
					_list_effect_files_in_dir(normalized + fname + "/", sub_rel, out_map)
			else:
				var clean := fname
				if clean.to_lower().ends_with(".import"):
					clean = clean.substr(0, clean.length() - ".import".length())
				var lower := clean.to_lower()
				for ext: String in EFFECT_EXTENSIONS:
					if lower.ends_with(ext):
						var rel_key := rel_prefix + clean
						if not out_map.has(rel_key):
							out_map[rel_key] = normalized + clean
						break
		fname = dir.get_next()
	dir.list_dir_end()


## 参照優先度付きで重複排除したエフェクトファイル一覧（相対パスキー配列）を返す。
static func list_effect_files(game_id: String = "") -> PackedStringArray:
	var map := {}
	for dir_path: String in get_search_dirs(game_id):
		_list_effect_files_in_dir(dir_path, "", map)
	var keys := PackedStringArray()
	for k in map.keys():
		keys.push_back(str(k))
	keys.sort()
	return keys


## ファイル名（または相対パス / res:// / user:// パス）を実在パスへ解決する。見つからなければ空文字。
static func resolve_effect_path(file_name_or_path: String, game_id: String = "") -> String:
	var clean := file_name_or_path.strip_edges()
	if clean.is_empty():
		return ""
	if clean.begins_with("res://") or clean.begins_with("user://") or clean.is_absolute_path():
		if ResourceLoader.exists(clean) or FileAccess.file_exists(clean):
			return clean
		return ""
	for dir_path: String in get_search_dirs(game_id):
		var candidate := dir_path + clean
		if ResourceLoader.exists(candidate) or FileAccess.file_exists(candidate):
			return candidate
	return ""


## EffekseerEffect を安全にロードする。未存在・ロード失敗・プラグイン無効時は null を返す。
static func load_effekseer_effect(file_name_or_path: String, game_id: String = "") -> Resource:
	if not ClassDB.class_exists(&"EffekseerEffect"):
		return null
	var resolved := resolve_effect_path(file_name_or_path, game_id)
	if resolved.is_empty():
		return null
	if _effect_cache.has(resolved):
		return _effect_cache[resolved] as Resource

	var loaded: Resource = null
	if resolved.begins_with("res://") and ResourceLoader.exists(resolved):
		var res := ResourceLoader.load(resolved, "", ResourceLoader.CACHE_MODE_REPLACE)
		if res != null and res.is_class("EffekseerEffect"):
			loaded = res

	if loaded == null and FileAccess.file_exists(resolved):
		loaded = _load_effekseer_effect_from_file_direct(resolved)

	_effect_cache[resolved] = loaded
	return loaded


## .import を介さず .efkefc / .efk と依存素材（Texture / Material / Model / Curve）を
## ランタイムで直接 EffekseerEffect として構築する（リリース版 user:// および未インポート res:// 対応）。
static func _load_effekseer_effect_from_file_direct(file_path: String) -> Resource:
	var raw_bytes := FileAccess.get_file_as_bytes(file_path)
	if raw_bytes.is_empty():
		return null
	var bin_bytes := _extract_skfe_binary(raw_bytes)
	if bin_bytes.is_empty():
		return null

	var base_dir := file_path.get_base_dir()
	var subresources := {}
	var dep_keys := _extract_skfe_subresource_keys(bin_bytes)
	for raw_key: String in dep_keys:
		var dep_path := _resolve_dependency_file_path(base_dir, raw_key)
		if dep_path.is_empty():
			continue
		var dep_res := _load_subresource_direct(dep_path)
		if dep_res != null:
			# EffekseerForGodot4 内部の C++ ローダーが ResourceLoader.load(base_dir/raw_key) を呼ぶため、
			# ResourceCache に仮想パスを登録しておく（.import 無しの user:// / 未インポート res:// でも即座に描画可能にする）
			var expected_dep_path := base_dir.path_join(raw_key)
			dep_res.take_over_path(expected_dep_path)
			subresources[raw_key] = dep_res

	var inst: Variant = ClassDB.instantiate(&"EffekseerEffect")
	if not (inst is Resource):
		return null
	var eff_res: Resource = inst as Resource
	# EffekseerEffect::load() は resource_path が空だとロードをスキップするため必ず設定する
	eff_res.take_over_path(file_path)
	eff_res.call("set_data_bytes", bin_bytes)
	eff_res.call("set_subresources", subresources)
	eff_res.set("scale", DEFAULT_EFFECT_SCALE)
	if eff_res.has_method("load"):
		eff_res.call("load")
	return eff_res


static func _extract_skfe_binary(raw_bytes: PackedByteArray) -> PackedByteArray:
	if raw_bytes.size() < 8:
		return PackedByteArray()
	var magic := raw_bytes.slice(0, 4).get_string_from_ascii()
	if magic == "SKFE":
		return raw_bytes
	if magic != "EFKE":
		return PackedByteArray()
	var offset: int = 8
	while offset + 8 <= raw_bytes.size():
		var fourcc := raw_bytes.slice(offset, offset + 4).get_string_from_ascii()
		var chunk_size: int = _read_u32_le(raw_bytes, offset + 4)
		offset += 8
		if chunk_size < 0 or offset + chunk_size > raw_bytes.size():
			break
		if fourcc == "BIN_":
			return raw_bytes.slice(offset, offset + chunk_size)
		offset += chunk_size
	return PackedByteArray()


static func _read_u32_le(bytes: PackedByteArray, offset: int) -> int:
	return int(bytes[offset]) \
		| (int(bytes[offset + 1]) << 8) \
		| (int(bytes[offset + 2]) << 16) \
		| (int(bytes[offset + 3]) << 24)


static func _read_i32_le(bytes: PackedByteArray, offset: int) -> int:
	var u: int = _read_u32_le(bytes, offset)
	return u - 0x100000000 if u >= 0x80000000 else u


static func _extract_skfe_subresource_keys(skfe: PackedByteArray) -> PackedStringArray:
	var out := PackedStringArray()
	if skfe.size() < 8 or skfe.slice(0, 4).get_string_from_ascii() != "SKFE":
		return out
	var version: int = _read_i32_le(skfe, 4)
	var cursor: Array[int] = [8]

	# Color images
	if not _read_skfe_u16_table(skfe, cursor, out, true):
		return out
	# Normal / Distortion images (version >= 9)
	if version >= 9:
		if not _read_skfe_u16_table(skfe, cursor, out, true):
			return out
		if not _read_skfe_u16_table(skfe, cursor, out, true):
			return out
	# Wave (sounds: skip)
	if not _read_skfe_u16_table(skfe, cursor, out, false):
		return out
	# Models (version >= 6)
	if version >= 6:
		if not _read_skfe_u16_table(skfe, cursor, out, true):
			return out
	# Materials (version >= 1500)
	if version >= 1500:
		if not _read_skfe_u16_table(skfe, cursor, out, true):
			return out
	# Curves (version >= 1600)
	if version >= 1600:
		_read_skfe_u16_table(skfe, cursor, out, true)
	return out


static func _read_skfe_u16_table(skfe: PackedByteArray, cursor: Array[int], out: PackedStringArray, collect: bool) -> bool:
	var pos: int = cursor[0]
	if pos + 4 > skfe.size():
		return false
	var count: int = _read_i32_le(skfe, pos)
	pos += 4
	if count < 0 or count > 2048:
		return false
	for _i in range(count):
		if pos + 4 > skfe.size():
			return false
		var char_count: int = _read_i32_le(skfe, pos)
		pos += 4
		if char_count < 0 or char_count > 4096:
			return false
		var byte_len: int = char_count * 2
		if pos + byte_len > skfe.size():
			return false
		if collect and byte_len > 0:
			var slice := skfe.slice(pos, pos + byte_len)
			# 末尾の NUL (0x00, 0x00) を除去して UTF-16LE から復元
			var trimmed_len: int = slice.size()
			while trimmed_len >= 2 and slice[trimmed_len - 1] == 0 and slice[trimmed_len - 2] == 0:
				trimmed_len -= 2
			if trimmed_len > 0:
				var key := slice.slice(0, trimmed_len).get_string_from_utf16().replace("\\", "/")
				if not key.is_empty() and not out.has(key):
					out.push_back(key)
		pos += byte_len
	cursor[0] = pos
	return true


static func _resolve_dependency_file_path(base_dir: String, raw_rel_key: String) -> String:
	var rel := raw_rel_key.replace("\\", "/")
	while rel.begins_with("./"):
		rel = rel.substr(2)
	if rel.is_empty() or rel.begins_with("/") or rel.find("..") != -1:
		return ""
	var direct := base_dir.path_join(rel)
	if FileAccess.file_exists(direct):
		return direct
	# 大文字小文字を区別する環境 (Android / Linux) 向けに先頭フォルダ名 (Texture/Material/Model) の大小文字違いも探索
	var slash_idx := rel.find("/")
	if slash_idx > 0:
		var head := rel.substr(0, slash_idx)
		var tail := rel.substr(slash_idx)
		var variants: PackedStringArray = [head.to_lower() + tail, head.capitalize() + tail]
		for v: String in variants:
			var alt := base_dir.path_join(v)
			if FileAccess.file_exists(alt):
				return alt
		var flat := base_dir.path_join(rel.get_file())
		if FileAccess.file_exists(flat):
			return flat
	return ""


static func _load_subresource_direct(dep_path: String) -> Resource:
	var lower := dep_path.to_lower()
	if lower.ends_with(".png"):
		var img := Image.new()
		var bytes := FileAccess.get_file_as_bytes(dep_path)
		if not bytes.is_empty() and img.load_png_from_buffer(bytes) == OK:
			return ImageTexture.create_from_image(img)
		if img.load(ProjectSettings.globalize_path(dep_path)) == OK:
			return ImageTexture.create_from_image(img)
		return null
	if lower.ends_with(".efkmat") or lower.ends_with(".efkmodel") or lower.ends_with(".efkcurve"):
		if ClassDB.class_exists(&"EffekseerResource"):
			var inst: Variant = ClassDB.instantiate(&"EffekseerResource")
			if inst is Resource:
				var eff_sub: Resource = inst as Resource
				eff_sub.call("load", dep_path)
				var data_var: Variant = eff_sub.get("data_bytes")
				if data_var is PackedByteArray and (data_var as PackedByteArray).is_empty():
					eff_sub.call("load", ProjectSettings.globalize_path(dep_path))
				return eff_sub
	return null


static func format_effect_display_name(rel_key: String, game_id: String = "") -> String:
	if rel_key.is_empty():
		return "(未設定)"
	var gid := game_id if not game_id.is_empty() else DatabaseStorage.get_active_game_id()
	var dirs := get_search_dirs(gid)
	if FileAccess.file_exists(dirs[0] + rel_key) or ResourceLoader.exists(dirs[0] + rel_key):
		return "[%s] %s" % [gid, rel_key]
	if FileAccess.file_exists(dirs[1] + rel_key) or ResourceLoader.exists(dirs[1] + rel_key):
		return "[%s] %s" % [gid, rel_key]
	return "[rtp] %s" % rel_key
