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

func _assert_eq_int(actual: int, expected: int, label: String) -> void:
	if actual == expected:
		_passed += 1
		print("[PASS] %s (actual=%d, expected=%d)" % [label, actual, expected])
	else:
		_failed += 1
		printerr("[FAIL] %s (actual=%d, expected=%d)" % [label, actual, expected])

func _assert_eq_str(actual: String, expected: String, label: String) -> void:
	if actual == expected:
		_passed += 1
		print("[PASS] %s (actual='%s', expected='%s')" % [label, actual, expected])
	else:
		_failed += 1
		printerr("[FAIL] %s (actual='%s', expected='%s')" % [label, actual, expected])

func _assert_near(actual: float, expected: float, label: String, eps: float = 1e-5) -> void:
	if absf(actual - expected) <= eps:
		_passed += 1
		print("[PASS] %s (actual=%.5f, expected=%.5f)" % [label, actual, expected])
	else:
		_failed += 1
		printerr("[FAIL] %s (actual=%.5f, expected=%.5f)" % [label, actual, expected])

func _initialize() -> void:
	print("=== 敵グループ・スキル武器影響・発動回数計算 仕様追加テスト開始 ===")
	await _test_troop_escape_and_level_scaling()
	_test_troop_random_groups_and_slots()
	await _test_skill_weapon_traits_on_off()
	await _test_skill_weapon_multi_hit_and_extra_activation_formula()
	await _test_editor_ui_and_persistence()
	print("=== 結果: PASS=%d / FAIL=%d ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)

func _make_elem_db() -> ElementDatabase:
	var db := ElementDatabase.new()
	var e_fire := ElementData.new()
	e_fire.element_id = "fire"
	e_fire.display_name = "炎"
	e_fire.element_type = ElementData.ELEMENT_TYPE_OTHER_MULTIPLY
	var e_ice := ElementData.new()
	e_ice.element_id = "ice"
	e_ice.display_name = "氷"
	e_ice.element_type = ElementData.ELEMENT_TYPE_OTHER_MULTIPLY
	var e_thunder := ElementData.new()
	e_thunder.element_id = "thunder"
	e_thunder.display_name = "雷"
	e_thunder.element_type = ElementData.ELEMENT_TYPE_OTHER_MULTIPLY
	db.elements = [e_fire, e_ice, e_thunder]
	return db

func _make_status_db() -> StatusEffectDatabase:
	var db := StatusEffectDatabase.new()
	var s_poison := StatusEffectData.new()
	s_poison.status_id = "poison"
	s_poison.display_name = "毒"
	s_poison.is_debuff = true
	s_poison.min_duration = 3
	s_poison.max_duration = 3
	var s_burn := StatusEffectData.new()
	s_burn.status_id = "burn"
	s_burn.display_name = "火傷"
	s_burn.is_debuff = true
	s_burn.min_duration = 3
	s_burn.max_duration = 3
	db.status_effects = [s_poison, s_burn]
	return db

func _test_troop_escape_and_level_scaling() -> void:
	print("--- 1-1: 敵グループ逃走成功率とレベル補正 ---")
	var tr := EnemyTroopData.new()
	_assert_near(tr.escape_success_rate, 1.0, "EnemyTroopData.escape_success_rate 既定値 = 1.0")
	_assert_true(not tr.escape_affected_by_enemy_level, "EnemyTroopData.escape_affected_by_enemy_level 既定値 = false")

	tr.escape_success_rate = 0.3755
	_assert_near(tr.escape_success_rate, 0.3755, "逃走成功率の小数点設定 (0.3755) を維持")
	_assert_near(tr.calculate_escape_rate(5.0, 10.0), 0.3755, "レベル補正OFF時は基本逃走率をそのまま使用")

	tr.escape_success_rate = 0.4
	tr.escape_affected_by_enemy_level = true
	_assert_near(tr.calculate_escape_rate(10.0, 5.0), 0.8, "レベル補正ON: 0.4 * (10 / 5) = 0.8")
	_assert_near(tr.calculate_escape_rate(5.0, 10.0), 0.2, "レベル補正ON: 0.4 * (5 / 10) = 0.2")
	_assert_near(tr.calculate_escape_rate(30.0, 5.0), 1.0, "レベル補正ON: 上限クランプ = 1.0")
	_assert_near(tr.calculate_escape_rate(10.0, 0.0), 0.4, "レベル補正ON: 敵Lv平均0以下のゼロ除算防止 -> 基本逃走率")

	# BattleManager での実際の逃走成功/失敗フロー検証
	var bm := BattleManager.new()
	root.add_child(bm)
	bm.auto_finish_presentation = true
	bm.set_random_seed(42)

	var ally := BattlerData.new()
	ally.battler_id = "ally_1"
	ally.display_name = "勇者"
	ally.is_ally = true
	ally.initial_level = 10
	ally.level = 10
	ally.agility = 100

	var enemy := BattlerData.new()
	enemy.battler_id = "enemy_1"
	enemy.display_name = "ドラゴン"
	enemy.is_ally = false
	enemy.level = 20
	enemy.agility = 10

	bm.escape_success_rate = 0.5
	bm.escape_affected_by_enemy_level = true
	bm.start_battle([ally], [enemy])
	_assert_near(bm.get_effective_escape_rate(), 0.25, "BattleManager 実効逃走率: 0.5 * (10 / 20) = 0.25")

	# 逃走成功率 0.0 で逃走失敗 -> 行動消費して戦闘継続 & escape_failed シグナル
	bm.escape_success_rate = 0.0
	bm.escape_affected_by_enemy_level = false
	var exec_logs: Array = []
	bm.action_executed.connect(func(res: Dictionary) -> void:
		exec_logs.append(res)
	)
	for _i in range(5):
		if bm.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND:
			break
		await process_frame
	var esc_called := bm.attempt_escape(bm.get_active_actor_id())
	_assert_true(esc_called, "逃走コマンド自体は受理される (rate=0.0)")
	_assert_true(bm.get_current_state() != BattleManager.BATTLE_STATE_ESCAPED, "rate=0.0 では逃走状態へ遷移しない")
	_assert_true(exec_logs.size() >= 1 and bool(exec_logs[0].get("escape_failed", false)), "逃走失敗が action_executed.escape_failed で通知される")
	for _i in range(5):
		if bm.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND:
			break
		await process_frame
	_assert_true(bm.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND, "逃走失敗後は次の行動者へ進行する")

	# 逃走成功率 1.0 で逃走成功
	var bm2 := BattleManager.new()
	root.add_child(bm2)
	bm2.auto_finish_presentation = true
	bm2.escape_success_rate = 1.0
	bm2.escape_affected_by_enemy_level = false
	bm2.start_battle([ally], [enemy])
	for _i in range(5):
		if bm2.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND:
			break
		await process_frame
	var esc_ok := bm2.attempt_escape(bm2.get_active_actor_id())
	_assert_true(esc_ok and bm2.get_current_state() == BattleManager.BATTLE_STATE_ESCAPED, "rate=1.0 では逃走成功し BATTLE_STATE_ESCAPED になる")

	bm.queue_free()
	bm2.queue_free()

func _test_troop_random_groups_and_slots() -> void:
	print("--- 1-2 & 1-3: ランダムグループ1〜3 & 初期出現スロット置換 ---")
	var tr := EnemyTroopData.new()
	_assert_eq_int(tr.random_group_1.size(), 0, "random_group_1 既定値 = 空配列")
	_assert_eq_int(tr.random_group_2.size(), 0, "random_group_2 既定値 = 空配列")
	_assert_eq_int(tr.random_group_3.size(), 0, "random_group_3 既定値 = 空配列")

	var e1 := EnemyTroopRandomEntry.new()
	e1.enemy_id = "slime"
	e1.weight = 10.0
	var e2 := EnemyTroopRandomEntry.new()
	e2.enemy_id = "rare_slime"
	e2.weight = 0.0
	tr.random_group_1 = [e1, e2]

	var g2_a := EnemyTroopRandomEntry.new()
	g2_a.enemy_id = "goblin"
	g2_a.weight = 1.5
	var g2_b := EnemyTroopRandomEntry.new()
	g2_b.enemy_id = "orc"
	g2_b.weight = 1.5
	tr.random_group_2 = [g2_a, g2_b]

	var g3_a := EnemyTroopRandomEntry.new()
	g3_a.enemy_id = "dragon"
	g3_a.weight = 5.0
	tr.random_group_3 = [g3_a]

	tr.enemy_ids = PackedStringArray([
		EnemyTroopData.get_random_group_token(1),
		EnemyTroopData.get_random_group_token(2),
		EnemyTroopData.get_random_group_token(3),
		"boss",
	])
	tr.max_enemy_count = 4

	var seen_g2 := {}
	for _i in range(40):
		var rolled: PackedStringArray = tr.roll_initial_spawn_enemy_ids()
		_assert_eq_int(rolled.size(), 4, "4スロットすべて実敵IDへ解決される")
		_assert_eq_str(rolled[0], "slime", "重み0を除外しランダムグループ1は slime を選出")
		_assert_true(rolled[1] == "goblin" or rolled[1] == "orc", "ランダムグループ2は goblin または orc を選出")
		seen_g2[rolled[1]] = true
		_assert_eq_str(rolled[2], "dragon", "ランダムグループ3は dragon を選出")
		_assert_eq_str(rolled[3], "boss", "通常敵指定スロットはそのまま boss")
	_assert_true(seen_g2.has("goblin") and seen_g2.has("orc"), "ランダムグループ2から複数候補が抽選される")

func _test_skill_weapon_traits_on_off() -> void:
	print("--- 2-1: 武器特性の影響を受けるか (ON/OFF) ---")
	var elem_db := _make_elem_db()
	var status_db := _make_status_db()

	var actor_data := BattlerData.new()
	actor_data.battler_id = "actor_w"
	actor_data.is_ally = true
	actor_data.max_hp = 2000
	actor_data.attack = 50
	actor_data.magic_attack = 50
	actor_data.hit_rate = 1.0
	actor_data.critical_rate = 0.0
	actor_data.agility = 100
	actor_data.base_ep = 99
	# キャラ自身の属性付与(ice) と 状態付与(burn)
	actor_data.attack_element_ids = PackedStringArray(["ice"])
	var self_inf := StatusInflictEntry.new()
	self_inf.status_id = "burn"
	self_inf.chance = 1.0
	actor_data.attack_status_inflicts = [self_inf]

	# 武器: 炎属性付与(fire)・毒付与(poison)・回避無視・ガード無視・武器HP吸収20%
	var w_prof := StatModifierProfile.new()
	w_prof.attack_element_ids = PackedStringArray(["fire"])
	var w_inf := StatusInflictEntry.new()
	w_inf.status_id = "poison"
	w_inf.chance = 1.0
	w_prof.attack_status_inflicts = [w_inf]
	w_prof.ignore_weapon_evasion = true
	w_prof.ignore_weapon_guard = true
	w_prof.weapon_hp_drain_rate = 0.2

	var weapon := EquipmentData.new()
	weapon.equipment_id = "test_weapon_traits"
	weapon.equipment_category = EquipmentData.EQUIPMENT_CATEGORY_WEAPON
	weapon.required_ep = 1
	weapon.stat_changes = w_prof

	# 敵: 回避率 1.0, ガード率 1.0, fire/ice 弱点 (+100% -> 2.0倍)
	var enemy_data := BattlerData.new()
	enemy_data.battler_id = "enemy_w"
	enemy_data.is_ally = false
	enemy_data.max_hp = 5000
	enemy_data.defense = 0
	enemy_data.magic_defense = 0
	enemy_data.evasion_rate = 1.0
	enemy_data.guard_rate = 1.0
	enemy_data.agility = 10
	enemy_data.element_resistances = { "fire": -1.0, "ice": -1.0 }

	var bm := BattleManager.new()
	root.add_child(bm)
	bm.auto_finish_presentation = true
	bm.element_database = elem_db
	bm.status_effect_database = status_db

	var actor_st := BattlerState.new()
	actor_st.initialize_from_data(actor_data, 1, BattleManager.BATTLE_TEAM_PLAYER)
	actor_st.equip_item("right_hand", weapon)
	actor_st.apply_damage(200) # HP吸収確認用に少し減らす

	bm.start_battle_with_party_states([actor_st], [enemy_data])
	var enemy_st: BattlerState = bm.get_battler_state(bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0])

	var captured: Array = []
	bm.action_executed.connect(func(res: Dictionary) -> void:
		captured.append(res)
	)

	# 1) 武器影響 OFF スキル: 回避率100%で回避され、仮に必中にしても属性/状態/ガード無視/武器吸収は乗らない
	var sk_off := SkillData.new()
	sk_off.skill_id = "sk_weapon_off"
	sk_off.action_type = BattleAction.ACTION_TYPE_SKILL_PHYSICAL
	sk_off.damage_type = BattleAction.DAMAGE_TYPE_PHYSICAL
	sk_off.attack_power_multiplier = 1.0
	sk_off.defense_power_multiplier = 0.0
	sk_off.hp_damage_variance = 0.0
	sk_off.can_critical = false
	_assert_true(not sk_off.affected_by_weapon, "SkillData.affected_by_weapon 既定値 = false")
	_assert_true(not sk_off.repeat_by_weapon_count, "SkillData.repeat_by_weapon_count 既定値 = false")

	for _i in range(5):
		if bm.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND:
			break
		await process_frame
	bm.submit_action(sk_off.to_battle_action(actor_st.get_instance_id(), PackedInt32Array([enemy_st.get_instance_id()])))
	await process_frame
	var res_off_evade: Dictionary = captured[0]
	_assert_true(bool(res_off_evade["targets"][0].get("is_evaded", false)), "武器影響OFF時は武器依存回避無視が効かず回避される")

	# 敵行動を飛ばして次のプレイヤーターンへ（敵の回避率を0にしてガード率1.0のままテストしたいので新規バトル）
	bm.queue_free()

	var enemy_no_eva := enemy_data.duplicate(true) as BattlerData
	enemy_no_eva.evasion_rate = 0.0
	var bm2 := BattleManager.new()
	root.add_child(bm2)
	bm2.auto_finish_presentation = true
	bm2.element_database = elem_db
	bm2.status_effect_database = status_db
	var actor_st2 := BattlerState.new()
	actor_st2.initialize_from_data(actor_data, 1, BattleManager.BATTLE_TEAM_PLAYER)
	actor_st2.equip_item("right_hand", weapon)
	actor_st2.apply_damage(500)
	bm2.start_battle_with_party_states([actor_st2], [enemy_no_eva])
	var enemy_st2: BattlerState = bm2.get_battler_state(bm2.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0])
	var cap2: Array = []
	bm2.action_executed.connect(func(res: Dictionary) -> void:
		cap2.append(res)
	)
	for _i in range(5):
		if bm2.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND:
			break
		await process_frame
	# 基礎ダメ=100、ガード50%軽減=50、属性1.0、状態付与0、武器吸収0
	bm2.submit_action(sk_off.to_battle_action(actor_st2.get_instance_id(), PackedInt32Array([enemy_st2.get_instance_id()])))
	await process_frame
	var t_off: Dictionary = cap2[0]["targets"][0]
	_assert_eq_int(-int(t_off["hp_delta"]), 50, "武器影響OFF時はガード軽減のみ(50)・属性付与なし")
	_assert_true(bool(t_off["is_guarded"]), "武器影響OFF時は武器依存ガード率無視が適用されない")
	_assert_eq_int(int(t_off["drained_hp"]), 0, "武器影響OFF時は武器依存HP吸収が適用されない")
	_assert_eq_int(t_off["applied_statuses"].size(), 0, "武器影響OFF時はキャラ・武器由来状態付与が適用されない")

	bm2.queue_free()

	# 2) 武器影響 ON スキル (魔法スキルでも武器影響ONなら全て乗る)
	var bm3 := BattleManager.new()
	root.add_child(bm3)
	bm3.auto_finish_presentation = true
	bm3.element_database = elem_db
	bm3.status_effect_database = status_db
	var actor_st3 := BattlerState.new()
	actor_st3.initialize_from_data(actor_data, 1, BattleManager.BATTLE_TEAM_PLAYER)
	actor_st3.equip_item("right_hand", weapon)
	actor_st3.apply_damage(500)
	bm3.start_battle_with_party_states([actor_st3], [enemy_data]) # 回避率1.0 & ガード率1.0
	var enemy_st3: BattlerState = bm3.get_battler_state(bm3.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0])
	var cap3: Array = []
	bm3.action_executed.connect(func(res: Dictionary) -> void:
		cap3.append(res)
	)
	var sk_on := SkillData.new()
	sk_on.skill_id = "sk_weapon_on"
	sk_on.action_type = BattleAction.ACTION_TYPE_SKILL_MAGIC
	sk_on.damage_type = BattleAction.DAMAGE_TYPE_PHYSICAL
	sk_on.attack_power_multiplier = 1.0 # 50 * 2 = 100
	sk_on.defense_power_multiplier = 0.0
	sk_on.hp_damage_variance = 0.0
	sk_on.can_critical = false
	sk_on.affected_by_weapon = true

	for _i in range(5):
		if bm3.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND:
			break
		await process_frame
	bm3.submit_action(sk_on.to_battle_action(actor_st3.get_instance_id(), PackedInt32Array([enemy_st3.get_instance_id()])))
	await process_frame
	var t_on: Dictionary = cap3[0]["targets"][0]
	# fire(2.0x) * ice(2.0x) = 4.0x -> 100 * 4.0 = 400 (回避無視＆ガード無視)
	_assert_true(not bool(t_on["is_evaded"]), "武器影響ON時は武器依存回避率無視が適用される")
	_assert_true(not bool(t_on["is_guarded"]), "武器影響ON時は武器依存ガード率無視が適用される")
	_assert_eq_int(-int(t_on["hp_delta"]), 400, "武器影響ON時はキャラ属性(ice 2x)と武器属性(fire 2x)が両方適用 (400ダメ)")
	_assert_eq_int(int(t_on["drained_hp"]), 80, "武器影響ON時は武器依存HP吸収(20% -> 80)が適用される")
	_assert_true(enemy_st3.has_status_effect("burn") and enemy_st3.has_status_effect("poison"), "武器影響ON時はキャラ(burn)と武器(poison)の状態付与が両方適用される")
	bm3.queue_free()

func _test_skill_weapon_multi_hit_and_extra_activation_formula() -> void:
	print("--- 2-2 & 2-3: 武器数連撃・武器個別特性・発動回数計算式 ---")
	var elem_db := _make_elem_db()
	var status_db := _make_status_db()

	var actor_data := BattlerData.new()
	actor_data.battler_id = "dual_wielder"
	actor_data.is_ally = true
	actor_data.max_hp = 3000
	actor_data.attack = 50
	actor_data.hit_rate = 1.0
	actor_data.critical_rate = 0.0
	actor_data.agility = 100
	actor_data.base_ep = 99
	actor_data.weapon_equipable_slot_ids = PackedStringArray(["right_hand", "left_hand"])

	# 右手: fire(弱点2.0x), 武器HP吸収20%, 回避無視ON, スキル種別1 +1
	var p_right := StatModifierProfile.new()
	p_right.attack_element_ids = PackedStringArray(["fire"])
	p_right.weapon_hp_drain_rate = 0.2
	p_right.ignore_weapon_evasion = true
	p_right.skill_type_1_extra_activations = 1
	var w_right := EquipmentData.new()
	w_right.equipment_id = "w_right"
	w_right.equipment_category = EquipmentData.EQUIPMENT_CATEGORY_WEAPON
	w_right.equipable_slot_ids = PackedStringArray(["right_hand"])
	w_right.required_ep = 1
	w_right.stat_changes = p_right

	# 左手: ice(半減0.5x), 吸収なし, 回避無視OFF, スキル種別1 +0
	var p_left := StatModifierProfile.new()
	p_left.attack_element_ids = PackedStringArray(["ice"])
	p_left.weapon_hp_drain_rate = 0.0
	p_left.ignore_weapon_evasion = false
	var w_left := EquipmentData.new()
	w_left.equipment_id = "w_left"
	w_left.equipment_category = EquipmentData.EQUIPMENT_CATEGORY_WEAPON
	w_left.equipable_slot_ids = PackedStringArray(["left_hand"])
	w_left.required_ep = 1
	w_left.stat_changes = p_left

	# パッシブでさらに スキル種別1 +1 (合算 = +2 -> 1+2 = 3倍)
	var p_passive := StatModifierProfile.new()
	p_passive.skill_type_1_extra_activations = 1
	var passive_sk := SkillData.new()
	passive_sk.skill_id = "passive_extra_1"
	passive_sk.action_type = BattleAction.ACTION_TYPE_PASSIVE
	passive_sk.stat_changes = p_passive
	actor_data.skills = [passive_sk]

	var enemy_data := BattlerData.new()
	enemy_data.battler_id = "target_dw"
	enemy_data.is_ally = false
	enemy_data.max_hp = 10000
	enemy_data.defense = 0
	enemy_data.evasion_rate = 0.0
	enemy_data.guard_rate = 0.0
	enemy_data.agility = 10
	enemy_data.element_resistances = { "fire": -1.0, "ice": 0.5 }

	# 1) 素手時（武器0本）で repeat_by_weapon_count=true -> 1回扱い
	var bm_bare := BattleManager.new()
	root.add_child(bm_bare)
	bm_bare.auto_finish_presentation = true
	bm_bare.element_database = elem_db
	var st_bare := BattlerState.new()
	st_bare.initialize_from_data(actor_data, 1, BattleManager.BATTLE_TEAM_PLAYER)
	bm_bare.start_battle_with_party_states([st_bare], [enemy_data])
	var en_bare: BattlerState = bm_bare.get_battler_state(bm_bare.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0])
	var cap_bare: Array = []
	bm_bare.action_executed.connect(func(res: Dictionary) -> void:
		cap_bare.append(res)
	)
	var sk_bare := SkillData.new()
	sk_bare.skill_id = "sk_bare"
	sk_bare.action_type = BattleAction.ACTION_TYPE_SKILL_PHYSICAL
	sk_bare.damage_type = BattleAction.DAMAGE_TYPE_PHYSICAL
	sk_bare.attack_power_multiplier = 1.0
	sk_bare.defense_power_multiplier = 0.0
	sk_bare.hp_damage_variance = 0.0
	sk_bare.can_critical = false
	sk_bare.min_activations = 2
	sk_bare.max_activations = 2
	sk_bare.extra_activation_skill_type = 0 # 未指定 -> 1倍
	sk_bare.affected_by_weapon = true
	sk_bare.repeat_by_weapon_count = true

	for _i in range(5):
		if bm_bare.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND:
			break
		await process_frame
	bm_bare.submit_action(sk_bare.to_battle_action(st_bare.get_instance_id(), PackedInt32Array([en_bare.get_instance_id()])))
	await process_frame
	_assert_eq_int(int(cap_bare[0]["activation_count"]), 2, "素手 + 未指定スキル種別: 1武器扱い × 2回 = 2回発動")
	_assert_eq_int(cap_bare[0]["targets"].size(), 2, "素手 + 未指定スキル種別: ターゲットヒット数 = 2")
	bm_bare.queue_free()

	# 2) 二刀流 + パッシブ(+1) + 右手(+1) / 左手(+0) + スキル種別1 + 発動回数2
	#    右手: 2*(1+1+1)=6回, 左手: 2*(1+1+0)=4回 -> 合計10回 & 武器別特性分離
	var bm_dw := BattleManager.new()
	root.add_child(bm_dw)
	bm_dw.auto_finish_presentation = true
	bm_dw.element_database = elem_db
	bm_dw.status_effect_database = status_db
	var st_dw := BattlerState.new()
	st_dw.initialize_from_data(actor_data, 1, BattleManager.BATTLE_TEAM_PLAYER)
	st_dw.equip_item("right_hand", w_right)
	st_dw.equip_item("left_hand", w_left)
	st_dw.apply_damage(1000) # 吸収測定用
	_assert_eq_int(st_dw.get_equipped_weapon_count(), 2, "二刀流で装備武器数 = 2")

	bm_dw.start_battle_with_party_states([st_dw], [enemy_data])
	var en_dw: BattlerState = bm_dw.get_battler_state(bm_dw.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0])
	var cap_dw: Array = []
	bm_dw.action_executed.connect(func(res: Dictionary) -> void:
		cap_dw.append(res)
	)
	var sk_dw := sk_bare.duplicate(true) as SkillData
	sk_dw.extra_activation_skill_type = 1 # 右手: パッシブ(+1)+右手(+1)=+2 -> 6回 / 左手: パッシブ(+1)+左手(+0)=+1 -> 4回

	for _i in range(5):
		if bm_dw.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND:
			break
		await process_frame
	bm_dw.submit_action(sk_dw.to_battle_action(st_dw.get_instance_id(), PackedInt32Array([en_dw.get_instance_id()])))
	await process_frame
	var res_dw: Dictionary = cap_dw[0]
	var hits_dw: Array = res_dw["targets"]
	_assert_eq_int(int(res_dw["activation_count"]), 10, "二刀流武器別発動回数: 右手6回 + 左手4回 = 10回発動")
	_assert_eq_int(hits_dw.size(), 10, "二刀流連撃ターゲット結果数 = 10")
	# 前半6回: 右手(fire 2.0x -> 200ダメ, HP吸収40)
	_assert_eq_int(-int(hits_dw[0]["hp_delta"]), 200, "前半(右手)の攻撃は炎属性のみ適用 (200ダメ)")
	_assert_eq_int(int(hits_dw[0]["drained_hp"]), 40, "前半(右手)の攻撃は右手のHP吸収(40)が適用")
	_assert_eq_int(-int(hits_dw[5]["hp_delta"]), 200, "前半6回目(右手)も炎属性適用 (200ダメ)")
	# 後半4回: 左手(ice 0.5x * 二刀流威力倍率0.5 -> 25ダメ, HP吸収0)
	_assert_eq_int(-int(hits_dw[6]["hp_delta"]), 25, "後半(左手)の攻撃は氷属性のみ適用＋二刀流0.5倍 (25ダメ)")
	_assert_eq_int(int(hits_dw[6]["drained_hp"]), 0, "後半(左手)の攻撃は左手の吸収なし(0)が適用")
	_assert_eq_int(-int(hits_dw[9]["hp_delta"]), 25, "後半4回目(左手)も氷属性適用＋二刀流0.5倍 (25ダメ)")

	# 3) 合算スキル種別追加発動回数が負(-3)でも下限1倍・最低1回保証
	var neg_prof := StatModifierProfile.new()
	neg_prof.skill_type_1_extra_activations = -5
	st_dw.add_equipment_profile(neg_prof) # 合算 = 2 - 5 = -3 -> 0以下なので1倍
	var sk_single := sk_dw.duplicate(true) as SkillData
	sk_single.min_activations = 1
	sk_single.max_activations = 1
	sk_single.repeat_by_weapon_count = false
	for _i in range(10):
		if bm_dw.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND and bm_dw.get_active_actor_id() == st_dw.get_instance_id():
			break
		if bm_dw.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND:
			bm_dw.execute_enemy_ai_turn(bm_dw.get_active_actor_id())
		await process_frame
	bm_dw.submit_action(sk_single.to_battle_action(st_dw.get_instance_id(), PackedInt32Array([en_dw.get_instance_id()])))
	await process_frame
	_assert_eq_int(int(cap_dw[cap_dw.size() - 1]["activation_count"]), 1, "スキル種別追加発動回数 <= 0 の場合は1倍・最低1回保証")

	# 4) 二刀流で片手のみ回避無視がある場合の検証
	bm_dw.queue_free()
	var en_eva := enemy_data.duplicate(true) as BattlerData
	en_eva.evasion_rate = 1.0
	var bm_eva := BattleManager.new()
	root.add_child(bm_eva)
	bm_eva.auto_finish_presentation = true
	bm_eva.element_database = elem_db
	var st_eva := BattlerState.new()
	st_eva.initialize_from_data(actor_data, 1, BattleManager.BATTLE_TEAM_PLAYER)
	st_eva.equip_item("right_hand", w_right)
	st_eva.equip_item("left_hand", w_left)
	bm_eva.start_battle_with_party_states([st_eva], [en_eva])
	var en_eva_st: BattlerState = bm_eva.get_battler_state(bm_eva.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0])
	var cap_eva: Array = []
	bm_eva.action_executed.connect(func(res: Dictionary) -> void:
		cap_eva.append(res)
	)
	var sk_dw_1 := sk_bare.duplicate(true) as SkillData
	sk_dw_1.min_activations = 1
	sk_dw_1.max_activations = 1
	sk_dw_1.extra_activation_skill_type = 0
	for _i in range(5):
		if bm_eva.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND:
			break
		await process_frame
	bm_eva.submit_action(sk_dw_1.to_battle_action(st_eva.get_instance_id(), PackedInt32Array([en_eva_st.get_instance_id()])))
	await process_frame
	var hits_eva: Array = cap_eva[0]["targets"]
	_assert_eq_int(hits_eva.size(), 2, "二刀流(各1回)で計2ヒット")
	_assert_true(not bool(hits_eva[0]["is_evaded"]), "右手(回避無視ON)は回避率100%でも命中")
	_assert_true(bool(hits_eva[1]["is_evaded"]), "左手(回避無視OFF)は回避率100%で回避される")
	bm_eva.queue_free()

	# 5) 二刀流（パッシブなし）: 各武器ごとの発動回数分離(4回 vs 2回) & 攻撃側ステータス分離(右手+50 vs 左手+20 + 防具+10)
	var actor_iso := BattlerData.new()
	actor_iso.battler_id = "iso_actor"
	actor_iso.is_ally = true
	actor_iso.max_hp = 3000
	actor_iso.attack = 50
	actor_iso.hit_rate = 1.0
	actor_iso.critical_rate = 0.0
	actor_iso.agility = 100
	actor_iso.base_ep = 99
	actor_iso.weapon_equipable_slot_ids = PackedStringArray(["right_hand", "left_hand", "third_hand"])

	var pr_iso := StatModifierProfile.new()
	pr_iso.attack_flat = 50
	pr_iso.skill_type_1_extra_activations = 1
	var wr_iso := EquipmentData.new()
	wr_iso.equipment_id = "wr_iso"
	wr_iso.equipment_category = EquipmentData.EQUIPMENT_CATEGORY_WEAPON
	wr_iso.equipable_slot_ids = PackedStringArray(["right_hand"])
	wr_iso.required_ep = 1
	wr_iso.stat_changes = pr_iso

	var pl_iso := StatModifierProfile.new()
	pl_iso.attack_flat = 20
	var wl_iso := EquipmentData.new()
	wl_iso.equipment_id = "wl_iso"
	wl_iso.equipment_category = EquipmentData.EQUIPMENT_CATEGORY_WEAPON
	wl_iso.equipable_slot_ids = PackedStringArray(["left_hand"])
	wl_iso.required_ep = 1
	wl_iso.stat_changes = pl_iso

	var p3_iso := StatModifierProfile.new()
	p3_iso.attack_flat = 100
	p3_iso.skill_type_1_extra_activations = 2
	var w3_iso := EquipmentData.new()
	w3_iso.equipment_id = "w3_iso"
	w3_iso.equipment_category = EquipmentData.EQUIPMENT_CATEGORY_WEAPON
	w3_iso.equipable_slot_ids = PackedStringArray(["third_hand"])
	w3_iso.required_ep = 1
	w3_iso.stat_changes = p3_iso

	var p_armor := StatModifierProfile.new()
	p_armor.attack_flat = 10
	var armor_body := EquipmentData.new()
	armor_body.equipment_id = "armor_body"
	armor_body.equipment_category = EquipmentData.EQUIPMENT_CATEGORY_ARMOR
	armor_body.equipable_slot_ids = PackedStringArray(["body"])
	armor_body.required_ep = 1
	armor_body.stat_changes = p_armor

	var bm_iso2 := BattleManager.new()
	root.add_child(bm_iso2)
	bm_iso2.auto_finish_presentation = true
	bm_iso2.element_database = elem_db
	var st_iso2 := BattlerState.new()
	st_iso2.initialize_from_data(actor_iso, 1, BattleManager.BATTLE_TEAM_PLAYER)
	st_iso2.equip_item("right_hand", wr_iso)
	st_iso2.equip_item("left_hand", wl_iso)
	st_iso2.equip_item("body", armor_body)
	bm_iso2.start_battle_with_party_states([st_iso2], [enemy_data])
	var en_iso2: BattlerState = bm_iso2.get_battler_state(bm_iso2.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0])
	var cap_iso2: Array = []
	bm_iso2.action_executed.connect(func(res: Dictionary) -> void:
		cap_iso2.append(res)
	)
	for _i in range(5):
		if bm_iso2.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND:
			break
		await process_frame
	bm_iso2.submit_action(sk_dw.to_battle_action(st_iso2.get_instance_id(), PackedInt32Array([en_iso2.get_instance_id()])))
	await process_frame
	var res_iso2: Dictionary = cap_iso2[0]
	var hits_iso2: Array = res_iso2["targets"]
	_assert_eq_int(int(res_iso2["activation_count"]), 6, "二刀流(パッシブなし): 右手2*(1+1)=4回 + 左手2*(1+0)=2回 = 6回")
	_assert_eq_int(hits_iso2.size(), 6, "二刀流ステータス分離: ヒット総数 = 6")
	_assert_eq_int(-int(hits_iso2[0]["hp_delta"]), 220, "右手攻撃1発目: 攻撃力(50+右手50+防具10)*2 = 220 (左手+20は非加算)")
	_assert_eq_int(-int(hits_iso2[3]["hp_delta"]), 220, "右手攻撃4発目: 220ダメ")
	_assert_eq_int(-int(hits_iso2[4]["hp_delta"]), 80, "左手攻撃1発目: 攻撃力(50+左手20+防具10)*2*二刀流0.5 = 80 (右手+50は非加算)")
	_assert_eq_int(-int(hits_iso2[5]["hp_delta"]), 80, "左手攻撃2発目: 80ダメ")
	bm_iso2.queue_free()

	# 6) 3個以上の武器装備部位(3武器スロット + 防具): 各武器の発動回数・攻撃力の完全分離と防具加算
	var bm_iso3 := BattleManager.new()
	root.add_child(bm_iso3)
	bm_iso3.auto_finish_presentation = true
	bm_iso3.element_database = elem_db
	var st_iso3 := BattlerState.new()
	st_iso3.initialize_from_data(actor_iso, 1, BattleManager.BATTLE_TEAM_PLAYER)
	st_iso3.equip_item("right_hand", wr_iso)
	st_iso3.equip_item("left_hand", wl_iso)
	st_iso3.equip_item("third_hand", w3_iso)
	st_iso3.equip_item("body", armor_body)
	_assert_eq_int(st_iso3.get_equipped_weapon_count(), 3, "3個以上の武器部位で装備武器数 = 3")
	bm_iso3.start_battle_with_party_states([st_iso3], [enemy_data])
	var en_iso3: BattlerState = bm_iso3.get_battler_state(bm_iso3.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0])
	var cap_iso3: Array = []
	bm_iso3.action_executed.connect(func(res: Dictionary) -> void:
		cap_iso3.append(res)
	)
	for _i in range(5):
		if bm_iso3.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND:
			break
		await process_frame
	bm_iso3.submit_action(sk_dw.to_battle_action(st_iso3.get_instance_id(), PackedInt32Array([en_iso3.get_instance_id()])))
	await process_frame
	var res_iso3: Dictionary = cap_iso3[0]
	var hits_iso3: Array = res_iso3["targets"]
	_assert_eq_int(int(res_iso3["activation_count"]), 12, "3武器連撃: 右手4回 + 左手2回 + 第3手6回 = 12回")
	_assert_eq_int(hits_iso3.size(), 12, "3武器連撃ヒット総数 = 12")
	_assert_eq_int(-int(hits_iso3[0]["hp_delta"]), 220, "3武器[右手]1発目 = 220ダメ")
	_assert_eq_int(-int(hits_iso3[3]["hp_delta"]), 220, "3武器[右手]4発目 = 220ダメ")
	_assert_eq_int(-int(hits_iso3[4]["hp_delta"]), 80, "3武器[左手]1発目 = 80ダメ (二刀流0.5倍)")
	_assert_eq_int(-int(hits_iso3[5]["hp_delta"]), 80, "3武器[左手]2発目 = 80ダメ (二刀流0.5倍)")
	_assert_eq_int(-int(hits_iso3[6]["hp_delta"]), 160, "3武器[第3手]1発目: (50+100+10)*2*二刀流0.5 = 160ダメ")
	_assert_eq_int(-int(hits_iso3[11]["hp_delta"]), 160, "3武器[第3手]6発目 = 160ダメ")
	bm_iso3.queue_free()

	# 7) 3武器 + 防具の追加発動補正(+1): 非武器部位(頭防具)の補正は全武器に加算され、他武器部位は非加算
	var p_head := StatModifierProfile.new()
	p_head.skill_type_1_extra_activations = 1
	var armor_head := EquipmentData.new()
	armor_head.equipment_id = "armor_head"
	armor_head.equipment_category = EquipmentData.EQUIPMENT_CATEGORY_ARMOR
	armor_head.equipable_slot_ids = PackedStringArray(["head"])
	armor_head.required_ep = 1
	armor_head.stat_changes = p_head

	var bm_iso4 := BattleManager.new()
	root.add_child(bm_iso4)
	bm_iso4.auto_finish_presentation = true
	bm_iso4.element_database = elem_db
	var st_iso4 := BattlerState.new()
	st_iso4.initialize_from_data(actor_iso, 1, BattleManager.BATTLE_TEAM_PLAYER)
	st_iso4.equip_item("right_hand", wr_iso)
	st_iso4.equip_item("left_hand", wl_iso)
	st_iso4.equip_item("third_hand", w3_iso)
	st_iso4.equip_item("body", armor_body)
	st_iso4.equip_item("head", armor_head)
	bm_iso4.start_battle_with_party_states([st_iso4], [enemy_data])
	var en_iso4: BattlerState = bm_iso4.get_battler_state(bm_iso4.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0])
	var cap_iso4: Array = []
	bm_iso4.action_executed.connect(func(res: Dictionary) -> void:
		cap_iso4.append(res)
	)
	for _i in range(5):
		if bm_iso4.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND:
			break
		await process_frame
	bm_iso4.submit_action(sk_dw.to_battle_action(st_iso4.get_instance_id(), PackedInt32Array([en_iso4.get_instance_id()])))
	await process_frame
	# 右手: 2*(1+1+1)=6, 左手: 2*(1+0+1)=4, 第3手: 2*(1+2+1)=8 -> 計18
	_assert_eq_int(int(cap_iso4[0]["activation_count"]), 18, "3武器+防具(+1): 右手6 + 左手4 + 第3手8 = 18回")
	bm_iso4.queue_free()

	# 8) 装備効果・武器攻撃順が「最後に装備した順」ではなく「EquipmentSlotDatabase のスロット定義順」になる検証
	var slot_r := EquipmentSlotData.new()
	slot_r.slot_id = "right_hand"
	var slot_l := EquipmentSlotData.new()
	slot_l.slot_id = "left_hand"
	var slot_b := EquipmentSlotData.new()
	slot_b.slot_id = "body"
	var slot_db_rlb := EquipmentSlotDatabase.new()
	slot_db_rlb.slots = [slot_r, slot_l, slot_b]

	var wr_ord := wr_iso.duplicate(true) as EquipmentData
	wr_ord.granted_skill_ids = PackedStringArray(["sk_from_right"])
	var wl_ord := wl_iso.duplicate(true) as EquipmentData
	wl_ord.granted_skill_ids = PackedStringArray(["sk_from_left"])
	var ab_ord := armor_body.duplicate(true) as EquipmentData
	ab_ord.granted_skill_ids = PackedStringArray(["sk_from_body"])

	var bm_ord := BattleManager.new()
	root.add_child(bm_ord)
	bm_ord.auto_finish_presentation = true
	bm_ord.element_database = elem_db
	bm_ord.equipment_slot_database = slot_db_rlb

	var st_ord := BattlerState.new()
	st_ord.initialize_from_data(actor_iso, 1, BattleManager.BATTLE_TEAM_PLAYER)
	# あえて逆順 (body -> left_hand -> right_hand) で装備する
	st_ord.equip_item("body", ab_ord)
	st_ord.equip_item("left_hand", wl_ord)
	st_ord.equip_item("right_hand", wr_ord)
	bm_ord.start_battle_with_party_states([st_ord], [enemy_data])

	var granted_rlb := st_ord.get_equipment_granted_skill_ids()
	_assert_eq_int(granted_rlb.size(), 3, "スロット順検証: 付与スキル数 = 3")
	_assert_eq_str(granted_rlb[0], "sk_from_right", "逆順装備でもスロットDB順[0]=right_hand由来が先頭")
	_assert_eq_str(granted_rlb[1], "sk_from_left", "逆順装備でもスロットDB順[1]=left_hand由来が2番目")
	_assert_eq_str(granted_rlb[2], "sk_from_body", "逆順装備でもスロットDB順[2]=body由来が3番目")

	var en_ord: BattlerState = bm_ord.get_battler_state(bm_ord.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0])
	var cap_ord: Array = []
	bm_ord.action_executed.connect(func(res: Dictionary) -> void:
		cap_ord.append(res)
	)
	for _i in range(5):
		if bm_ord.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND:
			break
		await process_frame
	bm_ord.submit_action(sk_dw.to_battle_action(st_ord.get_instance_id(), PackedInt32Array([en_ord.get_instance_id()])))
	await process_frame
	var hits_ord: Array = cap_ord[0]["targets"]
	_assert_eq_int(hits_ord.size(), 6, "逆順装備でも連撃数 = 6")
	_assert_eq_int(-int(hits_ord[0]["hp_delta"]), 220, "逆順装備でもスロットDB順で1発目は right_hand (220ダメ)")
	_assert_eq_int(-int(hits_ord[4]["hp_delta"]), 80, "逆順装備でもスロットDB順で5発目は left_hand (80ダメ)")

	# スロットDB順を [left_hand, right_hand, body] へ変更すると同じ装備状態でも順序が反転すること
	var slot_db_lrb := EquipmentSlotDatabase.new()
	slot_db_lrb.slots = [slot_l, slot_r, slot_b]
	bm_ord.equipment_slot_database = slot_db_lrb
	st_ord.set_equipment_slot_database(slot_db_lrb)
	var granted_lrb := st_ord.get_equipment_granted_skill_ids()
	_assert_eq_str(granted_lrb[0], "sk_from_left", "スロットDB順変更後は left_hand が先頭")
	_assert_eq_str(granted_lrb[1], "sk_from_right", "スロットDB順変更後は right_hand が2番目")
	for _i in range(10):
		if bm_ord.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND and bm_ord.get_active_actor_id() == st_ord.get_instance_id():
			break
		if bm_ord.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND:
			bm_ord.execute_enemy_ai_turn(bm_ord.get_active_actor_id())
		await process_frame
	bm_ord.submit_action(sk_dw.to_battle_action(st_ord.get_instance_id(), PackedInt32Array([en_ord.get_instance_id()])))
	await process_frame
	var hits_lrb: Array = cap_ord[cap_ord.size() - 1]["targets"]
	_assert_eq_int(-int(hits_lrb[0]["hp_delta"]), 80, "スロットDB順変更後は1発目が left_hand (80ダメ)")
	_assert_eq_int(-int(hits_lrb[2]["hp_delta"]), 220, "スロットDB順変更後は3発目が right_hand (220ダメ)")
	bm_ord.queue_free()

	# 9) 連撃全ヒットにおける武器依存 HP/MP 吸収率の毎ヒット判定検証
	var actor_dr := actor_iso.duplicate(true) as BattlerData
	actor_dr.max_mp = 500
	var p_dr_r := StatModifierProfile.new()
	p_dr_r.weapon_hp_drain_rate = 0.2 # ダメ100 -> +20HP
	p_dr_r.weapon_mp_drain_rate = 0.1 # ダメ100 -> +10MP
	var w_dr_r := EquipmentData.new()
	w_dr_r.equipment_id = "w_dr_r"
	w_dr_r.equipment_category = EquipmentData.EQUIPMENT_CATEGORY_WEAPON
	w_dr_r.equipable_slot_ids = PackedStringArray(["right_hand"])
	w_dr_r.required_ep = 1
	w_dr_r.stat_changes = p_dr_r

	var p_dr_l := StatModifierProfile.new()
	p_dr_l.weapon_hp_drain_rate = 0.1 # ダメ100 -> +10HP
	p_dr_l.weapon_mp_drain_rate = 0.05 # ダメ100 -> +5MP
	var w_dr_l := EquipmentData.new()
	w_dr_l.equipment_id = "w_dr_l"
	w_dr_l.equipment_category = EquipmentData.EQUIPMENT_CATEGORY_WEAPON
	w_dr_l.equipable_slot_ids = PackedStringArray(["left_hand"])
	w_dr_l.required_ep = 1
	w_dr_l.stat_changes = p_dr_l

	var bm_dr := BattleManager.new()
	root.add_child(bm_dr)
	bm_dr.auto_finish_presentation = true
	bm_dr.element_database = elem_db
	bm_dr.equipment_slot_database = slot_db_rlb

	var st_dr := BattlerState.new()
	st_dr.initialize_from_data(actor_dr, 1, BattleManager.BATTLE_TEAM_PLAYER)
	st_dr.equip_item("right_hand", w_dr_r)
	st_dr.equip_item("left_hand", w_dr_l)
	st_dr.apply_damage(1000)
	st_dr.apply_mp_change(-200)
	bm_dr.start_battle_with_party_states([st_dr], [enemy_data])
	var en_dr: BattlerState = bm_dr.get_battler_state(bm_dr.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0])
	var cap_dr: Array = []
	bm_dr.action_executed.connect(func(res: Dictionary) -> void:
		cap_dr.append(res)
	)
	var sk_dr := sk_bare.duplicate(true) as SkillData
	sk_dr.min_activations = 3
	sk_dr.max_activations = 3
	sk_dr.extra_activation_skill_type = 0
	for _i in range(5):
		if bm_dr.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND:
			break
		await process_frame
	bm_dr.submit_action(sk_dr.to_battle_action(st_dr.get_instance_id(), PackedInt32Array([en_dr.get_instance_id()])))
	await process_frame
	var hits_dr: Array = cap_dr[0]["targets"]
	_assert_eq_int(hits_dr.size(), 6, "武器吸収連撃: 3回×2武器 = 6ヒット")
	for idx in range(3):
		_assert_eq_int(int(hits_dr[idx]["drained_hp"]), 20, "武器1(右手) %d発目もHP吸収(20)" % [idx + 1])
		_assert_eq_int(int(hits_dr[idx]["drained_mp"]), 10, "武器1(右手) %d発目もMP吸収(10)" % [idx + 1])
	for idx in range(3, 6):
		_assert_eq_int(int(hits_dr[idx]["drained_hp"]), 5, "武器2(左手) %d発目もHP吸収(5)" % [idx - 2])
		_assert_eq_int(int(hits_dr[idx]["drained_mp"]), 3, "武器2(左手) %d発目もMP吸収(3)" % [idx - 2])
	bm_dr.queue_free()

func _test_editor_ui_and_persistence() -> void:
	print("--- 3: DatabaseEditor UI・保存/再読み込み互換性検証 ---")
	var db_scene: PackedScene = load("res://editor/scenes/database_editor_scene.tscn")
	_assert_true(db_scene != null, "database_editor_scene.tscn ロード成功")
	var ed: Control = db_scene.instantiate() as Control
	root.add_child(ed)
	await process_frame

	# 敵グループUI確認
	_assert_true(ed._enemy_troop_db != null and ed._enemy_troop_db.troops.size() >= 1, "敵グループDBロード成功")
	if ed._enemy_troop_db != null and ed._enemy_troop_db.troops.size() >= 1:
		ed._selected_troop_idx = 0
		ed._rebuild_troop_detail()
		await process_frame

		var esc_spin := _find_spinbox_by_label(ed._troop_detail_box, "逃走成功率（基本逃走率: 1.0=100%）")
		_assert_true(esc_spin != null and absf(esc_spin.step - 0.0001) < 1e-7, "敵グループUIに逃走成功率 SpinBox (step=0.0001) あり")
		var esc_chk := _find_checkbox_by_text(ed._troop_detail_box, "敵レベルに影響するか（基本逃走率 × 味方平均Lv ÷ 敵平均Lv）")
		_assert_true(esc_chk != null, "敵グループUIに「敵レベルに影響するか」CheckBox あり")
		_assert_true(_find_label_recursive(ed._troop_detail_box, "■ ランダムグループ1（重み付きランダム抽選リスト）"), "敵グループUIにランダムグループ1セクションあり")
		_assert_true(_find_label_recursive(ed._troop_detail_box, "■ ランダムグループ2（重み付きランダム抽選リスト）"), "敵グループUIにランダムグループ2セクションあり")
		_assert_true(_find_label_recursive(ed._troop_detail_box, "■ ランダムグループ3（重み付きランダム抽選リスト）"), "敵グループUIにランダムグループ3セクションあり")

		var has_rg1 := _find_option_text_recursive(ed._troop_detail_box, "ランダムグループ1")
		var has_rg2 := _find_option_text_recursive(ed._troop_detail_box, "ランダムグループ2")
		var has_rg3 := _find_option_text_recursive(ed._troop_detail_box, "ランダムグループ3")
		_assert_true(has_rg1 and has_rg2 and has_rg3, "初期出現敵キャラ選択UIにランダムグループ1〜3選択肢あり")

		# 一時保存・再読み込み検証（新規項目）
		var tr0: EnemyTroopData = ed._enemy_troop_db.troops[0]
		esc_spin.value = 0.6543
		esc_chk.button_pressed = true
		var re := EnemyTroopRandomEntry.new()
		re.enemy_id = "enemy_goblin"
		re.weight = 3.5
		tr0.random_group_1 = [re]
		var tmp_troop_path := "user://__tmp_troop_test.tres"
		_assert_eq_int(ResourceSaver.save(ed._enemy_troop_db, tmp_troop_path), OK, "EnemyTroopDatabase 一時保存成功")
		var reloaded_tr_db := ResourceLoader.load(tmp_troop_path, "", ResourceLoader.CACHE_MODE_IGNORE) as EnemyTroopDatabase
		_assert_true(reloaded_tr_db != null and reloaded_tr_db.troops.size() >= 1, "EnemyTroopDatabase 再読み込み成功")
		if reloaded_tr_db != null and reloaded_tr_db.troops.size() >= 1:
			var rtr: EnemyTroopData = reloaded_tr_db.troops[0]
			_assert_near(rtr.escape_success_rate, 0.6543, "再読み込み後も escape_success_rate=0.6543 維持")
			_assert_true(rtr.escape_affected_by_enemy_level, "再読み込み後も escape_affected_by_enemy_level=true 維持")
			_assert_eq_int(rtr.random_group_1.size(), 1, "再読み込み後も random_group_1 維持")
			if rtr.random_group_1.size() >= 1:
				_assert_eq_str(rtr.random_group_1[0].enemy_id, "enemy_goblin", "random_group_1[0].enemy_id 維持")
				_assert_near(rtr.random_group_1[0].weight, 3.5, "random_group_1[0].weight 維持")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_troop_path))

	# スキルUI確認
	var active_skill_idx := -1
	for i in range(ed._skill_db.skills.size()):
		if ed._skill_db.skills[i] != null and ed._skill_db.skills[i].action_type != 8:
			active_skill_idx = i
			break
	if active_skill_idx >= 0:
		ed._selected_skill_idx = active_skill_idx
		ed._rebuild_skill_detail()
		await process_frame
		var w_aff_chk := _find_checkbox_by_text(ed._skill_detail_box, "武器特性の影響を受ける（属性付与・状態付与・武器回避/ガード無視・武器吸収等）")
		var w_rep_chk := _find_checkbox_by_text(ed._skill_detail_box, "武器の数だけ連撃を行う（素手時は1回扱い）")
		_assert_true(w_aff_chk != null, "スキルUIに「武器特性の影響を受ける」CheckBox あり")
		_assert_true(w_rep_chk != null, "スキルUIに「武器の数だけ連撃を行う」CheckBox あり")
		_assert_true(_find_label_recursive(ed._skill_detail_box, "追加発動用スキル種別"), "スキルUIに「追加発動用スキル種別」あり")

		w_aff_chk.button_pressed = true
		w_rep_chk.button_pressed = true
		var tmp_sk_path := "user://__tmp_skill_weapon_test.tres"
		_assert_eq_int(ResourceSaver.save(ed._skill_db, tmp_sk_path), OK, "SkillDatabase 一時保存成功")
		var reloaded_sk_db := ResourceLoader.load(tmp_sk_path, "", ResourceLoader.CACHE_MODE_IGNORE) as SkillDatabase
		_assert_true(reloaded_sk_db != null and reloaded_sk_db.skills.size() > active_skill_idx, "SkillDatabase 再読み込み成功")
		if reloaded_sk_db != null and reloaded_sk_db.skills.size() > active_skill_idx:
			var rsk: SkillData = reloaded_sk_db.skills[active_skill_idx]
			_assert_true(rsk.affected_by_weapon, "再読み込み後も affected_by_weapon=true 維持")
			_assert_true(rsk.repeat_by_weapon_count, "再読み込み後も repeat_by_weapon_count=true 維持")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_sk_path))

	ed.queue_free()

func _find_label_recursive(node: Node, target_text: String) -> bool:
	if node == null:
		return false
	if node is Label and (node as Label).text == target_text:
		return true
	for child in node.get_children():
		if _find_label_recursive(child, target_text):
			return true
	return false

func _find_checkbox_by_text(node: Node, target_text: String) -> CheckBox:
	if node == null:
		return null
	if node is CheckBox and (node as CheckBox).text == target_text:
		return node as CheckBox
	for child in node.get_children():
		var res := _find_checkbox_by_text(child, target_text)
		if res != null:
			return res
	return null

func _find_spinbox_by_label(node: Node, label_text: String) -> SpinBox:
	if node == null:
		return null
	if node is HBoxContainer:
		var has_lbl := false
		var found_spin: SpinBox = null
		for c in node.get_children():
			if c is Label and (c as Label).text == label_text:
				has_lbl = true
			elif c is SpinBox:
				found_spin = c as SpinBox
		if has_lbl and found_spin != null:
			return found_spin
	for child in node.get_children():
		var res := _find_spinbox_by_label(child, label_text)
		if res != null:
			return res
	return null

func _find_option_text_recursive(node: Node, target_text: String) -> bool:
	if node == null:
		return false
	if node is OptionButton:
		var opt := node as OptionButton
		for i in range(opt.item_count):
			if opt.get_item_text(i) == target_text:
				return true
	for child in node.get_children():
		if _find_option_text_recursive(child, target_text):
			return true
	return false
