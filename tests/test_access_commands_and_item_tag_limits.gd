extends SceneTree

## マップイベントコマンド3項目（メニュー・セーブ・エンカウントの許可）と
## アイテム最大所持数タグ共有機能の単体テスト。

var _pass_count: int = 0
var _fail_count: int = 0


func _init() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	print("=== test_access_commands_and_item_tag_limits 開始 ===")
	_test_access_permission_commands()
	await _test_access_permission_editor_ui()
	_test_item_possession_tag_sharing()
	_test_item_possession_tag_persistence()
	await _test_database_editor_tag_ui()
	print("=== 完了: PASS=%d / FAIL=%d ===" % [_pass_count, _fail_count])
	quit(0 if _fail_count == 0 else 1)


func _assert_true(cond: bool, msg: String) -> void:
	if cond:
		_pass_count += 1
		print("  [PASS] ", msg)
	else:
		_fail_count += 1
		printerr("  [FAIL] ", msg)


func _assert_eq_int(actual: int, expected: int, msg: String) -> void:
	_assert_true(actual == expected, "%s (actual=%d, expected=%d)" % [msg, actual, expected])


func _assert_eq_str(actual: String, expected: String, msg: String) -> void:
	_assert_true(actual == expected, "%s (actual='%s', expected='%s')" % [msg, actual, expected])


func _test_access_permission_commands() -> void:
	print("--- 1. イベントコマンド（メニュー/セーブ/エンカウントの許可） ---")
	var found_menu := false
	var found_save := false
	var found_enc := false
	for item: Dictionary in MapEventCommand.COMMAND_TYPE_LIST:
		var t := str(item.get("type", ""))
		var lbl := str(item.get("label", ""))
		if t == MapEventCommand.TYPE_CHANGE_MENU_ACCESS and lbl == "メニューの許可":
			found_menu = true
		elif t == MapEventCommand.TYPE_CHANGE_SAVE_ACCESS and lbl == "セーブの許可":
			found_save = true
		elif t == MapEventCommand.TYPE_CHANGE_ENCOUNTER_ACCESS and lbl == "エンカウントの許可":
			found_enc = true
	_assert_true(found_menu, "COMMAND_TYPE_LIST に「メニューの許可」が存在する")
	_assert_true(found_save, "COMMAND_TYPE_LIST に「セーブの許可」が存在する")
	_assert_true(found_enc, "COMMAND_TYPE_LIST に「エンカウントの許可」が存在する")

	var cmd_menu := MapEventCommand.create_default(MapEventCommand.TYPE_CHANGE_MENU_ACCESS)
	var cmd_save := MapEventCommand.create_default(MapEventCommand.TYPE_CHANGE_SAVE_ACCESS)
	var cmd_enc := MapEventCommand.create_default(MapEventCommand.TYPE_CHANGE_ENCOUNTER_ACCESS)
	_assert_true(bool(cmd_menu.get("enabled", false)), "メニューの許可 デフォルトは許可(true)")
	_assert_true(bool(cmd_save.get("enabled", false)), "セーブの許可 デフォルトは許可(true)")
	_assert_true(bool(cmd_enc.get("enabled", false)), "エンカウントの許可 デフォルトは許可(true)")

	_assert_eq_str(MapEventCommand.format_summary(cmd_menu), "◆メニューの許可: 許可", "要約表示(メニュー許可)")
	_assert_eq_str(MapEventCommand.format_summary(cmd_save), "◆セーブの許可: 許可", "要約表示(セーブ許可)")
	_assert_eq_str(MapEventCommand.format_summary(cmd_enc), "◆エンカウントの許可: 許可", "要約表示(エンカウント許可)")

	var session := MapRuntimeSession.new()
	cmd_menu["enabled"] = false
	MapEventCommand.apply_state_command(cmd_menu, session)
	_assert_true(session.menu_disabled, "メニュー禁止を適用すると menu_disabled == true")
	_assert_eq_str(MapEventCommand.format_summary(cmd_menu), "◆メニューの許可: 禁止", "要約表示(メニュー禁止)")
	cmd_menu["enabled"] = true
	MapEventCommand.apply_state_command(cmd_menu, session)
	_assert_true(not session.menu_disabled, "メニュー許可を適用すると menu_disabled == false")

	cmd_save["enabled"] = false
	MapEventCommand.apply_state_command(cmd_save, session)
	_assert_true(session.save_disabled, "セーブ禁止を適用すると save_disabled == true")
	cmd_save["enabled"] = true
	MapEventCommand.apply_state_command(cmd_save, session)
	_assert_true(not session.save_disabled, "セーブ許可を適用すると save_disabled == false")

	cmd_enc["enabled"] = false
	MapEventCommand.apply_state_command(cmd_enc, session)
	_assert_true(session.encounter_disabled, "エンカウント禁止を適用すると encounter_disabled == true")
	cmd_enc["enabled"] = true
	MapEventCommand.apply_state_command(cmd_enc, session)
	_assert_true(not session.encounter_disabled, "エンカウント許可を適用すると encounter_disabled == false")

	# 「システム禁止フラグ操作」(system_restrict) が完全に削除されていること
	var found_restrict := false
	for item: Dictionary in MapEventCommand.COMMAND_TYPE_LIST:
		if str(item.get("type", "")) == "system_restrict":
			found_restrict = true
	_assert_true(not found_restrict, "COMMAND_TYPE_LIST から system_restrict が完全削除されている")

	# イベントコマンド一覧の並び順（全149件）の完全一致検証
	var expected_cmd_order: Array[String] = [
		MapEventCommand.TYPE_SHOW_TEXT,
		MapEventCommand.TYPE_SHOW_CHOICES,
		MapEventCommand.TYPE_INPUT_NUMBER,
		MapEventCommand.TYPE_SELECT_ITEM,
		MapEventCommand.TYPE_SCROLL_TEXT,
		MapEventCommand.TYPE_QUICK_NOTICE,
		MapEventCommand.TYPE_SET_FLAG,
		MapEventCommand.TYPE_SET_INT_VAR,
		MapEventCommand.TYPE_SET_FLOAT_VAR,
		MapEventCommand.TYPE_SET_STRING_VAR,
		MapEventCommand.TYPE_SET_SELF_FLAG,
		MapEventCommand.TYPE_SET_SELF_INT_VAR,
		MapEventCommand.TYPE_SET_INT_VAR_PLUS,
		MapEventCommand.TYPE_SET_FLOAT_VAR_PLUS,
		MapEventCommand.TYPE_SET_STRING_VAR_PLUS,
		MapEventCommand.TYPE_CONTROL_TIMER,
		MapEventCommand.TYPE_CONDITIONAL_BRANCH,
		MapEventCommand.TYPE_LOOP,
		MapEventCommand.TYPE_BREAK_LOOP,
		MapEventCommand.TYPE_EXIT_EVENT,
		MapEventCommand.TYPE_CALL_COMMON_EVENT,
		MapEventCommand.TYPE_LABEL,
		MapEventCommand.TYPE_JUMP_TO_LABEL,
		MapEventCommand.TYPE_COMMENT,
		MapEventCommand.TYPE_CHANGE_GOLD,
		MapEventCommand.TYPE_CHANGE_ITEM,
		MapEventCommand.TYPE_GRANT_RANDOM_ITEM,
		MapEventCommand.TYPE_CHANGE_EQUIPMENT,
		MapEventCommand.TYPE_GRANT_FORGED_EQUIP,
		MapEventCommand.TYPE_STASH_INVENTORY,
		MapEventCommand.TYPE_RESTORE_INVENTORY,
		MapEventCommand.TYPE_REGISTER_ENEMY_ENCYCLOPEDIA,
		MapEventCommand.TYPE_REGISTER_ITEM_ENCYCLOPEDIA,
		MapEventCommand.TYPE_CHANGE_PARTY,
		MapEventCommand.TYPE_SET_ALLY_LEVEL_CAP,
		MapEventCommand.TYPE_SET_ENEMY_LEVEL_CAP,
		MapEventCommand.TYPE_CHANGE_HP,
		MapEventCommand.TYPE_CHANGE_MP,
		MapEventCommand.TYPE_CHANGE_TP,
		MapEventCommand.TYPE_CHANGE_STATUS,
		MapEventCommand.TYPE_FULL_RECOVER,
		MapEventCommand.TYPE_CHANGE_EXP,
		MapEventCommand.TYPE_CHANGE_LEVEL,
		MapEventCommand.TYPE_CHANGE_STAT,
		MapEventCommand.TYPE_CHANGE_MASTERY,
		MapEventCommand.TYPE_CHANGE_SKILL,
		MapEventCommand.TYPE_SET_SKILL_SLOT,
		MapEventCommand.TYPE_CHANGE_ACTOR_EQUIP_LOCK,
		MapEventCommand.TYPE_CHANGE_EQUIP,
		MapEventCommand.TYPE_CHANGE_NAME,
		MapEventCommand.TYPE_CHANGE_ACTOR_FORMATION_LOCK,
		MapEventCommand.TYPE_SET_JOB_UNLOCK_FLAG,
		MapEventCommand.TYPE_CHANGE_JOB,
		MapEventCommand.TYPE_CHANGE_JOB_LEVEL,
		MapEventCommand.TYPE_LOCK_JOB_TAG,
		MapEventCommand.TYPE_CHANGE_TITLE,
		MapEventCommand.TYPE_TRANSFER_PLAYER,
		MapEventCommand.TYPE_SET_VEHICLE_LOCATION,
		MapEventCommand.TYPE_SET_EVENT_LOCATION,
		MapEventCommand.TYPE_SCROLL_MAP,
		MapEventCommand.TYPE_SET_MOVE_ROUTE,
		MapEventCommand.TYPE_VEHICLE_BOARDING,
		MapEventCommand.TYPE_CHANGE_TRANSPARENCY,
		MapEventCommand.TYPE_CHANGE_FOLLOWERS,
		MapEventCommand.TYPE_GATHER_FOLLOWERS,
		MapEventCommand.TYPE_SHOW_ANIMATION,
		MapEventCommand.TYPE_MAP_LIGHT,
		MapEventCommand.TYPE_ERASE_EVENT,
		MapEventCommand.TYPE_FADEOUT_SCREEN,
		MapEventCommand.TYPE_FADEIN_SCREEN,
		MapEventCommand.TYPE_TINT_SCREEN,
		MapEventCommand.TYPE_FLASH_SCREEN,
		MapEventCommand.TYPE_SHAKE_SCREEN,
		MapEventCommand.TYPE_WAIT,
		MapEventCommand.TYPE_SHOW_PICTURE,
		MapEventCommand.TYPE_MOVE_PICTURE,
		MapEventCommand.TYPE_ROTATE_PICTURE,
		MapEventCommand.TYPE_TINT_PICTURE,
		MapEventCommand.TYPE_ENABLE_PICTURE_MASK,
		MapEventCommand.TYPE_ERASE_PICTURE,
		MapEventCommand.TYPE_SHOW_MASK,
		MapEventCommand.TYPE_CLEAR_MASK,
		MapEventCommand.TYPE_SET_WEATHER,
		MapEventCommand.TYPE_RECOLLECTION_EFFECT,
		MapEventCommand.TYPE_LETTERBOX_EFFECT,
		MapEventCommand.TYPE_PLAY_BGM,
		MapEventCommand.TYPE_PLAY_MAP_BGM,
		MapEventCommand.TYPE_FADEOUT_BGM,
		MapEventCommand.TYPE_SAVE_BGM,
		MapEventCommand.TYPE_REPLAY_BGM,
		MapEventCommand.TYPE_PLAY_BGS,
		MapEventCommand.TYPE_FADEOUT_BGS,
		MapEventCommand.TYPE_PLAY_ME,
		MapEventCommand.TYPE_PLAY_SE,
		MapEventCommand.TYPE_STOP_SE,
		MapEventCommand.TYPE_BATTLE,
		MapEventCommand.TYPE_SHOP,
		MapEventCommand.TYPE_NAME_INPUT,
		MapEventCommand.TYPE_SELECT_DIFFICULTY,
		MapEventCommand.TYPE_OPEN_MENU,
		MapEventCommand.TYPE_OPEN_SAVE,
		MapEventCommand.TYPE_EXECUTE_PARTY_FORMATION,
		MapEventCommand.TYPE_OPEN_JOB_SCREEN,
		MapEventCommand.TYPE_EXECUTE_TELEPORT,
		MapEventCommand.TYPE_EXECUTE_ENEMY_ENCYCLOPEDIA,
		MapEventCommand.TYPE_EXECUTE_ITEM_ENCYCLOPEDIA,
		MapEventCommand.TYPE_BANK,
		MapEventCommand.TYPE_ITEM_STORAGE,
		MapEventCommand.TYPE_FORGED_RECYCLE,
		MapEventCommand.TYPE_FORGED_REFORGE,
		MapEventCommand.TYPE_FORGED_SALVAGE,
		MapEventCommand.TYPE_STAFF_ROLL,
		MapEventCommand.TYPE_NG_PLUS_RESET,
		MapEventCommand.TYPE_NG_PLUS_ITEM_CARRYOVER,
		MapEventCommand.TYPE_GAME_OVER,
		MapEventCommand.TYPE_RETURN_TO_TITLE,
		MapEventCommand.TYPE_AUTO_SAVE,
		MapEventCommand.TYPE_OPERATE_SAVE_DATA,
		MapEventCommand.TYPE_CHANGE_BATTLE_BGM,
		MapEventCommand.TYPE_CHANGE_VICTORY_ME,
		MapEventCommand.TYPE_CHANGE_VICTORY_BGM,
		MapEventCommand.TYPE_CHANGE_SAVE_ACCESS,
		MapEventCommand.TYPE_CHANGE_MENU_ACCESS,
		MapEventCommand.TYPE_CHANGE_TELEPORT_ACCESS,
		MapEventCommand.TYPE_CHANGE_ESCAPE_ACCESS,
		MapEventCommand.TYPE_SET_ESCAPE_LOCATION,
		MapEventCommand.TYPE_CHANGE_ENCOUNTER_ACCESS,
		MapEventCommand.TYPE_CHANGE_DIFFICULTY,
		MapEventCommand.TYPE_CHANGE_FORMATION_ACCESS,
		MapEventCommand.TYPE_CHANGE_WINDOW_SKIN,
		MapEventCommand.TYPE_CHANGE_ACTOR_GRAPHIC,
		MapEventCommand.TYPE_CHANGE_VEHICLE_GRAPHIC,
		MapEventCommand.TYPE_CHANGE_MAP_NAME_DISPLAY,
		MapEventCommand.TYPE_CHANGE_TILESET,
		MapEventCommand.TYPE_CHANGE_BATTLE_BACKGROUND,
		MapEventCommand.TYPE_CHANGE_PANORAMA,
		MapEventCommand.TYPE_CHANGE_FOG,
		MapEventCommand.TYPE_GET_LOCATION_INFO,
		MapEventCommand.TYPE_BATTLE_CHANGE_HP,
		MapEventCommand.TYPE_BATTLE_CHANGE_MP,
		MapEventCommand.TYPE_BATTLE_CHANGE_TP,
		MapEventCommand.TYPE_BATTLE_CHANGE_STATUS,
		MapEventCommand.TYPE_BATTLE_CHANGE_FIELD,
		MapEventCommand.TYPE_BATTLE_FULL_RECOVER,
		MapEventCommand.TYPE_BATTLE_ENEMY_APPEAR,
		MapEventCommand.TYPE_BATTLE_ENEMY_TRANSFORM,
		MapEventCommand.TYPE_BATTLE_SHOW_ANIMATION,
		MapEventCommand.TYPE_BATTLE_FORCE_ACTION,
		MapEventCommand.TYPE_BATTLE_ABORT,
	]
	var actual_cmd_order: Array[String] = []
	for item: Dictionary in MapEventCommand.COMMAND_TYPE_LIST:
		actual_cmd_order.append(str(item.get("type", "")))
	_assert_eq_int(actual_cmd_order.size(), 149, "COMMAND_TYPE_LIST の総数は149件")
	_assert_true(actual_cmd_order == expected_cmd_order, "COMMAND_TYPE_LIST の並び順が指定149件と完全一致")

	# イベントのメモ（message）はコマンド空時でもゲーム中にメッセージ表示されないこと
	var runner := MapEventRunner.new()
	root.add_child(runner)
	var msg_emitted := [false]
	runner.message_requested.connect(func(_sp: String, _body: String, _opts: Dictionary) -> void:
		msg_emitted[0] = true
	)
	var memo_ev := MapEventData.new()
	memo_ev.event_id = "ev_memo_test"
	memo_ev.event_name = "メモテスト"
	memo_ev.message = "開発者向けメモ：ここにはテスト用イベントを置く"
	memo_ev.commands = []
	memo_ev.ensure_pages_initialized()
	runner.run_event_page(memo_ev, memo_ev.pages[0], session, "test_map")
	_assert_true(not msg_emitted[0], "イベントのメモはコマンド空時でもゲーム中にメッセージ表示されない")
	runner.queue_free()


func _test_access_permission_editor_ui() -> void:
	print("--- 2. イベントコマンドエディタUI ---")
	var editor_script := load("res://editor/scripts/map_event_command_editor.gd") as Script
	var ed = editor_script.new()
	root.add_child(ed)
	await process_frame
	for cmd_type: String in [
		MapEventCommand.TYPE_CHANGE_MENU_ACCESS,
		MapEventCommand.TYPE_CHANGE_SAVE_ACCESS,
		MapEventCommand.TYPE_CHANGE_ENCOUNTER_ACCESS,
	]:
		var cmd := MapEventCommand.create_default(cmd_type)
		var cmds: Array = [cmd]
		ed.open_for_command_list("テスト", cmds, true)
		ed._selected_idx = 0
		ed._rebuild_detail()
		await process_frame
		var opt := _find_first_option_button(ed._detail_box)
		_assert_true(opt != null, "%s に OptionButton がある" % cmd_type)
		if opt != null:
			_assert_eq_int(opt.item_count, 2, "%s の選択肢数は2（禁止 / 許可）" % cmd_type)
			_assert_eq_str(opt.get_item_text(0), "禁止", "%s の1番目は禁止" % cmd_type)
			_assert_eq_str(opt.get_item_text(1), "許可（デフォルト）", "%s の2番目は許可（デフォルト）" % cmd_type)
			_assert_eq_int(opt.selected, 1, "%s の初期選択は許可（デフォルト）" % cmd_type)
	ed.queue_free()
	await process_frame

	# マップエディタ「イベントのメモ」名称・末尾配置検証
	var map_ed_ps := load("res://editor/scenes/map_editor_scene.tscn") as PackedScene
	_assert_true(map_ed_ps != null, "map_editor_scene.tscn ロード成功")
	if map_ed_ps != null:
		var map_ed := map_ed_ps.instantiate()
		root.add_child(map_ed)
		await process_frame
		var entity_vbox: VBoxContainer = map_ed.ev_msg_edit.get_parent() as VBoxContainer
		var ev_msg_lbl := entity_vbox.get_node_or_null("EvMsgLbl") as Label
		_assert_true(ev_msg_lbl != null and ev_msg_lbl.text == "イベントのメモ:", "マップエディタのラベルが「イベントのメモ:」に変更されている")
		var cmd_btn_idx: int = map_ed._ev_edit_commands_btn.get_index()
		var lbl_idx: int = ev_msg_lbl.get_index() if ev_msg_lbl != null else -1
		var edit_idx: int = map_ed.ev_msg_edit.get_index()
		_assert_true(lbl_idx > cmd_btn_idx and edit_idx == lbl_idx + 1, "「イベントのメモ」が「イベントコマンドを編集」の下（末尾）に配置されている")
		map_ed.queue_free()
		await process_frame


func _test_item_possession_tag_sharing() -> void:
	print("--- 3. アイテム最大所持数タグ共有ロジック ---")
	var session := MapRuntimeSession.new()
	var sys_db := GameSystemDatabase.new()
	sys_db.max_possession_count = 99
	var tag_entry := ItemPossessionTagLimitEntry.new()
	tag_entry.tag_name = "shared_tag"
	tag_entry.max_count = 10
	var unlimited_entry := ItemPossessionTagLimitEntry.new()
	unlimited_entry.tag_name = "unlimited_tag"
	unlimited_entry.max_count = 0
	var tag_list: Array[ItemPossessionTagLimitEntry] = [tag_entry, unlimited_entry]
	sys_db.item_possession_tag_limits = tag_list
	session.system_db = sys_db

	# アイテム A, B, C, D（A, C, D が shared_tag、B がタグなし）
	var sk_db := SkillDatabase.new()
	var item_a := SkillData.new()
	item_a.skill_id = "item_a"
	item_a.display_name = "アイテムA"
	item_a.action_type = BattleAction.ACTION_TYPE_ITEM
	item_a.max_possession_tag = "shared_tag"

	var item_b := SkillData.new()
	item_b.skill_id = "item_b"
	item_b.display_name = "アイテムB"
	item_b.action_type = BattleAction.ACTION_TYPE_ITEM
	item_b.max_possession_tag = ""

	var item_c := SkillData.new()
	item_c.skill_id = "item_c"
	item_c.display_name = "アイテムC"
	item_c.action_type = BattleAction.ACTION_TYPE_ITEM
	item_c.max_possession_tag = "shared_tag"

	var item_u := SkillData.new()
	item_u.skill_id = "item_u"
	item_u.display_name = "無制限アイテム"
	item_u.action_type = BattleAction.ACTION_TYPE_ITEM
	item_u.max_possession_tag = "unlimited_tag"

	var skills: Array[SkillData] = [item_a, item_b, item_c, item_u]
	sk_db.skills = skills
	session.skill_db = sk_db

	# 装備 D も同じ shared_tag を持つ（アイテムと装備をまたいだ共有も検証）
	var eq_db := EquipmentDatabase.new()
	var eq_d := EquipmentData.new()
	eq_d.equipment_id = "equip_d"
	eq_d.display_name = "装備D"
	eq_d.max_possession_tag = "shared_tag"
	var eqs: Array[EquipmentData] = [eq_d]
	eq_db.equipments = eqs
	session.equipment_db = eq_db

	# 仕様例: A=4, C=3（合計7） -> 残り空き枠 3
	session.add_item("item_a", 4)
	session.add_item("item_c", 3)
	_assert_eq_int(session.get_possession_tag_total_count("shared_tag"), 7, "A=4, C=3 の合計は 7")
	_assert_eq_int(session.get_possession_tag_remaining_capacity("shared_tag"), 3, "上限10に対して残枠 3")
	_assert_eq_int(session.get_item_addable_count("item_a"), 3, "A の追加可能数は 3")
	_assert_eq_int(session.get_item_addable_count("item_c"), 3, "C の追加可能数は 3")
	_assert_eq_int(session.get_equipment_addable_count("equip_d"), 3, "D(装備) の追加可能数は 3")
	_assert_eq_int(session.get_item_addable_count("item_b"), 99, "B(タグなし) は制限に影響されない")

	# D を 5 個追加しようとしても 3 個までしか増えない
	session.add_equipment("equip_d", 5)
	_assert_eq_int(session.get_equipment_count("equip_d"), 3, "D は残枠分の 3 個のみ追加される")
	_assert_eq_int(session.get_possession_tag_total_count("shared_tag"), 10, "合計は上限の 10")

	# 満杯時は A を追加できない
	session.add_item("item_a", 2)
	_assert_eq_int(session.get_item_count("item_a"), 4, "満杯時は A は増えない")

	# B はタグ制限なしなので問題なく追加できる
	session.add_item("item_b", 20)
	_assert_eq_int(session.get_item_count("item_b"), 20, "B はタグ満杯でも追加可能")

	# C を 2 個減らすと空き枠が 2 個になる
	session.add_item("item_c", -2)
	_assert_eq_int(session.get_possession_tag_total_count("shared_tag"), 8, "C を 2 個減らした後の合計は 8")
	_assert_eq_int(session.get_item_addable_count("item_a"), 2, "空き枠が 2 に回復")

	# ショップ購入でもタグ上限が守られる
	session.gold = 99999
	var buy_over := session.buy_goods("item", "item_a", 10, 3)
	_assert_true(not bool(buy_over.get("ok", true)), "タグ共有上限を超過する購入を拒否")
	var buy_ok := session.buy_goods("item", "item_a", 10, 2)
	_assert_true(bool(buy_ok.get("ok", false)), "タグ共有上限以内の購入は成功")
	_assert_eq_int(session.get_possession_tag_total_count("shared_tag"), 10, "購入後の合計は 10")

	# max_count = 0 のタグは制限なし
	_assert_eq_int(session.get_possession_tag_remaining_capacity("unlimited_tag"), -1, "max_count=0 のタグは制限なし(-1)")
	session.add_item("item_u", 50)
	_assert_eq_int(session.get_item_count("item_u"), 50, "max_count=0 のタグは個別/既定上限まで取得可能")


func _test_item_possession_tag_persistence() -> void:
	print("--- 4. リソース保存・再読み込み検証 ---")
	var tmp_sys := "user://__tmp_sys_tag_test.tres"
	var tmp_eq := "user://__tmp_eq_tag_test.tres"
	var tmp_sk := "user://__tmp_sk_tag_test.tres"

	var sys_db := GameSystemDatabase.new()
	var entry := ItemPossessionTagLimitEntry.new()
	entry.tag_name = "herb"
	entry.max_count = 12
	var list: Array[ItemPossessionTagLimitEntry] = [entry]
	sys_db.item_possession_tag_limits = list
	_assert_eq_int(ResourceSaver.save(sys_db, tmp_sys), OK, "GameSystemDatabase 保存成功")
	var loaded_sys := ResourceLoader.load(tmp_sys, "", ResourceLoader.CACHE_MODE_IGNORE) as GameSystemDatabase
	_assert_true(loaded_sys != null and loaded_sys.get_item_possession_tag_limit("herb") == 12, "再読み込み後もタグ上限(12)を保持")

	var eq := EquipmentData.new()
	eq.max_possession_tag = "herb"
	_assert_eq_int(ResourceSaver.save(eq, tmp_eq), OK, "EquipmentData 保存成功")
	var loaded_eq := ResourceLoader.load(tmp_eq, "", ResourceLoader.CACHE_MODE_IGNORE) as EquipmentData
	_assert_true(loaded_eq != null and loaded_eq.max_possession_tag == "herb", "再読み込み後も装備タグ('herb')を保持")

	var sk := SkillData.new()
	sk.max_possession_tag = "herb"
	_assert_eq_int(ResourceSaver.save(sk, tmp_sk), OK, "SkillData 保存成功")
	var loaded_sk := ResourceLoader.load(tmp_sk, "", ResourceLoader.CACHE_MODE_IGNORE) as SkillData
	_assert_true(loaded_sk != null and loaded_sk.max_possession_tag == "herb", "再読み込み後もアイテムタグ('herb')を保持")

	for p: String in [tmp_sys, tmp_eq, tmp_sk]:
		var abs_p := ProjectSettings.globalize_path(p)
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(abs_p)


func _test_database_editor_tag_ui() -> void:
	print("--- 5. DatabaseEditor UI確認 ---")
	var db_scene: PackedScene = load("res://editor/scenes/database_editor_scene.tscn")
	_assert_true(db_scene != null, "database_editor_scene.tscn ロード成功")
	var ed = db_scene.instantiate()
	root.add_child(ed)
	await process_frame
	await process_frame

	_assert_true(_find_label_recursive(ed._equipment_basic_box, "アイテム最大所持数タグ（空欄=共有なし）"), "装備DBに「アイテム最大所持数タグ」UIあり")
	_assert_true(_find_label_recursive(ed._system_detail_box, "■ アイテム所持数タグ設定（複数件設定可・同じタグのアイテム／装備で最大所持数を共有 / 0=制限なし）"), "システムDBに「アイテム所持数タグ設定」見出しあり")
	_assert_true(_find_button_recursive(ed._system_detail_box, "+ アイテム所持数タグ設定を追加") != null, "システムDBにタグ設定追加ボタンあり")

	var item_idx := -1
	var non_item_idx := -1
	for i in range(ed._skill_db.skills.size()):
		var sk_i = ed._skill_db.skills[i]
		if sk_i != null:
			if sk_i.action_type == 7 and item_idx < 0:
				item_idx = i
			elif sk_i.action_type != 7 and sk_i.action_type != 8 and non_item_idx < 0:
				non_item_idx = i
	if non_item_idx >= 0:
		ed._selected_skill_idx = non_item_idx
		ed._rebuild_skill_detail()
		await process_frame
		_assert_true(not _find_label_recursive(ed._skill_detail_box, "アイテム最大所持数タグ（空欄=共有なし）"), "非アイテムスキルには所持数タグを表示しない")
	if item_idx >= 0:
		ed._selected_skill_idx = item_idx
		ed._rebuild_skill_detail()
		await process_frame
		_assert_true(_find_label_recursive(ed._skill_detail_box, "アイテム最大所持数タグ（空欄=共有なし）"), "アイテム種別スキルには所持数タグを表示する")

	ed.queue_free()
	await process_frame


func _find_first_option_button(node: Node) -> OptionButton:
	if node == null:
		return null
	if node is OptionButton:
		return node as OptionButton
	for child in node.get_children():
		var found := _find_first_option_button(child)
		if found != null:
			return found
	return null


func _find_label_recursive(node: Node, target_text: String) -> bool:
	if node == null:
		return false
	if node is Label and (node as Label).text == target_text:
		return true
	for child in node.get_children():
		if _find_label_recursive(child, target_text):
			return true
	return false


func _find_button_recursive(node: Node, target_text: String) -> Button:
	if node == null:
		return null
	if node is Button and (node as Button).text == target_text:
		return node as Button
	for child in node.get_children():
		var found := _find_button_recursive(child, target_text)
		if found != null:
			return found
	return null
