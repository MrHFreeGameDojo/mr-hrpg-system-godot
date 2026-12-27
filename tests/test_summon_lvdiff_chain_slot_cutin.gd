extends SceneTree

## 仲間呼び上限・レベル差報酬補正・敵グループ連戦・アイテムスロット制・カットイン 総合検証テスト

var _passed: int = 0
var _failed: int = 0


func _assert(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % label)
	else:
		_failed += 1
		printerr("[FAIL] %s" % label)


func _initialize() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	print("=== Test Suite: Summon Limit / LvDiff Rewards / Chain Battle / Item Slots / Cut-in ===")
	_test_defaults_and_backward_compat()
	await _test_summon_limits()
	await _test_level_diff_reward_correction()
	await _test_chain_battle_conditions_and_flow()
	await _test_item_slot_system_and_save_load()
	await _test_cutin_resolution_and_signal()
	await _test_editor_and_menu_ui_smoke()

	print("=== Summary: PASS=%d FAIL=%d ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _make_battler(bid: String, dname: String, is_ally: bool, lv: int = 1, hp: int = 100, atk: int = 50, agi: int = 20) -> BattlerData:
	var b := BattlerData.new()
	b.battler_id = bid
	b.display_name = dname
	b.is_ally = is_ally
	b.level = lv
	b.initial_level = maxi(1, lv)
	b.max_level = 99
	b.max_hp = hp
	b.max_mp = 50
	b.attack = atk
	b.defense = 10
	b.agility = agi
	b.reward_exp = 100
	b.reward_gold = 100
	return b


func _test_defaults_and_backward_compat() -> void:
	var b := BattlerData.new()
	_assert(b.summon_tag == "", "BattlerData default summon_tag is empty")
	_assert(not b.disable_exp_level_diff_correction, "BattlerData default disable_exp_level_diff_correction is false")
	_assert(not b.disable_gold_level_diff_correction, "BattlerData default disable_gold_level_diff_correction is false")
	_assert(b.max_item_slots == 0, "BattlerData default max_item_slots is 0")
	_assert(b.cutin_graphic_path == "", "BattlerData default cutin_graphic_path is empty")

	var sk := SkillData.new()
	_assert(not sk.use_cutin, "SkillData default use_cutin is false")

	var sys := GameSystemDatabase.new()
	_assert(sys.summon_limits.is_empty(), "GameSystemDatabase default summon_limits is empty")
	_assert(not sys.enable_exp_level_diff_correction, "GameSystemDatabase default enable_exp_level_diff_correction is false")
	_assert(not sys.enable_gold_level_diff_correction, "GameSystemDatabase default enable_gold_level_diff_correction is false")
	_assert(not sys.use_item_slots, "GameSystemDatabase default use_item_slots is false")

	var tr := EnemyTroopData.new()
	_assert(tr.chain_entries.is_empty(), "EnemyTroopData default chain_entries is empty")
	_assert(tr.common_event_chain_end == "", "EnemyTroopData default common_event_chain_end is empty")


func _test_summon_limits() -> void:
	var sys := GameSystemDatabase.new()
	var lim_gob := SummonLimitEntry.new()
	lim_gob.tag_name = "goblin"
	lim_gob.max_count = 2
	var lim_untagged := SummonLimitEntry.new()
	lim_untagged.tag_name = ""
	lim_untagged.max_count = 1
	var lim_unlimited := SummonLimitEntry.new()
	lim_unlimited.tag_name = "slime"
	lim_unlimited.max_count = 0
	var lims: Array[SummonLimitEntry] = [lim_gob, lim_untagged, lim_unlimited]
	sys.summon_limits = lims

	_assert(sys.get_summon_limit_for_tag("goblin") == 2, "SystemDB summon limit for tag 'goblin' == 2")
	_assert(sys.get_summon_limit_for_tag("") == 1, "SystemDB summon limit for untagged == 1")
	_assert(sys.get_summon_limit_for_tag("slime") == 0, "SystemDB summon limit for 'slime' (0=unlimited) == 0")
	_assert(sys.get_summon_limit_for_tag("unknown") == 0, "SystemDB summon limit for unknown tag == 0")

	var hero := _make_battler("hero", "Hero", true, 5, 500, 10, 5)
	var boss := _make_battler("boss", "Boss", false, 5, 500, 10, 50)
	var gob := _make_battler("gob", "Goblin", false, 3, 50, 5, 1)
	gob.summon_tag = "goblin"
	var untagged_mob := _make_battler("bat", "Bat", false, 3, 50, 5, 1)
	untagged_mob.summon_tag = ""
	var slime := _make_battler("slime", "Slime", false, 3, 50, 5, 1)
	slime.summon_tag = "slime"

	var bdb := BattlerDatabase.new()
	var b_arr: Array[BattlerData] = [hero, boss, gob, untagged_mob, slime]
	bdb.battlers = b_arr

	var bm := BattleManager.new()
	bm.battler_database = bdb
	bm.game_system_database = sys
	bm.auto_finish_presentation = true
	bm.max_enemy_count = 10
	root.add_child(bm)

	var holder := { "last": {} }
	bm.action_executed.connect(func(res: Dictionary) -> void:
		holder["last"] = res
	)

	var p_arr: Array[BattlerData] = [hero]
	var e_arr: Array[BattlerData] = [boss]
	bm.start_battle(p_arr, e_arr)

	# ヘルパー：次のアクティブアクターになるまで進めて召喚を実行
	var do_summon := func(target_id: String) -> Dictionary:
		for _step in range(30):
			if bm.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND:
				var aid := bm.get_active_actor_id()
				var st := bm.get_battler_state(aid)
				if st != null and st.get_team() == BattleManager.BATTLE_TEAM_ENEMY and st.get_source_data().battler_id == "boss":
					var act := BattleAction.new()
					act.actor_id = aid
					act.action_type = BattleAction.ACTION_TYPE_ENEMY_SUMMON
					act.target_scope = SkillData.TARGET_SCOPE_SELF
					act.action_name = "仲間を呼ぶ"
					act.summon_battler_id = target_id
					bm.submit_action(act)
					await process_frame
					await process_frame
					return holder["last"] as Dictionary
				else:
					var wait_act := BattleAction.new()
					wait_act.actor_id = aid
					wait_act.action_type = BattleAction.ACTION_TYPE_WAIT
					wait_act.target_scope = SkillData.TARGET_SCOPE_SELF
					bm.submit_action(wait_act)
			await process_frame
		return {}

	var r1: Dictionary = await do_summon.call("gob")
	_assert(bool(r1.get("succeeded", false)), "Summon tagged 'goblin' #1 succeeds")
	_assert(bm.get_summon_count_for_tag("goblin") == 1, "Summon count for 'goblin' == 1")
	var r2: Dictionary = await do_summon.call("gob")
	_assert(bool(r2.get("succeeded", false)), "Summon tagged 'goblin' #2 succeeds")
	_assert(bm.get_summon_count_for_tag("goblin") == 2, "Summon count for 'goblin' == 2")
	_assert(not bm.can_summon_battler_id("gob"), "can_summon_battler_id('gob') becomes false at limit")
	var enemies_before_fail := bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY).size()
	var r3: Dictionary = await do_summon.call("gob")
	_assert(not bool(r3.get("succeeded", true)), "Summon tagged 'goblin' #3 fails at limit")
	_assert(bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY).size() == enemies_before_fail, "Enemy count unchanged after summon limit failure")

	# タグ無し上限=1 の確認
	var u1: Dictionary = await do_summon.call("bat")
	_assert(bool(u1.get("succeeded", false)), "Summon untagged #1 succeeds")
	var u2: Dictionary = await do_summon.call("bat")
	_assert(not bool(u2.get("succeeded", true)), "Summon untagged #2 fails at limit 1")

	# 制限なし (max_count=0) の確認
	var s1: Dictionary = await do_summon.call("slime")
	var s2: Dictionary = await do_summon.call("slime")
	var s3: Dictionary = await do_summon.call("slime")
	_assert(bool(s1.get("succeeded", false)) and bool(s2.get("succeeded", false)) and bool(s3.get("succeeded", false)), "Summon with limit 0 (unlimited) succeeds 3 times")

	bm.queue_free()
	await process_frame


func _test_level_diff_reward_correction() -> void:
	# パーティ平均Lv 1〜20 の式: (敵Lv - パーティ平均Lv) / 4
	_assert(GameSystemDatabase.calculate_level_diff_coeff(18.0, 10.0) == 2, "LvDiff coeff (E18, P10) == +2")
	_assert(GameSystemDatabase.calculate_level_diff_coeff(10.0, 18.0) == -2, "LvDiff coeff (E10, P18) == -2")
	_assert(GameSystemDatabase.calculate_level_diff_coeff(40.0, 10.0) == 5, "LvDiff coeff (E40, P10) clamped to +5")
	_assert(GameSystemDatabase.calculate_level_diff_coeff(1.0, 20.0) == -5, "LvDiff coeff (E1, P20) clamped to -5")
	# 四捨五入確認: (13 - 10) / 4 = 0.75 -> 1, (11 - 10) / 4 = 0.25 -> 0
	_assert(GameSystemDatabase.calculate_level_diff_coeff(13.0, 10.0) == 1, "LvDiff coeff rounds 0.75 to 1")
	_assert(GameSystemDatabase.calculate_level_diff_coeff(11.0, 10.0) == 0, "LvDiff coeff rounds 0.25 to 0")

	# パーティ平均Lv 21以上の式: 20 * (敵Lv / (敵Lv + パーティ平均Lv)) - 10
	_assert(GameSystemDatabase.calculate_level_diff_coeff(30.0, 30.0) == 0, "LvDiff coeff >=21 equal levels (E30, P30) == 0")
	_assert(GameSystemDatabase.calculate_level_diff_coeff(90.0, 30.0) == 5, "LvDiff coeff >=21 (E90, P30) == +5")
	_assert(GameSystemDatabase.calculate_level_diff_coeff(10.0, 30.0) == -5, "LvDiff coeff >=21 (E10, P30) == -5")
	# ゼロ除算ガード
	_assert(GameSystemDatabase.calculate_level_diff_coeff(0.0, 0.0) == 0, "LvDiff coeff zero-division guard (0, 0) == 0")

	# 補正後獲得量: 100 * (5/4)^2 = 156.25 -> 156, 100 * (5/4)^-2 = 64
	_assert(GameSystemDatabase.apply_level_diff_reward_correction(100, 18.0, 10.0) == 156, "LvDiff reward 100 * (5/4)^2 == 156")
	_assert(GameSystemDatabase.apply_level_diff_reward_correction(100, 10.0, 18.0) == 64, "LvDiff reward 100 * (5/4)^-2 == 64")

	# 実戦闘での検証（敵1: 通常補正あり、敵2: 経験値補正禁止、敵3: 金額補正禁止）
	var sys := GameSystemDatabase.new()
	sys.enable_exp_level_diff_correction = true
	sys.enable_gold_level_diff_correction = true

	var hero := _make_battler("hero_lv", "Hero", true, 10, 500, 999, 100)
	var e1 := _make_battler("e_norm", "NormalEnemy", false, 18, 10, 1, 1)
	e1.reward_exp = 100
	e1.reward_gold = 100
	var e2 := _make_battler("e_noexp", "NoExpCorr", false, 18, 10, 1, 1)
	e2.reward_exp = 100
	e2.reward_gold = 100
	e2.disable_exp_level_diff_correction = true
	var e3 := _make_battler("e_nogold", "NoGoldCorr", false, 18, 10, 1, 1)
	e3.reward_exp = 100
	e3.reward_gold = 100
	e3.disable_gold_level_diff_correction = true

	var bm := BattleManager.new()
	bm.game_system_database = sys
	bm.auto_finish_presentation = true
	root.add_child(bm)

	var award_holder := { "summary": {} }
	bm.experience_awarded.connect(func(sum: Dictionary) -> void:
		award_holder["summary"] = sum
	)

	var p_arr: Array[BattlerData] = [hero]
	var e_arr: Array[BattlerData] = [e1, e2, e3]
	bm.start_battle(p_arr, e_arr)

	# 全体攻撃で敵3体を一掃
	for _step in range(20):
		if bm.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND:
			var aoe := BattleAction.new()
			aoe.actor_id = bm.get_active_actor_id()
			aoe.action_type = BattleAction.ACTION_TYPE_SKILL_PHYSICAL
			aoe.target_scope = SkillData.TARGET_SCOPE_ALL_ENEMIES
			aoe.base_power = 999
			aoe.affected_by_hit_rate = false
			bm.submit_action(aoe)
		if bm.get_current_state() == BattleManager.BATTLE_STATE_VICTORY:
			break
		await process_frame

	var sum: Dictionary = award_holder["summary"]
	# e1: exp=156, gold=156; e2: exp=100(禁止), gold=156; e3: exp=156, gold=100(禁止) -> exp=412, gold=412
	_assert(int(sum.get("base_exp", -1)) == 412, "Battle LvDiff EXP total == 412 (got %d)" % int(sum.get("base_exp", -1)))
	_assert(int(sum.get("base_gold", -1)) == 412, "Battle LvDiff Gold total == 412 (got %d)" % int(sum.get("base_gold", -1)))

	bm.queue_free()
	await process_frame


func _test_chain_battle_conditions_and_flow() -> void:
	# 1. 全9種の連戦条件単体評価
	var c := EnemyTroopChainCondition.new()
	var flags := { "boss_phase2": true, "done_flag": false }

	c.condition_type = BattleManager.CHAIN_COND_PROBABILITY
	c.probability = 0.5
	_assert(c.evaluate(1, 1, flags, 0.25), "ChainCond Probability 0.5 passes at rand=0.25")
	_assert(not c.evaluate(1, 1, flags, 0.75), "ChainCond Probability 0.5 fails at rand=0.75")

	c.condition_type = BattleManager.CHAIN_COND_CHAIN_COUNT_LE
	c.value_a = 2
	_assert(c.evaluate(2, 1, flags, 0.0) and not c.evaluate(3, 1, flags, 0.0), "ChainCond ChainCount <= 2")

	c.condition_type = BattleManager.CHAIN_COND_CHAIN_COUNT_GE
	c.value_a = 2
	_assert(not c.evaluate(1, 1, flags, 0.0) and c.evaluate(2, 1, flags, 0.0), "ChainCond ChainCount >= 2")

	c.condition_type = BattleManager.CHAIN_COND_CHAIN_COUNT_MOD
	c.value_a = 1
	c.value_b = 2 # 1 + 2*n = 1, 3, 5...
	_assert(c.evaluate(1, 1, flags, 0.0) and not c.evaluate(2, 1, flags, 0.0) and c.evaluate(3, 1, flags, 0.0), "ChainCond ChainCount == 1 + 2*n")

	c.condition_type = BattleManager.CHAIN_COND_FLAG_ON
	c.flag_key = "boss_phase2"
	_assert(c.evaluate(1, 1, flags, 0.0), "ChainCond Flag ON true")
	c.flag_key = "done_flag"
	_assert(not c.evaluate(1, 1, flags, 0.0), "ChainCond Flag ON false")

	c.condition_type = BattleManager.CHAIN_COND_FLAG_OFF
	c.flag_key = "done_flag"
	_assert(c.evaluate(1, 1, flags, 0.0), "ChainCond Flag OFF true")
	c.flag_key = "boss_phase2"
	_assert(not c.evaluate(1, 1, flags, 0.0), "ChainCond Flag OFF false")

	c.condition_type = BattleManager.CHAIN_COND_TURN_LE
	c.value_a = 3
	_assert(c.evaluate(1, 3, flags, 0.0) and not c.evaluate(1, 4, flags, 0.0), "ChainCond Turn <= 3")

	c.condition_type = BattleManager.CHAIN_COND_TURN_GE
	c.value_a = 3
	_assert(not c.evaluate(1, 2, flags, 0.0) and c.evaluate(1, 3, flags, 0.0), "ChainCond Turn >= 3")

	c.condition_type = BattleManager.CHAIN_COND_TURN_MOD
	c.value_a = 2
	c.value_b = 3 # 2 + 3*n = 2, 5, 8...
	_assert(not c.evaluate(1, 1, flags, 0.0) and c.evaluate(1, 2, flags, 0.0) and c.evaluate(1, 5, flags, 0.0), "ChainCond Turn == 2 + 3*n")

	# 2. 実戦闘での2連戦＋報酬まとめ獲得＋連戦前後/終了後コモン通知＋セルフ変数無視
	var hero := _make_battler("hero_c", "Hero", true, 5, 500, 999, 100)
	var wave1_enemy := _make_battler("w1_e", "Wave1Mob", false, 5, 10, 1, 1)
	wave1_enemy.reward_exp = 120
	wave1_enemy.reward_gold = 50
	var wave2_enemy := _make_battler("w2_e", "Wave2Boss", false, 5, 10, 1, 1)
	wave2_enemy.reward_exp = 280
	wave2_enemy.reward_gold = 150

	var bdb := BattlerDatabase.new()
	var b_arr: Array[BattlerData] = [hero, wave1_enemy, wave2_enemy]
	bdb.battlers = b_arr

	var t1 := EnemyTroopData.new()
	t1.troop_id = "troop_w1"
	t1.display_name = "Wave1"
	t1.enemy_ids = PackedStringArray(["w1_e"])
	t1.common_event_chain_end = "ce_chain_end"

	var chain_cond := EnemyTroopChainCondition.new()
	chain_cond.condition_type = BattleManager.CHAIN_COND_CHAIN_COUNT_LE
	chain_cond.value_a = 1
	var chain_entry := EnemyTroopChainEntry.new()
	var c_arr: Array[EnemyTroopChainCondition] = [chain_cond]
	chain_entry.conditions = c_arr
	chain_entry.next_troop_id = "troop_w2"
	chain_entry.pre_common_event_id = "ce_pre"
	chain_entry.post_common_event_id = "ce_post"
	var ce_arr: Array[EnemyTroopChainEntry] = [chain_entry]
	t1.chain_entries = ce_arr

	var t2 := EnemyTroopData.new()
	t2.troop_id = "troop_w2"
	t2.display_name = "Wave2"
	t2.enemy_ids = PackedStringArray(["w2_e"])

	var tdb := EnemyTroopDatabase.new()
	var t_arr: Array[EnemyTroopData] = [t1, t2]
	tdb.troops = t_arr

	var bm := BattleManager.new()
	bm.battler_database = bdb
	bm.enemy_troop_database = tdb
	bm.auto_finish_presentation = true
	bm.set_current_troop_id("troop_w1")
	root.add_child(bm)

	var tracker := {
		"chain_events": [],
		"chain_end_ce": "",
		"award_count": 0,
		"last_summary": {},
	}
	bm.chain_battle_triggered.connect(func(info: Dictionary) -> void:
		(tracker["chain_events"] as Array).append(info)
		# UIと同様に前処理後に proceed_to_chain_battle を呼ぶ
		bm.proceed_to_chain_battle(str(info.get("next_troop_id", "")))
	)
	bm.chain_battle_ended.connect(func(ce_id: String) -> void:
		tracker["chain_end_ce"] = ce_id
	)
	bm.experience_awarded.connect(func(sum: Dictionary) -> void:
		tracker["award_count"] = int(tracker["award_count"]) + 1
		tracker["last_summary"] = sum
	)

	var p_arr: Array[BattlerData] = [hero]
	var e_arr: Array[BattlerData] = [wave1_enemy]
	bm.start_battle(p_arr, e_arr)

	# Wave1 撃破 → 連戦遷移を確認
	var wave1_cleared := false
	for _step in range(30):
		if bm.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND:
			var aoe := BattleAction.new()
			aoe.actor_id = bm.get_active_actor_id()
			aoe.action_type = BattleAction.ACTION_TYPE_SKILL_PHYSICAL
			aoe.target_scope = SkillData.TARGET_SCOPE_ALL_ENEMIES
			aoe.base_power = 999
			aoe.affected_by_hit_rate = false
			bm.submit_action(aoe)
		if bm.get_chain_battle_count() == 1 and not wave1_cleared:
			wave1_cleared = true
			_assert(int(tracker["award_count"]) == 0, "Rewards NOT awarded mid-chain (after Wave1)")
			_assert(bm.get_current_troop_id() == "troop_w2", "Current troop switched to troop_w2")
		if bm.get_current_state() == BattleManager.BATTLE_STATE_VICTORY:
			break
		await process_frame

	_assert(wave1_cleared, "Wave1 transitioned into chain battle")
	_assert(bm.get_current_state() == BattleManager.BATTLE_STATE_VICTORY, "Chain battle finished in VICTORY")
	_assert(int(tracker["award_count"]) == 1, "Rewards awarded exactly once at end of all chain battles")
	var final_sum: Dictionary = tracker["last_summary"]
	_assert(int(final_sum.get("total_exp", 0)) == 400, "Combined chain EXP == 120 + 280 = 400 (got %d)" % int(final_sum.get("total_exp", 0)))
	_assert(int(final_sum.get("total_gold", 0)) == 200, "Combined chain Gold == 50 + 150 = 200 (got %d)" % int(final_sum.get("total_gold", 0)))
	var chain_ev_list: Array = tracker["chain_events"]
	_assert(chain_ev_list.size() == 1 and str(chain_ev_list[0].get("pre_common_event_id", "")) == "ce_pre" and str(chain_ev_list[0].get("post_common_event_id", "")) == "ce_post", "Chain pre/post common event IDs propagated")
	_assert(str(tracker["chain_end_ce"]) == "ce_chain_end", "Chain end common event ID propagated")

	# 3. 連戦コモンイベント実行時のセルフ変数・セルフフラグ無視検証
	var sess := MapRuntimeSession.new()
	sess.initialize_from_databases(false)
	var ce_db := CommonEventDatabase.new()
	var ce := CommonEventData.new()
	ce.event_id = "ce_chain_self_test"
	ce.display_name = "ChainSelfTest"
	ce.commands = [
		{ "type": "set_flag", "flag_key": "chain_global_flag", "value": true },
		{ "type": "set_self_flag", "slot": 1, "value": true },
		{ "type": "set_self_int_var", "slot": 1, "op": "set", "value": 77 },
	]
	ce_db.events = [ce]
	sess.common_event_db = ce_db

	var runner := MapEventRunner.new()
	root.add_child(runner)
	await runner.run_common_event("ce_chain_self_test", sess, "")
	_assert(sess.get_flag("chain_global_flag"), "Chain common event updates global flag")
	_assert(sess.self_flags.is_empty(), "Chain common event ignores self_flags (event_scope_key == '')")
	_assert(sess.self_int_vars.is_empty(), "Chain common event ignores self_int_vars (event_scope_key == '')")

	runner.queue_free()
	bm.queue_free()
	await process_frame


func _test_item_slot_system_and_save_load() -> void:
	var sys := GameSystemDatabase.new()
	sys.use_item_slots = true

	var hero := _make_battler("hero_slot", "SlotHero", true, 5, 200, 20, 50)
	hero.max_item_slots = 2
	var enemy := _make_battler("slime_slot", "Slime", false, 5, 200, 10, 10)

	var potion := SkillData.new()
	potion.skill_id = "item_potion"
	potion.display_name = "ポーション"
	potion.action_type = SkillData.ACTION_TYPE_ITEM
	potion.target_scope = SkillData.TARGET_SCOPE_SELF
	potion.base_power = 50
	potion.usable_in_battle = true

	var ether := SkillData.new()
	ether.skill_id = "item_ether"
	ether.display_name = "エーテル"
	ether.action_type = SkillData.ACTION_TYPE_ITEM
	ether.target_scope = SkillData.TARGET_SCOPE_SELF
	ether.mp_base_power = 20
	ether.usable_in_battle = true

	var sdb := SkillDatabase.new()
	var sk_arr: Array[SkillData] = [potion, ether]
	sdb.skills = sk_arr
	var bdb := BattlerDatabase.new()
	var b_arr: Array[BattlerData] = [hero, enemy]
	bdb.battlers = b_arr

	# 移し替え方式：Equip / Unequip / Use（インベントリ0でも使用可能・使用時はインベントリ不変）の総合検証
	# 1. Equip / Unequip の厳密テスト
	var transfer_sess := MapRuntimeSession.new()
	transfer_sess.battler_db = bdb
	transfer_sess.skill_db = sdb
	transfer_sess.system_db = sys
	var t_hero := BattlerState.new()
	t_hero.initialize_from_data(hero, 1, BattleManager.BATTLE_TEAM_PLAYER)
	t_hero.set_game_system_database(sys)
	var tp_arr: Array[BattlerState] = [t_hero]
	transfer_sess.party = tp_arr
	transfer_sess.inventory_items = { "item_potion": 2, "item_ether": 1 }

	# 空スロット解除は失敗
	var clr_empty := transfer_sess.clear_member_item_slot(0, 0)
	_assert(not bool(clr_empty.get("ok", true)), "Unequip empty slot fails safely")

	# 在庫のあるポーションを枠0へ装備 → 在庫 2 -> 1
	var eq_p0 := transfer_sess.set_member_item_slot(0, 0, "item_potion")
	_assert(bool(eq_p0.get("ok", false)) and t_hero.get_item_slot_at(0) == "item_potion" and transfer_sess.get_item_count("item_potion") == 1, "Equip potion to slot 0 decrements inventory 2->1")

	# 同一アイテムを同じ枠0へ再装備 → 何もせず在庫もそのまま
	var eq_same := transfer_sess.set_member_item_slot(0, 0, "item_potion")
	_assert(bool(eq_same.get("ok", false)) and bool(eq_same.get("unchanged", false)) and transfer_sess.get_item_count("item_potion") == 1, "Re-equipping identical item to same slot is a no-op")

	# 同じポーションを枠1にも装備 → 在庫 1 -> 0（辞書キー削除）
	var eq_p1 := transfer_sess.set_member_item_slot(0, 1, "item_potion")
	_assert(bool(eq_p1.get("ok", false)) and t_hero.get_item_slot_at(1) == "item_potion" and transfer_sess.get_item_count("item_potion") == 0 and not transfer_sess.inventory_items.has("item_potion"), "Equipping same item to slot 1 decrements inventory 1->0 and erases key")

	# 在庫0のポーションで別操作しても失敗（枠0を空にしていない場合）→ エーテルを枠0へ上書き装備すると、旧ポーション+1・新エーテル-1（0削除）
	var eq_swap := transfer_sess.set_member_item_slot(0, 0, "item_ether")
	_assert(bool(eq_swap.get("ok", false)) and t_hero.get_item_slot_at(0) == "item_ether" and transfer_sess.get_item_count("item_potion") == 1 and not transfer_sess.inventory_items.has("item_ether"), "Overwrite slot 0 with ether returns potion (+1) and consumes ether (-1, erased)")

	# 在庫0になったエーテルを枠1へ装備しようとすると失敗（枠1のポーションは保持）
	var eq_no_stock := transfer_sess.set_member_item_slot(0, 1, "item_ether")
	_assert(not bool(eq_no_stock.get("ok", true)) and t_hero.get_item_slot_at(1) == "item_potion" and transfer_sess.get_item_count("item_potion") == 1, "Equip with 0 stock fails without mutating slot or inventory")

	# 枠1のポーションを解除 → 在庫 1 -> 2、枠1は空
	var clr_p1 := transfer_sess.clear_member_item_slot(0, 1)
	_assert(bool(clr_p1.get("ok", false)) and t_hero.get_item_slot_at(1) == "" and transfer_sess.get_item_count("item_potion") == 2, "Unequip slot 1 returns potion (+1) and clears slot")

	# 戦闘テスト用状態：枠0=ポーション, 枠1=ポーション、共有インベントリはポーション0・エーテル3
	var pstate := BattlerState.new()
	pstate.initialize_from_data(hero, 1, BattleManager.BATTLE_TEAM_PLAYER)
	pstate.set_game_system_database(sys)
	_assert(pstate.get_max_item_slots() == 2, "BattlerState max_item_slots == 2")
	_assert(pstate.set_item_slot(0, "item_potion"), "set_item_slot(0, 'item_potion') succeeds")
	_assert(pstate.set_item_slot(1, "item_potion"), "set_item_slot(1, 'item_potion') succeeds")
	_assert(not pstate.set_item_slot(2, "item_ether"), "set_item_slot(2, ...) rejects out-of-range index")
	_assert(pstate.has_item_in_slots("item_potion"), "has_item_in_slots('item_potion') == true")
	_assert(not pstate.has_item_in_slots("item_ether"), "has_item_in_slots('item_ether') == false")

	var bm := BattleManager.new()
	bm.skill_database = sdb
	bm.battler_database = bdb
	bm.game_system_database = sys
	bm.auto_finish_presentation = true
	bm.set_party_resources(100, { "item_ether": 3 }, true) # ポーションはインベントリ0！
	root.add_child(bm)

	var p_states: Array[BattlerState] = [pstate]
	var e_datas: Array[BattlerData] = [enemy]
	bm.start_battle_with_party_states(p_states, e_datas)

	for _step in range(10):
		if bm.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND:
			break
		await process_frame

	var aid := bm.get_active_actor_id()
	var battle_pstate := bm.get_battler_state(aid)
	_assert(bm.can_battler_use_skill(aid, potion), "Slotted item is usable even when shared inventory count is 0")
	_assert(not bm.can_battler_use_skill(aid, ether), "Item NOT in slot is blocked when item slot system ON")

	# システムフラグ OFF ならスロット外アイテムも使用可能
	sys.use_item_slots = false
	_assert(bm.can_battler_use_skill(aid, ether), "Item NOT in slot is usable when item slot system OFF")
	sys.use_item_slots = true

	# Calculator 直接拒否確認（スロット外アイテムを無理やり submit しても失敗する）
	var exec_holder := { "last": {} }
	bm.action_executed.connect(func(res: Dictionary) -> void:
		exec_holder["last"] = res
	)
	var bad_act := ether.to_battle_action(aid, PackedInt32Array([aid]))
	bm.submit_action(bad_act)
	await process_frame
	await process_frame
	_assert(not bool((exec_holder["last"] as Dictionary).get("succeeded", true)), "BattleCalculator rejects unslotted item action")

	# 次のコマンド入力（勇者）になるまで待ってから、枠1を指定してポーションを使用 → 枠1だけ空になり枠0は残る、共有インベントリは一切変わらない
	for _step in range(25):
		if bm.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND and bm.get_active_actor_id() == aid:
			break
		if bm.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND:
			var wait_act := BattleAction.new()
			wait_act.actor_id = bm.get_active_actor_id()
			wait_act.action_type = BattleAction.ACTION_TYPE_WAIT
			wait_act.target_scope = SkillData.TARGET_SCOPE_SELF
			bm.submit_action(wait_act)
		await process_frame

	exec_holder["last"] = {}
	var inv_before_use := bm.get_party_inventory().duplicate()
	var use_slot1 := potion.to_battle_action(aid, PackedInt32Array([aid]))
	use_slot1.item_slot_index = 1
	bm.submit_action(use_slot1)
	await process_frame
	await process_frame
	var use_res: Dictionary = exec_holder["last"] as Dictionary
	_assert(bool(use_res.get("succeeded", false)), "Using potion from slot 1 succeeds with 0 shared inventory (reason=%s, state=%d, active=%d)" % [str(use_res.get("failure_reason", "")), bm.get_current_state(), bm.get_active_actor_id()])
	_assert(battle_pstate.get_item_slot_at(1) == "", "Slot 1 is cleared after use")
	_assert(battle_pstate.get_item_slot_at(0) == "item_potion", "Slot 0 remains intact after using slot 1")
	_assert(int(bm.get_party_inventory().get("item_potion", 0)) == int(inv_before_use.get("item_potion", 0)) and int(bm.get_party_inventory().get("item_ether", 0)) == 3, "Shared inventory unchanged after using slotted item")
	_assert(use_res.get("consumed_items", {}).is_empty(), "consumed_items does not deduct shared inventory for slotted item")

	# battle_test_ui._collect_item_entries() がインベントリ0でも各枠を独立表示＆スロット番号付きで返すことを確認
	var bt_scene := load("res://core/scenes/battle/battle_test_scene.tscn") as PackedScene
	if bt_scene != null:
		var bt_ui := bt_scene.instantiate()
		bt_ui.set("auto_start_test_battle", false)
		root.add_child(bt_ui)
		await process_frame
		var ui_pstate := BattlerState.new()
		ui_pstate.initialize_from_data(hero, 1, BattleManager.BATTLE_TEAM_PLAYER)
		ui_pstate.set_game_system_database(sys)
		ui_pstate.set_item_slot(0, "item_potion")
		ui_pstate.set_item_slot(1, "item_potion")
		var ui_ctrl = bt_ui.get("controller")
		var ui_bm: BattleManager = ui_ctrl.battle_manager if ui_ctrl != null else null
		if ui_bm != null:
			ui_bm.skill_database = sdb
			ui_bm.battler_database = bdb
			ui_bm.game_system_database = sys
			ui_bm.auto_finish_presentation = true
			ui_bm.set_party_resources(0, { "item_ether": 2 }, true)
			var ui_p_arr: Array[BattlerState] = [ui_pstate]
			var ui_e_arr: Array[BattlerData] = [enemy]
			ui_bm.start_battle_with_party_states(ui_p_arr, ui_e_arr)
			for _step in range(15):
				if ui_bm.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND:
					break
				await process_frame
		var ui_aid := ui_bm.get_active_actor_id() if ui_bm != null else 1
		var ui_st := ui_bm.get_battler_state(ui_aid) if ui_bm != null else ui_pstate
		bt_ui.set("_active_player_id", ui_aid)
		bt_ui.set("_active_player_state", ui_st)
		var ui_entries: Array = bt_ui.call("_collect_item_entries")
		var potion_slot_indices: Array[int] = []
		var all_usable := true
		for e_raw in ui_entries:
			var ed := e_raw as Dictionary
			var sk := ed.get("skill", null) as SkillData
			if sk != null and sk.skill_id == "item_potion":
				potion_slot_indices.append(int(ed.get("item_slot_index", -1)))
				if not bool(ed.get("can_use", false)):
					all_usable = false
		_assert(potion_slot_indices.size() == 2 and potion_slot_indices.has(0) and potion_slot_indices.has(1) and all_usable, "battle_test_ui._collect_item_entries lists both slotted potions as usable even with 0 inventory (got=%s)" % str(potion_slot_indices))
		bt_ui.queue_free()
		await process_frame

	# 敵画像色指定UIのホイール誤操作対策（scrollable == false）＆相互同期チェック
	var init_color := {
		"scale": 1.0,
		"hue": 180.0,
		"saturation": 12.0,
		"brightness": -5.0,
		"red": 3.0,
		"green": 0.0,
		"blue": -2.0,
	}
	var color_ui_cb_count := [0]
	var color_ui := EnemyGraphicHelper.create_color_controls(init_color, func(_p: Dictionary) -> void:
		color_ui_cb_count[0] += 1
	)
	var color_container := color_ui.get("container", null) as Node
	var found_sliders := color_container.find_children("*", "HSlider", true, false) if color_container != null else []
	var found_spins := color_container.find_children("*", "SpinBox", true, false) if color_container != null else []
	var all_sliders_locked := not found_sliders.is_empty()
	for sl_node in found_sliders:
		var sl := sl_node as HSlider
		if sl == null or sl.scrollable:
			all_sliders_locked = false
	_assert(all_sliders_locked, "EnemyGraphicHelper color HSliders disable wheel scrolling (scrollable == false)")
	var get_params_cb := color_ui.get("get_params", Callable()) as Callable
	var set_params_cb := color_ui.get("set_params", Callable()) as Callable
	# defs 順: 0=scale, 1=hue, 2=saturation, ...
	var hue_sl := found_sliders[1] as HSlider if found_sliders.size() > 1 else null
	var hue_sp := found_spins[1] as SpinBox if found_spins.size() > 1 else null
	_assert(hue_sp != null and hue_sl != null and is_equal_approx(hue_sp.value, 180.0) and is_equal_approx(hue_sl.value, 180.0), "EnemyGraphicHelper initializes hue spin/slider to 180.0")
	var cb_before: int = color_ui_cb_count[0]
	if set_params_cb.is_valid():
		var next_color := init_color.duplicate()
		next_color["hue"] = 90.0
		set_params_cb.call(next_color)
	var after_params: Dictionary = get_params_cb.call() if get_params_cb.is_valid() else {}
	_assert(hue_sp != null and is_equal_approx(hue_sp.value, 90.0) and is_equal_approx(hue_sl.value, 90.0) and is_equal_approx(float(after_params.get("hue", -1.0)), 90.0) and color_ui_cb_count[0] == cb_before, "EnemyGraphicHelper set_params updates hue cleanly without firing extra callbacks")
	if color_container != null:
		color_container.free()

	# セーブ/ロードシリアライズ＆旧セーブ後方互換テスト
	var sess := MapRuntimeSession.new()
	sess.battler_db = bdb
	sess.skill_db = sdb
	sess.system_db = sys
	var serialized: Dictionary = sess._serialize_actor_state(pstate)
	var restored: BattlerState = sess._deserialize_actor_state(serialized)
	_assert(restored != null and restored.has_item_in_slots("item_potion"), "Item slots preserved across serialize/deserialize")
	_assert(restored != null and not restored.has_item_in_slots("item_ether"), "Unslotted item stays absent after deserialize")

	serialized.erase("item_slots")
	var legacy_restored: BattlerState = sess._deserialize_actor_state(serialized)
	_assert(legacy_restored != null and legacy_restored.get_item_slots().size() == 2 and not legacy_restored.has_item_in_slots("item_potion"), "Legacy save without item_slots restores cleanly with empty slots")

	bm.queue_free()
	await process_frame


func _test_cutin_resolution_and_signal() -> void:
	# 1. 画像解決＆フォールバック確認
	var charapic_list := DatabaseStorage.list_graphics_subdir_paths("charapic")
	var sample_charapic := charapic_list[0] if not charapic_list.is_empty() else ""

	var ally := _make_battler("ally_ci", "CutinHero", true, 5, 200, 50, 50)
	if not sample_charapic.is_empty():
		ally.cutin_graphic_path = sample_charapic
		var tex_direct := BattleSceneController.resolve_cutin_texture(ally, null)
		_assert(tex_direct != null, "Cut-in resolves direct graphics/charapic texture")
	else:
		print("[INFO] charapic asset not found; skipping direct charapic load check")

	# 味方フォールバック（cutin_graphic_path が不正/未指定 → battle_face_id → walk_graphic_path）
	ally.cutin_graphic_path = "nonexistent_cutin_9999.png"
	var face_paths := FaceGraphicHelper.list_face_graphic_paths()
	if not face_paths.is_empty():
		var fdata := FaceGraphicData.new()
		fdata.face_id = "face_battle_test"
		fdata.image_path = face_paths[0]
		var fdb := FaceGraphicDatabase.new()
		var f_arr: Array[FaceGraphicData] = [fdata]
		fdb.entries = f_arr
		ally.battle_face_id = "face_battle_test"
		var tex_face := BattleSceneController.resolve_cutin_texture(ally, fdb)
		_assert(tex_face != null, "Ally cut-in falls back to battle_face_id when cutin image missing")

	# 敵フォールバック（cutin_graphic_path 未指定 → enemy_graphic_path）
	var enemy := _make_battler("enemy_ci", "CutinEnemy", false, 5, 200, 20, 10)
	var enemy_paths := EnemyGraphicHelper.list_enemy_graphic_paths("all")
	if not enemy_paths.is_empty():
		enemy.cutin_graphic_path = ""
		enemy.enemy_graphic_path = enemy_paths[0]
		var tex_enemy := BattleSceneController.resolve_cutin_texture(enemy, null)
		_assert(tex_enemy != null, "Enemy cut-in falls back to enemy_graphic_path")

	# 2. スキル use_cutin == true 実行時の result["use_cutin"] ＆ Controller cutin_requested 発火
	var cutin_skill := SkillData.new()
	cutin_skill.skill_id = "sk_burst"
	cutin_skill.display_name = "必殺スラッシュ"
	cutin_skill.action_type = SkillData.ACTION_TYPE_SKILL_PHYSICAL
	cutin_skill.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	cutin_skill.base_power = 30
	cutin_skill.affected_by_hit_rate = false
	cutin_skill.use_cutin = true

	var ctrl := BattleSceneController.new()
	var bm := BattleManager.new()
	bm.name = "BattleManager"
	bm.auto_finish_presentation = true
	ctrl.add_child(bm)
	ctrl.battle_manager = bm
	root.add_child(ctrl)

	var cutin_holder := { "fired": false, "skill_name": "", "result_flag": false }
	ctrl.cutin_requested.connect(func(_st: BattlerState, act_name: String, _tex: Texture2D) -> void:
		cutin_holder["fired"] = true
		cutin_holder["skill_name"] = act_name
	)
	bm.action_executed.connect(func(res: Dictionary) -> void:
		cutin_holder["result_flag"] = bool(res.get("use_cutin", false))
	)

	var p_arr: Array[BattlerData] = [ally]
	var e_arr: Array[BattlerData] = [enemy]
	bm.start_battle(p_arr, e_arr)

	for _step in range(15):
		if bm.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND:
			var aid := bm.get_active_actor_id()
			var eids := bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)
			if not eids.is_empty():
				ctrl.submit_player_skill(aid, cutin_skill, PackedInt32Array([eids[0]]))
			break
		await process_frame
	await process_frame
	await process_frame

	_assert(bool(cutin_holder["result_flag"]), "ActionExecutionResult dictionary includes use_cutin == true")
	_assert(bool(cutin_holder["fired"]) and str(cutin_holder["skill_name"]) == "必殺スラッシュ", "BattleSceneController emits cutin_requested with skill name")

	ctrl.queue_free()
	await process_frame


func _test_editor_and_menu_ui_smoke() -> void:
	# 1. DatabaseEditor の各タブ再構築スモークテスト
	var editor_scene := load("res://editor/scenes/database_editor_scene.tscn") as PackedScene
	if editor_scene != null:
		var ed := editor_scene.instantiate()
		root.add_child(ed)
		await process_frame
		await process_frame
		if ed.has_method("_rebuild_battler_detail"):
			ed.call("_rebuild_battler_detail")
		if ed.has_method("_rebuild_skill_detail"):
			ed.call("_rebuild_skill_detail")
		if ed.has_method("_rebuild_troop_detail"):
			ed.call("_rebuild_troop_detail")
		if ed.has_method("_rebuild_system_detail"):
			ed.call("_rebuild_system_detail")
		await process_frame
		var has_summon_btn := ed.find_child("AddSummonLimitButton", true, false) != null
		var has_chain_btn := ed.find_child("AddTroopChainEntryButton", true, false) != null
		_assert(has_summon_btn, "DatabaseEditor System tab renders AddSummonLimitButton")
		_assert(has_chain_btn, "DatabaseEditor Troop tab renders AddTroopChainEntryButton")
		ed.queue_free()
		await process_frame
	else:
		_assert(false, "database_editor_scene.tscn failed to load")

	# 2. MapMenuScene の専用「アイテムスロット」設定画面テスト
	var menu_script := load("res://core/scripts/map/map_menu_scene.gd") as GDScript
	if menu_script != null:
		var menu := menu_script.new() as Control
		root.add_child(menu)
		await process_frame
		var sess := MapRuntimeSession.new()
		sess.initialize_from_databases(true)
		if sess.system_db == null:
			sess.system_db = GameSystemDatabase.new()
		sess.system_db.use_item_slots = false
		if sess.party.is_empty():
			var h := _make_battler("menu_hero", "MenuHero", true, 5, 100, 20, 20)
			h.max_item_slots = 3
			var st := BattlerState.new()
			st.initialize_from_data(h, 1, BattleManager.BATTLE_TEAM_PLAYER)
			sess.party.append(st)
		else:
			var src: BattlerData = sess.party[0].get_source_data()
			if src != null:
				src.max_item_slots = 3
		menu.call("open_menu", sess, { "map_id": "test", "map_name": "Test" })
		await process_frame
		var menu_slot_btn := menu.find_child("MenuItemSlotButton", true, false) as Button
		_assert(menu_slot_btn != null and not menu_slot_btn.visible, "MenuItemSlotButton hidden when use_item_slots OFF")

		sess.system_db.use_item_slots = true
		menu.call("open_menu", sess, { "map_id": "test", "map_name": "Test" })
		await process_frame
		_assert(menu_slot_btn != null and menu_slot_btn.visible, "MenuItemSlotButton visible when use_item_slots ON")

		menu.call("_switch_section", 6) # Section.ITEM_SLOT
		await process_frame
		var slot_panel := menu.find_child("ItemSlotsPanel", true, false)
		var slot_list_view := menu.find_child("ItemSlotListView", true, false)
		var bag_list_view := menu.find_child("ItemSlotBagListView", true, false)
		_assert(slot_panel != null and slot_list_view != null and bag_list_view != null, "MapMenuScene Item Slot screen renders 2-pane UI (ItemSlotListView + ItemSlotBagListView)")

		# 実際にスロットへセット・解除して反映されることを確認
		var sample_item_id := ""
		for raw_k in sess.inventory_items.keys():
			var iid := str(raw_k)
			if sess.get_item_data(iid) != null:
				sample_item_id = iid
				break
		if not sample_item_id.is_empty():
			var before_cnt := sess.get_item_count(sample_item_id)
			var set_res: Dictionary = sess.set_member_item_slot(0, 0, sample_item_id)
			_assert(bool(set_res.get("ok", false)) and sess.party[0].has_item_in_slots(sample_item_id) and sess.get_item_count(sample_item_id) == before_cnt - 1, "Setting item into slot 0 via session moves 1 from inventory")
			menu.call("_refresh_item_slot_views", false)
			var clr_res: Dictionary = sess.clear_member_item_slot(0, 0)
			_assert(bool(clr_res.get("ok", false)) and not sess.party[0].has_item_in_slots(sample_item_id) and sess.get_item_count(sample_item_id) == before_cnt, "Clearing item from slot 0 via session returns 1 to inventory")
		menu.queue_free()
		await process_frame
	else:
		_assert(false, "map_menu_scene.gd failed to load")
