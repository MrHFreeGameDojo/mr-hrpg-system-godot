extends Node
class_name EditorTouchAndKeyboardHelper

## エディタ画面・ダイアログ共通のタッチ操作・Androidサイズ補正・仮想キーボード自動スクロール制御ノード。
## 1. 仮想キーボード表示時に、フォーカス中の LineEdit / TextEdit / SpinBox が隠れないよう
##    直近の ScrollContainer 末尾へ一時スペーサーを挿入し、画面可視領域の中央付近へ自動スクロールする。
##    キーボード閉鎖またはフォーカス解除時に一時スペーサーを自動で除去・復元する。
## 2. Android / タッチ環境において、ScrollContainer / ItemList に上下スクロールボタン（▲／▼、タップ＋長押し）を
##    装着し、scroll_deadzone 設定およびボタン/入力欄上からのタッチドラッグスクロール補助を行う。
## 3. Android 環境において、動的に生成される Button / OptionButton / LineEdit / SpinBox / CheckBox へ
##    最小タッチ高さを自動適用する（PC環境には影響を与えない）。

const _TouchUiHelper := preload("res://core/scripts/common/touch_ui_helper.gd")
const _EditorUiThemeHelper := preload("res://editor/scripts/editor_ui_theme_helper.gd")
const _DisplayWindowHelper := preload("res://core/scripts/common/display_window_helper.gd")

const SPACER_NODE_NAME := "__VirtualKeyboardSpacer"
const SCROLL_OVERLAY_NODE_NAME := "__TouchScrollButtonsOverlay"
const OPTION_PICKER_DIALOG_NAME := "__TouchOptionPickerDialog"
const SCROLL_STEP_PX := 120.0
const SCROLL_HOLD_DELAY_SEC := 0.28
const SCROLL_HOLD_SPEED_PX_PER_SEC := 560.0
const TOUCH_DRAG_THRESHOLD_PX := 16.0
const TOUCH_OPTION_PICKER_MIN_ITEMS := 8

# テスト用オーバーライド（負値 = DisplayServer.virtual_keyboard_get_height() の実値を使用）
static var _test_virtual_keyboard_height: int = -1

var _host_root: Node = null
var _force_touch_mode: bool = false
var _force_android_mode: bool = false

# 仮想キーボード追跡状態
var _focused_input: Control = null
var _active_spacer_scroll: ScrollContainer = null
var _active_spacer_node: Control = null
var _last_kb_height: int = 0
var _scroll_adjust_queued: bool = false

# タッチスクロールボタン状態: Array[{ "tid": int, "target": Control, "overlay": Control, "up_btn": Button, "down_btn": Button, "hold_dir": int, "hold_time": float }]
var _scroll_button_entries: Array[Dictionary] = []
var _scroll_overlay_root: Control = null
var _attached_targets: Dictionary = {} # instance_id -> true
var _attached_option_buttons: Dictionary = {} # instance_id -> true

# node_added シグナル内での同期的 add_child 再入（Androidクラッシュ要因）を防ぐ遅延装飾キュー
var _pending_enhance_nodes: Array[Node] = []
var _enhance_flush_queued: bool = false

# タッチ環境向けの長い OptionButton 用検索付き一覧ピッカーダイアログ
var _option_picker_dialog: AcceptDialog = null
var _option_picker_search: LineEdit = null
var _option_picker_list: ItemList = null
var _option_picker_target: WeakRef = null
var _option_picker_all_items: Array[Dictionary] = [] # [{ "index": int, "text": String, "disabled": bool }]
var _option_picker_visible_indices: Array[int] = []

# タッチドラッグ補助状態（ボタンや入力欄の上から上下ドラッグして ScrollContainer を滑らかにスクロール）
var _touch_drag_active: bool = false
var _touch_drag_index: int = -1
var _touch_drag_start_pos: Vector2 = Vector2.ZERO
var _touch_drag_last_pos: Vector2 = Vector2.ZERO
var _touch_drag_scrolling: bool = false
var _touch_drag_scroll: ScrollContainer = null
var _touch_drag_orig_control: Control = null


static func set_test_virtual_keyboard_height(height_px: int) -> void:
	_test_virtual_keyboard_height = height_px


static func clear_test_virtual_keyboard_height() -> void:
	_test_virtual_keyboard_height = -1


static func get_effective_virtual_keyboard_height() -> int:
	if _test_virtual_keyboard_height >= 0:
		return _test_virtual_keyboard_height
	if DisplayServer.get_name() == "headless":
		return 0
	if not DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		return 0
	return maxi(0, DisplayServer.virtual_keyboard_get_height())


## 指定ルート（Control または Window）に本コントローラを1つだけ装着して返す。
static func attach_to(host: Node, force_touch: bool = false, force_android: bool = false) -> Node:
	if host == null or not is_instance_valid(host):
		return null
	var existing := host.get_node_or_null("EditorTouchAndKeyboardHelper")
	if existing != null:
		return existing
	var helper := new()
	helper.name = "EditorTouchAndKeyboardHelper"
	helper._host_root = host
	helper._force_touch_mode = force_touch
	helper._force_android_mode = force_android
	host.add_child(helper)
	return helper


func _is_touch_active() -> bool:
	return _force_touch_mode or _TouchUiHelper.is_touch_environment()


func _is_android_active() -> bool:
	return _force_android_mode or _TouchUiHelper.is_android_environment()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if _host_root == null:
		_host_root = get_parent()
	var vp := get_viewport()
	if vp != null and not vp.gui_focus_changed.is_connected(_on_gui_focus_changed):
		vp.gui_focus_changed.connect(_on_gui_focus_changed)
	var tree := get_tree()
	if tree != null and not tree.node_added.is_connected(_on_tree_node_added):
		tree.node_added.connect(_on_tree_node_added)
	if _host_root != null:
		call_deferred("_scan_subtree", _host_root)


func _exit_tree() -> void:
	_clear_keyboard_spacer()
	_pending_enhance_nodes.clear()
	_enhance_flush_queued = false
	if _scroll_overlay_root != null and is_instance_valid(_scroll_overlay_root):
		_scroll_overlay_root.queue_free()
	_scroll_overlay_root = null
	if _option_picker_dialog != null and is_instance_valid(_option_picker_dialog):
		_option_picker_dialog.queue_free()
	_option_picker_dialog = null
	_option_picker_search = null
	_option_picker_list = null
	_option_picker_target = null
	_scroll_button_entries.clear()
	_attached_targets.clear()
	_attached_option_buttons.clear()
	var vp := get_viewport()
	if vp != null and vp.gui_focus_changed.is_connected(_on_gui_focus_changed):
		vp.gui_focus_changed.disconnect(_on_gui_focus_changed)
	var tree := get_tree()
	if tree != null and tree.node_added.is_connected(_on_tree_node_added):
		tree.node_added.disconnect(_on_tree_node_added)


func _ensure_scroll_overlay_root() -> Control:
	if _scroll_overlay_root != null and is_instance_valid(_scroll_overlay_root):
		return _scroll_overlay_root
	if _host_root == null or not is_instance_valid(_host_root) or not _host_root.is_inside_tree():
		return null
	var root_ov := Control.new()
	root_ov.name = SCROLL_OVERLAY_NODE_NAME
	root_ov.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_ov.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ov.z_index = 40
	root_ov.top_level = false
	_host_root.add_child(root_ov)
	_scroll_overlay_root = root_ov
	return _scroll_overlay_root


func _on_tree_node_added(node: Node) -> void:
	if _host_root == null or not is_instance_valid(_host_root):
		return
	if node == null or not is_instance_valid(node) or not (node is Control):
		return
	if node == self or node.name == SPACER_NODE_NAME or node.name == SCROLL_OVERLAY_NODE_NAME:
		return
	# node_added シグナル内（enter_tree 伝播中）に同期 add_child するとクラッシュするため遅延処理する
	_pending_enhance_nodes.append(node)
	if not _enhance_flush_queued:
		_enhance_flush_queued = true
		call_deferred("_flush_pending_enhance_nodes")


func _flush_pending_enhance_nodes() -> void:
	_enhance_flush_queued = false
	if _host_root == null or not is_instance_valid(_host_root) or not _host_root.is_inside_tree():
		_pending_enhance_nodes.clear()
		return
	var batch := _pending_enhance_nodes
	_pending_enhance_nodes = []
	for node: Node in batch:
		if node == null or not is_instance_valid(node) or not node.is_inside_tree():
			continue
		if not _is_descendant_of_host(node):
			continue
		_enhance_node(node)


func _is_descendant_of_host(node: Node) -> bool:
	var cur: Node = node
	while cur != null:
		if cur == _host_root:
			return true
		cur = cur.get_parent()
	return false


func _is_inside_foreign_window_or_popup(node: Node) -> bool:
	var cur: Node = node
	while cur != null and cur != _host_root:
		if cur is PopupMenu or cur is Popup:
			return true
		if cur is Window and cur != _host_root:
			return true
		if cur.name == SCROLL_OVERLAY_NODE_NAME or cur.name == OPTION_PICKER_DIALOG_NAME:
			return true
		cur = cur.get_parent()
	return false


func _scan_subtree(root_node: Node) -> void:
	if root_node == null or not is_instance_valid(root_node) or not root_node.is_inside_tree():
		return
	_enhance_node(root_node)
	for child in root_node.get_children():
		if child != self and child.name != SPACER_NODE_NAME and child.name != SCROLL_OVERLAY_NODE_NAME and child.name != OPTION_PICKER_DIALOG_NAME:
			if child is PopupMenu or child is Popup or (child is Window and child != _host_root):
				continue
			_scan_subtree(child)


func _enhance_node(node: Node) -> void:
	if not (node is Control) or not is_instance_valid(node) or not node.is_inside_tree():
		return
	if _is_inside_foreign_window_or_popup(node):
		return
	var ctrl := node as Control

	# Android 環境: タッチしやすい最小高さを自動適用（既存より大きいサイズは維持）
	if _is_android_active():
		_apply_android_min_size(ctrl)

	# タッチ環境: ScrollContainer / ItemList のタッチドラッグ調整＆▲▼スクロールボタン装着、
	# および項目数が多い OptionButton のタッチ向け一覧ピッカー対応
	if _is_touch_active():
		if ctrl is ScrollContainer:
			var sc := ctrl as ScrollContainer
			sc.scroll_deadzone = maxi(sc.scroll_deadzone, _TouchUiHelper.TOUCH_SCROLL_DEADZONE)
			sc.follow_focus = true
			_attach_scroll_buttons_to(sc)
		elif ctrl is ItemList:
			_attach_scroll_buttons_to(ctrl)
		elif ctrl is OptionButton:
			_attach_touch_option_picker_to(ctrl as OptionButton)


func _apply_android_min_size(ctrl: Control) -> void:
	var min_h := _EditorUiThemeHelper.ANDROID_MIN_CONTROL_HEIGHT
	if ctrl is Button or ctrl is OptionButton or ctrl is LineEdit or ctrl is SpinBox or ctrl is CheckBox or ctrl is CheckButton:
		if ctrl.name == "TouchScrollUpBtn" or ctrl.name == "TouchScrollDownBtn":
			return
		var cur := ctrl.custom_minimum_size
		if cur.y < min_h:
			ctrl.custom_minimum_size = Vector2(cur.x, min_h)
		if ctrl is SpinBox:
			var le := (ctrl as SpinBox).get_line_edit()
			if le != null and le.custom_minimum_size.y < min_h:
				le.custom_minimum_size = Vector2(le.custom_minimum_size.x, min_h)


# ============================================================================
# 1. 仮想キーボード表示時の自動スクロール + 一時スペーサー管理
# ============================================================================

func _is_text_input_control(ctrl: Control) -> bool:
	if ctrl == null or not is_instance_valid(ctrl):
		return false
	if ctrl is LineEdit:
		return (ctrl as LineEdit).editable
	if ctrl is TextEdit:
		return (ctrl as TextEdit).editable
	return false


func _on_gui_focus_changed(control: Control) -> void:
	if control != null and _is_descendant_of_host(control) and _is_text_input_control(control):
		_focused_input = control
		_request_keyboard_scroll_update()
	else:
		_focused_input = null
		if get_effective_virtual_keyboard_height() <= 0:
			_clear_keyboard_spacer()


func _request_keyboard_scroll_update() -> void:
	if _scroll_adjust_queued:
		return
	_scroll_adjust_queued = true
	call_deferred("_apply_keyboard_scroll_now")


func _apply_keyboard_scroll_now() -> void:
	_scroll_adjust_queued = false
	var kb_h := get_effective_virtual_keyboard_height()
	if kb_h <= 0 or _focused_input == null or not is_instance_valid(_focused_input) or not _focused_input.has_focus():
		if kb_h <= 0:
			_clear_keyboard_spacer()
		return

	var sc := _find_enclosing_scroll_container(_focused_input)
	if sc == null or not is_instance_valid(sc):
		return

	var vp := get_viewport()
	if vp == null:
		return
	var vp_rect := vp.get_visible_rect()
	var win_size := Vector2(vp.get_window().size) if vp.get_window() != null else vp_rect.size
	var scale_y := vp_rect.size.y / maxf(1.0, win_size.y)
	var kb_h_logical := float(kb_h) * scale_y
	var visible_bottom := maxf(120.0, vp_rect.size.y - kb_h_logical)
	var desired_center_y := visible_bottom * 0.45

	# スクロール最下部付近でも画面中央付近まで持ち上げられるように一時スペーサーを挿入
	_ensure_keyboard_spacer(sc, kb_h_logical + visible_bottom * 0.45)

	# スペーサー反映後にスクロール位置を計算・適用
	call_deferred("_scroll_focused_input_to_visible_center", sc, _focused_input, desired_center_y, visible_bottom)


func _scroll_focused_input_to_visible_center(
		sc: ScrollContainer,
		input_ctrl: Control,
		desired_center_y: float,
		visible_bottom: float) -> void:
	if sc == null or not is_instance_valid(sc) or input_ctrl == null or not is_instance_valid(input_ctrl):
		return
	if get_effective_virtual_keyboard_height() <= 0:
		return
	var input_rect := input_ctrl.get_global_rect()
	var sc_rect := sc.get_global_rect()
	var input_center_y := input_rect.position.y + input_rect.size.y * 0.5
	var target_y := clampf(desired_center_y, sc_rect.position.y + 40.0, minf(sc_rect.end.y - 40.0, visible_bottom - 36.0))
	var delta_y := input_center_y - target_y
	if absf(delta_y) > 4.0:
		var vbar := sc.get_v_scroll_bar()
		var max_scroll := maxf(0.0, (vbar.max_value - vbar.page) if vbar != null else 99999.0)
		var next_scroll := clampi(int(round(float(sc.scroll_vertical) + delta_y)), 0, int(ceil(max_scroll)))
		sc.scroll_vertical = next_scroll


func _find_enclosing_scroll_container(ctrl: Control) -> ScrollContainer:
	var cur: Node = ctrl.get_parent()
	while cur != null and cur != _host_root.get_parent():
		if cur is ScrollContainer:
			var sc := cur as ScrollContainer
			if sc.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
				return sc
		cur = cur.get_parent()
	return null


func _ensure_keyboard_spacer(sc: ScrollContainer, spacer_height: float) -> void:
	if _active_spacer_scroll != null and _active_spacer_scroll != sc:
		_clear_keyboard_spacer()
	var content := _find_scroll_content_box(sc)
	if content == null:
		return
	if _active_spacer_node == null or not is_instance_valid(_active_spacer_node):
		var sp := Control.new()
		sp.name = SPACER_NODE_NAME
		sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		content.add_child(sp)
		_active_spacer_node = sp
		_active_spacer_scroll = sc
	elif _active_spacer_node.get_parent() == content:
		content.move_child(_active_spacer_node, content.get_child_count() - 1)
	_active_spacer_node.custom_minimum_size = Vector2(0.0, maxf(0.0, spacer_height))


func _find_scroll_content_box(sc: ScrollContainer) -> Control:
	for child in sc.get_children():
		if child is VBoxContainer or child is BoxContainer:
			return child as Control
	for child in sc.get_children():
		if child is Control and child.name != SCROLL_OVERLAY_NODE_NAME:
			for grand in child.get_children():
				if grand is VBoxContainer:
					return grand as Control
	return null


func _clear_keyboard_spacer() -> void:
	if _active_spacer_node != null and is_instance_valid(_active_spacer_node):
		_active_spacer_node.queue_free()
	_active_spacer_node = null
	_active_spacer_scroll = null


# ============================================================================
# 2. タッチ用 上下スクロールボタン (▲ / ▼) & 長押し連続スクロール
# ============================================================================

func _attach_scroll_buttons_to(target: Control) -> void:
	if target == null or not is_instance_valid(target):
		return
	var tid := target.get_instance_id()
	if _attached_targets.has(tid):
		return
	# 縦スクロール無効の ScrollContainer はスキップ
	if target is ScrollContainer and (target as ScrollContainer).vertical_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED:
		return
	var root_ov := _ensure_scroll_overlay_root()
	if root_ov == null:
		return
	_attached_targets[tid] = true

	var overlay := Control.new()
	overlay.name = "ScrollBtnBox_%d" % tid
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.visible = false
	root_ov.add_child(overlay)

	var btn_w := float(_TouchUiHelper.TOUCH_SCROLL_BUTTON_WIDTH)
	var btn_h := float(_TouchUiHelper.TOUCH_SCROLL_BUTTON_HEIGHT)
	var bar_offset := float(_TouchUiHelper.TOUCH_SCROLLBAR_THICKNESS) + 4.0

	var up_btn := _create_scroll_arrow_button("TouchScrollUpBtn", "▲", Vector2(btn_w, btn_h))
	up_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	up_btn.offset_left = -(bar_offset + btn_w)
	up_btn.offset_right = -bar_offset
	up_btn.offset_top = 4.0
	up_btn.offset_bottom = 4.0 + btn_h
	overlay.add_child(up_btn)

	var down_btn := _create_scroll_arrow_button("TouchScrollDownBtn", "▼", Vector2(btn_w, btn_h))
	down_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	down_btn.offset_left = -(bar_offset + btn_w)
	down_btn.offset_right = -bar_offset
	down_btn.offset_top = -(4.0 + btn_h)
	down_btn.offset_bottom = -4.0
	overlay.add_child(down_btn)

	var entry := {
		"tid": tid,
		"target": target,
		"overlay": overlay,
		"up_btn": up_btn,
		"down_btn": down_btn,
		"hold_dir": 0,
		"hold_time": 0.0,
	}
	_scroll_button_entries.append(entry)
	var target_ref: WeakRef = weakref(target)

	up_btn.button_down.connect(func() -> void:
		var t := target_ref.get_ref() as Control
		if t == null or not is_instance_valid(t):
			entry["hold_dir"] = 0
			return
		entry["hold_dir"] = -1
		entry["hold_time"] = 0.0
		_step_target_scroll(t, -SCROLL_STEP_PX)
	)
	up_btn.button_up.connect(func() -> void:
		if int(entry["hold_dir"]) == -1:
			entry["hold_dir"] = 0
	)
	down_btn.button_down.connect(func() -> void:
		var t := target_ref.get_ref() as Control
		if t == null or not is_instance_valid(t):
			entry["hold_dir"] = 0
			return
		entry["hold_dir"] = 1
		entry["hold_time"] = 0.0
		_step_target_scroll(t, SCROLL_STEP_PX)
	)
	down_btn.button_up.connect(func() -> void:
		if int(entry["hold_dir"]) == 1:
			entry["hold_dir"] = 0
	)


func _create_scroll_arrow_button(btn_name: String, label_text: String, btn_size: Vector2) -> Button:
	var btn := Button.new()
	btn.name = btn_name
	btn.text = label_text
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = btn_size
	btn.add_theme_font_size_override("font_size", 14)
	var st_n := _EditorUiThemeHelper._make_control_box(Color(0.12, 0.17, 0.26, 0.42), Color(0.46, 0.64, 0.88, 0.58), 2.0, 2.0, 6)
	var st_p := _EditorUiThemeHelper._make_control_box(Color(0.22, 0.42, 0.66, 0.88), Color(0.70, 0.86, 1.0, 0.96), 2.0, 2.0, 6)
	var st_d := _EditorUiThemeHelper._make_control_box(Color(0.10, 0.14, 0.20, 0.16), Color(0.30, 0.40, 0.54, 0.22), 2.0, 2.0, 6)
	btn.add_theme_stylebox_override("normal", st_n)
	btn.add_theme_stylebox_override("hover", st_p)
	btn.add_theme_stylebox_override("pressed", st_p)
	btn.add_theme_stylebox_override("disabled", st_d)
	btn.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0, 0.80))
	btn.add_theme_color_override("font_disabled_color", Color(0.65, 0.72, 0.82, 0.28))
	return btn


func _get_target_vscrollbar(target: Control) -> VScrollBar:
	if target is ScrollContainer:
		return (target as ScrollContainer).get_v_scroll_bar()
	if target is ItemList:
		return (target as ItemList).get_v_scroll_bar()
	return null


func _step_target_scroll(target: Control, delta_px: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	var vbar := _get_target_vscrollbar(target)
	if vbar == null:
		return
	var max_v := maxf(0.0, vbar.max_value - vbar.page)
	var next_v := clampf(vbar.value + delta_px, vbar.min_value, max_v)
	vbar.value = next_v
	if target is ScrollContainer:
		(target as ScrollContainer).scroll_vertical = int(round(next_v))


# ============================================================================
# 3. フレーム更新（仮想キーボード監視 + 長押しスクロール + ▲▼ボタン表示制御）
# ============================================================================

func _process(delta: float) -> void:
	# 仮想キーボード高さ変化を監視
	var kb_h := get_effective_virtual_keyboard_height()
	if kb_h != _last_kb_height:
		_last_kb_height = kb_h
		if kb_h > 0:
			var vp := get_viewport()
			if vp != null:
				var fo := vp.gui_get_focus_owner()
				if fo != null and _is_descendant_of_host(fo) and _is_text_input_control(fo):
					_focused_input = fo
			_request_keyboard_scroll_update()
		else:
			_clear_keyboard_spacer()

	if _scroll_button_entries.is_empty():
		return

	# スクロールボタンの可視状態更新 & 位置同期 & 長押し連続スクロール
	if _scroll_overlay_root != null and is_instance_valid(_scroll_overlay_root) and _host_root != null and is_instance_valid(_host_root) and _host_root.is_inside_tree():
		if _scroll_overlay_root.get_parent() == _host_root and _scroll_overlay_root.get_index() != _host_root.get_child_count() - 1:
			_host_root.move_child(_scroll_overlay_root, _host_root.get_child_count() - 1)
	var alive: Array[Dictionary] = []
	for entry: Dictionary in _scroll_button_entries:
		var raw_target: Variant = entry.get("target")
		var raw_overlay: Variant = entry.get("overlay")
		var tid := int(entry.get("tid", 0))
		if not is_instance_valid(raw_target):
			if tid != 0:
				_attached_targets.erase(tid)
			if is_instance_valid(raw_overlay):
				(raw_overlay as Node).queue_free()
			continue
		var target := raw_target as Control
		if target == null or not target.is_inside_tree():
			if tid != 0:
				_attached_targets.erase(tid)
			if is_instance_valid(raw_overlay):
				(raw_overlay as Node).queue_free()
			continue
		if not is_instance_valid(raw_overlay):
			if tid != 0:
				_attached_targets.erase(tid)
			continue
		var overlay := raw_overlay as Control
		if overlay == null:
			if tid != 0:
				_attached_targets.erase(tid)
			continue
		alive.append(entry)

		var vbar := _get_target_vscrollbar(target)
		var can_scroll := false
		if vbar != null and target.is_visible_in_tree():
			can_scroll = (vbar.max_value - vbar.page) > 4.0 and target.size.y >= 160.0 and target.size.x >= 180.0
		overlay.visible = can_scroll

		if not can_scroll:
			entry["hold_dir"] = 0
			continue

		var rect := target.get_global_rect()
		overlay.global_position = rect.position
		overlay.size = rect.size

		var raw_up: Variant = entry.get("up_btn")
		var raw_down: Variant = entry.get("down_btn")
		var up_btn := raw_up as Button if is_instance_valid(raw_up) else null
		var down_btn := raw_down as Button if is_instance_valid(raw_down) else null
		if up_btn != null:
			up_btn.disabled = (vbar.value <= vbar.min_value + 1.0)
		if down_btn != null:
			down_btn.disabled = (vbar.value >= (vbar.max_value - vbar.page) - 1.0)

		var dir := int(entry["hold_dir"])
		if dir != 0:
			var t := float(entry["hold_time"]) + delta
			entry["hold_time"] = t
			if t >= SCROLL_HOLD_DELAY_SEC:
				_step_target_scroll(target, float(dir) * SCROLL_HOLD_SPEED_PX_PER_SEC * delta)
	_scroll_button_entries = alive


# ============================================================================
# 4. タッチドラッグスクロール補助（ボタン・入力欄上からの誤反応防止）
# ============================================================================

func _reset_touch_drag() -> void:
	_touch_drag_active = false
	_touch_drag_index = -1
	_touch_drag_scrolling = false
	_touch_drag_scroll = null
	_touch_drag_orig_control = null


func _has_visible_popup_or_child_window() -> bool:
	if _option_picker_dialog != null and is_instance_valid(_option_picker_dialog) and _option_picker_dialog.visible:
		return true
	var vp := get_viewport()
	if vp != null:
		for sub: Window in vp.get_embedded_subwindows():
			if sub != null and is_instance_valid(sub) and sub != _host_root and sub.visible:
				return true
	return false


func _input(event: InputEvent) -> void:
	if not _is_touch_active() or _host_root == null or not is_instance_valid(_host_root) or not _host_root.is_inside_tree():
		return
	if _host_root is CanvasItem and not (_host_root as CanvasItem).is_visible_in_tree():
		return
	if _host_root is Window and not (_host_root as Window).visible:
		return
	var vp := get_viewport()
	if vp == null:
		return
	# PopupMenu やダイアログが表示されている間は背後のタッチドラッグ補助を一切介入させない
	if _has_visible_popup_or_child_window():
		if _touch_drag_active:
			_reset_touch_drag()
		return

	if event is InputEventScreenTouch:
		var te := event as InputEventScreenTouch
		if te.pressed:
			if not _touch_drag_active:
				var hovered := vp.gui_get_hovered_control()
				if hovered != null and (not _is_descendant_of_host(hovered) or _is_inside_foreign_window_or_popup(hovered)):
					return
				var sc := _find_scroll_container_at_point(te.position)
				if sc != null:
					_touch_drag_active = true
					_touch_drag_index = te.index
					_touch_drag_start_pos = te.position
					_touch_drag_last_pos = te.position
					_touch_drag_scrolling = false
					_touch_drag_scroll = sc
					_touch_drag_orig_control = hovered
		elif _touch_drag_active and te.index == _touch_drag_index:
			var was_scrolling := _touch_drag_scrolling
			_reset_touch_drag()
			if was_scrolling:
				# ドラッグスクロール完了時のリリースで背後のボタンが誤発火するのを抑止
				vp.set_input_as_handled()

	elif event is InputEventScreenDrag and _touch_drag_active:
		var de := event as InputEventScreenDrag
		if de.index != _touch_drag_index:
			return
		if _touch_drag_scroll == null or not is_instance_valid(_touch_drag_scroll):
			_reset_touch_drag()
			return
		var total_delta := de.position - _touch_drag_start_pos
		if not _touch_drag_scrolling:
			if absf(total_delta.y) >= TOUCH_DRAG_THRESHOLD_PX and absf(total_delta.y) >= absf(total_delta.x) * 1.1:
				_touch_drag_scrolling = true
				# 押し込み中だったボタンのフォーカス／押下状態を解除して誤操作を防ぐ
				if is_instance_valid(_touch_drag_orig_control) and _touch_drag_orig_control is BaseButton:
					(_touch_drag_orig_control as BaseButton).release_focus()
		if _touch_drag_scrolling:
			var step_y := _touch_drag_last_pos.y - de.position.y
			_step_target_scroll(_touch_drag_scroll, step_y)
			_touch_drag_last_pos = de.position
			vp.set_input_as_handled()
		else:
			_touch_drag_last_pos = de.position


func _find_scroll_container_at_point(screen_pos: Vector2) -> ScrollContainer:
	var best: ScrollContainer = null
	var best_area := INF
	for entry: Dictionary in _scroll_button_entries:
		var raw_target: Variant = entry.get("target")
		if not is_instance_valid(raw_target):
			continue
		var target := raw_target as Control
		if not (target is ScrollContainer) or not target.is_inside_tree():
			continue
		var sc := target as ScrollContainer
		if not sc.is_visible_in_tree():
			continue
		var vbar := sc.get_v_scroll_bar()
		if vbar == null or (vbar.max_value - vbar.page) <= 4.0:
			continue
		var rect := sc.get_global_rect()
		if rect.has_point(screen_pos):
			# スクロールバー自体や▲▼ボタン上の操作はネイティブ処理へ譲る
			if screen_pos.x >= rect.end.x - float(_TouchUiHelper.TOUCH_SCROLLBAR_THICKNESS + _TouchUiHelper.TOUCH_SCROLL_BUTTON_WIDTH + 10):
				continue
			var area := rect.size.x * rect.size.y
			if area < best_area:
				best_area = area
				best = sc
	return best


# ============================================================================
# 5. タッチ環境向け 長い OptionButton の検索付き一覧ピッカー
#    （Android版 PopupMenu で上部スクロール後に下部へ戻る現象を根本回避）
# ============================================================================

func _attach_touch_option_picker_to(opt: OptionButton) -> void:
	if opt == null or not is_instance_valid(opt):
		return
	var oid := opt.get_instance_id()
	if _attached_option_buttons.has(oid):
		return
	var popup := opt.get_popup()
	if popup == null:
		return
	_attached_option_buttons[oid] = true
	var opt_ref: WeakRef = weakref(opt)
	popup.about_to_popup.connect(func() -> void:
		_on_option_popup_about_to_show(opt_ref)
	)
	opt.tree_exiting.connect(func() -> void:
		_attached_option_buttons.erase(oid)
	)


func _on_option_popup_about_to_show(opt_ref: WeakRef) -> void:
	if not _is_touch_active():
		return
	var opt := opt_ref.get_ref() as OptionButton
	if opt == null or not is_instance_valid(opt) or not opt.is_inside_tree():
		return
	if opt.item_count < TOUCH_OPTION_PICKER_MIN_ITEMS:
		return
	var popup := opt.get_popup()
	if popup != null and is_instance_valid(popup):
		popup.visible = false
		popup.call_deferred("hide")
	call_deferred("_open_touch_option_picker", opt_ref)


func _ensure_option_picker_dialog() -> AcceptDialog:
	if _option_picker_dialog != null and is_instance_valid(_option_picker_dialog):
		return _option_picker_dialog
	if _host_root == null or not is_instance_valid(_host_root) or not _host_root.is_inside_tree():
		return null
	var dlg := AcceptDialog.new()
	dlg.name = OPTION_PICKER_DIALOG_NAME
	dlg.title = "項目を選択"
	dlg.ok_button_text = "決定"
	dlg.wrap_controls = false
	dlg.min_size = Vector2i(360, 320)
	_EditorUiThemeHelper.apply_editor_theme(dlg, _is_android_active())

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 8)
	dlg.add_child(vb)

	_option_picker_search = LineEdit.new()
	_option_picker_search.placeholder_text = "キーワードで絞り込み..."
	_option_picker_search.clear_button_enabled = true
	_option_picker_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_option_picker_search.text_changed.connect(_rebuild_option_picker_list)
	vb.add_child(_option_picker_search)

	_option_picker_list = ItemList.new()
	_option_picker_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_option_picker_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_option_picker_list.allow_reselect = true
	_option_picker_list.item_activated.connect(func(_idx: int) -> void:
		_confirm_option_picker_selection()
		if _option_picker_dialog != null and is_instance_valid(_option_picker_dialog):
			_option_picker_dialog.hide()
	)
	vb.add_child(_option_picker_list)

	dlg.confirmed.connect(_confirm_option_picker_selection)
	_host_root.add_child(dlg)
	_option_picker_dialog = dlg
	return _option_picker_dialog


func _open_touch_option_picker(opt_ref: WeakRef) -> void:
	var opt := opt_ref.get_ref() as OptionButton
	if opt == null or not is_instance_valid(opt) or not opt.is_inside_tree():
		return
	var dlg := _ensure_option_picker_dialog()
	if dlg == null:
		return
	_option_picker_target = opt_ref
	_option_picker_all_items.clear()
	for i in range(opt.item_count):
		if opt.is_item_separator(i):
			continue
		_option_picker_all_items.append({
			"index": i,
			"text": opt.get_item_text(i),
			"disabled": opt.is_item_disabled(i),
		})
	if _option_picker_search != null:
		_option_picker_search.text = ""
	_rebuild_option_picker_list("")
	_DisplayWindowHelper.popup_dialog_responsive(dlg, 0.82, Vector2i(560, 440))


func _rebuild_option_picker_list(filter_text: String) -> void:
	if _option_picker_list == null or not is_instance_valid(_option_picker_list):
		return
	_option_picker_list.clear()
	_option_picker_visible_indices.clear()
	var q := filter_text.strip_edges().to_lower()
	var opt := _option_picker_target.get_ref() as OptionButton if _option_picker_target != null else null
	var cur_sel := opt.selected if (opt != null and is_instance_valid(opt)) else -1
	var select_row := -1
	for item: Dictionary in _option_picker_all_items:
		var txt := str(item["text"])
		if not q.is_empty() and txt.to_lower().find(q) < 0:
			continue
		var orig_idx := int(item["index"])
		var row := _option_picker_list.add_item(txt)
		if bool(item["disabled"]):
			_option_picker_list.set_item_disabled(row, true)
		_option_picker_visible_indices.append(orig_idx)
		if orig_idx == cur_sel:
			select_row = row
	if select_row >= 0:
		_option_picker_list.select(select_row)
		_option_picker_list.ensure_current_is_visible()


func _confirm_option_picker_selection() -> void:
	if _option_picker_list == null or not is_instance_valid(_option_picker_list):
		return
	var opt := _option_picker_target.get_ref() as OptionButton if _option_picker_target != null else null
	if opt == null or not is_instance_valid(opt):
		return
	var selected := _option_picker_list.get_selected_items()
	if selected.is_empty():
		return
	var row := selected[0]
	if row < 0 or row >= _option_picker_visible_indices.size():
		return
	var orig_idx := _option_picker_visible_indices[row]
	if orig_idx < 0 or orig_idx >= opt.item_count or opt.is_item_disabled(orig_idx):
		return
	opt.select(orig_idx)
	opt.item_selected.emit(orig_idx)
