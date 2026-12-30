extends Control
class_name ScreenTransitionOverlay

const _ScreenTransitionHelper := preload("res://core/scripts/common/screen_transition_helper.gd")

## 全25種類の画面遷移演出（フェードアウト／フェードイン／場所移動／バトル開始）を
## 共通シェーダーで描画・再生するオーバーレイノード。

const TRANSITION_SHADER_CODE := """
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform sampler2D snapshot_tex : filter_linear;
uniform int use_snapshot = 0;
uniform int is_crossfade_overlay = 0;
uniform int transition_type = 0;
uniform float progress = 0.0;
uniform int is_fade_in = 0;
uniform vec3 fade_color = vec3(0.0, 0.0, 0.0);
uniform float aspect_ratio = 1.777778;
uniform float seed = 1.0;

float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

float hash21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

vec2 hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

bool is_inside_uv(vec2 uv) {
	return uv.x >= 0.0 && uv.x <= 1.0 && uv.y >= 0.0 && uv.y <= 1.0;
}

vec3 sample_source(vec2 uv) {
	vec2 clamped = clamp(uv, vec2(0.0005), vec2(0.9995));
	if (use_snapshot == 1) {
		return texture(snapshot_tex, clamped).rgb;
	}
	return texture(screen_tex, clamped).rgb;
}

vec2 rotate_uv(vec2 uv, float angle, float aspect) {
	vec2 d = uv - vec2(0.5);
	d.x *= aspect;
	float ca = cos(angle);
	float sa = sin(angle);
	vec2 r = vec2(d.x * ca - d.y * sa, d.x * sa + d.y * ca);
	r.x /= max(0.001, aspect);
	return r + vec2(0.5);
}

vec2 transform_shrink_uv(vec2 uv, float scale_val, float angle, float aspect) {
	vec2 ruv = (abs(angle) > 0.00001) ? rotate_uv(uv, -angle, aspect) : uv;
	return (ruv - vec2(0.5)) / max(0.0001, scale_val) + vec2(0.5);
}

vec3 eval_shrink_afterimage(vec2 uv, float t, bool do_rotate, float aspect) {
	if (t <= 0.0005) {
		return sample_source(uv);
	}
	if (t >= 0.9995) {
		return fade_color;
	}
	vec3 acc = fade_color;
	for (int i = 4; i >= 0; i--) {
		float fi = float(i);
		float ti = clamp(t - fi * 0.075, 0.0, 1.0);
		float sc = max(0.0001, 1.0 - ti);
		float ang = do_rotate ? (ti * 9.424778) : 0.0;
		vec2 suv = transform_shrink_uv(uv, sc, ang, aspect);
		if (ti < 0.998 && is_inside_uv(suv)) {
			vec3 s = sample_source(suv);
			float w = (i == 0) ? 1.0 : (pow(0.60, fi) * (1.0 - t * 0.85));
			acc = mix(acc, s, clamp(w, 0.0, 1.0));
		}
	}
	return mix(acc, fade_color, smoothstep(0.88, 1.0, t));
}

vec3 eval_rotate_zoom_afterimage(vec2 uv, float t, float aspect) {
	if (t <= 0.0005) {
		return sample_source(uv);
	}
	if (t >= 0.9995) {
		return fade_color;
	}
	vec3 acc = fade_color;
	for (int i = 4; i >= 0; i--) {
		float fi = float(i);
		float ti = clamp(t - fi * 0.06, 0.0, 1.0);
		float sc = 1.0 + ti * 2.5;
		float ang = ti * 3.14159265;
		vec2 suv = transform_shrink_uv(uv, sc, ang, aspect);
		if (is_inside_uv(suv)) {
			vec3 s = sample_source(suv);
			float base_alpha = (1.0 - ti) * ((i == 0) ? 1.0 : pow(0.58, fi));
			acc = mix(acc, s, clamp(base_alpha, 0.0, 1.0));
		}
	}
	return mix(acc, fade_color, smoothstep(0.80, 1.0, t));
}

vec3 eval_shatter(vec2 uv, float t, float aspect) {
	if (t <= 0.0005) {
		return sample_source(uv);
	}
	if (t >= 0.9995) {
		return fade_color;
	}
	// 画面全体が中心から外側へ放射状に吹き飛びつつ重力で落下する逆写像
	float radial_scale = 1.0 + t * 0.95;
	vec2 inv_uv = (uv - vec2(0.5)) / radial_scale + vec2(0.5);
	inv_uv.y -= t * t * 0.42;

	vec2 grid = vec2(12.0, 7.0);
	vec2 gpos = inv_uv * grid;
	vec2 cell = floor(gpos);
	vec2 f = fract(gpos);

	// 各マスを対角線で2つの三角形破片に分割して砕け感を強調
	float tri_side = (f.x + f.y >= 1.0) ? 1.0 : 0.0;
	vec2 shard_id = cell * 2.0 + vec2(tri_side, seed * 3.7);
	vec2 rnd = hash22(shard_id);
	float rnd_rot = (hash21(shard_id + vec2(19.1, 7.3)) - 0.5) * 2.0;

	vec2 tri_center = (tri_side < 0.5) ? vec2(0.3333, 0.3333) : vec2(0.6667, 0.6667);
	// 破片ごとの個別飛散オフセットとスピン・縮小
	vec2 shard_drift = (rnd - vec2(0.5)) * vec2(0.55, 0.55) * t;
	vec2 local = f - tri_center - shard_drift;
	float ang = rnd_rot * t * 5.2;
	float ca = cos(-ang);
	float sa = sin(-ang);
	vec2 rot_local = vec2(local.x * ca - local.y * sa, local.x * sa + local.y * ca);

	float shard_scale = max(0.001, 1.0 - t * (0.72 + rnd.x * 0.45));
	vec2 orig_f = rot_local / shard_scale + tri_center;

	bool in_cell = (orig_f.x >= 0.0 && orig_f.x <= 1.0 && orig_f.y >= 0.0 && orig_f.y <= 1.0);
	bool in_tri = (tri_side < 0.5) ? ((orig_f.x + orig_f.y) <= 1.0) : ((orig_f.x + orig_f.y) >= 1.0);
	vec2 src_uv = (cell + orig_f) / grid;

	if (in_cell && in_tri && is_inside_uv(src_uv)) {
		vec3 s = sample_source(src_uv);
		// 破片の縁にわずかなハイライトを入れつつ後半フェードアウト
		float fade_t = smoothstep(0.65, 1.0, t);
		return mix(s, fade_color, fade_t);
	}
	return fade_color;
}

void fragment() {
	vec2 uv = (use_snapshot == 1) ? UV : SCREEN_UV;
	float p = clamp(progress, 0.0, 1.0);

	// 場所移動／バトル開始時のクロスフェード専用（旧画面スクショを新画面上で透過）
	if (is_crossfade_overlay == 1) {
		vec3 old_rgb = texture(snapshot_tex, clamp(UV, vec2(0.0005), vec2(0.9995))).rgb;
		COLOR = vec4(old_rgb, clamp(1.0 - p, 0.0, 1.0));
	} else {
		// t = 0.0 が元画面100%、t = 1.0 が暗転色100%
		float t = (is_fade_in == 1) ? (1.0 - p) : p;

		if (transition_type == 0 || transition_type == 2) {
			// 0: 単純切り替え / 2: 単体フェード時のクロスフェード
			COLOR = vec4(fade_color, t);
		} else if (transition_type == 1) {
			// 1: 瞬間切り替え
			COLOR = vec4(fade_color, (t >= 0.5) ? 1.0 : 0.0);
		} else if (transition_type == 3) {
			// 3: 横ランダムストライプ
			float row_id = floor(uv.y * 36.0);
			float ord = hash11(row_id + seed * 17.3);
			float m = (t <= 0.0001) ? 0.0 : ((t >= 0.9999) ? 1.0 : step(ord, t));
			COLOR = vec4(fade_color, m);
		} else if (transition_type == 4) {
			// 4: 縦ランダムストライプ
			float col_id = floor(uv.x * 48.0);
			float ord = hash11(col_id + seed * 31.7);
			float m = (t <= 0.0001) ? 0.0 : ((t >= 0.9999) ? 1.0 : step(ord, t));
			COLOR = vec4(fade_color, m);
		} else if (transition_type == 5) {
			// 5: ランダムピクセルブロック
			vec2 cell = floor(uv * vec2(32.0, 18.0));
			float ord = hash21(cell + vec2(seed * 13.1, seed * 7.7));
			float m = (t <= 0.0001) ? 0.0 : ((t >= 0.9999) ? 1.0 : step(ord, t));
			COLOR = vec4(fade_color, m);
		} else if (transition_type == 6) {
			// 6: 砕け散る
			COLOR = vec4(eval_shatter(uv, t, aspect_ratio), 1.0);
		} else if (transition_type == 7) {
			// 7: 横2分割（左右へ分かれて移動）
			if (t <= 0.0001) {
				COLOR = vec4(sample_source(uv), 1.0);
			} else if (t >= 0.9999) {
				COLOR = vec4(fade_color, 1.0);
			} else if (uv.x < 0.5) {
				vec2 suv = vec2(uv.x + t * 0.5, uv.y);
				COLOR = vec4((suv.x <= 0.5 && is_inside_uv(suv)) ? sample_source(suv) : fade_color, 1.0);
			} else {
				vec2 suv = vec2(uv.x - t * 0.5, uv.y);
				COLOR = vec4((suv.x >= 0.5 && is_inside_uv(suv)) ? sample_source(suv) : fade_color, 1.0);
			}
		} else if (transition_type == 8) {
			// 8: 縦2分割（上下へ分かれて移動）
			if (t <= 0.0001) {
				COLOR = vec4(sample_source(uv), 1.0);
			} else if (t >= 0.9999) {
				COLOR = vec4(fade_color, 1.0);
			} else if (uv.y < 0.5) {
				vec2 suv = vec2(uv.x, uv.y + t * 0.5);
				COLOR = vec4((suv.y <= 0.5 && is_inside_uv(suv)) ? sample_source(suv) : fade_color, 1.0);
			} else {
				vec2 suv = vec2(uv.x, uv.y - t * 0.5);
				COLOR = vec4((suv.y >= 0.5 && is_inside_uv(suv)) ? sample_source(suv) : fade_color, 1.0);
			}
		} else if (transition_type == 9) {
			// 9: 横ワイプ（中心から左右へ広がる）
			float d = abs(uv.x - 0.5) * 2.0;
			float m = (t <= 0.0001) ? 0.0 : ((t >= 0.9999) ? 1.0 : step(d, t));
			COLOR = vec4(fade_color, m);
		} else if (transition_type == 10) {
			// 10: 縦ワイプ（中心から上下へ広がる）
			float d = abs(uv.y - 0.5) * 2.0;
			float m = (t <= 0.0001) ? 0.0 : ((t >= 0.9999) ? 1.0 : step(d, t));
			COLOR = vec4(fade_color, m);
		} else if (transition_type == 11) {
			// 11: 四角ワイプ（中心から四方へ広がる）
			float d = max(abs(uv.x - 0.5), abs(uv.y - 0.5)) * 2.0;
			float m = (t <= 0.0001) ? 0.0 : ((t >= 0.9999) ? 1.0 : step(d, t));
			COLOR = vec4(fade_color, m);
		} else if (transition_type == 12) {
			// 12: 四方ワイプ（外側から中心へ広がる）
			float d = max(abs(uv.x - 0.5), abs(uv.y - 0.5)) * 2.0;
			float m = (t <= 0.0001) ? 0.0 : ((t >= 0.9999) ? 1.0 : step(1.0 - t, d));
			COLOR = vec4(fade_color, m);
		} else if (transition_type == 13) {
			// 13: 縮小
			float sc = max(0.0001, 1.0 - t);
			vec2 suv = transform_shrink_uv(uv, sc, 0.0, aspect_ratio);
			vec3 col = (t < 0.999 && is_inside_uv(suv)) ? sample_source(suv) : fade_color;
			COLOR = vec4(col, 1.0);
		} else if (transition_type == 14) {
			// 14: 回転縮小
			float sc = max(0.0001, 1.0 - t);
			float ang = t * 9.424778;
			vec2 suv = transform_shrink_uv(uv, sc, ang, aspect_ratio);
			vec3 col = (t < 0.999 && is_inside_uv(suv)) ? sample_source(suv) : fade_color;
			COLOR = vec4(col, 1.0);
		} else if (transition_type == 15) {
			// 15: 縮小（残像付き）
			COLOR = vec4(eval_shrink_afterimage(uv, t, false, aspect_ratio), 1.0);
		} else if (transition_type == 16) {
			// 16: 回転縮小（残像付き）
			COLOR = vec4(eval_shrink_afterimage(uv, t, true, aspect_ratio), 1.0);
		} else if (transition_type == 17) {
			// 17: ズーム（拡大しつつフェード）
			float sc = 1.0 + t * 2.5;
			vec2 suv = transform_shrink_uv(uv, sc, 0.0, aspect_ratio);
			vec3 col = is_inside_uv(suv) ? mix(sample_source(suv), fade_color, t) : fade_color;
			COLOR = vec4(col, 1.0);
		} else if (transition_type == 18) {
			// 18: 回転ズーム（回転・拡大しつつフェード）
			float sc = 1.0 + t * 2.5;
			float ang = t * 3.14159265;
			vec2 suv = transform_shrink_uv(uv, sc, ang, aspect_ratio);
			vec3 col = is_inside_uv(suv) ? mix(sample_source(suv), fade_color, t) : fade_color;
			COLOR = vec4(col, 1.0);
		} else if (transition_type == 19) {
			// 19: 回転ズーム（残像付き）
			COLOR = vec4(eval_rotate_zoom_afterimage(uv, t, aspect_ratio), 1.0);
		} else if (transition_type == 20) {
			// 20: 上シフト
			vec2 suv = vec2(uv.x, uv.y + t);
			COLOR = vec4((t < 0.9999 && is_inside_uv(suv)) ? sample_source(suv) : fade_color, 1.0);
		} else if (transition_type == 21) {
			// 21: 左シフト
			vec2 suv = vec2(uv.x + t, uv.y);
			COLOR = vec4((t < 0.9999 && is_inside_uv(suv)) ? sample_source(suv) : fade_color, 1.0);
		} else if (transition_type == 22) {
			// 22: 右シフト
			vec2 suv = vec2(uv.x - t, uv.y);
			COLOR = vec4((t < 0.9999 && is_inside_uv(suv)) ? sample_source(suv) : fade_color, 1.0);
		} else if (transition_type == 23) {
			// 23: 下シフト
			vec2 suv = vec2(uv.x, uv.y - t);
			COLOR = vec4((t < 0.9999 && is_inside_uv(suv)) ? sample_source(suv) : fade_color, 1.0);
		} else {
			// 24: 波状（波状に歪みながら消える）
			if (t <= 0.0001) {
				COLOR = vec4(sample_source(uv), 1.0);
			} else if (t >= 0.9999) {
				COLOR = vec4(fade_color, 1.0);
			} else {
				float wave_x = sin(uv.y * 28.0 + t * 14.0) * (t * 0.14);
				float wave_y = cos(uv.x * 20.0 + t * 10.0) * (t * 0.05);
				vec2 wuv = uv + vec2(wave_x, wave_y);
				vec3 s = is_inside_uv(wuv) ? sample_source(wuv) : fade_color;
				COLOR = vec4(mix(s, fade_color, smoothstep(0.15, 1.0, t)), 1.0);
			}
		}
	}
}
"""

var _back_buffer_copy: BackBufferCopy = null
var _effect_rect: ColorRect = null
var _effect_mat: ShaderMaterial = null
var _current_color: Color = Color.BLACK
var _current_transition_type: int = _ScreenTransitionHelper.TransitionType.SIMPLE_SWITCH
var _current_seed: float = 1.0
var _active_tween: Tween = null
var _block_input: bool = false


func _init(block_input: bool = false) -> void:
	_block_input = block_input
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP if _block_input else Control.MOUSE_FILTER_IGNORE
	visible = false

	_back_buffer_copy = BackBufferCopy.new()
	_back_buffer_copy.name = "TransitionBackBufferCopy"
	_back_buffer_copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	_back_buffer_copy.visible = false
	add_child(_back_buffer_copy)

	var shader := Shader.new()
	shader.code = TRANSITION_SHADER_CODE
	_effect_mat = ShaderMaterial.new()
	_effect_mat.shader = shader

	_effect_rect = ColorRect.new()
	_effect_rect.name = "TransitionEffectRect"
	_effect_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_effect_rect.color = Color.WHITE
	_effect_rect.material = _effect_mat
	_effect_rect.mouse_filter = Control.MOUSE_FILTER_STOP if _block_input else Control.MOUSE_FILTER_IGNORE
	add_child(_effect_rect)


func get_current_color() -> Color:
	return _current_color


func capture_viewport_texture() -> ImageTexture:
	var vp := get_viewport()
	if vp == null or vp.get_texture() == null:
		return null
	var img := vp.get_texture().get_image()
	if img == null or img.is_empty():
		return null
	return ImageTexture.create_from_image(img)


func _update_aspect_ratio() -> void:
	if _effect_mat == null:
		return
	var sz := size
	if sz.x <= 0.0 or sz.y <= 0.0:
		var vp := get_viewport()
		if vp != null:
			sz = vp.get_visible_rect().size
	var aspect := (sz.x / sz.y) if (sz.y > 0.0) else (16.0 / 9.0)
	_effect_mat.set_shader_parameter("aspect_ratio", aspect)


## 単色暗転状態を即時設定（ロード時の復元・即時フェードアウト／解除用）
func set_solid_color(color: Color, is_visible_flag: bool) -> void:
	_stop_active_tween()
	_current_color = Color(color.r, color.g, color.b, 1.0)
	_current_transition_type = _ScreenTransitionHelper.TransitionType.SIMPLE_SWITCH
	if _back_buffer_copy != null:
		_back_buffer_copy.visible = false
	if _effect_mat != null:
		_effect_mat.set_shader_parameter("use_snapshot", 0)
		_effect_mat.set_shader_parameter("is_crossfade_overlay", 0)
		_effect_mat.set_shader_parameter("transition_type", _ScreenTransitionHelper.TransitionType.SIMPLE_SWITCH)
		_effect_mat.set_shader_parameter("is_fade_in", 0)
		_effect_mat.set_shader_parameter("fade_color", Vector3(_current_color.r, _current_color.g, _current_color.b))
		_effect_mat.set_shader_parameter("progress", 1.0 if is_visible_flag else 0.0)
		_effect_mat.set_shader_parameter("snapshot_tex", null)
	visible = is_visible_flag


## 外部フレームループ（イベントのフレーム単位フェードアウト／イン等）向けに演出を開始する
func begin_effect(
		transition_type: int,
		color: Color,
		is_fade_in: bool,
		snapshot_tex: Texture2D = null,
		is_crossfade_overlay: bool = false,
		seed_override: float = -1.0) -> void:
	_stop_active_tween()
	_current_transition_type = _ScreenTransitionHelper.clamp_transition_type(transition_type)
	_current_color = Color(color.r, color.g, color.b, 1.0)
	_current_seed = seed_override if seed_override >= 0.0 else randf_range(1.0, 999.0)
	_update_aspect_ratio()

	var use_snap := (snapshot_tex != null)
	var needs_live_screen := (not is_crossfade_overlay) and (not use_snap) and _ScreenTransitionHelper.uses_screen_image(_current_transition_type)
	if _back_buffer_copy != null:
		_back_buffer_copy.visible = needs_live_screen

	if _effect_mat != null:
		_effect_mat.set_shader_parameter("use_snapshot", 1 if use_snap else 0)
		_effect_mat.set_shader_parameter("snapshot_tex", snapshot_tex)
		_effect_mat.set_shader_parameter("is_crossfade_overlay", 1 if is_crossfade_overlay else 0)
		_effect_mat.set_shader_parameter("transition_type", _current_transition_type)
		_effect_mat.set_shader_parameter("is_fade_in", 1 if is_fade_in else 0)
		_effect_mat.set_shader_parameter("fade_color", Vector3(_current_color.r, _current_color.g, _current_color.b))
		_effect_mat.set_shader_parameter("seed", _current_seed)
		_effect_mat.set_shader_parameter("progress", 0.0)
	visible = true


func set_effect_progress(progress_val: float) -> void:
	if _effect_mat != null:
		_effect_mat.set_shader_parameter("progress", clampf(progress_val, 0.0, 1.0))


func finish_effect(keep_solid_fade_color: bool) -> void:
	_stop_active_tween()
	if keep_solid_fade_color:
		set_solid_color(_current_color, true)
	else:
		if _back_buffer_copy != null:
			_back_buffer_copy.visible = false
		if _effect_mat != null:
			_effect_mat.set_shader_parameter("snapshot_tex", null)
			_effect_mat.set_shader_parameter("use_snapshot", 0)
			_effect_mat.set_shader_parameter("is_crossfade_overlay", 0)
			_effect_mat.set_shader_parameter("progress", 0.0)
		visible = false


## 場所移動・バトル開始用の共通遷移処理（暗転→切替処理→明転、またはクロスフェード／瞬間切替）
func play_transition(
		transition_type: int,
		color: Color,
		midpoint_callback: Callable,
		out_duration_sec: float = 0.38,
		in_duration_sec: float = 0.32) -> void:
	var t := _ScreenTransitionHelper.clamp_transition_type(transition_type)
	var col := Color(color.r, color.g, color.b, 1.0)
	_current_color = col

	# 瞬間切り替え（演出なし）
	if t == _ScreenTransitionHelper.TransitionType.INSTANT_SWITCH:
		if midpoint_callback.is_valid():
			midpoint_callback.call()
		finish_effect(false)
		return

	# クロスフェード（旧画面スクショを新画面上で徐々に透過）
	if t == _ScreenTransitionHelper.TransitionType.CROSSFADE:
		var snap := capture_viewport_texture()
		if midpoint_callback.is_valid():
			midpoint_callback.call()
		if snap != null:
			begin_effect(t, col, false, snap, true)
			await _tween_progress(maxf(0.05, out_duration_sec))
		finish_effect(false)
		return

	# スクショが必要な演出は暗転開始前に現在画面をキャプチャ
	var out_snap: Texture2D = null
	if _ScreenTransitionHelper.uses_screen_image(t):
		out_snap = capture_viewport_texture()
	var shared_seed := randf_range(1.0, 999.0)

	# 1. 暗転（フェードアウト）
	begin_effect(t, col, false, out_snap, false, shared_seed)
	await _tween_progress(maxf(0.05, out_duration_sec))
	set_solid_color(col, true)

	# 2. 中間処理（マップ移動 / バトル画面表示など）
	if midpoint_callback.is_valid():
		midpoint_callback.call()

	# 新画面の描画が整うのを1フレーム待つ（暗転色維持のためチラつきなし）
	var tree := get_tree()
	if tree != null:
		await tree.process_frame

	# 3. 明転（逆演出フェードイン：BackBufferCopy により新画面を生サンプリング）
	begin_effect(t, col, true, null, false, shared_seed)
	await _tween_progress(maxf(0.05, in_duration_sec))
	finish_effect(false)


func _tween_progress(duration_sec: float) -> void:
	_stop_active_tween()
	if duration_sec <= 0.001 or not is_inside_tree():
		set_effect_progress(1.0)
		return
	_active_tween = create_tween()
	_active_tween.tween_method(set_effect_progress, 0.0, 1.0, duration_sec)
	await _active_tween.finished
	_active_tween = null


func _stop_active_tween() -> void:
	if _active_tween != null and is_instance_valid(_active_tween):
		_active_tween.kill()
	_active_tween = null
