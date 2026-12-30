extends Control
class_name PartyFormationOverlay

## イベントコマンド「パーティ編成の実行」から呼び出されるゲーム内パーティ編成画面。
## 戦闘メンバー（最大人数枠）と控えメンバーの入れ替え・参加・外しを行う。
## ・戦闘メンバーが0人にならないように制御する。
## ・編成不可（固定）メンバーを選択・決定した時は入れ替えを行わずブザー（エラー音）を鳴らす。

signal closed()

var _session: MapRuntimeSession = null
var _selected_zone: String = "" # "" | "party" | "standby"
var _selected_index: int = -1

var _header_title: Label = null
var _count_label: Label = null
var _feedback_label: Label = null
var _close_btn: Button = null
var _party_scroll: ScrollContainer = null
var _party_list_box: VBoxContainer = null
var _standby_scroll: ScrollContainer = null
var _standby_list_box: VBoxContainer = null
var _party_buttons: Array[Button] = []
var _standby_buttons: Array[Button] = []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 45
	visible = false
	_build_ui()
	preload("res://core/scripts/common/touch_ui_helper.gd").apply_scrollbar_theme(self)
	preload("res://core/scripts/common/system_se_ui_helper.gd").attach_to_scene(self)


func open_formation(session: MapRuntimeSession) -> void:
	_session = session
	_selected_zone = ""
	_selected_index = -1
	visible = true
	_set_feedback("入れ替えるメンバーを選択してください（キャンセルで選択解除／編成終了）。", false)
	_rebuild_lists()
	_focus_initial_button()


func close_formation() -> void:
	visible = false
	_selected_zone = ""
	_selected_index = -1
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if GameOptionsManager.is_cancel_pressed_event(event, false):
		_play_se(AudioManager.SYSTEM_SE_KIND_CANCEL)
		if not _selected_zone.is_empty():
			_selected_zone = ""
			_selected_index = -1
			_set_feedback("選択を解除しました。", false)
			_rebuild_lists()
			_focus_initial_button()
		else:
			close_formation()
		get_viewport().set_input_as_handled()


func _play_se(kind: String) -> void:
	var sys_db: GameSystemDatabase = _session.system_db if _session != null else null
	var se_db: AudioDatabase = _session.se_db if _session != null else null
	match kind:
		AudioManager.SYSTEM_SE_KIND_OK:
			AudioManager.play_system_ok(sys_db, se_db)
		AudioManager.SYSTEM_SE_KIND_CANCEL:
			AudioManager.play_system_cancel(sys_db, se_db)
		AudioManager.SYSTEM_SE_KIND_BUZZER:
			AudioManager.play_system_buzzer(sys_db, se_db)
		AudioManager.SYSTEM_SE_KIND_CURSOR:
			AudioManager.play_system_cursor(sys_db, se_db)


func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.03, 0.05, 0.09, 0.84)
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

	# ヘッダー
	var header_panel := PanelContainer.new()
	WindowSkinHelper.apply_window_style(header_panel, 8.0, 6.0, 8.0, 6.0)
	root_vbox.add_child(header_panel)
	var h_pad := MarginContainer.new()
	h_pad.add_theme_constant_override("margin_left", 14)
	h_pad.add_theme_constant_override("margin_top", 8)
	h_pad.add_theme_constant_override("margin_right", 14)
	h_pad.add_theme_constant_override("margin_bottom", 8)
	header_panel.add_child(h_pad)

	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 12)
	h_pad.add_child(header_row)

	_header_title = Label.new()
	_header_title.text = "パーティ編成"
	_header_title.add_theme_font_size_override("font_size", 22)
	_header_title.add_theme_color_override("font_color", Color(0.75, 0.92, 1.0))
	_header_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_row.add_child(_header_title)

	_count_label = Label.new()
	_count_label.text = "戦闘メンバー: 0 / 4"
	_count_label.add_theme_font_size_override("font_size", 15)
	_count_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.65))
	header_row.add_child(_count_label)

	_close_btn = Button.new()
	_close_btn.name = "PartyFormationCloseButton"
	_close_btn.text = "編成完了"
	_close_btn.custom_minimum_size = Vector2(120, 38)
	_close_btn.set_meta(&"system_se_kind", "none")
	WindowSkinHelper.apply_runtime_button_style(_close_btn, false, false, 10.0, 4.0, 10.0, 4.0)
	_close_btn.pressed.connect(func() -> void:
		_play_se(AudioManager.SYSTEM_SE_KIND_OK)
		close_formation()
	)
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

	# 左右2ペイン（左: 戦闘メンバー / 右: 控えメンバー）
	var split := HBoxContainer.new()
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 12)
	root_vbox.add_child(split)

	var left_panel := PanelContainer.new()
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	WindowSkinHelper.apply_window_style(left_panel, 8.0, 8.0, 8.0, 8.0)
	split.add_child(left_panel)

	var left_pad := MarginContainer.new()
	left_pad.add_theme_constant_override("margin_left", 10)
	left_pad.add_theme_constant_override("margin_top", 10)
	left_pad.add_theme_constant_override("margin_right", 10)
	left_pad.add_theme_constant_override("margin_bottom", 10)
	left_panel.add_child(left_pad)

	var left_vb := VBoxContainer.new()
	left_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_vb.add_theme_constant_override("separation", 8)
	left_pad.add_child(left_vb)

	var left_hdr := Label.new()
	left_hdr.text = "戦闘メンバー（バトル参加）"
	left_hdr.add_theme_font_size_override("font_size", 16)
	left_hdr.add_theme_color_override("font_color", Color(0.68, 0.90, 1.0))
	left_vb.add_child(left_hdr)

	_party_scroll = ScrollContainer.new()
	_party_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_party_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_party_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_vb.add_child(_party_scroll)

	_party_list_box = VBoxContainer.new()
	_party_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_party_list_box.add_theme_constant_override("separation", 6)
	_party_scroll.add_child(_party_list_box)
	WindowSkinHelper.attach_scroll_arrows(_party_scroll, left_panel)

	var right_panel := PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	WindowSkinHelper.apply_window_style(right_panel, 8.0, 8.0, 8.0, 8.0)
	split.add_child(right_panel)

	var right_pad := MarginContainer.new()
	right_pad.add_theme_constant_override("margin_left", 10)
	right_pad.add_theme_constant_override("margin_top", 10)
	right_pad.add_theme_constant_override("margin_right", 10)
	right_pad.add_theme_constant_override("margin_bottom", 10)
	right_panel.add_child(right_pad)

	var right_vb := VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vb.add_theme_constant_override("separation", 8)
	right_pad.add_child(right_vb)

	var right_hdr := Label.new()
	right_hdr.text = "控えメンバー（待機）"
	right_hdr.add_theme_font_size_override("font_size", 16)
	right_hdr.add_theme_color_override("font_color", Color(0.86, 0.90, 0.72))
	right_vb.add_child(right_hdr)

	_standby_scroll = ScrollContainer.new()
	_standby_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_standby_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_standby_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right_vb.add_child(_standby_scroll)

	_standby_list_box = VBoxContainer.new()
	_standby_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_standby_list_box.add_theme_constant_override("separation", 6)
	_standby_scroll.add_child(_standby_list_box)
	WindowSkinHelper.attach_scroll_arrows(_standby_scroll, right_panel)


func _set_feedback(msg: String, is_error: bool) -> void:
	if _feedback_label == null:
		return
	_feedback_label.text = msg
	_feedback_label.modulate = Color(1.0, 0.55, 0.55) if is_error else Color(0.84, 0.95, 1.0)


func _format_member_button_text(prefix: String, m: BattlerState, is_locked: bool, is_selected: bool) -> String:
	var lock_tag := " [固定]" if is_locked else ""
	var sel_tag := " ◀選択中" if is_selected else ""
	return "%s %s%s%s  |  Lv.%d  HP %d/%d  MP %d/%d" % [
		prefix,
		m.get_display_name(),
		lock_tag,
		sel_tag,
		m.get_level(),
		m.get_current_hp(),
		m.get_max_hp(),
		m.get_current_mp(),
		m.get_max_mp(),
	]


func _rebuild_lists() -> void:
	if _party_list_box == null or _standby_list_box == null:
		return
	for c in _party_list_box.get_children():
		_party_list_box.remove_child(c)
		c.queue_free()
	for c in _standby_list_box.get_children():
		_standby_list_box.remove_child(c)
		c.queue_free()
	_party_buttons.clear()
	_standby_buttons.clear()

	if _session == null:
		return

	var max_party := _session.get_max_party_members()
	var standby_list := _session.get_standby_members()
	if _count_label != null:
		_count_label.text = "戦闘メンバー: %d / %d  |  控え: %d" % [_session.party.size(), max_party, standby_list.size()]

	# 戦闘メンバー枠
	for i in range(_session.party.size()):
		var m: BattlerState = _session.party[i]
		if m == null:
			continue
		var aid := m.get_source_data().battler_id if m.get_source_data() != null else ""
		var is_locked := _session.is_actor_formation_locked(aid)
		var is_sel := (_selected_zone == "party" and _selected_index == i)
		var btn := Button.new()
		btn.name = "PartySlotButton_%d" % i
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(0, 48)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.set_meta(&"system_se_kind", "none")
		btn.text = _format_member_button_text("[%d]" % (i + 1), m, is_locked, is_sel)
		WindowSkinHelper.apply_runtime_button_style(btn, is_sel, false, 10.0, 6.0, 10.0, 6.0)
		if is_locked:
			btn.add_theme_color_override("font_color", Color(0.95, 0.72, 0.52))
		var idx := i
		btn.pressed.connect(func() -> void:
			_on_slot_pressed("party", idx)
		)
		var b_ref := btn
		btn.focus_entered.connect(func() -> void:
			WindowSkinHelper.ensure_control_visible_in_scroll_safe(_party_scroll, b_ref, b_ref, 4, 4, idx == 0)
		)
		_party_list_box.add_child(btn)
		_party_buttons.append(btn)

	# 戦闘メンバー空き枠（控えから追加する用）
	if _session.party.size() < max_party:
		var empty_p := Button.new()
		empty_p.name = "PartyEmptySlotButton"
		empty_p.alignment = HORIZONTAL_ALIGNMENT_LEFT
		empty_p.custom_minimum_size = Vector2(0, 44)
		empty_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		empty_p.set_meta(&"system_se_kind", "none")
		empty_p.text = "（空き枠：控えメンバーを戦闘へ追加）"
		WindowSkinHelper.apply_runtime_button_style(empty_p, false, false, 10.0, 6.0, 10.0, 6.0)
		empty_p.add_theme_color_override("font_color", Color(0.70, 0.84, 0.96))
		empty_p.pressed.connect(func() -> void:
			_on_slot_pressed("party", -1)
		)
		var ep_ref := empty_p
		empty_p.focus_entered.connect(func() -> void:
			WindowSkinHelper.ensure_control_visible_in_scroll_safe(_party_scroll, ep_ref, ep_ref, 4, 4, _party_buttons.size() == 1)
		)
		_party_list_box.add_child(empty_p)
		_party_buttons.append(empty_p)

	# 控えメンバー枠
	for i in range(standby_list.size()):
		var sm: BattlerState = standby_list[i]
		if sm == null:
			continue
		var said := sm.get_source_data().battler_id if sm.get_source_data() != null else ""
		var is_locked := _session.is_actor_formation_locked(said)
		var is_sel := (_selected_zone == "standby" and _selected_index == i)
		var btn := Button.new()
		btn.name = "StandbySlotButton_%d" % i
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(0, 48)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.set_meta(&"system_se_kind", "none")
		btn.text = _format_member_button_text("[控%d]" % (i + 1), sm, is_locked, is_sel)
		WindowSkinHelper.apply_runtime_button_style(btn, is_sel, false, 10.0, 6.0, 10.0, 6.0)
		if is_locked:
			btn.add_theme_color_override("font_color", Color(0.95, 0.72, 0.52))
		var idx := i
		btn.pressed.connect(func() -> void:
			_on_slot_pressed("standby", idx)
		)
		var b_ref := btn
		btn.focus_entered.connect(func() -> void:
			WindowSkinHelper.ensure_control_visible_in_scroll_safe(_standby_scroll, b_ref, b_ref, 4, 4, idx == 0)
		)
		_standby_list_box.add_child(btn)
		_standby_buttons.append(btn)

	# 控えへ外す枠
	var empty_s := Button.new()
	empty_s.name = "StandbyEmptySlotButton"
	empty_s.alignment = HORIZONTAL_ALIGNMENT_LEFT
	empty_s.custom_minimum_size = Vector2(0, 44)
	empty_s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	empty_s.set_meta(&"system_se_kind", "none")
	empty_s.text = "（空き枠：戦闘メンバーを控えへ移動）"
	WindowSkinHelper.apply_runtime_button_style(empty_s, false, false, 10.0, 6.0, 10.0, 6.0)
	empty_s.add_theme_color_override("font_color", Color(0.84, 0.88, 0.70))
	empty_s.pressed.connect(func() -> void:
		_on_slot_pressed("standby", -1)
	)
	var es_ref := empty_s
	empty_s.focus_entered.connect(func() -> void:
		WindowSkinHelper.ensure_control_visible_in_scroll_safe(_standby_scroll, es_ref, es_ref, 4, 4, _standby_buttons.size() == 1)
	)
	_standby_list_box.add_child(empty_s)
	_standby_buttons.append(empty_s)

	_bind_focus_neighbors()


func _bind_focus_neighbors() -> void:
	for i in range(_party_buttons.size()):
		var b := _party_buttons[i]
		var up_b: Button = _party_buttons[i - 1] if i > 0 else _close_btn
		var dn_b: Button = _party_buttons[i + 1] if i + 1 < _party_buttons.size() else _party_buttons[0]
		b.focus_neighbor_top = b.get_path_to(up_b)
		b.focus_neighbor_bottom = b.get_path_to(dn_b)
		if not _standby_buttons.is_empty():
			var right_b := _standby_buttons[mini(i, _standby_buttons.size() - 1)]
			b.focus_neighbor_right = b.get_path_to(right_b)
			b.focus_neighbor_left = b.get_path_to(b)

	for i in range(_standby_buttons.size()):
		var b := _standby_buttons[i]
		var up_b: Button = _standby_buttons[i - 1] if i > 0 else _close_btn
		var dn_b: Button = _standby_buttons[i + 1] if i + 1 < _standby_buttons.size() else _standby_buttons[0]
		b.focus_neighbor_top = b.get_path_to(up_b)
		b.focus_neighbor_bottom = b.get_path_to(dn_b)
		if not _party_buttons.is_empty():
			var left_b := _party_buttons[mini(i, _party_buttons.size() - 1)]
			b.focus_neighbor_left = b.get_path_to(left_b)
			b.focus_neighbor_right = b.get_path_to(b)

	if _close_btn != null:
		if not _party_buttons.is_empty():
			_close_btn.focus_neighbor_bottom = _close_btn.get_path_to(_party_buttons[0])
		elif not _standby_buttons.is_empty():
			_close_btn.focus_neighbor_bottom = _close_btn.get_path_to(_standby_buttons[0])
		else:
			_close_btn.focus_neighbor_bottom = _close_btn.get_path_to(_close_btn)
		_close_btn.focus_neighbor_top = _close_btn.get_path_to(_close_btn)


func _focus_initial_button(zone: String = "", idx: int = 0) -> void:
	var target: Button = null
	if zone == "standby" and not _standby_buttons.is_empty():
		target = _standby_buttons[clampi(idx, 0, _standby_buttons.size() - 1)]
	elif zone == "party" and not _party_buttons.is_empty():
		target = _party_buttons[clampi(idx, 0, _party_buttons.size() - 1)]
	elif not _party_buttons.is_empty():
		target = _party_buttons[0]
	elif not _standby_buttons.is_empty():
		target = _standby_buttons[0]
	else:
		target = _close_btn
	if target != null and is_instance_valid(target):
		target.grab_focus()


func _get_member_at(zone: String, idx: int) -> BattlerState:
	if _session == null or idx < 0:
		return null
	if zone == "party":
		return _session.party[idx] if idx < _session.party.size() else null
	if zone == "standby":
		var list := _session.get_standby_members()
		return list[idx] if idx < list.size() else null
	return null


func _is_member_locked(m: BattlerState) -> bool:
	if _session == null or m == null or m.get_source_data() == null:
		return false
	return _session.is_actor_formation_locked(m.get_source_data().battler_id)


func _on_slot_pressed(zone: String, idx: int) -> void:
	if _session == null:
		return
	var target_member := _get_member_at(zone, idx)

	# 編成不可（固定）メンバーを選択・決定した時は、入れ替えを行わずブザー（エラー音）を鳴らす
	if target_member != null and _is_member_locked(target_member):
		_play_se(AudioManager.SYSTEM_SE_KIND_BUZZER)
		_set_feedback("%s は編成固定のため変更できません。" % target_member.get_display_name(), true)
		return

	# 1人目の選択
	if _selected_zone.is_empty():
		if target_member == null:
			_play_se(AudioManager.SYSTEM_SE_KIND_BUZZER)
			_set_feedback("先に移動・入れ替えたいメンバーを選択してください。", true)
			return
		_play_se(AudioManager.SYSTEM_SE_KIND_OK)
		_selected_zone = zone
		_selected_index = idx
		_set_feedback("%s を選択中：入れ替え先のメンバーまたは空き枠を選んでください。" % target_member.get_display_name(), false)
		_rebuild_lists()
		_focus_initial_button(zone, idx)
		return

	# 同一スロット再選択で選択解除
	if _selected_zone == zone and _selected_index == idx:
		_play_se(AudioManager.SYSTEM_SE_KIND_CANCEL)
		_selected_zone = ""
		_selected_index = -1
		_set_feedback("選択を解除しました。", false)
		_rebuild_lists()
		_focus_initial_button(zone, maxi(0, idx))
		return

	# 2人目（または空き枠）確定：セッションAPIで検証＆実行
	var res := _session.formation_swap_or_move(_selected_zone, _selected_index, zone, idx)
	if not bool(res.get("ok", false)):
		_play_se(AudioManager.SYSTEM_SE_KIND_BUZZER)
		_set_feedback(str(res.get("message", "この入れ替えは実行できません。")), true)
		return

	_play_se(AudioManager.SYSTEM_SE_KIND_OK)
	_selected_zone = ""
	_selected_index = -1
	_set_feedback(str(res.get("message", "パーティ編成を更新しました。")), false)
	_rebuild_lists()
	_focus_initial_button(zone, maxi(0, idx))
