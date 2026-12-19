extends RefCounted

## マウス／タッチ押下を _input() で先行検知し、Viewport の grab_focus() に伴う
## focus_entered 発火で1回目クリックが2段階確定してしまう誤動作を防ぐ共通ガード。

var pointer_active: bool = false
var activating_index: int = -1


func process_input_event(event: InputEvent) -> void:
	if event == null:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				pointer_active = true
			else:
				Callable(self, "release_pointer").call_deferred()
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			pointer_active = true
		else:
			Callable(self, "release_pointer").call_deferred()
	elif event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion:
		if event.is_pressed():
			pointer_active = false


func release_pointer() -> void:
	pointer_active = false


func bind_button(btn: Button, index: int) -> void:
	if btn == null:
		return
	btn.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton:
			var mb := ev as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
				activating_index = index
		elif ev is InputEventScreenTouch:
			var st := ev as InputEventScreenTouch
			if st.pressed:
				activating_index = index
	)
	btn.mouse_exited.connect(func() -> void:
		if activating_index == index and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			activating_index = -1
	)


func is_pointer_focus_blocked(index: int) -> bool:
	return pointer_active or activating_index == index or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)


func consume_was_pointer(index: int) -> bool:
	var was_pointer := (activating_index == index)
	activating_index = -1
	return was_pointer


func reset() -> void:
	pointer_active = false
	activating_index = -1
