extends SceneTree

var _passed: int = 0
var _failed: int = 0

func _assert_true(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % label)
	else:
		_failed += 1
		printerr("[FAIL] %s" % label)

func _assert_near(actual: float, expected: float, label: String, eps: float = 1e-6) -> void:
	if absf(actual - expected) <= eps:
		_passed += 1
		print("[PASS] %s (actual=%.6f, expected=%.6f)" % [label, actual, expected])
	else:
		_failed += 1
		printerr("[FAIL] %s (actual=%.6f, expected=%.6f)" % [label, actual, expected])

func _assert_eq_int(actual: int, expected: int, label: String) -> void:
	if actual == expected:
		_passed += 1
		print("[PASS] %s (actual=%d, expected=%d)" % [label, actual, expected])
	else:
		_failed += 1
		printerr("[FAIL] %s (actual=%d, expected=%d)" % [label, actual, expected])

func _init() -> void:
	print("=== StatResistanceCalculator & BattlerState ユニットテスト開始 ===")
	_test_stat_modifier_phases()
	_test_element_resistance_bands()
	_test_battler_state_integration()
	_test_battle_manager_damage_integration()
	print("=== 結果: PASS=%d / FAIL=%d ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)

func _test_stat_modifier_phases() -> void:
	print("--- 1. 汎用ステータス補正テスト ---")

	# 増加補正: +50% と +50% -> 2.0倍
	var mods_add := [
		{"rate": 0.5},
		{"rate": 0.5},
	]
	var res_add: Dictionary = StatResistanceCalculator.calculate_stat_detailed(100.0, mods_add, 0.0)
	_assert_near(res_add["add_rate"], 2.0, "増加補正 +50% + +50% の add_rate = 2.0")
	_assert_near(res_add["mul_rate"], 1.0, "増加補正のみの mul_rate = 1.0")
	_assert_near(res_add["final_value"], 200.0, "増加補正 100 * 2.0 = 200")

	# 減少・減衰補正: 20%低下(0.8) と 30%低下(0.7) -> 0.56倍
	var mods_mul := [
		{"multiplier": 0.8},
		{"multiplier": 0.7},
	]
	var res_mul: Dictionary = StatResistanceCalculator.calculate_stat_detailed(100.0, mods_mul, 0.0)
	_assert_near(res_mul["add_rate"], 1.0, "減少補正のみの add_rate = 1.0")
	_assert_near(res_mul["mul_rate"], 0.56, "減少補正 0.8 * 0.7 = 0.56")
	_assert_near(res_mul["final_value"], 56.0, "減少補正 100 * 0.56 = 56")

	# 重複減衰の連続性（-50% × 3 でも 0 以下にならず 0.125 倍）
	var mods_decay := [{"rate": -0.5}, {"rate": -0.5}, {"rate": -0.5}]
	_assert_near(StatResistanceCalculator.calculate_stat(100.0, mods_decay, 0.0), 12.5, "減衰 -50%×3 -> 12.5（0以下に反転しない）")

	# 混在 + 順序非依存性（可換性）+ 固定値減算 + minCap
	var mods_order_a := [
		{"rate": 0.5},
		{"rate": -0.2},
		{"flat": -15.0},
		{"multiplier": 0.7},
	]
	var mods_order_b := [
		{"flat": -15.0},
		{"multiplier": 0.7},
		{"rate": 0.5},
		{"rate": -0.2},
	]
	var val_a: float = StatResistanceCalculator.calculate_stat(100.0, mods_order_a, 1.0)
	var val_b: float = StatResistanceCalculator.calculate_stat(100.0, mods_order_b, 1.0)
	_assert_near(val_a, 69.0, "混在計算 (100 * 1.5 * 0.56) - 15 = 69.0")
	_assert_near(val_b, val_a, "適用順序変更でも完全一致（非可換性なし）")

	# 固定値過多でも minCap 未満にならない
	var mods_cap := [{"flat": -200.0}]
	_assert_near(StatResistanceCalculator.calculate_stat(100.0, mods_cap, 1.0), 1.0, "固定値減算後の minCap=1 保証")

func _test_element_resistance_bands() -> void:
	print("--- 2. 属性耐性 3帯域・境界ケーステスト ---")

	# 境界ケース1: 耐性 +50 × 2 -> 0.5 * 0.5 = 0.25（完全無効 0.0 にならない）
	var res_mit_dup: Dictionary = StatResistanceCalculator.calculate_element_resistance_detailed(PackedInt32Array([50, 50]))
	_assert_near(res_mit_dup["damage_multiplier"], 0.25, "境界ケース: 耐性 +50×2 -> damageMultiplier = 0.25")
	_assert_near(res_mit_dup["effective_resistance"], 0.75, "境界ケース: 耐性 +50×2 -> 実質耐性 +0.75")
	_assert_true(not res_mit_dup["is_nullified"], "境界ケース: 耐性 +50×2 では完全無効にならない")

	# 軽減 +80 と +50 -> 0.2 * 0.5 = 0.10
	_assert_near(
		StatResistanceCalculator.calculate_element_damage_multiplier(PackedInt32Array([80, 50])),
		0.10,
		"軽減 +80 と +50 -> 0.10"
	)

	# 境界ケース2: 吸収 +150 と +200 の重複 -> 最大値 +200 のみ採用 (-1.0)
	var res_abs_a: float = StatResistanceCalculator.calculate_element_damage_multiplier(PackedInt32Array([150, 200]))
	var res_abs_b: float = StatResistanceCalculator.calculate_element_damage_multiplier(PackedInt32Array([200, 150]))
	_assert_near(res_abs_a, -1.0, "境界ケース: 吸収 +150 と +200 重複 -> -1.0 (順序A)")
	_assert_near(res_abs_b, -1.0, "境界ケース: 吸収 +200 と +150 重複 -> -1.0 (順序B)")

	# 吸収基準値確認 (+100 -> 0.0, +150 -> -0.5)
	var res_100: Dictionary = StatResistanceCalculator.calculate_element_resistance_detailed(PackedInt32Array([100]))
	_assert_near(res_100["damage_multiplier"], 0.0, "耐性 +100 -> 0.0（完全無効）")
	_assert_true(res_100["is_nullified"] and not res_100["is_absorbed"], "耐性 +100 は is_nullified=true, is_absorbed=false")
	_assert_near(
		StatResistanceCalculator.calculate_element_damage_multiplier(PackedInt32Array([150])),
		-0.5,
		"耐性 +150 -> -0.5（50%吸収）"
	)

	# 弱点帯域: -30 と -20 -> 1.5
	_assert_near(
		StatResistanceCalculator.calculate_element_damage_multiplier(PackedInt32Array([-30, -20])),
		1.5,
		"弱点 -30 と -20 -> 1.5"
	)

	# 境界ケース3: 弱点と軽減の混在（-50 と +50 -> 1.5 * 0.5 = 0.75）
	var res_mix_a: float = StatResistanceCalculator.calculate_element_damage_multiplier(PackedInt32Array([-50, 50]))
	var res_mix_b: float = StatResistanceCalculator.calculate_element_damage_multiplier(PackedInt32Array([50, -50]))
	_assert_near(res_mix_a, 0.75, "境界ケース: 弱点 -50 と耐性 +50 混在 -> 0.75 (順序A)")
	_assert_near(res_mix_b, 0.75, "境界ケース: 耐性 +50 と弱点 -50 混在 -> 0.75 (順序B)")

	# 境界ケース4: 吸収状態への弱点デバフ付与
	# デフォルト (absorb_priority=false): 加減算後に再判定
	_assert_near(
		StatResistanceCalculator.calculate_element_damage_multiplier(PackedInt32Array([150, -30]), false),
		-0.2,
		"境界ケース: 吸収+150 + 弱点-30 (再判定) -> +120 -> -0.2"
	)
	_assert_near(
		StatResistanceCalculator.calculate_element_damage_multiplier(PackedInt32Array([150, -50]), false),
		0.0,
		"境界ケース: 吸収+150 + 弱点-50 (再判定) -> +100 -> 0.0（無効化）"
	)
	_assert_near(
		StatResistanceCalculator.calculate_element_damage_multiplier(PackedInt32Array([150, -70]), false),
		0.2,
		"境界ケース: 吸収+150 + 弱点-70 (再判定) -> +80（軽減帯域降格）-> 0.2"
	)
	_assert_near(
		StatResistanceCalculator.calculate_element_damage_multiplier(PackedInt32Array([150, 50, -70]), false),
		0.1,
		"境界ケース: 吸収+150 + 軽減+50 + 弱点-70 (再判定) -> 0.2 * 0.5 -> 0.1"
	)
	_assert_near(
		StatResistanceCalculator.calculate_element_damage_multiplier(PackedInt32Array([120, -150]), false),
		1.3,
		"境界ケース: 吸収+120 + 弱点-150 (再判定) -> -30（弱点帯域降格）-> 1.3"
	)
	# 吸収絶対優先モード (absorb_priority=true)
	_assert_near(
		StatResistanceCalculator.calculate_element_damage_multiplier(PackedInt32Array([150, -70]), true),
		-0.5,
		"境界ケース: 吸収+150 + 弱点-70 (吸収絶対優先) -> -0.5"
	)
	_assert_near(
		StatResistanceCalculator.calculate_element_damage_multiplier(PackedInt32Array([150, 200, -100]), true),
		-1.0,
		"境界ケース: 吸収+150,+200 + 弱点-100 (吸収絶対優先) -> -1.0"
	)

func _make_status(id: String, priority: int, profile: StatModifierProfile) -> StatusEffectData:
	var st := StatusEffectData.new()
	st.status_id = id
	st.display_name = id
	st.effect_priority = priority
	st.stat_changes = profile
	return st

func _test_battler_state_integration() -> void:
	print("--- 3. BattlerState 統合テスト ---")

	var data := BattlerData.new()
	data.battler_id = "test_hero"
	data.display_name = "TestHero"
	data.is_ally = true
	data.max_hp = 1000
	data.attack = 100
	data.defense = 100
	data.element_resistances = {"fire": -0.5} # 基礎炎弱点 -50

	var elem_db := ElementDatabase.new()
	var fire := ElementData.new()
	fire.element_id = "fire"
	fire.display_name = "炎"
	fire.element_type = ElementData.ELEMENT_TYPE_MAGIC_MAX
	elem_db.elements = [fire]

	# パターンA: 優先度 100 で攻撃+50%、優先度 0 で攻撃-20%・固定値-15、装備で攻撃-30%
	var bs_a := BattlerState.new()
	bs_a.initialize_from_data(data, 1, 0)
	bs_a.set_database_context(null, elem_db)

	var p_buff := StatModifierProfile.new()
	p_buff.attack_rate = 0.5
	p_buff.physical_damage_reduction_rate = 0.5
	p_buff.element_resistances = {"fire": 0.5}

	var p_debuff := StatModifierProfile.new()
	p_debuff.attack_rate = -0.2
	p_debuff.attack_flat = -15
	p_debuff.physical_damage_reduction_rate = 0.5

	var p_equip := StatModifierProfile.new()
	p_equip.attack_rate = -0.3

	bs_a.add_or_refresh_status_effect(_make_status("buff", 100, p_buff), 3)
	bs_a.add_or_refresh_status_effect(_make_status("debuff", 0, p_debuff), 3)
	bs_a.add_equipment_profile(p_equip)

	# パターンB: 優先度を逆転（buff=0, debuff=100）しても同じ実効攻撃力 69 になること
	var bs_b := BattlerState.new()
	bs_b.initialize_from_data(data, 2, 0)
	bs_b.set_database_context(null, elem_db)
	bs_b.add_or_refresh_status_effect(_make_status("debuff", 100, p_debuff), 3)
	bs_b.add_or_refresh_status_effect(_make_status("buff", 0, p_buff), 3)
	bs_b.add_equipment_profile(p_equip)

	_assert_eq_int(bs_a.get_effective_attack(), 69, "BattlerState 実効攻撃力（フェーズ分離）= 69")
	_assert_eq_int(bs_b.get_effective_attack(), 69, "BattlerState 優先度入替でも一致 = 69")
	_assert_near(bs_a.get_effective_physical_damage_reduction_rate(), 0.75, "BattlerState 被物理軽減 50%×2 -> 0.75（無敵化しない）")
	_assert_near(bs_a.get_element_damage_multiplier("fire"), 0.75, "BattlerState 弱点-50 + 耐性+50 -> 倍率 0.75")
	_assert_near(bs_a.get_element_resistance("fire"), 0.25, "BattlerState 弱点-50 + 耐性+50 -> 耐性 0.25")

	# 吸収+150 と 弱点-70 の混在を ElementDatabase.absorb_priority で切替テスト
	var abs_data := BattlerData.new()
	abs_data.battler_id = "abs_hero"
	abs_data.is_ally = true
	abs_data.element_resistances = {"fire": 1.5}
	var bs_abs := BattlerState.new()
	bs_abs.initialize_from_data(abs_data, 3, 0)
	bs_abs.set_database_context(null, elem_db)

	var p_weak := StatModifierProfile.new()
	p_weak.element_resistances = {"fire": -0.7}
	bs_abs.add_or_refresh_status_effect(_make_status("weak_fire", 0, p_weak), 3)

	elem_db.absorb_priority = false
	_assert_near(bs_abs.get_element_damage_multiplier("fire"), 0.2, "BattlerState 吸収+150+弱点-70 (absorb_priority=false) -> 0.2")
	elem_db.absorb_priority = true
	_assert_near(bs_abs.get_element_damage_multiplier("fire"), -0.5, "BattlerState 吸収+150+弱点-70 (absorb_priority=true) -> -0.5")

func _test_battle_manager_damage_integration() -> void:
	print("--- 4. BattleManager ダメージ計算統合テスト ---")

	var elem_db := ElementDatabase.new()
	var fire := ElementData.new()
	fire.element_id = "fire"
	fire.display_name = "炎"
	fire.element_type = ElementData.ELEMENT_TYPE_MAGIC_MAX
	elem_db.elements = [fire]

	var actor_data := BattlerData.new()
	actor_data.battler_id = "mage"
	actor_data.display_name = "Mage"
	actor_data.is_ally = true
	actor_data.max_hp = 500
	actor_data.magic_attack = 100
	actor_data.hit_rate = 1.0

	var target_mit_data := BattlerData.new()
	target_mit_data.battler_id = "shield_slime"
	target_mit_data.display_name = "ShieldSlime"
	target_mit_data.is_ally = false
	target_mit_data.max_hp = 1000
	target_mit_data.magic_defense = 0
	target_mit_data.evasion_rate = 0.0
	target_mit_data.element_resistances = {"fire": 0.5}

	var target_abs_data := BattlerData.new()
	target_abs_data.battler_id = "fire_spirit"
	target_abs_data.display_name = "FireSpirit"
	target_abs_data.is_ally = false
	target_abs_data.max_hp = 1000
	target_abs_data.magic_defense = 0
	target_abs_data.evasion_rate = 0.0
	target_abs_data.element_resistances = {"fire": 1.5}

	var bm := BattleManager.new()
	bm.element_database = elem_db
	bm.start_battle([actor_data], [target_mit_data, target_abs_data])

	# 敵1へさらに炎耐性+50バフを付与（合計+50 × 2 -> 倍率 0.25）
	var states: Array[BattlerState] = bm.get_all_battler_states()
	var mit_state: BattlerState = null
	var abs_state: BattlerState = null
	for s in states:
		if s.get_display_name() == "ShieldSlime":
			mit_state = s
		elif s.get_display_name() == "FireSpirit":
			abs_state = s

	var p_fire_50 := StatModifierProfile.new()
	p_fire_50.element_resistances = {"fire": 0.5}
	mit_state.add_or_refresh_status_effect(_make_status("fire_ward", 0, p_fire_50), 3)

	var p_fire_200 := StatModifierProfile.new()
	p_fire_200.element_resistances = {"fire": 2.0}
	abs_state.add_or_refresh_status_effect(_make_status("fire_aura_200", 0, p_fire_200), 3)

	_assert_near(mit_state.get_element_damage_multiplier("fire"), 0.25, "戦闘中 ShieldSlime 炎倍率 (+50×2) = 0.25")
	_assert_near(abs_state.get_element_damage_multiplier("fire"), -1.0, "戦闘中 FireSpirit 炎倍率 (+150と+200重複) = -1.0")
	bm.free()
