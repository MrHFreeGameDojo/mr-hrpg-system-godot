extends Node
class_name GameInputRepeatController

## ゲーム側全体のキーボード方向キーおよびゲームパッド方向入力（十字キー / 左スティック）の
## 長押し時リピートを一元制御するシングルトンノード。
##
## ・OS 側の高速なキーボード echo イベント（約30ms間隔）をゲーム側では抑止する。
## ・代わりに行押下中の方向入力を追跡し、GameOptionsManager で設定された
##   「長押しカーソル移動速度（initial_delay / interval）」に従って
##   統一された合成 InputEventAction を Viewport へ送出する。
## ・ゲームパッドの十字キーや左スティック押し続けでもキーボード長押しと同一挙動で
##   カーソル移動やクレジット画面の上下スクロールを継続実行できるようにする。

const SYNTHETIC_REPEAT_META := &"_hrpg_repeat_synthetic"
const DEFAULT_JOY_AXIS_DEADZONE := 0.5

const REPEAT_ACTIONS: Array[StringName] = [
	&"ui_up",
	&"ui_down",
	&"ui_left",
	&"ui_right",
]

static var _instance: Node = null
var _queued_tree_attach: bool = false
var _runtime_enabled: bool = true
var _initial_delay: float = 0.30
var _repeat_interval: float = 0.14

# action (StringName) -> Dictionary[source_key (String), true]
var _held_sources: Dictionary = {}
# action (StringName) -> float (経過秒数)
var _elapsed: Dictionary = {}
# action (StringName) -> bool (初回リピート送出済みか)
var _repeated: Dictionary = {}
# root.child_entered_tree 接続済みの親参照
var _observed_root: Node = null


func _init() -> void:
	name = "GameInputRepeatController"
	process_mode = Node.PROCESS_MODE_ALWAYS
	_reset_state_tables()


func _ready() -> void:
	_instance = self
	set_process(true)
	set_process_input(true)
	_ensure_last_in_root()


func _exit_tree() -> void:
	clear_held_states()
	if _observed_root != null and is_instance_valid(_observed_root):
		if _observed_root.child_entered_tree.is_connected(_on_root_child_entered):
			_observed_root.child_entered_tree.disconnect(_on_root_child_entered)
	_observed_root = null
	if _instance == self:
		_instance = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		clear_held_states()


static func _attach_instance_to_root(inst: Node, tree: SceneTree) -> void:
	if inst == null or not is_instance_valid(inst) or inst.is_inside_tree():
		return
	if tree == null or tree.root == null:
		return
	if tree.root.is_node_ready():
		inst.set("_queued_tree_attach", false)
		tree.root.add_child(inst)
		tree.root.move_child(inst, tree.root.get_child_count() - 1)
	elif not bool(inst.get("_queued_tree_attach")):
		inst.set("_queued_tree_attach", true)
		tree.root.add_child.call_deferred(inst)
		inst.call_deferred("_ensure_last_in_root")


static func ensure_instance() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	if _instance != null and is_instance_valid(_instance):
		_attach_instance_to_root(_instance, tree)
		_instance.call("_ensure_last_in_root")
		return _instance

	if tree != null and tree.root != null:
		var existing := tree.root.get_node_or_null("GameInputRepeatController")
		if existing != null:
			_instance = existing
			_instance.call("_ensure_last_in_root")
			return _instance

	var script_res := load("res://core/scripts/common/game_input_repeat_controller.gd") as GDScript
	var inst := script_res.new() as Node
	_instance = inst
	_attach_instance_to_root(inst, tree)
	return inst


func _ensure_last_in_root() -> void:
	var parent := get_parent()
	if parent == null:
		return
	if _observed_root != parent:
		if _observed_root != null and is_instance_valid(_observed_root):
			if _observed_root.child_entered_tree.is_connected(_on_root_child_entered):
				_observed_root.child_entered_tree.disconnect(_on_root_child_entered)
		_observed_root = parent
		if not parent.child_entered_tree.is_connected(_on_root_child_entered):
			parent.child_entered_tree.connect(_on_root_child_entered)
	var last_idx := parent.get_child_count() - 1
	if last_idx >= 0 and get_index() != last_idx:
		parent.move_child(self, last_idx)


func _on_root_child_entered(_child: Node) -> void:
	call_deferred("_ensure_last_in_root")


func _reset_state_tables() -> void:
	_held_sources.clear()
	_elapsed.clear()
	_repeated.clear()
	for act: StringName in REPEAT_ACTIONS:
		_held_sources[act] = {}
		_elapsed[act] = 0.0
		_repeated[act] = false


func clear_held_states() -> void:
	_reset_state_tables()


static func clear_all_held_states() -> void:
	if _instance != null and is_instance_valid(_instance):
		_instance.call("clear_held_states")


static func sync_settings(runtime_enabled: bool, initial_delay: float, repeat_interval: float) -> void:
	var inst := ensure_instance()
	inst.set("_runtime_enabled", runtime_enabled)
	inst.set("_initial_delay", maxf(0.05, initial_delay))
	inst.set("_repeat_interval", maxf(0.02, repeat_interval))
	if not runtime_enabled:
		inst.call("clear_held_states")


func _is_text_input_focused() -> bool:
	var vp := get_viewport()
	if vp == null:
		return false
	var focus_owner := vp.gui_get_focus_owner()
	return focus_owner is LineEdit or focus_owner is TextEdit


func _set_source_held(act: StringName, source_key: String, held: bool) -> void:
	if not _held_sources.has(act):
		return
	var sources: Dictionary = _held_sources[act]
	var was_empty := sources.is_empty()
	if held:
		sources[source_key] = true
		if was_empty:
			_elapsed[act] = 0.0
			_repeated[act] = false
	else:
		sources.erase(source_key)
		if sources.is_empty():
			_elapsed[act] = 0.0
			_repeated[act] = false


func _input(event: InputEvent) -> void:
	if not _runtime_enabled:
		clear_held_states()
		return
	if event == null:
		return
	if event.has_meta(SYNTHETIC_REPEAT_META):
		return
	if _is_text_input_focused():
		clear_held_states()
		return

	var vp := get_viewport()

	# OS 由来の高速キーボード echo イベントは、方向アクションについて抑止する
	if event is InputEventKey and event.is_echo():
		for act: StringName in REPEAT_ACTIONS:
			if InputMap.event_is_action(event, act):
				if vp != null:
					vp.set_input_as_handled()
				return
		return

	# 実入力・擬似入力から方向別の押下／解放状態を追跡する
	if event is InputEventKey:
		var kev := event as InputEventKey
		var src := "key:%d" % int(kev.keycode)
		for act: StringName in REPEAT_ACTIONS:
			if InputMap.event_is_action(kev, act):
				_set_source_held(act, src, kev.pressed)
	elif event is InputEventJoypadButton:
		var jbev := event as InputEventJoypadButton
		var src := "joybtn:%d:%d" % [jbev.device, int(jbev.button_index)]
		for act: StringName in REPEAT_ACTIONS:
			if InputMap.event_is_action(jbev, act):
				_set_source_held(act, src, jbev.pressed)
	elif event is InputEventJoypadMotion:
		var jmev := event as InputEventJoypadMotion
		var dz := DEFAULT_JOY_AXIS_DEADZONE
		if jmev.axis == JOY_AXIS_LEFT_Y:
			var up_src := "joyaxis:%d:up" % jmev.device
			var down_src := "joyaxis:%d:down" % jmev.device
			_set_source_held(&"ui_up", up_src, jmev.axis_value <= -dz)
			_set_source_held(&"ui_down", down_src, jmev.axis_value >= dz)
		elif jmev.axis == JOY_AXIS_LEFT_X:
			var left_src := "joyaxis:%d:left" % jmev.device
			var right_src := "joyaxis:%d:right" % jmev.device
			_set_source_held(&"ui_left", left_src, jmev.axis_value <= -dz)
			_set_source_held(&"ui_right", right_src, jmev.axis_value >= dz)
	elif event is InputEventAction:
		var aev := event as InputEventAction
		if REPEAT_ACTIONS.has(aev.action):
			_set_source_held(aev.action, "action:%s" % String(aev.action), aev.pressed)


func _process(delta: float) -> void:
	_ensure_last_in_root()
	step_repeat(delta)


func step_repeat(delta: float) -> void:
	if delta <= 0.0:
		return
	if not _runtime_enabled:
		clear_held_states()
		return
	if _is_text_input_focused():
		clear_held_states()
		return

	var initial_delay := _initial_delay
	var interval := maxf(0.01, _repeat_interval)

	for act: StringName in REPEAT_ACTIONS:
		var sources: Dictionary = _held_sources.get(act, {})
		if sources.is_empty():
			continue
		var elapsed := float(_elapsed.get(act, 0.0)) + delta
		var repeated := bool(_repeated.get(act, false))
		if not repeated:
			if elapsed >= initial_delay:
				elapsed -= initial_delay
				_repeated[act] = true
				_emit_repeat_action(act)
				while elapsed >= interval:
					elapsed -= interval
					_emit_repeat_action(act)
		else:
			while elapsed >= interval:
				elapsed -= interval
				_emit_repeat_action(act)
		_elapsed[act] = elapsed


func _emit_repeat_action(act: StringName) -> void:
	var vp := get_viewport()
	if vp == null:
		return
	var ev := InputEventAction.new()
	ev.action = act
	ev.pressed = true
	ev.strength = 1.0
	ev.set_meta(SYNTHETIC_REPEAT_META, true)
	vp.push_input(ev, true)
