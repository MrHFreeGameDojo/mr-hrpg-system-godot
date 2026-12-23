extends SceneTree

## ジャマー（カウンター／追撃／割り込み）システムの統合自動テスト

var _passed := 0
var _failed := 0
var _action_logs: Array[Dictionary] = []


func _assert_true(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % label)
	else:
		_failed += 1
		printerr("[FAIL] %s" % label)


func _assert_eq(actual: Variant, expected: Variant, label: String) -> void:
	if actual == expected:
		_passed += 1
		print("[PASS] %s (=%s)" % [label, str(actual)])
	else:
		_failed += 1
		printerr("[FAIL] %s (actual=%s, expected=%s)" % [label, str(actual), str(expected)])


func _init() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	_test_jammer_entry_basics()
	await _test_ally_attack_trigger_and_order()
	await _test_enemy_attack_counter_and_interrupt()
	await _test_interrupt_conflict()
	await _test_heal_triggers()
	await _test_buff_debuff_triggers()
	await _test_enemy_item_trigger_and_interrupt()
	await _test_element_filters_and_condition_and_rate()
	await _test_stat_source_owner_vs_subject()
	await _test_exclude_from_jammer_and_no_chain_loop()
	await _test_normal_attack_jammer()
	await _test_sample_databases()

	print("=== 結果: PASS=%d / FAIL=%d ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _make_battler(
		bid: String,
		name: String,
		is_ally: bool,
		hp: int = 1000,
		atk: int = 30,
		matk: int = 30,
		agi: int = 10) -> BattlerData:
	var b := BattlerData.new()
	b.battler_id = bid
	b.display_name = name
	b.is_ally = is_ally
	b.max_hp = hp
	b.max_mp = 500
	b.attack = atk
	b.defense = 0
	b.magic_attack = matk
	b.magic_defense = 0
	b.agility = agi
	b.hit_rate = 1.0
	b.evasion_rate = 0.0
	b.critical_rate = 0.0
	b.guard_rate = 0.0
	return b


func _make_skill(
		sid: String,
		name: String,
		action_type: int,
		damage_type: int = 1,
		target_scope: int = 0,
		base_power: int = 20,
		atk_mult: float = 0.0) -> SkillData:
	var s := SkillData.new()
	s.skill_id = sid
	s.display_name = name
	s.action_type = action_type
	s.damage_type = damage_type
	s.target_scope = target_scope
	s.attack_power_multiplier = atk_mult
	s.defense_power_multiplier = 0.0
	s.base_power = base_power
	s.hp_damage_variance = 0.0
	s.mp_cost = 0
	s.tp_cost = 0.0
	s.success_rate = 1.0
	s.affected_by_hit_rate = false
	s.can_critical = false
	s.ignore_evasion = true
	s.ignore_guard = true
	s.usable_in_battle = true
	return s


func _make_jammer(
		trig: int,
		skill_id: String,
		elem_mode: int = 0,
		elem_id: String = "",
		cond_id: String = "",
		rate: float = 1.0,
		msg: String = "",
		stat_src: int = 0,
		interrupt: bool = false) -> JammerEntry:
	var j := JammerEntry.new()
	j.trigger_type = trig
	j.skill_id = skill_id
	j.element_filter_mode = elem_mode
	j.target_element_id = elem_id
	j.condition_id = cond_id
	j.trigger_rate = rate
	j.trigger_message = msg
	j.stat_source = stat_src
	j.interrupt_flag = interrupt
	return j


func _make_bm(skills: Array[SkillData], statuses: Array[StatusEffectData] = [], conds: Array[ConditionData] = []) -> BattleManager:
	_action_logs.clear()
	var bm := BattleManager.new()
	bm.auto_finish_presentation = true
	bm.set_random_seed(12345)

	var sdb := SkillDatabase.new()
	sdb.skills = Array(skills, TYPE_OBJECT, &"SkillData", null)
	bm.skill_database = sdb

	var stdb := StatusEffectDatabase.new()
	stdb.status_effects = Array(statuses, TYPE_OBJECT, &"StatusEffectData", null)
	bm.status_effect_database = stdb

	var cdb := ConditionDatabase.new()
	cdb.conditions = Array(conds, TYPE_OBJECT, &"ConditionData", null)
	bm.condition_database = cdb

	var edb := ElementDatabase.new()
	var fire := ElementData.new()
	fire.element_id = "fire"
	fire.display_name = "炎"
	var ice := ElementData.new()
	ice.element_id = "ice"
	ice.display_name = "氷"
	edb.elements = Array([fire, ice], TYPE_OBJECT, &"ElementData", null)
	bm.element_database = edb

	bm.action_executed.connect(func(res: Dictionary) -> void:
		_action_logs.append(res)
	)
	get_root().add_child(bm)
	return bm


func _wait_for_actor(bm: BattleManager, expected_id: int = -1, max_frames: int = 30) -> bool:
	for _i in range(max_frames):
		if bm.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND:
			if expected_id < 0 or bm.get_active_actor_id() == expected_id:
				return true
		await process_frame
	return false


func _step(frames: int = 8) -> void:
	for _i in range(frames):
		await process_frame


func _test_jammer_entry_basics() -> void:
	var j := JammerEntry.new()
	j.interrupt_flag = true
	j.trigger_type = BattleManager.JAMMER_TRIGGER_ALLY_ATTACK
	_assert_true(not j.supports_interrupt(), "AllyAttackは割り込み非対応")
	_assert_true(not j.is_interrupt_effective(), "AllyAttackの実効割り込みはfalse")
	j.trigger_type = BattleManager.JAMMER_TRIGGER_ENEMY_ATTACK
	_assert_true(j.supports_interrupt(), "EnemyAttackは割り込み対応")
	_assert_true(j.is_interrupt_effective(), "EnemyAttackの実効割り込みはtrue")
	j.trigger_type = BattleManager.JAMMER_TRIGGER_ENEMY_ITEM
	_assert_true(j.supports_interrupt(), "EnemyItemは割り込み対応")
	_assert_true(j.is_interrupt_effective(), "EnemyItemの実効割り込みはtrue")
	j.trigger_type = BattleManager.JAMMER_TRIGGER_ENEMY_BUFF
	_assert_true(not j.supports_interrupt(), "EnemyBuffは割り込み非対応")
	_assert_true(not j.is_interrupt_effective(), "EnemyBuffの実効割り込みはfalse")


func _test_ally_attack_trigger_and_order() -> void:
	var atk_sk := _make_skill("sk_atk", "通常斬り", 1, 1, 0, 10)
	var j_b := _make_skill("sk_jb", "バトラージャマー", 1, 1, 0, 5)
	var j_p := _make_skill("sk_jp", "パッシブジャマー", 1, 1, 0, 6)
	var j_s := _make_skill("sk_js", "状態ジャマー", 1, 1, 0, 7)

	var passive_sk := SkillData.new()
	passive_sk.skill_id = "p_jam"
	passive_sk.display_name = "追撃パッシブ"
	passive_sk.action_type = 8
	passive_sk.jammers = Array([_make_jammer(0, "sk_jp", 0, "", "", 1.0, "%2→%3:%1")], TYPE_OBJECT, &"JammerEntry", null)

	var st := StatusEffectData.new()
	st.status_id = "st_jam"
	st.display_name = "追撃状態"
	st.is_permanent = true
	st.jammers = Array([_make_jammer(0, "sk_js", 0, "", "", 1.0, "%2の%1")], TYPE_OBJECT, &"JammerEntry", null)

	var bm := _make_bm([atk_sk, j_b, j_p, j_s, passive_sk], [st])

	var a1 := _make_battler("a1", "味方1", true, 1000, 10, 10, 100)
	a1.jammers = Array([_make_jammer(0, "sk_jb", 0, "", "", 1.0, "%2の%1")], TYPE_OBJECT, &"JammerEntry", null)
	var learn := SkillLearnEntry.new()
	learn.skill_id = "p_jam"
	learn.learn_level = 1
	a1.learnable_skills = Array([learn], TYPE_OBJECT, &"SkillLearnEntry", null)
	a1.battle_start_status_ids = PackedStringArray(["st_jam"])

	var e1 := _make_battler("e1", "敵1", false, 1000, 10, 10, 1)
	bm.start_battle(Array([a1], TYPE_OBJECT, &"BattlerData", null), Array([e1], TYPE_OBJECT, &"BattlerData", null))
	_assert_true(await _wait_for_actor(bm, 1), "味方1のターン待機")

	bm.submit_action(atk_sk.to_battle_action(1, PackedInt32Array([2])))
	await _step()

	var jammer_ids: Array[String] = []
	for log_entry in _action_logs:
		if bool(log_entry.get("is_jammer", false)):
			jammer_ids.append(str(log_entry.get("skill_id", "")))
	_assert_eq(jammer_ids, ["sk_jb", "sk_jp", "sk_js"], "評価順は バトラー→パッシブ→状態異常")
	_assert_eq(str(_action_logs[1].get("jammer_message", "")), "味方1のバトラージャマー", "発動文フォーマット確認")

	# 味方が味方を攻撃した時は AllyAttack が発動しない
	var prev_count := _action_logs.size()
	var a2 := _make_battler("a2", "味方2", true, 1000, 10, 10, 50)
	bm.queue_free()

	bm = _make_bm([atk_sk, j_b], [])
	var a_only := _make_battler("a_only", "味方A", true, 1000, 10, 10, 100)
	a_only.jammers = Array([_make_jammer(0, "sk_jb")], TYPE_OBJECT, &"JammerEntry", null)
	var e_dummy := _make_battler("e_dummy", "敵D", false, 1000, 10, 10, 1)
	bm.start_battle(Array([a_only, a2], TYPE_OBJECT, &"BattlerData", null), Array([e_dummy], TYPE_OBJECT, &"BattlerData", null))
	_assert_true(await _wait_for_actor(bm, 1), "味方Aのターン待機")
	bm.submit_action(atk_sk.to_battle_action(1, PackedInt32Array([2])))
	await _step()
	var ally_hit_jammers := 0
	for log_entry in _action_logs:
		if bool(log_entry.get("is_jammer", false)):
			ally_hit_jammers += 1
	_assert_eq(ally_hit_jammers, 0, "味方が味方を攻撃した時はAllyAttack不発動")
	bm.queue_free()


func _test_enemy_attack_counter_and_interrupt() -> void:
	var e_atk := _make_skill("e_atk", "敵パンチ", 1, 1, 0, 50)
	var counter := _make_skill("sk_cnt", "反撃", 1, 1, 0, 30)

	# 1. 非割り込み反撃
	var bm := _make_bm([e_atk, counter])
	var ally := _make_battler("ally", "勇者", true, 1000, 10, 10, 1)
	ally.jammers = Array([_make_jammer(1, "sk_cnt", 0, "", "", 1.0, "カウンター!", 0, false)], TYPE_OBJECT, &"JammerEntry", null)
	var enemy := _make_battler("enemy", "魔物", false, 1000, 10, 10, 100)
	bm.start_battle(Array([ally], TYPE_OBJECT, &"BattlerData", null), Array([enemy], TYPE_OBJECT, &"BattlerData", null))
	_assert_true(await _wait_for_actor(bm, 2), "敵のターン待機(非割り込み)")
	bm.submit_action(e_atk.to_battle_action(2, PackedInt32Array([1])))
	await _step()
	_assert_true(bm.get_battler_state(1).get_current_hp() < 1000, "非割り込み時は敵攻撃が先に当たる")
	_assert_true(bm.get_battler_state(2).get_current_hp() < 1000, "非割り込み時に反撃が敵へ当たる")
	bm.queue_free()

	# 2. 割り込み反撃（元攻撃キャンセル）
	bm = _make_bm([e_atk, counter])
	var ally2 := _make_battler("ally2", "勇者2", true, 1000, 10, 10, 1)
	ally2.jammers = Array([_make_jammer(1, "sk_cnt", 0, "", "", 1.0, "割り込み!", 0, true)], TYPE_OBJECT, &"JammerEntry", null)
	var enemy2 := _make_battler("enemy2", "魔物2", false, 1000, 10, 10, 100)
	bm.start_battle(Array([ally2], TYPE_OBJECT, &"BattlerData", null), Array([enemy2], TYPE_OBJECT, &"BattlerData", null))
	_assert_true(await _wait_for_actor(bm, 2), "敵のターン待機(割り込み)")
	bm.submit_action(e_atk.to_battle_action(2, PackedInt32Array([1])))
	await _step()
	_assert_eq(bm.get_battler_state(1).get_current_hp(), 1000, "割り込み時は敵攻撃がキャンセルされHP無傷")
	_assert_true(bm.get_battler_state(2).get_current_hp() < 1000, "割り込み反撃が敵へ当たる")
	_assert_true(bool(_action_logs[0].get("is_jammer", false)) and bool(_action_logs[0].get("jammer_interrupted", false)), "先頭ログが割り込みジャマー")
	_assert_true((not bool(_action_logs[1].get("succeeded", true))) and bool(_action_logs[1].get("jammer_interrupted", false)), "元行動はキャンセル済み扱い")
	bm.queue_free()


func _test_interrupt_conflict() -> void:
	var e_atk := _make_skill("e_atk", "敵アタック", 1, 1, 0, 50)
	var int1 := _make_skill("sk_i1", "割込1", 1, 1, 0, 10)
	var int2 := _make_skill("sk_i2", "割込2", 1, 1, 0, 20)
	var bm := _make_bm([e_atk, int1, int2])

	var ally := _make_battler("a", "勇者", true, 1000, 10, 10, 1)
	ally.jammers = Array([
		_make_jammer(1, "sk_i1", 0, "", "", 1.0, "", 0, true),
		_make_jammer(1, "sk_i2", 0, "", "", 1.0, "", 0, true),
	], TYPE_OBJECT, &"JammerEntry", null)
	var enemy := _make_battler("e", "敵", false, 1000, 10, 10, 100)
	bm.start_battle(Array([ally], TYPE_OBJECT, &"BattlerData", null), Array([enemy], TYPE_OBJECT, &"BattlerData", null))
	_assert_true(await _wait_for_actor(bm, 2), "割り込み競合テスト開始")
	bm.submit_action(e_atk.to_battle_action(2, PackedInt32Array([1])))
	await _step()

	var jammer_ids: Array[String] = []
	for entry in _action_logs:
		if bool(entry.get("is_jammer", false)):
			jammer_ids.append(str(entry.get("skill_id", "")))
	_assert_eq(jammer_ids, ["sk_i1"], "複数割り込み競合時は最初の1件のみ発動し元行動キャンセル")
	bm.queue_free()


func _test_heal_triggers() -> void:
	var heal_sk := _make_skill("sk_heal", "ヒール", 3, 2, 2, 50)
	var bonus_sk := _make_skill("sk_bonus", "追撃回復", 3, 2, 2, 25)
	var punish_sk := _make_skill("sk_pun", "回復咎め", 1, 1, 0, 40)
	var bm := _make_bm([heal_sk, bonus_sk, punish_sk])

	var a1 := _make_battler("a1", "僧侶", true, 1000, 10, 10, 100)
	a1.jammers = Array([
		_make_jammer(2, "sk_bonus"),
		_make_jammer(3, "sk_pun"),
	], TYPE_OBJECT, &"JammerEntry", null)
	var e1 := _make_battler("e1", "敵僧侶", false, 1000, 10, 10, 50)
	bm.start_battle(Array([a1], TYPE_OBJECT, &"BattlerData", null), Array([e1], TYPE_OBJECT, &"BattlerData", null))

	# 味方が味方を回復 → ALLY_HEAL 発動
	_assert_true(await _wait_for_actor(bm, 1), "味方回復テスト開始")
	bm.submit_action(heal_sk.to_battle_action(1, PackedInt32Array([1])))
	await _step()
	var triggered_ally := false
	for entry in _action_logs:
		if bool(entry.get("is_jammer", false)) and str(entry.get("skill_id", "")) == "sk_bonus":
			triggered_ally = true
	_assert_true(triggered_ally, "味方が味方を回復するとALLY_HEAL発動")

	# 敵が敵を回復 → ENEMY_HEAL 発動
	_action_logs.clear()
	_assert_true(await _wait_for_actor(bm, 2), "敵回復テスト開始")
	bm.submit_action(heal_sk.to_battle_action(2, PackedInt32Array([2])))
	await _step()
	var triggered_enemy := false
	for entry in _action_logs:
		if bool(entry.get("is_jammer", false)) and str(entry.get("skill_id", "")) == "sk_pun":
			triggered_enemy = true
	_assert_true(triggered_enemy, "敵が敵を回復するとENEMY_HEAL発動")

	# 味方が敵を回復 → ALLY_HEAL 不発動
	_action_logs.clear()
	_assert_true(await _wait_for_actor(bm, 1), "味方→敵回復テスト開始")
	bm.submit_action(heal_sk.to_battle_action(1, PackedInt32Array([2])))
	await _step()
	var any_j := false
	for entry in _action_logs:
		if bool(entry.get("is_jammer", false)):
			any_j = true
	_assert_true(not any_j, "味方が敵を回復した時はALLY_HEAL不発動")
	bm.queue_free()


func _test_buff_debuff_triggers() -> void:
	var st_buff := StatusEffectData.new()
	st_buff.status_id = "st_buff"
	st_buff.display_name = "強化"
	st_buff.is_debuff = false

	var st_debuff := StatusEffectData.new()
	st_debuff.status_id = "st_debuff"
	st_debuff.display_name = "弱体"
	st_debuff.is_debuff = true

	var inf_b := StatusInflictEntry.new()
	inf_b.status_id = "st_buff"
	inf_b.chance = 1.0
	var inf_d := StatusInflictEntry.new()
	inf_d.status_id = "st_debuff"
	inf_d.chance = 1.0

	var sk_buff := _make_skill("sk_b", "バフ技", 6, 0, 2, 0)
	sk_buff.status_inflicts = Array([inf_b], TYPE_OBJECT, &"StatusInflictEntry", null)
	var sk_debuff := _make_skill("sk_d", "デバフ技", 6, 0, 0, 0)
	sk_debuff.status_inflicts = Array([inf_d], TYPE_OBJECT, &"StatusInflictEntry", null)
	var sk_anti_buff := _make_skill("sk_ab", "バフ咎め", 1, 1, 0, 15)
	var sk_anti_debuff := _make_skill("sk_ad", "弱体ケア", 3, 2, 2, 20)

	var bm := _make_bm([sk_buff, sk_debuff, sk_anti_buff, sk_anti_debuff], [st_buff, st_debuff])
	var ally := _make_battler("a", "味方", true, 1000, 10, 10, 1)
	ally.jammers = Array([
		_make_jammer(4, "sk_ab"),
		_make_jammer(5, "sk_ad"),
	], TYPE_OBJECT, &"JammerEntry", null)
	var enemy := _make_battler("e", "敵", false, 1000, 10, 10, 100)
	bm.start_battle(Array([ally], TYPE_OBJECT, &"BattlerData", null), Array([enemy], TYPE_OBJECT, &"BattlerData", null))

	# 敵が敵を強化 → ENEMY_BUFF 発動
	_assert_true(await _wait_for_actor(bm, 2), "敵バフテスト")
	bm.submit_action(sk_buff.to_battle_action(2, PackedInt32Array([2])))
	await _step()
	var got_buff_j := false
	for entry in _action_logs:
		if bool(entry.get("is_jammer", false)) and str(entry.get("skill_id", "")) == "sk_ab":
			got_buff_j = true
	_assert_true(got_buff_j, "敵が敵を強化するとENEMY_BUFF発動")

	# 敵が味方を弱体 → ENEMY_DEBUFF 発動
	_action_logs.clear()
	await _wait_for_actor(bm, 1)
	bm.submit_action(_make_skill("w", "待機", 5, 0, 4, 0).to_battle_action(1, PackedInt32Array([1])))
	_assert_true(await _wait_for_actor(bm, 2), "敵デバフテスト")
	bm.submit_action(sk_debuff.to_battle_action(2, PackedInt32Array([1])))
	await _step()
	var got_debuff_j := false
	for entry in _action_logs:
		if bool(entry.get("is_jammer", false)) and str(entry.get("skill_id", "")) == "sk_ad":
			got_debuff_j = true
	_assert_true(got_debuff_j, "敵が味方を弱体するとENEMY_DEBUFF発動")
	bm.queue_free()


func _test_enemy_item_trigger_and_interrupt() -> void:
	var item_sk := _make_skill("it_pot", "回復薬", 7, 0, 2, 100)
	var stop_sk := _make_skill("sk_stop", "アイテム妨害", 1, 1, 0, 25)
	var bm := _make_bm([item_sk, stop_sk])

	var ally := _make_battler("a", "味方", true, 1000, 10, 10, 1)
	ally.jammers = Array([_make_jammer(6, "sk_stop", 0, "", "", 1.0, "妨害!", 0, true)], TYPE_OBJECT, &"JammerEntry", null)
	var enemy := _make_battler("e", "敵", false, 1000, 10, 10, 100)
	bm.start_battle(Array([ally], TYPE_OBJECT, &"BattlerData", null), Array([enemy], TYPE_OBJECT, &"BattlerData", null))
	bm.get_battler_state(2).apply_damage(200)
	_assert_eq(bm.get_battler_state(2).get_current_hp(), 800, "事前ダメージ適用")

	_assert_true(await _wait_for_actor(bm, 2), "敵アイテム割り込み待機")
	bm.submit_action(item_sk.to_battle_action(2, PackedInt32Array([2])))
	await _step()
	_assert_eq(bm.get_battler_state(2).get_current_hp(), 775, "敵アイテムはキャンセルされ妨害ダメージ25のみ反映")
	bm.queue_free()


func _test_element_filters_and_condition_and_rate() -> void:
	var fire_sk := _make_skill("sk_fire", "ファイア", 2, 2, 0, 10)
	fire_sk.element_ids = PackedStringArray(["fire"])
	var ice_sk := _make_skill("sk_ice", "アイス", 2, 2, 0, 10)
	ice_sk.element_ids = PackedStringArray(["ice"])
	var phys_sk := _make_skill("sk_phys", "斬撃", 1, 1, 0, 10)
	var jam_sk := _make_skill("sk_j", "反応技", 1, 1, 0, 10)

	var cond := ConditionData.new()
	cond.condition_id = "cond_turn_gte_2"
	cond.turn_min_enabled = true
	cond.turn_min_value = 2

	var bm := _make_bm([fire_sk, ice_sk, phys_sk, jam_sk], [], [cond])
	var ally := _make_battler("a", "味方", true, 1000, 10, 10, 100)
	ally.jammers = Array([
		_make_jammer(0, "sk_j", 3, "fire"), # 炎のみ
		_make_jammer(0, "sk_j", 1),         # 物理のみ
		_make_jammer(0, "sk_j", 0, "", "cond_turn_gte_2"), # ターン2以降のみ
		_make_jammer(0, "sk_j", 0, "", "", 0.0),           # 確率0%
	], TYPE_OBJECT, &"JammerEntry", null)
	var enemy := _make_battler("e", "敵", false, 1000, 10, 10, 1)
	bm.start_battle(Array([ally], TYPE_OBJECT, &"BattlerData", null), Array([enemy], TYPE_OBJECT, &"BattlerData", null))

	# 氷魔法 → どのジャマーにも一致せず 0件
	_assert_true(await _wait_for_actor(bm, 1), "氷魔法待機")
	bm.submit_action(ice_sk.to_battle_action(1, PackedInt32Array([2])))
	await _step()
	var cnt := 0
	for e in _action_logs:
		if bool(e.get("is_jammer", false)):
			cnt += 1
	_assert_eq(cnt, 0, "氷魔法は炎/物理フィルタに不反応＆条件未達＆確率0%")

	# 炎魔法 → 炎のみ反応 (1件)
	_action_logs.clear()
	_assert_true(await _wait_for_actor(bm, 2), "敵待機スキップ")
	bm.submit_action(_make_skill("w", "待機", 5, 0, 4, 0).to_battle_action(2, PackedInt32Array([2])))
	_assert_true(await _wait_for_actor(bm, 1), "炎魔法待機(ターン2)")
	bm.submit_action(fire_sk.to_battle_action(1, PackedInt32Array([2])))
	await _step()
	cnt = 0
	for e in _action_logs:
		if bool(e.get("is_jammer", false)):
			cnt += 1
	_assert_eq(cnt, 2, "ターン2の炎魔法では『炎フィルタ』と『ターン2条件』の2件発動")
	bm.queue_free()


func _test_stat_source_owner_vs_subject() -> void:
	var e_atk := _make_skill("e_atk", "敵攻撃", 1, 1, 0, 10)
	var cnt_sk := _make_skill("sk_stat_cnt", "能力参照反撃", 1, 1, 0, 0, 1.0)

	# Owner (ATK=10 -> 20 dmg)
	var bm := _make_bm([e_atk, cnt_sk])
	var ally := _make_battler("a", "弱味方", true, 1000, 10, 10, 1)
	ally.jammers = Array([_make_jammer(1, "sk_stat_cnt", 0, "", "", 1.0, "", 0, false)], TYPE_OBJECT, &"JammerEntry", null)
	var enemy := _make_battler("e", "強敵", false, 1000, 80, 10, 100)
	bm.start_battle(Array([ally], TYPE_OBJECT, &"BattlerData", null), Array([enemy], TYPE_OBJECT, &"BattlerData", null))
	_assert_true(await _wait_for_actor(bm, 2), "Owner能力参照テスト")
	bm.submit_action(e_atk.to_battle_action(2, PackedInt32Array([1])))
	await _step()
	var dmg_owner: int = 1000 - bm.get_battler_state(2).get_current_hp()
	_assert_eq(dmg_owner, 20, "参照能力=発動者(Owner)でATK10→20ダメージ")
	bm.queue_free()

	# Subject (ATK=80 -> 160 dmg)
	bm = _make_bm([e_atk, cnt_sk])
	var ally2 := _make_battler("a2", "弱味方2", true, 1000, 10, 10, 1)
	ally2.jammers = Array([_make_jammer(1, "sk_stat_cnt", 0, "", "", 1.0, "", 1, false)], TYPE_OBJECT, &"JammerEntry", null)
	var enemy2 := _make_battler("e2", "強敵2", false, 1000, 80, 10, 100)
	bm.start_battle(Array([ally2], TYPE_OBJECT, &"BattlerData", null), Array([enemy2], TYPE_OBJECT, &"BattlerData", null))
	_assert_true(await _wait_for_actor(bm, 2), "Subject能力参照テスト")
	bm.submit_action(e_atk.to_battle_action(2, PackedInt32Array([1])))
	await _step()
	var dmg_subject: int = 1000 - bm.get_battler_state(2).get_current_hp()
	_assert_eq(dmg_subject, 160, "参照能力=対象者(Subject)でATK80→160ダメージ")
	bm.queue_free()


func _test_exclude_from_jammer_and_no_chain_loop() -> void:
	var normal_atk := _make_skill("sk_n", "通常攻撃", 1, 1, 0, 10)
	var excluded_atk := _make_skill("sk_ex", "除外攻撃", 1, 1, 0, 10)
	excluded_atk.exclude_from_jammer = true
	var chain_cnt := _make_skill("sk_cc", "相互反撃", 1, 1, 0, 10)

	# 1. ジャマー除外フラグ
	var bm := _make_bm([normal_atk, excluded_atk, chain_cnt])
	var ally := _make_battler("a", "味方", true, 1000, 10, 10, 100)
	ally.jammers = Array([_make_jammer(0, "sk_cc")], TYPE_OBJECT, &"JammerEntry", null)
	var enemy := _make_battler("e", "敵", false, 1000, 10, 10, 1)
	enemy.jammers = Array([_make_jammer(1, "sk_cc")], TYPE_OBJECT, &"JammerEntry", null)

	bm.start_battle(Array([ally], TYPE_OBJECT, &"BattlerData", null), Array([enemy], TYPE_OBJECT, &"BattlerData", null))
	_assert_true(await _wait_for_actor(bm, 1), "除外フラグテスト")
	bm.submit_action(excluded_atk.to_battle_action(1, PackedInt32Array([2])))
	await _step()
	var j_cnt := 0
	for e in _action_logs:
		if bool(e.get("is_jammer", false)):
			j_cnt += 1
	_assert_eq(j_cnt, 0, "exclude_from_jammer=true で味方/敵どちらのジャマーも不発動")
	bm.queue_free()

	# 2. ジャマー連鎖禁止（相互反撃・自身追撃でもループしない）
	bm = _make_bm([normal_atk, chain_cnt])
	var a2 := _make_battler("a2", "味方2", true, 1000, 10, 10, 100)
	a2.jammers = Array([
		_make_jammer(0, "sk_cc"),
		_make_jammer(1, "sk_cc"),
	], TYPE_OBJECT, &"JammerEntry", null)
	var e2 := _make_battler("e2", "敵2", false, 1000, 10, 10, 1)
	e2.jammers = Array([
		_make_jammer(1, "sk_cc"),
	], TYPE_OBJECT, &"JammerEntry", null)

	bm.start_battle(Array([a2], TYPE_OBJECT, &"BattlerData", null), Array([e2], TYPE_OBJECT, &"BattlerData", null))
	_assert_true(await _wait_for_actor(bm, 1), "連鎖防止テスト")
	bm.submit_action(normal_atk.to_battle_action(1, PackedInt32Array([2])))
	await _step()
	j_cnt = 0
	for e in _action_logs:
		if bool(e.get("is_jammer", false)):
			j_cnt += 1
	_assert_eq(j_cnt, 2, "通常攻撃に対する味方追撃1件＋敵反撃1件のみで連鎖せず終了")
	bm.queue_free()


func _test_normal_attack_jammer() -> void:
	var e_atk := _make_skill("e_atk", "敵斬撃", 1, 1, 0, 20)
	var bm := _make_bm([e_atk])

	var ally := _make_battler("a_na", "反撃騎士", true, 1000, 40, 10, 1)
	ally.jammers = Array([
		_make_jammer(1, JammerEntry.get_normal_attack_skill_id(), 1, "", "", 1.0, "%2の%1!", 0, false),
	], TYPE_OBJECT, &"JammerEntry", null)
	var enemy := _make_battler("e_na", "敵兵", false, 1000, 10, 10, 100)

	bm.start_battle(Array([ally], TYPE_OBJECT, &"BattlerData", null), Array([enemy], TYPE_OBJECT, &"BattlerData", null))
	_assert_true(await _wait_for_actor(bm, 2), "通常攻撃ジャマー待機")
	bm.submit_action(e_atk.to_battle_action(2, PackedInt32Array([1])))
	await _step()

	var found_na := false
	for entry in _action_logs:
		if bool(entry.get("is_jammer", false)) and str(entry.get("skill_id", "")) == JammerEntry.get_normal_attack_skill_id():
			found_na = true
			_assert_eq(str(entry.get("action_name", "")), "通常攻撃", "通常攻撃ジャマーの名前確認")
			_assert_eq(str(entry.get("jammer_message", "")), "反撃騎士の通常攻撃!", "通常攻撃ジャマー発動文確認")
	_assert_true(found_na, "通常攻撃ジャマーが発動した")
	_assert_true(bm.get_battler_state(2).get_current_hp() < 1000, "通常攻撃ジャマーで敵HPが減少")
	bm.queue_free()


func _test_sample_databases() -> void:
	var sdb := ResourceLoader.load("res://resources/defaultgame/data/database/skill_database.tres") as SkillDatabase
	var stdb := ResourceLoader.load("res://resources/defaultgame/data/database/status_effect_database.tres") as StatusEffectDatabase
	var bdb := ResourceLoader.load("res://resources/defaultgame/data/database/battler_database.tres") as BattlerDatabase

	_assert_true(sdb != null and stdb != null and bdb != null, "サンプルDB3種が正常にロードできる")
	if sdb == null or stdb == null or bdb == null:
		return

	_assert_true(stdb.get_status_effect_by_id("buff_jammer_counter") != null, "状態異常 buff_jammer_counter が存在する")
	_assert_true(stdb.get_status_effect_by_id("buff_jammer_magic_seal") != null, "状態異常 buff_jammer_magic_seal が存在する")
	_assert_true(sdb.get_skill_by_id("jammer_pursuit_slash") != null, "スキル jammer_pursuit_slash が存在する")
	_assert_true(sdb.get_skill_by_id("jammer_seal_break") != null, "スキル jammer_seal_break が存在する")
	_assert_true(sdb.get_skill_by_id("jammer_blessing_heal") != null, "スキル jammer_blessing_heal が存在する")
	var dispel_sk := sdb.get_skill_by_id("jammer_dispel_strike")
	_assert_true(dispel_sk != null and dispel_sk.exclude_from_jammer, "除外スキル jammer_dispel_strike の除外フラグがON")
	_assert_true(sdb.get_skill_by_id("passive_jammer_tactician") != null, "パッシブ passive_jammer_tactician が存在する")
	_assert_true(sdb.get_skill_by_id("passive_jammer_anti_item") != null, "パッシブ passive_jammer_anti_item が存在する")
	var hero := bdb.get_battler_by_id("hero_jammer_sample")
	var enemy := bdb.get_battler_by_id("enemy_jammer_sample")
	_assert_true(hero != null and hero.jammers.size() >= 2, "味方バトラー hero_jammer_sample にジャマー配列あり")
	_assert_true(enemy != null and enemy.jammers.size() >= 2, "敵バトラー enemy_jammer_sample にジャマー配列あり")
	var found_normal := false
	for j in hero.jammers:
		if j != null and j.is_normal_attack():
			found_normal = true
	_assert_true(found_normal, "hero_jammer_sample のジャマーに通常攻撃が含まれる")
