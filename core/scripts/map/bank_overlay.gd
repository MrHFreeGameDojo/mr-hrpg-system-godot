extends Control
class_name BankOverlay

## マップ上で開く銀行画面（所持金の預け入れ / 引き出し）。
## イベントコマンド「銀行の実行」から呼び出され、基本取引単位・預入/引出許可設定に対応。
## キーボード／ゲームパッド／マウス／タッチで完結操作できるよう、COMMAND / AMOUNT の
## 2段階フォーカス遷移と専用システムSEを備える。

signal bank_closed()

enum BankTab {
	DEPOSIT = 0,
	WITHDRAW = 1,
}

enum BankFocusPhase {
	COMMAND = 0,
	AMOUNT = 1,
}

var _session: MapRuntimeSession = null
var _bank_name: String = "銀行"
var _deposit_unit: int = 1
var _allow_deposit: bool = true
var _allow_withdraw: bool = true

var _current_tab: int = BankTab.DEPOSIT
var _focus_phase: int = BankFocusPhase.COMMAND
var _amount: int = 0
var _max_amount: int = 0
var _last_input_was_pointer: bool = false
var _suppress_cursor_se: bool = false
var _last_focused_ctrl: Control = null

var _title_label: Label = null
var _deposit_tab_btn: Button = null
var _withdraw_tab_btn: Button = null
var _close_btn: Button = null
var _feedback_label: Label = null
var _wallet_gold_label: Label = null
var _bank_gold_label: Label = null
var _mode_header_label: Label = null
var _amount_value_label: Label = null
var _preview_label: Label = null
var _amount_row_minus: Array[Button] = []
var _amount_row_plus: Array[Button] = []
var _exec_btn: Button = null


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


func open_bank(session: MapRuntimeSession, config: Dictionary = {}) -> void:
	if _title_label == null:
		_build_ui()
	_session = session
	_bank_name = str(config.get("bank_name", "銀行")).strip_edges()
	if _bank_name.is_empty():
		_bank_name = "銀行"
	_deposit_unit = maxi(1, int(config.get("deposit_unit", 1)))
	_allow_deposit = bool(config.get("allow_deposit", true))
	_allow_withdraw = bool(config.get("allow_withdraw", true))

	if _allow_deposit:
		_current_tab = BankTab.DEPOSIT
	elif _allow_withdraw:
		_current_tab = BankTab.WITHDRAW
	else:
		_current_tab = BankTab.DEPOSIT

	_focus_phase = BankFocusPhase.COMMAND
	_last_input_was_pointer = false
	_last_focused_ctrl = null
	_reset_amount_for_current_tab()
	visible = true
	_set_feedback("いらっしゃいませ！ご用件をお選びください（キャンセルキーで終了します）。", false)
	_refresh_all()
	var init_btn: Button = _deposit_tab_btn if _allow_deposit else (_withdraw_tab_btn if _allow_withdraw else _close_btn)
	_focus_command_phase(init_btn, true)


func close_bank() -> void:
	visible = false
	_focus_phase = BankFocusPhase.COMMAND
	bank_closed.emit()


func get_focus_phase() -> int:
	return _focus_phase


func get_current_amount() -> int:
	return _amount


func get_amount_buttons() -> Array[Button]:
	var all_btns: Array[Button] = []
	all_btns.append_array(_amount_row_minus)
	all_btns.append_array(_amount_row_plus)
	return all_btns


func get_exec_button() -> Button:
	return _exec_btn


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


func _sync_focus_phase_from_owner() -> void:
	var vp := get_viewport()
	if vp == null:
		return
	var owner_ctrl := vp.gui_get_focus_owner()
	if owner_ctrl == null:
		return
	var detected := _focus_phase
	if owner_ctrl == _deposit_tab_btn or owner_ctrl == _withdraw_tab_btn or owner_ctrl == _close_btn:
		detected = BankFocusPhase.COMMAND
	elif owner_ctrl == _exec_btn or _amount_row_minus.has(owner_ctrl) or _amount_row_plus.has(owner_ctrl):
		detected = BankFocusPhase.AMOUNT
	if detected != _focus_phase:
		_focus_phase = detected
		_apply_phase_focus_modes()


func _handle_cancel() -> void:
	_sync_focus_phase_from_owner()
	_play_bank_se(AudioManager.SYSTEM_SE_KIND_CANCEL)
	if _focus_phase == BankFocusPhase.AMOUNT:
		var target_btn := _withdraw_tab_btn if (_current_tab == BankTab.WITHDRAW and _allow_withdraw) else _deposit_tab_btn
		_focus_command_phase(target_btn, true)
	else:
		close_bank()


func _play_bank_se(kind: String) -> void:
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


func _bind_bank_button_se(btn: Button, on_focus_callback: Callable = Callable()) -> void:
	if btn == null:
		return
	btn.set_meta(&"system_se_kind", "none")
	btn.set_meta(&"system_cursor_se", false)
	btn.focus_entered.connect(func() -> void:
		var prev := _last_focused_ctrl
		_last_focused_ctrl = btn
		if not _suppress_cursor_se and not _last_input_was_pointer and prev != null and is_instance_valid(prev) and prev != btn:
			_play_bank_se(AudioManager.SYSTEM_SE_KIND_CURSOR)
		if on_focus_callback.is_valid():
			on_focus_callback.call()
	)


func _compute_max_amount_for_current_tab() -> int:
	if _session == null:
		return 0
	var raw_max := 0
	if _current_tab == BankTab.DEPOSIT:
		if not _allow_deposit:
			return 0
		var bank_room := maxi(0, _session.get_bank_max_gold() - _session.get_bank_gold())
		raw_max = mini(maxi(0, _session.gold), bank_room)
	else:
		if not _allow_withdraw:
			return 0
		var gold_room := maxi(0, _session.get_max_gold() - _session.gold)
		raw_max = mini(_session.get_bank_gold(), gold_room)
	return int(raw_max / _deposit_unit) * _deposit_unit


func _reset_amount_for_current_tab() -> void:
	_max_amount = _compute_max_amount_for_current_tab()
	if _max_amount >= _deposit_unit:
		_amount = _deposit_unit
	else:
		_amount = 0


func _apply_phase_focus_modes() -> void:
	var cmd_mode: Control.FocusMode = Control.FOCUS_ALL if _focus_phase == BankFocusPhase.COMMAND else Control.FOCUS_CLICK
	for b: Button in [_deposit_tab_btn, _withdraw_tab_btn, _close_btn]:
		if b != null and is_instance_valid(b):
			b.focus_mode = Control.FOCUS_NONE if b.disabled else cmd_mode

	var amt_mode: Control.FocusMode = Control.FOCUS_ALL if _focus_phase == BankFocusPhase.AMOUNT else Control.FOCUS_CLICK
	for b: Button in _amount_row_minus:
		if b != null and is_instance_valid(b):
			b.focus_mode = Control.FOCUS_NONE if b.disabled else amt_mode
	for b: Button in _amount_row_plus:
		if b != null and is_instance_valid(b):
			b.focus_mode = Control.FOCUS_NONE if b.disabled else amt_mode
	if _exec_btn != null and is_instance_valid(_exec_btn):
		_exec_btn.focus_mode = Control.FOCUS_NONE if _exec_btn.disabled else amt_mode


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


func _update_amount_focus_neighbors() -> void:
	var row1: Array[Button] = []
	for b: Button in _amount_row_minus:
		if b != null and is_instance_valid(b) and not b.disabled:
			row1.append(b)
		elif b != null and is_instance_valid(b):
			b.focus_neighbor_left = NodePath()
			b.focus_neighbor_right = NodePath()
			b.focus_neighbor_top = NodePath()
			b.focus_neighbor_bottom = NodePath()

	var row2: Array[Button] = []
	for b: Button in _amount_row_plus:
		if b != null and is_instance_valid(b) and not b.disabled:
			row2.append(b)
		elif b != null and is_instance_valid(b):
			b.focus_neighbor_left = NodePath()
			b.focus_neighbor_right = NodePath()
			b.focus_neighbor_top = NodePath()
			b.focus_neighbor_bottom = NodePath()

	var exec_ok := (_exec_btn != null and is_instance_valid(_exec_btn) and not _exec_btn.disabled)

	for i in range(row1.size()):
		var b := row1[i]
		b.focus_neighbor_left = b.get_path_to(row1[i - 1]) if i > 0 else b.get_path_to(b)
		b.focus_neighbor_right = b.get_path_to(row1[i + 1]) if i + 1 < row1.size() else b.get_path_to(b)
		b.focus_neighbor_top = b.get_path_to(b)
		if not row2.is_empty():
			b.focus_neighbor_bottom = b.get_path_to(row2[mini(i, row2.size() - 1)])
		elif exec_ok:
			b.focus_neighbor_bottom = b.get_path_to(_exec_btn)
		else:
			b.focus_neighbor_bottom = b.get_path_to(b)

	for i in range(row2.size()):
		var b := row2[i]
		b.focus_neighbor_left = b.get_path_to(row2[i - 1]) if i > 0 else b.get_path_to(b)
		b.focus_neighbor_right = b.get_path_to(row2[i + 1]) if i + 1 < row2.size() else b.get_path_to(b)
		if not row1.is_empty():
			b.focus_neighbor_top = b.get_path_to(row1[mini(i, row1.size() - 1)])
		else:
			b.focus_neighbor_top = b.get_path_to(b)
		b.focus_neighbor_bottom = b.get_path_to(_exec_btn) if exec_ok else b.get_path_to(b)

	if _exec_btn != null and is_instance_valid(_exec_btn):
		if exec_ok:
			var up_btn: Button = row2[0] if not row2.is_empty() else (row1[0] if not row1.is_empty() else _exec_btn)
			_exec_btn.focus_neighbor_top = _exec_btn.get_path_to(up_btn)
			_exec_btn.focus_neighbor_bottom = _exec_btn.get_path_to(_exec_btn)
			_exec_btn.focus_neighbor_left = _exec_btn.get_path_to(_exec_btn)
			_exec_btn.focus_neighbor_right = _exec_btn.get_path_to(_exec_btn)
		else:
			_exec_btn.focus_neighbor_top = NodePath()
			_exec_btn.focus_neighbor_bottom = NodePath()
			_exec_btn.focus_neighbor_left = NodePath()
			_exec_btn.focus_neighbor_right = NodePath()


func _focus_command_phase(target_btn: Button = null, suppress_cursor: bool = false) -> void:
	_focus_phase = BankFocusPhase.COMMAND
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


func _focus_amount_phase(suppress_cursor: bool = false) -> bool:
	_max_amount = _compute_max_amount_for_current_tab()
	if _max_amount <= 0:
		var unit := _session.get_currency_unit() if _session != null else "G"
		if _current_tab == BankTab.DEPOSIT:
			_set_feedback("預けられる所持金がありません（取引単位: %d %s）。" % [_deposit_unit, unit], true)
		else:
			_set_feedback("引き出せる預金がありません（取引単位: %d %s）。" % [_deposit_unit, unit], true)
		_play_bank_se(AudioManager.SYSTEM_SE_KIND_BUZZER)
		var fallback := _withdraw_tab_btn if _current_tab == BankTab.WITHDRAW else _deposit_tab_btn
		_focus_command_phase(fallback, true)
		return false

	_focus_phase = BankFocusPhase.AMOUNT
	_update_amount_focus_neighbors()
	_apply_phase_focus_modes()
	var target: Button = null
	if _exec_btn != null and is_instance_valid(_exec_btn) and not _exec_btn.disabled:
		target = _exec_btn
	elif not _amount_row_plus.is_empty():
		target = _amount_row_plus[0]
	if target != null and target.is_inside_tree():
		_suppress_cursor_se = suppress_cursor
		target.grab_focus()
		_last_focused_ctrl = target
		_suppress_cursor_se = false
	return true


func _set_feedback(msg: String, is_error: bool) -> void:
	if _feedback_label == null:
		return
	_feedback_label.text = msg
	_feedback_label.modulate = Color(1.0, 0.55, 0.55) if is_error else Color(0.84, 0.95, 1.0)


func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.03, 0.05, 0.09, 0.82)
	add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var root_vbox := VBoxContainer.new()
	root_vbox.custom_minimum_size = Vector2(780, 500)
	root_vbox.add_theme_constant_override("separation", 12)
	center.add_child(root_vbox)

	# 1. 上部ヘッダーバー（銀行名 + コマンドボタン）
	var header_panel := PanelContainer.new()
	WindowSkinHelper.apply_window_style(header_panel, 10.0, 8.0, 10.0, 8.0)
	root_vbox.add_child(header_panel)

	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 10)
	header_panel.add_child(header_row)

	_title_label = Label.new()
	_title_label.text = "銀行"
	_title_label.add_theme_font_size_override("font_size", 22)
	_title_label.add_theme_color_override("font_color", Color(0.75, 0.92, 1.0))
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_row.add_child(_title_label)

	_deposit_tab_btn = Button.new()
	_deposit_tab_btn.name = "BankDepositTabButton"
	_deposit_tab_btn.text = "預ける"
	_deposit_tab_btn.custom_minimum_size = Vector2(116, 38)
	_deposit_tab_btn.focus_mode = Control.FOCUS_ALL
	_bind_bank_button_se(_deposit_tab_btn, func() -> void:
		if _allow_deposit and _focus_phase == BankFocusPhase.COMMAND and _current_tab != BankTab.DEPOSIT:
			_current_tab = BankTab.DEPOSIT
			_reset_amount_for_current_tab()
			_refresh_all()
	)
	_deposit_tab_btn.pressed.connect(func() -> void:
		if not _allow_deposit:
			_play_bank_se(AudioManager.SYSTEM_SE_KIND_BUZZER)
			return
		_play_bank_se(AudioManager.SYSTEM_SE_KIND_OK)
		_current_tab = BankTab.DEPOSIT
		_reset_amount_for_current_tab()
		_refresh_all()
		_focus_amount_phase(true)
	)
	header_row.add_child(_deposit_tab_btn)

	_withdraw_tab_btn = Button.new()
	_withdraw_tab_btn.name = "BankWithdrawTabButton"
	_withdraw_tab_btn.text = "引き出す"
	_withdraw_tab_btn.custom_minimum_size = Vector2(116, 38)
	_withdraw_tab_btn.focus_mode = Control.FOCUS_ALL
	_bind_bank_button_se(_withdraw_tab_btn, func() -> void:
		if _allow_withdraw and _focus_phase == BankFocusPhase.COMMAND and _current_tab != BankTab.WITHDRAW:
			_current_tab = BankTab.WITHDRAW
			_reset_amount_for_current_tab()
			_refresh_all()
	)
	_withdraw_tab_btn.pressed.connect(func() -> void:
		if not _allow_withdraw:
			_play_bank_se(AudioManager.SYSTEM_SE_KIND_BUZZER)
			return
		_play_bank_se(AudioManager.SYSTEM_SE_KIND_OK)
		_current_tab = BankTab.WITHDRAW
		_reset_amount_for_current_tab()
		_refresh_all()
		_focus_amount_phase(true)
	)
	header_row.add_child(_withdraw_tab_btn)

	_close_btn = Button.new()
	_close_btn.name = "BankCloseButton"
	_close_btn.text = "出る"
	_close_btn.custom_minimum_size = Vector2(100, 38)
	_close_btn.focus_mode = Control.FOCUS_ALL
	_bind_bank_button_se(_close_btn)
	_close_btn.pressed.connect(func() -> void:
		_play_bank_se(AudioManager.SYSTEM_SE_KIND_OK)
		close_bank()
	)
	WindowSkinHelper.apply_runtime_button_style(_close_btn, false, false, 10.0, 4.0, 10.0, 4.0)
	header_row.add_child(_close_btn)

	# 2. 残高表示パネル（所持金 / 預金額）
	var balance_row := HBoxContainer.new()
	balance_row.add_theme_constant_override("separation", 12)
	root_vbox.add_child(balance_row)

	var wallet_panel := PanelContainer.new()
	wallet_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	WindowSkinHelper.apply_window_style(wallet_panel, 14.0, 10.0, 14.0, 10.0)
	balance_row.add_child(wallet_panel)

	var wallet_vb := VBoxContainer.new()
	wallet_vb.add_theme_constant_override("separation", 4)
	wallet_panel.add_child(wallet_vb)

	var wallet_hdr := Label.new()
	wallet_hdr.text = "現在の所持金"
	wallet_hdr.add_theme_font_size_override("font_size", 13)
	wallet_hdr.add_theme_color_override("font_color", Color(0.76, 0.88, 0.98))
	wallet_vb.add_child(wallet_hdr)

	_wallet_gold_label = Label.new()
	_wallet_gold_label.text = "0 G"
	_wallet_gold_label.add_theme_font_size_override("font_size", 24)
	_wallet_gold_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.45))
	_wallet_gold_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	wallet_vb.add_child(_wallet_gold_label)

	var bank_panel := PanelContainer.new()
	bank_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	WindowSkinHelper.apply_window_style(bank_panel, 14.0, 10.0, 14.0, 10.0)
	balance_row.add_child(bank_panel)

	var bank_vb := VBoxContainer.new()
	bank_vb.add_theme_constant_override("separation", 4)
	bank_panel.add_child(bank_vb)

	var bank_hdr := Label.new()
	bank_hdr.text = "銀行の預金額"
	bank_hdr.add_theme_font_size_override("font_size", 13)
	bank_hdr.add_theme_color_override("font_color", Color(0.76, 0.96, 0.86))
	bank_vb.add_child(bank_hdr)

	_bank_gold_label = Label.new()
	_bank_gold_label.text = "0 G"
	_bank_gold_label.add_theme_font_size_override("font_size", 24)
	_bank_gold_label.add_theme_color_override("font_color", Color(0.58, 0.96, 0.78))
	_bank_gold_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bank_vb.add_child(_bank_gold_label)

	# 3. フィードバック帯
	var fb_panel := PanelContainer.new()
	WindowSkinHelper.apply_window_style(fb_panel, 12.0, 8.0, 12.0, 8.0)
	root_vbox.add_child(fb_panel)

	_feedback_label = Label.new()
	_feedback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback_label.add_theme_font_size_override("font_size", 14)
	fb_panel.add_child(_feedback_label)

	# 4. 金額操作パネル
	var op_panel := PanelContainer.new()
	op_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	WindowSkinHelper.apply_window_style(op_panel, 18.0, 14.0, 18.0, 14.0)
	root_vbox.add_child(op_panel)

	var op_vb := VBoxContainer.new()
	op_vb.add_theme_constant_override("separation", 10)
	op_panel.add_child(op_vb)

	_mode_header_label = Label.new()
	_mode_header_label.text = "預け入れ金額の指定"
	_mode_header_label.add_theme_font_size_override("font_size", 17)
	_mode_header_label.add_theme_color_override("font_color", Color(0.75, 0.92, 1.0))
	op_vb.add_child(_mode_header_label)

	_amount_value_label = Label.new()
	_amount_value_label.text = "0 G"
	_amount_value_label.add_theme_font_size_override("font_size", 28)
	_amount_value_label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.72))
	_amount_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	op_vb.add_child(_amount_value_label)

	_preview_label = Label.new()
	_preview_label.text = ""
	_preview_label.add_theme_font_size_override("font_size", 13)
	_preview_label.add_theme_color_override("font_color", Color(0.84, 0.90, 0.98))
	_preview_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	op_vb.add_child(_preview_label)

	op_vb.add_child(HSeparator.new())

	# 減算行
	var minus_row := HBoxContainer.new()
	minus_row.alignment = BoxContainer.ALIGNMENT_CENTER
	minus_row.add_theme_constant_override("separation", 8)
	op_vb.add_child(minus_row)

	# 加算行
	var plus_row := HBoxContainer.new()
	plus_row.alignment = BoxContainer.ALIGNMENT_CENTER
	plus_row.add_theme_constant_override("separation", 8)
	op_vb.add_child(plus_row)

	_amount_row_minus.clear()
	_amount_row_plus.clear()

	var add_amt_btn := func(row: HBoxContainer, target_arr: Array[Button], mode: String, mult: int) -> void:
		var b := Button.new()
		b.custom_minimum_size = Vector2(96, 38)
		b.focus_mode = Control.FOCUS_ALL
		b.set_meta(&"bank_btn_mode", mode)
		b.set_meta(&"bank_btn_mult", mult)
		_bind_bank_button_se(b, func() -> void:
			_focus_phase = BankFocusPhase.AMOUNT
			_apply_phase_focus_modes()
		)
		b.pressed.connect(func() -> void:
			_on_amount_step_pressed(mode, mult)
		)
		row.add_child(b)
		target_arr.append(b)

	add_amt_btn.call(minus_row, _amount_row_minus, "min", 0)
	add_amt_btn.call(minus_row, _amount_row_minus, "delta", -10000)
	add_amt_btn.call(minus_row, _amount_row_minus, "delta", -1000)
	add_amt_btn.call(minus_row, _amount_row_minus, "delta", -100)
	add_amt_btn.call(minus_row, _amount_row_minus, "delta", -10)
	add_amt_btn.call(minus_row, _amount_row_minus, "delta", -1)

	add_amt_btn.call(plus_row, _amount_row_plus, "delta", 1)
	add_amt_btn.call(plus_row, _amount_row_plus, "delta", 10)
	add_amt_btn.call(plus_row, _amount_row_plus, "delta", 100)
	add_amt_btn.call(plus_row, _amount_row_plus, "delta", 1000)
	add_amt_btn.call(plus_row, _amount_row_plus, "delta", 10000)
	add_amt_btn.call(plus_row, _amount_row_plus, "max", 0)

	_exec_btn = Button.new()
	_exec_btn.name = "BankExecButton"
	_exec_btn.custom_minimum_size = Vector2(0, 46)
	_exec_btn.focus_mode = Control.FOCUS_ALL
	_bind_bank_button_se(_exec_btn, func() -> void:
		_focus_phase = BankFocusPhase.AMOUNT
		_apply_phase_focus_modes()
	)
	_exec_btn.pressed.connect(_execute_bank_transaction)
	op_vb.add_child(_exec_btn)

	_update_command_focus_neighbors()


func _on_amount_step_pressed(mode: String, mult: int) -> void:
	_max_amount = _compute_max_amount_for_current_tab()
	if _max_amount <= 0:
		_play_bank_se(AudioManager.SYSTEM_SE_KIND_BUZZER)
		return
	_play_bank_se(AudioManager.SYSTEM_SE_KIND_OK)
	match mode:
		"min":
			_amount = _deposit_unit
		"max":
			_amount = _max_amount
		_:
			var delta := mult * _deposit_unit
			var next_val := clampi(_amount + delta, _deposit_unit, _max_amount)
			next_val = int(next_val / _deposit_unit) * _deposit_unit
			_amount = clampi(next_val, _deposit_unit, _max_amount)
	_refresh_amount_ui()


func _refresh_all() -> void:
	if _session == null:
		return
	var unit := _session.get_currency_unit()
	var mode_suffix := ""
	if _allow_deposit and not _allow_withdraw:
		mode_suffix = "（預入専用）"
	elif not _allow_deposit and _allow_withdraw:
		mode_suffix = "（引出専用）"
	elif not _allow_deposit and not _allow_withdraw:
		mode_suffix = "（閲覧専用）"
	_title_label.text = _bank_name + mode_suffix

	_deposit_tab_btn.disabled = not _allow_deposit
	WindowSkinHelper.apply_runtime_button_style(_deposit_tab_btn, _current_tab == BankTab.DEPOSIT and _allow_deposit, not _allow_deposit, 10.0, 4.0, 10.0, 4.0)
	_withdraw_tab_btn.disabled = not _allow_withdraw
	WindowSkinHelper.apply_runtime_button_style(_withdraw_tab_btn, _current_tab == BankTab.WITHDRAW and _allow_withdraw, not _allow_withdraw, 10.0, 4.0, 10.0, 4.0)
	_update_command_focus_neighbors()

	_wallet_gold_label.text = "%d %s" % [_session.gold, unit]
	_bank_gold_label.text = "%d %s" % [_session.get_bank_gold(), unit]

	_max_amount = _compute_max_amount_for_current_tab()
	if _max_amount >= _deposit_unit:
		if _amount < _deposit_unit or _amount > _max_amount:
			_amount = clampi(int(_amount / _deposit_unit) * _deposit_unit, _deposit_unit, _max_amount)
			if _amount < _deposit_unit:
				_amount = _deposit_unit
	else:
		_amount = 0

	_refresh_amount_ui()


func _refresh_amount_ui() -> void:
	if _session == null:
		return
	var unit := _session.get_currency_unit()
	var unit_note := ("（%d %s 単位）" % [_deposit_unit, unit]) if _deposit_unit > 1 else ""
	if not _allow_deposit and not _allow_withdraw:
		_mode_header_label.text = "残高確認のみ（預け入れ・引き出しはできません）"
	elif _current_tab == BankTab.DEPOSIT:
		_mode_header_label.text = "預け入れ金額%s   [最大: %d %s]" % [unit_note, _max_amount, unit]
	else:
		_mode_header_label.text = "引き出し金額%s   [最大: %d %s]" % [unit_note, _max_amount, unit]

	_amount_value_label.text = "%d %s" % [_amount, unit]

	if not _allow_deposit and not _allow_withdraw:
		_preview_label.text = "この窓口では残高確認のみ行えます。"
	elif _max_amount > 0 and _amount > 0:
		var after_wallet := (_session.gold - _amount) if _current_tab == BankTab.DEPOSIT else (_session.gold + _amount)
		var after_bank := (_session.get_bank_gold() + _amount) if _current_tab == BankTab.DEPOSIT else (_session.get_bank_gold() - _amount)
		_preview_label.text = "取引後見込み → 所持金: %d %s   /   預金額: %d %s" % [after_wallet, unit, after_bank, unit]
	else:
		_preview_label.text = "取引可能な金額がありません。"

	var step_disabled := (_max_amount <= 0)
	for arr in [_amount_row_minus, _amount_row_plus]:
		for b: Button in arr:
			if b == null or not is_instance_valid(b):
				continue
			var mode := str(b.get_meta(&"bank_btn_mode", "delta"))
			var mult := int(b.get_meta(&"bank_btn_mult", 0))
			if mode == "min":
				b.text = "最小"
			elif mode == "max":
				b.text = "全額"
			else:
				var step_val := mult * _deposit_unit
				b.text = "+%d" % step_val if step_val > 0 else "%d" % step_val
			b.disabled = step_disabled
			WindowSkinHelper.apply_runtime_button_style(b, false, b.disabled, 6.0, 4.0, 6.0, 4.0)

	var can_exec := (_amount > 0 and _amount <= _max_amount)
	if _current_tab == BankTab.DEPOSIT:
		_exec_btn.text = "預ける（%d %s）" % [_amount, unit]
		_exec_btn.disabled = (not _allow_deposit or not can_exec)
	else:
		_exec_btn.text = "引き出す（%d %s）" % [_amount, unit]
		_exec_btn.disabled = (not _allow_withdraw or not can_exec)
	WindowSkinHelper.apply_runtime_button_style(_exec_btn, false, _exec_btn.disabled, 10.0, 6.0, 10.0, 6.0)

	_update_amount_focus_neighbors()
	_apply_phase_focus_modes()


func _execute_bank_transaction() -> void:
	if _session == null:
		return
	var res: Dictionary
	if _current_tab == BankTab.DEPOSIT:
		res = _session.deposit_bank_gold(_amount)
	else:
		res = _session.withdraw_bank_gold(_amount)
	var ok := bool(res.get("ok", false))
	_play_bank_se(AudioManager.SYSTEM_SE_KIND_SHOP if ok else AudioManager.SYSTEM_SE_KIND_BUZZER)
	_set_feedback(str(res.get("message", "")), not ok)
	_reset_amount_for_current_tab()
	_refresh_all()

	if _max_amount <= 0:
		var cmd_btn := _withdraw_tab_btn if (_current_tab == BankTab.WITHDRAW and _allow_withdraw) else _deposit_tab_btn
		_focus_command_phase(cmd_btn, true)
	else:
		_focus_amount_phase(true)
