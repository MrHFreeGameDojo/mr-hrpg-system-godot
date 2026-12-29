extends Control
class_name MapWeatherLayer

## 画面全体（フォグの上・UIの下）に雨・雪などの天候演出を描画するコントロール。
## フレーム補間（60FPS基準）による滑らかな遷移と完了通知シグナルに対応する。

signal weather_transition_finished()

const WEATHER_NONE := 0
const WEATHER_RAIN := 1
const WEATHER_SNOW := 2

const POWER_MIN := 0
const POWER_MAX := 9
const REFERENCE_FPS := 60.0
const MAX_PARTICLES := 180

const WEATHER_TYPE_OPTIONS: Array[Dictionary] = [
	{ "id": WEATHER_NONE, "label": "晴れ（なし）" },
	{ "id": WEATHER_RAIN, "label": "雨" },
	{ "id": WEATHER_SNOW, "label": "雪" },
]

var _active_type: int = WEATHER_NONE
var _target_type: int = WEATHER_NONE
var _target_power: int = 0
var _current_strength: float = 0.0
var _start_strength: float = 0.0
var _transition_duration_frames: float = 0.0
var _transition_elapsed_frames: float = 0.0
var _is_transitioning: bool = false

# パーティクル配列: { "pos": Vector2, "speed": float, "drift": float, "phase": float, "size": float }
var _particles: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
var _last_viewport_size: Vector2 = Vector2(1280.0, 720.0)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	clip_contents = true
	_rng.randomize()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_init_particles()


static func get_weather_label(weather_type: int) -> String:
	match weather_type:
		WEATHER_RAIN:
			return "雨"
		WEATHER_SNOW:
			return "雪"
		_:
			return "晴れ（なし）"


func is_transitioning() -> bool:
	return _is_transitioning


func get_weather_state() -> Dictionary:
	var rem_frames := 0.0
	if _is_transitioning:
		rem_frames = maxf(0.0, _transition_duration_frames - _transition_elapsed_frames)
	return {
		"weather_type": _active_type,
		"target_type": _target_type,
		"target_power": _target_power,
		"current_strength": _current_strength,
		"remaining_frames": int(ceil(rem_frames)),
	}


func apply_weather_state(state: Dictionary) -> void:
	var t_type := clampi(int(state.get("target_type", state.get("weather_type", WEATHER_NONE))), WEATHER_NONE, WEATHER_SNOW)
	var t_power := clampi(int(state.get("target_power", 0)), POWER_MIN, POWER_MAX)
	var rem := maxi(0, int(state.get("remaining_frames", 0)))
	if rem > 0:
		_target_type = t_type
		_target_power = 0 if t_type == WEATHER_NONE else t_power
		_current_strength = clampf(float(state.get("current_strength", 0.0)), 0.0, float(POWER_MAX))
		_start_strength = _current_strength
		if _target_type != WEATHER_NONE:
			_active_type = _target_type
		_transition_duration_frames = float(rem)
		_transition_elapsed_frames = 0.0
		_is_transitioning = true
	else:
		_active_type = t_type
		_target_type = t_type
		_target_power = 0 if t_type == WEATHER_NONE else t_power
		_current_strength = 0.0 if t_type == WEATHER_NONE else float(_target_power)
		_start_strength = _current_strength
		_transition_duration_frames = 0.0
		_transition_elapsed_frames = 0.0
		_is_transitioning = false
	queue_redraw()


func set_weather(weather_type: int, power: int, duration_frames: int) -> void:
	var clean_type := clampi(weather_type, WEATHER_NONE, WEATHER_SNOW)
	var clean_power := 0 if clean_type == WEATHER_NONE else clampi(power, POWER_MIN, POWER_MAX)
	var clean_frames := maxi(0, duration_frames)

	if clean_frames <= 0:
		_active_type = clean_type
		_target_type = clean_type
		_target_power = clean_power
		_current_strength = 0.0 if clean_type == WEATHER_NONE else float(clean_power)
		_start_strength = _current_strength
		_transition_duration_frames = 0.0
		_transition_elapsed_frames = 0.0
		_is_transitioning = false
		queue_redraw()
		return

	# 晴れ（なし）→別天候、または別天候への切替は目標天候を0から滑らかに補間する
	if clean_type != WEATHER_NONE:
		if _active_type == WEATHER_NONE or _active_type != clean_type:
			_active_type = clean_type
			_start_strength = 0.0
		else:
			_start_strength = _current_strength
	else:
		_start_strength = _current_strength

	_target_type = clean_type
	_target_power = clean_power
	_transition_duration_frames = float(clean_frames)
	_transition_elapsed_frames = 0.0
	_is_transitioning = true
	queue_redraw()


func _init_particles() -> void:
	_particles.clear()
	var sz := _get_draw_area_size()
	for _i in range(MAX_PARTICLES):
		_particles.append(_spawn_particle(sz, true))


func _get_draw_area_size() -> Vector2:
	var s := size
	if s.x <= 1.0 or s.y <= 1.0:
		if is_inside_tree() and get_viewport() != null:
			s = get_viewport_rect().size
		else:
			s = _last_viewport_size
	if s.x <= 1.0 or s.y <= 1.0:
		s = Vector2(1280.0, 720.0)
	_last_viewport_size = s
	return s


func _spawn_particle(area: Vector2, random_y: bool) -> Dictionary:
	return {
		"pos": Vector2(
			_rng.randf_range(-40.0, area.x + 40.0),
			_rng.randf_range(-40.0, area.y) if random_y else _rng.randf_range(-60.0, -8.0)
		),
		"speed": _rng.randf_range(0.8, 1.3),
		"drift": _rng.randf_range(-1.0, 1.0),
		"phase": _rng.randf_range(0.0, TAU),
		"size": _rng.randf_range(0.75, 1.35),
	}


func _process(delta: float) -> void:
	var needs_redraw := false

	if _is_transitioning:
		_transition_elapsed_frames += delta * REFERENCE_FPS
		var t := clampf(_transition_elapsed_frames / maxf(1.0, _transition_duration_frames), 0.0, 1.0)
		var target_val := 0.0 if _target_type == WEATHER_NONE else float(_target_power)
		_current_strength = lerpf(_start_strength, target_val, t)
		needs_redraw = true
		if t >= 1.0:
			_current_strength = target_val
			_active_type = _target_type
			_is_transitioning = false
			weather_transition_finished.emit()

	if _active_type != WEATHER_NONE and _current_strength > 0.01:
		_update_particles(delta)
		needs_redraw = true

	if needs_redraw:
		queue_redraw()


func _update_particles(delta: float) -> void:
	if _particles.size() < MAX_PARTICLES:
		_init_particles()
	var area := _get_draw_area_size()
	var active_count := clampi(int(round((_current_strength / float(POWER_MAX)) * float(MAX_PARTICLES))), 0, MAX_PARTICLES)
	var strength_ratio := clampf(_current_strength / float(POWER_MAX), 0.0, 1.0)

	for i in range(active_count):
		var p: Dictionary = _particles[i]
		var pos: Vector2 = p["pos"]
		var spd: float = float(p["speed"])
		var drift: float = float(p["drift"])
		var phase: float = float(p["phase"])

		if _active_type == WEATHER_RAIN:
			var vy := (620.0 + 360.0 * strength_ratio) * spd
			var vx := (-130.0 - 80.0 * strength_ratio) * spd
			pos += Vector2(vx, vy) * delta
		else:
			phase += delta * 2.2
			var vy := (75.0 + 85.0 * strength_ratio) * spd
			var vx := (sin(phase) * 32.0 + drift * 22.0) * spd
			pos += Vector2(vx, vy) * delta
			p["phase"] = phase

		if pos.y > area.y + 32.0 or pos.x < -64.0 or pos.x > area.x + 64.0:
			p = _spawn_particle(area, false)
			pos = p["pos"]

		p["pos"] = pos
		_particles[i] = p


func _draw() -> void:
	if _active_type == WEATHER_NONE or _current_strength <= 0.01:
		return
	var strength_ratio := clampf(_current_strength / float(POWER_MAX), 0.0, 1.0)
	var active_count := clampi(int(round(strength_ratio * float(MAX_PARTICLES))), 0, MAX_PARTICLES)

	if _active_type == WEATHER_RAIN:
		# 薄暗い曇天オーバーレイ
		draw_rect(Rect2(Vector2.ZERO, _get_draw_area_size()), Color(0.08, 0.12, 0.2, 0.14 * strength_ratio), true)
		var rain_col := Color(0.78, 0.88, 1.0, clampf(0.28 + 0.42 * strength_ratio, 0.0, 0.82))
		for i in range(mini(active_count, _particles.size())):
			var p: Dictionary = _particles[i]
			var pos: Vector2 = p["pos"]
			var sz: float = float(p["size"])
			var len_px := (16.0 + 18.0 * strength_ratio) * sz
			var end_pos := pos + Vector2(-len_px * 0.24, len_px)
			draw_line(pos, end_pos, rain_col, 1.2 * sz, true)
	elif _active_type == WEATHER_SNOW:
		draw_rect(Rect2(Vector2.ZERO, _get_draw_area_size()), Color(0.88, 0.94, 1.0, 0.08 * strength_ratio), true)
		var snow_col := Color(1.0, 1.0, 1.0, clampf(0.45 + 0.45 * strength_ratio, 0.0, 0.95))
		for i in range(mini(active_count, _particles.size())):
			var p: Dictionary = _particles[i]
			var pos: Vector2 = p["pos"]
			var radius := (1.8 + 2.2 * strength_ratio) * float(p["size"])
			draw_circle(pos, radius, snow_col)
