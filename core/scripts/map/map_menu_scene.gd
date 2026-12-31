extends Control
class_name MapMenuScene

## マップ上で開くメニューのプロトタイプシーン。
## パーティ概要 / アイテム / スキル / 装備 / ステータス / セーブ・ロード / ゲーム終了（タイトルへ戻る）を提供する。
## マップシーン上のオーバーレイとしても、単体シーンとしても起動して動作確認できる。

signal menu_closed()
signal return_to_title_requested()
signal save_loaded(map_context: Dictionary)
signal common_event_requested(common_event_ids: PackedStringArray)
signal teleport_transfer_requested(config: Dictionary)

const _PagedSkillItemListView := preload("res://core/scripts/common/paged_skill_item_list_view.gd")
const _TwoStepButtonList := preload("res://core/scripts/common/two_step_button_list.gd")
const _IconGraphicHelper := preload("res://core/scripts/common/icon_graphic_helper.gd")

const LIST_GRID_COLS := 2
const LIST_GRID_ROWS := 5

enum Section {
	PARTY = 0,
	ITEM = 1,
	SKILL = 2,
	EQUIP = 3,
	STATUS = 4,
	SAVE = 5,
	ITEM_SLOT = 6,
	TACTIC = 7,
	SKILL_SLOT = 8,
	MASTERY = 9,
	JOB = 10,
	FORMATION = 11,
}

const SIDEBAR_COMMANDS_PER_PAGE := 6

var _session: MapRuntimeSession = null
var _map_context: Dictionary = {}
var _current_section: int = Section.PARTY
var _remembered_sidebar_section: int = Section.PARTY
var _selected_member_idx: int = 0
var _selected_item_id: String = ""
var _selected_skill_idx: int = -1
var _selected_skill_id: String = ""
var _selected_slot_id: String = ""
var _item_target_mode: bool = false
var _skill_target_mode: bool = false

var _item_list_model: MenuSkillItemListModel = MenuSkillItemListModel.new()
var _skill_list_model: MenuSkillItemListModel = MenuSkillItemListModel.new()
var _equip_slot_list_model: MenuSkillItemListModel = MenuSkillItemListModel.new()
var _equip_bag_list_model: MenuSkillItemListModel = MenuSkillItemListModel.new()
var _item_slot_list_model: MenuSkillItemListModel = MenuSkillItemListModel.new()
var _item_slot_bag_list_model: MenuSkillItemListModel = MenuSkillItemListModel.new()

var _cmd_buttons: Dictionary = {}
var _sidebar_all_buttons: Array[Button] = []
var _sidebar_page: int = 0
var _sidebar_prev_btn: Button = null
var _sidebar_next_btn: Button = null
var _sidebar_page_label: Label = null
var _test_dmg_btn: Button = null
var _info_map_label: Label = null
var _info_gold_label: Label = null
var _info_time_label: Label = null
var _feedback_label: Label = null
var _section_title_label: Label = null
var _content_scroll: ScrollContainer = null
var _content_box: VBoxContainer = null
var _active_list_view: _PagedSkillItemListView = null
var _active_target_list: _TwoStepButtonList = null
var _active_target_back_btn: Button = null
var _target_cursor_index: int = -1
var _equip_slot_view: _PagedSkillItemListView = null
var _equip_bag_view: _PagedSkillItemListView = null
var _equip_ep_info_label: Label = null
var _equip_bag_header_label: Label = null
var _equip_desc_label: Label = null
var _equip_active_pane: String = "slot"
var _equip_updating_views: bool = false
var _selected_item_slot_idx: int = 0
var _item_slot_view: _PagedSkillItemListView = null
var _item_slot_bag_view: _PagedSkillItemListView = null
var _item_slot_info_label: Label = null
var _item_slot_bag_header_label: Label = null
var _item_slot_desc_label: Label = null
var _item_slot_active_pane: String = "slot"
var _item_slot_updating_views: bool = false

var _quit_overlay: Control = null
var _quit_window_panel: PanelContainer = null
var _quit_cancel_btn: Button = null
var _overwrite_save_overlay: Control = null
var _overwrite_save_window_panel: PanelContainer = null
var _overwrite_save_title_label: Label = null
var _overwrite_save_msg_label: Label = null
var _overwrite_save_ok_btn: Button = null
var _overwrite_save_cancel_btn: Button = null
var _pending_save_slot: int = -1
var _job_opened_by_event: bool = false
var _pending_save_action: String = ""
var _pending_save_return_btn: Button = null
var _member_selector_buttons: Array[Button] = []
var _quit_menu_btn: Button = null
var _options_menu_btn: Button = null
var _teleport_menu_btn: Button = null
var _enemy_encyclopedia_menu_btn: Button = null
var _item_encyclopedia_menu_btn: Button = null
var _encyclopedia_overlay: EncyclopediaOverlay = null
var _mastery_reset_dialog: ConfirmationDialog = null
var _job_reset_dialog: ConfirmationDialog = null
var _skill_slot_action_buttons: Array[Button] = []
var _mastery_action_buttons: Array[Button] = []
var _job_action_buttons: Array[Button] = []
var _formation_first_idx: int = -1
var _formation_focus_idx: int = 0
var _formation_member_buttons: Array[Button] = []
var _formation_cancel_btn: Button = null
var _formation_back_btn: Button = null
var _job_selected_tag_filter: String = ""
var _pending_skill_slot_focus_idx: int = -1
var _pending_mastery_focus_idx: int = -1
var _pending_job_focus_idx: int = -1
var _teleport_overlay: TeleportSelectOverlay = null
var _pending_teleport_skill: Dictionary = {} # { "user_idx": int, "skill_id": String }
var _options_overlay: OptionsOverlay = null
var _left_sidebar_panel: PanelContainer = null
var _party_first_focus_btn: Button = null
var _party_first_focus_card: Control = null
var _save_first_focus_btn: Button = null
var _save_first_focus_card: Control = null
var _save_first_focus_slot: int = 1
var _pending_save_focus_slot: int = -1
var _pending_save_focus_kind: String = ""


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()
	preload("res://core/scripts/common/touch_ui_helper.gd").apply_scrollbar_theme(self)
	preload("res://core/scripts/common/system_se_ui_helper.gd").attach_to_scene(self)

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


func open_menu(session: MapRuntimeSession, map_context: Dictionary = {}, initial_section: int = Section.PARTY) -> void:
	GameOptionsManager.ensure_initialized(true)
	AudioManager.play_system_ok()
	_session = session
	_map_context = map_context.duplicate(true)
	if _session != null and not _session.party.is_empty():
		_selected_member_idx = clampi(_selected_member_idx, 0, _session.party.size() - 1)
	else:
		_selected_member_idx = 0
	_current_section = initial_section
	_remembered_sidebar_section = initial_section
	_sidebar_page = 0
	_selected_item_id = ""
	_selected_skill_idx = -1
	_selected_skill_id = ""
	_selected_slot_id = ""
	_item_target_mode = false
	_skill_target_mode = false
	_target_cursor_index = -1
	_item_list_model.clear()
	_skill_list_model.clear()
	_equip_slot_list_model.clear()
	_equip_bag_list_model.clear()
	_equip_active_pane = "slot"
	_selected_item_slot_idx = 0
	_item_slot_list_model.clear()
	_item_slot_bag_list_model.clear()
	_item_slot_active_pane = "slot"
	_formation_first_idx = -1
	_formation_focus_idx = 0
	visible = true
	_set_feedback("コマンドを選択してください（Esc キーでマップへ戻ります）。", false)
	_refresh_all()
	_focus_sidebar_section_button(initial_section)
	call_deferred("_focus_sidebar_section_button", initial_section)


## イベントコマンド「セーブ画面の呼び出し」用：セーブ/ロードセクションでメニューを開く
func open_save_menu(session: MapRuntimeSession, map_context: Dictionary = {}) -> void:
	open_menu(session, map_context, Section.SAVE)


## イベントコマンド「職業画面の実行」用：職業セクションを指定味方（パーティ内）で開く
func open_job_menu(session: MapRuntimeSession, map_context: Dictionary = {}, target_actor_id: String = "") -> void:
	_job_opened_by_event = true
	if session != null and not target_actor_id.strip_edges().is_empty():
		var idx := session.find_party_member_index(target_actor_id)
		if idx >= 0:
			_selected_member_idx = idx
	open_menu(session, map_context, Section.JOB)


func close_menu() -> void:
	if _quit_overlay != null:
		_quit_overlay.visible = false
	if _overwrite_save_overlay != null:
		_overwrite_save_overlay.visible = false
	if _options_overlay != null:
		_options_overlay.visible = false
	if _teleport_overlay != null:
		_teleport_overlay.visible = false
	if _encyclopedia_overlay != null:
		_encyclopedia_overlay.visible = false
	_pending_teleport_skill.clear()
	_pending_save_slot = -1
	_job_opened_by_event = false
	_pending_save_action = ""
	_pending_save_return_btn = null
	visible = false
	menu_closed.emit()


func _input(event: InputEvent) -> void:
	if not visible or not is_visible_in_tree():
		return
	if (_quit_overlay != null and _quit_overlay.visible) or (_overwrite_save_overlay != null and _overwrite_save_overlay.visible) or (_options_overlay != null and _options_overlay.visible) or (_teleport_overlay != null and _teleport_overlay.visible) or (_encyclopedia_overlay != null and _encyclopedia_overlay.visible):
		return
	if _current_section == Section.FORMATION and _is_right_click_pressed_event(event):
		_handle_formation_cancel_action()
		get_viewport().set_input_as_handled()
		return
	if _current_section == Section.STATUS and _content_scroll != null:
		var focus_owner := get_viewport().gui_get_focus_owner()
		if focus_owner == _content_scroll:
			if event.is_action_pressed("ui_down", true):
				_scroll_status_content(48)
				get_viewport().set_input_as_handled()
				return
			if event.is_action_pressed("ui_up", true):
				if _content_scroll.scroll_vertical > 0:
					_scroll_status_content(-48)
				elif not GameOptionsManager.is_echo_like_event(event):
					_focus_member_selector_current()
				get_viewport().set_input_as_handled()
				return
			if event.is_action_pressed("ui_left", false):
				_focus_sidebar_section_button(Section.STATUS)
				get_viewport().set_input_as_handled()
				return


func _get_sidebar_section_for_button(ctrl: Control) -> int:
	if ctrl == null:
		return -1
	for sec_id in _cmd_buttons.keys():
		if _cmd_buttons[sec_id] == ctrl:
			return int(sec_id)
	return -1


func _is_in_left_sidebar(ctrl: Control) -> bool:
	if ctrl == null:
		return false
	if _is_sidebar_button_focused(ctrl):
		return true
	return _left_sidebar_panel != null and (ctrl == _left_sidebar_panel or _left_sidebar_panel.is_ancestor_of(ctrl))


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if _options_overlay != null and _options_overlay.visible:
		return
	var focus_owner := get_viewport().gui_get_focus_owner()
	if GameOptionsManager.is_cancel_pressed_event(event, false):
		if _current_section == Section.FORMATION and not ((_quit_overlay != null and _quit_overlay.visible) or (_overwrite_save_overlay != null and _overwrite_save_overlay.visible)):
			_handle_formation_cancel_action()
			get_viewport().set_input_as_handled()
			return
		AudioManager.play_system_cancel()
		if _quit_overlay != null and _quit_overlay.visible:
			_close_quit_overlay()
		elif _overwrite_save_overlay != null and _overwrite_save_overlay.visible:
			_close_overwrite_save_overlay()
		elif _current_section == Section.ITEM and _item_target_mode:
			_item_target_mode = false
			_target_cursor_index = -1
			_rebuild_section_content()
			call_deferred("_focus_active_list_slot")
		elif _current_section == Section.SKILL and _skill_target_mode:
			_skill_target_mode = false
			_target_cursor_index = -1
			_rebuild_section_content()
			call_deferred("_focus_active_list_slot")
		elif _current_section == Section.EQUIP and _equip_bag_view != null and _equip_bag_view.is_focus_inside(focus_owner):
			_equip_active_pane = "slot"
			if _equip_slot_view != null:
				_equip_slot_view.focus_first_or_current_slot()
			_update_equip_description_label()
		elif _current_section == Section.ITEM_SLOT and _item_slot_bag_view != null and _item_slot_bag_view.is_focus_inside(focus_owner):
			_item_slot_active_pane = "slot"
			if _item_slot_view != null:
				_item_slot_view.focus_first_or_current_slot()
			_update_item_slot_description_label()
		elif _current_section == Section.STATUS and _content_scroll != null and focus_owner == _content_scroll:
			_focus_member_selector_current()
		elif _current_section == Section.SKILL_SLOT and focus_owner != null and _skill_slot_action_buttons.has(focus_owner):
			_focus_member_selector_current()
		elif _current_section == Section.MASTERY and focus_owner != null and _mastery_action_buttons.has(focus_owner):
			_focus_member_selector_current()
		elif _current_section == Section.JOB and focus_owner != null and _job_action_buttons.has(focus_owner):
			_focus_member_selector_current()
		elif not _is_in_left_sidebar(focus_owner):
			var back_sec := _remembered_sidebar_section if _cmd_buttons.has(_remembered_sidebar_section) else _current_section
			_focus_sidebar_section_button(back_sec)
		else:
			close_menu()
		get_viewport().set_input_as_handled()
		return

	if (_quit_overlay != null and _quit_overlay.visible) or (_overwrite_save_overlay != null and _overwrite_save_overlay.visible):
		return

	if _current_section == Section.EQUIP and _equip_slot_view != null and _equip_bag_view != null:
		if event.is_action_pressed("ui_right", false) and _equip_slot_view.is_slot_button_focused(focus_owner):
			if _equip_bag_view.focus_first_or_current_slot():
				get_viewport().set_input_as_handled()
				return
		elif event.is_action_pressed("ui_left", false) and _equip_bag_view.is_slot_button_focused(focus_owner):
			if _equip_slot_view.focus_first_or_current_slot():
				get_viewport().set_input_as_handled()
				return

	if _current_section == Section.ITEM_SLOT and _item_slot_view != null and _item_slot_bag_view != null:
		if event.is_action_pressed("ui_right", false) and _item_slot_view.is_slot_button_focused(focus_owner):
			if _item_slot_bag_view.focus_first_or_current_slot():
				get_viewport().set_input_as_handled()
				return
		elif event.is_action_pressed("ui_left", false) and _item_slot_bag_view.is_slot_button_focused(focus_owner):
			if _item_slot_view.focus_first_or_current_slot():
				get_viewport().set_input_as_handled()
				return

	if event.is_action_pressed("ui_right", false) and _is_sidebar_button_focused(focus_owner):
		var focused_sec := _get_sidebar_section_for_button(focus_owner)
		if focused_sec >= 0:
			_remembered_sidebar_section = focused_sec
			if focused_sec != _current_section:
				_switch_section(focused_sec)
		if _current_section == Section.PARTY and _party_first_focus_btn != null and is_instance_valid(_party_first_focus_btn) and _party_first_focus_btn.is_visible_in_tree() and not _party_first_focus_btn.disabled:
			_focus_party_initial_card()
			get_viewport().set_input_as_handled()
			return
		elif _active_list_view != null and _active_list_view.is_visible_in_tree():
			if _active_list_view.focus_first_or_current_slot():
				get_viewport().set_input_as_handled()
				return
		elif _active_target_list != null and _active_target_list.is_visible_in_tree():
			if _active_target_list.focus_first_enabled():
				get_viewport().set_input_as_handled()
				return
		elif _current_section in [Section.STATUS, Section.SKILL_SLOT, Section.MASTERY, Section.JOB] and not _member_selector_buttons.is_empty():
			_focus_member_selector_current()
			get_viewport().set_input_as_handled()
			return
		elif _current_section == Section.SAVE and _save_first_focus_btn != null and is_instance_valid(_save_first_focus_btn) and _save_first_focus_btn.is_visible_in_tree() and not _save_first_focus_btn.disabled:
			_focus_save_initial_slot()
			get_viewport().set_input_as_handled()
			return
		elif _current_section == Section.TACTIC and _focus_tactic_initial_option():
			get_viewport().set_input_as_handled()
			return
		elif _current_section == Section.FORMATION and _focus_formation_member(_formation_focus_idx):
			get_viewport().set_input_as_handled()
			return

	if _active_target_list != null and _active_target_list.is_visible_in_tree() and not _is_sidebar_button_focused(focus_owner):
		if _active_target_list.handle_vertical_navigation(event, _active_target_back_btn):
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
	WindowSkinHelper.apply_window_style(left_panel, 8.0, 8.0, 8.0, 8.0)
	root_hbox.add_child(left_panel)
	_left_sidebar_panel = left_panel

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
		{ "id": Section.SKILL_SLOT, "label": "スキル設定" },
		{ "id": Section.MASTERY, "label": "極意強化" },
		{ "id": Section.JOB, "label": "職業" },
		{ "id": Section.EQUIP, "label": "装備" },
		{ "id": Section.ITEM_SLOT, "label": "アイテムスロット" },
		{ "id": Section.TACTIC, "label": "作戦変更" },
		{ "id": Section.STATUS, "label": "ステータス" },
		{ "id": Section.FORMATION, "label": "並び替え" },
		{ "id": Section.SAVE, "label": "セーブ / ロード" },
	]
	_sidebar_all_buttons.clear()
	for item in cmd_defs:
		var btn := Button.new()
		if int(item["id"]) == Section.ITEM_SLOT:
			btn.name = "MenuItemSlotButton"
		elif int(item["id"]) == Section.SKILL_SLOT:
			btn.name = "MenuSkillSlotButton"
		elif int(item["id"]) == Section.MASTERY:
			btn.name = "MenuMasteryButton"
		elif int(item["id"]) == Section.JOB:
			btn.name = "MenuJobButton"
		elif int(item["id"]) == Section.TACTIC:
			btn.name = "MenuTacticButton"
		elif int(item["id"]) == Section.FORMATION:
			btn.name = "MenuFormationButton"
		btn.text = item["label"]
		btn.custom_minimum_size = Vector2(0, 40)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var sec_id: int = item["id"]
		if sec_id == Section.FORMATION:
			btn.gui_input.connect(func(ev: InputEvent) -> void:
				if not btn.disabled:
					return
				var is_primary_press := false
				if ev is InputEventMouseButton:
					var mb := ev as InputEventMouseButton
					is_primary_press = mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT
				elif ev is InputEventScreenTouch:
					is_primary_press = (ev as InputEventScreenTouch).pressed
				if is_primary_press:
					AudioManager.play_system_buzzer()
					if _session != null:
						_set_feedback(_session.get_formation_disabled_reason(), true)
			)
		btn.pressed.connect(func() -> void:
			if sec_id == Section.FORMATION and (_session == null or not _session.can_execute_formation()):
				AudioManager.play_system_buzzer()
				if _session != null:
					_set_feedback(_session.get_formation_disabled_reason(), true)
				return
			_remembered_sidebar_section = sec_id
			_switch_section(sec_id)
			if sec_id == Section.PARTY:
				_focus_party_initial_card()
			elif sec_id in [Section.SKILL, Section.SKILL_SLOT, Section.MASTERY, Section.JOB, Section.EQUIP, Section.ITEM_SLOT, Section.STATUS]:
				_focus_member_selector_current()
			elif sec_id == Section.ITEM and _active_list_view != null:
				_active_list_view.focus_first_or_current_slot()
			elif sec_id == Section.SAVE:
				_focus_save_initial_slot()
			elif sec_id == Section.TACTIC:
				_focus_tactic_initial_option()
			elif sec_id == Section.FORMATION:
				_focus_formation_member(0)
		)
		left_vbox.add_child(btn)
		_cmd_buttons[sec_id] = btn
		_sidebar_all_buttons.append(btn)

	var tp_btn := Button.new()
	tp_btn.name = "MenuTeleportButton"
	tp_btn.text = "テレポート"
	tp_btn.custom_minimum_size = Vector2(0, 40)
	tp_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	WindowSkinHelper.apply_runtime_button_style(tp_btn, false, false, 10.0, 6.0, 10.0, 6.0)
	tp_btn.pressed.connect(_on_teleport_menu_pressed)
	left_vbox.add_child(tp_btn)
	_teleport_menu_btn = tp_btn
	_sidebar_all_buttons.append(tp_btn)

	var enc_e_btn := Button.new()
	enc_e_btn.name = "MenuEnemyEncyclopediaButton"
	enc_e_btn.text = "エネミー図鑑"
	enc_e_btn.custom_minimum_size = Vector2(0, 40)
	enc_e_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	WindowSkinHelper.apply_runtime_button_style(enc_e_btn, false, false, 10.0, 6.0, 10.0, 6.0)
	enc_e_btn.pressed.connect(func() -> void:
		_ensure_encyclopedia_overlay().open_enemy_encyclopedia(_session)
	)
	left_vbox.add_child(enc_e_btn)
	_enemy_encyclopedia_menu_btn = enc_e_btn
	_sidebar_all_buttons.append(enc_e_btn)

	var enc_i_btn := Button.new()
	enc_i_btn.name = "MenuItemEncyclopediaButton"
	enc_i_btn.text = "アイテム図鑑"
	enc_i_btn.custom_minimum_size = Vector2(0, 40)
	enc_i_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	WindowSkinHelper.apply_runtime_button_style(enc_i_btn, false, false, 10.0, 6.0, 10.0, 6.0)
	enc_i_btn.pressed.connect(func() -> void:
		_ensure_encyclopedia_overlay().open_item_encyclopedia(_session)
	)
	left_vbox.add_child(enc_i_btn)
	_item_encyclopedia_menu_btn = enc_i_btn
	_sidebar_all_buttons.append(enc_i_btn)

	var options_btn := Button.new()
	options_btn.name = "MenuOptionsButton"
	options_btn.text = "オプション"
	options_btn.custom_minimum_size = Vector2(0, 40)
	options_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	WindowSkinHelper.apply_runtime_button_style(options_btn, false, false, 10.0, 6.0, 10.0, 6.0)
	options_btn.pressed.connect(_on_options_menu_pressed)
	left_vbox.add_child(options_btn)
	_options_menu_btn = options_btn
	_sidebar_all_buttons.append(options_btn)

	var quit_btn := Button.new()
	quit_btn.text = "ゲーム終了（タイトルへ）"
	quit_btn.custom_minimum_size = Vector2(0, 40)
	quit_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	quit_btn.modulate = Color(1.0, 0.78, 0.78)
	WindowSkinHelper.apply_runtime_button_style(quit_btn, false, false, 10.0, 6.0, 10.0, 6.0)
	quit_btn.pressed.connect(_on_quit_menu_pressed)
	left_vbox.add_child(quit_btn)
	_quit_menu_btn = quit_btn
	_sidebar_all_buttons.append(quit_btn)

	var close_btn := Button.new()
	close_btn.text = "メニューを閉じる (Esc)"
	close_btn.set_meta(&"system_se_kind", "none")
	close_btn.custom_minimum_size = Vector2(0, 38)
	WindowSkinHelper.apply_runtime_button_style(close_btn, false, false, 10.0, 6.0, 10.0, 6.0)
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_system_cancel()
		close_menu()
	)
	left_vbox.add_child(close_btn)
	_sidebar_all_buttons.append(close_btn)

	# 左サイドバーページ切替（スクロールを使わずに「前へ」「次へ」でページ分け）
	var page_row := HBoxContainer.new()
	page_row.name = "SidebarPaginationRow"
	page_row.add_theme_constant_override("separation", 6)
	left_vbox.add_child(page_row)

	_sidebar_prev_btn = Button.new()
	_sidebar_prev_btn.name = "SidebarPrevPageButton"
	_sidebar_prev_btn.text = "前へ"
	_sidebar_prev_btn.custom_minimum_size = Vector2(68, 34)
	_sidebar_prev_btn.pressed.connect(func() -> void:
		_change_sidebar_page(-1)
	)
	page_row.add_child(_sidebar_prev_btn)

	_sidebar_page_label = Label.new()
	_sidebar_page_label.name = "SidebarPageLabel"
	_sidebar_page_label.text = "1 / 1"
	_sidebar_page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sidebar_page_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page_row.add_child(_sidebar_page_label)

	_sidebar_next_btn = Button.new()
	_sidebar_next_btn.name = "SidebarNextPageButton"
	_sidebar_next_btn.text = "次へ"
	_sidebar_next_btn.custom_minimum_size = Vector2(68, 34)
	_sidebar_next_btn.pressed.connect(func() -> void:
		_change_sidebar_page(1)
	)
	page_row.add_child(_sidebar_next_btn)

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
	WindowSkinHelper.apply_window_style(right_panel, 8.0, 8.0, 8.0, 8.0)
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
	WindowSkinHelper.apply_window_style(feedback_panel, 6.0, 6.0, 6.0, 6.0)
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

	_content_scroll = ScrollContainer.new()
	_content_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right_vbox.add_child(_content_scroll)

	_content_box = VBoxContainer.new()
	_content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content_box.add_theme_constant_override("separation", 10)
	_content_scroll.add_child(_content_box)
	WindowSkinHelper.attach_scroll_arrows(_content_scroll, right_panel)

	# 終了確認カスタムウィンドウ（ゲーム側専用ウィンドウ描画）
	_quit_overlay = Control.new()
	_quit_overlay.name = "MenuQuitOverlay"
	_quit_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_quit_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_quit_overlay.visible = false
	add_child(_quit_overlay)

	var quit_bg := ColorRect.new()
	quit_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	quit_bg.color = Color(0.02, 0.03, 0.06, 0.72)
	_quit_overlay.add_child(quit_bg)

	var quit_center := CenterContainer.new()
	quit_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_quit_overlay.add_child(quit_center)

	_quit_window_panel = PanelContainer.new()
	_quit_window_panel.name = "MenuQuitWindowPanel"
	_quit_window_panel.custom_minimum_size = Vector2(440, 0)
	WindowSkinHelper.apply_window_style(_quit_window_panel, 12.0, 10.0, 12.0, 10.0)
	quit_center.add_child(_quit_window_panel)

	var qpad := MarginContainer.new()
	qpad.add_theme_constant_override("margin_left", 18)
	qpad.add_theme_constant_override("margin_top", 14)
	qpad.add_theme_constant_override("margin_right", 18)
	qpad.add_theme_constant_override("margin_bottom", 14)
	_quit_window_panel.add_child(qpad)

	var qvb := VBoxContainer.new()
	qvb.add_theme_constant_override("separation", 10)
	qpad.add_child(qvb)

	var qtitle := Label.new()
	qtitle.text = "ゲーム終了"
	qtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	qtitle.add_theme_font_size_override("font_size", 18)
	qtitle.add_theme_color_override("font_color", Color(0.95, 0.92, 0.72))
	qvb.add_child(qtitle)
	qvb.add_child(HSeparator.new())

	var qmsg := Label.new()
	qmsg.text = "タイトル画面に戻りますか？\n（未セーブのデータは失われます）"
	qmsg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	qmsg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	qmsg.add_theme_font_size_override("font_size", 14)
	qvb.add_child(qmsg)

	var q_to_title_btn := Button.new()
	q_to_title_btn.name = "QuitToTitleButton"
	q_to_title_btn.text = "タイトルへ戻る"
	q_to_title_btn.custom_minimum_size = Vector2(0, 40)
	WindowSkinHelper.apply_runtime_button_style(q_to_title_btn, false, false, 12.0, 6.0, 12.0, 6.0)
	q_to_title_btn.pressed.connect(func() -> void:
		_close_quit_overlay()
		_on_confirm_return_title()
	)
	qvb.add_child(q_to_title_btn)

	var q_app_btn := Button.new()
	q_app_btn.name = "QuitAppButton"
	q_app_btn.text = "アプリを終了"
	q_app_btn.custom_minimum_size = Vector2(0, 40)
	WindowSkinHelper.apply_runtime_button_style(q_app_btn, false, false, 12.0, 6.0, 12.0, 6.0)
	q_app_btn.pressed.connect(func() -> void:
		get_tree().quit()
	)
	qvb.add_child(q_app_btn)

	_quit_cancel_btn = Button.new()
	_quit_cancel_btn.name = "QuitCancelButton"
	_quit_cancel_btn.text = "キャンセル"
	_quit_cancel_btn.set_meta(&"system_se_kind", "none")
	_quit_cancel_btn.custom_minimum_size = Vector2(0, 40)
	WindowSkinHelper.apply_runtime_button_style(_quit_cancel_btn, false, false, 12.0, 6.0, 12.0, 6.0)
	_quit_cancel_btn.pressed.connect(func() -> void:
		AudioManager.play_system_cancel()
		_close_quit_overlay()
	)
	qvb.add_child(_quit_cancel_btn)
	WindowSkinHelper.bind_vertical_button_neighbors([q_to_title_btn, q_app_btn, _quit_cancel_btn])

	# セーブ上書き確認カスタムウィンドウ
	_overwrite_save_overlay = Control.new()
	_overwrite_save_overlay.name = "OverwriteSaveOverlay"
	_overwrite_save_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overwrite_save_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_overwrite_save_overlay.visible = false
	add_child(_overwrite_save_overlay)

	var ow_bg := ColorRect.new()
	ow_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	ow_bg.color = Color(0.02, 0.03, 0.06, 0.72)
	_overwrite_save_overlay.add_child(ow_bg)

	var ow_center := CenterContainer.new()
	ow_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overwrite_save_overlay.add_child(ow_center)

	_overwrite_save_window_panel = PanelContainer.new()
	_overwrite_save_window_panel.name = "OverwriteSaveWindowPanel"
	_overwrite_save_window_panel.custom_minimum_size = Vector2(440, 0)
	WindowSkinHelper.apply_window_style(_overwrite_save_window_panel, 12.0, 10.0, 12.0, 10.0)
	ow_center.add_child(_overwrite_save_window_panel)

	var ow_pad := MarginContainer.new()
	ow_pad.add_theme_constant_override("margin_left", 18)
	ow_pad.add_theme_constant_override("margin_top", 14)
	ow_pad.add_theme_constant_override("margin_right", 18)
	ow_pad.add_theme_constant_override("margin_bottom", 14)
	_overwrite_save_window_panel.add_child(ow_pad)

	var ow_vb := VBoxContainer.new()
	ow_vb.add_theme_constant_override("separation", 10)
	ow_pad.add_child(ow_vb)

	_overwrite_save_title_label = Label.new()
	_overwrite_save_title_label.text = "セーブ上書き確認"
	_overwrite_save_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overwrite_save_title_label.add_theme_font_size_override("font_size", 18)
	_overwrite_save_title_label.add_theme_color_override("font_color", Color(0.95, 0.92, 0.72))
	ow_vb.add_child(_overwrite_save_title_label)
	ow_vb.add_child(HSeparator.new())

	_overwrite_save_msg_label = Label.new()
	_overwrite_save_msg_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_overwrite_save_msg_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overwrite_save_msg_label.add_theme_font_size_override("font_size", 14)
	ow_vb.add_child(_overwrite_save_msg_label)

	var ow_row := HBoxContainer.new()
	ow_row.alignment = BoxContainer.ALIGNMENT_CENTER
	ow_row.add_theme_constant_override("separation", 12)
	ow_vb.add_child(ow_row)

	_overwrite_save_ok_btn = Button.new()
	_overwrite_save_ok_btn.name = "OverwriteSaveOkButton"
	_overwrite_save_ok_btn.text = "上書きセーブ"
	_overwrite_save_ok_btn.set_meta(&"system_se_kind", "none")
	_overwrite_save_ok_btn.custom_minimum_size = Vector2(130, 38)
	WindowSkinHelper.apply_runtime_button_style(_overwrite_save_ok_btn, false, false, 10.0, 6.0, 10.0, 6.0)
	_overwrite_save_ok_btn.pressed.connect(func() -> void:
		var slot := _pending_save_slot
		var action := _pending_save_action
		var return_btn := _pending_save_return_btn
		_pending_save_slot = -1
		_pending_save_action = ""
		_pending_save_return_btn = null
		if action == "load":
			AudioManager.play_system_load()
		else:
			AudioManager.play_system_save()
		if _overwrite_save_overlay != null:
			_overwrite_save_overlay.visible = false
		if action == "load" and (slot > 0 or MapRuntimeSession.is_auto_save_slot(slot)):
			_execute_load(slot, return_btn)
		elif action == "save" and slot > 0:
			_execute_save(slot)
	)
	ow_row.add_child(_overwrite_save_ok_btn)

	_overwrite_save_cancel_btn = Button.new()
	_overwrite_save_cancel_btn.name = "OverwriteSaveCancelButton"
	_overwrite_save_cancel_btn.text = "キャンセル"
	_overwrite_save_cancel_btn.set_meta(&"system_se_kind", "none")
	_overwrite_save_cancel_btn.custom_minimum_size = Vector2(130, 38)
	WindowSkinHelper.apply_runtime_button_style(_overwrite_save_cancel_btn, false, false, 10.0, 6.0, 10.0, 6.0)
	_overwrite_save_cancel_btn.pressed.connect(func() -> void:
		AudioManager.play_system_cancel()
		_close_overwrite_save_overlay()
	)
	ow_row.add_child(_overwrite_save_cancel_btn)

	_overwrite_save_ok_btn.focus_neighbor_left = _overwrite_save_ok_btn.get_path_to(_overwrite_save_ok_btn)
	_overwrite_save_ok_btn.focus_neighbor_right = _overwrite_save_ok_btn.get_path_to(_overwrite_save_cancel_btn)
	_overwrite_save_ok_btn.focus_neighbor_top = _overwrite_save_ok_btn.get_path_to(_overwrite_save_ok_btn)
	_overwrite_save_ok_btn.focus_neighbor_bottom = _overwrite_save_ok_btn.get_path_to(_overwrite_save_ok_btn)
	_overwrite_save_cancel_btn.focus_neighbor_left = _overwrite_save_cancel_btn.get_path_to(_overwrite_save_ok_btn)
	_overwrite_save_cancel_btn.focus_neighbor_right = _overwrite_save_cancel_btn.get_path_to(_overwrite_save_cancel_btn)
	_overwrite_save_cancel_btn.focus_neighbor_top = _overwrite_save_cancel_btn.get_path_to(_overwrite_save_cancel_btn)
	_overwrite_save_cancel_btn.focus_neighbor_bottom = _overwrite_save_cancel_btn.get_path_to(_overwrite_save_cancel_btn)

	# オプション設定カスタムウィンドウ
	_options_overlay = OptionsOverlay.new()
	_options_overlay.closed.connect(_on_options_menu_closed)
	add_child(_options_overlay)


func _set_feedback(text: String, is_error: bool) -> void:
	if _feedback_label == null:
		return
	_feedback_label.text = text
	_feedback_label.modulate = Color(1.0, 0.55, 0.55) if is_error else Color(0.84, 0.94, 1.0)


func _switch_section(sec: int) -> void:
	_current_section = sec
	if _cmd_buttons.has(sec):
		_remembered_sidebar_section = sec
	_item_target_mode = false
	_skill_target_mode = false
	_target_cursor_index = -1
	_formation_first_idx = -1
	_formation_focus_idx = 0
	if sec == Section.ITEM:
		_selected_item_id = ""
		_item_list_model.reset_navigation()
	elif sec == Section.SKILL:
		_selected_skill_idx = -1
		_selected_skill_id = ""
		_skill_list_model.reset_navigation()
	elif sec == Section.EQUIP:
		_equip_active_pane = "slot"
		_equip_slot_list_model.reset_navigation()
		_equip_bag_list_model.reset_navigation()
	elif sec == Section.ITEM_SLOT:
		_selected_item_slot_idx = 0
		_item_slot_active_pane = "slot"
		_item_slot_list_model.reset_navigation()
		_item_slot_bag_list_model.reset_navigation()
	_pending_save_focus_slot = -1
	_pending_save_focus_kind = ""
	_refresh_all()


func _refresh_all() -> void:
	_refresh_sidebar()
	_rebuild_section_content()


func _refresh_sidebar() -> void:
	var item_slots_enabled := (_session != null and _session.is_item_slot_system_enabled())
	var skill_slots_enabled := (_session != null and _session.is_skill_slot_system_enabled())
	var mastery_enabled := (_session != null and _session.is_mastery_menu_enabled())
	var job_enabled := (_session != null and _session.is_job_menu_enabled())
	var formation_shown := (_session != null and _session.is_formation_menu_shown())
	var formation_allowed := (_session != null and _session.can_execute_formation())
	if not item_slots_enabled and _current_section == Section.ITEM_SLOT:
		_current_section = Section.PARTY
		_remembered_sidebar_section = Section.PARTY
	if not skill_slots_enabled and _current_section == Section.SKILL_SLOT:
		_current_section = Section.PARTY
		_remembered_sidebar_section = Section.PARTY
	if not mastery_enabled and _current_section == Section.MASTERY:
		_current_section = Section.PARTY
		_remembered_sidebar_section = Section.PARTY
	var job_section_allowed := job_enabled or (_job_opened_by_event and _session != null and _session.is_job_system_enabled())
	if not job_section_allowed and _current_section == Section.JOB:
		_current_section = Section.PARTY
		_remembered_sidebar_section = Section.PARTY
	if (not formation_shown or not formation_allowed) and _current_section == Section.FORMATION:
		_current_section = Section.PARTY
		_remembered_sidebar_section = Section.PARTY
		_formation_first_idx = -1
	for sec_id in _cmd_buttons.keys():
		var btn: Button = _cmd_buttons[sec_id]
		var is_disabled_cmd := false
		if int(sec_id) == Section.ITEM_SLOT:
			btn.visible = item_slots_enabled
		elif int(sec_id) == Section.SKILL_SLOT:
			btn.visible = skill_slots_enabled
		elif int(sec_id) == Section.MASTERY:
			btn.visible = mastery_enabled
		elif int(sec_id) == Section.JOB:
			btn.visible = job_enabled
		elif int(sec_id) == Section.FORMATION:
			btn.visible = formation_shown
			is_disabled_cmd = not formation_allowed
			btn.disabled = is_disabled_cmd
			btn.focus_mode = Control.FOCUS_NONE if is_disabled_cmd else Control.FOCUS_ALL
		var is_cur: bool = (sec_id == _current_section)
		WindowSkinHelper.apply_runtime_button_style(btn, is_cur, is_disabled_cmd, 10.0, 6.0, 10.0, 6.0)
		btn.modulate = Color.WHITE
	if _teleport_menu_btn != null:
		var show_tp := (_session != null and _session.system_db != null and bool(_session.system_db.show_menu_teleport_command))
		var tp_allowed := (_session != null and _session.can_use_teleport())
		_teleport_menu_btn.visible = show_tp
		_teleport_menu_btn.disabled = not tp_allowed
		_teleport_menu_btn.focus_mode = Control.FOCUS_NONE if _teleport_menu_btn.disabled else Control.FOCUS_ALL
		WindowSkinHelper.apply_runtime_button_style(_teleport_menu_btn, false, _teleport_menu_btn.disabled, 10.0, 6.0, 10.0, 6.0)
	if _enemy_encyclopedia_menu_btn != null:
		var show_ee := (_session != null and _session.system_db != null and bool(_session.system_db.show_menu_enemy_encyclopedia_command))
		_enemy_encyclopedia_menu_btn.visible = show_ee
		WindowSkinHelper.apply_runtime_button_style(_enemy_encyclopedia_menu_btn, false, false, 10.0, 6.0, 10.0, 6.0)
	if _item_encyclopedia_menu_btn != null:
		var show_ie := (_session != null and _session.system_db != null and bool(_session.system_db.show_menu_item_encyclopedia_command))
		_item_encyclopedia_menu_btn.visible = show_ie
		WindowSkinHelper.apply_runtime_button_style(_item_encyclopedia_menu_btn, false, false, 10.0, 6.0, 10.0, 6.0)
	_refresh_sidebar_pagination()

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
		_info_gold_label.text = "所持金: %d %s" % [_session.gold, _session.get_currency_unit()]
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
	_active_list_view = null
	_active_target_list = null
	_active_target_back_btn = null
	_equip_slot_view = null
	_equip_bag_view = null
	_equip_ep_info_label = null
	_equip_bag_header_label = null
	_equip_desc_label = null
	_item_slot_view = null
	_item_slot_bag_view = null
	_item_slot_info_label = null
	_item_slot_bag_header_label = null
	_item_slot_desc_label = null
	_party_first_focus_btn = null
	_party_first_focus_card = null
	_save_first_focus_btn = null
	_save_first_focus_card = null
	_save_first_focus_slot = 1
	_formation_member_buttons.clear()
	_formation_cancel_btn = null
	_formation_back_btn = null
	_member_selector_buttons.clear()
	for btn: Button in _cmd_buttons.values():
		if btn != null:
			btn.focus_neighbor_right = NodePath()
	if _content_box == null:
		return
	for child in _content_box.get_children():
		_content_box.remove_child(child)
		child.queue_free()


func _get_eligible_sidebar_buttons() -> Array[Button]:
	var item_slots_enabled := (_session != null and _session.is_item_slot_system_enabled())
	var skill_slots_enabled := (_session != null and _session.is_skill_slot_system_enabled())
	var mastery_enabled := (_session != null and _session.is_mastery_menu_enabled())
	var job_enabled := (_session != null and _session.is_job_menu_enabled())
	var formation_shown := (_session != null and _session.is_formation_menu_shown())
	var show_tp := (_session != null and _session.system_db != null and bool(_session.system_db.show_menu_teleport_command))
	var show_ee := (_session != null and _session.system_db != null and bool(_session.system_db.show_menu_enemy_encyclopedia_command))
	var show_ie := (_session != null and _session.system_db != null and bool(_session.system_db.show_menu_item_encyclopedia_command))
	var out: Array[Button] = []
	for b: Button in _sidebar_all_buttons:
		if b == null or not is_instance_valid(b):
			continue
		if b.name == "MenuItemSlotButton" and not item_slots_enabled:
			continue
		if b.name == "MenuSkillSlotButton" and not skill_slots_enabled:
			continue
		if b.name == "MenuMasteryButton" and not mastery_enabled:
			continue
		if b.name == "MenuJobButton" and not job_enabled:
			continue
		if b.name == "MenuFormationButton" and not formation_shown:
			continue
		if b == _teleport_menu_btn and not show_tp:
			continue
		if b == _enemy_encyclopedia_menu_btn and not show_ee:
			continue
		if b == _item_encyclopedia_menu_btn and not show_ie:
			continue
		out.append(b)
	return out


func _get_sidebar_total_pages() -> int:
	var eligible := _get_eligible_sidebar_buttons()
	if eligible.is_empty():
		return 1
	return maxi(1, int(ceil(float(eligible.size()) / float(SIDEBAR_COMMANDS_PER_PAGE))))


func _refresh_sidebar_pagination() -> void:
	if _sidebar_all_buttons.is_empty():
		return
	var eligible := _get_eligible_sidebar_buttons()
	var total_pages := maxi(1, int(ceil(float(eligible.size()) / float(SIDEBAR_COMMANDS_PER_PAGE))))
	_sidebar_page = clampi(_sidebar_page, 0, total_pages - 1)
	var start_idx := _sidebar_page * SIDEBAR_COMMANDS_PER_PAGE
	var end_idx := start_idx + SIDEBAR_COMMANDS_PER_PAGE
	for b: Button in _sidebar_all_buttons:
		if b != null and is_instance_valid(b):
			b.visible = false
	for i in range(start_idx, mini(end_idx, eligible.size())):
		eligible[i].visible = true
	if _sidebar_page_label != null:
		_sidebar_page_label.text = "%d / %d" % [_sidebar_page + 1, total_pages]
	if _sidebar_prev_btn != null:
		_sidebar_prev_btn.disabled = (_sidebar_page <= 0)
		_sidebar_prev_btn.focus_mode = Control.FOCUS_NONE if _sidebar_prev_btn.disabled else Control.FOCUS_ALL
		WindowSkinHelper.apply_runtime_button_style(_sidebar_prev_btn, false, _sidebar_prev_btn.disabled, 6.0, 4.0, 6.0, 4.0)
	if _sidebar_next_btn != null:
		_sidebar_next_btn.disabled = (_sidebar_page >= total_pages - 1)
		_sidebar_next_btn.focus_mode = Control.FOCUS_NONE if _sidebar_next_btn.disabled else Control.FOCUS_ALL
		WindowSkinHelper.apply_runtime_button_style(_sidebar_next_btn, false, _sidebar_next_btn.disabled, 6.0, 4.0, 6.0, 4.0)


func _change_sidebar_page(delta: int) -> void:
	var total_pages := _get_sidebar_total_pages()
	var next_page := clampi(_sidebar_page + delta, 0, total_pages - 1)
	if next_page == _sidebar_page:
		return
	_sidebar_page = next_page
	_refresh_sidebar_pagination()
	_ensure_sidebar_focus_after_page_change(delta)


func _ensure_sidebar_focus_after_page_change(delta: int) -> void:
	# ページ切替により押した「前へ」「次へ」ボタンが無効化された場合でも、確実に有効なサイドバーボタンへフォーカスを移す
	var target: Button = null
	if delta > 0:
		if _sidebar_next_btn != null and is_instance_valid(_sidebar_next_btn) and _sidebar_next_btn.visible and not _sidebar_next_btn.disabled:
			target = _sidebar_next_btn
		elif _sidebar_prev_btn != null and is_instance_valid(_sidebar_prev_btn) and _sidebar_prev_btn.visible and not _sidebar_prev_btn.disabled:
			target = _sidebar_prev_btn
	elif delta < 0:
		if _sidebar_prev_btn != null and is_instance_valid(_sidebar_prev_btn) and _sidebar_prev_btn.visible and not _sidebar_prev_btn.disabled:
			target = _sidebar_prev_btn
		elif _sidebar_next_btn != null and is_instance_valid(_sidebar_next_btn) and _sidebar_next_btn.visible and not _sidebar_next_btn.disabled:
			target = _sidebar_next_btn
	if target == null:
		for b: Button in _get_eligible_sidebar_buttons():
			if b != null and is_instance_valid(b) and b.visible and not b.disabled:
				target = b
				break
	if target != null and target.is_inside_tree():
		target.grab_focus()


func _focus_sidebar_section_button(sec: int) -> void:
	var btn: Button = _cmd_buttons.get(sec, null) as Button
	if btn == null or not is_instance_valid(btn):
		return
	var eligible := _get_eligible_sidebar_buttons()
	var idx := eligible.find(btn)
	if idx >= 0:
		var target_page := int(idx / SIDEBAR_COMMANDS_PER_PAGE)
		if target_page != _sidebar_page:
			_sidebar_page = target_page
			_refresh_sidebar_pagination()
	if btn.visible and not btn.disabled:
		btn.grab_focus()


func _focus_member_selector_current() -> void:
	if _member_selector_buttons.is_empty():
		return
	var target_idx := clampi(_selected_member_idx, 0, _member_selector_buttons.size() - 1)
	var btn := _member_selector_buttons[target_idx]
	if btn != null and is_instance_valid(btn) and btn.visible and not btn.disabled:
		btn.grab_focus()


func _focus_party_initial_card() -> void:
	if _party_first_focus_btn != null and is_instance_valid(_party_first_focus_btn) and _party_first_focus_btn.is_visible_in_tree() and not _party_first_focus_btn.disabled:
		_party_first_focus_btn.grab_focus()
		if _party_first_focus_card != null and is_instance_valid(_party_first_focus_card):
			WindowSkinHelper.ensure_control_visible_in_scroll_safe(_content_scroll, _party_first_focus_card, _party_first_focus_card, 4, 4, true)


func _focus_tactic_initial_option() -> bool:
	if _content_box == null:
		return false
	for child in _content_box.get_children():
		var opt := _find_first_enabled_option_button(child)
		if opt != null:
			opt.grab_focus()
			return true
	return false


func _find_first_enabled_option_button(node: Node) -> OptionButton:
	if node is OptionButton:
		var opt := node as OptionButton
		if opt.visible and not opt.disabled:
			return opt
	for c in node.get_children():
		var found := _find_first_enabled_option_button(c)
		if found != null:
			return found
	return null


func _focus_save_initial_slot() -> void:
	if _save_first_focus_btn != null and is_instance_valid(_save_first_focus_btn) and _save_first_focus_btn.is_visible_in_tree() and not _save_first_focus_btn.disabled:
		_save_first_focus_btn.grab_focus()
		if _save_first_focus_card != null and is_instance_valid(_save_first_focus_card):
			WindowSkinHelper.ensure_control_visible_in_scroll_safe(_content_scroll, _save_first_focus_card, _save_first_focus_card, 4, 4, _save_first_focus_slot == 1 or MapRuntimeSession.is_auto_save_slot(_save_first_focus_slot))


func _focus_after_member_selected() -> void:
	match _current_section:
		Section.SKILL:
			if _active_list_view != null and is_instance_valid(_active_list_view):
				_active_list_view.focus_first_or_current_slot()
		Section.EQUIP:
			if _equip_slot_view != null and is_instance_valid(_equip_slot_view):
				_equip_slot_view.focus_first_or_current_slot()
		Section.ITEM_SLOT:
			if _item_slot_view != null and is_instance_valid(_item_slot_view):
				_item_slot_view.focus_first_or_current_slot()
		Section.SKILL_SLOT:
			if not _focus_skill_slot_button(0):
				_focus_member_selector_current()
		Section.MASTERY:
			var first_mastery_idx := 1 if _mastery_action_buttons.size() > 1 else 0
			if not _focus_mastery_button(first_mastery_idx):
				_focus_member_selector_current()
		Section.JOB:
			if not _focus_job_button(0):
				_focus_member_selector_current()
		Section.STATUS:
			if _content_scroll != null and is_instance_valid(_content_scroll):
				_content_scroll.scroll_vertical = 0
				_content_scroll.grab_focus()


func _focus_skill_slot_button(idx: int) -> bool:
	if _skill_slot_action_buttons.is_empty():
		return false
	var target_idx := clampi(idx, 0, _skill_slot_action_buttons.size() - 1)
	var btn := _skill_slot_action_buttons[target_idx]
	if btn != null and is_instance_valid(btn) and btn.is_inside_tree() and btn.visible and not btn.disabled:
		btn.grab_focus()
		return true
	return false


func _focus_mastery_button(idx: int) -> bool:
	if _mastery_action_buttons.is_empty():
		return false
	var target_idx := clampi(idx, 0, _mastery_action_buttons.size() - 1)
	var btn := _mastery_action_buttons[target_idx]
	if btn != null and is_instance_valid(btn) and btn.is_inside_tree() and btn.visible and not btn.disabled:
		btn.grab_focus()
		return true
	return false


func _bind_member_selector_bottom_neighbor(target: Control) -> void:
	if target == null or not is_instance_valid(target):
		return
	for btn: Button in _member_selector_buttons:
		if btn != null and is_instance_valid(btn):
			btn.focus_neighbor_bottom = btn.get_path_to(target)


func _scroll_status_content(delta: int) -> void:
	if _content_scroll == null:
		return
	var vbar := _content_scroll.get_v_scroll_bar()
	var max_scroll := maxi(0, int(ceil(vbar.max_value - vbar.page))) if vbar != null else 0
	_content_scroll.scroll_vertical = clampi(_content_scroll.scroll_vertical + delta, 0, max_scroll)


func _close_quit_overlay() -> void:
	if _quit_overlay != null:
		_quit_overlay.visible = false
	if _quit_menu_btn != null and is_instance_valid(_quit_menu_btn):
		_quit_menu_btn.grab_focus()


func _find_save_section_button(slot_idx: int, kind: String) -> Button:
	if _content_box == null:
		return null
	var prefix := "LoadSlotButton_" if kind == "load" else "SaveSlotButton_"
	if MapRuntimeSession.is_auto_save_slot(slot_idx):
		return _content_box.find_child("%sAuto" % prefix, true, false) as Button
	if slot_idx <= 0:
		return null
	return _content_box.find_child("%s%d" % [prefix, slot_idx], true, false) as Button


func _open_save_confirm_overlay(action_kind: String, slot_idx: int, return_btn: Button) -> void:
	_pending_save_slot = slot_idx
	_pending_save_action = action_kind
	_pending_save_focus_slot = slot_idx
	_pending_save_focus_kind = action_kind
	_pending_save_return_btn = return_btn
	if action_kind == "load":
		if _overwrite_save_title_label != null:
			_overwrite_save_title_label.text = "ロード確認"
		if _overwrite_save_msg_label != null:
			if MapRuntimeSession.is_auto_save_slot(slot_idx):
				_overwrite_save_msg_label.text = "オートセーブデータをロードしますか？\n（現在の進行状況は失われます）"
			else:
				_overwrite_save_msg_label.text = "セーブスロット %d のデータをロードしますか？\n（現在の進行状況は失われます）" % slot_idx
		if _overwrite_save_ok_btn != null:
			_overwrite_save_ok_btn.text = "はい"
		if _overwrite_save_cancel_btn != null:
			_overwrite_save_cancel_btn.text = "いいえ"
	else:
		if _overwrite_save_title_label != null:
			_overwrite_save_title_label.text = "セーブ上書き確認"
		if _overwrite_save_msg_label != null:
			_overwrite_save_msg_label.text = "セーブスロット %d の既存データを上書きしますか？" % slot_idx
		if _overwrite_save_ok_btn != null:
			_overwrite_save_ok_btn.text = "上書きセーブ"
		if _overwrite_save_cancel_btn != null:
			_overwrite_save_cancel_btn.text = "キャンセル"
	if _overwrite_save_overlay != null:
		_overwrite_save_overlay.visible = true
	if _overwrite_save_cancel_btn != null:
		_overwrite_save_cancel_btn.grab_focus()


func _close_overwrite_save_overlay() -> void:
	var return_btn := _pending_save_return_btn
	if (return_btn == null or not is_instance_valid(return_btn)) and _pending_save_focus_slot >= 0:
		return_btn = _find_save_section_button(_pending_save_focus_slot, _pending_save_focus_kind)
	_pending_save_slot = -1
	_pending_save_action = ""
	_pending_save_return_btn = null
	if _overwrite_save_overlay != null:
		_overwrite_save_overlay.visible = false
	_pending_save_focus_slot = -1
	_pending_save_focus_kind = ""
	if return_btn != null and is_instance_valid(return_btn) and return_btn.is_visible_in_tree() and not return_btn.disabled:
		return_btn.grab_focus()
	elif _save_first_focus_btn != null and is_instance_valid(_save_first_focus_btn) and _save_first_focus_btn.is_visible_in_tree() and not _save_first_focus_btn.disabled:
		_save_first_focus_btn.grab_focus()


func _is_sidebar_button_focused(owner_ctrl: Control) -> bool:
	if owner_ctrl == null:
		return false
	for btn: Button in _cmd_buttons.values():
		if owner_ctrl == btn:
			return true
	return false


func _focus_active_list_slot() -> void:
	if _active_list_view != null and _active_list_view.is_visible_in_tree():
		_active_list_view.focus_first_or_current_slot()


func _rebuild_section_content() -> void:
	_clear_content()
	if _content_scroll != null:
		var disable_scroll := (
			(_current_section == Section.ITEM and not _item_target_mode)
			or (_current_section == Section.SKILL and not _skill_target_mode)
			or (_current_section == Section.EQUIP)
			or (_current_section == Section.ITEM_SLOT)
		)
		_content_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED if disable_scroll else ScrollContainer.SCROLL_MODE_AUTO
		if _current_section == Section.STATUS:
			_content_scroll.focus_mode = Control.FOCUS_ALL
			_content_scroll.focus_neighbor_top = _content_scroll.get_path_to(_content_scroll)
			_content_scroll.focus_neighbor_bottom = _content_scroll.get_path_to(_content_scroll)
			_content_scroll.focus_neighbor_left = _content_scroll.get_path_to(_content_scroll)
			_content_scroll.focus_neighbor_right = _content_scroll.get_path_to(_content_scroll)
		else:
			_content_scroll.focus_mode = Control.FOCUS_NONE
			_content_scroll.focus_neighbor_top = NodePath()
			_content_scroll.focus_neighbor_bottom = NodePath()
			_content_scroll.focus_neighbor_left = NodePath()
			_content_scroll.focus_neighbor_right = NodePath()
		_content_scroll.scroll_vertical = 0
	if _session == null:
		var empty_lbl := Label.new()
		empty_lbl.text = "パーティデータが初期化されていません。"
		_content_box.add_child(empty_lbl)
		return

	match _current_section:
		Section.PARTY:
			_section_title_label.text = "パーティ概要"
			_build_party_section()
		Section.TACTIC:
			_section_title_label.text = "作戦変更（オートバトル時の作戦）"
			_build_tactic_section()
		Section.ITEM:
			_section_title_label.text = "アイテム"
			_build_item_section()
		Section.SKILL:
			_section_title_label.text = "スキル"
			_build_skill_section()
		Section.SKILL_SLOT:
			_section_title_label.text = "スキル設定（スキルスロット）"
			_build_skill_slot_section()
		Section.MASTERY:
			_section_title_label.text = "極意強化"
			_build_mastery_section()
		Section.JOB:
			_section_title_label.text = "職業"
			_build_job_section()
		Section.EQUIP:
			_section_title_label.text = "装備"
			_build_equip_section()
		Section.ITEM_SLOT:
			_section_title_label.text = "アイテムスロット"
			_build_item_slot_section()
		Section.STATUS:
			_section_title_label.text = "ステータス"
			_build_status_section()
		Section.FORMATION:
			_section_title_label.text = "並び替え"
			_build_formation_section()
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

	var party_rows: Array[Array] = []
	for i in range(_session.party.size()):
		var m := _session.party[i]
		var card := _create_member_summary_card(m, i)
		_content_box.add_child(card)
		var row_btns := card.get_meta("party_action_buttons", []) as Array
		if not row_btns.is_empty():
			party_rows.append(row_btns)
			if _party_first_focus_btn == null:
				_party_first_focus_btn = row_btns[0] as Button
				_party_first_focus_card = card

	var sidebar_party_btn: Button = _cmd_buttons.get(Section.PARTY, null) as Button
	if sidebar_party_btn != null and _party_first_focus_btn != null:
		sidebar_party_btn.focus_neighbor_right = sidebar_party_btn.get_path_to(_party_first_focus_btn)

	for r_idx in range(party_rows.size()):
		var cur_row: Array = party_rows[r_idx]
		var prev_row: Array = party_rows[r_idx - 1] if r_idx > 0 else cur_row
		var next_row: Array = party_rows[r_idx + 1] if r_idx + 1 < party_rows.size() else cur_row
		for c_idx in range(cur_row.size()):
			var b := cur_row[c_idx] as Button
			if b == null:
				continue
			if c_idx > 0:
				b.focus_neighbor_left = b.get_path_to(cur_row[c_idx - 1] as Button)
			elif sidebar_party_btn != null:
				b.focus_neighbor_left = b.get_path_to(sidebar_party_btn)
			else:
				b.focus_neighbor_left = b.get_path_to(b)
			if c_idx + 1 < cur_row.size():
				b.focus_neighbor_right = b.get_path_to(cur_row[c_idx + 1] as Button)
			else:
				b.focus_neighbor_right = b.get_path_to(b)
			var up_btn := prev_row[mini(c_idx, prev_row.size() - 1)] as Button
			var dn_btn := next_row[mini(c_idx, next_row.size() - 1)] as Button
			b.focus_neighbor_top = b.get_path_to(up_btn)
			b.focus_neighbor_bottom = b.get_path_to(dn_btn)


func _create_member_summary_card(m: BattlerState, idx: int) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	WindowSkinHelper.apply_window_style(panel, 8.0, 8.0, 8.0, 8.0)

	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 14)
	pad.add_theme_constant_override("margin_top", 10)
	pad.add_theme_constant_override("margin_right", 14)
	pad.add_theme_constant_override("margin_bottom", 10)
	panel.add_child(pad)

	var card_hb := HBoxContainer.new()
	card_hb.add_theme_constant_override("separation", 12)
	pad.add_child(card_hb)

	var face_tex: Texture2D = FaceGraphicHelper.resolve_ally_face_texture(m.get_source_data(), false, _session.face_graphic_db if _session != null else null)
	if face_tex != null:
		var face_frame := PanelContainer.new()
		face_frame.custom_minimum_size = Vector2(72, 72)
		face_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var fst := StyleBoxFlat.new()
		fst.bg_color = Color(0.06, 0.08, 0.14, 0.85)
		fst.border_color = Color(0.32, 0.48, 0.78, 0.75)
		fst.set_border_width_all(1)
		fst.set_corner_radius_all(4)
		face_frame.add_theme_stylebox_override("panel", fst)
		card_hb.add_child(face_frame)
		var frect := FaceGraphicHelper.create_fitted_face_rect(face_tex, Vector2(68, 68))
		frect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		frect.size_flags_vertical = Control.SIZE_EXPAND_FILL
		face_frame.add_child(frect)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 6)
	card_hb.add_child(vb)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	vb.add_child(head)

	var name_lbl := Label.new()
	var row_lbl_str := "後列" if m.is_back_row() else "前列"
	name_lbl.text = "[%s] %s   Lv.%d" % [row_lbl_str, m.get_display_name(), m.get_level()]
	name_lbl.add_theme_font_size_override("font_size", 17)
	name_lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.72) if m.is_alive() else Color(1.0, 0.45, 0.45))
	_apply_wrap_label(name_lbl)
	head.add_child(name_lbl)

	if _session == null or _session.is_equipment_ep_enabled():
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
	skill_btn.name = "PartySkillButton_%d" % idx
	skill_btn.text = "スキル"
	skill_btn.set_meta(&"system_se_kind", "none")
	WindowSkinHelper.apply_runtime_button_style(skill_btn, false, false, 8.0, 4.0, 8.0, 4.0)
	skill_btn.pressed.connect(func() -> void:
		AudioManager.play_system_ok()
		_selected_member_idx = idx
		_selected_skill_idx = -1
		_switch_section(Section.SKILL)
		_focus_after_member_selected()
	)
	foot.add_child(skill_btn)

	var eq_btn := Button.new()
	eq_btn.name = "PartyEquipButton_%d" % idx
	eq_btn.text = "装備"
	eq_btn.set_meta(&"system_se_kind", "none")
	WindowSkinHelper.apply_runtime_button_style(eq_btn, false, false, 8.0, 4.0, 8.0, 4.0)
	eq_btn.pressed.connect(func() -> void:
		AudioManager.play_system_ok()
		_selected_member_idx = idx
		_switch_section(Section.EQUIP)
		_focus_after_member_selected()
	)
	foot.add_child(eq_btn)

	var st_btn := Button.new()
	st_btn.name = "PartyStatusButton_%d" % idx
	st_btn.text = "詳細"
	st_btn.set_meta(&"system_se_kind", "none")
	WindowSkinHelper.apply_runtime_button_style(st_btn, false, false, 8.0, 4.0, 8.0, 4.0)
	st_btn.pressed.connect(func() -> void:
		AudioManager.play_system_ok()
		_selected_member_idx = idx
		_switch_section(Section.STATUS)
		_focus_after_member_selected()
	)
	foot.add_child(st_btn)

	var card_ref := panel
	var is_first_member := (idx == 0)
	var on_party_btn_focus := func() -> void:
		WindowSkinHelper.ensure_control_visible_in_scroll_safe(_content_scroll, card_ref, card_ref, 4, 4, is_first_member)
	skill_btn.focus_entered.connect(on_party_btn_focus)
	eq_btn.focus_entered.connect(on_party_btn_focus)
	st_btn.focus_entered.connect(on_party_btn_focus)
	panel.set_meta("party_action_buttons", [skill_btn, eq_btn, st_btn])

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
# 2. アイテム / 3. スキル 共通UI補助
# ============================================================================

func _create_skill_icon_rect(skill: SkillData) -> TextureRect:
	var icon_rect := TextureRect.new()
	icon_rect.custom_minimum_size = Vector2(_PagedSkillItemListView.DEFAULT_ICON_SIZE, _PagedSkillItemListView.DEFAULT_ICON_SIZE)
	icon_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if _session != null and skill != null:
		icon_rect.texture = _IconGraphicHelper.get_icon_atlas_for_data(_session.icon_set_db, skill)
	return icon_rect


func _create_paged_list_panel(
		header_text: String,
		empty_text: String,
		model: MenuSkillItemListModel) -> _PagedSkillItemListView:
	var list_panel := PanelContainer.new()
	list_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	WindowSkinHelper.apply_window_style(list_panel, 8.0, 6.0, 8.0, 6.0)
	_content_box.add_child(list_panel)

	var lpad := MarginContainer.new()
	lpad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lpad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lpad.add_theme_constant_override("margin_left", 12)
	lpad.add_theme_constant_override("margin_top", 8)
	lpad.add_theme_constant_override("margin_right", 12)
	lpad.add_theme_constant_override("margin_bottom", 8)
	list_panel.add_child(lpad)

	var list_vb := VBoxContainer.new()
	list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list_vb.add_theme_constant_override("separation", 6)
	lpad.add_child(list_vb)

	var list_hdr := Label.new()
	list_hdr.text = header_text
	list_hdr.add_theme_color_override("font_color", Color(0.65, 0.88, 1.0))
	_apply_wrap_label(list_hdr)
	list_vb.add_child(list_hdr)

	var list_view := _PagedSkillItemListView.new()
	list_view.empty_list_text = empty_text
	list_view.configure_layout(LIST_GRID_COLS, LIST_GRID_ROWS, false)
	list_view.set_icon_set_database(_session.icon_set_db)
	list_view.set_model(model)
	list_vb.add_child(list_view)

	_active_list_view = list_view
	return list_view


func _create_target_panel_header(
		dvb: VBoxContainer,
		skill: SkillData,
		title_text: String,
		desc_text: String,
		on_back: Callable) -> void:
	var hdr_row := HBoxContainer.new()
	hdr_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_row.add_theme_constant_override("separation", 10)
	dvb.add_child(hdr_row)

	var back_btn := Button.new()
	back_btn.name = "BackToListButton"
	back_btn.text = "← 一覧に戻る"
	back_btn.custom_minimum_size = Vector2(128, 36)
	back_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	WindowSkinHelper.apply_runtime_button_style(back_btn, false, false, 8.0, 4.0, 8.0, 4.0)
	back_btn.pressed.connect(on_back)
	hdr_row.add_child(back_btn)
	_active_target_back_btn = back_btn

	hdr_row.add_child(_create_skill_icon_rect(skill))

	var title := Label.new()
	title.text = title_text
	title.add_theme_font_size_override("font_size", 17)
	title.add_theme_color_override("font_color", Color(1.0, 0.92, 0.65))
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_apply_wrap_label(title)
	hdr_row.add_child(title)

	var desc := Label.new()
	desc.text = desc_text if not desc_text.is_empty() else "（説明なし）"
	_apply_wrap_label(desc)
	dvb.add_child(desc)

	dvb.add_child(HSeparator.new())


func _build_ally_target_two_step_list(
		dvb: VBoxContainer,
		target_scope: int,
		can_use: bool,
		self_name: String,
		on_confirm_targets: Callable) -> _TwoStepButtonList:
	var target_list := _TwoStepButtonList.new()
	target_list.name = "MenuTargetButtonList"
	dvb.add_child(target_list)

	if _session.is_all_ally_scope(target_scope):
		var all_targets := PackedInt32Array()
		for idx in range(_session.party.size()):
			if target_scope == SkillData.TARGET_SCOPE_ALL_ALLIES_EXCEPT_SELF and idx == _selected_member_idx:
				continue
			all_targets.push_back(idx)
		target_list.add_option("パーティ全員に使用する", all_targets, not can_use, 40)
	elif target_scope == SkillData.TARGET_SCOPE_SELF:
		target_list.add_option(
			"%s（自分）に使用する" % self_name,
			PackedInt32Array([_selected_member_idx]),
			not can_use,
			40
		)
	else:
		for i in range(_session.party.size()):
			if target_scope == SkillData.TARGET_SCOPE_SINGLE_ALLY_EXCEPT_SELF and i == _selected_member_idx:
				continue
			var m := _session.party[i]
			var label := "%s  Lv.%d  |  HP %d/%d  MP %d/%d" % [
				m.get_display_name(),
				m.get_level(),
				m.get_current_hp(),
				m.get_max_hp(),
				m.get_current_mp(),
				m.get_max_mp(),
			]
			target_list.add_option(label, PackedInt32Array([i]), not can_use, 38)

	target_list.selection_changed.connect(func(idx: int, _meta: Variant) -> void:
		_target_cursor_index = idx
	)
	target_list.item_activated.connect(func(_idx: int, meta: Variant) -> void:
		if meta is PackedInt32Array:
			on_confirm_targets.call(meta as PackedInt32Array)
	)
	_active_target_list = target_list
	if _active_target_back_btn != null:
		for tbtn: Button in target_list.get_buttons():
			if not tbtn.disabled:
				tbtn.focus_neighbor_top = tbtn.get_path_to(_active_target_back_btn)
				_active_target_back_btn.focus_neighbor_bottom = _active_target_back_btn.get_path_to(tbtn)
				break

	var restored_focus := false
	if _target_cursor_index >= 0 and _target_cursor_index < target_list.get_option_count():
		var tbtns := target_list.get_buttons()
		if _target_cursor_index < tbtns.size() and not tbtns[_target_cursor_index].disabled:
			target_list.set_cursor_index(_target_cursor_index, true)
			restored_focus = true
	if not restored_focus:
		if not target_list.focus_first_enabled() and _active_target_back_btn != null and is_instance_valid(_active_target_back_btn):
			_active_target_back_btn.grab_focus()
	return target_list


# ============================================================================
# 2. アイテム
# ============================================================================

func _build_item_section() -> void:
	if _item_target_mode:
		var selected_item := _session.get_item_data(_selected_item_id)
		var owned := _session.get_item_count(_selected_item_id)
		if selected_item == null or owned <= 0 or not _session.can_use_item_on_map(selected_item):
			_item_target_mode = false
			_target_cursor_index = -1
		else:
			_build_item_target_view(selected_item, owned)
			return

	_item_list_model.build_map_item_entries(_session.skill_db, _session.inventory_items)
	if not _selected_item_id.is_empty():
		if not _item_list_model.select_entry_by_id(_selected_item_id):
			_selected_item_id = ""
			_item_list_model.reset_navigation()
	else:
		_item_list_model.reset_navigation()

	var list_view := _create_paged_list_panel(
		"所持アイテム一覧（1回目で選択・説明表示 / 同じ項目を2回目または決定で対象選択）",
		"（所持しているアイテムがありません）",
		_item_list_model
	)
	list_view.cursor_changed.connect(func(_slot_idx: int, _global_idx: int, entry: Dictionary) -> void:
		_selected_item_id = str(entry.get("id", ""))
	)
	list_view.entry_activated.connect(func(_global_idx: int, entry: Dictionary) -> void:
		_selected_item_id = str(entry.get("id", ""))
		_item_target_mode = true
		_target_cursor_index = -1
		_rebuild_section_content()
	)
	list_view.entry_rejected.connect(func(_global_idx: int, entry: Dictionary) -> void:
		_selected_item_id = str(entry.get("id", ""))
		_set_feedback(str(entry.get("disabled_reason", "※ このアイテムは戦闘中のみ使用できます。")), true)
	)

	# アイテムとして使用可能な所持装備の一覧（該当装備がある場合のみ表示）
	if _session != null and _session.equipment_db != null:
		var usable_equips: Array[Dictionary] = []
		for raw_eid in _session.inventory_equipments.keys():
			var eid := str(raw_eid)
			var ecnt := _session.get_equipment_count(eid)
			if ecnt <= 0:
				continue
			var eq := _session.get_equipment_data(eid)
			if eq == null:
				continue
			var eq_item: SkillData = _session.get_item_data(eq.use_item_skill_id) if not eq.use_item_skill_id.is_empty() else null
			var has_map_ce := not eq.map_common_event_id.strip_edges().is_empty()
			if eq_item == null and not has_map_ce:
				continue
			usable_equips.append({ "eq": eq, "item": eq_item, "count": ecnt })
		if not usable_equips.is_empty():
			var eq_hdr := Label.new()
			eq_hdr.text = "■ アイテムとして使用可能な装備"
			eq_hdr.add_theme_color_override("font_color", Color(0.65, 0.88, 1.0))
			_apply_wrap_label(eq_hdr)
			_content_box.add_child(eq_hdr)
			var eq_panel := PanelContainer.new()
			eq_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			WindowSkinHelper.apply_window_style(eq_panel, 8.0, 8.0, 8.0, 8.0)
			_content_box.add_child(eq_panel)
			var eq_vb := VBoxContainer.new()
			eq_vb.add_theme_constant_override("separation", 4)
			eq_panel.add_child(eq_vb)
			for ue: Dictionary in usable_equips:
				var eq_ref: EquipmentData = ue["eq"]
				var item_ref: SkillData = ue["item"]
				var cnt_val: int = int(ue["count"])
				var can_map := _session.can_use_equipment_on_map(eq_ref)
				var eb := Button.new()
				eb.text = "[装] %s（所持:%d）%s" % [eq_ref.display_name, cnt_val, "" if can_map else " [戦闘中のみ]"]
				eb.alignment = HORIZONTAL_ALIGNMENT_LEFT
				eb.disabled = not can_map
				eb.pressed.connect(func() -> void:
					if item_ref == null:
						var res := _session.use_equipment_on_targets(eq_ref.equipment_id, _selected_member_idx, PackedInt32Array())
						_set_feedback(str(res.get("message", "")), not bool(res.get("ok", false)))
						var ce_ids: PackedStringArray = res.get("common_event_ids", PackedStringArray())
						if bool(res.get("ok", false)) and not ce_ids.is_empty():
							close_menu()
							common_event_requested.emit(ce_ids)
							return
						_refresh_all()
					else:
						_build_equipment_item_target_view(eq_ref, item_ref, cnt_val)
				)
				eq_vb.add_child(eb)


func _build_equipment_item_target_view(eq: EquipmentData, item: SkillData, owned: int) -> void:
	_clear_content()
	var detail_panel := PanelContainer.new()
	detail_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	WindowSkinHelper.apply_window_style(detail_panel, 8.0, 8.0, 8.0, 8.0)
	_content_box.add_child(detail_panel)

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

	_create_target_panel_header(
		dvb,
		item,
		"[装] %s（所持数: %d）" % [eq.display_name, owned],
		eq.description if not eq.description.is_empty() else item.description,
		func() -> void:
			_rebuild_section_content()
			call_deferred("_focus_active_list_slot")
	)

	var target_hdr := Label.new()
	target_hdr.text = "使用する対象を選択:"
	target_hdr.add_theme_color_override("font_color", Color(0.65, 0.88, 1.0))
	_apply_wrap_label(target_hdr)
	dvb.add_child(target_hdr)

	_build_ally_target_two_step_list(
		dvb,
		item.target_scope,
		true,
		"",
		func(targets: PackedInt32Array) -> void:
			var res := _session.use_equipment_on_targets(eq.equipment_id, _selected_member_idx, targets)
			_set_feedback(str(res.get("message", "")), not bool(res.get("ok", false)))
			var ce_ids: PackedStringArray = res.get("common_event_ids", PackedStringArray())
			if bool(res.get("ok", false)) and not ce_ids.is_empty():
				close_menu()
				common_event_requested.emit(ce_ids)
				return
			_refresh_all()
	)


func _build_item_target_view(selected_item: SkillData, owned: int) -> void:
	var detail_panel := PanelContainer.new()
	detail_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	WindowSkinHelper.apply_window_style(detail_panel, 8.0, 8.0, 8.0, 8.0)
	_content_box.add_child(detail_panel)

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

	_create_target_panel_header(
		dvb,
		selected_item,
		"%s（所持数: %d）" % [selected_item.display_name, owned],
		selected_item.description,
		func() -> void:
			_item_target_mode = false
			_target_cursor_index = -1
			_rebuild_section_content()
			call_deferred("_focus_active_list_slot")
	)

	var target_hdr := Label.new()
	target_hdr.text = "使用する対象を選択（1回目で選択 / 同じ項目を2回目で決定）:"
	target_hdr.add_theme_color_override("font_color", Color(0.65, 0.88, 1.0))
	_apply_wrap_label(target_hdr)
	dvb.add_child(target_hdr)

	_build_ally_target_two_step_list(
		dvb,
		selected_item.target_scope,
		true,
		"",
		func(targets: PackedInt32Array) -> void:
			var res := _session.use_item_on_targets(_selected_item_id, _selected_member_idx, targets)
			if bool(res.get("ok", false)):
				AudioManager.play_system_se_direct(&"map_item_use_se_id", _session.system_db, _session.se_db)
			_set_feedback(str(res.get("message", "")), not bool(res.get("ok", false)))
			var ce_ids: PackedStringArray = res.get("common_event_ids", PackedStringArray())
			var depleted := (_session.get_item_count(_selected_item_id) <= 0)
			if depleted:
				_item_target_mode = false
				_target_cursor_index = -1
				_selected_item_id = ""
			if bool(res.get("ok", false)) and not ce_ids.is_empty():
				close_menu()
				common_event_requested.emit(ce_ids)
				return
			_refresh_all()
			if depleted:
				call_deferred("_focus_active_list_slot")
	)


# ============================================================================
# 3. スキル
# ============================================================================

func _build_member_selector_bar() -> void:
	_member_selector_buttons.clear()
	var row := HFlowContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 6)
	_content_box.add_child(row)

	var lbl := Label.new()
	lbl.text = "キャラクター:"
	row.add_child(lbl)

	for i in range(_session.party.size()):
		var m := _session.party[i]
		var btn := Button.new()
		btn.name = "MemberSelectorButton_%d" % i
		btn.text = "%s (Lv.%d)" % [m.get_display_name(), m.get_level()]
		btn.set_meta(&"system_se_kind", "none")
		WindowSkinHelper.apply_runtime_button_style(btn, i == _selected_member_idx, false, 10.0, 4.0, 10.0, 4.0)
		var midx := i
		btn.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton:
				var mb := ev as InputEventMouseButton
				if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
					btn.set_meta(&"_last_press_pointer", true)
			elif ev is InputEventScreenTouch and (ev as InputEventScreenTouch).pressed:
				btn.set_meta(&"_last_press_pointer", true)
			elif ev is InputEventKey and (ev as InputEventKey).pressed:
				btn.set_meta(&"_last_press_pointer", false)
			elif ev is InputEventJoypadButton and (ev as InputEventJoypadButton).pressed:
				btn.set_meta(&"_last_press_pointer", false)
		)
		btn.pressed.connect(func() -> void:
			var was_pointer := bool(btn.get_meta(&"_last_press_pointer", false))
			btn.set_meta(&"_last_press_pointer", false)
			if was_pointer and midx != _selected_member_idx:
				AudioManager.play_system_cursor()
			else:
				AudioManager.play_system_ok()
			_selected_member_idx = midx
			_selected_skill_idx = -1
			_selected_skill_id = ""
			_skill_target_mode = false
			_target_cursor_index = -1
			_skill_list_model.reset_navigation()
			_equip_active_pane = "slot"
			_equip_slot_list_model.reset_navigation()
			_equip_bag_list_model.reset_navigation()
			_selected_item_slot_idx = 0
			_item_slot_active_pane = "slot"
			_item_slot_list_model.reset_navigation()
			_item_slot_bag_list_model.reset_navigation()
			_rebuild_section_content()
			_focus_after_member_selected()
		)
		row.add_child(btn)
		_member_selector_buttons.append(btn)

	var sidebar_btn: Button = _cmd_buttons.get(_current_section, null) as Button
	for i in range(_member_selector_buttons.size()):
		var b := _member_selector_buttons[i]
		b.focus_neighbor_top = b.get_path_to(b)
		if i > 0:
			b.focus_neighbor_left = b.get_path_to(_member_selector_buttons[i - 1])
		elif sidebar_btn != null and is_instance_valid(sidebar_btn) and sidebar_btn.is_inside_tree():
			b.focus_neighbor_left = b.get_path_to(sidebar_btn)
		else:
			b.focus_neighbor_left = b.get_path_to(b)
		if i + 1 < _member_selector_buttons.size():
			b.focus_neighbor_right = b.get_path_to(_member_selector_buttons[i + 1])
		else:
			b.focus_neighbor_right = b.get_path_to(b)


func _find_visible_skill_by_id(member: BattlerState, skill_id: String) -> SkillData:
	if member == null or skill_id.is_empty():
		return null
	for sk in member.get_skills():
		if sk != null and sk.skill_id == skill_id and sk.action_type != BattleAction.ACTION_TYPE_ITEM and _session.is_skill_visible_on_map(member, sk):
			return sk
	return null


func _build_tactic_section() -> void:
	if _session == null or _session.party.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "パーティメンバーがいません。"
		_content_box.add_child(empty_lbl)
		return
	var note := Label.new()
	note.text = "オートバトル時の作戦タイプをメンバーごとに設定します。"
	note.modulate = Color(0.78, 0.88, 0.98)
	_apply_wrap_label(note)
	_content_box.add_child(note)

	var tactic_defs: Array[Dictionary] = [
		{ "id": BattleManager.AUTO_TACTIC_BALANCED, "label": "バランス型（回復50%）" },
		{ "id": BattleManager.AUTO_TACTIC_ATTACK, "label": "攻撃型（回復10%）" },
		{ "id": BattleManager.AUTO_TACTIC_HEAL, "label": "回復型（回復80%）" },
		{ "id": BattleManager.AUTO_TACTIC_SUPPORT, "label": "補助型（回復40%・攻撃不使用）" },
		{ "id": BattleManager.AUTO_TACTIC_SAVE, "label": "節約型（回復50%・コスト/CT不使用）" },
	]
	for mi in range(_session.party.size()):
		var m := _session.party[mi]
		if m == null:
			continue
		var src := m.get_source_data()
		var locked := (src != null and bool(src.lock_auto_tactic))
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		WindowSkinHelper.apply_window_style(card, 10.0, 8.0, 10.0, 8.0)
		_content_box.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)

		var name_vb := VBoxContainer.new()
		name_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_vb)

		var name_lbl := Label.new()
		name_lbl.text = "%s (Lv.%d)" % [m.get_display_name(), m.get_level()]
		name_lbl.add_theme_font_size_override("font_size", 16)
		name_lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.72))
		name_vb.add_child(name_lbl)

		if locked:
			var lock_lbl := Label.new()
			lock_lbl.text = "※ このキャラクターは作戦変更禁止です。"
			lock_lbl.add_theme_font_size_override("font_size", 12)
			lock_lbl.add_theme_color_override("font_color", Color(1.0, 0.62, 0.58))
			name_vb.add_child(lock_lbl)

		var opt := OptionButton.new()
		opt.name = "TacticOption_%d" % mi
		opt.custom_minimum_size = Vector2(280, 36)
		opt.disabled = locked
		var cur_tactic := int(m.get_auto_battle_tactic())
		var sel_idx := 0
		for ti in range(tactic_defs.size()):
			opt.add_item(str(tactic_defs[ti]["label"]), int(tactic_defs[ti]["id"]))
			if int(tactic_defs[ti]["id"]) == cur_tactic:
				sel_idx = ti
		opt.selected = sel_idx
		var member_ref := m
		opt.item_selected.connect(func(sel: int) -> void:
			var next_tactic := int(tactic_defs[sel]["id"])
			member_ref.set_auto_battle_tactic(next_tactic)
			_set_feedback("%s の作戦を「%s」に変更しました。" % [member_ref.get_display_name(), str(tactic_defs[sel]["label"])], false)
		)
		row.add_child(opt)


# ============================================================================
# 並び替え（キーボード・ゲームパッド・マウス・タッチ対応）
# ============================================================================

func _is_right_click_pressed_event(event: InputEvent) -> bool:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		return mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT
	return false


func _handle_formation_cancel_action() -> void:
	if _formation_first_idx >= 0:
		_cancel_formation_selection()
		return
	var focus_owner := get_viewport().gui_get_focus_owner()
	AudioManager.play_system_cancel()
	if not _is_in_left_sidebar(focus_owner):
		_focus_sidebar_section_button(Section.FORMATION)
	else:
		close_menu()


func _cancel_formation_selection() -> void:
	if _formation_first_idx < 0:
		return
	var keep_idx := _formation_first_idx
	_formation_first_idx = -1
	_formation_focus_idx = keep_idx
	AudioManager.play_system_cancel()
	_set_feedback("選択を解除しました。入れ替える1人目のメンバーを選択してください。", false)
	_rebuild_section_content()
	_focus_formation_member(keep_idx)


func _focus_formation_member(preferred_idx: int = 0) -> bool:
	if _formation_member_buttons.is_empty():
		return false
	var target_idx := clampi(preferred_idx, 0, _formation_member_buttons.size() - 1)
	var btn := _formation_member_buttons[target_idx]
	if btn != null and is_instance_valid(btn) and btn.is_visible_in_tree() and not btn.disabled:
		btn.grab_focus()
		return true
	for i in range(_formation_member_buttons.size()):
		var b := _formation_member_buttons[i]
		if b != null and is_instance_valid(b) and b.is_visible_in_tree() and not b.disabled:
			b.grab_focus()
			return true
	if _formation_back_btn != null and is_instance_valid(_formation_back_btn) and _formation_back_btn.is_visible_in_tree() and not _formation_back_btn.disabled:
		_formation_back_btn.grab_focus()
		return true
	return false


func _on_formation_member_pressed(idx: int) -> void:
	if _session == null or not _session.can_execute_formation():
		AudioManager.play_system_buzzer()
		if _session != null:
			_set_feedback(_session.get_formation_disabled_reason(), true)
		return
	if idx < 0 or idx >= _session.party.size():
		return
	if _session.is_party_member_formation_locked(idx):
		var locked_member := _session.party[idx]
		var locked_name := locked_member.get_display_name() if locked_member != null else ""
		AudioManager.play_system_buzzer()
		_set_feedback("%s は並び替えが禁止されています。" % locked_name, true)
		return

	if _formation_first_idx < 0:
		_formation_first_idx = idx
		_formation_focus_idx = idx
		var m := _session.party[idx]
		AudioManager.play_system_ok()
		_set_feedback("「%s」を選択しました。入れ替える2人目のメンバーを選択してください（キャンセル / 右クリックで選択解除）。" % (m.get_display_name() if m != null else ""), false)
		_rebuild_section_content()
		_focus_formation_member(idx)
		return

	if _formation_first_idx == idx:
		_cancel_formation_selection()
		return

	var res := _session.swap_party_members(_formation_first_idx, idx)
	if not bool(res.get("ok", false)):
		AudioManager.play_system_buzzer()
		_set_feedback(str(res.get("message", "並び替えできませんでした。")), true)
		return

	AudioManager.play_system_ok()
	_formation_first_idx = -1
	_formation_focus_idx = idx
	_selected_member_idx = clampi(_selected_member_idx, 0, maxi(0, _session.party.size() - 1))
	_set_feedback(str(res.get("message", "順番を入れ替えました。")), false)
	_rebuild_section_content()
	_focus_formation_member(idx)


func _build_formation_section() -> void:
	if _session == null or not _session.can_execute_formation():
		var reason_lbl := Label.new()
		reason_lbl.text = _session.get_formation_disabled_reason() if _session != null else "パーティデータが初期化されていません。"
		reason_lbl.add_theme_color_override("font_color", Color(1.0, 0.72, 0.65))
		_apply_wrap_label(reason_lbl)
		_content_box.add_child(reason_lbl)
		return

	if _formation_first_idx >= _session.party.size() or (_formation_first_idx >= 0 and _session.is_party_member_formation_locked(_formation_first_idx)):
		_formation_first_idx = -1

	var guide_lbl := Label.new()
	if _formation_first_idx >= 0:
		var sel_m := _session.party[_formation_first_idx]
		guide_lbl.text = "選択中: [%d] %s — 入れ替える2人目のメンバーを選択してください（キャンセル / 右クリック / 選択解除で解除）。" % [
			_formation_first_idx + 1,
			sel_m.get_display_name() if sel_m != null else "",
		]
		guide_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.56))
	else:
		guide_lbl.text = "入れ替える1人目のメンバーを選択してください（決定 / クリック / タップで選択、キャンセル / 右クリックで戻る）。"
		guide_lbl.add_theme_color_override("font_color", Color(0.78, 0.88, 0.98))
	_apply_wrap_label(guide_lbl)
	_content_box.add_child(guide_lbl)

	var enabled_buttons: Array[Button] = []
	for i in range(_session.party.size()):
		var m := _session.party[i]
		if m == null:
			continue
		var is_locked := _session.is_party_member_formation_locked(i)
		var is_selected_first := (i == _formation_first_idx)

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		WindowSkinHelper.apply_window_style(card, 8.0, 6.0, 8.0, 6.0)
		_content_box.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var face_tex: Texture2D = FaceGraphicHelper.resolve_ally_face_texture(m.get_source_data(), false, _session.face_graphic_db)
		if face_tex != null:
			var face_frame := PanelContainer.new()
			face_frame.custom_minimum_size = Vector2(56, 56)
			face_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			face_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var fst := StyleBoxFlat.new()
			fst.bg_color = Color(0.06, 0.08, 0.14, 0.85)
			fst.border_color = Color(1.0, 0.86, 0.38, 0.95) if is_selected_first else Color(0.32, 0.48, 0.78, 0.75)
			fst.set_border_width_all(2 if is_selected_first else 1)
			fst.set_corner_radius_all(4)
			face_frame.add_theme_stylebox_override("panel", fst)
			row.add_child(face_frame)
			var frect := FaceGraphicHelper.create_fitted_face_rect(face_tex, Vector2(52, 52))
			frect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			frect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			frect.size_flags_vertical = Control.SIZE_EXPAND_FILL
			face_frame.add_child(frect)

		var order_tag := "%d番目（先頭）" % (i + 1) if i == 0 else "%d番目" % (i + 1)
		var row_lbl_str := "後列" if m.is_back_row() else "前列"
		var status_suffix := ""
		if is_locked:
			status_suffix = "  【固定・並び替え不可】"
		elif is_selected_first:
			status_suffix = "  【移動元・選択中】"

		var btn := Button.new()
		btn.name = "FormationMemberButton_%d" % i
		btn.text = "[%s / %s] %s   Lv.%d   HP %d/%d   MP %d/%d%s" % [
			order_tag,
			row_lbl_str,
			m.get_display_name(),
			m.get_level(),
			m.get_current_hp(),
			m.get_max_hp(),
			m.get_current_mp(),
			m.get_max_mp(),
			status_suffix,
		]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 56)
		btn.disabled = is_locked
		btn.focus_mode = Control.FOCUS_NONE if is_locked else Control.FOCUS_ALL
		btn.set_meta(&"system_se_kind", "none")
		_apply_wrap_button(btn)
		WindowSkinHelper.apply_runtime_button_style(btn, is_selected_first, is_locked, 12.0, 8.0, 12.0, 8.0)

		var idx_copy := i
		var card_ref := card
		var is_first_row := (i == 0)
		btn.focus_entered.connect(func() -> void:
			_formation_focus_idx = idx_copy
			WindowSkinHelper.ensure_control_visible_in_scroll_safe(_content_scroll, card_ref, card_ref, 4, 4, is_first_row)
		)
		btn.pressed.connect(func() -> void:
			_on_formation_member_pressed(idx_copy)
		)
		btn.gui_input.connect(func(ev: InputEvent) -> void:
			if not btn.disabled:
				return
			var is_primary_press := false
			if ev is InputEventMouseButton:
				var mb := ev as InputEventMouseButton
				is_primary_press = mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT
			elif ev is InputEventScreenTouch:
				is_primary_press = (ev as InputEventScreenTouch).pressed
			if is_primary_press:
				_on_formation_member_pressed(idx_copy)
		)
		row.add_child(btn)
		_formation_member_buttons.append(btn)
		if not is_locked:
			enabled_buttons.append(btn)

	# 下部操作ボタン行（タッチ・マウスでも確実に選択解除・戻るが可能）
	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 10)
	_content_box.add_child(action_row)

	_formation_cancel_btn = Button.new()
	_formation_cancel_btn.name = "FormationCancelSelectButton"
	_formation_cancel_btn.text = "選択解除"
	_formation_cancel_btn.custom_minimum_size = Vector2(140, 40)
	_formation_cancel_btn.disabled = (_formation_first_idx < 0)
	_formation_cancel_btn.focus_mode = Control.FOCUS_NONE if _formation_cancel_btn.disabled else Control.FOCUS_ALL
	_formation_cancel_btn.set_meta(&"system_se_kind", "none")
	WindowSkinHelper.apply_runtime_button_style(_formation_cancel_btn, false, _formation_cancel_btn.disabled, 10.0, 6.0, 10.0, 6.0)
	_formation_cancel_btn.pressed.connect(_cancel_formation_selection)
	action_row.add_child(_formation_cancel_btn)

	_formation_back_btn = Button.new()
	_formation_back_btn.name = "FormationBackButton"
	_formation_back_btn.text = "コマンドへ戻る"
	_formation_back_btn.custom_minimum_size = Vector2(160, 40)
	_formation_back_btn.set_meta(&"system_se_kind", "none")
	WindowSkinHelper.apply_runtime_button_style(_formation_back_btn, false, false, 10.0, 6.0, 10.0, 6.0)
	_formation_back_btn.pressed.connect(func() -> void:
		_formation_first_idx = -1
		AudioManager.play_system_cancel()
		_focus_sidebar_section_button(Section.FORMATION)
	)
	action_row.add_child(_formation_back_btn)

	# フォーカス遷移設定（上下ループせず安全移動、未選択時のみ左キーでサイドバーへ戻る）
	var sidebar_form_btn: Button = _cmd_buttons.get(Section.FORMATION, null) as Button
	if sidebar_form_btn != null:
		var right_target: Button = enabled_buttons[0] if not enabled_buttons.is_empty() else _formation_back_btn
		if right_target != null:
			sidebar_form_btn.focus_neighbor_right = sidebar_form_btn.get_path_to(right_target)
	var bottom_focus_btn: Button = _formation_cancel_btn if not _formation_cancel_btn.disabled else _formation_back_btn
	for k in range(enabled_buttons.size()):
		var b := enabled_buttons[k]
		b.focus_neighbor_top = b.get_path_to(enabled_buttons[k - 1]) if k > 0 else b.get_path_to(b)
		b.focus_neighbor_bottom = b.get_path_to(enabled_buttons[k + 1]) if k + 1 < enabled_buttons.size() else b.get_path_to(bottom_focus_btn)
		if _formation_first_idx < 0 and sidebar_form_btn != null and not sidebar_form_btn.disabled:
			b.focus_neighbor_left = b.get_path_to(sidebar_form_btn)
		else:
			b.focus_neighbor_left = b.get_path_to(b)
		b.focus_neighbor_right = b.get_path_to(b)

	var last_member_btn: Button = enabled_buttons[enabled_buttons.size() - 1] if not enabled_buttons.is_empty() else null
	if not _formation_cancel_btn.disabled:
		_formation_cancel_btn.focus_neighbor_top = _formation_cancel_btn.get_path_to(last_member_btn) if last_member_btn != null else _formation_cancel_btn.get_path_to(_formation_cancel_btn)
		_formation_cancel_btn.focus_neighbor_bottom = _formation_cancel_btn.get_path_to(_formation_cancel_btn)
		_formation_cancel_btn.focus_neighbor_right = _formation_cancel_btn.get_path_to(_formation_back_btn)
		_formation_cancel_btn.focus_neighbor_left = _formation_cancel_btn.get_path_to(_formation_cancel_btn)
	_formation_back_btn.focus_neighbor_top = _formation_back_btn.get_path_to(last_member_btn) if last_member_btn != null else _formation_back_btn.get_path_to(_formation_back_btn)
	_formation_back_btn.focus_neighbor_bottom = _formation_back_btn.get_path_to(_formation_back_btn)
	if not _formation_cancel_btn.disabled:
		_formation_back_btn.focus_neighbor_left = _formation_back_btn.get_path_to(_formation_cancel_btn)
	elif sidebar_form_btn != null and not sidebar_form_btn.disabled:
		_formation_back_btn.focus_neighbor_left = _formation_back_btn.get_path_to(sidebar_form_btn)
	else:
		_formation_back_btn.focus_neighbor_left = _formation_back_btn.get_path_to(_formation_back_btn)
	_formation_back_btn.focus_neighbor_right = _formation_back_btn.get_path_to(_formation_back_btn)


func _build_skill_section() -> void:
	if _session.party.is_empty():
		return
	_build_member_selector_bar()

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

	if _skill_target_mode:
		var sel_skill := _find_visible_skill_by_id(member, _selected_skill_id)
		if sel_skill == null or not _session.can_use_skill_on_map(sel_skill):
			_skill_target_mode = false
			_target_cursor_index = -1
		else:
			_build_skill_target_view(member, sel_skill)
			return

	_skill_list_model.build_map_skill_entries(
		member,
		_session.skill_db,
		_session.gold,
		_session.flags,
		_session.int_vars,
		_session.inventory_items,
		_session.condition_db,
		_session.tag_condition_db,
		_session.int_var_name_db
	)
	var skill_entries: Array = _skill_list_model.get_entries()
	var skill_entries_changed := false
	var can_tp := _session.can_use_teleport()
	var has_tp_dest := not _session.get_available_teleport_locations().is_empty()
	var can_esc := _session.can_use_escape()
	for ei in range(skill_entries.size()):
		if typeof(skill_entries[ei]) != TYPE_DICTIONARY:
			continue
		var se: Dictionary = (skill_entries[ei] as Dictionary).duplicate()
		var sdata: SkillData = _session.get_item_data(str(se.get("id", "")))
		if sdata != null and sdata.is_map_teleport_skill:
			if not can_tp:
				se["usable"] = false
				se["disabled_reason"] = "現在テレポートは禁止されています。"
				skill_entries[ei] = se
				skill_entries_changed = true
			elif not has_tp_dest:
				se["usable"] = false
				se["disabled_reason"] = "移動可能なテレポート先がありません。"
				skill_entries[ei] = se
				skill_entries_changed = true
		elif sdata != null and sdata.is_map_escape_skill:
			if not can_esc:
				se["usable"] = false
				se["disabled_reason"] = "現在エスケープは使用できません。"
				skill_entries[ei] = se
				skill_entries_changed = true
	if skill_entries_changed:
		_skill_list_model.set_entries(skill_entries)
	if not _selected_skill_id.is_empty():
		if not _skill_list_model.select_entry_by_id(_selected_skill_id):
			_selected_skill_id = ""
			_selected_skill_idx = -1
			_skill_list_model.reset_navigation()
		else:
			_selected_skill_idx = _skill_list_model.get_selected_global_index()
	else:
		_skill_list_model.reset_navigation()

	var list_view := _create_paged_list_panel(
		"習得スキル一覧（1回目で選択・説明表示 / 同じ項目を2回目または決定で対象選択）",
		"（習得しているスキルがありません）",
		_skill_list_model
	)
	if not _member_selector_buttons.is_empty():
		var cur_m_idx := clampi(_selected_member_idx, 0, _member_selector_buttons.size() - 1)
		list_view.set_top_focus_neighbor(_member_selector_buttons[cur_m_idx])
		if not list_view.slot_buttons.is_empty() and list_view.model.get_current_page_entry_count() > 0:
			_bind_member_selector_bottom_neighbor(list_view.slot_buttons[0])
	list_view.cursor_changed.connect(func(_slot_idx: int, global_idx: int, entry: Dictionary) -> void:
		_selected_skill_id = str(entry.get("id", ""))
		_selected_skill_idx = global_idx
	)
	list_view.entry_activated.connect(func(global_idx: int, entry: Dictionary) -> void:
		_selected_skill_id = str(entry.get("id", ""))
		_selected_skill_idx = global_idx
		var act_sk: SkillData = _session.get_item_data(_selected_skill_id) if _session != null else null
		if act_sk != null and act_sk.is_map_teleport_skill:
			_try_open_teleport_for_skill(_selected_member_idx, act_sk)
			return
		if act_sk != null and act_sk.is_map_escape_skill:
			_try_execute_escape_for_skill(_selected_member_idx, act_sk)
			return
		_skill_target_mode = true
		_target_cursor_index = -1
		_rebuild_section_content()
	)
	list_view.entry_rejected.connect(func(global_idx: int, entry: Dictionary) -> void:
		_selected_skill_id = str(entry.get("id", ""))
		_selected_skill_idx = global_idx
		_set_feedback(str(entry.get("disabled_reason", "このスキルは現在使用できません。")), true)
	)


func _ensure_encyclopedia_overlay() -> EncyclopediaOverlay:
	if _encyclopedia_overlay == null:
		_encyclopedia_overlay = EncyclopediaOverlay.new()
		_encyclopedia_overlay.name = "MenuEncyclopediaOverlay"
		add_child(_encyclopedia_overlay)
	return _encyclopedia_overlay


func _ensure_teleport_overlay() -> TeleportSelectOverlay:
	if _teleport_overlay == null:
		_teleport_overlay = TeleportSelectOverlay.new()
		_teleport_overlay.name = "MenuTeleportSelectOverlay"
		add_child(_teleport_overlay)
		_teleport_overlay.location_confirmed.connect(_on_teleport_location_confirmed)
		_teleport_overlay.cancelled.connect(_on_teleport_cancelled)
	return _teleport_overlay


func _on_teleport_menu_pressed() -> void:
	if _session == null:
		return
	if not _session.can_use_teleport():
		AudioManager.play_system_buzzer()
		_set_feedback("現在テレポートは禁止されています。", true)
		return
	_pending_teleport_skill.clear()
	var locs := _session.get_available_teleport_locations()
	if locs.is_empty():
		AudioManager.play_system_buzzer()
		_set_feedback("移動可能なテレポート先がありません。", true)
		return
	_ensure_teleport_overlay().open_with_locations(locs)


func _try_open_teleport_for_skill(user_idx: int, skill: SkillData) -> void:
	if _session == null or skill == null:
		return
	if not _session.can_use_teleport():
		AudioManager.play_system_buzzer()
		_set_feedback("現在テレポートは禁止されています。", true)
		return
	var user := _session.party[user_idx]
	var cost_check := _session.can_pay_skill_costs_on_map(user, skill)
	if not bool(cost_check.get("ok", false)):
		AudioManager.play_system_buzzer()
		_set_feedback(str(cost_check.get("reason", "コストが不足しています。")), true)
		return
	var locs := _session.get_available_teleport_locations()
	if locs.is_empty():
		AudioManager.play_system_buzzer()
		_set_feedback("移動可能なテレポート先がありません。", true)
		return
	# キャンセル時はコストを支払わないため、確定時のみ支払いを行う
	_pending_teleport_skill = { "user_idx": user_idx, "skill_id": skill.skill_id }
	_ensure_teleport_overlay().open_with_locations(locs)


func _on_teleport_location_confirmed(loc: LocationData) -> void:
	if _session == null or loc == null:
		_pending_teleport_skill.clear()
		return
	if not _pending_teleport_skill.is_empty():
		var uidx := int(_pending_teleport_skill.get("user_idx", 0))
		var sid := str(_pending_teleport_skill.get("skill_id", ""))
		_pending_teleport_skill.clear()
		var sk: SkillData = _session.get_item_data(sid)
		var pay_res := _session.consume_map_skill_cost(uidx, sk)
		if not bool(pay_res.get("ok", false)):
			AudioManager.play_system_buzzer()
			_set_feedback(str(pay_res.get("message", "コストが不足しています。")), true)
			return
	_session.reset_escape_state_after_travel()
	var cfg := _session.build_transfer_config_from_location(loc)
	close_menu()
	teleport_transfer_requested.emit(cfg)


func _on_teleport_cancelled() -> void:
	# キャンセルした場合はテレポートを実行せず、スキルコストも支払わない
	_pending_teleport_skill.clear()
	_set_feedback("テレポートをキャンセルしました。", false)


func _try_execute_escape_for_skill(user_idx: int, skill: SkillData) -> void:
	if _session == null or skill == null:
		return
	if not _session.can_use_escape():
		AudioManager.play_system_buzzer()
		_set_feedback("現在エスケープは使用できません。", true)
		return
	var loc := _session.get_escape_location_data()
	if loc == null:
		AudioManager.play_system_buzzer()
		_set_feedback("エスケープ位置が設定されていません。", true)
		return
	var pay_res := _session.consume_map_skill_cost(user_idx, skill)
	if not bool(pay_res.get("ok", false)):
		AudioManager.play_system_buzzer()
		_set_feedback(str(pay_res.get("message", "コストが不足しています。")), true)
		return
	_session.reset_escape_state_after_travel()
	var cfg := _session.build_transfer_config_from_location(loc)
	close_menu()
	teleport_transfer_requested.emit(cfg)


func _build_skill_target_view(member: BattlerState, sel_skill: SkillData) -> void:
	var detail_panel := PanelContainer.new()
	detail_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	WindowSkinHelper.apply_window_style(detail_panel, 8.0, 8.0, 8.0, 8.0)
	_content_box.add_child(detail_panel)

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

	_create_target_panel_header(
		dvb,
		sel_skill,
		"%s   (%s)" % [sel_skill.display_name, " / ".join(detail_costs)],
		sel_skill.description,
		func() -> void:
			_skill_target_mode = false
			_target_cursor_index = -1
			_rebuild_section_content()
			call_deferred("_focus_active_list_slot")
	)

	var can_pay := bool(cost_info.get("ok", false)) and member.is_alive()
	if not can_pay:
		var lack := Label.new()
		lack.text = "※ %s" % str(cost_info.get("reason", "コストが不足しているため使用できません。"))
		lack.modulate = Color(1.0, 0.55, 0.55)
		_apply_wrap_label(lack)
		dvb.add_child(lack)

	var tgt_hdr := Label.new()
	tgt_hdr.text = "スキルを使用する対象を選択（1回目で選択 / 同じ項目を2回目で決定）:"
	tgt_hdr.add_theme_color_override("font_color", Color(0.65, 0.88, 1.0))
	_apply_wrap_label(tgt_hdr)
	dvb.add_child(tgt_hdr)

	_build_ally_target_two_step_list(
		dvb,
		sel_skill.target_scope,
		can_pay,
		member.get_display_name(),
		func(targets: PackedInt32Array) -> void:
			var res := _session.use_skill_on_targets(_selected_member_idx, sel_skill, targets)
			if bool(res.get("ok", false)):
				AudioManager.play_system_se_direct(&"map_skill_use_se_id", _session.system_db, _session.se_db)
			_set_feedback(str(res.get("message", "")), not bool(res.get("ok", false)))
			var ce_ids: PackedStringArray = res.get("common_event_ids", PackedStringArray())
			if bool(res.get("ok", false)) and not ce_ids.is_empty():
				close_menu()
				common_event_requested.emit(ce_ids)
				return
			_refresh_all()
	)


# ============================================================================
# 4. 装備
# ============================================================================

func _build_equip_section() -> void:
	if _session.party.is_empty():
		return
	_build_member_selector_bar()

	var member := _session.party[_selected_member_idx]
	if _session.is_party_member_equip_locked(_selected_member_idx):
		var lock_lbl := Label.new()
		lock_lbl.text = "※ %s は現在、装備変更が禁止されています。" % member.get_display_name()
		lock_lbl.add_theme_color_override("font_color", Color(1.0, 0.58, 0.52))
		_content_box.add_child(lock_lbl)
	_equip_ep_info_label = Label.new()
	_apply_wrap_label(_equip_ep_info_label)
	_equip_ep_info_label.add_theme_color_override("font_color", Color(0.84, 0.94, 1.0))
	_content_box.add_child(_equip_ep_info_label)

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

	# 左: 装備スロット一覧（アイコン＋X軸縮小1行＋ページ送り）
	var slot_panel := PanelContainer.new()
	slot_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slot_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	slot_panel.size_flags_stretch_ratio = 0.85
	WindowSkinHelper.apply_window_style(slot_panel, 8.0, 6.0, 8.0, 6.0)
	split.add_child(slot_panel)

	var spad := MarginContainer.new()
	spad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spad.add_theme_constant_override("margin_left", 12)
	spad.add_theme_constant_override("margin_top", 8)
	spad.add_theme_constant_override("margin_right", 12)
	spad.add_theme_constant_override("margin_bottom", 8)
	slot_panel.add_child(spad)

	var svb := VBoxContainer.new()
	svb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	svb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	svb.add_theme_constant_override("separation", 6)
	spad.add_child(svb)

	var shdr := Label.new()
	shdr.text = "装備スロット"
	shdr.add_theme_color_override("font_color", Color(0.65, 0.88, 1.0))
	_apply_wrap_label(shdr)
	svb.add_child(shdr)

	_equip_slot_view = _PagedSkillItemListView.new()
	_equip_slot_view.name = "EquipSlotListView"
	_equip_slot_view.show_desc_panel = false
	_equip_slot_view.configure_layout(1, LIST_GRID_ROWS, false)
	_equip_slot_view.set_icon_set_database(_session.icon_set_db)
	_equip_slot_view.set_model(_equip_slot_list_model)
	svb.add_child(_equip_slot_view)
	_active_list_view = _equip_slot_view
	if not _member_selector_buttons.is_empty():
		var cur_m_idx := clampi(_selected_member_idx, 0, _member_selector_buttons.size() - 1)
		_equip_slot_view.set_top_focus_neighbor(_member_selector_buttons[cur_m_idx])
		if not _equip_slot_view.slot_buttons.is_empty():
			_bind_member_selector_bottom_neighbor(_equip_slot_view.slot_buttons[0])

	# 右: 選択スロットの所持装備一覧（先頭に「装備を外す」＋アイコン＋X軸縮小1行＋ページ送り）
	var bag_panel := PanelContainer.new()
	bag_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bag_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bag_panel.size_flags_stretch_ratio = 1.0
	WindowSkinHelper.apply_window_style(bag_panel, 8.0, 6.0, 8.0, 6.0)
	split.add_child(bag_panel)

	var bpad := MarginContainer.new()
	bpad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bpad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bpad.add_theme_constant_override("margin_left", 12)
	bpad.add_theme_constant_override("margin_top", 8)
	bpad.add_theme_constant_override("margin_right", 12)
	bpad.add_theme_constant_override("margin_bottom", 8)
	bag_panel.add_child(bpad)

	var bvb := VBoxContainer.new()
	bvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bvb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bvb.add_theme_constant_override("separation", 6)
	bpad.add_child(bvb)

	_equip_bag_header_label = Label.new()
	_equip_bag_header_label.add_theme_color_override("font_color", Color(0.65, 0.88, 1.0))
	_apply_wrap_label(_equip_bag_header_label)
	bvb.add_child(_equip_bag_header_label)

	_equip_bag_view = _PagedSkillItemListView.new()
	_equip_bag_view.name = "EquipBagListView"
	_equip_bag_view.show_desc_panel = false
	_equip_bag_view.activate_se_kind = "equip"
	_equip_bag_view.configure_layout(1, LIST_GRID_ROWS, false)
	_equip_bag_view.set_icon_set_database(_session.icon_set_db)
	_equip_bag_view.set_model(_equip_bag_list_model)
	bvb.add_child(_equip_bag_view)

	# 下部: 共通説明欄
	var desc_panel := PanelContainer.new()
	desc_panel.name = "EquipDescPanel"
	desc_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	desc_panel.custom_minimum_size = Vector2(0, 56)
	WindowSkinHelper.apply_window_style(desc_panel, 10.0, 8.0, 10.0, 8.0)
	_content_box.add_child(desc_panel)

	_equip_desc_label = Label.new()
	_equip_desc_label.name = "EquipDescLabel"
	_equip_desc_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_equip_desc_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_equip_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_equip_desc_label.add_theme_font_size_override("font_size", 13)
	_equip_desc_label.add_theme_color_override("font_color", Color(0.88, 0.93, 1.0))
	_equip_desc_label.text = ""
	desc_panel.add_child(_equip_desc_label)

	# シグナル接続
	_equip_slot_view.cursor_changed.connect(func(_slot_idx: int, _global_idx: int, entry: Dictionary) -> void:
		if _equip_updating_views:
			return
		_equip_active_pane = "slot"
		var sid := str(entry.get("id", ""))
		if not sid.is_empty() and sid != _selected_slot_id:
			_selected_slot_id = sid
			_refresh_equip_bag_only(true)
		_update_equip_description_label()
	)
	_equip_slot_view.page_changed.connect(func(_page: int, _total_pages: int) -> void:
		if _equip_updating_views:
			return
		_equip_active_pane = "slot"
		var entry := _equip_slot_list_model.get_selected_entry()
		var sid := str(entry.get("id", ""))
		if not sid.is_empty() and sid != _selected_slot_id:
			_selected_slot_id = sid
			_refresh_equip_bag_only(true)
		_update_equip_description_label()
	)
	_equip_slot_view.entry_activated.connect(func(_global_idx: int, entry: Dictionary) -> void:
		if _equip_updating_views:
			return
		var sid := str(entry.get("id", ""))
		if not sid.is_empty() and sid != _selected_slot_id:
			_selected_slot_id = sid
			_refresh_equip_bag_only(true)
		if _equip_active_pane != "slot":
			_equip_active_pane = "slot"
			_update_equip_description_label()
			return
		if bool(entry.get("is_locked", false)):
			_set_feedback("このスロットは装備固定のため変更できません。", true)
			_update_equip_description_label()
			return
		if _equip_bag_view != null:
			_equip_bag_view.focus_first_or_current_slot()
	)

	_equip_bag_view.cursor_changed.connect(func(_slot_idx: int, _global_idx: int, _entry: Dictionary) -> void:
		if _equip_updating_views:
			return
		_equip_active_pane = "bag"
		_update_equip_description_label()
	)
	_equip_bag_view.page_changed.connect(func(_page: int, _total_pages: int) -> void:
		if _equip_updating_views:
			return
		_equip_active_pane = "bag"
		_update_equip_description_label()
	)
	_equip_bag_view.entry_activated.connect(func(_global_idx: int, entry: Dictionary) -> void:
		if _equip_updating_views:
			return
		_equip_active_pane = "bag"
		var eid := str(entry.get("id", ""))
		var res: Dictionary
		if bool(entry.get("is_unequip", false)) or eid == "__unequip__":
			res = _session.unequip_to_inventory(_selected_member_idx, _selected_slot_id)
		elif bool(entry.get("is_forged", false)):
			res = _session.equip_forged_instance(_selected_member_idx, _selected_slot_id, str(entry.get("forged_instance_id", "")))
		else:
			res = _session.equip_from_inventory(_selected_member_idx, _selected_slot_id, eid)
		_set_feedback(str(res.get("message", "")), not bool(res.get("ok", false)))
		if bool(res.get("ok", false)):
			_equip_active_pane = "slot"
			_refresh_equip_views(false)
			if _equip_slot_view != null:
				_equip_slot_view.focus_first_or_current_slot()
			_update_equip_description_label()
		else:
			if _session.is_party_member_equip_locked(_selected_member_idx):
				AudioManager.play_system_buzzer()
			_refresh_equip_views(false)
	)
	_equip_bag_view.entry_rejected.connect(func(_global_idx: int, entry: Dictionary) -> void:
		if _equip_updating_views:
			return
		_equip_active_pane = "bag"
		_update_equip_description_label()
		_set_feedback(str(entry.get("disabled_reason", "この装備は現在選択中のスロットに装備できません。")), true)
	)

	_refresh_equip_views(true)


func _get_equip_slot_display_name(slot_id: String) -> String:
	if _session == null:
		return slot_id
	for sl in _session.get_slot_list():
		if sl != null and sl.slot_id == slot_id and not sl.display_name.is_empty():
			return sl.display_name
	return slot_id


func _build_equip_slot_entries(member: BattlerState, slots: Array[EquipmentSlotData]) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	var equipped_map: Dictionary = member.get_equipped_items()
	for sl in slots:
		if sl == null:
			continue
		var cur_eq: EquipmentData = equipped_map.get(sl.slot_id, null)
		var locked := member.is_slot_locked(sl.slot_id)
		var use_ep := _session == null or _session.is_equipment_ep_enabled()
		var eq_label := "（なし）"
		if cur_eq != null:
			eq_label = ("%s (EP:%d)" % [cur_eq.display_name, cur_eq.required_ep]) if use_ep else cur_eq.display_name
		var lock_tag := " [固定]" if locked else ""
		entries.append({
			"id": sl.slot_id,
			"slot_id": sl.slot_id,
			"label_text": "%s%s: %s" % [sl.display_name, lock_tag, eq_label],
			"description": ("【装備固定】このスロットの装備は変更・解除できません。\n" if locked else "") + (cur_eq.description if cur_eq != null else ""),
			"icon_set_id": cur_eq.icon_set_id if cur_eq != null else -1,
			"icon_pattern_index": cur_eq.icon_pattern_index if cur_eq != null else 0,
			"can_use": true,
			"is_equipped": cur_eq != null,
			"is_locked": locked,
		})
	return entries


func _build_equip_bag_entries(member: BattlerState, slot_id: String) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	var equipped_map: Dictionary = member.get_equipped_items()
	var cur_eq: EquipmentData = equipped_map.get(slot_id, null)
	var slot_locked := member.is_slot_locked(slot_id)

	# 先頭項目: 現在選択中スロットの装備を外す
	entries.append({
		"id": "__unequip__",
		"label_text": "装備を外す" + (" (固定)" if slot_locked else ""),
		"description": "",
		"icon_set_id": -1,
		"icon_pattern_index": 0,
		"can_use": (cur_eq != null) and (not slot_locked),
		"is_unequip": true,
		"disabled_reason": "このスロットは装備固定のため外せません。" if slot_locked else "現在選択中のスロットには何も装備されていません。",
	})

	var eq_ids: Array = _session.inventory_equipments.keys()
	eq_ids.sort()
	member.set_condition_context(_session.condition_db, _session.tag_condition_db, 1)
	for raw_id in eq_ids:
		var eid := str(raw_id)
		var cnt := int(_session.inventory_equipments.get(eid, 0))
		if cnt <= 0:
			continue
		var eq := _session.get_equipment_data(eid)
		if eq == null:
			continue
		var cond_ok := member.is_equip_condition_met(eq)
		var can_eq := member.can_equip(slot_id, eq)
		var slot_match := eq.equipable_slot_ids.is_empty() or eq.equipable_slot_ids.has(slot_id)
		# 他スロット専用の装備は非表示にし、該当スロット用（装備条件未達・EP不足含む）を一覧表示
		if not slot_match and not can_eq:
			continue

		var use_ep := _session == null or _session.is_equipment_ep_enabled()
		var fail_tag := ""
		var fail_reason := ""
		if not can_eq:
			if slot_locked:
				fail_tag = " (装備固定)"
				fail_reason = "このスロットは装備固定のため変更できません。"
			elif not cond_ok:
				fail_tag = " (装備条件未達)"
				fail_reason = "装備条件を満たしていないため装備できません。"
			else:
				fail_tag = " (装備不可/EP不足)" if use_ep else " (装備不可)"
				fail_reason = "EP不足または同時装備制限のため装備できません。" if use_ep else "同時装備制限のため装備できません。"

		var item_lbl := ("%s  ×%d  [必要EP: %d]%s" % [eq.display_name, cnt, eq.required_ep, fail_tag]) if use_ep else ("%s  ×%d%s" % [eq.display_name, cnt, fail_tag])
		entries.append({
			"id": eid,
			"label_text": item_lbl,
			"description": eq.description,
			"icon_set_id": eq.icon_set_id,
			"icon_pattern_index": eq.icon_pattern_index,
			"can_use": can_eq,
			"is_unequip": false,
			"disabled_reason": fail_reason,
		})

	# 非装備の錬成装備個体（forged_instances）を一覧へ追加
	var forged_list: Array[ForgedEquipmentInstance] = _session.get_unequipped_forged_instances()
	var use_ep_fg := _session == null or _session.is_equipment_ep_enabled()
	for inst: ForgedEquipmentInstance in forged_list:
		var feq := _session.build_forged_equipment_data(inst)
		if feq == null:
			continue
		var cond_ok := member.is_equip_condition_met(feq)
		var can_eq := member.can_equip(slot_id, feq)
		var slot_match := feq.equipable_slot_ids.is_empty() or feq.equipable_slot_ids.has(slot_id)
		if not slot_match and not can_eq:
			continue
		var fail_tag := ""
		var fail_reason := ""
		if not can_eq:
			if slot_locked:
				fail_tag = " (装備固定)"
				fail_reason = "このスロットは装備固定のため変更できません。"
			elif not cond_ok:
				fail_tag = " (装備条件未達)"
				fail_reason = "装備条件を満たしていないため装備できません。"
			else:
				fail_tag = " (装備不可/EP不足)" if use_ep_fg else " (装備不可)"
				fail_reason = "EP不足または同時装備制限のため装備できません。" if use_ep_fg else "同時装備制限のため装備できません。"
		var fg_lbl := ("%s  [必要EP: %d]%s" % [feq.display_name, feq.required_ep, fail_tag]) if use_ep_fg else ("%s%s" % [feq.display_name, fail_tag])
		entries.append({
			"id": "forged:" + inst.instance_id,
			"forged_instance_id": inst.instance_id,
			"is_forged": true,
			"label_text": fg_lbl,
			"description": feq.description,
			"icon_set_id": feq.icon_set_id,
			"icon_pattern_index": feq.icon_pattern_index,
			"can_use": can_eq,
			"is_unequip": false,
			"disabled_reason": fail_reason,
		})
	return entries


func _refresh_equip_bag_only(reset_bag_nav: bool) -> void:
	if _session == null or _session.party.is_empty() or _equip_bag_view == null:
		return
	var member := _session.party[_selected_member_idx]
	if _equip_bag_header_label != null:
		_equip_bag_header_label.text = "所持装備（選択スロット: %s）" % _get_equip_slot_display_name(_selected_slot_id)

	var prev_selected_id := str(_equip_bag_list_model.get_selected_entry().get("id", ""))
	var bag_entries := _build_equip_bag_entries(member, _selected_slot_id)
	var typed_bag: Array[Dictionary] = bag_entries
	_equip_bag_list_model.set_entries(typed_bag)
	if reset_bag_nav:
		_equip_bag_list_model.reset_navigation()
	elif not prev_selected_id.is_empty():
		_equip_bag_list_model.select_entry_by_id(prev_selected_id)
	_equip_bag_view.render_page()


func _refresh_equip_views(reset_bag_nav: bool) -> void:
	if _session == null or _session.party.is_empty():
		return
	_equip_updating_views = true
	var member := _session.party[_selected_member_idx]
	if _equip_ep_info_label != null:
		var use_ep := _session.is_equipment_ep_enabled()
		var ep_part := "   EP: %d / %d（残EP: %d）" % [member.get_used_ep(), member.get_max_ep(), member.get_remaining_ep()] if use_ep else ""
		_equip_ep_info_label.text = "%s%s   |   HP:%d  MP:%d  攻:%d  防:%d  魔:%d  抵:%d  速:%d" % [
			member.get_display_name(),
			ep_part,
			member.get_max_hp(),
			member.get_max_mp(),
			member.get_effective_attack(),
			member.get_effective_defense(),
			member.get_effective_magic_attack(),
			member.get_effective_magic_defense(),
			member.get_effective_agility(),
		]

	if _equip_slot_view != null:
		var slot_entries := _build_equip_slot_entries(member, _session.get_slot_list())
		var typed_slots: Array[Dictionary] = slot_entries
		_equip_slot_list_model.set_entries(typed_slots)
		if not _selected_slot_id.is_empty():
			_equip_slot_list_model.select_entry_by_id(_selected_slot_id)
		_equip_slot_view.render_page()

	_refresh_equip_bag_only(reset_bag_nav)
	_update_equip_description_label()
	_equip_updating_views = false
	if _equip_active_pane == "bag" and _equip_bag_view != null:
		var vp := get_viewport()
		var focus_owner: Control = vp.gui_get_focus_owner() if vp != null else null
		if not _equip_bag_view.is_focus_inside(focus_owner) or (focus_owner is BaseButton and (focus_owner as BaseButton).disabled):
			if not _equip_bag_view.focus_first_or_current_slot() and _equip_slot_view != null:
				_equip_active_pane = "slot"
				_equip_slot_view.focus_first_or_current_slot()
			_update_equip_description_label()


func _update_equip_description_label() -> void:
	if _equip_desc_label == null:
		return
	if _equip_active_pane == "bag":
		_equip_desc_label.text = _equip_bag_list_model.get_selected_description()
	else:
		_equip_desc_label.text = _equip_slot_list_model.get_selected_description()


# ============================================================================
# 4.5. アイテムスロット設定（アイテムスロット制有効時のみ表示）
# ============================================================================

func _build_item_slot_section() -> void:
	if _session.party.is_empty():
		return
	_build_member_selector_bar()

	var member := _session.party[_selected_member_idx]
	var max_slots := member.get_max_item_slots()

	_item_slot_info_label = Label.new()
	_item_slot_info_label.name = "ItemSlotInfoLabel"
	_apply_wrap_label(_item_slot_info_label)
	_item_slot_info_label.add_theme_color_override("font_color", Color(0.84, 0.94, 1.0))
	_content_box.add_child(_item_slot_info_label)

	if max_slots <= 0:
		_item_slot_info_label.text = "%s   |   最大アイテムスロット数: 0" % member.get_display_name()
		var empty_panel := PanelContainer.new()
		empty_panel.name = "ItemSlotsEmptyPanel"
		empty_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		WindowSkinHelper.apply_window_style(empty_panel, 12.0, 10.0, 12.0, 10.0)
		_content_box.add_child(empty_panel)
		var empty_lbl := Label.new()
		empty_lbl.text = "このキャラクターの最大アイテムスロット数は 0 です。\nデータベースのバトラー設定で「最大アイテムスロット数」を 1 以上に設定するとアイテムをセットできます。"
		_apply_wrap_label(empty_lbl)
		empty_panel.add_child(empty_lbl)
		return

	_selected_item_slot_idx = clampi(_selected_item_slot_idx, 0, max_slots - 1)

	var split := HBoxContainer.new()
	split.name = "ItemSlotsPanel"
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 12)
	_content_box.add_child(split)

	# 左: キャラのアイテムスロット枠一覧
	var slot_panel := PanelContainer.new()
	slot_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slot_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	slot_panel.size_flags_stretch_ratio = 0.85
	WindowSkinHelper.apply_window_style(slot_panel, 8.0, 6.0, 8.0, 6.0)
	split.add_child(slot_panel)

	var spad := MarginContainer.new()
	spad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spad.add_theme_constant_override("margin_left", 12)
	spad.add_theme_constant_override("margin_top", 8)
	spad.add_theme_constant_override("margin_right", 12)
	spad.add_theme_constant_override("margin_bottom", 8)
	slot_panel.add_child(spad)

	var svb := VBoxContainer.new()
	svb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	svb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	svb.add_theme_constant_override("separation", 6)
	spad.add_child(svb)

	var shdr := Label.new()
	shdr.text = "アイテムスロット枠（枠を選んで決定→右からセット）"
	shdr.add_theme_color_override("font_color", Color(0.65, 0.88, 1.0))
	_apply_wrap_label(shdr)
	svb.add_child(shdr)

	_item_slot_view = _PagedSkillItemListView.new()
	_item_slot_view.name = "ItemSlotListView"
	_item_slot_view.show_desc_panel = false
	_item_slot_view.configure_layout(1, LIST_GRID_ROWS, false)
	_item_slot_view.set_icon_set_database(_session.icon_set_db)
	_item_slot_view.set_model(_item_slot_list_model)
	svb.add_child(_item_slot_view)
	_active_list_view = _item_slot_view
	if not _member_selector_buttons.is_empty():
		var cur_m_idx := clampi(_selected_member_idx, 0, _member_selector_buttons.size() - 1)
		_item_slot_view.set_top_focus_neighbor(_member_selector_buttons[cur_m_idx])
		if not _item_slot_view.slot_buttons.is_empty():
			_bind_member_selector_bottom_neighbor(_item_slot_view.slot_buttons[0])

	# 右: セット可能な所持アイテム一覧（先頭に「スロットから外す」）
	var bag_panel := PanelContainer.new()
	bag_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bag_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bag_panel.size_flags_stretch_ratio = 1.0
	WindowSkinHelper.apply_window_style(bag_panel, 8.0, 6.0, 8.0, 6.0)
	split.add_child(bag_panel)

	var bpad := MarginContainer.new()
	bpad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bpad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bpad.add_theme_constant_override("margin_left", 12)
	bpad.add_theme_constant_override("margin_top", 8)
	bpad.add_theme_constant_override("margin_right", 12)
	bpad.add_theme_constant_override("margin_bottom", 8)
	bag_panel.add_child(bpad)

	var bvb := VBoxContainer.new()
	bvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bvb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bvb.add_theme_constant_override("separation", 6)
	bpad.add_child(bvb)

	_item_slot_bag_header_label = Label.new()
	_item_slot_bag_header_label.add_theme_color_override("font_color", Color(0.65, 0.88, 1.0))
	_apply_wrap_label(_item_slot_bag_header_label)
	bvb.add_child(_item_slot_bag_header_label)

	_item_slot_bag_view = _PagedSkillItemListView.new()
	_item_slot_bag_view.name = "ItemSlotBagListView"
	_item_slot_bag_view.show_desc_panel = false
	_item_slot_bag_view.activate_se_kind = "equip"
	_item_slot_bag_view.configure_layout(1, LIST_GRID_ROWS, false)
	_item_slot_bag_view.set_icon_set_database(_session.icon_set_db)
	_item_slot_bag_view.set_model(_item_slot_bag_list_model)
	bvb.add_child(_item_slot_bag_view)

	# 下部: 共通説明欄
	var desc_panel := PanelContainer.new()
	desc_panel.name = "ItemSlotDescPanel"
	desc_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	desc_panel.custom_minimum_size = Vector2(0, 56)
	WindowSkinHelper.apply_window_style(desc_panel, 10.0, 8.0, 10.0, 8.0)
	_content_box.add_child(desc_panel)

	_item_slot_desc_label = Label.new()
	_item_slot_desc_label.name = "ItemSlotDescLabel"
	_item_slot_desc_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_item_slot_desc_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_item_slot_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_item_slot_desc_label.add_theme_font_size_override("font_size", 13)
	_item_slot_desc_label.add_theme_color_override("font_color", Color(0.88, 0.93, 1.0))
	_item_slot_desc_label.text = ""
	desc_panel.add_child(_item_slot_desc_label)

	# シグナル接続
	_item_slot_view.cursor_changed.connect(func(_slot_idx: int, _global_idx: int, entry: Dictionary) -> void:
		if _item_slot_updating_views:
			return
		_item_slot_active_pane = "slot"
		var next_idx := int(entry.get("slot_index", _selected_item_slot_idx))
		if next_idx != _selected_item_slot_idx:
			_selected_item_slot_idx = next_idx
			_refresh_item_slot_bag_only(true)
		_update_item_slot_description_label()
	)
	_item_slot_view.page_changed.connect(func(_page: int, _total_pages: int) -> void:
		if _item_slot_updating_views:
			return
		_item_slot_active_pane = "slot"
		var entry := _item_slot_list_model.get_selected_entry()
		var next_idx := int(entry.get("slot_index", _selected_item_slot_idx))
		if next_idx != _selected_item_slot_idx:
			_selected_item_slot_idx = next_idx
			_refresh_item_slot_bag_only(true)
		_update_item_slot_description_label()
	)
	_item_slot_view.entry_activated.connect(func(_global_idx: int, entry: Dictionary) -> void:
		if _item_slot_updating_views:
			return
		var next_idx := int(entry.get("slot_index", _selected_item_slot_idx))
		if next_idx != _selected_item_slot_idx:
			_selected_item_slot_idx = next_idx
			_refresh_item_slot_bag_only(true)
		_item_slot_active_pane = "slot"
		if _item_slot_bag_view != null:
			_item_slot_bag_view.focus_first_or_current_slot()
		_update_item_slot_description_label()
	)

	_item_slot_bag_view.cursor_changed.connect(func(_slot_idx: int, _global_idx: int, _entry: Dictionary) -> void:
		if _item_slot_updating_views:
			return
		_item_slot_active_pane = "bag"
		_update_item_slot_description_label()
	)
	_item_slot_bag_view.page_changed.connect(func(_page: int, _total_pages: int) -> void:
		if _item_slot_updating_views:
			return
		_item_slot_active_pane = "bag"
		_update_item_slot_description_label()
	)
	_item_slot_bag_view.entry_activated.connect(func(_global_idx: int, entry: Dictionary) -> void:
		if _item_slot_updating_views:
			return
		_item_slot_active_pane = "bag"
		var iid := str(entry.get("id", ""))
		var res: Dictionary
		if bool(entry.get("is_clear", false)) or iid == "__clear__":
			res = _session.clear_member_item_slot(_selected_member_idx, _selected_item_slot_idx)
		else:
			res = _session.set_member_item_slot(_selected_member_idx, _selected_item_slot_idx, iid)
		_set_feedback(str(res.get("message", "")), not bool(res.get("ok", false)))
		if bool(res.get("ok", false)):
			_item_slot_active_pane = "slot"
			_refresh_item_slot_views(false)
			if _item_slot_view != null:
				_item_slot_view.focus_first_or_current_slot()
			_update_item_slot_description_label()
		else:
			_refresh_item_slot_views(false)
	)
	_item_slot_bag_view.entry_rejected.connect(func(_global_idx: int, entry: Dictionary) -> void:
		if _item_slot_updating_views:
			return
		_item_slot_active_pane = "bag"
		_update_item_slot_description_label()
		_set_feedback(str(entry.get("disabled_reason", "この項目は選択できません。")), true)
	)

	_refresh_item_slot_views(true)


func _build_item_slot_entries(member: BattlerState) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	var max_slots := member.get_max_item_slots()
	var cur_slots := member.get_item_slots()
	for sidx in range(max_slots):
		var cur_id := str(cur_slots[sidx]).strip_edges() if sidx < cur_slots.size() else ""
		var item_data: SkillData = _session.get_item_data(cur_id) if not cur_id.is_empty() else null
		var label := "枠%d: （空き）" % (sidx + 1)
		var desc := "このスロット枠に戦闘で使用するアイテムをセットできます。"
		var icon_set_id := -1
		var icon_pat := 0
		if item_data != null:
			label = "枠%d: %s" % [sidx + 1, item_data.display_name]
			desc = "%s\n（装備時に共有インベントリから移動済み・戦闘中使用で消費）" % item_data.description if not item_data.description.is_empty() else "装備中アイテム（共有インベントリから移動済み・戦闘中使用で消費）。"
			icon_set_id = item_data.icon_set_id
			icon_pat = item_data.icon_pattern_index
		elif not cur_id.is_empty():
			label = "枠%d: %s" % [sidx + 1, cur_id]
			desc = "装備中アイテム（共有インベントリから移動済み・戦闘中使用で消費）。"
		entries.append({
			"id": "slot_%d" % sidx,
			"slot_index": sidx,
			"item_id": cur_id,
			"label_text": label,
			"description": desc,
			"icon_set_id": icon_set_id,
			"icon_pattern_index": icon_pat,
			"can_use": true,
		})
	return entries


func _build_item_slot_bag_entries(member: BattlerState, slot_idx: int) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	var cur_slots := member.get_item_slots()
	var cur_id := str(cur_slots[slot_idx]).strip_edges() if (slot_idx >= 0 and slot_idx < cur_slots.size()) else ""

	entries.append({
		"id": "__clear__",
		"label_text": "スロットから外す（所持品へ戻す）",
		"description": "選択中のアイテムスロット枠を空にし、アイテムを共有インベントリへ戻します。",
		"icon_set_id": -1,
		"icon_pattern_index": 0,
		"can_use": not cur_id.is_empty(),
		"is_clear": true,
		"disabled_reason": "現在選択中のスロット枠はすでに空です。",
	})

	var candidate_ids: Array[String] = []
	var seen := {}
	for raw_id in _session.inventory_items.keys():
		var iid := str(raw_id).strip_edges()
		if not iid.is_empty() and int(_session.inventory_items.get(iid, 0)) > 0:
			var idata := _session.get_item_data(iid)
			if idata != null and idata.action_type == SkillData.ACTION_TYPE_ITEM and not seen.has(iid):
				seen[iid] = true
				candidate_ids.append(iid)
	candidate_ids.sort()

	for iid in candidate_ids:
		var idata := _session.get_item_data(iid)
		if idata == null:
			continue
		var owned := _session.get_item_count(iid)
		var tag := " [同種装備中]" if iid == cur_id else ""
		var battle_tag := "" if idata.usable_in_battle else " [戦闘不可]"
		entries.append({
			"id": iid,
			"label_text": "%s  ×%d%s%s" % [idata.display_name, owned, tag, battle_tag],
			"description": idata.description,
			"icon_set_id": idata.icon_set_id,
			"icon_pattern_index": idata.icon_pattern_index,
			"can_use": true,
			"is_clear": false,
		})
	return entries


func _refresh_item_slot_bag_only(reset_bag_nav: bool) -> void:
	if _session == null or _session.party.is_empty() or _item_slot_bag_view == null:
		return
	var member := _session.party[_selected_member_idx]
	if _item_slot_bag_header_label != null:
		_item_slot_bag_header_label.text = "所持アイテム（セット先: 枠%d）" % (_selected_item_slot_idx + 1)
	var prev_id := str(_item_slot_bag_list_model.get_selected_entry().get("id", ""))
	var bag_entries := _build_item_slot_bag_entries(member, _selected_item_slot_idx)
	var typed_bag: Array[Dictionary] = bag_entries
	_item_slot_bag_list_model.set_entries(typed_bag)
	if reset_bag_nav:
		_item_slot_bag_list_model.reset_navigation()
	elif not prev_id.is_empty():
		_item_slot_bag_list_model.select_entry_by_id(prev_id)
	_item_slot_bag_view.render_page()


func _refresh_item_slot_views(reset_bag_nav: bool) -> void:
	if _session == null or _session.party.is_empty():
		return
	_item_slot_updating_views = true
	var member := _session.party[_selected_member_idx]
	var max_slots := member.get_max_item_slots()
	var filled := 0
	for raw_sid in member.get_item_slots():
		if not str(raw_sid).strip_edges().is_empty():
			filled += 1
	if _item_slot_info_label != null:
		_item_slot_info_label.text = "%s   |   アイテムスロット使用中: %d / %d 枠（装備時に共有インベントリから移動・戦闘中使用で消費）" % [
			member.get_display_name(),
			filled,
			max_slots,
		]
	if _item_slot_view != null:
		var slot_entries := _build_item_slot_entries(member)
		var typed_slots: Array[Dictionary] = slot_entries
		_item_slot_list_model.set_entries(typed_slots)
		_item_slot_list_model.select_entry_by_id("slot_%d" % _selected_item_slot_idx)
		_item_slot_view.render_page()
	_refresh_item_slot_bag_only(reset_bag_nav)
	_update_item_slot_description_label()
	_item_slot_updating_views = false


func _update_item_slot_description_label() -> void:
	if _item_slot_desc_label == null:
		return
	if _item_slot_active_pane == "bag":
		_item_slot_desc_label.text = _item_slot_bag_list_model.get_selected_description()
	else:
		_item_slot_desc_label.text = _item_slot_list_model.get_selected_description()


# ============================================================================
# 5. ステータス詳細
# ============================================================================

func _build_status_section() -> void:
	if _session.party.is_empty():
		return
	_build_member_selector_bar()

	var m := _session.party[_selected_member_idx]
	var src_data: BattlerData = m.get_source_data()
	var use_ep := _session.is_equipment_ep_enabled()

	# 立ち絵ステータス画面：文字の背面に配置するためのコンテナ
	var status_layer_host := PanelContainer.new()
	status_layer_host.name = "StatusPortraitBackdropHost"
	status_layer_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var empty_sb := StyleBoxEmpty.new()
	status_layer_host.add_theme_stylebox_override("panel", empty_sb)
	_content_box.add_child(status_layer_host)

	if src_data != null and not src_data.status_portrait_path.strip_edges().is_empty():
		var portrait_tex := DatabaseStorage.resolve_graphics_subdir_texture(src_data.status_portrait_path.strip_edges(), "charapic")
		if portrait_tex != null:
			var portrait_layer := Control.new()
			portrait_layer.name = "StatusPortraitBackdrop"
			portrait_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
			portrait_layer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			portrait_layer.size_flags_vertical = Control.SIZE_EXPAND_FILL
			portrait_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
			status_layer_host.add_child(portrait_layer)

			var portrait_rect := TextureRect.new()
			portrait_rect.name = "StatusPortraitTexture"
			portrait_rect.texture = portrait_tex
			portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			portrait_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
			portrait_rect.modulate = Color(1.0, 1.0, 1.0, 0.30)
			portrait_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			portrait_layer.add_child(portrait_rect)

	var status_root_vb := VBoxContainer.new()
	status_root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_root_vb.add_theme_constant_override("separation", 10)
	status_layer_host.add_child(status_root_vb)

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 14)
	status_root_vb.add_child(cols)

	# 左列: 能力値・物理4率
	var left_p := PanelContainer.new()
	left_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	WindowSkinHelper.apply_window_style(left_p, 8.0, 8.0, 8.0, 8.0)
	if src_data != null and not src_data.status_portrait_path.strip_edges().is_empty():
		left_p.self_modulate = Color(1.0, 1.0, 1.0, 0.84)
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

	var title_str := src_data.title_name.strip_edges() if src_data != null else ""
	var desc_str := src_data.description.strip_edges() if src_data != null else ""
	var display_name_with_title := ("%s「%s」" % [m.get_display_name(), title_str]) if not title_str.is_empty() else m.get_display_name()

	var status_face_tex: Texture2D = FaceGraphicHelper.resolve_ally_face_texture(src_data, false, _session.face_graphic_db if _session != null else null)
	if status_face_tex != null:
		var face_row := HBoxContainer.new()
		face_row.add_theme_constant_override("separation", 10)
		lvb.add_child(face_row)
		var sface_frame := PanelContainer.new()
		sface_frame.custom_minimum_size = Vector2(96, 96)
		var sfst := StyleBoxFlat.new()
		sfst.bg_color = Color(0.06, 0.08, 0.14, 0.85)
		sfst.border_color = Color(0.32, 0.48, 0.78, 0.75)
		sfst.set_border_width_all(1)
		sfst.set_corner_radius_all(4)
		sface_frame.add_theme_stylebox_override("panel", sfst)
		face_row.add_child(sface_frame)
		var sfrect := FaceGraphicHelper.create_fitted_face_rect(status_face_tex, Vector2(92, 92))
		sfrect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sfrect.size_flags_vertical = Control.SIZE_EXPAND_FILL
		sface_frame.add_child(sfrect)
		var sface_name := Label.new()
		var header_lines: PackedStringArray = PackedStringArray()
		if not title_str.is_empty():
			header_lines.push_back("《%s》" % title_str)
		header_lines.push_back(m.get_display_name())
		header_lines.push_back("Lv.%d / %d  [%s: 横%d・縦%d]" % [
			m.get_level(),
			m.get_max_level(),
			"後列" if m.is_back_row() else "前列",
			m.get_formation_row() + 1,
			m.get_formation_col() + 1,
		])
		sface_name.text = "\n".join(header_lines)
		sface_name.add_theme_font_size_override("font_size", 16)
		sface_name.add_theme_color_override("font_color", Color(1.0, 0.94, 0.72))
		sface_name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		face_row.add_child(sface_name)

	var next_exp := m.get_required_exp_for_next_level()
	var basic_lines: PackedStringArray = PackedStringArray([
		"■ 基本情報",
		"  名前: %s   Lv.%d / %d" % [display_name_with_title, m.get_level(), m.get_max_level()],
		"  経験値: %d（次Lvまで: %d）" % [m.get_experience(), maxi(0, next_exp - m.get_experience()) if next_exp > 0 else 0],
		"  HP: %d / %d   MP: %d / %d   TP: %.1f / %d" % [m.get_current_hp(), m.get_max_hp(), m.get_current_mp(), m.get_max_mp(), m.get_current_tp(), m.get_max_tp()],
	])
	if use_ep:
		basic_lines.push_back("  EP: %d / %d（残EP: %d）" % [m.get_used_ep(), m.get_max_ep(), m.get_remaining_ep()])
	basic_lines.push_back("")
	basic_lines.push_back("■ 実効能力値")
	basic_lines.push_back("  攻撃力: %d   防御力: %d" % [m.get_effective_attack(), m.get_effective_defense()])
	basic_lines.push_back("  魔法力: %d   抵抗力: %d" % [m.get_effective_magic_attack(), m.get_effective_magic_defense()])
	basic_lines.push_back("  素早さ: %d" % m.get_effective_agility())

	var custom_vals: Array[int] = [
		m.get_effective_custom_stat_1(),
		m.get_effective_custom_stat_2(),
		m.get_effective_custom_stat_3(),
		m.get_effective_custom_stat_4(),
		m.get_effective_custom_stat_5(),
	]
	var custom_parts: PackedStringArray = PackedStringArray()
	for ci in range(1, 6):
		if _session.is_custom_stat_shown(ci):
			custom_parts.push_back("カスタム%d: %d" % [ci, custom_vals[ci - 1]])
	if not custom_parts.is_empty():
		basic_lines.push_back("  " + " / ".join(custom_parts))

	basic_lines.push_back("")
	basic_lines.push_back("■ 物理戦闘率・各種倍率")
	basic_lines.push_back("  命中率: %.0f%%   回避率: %.0f%%" % [m.get_effective_hit_rate() * 100.0, m.get_effective_evasion_rate() * 100.0])
	basic_lines.push_back("  クリティカル率: %.0f%%   ガード率: %.0f%%" % [m.get_effective_critical_rate() * 100.0, m.get_effective_guard_rate() * 100.0])
	basic_lines.push_back("  与物理+: %.0f%%   与魔法+: %.0f%%   与回復+: %.0f%%" % [
		m.get_effective_physical_damage_bonus_rate() * 100.0,
		m.get_effective_magic_damage_bonus_rate() * 100.0,
		m.get_effective_heal_bonus_rate() * 100.0,
	])
	basic_lines.push_back("  アイテム効果率: %.0f%%   TPチャージ率: %.0f%%" % [
		m.get_effective_item_effect_rate() * 100.0,
		m.get_effective_tp_charge_rate() * 100.0,
	])
	var basic_lbl := Label.new()
	basic_lbl.name = "StatusBasicLabel"
	basic_lbl.text = "\n".join(basic_lines)
	basic_lbl.add_theme_font_size_override("font_size", 13)
	_apply_wrap_label(basic_lbl)
	lvb.add_child(basic_lbl)

	# 右列: 装備・タグ・属性耐性
	var right_p := PanelContainer.new()
	right_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	WindowSkinHelper.apply_window_style(right_p, 8.0, 8.0, 8.0, 8.0)
	if src_data != null and not src_data.status_portrait_path.strip_edges().is_empty():
		right_p.self_modulate = Color(1.0, 1.0, 1.0, 0.84)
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

	if _session.is_item_slot_system_enabled():
		right_lines.push_back("")
		right_lines.push_back("■ アイテムスロット（最大 %d 枠）" % m.get_max_item_slots())
		var islots := m.get_item_slots()
		if islots.is_empty():
			right_lines.push_back("  （スロットなし）")
		else:
			for si in range(islots.size()):
				var iid := str(islots[si]).strip_edges()
				var iname := "（未設定）"
				if not iid.is_empty():
					var idata := _session.get_item_data(iid)
					iname = idata.display_name if idata != null else iid
				right_lines.push_back("  枠%d: %s" % [si + 1, iname])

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

	if not desc_str.is_empty():
		var desc_panel := PanelContainer.new()
		desc_panel.name = "StatusDescriptionPanel"
		desc_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		WindowSkinHelper.apply_window_style(desc_panel, 8.0, 8.0, 8.0, 8.0)
		if src_data != null and not src_data.status_portrait_path.strip_edges().is_empty():
			desc_panel.self_modulate = Color(1.0, 1.0, 1.0, 0.84)
		status_root_vb.add_child(desc_panel)
		var dm := MarginContainer.new()
		dm.add_theme_constant_override("margin_left", 12)
		dm.add_theme_constant_override("margin_top", 8)
		dm.add_theme_constant_override("margin_right", 12)
		dm.add_theme_constant_override("margin_bottom", 8)
		desc_panel.add_child(dm)
		var desc_lbl := Label.new()
		desc_lbl.name = "StatusDescriptionLabel"
		desc_lbl.text = "■ キャラクター説明\n%s" % desc_str
		desc_lbl.add_theme_font_size_override("font_size", 13)
		_apply_wrap_label(desc_lbl)
		dm.add_child(desc_lbl)

	if _content_scroll != null:
		_bind_member_selector_bottom_neighbor(_content_scroll)
		var sidebar_status_btn: Button = _cmd_buttons.get(Section.STATUS, null) as Button
		if sidebar_status_btn != null and not _member_selector_buttons.is_empty():
			var cur_m_idx := clampi(_selected_member_idx, 0, _member_selector_buttons.size() - 1)
			sidebar_status_btn.focus_neighbor_right = sidebar_status_btn.get_path_to(_member_selector_buttons[cur_m_idx])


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

	var save_rows: Array[Dictionary] = []
	var default_target_slot := _session.get_default_save_screen_slot()
	var preferred_first_btn: Button = null
	var preferred_first_card: Control = null
	var preferred_first_slot: int = 1
	var restore_btn: Button = null
	var restore_card: Control = null
	var restore_slot: int = 1

	# オートセーブ用スロット（手動上書き不可・ロードのみ可能）
	var auto_summary := _session.get_slot_summary(MapRuntimeSession.AUTO_SAVE_SLOT_ID)
	var auto_exists := bool(auto_summary.get("exists", false))
	var auto_card := PanelContainer.new()
	auto_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	WindowSkinHelper.apply_window_style(auto_card, 8.0, 8.0, 8.0, 8.0)
	_content_box.add_child(auto_card)

	var auto_pad := MarginContainer.new()
	auto_pad.add_theme_constant_override("margin_left", 12)
	auto_pad.add_theme_constant_override("margin_top", 10)
	auto_pad.add_theme_constant_override("margin_right", 12)
	auto_pad.add_theme_constant_override("margin_bottom", 10)
	auto_card.add_child(auto_pad)

	var auto_row := HBoxContainer.new()
	auto_row.add_theme_constant_override("separation", 12)
	auto_pad.add_child(auto_row)

	var auto_info_vb := VBoxContainer.new()
	auto_info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	auto_row.add_child(auto_info_vb)

	var auto_title := Label.new()
	auto_title.text = "オートセーブ%s" % [("  —  " + str(auto_summary.get("saved_at", ""))) if auto_exists else "  —  （未作成）"]
	auto_title.add_theme_font_size_override("font_size", 15)
	auto_title.add_theme_color_override("font_color", Color(0.72, 0.94, 1.0) if auto_exists else Color(0.7, 0.76, 0.84))
	auto_info_vb.add_child(auto_title)

	if auto_exists:
		var auto_party_parts: PackedStringArray = PackedStringArray()
		for p_entry in auto_summary.get("party", []):
			if typeof(p_entry) == TYPE_DICTIONARY:
				auto_party_parts.push_back("%s Lv.%d (HP %d/%d)" % [
					str(p_entry.get("display_name", "")),
					int(p_entry.get("level", 1)),
					int(p_entry.get("current_hp", 0)),
					int(p_entry.get("max_hp", 0)),
				])
		var auto_sub := Label.new()
		auto_sub.text = "場所: %s  |  所持金: %d %s  |  時間: %s\n%s" % [
			str(auto_summary.get("map_name", "")),
			int(auto_summary.get("gold", 0)),
			_session.get_currency_unit(),
			MapRuntimeSession.format_play_time(float(auto_summary.get("play_time_seconds", 0))),
			" / ".join(auto_party_parts),
		]
		auto_sub.add_theme_font_size_override("font_size", 12)
		auto_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		auto_info_vb.add_child(auto_sub)

	var auto_btn_box := HBoxContainer.new()
	auto_btn_box.add_theme_constant_override("separation", 8)
	auto_row.add_child(auto_btn_box)

	var auto_save_btn := Button.new()
	auto_save_btn.name = "SaveSlotButton_Auto"
	auto_save_btn.text = "自動専用"
	auto_save_btn.set_meta(&"system_se_kind", "none")
	auto_save_btn.disabled = true
	auto_save_btn.focus_mode = Control.FOCUS_NONE
	auto_save_btn.custom_minimum_size = Vector2(96, 38)
	WindowSkinHelper.apply_runtime_button_style(auto_save_btn, false, true, 8.0, 4.0, 8.0, 4.0)
	auto_btn_box.add_child(auto_save_btn)

	var auto_load_btn := Button.new()
	auto_load_btn.name = "LoadSlotButton_Auto"
	auto_load_btn.text = "ロード"
	auto_load_btn.set_meta(&"system_se_kind", "none")
	auto_load_btn.custom_minimum_size = Vector2(90, 38)
	auto_load_btn.disabled = not auto_exists
	auto_load_btn.focus_mode = Control.FOCUS_NONE if auto_load_btn.disabled else Control.FOCUS_ALL
	WindowSkinHelper.apply_runtime_button_style(auto_load_btn, false, auto_load_btn.disabled, 8.0, 4.0, 8.0, 4.0)
	auto_load_btn.pressed.connect(func() -> void:
		if not auto_exists:
			AudioManager.play_system_buzzer()
			return
		AudioManager.play_system_ok()
		_open_save_confirm_overlay("load", MapRuntimeSession.AUTO_SAVE_SLOT_ID, auto_load_btn)
	)
	auto_btn_box.add_child(auto_load_btn)

	var auto_card_ref := auto_card
	auto_load_btn.focus_entered.connect(func() -> void:
		WindowSkinHelper.ensure_control_visible_in_scroll_safe(_content_scroll, auto_card_ref, auto_card_ref, 4, 4, true)
	)
	if not auto_load_btn.disabled:
		save_rows.append({ "save": null, "load": auto_load_btn })
		if _save_first_focus_btn == null:
			_save_first_focus_btn = auto_load_btn
			_save_first_focus_card = auto_card_ref
			_save_first_focus_slot = MapRuntimeSession.AUTO_SAVE_SLOT_ID
		if _pending_save_focus_slot == MapRuntimeSession.AUTO_SAVE_SLOT_ID:
			restore_btn = auto_load_btn
			restore_card = auto_card_ref
			restore_slot = MapRuntimeSession.AUTO_SAVE_SLOT_ID

	for slot_idx in range(1, _session.get_save_slot_count() + 1):
		var summary := _session.get_slot_summary(slot_idx)
		var exists := bool(summary.get("exists", false))

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		WindowSkinHelper.apply_window_style(card, 8.0, 8.0, 8.0, 8.0)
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
			sub.text = "場所: %s  |  所持金: %d %s  |  時間: %s\n%s" % [
				str(summary.get("map_name", "")),
				int(summary.get("gold", 0)),
				_session.get_currency_unit(),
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
		save_btn.name = "SaveSlotButton_%d" % slot_idx
		save_btn.text = "セーブ禁止" if _session.save_disabled else "セーブ"
		save_btn.set_meta(&"system_se_kind", "none")
		save_btn.disabled = _session.save_disabled
		save_btn.focus_mode = Control.FOCUS_NONE if save_btn.disabled else Control.FOCUS_ALL
		save_btn.custom_minimum_size = Vector2(96, 38)
		WindowSkinHelper.apply_runtime_button_style(save_btn, false, save_btn.disabled, 8.0, 4.0, 8.0, 4.0)
		save_btn.pressed.connect(func() -> void:
			if _session.save_disabled:
				AudioManager.play_system_buzzer()
				_set_feedback("現在セーブは禁止されています。", true)
				return
			if exists:
				AudioManager.play_system_ok()
				_open_save_confirm_overlay("save", s_idx, save_btn)
			else:
				AudioManager.play_system_save()
				_pending_save_focus_slot = s_idx
				_pending_save_focus_kind = "save"
				_execute_save(s_idx)
		)
		btn_box.add_child(save_btn)

		var load_btn := Button.new()
		load_btn.name = "LoadSlotButton_%d" % slot_idx
		load_btn.text = "ロード"
		load_btn.set_meta(&"system_se_kind", "none")
		load_btn.custom_minimum_size = Vector2(90, 38)
		load_btn.disabled = not exists
		load_btn.focus_mode = Control.FOCUS_NONE if load_btn.disabled else Control.FOCUS_ALL
		WindowSkinHelper.apply_runtime_button_style(load_btn, false, load_btn.disabled, 8.0, 4.0, 8.0, 4.0)
		load_btn.pressed.connect(func() -> void:
			if not exists:
				AudioManager.play_system_buzzer()
				return
			AudioManager.play_system_ok()
			_open_save_confirm_overlay("load", s_idx, load_btn)
		)
		btn_box.add_child(load_btn)

		var card_ref := card
		var slot_num := slot_idx
		var on_slot_focus := func() -> void:
			WindowSkinHelper.ensure_control_visible_in_scroll_safe(_content_scroll, card_ref, card_ref, 4, 4, slot_num == 1)
		save_btn.focus_entered.connect(on_slot_focus)
		load_btn.focus_entered.connect(on_slot_focus)

		var active_save: Button = save_btn if not save_btn.disabled else null
		var active_load: Button = load_btn if not load_btn.disabled else null
		if active_save != null or active_load != null:
			save_rows.append({ "save": active_save, "load": active_load })
			var row_primary_btn: Button = active_save if active_save != null else active_load
			if _save_first_focus_btn == null:
				_save_first_focus_btn = row_primary_btn
				_save_first_focus_card = card_ref
				_save_first_focus_slot = slot_num
			if slot_idx == default_target_slot and row_primary_btn != null:
				preferred_first_btn = row_primary_btn
				preferred_first_card = card_ref
				preferred_first_slot = slot_num
			if _pending_save_focus_slot == slot_idx:
				if _pending_save_focus_kind == "load" and active_load != null:
					restore_btn = active_load
				elif active_save != null:
					restore_btn = active_save
				else:
					restore_btn = active_load
				restore_card = card_ref
				restore_slot = slot_num

	if preferred_first_btn != null:
		_save_first_focus_btn = preferred_first_btn
		_save_first_focus_card = preferred_first_card
		_save_first_focus_slot = preferred_first_slot

	var sidebar_save_btn: Button = _cmd_buttons.get(Section.SAVE, null) as Button
	if sidebar_save_btn != null and _save_first_focus_btn != null:
		sidebar_save_btn.focus_neighbor_right = sidebar_save_btn.get_path_to(_save_first_focus_btn)
	for r_idx in range(save_rows.size()):
		var cur_row := save_rows[r_idx]
		var s_btn: Button = cur_row["save"] as Button
		var l_btn: Button = cur_row["load"] as Button
		var left_target: Button = sidebar_save_btn if sidebar_save_btn != null else (s_btn if s_btn != null else l_btn)

		if s_btn != null and l_btn != null:
			s_btn.focus_neighbor_left = s_btn.get_path_to(left_target)
			s_btn.focus_neighbor_right = s_btn.get_path_to(l_btn)
			l_btn.focus_neighbor_left = l_btn.get_path_to(s_btn)
			l_btn.focus_neighbor_right = l_btn.get_path_to(l_btn)
		elif s_btn != null:
			s_btn.focus_neighbor_left = s_btn.get_path_to(left_target)
			s_btn.focus_neighbor_right = s_btn.get_path_to(s_btn)
		elif l_btn != null:
			l_btn.focus_neighbor_left = l_btn.get_path_to(left_target)
			l_btn.focus_neighbor_right = l_btn.get_path_to(l_btn)

		var prev_row: Dictionary = save_rows[r_idx - 1] if r_idx > 0 else {}
		var next_row: Dictionary = save_rows[r_idx + 1] if r_idx + 1 < save_rows.size() else {}
		if s_btn != null:
			var up_btn: Button = (prev_row.get("save") if prev_row.get("save") != null else prev_row.get("load")) as Button if not prev_row.is_empty() else s_btn
			var dn_btn: Button = (next_row.get("save") if next_row.get("save") != null else next_row.get("load")) as Button if not next_row.is_empty() else s_btn
			s_btn.focus_neighbor_top = s_btn.get_path_to(up_btn)
			s_btn.focus_neighbor_bottom = s_btn.get_path_to(dn_btn)
		if l_btn != null:
			var up_l: Button = (prev_row.get("load") if prev_row.get("load") != null else prev_row.get("save")) as Button if not prev_row.is_empty() else l_btn
			var dn_l: Button = (next_row.get("load") if next_row.get("load") != null else next_row.get("save")) as Button if not next_row.is_empty() else l_btn
			l_btn.focus_neighbor_top = l_btn.get_path_to(up_l)
			l_btn.focus_neighbor_bottom = l_btn.get_path_to(dn_l)

	if _pending_save_focus_slot >= 0 and restore_btn != null:
		restore_btn.grab_focus()
		if restore_card != null:
			WindowSkinHelper.ensure_control_visible_in_scroll_safe(_content_scroll, restore_card, restore_card, 4, 4, restore_slot == 1 or MapRuntimeSession.is_auto_save_slot(restore_slot))
	_pending_save_focus_slot = -1
	_pending_save_focus_kind = ""


func _execute_save(slot_idx: int) -> void:
	if MapRuntimeSession.is_auto_save_slot(slot_idx):
		AudioManager.play_system_buzzer()
		_set_feedback("オートセーブスロットは手動で上書きできません。", true)
		return
	if not _map_context.has("playing_bgm_id"):
		_map_context["playing_bgm_id"] = AudioManager.get_current_bgm_id()
	if not _map_context.has("playing_bgs_id"):
		_map_context["playing_bgs_id"] = AudioManager.get_current_bgs_id()
	var res := _session.save_to_slot(slot_idx, _map_context)
	_set_feedback(str(res.get("message", "")), not bool(res.get("ok", false)))
	_refresh_all()


func _execute_load(slot_idx: int, return_btn: Button = null) -> void:
	var res := _session.load_from_slot(slot_idx)
	var ok := bool(res.get("ok", false))
	_set_feedback(str(res.get("message", "")), not ok)
	if ok:
		var ctx: Dictionary = res.get("map_context", {})
		_map_context = ctx.duplicate(true)
		save_loaded.emit(ctx)
		_refresh_all()
	elif return_btn != null and is_instance_valid(return_btn) and return_btn.is_visible_in_tree() and not return_btn.disabled:
		return_btn.grab_focus()


# ============================================================================
# 7. ゲーム終了（タイトルへ戻る）
# ============================================================================

func _on_options_menu_pressed() -> void:
	if _options_overlay != null:
		_options_overlay.open_options()


func _on_options_menu_closed() -> void:
	if _options_menu_btn != null and is_instance_valid(_options_menu_btn):
		_options_menu_btn.grab_focus()


func _on_quit_menu_pressed() -> void:
	if _quit_overlay != null:
		_quit_overlay.visible = true
	if _quit_cancel_btn != null:
		_quit_cancel_btn.grab_focus()


func _on_confirm_return_title() -> void:
	if return_to_title_requested.get_connections().is_empty():
		get_tree().change_scene_to_file(BuildMode.get_entry_scene_path())
	else:
		return_to_title_requested.emit()


# ============================================================================
# スキル設定画面（スキルスロット制）
# ============================================================================

func _build_skill_slot_section() -> void:
	_skill_slot_action_buttons.clear()
	if _session == null or _session.party.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "パーティメンバーがいません。"
		_content_box.add_child(empty_lbl)
		return

	_build_member_selector_bar()
	_selected_member_idx = clampi(_selected_member_idx, 0, _session.party.size() - 1)
	var m := _session.party[_selected_member_idx]
	if m == null:
		return
	_session._sync_member_contexts(m)

	var used_slots := m.get_used_skill_slot_count()
	var max_slots := m.get_max_skill_slots()
	var cp_enabled := _session.is_skill_slot_cp_enabled()
	var rem_cp := m.get_remaining_cp()
	var max_cp := m.get_max_cp()

	# ステータスバー
	var info_panel := PanelContainer.new()
	WindowSkinHelper.apply_window_style(info_panel, 10.0, 8.0, 10.0, 8.0)
	_content_box.add_child(info_panel)

	var info_hb := HBoxContainer.new()
	info_hb.add_theme_constant_override("separation", 20)
	info_panel.add_child(info_hb)

	var slot_lbl := Label.new()
	slot_lbl.text = "セット数: %d / %d" % [used_slots, max_slots]
	slot_lbl.add_theme_font_size_override("font_size", 16)
	slot_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.68))
	info_hb.add_child(slot_lbl)

	if cp_enabled:
		var cp_lbl := Label.new()
		cp_lbl.text = "残りCP: %d / 最大CP: %d（極意消費: %d / スロット消費: %d）" % [
			rem_cp, max_cp, m.get_used_mastery_cp(), m.get_used_skill_slot_cp()
		]
		cp_lbl.add_theme_font_size_override("font_size", 15)
		cp_lbl.add_theme_color_override("font_color", Color(1.0, 0.45, 0.45) if rem_cp < 0 else Color(0.75, 0.92, 1.0))
		info_hb.add_child(cp_lbl)

	var learned: Array = m.get_learned_skills()
	var eligible_skills: Array[SkillData] = []
	for sk_raw in learned:
		var sk := sk_raw as SkillData
		if sk != null and m.is_skill_eligible_for_slot(sk):
			eligible_skills.append(sk)

	if eligible_skills.is_empty():
		var none_lbl := Label.new()
		none_lbl.text = "セット対象のスキル／パッシブを習得していません。"
		_content_box.add_child(none_lbl)
		_pending_skill_slot_focus_idx = -1
		return

	var list_vb := VBoxContainer.new()
	list_vb.add_theme_constant_override("separation", 6)
	_content_box.add_child(list_vb)

	var card_refs: Array[Control] = []
	for sk_idx in range(eligible_skills.size()):
		var sk: SkillData = eligible_skills[sk_idx]
		var sid := sk.skill_id
		var is_equipped := m.has_skill_in_slot(sid)
		var is_passive := (sk.action_type == BattleAction.ACTION_TYPE_PASSIVE)
		var is_no_slot := sk.no_skill_slot_required
		var check := m.check_skill_slot_equip(sid)
		var can_equip := bool(check.get("ok", false))
		var reason_msg := str(check.get("message", ""))

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		WindowSkinHelper.apply_window_style(card, 10.0, 6.0, 10.0, 6.0)
		if not is_equipped and not can_equip:
			card.modulate = Color(0.72, 0.72, 0.78, 0.9)
		list_vb.add_child(card)
		card_refs.append(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var text_vb := VBoxContainer.new()
		text_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_vb.add_theme_constant_override("separation", 2)
		row.add_child(text_vb)

		var kind_lbl := "[パッシブ]" if is_passive else "[スキル]"
		var tags := sk.skill_slot_forbid_tags
		var tag_str := ("  禁止タグ: %s" % ", ".join(tags)) if not tags.is_empty() else ""
		var cp_str := ("  必要CP: %d" % sk.required_cp) if cp_enabled else ""
		var badge := ""
		if is_no_slot:
			badge = " ★常時適用（スロット不要）"
		elif is_equipped:
			badge = " ●セット中"
		elif not can_equip and not reason_msg.is_empty():
			badge = " ×%s" % reason_msg

		var name_lbl := Label.new()
		name_lbl.text = "%s %s%s%s%s" % [kind_lbl, sk.display_name, cp_str, tag_str, badge]
		name_lbl.add_theme_font_size_override("font_size", 15)
		if is_equipped:
			name_lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.62))
		elif is_no_slot:
			name_lbl.add_theme_color_override("font_color", Color(0.60, 0.95, 0.78))
		elif not can_equip:
			name_lbl.add_theme_color_override("font_color", Color(0.85, 0.62, 0.62))
		_apply_wrap_label(name_lbl)
		text_vb.add_child(name_lbl)

		if not sk.description.strip_edges().is_empty():
			var desc_lbl := Label.new()
			desc_lbl.text = sk.description
			desc_lbl.add_theme_font_size_override("font_size", 12)
			desc_lbl.modulate = Color(0.82, 0.88, 0.96)
			_apply_wrap_label(desc_lbl)
			text_vb.add_child(desc_lbl)

		var act_btn := Button.new()
		act_btn.custom_minimum_size = Vector2(120, 36)
		act_btn.focus_mode = Control.FOCUS_ALL
		act_btn.set_meta(&"system_se_kind", "none")
		var btn_idx := sk_idx
		if is_no_slot:
			act_btn.text = "不要(常時)"
			WindowSkinHelper.apply_runtime_button_style(act_btn, false, true, 8.0, 4.0, 8.0, 4.0)
			act_btn.pressed.connect(func() -> void:
				AudioManager.play_system_buzzer()
				_set_feedback("「%s」はスロット不要（常時適用）のためセットできません。" % sk.display_name, true)
			)
		elif is_equipped:
			act_btn.text = "外す"
			WindowSkinHelper.apply_runtime_button_style(act_btn, true, false, 8.0, 4.0, 8.0, 4.0)
			act_btn.pressed.connect(func() -> void:
				var res := _session.unequip_member_skill_slot(_selected_member_idx, sid)
				if bool(res.get("ok", false)):
					AudioManager.play_system_cancel()
				else:
					AudioManager.play_system_buzzer()
				_set_feedback(str(res.get("message", "")), not bool(res.get("ok", false)))
				_pending_skill_slot_focus_idx = btn_idx
				_rebuild_section_content()
			)
		else:
			act_btn.text = "セット" if can_equip else "セット不可"
			WindowSkinHelper.apply_runtime_button_style(act_btn, false, not can_equip, 8.0, 4.0, 8.0, 4.0)
			if can_equip:
				act_btn.pressed.connect(func() -> void:
					var res := _session.equip_member_skill_slot(_selected_member_idx, sid)
					if bool(res.get("ok", false)):
						AudioManager.play_system_ok()
					else:
						AudioManager.play_system_buzzer()
					_set_feedback(str(res.get("message", "")), not bool(res.get("ok", false)))
					_pending_skill_slot_focus_idx = btn_idx
					_rebuild_section_content()
				)
			else:
				var err_txt := reason_msg if not reason_msg.is_empty() else "このスキルはセットできません。"
				act_btn.pressed.connect(func() -> void:
					AudioManager.play_system_buzzer()
					_set_feedback(err_txt, true)
				)
		var scroll_card := card
		var is_first := (btn_idx == 0)
		act_btn.focus_entered.connect(func() -> void:
			WindowSkinHelper.ensure_control_visible_in_scroll_safe(_content_scroll, scroll_card, act_btn, 6, 6, is_first)
		)
		row.add_child(act_btn)
		_skill_slot_action_buttons.append(act_btn)

	# キーボード／パッド上下フォーカス遷移とキャラ選択バー接続
	var cur_member_btn: Button = _member_selector_buttons[clampi(_selected_member_idx, 0, _member_selector_buttons.size() - 1)] if not _member_selector_buttons.is_empty() else null
	var sidebar_btn: Button = _cmd_buttons.get(Section.SKILL_SLOT, null) as Button
	for i in range(_skill_slot_action_buttons.size()):
		var b := _skill_slot_action_buttons[i]
		if i > 0:
			b.focus_neighbor_top = b.get_path_to(_skill_slot_action_buttons[i - 1])
		elif cur_member_btn != null and is_instance_valid(cur_member_btn):
			b.focus_neighbor_top = b.get_path_to(cur_member_btn)
		else:
			b.focus_neighbor_top = b.get_path_to(b)
		if i + 1 < _skill_slot_action_buttons.size():
			b.focus_neighbor_bottom = b.get_path_to(_skill_slot_action_buttons[i + 1])
		else:
			b.focus_neighbor_bottom = b.get_path_to(b)
		if sidebar_btn != null and is_instance_valid(sidebar_btn) and sidebar_btn.visible and not sidebar_btn.disabled:
			b.focus_neighbor_left = b.get_path_to(sidebar_btn)
		else:
			b.focus_neighbor_left = b.get_path_to(b)
		b.focus_neighbor_right = b.get_path_to(b)

	if not _skill_slot_action_buttons.is_empty():
		_bind_member_selector_bottom_neighbor(_skill_slot_action_buttons[0])
		if _pending_skill_slot_focus_idx >= 0:
			var restore_idx := clampi(_pending_skill_slot_focus_idx, 0, _skill_slot_action_buttons.size() - 1)
			_pending_skill_slot_focus_idx = -1
			_focus_skill_slot_button(restore_idx)


# ============================================================================
# 極意強化画面
# ============================================================================

func _ensure_mastery_reset_dialog() -> ConfirmationDialog:
	if _mastery_reset_dialog == null:
		_mastery_reset_dialog = ConfirmationDialog.new()
		_mastery_reset_dialog.title = "極意強化の一括リセット"
		_mastery_reset_dialog.ok_button_text = "リセットする"
		_mastery_reset_dialog.cancel_button_text = "キャンセル"
		_mastery_reset_dialog.confirmed.connect(func() -> void:
			if _session == null:
				return
			var res := _session.reset_member_masteries(_selected_member_idx)
			if bool(res.get("ok", false)):
				AudioManager.play_system_ok()
			else:
				AudioManager.play_system_buzzer()
			_set_feedback(str(res.get("message", "")), not bool(res.get("ok", false)))
			_pending_mastery_focus_idx = 0
			_rebuild_section_content()
		)
		_mastery_reset_dialog.canceled.connect(func() -> void:
			if not _focus_mastery_button(0):
				_focus_member_selector_current()
		)
		add_child(_mastery_reset_dialog)
	return _mastery_reset_dialog


func _build_mastery_section() -> void:
	_mastery_action_buttons.clear()
	if _session == null or _session.party.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "パーティメンバーがいません。"
		_content_box.add_child(empty_lbl)
		return

	_build_member_selector_bar()
	_selected_member_idx = clampi(_selected_member_idx, 0, _session.party.size() - 1)
	var m := _session.party[_selected_member_idx]
	if m == null:
		return
	_session._sync_member_contexts(m)

	var max_cp := m.get_max_cp()
	var used_mastery_cp := m.get_used_mastery_cp()
	var used_slot_cp := m.get_used_skill_slot_cp()
	var rem_cp := m.get_remaining_cp()

	# ヘッダー情報バー＋一括リセットボタン
	var info_panel := PanelContainer.new()
	WindowSkinHelper.apply_window_style(info_panel, 10.0, 8.0, 10.0, 8.0)
	_content_box.add_child(info_panel)

	var info_hb := HBoxContainer.new()
	info_hb.add_theme_constant_override("separation", 14)
	info_panel.add_child(info_hb)

	var cp_lbl := Label.new()
	cp_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cp_lbl.text = "残りCP: %d / 最大CP: %d  [極意消費: %d / スロット消費: %d]" % [
		rem_cp, max_cp, used_mastery_cp, used_slot_cp
	]
	cp_lbl.add_theme_font_size_override("font_size", 15)
	cp_lbl.add_theme_color_override("font_color", Color(1.0, 0.45, 0.45) if rem_cp < 0 else Color(0.80, 0.94, 1.0))
	_apply_wrap_label(cp_lbl)
	info_hb.add_child(cp_lbl)

	var can_reset := not (used_mastery_cp <= 0 and m.get_mastery_levels_for_save().is_empty())
	var reset_btn := Button.new()
	reset_btn.name = "MasteryResetAllButton"
	reset_btn.text = "一括リセット"
	reset_btn.custom_minimum_size = Vector2(140, 36)
	reset_btn.focus_mode = Control.FOCUS_ALL
	reset_btn.set_meta(&"system_se_kind", "none")
	WindowSkinHelper.apply_runtime_button_style(reset_btn, false, not can_reset, 8.0, 4.0, 8.0, 4.0)
	reset_btn.pressed.connect(func() -> void:
		if not can_reset:
			AudioManager.play_system_buzzer()
			_set_feedback("リセット対象の極意強化割り振りはありません。", true)
			return
		AudioManager.play_system_ok()
		var dlg := _ensure_mastery_reset_dialog()
		dlg.dialog_text = "%s の極意強化への CP 割り振りをすべてリセットし、%d CP を返還しますか？\n※忘却されたスキル／パッシブはスキルスロットからも自動的に解除されます。" % [m.get_display_name(), used_mastery_cp]
		dlg.popup_centered()
	)
	reset_btn.focus_entered.connect(func() -> void:
		WindowSkinHelper.ensure_control_visible_in_scroll_safe(_content_scroll, info_panel, reset_btn, 6, 6, true)
	)
	info_hb.add_child(reset_btn)
	_mastery_action_buttons.append(reset_btn)

	if rem_cp < 0:
		var warn_lbl := Label.new()
		warn_lbl.text = "※残りCPがマイナスになっています。装備変更または「一括リセット」で調整してください。"
		warn_lbl.add_theme_color_override("font_color", Color(1.0, 0.48, 0.45))
		_apply_wrap_label(warn_lbl)
		_content_box.add_child(warn_lbl)

	var unlocked_ids: PackedStringArray = m.get_unlocked_mastery_ids()
	if _session.mastery_db == null or unlocked_ids.is_empty():
		var none_lbl := Label.new()
		none_lbl.text = "現在利用できる極意強化はありません。"
		_content_box.add_child(none_lbl)
	else:
		var list_vb := VBoxContainer.new()
		list_vb.add_theme_constant_override("separation", 8)
		_content_box.add_child(list_vb)

		for mid: String in unlocked_ids:
			var mdata: MasteryData = _session.mastery_db.get_mastery_by_id(mid)
			if mdata == null:
				continue
			var cur_lv := m.get_mastery_level(mid)
			var raw_lv := m.get_raw_mastery_level(mid)
			var max_lv := mdata.get_max_level()
			var cum_cp := mdata.get_cumulative_points_for_level(raw_lv)
			var check := _session.check_mastery_level_up(m, mid)
			var can_up := bool(check.get("ok", false))
			var next_cost := int(check.get("next_cost", 0))
			var reason_msg := str(check.get("message", ""))

			var card := PanelContainer.new()
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			WindowSkinHelper.apply_window_style(card, 12.0, 8.0, 12.0, 8.0)
			list_vb.add_child(card)

			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 12)
			card.add_child(row)

			var info_vb := VBoxContainer.new()
			info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info_vb.add_theme_constant_override("separation", 3)
			row.add_child(info_vb)

			var title_lbl := Label.new()
			title_lbl.text = "%s  Lv %d / %d  （累計消費CP: %d）" % [mdata.display_name, cur_lv, max_lv, cum_cp]
			title_lbl.add_theme_font_size_override("font_size", 16)
			title_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.65))
			_apply_wrap_label(title_lbl)
			info_vb.add_child(title_lbl)

			if not mdata.description.strip_edges().is_empty():
				var d_lbl := Label.new()
				d_lbl.text = mdata.description
				d_lbl.add_theme_font_size_override("font_size", 13)
				d_lbl.modulate = Color(0.84, 0.90, 0.98)
				_apply_wrap_label(d_lbl)
				info_vb.add_child(d_lbl)

			if raw_lv < max_lv:
				var next_entry := mdata.skill_learns[raw_lv] as MasterySkillLearnEntry
				var next_sk_name := "（スキル習得なし）"
				if next_entry != null and not next_entry.skill_id.is_empty():
					var sk := _session.get_item_data(next_entry.skill_id)
					if sk != null:
						var sk_kind := "パッシブ" if sk.action_type == BattleAction.ACTION_TYPE_PASSIVE else "スキル"
						next_sk_name = "%s [%s]" % [sk.display_name, sk_kind]
					else:
						next_sk_name = next_entry.skill_id
				var next_lbl := Label.new()
				next_lbl.text = "次Lv%d: 必要ポイント %d（累計 %d） / 習得: %s" % [
					raw_lv + 1, next_cost, mdata.get_cumulative_points_for_level(raw_lv + 1), next_sk_name
				]
				next_lbl.add_theme_font_size_override("font_size", 13)
				next_lbl.add_theme_color_override("font_color", Color(0.70, 0.92, 1.0))
				_apply_wrap_label(next_lbl)
				info_vb.add_child(next_lbl)
			else:
				var max_lbl := Label.new()
				max_lbl.text = "★最大レベル到達済み"
				max_lbl.add_theme_font_size_override("font_size", 13)
				max_lbl.add_theme_color_override("font_color", Color(0.65, 0.98, 0.75))
				info_vb.add_child(max_lbl)

			# 前提条件の達成状況
			if not mdata.required_masteries.is_empty():
				var req_parts := PackedStringArray()
				for req_raw in mdata.required_masteries:
					var req := req_raw as MasteryRequirementEntry
					if req == null or req.mastery_id.is_empty():
						continue
					var rname := _session.mastery_db.get_mastery_display_name(req.mastery_id)
					var rcur := m.get_mastery_level(req.mastery_id)
					var ok_mark := "達成" if rcur >= req.required_level else "未達"
					req_parts.push_back("%s Lv%d(%s:%d/%d)" % [rname, req.required_level, ok_mark, rcur, req.required_level])
				var req_lbl := Label.new()
				req_lbl.text = "前提条件: " + " / ".join(req_parts)
				req_lbl.add_theme_font_size_override("font_size", 12)
				req_lbl.add_theme_color_override("font_color", Color(0.68, 0.96, 0.74) if m.are_mastery_requirements_met(mid) else Color(1.0, 0.56, 0.56))
				_apply_wrap_label(req_lbl)
				info_vb.add_child(req_lbl)

			# 派生・自動解放予定の極意一覧
			if not mdata.unlock_masteries.is_empty():
				var unl_parts := PackedStringArray()
				for u_raw in mdata.unlock_masteries:
					var u := u_raw as MasteryUnlockEntry
					if u == null or u.mastery_id.is_empty():
						continue
					var uname := _session.mastery_db.get_mastery_display_name(u.mastery_id)
					var done_mark := "解放済" if cur_lv >= u.unlock_level else "Lv%dで解放" % u.unlock_level
					unl_parts.push_back("%s(%s)" % [uname, done_mark])
				var unl_lbl := Label.new()
				unl_lbl.text = "派生極意: " + " / ".join(unl_parts)
				unl_lbl.add_theme_font_size_override("font_size", 12)
				unl_lbl.modulate = Color(0.84, 0.88, 1.0)
				_apply_wrap_label(unl_lbl)
				info_vb.add_child(unl_lbl)

			if not can_up and cur_lv < max_lv and not reason_msg.is_empty():
				var r_lbl := Label.new()
				r_lbl.text = "※" + reason_msg
				r_lbl.add_theme_font_size_override("font_size", 12)
				r_lbl.add_theme_color_override("font_color", Color(1.0, 0.58, 0.55))
				_apply_wrap_label(r_lbl)
				info_vb.add_child(r_lbl)

			var up_btn := Button.new()
			up_btn.text = "強化する" if cur_lv < max_lv else "MAX"
			up_btn.custom_minimum_size = Vector2(120, 40)
			up_btn.focus_mode = Control.FOCUS_ALL
			up_btn.set_meta(&"system_se_kind", "none")
			WindowSkinHelper.apply_runtime_button_style(up_btn, can_up, not can_up, 8.0, 4.0, 8.0, 4.0)
			var btn_idx := _mastery_action_buttons.size()
			up_btn.pressed.connect(func() -> void:
				var res := _session.level_up_member_mastery(_selected_member_idx, mid)
				if bool(res.get("ok", false)):
					AudioManager.play_system_ok()
					_set_feedback(str(res.get("message", "")), false)
					_pending_mastery_focus_idx = btn_idx
					_rebuild_section_content()
				else:
					AudioManager.play_system_buzzer()
					_set_feedback(str(res.get("message", "")), true)
			)
			var scroll_card := card
			up_btn.focus_entered.connect(func() -> void:
				WindowSkinHelper.ensure_control_visible_in_scroll_safe(_content_scroll, scroll_card, up_btn, 6, 6, false)
			)
			row.add_child(up_btn)
			_mastery_action_buttons.append(up_btn)

	# キーボード／パッド上下フォーカス遷移とキャラ選択バー接続
	var cur_member_btn: Button = _member_selector_buttons[clampi(_selected_member_idx, 0, _member_selector_buttons.size() - 1)] if not _member_selector_buttons.is_empty() else null
	var sidebar_btn: Button = _cmd_buttons.get(Section.MASTERY, null) as Button
	for i in range(_mastery_action_buttons.size()):
		var b := _mastery_action_buttons[i]
		if i > 0:
			b.focus_neighbor_top = b.get_path_to(_mastery_action_buttons[i - 1])
		elif cur_member_btn != null and is_instance_valid(cur_member_btn):
			b.focus_neighbor_top = b.get_path_to(cur_member_btn)
		else:
			b.focus_neighbor_top = b.get_path_to(b)
		if i + 1 < _mastery_action_buttons.size():
			b.focus_neighbor_bottom = b.get_path_to(_mastery_action_buttons[i + 1])
		else:
			b.focus_neighbor_bottom = b.get_path_to(b)
		if sidebar_btn != null and is_instance_valid(sidebar_btn) and sidebar_btn.visible and not sidebar_btn.disabled:
			b.focus_neighbor_left = b.get_path_to(sidebar_btn)
		else:
			b.focus_neighbor_left = b.get_path_to(b)
		b.focus_neighbor_right = b.get_path_to(b)

	if not _mastery_action_buttons.is_empty():
		var first_target := _mastery_action_buttons[1] if _mastery_action_buttons.size() > 1 else _mastery_action_buttons[0]
		_bind_member_selector_bottom_neighbor(first_target)
		if _pending_mastery_focus_idx >= 0:
			var restore_idx := clampi(_pending_mastery_focus_idx, 0, _mastery_action_buttons.size() - 1)
			_pending_mastery_focus_idx = -1
			_focus_mastery_button(restore_idx)


# ============================================================================
# 職業（転職・職業ポイント制・職業経験値制・マルチクラス）
# ============================================================================

func _focus_job_button(idx: int) -> bool:
	if _job_action_buttons.is_empty():
		return false
	var target_idx := clampi(idx, 0, _job_action_buttons.size() - 1)
	var btn := _job_action_buttons[target_idx]
	if btn != null and is_instance_valid(btn) and btn.is_inside_tree() and btn.visible:
		btn.grab_focus()
		return true
	return false


func _ensure_job_reset_dialog() -> ConfirmationDialog:
	if _job_reset_dialog == null:
		_job_reset_dialog = ConfirmationDialog.new()
		_job_reset_dialog.title = "職業ポイントの一括初期化"
		_job_reset_dialog.ok_button_text = "初期化する"
		_job_reset_dialog.cancel_button_text = "キャンセル"
		_job_reset_dialog.confirmed.connect(func() -> void:
			if _session == null:
				return
			var res := _session.reset_member_job_points(_selected_member_idx)
			if bool(res.get("ok", false)):
				AudioManager.play_system_ok()
				_set_feedback(str(res.get("message", "")), false)
			else:
				AudioManager.play_system_buzzer()
				_set_feedback(str(res.get("message", "")), true)
			_pending_job_focus_idx = 0
			_rebuild_section_content()
		)
		_job_reset_dialog.canceled.connect(func() -> void:
			AudioManager.play_system_cancel()
			_focus_job_button(0)
		)
		add_child(_job_reset_dialog)
	return _job_reset_dialog


func _format_job_mode_label(mode: int) -> String:
	match mode:
		JobDatabase.JOB_SYSTEM_SYNC_ACTOR_LEVEL:
			return "主人公レベル同期制（シングル）"
		JobDatabase.JOB_SYSTEM_POINT:
			return "職業ポイント制（シングル）"
		JobDatabase.JOB_SYSTEM_EXP:
			return "職業経験値制（シングル）"
		JobDatabase.JOB_SYSTEM_POINT_MULTI:
			return "職業ポイント＋主人公レベル（マルチ）"
		_:
			return "無効"


func _build_job_section() -> void:
	_job_action_buttons.clear()
	if _session == null or _session.party.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "パーティメンバーがいません。"
		_content_box.add_child(empty_lbl)
		return
	if _session.system_db == null or int(_session.system_db.job_system_mode) == JobDatabase.JOB_SYSTEM_NONE:
		var off_lbl := Label.new()
		off_lbl.text = "現在、職業システムは無効です。"
		_content_box.add_child(off_lbl)
		return

	_build_member_selector_bar()
	_selected_member_idx = clampi(_selected_member_idx, 0, _session.party.size() - 1)
	var m := _session.party[_selected_member_idx]
	if m == null:
		return
	_session._sync_member_contexts(m)

	var mode := int(_session.system_db.job_system_mode)
	var is_point := (mode == JobDatabase.JOB_SYSTEM_POINT or mode == JobDatabase.JOB_SYSTEM_POINT_MULTI)
	var is_exp := (mode == JobDatabase.JOB_SYSTEM_EXP)
	var is_sync := (mode == JobDatabase.JOB_SYSTEM_SYNC_ACTOR_LEVEL)
	var is_multi := (mode == JobDatabase.JOB_SYSTEM_POINT_MULTI)

	# ヘッダー情報バー＋ポイント一括初期化ボタン
	var info_panel := PanelContainer.new()
	WindowSkinHelper.apply_window_style(info_panel, 10.0, 8.0, 10.0, 8.0)
	_content_box.add_child(info_panel)

	var info_hb := HBoxContainer.new()
	info_hb.add_theme_constant_override("separation", 12)
	info_panel.add_child(info_hb)

	var info_vb := VBoxContainer.new()
	info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_vb.add_theme_constant_override("separation", 2)
	info_hb.add_child(info_vb)

	var active_ids := m.get_active_job_ids()
	var active_names := PackedStringArray()
	for ajid: String in active_ids:
		if _session.job_db != null:
			active_names.push_back(_session.job_db.get_job_display_name(ajid))
		else:
			active_names.push_back(ajid)

	var mode_lbl := Label.new()
	mode_lbl.text = "方式: %s  /  所属職業: %s" % [
		_format_job_mode_label(mode),
		"・".join(active_names) if not active_names.is_empty() else "なし"
	]
	mode_lbl.add_theme_font_size_override("font_size", 15)
	mode_lbl.add_theme_color_override("font_color", Color(0.82, 0.94, 1.0))
	_apply_wrap_label(mode_lbl)
	info_vb.add_child(mode_lbl)

	if is_point:
		var pt_lbl := Label.new()
		var max_alloc := int(_session.system_db.job_point_max_allocated_jobs)
		var alloc_cnt := m.get_allocated_job_count()
		var alloc_txt := ("%d / %d職" % [alloc_cnt, max_alloc]) if max_alloc > 0 else ("%d職" % alloc_cnt)
		pt_lbl.text = "残り職業ポイント: %d  /  割振済合計: %d  /  割振職業数: %s" % [
			m.get_job_points(), m.get_used_job_points(), alloc_txt
		]
		pt_lbl.add_theme_font_size_override("font_size", 14)
		pt_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.68))
		_apply_wrap_label(pt_lbl)
		info_vb.add_child(pt_lbl)

		var can_reset := (m.get_used_job_points() > 0 or m.get_allocated_job_count() > 0)
		var reset_btn := Button.new()
		reset_btn.name = "JobResetAllButton"
		reset_btn.text = "一括初期化"
		reset_btn.custom_minimum_size = Vector2(130, 36)
		reset_btn.focus_mode = Control.FOCUS_ALL
		reset_btn.set_meta(&"system_se_kind", "none")
		WindowSkinHelper.apply_runtime_button_style(reset_btn, false, not can_reset, 8.0, 4.0, 8.0, 4.0)
		reset_btn.pressed.connect(func() -> void:
			if not can_reset:
				AudioManager.play_system_buzzer()
				_set_feedback("初期化する職業ポイント割り振りはありません。", true)
				return
			AudioManager.play_system_ok()
			var dlg := _ensure_job_reset_dialog()
			dlg.dialog_text = "%s の職業ポイント割り振りをすべて初期化し、%d pt を返還しますか？\n※前提条件を満たさなくなった所属職業・習得スキル・スキルスロットは自動的に解除されます。" % [m.get_display_name(), m.get_used_job_points()]
			dlg.popup_centered()
		)
		reset_btn.focus_entered.connect(func() -> void:
			WindowSkinHelper.ensure_control_visible_in_scroll_safe(_content_scroll, info_panel, reset_btn, 6, 6, true)
		)
		info_hb.add_child(reset_btn)
		_job_action_buttons.append(reset_btn)

	# 職業ポイント制タグフィルタ（システム設定に登録がある場合）
	var tag_filters: PackedStringArray = _session.system_db.job_point_tag_filters
	if is_point and not tag_filters.is_empty():
		var flt_bar := HFlowContainer.new()
		flt_bar.add_theme_constant_override("h_separation", 6)
		flt_bar.add_theme_constant_override("v_separation", 6)
		_content_box.add_child(flt_bar)

		var all_opts: Array[String] = [""]
		for t: String in tag_filters:
			var ts := t.strip_edges()
			if not ts.is_empty() and not all_opts.has(ts):
				all_opts.append(ts)
		if not all_opts.has(_job_selected_tag_filter):
			_job_selected_tag_filter = ""

		for t_opt in all_opts:
			var t_btn := Button.new()
			t_btn.text = "すべて" if t_opt.is_empty() else t_opt
			t_btn.custom_minimum_size = Vector2(72, 30)
			t_btn.focus_mode = Control.FOCUS_ALL
			var is_sel := (_job_selected_tag_filter == t_opt)
			WindowSkinHelper.apply_runtime_button_style(t_btn, is_sel, false, 8.0, 3.0, 8.0, 3.0)
			var chosen_tag := t_opt
			var btn_idx := _job_action_buttons.size()
			t_btn.pressed.connect(func() -> void:
				_job_selected_tag_filter = chosen_tag
				AudioManager.play_system_ok()
				_pending_job_focus_idx = btn_idx
				_rebuild_section_content()
			)
			flt_bar.add_child(t_btn)
			_job_action_buttons.append(t_btn)

	# 職業一覧カード
	if _session.job_db == null or _session.job_db.jobs.is_empty():
		var none_lbl := Label.new()
		none_lbl.text = "職業DBに職業が登録されていません。"
		_content_box.add_child(none_lbl)
	else:
		var list_vb := VBoxContainer.new()
		list_vb.add_theme_constant_override("separation", 8)
		_content_box.add_child(list_vb)

		var shown_count := 0
		for j_raw in _session.job_db.jobs:
			var j := j_raw as JobData
			if j == null or j.job_id.is_empty():
				continue
			if is_point and not _job_selected_tag_filter.is_empty() and j.class_tag.strip_edges() != _job_selected_tag_filter:
				continue
			shown_count += 1

			var jid := j.job_id
			var is_active := m.is_job_active(jid)
			var cur_lv := m.get_job_level(jid)
			var raw_lv := m.get_raw_job_level(jid)
			var lv_cap := m.get_job_level_cap_for_job(jid)
			var is_locked := m.is_job_locked(jid)
			var chg_check := m.check_job_change(jid, false)
			var can_change := bool(chg_check.get("ok", false))
			var chg_reason := str(chg_check.get("message", ""))

			var card := PanelContainer.new()
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			WindowSkinHelper.apply_window_style(card, 12.0, 8.0, 12.0, 8.0)
			list_vb.add_child(card)

			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)
			card.add_child(row)

			var info_c := VBoxContainer.new()
			info_c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info_c.add_theme_constant_override("separation", 3)
			row.add_child(info_c)

			var tag_txt := (" [%s]" % j.class_tag) if not j.class_tag.is_empty() else ""
			var state_txt := "【所属中】" if is_active else ("【割振専用】" if j.allocation_only else "")
			var lv_txt := ("同期Lv %d" % cur_lv) if is_sync else ("Lv %d / %d" % [cur_lv, lv_cap])
			var title_lbl := Label.new()
			title_lbl.text = "%s%s  %s  %s" % [j.display_name, tag_txt, lv_txt, state_txt]
			title_lbl.add_theme_font_size_override("font_size", 16)
			title_lbl.add_theme_color_override("font_color", Color(0.62, 0.98, 0.72) if is_active else Color(1.0, 0.92, 0.65))
			_apply_wrap_label(title_lbl)
			info_c.add_child(title_lbl)

			if not j.description.strip_edges().is_empty():
				var d_lbl := Label.new()
				d_lbl.text = j.description
				d_lbl.add_theme_font_size_override("font_size", 13)
				d_lbl.modulate = Color(0.84, 0.90, 0.98)
				_apply_wrap_label(d_lbl)
				info_c.add_child(d_lbl)

			if is_exp:
				var exp_cur := m.get_job_exp(jid)
				var next_req := j.get_required_exp_for_next_level(cur_lv)
				var exp_lbl := Label.new()
				if cur_lv >= lv_cap:
					exp_lbl.text = "経験値: MAX（累計 %d）" % exp_cur
				else:
					exp_lbl.text = "現在EXP: %d / 次Lv必要: %d" % [exp_cur, next_req]
				exp_lbl.add_theme_font_size_override("font_size", 12)
				exp_lbl.add_theme_color_override("font_color", Color(0.70, 0.92, 1.0))
				info_c.add_child(exp_lbl)
			elif is_point:
				var pt_check := m.check_job_point_allocate(jid)
				var next_cost := int(pt_check.get("cost", j.get_required_exp_for_next_level(raw_lv)))
				var cost_lbl := Label.new()
				cost_lbl.text = "次Lv%d必要ポイント: %d" % [raw_lv + 1, next_cost] if raw_lv < lv_cap else "★上限Lv到達"
				cost_lbl.add_theme_font_size_override("font_size", 12)
				cost_lbl.add_theme_color_override("font_color", Color(0.70, 0.92, 1.0))
				info_c.add_child(cost_lbl)
				if not bool(pt_check.get("ok", false)) and raw_lv < lv_cap:
					var pr_lbl := Label.new()
					pr_lbl.text = "※" + str(pt_check.get("message", ""))
					pr_lbl.add_theme_font_size_override("font_size", 12)
					pr_lbl.add_theme_color_override("font_color", Color(1.0, 0.58, 0.55))
					_apply_wrap_label(pr_lbl)
					info_c.add_child(pr_lbl)

			if is_locked:
				var lk_lbl := Label.new()
				lk_lbl.text = "※この職業はロックされています（Lv操作・所属変更不可）"
				lk_lbl.add_theme_font_size_override("font_size", 12)
				lk_lbl.add_theme_color_override("font_color", Color(1.0, 0.50, 0.45))
				_apply_wrap_label(lk_lbl)
				info_c.add_child(lk_lbl)
			elif not is_multi and not is_active and not j.allocation_only and not can_change and not chg_reason.is_empty():
				var cr_lbl := Label.new()
				cr_lbl.text = "※" + chg_reason
				cr_lbl.add_theme_font_size_override("font_size", 12)
				cr_lbl.add_theme_color_override("font_color", Color(1.0, 0.58, 0.55))
				_apply_wrap_label(cr_lbl)
				info_c.add_child(cr_lbl)

			var btn_vb := VBoxContainer.new()
			btn_vb.add_theme_constant_override("separation", 4)
			row.add_child(btn_vb)

			var scroll_card := card

			if is_point:
				var lv_hb := HBoxContainer.new()
				lv_hb.add_theme_constant_override("separation", 4)
				btn_vb.add_child(lv_hb)

				var pt_ok := bool(m.check_job_point_allocate(jid).get("ok", false))
				var plus_btn := Button.new()
				plus_btn.text = "Lv+"
				plus_btn.custom_minimum_size = Vector2(60, 34)
				plus_btn.focus_mode = Control.FOCUS_ALL
				plus_btn.set_meta(&"system_se_kind", "none")
				WindowSkinHelper.apply_runtime_button_style(plus_btn, pt_ok, not pt_ok, 6.0, 3.0, 6.0, 3.0)
				var plus_idx := _job_action_buttons.size()
				plus_btn.pressed.connect(func() -> void:
					var res := _session.allocate_member_job_point(_selected_member_idx, jid)
					if bool(res.get("ok", false)):
						AudioManager.play_system_ok()
						_set_feedback(str(res.get("message", "")), false)
						_pending_job_focus_idx = plus_idx
						_rebuild_section_content()
					else:
						AudioManager.play_system_buzzer()
						_set_feedback(str(res.get("message", "")), true)
				)
				plus_btn.focus_entered.connect(func() -> void:
					WindowSkinHelper.ensure_control_visible_in_scroll_safe(_content_scroll, scroll_card, plus_btn, 6, 6, false)
				)
				lv_hb.add_child(plus_btn)
				_job_action_buttons.append(plus_btn)

				var can_minus := (not is_locked and raw_lv > 0)
				var minus_btn := Button.new()
				minus_btn.text = "Lv-"
				minus_btn.custom_minimum_size = Vector2(60, 34)
				minus_btn.focus_mode = Control.FOCUS_ALL
				minus_btn.set_meta(&"system_se_kind", "none")
				WindowSkinHelper.apply_runtime_button_style(minus_btn, false, not can_minus, 6.0, 3.0, 6.0, 3.0)
				var minus_idx := _job_action_buttons.size()
				minus_btn.pressed.connect(func() -> void:
					var res := _session.deallocate_member_job_point(_selected_member_idx, jid)
					if bool(res.get("ok", false)):
						AudioManager.play_system_ok()
						_set_feedback(str(res.get("message", "")), false)
						_pending_job_focus_idx = minus_idx
						_rebuild_section_content()
					else:
						AudioManager.play_system_buzzer()
						_set_feedback(str(res.get("message", "")), true)
				)
				minus_btn.focus_entered.connect(func() -> void:
					WindowSkinHelper.ensure_control_visible_in_scroll_safe(_content_scroll, scroll_card, minus_btn, 6, 6, false)
				)
				lv_hb.add_child(minus_btn)
				_job_action_buttons.append(minus_btn)

			if not j.allocation_only and not is_multi:
				var act_btn := Button.new()
				act_btn.custom_minimum_size = Vector2(124, 34)
				act_btn.focus_mode = Control.FOCUS_ALL
				act_btn.set_meta(&"system_se_kind", "none")
				if is_active:
					act_btn.text = "解除する" if is_multi else "所属中"
					var can_un := is_multi and not is_locked
					WindowSkinHelper.apply_runtime_button_style(act_btn, true, not can_un, 6.0, 3.0, 6.0, 3.0)
				else:
					act_btn.text = "所属する" if is_multi else "転職する"
					WindowSkinHelper.apply_runtime_button_style(act_btn, can_change, not can_change, 6.0, 3.0, 6.0, 3.0)
				var act_idx := _job_action_buttons.size()
				act_btn.pressed.connect(func() -> void:
					var res := _session.toggle_member_job_active(_selected_member_idx, jid)
					if bool(res.get("ok", false)):
						AudioManager.play_system_ok()
						_set_feedback(str(res.get("message", "")), false)
						_pending_job_focus_idx = act_idx
						_rebuild_section_content()
					else:
						AudioManager.play_system_buzzer()
						_set_feedback(str(res.get("message", "")), true)
				)
				act_btn.focus_entered.connect(func() -> void:
					WindowSkinHelper.ensure_control_visible_in_scroll_safe(_content_scroll, scroll_card, act_btn, 6, 6, false)
				)
				btn_vb.add_child(act_btn)
				_job_action_buttons.append(act_btn)

		if shown_count == 0:
			var no_match_lbl := Label.new()
			no_match_lbl.text = "選択したタグに一致する職業はありません。"
			_content_box.add_child(no_match_lbl)

	# キーボード／パッド上下フォーカス遷移とキャラ選択バー接続
	var cur_member_btn: Button = _member_selector_buttons[clampi(_selected_member_idx, 0, _member_selector_buttons.size() - 1)] if not _member_selector_buttons.is_empty() else null
	var sidebar_btn: Button = _cmd_buttons.get(Section.JOB, null) as Button
	for i in range(_job_action_buttons.size()):
		var b := _job_action_buttons[i]
		if i > 0:
			b.focus_neighbor_top = b.get_path_to(_job_action_buttons[i - 1])
		elif cur_member_btn != null and is_instance_valid(cur_member_btn):
			b.focus_neighbor_top = b.get_path_to(cur_member_btn)
		else:
			b.focus_neighbor_top = b.get_path_to(b)
		if i + 1 < _job_action_buttons.size():
			b.focus_neighbor_bottom = b.get_path_to(_job_action_buttons[i + 1])
		else:
			b.focus_neighbor_bottom = b.get_path_to(b)
		if sidebar_btn != null and is_instance_valid(sidebar_btn) and sidebar_btn.visible and not sidebar_btn.disabled:
			b.focus_neighbor_left = b.get_path_to(sidebar_btn)
		else:
			b.focus_neighbor_left = b.get_path_to(b)
		b.focus_neighbor_right = b.get_path_to(b)

	if not _job_action_buttons.is_empty():
		_bind_member_selector_bottom_neighbor(_job_action_buttons[0])
		if _pending_job_focus_idx >= 0:
			var restore_idx := clampi(_pending_job_focus_idx, 0, _job_action_buttons.size() - 1)
			_pending_job_focus_idx = -1
			_focus_job_button(restore_idx)
