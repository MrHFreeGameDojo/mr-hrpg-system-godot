extends Node
class_name SystemSeUiHelper

## ゲーム画面ルート配下の UI 操作（フォーカス移動・ボタン決定・無効ボタン押下）を監視し、
## システムSE（カーソル移動 / 決定 / ブザー）を二重再生なく再生するヘルパーノード。
## エディター画面ではアタッチしないことで、ゲーム本編シーンのみで動作する。

const META_SYSTEM_SE_BOUND := &"_hrpg_sys_se_bound"
const META_SYSTEM_SE_KIND := &"system_se_kind" # "ok" / "cancel" / "buzzer" / "none"

var _owner_root: Control = null
var _last_input_was_pointer: bool = false
var _last_focused_control: Control = null
var _suppress_cursor_until_frame: int = -1


static func attach_to_scene(root: Control) -> Node:
	if root == null or not is_instance_valid(root):
		return null
	var existing := root.get_node_or_null("SystemSeUiHelper")
	if existing != null:
		return existing
	var self_script := load("res://core/scripts/common/system_se_ui_helper.gd") as GDScript
	if self_script == null:
		return null
	var helper := self_script.new() as Node
	helper.name = "SystemSeUiHelper"
	helper.set(&"_owner_root", root)
	root.add_child(helper)
	return helper


func _ready() -> void:
	if _owner_root == null:
		_owner_root = get_parent() as Control
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process_input(true)
	var vp := get_viewport()
	if vp != null and not vp.gui_focus_changed.is_connected(_on_gui_focus_changed):
		vp.gui_focus_changed.connect(_on_gui_focus_changed)
	var tree := get_tree()
	if tree != null and not tree.node_added.is_connected(_on_node_added):
		tree.node_added.connect(_on_node_added)
	if _owner_root != null:
		_bind_subtree(_owner_root)


func _exit_tree() -> void:
	var vp := get_viewport()
	if vp != null and vp.gui_focus_changed.is_connected(_on_gui_focus_changed):
		vp.gui_focus_changed.disconnect(_on_gui_focus_changed)
	var tree := get_tree()
	if tree != null and tree.node_added.is_connected(_on_node_added):
		tree.node_added.disconnect(_on_node_added)


func _input(event: InputEvent) -> void:
	if _owner_root == null or not is_instance_valid(_owner_root) or not _owner_root.is_visible_in_tree():
		return
	if event is InputEventMouseButton or event is InputEventMouseMotion or event is InputEventScreenTouch or event is InputEventScreenDrag:
		_last_input_was_pointer = true
	elif event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion:
		if event is InputEventKey and not (event as InputEventKey).pressed:
			return
		if event is InputEventJoypadButton and not (event as InputEventJoypadButton).pressed:
			return
		_last_input_was_pointer = false
		if event.is_action_pressed(&"ui_accept", false) or event.is_action_pressed(&"ui_cancel", false):
			_suppress_cursor_until_frame = Engine.get_process_frames() + 1
		elif event.is_action_pressed(&"ui_up", true) or event.is_action_pressed(&"ui_down", true) or event.is_action_pressed(&"ui_left", true) or event.is_action_pressed(&"ui_right", true):
			_suppress_cursor_until_frame = -1


func _on_gui_focus_changed(control: Control) -> void:
	if _owner_root == null or not is_instance_valid(_owner_root) or not _owner_root.is_visible_in_tree():
		return
	if control == null or not _is_in_owner_root(control):
		return
	var prev := _last_focused_control
	_last_focused_control = control
	# 初回フォーカスや同一コントロール、ポインター操作・決定/キャンセル直後のフォーカス移動では鳴らさない
	if prev == null or prev == control:
		return
	if _last_input_was_pointer:
		return
	if Engine.get_process_frames() <= _suppress_cursor_until_frame:
		return
	if control.has_meta(&"system_cursor_se") and not bool(control.get_meta(&"system_cursor_se")):
		return
	AudioManager.play_system_cursor()


func _on_node_added(node: Node) -> void:
	if _owner_root == null or not is_instance_valid(_owner_root):
		return
	if not _is_in_owner_root(node):
		return
	if node is BaseButton:
		_bind_button(node as BaseButton)


func _bind_subtree(root: Node) -> void:
	if root is BaseButton:
		_bind_button(root as BaseButton)
	for child: Node in root.get_children():
		_bind_subtree(child)


func _bind_button(btn: BaseButton) -> void:
	if btn == null or not is_instance_valid(btn):
		return
	if btn.has_meta(META_SYSTEM_SE_BOUND):
		return
	btn.set_meta(META_SYSTEM_SE_BOUND, true)
	btn.pressed.connect(func() -> void:
		if not is_instance_valid(btn):
			return
		_suppress_cursor_until_frame = Engine.get_process_frames() + 1
		if btn.has_meta(META_SYSTEM_SE_KIND):
			var kind := str(btn.get_meta(META_SYSTEM_SE_KIND))
			match kind:
				"none":
					return
				"cancel":
					AudioManager.play_system_cancel()
					return
				"buzzer":
					AudioManager.play_system_buzzer()
					return
				"ok":
					AudioManager.play_system_ok()
					return
		if _is_cancel_like_button(btn):
			AudioManager.play_system_cancel()
			return
		AudioManager.play_system_ok()
	)
	btn.gui_input.connect(func(event: InputEvent) -> void:
		if not is_instance_valid(btn) or not btn.is_visible_in_tree():
			return
		if not btn.disabled:
			return
		if btn.has_meta(META_SYSTEM_SE_KIND) and str(btn.get_meta(META_SYSTEM_SE_KIND)) == "none":
			return
		if _is_primary_pointer_press(event):
			AudioManager.play_system_buzzer()
	)


func _is_in_owner_root(node: Node) -> bool:
	if _owner_root == null or node == null:
		return false
	return node == _owner_root or _owner_root.is_ancestor_of(node)


static func _is_cancel_like_button(btn: BaseButton) -> bool:
	if btn == null or not (btn is Button):
		return false
	var t: String = (btn as Button).text.strip_edges()
	if t.is_empty():
		return false
	return (
		t == "閉じる"
		or t == "戻る"
		or t == "キャンセル"
		or t == "いいえ"
		or t.ends_with("閉じる")
		or t.ends_with("戻る")
		or t.begins_with("メニューを閉じる")
	)


static func _is_primary_pointer_press(event: InputEvent) -> bool:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		return mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT
	if event is InputEventScreenTouch:
		return (event as InputEventScreenTouch).pressed
	return false
