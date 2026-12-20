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

static var _effect_cache: Dictionary = {} # resolved_path -> EffekseerEffect or null


static func clear_cache() -> void:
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
		var res := ResourceLoader.load(resolved)
		if res != null and res.is_class("EffekseerEffect"):
			loaded = res

	if loaded == null and FileAccess.file_exists(resolved):
		var inst: Variant = ClassDB.instantiate(&"EffekseerEffect")
		if inst is Resource:
			var eff_res: Resource = inst as Resource
			var global_path := ProjectSettings.globalize_path(resolved)
			var err: int = int(eff_res.call("import", global_path, true))
			if err == OK:
				loaded = eff_res

	_effect_cache[resolved] = loaded
	return loaded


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
