extends RefCounted
class_name MapBackdropHelper

## マップの遠景（Panorama）・フォグ（Fog）5レイヤー設定の正規化、画像一覧取得、
## ブレンドモード（通常/加算/減算）マテリアル生成を担う共通ヘルパー。

const LAYER_COUNT := 5
const IMAGE_EXTENSIONS: PackedStringArray = [".png", ".webp", ".jpg", ".jpeg"]

const BLEND_NORMAL := 0
const BLEND_ADD := 1
const BLEND_SUB := 2

const BLEND_MODE_OPTIONS: Array[Dictionary] = [
	{ "id": BLEND_NORMAL, "label": "通常" },
	{ "id": BLEND_ADD, "label": "加算" },
	{ "id": BLEND_SUB, "label": "減算" },
]

const KIND_PANORAMA := "panorama"
const KIND_FOG := "fog"


static func create_default_layer_entry(is_fog: bool) -> Dictionary:
	var entry := {
		"image_path": "",
		"scroll_x": 0.0,
		"scroll_y": 0.0,
		"editor_visible": true,
	}
	if is_fog:
		entry["blend_mode"] = BLEND_NORMAL
	return entry


static func create_default_layer_entries(is_fog: bool) -> Array:
	var out: Array = []
	for _i in range(LAYER_COUNT):
		out.append(create_default_layer_entry(is_fog))
	return out


static func normalize_layer_entry(raw: Variant, is_fog: bool) -> Dictionary:
	var out := create_default_layer_entry(is_fog)
	if typeof(raw) != TYPE_DICTIONARY:
		return out
	var d := raw as Dictionary
	out["image_path"] = str(d.get("image_path", "")).strip_edges()
	out["scroll_x"] = float(d.get("scroll_x", 0.0))
	out["scroll_y"] = float(d.get("scroll_y", 0.0))
	out["editor_visible"] = bool(d.get("editor_visible", true))
	if is_fog:
		out["blend_mode"] = clampi(int(d.get("blend_mode", BLEND_NORMAL)), BLEND_NORMAL, BLEND_SUB)
	return out


static func normalize_layers_array(raw_layers: Variant, is_fog: bool) -> Array:
	var out: Array = []
	var src: Array = raw_layers if typeof(raw_layers) == TYPE_ARRAY else []
	for i in range(LAYER_COUNT):
		if i < src.size():
			out.append(normalize_layer_entry(src[i], is_fog))
		else:
			out.append(create_default_layer_entry(is_fog))
	return out


static func get_blend_mode_label(blend_mode: int) -> String:
	match clampi(blend_mode, BLEND_NORMAL, BLEND_SUB):
		BLEND_ADD:
			return "加算"
		BLEND_SUB:
			return "減算"
		_:
			return "通常"


static func create_blend_material(blend_mode: int) -> CanvasItemMaterial:
	var mode := clampi(blend_mode, BLEND_NORMAL, BLEND_SUB)
	if mode == BLEND_NORMAL:
		return null
	var mat := CanvasItemMaterial.new()
	match mode:
		BLEND_ADD:
			mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		BLEND_SUB:
			mat.blend_mode = CanvasItemMaterial.BLEND_MODE_SUB
	return mat


static func list_panorama_paths(game_id: String = "") -> PackedStringArray:
	return _list_backdrop_paths(KIND_PANORAMA, game_id)


static func list_fog_paths(game_id: String = "") -> PackedStringArray:
	return _list_backdrop_paths(KIND_FOG, game_id)


static func _list_backdrop_paths(kind: String, game_id: String = "") -> PackedStringArray:
	var gid := game_id if not game_id.is_empty() else DatabaseStorage.get_active_game_id()
	var user_root := DatabaseStorage.get_user_game_dir(gid)
	var res_root := DatabaseStorage.get_res_game_dir(gid)
	var lower_rel := "graphics/panorama/" if kind == KIND_PANORAMA else "graphics/fog/"
	var camel_rel := "Graphics/Panorama/" if kind == KIND_PANORAMA else "Graphics/Fog/"
	var dirs: Array[String] = [
		user_root + lower_rel,
		user_root + camel_rel,
		res_root + lower_rel,
		res_root + camel_rel,
		"res://resources/rtp/standard/" + lower_rel,
		"res://resources/rtp/standard/" + camel_rel,
		"res://resources/rtp/system/" + lower_rel,
		"res://resources/rtp/system/" + camel_rel,
		"res://resources/rtp/notprodact/" + lower_rel,
		"res://resources/rtp/notprodact/" + camel_rel,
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


static func resolve_image_path(path_or_name: String, kind: String, game_id: String = "") -> String:
	var clean := path_or_name.strip_edges()
	if clean.is_empty():
		return ""
	if clean.begins_with("res://") or clean.begins_with("user://") or FileAccess.file_exists(clean):
		return clean
	var all_paths := _list_backdrop_paths(kind, game_id)
	var target_lower := clean.to_lower()
	for p: String in all_paths:
		var file_name := p.get_file().to_lower()
		var base_name := file_name.get_basename()
		if file_name == target_lower or base_name == target_lower:
			return p
	return clean


static func format_asset_display_name(asset_path: String, kind: String, game_id: String = "") -> String:
	var clean := asset_path.strip_edges()
	if clean.is_empty():
		return "(なし)"
	var base := clean.get_file().get_basename()
	var gid := game_id if not game_id.is_empty() else DatabaseStorage.get_active_game_id()
	var tag := "遠景" if kind == KIND_PANORAMA else "フォグ"
	if clean.begins_with(DatabaseStorage.get_user_game_dir(gid)):
		return "[%s/%s] %s" % [gid, tag, base]
	if clean.begins_with(DatabaseStorage.get_res_game_dir(gid)):
		return "[%s(res)/%s] %s" % [gid, tag, base]
	var lower := clean.to_lower()
	if lower.contains("/rtp/standard/"):
		return "[rtp/standard/%s] %s" % [tag, base]
	if lower.contains("/rtp/system/"):
		return "[rtp/system/%s] %s" % [tag, base]
	if lower.contains("/rtp/notprodact/"):
		return "[rtp/notprodact/%s] %s" % [tag, base]
	if lower.contains("/rtp/"):
		return "[rtp/%s] %s" % [tag, base]
	return "[%s] %s" % [tag, base]


static func _list_image_assets(dir_path: String) -> PackedStringArray:
	var seen := {}
	if dir_path.is_empty():
		return PackedStringArray()
	var normalized := dir_path if dir_path.ends_with("/") else (dir_path + "/")
	var dir := DirAccess.open(normalized)
	if dir != null:
		dir.list_dir_begin()
		while true:
			var fname := dir.get_next()
			if fname.is_empty():
				break
			if dir.current_is_dir() or fname.begins_with("."):
				continue
			var clean_name := fname
			if clean_name.ends_with(".import"):
				clean_name = clean_name.substr(0, clean_name.length() - 7)
			if _is_supported_image_name(clean_name):
				seen[normalized + clean_name] = true
		dir.list_dir_end()
	var out := PackedStringArray()
	var keys := seen.keys()
	keys.sort()
	for k in keys:
		out.push_back(str(k))
	return out


static func _is_supported_image_name(fname: String) -> bool:
	var lower := fname.to_lower()
	for ext: String in IMAGE_EXTENSIONS:
		if lower.ends_with(ext):
			return true
	return false
