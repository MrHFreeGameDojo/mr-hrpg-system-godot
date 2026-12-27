extends SceneTree

## テレポート・エスケープ関連機能の統合単体テスト。

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	print("=== test_teleport_and_escape 開始 ===")
	_test_location_db_and_persistence()
	_test_skill_and_system_flags()
	_test_event_commands()
	_test_session_conditions_and_restrictions()
	await _test_menu_teleport_and_escape_flow()
	await _test_database_editor_ui()
	print("=== 完了: PASS=%d / FAIL=%d ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _assert_true(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] ", msg)
	else:
		_failed += 1
		printerr("  [FAIL] ", msg)


func _assert_eq(actual: Variant, expected: Variant, msg: String) -> void:
	_assert_true(actual == expected, "%s (actual=%s, expected=%s)" % [msg, str(actual), str(expected)])


func _test_location_db_and_persistence() -> void:
	print("--- 1. 位置設定DB 保存・再読み込み ---")
	var db := LocationDatabase.new()
	var loc := LocationData.new()
	loc.location_id = "town_1"
	loc.display_name = "始まりの町"
	loc.show_in_teleport_command = true
	loc.map_id = "prototype_map"
	loc.pos_x = 12
	loc.pos_y = 8
	loc.direction = 3
	loc.picture_image_path = "res://resources/defaultgame/graphics/picture/town.png"
	loc.teleport_conditions = [
		{ "condition_type": LocationData.COND_TYPE_FLAG, "flag_key": "1", "expected": true },
		{ "condition_type": LocationData.COND_TYPE_TEST_ONLY },
	]
	db.entries = [loc]
	var tmp := "user://__tmp_loc_db_test.tres"
	_assert_eq(ResourceSaver.save(db, tmp), OK, "LocationDatabase 保存成功")
	var loaded := ResourceLoader.load(tmp, "", ResourceLoader.CACHE_MODE_IGNORE) as LocationDatabase
	_assert_true(loaded != null, "LocationDatabase 再読み込み成功")
	if loaded != null:
		var l2 := loaded.get_location_by_id("town_1")
		_assert_true(l2 != null, "town_1 取得成功")
		if l2 != null:
			_assert_eq(l2.display_name, "始まりの町", "display_name 保持")
			_assert_eq(l2.map_id, "prototype_map", "map_id 保持")
			_assert_eq(l2.pos_x, 12, "pos_x 保持")
			_assert_eq(l2.pos_y, 8, "pos_y 保持")
			_assert_eq(l2.direction, 3, "direction 保持")
			_assert_eq(l2.teleport_conditions.size(), 2, "teleport_conditions 2件保持")
	if FileAccess.file_exists(tmp):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))


func _test_skill_and_system_flags() -> void:
	print("--- 2. スキル（テレポート/エスケープ）・システム設定 ---")
	var sk_tp := SkillData.new()
	sk_tp.is_map_teleport_skill = true
	_assert_true(sk_tp.usable_on_map, "テレポートスキルは usable_on_map == true")
	_assert_true(not sk_tp.usable_in_battle, "テレポートスキルは usable_in_battle == false（移動時のみ有効）")
	_assert_true(MenuSkillItemListModel.can_use_skill_on_map(sk_tp), "can_use_skill_on_map(テレポート) == true")

	var sk_esc := SkillData.new()
	sk_esc.is_map_escape_skill = true
	_assert_true(sk_esc.usable_on_map, "エスケープスキルは usable_on_map == true")
	_assert_true(not sk_esc.usable_in_battle, "エスケープスキルは usable_in_battle == false（移動時のみ有効）")
	_assert_true(MenuSkillItemListModel.can_use_skill_on_map(sk_esc), "can_use_skill_on_map(エスケープ) == true")

	sk_tp.is_map_escape_skill = true
	_assert_true(not sk_tp.is_map_teleport_skill, "テレポートとエスケープは相互排他")

	var sys := GameSystemDatabase.new()
	_assert_true(not sys.show_menu_teleport_command, "show_menu_teleport_command 既定は false")
	sys.show_menu_teleport_command = true
	_assert_true(sys.show_menu_teleport_command, "show_menu_teleport_command を true に設定可能")


func _test_event_commands() -> void:
	print("--- 3. イベントコマンド4項目 ---")
	var session := MapRuntimeSession.new()
	var ldb := LocationDatabase.new()
	var loc := LocationData.new()
	loc.location_id = "exit_1"
	loc.display_name = "ダンジョン入口"
	ldb.entries = [loc]
	session.location_db = ldb

	var cmd_tp_exec := MapEventCommand.create_default(MapEventCommand.TYPE_EXECUTE_TELEPORT)
	_assert_eq(MapEventCommand.format_summary(cmd_tp_exec), "◆テレポートの実行", "テレポート実行要約")

	var cmd_esc_loc := MapEventCommand.create_default(MapEventCommand.TYPE_SET_ESCAPE_LOCATION)
	_assert_eq(str(cmd_esc_loc.get("location_id", "x")), "", "エスケープ位置デフォルトはなし")
	cmd_esc_loc["location_id"] = "exit_1"
	MapEventCommand.apply_state_command(cmd_esc_loc, session)
	_assert_eq(session.escape_location_id, "exit_1", "エスケープ位置設定適用")
	_assert_eq(MapEventCommand.format_summary(cmd_esc_loc, { "location_db": ldb }), "◆エスケープ位置の設定: ダンジョン入口", "エスケープ位置要約")

	var cmd_esc_perm := MapEventCommand.create_default(MapEventCommand.TYPE_CHANGE_ESCAPE_ACCESS)
	_assert_eq(int(cmd_esc_perm.get("permission", -1)), 0, "エスケープ許可デフォルトは禁止(0)")
	cmd_esc_perm["permission"] = 1
	MapEventCommand.apply_state_command(cmd_esc_perm, session)
	_assert_eq(session.escape_permission, 1, "エスケープ許可(テレポート禁止)適用")
	_assert_true(session.can_use_escape(), "許可(テレポート禁止)でもエスケープは使用可")
	_assert_true(not session.can_use_teleport(), "許可(テレポート禁止)ではテレポート不可")

	cmd_esc_perm["permission"] = 2
	MapEventCommand.apply_state_command(cmd_esc_perm, session)
	_assert_true(session.can_use_teleport(), "許可(2)ではテレポート使用可")

	var cmd_tp_perm := MapEventCommand.create_default(MapEventCommand.TYPE_CHANGE_TELEPORT_ACCESS)
	_assert_true(bool(cmd_tp_perm.get("enabled", false)), "テレポート許可デフォルトは許可(true)")
	cmd_tp_perm["enabled"] = false
	MapEventCommand.apply_state_command(cmd_tp_perm, session)
	_assert_true(not session.can_use_teleport(), "テレポート禁止で can_use_teleport() == false")


func _test_session_conditions_and_restrictions() -> void:
	print("--- 4. テレポート条件判定（フラグ・テスト時限定・非表示） ---")
	var session := MapRuntimeSession.new()
	var ldb := LocationDatabase.new()

	var l_always := LocationData.new()
	l_always.location_id = "l_always"
	l_always.show_in_teleport_command = true

	var l_hidden := LocationData.new()
	l_hidden.location_id = "l_hidden"
	l_hidden.show_in_teleport_command = false

	var l_flag := LocationData.new()
	l_flag.location_id = "l_flag"
	l_flag.teleport_conditions = [{ "condition_type": LocationData.COND_TYPE_FLAG, "flag_key": "1", "expected": true }]

	var l_test := LocationData.new()
	l_test.location_id = "l_test"
	l_test.teleport_conditions = [{ "condition_type": LocationData.COND_TYPE_TEST_ONLY }]

	ldb.entries = [l_always, l_hidden, l_flag, l_test]
	session.location_db = ldb

	session.set_test_play_override_for_test(false)
	_assert_eq(session.get_available_teleport_locations().size(), 1, "本番・フラグOFF時は l_always のみ")

	session.set_flag("1", true)
	_assert_eq(session.get_available_teleport_locations().size(), 2, "本番・フラグON時は l_always + l_flag")

	session.set_test_play_override_for_test(true)
	_assert_eq(session.get_available_teleport_locations().size(), 3, "テスト時・フラグON時は l_always + l_flag + l_test")


func _test_menu_teleport_and_escape_flow() -> void:
	print("--- 5. メニュー＆テレポート／エスケープ実行・キャンセル時コスト未消費 ---")
	var session := MapRuntimeSession.new()
	var sys := GameSystemDatabase.new()
	sys.show_menu_teleport_command = true
	session.system_db = sys

	var ldb := LocationDatabase.new()
	var l_town := LocationData.new()
	l_town.location_id = "town"
	l_town.display_name = "町"
	l_town.map_id = "prototype_map"
	l_town.pos_x = 3
	l_town.pos_y = 4
	l_town.direction = 0
	var l_exit := LocationData.new()
	l_exit.location_id = "exit"
	l_exit.display_name = "入口"
	l_exit.map_id = "map_3"
	l_exit.pos_x = 5
	l_exit.pos_y = 6
	l_exit.direction = 2
	ldb.entries = [l_town, l_exit]
	session.location_db = ldb

	var sk_tp := SkillData.new()
	sk_tp.skill_id = "sk_tp"
	sk_tp.display_name = "テレポート"
	sk_tp.mp_cost = 10
	sk_tp.is_map_teleport_skill = true
	var sk_esc := SkillData.new()
	sk_esc.skill_id = "sk_esc"
	sk_esc.display_name = "エスケープ"
	sk_esc.mp_cost = 8
	sk_esc.is_map_escape_skill = true
	var sdb := SkillDatabase.new()
	sdb.skills = [sk_tp, sk_esc]
	session.skill_db = sdb

	var hero_data := BattlerData.new()
	hero_data.battler_id = "hero"
	hero_data.display_name = "勇者"
	hero_data.is_ally = true
	hero_data.max_hp = 100
	hero_data.max_mp = 50
	var hero := BattlerState.new()
	hero.initialize_from_data(hero_data, 1, BattleManager.BATTLE_TEAM_PLAYER)
	session.party = [hero]

	var menu_scene := MapMenuScene.new()
	root.add_child(menu_scene)
	await process_frame
	var emitted_transfers: Array[Dictionary] = []
	menu_scene.teleport_transfer_requested.connect(func(cfg: Dictionary) -> void:
		emitted_transfers.append(cfg)
	)
	menu_scene.open_menu(session, {})
	await process_frame

	_assert_true(menu_scene._teleport_menu_btn.visible, "システムON時はメニューにテレポート表示")
	_assert_true(not menu_scene._teleport_menu_btn.disabled, "通常時はテレポートボタン選択可")

	session.set_escape_location_id("exit")
	session.set_escape_permission(MapRuntimeSession.ESCAPE_PERMISSION_ALLOW_NO_TELEPORT)
	menu_scene._refresh_sidebar()
	_assert_true(menu_scene._teleport_menu_btn.disabled, "エスケープ許可=許可(テレポート禁止)でメニューのテレポート選択不可")

	session.set_escape_permission(MapRuntimeSession.ESCAPE_PERMISSION_ALLOW)
	menu_scene._refresh_sidebar()
	_assert_true(not menu_scene._teleport_menu_btn.disabled, "エスケープ許可=許可でテレポート選択可")

	# テレポートスキル -> キャンセル（コスト未消費）
	menu_scene._try_open_teleport_for_skill(0, sk_tp)
	await process_frame
	_assert_true(menu_scene._teleport_overlay != null and menu_scene._teleport_overlay.visible, "テレポート選択画面が開く")
	menu_scene._teleport_overlay.cancel_selection()
	await process_frame
	_assert_eq(hero.get_current_mp(), 50, "キャンセル時はMPコストを支払わない")
	_assert_eq(session.escape_location_id, "exit", "キャンセル時はエスケープ位置を維持")
	_assert_eq(emitted_transfers.size(), 0, "キャンセル時は移動しない")

	# テレポートスキル -> 確定（コスト消費 + 初期化 + 黒暗転移動）
	menu_scene._try_open_teleport_for_skill(0, sk_tp)
	await process_frame
	menu_scene._teleport_overlay.confirm_selection()
	await process_frame
	_assert_eq(hero.get_current_mp(), 40, "確定時はMPコスト(10)を支払う")
	_assert_eq(session.escape_location_id, "", "テレポート後はエスケープ位置が未設定へ初期化")
	_assert_eq(session.escape_permission, MapRuntimeSession.ESCAPE_PERMISSION_DENY, "テレポート後はエスケープ許可が禁止へ初期化")
	_assert_eq(emitted_transfers.size(), 1, "確定時に移動シグナル発火")
	if emitted_transfers.size() == 1:
		_assert_eq(int(emitted_transfers[0].get("fade_type", -1)), 0, "移動演出は黒暗転(fade_type=0)")

	# エスケープスキル -> 確定（コスト消費 + 初期化 + 黒暗転移動）
	session.set_escape_location_id("exit")
	session.set_escape_permission(MapRuntimeSession.ESCAPE_PERMISSION_ALLOW_NO_TELEPORT)
	emitted_transfers.clear()
	menu_scene._try_execute_escape_for_skill(0, sk_esc)
	await process_frame
	_assert_eq(hero.get_current_mp(), 32, "エスケープ時にMPコスト(8)を支払う")
	_assert_eq(session.escape_location_id, "", "エスケープ後はエスケープ位置が未設定へ初期化")
	_assert_eq(session.escape_permission, MapRuntimeSession.ESCAPE_PERMISSION_DENY, "エスケープ後はエスケープ許可が禁止へ初期化")
	_assert_eq(emitted_transfers.size(), 1, "エスケープ時に移動シグナル発火")
	if emitted_transfers.size() == 1:
		_assert_eq(str(emitted_transfers[0].get("map_id", "")), "map_3", "エスケープ先は exit の map_3")
		_assert_eq(int(emitted_transfers[0].get("fade_type", -1)), 0, "エスケープ演出は黒暗転(fade_type=0)")

	# システムOFF時はメニュー非表示
	sys.show_menu_teleport_command = false
	menu_scene._refresh_sidebar()
	_assert_true(not menu_scene._teleport_menu_btn.visible, "システムOFF時はメニューにテレポート非表示")

	menu_scene.queue_free()
	await process_frame


func _test_database_editor_ui() -> void:
	print("--- 6. DatabaseEditor 位置設定・スキル・システムUI確認 ---")
	var db_scene: PackedScene = load("res://editor/scenes/database_editor_scene.tscn")
	var ed = db_scene.instantiate()
	root.add_child(ed)
	await process_frame
	await process_frame
	_assert_true(ed._location_db != null, "DatabaseEditor に _location_db がロードされている")
	_assert_true(ed._location_list != null, "位置設定DBタブのリストが存在する")
	_assert_true(ed._location_pos_picker != null, "位置設定DB用のマップ座標ピッカーが存在する")
	ed.queue_free()
	await process_frame
