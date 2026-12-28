extends SceneTree

## 追加した5つのイベントコマンドの単体検証テスト。
## 対象:
##   所持金の増減 / 名前の変更 / 肩書きの変更 / 能力値の増減 / 装備の変更

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	_run_all()
	print("RESULT: passed=%d failed=%d" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % msg)
	else:
		_failed += 1
		push_error("[FAIL] %s" % msg)


func _create_test_session() -> MapRuntimeSession:
	var session := MapRuntimeSession.new()
	session.initialize_from_databases()

	var b_db := BattlerDatabase.new()
	var ally := BattlerData.new()
	ally.battler_id = "test_ally"
	ally.display_name = "アリス"
	ally.title_name = "見習い"
	ally.is_ally = true
	b_db.battlers.append(ally)

	var enemy := BattlerData.new()
	enemy.battler_id = "test_enemy"
	enemy.display_name = "ゴブリン"
	enemy.title_name = "魔物"
	enemy.is_ally = false
	b_db.battlers.append(enemy)

	session.battler_db = b_db
	session.add_party_member("test_ally", true)
	return session


func _run_all() -> void:
	_test_registry_and_summaries()
	_test_change_gold()
	_test_name_and_title_with_string_var()
	_test_change_stat()
	_test_change_equip_unowned_safe()


func _test_registry_and_summaries() -> void:
	var expected_types: Array[String] = [
		MapEventCommand.TYPE_CHANGE_GOLD,
		MapEventCommand.TYPE_CHANGE_NAME,
		MapEventCommand.TYPE_CHANGE_TITLE,
		MapEventCommand.TYPE_CHANGE_STAT,
		MapEventCommand.TYPE_CHANGE_EQUIP,
	]
	for t: String in expected_types:
		var found := false
		for entry: Dictionary in MapEventCommand.COMMAND_TYPE_LIST:
			if str(entry.get("type", "")) == t:
				found = true
				break
		_assert(found, "COMMAND_TYPE_LIST に %s が登録されている" % t)
		_assert(MapEventCommand.is_state_command_type(t), "%s は state command" % t)
		var def_cmd := MapEventCommand.create_default(t)
		var summary := MapEventCommand.format_summary(def_cmd)
		_assert(not summary.is_empty() and not summary.begins_with("◆不明コマンド"), "format_summary(%s) が有効: %s" % [t, summary])


func _test_change_gold() -> void:
	var session := _create_test_session()
	session.gold = 100
	session.set_int_var("1", 250)

	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_CHANGE_GOLD,
		"operation": "add",
		"operand_type": "int_var",
		"var_key": "1",
	}, session)
	_assert(session.gold == 350, "通常変数参照で所持金が +250 された")

	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_CHANGE_GOLD,
		"operation": "sub",
		"operand_type": "const",
		"amount": 99999,
	}, session)
	_assert(session.gold == 0, "減算時に 0 でクランプされた")

	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_CHANGE_GOLD,
		"operation": "add",
		"operand_type": "const",
		"amount": 999999999999,
	}, session)
	_assert(session.gold == session.get_max_gold(), "加算時にシステムDB所持金上限でクランプされた")


func _test_name_and_title_with_string_var() -> void:
	var session := _create_test_session()

	# 敵や存在しない名前はスルーされる
	session.set_string_var("1", "ゴブリン")
	_assert(session.resolve_ally_actor_id_by_ref("string_var", "", "1") == "", "敵バトラーはスルーされる")
	session.set_string_var("1", "存在しないキャラ")
	_assert(session.resolve_ally_actor_id_by_ref("string_var", "", "1") == "", "存在しないキャラはスルーされる")

	# 文字列変数で味方を検索して名前変更
	session.set_string_var("1", "アリス")
	session.set_string_var("2", "新アリス")
	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_CHANGE_NAME,
		"actor_source_type": "string_var",
		"actor_var_key": "1",
		"value_source_type": "string_var",
		"value_var_key": "2",
	}, session)
	_assert(session.get_actor_current_name("test_ally") == "新アリス", "文字列変数参照で味方の名前が変更された")

	# 変更後の名前で味方を検索して肩書き変更
	session.set_string_var("1", "新アリス")
	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_CHANGE_TITLE,
		"actor_source_type": "string_var",
		"actor_var_key": "1",
		"value_source_type": "const",
		"value": "大英雄",
	}, session)
	_assert(session.get_actor_current_title("test_ally") == "大英雄", "文字列変数参照で味方の肩書きが変更された")

	# 敵の肩書きは変わらない
	session.set_string_var("1", "test_enemy")
	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_CHANGE_TITLE,
		"actor_source_type": "string_var",
		"actor_var_key": "1",
		"value_source_type": "const",
		"value": "改変不可",
	}, session)
	_assert(session.get_actor_current_title("test_enemy") == "魔物", "敵バトラーの肩書き変更はスルーされた")


func _test_change_stat() -> void:
	var session := _create_test_session()
	var m: BattlerState = session.find_party_member("test_ally")
	_assert(m != null, "パーティメンバー test_ally を取得できた")

	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_CHANGE_STAT,
		"target_scope": "actor",
		"actor_id": "test_ally",
		"stat_key": "attack",
		"operation": "add",
		"operand_type": "const",
		"amount": 12,
	}, session)
	_assert(m.get_permanent_stat_bonus(3) == 12, "攻撃力の恒久ボーナスが +12 された")

	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_CHANGE_STAT,
		"target_scope": "actor",
		"actor_id": "test_ally",
		"stat_key": "custom_5",
		"operation": "sub",
		"operand_type": "const",
		"amount": 2500000,
	}, session)
	_assert(m.get_permanent_stat_bonus(12) == -999999, "カスタム5の恒久ボーナスが -999999 でクランプされた")


func _test_change_equip_unowned_safe() -> void:
	var session := _create_test_session()
	# 未所持装備は安全に false を返しエラーにならない
	var ok := session.change_actor_equipment_by_event("test_ally", "weapon", "nonexistent_sword")
	_assert(not ok, "未所持装備の変更は安全にスキップされる")

	# 自動スロット解決（equipable_slot_ids）の検証（クラッシュしないこと）
	var eq_db := EquipmentDatabase.new()
	var sword_a := EquipmentData.new()
	sword_a.equipment_id = "test_sword_a"
	sword_a.display_name = "テスト剣A"
	sword_a.equipable_slot_ids = PackedStringArray(["weapon"])
	eq_db.equipments.append(sword_a)

	var sword_b := EquipmentData.new()
	sword_b.equipment_id = "test_sword_b"
	sword_b.display_name = "テスト剣B"
	sword_b.equipable_slot_ids = PackedStringArray(["weapon"])
	eq_db.equipments.append(sword_b)

	session.equipment_db = eq_db
	session.add_equipment("test_sword_a", 1)
	session.add_equipment("test_sword_b", 1)
	var eq_ok_1 := session.change_actor_equipment_by_event("test_ally", "", "test_sword_a")
	_assert(eq_ok_1, "スロットID空指定で equipable_slot_ids から自動解決し test_sword_a を装備できた")
	var eq_ok_2 := session.change_actor_equipment_by_event("test_ally", "", "test_sword_b")
	_assert(eq_ok_2, "test_sword_b への差し替えに成功した")
	_assert(session.get_equipment_count("test_sword_a") == 1, "外れた旧装備 test_sword_a がインベントリへ返却された")
	_assert(session.get_equipment_count("test_sword_b") == 0, "新装備 test_sword_b がインベントリから消費された")
