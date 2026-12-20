extends Control
class_name OptionsOverlay

## ゲーム側（タイトル画面・マップメニュー画面共通）のオプション設定カスタムウィンドウ。
## BGM / BGS / ME / SE 音量、キーボード操作割り当て、ゲームパッド操作割り当てを
## キーボード・ゲームパッド・マウス/タッチのいずれでも操作できる。

signal closed()

const VOLUME_STEP := 5

var _window_panel: PanelContainer = null
var _scroll: ScrollContainer = null
var _list_box: VBoxContainer = null
var _status_label: Label = null

var _row_buttons: Array[Button] = []
var _row_cards: Dictionary = {} # Button -> Control
var _row_meta: Dictionary = {}  # Button -> Dictionary
var _value_labels: Dictionary = {} # key -> Label
var _first_focus_btn: Button = null

var _capture_kind: String = "" # "" | "keyboard" | "gamepad"
var _capture_action: String = ""
var _capture_btn: Button = null


func _ready() -> void:
	name = "OptionsOverlay"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	set_process_input(true)
	_build_ui()


func open_options() -> void:
	GameOptionsManager.ensure_initialized(true)
	_cancel_capture(false)
	_refresh_all_value_labels()
	_set_status("左右キーで音量・移動速度調整 / 決定でキー・ボタン割り当てを変更できます（Esc・キャンセルで閉じる）。", false)
	visible = true
	if _scroll != null:
		_scroll.scroll_vertical = 0
	if _first_focus_btn != null and is_instance_valid(_first_focus_btn):
		_first_focus_btn.grab_focus()
		var first_card := _row_cards.get(_first_focus_btn, _first_focus_btn) as Control
		WindowSkinHelper.ensure_control_visible_in_scroll_safe(_scroll, first_card, first_card, 4, 4, true)


func close_options() -> void:
	_cancel_capture(false)
	visible = false
	closed.emit()


func is_capturing() -> bool:
	return not _capture_kind.is_empty()


func get_window_panel() -> PanelContainer:
	return _window_panel


func _input(event: InputEvent) -> void:
	if not visible or not is_visible_in_tree():
		return

	# 1. キー／ゲームパッドボタン入力待機中
	if not _capture_kind.is_empty():
		if _capture_kind == "keyboard":
			if event is InputEventKey and event.pressed and not event.echo:
				var kev := event as InputEventKey
				if kev.keycode == KEY_ESCAPE:
					_cancel_capture(true)
					get_viewport().set_input_as_handled()
					return
				var resolved_kc := GameOptionsManager.resolve_keyboard_keycode_from_event(kev)
				var res := GameOptionsManager.set_keyboard_binding(_capture_action, resolved_kc, true)
				_finish_capture(res)
				get_viewport().set_input_as_handled()
				return
			elif event is InputEventJoypadButton and event.pressed:
				# キーボード待機中にゲームパッドキャンセルを押されたら中断
				if GameOptionsManager.is_cancel_pressed_event(event, false):
					_cancel_capture(true)
				get_viewport().set_input_as_handled()
				return
		elif _capture_kind == "gamepad":
			if event is InputEventKey and event.pressed and not event.echo:
				var kev := event as InputEventKey
				if kev.keycode == KEY_ESCAPE:
					_cancel_capture(true)
				else:
					_set_status("ゲームパッドのボタンを押してください（Esc でキャンセル）。", true)
				get_viewport().set_input_as_handled()
				return
			elif event is InputEventJoypadButton and event.pressed:
				var jev := event as InputEventJoypadButton
				var res := GameOptionsManager.set_gamepad_binding(_capture_action, int(jev.button_index), true)
				_finish_capture(res)
				get_viewport().set_input_as_handled()
				return
		return

	# 2. 通常操作中：キャンセルで閉じる
	if GameOptionsManager.is_cancel_pressed_event(event, false):
		AudioManager.play_system_cancel()
		close_options()
		get_viewport().set_input_as_handled()
		return

	# 3. フォーカス行での左右キー操作（音量調整 / ゲームパッドボタン候補切替）
	var focus_owner := get_viewport().gui_get_focus_owner() if get_viewport() != null else null
	if focus_owner is Button and _row_meta.has(focus_owner):
		var meta: Dictionary = _row_meta[focus_owner]
		var kind := str(meta.get("kind", ""))
		if event.is_action_pressed(&"ui_left", true):
			if kind == "volume":
				_adjust_volume(str(meta["target"]), -VOLUME_STEP)
				get_viewport().set_input_as_handled()
				return
			elif kind == "cursor_repeat":
				_adjust_cursor_repeat_speed(-1)
				get_viewport().set_input_as_handled()
				return
			elif kind == "gamepad" and not GameOptionsManager.is_echo_like_event(event):
				_cycle_gamepad_binding(str(meta["target"]), -1)
				get_viewport().set_input_as_handled()
				return
		elif event.is_action_pressed(&"ui_right", true):
			if kind == "volume":
				_adjust_volume(str(meta["target"]), VOLUME_STEP)
				get_viewport().set_input_as_handled()
				return
			elif kind == "cursor_repeat":
				_adjust_cursor_repeat_speed(1)
				get_viewport().set_input_as_handled()
				return
			elif kind == "gamepad" and not GameOptionsManager.is_echo_like_event(event):
				_cycle_gamepad_binding(str(meta["target"]), 1)
				get_viewport().set_input_as_handled()
				return


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.03, 0.05, 0.09, 0.78)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_window_panel = PanelContainer.new()
	_window_panel.name = "OptionsWindowPanel"
	_window_panel.custom_minimum_size = Vector2(720, 560)
	WindowSkinHelper.apply_window_style(_window_panel, 12.0, 10.0, 12.0, 10.0)
	center.add_child(_window_panel)

	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 18)
	pad.add_theme_constant_override("margin_top", 14)
	pad.add_theme_constant_override("margin_right", 18)
	pad.add_theme_constant_override("margin_bottom", 14)
	_window_panel.add_child(pad)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 8)
	pad.add_child(root_vb)

	var title_lbl := Label.new()
	title_lbl.text = "オプション"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 20)
	title_lbl.add_theme_color_override("font_color", Color(0.95, 0.92, 0.72))
	root_vb.add_child(title_lbl)

	root_vb.add_child(HSeparator.new())

	var list_host := Control.new()
	list_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list_host.custom_minimum_size = Vector2(660, 410)
	root_vb.add_child(list_host)

	_scroll = ScrollContainer.new()
	_scroll.name = "OptionsScroll"
	_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list_host.add_child(_scroll)
	WindowSkinHelper.attach_scroll_arrows(_scroll, list_host)

	_list_box = VBoxContainer.new()
	_list_box.name = "OptionsListBox"
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 6)
	_scroll.add_child(_list_box)

	_row_buttons.clear()
	_row_cards.clear()
	_row_meta.clear()
	_value_labels.clear()

	# --- 音量設定 ---
	_add_section_header("■ 音量設定（左右キーまたは －／＋ で調整）")
	_add_volume_row("bgm", "BGM音量", "OptionVolumeBgmButton")
	_add_volume_row("bgs", "BGS音量", "OptionVolumeBgsButton")
	_add_volume_row("me", "ME音量", "OptionVolumeMeButton")
	_add_volume_row("se", "SE音量", "OptionVolumeSeButton")

	# --- 操作速度設定 ---
	_add_section_header("■ 操作レスポンス設定（左右キーまたは －／＋ で調整）")
	_add_cursor_repeat_row("長押しカーソル移動速度", "OptionCursorRepeatSpeedButton")

	# --- キーボード操作設定 ---
	_add_section_header("■ キーボード操作設定（決定でキー入力待機 / 固定: Enter・Esc・方向キー）")
	_add_binding_row("keyboard", "accept", "決定キー（キーボード）", "OptionKbAcceptButton")
	_add_binding_row("keyboard", "cancel", "キャンセルキー（キーボード）", "OptionKbCancelButton")
	_add_binding_row("keyboard", "up", "上キー（キーボード）", "OptionKbUpButton")
	_add_binding_row("keyboard", "left", "左キー（キーボード）", "OptionKbLeftButton")
	_add_binding_row("keyboard", "right", "右キー（キーボード）", "OptionKbRightButton")
	_add_binding_row("keyboard", "down", "下キー（キーボード）", "OptionKbDownButton")

	# --- ゲームパッド操作設定 ---
	_add_section_header("■ ゲームパッド操作設定（決定でボタン入力待機 / 左右キーでも切替可）")
	_add_binding_row("gamepad", "accept", "決定キー（ゲームパッド）", "OptionGpAcceptButton")
	_add_binding_row("gamepad", "cancel", "キャンセルキー（ゲームパッド）", "OptionGpCancelButton")

	# --- 操作アクション ---
	_list_box.add_child(HSeparator.new())
	var reset_btn := _add_action_row("OptionResetDefaultsButton", "初期設定に戻す", func() -> void:
		GameOptionsManager.reset_to_defaults(true)
		_refresh_all_value_labels()
		_set_status("オプション設定を初期値に戻しました。", false)
	)
	var close_btn := _add_action_row("OptionCloseButton", "閉じる", func() -> void:
		AudioManager.play_system_cancel()
		close_options()
	)
	if close_btn != null:
		close_btn.set_meta(&"system_se_kind", "none")
	if reset_btn != null and close_btn != null:
		pass

	WindowSkinHelper.bind_vertical_button_neighbors(_row_buttons)
	if not _row_buttons.is_empty():
		_first_focus_btn = _row_buttons[0]

	var status_panel := PanelContainer.new()
	WindowSkinHelper.apply_window_style(status_panel, 8.0, 6.0, 8.0, 6.0)
	root_vb.add_child(status_panel)

	_status_label = Label.new()
	_status_label.name = "OptionsStatusLabel"
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.add_theme_font_size_override("font_size", 13)
	_status_label.custom_minimum_size = Vector2(0, 36)
	status_panel.add_child(_status_label)

	_refresh_all_value_labels()


func _add_section_header(text: String) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", Color(0.68, 0.88, 1.0))
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_list_box.add_child(lbl)


func _add_volume_row(vol_key: String, title_text: String, btn_name: String) -> void:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 6)
	_list_box.add_child(row)

	var main_btn := Button.new()
	main_btn.name = btn_name
	main_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_btn.custom_minimum_size = Vector2(0, 38)
	main_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	main_btn.text = title_text
	WindowSkinHelper.apply_runtime_button_style(main_btn, false, false, 10.0, 4.0, 10.0, 4.0)
	row.add_child(main_btn)

	var minus_btn := Button.new()
	minus_btn.name = "%sMinus" % btn_name
	minus_btn.text = "－"
	minus_btn.custom_minimum_size = Vector2(40, 38)
	minus_btn.focus_mode = Control.FOCUS_NONE
	WindowSkinHelper.apply_runtime_button_style(minus_btn, false, false, 6.0, 4.0, 6.0, 4.0)
	minus_btn.pressed.connect(func() -> void:
		main_btn.grab_focus()
		_adjust_volume(vol_key, -VOLUME_STEP)
	)
	row.add_child(minus_btn)

	var val_lbl := Label.new()
	val_lbl.name = "%sValue" % btn_name
	val_lbl.custom_minimum_size = Vector2(68, 0)
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	val_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	val_lbl.add_theme_font_size_override("font_size", 15)
	val_lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.72))
	row.add_child(val_lbl)

	var plus_btn := Button.new()
	plus_btn.name = "%sPlus" % btn_name
	plus_btn.text = "＋"
	plus_btn.custom_minimum_size = Vector2(40, 38)
	plus_btn.focus_mode = Control.FOCUS_NONE
	WindowSkinHelper.apply_runtime_button_style(plus_btn, false, false, 6.0, 4.0, 6.0, 4.0)
	plus_btn.pressed.connect(func() -> void:
		main_btn.grab_focus()
		_adjust_volume(vol_key, VOLUME_STEP)
	)
	row.add_child(plus_btn)

	var is_first := _row_buttons.is_empty()
	_row_buttons.append(main_btn)
	_row_cards[main_btn] = row
	_row_meta[main_btn] = { "kind": "volume", "target": vol_key }
	_value_labels["vol_" + vol_key] = val_lbl
	main_btn.focus_entered.connect(func() -> void:
		WindowSkinHelper.ensure_control_visible_in_scroll_safe(_scroll, row, main_btn, 4, 4, is_first)
	)
	main_btn.pressed.connect(func() -> void:
		_set_status("%s: 左右キーまたは －／＋ ボタンで音量を変更してください。" % title_text, false)
	)


func _add_cursor_repeat_row(title_text: String, btn_name: String) -> void:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 6)
	_list_box.add_child(row)

	var main_btn := Button.new()
	main_btn.name = btn_name
	main_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_btn.custom_minimum_size = Vector2(0, 38)
	main_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	main_btn.text = title_text
	WindowSkinHelper.apply_runtime_button_style(main_btn, false, false, 10.0, 4.0, 10.0, 4.0)
	row.add_child(main_btn)

	var minus_btn := Button.new()
	minus_btn.name = "%sMinus" % btn_name
	minus_btn.text = "－"
	minus_btn.custom_minimum_size = Vector2(40, 38)
	minus_btn.focus_mode = Control.FOCUS_NONE
	WindowSkinHelper.apply_runtime_button_style(minus_btn, false, false, 6.0, 4.0, 6.0, 4.0)
	minus_btn.pressed.connect(func() -> void:
		main_btn.grab_focus()
		_adjust_cursor_repeat_speed(-1)
	)
	row.add_child(minus_btn)

	var val_lbl := Label.new()
	val_lbl.name = "%sValue" % btn_name
	val_lbl.custom_minimum_size = Vector2(156, 0)
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	val_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	val_lbl.add_theme_font_size_override("font_size", 14)
	val_lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.72))
	row.add_child(val_lbl)

	var plus_btn := Button.new()
	plus_btn.name = "%sPlus" % btn_name
	plus_btn.text = "＋"
	plus_btn.custom_minimum_size = Vector2(40, 38)
	plus_btn.focus_mode = Control.FOCUS_NONE
	WindowSkinHelper.apply_runtime_button_style(plus_btn, false, false, 6.0, 4.0, 6.0, 4.0)
	plus_btn.pressed.connect(func() -> void:
		main_btn.grab_focus()
		_adjust_cursor_repeat_speed(1)
	)
	row.add_child(plus_btn)

	var is_first := _row_buttons.is_empty()
	_row_buttons.append(main_btn)
	_row_cards[main_btn] = row
	_row_meta[main_btn] = { "kind": "cursor_repeat", "target": "cursor_repeat_speed" }
	_value_labels["cursor_repeat_speed"] = val_lbl
	main_btn.focus_entered.connect(func() -> void:
		WindowSkinHelper.ensure_control_visible_in_scroll_safe(_scroll, row, main_btn, 4, 4, is_first)
	)
	main_btn.pressed.connect(func() -> void:
		_set_status("%s: 左右キーまたは －／＋ ボタンで長押し時の移動速度を変更してください。" % title_text, false)
	)


func _add_binding_row(device_kind: String, action_key: String, title_text: String, btn_name: String) -> void:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 8)
	_list_box.add_child(row)

	var btn := Button.new()
	btn.name = btn_name
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(0, 38)
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.text = title_text
	WindowSkinHelper.apply_runtime_button_style(btn, false, false, 10.0, 4.0, 10.0, 4.0)
	row.add_child(btn)

	var val_lbl := Label.new()
	val_lbl.name = "%sValue" % btn_name
	val_lbl.custom_minimum_size = Vector2(140, 0)
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	val_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	val_lbl.add_theme_font_size_override("font_size", 15)
	val_lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.72))
	row.add_child(val_lbl)

	var is_first := _row_buttons.is_empty()
	_row_buttons.append(btn)
	_row_cards[btn] = row
	_row_meta[btn] = { "kind": device_kind, "target": action_key }
	_value_labels[device_kind + "_" + action_key] = val_lbl
	btn.focus_entered.connect(func() -> void:
		WindowSkinHelper.ensure_control_visible_in_scroll_safe(_scroll, row, btn, 4, 4, is_first)
	)
	btn.pressed.connect(func() -> void:
		_begin_capture(device_kind, action_key, btn)
	)


func _add_action_row(btn_name: String, label_text: String, on_pressed: Callable) -> Button:
	var btn := Button.new()
	btn.name = btn_name
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(0, 40)
	btn.text = label_text
	WindowSkinHelper.apply_runtime_button_style(btn, false, false, 12.0, 6.0, 12.0, 6.0)
	btn.pressed.connect(on_pressed)
	_list_box.add_child(btn)
	var is_first := _row_buttons.is_empty()
	_row_buttons.append(btn)
	_row_cards[btn] = btn
	_row_meta[btn] = { "kind": "action", "target": btn_name }
	btn.focus_entered.connect(func() -> void:
		WindowSkinHelper.ensure_control_visible_in_scroll_safe(_scroll, btn, btn, 4, 4, is_first)
	)
	return btn


func _adjust_volume(vol_key: String, delta: int) -> void:
	match vol_key:
		"bgm":
			var prev := GameOptionsManager.get_bgm_volume()
			GameOptionsManager.set_bgm_volume(prev + delta, true)
			if GameOptionsManager.get_bgm_volume() != prev:
				AudioManager.play_system_cursor()
			_set_status("BGM音量を %d%% に変更しました。" % GameOptionsManager.get_bgm_volume(), false)
		"bgs":
			var prev := GameOptionsManager.get_bgs_volume()
			GameOptionsManager.set_bgs_volume(prev + delta, true)
			if GameOptionsManager.get_bgs_volume() != prev:
				AudioManager.play_system_cursor()
			_set_status("BGS音量を %d%% に変更しました。" % GameOptionsManager.get_bgs_volume(), false)
		"me":
			var prev := GameOptionsManager.get_me_volume()
			GameOptionsManager.set_me_volume(prev + delta, true)
			if GameOptionsManager.get_me_volume() != prev:
				AudioManager.play_system_cursor()
			_set_status("ME音量を %d%% に変更しました。" % GameOptionsManager.get_me_volume(), false)
		"se":
			var prev := GameOptionsManager.get_se_volume()
			GameOptionsManager.set_se_volume(prev + delta, true)
			if GameOptionsManager.get_se_volume() != prev:
				AudioManager.play_system_cursor()
			_set_status("SE音量を %d%% に変更しました。" % GameOptionsManager.get_se_volume(), false)
	_refresh_all_value_labels()


func _adjust_cursor_repeat_speed(delta: int) -> void:
	var prev_level := GameOptionsManager.get_cursor_repeat_speed()
	var next_level := prev_level + delta
	GameOptionsManager.set_cursor_repeat_speed(next_level, true)
	if GameOptionsManager.get_cursor_repeat_speed() != prev_level:
		AudioManager.play_system_cursor()
	_refresh_all_value_labels()
	_set_status("長押しカーソル移動速度を「%s」に設定しました。" % GameOptionsManager.get_cursor_repeat_label(), false)


func _cycle_gamepad_binding(action_key: String, dir: int) -> void:
	var allowed := GameOptionsManager.ALLOWED_GAMEPAD_BUTTONS
	if allowed.is_empty():
		return
	var cur_btn := GameOptionsManager.get_gamepad_binding(action_key)
	var cur_idx := 0
	for i in range(allowed.size()):
		if int(allowed[i]["button_index"]) == cur_btn:
			cur_idx = i
			break
	for step in range(1, allowed.size()):
		var next_idx := (cur_idx + dir * step + allowed.size()) % allowed.size()
		var cand_btn := int(allowed[next_idx]["button_index"])
		var res := GameOptionsManager.set_gamepad_binding(action_key, cand_btn, true)
		if bool(res.get("ok", false)):
			AudioManager.play_system_cursor()
			_refresh_all_value_labels()
			_set_status(str(res.get("message", "")), false)
			return


func _begin_capture(device_kind: String, action_key: String, btn: Button) -> void:
	_capture_kind = device_kind
	_capture_action = action_key
	_capture_btn = btn
	_refresh_all_value_labels()
	var lbl := _value_labels.get(device_kind + "_" + action_key, null) as Label
	if lbl != null:
		lbl.text = "[ 入力待機中... ]"
		lbl.add_theme_color_override("font_color", Color(0.55, 0.95, 1.0))
	if device_kind == "keyboard":
		_set_status("割り当てたいキーボードのキーを押してください（Esc でキャンセル / Enter・方向キーは固定のため不可）。", false)
	else:
		_set_status("割り当てたいゲームパッドのボタンを押してください（Esc でキャンセル）。", false)


func _cancel_capture(show_msg: bool) -> void:
	var btn := _capture_btn
	_capture_kind = ""
	_capture_action = ""
	_capture_btn = null
	_refresh_all_value_labels()
	if show_msg:
		AudioManager.play_system_cancel()
		_set_status("割り当て変更をキャンセルしました。", false)
	if btn != null and is_instance_valid(btn) and btn.is_visible_in_tree():
		btn.grab_focus()


func _finish_capture(res: Dictionary) -> void:
	var btn := _capture_btn
	_capture_kind = ""
	_capture_action = ""
	_capture_btn = null
	_refresh_all_value_labels()
	var ok := bool(res.get("ok", false))
	if ok:
		AudioManager.play_system_ok()
	else:
		AudioManager.play_system_buzzer()
	_set_status(str(res.get("message", "")), not ok)
	if btn != null and is_instance_valid(btn) and btn.is_visible_in_tree():
		btn.grab_focus()


func _refresh_all_value_labels() -> void:
	var v_bgm := _value_labels.get("vol_bgm", null) as Label
	if v_bgm != null:
		v_bgm.text = "%d%%" % GameOptionsManager.get_bgm_volume()
	var v_bgs := _value_labels.get("vol_bgs", null) as Label
	if v_bgs != null:
		v_bgs.text = "%d%%" % GameOptionsManager.get_bgs_volume()
	var v_me := _value_labels.get("vol_me", null) as Label
	if v_me != null:
		v_me.text = "%d%%" % GameOptionsManager.get_me_volume()
	var v_se := _value_labels.get("vol_se", null) as Label
	if v_se != null:
		v_se.text = "%d%%" % GameOptionsManager.get_se_volume()

	var v_repeat := _value_labels.get("cursor_repeat_speed", null) as Label
	if v_repeat != null:
		v_repeat.text = GameOptionsManager.get_cursor_repeat_label()

	for act: String in GameOptionsManager.KEYBOARD_ACTIONS:
		var lbl := _value_labels.get("keyboard_" + act, null) as Label
		if lbl != null:
			var kc := GameOptionsManager.get_keyboard_binding(act)
			lbl.text = "[ %s ]" % GameOptionsManager.get_keyboard_key_label(kc)
			lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.72))

	for act: String in GameOptionsManager.GAMEPAD_ACTIONS:
		var lbl := _value_labels.get("gamepad_" + act, null) as Label
		if lbl != null:
			var bi := GameOptionsManager.get_gamepad_binding(act)
			lbl.text = "[ %s ]" % GameOptionsManager.get_gamepad_button_label(bi)
			lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.72))


func _set_status(msg: String, is_error: bool) -> void:
	if _status_label == null:
		return
	_status_label.text = msg
	_status_label.add_theme_color_override("font_color", Color(1.0, 0.55, 0.55) if is_error else Color(0.84, 0.94, 1.0))
