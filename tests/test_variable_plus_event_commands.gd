extends SceneTree

## 変数操作コマンド拡張（通常/小数/セルフ）および
## 新規コマンド3種（通常変数の操作＋ / 小数点変数の操作＋ / 文字列変数の操作＋）の自動検証テスト。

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


func _assert_float(actual: float, expected: float, msg: String, eps: float = 1e-4) -> void:
	_assert(absf(actual - expected) <= eps, "%s (actual=%f expected=%f)" % [msg, actual, expected])


func _make_battler_data(
		id: String,
		disp: String,
		is_ally: bool,
		max_hp: int,
		max_mp: int,
		max_tp: int,
		atk: int,
		def_v: int,
		matk: int,
		mdef: int,
		agi: int,
		c1: int = 11,
		c2: int = 12,
		c3: int = 13,
		c4: int = 14,
		c5: int = 15) -> BattlerData:
	var bd := BattlerData.new()
	bd.battler_id = id
	bd.display_name = disp
	bd.is_ally = is_ally
	bd.max_hp = max_hp
	bd.max_mp = max_mp
	bd.max_tp = max_tp
	bd.attack = atk
	bd.defense = def_v
	bd.magic_attack = matk
	bd.magic_defense = mdef
	bd.agility = agi
	bd.custom_stat_1 = c1
	bd.custom_stat_2 = c2
	bd.custom_stat_3 = c3
	bd.custom_stat_4 = c4
	bd.custom_stat_5 = c5
	return bd


var _next_battler_uid: int = 1


func _make_battler_state(bd: BattlerData, team: int, troop_slot: int = -1) -> BattlerState:
	var bs := BattlerState.new()
	var uid := _next_battler_uid
	_next_battler_uid += 1
	bs.initialize_from_data(bd, uid, team)
	if troop_slot >= 0:
		bs.set_troop_slot_index(troop_slot)
	return bs


func _build_test_session() -> MapRuntimeSession:
	var session := MapRuntimeSession.new()
	session.skill_db = SkillDatabase.new()
	session.equipment_db = EquipmentDatabase.new()
	session.battler_db = BattlerDatabase.new()
	session.common_event_db = CommonEventDatabase.new()
	session.current_map_id = "map_test_01"
	session.gold = 12345

	# アイテム
	var potion := SkillData.new()
	potion.skill_id = "item_potion"
	potion.display_name = "ポーション"
	potion.action_type = BattleAction.ACTION_TYPE_ITEM
	session.skill_db.skills.append(potion)
	session.inventory_items["item_potion"] = 7

	# 非錬成装備
	var normal_sw := EquipmentData.new()
	normal_sw.equipment_id = "eq_sword"
	normal_sw.display_name = "鉄の剣"
	normal_sw.is_forged_equipment = false
	session.equipment_db.equipments.append(normal_sw)
	session.inventory_equipments["eq_sword"] = 3

	# 錬成装備
	var forged_sw := EquipmentData.new()
	forged_sw.equipment_id = "eq_forged_blade"
	forged_sw.display_name = "錬成ブレード"
	forged_sw.is_forged_equipment = true
	session.equipment_db.equipments.append(forged_sw)
	var fi1 := ForgedEquipmentInstance.new()
	fi1.instance_id = "fg_1"
	fi1.base_equipment_id = "eq_forged_blade"
	var fi2 := ForgedEquipmentInstance.new()
	fi2.instance_id = "fg_2"
	fi2.base_equipment_id = "eq_forged_blade"
	session.forged_instances["fg_1"] = fi1
	session.forged_instances["fg_2"] = fi2

	# 味方・敵バトラー
	var hero_bd := _make_battler_data("ally_hero", "勇者", true, 200, 80, 100, 50, 40, 30, 25, 35, 101, 102, 103, 104, 105)
	var mage_bd := _make_battler_data("ally_mage", "魔導士", true, 120, 150, 100, 20, 18, 70, 60, 42, 201, 202, 203, 204, 205)
	var zero_bd := _make_battler_data("ally_zero", "ゼロ検証", true, 100, 0, 0, 10, 10, 10, 10, 10)
	var enemy_bd := _make_battler_data("enemy_slime", "スライム", false, 300, 50, 100, 45, 22, 15, 12, 28, 301, 302, 303, 304, 305)
	session.battler_db.battlers.append(hero_bd)
	session.battler_db.battlers.append(mage_bd)
	session.battler_db.battlers.append(zero_bd)
	session.battler_db.battlers.append(enemy_bd)

	var hero_st := _make_battler_state(hero_bd, BattleManager.BATTLE_TEAM_PLAYER)
	hero_st.change_hp_by_event(-50, false)  # 150 / 200 = 0.75
	hero_st.change_mp_by_event(-20)         # 60 / 80 = 0.75
	hero_st.change_tp_by_event(40.6)        # round -> 41, rate -> 0.406
	var mage_st := _make_battler_state(mage_bd, BattleManager.BATTLE_TEAM_PLAYER)
	var zero_st := _make_battler_state(zero_bd, BattleManager.BATTLE_TEAM_PLAYER)

	session.party = [hero_st, zero_st]
	session.reserve_actors["ally_mage"] = mage_st
	return session


func _run_all() -> void:
	_test_registry_and_helpers()
	_test_existing_var_extensions()
	_test_int_var_plus_all_sources()
	_test_float_var_plus_all_sources()
	_test_string_var_plus_all_sources()
	_test_var_plus_operations_and_backward_compat()
	await _test_runner_map_and_common_event_context()
	await _test_editor_ui_and_summaries()


func _test_registry_and_helpers() -> void:
	var n := MapEventCommand.COMMAND_TYPE_LIST.size()
	_assert(n >= 15, "COMMAND_TYPE_LIST にコマンドが登録されている")
	_assert(str(MapEventCommand.COMMAND_TYPE_LIST[12]["type"]) == MapEventCommand.TYPE_SET_INT_VAR_PLUS, "通常変数の操作＋ が13番目に配置されている")
	_assert(str(MapEventCommand.COMMAND_TYPE_LIST[13]["type"]) == MapEventCommand.TYPE_SET_FLOAT_VAR_PLUS, "小数点変数の操作＋ が14番目に配置されている")
	_assert(str(MapEventCommand.COMMAND_TYPE_LIST[14]["type"]) == MapEventCommand.TYPE_SET_STRING_VAR_PLUS, "文字列変数の操作＋ が15番目に配置されている")
	_assert(MapEventCommand.VAR_PLUS_BATTLER_STAT_OPTIONS.size() == 16, "能力値リストが16項目である")

	# 四捨五入ヘルパー検証
	_assert(MapEventCommand.round_float_to_int(2.4) == 2, "round_float_to_int(2.4) == 2")
	_assert(MapEventCommand.round_float_to_int(2.5) == 3, "round_float_to_int(2.5) == 3")
	_assert(MapEventCommand.round_float_to_int(-2.4) == -2, "round_float_to_int(-2.4) == -2")
	_assert(MapEventCommand.round_float_to_int(-2.5) == -3, "round_float_to_int(-2.5) == -3")
	_assert(MapEventCommand.round_float_to_int(NAN) == 0, "round_float_to_int(NAN) == 0")

	# 向き変換検証
	_assert(MapEventCommand.convert_direction_to_numpad(MapEventData.Direction.DOWN) == 2, "下 == 2")
	_assert(MapEventCommand.convert_direction_to_numpad(MapEventData.Direction.LEFT) == 4, "左 == 4")
	_assert(MapEventCommand.convert_direction_to_numpad(MapEventData.Direction.RIGHT) == 6, "右 == 6")
	_assert(MapEventCommand.convert_direction_to_numpad(MapEventData.Direction.UP) == 8, "上 == 8")

	# セルフ変数コンテキスト判定
	_assert(MapEventCommand.is_self_var_context_valid("map_1::ev_1"), "マップスコープは有効")
	_assert(not MapEventCommand.is_self_var_context_valid(""), "空スコープは無効")
	_assert(not MapEventCommand.is_self_var_context_valid("   "), "空白のみスコープは無効")


func _test_existing_var_extensions() -> void:
	var session := _build_test_session()
	var scope := "map_test_01::ev_01"
	session.set_float_var("1", 3.6)
	session.set_float_var("2", -2.5)
	session.set_self_int_var(scope, 2, 17)

	# 1-(1) 通常変数の操作: 小数点変数（四捨五入）
	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_INT_VAR,
		"var_key": "1",
		"operation": "set",
		"operand_type": "float_var",
		"other_var_key": "1",
	}, session, scope)
	_assert(session.get_int_var("1") == 4, "通常変数 = round(3.6) -> 4")

	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_INT_VAR,
		"var_key": "1",
		"operation": "add",
		"operand_type": "float_var",
		"other_var_key": "2",
	}, session, scope)
	_assert(session.get_int_var("1") == 1, "通常変数 4 + round(-2.5=-3) -> 1")

	# 1-(1) 通常変数の操作: セルフ変数（有効/無効コンテキスト）
	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_INT_VAR,
		"var_key": "2",
		"operation": "set",
		"operand_type": "self_int_var",
		"other_self_slot": 2,
	}, session, scope)
	_assert(session.get_int_var("2") == 17, "通常変数 = SelfIntVar[2] (有効コンテキスト) -> 17")

	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_INT_VAR,
		"var_key": "2",
		"operation": "set",
		"operand_type": "self_int_var",
		"other_self_slot": 2,
	}, session, "")
	_assert(session.get_int_var("2") == 0, "通常変数 = SelfIntVar[2] (無効コンテキスト) -> 0")

	# 1-(2) 小数点変数の操作: セルフ変数（有効/無効コンテキスト）
	session.set_float_var("3", 0.5)
	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_FLOAT_VAR,
		"var_key": "3",
		"operation": "add",
		"operand_type": "self_int_var",
		"other_self_slot": 2,
	}, session, scope)
	_assert_float(session.get_float_var("3"), 17.5, "小数点変数 0.5 + SelfIntVar[2](17) -> 17.5")

	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_FLOAT_VAR,
		"var_key": "3",
		"operation": "set",
		"operand_type": "self_int_var",
		"other_self_slot": 2,
	}, session, "")
	_assert_float(session.get_float_var("3"), 0.0, "小数点変数 = SelfIntVar[2] (無効コンテキスト) -> 0.0")

	# 1-(3) セルフ変数の操作: 小数点変数（四捨五入・有効/無効コンテキスト）
	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_SELF_INT_VAR,
		"slot": 3,
		"operation": "set",
		"operand_type": "float_var",
		"other_var_key": "1",
	}, session, scope)
	_assert(session.get_self_int_var(scope, 3) == 4, "セルフ変数[3] = round(3.6) -> 4")

	# 無効コンテキストでは安全にスキップされ、既存値を破壊しない
	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_SELF_INT_VAR,
		"slot": 3,
		"operation": "set",
		"operand_type": "float_var",
		"other_var_key": "2",
	}, session, "")
	_assert(session.get_self_int_var(scope, 3) == 4, "無効コンテキストでのセルフ変数操作は安全にスキップ")


func _test_int_var_plus_all_sources() -> void:
	var session := _build_test_session()
	var scope := "map_test_01::ev_npc"
	var enemy_bd := session.battler_db.get_battler_by_id("enemy_slime")
	var enemy_st := _make_battler_state(enemy_bd, BattleManager.BATTLE_TEAM_ENEMY, 1) # スロット2 (0-based 1)
	enemy_st.change_hp_by_event(-120, false) # 180 / 300
	var battle_ctx := {
		"battle_ally_states": [session.party[0]],
		"battle_enemy_states": [enemy_st],
		"battle_manager": null,
	}

	# アイテム個数
	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_INT_VAR_PLUS,
		"target_type": "int_var",
		"var_key": "1",
		"source_type": "item_count",
		"item_id": "item_potion",
	}, session, scope)
	_assert(session.get_int_var("1") == 7, "アイテム個数取得 == 7")

	# 非錬成装備個数（通常装備=3、錬成装備IDを指定しても0）
	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_INT_VAR_PLUS,
		"target_type": "int_var",
		"var_key": "1",
		"source_type": "equipment_count",
		"equipment_id": "eq_sword",
	}, session, scope)
	_assert(session.get_int_var("1") == 3, "非錬成装備個数取得 == 3")

	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_INT_VAR_PLUS,
		"target_type": "int_var",
		"var_key": "1",
		"source_type": "equipment_count",
		"equipment_id": "eq_forged_blade",
	}, session, scope)
	_assert(session.get_int_var("1") == 0, "装備の個数（非錬成のみ）に錬成装備IDを渡すと 0")

	# 錬成装備個数（錬成装備=2、非錬成装備IDを指定しても0）
	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_INT_VAR_PLUS,
		"target_type": "int_var",
		"var_key": "1",
		"source_type": "forged_equipment_count",
		"equipment_id": "eq_forged_blade",
	}, session, scope)
	_assert(session.get_int_var("1") == 2, "錬成装備個数取得 == 2")

	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_INT_VAR_PLUS,
		"target_type": "int_var",
		"var_key": "1",
		"source_type": "forged_equipment_count",
		"equipment_id": "eq_sword",
	}, session, scope)
	_assert(session.get_int_var("1") == 0, "錬成装備の個数に非錬成装備IDを渡すと 0")

	# 味方の16項目すべて検証
	var expected_hero := {
		"current_hp": 150,
		"current_mp": 60,
		"current_tp": 41,
		"max_hp": 200,
		"max_mp": 80,
		"max_tp": 100,
		"attack": 50,
		"defense": 40,
		"magic_attack": 30,
		"magic_defense": 25,
		"agility": 35,
		"custom_1": 101,
		"custom_2": 102,
		"custom_3": 103,
		"custom_4": 104,
		"custom_5": 105,
	}
	for stat_key: String in expected_hero.keys():
		MapEventCommand.apply_state_command({
			"type": MapEventCommand.TYPE_SET_INT_VAR_PLUS,
			"target_type": "int_var",
			"var_key": "1",
			"source_type": "ally_stat",
			"actor_id": "ally_hero",
			"stat_key": stat_key,
		}, session, scope)
		_assert(session.get_int_var("1") == int(expected_hero[stat_key]), "味方能力値 %s == %d (actual=%d)" % [stat_key, int(expected_hero[stat_key]), session.get_int_var("1")])

	# 控え味方も参照でき、敵IDは 0
	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_INT_VAR_PLUS,
		"target_type": "int_var",
		"var_key": "1",
		"source_type": "ally_stat",
		"actor_id": "ally_mage",
		"stat_key": "magic_attack",
	}, session, scope)
	_assert(session.get_int_var("1") == 70, "控え味方の魔法力 == 70")

	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_INT_VAR_PLUS,
		"target_type": "int_var",
		"var_key": "1",
		"source_type": "ally_stat",
		"actor_id": "enemy_slime",
		"stat_key": "max_hp",
	}, session, scope)
	_assert(session.get_int_var("1") == 0, "味方参照に敵IDを渡すと 0")

	# 戦闘バトラー（味方#1・敵#2・空き敵#1・非戦闘時）
	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_INT_VAR_PLUS,
		"target_type": "int_var",
		"var_key": "1",
		"source_type": "battle_battler_stat",
		"battler_team": "ally",
		"slot_index": 1,
		"stat_key": "current_hp",
	}, session, scope, battle_ctx)
	_assert(session.get_int_var("1") == 150, "戦闘バトラー 味方#1 現在HP == 150")

	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_INT_VAR_PLUS,
		"target_type": "int_var",
		"var_key": "1",
		"source_type": "battle_battler_stat",
		"battler_team": "enemy",
		"slot_index": 2,
		"stat_key": "current_hp",
	}, session, scope, battle_ctx)
	_assert(session.get_int_var("1") == 180, "戦闘バトラー 敵#2 現在HP == 180")

	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_INT_VAR_PLUS,
		"target_type": "int_var",
		"var_key": "1",
		"source_type": "battle_battler_stat",
		"battler_team": "enemy",
		"slot_index": 1,
		"stat_key": "current_hp",
	}, session, scope, battle_ctx)
	_assert(session.get_int_var("1") == 0, "戦闘バトラー 不在スロット 敵#1 -> 0")

	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_INT_VAR_PLUS,
		"target_type": "int_var",
		"var_key": "1",
		"source_type": "battle_battler_stat",
		"battler_team": "ally",
		"slot_index": 1,
		"stat_key": "current_hp",
	}, session, scope, {})
	_assert(session.get_int_var("1") == 0, "非戦闘時の戦闘バトラー参照 -> 0")

	# キャラクター情報（プレイヤー / このイベント / イベントID指定 / 存在しないID）
	var p_node := MapCharacterNode.new()
	p_node.grid_pos = Vector2i(3, 8)
	p_node.position = Vector2(3 * 32, 8 * 32)
	p_node.direction = MapEventData.Direction.UP # 8

	var ev_node := MapCharacterNode.new()
	ev_node.grid_pos = Vector2i(9, 4)
	ev_node.position = Vector2(9 * 32, 4 * 32)
	ev_node.direction = MapEventData.Direction.LEFT # 4

	var char_ctx := {
		"character_resolver": func(t_type: String, ev_id: String, ev_scope: String) -> Variant:
			if t_type == "player":
				return p_node
			if t_type == "this_event" and ev_scope.ends_with("::ev_npc"):
				return ev_node
			if t_type == "event_id" and ev_id == "ev_npc":
				return ev_node
			return null
	}
	for test_case: Dictionary in [
		{ "t": "player", "id": "", "prop": "map_x", "exp": 3 },
		{ "t": "player", "id": "", "prop": "map_y", "exp": 8 },
		{ "t": "player", "id": "", "prop": "direction", "exp": 8 },
		{ "t": "player", "id": "", "prop": "screen_x", "exp": 112 },
		{ "t": "player", "id": "", "prop": "screen_y", "exp": 272 },
		{ "t": "this_event", "id": "", "prop": "map_x", "exp": 9 },
		{ "t": "this_event", "id": "", "prop": "direction", "exp": 4 },
		{ "t": "event_id", "id": "ev_npc", "prop": "map_y", "exp": 4 },
		{ "t": "event_id", "id": "nonexistent", "prop": "map_x", "exp": 0 },
	]:
		MapEventCommand.apply_state_command({
			"type": MapEventCommand.TYPE_SET_INT_VAR_PLUS,
			"target_type": "int_var",
			"var_key": "1",
			"source_type": "character",
			"character_target_type": test_case["t"],
			"character_event_id": test_case["id"],
			"character_prop": test_case["prop"],
		}, session, scope, char_ctx)
		_assert(session.get_int_var("1") == int(test_case["exp"]), "キャラ情報 %s.%s == %d" % [test_case["t"], test_case["prop"], int(test_case["exp"])])
	p_node.free()
	ev_node.free()

	# その他（パーティ人数 / 所持金 / タイマー）
	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_INT_VAR_PLUS,
		"target_type": "int_var",
		"var_key": "1",
		"source_type": "other",
		"other_kind": "party_count",
	}, session, scope)
	_assert(session.get_int_var("1") == 2, "パーティ人数 == 2")

	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_INT_VAR_PLUS,
		"target_type": "int_var",
		"var_key": "1",
		"source_type": "other",
		"other_kind": "gold",
	}, session, scope)
	_assert(session.get_int_var("1") == 12345, "所持金 == 12345")

	# タイマー停止中 -> -1
	session.stop_timer()
	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_INT_VAR_PLUS,
		"target_type": "int_var",
		"var_key": "1",
		"source_type": "other",
		"other_kind": "timer",
	}, session, scope)
	_assert(session.get_int_var("1") == -1, "タイマー停止中 == -1")

	# タイマー稼働中（2分30秒 -> 150秒）
	session.start_timer(2, 30)
	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_INT_VAR_PLUS,
		"target_type": "int_var",
		"var_key": "1",
		"source_type": "other",
		"other_kind": "timer",
	}, session, scope)
	_assert(session.get_int_var("1") == 150, "タイマー2分30秒 == 150")

	# 受け取り先: セルフ通常変数（有効コンテキスト書き込み・無効コンテキストスキップ）
	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_INT_VAR_PLUS,
		"target_type": "self_int_var",
		"self_slot": 4,
		"source_type": "other",
		"other_kind": "gold",
	}, session, scope)
	_assert(session.get_self_int_var(scope, 4) == 12345, "通常変数＋ セルフ通常変数[4] への代入 == 12345")

	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_INT_VAR_PLUS,
		"target_type": "self_int_var",
		"self_slot": 4,
		"source_type": "other",
		"other_kind": "party_count",
	}, session, "")
	_assert(session.get_self_int_var(scope, 4) == 12345, "通常変数＋ 無効コンテキストでのセルフ通常変数書き込みはスキップ")


func _test_float_var_plus_all_sources() -> void:
	var session := _build_test_session()
	var enemy_bd := session.battler_db.get_battler_by_id("enemy_slime")
	var enemy_st := _make_battler_state(enemy_bd, BattleManager.BATTLE_TEAM_ENEMY, 0)
	enemy_st.change_hp_by_event(-150, false) # 150/300 = 0.5
	enemy_st.change_mp_by_event(-25)         # 25/50 = 0.5
	enemy_st.change_tp_by_event(25.0)        # 25/100 = 0.25
	var battle_ctx := {
		"battle_ally_states": [session.party[0], session.party[1]],
		"battle_enemy_states": [enemy_st],
	}

	# 味方 HP/MP/TP 割合
	for pair: Dictionary in [
		{ "key": "hp_rate", "exp": 0.75 },
		{ "key": "mp_rate", "exp": 0.75 },
		{ "key": "tp_rate", "exp": 0.406 },
	]:
		MapEventCommand.apply_state_command({
			"type": MapEventCommand.TYPE_SET_FLOAT_VAR_PLUS,
			"var_key": "1",
			"source_type": "ally_ratio",
			"actor_id": "ally_hero",
			"ratio_key": pair["key"],
		}, session, "")
		_assert_float(session.get_float_var("1"), float(pair["exp"]), "味方割合 %s" % pair["key"])

	# ゼロ除算ガード（max_mp=0, max_tp=0）
	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_FLOAT_VAR_PLUS,
		"var_key": "1",
		"source_type": "ally_ratio",
		"actor_id": "ally_zero",
		"ratio_key": "mp_rate",
	}, session, "")
	_assert_float(session.get_float_var("1"), 0.0, "最大MP=0のゼロ除算ガード -> 0.0")

	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_FLOAT_VAR_PLUS,
		"var_key": "1",
		"source_type": "ally_ratio",
		"actor_id": "ally_zero",
		"ratio_key": "tp_rate",
	}, session, "")
	_assert_float(session.get_float_var("1"), 0.0, "最大TP=0のゼロ除算ガード -> 0.0")

	# 戦闘バトラー 敵#1 割合 & 非戦闘時ガード
	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_FLOAT_VAR_PLUS,
		"var_key": "1",
		"source_type": "battle_battler_ratio",
		"battler_team": "enemy",
		"slot_index": 1,
		"ratio_key": "hp_rate",
	}, session, "", battle_ctx)
	_assert_float(session.get_float_var("1"), 0.5, "戦闘敵#1 HP割合 == 0.5")

	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_FLOAT_VAR_PLUS,
		"var_key": "1",
		"source_type": "battle_battler_ratio",
		"battler_team": "enemy",
		"slot_index": 1,
		"ratio_key": "tp_rate",
	}, session, "", battle_ctx)
	_assert_float(session.get_float_var("1"), 0.25, "戦闘敵#1 TP割合 == 0.25")

	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_FLOAT_VAR_PLUS,
		"var_key": "1",
		"source_type": "battle_battler_ratio",
		"battler_team": "enemy",
		"slot_index": 1,
		"ratio_key": "hp_rate",
	}, session, "", {})
	_assert_float(session.get_float_var("1"), 0.0, "非戦闘時の戦闘バトラー割合 -> 0.0")


func _test_string_var_plus_all_sources() -> void:
	var session := _build_test_session()

	# パーティ 1人目・2人目・不在スロット3人目
	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_STRING_VAR_PLUS,
		"var_key": "1",
		"source_type": "party_member_id",
		"slot_index": 1,
	}, session, "")
	_assert(session.get_string_var("1") == "ally_hero", "パーティ1人目ID == ally_hero")

	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_STRING_VAR_PLUS,
		"var_key": "1",
		"source_type": "party_member_id",
		"slot_index": 2,
	}, session, "")
	_assert(session.get_string_var("1") == "ally_zero", "パーティ2人目ID == ally_zero")

	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_STRING_VAR_PLUS,
		"var_key": "1",
		"source_type": "party_member_id",
		"slot_index": 3,
	}, session, "")
	_assert(session.get_string_var("1") == "", "パーティ不在スロット3 -> 空文字")

	# マップID
	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_STRING_VAR_PLUS,
		"var_key": "2",
		"source_type": "other",
		"other_kind": "map_id",
	}, session, "")
	_assert(session.get_string_var("2") == "map_test_01", "現在マップID == map_test_01")


func _test_runner_map_and_common_event_context() -> void:
	var session := _build_test_session()
	var ce := CommonEventData.new()
	ce.event_id = "ce_self_test"
	ce.display_name = "セルフ変数連携テスト"
	ce.commands = [
		{
			"type": MapEventCommand.TYPE_SET_INT_VAR_PLUS,
			"target_type": "self_int_var",
			"self_slot": 5,
			"source_type": "item_count",
			"item_id": "item_potion",
		},
		{
			"type": MapEventCommand.TYPE_SET_INT_VAR,
			"var_key": "10",
			"operation": "set",
			"operand_type": "self_int_var",
			"other_self_slot": 5,
		},
	]
	session.common_event_db.events.append(ce)

	var runner := MapEventRunner.new()
	root.add_child(runner)
	await process_frame

	# 1. マップイベントから呼び出されたコモンイベントではセルフ変数が有効
	var map_ev := MapEventData.new()
	map_ev.event_id = "ev_caller"
	map_ev.event_name = "呼出元"
	map_ev.commands = [
		{
			"type": MapEventCommand.TYPE_CALL_COMMON_EVENT,
			"common_event_id": "ce_self_test",
		}
	]
	await runner.run_event(map_ev, session, "map_test_01")
	var expected_scope := MapRuntimeSession.build_event_scope_key("map_test_01", "ev_caller")
	_assert(session.get_self_int_var(expected_scope, 5) == 7, "マップイベント→コモンイベントでセルフ変数[5]への書き込み有効")
	_assert(session.get_int_var("10") == 7, "マップイベント→コモンイベントでセルフ変数[5]の読み取り有効")

	# 2. マップ外コモンイベント実行ではセルフ変数書き込みはスキップ、読み取りは 0
	session.set_int_var("10", 99)
	await runner.run_common_event("ce_self_test", session, "")
	_assert(session.get_int_var("10") == 0, "マップ外コモンイベントではセルフ変数読み取りが 0")

	runner.queue_free()
	await process_frame


func _test_var_plus_operations_and_backward_compat() -> void:
	var session := _build_test_session()
	var scope := "map_test_01::ev_op_test"

	# 1. デフォルト値確認
	_assert(str(MapEventCommand.create_default(MapEventCommand.TYPE_SET_INT_VAR_PLUS).get("operation", "")) == "set", "通常変数の操作＋ default operation == set")
	_assert(str(MapEventCommand.create_default(MapEventCommand.TYPE_SET_FLOAT_VAR_PLUS).get("operation", "")) == "set", "小数点変数の操作＋ default operation == set")
	_assert(str(MapEventCommand.create_default(MapEventCommand.TYPE_SET_STRING_VAR_PLUS).get("operation", "")) == "set", "文字列変数の操作＋ default operation == set")

	# 2. 通常変数の操作＋（通常変数: add/sub/mul/div/mod/set、セルフ変数: add/無効コンテキストスキップ）
	session.set_int_var("1", 10)
	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_INT_VAR_PLUS,
		"target_type": "int_var",
		"var_key": "1",
		"operation": "add",
		"source_type": "item_count",
		"item_id": "item_potion", # 7
	}, session, scope)
	_assert(session.get_int_var("1") == 17, "通常変数＋ add: 10 + 7 == 17")

	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_INT_VAR_PLUS,
		"target_type": "int_var",
		"var_key": "1",
		"operation": "sub",
		"source_type": "equipment_count",
		"equipment_id": "eq_sword", # 3
	}, session, scope)
	_assert(session.get_int_var("1") == 14, "通常変数＋ sub: 17 - 3 == 14")

	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_INT_VAR_PLUS,
		"target_type": "int_var",
		"var_key": "1",
		"operation": "mul",
		"source_type": "forged_equipment_count",
		"equipment_id": "eq_forged_blade", # 2
	}, session, scope)
	_assert(session.get_int_var("1") == 28, "通常変数＋ mul: 14 * 2 == 28")

	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_INT_VAR_PLUS,
		"target_type": "int_var",
		"var_key": "1",
		"operation": "div",
		"source_type": "forged_equipment_count",
		"equipment_id": "eq_forged_blade", # 2
	}, session, scope)
	_assert(session.get_int_var("1") == 14, "通常変数＋ div: 28 / 2 == 14")

	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_INT_VAR_PLUS,
		"target_type": "int_var",
		"var_key": "1",
		"operation": "mod",
		"source_type": "equipment_count",
		"equipment_id": "eq_sword", # 3
	}, session, scope)
	_assert(session.get_int_var("1") == 2, "通常変数＋ mod: 14 % 3 == 2")

	# operation キー欠損（既存データ後方互換 -> 代入）
	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_INT_VAR_PLUS,
		"target_type": "int_var",
		"var_key": "1",
		"source_type": "item_count",
		"item_id": "item_potion", # 7
	}, session, scope)
	_assert(session.get_int_var("1") == 7, "通常変数＋ operation未指定（後方互換）-> 代入 7")

	# セルフ通常変数への加算 & 無効コンテキストスキップ
	session.set_self_int_var(scope, 1, 5)
	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_INT_VAR_PLUS,
		"target_type": "self_int_var",
		"self_slot": 1,
		"operation": "add",
		"source_type": "item_count",
		"item_id": "item_potion", # 7
	}, session, scope)
	_assert(session.get_self_int_var(scope, 1) == 12, "通常変数＋ セルフ通常変数[1] add: 5 + 7 == 12")

	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_INT_VAR_PLUS,
		"target_type": "self_int_var",
		"self_slot": 1,
		"operation": "add",
		"source_type": "item_count",
		"item_id": "item_potion",
	}, session, "")
	_assert(session.get_self_int_var(scope, 1) == 12, "通常変数＋ セルフ通常変数[1] 無効コンテキスト時はスキップ")

	# 3. 小数点変数の操作＋（add/sub/mul/div、ゼロ除算ガード、後方互換）
	session.set_float_var("1", 1.0)
	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_FLOAT_VAR_PLUS,
		"var_key": "1",
		"operation": "add",
		"source_type": "ally_ratio",
		"actor_id": "ally_hero",
		"ratio_key": "hp_rate", # 0.75
	}, session, scope)
	_assert_float(session.get_float_var("1"), 1.75, "小数点変数＋ add: 1.0 + 0.75 == 1.75")

	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_FLOAT_VAR_PLUS,
		"var_key": "1",
		"operation": "sub",
		"source_type": "ally_ratio",
		"actor_id": "ally_hero",
		"ratio_key": "mp_rate", # 0.75
	}, session, scope)
	_assert_float(session.get_float_var("1"), 1.0, "小数点変数＋ sub: 1.75 - 0.75 == 1.0")

	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_FLOAT_VAR_PLUS,
		"var_key": "1",
		"operation": "mul",
		"source_type": "ally_ratio",
		"actor_id": "ally_hero",
		"ratio_key": "hp_rate", # 0.75
	}, session, scope)
	_assert_float(session.get_float_var("1"), 0.75, "小数点変数＋ mul: 1.0 * 0.75 == 0.75")

	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_FLOAT_VAR_PLUS,
		"var_key": "1",
		"operation": "div",
		"source_type": "ally_ratio",
		"actor_id": "ally_hero",
		"ratio_key": "hp_rate", # 0.75
	}, session, scope)
	_assert_float(session.get_float_var("1"), 1.0, "小数点変数＋ div: 0.75 / 0.75 == 1.0")

	# ゼロ除算ガード（max_mp=0 -> ratio=0.0 で div しても現在値を維持）
	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_FLOAT_VAR_PLUS,
		"var_key": "1",
		"operation": "div",
		"source_type": "ally_ratio",
		"actor_id": "ally_zero",
		"ratio_key": "mp_rate", # 0.0
	}, session, scope)
	_assert_float(session.get_float_var("1"), 1.0, "小数点変数＋ div 0.0 はゼロ除算防止で現在値維持")

	# operation キー欠損（既存データ後方互換 -> 代入）
	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_FLOAT_VAR_PLUS,
		"var_key": "1",
		"source_type": "ally_ratio",
		"actor_id": "ally_hero",
		"ratio_key": "hp_rate", # 0.75
	}, session, scope)
	_assert_float(session.get_float_var("1"), 0.75, "小数点変数＋ operation未指定（後方互換）-> 代入 0.75")

	# 4. 文字列変数の操作＋（set/append/clear、後方互換）
	session.set_string_var("1", "prefix:")
	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_STRING_VAR_PLUS,
		"var_key": "1",
		"operation": "append",
		"source_type": "party_member_id",
		"slot_index": 1, # ally_hero
	}, session, scope)
	_assert(session.get_string_var("1") == "prefix:ally_hero", "文字列変数＋ append: prefix:ally_hero")

	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_STRING_VAR_PLUS,
		"var_key": "1",
		"operation": "clear",
		"source_type": "party_member_id",
		"slot_index": 1,
	}, session, scope)
	_assert(session.get_string_var("1") == "", "文字列変数＋ clear -> 空文字")

	# operation キー欠損（既存データ後方互換 -> 代入）
	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_STRING_VAR_PLUS,
		"var_key": "1",
		"source_type": "other",
		"other_kind": "map_id",
	}, session, scope)
	_assert(session.get_string_var("1") == "map_test_01", "文字列変数＋ operation未指定（後方互換）-> 代入 map_test_01")

	# 5. 回帰テスト: 小数点変数の微小な割合値での除算（1e-5 未満を0誤判定しない）
	session.set_float_var("9", 1.0)
	session.operate_float_var("9", "div", 0.000005)
	_assert_float(session.get_float_var("9"), 200000.0, "小数点変数 div 0.000005 == 200000.0", 0.1)

	# 6. 回帰テスト: operate_self_int_var_safe のスロットクランプ（範囲外 9 -> 5）と無効コンテキストガード
	session.set_self_int_var(scope, 5, 10)
	_assert(MapEventCommand.operate_self_int_var_safe(session, scope, 9, "add", 3), "operate_self_int_var_safe 有効コンテキスト == true")
	_assert(session.get_self_int_var(scope, 5) == 13, "operate_self_int_var_safe slot=9 は 5 にクランプされて加算 13")
	_assert(not MapEventCommand.operate_self_int_var_safe(session, "", 5, "set", 99), "operate_self_int_var_safe 無効コンテキスト == false")
	_assert(session.get_self_int_var(scope, 5) == 13, "operate_self_int_var_safe 無効コンテキストでは値変更されない")

	# 7. 回帰テスト: 文字列変数の操作 clear
	session.set_string_var("8", "keep_check")
	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_STRING_VAR,
		"var_key": "8",
		"operation": "clear",
		"operand_type": "string_var",
		"other_var_key": "1",
	}, session, scope)
	_assert(session.get_string_var("8") == "", "文字列変数の操作 clear -> 空文字")


func _test_editor_ui_and_summaries() -> void:
	var session := _build_test_session()
	var ctx := {
		"battler_db": session.battler_db,
		"skill_db": session.skill_db,
		"equipment_db": session.equipment_db,
	}

	var cmds: Array = [
		MapEventCommand.create_default(MapEventCommand.TYPE_SET_INT_VAR),
		MapEventCommand.create_default(MapEventCommand.TYPE_SET_FLOAT_VAR),
		MapEventCommand.create_default(MapEventCommand.TYPE_SET_SELF_INT_VAR),
		MapEventCommand.create_default(MapEventCommand.TYPE_SET_INT_VAR_PLUS),
		MapEventCommand.create_default(MapEventCommand.TYPE_SET_FLOAT_VAR_PLUS),
		MapEventCommand.create_default(MapEventCommand.TYPE_SET_STRING_VAR_PLUS),
	]
	cmds[0]["operand_type"] = "float_var"
	cmds[1]["operand_type"] = "self_int_var"
	cmds[2]["operand_type"] = "float_var"

	for c in cmds:
		var s := MapEventCommand.format_summary(c, ctx)
		_assert(not s.is_empty() and not s.begins_with("◆不明"), "要約生成OK: %s" % s)

	var editor := MapEventCommandEditor.new()
	root.add_child(editor)
	await process_frame
	editor.open_for_command_list("テスト", cmds, false, {
		"battler_db": session.battler_db,
		"skill_db": session.skill_db,
		"equipment_db": session.equipment_db,
	})
	for i in range(cmds.size()):
		editor._selected_idx = i
		editor._rebuild_detail()
	_assert(true, "MapEventCommandEditor で拡張3種＋新規3種の詳細UI生成がエラーなく完了")
	editor.hide()
	editor.queue_free()
	await process_frame
