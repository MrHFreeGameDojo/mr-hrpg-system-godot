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
		print("[PASS] %s (actual='%s')" % [label, actual])
	else:
		_failed += 1
		printerr("[FAIL] %s (actual='%s', expected='%s')" % [label, actual, expected])


func _initialize() -> void:
	print("=== 特殊スキル・ジャマー置換・ドロップ/盗む/アイテム変化 総合テスト開始 ===")
	await _test_jammer_message_replacement()
	await _test_mimic_features()
	await _test_intimidate_feature()
	await _test_capture_release_and_save()
	await _test_skill_learning_temp_and_keep()
	await _test_eat_hp_scaling_and_learn()
	await _test_drop_steal_morph_and_summon_split()
	await _test_ignore_conditions_always_on()
	await _test_summon_disable_item_morph()
	print("=== 結果: PASS=%d / FAIL=%d ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _make_skill(id: String, dname: String, act_type: int = BattleAction.ACTION_TYPE_SKILL_PHYSICAL) -> SkillData:
	var sk := SkillData.new()
	sk.skill_id = id
	sk.display_name = dname
	sk.action_type = act_type
	sk.damage_type = BattleAction.DAMAGE_TYPE_PHYSICAL
	sk.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	sk.success_rate = 1.0
	sk.affected_by_hit_rate = false
	sk.ignore_evasion = true
	sk.ignore_guard = true
	sk.can_critical = false
	sk.hp_damage_variance = 0.0
	sk.attack_power_multiplier = 0.0
	sk.defense_power_multiplier = 0.0
	sk.base_power = 0
	return sk


func _make_battler(id: String, dname: String, is_ally: bool, hp: int = 200, agi: int = 20) -> BattlerData:
	var b := BattlerData.new()
	b.battler_id = id
	b.display_name = dname
	b.is_ally = is_ally
	b.level = 1
	b.initial_level = 1
	b.max_hp = hp
	b.max_mp = 100
	b.max_tp = 100
	b.attack = 30
	b.defense = 10
	b.magic_attack = 30
	b.magic_defense = 10
	b.agility = agi
	b.hit_rate = 1.0
	b.evasion_rate = 0.0
	b.critical_rate = 0.0
	b.guard_rate = 0.0
	b.reward_exp = 100
	b.reward_gold = 200
	return b


func _make_drop_entry(kind: int, tid: String, num: int, den: int, dis_bonus: bool = false) -> DropItemEntry:
	var e := DropItemEntry.new()
	e.reward_kind = kind
	e.target_id = tid
	e.chance_numerator = num
	e.chance_denominator = den
	e.disable_steal_bonus_count = dis_bonus
	return e


func _step_until_command_or_end(bm: BattleManager, max_steps: int = 40) -> int:
	for _i in range(max_steps):
		await process_frame
		var st := bm.get_current_state()
		if st == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND \
				or st == BattleManager.BATTLE_STATE_VICTORY \
				or st == BattleManager.BATTLE_STATE_DEFEAT \
				or st == BattleManager.BATTLE_STATE_ESCAPED:
			return st
	return bm.get_current_state()


func _submit_and_run(bm: BattleManager, action: BattleAction) -> int:
	var ok := bm.submit_action(action)
	if not ok:
		return bm.get_current_state()
	return await _step_until_command_or_end(bm)


func _setup_manager(
		skills: Array[SkillData],
		battlers: Array[BattlerData],
		equips: Array[EquipmentData] = [],
		keep_learned: bool = false) -> BattleManager:
	var sk_db := SkillDatabase.new()
	sk_db.skills = Array(skills, TYPE_OBJECT, &"SkillData", null)
	var bt_db := BattlerDatabase.new()
	bt_db.battlers = Array(battlers, TYPE_OBJECT, &"BattlerData", null)
	var eq_db := EquipmentDatabase.new()
	eq_db.equipments = Array(equips, TYPE_OBJECT, &"EquipmentData", null)
	var sys_db := GameSystemDatabase.new()
	sys_db.battle_mode = BattleManager.BATTLE_MODE_TURN_BASED
	sys_db.keep_learned_skills_after_battle = keep_learned

	var bm := BattleManager.new()
	bm.auto_finish_presentation = true
	bm.skill_database = sk_db
	bm.battler_database = bt_db
	bm.equipment_database = eq_db
	bm.element_database = ElementDatabase.new()
	bm.status_effect_database = StatusEffectDatabase.new()
	bm.condition_database = ConditionDatabase.new()
	bm.tag_condition_database = TagConditionDatabase.new()
	bm.game_system_database = sys_db
	bm.set_random_seed(42)
	root.add_child(bm)
	return bm


# ============================================================================
# 1. ジャマー発動文の置換表示テスト
# ============================================================================
func _test_jammer_message_replacement() -> void:
	print("--- 1. ジャマー発動文置換テスト ---")
	var ctrl := BattleSceneController.new()
	var bm := _setup_manager([], [])
	ctrl.battle_manager = bm
	root.add_child(ctrl)

	var logs: Array[String] = []
	ctrl.battle_log_emitted.connect(func(msg: String) -> void:
		logs.append(msg)
	)

	# 1-A: ジャマー発動文が設定されている場合 → 元スキル発動文の代わりにジャマー発動文のみ表示
	ctrl._on_action_executed({
		"actor_id": -1,
		"action_type": BattleAction.ACTION_TYPE_SKILL_PHYSICAL,
		"action_name": "カウンター斬り",
		"use_message": "元のスキル発動文",
		"succeeded": true,
		"is_jammer": true,
		"jammer_interrupted": false,
		"jammer_message": "ジャマー専用の発動文！",
		"activation_count": 1,
		"aoe_expanded": false,
		"targets": [],
	})
	_assert_eq_int(logs.size(), 1, "ジャマー発動文あり時はログ1行のみ出力")
	_assert_true(logs[0].contains("ジャマー専用の発動文！") and not logs[0].contains("元のスキル発動文"), "ジャマー発動文が元スキル発動文の代わりに表示される")

	# 1-B: ジャマー発動文が空の場合 → 通常どおり元スキルの発動文を表示
	logs.clear()
	ctrl._on_action_executed({
		"actor_id": -1,
		"action_type": BattleAction.ACTION_TYPE_SKILL_PHYSICAL,
		"action_name": "カウンター斬り",
		"use_message": "元のスキル発動文",
		"succeeded": true,
		"is_jammer": true,
		"jammer_interrupted": false,
		"jammer_message": "",
		"activation_count": 1,
		"aoe_expanded": false,
		"targets": [],
	})
	_assert_eq_int(logs.size(), 1, "ジャマー発動文空時はログ1行のみ出力")
	_assert_true(logs[0].contains("元のスキル発動文"), "ジャマー発動文未設定時は元スキルの発動文が表示される")

	ctrl.queue_free()
	bm.queue_free()
	await process_frame


# ============================================================================
# 2. ものまね機能テスト
# ============================================================================
func _test_mimic_features() -> void:
	print("--- 2. ものまね機能テスト ---")
	var sk_slash := _make_skill("sk_slash", "強斬り")
	sk_slash.base_power = 40
	var sk_excl := _make_skill("sk_excl", "除外技")
	sk_excl.base_power = 30
	sk_excl.exclude_from_mimic = true
	var sk_item := _make_skill("it_herb", "薬草", BattleAction.ACTION_TYPE_ITEM)
	sk_item.target_scope = SkillData.TARGET_SCOPE_SINGLE_ALLY
	sk_item.base_power = 20
	var sk_mimic_target := _make_skill("sk_mimic_t", "対象ものまね", BattleAction.ACTION_TYPE_BUFF_DEBUFF)
	sk_mimic_target.mimic_target_action = true
	var sk_mimic_prev := _make_skill("sk_mimic_p", "直前ものまね", BattleAction.ACTION_TYPE_BUFF_DEBUFF)
	sk_mimic_prev.mimic_previous_action = true

	var ally := _make_battler("ally_1", "勇者", true, 300, 50)
	ally.skill_ids = PackedStringArray(["sk_slash", "sk_excl", "sk_mimic_t", "sk_mimic_p"])
	var enemy := _make_battler("enemy_1", "オーク", false, 300, 20)
	enemy.skill_ids = PackedStringArray(["sk_slash"])

	var bm := _setup_manager([sk_slash, sk_excl, sk_item, sk_mimic_target, sk_mimic_prev], [ally, enemy])
	var last_results: Array[Dictionary] = []
	bm.action_executed.connect(func(res: Dictionary) -> void:
		last_results.append(res)
	)
	bm.start_battle(
		Array([ally], TYPE_OBJECT, &"BattlerData", null),
		Array([enemy], TYPE_OBJECT, &"BattlerData", null)
	)
	await _step_until_command_or_end(bm)

	# 2-A: 履歴がない状態で「直前の行動をものまね」 → 失敗（不発）
	var act_fail := sk_mimic_prev.to_battle_action(1, PackedInt32Array([2]))
	await _submit_and_run(bm, act_fail)
	_assert_true(not last_results.is_empty() and not bool(last_results[-1].get("succeeded", true)), "履歴なし時のものまねは失敗（不発）になる")

	# 2-B: 敵が「強斬り」を実行 → 履歴に記録される
	var act_enemy := sk_slash.to_battle_action(2, PackedInt32Array([1]))
	await _submit_and_run(bm, act_enemy)
	# 次のターンで味方が「防御」→ 防御は履歴に記録されないので直前履歴は強斬りのまま
	var act_guard := BattleAction.new()
	act_guard.actor_id = 1
	act_guard.action_type = BattleAction.ACTION_TYPE_GUARD
	act_guard.target_scope = SkillData.TARGET_SCOPE_SELF
	await _submit_and_run(bm, act_guard)
	# 敵が「除外技」を実行 → exclude_from_mimic なので履歴を上書きしない
	var act_excl := sk_excl.to_battle_action(2, PackedInt32Array([1]))
	await _submit_and_run(bm, act_excl)

	# 2-C: 味方が「対象の行動をものまね」で敵を対象 → 強斬り(40ダメ)が発動
	var enemy_st := bm.get_battler_state(2)
	var hp_before := enemy_st.get_current_hp()
	var act_mt := sk_mimic_target.to_battle_action(1, PackedInt32Array([2]))
	await _submit_and_run(bm, act_mt)
	_assert_true(bool(last_results[-1].get("succeeded", false)) and bool(last_results[-1].get("is_mimic", false)), "対象の行動をものまねが成功する")
	_assert_eq_str(str(last_results[-1].get("action_name", "")), "強斬り", "除外技や防御を無視して直近の有効行動『強斬り』をものまね")
	_assert_true(enemy_st.get_current_hp() < hp_before, "ものまねした強斬りで敵にダメージが入った")

	# 2-D: 敵が「直前の行動をものまね」 → ものまね自身の実行結果は記録しないので強斬りが再現される
	var ally_st := bm.get_battler_state(1)
	var ally_hp_before := ally_st.get_current_hp()
	var act_mp := sk_mimic_prev.to_battle_action(2, PackedInt32Array([1]))
	await _submit_and_run(bm, act_mp)
	_assert_true(bool(last_results[-1].get("succeeded", false)) and ally_st.get_current_hp() < ally_hp_before, "敵側も直前の行動をものまねして実行可能")
	bm.queue_free()
	await process_frame


# ============================================================================
# 3. 威嚇機能テスト
# ============================================================================
func _test_intimidate_feature() -> void:
	print("--- 3. 威嚇機能テスト ---")
	var sk_intim := _make_skill("sk_intim", "威嚇", BattleAction.ACTION_TYPE_BUFF_DEBUFF)
	sk_intim.intimidate_target = true
	var sk_intim_ally := _make_skill("sk_intim_ally", "味方威嚇", BattleAction.ACTION_TYPE_BUFF_DEBUFF)
	sk_intim_ally.target_scope = SkillData.TARGET_SCOPE_SINGLE_ALLY
	sk_intim_ally.intimidate_target = true

	var ally := _make_battler("ally_1", "勇者", true, 300, 50)
	var enemy_ok := _make_battler("enemy_ok", "臆病スライム", false, 200, 20)
	enemy_ok.intimidate_effectiveness = 1.0
	var enemy_immune := _make_battler("enemy_im", "勇敢ドラゴン", false, 200, 15)
	enemy_immune.intimidate_effectiveness = 0.0

	var bm := _setup_manager([sk_intim, sk_intim_ally], [ally, enemy_ok, enemy_immune])
	var rewarded: Dictionary = {}
	bm.experience_awarded.connect(func(s: Dictionary) -> void:
		rewarded.clear()
		rewarded.merge(s, true)
	)
	bm.start_battle(
		Array([ally], TYPE_OBJECT, &"BattlerData", null),
		Array([enemy_ok, enemy_immune], TYPE_OBJECT, &"BattlerData", null)
	)
	await _step_until_command_or_end(bm)

	# 3-A: 味方への威嚇は無効
	await _submit_and_run(bm, sk_intim_ally.to_battle_action(1, PackedInt32Array([1])))
	_assert_true(not bm.get_battler_state(1).is_escaped(), "味方キャラへの威嚇は無効")

	# 敵2体の行動を待機で流す
	var w2 := BattleAction.new()
	w2.actor_id = 2
	w2.action_type = BattleAction.ACTION_TYPE_WAIT
	await _submit_and_run(bm, w2)
	var w3 := BattleAction.new()
	w3.actor_id = 3
	w3.action_type = BattleAction.ACTION_TYPE_WAIT
	await _submit_and_run(bm, w3)

	# 3-B: 威嚇有効度0.0の敵には無効
	await _submit_and_run(bm, sk_intim.to_battle_action(1, PackedInt32Array([3])))
	_assert_true(not bm.get_battler_state(3).is_escaped(), "威嚇有効度0.0の敵には無効")
	await _submit_and_run(bm, w2)
	await _submit_and_run(bm, w3)

	# 3-C: 威嚇有効度1.0の敵は強制逃走し報酬対象外になる
	await _submit_and_run(bm, sk_intim.to_battle_action(1, PackedInt32Array([2])))
	_assert_true(bm.get_battler_state(2).is_escaped(), "威嚇有効度1.0の敵が強制逃走した")
	_assert_eq_int(bm.get_battler_state(2).get_effective_reward_exp(), 0, "威嚇逃走した敵のEXPは0")
	_assert_eq_int(bm.get_battler_state(2).get_effective_reward_gold(), 0, "威嚇逃走した敵のGは0")

	# 残る1体(enemy_immune)を倒して勝利 → 報酬は1体分(100 EXP / 200 G)のみ
	await _submit_and_run(bm, w3)
	var sk_kill := _make_skill("sk_kill", "一撃")
	sk_kill.base_power = 999
	var st_end := await _submit_and_run(bm, sk_kill.to_battle_action(1, PackedInt32Array([3])))
	_assert_eq_int(st_end, BattleManager.BATTLE_STATE_VICTORY, "勝利状態へ遷移")
	_assert_eq_int(int(rewarded.get("total_exp", -1)), 100, "威嚇逃走敵を除いたEXPのみ獲得")
	_assert_eq_int(int(rewarded.get("total_gold", -1)), 200, "威嚇逃走敵を除いたGのみ獲得")
	bm.queue_free()
	await process_frame


# ============================================================================
# 4. 捕獲・捕獲したのを放つ・セーブ＆ロードテスト
# ============================================================================
func _test_capture_release_and_save() -> void:
	print("--- 4. 捕獲＆放つ＆セーブテスト ---")
	var sk_cap := _make_skill("sk_cap", "とらえる", BattleAction.ACTION_TYPE_BUFF_DEBUFF)
	sk_cap.capture_target = true
	var sk_rel := _make_skill("sk_rel", "はなつ", BattleAction.ACTION_TYPE_BUFF_DEBUFF)
	sk_rel.release_captured_skill = true
	var sk_breath := _make_skill("sk_breath", "火炎ブレス")
	sk_breath.base_power = 80
	var sk_thunder := _make_skill("sk_thunder", "雷撃")
	sk_thunder.base_power = 120

	var ally := _make_battler("ally_cap", "魔獣使い", true, 300, 50)
	ally.skill_ids = PackedStringArray(["sk_cap", "sk_rel"])
	var enemy_a := _make_battler("enemy_a", "ファイアードラゴン", false, 200, 20)
	enemy_a.capture_skill_id = "sk_breath"
	enemy_a.capture_rate = 1.0
	var enemy_b := _make_battler("enemy_b", "サンダーバード", false, 200, 15)
	enemy_b.capture_skill_id = "sk_thunder"
	enemy_b.capture_rate = 1.0
	var enemy_no_cap := _make_battler("enemy_nocap", "未設定敵", false, 200, 10)

	var bm := _setup_manager([sk_cap, sk_rel, sk_breath, sk_thunder], [ally, enemy_a, enemy_b, enemy_no_cap])
	var ally_state := BattlerState.new()
	ally_state.initialize_from_data(ally, 1, BattleManager.BATTLE_TEAM_PLAYER)

	bm.start_battle_with_party_states(
		Array([ally_state], TYPE_OBJECT, &"BattlerState", null),
		Array([enemy_a, enemy_b, enemy_no_cap], TYPE_OBJECT, &"BattlerData", null)
	)
	await _step_until_command_or_end(bm)

	# 4-A: 未捕獲状態では「放つ」使用不可
	_assert_true(not bm.can_battler_use_skill(1, sk_rel), "未捕獲状態では『捕獲したのを放つ』が使用不可")

	# 4-B: 捕獲スキル未設定の敵への捕獲は無効
	await _submit_and_run(bm, sk_cap.to_battle_action(1, PackedInt32Array([4])))
	_assert_true(not ally_state.has_captured_skill() and not bm.get_battler_state(4).is_escaped(), "捕獲スキル未設定の敵には捕獲無効")

	# 敵待機
	for eid in [2, 3, 4]:
		var w := BattleAction.new()
		w.actor_id = eid
		w.action_type = BattleAction.ACTION_TYPE_WAIT
		await _submit_and_run(bm, w)

	# 4-C: 敵Aを捕獲 → 戦闘から消え、sk_breath が保持される
	await _submit_and_run(bm, sk_cap.to_battle_action(1, PackedInt32Array([2])))
	_assert_true(bm.get_battler_state(2).is_escaped(), "捕獲された敵Aは戦闘から消えた")
	_assert_eq_str(ally_state.get_captured_skill_id(), "sk_breath", "捕獲スキル sk_breath が保持された")

	for eid in [3, 4]:
		var w := BattleAction.new()
		w.actor_id = eid
		w.action_type = BattleAction.ACTION_TYPE_WAIT
		await _submit_and_run(bm, w)

	# 4-D: 敵Bを再捕獲 → sk_thunder で上書き
	await _submit_and_run(bm, sk_cap.to_battle_action(1, PackedInt32Array([3])))
	_assert_eq_str(ally_state.get_captured_skill_id(), "sk_thunder", "再捕獲で捕獲スキルが sk_thunder に上書きされた")

	# 4-E: 残る敵を倒して戦闘終了 → 戦闘終了後も捕獲状態が維持される
	var w4 := BattleAction.new()
	w4.actor_id = 4
	w4.action_type = BattleAction.ACTION_TYPE_WAIT
	await _submit_and_run(bm, w4)
	var sk_kill := _make_skill("sk_kill", "一撃")
	sk_kill.base_power = 999
	await _submit_and_run(bm, sk_kill.to_battle_action(1, PackedInt32Array([4])))
	_assert_eq_str(ally_state.get_captured_skill_id(), "sk_thunder", "戦闘終了後も捕獲済みスキルが維持されている")

	# 4-F: セーブ/ロードのシリアライズ復元確認
	var session := MapRuntimeSession.new()
	session.battler_db = bm.battler_database
	session.skill_db = bm.skill_database
	session.equipment_db = bm.equipment_database
	session.status_db = bm.status_effect_database
	session.element_db = bm.element_database
	session.condition_db = bm.condition_database
	session.tag_condition_db = bm.tag_condition_database
	var ser := session._serialize_actor_state(ally_state)
	var restored := session._deserialize_actor_state(ser)
	_assert_true(restored != null and restored.get_captured_skill_id() == "sk_thunder", "セーブ＆ロード相当のシリアライズで捕獲済みスキルが復元される")

	# 4-G: 次戦開始 → 「捕獲したのを放つ」で sk_thunder が発動し、発動後に捕獲状態が初期化される
	var enemy_c := _make_battler("enemy_c", "テスト的", false, 300, 10)
	bm.start_battle_with_party_states(
		Array([restored], TYPE_OBJECT, &"BattlerState", null),
		Array([enemy_c], TYPE_OBJECT, &"BattlerData", null)
	)
	await _step_until_command_or_end(bm)
	_assert_true(bm.can_battler_use_skill(1, sk_rel), "次戦でも捕獲済みのため『放つ』が使用可能")
	var ec_hp_before := bm.get_battler_state(2).get_current_hp()
	await _submit_and_run(bm, sk_rel.to_battle_action(1, PackedInt32Array([2])))
	_assert_true(bm.get_battler_state(2).get_current_hp() < ec_hp_before, "『捕獲したのを放つ』で捕獲スキルのダメージが入った")
	_assert_true(not restored.has_captured_skill(), "『放つ』発動後に捕獲状態が初期化された")
	bm.queue_free()
	await process_frame


# ============================================================================
# 5. スキルラーニング（一時習得 ＆ 戦闘終了後維持）テスト
# ============================================================================
func _test_skill_learning_temp_and_keep() -> void:
	print("--- 5. スキルラーニングテスト ---")
	var sk_learn := _make_skill("sk_learn", "ラーニング", BattleAction.ACTION_TYPE_BUFF_DEBUFF)
	sk_learn.learn_target_skills = true
	var sk_ok := _make_skill("sk_e_fire", "敵ファイア")
	sk_ok.base_power = 30
	var sk_excl := _make_skill("sk_e_boss", "ボス専用技")
	sk_excl.base_power = 99
	sk_excl.exclude_from_skill_learning = true
	var sk_kill := _make_skill("sk_kill", "一撃")
	sk_kill.base_power = 999

	var ally := _make_battler("ally_lrn", "青魔道士", true, 300, 50)
	ally.skill_ids = PackedStringArray(["sk_learn"])
	var enemy := _make_battler("enemy_lrn", "魔導敵", false, 200, 10)
	var pat1 := EnemyActionPattern.new()
	pat1.action_kind = EnemyActionPattern.ENEMY_ACTION_SKILL
	pat1.skill_id = "sk_e_fire"
	var pat2 := EnemyActionPattern.new()
	pat2.action_kind = EnemyActionPattern.ENEMY_ACTION_SKILL
	pat2.skill_id = "sk_e_boss"
	enemy.action_patterns = Array([pat1, pat2], TYPE_OBJECT, &"EnemyActionPattern", null)

	# 5-A: keep_learned_skills_after_battle = false（デフォルト）
	var bm1 := _setup_manager([sk_learn, sk_ok, sk_excl, sk_kill], [ally, enemy], [], false)
	var st1 := BattlerState.new()
	st1.initialize_from_data(ally, 1, BattleManager.BATTLE_TEAM_PLAYER)
	bm1.start_battle_with_party_states(
		Array([st1], TYPE_OBJECT, &"BattlerState", null),
		Array([enemy], TYPE_OBJECT, &"BattlerData", null)
	)
	await _step_until_command_or_end(bm1)
	await _submit_and_run(bm1, sk_learn.to_battle_action(1, PackedInt32Array([2])))

	var has_fire_in_battle := false
	var has_boss_in_battle := false
	for s in st1.get_skills():
		if s.skill_id == "sk_e_fire":
			has_fire_in_battle = true
		if s.skill_id == "sk_e_boss":
			has_boss_in_battle = true
	_assert_true(has_fire_in_battle, "戦闘中に敵の通常スキルをラーニング習得できた")
	_assert_true(not has_boss_in_battle, "スキルラーニング除外のスキルは習得されない")

	# 戦闘勝利終了 → デフォルトでは一時習得スキルが消滅
	var w2 := BattleAction.new()
	w2.actor_id = 2
	w2.action_type = BattleAction.ACTION_TYPE_WAIT
	await _submit_and_run(bm1, w2)
	await _submit_and_run(bm1, sk_kill.to_battle_action(1, PackedInt32Array([2])))
	var has_fire_after := false
	for s in st1.get_skills():
		if s.skill_id == "sk_e_fire":
			has_fire_after = true
	_assert_true(not has_fire_after and not st1.get_extra_learned_skill_ids().has("sk_e_fire"), "維持OFF時は戦闘終了後にラーニングスキルが消滅する")
	bm1.queue_free()
	await process_frame

	# 5-B: keep_learned_skills_after_battle = true（維持ON）
	var bm2 := _setup_manager([sk_learn, sk_ok, sk_excl, sk_kill], [ally, enemy], [], true)
	var st2 := BattlerState.new()
	st2.initialize_from_data(ally, 1, BattleManager.BATTLE_TEAM_PLAYER)
	bm2.start_battle_with_party_states(
		Array([st2], TYPE_OBJECT, &"BattlerState", null),
		Array([enemy], TYPE_OBJECT, &"BattlerData", null)
	)
	await _step_until_command_or_end(bm2)
	await _submit_and_run(bm2, sk_learn.to_battle_action(1, PackedInt32Array([2])))
	await _submit_and_run(bm2, w2)
	await _submit_and_run(bm2, sk_kill.to_battle_action(1, PackedInt32Array([2])))
	_assert_true(st2.get_extra_learned_skill_ids().has("sk_e_fire"), "維持ON時は戦闘終了後もラーニングスキルが永続保持（セーブ対象）される")
	bm2.queue_free()
	await process_frame


# ============================================================================
# 6. 食べる（HP割合補正 100%=1倍〜10%以下=5倍・報酬なし・スキル習得）テスト
# ============================================================================
func _test_eat_hp_scaling_and_learn() -> void:
	print("--- 6. 食べる機能テスト ---")
	var sk_eat := _make_skill("sk_eat", "たべる", BattleAction.ACTION_TYPE_BUFF_DEBUFF)
	sk_eat.eat_target = true
	var sk_blue := _make_skill("sk_blue", "マイティガード")
	sk_blue.base_power = 10

	var ally := _make_battler("ally_eat", "食いしん坊", true, 300, 50)
	ally.skill_ids = PackedStringArray(["sk_eat"])
	var enemy := _make_battler("enemy_eat", "カエル", false, 100, 10)
	enemy.eat_skill_id = "sk_blue"
	enemy.eat_rate = 0.2 # HP10%以下で5倍 → 1.0 (確定成功)

	var bm := _setup_manager([sk_eat, sk_blue], [ally, enemy])
	var rewarded := {}
	bm.experience_awarded.connect(func(s: Dictionary) -> void:
		rewarded.clear()
		rewarded.merge(s, true)
	)
	var ally_st := BattlerState.new()
	ally_st.initialize_from_data(ally, 1, BattleManager.BATTLE_TEAM_PLAYER)
	bm.start_battle_with_party_states(
		Array([ally_st], TYPE_OBJECT, &"BattlerState", null),
		Array([enemy], TYPE_OBJECT, &"BattlerData", null)
	)
	await _step_until_command_or_end(bm)

	# 敵HPを 10% (10/100) まで削る → 倍率5倍で 0.2 * 5.0 = 1.0 確定成功
	var enemy_st := bm.get_battler_state(2)
	enemy_st.apply_damage(90)
	_assert_eq_int(enemy_st.get_current_hp(), 10, "敵HPを10%(10/100)に調整")

	var end_st := await _submit_and_run(bm, sk_eat.to_battle_action(1, PackedInt32Array([2])))
	_assert_true(enemy_st.is_escaped(), "HP10%の敵を食べることに確定成功し戦闘から消去")
	_assert_true(ally_st.get_extra_learned_skill_ids().has("sk_blue"), "食べるスキル『マイティガード』を習得した")
	_assert_eq_int(end_st, BattleManager.BATTLE_STATE_VICTORY, "全敵離脱で勝利遷移")
	_assert_true(rewarded.is_empty(), "食べた敵からは経験値・金額・ドロップを得られない")
	bm.queue_free()
	await process_frame


# ============================================================================
# 7. ドロップ / 盗む / アイテム変化 / 仲間呼び分割減少率＆無効フラグ テスト
# ============================================================================
func _test_drop_steal_morph_and_summon_split() -> void:
	print("--- 7. ドロップ/盗む/アイテム変化/仲間呼び分割テスト ---")
	var it_potion := _make_skill("it_potion", "ポーション", BattleAction.ACTION_TYPE_ITEM)
	var it_gem := _make_skill("it_gem", "宝石", BattleAction.ACTION_TYPE_ITEM)
	var eq_sword := EquipmentData.new()
	eq_sword.equipment_id = "eq_sword"
	eq_sword.display_name = "鉄の剣"

	var sk_steal := _make_skill("sk_steal", "盗む", BattleAction.ACTION_TYPE_BUFF_DEBUFF)
	sk_steal.steal_trigger_rate = 1.0
	sk_steal.steal_success_rate_modifier = 1.0 # 2倍補正 (1/2 -> 1.0)
	var sk_morph := _make_skill("sk_morph", "変化", BattleAction.ACTION_TYPE_BUFF_DEBUFF)
	sk_morph.morph_target_to_item = true
	var sk_drop_up := _make_skill("sk_drop_up", "お宝UP", BattleAction.ACTION_TYPE_BUFF_DEBUFF)
	sk_drop_up.target_scope = SkillData.TARGET_SCOPE_SELF
	sk_drop_up.drop_rate_modifier = 1.0 # ドロップ率2倍
	var sk_kill := _make_skill("sk_kill", "一撃")
	sk_kill.base_power = 999

	# 盗む追加個数 +2 パッシブ
	var p_thief := _make_skill("p_thief", "盗賊の極意", BattleAction.ACTION_TYPE_PASSIVE)
	var prof := StatModifierProfile.new()
	prof.steal_bonus_count = 2
	prof.steal_bonus_rate = 0.0
	p_thief.stat_changes = prof

	var ally := _make_battler("ally_thief", "シーフ", true, 300, 50)
	ally.skill_ids = PackedStringArray(["p_thief", "sk_steal", "sk_morph", "sk_drop_up", "sk_kill"])

	# 敵1: ドロップに it_potion (1/2, 追加個数有効) と eq_sword (1/1, 追加個数無効) を設定。steal_items 未設定 → ドロップ参照フォールバック
	var enemy1 := _make_battler("enemy_loot1", "トレジャーゴブリン", false, 200, 20)
	enemy1.drop_items = Array([
		_make_drop_entry(DropItemEntry.REWARD_KIND_ITEM, "it_potion", 1, 2, false),
		_make_drop_entry(DropItemEntry.REWARD_KIND_EQUIPMENT, "eq_sword", 1, 1, true),
	], TYPE_OBJECT, &"DropItemEntry", null)

	# 敵2: アイテム変化専用 it_gem (1/1) 設定、盗む無効
	var enemy2 := _make_battler("enemy_loot2", "ジェムスライム", false, 200, 15)
	enemy2.steal_immune = true
	enemy2.item_morph_items = Array([
		_make_drop_entry(DropItemEntry.REWARD_KIND_ITEM, "it_gem", 1, 1, false),
	], TYPE_OBJECT, &"DropItemEntry", null)

	# 7-A: 盗む → フォールバック＆追加個数(+2=計3個)＆1体1回制限＆盗む無効＆アイテム変化＆ドロップ率2倍 → 勝利時確定
	var bm := _setup_manager([it_potion, it_gem, sk_steal, sk_morph, sk_drop_up, sk_kill, p_thief], [ally, enemy1, enemy2], [eq_sword])
	var rewarded := {}
	bm.experience_awarded.connect(func(s: Dictionary) -> void:
		rewarded.clear()
		rewarded.merge(s, true)
	)
	bm.start_battle(
		Array([ally], TYPE_OBJECT, &"BattlerData", null),
		Array([enemy1, enemy2], TYPE_OBJECT, &"BattlerData", null)
	)
	await _step_until_command_or_end(bm)

	# 敵1から盗む (フォールバック: it_potion 1/2 * 2倍 = 100%, 獲得数 1 + 2 = 3)
	await _submit_and_run(bm, sk_steal.to_battle_action(1, PackedInt32Array([2])))
	_assert_eq_int(int(bm.get_pending_loot_items().get("it_potion", 0)), 3, "盗むフォールバック＋追加個数(+2)で it_potion×3 を仮獲得")
	_assert_true(bm.get_battler_state(2).get_has_been_stolen(), "敵1に盗み済みフラグが立った")

	var w2 := BattleAction.new()
	w2.actor_id = 2
	w2.action_type = BattleAction.ACTION_TYPE_WAIT
	var w3 := BattleAction.new()
	w3.actor_id = 3
	w3.action_type = BattleAction.ACTION_TYPE_WAIT
	await _submit_and_run(bm, w2)
	await _submit_and_run(bm, w3)

	# 敵1へ再度盗む → 1回制限により増えない
	await _submit_and_run(bm, sk_steal.to_battle_action(1, PackedInt32Array([2])))
	_assert_eq_int(int(bm.get_pending_loot_items().get("it_potion", 0)), 3, "同じ敵からの2回目の盗みは無効")
	await _submit_and_run(bm, w2)
	await _submit_and_run(bm, w3)

	# 盗む無効の敵2へ盗む → 獲得なし
	await _submit_and_run(bm, sk_steal.to_battle_action(1, PackedInt32Array([3])))
	_assert_true(not bm.get_battler_state(3).get_has_been_stolen(), "盗む無効の敵2からは盗めない")
	await _submit_and_run(bm, w2)
	await _submit_and_run(bm, w3)

	# 敵2をアイテム変化 → it_gem×1 を仮獲得し、敵2は戦闘から消去（報酬なし）
	await _submit_and_run(bm, sk_morph.to_battle_action(1, PackedInt32Array([3])))
	_assert_true(bm.get_battler_state(3).is_escaped(), "アイテム変化で敵2が戦闘から消去された")
	_assert_eq_int(int(bm.get_pending_loot_items().get("it_gem", 0)), 1, "アイテム変化で it_gem×1 を仮獲得")
	await _submit_and_run(bm, w2)

	# ドロップ率操作 +1.0 (2倍) を使用 → 敵1の it_potion (1/2 * 2 = 100%) が確定ドロップ
	await _submit_and_run(bm, sk_drop_up.to_battle_action(1, PackedInt32Array([1])))
	await _submit_and_run(bm, w2)

	# 敵1を撃破して勝利 → 盗む(it_potion×3) + ドロップ(it_potion×3 + eq_sword×1[追加無効]) + アイテム変化(it_gem×1)
	await _submit_and_run(bm, sk_kill.to_battle_action(1, PackedInt32Array([2])))
	var final_items: Dictionary = rewarded.get("loot_items", {})
	var final_equips: Dictionary = rewarded.get("loot_equipments", {})
	_assert_eq_int(int(final_items.get("it_potion", 0)), 6, "勝利時に盗む3個＋ドロップ3個＝計6個の it_potion を獲得")
	_assert_eq_int(int(final_items.get("it_gem", 0)), 1, "勝利時にアイテム変化の it_gem×1 を獲得")
	_assert_eq_int(int(final_equips.get("eq_sword", 0)), 1, "盗む追加個数無効フラグONの eq_sword は追加されず1個のみ獲得")
	_assert_eq_int(int(rewarded.get("total_exp", 0)), 100, "アイテム変化した敵2のEXPは入らず敵1の100のみ")
	bm.queue_free()
	await process_frame

	# 7-B: 逃走時は盗んだアイテムが破棄されること
	var bm_esc := _setup_manager([it_potion, sk_steal, p_thief], [ally, enemy1], [eq_sword])
	var esc_rewarded := { "fired": false }
	bm_esc.experience_awarded.connect(func(_s: Dictionary) -> void:
		esc_rewarded["fired"] = true
	)
	bm_esc.can_escape = true
	bm_esc.escape_success_rate = 1.0
	bm_esc.start_battle(
		Array([ally], TYPE_OBJECT, &"BattlerData", null),
		Array([enemy1], TYPE_OBJECT, &"BattlerData", null)
	)
	await _step_until_command_or_end(bm_esc)
	await _submit_and_run(bm_esc, sk_steal.to_battle_action(1, PackedInt32Array([2])))
	_assert_eq_int(int(bm_esc.get_pending_loot_items().get("it_potion", 0)), 3, "逃走前は仮獲得に3個ある")
	await _submit_and_run(bm_esc, w2)
	bm_esc.attempt_escape(1)
	_assert_eq_int(bm_esc.get_current_state(), BattleManager.BATTLE_STATE_ESCAPED, "戦闘から逃走した")
	_assert_true(not bool(esc_rewarded["fired"]) and bm_esc.get_pending_loot_items().is_empty(), "逃走時は仮獲得アイテムが破棄され報酬通知されない")
	bm_esc.queue_free()
	await process_frame

	# 7-C: 仲間呼びの経験値/金額別減少率・ドロップ無効・盗む無効＆旧プロパティ互換
	var pat := EnemyActionPattern.new()
	pat.action_kind = EnemyActionPattern.ENEMY_ACTION_SUMMON
	pat.summon_battler_id = "enemy_loot1"
	pat.summon_reward_reduction_rate = 0.5
	_assert_true(is_equal_approx(pat.summon_exp_reduction_rate, 0.5) and is_equal_approx(pat.summon_gold_reduction_rate, 0.5), "旧 summon_reward_reduction_rate が exp/gold 両減少率へ互換反映される")
	pat.summon_exp_reduction_rate = 0.25
	pat.summon_gold_reduction_rate = 0.75
	pat.summon_disable_drop = true
	pat.summon_disable_steal = true

	var summoner := _make_battler("enemy_sum", "召喚士", false, 200, 60)
	summoner.action_patterns = Array([pat], TYPE_OBJECT, &"EnemyActionPattern", null)
	var bm_sum := _setup_manager([it_potion, sk_steal, sk_kill], [ally, summoner, enemy1], [eq_sword])
	var sum_reward := {}
	bm_sum.experience_awarded.connect(func(s: Dictionary) -> void:
		sum_reward.clear()
		sum_reward.merge(s, true)
	)
	bm_sum.start_battle(
		Array([ally], TYPE_OBJECT, &"BattlerData", null),
		Array([summoner], TYPE_OBJECT, &"BattlerData", null)
	)
	await _step_until_command_or_end(bm_sum)
	# 召喚士が仲間を呼ぶ
	bm_sum.execute_enemy_ai_turn(2)
	await _step_until_command_or_end(bm_sum)
	var summoned_st := bm_sum.get_battler_state(3)
	_assert_true(summoned_st != null, "仲間が召喚された")
	_assert_eq_int(summoned_st.get_effective_reward_exp(), 75, "獲得経験値減少率0.25で EXP=75 (100*0.75)")
	_assert_eq_int(summoned_st.get_effective_reward_gold(), 50, "獲得金額減少率0.75で G=50 (200*0.25)")
	_assert_true(summoned_st.is_drop_disabled() and summoned_st.is_steal_disabled(), "召喚敵にドロップ無効・盗む無効フラグが引き継がれた")
	# 召喚敵への盗むは無効
	await _submit_and_run(bm_sum, sk_steal.to_battle_action(1, PackedInt32Array([3])))
	_assert_true(bm_sum.get_pending_loot_items().is_empty(), "仲間呼び時盗む無効の敵からは盗めない")
	# 召喚士と召喚敵を撃破して勝利 → 召喚敵のドロップ(100%確定の eq_sword)が無効化されていること
	var w_s2 := BattleAction.new()
	w_s2.actor_id = 2
	w_s2.action_type = BattleAction.ACTION_TYPE_WAIT
	var w_s3 := BattleAction.new()
	w_s3.actor_id = 3
	w_s3.action_type = BattleAction.ACTION_TYPE_WAIT
	await _submit_and_run(bm_sum, w_s2)
	await _submit_and_run(bm_sum, w_s3)
	await _submit_and_run(bm_sum, sk_kill.to_battle_action(1, PackedInt32Array([2])))
	await _submit_and_run(bm_sum, w_s3)
	await _submit_and_run(bm_sum, sk_kill.to_battle_action(1, PackedInt32Array([3])))
	var sum_eq: Dictionary = sum_reward.get("loot_equipments", {})
	_assert_eq_int(int(sum_eq.get("eq_sword", 0)), 0, "仲間呼び時ドロップ無効の召喚敵は100%ドロップ装備も落とさない")
	_assert_eq_int(int(sum_reward.get("total_exp", 0)), 175, "召喚士(100)+召喚敵(75)=175 EXP獲得")
	_assert_eq_int(int(sum_reward.get("total_gold", 0)), 250, "召喚士(200)+召喚敵(50)=250 G獲得")
	bm_sum.queue_free()
	await process_frame


# ============================================================================
# 8. 弱点/耐性無視系8種の「無条件ON」テスト
# ============================================================================
func _test_ignore_conditions_always_on() -> void:
	print("--- 8. 弱点/耐性無視系8種 無条件ONテスト ---")
	var always_id: String = ConditionDatabase.get_always_on_condition_id()
	_assert_true(not always_id.is_empty(), "ConditionDatabase.get_always_on_condition_id() が非空")

	var elem_fire := ElementData.new()
	elem_fire.element_id = "fire"
	elem_fire.display_name = "炎"
	var elem_db := ElementDatabase.new()
	elem_db.elements = Array([elem_fire], TYPE_OBJECT, &"ElementData", null)

	var st_poison := StatusEffectData.new()
	st_poison.status_id = "poison"
	st_poison.display_name = "毒"
	st_poison.is_debuff = true
	st_poison.min_duration = 3
	st_poison.max_duration = 3
	var st_db := StatusEffectDatabase.new()
	st_db.status_effects = Array([st_poison], TYPE_OBJECT, &"StatusEffectData", null)

	# デフォルトは空文字（無効）
	var def_sk := _make_skill("sk_def", "既定確認")
	_assert_true(
		def_sk.ignore_element_resist_actor_condition_id.is_empty()
		and def_sk.ignore_element_resist_target_condition_id.is_empty()
		and def_sk.ignore_element_weakness_actor_condition_id.is_empty()
		and def_sk.ignore_element_weakness_target_condition_id.is_empty()
		and def_sk.ignore_status_resist_actor_condition_id.is_empty()
		and def_sk.ignore_status_resist_target_condition_id.is_empty()
		and def_sk.ignore_status_weakness_actor_condition_id.is_empty()
		and def_sk.ignore_status_weakness_target_condition_id.is_empty(),
		"弱点/耐性無視8項目のデフォルト値はすべて空文字（互換維持）"
	)

	var mk_inflict := func(sid: String, chance: float) -> StatusInflictEntry:
		var e := StatusInflictEntry.new()
		e.status_id = sid
		e.chance = chance
		return e

	# (1) 属性耐性無視: 発動者 & 対象者（炎耐性0.5 → 通常50ダメ、無条件ONで100ダメ、condition_database=null でも機能）
	var sk_elem_normal := _make_skill("sk_el_n", "炎通常")
	sk_elem_normal.base_power = 100
	sk_elem_normal.element_ids = PackedStringArray(["fire"])

	var sk_er_actor := _make_skill("sk_er_a", "炎耐性無視(発動者)")
	sk_er_actor.base_power = 100
	sk_er_actor.element_ids = PackedStringArray(["fire"])
	sk_er_actor.ignore_element_resist_actor_condition_id = always_id

	var sk_er_target := _make_skill("sk_er_t", "炎耐性無視(対象者)")
	sk_er_target.base_power = 100
	sk_er_target.element_ids = PackedStringArray(["fire"])
	sk_er_target.ignore_element_resist_target_condition_id = always_id

	# (2) 属性弱点無視: 発動者 & 対象者（炎弱点-1.0 → 通常200ダメ、無条件ONで100ダメ）
	var sk_ew_actor := _make_skill("sk_ew_a", "炎弱点無視(発動者)")
	sk_ew_actor.base_power = 100
	sk_ew_actor.element_ids = PackedStringArray(["fire"])
	sk_ew_actor.ignore_element_weakness_actor_condition_id = always_id

	var sk_ew_target := _make_skill("sk_ew_t", "炎弱点無視(対象者)")
	sk_ew_target.base_power = 100
	sk_ew_target.element_ids = PackedStringArray(["fire"])
	sk_ew_target.ignore_element_weakness_target_condition_id = always_id

	# (3) 状態耐性無視: 発動者 & 対象者（毒耐性1.0 → 通常不付与、無条件ONで付与）
	var sk_sr_normal := _make_skill("sk_sr_n", "毒通常", BattleAction.ACTION_TYPE_BUFF_DEBUFF)
	sk_sr_normal.status_inflicts = Array([mk_inflict.call("poison", 1.0)], TYPE_OBJECT, &"StatusInflictEntry", null)

	var sk_sr_actor := _make_skill("sk_sr_a", "毒耐性無視(発動者)", BattleAction.ACTION_TYPE_BUFF_DEBUFF)
	sk_sr_actor.status_inflicts = Array([mk_inflict.call("poison", 1.0)], TYPE_OBJECT, &"StatusInflictEntry", null)
	sk_sr_actor.ignore_status_resist_actor_condition_id = always_id

	var sk_sr_target := _make_skill("sk_sr_t", "毒耐性無視(対象者)", BattleAction.ACTION_TYPE_BUFF_DEBUFF)
	sk_sr_target.status_inflicts = Array([mk_inflict.call("poison", 1.0)], TYPE_OBJECT, &"StatusInflictEntry", null)
	sk_sr_target.ignore_status_resist_target_condition_id = always_id

	# (4) 状態弱点無視: 発動者 & 対象者（毒弱点-1.0 + 基礎付与率0.5 → 通常1.0で確定、無条件ONで0.5。100回中、非確定なら無効化確認）
	# ※ 乱数に依存しないよう弱点倍率で付与率が1.0→0.0になるか確認するため、基礎付与率0.0では0のままなので、基礎付与率0.6・弱点-1.0(=1.2) vs 0.0確認の代わりに
	#    毒耐性1.0に対する状態弱点無視は影響しない(別枠)＆毒弱点-1.0(基礎0.4 -> 0.8 vs 0.4)で複数回テストする。
	var sk_sw_actor := _make_skill("sk_sw_a", "毒弱点無視(発動者)", BattleAction.ACTION_TYPE_BUFF_DEBUFF)
	sk_sw_actor.status_inflicts = Array([mk_inflict.call("poison", 0.5)], TYPE_OBJECT, &"StatusInflictEntry", null)
	sk_sw_actor.ignore_status_weakness_actor_condition_id = always_id

	var sk_sw_target := _make_skill("sk_sw_t", "毒弱点無視(対象者)", BattleAction.ACTION_TYPE_BUFF_DEBUFF)
	sk_sw_target.status_inflicts = Array([mk_inflict.call("poison", 0.5)], TYPE_OBJECT, &"StatusInflictEntry", null)
	sk_sw_target.ignore_status_weakness_target_condition_id = always_id

	var ally := _make_battler("ally_ig", "検証者", true, 500, 100)
	var e_res := _make_battler("e_res", "耐性敵", false, 2000, 10)
	e_res.element_resistances = { "fire": 0.5 }
	e_res.status_resistances = { "poison": 1.0 }
	var e_weak := _make_battler("e_weak", "弱点敵", false, 2000, 10)
	e_weak.element_resistances = { "fire": -1.0 }
	e_weak.status_resistances = { "poison": -1.0 }

	# condition_database を意図的に null にして「無条件ON」が DB 評価をスキップすることを確認
	var bm := _setup_manager(
		[sk_elem_normal, sk_er_actor, sk_er_target, sk_ew_actor, sk_ew_target, sk_sr_normal, sk_sr_actor, sk_sr_target, sk_sw_actor, sk_sw_target],
		[ally, e_res, e_weak]
	)
	bm.element_database = elem_db
	bm.status_effect_database = st_db
	bm.condition_database = null

	var wait_enemy := func(eid: int) -> BattleAction:
		var w := BattleAction.new()
		w.actor_id = eid
		w.action_type = BattleAction.ACTION_TYPE_WAIT
		return w

	# 属性耐性・弱点テスト
	bm.start_battle(Array([ally], TYPE_OBJECT, &"BattlerData", null), Array([e_res, e_weak], TYPE_OBJECT, &"BattlerData", null))
	await _step_until_command_or_end(bm)
	var st_r := bm.get_battler_state(2)
	var st_w := bm.get_battler_state(3)

	var hp0 := st_r.get_current_hp()
	await _submit_and_run(bm, sk_elem_normal.to_battle_action(1, PackedInt32Array([2])))
	_assert_eq_int(hp0 - st_r.get_current_hp(), 50, "通常時は炎耐性0.5で50ダメージ")
	await _submit_and_run(bm, wait_enemy.call(2))
	await _submit_and_run(bm, wait_enemy.call(3))

	hp0 = st_r.get_current_hp()
	await _submit_and_run(bm, sk_er_actor.to_battle_action(1, PackedInt32Array([2])))
	_assert_eq_int(hp0 - st_r.get_current_hp(), 100, "発動者属性耐性無視[無条件ON]はDBなしでも100ダメージ")
	await _submit_and_run(bm, wait_enemy.call(2))
	await _submit_and_run(bm, wait_enemy.call(3))

	hp0 = st_r.get_current_hp()
	await _submit_and_run(bm, sk_er_target.to_battle_action(1, PackedInt32Array([2])))
	_assert_eq_int(hp0 - st_r.get_current_hp(), 100, "対象者属性耐性無視[無条件ON]はDBなしでも100ダメージ")
	await _submit_and_run(bm, wait_enemy.call(2))
	await _submit_and_run(bm, wait_enemy.call(3))

	hp0 = st_w.get_current_hp()
	await _submit_and_run(bm, sk_elem_normal.to_battle_action(1, PackedInt32Array([3])))
	_assert_eq_int(hp0 - st_w.get_current_hp(), 200, "通常時は炎弱点-1.0で200ダメージ")
	await _submit_and_run(bm, wait_enemy.call(2))
	await _submit_and_run(bm, wait_enemy.call(3))

	hp0 = st_w.get_current_hp()
	await _submit_and_run(bm, sk_ew_actor.to_battle_action(1, PackedInt32Array([3])))
	_assert_eq_int(hp0 - st_w.get_current_hp(), 100, "発動者属性弱点無視[無条件ON]はDBなしでも100ダメージ")
	await _submit_and_run(bm, wait_enemy.call(2))
	await _submit_and_run(bm, wait_enemy.call(3))

	hp0 = st_w.get_current_hp()
	await _submit_and_run(bm, sk_ew_target.to_battle_action(1, PackedInt32Array([3])))
	_assert_eq_int(hp0 - st_w.get_current_hp(), 100, "対象者属性弱点無視[無条件ON]はDBなしでも100ダメージ")
	await _submit_and_run(bm, wait_enemy.call(2))
	await _submit_and_run(bm, wait_enemy.call(3))

	# 状態耐性無視テスト（毒耐性1.0）
	await _submit_and_run(bm, sk_sr_normal.to_battle_action(1, PackedInt32Array([2])))
	_assert_true(not st_r.has_status_effect("poison"), "通常時は毒耐性1.0の敵に毒付与されない")
	await _submit_and_run(bm, wait_enemy.call(2))
	await _submit_and_run(bm, wait_enemy.call(3))

	await _submit_and_run(bm, sk_sr_actor.to_battle_action(1, PackedInt32Array([2])))
	_assert_true(st_r.has_status_effect("poison"), "発動者状態耐性無視[無条件ON]で毒耐性1.0の敵に毒付与")
	st_r.remove_status_effect("poison")
	await _submit_and_run(bm, wait_enemy.call(2))
	await _submit_and_run(bm, wait_enemy.call(3))

	await _submit_and_run(bm, sk_sr_target.to_battle_action(1, PackedInt32Array([2])))
	_assert_true(st_r.has_status_effect("poison"), "対象者状態耐性無視[無条件ON]で毒耐性1.0の敵に毒付与")
	st_r.remove_status_effect("poison")
	await _submit_and_run(bm, wait_enemy.call(2))
	await _submit_and_run(bm, wait_enemy.call(3))

	# 状態弱点無視テスト（毒弱点-1.0 / 基礎付与率0.5 → 通常は 0.5*2=1.0 で毎回付与、無条件ONで0.5なので20回中に失敗が発生）
	var misses_a := 0
	var misses_t := 0
	for _trial in range(20):
		await _submit_and_run(bm, sk_sw_actor.to_battle_action(1, PackedInt32Array([3])))
		if not st_w.has_status_effect("poison"):
			misses_a += 1
		st_w.remove_status_effect("poison")
		await _submit_and_run(bm, wait_enemy.call(2))
		await _submit_and_run(bm, wait_enemy.call(3))
	for _trial in range(20):
		await _submit_and_run(bm, sk_sw_target.to_battle_action(1, PackedInt32Array([3])))
		if not st_w.has_status_effect("poison"):
			misses_t += 1
		st_w.remove_status_effect("poison")
		await _submit_and_run(bm, wait_enemy.call(2))
		await _submit_and_run(bm, wait_enemy.call(3))
	_assert_true(misses_a > 0, "発動者状態弱点無視[無条件ON]で毒弱点2倍が無視され基礎率0.5で失敗が発生 (misses=%d/20)" % misses_a)
	_assert_true(misses_t > 0, "対象者状態弱点無視[無条件ON]で毒弱点2倍が無視され基礎率0.5で失敗が発生 (misses=%d/20)" % misses_t)

	# 既存の汎用条件参照が引き続き動作することを確認
	var cond_lv5 := ConditionData.new()
	cond_lv5.condition_id = "cond_lv5"
	cond_lv5.level_min_enabled = true
	cond_lv5.level_min_value = 5
	var cond_db := ConditionDatabase.new()
	cond_db.conditions = Array([cond_lv5], TYPE_OBJECT, &"ConditionData", null)
	bm.condition_database = cond_db
	var sk_er_cond := _make_skill("sk_er_c", "条件付き耐性無視")
	sk_er_cond.base_power = 100
	sk_er_cond.element_ids = PackedStringArray(["fire"])
	sk_er_cond.ignore_element_resist_actor_condition_id = "cond_lv5"
	hp0 = st_r.get_current_hp()
	await _submit_and_run(bm, sk_er_cond.to_battle_action(1, PackedInt32Array([2])))
	_assert_eq_int(hp0 - st_r.get_current_hp(), 50, "通常の汎用条件(Lv5以上)はLv1で不成立→炎耐性有効(50ダメージ)")

	bm.queue_free()
	await process_frame


# ============================================================================
# 9. 仲間呼び時アイテム変化無効テスト
# ============================================================================
func _test_summon_disable_item_morph() -> void:
	print("--- 9. 仲間呼び時アイテム変化無効テスト ---")
	var it_gem := _make_skill("it_gem_m", "宝石", BattleAction.ACTION_TYPE_ITEM)
	var sk_morph := _make_skill("sk_morph_m", "アイテム変化", BattleAction.ACTION_TYPE_BUFF_DEBUFF)
	sk_morph.morph_target_to_item = true

	var pat_block := EnemyActionPattern.new()
	pat_block.action_kind = EnemyActionPattern.ENEMY_ACTION_SUMMON
	pat_block.summon_battler_id = "e_morph_target"
	_assert_true(not pat_block.summon_disable_item_morph, "summon_disable_item_morph のデフォルト値は false（互換維持）")
	pat_block.summon_disable_item_morph = true

	var pat_allow := EnemyActionPattern.new()
	pat_allow.action_kind = EnemyActionPattern.ENEMY_ACTION_SUMMON
	pat_allow.summon_battler_id = "e_morph_target"
	pat_allow.summon_disable_item_morph = false

	var ally := _make_battler("ally_m", "変化術師", true, 300, 50)
	var target_e := _make_battler("e_morph_target", "標的スライム", false, 200, 10)
	target_e.item_morph_items = Array([
		_make_drop_entry(DropItemEntry.REWARD_KIND_ITEM, "it_gem_m", 1, 1, false),
	], TYPE_OBJECT, &"DropItemEntry", null)

	var sum_block := _make_battler("sum_block", "制限召喚士", false, 200, 60)
	sum_block.action_patterns = Array([pat_block], TYPE_OBJECT, &"EnemyActionPattern", null)
	var sum_allow := _make_battler("sum_allow", "通常召喚士", false, 200, 60)
	sum_allow.action_patterns = Array([pat_allow], TYPE_OBJECT, &"EnemyActionPattern", null)

	# 9-A: フラグONの仲間呼びで出現した敵 → アイテム変化無効
	var bm1 := _setup_manager([it_gem, sk_morph], [ally, target_e, sum_block])
	bm1.start_battle(Array([ally], TYPE_OBJECT, &"BattlerData", null), Array([sum_block], TYPE_OBJECT, &"BattlerData", null))
	await _step_until_command_or_end(bm1)
	bm1.execute_enemy_ai_turn(2)
	await _step_until_command_or_end(bm1)
	var summoned_blocked := bm1.get_battler_state(3)
	_assert_true(summoned_blocked != null and summoned_blocked.is_item_morph_disabled(), "summon_disable_item_morph=true で召喚敵に無効フラグが引き継がれた")
	await _submit_and_run(bm1, sk_morph.to_battle_action(1, PackedInt32Array([3])))
	_assert_true(not summoned_blocked.is_escaped() and bm1.get_pending_loot_items().is_empty(), "アイテム変化無効の召喚敵は変化せずアイテムも獲得できない")
	bm1.queue_free()
	await process_frame

	# 9-B: フラグOFFの仲間呼びで出現した敵 → 通常どおりアイテム変化可能
	var bm2 := _setup_manager([it_gem, sk_morph], [ally, target_e, sum_allow])
	bm2.start_battle(Array([ally], TYPE_OBJECT, &"BattlerData", null), Array([sum_allow], TYPE_OBJECT, &"BattlerData", null))
	await _step_until_command_or_end(bm2)
	bm2.execute_enemy_ai_turn(2)
	await _step_until_command_or_end(bm2)
	var summoned_allowed := bm2.get_battler_state(3)
	_assert_true(summoned_allowed != null and not summoned_allowed.is_item_morph_disabled(), "summon_disable_item_morph=false の召喚敵は無効フラグが立たない")
	await _submit_and_run(bm2, sk_morph.to_battle_action(1, PackedInt32Array([3])))
	_assert_true(summoned_allowed.is_escaped() and int(bm2.get_pending_loot_items().get("it_gem_m", 0)) == 1, "フラグOFFの召喚敵は通常どおりアイテム変化する")
	bm2.queue_free()
	await process_frame
