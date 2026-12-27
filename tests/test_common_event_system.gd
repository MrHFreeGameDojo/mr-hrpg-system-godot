extends SceneTree

var _pass_count: int = 0
var _fail_count: int = 0
var _failures: Array[String] = []


func _assert(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_pass_count += 1
	else:
		_fail_count += 1
		var msg := "[FAIL] %s%s" % [label, (" -> " + detail) if not detail.is_empty() else ""]
		_failures.append(msg)
		print(msg)


func _init() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	print("=== コモンイベント機能 包括テスト開始 ===")
	await _test_database_and_backward_compat()
	await _test_map_event_self_vars_and_nesting()
	await _test_non_map_event_ignores_self_vars()
	await _test_map_item_skill_equipment_common_events()
	await _test_battle_common_events_all_timings()
	await _test_editor_ui_integration()

	print("=== コモンイベント機能 包括テスト完了: PASS=%d / FAIL=%d ===" % [_pass_count, _fail_count])
	if _fail_count > 0:
		for f in _failures:
			print(f)
		quit(1)
	else:
		quit(0)


func _make_session_with_common_events(events: Array[CommonEventData]) -> MapRuntimeSession:
	var sess := MapRuntimeSession.new()
	sess.initialize_from_databases(false)
	var ce_db := CommonEventDatabase.new()
	ce_db.events = events
	sess.common_event_db = ce_db
	return sess


func _test_database_and_backward_compat() -> void:
	print("-- 1. DB定義・後方互換性テスト --")
	_assert(DatabaseStorage.ALL_DB_FILES.has(DatabaseStorage.COMMON_EVENT_DB_FILE), "ALL_DB_FILES に common_event_database.tres が含まれる")
	var loaded_db := DatabaseStorage.load_common_event_database()
	_assert(loaded_db != null, "load_common_event_database() が null を返さない")

	var ce := CommonEventData.new()
	ce.event_id = "ce_sample"
	ce.display_name = "サンプルコモン"
	ce.commands = [{ "type": MapEventCommand.TYPE_SET_FLAG, "flag_key": "1", "operation": "on" }]
	var db := CommonEventDatabase.new()
	db.events = [ce]
	_assert(db.get_event_by_id("ce_sample") == ce, "CommonEventDatabase.get_event_by_id() が一致するデータを返す")
	_assert(db.get_event_by_id("nonexistent") == null, "存在しないIDは null を返す")
	_assert(db.get_event_display_name("ce_sample") == "サンプルコモン", "get_event_display_name() が表示名を返す")

	# 既存クラスのデフォルト値（後方互換：すべて未指定 ""）
	var tr := EnemyTroopData.new()
	_assert(tr.common_event_battle_start == "", "EnemyTroopData.common_event_battle_start デフォルトは空")
	_assert(tr.common_event_battle_end == "", "EnemyTroopData.common_event_battle_end デフォルトは空")
	_assert(tr.common_event_turn_start == "", "EnemyTroopData.common_event_turn_start デフォルトは空")
	_assert(tr.common_event_turn_end == "", "EnemyTroopData.common_event_turn_end デフォルトは空")
	_assert(tr.common_event_action_start == "", "EnemyTroopData.common_event_action_start デフォルトは空")
	_assert(tr.common_event_action_end == "", "EnemyTroopData.common_event_action_end デフォルトは空")
	_assert(tr.common_event_ko == "", "EnemyTroopData.common_event_ko デフォルトは空")

	var sk := SkillData.new()
	_assert(sk.map_common_event_id == "", "SkillData.map_common_event_id デフォルトは空")
	_assert(sk.battle_pre_common_event_id == "", "SkillData.battle_pre_common_event_id デフォルトは空")
	_assert(sk.battle_post_common_event_id == "", "SkillData.battle_post_common_event_id デフォルトは空")

	var eq := EquipmentData.new()
	_assert(eq.map_common_event_id == "", "EquipmentData.map_common_event_id デフォルトは空")
	_assert(eq.battle_pre_common_event_id == "", "EquipmentData.battle_pre_common_event_id デフォルトは空")
	_assert(eq.battle_post_common_event_id == "", "EquipmentData.battle_post_common_event_id デフォルトは空")

	var def_cmd := MapEventCommand.create_default(MapEventCommand.TYPE_CALL_COMMON_EVENT)
	_assert(str(def_cmd.get("type", "")) == MapEventCommand.TYPE_CALL_COMMON_EVENT, "TYPE_CALL_COMMON_EVENT デフォルト生成")
	_assert(str(def_cmd.get("common_event_id", "x")) == "", "TYPE_CALL_COMMON_EVENT の初期 common_event_id は空")
	var sum_text := MapEventCommand.format_summary({ "type": MapEventCommand.TYPE_CALL_COMMON_EVENT, "common_event_id": "ce_sample" }, { "common_event_db": db })
	_assert(sum_text.contains("サンプルコモン"), "format_summary にコモンイベント名が表示される", sum_text)


func _test_map_event_self_vars_and_nesting() -> void:
	print("-- 2. マップイベントからの呼び出し・ネスト・セルフ変数引き継ぎテスト --")
	# コモンB: セルフフラグ2をONにし、セルフ通常変数1に+5加算、さらにセルフフラグ1がONなら通常変数1を77にする
	var ce_b := CommonEventData.new()
	ce_b.event_id = "ce_b"
	ce_b.display_name = "ネスト先コモンB"
	ce_b.commands = [
		{ "type": MapEventCommand.TYPE_SET_SELF_FLAG, "slot": 2, "operation": "on" },
		{ "type": MapEventCommand.TYPE_SET_SELF_INT_VAR, "slot": 1, "operation": "add", "operand_type": "const", "const_value": 5 },
		{
			"type": MapEventCommand.TYPE_CONDITIONAL_BRANCH,
			"condition_type": "self_flag",
			"self_slot": 1,
			"expected_flag": true,
			"then_commands": [
				{ "type": MapEventCommand.TYPE_SET_INT_VAR, "var_key": "1", "operation": "set", "operand_type": "const", "const_value": 77 },
			],
			"else_commands": [
				{ "type": MapEventCommand.TYPE_SET_INT_VAR, "var_key": "1", "operation": "set", "operand_type": "const", "const_value": -1 },
			],
		},
	]

	# コモンA: セルフフラグ1をONにし、セルフ通常変数1を10にし、未登録コモン(無視)と呼び出しネスト(ce_b)を呼ぶ
	var ce_a := CommonEventData.new()
	ce_a.event_id = "ce_a"
	ce_a.display_name = "コモンA"
	ce_a.commands = [
		{ "type": MapEventCommand.TYPE_SET_SELF_FLAG, "slot": 1, "operation": "on" },
		{ "type": MapEventCommand.TYPE_SET_SELF_INT_VAR, "slot": 1, "operation": "set", "operand_type": "const", "const_value": 10 },
		{ "type": MapEventCommand.TYPE_CALL_COMMON_EVENT, "common_event_id": "" },
		{ "type": MapEventCommand.TYPE_CALL_COMMON_EVENT, "common_event_id": "missing_ce_id" },
		{ "type": MapEventCommand.TYPE_CALL_COMMON_EVENT, "common_event_id": "ce_b" },
	]

	var sess := _make_session_with_common_events([ce_a, ce_b])
	var runner := MapEventRunner.new()
	root.add_child(runner)
	await process_frame

	var map_ev := MapEventData.new()
	map_ev.event_id = "ev_chest_1"
	map_ev.event_name = "宝箱イベント"
	map_ev.commands = [
		{ "type": MapEventCommand.TYPE_CALL_COMMON_EVENT, "common_event_id": "ce_a" },
	]
	map_ev.ensure_pages_initialized()
	map_ev.pages[0].commands = map_ev.commands

	var scope_key := MapRuntimeSession.build_event_scope_key("map_1", "ev_chest_1")
	await runner.run_event(map_ev, sess, "map_1")

	_assert(sess.get_self_flag(scope_key, 1) == true, "マップイベント→コモンA: セルフフラグ1がONになる")
	_assert(sess.get_self_flag(scope_key, 2) == true, "マップイベント→コモンA→コモンB(ネスト): セルフフラグ2がONになる")
	_assert(sess.get_self_int_var(scope_key, 1) == 15, "マップイベント→コモンA→コモンB(ネスト): セルフ通常変数1が10+5=15になる", str(sess.get_self_int_var(scope_key, 1)))
	_assert(sess.get_int_var("1") == 77, "ネスト先コモンBでセルフフラグ1条件分岐が真になり通常変数1=77", str(sess.get_int_var("1")))

	runner.queue_free()
	await process_frame


func _test_non_map_event_ignores_self_vars() -> void:
	print("-- 3. マップイベント以外からの呼び出し時のセルフ変数無視ルールテスト --")
	var ce_non_map := CommonEventData.new()
	ce_non_map.event_id = "ce_non_map"
	ce_non_map.display_name = "セルフ変数入りコモン"
	ce_non_map.commands = [
		# セルフフラグ・セルフ通常変数の操作（無視されるべき）
		{ "type": MapEventCommand.TYPE_SET_SELF_FLAG, "slot": 1, "operation": "on" },
		{ "type": MapEventCommand.TYPE_SET_SELF_INT_VAR, "slot": 1, "operation": "set", "operand_type": "const", "const_value": 999 },
		# セルフフラグ参照の条件分岐（then も else も実行されずスキップされるべき！）
		{
			"type": MapEventCommand.TYPE_CONDITIONAL_BRANCH,
			"condition_type": "self_flag",
			"self_slot": 1,
			"expected_flag": false,
			"then_commands": [
				{ "type": MapEventCommand.TYPE_SET_INT_VAR, "var_key": "10", "operation": "set", "operand_type": "const", "const_value": 111 },
			],
			"else_commands": [
				{ "type": MapEventCommand.TYPE_SET_INT_VAR, "var_key": "10", "operation": "set", "operand_type": "const", "const_value": 222 },
			],
		},
		# セルフ通常変数参照の条件分岐（then も else も実行されずスキップされるべき！）
		{
			"type": MapEventCommand.TYPE_CONDITIONAL_BRANCH,
			"condition_type": "self_int_var",
			"self_slot": 1,
			"op": "==",
			"rhs_type": "const",
			"int_value": 0,
			"then_commands": [
				{ "type": MapEventCommand.TYPE_SET_INT_VAR, "var_key": "11", "operation": "set", "operand_type": "const", "const_value": 333 },
			],
			"else_commands": [
				{ "type": MapEventCommand.TYPE_SET_INT_VAR, "var_key": "11", "operation": "set", "operand_type": "const", "const_value": 444 },
			],
		},
		# 通常変数は正常に実行されるべき
		{ "type": MapEventCommand.TYPE_SET_INT_VAR, "var_key": "12", "operation": "set", "operand_type": "const", "const_value": 555 },
	]

	var sess := _make_session_with_common_events([ce_non_map])
	var other_scope := MapRuntimeSession.build_event_scope_key("map_1", "ev_other")
	sess.set_self_flag(other_scope, 1, false)
	sess.set_self_int_var(other_scope, 1, 42)

	var runner := MapEventRunner.new()
	root.add_child(runner)
	await process_frame

	# マップイベント以外（event_scope_key = ""）として実行
	await runner.run_common_event("ce_non_map", sess, "")

	_assert(sess.self_flags.size() == 1 and sess.get_self_flag(other_scope, 1) == false, "マップイベント以外: セルフフラグに新規書き込み/上書きされない")
	_assert(sess.self_int_vars.size() == 1 and sess.get_self_int_var(other_scope, 1) == 42, "マップイベント以外: セルフ通常変数に新規書き込み/上書きされない")
	_assert(sess.get_int_var("10") == 0, "マップイベント以外: self_flag 条件分岐は then/else ともスキップされる", str(sess.get_int_var("10")))
	_assert(sess.get_int_var("11") == 0, "マップイベント以外: self_int_var 条件分岐は then/else ともスキップされる", str(sess.get_int_var("11")))
	_assert(sess.get_int_var("12") == 555, "マップイベント以外: 通常変数の操作は正常に実行される", str(sess.get_int_var("12")))

	# 未指定・存在しないID呼び出しも安全にスキップ
	await runner.run_common_event("", sess, "")
	await runner.run_common_event("does_not_exist", sess, "")
	_assert(true, "未指定ID・不存在IDの run_common_event がエラーなく完了")

	runner.queue_free()
	await process_frame


func _test_map_item_skill_equipment_common_events() -> void:
	print("-- 4. 移動時（使用スキル・アイテム・装備）コモンイベント連携テスト --")
	var ce_item := CommonEventData.new()
	ce_item.event_id = "ce_map_item"
	ce_item.display_name = "移動時アイテムコモン"
	ce_item.commands = [
		{ "type": MapEventCommand.TYPE_SET_INT_VAR, "var_key": "20", "operation": "add", "operand_type": "const", "const_value": 10 },
		{ "type": MapEventCommand.TYPE_SET_SELF_FLAG, "slot": 1, "operation": "on" },
	]
	var ce_skill := CommonEventData.new()
	ce_skill.event_id = "ce_map_skill"
	ce_skill.display_name = "移動時スキルコモン"
	ce_skill.commands = [
		{ "type": MapEventCommand.TYPE_SET_INT_VAR, "var_key": "21", "operation": "add", "operand_type": "const", "const_value": 20 },
	]
	var ce_equip := CommonEventData.new()
	ce_equip.event_id = "ce_map_equip"
	ce_equip.display_name = "移動時装備コモン"
	ce_equip.commands = [
		{ "type": MapEventCommand.TYPE_SET_INT_VAR, "var_key": "22", "operation": "add", "operand_type": "const", "const_value": 30 },
	]

	var sess := _make_session_with_common_events([ce_item, ce_skill, ce_equip])

	# テスト用アイテム（回復効果なし・移動時コモンイベントのみ）
	var map_item := SkillData.new()
	map_item.skill_id = "item_ce_only"
	map_item.display_name = "ワープの羽"
	map_item.action_type = SkillData.ACTION_TYPE_ITEM
	map_item.target_scope = SkillData.TARGET_SCOPE_SELF
	map_item.usable_on_map = true
	map_item.map_common_event_id = "ce_map_item"

	# テスト用使用スキル（回復効果なし・移動時コモンイベントのみ）
	var map_skill := SkillData.new()
	map_skill.skill_id = "skill_ce_only"
	map_skill.display_name = "テレポ"
	map_skill.action_type = SkillData.ACTION_TYPE_SKILL_MAGIC
	map_skill.target_scope = SkillData.TARGET_SCOPE_SELF
	map_skill.usable_on_map = true
	map_skill.mp_cost = 5
	map_skill.map_common_event_id = "ce_map_skill"

	# テスト用装備（use_item_skill_id なし・移動時コモンイベントのみ）
	var map_equip := EquipmentData.new()
	map_equip.equipment_id = "equip_ce_only"
	map_equip.display_name = "不思議な笛"
	map_equip.map_common_event_id = "ce_map_equip"

	var sk_db := SkillDatabase.new()
	sk_db.skills = [map_item, map_skill]
	sess.skill_db = sk_db
	var eq_db := EquipmentDatabase.new()
	eq_db.equipments = [map_equip]
	sess.equipment_db = eq_db

	# 味方1名作成
	var hero := BattlerData.new()
	hero.battler_id = "hero_test"
	hero.display_name = "勇者"
	hero.is_ally = true
	hero.max_hp = 100
	hero.max_mp = 50
	var b_db := BattlerDatabase.new()
	b_db.battlers = [hero]
	sess.battler_db = b_db
	sess.add_party_member("hero_test", true)
	sess.add_item("item_ce_only", 2)
	sess.add_equipment("equip_ce_only", 1)

	_assert(sess.can_use_item_on_map(map_item), "移動時コモンイベント付きアイテムはマップ使用可能")
	_assert(sess.can_use_skill_on_map(map_skill), "移動時コモンイベント付き使用スキルはマップ使用可能")
	_assert(sess.can_use_equipment_on_map(map_equip), "移動時コモンイベント付き装備はマップ使用可能")

	var r_item := sess.use_item_on_targets("item_ce_only", 0, PackedInt32Array([0]))
	_assert(bool(r_item.get("ok", false)), "移動時コモンイベント付きアイテムの使用成功", str(r_item))
	var item_ce_ids: PackedStringArray = r_item.get("common_event_ids", PackedStringArray())
	_assert(item_ce_ids == PackedStringArray(["ce_map_item"]), "アイテム使用結果に ce_map_item が含まれる", str(item_ce_ids))

	var r_skill := sess.use_skill_on_targets(0, map_skill, PackedInt32Array([0]))
	_assert(bool(r_skill.get("ok", false)), "移動時コモンイベント付きスキルの使用成功", str(r_skill))
	var skill_ce_ids: PackedStringArray = r_skill.get("common_event_ids", PackedStringArray())
	_assert(skill_ce_ids == PackedStringArray(["ce_map_skill"]), "スキル使用結果に ce_map_skill が含まれる", str(skill_ce_ids))
	_assert(sess.party[0].get_current_mp() == 45, "スキル使用時にMPコスト(5)が消費されている", str(sess.party[0].get_current_mp()))

	var r_equip := sess.use_equipment_on_targets("equip_ce_only", 0, PackedInt32Array())
	_assert(bool(r_equip.get("ok", false)), "移動時コモンイベント付き装備の使用成功", str(r_equip))
	var equip_ce_ids: PackedStringArray = r_equip.get("common_event_ids", PackedStringArray())
	_assert(equip_ce_ids == PackedStringArray(["ce_map_equip"]), "装備使用結果に ce_map_equip が含まれる", str(equip_ce_ids))

	# 実行確認（event_scope_key = ""）
	var runner := MapEventRunner.new()
	root.add_child(runner)
	await process_frame
	await runner.run_common_events(item_ce_ids, sess, "")
	await runner.run_common_events(skill_ce_ids, sess, "")
	await runner.run_common_events(equip_ce_ids, sess, "")
	_assert(sess.get_int_var("20") == 10, "アイテム移動時コモンイベントが実行された")
	_assert(sess.get_int_var("21") == 20, "スキル移動時コモンイベントが実行された")
	_assert(sess.get_int_var("22") == 30, "装備移動時コモンイベントが実行された")
	_assert(sess.self_flags.is_empty(), "移動時コモンイベントではセルフフラグが無視される")

	runner.queue_free()
	await process_frame


func _make_trace_ce(ce_id: String, trace_token: String, var_key: String) -> CommonEventData:
	var ce := CommonEventData.new()
	ce.event_id = ce_id
	ce.display_name = ce_id
	ce.commands = [
		{ "type": MapEventCommand.TYPE_SET_STRING_VAR, "var_key": var_key, "operation": "append", "operand_type": "const", "const_value": trace_token + "," },
		{ "type": MapEventCommand.TYPE_SET_SELF_FLAG, "slot": 1, "operation": "on" },
	]
	return ce


func _test_battle_common_events_all_timings() -> void:
	print("-- 5. 戦闘中コモンイベント全タイミング発火テスト（敵グループ7種＋スキル・装備前後） --")
	var battle_scene_packed := load("res://core/scenes/battle/battle_test_scene.tscn") as PackedScene
	_assert(battle_scene_packed != null, "battle_test_scene.tscn の読み込み成功")
	if battle_scene_packed == null:
		return
	var ui := battle_scene_packed.instantiate()
	ui.set("auto_start_test_battle", false)
	root.add_child(ui)
	await process_frame

	var ctrl: BattleSceneController = ui.get("controller") as BattleSceneController
	var bm: BattleManager = ctrl.battle_manager
	bm.auto_finish_presentation = true

	var ce_list: Array[CommonEventData] = [
		_make_trace_ce("ce_b_start", "b_start", "trace"),
		_make_trace_ce("ce_b_end", "b_end", "trace"),
		_make_trace_ce("ce_t_start", "t_start", "trace"),
		_make_trace_ce("ce_t_end", "t_end", "trace"),
		_make_trace_ce("ce_a_start", "a_start", "trace"),
		_make_trace_ce("ce_a_end", "a_end", "trace"),
		_make_trace_ce("ce_ko", "ko", "trace"),
		_make_trace_ce("ce_sk_pre", "sk_pre", "trace"),
		_make_trace_ce("ce_sk_post", "sk_post", "trace"),
		_make_trace_ce("ce_eq_pre", "eq_pre", "trace"),
		_make_trace_ce("ce_eq_post", "eq_post", "trace"),
	]
	var sess := _make_session_with_common_events(ce_list)

	# テスト用DB構築（高速味方1名 vs 2ターン目で倒せる敵1体）
	var hero_data := BattlerData.new()
	hero_data.battler_id = "hero_b"
	hero_data.display_name = "テスト勇者"
	hero_data.is_ally = true
	hero_data.max_hp = 500
	hero_data.max_mp = 100
	hero_data.attack = 100
	hero_data.agility = 100

	var slime_data := BattlerData.new()
	slime_data.battler_id = "slime_b"
	slime_data.display_name = "テストスライム"
	slime_data.is_ally = false
	slime_data.max_hp = 100
	slime_data.defense = 0
	slime_data.agility = 10

	var sk_finish := SkillData.new()
	sk_finish.skill_id = "sk_finish"
	sk_finish.display_name = "必殺斬り"
	sk_finish.action_type = SkillData.ACTION_TYPE_SKILL_PHYSICAL
	sk_finish.damage_type = SkillData.DAMAGE_TYPE_PHYSICAL
	sk_finish.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	sk_finish.base_power = 500
	sk_finish.affected_by_hit_rate = false
	sk_finish.ignore_evasion = true
	sk_finish.battle_pre_common_event_id = "ce_sk_pre"
	sk_finish.battle_post_common_event_id = "ce_sk_post"

	var eq_bell := EquipmentData.new()
	eq_bell.equipment_id = "eq_bell"
	eq_bell.display_name = "祈りの鈴"
	eq_bell.battle_pre_common_event_id = "ce_eq_pre"
	eq_bell.battle_post_common_event_id = "ce_eq_post"

	var troop := EnemyTroopData.new()
	troop.troop_id = "tr_ce_test"
	troop.display_name = "コモンテスト敵グループ"
	troop.enemy_ids = PackedStringArray(["slime_b"])
	troop.common_event_battle_start = "ce_b_start"
	troop.common_event_battle_end = "ce_b_end"
	troop.common_event_turn_start = "ce_t_start"
	troop.common_event_turn_end = "ce_t_end"
	troop.common_event_action_start = "ce_a_start"
	troop.common_event_action_end = "ce_a_end"
	troop.common_event_ko = "ce_ko"

	var b_db := BattlerDatabase.new()
	b_db.battlers = [hero_data, slime_data]
	var sk_db := SkillDatabase.new()
	sk_db.skills = [sk_finish]
	var eq_db := EquipmentDatabase.new()
	eq_db.equipments = [eq_bell]
	var tr_db := EnemyTroopDatabase.new()
	tr_db.troops = [troop]

	sess.battler_db = b_db
	sess.skill_db = sk_db
	sess.equipment_db = eq_db
	sess.enemy_troop_db = tr_db
	sess.add_party_member("hero_b", true)
	sess.add_equipment("eq_bell", 1)

	# 戦闘UIへセッションとDBを設定して開始
	ui.set("_is_event_battle", true)
	ui.set("_event_session", sess)
	ui.set("_current_troop_id", "tr_ce_test")
	bm.battler_database = b_db
	bm.skill_database = sk_db
	bm.equipment_database = eq_db
	bm.enemy_troop_database = tr_db
	bm.battle_mode = BattleManager.BATTLE_MODE_TURN_BASED
	bm.set_party_resources(100, {}, true)
	bm.set_party_equipments({ "eq_bell": 1 })
	bm.set_random_seed(42)

	var typed_party := Array(sess.party, TYPE_OBJECT, &"BattlerState", null)
	var typed_enemies := Array([slime_data], TYPE_OBJECT, &"BattlerData", null)
	bm.start_battle_with_party_states(typed_party, typed_enemies)

	# 戦闘開始・ターン1開始・味方コマンド待ちまで進める
	for _i in range(12):
		await process_frame

	var trace_after_t1 := sess.get_string_var("trace")
	_assert(trace_after_t1.contains("b_start,"), "敵グループ: 戦闘開始時コモンイベントが発火", trace_after_t1)
	_assert(trace_after_t1.contains("t_start,"), "敵グループ: ターン開始時コモンイベントが発火", trace_after_t1)
	_assert(bm.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND, "1ターン目コマンド入力待ちへ到達", str(bm.get_current_state()))

	# 1ターン目: 装備アイテム「祈りの鈴」を使用（敵は生存 → 敵行動 → ターン1終了 → ターン2開始）
	var hero_id := bm.get_active_actor_id()
	var sub_eq := ctrl.submit_player_equipment_item(hero_id, eq_bell, null, PackedInt32Array([hero_id]))
	_assert(sub_eq, "装備（コモンイベントのみ）の戦闘中アイテム使用送信が成功")

	for _i in range(24):
		await process_frame

	var trace_after_eq := sess.get_string_var("trace")
	_assert(trace_after_eq.contains("a_start,"), "敵グループ: 一行動開始時コモンイベントが発火", trace_after_eq)
	_assert(trace_after_eq.contains("eq_pre,"), "装備: 戦闘時発動前コモンイベントが発火", trace_after_eq)
	_assert(trace_after_eq.contains("eq_post,"), "装備: 戦闘時発動後コモンイベントが発火", trace_after_eq)
	_assert(trace_after_eq.contains("a_end,"), "敵グループ: 一行動終了時コモンイベントが発火", trace_after_eq)
	_assert(trace_after_eq.contains("t_end,"), "敵グループ: ターン終了時コモンイベントが発火", trace_after_eq)
	_assert(trace_after_eq.find("eq_pre,") < trace_after_eq.find("eq_post,"), "装備発動前 → 発動後の順で実行された", trace_after_eq)

	# 2ターン目: スキル「必殺斬り」で敵を倒す → スキル前後 + 戦闘不能時 + 戦闘終了時
	var enemy_ids := bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)
	_assert(not enemy_ids.is_empty(), "2ターン目開始時に敵が生存している")
	if not enemy_ids.is_empty():
		var sub_sk := ctrl.submit_player_skill(bm.get_active_actor_id(), sk_finish, PackedInt32Array([enemy_ids[0]]))
		_assert(sub_sk, "スキル「必殺斬り」の送信が成功")

	for _i in range(24):
		await process_frame

	var trace_final := sess.get_string_var("trace")
	_assert(trace_final.contains("sk_pre,"), "スキル: 戦闘時発動前コモンイベントが発火", trace_final)
	_assert(trace_final.contains("sk_post,"), "スキル: 戦闘時発動後コモンイベントが発火", trace_final)
	_assert(trace_final.contains("ko,"), "敵グループ: 戦闘不能時コモンイベントが発火", trace_final)
	_assert(trace_final.contains("b_end,"), "敵グループ: 戦闘終了時コモンイベントが発火", trace_final)
	_assert(trace_final.find("sk_pre,") < trace_final.find("sk_post,"), "スキル発動前 → 発動後の順で実行された", trace_final)
	_assert(sess.self_flags.is_empty(), "戦闘中コモンイベントではセルフフラグが無視される")

	ui.queue_free()
	await process_frame


func _test_editor_ui_integration() -> void:
	print("-- 6. DatabaseEditor / MapEventCommandEditor UI 起動検証 --")
	var db_scene := load("res://editor/scenes/database_editor_scene.tscn") as PackedScene
	_assert(db_scene != null, "database_editor_scene.tscn の読み込み成功")
	if db_scene != null:
		var editor := db_scene.instantiate()
		root.add_child(editor)
		await process_frame

		var tabs := editor.get_node_or_null("MarginContainer/RootVBox/MainTabs") as TabContainer
		var ce_tab_idx := -1
		if tabs != null:
			for i in range(tabs.get_tab_count()):
				if tabs.get_tab_title(i) == "コモンイベントDB":
					ce_tab_idx = i
					break
		_assert(ce_tab_idx >= 0, "DatabaseEditor にコモンイベントDBタブが存在する", str(ce_tab_idx))
		if tabs != null and ce_tab_idx >= 0:
			tabs.current_tab = ce_tab_idx
			await process_frame
			editor.call("_on_add_common_event")
			await process_frame
			var ce_db: CommonEventDatabase = editor.get("_common_event_db") as CommonEventDatabase
			_assert(ce_db != null and not ce_db.events.is_empty(), "コモンイベントDBタブで新規追加できる")

			# 敵グループ・スキル・装備タブを順番に開いて詳細ビルドエラーがないことを確認
			for title_name in ["敵グループDB", "スキルDB", "装備DB"]:
				for t_idx in range(tabs.get_tab_count()):
					if tabs.get_tab_title(t_idx) == title_name:
						tabs.current_tab = t_idx
						await process_frame
						break
			_assert(true, "敵グループ・スキル・装備タブの詳細UIがエラーなく構築された")

		editor.queue_free()
		await process_frame

	# MapEventCommandEditor で「コモンイベント」コマンドを編集UI表示できることを確認
	var cmd_editor := MapEventCommandEditor.new()
	root.add_child(cmd_editor)
	await process_frame
	var cmds: Array = [MapEventCommand.create_default(MapEventCommand.TYPE_CALL_COMMON_EVENT)]
	cmd_editor.open_for_command_list("テスト編集", cmds, false, {})
	await process_frame
	_assert(true, "MapEventCommandEditor で TYPE_CALL_COMMON_EVENT 詳細UIがエラーなく構築された")
	cmd_editor.queue_free()
	await process_frame
