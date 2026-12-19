extends RefCounted
class_name GameOptionsManager

## ゲーム側オプション（BGM/BGS/ME/SE音量・キーボード操作割り当て・ゲームパッド操作割り当て）の
## 保持・バリデーション・永続化・AudioManager/InputMap への統合を一元管理するクラス。

const OPTIONS_FILE_NAME := "options.json"
const JOY_AXIS_DEADZONE := 0.5
const SYNTHETIC_REPEAT_META := &"_hrpg_repeat_synthetic"
const _RepeatController := preload("res://core/scripts/common/game_input_repeat_controller.gd")

const DEFAULT_CURSOR_REPEAT_SPEED := 2

const CURSOR_REPEAT_PRESETS: Array[Dictionary] = [
	{ "id": 0, "label": "とても遅い", "short_label": "とても遅い (0.28秒)", "initial_delay": 0.42, "interval": 0.28 },
	{ "id": 1, "label": "遅い", "short_label": "遅い (0.20秒)", "initial_delay": 0.36, "interval": 0.20 },
	{ "id": 2, "label": "普通", "short_label": "普通 (0.14秒)", "initial_delay": 0.30, "interval": 0.14 },
	{ "id": 3, "label": "速い", "short_label": "速い (0.09秒)", "initial_delay": 0.24, "interval": 0.09 },
	{ "id": 4, "label": "とても速い", "short_label": "とても速い (0.05秒)", "initial_delay": 0.18, "interval": 0.05 },
]

const KEYBOARD_ACTIONS: Array[String] = [
	"accept",
	"cancel",
	"up",
	"left",
	"right",
	"down",
]

const GAMEPAD_ACTIONS: Array[String] = [
	"accept",
	"cancel",
]

const ACTION_LABELS: Dictionary = {
	"accept": "決定キー",
	"cancel": "キャンセルキー",
	"up": "上キー",
	"left": "左キー",
	"right": "右キー",
	"down": "下キー",
}

const DEFAULT_KEYBOARD_BINDINGS: Dictionary = {
	"accept": KEY_Z,
	"cancel": KEY_X,
	"up": KEY_W,
	"left": KEY_A,
	"right": KEY_D,
	"down": KEY_S,
}

const DEFAULT_GAMEPAD_BINDINGS: Dictionary = {
	"accept": JOY_BUTTON_A,
	"cancel": JOY_BUTTON_B,
}

## オプションから変更不可の固定キーボードキー
const FIXED_KEYS: Array[int] = [
	KEY_ENTER,
	KEY_KP_ENTER,
	KEY_ESCAPE,
	KEY_UP,
	KEY_LEFT,
	KEY_RIGHT,
	KEY_DOWN,
]

## キーボード割り当てに使用可能なキー一覧（JIS配列仕様準拠）
const ALLOWED_KEYBOARD_KEYS: Array[Dictionary] = [
	# 数字・記号（上段）
	{ "keycode": KEY_1, "label": "1" },
	{ "keycode": KEY_2, "label": "2" },
	{ "keycode": KEY_3, "label": "3" },
	{ "keycode": KEY_4, "label": "4" },
	{ "keycode": KEY_5, "label": "5" },
	{ "keycode": KEY_6, "label": "6" },
	{ "keycode": KEY_7, "label": "7" },
	{ "keycode": KEY_8, "label": "8" },
	{ "keycode": KEY_9, "label": "9" },
	{ "keycode": KEY_0, "label": "0" },
	{ "keycode": KEY_MINUS, "label": "-" },
	{ "keycode": KEY_ASCIICIRCUM, "label": "^" },
	{ "keycode": KEY_YEN, "label": "\\" },
	# アルファベット・記号（1段目）
	{ "keycode": KEY_Q, "label": "Q" },
	{ "keycode": KEY_W, "label": "W" },
	{ "keycode": KEY_E, "label": "E" },
	{ "keycode": KEY_R, "label": "R" },
	{ "keycode": KEY_T, "label": "T" },
	{ "keycode": KEY_Y, "label": "Y" },
	{ "keycode": KEY_U, "label": "U" },
	{ "keycode": KEY_I, "label": "I" },
	{ "keycode": KEY_O, "label": "O" },
	{ "keycode": KEY_P, "label": "P" },
	{ "keycode": KEY_AT, "label": "@" },
	{ "keycode": KEY_BRACKETLEFT, "label": "[" },
	# アルファベット・記号（2段目）
	{ "keycode": KEY_A, "label": "A" },
	{ "keycode": KEY_S, "label": "S" },
	{ "keycode": KEY_D, "label": "D" },
	{ "keycode": KEY_F, "label": "F" },
	{ "keycode": KEY_G, "label": "G" },
	{ "keycode": KEY_H, "label": "H" },
	{ "keycode": KEY_J, "label": "J" },
	{ "keycode": KEY_K, "label": "K" },
	{ "keycode": KEY_L, "label": "L" },
	{ "keycode": KEY_SEMICOLON, "label": ";" },
	{ "keycode": KEY_COLON, "label": ":" },
	{ "keycode": KEY_BRACKETRIGHT, "label": "]" },
	# アルファベット・記号（3段目）
	{ "keycode": KEY_Z, "label": "Z" },
	{ "keycode": KEY_X, "label": "X" },
	{ "keycode": KEY_C, "label": "C" },
	{ "keycode": KEY_V, "label": "V" },
	{ "keycode": KEY_B, "label": "B" },
	{ "keycode": KEY_N, "label": "N" },
	{ "keycode": KEY_M, "label": "M" },
	{ "keycode": KEY_COMMA, "label": "," },
	{ "keycode": KEY_PERIOD, "label": "." },
	{ "keycode": KEY_SLASH, "label": "/" },
	{ "keycode": KEY_BACKSLASH, "label": "\\(ろ)" },
]

## ゲームパッド割り当てに使用可能なボタン一覧（十字キーは方向操作固定のため除外）
const ALLOWED_GAMEPAD_BUTTONS: Array[Dictionary] = [
	{ "button_index": JOY_BUTTON_A, "label": "ボタン1" },
	{ "button_index": JOY_BUTTON_B, "label": "ボタン2" },
	{ "button_index": JOY_BUTTON_X, "label": "ボタン3" },
	{ "button_index": JOY_BUTTON_Y, "label": "ボタン4" },
	{ "button_index": JOY_BUTTON_BACK, "label": "ボタン5" },
	{ "button_index": JOY_BUTTON_GUIDE, "label": "ボタン6" },
	{ "button_index": JOY_BUTTON_START, "label": "ボタン7" },
	{ "button_index": JOY_BUTTON_LEFT_STICK, "label": "ボタン8" },
	{ "button_index": JOY_BUTTON_RIGHT_STICK, "label": "ボタン9" },
	{ "button_index": JOY_BUTTON_LEFT_SHOULDER, "label": "ボタン10" },
	{ "button_index": JOY_BUTTON_RIGHT_SHOULDER, "label": "ボタン11" },
	{ "button_index": JOY_BUTTON_MISC1, "label": "ボタン12" },
	{ "button_index": JOY_BUTTON_PADDLE1, "label": "ボタン13" },
	{ "button_index": JOY_BUTTON_PADDLE2, "label": "ボタン14" },
	{ "button_index": JOY_BUTTON_PADDLE3, "label": "ボタン15" },
	{ "button_index": JOY_BUTTON_PADDLE4, "label": "ボタン16" },
]

static var _initialized: bool = false
static var _runtime_input_enabled: bool = true

static var _bgm_volume: int = 100
static var _bgs_volume: int = 100
static var _me_volume: int = 100
static var _se_volume: int = 100
static var _cursor_repeat_speed: int = DEFAULT_CURSOR_REPEAT_SPEED

static var _keyboard_bindings: Dictionary = DEFAULT_KEYBOARD_BINDINGS.duplicate(true)
static var _gamepad_bindings: Dictionary = DEFAULT_GAMEPAD_BINDINGS.duplicate(true)


static func get_options_file_path() -> String:
	return DatabaseStorage.get_user_game_dir(DatabaseStorage.get_active_game_id()) + OPTIONS_FILE_NAME


static func ensure_initialized(enable_runtime_input: bool = true) -> void:
	_runtime_input_enabled = enable_runtime_input
	if not _initialized:
		_initialized = true
		load_options()
	apply_audio_volumes()
	apply_input_map()
	_sync_repeat_controller()


static func set_runtime_input_enabled(enabled: bool) -> void:
	_runtime_input_enabled = enabled
	if not _initialized:
		_initialized = true
		load_options()
	apply_audio_volumes()
	apply_input_map()
	_sync_repeat_controller()
	if not _runtime_input_enabled:
		_RepeatController.clear_all_held_states()


static func _sync_repeat_controller() -> void:
	_RepeatController.sync_settings(
		_runtime_input_enabled,
		get_cursor_repeat_initial_delay(),
		get_cursor_repeat_interval()
	)


static func is_runtime_input_enabled() -> bool:
	return _runtime_input_enabled


static func is_fixed_key(keycode: int) -> bool:
	return FIXED_KEYS.has(keycode)


static func is_allowed_keyboard_key(keycode: int) -> bool:
	if is_fixed_key(keycode):
		return false
	for entry: Dictionary in ALLOWED_KEYBOARD_KEYS:
		if int(entry["keycode"]) == keycode:
			return true
	return false


static func is_allowed_gamepad_button(button_index: int) -> bool:
	for entry: Dictionary in ALLOWED_GAMEPAD_BUTTONS:
		if int(entry["button_index"]) == button_index:
			return true
	return false


static func get_keyboard_key_label(keycode: int) -> String:
	for entry: Dictionary in ALLOWED_KEYBOARD_KEYS:
		if int(entry["keycode"]) == keycode:
			return str(entry["label"])
	return OS.get_keycode_string(keycode)


static func get_gamepad_button_label(button_index: int) -> String:
	for entry: Dictionary in ALLOWED_GAMEPAD_BUTTONS:
		if int(entry["button_index"]) == button_index:
			return str(entry["label"])
	return "ボタン%d" % (button_index + 1)


static func resolve_keyboard_keycode_from_event(ev: InputEventKey) -> int:
	if ev == null:
		return KEY_NONE
	var kc := int(ev.keycode)
	if is_fixed_key(kc):
		return kc
	if is_allowed_keyboard_key(kc):
		return kc
	# JISキーボードの記号キー（unicode 経由の補完）
	var ch := char(ev.unicode) if ev.unicode > 0 else ""
	match ch:
		"-":
			return KEY_MINUS
		"^":
			return KEY_ASCIICIRCUM
		"¥":
			return KEY_YEN
		"\\":
			return KEY_YEN if int(ev.physical_keycode) == KEY_YEN else KEY_BACKSLASH
		"@":
			return KEY_AT
		"[":
			return KEY_BRACKETLEFT
		";":
			return KEY_SEMICOLON
		":":
			return KEY_COLON
		"]":
			return KEY_BRACKETRIGHT
		",":
			return KEY_COMMA
		".":
			return KEY_PERIOD
		"/":
			return KEY_SLASH
	var pkc := int(ev.physical_keycode)
	if is_fixed_key(pkc):
		return pkc
	if is_allowed_keyboard_key(pkc):
		return pkc
	return kc


# ============================================================================
# 音量設定 API
# ============================================================================

static func get_bgm_volume() -> int:
	return _bgm_volume


static func get_bgs_volume() -> int:
	return _bgs_volume


static func get_me_volume() -> int:
	return _me_volume


static func get_se_volume() -> int:
	return _se_volume


static func set_bgm_volume(percent: int, save_now: bool = true) -> void:
	_bgm_volume = clampi(percent, 0, 100)
	AudioManager.set_bgm_volume(_bgm_volume)
	if save_now:
		save_options()


static func set_bgs_volume(percent: int, save_now: bool = true) -> void:
	_bgs_volume = clampi(percent, 0, 100)
	AudioManager.set_bgs_volume(_bgs_volume)
	if save_now:
		save_options()


static func set_me_volume(percent: int, save_now: bool = true) -> void:
	_me_volume = clampi(percent, 0, 100)
	AudioManager.set_me_volume(_me_volume)
	if save_now:
		save_options()


static func set_se_volume(percent: int, save_now: bool = true) -> void:
	_se_volume = clampi(percent, 0, 100)
	AudioManager.set_se_volume(_se_volume)
	if save_now:
		save_options()


static func apply_audio_volumes() -> void:
	AudioManager.set_bgm_volume(_bgm_volume)
	AudioManager.set_bgs_volume(_bgs_volume)
	AudioManager.set_me_volume(_me_volume)
	AudioManager.set_se_volume(_se_volume)


# ============================================================================
# 長押しカーソル移動速度（キーリピート間隔）設定 API
# ============================================================================

static func get_cursor_repeat_speed() -> int:
	return clampi(_cursor_repeat_speed, 0, CURSOR_REPEAT_PRESETS.size() - 1)


static func set_cursor_repeat_speed(level: int, save_now: bool = true) -> void:
	_cursor_repeat_speed = clampi(level, 0, CURSOR_REPEAT_PRESETS.size() - 1)
	_sync_repeat_controller()
	if save_now:
		save_options()


static func get_cursor_repeat_preset(level: int = -1) -> Dictionary:
	var idx := get_cursor_repeat_speed() if level < 0 else clampi(level, 0, CURSOR_REPEAT_PRESETS.size() - 1)
	return CURSOR_REPEAT_PRESETS[idx]


static func get_cursor_repeat_label(level: int = -1) -> String:
	return str(get_cursor_repeat_preset(level).get("short_label", "普通 (0.14秒)"))


static func get_cursor_repeat_initial_delay() -> float:
	return float(get_cursor_repeat_preset().get("initial_delay", 0.30))


static func get_cursor_repeat_interval() -> float:
	return float(get_cursor_repeat_preset().get("interval", 0.14))


static func is_echo_like_event(event: InputEvent) -> bool:
	if event == null:
		return false
	return event.is_echo() or event.has_meta(SYNTHETIC_REPEAT_META)


# ============================================================================
# キー・ゲームパッド割り当て API
# ============================================================================

static func get_keyboard_binding(action_key: String) -> int:
	return int(_keyboard_bindings.get(action_key, DEFAULT_KEYBOARD_BINDINGS.get(action_key, KEY_NONE)))


static func get_gamepad_binding(action_key: String) -> int:
	return int(_gamepad_bindings.get(action_key, DEFAULT_GAMEPAD_BINDINGS.get(action_key, JOY_BUTTON_A)))


static func set_keyboard_binding(action_key: String, keycode: int, save_now: bool = true) -> Dictionary:
	if not KEYBOARD_ACTIONS.has(action_key):
		return { "ok": false, "message": "不正なキーボード操作項目です。" }
	if is_fixed_key(keycode):
		return { "ok": false, "message": "Enter / Esc / 方向キーは固定のため変更・割り当てできません。" }
	if not is_allowed_keyboard_key(keycode):
		return { "ok": false, "message": "このキーは割り当てに使用できません。" }
	for other_action: String in KEYBOARD_ACTIONS:
		if other_action == action_key:
			continue
		if get_keyboard_binding(other_action) == keycode:
			var other_label := str(ACTION_LABELS.get(other_action, other_action))
			return {
				"ok": false,
				"message": "キー「%s」はすでに「%s」に割り当てられているため重複登録できません。" % [get_keyboard_key_label(keycode), other_label],
			}
	_keyboard_bindings[action_key] = keycode
	apply_input_map()
	if save_now:
		save_options()
	return {
		"ok": true,
		"message": "%s（キーボード）を「%s」に設定しました。" % [str(ACTION_LABELS.get(action_key, action_key)), get_keyboard_key_label(keycode)],
	}


static func set_gamepad_binding(action_key: String, button_index: int, save_now: bool = true) -> Dictionary:
	if not GAMEPAD_ACTIONS.has(action_key):
		return { "ok": false, "message": "不正なゲームパッド操作項目です。" }
	if not is_allowed_gamepad_button(button_index):
		return { "ok": false, "message": "このゲームパッドボタンは割り当てに使用できません。" }
	for other_action: String in GAMEPAD_ACTIONS:
		if other_action == action_key:
			continue
		if get_gamepad_binding(other_action) == button_index:
			var other_label := str(ACTION_LABELS.get(other_action, other_action))
			return {
				"ok": false,
				"message": "「%s」はすでに「%s」に割り当てられているため重複登録できません。" % [get_gamepad_button_label(button_index), other_label],
			}
	_gamepad_bindings[action_key] = button_index
	apply_input_map()
	if save_now:
		save_options()
	return {
		"ok": true,
		"message": "%s（ゲームパッド）を「%s」に設定しました。" % [str(ACTION_LABELS.get(action_key, action_key)), get_gamepad_button_label(button_index)],
	}


static func reset_to_defaults(save_now: bool = true) -> void:
	_bgm_volume = 100
	_bgs_volume = 100
	_me_volume = 100
	_se_volume = 100
	_cursor_repeat_speed = DEFAULT_CURSOR_REPEAT_SPEED
	_keyboard_bindings = DEFAULT_KEYBOARD_BINDINGS.duplicate(true)
	_gamepad_bindings = DEFAULT_GAMEPAD_BINDINGS.duplicate(true)
	apply_audio_volumes()
	apply_input_map()
	_sync_repeat_controller()
	if save_now:
		save_options()


# ============================================================================
# InputMap 同期・ゲーム内統一入力ヘルパー
# ============================================================================

static func _make_key_event(keycode: int) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = keycode as Key
	return ev


static func _make_joy_btn_event(button_index: int) -> InputEventJoypadButton:
	var ev := InputEventJoypadButton.new()
	ev.button_index = button_index as JoyButton
	ev.device = -1
	return ev


static func _make_joy_motion_event(axis: JoyAxis, axis_value: float) -> InputEventJoypadMotion:
	var ev := InputEventJoypadMotion.new()
	ev.axis = axis
	ev.axis_value = axis_value
	ev.device = -1
	return ev


static func _set_action_events(action_name: StringName, events: Array[InputEvent], deadzone: float = 0.5) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name, deadzone)
	else:
		InputMap.action_set_deadzone(action_name, deadzone)
		InputMap.action_erase_events(action_name)
	for ev: InputEvent in events:
		if ev != null:
			InputMap.action_add_event(action_name, ev)


static func apply_input_map() -> void:
	# 決定 (Enter 固定 + ランタイム時はカスタム決定キー & ゲームパッド決定ボタン)
	var accept_events: Array[InputEvent] = [
		_make_key_event(KEY_ENTER),
		_make_key_event(KEY_KP_ENTER),
	]
	if _runtime_input_enabled:
		var accept_kc := get_keyboard_binding("accept")
		if is_allowed_keyboard_key(accept_kc):
			accept_events.append(_make_key_event(accept_kc))
		accept_events.append(_make_joy_btn_event(get_gamepad_binding("accept")))
	else:
		accept_events.append(_make_key_event(KEY_SPACE))
		accept_events.append(_make_joy_btn_event(JOY_BUTTON_A))
	_set_action_events(&"ui_accept", accept_events, 0.5)

	# キャンセル (Esc 固定 + ランタイム時はカスタムキャンセルキー & ゲームパッドキャンセルボタン)
	var cancel_events: Array[InputEvent] = [
		_make_key_event(KEY_ESCAPE),
	]
	if _runtime_input_enabled:
		var cancel_kc := get_keyboard_binding("cancel")
		if is_allowed_keyboard_key(cancel_kc):
			cancel_events.append(_make_key_event(cancel_kc))
		cancel_events.append(_make_joy_btn_event(get_gamepad_binding("cancel")))
	else:
		cancel_events.append(_make_joy_btn_event(JOY_BUTTON_B))
	_set_action_events(&"ui_cancel", cancel_events, 0.5)

	# 上下左右（各方向キー固定 + ランタイム時はカスタム方向キー + ゲームパッド十字キー & 左スティック）
	var dir_defs := [
		{ "action": &"ui_up", "opt": "up", "fixed": KEY_UP, "dpad": JOY_BUTTON_DPAD_UP, "axis": JOY_AXIS_LEFT_Y, "val": -1.0 },
		{ "action": &"ui_down", "opt": "down", "fixed": KEY_DOWN, "dpad": JOY_BUTTON_DPAD_DOWN, "axis": JOY_AXIS_LEFT_Y, "val": 1.0 },
		{ "action": &"ui_left", "opt": "left", "fixed": KEY_LEFT, "dpad": JOY_BUTTON_DPAD_LEFT, "axis": JOY_AXIS_LEFT_X, "val": -1.0 },
		{ "action": &"ui_right", "opt": "right", "fixed": KEY_RIGHT, "dpad": JOY_BUTTON_DPAD_RIGHT, "axis": JOY_AXIS_LEFT_X, "val": 1.0 },
	]
	for d: Dictionary in dir_defs:
		var evs: Array[InputEvent] = [
			_make_key_event(int(d["fixed"])),
			_make_joy_btn_event(int(d["dpad"])),
			_make_joy_motion_event(d["axis"] as JoyAxis, float(d["val"])),
		]
		if _runtime_input_enabled:
			var custom_kc := get_keyboard_binding(str(d["opt"]))
			if is_allowed_keyboard_key(custom_kc):
				evs.append(_make_key_event(custom_kc))
		_set_action_events(d["action"] as StringName, evs, JOY_AXIS_DEADZONE)
	_RepeatController.clear_all_held_states()


static func is_accept_pressed_event(event: InputEvent, allow_echo: bool = false) -> bool:
	if event == null:
		return false
	return event.is_action_pressed(&"ui_accept", allow_echo)


static func is_cancel_pressed_event(event: InputEvent, allow_echo: bool = false) -> bool:
	if event == null:
		return false
	return event.is_action_pressed(&"ui_cancel", allow_echo)


# ============================================================================
# 永続化 (JSON 読み書き)
# ============================================================================

static func save_options() -> bool:
	var path := get_options_file_path()
	var dir_path := path.get_base_dir()
	var mk_err := DirAccess.make_dir_recursive_absolute(dir_path)
	if mk_err != OK and mk_err != ERR_ALREADY_EXISTS:
		return false
	var payload := {
		"version": 1,
		"volumes": {
			"bgm": _bgm_volume,
			"bgs": _bgs_volume,
			"me": _me_volume,
			"se": _se_volume,
		},
		"cursor_repeat_speed": _cursor_repeat_speed,
		"keyboard": _keyboard_bindings.duplicate(true),
		"gamepad": _gamepad_bindings.duplicate(true),
	}
	var wf := FileAccess.open(path, FileAccess.WRITE)
	if wf == null:
		return false
	wf.store_string(JSON.stringify(payload, "\t"))
	wf.close()
	return true


static func load_options() -> void:
	_bgm_volume = 100
	_bgs_volume = 100
	_me_volume = 100
	_se_volume = 100
	_cursor_repeat_speed = DEFAULT_CURSOR_REPEAT_SPEED
	_keyboard_bindings = DEFAULT_KEYBOARD_BINDINGS.duplicate(true)
	_gamepad_bindings = DEFAULT_GAMEPAD_BINDINGS.duplicate(true)

	var path := get_options_file_path()
	if not FileAccess.file_exists(path):
		return
	var rf := FileAccess.open(path, FileAccess.READ)
	if rf == null:
		return
	var parsed = JSON.parse_string(rf.get_as_text())
	rf.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var dict := parsed as Dictionary

	var vols = dict.get("volumes", {})
	if typeof(vols) == TYPE_DICTIONARY:
		var vd := vols as Dictionary
		_bgm_volume = clampi(int(vd.get("bgm", 100)), 0, 100)
		_bgs_volume = clampi(int(vd.get("bgs", 100)), 0, 100)
		_me_volume = clampi(int(vd.get("me", 100)), 0, 100)
		_se_volume = clampi(int(vd.get("se", 100)), 0, 100)

	if dict.has("cursor_repeat_speed"):
		_cursor_repeat_speed = clampi(int(dict.get("cursor_repeat_speed", DEFAULT_CURSOR_REPEAT_SPEED)), 0, CURSOR_REPEAT_PRESETS.size() - 1)
	_sync_repeat_controller()

	var kb = dict.get("keyboard", {})
	if typeof(kb) == TYPE_DICTIONARY:
		var kbd := kb as Dictionary
		var loaded_kb: Dictionary = {}
		var used_keys: Dictionary = {}
		var valid_kb := true
		for act: String in KEYBOARD_ACTIONS:
			var kc := int(kbd.get(act, DEFAULT_KEYBOARD_BINDINGS[act]))
			if not is_allowed_keyboard_key(kc) or used_keys.has(kc):
				valid_kb = false
				break
			used_keys[kc] = true
			loaded_kb[act] = kc
		if valid_kb and loaded_kb.size() == KEYBOARD_ACTIONS.size():
			_keyboard_bindings = loaded_kb

	var gp = dict.get("gamepad", {})
	if typeof(gp) == TYPE_DICTIONARY:
		var gpd := gp as Dictionary
		var loaded_gp: Dictionary = {}
		var used_btns: Dictionary = {}
		var valid_gp := true
		for act: String in GAMEPAD_ACTIONS:
			var bi := int(gpd.get(act, DEFAULT_GAMEPAD_BINDINGS[act]))
			if not is_allowed_gamepad_button(bi) or used_btns.has(bi):
				valid_gp = false
				break
			used_btns[bi] = true
			loaded_gp[act] = bi
		if valid_gp and loaded_gp.size() == GAMEPAD_ACTIONS.size():
			_gamepad_bindings = loaded_gp
