extends SceneTree

## ダメージ計算式改変 ＆ 数式スクリプト機能追加 包括テスト

var _pass_count: int = 0
var _fail_count: int = 0


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_pass_count += 1
		print("  [PASS] %s" % msg)
	else:
		_fail_count += 1
		push_error("  [FAIL] %s" % msg)
		print("  [FAIL] %s" % msg)


func _assert_eq_int(actual: int, expected: int, msg: String) -> void:
	_assert(actual == expected, "%s (actual=%d, expected=%d)" % [msg, actual, expected])


func _assert_near(actual: float, expected: float, msg: String, eps: float = 1e-5) -> void:
	_assert(absf(actual - expected) <= eps, "%s (actual=%.5f, expected=%.5f)" % [msg, actual, expected])


func _initialize() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	print("=== Damage Formula & Formula Script Comprehensive Test ===")
	_test_system_db_and_skill_db_properties()
	await _test_new_damage_formula_critical_and_dual_wield()
	await _test_formula_operators_functions_and_references()
	await _test_damage_scripts_and_dual_wield_and_fallback()
	await _test_hit_and_critical_rate_scripts()
	await _test_status_inflict_and_duration_scripts()
	await _test_cost_keywords_and_gold_var_multipliers()
	await _test_item_scripts_and_consumed_multipliers()
	_test_skill_serialization_roundtrip()
	await _test_editor_ui_fields()

	print("=== Summary: PASS=%d, FAIL=%d ===" % [_pass_count, _fail_count])
	quit(0 if _fail_count == 0 else 1)


func _make_battler(id: String, dname: String, is_ally: bool) -> BattlerData:
	var b := BattlerData.new()
	b.battler_id = id
	b.display_name = dname
	b.is_ally = is_ally
	b.level = 10
	b.initial_level = 10
	b.max_level = 99
	b.max_hp = 5000
	b.max_mp = 500
	b.max_tp = 100
	b.attack = 100
	b.defense = 40
	b.magic_attack = 80
	b.magic_defense = 30
	b.agility = 60
	b.custom_stat_1 = 11
	b.custom_stat_2 = 22
	b.custom_stat_3 = 33
	b.custom_stat_4 = 44
	b.custom_stat_5 = 55
	b.hit_rate = 1.0
	b.evasion_rate = 0.0
	b.critical_rate = 0.0
	b.guard_rate = 0.0
	b.base_ep = 99
	return b


func _step_to_command(bm: BattleManager, max_steps: int = 20) -> void:
	for _i in range(max_steps):
		if bm.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND:
			return
		await process_frame


func _make_bm(sys: GameSystemDatabase) -> BattleManager:
	var bm := BattleManager.new()
	bm.auto_finish_presentation = true
	bm.set_random_seed(12345)
	if sys != null:
		sys.agility_atb_variance = 0.0
		bm.game_system_database = sys
	root.add_child(bm)
	return bm


func _test_system_db_and_skill_db_properties() -> void:
	print("--- 1. SystemDB & SkillDB properties & clamping ---")
	var sys := GameSystemDatabase.new()
	_assert_near(sys.attack_power_multiplier, 2.0, "攻撃力倍率 デフォルト = 2.0")
	_assert_near(sys.defense_power_multiplier, 1.0, "防御力倍率 デフォルト = 1.0")
	_assert_near(sys.critical_power_multiplier, 2.0, "会心時威力倍率 デフォルト = 2.0")
	_assert_near(sys.critical_defense_multiplier, 1.0, "会心時防御力倍率 デフォルト = 1.0")
	_assert_near(sys.dual_wield_power_multiplier, 0.5, "二刀流時威力倍率 デフォルト = 0.5")

	sys.attack_power_multiplier = 0.1
	_assert_near(sys.attack_power_multiplier, 0.5, "攻撃力倍率 下限クランプ = 0.5")
	sys.attack_power_multiplier = 9.9
	_assert_near(sys.attack_power_multiplier, 4.0, "攻撃力倍率 上限クランプ = 4.0")

	sys.defense_power_multiplier = 0.0
	_assert_near(sys.defense_power_multiplier, 0.25, "防御力倍率 下限クランプ = 0.25")
	sys.defense_power_multiplier = 9.9
	_assert_near(sys.defense_power_multiplier, 4.0, "防御力倍率 上限クランプ = 4.0")

	sys.critical_power_multiplier = 0.5
	_assert_near(sys.critical_power_multiplier, 1.0, "会心時威力倍率 下限クランプ = 1.0")
	sys.critical_power_multiplier = 9.9
	_assert_near(sys.critical_power_multiplier, 6.0, "会心時威力倍率 上限クランプ = 6.0")

	sys.critical_defense_multiplier = -1.0
	_assert_near(sys.critical_defense_multiplier, 0.0, "会心時防御力倍率 下限クランプ = 0.0")
	sys.critical_defense_multiplier = 2.0
	_assert_near(sys.critical_defense_multiplier, 1.0, "会心時防御力倍率 上限クランプ = 1.0")

	sys.dual_wield_power_multiplier = -0.5
	_assert_near(sys.dual_wield_power_multiplier, 0.0, "二刀流時威力倍率 下限クランプ = 0.0")
	sys.dual_wield_power_multiplier = 2.5
	_assert_near(sys.dual_wield_power_multiplier, 1.0, "二刀流時威力倍率 上限クランプ = 1.0")

	var sk := SkillData.new()
	sk.base_power = 45
	sk.mp_base_power = 12
	sk.tp_base_power = 8
	sk.hp_damage_script = "a.atk * 2"
	sk.mp_damage_script = "a.mat"
	sk.tp_damage_script = "10"
	_assert(typeof(sk.base_power) == TYPE_INT, "HP固定ダメージは整数型")
	_assert(typeof(sk.mp_base_power) == TYPE_INT, "MP固定ダメージは整数型")
	_assert(typeof(sk.tp_base_power) == TYPE_INT, "TP固定ダメージは整数型")

	var act := sk.to_battle_action(1, PackedInt32Array([2]))
	_assert_eq_int(act.base_power, 45, "BattleActionへbase_powerが引き継がれる")
	_assert_eq_int(act.mp_base_power, 12, "BattleActionへmp_base_powerが引き継がれる")
	_assert_eq_int(act.tp_base_power, 8, "BattleActionへtp_base_power(整数)が引き継がれる")
	_assert(act.hp_damage_script == "a.atk * 2", "BattleActionへhp_damage_scriptが引き継がれる")
	_assert(act.mp_damage_script == "a.mat", "BattleActionへmp_damage_scriptが引き継がれる")
	_assert(act.tp_damage_script == "10", "BattleActionへtp_damage_scriptが引き継がれる")


func _test_new_damage_formula_critical_and_dual_wield() -> void:
	print("--- 2. New damage formula, critical rates & dual wield ---")
	# 2a. 通常時: 20 + (100*2.5 - (40*1.5)*0.5) * 1.5 = 20 + (250 - 30)*1.5 = 350
	var sys := GameSystemDatabase.new()
	sys.attack_power_multiplier = 2.5
	sys.defense_power_multiplier = 1.5
	sys.critical_power_multiplier = 3.0
	sys.critical_defense_multiplier = 1.0
	sys.dual_wield_power_multiplier = 0.6

	var bm := _make_bm(sys)
	var hero := _make_battler("hero", "勇者", true)
	hero.agility = 100
	var enemy := _make_battler("enemy", "敵", false)
	enemy.agility = 10
	bm.start_battle([hero], [enemy])
	await _step_to_command(bm)
	var actor_id := bm.get_active_actor_id()
	var enemy_id := bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0]
	var cap: Array = []
	bm.action_executed.connect(func(r: Dictionary) -> void: cap.append(r))

	var sk := SkillData.new()
	sk.action_type = BattleAction.ACTION_TYPE_SKILL_PHYSICAL
	sk.damage_type = BattleAction.DAMAGE_TYPE_PHYSICAL
	sk.attack_power_multiplier = 1.5
	sk.defense_power_multiplier = 0.5
	sk.base_power = 20
	sk.hp_damage_variance = 0.0
	sk.can_critical = false
	bm.submit_action(sk.to_battle_action(actor_id, PackedInt32Array([enemy_id])))
	await process_frame
	_assert_eq_int(-int(cap[-1]["targets"][0]["hp_delta"]), 350, "通常新ダメージ式: 20 + (100*2.5 - (40*1.5)*0.5)*1.5 = 350")
	bm.queue_free()

	# 2b. クリティカル時 (会心時防御力倍率 = 1.0 vs 0.0)
	var sys_c1 := GameSystemDatabase.new()
	sys_c1.attack_power_multiplier = 2.0
	sys_c1.defense_power_multiplier = 1.0
	sys_c1.critical_power_multiplier = 3.0
	sys_c1.critical_defense_multiplier = 1.0
	var bm_c1 := _make_bm(sys_c1)
	bm_c1.start_battle([hero], [enemy])
	await _step_to_command(bm_c1)
	var cap_c1: Array = []
	bm_c1.action_executed.connect(func(r: Dictionary) -> void: cap_c1.append(r))
	var sk_crit := SkillData.new()
	sk_crit.action_type = BattleAction.ACTION_TYPE_SKILL_PHYSICAL
	sk_crit.damage_type = BattleAction.DAMAGE_TYPE_PHYSICAL
	sk_crit.attack_power_multiplier = 1.0
	sk_crit.defense_power_multiplier = 1.0
	sk_crit.base_power = 10
	sk_crit.hp_damage_variance = 0.0
	sk_crit.can_critical = true
	sk_crit.skill_critical_rate = 1.0
	# 10 + (100*(2*3) - (40*(1*3*1))*1.0)*1.0 = 10 + (600 - 120) = 490
	bm_c1.submit_action(sk_crit.to_battle_action(bm_c1.get_active_actor_id(), PackedInt32Array([bm_c1.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0]])))
	await process_frame
	_assert_eq_int(-int(cap_c1[-1]["targets"][0]["hp_delta"]), 490, "会心(防御倍率1.0): 10 + (100*6 - 40*3) = 490")
	bm_c1.queue_free()

	var sys_c0 := GameSystemDatabase.new()
	sys_c0.attack_power_multiplier = 2.0
	sys_c0.defense_power_multiplier = 1.0
	sys_c0.critical_power_multiplier = 2.0
	sys_c0.critical_defense_multiplier = 0.0 # 防御無視
	var bm_c0 := _make_bm(sys_c0)
	bm_c0.start_battle([hero], [enemy])
	await _step_to_command(bm_c0)
	var cap_c0: Array = []
	bm_c0.action_executed.connect(func(r: Dictionary) -> void: cap_c0.append(r))
	# 10 + (100*(2*2) - (40*(1*2*0))*1.0)*1.0 = 10 + 400 = 410
	bm_c0.submit_action(sk_crit.to_battle_action(bm_c0.get_active_actor_id(), PackedInt32Array([bm_c0.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0]])))
	await process_frame
	_assert_eq_int(-int(cap_c0[-1]["targets"][0]["hp_delta"]), 410, "会心(防御倍率0.0=防御無視): 10 + 100*4 = 410")
	bm_c0.queue_free()

	# 2c. 二刀流補正（右手=1.0, 左手=dual_wield_power_multiplier, 左手単体装備=1.0）
	var hero_dw := _make_battler("hero_dw", "二刀流", true)
	hero_dw.agility = 100
	hero_dw.attack = 50
	hero_dw.weapon_equipable_slot_ids = PackedStringArray(["right_hand", "left_hand"])
	var wr := EquipmentData.new()
	wr.equipment_id = "w_r"
	wr.equipment_category = EquipmentData.EQUIPMENT_CATEGORY_WEAPON
	wr.equipable_slot_ids = PackedStringArray(["right_hand"])
	var wl := EquipmentData.new()
	wl.equipment_id = "w_l"
	wl.equipment_category = EquipmentData.EQUIPMENT_CATEGORY_WEAPON
	wl.equipable_slot_ids = PackedStringArray(["left_hand"])

	var enemy_0def := _make_battler("e0", "標的", false)
	enemy_0def.defense = 0
	enemy_0def.agility = 10

	var sys_dw := GameSystemDatabase.new()
	sys_dw.dual_wield_power_multiplier = 0.6
	var bm_dw := _make_bm(sys_dw)
	var st_dw := BattlerState.new()
	st_dw.initialize_from_data(hero_dw, 1, BattleManager.BATTLE_TEAM_PLAYER)
	st_dw.equip_item("right_hand", wr)
	st_dw.equip_item("left_hand", wl)
	bm_dw.start_battle_with_party_states([st_dw], [enemy_0def])
	await _step_to_command(bm_dw)
	var cap_dw: Array = []
	bm_dw.action_executed.connect(func(r: Dictionary) -> void: cap_dw.append(r))
	var sk_dw := SkillData.new()
	sk_dw.action_type = BattleAction.ACTION_TYPE_SKILL_PHYSICAL
	sk_dw.damage_type = BattleAction.DAMAGE_TYPE_PHYSICAL
	sk_dw.attack_power_multiplier = 1.0
	sk_dw.defense_power_multiplier = 0.0
	sk_dw.hp_damage_variance = 0.0
	sk_dw.can_critical = false
	sk_dw.affected_by_weapon = true
	sk_dw.repeat_by_weapon_count = true
	bm_dw.submit_action(sk_dw.to_battle_action(st_dw.get_instance_id(), PackedInt32Array([bm_dw.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0]])))
	await process_frame
	var hits_dw: Array = cap_dw[-1]["targets"]
	_assert_eq_int(-int(hits_dw[0]["hp_delta"]), 100, "二刀流(倍率0.6): 右手は常に1.0倍 (100)")
	_assert_eq_int(-int(hits_dw[1]["hp_delta"]), 60, "二刀流(倍率0.6): 左手は0.6倍 (60)")
	bm_dw.queue_free()

	# 左手のみ1本装備（非二刀流）-> 等倍(100)
	var bm_single_l := _make_bm(sys_dw)
	var st_sl := BattlerState.new()
	st_sl.initialize_from_data(hero_dw, 1, BattleManager.BATTLE_TEAM_PLAYER)
	st_sl.equip_item("left_hand", wl)
	bm_single_l.start_battle_with_party_states([st_sl], [enemy_0def])
	await _step_to_command(bm_single_l)
	var cap_sl: Array = []
	bm_single_l.action_executed.connect(func(r: Dictionary) -> void: cap_sl.append(r))
	bm_single_l.submit_action(sk_dw.to_battle_action(st_sl.get_instance_id(), PackedInt32Array([bm_single_l.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0]])))
	await process_frame
	_assert_eq_int(-int(cap_sl[-1]["targets"][0]["hp_delta"]), 100, "武器1本のみ(左手単独)は非二刀流扱いで等倍 (100)")
	bm_single_l.queue_free()

	# 二刀流倍率 = 0.0 -> 左手は0ダメージ
	var sys_dw0 := GameSystemDatabase.new()
	sys_dw0.dual_wield_power_multiplier = 0.0
	var bm_dw0 := _make_bm(sys_dw0)
	var st_dw0 := BattlerState.new()
	st_dw0.initialize_from_data(hero_dw, 1, BattleManager.BATTLE_TEAM_PLAYER)
	st_dw0.equip_item("right_hand", wr)
	st_dw0.equip_item("left_hand", wl)
	bm_dw0.start_battle_with_party_states([st_dw0], [enemy_0def])
	await _step_to_command(bm_dw0)
	var cap_dw0: Array = []
	bm_dw0.action_executed.connect(func(r: Dictionary) -> void: cap_dw0.append(r))
	bm_dw0.submit_action(sk_dw.to_battle_action(st_dw0.get_instance_id(), PackedInt32Array([bm_dw0.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0]])))
	await process_frame
	_assert_eq_int(-int(cap_dw0[-1]["targets"][0]["hp_delta"]), 100, "二刀流(倍率0.0): 右手=100")
	_assert_eq_int(-int(cap_dw0[-1]["targets"][1]["hp_delta"]), 0, "二刀流(倍率0.0): 左手=0")
	bm_dw0.queue_free()


func _eval_hp_script(
		expr: String,
		sys: GameSystemDatabase,
		int_vars: Dictionary = {},
		float_vars: Dictionary = {},
		gold_val: int = 0,
		crit: bool = false) -> int:
	var bm := _make_bm(sys)
	bm.set_party_resources(gold_val, {}, false)
	bm.set_runtime_int_vars(int_vars)
	bm.set_runtime_float_vars(float_vars)
	var hero := _make_battler("a", "発動者", true)
	hero.agility = 100
	var enemy := _make_battler("b", "対象", false)
	enemy.agility = 10
	enemy.level = 7
	enemy.max_hp = 4000
	enemy.max_mp = 300
	enemy.max_tp = 80
	enemy.attack = 75
	enemy.defense = 40
	enemy.magic_attack = 65
	enemy.magic_defense = 25
	enemy.custom_stat_1 = 1
	enemy.custom_stat_2 = 2
	enemy.custom_stat_3 = 3
	enemy.custom_stat_4 = 4
	enemy.custom_stat_5 = 5

	var st_a := BattlerState.new()
	st_a.initialize_from_data(hero, 1, BattleManager.BATTLE_TEAM_PLAYER)
	st_a.apply_damage(1000) # hp=4000, mhp=5000
	st_a.apply_mp_change(-100) # mp=400, mmp=500
	st_a.add_tp(25.0) # tp=25, mtp=100

	bm.start_battle_with_party_states([st_a], [enemy])
	await _step_to_command(bm)
	var en_id := bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0]
	var cap: Array = []
	bm.action_executed.connect(func(r: Dictionary) -> void: cap.append(r))

	var sk := SkillData.new()
	sk.action_type = BattleAction.ACTION_TYPE_SKILL_PHYSICAL
	sk.damage_type = BattleAction.DAMAGE_TYPE_PHYSICAL
	sk.attack_power_multiplier = 0.0
	sk.base_power = 777 # フォールバック検出用の目印値
	sk.hp_damage_variance = 0.0
	sk.can_critical = crit
	sk.skill_critical_rate = 1.0 if crit else 0.0
	sk.hp_damage_script = expr
	bm.submit_action(sk.to_battle_action(st_a.get_instance_id(), PackedInt32Array([en_id])))
	await process_frame
	var dmg := -int(cap[-1]["targets"][0]["hp_delta"])
	bm.queue_free()
	return dmg


func _test_formula_operators_functions_and_references() -> void:
	print("--- 3. Formula operators, precedence, 0-div, functions & all references ---")
	var sys := GameSystemDatabase.new()
	sys.attack_power_multiplier = 2.0
	sys.defense_power_multiplier = 1.0
	sys.critical_power_multiplier = 2.5
	sys.critical_defense_multiplier = 0.5

	# 優先順位・単項マイナス・剰余
	_assert_eq_int(await _eval_hp_script("2 + 3 * 4", sys), 14, "演算子優先順位: 2 + 3 * 4 = 14")
	_assert_eq_int(await _eval_hp_script("(2 + 3) * 4", sys), 20, "括弧優先: (2 + 3) * 4 = 20")
	_assert_eq_int(await _eval_hp_script("150 + -a.atk", sys), 50, "単項マイナス: 150 + -a.atk(100) = 50")
	_assert_eq_int(await _eval_hp_script("17 % 5", sys), 2, "剰余演算子: 17 % 5 = 2")

	# 0除算対策 (/ と %)
	_assert_eq_int(await _eval_hp_script("100 / 0", sys), 0, "0除算(/): 100 / 0 = 0")
	_assert_eq_int(await _eval_hp_script("100 % 0", sys), 0, "0剰余(%): 100 % 0 = 0")
	_assert_eq_int(await _eval_hp_script("50 + (100 / (a.atk - 100))", sys), 50, "動的0除算: 50 + 100/0 = 50")

	# 関数6種
	_assert_eq_int(await _eval_hp_script("max(12, 34)", sys), 34, "max(12, 34) = 34")
	_assert_eq_int(await _eval_hp_script("min(12, 34)", sys), 12, "min(12, 34) = 12")
	_assert_eq_int(await _eval_hp_script("clamp(150, 0, 100)", sys), 100, "clamp(150, 0, 100) = 100")
	_assert_eq_int(await _eval_hp_script("floor(19.9)", sys), 19, "floor(19.9) = 19")
	_assert_eq_int(await _eval_hp_script("round(19.6)", sys), 20, "round(19.6) = 20")
	_assert_eq_int(await _eval_hp_script("abs(-42)", sys), 42, "abs(-42) = 42")

	# 共通参照 (a.* / b.*)
	# a: level=10, hp=4000, mp=400, tp=25, mhp=5000, mmp=500, mtp=100, atk=100, def=40, mat/mag=80, mdf/reg=30, agi/spd=100, cus1..5=11+22+33+44+55=165
	_assert_eq_int(await _eval_hp_script("a.level + b.level", sys), 17, "level参照: 10 + 7 = 17")
	_assert_eq_int(await _eval_hp_script("a.hp / 100 + a.mhp / 100", sys), 90, "hp / mhp参照: 40 + 50 = 90")
	_assert_eq_int(await _eval_hp_script("a.mp / 10 + a.mmp / 10", sys), 90, "mp / mmp参照: 40 + 50 = 90")
	_assert_eq_int(await _eval_hp_script("a.tp + a.mtp", sys), 125, "tp / mtp参照: 25 + 100 = 125")
	_assert_eq_int(await _eval_hp_script("a.mat + a.mag + a.mdf + a.reg + a.agi + a.spd", sys), 80 + 80 + 30 + 30 + 100 + 100, "別名参照 (mat/mag, mdf/reg, agi/spd)")
	_assert_eq_int(await _eval_hp_script("a.cus1 + a.cus2 + a.cus3 + a.cus4 + a.cus5 + b.cus1 + b.cus2 + b.cus3 + b.cus4 + b.cus5", sys), 165 + 15, "カスタム能力値 cus1〜cus5 参照")

	# V[id], F[id], gold
	var iv := { "1": 30, "bonus": 15 }
	var fv := { "1": 1.5, "rate": 2.5 }
	_assert_eq_int(await _eval_hp_script("V[1] + V[bonus] + floor(F[1] * 10) + floor(F[rate] * 10) + gold / 10", sys, iv, fv, 500), 30 + 15 + 15 + 25 + 50, "V[id], F[id], gold 参照")

	# ダメージ計算専用 atkrate / defrate（通常 vs 会心）
	# 通常: atkrate=2.0, defrate=1.0 -> 100*2.0 - 40*1.0 = 160
	_assert_eq_int(await _eval_hp_script("a.atk * atkrate - b.def * defrate", sys, {}, {}, 0, false), 160, "通常時 atkrate(2.0) / defrate(1.0) -> 160")
	# 会心: atkrate=2.0*2.5=5.0, defrate=1.0*2.5*0.5=1.25 -> 100*5.0 - 40*1.25 = 450
	_assert_eq_int(await _eval_hp_script("a.atk * atkrate - b.def * defrate", sys, {}, {}, 0, true), 450, "会心時 atkrate(5.0) / defrate(1.25) -> 450")


func _test_damage_scripts_and_dual_wield_and_fallback() -> void:
	print("--- 4. Damage scripts (HP/MP/TP), dual-wield post-apply & error fallback ---")
	var sys := GameSystemDatabase.new()
	sys.dual_wield_power_multiplier = 0.5

	# エラー時フォールバック（目印の base_power=777 が適用されること）
	_assert_eq_int(await _eval_hp_script("a.atk + * 2", sys), 777, "構文エラー時はクラッシュせず既存処理(777)へフォールバック")
	_assert_eq_int(await _eval_hp_script("undefined_var + 10", sys), 777, "未定義識別子時は既存処理(777)へフォールバック")
	_assert_eq_int(await _eval_hp_script("turn + 10", sys), 777, "ダメージ計算でモード外識別子(turn)使用時は既存処理(777)へフォールバック")

	# 二刀流時：スクリプト戻り値の後段で二刀流時威力倍率を掛ける（HP/MP/TPすべて検証）
	var hero := _make_battler("dw_sc", "二刀流術士", true)
	hero.agility = 100
	hero.weapon_equipable_slot_ids = PackedStringArray(["right_hand", "left_hand"])
	var wr := EquipmentData.new()
	wr.equipment_id = "w_r"
	wr.equipment_category = EquipmentData.EQUIPMENT_CATEGORY_WEAPON
	wr.equipable_slot_ids = PackedStringArray(["right_hand"])
	var wl := EquipmentData.new()
	wl.equipment_id = "w_l"
	wl.equipment_category = EquipmentData.EQUIPMENT_CATEGORY_WEAPON
	wl.equipable_slot_ids = PackedStringArray(["left_hand"])
	var enemy := _make_battler("en_sc", "敵", false)
	enemy.agility = 10
	var st_en := BattlerState.new()
	st_en.initialize_from_data(enemy, 2, BattleManager.BATTLE_TEAM_ENEMY)

	var bm := _make_bm(sys)
	var st_h := BattlerState.new()
	st_h.initialize_from_data(hero, 1, BattleManager.BATTLE_TEAM_PLAYER)
	st_h.equip_item("right_hand", wr)
	st_h.equip_item("left_hand", wl)
	bm.start_battle_with_party_states([st_h], [enemy])
	await _step_to_command(bm)
	var en_id := bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0]
	var en_st := bm.get_battler_state(en_id)
	en_st.add_tp(80.0) # TPダメージ観測用

	var cap: Array = []
	bm.action_executed.connect(func(r: Dictionary) -> void: cap.append(r))
	var sk := SkillData.new()
	sk.action_type = BattleAction.ACTION_TYPE_SKILL_PHYSICAL
	sk.damage_type = BattleAction.DAMAGE_TYPE_PHYSICAL
	sk.attack_power_multiplier = 0.0
	sk.base_power = 0
	sk.hp_damage_variance = 0.0
	sk.mp_damage_variance = 0.0
	sk.tp_damage_variance = 0.0
	sk.can_critical = false
	sk.affected_by_weapon = true
	sk.repeat_by_weapon_count = true
	sk.hp_damage_script = "100"
	sk.mp_damage_script = "40"
	sk.tp_damage_script = "20"
	bm.submit_action(sk.to_battle_action(st_h.get_instance_id(), PackedInt32Array([en_id])))
	await process_frame
	var hits: Array = cap[-1]["targets"]
	_assert_eq_int(-int(hits[0]["hp_delta"]), 100, "HPスクリプト+二刀流: 右手はそのまま100")
	_assert_eq_int(-int(hits[1]["hp_delta"]), 50, "HPスクリプト+二刀流: 左手は後段で0.5倍 -> 50")
	_assert_eq_int(-int(hits[0]["mp_delta"]), 40, "MPスクリプト+二刀流: 右手はそのまま40")
	_assert_eq_int(-int(hits[1]["mp_delta"]), 20, "MPスクリプト+二刀流: 左手は後段で0.5倍 -> 20")
	_assert_near(-float(hits[0]["tp_damage_delta"]), 20.0, "TPスクリプト+二刀流: 右手はそのまま20.0")
	_assert_near(-float(hits[1]["tp_damage_delta"]), 10.0, "TPスクリプト+二刀流: 左手は後段で0.5倍 -> 10.0")
	bm.queue_free()


func _test_hit_and_critical_rate_scripts() -> void:
	print("--- 5. Hit rate & critical rate scripts ---")
	# 5a. 命中率スクリプト: 対象回避率1.0でもスクリプトが 1.0 を返せば必中、0.0 なら必ミス
	var sys := GameSystemDatabase.new()
	sys.hit_rate_script = "clamp(skillhit + a.hit - b.eva + success - b.hit + a.eva, 1, 1)"
	var bm := _make_bm(sys)
	var hero := _make_battler("h_hit", "射手", true)
	hero.agility = 100
	hero.hit_rate = 0.5
	var enemy := _make_battler("e_hit", "回避王", false)
	enemy.agility = 10
	enemy.evasion_rate = 1.0
	bm.start_battle([hero], [enemy])
	await _step_to_command(bm)
	var cap: Array = []
	bm.action_executed.connect(func(r: Dictionary) -> void: cap.append(r))
	var sk := SkillData.new()
	sk.action_type = BattleAction.ACTION_TYPE_SKILL_PHYSICAL
	sk.damage_type = BattleAction.DAMAGE_TYPE_PHYSICAL
	sk.base_power = 50
	sk.attack_power_multiplier = 0.0
	sk.hp_damage_variance = 0.0
	sk.success_rate = 0.5
	sk.affected_by_hit_rate = true
	sk.can_critical = false
	var h_id := bm.get_active_actor_id()
	var e_id := bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0]
	bm.submit_action(sk.to_battle_action(h_id, PackedInt32Array([e_id])))
	await process_frame
	_assert(not bool(cap[-1]["targets"][0]["is_missed"]), "命中率スクリプトで1.0を返すと回避率100%対象にも命中する")
	bm.queue_free()

	# 命中率スクリプトで 0 を返す -> ミス
	var sys_miss := GameSystemDatabase.new()
	sys_miss.hit_rate_script = "0"
	var bm_miss := _make_bm(sys_miss)
	enemy.evasion_rate = 0.0
	bm_miss.start_battle([hero], [enemy])
	await _step_to_command(bm_miss)
	var cap_m: Array = []
	bm_miss.action_executed.connect(func(r: Dictionary) -> void: cap_m.append(r))
	bm_miss.submit_action(sk.to_battle_action(bm_miss.get_active_actor_id(), PackedInt32Array([bm_miss.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0]])))
	await process_frame
	_assert(bool(cap_m[-1]["targets"][0]["is_missed"]), "命中率スクリプトで0を返すとミスになる")
	bm_miss.queue_free()

	# 命中率スクリプト構文エラー -> 既存計算へフォールバック (success=1.0, hit=1.0, eva=0.0 -> 命中)
	var sys_herr := GameSystemDatabase.new()
	sys_herr.hit_rate_script = "bad_ident + ("
	var bm_herr := _make_bm(sys_herr)
	hero.hit_rate = 1.0
	sk.success_rate = 1.0
	bm_herr.start_battle([hero], [enemy])
	await _step_to_command(bm_herr)
	var cap_he: Array = []
	bm_herr.action_executed.connect(func(r: Dictionary) -> void: cap_he.append(r))
	bm_herr.submit_action(sk.to_battle_action(bm_herr.get_active_actor_id(), PackedInt32Array([bm_herr.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0]])))
	await process_frame
	_assert(not bool(cap_he[-1]["targets"][0]["is_missed"]), "命中率スクリプトエラー時は既存命中計算へフォールバックして命中")
	bm_herr.queue_free()

	# 5b. クリティカル率スクリプト
	var sys_cri := GameSystemDatabase.new()
	sys_cri.critical_rate_script = "clamp(skillcri + a.cri + b.cri + a.cev + b.cev + 1, 0, 1)"
	var bm_cri := _make_bm(sys_cri)
	hero.critical_rate = 0.0
	bm_cri.start_battle([hero], [enemy])
	await _step_to_command(bm_cri)
	var cap_c: Array = []
	bm_cri.action_executed.connect(func(r: Dictionary) -> void: cap_c.append(r))
	sk.can_critical = true
	sk.skill_critical_rate = 0.0
	bm_cri.submit_action(sk.to_battle_action(bm_cri.get_active_actor_id(), PackedInt32Array([bm_cri.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0]])))
	await process_frame
	_assert(bool(cap_c[-1]["targets"][0]["is_critical"]), "クリティカル率スクリプトで1を返すと会心率0%でも確定クリティカル")
	bm_cri.queue_free()

	var sys_nocri := GameSystemDatabase.new()
	sys_nocri.critical_rate_script = "0"
	var bm_nc := _make_bm(sys_nocri)
	bm_nc.start_battle([hero], [enemy])
	await _step_to_command(bm_nc)
	var cap_nc: Array = []
	bm_nc.action_executed.connect(func(r: Dictionary) -> void: cap_nc.append(r))
	sk.skill_critical_rate = 1.0
	bm_nc.submit_action(sk.to_battle_action(bm_nc.get_active_actor_id(), PackedInt32Array([bm_nc.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0]])))
	await process_frame
	_assert(not bool(cap_nc[-1]["targets"][0]["is_critical"]), "クリティカル率スクリプトで0を返すとスキル会心率100%でもクリティカルしない")
	bm_nc.queue_free()


func _test_status_inflict_and_duration_scripts() -> void:
	print("--- 6. Status inflict rate & duration scripts ---")
	var status_db := StatusEffectDatabase.new()
	var st_poison := StatusEffectData.new()
	st_poison.status_id = "poison"
	st_poison.display_name = "毒"
	st_poison.is_debuff = true
	st_poison.min_duration = 3
	st_poison.max_duration = 3
	status_db.status_effects = [st_poison]

	var hero := _make_battler("h_st", "術師", true)
	hero.agility = 100
	var enemy := _make_battler("e_st", "標的", false)
	enemy.agility = 10

	var inf := StatusInflictEntry.new()
	inf.status_id = "poison"
	inf.chance = 1.0
	var sk := SkillData.new()
	sk.action_type = BattleAction.ACTION_TYPE_BUFF_DEBUFF
	sk.damage_type = BattleAction.DAMAGE_TYPE_OTHER
	sk.affected_by_hit_rate = false
	sk.success_rate = 1.0
	sk.status_inflicts = [inf]

	# 6a. 状態付与率スクリプト: success * 0 -> 100%状態でも付与されない
	var sys_no := GameSystemDatabase.new()
	sys_no.status_inflict_rate_script = "success * 0"
	var bm_no := _make_bm(sys_no)
	bm_no.status_effect_database = status_db
	bm_no.start_battle([hero], [enemy])
	await _step_to_command(bm_no)
	var e_id1 := bm_no.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0]
	bm_no.submit_action(sk.to_battle_action(bm_no.get_active_actor_id(), PackedInt32Array([e_id1])))
	await process_frame
	_assert(not bm_no.get_battler_state(e_id1).has_status_effect("poison"), "状態付与率スクリプト(success * 0)で付与が阻止される")
	bm_no.queue_free()

	# 6b. 状態ターン数スクリプト: turn + 2 -> 3ターンが5ターンになる
	var sys_dur := GameSystemDatabase.new()
	sys_dur.status_inflict_rate_script = "success"
	sys_dur.status_duration_script = "turn + 2"
	var bm_dur := _make_bm(sys_dur)
	bm_dur.status_effect_database = status_db
	bm_dur.start_battle([hero], [enemy])
	await _step_to_command(bm_dur)
	var cap_d: Array = []
	bm_dur.action_executed.connect(func(r: Dictionary) -> void: cap_d.append(r))
	var e_id2 := bm_dur.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0]
	bm_dur.submit_action(sk.to_battle_action(bm_dur.get_active_actor_id(), PackedInt32Array([e_id2])))
	await process_frame
	var applied_turns: Array = cap_d[-1]["targets"][0]["applied_status_turns"]
	_assert(applied_turns.size() == 1 and int(applied_turns[0]) == 5, "状態ターン数スクリプト(turn + 2)で3ターン→5ターンになる (turns=%s)" % [str(applied_turns)])
	bm_dur.queue_free()

	# 6c. 状態ターン数スクリプト構文エラー -> フォールバックして元の3ターンで付与
	var sys_derr := GameSystemDatabase.new()
	sys_derr.status_duration_script = "unknown_token * 9"
	var bm_de := _make_bm(sys_derr)
	bm_de.status_effect_database = status_db
	bm_de.start_battle([hero], [enemy])
	await _step_to_command(bm_de)
	var cap_de: Array = []
	bm_de.action_executed.connect(func(r: Dictionary) -> void: cap_de.append(r))
	var e_id3 := bm_de.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0]
	bm_de.submit_action(sk.to_battle_action(bm_de.get_active_actor_id(), PackedInt32Array([e_id3])))
	await process_frame
	var fallback_turns: Array = cap_de[-1]["targets"][0]["applied_status_turns"]
	_assert(fallback_turns.size() == 1 and int(fallback_turns[0]) == 3, "状態ターン数スクリプトエラー時は既存持続ターン(3)へフォールバック (turns=%s)" % [str(fallback_turns)])
	bm_de.queue_free()


func _find_spinbox_by_label(node: Node, label_prefix: String) -> SpinBox:
	if node == null:
		return null
	if node is HBoxContainer or node is VBoxContainer:
		var matched := false
		for c in node.get_children():
			if c is Label and (c as Label).text.begins_with(label_prefix):
				matched = true
			elif matched and c is SpinBox:
				return c as SpinBox
	for c in node.get_children():
		var found := _find_spinbox_by_label(c, label_prefix)
		if found != null:
			return found
	return null


func _find_lineedit_by_label(node: Node, label_prefix: String) -> LineEdit:
	if node == null:
		return null
	if node is VBoxContainer or node is HBoxContainer:
		var matched := false
		for c in node.get_children():
			if c is Label and (c as Label).text.begins_with(label_prefix):
				matched = true
			elif matched and c is LineEdit:
				return c as LineEdit
	for c in node.get_children():
		var found := _find_lineedit_by_label(c, label_prefix)
		if found != null:
			return found
	return null


func _test_editor_ui_fields() -> void:
	print("--- 7. Editor UI verification (SystemDB & SkillDB) ---")
	var scene: PackedScene = load("res://editor/scenes/database_editor_scene.tscn")
	_assert(scene != null, "database_editor_scene.tscn ロード成功")
	var ed := scene.instantiate() as Control
	root.add_child(ed)
	await process_frame

	# システムDBタブ項目確認
	ed._rebuild_system_detail()
	await process_frame
	var s_atk := _find_spinbox_by_label(ed._system_detail_box, "攻撃力倍率")
	var s_def := _find_spinbox_by_label(ed._system_detail_box, "防御力倍率")
	var s_cri := _find_spinbox_by_label(ed._system_detail_box, "会心時威力倍率")
	var s_cdef := _find_spinbox_by_label(ed._system_detail_box, "会心時防御力倍率")
	var s_dw := _find_spinbox_by_label(ed._system_detail_box, "二刀流時威力倍率")
	_assert(s_atk != null and absf(s_atk.step - 0.01) < 1e-6 and absf(s_atk.min_value - 0.5) < 1e-6 and absf(s_atk.max_value - 4.0) < 1e-6, "システムUI: 攻撃力倍率 (0.5〜4.0, step 0.01)")
	_assert(s_def != null and absf(s_def.step - 0.01) < 1e-6 and absf(s_def.min_value - 0.25) < 1e-6 and absf(s_def.max_value - 4.0) < 1e-6, "システムUI: 防御力倍率 (0.25〜4.0, step 0.01)")
	_assert(s_cri != null and absf(s_cri.step - 0.01) < 1e-6 and absf(s_cri.min_value - 1.0) < 1e-6 and absf(s_cri.max_value - 6.0) < 1e-6, "システムUI: 会心時威力倍率 (1.0〜6.0, step 0.01)")
	_assert(s_cdef != null and absf(s_cdef.step - 0.01) < 1e-6 and absf(s_cdef.min_value - 0.0) < 1e-6 and absf(s_cdef.max_value - 1.0) < 1e-6, "システムUI: 会心時防御力倍率 (0.0〜1.0, step 0.01)")
	_assert(s_dw != null and absf(s_dw.step - 0.01) < 1e-6 and absf(s_dw.min_value - 0.0) < 1e-6 and absf(s_dw.max_value - 1.0) < 1e-6, "システムUI: 二刀流時威力倍率 (0.0〜1.0, step 0.01)")

	_assert(_find_lineedit_by_label(ed._system_detail_box, "命中率スクリプト") != null, "システムUI: 命中率スクリプト入力欄あり")
	_assert(_find_lineedit_by_label(ed._system_detail_box, "クリティカル率スクリプト") != null, "システムUI: クリティカル率スクリプト入力欄あり")
	_assert(_find_lineedit_by_label(ed._system_detail_box, "状態付与率スクリプト") != null, "システムUI: 状態付与率スクリプト入力欄あり")
	_assert(_find_lineedit_by_label(ed._system_detail_box, "状態ターン数スクリプト") != null, "システムUI: 状態ターン数スクリプト入力欄あり")

	# スキルDBタブ（使用スキルおよびアイテム）確認
	var usable_idx := -1
	var item_idx := -1
	for i in range(ed._skill_db.skills.size()):
		var sk: SkillData = ed._skill_db.skills[i]
		if sk != null and sk.action_type != 7 and sk.action_type != 8 and usable_idx < 0:
			usable_idx = i
		if sk != null and sk.action_type == 7 and item_idx < 0:
			item_idx = i
	_assert(usable_idx >= 0, "使用スキルがスキルDBに存在する")
	_assert(item_idx >= 0, "アイテムがスキルDBに存在する")

	for target_pair in [[usable_idx, "使用スキル"], [item_idx, "アイテム"]]:
		var idx: int = target_pair[0]
		var kind_label: String = target_pair[1]
		if idx < 0:
			continue
		ed._selected_skill_idx = idx
		ed._rebuild_skill_detail()
		await process_frame
		var sp_hp := _find_spinbox_by_label(ed._skill_detail_box, "固定ダメージ")
		var sp_mp := _find_spinbox_by_label(ed._skill_detail_box, "MP固定ダメージ")
		var sp_tp := _find_spinbox_by_label(ed._skill_detail_box, "TP固定ダメージ")
		_assert(sp_hp != null and absf(sp_hp.step - 1.0) < 1e-6, "%sUI: 固定ダメージ (整数SpinBox)" % kind_label)
		_assert(sp_mp != null and absf(sp_mp.step - 1.0) < 1e-6, "%sUI: MP固定ダメージ (整数SpinBox)" % kind_label)
		_assert(sp_tp != null and absf(sp_tp.step - 1.0) < 1e-6, "%sUI: TP固定ダメージ (整数SpinBox)" % kind_label)

		_assert(_find_spinbox_by_label(ed._skill_detail_box, "HPダメージ消費金額倍率") != null, "%sUI: HPダメージ消費金額倍率あり" % kind_label)
		_assert(_find_spinbox_by_label(ed._skill_detail_box, "MPダメージ消費金額倍率") != null, "%sUI: MPダメージ消費金額倍率あり" % kind_label)
		_assert(_find_spinbox_by_label(ed._skill_detail_box, "TPダメージ消費金額倍率") != null, "%sUI: TPダメージ消費金額倍率あり" % kind_label)
		_assert(_find_spinbox_by_label(ed._skill_detail_box, "HPダメージ消費変数値倍率") != null, "%sUI: HPダメージ消費変数値倍率あり" % kind_label)
		_assert(_find_spinbox_by_label(ed._skill_detail_box, "MPダメージ消費変数値倍率") != null, "%sUI: MPダメージ消費変数値倍率あり" % kind_label)
		_assert(_find_spinbox_by_label(ed._skill_detail_box, "TPダメージ消費変数値倍率") != null, "%sUI: TPダメージ消費変数値倍率あり" % kind_label)

		for sc_label in ["HPダメージスクリプト", "MPダメージスクリプト", "TPダメージスクリプト"]:
			var le := _find_lineedit_by_label(ed._skill_detail_box, sc_label)
			_assert(le != null, "%sUI: %s入力欄あり" % [kind_label, sc_label])
			if le != null:
				# 2列GridContainerの中ではなくフル幅VBoxContainer直下に配置されていること
				var box_parent := le.get_parent()
				var outer_parent := box_parent.get_parent() if box_parent != null else null
				_assert(not (outer_parent is GridContainer), "%sUI: %sが2列グリッド外で1行フル幅配置されている" % [kind_label, sc_label])

	ed.queue_free()


func _test_cost_keywords_and_gold_var_multipliers() -> void:
	print("--- 7. Cost keywords (hpcost/mpcost/tpcost/goldcost/variablecost) & gold/var multipliers ---")
	var sys := GameSystemDatabase.new()
	var bm := _make_bm(sys)
	bm.set_party_resources(500, {}, true)
	bm.set_runtime_int_vars({ "charge": 40 })
	var hero := _make_battler("h_cost", "コスト術師", true)
	hero.agility = 100
	var enemy := _make_battler("e_cost", "標的", false)
	enemy.agility = 10
	enemy.defense = 0

	var st_h := BattlerState.new()
	st_h.initialize_from_data(hero, 1, BattleManager.BATTLE_TEAM_PLAYER)
	st_h.add_tp(50.0)
	bm.start_battle_with_party_states([st_h], [enemy])
	await _step_to_command(bm)
	var en_id := bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0]
	var en_st := bm.get_battler_state(en_id)
	en_st.add_tp(80.0)
	var cap: Array = []
	bm.action_executed.connect(func(r: Dictionary) -> void: cap.append(r))

	# 7a. ダメージスクリプトで hpcost / mpcost / tpcost / goldcost / variablecost を参照
	var sk := SkillData.new()
	sk.action_type = BattleAction.ACTION_TYPE_SKILL_PHYSICAL
	sk.damage_type = BattleAction.DAMAGE_TYPE_PHYSICAL
	sk.attack_power_multiplier = 0.0
	sk.hp_damage_variance = 0.0
	sk.mp_damage_variance = 0.0
	sk.tp_damage_variance = 0.0
	sk.can_critical = false
	sk.hp_cost = 30
	sk.mp_cost = 20
	sk.tp_cost = 10.0
	sk.gold_cost = 100
	sk.var_cost_key = "charge"
	sk.var_cost = 15
	sk.hp_damage_script = "hpcost + mpcost * 2 + tpcost * 3 + goldcost + variablecost * 4"
	# 30 + 40 + 30 + 100 + 60 = 260
	bm.submit_action(sk.to_battle_action(st_h.get_instance_id(), PackedInt32Array([en_id])))
	await process_frame
	_assert_eq_int(-int(cap[-1]["targets"][0]["hp_delta"]), 260, "コスト専用変数5種合算: 30 + 20*2 + 10*3 + 100 + 15*4 = 260")
	_assert_eq_int(bm.get_party_gold(), 400, "消費金額100Gが正しく控除された (残り400G)")
	_assert_eq_int(int(bm.get_runtime_int_vars().get("charge", -1)), 25, "消費変数15が正しく控除された (残り25)")
	bm.queue_free()

	# 7b. 使用スキルの消費金額倍率・消費変数値倍率 6項目（HP / MP / TP）
	var bm2 := _make_bm(sys)
	bm2.set_party_resources(500, {}, true)
	bm2.set_runtime_int_vars({ "charge": 40 })
	var st_h2 := BattlerState.new()
	st_h2.initialize_from_data(hero, 1, BattleManager.BATTLE_TEAM_PLAYER)
	bm2.start_battle_with_party_states([st_h2], [enemy])
	await _step_to_command(bm2)
	var en_id2 := bm2.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0]
	bm2.get_battler_state(en_id2).add_tp(90.0)
	var cap2: Array = []
	bm2.action_executed.connect(func(r: Dictionary) -> void: cap2.append(r))

	var sk2 := SkillData.new()
	_assert_near(sk2.hp_damage_consumed_gold_multiplier, 0.0, "HPダメージ消費金額倍率 デフォルト = 0.0")
	_assert_near(sk2.mp_damage_consumed_gold_multiplier, 0.0, "MPダメージ消費金額倍率 デフォルト = 0.0")
	_assert_near(sk2.tp_damage_consumed_gold_multiplier, 0.0, "TPダメージ消費金額倍率 デフォルト = 0.0")
	_assert_near(sk2.hp_damage_consumed_var_multiplier, 0.0, "HPダメージ消費変数値倍率 デフォルト = 0.0")
	_assert_near(sk2.mp_damage_consumed_var_multiplier, 0.0, "MPダメージ消費変数値倍率 デフォルト = 0.0")
	_assert_near(sk2.tp_damage_consumed_var_multiplier, 0.0, "TPダメージ消費変数値倍率 デフォルト = 0.0")

	sk2.action_type = BattleAction.ACTION_TYPE_SKILL_PHYSICAL
	sk2.damage_type = BattleAction.DAMAGE_TYPE_PHYSICAL
	sk2.attack_power_multiplier = 0.0
	sk2.base_power = 0
	sk2.hp_damage_variance = 0.0
	sk2.mp_damage_variance = 0.0
	sk2.tp_damage_variance = 0.0
	sk2.can_critical = false
	sk2.gold_cost = 100
	sk2.var_cost_key = "charge"
	sk2.var_cost = 20
	sk2.hp_damage_consumed_gold_multiplier = 1.5 # 150
	sk2.hp_damage_consumed_var_multiplier = 2.0  # 40 -> 合計 190
	sk2.mp_damage_consumed_gold_multiplier = 0.5 # 50
	sk2.mp_damage_consumed_var_multiplier = 1.0  # 20 -> 合計 70
	sk2.tp_damage_consumed_gold_multiplier = 0.2 # 20
	sk2.tp_damage_consumed_var_multiplier = 0.5  # 10 -> 合計 30.0
	bm2.submit_action(sk2.to_battle_action(st_h2.get_instance_id(), PackedInt32Array([en_id2])))
	await process_frame
	var t2: Dictionary = cap2[-1]["targets"][0]
	_assert_eq_int(-int(t2["hp_delta"]), 190, "使用スキル HP消費金額/変数値倍率: 100*1.5 + 20*2.0 = 190")
	_assert_eq_int(-int(t2["mp_delta"]), 70, "使用スキル MP消費金額/変数値倍率: 100*0.5 + 20*1.0 = 70")
	_assert_near(-float(t2["tp_damage_delta"]), 30.0, "使用スキル TP消費金額/変数値倍率: 100*0.2 + 20*0.5 = 30.0")
	bm2.queue_free()


func _test_item_scripts_and_consumed_multipliers() -> void:
	print("--- 8. Item damage scripts (HP/MP/TP) & consumed gold/var multipliers ---")
	var sys := GameSystemDatabase.new()
	var hero := _make_battler("h_it", "道具使い", true)
	hero.agility = 100
	var enemy := _make_battler("e_it", "標的", false)
	enemy.agility = 10

	# 8a. 攻撃アイテム: HP/MP/TPダメージスクリプト + コスト変数参照
	var bm := _make_bm(sys)
	bm.set_party_resources(500, { "it_bomb": 5 }, true)
	bm.set_runtime_int_vars({ "charge": 30 })
	bm.start_battle([hero], [enemy])
	await _step_to_command(bm)
	var h_id := bm.get_active_actor_id()
	var e_id := bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0]
	bm.get_battler_state(e_id).add_tp(60.0)
	var cap: Array = []
	bm.action_executed.connect(func(r: Dictionary) -> void: cap.append(r))

	var it_sc := SkillData.new()
	it_sc.skill_id = "it_bomb"
	it_sc.action_type = BattleAction.ACTION_TYPE_ITEM
	it_sc.damage_type = BattleAction.DAMAGE_TYPE_OTHER
	it_sc.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	it_sc.hp_damage_variance = 0.0
	it_sc.mp_damage_variance = 0.0
	it_sc.tp_damage_variance = 0.0
	it_sc.gold_cost = 50
	it_sc.var_cost_key = "charge"
	it_sc.var_cost = 10
	it_sc.hp_damage_script = "a.atk + goldcost * 2 + variablecost * 3" # 100 + 100 + 30 = 230
	it_sc.mp_damage_script = "goldcost + variablecost" # 50 + 10 = 60
	it_sc.tp_damage_script = "variablecost * 2" # 20.0
	bm.submit_action(it_sc.to_battle_action(h_id, PackedInt32Array([e_id])))
	await process_frame
	var t_sc: Dictionary = cap[-1]["targets"][0]
	_assert_eq_int(-int(t_sc["hp_delta"]), 230, "攻撃アイテム HPダメージスクリプト: 100 + 50*2 + 10*3 = 230")
	_assert_eq_int(-int(t_sc["mp_delta"]), 60, "攻撃アイテム MPダメージスクリプト: 50 + 10 = 60")
	_assert_near(-float(t_sc["tp_damage_delta"]), 20.0, "攻撃アイテム TPダメージスクリプト: 10*2 = 20.0")
	bm.queue_free()

	# 8b. 攻撃アイテム: 消費金額倍率・消費変数値倍率（スクリプト空欄）
	var bm2 := _make_bm(sys)
	bm2.set_party_resources(500, { "it_coin": 5 }, true)
	bm2.set_runtime_int_vars({ "charge": 30 })
	bm2.start_battle([hero], [enemy])
	await _step_to_command(bm2)
	var h_id2 := bm2.get_active_actor_id()
	var e_id2 := bm2.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0]
	bm2.get_battler_state(e_id2).add_tp(60.0)
	var cap2: Array = []
	bm2.action_executed.connect(func(r: Dictionary) -> void: cap2.append(r))

	var it_mul := SkillData.new()
	it_mul.skill_id = "it_coin"
	it_mul.action_type = BattleAction.ACTION_TYPE_ITEM
	it_mul.damage_type = BattleAction.DAMAGE_TYPE_OTHER
	it_mul.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	it_mul.base_power = 20
	it_mul.gold_cost = 80
	it_mul.var_cost_key = "charge"
	it_mul.var_cost = 10
	it_mul.hp_damage_consumed_gold_multiplier = 1.0 # 20 + 80 + 20 = 120
	it_mul.hp_damage_consumed_var_multiplier = 2.0
	it_mul.mp_damage_consumed_gold_multiplier = 0.5 # 40 + 5 = 45
	it_mul.mp_damage_consumed_var_multiplier = 0.5
	it_mul.tp_damage_consumed_var_multiplier = 1.5  # 15.0
	bm2.submit_action(it_mul.to_battle_action(h_id2, PackedInt32Array([e_id2])))
	await process_frame
	var t_mul: Dictionary = cap2[-1]["targets"][0]
	_assert_eq_int(-int(t_mul["hp_delta"]), 120, "攻撃アイテム HP消費金額/変数値倍率: 20 + 80*1.0 + 10*2.0 = 120")
	_assert_eq_int(-int(t_mul["mp_delta"]), 45, "攻撃アイテム MP消費金額/変数値倍率: 80*0.5 + 10*0.5 = 45")
	_assert_near(-float(t_mul["tp_damage_delta"]), 15.0, "攻撃アイテム TP消費変数値倍率: 10*1.5 = 15.0")
	bm2.queue_free()

	# 8c. 回復アイテム: HP/MP/TPスクリプト + スクリプトエラー時フォールバック
	var bm3 := _make_bm(sys)
	bm3.set_party_resources(500, { "it_elixir": 5 }, true)
	var st_h3 := BattlerState.new()
	st_h3.initialize_from_data(hero, 1, BattleManager.BATTLE_TEAM_PLAYER)
	st_h3.apply_damage(1000)
	st_h3.apply_mp_change(-200)
	bm3.start_battle_with_party_states([st_h3], [enemy])
	await _step_to_command(bm3)
	var cap3: Array = []
	bm3.action_executed.connect(func(r: Dictionary) -> void: cap3.append(r))

	var it_heal := SkillData.new()
	it_heal.skill_id = "it_elixir"
	it_heal.action_type = BattleAction.ACTION_TYPE_ITEM
	it_heal.damage_type = BattleAction.DAMAGE_TYPE_OTHER
	it_heal.target_scope = SkillData.TARGET_SCOPE_SELF
	it_heal.base_power = 99 # フォールバック確認用
	it_heal.hp_damage_variance = 0.0
	it_heal.mp_damage_variance = 0.0
	it_heal.tp_damage_variance = 0.0
	it_heal.hp_damage_script = "invalid + * syntax" # フォールバック -> 99回復
	it_heal.mp_damage_script = "a.mat + 20" # 80 + 20 = 100回復
	it_heal.tp_damage_script = "25" # 25.0回復
	bm3.submit_action(it_heal.to_battle_action(st_h3.get_instance_id(), PackedInt32Array([st_h3.get_instance_id()])))
	await process_frame
	var t_hl: Dictionary = cap3[-1]["targets"][0]
	_assert_eq_int(int(t_hl["hp_delta"]), 99, "回復アイテム HPスクリプトエラー時は既存固定ダメージ(99)へフォールバック")
	_assert_eq_int(int(t_hl["mp_delta"]), 100, "回復アイテム MPスクリプトで100回復")
	_assert_near(float(t_hl["tp_damage_delta"]), 25.0, "回復アイテム TPスクリプトで25.0回復")
	bm3.queue_free()


func _test_skill_serialization_roundtrip() -> void:
	print("--- 9. SkillDatabase serialization roundtrip ---")
	var tmp_path := "user://tmp_test_damage_formula_skill_db.tres"
	var db := SkillDatabase.new()
	var s := SkillData.new()
	s.skill_id = "sk_ser"
	s.action_type = BattleAction.ACTION_TYPE_ITEM
	s.hp_damage_consumed_gold_multiplier = 1.25
	s.mp_damage_consumed_gold_multiplier = 0.75
	s.tp_damage_consumed_gold_multiplier = 0.5
	s.hp_damage_consumed_var_multiplier = 2.5
	s.mp_damage_consumed_var_multiplier = 1.5
	s.tp_damage_consumed_var_multiplier = 0.25
	s.hp_damage_script = "a.atk + goldcost"
	s.mp_damage_script = "b.mmp * 0.1 + variablecost"
	s.tp_damage_script = "hpcost + mpcost + tpcost"
	db.skills = [s]

	var save_err := ResourceSaver.save(db, tmp_path)
	_assert(save_err == OK, "SkillDatabase 一時保存成功")
	var loaded := ResourceLoader.load(tmp_path, "", ResourceLoader.CACHE_MODE_IGNORE) as SkillDatabase
	_assert(loaded != null and loaded.skills.size() == 1, "SkillDatabase 再読み込み成功")
	if loaded != null and loaded.skills.size() == 1:
		var ls: SkillData = loaded.skills[0]
		_assert_near(ls.hp_damage_consumed_gold_multiplier, 1.25, "再読込: hp_damage_consumed_gold_multiplier")
		_assert_near(ls.mp_damage_consumed_gold_multiplier, 0.75, "再読込: mp_damage_consumed_gold_multiplier")
		_assert_near(ls.tp_damage_consumed_gold_multiplier, 0.5, "再読込: tp_damage_consumed_gold_multiplier")
		_assert_near(ls.hp_damage_consumed_var_multiplier, 2.5, "再読込: hp_damage_consumed_var_multiplier")
		_assert_near(ls.mp_damage_consumed_var_multiplier, 1.5, "再読込: mp_damage_consumed_var_multiplier")
		_assert_near(ls.tp_damage_consumed_var_multiplier, 0.25, "再読込: tp_damage_consumed_var_multiplier")
		_assert(ls.hp_damage_script == "a.atk + goldcost", "再読込: hp_damage_script")
		_assert(ls.mp_damage_script == "b.mmp * 0.1 + variablecost", "再読込: mp_damage_script")
		_assert(ls.tp_damage_script == "hpcost + mpcost + tpcost", "再読込: tp_damage_script")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_path))
