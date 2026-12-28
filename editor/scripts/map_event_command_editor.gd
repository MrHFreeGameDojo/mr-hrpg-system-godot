extends AcceptDialog
class_name MapEventCommandEditor

## マップイベントおよびゲーム開始時イベント用のイベントコマンド編集ダイアログ。
## 全20種類のイベントコマンドの追加・編集・並び替え・複製・削除および、
## 選択肢・条件分岐（真/偽）・バトル（勝利/逃走/敗北）のネスト分岐編集に対応する。
## フラグ・通常変数・小数点変数・文字列変数は各名称データベースを参照して選択できる。

signal commands_modified()

var _event_data: MapEventData = null
var _is_game_start_event: bool = false
var _battler_db: BattlerDatabase = null
var _skill_db: SkillDatabase = null
var _equipment_db: EquipmentDatabase = null
var _status_db: StatusEffectDatabase = null
var _enemy_troop_db: EnemyTroopDatabase = null
var _battle_difficulty_db: BattleDifficultyDatabase = null
var _face_graphic_db: FaceGraphicDatabase = null
var _battle_background_db: BattleBackgroundDatabase = null
var _common_event_db: CommonEventDatabase = null
var _job_db: JobDatabase = null
var _location_db: LocationDatabase = null
var _flag_name_db: FlagNameDatabase = null
var _int_var_name_db: IntVarNameDatabase = null
var _float_var_name_db: FloatVarNameDatabase = null
var _string_var_name_db: StringVarNameDatabase = null
var _staff_roll_db: StaffRollDatabase = null
var _bgm_db: AudioDatabase = null
var _bgs_db: AudioDatabase = null
var _me_db: AudioDatabase = null
var _se_db: AudioDatabase = null
var _current_map_id: String = ""
var _current_map_data: MapData = null
var _current_tileset_data: MapTilesetData = null
var _tileset_db: TilesetDatabase = null

# 編集中の階層スタック: 各要素 { "label": String, "list": Array }
var _scope_stack: Array[Dictionary] = []
var _selected_idx: int = -1
var _is_rebuilding: bool = false

var _breadcrumb_label: Label = null
var _up_level_btn: Button = null
var _cmd_list: ItemList = null
var _add_type_opt: OptionButton = null
var _detail_box: VBoxContainer = null
var _map_pos_picker: MapPositionPickerDialog = null
var _charachip_picker_dialog: CharachipPickerDialog = null


func _init() -> void:
	title = "イベントコマンド編集"
	ok_button_text = "閉じる"
	min_size = Vector2(1000, 660)


func _ready() -> void:
	_build_ui()


func _load_editor_databases(overrides: Dictionary = {}) -> void:
	_battler_db = (overrides["battler_db"] as BattlerDatabase) if overrides.has("battler_db") else (DatabaseStorage.load_database(DatabaseStorage.BATTLER_DB_FILE) as BattlerDatabase)
	_skill_db = (overrides["skill_db"] as SkillDatabase) if overrides.has("skill_db") else (DatabaseStorage.load_database(DatabaseStorage.SKILL_DB_FILE) as SkillDatabase)
	_equipment_db = (overrides["equipment_db"] as EquipmentDatabase) if overrides.has("equipment_db") else (DatabaseStorage.load_database(DatabaseStorage.EQUIPMENT_DB_FILE) as EquipmentDatabase)
	_status_db = (overrides["status_db"] as StatusEffectDatabase) if overrides.has("status_db") else (DatabaseStorage.load_database(DatabaseStorage.STATUS_DB_FILE) as StatusEffectDatabase)
	_enemy_troop_db = (overrides["enemy_troop_db"] as EnemyTroopDatabase) if overrides.has("enemy_troop_db") else (DatabaseStorage.load_database(DatabaseStorage.ENEMY_TROOP_DB_FILE) as EnemyTroopDatabase)
	_battle_difficulty_db = (overrides["battle_difficulty_db"] as BattleDifficultyDatabase) if overrides.has("battle_difficulty_db") else (DatabaseStorage.load_database(DatabaseStorage.BATTLE_DIFFICULTY_DB_FILE) as BattleDifficultyDatabase)
	_face_graphic_db = (overrides["face_graphic_db"] as FaceGraphicDatabase) if overrides.has("face_graphic_db") else DatabaseStorage.load_face_graphic_database()
	_battle_background_db = (overrides["battle_background_db"] as BattleBackgroundDatabase) if overrides.has("battle_background_db") else DatabaseStorage.load_battle_background_database()
	_common_event_db = (overrides["common_event_db"] as CommonEventDatabase) if overrides.has("common_event_db") else DatabaseStorage.load_common_event_database()
	_job_db = (overrides["job_db"] as JobDatabase) if overrides.has("job_db") else DatabaseStorage.load_job_database()
	_location_db = (overrides["location_db"] as LocationDatabase) if overrides.has("location_db") else DatabaseStorage.load_location_database()
	_flag_name_db = (overrides["flag_name_db"] as FlagNameDatabase) if overrides.has("flag_name_db") else (DatabaseStorage.load_database(DatabaseStorage.FLAG_NAME_DB_FILE) as FlagNameDatabase)
	_int_var_name_db = (overrides["int_var_name_db"] as IntVarNameDatabase) if overrides.has("int_var_name_db") else (DatabaseStorage.load_database(DatabaseStorage.INT_VAR_NAME_DB_FILE) as IntVarNameDatabase)
	_float_var_name_db = (overrides["float_var_name_db"] as FloatVarNameDatabase) if overrides.has("float_var_name_db") else (DatabaseStorage.load_database(DatabaseStorage.FLOAT_VAR_NAME_DB_FILE) as FloatVarNameDatabase)
	_string_var_name_db = (overrides["string_var_name_db"] as StringVarNameDatabase) if overrides.has("string_var_name_db") else (DatabaseStorage.load_database(DatabaseStorage.STRING_VAR_NAME_DB_FILE) as StringVarNameDatabase)
	_staff_roll_db = (overrides["staff_roll_db"] as StaffRollDatabase) if overrides.has("staff_roll_db") else DatabaseStorage.load_staff_roll_database()
	_bgm_db = (overrides["bgm_db"] as AudioDatabase) if overrides.has("bgm_db") else DatabaseStorage.load_audio_database(DatabaseStorage.AUDIO_CATEGORY_BGM)
	_bgs_db = (overrides["bgs_db"] as AudioDatabase) if overrides.has("bgs_db") else DatabaseStorage.load_audio_database(DatabaseStorage.AUDIO_CATEGORY_BGS)
	_me_db = (overrides["me_db"] as AudioDatabase) if overrides.has("me_db") else DatabaseStorage.load_audio_database(DatabaseStorage.AUDIO_CATEGORY_ME)
	_se_db = (overrides["se_db"] as AudioDatabase) if overrides.has("se_db") else DatabaseStorage.load_audio_database(DatabaseStorage.AUDIO_CATEGORY_SE)
	_current_map_id = str(overrides.get("current_map_id", "")).strip_edges()
	_current_map_data = overrides.get("current_map_data", null) as MapData
	_current_tileset_data = overrides.get("current_tileset_data", null) as MapTilesetData
	_tileset_db = overrides.get("tileset_db", null) as TilesetDatabase


func _get_db_context() -> Dictionary:
	return {
		"battler_db": _battler_db,
		"skill_db": _skill_db,
		"equipment_db": _equipment_db,
		"status_db": _status_db,
		"enemy_troop_db": _enemy_troop_db,
		"battle_difficulty_db": _battle_difficulty_db,
		"face_graphic_db": _face_graphic_db,
		"battle_background_db": _battle_background_db,
		"common_event_db": _common_event_db,
		"job_db": _job_db,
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
	}


func open_for_event(ev: MapEventData) -> void:
	_event_data = ev
	_is_game_start_event = false
	_load_editor_databases()

	_scope_stack.clear()
	if _event_data != null:
		title = "イベントコマンド編集 — %s (%s)" % [_event_data.event_name, _event_data.event_id]
		_scope_stack.append({
			"label": "ルート (%s)" % _event_data.event_name,
			"list": _event_data.commands,
		})
	_selected_idx = 0 if (_event_data != null and not _event_data.commands.is_empty()) else -1
	_refresh_all()
	popup_centered_ratio(0.86)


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
	_scope_stack.append({
		"label": root_title,
		"list": command_list,
	})
	_selected_idx = 0 if not command_list.is_empty() else -1
	_refresh_all()
	popup_centered_ratio(0.86)


func _get_current_list() -> Array:
	if _scope_stack.is_empty():
		return []
	return _scope_stack[_scope_stack.size() - 1]["list"]


func _enter_sub_list(label: String, target_list: Array) -> void:
	_scope_stack.append({
		"label": label,
		"list": target_list,
	})
	_selected_idx = 0 if not target_list.is_empty() else -1
	_refresh_all()


func _leave_sub_list() -> void:
	if _scope_stack.size() <= 1:
		return
	_scope_stack.pop_back()
	var cur := _get_current_list()
	_selected_idx = clampi(_selected_idx, 0, cur.size() - 1) if not cur.is_empty() else -1
	_refresh_all()


func _mark_changed() -> void:
	commands_modified.emit()


func _build_ui() -> void:
	var root := VBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 8)
	add_child(root)

	# 階層パンくずバー
	var nav_row := HBoxContainer.new()
	nav_row.add_theme_constant_override("separation", 8)
	root.add_child(nav_row)

	_up_level_btn = Button.new()
	_up_level_btn.text = "← 親階層へ戻る"
	_up_level_btn.pressed.connect(_leave_sub_list)
	nav_row.add_child(_up_level_btn)

	_breadcrumb_label = Label.new()
	_breadcrumb_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_breadcrumb_label.add_theme_color_override("font_color", Color(0.72, 0.90, 1.0))
	nav_row.add_child(_breadcrumb_label)

	# メイン2ペイン
	var split := HSplitContainer.new()
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.split_offset = 430
	root.add_child(split)

	# 左ペイン: コマンド一覧＋操作ボタン
	var left_vb := VBoxContainer.new()
	left_vb.custom_minimum_size = Vector2(370, 0)
	left_vb.add_theme_constant_override("separation", 6)
	split.add_child(left_vb)

	_cmd_list = ItemList.new()
	_cmd_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cmd_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cmd_list.item_selected.connect(func(idx: int) -> void:
		_selected_idx = idx
		_rebuild_detail()
	)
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

	var add_btn := Button.new()
	add_btn.text = "+ 追加"
	add_btn.pressed.connect(_on_add_command)
	add_row.add_child(add_btn)

	var ops_row := HBoxContainer.new()
	ops_row.add_theme_constant_override("separation", 6)
	left_vb.add_child(ops_row)

	var up_btn := Button.new()
	up_btn.text = "▲ 上へ"
	up_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	up_btn.pressed.connect(func() -> void: _move_command(-1))
	ops_row.add_child(up_btn)

	var down_btn := Button.new()
	down_btn.text = "▼ 下へ"
	down_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	down_btn.pressed.connect(func() -> void: _move_command(1))
	ops_row.add_child(down_btn)

	var dup_btn := Button.new()
	dup_btn.text = "複製"
	dup_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dup_btn.pressed.connect(_on_dup_command)
	ops_row.add_child(dup_btn)

	var del_btn := Button.new()
	del_btn.text = "削除"
	del_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	del_btn.pressed.connect(_on_del_command)
	ops_row.add_child(del_btn)

	# 右ペイン: コマンド詳細エディター
	var right_panel := PanelContainer.new()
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


func _refresh_all() -> void:
	_refresh_nav()
	_refresh_list()
	_rebuild_detail()


func _refresh_nav() -> void:
	if _up_level_btn != null:
		_up_level_btn.disabled = (_scope_stack.size() <= 1)
	if _breadcrumb_label != null:
		var parts := PackedStringArray()
		for s in _scope_stack:
			parts.push_back(str(s["label"]))
		var note := " [※ゲーム開始時イベント: セルフフラグ/セルフ変数は無効]" if _is_game_start_event else ""
		_breadcrumb_label.text = "現在の編集階層: " + " > ".join(parts) + note


func _refresh_list() -> void:
	if _cmd_list == null:
		return
	_cmd_list.clear()
	var list := _get_current_list()
	var ctx := _get_db_context()
	for i in range(list.size()):
		var c = list[i]
		var summary := MapEventCommand.format_summary(c, ctx) if typeof(c) == TYPE_DICTIONARY else "(不正)"
		_cmd_list.add_item("%02d: %s" % [i + 1, summary])
	if list.is_empty():
		_selected_idx = -1
	else:
		_selected_idx = clampi(_selected_idx, 0, list.size() - 1)
		_cmd_list.select(_selected_idx)


func _on_add_command() -> void:
	var list := _get_current_list()
	var idx := _add_type_opt.get_selected_id()
	if idx < 0 or idx >= MapEventCommand.COMMAND_TYPE_LIST.size():
		return
	var cmd_type := str(MapEventCommand.COMMAND_TYPE_LIST[idx]["type"])
	var cmd := MapEventCommand.create_default(cmd_type)
	# 新規作成時の初期キーを各データベースの先頭項目に合わせる
	_apply_initial_db_defaults(cmd)
	var insert_at := list.size() if _selected_idx < 0 else (_selected_idx + 1)
	list.insert(insert_at, cmd)
	_selected_idx = insert_at
	_mark_changed()
	_refresh_all()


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
		MapEventCommand.TYPE_SET_INT_VAR:
			var k := _get_first_named_key(_int_var_name_db, "1")
			cmd["var_key"] = k
			cmd["other_var_key"] = k
		MapEventCommand.TYPE_SET_FLOAT_VAR:
			var k := _get_first_named_key(_float_var_name_db, "1")
			cmd["var_key"] = k
			cmd["other_var_key"] = k
		MapEventCommand.TYPE_SET_STRING_VAR:
			var k := _get_first_named_key(_string_var_name_db, "1")
			cmd["var_key"] = k
			cmd["other_var_key"] = k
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
	var list := _get_current_list()
	if _selected_idx < 0 or _selected_idx >= list.size():
		return
	var next_idx := _selected_idx + delta
	if next_idx < 0 or next_idx >= list.size():
		return
	var item = list[_selected_idx]
	list.remove_at(_selected_idx)
	list.insert(next_idx, item)
	_selected_idx = next_idx
	_mark_changed()
	_refresh_all()


func _on_dup_command() -> void:
	var list := _get_current_list()
	if _selected_idx < 0 or _selected_idx >= list.size():
		return
	var copy = list[_selected_idx].duplicate(true)
	list.insert(_selected_idx + 1, copy)
	_selected_idx += 1
	_mark_changed()
	_refresh_all()


func _on_del_command() -> void:
	var list := _get_current_list()
	if _selected_idx < 0 or _selected_idx >= list.size():
		return
	list.remove_at(_selected_idx)
	_selected_idx = mini(_selected_idx, list.size() - 1)
	_mark_changed()
	_refresh_all()


func _rebuild_detail() -> void:
	if _detail_box == null:
		return
	_is_rebuilding = true
	for child in _detail_box.get_children():
		child.queue_free()

	var list := _get_current_list()
	if _selected_idx < 0 or _selected_idx >= list.size():
		var hint := Label.new()
		hint.text = "左の一覧からコマンドを選択するか、下部の「+ 追加」で新しいイベントコマンドを追加してください。"
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_detail_box.add_child(hint)
		_is_rebuilding = false
		return

	var cmd: Dictionary = list[_selected_idx]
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
		MapEventCommand.TYPE_SCROLL_TEXT:
			_build_scroll_text_detail(cmd)
		MapEventCommand.TYPE_TRANSFER_PLAYER:
			_build_transfer_player_detail(cmd)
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
		MapEventCommand.TYPE_CONDITIONAL_BRANCH:
			_build_conditional_branch_detail(cmd)
		MapEventCommand.TYPE_CALL_COMMON_EVENT:
			_build_call_common_event_detail(cmd)
		MapEventCommand.TYPE_COMMENT:
			_build_comment_detail(cmd)
		MapEventCommand.TYPE_CHANGE_FORMATION_ACCESS:
			_build_access_permission_detail(cmd, "メニュー画面でのパーティ並び替えを許可または禁止します。")
		MapEventCommand.TYPE_CHANGE_MAP_NAME_DISPLAY:
			_build_toggle_flag_detail(cmd, "ON（表示）", "OFF（非表示）", "マップ遷移時などのマップ名表示のON/OFFを切り替えます。", true)
		MapEventCommand.TYPE_CHANGE_TRANSPARENCY:
			_build_toggle_flag_detail(cmd, "透明にする (ON)", "通常に戻す (OFF)", "プレイヤーキャラクターの透明状態を切り替えます。", false)
		MapEventCommand.TYPE_CHANGE_FOLLOWERS:
			_build_toggle_flag_detail(cmd, "ON（表示）", "OFF（非表示）", "隊列歩行（パーティ追従表示）のON/OFFを切り替えます。", true)
		MapEventCommand.TYPE_ERASE_EVENT:
			var erl := Label.new()
			erl.text = "このイベントを一時的に消去（非表示・当たり判定無効）し、以降のコマンド実行を終了します。\nマップを移動したりロードしたりすると元の状態に戻ります。"
			erl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_detail_box.add_child(erl)
		MapEventCommand.TYPE_OPEN_SAVE:
			var sl := Label.new()
			sl.text = "セーブ / ロード画面を直接開きます。\n画面を閉じると次のコマンドへ進みます。"
			sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_detail_box.add_child(sl)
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
	_add_labeled_option("ウィンドウ種別:", win_opts, str(int(cmd.get("window_style", 0))), func(val: String) -> void:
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
	var fade_opts: Array = []
	for f in MapEventCommand.TRANSFER_FADE_OPTIONS:
		fade_opts.append({ "id": str(f["id"]), "label": str(f["label"]) })
	_add_labeled_option("暗転・切り替え演出:", fade_opts, str(int(cmd.get("fade_type", 0))), func(val: String) -> void:
		cmd["fade_type"] = int(val)
	)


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
	post_btn.text = "スタッフロール終了後の挿入イベントを編集... (%d件)" % post_cmds.size()
	post_btn.custom_minimum_size = Vector2(0, 38)
	post_btn.pressed.connect(func() -> void:
		_enter_sub_list("スタッフロール後の挿入イベント", post_cmds)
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


func _build_change_equip_detail(cmd: Dictionary) -> void:
	_add_labeled_option("対象の味方:", _build_ally_options(true), str(cmd.get("actor_id", "")), func(val: String) -> void:
		cmd["actor_id"] = val
	)
	_add_labeled_line("スロットID (空=装備データの既定スロット):", str(cmd.get("slot_id", "")), func(t: String) -> void:
		cmd["slot_id"] = t.strip_edges()
	, "例: weapon / armor / accessory")
	var eq_opts: Array = [{ "id": "", "label": "（装備を外す）" }]
	for eq_row in _build_equipment_options():
		eq_opts.append(eq_row)
	_add_labeled_option("変更後の装備:", eq_opts, str(cmd.get("equipment_id", "")), func(val: String) -> void:
		cmd["equipment_id"] = val
	)
	var note := Label.new()
	note.text = "所持数・装備条件・固定スロットをチェックしたうえで差し替え、外れた旧装備はインベントリへ返却します。"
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
	_add_labeled_option("行動者の陣営:", [
		{ "id": "ally", "label": "味方" },
		{ "id": "enemy", "label": "敵" },
	], str(cmd.get("actor_team", "enemy")), func(val: String) -> void:
		cmd["actor_team"] = val
	)
	_add_labeled_spin("行動者番号 (1〜10):", float(clampi(int(cmd.get("actor_index", 1)), 1, 10)), 1.0, 10.0, 1.0, func(v: float) -> void:
		cmd["actor_index"] = clampi(int(v), 1, 10)
	)
	var sk_opts: Array = [{ "id": "", "label": "通常攻撃" }]
	if _skill_db != null:
		for sk: SkillData in _skill_db.skills:
			if sk != null and sk.action_type != SkillData.ACTION_TYPE_PASSIVE and not sk.skill_id.strip_edges().is_empty():
				sk_opts.append({ "id": sk.skill_id, "label": "%s (%s)" % [sk.display_name, sk.skill_id] })
	_add_labeled_option("実行する行動:", sk_opts, str(cmd.get("skill_id", "")), func(val: String) -> void:
		cmd["skill_id"] = val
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
	note.text = "通常の行動順・ATBゲージを消費せず、最優先で行動順キューへ割り込み実行します。"
	note.modulate = Color(0.80, 0.88, 0.96)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


func _build_set_escape_location_detail(cmd: Dictionary) -> void:
	var opts: Array[Dictionary] = [{ "id": "", "label": "なし（未設定）" }]
	if _location_db != null:
		for loc: LocationData in _location_db.entries:
			if loc != null and not loc.location_id.strip_edges().is_empty():
				opts.append({ "id": loc.location_id, "label": "%s (%s)" % [loc.display_name, loc.location_id] })
	_add_labeled_option("エスケープ位置:", opts, str(cmd.get("location_id", "")), func(val: String) -> void:
		cmd["location_id"] = val
	)
	var note := Label.new()
	note.text = "位置設定DBからエスケープスキルの戻り先を選択します（「なし」で未設定に戻します）。"
	note.modulate = Color(0.80, 0.88, 0.96)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(note)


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


func _build_change_difficulty_detail(cmd: Dictionary) -> void:
	var opts: Array = [{ "id": "", "label": "デフォルト（無補正 / 未設定）" }]
	if _battle_difficulty_db != null:
		for entry in _battle_difficulty_db.difficulties:
			var d := entry as BattleDifficultyData
			if d != null and not d.difficulty_id.is_empty():
				opts.append({
					"id": d.difficulty_id,
					"label": "%s (%s)" % [d.display_name, d.difficulty_id],
				})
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

	var cancel_opts: Array = [{ "id": "-1", "label": "キャンセル不可" }]
	for i in range(choices.size()):
		cancel_opts.append({ "id": str(i), "label": "選択肢 %d 扱い" % (i + 1) })
	_add_labeled_option("Escキャンセル時:", cancel_opts, str(int(cmd.get("cancel_type", -1))), func(val: String) -> void:
		cmd["cancel_type"] = int(val)
	)

	var hdr := Label.new()
	hdr.text = "選択肢一覧（各選択肢の分岐コマンドを個別に編集できます）:"
	hdr.add_theme_color_override("font_color", Color(0.68, 0.88, 1.0))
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
		sub_btn.text = "中身編集 (%d件) →" % (ch["commands"] as Array).size()
		var idx := i
		sub_btn.pressed.connect(func() -> void:
			_enter_sub_list("選択肢「%s」" % str(ch_ref.get("label", str(idx + 1))), ch_ref["commands"])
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
	var troop_opts: Array = [{ "id": "", "label": "（敵グループを使わず下の個別敵リストを使用）" }]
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
	for pair in [
		{ "key": "win_commands", "label": "勝利時のイベント処理" },
		{ "key": "escape_commands", "label": "逃走時のイベント処理" },
		{ "key": "lose_commands", "label": "敗北続行時のイベント処理" },
	]:
		var k := str(pair["key"])
		if not cmd.has(k) or typeof(cmd[k]) != TYPE_ARRAY:
			cmd[k] = []
		var b := Button.new()
		b.text = "%sを編集 (%d件) →" % [str(pair["label"]), (cmd[k] as Array).size()]
		b.pressed.connect(func() -> void:
			_enter_sub_list(str(pair["label"]), cmd[k])
		)
		_detail_box.add_child(b)


func _build_shop_detail(cmd: Dictionary) -> void:
	_add_labeled_line("ショップ名:", str(cmd.get("shop_name", "道具・武具屋")), func(t: String) -> void:
		cmd["shop_name"] = t
	)

	var po_check := CheckBox.new()
	po_check.text = "購入専用モード（売却タブを無効にする）"
	po_check.button_pressed = bool(cmd.get("purchase_only", false))
	po_check.toggled.connect(func(p: bool) -> void:
		if _is_rebuilding:
			return
		cmd["purchase_only"] = p
		_mark_changed()
		_refresh_list()
	)
	_detail_box.add_child(po_check)

	if not cmd.has("goods") or typeof(cmd["goods"]) != TYPE_ARRAY:
		cmd["goods"] = []
	var goods: Array = cmd["goods"]

	var ghdr := Label.new()
	ghdr.text = "陳列商品リスト（空の場合はDBの全アイテム＆全装備を標準価格で販売）:"
	ghdr.add_theme_color_override("font_color", Color(0.68, 0.88, 1.0))
	ghdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(ghdr)

	for i in range(goods.size()):
		if typeof(goods[i]) != TYPE_DICTIONARY:
			continue
		var g: Dictionary = goods[i]
		var grow := HBoxContainer.new()
		grow.add_theme_constant_override("separation", 6)
		_detail_box.add_child(grow)

		var kind_lbl := "[装備]" if str(g.get("kind", "item")) == "equipment" else "[道具]"
		var glbl := Label.new()
		glbl.text = "%s %s" % [kind_lbl, str(g.get("id", ""))]
		glbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grow.add_child(glbl)

		var cust_chk := CheckBox.new()
		cust_chk.text = "個別価格"
		cust_chk.button_pressed = bool(g.get("use_custom_price", false))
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
		pspin.value = int(g.get("price", 100))
		pspin.editable = bool(g.get("use_custom_price", false))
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
				catalog.append({ "kind": "item", "id": sk.skill_id, "price": sk.price, "label": "[道具] %s (%dG)" % [sk.display_name, sk.price] })
	if _equipment_db != null:
		for eq: EquipmentData in _equipment_db.equipments:
			if eq != null:
				catalog.append({ "kind": "equipment", "id": eq.equipment_id, "price": eq.price, "label": "[装備] %s (%dG)" % [eq.display_name, eq.price] })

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
	], op, func(val: String) -> void:
		cmd["operation"] = val
		_rebuild_detail()
	)

	if op == "add":
		var init_check := CheckBox.new()
		init_check.text = "加入時にステータス・レベル・装備を初期状態へリセットする"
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
		note.text = "※パーティ人数がシステムDBの「パーティメンバー最大数」に達している場合は加入しません。"
		note.modulate = Color(0.75, 0.88, 0.98)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_detail_box.add_child(note)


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
	_add_labeled_option("演算:", [
		{ "id": "set", "label": "代入 (=)" },
		{ "id": "add", "label": "加算 (+)" },
		{ "id": "sub", "label": "減算 (-)" },
		{ "id": "mul", "label": "乗算 (*)" },
		{ "id": "div", "label": "除算 (/)" },
		{ "id": "mod", "label": "剰余 (%)" },
	], str(cmd.get("operation", "set")), func(val: String) -> void:
		cmd["operation"] = val
	)
	var otype := str(cmd.get("operand_type", "const"))
	_add_labeled_option("オペランド種別:", [
		{ "id": "const", "label": "定数 (整数)" },
		{ "id": "int_var", "label": "別の通常変数 (DB参照)" },
		{ "id": "random", "label": "乱数 (最小〜最大)" },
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
	else:
		_add_labeled_line("定数値 (±999999999999):", str(int(cmd.get("const_value", 0))), func(t: String) -> void:
			cmd["const_value"] = MapRuntimeSession.clamp_int_var(int(t))
		)


func _build_set_float_var_detail(cmd: Dictionary) -> void:
	_add_named_db_key_option("小数点変数 (小数点変数名DB):", _float_var_name_db, "小数点変数名DB", str(cmd.get("var_key", "1")), func(val: String) -> void:
		cmd["var_key"] = val
	)
	_add_labeled_option("演算:", [
		{ "id": "set", "label": "代入 (=)" },
		{ "id": "add", "label": "加算 (+)" },
		{ "id": "sub", "label": "減算 (-)" },
		{ "id": "mul", "label": "乗算 (*)" },
		{ "id": "div", "label": "除算 (/)" },
	], str(cmd.get("operation", "set")), func(val: String) -> void:
		cmd["operation"] = val
	)
	var otype := str(cmd.get("operand_type", "const"))
	_add_labeled_option("オペランド種別:", [
		{ "id": "const", "label": "定数 (小数)" },
		{ "id": "float_var", "label": "別の小数点変数 (DB参照)" },
		{ "id": "int_var", "label": "通常変数 (DB参照)" },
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
	else:
		_add_labeled_line("定数値 (±999999999999):", str(float(cmd.get("const_value", 0.0))), func(t: String) -> void:
			cmd["const_value"] = MapRuntimeSession.clamp_float_var(float(t))
		)


func _build_set_string_var_detail(cmd: Dictionary) -> void:
	_add_named_db_key_option("文字列変数 (文字列変数名DB):", _string_var_name_db, "文字列変数名DB", str(cmd.get("var_key", "1")), func(val: String) -> void:
		cmd["var_key"] = val
	)
	var vop := str(cmd.get("operation", "set"))
	_add_labeled_option("操作:", [
		{ "id": "set", "label": "代入" },
		{ "id": "append", "label": "末尾に連結" },
		{ "id": "clear", "label": "空文字列にクリア" },
	], vop, func(val: String) -> void:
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
	_add_labeled_option("演算:", [
		{ "id": "set", "label": "代入 (=)" },
		{ "id": "add", "label": "加算 (+)" },
		{ "id": "sub", "label": "減算 (-)" },
		{ "id": "mul", "label": "乗算 (*)" },
		{ "id": "div", "label": "除算 (/)" },
		{ "id": "mod", "label": "剰余 (%)" },
	], str(cmd.get("operation", "set")), func(val: String) -> void:
		cmd["operation"] = val
	)
	var otype := str(cmd.get("operand_type", "const"))
	_add_labeled_option("オペランド種別:", [
		{ "id": "const", "label": "定数 (整数)" },
		{ "id": "int_var", "label": "通常変数 (DB参照)" },
		{ "id": "self_int_var", "label": "別のセルフ通常変数 (1〜5)" },
		{ "id": "random", "label": "乱数 (最小〜最大)" },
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
	else:
		_add_labeled_line("定数値 (±999999999999):", str(int(cmd.get("const_value", 0))), func(t: String) -> void:
			cmd["const_value"] = MapRuntimeSession.clamp_int_var(int(t))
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
			_add_labeled_option("比較方法:", MapEventCommand.COMPARE_OPS, str(cmd.get("op", ">=")), func(val: String) -> void:
				cmd["op"] = val
			)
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
			_add_labeled_option("比較方法:", MapEventCommand.COMPARE_OPS, str(cmd.get("op", ">=")), func(val: String) -> void:
				cmd["op"] = val
			)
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
			_add_labeled_option("比較方法:", MapEventCommand.STRING_COMPARE_OPS, str(cmd.get("op", "==")), func(val: String) -> void:
				cmd["op"] = val
			)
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
			_add_labeled_option("比較方法:", MapEventCommand.COMPARE_OPS, str(cmd.get("op", ">=")), func(val: String) -> void:
				cmd["op"] = val
			)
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
				if str(cmd.get("item_id", "")).is_empty():
					cmd["item_id"] = str(item_opts[0]["id"])
				_add_labeled_option("対象アイテム:", item_opts, str(cmd.get("item_id", "")), func(val: String) -> void:
					cmd["item_id"] = val
				)
			else:
				_add_labeled_line("対象アイテムID:", str(cmd.get("item_id", "")), func(t: String) -> void:
					cmd["item_id"] = t
				)
			_add_labeled_option("比較方法:", MapEventCommand.COMPARE_OPS, str(cmd.get("op", ">=")), func(val: String) -> void:
				cmd["op"] = val
			)
			_add_labeled_line("比較個数:", str(int(cmd.get("count_value", 1))), func(t: String) -> void:
				cmd["count_value"] = maxi(0, int(t))
			)

		"gold":
			_add_labeled_option("比較方法:", MapEventCommand.COMPARE_OPS, str(cmd.get("op", ">=")), func(val: String) -> void:
				cmd["op"] = val
			)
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
			_add_labeled_option("比較方法:", MapEventCommand.COMPARE_OPS, str(cmd.get("op", ">=")), func(val: String) -> void:
				cmd["op"] = val
			)
			_add_labeled_line("比較値:", str(cmd.get("stat_value", 1)), func(t: String) -> void:
				cmd["stat_value"] = float(t)
			)

	_detail_box.add_child(HSeparator.new())
	if not cmd.has("then_commands") or typeof(cmd["then_commands"]) != TYPE_ARRAY:
		cmd["then_commands"] = []
	if not cmd.has("else_commands") or typeof(cmd["else_commands"]) != TYPE_ARRAY:
		cmd["else_commands"] = []

	var then_btn := Button.new()
	then_btn.text = "条件を満たした時のコマンドを編集 (%d件) →" % (cmd["then_commands"] as Array).size()
	then_btn.custom_minimum_size = Vector2(0, 38)
	then_btn.pressed.connect(func() -> void:
		_enter_sub_list("条件成立時 (%s)" % MapEventCommand.format_condition_summary(cmd, _get_db_context()), cmd["then_commands"])
	)
	_detail_box.add_child(then_btn)

	var else_btn := Button.new()
	else_btn.text = "条件を満たさなかった時のコマンドを編集 (%d件) →" % (cmd["else_commands"] as Array).size()
	else_btn.custom_minimum_size = Vector2(0, 38)
	else_btn.pressed.connect(func() -> void:
		_enter_sub_list("条件不成立時 (%s)" % MapEventCommand.format_condition_summary(cmd, _get_db_context()), cmd["else_commands"])
	)
	_detail_box.add_child(else_btn)
