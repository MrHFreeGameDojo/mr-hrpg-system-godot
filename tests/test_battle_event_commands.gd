extends SceneTree

## 戦闘中イベントコマンド7種の単体検証テスト。
## 対象:
##   バトラーのHP増減 / MP増減 / TP増減 / 状態異常の操作 /
##   戦闘フィールドの操作 / バトラーの全回復 / バトルの中断

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	call_deferred("_run_and_quit")


func _run_and_quit() -> void:
	await _run_all()
	print("RESULT: passed=%d failed=%d" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % msg)
	else:
		_failed += 1
		push_error("[FAIL] %s" % msg)


func _make_battler(id: String, name: String, is_ally: bool, hp: int, mp: int) -> BattlerState:
	var data := BattlerData.new()
	data.battler_id = id
	data.display_name = name
	data.is_ally = is_ally
	data.max_hp = hp
	data.max_mp = mp
	var st := BattlerState.new()
	st.initialize_from_data(data, 1 if is_ally else 2, 0 if is_ally else 1)
	return st


func _run_all() -> void:
	_test_registry_and_summaries()
	_test_target_index_resolution()
	_test_hp_mp_tp_status_recover()
	await _test_runner_battle_abort_and_field()


func _test_registry_and_summaries() -> void:
	var expected_types: Array[String] = [
		MapEventCommand.TYPE_BATTLE_CHANGE_HP,
		MapEventCommand.TYPE_BATTLE_CHANGE_MP,
		MapEventCommand.TYPE_BATTLE_CHANGE_TP,
		MapEventCommand.TYPE_BATTLE_CHANGE_STATUS,
		MapEventCommand.TYPE_BATTLE_CHANGE_FIELD,
		MapEventCommand.TYPE_BATTLE_FULL_RECOVER,
		MapEventCommand.TYPE_BATTLE_ABORT,
	]
	for t: String in expected_types:
		var found := false
		for entry: Dictionary in MapEventCommand.COMMAND_TYPE_LIST:
			if str(entry.get("type", "")) == t:
				found = true
				break
		_assert(found, "COMMAND_TYPE_LIST に %s が登録されている" % t)
		_assert(MapEventCommand.is_battle_command_type(t), "%s は battle command" % t)
		var def_cmd := MapEventCommand.create_default(t)
		var summary := MapEventCommand.format_summary(def_cmd)
		_assert(not summary.is_empty() and not summary.begins_with("◆不明コマンド"), "format_summary(%s) が有効: %s" % [t, summary])


func _test_target_index_resolution() -> void:
	var a1 := _make_battler("a1", "味方1", true, 100, 50)
	var a2 := _make_battler("a2", "味方2", true, 100, 50)
	var e1 := _make_battler("e1", "敵1", false, 100, 50)
	var allies: Array = [a1, a2]
	var enemies: Array = [e1]

	var r_a2 := MapEventCommand.resolve_battle_targets({ "target_scope": "ally_index", "target_index": 2 }, allies, enemies)
	_assert(r_a2.size() == 1 and r_a2[0] == a2, "ally_index=2 で味方2を取得")

	var r_e1 := MapEventCommand.resolve_battle_targets({ "target_scope": "enemy_index", "target_index": 1 }, allies, enemies)
	_assert(r_e1.size() == 1 and r_e1[0] == e1, "enemy_index=1 で敵1を取得")

	var r_oob := MapEventCommand.resolve_battle_targets({ "target_scope": "enemy_index", "target_index": 10 }, allies, enemies)
	_assert(r_oob.is_empty(), "範囲外の敵10は空配列で安全にスルー")

	var r_all := MapEventCommand.resolve_battle_targets({ "target_scope": "all_battlers" }, allies, enemies)
	_assert(r_all.size() == 3, "all_battlers で味方・敵全員(3体)を取得")

	# 飛び番スロット（troop_slot_index=4）の敵5を正しく解決できること
	var e5 := _make_battler("e5", "敵5", false, 100, 50)
	e5.set_troop_slot_index(4)
	enemies.append(e5)
	var r_e5 := MapEventCommand.resolve_battle_targets({ "target_scope": "enemy_index", "target_index": 5 }, allies, enemies)
	_assert(r_e5.size() == 1 and r_e5[0] == e5, "飛び番スロット敵5 (troop_slot_index=4) を解決できた")


func _test_hp_mp_tp_status_recover() -> void:
	var session := MapRuntimeSession.new()
	session.initialize_from_databases()

	var status_db := StatusEffectDatabase.new()
	var poison := StatusEffectData.new()
	poison.status_id = "test_poison"
	poison.display_name = "テスト毒"
	poison.min_duration = 3
	status_db.status_effects.append(poison)
	session.status_db = status_db

	var ally := _make_battler("a1", "勇者", true, 100, 50)
	var enemy := _make_battler("e1", "スライム", false, 80, 20)
	var allies: Array = [ally]
	var enemies: Array = [enemy]

	# HP1生存
	MapEventCommand.apply_battle_command({
		"type": MapEventCommand.TYPE_BATTLE_CHANGE_HP,
		"target_scope": "ally_index",
		"target_index": 1,
		"operation": "sub",
		"operand_type": "const",
		"amount": 999,
		"allow_knockout": false,
	}, session, allies, enemies)
	_assert(ally.get_current_hp() == 1, "HP1生存モードでHPが1で止まる")

	# HP0許可
	MapEventCommand.apply_battle_command({
		"type": MapEventCommand.TYPE_BATTLE_CHANGE_HP,
		"target_scope": "enemy_index",
		"target_index": 1,
		"operation": "sub",
		"operand_type": "const",
		"amount": 999,
		"allow_knockout": true,
	}, session, allies, enemies)
	_assert(enemy.get_current_hp() == 0, "HP0許可モードでHPが0になる")

	# MP/TP操作
	MapEventCommand.apply_battle_command({
		"type": MapEventCommand.TYPE_BATTLE_CHANGE_MP,
		"target_scope": "ally_index",
		"target_index": 1,
		"operation": "sub",
		"operand_type": "const",
		"amount": 20,
	}, session, allies, enemies)
	_assert(ally.get_current_mp() == 30, "MP減少が反映された (50->30)")

	MapEventCommand.apply_battle_command({
		"type": MapEventCommand.TYPE_BATTLE_CHANGE_TP,
		"target_scope": "ally_index",
		"target_index": 1,
		"operation": "add",
		"operand_type": "const",
		"amount": 40.0,
	}, session, allies, enemies)
	_assert(ally.get_current_tp() >= 40.0, "TP増加が反映された")

	# 状態異常付与→解除
	MapEventCommand.apply_battle_command({
		"type": MapEventCommand.TYPE_BATTLE_CHANGE_STATUS,
		"target_scope": "ally_index",
		"target_index": 1,
		"operation": "add",
		"status_id": "test_poison",
	}, session, allies, enemies)
	_assert(ally.has_status_effect("test_poison"), "状態異常が付与された")

	# 全回復
	MapEventCommand.apply_battle_command({
		"type": MapEventCommand.TYPE_BATTLE_FULL_RECOVER,
		"target_scope": "all_allies",
	}, session, allies, enemies)
	_assert(ally.get_current_hp() == 100 and ally.get_current_mp() == 50, "全回復でHP/MPが最大まで回復した")


func _test_runner_battle_abort_and_field() -> void:
	var runner := MapEventRunner.new()
	var session := MapRuntimeSession.new()
	session.initialize_from_databases()

	var ally := _make_battler("a1", "勇者", true, 100, 50)
	var enemy := _make_battler("e1", "スライム", false, 80, 20)
	var bm := BattleManager.new()

	var abort_results: Array[String] = []
	runner.battle_abort_requested.connect(func(res: String) -> void:
		abort_results.append(res)
	)
	runner.set_battle_context([ally], [enemy], bm)

	var cmds: Array = [
		{ "type": MapEventCommand.TYPE_BATTLE_CHANGE_FIELD, "operation": "set", "status_id": "test_field", "turns": 4 },
		{ "type": MapEventCommand.TYPE_BATTLE_CHANGE_FIELD, "operation": "clear" },
		{ "type": MapEventCommand.TYPE_BATTLE_ABORT, "result": "win" },
		{ "type": MapEventCommand.TYPE_BATTLE_CHANGE_HP, "target_scope": "ally_index", "target_index": 1, "operation": "sub", "operand_type": "const", "amount": 50, "allow_knockout": false },
	]
	var f_db := StatusEffectDatabase.new()
	var f_st := StatusEffectData.new()
	f_st.status_id = "test_field"
	f_st.display_name = "炎のフィールド"
	f_db.status_effects.append(f_st)
	session.status_db = f_db
	MapEventCommand.apply_battle_command({
		"type": MapEventCommand.TYPE_BATTLE_CHANGE_FIELD,
		"operation": "set",
		"status_id": "test_field",
		"turns": 4,
	}, session, [ally], [enemy], bm)
	_assert(bm.get_active_battle_field_id() == "test_field" and bm.get_active_battle_field_turns() == 4, "戦闘フィールドが BattleManager に実際に設定された (id=test_field, turns=4)")

	await runner._execute_command_list(cmds, "戦闘", session, "")
	_assert(bm.get_active_battle_field_id().is_empty() and bm.get_active_battle_field_turns() == 0, "戦闘フィールド解除が BattleManager に実際に反映された")
	_assert(abort_results.size() == 1 and abort_results[0] == "win", "バトルの中断(win)で battle_abort_requested('win') が発火")
	_assert(ally.get_current_hp() == 100, "バトル中断後のコマンドは実行されない")
	runner.clear_battle_context()
	bm.free()
	runner.queue_free()
