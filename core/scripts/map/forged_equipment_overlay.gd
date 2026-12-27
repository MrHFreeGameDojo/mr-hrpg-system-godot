extends Control
class_name ForgedEquipmentOverlay

## 錬成装備の「リサイクル（3→1）」「再錬成（追加効果再抽選）」「分解（破棄→アイテム獲得）」用専用UIオーバーレイ。

signal finished(result: Dictionary)

var _session: MapRuntimeSession = null
var _mode: String = "recycle" # "recycle" | "reforge" | "salvage"
var _selected_ids: Array[String] = []

var _panel: PanelContainer = null
var _title_label: Label = null
var _info_label: Label = null
var _feedback_label: Label = null
var _list_vbox: VBoxContainer = null
var _detail_label: Label = null
var _exec_btn: Button = null
var _cancel_btn: Button = null
var _confirm_dialog: ConfirmationDialog = null
var _item_buttons: Array[Button] = []
var _last_input_was_pointer: bool = false
var _suppress_cursor_se: bool = false
var _last_focused_ctrl: Control = null
var _confirm_restore_btn: Control = null
var _confirm_last_btn: Button = null


func _init() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	_track_input_device(event)


func _play_se(kind: String) -> void:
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


func _bind_button_focus_se(btn: Button, on_focus_callback: Callable = Callable()) -> void:
	if btn == null:
		return
	btn.set_meta(&"system_se_kind", "none")
	btn.set_meta(&"system_cursor_se", false)
	btn.focus_entered.connect(func() -> void:
		var prev := _last_focused_ctrl
		_last_focused_ctrl = btn
		if not _suppress_cursor_se and not _last_input_was_pointer and prev != null and is_instance_valid(prev) and prev != btn:
			_play_se(AudioManager.SYSTEM_SE_KIND_CURSOR)
		if on_focus_callback.is_valid():
			on_focus_callback.call()
	)


func _grab_focus_quiet(ctrl: Control) -> void:
	if ctrl == null or not is_instance_valid(ctrl) or not ctrl.is_inside_tree():
		return
	var prev_suppress := _suppress_cursor_se
	_suppress_cursor_se = true
	ctrl.grab_focus()
	_last_focused_ctrl = ctrl
	_suppress_cursor_se = prev_suppress


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.0, 0.0, 0.0, 0.62)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(780, 520)
	WindowSkinHelper.apply_window_style(_panel, 16.0, 14.0, 16.0, 14.0)
	center.add_child(_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_panel.add_child(vb)

	_title_label = Label.new()
	_title_label.add_theme_font_size_override("font_size", 20)
	_title_label.add_theme_color_override("font_color", Color(0.80, 0.92, 1.0))
	vb.add_child(_title_label)

	_info_label = Label.new()
	_info_label.add_theme_font_size_override("font_size", 13)
	_info_label.modulate = Color(0.86, 0.92, 0.98)
	_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_info_label)

	var hsplit := HBoxContainer.new()
	hsplit.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hsplit.add_theme_constant_override("separation", 12)
	vb.add_child(hsplit)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	hsplit.add_child(scroll)

	_list_vbox = VBoxContainer.new()
	_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_vbox.add_theme_constant_override("separation", 6)
	scroll.add_child(_list_vbox)

	var detail_panel := PanelContainer.new()
	detail_panel.custom_minimum_size = Vector2(260, 0)
	detail_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	WindowSkinHelper.apply_window_style(detail_panel, 10.0, 8.0, 10.0, 8.0)
	hsplit.add_child(detail_panel)

	var detail_vb := VBoxContainer.new()
	detail_vb.add_theme_constant_override("separation", 6)
	detail_panel.add_child(detail_vb)

	var d_hdr := Label.new()
	d_hdr.text = "選択中装備の詳細"
	d_hdr.add_theme_color_override("font_color", Color(1.0, 0.92, 0.65))
	detail_vb.add_child(d_hdr)

	_detail_label = Label.new()
	_detail_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_label.add_theme_font_size_override("font_size", 13)
	detail_vb.add_child(_detail_label)

	_feedback_label = Label.new()
	_feedback_label.add_theme_font_size_override("font_size", 13)
	_feedback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_feedback_label)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_END
	btn_row.add_theme_constant_override("separation", 10)
	vb.add_child(btn_row)

	_exec_btn = Button.new()
	_exec_btn.custom_minimum_size = Vector2(180, 40)
	_bind_button_focus_se(_exec_btn)
	_exec_btn.pressed.connect(_on_exec_pressed)
	btn_row.add_child(_exec_btn)

	_cancel_btn = Button.new()
	_cancel_btn.text = "閉じる"
	_cancel_btn.custom_minimum_size = Vector2(120, 40)
	_bind_button_focus_se(_cancel_btn)
	_cancel_btn.pressed.connect(func() -> void:
		_play_se(AudioManager.SYSTEM_SE_KIND_CANCEL)
		_close({ "ok": false, "cancelled": true })
	)
	btn_row.add_child(_cancel_btn)

	_confirm_dialog = ConfirmationDialog.new()
	_confirm_dialog.title = "実行確認"
	_confirm_dialog.ok_button_text = "実行する"
	_confirm_dialog.cancel_button_text = "キャンセル"
	_confirm_dialog.confirmed.connect(_perform_confirmed_action)
	_confirm_dialog.canceled.connect(func() -> void:
		_play_se(AudioManager.SYSTEM_SE_KIND_CANCEL)
		_restore_focus_after_dialog()
	)
	_confirm_dialog.window_input.connect(_on_confirm_dialog_window_input)
	_bind_confirm_dialog_button_se(_confirm_dialog.get_ok_button())
	_bind_confirm_dialog_button_se(_confirm_dialog.get_cancel_button())
	add_child(_confirm_dialog)


func _on_confirm_dialog_window_input(event: InputEvent) -> void:
	_track_input_device(event)


func _track_input_device(event: InputEvent) -> void:
	if event is InputEventMouseButton or event is InputEventMouseMotion or event is InputEventScreenTouch or event is InputEventScreenDrag:
		_last_input_was_pointer = true
	elif event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion:
		if event is InputEventKey and not (event as InputEventKey).pressed:
			return
		if event is InputEventJoypadButton and not (event as InputEventJoypadButton).pressed:
			return
		_last_input_was_pointer = false
		if event.is_action_pressed(&"ui_accept", false) or event.is_action_pressed(&"ui_cancel", false):
			_suppress_cursor_se = true
		elif event.is_action_pressed(&"ui_up", true) or event.is_action_pressed(&"ui_down", true) or event.is_action_pressed(&"ui_left", true) or event.is_action_pressed(&"ui_right", true) or event.is_action_pressed(&"ui_focus_next", true) or event.is_action_pressed(&"ui_focus_prev", true):
			_suppress_cursor_se = false


func _bind_confirm_dialog_button_se(btn: Button) -> void:
	if btn == null:
		return
	btn.set_meta(&"system_se_kind", "none")
	btn.set_meta(&"system_cursor_se", false)
	btn.focus_entered.connect(func() -> void:
		var prev := _confirm_last_btn
		_confirm_last_btn = btn
		if not _suppress_cursor_se and not _last_input_was_pointer and prev != null and is_instance_valid(prev) and prev != btn:
			_play_se(AudioManager.SYSTEM_SE_KIND_CURSOR)
	)


func _find_item_button_index(fid: String) -> int:
	if fid.is_empty():
		return -1
	for i in range(_item_buttons.size()):
		var b := _item_buttons[i]
		if b != null and is_instance_valid(b) and str(b.get_meta(&"instance_id", "")) == fid:
			return i
	return -1


func _restore_focus_after_dialog() -> void:
	var target: Control = _confirm_restore_btn
	if target == null or not is_instance_valid(target) or not target.visible:
		target = _exec_btn if (_exec_btn != null and _exec_btn.visible) else _cancel_btn
	_grab_focus_quiet(target)
	call_deferred("_ensure_focus_target_deferred", target)


func _ensure_focus_target_deferred(target: Control) -> void:
	if not visible or (_confirm_dialog != null and _confirm_dialog.visible):
		return
	if target != null and is_instance_valid(target) and target.is_inside_tree() and target.visible:
		var vp := get_viewport()
		var cur := vp.gui_get_focus_owner() if vp != null else null
		if cur == null or not is_ancestor_of(cur):
			_grab_focus_quiet(target)


func open(session: MapRuntimeSession, mode: String) -> void:
	_session = session
	_mode = mode if mode in ["recycle", "reforge", "salvage"] else "recycle"
	_selected_ids.clear()
	_feedback_label.text = ""
	_last_focused_ctrl = null
	_last_input_was_pointer = false
	_suppress_cursor_se = true
	visible = true
	match _mode:
		"recycle":
			_title_label.text = "錬成装備リサイクル（素材3個 → 新1個）"
			_exec_btn.text = "リサイクル実行"
		"reforge":
			_title_label.text = "錬成装備 再錬成（追加効果再抽選）"
			_exec_btn.text = "再錬成する"
		"salvage":
			_title_label.text = "錬成装備 分解（アイテム変換）"
			_exec_btn.text = "分解する"
	_rebuild_list("", 0, true)
	_suppress_cursor_se = false


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if _confirm_dialog != null and _confirm_dialog.visible:
		return
	if event.is_action_pressed("ui_cancel", false):
		_play_se(AudioManager.SYSTEM_SE_KIND_CANCEL)
		get_viewport().set_input_as_handled()
		_close({ "ok": false, "cancelled": true })


func _rebuild_list(focus_instance_id: String = "", fallback_idx: int = -1, grab_focus_now: bool = false) -> void:
	_item_buttons.clear()
	for child in _list_vbox.get_children():
		_list_vbox.remove_child(child)
		child.queue_free()

	if _session == null:
		return

	var cnt := _session.get_forged_equipment_count()
	var lim := _session.get_forged_equipment_limit()
	match _mode:
		"recycle":
			_info_label.text = "所持中の非装備錬成装備を3つ選択してください（選択中: %d / 3）。所持数: %d / %d" % [_selected_ids.size(), cnt, lim]
		"reforge":
			_info_label.text = "再錬成する非装備錬成装備を1つ選択してください。所持数: %d / %d" % [cnt, lim]
		"salvage":
			_info_label.text = "分解する非装備錬成装備を1つ選択してください（破棄して素材アイテムを獲得）。所持数: %d / %d" % [cnt, lim]

	var all_inst := _session.get_all_forged_instances()
	if all_inst.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "錬成装備を所持していません。"
		_list_vbox.add_child(empty_lbl)
	else:
		for inst: ForgedEquipmentInstance in all_inst:
			var fid := inst.instance_id
			var equipped := _session.is_forged_instance_equipped(fid)
			var is_sel := _selected_ids.has(fid)
			var prefix := "【選択中】" if is_sel else ("【装備中】" if equipped else "")
			var btn := Button.new()
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.custom_minimum_size = Vector2(0, 38)
			btn.text = "%s%s" % [prefix, _session.get_forged_instance_display_name(inst)]
			btn.set_meta(&"instance_id", fid)
			btn.focus_mode = Control.FOCUS_ALL
			WindowSkinHelper.apply_runtime_button_style(btn, is_sel, equipped, 8.0, 4.0, 8.0, 4.0)
			btn.pressed.connect(func() -> void:
				if equipped:
					_play_se(AudioManager.SYSTEM_SE_KIND_BUZZER)
					_set_feedback("装備中の錬成装備は選択できません。先に装備を外してください。", true)
					return
				_toggle_select(fid)
			)
			_bind_button_focus_se(btn, func() -> void:
				_update_detail_preview(inst)
			)
			_list_vbox.add_child(btn)
			_item_buttons.append(btn)

	if not _selected_ids.is_empty():
		_update_detail_preview(_session.get_forged_instance(_selected_ids[_selected_ids.size() - 1]))
	elif not all_inst.is_empty():
		_update_detail_preview(all_inst[0])
	else:
		_detail_label.text = ""

	var ready := (_selected_ids.size() == 3) if _mode == "recycle" else (_selected_ids.size() == 1)
	WindowSkinHelper.apply_runtime_button_style(_exec_btn, ready, not ready, 10.0, 4.0, 10.0, 4.0)

	if grab_focus_now:
		var target_btn: Control = null
		if not focus_instance_id.is_empty():
			var idx := _find_item_button_index(focus_instance_id)
			if idx >= 0:
				target_btn = _item_buttons[idx]
		if target_btn == null and not _item_buttons.is_empty():
			var use_idx := clampi(fallback_idx, 0, _item_buttons.size() - 1) if fallback_idx >= 0 else 0
			target_btn = _item_buttons[use_idx]
		if target_btn == null:
			target_btn = _cancel_btn
		_grab_focus_quiet(target_btn)
		call_deferred("_ensure_focus_target_deferred", target_btn)


func _toggle_select(fid: String) -> void:
	var prev_idx := _find_item_button_index(fid)
	if _mode == "recycle":
		if _selected_ids.has(fid):
			_selected_ids.erase(fid)
			_play_se(AudioManager.SYSTEM_SE_KIND_CANCEL)
		elif _selected_ids.size() < 3:
			_selected_ids.append(fid)
			_play_se(AudioManager.SYSTEM_SE_KIND_OK)
		else:
			_play_se(AudioManager.SYSTEM_SE_KIND_BUZZER)
			_set_feedback("リサイクル素材は最大3つまで選択できます。", true)
			return
	else:
		if _selected_ids.has(fid):
			_selected_ids.clear()
			_play_se(AudioManager.SYSTEM_SE_KIND_CANCEL)
		else:
			_selected_ids = [fid]
			_play_se(AudioManager.SYSTEM_SE_KIND_OK)
	_rebuild_list(fid, prev_idx, true)


func _update_detail_preview(inst: ForgedEquipmentInstance) -> void:
	if _session == null or inst == null:
		_detail_label.text = ""
		return
	var text := _session.get_forged_instance_display_name(inst) + "\n"
	text += _session.get_forged_instance_detail_text(inst)
	var base_eq := _session.get_equipment_data(inst.base_equipment_id)
	if base_eq != null:
		if _mode == "reforge":
			var req_cnt := base_eq.calculate_reforge_item_count(inst.equip_level)
			var req_id := base_eq.reforge_item_id.strip_edges()
			if not req_id.is_empty() and req_cnt > 0:
				var it := _session.get_item_data(req_id)
				var iname := it.display_name if it != null else req_id
				text += "\n\n再錬成コスト: %s × %d（所持: %d）" % [iname, req_cnt, _session.get_item_count(req_id)]
			else:
				text += "\n\n再錬成コスト: なし"
		elif _mode == "salvage":
			var gain_cnt := base_eq.calculate_salvage_item_count(inst.equip_level)
			var gain_id := base_eq.salvage_item_id.strip_edges()
			if not gain_id.is_empty() and gain_cnt > 0:
				var it := _session.get_item_data(gain_id)
				var iname := it.display_name if it != null else gain_id
				text += "\n\n分解獲得: %s × %d" % [iname, gain_cnt]
			else:
				text += "\n\n分解獲得: なし"
	_detail_label.text = text


func _set_feedback(msg: String, is_err: bool) -> void:
	_feedback_label.text = msg
	_feedback_label.add_theme_color_override("font_color", Color(1.0, 0.48, 0.45) if is_err else Color(0.65, 0.98, 0.75))


func _on_exec_pressed() -> void:
	if _session == null:
		return
	var ready := (_selected_ids.size() == 3) if _mode == "recycle" else (_selected_ids.size() == 1)
	if not ready:
		_play_se(AudioManager.SYSTEM_SE_KIND_BUZZER)
		_set_feedback("対象装備を必要数選択してください。", true)
		return
	_play_se(AudioManager.SYSTEM_SE_KIND_OK)
	if _mode == "recycle":
		_confirm_dialog.dialog_text = "選択した3つの錬成装備を消費して、新たな錬成装備を1つ生成しますか？"
	elif _mode == "reforge":
		_confirm_dialog.dialog_text = "選択した錬成装備の追加効果を再抽選しますか？"
	else:
		_confirm_dialog.dialog_text = "選択した錬成装備を分解（破棄）しますか？\nこの操作は取り消せません。"
	_confirm_restore_btn = _exec_btn
	_confirm_last_btn = null
	_confirm_dialog.popup_centered()


func _perform_confirmed_action() -> void:
	if _session == null:
		return
	var target_fid := _selected_ids[0] if not _selected_ids.is_empty() else ""
	var prev_idx := _find_item_button_index(target_fid)
	var res: Dictionary = {}
	match _mode:
		"recycle":
			res = _session.recycle_forged_instances(_selected_ids)
		"reforge":
			res = _session.reforge_forged_instance(_selected_ids[0])
		"salvage":
			res = _session.salvage_forged_instance(_selected_ids[0])
	if bool(res.get("ok", false)):
		_play_se(AudioManager.SYSTEM_SE_KIND_OK)
		_selected_ids.clear()
		_set_feedback(str(res.get("message", "")), false)
		var focus_id := target_fid if _mode == "reforge" else ""
		var fallback := maxi(0, prev_idx)
		_rebuild_list(focus_id, fallback, true)
	else:
		_play_se(AudioManager.SYSTEM_SE_KIND_BUZZER)
		_set_feedback(str(res.get("message", "")), true)
		_restore_focus_after_dialog()


func _close(result: Dictionary) -> void:
	visible = false
	_last_focused_ctrl = null
	_confirm_restore_btn = null
	_confirm_last_btn = null
	finished.emit(result)
