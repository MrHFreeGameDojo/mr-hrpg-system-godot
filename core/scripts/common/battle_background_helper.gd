extends RefCounted
class_name BattleBackgroundHelper

## 戦闘背景のレイヤー1〜3画像探索・色調/ネガポジ反転/ぼかしシェーダー適用・3層重ね描画を担うヘルパー。

const IMAGE_EXTENSIONS: PackedStringArray = [".png", ".webp", ".jpg", ".jpeg"]
const NONE_BG_ID := "__none__"

const LAYER_SHADER_CODE := """
shader_type canvas_item;

uniform float hue_deg : hint_range(-180.0, 180.0) = 0.0;
uniform float saturation : hint_range(-100.0, 100.0) = 0.0;
uniform float brightness : hint_range(-100.0, 100.0) = 0.0;
uniform float red_shift : hint_range(-100.0, 100.0) = 0.0;
uniform float green_shift : hint_range(-100.0, 100.0) = 0.0;
uniform float blue_shift : hint_range(-100.0, 100.0) = 0.0;
uniform float invert_enabled : hint_range(0.0, 1.0) = 0.0;
uniform float blur_strength : hint_range(0.0, 10.0) = 0.0;

vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

vec3 hsv2rgb(vec3 c) {
	vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
	vec3 p = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
	return c.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
}

float apply_channel_shift(float v, float shift_pct) {
	float s = clamp(shift_pct / 100.0, -1.0, 1.0);
	if (s >= 0.0) {
		return clamp(v + s * 0.55 * (1.0 - v * 0.45), 0.0, 1.0);
	}
	return clamp(v * (1.0 + s), 0.0, 1.0);
}

vec4 sample_with_blur(sampler2D tex_sampler, vec2 uv, vec2 px_size, float strength) {
	if (strength <= 0.001) {
		return texture(tex_sampler, uv);
	}
	vec2 off = px_size * strength * 1.5;
	vec4 sum = texture(tex_sampler, uv) * 0.20;
	sum += texture(tex_sampler, uv + vec2(off.x, 0.0)) * 0.12;
	sum += texture(tex_sampler, uv - vec2(off.x, 0.0)) * 0.12;
	sum += texture(tex_sampler, uv + vec2(0.0, off.y)) * 0.12;
	sum += texture(tex_sampler, uv - vec2(0.0, off.y)) * 0.12;
	sum += texture(tex_sampler, uv + vec2(off.x, off.y)) * 0.08;
	sum += texture(tex_sampler, uv + vec2(-off.x, off.y)) * 0.08;
	sum += texture(tex_sampler, uv + vec2(off.x, -off.y)) * 0.08;
	sum += texture(tex_sampler, uv + vec2(-off.x, -off.y)) * 0.08;
	return sum;
}

void fragment() {
	vec4 tex = sample_with_blur(TEXTURE, UV, TEXTURE_PIXEL_SIZE, blur_strength) * COLOR;
	vec3 hsv = rgb2hsv(tex.rgb);
	hsv.x = fract(hsv.x + hue_deg / 360.0);
	hsv.y = clamp(hsv.y * (1.0 + saturation / 100.0), 0.0, 1.0);
	float bri_norm = brightness / 100.0;
	if (bri_norm >= 0.0) {
		hsv.z = mix(hsv.z, 1.0, bri_norm);
	} else {
		hsv.z = clamp(hsv.z * (1.0 + bri_norm), 0.0, 1.0);
	}
	vec3 rgb = hsv2rgb(hsv);
	rgb.r = apply_channel_shift(rgb.r, red_shift);
	rgb.g = apply_channel_shift(rgb.g, green_shift);
	rgb.b = apply_channel_shift(rgb.b, blue_shift);
	if (invert_enabled > 0.5) {
		rgb = vec3(1.0) - rgb;
	}
	COLOR = vec4(rgb, tex.a);
}
"""

static var _cached_shader: Shader = null
static var _cached_bg_db: BattleBackgroundDatabase = null


static func clear_cache() -> void:
	_cached_bg_db = null


static func get_background_database(override_db: BattleBackgroundDatabase = null) -> BattleBackgroundDatabase:
	if override_db != null:
		return override_db
	if _cached_bg_db == null:
		_cached_bg_db = DatabaseStorage.load_battle_background_database()
	return _cached_bg_db


static func _get_layer_shader() -> Shader:
	if _cached_shader == null:
		_cached_shader = Shader.new()
		_cached_shader.code = LAYER_SHADER_CODE
	return _cached_shader


static func is_layer_shader_needed(layer: BattleBackgroundLayerData) -> bool:
	if layer == null:
		return false
	return (not is_zero_approx(layer.hue)) \
		or (not is_zero_approx(layer.saturation)) \
		or (not is_zero_approx(layer.brightness)) \
		or (not is_zero_approx(layer.red)) \
		or (not is_zero_approx(layer.green)) \
		or (not is_zero_approx(layer.blue)) \
		or layer.invert_colors \
		or (layer.blur_strength > 0.001)


static func apply_layer_to_rect(trect: TextureRect, layer: BattleBackgroundLayerData) -> void:
	if trect == null or not is_instance_valid(trect):
		return
	if layer == null or layer.image_path.strip_edges().is_empty():
		trect.texture = null
		trect.visible = false
		trect.material = null
		return
	var tex := DatabaseStorage.load_texture_from_path(layer.image_path.strip_edges())
	trect.texture = tex
	trect.visible = (tex != null)
	if tex == null or not is_layer_shader_needed(layer):
		trect.material = null
		return
	var mat := trect.material as ShaderMaterial
	if mat == null or mat.shader != _get_layer_shader():
		mat = ShaderMaterial.new()
		mat.shader = _get_layer_shader()
		trect.material = mat
	mat.set_shader_parameter("hue_deg", clampf(layer.hue, -180.0, 180.0))
	mat.set_shader_parameter("saturation", clampf(layer.saturation, -100.0, 100.0))
	mat.set_shader_parameter("brightness", clampf(layer.brightness, -100.0, 100.0))
	mat.set_shader_parameter("red_shift", clampf(layer.red, -100.0, 100.0))
	mat.set_shader_parameter("green_shift", clampf(layer.green, -100.0, 100.0))
	mat.set_shader_parameter("blue_shift", clampf(layer.blue, -100.0, 100.0))
	mat.set_shader_parameter("invert_enabled", 1.0 if layer.invert_colors else 0.0)
	mat.set_shader_parameter("blur_strength", clampf(layer.blur_strength, 0.0, 10.0))


## 3層 (1 -> 2 -> 3) の TextureRect を内包する背景コンテナを生成する。
static func create_layered_canvas(parent: Control) -> Dictionary:
	var root := Control.new()
	root.name = "BattleBackgroundLayers"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.clip_contents = true
	if parent != null:
		parent.add_child(root)

	var rects: Array[TextureRect] = []
	for i in range(3):
		var tr := TextureRect.new()
		tr.name = "Layer%d" % (i + 1)
		tr.set_anchors_preset(Control.PRESET_FULL_RECT)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_SCALE
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tr.visible = false
		root.add_child(tr)
		rects.append(tr)

	return { "root": root, "rects": rects }


static func apply_background_to_canvas(canvas_info: Dictionary, bg_data: BattleBackgroundData) -> void:
	var rects: Array = canvas_info.get("rects", [])
	if rects.size() < 3:
		return
	if bg_data == null:
		for r in rects:
			if r is TextureRect:
				(r as TextureRect).texture = null
				(r as TextureRect).visible = false
				(r as TextureRect).material = null
		return
	bg_data.ensure_layers()
	apply_layer_to_rect(rects[0] as TextureRect, bg_data.layer1)
	apply_layer_to_rect(rects[1] as TextureRect, bg_data.layer2)
	apply_layer_to_rect(rects[2] as TextureRect, bg_data.layer3)


static func list_layer_graphic_paths(layer_num: int, game_id: String = "") -> PackedStringArray:
	var n := clampi(layer_num, 1, 3)
	var gid := game_id if not game_id.is_empty() else DatabaseStorage.get_active_game_id()
	var user_root := DatabaseStorage.get_user_game_dir(gid)
	var res_root := DatabaseStorage.get_res_game_dir(gid)
	var lower_rel := "graphics/battleback%d/" % n
	var camel_rel := "Graphics/BattleBack%d/" % n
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


static func format_asset_display_name(asset_path: String, layer_num: int, game_id: String = "") -> String:
	var clean := asset_path.strip_edges()
	if clean.is_empty():
		return "(未設定)"
	var base := clean.get_file().get_basename()
	var gid := game_id if not game_id.is_empty() else DatabaseStorage.get_active_game_id()
	var tag := "BB%d" % clampi(layer_num, 1, 3)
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
