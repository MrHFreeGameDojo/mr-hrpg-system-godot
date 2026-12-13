extends Control
class_name MapMenuScene

## マップ上で開くメニューのプロトタイプシーン。
## パーティ概要 / アイテム / スキル / 装備 / ステータス / セーブ・ロード / ゲーム終了（タイトルへ戻る）を提供する。
## マップシーン上のオーバーレイとしても、単体シーンとしても起動して動作確認できる。

signal menu_closed()
signal return_to_title_requested()
signal save_loaded(map_context: Dictionary)

enum Section {
	PARTY = 0,
	ITEM = 1,
	SKILL = 2,
	EQUIP = 3,
	STATUS = 4,
	SAVE = 5,
}

var _session: MapRuntimeSession = null
var _map_context: Dictionary = {}
var _current_section: int = Section.PARTY
var _selected_member_idx: int = 0
var _selected_item_id: String = ""
var _selected_skill_idx: int = -1
var _selected_slot_id: String = ""

var _cmd_buttons: Dictionary = {}
var _test_dmg_btn: Button = null
var _info_map_label: Label = null
var _info_gold_label: Label = null
var _info_time_label: Label = null
var _feedback_label: Label = null
var _section_title_label: Label = null
var _content_box: VBoxContainer = null

var _quit_dialog: ConfirmationDialog = null
var _overwrite_save_dialog: ConfirmationDialog = null
var _pending_save_slot: int = -1


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()

	# 単体シーンとして直接起動された場合はセッションを自動初期化して表示
	if _session == null and get_parent() == get_tree().root:
		var standalone_session := MapRuntimeSession.new()
		standalone_session.initialize_from_databases()
		open_menu(standalone_session, {
			"map_name": "単体プレビュー",
			"player_x": 0,
			"player_y": 0,
			"player_dir": MapEventData.Direction.DOWN,
		})


func open_menu(session: MapRuntimeSession, map_context: Dictionary = {}) -> void:
	_session = session
	_map_context = map_context.duplicate(true)
	if _session != null and not _session.party.is_empty():
		_selected_member_idx = clampi(_selected_member_idx, 0, _session.party.size() - 1)
	else:
		_selected_member_idx = 0
	_current_section = Section.PARTY
	_selected_item_id = ""
	_selected_skill_idx = -1
	_selected_slot_id = ""
	visible = true
	_set_feedback("コマンドを選択してください（Esc キーでマップへ戻ります）。", false)
	_refresh_all()


func close_menu() -> void:
	visible = false
	menu_closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE or event.keycode == KEY_X:
			if _quit_dialog != null and _quit_dialog.visible:
				_quit_dialog.hide()
			elif _overwrite_save_dialog != null and _overwrite_save_dialog.visible:
				_overwrite_save_dialog.hide()
			elif _current_section != Section.PARTY:
				_switch_section(Section.PARTY)
			else:
				close_menu()
			get_viewport().set_input_as_handled()


func _build_ui() -> void:
	# 背景の半透明暗幕
	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.03, 0.05, 0.09, 0.78)
	add_child(backdrop)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_bottom", 20)
	add_child(margin)

	var root_hbox := HBoxContainer.new()
	root_hbox.add_theme_constant_override("separation", 14)
	margin.add_child(root_hbox)

	# --- 左サイドバー（コマンド＆情報） ---
	var left_panel := PanelContainer.new()
	left_panel.custom_minimum_size = Vector2(250, 0)
	left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_hbox.add_child(left_panel)

	var left_margin := MarginContainer.new()
	left_margin.add_theme_constant_override("margin_left", 12)
	left_margin.add_theme_constant_override("margin_top", 12)
	left_margin.add_theme_constant_override("margin_right", 12)
	left_margin.add_theme_constant_override("margin_bottom", 12)
	left_panel.add_child(left_margin)

	var left_vbox := VBoxContainer.new()
	left_vbox.add_theme_constant_override("separation", 8)
	left_margin.add_child(left_vbox)

	var title_lbl := Label.new()
	title_lbl.text = "マップメニュー"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 20)
	title_lbl.add_theme_color_override("font_color", Color(0.75, 0.90, 1.0))
	left_vbox.add_child(title_lbl)

	left_vbox.add_child(HSeparator.new())

	var cmd_defs := [
		{ "id": Section.PARTY, "label": "パーティ" },
		{ "id": Section.ITEM, "label": "アイテム" },
		{ "id": Section.SKILL, "label": "スキル" },
		{ "id": Section.EQUIP, "label": "装備" },
		{ "id": Section.STATUS, "label": "ステータス" },
		{ "id": Section.SAVE, "label": "セーブ / ロード" },
	]
	for item in cmd_defs:
		var btn := Button.new()
		btn.text = item["label"]
		btn.custom_minimum_size = Vector2(0, 40)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var sec_id: int = item["id"]
		btn.pressed.connect(func() -> void:
			_switch_section(sec_id)
		)
		left_vbox.add_child(btn)
		_cmd_buttons[sec_id] = btn

	var quit_btn := Button.new()
	quit_btn.text = "ゲーム終了（タイトルへ）"
	quit_btn.custom_minimum_size = Vector2(0, 40)
	quit_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	quit_btn.modulate = Color(1.0, 0.78, 0.78)
	quit_btn.pressed.connect(_on_quit_menu_pressed)
	left_vbox.add_child(quit_btn)

	var close_btn := Button.new()
	close_btn.text = "メニューを閉じる (Esc)"
	close_btn.custom_minimum_size = Vector2(0, 38)
	close_btn.pressed.connect(close_menu)
	left_vbox.add_child(close_btn)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_vbox.add_child(spacer)

	# プロトタイプ確認用の回復テスト補助ボタン（プレイヤー用ビルド時は非表示）
	_test_dmg_btn = Button.new()
	_test_dmg_btn.name = "TestHalfDamageButton"
	_test_dmg_btn.text = "テスト: 全員HP/MP半減"
	_test_dmg_btn.tooltip_text = "回復アイテム・回復スキルの動作確認用にパーティ全員のHP/MPを半減します。"
	_test_dmg_btn.custom_minimum_size = Vector2(0, 32)
	_test_dmg_btn.visible = not BuildMode.is_player_runtime_build()
	_test_dmg_btn.pressed.connect(func() -> void:
		if _session == null:
			return
		var msg := _session.apply_debug_half_damage()
		_set_feedback(msg, false)
		_refresh_all()
	)
	left_vbox.add_child(_test_dmg_btn)

	left_vbox.add_child(HSeparator.new())

	# 場所・所持金・プレイ時間カード
	var info_box := VBoxContainer.new()
	info_box.add_theme_constant_override("separation", 4)
	left_vbox.add_child(info_box)

	_info_map_label = Label.new()
	_info_map_label.add_theme_font_size_override("font_size", 13)
	_info_map_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_box.add_child(_info_map_label)

	_info_gold_label = Label.new()
	_info_gold_label.add_theme_font_size_override("font_size", 14)
	_info_gold_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
	info_box.add_child(_info_gold_label)

	_info_time_label = Label.new()
	_info_time_label.add_theme_font_size_override("font_size", 13)
	_info_time_label.add_theme_color_override("font_color", Color(0.76, 0.84, 0.94))
	info_box.add_child(_info_time_label)

	# --- 右メインパネル ---
	var right_panel := PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_hbox.add_child(right_panel)

	var right_margin := MarginContainer.new()
	right_margin.add_theme_constant_override("margin_left", 16)
	right_margin.add_theme_constant_override("margin_top", 14)
	right_margin.add_theme_constant_override("margin_right", 16)
	right_margin.add_theme_constant_override("margin_bottom", 14)
	right_panel.add_child(right_margin)

	var right_vbox := VBoxContainer.new()
	right_vbox.add_theme_constant_override("separation", 10)
	right_margin.add_child(right_vbox)

	var top_header := HBoxContainer.new()
	top_header.add_theme_constant_override("separation", 12)
	right_vbox.add_child(top_header)

	_section_title_label = Label.new()
	_section_title_label.text = "パーティ"
	_section_title_label.add_theme_font_size_override("font_size", 20)
	_section_title_label.add_theme_color_override("font_color", Color(0.65, 0.88, 1.0))
	_section_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_header.add_child(_section_title_label)

	var feedback_panel := PanelContainer.new()
	right_vbox.add_child(feedback_panel)
	var fb_margin := MarginContainer.new()
	fb_margin.add_theme_constant_override("margin_left", 10)
	fb_margin.add_theme_constant_override("margin_top", 6)
	fb_margin.add_theme_constant_override("margin_right", 10)
	fb_margin.add_theme_constant_override("margin_bottom", 6)
	feedback_panel.add_child(fb_margin)

	_feedback_label = Label.new()
	_feedback_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_feedback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback_label.add_theme_font_size_override("font_size", 13)
	fb_margin.add_child(_feedback_label)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right_vbox.add_child(scroll)

	_content_box = VBoxContainer.new()
	_content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content_box.add_theme_constant_override("separation", 10)
	scroll.add_child(_content_box)

	# 終了確認ダイアログ
	_quit_dialog = ConfirmationDialog.new()
	_quit_dialog.title = "ゲーム終了"
	_quit_dialog.dialog_text = "タイトル画面に戻りますか？\n（未セーブのデータは失われます）"
	_quit_dialog.ok_button_text = "タイトルへ戻る"
	_quit_dialog.cancel_button_text = "キャンセル"
	_quit_dialog.add_button("アプリを終了", false, "quit_app")
	_quit_dialog.confirmed.connect(_on_confirm_return_title)
	_quit_dialog.custom_action.connect(func(action_name: StringName) -> void:
		if action_name == &"quit_app":
			get_tree().quit()
	)
	add_child(_quit_dialog)

	# セーブ上書き確認ダイアログ
	_overwrite_save_dialog = ConfirmationDialog.new()
	_overwrite_save_dialog.title = "セーブ上書き確認"
	_overwrite_save_dialog.ok_button_text = "上書きセーブ"
	_overwrite_save_dialog.cancel_button_text = "キャンセル"
	_overwrite_save_dialog.confirmed.connect(func() -> void:
		if _pending_save_slot > 0:
			_execute_save(_pending_save_slot)
			_pending_save_slot = -1
	)
	add_child(_overwrite_save_dialog)


func _set_feedback(text: String, is_error: bool) -> void:
	if _feedback_label == null:
		return
	_feedback_label.text = text
	_feedback_label.modulate = Color(1.0, 0.55, 0.55) if is_error else Color(0.84, 0.94, 1.0)


func _switch_section(sec: int) -> void:
	_current_section = sec
	_refresh_all()


func _refresh_all() -> void:
	_refresh_sidebar()
	_rebuild_section_content()


func _refresh_sidebar() -> void:
	for sec_id in _cmd_buttons.keys():
		var btn: Button = _cmd_buttons[sec_id]
		if sec_id == _current_section:
			btn.modulate = Color(0.65, 0.95, 1.0)
		else:
			btn.modulate = Color(1.0, 1.0, 1.0)

	if _test_dmg_btn != null:
		_test_dmg_btn.visible = not BuildMode.is_player_runtime_build()

	var map_name := str(_map_context.get("map_name", "マップ"))
	if BuildMode.is_player_runtime_build():
		_info_map_label.text = "現在地: %s" % map_name
	else:
		var px := int(_map_context.get("player_x", 0))
		var py := int(_map_context.get("player_y", 0))
		_info_map_label.text = "現在地: %s (%d, %d)" % [map_name, px, py]
	if _session != null:
		_info_gold_label.text = "所持金: %d G" % _session.gold
		_info_time_label.text = "プレイ時間: %s" % MapRuntimeSession.format_play_time(_session.play_time_seconds)


func _apply_wrap_label(lbl: Label, expand: bool = true) -> void:
	if lbl == null:
		return
	if expand:
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.clip_text = false
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _apply_wrap_button(btn: Button, expand: bool = true) -> void:
	if btn == null:
		return
	if expand:
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.clip_text = false
	btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _clear_content() -> void:
	if _content_box == null:
		return
	for child in _content_box.get_children():
		child.queue_free()


func _rebuild_section_content() -> void:
	_clear_content()
	if _session == null:
		var empty_lbl := Label.new()
		empty_lbl.text = "パーティデータが初期化されていません。"
		_content_box.add_child(empty_lbl)
		return

	match _current_section:
		Section.PARTY:
			_section_title_label.text = "パーティ概要"
			_build_party_section()
		Section.ITEM:
			_section_title_label.text = "アイテム"
			_build_item_section()
		Section.SKILL:
			_section_title_label.text = "スキル"
			_build_skill_section()
		Section.EQUIP:
			_section_title_label.text = "装備"
			_build_equip_section()
		Section.STATUS:
			_section_title_label.text = "ステータス"
			_build_status_section()
		Section.SAVE:
			_section_title_label.text = "セーブ / ロード"
			_build_save_section()


# ============================================================================
# 1. パーティ概要
# ============================================================================

func _build_party_section() -> void:
	if _session.party.is_empty():
		var lbl := Label.new()
		lbl.text = "味方バトラーが登録されていません（バトラーDBで「味方キャラクター」を有効にしてください）。"
		_content_box.add_child(lbl)
		return

	for i in range(_session.party.size()):
		var m := _session.party[i]
		var card := _create_member_summary_card(m, i)
		_content_box.add_child(card)


func _create_member_summary_card(m: BattlerState, idx: int) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 14)
	pad.add_theme_constant_override("margin_top", 10)
	pad.add_theme_constant_override("margin_right", 14)
	pad.add_theme_constant_override("margin_bottom", 10)
	panel.add_child(pad)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	pad.add_child(vb)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	vb.add_child(head)

	var name_lbl := Label.new()
	name_lbl.text = "%s   Lv.%d" % [m.get_display_name(), m.get_level()]
	name_lbl.add_theme_font_size_override("font_size", 17)
	name_lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.72) if m.is_alive() else Color(1.0, 0.45, 0.45))
	_apply_wrap_label(name_lbl)
	head.add_child(name_lbl)

	var ep_lbl := Label.new()
	ep_lbl.text = "EP: %d / %d" % [m.get_used_ep(), m.get_max_ep()]
	ep_lbl.add_theme_color_override("font_color", Color(0.68, 0.88, 1.0))
	head.add_child(ep_lbl)

	var next_exp := m.get_required_exp_for_next_level()
	var exp_lbl := Label.new()
	exp_lbl.text = "EXP: %d (次Lvまで: %d)" % [m.get_experience(), maxi(0, next_exp - m.get_experience())] if next_exp > 0 else "EXP: MAX"
	exp_lbl.add_theme_font_size_override("font_size", 12)
	exp_lbl.add_theme_color_override("font_color", Color(0.75, 0.84, 0.94))
	head.add_child(exp_lbl)

	# HP / MP / TP ゲージ行
	var bars_row := HBoxContainer.new()
	bars_row.add_theme_constant_override("separation", 14)
	vb.add_child(bars_row)
	bars_row.add_child(_create_resource_bar("HP", m.get_current_hp(), m.get_max_hp(), Color(0.28, 0.78, 0.42)))
	bars_row.add_child(_create_resource_bar("MP", m.get_current_mp(), m.get_max_mp(), Color(0.32, 0.58, 0.96)))
	bars_row.add_child(_create_resource_bar("TP", int(round(m.get_current_tp())), m.get_max_tp(), Color(0.92, 0.65, 0.25)))

	# 主要能力値＋クイック移動ボタン行
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	vb.add_child(foot)

	var stats_lbl := Label.new()
	stats_lbl.text = "攻:%d  防:%d  魔:%d  抵:%d  速:%d" % [
		m.get_effective_attack(),
		m.get_effective_defense(),
		m.get_effective_magic_attack(),
		m.get_effective_magic_defense(),
		m.get_effective_agility(),
	]
	stats_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_lbl.add_theme_font_size_override("font_size", 13)
	stats_lbl.add_theme_color_override("font_color", Color(0.84, 0.90, 0.96))
	foot.add_child(stats_lbl)

	var skill_btn := Button.new()
	skill_btn.text = "スキル"
	skill_btn.pressed.connect(func() -> void:
		_selected_member_idx = idx
		_selected_skill_idx = -1
		_switch_section(Section.SKILL)
	)
	foot.add_child(skill_btn)

	var eq_btn := Button.new()
	eq_btn.text = "装備"
	eq_btn.pressed.connect(func() -> void:
		_selected_member_idx = idx
		_switch_section(Section.EQUIP)
	)
	foot.add_child(eq_btn)

	var st_btn := Button.new()
	st_btn.text = "詳細"
	st_btn.pressed.connect(func() -> void:
		_selected_member_idx = idx
		_switch_section(Section.STATUS)
	)
	foot.add_child(st_btn)

	return panel


func _create_resource_bar(label_name: String, cur_val: int, max_val: int, bar_color: Color) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 2)

	var txt := Label.new()
	txt.text = "%s: %d / %d" % [label_name, cur_val, max_val]
	txt.add_theme_font_size_override("font_size", 12)
	box.add_child(txt)

	var bar := ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = float(maxi(1, max_val))
	bar.value = float(clampi(cur_val, 0, maxi(1, max_val)))
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 10)
	bar.modulate = bar_color
	box.add_child(bar)

	return box


# ============================================================================
# 2. アイテム
# ============================================================================

func _build_item_section() -> void:
	var split := HBoxContainer.new()
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 12)
	_content_box.add_child(split)

	# 左: 所持アイテム一覧
	var list_panel := PanelContainer.new()
	list_panel.custom_minimum_size = Vector2(300, 380)
	list_panel.size_flags_horizontal = Control.SIZE_FILL
	list_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(list_panel)

	var list_vb := VBoxContainer.new()
	list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_vb.add_theme_constant_override("separation", 6)
	list_panel.add_child(list_vb)

	var list_hdr := Label.new()
	list_hdr.text = "所持アイテム一覧"
	list_hdr.add_theme_color_override("font_color", Color(0.65, 0.88, 1.0))
	_apply_wrap_label(list_hdr)
	list_vb.add_child(list_hdr)

	var item_ids: Array = _session.inventory_items.keys()
	item_ids.sort()
	if item_ids.is_empty():
		var empty := Label.new()
		empty.text = "（所持しているアイテムがありません）"
		_apply_wrap_label(empty)
		list_vb.add_child(empty)
	else:
		if _selected_item_id.is_empty() or not _session.inventory_items.has(_selected_item_id):
			_selected_item_id = str(item_ids[0])
		for raw_id in item_ids:
			var iid := str(raw_id)
			var cnt := int(_session.inventory_items.get(iid, 0))
			var sk := _session.get_item_data(iid)
			var dname := sk.display_name if sk != null else iid
			var usable := _session.can_use_item_on_map(sk)
			var btn := Button.new()
			btn.text = "%s  ×%d%s" % [dname, cnt, "" if usable else " [戦闘専用]"]
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			_apply_wrap_button(btn)
			if iid == _selected_item_id:
				btn.modulate = Color(0.65, 0.95, 1.0)
			btn.pressed.connect(func() -> void:
				_selected_item_id = iid
				_rebuild_section_content()
			)
			list_vb.add_child(btn)

	# 右: 詳細＆対象選択
	var detail_panel := PanelContainer.new()
	detail_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(detail_panel)

	var dpad := MarginContainer.new()
	dpad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dpad.add_theme_constant_override("margin_left", 12)
	dpad.add_theme_constant_override("margin_top", 10)
	dpad.add_theme_constant_override("margin_right", 12)
	dpad.add_theme_constant_override("margin_bottom", 10)
	detail_panel.add_child(dpad)

	var dvb := VBoxContainer.new()
	dvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dvb.add_theme_constant_override("separation", 10)
	dpad.add_child(dvb)

	var selected_item := _session.get_item_data(_selected_item_id)
	if selected_item == null:
		var none_lbl := Label.new()
		none_lbl.text = "左の一覧からアイテムを選択してください。"
		_apply_wrap_label(none_lbl)
		dvb.add_child(none_lbl)
		return

	var title := Label.new()
	title.text = "%s（所持数: %d）" % [selected_item.display_name, int(_session.inventory_items.get(_selected_item_id, 0))]
	title.add_theme_font_size_override("font_size", 17)
	title.add_theme_color_override("font_color", Color(1.0, 0.92, 0.65))
	_apply_wrap_label(title)
	dvb.add_child(title)

	var desc := Label.new()
	desc.text = selected_item.description if not selected_item.description.is_empty() else "（説明なし）"
	_apply_wrap_label(desc)
	dvb.add_child(desc)

	dvb.add_child(HSeparator.new())

	if not _session.can_use_item_on_map(selected_item):
		var warn := Label.new()
		warn.text = "※ このアイテムは戦闘中のみ使用できます。"
		warn.modulate = Color(1.0, 0.72, 0.55)
		_apply_wrap_label(warn)
		dvb.add_child(warn)
		return

	var target_hdr := Label.new()
	target_hdr.text = "使用する対象を選択:"
	target_hdr.add_theme_color_override("font_color", Color(0.65, 0.88, 1.0))
	_apply_wrap_label(target_hdr)
	dvb.add_child(target_hdr)

	if _session.is_all_ally_scope(selected_item.target_scope):
		var all_btn := Button.new()
		all_btn.text = "パーティ全員に使用する"
		all_btn.custom_minimum_size = Vector2(0, 40)
		_apply_wrap_button(all_btn)
		all_btn.pressed.connect(func() -> void:
			var targets := PackedInt32Array()
			for idx in range(_session.party.size()):
				targets.push_back(idx)
			var res := _session.use_item_on_targets(_selected_item_id, _selected_member_idx, targets)
			_set_feedback(str(res.get("message", "")), not bool(res.get("ok", false)))
			_refresh_all()
		)
		dvb.add_child(all_btn)
	else:
		for i in range(_session.party.size()):
			var m := _session.party[i]
			var t_btn := Button.new()
			t_btn.text = "%s  Lv.%d  |  HP %d/%d  MP %d/%d" % [
				m.get_display_name(),
				m.get_level(),
				m.get_current_hp(),
				m.get_max_hp(),
				m.get_current_mp(),
				m.get_max_mp(),
			]
			t_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			t_btn.custom_minimum_size = Vector2(0, 38)
			_apply_wrap_button(t_btn)
			var tidx := i
			t_btn.pressed.connect(func() -> void:
				var res := _session.use_item_on_targets(_selected_item_id, _selected_member_idx, PackedInt32Array([tidx]))
				_set_feedback(str(res.get("message", "")), not bool(res.get("ok", false)))
				_refresh_all()
			)
			dvb.add_child(t_btn)


# ============================================================================
# 3. スキル
# ============================================================================

func _build_member_selector_bar() -> HFlowContainer:
	var row := HFlowContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 6)
	var lbl := Label.new()
	lbl.text = "キャラクター:"
	row.add_child(lbl)

	for i in range(_session.party.size()):
		var m := _session.party[i]
		var btn := Button.new()
		btn.text = "%s (Lv.%d)" % [m.get_display_name(), m.get_level()]
		if i == _selected_member_idx:
			btn.modulate = Color(0.65, 0.95, 1.0)
		var midx := i
		btn.pressed.connect(func() -> void:
			_selected_member_idx = midx
			_selected_skill_idx = -1
			_rebuild_section_content()
		)
		row.add_child(btn)
	return row


func _build_skill_section() -> void:
	if _session.party.is_empty():
		return
	_content_box.add_child(_build_member_selector_bar())

	var member := _session.party[_selected_member_idx]
	var status_line := Label.new()
	status_line.text = "%s   HP: %d/%d   MP: %d/%d   TP: %.1f/%d" % [
		member.get_display_name(),
		member.get_current_hp(),
		member.get_max_hp(),
		member.get_current_mp(),
		member.get_max_mp(),
		member.get_current_tp(),
		member.get_max_tp(),
	]
	status_line.add_theme_color_override("font_color", Color(0.84, 0.92, 1.0))
	_apply_wrap_label(status_line)
	_content_box.add_child(status_line)

	var skills: Array[SkillData] = []
	for sk in member.get_skills():
		if sk != null and sk.action_type != BattleAction.ACTION_TYPE_ITEM and _session.is_skill_visible_on_map(member, sk):
			skills.append(sk)

	var split := HBoxContainer.new()
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 12)
	_content_box.add_child(split)

	var list_panel := PanelContainer.new()
	list_panel.custom_minimum_size = Vector2(320, 360)
	list_panel.size_flags_horizontal = Control.SIZE_FILL
	list_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(list_panel)

	var lvb := VBoxContainer.new()
	lvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lvb.add_theme_constant_override("separation", 6)
	list_panel.add_child(lvb)

	var lhdr := Label.new()
	lhdr.text = "習得スキル一覧"
	lhdr.add_theme_color_override("font_color", Color(0.65, 0.88, 1.0))
	_apply_wrap_label(lhdr)
	lvb.add_child(lhdr)

	if skills.is_empty():
		var empty := Label.new()
		empty.text = "（習得しているスキルがありません）"
		_apply_wrap_label(empty)
		lvb.add_child(empty)
	else:
		if _selected_skill_idx < 0 or _selected_skill_idx >= skills.size():
			_selected_skill_idx = 0
		for i in range(skills.size()):
			var sk := skills[i]
			var hp_c := member.get_effective_skill_hp_cost(sk)
			var mp_c := member.get_effective_skill_mp_cost(sk)
			var tp_c := member.get_effective_skill_tp_cost(sk)
			var gold_c := member.get_effective_skill_gold_cost(sk, _session.gold)
			var var_k := str(sk.var_cost_key)
			var var_c := member.get_effective_skill_var_cost(sk, _session.get_int_var(var_k)) if not var_k.is_empty() else 0
			var cost_parts: PackedStringArray = PackedStringArray()
			if hp_c > 0:
				cost_parts.push_back("HP:%d" % hp_c)
			if mp_c > 0:
				cost_parts.push_back("MP:%d" % mp_c)
			if tp_c > 0.0:
				cost_parts.push_back("TP:%.1f" % tp_c)
			if gold_c > 0:
				cost_parts.push_back("%dG" % gold_c)
			if not var_k.is_empty() and var_c > 0:
				cost_parts.push_back("%s:%d" % [_session.get_int_var_display_name(var_k), var_c])
			if not sk.item_costs.is_empty():
				cost_parts.push_back("ｱｲﾃﾑ:%d種" % sk.item_costs.size())
			var cost_str := (" [" + "/".join(cost_parts) + "]") if not cost_parts.is_empty() else ""
			var tag := ""
			if sk.action_type == BattleAction.ACTION_TYPE_PASSIVE:
				tag = " (パッシブ)"
			elif _session.can_use_skill_on_map(sk):
				tag = " ★使用可"

			var btn := Button.new()
			btn.text = "%s%s%s" % [sk.display_name, cost_str, tag]
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			_apply_wrap_button(btn)
			if i == _selected_skill_idx:
				btn.modulate = Color(0.65, 0.95, 1.0)
			var sidx := i
			btn.pressed.connect(func() -> void:
				_selected_skill_idx = sidx
				_rebuild_section_content()
			)
			lvb.add_child(btn)

	# 右: スキル詳細＆使用対象
	var detail_panel := PanelContainer.new()
	detail_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(detail_panel)

	var dpad := MarginContainer.new()
	dpad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dpad.add_theme_constant_override("margin_left", 12)
	dpad.add_theme_constant_override("margin_top", 10)
	dpad.add_theme_constant_override("margin_right", 12)
	dpad.add_theme_constant_override("margin_bottom", 10)
	detail_panel.add_child(dpad)

	var dvb := VBoxContainer.new()
	dvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dvb.add_theme_constant_override("separation", 10)
	dpad.add_child(dvb)

	if _selected_skill_idx < 0 or _selected_skill_idx >= skills.size():
		var hint := Label.new()
		hint.text = "左の一覧からスキルを選択してください。"
		_apply_wrap_label(hint)
		dvb.add_child(hint)
		return

	var sel_skill := skills[_selected_skill_idx]
	var cost_info := _session.can_pay_skill_costs_on_map(member, sel_skill)
	var hp_cost := int(cost_info.get("hp_cost", 0))
	var mp_cost := int(cost_info.get("mp_cost", 0))
	var tp_cost := float(cost_info.get("tp_cost", 0.0))
	var gold_cost := int(cost_info.get("gold_cost", 0))
	var var_cost_key := str(cost_info.get("var_cost_key", ""))
	var var_cost := int(cost_info.get("var_cost", 0))
	var detail_costs: PackedStringArray = PackedStringArray()
	if hp_cost > 0:
		detail_costs.push_back("消費HP:%d" % hp_cost)
	detail_costs.push_back("消費MP:%d" % mp_cost)
	detail_costs.push_back("消費TP:%.1f" % tp_cost)
	if gold_cost > 0:
		detail_costs.push_back("消費G:%d" % gold_cost)
	if not var_cost_key.is_empty() and var_cost > 0:
		detail_costs.push_back("消費変数(%s):%d" % [_session.get_int_var_display_name(var_cost_key), var_cost])
	if not sel_skill.item_costs.is_empty():
		var item_cost_strs: PackedStringArray = PackedStringArray()
		for ic: ItemCostEntry in sel_skill.item_costs:
			if ic != null and not ic.item_id.is_empty() and ic.count > 0:
				var req_it := _session.get_item_data(ic.item_id)
				item_cost_strs.push_back("%s×%d" % [req_it.display_name if req_it != null else ic.item_id, ic.count])
		if not item_cost_strs.is_empty():
			detail_costs.push_back("消費アイテム:%s" % ", ".join(item_cost_strs))

	var title := Label.new()
	title.text = "%s   (%s)" % [sel_skill.display_name, " / ".join(detail_costs)]
	title.add_theme_font_size_override("font_size", 17)
	title.add_theme_color_override("font_color", Color(1.0, 0.92, 0.65))
	_apply_wrap_label(title)
	dvb.add_child(title)

	var desc := Label.new()
	desc.text = sel_skill.description if not sel_skill.description.is_empty() else "（説明なし）"
	_apply_wrap_label(desc)
	dvb.add_child(desc)

	dvb.add_child(HSeparator.new())

	if not _session.can_use_skill_on_map(sel_skill):
		var note := Label.new()
		note.text = "※ このスキルは戦闘中のみ発動します（パッシブは常時有効）。"
		note.modulate = Color(0.84, 0.84, 0.84)
		_apply_wrap_label(note)
		dvb.add_child(note)
		return

	var can_pay := bool(cost_info.get("ok", false))
	if not can_pay:
		var lack := Label.new()
		lack.text = "※ %s" % str(cost_info.get("reason", "コストが不足しているため使用できません。"))
		lack.modulate = Color(1.0, 0.55, 0.55)
		_apply_wrap_label(lack)
		dvb.add_child(lack)

	var tgt_hdr := Label.new()
	tgt_hdr.text = "スキルを使用する対象を選択:"
	tgt_hdr.add_theme_color_override("font_color", Color(0.65, 0.88, 1.0))
	_apply_wrap_label(tgt_hdr)
	dvb.add_child(tgt_hdr)

	if _session.is_all_ally_scope(sel_skill.target_scope):
		var all_btn := Button.new()
		all_btn.text = "パーティ全員に使用する"
		all_btn.disabled = not can_pay
		all_btn.custom_minimum_size = Vector2(0, 40)
		_apply_wrap_button(all_btn)
		all_btn.pressed.connect(func() -> void:
			var targets := PackedInt32Array()
			for idx in range(_session.party.size()):
				if sel_skill.target_scope == SkillData.TARGET_SCOPE_ALL_ALLIES_EXCEPT_SELF and idx == _selected_member_idx:
					continue
				targets.push_back(idx)
			var res := _session.use_skill_on_targets(_selected_member_idx, sel_skill, targets)
			_set_feedback(str(res.get("message", "")), not bool(res.get("ok", false)))
			_refresh_all()
		)
		dvb.add_child(all_btn)
	elif sel_skill.target_scope == SkillData.TARGET_SCOPE_SELF:
		var self_btn := Button.new()
		self_btn.text = "%s（自分）に使用する" % member.get_display_name()
		self_btn.disabled = not can_pay
		self_btn.custom_minimum_size = Vector2(0, 40)
		_apply_wrap_button(self_btn)
		self_btn.pressed.connect(func() -> void:
			var res := _session.use_skill_on_targets(_selected_member_idx, sel_skill, PackedInt32Array([_selected_member_idx]))
			_set_feedback(str(res.get("message", "")), not bool(res.get("ok", false)))
			_refresh_all()
		)
		dvb.add_child(self_btn)
	else:
		for i in range(_session.party.size()):
			if sel_skill.target_scope == SkillData.TARGET_SCOPE_SINGLE_ALLY_EXCEPT_SELF and i == _selected_member_idx:
				continue
			var m := _session.party[i]
			var t_btn := Button.new()
			t_btn.text = "%s  Lv.%d  |  HP %d/%d  MP %d/%d" % [
				m.get_display_name(),
				m.get_level(),
				m.get_current_hp(),
				m.get_max_hp(),
				m.get_current_mp(),
				m.get_max_mp(),
			]
			t_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			t_btn.disabled = not can_pay
			t_btn.custom_minimum_size = Vector2(0, 38)
			_apply_wrap_button(t_btn)
			var tidx := i
			t_btn.pressed.connect(func() -> void:
				var res := _session.use_skill_on_targets(_selected_member_idx, sel_skill, PackedInt32Array([tidx]))
				_set_feedback(str(res.get("message", "")), not bool(res.get("ok", false)))
				_refresh_all()
			)
			dvb.add_child(t_btn)


# ============================================================================
# 4. 装備
# ============================================================================

func _build_equip_section() -> void:
	if _session.party.is_empty():
		return
	_content_box.add_child(_build_member_selector_bar())

	var member := _session.party[_selected_member_idx]
	var ep_info := Label.new()
	ep_info.text = "%s   EP: %d / %d（残EP: %d）   |   HP:%d  MP:%d  攻:%d  防:%d  魔:%d  抵:%d  速:%d" % [
		member.get_display_name(),
		member.get_used_ep(),
		member.get_max_ep(),
		member.get_remaining_ep(),
		member.get_max_hp(),
		member.get_max_mp(),
		member.get_effective_attack(),
		member.get_effective_defense(),
		member.get_effective_magic_attack(),
		member.get_effective_magic_defense(),
		member.get_effective_agility(),
	]
	_apply_wrap_label(ep_info)
	ep_info.add_theme_color_override("font_color", Color(0.84, 0.94, 1.0))
	_content_box.add_child(ep_info)

	var slots := _session.get_slot_list()
	if slots.is_empty():
		var empty := Label.new()
		empty.text = "装備スロットDBにスロットが登録されていません。"
		_content_box.add_child(empty)
		return

	var valid_slot := false
	for sl in slots:
		if sl.slot_id == _selected_slot_id:
			valid_slot = true
			break
	if not valid_slot:
		_selected_slot_id = slots[0].slot_id

	var split := HBoxContainer.new()
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 12)
	_content_box.add_child(split)

	# 左: 装備スロット一覧
	var slot_panel := PanelContainer.new()
	slot_panel.custom_minimum_size = Vector2(320, 360)
	slot_panel.size_flags_horizontal = Control.SIZE_FILL
	slot_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(slot_panel)

	var svb := VBoxContainer.new()
	svb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	svb.add_theme_constant_override("separation", 6)
	slot_panel.add_child(svb)

	var shdr := Label.new()
	shdr.text = "装備スロット"
	shdr.add_theme_color_override("font_color", Color(0.65, 0.88, 1.0))
	_apply_wrap_label(shdr)
	svb.add_child(shdr)

	var equipped_map: Dictionary = member.get_equipped_items()
	for sl in slots:
		var cur_eq: EquipmentData = equipped_map.get(sl.slot_id, null)
		var eq_label := "%s (EP:%d)" % [cur_eq.display_name, cur_eq.required_ep] if cur_eq != null else "（なし）"
		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 6)
		svb.add_child(row)

		var sbtn := Button.new()
		sbtn.text = "%s: %s" % [sl.display_name, eq_label]
		sbtn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_apply_wrap_button(sbtn)
		if sl.slot_id == _selected_slot_id:
			sbtn.modulate = Color(0.65, 0.95, 1.0)
		var sid := sl.slot_id
		sbtn.pressed.connect(func() -> void:
			_selected_slot_id = sid
			_rebuild_section_content()
		)
		row.add_child(sbtn)

		if cur_eq != null:
			var rem_btn := Button.new()
			rem_btn.text = "外す"
			rem_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			rem_btn.pressed.connect(func() -> void:
				var res := _session.unequip_to_inventory(_selected_member_idx, sid)
				_set_feedback(str(res.get("message", "")), not bool(res.get("ok", false)))
				_refresh_all()
			)
			row.add_child(rem_btn)

	# 右: 選択スロットに装備可能な所持装備一覧
	var bag_panel := PanelContainer.new()
	bag_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bag_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(bag_panel)

	var bpad := MarginContainer.new()
	bpad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bpad.add_theme_constant_override("margin_left", 12)
	bpad.add_theme_constant_override("margin_top", 10)
	bpad.add_theme_constant_override("margin_right", 12)
	bpad.add_theme_constant_override("margin_bottom", 10)
	bag_panel.add_child(bpad)

	var bvb := VBoxContainer.new()
	bvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bvb.add_theme_constant_override("separation", 8)
	bpad.add_child(bvb)

	var bhdr := Label.new()
	bhdr.text = "所持装備（選択スロット: %s）" % _selected_slot_id
	bhdr.add_theme_color_override("font_color", Color(0.65, 0.88, 1.0))
	_apply_wrap_label(bhdr)
	bvb.add_child(bhdr)

	var eq_ids: Array = _session.inventory_equipments.keys()
	eq_ids.sort()
	var shown_count := 0
	for raw_id in eq_ids:
		var eid := str(raw_id)
		var cnt := int(_session.inventory_equipments.get(eid, 0))
		if cnt <= 0:
			continue
		var eq := _session.get_equipment_data(eid)
		if eq == null:
			continue
		member.set_condition_context(_session.condition_db, _session.tag_condition_db, 1)
		var cond_ok := member.is_equip_condition_met(eq)
		var can_eq := member.can_equip(_selected_slot_id, eq)
		var slot_match := eq.equipable_slot_ids.is_empty() or eq.equipable_slot_ids.has(_selected_slot_id)
		# 他スロット専用の装備は非表示にし、該当スロット用（装備条件未達・EP不足含む）を一覧表示
		if not slot_match and not can_eq:
			continue
		shown_count += 1

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bvb.add_child(card)
		var cbox := HBoxContainer.new()
		cbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cbox.add_theme_constant_override("separation", 8)
		card.add_child(cbox)

		var info_vb := VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cbox.add_child(info_vb)

		var fail_tag := ""
		if not can_eq:
			if not cond_ok:
				fail_tag = " (装備条件未達)"
			else:
				fail_tag = " (装備不可/EP不足)"
		var name_l := Label.new()
		name_l.text = "%s  ×%d  [必要EP: %d]%s" % [eq.display_name, cnt, eq.required_ep, fail_tag]
		name_l.add_theme_color_override("font_color", Color(1.0, 0.94, 0.72) if can_eq else Color(0.65, 0.65, 0.65))
		_apply_wrap_label(name_l)
		info_vb.add_child(name_l)

		var desc_l := Label.new()
		desc_l.text = eq.description if not eq.description.is_empty() else "（説明なし）"
		desc_l.add_theme_font_size_override("font_size", 12)
		_apply_wrap_label(desc_l)
		info_vb.add_child(desc_l)

		var equip_btn := Button.new()
		equip_btn.text = "装備する"
		equip_btn.custom_minimum_size = Vector2(88, 36)
		equip_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		equip_btn.disabled = not can_eq
		equip_btn.pressed.connect(func() -> void:
			var res := _session.equip_from_inventory(_selected_member_idx, _selected_slot_id, eid)
			_set_feedback(str(res.get("message", "")), not bool(res.get("ok", false)))
			_refresh_all()
		)
		cbox.add_child(equip_btn)

	if shown_count == 0:
		var none_l := Label.new()
		none_l.text = "（このスロットに装備できる所持装備はありません）"
		_apply_wrap_label(none_l)
		bvb.add_child(none_l)


# ============================================================================
# 5. ステータス詳細
# ============================================================================

func _build_status_section() -> void:
	if _session.party.is_empty():
		return
	_content_box.add_child(_build_member_selector_bar())

	var m := _session.party[_selected_member_idx]
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 14)
	_content_box.add_child(cols)

	# 左列: 能力値・物理4率
	var left_p := PanelContainer.new()
	left_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(left_p)
	var lp := MarginContainer.new()
	lp.add_theme_constant_override("margin_left", 12)
	lp.add_theme_constant_override("margin_top", 10)
	lp.add_theme_constant_override("margin_right", 12)
	lp.add_theme_constant_override("margin_bottom", 10)
	left_p.add_child(lp)

	var lvb := VBoxContainer.new()
	lvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lvb.add_theme_constant_override("separation", 4)
	lp.add_child(lvb)

	var next_exp := m.get_required_exp_for_next_level()
	var basic_lines := [
		"■ 基本情報",
		"  名前: %s   Lv.%d / %d" % [m.get_display_name(), m.get_level(), m.get_max_level()],
		"  経験値: %d（次Lvまで: %d）" % [m.get_experience(), maxi(0, next_exp - m.get_experience()) if next_exp > 0 else 0],
		"  HP: %d / %d   MP: %d / %d   TP: %.1f / %d" % [m.get_current_hp(), m.get_max_hp(), m.get_current_mp(), m.get_max_mp(), m.get_current_tp(), m.get_max_tp()],
		"  EP: %d / %d（残EP: %d）" % [m.get_used_ep(), m.get_max_ep(), m.get_remaining_ep()],
		"",
		"■ 実効能力値",
		"  攻撃力: %d   防御力: %d" % [m.get_effective_attack(), m.get_effective_defense()],
		"  魔法力: %d   抵抗力: %d" % [m.get_effective_magic_attack(), m.get_effective_magic_defense()],
		"  素早さ: %d" % m.get_effective_agility(),
		"  カスタム1..5: %d / %d / %d / %d / %d" % [
			m.get_effective_custom_stat_1(),
			m.get_effective_custom_stat_2(),
			m.get_effective_custom_stat_3(),
			m.get_effective_custom_stat_4(),
			m.get_effective_custom_stat_5(),
		],
		"",
		"■ 物理戦闘率・各種倍率",
		"  命中率: %.0f%%   回避率: %.0f%%" % [m.get_effective_hit_rate() * 100.0, m.get_effective_evasion_rate() * 100.0],
		"  クリティカル率: %.0f%%   ガード率: %.0f%%" % [m.get_effective_critical_rate() * 100.0, m.get_effective_guard_rate() * 100.0],
		"  与物理+: %.0f%%   与魔法+: %.0f%%   与回復+: %.0f%%" % [
			m.get_effective_physical_damage_bonus_rate() * 100.0,
			m.get_effective_magic_damage_bonus_rate() * 100.0,
			m.get_effective_heal_bonus_rate() * 100.0,
		],
		"  アイテム効果率: %.0f%%   TPチャージ率: %.0f%%" % [
			m.get_effective_item_effect_rate() * 100.0,
			m.get_effective_tp_charge_rate() * 100.0,
		],
	]
	var basic_lbl := Label.new()
	basic_lbl.text = "\n".join(basic_lines)
	basic_lbl.add_theme_font_size_override("font_size", 13)
	_apply_wrap_label(basic_lbl)
	lvb.add_child(basic_lbl)

	# 右列: 装備・タグ・属性耐性
	var right_p := PanelContainer.new()
	right_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(right_p)
	var rp := MarginContainer.new()
	rp.add_theme_constant_override("margin_left", 12)
	rp.add_theme_constant_override("margin_top", 10)
	rp.add_theme_constant_override("margin_right", 12)
	rp.add_theme_constant_override("margin_bottom", 10)
	right_p.add_child(rp)

	var rvb := VBoxContainer.new()
	rvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rvb.add_theme_constant_override("separation", 4)
	rp.add_child(rvb)

	var right_lines: PackedStringArray = PackedStringArray(["■ 現在の装備"])
	var eq_map: Dictionary = m.get_equipped_items()
	for sl in _session.get_slot_list():
		var eq: EquipmentData = eq_map.get(sl.slot_id, null)
		right_lines.push_back("  %s: %s" % [sl.display_name, eq.display_name if eq != null else "（なし）"])

	right_lines.push_back("")
	right_lines.push_back("■ スキルタグ / 装備タグ")
	var s_tags := m.get_effective_skill_tags()
	var e_tags := m.get_equipment_tags()
	right_lines.push_back("  スキルタグ: %s" % (", ".join(s_tags) if not s_tags.is_empty() else "なし"))
	right_lines.push_back("  装備タグ: %s" % (", ".join(e_tags) if not e_tags.is_empty() else "なし"))

	var active_mods: Array = m.get_active_modifiers(false)
	right_lines.push_back("")
	right_lines.push_back("■ 付与中の状態異常・効果")
	if active_mods.is_empty():
		right_lines.push_back("  なし")
	else:
		for mod in active_mods:
			var rem_t: int = mod.get("remaining_turns", 0)
			var is_auto: bool = mod.get("is_auto_status", false)
			var turn_label := "永続(自動)" if is_auto else ("永続" if rem_t < 0 else ("%dターン" % rem_t))
			right_lines.push_back("  %s（%s）" % [str(mod.get("display_name", "")), turn_label])

	if _session.element_db != null and not _session.element_db.elements.is_empty():
		right_lines.push_back("")
		right_lines.push_back("■ 属性耐性 / 属性威力補正")
		for el: ElementData in _session.element_db.elements:
			if el == null or el.is_hidden:
				continue
			var res_v := m.get_element_resistance(el.element_id)
			var pow_v := m.get_element_power_bonus(el.element_id)
			if not is_zero_approx(res_v) or not is_zero_approx(pow_v):
				right_lines.push_back("  %s: 耐性 %+.0f%% / 威力 %+.0f%%" % [el.display_name, res_v * 100.0, pow_v * 100.0])

	var right_lbl := Label.new()
	right_lbl.text = "\n".join(right_lines)
	right_lbl.add_theme_font_size_override("font_size", 13)
	_apply_wrap_label(right_lbl)
	rvb.add_child(right_lbl)


# ============================================================================
# 6. セーブ / ロード
# ============================================================================

func _build_save_section() -> void:
	var note := Label.new()
	note.text = "保存先: %s" % _session.get_save_dir()
	note.add_theme_font_size_override("font_size", 12)
	note.modulate = Color(0.74, 0.84, 0.96)
	_content_box.add_child(note)

	if _session.save_disabled:
		var ban_lbl := Label.new()
		ban_lbl.text = "※ 現在セーブが禁止されています（ロードは利用できます）。"
		ban_lbl.add_theme_color_override("font_color", Color(1.0, 0.55, 0.55))
		_content_box.add_child(ban_lbl)

	for slot_idx in range(1, MapRuntimeSession.SAVE_SLOT_COUNT + 1):
		var summary := _session.get_slot_summary(slot_idx)
		var exists := bool(summary.get("exists", false))

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_content_box.add_child(card)

		var pad := MarginContainer.new()
		pad.add_theme_constant_override("margin_left", 12)
		pad.add_theme_constant_override("margin_top", 10)
		pad.add_theme_constant_override("margin_right", 12)
		pad.add_theme_constant_override("margin_bottom", 10)
		card.add_child(pad)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		pad.add_child(row)

		var info_vb := VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info_vb)

		var title := Label.new()
		title.text = "セーブスロット %d%s" % [slot_idx, ("  —  " + str(summary.get("saved_at", ""))) if exists else "  —  （空きスロット）"]
		title.add_theme_font_size_override("font_size", 15)
		title.add_theme_color_override("font_color", Color(1.0, 0.94, 0.72) if exists else Color(0.7, 0.76, 0.84))
		info_vb.add_child(title)

		if exists:
			var party_parts: PackedStringArray = PackedStringArray()
			for p_entry in summary.get("party", []):
				if typeof(p_entry) == TYPE_DICTIONARY:
					party_parts.push_back("%s Lv.%d (HP %d/%d)" % [
						str(p_entry.get("display_name", "")),
						int(p_entry.get("level", 1)),
						int(p_entry.get("current_hp", 0)),
						int(p_entry.get("max_hp", 0)),
					])
			var sub := Label.new()
			sub.text = "場所: %s  |  所持金: %d G  |  時間: %s\n%s" % [
				str(summary.get("map_name", "")),
				int(summary.get("gold", 0)),
				MapRuntimeSession.format_play_time(float(summary.get("play_time_seconds", 0))),
				" / ".join(party_parts),
			]
			sub.add_theme_font_size_override("font_size", 12)
			sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			info_vb.add_child(sub)

		var btn_box := HBoxContainer.new()
		btn_box.add_theme_constant_override("separation", 8)
		row.add_child(btn_box)

		var s_idx := slot_idx
		var save_btn := Button.new()
		save_btn.text = "セーブ禁止" if _session.save_disabled else "セーブ"
		save_btn.disabled = _session.save_disabled
		save_btn.custom_minimum_size = Vector2(96, 38)
		save_btn.pressed.connect(func() -> void:
			if _session.save_disabled:
				_set_feedback("現在セーブは禁止されています。", true)
				return
			if exists:
				_pending_save_slot = s_idx
				_overwrite_save_dialog.dialog_text = "セーブスロット %d の既存データを上書きしますか？" % s_idx
				_overwrite_save_dialog.popup_centered()
			else:
				_execute_save(s_idx)
		)
		btn_box.add_child(save_btn)

		var load_btn := Button.new()
		load_btn.text = "ロード"
		load_btn.custom_minimum_size = Vector2(90, 38)
		load_btn.disabled = not exists
		load_btn.pressed.connect(func() -> void:
			var res := _session.load_from_slot(s_idx)
			var ok := bool(res.get("ok", false))
			_set_feedback(str(res.get("message", "")), not ok)
			if ok:
				var ctx: Dictionary = res.get("map_context", {})
				_map_context = ctx.duplicate(true)
				save_loaded.emit(ctx)
				_refresh_all()
		)
		btn_box.add_child(load_btn)


func _execute_save(slot_idx: int) -> void:
	if not _map_context.has("playing_bgm_id"):
		_map_context["playing_bgm_id"] = AudioManager.get_current_bgm_id()
	if not _map_context.has("playing_bgs_id"):
		_map_context["playing_bgs_id"] = AudioManager.get_current_bgs_id()
	var res := _session.save_to_slot(slot_idx, _map_context)
	_set_feedback(str(res.get("message", "")), not bool(res.get("ok", false)))
	_refresh_all()


# ============================================================================
# 7. ゲーム終了（タイトルへ戻る）
# ============================================================================

func _on_quit_menu_pressed() -> void:
	if _quit_dialog != null:
		_quit_dialog.popup_centered()


func _on_confirm_return_title() -> void:
	if return_to_title_requested.get_connections().is_empty():
		get_tree().change_scene_to_file(BuildMode.get_entry_scene_path())
	else:
		return_to_title_requested.emit()
