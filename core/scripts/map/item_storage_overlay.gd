extends Control
class_name ItemStorageOverlay

## マップ上で開くアイテム倉庫画面（通常アイテム・通常装備・錬成装備の預け入れ / 引き出し）。
## イベントコマンド「アイテム倉庫の実行」から呼び出され、MapShopScene と統一された
## 3段階フォーカス遷移（COMMAND / LIST / DETAIL）とページ分け・36x36アイコン表示・専用システムSEを備える。

signal storage_closed()

enum StorageTab {
	DEPOSIT = 0,
	WITHDRAW = 1,
}

enum StorageFocusPhase {
	COMMAND = 0,
	LIST = 1,
	DETAIL = 2,
}

const _PagedSkillItemListView := preload("res://core/scripts/common/paged_skill_item_list_view.gd")

const STORAGE_LIST_COLUMNS := 1
const STORAGE_LIST_ROWS_PER_PAGE := 9

var _session: MapRuntimeSession = null
var _storage_name: String = "アイテム倉庫"
var _allow_deposit: bool = true
var _allow_withdraw: bool = true
var _allow_items: bool = true
var _allow_equipments: bool = true
var _allow_forged_equipments: bool = true

var _current_tab: int = StorageTab.DEPOSIT
var _focus_phase: int = StorageFocusPhase.COMMAND
var _selected_index: int = -1
var _quantity: int = 1
var _last_input_was_pointer: bool = false
var _suppress_cursor_se: bool = false
var _last_focused_ctrl: Control = null

var _title_label: Label = null
var _summary_label: Label = null
var _feedback_label: Label = null
var _deposit_tab_btn: Button = null
var _withdraw_tab_btn: Button = null
var _close_btn: Button = null
var _list_header_label: Label = null
var _list_view: _PagedSkillItemListView = null
var _detail_box: VBoxContainer = null

var _detail_current_entry: Dictionary = {}
var _detail_max_qty: int = 0
var _detail_qty_label: Label = null
var _detail_qty_buttons: Array[Button] = []
var _detail_exec_btn: Button = null


func _init() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	if _title_label == null:
		_build_ui()
	preload("res://core/scripts/common/touch_ui_helper.gd").apply_scrollbar_theme(self)
	preload("res://core/scripts/common/system_se_ui_helper.gd").attach_to_scene(self)


func open_storage(session: MapRuntimeSession, config: Dictionary = {}) -> void:
	if _title_label == null:
		_build_ui()
	_session = session
	_storage_name = str(config.get("storage_name", "アイテム倉庫")).strip_edges()
	if _storage_name.is_empty():
		_storage_name = "アイテム倉庫"
	_allow_deposit = bool(config.get("allow_deposit", true))
	_allow_withdraw = bool(config.get("allow_withdraw", true))
	_allow_items = bool(config.get("allow_items", true))
	_allow_equipments = bool(config.get("allow_equipments", true))
	_allow_forged_equipments = bool(config.get("allow_forged_equipments", true))

	if _allow_deposit:
		_current_tab = StorageTab.DEPOSIT
	elif _allow_withdraw:
		_current_tab = StorageTab.WITHDRAW
	else:
		_current_tab = StorageTab.DEPOSIT

	_focus_phase = StorageFocusPhase.COMMAND
	var init_entries := _get_current_entries()
	_selected_index = 0 if not init_entries.is_empty() else -1
	_quantity = 1
	_last_input_was_pointer = false
	_last_focused_ctrl = null
	if _list_view != null:
		_list_view.set_icon_set_database(_session.icon_set_db if _session != null else null)
		_list_view.reset_navigation()
	visible = true
	_set_feedback("アイテム倉庫を開きました。コマンドを選んでください（キャンセルキーで閉じます）。", false)
	_refresh_all(true)
	var init_btn: Button = _deposit_tab_btn if _allow_deposit else (_withdraw_tab_btn if _allow_withdraw else _close_btn)
	_focus_command_phase(init_btn, true)


func close_storage() -> void:
	visible = false
	_focus_phase = StorageFocusPhase.COMMAND
	storage_closed.emit()


func get_focus_phase() -> int:
	return _focus_phase


func get_list_view() -> _PagedSkillItemListView:
	return _list_view


func get_detail_quantity_buttons() -> Array[Button]:
	return _detail_qty_buttons


func get_detail_exec_button() -> Button:
	return _detail_exec_btn


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton or event is InputEventMouseMotion or event is InputEventScreenTouch or event is InputEventScreenDrag:
		_last_input_was_pointer = true
	elif event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion:
		if event is InputEventKey and not (event as InputEventKey).pressed:
			return
		if event is InputEventJoypadButton and not (event as InputEventJoypadButton).pressed:
			return
		_last_input_was_pointer = false


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return

	if GameOptionsManager.is_cancel_pressed_event(event, false):
		_handle_cancel()
		var vp := get_viewport()
		if vp != null:
			vp.set_input_as_handled()
		return

	var vp2 := get_viewport()
	var focus_owner := vp2.gui_get_focus_owner() if vp2 != null else null
	if _focus_phase == StorageFocusPhase.LIST and _list_view != null:
		if _list_view.is_focus_inside(focus_owner):
			if _list_view.is_slot_button_focused(focus_owner) and (event.is_action_pressed(&"ui_left") or event.is_action_pressed(&"ui_right")):
				if vp2 != null:
					vp2.set_input_as_handled()
				return
			if _list_view.handle_grid_navigation_input(event, false):
				_lock_list_view_focus_neighbors()
				_apply_phase_focus_modes()
				if vp2 != null:
					vp2.set_input_as_handled()
				return


func _sync_focus_phase_from_owner() -> void:
	var vp := get_viewport()
	if vp == null:
		return
	var owner_ctrl := vp.gui_get_focus_owner()
	if owner_ctrl == null:
		return
	var detected_phase := _focus_phase
	if owner_ctrl == _deposit_tab_btn or owner_ctrl == _withdraw_tab_btn or owner_ctrl == _close_btn:
		detected_phase = StorageFocusPhase.COMMAND
	elif _list_view != null and _list_view.is_focus_inside(owner_ctrl):
		detected_phase = StorageFocusPhase.LIST
	elif owner_ctrl == _detail_exec_btn or _detail_qty_buttons.has(owner_ctrl):
		detected_phase = StorageFocusPhase.DETAIL
	if detected_phase != _focus_phase:
		_focus_phase = detected_phase
		_apply_phase_focus_modes()


func _handle_cancel() -> void:
	_sync_focus_phase_from_owner()
	_play_storage_se(AudioManager.SYSTEM_SE_KIND_CANCEL)
	match _focus_phase:
		StorageFocusPhase.DETAIL:
			_focus_list_phase(true)
		StorageFocusPhase.LIST:
			var target_btn := _withdraw_tab_btn if (_current_tab == StorageTab.WITHDRAW and _allow_withdraw) else _deposit_tab_btn
			_focus_command_phase(target_btn, true)
		_:
			close_storage()


func _apply_phase_focus_modes() -> void:
	var cmd_mode: Control.FocusMode = Control.FOCUS_ALL if _focus_phase == StorageFocusPhase.COMMAND else Control.FOCUS_CLICK
	for b: Button in [_deposit_tab_btn, _withdraw_tab_btn, _close_btn]:
		if b != null and is_instance_valid(b):
			b.focus_mode = Control.FOCUS_NONE if b.disabled else cmd_mode

	var list_mode: Control.FocusMode = Control.FOCUS_ALL if _focus_phase == StorageFocusPhase.LIST else Control.FOCUS_CLICK
	if _list_view != null:
		var page_count := _list_view.get_current_page_entry_count()
		for i in range(_list_view.slot_buttons.size()):
			var sb := _list_view.slot_buttons[i]
			if sb != null and is_instance_valid(sb):
				sb.focus_mode = list_mode if (i < page_count and not sb.disabled) else Control.FOCUS_NONE
		for nav_b: Button in [_list_view.prev_btn, _list_view.next_btn]:
			if nav_b != null and is_instance_valid(nav_b):
				nav_b.focus_mode = Control.FOCUS_NONE if (not nav_b.visible or nav_b.disabled) else list_mode

	var detail_mode: Control.FocusMode = Control.FOCUS_ALL if _focus_phase == StorageFocusPhase.DETAIL else Control.FOCUS_CLICK
	for qb: Button in _detail_qty_buttons:
		if qb != null and is_instance_valid(qb):
			qb.focus_mode = Control.FOCUS_NONE if qb.disabled else detail_mode
	if _detail_exec_btn != null and is_instance_valid(_detail_exec_btn):
		_detail_exec_btn.focus_mode = Control.FOCUS_NONE if _detail_exec_btn.disabled else detail_mode


func _lock_list_view_focus_neighbors() -> void:
	if _list_view == null:
		return
	var page_count := _list_view.get_current_page_entry_count()
	var has_nav := (
		(_list_view.prev_btn != null and _list_view.prev_btn.visible and not _list_view.prev_btn.disabled)
		or (_list_view.next_btn != null and _list_view.next_btn.visible and not _list_view.next_btn.disabled)
	)
	for i in range(mini(page_count, _list_view.slot_buttons.size())):
		var btn := _list_view.slot_buttons[i]
		if btn == null or not is_instance_valid(btn):
			continue
		btn.focus_neighbor_left = btn.get_path_to(btn)
		btn.focus_neighbor_right = btn.get_path_to(btn)
		if i == 0:
			btn.focus_neighbor_top = btn.get_path_to(btn)
		if i == page_count - 1 and not has_nav:
			btn.focus_neighbor_bottom = btn.get_path_to(btn)


func _play_storage_se(kind: String) -> void:
	var sys_db: GameSystemDatabase = _session.system_db if (_session != null and _session.system_db != null) else null
	var se_db: AudioDatabase = _session.se_db if (_session != null and _session.se_db != null) else null
	match kind:
		AudioManager.SYSTEM_SE_KIND_CURSOR:
			AudioManager.play_system_cursor(sys_db, se_db)
		AudioManager.SYSTEM_SE_KIND_OK:
			AudioManager.play_system_ok(sys_db, se_db)
		AudioManager.SYSTEM_SE_KIND_CANCEL:
			AudioManager.play_system_cancel(sys_db, se_db)
		AudioManager.SYSTEM_SE_KIND_BUZZER:
			AudioManager.play_system_buzzer(sys_db, se_db)
		AudioManager.SYSTEM_SE_KIND_SHOP:
			AudioManager.play_system_shop(sys_db, se_db)


func _bind_storage_button_se(btn: Button, on_focus_callback: Callable = Callable()) -> void:
	if btn == null:
		return
	btn.set_meta(&"system_se_kind", "none")
	btn.set_meta(&"system_cursor_se", false)
	btn.focus_entered.connect(func() -> void:
		var prev := _last_focused_ctrl
		_last_focused_ctrl = btn
		if not _suppress_cursor_se and not _last_input_was_pointer and prev != null and is_instance_valid(prev) and prev != btn:
			_play_storage_se(AudioManager.SYSTEM_SE_KIND_CURSOR)
		if on_focus_callback.is_valid():
			on_focus_callback.call()
	)


func _focus_command_phase(target_btn: Button = null, suppress_cursor: bool = false) -> void:
	_focus_phase = StorageFocusPhase.COMMAND
	var btn := target_btn
	if btn == null or btn.disabled or not btn.visible:
		if _allow_deposit and _deposit_tab_btn != null and not _deposit_tab_btn.disabled:
			btn = _deposit_tab_btn
		elif _allow_withdraw and _withdraw_tab_btn != null and not _withdraw_tab_btn.disabled:
			btn = _withdraw_tab_btn
		else:
			btn = _close_btn
	_update_command_focus_neighbors()
	_apply_phase_focus_modes()
	if btn != null and is_instance_valid(btn) and not btn.disabled and btn.is_inside_tree():
		_suppress_cursor_se = suppress_cursor
		btn.grab_focus()
		_last_focused_ctrl = btn
		_suppress_cursor_se = false


func _focus_list_phase(suppress_cursor: bool = false) -> bool:
	var entries := _get_current_entries()
	if entries.is_empty() or _list_view == null:
		_set_feedback("（預けられる手持ち品がありません）" if _current_tab == StorageTab.DEPOSIT else "（倉庫に預けられている品がありません）", false)
		var fallback := _withdraw_tab_btn if (_current_tab == StorageTab.WITHDRAW and _allow_withdraw) else _deposit_tab_btn
		_focus_command_phase(fallback, true)
		return false
	_focus_phase = StorageFocusPhase.LIST
	_lock_list_view_focus_neighbors()
	_apply_phase_focus_modes()
	_suppress_cursor_se = suppress_cursor
	var ok := _list_view.focus_first_or_current_slot()
	if ok:
		var slot := _list_view.get_cursor_slot()
		if slot >= 0 and slot < _list_view.slot_buttons.size():
			_last_focused_ctrl = _list_view.slot_buttons[slot]
	_suppress_cursor_se = false
	return ok


func _focus_detail_phase(suppress_cursor: bool = false) -> bool:
	var target: Button = null
	if _detail_exec_btn != null and is_instance_valid(_detail_exec_btn) and not _detail_exec_btn.disabled:
		target = _detail_exec_btn
	else:
		for qb: Button in _detail_qty_buttons:
			if qb != null and is_instance_valid(qb) and not qb.disabled:
				target = qb
				break
	if target == null:
		_play_storage_se(AudioManager.SYSTEM_SE_KIND_BUZZER)
		var allowed := _allow_deposit if _current_tab == StorageTab.DEPOSIT else _allow_withdraw
		if not allowed:
			_set_feedback("この倉庫は閲覧専用のため操作できません。", true)
		elif _current_tab == StorageTab.DEPOSIT:
			_set_feedback("これ以上倉庫に預けられません。", true)
		else:
			_set_feedback("所持上限に達しているため引き出せません。", true)
		_focus_list_phase(true)
		return false
	_focus_phase = StorageFocusPhase.DETAIL
	_update_detail_focus_neighbors()
	_apply_phase_focus_modes()
	_suppress_cursor_se = suppress_cursor
	if target.is_inside_tree():
		target.grab_focus()
		_last_focused_ctrl = target
	_suppress_cursor_se = false
	return true


func _update_command_focus_neighbors() -> void:
	if _deposit_tab_btn == null or _withdraw_tab_btn == null or _close_btn == null:
		return
	var cmds: Array[Button] = []
	if _allow_deposit and not _deposit_tab_btn.disabled:
		cmds.append(_deposit_tab_btn)
	else:
		_deposit_tab_btn.focus_neighbor_left = NodePath()
		_deposit_tab_btn.focus_neighbor_right = NodePath()
		_deposit_tab_btn.focus_neighbor_top = NodePath()
		_deposit_tab_btn.focus_neighbor_bottom = NodePath()

	if _allow_withdraw and not _withdraw_tab_btn.disabled:
		cmds.append(_withdraw_tab_btn)
	else:
		_withdraw_tab_btn.focus_neighbor_left = NodePath()
		_withdraw_tab_btn.focus_neighbor_right = NodePath()
		_withdraw_tab_btn.focus_neighbor_top = NodePath()
		_withdraw_tab_btn.focus_neighbor_bottom = NodePath()

	cmds.append(_close_btn)
	for i in range(cmds.size()):
		var b := cmds[i]
		var prev_b := cmds[i - 1] if i > 0 else cmds[cmds.size() - 1]
		var next_b := cmds[i + 1] if i + 1 < cmds.size() else cmds[0]
		b.focus_neighbor_left = b.get_path_to(prev_b)
		b.focus_neighbor_right = b.get_path_to(next_b)
		b.focus_neighbor_top = b.get_path_to(prev_b)
		b.focus_neighbor_bottom = b.get_path_to(next_b)


func _update_detail_focus_neighbors() -> void:
	var enabled_qty: Array[Button] = []
	for qb: Button in _detail_qty_buttons:
		if qb != null and is_instance_valid(qb) and not qb.disabled:
			enabled_qty.append(qb)
		elif qb != null and is_instance_valid(qb):
			qb.focus_neighbor_left = NodePath()
			qb.focus_neighbor_right = NodePath()
			qb.focus_neighbor_top = NodePath()
			qb.focus_neighbor_bottom = NodePath()

	var exec_ok := (_detail_exec_btn != null and is_instance_valid(_detail_exec_btn) and not _detail_exec_btn.disabled)

	for i in range(enabled_qty.size()):
		var b := enabled_qty[i]
		b.focus_neighbor_left = b.get_path_to(enabled_qty[i - 1]) if i > 0 else b.get_path_to(b)
		b.focus_neighbor_right = b.get_path_to(enabled_qty[i + 1]) if i + 1 < enabled_qty.size() else b.get_path_to(b)
		b.focus_neighbor_top = b.get_path_to(b)
		b.focus_neighbor_bottom = b.get_path_to(_detail_exec_btn) if exec_ok else b.get_path_to(b)

	if _detail_exec_btn != null and is_instance_valid(_detail_exec_btn):
		if exec_ok:
			var up_target: Button = enabled_qty[0] if not enabled_qty.is_empty() else _detail_exec_btn
			_detail_exec_btn.focus_neighbor_top = _detail_exec_btn.get_path_to(up_target)
			_detail_exec_btn.focus_neighbor_bottom = _detail_exec_btn.get_path_to(_detail_exec_btn)
			_detail_exec_btn.focus_neighbor_left = _detail_exec_btn.get_path_to(_detail_exec_btn)
			_detail_exec_btn.focus_neighbor_right = _detail_exec_btn.get_path_to(_detail_exec_btn)
		else:
			_detail_exec_btn.focus_neighbor_top = NodePath()
			_detail_exec_btn.focus_neighbor_bottom = NodePath()
			_detail_exec_btn.focus_neighbor_left = NodePath()
			_detail_exec_btn.focus_neighbor_right = NodePath()


func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.03, 0.05, 0.09, 0.82)
	add_child(backdrop)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_bottom", 20)
	add_child(margin)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 10)
	margin.add_child(root_vbox)

	# 上部ヘッダーバー
	var header_panel := PanelContainer.new()
	WindowSkinHelper.apply_window_style(header_panel, 6.0, 6.0, 6.0, 6.0)
	root_vbox.add_child(header_panel)
	var h_pad := MarginContainer.new()
	h_pad.add_theme_constant_override("margin_left", 14)
	h_pad.add_theme_constant_override("margin_top", 10)
	h_pad.add_theme_constant_override("margin_right", 14)
	h_pad.add_theme_constant_override("margin_bottom", 10)
	header_panel.add_child(h_pad)

	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 12)
	h_pad.add_child(header_row)

	_title_label = Label.new()
	_title_label.text = "アイテム倉庫"
	_title_label.add_theme_font_size_override("font_size", 22)
	_title_label.add_theme_color_override("font_color", Color(0.75, 0.92, 1.0))
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_row.add_child(_title_label)

	_deposit_tab_btn = Button.new()
	_deposit_tab_btn.name = "StorageDepositTabButton"
	_deposit_tab_btn.text = "預ける"
	_deposit_tab_btn.custom_minimum_size = Vector2(110, 38)
	_deposit_tab_btn.focus_mode = Control.FOCUS_ALL
	_bind_storage_button_se(_deposit_tab_btn, func() -> void:
		if _allow_deposit and _focus_phase == StorageFocusPhase.COMMAND and _current_tab != StorageTab.DEPOSIT:
			_current_tab = StorageTab.DEPOSIT
			_selected_index = 0
			_quantity = 1
			_refresh_all(true)
	)
	_deposit_tab_btn.pressed.connect(func() -> void:
		if not _allow_deposit:
			_play_storage_se(AudioManager.SYSTEM_SE_KIND_BUZZER)
			return
		_play_storage_se(AudioManager.SYSTEM_SE_KIND_OK)
		_current_tab = StorageTab.DEPOSIT
		_selected_index = 0
		_quantity = 1
		_refresh_all(true)
		_focus_list_phase(true)
	)
	header_row.add_child(_deposit_tab_btn)

	_withdraw_tab_btn = Button.new()
	_withdraw_tab_btn.name = "StorageWithdrawTabButton"
	_withdraw_tab_btn.text = "引き出す"
	_withdraw_tab_btn.custom_minimum_size = Vector2(110, 38)
	_withdraw_tab_btn.focus_mode = Control.FOCUS_ALL
	_bind_storage_button_se(_withdraw_tab_btn, func() -> void:
		if _allow_withdraw and _focus_phase == StorageFocusPhase.COMMAND and _current_tab != StorageTab.WITHDRAW:
			_current_tab = StorageTab.WITHDRAW
			_selected_index = 0
			_quantity = 1
			_refresh_all(true)
	)
	_withdraw_tab_btn.pressed.connect(func() -> void:
		if not _allow_withdraw:
			_play_storage_se(AudioManager.SYSTEM_SE_KIND_BUZZER)
			return
		_play_storage_se(AudioManager.SYSTEM_SE_KIND_OK)
		_current_tab = StorageTab.WITHDRAW
		_selected_index = 0
		_quantity = 1
		_refresh_all(true)
		_focus_list_phase(true)
	)
	header_row.add_child(_withdraw_tab_btn)

	_summary_label = Label.new()
	_summary_label.text = "倉庫内: 0 個"
	_summary_label.add_theme_font_size_override("font_size", 16)
	_summary_label.add_theme_color_override("font_color", Color(0.68, 0.96, 0.80))
	_summary_label.custom_minimum_size = Vector2(150, 0)
	_summary_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	header_row.add_child(_summary_label)

	_close_btn = Button.new()
	_close_btn.name = "StorageCloseButton"
	_close_btn.text = "閉じる"
	_close_btn.custom_minimum_size = Vector2(108, 38)
	_close_btn.focus_mode = Control.FOCUS_ALL
	_bind_storage_button_se(_close_btn)
	_close_btn.pressed.connect(func() -> void:
		_play_storage_se(AudioManager.SYSTEM_SE_KIND_OK)
		close_storage()
	)
	WindowSkinHelper.apply_runtime_button_style(_close_btn, false, false, 10.0, 4.0, 10.0, 4.0)
	header_row.add_child(_close_btn)

	# フィードバック帯
	var fb_panel := PanelContainer.new()
	WindowSkinHelper.apply_window_style(fb_panel, 6.0, 6.0, 6.0, 6.0)
	root_vbox.add_child(fb_panel)
	var fb_pad := MarginContainer.new()
	fb_pad.add_theme_constant_override("margin_left", 12)
	fb_pad.add_theme_constant_override("margin_top", 6)
	fb_pad.add_theme_constant_override("margin_right", 12)
	fb_pad.add_theme_constant_override("margin_bottom", 6)
	fb_panel.add_child(fb_pad)

	_feedback_label = Label.new()
	_feedback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback_label.add_theme_font_size_override("font_size", 13)
	fb_pad.add_child(_feedback_label)

	# メイン2ペイン
	var split := HBoxContainer.new()
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 12)
	root_vbox.add_child(split)

	var left_panel := PanelContainer.new()
	left_panel.custom_minimum_size = Vector2(480, 0)
	left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	WindowSkinHelper.apply_window_style(left_panel, 8.0, 8.0, 8.0, 8.0)
	split.add_child(left_panel)

	var left_pad := MarginContainer.new()
	left_pad.add_theme_constant_override("margin_left", 10)
	left_pad.add_theme_constant_override("margin_top", 10)
	left_pad.add_theme_constant_override("margin_right", 10)
	left_pad.add_theme_constant_override("margin_bottom", 10)
	left_panel.add_child(left_pad)

	var left_vbox := VBoxContainer.new()
	left_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_vbox.add_theme_constant_override("separation", 6)
	left_pad.add_child(left_vbox)

	_list_header_label = Label.new()
	_list_header_label.text = "預けられる手持ち品一覧"
	_list_header_label.add_theme_color_override("font_color", Color(0.68, 0.88, 1.0))
	left_vbox.add_child(_list_header_label)

	_list_view = _PagedSkillItemListView.new()
	_list_view.name = "StorageItemListView"
	_list_view.activate_se_kind = "ok"
	_list_view.set_show_desc_panel(false)
	_list_view.configure_layout(STORAGE_LIST_COLUMNS, STORAGE_LIST_ROWS_PER_PAGE, false)
	_list_view.cursor_changed.connect(_on_list_cursor_changed)
	_list_view.entry_activated.connect(_on_list_entry_activated)
	_list_view.page_changed.connect(func(_page: int, _total_pages: int) -> void:
		_lock_list_view_focus_neighbors()
		_apply_phase_focus_modes()
	)
	left_vbox.add_child(_list_view)

	var right_panel := PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	WindowSkinHelper.apply_window_style(right_panel, 8.0, 8.0, 8.0, 8.0)
	split.add_child(right_panel)

	var right_pad := MarginContainer.new()
	right_pad.add_theme_constant_override("margin_left", 14)
	right_pad.add_theme_constant_override("margin_top", 12)
	right_pad.add_theme_constant_override("margin_right", 14)
	right_pad.add_theme_constant_override("margin_bottom", 12)
	right_panel.add_child(right_pad)

	var right_scroll := ScrollContainer.new()
	right_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right_pad.add_child(right_scroll)

	_detail_box = VBoxContainer.new()
	_detail_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_box.add_theme_constant_override("separation", 10)
	right_scroll.add_child(_detail_box)
	WindowSkinHelper.attach_scroll_arrows(right_scroll, right_panel)

	_update_command_focus_neighbors()


func _set_feedback(msg: String, is_error: bool) -> void:
	if _feedback_label == null:
		return
	_feedback_label.text = msg
	_feedback_label.modulate = Color(1.0, 0.55, 0.55) if is_error else Color(0.84, 0.95, 1.0)


func _collect_deposit_entries() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	if _session == null:
		return entries
	if _allow_items:
		var item_ids: Array = _session.inventory_items.keys()
		item_ids.sort()
		for raw_id in item_ids:
			var iid := str(raw_id)
			if _session.get_item_count(iid) > 0:
				entries.append({ "kind": "item", "id": iid })
	if _allow_equipments:
		var eq_ids: Array = _session.inventory_equipments.keys()
		eq_ids.sort()
		for raw_id in eq_ids:
			var eid := str(raw_id)
			var eq := _session.get_equipment_data(eid)
			if eq != null and eq.is_forged_equipment:
				continue
			if _session.get_equipment_count(eid) > 0:
				entries.append({ "kind": "equipment", "id": eid })
	if _allow_forged_equipments:
		for inst: ForgedEquipmentInstance in _session.get_unequipped_forged_instances():
			if inst != null:
				entries.append({ "kind": "forged_equipment", "id": inst.instance_id })
	return entries


func _collect_withdraw_entries() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	if _session == null:
		return entries
	if _allow_items:
		var item_ids: Array = _session.storage_items.keys()
		item_ids.sort()
		for raw_id in item_ids:
			var iid := str(raw_id)
			if _session.get_storage_item_count(iid) > 0:
				entries.append({ "kind": "item", "id": iid })
	if _allow_equipments:
		var eq_ids: Array = _session.storage_equipments.keys()
		eq_ids.sort()
		for raw_id in eq_ids:
			var eid := str(raw_id)
			if _session.get_storage_equipment_count(eid) > 0:
				entries.append({ "kind": "equipment", "id": eid })
	if _allow_forged_equipments:
		for inst: ForgedEquipmentInstance in _session.get_storage_forged_instances():
			if inst != null:
				entries.append({ "kind": "forged_equipment", "id": inst.instance_id })
	return entries


func _get_current_entries() -> Array[Dictionary]:
	return _collect_deposit_entries() if _current_tab == StorageTab.DEPOSIT else _collect_withdraw_entries()


func _build_paged_list_entries(raw_entries: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if _session == null:
		return out
	var max_stack := _session.get_storage_max_stack()
	for e: Dictionary in raw_entries:
		var kind := str(e["kind"])
		var tid := str(e["id"])
		var label_name := tid
		var desc := ""
		var icon_set_id := -1
		var icon_pattern_index := 0
		var label_text := ""
		var is_dimmed := false

		if kind == "forged_equipment":
			var inst: ForgedEquipmentInstance = _session.get_forged_instance(tid) if _current_tab == StorageTab.DEPOSIT else (_session.storage_forged_instances.get(tid, null) as ForgedEquipmentInstance)
			var base_eq: EquipmentData = _session.get_equipment_data(inst.base_equipment_id) if inst != null else null
			var base_name := base_eq.display_name if base_eq != null else (inst.base_equipment_id if inst != null else tid)
			var lv := inst.equip_level if inst != null else 0
			label_name = "[錬成] %s Lv.%d" % [base_name, lv]
			if base_eq != null:
				desc = base_eq.description
				icon_set_id = base_eq.icon_set_id
				icon_pattern_index = base_eq.icon_pattern_index
			label_text = "%s  (%s)" % [label_name, tid]
			if _current_tab == StorageTab.WITHDRAW:
				is_dimmed = (_session.get_forged_equipment_count() >= _session.get_forged_equipment_limit())
		elif kind == "equipment":
			var eq := _session.get_equipment_data(tid)
			if eq != null:
				label_name = eq.display_name
				desc = eq.description
				icon_set_id = eq.icon_set_id
				icon_pattern_index = eq.icon_pattern_index
			var owned := _session.get_equipment_count(tid)
			var stored := _session.get_storage_equipment_count(tid)
			label_text = "[装備] %s   手持ち:%d  倉庫:%d" % [label_name, owned, stored]
			if _current_tab == StorageTab.DEPOSIT:
				is_dimmed = (stored >= max_stack)
			else:
				is_dimmed = (_session.get_equipment_addable_count(tid) <= 0)
		else:
			var item := _session.get_item_data(tid)
			if item != null:
				label_name = item.display_name
				desc = item.description
				icon_set_id = item.icon_set_id
				icon_pattern_index = item.icon_pattern_index
			var owned := _session.get_item_count(tid)
			var stored := _session.get_storage_item_count(tid)
			label_text = "%s   手持ち:%d  倉庫:%d" % [label_name, owned, stored]
			if _current_tab == StorageTab.DEPOSIT:
				is_dimmed = (stored >= max_stack)
			else:
				is_dimmed = (_session.get_item_addable_count(tid) <= 0)

		out.append({
			"kind": kind,
			"id": tid,
			"label_text": label_text,
			"description": desc,
			"icon_set_id": icon_set_id,
			"icon_pattern_index": icon_pattern_index,
			"can_use": true,
			"dimmed": is_dimmed,
		})
	return out


func _on_list_cursor_changed(_slot_idx: int, global_idx: int, entry: Dictionary) -> void:
	if global_idx < 0 or entry.is_empty():
		return
	if _selected_index == global_idx:
		return
	_selected_index = global_idx
	_quantity = 1
	_rebuild_detail(entry)


func _on_list_entry_activated(global_idx: int, entry: Dictionary) -> void:
	if global_idx < 0 or entry.is_empty():
		return
	_selected_index = global_idx
	_quantity = 1
	_rebuild_detail(entry)
	_focus_detail_phase(true)


func _refresh_all(reset_nav: bool = false) -> void:
	if _session == null:
		return
	var mode_suffix := ""
	if _allow_deposit and not _allow_withdraw:
		mode_suffix = "（預入専用）"
	elif not _allow_deposit and _allow_withdraw:
		mode_suffix = "（引出専用）"
	elif not _allow_deposit and not _allow_withdraw:
		mode_suffix = "（閲覧専用）"
	_title_label.text = _storage_name + mode_suffix
	_summary_label.text = "倉庫内合計: %d 個" % _session.get_storage_total_entry_count()

	_deposit_tab_btn.disabled = not _allow_deposit
	WindowSkinHelper.apply_runtime_button_style(_deposit_tab_btn, _current_tab == StorageTab.DEPOSIT and _allow_deposit, not _allow_deposit, 10.0, 4.0, 10.0, 4.0)
	_withdraw_tab_btn.disabled = not _allow_withdraw
	WindowSkinHelper.apply_runtime_button_style(_withdraw_tab_btn, _current_tab == StorageTab.WITHDRAW and _allow_withdraw, not _allow_withdraw, 10.0, 4.0, 10.0, 4.0)
	_update_command_focus_neighbors()

	var raw_entries := _get_current_entries()
	if _list_header_label != null:
		_list_header_label.text = "預けられる手持ち品一覧" if _current_tab == StorageTab.DEPOSIT else "倉庫内の保管品一覧"

	var paged_entries := _build_paged_list_entries(raw_entries)
	if _list_view != null:
		_list_view.empty_list_text = "（預けられる手持ち品がありません）" if _current_tab == StorageTab.DEPOSIT else "（倉庫に預けられている品がありません）"
		_list_view.set_icon_set_database(_session.icon_set_db)
		_list_view.set_entries(paged_entries, reset_nav)

	if raw_entries.is_empty():
		_selected_index = -1
		_clear_detail()
		_apply_phase_focus_modes()
		return

	_selected_index = clampi(_selected_index, 0, raw_entries.size() - 1)
	if _list_view != null:
		var per_page := maxi(1, STORAGE_LIST_COLUMNS * STORAGE_LIST_ROWS_PER_PAGE)
		var target_page := int(_selected_index / per_page)
		var target_slot := _selected_index % per_page
		_list_view.model.set_current_page(target_page)
		_list_view.model.set_cursor_slot(target_slot)
		_list_view.render_page()
		_lock_list_view_focus_neighbors()

	_rebuild_detail(raw_entries[_selected_index])
	_apply_phase_focus_modes()


func _clear_detail() -> void:
	_detail_current_entry = {}
	_detail_qty_label = null
	_detail_qty_buttons.clear()
	_detail_exec_btn = null
	if _detail_box == null:
		return
	for child in _detail_box.get_children():
		child.queue_free()


func _update_detail_quantity_ui() -> void:
	var kind := str(_detail_current_entry.get("kind", "item"))
	if _detail_qty_label != null and is_instance_valid(_detail_qty_label):
		if kind == "forged_equipment":
			_detail_qty_label.text = "個数: 1 個（錬成装備は個体単位）"
		else:
			_detail_qty_label.text = "個数: %d   |   上限: %d" % [_quantity, _detail_max_qty]
	for b: Button in _detail_qty_buttons:
		if b != null and is_instance_valid(b):
			b.disabled = (_detail_max_qty <= 1)
			WindowSkinHelper.apply_runtime_button_style(b, false, b.disabled, 6.0, 4.0, 6.0, 4.0)
	if _detail_exec_btn != null and is_instance_valid(_detail_exec_btn):
		var allowed := _allow_deposit if _current_tab == StorageTab.DEPOSIT else _allow_withdraw
		if _current_tab == StorageTab.DEPOSIT:
			_detail_exec_btn.text = "倉庫に預ける（%d 個）" % _quantity
		else:
			_detail_exec_btn.text = "倉庫から引き出す（%d 個）" % _quantity
		_detail_exec_btn.disabled = (not allowed or _detail_max_qty <= 0 or _quantity <= 0 or _quantity > _detail_max_qty)
		WindowSkinHelper.apply_runtime_button_style(_detail_exec_btn, false, _detail_exec_btn.disabled, 10.0, 6.0, 10.0, 6.0)
	_update_detail_focus_neighbors()
	_apply_phase_focus_modes()


func _rebuild_detail(entry: Dictionary) -> void:
	_clear_detail()
	if _session == null or entry.is_empty():
		return

	_detail_current_entry = entry.duplicate()
	var kind := str(entry["kind"])
	var tid := str(entry["id"])

	var dname := tid
	var desc := ""
	var sub_info := ""
	var max_qty := 0

	if kind == "forged_equipment":
		var inst: ForgedEquipmentInstance = _session.get_forged_instance(tid) if _current_tab == StorageTab.DEPOSIT else (_session.storage_forged_instances.get(tid, null) as ForgedEquipmentInstance)
		var base_eq: EquipmentData = _session.get_equipment_data(inst.base_equipment_id) if inst != null else null
		dname = ("%s Lv.%d" % [base_eq.display_name, inst.equip_level]) if (base_eq != null and inst != null) else tid
		desc = base_eq.description if base_eq != null else ""
		var forged_cnt := _session.get_forged_equipment_count()
		var forged_lim := _session.get_forged_equipment_limit()
		sub_info = "種別: 錬成装備 (%s) / 手持ち錬成装備数: %d/%d" % [tid, forged_cnt, forged_lim]
		if _current_tab == StorageTab.DEPOSIT:
			max_qty = 1 if (inst != null and not _session.is_forged_instance_equipped(tid)) else 0
		else:
			max_qty = 1 if (inst != null and forged_cnt < forged_lim) else 0
	elif kind == "equipment":
		var eq := _session.get_equipment_data(tid)
		if eq != null:
			dname = eq.display_name
			desc = eq.description
		var owned := _session.get_equipment_count(tid)
		var max_own := _session.get_max_equipment_count(tid)
		var stored := _session.get_storage_equipment_count(tid)
		var max_stack := _session.get_storage_max_stack()
		sub_info = "種別: 通常装備 / 手持ち: %d/%d / 倉庫内: %d/%d" % [owned, max_own, stored, max_stack]
		if _current_tab == StorageTab.DEPOSIT:
			max_qty = mini(owned, maxi(0, max_stack - stored))
		else:
			max_qty = mini(stored, _session.get_equipment_addable_count(tid))
	else:
		var item := _session.get_item_data(tid)
		if item != null:
			dname = item.display_name
			desc = item.description
		var owned := _session.get_item_count(tid)
		var max_own := _session.get_max_item_count(tid)
		var stored := _session.get_storage_item_count(tid)
		var max_stack := _session.get_storage_max_stack()
		sub_info = "種別: アイテム / 手持ち: %d/%d / 倉庫内: %d/%d" % [owned, max_own, stored, max_stack]
		if _current_tab == StorageTab.DEPOSIT:
			max_qty = mini(owned, maxi(0, max_stack - stored))
		else:
			max_qty = mini(stored, _session.get_item_addable_count(tid))

	var title := Label.new()
	title.text = dname
	title.add_theme_font_size_override("font_size", 19)
	title.add_theme_color_override("font_color", Color(1.0, 0.94, 0.70))
	_detail_box.add_child(title)

	var sub_lbl := Label.new()
	sub_lbl.text = sub_info
	sub_lbl.add_theme_font_size_override("font_size", 13)
	sub_lbl.add_theme_color_override("font_color", Color(0.76, 0.90, 1.0))
	_detail_box.add_child(sub_lbl)

	if kind == "item" or kind == "equipment":
		var pos_tag := _session.get_equipment_possession_tag(tid) if kind == "equipment" else _session.get_item_possession_tag(tid)
		var pos_tag_limit := _session.get_possession_tag_limit(pos_tag)
		if pos_tag_limit > 0:
			var pos_tag_total := _session.get_possession_tag_total_count(pos_tag)
			var pos_tag_rem := _session.get_possession_tag_remaining_capacity(pos_tag)
			var tag_lbl := Label.new()
			tag_lbl.text = "共有所持数タグ「%s」: %d/%d（手持ち空き %d 個）" % [pos_tag, pos_tag_total, pos_tag_limit, pos_tag_rem]
			tag_lbl.add_theme_font_size_override("font_size", 13)
			tag_lbl.add_theme_color_override("font_color", Color(0.98, 0.78, 0.50) if pos_tag_rem <= 0 else Color(0.68, 0.90, 1.0))
			_detail_box.add_child(tag_lbl)

	var desc_l := Label.new()
	desc_l.text = desc if not desc.is_empty() else "（説明なし）"
	desc_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(desc_l)

	_detail_max_qty = maxi(0, max_qty)
	_quantity = clampi(_quantity, 1, maxi(1, _detail_max_qty))
	if kind == "forged_equipment":
		_quantity = 1

	_detail_box.add_child(HSeparator.new())

	var qty_row := HBoxContainer.new()
	qty_row.add_theme_constant_override("separation", 6)
	_detail_box.add_child(qty_row)

	_detail_qty_label = Label.new()
	_detail_qty_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_qty_label.add_theme_font_size_override("font_size", 15)
	qty_row.add_child(_detail_qty_label)

	if kind != "forged_equipment":
		var add_qty_btn := func(label_txt: String, delta: int, set_max: bool = false) -> void:
			var b := Button.new()
			b.text = label_txt
			b.custom_minimum_size = Vector2(48, 34)
			b.focus_mode = Control.FOCUS_ALL
			_bind_storage_button_se(b, func() -> void:
				_focus_phase = StorageFocusPhase.DETAIL
				_apply_phase_focus_modes()
			)
			b.pressed.connect(func() -> void:
				_play_storage_se(AudioManager.SYSTEM_SE_KIND_OK)
				if set_max:
					_quantity = maxi(1, _detail_max_qty)
				else:
					_quantity = clampi(_quantity + delta, 1, maxi(1, _detail_max_qty))
				_update_detail_quantity_ui()
			)
			qty_row.add_child(b)
			_detail_qty_buttons.append(b)

		add_qty_btn.call("-10", -10)
		add_qty_btn.call("-1", -1)
		add_qty_btn.call("+1", 1)
		add_qty_btn.call("+10", 10)
		add_qty_btn.call("最大", 0, true)

	_detail_exec_btn = Button.new()
	_detail_exec_btn.name = "StorageExecButton"
	_detail_exec_btn.custom_minimum_size = Vector2(0, 44)
	_detail_exec_btn.focus_mode = Control.FOCUS_ALL
	_bind_storage_button_se(_detail_exec_btn, func() -> void:
		_focus_phase = StorageFocusPhase.DETAIL
		_apply_phase_focus_modes()
	)
	_detail_exec_btn.pressed.connect(func() -> void:
		_execute_transfer(kind, tid)
	)
	_detail_box.add_child(_detail_exec_btn)
	_update_detail_quantity_ui()


func _execute_transfer(kind: String, tid: String) -> void:
	if _session == null:
		return
	var res: Dictionary
	if _current_tab == StorageTab.DEPOSIT:
		res = _session.deposit_to_item_storage(kind, tid, _quantity)
	else:
		res = _session.withdraw_from_item_storage(kind, tid, _quantity)
	var ok := bool(res.get("ok", false))
	_play_storage_se(AudioManager.SYSTEM_SE_KIND_SHOP if ok else AudioManager.SYSTEM_SE_KIND_BUZZER)
	_set_feedback(str(res.get("message", "")), not ok)
	_quantity = 1
	_refresh_all(false)

	var entries := _get_current_entries()
	if entries.is_empty():
		var fallback := _withdraw_tab_btn if (_current_tab == StorageTab.WITHDRAW and _allow_withdraw) else _deposit_tab_btn
		_focus_command_phase(fallback, true)
		return
	var still_exists := false
	for i in range(entries.size()):
		if str(entries[i]["kind"]) == kind and str(entries[i]["id"]) == tid:
			still_exists = true
			_selected_index = i
			break
	if not still_exists:
		_focus_list_phase(true)
		return
	if _list_view != null:
		var per_page := maxi(1, STORAGE_LIST_COLUMNS * STORAGE_LIST_ROWS_PER_PAGE)
		_list_view.model.set_current_page(int(_selected_index / per_page))
		_list_view.model.set_cursor_slot(_selected_index % per_page)
		_list_view.render_page()
		_lock_list_view_focus_neighbors()
	_rebuild_detail(entries[_selected_index])
	_focus_detail_phase(true)
