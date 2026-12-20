extends VBoxContainer

## 対象選択などで使用する共通の2段階選択ボタンリスト。
## クリック／タッチ時は 1回目で選択（カーソルハイライト）のみ行い、
## すでに選択中の項目を2回目にクリックしたときに決定シグナルを発火する。
## キーボード／ゲームパッド操作のフォーカス移動（選択）→ 決定にも対応する。

signal selection_changed(index: int, meta: Variant)
signal item_activated(index: int, meta: Variant)

const _PointerFocusGuard := preload("res://core/scripts/common/pointer_focus_guard.gd")
const _WindowSkinHelper := preload("res://core/scripts/common/window_skin_helper.gd")

var _guard: _PointerFocusGuard = _PointerFocusGuard.new()
var _buttons: Array[Button] = []
var _metas: Array = []
var _cursor_index: int = -1

var _style_normal: StyleBox = null
var _style_selected: StyleBox = null
var _style_disabled: StyleBox = null


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 6)
	set_process_input(true)
	_ensure_styles()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	_guard.process_input_event(event)


func _ensure_styles() -> void:
	if _style_normal != null:
		return
	_style_normal = _WindowSkinHelper.create_selectable_stylebox(10.0, 6.0, 10.0, 6.0)
	_style_selected = _WindowSkinHelper.create_cursor_stylebox(10.0, 6.0, 10.0, 6.0, "", false, Color.WHITE, true)
	_style_disabled = _WindowSkinHelper.create_disabled_stylebox(10.0, 6.0, 10.0, 6.0)


func clear_items() -> void:
	_guard.reset()
	_cursor_index = -1
	_buttons.clear()
	_metas.clear()
	for ch in get_children():
		remove_child(ch)
		ch.queue_free()


func add_option(label_text: String, meta: Variant = null, disabled: bool = false, min_height: int = 38) -> Button:
	_ensure_styles()
	var idx := _buttons.size()
	var btn := Button.new()
	btn.name = "OptionButton_%d" % idx
	btn.text = label_text
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(0, min_height)
	btn.clip_text = false
	btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn.disabled = disabled
	btn.focus_mode = Control.FOCUS_NONE if disabled else Control.FOCUS_ALL
	btn.set_meta(&"system_se_kind", "none")
	btn.add_theme_stylebox_override("normal", _style_normal)
	btn.add_theme_stylebox_override("hover", _style_normal)
	btn.add_theme_stylebox_override("pressed", _style_selected)
	btn.add_theme_stylebox_override("focus", _style_selected)
	btn.add_theme_stylebox_override("disabled", _style_disabled)
	_WindowSkinHelper.apply_button_text_contrast(btn, disabled)

	_guard.bind_button(btn, idx)
	var idx_copy := idx
	btn.focus_entered.connect(func() -> void:
		var scroll := get_parent() as ScrollContainer
		if scroll != null:
			_WindowSkinHelper.ensure_control_visible_in_scroll_safe(scroll, btn, btn, 4, 4, idx_copy == 0)
		if _guard.is_pointer_focus_blocked(idx_copy):
			return
		set_cursor_index(idx_copy, false)
	)
	btn.pressed.connect(func() -> void:
		_on_button_pressed(idx_copy)
	)
	btn.gui_input.connect(func(event: InputEvent) -> void:
		if not btn.disabled:
			return
		if _is_primary_pointer_press(event):
			AudioManager.play_system_buzzer()
	)

	add_child(btn)
	_buttons.append(btn)
	_metas.append(meta)
	_update_focus_neighbors()
	_refresh_visuals()
	return btn


func get_option_count() -> int:
	return _buttons.size()


func get_buttons() -> Array[Button]:
	return _buttons


func get_cursor_index() -> int:
	return _cursor_index


func get_selected_meta() -> Variant:
	if _cursor_index < 0 or _cursor_index >= _metas.size():
		return null
	return _metas[_cursor_index]


func set_cursor_index(idx: int, grab_btn_focus: bool = false, play_se: bool = false) -> void:
	var prev_idx := _cursor_index
	if idx < 0 or idx >= _buttons.size() or _buttons[idx].disabled:
		_cursor_index = -1
	else:
		_cursor_index = idx
		if grab_btn_focus:
			_buttons[idx].grab_focus()
	_refresh_visuals()
	if play_se and _cursor_index >= 0 and _cursor_index != prev_idx:
		AudioManager.play_system_cursor()
	selection_changed.emit(_cursor_index, get_selected_meta())


func _is_primary_pointer_press(event: InputEvent) -> bool:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		return mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT
	if event is InputEventScreenTouch:
		return (event as InputEventScreenTouch).pressed
	return false


func focus_first_enabled() -> bool:
	for i in range(_buttons.size()):
		if not _buttons[i].disabled:
			set_cursor_index(i, true)
			return true
	return false


func find_index_by_meta_dict(key: String, value: Variant) -> int:
	for i in range(_metas.size()):
		var m: Variant = _metas[i]
		if typeof(m) == TYPE_DICTIONARY and (m as Dictionary).get(key) == value:
			return i
	return -1


func _update_focus_neighbors() -> void:
	var enabled_indices: Array[int] = []
	for i in range(_buttons.size()):
		if not _buttons[i].disabled:
			enabled_indices.append(i)
		else:
			_buttons[i].focus_neighbor_top = NodePath()
			_buttons[i].focus_neighbor_bottom = NodePath()

	for k in range(enabled_indices.size()):
		var idx := enabled_indices[k]
		var btn := _buttons[idx]
		btn.focus_neighbor_top = btn.get_path_to(_buttons[enabled_indices[k - 1]]) if k > 0 else NodePath()
		btn.focus_neighbor_bottom = btn.get_path_to(_buttons[enabled_indices[k + 1]]) if k + 1 < enabled_indices.size() else NodePath()


func _refresh_visuals() -> void:
	_ensure_styles()
	for i in range(_buttons.size()):
		var btn := _buttons[i]
		if btn.disabled:
			continue
		var is_cur := (i == _cursor_index)
		var st := _style_selected if is_cur else _style_normal
		btn.add_theme_stylebox_override("normal", st)
		btn.add_theme_stylebox_override("hover", st)


func _on_button_pressed(idx: int) -> void:
	var was_pointer := _guard.consume_was_pointer(idx)
	if idx < 0 or idx >= _buttons.size() or _buttons[idx].disabled:
		return
	# 1回目のクリック／タッチ：選択状態にするだけ（決定しない）
	if _cursor_index != idx:
		set_cursor_index(idx, not was_pointer, true)
		return
	# 2回目のクリック／タッチ（すでに選択中の同じ項目）：決定
	activate_index(idx)


func activate_index(idx: int) -> bool:
	if idx < 0 or idx >= _buttons.size() or _buttons[idx].disabled:
		AudioManager.play_system_buzzer()
		return false
	AudioManager.play_system_ok()
	item_activated.emit(idx, _metas[idx])
	return true


func handle_vertical_navigation(event: InputEvent, extra_bottom_neighbor: Control = null) -> bool:
	if event == null or _buttons.is_empty():
		return false
	var focus_owner := get_viewport().gui_get_focus_owner() if get_viewport() != null else null
	if focus_owner != null and not _buttons.has(focus_owner):
		return false
	var enabled_indices: Array[int] = []
	for i in range(_buttons.size()):
		if not _buttons[i].disabled:
			enabled_indices.append(i)
	if enabled_indices.is_empty():
		return false

	if event.is_action_pressed("ui_up"):
		if _cursor_index < 0:
			set_cursor_index(enabled_indices[0], true, true)
			return true
		var pos := enabled_indices.find(_cursor_index)
		if pos > 0:
			set_cursor_index(enabled_indices[pos - 1], true, true)
			return true
		return false
	if event.is_action_pressed("ui_down"):
		if _cursor_index < 0:
			set_cursor_index(enabled_indices[0], true, true)
			return true
		var pos := enabled_indices.find(_cursor_index)
		if pos >= 0 and pos + 1 < enabled_indices.size():
			set_cursor_index(enabled_indices[pos + 1], true, true)
			return true
		if extra_bottom_neighbor != null and extra_bottom_neighbor.visible and not extra_bottom_neighbor.disabled:
			extra_bottom_neighbor.grab_focus()
			AudioManager.play_system_cursor()
			return true
		return false
	if event.is_action_pressed("ui_accept", false):
		if focus_owner == extra_bottom_neighbor:
			return false
		if _cursor_index >= 0 and _cursor_index < _buttons.size() and not _buttons[_cursor_index].disabled:
			activate_index(_cursor_index)
			return true
	return false
