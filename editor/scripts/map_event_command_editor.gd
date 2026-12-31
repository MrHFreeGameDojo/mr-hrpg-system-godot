extends AcceptDialog
class_name MapEventCommandEditor

const _ScreenTransitionHelper := preload("res://core/scripts/common/screen_transition_helper.gd")
const _DisplayWindowHelper := preload("res://core/scripts/common/display_window_helper.gd")
const _EditorUiThemeHelper := preload("res://editor/scripts/editor_ui_theme_helper.gd")
const _EditorTouchAndKeyboardHelper := preload("res://editor/scripts/editor_touch_and_keyboard_helper.gd")

## マップイベントおよびゲーム開始時イベント用のイベントコマンド編集ダイアログ。
## 条件分岐・ループ・選択肢分岐・バトル分岐等のネスト構造を同一リスト内で
## ツクール・ウディタ形式のインデント付きツリーとして展開表示し、
## 既存ネスト配列データ構造と完全互換のまま追加・編集・削除・並び替えを行える。

signal commands_modified()

var _event_data: MapEventData = null
var _is_game_start_event: bool = false
var _battler_db: BattlerDatabase = null
var _skill_db: SkillDatabase = null
var _equipment_db: EquipmentDatabase = null
var _equipment_slot_db: EquipmentSlotDatabase = null
var _status_db: StatusEffectDatabase = null
var _condition_db: ConditionDatabase = null
var _enemy_troop_db: EnemyTroopDatabase = null
var _battle_difficulty_db: BattleDifficultyDatabase = null
var _face_graphic_db: FaceGraphicDatabase = null
var _battle_background_db: BattleBackgroundDatabase = null
var _common_event_db: CommonEventDatabase = null
var _job_db: JobDatabase = null
var _mastery_db: MasteryDatabase = null
var _location_db: LocationDatabase = null
var _flag_name_db: FlagNameDatabase = null
var _int_var_name_db: IntVarNameDatabase = null
var _float_var_name_db: FloatVarNameDatabase = null
var _string_var_name_db: StringVarNameDatabase = null
var _staff_roll_db: StaffRollDatabase = null
var _system_db: GameSystemDatabase = null
var _bgm_db: AudioDatabase = null
var _bgs_db: AudioDatabase = null
var _me_db: AudioDatabase = null
var _se_db: AudioDatabase = null
var _current_map_id: String = ""
var _current_map_data: MapData = null
var _current_tileset_data: MapTilesetData = null
var _tileset_db: TilesetDatabase = null
var _animation_set_db: AnimationSetDatabase = null

# 編集中のルートコマンド配列（既存ネスト配列をそのまま参照・直接編集する）
var _root_commands: Array = []
var _root_title: String = ""
# 後方互換用（常にルート1要素を保持）
var _scope_stack: Array[Dictionary] = []
# ネスト展開された表示行リスト: 各要素 { "kind", "depth", "parent_list", "index_in_list", "cmd", "owner_cmd", ... }
var _display_rows: Array[Dictionary] = []
var _selected_idx: int = -1
var _move_route_selected_idx: int = -1
var _move_route_owner_cmd: Dictionary = {}
var _is_rebuilding: bool = false

var _breadcrumb_label: Label = null
var _up_level_btn: Button = null
var _cmd_list: ItemList = null
var _add_type_opt: OptionButton = null
var _insert_before_btn: Button = null
var _add_btn: Button = null
var _up_btn: Button = null
var _down_btn: Button = null
var _dup_btn: Button = null
var _del_btn: Button = null
var _detail_box: VBoxContainer = null
var _map_pos_picker: MapPositionPickerDialog = null
var _charachip_picker_dialog: CharachipPickerDialog = null


func _init() -> void:
	title = "イベントコマンド編集"
	ok_button_text = "閉じる"
	min_size = Vector2(820, 540)


func _ready() -> void:
	_EditorUiThemeHelper.apply_editor_theme(self)
	_build_ui()
	_EditorTouchAndKeyboardHelper.attach_to(self)


func _load_editor_databases(overrides: Dictionary = {}) -> void:
	_battler_db = (overrides["battler_db"] as BattlerDatabase) if overrides.has("battler_db") else (DatabaseStorage.load_database(DatabaseStorage.BATTLER_DB_FILE) as BattlerDatabase)
	_skill_db = (overrides["skill_db"] as SkillDatabase) if overrides.has("skill_db") else (DatabaseStorage.load_database(DatabaseStorage.SKILL_DB_FILE) as SkillDatabase)
	_equipment_db = (overrides["equipment_db"] as EquipmentDatabase) if overrides.has("equipment_db") else (DatabaseStorage.load_database(DatabaseStorage.EQUIPMENT_DB_FILE) as EquipmentDatabase)
	_equipment_slot_db = (overrides["equipment_slot_db"] as EquipmentSlotDatabase) if overrides.has("equipment_slot_db") else (DatabaseStorage.load_database(DatabaseStorage.EQUIPMENT_SLOT_DB_FILE) as EquipmentSlotDatabase)
	_status_db = (overrides["status_db"] as StatusEffectDatabase) if overrides.has("status_db") else (DatabaseStorage.load_database(DatabaseStorage.STATUS_DB_FILE) as StatusEffectDatabase)
	_condition_db = (overrides["condition_db"] as ConditionDatabase) if overrides.has("condition_db") else (DatabaseStorage.load_database(DatabaseStorage.CONDITION_DB_FILE) as ConditionDatabase)
	_enemy_troop_db = (overrides["enemy_troop_db"] as EnemyTroopDatabase) if overrides.has("enemy_troop_db") else (DatabaseStorage.load_database(DatabaseStorage.ENEMY_TROOP_DB_FILE) as EnemyTroopDatabase)
	_battle_difficulty_db = (overrides["battle_difficulty_db"] as BattleDifficultyDatabase) if overrides.has("battle_difficulty_db") else (DatabaseStorage.load_database(DatabaseStorage.BATTLE_DIFFICULTY_DB_FILE) as BattleDifficultyDatabase)
	_face_graphic_db = (overrides["face_graphic_db"] as FaceGraphicDatabase) if overrides.has("face_graphic_db") else DatabaseStorage.load_face_graphic_database()
	_battle_background_db = (overrides["battle_background_db"] as BattleBackgroundDatabase) if overrides.has("battle_background_db") else DatabaseStorage.load_battle_background_database()
	_common_event_db = (overrides["common_event_db"] as CommonEventDatabase) if overrides.has("common_event_db") else DatabaseStorage.load_common_event_database()
	_job_db = (overrides["job_db"] as JobDatabase) if overrides.has("job_db") else DatabaseStorage.load_job_database()
	_mastery_db = (overrides["mastery_db"] as MasteryDatabase) if overrides.has("mastery_db") else DatabaseStorage.load_mastery_database()
	_location_db = (overrides["location_db"] as LocationDatabase) if overrides.has("location_db") else DatabaseStorage.load_location_database()
	_flag_name_db = (overrides["flag_name_db"] as FlagNameDatabase) if overrides.has("flag_name_db") else (DatabaseStorage.load_database(DatabaseStorage.FLAG_NAME_DB_FILE) as FlagNameDatabase)
	_int_var_name_db = (overrides["int_var_name_db"] as IntVarNameDatabase) if overrides.has("int_var_name_db") else (DatabaseStorage.load_database(DatabaseStorage.INT_VAR_NAME_DB_FILE) as IntVarNameDatabase)
	_float_var_name_db = (overrides["float_var_name_db"] as FloatVarNameDatabase) if overrides.has("float_var_name_db") else (DatabaseStorage.load_database(DatabaseStorage.FLOAT_VAR_NAME_DB_FILE) as FloatVarNameDatabase)
	_string_var_name_db = (overrides["string_var_name_db"] as StringVarNameDatabase) if overrides.has("string_var_name_db") else (DatabaseStorage.load_database(DatabaseStorage.STRING_VAR_NAME_DB_FILE) as StringVarNameDatabase)
	_staff_roll_db = (overrides["staff_roll_db"] as StaffRollDatabase) if overrides.has("staff_roll_db") else DatabaseStorage.load_staff_roll_database()
	_system_db = (overrides["system_db"] as GameSystemDatabase) if overrides.has("system_db") else (DatabaseStorage.load_database(DatabaseStorage.SYSTEM_DB_FILE) as GameSystemDatabase)
	_bgm_db = (overrides["bgm_db"] as AudioDatabase) if overrides.has("bgm_db") else DatabaseStorage.load_audio_database(DatabaseStorage.AUDIO_CATEGORY_BGM)
	_bgs_db = (overrides["bgs_db"] as AudioDatabase) if overrides.has("bgs_db") else DatabaseStorage.load_audio_database(DatabaseStorage.AUDIO_CATEGORY_BGS)
	_me_db = (overrides["me_db"] as AudioDatabase) if overrides.has("me_db") else DatabaseStorage.load_audio_database(DatabaseStorage.AUDIO_CATEGORY_ME)
	_se_db = (overrides["se_db"] as AudioDatabase) if overrides.has("se_db") else DatabaseStorage.load_audio_database(DatabaseStorage.AUDIO_CATEGORY_SE)
	_current_map_id = str(overrides.get("current_map_id", "")).strip_edges()
	_current_map_data = overrides.get("current_map_data", null) as MapData
	_current_tileset_data = overrides.get("current_tileset_data", null) as MapTilesetData
	_tileset_db = (overrides["tileset_db"] as TilesetDatabase) if overrides.has("tileset_db") else DatabaseStorage.load_tileset_database()
	_animation_set_db = (overrides["animation_set_db"] as AnimationSetDatabase) if overrides.has("animation_set_db") else (DatabaseStorage.load_database(DatabaseStorage.ANIMATION_SET_DB_FILE) as AnimationSetDatabase)


func _get_db_context() -> Dictionary:
	return {
		"battler_db": _battler_db,
		"skill_db": _skill_db,
		"equipment_db": _equipment_db,
		"equipment_slot_db": _equipment_slot_db,
		"status_db": _status_db,
		"condition_db": _condition_db,
		"enemy_troop_db": _enemy_troop_db,
		"battle_difficulty_db": _battle_difficulty_db,
		"face_graphic_db": _face_graphic_db,
		"battle_background_db": _battle_background_db,
		"common_event_db": _common_event_db,
		"job_db": _job_db,
		"mastery_db": _mastery_db,
		"location_db": _location_db,
		"flag_name_db": _flag_name_db,
		"int_var_name_db": _int_var_name_db,
		"float_var_name_db": _float_var_name_db,
		"string_var_name_db": _string_var_name_db,
		"staff_roll_db": _staff_roll_db,
		"bgm_db": _bgm_db,
		"bgs_db": _bgs_db,
		"me_db": _me_db,
		"se_db": _se_db,
		"tileset_db": _tileset_db,
		"animation_set_db": _animation_set_db,
	}


func open_for_event(ev: MapEventData) -> void:
	_event_data = ev
	_is_game_start_event = false
	_load_editor_databases()

	_scope_stack.clear()
	if _event_data != null:
		title = "イベントコマンド編集 — %s (%s)" % [_event_data.event_name, _event_data.event_id]
		_root_title = "ルート (%s)" % _event_data.event_name
		_root_commands = _event_data.commands
		_scope_stack.append({
			"label": _root_title,
			"list": _root_commands,
		})
	else:
		_root_title = "ルート"
		_root_commands = []
	_selected_idx = 0
	_refresh_all()
	_DisplayWindowHelper.popup_dialog_responsive(self, 0.88, Vector2i(860, 560))


## 任意のコマンド配列（ゲーム開始時自動実行イベント等）を直接編集するエントリポイント
func open_for_command_list(
		root_title: String,
		command_list: Array,
		is_game_start_event: bool = false,
		db_overrides: Dictionary = {}) -> void:
	_event_data = null
	_is_game_start_event = is_game_start_event
	_load_editor_databases(db_overrides)

	_scope_stack.clear()
	title = "イベントコマンド編集 — %s" % root_title
	_root_title = root_title
	_root_commands = command_list
	_scope_stack.append({
		"label": root_title,
		"list": _root_commands,
	})
	_selected_idx = 0
	_refresh_all()
	_DisplayWindowHelper.popup_dialog_responsive(self, 0.88, Vector2i(860, 560))


func _get_current_list() -> Array:
	var row := _get_selected_row()
	if not row.is_empty():
		var plist = row.get("parent_list", null)
		if typeof(plist) == TYPE_ARRAY:
			return plist
	return _root_commands


func _get_selected_row() -> Dictionary:
	if _selected_idx >= 0 and _selected_idx < _display_rows.size():
		return _display_rows[_selected_idx]
	return {}


## 分岐先ボタンから呼ばれた際に、別画面へ移動せず同一リスト内の該当ブロックへ選択移動する
func _enter_sub_list(_label: String, target_list: Array) -> void:
	_focus_sub_list(target_list)


func _focus_sub_list(target_list: Array) -> void:
	var target_row_idx := -1
	for i in range(_display_rows.size()):
		var row: Dictionary = _display_rows[i]
		var plist = row.get("parent_list", null)
		if typeof(plist) == TYPE_ARRAY and is_same(plist, target_list):
			var kind := str(row.get("kind", ""))
			if kind == "command" or kind == "placeholder":
				target_row_idx = i
				break
			if target_row_idx < 0 and kind == "branch_header":
				target_row_idx = i
	if target_row_idx >= 0:
		_selected_idx = target_row_idx
		if _cmd_list != null:
			_cmd_list.select(_selected_idx)
			_cmd_list.ensure_current_is_visible()
		_refresh_nav()
		_update_op_buttons_state()
		_rebuild_detail()


func _leave_sub_list() -> void:
	# 同一リスト表示のため、親ブロックコマンドへカーソルを戻す
	var row := _get_selected_row()
	if row.is_empty():
		return
	var owner_cmd = row.get("owner_cmd", null)
	if typeof(owner_cmd) == TYPE_DICTIONARY and not (owner_cmd as Dictionary).is_empty():
		var parent_idx := _find_command_row_index(owner_cmd as Dictionary)
		if parent_idx >= 0:
			_selected_idx = parent_idx
			if _cmd_list != null:
				_cmd_list.select(_selected_idx)
				_cmd_list.ensure_current_is_visible()
			_refresh_nav()
			_update_op_buttons_state()
			_rebuild_detail()


func _mark_changed() -> void:
	commands_modified.emit()


func _build_ui() -> void:
	var root := VBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 8)
	add_child(root)

	# 選択位置・階層ガイドバー
	var nav_row := HBoxContainer.new()
	nav_row.add_theme_constant_override("separation", 8)
	root.add_child(nav_row)

	_up_level_btn = Button.new()
	_up_level_btn.text = "↑ 親ブロックへ"
	_up_level_btn.tooltip_text = "現在選択している行の親ブロックコマンド（条件分岐・ループ・選択肢等）へカーソルを移動します"
	_up_level_btn.pressed.connect(_leave_sub_list)
	nav_row.add_child(_up_level_btn)

	_breadcrumb_label = Label.new()
	_breadcrumb_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_breadcrumb_label.clip_text = true
	_breadcrumb_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_breadcrumb_label.add_theme_color_override("font_color", Color(0.72, 0.90, 1.0))
	nav_row.add_child(_breadcrumb_label)

	# メイン2ペイン
	var split := HSplitContainer.new()
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.split_offset = 460
	root.add_child(split)

	# 左ペイン: ネスト展開コマンド一覧＋操作ボタン
	var left_vb := VBoxContainer.new()
	left_vb.custom_minimum_size = Vector2(320, 0)
	left_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_vb.add_theme_constant_override("separation", 6)
	split.add_child(left_vb)

	_cmd_list = ItemList.new()
	_cmd_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cmd_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cmd_list.same_column_width = false
	_cmd_list.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_cmd_list.item_selected.connect(func(idx: int) -> void:
		_selected_idx = idx
		_refresh_nav()
		_update_op_buttons_state()
		_rebuild_detail()
	)
	_cmd_list.gui_input.connect(_on_cmd_list_gui_input)
	left_vb.add_child(_cmd_list)

	var add_row := HBoxContainer.new()
	add_row.add_theme_constant_override("separation", 6)
	left_vb.add_child(add_row)

	_add_type_opt = OptionButton.new()
	_add_type_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_add_type_opt.clip_text = true
	for i in range(MapEventCommand.COMMAND_TYPE_LIST.size()):
		var entry := MapEventCommand.COMMAND_TYPE_LIST[i]
		_add_type_opt.add_item(str(entry["label"]), i)
	add_row.add_child(_add_type_opt)

	_insert_before_btn = Button.new()
	_insert_before_btn.text = "+ 前に挿入"
	_insert_before_btn.tooltip_text = "選択行の直前（または選択中ブロック内）にコマンドを挿入します"
	_insert_before_btn.pressed.connect(func() -> void: _on_add_command(true))
	add_row.add_child(_insert_before_btn)

	_add_btn = Button.new()
	_add_btn.text = "+ 追加"
	_add_btn.tooltip_text = "選択行の直後（◆行・分岐見出し選択時はその分岐内）にコマンドを追加します"
	_add_btn.pressed.connect(func() -> void: _on_add_command(false))
	add_row.add_child(_add_btn)

	var ops_row := HBoxContainer.new()
	ops_row.add_theme_constant_override("separation", 6)
	left_vb.add_child(ops_row)

	_up_btn = Button.new()
	_up_btn.text = "▲ 上へ"
	_up_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_up_btn.pressed.connect(func() -> void: _move_command(-1))
	ops_row.add_child(_up_btn)

	_down_btn = Button.new()
	_down_btn.text = "▼ 下へ"
	_down_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_down_btn.pressed.connect(func() -> void: _move_command(1))
	ops_row.add_child(_down_btn)

	_dup_btn = Button.new()
	_dup_btn.text = "複製"
	_dup_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dup_btn.pressed.connect(_on_dup_command)
	ops_row.add_child(_dup_btn)

	_del_btn = Button.new()
	_del_btn.text = "削除"
	_del_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_del_btn.pressed.connect(_on_del_command)
	ops_row.add_child(_del_btn)

	# 右ペイン: コマンド詳細エディター
	var right_panel := PanelContainer.new()
	right_panel.custom_minimum_size = Vector2(320, 0)
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(right_panel)

	var rpad := MarginContainer.new()
	rpad.add_theme_constant_override("margin_left", 12)
	rpad.add_theme_constant_override("margin_top", 10)
	rpad.add_theme_constant_override("margin_right", 12)
	rpad.add_theme_constant_override("margin_bottom", 10)
	right_panel.add_child(rpad)

	var rscroll := ScrollContainer.new()
	rscroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rpad.add_child(rscroll)

	_detail_box = VBoxContainer.new()
	_detail_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_box.add_theme_constant_override("separation", 8)
	rscroll.add_child(_detail_box)

	_map_pos_picker = MapPositionPickerDialog.new()
	add_child(_map_pos_picker)


func _on_cmd_list_gui_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var kev := event as InputEventKey
		if kev.keycode == KEY_DELETE:
			_on_del_command()
			_cmd_list.accept_event()
		elif kev.ctrl_pressed and kev.keycode == KEY_D:
			_on_dup_command()
			_cmd_list.accept_event()
		elif kev.alt_pressed and kev.keycode == KEY_UP:
			_move_command(-1)
			_cmd_list.accept_event()
		elif kev.alt_pressed and kev.keycode == KEY_DOWN:
			_move_command(1)
			_cmd_list.accept_event()


func _refresh_all() -> void:
	_refresh_list()
	_refresh_nav()
	_update_op_buttons_state()
	_rebuild_detail()


func _make_indent(depth: int) -> String:
	if depth <= 0:
		return ""
	var s := ""
	for _i in range(depth):
		s += "│  "
	return s


func _get_depth_bg_color(depth: int) -> Color:
	if depth <= 0:
		return Color(0, 0, 0, 0)
	match (depth - 1) % 3:
		0:
			return Color(0.14, 0.22, 0.34, 0.22)
		1:
			return Color(0.18, 0.28, 0.24, 0.22)
		_:
			return Color(0.26, 0.20, 0.32, 0.22)


func _get_command_fg_color(cmd_type: String) -> Color:
	match cmd_type:
		MapEventCommand.TYPE_CONDITIONAL_BRANCH, MapEventCommand.TYPE_LOOP, \
		MapEventCommand.TYPE_BREAK_LOOP, MapEventCommand.TYPE_EXIT_EVENT, \
		MapEventCommand.TYPE_LABEL, MapEventCommand.TYPE_JUMP_TO_LABEL, \
		MapEventCommand.TYPE_SHOW_CHOICES, MapEventCommand.TYPE_CALL_COMMON_EVENT:
			return Color(0.58, 0.86, 1.0)
		MapEventCommand.TYPE_COMMENT:
			return Color(0.56, 0.80, 0.62)
		MapEventCommand.TYPE_SET_FLAG, MapEventCommand.TYPE_SET_INT_VAR, \
		MapEventCommand.TYPE_SET_FLOAT_VAR, MapEventCommand.TYPE_SET_STRING_VAR, \
		MapEventCommand.TYPE_SET_SELF_FLAG, MapEventCommand.TYPE_SET_SELF_INT_VAR, \
		MapEventCommand.TYPE_SET_INT_VAR_PLUS, MapEventCommand.TYPE_SET_FLOAT_VAR_PLUS, \
		MapEventCommand.TYPE_SET_STRING_VAR_PLUS:
			return Color(0.68, 0.93, 0.75)
		MapEventCommand.TYPE_BATTLE, MapEventCommand.TYPE_SHOP, \
		MapEventCommand.TYPE_BANK, MapEventCommand.TYPE_ITEM_STORAGE, \
		MapEventCommand.TYPE_STAFF_ROLL, MapEventCommand.TYPE_GAME_OVER, \
		MapEventCommand.TYPE_RETURN_TO_TITLE, MapEventCommand.TYPE_TRANSFER_PLAYER:
			return Color(1.0, 0.82, 0.58)
		MapEventCommand.TYPE_PLAY_BGM, MapEventCommand.TYPE_PLAY_BGS, \
		MapEventCommand.TYPE_PLAY_ME, MapEventCommand.TYPE_PLAY_SE, \
		MapEventCommand.TYPE_PLAY_MAP_BGM, MapEventCommand.TYPE_STOP_SE, \
		MapEventCommand.TYPE_FADEOUT_BGM, MapEventCommand.TYPE_FADEOUT_BGS, \
		MapEventCommand.TYPE_SHOW_PICTURE, MapEventCommand.TYPE_MOVE_PICTURE, \
		MapEventCommand.TYPE_ROTATE_PICTURE, MapEventCommand.TYPE_TINT_PICTURE, \
		MapEventCommand.TYPE_ERASE_PICTURE, MapEventCommand.TYPE_SHOW_ANIMATION, \
		MapEventCommand.TYPE_BATTLE_SHOW_ANIMATION, MapEventCommand.TYPE_FADEOUT_SCREEN, \
		MapEventCommand.TYPE_FADEIN_SCREEN, MapEventCommand.TYPE_TINT_SCREEN, \
		MapEventCommand.TYPE_FLASH_SCREEN, MapEventCommand.TYPE_SHAKE_SCREEN, \
		MapEventCommand.TYPE_SET_WEATHER:
			return Color(0.86, 0.76, 1.0)
		_:
			return Color(0.93, 0.94, 0.96)


func _format_nested_command_line(cmd: Dictionary, ctx: Dictionary) -> String:
	var t := str(cmd.get("type", ""))
	if t == MapEventCommand.TYPE_CONDITIONAL_BRANCH:
		return "◆もし：%s" % MapEventCommand.format_condition_summary(cmd, ctx)
	if t == MapEventCommand.TYPE_LOOP:
		return "◆ループ"
	var summary := MapEventCommand.format_summary(cmd, ctx)
	if not summary.begins_with("◆"):
		summary = "◆" + summary
	return summary


func _ensure_array_field(dict: Dictionary, key: String) -> Array:
	if not dict.has(key) or typeof(dict[key]) != TYPE_ARRAY:
		dict[key] = []
	return dict[key] as Array


func _rebuild_display_rows() -> void:
	_display_rows.clear()
	var ctx := _get_db_context()
	_append_list_rows(_root_commands, 0, {}, _root_title, ctx)
	# ルート末尾の挿入位置行（空イベントでも追加先が一目で分かる）
	_display_rows.append({
		"kind": "placeholder",
		"depth": 0,
		"parent_list": _root_commands,
		"index_in_list": _root_commands.size(),
		"cmd": {},
		"owner_cmd": {},
		"owner_parent_list": _root_commands,
		"owner_index": -1,
		"path_label": "%s（末尾）" % _root_title,
		"text": "◆",
		"fg_color": Color(0.55, 0.62, 0.72),
		"bg_color": Color(0, 0, 0, 0),
		"tooltip": "ルート末尾へのコマンド追加位置",
	})


func _append_list_rows(
		cmd_list: Array,
		depth: int,
		owner_cmd: Dictionary,
		path_label: String,
		ctx: Dictionary) -> void:
	var indent := _make_indent(depth)
	var bg := _get_depth_bg_color(depth)
	for i in range(cmd_list.size()):
		var raw_c = cmd_list[i]
		if typeof(raw_c) != TYPE_DICTIONARY:
			_display_rows.append({
				"kind": "command",
				"depth": depth,
				"parent_list": cmd_list,
				"index_in_list": i,
				"cmd": {},
				"owner_cmd": owner_cmd,
				"owner_parent_list": cmd_list,
				"owner_index": i,
				"path_label": path_label,
				"text": "%s◆(不正なコマンド)" % indent,
				"fg_color": Color(1.0, 0.5, 0.5),
				"bg_color": bg,
				"tooltip": "(不正なコマンド)",
			})
			continue

		var cmd: Dictionary = raw_c
		var cmd_type := str(cmd.get("type", ""))
		var line_text := _format_nested_command_line(cmd, ctx)
		_display_rows.append({
			"kind": "command",
			"depth": depth,
			"parent_list": cmd_list,
			"index_in_list": i,
			"cmd": cmd,
			"owner_cmd": owner_cmd,
			"owner_parent_list": cmd_list,
			"owner_index": i,
			"path_label": path_label,
			"text": "%s%s" % [indent, line_text],
			"fg_color": _get_command_fg_color(cmd_type),
			"bg_color": bg,
			"tooltip": "[階層 %d] %s\n%s" % [depth, path_label, line_text],
		})

		# ネスト構造を持つコマンドの子コマンド群を同一リスト内へ展開
		match cmd_type:
			MapEventCommand.TYPE_CONDITIONAL_BRANCH:
				var then_cmds := _ensure_array_field(cmd, "then_commands")
				var else_cmds := _ensure_array_field(cmd, "else_commands")
				var cond_short := MapEventCommand.format_condition_summary(cmd, ctx)
				var then_path := "%s > 条件成立 (%s)" % [path_label, cond_short]
				_append_list_rows(then_cmds, depth + 1, cmd, then_path, ctx)
				_append_placeholder_row(then_cmds, depth + 1, cmd, then_path)

				var else_path := "%s > それ以外の場合" % path_label
				_append_branch_header_row(else_cmds, depth, cmd, "%s├ それ以外の場合" % indent, else_path, Color(0.50, 0.78, 0.94))
				_append_list_rows(else_cmds, depth + 1, cmd, else_path, ctx)
				_append_placeholder_row(else_cmds, depth + 1, cmd, else_path)

				_append_block_end_row(cmd, cmd_list, i, depth, "%s└ 分岐終了" % indent, path_label)

			MapEventCommand.TYPE_LOOP:
				var loop_cmds := _ensure_array_field(cmd, "commands")
				var loop_path := "%s > ループ" % path_label
				_append_list_rows(loop_cmds, depth + 1, cmd, loop_path, ctx)
				_append_placeholder_row(loop_cmds, depth + 1, cmd, loop_path)
				_append_block_end_row(cmd, cmd_list, i, depth, "%s└ 以上繰り返し" % indent, path_label)

			MapEventCommand.TYPE_SHOW_CHOICES:
				var choices := _ensure_array_field(cmd, "choices")
				for ch_i in range(choices.size()):
					if typeof(choices[ch_i]) != TYPE_DICTIONARY:
						choices[ch_i] = { "label": "選択肢%d" % (ch_i + 1), "commands": [] }
					var ch: Dictionary = choices[ch_i]
					var ch_cmds := _ensure_array_field(ch, "commands")
					var ch_label := str(ch.get("label", "選択肢%d" % (ch_i + 1)))
					var ch_path := "%s > 選択肢「%s」" % [path_label, ch_label]
					_append_branch_header_row(ch_cmds, depth, cmd, "%s├ 選択肢「%s」のとき" % [indent, ch_label], ch_path, Color(0.50, 0.78, 0.94))
					_append_list_rows(ch_cmds, depth + 1, cmd, ch_path, ctx)
					_append_placeholder_row(ch_cmds, depth + 1, cmd, ch_path)

				var cancel_type := int(cmd.get("cancel_type", -1))
				var has_cancel_cmds := cmd.has("cancel_commands") and typeof(cmd["cancel_commands"]) == TYPE_ARRAY and not (cmd["cancel_commands"] as Array).is_empty()
				if cancel_type == -2 or has_cancel_cmds:
					var cancel_cmds := _ensure_array_field(cmd, "cancel_commands")
					var c_path := "%s > キャンセルのとき" % path_label
					_append_branch_header_row(cancel_cmds, depth, cmd, "%s├ キャンセルのとき" % indent, c_path, Color(0.50, 0.78, 0.94))
					_append_list_rows(cancel_cmds, depth + 1, cmd, c_path, ctx)
					_append_placeholder_row(cancel_cmds, depth + 1, cmd, c_path)

				_append_block_end_row(cmd, cmd_list, i, depth, "%s└ 分岐終了" % indent, path_label)

			MapEventCommand.TYPE_BATTLE:
				var win_cmds := _ensure_array_field(cmd, "win_commands")
				var esc_cmds := _ensure_array_field(cmd, "escape_commands")
				var lose_cmds := _ensure_array_field(cmd, "lose_commands")

				var w_path := "%s > 勝ったとき" % path_label
				_append_branch_header_row(win_cmds, depth, cmd, "%s├ 勝ったとき" % indent, w_path, Color(0.95, 0.78, 0.54))
				_append_list_rows(win_cmds, depth + 1, cmd, w_path, ctx)
				_append_placeholder_row(win_cmds, depth + 1, cmd, w_path)

				if bool(cmd.get("can_escape", true)) or not esc_cmds.is_empty():
					var e_path := "%s > 逃げたとき" % path_label
					_append_branch_header_row(esc_cmds, depth, cmd, "%s├ 逃げたとき" % indent, e_path, Color(0.95, 0.78, 0.54))
					_append_list_rows(esc_cmds, depth + 1, cmd, e_path, ctx)
					_append_placeholder_row(esc_cmds, depth + 1, cmd, e_path)

				if bool(cmd.get("continue_on_lose", false)) or not lose_cmds.is_empty():
					var l_path := "%s > 負けたとき" % path_label
					_append_branch_header_row(lose_cmds, depth, cmd, "%s├ 負けたとき" % indent, l_path, Color(0.95, 0.78, 0.54))
					_append_list_rows(lose_cmds, depth + 1, cmd, l_path, ctx)
					_append_placeholder_row(lose_cmds, depth + 1, cmd, l_path)

				_append_block_end_row(cmd, cmd_list, i, depth, "%s└ 分岐終了" % indent, path_label)

			MapEventCommand.TYPE_STAFF_ROLL:
				var post_cmds := _ensure_array_field(cmd, "post_commands")
				var p_path := "%s > スタッフロール終了後" % path_label
				_append_branch_header_row(post_cmds, depth, cmd, "%s├ スタッフロール終了後の処理" % indent, p_path, Color(0.95, 0.78, 0.54))
				_append_list_rows(post_cmds, depth + 1, cmd, p_path, ctx)
				_append_placeholder_row(post_cmds, depth + 1, cmd, p_path)
				_append_block_end_row(cmd, cmd_list, i, depth, "%s└ 処理終了" % indent, path_label)


func _append_branch_header_row(
		branch_list: Array,
		depth: int,
		owner_cmd: Dictionary,
		text: String,
		path_label: String,
		fg_color: Color) -> void:
	_display_rows.append({
		"kind": "branch_header",
		"depth": depth,
		"parent_list": branch_list,
		"index_in_list": 0,
		"cmd": {},
		"owner_cmd": owner_cmd,
		"owner_parent_list": branch_list,
		"owner_index": -1,
		"path_label": path_label,
		"text": text,
		"fg_color": fg_color,
		"bg_color": _get_depth_bg_color(depth),
		"tooltip": "%s\n（ここで「+ 追加」するとこの分岐の先頭にコマンドを追加します）" % path_label,
	})


func _append_placeholder_row(
		target_list: Array,
		depth: int,
		owner_cmd: Dictionary,
		path_label: String) -> void:
	var indent := _make_indent(depth)
	_display_rows.append({
		"kind": "placeholder",
		"depth": depth,
		"parent_list": target_list,
		"index_in_list": target_list.size(),
		"cmd": {},
		"owner_cmd": owner_cmd,
		"owner_parent_list": target_list,
		"owner_index": -1,
		"path_label": path_label,
		"text": "%s◆" % indent,
		"fg_color": Color(0.52, 0.60, 0.70),
		"bg_color": _get_depth_bg_color(depth),
		"tooltip": "%s 内のコマンド追加位置" % path_label,
	})


func _append_block_end_row(
		owner_cmd: Dictionary,
		owner_parent_list: Array,
		owner_index: int,
		depth: int,
		text: String,
		path_label: String) -> void:
	_display_rows.append({
		"kind": "block_end",
		"depth": depth,
		"parent_list": owner_parent_list,
		"index_in_list": owner_index + 1,
		"cmd": {},
		"owner_cmd": owner_cmd,
		"owner_parent_list": owner_parent_list,
		"owner_index": owner_index,
		"path_label": path_label,
		"text": text,
		"fg_color": Color(0.55, 0.66, 0.78),
		"bg_color": _get_depth_bg_color(depth),
		"tooltip": "%s\n（ここで「+ 追加」するとこのブロックの直後にコマンドを追加します）" % text.strip_edges(),
	})


func _find_command_row_index(target_cmd: Dictionary) -> int:
	for i in range(_display_rows.size()):
		var row: Dictionary = _display_rows[i]
		if str(row.get("kind", "")) == "command" and is_same(row.get("cmd", null), target_cmd):
			return i
	return -1


func _count_total_commands_recursive(cmd_list: Array) -> int:
	var count := 0
	for raw_c in cmd_list:
		if typeof(raw_c) != TYPE_DICTIONARY:
			continue
		count += 1
		var c: Dictionary = raw_c
		for entry: Dictionary in MapEventCommand.get_child_command_entries(c):
			count += _count_total_commands_recursive(entry["commands"])
	return count


func _refresh_nav() -> void:
	var row := _get_selected_row()
	var has_parent := false
	var path_txt := _root_title
	var depth := 0
	if not row.is_empty():
		path_txt = str(row.get("path_label", _root_title))
		depth = int(row.get("depth", 0))
		var owner_cmd = row.get("owner_cmd", null)
		has_parent = (typeof(owner_cmd) == TYPE_DICTIONARY and not (owner_cmd as Dictionary).is_empty())
	if _up_level_btn != null:
		_up_level_btn.disabled = not has_parent
	if _breadcrumb_label != null:
		var total := _count_total_commands_recursive(_root_commands)
		var note := " [※ゲーム開始時イベント: セルフフラグ/セルフ変数は無効]" if _is_game_start_event else ""
		_breadcrumb_label.text = "選択階層(深さ%d): %s  [総コマンド:%d件]%s" % [depth, path_txt, total, note]


func _update_op_buttons_state() -> void:
	var row := _get_selected_row()
	var is_cmd := (not row.is_empty() and str(row.get("kind", "")) == "command")
	var can_up := false
	var can_down := false
	if is_cmd:
		var plist: Array = row["parent_list"]
		var idx := int(row["index_in_list"])
		can_up = (idx > 0)
		can_down = (idx >= 0 and idx < plist.size() - 1)
	if _up_btn != null:
		_up_btn.disabled = not can_up
	if _down_btn != null:
		_down_btn.disabled = not can_down
	if _dup_btn != null:
		_dup_btn.disabled = not is_cmd
	if _del_btn != null:
		_del_btn.disabled = not is_cmd


func _refresh_list(preserve_cmd: Variant = null, keep_row_index_only: bool = false) -> void:
	if _cmd_list == null:
		return
	var vscroll := _cmd_list.get_v_scroll_bar()
	var prev_scroll := vscroll.value if vscroll != null else 0.0
	var prev_cmd: Variant = preserve_cmd
	if not keep_row_index_only and prev_cmd == null and _selected_idx >= 0 and _selected_idx < _display_rows.size():
		var prev_row: Dictionary = _display_rows[_selected_idx]
		if str(prev_row.get("kind", "")) == "command":
			prev_cmd = prev_row.get("cmd", null)

	_rebuild_display_rows()
	_cmd_list.clear()
	for i in range(_display_rows.size()):
		var row: Dictionary = _display_rows[i]
		_cmd_list.add_item(str(row["text"]))
		_cmd_list.set_item_custom_fg_color(i, row["fg_color"] as Color)
		var bg: Color = row["bg_color"] as Color
		if bg.a > 0.0:
			_cmd_list.set_item_custom_bg_color(i, bg)
		_cmd_list.set_item_tooltip(i, str(row.get("tooltip", "")))

	if _display_rows.is_empty():
		_selected_idx = -1
	else:
		if typeof(prev_cmd) == TYPE_DICTIONARY and not (prev_cmd as Dictionary).is_empty():
			var found := _find_command_row_index(prev_cmd as Dictionary)
			if found >= 0:
				_selected_idx = found
		_selected_idx = clampi(_selected_idx, 0, _display_rows.size() - 1)
		_cmd_list.select(_selected_idx)

	if vscroll != null:
		vscroll.value = clampf(prev_scroll, 0.0, vscroll.max_value)
	_update_op_buttons_state()


func _on_add_command(insert_before: bool = false) -> void:
	var idx := _add_type_opt.get_selected_id()
	if idx < 0 or idx >= MapEventCommand.COMMAND_TYPE_LIST.size():
		return
	var cmd_type := str(MapEventCommand.COMMAND_TYPE_LIST[idx]["type"])
	var cmd := MapEventCommand.create_default(cmd_type)
	# 新規作成時の初期キーを各データベースの先頭項目に合わせる
	_apply_initial_db_defaults(cmd)

	var target_list: Array = _root_commands
	var insert_at: int = _root_commands.size()
	var row := _get_selected_row()
	if not row.is_empty():
		var kind := str(row.get("kind", ""))
		match kind:
			"command":
				target_list = row["parent_list"]
				var cur_i := int(row["index_in_list"])
				insert_at = cur_i if insert_before else (cur_i + 1)
			"placeholder":
				target_list = row["parent_list"]
				insert_at = target_list.size()
			"branch_header":
				target_list = row["parent_list"]
				insert_at = 0
			"block_end":
				target_list = row["owner_parent_list"]
				insert_at = int(row["owner_index"]) + 1

	insert_at = clampi(insert_at, 0, target_list.size())
	target_list.insert(insert_at, cmd)
	_mark_changed()
	_refresh_list(cmd)
	if _cmd_list != null and _selected_idx >= 0:
		_cmd_list.ensure_current_is_visible()
	_refresh_nav()
	_update_op_buttons_state()
	_rebuild_detail()


func _get_first_named_key(db_obj: Object, fallback: String = "1") -> String:
	if db_obj != null and db_obj.get("entries") is Array:
		var arr: Array = db_obj.get("entries")
		for entry in arr:
			if entry != null and not str(entry.get("key_id")).is_empty():
				return str(entry.get("key_id"))
	return fallback


func _apply_initial_db_defaults(cmd: Dictionary) -> void:
	var t := str(cmd.get("type", ""))
	match t:
		MapEventCommand.TYPE_SET_FLAG:
			cmd["flag_key"] = _get_first_named_key(_flag_name_db, "1")
		MapEventCommand.TYPE_OPERATE_SAVE_DATA:
			cmd["flag_key"] = _get_first_named_key(_flag_name_db, "1")
			cmd["int_var_key"] = _get_first_named_key(_int_var_name_db, "1")
			cmd["float_var_key"] = _get_first_named_key(_float_var_name_db, "1")
			cmd["string_var_key"] = _get_first_named_key(_string_var_name_db, "1")
		MapEventCommand.TYPE_INPUT_NUMBER:
			cmd["var_key"] = _get_first_named_key(_int_var_name_db, "1")
		MapEventCommand.TYPE_SELECT_ITEM:
			cmd["var_key"] = _get_first_named_key(_string_var_name_db, "1")
		MapEventCommand.TYPE_SET_INT_VAR:
			var k := _get_first_named_key(_int_var_name_db, "1")
			cmd["var_key"] = k
			cmd["other_var_key"] = k
		MapEventCommand.TYPE_SET_FLOAT_VAR:
			var k := _get_first_named_key(_float_var_name_db, "1")
			cmd["var_key"] = k
			cmd["other_var_key"] = k
		MapEventCommand.TYPE_SHOP:
			var fk := _get_first_named_key(_float_var_name_db, "1")
			cmd["buy_price_rate_var_key"] = fk
			cmd["sell_price_rate_var_key"] = fk
		MapEventCommand.TYPE_BATTLE:
			var fk := _get_first_named_key(_float_var_name_db, "1")
			cmd["exp_rate_var_key"] = fk
			cmd["gold_rate_var_key"] = fk
			cmd["drop_rate_var_key"] = fk
		MapEventCommand.TYPE_SET_STRING_VAR:
			var k := _get_first_named_key(_string_var_name_db, "1")
			cmd["var_key"] = k
			cmd["other_var_key"] = k
		MapEventCommand.TYPE_SET_INT_VAR_PLUS:
			cmd["var_key"] = _get_first_named_key(_int_var_name_db, "1")
			var ip_items := _build_item_options()
			if not ip_items.is_empty():
				cmd["item_id"] = str(ip_items[0]["id"])
			var ip_eqs := _build_filtered_equipment_options(false)
			if not ip_eqs.is_empty():
				cmd["equipment_id"] = str(ip_eqs[0]["id"])
			var ip_allies := _build_ally_options(false)
			if not ip_allies.is_empty():
				cmd["actor_id"] = str(ip_allies[0]["id"])
		MapEventCommand.TYPE_SET_FLOAT_VAR_PLUS:
			cmd["var_key"] = _get_first_named_key(_float_var_name_db, "1")
			var fp_allies := _build_ally_options(false)
			if not fp_allies.is_empty():
				cmd["actor_id"] = str(fp_allies[0]["id"])
		MapEventCommand.TYPE_SET_STRING_VAR_PLUS:
			cmd["var_key"] = _get_first_named_key(_string_var_name_db, "1")
		MapEventCommand.TYPE_CHANGE_HP, MapEventCommand.TYPE_CHANGE_MP, MapEventCommand.TYPE_CHANGE_TP, MapEventCommand.TYPE_CHANGE_LEVEL, MapEventCommand.TYPE_CHANGE_EXP:
			cmd["var_key"] = _get_first_named_key(_int_var_name_db, "1")
		MapEventCommand.TYPE_CHANGE_ITEM:
			cmd["var_key"] = _get_first_named_key(_int_var_name_db, "1")
			var i_opts := _build_item_options()
			if not i_opts.is_empty():
				cmd["item_id"] = str(i_opts[0]["id"])
		MapEventCommand.TYPE_CHANGE_EQUIPMENT:
			cmd["var_key"] = _get_first_named_key(_int_var_name_db, "1")
			var eq_opts := _build_equipment_options()
			if not eq_opts.is_empty():
				cmd["equipment_id"] = str(eq_opts[0]["id"])
		MapEventCommand.TYPE_CHANGE_SKILL:
			var a_opts := _build_ally_options(false)
			if not a_opts.is_empty():
				cmd["actor_id"] = str(a_opts[0]["id"])
			var sk_opts := _build_learnable_skill_options()
			if not sk_opts.is_empty():
				cmd["skill_id"] = str(sk_opts[0]["id"])
		MapEventCommand.TYPE_CHANGE_STATUS:
			if _status_db != null and not _status_db.status_effects.is_empty():
				var st: StatusEffectData = _status_db.status_effects[0]
				if st != null:
					cmd["status_id"] = st.status_id
		MapEventCommand.TYPE_CHANGE_PARTY, MapEventCommand.TYPE_NAME_INPUT, MapEventCommand.TYPE_CHANGE_JOB, MapEventCommand.TYPE_CHANGE_JOB_LEVEL, MapEventCommand.TYPE_LOCK_JOB_TAG:
			if _battler_db != null:
				for b: BattlerData in _battler_db.battlers:
					if b != null and b.is_ally:
						cmd["actor_id"] = b.battler_id
						break
		MapEventCommand.TYPE_CONDITIONAL_BRANCH:
			cmd["flag_key"] = _get_first_named_key(_flag_name_db, "1")
			cmd["var_key"] = _get_first_named_key(_int_var_name_db, "1")
			cmd["rhs_var_key"] = _get_first_named_key(_int_var_name_db, "1")


func _move_command(delta: int) -> void:
	var row := _get_selected_row()
	if row.is_empty() or str(row.get("kind", "")) != "command":
		return
	var list: Array = row["parent_list"]
	var cur_idx := int(row["index_in_list"])
	var next_idx := cur_idx + delta
	if cur_idx < 0 or cur_idx >= list.size() or next_idx < 0 or next_idx >= list.size():
		return
	var item = list[cur_idx]
	list.remove_at(cur_idx)
	list.insert(next_idx, item)
	_mark_changed()
	_refresh_list(item)
	if _cmd_list != null and _selected_idx >= 0:
		_cmd_list.ensure_current_is_visible()
	_refresh_nav()
	_update_op_buttons_state()
	_rebuild_detail()


func _on_dup_command() -> void:
	var row := _get_selected_row()
	if row.is_empty() or str(row.get("kind", "")) != "command":
		return
	var list: Array = row["parent_list"]
	var cur_idx := int(row["index_in_list"])
	if cur_idx < 0 or cur_idx >= list.size():
		return
	var copy = list[cur_idx].duplicate(true)
	list.insert(cur_idx + 1, copy)
	_mark_changed()
	_refresh_list(copy)
	if _cmd_list != null and _selected_idx >= 0:
		_cmd_list.ensure_current_is_visible()
	_refresh_nav()
	_update_op_buttons_state()
	_rebuild_detail()


func _on_del_command() -> void:
	var row := _get_selected_row()
	if row.is_empty() or str(row.get("kind", "")) != "command":
		return
	var list: Array = row["parent_list"]
	var cur_idx := int(row["index_in_list"])
	if cur_idx < 0 or cur_idx >= list.size():
		return
	var prev_row_idx := _selected_idx
	list.remove_at(cur_idx)
	_mark_changed()
	_selected_idx = prev_row_idx
	_refresh_list(null, true)
	if _selected_idx >= _display_rows.size():
		_selected_idx = _display_rows.size() - 1
	if _cmd_list != null and _selected_idx >= 0:
		_cmd_list.select(_selected_idx)
		_cmd_list.ensure_current_is_visible()
	_refresh_nav()
	_update_op_buttons_state()
	_rebuild_detail()


func _rebuild_detail() -> void:
	if _detail_box == null:
		return
	_is_rebuilding = true
	for child in _detail_box.get_children():
		child.queue_free()

	var row := _get_selected_row()
	if row.is_empty():
		var hint := Label.new()
		hint.text = "左の一覧からコマンドまたは追加位置 (◆) を選択し、下部の「+ 追加」でイベントコマンドを追加してください。"
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_detail_box.add_child(hint)
		_is_rebuilding = false
		return

	var kind := str(row.get("kind", ""))
	if kind == "placeholder":
		var ph_hdr := Label.new()
		ph_hdr.text = "■ コマンド追加位置 (◆)"
		ph_hdr.add_theme_font_size_override("font_size", 17)
		ph_hdr.add_theme_color_override("font_color", Color(0.75, 0.88, 1.0))
		_detail_box.add_child(ph_hdr)
		_detail_box.add_child(HSeparator.new())
		var ph_lbl := Label.new()
		ph_lbl.text = "現在の挿入先: %s\n\n左下からコマンド種別を選んで「+ 追加」を押すと、このインデント階層に直接コマンドが追加されます。" % str(row.get("path_label", _root_title))
		ph_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_detail_box.add_child(ph_lbl)
		_is_rebuilding = false
		return

	var cmd: Dictionary = {}
	if kind == "command":
		cmd = row.get("cmd", {}) as Dictionary
	else:
		# 分岐見出し（それ以外の場合・選択肢「〜」・勝ったとき等）や終端行を選択したときは親ブロックコマンドの設定を表示
		cmd = row.get("owner_cmd", {}) as Dictionary
		if not cmd.is_empty():
			var banner := Label.new()
			if kind == "branch_header":
				banner.text = "※ 分岐見出し「%s」を選択中（この状態で「+ 追加」すると分岐先頭へコマンドを追加できます。下は親コマンドの設定です）" % str(row.get("text", "")).strip_edges()
			else:
				banner.text = "※ ブロック終端「%s」を選択中（この状態で「+ 追加」するとブロック直後へコマンドを追加できます。下は親コマンドの設定です）" % str(row.get("text", "")).strip_edges()
			banner.add_theme_color_override("font_color", Color(0.72, 0.88, 1.0))
			banner.add_theme_font_size_override("font_size", 12)
			banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_detail_box.add_child(banner)

	if cmd.is_empty():
		var hint2 := Label.new()
		hint2.text = "左の一覧からコマンドを選択してください。"
		hint2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_detail_box.add_child(hint2)
		_is_rebuilding = false
		return

	var cmd_type := str(cmd.get("type", ""))

	var hdr := Label.new()
	hdr.text = "■ %s" % MapEventCommand.get_type_label(cmd_type)
	hdr.add_theme_font_size_override("font_size", 18)
	hdr.add_theme_color_override("font_color", Color(1.0, 0.92, 0.65))
	_detail_box.add_child(hdr)
	_detail_box.add_child(HSeparator.new())

	match cmd_type:
		MapEventCommand.TYPE_SHOW_TEXT:
			_build_show_text_detail(cmd)
		MapEventCommand.TYPE_SHOW_CHOICES:
			_build_show_choices_detail(cmd)
		MapEventCommand.TYPE_INPUT_NUMBER:
			_build_input_number_detail(cmd)
		MapEventCommand.TYPE_SELECT_ITEM:
			_build_select_item_detail(cmd)
		MapEventCommand.TYPE_SCROLL_TEXT:
			_build_scroll_text_detail(cmd)
		MapEventCommand.TYPE_TRANSFER_PLAYER:
			_build_transfer_player_detail(cmd)
		MapEventCommand.TYPE_SET_VEHICLE_LOCATION:
			_build_set_vehicle_location_detail(cmd)
		MapEventCommand.TYPE_VEHICLE_BOARDING:
			_build_vehicle_boarding_detail(cmd)
		MapEventCommand.TYPE_STAFF_ROLL:
			_build_staff_roll_detail(cmd)
		MapEventCommand.TYPE_CHANGE_MENU_ACCESS:
			_build_access_permission_detail(cmd, "マップ画面でのメニュー開閉（Esc / キャンセル / メニューボタン）を許可または禁止します。\n※イベントコマンド「メニューの呼び出し」は禁止中でも開くことができます。")
		MapEventCommand.TYPE_CHANGE_SAVE_ACCESS:
			_build_access_permission_detail(cmd, "メニュー画面でのセーブ実行を許可または禁止します（ロードは禁止中でも利用できます）。")
		MapEventCommand.TYPE_CHANGE_ENCOUNTER_ACCESS:
			_build_access_permission_detail(cmd, "マップ移動中のランダムエンカウント発生を許可または禁止します。")
		MapEventCommand.TYPE_EXECUTE_TELEPORT:
			var tl := Label.new()
			tl.text = "テレポート先の選択画面を開きます。\n確定すると黒の暗転演出ありで移動し、エスケープ位置とエスケープ許可フラグを初期化します。"
			tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_detail_box.add_child(tl)
		MapEventCommand.TYPE_EXECUTE_PARTY_FORMATION:
			var pflbl := Label.new()
			pflbl.text = "ゲーム内で戦闘メンバーと控えメンバーを入れ替えるパーティ編成画面を開きます。\n・戦闘メンバーが0人にならないように制御されます。\n・編成不可（固定）メンバーを選択・決定した場合は入れ替えを行わずブザー音が鳴ります。"
			pflbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_detail_box.add_child(pflbl)
		MapEventCommand.TYPE_SET_ESCAPE_LOCATION:
			_build_set_escape_location_detail(cmd)
		MapEventCommand.TYPE_CHANGE_ESCAPE_ACCESS:
			_build_change_escape_access_detail(cmd)
		MapEventCommand.TYPE_CHANGE_TELEPORT_ACCESS:
			_build_access_permission_detail(cmd, "テレポートスキルおよびメニューのテレポートコマンドの使用を許可または禁止します。")
		MapEventCommand.TYPE_EXECUTE_ENEMY_ENCYCLOPEDIA:
			var el := Label.new()
			el.text = "エネミー図鑑画面を呼び出します（マップイベントでのみ有効）。"
			el.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_detail_box.add_child(el)
		MapEventCommand.TYPE_REGISTER_ENEMY_ENCYCLOPEDIA:
			_build_register_enemy_encyclopedia_detail(cmd)
		MapEventCommand.TYPE_EXECUTE_ITEM_ENCYCLOPEDIA:
			var il := Label.new()
			il.text = "アイテム図鑑画面を呼び出します（マップイベントでのみ有効）。"
			il.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_detail_box.add_child(il)
		MapEventCommand.TYPE_REGISTER_ITEM_ENCYCLOPEDIA:
			_build_register_item_encyclopedia_detail(cmd)
		MapEventCommand.TYPE_PLAY_BGM:
			_build_audio_command_detail(cmd, "再生するBGM:", _bgm_db, "（なし / BGM停止）", "指定したBGMをループ再生します（「なし」でBGMを停止します）。")
		MapEventCommand.TYPE_PLAY_MAP_BGM:
			var mbl := Label.new()
			mbl.text = "現在のマップに設定された固有BGMを再生します（マップ設定が「なし」の場合はBGMを停止します）。"
			mbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_detail_box.add_child(mbl)
		MapEventCommand.TYPE_PLAY_BGS:
			_build_audio_command_detail(cmd, "再生するBGS:", _bgs_db, "（なし / BGS停止）", "指定したBGSをBGMやMEと並行してループ再生します（「なし」でBGSを停止します）。")
		MapEventCommand.TYPE_PLAY_ME:
			_build_audio_command_detail(cmd, "再生するME:", _me_db, "（未選択）", "指定したMEを単発再生します。再生中はBGMが一時停止し、終了後にフェードイン復帰します。")
		MapEventCommand.TYPE_PLAY_SE:
			_build_audio_command_detail(cmd, "再生するSE:", _se_db, "（未選択）", "指定したSEをBGMやMEと並行して単発再生します。")
		MapEventCommand.TYPE_CHANGE_BATTLE_BGM:
			_build_audio_command_detail(cmd, "変更後の戦闘BGM:", _bgm_db, "（なし / 無音）", "ゲーム中のデフォルト戦闘BGMを変更します。")
		MapEventCommand.TYPE_CHANGE_VICTORY_ME:
			_build_audio_command_detail(cmd, "変更後の勝利ME:", _me_db, "（なし / 無音）", "ゲーム中のデフォルト勝利MEを変更します。")
		MapEventCommand.TYPE_CHANGE_VICTORY_BGM:
			_build_audio_command_detail(cmd, "変更後の勝利BGM:", _bgm_db, "（なし / 無音）", "ゲーム中のデフォルト勝利BGMを変更します。")
		MapEventCommand.TYPE_GAME_OVER:
			_build_game_over_detail(cmd)
		MapEventCommand.TYPE_BATTLE:
			_build_battle_detail(cmd)
		MapEventCommand.TYPE_SHOP:
			_build_shop_detail(cmd)
		MapEventCommand.TYPE_BANK:
			_build_bank_detail(cmd)
		MapEventCommand.TYPE_ITEM_STORAGE:
			_build_item_storage_detail(cmd)
		MapEventCommand.TYPE_OPEN_MENU:
			var l := Label.new()
			l.text = "マップメニュー画面（パーティ・アイテム・スキル・装備・ステータス・セーブ/ロード）を開きます。\nメニューを閉じると次のコマンドへ進みます。"
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_detail_box.add_child(l)
		MapEventCommand.TYPE_RETURN_TO_TITLE:
			var l := Label.new()
			l.text = "イベント処理を終了し、ゲーム側のタイトル画面へ戻ります。\n（ゲーム側タイトル画面へ遷移したタイミングでゲームオブジェクトが再生成されます）"
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_detail_box.add_child(l)
		MapEventCommand.TYPE_FULL_RECOVER:
			_build_full_recover_detail(cmd)
		MapEventCommand.TYPE_CHANGE_HP:
			_build_change_hp_detail(cmd)
		MapEventCommand.TYPE_CHANGE_MP:
			_build_change_mp_detail(cmd)
		MapEventCommand.TYPE_CHANGE_TP:
			_build_change_tp_detail(cmd)
		MapEventCommand.TYPE_CHANGE_STATUS:
			_build_change_status_detail(cmd)
		MapEventCommand.TYPE_CHANGE_LEVEL:
			_build_change_level_detail(cmd)
		MapEventCommand.TYPE_CHANGE_EXP:
			_build_change_exp_detail(cmd)
		MapEventCommand.TYPE_SET_ALLY_LEVEL_CAP:
			_build_level_cap_detail(cmd, true)
		MapEventCommand.TYPE_SET_ENEMY_LEVEL_CAP:
			_build_level_cap_detail(cmd, false)
		MapEventCommand.TYPE_SELECT_DIFFICULTY:
			_build_select_difficulty_detail(cmd)
		MapEventCommand.TYPE_CHANGE_DIFFICULTY:
			_build_change_difficulty_detail(cmd)
		MapEventCommand.TYPE_CHANGE_BATTLE_BACKGROUND:
			_build_change_battle_background_detail(cmd)
		MapEventCommand.TYPE_CHANGE_ITEM:
			_build_change_item_detail(cmd)
		MapEventCommand.TYPE_CHANGE_EQUIPMENT:
			_build_change_equipment_detail(cmd)
		MapEventCommand.TYPE_CHANGE_SKILL:
			_build_change_skill_detail(cmd)
		MapEventCommand.TYPE_CHANGE_MASTERY:
			_build_change_mastery_detail(cmd)
		MapEventCommand.TYPE_SET_SKILL_SLOT:
			_build_set_skill_slot_detail(cmd)
		MapEventCommand.TYPE_CHANGE_ACTOR_EQUIP_LOCK:
			_build_change_actor_equip_lock_detail(cmd)
		MapEventCommand.TYPE_GRANT_RANDOM_ITEM:
			_build_grant_random_item_detail(cmd)
		MapEventCommand.TYPE_STASH_INVENTORY:
			_build_inventory_stash_detail(cmd, false)
		MapEventCommand.TYPE_RESTORE_INVENTORY:
			_build_inventory_stash_detail(cmd, true)
		MapEventCommand.TYPE_OPEN_JOB_SCREEN:
			_build_open_job_screen_detail(cmd)
		MapEventCommand.TYPE_CHANGE_PARTY:
			_build_change_party_detail(cmd)
		MapEventCommand.TYPE_NAME_INPUT:
			_build_name_input_detail(cmd)
		MapEventCommand.TYPE_SET_JOB_UNLOCK_FLAG:
			_build_set_job_unlock_flag_detail(cmd)
		MapEventCommand.TYPE_CHANGE_JOB:
			_build_change_job_detail(cmd)
		MapEventCommand.TYPE_CHANGE_JOB_LEVEL:
			_build_change_job_level_detail(cmd)
		MapEventCommand.TYPE_LOCK_JOB_TAG:
			_build_lock_job_tag_detail(cmd)
		MapEventCommand.TYPE_GRANT_FORGED_EQUIP:
			_build_grant_forged_equip_detail(cmd)
		MapEventCommand.TYPE_FORGED_RECYCLE:
			_build_forged_ui_note_detail("プレイヤーに所持中の非装備錬成装備を3つ選択させて消費し、新たな錬成装備を1つ生成します。\n※レベルは素材3つの平均値±1（最小〜最大の範囲・0〜999クランプ）で決定されます。")
		MapEventCommand.TYPE_FORGED_REFORGE:
			_build_forged_ui_note_detail("プレイヤーに所持中の非装備錬成装備を1つ選択させ、必要アイテムを消費して追加効果を再抽選します。")
		MapEventCommand.TYPE_FORGED_SALVAGE:
			_build_forged_ui_note_detail("プレイヤーに所持中の非装備錬成装備を1つ選択させて破棄し、分解時獲得アイテムを入手します。")
		MapEventCommand.TYPE_NG_PLUS_RESET:
			_build_ng_plus_note_detail("①画面を黒く暗転 → ②「周回時初期化」ONのデータと全イベントのセルフ状態を初期化（引き継ぎ対象のアイテム・装備・錬成装備は一時退避、錬成装備・エネミー図鑑・アイテム図鑑は常に保護）→ ③ゲーム開始位置へ移動 → ④ゲーム開始時の自動実行イベントを起動します。\n※システム設定の「周回プレイ数記憶通常変数」が指定されている場合、自動的に+1して保護します。")
		MapEventCommand.TYPE_NG_PLUS_ITEM_CARRYOVER:
			_build_ng_plus_note_detail("「周回時データ初期化」で一時退避していたアイテム・通常装備・錬成装備個体を、現在の所持データへ加算して引き継ぎます。\n※最大所持数・錬成装備所持個数上限を考慮します。退避データが無い場合は何もせずスキップされます。")
		MapEventCommand.TYPE_SET_FLAG:
			_build_set_flag_detail(cmd)
		MapEventCommand.TYPE_SET_INT_VAR:
			_build_set_int_var_detail(cmd)
		MapEventCommand.TYPE_SET_FLOAT_VAR:
			_build_set_float_var_detail(cmd)
		MapEventCommand.TYPE_SET_STRING_VAR:
			_build_set_string_var_detail(cmd)
		MapEventCommand.TYPE_SET_SELF_FLAG:
			_build_set_self_flag_detail(cmd)
		MapEventCommand.TYPE_SET_SELF_INT_VAR:
			_build_set_self_int_var_detail(cmd)
		MapEventCommand.TYPE_SET_INT_VAR_PLUS:
			_build_set_int_var_plus_detail(cmd)
		MapEventCommand.TYPE_SET_FLOAT_VAR_PLUS:
			_build_set_float_var_plus_detail(cmd)
		MapEventCommand.TYPE_SET_STRING_VAR_PLUS:
			_build_set_string_var_plus_detail(cmd)
		MapEventCommand.TYPE_CONDITIONAL_BRANCH:
			_build_conditional_branch_detail(cmd)
		MapEventCommand.TYPE_LOOP:
			_build_loop_detail(cmd)
		MapEventCommand.TYPE_BREAK_LOOP:
			var bl := Label.new()
			bl.text = "現在実行中の最も内側の「ループ」処理を中断し、そのループの次のコマンドへ進みます。\n※ループの外で実行された場合は何もせず次のコマンドへ進みます。"
			bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_detail_box.add_child(bl)
		MapEventCommand.TYPE_EXIT_EVENT:
			var exl := Label.new()
			exl.text = "現在実行中のイベント処理をここで直ちに終了します。\n※コモンイベント内で実行した場合は、そのコモンイベントのみを終了して呼び出し元の次のコマンドへ戻ります。"
			exl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_detail_box.add_child(exl)
		MapEventCommand.TYPE_LABEL:
			_build_label_detail(cmd)
		MapEventCommand.TYPE_JUMP_TO_LABEL:
			_build_jump_to_label_detail(cmd)
		MapEventCommand.TYPE_CALL_COMMON_EVENT:
			_build_call_common_event_detail(cmd)
		MapEventCommand.TYPE_COMMENT:
			_build_comment_detail(cmd)
		MapEventCommand.TYPE_CHANGE_FORMATION_ACCESS:
			_build_access_permission_detail(cmd, "メニュー画面でのパーティ並び替えを許可または禁止します。")
		MapEventCommand.TYPE_CHANGE_ACTOR_FORMATION_LOCK:
			_build_change_actor_formation_lock_detail(cmd)
		MapEventCommand.TYPE_CHANGE_MAP_NAME_DISPLAY:
			_build_toggle_flag_detail(cmd, "ON（表示）", "OFF（非表示）", "マップ上部のマップ名ウィンドウの表示ON/OFFを切り替えます（ゲーム開始時はON）。", true)
		MapEventCommand.TYPE_CHANGE_TRANSPARENCY:
			_build_toggle_flag_detail(cmd, "透明にする (ON)", "通常に戻す (OFF)", "プレイヤーキャラクターの透明状態を切り替えます。", false)
		MapEventCommand.TYPE_CHANGE_FOLLOWERS:
			_build_toggle_flag_detail(cmd, "ON（表示）", "OFF（非表示）", "隊列歩行（パーティ追従表示）のON/OFFを切り替えます（ゲーム開始時はOFF）。", true)
		MapEventCommand.TYPE_ERASE_EVENT:
			var erl := Label.new()
			erl.text = "このイベントを一時的に消去（非表示・当たり判定無効）し、以降のコマンド実行を終了します。\nマップを移動したりロードしたりすると元の状態に戻ります。"
			erl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_detail_box.add_child(erl)
		MapEventCommand.TYPE_CHANGE_TILESET:
			_build_change_tileset_detail(cmd)
		MapEventCommand.TYPE_GET_LOCATION_INFO:
			_build_get_location_info_detail(cmd)
		MapEventCommand.TYPE_CHANGE_WINDOW_SKIN:
			_build_change_window_skin_detail(cmd)
		MapEventCommand.TYPE_CHANGE_ACTOR_GRAPHIC:
			_build_change_actor_graphic_detail(cmd)
		MapEventCommand.TYPE_CHANGE_VEHICLE_GRAPHIC:
			_build_change_vehicle_graphic_detail(cmd)
		MapEventCommand.TYPE_SET_EVENT_LOCATION:
			_build_set_event_location_detail(cmd)
		MapEventCommand.TYPE_SET_MOVE_ROUTE:
			_build_set_move_route_detail(cmd)
		MapEventCommand.TYPE_GATHER_FOLLOWERS:
			var gfl := Label.new()
			gfl.text = "隊列の後続メンバーをすべて先頭プレイヤーの現在位置・向きへ集合させ、追従履歴をリセットします。"
			gfl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_detail_box.add_child(gfl)
		MapEventCommand.TYPE_SCROLL_MAP:
			_build_scroll_map_detail(cmd)
		MapEventCommand.TYPE_CHANGE_PANORAMA:
			_build_change_backdrop_detail(cmd, false)
		MapEventCommand.TYPE_CHANGE_FOG:
			_build_change_backdrop_detail(cmd, true)
		MapEventCommand.TYPE_SET_WEATHER:
			_build_set_weather_detail(cmd)
		MapEventCommand.TYPE_FADEOUT_SCREEN:
			_build_fade_screen_detail(cmd, true)
		MapEventCommand.TYPE_FADEIN_SCREEN:
			_build_fade_screen_detail(cmd, false)
		MapEventCommand.TYPE_TINT_SCREEN:
			_build_tint_screen_detail(cmd)
		MapEventCommand.TYPE_FLASH_SCREEN:
			_build_flash_screen_detail(cmd)
		MapEventCommand.TYPE_SHAKE_SCREEN:
			_build_shake_screen_detail(cmd)
		MapEventCommand.TYPE_SHOW_PICTURE:
			_build_show_picture_detail(cmd)
		MapEventCommand.TYPE_MOVE_PICTURE:
			_build_move_picture_detail(cmd)
		MapEventCommand.TYPE_ROTATE_PICTURE:
			_build_rotate_picture_detail(cmd)
		MapEventCommand.TYPE_TINT_PICTURE:
			_build_tint_picture_detail(cmd)
		MapEventCommand.TYPE_ERASE_PICTURE:
			_build_erase_picture_detail(cmd)
		MapEventCommand.TYPE_ENABLE_PICTURE_MASK:
			_build_enable_picture_mask_detail(cmd)
		MapEventCommand.TYPE_SHOW_MASK:
			_build_show_mask_detail(cmd)
		MapEventCommand.TYPE_CLEAR_MASK:
			_build_clear_mask_detail(cmd)
		MapEventCommand.TYPE_QUICK_NOTICE:
			_build_quick_notice_detail(cmd)
		MapEventCommand.TYPE_RECOLLECTION_EFFECT:
			_build_cinema_effect_detail(cmd, "回想シーンの演出（セピア調・周辺減光フレーム）を表示または消去します。")
		MapEventCommand.TYPE_LETTERBOX_EFFECT:
			_build_cinema_effect_detail(cmd, "映画風のシネマスコープ（上下の黒帯）を表示または消去します。")
		MapEventCommand.TYPE_MAP_LIGHT:
			_build_map_light_detail(cmd)
		MapEventCommand.TYPE_SHOW_ANIMATION:
			_build_show_animation_detail(cmd, false)
		MapEventCommand.TYPE_BATTLE_SHOW_ANIMATION:
			_build_show_animation_detail(cmd, true)
		MapEventCommand.TYPE_OPEN_SAVE:
			var sl := Label.new()
			sl.text = "セーブ / ロード画面を直接開きます。\n画面を閉じると次のコマンドへ進みます。"
			sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_detail_box.add_child(sl)
		MapEventCommand.TYPE_AUTO_SAVE:
			var asl := Label.new()
			asl.text = "現在のゲーム状態をオートセーブ用スロットに保存します。\nセーブ禁止状態でも必ず実行されます。"
			asl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_detail_box.add_child(asl)
		MapEventCommand.TYPE_OPERATE_SAVE_DATA:
			_build_operate_save_data_detail(cmd)
		MapEventCommand.TYPE_CHANGE_GOLD:
			_build_change_gold_detail(cmd)
		MapEventCommand.TYPE_CHANGE_NAME:
			_build_change_actor_text_detail(cmd, "新しい名前:", "変更後の名前", "指定した味方（文字列変数参照時はID/名前一致、該当なし・敵はスルー）の名前を変更します。")
		MapEventCommand.TYPE_CHANGE_TITLE:
			_build_change_actor_text_detail(cmd, "新しい肩書き:", "変更後の肩書き（空でクリア可）", "指定した味方（文字列変数参照時はID/名前一致、該当なし・敵はスルー）の肩書きを変更します。")
		MapEventCommand.TYPE_CHANGE_STAT:
			_build_change_stat_detail(cmd)
		MapEventCommand.TYPE_CHANGE_EQUIP:
			_build_change_equip_detail(cmd)
		MapEventCommand.TYPE_WAIT:
			_add_labeled_spin("待機フレーム (60=1秒):", float(maxi(0, int(cmd.get("frames", 60)))), 0.0, 36000.0, 1.0, func(v: float) -> void:
				cmd["frames"] = int(v)
			)
		MapEventCommand.TYPE_STOP_SE:
			var sl_se := Label.new()
			sl_se.text = "現在再生中のすべてのSEを即座に停止します。"
			sl_se.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_detail_box.add_child(sl_se)
		MapEventCommand.TYPE_FADEOUT_BGM:
			_add_labeled_spin("フェードアウト時間 (秒):", maxf(0.0, float(cmd.get("duration_sec", 1.0))), 0.0, 60.0, 0.1, func(v: float) -> void:
				cmd["duration_sec"] = v
			)
		MapEventCommand.TYPE_FADEOUT_BGS:
			_add_labeled_spin("フェードアウト時間 (秒):", maxf(0.0, float(cmd.get("duration_sec", 1.0))), 0.0, 60.0, 0.1, func(v: float) -> void:
				cmd["duration_sec"] = v
			)
		MapEventCommand.TYPE_SAVE_BGM:
			var sl_save := Label.new()
			sl_save.text = "現在再生中のBGMと再生位置を一時保存します（「BGMの再開」で復帰できます）。"
			sl_save.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_detail_box.add_child(sl_save)
		MapEventCommand.TYPE_REPLAY_BGM:
			var sl_rep := Label.new()
			sl_rep.text = "「BGMの保存」で保存したBGMを再生位置から再開します。"
			sl_rep.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_detail_box.add_child(sl_rep)
		MapEventCommand.TYPE_CONTROL_TIMER:
			_build_control_timer_detail(cmd)
		MapEventCommand.TYPE_BATTLE_CHANGE_HP:
			_build_battle_change_hp_detail(cmd)
		MapEventCommand.TYPE_BATTLE_CHANGE_MP:
			_build_battle_change_mp_detail(cmd)
		MapEventCommand.TYPE_BATTLE_CHANGE_TP:
			_build_battle_change_tp_detail(cmd)
		MapEventCommand.TYPE_BATTLE_CHANGE_STATUS:
			_build_battle_change_status_detail(cmd)
		MapEventCommand.TYPE_BATTLE_CHANGE_FIELD:
			_build_battle_change_field_detail(cmd)
		MapEventCommand.TYPE_BATTLE_FULL_RECOVER:
			_add_battle_target_selector(cmd)
			var bfr_note := Label.new()
			bfr_note.text = "対象バトラーのHP・MP・TP・状態異常を全回復します。"
			bfr_note.modulate = Color(0.80, 0.88, 0.96)
			bfr_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_detail_box.add_child(bfr_note)
		MapEventCommand.TYPE_BATTLE_ABORT:
			_add_labeled_option("終了結果:", MapEventCommand.BATTLE_ABORT_RESULT_OPTIONS, str(cmd.get("result", "abort")), func(val: String) -> void:
				cmd["result"] = val
			)
			var ba_note := Label.new()
			ba_note.text = "戦闘イベントを終了し、指定した結果（中断 / 勝利 / 敗北 / 引き分け）でバトルを終了します。"
			ba_note.modulate = Color(0.80, 0.88, 0.96)
			ba_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_detail_box.add_child(ba_note)
		MapEventCommand.TYPE_BATTLE_ENEMY_APPEAR:
			_build_battle_enemy_appear_detail(cmd)
		MapEventCommand.TYPE_BATTLE_ENEMY_TRANSFORM:
			_build_battle_enemy_transform_detail(cmd)
		MapEventCommand.TYPE_BATTLE_FORCE_ACTION:
			_build_battle_force_action_detail(cmd)

	_is_rebuilding = false


# ============================================================================
# 共通フォームヘルパー
# ============================================================================

func _add_labeled_line(label_txt: String, initial: String, on_change: Callable, placeholder: String = "") -> LineEdit:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_detail_box.add_child(row)
	var lbl := Label.new()
	lbl.text = label_txt
	lbl.custom_minimum_size = Vector2(160, 0)
	row.add_child(lbl)
	var edit := LineEdit.new()
	edit.text = initial
	edit.placeholder_text = placeholder
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.text_changed.connect(func(t: String) -> void:
		if _is_rebuilding:
			return
		on_change.call(t)
		_mark_changed()
		_refresh_list()
	)
	row.add_child(edit)
	return edit


func _build_operate_save_data_detail(cmd: Dictionary) -> void:
	var note := Label.new()
	note.text = "指定した通常セーブデータまたはエクストラセーブ (system_save.json) 内のフラグ・変数を直接書き換えます。\n現在プレイ中のメモリ上の値は変更しません。未セーブ・読み込み失敗・範囲外の通常スロットは安全にスルーされます。"
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.modulate = Color(0.82, 0.88, 0.96)
	_detail_box.add_child(note)

	var max_slots := MapRuntimeSession.SAVE_SLOT_COUNT
	if _system_db != null:
		max_slots = clampi(int(_system_db.save_file_count), 4, 100)

	var target_opts: Array = []
	for s_i in range(1, max_slots + 1):
		target_opts.append({ "id": "slot:%d" % s_i, "label": "スロット %d" % s_i })
	target_opts.append({ "id": "extra", "label": "エクストラセーブ (system_save.json)" })

	var cur_target_kind := str(cmd.get("target_kind", "slot"))
	var cur_slot_idx := int(cmd.get("slot_idx", 1))
	var cur_target_id := "extra" if cur_target_kind == "extra" else ("slot:%d" % cur_slot_idx)
	if cur_target_kind != "extra" and (cur_slot_idx < 1 or cur_slot_idx > max_slots):
		target_opts.insert(0, { "id": cur_target_id, "label": "(範囲外) スロット %d" % cur_slot_idx })

	_add_labeled_option("対象セーブデータ:", target_opts, cur_target_id, func(val: String) -> void:
		if val == "extra":
			cmd["target_kind"] = "extra"
		else:
			cmd["target_kind"] = "slot"
			cmd["slot_idx"] = int(val.trim_prefix("slot:"))
	)

	var cur_op := str(cmd.get("op_kind", "flag"))
	_add_labeled_option("操作種別:", MapEventCommand.SAVE_DATA_OP_OPTIONS, cur_op, func(val: String) -> void:
		cmd["op_kind"] = val
		_rebuild_detail()
	)

	match cur_op:
		"flag":
			_add_named_db_key_option("対象フラグ:", _flag_name_db, "フラグ名DB", str(cmd.get("flag_key", "1")), func(k: String) -> void:
				cmd["flag_key"] = k
			)
			var flag_val_opts: Array = [
				{ "id": "on", "label": "ON" },
				{ "id": "off", "label": "OFF" },
			]
			var cur_fv := "on" if bool(cmd.get("flag_value", true)) else "off"
			_add_labeled_option("設定値:", flag_val_opts, cur_fv, func(val: String) -> void:
				cmd["flag_value"] = (val == "on")
			)
		"int_var":
			_add_named_db_key_option("対象通常変数:", _int_var_name_db, "通常変数名DB", str(cmd.get("int_var_key", "1")), func(k: String) -> void:
				cmd["int_var_key"] = k
			)
			_add_labeled_spin("設定値 (整数):", float(int(cmd.get("int_value", 0))), float(MapRuntimeSession.INT_VAR_MIN), float(MapRuntimeSession.INT_VAR_MAX), 1.0, func(v: float) -> void:
				cmd["int_value"] = int(v)
			)
		"float_var":
			_add_named_db_key_option("対象小数点変数:", _float_var_name_db, "小数点変数名DB", str(cmd.get("float_var_key", "1")), func(k: String) -> void:
				cmd["float_var_key"] = k
			)
			_add_labeled_spin("設定値 (小数点):", float(cmd.get("float_value", 0.0)), MapRuntimeSession.FLOAT_VAR_MIN, MapRuntimeSession.FLOAT_VAR_MAX, 0.0001, func(v: float) -> void:
				cmd["float_value"] = v
			)
		"string_var":
			_add_named_db_key_option("対象文字列変数:", _string_var_name_db, "文字列変数名DB", str(cmd.get("string_var_key", "1")), func(k: String) -> void:
				cmd["string_var_key"] = k
			)
			var str_row := HBoxContainer.new()
			str_row.add_theme_constant_override("separation", 8)
			_detail_box.add_child(str_row)
			var str_lbl := Label.new()
			str_lbl.text = "設定値 (文字列):"
			str_lbl.custom_minimum_size = Vector2(180, 0)
			str_row.add_child(str_lbl)
			var str_edit := LineEdit.new()
			str_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			str_edit.text = str(cmd.get("string_value", ""))
			str_edit.text_changed.connect(func(new_txt: String) -> void:
				if _is_rebuilding:
					return
				cmd["string_value"] = new_txt
				_mark_changed()
				_refresh_list()
			)
			str_row.add_child(str_edit)


func _add_labeled_option(label_txt: String, options: Array, current_id: String, on_change: Callable) -> OptionButton:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_detail_box.add_child(row)
	var lbl := Label.new()
	lbl.text = label_txt
	lbl.custom_minimum_size = Vector2(160, 0)
	row.add_child(lbl)
	var opt := OptionButton.new()
	opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opt.clip_text = true
	var sel := 0
	for i in range(options.size()):
		opt.add_item(str(options[i]["label"]), i)
		if str(options[i]["id"]) == current_id:
			sel = i
	if not options.is_empty():
		opt.select(sel)
	opt.item_selected.connect(func(idx: int) -> void:
		if _is_rebuilding or idx < 0 or idx >= options.size():
			return
		on_change.call(str(options[idx]["id"]))
		_mark_changed()
		_refresh_list()
	)
	row.add_child(opt)
	return opt


func _add_labeled_spin(
		label_txt: String,
		init_val: float,
		min_val: float,
		max_val: float,
		step_val: float,
		on_change: Callable) -> SpinBox:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_detail_box.add_child(row)

	var lbl := Label.new()
	lbl.text = label_txt
	lbl.custom_minimum_size = Vector2(180, 0)
	row.add_child(lbl)

	var spin := SpinBox.new()
	spin.min_value = min_val
	spin.max_value = max_val
	spin.step = step_val
	spin.value = init_val
	spin.custom_minimum_size = Vector2(140, 0)
	spin.value_changed.connect(func(v: float) -> void:
		if _is_rebuilding:
			return
		on_change.call(v)
		_mark_changed()
		_refresh_list()
	)
	row.add_child(spin)
	return spin


## フラグ名DB・各種変数名DBを参照して選択するドロップダウンを構築する
func _add_named_db_key_option(
		label_txt: String,
		db_obj: Object,
		db_label: String,
		current_key: String,
		on_change: Callable) -> void:
	var options: Array = []
	var has_current := false
	if db_obj != null and db_obj.get("entries") is Array:
		var arr: Array = db_obj.get("entries")
		for entry in arr:
			if entry == null:
				continue
			var kid := str(entry.get("key_id")).strip_edges()
			if kid.is_empty():
				continue
			var dname := str(entry.get("display_name")).strip_edges()
			var lbl := "%s : %s" % [kid, dname] if not dname.is_empty() else kid
			options.append({ "id": kid, "label": lbl })
			if kid == current_key:
				has_current = true

	if options.is_empty():
		var warn := Label.new()
		warn.text = "※%s に項目が登録されていません。データベースエディターの「%s」タブで登録してください。" % [db_label, db_label]
		warn.modulate = Color(1.0, 0.78, 0.45)
		warn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_detail_box.add_child(warn)
		if not current_key.is_empty():
			options.append({ "id": current_key, "label": "(未登録) %s" % current_key })
		else:
			options.append({ "id": "1", "label": "(未登録) 1" })
	elif not current_key.is_empty() and not has_current:
		options.push_front({ "id": current_key, "label": "(DB未登録の既存値) %s" % current_key })

	var effective_key := current_key if not current_key.is_empty() else str(options[0]["id"])
	if effective_key != current_key:
		on_change.call(effective_key)
	_add_labeled_option(label_txt, options, effective_key, on_change)


func _build_ally_options(include_leader_option: bool = true) -> Array:
	var actor_opts: Array = []
	if include_leader_option:
		actor_opts.append({ "id": "", "label": "パーティ先頭の味方" })
	if _battler_db != null:
		for b: BattlerData in _battler_db.battlers:
			if b != null and b.is_ally:
				actor_opts.append({ "id": b.battler_id, "label": "%s (%s)" % [b.display_name, b.battler_id] })
	return actor_opts


func _add_party_target_selector(cmd: Dictionary) -> void:
	var scope := str(cmd.get("target_scope", "all"))
	_add_labeled_option("対象:", [
		{ "id": "all", "label": "パーティ全員" },
		{ "id": "actor", "label": "対象の味方単体" },
	], scope, func(val: String) -> void:
		cmd["target_scope"] = val
		_rebuild_detail()
	)
	if scope == "actor":
		var actor_opts := _build_ally_options(true)
		_add_labeled_option("対象の味方:", actor_opts, str(cmd.get("actor_id", "")), func(val: String) -> void:
			cmd["actor_id"] = val
		)


# ============================================================================
# 個別コマンド詳細フォーム
# ============================================================================

func _ensure_charachip_picker_dialog() -> CharachipPickerDialog:
	if _charachip_picker_dialog == null:
		_charachip_picker_dialog = CharachipPickerDialog.new()
		add_child(_charachip_picker_dialog)
	return _charachip_picker_dialog


func _build_show_text_detail(cmd: Dictionary) -> void:
	_add_labeled_line("話者名 (空=対象味方名またはイベント名):", str(cmd.get("speaker", "")), func(t: String) -> void:
		cmd["speaker"] = t
	, "空欄の場合は対象味方名またはイベント名を使用")

	var cur_src_type := str(cmd.get("face_source_type", MapEventCommand.TEXT_FACE_SOURCE_ACTOR)).strip_edges()
	if not cur_src_type in [
		MapEventCommand.TEXT_FACE_SOURCE_ACTOR,
		MapEventCommand.TEXT_FACE_SOURCE_FACE_DB,
		MapEventCommand.TEXT_FACE_SOURCE_CHARACHIP,
	]:
		cur_src_type = MapEventCommand.TEXT_FACE_SOURCE_ACTOR

	var src_opts: Array = []
	for so in MapEventCommand.TEXT_FACE_SOURCE_OPTIONS:
		src_opts.append({ "id": str(so["id"]), "label": str(so["label"]) })
	_add_labeled_option("表示顔画像:", src_opts, cur_src_type, func(val: String) -> void:
		cmd["face_source_type"] = val
		_rebuild_detail()
	)

	var prev_row := HBoxContainer.new()
	prev_row.add_theme_constant_override("separation", 10)
	var prev_spacer := Control.new()
	prev_spacer.custom_minimum_size = Vector2(160, 0)
	prev_row.add_child(prev_spacer)
	var prev_box := CharachipPickerDialog.create_preview_box(Vector2(64, 64))
	var prev_panel: PanelContainer = prev_box["panel"]
	var prev_tex_rect: TextureRect = prev_box["texture_rect"]
	var prev_empty_lbl: Label = prev_box["empty_label"]
	prev_row.add_child(prev_panel)
	var prev_note := Label.new()
	prev_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prev_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prev_note.modulate = Color(0.80, 0.88, 0.96)
	prev_row.add_child(prev_note)

	var update_face_preview := func() -> void:
		if not is_instance_valid(prev_tex_rect) or not is_instance_valid(prev_empty_lbl):
			return
		var tex := FaceGraphicHelper.resolve_message_face_texture(cmd, _battler_db, _face_graphic_db)
		if tex != null:
			prev_tex_rect.texture = tex
			prev_tex_rect.visible = true
			prev_empty_lbl.visible = false
		else:
			prev_tex_rect.texture = null
			prev_tex_rect.visible = false
			prev_empty_lbl.text = "非表示"
			prev_empty_lbl.visible = true

	match cur_src_type:
		MapEventCommand.TEXT_FACE_SOURCE_ACTOR:
			var actor_opts: Array = [{ "id": "", "label": "なし（顔画像を表示しない）" }]
			if _battler_db != null:
				for b: BattlerData in _battler_db.battlers:
					if b != null and b.is_ally and not b.battler_id.is_empty():
						actor_opts.append({ "id": b.battler_id, "label": "%s (%s)" % [b.display_name, b.battler_id] })
			var cur_aid := str(cmd.get("face_actor_id", "")).strip_edges()
			var found_aid := false
			for ao in actor_opts:
				if str(ao["id"]) == cur_aid:
					found_aid = true
					break
			if not cur_aid.is_empty() and not found_aid:
				actor_opts.append({ "id": cur_aid, "label": "(未登録) %s" % cur_aid })
			_add_labeled_option("対象味方（バトラー）:", actor_opts, cur_aid, func(val: String) -> void:
				cmd["face_actor_id"] = val
				update_face_preview.call()
			)
			prev_note.text = "バトラーDB（味方）の「顔画像マップ」（未指定時は歩行画像）を表示します。"

		MapEventCommand.TEXT_FACE_SOURCE_FACE_DB:
			var face_opts: Array = [{ "id": "", "label": "なし（顔画像を表示しない）" }]
			if _face_graphic_db != null:
				for f: FaceGraphicData in _face_graphic_db.entries:
					if f != null and not f.face_id.is_empty():
						face_opts.append({ "id": f.face_id, "label": "%s (%s)" % [f.display_name, f.face_id] })
			var cur_fid := str(cmd.get("face_graphic_id", "")).strip_edges()
			var found_fid := false
			for fo in face_opts:
				if str(fo["id"]) == cur_fid:
					found_fid = true
					break
			if not cur_fid.is_empty() and not found_fid:
				face_opts.append({ "id": cur_fid, "label": "(未登録) %s" % cur_fid })
			_add_labeled_option("顔画像（顔画像設定DB）:", face_opts, cur_fid, func(val: String) -> void:
				cmd["face_graphic_id"] = val
				update_face_preview.call()
			)
			prev_note.text = "顔画像設定DBに登録された顔画像を直接表示します。"

		MapEventCommand.TEXT_FACE_SOURCE_CHARACHIP:
			var chip_paths := MapViewNode.list_charachip_paths()
			var cur_chip := str(cmd.get("face_charachip_path", "")).strip_edges()
			if not cur_chip.is_empty() and not chip_paths.has(cur_chip):
				chip_paths.push_back(cur_chip)
			var chip_opts: Array = [{ "id": "", "label": "なし（顔画像を表示しない）" }]
			for cp: String in chip_paths:
				chip_opts.append({ "id": cp, "label": MapViewNode.format_asset_display_name(cp) })
			var chip_opt_btn := _add_labeled_option("歩行画像（charachip）:", chip_opts, cur_chip, func(val: String) -> void:
				cmd["face_charachip_path"] = val
				update_face_preview.call()
			)
			var pick_btn := Button.new()
			pick_btn.text = "画像から選ぶ..."
			pick_btn.custom_minimum_size = Vector2(130, 0)
			pick_btn.pressed.connect(func() -> void:
				var picker := _ensure_charachip_picker_dialog()
				var latest_paths := MapViewNode.list_charachip_paths()
				var latest_cur := str(cmd.get("face_charachip_path", "")).strip_edges()
				if not latest_cur.is_empty() and not latest_paths.has(latest_cur):
					latest_paths.push_back(latest_cur)
				picker.open_picker(
					latest_paths,
					latest_cur,
					true,
					MapEventData.Direction.DOWN,
					"表示顔画像 歩行画像選択",
					func(picked_path: String) -> void:
						cmd["face_charachip_path"] = picked_path
						_mark_changed()
						_refresh_list()
						_rebuild_detail()
				)
			)
			if chip_opt_btn != null and chip_opt_btn.get_parent() is HBoxContainer:
				chip_opt_btn.get_parent().add_child(pick_btn)
			prev_note.text = "graphics/charachip の歩行画像（正面）を顔画像枠へ直接表示します。"

	_detail_box.add_child(prev_row)
	update_face_preview.call()

	var pos_opts: Array = []
	for p in MapEventCommand.TEXT_POSITION_OPTIONS:
		pos_opts.append({ "id": str(p["id"]), "label": str(p["label"]) })
	_add_labeled_option("表示位置:", pos_opts, str(int(cmd.get("position", 0))), func(val: String) -> void:
		cmd["position"] = int(val)
	)

	var win_opts: Array = []
	for w in MapEventCommand.TEXT_WINDOW_STYLE_OPTIONS:
		win_opts.append({ "id": str(w["id"]), "label": str(w["label"]) })
	_add_labeled_option("表示種別:", win_opts, str(int(cmd.get("window_style", 0))), func(val: String) -> void:
		cmd["window_style"] = int(val)
	)

	var lbl := Label.new()
	lbl.text = "本文（展開: \\V[id]=通常変数 / \\F[id]=小数 / \\S[id]=文字列 / \\B[id]=フラグ / \\SV[1..5]=セルフ変数 / \\SB[1..5]=セルフフラグ / \\G=所持金）:"
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(lbl)

	var te := TextEdit.new()
	te.custom_minimum_size = Vector2(0, 150)
	te.text = str(cmd.get("text", ""))
	te.text_changed.connect(func() -> void:
		if _is_rebuilding:
			return
		cmd["text"] = te.text
		_mark_changed()
		_refresh_list()
	)
	_detail_box.add_child(te)


func _build_transfer_player_detail(cmd: Dictionary) -> void:
	var map_opts: Array = [{ "id": "", "label": "(同一マップ内移動)" }]
	for me: Dictionary in DatabaseStorage.list_map_entries():
		var mid := str(me.get("map_id", ""))
		var mname := str(me.get("map_name", mid))
		map_opts.append({ "id": mid, "label": "%s [%s]" % [mname, mid] })
	var cur_mid := str(cmd.get("map_id", ""))
	var has_cur := false
	for mo in map_opts:
		if str(mo["id"]) == cur_mid:
			has_cur = true
			break
	if not cur_mid.is_empty() and not has_cur:
		map_opts.append({ "id": cur_mid, "label": "(未登録マップ) %s" % cur_mid })

	_add_labeled_option("移動先マップ:", map_opts, cur_mid, func(val: String) -> void:
		cmd["map_id"] = val
	)
	var coord_section := HBoxContainer.new()
	coord_section.add_theme_constant_override("separation", 10)
	_detail_box.add_child(coord_section)

	var coord_inputs := VBoxContainer.new()
	coord_inputs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coord_inputs.add_theme_constant_override("separation", 6)
	coord_section.add_child(coord_inputs)

	var x_row := HBoxContainer.new()
	x_row.add_theme_constant_override("separation", 8)
	coord_inputs.add_child(x_row)
	var x_lbl := Label.new()
	x_lbl.text = "移動先 X座標:"
	x_lbl.custom_minimum_size = Vector2(140, 0)
	x_row.add_child(x_lbl)
	var x_spin := SpinBox.new()
	x_spin.min_value = 0.0
	x_spin.max_value = 999.0
	x_spin.step = 1.0
	x_spin.value = float(int(cmd.get("target_x", 0)))
	x_spin.custom_minimum_size = Vector2(110, 0)
	x_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	x_spin.value_changed.connect(func(v: float) -> void:
		if _is_rebuilding:
			return
		cmd["target_x"] = int(v)
		_mark_changed()
		_refresh_list()
	)
	x_row.add_child(x_spin)

	var y_row := HBoxContainer.new()
	y_row.add_theme_constant_override("separation", 8)
	coord_inputs.add_child(y_row)
	var y_lbl := Label.new()
	y_lbl.text = "移動先 Y座標:"
	y_lbl.custom_minimum_size = Vector2(140, 0)
	y_row.add_child(y_lbl)
	var y_spin := SpinBox.new()
	y_spin.min_value = 0.0
	y_spin.max_value = 999.0
	y_spin.step = 1.0
	y_spin.value = float(int(cmd.get("target_y", 0)))
	y_spin.custom_minimum_size = Vector2(110, 0)
	y_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	y_spin.value_changed.connect(func(v: float) -> void:
		if _is_rebuilding:
			return
		cmd["target_y"] = int(v)
		_mark_changed()
		_refresh_list()
	)
	y_row.add_child(y_spin)

	var pick_map_btn := Button.new()
	pick_map_btn.text = "マップを見ながら指定..."
	pick_map_btn.custom_minimum_size = Vector2(176, 56)
	pick_map_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pick_map_btn.tooltip_text = "マップを表示してマスをクリック／タップし、「確定」ボタンで移動先座標を指定します"
	pick_map_btn.pressed.connect(func() -> void:
		if _map_pos_picker == null:
			return
		var init_mid := str(cmd.get("map_id", ""))
		var init_pos := Vector2i(int(cmd.get("target_x", 0)), int(cmd.get("target_y", 0)))
		var ctx := {
			"current_map_id": _current_map_id,
			"current_map_data": _current_map_data,
			"current_tileset_data": _current_tileset_data,
			"tileset_db": _tileset_db,
		}
		var on_confirmed := func(picked_map_id: String, picked_pos: Vector2i) -> void:
			cmd["map_id"] = picked_map_id
			cmd["target_x"] = picked_pos.x
			cmd["target_y"] = picked_pos.y
			_mark_changed()
			_refresh_list()
			_rebuild_detail()
		_map_pos_picker.open_picker(init_mid, init_pos, on_confirmed, ctx)
	)
	coord_section.add_child(pick_map_btn)
	var dir_opts: Array = []
	for d in MapEventCommand.TRANSFER_DIRECTION_OPTIONS:
		dir_opts.append({ "id": str(d["id"]), "label": str(d["label"]) })
	_add_labeled_option("移動後の向き:", dir_opts, str(int(cmd.get("direction", -1))), func(val: String) -> void:
		cmd["direction"] = int(val)
	)
	var resolved_tr := _ScreenTransitionHelper.resolve_transfer_transition(cmd)
	var cur_tr_type := int(resolved_tr["transition_type"])
	var cur_r := int(resolved_tr["color_r"])
	var cur_g := int(resolved_tr["color_g"])
	var cur_b := int(resolved_tr["color_b"])
	var tr_opts := _ScreenTransitionHelper.get_string_id_options(false)
	_add_labeled_option("暗転・切り替え演出:", tr_opts, str(cur_tr_type), func(val: String) -> void:
		cmd["transition_type"] = _ScreenTransitionHelper.clamp_transition_type(int(val))
		if not cmd.has("color_r"):
			cmd["color_r"] = cur_r
		if not cmd.has("color_g"):
			cmd["color_g"] = cur_g
		if not cmd.has("color_b"):
			cmd["color_b"] = cur_b
	)
	_add_rgb_color_fields(cmd, "color_r", "color_g", "color_b", cur_r, cur_g, cur_b, func() -> void:
		if not cmd.has("transition_type"):
			cmd["transition_type"] = cur_tr_type
	)


func _build_set_vehicle_location_detail(cmd: Dictionary) -> void:
	_add_labeled_option("乗り物の種別:", MapEventCommand.VEHICLE_TYPE_OPTIONS, str(cmd.get("vehicle_type", "ship")), func(val: String) -> void:
		cmd["vehicle_type"] = val
	)
	var mode := str(cmd.get("mode", "direct")).strip_edges()
	if not mode in ["direct", "variable", "remove"]:
		mode = "direct"
		cmd["mode"] = mode
	_add_labeled_option("設定モード:", MapEventCommand.VEHICLE_LOCATION_MODE_OPTIONS, mode, func(val: String) -> void:
		cmd["mode"] = val
		_rebuild_detail()
	)

	match mode:
		"remove":
			var note := Label.new()
			note.text = "指定した乗り物をマップ上から取り除きます。\n※該当乗り物に乗船中だった場合は徒歩状態に戻ります。"
			note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			note.modulate = Color(0.82, 0.90, 0.98)
			_detail_box.add_child(note)

		"variable":
			_add_named_db_key_option("マップID (通常変数):", _int_var_name_db, "通常変数名DB", str(cmd.get("map_id_var_key", "1")), func(val: String) -> void:
				cmd["map_id_var_key"] = val
			)
			_add_named_db_key_option("X座標 (通常変数):", _int_var_name_db, "通常変数名DB", str(cmd.get("x_var_key", "1")), func(val: String) -> void:
				cmd["x_var_key"] = val
			)
			_add_named_db_key_option("Y座標 (通常変数):", _int_var_name_db, "通常変数名DB", str(cmd.get("y_var_key", "1")), func(val: String) -> void:
				cmd["y_var_key"] = val
			)
			var entries := DatabaseStorage.list_map_entries()
			var map_ref_lines := PackedStringArray()
			for i in range(entries.size()):
				var me := entries[i]
				map_ref_lines.push_back("%d: %s [%s]" % [i + 1, str(me.get("map_name", "")), str(me.get("map_id", ""))])
			var vnote := Label.new()
			vnote.text = "※マップID変数には1始まりの整数を指定してください。\n現在のマップ番号一覧: %s" % " / ".join(map_ref_lines)
			vnote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			vnote.modulate = Color(0.75, 0.88, 0.98)
			_detail_box.add_child(vnote)

		_: # "direct"
			var entries := DatabaseStorage.list_map_entries()
			var cur_mid_int := int(cmd.get("map_id_int", 1))
			if cur_mid_int <= 0 and not str(cmd.get("map_id", "")).strip_edges().is_empty():
				cur_mid_int = DatabaseStorage.get_map_numeric_id(str(cmd.get("map_id", "")))
			cur_mid_int = maxi(1, cur_mid_int)
			cmd["map_id_int"] = cur_mid_int

			# マップ選択ドロップダウン（整数マップIDと連動）
			var map_opts: Array = []
			for i in range(entries.size()):
				var me := entries[i]
				var num_id := i + 1
				var mid := str(me.get("map_id", ""))
				var mname := str(me.get("map_name", mid))
				map_opts.append({ "id": str(num_id), "label": "%d: %s [%s]" % [num_id, mname, mid] })
			if cur_mid_int > entries.size():
				map_opts.append({ "id": str(cur_mid_int), "label": "%d: (未登録マップID)" % cur_mid_int })
			_add_labeled_option("対象マップ (参照):", map_opts, str(cur_mid_int), func(val: String) -> void:
				var nid := maxi(1, int(val))
				cmd["map_id_int"] = nid
				cmd["map_id"] = DatabaseStorage.resolve_map_id_from_numeric_id(nid)
				_rebuild_detail()
			)

			var coord_section := HBoxContainer.new()
			coord_section.add_theme_constant_override("separation", 10)
			_detail_box.add_child(coord_section)

			var coord_inputs := VBoxContainer.new()
			coord_inputs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			coord_inputs.add_theme_constant_override("separation", 6)
			coord_section.add_child(coord_inputs)

			var m_row := HBoxContainer.new()
			m_row.add_theme_constant_override("separation", 8)
			coord_inputs.add_child(m_row)
			var m_lbl := Label.new()
			m_lbl.text = "マップID (整数):"
			m_lbl.custom_minimum_size = Vector2(140, 0)
			m_row.add_child(m_lbl)
			var m_spin := SpinBox.new()
			m_spin.min_value = 1.0
			m_spin.max_value = 9999.0
			m_spin.step = 1.0
			m_spin.value = float(cur_mid_int)
			m_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			m_spin.value_changed.connect(func(v: float) -> void:
				if _is_rebuilding:
					return
				var nid := maxi(1, int(v))
				cmd["map_id_int"] = nid
				cmd["map_id"] = DatabaseStorage.resolve_map_id_from_numeric_id(nid)
				_mark_changed()
				_refresh_list()
			)
			m_row.add_child(m_spin)

			var x_row := HBoxContainer.new()
			x_row.add_theme_constant_override("separation", 8)
			coord_inputs.add_child(x_row)
			var x_lbl := Label.new()
			x_lbl.text = "X座標 (整数):"
			x_lbl.custom_minimum_size = Vector2(140, 0)
			x_row.add_child(x_lbl)
			var x_spin := SpinBox.new()
			x_spin.min_value = 0.0
			x_spin.max_value = 999.0
			x_spin.step = 1.0
			x_spin.value = float(maxi(0, int(cmd.get("target_x", 0))))
			x_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			x_spin.value_changed.connect(func(v: float) -> void:
				if _is_rebuilding:
					return
				cmd["target_x"] = maxi(0, int(v))
				_mark_changed()
				_refresh_list()
			)
			x_row.add_child(x_spin)

			var y_row := HBoxContainer.new()
			y_row.add_theme_constant_override("separation", 8)
			coord_inputs.add_child(y_row)
			var y_lbl := Label.new()
			y_lbl.text = "Y座標 (整数):"
			y_lbl.custom_minimum_size = Vector2(140, 0)
			y_row.add_child(y_lbl)
			var y_spin := SpinBox.new()
			y_spin.min_value = 0.0
			y_spin.max_value = 999.0
			y_spin.step = 1.0
			y_spin.value = float(maxi(0, int(cmd.get("target_y", 0))))
			y_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			y_spin.value_changed.connect(func(v: float) -> void:
				if _is_rebuilding:
					return
				cmd["target_y"] = maxi(0, int(v))
				_mark_changed()
				_refresh_list()
			)
			y_row.add_child(y_spin)

			var pick_btn := Button.new()
			pick_btn.text = "マップを見ながら指定..."
			pick_btn.custom_minimum_size = Vector2(176, 68)
			pick_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			pick_btn.pressed.connect(func() -> void:
				if _map_pos_picker == null:
					return
				var init_mid := DatabaseStorage.resolve_map_id_from_numeric_id(int(cmd.get("map_id_int", 1)))
				if init_mid.is_empty():
					init_mid = DatabaseStorage.get_default_start_map_id()
				var init_pos := Vector2i(maxi(0, int(cmd.get("target_x", 0))), maxi(0, int(cmd.get("target_y", 0))))
				var ctx := {
					"dialog_title": "乗り物の配置先をマップから指定",
					"map_label": "配置先マップ:",
					"allow_same_map_option": false,
					"current_map_id": _current_map_id,
					"current_map_data": _current_map_data,
					"current_tileset_data": _current_tileset_data,
					"tileset_db": _tileset_db,
				}
				_map_pos_picker.open_picker(init_mid, init_pos, func(picked_map_id: String, picked_pos: Vector2i) -> void:
					cmd["map_id"] = picked_map_id
					cmd["map_id_int"] = maxi(1, DatabaseStorage.get_map_numeric_id(picked_map_id))
					cmd["target_x"] = picked_pos.x
					cmd["target_y"] = picked_pos.y
					_mark_changed()
					_refresh_list()
					_rebuild_detail()
				, ctx)
			)
			coord_section.add_child(pick_btn)


func _build_vehicle_boarding_detail(cmd: Dictionary) -> void:
	_add_labeled_option("乗り物の種別:", MapEventCommand.VEHICLE_TYPE_OPTIONS, str(cmd.get("vehicle_type", "ship")), func(val: String) -> void:
		cmd["vehicle_type"] = val
	)
	var note := Label.new()
	note.text = "■ 挙動:\n・未乗船時（強制乗船）: 乗り物が離れていても現在位置へ呼び寄せて乗船します。\n  - 海上船: 向いている1マス先が「水」タイルの場合のみ、そこへ移動して乗船。\n  - 飛行船: 現在位置が「森」タイルでない場合のみ、その場で乗船。\n・乗船中（降船）: 該当乗り物から降船可能なタイルであれば降船します（不可なら何もしない）。"
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.modulate = Color(0.78, 0.90, 0.98)
	_detail_box.add_child(note)


func _build_staff_roll_detail(cmd: Dictionary) -> void:
	var sr_opts: Array = []
	if _staff_roll_db != null:
		for sr: StaffRollData in _staff_roll_db.staff_rolls:
			if sr != null:
				sr_opts.append({ "id": sr.staff_roll_id, "label": "%s [%s]" % [sr.display_name, sr.staff_roll_id] })
	var cur_id := str(cmd.get("staff_roll_id", ""))
	if sr_opts.is_empty():
		sr_opts.append({ "id": cur_id if not cur_id.is_empty() else "staff_roll_true", "label": "(スタッフロールDB未登録)" })
	else:
		var found := false
		for so in sr_opts:
			if str(so["id"]) == cur_id:
				found = true
				break
		if not found:
			if cur_id.is_empty():
				cur_id = str(sr_opts[0]["id"])
				cmd["staff_roll_id"] = cur_id
			else:
				sr_opts.append({ "id": cur_id, "label": "(未登録) %s" % cur_id })

	_add_labeled_option("対象スタッフロール:", sr_opts, cur_id, func(val: String) -> void:
		cmd["staff_roll_id"] = val
	)
	var sr_bgm_opts := _build_audio_options(_bgm_db, "（変更しない / 現在のBGMを維持）", "（なし / BGMを停止）")
	_add_labeled_option("スタッフロールBGM:", sr_bgm_opts, str(cmd.get("bgm_id", "")), func(val: String) -> void:
		cmd["bgm_id"] = val
	)
	_add_labeled_spin("基本スクロール速度 (px/秒):", float(cmd.get("speed", 52.0)), 8.0, 400.0, 2.0, func(v: float) -> void:
		cmd["speed"] = v
	)

	var skip_opts: Array = []
	for sk in MapEventCommand.STAFF_ROLL_SKIP_OPTIONS:
		skip_opts.append({ "id": str(sk["id"]), "label": str(sk["label"]) })
	var cur_skip := clampi(int(cmd.get("skip_mode", 1)), 0, 2)
	_add_labeled_option("スキップ挙動:", skip_opts, str(cur_skip), func(val: String) -> void:
		cmd["skip_mode"] = int(val)
		_rebuild_detail()
	)
	if cur_skip == 1:
		_add_labeled_spin("早送り倍率 (小数可・例: 2.5):", float(cmd.get("fast_forward_rate", 2.5)), 1.0, 20.0, 0.1, func(v: float) -> void:
			cmd["fast_forward_rate"] = v
		)

	var after_opts: Array = []
	for af in MapEventCommand.STAFF_ROLL_AFTER_OPTIONS:
		after_opts.append({ "id": str(af["id"]), "label": str(af["label"]) })
	_add_labeled_option("終了後挙動:", after_opts, str(int(cmd.get("after_action", 0))), func(val: String) -> void:
		cmd["after_action"] = int(val)
	)

	if not cmd.has("post_commands") or typeof(cmd["post_commands"]) != TYPE_ARRAY:
		cmd["post_commands"] = []
	var post_cmds: Array = cmd["post_commands"]
	var post_btn := Button.new()
	post_btn.text = "一覧の「スタッフロール終了後の処理」行へ移動 (%d件)" % post_cmds.size()
	post_btn.custom_minimum_size = Vector2(0, 36)
	post_btn.pressed.connect(func() -> void:
		_focus_sub_list(post_cmds)
	)
	_detail_box.add_child(post_btn)

	var note := Label.new()
	note.text = "※「終了後ゲーム側タイトルへ」を選んだ場合でも、ここで設定した挿入イベント（クリア後エピローグ会話等）をすべて実行してからタイトル画面へ遷移します。"
	note.modulate = Color(0.75, 0.88, 0.98)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_access_permission_detail(cmd: Dictionary, description: String) -> void:
	_add_labeled_option("設定:", MapEventCommand.ACCESS_PERMISSION_OPTIONS, "allow" if bool(cmd.get("enabled", true)) else "deny", func(val: String) -> void:
		cmd["enabled"] = (val == "allow")
	)
	var note := Label.new()
	note.text = description
	note.modulate = Color(0.80, 0.88, 0.96)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_change_actor_formation_lock_detail(cmd: Dictionary) -> void:
	var ally_opts := _build_ally_options(false)
	if not ally_opts.is_empty():
		var cur_aid := str(cmd.get("actor_id", "")).strip_edges()
		if cur_aid.is_empty():
			cur_aid = str(ally_opts[0]["id"])
			cmd["actor_id"] = cur_aid
		_add_labeled_option("対象の味方:", ally_opts, cur_aid, func(val: String) -> void:
			cmd["actor_id"] = val
		)
	else:
		_add_labeled_line("対象の味方ID:", str(cmd.get("actor_id", "")), func(t: String) -> void:
			cmd["actor_id"] = t.strip_edges()
		)

	_add_labeled_option("設定:", [
		{ "id": "on", "label": "ON（並び替え禁止）" },
		{ "id": "off", "label": "OFF（並び替え可）" },
	], "on" if bool(cmd.get("locked", true)) else "off", func(val: String) -> void:
		cmd["locked"] = (val == "on")
	)
	var note := Label.new()
	note.text = "指定した味方をメニューの「並び替え」で選択・移動不可にします（主人公や重要キャラの固定用）。OFFで解除します。"
	note.modulate = Color(0.80, 0.88, 0.96)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_toggle_flag_detail(cmd: Dictionary, on_label: String, off_label: String, description: String, default_value: bool = true) -> void:
	var opts: Array[Dictionary] = [
		{ "id": "on", "label": on_label },
		{ "id": "off", "label": off_label },
	]
	_add_labeled_option("設定:", opts, "on" if bool(cmd.get("enabled", default_value)) else "off", func(val: String) -> void:
		cmd["enabled"] = (val == "on")
	)
	var note := Label.new()
	note.text = description
	note.modulate = Color(0.80, 0.88, 0.96)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_comment_detail(cmd: Dictionary) -> void:
	var lbl := Label.new()
	lbl.text = "コメント内容（ゲーム実行時は何もしません）:"
	_detail_box.add_child(lbl)
	var edit := TextEdit.new()
	edit.custom_minimum_size = Vector2(0, 140)
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	edit.text = str(cmd.get("text", ""))
	edit.text_changed.connect(func() -> void:
		if _is_rebuilding:
			return
		cmd["text"] = edit.text
		_mark_changed()
		_refresh_list()
	)
	_detail_box.add_child(edit)


## 味方ターゲット指定（直接選択 / 文字列変数参照）共通UIヘルパー
func _add_ally_ref_selector(cmd: Dictionary) -> void:
	var src_type := str(cmd.get("actor_source_type", "actor"))
	_add_labeled_option("対象指定方法:", [
		{ "id": "actor", "label": "味方を直接選択" },
		{ "id": "string_var", "label": "文字列変数で味方を検索" },
	], src_type, func(val: String) -> void:
		cmd["actor_source_type"] = val
		_rebuild_detail()
	)
	if src_type == "string_var":
		_add_named_db_key_option("参照する文字列変数:", _string_var_name_db, "文字列変数名", str(cmd.get("actor_var_key", "1")), func(val: String) -> void:
			cmd["actor_var_key"] = val
		)
	else:
		_add_labeled_option("対象の味方:", _build_ally_options(true), str(cmd.get("actor_id", "")), func(val: String) -> void:
			cmd["actor_id"] = val
		)


func _build_change_gold_detail(cmd: Dictionary) -> void:
	_add_labeled_option("操作:", [
		{ "id": "add", "label": "増やす (+)" },
		{ "id": "sub", "label": "減らす (-)" },
	], str(cmd.get("operation", "add")), func(val: String) -> void:
		cmd["operation"] = val
	)
	var otype := str(cmd.get("operand_type", "const"))
	_add_labeled_option("指定方法:", [
		{ "id": "const", "label": "定数" },
		{ "id": "int_var", "label": "通常変数 (整数)" },
	], otype, func(val: String) -> void:
		cmd["operand_type"] = val
		_rebuild_detail()
	)
	if otype == "int_var":
		_add_named_db_key_option("参照する通常変数:", _int_var_name_db, "通常変数名", str(cmd.get("var_key", "1")), func(val: String) -> void:
			cmd["var_key"] = val
		)
	else:
		_add_labeled_spin("金額 (G):", float(int(cmd.get("amount", 100))), 0.0, 999999999.0, 1.0, func(v: float) -> void:
			cmd["amount"] = int(v)
		)
	var note := Label.new()
	note.text = "システム設定の「所持金上限」〜0 の範囲で自動クランプされます。"
	note.modulate = Color(0.80, 0.88, 0.96)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_change_actor_text_detail(cmd: Dictionary, value_label: String, placeholder: String, description: String) -> void:
	_add_ally_ref_selector(cmd)
	var v_src := str(cmd.get("value_source_type", "const"))
	_add_labeled_option("設定値の指定:", [
		{ "id": "const", "label": "文字列を直接入力" },
		{ "id": "string_var", "label": "文字列変数を参照" },
	], v_src, func(val: String) -> void:
		cmd["value_source_type"] = val
		_rebuild_detail()
	)
	if v_src == "string_var":
		_add_named_db_key_option("値の文字列変数:", _string_var_name_db, "文字列変数名", str(cmd.get("value_var_key", "1")), func(val: String) -> void:
			cmd["value_var_key"] = val
		)
	else:
		_add_labeled_line(value_label, str(cmd.get("value", "")), func(t: String) -> void:
			cmd["value"] = t
		, placeholder)
	var note := Label.new()
	note.text = description
	note.modulate = Color(0.80, 0.88, 0.96)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_change_stat_detail(cmd: Dictionary) -> void:
	_add_party_target_selector(cmd)
	_add_labeled_option("対象能力値:", MapEventCommand.CHANGE_STAT_OPTIONS, str(cmd.get("stat_key", "attack")), func(val: String) -> void:
		cmd["stat_key"] = val
	)
	_add_labeled_option("操作:", [
		{ "id": "add", "label": "増やす (+)" },
		{ "id": "sub", "label": "減らす (-)" },
	], str(cmd.get("operation", "add")), func(val: String) -> void:
		cmd["operation"] = val
	)
	var otype := str(cmd.get("operand_type", "const"))
	_add_labeled_option("指定方法:", [
		{ "id": "const", "label": "定数" },
		{ "id": "int_var", "label": "通常変数 (整数)" },
	], otype, func(val: String) -> void:
		cmd["operand_type"] = val
		_rebuild_detail()
	)
	if otype == "int_var":
		_add_named_db_key_option("参照する通常変数:", _int_var_name_db, "通常変数名", str(cmd.get("var_key", "1")), func(val: String) -> void:
			cmd["var_key"] = val
		)
	else:
		_add_labeled_spin("変化量 (0〜999999):", float(clampi(abs(int(cmd.get("amount", 5))), 0, 999999)), 0.0, 999999.0, 1.0, func(v: float) -> void:
			cmd["amount"] = int(v)
		)


func _build_equipment_slot_options() -> Array[Dictionary]:
	var opts: Array[Dictionary] = []
	if _equipment_slot_db != null:
		for sl: EquipmentSlotData in _equipment_slot_db.slots:
			if sl != null and not sl.slot_id.strip_edges().is_empty():
				var lbl := sl.display_name if not sl.display_name.is_empty() else sl.slot_id
				opts.append({ "id": sl.slot_id, "label": "%s (%s)" % [lbl, sl.slot_id] })
	return opts


func _build_equipment_options_for_slot(slot_id: String) -> Array[Dictionary]:
	var opts: Array[Dictionary] = []
	var clean_slot := slot_id.strip_edges()
	if _equipment_db == null:
		return opts
	for eq: EquipmentData in _equipment_db.equipments:
		if eq == null or eq.equipment_id.strip_edges().is_empty():
			continue
		if not clean_slot.is_empty() and not eq.equipable_slot_ids.has(clean_slot):
			continue
		var lbl := eq.display_name if not eq.display_name.is_empty() else eq.equipment_id
		opts.append({ "id": eq.equipment_id, "label": "%s (%s)" % [lbl, eq.equipment_id] })
	return opts


func _is_equipment_valid_for_slot(equip_id: String, slot_id: String) -> bool:
	var clean_eq := equip_id.strip_edges()
	if clean_eq.is_empty():
		return true
	var clean_slot := slot_id.strip_edges()
	if _equipment_db == null:
		return false
	var eq_data: EquipmentData = _equipment_db.get_equipment_by_id(clean_eq)
	if eq_data == null:
		return false
	if clean_slot.is_empty():
		return true
	return eq_data.equipable_slot_ids.has(clean_slot)


func _build_change_equip_detail(cmd: Dictionary) -> void:
	_add_ally_ref_selector(cmd)

	var slot_opts := _build_equipment_slot_options()
	var cur_slot := str(cmd.get("slot_id", "")).strip_edges()
	if not slot_opts.is_empty():
		var slot_found := false
		for row: Dictionary in slot_opts:
			if str(row["id"]) == cur_slot:
				slot_found = true
				break
		if not slot_found:
			cur_slot = str(slot_opts[0]["id"])
			cmd["slot_id"] = cur_slot
	else:
		slot_opts.append({ "id": "", "label": "（装備スロットDBに未登録）" })
		cur_slot = ""

	_add_labeled_option("対象スロット:", slot_opts, cur_slot, func(val: String) -> void:
		cmd["slot_id"] = val
		var existing_eq := str(cmd.get("equipment_id", "")).strip_edges()
		if not existing_eq.is_empty() and not _is_equipment_valid_for_slot(existing_eq, val):
			cmd["equipment_id"] = ""
		_rebuild_detail()
	)

	var cur_eq := str(cmd.get("equipment_id", "")).strip_edges()
	if not cur_eq.is_empty() and not _is_equipment_valid_for_slot(cur_eq, cur_slot):
		cur_eq = ""
		cmd["equipment_id"] = ""

	var eq_opts: Array[Dictionary] = [{ "id": "", "label": "（装備を外す／未選択）" }]
	for eq_row: Dictionary in _build_equipment_options_for_slot(cur_slot):
		eq_opts.append(eq_row)
	_add_labeled_option("対象装備:", eq_opts, cur_eq, func(val: String) -> void:
		cmd["equipment_id"] = val
	)
	var note := Label.new()
	note.text = "対象が味方でない・文字列変数検索で見つからない・装備不可・未所持の場合は安全にスルーします。外れた旧装備はインベントリへ返却されます。"
	note.modulate = Color(0.80, 0.88, 0.96)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_control_timer_detail(cmd: Dictionary) -> void:
	var op := str(cmd.get("operation", "start"))
	_add_labeled_option("操作:", [
		{ "id": "start", "label": "始動（カウントダウン開始）" },
		{ "id": "stop", "label": "停止（非表示）" },
	], op, func(val: String) -> void:
		cmd["operation"] = val
		_rebuild_detail()
	)
	if op == "start":
		_add_labeled_spin("分 (0〜99):", float(clampi(int(cmd.get("minutes", 1)), 0, 99)), 0.0, 99.0, 1.0, func(v: float) -> void:
			cmd["minutes"] = clampi(int(v), 0, 99)
		)
		_add_labeled_spin("秒 (0〜59):", float(clampi(int(cmd.get("seconds", 0)), 0, 59)), 0.0, 59.0, 1.0, func(v: float) -> void:
			cmd["seconds"] = clampi(int(v), 0, 59)
		)
	var note := Label.new()
	note.text = "画面右上に「MM:SS」形式でタイマーを表示してカウントダウンします（残り10秒以下で赤字表示）。"
	note.modulate = Color(0.80, 0.88, 0.96)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


## 戦闘イベントコマンド共通ターゲット選択UI（味方1〜10 / 敵1〜10 対応）
func _add_battle_target_selector(cmd: Dictionary) -> void:
	var scope := str(cmd.get("target_scope", "ally_index"))
	_add_labeled_option("対象:", MapEventCommand.BATTLE_TARGET_SCOPE_OPTIONS, scope, func(val: String) -> void:
		cmd["target_scope"] = val
		_rebuild_detail()
	)
	if scope == "ally_index" or scope == "enemy_index":
		var prefix := "味方" if scope == "ally_index" else "敵"
		_add_labeled_spin("%s番号 (1〜10):" % prefix, float(clampi(int(cmd.get("target_index", 1)), 1, 10)), 1.0, 10.0, 1.0, func(v: float) -> void:
			cmd["target_index"] = clampi(int(v), 1, 10)
		)


func _build_status_options_for_event(include_empty: bool = false) -> Array:
	var opts: Array = []
	if include_empty:
		opts.append({ "id": "", "label": "（未選択）" })
	if _status_db != null:
		for st: StatusEffectData in _status_db.status_effects:
			if st != null and not st.status_id.strip_edges().is_empty():
				opts.append({ "id": st.status_id, "label": "%s (%s)" % [st.display_name, st.status_id] })
	if opts.is_empty():
		opts.append({ "id": "", "label": "（状態異常DB未登録）" })
	return opts


func _build_battle_change_hp_detail(cmd: Dictionary) -> void:
	_add_battle_target_selector(cmd)
	var op := str(cmd.get("operation", "sub"))
	_add_labeled_option("操作:", [
		{ "id": "add", "label": "増やす (+)" },
		{ "id": "sub", "label": "減らす (-)" },
	], op, func(val: String) -> void:
		cmd["operation"] = val
		_rebuild_detail()
	)
	var otype := str(cmd.get("operand_type", "const"))
	_add_labeled_option("指定方法:", [
		{ "id": "const", "label": "定数" },
		{ "id": "int_var", "label": "通常変数 (整数)" },
	], otype, func(val: String) -> void:
		cmd["operand_type"] = val
		_rebuild_detail()
	)
	if otype == "int_var":
		_add_named_db_key_option("参照する通常変数:", _int_var_name_db, "通常変数名", str(cmd.get("var_key", "1")), func(val: String) -> void:
			cmd["var_key"] = val
		)
	else:
		_add_labeled_spin("HP変化量:", float(abs(int(cmd.get("amount", 50)))), 0.0, 999999999.0, 1.0, func(v: float) -> void:
			cmd["amount"] = int(v)
		)
	if op == "sub":
		_add_labeled_option("減少時の下限:", [
			{ "id": "keep1", "label": "HP1生存（戦闘不能にしない）" },
			{ "id": "allow0", "label": "HP0許可（戦闘不能にする）" },
		], "allow0" if bool(cmd.get("allow_knockout", false)) else "keep1", func(val: String) -> void:
			cmd["allow_knockout"] = (val == "allow0")
		)


func _build_battle_change_mp_detail(cmd: Dictionary) -> void:
	_add_battle_target_selector(cmd)
	_add_labeled_option("操作:", [
		{ "id": "add", "label": "増やす (+)" },
		{ "id": "sub", "label": "減らす (-)" },
	], str(cmd.get("operation", "add")), func(val: String) -> void:
		cmd["operation"] = val
	)
	var otype := str(cmd.get("operand_type", "const"))
	_add_labeled_option("指定方法:", [
		{ "id": "const", "label": "定数" },
		{ "id": "int_var", "label": "通常変数 (整数)" },
	], otype, func(val: String) -> void:
		cmd["operand_type"] = val
		_rebuild_detail()
	)
	if otype == "int_var":
		_add_named_db_key_option("参照する通常変数:", _int_var_name_db, "通常変数名", str(cmd.get("var_key", "1")), func(val: String) -> void:
			cmd["var_key"] = val
		)
	else:
		_add_labeled_spin("MP変化量:", float(abs(int(cmd.get("amount", 20)))), 0.0, 999999999.0, 1.0, func(v: float) -> void:
			cmd["amount"] = int(v)
		)


func _build_battle_change_tp_detail(cmd: Dictionary) -> void:
	_add_battle_target_selector(cmd)
	_add_labeled_option("操作:", [
		{ "id": "add", "label": "増やす (+)" },
		{ "id": "sub", "label": "減らす (-)" },
	], str(cmd.get("operation", "add")), func(val: String) -> void:
		cmd["operation"] = val
	)
	var otype := str(cmd.get("operand_type", "const"))
	_add_labeled_option("指定方法:", [
		{ "id": "const", "label": "定数" },
		{ "id": "int_var", "label": "通常変数 (整数)" },
		{ "id": "float_var", "label": "小数点変数 (小数)" },
	], otype, func(val: String) -> void:
		cmd["operand_type"] = val
		_rebuild_detail()
	)
	if otype == "int_var":
		_add_named_db_key_option("参照する通常変数:", _int_var_name_db, "通常変数名", str(cmd.get("var_key", "1")), func(val: String) -> void:
			cmd["var_key"] = val
		)
	elif otype == "float_var":
		_add_named_db_key_option("参照する小数点変数:", _float_var_name_db, "小数点変数名", str(cmd.get("var_key", "1")), func(val: String) -> void:
			cmd["var_key"] = val
		)
	else:
		_add_labeled_spin("TP変化量:", absf(float(cmd.get("amount", 25.0))), 0.0, 9999.0, 0.5, func(v: float) -> void:
			cmd["amount"] = v
		)


func _build_battle_change_status_detail(cmd: Dictionary) -> void:
	_add_battle_target_selector(cmd)
	_add_labeled_option("操作:", [
		{ "id": "add", "label": "付与する" },
		{ "id": "remove", "label": "解除する" },
	], str(cmd.get("operation", "add")), func(val: String) -> void:
		cmd["operation"] = val
	)
	_add_labeled_option("状態異常:", _build_status_options_for_event(false), str(cmd.get("status_id", "")), func(val: String) -> void:
		cmd["status_id"] = val
	)


func _build_battle_change_field_detail(cmd: Dictionary) -> void:
	var op := str(cmd.get("operation", "set"))
	_add_labeled_option("操作:", [
		{ "id": "set", "label": "フィールドを設定・上書き" },
		{ "id": "clear", "label": "フィールドを解除" },
	], op, func(val: String) -> void:
		cmd["operation"] = val
		_rebuild_detail()
	)
	if op == "set":
		_add_labeled_option("フィールド状態異常:", _build_status_options_for_event(false), str(cmd.get("status_id", "")), func(val: String) -> void:
			cmd["status_id"] = val
		)
		_add_labeled_spin("持続ターン (0=永続):", float(int(cmd.get("turns", 3))), 0.0, 99.0, 1.0, func(v: float) -> void:
			cmd["turns"] = int(v)
		)


## 敵バトラー一覧の共通選択肢ビルダー
func _build_enemy_options_for_event() -> Array:
	var opts: Array = [{ "id": "", "label": "（未選択）" }]
	if _battler_db != null:
		for b: BattlerData in _battler_db.battlers:
			if b != null and not b.is_ally:
				opts.append({ "id": b.battler_id, "label": "%s (%s)" % [b.display_name, b.battler_id] })
	return opts


func _build_battle_enemy_appear_detail(cmd: Dictionary) -> void:
	_add_labeled_option("出現させる敵:", _build_enemy_options_for_event(), str(cmd.get("battler_id", "")), func(val: String) -> void:
		cmd["battler_id"] = val
	)
	var smode := str(cmd.get("slot_mode", "empty"))
	_add_labeled_option("出現先スロット:", [
		{ "id": "empty", "label": "空きスロット（自動）" },
		{ "id": "index", "label": "敵スロット指定 (1〜10)" },
	], smode, func(val: String) -> void:
		cmd["slot_mode"] = val
		_rebuild_detail()
	)
	if smode == "index":
		_add_labeled_spin("敵スロット番号 (1〜10):", float(clampi(int(cmd.get("slot_index", 1)), 1, 10)), 1.0, 10.0, 1.0, func(v: float) -> void:
			cmd["slot_index"] = clampi(int(v), 1, 10)
		)
	var note := Label.new()
	note.text = "最大敵数上限または指定スロットが既に生存敵で埋まっている場合は安全にスキップします。"
	note.modulate = Color(0.80, 0.88, 0.96)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_battle_enemy_transform_detail(cmd: Dictionary) -> void:
	_add_labeled_spin("対象の敵番号 (1〜10):", float(clampi(int(cmd.get("enemy_index", 1)), 1, 10)), 1.0, 10.0, 1.0, func(v: float) -> void:
		cmd["enemy_index"] = clampi(int(v), 1, 10)
	)
	_add_labeled_option("変身先の敵:", _build_enemy_options_for_event(), str(cmd.get("battler_id", "")), func(val: String) -> void:
		cmd["battler_id"] = val
	)
	_add_labeled_option("HP/MP引き継ぎ:", MapEventCommand.TRANSFORM_HP_MP_MODE_OPTIONS, str(clampi(int(cmd.get("hp_mp_mode", 0)), 0, 2)), func(val: String) -> void:
		cmd["hp_mp_mode"] = clampi(int(val), 0, 2)
	)
	var note := Label.new()
	note.text = "指定スロットの生存中の敵を別の敵データへ差し替えます（未存在・戦闘不能時はスキップ）。"
	note.modulate = Color(0.80, 0.88, 0.96)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_battle_force_action_detail(cmd: Dictionary) -> void:
	var a_team := str(cmd.get("actor_team", "enemy"))
	_add_labeled_option("行動者の陣営:", [
		{ "id": "ally", "label": "味方" },
		{ "id": "enemy", "label": "敵" },
	], a_team, func(val: String) -> void:
		cmd["actor_team"] = val
		if val != "enemy" and MapEventCommand.is_enemy_only_force_action_kind(MapEventCommand.resolve_force_action_kind(cmd)):
			cmd["action_kind"] = EnemyActionPattern.ENEMY_ACTION_ATTACK
		_rebuild_detail()
	)
	_add_labeled_spin("行動者番号 (1〜10):", float(clampi(int(cmd.get("actor_index", 1)), 1, 10)), 1.0, 10.0, 1.0, func(v: float) -> void:
		cmd["actor_index"] = clampi(int(v), 1, 10)
	)

	var a_kind := MapEventCommand.resolve_force_action_kind(cmd)
	if a_team != "enemy" and MapEventCommand.is_enemy_only_force_action_kind(a_kind):
		a_kind = EnemyActionPattern.ENEMY_ACTION_ATTACK
		cmd["action_kind"] = a_kind

	var kind_opts: Array[Dictionary] = []
	for opt: Dictionary in MapEventCommand.FORCE_ACTION_KIND_OPTIONS:
		var kid := int(opt["id"])
		if a_team != "enemy" and MapEventCommand.is_enemy_only_force_action_kind(kid):
			continue
		kind_opts.append(opt)

	_add_labeled_option("実行する行動:", kind_opts, str(a_kind), func(val: String) -> void:
		var new_kind := clampi(int(val), EnemyActionPattern.ENEMY_ACTION_ATTACK, EnemyActionPattern.ENEMY_ACTION_TRANSFORM)
		cmd["action_kind"] = new_kind
		if new_kind == EnemyActionPattern.ENEMY_ACTION_SKILL and str(cmd.get("skill_id", "")).strip_edges().is_empty():
			if _skill_db != null:
				for sk: SkillData in _skill_db.skills:
					if sk != null and sk.action_type != SkillData.ACTION_TYPE_PASSIVE and not sk.skill_id.strip_edges().is_empty():
						cmd["skill_id"] = sk.skill_id
						break
		elif new_kind == EnemyActionPattern.ENEMY_ACTION_SUMMON and str(cmd.get("summon_battler_id", "")).strip_edges().is_empty():
			var enemies := _build_enemy_options_for_event()
			if enemies.size() > 1:
				cmd["summon_battler_id"] = str(enemies[1]["id"])
		elif new_kind == EnemyActionPattern.ENEMY_ACTION_TRANSFORM and str(cmd.get("transform_battler_id", "")).strip_edges().is_empty():
			var enemies2 := _build_enemy_options_for_event()
			if enemies2.size() > 1:
				cmd["transform_battler_id"] = str(enemies2[1]["id"])
		_rebuild_detail()
	)

	if a_kind == EnemyActionPattern.ENEMY_ACTION_SKILL:
		var sk_opts: Array[Dictionary] = []
		if _skill_db != null:
			for sk: SkillData in _skill_db.skills:
				if sk != null and sk.action_type != SkillData.ACTION_TYPE_PASSIVE and not sk.skill_id.strip_edges().is_empty():
					sk_opts.append({ "id": sk.skill_id, "label": "%s (%s)" % [sk.display_name, sk.skill_id] })
		if sk_opts.is_empty():
			sk_opts.append({ "id": "", "label": "（使用可能なスキルなし）" })
		var cur_sk := str(cmd.get("skill_id", "")).strip_edges()
		var sk_found := false
		for row: Dictionary in sk_opts:
			if str(row["id"]) == cur_sk:
				sk_found = true
				break
		if not sk_found:
			cur_sk = str(sk_opts[0]["id"])
			cmd["skill_id"] = cur_sk
		_add_labeled_option("使用スキル:", sk_opts, cur_sk, func(val: String) -> void:
			cmd["skill_id"] = val
		)
	elif a_kind == EnemyActionPattern.ENEMY_ACTION_SUMMON:
		_add_labeled_option("呼ぶ敵バトラー:", _build_enemy_options_for_event(), str(cmd.get("summon_battler_id", "")), func(val: String) -> void:
			cmd["summon_battler_id"] = val
		)
		_add_labeled_spin("獲得経験値減少率 (0.0〜1.0):", clampf(float(cmd.get("summon_exp_reduction_rate", 0.0)), 0.0, 1.0), 0.0, 1.0, 0.05, func(v: float) -> void:
			cmd["summon_exp_reduction_rate"] = clampf(v, 0.0, 1.0)
		)
		_add_labeled_spin("獲得金額減少率 (0.0〜1.0):", clampf(float(cmd.get("summon_gold_reduction_rate", 0.0)), 0.0, 1.0), 0.0, 1.0, 0.05, func(v: float) -> void:
			cmd["summon_gold_reduction_rate"] = clampf(v, 0.0, 1.0)
		)
		var sum_flag_row := HBoxContainer.new()
		sum_flag_row.add_theme_constant_override("separation", 12)
		_detail_box.add_child(sum_flag_row)

		var dis_drop_cb := CheckBox.new()
		dis_drop_cb.text = "仲間呼び時ドロップ無効"
		dis_drop_cb.button_pressed = bool(cmd.get("summon_disable_drop", false))
		dis_drop_cb.toggled.connect(func(pressed: bool) -> void:
			if _is_rebuilding:
				return
			cmd["summon_disable_drop"] = pressed
			_mark_changed()
		)
		sum_flag_row.add_child(dis_drop_cb)

		var dis_steal_cb := CheckBox.new()
		dis_steal_cb.text = "仲間呼び時盗む無効"
		dis_steal_cb.button_pressed = bool(cmd.get("summon_disable_steal", false))
		dis_steal_cb.toggled.connect(func(pressed: bool) -> void:
			if _is_rebuilding:
				return
			cmd["summon_disable_steal"] = pressed
			_mark_changed()
		)
		sum_flag_row.add_child(dis_steal_cb)

		var dis_morph_cb := CheckBox.new()
		dis_morph_cb.text = "仲間呼び時アイテム変化無効"
		dis_morph_cb.button_pressed = bool(cmd.get("summon_disable_item_morph", false))
		dis_morph_cb.toggled.connect(func(pressed: bool) -> void:
			if _is_rebuilding:
				return
			cmd["summon_disable_item_morph"] = pressed
			_mark_changed()
		)
		sum_flag_row.add_child(dis_morph_cb)
	elif a_kind == EnemyActionPattern.ENEMY_ACTION_TRANSFORM:
		_add_labeled_option("変身先敵バトラー:", _build_enemy_options_for_event(), str(cmd.get("transform_battler_id", "")), func(val: String) -> void:
			cmd["transform_battler_id"] = val
		)
		_add_labeled_option("HP/MP引継:", [
			{ "id": str(EnemyActionPattern.TRANSFORM_KEEP_VALUE), "label": "HP/MPを現在値そのまま引き継ぐ" },
			{ "id": str(EnemyActionPattern.TRANSFORM_FULL_RECOVER), "label": "HP/MPを全回復する" },
			{ "id": str(EnemyActionPattern.TRANSFORM_KEEP_RATIO), "label": "HP/MPの割合をそのまま引き継ぐ" },
		], str(clampi(int(cmd.get("transform_hp_mp_mode", EnemyActionPattern.TRANSFORM_KEEP_VALUE)), 0, 2)), func(val: String) -> void:
			cmd["transform_hp_mp_mode"] = clampi(int(val), 0, 2)
		)

	var tmode := str(cmd.get("target_mode", "last_target"))
	_add_labeled_option("対象の決め方:", MapEventCommand.FORCE_ACTION_TARGET_MODE_OPTIONS, tmode, func(val: String) -> void:
		cmd["target_mode"] = val
		_rebuild_detail()
	)
	if tmode == "index":
		_add_labeled_option("対象陣営:", [
			{ "id": "auto", "label": "スキルの対象範囲から自動" },
			{ "id": "ally", "label": "味方" },
			{ "id": "enemy", "label": "敵" },
		], str(cmd.get("target_team", "auto")), func(val: String) -> void:
			cmd["target_team"] = val
		)
		_add_labeled_spin("対象番号 (1〜10):", float(clampi(int(cmd.get("target_index", 1)), 1, 10)), 1.0, 10.0, 1.0, func(v: float) -> void:
			cmd["target_index"] = clampi(int(v), 1, 10)
		)
	var note := Label.new()
	note.text = "通常の行動順・ATBゲージを消費せず、最優先で行動順キューへ割り込み実行します。「逃げる」「仲間を呼ぶ」「変身」は敵専用です。"
	note.modulate = Color(0.80, 0.88, 0.96)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_set_escape_location_detail(cmd: Dictionary) -> void:
	# 旧形式（location_id のみ）から編集を開いた場合の後方互換フォールバック
	if not cmd.has("mode") and cmd.has("location_id"):
		var legacy_id := str(cmd.get("location_id", "")).strip_edges()
		if legacy_id.is_empty():
			cmd["mode"] = "remove"
		else:
			cmd["mode"] = "direct"
			if _location_db != null:
				var legacy_loc := _location_db.get_location_by_id(legacy_id)
				if legacy_loc != null:
					cmd["map_id"] = legacy_loc.map_id
					cmd["map_id_int"] = maxi(1, DatabaseStorage.get_map_numeric_id(legacy_loc.map_id))
					cmd["target_x"] = maxi(0, legacy_loc.pos_x)
					cmd["target_y"] = maxi(0, legacy_loc.pos_y)
		cmd.erase("location_id")

	var mode := str(cmd.get("mode", "direct")).strip_edges()
	if not mode in ["direct", "variable", "remove"]:
		mode = "direct"
		cmd["mode"] = mode
	_add_labeled_option("設定モード:", MapEventCommand.ESCAPE_LOCATION_MODE_OPTIONS, mode, func(val: String) -> void:
		cmd["mode"] = val
		cmd.erase("location_id")
		_rebuild_detail()
	)

	match mode:
		"remove":
			var note := Label.new()
			note.text = "現在設定されているエスケープ位置を解除（未設定状態）にします。"
			note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			note.modulate = Color(0.82, 0.90, 0.98)
			_detail_box.add_child(note)

		"variable":
			_add_named_db_key_option("マップID (通常変数):", _int_var_name_db, "通常変数名DB", str(cmd.get("map_id_var_key", "1")), func(val: String) -> void:
				cmd["map_id_var_key"] = val
			)
			_add_named_db_key_option("X座標 (通常変数):", _int_var_name_db, "通常変数名DB", str(cmd.get("x_var_key", "1")), func(val: String) -> void:
				cmd["x_var_key"] = val
			)
			_add_named_db_key_option("Y座標 (通常変数):", _int_var_name_db, "通常変数名DB", str(cmd.get("y_var_key", "1")), func(val: String) -> void:
				cmd["y_var_key"] = val
			)
			var entries := DatabaseStorage.list_map_entries()
			var map_ref_lines := PackedStringArray()
			for i in range(entries.size()):
				var me := entries[i]
				map_ref_lines.push_back("%d: %s [%s]" % [i + 1, str(me.get("map_name", "")), str(me.get("map_id", ""))])
			var vnote := Label.new()
			vnote.text = "※マップID変数には1始まりの整数を指定してください。\n現在のマップ番号一覧: %s" % " / ".join(map_ref_lines)
			vnote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			vnote.modulate = Color(0.75, 0.88, 0.98)
			_detail_box.add_child(vnote)

		_: # "direct"
			var entries := DatabaseStorage.list_map_entries()
			var cur_mid_int := int(cmd.get("map_id_int", 1))
			if cur_mid_int <= 0 and not str(cmd.get("map_id", "")).strip_edges().is_empty():
				cur_mid_int = DatabaseStorage.get_map_numeric_id(str(cmd.get("map_id", "")))
			cur_mid_int = maxi(1, cur_mid_int)
			cmd["map_id_int"] = cur_mid_int
			if str(cmd.get("map_id", "")).strip_edges().is_empty():
				cmd["map_id"] = DatabaseStorage.resolve_map_id_from_numeric_id(cur_mid_int)

			# マップ選択ドロップダウン（整数マップIDと連動）
			var map_opts: Array = []
			for i in range(entries.size()):
				var me := entries[i]
				var num_id := i + 1
				var mid := str(me.get("map_id", ""))
				var mname := str(me.get("map_name", mid))
				map_opts.append({ "id": str(num_id), "label": "%d: %s [%s]" % [num_id, mname, mid] })
			if cur_mid_int > entries.size():
				map_opts.append({ "id": str(cur_mid_int), "label": "%d: (未登録マップID)" % cur_mid_int })
			_add_labeled_option("対象マップ (参照):", map_opts, str(cur_mid_int), func(val: String) -> void:
				var nid := maxi(1, int(val))
				cmd["map_id_int"] = nid
				cmd["map_id"] = DatabaseStorage.resolve_map_id_from_numeric_id(nid)
				_rebuild_detail()
			)

			var coord_section := HBoxContainer.new()
			coord_section.add_theme_constant_override("separation", 10)
			_detail_box.add_child(coord_section)

			var coord_inputs := VBoxContainer.new()
			coord_inputs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			coord_inputs.add_theme_constant_override("separation", 6)
			coord_section.add_child(coord_inputs)

			var m_row := HBoxContainer.new()
			m_row.add_theme_constant_override("separation", 8)
			coord_inputs.add_child(m_row)
			var m_lbl := Label.new()
			m_lbl.text = "マップID (整数):"
			m_lbl.custom_minimum_size = Vector2(140, 0)
			m_row.add_child(m_lbl)
			var m_spin := SpinBox.new()
			m_spin.min_value = 1.0
			m_spin.max_value = 9999.0
			m_spin.step = 1.0
			m_spin.value = float(cur_mid_int)
			m_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			m_spin.value_changed.connect(func(v: float) -> void:
				if _is_rebuilding:
					return
				var nid := maxi(1, int(v))
				cmd["map_id_int"] = nid
				cmd["map_id"] = DatabaseStorage.resolve_map_id_from_numeric_id(nid)
				_mark_changed()
				_refresh_list()
			)
			m_row.add_child(m_spin)

			var x_row := HBoxContainer.new()
			x_row.add_theme_constant_override("separation", 8)
			coord_inputs.add_child(x_row)
			var x_lbl := Label.new()
			x_lbl.text = "X座標 (整数):"
			x_lbl.custom_minimum_size = Vector2(140, 0)
			x_row.add_child(x_lbl)
			var x_spin := SpinBox.new()
			x_spin.min_value = 0.0
			x_spin.max_value = 999.0
			x_spin.step = 1.0
			x_spin.value = float(maxi(0, int(cmd.get("target_x", 0))))
			x_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			x_spin.value_changed.connect(func(v: float) -> void:
				if _is_rebuilding:
					return
				cmd["target_x"] = maxi(0, int(v))
				_mark_changed()
				_refresh_list()
			)
			x_row.add_child(x_spin)

			var y_row := HBoxContainer.new()
			y_row.add_theme_constant_override("separation", 8)
			coord_inputs.add_child(y_row)
			var y_lbl := Label.new()
			y_lbl.text = "Y座標 (整数):"
			y_lbl.custom_minimum_size = Vector2(140, 0)
			y_row.add_child(y_lbl)
			var y_spin := SpinBox.new()
			y_spin.min_value = 0.0
			y_spin.max_value = 999.0
			y_spin.step = 1.0
			y_spin.value = float(maxi(0, int(cmd.get("target_y", 0))))
			y_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			y_spin.value_changed.connect(func(v: float) -> void:
				if _is_rebuilding:
					return
				cmd["target_y"] = maxi(0, int(v))
				_mark_changed()
				_refresh_list()
			)
			y_row.add_child(y_spin)

			var pick_btn := Button.new()
			pick_btn.text = "マップを見ながら指定..."
			pick_btn.custom_minimum_size = Vector2(176, 68)
			pick_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			pick_btn.pressed.connect(func() -> void:
				if _map_pos_picker == null:
					return
				var init_mid := DatabaseStorage.resolve_map_id_from_numeric_id(int(cmd.get("map_id_int", 1)))
				if init_mid.is_empty():
					init_mid = str(cmd.get("map_id", "")).strip_edges()
				if init_mid.is_empty():
					init_mid = DatabaseStorage.get_default_start_map_id()
				var init_pos := Vector2i(maxi(0, int(cmd.get("target_x", 0))), maxi(0, int(cmd.get("target_y", 0))))
				var ctx := {
					"dialog_title": "エスケープ位置をマップから指定",
					"map_label": "エスケープ先マップ:",
					"allow_same_map_option": false,
					"current_map_id": _current_map_id,
					"current_map_data": _current_map_data,
					"current_tileset_data": _current_tileset_data,
					"tileset_db": _tileset_db,
				}
				_map_pos_picker.open_picker(init_mid, init_pos, func(picked_map_id: String, picked_pos: Vector2i) -> void:
					cmd["map_id"] = picked_map_id
					cmd["map_id_int"] = maxi(1, DatabaseStorage.get_map_numeric_id(picked_map_id))
					cmd["target_x"] = picked_pos.x
					cmd["target_y"] = picked_pos.y
					_mark_changed()
					_refresh_list()
					_rebuild_detail()
				, ctx)
			)
			coord_section.add_child(pick_btn)


func _build_change_escape_access_detail(cmd: Dictionary) -> void:
	var opts: Array[Dictionary] = [
		{ "id": "0", "label": "禁止（デフォルト）" },
		{ "id": "1", "label": "許可（テレポート禁止）" },
		{ "id": "2", "label": "許可" },
	]
	_add_labeled_option("設定:", opts, str(clampi(int(cmd.get("permission", 0)), 0, 2)), func(val: String) -> void:
		cmd["permission"] = clampi(int(val), 0, 2)
	)
	var note := Label.new()
	note.text = "「許可（テレポート禁止）」を選ぶと、エスケープは使用可能ですがテレポートスキルおよびメニューのテレポートコマンドは選択不可になります。"
	note.modulate = Color(0.80, 0.88, 0.96)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_register_enemy_encyclopedia_detail(cmd: Dictionary) -> void:
	var enemy_opts: Array[Dictionary] = []
	if _battler_db != null:
		for b: BattlerData in _battler_db.battlers:
			if b != null and not b.is_ally and not b.battler_id.strip_edges().is_empty():
				enemy_opts.append({ "id": b.battler_id, "label": "%s (%s)" % [b.display_name, b.battler_id] })
	if enemy_opts.is_empty():
		enemy_opts.append({ "id": "", "label": "（敵バトラー未登録）" })
	_add_labeled_option("対象敵（敵バトラーのみ）:", enemy_opts, str(cmd.get("battler_id", "")), func(val: String) -> void:
		cmd["battler_id"] = val
	)
	_add_labeled_option("操作種別:", [
		{ "id": "register", "label": "登録（対象の敵をエネミー図鑑に登録する）" },
		{ "id": "remove", "label": "削除（対象の敵をエネミー図鑑から削除する）" },
	], str(cmd.get("operation", "register")), func(val: String) -> void:
		cmd["operation"] = val
	)


func _build_register_item_encyclopedia_detail(cmd: Dictionary) -> void:
	var cur_kind := "equipment" if str(cmd.get("entry_kind", "item")) == "equipment" else "item"
	_add_labeled_option("参照DB:", [
		{ "id": "item", "label": "スキルDB（アイテムのみ）" },
		{ "id": "equipment", "label": "装備DB" },
	], cur_kind, func(val: String) -> void:
		cmd["entry_kind"] = val
		cmd["entry_id"] = ""
		_rebuild_detail()
	)
	var item_opts: Array[Dictionary] = []
	if cur_kind == "equipment":
		if _equipment_db != null:
			for eq: EquipmentData in _equipment_db.equipments:
				if eq != null and not eq.equipment_id.strip_edges().is_empty():
					item_opts.append({ "id": eq.equipment_id, "label": "%s (%s)" % [eq.display_name, eq.equipment_id] })
	else:
		if _skill_db != null:
			for sk: SkillData in _skill_db.skills:
				if sk != null and sk.action_type == BattleAction.ACTION_TYPE_ITEM and not sk.skill_id.strip_edges().is_empty():
					item_opts.append({ "id": sk.skill_id, "label": "%s (%s)" % [sk.display_name, sk.skill_id] })
	if item_opts.is_empty():
		item_opts.append({ "id": "", "label": "（項目未登録）" })
	_add_labeled_option("対象アイテム:", item_opts, str(cmd.get("entry_id", "")), func(val: String) -> void:
		cmd["entry_id"] = val
	)
	_add_labeled_option("操作種別:", [
		{ "id": "register", "label": "登録（対象のアイテムをアイテム図鑑に登録する）" },
		{ "id": "remove", "label": "削除（対象のアイテムをアイテム図鑑から削除する）" },
	], str(cmd.get("operation", "register")), func(val: String) -> void:
		cmd["operation"] = val
	)


func _build_level_cap_detail(cmd: Dictionary, is_ally_cap: bool) -> void:
	var title := "味方レベル上限 (0=上限なし / 1〜999):" if is_ally_cap else "敵レベル上限 (0=上限なし / 1〜999):"
	_add_labeled_spin(title, float(clampi(int(cmd.get("level_cap", 0)), 0, 999)), 0.0, 999.0, 1.0, func(v: float) -> void:
		cmd["level_cap"] = clampi(int(v), 0, 999)
	)
	var note := Label.new()
	if is_ally_cap:
		note.text = "戦闘後の経験値獲得やレベルアップ処理時、1以上が設定されている場合はこの値を上限レベルとします。\n0 を設定すると上限を解除します。"
	else:
		note.text = "敵バトラー本来の基準Lvが 0 以下（動的レベル補正）の場合のみ、算出されたレベルをこの値以下に制限します。\n0 を設定すると上限を解除します。"
	note.modulate = Color(0.80, 0.88, 0.96)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_select_difficulty_detail(cmd: Dictionary) -> void:
	_add_labeled_line("見出しテキスト:", str(cmd.get("prompt", "戦闘難易度を選択してください")), func(t: String) -> void:
		cmd["prompt"] = t
	, "戦闘難易度を選択してください")
	_add_labeled_option("キャンセル許可:", [
		{ "id": "yes", "label": "許可する（キャンセル時は変更しない）" },
		{ "id": "no", "label": "禁止する（必ずいずれかを選択）" },
	], "yes" if bool(cmd.get("allow_cancel", true)) else "no", func(val: String) -> void:
		cmd["allow_cancel"] = (val == "yes")
	)
	var note := Label.new()
	note.text = "戦闘難易度DBのうち、選択可能フラグ条件を満たす難易度一覧を表示し、プレイヤーに選択させます。"
	note.modulate = Color(0.80, 0.88, 0.96)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_battle_difficulty_options(include_default: bool = false) -> Array:
	var opts: Array = []
	if include_default:
		opts.append({ "id": "", "label": "デフォルト（無補正 / 未設定）" })
	if _battle_difficulty_db != null:
		for entry in _battle_difficulty_db.difficulties:
			var d := entry as BattleDifficultyData
			if d != null and not d.difficulty_id.is_empty():
				var lbl := d.display_name if not d.display_name.is_empty() else d.difficulty_id
				opts.append({
					"id": d.difficulty_id,
					"label": "%s (%s)" % [lbl, d.difficulty_id],
				})
	return opts


func _build_change_difficulty_detail(cmd: Dictionary) -> void:
	var opts := _build_battle_difficulty_options(true)
	var cur_id := str(cmd.get("difficulty_id", "")).strip_edges()
	var found := false
	for o in opts:
		if str(o["id"]) == cur_id:
			found = true
			break
	if not cur_id.is_empty() and not found:
		opts.append({ "id": cur_id, "label": "(未登録) %s" % cur_id })
	_add_labeled_option("変更先の戦闘難易度:", opts, cur_id, func(val: String) -> void:
		cmd["difficulty_id"] = val
	)


func _build_change_battle_background_detail(cmd: Dictionary) -> void:
	var opts: Array = [
		{ "id": "", "label": "（上書き解除 / マップ設定に戻す）" },
		{ "id": BattleBackgroundHelper.NONE_BG_ID, "label": "（なし / 単色背景）" },
	]
	if _battle_background_db != null:
		for bg: BattleBackgroundData in _battle_background_db.backgrounds:
			if bg != null and not bg.bg_id.is_empty():
				opts.append({ "id": bg.bg_id, "label": "%s (%s)" % [bg.display_name, bg.bg_id] })
	var cur_id := str(cmd.get("battle_background_id", "")).strip_edges()
	var found := false
	for o in opts:
		if str(o["id"]) == cur_id:
			found = true
			break
	if not cur_id.is_empty() and not found:
		opts.append({ "id": cur_id, "label": "(未登録) %s" % cur_id })
	_add_labeled_option("変更先の戦闘背景:", opts, cur_id, func(val: String) -> void:
		cmd["battle_background_id"] = val
	)


func _build_call_common_event_detail(cmd: Dictionary) -> void:
	var opts: Array = [{ "id": "", "label": "（未指定 / 実行しない）" }]
	if _common_event_db != null:
		for ev: CommonEventData in _common_event_db.events:
			if ev != null and not ev.event_id.strip_edges().is_empty():
				opts.append({
					"id": ev.event_id,
					"label": "%s (%s)" % [ev.display_name, ev.event_id],
				})
	var cur_id := str(cmd.get("common_event_id", "")).strip_edges()
	var found := false
	for o in opts:
		if str(o["id"]) == cur_id:
			found = true
			break
	if not cur_id.is_empty() and not found:
		opts.append({ "id": cur_id, "label": "(未登録) %s" % cur_id })
	_add_labeled_option("呼び出すコモンイベント:", opts, cur_id, func(val: String) -> void:
		cmd["common_event_id"] = val
	)
	var note := Label.new()
	note.text = "コモンイベントDBに登録されたイベントコマンドを順番に実行します。\nマップイベントから呼び出した場合（ネスト呼び出し含む）は呼び出し元マップイベントのセルフフラグ／セルフ通常変数が適用され、\n敵グループ・スキル・アイテム・装備などマップイベント以外から呼び出された場合はセルフフラグ／セルフ通常変数の操作・判定は無視されます。"
	note.modulate = Color(0.80, 0.88, 0.96)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_game_over_detail(cmd: Dictionary) -> void:
	_add_labeled_line("表示テキスト (既定: GAMEOVER):", str(cmd.get("title_text", "GAMEOVER")), func(t: String) -> void:
		cmd["title_text"] = t
	, "GAMEOVER")
	var note := Label.new()
	note.text = "ゲームオーバー画面を表示し、決定キーまたはクリック入力でゲーム側タイトル画面へ遷移します。\n戦闘敗北（敗北時続行OFF）時と共通の画面・制御処理を使用します。"
	note.modulate = Color(0.85, 0.78, 0.78)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_audio_options(db: AudioDatabase, empty_label: String, none_label: String = "") -> Array:
	var opts: Array = [{ "id": "", "label": empty_label }]
	if not none_label.is_empty():
		opts.append({ "id": AudioManager.NONE_AUDIO_ID, "label": none_label })
	if db != null:
		for entry: AudioEntryData in db.entries:
			if entry != null and not entry.audio_id.strip_edges().is_empty():
				var dname := entry.display_name.strip_edges()
				var fname := entry.file_path.get_file() if not entry.file_path.is_empty() else "未設定"
				opts.append({
					"id": entry.audio_id,
					"label": "%s (%s) [%s]" % [dname if not dname.is_empty() else entry.audio_id, entry.audio_id, fname],
				})
	return opts


func _build_audio_command_detail(
		cmd: Dictionary,
		label_txt: String,
		db: AudioDatabase,
		empty_label: String,
		note_txt: String) -> void:
	var opts := _build_audio_options(db, empty_label)
	var cur_id := str(cmd.get("audio_id", ""))
	if not cur_id.is_empty():
		var exists := false
		for o in opts:
			if str(o["id"]) == cur_id:
				exists = true
				break
		if not exists:
			opts.append({ "id": cur_id, "label": "(未登録) %s" % cur_id })

	_add_labeled_option(label_txt, opts, cur_id, func(val: String) -> void:
		cmd["audio_id"] = val
	)
	var note := Label.new()
	note.text = note_txt
	note.modulate = Color(0.78, 0.88, 0.98)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_show_choices_detail(cmd: Dictionary) -> void:
	_add_labeled_line("見出しメッセージ:", str(cmd.get("prompt", "")), func(t: String) -> void:
		cmd["prompt"] = t
	, "例: どうしますか？")

	if not cmd.has("choices") or typeof(cmd["choices"]) != TYPE_ARRAY:
		cmd["choices"] = []
	var choices: Array = cmd["choices"]

	var cancel_opts: Array = [
		{ "id": "-1", "label": "キャンセル不可" },
		{ "id": "-2", "label": "キャンセル時に分岐" },
	]
	for i in range(choices.size()):
		cancel_opts.append({ "id": str(i), "label": "選択肢 %d 扱い" % (i + 1) })
	_add_labeled_option("Escキャンセル時:", cancel_opts, str(int(cmd.get("cancel_type", -1))), func(val: String) -> void:
		cmd["cancel_type"] = int(val)
		if int(val) == -2:
			_ensure_array_field(cmd, "cancel_commands")
		_refresh_all()
	)

	var hdr := Label.new()
	hdr.text = "選択肢一覧（各選択肢の分岐は左の一覧にインデント展開されます）:"
	hdr.add_theme_color_override("font_color", Color(0.68, 0.88, 1.0))
	hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(hdr)

	for i in range(choices.size()):
		if typeof(choices[i]) != TYPE_DICTIONARY:
			choices[i] = { "label": "選択肢%d" % (i + 1), "commands": [] }
		var ch: Dictionary = choices[i]
		if not ch.has("commands") or typeof(ch["commands"]) != TYPE_ARRAY:
			ch["commands"] = []

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		_detail_box.add_child(row)

		var num := Label.new()
		num.text = "%d." % (i + 1)
		row.add_child(num)

		var le := LineEdit.new()
		le.text = str(ch.get("label", ""))
		le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var ch_ref := ch
		le.text_changed.connect(func(t: String) -> void:
			if _is_rebuilding:
				return
			ch_ref["label"] = t
			_mark_changed()
			_refresh_list()
		)
		row.add_child(le)

		var sub_btn := Button.new()
		sub_btn.text = "行へ移動 (%d件)" % (ch["commands"] as Array).size()
		var idx := i
		sub_btn.pressed.connect(func() -> void:
			_focus_sub_list(ch_ref["commands"])
		)
		row.add_child(sub_btn)

		var rm_btn := Button.new()
		rm_btn.text = "削除"
		rm_btn.disabled = (choices.size() <= 1)
		rm_btn.pressed.connect(func() -> void:
			choices.remove_at(idx)
			_mark_changed()
			_refresh_all()
		)
		row.add_child(rm_btn)

	var add_ch_btn := Button.new()
	add_ch_btn.text = "+ 選択肢を追加"
	add_ch_btn.pressed.connect(func() -> void:
		choices.append({ "label": "選択肢%d" % (choices.size() + 1), "commands": [] })
		_mark_changed()
		_refresh_all()
	)
	_detail_box.add_child(add_ch_btn)


func _build_scroll_text_detail(cmd: Dictionary) -> void:
	_add_labeled_line("タイトル (任意):", str(cmd.get("title", "")), func(t: String) -> void:
		cmd["title"] = t
	)

	var sp_row := HBoxContainer.new()
	sp_row.add_theme_constant_override("separation", 8)
	_detail_box.add_child(sp_row)
	var sp_lbl := Label.new()
	sp_lbl.text = "スクロール速度 (px/秒):"
	sp_lbl.custom_minimum_size = Vector2(160, 0)
	sp_row.add_child(sp_lbl)
	var spin := SpinBox.new()
	spin.min_value = 12.0
	spin.max_value = 240.0
	spin.step = 4.0
	spin.value = float(cmd.get("speed", 48.0))
	spin.value_changed.connect(func(v: float) -> void:
		if _is_rebuilding:
			return
		cmd["speed"] = v
		_mark_changed()
		_refresh_list()
	)
	sp_row.add_child(spin)

	var ff_check := CheckBox.new()
	ff_check.text = "決定キー・クリック長押しでの早送りを許可する"
	ff_check.button_pressed = bool(cmd.get("allow_fast_forward", true))
	ff_check.toggled.connect(func(p: bool) -> void:
		if _is_rebuilding:
			return
		cmd["allow_fast_forward"] = p
		_mark_changed()
	)
	_detail_box.add_child(ff_check)

	var lbl := Label.new()
	lbl.text = "スクロール文章本文:"
	_detail_box.add_child(lbl)

	var te := TextEdit.new()
	te.custom_minimum_size = Vector2(0, 180)
	te.text = str(cmd.get("text", ""))
	te.text_changed.connect(func() -> void:
		if _is_rebuilding:
			return
		cmd["text"] = te.text
		_mark_changed()
		_refresh_list()
	)
	_detail_box.add_child(te)


func _build_battle_detail(cmd: Dictionary) -> void:
	var esc_check := CheckBox.new()
	esc_check.text = "逃げるを許可する（OFFで逃走不可バトル）"
	esc_check.button_pressed = bool(cmd.get("can_escape", true))
	esc_check.toggled.connect(func(p: bool) -> void:
		if _is_rebuilding:
			return
		cmd["can_escape"] = p
		_mark_changed()
		_refresh_list()
	)
	_detail_box.add_child(esc_check)

	var lose_check := CheckBox.new()
	lose_check.text = "戦闘敗北時にイベントを続行する（OFFでゲームオーバー）"
	lose_check.button_pressed = bool(cmd.get("continue_on_lose", false))
	lose_check.toggled.connect(func(p: bool) -> void:
		if _is_rebuilding:
			return
		cmd["continue_on_lose"] = p
		_mark_changed()
		_refresh_list()
	)
	_detail_box.add_child(lose_check)

	var pre_opts: Array = [
		{ "id": "none", "label": "なし（判定を行わない）" },
		{ "id": "random", "label": "確率（先制→不意打ちの順で確率判定）" },
		{ "id": "preemptive", "label": "先制攻撃確定" },
		{ "id": "surprise", "label": "不意打ち確定" },
	]
	_add_labeled_option("先制攻撃の判定:", pre_opts, str(cmd.get("preemptive_mode", "none")), func(val: String) -> void:
		cmd["preemptive_mode"] = val
		_refresh_list()
	)

	# 敵グループDBからの選択（任意・指定時は敵グループDBを優先使用）
	var troop_opts: Array = [
		{ "id": "", "label": "（敵グループを使わず下の個別敵リストを使用）" },
		{ "id": MapEventCommand.BATTLE_TROOP_MAP_ENCOUNTER, "label": "マップのエンカウントと同じ" },
	]
	if _enemy_troop_db != null:
		for tr: EnemyTroopData in _enemy_troop_db.troops:
			if tr != null and not tr.troop_id.is_empty():
				troop_opts.append({
					"id": tr.troop_id,
					"label": "%s (%s / 敵%d体・上限%d)" % [tr.display_name, tr.troop_id, tr.enemy_ids.size(), tr.max_enemy_count],
				})
	var cur_troop := str(cmd.get("enemy_troop_id", ""))
	_add_labeled_option("敵グループDB指定:", troop_opts, cur_troop, func(val: String) -> void:
		cmd["enemy_troop_id"] = val
		_rebuild_detail()
	)

	var battle_bgm_opts := _build_audio_options(_bgm_db, "（デフォルト / システム・変更コマンド値を使用）", "（なし / 無音）")
	_add_labeled_option("戦闘BGM:", battle_bgm_opts, str(cmd.get("battle_bgm_id", "")), func(val: String) -> void:
		cmd["battle_bgm_id"] = val
	)
	var victory_me_opts := _build_audio_options(_me_db, "（デフォルト / システム・変更コマンド値を使用）", "（なし / 無音）")
	_add_labeled_option("勝利ME:", victory_me_opts, str(cmd.get("victory_me_id", "")), func(val: String) -> void:
		cmd["victory_me_id"] = val
	)
	var victory_bgm_opts := _build_audio_options(_bgm_db, "（デフォルト / システム・変更コマンド値を使用）", "（なし / 無音）")
	_add_labeled_option("勝利BGM:", victory_bgm_opts, str(cmd.get("victory_bgm_id", "")), func(val: String) -> void:
		cmd["victory_bgm_id"] = val
	)

	var bg_mode_opts: Array = [
		{ "id": "map", "label": "マップの戦闘背景（デフォルト）" },
		{ "id": "none", "label": "なし（単色背景）" },
		{ "id": "db", "label": "戦闘背景DBを参照" },
	]
	var cur_bg_mode := str(cmd.get("battle_background_mode", "map"))
	_add_labeled_option("戦闘背景:", bg_mode_opts, cur_bg_mode, func(val: String) -> void:
		cmd["battle_background_mode"] = val
		_rebuild_detail()
	)
	if cur_bg_mode == "db":
		var bg_opts: Array = [{ "id": "", "label": "（未選択）" }]
		if _battle_background_db != null:
			for bg: BattleBackgroundData in _battle_background_db.backgrounds:
				if bg != null and not bg.bg_id.is_empty():
					bg_opts.append({ "id": bg.bg_id, "label": "%s (%s)" % [bg.display_name, bg.bg_id] })
		var cur_bg_id := str(cmd.get("battle_background_id", "")).strip_edges()
		var has_bg := false
		for bo in bg_opts:
			if str(bo["id"]) == cur_bg_id:
				has_bg = true
				break
		if not cur_bg_id.is_empty() and not has_bg:
			bg_opts.append({ "id": cur_bg_id, "label": "(未登録) %s" % cur_bg_id })
		_add_labeled_option("指定する戦闘背景DB:", bg_opts, cur_bg_id, func(val: String) -> void:
			cmd["battle_background_id"] = val
		)

	_detail_box.add_child(HSeparator.new())
	var trans_hdr := Label.new()
	trans_hdr.text = "戦闘暗転設定（未指定時はシステムDBのバトル開始時設定を使用）:"
	trans_hdr.add_theme_color_override("font_color", Color(0.68, 0.88, 1.0))
	trans_hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(trans_hdr)
	var b_trans_opts := _ScreenTransitionHelper.get_string_id_options(true, "（システムDBのバトル開始時演出を使用）")
	var cur_b_trans := int(cmd.get("battle_transition_type", _ScreenTransitionHelper.TRANSITION_USE_SYSTEM_DEFAULT))
	if cur_b_trans >= 0:
		cur_b_trans = _ScreenTransitionHelper.clamp_transition_type(cur_b_trans)
	else:
		cur_b_trans = _ScreenTransitionHelper.TRANSITION_USE_SYSTEM_DEFAULT
	_add_labeled_option("演出:", b_trans_opts, str(cur_b_trans), func(val: String) -> void:
		var parsed := int(val)
		cmd["battle_transition_type"] = _ScreenTransitionHelper.TRANSITION_USE_SYSTEM_DEFAULT if parsed < 0 else _ScreenTransitionHelper.clamp_transition_type(parsed)
		_refresh_list()
	)
	var use_custom_col := bool(cmd.get("battle_fade_color_use_custom", false))
	_add_labeled_option("暗転色:", [
		{ "id": "0", "label": "（システムDBのバトル開始時暗転色を使用）" },
		{ "id": "1", "label": "個別指定（赤・緑・青）" },
	], "1" if use_custom_col else "0", func(val: String) -> void:
		cmd["battle_fade_color_use_custom"] = (val == "1")
		_rebuild_detail()
		_refresh_list()
	)
	if use_custom_col:
		_add_rgb_color_fields(
			cmd,
			"battle_fade_color_r",
			"battle_fade_color_g",
			"battle_fade_color_b",
			clampi(int(cmd.get("battle_fade_color_r", 0)), 0, 255),
			clampi(int(cmd.get("battle_fade_color_g", 0)), 0, 255),
			clampi(int(cmd.get("battle_fade_color_b", 0)), 0, 255)
		)

	_detail_box.add_child(HSeparator.new())
	var rate_hdr := Label.new()
	rate_hdr.text = "報酬倍率設定（既定 100% / 小数点変数指定時は 1.0 = 100% として乗算）:"
	rate_hdr.add_theme_color_override("font_color", Color(0.68, 0.88, 1.0))
	rate_hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(rate_hdr)
	_add_rate_setting_controls(cmd, "経験値獲得率", "exp_rate_mode", "exp_rate_percent", "exp_rate_var_key")
	_add_rate_setting_controls(cmd, "金額獲得率", "gold_rate_mode", "gold_rate_percent", "gold_rate_var_key")
	_add_rate_setting_controls(cmd, "アイテムドロップ率", "drop_rate_mode", "drop_rate_percent", "drop_rate_var_key")

	if cur_troop.is_empty():
		if not cmd.has("enemy_ids") or typeof(cmd["enemy_ids"]) != TYPE_ARRAY:
			cmd["enemy_ids"] = []
		var enemy_ids: Array = cmd["enemy_ids"]

		var ehdr := Label.new()
		ehdr.text = "出現する敵バトラー一覧（個別指定・最大10体）:"
		ehdr.add_theme_color_override("font_color", Color(0.68, 0.88, 1.0))
		_detail_box.add_child(ehdr)

		for i in range(enemy_ids.size()):
			var erow := HBoxContainer.new()
			erow.add_theme_constant_override("separation", 6)
			_detail_box.add_child(erow)
			var elbl := Label.new()
			elbl.text = "敵%d: %s" % [i + 1, str(enemy_ids[i])]
			elbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			erow.add_child(elbl)
			var del_e := Button.new()
			del_e.text = "削除"
			var eidx := i
			del_e.pressed.connect(func() -> void:
				enemy_ids.remove_at(eidx)
				_mark_changed()
				_refresh_all()
			)
			erow.add_child(del_e)

		var enemy_choices: Array = []
		if _battler_db != null:
			for b: BattlerData in _battler_db.battlers:
				if b != null and not b.is_ally:
					enemy_choices.append({ "id": b.battler_id, "label": "%s (%s / Lv.%d)" % [b.display_name, b.battler_id, b.level] })

		var add_erow := HBoxContainer.new()
		add_erow.add_theme_constant_override("separation", 6)
		_detail_box.add_child(add_erow)
		var eopt := OptionButton.new()
		eopt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for i in range(enemy_choices.size()):
			eopt.add_item(str(enemy_choices[i]["label"]), i)
		add_erow.add_child(eopt)
		var add_ebtn := Button.new()
		add_ebtn.text = "+ 敵を追加"
		add_ebtn.disabled = enemy_choices.is_empty() or enemy_ids.size() >= EnemyTroopData.MAX_TROOP_ENEMIES
		add_ebtn.pressed.connect(func() -> void:
			var sel := eopt.get_selected_id()
			if sel >= 0 and sel < enemy_choices.size() and enemy_ids.size() < EnemyTroopData.MAX_TROOP_ENEMIES:
				enemy_ids.append(str(enemy_choices[sel]["id"]))
				_mark_changed()
				_refresh_all()
		)
		add_erow.add_child(add_ebtn)

	_detail_box.add_child(HSeparator.new())
	var branch_hint := Label.new()
	branch_hint.text = "※ 勝利・逃走・敗北時の分岐は左の一覧にインデント展開されています。下のボタンで該当箇所へ移動できます。"
	branch_hint.add_theme_font_size_override("font_size", 12)
	branch_hint.modulate = Color(0.75, 0.86, 0.96)
	branch_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(branch_hint)
	for pair in [
		{ "key": "win_commands", "label": "勝ったとき" },
		{ "key": "escape_commands", "label": "逃げたとき" },
		{ "key": "lose_commands", "label": "負けたとき" },
	]:
		var k := str(pair["key"])
		if not cmd.has(k) or typeof(cmd[k]) != TYPE_ARRAY:
			cmd[k] = []
		var b := Button.new()
		b.text = "一覧の「%s」行へ移動 (%d件)" % [str(pair["label"]), (cmd[k] as Array).size()]
		b.pressed.connect(func() -> void:
			_focus_sub_list(cmd[k])
		)
		_detail_box.add_child(b)


func _add_rate_setting_controls(
		cmd: Dictionary,
		title_label: String,
		mode_key: String,
		percent_key: String,
		var_key_name: String) -> void:
	var cur_mode := str(cmd.get(mode_key, "percent"))
	if cur_mode != "float_var":
		cur_mode = "percent"
	_add_labeled_option("%s 指定方法:" % title_label, MapEventCommand.RATE_SOURCE_OPTIONS, cur_mode, func(val: String) -> void:
		cmd[mode_key] = val
		_rebuild_detail()
	)
	if cur_mode == "float_var":
		_add_named_db_key_option("%s (小数点変数):" % title_label, _float_var_name_db, "小数点変数名DB", str(cmd.get(var_key_name, "1")), func(k: String) -> void:
			cmd[var_key_name] = k
		)
	else:
		_add_labeled_spin("%s (%%):" % title_label, float(cmd.get(percent_key, 100.0)), 0.0, 10000.0, 1.0, func(v: float) -> void:
			cmd[percent_key] = v
		)


func _build_bank_detail(cmd: Dictionary) -> void:
	_add_labeled_line("銀行名:", str(cmd.get("bank_name", "銀行")), func(t: String) -> void:
		cmd["bank_name"] = t
	)

	var cur_mode := "both"
	var can_dep := bool(cmd.get("allow_deposit", true))
	var can_wd := bool(cmd.get("allow_withdraw", true))
	if can_dep and not can_wd:
		cur_mode = "deposit_only"
	elif not can_dep and can_wd:
		cur_mode = "withdraw_only"
	elif not can_dep and not can_wd:
		cur_mode = "view_only"
	_add_labeled_option("利用モード:", [
		{ "id": "both", "label": "預入・引出（通常）" },
		{ "id": "deposit_only", "label": "預入専用（引出禁止）" },
		{ "id": "withdraw_only", "label": "引出専用（預入禁止）" },
		{ "id": "view_only", "label": "残高確認のみ（預入・引出禁止）" },
	], cur_mode, func(val: String) -> void:
		cmd["allow_deposit"] = (val == "both" or val == "deposit_only")
		cmd["allow_withdraw"] = (val == "both" or val == "withdraw_only")
		_rebuild_detail()
	)

	_add_labeled_spin("取引基本単位:", float(maxi(1, int(cmd.get("deposit_unit", 1)))), 1.0, 1000000.0, 1.0, func(v: float) -> void:
		cmd["deposit_unit"] = maxi(1, int(round(v)))
	)

	var note := Label.new()
	note.text = "所持金を銀行に預け入れ・引き出しできる画面を開きます。\n預金額はセーブデータに保存され、ゲーム内のどの「銀行の実行」コマンドからも共通口座として利用されます。"
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.modulate = Color(0.84, 0.90, 0.98)
	_detail_box.add_child(note)


func _build_item_storage_detail(cmd: Dictionary) -> void:
	_add_labeled_line("倉庫名:", str(cmd.get("storage_name", "アイテム倉庫")), func(t: String) -> void:
		cmd["storage_name"] = t
	)

	var cur_mode := "both"
	var can_dep := bool(cmd.get("allow_deposit", true))
	var can_wd := bool(cmd.get("allow_withdraw", true))
	if can_dep and not can_wd:
		cur_mode = "deposit_only"
	elif not can_dep and can_wd:
		cur_mode = "withdraw_only"
	elif not can_dep and not can_wd:
		cur_mode = "view_only"
	_add_labeled_option("利用モード:", [
		{ "id": "both", "label": "預入・引出（通常）" },
		{ "id": "deposit_only", "label": "預入専用（引出禁止）" },
		{ "id": "withdraw_only", "label": "引出専用（預入禁止）" },
		{ "id": "view_only", "label": "閲覧のみ（預入・引出禁止）" },
	], cur_mode, func(val: String) -> void:
		cmd["allow_deposit"] = (val == "both" or val == "deposit_only")
		cmd["allow_withdraw"] = (val == "both" or val == "withdraw_only")
		_rebuild_detail()
	)

	_detail_box.add_child(HSeparator.new())
	var kind_hdr := Label.new()
	kind_hdr.text = "出し入れ対象とする種別:"
	kind_hdr.add_theme_color_override("font_color", Color(0.68, 0.88, 1.0))
	_detail_box.add_child(kind_hdr)

	var add_kind_chk := func(label_txt: String, key: String) -> void:
		var chk := CheckBox.new()
		chk.text = label_txt
		chk.button_pressed = bool(cmd.get(key, true))
		chk.toggled.connect(func(pressed: bool) -> void:
			if _is_rebuilding:
				return
			cmd[key] = pressed
			_mark_changed()
			_refresh_list()
		)
		_detail_box.add_child(chk)

	add_kind_chk.call("通常アイテム（スキルDBのアイテム）を対象にする", "allow_items")
	add_kind_chk.call("通常装備を対象にする", "allow_equipments")
	add_kind_chk.call("未装備の錬成装備を対象にする", "allow_forged_equipments")

	var note := Label.new()
	note.text = "手持ちのアイテム・装備・未装備の錬成装備を倉庫に預け入れ・引き出しできる画面を開きます。\n倉庫内容はセーブデータに保存され、引き出す際は最大所持数・共有所持数タグ上限・錬成装備所持上限が自動的にチェックされます。"
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.modulate = Color(0.84, 0.90, 0.98)
	_detail_box.add_child(note)


func _build_shop_detail(cmd: Dictionary) -> void:
	_add_labeled_line("ショップ名:", str(cmd.get("shop_name", "道具・武具屋")), func(t: String) -> void:
		cmd["shop_name"] = t
	)

	var cur_type := str(cmd.get("currency_type", "gold")).strip_edges().to_lower()
	if cur_type.is_empty():
		cur_type = "gold"
	_add_labeled_option("使用通貨:", MapEventCommand.SHOP_CURRENCY_TYPE_OPTIONS, cur_type, func(val: String) -> void:
		cmd["currency_type"] = val
		_rebuild_detail()
	)

	var cur_shop_mode := "both"
	if bool(cmd.get("sell_only", false)):
		cur_shop_mode = "sell_only"
	elif bool(cmd.get("purchase_only", false)):
		cur_shop_mode = "purchase_only"
	_add_labeled_option("ショップモード:", [
		{ "id": "both", "label": "売買可能（通常）" },
		{ "id": "purchase_only", "label": "購入専用モード（売却禁止）" },
		{ "id": "sell_only", "label": "売却専用モード（購入禁止）" },
	], cur_shop_mode, func(val: String) -> void:
		cmd["purchase_only"] = (val == "purchase_only")
		cmd["sell_only"] = (val == "sell_only")
		_rebuild_detail()
	)

	_detail_box.add_child(HSeparator.new())
	var shop_rate_hdr := Label.new()
	shop_rate_hdr.text = "価格倍率設定（個別価格設定がある場合は 個別価格 × ショップ倍率 で計算）:"
	shop_rate_hdr.add_theme_color_override("font_color", Color(0.68, 0.88, 1.0))
	shop_rate_hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(shop_rate_hdr)
	_add_rate_setting_controls(cmd, "購入価格倍率", "buy_price_rate_mode", "buy_price_rate_percent", "buy_price_rate_var_key")
	_add_rate_setting_controls(cmd, "売却価格倍率", "sell_price_rate_mode", "sell_price_rate_percent", "sell_price_rate_var_key")
	_detail_box.add_child(HSeparator.new())

	if not cmd.has("goods") or typeof(cmd["goods"]) != TYPE_ARRAY:
		cmd["goods"] = []
	var goods: Array = cmd["goods"]

	var ghdr := Label.new()
	ghdr.text = "陳列商品リスト（空の場合はDBの全アイテム＆全装備を標準価格で販売）:"
	ghdr.add_theme_color_override("font_color", Color(0.68, 0.88, 1.0))
	ghdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(ghdr)

	var cur_unit := "G"
	if cur_type != "gold" and _system_db != null:
		if cur_type.begins_with("var_"):
			var vc_idx := int(cur_type.substr(4)) - 1
			var vc_entry: ShopCurrencyEntry = _system_db.get_variable_currency(vc_idx)
			cur_unit = vc_entry.unit.strip_edges() if (vc_entry != null and not vc_entry.unit.strip_edges().is_empty()) else "pt"
		elif cur_type.begins_with("item_"):
			var ic_idx := int(cur_type.substr(5)) - 1
			var ic_entry: ShopCurrencyEntry = _system_db.get_item_currency(ic_idx)
			cur_unit = ic_entry.unit.strip_edges() if (ic_entry != null and not ic_entry.unit.strip_edges().is_empty()) else "個"
	elif _system_db != null and not _system_db.currency_unit.strip_edges().is_empty():
		cur_unit = _system_db.currency_unit.strip_edges()

	for i in range(goods.size()):
		if typeof(goods[i]) != TYPE_DICTIONARY:
			continue
		var g: Dictionary = goods[i]
		var grow := HBoxContainer.new()
		grow.add_theme_constant_override("separation", 6)
		_detail_box.add_child(grow)

		var g_kind := str(g.get("kind", "item"))
		var g_id := str(g.get("id", ""))
		var kind_lbl := "[装備]" if g_kind == "equipment" else "[道具]"
		var glbl := Label.new()
		glbl.text = "%s %s" % [kind_lbl, g_id]
		glbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grow.add_child(glbl)

		var use_custom := bool(g.get("use_custom_price", false))
		var display_price := int(g.get("price", 100))
		if not use_custom:
			if g_kind == "equipment" and _equipment_db != null:
				var eq_ref := _equipment_db.get_equipment_by_id(g_id)
				if eq_ref != null:
					display_price = eq_ref.get_price_for_currency(cur_type)
			elif _skill_db != null:
				var sk_ref := _skill_db.get_skill_by_id(g_id)
				if sk_ref != null:
					display_price = sk_ref.get_price_for_currency(cur_type)

		var cust_chk := CheckBox.new()
		cust_chk.text = "個別価格"
		cust_chk.button_pressed = use_custom
		var g_ref := g
		cust_chk.toggled.connect(func(p: bool) -> void:
			if _is_rebuilding:
				return
			g_ref["use_custom_price"] = p
			_mark_changed()
			_rebuild_detail()
		)
		grow.add_child(cust_chk)

		var pspin := SpinBox.new()
		pspin.min_value = 0
		pspin.max_value = 999999999
		pspin.value = display_price
		pspin.editable = use_custom
		pspin.custom_minimum_size = Vector2(100, 0)
		pspin.value_changed.connect(func(v: float) -> void:
			if _is_rebuilding:
				return
			g_ref["price"] = int(v)
			_mark_changed()
		)
		grow.add_child(pspin)

		var del_g := Button.new()
		del_g.text = "削除"
		var gidx := i
		del_g.pressed.connect(func() -> void:
			goods.remove_at(gidx)
			_mark_changed()
			_refresh_all()
		)
		grow.add_child(del_g)

	var catalog: Array = []
	if _skill_db != null:
		for sk: SkillData in _skill_db.skills:
			if sk != null and sk.action_type == BattleAction.ACTION_TYPE_ITEM:
				var sk_price := sk.get_price_for_currency(cur_type)
				catalog.append({ "kind": "item", "id": sk.skill_id, "price": sk_price, "label": "[道具] %s (%d%s)" % [sk.display_name, sk_price, cur_unit] })
	if _equipment_db != null:
		for eq: EquipmentData in _equipment_db.equipments:
			if eq != null:
				var eq_price := eq.get_price_for_currency(cur_type)
				catalog.append({ "kind": "equipment", "id": eq.equipment_id, "price": eq_price, "label": "[装備] %s (%d%s)" % [eq.display_name, eq_price, cur_unit] })

	var add_grow := HBoxContainer.new()
	add_grow.add_theme_constant_override("separation", 6)
	_detail_box.add_child(add_grow)
	var gopt := OptionButton.new()
	gopt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in range(catalog.size()):
		gopt.add_item(str(catalog[i]["label"]), i)
	add_grow.add_child(gopt)
	var add_gbtn := Button.new()
	add_gbtn.text = "+ 商品追加"
	add_gbtn.disabled = catalog.is_empty()
	add_gbtn.pressed.connect(func() -> void:
		var sel := gopt.get_selected_id()
		if sel >= 0 and sel < catalog.size():
			var c: Dictionary = catalog[sel]
			goods.append({
				"kind": str(c["kind"]),
				"id": str(c["id"]),
				"use_custom_price": false,
				"price": int(c["price"]),
			})
			_mark_changed()
			_refresh_all()
	)
	add_grow.add_child(add_gbtn)


func _build_full_recover_detail(cmd: Dictionary) -> void:
	_add_party_target_selector(cmd)
	var note := Label.new()
	note.text = "対象の味方（戦闘不能者を含む）の HP・MP・TP を最大値まで回復し、付与されている状態異常をすべて解除します。"
	note.modulate = Color(0.75, 0.88, 0.98)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_change_hp_detail(cmd: Dictionary) -> void:
	_add_party_target_selector(cmd)
	var op := str(cmd.get("operation", "sub"))
	_add_labeled_option("操作内容:", [
		{ "id": "add", "label": "HPを増やす（回復）" },
		{ "id": "sub", "label": "HPを減らす（ダメージ）" },
	], op, func(val: String) -> void:
		cmd["operation"] = val
		_rebuild_detail()
	)
	var otype := str(cmd.get("operand_type", "const"))
	_add_labeled_option("増減値の指定:", [
		{ "id": "const", "label": "定数 (整数)" },
		{ "id": "int_var", "label": "通常変数 (DB参照)" },
	], otype, func(val: String) -> void:
		cmd["operand_type"] = val
		_rebuild_detail()
	)
	if otype == "int_var":
		_add_named_db_key_option("参照する通常変数:", _int_var_name_db, "通常変数名DB", str(cmd.get("var_key", "1")), func(val: String) -> void:
			cmd["var_key"] = val
		)
	else:
		_add_labeled_line("HP増減量 (正の整数):", str(maxi(0, int(cmd.get("amount", 20)))), func(t: String) -> void:
			cmd["amount"] = maxi(0, int(t))
		)

	if op == "sub":
		var ko_check := CheckBox.new()
		ko_check.text = "戦闘不能を許可する（OFFの場合はHP1で踏みとどまる）"
		ko_check.button_pressed = bool(cmd.get("allow_knockout", false))
		ko_check.toggled.connect(func(p: bool) -> void:
			if _is_rebuilding:
				return
			cmd["allow_knockout"] = p
			_mark_changed()
			_refresh_list()
		)
		_detail_box.add_child(ko_check)


func _build_change_mp_detail(cmd: Dictionary) -> void:
	_add_party_target_selector(cmd)
	_add_labeled_option("操作内容:", [
		{ "id": "add", "label": "MPを増やす" },
		{ "id": "sub", "label": "MPを減らす" },
	], str(cmd.get("operation", "add")), func(val: String) -> void:
		cmd["operation"] = val
	)
	var otype := str(cmd.get("operand_type", "const"))
	_add_labeled_option("増減値の指定:", [
		{ "id": "const", "label": "定数 (整数)" },
		{ "id": "int_var", "label": "通常変数 (DB参照)" },
	], otype, func(val: String) -> void:
		cmd["operand_type"] = val
		_rebuild_detail()
	)
	if otype == "int_var":
		_add_named_db_key_option("参照する通常変数:", _int_var_name_db, "通常変数名DB", str(cmd.get("var_key", "1")), func(val: String) -> void:
			cmd["var_key"] = val
		)
	else:
		_add_labeled_line("MP増減量 (正の整数):", str(maxi(0, int(cmd.get("amount", 10)))), func(t: String) -> void:
			cmd["amount"] = maxi(0, int(t))
		)


func _build_change_tp_detail(cmd: Dictionary) -> void:
	_add_party_target_selector(cmd)
	_add_labeled_option("操作内容:", [
		{ "id": "add", "label": "TPを増やす" },
		{ "id": "sub", "label": "TPを減らす" },
	], str(cmd.get("operation", "add")), func(val: String) -> void:
		cmd["operation"] = val
	)
	var otype := str(cmd.get("operand_type", "const"))
	_add_labeled_option("増減値の指定:", [
		{ "id": "const", "label": "定数 (数値)" },
		{ "id": "int_var", "label": "通常変数 (DB参照)" },
		{ "id": "float_var", "label": "小数点変数 (DB参照)" },
	], otype, func(val: String) -> void:
		cmd["operand_type"] = val
		_rebuild_detail()
	)
	if otype == "int_var":
		_add_named_db_key_option("参照する通常変数:", _int_var_name_db, "通常変数名DB", str(cmd.get("var_key", "1")), func(val: String) -> void:
			cmd["var_key"] = val
		)
	elif otype == "float_var":
		_add_named_db_key_option("参照する小数点変数:", _float_var_name_db, "小数点変数名DB", str(cmd.get("var_key", "1")), func(val: String) -> void:
			cmd["var_key"] = val
		)
	else:
		_add_labeled_line("TP増減量 (正の数値):", str(maxf(0.0, float(cmd.get("amount", 25.0)))), func(t: String) -> void:
			cmd["amount"] = maxf(0.0, float(t))
		)


func _build_change_status_detail(cmd: Dictionary) -> void:
	_add_party_target_selector(cmd)
	_add_labeled_option("操作内容:", [
		{ "id": "add", "label": "状態異常を付与する" },
		{ "id": "remove", "label": "状態異常を解除する" },
	], str(cmd.get("operation", "add")), func(val: String) -> void:
		cmd["operation"] = val
	)
	var st_opts: Array = []
	if _status_db != null:
		for st: StatusEffectData in _status_db.status_effects:
			if st != null and not st.status_id.is_empty():
				st_opts.append({ "id": st.status_id, "label": "%s (%s)" % [st.display_name, st.status_id] })
	if not st_opts.is_empty():
		var cur_sid := str(cmd.get("status_id", ""))
		if cur_sid.is_empty():
			cur_sid = str(st_opts[0]["id"])
			cmd["status_id"] = cur_sid
		_add_labeled_option("対象の状態異常:", st_opts, cur_sid, func(val: String) -> void:
			cmd["status_id"] = val
		)
	else:
		_add_labeled_line("状態異常ID:", str(cmd.get("status_id", "")), func(t: String) -> void:
			cmd["status_id"] = t
		)


func _build_item_options() -> Array:
	var opts: Array = []
	if _skill_db != null:
		for sk: SkillData in _skill_db.skills:
			if sk != null and sk.action_type == BattleAction.ACTION_TYPE_ITEM and not sk.skill_id.is_empty():
				opts.append({ "id": sk.skill_id, "label": "%s (%s)" % [sk.display_name, sk.skill_id] })
	return opts


func _build_equipment_options() -> Array:
	var opts: Array = []
	if _equipment_db != null:
		for eq: EquipmentData in _equipment_db.equipments:
			if eq != null and not eq.equipment_id.is_empty():
				opts.append({ "id": eq.equipment_id, "label": "%s (%s)" % [eq.display_name, eq.equipment_id] })
	return opts


## 非錬成装備のみ／錬成装備のみの装備選択肢を生成する共通ヘルパー
func _build_filtered_equipment_options(forged_only: bool) -> Array:
	var opts: Array = []
	if _equipment_db != null:
		for eq: EquipmentData in _equipment_db.equipments:
			if eq == null or eq.equipment_id.is_empty():
				continue
			if eq.is_forged_equipment != forged_only:
				continue
			var lbl := eq.display_name if not eq.display_name.is_empty() else eq.equipment_id
			opts.append({ "id": eq.equipment_id, "label": "%s (%s)" % [lbl, eq.equipment_id] })
	return opts


## マップあり時はドロップダウン、なし時は入力欄でイベントIDを指定する共通ヘルパー
func _add_event_id_selector(label_txt: String, current_id: String, on_change: Callable) -> void:
	var cur_ev_id := current_id.strip_edges()
	if _current_map_data != null:
		var ev_opts: Array[Dictionary] = [{ "id": "", "label": "（イベントを選択）" }]
		var found_ev := cur_ev_id.is_empty()
		for ev: MapEventData in _current_map_data.events:
			if ev == null:
				continue
			ev_opts.append({ "id": ev.event_id, "label": "%s (%s)" % [ev.event_name, ev.event_id] })
			if ev.event_id == cur_ev_id:
				found_ev = true
		if not found_ev:
			ev_opts.append({ "id": cur_ev_id, "label": "(未登録) %s" % cur_ev_id })
		_add_labeled_option(label_txt, ev_opts, cur_ev_id, on_change)
	else:
		_add_labeled_line(label_txt, cur_ev_id, func(txt: String) -> void:
			on_change.call(txt.strip_edges())
		, "例: event_1")


func _build_learnable_skill_options() -> Array:
	var opts: Array = []
	if _skill_db != null:
		for sk: SkillData in _skill_db.skills:
			if sk == null or sk.skill_id.is_empty():
				continue
			# アクティブスキル (0..6) または パッシブスキル (8) のみ選択可（アイテム=7 や敵専用行動は除外）
			if sk.action_type != BattleAction.ACTION_TYPE_ITEM and sk.action_type <= BattleAction.ACTION_TYPE_PASSIVE:
				var kind_lbl := "パッシブ" if sk.action_type == BattleAction.ACTION_TYPE_PASSIVE else "アクティブ"
				opts.append({ "id": sk.skill_id, "label": "[%s] %s (%s)" % [kind_lbl, sk.display_name, sk.skill_id] })
	return opts


func _add_int_operand_selector(cmd: Dictionary, const_label: String, default_amount: int = 1) -> void:
	var otype := str(cmd.get("operand_type", "const"))
	_add_labeled_option("増減値の指定:", [
		{ "id": "const", "label": "定数 (整数)" },
		{ "id": "int_var", "label": "通常変数 (DB参照)" },
	], otype, func(val: String) -> void:
		cmd["operand_type"] = val
		_rebuild_detail()
	)
	if otype == "int_var":
		_add_named_db_key_option("参照する通常変数:", _int_var_name_db, "通常変数名DB", str(cmd.get("var_key", "1")), func(val: String) -> void:
			cmd["var_key"] = val
		)
	else:
		_add_labeled_line(const_label, str(maxi(0, int(cmd.get("amount", default_amount)))), func(t: String) -> void:
			cmd["amount"] = maxi(0, int(t))
		)


func _build_change_level_detail(cmd: Dictionary) -> void:
	_add_party_target_selector(cmd)
	_add_labeled_option("操作内容:", [
		{ "id": "add", "label": "レベルを上げる" },
		{ "id": "sub", "label": "レベルを下げる" },
	], str(cmd.get("operation", "add")), func(val: String) -> void:
		cmd["operation"] = val
	)
	_add_int_operand_selector(cmd, "レベル増減値 (正の整数):", 1)
	var note := Label.new()
	note.text = "※レベルが1未満になる場合はLv1に、最大レベルを超える場合は最大レベルに補正されます。レベル変動時は現在経験値端数が0になり習得スキルも再同期されます。"
	note.modulate = Color(0.75, 0.88, 0.98)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_change_exp_detail(cmd: Dictionary) -> void:
	_add_party_target_selector(cmd)
	_add_labeled_option("操作内容:", [
		{ "id": "add", "label": "経験値を増やす" },
		{ "id": "sub", "label": "経験値を減らす（レベルダウン対応）" },
	], str(cmd.get("operation", "add")), func(val: String) -> void:
		cmd["operation"] = val
	)
	_add_int_operand_selector(cmd, "経験値増減量 (正の整数):", 50)
	var note := Label.new()
	note.text = "※経験値が0を下回った場合は自動的にレベルダウンします（下限はLv1・経験値0）。"
	note.modulate = Color(0.75, 0.88, 0.98)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_change_item_detail(cmd: Dictionary) -> void:
	var item_opts := _build_item_options()
	if not item_opts.is_empty():
		var cur_id := str(cmd.get("item_id", ""))
		var valid_ids := PackedStringArray()
		for o in item_opts:
			valid_ids.push_back(str(o["id"]))
		if cur_id.is_empty() or not valid_ids.has(cur_id):
			cur_id = str(item_opts[0]["id"])
			cmd["item_id"] = cur_id
		_add_labeled_option("対象アイテム（行動種別=アイテムのみ）:", item_opts, cur_id, func(val: String) -> void:
			cmd["item_id"] = val
		)
	else:
		var warn := Label.new()
		warn.text = "※スキルDBに「アイテム」種別のスキルが登録されていません。"
		warn.modulate = Color(1.0, 0.78, 0.45)
		_detail_box.add_child(warn)
	_add_labeled_option("操作内容:", [
		{ "id": "add", "label": "アイテムを増やす" },
		{ "id": "sub", "label": "アイテムを減らす" },
	], str(cmd.get("operation", "add")), func(val: String) -> void:
		cmd["operation"] = val
	)
	_add_int_operand_selector(cmd, "増減個数 (正の整数):", 1)


func _build_change_equipment_detail(cmd: Dictionary) -> void:
	var eq_opts := _build_equipment_options()
	if not eq_opts.is_empty():
		var cur_id := str(cmd.get("equipment_id", ""))
		var valid_ids := PackedStringArray()
		for o in eq_opts:
			valid_ids.push_back(str(o["id"]))
		if cur_id.is_empty() or not valid_ids.has(cur_id):
			cur_id = str(eq_opts[0]["id"])
			cmd["equipment_id"] = cur_id
		_add_labeled_option("対象装備:", eq_opts, cur_id, func(val: String) -> void:
			cmd["equipment_id"] = val
		)
	else:
		var warn := Label.new()
		warn.text = "※装備DBに装備品が登録されていません。"
		warn.modulate = Color(1.0, 0.78, 0.45)
		_detail_box.add_child(warn)
	_add_labeled_option("操作内容:", [
		{ "id": "add", "label": "装備を増やす" },
		{ "id": "sub", "label": "装備を減らす" },
	], str(cmd.get("operation", "add")), func(val: String) -> void:
		cmd["operation"] = val
	)
	_add_int_operand_selector(cmd, "増減個数 (正の整数):", 1)


func _build_change_skill_detail(cmd: Dictionary) -> void:
	var actor_opts := _build_ally_options(true)
	if not actor_opts.is_empty():
		var cur_aid := str(cmd.get("actor_id", ""))
		var scope := str(cmd.get("target_scope", "actor"))
		_add_labeled_option("対象:", [
			{ "id": "actor", "label": "対象の味方単体" },
			{ "id": "all", "label": "パーティ全員" },
		], scope, func(val: String) -> void:
			cmd["target_scope"] = val
			_rebuild_detail()
		)
		if scope == "actor":
			_add_labeled_option("対象の味方:", actor_opts, cur_aid, func(val: String) -> void:
				cmd["actor_id"] = val
			)
	var sk_opts := _build_learnable_skill_options()
	if not sk_opts.is_empty():
		var cur_sid := str(cmd.get("skill_id", ""))
		var valid_sids := PackedStringArray()
		for o in sk_opts:
			valid_sids.push_back(str(o["id"]))
		if cur_sid.is_empty() or not valid_sids.has(cur_sid):
			cur_sid = str(sk_opts[0]["id"])
			cmd["skill_id"] = cur_sid
		_add_labeled_option("対象スキル（アクティブ/パッシブのみ）:", sk_opts, cur_sid, func(val: String) -> void:
			cmd["skill_id"] = val
		)
	else:
		var warn := Label.new()
		warn.text = "※スキルDBにアクティブスキルまたはパッシブスキルが登録されていません。"
		warn.modulate = Color(1.0, 0.78, 0.45)
		_detail_box.add_child(warn)
	_add_labeled_option("操作内容:", [
		{ "id": "add", "label": "スキルを覚える（習得）" },
		{ "id": "remove", "label": "スキルを忘れる（忘却）" },
	], str(cmd.get("operation", "add")), func(val: String) -> void:
		cmd["operation"] = val
	)


func _build_change_party_detail(cmd: Dictionary) -> void:
	var ally_opts := _build_ally_options(false)
	if not ally_opts.is_empty():
		var cur_aid := str(cmd.get("actor_id", ""))
		if cur_aid.is_empty():
			cur_aid = str(ally_opts[0]["id"])
			cmd["actor_id"] = cur_aid
		_add_labeled_option("対象の味方バトラー:", ally_opts, cur_aid, func(val: String) -> void:
			cmd["actor_id"] = val
		)
	else:
		_add_labeled_line("味方バトラーID:", str(cmd.get("actor_id", "")), func(t: String) -> void:
			cmd["actor_id"] = t
		)

	var op := str(cmd.get("operation", "add"))
	_add_labeled_option("操作内容:", [
		{ "id": "add", "label": "パーティに加える（加入）" },
		{ "id": "remove", "label": "パーティから外す（離脱）" },
		{ "id": "add_to_reserve", "label": "控えに入れる" },
		{ "id": "move_party_to_reserve", "label": "戦闘メンバーにいるなら控えに入れる" },
		{ "id": "move_reserve_to_party", "label": "控えメンバーにいるなら戦闘メンバーに入れる" },
	], op, func(val: String) -> void:
		cmd["operation"] = val
		_rebuild_detail()
	)

	if op == "add" or op == "add_to_reserve":
		var init_check := CheckBox.new()
		init_check.text = "加入/控え追加時にステータス・レベル・装備を初期状態へリセットする"
		init_check.button_pressed = bool(cmd.get("initialize", false))
		init_check.toggled.connect(func(p: bool) -> void:
			if _is_rebuilding:
				return
			cmd["initialize"] = p
			_mark_changed()
			_refresh_list()
		)
		_detail_box.add_child(init_check)

		var note := Label.new()
		if op == "add":
			note.text = "※パーティ人数がシステムDBの「パーティメンバー最大数」に達している場合は加入しません。"
		else:
			note.text = "※既に戦闘メンバーにいる場合は控えへ移し、未加入の場合は控えメンバーとして追加します。"
		note.modulate = Color(0.75, 0.88, 0.98)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_detail_box.add_child(note)
	elif op == "move_party_to_reserve":
		var note2 := Label.new()
		note2.text = "※現在戦闘メンバーにいる場合のみ控えメンバーへ移動します（いない場合は何もしません）。"
		note2.modulate = Color(0.75, 0.88, 0.98)
		note2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_detail_box.add_child(note2)
	elif op == "move_reserve_to_party":
		var note3 := Label.new()
		note3.text = "※現在控えメンバーにいる場合のみ戦闘メンバーへ移動します（最大人数に達している場合は移動しません）。"
		note3.modulate = Color(0.75, 0.88, 0.98)
		note3.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_detail_box.add_child(note3)


func _build_name_input_detail(cmd: Dictionary) -> void:
	var ally_opts := _build_ally_options(false)
	if not ally_opts.is_empty():
		var cur_aid := str(cmd.get("actor_id", ""))
		if cur_aid.is_empty():
			cur_aid = str(ally_opts[0]["id"])
			cmd["actor_id"] = cur_aid
		_add_labeled_option("対象味方キャラ:", ally_opts, cur_aid, func(val: String) -> void:
			cmd["actor_id"] = val
		)
	else:
		_add_labeled_line("対象味方キャラID:", str(cmd.get("actor_id", "")), func(t: String) -> void:
			cmd["actor_id"] = t
		)

	_add_labeled_spin(
		"入力文字数 (1〜16文字):",
		clampi(int(cmd.get("max_length", 8)), NameInputOverlay.MIN_NAME_LENGTH, NameInputOverlay.MAX_NAME_LENGTH),
		NameInputOverlay.MIN_NAME_LENGTH,
		NameInputOverlay.MAX_NAME_LENGTH,
		1.0,
		func(val: float) -> void:
			cmd["max_length"] = clampi(int(val), NameInputOverlay.MIN_NAME_LENGTH, NameInputOverlay.MAX_NAME_LENGTH)
	)

	var init_check := CheckBox.new()
	init_check.text = "変更前名前初期入力（ONで現在の名前を入力欄に初期表示・最大文字数超過時は末尾切り詰め）"
	init_check.button_pressed = bool(cmd.get("use_initial_name", true))
	init_check.toggled.connect(func(p: bool) -> void:
		if _is_rebuilding:
			return
		cmd["use_initial_name"] = p
		_mark_changed()
		_refresh_list()
	)
	_detail_box.add_child(init_check)

	var cancel_check := CheckBox.new()
	cancel_check.text = "キャンセル可能フラグ（ONでキャンセル操作による中断を許可 / OFFで無効化）"
	cancel_check.button_pressed = bool(cmd.get("allow_cancel", true))
	cancel_check.toggled.connect(func(p: bool) -> void:
		if _is_rebuilding:
			return
		cmd["allow_cancel"] = p
		_mark_changed()
		_refresh_list()
	)
	_detail_box.add_child(cancel_check)

	var note := Label.new()
	note.text = "※使用可能文字種：ひらがな / カタカナ / 数字 / 大文字英字(A〜Z) / 小文字英字(a〜z)\n※決定時は空文字/空白のみ、数字・記号のみ、NGWord.txt、システム設定NGワード、重複防止味方リストを検証します。"
	note.modulate = Color(0.75, 0.88, 0.98)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_job_options() -> Array:
	var out: Array = []
	if _job_db == null:
		return out
	for j_raw in _job_db.jobs:
		var j := j_raw as JobData
		if j != null and not j.job_id.is_empty():
			out.append({ "id": j.job_id, "label": "%s (%s)" % [j.display_name, j.job_id] })
	return out


func _build_job_multi_selector(cmd: Dictionary, key: String, title_text: String) -> void:
	var hdr := Label.new()
	hdr.text = title_text
	hdr.modulate = Color(0.82, 0.92, 1.0)
	_detail_box.add_child(hdr)

	var job_opts := _build_job_options()
	if job_opts.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "（職業DBに職業が登録されていません）"
		empty_lbl.modulate = Color(0.75, 0.78, 0.85)
		_detail_box.add_child(empty_lbl)
		return

	var cur_ids: Array = []
	var raw_arr = cmd.get(key, [])
	if raw_arr is Array or raw_arr is PackedStringArray:
		for x in raw_arr:
			var s := str(x).strip_edges()
			if not s.is_empty() and not cur_ids.has(s):
				cur_ids.append(s)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 4)
	_detail_box.add_child(grid)

	for jo in job_opts:
		var jid := str(jo["id"])
		var cb := CheckBox.new()
		cb.text = str(jo["label"])
		cb.button_pressed = cur_ids.has(jid)
		cb.toggled.connect(func(pressed: bool) -> void:
			if _is_rebuilding:
				return
			var next_ids: Array = []
			var src = cmd.get(key, [])
			if src is Array or src is PackedStringArray:
				for x in src:
					var sx := str(x).strip_edges()
					if not sx.is_empty() and sx != jid and not next_ids.has(sx):
						next_ids.append(sx)
			if pressed:
				next_ids.append(jid)
			cmd[key] = next_ids
			_mark_changed()
			_refresh_list()
		)
		grid.add_child(cb)


func _build_set_job_unlock_flag_detail(cmd: Dictionary) -> void:
	var job_opts := _build_job_options()
	if not job_opts.is_empty():
		var cur_jid := str(cmd.get("job_id", ""))
		if cur_jid.is_empty():
			cur_jid = str(job_opts[0]["id"])
			cmd["job_id"] = cur_jid
		_add_labeled_option("対象職業:", job_opts, cur_jid, func(val: String) -> void:
			cmd["job_id"] = val
		)
	else:
		_add_labeled_line("対象職業ID:", str(cmd.get("job_id", "")), func(t: String) -> void:
			cmd["job_id"] = t
		)

	_add_labeled_option("フラグ:", [
		{ "id": "on", "label": "ON（転職許可）" },
		{ "id": "off", "label": "OFF（転職不可）" },
	], "on" if bool(cmd.get("enabled", true)) else "off", func(val: String) -> void:
		cmd["enabled"] = (val == "on")
	)

	var note := Label.new()
	note.text = "※職業DBの「常時転職可フラグ」がOFFの職業を、イベントで転職可能／不可に切り替えます。"
	note.modulate = Color(0.75, 0.88, 0.98)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_change_job_detail(cmd: Dictionary) -> void:
	var ally_opts := _build_ally_options(false)
	if not ally_opts.is_empty():
		var cur_aid := str(cmd.get("actor_id", ""))
		if cur_aid.is_empty():
			cur_aid = str(ally_opts[0]["id"])
			cmd["actor_id"] = cur_aid
		_add_labeled_option("対象味方:", ally_opts, cur_aid, func(val: String) -> void:
			cmd["actor_id"] = val
		)
	else:
		_add_labeled_line("対象味方ID:", str(cmd.get("actor_id", "")), func(t: String) -> void:
			cmd["actor_id"] = t
		)

	_build_job_multi_selector(cmd, "job_ids", "対象職業（複数選択可・シングルクラス時は先頭1職のみ適用）:")

	var note := Label.new()
	note.text = "※職業変更禁止・転職禁止職業・クラスロックタグ・イベントによる職業タグロックは優先して制限されます。"
	note.modulate = Color(0.75, 0.88, 0.98)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_change_job_level_detail(cmd: Dictionary) -> void:
	var ally_opts := _build_ally_options(false)
	if not ally_opts.is_empty():
		var cur_aid := str(cmd.get("actor_id", ""))
		if cur_aid.is_empty():
			cur_aid = str(ally_opts[0]["id"])
			cmd["actor_id"] = cur_aid
		_add_labeled_option("対象味方:", ally_opts, cur_aid, func(val: String) -> void:
			cmd["actor_id"] = val
		)
	else:
		_add_labeled_line("対象味方ID:", str(cmd.get("actor_id", "")), func(t: String) -> void:
			cmd["actor_id"] = t
		)

	_build_job_multi_selector(cmd, "job_ids", "対象職業（複数選択可）:")

	_add_labeled_spin(
		"対象レベル (1〜999):",
		clampi(int(cmd.get("target_level", 1)), 1, 999),
		1,
		999,
		1.0,
		func(val: float) -> void:
			cmd["target_level"] = clampi(int(val), 1, 999)
	)

	_add_labeled_option("演算:", [
		{ "id": "set", "label": "代入（対象レベルで上書き）" },
		{ "id": "raise", "label": "引き上げ（現在Lvが上回っていれば維持）" },
	], str(cmd.get("operation", "set")), func(val: String) -> void:
		cmd["operation"] = val
	)

	var note := Label.new()
	note.text = "※クラスロックタグ・イベントによる職業タグロック対象の職業はレベル操作されません。"
	note.modulate = Color(0.75, 0.88, 0.98)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_lock_job_tag_detail(cmd: Dictionary) -> void:
	var ally_opts := _build_ally_options(false)
	if not ally_opts.is_empty():
		var cur_aid := str(cmd.get("actor_id", ""))
		if cur_aid.is_empty():
			cur_aid = str(ally_opts[0]["id"])
			cmd["actor_id"] = cur_aid
		_add_labeled_option("対象味方:", ally_opts, cur_aid, func(val: String) -> void:
			cmd["actor_id"] = val
		)
	else:
		_add_labeled_line("対象味方ID:", str(cmd.get("actor_id", "")), func(t: String) -> void:
			cmd["actor_id"] = t
		)

	_add_labeled_line("対象職業タグ (1個):", str(cmd.get("class_tag", "")), func(t: String) -> void:
		cmd["class_tag"] = t.strip_edges()
	, "例: warrior")

	_add_labeled_option("フラグ:", [
		{ "id": "lock", "label": "ロック（レベル操作・所属変更を禁止）" },
		{ "id": "unlock", "label": "ロック解除（許可）" },
	], "lock" if bool(cmd.get("locked", true)) else "unlock", func(val: String) -> void:
		cmd["locked"] = (val == "lock")
	)

	var note := Label.new()
	note.text = "※対象職業タグは1個のみ指定してください。バトラー初期設定の「クラスロックタグ」と合わせて判定されます。"
	note.modulate = Color(0.75, 0.88, 0.98)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_change_mastery_detail(cmd: Dictionary) -> void:
	_add_labeled_option("操作内容:", [
		{ "id": "add", "label": "覚える" },
		{ "id": "remove", "label": "忘れる" },
	], str(cmd.get("operation", "add")), func(val: String) -> void:
		cmd["operation"] = val
	)
	var ally_opts := _build_ally_options(false)
	var cur_aid := str(cmd.get("actor_id", ""))
	if not ally_opts.is_empty():
		if cur_aid.is_empty():
			cur_aid = str(ally_opts[0]["id"])
			cmd["actor_id"] = cur_aid
		_add_labeled_option("味方:", ally_opts, cur_aid, func(val: String) -> void:
			cmd["actor_id"] = val
		)
	else:
		_add_labeled_line("味方バトラーID:", cur_aid, func(t: String) -> void:
			cmd["actor_id"] = t.strip_edges()
		)
	var m_opts: Array = []
	if _mastery_db != null and _mastery_db.get("masteries") is Array:
		for m_raw in _mastery_db.masteries:
			var md := m_raw as MasteryData
			if md != null and not md.mastery_id.is_empty():
				m_opts.append({ "id": md.mastery_id, "label": "%s (%s)" % [md.display_name, md.mastery_id] })
	if not m_opts.is_empty():
		var cur_mid := str(cmd.get("mastery_id", ""))
		if cur_mid.is_empty():
			cur_mid = str(m_opts[0]["id"])
			cmd["mastery_id"] = cur_mid
		_add_labeled_option("対象極意強化:", m_opts, cur_mid, func(val: String) -> void:
			cmd["mastery_id"] = val
		)
	else:
		_add_labeled_line("対象極意強化ID:", str(cmd.get("mastery_id", "")), func(t: String) -> void:
			cmd["mastery_id"] = t.strip_edges()
		)


func _build_set_skill_slot_detail(cmd: Dictionary) -> void:
	var note := Label.new()
	note.text = "スキルスロット制が有効な時のみ動作します。\n・セット：空きがありCPが足りている場合のみセット（不足時はスルー）\n・セット解除：セットされている場合のみ解除（未セット時はスルー）"
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.modulate = Color(0.82, 0.88, 0.96)
	_detail_box.add_child(note)
	_add_labeled_option("操作内容:", [
		{ "id": "equip", "label": "セット" },
		{ "id": "unequip", "label": "セット解除" },
	], str(cmd.get("operation", "equip")), func(val: String) -> void:
		cmd["operation"] = val
	)
	var ally_opts := _build_ally_options(false)
	var cur_aid := str(cmd.get("actor_id", ""))
	if not ally_opts.is_empty():
		if cur_aid.is_empty():
			cur_aid = str(ally_opts[0]["id"])
			cmd["actor_id"] = cur_aid
		_add_labeled_option("味方:", ally_opts, cur_aid, func(val: String) -> void:
			cmd["actor_id"] = val
		)
	else:
		_add_labeled_line("味方バトラーID:", cur_aid, func(t: String) -> void:
			cmd["actor_id"] = t.strip_edges()
		)
	var sk_opts: Array = []
	if _skill_db != null:
		for sk: SkillData in _skill_db.skills:
			if sk != null and not sk.skill_id.is_empty():
				sk_opts.append({ "id": sk.skill_id, "label": "%s (%s)" % [sk.display_name, sk.skill_id] })
	if not sk_opts.is_empty():
		var cur_sid := str(cmd.get("skill_id", ""))
		if cur_sid.is_empty():
			cur_sid = str(sk_opts[0]["id"])
			cmd["skill_id"] = cur_sid
		_add_labeled_option("対象スキル:", sk_opts, cur_sid, func(val: String) -> void:
			cmd["skill_id"] = val
		)
	else:
		_add_labeled_line("対象スキルID:", str(cmd.get("skill_id", "")), func(t: String) -> void:
			cmd["skill_id"] = t.strip_edges()
		)


func _build_change_actor_equip_lock_detail(cmd: Dictionary) -> void:
	_add_labeled_option("操作内容:", [
		{ "id": "allow", "label": "装備変更許可" },
		{ "id": "deny", "label": "装備変更禁止" },
	], "deny" if bool(cmd.get("locked", true)) else "allow", func(val: String) -> void:
		cmd["locked"] = (val == "deny")
	)
	var ally_opts := _build_ally_options(false)
	var cur_aid := str(cmd.get("actor_id", ""))
	if not ally_opts.is_empty():
		if cur_aid.is_empty():
			cur_aid = str(ally_opts[0]["id"])
			cmd["actor_id"] = cur_aid
		_add_labeled_option("味方:", ally_opts, cur_aid, func(val: String) -> void:
			cmd["actor_id"] = val
		)
	else:
		_add_labeled_line("味方バトラーID:", cur_aid, func(t: String) -> void:
			cmd["actor_id"] = t.strip_edges()
		)


func _build_grant_random_item_detail(cmd: Dictionary) -> void:
	if not cmd.has("candidates") or typeof(cmd["candidates"]) != TYPE_ARRAY:
		cmd["candidates"] = []
	var candidates: Array = cmd["candidates"]

	var note := Label.new()
	note.text = "獲得候補リストの中から「獲得優先度」を重みとしたランダム抽選で1件を獲得します（優先度が高いほど当選しやすくなります）。"
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.modulate = Color(0.82, 0.88, 0.96)
	_detail_box.add_child(note)

	var item_opts: Array = []
	if _skill_db != null:
		for sk: SkillData in _skill_db.skills:
			if sk != null and sk.action_type == BattleAction.ACTION_TYPE_ITEM and not sk.skill_id.is_empty():
				item_opts.append({ "id": sk.skill_id, "label": "%s (%s)" % [sk.display_name, sk.skill_id] })
	var normal_eq_opts: Array = []
	var forged_eq_opts: Array = []
	if _equipment_db != null:
		for eq_raw in _equipment_db.equipments:
			var eq := eq_raw as EquipmentData
			if eq == null or eq.equipment_id.is_empty():
				continue
			if eq.is_forged_equipment:
				forged_eq_opts.append({ "id": eq.equipment_id, "label": "%s (%s)" % [eq.display_name, eq.equipment_id] })
			else:
				normal_eq_opts.append({ "id": eq.equipment_id, "label": "%s (%s)" % [eq.display_name, eq.equipment_id] })

	for i in range(candidates.size()):
		if typeof(candidates[i]) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = candidates[i]
		var card := PanelContainer.new()
		var pad := MarginContainer.new()
		pad.add_theme_constant_override("margin_left", 8)
		pad.add_theme_constant_override("margin_top", 6)
		pad.add_theme_constant_override("margin_right", 8)
		pad.add_theme_constant_override("margin_bottom", 6)
		card.add_child(pad)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 4)
		pad.add_child(vb)
		_detail_box.add_child(card)

		var hdr := HBoxContainer.new()
		vb.add_child(hdr)
		var h_lbl := Label.new()
		h_lbl.text = "候補 %d" % (i + 1)
		h_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hdr.add_child(h_lbl)
		var del_btn := Button.new()
		del_btn.text = "削除"
		var c_idx := i
		del_btn.pressed.connect(func() -> void:
			candidates.remove_at(c_idx)
			_mark_changed()
			_refresh_list()
			_rebuild_detail()
		)
		hdr.add_child(del_btn)

		var e_ref := entry
		var cur_kind := str(entry.get("kind", "item"))
		var kind_row := HBoxContainer.new()
		vb.add_child(kind_row)
		var k_lbl := Label.new()
		k_lbl.text = "獲得種別:"
		k_lbl.custom_minimum_size = Vector2(140, 0)
		kind_row.add_child(k_lbl)
		var k_opt := OptionButton.new()
		var kinds := [
			{ "id": "item", "label": "アイテム" },
			{ "id": "equipment", "label": "装備" },
			{ "id": "forged_equipment", "label": "錬成装備" },
		]
		var k_sel := 0
		for ki in range(kinds.size()):
			k_opt.add_item(str(kinds[ki]["label"]), ki)
			if str(kinds[ki]["id"]) == cur_kind:
				k_sel = ki
		k_opt.select(k_sel)
		k_opt.item_selected.connect(func(sel_i: int) -> void:
			if _is_rebuilding:
				return
			e_ref["kind"] = str(kinds[sel_i]["id"])
			_mark_changed()
			_rebuild_detail()
		)
		kind_row.add_child(k_opt)

		if cur_kind == "item":
			_add_candidate_target_option(vb, "獲得アイテム:", item_opts, e_ref, "item_id")
			_add_candidate_int_spin(vb, "獲得個数 (0〜999999):", e_ref, "count", 0, 999999, 1)
		elif cur_kind == "equipment":
			_add_candidate_target_option(vb, "獲得装備:", normal_eq_opts, e_ref, "equipment_id")
			_add_candidate_int_spin(vb, "獲得個数 (0〜999999):", e_ref, "count", 0, 999999, 1)
		else:
			_add_candidate_target_option(vb, "獲得錬成装備:", forged_eq_opts, e_ref, "forged_equipment_id")
			_add_candidate_int_spin(vb, "獲得装備レベル (1〜999):", e_ref, "equip_level", 1, 999, 1)
			_add_candidate_int_spin(vb, "獲得追加効果数 (0〜6):", e_ref, "affix_count", 0, 6, 0)
		_add_candidate_int_spin(vb, "獲得優先度 (重み):", e_ref, "priority", 1, 999999, 10)

	var add_btn := Button.new()
	add_btn.text = "+ 獲得候補を追加"
	add_btn.pressed.connect(func() -> void:
		var def_item := str(item_opts[0]["id"]) if not item_opts.is_empty() else ""
		var def_eq := str(normal_eq_opts[0]["id"]) if not normal_eq_opts.is_empty() else ""
		var def_feq := str(forged_eq_opts[0]["id"]) if not forged_eq_opts.is_empty() else ""
		candidates.append({
			"kind": "item",
			"item_id": def_item,
			"equipment_id": def_eq,
			"forged_equipment_id": def_feq,
			"count": 1,
			"equip_level": 1,
			"affix_count": 0,
			"priority": 10,
		})
		_mark_changed()
		_refresh_list()
		_rebuild_detail()
	)
	_detail_box.add_child(add_btn)


func _add_candidate_target_option(parent: VBoxContainer, label_txt: String, opts: Array, entry: Dictionary, key: String) -> void:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var lbl := Label.new()
	lbl.text = label_txt
	lbl.custom_minimum_size = Vector2(140, 0)
	row.add_child(lbl)
	if opts.is_empty():
		var le := LineEdit.new()
		le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		le.text = str(entry.get(key, ""))
		le.text_changed.connect(func(t: String) -> void:
			if _is_rebuilding:
				return
			entry[key] = t.strip_edges()
			_mark_changed()
		)
		row.add_child(le)
		return
	var opt := OptionButton.new()
	opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var cur := str(entry.get(key, ""))
	if cur.is_empty():
		cur = str(opts[0]["id"])
		entry[key] = cur
	var sel := 0
	for i in range(opts.size()):
		opt.add_item(str(opts[i]["label"]), i)
		if str(opts[i]["id"]) == cur:
			sel = i
	opt.select(sel)
	opt.item_selected.connect(func(idx: int) -> void:
		if _is_rebuilding or idx < 0 or idx >= opts.size():
			return
		entry[key] = str(opts[idx]["id"])
		_mark_changed()
	)
	row.add_child(opt)


func _add_candidate_int_spin(parent: VBoxContainer, label_txt: String, entry: Dictionary, key: String, min_v: int, max_v: int, default_v: int) -> void:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var lbl := Label.new()
	lbl.text = label_txt
	lbl.custom_minimum_size = Vector2(180, 0)
	row.add_child(lbl)
	var spin := SpinBox.new()
	spin.min_value = min_v
	spin.max_value = max_v
	spin.step = 1.0
	spin.value = clampi(int(entry.get(key, default_v)), min_v, max_v)
	spin.custom_minimum_size = Vector2(130, 0)
	spin.value_changed.connect(func(v: float) -> void:
		if _is_rebuilding:
			return
		entry[key] = clampi(int(v), min_v, max_v)
		_mark_changed()
	)
	row.add_child(spin)


func _build_inventory_stash_detail(cmd: Dictionary, is_restore: bool) -> void:
	var note := Label.new()
	if is_restore:
		note.text = "指定スロット（1〜20）に退避したアイテム・装備・錬成装備をバッグへ復元します。"
	else:
		note.text = "現在所持しているアイテム・装備・未装備の錬成装備を指定スロット（1〜20）へ退避し、バッグから一時的に外します。"
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.modulate = Color(0.82, 0.88, 0.96)
	_detail_box.add_child(note)
	_add_labeled_spin("アイテム退避番号 (1〜20):", float(clampi(int(cmd.get("slot_idx", 1)), 1, 20)), 1.0, 20.0, 1.0, func(v: float) -> void:
		cmd["slot_idx"] = clampi(int(v), 1, 20)
	)


func _build_open_job_screen_detail(cmd: Dictionary) -> void:
	var note := Label.new()
	note.text = "既存の職業画面を呼び出します。指定した味方がパーティにいる場合はその味方を選択した状態で開きます。"
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.modulate = Color(0.82, 0.88, 0.96)
	_detail_box.add_child(note)
	var ally_opts := _build_ally_options(false)
	var cur_aid := str(cmd.get("actor_id", ""))
	if not ally_opts.is_empty():
		if cur_aid.is_empty():
			cur_aid = str(ally_opts[0]["id"])
			cmd["actor_id"] = cur_aid
		_add_labeled_option("味方:", ally_opts, cur_aid, func(val: String) -> void:
			cmd["actor_id"] = val
		)
	else:
		_add_labeled_line("味方バトラーID:", cur_aid, func(t: String) -> void:
			cmd["actor_id"] = t.strip_edges()
		)


func _build_grant_forged_equip_detail(cmd: Dictionary) -> void:
	var forged_opts: Array = []
	if _equipment_db != null:
		for eq_raw in _equipment_db.equipments:
			var eq := eq_raw as EquipmentData
			if eq != null and eq.is_forged_equipment and not eq.equipment_id.is_empty():
				forged_opts.append({ "id": eq.equipment_id, "label": "%s (%s)" % [eq.display_name, eq.equipment_id] })
	if not forged_opts.is_empty():
		var cur_eid := str(cmd.get("equipment_id", ""))
		if cur_eid.is_empty():
			cur_eid = str(forged_opts[0]["id"])
			cmd["equipment_id"] = cur_eid
		_add_labeled_option("入手装備（錬成装備のみ）:", forged_opts, cur_eid, func(val: String) -> void:
			cmd["equipment_id"] = val
		)
	else:
		var warn := Label.new()
		warn.text = "※装備DBで「錬成装備フラグ」がONの装備が見つかりません。"
		warn.modulate = Color(1.0, 0.72, 0.55)
		_detail_box.add_child(warn)
		_add_labeled_line("入手装備ID:", str(cmd.get("equipment_id", "")), func(t: String) -> void:
			cmd["equipment_id"] = t.strip_edges()
		)

	_add_labeled_spin("装備レベル (0〜999):", clampi(int(cmd.get("equip_level", 0)), 0, 999), 0, 999, 1.0, func(val: float) -> void:
		cmd["equip_level"] = clampi(int(val), 0, 999)
	)
	_add_labeled_spin("追加効果数 (0〜6):", clampi(int(cmd.get("affix_count", 0)), 0, 6), 0, 6, 1.0, func(val: float) -> void:
		cmd["affix_count"] = clampi(int(val), 0, 6)
	)
	var note := Label.new()
	note.text = "※所持数がシステム設定の「錬成装備所持個数上限」に達している場合は入手不可となります。"
	note.modulate = Color(0.75, 0.88, 0.98)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_forged_ui_note_detail(text: String) -> void:
	var note := Label.new()
	note.text = text + "\n※装備中の錬成装備は保護され、選択不可となります。"
	note.modulate = Color(0.75, 0.88, 0.98)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_ng_plus_note_detail(text: String) -> void:
	var note := Label.new()
	note.text = text
	note.modulate = Color(0.75, 0.88, 0.98)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_set_flag_detail(cmd: Dictionary) -> void:
	_add_named_db_key_option("フラグ (フラグ名DB):", _flag_name_db, "フラグ名DB", str(cmd.get("flag_key", "1")), func(val: String) -> void:
		cmd["flag_key"] = val
	)
	_add_labeled_option("操作内容:", [
		{ "id": "on", "label": "ON にする" },
		{ "id": "off", "label": "OFF にする" },
		{ "id": "toggle", "label": "ON / OFF を反転する" },
	], str(cmd.get("operation", "on")), func(val: String) -> void:
		cmd["operation"] = val
	)


func _build_set_int_var_detail(cmd: Dictionary) -> void:
	_add_named_db_key_option("通常変数 (通常変数名DB):", _int_var_name_db, "通常変数名DB", str(cmd.get("var_key", "1")), func(val: String) -> void:
		cmd["var_key"] = val
	)
	_add_labeled_option("演算:", MapEventCommand.INT_VAR_OP_OPTIONS, str(cmd.get("operation", "set")), func(val: String) -> void:
		cmd["operation"] = val
	)
	var otype := str(cmd.get("operand_type", "const"))
	_add_labeled_option("オペランド種別:", [
		{ "id": "const", "label": "定数 (整数)" },
		{ "id": "int_var", "label": "別の通常変数 (DB参照)" },
		{ "id": "random", "label": "乱数 (最小〜最大)" },
		{ "id": "float_var", "label": "小数点変数 (DB参照・四捨五入)" },
		{ "id": "self_int_var", "label": "セルフ通常変数 (1〜5)" },
	], otype, func(val: String) -> void:
		cmd["operand_type"] = val
		_rebuild_detail()
	)

	if otype == "int_var":
		_add_named_db_key_option("参照する通常変数:", _int_var_name_db, "通常変数名DB", str(cmd.get("other_var_key", "1")), func(val: String) -> void:
			cmd["other_var_key"] = val
		)
	elif otype == "random":
		_add_labeled_line("乱数 最小値 (整数):", str(int(cmd.get("rand_min", 1))), func(t: String) -> void:
			cmd["rand_min"] = MapRuntimeSession.clamp_int_var(int(t))
		)
		_add_labeled_line("乱数 最大値 (整数):", str(int(cmd.get("rand_max", 10))), func(t: String) -> void:
			cmd["rand_max"] = MapRuntimeSession.clamp_int_var(int(t))
		)
	elif otype == "float_var":
		_add_named_db_key_option("参照する小数点変数 (四捨五入):", _float_var_name_db, "小数点変数名DB", str(cmd.get("other_var_key", "1")), func(val: String) -> void:
			cmd["other_var_key"] = val
		)
	elif otype == "self_int_var":
		if _is_game_start_event:
			var warn := Label.new()
			warn.text = "【注意】マップイベント以外（ゲーム開始時イベント等）ではセルフ通常変数の参照は 0 として扱われます。"
			warn.modulate = Color(1.0, 0.65, 0.45)
			warn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_detail_box.add_child(warn)
		_add_labeled_option("参照セルフ変数 (1〜5):", MapEventCommand.SELF_SLOT_OPTIONS, str(clampi(int(cmd.get("other_self_slot", 1)), 1, 5)), func(val: String) -> void:
			cmd["other_self_slot"] = clampi(int(val), 1, 5)
		)
	else:
		_add_labeled_line("定数値 (±999999999999):", str(int(cmd.get("const_value", 0))), func(t: String) -> void:
			cmd["const_value"] = MapRuntimeSession.clamp_int_var(int(t))
		)


func _build_set_float_var_detail(cmd: Dictionary) -> void:
	_add_named_db_key_option("小数点変数 (小数点変数名DB):", _float_var_name_db, "小数点変数名DB", str(cmd.get("var_key", "1")), func(val: String) -> void:
		cmd["var_key"] = val
	)
	_add_labeled_option("演算:", MapEventCommand.FLOAT_VAR_OP_OPTIONS, str(cmd.get("operation", "set")), func(val: String) -> void:
		cmd["operation"] = val
	)
	var otype := str(cmd.get("operand_type", "const"))
	_add_labeled_option("オペランド種別:", [
		{ "id": "const", "label": "定数 (小数)" },
		{ "id": "float_var", "label": "別の小数点変数 (DB参照)" },
		{ "id": "int_var", "label": "通常変数 (DB参照)" },
		{ "id": "self_int_var", "label": "セルフ通常変数 (1〜5)" },
	], otype, func(val: String) -> void:
		cmd["operand_type"] = val
		_rebuild_detail()
	)

	if otype == "float_var":
		_add_named_db_key_option("参照する小数点変数:", _float_var_name_db, "小数点変数名DB", str(cmd.get("other_var_key", "1")), func(val: String) -> void:
			cmd["other_var_key"] = val
		)
	elif otype == "int_var":
		_add_named_db_key_option("参照する通常変数:", _int_var_name_db, "通常変数名DB", str(cmd.get("other_var_key", "1")), func(val: String) -> void:
			cmd["other_var_key"] = val
		)
	elif otype == "self_int_var":
		if _is_game_start_event:
			var warn := Label.new()
			warn.text = "【注意】マップイベント以外（ゲーム開始時イベント等）ではセルフ通常変数の参照は 0.0 として扱われます。"
			warn.modulate = Color(1.0, 0.65, 0.45)
			warn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_detail_box.add_child(warn)
		_add_labeled_option("参照セルフ変数 (1〜5):", MapEventCommand.SELF_SLOT_OPTIONS, str(clampi(int(cmd.get("other_self_slot", 1)), 1, 5)), func(val: String) -> void:
			cmd["other_self_slot"] = clampi(int(val), 1, 5)
		)
	else:
		_add_labeled_line("定数値 (±999999999999):", str(float(cmd.get("const_value", 0.0))), func(t: String) -> void:
			cmd["const_value"] = MapRuntimeSession.clamp_float_var(float(t))
		)


func _build_set_string_var_detail(cmd: Dictionary) -> void:
	_add_named_db_key_option("文字列変数 (文字列変数名DB):", _string_var_name_db, "文字列変数名DB", str(cmd.get("var_key", "1")), func(val: String) -> void:
		cmd["var_key"] = val
	)
	var vop := str(cmd.get("operation", "set"))
	_add_labeled_option("操作:", MapEventCommand.STRING_VAR_OP_OPTIONS, vop, func(val: String) -> void:
		cmd["operation"] = val
		_rebuild_detail()
	)

	if vop == "clear":
		return

	var otype := str(cmd.get("operand_type", "const"))
	_add_labeled_option("値ソース:", [
		{ "id": "const", "label": "固定文字列" },
		{ "id": "string_var", "label": "別の文字列変数 (DB参照)" },
		{ "id": "int_var", "label": "通常変数を文字列化 (DB参照)" },
		{ "id": "float_var", "label": "小数点変数を文字列化 (DB参照)" },
	], otype, func(val: String) -> void:
		cmd["operand_type"] = val
		_rebuild_detail()
	)

	if otype == "const":
		_add_labeled_line("文字列値:", str(cmd.get("const_value", "")), func(t: String) -> void:
			cmd["const_value"] = t
		)
	elif otype == "string_var":
		_add_named_db_key_option("参照する文字列変数:", _string_var_name_db, "文字列変数名DB", str(cmd.get("other_var_key", "1")), func(val: String) -> void:
			cmd["other_var_key"] = val
		)
	elif otype == "int_var":
		_add_named_db_key_option("参照する通常変数:", _int_var_name_db, "通常変数名DB", str(cmd.get("other_var_key", "1")), func(val: String) -> void:
			cmd["other_var_key"] = val
		)
	else:
		_add_named_db_key_option("参照する小数点変数:", _float_var_name_db, "小数点変数名DB", str(cmd.get("other_var_key", "1")), func(val: String) -> void:
			cmd["other_var_key"] = val
		)


func _build_set_self_flag_detail(cmd: Dictionary) -> void:
	if _is_game_start_event:
		var warn := Label.new()
		warn.text = "【注意】ゲーム開始時に自動実行されるイベント内では、セルフフラグコマンドを挿入しても何も実行されません。"
		warn.modulate = Color(1.0, 0.65, 0.45)
		warn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_detail_box.add_child(warn)

	_add_labeled_option("セルフフラグ番号 (1〜5):", MapEventCommand.SELF_SLOT_OPTIONS, str(clampi(int(cmd.get("slot", 1)), 1, 5)), func(val: String) -> void:
		cmd["slot"] = clampi(int(val), 1, 5)
	)
	_add_labeled_option("操作内容:", [
		{ "id": "on", "label": "ON にする" },
		{ "id": "off", "label": "OFF にする" },
		{ "id": "toggle", "label": "ON / OFF を反転する" },
	], str(cmd.get("operation", "on")), func(val: String) -> void:
		cmd["operation"] = val
	)


func _build_set_self_int_var_detail(cmd: Dictionary) -> void:
	if _is_game_start_event:
		var warn := Label.new()
		warn.text = "【注意】ゲーム開始時に自動実行されるイベント内では、セルフ通常変数コマンドを挿入しても何も実行されません。"
		warn.modulate = Color(1.0, 0.65, 0.45)
		warn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_detail_box.add_child(warn)

	_add_labeled_option("セルフ通常変数 (1〜5):", MapEventCommand.SELF_SLOT_OPTIONS, str(clampi(int(cmd.get("slot", 1)), 1, 5)), func(val: String) -> void:
		cmd["slot"] = clampi(int(val), 1, 5)
	)
	_add_labeled_option("演算:", MapEventCommand.INT_VAR_OP_OPTIONS, str(cmd.get("operation", "set")), func(val: String) -> void:
		cmd["operation"] = val
	)
	var otype := str(cmd.get("operand_type", "const"))
	_add_labeled_option("オペランド種別:", [
		{ "id": "const", "label": "定数 (整数)" },
		{ "id": "int_var", "label": "通常変数 (DB参照)" },
		{ "id": "self_int_var", "label": "別のセルフ通常変数 (1〜5)" },
		{ "id": "random", "label": "乱数 (最小〜最大)" },
		{ "id": "float_var", "label": "小数点変数 (DB参照・四捨五入)" },
	], otype, func(val: String) -> void:
		cmd["operand_type"] = val
		_rebuild_detail()
	)

	if otype == "int_var":
		_add_named_db_key_option("参照する通常変数:", _int_var_name_db, "通常変数名DB", str(cmd.get("other_var_key", "1")), func(val: String) -> void:
			cmd["other_var_key"] = val
		)
	elif otype == "self_int_var":
		_add_labeled_option("参照セルフ変数 (1〜5):", MapEventCommand.SELF_SLOT_OPTIONS, str(clampi(int(cmd.get("other_self_slot", 1)), 1, 5)), func(val: String) -> void:
			cmd["other_self_slot"] = clampi(int(val), 1, 5)
		)
	elif otype == "random":
		_add_labeled_line("乱数 最小値 (整数):", str(int(cmd.get("rand_min", 1))), func(t: String) -> void:
			cmd["rand_min"] = MapRuntimeSession.clamp_int_var(int(t))
		)
		_add_labeled_line("乱数 最大値 (整数):", str(int(cmd.get("rand_max", 10))), func(t: String) -> void:
			cmd["rand_max"] = MapRuntimeSession.clamp_int_var(int(t))
		)
	elif otype == "float_var":
		_add_named_db_key_option("参照する小数点変数 (四捨五入):", _float_var_name_db, "小数点変数名DB", str(cmd.get("other_var_key", "1")), func(val: String) -> void:
			cmd["other_var_key"] = val
		)
	else:
		_add_labeled_line("定数値 (±999999999999):", str(int(cmd.get("const_value", 0))), func(t: String) -> void:
			cmd["const_value"] = MapRuntimeSession.clamp_int_var(int(t))
		)


func _build_set_int_var_plus_detail(cmd: Dictionary) -> void:
	var target_type := str(cmd.get("target_type", "int_var"))
	_add_labeled_option("受け取り先種別:", MapEventCommand.INT_VAR_PLUS_TARGET_OPTIONS, target_type, func(val: String) -> void:
		cmd["target_type"] = val
		_rebuild_detail()
	)
	if target_type == "self_int_var":
		if _is_game_start_event:
			var warn := Label.new()
			warn.text = "【注意】マップイベント以外（ゲーム開始時イベント等）ではセルフ通常変数への代入はスキップされます。"
			warn.modulate = Color(1.0, 0.65, 0.45)
			warn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_detail_box.add_child(warn)
		_add_labeled_option("セルフ通常変数 (1〜5):", MapEventCommand.SELF_SLOT_OPTIONS, str(clampi(int(cmd.get("self_slot", 1)), 1, 5)), func(val: String) -> void:
			cmd["self_slot"] = clampi(int(val), 1, 5)
		)
	else:
		_add_named_db_key_option("通常変数 (通常変数名DB):", _int_var_name_db, "通常変数名DB", str(cmd.get("var_key", "1")), func(val: String) -> void:
			cmd["var_key"] = val
		)

	_add_labeled_option("演算:", MapEventCommand.INT_VAR_OP_OPTIONS, str(cmd.get("operation", "set")), func(val: String) -> void:
		cmd["operation"] = val
	)

	var stype := str(cmd.get("source_type", "item_count"))
	_add_labeled_option("代入値 (取得元):", MapEventCommand.INT_VAR_PLUS_SOURCE_OPTIONS, stype, func(val: String) -> void:
		cmd["source_type"] = val
		_rebuild_detail()
	)

	match stype:
		"item_count":
			var item_opts := _build_item_options()
			if not item_opts.is_empty():
				var cur_iid := str(cmd.get("item_id", ""))
				var valid_iids := PackedStringArray()
				for o in item_opts:
					valid_iids.push_back(str(o["id"]))
				if cur_iid.is_empty() or not valid_iids.has(cur_iid):
					cur_iid = str(item_opts[0]["id"])
					cmd["item_id"] = cur_iid
				_add_labeled_option("対象アイテム (アイテムDB):", item_opts, cur_iid, func(val: String) -> void:
					cmd["item_id"] = val
				)
			else:
				var warn := Label.new()
				warn.text = "※スキルDBに「アイテム」種別の項目が登録されていません。"
				warn.modulate = Color(1.0, 0.78, 0.45)
				_detail_box.add_child(warn)
		"equipment_count":
			var eq_opts := _build_filtered_equipment_options(false)
			if not eq_opts.is_empty():
				var cur_eid := str(cmd.get("equipment_id", ""))
				var valid_eids := PackedStringArray()
				for o in eq_opts:
					valid_eids.push_back(str(o["id"]))
				if cur_eid.is_empty() or not valid_eids.has(cur_eid):
					cur_eid = str(eq_opts[0]["id"])
					cmd["equipment_id"] = cur_eid
				_add_labeled_option("対象装備 (非錬成装備のみ):", eq_opts, cur_eid, func(val: String) -> void:
					cmd["equipment_id"] = val
				)
			else:
				var warn := Label.new()
				warn.text = "※装備DBに非錬成装備が登録されていません。"
				warn.modulate = Color(1.0, 0.78, 0.45)
				_detail_box.add_child(warn)
		"forged_equipment_count":
			var feq_opts := _build_filtered_equipment_options(true)
			if not feq_opts.is_empty():
				var cur_feid := str(cmd.get("equipment_id", ""))
				var valid_feids := PackedStringArray()
				for o in feq_opts:
					valid_feids.push_back(str(o["id"]))
				if cur_feid.is_empty() or not valid_feids.has(cur_feid):
					cur_feid = str(feq_opts[0]["id"])
					cmd["equipment_id"] = cur_feid
				_add_labeled_option("対象錬成装備 (錬成装備のみ):", feq_opts, cur_feid, func(val: String) -> void:
					cmd["equipment_id"] = val
				)
			else:
				var warn := Label.new()
				warn.text = "※装備DBに錬成装備が登録されていません。"
				warn.modulate = Color(1.0, 0.78, 0.45)
				_detail_box.add_child(warn)
		"ally_stat":
			var ally_opts := _build_ally_options(false)
			if not ally_opts.is_empty():
				var cur_aid := str(cmd.get("actor_id", ""))
				var valid_aids := PackedStringArray()
				for o in ally_opts:
					valid_aids.push_back(str(o["id"]))
				if cur_aid.is_empty() or not valid_aids.has(cur_aid):
					cur_aid = str(ally_opts[0]["id"])
					cmd["actor_id"] = cur_aid
				_add_labeled_option("対象味方 (バトラーDB):", ally_opts, cur_aid, func(val: String) -> void:
					cmd["actor_id"] = val
				)
			else:
				var warn := Label.new()
				warn.text = "※バトラーDBに味方バトラーが登録されていません。"
				warn.modulate = Color(1.0, 0.78, 0.45)
				_detail_box.add_child(warn)
			_add_labeled_option("取得する能力値:", MapEventCommand.VAR_PLUS_BATTLER_STAT_OPTIONS, str(cmd.get("stat_key", "current_hp")), func(val: String) -> void:
				cmd["stat_key"] = val
			)
		"battle_battler_stat":
			_add_labeled_option("陣営:", MapEventCommand.VAR_PLUS_BATTLE_TEAM_OPTIONS, str(cmd.get("battler_team", "ally")), func(val: String) -> void:
				cmd["battler_team"] = val
			)
			_add_labeled_spin("スロット番号 (1〜10):", float(clampi(int(cmd.get("slot_index", 1)), 1, 10)), 1.0, 10.0, 1.0, func(v: float) -> void:
				cmd["slot_index"] = clampi(int(v), 1, 10)
			)
			_add_labeled_option("取得する能力値:", MapEventCommand.VAR_PLUS_BATTLER_STAT_OPTIONS, str(cmd.get("stat_key", "current_hp")), func(val: String) -> void:
				cmd["stat_key"] = val
			)
		"character":
			var ct := str(cmd.get("character_target_type", "player"))
			_add_labeled_option("対象キャラクター:", MapEventCommand.VAR_PLUS_CHARACTER_TARGET_OPTIONS, ct, func(val: String) -> void:
				cmd["character_target_type"] = val
				_rebuild_detail()
			)
			if ct == "event_id":
				_add_event_id_selector("対象イベントID:", str(cmd.get("character_event_id", "")), func(val: String) -> void:
					cmd["character_event_id"] = val
				)
			_add_labeled_option("取得項目:", MapEventCommand.VAR_PLUS_CHARACTER_PROP_OPTIONS, str(cmd.get("character_prop", "map_x")), func(val: String) -> void:
				cmd["character_prop"] = val
			)
		"other":
			_add_labeled_option("取得項目 (その他):", MapEventCommand.INT_VAR_PLUS_OTHER_OPTIONS, str(cmd.get("other_kind", "party_count")), func(val: String) -> void:
				cmd["other_kind"] = val
			)


func _build_set_float_var_plus_detail(cmd: Dictionary) -> void:
	_add_named_db_key_option("小数点変数 (小数点変数名DB):", _float_var_name_db, "小数点変数名DB", str(cmd.get("var_key", "1")), func(val: String) -> void:
		cmd["var_key"] = val
	)
	_add_labeled_option("演算:", MapEventCommand.FLOAT_VAR_OP_OPTIONS, str(cmd.get("operation", "set")), func(val: String) -> void:
		cmd["operation"] = val
	)
	var stype := str(cmd.get("source_type", "ally_ratio"))
	_add_labeled_option("代入値 (取得元):", MapEventCommand.FLOAT_VAR_PLUS_SOURCE_OPTIONS, stype, func(val: String) -> void:
		cmd["source_type"] = val
		_rebuild_detail()
	)
	if stype == "battle_battler_ratio":
		_add_labeled_option("陣営:", MapEventCommand.VAR_PLUS_BATTLE_TEAM_OPTIONS, str(cmd.get("battler_team", "ally")), func(val: String) -> void:
			cmd["battler_team"] = val
		)
		_add_labeled_spin("スロット番号 (1〜10):", float(clampi(int(cmd.get("slot_index", 1)), 1, 10)), 1.0, 10.0, 1.0, func(v: float) -> void:
			cmd["slot_index"] = clampi(int(v), 1, 10)
		)
	else:
		var ally_opts := _build_ally_options(false)
		if not ally_opts.is_empty():
			var cur_aid := str(cmd.get("actor_id", ""))
			var valid_aids := PackedStringArray()
			for o in ally_opts:
				valid_aids.push_back(str(o["id"]))
			if cur_aid.is_empty() or not valid_aids.has(cur_aid):
				cur_aid = str(ally_opts[0]["id"])
				cmd["actor_id"] = cur_aid
			_add_labeled_option("対象味方 (バトラーDB):", ally_opts, cur_aid, func(val: String) -> void:
				cmd["actor_id"] = val
			)
		else:
			var warn := Label.new()
			warn.text = "※バトラーDBに味方バトラーが登録されていません。"
			warn.modulate = Color(1.0, 0.78, 0.45)
			_detail_box.add_child(warn)
	_add_labeled_option("取得する割合 (1.0=100%):", MapEventCommand.FLOAT_VAR_PLUS_RATIO_OPTIONS, str(cmd.get("ratio_key", "hp_rate")), func(val: String) -> void:
		cmd["ratio_key"] = val
	)


func _build_set_string_var_plus_detail(cmd: Dictionary) -> void:
	_add_named_db_key_option("文字列変数 (文字列変数名DB):", _string_var_name_db, "文字列変数名DB", str(cmd.get("var_key", "1")), func(val: String) -> void:
		cmd["var_key"] = val
	)
	var vop := str(cmd.get("operation", "set"))
	_add_labeled_option("操作:", MapEventCommand.STRING_VAR_OP_OPTIONS, vop, func(val: String) -> void:
		cmd["operation"] = val
		_rebuild_detail()
	)
	if vop == "clear":
		return
	var stype := str(cmd.get("source_type", "party_member_id"))
	_add_labeled_option("代入値 (取得元):", MapEventCommand.STRING_VAR_PLUS_SOURCE_OPTIONS, stype, func(val: String) -> void:
		cmd["source_type"] = val
		_rebuild_detail()
	)
	if stype == "other":
		_add_labeled_option("取得項目 (その他):", MapEventCommand.STRING_VAR_PLUS_OTHER_OPTIONS, str(cmd.get("other_kind", "map_id")), func(val: String) -> void:
			cmd["other_kind"] = val
		)
	else:
		_add_labeled_spin("戦闘メンバーのスロット番号 (1〜10):", float(clampi(int(cmd.get("slot_index", 1)), 1, 10)), 1.0, 10.0, 1.0, func(v: float) -> void:
			cmd["slot_index"] = clampi(int(v), 1, 10)
		)


func _build_conditional_branch_detail(cmd: Dictionary) -> void:
	var ctype := str(cmd.get("condition_type", "flag"))
	_add_labeled_option("条件種別:", MapEventCommand.CONDITION_TYPES, ctype, func(val: String) -> void:
		cmd["condition_type"] = val
		_rebuild_detail()
	)

	match ctype:
		"flag":
			_add_named_db_key_option("フラグ (フラグ名DB):", _flag_name_db, "フラグ名DB", str(cmd.get("flag_key", "1")), func(val: String) -> void:
				cmd["flag_key"] = val
			)
			_add_labeled_option("期待する状態:", [
				{ "id": "true", "label": "ON のとき成立" },
				{ "id": "false", "label": "OFF のとき成立" },
			], "true" if bool(cmd.get("expected_flag", true)) else "false", func(val: String) -> void:
				cmd["expected_flag"] = (val == "true")
			)

		"int_var":
			_add_named_db_key_option("通常変数 (通常変数名DB):", _int_var_name_db, "通常変数名DB", str(cmd.get("var_key", "1")), func(val: String) -> void:
				cmd["var_key"] = val
			)
			_add_compare_op_option(cmd, false)
			var rtype := str(cmd.get("rhs_type", "const"))
			_add_labeled_option("比較対象:", [
				{ "id": "const", "label": "定数 (整数)" },
				{ "id": "int_var", "label": "別の通常変数 (DB参照)" },
			], rtype, func(val: String) -> void:
				cmd["rhs_type"] = val
				_rebuild_detail()
			)
			if rtype == "int_var":
				_add_named_db_key_option("右辺の通常変数:", _int_var_name_db, "通常変数名DB", str(cmd.get("rhs_var_key", "2")), func(val: String) -> void:
					cmd["rhs_var_key"] = val
				)
			else:
				_add_labeled_line("比較値 (整数):", str(int(cmd.get("int_value", 0))), func(t: String) -> void:
					cmd["int_value"] = MapRuntimeSession.clamp_int_var(int(t))
				)

		"float_var":
			_add_named_db_key_option("小数点変数 (小数点変数名DB):", _float_var_name_db, "小数点変数名DB", str(cmd.get("var_key", "1")), func(val: String) -> void:
				cmd["var_key"] = val
			)
			_add_compare_op_option(cmd, false)
			var rtype := str(cmd.get("rhs_type", "const"))
			_add_labeled_option("比較対象:", [
				{ "id": "const", "label": "定数 (小数)" },
				{ "id": "float_var", "label": "別の小数点変数 (DB参照)" },
			], rtype, func(val: String) -> void:
				cmd["rhs_type"] = val
				_rebuild_detail()
			)
			if rtype == "float_var":
				_add_named_db_key_option("右辺の小数点変数:", _float_var_name_db, "小数点変数名DB", str(cmd.get("rhs_var_key", "2")), func(val: String) -> void:
					cmd["rhs_var_key"] = val
				)
			else:
				_add_labeled_line("比較値 (小数):", str(float(cmd.get("float_value", 0.0))), func(t: String) -> void:
					cmd["float_value"] = MapRuntimeSession.clamp_float_var(float(t))
				)

		"string_var":
			_add_named_db_key_option("文字列変数 (文字列変数名DB):", _string_var_name_db, "文字列変数名DB", str(cmd.get("var_key", "1")), func(val: String) -> void:
				cmd["var_key"] = val
			)
			_add_compare_op_option(cmd, true)
			var rtype := str(cmd.get("rhs_type", "const"))
			_add_labeled_option("比較対象:", [
				{ "id": "const", "label": "固定文字列" },
				{ "id": "string_var", "label": "別の文字列変数 (DB参照)" },
			], rtype, func(val: String) -> void:
				cmd["rhs_type"] = val
				_rebuild_detail()
			)
			if rtype == "string_var":
				_add_named_db_key_option("右辺の文字列変数:", _string_var_name_db, "文字列変数名DB", str(cmd.get("rhs_var_key", "2")), func(val: String) -> void:
					cmd["rhs_var_key"] = val
				)
			else:
				_add_labeled_line("比較文字列:", str(cmd.get("string_value", "")), func(t: String) -> void:
					cmd["string_value"] = t
				)

		"self_flag":
			_add_labeled_option("セルフフラグ番号 (1〜5):", MapEventCommand.SELF_SLOT_OPTIONS, str(clampi(int(cmd.get("self_slot", 1)), 1, 5)), func(val: String) -> void:
				cmd["self_slot"] = clampi(int(val), 1, 5)
			)
			_add_labeled_option("期待する状態:", [
				{ "id": "true", "label": "ON のとき成立" },
				{ "id": "false", "label": "OFF のとき成立" },
			], "true" if bool(cmd.get("expected_flag", true)) else "false", func(val: String) -> void:
				cmd["expected_flag"] = (val == "true")
			)

		"self_int_var":
			_add_labeled_option("セルフ通常変数 (1〜5):", MapEventCommand.SELF_SLOT_OPTIONS, str(clampi(int(cmd.get("self_slot", 1)), 1, 5)), func(val: String) -> void:
				cmd["self_slot"] = clampi(int(val), 1, 5)
			)
			_add_compare_op_option(cmd, false)
			var rtype := str(cmd.get("rhs_type", "const"))
			_add_labeled_option("比較対象:", [
				{ "id": "const", "label": "定数 (整数)" },
				{ "id": "int_var", "label": "通常変数 (DB参照)" },
				{ "id": "self_int_var", "label": "別のセルフ通常変数 (1〜5)" },
			], rtype, func(val: String) -> void:
				cmd["rhs_type"] = val
				_rebuild_detail()
			)
			if rtype == "int_var":
				_add_named_db_key_option("右辺の通常変数:", _int_var_name_db, "通常変数名DB", str(cmd.get("rhs_var_key", "2")), func(val: String) -> void:
					cmd["rhs_var_key"] = val
				)
			elif rtype == "self_int_var":
				_add_labeled_option("右辺セルフ変数 (1〜5):", MapEventCommand.SELF_SLOT_OPTIONS, str(clampi(int(cmd.get("rhs_self_slot", 2)), 1, 5)), func(val: String) -> void:
					cmd["rhs_self_slot"] = clampi(int(val), 1, 5)
				)
			else:
				_add_labeled_line("比較値 (整数):", str(int(cmd.get("int_value", 0))), func(t: String) -> void:
					cmd["int_value"] = MapRuntimeSession.clamp_int_var(int(t))
				)

		"item_count":
			var kind := str(cmd.get("item_kind", "item"))
			_add_labeled_option("対象種別:", [
				{ "id": "item", "label": "アイテム (SkillData/Item)" },
				{ "id": "equipment", "label": "装備品 (EquipmentData)" },
			], kind, func(val: String) -> void:
				cmd["item_kind"] = val
				_rebuild_detail()
			)
			var item_opts: Array = []
			if kind == "equipment":
				if _equipment_db != null:
					for eq: EquipmentData in _equipment_db.equipments:
						if eq != null:
							item_opts.append({ "id": eq.equipment_id, "label": "%s (%s)" % [eq.display_name, eq.equipment_id] })
			else:
				if _skill_db != null:
					for sk: SkillData in _skill_db.skills:
						if sk != null and sk.action_type == BattleAction.ACTION_TYPE_ITEM:
							item_opts.append({ "id": sk.skill_id, "label": "%s (%s)" % [sk.display_name, sk.skill_id] })
			if not item_opts.is_empty():
				_add_db_option_or_warn("対象アイテム:", item_opts, cmd, "item_id", "")
			else:
				_add_labeled_line("対象アイテムID:", str(cmd.get("item_id", "")), func(t: String) -> void:
					cmd["item_id"] = t
				)
			_add_compare_op_option(cmd, false)
			_add_labeled_line("比較個数:", str(int(cmd.get("count_value", 1))), func(t: String) -> void:
				cmd["count_value"] = maxi(0, int(t))
			)

		"gold":
			_add_compare_op_option(cmd, false)
			_add_labeled_line("比較金額 (G):", str(int(cmd.get("gold_value", 100))), func(t: String) -> void:
				cmd["gold_value"] = maxi(0, int(t))
			)

		"actor_stat":
			var actor_opts := _build_ally_options(true)
			_add_labeled_option("対象主人公:", actor_opts, str(cmd.get("actor_id", "")), func(val: String) -> void:
				cmd["actor_id"] = val
			)
			_add_labeled_option("比較する能力値:", MapEventCommand.ACTOR_STAT_OPTIONS, str(cmd.get("stat_key", "level")), func(val: String) -> void:
				cmd["stat_key"] = val
			)
			_add_compare_op_option(cmd, false)
			_add_labeled_line("比較値:", str(cmd.get("stat_value", 1)), func(t: String) -> void:
				cmd["stat_value"] = float(t)
			)

		"timer":
			_add_labeled_spin("分 (0〜99):", float(clampi(int(cmd.get("timer_minutes", 0)), 0, 99)), 0.0, 99.0, 1.0, func(v: float) -> void:
				cmd["timer_minutes"] = clampi(int(v), 0, 99)
			)
			_add_labeled_spin("秒 (0〜59):", float(clampi(int(cmd.get("timer_seconds", 0)), 0, 59)), 0.0, 59.0, 1.0, func(v: float) -> void:
				cmd["timer_seconds"] = clampi(int(v), 0, 59)
			)
			_add_compare_op_option(cmd, false)

		"ally_character":
			_build_cond_ally_detail(cmd)

		"battle_battler":
			_build_cond_battle_battler_detail(cmd)

		"character":
			var char_tgt := str(cmd.get("character_target_type", "player"))
			_add_labeled_option("対象キャラ:", MapEventCommand.VAR_PLUS_CHARACTER_TARGET_OPTIONS, char_tgt, func(val: String) -> void:
				cmd["character_target_type"] = val
				_rebuild_detail()
			)
			if char_tgt == "event_id":
				_add_event_id_selector("対象イベントID:", str(cmd.get("character_event_id", "")), func(val: String) -> void:
					cmd["character_event_id"] = val
				)
			var dir_opts: Array[Dictionary] = []
			for opt: Dictionary in MapEventCommand.SCROLL_DIRECTION_OPTIONS:
				dir_opts.append({ "id": str(int(opt["id"])), "label": str(opt["label"]) })
			_add_labeled_option("向き:", dir_opts, str(clampi(int(cmd.get("character_direction", MapEventData.Direction.DOWN)), 0, 3)), func(val: String) -> void:
				cmd["character_direction"] = clampi(int(val), 0, 3)
			)

		"vehicle":
			_add_labeled_option("乗り物条件:", MapEventCommand.COND_VEHICLE_SUBTYPE_OPTIONS, str(cmd.get("vehicle_type", "ship")), func(val: String) -> void:
				cmd["vehicle_type"] = val
			)

		"forged_equipment_count":
			_add_compare_op_option(cmd, false)
			_add_labeled_line("比較個数:", str(maxi(0, int(cmd.get("forged_count_value", 1)))), func(t: String) -> void:
				cmd["forged_count_value"] = maxi(0, int(t))
			)

		"difficulty":
			_add_db_option_or_warn(
				"対象難易度 (戦闘難易度DB):",
				_build_battle_difficulty_options(false),
				cmd,
				"difficulty_id",
				"※戦闘難易度DBに難易度が登録されていません。"
			)

	_detail_box.add_child(HSeparator.new())
	if not cmd.has("then_commands") or typeof(cmd["then_commands"]) != TYPE_ARRAY:
		cmd["then_commands"] = []
	if not cmd.has("else_commands") or typeof(cmd["else_commands"]) != TYPE_ARRAY:
		cmd["else_commands"] = []

	var cb_hint := Label.new()
	cb_hint.text = "※ 条件成立時・それ以外の場合のコマンドは左の一覧に直接インデント展開されています。"
	cb_hint.add_theme_font_size_override("font_size", 12)
	cb_hint.modulate = Color(0.75, 0.86, 0.96)
	cb_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(cb_hint)

	var then_btn := Button.new()
	then_btn.text = "一覧の「条件成立時」行へ移動 (%d件)" % (cmd["then_commands"] as Array).size()
	then_btn.custom_minimum_size = Vector2(0, 36)
	then_btn.pressed.connect(func() -> void:
		_focus_sub_list(cmd["then_commands"])
	)
	_detail_box.add_child(then_btn)

	var else_btn := Button.new()
	else_btn.text = "一覧の「それ以外の場合」行へ移動 (%d件)" % (cmd["else_commands"] as Array).size()
	else_btn.custom_minimum_size = Vector2(0, 36)
	else_btn.pressed.connect(func() -> void:
		_focus_sub_list(cmd["else_commands"])
	)
	_detail_box.add_child(else_btn)


func _build_mastery_options() -> Array:
	var opts: Array = []
	if _mastery_db != null and _mastery_db.get("masteries") is Array:
		for m_raw in _mastery_db.masteries:
			var md := m_raw as MasteryData
			if md != null and not md.mastery_id.strip_edges().is_empty():
				var lbl := md.display_name if not md.display_name.is_empty() else md.mastery_id
				opts.append({ "id": md.mastery_id, "label": "%s (%s)" % [lbl, md.mastery_id] })
	return opts


func _build_condition_options() -> Array:
	var opts: Array = []
	if _condition_db != null:
		for c_raw in _condition_db.conditions:
			var cd := c_raw as ConditionData
			if cd != null and not cd.condition_id.strip_edges().is_empty():
				var lbl := cd.display_name if not cd.display_name.is_empty() else cd.condition_id
				opts.append({ "id": cd.condition_id, "label": "%s (%s)" % [lbl, cd.condition_id] })
	return opts


## 比較演算子ドロップダウンを構築する共通ヘルパー。
## 条件種別切替（例: string_var -> int_var）で無効な演算子が残っていた場合はデフォルトへ自動補正する。
func _add_compare_op_option(cmd: Dictionary, is_string: bool) -> void:
	var options: Array = MapEventCommand.STRING_COMPARE_OPS if is_string else MapEventCommand.COMPARE_OPS
	var fallback := "==" if is_string else ">="
	var cur_op := str(cmd.get("op", fallback))
	var valid := false
	for o in options:
		if str(o["id"]) == cur_op:
			valid = true
			break
	if not valid:
		cur_op = fallback
		cmd["op"] = cur_op
	_add_labeled_option("比較方法:", options, cur_op, func(val: String) -> void:
		cmd["op"] = val
	)


## DB選択肢が空でなければ自動補正付きドロップダウンを追加し、空なら警告ラベルを表示する共通UIヘルパー。
func _add_db_option_or_warn(
		label_txt: String,
		options: Array,
		cmd: Dictionary,
		key: String,
		empty_warn_text: String) -> void:
	if options.is_empty():
		var warn := Label.new()
		warn.text = empty_warn_text
		warn.modulate = Color(1.0, 0.78, 0.45)
		warn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_detail_box.add_child(warn)
		return
	var cur_id := str(cmd.get(key, "")).strip_edges()
	var valid_ids := PackedStringArray()
	for o in options:
		valid_ids.push_back(str(o["id"]))
	if cur_id.is_empty() or not valid_ids.has(cur_id):
		cur_id = str(options[0]["id"])
		cmd[key] = cur_id
	_add_labeled_option(label_txt, options, cur_id, func(val: String) -> void:
		cmd[key] = val
	)


func _build_cond_status_or_general_ui(cmd: Dictionary, sub_type: String) -> void:
	if sub_type == "has_status":
		var st_opts: Array = []
		if _status_db != null:
			for st: StatusEffectData in _status_db.status_effects:
				if st != null and not st.status_id.strip_edges().is_empty():
					st_opts.append({ "id": st.status_id, "label": "%s (%s)" % [st.display_name, st.status_id] })
		_add_db_option_or_warn("対象状態異常 (状態異常DB):", st_opts, cmd, "status_id", "※状態異常DBに状態異常が登録されていません。")
	elif sub_type == "general_condition":
		_add_db_option_or_warn("対象汎用条件 (汎用条件DB):", _build_condition_options(), cmd, "condition_id", "※汎用条件DBに汎用条件が登録されていません。")


func _build_cond_ally_detail(cmd: Dictionary) -> void:
	_add_db_option_or_warn("対象味方 (バトラーDB):", _build_ally_options(false), cmd, "actor_id", "※バトラーDBに味方バトラーが登録されていません。")
	var sub := str(cmd.get("ally_sub_type", "in_party"))
	_add_labeled_option("条件内容:", MapEventCommand.COND_ALLY_SUBTYPE_OPTIONS, sub, func(val: String) -> void:
		cmd["ally_sub_type"] = val
		_rebuild_detail()
	)
	match sub:
		"name_is":
			_add_labeled_line("名前 (文字列):", str(cmd.get("ally_text_value", "")), func(t: String) -> void:
				cmd["ally_text_value"] = t
			)
		"title_is":
			_add_labeled_line("肩書き (文字列):", str(cmd.get("ally_text_value", "")), func(t: String) -> void:
				cmd["ally_text_value"] = t
			)
		"has_job":
			_add_db_option_or_warn("対象職業 (職業DB):", _build_job_options(), cmd, "job_id", "※職業DBに職業が登録されていません。")
		"has_mastery":
			_add_db_option_or_warn("対象極意強化 (極意強化DB):", _build_mastery_options(), cmd, "mastery_id", "※極意強化DBに極意強化が登録されていません。")
		"has_skill", "skill_equipped":
			_add_db_option_or_warn("対象スキル (スキル・パッシブのみ):", _build_learnable_skill_options(), cmd, "skill_id", "※スキルDBにスキル・パッシブが登録されていません。")
		"item_equipped":
			_add_db_option_or_warn("対象アイテム (アイテムのみ):", _build_item_options(), cmd, "item_id", "※スキルDBに「アイテム」種別の項目が登録されていません。")
		"equip_equipped":
			_add_db_option_or_warn("対象装備 (装備DB):", _build_equipment_options(), cmd, "equipment_id", "※装備DBに装備が登録されていません。")
		"has_status", "general_condition":
			_build_cond_status_or_general_ui(cmd, sub)


func _build_cond_battle_battler_detail(cmd: Dictionary) -> void:
	_add_labeled_option("陣営:", MapEventCommand.VAR_PLUS_BATTLE_TEAM_OPTIONS, str(cmd.get("battler_team", "ally")), func(val: String) -> void:
		cmd["battler_team"] = val
	)
	_add_labeled_spin("スロット番号 (1〜10):", float(clampi(int(cmd.get("slot_index", 1)), 1, 10)), 1.0, 10.0, 1.0, func(v: float) -> void:
		cmd["slot_index"] = clampi(int(v), 1, 10)
	)
	var sub := str(cmd.get("battle_sub_type", "hp_rate"))
	_add_labeled_option("条件内容:", MapEventCommand.COND_BATTLE_BATTLER_SUBTYPE_OPTIONS, sub, func(val: String) -> void:
		cmd["battle_sub_type"] = val
		_rebuild_detail()
	)
	match sub:
		"hp_rate", "mp_rate", "tp_rate":
			_add_compare_op_option(cmd, false)
			_add_labeled_spin("比較割合 (%):", float(cmd.get("battle_rate_percent", 50.0)), 0.0, 1000.0, 1.0, func(v: float) -> void:
				cmd["battle_rate_percent"] = v
			)
		"hp_value", "mp_value":
			_add_compare_op_option(cmd, false)
			_add_labeled_line("比較値 (固定値):", str(int(cmd.get("battle_fixed_value", 0))), func(t: String) -> void:
				cmd["battle_fixed_value"] = float(int(t))
			)
		"tp_value":
			_add_compare_op_option(cmd, false)
			_add_labeled_line("比較値 (固定値):", str(float(cmd.get("battle_fixed_value", 0.0))), func(t: String) -> void:
				cmd["battle_fixed_value"] = float(t)
			)
		"has_status", "general_condition":
			_build_cond_status_or_general_ui(cmd, sub)


func _get_root_command_list() -> Array:
	return _root_commands


func _build_loop_detail(cmd: Dictionary) -> void:
	if not cmd.has("commands") or typeof(cmd["commands"]) != TYPE_ARRAY:
		cmd["commands"] = []

	var note := Label.new()
	note.text = "ループ内のコマンドを先頭から繰り返し実行します。\n「ループの中断」「イベント処理の中断」「ループ外へのラベルジャンプ」のいずれかが実行されるまで繰り返します。\n※ ループ内のコマンドは左の一覧に直接インデント展開されています。"
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)

	_detail_box.add_child(HSeparator.new())

	var loop_btn := Button.new()
	loop_btn.text = "一覧の「ループ内」行へ移動 (%d件)" % (cmd["commands"] as Array).size()
	loop_btn.custom_minimum_size = Vector2(0, 36)
	loop_btn.pressed.connect(func() -> void:
		_focus_sub_list(cmd["commands"])
	)
	_detail_box.add_child(loop_btn)


func _build_label_detail(cmd: Dictionary) -> void:
	_add_labeled_line("ラベル名:", str(cmd.get("label_name", "")), func(t: String) -> void:
		cmd["label_name"] = t
	, "例: retry / skip_end")

	var note := Label.new()
	note.text = "「ラベルジャンプ」の移動先となる目印を設定します（前後の空白は無視されます）。\n同名のラベルが複数ある場合は、イベント先頭に近いものが優先されます。"
	note.modulate = Color(0.80, 0.88, 0.96)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_jump_to_label_detail(cmd: Dictionary) -> void:
	var existing_labels := MapEventCommand.collect_label_names(_get_root_command_list())
	var status_lbl := Label.new()
	status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var update_status := func(raw_name: String) -> void:
		var clean := raw_name.strip_edges()
		if clean.is_empty():
			status_lbl.text = "ジャンプ先のラベル名を入力してください。"
			status_lbl.modulate = Color(0.80, 0.88, 0.96)
		elif clean in existing_labels:
			status_lbl.text = "✓ イベント内にラベル「%s」が見つかりました。" % clean
			status_lbl.modulate = Color(0.65, 0.96, 0.72)
		else:
			status_lbl.text = "※このイベント内にラベル「%s」が見つかりません（実行時はスキップされます）。" % clean
			status_lbl.modulate = Color(1.0, 0.86, 0.55)

	var line_edit := _add_labeled_line("ジャンプ先ラベル名:", str(cmd.get("label_name", "")), func(t: String) -> void:
		cmd["label_name"] = t
		update_status.call(t)
	, "例: retry / skip_end")

	if not existing_labels.is_empty():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_detail_box.add_child(row)
		var lbl := Label.new()
		lbl.text = "定義済みラベルから選択:"
		lbl.custom_minimum_size = Vector2(160, 0)
		row.add_child(lbl)

		var opt := OptionButton.new()
		opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		opt.clip_text = true
		opt.add_item("（選択して入力...）", 0)
		var cur_clean := str(cmd.get("label_name", "")).strip_edges()
		var sel := 0
		for i in range(existing_labels.size()):
			var lname := existing_labels[i]
			opt.add_item(lname, i + 1)
			if lname == cur_clean:
				sel = i + 1
		opt.select(sel)
		opt.item_selected.connect(func(idx: int) -> void:
			if _is_rebuilding or idx <= 0 or idx > existing_labels.size():
				return
			var picked := existing_labels[idx - 1]
			cmd["label_name"] = picked
			line_edit.text = picked
			update_status.call(picked)
			_mark_changed()
			_refresh_list()
		)
		row.add_child(opt)

	update_status.call(str(cmd.get("label_name", "")))
	_detail_box.add_child(status_lbl)

	var note := Label.new()
	note.text = "同じイベント（またはコモンイベント）内にある指定ラベルの位置へ処理位置を移動します。\n条件分岐やループの中から外側のラベルへ移動することもできます。"
	note.modulate = Color(0.80, 0.88, 0.96)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_input_number_detail(cmd: Dictionary) -> void:
	_add_named_db_key_option("代入先の通常変数:", _int_var_name_db, "通常変数名DB", str(cmd.get("var_key", "1")), func(val: String) -> void:
		cmd["var_key"] = val
	)
	_add_labeled_spin("入力桁数 (1〜12桁):", float(MapEventCommand.clamp_number_input_digits(int(cmd.get("digits", 4)))), float(MapEventCommand.NUMBER_INPUT_MIN_DIGITS), float(MapEventCommand.NUMBER_INPUT_MAX_DIGITS), 1.0, func(v: float) -> void:
		cmd["digits"] = MapEventCommand.clamp_number_input_digits(int(v))
	)
	_add_labeled_line("案内メッセージ (任意):", str(cmd.get("prompt", "")), func(t: String) -> void:
		cmd["prompt"] = t
	, "空欄の場合は「数値を入力してください（1〜N桁）」を表示")
	_add_labeled_option("キャンセル操作:", [
		{ "id": "allow", "label": "許可（キャンセル時は通常変数を変更しない）" },
		{ "id": "deny", "label": "禁止（決定するまで閉じられない）" },
	], "allow" if bool(cmd.get("allow_cancel", true)) else "deny", func(val: String) -> void:
		cmd["allow_cancel"] = (val == "allow")
	)
	var note := Label.new()
	note.text = "プレイヤーに1〜12桁の整数を入力させ、決定時に指定した通常変数へ代入します。\n※初期表示値は代入先通常変数の現在値（0〜10^桁数-1 にクランプ）です。"
	note.modulate = Color(0.80, 0.88, 0.96)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_select_item_detail(cmd: Dictionary) -> void:
	_add_named_db_key_option("代入先の文字列変数:", _string_var_name_db, "文字列変数名DB", str(cmd.get("var_key", "1")), func(val: String) -> void:
		cmd["var_key"] = val
	)
	_add_labeled_line("案内メッセージ (任意):", str(cmd.get("prompt", "")), func(t: String) -> void:
		cmd["prompt"] = t
	, "空欄の場合は「アイテムを選択してください」を表示")
	_add_labeled_option("キャンセル操作:", [
		{ "id": "allow", "label": "許可（キャンセル時は空文字を代入）" },
		{ "id": "deny", "label": "禁止（選択するまで閉じられない）" },
	], "allow" if bool(cmd.get("allow_cancel", true)) else "deny", func(val: String) -> void:
		cmd["allow_cancel"] = (val == "allow")
	)
	var note := Label.new()
	note.text = "現在所持しているアイテム（個数1以上）から1つを選択させ、そのアイテムIDを文字列変数に代入します。\n※所持アイテムが0種類の場合やキャンセル時は空文字（\"\"）が代入されます。"
	note.modulate = Color(0.80, 0.88, 0.96)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_change_tileset_detail(cmd: Dictionary) -> void:
	var opts: Array[Dictionary] = []
	if _tileset_db != null:
		_tileset_db.ensure_valid_entries()
		for ts: MapTilesetData in _tileset_db.tilesets:
			if ts == null:
				continue
			opts.append({
				"id": ts.tileset_id,
				"label": "%s (%s)" % [ts.tileset_name, ts.tileset_id],
			})
	if opts.is_empty():
		opts.append({ "id": "", "label": "（タイルセット未登録）" })
	var current_id := str(cmd.get("tileset_id", "")).strip_edges()
	if current_id.is_empty() and not opts.is_empty():
		current_id = str(opts[0]["id"])
		cmd["tileset_id"] = current_id
	_add_labeled_option("変更先のタイルセット:", opts, current_id, func(val: String) -> void:
		cmd["tileset_id"] = val
	)
	var note := Label.new()
	note.text = "現在のマップで使用しているタイルセットを即座に切り替えます。\n※マップを移動したり再読み込みすると、マップ本来のタイルセットに戻ります。"
	note.modulate = Color(0.80, 0.88, 0.96)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_get_location_info_detail(cmd: Dictionary) -> void:
	_add_named_db_key_option("代入先の通常変数:", _int_var_name_db, "通常変数名", str(cmd.get("var_key", "1")), func(val: String) -> void:
		cmd["var_key"] = val
	)
	_add_labeled_option("情報タイプ:", MapEventCommand.LOCATION_INFO_TYPE_OPTIONS, str(cmd.get("info_type", "terrain_tag")), func(val: String) -> void:
		cmd["info_type"] = val
	)
	var coord_mode := str(cmd.get("coord_mode", "direct"))
	_add_labeled_option("位置の指定方法:", MapEventCommand.LOCATION_COORD_MODE_OPTIONS, coord_mode, func(val: String) -> void:
		cmd["coord_mode"] = val
		_rebuild_detail()
	)
	if coord_mode == "variable":
		_add_named_db_key_option("X座標の通常変数:", _int_var_name_db, "通常変数名", str(cmd.get("x_var_key", "1")), func(val: String) -> void:
			cmd["x_var_key"] = val
		)
		_add_named_db_key_option("Y座標の通常変数:", _int_var_name_db, "通常変数名", str(cmd.get("y_var_key", "1")), func(val: String) -> void:
			cmd["y_var_key"] = val
		)
	else:
		_add_labeled_spin("X座標:", float(int(cmd.get("target_x", 0))), 0.0, 9999.0, 1.0, func(v: float) -> void:
			cmd["target_x"] = int(v)
		)
		_add_labeled_spin("Y座標:", float(int(cmd.get("target_y", 0))), 0.0, 9999.0, 1.0, func(v: float) -> void:
			cmd["target_y"] = int(v)
		)
	var note := Label.new()
	note.text = "現在のマップ上の指定座標から情報（地形タグ・背景タグ・イベントID・レイヤー1〜3タイルID・リージョン）を取得し、通常変数へ代入します。\n※イベントIDは数値（末尾数値 or 1始まりインデックス）、範囲外のタイルIDは -1、該当なしは 0 になります。"
	note.modulate = Color(0.80, 0.88, 0.96)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_change_window_skin_detail(cmd: Dictionary) -> void:
	var opts: Array[Dictionary] = [{ "id": "", "label": "(システムDB既定に戻す)" }]
	for p: String in WindowSkinHelper.list_window_skin_paths():
		opts.append({ "id": p, "label": WindowSkinHelper.format_window_skin_display_name(p) })
	var cur := str(cmd.get("window_skin_path", "")).strip_edges()
	var found := false
	for o: Dictionary in opts:
		if str(o.get("id", "")) == cur:
			found = true
			break
	if not found and not cur.is_empty():
		opts.append({ "id": cur, "label": cur.get_file() })
	_add_labeled_option("ウィンドウ画像:", opts, cur, func(val: String) -> void:
		cmd["window_skin_path"] = val
	)
	var note := Label.new()
	note.text = "graphics/window 内のウィンドウスキン画像へ動的に切り替え、表示中のウィンドウを再描画します。\n※セーブデータに保持されます。空（システムDB既定に戻す）を選ぶと解除できます。"
	note.modulate = Color(0.80, 0.88, 0.96)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_change_actor_graphic_detail(cmd: Dictionary) -> void:
	var actor_opts: Array[Dictionary] = [{ "id": "", "label": "（先頭メンバー）" }]
	if _battler_db != null:
		for b: BattlerData in _battler_db.battlers:
			if b != null and b.is_ally:
				actor_opts.append({ "id": b.battler_id, "label": "%s (%s)" % [b.display_name, b.battler_id] })
	_add_labeled_option("対象の味方:", actor_opts, str(cmd.get("actor_id", "")), func(val: String) -> void:
		cmd["actor_id"] = val
	)
	var slot_key := str(cmd.get("slot_key", "walk_graphic_path"))
	_add_labeled_option("画像種別:", MapEventCommand.ACTOR_GRAPHIC_SLOT_OPTIONS, slot_key, func(val: String) -> void:
		cmd["slot_key"] = val
		cmd["graphic_value"] = ""
		_rebuild_detail()
	)
	var val_opts: Array[Dictionary] = [{ "id": "", "label": "（解除 / 空）" }]
	if slot_key == "walk_graphic_path":
		for p: String in MapViewNode.list_charachip_paths():
			val_opts.append({ "id": p, "label": MapViewNode.format_asset_display_name(p) })
	elif slot_key == "map_face_id" or slot_key == "battle_face_id":
		if _face_graphic_db != null:
			for fg: FaceGraphicData in _face_graphic_db.faces:
				if fg != null:
					val_opts.append({ "id": fg.face_id, "label": "%s (%s)" % [fg.display_name, fg.face_id] })
	else:
		for p: String in DatabaseStorage.list_graphics_subdir_paths("charapic"):
			val_opts.append({ "id": p, "label": p.get_file() })
	var cur_val := str(cmd.get("graphic_value", "")).strip_edges()
	var found := false
	for o: Dictionary in val_opts:
		if str(o.get("id", "")) == cur_val:
			found = true
			break
	if not found and not cur_val.is_empty():
		val_opts.append({ "id": cur_val, "label": cur_val.get_file() })
	_add_labeled_option("変更後の画像 / ID:", val_opts, cur_val, func(val: String) -> void:
		cmd["graphic_value"] = val
	)
	var note := Label.new()
	note.text = "味方バトラーの画像（歩行・マップ顔・戦闘顔・立ち絵ステータス・立ち絵カットインの5種別）を動的に差し替えます。\n※歩行画像はマップ上の先頭/隊列スプライトも即時更新され、セーブデータに保持されます。"
	note.modulate = Color(0.80, 0.88, 0.96)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_change_vehicle_graphic_detail(cmd: Dictionary) -> void:
	_add_labeled_option("乗り物:", MapEventCommand.VEHICLE_TYPE_OPTIONS, str(cmd.get("vehicle_type", "ship")), func(val: String) -> void:
		cmd["vehicle_type"] = val
	)
	var opts: Array[Dictionary] = [{ "id": "", "label": "(システムDB既定に戻す)" }]
	for p: String in MapViewNode.list_charachip_paths():
		opts.append({ "id": p, "label": MapViewNode.format_asset_display_name(p) })
	var cur := str(cmd.get("graphic_path", "")).strip_edges()
	var found := false
	for o: Dictionary in opts:
		if str(o.get("id", "")) == cur:
			found = true
			break
	if not found and not cur.is_empty():
		opts.append({ "id": cur, "label": cur.get_file() })
	_add_labeled_option("歩行グラフィック:", opts, cur, func(val: String) -> void:
		cmd["graphic_path"] = val
	)
	var note := Label.new()
	note.text = "海上船または飛行船の歩行グラフィック（graphics/charachip）を動的に差し替え、マップ上の乗り物表示を更新します。\n※セーブデータに保持されます。空（システムDB既定に戻す）を選ぶと解除できます。"
	note.modulate = Color(0.80, 0.88, 0.96)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_set_event_location_detail(cmd: Dictionary) -> void:
	var ev_opts: Array[Dictionary] = [{ "id": "", "label": "（このイベント自身）" }]
	var swap_opts: Array[Dictionary] = [{ "id": "", "label": "（選択してください）" }]
	if _current_map_data != null:
		for ev: MapEventData in _current_map_data.events:
			if ev == null:
				continue
			var label := "%s (%s)" % [ev.event_name, ev.event_id]
			ev_opts.append({ "id": ev.event_id, "label": label })
			swap_opts.append({ "id": ev.event_id, "label": label })
	_add_labeled_option("対象イベント:", ev_opts, str(cmd.get("target_event_id", "")), func(val: String) -> void:
		cmd["target_event_id"] = val
	)
	var mode := str(cmd.get("mode", "direct"))
	_add_labeled_option("移動先の指定:", MapEventCommand.EVENT_LOCATION_MODE_OPTIONS, mode, func(val: String) -> void:
		cmd["mode"] = val
		_rebuild_detail()
	)
	if mode == "swap":
		_add_labeled_option("交換相手イベント:", swap_opts, str(cmd.get("swap_event_id", "")), func(val: String) -> void:
			cmd["swap_event_id"] = val
		)
	elif mode == "variable":
		_add_named_db_key_option("X座標の通常変数:", _int_var_name_db, "通常変数名", str(cmd.get("x_var_key", "1")), func(val: String) -> void:
			cmd["x_var_key"] = val
		)
		_add_named_db_key_option("Y座標の通常変数:", _int_var_name_db, "通常変数名", str(cmd.get("y_var_key", "1")), func(val: String) -> void:
			cmd["y_var_key"] = val
		)
	else:
		_add_labeled_spin("X座標:", float(int(cmd.get("target_x", 0))), 0.0, 9999.0, 1.0, func(v: float) -> void:
			cmd["target_x"] = int(v)
		)
		_add_labeled_spin("Y座標:", float(int(cmd.get("target_y", 0))), 0.0, 9999.0, 1.0, func(v: float) -> void:
			cmd["target_y"] = int(v)
		)
	_add_labeled_option("向き:", MapEventCommand.TRANSFER_DIRECTION_OPTIONS, str(int(cmd.get("direction", -1))), func(val: String) -> void:
		cmd["direction"] = int(val)
	)


func _build_set_move_route_detail(cmd: Dictionary) -> void:
	if not is_same(_move_route_owner_cmd, cmd):
		_move_route_owner_cmd = cmd
		_move_route_selected_idx = -1
	# 既存データ・排他ルールを正規化して辞書へ反映
	var norm := MapEventCommand.normalize_move_route_command(cmd)
	cmd["target_type"] = norm["target_type"]
	cmd["target_event_id"] = norm["target_event_id"]
	cmd["repeat"] = norm["repeat"]
	cmd["skippable"] = norm["skippable"]
	cmd["wait_for_completion"] = norm["wait_for_completion"]
	if not cmd.has("route") or typeof(cmd["route"]) != TYPE_ARRAY:
		cmd["route"] = norm["route"]
	else:
		# 配列参照は維持したまま要素を正規化
		var raw_arr: Array = cmd["route"]
		raw_arr.clear()
		for st in norm["route"]:
			raw_arr.append(st)
	var route: Array = cmd["route"]

	# 1. 対象イベントID設定（プレイヤー / このイベント / イベントIDを参照）
	var target_type := str(cmd.get("target_type", MapEventCommand.MOVE_ROUTE_TARGET_THIS_EVENT))
	_add_labeled_option("イベントID (対象):", MapEventCommand.MOVE_ROUTE_TARGET_OPTIONS, target_type, func(val: String) -> void:
		cmd["target_type"] = val
		_rebuild_detail()
	)
	if target_type == MapEventCommand.MOVE_ROUTE_TARGET_EVENT_ID:
		var cur_ev_id := str(cmd.get("target_event_id", "")).strip_edges()
		if _current_map_data != null:
			var ev_opts: Array[Dictionary] = [{ "id": "", "label": "（イベントを選択）" }]
			var found_ev := cur_ev_id.is_empty()
			for ev: MapEventData in _current_map_data.events:
				if ev == null:
					continue
				ev_opts.append({ "id": ev.event_id, "label": "%s (%s)" % [ev.event_name, ev.event_id] })
				if ev.event_id == cur_ev_id:
					found_ev = true
			if not found_ev:
				ev_opts.append({ "id": cur_ev_id, "label": "(未登録) %s" % cur_ev_id })
			_add_labeled_option("参照するイベントID:", ev_opts, cur_ev_id, func(val: String) -> void:
				cmd["target_event_id"] = val
			)
		else:
			_add_labeled_line("参照するイベントID:", cur_ev_id, func(txt: String) -> void:
				cmd["target_event_id"] = txt.strip_edges()
			, "例: event_1")

	# 2. 移動ルート（キュー一覧・全26種の追加/挿入/並び替え/削除）
	var route_header := Label.new()
	route_header.text = "移動ルート（上から順にキュー実行 / 全26種）:"
	route_header.add_theme_color_override("font_color", Color(0.84, 0.92, 1.0))
	_detail_box.add_child(route_header)

	var add_row := HBoxContainer.new()
	add_row.add_theme_constant_override("separation", 6)
	_detail_box.add_child(add_row)

	var action_opt := OptionButton.new()
	action_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in range(MapEventCommand.MOVE_ROUTE_ACTION_LIST.size()):
		var entry: Dictionary = MapEventCommand.MOVE_ROUTE_ACTION_LIST[i]
		action_opt.add_item("%d. %s" % [i + 1, str(entry.get("label", ""))], i)
	add_row.add_child(action_opt)

	var add_end_btn := Button.new()
	add_end_btn.text = "+ 末尾に追加"
	add_row.add_child(add_end_btn)

	var insert_btn := Button.new()
	insert_btn.text = "+ 選択位置に挿入"
	add_row.add_child(insert_btn)

	var route_list := ItemList.new()
	route_list.custom_minimum_size = Vector2(0, 190)
	route_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_box.add_child(route_list)

	var ctrl_row := HBoxContainer.new()
	ctrl_row.add_theme_constant_override("separation", 6)
	_detail_box.add_child(ctrl_row)

	var up_btn := Button.new()
	up_btn.text = "↑ 上へ"
	ctrl_row.add_child(up_btn)

	var down_btn := Button.new()
	down_btn.text = "↓ 下へ"
	ctrl_row.add_child(down_btn)

	var dup_btn := Button.new()
	dup_btn.text = "複製"
	ctrl_row.add_child(dup_btn)

	var del_btn := Button.new()
	del_btn.text = "削除"
	ctrl_row.add_child(del_btn)

	var clear_btn := Button.new()
	clear_btn.text = "全消去"
	ctrl_row.add_child(clear_btn)

	# 選択ステップの個別パラメータ編集エリア
	var param_panel := PanelContainer.new()
	param_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_box.add_child(param_panel)

	var param_box := VBoxContainer.new()
	param_box.add_theme_constant_override("separation", 6)
	param_panel.add_child(param_box)

	if route.is_empty():
		_move_route_selected_idx = -1
	elif _move_route_selected_idx >= 0:
		_move_route_selected_idx = clampi(_move_route_selected_idx, 0, route.size() - 1)

	var rebuild_step_param_ui: Callable
	var refresh_route_items := func() -> void:
		route_list.clear()
		var ctx := _get_db_context()
		for i in range(route.size()):
			var st: Dictionary = route[i] as Dictionary
			route_list.add_item("%02d: %s" % [i + 1, MapEventCommand.format_move_route_step_summary(st, ctx)])
		if _move_route_selected_idx >= 0 and _move_route_selected_idx < route.size():
			route_list.select(_move_route_selected_idx)
		else:
			_move_route_selected_idx = -1
		var has_sel := (_move_route_selected_idx >= 0 and _move_route_selected_idx < route.size())
		up_btn.disabled = (not has_sel or _move_route_selected_idx <= 0)
		down_btn.disabled = (not has_sel or _move_route_selected_idx >= route.size() - 1)
		dup_btn.disabled = not has_sel
		del_btn.disabled = not has_sel
		clear_btn.disabled = route.is_empty()

	rebuild_step_param_ui = func() -> void:
		for c in param_box.get_children():
			c.queue_free()
		if _move_route_selected_idx < 0 or _move_route_selected_idx >= route.size():
			var empty_lbl := Label.new()
			empty_lbl.text = "ステップを選択すると、詳細パラメータ（セルフフラグ番号・速度・頻度・不透明度・SE）を編集できます。"
			empty_lbl.modulate = Color(0.75, 0.82, 0.90)
			empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			param_box.add_child(empty_lbl)
			return
		var st: Dictionary = route[_move_route_selected_idx] as Dictionary
		var code := str(st.get("code", "")).strip_edges()
		var title_lbl := Label.new()
		title_lbl.text = "選択中 #%02d のパラメータ: %s" % [_move_route_selected_idx + 1, MapEventCommand.format_move_route_step_summary(st, _get_db_context())]
		title_lbl.add_theme_color_override("font_color", Color(0.95, 0.90, 0.65))
		param_box.add_child(title_lbl)

		var on_step_param_changed := func() -> void:
			refresh_route_items.call()
			title_lbl.text = "選択中 #%02d のパラメータ: %s" % [_move_route_selected_idx + 1, MapEventCommand.format_move_route_step_summary(st, _get_db_context())]
			_refresh_list()
			_mark_changed()

		match code:
			"self_flag_on", "self_flag_off":
				var row := HBoxContainer.new()
				row.add_theme_constant_override("separation", 8)
				var l := Label.new()
				l.text = "セルフフラグ番号 (1〜5):"
				l.custom_minimum_size = Vector2(180, 0)
				row.add_child(l)
				var opt := OptionButton.new()
				opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				var cur_slot := clampi(int(st.get("slot", 1)), 1, 5)
				for i in range(MapEventCommand.SELF_SLOT_OPTIONS.size()):
					var sopt: Dictionary = MapEventCommand.SELF_SLOT_OPTIONS[i]
					opt.add_item(str(sopt["label"]), i)
					if int(sopt["id"]) == cur_slot:
						opt.select(i)
				opt.item_selected.connect(func(idx: int) -> void:
					if idx >= 0 and idx < MapEventCommand.SELF_SLOT_OPTIONS.size():
						st["slot"] = clampi(int(MapEventCommand.SELF_SLOT_OPTIONS[idx]["id"]), 1, 5)
						on_step_param_changed.call()
				)
				row.add_child(opt)
				param_box.add_child(row)
			"change_speed":
				var row := HBoxContainer.new()
				row.add_theme_constant_override("separation", 8)
				var l := Label.new()
				l.text = "移動速度 (1〜5):"
				l.custom_minimum_size = Vector2(180, 0)
				row.add_child(l)
				var opt := OptionButton.new()
				opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				var cur_spd := clampi(int(st.get("speed", 3)), 1, 5)
				for i in range(MapEventPageData.MOVE_SPEED_OPTIONS.size()):
					var sopt: Dictionary = MapEventPageData.MOVE_SPEED_OPTIONS[i]
					opt.add_item(str(sopt["label"]), i)
					if int(sopt["id"]) == cur_spd:
						opt.select(i)
				opt.item_selected.connect(func(idx: int) -> void:
					if idx >= 0 and idx < MapEventPageData.MOVE_SPEED_OPTIONS.size():
						st["speed"] = clampi(int(MapEventPageData.MOVE_SPEED_OPTIONS[idx]["id"]), 1, 5)
						on_step_param_changed.call()
				)
				row.add_child(opt)
				param_box.add_child(row)
			"change_frequency":
				var row := HBoxContainer.new()
				row.add_theme_constant_override("separation", 8)
				var l := Label.new()
				l.text = "移動頻度 (1〜5):"
				l.custom_minimum_size = Vector2(180, 0)
				row.add_child(l)
				var opt := OptionButton.new()
				opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				var cur_freq := clampi(int(st.get("frequency", 3)), 1, 5)
				for i in range(MapEventPageData.MOVE_FREQUENCY_OPTIONS.size()):
					var fopt: Dictionary = MapEventPageData.MOVE_FREQUENCY_OPTIONS[i]
					opt.add_item(str(fopt["label"]), i)
					if int(fopt["id"]) == cur_freq:
						opt.select(i)
				opt.item_selected.connect(func(idx: int) -> void:
					if idx >= 0 and idx < MapEventPageData.MOVE_FREQUENCY_OPTIONS.size():
						st["frequency"] = clampi(int(MapEventPageData.MOVE_FREQUENCY_OPTIONS[idx]["id"]), 1, 5)
						on_step_param_changed.call()
				)
				row.add_child(opt)
				param_box.add_child(row)
			"change_opacity":
				var row := HBoxContainer.new()
				row.add_theme_constant_override("separation", 8)
				var l := Label.new()
				l.text = "不透明度 (0:透明〜255:不透明):"
				l.custom_minimum_size = Vector2(210, 0)
				row.add_child(l)
				var spin := SpinBox.new()
				spin.min_value = 0.0
				spin.max_value = 255.0
				spin.step = 1.0
				spin.value = float(clampi(int(st.get("opacity", 255)), 0, 255))
				spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				spin.value_changed.connect(func(v: float) -> void:
					st["opacity"] = clampi(int(v), 0, 255)
					on_step_param_changed.call()
				)
				row.add_child(spin)
				param_box.add_child(row)
			"play_se":
				var row := HBoxContainer.new()
				row.add_theme_constant_override("separation", 8)
				var l := Label.new()
				l.text = "再生するSE (SEDB参照):"
				l.custom_minimum_size = Vector2(180, 0)
				row.add_child(l)
				var se_opts := _build_audio_options(_se_db, "（未選択）")
				var cur_aid := str(st.get("audio_id", "")).strip_edges()
				if not cur_aid.is_empty():
					var found_se := false
					for o in se_opts:
						if str(o["id"]) == cur_aid:
							found_se = true
							break
					if not found_se:
						se_opts.append({ "id": cur_aid, "label": "(未登録) %s" % cur_aid })
				var opt := OptionButton.new()
				opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				var sel_i := 0
				for i in range(se_opts.size()):
					opt.add_item(str(se_opts[i]["label"]), i)
					if str(se_opts[i]["id"]) == cur_aid:
						sel_i = i
				opt.select(sel_i)
				opt.item_selected.connect(func(idx: int) -> void:
					if idx >= 0 and idx < se_opts.size():
						st["audio_id"] = str(se_opts[idx]["id"])
						on_step_param_changed.call()
				)
				row.add_child(opt)
				param_box.add_child(row)
			_:
				var info := Label.new()
				info.text = "この移動コマンドには追加パラメータはありません。"
				info.modulate = Color(0.76, 0.84, 0.92)
				param_box.add_child(info)

	route_list.item_selected.connect(func(idx: int) -> void:
		_move_route_selected_idx = idx
		refresh_route_items.call()
		rebuild_step_param_ui.call()
	)

	var append_step := func(insert_at_sel: bool) -> void:
		var aidx := action_opt.selected
		if aidx < 0 or aidx >= MapEventCommand.MOVE_ROUTE_ACTION_LIST.size():
			return
		var code := str(MapEventCommand.MOVE_ROUTE_ACTION_LIST[aidx]["code"])
		var new_step := MapEventCommand.create_default_move_route_step(code)
		if insert_at_sel and _move_route_selected_idx >= 0 and _move_route_selected_idx < route.size():
			route.insert(_move_route_selected_idx, new_step)
		else:
			route.append(new_step)
			_move_route_selected_idx = route.size() - 1
		refresh_route_items.call()
		rebuild_step_param_ui.call()
		_refresh_list()
		_mark_changed()

	add_end_btn.pressed.connect(func() -> void:
		append_step.call(false)
	)
	insert_btn.pressed.connect(func() -> void:
		append_step.call(true)
	)
	up_btn.pressed.connect(func() -> void:
		if _move_route_selected_idx <= 0 or _move_route_selected_idx >= route.size():
			return
		var tmp = route[_move_route_selected_idx]
		route[_move_route_selected_idx] = route[_move_route_selected_idx - 1]
		route[_move_route_selected_idx - 1] = tmp
		_move_route_selected_idx -= 1
		refresh_route_items.call()
		rebuild_step_param_ui.call()
		_refresh_list()
		_mark_changed()
	)
	down_btn.pressed.connect(func() -> void:
		if _move_route_selected_idx < 0 or _move_route_selected_idx >= route.size() - 1:
			return
		var tmp = route[_move_route_selected_idx]
		route[_move_route_selected_idx] = route[_move_route_selected_idx + 1]
		route[_move_route_selected_idx + 1] = tmp
		_move_route_selected_idx += 1
		refresh_route_items.call()
		rebuild_step_param_ui.call()
		_refresh_list()
		_mark_changed()
	)
	dup_btn.pressed.connect(func() -> void:
		if _move_route_selected_idx < 0 or _move_route_selected_idx >= route.size():
			return
		var copy: Dictionary = (route[_move_route_selected_idx] as Dictionary).duplicate(true)
		route.insert(_move_route_selected_idx + 1, copy)
		_move_route_selected_idx += 1
		refresh_route_items.call()
		rebuild_step_param_ui.call()
		_refresh_list()
		_mark_changed()
	)
	del_btn.pressed.connect(func() -> void:
		if _move_route_selected_idx < 0 or _move_route_selected_idx >= route.size():
			return
		route.remove_at(_move_route_selected_idx)
		if route.is_empty():
			_move_route_selected_idx = -1
		else:
			_move_route_selected_idx = clampi(_move_route_selected_idx, 0, route.size() - 1)
		refresh_route_items.call()
		rebuild_step_param_ui.call()
		_refresh_list()
		_mark_changed()
	)
	clear_btn.pressed.connect(func() -> void:
		route.clear()
		_move_route_selected_idx = -1
		refresh_route_items.call()
		rebuild_step_param_ui.call()
		_refresh_list()
		_mark_changed()
	)

	refresh_route_items.call()
	rebuild_step_param_ui.call()

	# 3. オプションチェックボックス（排他制御付き）
	var opt_header := Label.new()
	opt_header.text = "オプション:"
	opt_header.add_theme_color_override("font_color", Color(0.84, 0.92, 1.0))
	_detail_box.add_child(opt_header)

	var repeat_cb := CheckBox.new()
	repeat_cb.name = "MoveRouteRepeatCheckBox"
	repeat_cb.text = "動作を繰り返す（※「移動が完了するまでウェイト」とは同時にON不可）"
	repeat_cb.button_pressed = bool(cmd.get("repeat", false))
	_detail_box.add_child(repeat_cb)

	var skippable_cb := CheckBox.new()
	skippable_cb.name = "MoveRouteSkippableCheckBox"
	skippable_cb.text = "移動できない場合は飛ばす"
	skippable_cb.button_pressed = bool(cmd.get("skippable", false))
	_detail_box.add_child(skippable_cb)

	var wait_cb := CheckBox.new()
	wait_cb.name = "MoveRouteWaitCheckBox"
	wait_cb.text = "移動が完了するまでウェイト（※「動作を繰り返す」とは同時にON不可）"
	wait_cb.button_pressed = bool(cmd.get("wait_for_completion", true)) and (not repeat_cb.button_pressed)
	_detail_box.add_child(wait_cb)

	repeat_cb.toggled.connect(func(pressed: bool) -> void:
		cmd["repeat"] = pressed
		if pressed:
			cmd["wait_for_completion"] = false
			wait_cb.set_pressed_no_signal(false)
		_refresh_list()
		_mark_changed()
	)
	skippable_cb.toggled.connect(func(pressed: bool) -> void:
		cmd["skippable"] = pressed
		_refresh_list()
		_mark_changed()
	)
	wait_cb.toggled.connect(func(pressed: bool) -> void:
		cmd["wait_for_completion"] = pressed
		if pressed:
			cmd["repeat"] = false
			repeat_cb.set_pressed_no_signal(false)
		_refresh_list()
		_mark_changed()
	)


func _build_scroll_map_detail(cmd: Dictionary) -> void:
	_add_labeled_option("スクロール方向:", MapEventCommand.SCROLL_DIRECTION_OPTIONS, str(int(cmd.get("direction", 0))), func(val: String) -> void:
		cmd["direction"] = int(val)
	)
	_add_labeled_spin("距離 (タイル数):", float(maxi(0, int(cmd.get("distance", 4)))), 0.0, 200.0, 1.0, func(v: float) -> void:
		cmd["distance"] = maxi(0, int(v))
	)
	_add_labeled_option("速度 (5段階):", MapEventPageData.MOVE_SPEED_OPTIONS, str(clampi(int(cmd.get("speed", 3)), 1, 5)), func(val: String) -> void:
		cmd["speed"] = clampi(int(val), 1, 5)
	)
	_add_labeled_option("完了までウェイト:", [
		{ "id": "1", "label": "完了まで待つ" },
		{ "id": "0", "label": "待たずに次へ進む" },
	], "1" if bool(cmd.get("wait_for_completion", true)) else "0", func(val: String) -> void:
		cmd["wait_for_completion"] = (val == "1")
	)
	var note := Label.new()
	note.text = "カメラを指定方向・距離・速度でスクロールさせます。\n※場所移動やマップ再読込でスクロールオフセットはリセットされます。"
	note.modulate = Color(0.80, 0.88, 0.96)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_change_backdrop_detail(cmd: Dictionary, is_fog: bool) -> void:
	var kind := MapBackdropHelper.KIND_FOG if is_fog else MapBackdropHelper.KIND_PANORAMA
	var layer_opts: Array[Dictionary] = []
	for i in range(1, MapBackdropHelper.LAYER_COUNT + 1):
		layer_opts.append({ "id": str(i), "label": "レイヤー %d" % i })
	_add_labeled_option("対象レイヤー:", layer_opts, str(clampi(int(cmd.get("layer_index", 1)), 1, MapBackdropHelper.LAYER_COUNT)), func(val: String) -> void:
		cmd["layer_index"] = clampi(int(val), 1, MapBackdropHelper.LAYER_COUNT)
	)

	var available := MapBackdropHelper.list_fog_paths() if is_fog else MapBackdropHelper.list_panorama_paths()
	var img_opts: Array[Dictionary] = [{ "id": "", "label": "(消去 / なし)" }]
	var cur_path := str(cmd.get("image_path", "")).strip_edges()
	var found_cur := cur_path.is_empty()
	for p: String in available:
		img_opts.append({ "id": p, "label": MapBackdropHelper.format_asset_display_name(p, kind) })
		if p == cur_path:
			found_cur = true
	if not found_cur:
		img_opts.append({ "id": cur_path, "label": MapBackdropHelper.format_asset_display_name(cur_path, kind) })
	_add_labeled_option("画像ファイル:", img_opts, cur_path, func(val: String) -> void:
		cmd["image_path"] = val
	)

	_add_labeled_spin("Xスクロール速度:", float(cmd.get("scroll_x", 0.0)), -50.0, 50.0, 0.5, func(v: float) -> void:
		cmd["scroll_x"] = v
	)
	_add_labeled_spin("Yスクロール速度:", float(cmd.get("scroll_y", 0.0)), -50.0, 50.0, 0.5, func(v: float) -> void:
		cmd["scroll_y"] = v
	)
	if is_fog:
		_add_labeled_option("合成方法:", MapBackdropHelper.BLEND_MODE_OPTIONS, str(clampi(int(cmd.get("blend_mode", MapBackdropHelper.BLEND_NORMAL)), MapBackdropHelper.BLEND_NORMAL, MapBackdropHelper.BLEND_SUB)), func(val: String) -> void:
			cmd["blend_mode"] = clampi(int(val), MapBackdropHelper.BLEND_NORMAL, MapBackdropHelper.BLEND_SUB)
		)
	var note := Label.new()
	note.text = "現在のマップの指定レイヤーを即時変更し、セーブデータにも保持します。\n※画像に「(消去 / なし)」を選ぶと該当レイヤーを非表示にします。"
	note.modulate = Color(0.80, 0.88, 0.96)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_set_weather_detail(cmd: Dictionary) -> void:
	_add_labeled_option("天候の種類:", MapWeatherLayer.WEATHER_TYPE_OPTIONS, str(clampi(int(cmd.get("weather_type", MapWeatherLayer.WEATHER_NONE)), MapWeatherLayer.WEATHER_NONE, MapWeatherLayer.WEATHER_SNOW)), func(val: String) -> void:
		cmd["weather_type"] = clampi(int(val), MapWeatherLayer.WEATHER_NONE, MapWeatherLayer.WEATHER_SNOW)
	)
	_add_labeled_spin("強さ (0〜9):", float(clampi(int(cmd.get("power", 5)), MapWeatherLayer.POWER_MIN, MapWeatherLayer.POWER_MAX)), float(MapWeatherLayer.POWER_MIN), float(MapWeatherLayer.POWER_MAX), 1.0, func(v: float) -> void:
		cmd["power"] = clampi(int(v), MapWeatherLayer.POWER_MIN, MapWeatherLayer.POWER_MAX)
	)
	_add_labeled_spin("フレーム補間 (0で即時):", float(maxi(0, int(cmd.get("duration_frames", 60)))), 0.0, 999.0, 1.0, func(v: float) -> void:
		cmd["duration_frames"] = maxi(0, int(v))
	)
	_add_labeled_option("完了までウェイト:", [
		{ "id": "1", "label": "ON（補間完了まで待つ）" },
		{ "id": "0", "label": "OFF（待たずに次へ進む）" },
	], "1" if bool(cmd.get("wait_for_completion", false)) else "0", func(val: String) -> void:
		cmd["wait_for_completion"] = (val == "1")
	)
	var note := Label.new()
	note.text = "画面全体（フォグの上）の天候演出を指定フレーム数（60FPS基準）で滑らかに切り替えます。\n※マップ遷移しても天候は維持され、セーブデータにも保存されます。"
	note.modulate = Color(0.80, 0.88, 0.96)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _add_rgb_color_fields(
		cmd: Dictionary,
		r_key: String,
		g_key: String,
		b_key: String,
		init_r: int = 0,
		init_g: int = 0,
		init_b: int = 0,
		on_any_changed: Callable = Callable()) -> void:
	var preview_row := HBoxContainer.new()
	preview_row.add_theme_constant_override("separation", 8)
	_detail_box.add_child(preview_row)
	var preview_lbl := Label.new()
	preview_lbl.text = "色プレビュー:"
	preview_lbl.custom_minimum_size = Vector2(140, 0)
	preview_row.add_child(preview_lbl)
	var color_rect := ColorRect.new()
	color_rect.custom_minimum_size = Vector2(96, 24)
	color_rect.color = _ScreenTransitionHelper.make_color_from_rgb(init_r, init_g, init_b)
	preview_row.add_child(color_rect)

	var update_preview := func() -> void:
		var r_now := clampi(int(cmd.get(r_key, init_r)), 0, 255)
		var g_now := clampi(int(cmd.get(g_key, init_g)), 0, 255)
		var b_now := clampi(int(cmd.get(b_key, init_b)), 0, 255)
		if is_instance_valid(color_rect):
			color_rect.color = _ScreenTransitionHelper.make_color_from_rgb(r_now, g_now, b_now)
		if on_any_changed.is_valid():
			on_any_changed.call()

	_add_labeled_spin("赤 (0〜255):", float(clampi(init_r, 0, 255)), 0.0, 255.0, 1.0, func(v: float) -> void:
		cmd[r_key] = clampi(int(v), 0, 255)
		if not cmd.has(g_key):
			cmd[g_key] = clampi(init_g, 0, 255)
		if not cmd.has(b_key):
			cmd[b_key] = clampi(init_b, 0, 255)
		update_preview.call()
	)
	_add_labeled_spin("緑 (0〜255):", float(clampi(init_g, 0, 255)), 0.0, 255.0, 1.0, func(v: float) -> void:
		if not cmd.has(r_key):
			cmd[r_key] = clampi(init_r, 0, 255)
		cmd[g_key] = clampi(int(v), 0, 255)
		if not cmd.has(b_key):
			cmd[b_key] = clampi(init_b, 0, 255)
		update_preview.call()
	)
	_add_labeled_spin("青 (0〜255):", float(clampi(init_b, 0, 255)), 0.0, 255.0, 1.0, func(v: float) -> void:
		if not cmd.has(r_key):
			cmd[r_key] = clampi(init_r, 0, 255)
		if not cmd.has(g_key):
			cmd[g_key] = clampi(init_g, 0, 255)
		cmd[b_key] = clampi(int(v), 0, 255)
		update_preview.call()
	)


func _build_fade_screen_detail(cmd: Dictionary, is_fadeout: bool) -> void:
	var tr_opts := _ScreenTransitionHelper.get_string_id_options(false)
	var cur_tr := _ScreenTransitionHelper.clamp_transition_type(int(cmd.get("transition_type", _ScreenTransitionHelper.TransitionType.SIMPLE_SWITCH)))
	_add_labeled_option("演出:", tr_opts, str(cur_tr), func(val: String) -> void:
		cmd["transition_type"] = _ScreenTransitionHelper.clamp_transition_type(int(val))
	)
	if is_fadeout:
		_add_rgb_color_fields(
			cmd,
			"color_r",
			"color_g",
			"color_b",
			clampi(int(cmd.get("color_r", 0)), 0, 255),
			clampi(int(cmd.get("color_g", 0)), 0, 255),
			clampi(int(cmd.get("color_b", 0)), 0, 255)
		)
	_add_labeled_spin("フレーム数 (0で即時):", float(maxi(0, int(cmd.get("duration_frames", 30)))), 0.0, 999.0, 1.0, func(v: float) -> void:
		cmd["duration_frames"] = maxi(0, int(v))
	)
	_add_labeled_option("完了までウェイト:", [
		{ "id": "1", "label": "ON（完了まで待つ）" },
		{ "id": "0", "label": "OFF（待たずに次へ進む）" },
	], "1" if bool(cmd.get("wait_for_completion", true)) else "0", func(val: String) -> void:
		cmd["wait_for_completion"] = (val == "1")
	)
	var note := Label.new()
	note.text = "画面を指定色（初期値: 黒）と演出でフェードアウトします。" if is_fadeout else "フェードアウトされた画面を指定演出（逆演出）で元の画面へフェードインします。"
	note.modulate = Color(0.80, 0.88, 0.96)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_tint_screen_detail(cmd: Dictionary) -> void:
	_add_labeled_spin("赤 (-255〜255):", float(clampi(int(cmd.get("red", 0)), -255, 255)), -255.0, 255.0, 1.0, func(v: float) -> void:
		cmd["red"] = clampi(int(v), -255, 255)
	)
	_add_labeled_spin("緑 (-255〜255):", float(clampi(int(cmd.get("green", 0)), -255, 255)), -255.0, 255.0, 1.0, func(v: float) -> void:
		cmd["green"] = clampi(int(v), -255, 255)
	)
	_add_labeled_spin("青 (-255〜255):", float(clampi(int(cmd.get("blue", 0)), -255, 255)), -255.0, 255.0, 1.0, func(v: float) -> void:
		cmd["blue"] = clampi(int(v), -255, 255)
	)
	_add_labeled_spin("グレー強度 (0〜255):", float(clampi(int(cmd.get("gray", 0)), 0, 255)), 0.0, 255.0, 1.0, func(v: float) -> void:
		cmd["gray"] = clampi(int(v), 0, 255)
	)
	_add_labeled_spin("フレーム数 (0で即時):", float(maxi(0, int(cmd.get("duration_frames", 60)))), 0.0, 999.0, 1.0, func(v: float) -> void:
		cmd["duration_frames"] = maxi(0, int(v))
	)
	_add_labeled_option("完了までウェイト:", [
		{ "id": "1", "label": "ON（完了まで待つ）" },
		{ "id": "0", "label": "OFF（待たずに次へ進む）" },
	], "1" if bool(cmd.get("wait_for_completion", true)) else "0", func(val: String) -> void:
		cmd["wait_for_completion"] = (val == "1")
	)
	var note := Label.new()
	note.text = "画面全体の色調（RGB加算・減算およびグレースケール）を変更します。\n※セーブ＆ロード後も維持されます。"
	note.modulate = Color(0.80, 0.88, 0.96)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_flash_screen_detail(cmd: Dictionary) -> void:
	_add_labeled_spin("赤 (0〜255):", float(clampi(int(cmd.get("red", 255)), 0, 255)), 0.0, 255.0, 1.0, func(v: float) -> void:
		cmd["red"] = clampi(int(v), 0, 255)
	)
	_add_labeled_spin("緑 (0〜255):", float(clampi(int(cmd.get("green", 255)), 0, 255)), 0.0, 255.0, 1.0, func(v: float) -> void:
		cmd["green"] = clampi(int(v), 0, 255)
	)
	_add_labeled_spin("青 (0〜255):", float(clampi(int(cmd.get("blue", 255)), 0, 255)), 0.0, 255.0, 1.0, func(v: float) -> void:
		cmd["blue"] = clampi(int(v), 0, 255)
	)
	_add_labeled_spin("強さ (0〜255):", float(clampi(int(cmd.get("strength", 170)), 0, 255)), 0.0, 255.0, 1.0, func(v: float) -> void:
		cmd["strength"] = clampi(int(v), 0, 255)
	)
	_add_labeled_spin("フレーム数 (0で即時):", float(maxi(0, int(cmd.get("duration_frames", 30)))), 0.0, 999.0, 1.0, func(v: float) -> void:
		cmd["duration_frames"] = maxi(0, int(v))
	)
	_add_labeled_option("完了までウェイト:", [
		{ "id": "1", "label": "ON（完了まで待つ）" },
		{ "id": "0", "label": "OFF（待たずに次へ進む）" },
	], "1" if bool(cmd.get("wait_for_completion", true)) else "0", func(val: String) -> void:
		cmd["wait_for_completion"] = (val == "1")
	)


func _build_shake_screen_detail(cmd: Dictionary) -> void:
	_add_labeled_spin("強さ (1〜9):", float(clampi(int(cmd.get("power", 5)), 1, 9)), 1.0, 9.0, 1.0, func(v: float) -> void:
		cmd["power"] = clampi(int(v), 1, 9)
	)
	_add_labeled_spin("速さ (1〜9):", float(clampi(int(cmd.get("speed", 5)), 1, 9)), 1.0, 9.0, 1.0, func(v: float) -> void:
		cmd["speed"] = clampi(int(v), 1, 9)
	)
	_add_labeled_spin("フレーム数 (0で即時):", float(maxi(0, int(cmd.get("duration_frames", 60)))), 0.0, 999.0, 1.0, func(v: float) -> void:
		cmd["duration_frames"] = maxi(0, int(v))
	)
	_add_labeled_option("完了までウェイト:", [
		{ "id": "1", "label": "ON（完了まで待つ）" },
		{ "id": "0", "label": "OFF（待たずに次へ進む）" },
	], "1" if bool(cmd.get("wait_for_completion", true)) else "0", func(val: String) -> void:
		cmd["wait_for_completion"] = (val == "1")
	)


func _build_picture_transform_fields(cmd: Dictionary, is_show: bool) -> void:
	_add_labeled_spin("ピクチャ番号 (1〜100):", float(PictureManager.clamp_picture_id(int(cmd.get("picture_id", 1)))), float(PictureManager.MIN_PICTURE_ID), float(PictureManager.MAX_PICTURE_ID), 1.0, func(v: float) -> void:
		cmd["picture_id"] = PictureManager.clamp_picture_id(int(v))
	)
	if is_show:
		var available := PictureManager.list_picture_paths()
		var img_opts: Array[Dictionary] = [{ "id": "", "label": "(未設定)" }]
		var cur_path := str(cmd.get("image_path", "")).strip_edges()
		var found_cur := cur_path.is_empty()
		for p: String in available:
			img_opts.append({ "id": p, "label": PictureManager.format_asset_display_name(p) })
			if p == cur_path:
				found_cur = true
		if not found_cur:
			img_opts.append({ "id": cur_path, "label": PictureManager.format_asset_display_name(cur_path) })
		_add_labeled_option("画像 (graphics/picture):", img_opts, cur_path, func(val: String) -> void:
			cmd["image_path"] = val
		)
	_add_labeled_option("原点 (9点):", PictureManager.ORIGIN_OPTIONS, str(PictureManager.clamp_origin(int(cmd.get("origin", PictureManager.ORIGIN_TOP_LEFT)))), func(val: String) -> void:
		cmd["origin"] = PictureManager.clamp_origin(int(val))
	)
	var coord_mode := str(cmd.get("coord_mode", "direct"))
	_add_labeled_option("表示位置の指定:", MapEventCommand.LOCATION_COORD_MODE_OPTIONS, coord_mode, func(val: String) -> void:
		cmd["coord_mode"] = val
		_rebuild_detail()
	)
	if coord_mode == "variable":
		_add_named_db_key_option("X座標の通常変数:", _int_var_name_db, "通常変数名", str(cmd.get("x_var_key", "1")), func(val: String) -> void:
			cmd["x_var_key"] = val
		)
		_add_named_db_key_option("Y座標の通常変数:", _int_var_name_db, "通常変数名", str(cmd.get("y_var_key", "1")), func(val: String) -> void:
			cmd["y_var_key"] = val
		)
	else:
		_add_labeled_spin("X座標 (px):", float(cmd.get("x", 0.0)), -9999.0, 9999.0, 1.0, func(v: float) -> void:
			cmd["x"] = v
		)
		_add_labeled_spin("Y座標 (px):", float(cmd.get("y", 0.0)), -9999.0, 9999.0, 1.0, func(v: float) -> void:
			cmd["y"] = v
		)
	_add_labeled_spin("拡大率 X (%):", float(cmd.get("scale_x", 100.0)), -1000.0, 1000.0, 1.0, func(v: float) -> void:
		cmd["scale_x"] = v
	)
	_add_labeled_spin("拡大率 Y (%):", float(cmd.get("scale_y", 100.0)), -1000.0, 1000.0, 1.0, func(v: float) -> void:
		cmd["scale_y"] = v
	)
	_add_labeled_spin("不透明度 (0〜255):", float(clampi(int(cmd.get("opacity", 255)), 0, 255)), 0.0, 255.0, 1.0, func(v: float) -> void:
		cmd["opacity"] = clampi(int(v), 0, 255)
	)
	_add_labeled_option("合成方法:", PictureManager.BLEND_MODE_OPTIONS, str(PictureManager.clamp_blend_mode(int(cmd.get("blend_mode", PictureManager.BLEND_NORMAL)))), func(val: String) -> void:
		cmd["blend_mode"] = PictureManager.clamp_blend_mode(int(val))
	)
	var default_dur := 0 if is_show else 60
	_add_labeled_spin("補間フレーム数 (0で即時):", float(maxi(0, int(cmd.get("duration_frames", default_dur)))), 0.0, 999.0, 1.0, func(v: float) -> void:
		cmd["duration_frames"] = maxi(0, int(v))
	)
	_add_labeled_option("補間方式:", PictureManager.EASING_OPTIONS, str(PictureManager.clamp_easing(int(cmd.get("easing_type", PictureManager.EASING_LINEAR)))), func(val: String) -> void:
		cmd["easing_type"] = PictureManager.clamp_easing(int(val))
	)
	var default_wait := false if is_show else true
	_add_labeled_option("完了までウェイト:", [
		{ "id": "1", "label": "ON（完了まで待つ）" },
		{ "id": "0", "label": "OFF（待たずに次へ進む）" },
	], "1" if bool(cmd.get("wait_for_completion", default_wait)) else "0", func(val: String) -> void:
		cmd["wait_for_completion"] = (val == "1")
	)


func _build_show_picture_detail(cmd: Dictionary) -> void:
	_build_picture_transform_fields(cmd, true)
	var note := Label.new()
	note.text = "graphics/picture 配下の画像を番号 1〜100 で表示します（番号が大きいほど手前に描画）。\n補間フレーム数を 1 以上にすると不透明度 0 から目標不透明度へ滑らかにフェード表示します。"
	note.modulate = Color(0.80, 0.88, 0.96)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_move_picture_detail(cmd: Dictionary) -> void:
	_build_picture_transform_fields(cmd, false)
	var note := Label.new()
	note.text = "表示中の指定番号ピクチャの位置・拡大率・不透明度・原点・合成方法を補間しながら変更します。"
	note.modulate = Color(0.80, 0.88, 0.96)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_rotate_picture_detail(cmd: Dictionary) -> void:
	_add_labeled_spin("ピクチャ番号 (1〜100):", float(PictureManager.clamp_picture_id(int(cmd.get("picture_id", 1)))), float(PictureManager.MIN_PICTURE_ID), float(PictureManager.MAX_PICTURE_ID), 1.0, func(v: float) -> void:
		cmd["picture_id"] = PictureManager.clamp_picture_id(int(v))
	)
	_add_labeled_spin("回転速度 (-90〜90, 0で停止):", float(cmd.get("speed", 0.0)), -90.0, 90.0, 0.5, func(v: float) -> void:
		cmd["speed"] = v
	)
	var note := Label.new()
	note.text = "指定番号のピクチャを 9点原点を中心に連続回転させます（正で時計回り、負で反時計回り、0で停止）。"
	note.modulate = Color(0.80, 0.88, 0.96)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_tint_picture_detail(cmd: Dictionary) -> void:
	_add_labeled_spin("ピクチャ番号 (1〜100):", float(PictureManager.clamp_picture_id(int(cmd.get("picture_id", 1)))), float(PictureManager.MIN_PICTURE_ID), float(PictureManager.MAX_PICTURE_ID), 1.0, func(v: float) -> void:
		cmd["picture_id"] = PictureManager.clamp_picture_id(int(v))
	)
	_add_labeled_spin("赤 (-255〜255):", float(clampi(int(cmd.get("red", 0)), -255, 255)), -255.0, 255.0, 1.0, func(v: float) -> void:
		cmd["red"] = clampi(int(v), -255, 255)
	)
	_add_labeled_spin("緑 (-255〜255):", float(clampi(int(cmd.get("green", 0)), -255, 255)), -255.0, 255.0, 1.0, func(v: float) -> void:
		cmd["green"] = clampi(int(v), -255, 255)
	)
	_add_labeled_spin("青 (-255〜255):", float(clampi(int(cmd.get("blue", 0)), -255, 255)), -255.0, 255.0, 1.0, func(v: float) -> void:
		cmd["blue"] = clampi(int(v), -255, 255)
	)
	_add_labeled_spin("グレー強度 (0〜255):", float(clampi(int(cmd.get("gray", 0)), 0, 255)), 0.0, 255.0, 1.0, func(v: float) -> void:
		cmd["gray"] = clampi(int(v), 0, 255)
	)
	_add_labeled_spin("フレーム数 (0で即時):", float(maxi(0, int(cmd.get("duration_frames", 60)))), 0.0, 999.0, 1.0, func(v: float) -> void:
		cmd["duration_frames"] = maxi(0, int(v))
	)
	_add_labeled_option("完了までウェイト:", [
		{ "id": "1", "label": "ON（完了まで待つ）" },
		{ "id": "0", "label": "OFF（待たずに次へ進む）" },
	], "1" if bool(cmd.get("wait_for_completion", true)) else "0", func(val: String) -> void:
		cmd["wait_for_completion"] = (val == "1")
	)
	var note := Label.new()
	note.text = "指定番号のピクチャの色調（RGB加算/減算およびグレースケール）を変更します（加算・減算合成とも併用可能）。"
	note.modulate = Color(0.80, 0.88, 0.96)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_erase_picture_detail(cmd: Dictionary) -> void:
	_add_labeled_spin("ピクチャ番号 (1〜100):", float(PictureManager.clamp_picture_id(int(cmd.get("picture_id", 1)))), float(PictureManager.MIN_PICTURE_ID), float(PictureManager.MAX_PICTURE_ID), 1.0, func(v: float) -> void:
		cmd["picture_id"] = PictureManager.clamp_picture_id(int(v))
	)
	var note := Label.new()
	note.text = "指定番号のピクチャを画面から消去します。"
	note.modulate = Color(0.80, 0.88, 0.96)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_enable_picture_mask_detail(cmd: Dictionary) -> void:
	_add_labeled_spin("ピクチャ番号 (1〜100):", float(PictureManager.clamp_picture_id(int(cmd.get("picture_id", 1)))), float(PictureManager.MIN_PICTURE_ID), float(PictureManager.MAX_PICTURE_ID), 1.0, func(v: float) -> void:
		cmd["picture_id"] = PictureManager.clamp_picture_id(int(v))
	)
	_add_labeled_spin("マスクのレイヤー (1〜5):", float(PictureManager.clamp_mask_layer(int(cmd.get("mask_layer", 1)))), float(PictureManager.MIN_MASK_LAYER), float(PictureManager.MAX_MASK_LAYER), 1.0, func(v: float) -> void:
		cmd["mask_layer"] = PictureManager.clamp_mask_layer(int(v))
	)
	var note := Label.new()
	note.text = "指定したピクチャの表示範囲を、選択したマスクレイヤー（1〜5）の画像で制限します。"
	note.modulate = Color(0.80, 0.88, 0.96)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_show_mask_detail(cmd: Dictionary) -> void:
	_add_labeled_spin("レイヤー (1〜5):", float(PictureManager.clamp_mask_layer(int(cmd.get("mask_layer", 1)))), float(PictureManager.MIN_MASK_LAYER), float(PictureManager.MAX_MASK_LAYER), 1.0, func(v: float) -> void:
		cmd["mask_layer"] = PictureManager.clamp_mask_layer(int(v))
	)
	var available := PictureManager.list_mask_paths()
	var img_opts: Array[Dictionary] = [{ "id": "", "label": "(未設定)" }]
	var cur_path := str(cmd.get("image_path", "")).strip_edges()
	var found_cur := cur_path.is_empty()
	for p: String in available:
		img_opts.append({ "id": p, "label": PictureManager.format_mask_display_name(p) })
		if p == cur_path:
			found_cur = true
	if not found_cur:
		img_opts.append({ "id": cur_path, "label": PictureManager.format_mask_display_name(cur_path) })
	_add_labeled_option("マスク画像 (graphics/mask):", img_opts, cur_path, func(val: String) -> void:
		cmd["image_path"] = val
	)
	_add_labeled_option("合成モード:", PictureManager.MASK_BLEND_MODE_OPTIONS, str(PictureManager.clamp_mask_blend_mode(int(cmd.get("blend_mode", PictureManager.MASK_BLEND_ADD_VISIBLE)))), func(val: String) -> void:
		cmd["blend_mode"] = PictureManager.clamp_mask_blend_mode(int(val))
	)
	var note := Label.new()
	note.text = "graphics/mask 配下の画像をレイヤー 1〜5 へ適用します。「表示範囲追加」は明るい部分を表示範囲に加え、「非表示範囲追加」は明るい部分をくり抜きます。"
	note.modulate = Color(0.80, 0.88, 0.96)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_clear_mask_detail(cmd: Dictionary) -> void:
	_add_labeled_spin("レイヤー (1〜5):", float(PictureManager.clamp_mask_layer(int(cmd.get("mask_layer", 1)))), float(PictureManager.MIN_MASK_LAYER), float(PictureManager.MAX_MASK_LAYER), 1.0, func(v: float) -> void:
		cmd["mask_layer"] = PictureManager.clamp_mask_layer(int(v))
	)
	var note := Label.new()
	note.text = "指定したレイヤー（1〜5）に適用されているマスクをすべて消去します。"
	note.modulate = Color(0.80, 0.88, 0.96)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_quick_notice_detail(cmd: Dictionary) -> void:
	var top_mode := str(cmd.get("top_mode", "direct"))
	_add_labeled_option("通知文（上部）の指定方法:", MapEventCommand.TEXT_SOURCE_MODE_OPTIONS, top_mode, func(val: String) -> void:
		cmd["top_mode"] = val
		_rebuild_detail()
	)
	if top_mode == "string_var":
		_add_named_db_key_option("通知文（上部）の文字列変数:", _string_var_name_db, "文字列変数名", str(cmd.get("top_var_key", "1")), func(val: String) -> void:
			cmd["top_var_key"] = val
		)
	else:
		_add_labeled_line("通知文（上部）:", str(cmd.get("top_text", "")), func(val: String) -> void:
			cmd["top_text"] = val
		, "例: 第1章")

	var main_mode := str(cmd.get("main_mode", "direct"))
	_add_labeled_option("通知文（メイン）の指定方法:", MapEventCommand.TEXT_SOURCE_MODE_OPTIONS, main_mode, func(val: String) -> void:
		cmd["main_mode"] = val
		_rebuild_detail()
	)
	if main_mode == "string_var":
		_add_named_db_key_option("通知文（メイン）の文字列変数:", _string_var_name_db, "文字列変数名", str(cmd.get("main_var_key", "1")), func(val: String) -> void:
			cmd["main_var_key"] = val
		)
	else:
		_add_labeled_line("通知文（メイン）:", str(cmd.get("main_text", "")), func(val: String) -> void:
			cmd["main_text"] = val
		, "例: 新しいクエストを受注しました")

	var note := Label.new()
	note.text = "画面上部に通知を一定時間表示し、自動で消去します（上部・メインのいずれか片方のみでも表示可）。"
	note.modulate = Color(0.80, 0.88, 0.96)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_cinema_effect_detail(cmd: Dictionary, description: String) -> void:
	_add_labeled_option("動作:", MapEventCommand.CINEMA_ACTION_OPTIONS, "hide" if str(cmd.get("action", "show")) == "hide" else "show", func(val: String) -> void:
		cmd["action"] = val
	)
	_add_labeled_spin("フレーム数 (0で即時):", float(maxi(0, int(cmd.get("duration_frames", 30)))), 0.0, 999.0, 1.0, func(v: float) -> void:
		cmd["duration_frames"] = maxi(0, int(v))
	)
	_add_labeled_option("完了までウェイト:", [
		{ "id": "1", "label": "ON（完了まで待つ）" },
		{ "id": "0", "label": "OFF（待たずに次へ進む）" },
	], "1" if bool(cmd.get("wait_for_completion", true)) else "0", func(val: String) -> void:
		cmd["wait_for_completion"] = (val == "1")
	)
	var note := Label.new()
	note.text = description
	note.modulate = Color(0.80, 0.88, 0.96)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_map_light_detail(cmd: Dictionary) -> void:
	var mode := str(cmd.get("mode", "base"))
	_add_labeled_option("モード:", MapEventCommand.MAP_LIGHT_MODE_OPTIONS, mode, func(val: String) -> void:
		cmd["mode"] = val
		_rebuild_detail()
	)
	if mode == "base":
		_add_labeled_option("明かり下地:", MapEventCommand.MAP_LIGHT_BASE_OPTIONS, str(cmd.get("base_mode", "dark")), func(val: String) -> void:
			cmd["base_mode"] = val
		)
	elif mode == "add":
		var target_type := str(cmd.get("target_type", "player"))
		_add_labeled_option("対象イベントID:", MapEventCommand.MAP_LIGHT_TARGET_OPTIONS, target_type, func(val: String) -> void:
			cmd["target_type"] = val
			_rebuild_detail()
		)
		if target_type == "event_id":
			_add_labeled_line("指定のイベントID:", str(cmd.get("event_id", "")), func(val: String) -> void:
				cmd["event_id"] = val.strip_edges()
			, "例: event_1")
		_add_labeled_spin("明かりの広さ (周囲1〜13マス):", float(MapEventCommand.clamp_light_radius(int(cmd.get("radius_tiles", 4)))), float(MapEventCommand.MAP_LIGHT_RADIUS_MIN), float(MapEventCommand.MAP_LIGHT_RADIUS_MAX), 1.0, func(v: float) -> void:
			cmd["radius_tiles"] = MapEventCommand.clamp_light_radius(int(v))
		)
	var note := Label.new()
	note.text = "画面を暗く（または真っ黒に）し、指定した対象の周囲を照らします。明かりの広さは 1〜13 マスの範囲で自動調整されます。"
	note.modulate = Color(0.80, 0.88, 0.96)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_show_animation_detail(cmd: Dictionary, is_battle: bool) -> void:
	var set_opts: Array[Dictionary] = [{ "id": "", "label": "(未選択)" }]
	var cur_set_id := str(cmd.get("animation_set_id", "")).strip_edges()
	var found_cur := cur_set_id.is_empty()
	if _animation_set_db != null:
		for s: AnimationSetData in _animation_set_db.sets:
			if s == null:
				continue
			var sid := s.set_id.strip_edges()
			if sid.is_empty():
				continue
			var disp := s.display_name.strip_edges()
			set_opts.append({ "id": sid, "label": "%s (%s)" % [disp if not disp.is_empty() else sid, sid] })
			if sid == cur_set_id:
				found_cur = true
	if not found_cur:
		set_opts.append({ "id": cur_set_id, "label": "%s (未登録)" % cur_set_id })
	_add_labeled_option("アニメーションセット:", set_opts, cur_set_id, func(val: String) -> void:
		cmd["animation_set_id"] = val
	)

	var sp := MapEventCommand.normalize_animation_point(cmd.get("start_point", {}), "start", is_battle)
	cmd["start_point"] = sp
	_build_animation_point_section("始点", sp, "start", is_battle)

	var mid_on := bool(cmd.get("mid_enabled", false))
	_add_labeled_option("中間点を使用:", [
		{ "id": "0", "label": "OFF（始点→終点）" },
		{ "id": "1", "label": "ON（始点→中間点→終点）" },
	], "1" if mid_on else "0", func(val: String) -> void:
		var next_mid_on := (val == "1")
		cmd["mid_enabled"] = next_mid_on
		if not next_mid_on and cmd.get("end_point") is Dictionary and str((cmd["end_point"] as Dictionary).get("mode", "")) == "same_as_mid":
			(cmd["end_point"] as Dictionary)["mode"] = "same_as_start"
		_rebuild_detail()
	)
	if mid_on:
		var mp := MapEventCommand.normalize_animation_point(cmd.get("mid_point", {}), "mid", is_battle)
		cmd["mid_point"] = mp
		_build_animation_point_section("中間点", mp, "mid", is_battle)

	var ep := MapEventCommand.normalize_animation_point(cmd.get("end_point", {}), "end", is_battle)
	cmd["end_point"] = ep
	_build_animation_point_section("終点", ep, "end", is_battle)

	_add_labeled_option("完了までウェイト:", [
		{ "id": "1", "label": "ON（再生終了まで待つ）" },
		{ "id": "0", "label": "OFF（待たずに次へ進む）" },
	], "1" if bool(cmd.get("wait_for_completion", true)) else "0", func(val: String) -> void:
		cmd["wait_for_completion"] = (val == "1")
	)

	var note := Label.new()
	if is_battle:
		note.text = "戦闘中に Effekseer アニメーションセットを始点→（中間点→）終点の軌道で再生します。\n各点はバトラー／画面中央／直接座標／通常変数／前点コピーから選択できます。"
	else:
		note.text = "マップ画面上で Effekseer アニメーションセットを始点→（中間点→）終点の軌道で再生します。\n各点はプレイヤー／このイベント／イベントID／画面中央／直接座標／通常変数／前点コピーから選択できます。"
	note.modulate = Color(0.80, 0.88, 0.96)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_animation_point_section(title_text: String, pt: Dictionary, point_role: String, is_battle: bool) -> void:
	var header := Label.new()
	header.text = "── %s ──" % title_text
	header.modulate = Color(0.95, 0.90, 0.65)
	_detail_box.add_child(header)

	var mode_opts := MapEventCommand.get_animation_point_mode_options(point_role, is_battle)
	var mode := str(pt.get("mode", mode_opts[0]["id"]))
	_add_labeled_option("%sの指定方法:" % title_text, mode_opts, mode, func(val: String) -> void:
		pt["mode"] = val
		_rebuild_detail()
	)

	match mode:
		"event_id":
			_add_labeled_line("%s イベントID:" % title_text, str(pt.get("event_id", "")), func(txt: String) -> void:
				pt["event_id"] = txt.strip_edges()
			, "例: ev_001")
			_add_labeled_option("%s 基準位置:" % title_text, MapEventCommand.ANIM_ANCHOR_POS_OPTIONS, str(int(pt.get("anchor_pos", AnimationPartData.ANIM_ANCHOR_CENTER))), func(val: String) -> void:
				pt["anchor_pos"] = int(val)
			)
		"player", "this_event":
			_add_labeled_option("%s 基準位置:" % title_text, MapEventCommand.ANIM_ANCHOR_POS_OPTIONS, str(int(pt.get("anchor_pos", AnimationPartData.ANIM_ANCHOR_CENTER))), func(val: String) -> void:
				pt["anchor_pos"] = int(val)
			)
		"battler":
			_add_labeled_option("%s 陣営:" % title_text, [
				{ "id": "ally", "label": "味方" },
				{ "id": "enemy", "label": "敵" },
			], str(pt.get("battler_team", "enemy")), func(val: String) -> void:
				pt["battler_team"] = val
			)
			_add_labeled_spin("%s 番号 (1〜10):" % title_text, float(clampi(int(pt.get("battler_index", 1)), 1, 10)), 1.0, 10.0, 1.0, func(v: float) -> void:
				pt["battler_index"] = clampi(int(v), 1, 10)
			)
			_add_labeled_option("%s 基準位置:" % title_text, MapEventCommand.ANIM_ANCHOR_POS_OPTIONS, str(int(pt.get("anchor_pos", AnimationPartData.ANIM_ANCHOR_CENTER))), func(val: String) -> void:
				pt["anchor_pos"] = int(val)
			)
		"direct":
			_add_labeled_spin("%s X座標 (px):" % title_text, float(pt.get("x", 0.0)), -9999.0, 9999.0, 1.0, func(v: float) -> void:
				pt["x"] = v
			)
			_add_labeled_spin("%s Y座標 (px):" % title_text, float(pt.get("y", 0.0)), -9999.0, 9999.0, 1.0, func(v: float) -> void:
				pt["y"] = v
			)
		"variable":
			_add_named_db_key_option("%s X座標の通常変数:" % title_text, _int_var_name_db, "通常変数名", str(pt.get("x_var_key", "1")), func(val: String) -> void:
				pt["x_var_key"] = val
			)
			_add_named_db_key_option("%s Y座標の通常変数:" % title_text, _int_var_name_db, "通常変数名", str(pt.get("y_var_key", "1")), func(val: String) -> void:
				pt["y_var_key"] = val
			)
