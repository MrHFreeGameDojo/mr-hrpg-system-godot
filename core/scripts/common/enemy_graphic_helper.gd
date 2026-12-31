extends RefCounted
class_name EnemyGraphicHelper

## 敵画像のパス列挙・プレビュー読込・色調整 (色相/彩度/明度/R/G/B) シェーダーを統一管理するヘルパー。

const RTP_STANDARD_CHARAPIC_DIR := "res://resources/rtp/standard/graphics/charapic/"
const RTP_KEMOPLE_CHARAPIC_DIR := "res://resources/rtp/kemople/graphics/charapic/"
const RTP_NOTPRODACT_CHARAPIC_DIR := "res://resources/rtp/notprodact/graphics/charapic/"
const RTP_SYSTEM_CHARAPIC_DIR := "res://resources/rtp/system/graphics/charapic/"
const RTP_STANDARD_ENEMY_DIR := "res://resources/rtp/standard/graphics/enemy/"
const RTP_NOTPRODACT_ENEMY_DIR := "res://resources/rtp/notprodact/graphics/enemy/"
const RTP_SYSTEM_ENEMY_DIR := "res://resources/rtp/system/graphics/enemy/"
const IMAGE_EXTENSIONS: PackedStringArray = [".png", ".webp", ".jpg", ".jpeg"]

const ENEMY_COLOR_SHADER_CODE := """
shader_type canvas_item;

uniform float hue_deg : hint_range(-180.0, 180.0) = 0.0;
uniform float saturation : hint_range(-100.0, 100.0) = 0.0;
uniform float brightness : hint_range(-100.0, 100.0) = 0.0;
uniform float red_shift : hint_range(-100.0, 100.0) = 0.0;
uniform float green_shift : hint_range(-100.0, 100.0) = 0.0;
uniform float blue_shift : hint_range(-100.0, 100.0) = 0.0;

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

void fragment() {
	vec4 tex = texture(TEXTURE, UV) * COLOR;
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
	COLOR = vec4(rgb, tex.a);
}
"""

static var _cached_shader: Shader = null
static var _tex_cache: Dictionary = {}


static func default_color_params() -> Dictionary:
	return {
		"hue": 0.0,
		"saturation": 0.0,
		"brightness": 0.0,
		"red": 0.0,
		"green": 0.0,
		"blue": 0.0,
		"scale": 1.0,
	}


static func get_enemy_scale(battler: Object) -> float:
	if battler == null:
		return 1.0
	var v: Variant = battler.get("enemy_scale")
	if v is int or v is float:
		return clampf(float(v), 0.1, 10.0)
	return 1.0


static func get_color_params_from_battler(battler: Object) -> Dictionary:
	var params := default_color_params()
	if battler == null:
		return params
	var prop_map := {
		"hue": "enemy_hue",
		"saturation": "enemy_saturation",
		"brightness": "enemy_brightness",
		"red": "enemy_red",
		"green": "enemy_green",
		"blue": "enemy_blue",
		"scale": "enemy_scale",
	}
	for k: String in prop_map.keys():
		var v: Variant = battler.get(prop_map[k])
		if v is int or v is float:
			params[k] = float(v)
	return params


static func apply_color_params_to_battler(battler: Object, params: Dictionary) -> void:
	if battler == null:
		return
	var defaults := default_color_params()
	var prop_map := {
		"hue": "enemy_hue",
		"saturation": "enemy_saturation",
		"brightness": "enemy_brightness",
		"red": "enemy_red",
		"green": "enemy_green",
		"blue": "enemy_blue",
		"scale": "enemy_scale",
	}
	for k: String in prop_map.keys():
		battler.set(prop_map[k], float(params.get(k, defaults[k])))


static func is_default_color_params(params: Dictionary) -> bool:
	return is_zero_approx(float(params.get("hue", 0.0))) \
		and is_zero_approx(float(params.get("saturation", 0.0))) \
		and is_zero_approx(float(params.get("brightness", 0.0))) \
		and is_zero_approx(float(params.get("red", 0.0))) \
		and is_zero_approx(float(params.get("green", 0.0))) \
		and is_zero_approx(float(params.get("blue", 0.0)))


static func _get_enemy_color_shader() -> Shader:
	if _cached_shader == null:
		_cached_shader = Shader.new()
		_cached_shader.code = ENEMY_COLOR_SHADER_CODE
	return _cached_shader


static func apply_color_material(canvas_item: CanvasItem, params_or_battler: Variant) -> void:
	if canvas_item == null or not is_instance_valid(canvas_item):
		return
	var params: Dictionary
	if params_or_battler is Dictionary:
		params = params_or_battler as Dictionary
	elif params_or_battler is Object:
		params = get_color_params_from_battler(params_or_battler as Object)
	else:
		params = default_color_params()

	if is_default_color_params(params):
		canvas_item.material = null
		return

	var mat := canvas_item.material as ShaderMaterial
	if mat == null or mat.shader != _get_enemy_color_shader():
		mat = ShaderMaterial.new()
		mat.shader = _get_enemy_color_shader()
		canvas_item.material = mat

	mat.set_shader_parameter("hue_deg", clampf(float(params.get("hue", 0.0)), -180.0, 180.0))
	mat.set_shader_parameter("saturation", clampf(float(params.get("saturation", 0.0)), -100.0, 100.0))
	mat.set_shader_parameter("brightness", clampf(float(params.get("brightness", 0.0)), -100.0, 100.0))
	mat.set_shader_parameter("red_shift", clampf(float(params.get("red", 0.0)), -100.0, 100.0))
	mat.set_shader_parameter("green_shift", clampf(float(params.get("green", 0.0)), -100.0, 100.0))
	mat.set_shader_parameter("blue_shift", clampf(float(params.get("blue", 0.0)), -100.0, 100.0))


static func load_enemy_texture(path: String) -> Texture2D:
	var clean := path.strip_edges()
	if clean.is_empty():
		return null
	if _tex_cache.has(clean):
		return _tex_cache[clean] as Texture2D

	var tex: Texture2D = null
	if ResourceLoader.exists(clean):
		var res := ResourceLoader.load(clean)
		if res is Texture2D:
			tex = res as Texture2D
	elif clean.begins_with("user://") or FileAccess.file_exists(clean):
		var img := Image.load_from_file(clean)
		if img != null and not img.is_empty():
			tex = ImageTexture.create_from_image(img)

	_tex_cache[clean] = tex
	return tex


static func list_enemy_graphic_paths(category: String = "all", game_id: String = "") -> PackedStringArray:
	var gid := game_id if not game_id.is_empty() else DatabaseStorage.get_active_game_id()
	var dirs: Array[String] = []
	if category == "all" or category == "charapic":
		dirs.append(DatabaseStorage.get_user_charapic_dir(gid))
		dirs.append(DatabaseStorage.get_res_charapic_dir(gid))
		dirs.append(RTP_STANDARD_CHARAPIC_DIR)
		dirs.append(RTP_KEMOPLE_CHARAPIC_DIR)
		dirs.append(RTP_NOTPRODACT_CHARAPIC_DIR)
		dirs.append(RTP_SYSTEM_CHARAPIC_DIR)
	if category == "all" or category == "enemy":
		dirs.append(DatabaseStorage.get_user_enemy_dir(gid))
		dirs.append(DatabaseStorage.get_res_enemy_dir(gid))
		dirs.append(RTP_STANDARD_ENEMY_DIR)
		dirs.append(RTP_NOTPRODACT_ENEMY_DIR)
		dirs.append(RTP_SYSTEM_ENEMY_DIR)

	var out := PackedStringArray()
	var seen_paths := {}
	for dir_path: String in dirs:
		for full_path: String in _list_image_assets(dir_path):
			if not seen_paths.has(full_path):
				seen_paths[full_path] = true
				out.push_back(full_path)
	return out


static func format_asset_display_name(asset_path: String, game_id: String = "") -> String:
	if asset_path.is_empty():
		return "(未設定)"
	var gid := game_id if not game_id.is_empty() else DatabaseStorage.get_active_game_id()
	var base := asset_path.get_file().get_basename()
	var user_cp := DatabaseStorage.get_user_charapic_dir(gid)
	var res_cp := DatabaseStorage.get_res_charapic_dir(gid)
	var user_en := DatabaseStorage.get_user_enemy_dir(gid)
	var res_en := DatabaseStorage.get_res_enemy_dir(gid)
	if asset_path.begins_with(user_cp):
		return "[%s/charapic] %s" % [gid, base]
	if asset_path.begins_with(res_cp):
		return "[%s (res)/charapic] %s" % [gid, base]
	if asset_path.begins_with(RTP_STANDARD_CHARAPIC_DIR):
		return "[rtp/standard/charapic] %s" % base
	if asset_path.begins_with(RTP_KEMOPLE_CHARAPIC_DIR):
		return "[rtp/kemople/charapic] %s" % base
	if asset_path.begins_with(RTP_NOTPRODACT_CHARAPIC_DIR):
		return "[rtp/charapic] %s" % base
	if asset_path.begins_with(RTP_SYSTEM_CHARAPIC_DIR):
		return "[system/charapic] %s" % base
	if asset_path.begins_with(user_en):
		return "[%s/敵] %s" % [gid, base]
	if asset_path.begins_with(res_en):
		return "[%s (res)/敵] %s" % [gid, base]
	if asset_path.begins_with(RTP_STANDARD_ENEMY_DIR):
		return "[rtp/standard/敵] %s" % base
	if asset_path.begins_with(RTP_NOTPRODACT_ENEMY_DIR):
		return "[rtp/敵] %s" % base
	if asset_path.begins_with(RTP_SYSTEM_ENEMY_DIR):
		return "[system/敵] %s" % base
	return MapViewNode.format_asset_display_name(asset_path, gid)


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
				var lower := clean.to_lower()
				for ext: String in IMAGE_EXTENSIONS:
					if lower.ends_with(ext):
						seen[normalized_dir + clean] = true
						break
			fname = dir.get_next()
		dir.list_dir_end()
	var out := PackedStringArray()
	for k in seen.keys():
		out.push_back(str(k))
	out.sort()
	return out


## 色相・彩度・明度・赤・緑・青の調整 UI ブロックを生成する（DBエディタ／選択ダイアログ共用）。
## 戻り値: { "container": VBoxContainer, "get_params": Callable, "set_params": Callable }
static func create_color_controls(
		initial_params: Dictionary,
		on_changed: Callable,
		slider_min_width: float = 110.0) -> Dictionary:
	var state_params := default_color_params()
	for k: String in state_params.keys():
		if initial_params.has(k):
			state_params[k] = float(initial_params[k])

	var root := VBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 4)

	var defs := [
		{ "key": "scale", "label": "拡大率", "min": 0.1, "max": 10.0, "step": 0.05, "color": Color(0.86, 0.94, 0.72) },
		{ "key": "hue", "label": "色相", "min": -180.0, "max": 180.0, "step": 1.0, "color": Color(0.88, 0.88, 0.96) },
		{ "key": "saturation", "label": "彩度", "min": -100.0, "max": 100.0, "step": 1.0, "color": Color(0.84, 0.92, 0.98) },
		{ "key": "brightness", "label": "明度", "min": -100.0, "max": 100.0, "step": 1.0, "color": Color(0.96, 0.94, 0.80) },
		{ "key": "red", "label": "赤度合い", "min": -100.0, "max": 100.0, "step": 1.0, "color": Color(1.0, 0.62, 0.62) },
		{ "key": "green", "label": "緑度合い", "min": -100.0, "max": 100.0, "step": 1.0, "color": Color(0.62, 1.0, 0.68) },
		{ "key": "blue", "label": "青度合い", "min": -100.0, "max": 100.0, "step": 1.0, "color": Color(0.62, 0.78, 1.0) },
	]

	var widgets := {}
	var syncing := [false]

	for d: Dictionary in defs:
		var key := str(d["key"])
		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 6)
		root.add_child(row)

		var lbl := Label.new()
		lbl.text = str(d["label"])
		lbl.custom_minimum_size = Vector2(68, 0)
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", d["color"] as Color)
		row.add_child(lbl)

		var slider := HSlider.new()
		slider.min_value = float(d["min"])
		slider.max_value = float(d["max"])
		slider.step = float(d["step"])
		slider.scrollable = false
		slider.set_value_no_signal(float(state_params[key]))
		slider.custom_minimum_size = Vector2(slider_min_width, 0)
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(slider)

		var spin := SpinBox.new()
		spin.min_value = float(d["min"])
		spin.max_value = float(d["max"])
		spin.step = float(d["step"])
		spin.set_value_no_signal(float(state_params[key]))
		spin.custom_minimum_size = Vector2(74, 0)
		row.add_child(spin)

		slider.value_changed.connect(func(v: float) -> void:
			if syncing[0]:
				return
			syncing[0] = true
			state_params[key] = v
			spin.set_value_no_signal(v)
			syncing[0] = false
			if on_changed.is_valid():
				on_changed.call(state_params.duplicate())
		)
		spin.value_changed.connect(func(v: float) -> void:
			if syncing[0]:
				return
			syncing[0] = true
			state_params[key] = v
			slider.set_value_no_signal(v)
			syncing[0] = false
			if on_changed.is_valid():
				on_changed.call(state_params.duplicate())
		)
		widgets[key] = { "slider": slider, "spin": spin }

	var set_params := func(new_params: Dictionary) -> void:
		var defaults := default_color_params()
		syncing[0] = true
		for k: String in state_params.keys():
			var val := float(new_params.get(k, defaults[k]))
			state_params[k] = val
			if widgets.has(k):
				var w: Dictionary = widgets[k]
				(w["slider"] as HSlider).set_value_no_signal(val)
				(w["spin"] as SpinBox).set_value_no_signal(val)
		syncing[0] = false

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_END
	root.add_child(btn_row)

	var reset_btn := Button.new()
	reset_btn.text = "色・拡大率をリセット"
	reset_btn.pressed.connect(func() -> void:
		var def_p := default_color_params()
		set_params.call(def_p)
		if on_changed.is_valid():
			on_changed.call(def_p)
	)
	btn_row.add_child(reset_btn)

	return {
		"container": root,
		"get_params": func() -> Dictionary: return state_params.duplicate(),
		"set_params": set_params,
	}
