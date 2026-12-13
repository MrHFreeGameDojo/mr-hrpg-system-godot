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


func _assert_near(actual: float, expected: float, label: String, eps: float = 1e-4) -> void:
	if absf(actual - expected) <= eps:
		_passed += 1
		print("[PASS] %s (actual=%.4f, expected=%.4f)" % [label, actual, expected])
	else:
		_failed += 1
		printerr("[FAIL] %s (actual=%.4f, expected=%.4f)" % [label, actual, expected])


func _initialize() -> void:
	print("=== 敵バトラー「習得パッシブ」＆「行動パターン」総合テスト開始 ===")
	await _test_passive_only_for_enemy_and_ally_unchanged()
	await _test_conditions_and_fallback_wait()
	await _test_priority_weighted_lottery()
	await _test_target_strategies()
	await _test_escape_summon_transform()
	await _test_database_editor_ui_smoke()
	print("=== 結果: PASS=%d / FAIL=%d ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _make_base_databases() -> Dictionary:
	var elem_db := ElementDatabase.new()
	var cond_db := ConditionDatabase.new()
	var tag_db := TagConditionDatabase.new()
	var status_db := StatusEffectDatabase.new()
	var skill_db := SkillDatabase.new()
	var battler_db := BattlerDatabase.new()

	var passive_atk := SkillData.new()
	passive_atk.skill_id = "p_atk_up"
	passive_atk.display_name = "パッシブ攻撃UP"
	passive_atk.action_type = SkillData.ACTION_TYPE_PASSIVE
	var prof := StatModifierProfile.new()
	prof.attack_flat = 10
	passive_atk.stat_changes = prof

	var active_slash := SkillData.new()
	active_slash.skill_id = "s_slash"
	active_slash.display_name = "強斬り"
	active_slash.action_type = SkillData.ACTION_TYPE_SKILL_PHYSICAL
	active_slash.damage_type = SkillData.DAMAGE_TYPE_PHYSICAL
	active_slash.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	active_slash.attack_power_multiplier = 1.5
	active_slash.mp_cost = 5

	var active_revive := SkillData.new()
	active_revive.skill_id = "s_revive"
	active_revive.display_name = "敵蘇生"
	active_revive.action_type = SkillData.ACTION_TYPE_HEAL
	active_revive.target_scope = SkillData.TARGET_SCOPE_SINGLE_ALLY
	active_revive.base_power = 50
	active_revive.revive_target = true
	active_revive.revive_fail_if_alive = true

	skill_db.skills = [passive_atk, active_slash, active_revive]

	var cond_lv5 := ConditionData.new()
	cond_lv5.condition_id = "cond_lv_gte_5"
	cond_lv5.display_name = "Lv5以上"
	cond_lv5.level_min_enabled = true
	cond_lv5.level_min_value = 5
	cond_db.conditions = [cond_lv5]

	return {
		"elem_db": elem_db,
		"cond_db": cond_db,
		"tag_db": tag_db,
		"status_db": status_db,
		"skill_db": skill_db,
		"battler_db": battler_db,
	}


func _make_bm(dbs: Dictionary) -> BattleManager:
	var bm := BattleManager.new()
	bm.battle_mode = BattleManager.BATTLE_MODE_TURN_BASED
	bm.auto_finish_presentation = true
	bm.element_database = dbs["elem_db"]
	bm.condition_database = dbs["cond_db"]
	bm.tag_condition_database = dbs["tag_db"]
	bm.status_effect_database = dbs["status_db"]
	bm.skill_database = dbs["skill_db"]
	bm.battler_database = dbs["battler_db"]
	root.add_child(bm)
	return bm


func _make_ally(id: String, name: String, lv: int, hp: int, agi: int = 10) -> BattlerData:
	var a := BattlerData.new()
	a.battler_id = id
	a.display_name = name
	a.is_ally = true
	a.level = lv
	a.initial_level = lv
	a.max_hp = hp
	a.max_mp = 50
	a.attack = 15
	a.defense = 10
	a.agility = agi
	return a


func _make_enemy(id: String, name: String, lv: int, hp: int, agi: int = 20) -> BattlerData:
	var e := BattlerData.new()
	e.battler_id = id
	e.display_name = name
	e.is_ally = false
	e.level = lv
	e.max_hp = hp
	e.max_mp = 50
	e.max_tp = 100
	e.initial_tp = 50
	e.attack = 20
	e.defense = 10
	e.agility = agi
	e.reward_exp = 100
	e.reward_gold = 200
	return e


func _test_passive_only_for_enemy_and_ally_unchanged() -> void:
	print("--- 1. 敵「習得パッシブ」パッシブ限定 & 味方非変更テスト ---")
	var dbs := _make_base_databases()
	var ally := _make_ally("ally_1", "味方", 1, 100, 5)
	var le := SkillLearnEntry.new()
	le.skill_id = "s_slash"
	le.learn_level = 1
	ally.learnable_skills = [le]

	var enemy := _make_enemy("enemy_1", "敵", 1, 100, 20)
	enemy.skill_ids = PackedStringArray(["p_atk_up", "s_slash"]) # 非パッシブが混入していても除外されること

	(dbs["battler_db"] as BattlerDatabase).battlers = [ally, enemy]
	var bm := _make_bm(dbs)
	bm.start_battle([ally], [enemy])

	var states := bm.get_all_battler_states()
	var ally_st: BattlerState = states[0]
	var enemy_st: BattlerState = states[1]

	_assert_eq_int(ally_st.get_skills().size(), 1, "味方は従来通りアクティブスキルを習得できる")
	_assert_eq_int(enemy_st.get_skills().size(), 1, "敵はパッシブスキルのみ解決される")
	_assert_true(enemy_st.get_skills()[0].skill_id == "p_atk_up", "敵の解決済みスキルがパッシブのみである")
	_assert_eq_int(enemy_st.get_effective_attack(), 30, "敵の習得パッシブ効果（ATK+10）が適用されている")
	bm.queue_free()
	await process_frame


func _test_conditions_and_fallback_wait() -> void:
	print("--- 2. 行動パターン条件7種 & AND評価 & 未成立時「待機」フォールバックテスト ---")
	var dbs := _make_base_databases()
	var ally1 := _make_ally("ally_1", "味方1", 5, 200, 5)
	var ally2 := _make_ally("ally_2", "味方2", 7, 200, 4) # 平均Lv = 6.0
	var enemy := _make_enemy("enemy_1", "条件テスト敵", 5, 100, 30)
	enemy.extra_action_guaranteed = 1 # 1ターンに2回行動
	(dbs["battler_db"] as BattlerDatabase).battlers = [ally1, ally2, enemy]

	var actions_log: Array[Dictionary] = []
	var bm := _make_bm(dbs)
	bm.action_executed.connect(func(res: Dictionary) -> void:
		actions_log.append(res)
	)
	bm.command_requested.connect(func(actor_id: int, actor_st: BattlerState) -> void:
		if actor_st.get_team() == BattleManager.BATTLE_TEAM_ENEMY:
			bm.execute_enemy_ai_turn(actor_id)
		else:
			var act := BattleAction.new()
			act.actor_id = actor_id
			act.action_type = BattleAction.ACTION_TYPE_WAIT
			bm.submit_action(act)
	)

	# パターンA: 複数行動=2回目 & ターン=1 + 2*α (1,3,5...) & パーティLv範囲 5..7 & HP 0.5..1.0 & 敵側1人汎用条件(Lv5以上) -> 防御
	var p_def := EnemyActionPattern.new()
	p_def.action_kind = EnemyActionPattern.ENEMY_ACTION_DEFENSE
	p_def.priority = 10
	var c1 := EnemyActionCondition.new()
	c1.condition_type = EnemyActionCondition.ENEMY_COND_MULTI_ACTION
	c1.action_index = 2
	var c2 := EnemyActionCondition.new()
	c2.condition_type = EnemyActionCondition.ENEMY_COND_TURN
	c2.turn_start = 1
	c2.turn_step = 2
	var c3 := EnemyActionCondition.new()
	c3.condition_type = EnemyActionCondition.ENEMY_COND_PARTY_LEVEL
	c3.party_level_mode = EnemyActionCondition.PARTY_LEVEL_MODE_RANGE
	c3.level_min = 5
	c3.level_max = 7
	var c4 := EnemyActionCondition.new()
	c4.condition_type = EnemyActionCondition.ENEMY_COND_HP_RATE
	c4.target_scope = EnemyActionCondition.ENEMY_COND_SCOPE_SELF
	c4.min_rate = 0.5
	c4.max_rate = 1.0
	var c5 := EnemyActionCondition.new()
	c5.condition_type = EnemyActionCondition.ENEMY_COND_GENERIC
	c5.target_scope = EnemyActionCondition.ENEMY_COND_SCOPE_SINGLE_FOE
	c5.generic_condition_id = "cond_lv_gte_5"
	p_def.conditions = [c1, c2, c3, c4, c5]

	# パターンB: パーティLv自分より強い (割合0.1 => 5*1.1=5.5 <= 6.0 なので成立) & TP全体0.4..0.6 & 複数行動=1回目 -> スキル
	var p_sk := EnemyActionPattern.new()
	p_sk.action_kind = EnemyActionPattern.ENEMY_ACTION_SKILL
	p_sk.skill_id = "s_slash"
	p_sk.priority = 8
	var cs1 := EnemyActionCondition.new()
	cs1.condition_type = EnemyActionCondition.ENEMY_COND_PARTY_LEVEL
	cs1.party_level_mode = EnemyActionCondition.PARTY_LEVEL_MODE_STRONGER
	cs1.level_diff_rate = 0.1
	var cs2 := EnemyActionCondition.new()
	cs2.condition_type = EnemyActionCondition.ENEMY_COND_TP_RATE
	cs2.target_scope = EnemyActionCondition.ENEMY_COND_SCOPE_ALL_ALLIES
	cs2.min_rate = 0.4
	cs2.max_rate = 0.6
	var cs3 := EnemyActionCondition.new()
	cs3.condition_type = EnemyActionCondition.ENEMY_COND_MULTI_ACTION
	cs3.action_index = 1
	p_sk.conditions = [cs1, cs2, cs3]

	enemy.action_patterns = [p_def, p_sk]

	bm.start_battle([ally1, ally2], [enemy])
	# ターン1: 敵1回目 -> スキル(s_slash), 敵2回目 -> 防御
	for _i in range(40):
		await process_frame
		if actions_log.size() >= 2:
			break

	_assert_true(actions_log.size() >= 2, "敵の2回行動が実行された")
	_assert_eq_int(int(actions_log[0].get("action_type", -1)), BattleAction.ACTION_TYPE_SKILL_PHYSICAL, "1回目の行動条件が成立しスキルを実行")
	_assert_eq_int(int(actions_log[1].get("action_type", -1)), BattleAction.ACTION_TYPE_GUARD, "2回目の行動条件（AND全成立）で防御を実行")
	bm.queue_free()

	# パターンが空の敵は「待機」になることを検証
	var enemy_empty := _make_enemy("enemy_empty", "無行動敵", 1, 100, 30)
	var bm2 := _make_bm(dbs)
	var empty_log: Array[Dictionary] = []
	bm2.action_executed.connect(func(res: Dictionary) -> void:
		empty_log.append(res)
	)
	bm2.command_requested.connect(func(actor_id: int, actor_st: BattlerState) -> void:
		if actor_st.get_team() == BattleManager.BATTLE_TEAM_ENEMY:
			bm2.execute_enemy_ai_turn(actor_id)
	)
	bm2.start_battle([ally1], [enemy_empty])
	for _i in range(20):
		await process_frame
		if not empty_log.is_empty():
			break
	_assert_true(not empty_log.is_empty(), "パターン未設定の敵が行動した")
	_assert_eq_int(int(empty_log[0].get("action_type", -1)), BattleAction.ACTION_TYPE_WAIT, "パターン未設定時は「待機」になる")
	bm2.queue_free()
	await process_frame


func _test_priority_weighted_lottery() -> void:
	print("--- 3. 優先度重み付け抽選 (5,4,3,2,1,0) 検証テスト ---")
	var dbs := _make_base_databases()
	var ally := _make_ally("ally_1", "味方", 1, 99999, 1)
	var enemy := _make_enemy("enemy_prio", "抽選テスト敵", 1, 99999, 50)
	(dbs["battler_db"] as BattlerDatabase).battlers = [ally, enemy]

	# 優先度 4, 5, 6, 7, 8, 9, 10 を登録
	var counts := { 4: 0, 5: 0, 6: 0, 7: 0, 8: 0, 9: 0, 10: 0 }
	var patterns: Array[EnemyActionPattern] = []
	for p in [4, 5, 6, 7, 8, 9, 10]:
		var pat := EnemyActionPattern.new()
		pat.priority = p
		if p <= 5:
			# 4, 5 は重み0で絶対選ばれないことを検証するため「逃げる」にしておく
			pat.action_kind = EnemyActionPattern.ENEMY_ACTION_ESCAPE
		else:
			pat.action_kind = EnemyActionPattern.ENEMY_ACTION_SKILL
			pat.skill_id = "s_slash"
			# mp消費で止まらないように MP を潤沢にするため wait/guard/attack 等に分ける代わりに、
			# 個別スキルを作って action_name で集計する
			var sk := SkillData.new()
			sk.skill_id = "sk_prio_%d" % p
			sk.display_name = "P%d" % p
			sk.action_type = SkillData.ACTION_TYPE_WAIT
			(dbs["skill_db"] as SkillDatabase).skills.append(sk)
			pat.skill_id = sk.skill_id
		patterns.append(pat)
	enemy.action_patterns = patterns

	var bm := _make_bm(dbs)
	bm.set_random_seed(12345)
	var picked_names: Array[String] = []
	bm.action_executed.connect(func(res: Dictionary) -> void:
		picked_names.append(str(res.get("action_name", "")))
	)
	bm.command_requested.connect(func(actor_id: int, actor_st: BattlerState) -> void:
		if actor_st.get_team() == BattleManager.BATTLE_TEAM_ENEMY:
			bm.execute_enemy_ai_turn(actor_id)
		else:
			var act := BattleAction.new()
			act.actor_id = actor_id
			act.action_type = BattleAction.ACTION_TYPE_WAIT
			bm.submit_action(act)
	)
	bm.start_battle([ally], [enemy])

	var trials := 200
	var safety := 0
	while picked_names.size() < trials and safety < 3000:
		await process_frame
		safety += 1

	for nm in picked_names:
		for p in [6, 7, 8, 9, 10]:
			if nm == "P%d" % p:
				counts[p] += 1
		if nm == "逃げる":
			counts[4] += 1

	_assert_eq_int(counts[4] + counts[5], 0, "max_priority - 5 以下（優先度4,5）は一度も選ばれない")
	_assert_true(counts[10] > counts[8] and counts[8] > counts[6], "重み比率 (10 > 8 > 6) に従って抽選されている (10:%d, 8:%d, 6:%d)" % [counts[10], counts[8], counts[6]])
	bm.queue_free()
	await process_frame


func _test_target_strategies() -> void:
	print("--- 4. 行動対象10種のターゲット選択テスト ---")
	var dbs := _make_base_databases()
	var a_low := _make_ally("a_low", "HP低", 1, 100, 1)
	var a_high := _make_ally("a_high", "HP高", 6, 300, 1)
	var enemy := _make_enemy("e_tgt", "狙い撃ち敵", 1, 500, 50)
	(dbs["battler_db"] as BattlerDatabase).battlers = [a_low, a_high, enemy]

	var pat := EnemyActionPattern.new()
	pat.action_kind = EnemyActionPattern.ENEMY_ACTION_ATTACK
	pat.priority = 5
	pat.target_strategy = EnemyActionPattern.TARGET_STRATEGY_CONDITION_RANDOM
	pat.target_condition_id = "cond_lv_gte_5" # a_high (Lv6) のみ合致
	enemy.action_patterns = [pat]

	var bm := _make_bm(dbs)
	var last_target_ids: Array[int] = []
	bm.action_executed.connect(func(res: Dictionary) -> void:
		var t_arr: Array = res.get("targets", [])
		if not t_arr.is_empty():
			last_target_ids.append(int(t_arr[0].get("target_id", -1)))
	)
	bm.command_requested.connect(func(actor_id: int, actor_st: BattlerState) -> void:
		if actor_st.get_team() == BattleManager.BATTLE_TEAM_ENEMY:
			bm.execute_enemy_ai_turn(actor_id)
	)
	bm.start_battle([a_low, a_high], [enemy])
	var st_high: BattlerState = bm.get_all_battler_states()[1]
	for _i in range(20):
		await process_frame
		if not last_target_ids.is_empty():
			break
	_assert_eq_int(last_target_ids.back() if not last_target_ids.is_empty() else -1, st_high.get_instance_id(), "汎用条件合致ランダムで Lv6 の味方のみが対象に選ばれる")

	# HP割合最低（a_high の HP を減らして割合最低にする: 30/300=10% vs 100/100=100%）
	pat.target_strategy = EnemyActionPattern.TARGET_STRATEGY_LOWEST_HP_RATE
	bm.start_battle([a_low, a_high], [enemy])
	var states2 := bm.get_all_battler_states()
	states2[1].apply_damage(270)
	last_target_ids.clear()
	for _i in range(20):
		await process_frame
		if not last_target_ids.is_empty():
			break
	_assert_eq_int(last_target_ids.back() if not last_target_ids.is_empty() else -1, states2[1].get_instance_id(), "HP割合が最低の対象が選ばれる")

	# 戦闘不能対象ランダム（敵蘇生スキル）
	var e_dead := _make_enemy("e_dead", "倒れ敵", 1, 100, 1)
	(dbs["battler_db"] as BattlerDatabase).battlers = [a_low, enemy, e_dead]
	var pat_rev := EnemyActionPattern.new()
	pat_rev.action_kind = EnemyActionPattern.ENEMY_ACTION_SKILL
	pat_rev.skill_id = "s_revive"
	pat_rev.priority = 10
	pat_rev.target_strategy = EnemyActionPattern.TARGET_STRATEGY_DEAD_RANDOM
	enemy.action_patterns = [pat_rev]
	bm.start_battle([a_low], [enemy, e_dead])
	var states3 := bm.get_all_battler_states()
	var dead_st: BattlerState = states3[2]
	dead_st.apply_damage(999)
	_assert_true(not dead_st.is_alive(), "テスト前準備として仲間敵が戦闘不能になった")
	for _i in range(20):
		await process_frame
		if dead_st.is_alive():
			break
	_assert_true(dead_st.is_alive(), "戦闘不能ランダム＋蘇生スキルで戦闘不能の仲間が蘇生された")
	bm.queue_free()
	await process_frame


func _test_escape_summon_transform() -> void:
	print("--- 5. 逃げる・仲間を呼ぶ(最大数制約＆報酬減少率)・変身(HP/MP引継3種) テスト ---")
	var dbs := _make_base_databases()
	var ally := _make_ally("ally_1", "勇者", 10, 9999, 1)
	var summoner := _make_enemy("e_sum", "呼び出し親", 1, 100, 50)
	summoner.reward_exp = 100
	summoner.reward_gold = 100
	var minion := _make_enemy("e_min", "子分", 1, 100, 10)
	minion.reward_exp = 100
	minion.reward_gold = 200
	var boss_form := _make_enemy("e_boss", "変身後ボス", 1, 500, 40)
	boss_form.max_mp = 200

	(dbs["battler_db"] as BattlerDatabase).battlers = [ally, summoner, minion, boss_form]

	# 5-1. 仲間を呼ぶ（max_enemy_count = 2 なので 1体だけ呼べて2回目以降は呼ばれない）＆ 報酬減少率 0.5
	var pat_sum := EnemyActionPattern.new()
	pat_sum.action_kind = EnemyActionPattern.ENEMY_ACTION_SUMMON
	pat_sum.summon_battler_id = "e_min"
	pat_sum.summon_reward_reduction_rate = 0.5
	pat_sum.priority = 10
	summoner.action_patterns = [pat_sum]

	var bm := _make_bm(dbs)
	bm.max_enemy_count = 2
	bm.command_requested.connect(func(actor_id: int, actor_st: BattlerState) -> void:
		if actor_st.get_team() == BattleManager.BATTLE_TEAM_ENEMY:
			bm.execute_enemy_ai_turn(actor_id)
		else:
			var act := BattleAction.new()
			act.actor_id = actor_id
			act.action_type = BattleAction.ACTION_TYPE_WAIT
			bm.submit_action(act)
	)
	bm.start_battle([ally], [summoner])
	for _i in range(20):
		await process_frame
		if bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY).size() >= 2:
			break
	_assert_eq_int(bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY).size(), 2, "仲間を呼ぶで敵が2体に増えた（上限2）")
	var summoned_st: BattlerState = bm.get_all_battler_states()[2]
	_assert_eq_int(summoned_st.get_effective_reward_exp(), 50, "召喚敵の報酬EXPが減少率0.5で半分 (50) になった")
	_assert_eq_int(summoned_st.get_effective_reward_gold(), 100, "召喚敵の報酬Gが減少率0.5で半分 (100) になった")

	# 2体目の行動でさらに呼ばないこと（上限2に達しているため）
	for _i in range(10):
		await process_frame
	_assert_eq_int(bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY).size(), 2, "敵グループ最大数(2)を超えて召喚されない")

	# 5-2. 逃げる（親が逃げた場合、戦闘から除外され親の報酬が0になる）
	var pat_esc := EnemyActionPattern.new()
	pat_esc.action_kind = EnemyActionPattern.ENEMY_ACTION_ESCAPE
	pat_esc.priority = 20
	summoner.action_patterns = [pat_esc]
	minion.action_patterns = [] # 子分は待機

	var awarded := {}
	bm.experience_awarded.connect(func(summary: Dictionary) -> void:
		awarded.merge(summary, true)
	)
	bm.start_battle([ally], [summoner, minion])
	var st_sum: BattlerState = bm.get_all_battler_states()[1]
	var st_min: BattlerState = bm.get_all_battler_states()[2]
	for _i in range(20):
		await process_frame # summoner が逃げる
		if st_sum.is_escaped():
			break
	_assert_true(st_sum.is_escaped(), "逃げた敵が is_escaped() == true になる")
	_assert_true(not st_sum.is_alive(), "逃げた敵は場から除外され is_alive() == false")
	_assert_eq_int(st_sum.get_effective_reward_exp(), 0, "逃げた敵の獲得EXPが0になる")
	_assert_eq_int(st_sum.get_effective_reward_gold(), 0, "逃げた敵の獲得Gが0になる")

	# 子分を倒すと勝利になり、子分のみの報酬 (100 EXP / 200 G) を獲得する
	st_min.apply_damage(999)
	for _i in range(20):
		await process_frame
		if bm.get_current_state() == BattleManager.BATTLE_STATE_VICTORY:
			break
	_assert_eq_int(bm.get_current_state(), BattleManager.BATTLE_STATE_VICTORY, "残敵撃破で勝利状態になる")
	_assert_eq_int(int(awarded.get("total_exp", -1)), 100, "逃げた敵を除いた EXP のみ獲得 (100)")
	_assert_eq_int(int(awarded.get("total_gold", -1)), 200, "逃げた敵を除いた G のみ獲得 (200)")

	# 5-3. 変身（HP/MP 引き継ぎ3方式）
	for mode_test in [
		{ "mode": EnemyActionPattern.TRANSFORM_KEEP_VALUE, "exp_hp": 50, "exp_mp": 25, "label": "現在値そのまま" },
		{ "mode": EnemyActionPattern.TRANSFORM_FULL_RECOVER, "exp_hp": 500, "exp_mp": 200, "label": "全回復" },
		{ "mode": EnemyActionPattern.TRANSFORM_KEEP_RATIO, "exp_hp": 250, "exp_mp": 100, "label": "割合そのまま(50%)" },
	]:
		var e_tr := _make_enemy("e_tr", "変身前", 1, 100, 50)
		var pat_tr := EnemyActionPattern.new()
		pat_tr.action_kind = EnemyActionPattern.ENEMY_ACTION_TRANSFORM
		pat_tr.transform_battler_id = "e_boss"
		pat_tr.transform_hp_mp_mode = mode_test["mode"]
		pat_tr.priority = 10
		e_tr.action_patterns = [pat_tr]
		bm.start_battle([ally], [e_tr])
		var st_tr: BattlerState = bm.get_all_battler_states()[1]
		st_tr.apply_damage(50)    # 50/100 (50%)
		st_tr.consume_mp(25)      # 25/50 (50%)
		for _i in range(20):
			await process_frame
			if st_tr.get_display_name() == "変身後ボス":
				break
		_assert_true(st_tr.get_display_name() == "変身後ボス", "変身後に表示名が更新された (%s)" % mode_test["label"])
		_assert_eq_int(st_tr.get_current_hp(), mode_test["exp_hp"], "変身後HP (%s)" % mode_test["label"])
		_assert_eq_int(st_tr.get_current_mp(), mode_test["exp_mp"], "変身後MP (%s)" % mode_test["label"])
	bm.queue_free()
	await process_frame


func _test_database_editor_ui_smoke() -> void:
	print("--- 6. DatabaseEditor 敵「習得パッシブ」＆「行動パターン」UI スモークテスト ---")
	var packed := load("res://editor/scenes/database_editor_scene.tscn") as PackedScene
	_assert_true(packed != null, "database_editor_scene.tscn を読み込める")
	if packed == null:
		return
	var editor := packed.instantiate()
	root.add_child(editor)
	await process_frame

	# 敵バトラー（インデックス2: enemy_goblin）を選択してUIを再構築
	var enemy_idx := -1
	for i in range(editor._battler_db.battlers.size()):
		var b: BattlerData = editor._battler_db.battlers[i]
		if b != null and not b.is_ally:
			enemy_idx = i
			break
	_assert_true(enemy_idx >= 0, "敵バトラーがDBに存在する")
	if enemy_idx >= 0:
		editor._selected_battler_idx = enemy_idx
		editor._rebuild_battler_detail()
		await process_frame
		var found_passive_lbl := false
		var found_pattern_lbl := false
		var found_old_skill_lbl := false
		var stack: Array[Node] = [editor._battler_rates_box]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			if n is Label:
				var txt := (n as Label).text
				if txt.contains("習得パッシブ"):
					found_passive_lbl = true
				if txt.contains("行動パターン（敵のみ"):
					found_pattern_lbl = true
				if txt.contains("習得スキル"):
					found_old_skill_lbl = true
			for ch in n.get_children():
				stack.append(ch)
		_assert_true(found_passive_lbl, "敵バトラー画面に「習得パッシブ」が表示される")
		_assert_true(found_pattern_lbl, "敵バトラー画面に「行動パターン」が表示される")
		_assert_true(not found_old_skill_lbl, "敵バトラー画面に旧「習得スキル」が表示されない")

	editor.queue_free()
	await process_frame
