extends Control
class_name PictureManager

## ピクチャ（1〜100番）の表示・移動・回転・色変更・消去・補間・合成・
## graphics/picture アセット解決・セーブ用シリアライズを一元管理する共通マネージャ。

signal picture_wait_finished(wait_key: String)
signal pictures_changed()

const MIN_PICTURE_ID := 1
const MAX_PICTURE_ID := 100
const MIN_MASK_LAYER := 1
const MAX_MASK_LAYER := 5
const MASK_BLEND_ADD_VISIBLE := 0
const MASK_BLEND_ADD_HIDDEN := 1
const MASK_BLEND_MODE_OPTIONS: Array[Dictionary] = [
	{ "id": MASK_BLEND_ADD_VISIBLE, "label": "表示範囲追加" },
	{ "id": MASK_BLEND_ADD_HIDDEN, "label": "非表示範囲追加" },
]
const IMAGE_EXTENSIONS: PackedStringArray = [".png", ".webp", ".jpg", ".jpeg"]

const ORIGIN_TOP_LEFT := 0
const ORIGIN_TOP_CENTER := 1
const ORIGIN_TOP_RIGHT := 2
const ORIGIN_MIDDLE_LEFT := 3
const ORIGIN_CENTER := 4
const ORIGIN_MIDDLE_RIGHT := 5
const ORIGIN_BOTTOM_LEFT := 6
const ORIGIN_BOTTOM_CENTER := 7
const ORIGIN_BOTTOM_RIGHT := 8

const ORIGIN_OPTIONS: Array[Dictionary] = [
	{ "id": ORIGIN_TOP_LEFT, "label": "左上" },
	{ "id": ORIGIN_TOP_CENTER, "label": "上中央" },
	{ "id": ORIGIN_TOP_RIGHT, "label": "右上" },
	{ "id": ORIGIN_MIDDLE_LEFT, "label": "左中央" },
	{ "id": ORIGIN_CENTER, "label": "中央" },
	{ "id": ORIGIN_MIDDLE_RIGHT, "label": "右中央" },
	{ "id": ORIGIN_BOTTOM_LEFT, "label": "左下" },
	{ "id": ORIGIN_BOTTOM_CENTER, "label": "下中央" },
	{ "id": ORIGIN_BOTTOM_RIGHT, "label": "右下" },
]

const BLEND_NORMAL := 0
const BLEND_ADD := 1
const BLEND_SUB := 2

const BLEND_MODE_OPTIONS: Array[Dictionary] = [
	{ "id": BLEND_NORMAL, "label": "通常" },
	{ "id": BLEND_ADD, "label": "加算" },
	{ "id": BLEND_SUB, "label": "減算" },
]

const EASING_LINEAR := 0
const EASING_EASE_IN := 1
const EASING_EASE_OUT := 2
const EASING_EASE_IN_OUT := 3

const EASING_OPTIONS: Array[Dictionary] = [
	{ "id": EASING_LINEAR, "label": "一定速度 (Linear)" },
	{ "id": EASING_EASE_IN, "label": "ゆっくり始まる (Ease In)" },
	{ "id": EASING_EASE_OUT, "label": "ゆっくり終わる (Ease Out)" },
	{ "id": EASING_EASE_IN_OUT, "label": "ゆっくり始まりゆっくり終わる (Ease In-Out)" },
]

const _PICTURE_TONE_SHADER_BODY := """
uniform vec4 tone = vec4(0.0, 0.0, 0.0, 0.0);
uniform bool mask_enabled = false;
uniform sampler2D mask_tex : filter_linear;

void fragment() {
	// Godot 4 の canvas_item では COLOR に texture(TEXTURE, UV) * modulate が既に含まれる
	vec4 tex = COLOR;
	float gray_amt = clamp(tone.w / 255.0, 0.0, 1.0);
	float lum = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	vec3 rgb = mix(tex.rgb, vec3(lum), gray_amt);
	rgb += tone.rgb / 255.0;
	float mask_alpha = mask_enabled ? texture(mask_tex, SCREEN_UV).r : 1.0;
	COLOR = vec4(clamp(rgb, 0.0, 1.0), tex.a * mask_alpha);
}
"""

static var _cached_shaders: Dictionary = {} # blend_mode(int) -> Shader
static var _tex_cache: Dictionary = {}      # path -> Texture2D

var _picture_root: Node2D = null
var _pictures: Dictionary = {}              # picture_id(int) -> Dictionary
var _sprites: Dictionary = {}               # picture_id(int) -> Sprite2D
var _mask_layer_ops: Dictionary = {}        # layer(int 1..5) -> Array[{ image_path, blend_mode }]
var _mask_layer_textures: Dictionary = {}   # layer(int 1..5) -> ImageTexture
var _mask_canvas_size: Vector2i = Vector2i(1280, 720)
var _wait_seq: int = 0


func _init() -> void:
	name = "PictureManager"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_ensure_root()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_ensure_root()


func _ensure_root() -> void:
	if _picture_root != null and is_instance_valid(_picture_root):
		return
	_picture_root = Node2D.new()
	_picture_root.name = "PicturesRoot"
	add_child(_picture_root)


func _process(delta: float) -> void:
	if _pictures.is_empty():
		return
	step_frames(delta * 60.0)


# ============================================================================
# 静的ユーティリティ（正規化・ラベル・補間・アセット解決）
# ============================================================================

static func clamp_picture_id(picture_id: int) -> int:
	return clampi(picture_id, MIN_PICTURE_ID, MAX_PICTURE_ID)


static func clamp_origin(origin: int) -> int:
	return clampi(origin, ORIGIN_TOP_LEFT, ORIGIN_BOTTOM_RIGHT)


static func clamp_blend_mode(blend_mode: int) -> int:
	return clampi(blend_mode, BLEND_NORMAL, BLEND_SUB)


static func clamp_easing(easing_type: int) -> int:
	return clampi(easing_type, EASING_LINEAR, EASING_EASE_IN_OUT)


static func clamp_mask_layer(layer_id: int) -> int:
	return clampi(layer_id, MIN_MASK_LAYER, MAX_MASK_LAYER)


static func clamp_mask_blend_mode(blend_mode: int) -> int:
	return clampi(blend_mode, MASK_BLEND_ADD_VISIBLE, MASK_BLEND_ADD_HIDDEN)


static func get_mask_blend_label(blend_mode: int) -> String:
	return "非表示範囲追加" if clamp_mask_blend_mode(blend_mode) == MASK_BLEND_ADD_HIDDEN else "表示範囲追加"


static func get_origin_factor(origin: int) -> Vector2:
	var idx := clamp_origin(origin)
	var col := idx % 3
	var row := idx / 3
	return Vector2(float(col) * 0.5, float(row) * 0.5)


static func get_origin_label(origin: int) -> String:
	var idx := clamp_origin(origin)
	for entry: Dictionary in ORIGIN_OPTIONS:
		if int(entry["id"]) == idx:
			return str(entry["label"])
	return "左上"


static func get_blend_mode_label(blend_mode: int) -> String:
	match clamp_blend_mode(blend_mode):
		BLEND_ADD:
			return "加算"
		BLEND_SUB:
			return "減算"
		_:
			return "通常"


static func get_easing_label(easing_type: int) -> String:
	match clamp_easing(easing_type):
		EASING_EASE_IN:
			return "ゆっくり始まる"
		EASING_EASE_OUT:
			return "ゆっくり終わる"
		EASING_EASE_IN_OUT:
			return "ゆっくり始まりゆっくり終わる"
		_:
			return "一定速度"


static func evaluate_easing(t: float, easing_type: int) -> float:
	var x := clampf(t, 0.0, 1.0)
	match clamp_easing(easing_type):
		EASING_EASE_IN:
			return x * x
		EASING_EASE_OUT:
			return 1.0 - (1.0 - x) * (1.0 - x)
		EASING_EASE_IN_OUT:
			if x < 0.5:
				return 2.0 * x * x
			var u := -2.0 * x + 2.0
			return 1.0 - (u * u) * 0.5
		_:
			return x


static func normalize_tone(raw: Variant) -> Dictionary:
	if typeof(raw) != TYPE_DICTIONARY:
		return { "red": 0.0, "green": 0.0, "blue": 0.0, "gray": 0.0 }
	var d := raw as Dictionary
	return {
		"red": clampf(float(d.get("red", 0.0)), -255.0, 255.0),
		"green": clampf(float(d.get("green", 0.0)), -255.0, 255.0),
		"blue": clampf(float(d.get("blue", 0.0)), -255.0, 255.0),
		"gray": clampf(float(d.get("gray", 0.0)), 0.0, 255.0),
	}


static func is_default_tone(tone: Dictionary) -> bool:
	return absf(float(tone.get("red", 0.0))) <= 0.01 \
		and absf(float(tone.get("green", 0.0))) <= 0.01 \
		and absf(float(tone.get("blue", 0.0))) <= 0.01 \
		and absf(float(tone.get("gray", 0.0))) <= 0.01


static func list_picture_paths(game_id: String = "") -> PackedStringArray:
	var gid := game_id if not game_id.is_empty() else DatabaseStorage.get_active_game_id()
	var user_root := DatabaseStorage.get_user_game_dir(gid)
	var res_root := DatabaseStorage.get_res_game_dir(gid)
	var lower_rel := DatabaseStorage.PICTURE_REL_DIR
	var camel_rel := "Graphics/Picture/"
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
	if VirtualGameDataLoader.is_active():
		for fname: String in VirtualGameDataLoader.list_files_in_dir(lower_rel):
			if _is_supported_image_name(fname):
				var vp := lower_rel + fname
				var key := vp.to_lower() if OS.get_name() == "Windows" else vp
				if not seen.has(key):
					seen[key] = true
					out.push_back(vp)
	return out


static func resolve_picture_path(path_or_name: String, game_id: String = "") -> String:
	var clean := path_or_name.strip_edges().replace("\\", "/")
	if clean.is_empty():
		return ""
	if clean.begins_with("res://") or clean.begins_with("user://") or FileAccess.file_exists(clean):
		return clean
	if VirtualGameDataLoader.is_active():
		var direct_v := clean if clean.begins_with(DatabaseStorage.PICTURE_REL_DIR) else (DatabaseStorage.PICTURE_REL_DIR + clean)
		if VirtualGameDataLoader.has_file(direct_v):
			return direct_v
	var all_paths := list_picture_paths(game_id)
	var target_lower := clean.to_lower()
	for p: String in all_paths:
		var file_name := p.get_file().to_lower()
		var base_name := file_name.get_basename()
		if file_name == target_lower or base_name == target_lower:
			return p
	return clean


static func format_asset_display_name(asset_path: String, game_id: String = "") -> String:
	var clean := asset_path.strip_edges()
	if clean.is_empty():
		return "(未設定)"
	var base := clean.get_file().get_basename()
	var gid := game_id if not game_id.is_empty() else DatabaseStorage.get_active_game_id()
	if clean.begins_with(DatabaseStorage.get_user_game_dir(gid)):
		return "[%s/picture] %s" % [gid, base]
	if clean.begins_with(DatabaseStorage.get_res_game_dir(gid)):
		return "[%s(res)/picture] %s" % [gid, base]
	var lower := clean.to_lower()
	if lower.contains("/rtp/standard/"):
		return "[rtp/standard/picture] %s" % base
	if lower.contains("/rtp/system/"):
		return "[rtp/system/picture] %s" % base
	if lower.contains("/rtp/notprodact/"):
		return "[rtp/notprodact/picture] %s" % base
	return "[picture] %s" % base


static func load_picture_texture(path_or_name: String, game_id: String = "") -> Texture2D:
	var resolved := resolve_picture_path(path_or_name, game_id)
	if resolved.is_empty():
		return null
	if _tex_cache.has(resolved):
		return _tex_cache[resolved] as Texture2D

	var tex: Texture2D = null
	if ResourceLoader.exists(resolved):
		var res := ResourceLoader.load(resolved)
		if res is Texture2D:
			tex = res as Texture2D
	elif FileAccess.file_exists(resolved):
		var img := Image.load_from_file(resolved)
		if img != null and not img.is_empty():
			tex = ImageTexture.create_from_image(img)
	elif VirtualGameDataLoader.is_active() and VirtualGameDataLoader.has_file(resolved):
		var bytes := VirtualGameDataLoader.read_bytes(resolved)
		if not bytes.is_empty():
			var img := Image.new()
			var err := _load_image_from_buffer_by_ext(img, bytes, resolved)
			if err == OK and not img.is_empty():
				tex = ImageTexture.create_from_image(img)

	if tex != null:
		_tex_cache[resolved] = tex
	return tex


static func list_mask_paths(game_id: String = "") -> PackedStringArray:
	var gid := game_id if not game_id.is_empty() else DatabaseStorage.get_active_game_id()
	var user_root := DatabaseStorage.get_user_game_dir(gid)
	var res_root := DatabaseStorage.get_res_game_dir(gid)
	var lower_rel := DatabaseStorage.MASK_REL_DIR
	var camel_rel := "Graphics/Mask/"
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
	if VirtualGameDataLoader.is_active():
		for fname: String in VirtualGameDataLoader.list_files_in_dir(lower_rel):
			if _is_supported_image_name(fname):
				var vp := lower_rel + fname
				var key := vp.to_lower() if OS.get_name() == "Windows" else vp
				if not seen.has(key):
					seen[key] = true
					out.push_back(vp)
	return out


static func resolve_mask_path(path_or_name: String, game_id: String = "") -> String:
	var clean := path_or_name.strip_edges().replace("\\", "/")
	if clean.is_empty():
		return ""
	if clean.begins_with("res://") or clean.begins_with("user://") or FileAccess.file_exists(clean):
		return clean
	if VirtualGameDataLoader.is_active():
		var direct_v := clean if clean.begins_with(DatabaseStorage.MASK_REL_DIR) else (DatabaseStorage.MASK_REL_DIR + clean)
		if VirtualGameDataLoader.has_file(direct_v):
			return direct_v
	var all_paths := list_mask_paths(game_id)
	var target_lower := clean.to_lower()
	for p: String in all_paths:
		var file_name := p.get_file().to_lower()
		var base_name := file_name.get_basename()
		if file_name == target_lower or base_name == target_lower:
			return p
	return clean


static func format_mask_display_name(asset_path: String, game_id: String = "") -> String:
	var clean := asset_path.strip_edges()
	if clean.is_empty():
		return "(未設定)"
	var base := clean.get_file().get_basename()
	var gid := game_id if not game_id.is_empty() else DatabaseStorage.get_active_game_id()
	if clean.begins_with(DatabaseStorage.get_user_game_dir(gid)):
		return "[%s/mask] %s" % [gid, base]
	if clean.begins_with(DatabaseStorage.get_res_game_dir(gid)):
		return "[%s(res)/mask] %s" % [gid, base]
	var lower := clean.to_lower()
	if lower.contains("/rtp/standard/"):
		return "[rtp/standard/mask] %s" % base
	if lower.contains("/rtp/system/"):
		return "[rtp/system/mask] %s" % base
	if lower.contains("/rtp/notprodact/"):
		return "[rtp/notprodact/mask] %s" % base
	return "[mask] %s" % base


static func load_mask_texture(path_or_name: String, game_id: String = "") -> Texture2D:
	var resolved := resolve_mask_path(path_or_name, game_id)
	if resolved.is_empty():
		return null
	if _tex_cache.has(resolved):
		return _tex_cache[resolved] as Texture2D

	var tex: Texture2D = null
	if ResourceLoader.exists(resolved):
		var res := ResourceLoader.load(resolved)
		if res is Texture2D:
			tex = res as Texture2D
	elif FileAccess.file_exists(resolved):
		var img := Image.load_from_file(resolved)
		if img != null and not img.is_empty():
			tex = ImageTexture.create_from_image(img)
	elif VirtualGameDataLoader.is_active() and VirtualGameDataLoader.has_file(resolved):
		var bytes := VirtualGameDataLoader.read_bytes(resolved)
		if not bytes.is_empty():
			var img := Image.new()
			var err := _load_image_from_buffer_by_ext(img, bytes, resolved)
			if err == OK and not img.is_empty():
				tex = ImageTexture.create_from_image(img)

	if tex != null:
		_tex_cache[resolved] = tex
	return tex


static func _load_image_from_buffer_by_ext(img: Image, bytes: PackedByteArray, path: String) -> Error:
	var lower := path.to_lower()
	if lower.ends_with(".webp"):
		return img.load_webp_from_buffer(bytes)
	if lower.ends_with(".jpg") or lower.ends_with(".jpeg"):
		return img.load_jpg_from_buffer(bytes)
	return img.load_png_from_buffer(bytes)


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


static func _get_tone_shader(blend_mode: int) -> Shader:
	var mode := clamp_blend_mode(blend_mode)
	if _cached_shaders.has(mode):
		return _cached_shaders[mode] as Shader
	var render_mode_line := "render_mode blend_mix;"
	match mode:
		BLEND_ADD:
			render_mode_line = "render_mode blend_add;"
		BLEND_SUB:
			render_mode_line = "render_mode blend_sub;"
	var shader := Shader.new()
	shader.code = "shader_type canvas_item;\n%s\n%s" % [render_mode_line, _PICTURE_TONE_SHADER_BODY]
	_cached_shaders[mode] = shader
	return shader


# ============================================================================
# 5コマンド共通操作（表示 / 移動 / 回転 / 色変更 / 消去）
# ============================================================================

## ピクチャの表示（1〜100番）。補間フレーム > 0 かつウェイトONのときはウェイトキーを返す。
func show_picture(config: Dictionary) -> String:
	_ensure_root()
	var pid := clamp_picture_id(int(config.get("picture_id", 1)))
	var img_path := str(config.get("image_path", "")).strip_edges()
	var origin := clamp_origin(int(config.get("origin", ORIGIN_TOP_LEFT)))
	var x := float(config.get("x", 0.0))
	var y := float(config.get("y", 0.0))
	var scale_x := clampf(float(config.get("scale_x", 100.0)), -1000.0, 1000.0)
	var scale_y := clampf(float(config.get("scale_y", 100.0)), -1000.0, 1000.0)
	var target_opacity := clampf(float(config.get("opacity", 255.0)), 0.0, 255.0)
	var blend_mode := clamp_blend_mode(int(config.get("blend_mode", BLEND_NORMAL)))
	var duration_frames := maxi(0, int(config.get("duration_frames", 0)))
	var easing_type := clamp_easing(int(config.get("easing_type", EASING_LINEAR)))
	var wait_flag := bool(config.get("wait_for_completion", false))
	var explicit_wait_key := str(config.get("wait_key", "")).strip_edges()

	# 同番号の既存ウェイトがあれば先に解除してハングを防ぐ
	if _pictures.has(pid):
		_release_pending_waits(_pictures[pid] as Dictionary)

	var state: Dictionary = {
		"id": pid,
		"image_path": img_path,
		"origin": origin,
		"x": x,
		"y": y,
		"scale_x": scale_x,
		"scale_y": scale_y,
		"opacity": 0.0 if duration_frames > 0 else target_opacity,
		"blend_mode": blend_mode,
		"angle": 0.0,
		"rotation_speed": 0.0,
		"tone": { "red": 0.0, "green": 0.0, "blue": 0.0, "gray": 0.0 },
		"mask_layer": 0,
		"move_active": false,
		"move_start_x": x,
		"move_start_y": y,
		"move_start_scale_x": scale_x,
		"move_start_scale_y": scale_y,
		"move_start_opacity": target_opacity,
		"move_target_x": x,
		"move_target_y": y,
		"move_target_scale_x": scale_x,
		"move_target_scale_y": scale_y,
		"move_target_opacity": target_opacity,
		"move_easing": easing_type,
		"move_duration_frames": 0.0,
		"move_elapsed_frames": 0.0,
		"move_wait_key": "",
		"tone_active": false,
		"tone_start": { "red": 0.0, "green": 0.0, "blue": 0.0, "gray": 0.0 },
		"tone_target": { "red": 0.0, "green": 0.0, "blue": 0.0, "gray": 0.0 },
		"tone_duration_frames": 0.0,
		"tone_elapsed_frames": 0.0,
		"tone_wait_key": "",
	}

	var wait_key := ""
	if duration_frames > 0:
		state["move_active"] = true
		state["move_start_opacity"] = 0.0
		state["move_target_opacity"] = target_opacity
		state["move_duration_frames"] = float(duration_frames)
		state["move_elapsed_frames"] = 0.0
		if wait_flag:
			wait_key = explicit_wait_key if not explicit_wait_key.is_empty() else _next_wait_key("show", pid)
			state["move_wait_key"] = wait_key

	_pictures[pid] = state
	_sync_sprite(pid, state, true)
	pictures_changed.emit()

	if wait_flag and duration_frames <= 0 and not explicit_wait_key.is_empty():
		picture_wait_finished.emit(explicit_wait_key)
	return wait_key


## ピクチャの移動。対象番号が存在しない場合はウェイトがあっても即完了通知する。
func move_picture(config: Dictionary) -> String:
	var pid := clamp_picture_id(int(config.get("picture_id", 1)))
	var wait_flag := bool(config.get("wait_for_completion", true))
	var explicit_wait_key := str(config.get("wait_key", "")).strip_edges()

	if not _pictures.has(pid):
		if wait_flag and not explicit_wait_key.is_empty():
			picture_wait_finished.emit(explicit_wait_key)
		return ""

	var state := _pictures[pid] as Dictionary
	var prev_wait := str(state.get("move_wait_key", ""))
	if not prev_wait.is_empty():
		state["move_wait_key"] = ""
		picture_wait_finished.emit(prev_wait)

	var origin := clamp_origin(int(config.get("origin", int(state.get("origin", ORIGIN_TOP_LEFT)))))
	var target_x := float(config.get("x", float(state.get("x", 0.0))))
	var target_y := float(config.get("y", float(state.get("y", 0.0))))
	var target_scale_x := clampf(float(config.get("scale_x", float(state.get("scale_x", 100.0)))), -1000.0, 1000.0)
	var target_scale_y := clampf(float(config.get("scale_y", float(state.get("scale_y", 100.0)))), -1000.0, 1000.0)
	var target_opacity := clampf(float(config.get("opacity", float(state.get("opacity", 255.0)))), 0.0, 255.0)
	var blend_mode := clamp_blend_mode(int(config.get("blend_mode", int(state.get("blend_mode", BLEND_NORMAL)))))
	var duration_frames := maxi(0, int(config.get("duration_frames", 60)))
	var easing_type := clamp_easing(int(config.get("easing_type", EASING_LINEAR)))

	state["origin"] = origin
	state["blend_mode"] = blend_mode

	var wait_key := ""
	if duration_frames <= 0:
		state["x"] = target_x
		state["y"] = target_y
		state["scale_x"] = target_scale_x
		state["scale_y"] = target_scale_y
		state["opacity"] = target_opacity
		state["move_active"] = false
		state["move_wait_key"] = ""
		_sync_sprite(pid, state, false)
		pictures_changed.emit()
		if wait_flag and not explicit_wait_key.is_empty():
			picture_wait_finished.emit(explicit_wait_key)
		return ""

	state["move_start_x"] = float(state.get("x", 0.0))
	state["move_start_y"] = float(state.get("y", 0.0))
	state["move_start_scale_x"] = float(state.get("scale_x", 100.0))
	state["move_start_scale_y"] = float(state.get("scale_y", 100.0))
	state["move_start_opacity"] = float(state.get("opacity", 255.0))
	state["move_target_x"] = target_x
	state["move_target_y"] = target_y
	state["move_target_scale_x"] = target_scale_x
	state["move_target_scale_y"] = target_scale_y
	state["move_target_opacity"] = target_opacity
	state["move_easing"] = easing_type
	state["move_duration_frames"] = float(duration_frames)
	state["move_elapsed_frames"] = 0.0
	state["move_active"] = true
	if wait_flag:
		wait_key = explicit_wait_key if not explicit_wait_key.is_empty() else _next_wait_key("move", pid)
		state["move_wait_key"] = wait_key

	_sync_sprite(pid, state, false)
	pictures_changed.emit()
	return wait_key


## ピクチャの回転（毎フレーム60FPS基準の回転速度を設定。0で停止）。
func rotate_picture(config: Dictionary) -> void:
	var pid := clamp_picture_id(int(config.get("picture_id", 1)))
	if not _pictures.has(pid):
		return
	var state := _pictures[pid] as Dictionary
	var speed := clampf(float(config.get("speed", 0.0)), -360.0, 360.0)
	state["rotation_speed"] = speed
	pictures_changed.emit()


## ピクチャの色変更（RGB -255〜255, グレー 0〜255）。対象不在時はウェイトを即解除する。
func tint_picture(config: Dictionary) -> String:
	var pid := clamp_picture_id(int(config.get("picture_id", 1)))
	var wait_flag := bool(config.get("wait_for_completion", true))
	var explicit_wait_key := str(config.get("wait_key", "")).strip_edges()

	if not _pictures.has(pid):
		if wait_flag and not explicit_wait_key.is_empty():
			picture_wait_finished.emit(explicit_wait_key)
		return ""

	var state := _pictures[pid] as Dictionary
	var prev_wait := str(state.get("tone_wait_key", ""))
	if not prev_wait.is_empty():
		state["tone_wait_key"] = ""
		picture_wait_finished.emit(prev_wait)

	var target_tone := normalize_tone(config)
	var duration_frames := maxi(0, int(config.get("duration_frames", 60)))

	var wait_key := ""
	if duration_frames <= 0:
		state["tone"] = target_tone
		state["tone_active"] = false
		state["tone_wait_key"] = ""
		_sync_sprite(pid, state, false)
		pictures_changed.emit()
		if wait_flag and not explicit_wait_key.is_empty():
			picture_wait_finished.emit(explicit_wait_key)
		return ""

	state["tone_start"] = normalize_tone(state.get("tone", {}))
	state["tone_target"] = target_tone
	state["tone_duration_frames"] = float(duration_frames)
	state["tone_elapsed_frames"] = 0.0
	state["tone_active"] = true
	if wait_flag:
		wait_key = explicit_wait_key if not explicit_wait_key.is_empty() else _next_wait_key("tint", pid)
		state["tone_wait_key"] = wait_key

	pictures_changed.emit()
	return wait_key


## ピクチャの消去（1〜100番）。
func erase_picture(picture_id: int) -> void:
	if _erase_picture_internal(clamp_picture_id(picture_id)):
		pictures_changed.emit()


## 全ピクチャを消去する。
func clear_all_pictures() -> void:
	var ids := get_all_picture_ids()
	var erased_any := false
	for pid: int in ids:
		if _erase_picture_internal(pid):
			erased_any = true
	if erased_any:
		pictures_changed.emit()


## 指定ピクチャにマスクレイヤー（1〜5、0で解除）を有効化する。
func set_picture_mask(picture_id: int, mask_layer: int) -> void:
	var pid := clamp_picture_id(picture_id)
	if not _pictures.has(pid):
		return
	var state := _pictures[pid] as Dictionary
	var layer := 0 if mask_layer <= 0 else clamp_mask_layer(mask_layer)
	state["mask_layer"] = layer
	_sync_sprite(pid, state, false)
	pictures_changed.emit()


## 指定マスクレイヤー（1〜5）にマスク画像を追加適用する（表示範囲追加／非表示範囲追加）。
func show_mask(layer_id: int, image_path: String, blend_mode: int) -> void:
	var layer := clamp_mask_layer(layer_id)
	var clean_path := image_path.strip_edges()
	if clean_path.is_empty():
		return
	var mode := clamp_mask_blend_mode(blend_mode)
	var ops: Array = _mask_layer_ops.get(layer, [])
	ops.append({
		"image_path": clean_path,
		"blend_mode": mode,
	})
	_mask_layer_ops[layer] = ops
	_rebuild_mask_layer_texture(layer)
	_resync_pictures_using_mask_layer(layer)
	pictures_changed.emit()


## 指定マスクレイヤー（1〜5）のマスクをすべて消去する。
func clear_mask(layer_id: int) -> void:
	var layer := clamp_mask_layer(layer_id)
	_mask_layer_ops.erase(layer)
	_mask_layer_textures.erase(layer)
	_resync_pictures_using_mask_layer(layer)
	pictures_changed.emit()


## 全マスクレイヤーの操作数を返す（テスト・状態確認用）。
func get_mask_layer_ops(layer_id: int) -> Array:
	var layer := clamp_mask_layer(layer_id)
	if not _mask_layer_ops.has(layer):
		return []
	return (_mask_layer_ops[layer] as Array).duplicate(true)


## 指定マスクレイヤーの合成テクスチャを返す（未設定時は null）。
func get_mask_layer_texture(layer_id: int) -> ImageTexture:
	var layer := clamp_mask_layer(layer_id)
	return _mask_layer_textures.get(layer, null) as ImageTexture


## マスクレイヤー状態をセーブ用辞書（key: String(layer)）として返す。
func export_mask_states() -> Dictionary:
	var out: Dictionary = {}
	for raw_layer in _mask_layer_ops.keys():
		var layer := clamp_mask_layer(int(raw_layer))
		var ops := _mask_layer_ops[raw_layer] as Array
		if ops.is_empty():
			continue
		var list_copy: Array = []
		for entry in ops:
			if typeof(entry) == TYPE_DICTIONARY:
				var d := entry as Dictionary
				list_copy.append({
					"image_path": str(d.get("image_path", "")).strip_edges(),
					"blend_mode": clamp_mask_blend_mode(int(d.get("blend_mode", MASK_BLEND_ADD_VISIBLE))),
				})
		if not list_copy.is_empty():
			out[str(layer)] = list_copy
	return out


## セーブデータ等からマスクレイヤー状態を復元する。
func import_mask_states(saved: Variant) -> void:
	_mask_layer_ops.clear()
	_mask_layer_textures.clear()
	if typeof(saved) == TYPE_DICTIONARY:
		var d := saved as Dictionary
		for raw_k in d.keys():
			var layer := clamp_mask_layer(int(str(raw_k)))
			var raw_list = d[raw_k]
			if typeof(raw_list) != TYPE_ARRAY:
				continue
			var ops: Array = []
			for entry in raw_list:
				if typeof(entry) != TYPE_DICTIONARY:
					continue
				var ed := entry as Dictionary
				var p := str(ed.get("image_path", "")).strip_edges()
				if p.is_empty():
					continue
				ops.append({
					"image_path": p,
					"blend_mode": clamp_mask_blend_mode(int(ed.get("blend_mode", MASK_BLEND_ADD_VISIBLE))),
				})
			if not ops.is_empty():
				_mask_layer_ops[layer] = ops
				_rebuild_mask_layer_texture(layer)
	for layer_idx in range(MIN_MASK_LAYER, MAX_MASK_LAYER + 1):
		_resync_pictures_using_mask_layer(layer_idx)
	pictures_changed.emit()


func _resolve_mask_canvas_size() -> Vector2i:
	if is_inside_tree():
		var vp := get_viewport()
		if vp != null:
			var vr := vp.get_visible_rect().size
			if vr.x >= 16.0 and vr.y >= 16.0:
				_mask_canvas_size = Vector2i(int(round(vr.x)), int(round(vr.y)))
	return _mask_canvas_size


func _rebuild_mask_layer_texture(layer: int) -> void:
	var ops: Array = _mask_layer_ops.get(layer, [])
	if ops.is_empty():
		_mask_layer_textures.erase(layer)
		return
	var loaded_entries: Array[Dictionary] = []
	var first_img_size := Vector2i.ZERO
	for entry in ops:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var d := entry as Dictionary
		var tex := load_mask_texture(str(d.get("image_path", "")))
		if tex == null:
			continue
		var img := tex.get_image()
		if img == null or img.is_empty():
			continue
		if img.is_compressed():
			img.decompress()
		var work := img.duplicate() as Image
		work.convert(Image.FORMAT_RGBA8)
		if first_img_size == Vector2i.ZERO:
			first_img_size = Vector2i(work.get_width(), work.get_height())
		loaded_entries.append({
			"image": work,
			"blend_mode": clamp_mask_blend_mode(int(d.get("blend_mode", MASK_BLEND_ADD_VISIBLE))),
		})
	if loaded_entries.is_empty():
		_mask_layer_textures.erase(layer)
		return

	var base_size := _resolve_mask_canvas_size()
	# 計算負荷を抑えつつ滑らかに補間するため、最大幅512px基準に合わせる（比率維持）
	var target_w := mini(base_size.x, 512)
	var aspect := float(base_size.y) / float(maxi(1, base_size.x))
	var target_h := maxi(1, int(round(float(target_w) * aspect)))
	if first_img_size.x > 0 and first_img_size.y > 0 and not is_inside_tree():
		target_w = mini(first_img_size.x, 512)
		target_h = mini(first_img_size.y, 512)

	var first_mode := int(loaded_entries[0]["blend_mode"])
	var init_val := 0.0 if first_mode == MASK_BLEND_ADD_VISIBLE else 1.0
	var accum := PackedFloat32Array()
	accum.resize(target_w * target_h)
	accum.fill(init_val)

	for le: Dictionary in loaded_entries:
		var src := le["image"] as Image
		var mode := int(le["blend_mode"])
		if src.get_width() != target_w or src.get_height() != target_h:
			src.resize(target_w, target_h, Image.INTERPOLATE_BILINEAR)
		var data := src.get_data()
		var pixel_count := target_w * target_h
		for i in range(pixel_count):
			var off := i * 4
			var r := float(data[off]) / 255.0
			var g := float(data[off + 1]) / 255.0
			var b := float(data[off + 2]) / 255.0
			var a := float(data[off + 3]) / 255.0
			var lum := (r * 0.299 + g * 0.587 + b * 0.114) * a
			if mode == MASK_BLEND_ADD_VISIBLE:
				accum[i] = clampf(accum[i] + lum, 0.0, 1.0)
			else:
				accum[i] = clampf(accum[i] - lum, 0.0, 1.0)

	var out_img := Image.create(target_w, target_h, false, Image.FORMAT_RGBA8)
	var out_bytes := PackedByteArray()
	out_bytes.resize(target_w * target_h * 4)
	for i in range(target_w * target_h):
		var v := clampi(int(round(accum[i] * 255.0)), 0, 255)
		var off := i * 4
		out_bytes[off] = v
		out_bytes[off + 1] = v
		out_bytes[off + 2] = v
		out_bytes[off + 3] = 255
	out_img.set_data(target_w, target_h, false, Image.FORMAT_RGBA8, out_bytes)
	_mask_layer_textures[layer] = ImageTexture.create_from_image(out_img)


func _resync_pictures_using_mask_layer(layer: int) -> void:
	for raw_pid in _pictures.keys():
		var pid := int(raw_pid)
		var st := _pictures[pid] as Dictionary
		if int(st.get("mask_layer", 0)) == layer:
			_sync_sprite(pid, st, false)


func _erase_picture_internal(pid: int) -> bool:
	var existed := false
	if _pictures.has(pid):
		existed = true
		_release_pending_waits(_pictures[pid] as Dictionary)
		_pictures.erase(pid)
	if _sprites.has(pid):
		existed = true
		var sp := _sprites[pid] as Sprite2D
		_sprites.erase(pid)
		if sp != null and is_instance_valid(sp):
			sp.queue_free()
	return existed


## 60FPS基準のフレーム数だけ全ピクチャの補間・回転を進める（テストからも決定的に呼び出し可能）。
func step_frames(delta_frames: float) -> void:
	if delta_frames <= 0.0 or _pictures.is_empty():
		return
	var any_changed := false
	var finished_wait_keys: Array[String] = []
	for raw_pid in _pictures.keys():
		var pid := int(raw_pid)
		if not _pictures.has(pid):
			continue
		var state := _pictures[pid] as Dictionary
		var dirty := false

		if bool(state.get("move_active", false)):
			var dur := maxf(1.0, float(state.get("move_duration_frames", 1.0)))
			var elapsed := float(state.get("move_elapsed_frames", 0.0)) + delta_frames
			state["move_elapsed_frames"] = elapsed
			var raw_t := clampf(elapsed / dur, 0.0, 1.0)
			var e_t := evaluate_easing(raw_t, int(state.get("move_easing", EASING_LINEAR)))
			state["x"] = lerpf(float(state.get("move_start_x", 0.0)), float(state.get("move_target_x", 0.0)), e_t)
			state["y"] = lerpf(float(state.get("move_start_y", 0.0)), float(state.get("move_target_y", 0.0)), e_t)
			state["scale_x"] = lerpf(float(state.get("move_start_scale_x", 100.0)), float(state.get("move_target_scale_x", 100.0)), e_t)
			state["scale_y"] = lerpf(float(state.get("move_start_scale_y", 100.0)), float(state.get("move_target_scale_y", 100.0)), e_t)
			state["opacity"] = lerpf(float(state.get("move_start_opacity", 255.0)), float(state.get("move_target_opacity", 255.0)), e_t)
			dirty = true
			if raw_t >= 1.0:
				state["move_active"] = false
				var wk := str(state.get("move_wait_key", ""))
				if not wk.is_empty():
					state["move_wait_key"] = ""
					finished_wait_keys.append(wk)

		var rot_speed := float(state.get("rotation_speed", 0.0))
		if not is_zero_approx(rot_speed):
			var next_angle := fmod(float(state.get("angle", 0.0)) + rot_speed * delta_frames, 360.0)
			state["angle"] = next_angle
			dirty = true

		if bool(state.get("tone_active", false)):
			var t_dur := maxf(1.0, float(state.get("tone_duration_frames", 1.0)))
			var t_elapsed := float(state.get("tone_elapsed_frames", 0.0)) + delta_frames
			state["tone_elapsed_frames"] = t_elapsed
			var t_raw := clampf(t_elapsed / t_dur, 0.0, 1.0)
			var s_tone := state.get("tone_start", {}) as Dictionary
			var e_tone := state.get("tone_target", {}) as Dictionary
			state["tone"] = {
				"red": lerpf(float(s_tone.get("red", 0.0)), float(e_tone.get("red", 0.0)), t_raw),
				"green": lerpf(float(s_tone.get("green", 0.0)), float(e_tone.get("green", 0.0)), t_raw),
				"blue": lerpf(float(s_tone.get("blue", 0.0)), float(e_tone.get("blue", 0.0)), t_raw),
				"gray": lerpf(float(s_tone.get("gray", 0.0)), float(e_tone.get("gray", 0.0)), t_raw),
			}
			dirty = true
			if t_raw >= 1.0:
				state["tone_active"] = false
				var twk := str(state.get("tone_wait_key", ""))
				if not twk.is_empty():
					state["tone_wait_key"] = ""
					finished_wait_keys.append(twk)

		if dirty:
			_sync_sprite(pid, state, false)
			any_changed = true

	if any_changed:
		pictures_changed.emit()

	# コールバック内で消去・再表示が起きても反復中の Sprite2D が再生成されないよう最後に通知する
	for wk: String in finished_wait_keys:
		picture_wait_finished.emit(wk)


# ============================================================================
# 状態照会・セーブ＆ロード連携
# ============================================================================

func has_picture(picture_id: int) -> bool:
	return _pictures.has(clamp_picture_id(picture_id))


func get_picture_state(picture_id: int) -> Dictionary:
	var pid := clamp_picture_id(picture_id)
	if not _pictures.has(pid):
		return {}
	return (_pictures[pid] as Dictionary).duplicate(true)


func get_picture_sprite(picture_id: int) -> Sprite2D:
	var pid := clamp_picture_id(picture_id)
	if not _sprites.has(pid):
		return null
	var sp := _sprites[pid] as Sprite2D
	return sp if (sp != null and is_instance_valid(sp)) else null


func get_all_picture_ids() -> PackedInt32Array:
	var out := PackedInt32Array()
	var keys := _pictures.keys()
	keys.sort()
	for k in keys:
		out.push_back(int(k))
	return out


## セーブデータへ保存可能な永続状態辞書（key: String(picture_id)）を返す。
func export_states() -> Dictionary:
	var out: Dictionary = {}
	for raw_pid in _pictures.keys():
		var pid := int(raw_pid)
		var st := _pictures[pid] as Dictionary
		var final_x := float(st.get("move_target_x", st.get("x", 0.0))) if bool(st.get("move_active", false)) else float(st.get("x", 0.0))
		var final_y := float(st.get("move_target_y", st.get("y", 0.0))) if bool(st.get("move_active", false)) else float(st.get("y", 0.0))
		var final_sx := float(st.get("move_target_scale_x", st.get("scale_x", 100.0))) if bool(st.get("move_active", false)) else float(st.get("scale_x", 100.0))
		var final_sy := float(st.get("move_target_scale_y", st.get("scale_y", 100.0))) if bool(st.get("move_active", false)) else float(st.get("scale_y", 100.0))
		var final_op := float(st.get("move_target_opacity", st.get("opacity", 255.0))) if bool(st.get("move_active", false)) else float(st.get("opacity", 255.0))
		var final_tone := normalize_tone(st.get("tone_target", st.get("tone", {}))) if bool(st.get("tone_active", false)) else normalize_tone(st.get("tone", {}))
		out[str(pid)] = {
			"id": pid,
			"image_path": str(st.get("image_path", "")),
			"origin": clamp_origin(int(st.get("origin", ORIGIN_TOP_LEFT))),
			"x": final_x,
			"y": final_y,
			"scale_x": final_sx,
			"scale_y": final_sy,
			"opacity": clampf(final_op, 0.0, 255.0),
			"blend_mode": clamp_blend_mode(int(st.get("blend_mode", BLEND_NORMAL))),
			"angle": float(st.get("angle", 0.0)),
			"rotation_speed": float(st.get("rotation_speed", 0.0)),
			"tone": final_tone,
			"mask_layer": 0 if int(st.get("mask_layer", 0)) <= 0 else clamp_mask_layer(int(st.get("mask_layer", 0))),
		}
	return out


## セーブデータ等から全ピクチャ状態を復元する。
func import_states(saved: Variant) -> void:
	var ids := get_all_picture_ids()
	for pid: int in ids:
		_erase_picture_internal(pid)
	if typeof(saved) != TYPE_DICTIONARY:
		pictures_changed.emit()
		return
	_ensure_root()
	var d := saved as Dictionary
	for raw_k in d.keys():
		var row = d[raw_k]
		if typeof(row) != TYPE_DICTIONARY:
			continue
		var entry := row as Dictionary
		var pid := clamp_picture_id(int(entry.get("id", int(str(raw_k)))))
		var tone := normalize_tone(entry.get("tone", {}))
		var x := float(entry.get("x", 0.0))
		var y := float(entry.get("y", 0.0))
		var sx := clampf(float(entry.get("scale_x", 100.0)), -1000.0, 1000.0)
		var sy := clampf(float(entry.get("scale_y", 100.0)), -1000.0, 1000.0)
		var op := clampf(float(entry.get("opacity", 255.0)), 0.0, 255.0)
		var state: Dictionary = {
			"id": pid,
			"image_path": str(entry.get("image_path", "")).strip_edges(),
			"origin": clamp_origin(int(entry.get("origin", ORIGIN_TOP_LEFT))),
			"x": x,
			"y": y,
			"scale_x": sx,
			"scale_y": sy,
			"opacity": op,
			"blend_mode": clamp_blend_mode(int(entry.get("blend_mode", BLEND_NORMAL))),
			"angle": float(entry.get("angle", 0.0)),
			"rotation_speed": clampf(float(entry.get("rotation_speed", 0.0)), -360.0, 360.0),
			"tone": tone,
			"mask_layer": 0 if int(entry.get("mask_layer", 0)) <= 0 else clamp_mask_layer(int(entry.get("mask_layer", 0))),
			"move_active": false,
			"move_start_x": x,
			"move_start_y": y,
			"move_start_scale_x": sx,
			"move_start_scale_y": sy,
			"move_start_opacity": op,
			"move_target_x": x,
			"move_target_y": y,
			"move_target_scale_x": sx,
			"move_target_scale_y": sy,
			"move_target_opacity": op,
			"move_easing": EASING_LINEAR,
			"move_duration_frames": 0.0,
			"move_elapsed_frames": 0.0,
			"move_wait_key": "",
			"tone_active": false,
			"tone_start": tone.duplicate(true),
			"tone_target": tone.duplicate(true),
			"tone_duration_frames": 0.0,
			"tone_elapsed_frames": 0.0,
			"tone_wait_key": "",
		}
		_pictures[pid] = state
		_sync_sprite(pid, state, true)
	pictures_changed.emit()


# ============================================================================
# 内部処理（スプライト同期・マテリアル適用・ウェイト管理）
# ============================================================================

func _next_wait_key(kind: String, pid: int) -> String:
	_wait_seq += 1
	return "pic_%s_%d_%d" % [kind, pid, _wait_seq]


func _release_pending_waits(state: Dictionary) -> void:
	var mwk := str(state.get("move_wait_key", ""))
	if not mwk.is_empty():
		state["move_wait_key"] = ""
		state["move_active"] = false
		picture_wait_finished.emit(mwk)
	var twk := str(state.get("tone_wait_key", ""))
	if not twk.is_empty():
		state["tone_wait_key"] = ""
		state["tone_active"] = false
		picture_wait_finished.emit(twk)


func _sync_sprite(pid: int, state: Dictionary, reload_texture: bool) -> void:
	_ensure_root()
	var sp: Sprite2D = null
	if _sprites.has(pid):
		sp = _sprites[pid] as Sprite2D
	if sp == null or not is_instance_valid(sp):
		sp = Sprite2D.new()
		sp.name = "Picture_%03d" % pid
		sp.centered = false
		sp.z_index = pid
		_picture_root.add_child(sp)
		_sprites[pid] = sp

	if reload_texture:
		var img_path := str(state.get("image_path", ""))
		sp.texture = load_picture_texture(img_path)

	var tex_size := sp.texture.get_size() if sp.texture != null else Vector2.ZERO
	var origin_factor := get_origin_factor(int(state.get("origin", ORIGIN_TOP_LEFT)))
	sp.centered = false
	sp.offset = Vector2(-tex_size.x * origin_factor.x, -tex_size.y * origin_factor.y)
	sp.position = Vector2(float(state.get("x", 0.0)), float(state.get("y", 0.0)))
	sp.scale = Vector2(float(state.get("scale_x", 100.0)) / 100.0, float(state.get("scale_y", 100.0)) / 100.0)
	sp.rotation_degrees = float(state.get("angle", 0.0))
	sp.z_index = pid

	var alpha := clampf(float(state.get("opacity", 255.0)) / 255.0, 0.0, 1.0)
	sp.modulate = Color(1.0, 1.0, 1.0, alpha)
	sp.visible = (sp.texture != null and alpha > 0.001)

	var mask_layer := 0 if int(state.get("mask_layer", 0)) <= 0 else clamp_mask_layer(int(state.get("mask_layer", 0)))
	_apply_sprite_material(sp, int(state.get("blend_mode", BLEND_NORMAL)), normalize_tone(state.get("tone", {})), mask_layer)


func _apply_sprite_material(sp: Sprite2D, blend_mode: int, tone: Dictionary, mask_layer: int = 0) -> void:
	var mode := clamp_blend_mode(blend_mode)
	var mask_tex: ImageTexture = _mask_layer_textures.get(mask_layer, null) as ImageTexture if mask_layer > 0 else null
	var use_mask := (mask_tex != null)
	if is_default_tone(tone) and not use_mask:
		if mode == BLEND_NORMAL:
			sp.material = null
		else:
			var cmat := sp.material as CanvasItemMaterial
			if cmat == null:
				cmat = CanvasItemMaterial.new()
				sp.material = cmat
			cmat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD if mode == BLEND_ADD else CanvasItemMaterial.BLEND_MODE_SUB
		return

	var shader := _get_tone_shader(mode)
	var smat := sp.material as ShaderMaterial
	if smat == null or smat.shader != shader:
		smat = ShaderMaterial.new()
		smat.shader = shader
		sp.material = smat
	smat.set_shader_parameter("tone", Vector4(
		float(tone.get("red", 0.0)),
		float(tone.get("green", 0.0)),
		float(tone.get("blue", 0.0)),
		float(tone.get("gray", 0.0))
	))
	smat.set_shader_parameter("mask_enabled", use_mask)
	if use_mask:
		smat.set_shader_parameter("mask_tex", mask_tex)
