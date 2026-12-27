extends SceneTree

## エネミー図鑑・アイテム図鑑機能の統合単体テスト。

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	print("=== test_encyclopedia_system 開始 ===")
	_test_enemy_battler_encyclopedia_fields()
	_test_system_encyclopedia_settings()
	_test_session_registration_sharing_and_ordering()
	_test_event_commands()
	await _test_menu_and_overlay_ui()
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


func _test_enemy_battler_encyclopedia_fields() -> void:
	print("--- 1. 敵バトラー図鑑プロパティ保存・再読み込み ---")
	var b := BattlerData.new()
	b.battler_id = "slime_a"
	b.display_name = "スライムA"
	b.is_ally = false
	b.encyclopedia_display_name = "ぷるぷるスライム"
	b.encyclopedia_shared_battler_id = "slime_base"
	b.encyclopedia_category_tag = "monster_slime"
	b.encyclopedia_category_display_name = "スライム系"
	b.encyclopedia_extra_descriptions = [
		{ "flag_key": "1", "text": "水属性に弱いらしい。" },
	]
	var tmp := "user://__tmp_enc_battler.tres"
	_assert_eq(ResourceSaver.save(b, tmp), OK, "BattlerData 保存成功")
	var loaded := ResourceLoader.load(tmp, "", ResourceLoader.CACHE_MODE_IGNORE) as BattlerData
	_assert_true(loaded != null, "BattlerData 再読み込み成功")
	if loaded != null:
		_assert_eq(loaded.encyclopedia_display_name, "ぷるぷるスライム", "encyclopedia_display_name 保持")
		_assert_eq(loaded.encyclopedia_shared_battler_id, "slime_base", "encyclopedia_shared_battler_id 保持")
		_assert_eq(loaded.encyclopedia_category_tag, "monster_slime", "encyclopedia_category_tag 保持")
		_assert_eq(loaded.encyclopedia_category_display_name, "スライム系", "encyclopedia_category_display_name 保持")
		_assert_eq(loaded.encyclopedia_extra_descriptions.size(), 1, "encyclopedia_extra_descriptions 保持")
	if FileAccess.file_exists(tmp):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))


func _test_system_encyclopedia_settings() -> void:
	print("--- 2. システム設定（図鑑関連） ---")
	var sys := GameSystemDatabase.new()
	_assert_true(sys.encyclopedia_show_completion_rate, "完成率表示 既定 true")
	_assert_true(sys.encyclopedia_register_on_enemy_defeat, "敵撃破時登録 既定 true")
	_assert_true(not sys.show_menu_enemy_encyclopedia_command, "メニュー時エネミー図鑑 既定 false")
	_assert_true(not sys.show_menu_item_encyclopedia_command, "メニュー時アイテム図鑑 既定 false")
	sys.encyclopedia_enemy_order = PackedStringArray(["e2", "e1"])
	sys.encyclopedia_item_order = [
		{ "kind": "equipment", "id": "eq1" },
		{ "kind": "item", "id": "it1" },
	]
	sys.show_menu_enemy_encyclopedia_command = true
	sys.show_menu_item_encyclopedia_command = true
	var tmp := "user://__tmp_enc_sys.tres"
	_assert_eq(ResourceSaver.save(sys, tmp), OK, "GameSystemDatabase 保存成功")
	var loaded := ResourceLoader.load(tmp, "", ResourceLoader.CACHE_MODE_IGNORE) as GameSystemDatabase
	_assert_true(loaded != null, "GameSystemDatabase 再読み込み成功")
	if loaded != null:
		_assert_eq(loaded.encyclopedia_enemy_order, PackedStringArray(["e2", "e1"]), "エネミー並び順 保持")
		_assert_eq(loaded.encyclopedia_item_order.size(), 2, "アイテム並び順 保持")
		_assert_true(loaded.show_menu_enemy_encyclopedia_command, "メニュー時エネミー図鑑ON 保持")
		_assert_true(loaded.show_menu_item_encyclopedia_command, "メニュー時アイテム図鑑ON 保持")
	if FileAccess.file_exists(tmp):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))


func _test_session_registration_sharing_and_ordering() -> void:
	print("--- 3. 図鑑登録・ID共有・追加説明文・並び順・完成率 ---")
	var session := MapRuntimeSession.new()
	var bdb := BattlerDatabase.new()
	var e1 := BattlerData.new()
	e1.battler_id = "e1"
	e1.display_name = "ゴブリン"
	e1.is_ally = false
	e1.description = "小鬼。"
	e1.encyclopedia_display_name = "森のゴブリン"
	e1.encyclopedia_category_tag = "goblin"
	e1.encyclopedia_category_display_name = "亜人"
	e1.encyclopedia_extra_descriptions = [{ "flag_key": "1", "text": "群れで行動する。" }]

	var e2 := BattlerData.new()
	e2.battler_id = "e2"
	e2.display_name = "ゴブリン(別)"
	e2.is_ally = false
	e2.encyclopedia_shared_battler_id = "e1" # e1と共有

	var ally := BattlerData.new()
	ally.battler_id = "hero"
	ally.display_name = "勇者"
	ally.is_ally = true
	bdb.battlers = [e1, e2, ally]
	session.battler_db = bdb

	var sdb := SkillDatabase.new()
	var it1 := SkillData.new()
	it1.skill_id = "it1"
	it1.display_name = "薬草"
	it1.description = "HP回復"
	it1.action_type = BattleAction.ACTION_TYPE_ITEM
	sdb.skills = [it1]
	session.skill_db = sdb

	var edb := EquipmentDatabase.new()
	var eq1 := EquipmentData.new()
	eq1.equipment_id = "eq1"
	eq1.display_name = "木の剣"
	eq1.description = "素朴な剣"
	edb.equipments = [eq1]
	session.equipment_db = edb

	var sys := GameSystemDatabase.new()
	sys.encyclopedia_enemy_order = PackedStringArray(["e2", "e1"])
	sys.encyclopedia_item_order = [
		{ "kind": "equipment", "id": "eq1" },
		{ "kind": "item", "id": "it1" },
	]
	session.system_db = sys

	# ID共有: e2 を登録すると e1 も登録済み扱い
	session.register_enemy_encyclopedia("e2")
	_assert_true(session.is_enemy_encyclopedia_registered("e1"), "e2登録で共有先e1も登録済み")
	_assert_true(session.is_enemy_encyclopedia_registered("e2"), "e2も登録済み")

	var e_entries := session.get_enemy_encyclopedia_entries()
	_assert_eq(e_entries.size(), 2, "敵2体（味方除外）")
	_assert_eq(str(e_entries[0]["id"]), "e2", "システム設定の並び順が反映（先頭 e2）")
	_assert_eq(str(e_entries[1]["display_name"]), "森のゴブリン", "図鑑表示名を優先表示")
	_assert_eq(str(e_entries[1]["description"]), "小鬼。", "フラグOFF時は追加説明文なし")

	session.set_flag("1", true)
	e_entries = session.get_enemy_encyclopedia_entries()
	_assert_eq(str(e_entries[1]["description"]), "小鬼。\n群れで行動する。", "フラグON時は追加説明文が追記される")

	var e_comp := session.get_enemy_encyclopedia_completion()
	_assert_eq(int(e_comp["registered"]), 2, "完成率登録数 2")
	_assert_eq(int(e_comp["total"]), 2, "完成率総数 2")

	# アイテム入手で自動登録 & 並び順
	session.add_item("it1", 1)
	_assert_true(session.is_item_encyclopedia_registered("item", "it1"), "アイテム入手で図鑑自動登録")
	var i_entries := session.get_item_encyclopedia_entries()
	_assert_eq(str(i_entries[0]["id"]), "eq1", "アイテム並び順が反映（先頭 eq1）")
	_assert_eq(str(i_entries[1]["id"]), "it1", "アイテム並び順（2番目 it1）")
	var i_comp := session.get_item_encyclopedia_completion()
	_assert_eq(int(i_comp["registered"]), 1, "アイテム図鑑登録数 1")
	_assert_eq(int(i_comp["total"]), 2, "アイテム図鑑総数 2")


func _test_event_commands() -> void:
	print("--- 4. イベントコマンド4項目 ---")
	var session := MapRuntimeSession.new()
	var cmd_ee := MapEventCommand.create_default(MapEventCommand.TYPE_EXECUTE_ENEMY_ENCYCLOPEDIA)
	var cmd_ie := MapEventCommand.create_default(MapEventCommand.TYPE_EXECUTE_ITEM_ENCYCLOPEDIA)
	_assert_eq(MapEventCommand.format_summary(cmd_ee), "◆エネミー図鑑の実行", "エネミー図鑑実行要約")
	_assert_eq(MapEventCommand.format_summary(cmd_ie), "◆アイテム図鑑の実行", "アイテム図鑑実行要約")

	var cmd_re := MapEventCommand.create_default(MapEventCommand.TYPE_REGISTER_ENEMY_ENCYCLOPEDIA)
	cmd_re["battler_id"] = "e1"
	cmd_re["operation"] = "register"
	MapEventCommand.apply_state_command(cmd_re, session)
	_assert_true(session.is_enemy_encyclopedia_registered("e1"), "コマンドで敵を登録")
	cmd_re["operation"] = "remove"
	MapEventCommand.apply_state_command(cmd_re, session)
	_assert_true(not session.is_enemy_encyclopedia_registered("e1"), "コマンドで敵を削除")

	var cmd_ri := MapEventCommand.create_default(MapEventCommand.TYPE_REGISTER_ITEM_ENCYCLOPEDIA)
	cmd_ri["entry_kind"] = "equipment"
	cmd_ri["entry_id"] = "eq1"
	cmd_ri["operation"] = "register"
	MapEventCommand.apply_state_command(cmd_ri, session)
	_assert_true(session.is_item_encyclopedia_registered("equipment", "eq1"), "コマンドで装備を登録")
	cmd_ri["operation"] = "remove"
	MapEventCommand.apply_state_command(cmd_ri, session)
	_assert_true(not session.is_item_encyclopedia_registered("equipment", "eq1"), "コマンドで装備を削除")


func _test_menu_and_overlay_ui() -> void:
	print("--- 5. メニュー表示制御 & 図鑑オーバーレイUI ---")
	var session := MapRuntimeSession.new()
	var sys := GameSystemDatabase.new()
	sys.show_menu_enemy_encyclopedia_command = true
	sys.show_menu_item_encyclopedia_command = false
	sys.encyclopedia_show_completion_rate = true
	session.system_db = sys

	var menu := MapMenuScene.new()
	root.add_child(menu)
	await process_frame
	menu.open_menu(session, {})
	await process_frame
	_assert_true(menu._enemy_encyclopedia_menu_btn.visible, "ON時はエネミー図鑑ボタン表示")
	_assert_true(not menu._item_encyclopedia_menu_btn.visible, "OFF時はアイテム図鑑ボタン非表示")
	menu._ensure_encyclopedia_overlay().open_enemy_encyclopedia(session)
	await process_frame
	_assert_true(menu._encyclopedia_overlay.visible, "エネミー図鑑オーバーレイが開く")
	_assert_true(menu._encyclopedia_overlay._completion_label.visible, "完成率表示ONでラベル表示")
	menu._encyclopedia_overlay.close_overlay()
	await process_frame
	_assert_true(not menu._encyclopedia_overlay.visible, "オーバーレイが閉じる")
	menu.queue_free()
	await process_frame


func _test_database_editor_ui() -> void:
	print("--- 6. DatabaseEditor 図鑑UI確認 ---")
	var db_scene: PackedScene = load("res://editor/scenes/database_editor_scene.tscn")
	var ed = db_scene.instantiate()
	root.add_child(ed)
	await process_frame
	await process_frame
	_assert_true(_find_label_recursive(ed._system_detail_box, "■ エネミー図鑑・アイテム図鑑設定"), "システムDBに図鑑設定見出しあり")
	ed.queue_free()
	await process_frame


func _find_label_recursive(node: Node, target_text: String) -> bool:
	if node == null:
		return false
	if node is Label and (node as Label).text == target_text:
		return true
	for ch in node.get_children():
		if _find_label_recursive(ch, target_text):
			return true
	return false
