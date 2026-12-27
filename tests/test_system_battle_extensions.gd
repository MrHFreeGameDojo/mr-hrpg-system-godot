extends SceneTree

## 既存システムの改善・拡張（戦闘判定・変化戦闘フィールド・再行動・リバースダメージ・DB項目追加）包括テスト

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


func _initialize() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	print("=== System & Battle Extensions Comprehensive Test ===")
	await _test_victory_draw_defeat_priority_and_leader_ko()
	await _test_troop_specific_victory_and_turn_limit_results()
	await _test_battle_field_constraints_and_expiry()
	await _test_skill_react_conditions()
	await _test_reverse_damage_and_popup_name()
	await _test_reflect_multipliers_and_zero_div_guard()
	await _test_critical_ignore_element_resist()
	await _test_system_db_ep_slip_caps_preemptive_post_recovery()
	await _test_atb_initial_variance_and_idle_cost()
	await _test_session_save_count_currency_max_gold_and_status_ui()
	await _test_editor_ui_smoke()

	print("=== Summary: PASS=%d, FAIL=%d ===" % [_pass_count, _fail_count])
	quit(0 if _fail_count == 0 else 1)


func _make_battler(id: String, dname: String, is_ally: bool, hp: int, atk: int = 20, def_v: int = 10, agi: int = 10) -> BattlerData:
	var b := BattlerData.new()
	b.battler_id = id
	b.display_name = dname
	b.is_ally = is_ally
	b.level = 1
	b.initial_level = 1
	b.max_level = 99
	b.max_hp = hp
	b.max_mp = 50
	b.max_tp = 100
	b.attack = atk
	b.defense = def_v
	b.magic_attack = atk
	b.magic_defense = def_v
	b.agility = agi
	b.hit_rate = 1.0
	b.evasion_rate = 0.0
	b.critical_rate = 0.0
	b.guard_rate = 0.0
	return b


func _step_bm(bm: BattleManager, max_steps: int = 30) -> void:
	for _i in range(max_steps):
		var st := bm.get_current_state()
		if st == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND \
				or st == BattleManager.BATTLE_STATE_VICTORY \
				or st == BattleManager.BATTLE_STATE_DEFEAT \
				or st == BattleManager.BATTLE_STATE_DRAW \
				or st == BattleManager.BATTLE_STATE_ABORTED \
				or st == BattleManager.BATTLE_STATE_ESCAPED:
			return
		await process_frame


func _new_bm(seed_val: int = 42) -> BattleManager:
	var bm := BattleManager.new()
	bm.auto_finish_presentation = true
	bm.set_random_seed(seed_val)
	root.add_child(bm)
	return bm


func _test_victory_draw_defeat_priority_and_leader_ko() -> void:
	print("--- 1. Win/Draw/Defeat priority & Leader KO ---")
	# 1a. 相打ち（反動ダメージで自滅しつつ敵全滅）→ 引き分け優先
	var bm := _new_bm(42)
	var sys := GameSystemDatabase.new()
	sys.agility_atb_variance = 0.0
	bm.game_system_database = sys

	var hero := _make_battler("hero", "勇者", true, 50, 100, 0, 20)
	var slime := _make_battler("slime", "スライム", false, 50, 10, 0, 5)
	var self_destruct := SkillData.new()
	self_destruct.skill_id = "sk_kamikaze"
	self_destruct.display_name = "相打ち斬り"
	self_destruct.action_type = SkillData.ACTION_TYPE_SKILL_PHYSICAL
	self_destruct.damage_type = BattleAction.DAMAGE_TYPE_PHYSICAL
	self_destruct.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	self_destruct.base_power = 200
	self_destruct.attack_power_multiplier = 0.0
	self_destruct.hp_damage_variance = 0.0
	self_destruct.hp_damage_drain_rate = -1.0 # 与ダメ100%反動で自滅
	self_destruct.success_rate = 1.0
	self_destruct.affected_by_hit_rate = false
	hero.skills = Array([self_destruct], TYPE_OBJECT, &"SkillData", null)

	bm.start_battle(
		Array([hero], TYPE_OBJECT, &"BattlerData", null),
		Array([slime], TYPE_OBJECT, &"BattlerData", null)
	)
	await _step_bm(bm)
	var enemy_ids := bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)
	var act := self_destruct.to_battle_action(bm.get_active_actor_id(), enemy_ids)
	bm.submit_action(act)
	await _step_bm(bm)
	_assert(bm.get_current_state() == BattleManager.BATTLE_STATE_DRAW, "敵味方同時全滅時は BATTLE_STATE_DRAW（引き分け）が最優先になる")

	# 1b. システムDB「戦闘敗北条件 = リーダー戦闘不能」で味方2人目が生存していても敗北
	var sys_leader := GameSystemDatabase.new()
	sys_leader.agility_atb_variance = 0.0
	sys_leader.battle_defeat_condition = BattleManager.BATTLE_DEFEAT_LEADER_KO
	bm.game_system_database = sys_leader

	var leader := _make_battler("leader", "リーダー", true, 30, 10, 0, 5)
	var ally2 := _make_battler("ally2", "仲間", true, 500, 10, 0, 5)
	var boss := _make_battler("boss", "ボス", false, 500, 100, 0, 30)
	bm.start_battle(
		Array([leader, ally2], TYPE_OBJECT, &"BattlerData", null),
		Array([boss], TYPE_OBJECT, &"BattlerData", null)
	)
	await _step_bm(bm)
	var boss_id := bm.get_active_actor_id()
	var leader_id := bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_PLAYER)[0]
	var ko_act := BattleAction.new()
	ko_act.actor_id = boss_id
	ko_act.action_type = BattleAction.ACTION_TYPE_SKILL_PHYSICAL
	ko_act.damage_type = BattleAction.DAMAGE_TYPE_PHYSICAL
	ko_act.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	ko_act.target_ids = PackedInt32Array([leader_id])
	ko_act.base_power = 200
	ko_act.attack_power_multiplier = 0.0
	ko_act.hp_damage_variance = 0.0
	ko_act.success_rate = 1.0
	ko_act.affected_by_hit_rate = false
	bm.submit_action(ko_act)
	await _step_bm(bm)
	_assert(bm.get_current_state() == BattleManager.BATTLE_STATE_DEFEAT, "戦闘敗北条件=リーダー戦闘不能時、仲間が生存していてもリーダー撃破で即敗北になる")
	bm.queue_free()
	await process_frame


func _test_troop_specific_victory_and_turn_limit_results() -> void:
	print("--- 2. Specific enemy victory & Turn limit 4 results ---")
	var bm := _new_bm(100)
	var sys := GameSystemDatabase.new()
	sys.agility_atb_variance = 0.0
	bm.game_system_database = sys

	# 2a. 指定敵の全滅（スロット0のボス撃破でスロット1の雑魚が残っていても勝利）
	var hero := _make_battler("hero", "勇者", true, 500, 200, 0, 50)
	var boss := _make_battler("boss", "ボス", false, 50, 10, 0, 5)
	var minion := _make_battler("minion", "手下", false, 999, 10, 0, 5)
	bm.set_troop_battle_rules(BattleManager.TROOP_VICTORY_SPECIFIC_ENEMIES, PackedInt32Array([0]), BattleManager.TROOP_TURN_RESULT_VICTORY, 0)
	bm.start_battle(
		Array([hero], TYPE_OBJECT, &"BattlerData", null),
		Array([boss, minion], TYPE_OBJECT, &"BattlerData", null)
	)
	bm.set_enemy_troop_slot_indices(PackedInt32Array([0, 1]))
	await _step_bm(bm)
	var e_ids := bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)
	var kill_boss := BattleAction.new()
	kill_boss.actor_id = bm.get_active_actor_id()
	kill_boss.action_type = BattleAction.ACTION_TYPE_SKILL_PHYSICAL
	kill_boss.damage_type = BattleAction.DAMAGE_TYPE_PHYSICAL
	kill_boss.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	kill_boss.target_ids = PackedInt32Array([e_ids[0]])
	kill_boss.base_power = 200
	kill_boss.attack_power_multiplier = 0.0
	kill_boss.hp_damage_variance = 0.0
	kill_boss.success_rate = 1.0
	kill_boss.affected_by_hit_rate = false
	bm.submit_action(kill_boss)
	await _step_bm(bm)
	_assert(bm.get_current_state() == BattleManager.BATTLE_STATE_VICTORY, "勝利条件=指定敵の全滅で対象スロット敵撃破時に他敵が残っていても勝利になる")

	# 2b. ターン経過での勝利判定（勝利 / 敗北 / 引き分け / 中断の4パターン）
	var cases := [
		{ "res": BattleManager.TROOP_TURN_RESULT_VICTORY, "expect": BattleManager.BATTLE_STATE_VICTORY, "label": "勝利" },
		{ "res": BattleManager.TROOP_TURN_RESULT_DEFEAT, "expect": BattleManager.BATTLE_STATE_DEFEAT, "label": "敗北" },
		{ "res": BattleManager.TROOP_TURN_RESULT_DRAW, "expect": BattleManager.BATTLE_STATE_DRAW, "label": "引き分け" },
		{ "res": BattleManager.TROOP_TURN_RESULT_ABORT, "expect": BattleManager.BATTLE_STATE_ABORTED, "label": "中断" },
	]
	for c in cases:
		bm.clear_troop_battle_rules()
		bm.set_troop_battle_rules(BattleManager.TROOP_VICTORY_ALL_ENEMIES, PackedInt32Array(), int(c["res"]), 2)
		bm.start_battle(
			Array([_make_battler("h", "勇者", true, 500, 10, 0, 20)], TYPE_OBJECT, &"BattlerData", null),
			Array([_make_battler("e", "敵", false, 500, 10, 0, 10)], TYPE_OBJECT, &"BattlerData", null)
		)
		# 2ターン分の行動を待機で消化
		for _step in range(10):
			await _step_bm(bm)
			if bm.get_current_state() != BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND:
				break
			var wait_act := BattleAction.new()
			wait_act.actor_id = bm.get_active_actor_id()
			wait_act.action_type = BattleAction.ACTION_TYPE_WAIT
			wait_act.target_scope = SkillData.TARGET_SCOPE_SELF
			bm.submit_action(wait_act)
		_assert(bm.get_current_state() == int(c["expect"]), "ターン経過判定(2ターン)=%s が期待ステート(%d)で終了する" % [str(c["label"]), int(c["expect"])])
	bm.queue_free()
	await process_frame


func _test_battle_field_constraints_and_expiry() -> void:
	print("--- 3. Battle Field constraints (9 ignored items) & turn-end expiry ---")
	var bm := _new_bm(77)
	var sys := GameSystemDatabase.new()
	sys.agility_atb_variance = 0.0
	bm.game_system_database = sys

	# 無視すべき9項目をすべて盛った状態異常を「変化戦闘フィールド」として設定
	var st_db := StatusEffectDatabase.new()
	var sub_st := StatusEffectData.new()
	sub_st.status_id = "st_sub"
	sub_st.display_name = "同時付与ダミー"
	sub_st.min_duration = 3
	sub_st.max_duration = 3

	var field_st := StatusEffectData.new()
	field_st.status_id = "field_fire"
	field_st.display_name = "灼熱フィールド"
	field_st.min_duration = 2
	field_st.max_duration = 2
	field_st.instant_death_mode = StatusEffectData.INSTANT_DEATH_KO # 無視されるべき
	field_st.action_restriction = StatusEffectData.ACTION_RESTRICTION_CANNOT_ACT # 無視されるべき
	field_st.action_restriction_chance = 1.0
	field_st.reset_atb_on_apply = true # 無視されるべき
	field_st.auto_revive_enabled = true # 無視されるべき
	var sim_entry := StatusInflictEntry.new()
	sim_entry.status_id = "st_sub"
	sim_entry.chance = 1.0
	field_st.simultaneous_status_inflicts = Array([sim_entry], TYPE_OBJECT, &"StatusInflictEntry", null)
	field_st.on_manual_remove_status_inflicts = Array([sim_entry], TYPE_OBJECT, &"StatusInflictEntry", null)
	field_st.on_auto_remove_status_inflicts = Array([sim_entry], TYPE_OBJECT, &"StatusInflictEntry", null)
	var prof := StatModifierProfile.new()
	prof.attack_flat = 50
	field_st.stat_changes = prof

	st_db.status_effects = Array([field_st, sub_st], TYPE_OBJECT, &"StatusEffectData", null)
	bm.status_effect_database = st_db

	var field_skill := SkillData.new()
	field_skill.skill_id = "sk_field"
	field_skill.display_name = "フィールド展開"
	field_skill.action_type = SkillData.ACTION_TYPE_BUFF_DEBUFF
	field_skill.target_scope = SkillData.TARGET_SCOPE_SELF
	field_skill.battle_field_status_id = "field_fire"
	field_skill.success_rate = 1.0
	field_skill.affected_by_hit_rate = false

	var hero := _make_battler("hero", "勇者", true, 500, 30, 10, 30)
	var enemy := _make_battler("enemy", "敵", false, 500, 20, 10, 10)
	bm.start_battle(
		Array([hero], TYPE_OBJECT, &"BattlerData", null),
		Array([enemy], TYPE_OBJECT, &"BattlerData", null)
	)
	await _step_bm(bm)
	var hero_id := bm.get_active_actor_id()
	var enemy_id := bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0]
	var h_state := bm.get_battler_state(hero_id)
	var e_state := bm.get_battler_state(enemy_id)
	_assert(h_state.get_effective_attack() == 30 and e_state.get_effective_attack() == 20, "フィールド展開前の攻撃力は元値(30 / 20)")

	bm.submit_action(field_skill.to_battle_action(hero_id, PackedInt32Array([hero_id])))
	await _step_bm(bm)
	_assert(bm.get_active_battle_field_id() == "field_fire" and bm.get_active_battle_field_turns() == 2, "変化戦闘フィールドが2ターンで展開される")
	_assert(h_state.is_alive() and e_state.is_alive(), "変化戦闘フィールドの即死状態は無視され敵味方とも生存する")
	_assert(not h_state.has_status_effect("st_sub") and not e_state.has_status_effect("st_sub"), "変化戦闘フィールドの同時付与状態は無視される")
	_assert(h_state.get_effective_attack() == 80 and e_state.get_effective_attack() == 70, "変化戦闘フィールドの能力値変化(+50)が敵味方全員へ適用される")

	# 敵が行動制限(行動不能)を無視してコマンド要求状態に到達することを確認
	_assert(bm.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND and bm.get_active_actor_id() == enemy_id, "変化戦闘フィールドの行動制限は無視され通常通りコマンド選択に入る")

	# 1ターン目終了（敵待機）→ 残り1ターン
	var w1 := BattleAction.new()
	w1.actor_id = enemy_id
	w1.action_type = BattleAction.ACTION_TYPE_WAIT
	bm.submit_action(w1)
	await _step_bm(bm)
	_assert(bm.get_active_battle_field_turns() == 1, "1ターン目終了時にフィールド残りターンが1に減算される")

	# 2ターン目（勇者・敵とも待機）→ 2ターン目終了時に自動解除
	for _a in range(2):
		var wa := BattleAction.new()
		wa.actor_id = bm.get_active_actor_id()
		wa.action_type = BattleAction.ACTION_TYPE_WAIT
		bm.submit_action(wa)
		await _step_bm(bm)
	_assert(bm.get_active_battle_field_id().is_empty() and bm.get_active_battle_field_turns() == 0, "2ターン目終了時に変化戦闘フィールドが自動解除される")
	_assert(h_state.get_effective_attack() == 30 and e_state.get_effective_attack() == 20, "フィールド解除後に敵味方の攻撃力が元(30 / 20)に戻る")
	_assert(not h_state.has_status_effect("st_sub") and not e_state.has_status_effect("st_sub"), "フィールド自動解除時の解除時付与状態も無視される")
	bm.queue_free()
	await process_frame


func _test_skill_react_conditions() -> void:
	print("--- 4. Skill react conditions (defeat / weakness / critical) ---")
	var bm := _new_bm(99)
	var sys := GameSystemDatabase.new()
	sys.agility_atb_variance = 0.0
	bm.game_system_database = sys

	var elem_db := ElementDatabase.new()
	var fire := ElementData.new()
	fire.element_id = "fire"
	fire.display_name = "炎"
	elem_db.elements = Array([fire], TYPE_OBJECT, &"ElementData", null)
	bm.element_database = elem_db

	var result_holder := { "last": {} }
	bm.action_executed.connect(func(res: Dictionary) -> void:
		result_holder["last"] = res
	)

	var hero := _make_battler("hero", "勇者", true, 500, 100, 10, 50)
	var e1 := _make_battler("e1", "雑魚1", false, 50, 10, 0, 5)
	var e2 := _make_battler("e2", "弱点敵", false, 500, 10, 0, 5)
	e2.element_resistances = { "fire": -0.5 } # 炎弱点 (1.5倍)

	bm.start_battle(
		Array([hero], TYPE_OBJECT, &"BattlerData", null),
		Array([e1, e2], TYPE_OBJECT, &"BattlerData", null)
	)
	await _step_bm(bm)
	var hero_id := bm.get_active_actor_id()
	var e_ids := bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)

	# 4a. 敵撃破時再行動
	var sk_defeat := SkillData.new()
	sk_defeat.skill_id = "sk_defeat"
	sk_defeat.action_type = SkillData.ACTION_TYPE_SKILL_PHYSICAL
	sk_defeat.damage_type = BattleAction.DAMAGE_TYPE_PHYSICAL
	sk_defeat.base_power = 200
	sk_defeat.attack_power_multiplier = 0.0
	sk_defeat.hp_damage_variance = 0.0
	sk_defeat.success_rate = 1.0
	sk_defeat.affected_by_hit_rate = false
	sk_defeat.react_on_enemy_defeat = true
	bm.submit_action(sk_defeat.to_battle_action(hero_id, PackedInt32Array([e_ids[0]])))
	await _step_bm(bm)
	_assert(bool((result_holder["last"] as Dictionary).get("react_triggered", false)), "敵撃破時再行動スキルで敵撃破時に react_triggered=true になる")
	_assert(bm.get_active_actor_id() == hero_id, "敵撃破時再行動で同じ勇者が連続してコマンド入力になる")

	# 4b. 弱点突いたら再行動
	var sk_weak := SkillData.new()
	sk_weak.skill_id = "sk_weak"
	sk_weak.action_type = SkillData.ACTION_TYPE_SKILL_MAGIC
	sk_weak.damage_type = BattleAction.DAMAGE_TYPE_MAGIC
	sk_weak.base_power = 30
	sk_weak.attack_power_multiplier = 0.0
	sk_weak.hp_damage_variance = 0.0
	sk_weak.success_rate = 1.0
	sk_weak.affected_by_hit_rate = false
	sk_weak.element_ids = PackedStringArray(["fire"])
	sk_weak.react_on_weakness = true
	bm.submit_action(sk_weak.to_battle_action(hero_id, PackedInt32Array([e_ids[1]])))
	await _step_bm(bm)
	_assert(bool((result_holder["last"] as Dictionary).get("react_triggered", false)), "弱点突いたら再行動スキルで弱点命中時に react_triggered=true になる")
	_assert(bm.get_active_actor_id() == hero_id, "弱点再行動で同じ勇者が連続してコマンド入力になる")

	# 4c. 会心時再行動
	var sk_crit := SkillData.new()
	sk_crit.skill_id = "sk_crit"
	sk_crit.action_type = SkillData.ACTION_TYPE_SKILL_PHYSICAL
	sk_crit.damage_type = BattleAction.DAMAGE_TYPE_PHYSICAL
	sk_crit.base_power = 20
	sk_crit.attack_power_multiplier = 0.0
	sk_crit.hp_damage_variance = 0.0
	sk_crit.success_rate = 1.0
	sk_crit.affected_by_hit_rate = false
	sk_crit.can_critical = true
	sk_crit.skill_critical_rate = 1.0
	sk_crit.react_on_critical = true
	bm.submit_action(sk_crit.to_battle_action(hero_id, PackedInt32Array([e_ids[1]])))
	await _step_bm(bm)
	_assert(bool((result_holder["last"] as Dictionary).get("react_triggered", false)), "会心時再行動スキルでクリティカル時に react_triggered=true になる")
	_assert(bm.get_active_actor_id() == hero_id, "会心再行動で同じ勇者が連続してコマンド入力になる")
	bm.queue_free()
	await process_frame


func _test_reverse_damage_and_popup_name() -> void:
	print("--- 5. Reverse damage & Status popup_display_name ---")
	var st_rev := StatusEffectData.new()
	st_rev.status_id = "st_reverse"
	st_rev.display_name = "反転状態"
	st_rev.popup_display_name = "リバース!"
	var rev_prof := StatModifierProfile.new()
	rev_prof.reverse_damage = true
	st_rev.stat_changes = rev_prof
	_assert(st_rev.popup_display_name == "リバース!", "状態異常のポップアップ表示名(popup_display_name)が保持される")

	var bm := _new_bm(55)
	var sys := GameSystemDatabase.new()
	sys.agility_atb_variance = 0.0
	bm.game_system_database = sys

	var hero := _make_battler("hero", "勇者", true, 200, 50, 0, 30)
	var enemy := _make_battler("enemy", "敵", false, 200, 50, 0, 10)
	bm.start_battle(
		Array([hero], TYPE_OBJECT, &"BattlerData", null),
		Array([enemy], TYPE_OBJECT, &"BattlerData", null)
	)
	await _step_bm(bm)
	var hero_id := bm.get_active_actor_id()
	var enemy_id := bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0]
	var e_state := bm.get_battler_state(enemy_id)
	e_state.apply_damage(100) # HP 200 -> 100
	e_state.add_or_refresh_status_effect(st_rev, 5, false)
	_assert(e_state.has_reverse_damage(), "リバースダメージ状態が付与されると has_reverse_damage()=true")

	# 攻撃スキル(基礎威力40) → リバースにより回復(+40)へ反転
	var atk_act := BattleAction.new()
	atk_act.actor_id = hero_id
	atk_act.action_type = BattleAction.ACTION_TYPE_SKILL_PHYSICAL
	atk_act.damage_type = BattleAction.DAMAGE_TYPE_PHYSICAL
	atk_act.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	atk_act.target_ids = PackedInt32Array([enemy_id])
	atk_act.base_power = 40
	atk_act.attack_power_multiplier = 0.0
	atk_act.hp_damage_variance = 0.0
	atk_act.success_rate = 1.0
	atk_act.affected_by_hit_rate = false
	bm.submit_action(atk_act)
	await _step_bm(bm)
	_assert(e_state.get_current_hp() == 140, "リバースダメージ対象への攻撃(40)が回復(+40)へ反転する (HP=%d)" % e_state.get_current_hp())

	# 敵を待機させて次の勇者ターンで回復スキル(基礎威力50)を敵へ撃つ → ダメージ(-50)へ反転
	var ew := BattleAction.new()
	ew.actor_id = bm.get_active_actor_id()
	ew.action_type = BattleAction.ACTION_TYPE_WAIT
	bm.submit_action(ew)
	await _step_bm(bm)

	var heal_act := BattleAction.new()
	heal_act.actor_id = bm.get_active_actor_id()
	heal_act.action_type = BattleAction.ACTION_TYPE_HEAL
	heal_act.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	heal_act.target_ids = PackedInt32Array([enemy_id])
	heal_act.base_power = 50
	heal_act.attack_power_multiplier = 0.0
	heal_act.hp_damage_variance = 0.0
	heal_act.success_rate = 1.0
	heal_act.affected_by_hit_rate = false
	bm.submit_action(heal_act)
	await _step_bm(bm)
	_assert(e_state.get_current_hp() == 90, "リバースダメージ対象への回復(50)がダメージ(-50)へ反転する (HP=%d)" % e_state.get_current_hp())
	bm.queue_free()
	await process_frame


func _test_reflect_multipliers_and_zero_div_guard() -> void:
	print("--- 6. Reflect multipliers (0.5 -> 2x ally->enemy / 0.5x enemy->ally) & 0 guard ---")
	var bm := _new_bm(66)
	var sys := GameSystemDatabase.new()
	sys.agility_atb_variance = 0.0
	sys.reflect_multiplier_physical = 0.5
	sys.reflect_multiplier_magic = 0.5
	sys.reflect_multiplier_other = 0.0 # ゼロ除算ガード検証用
	bm.game_system_database = sys

	var hero := _make_battler("hero", "勇者", true, 500, 10, 0, 30)
	var enemy := _make_battler("enemy", "敵", false, 500, 10, 0, 10)
	var refl_prof := StatModifierProfile.new()
	refl_prof.physical_damage_reflect_rate = 1.0 # 100%物理ダメージ反射
	refl_prof.magic_skill_reflect_rate = 1.0     # 100%魔法スキル反射

	# 6a. 敵→味方への物理ダメージ反射: 0.5倍（100ダメージ与えたら50反射）
	bm.start_battle(
		Array([hero], TYPE_OBJECT, &"BattlerData", null),
		Array([enemy], TYPE_OBJECT, &"BattlerData", null)
	)
	await _step_bm(bm)
	var hero_id := bm.get_active_actor_id()
	var enemy_id := bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0]
	var h_st := bm.get_battler_state(hero_id)
	var e_st := bm.get_battler_state(enemy_id)
	h_st.add_equipment_profile(refl_prof)
	e_st.add_equipment_profile(refl_prof)

	var phys_act := BattleAction.new()
	phys_act.actor_id = hero_id
	phys_act.action_type = BattleAction.ACTION_TYPE_SKILL_PHYSICAL
	phys_act.damage_type = BattleAction.DAMAGE_TYPE_PHYSICAL
	phys_act.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	phys_act.target_ids = PackedInt32Array([enemy_id])
	phys_act.base_power = 100
	phys_act.attack_power_multiplier = 0.0
	phys_act.hp_damage_variance = 0.0
	phys_act.success_rate = 1.0
	phys_act.affected_by_hit_rate = false
	bm.submit_action(phys_act)
	await _step_bm(bm)
	_assert(h_st.get_current_hp() == 450, "物理反射倍率0.5時、敵→味方のダメージ反射が半減(50)される (HP=%d)" % h_st.get_current_hp())

	# 6b. 味方→敵への魔法スキル反射: 1/0.5 = 2.0倍（敵の威力100魔法が反射されて敵に200ダメージ）
	var e_hp_before := e_st.get_current_hp()
	var mag_act := BattleAction.new()
	mag_act.actor_id = enemy_id
	mag_act.action_type = BattleAction.ACTION_TYPE_SKILL_MAGIC
	mag_act.damage_type = BattleAction.DAMAGE_TYPE_MAGIC
	mag_act.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	mag_act.target_ids = PackedInt32Array([hero_id])
	mag_act.base_power = 100
	mag_act.attack_power_multiplier = 0.0
	mag_act.hp_damage_variance = 0.0
	mag_act.success_rate = 1.0
	mag_act.affected_by_hit_rate = false
	bm.submit_action(mag_act)
	await _step_bm(bm)
	_assert(e_st.get_current_hp() == e_hp_before - 200, "魔法反射倍率0.5時、味方→敵のスキル反射が2倍(200)になる (差分=%d)" % (e_hp_before - e_st.get_current_hp()))

	# 6c. 反射倍率 0.0 指定時のゼロ除算ガード検証（物理倍率を0.0に変更して反射してもクラッシュせず反射ダメ0）
	sys.reflect_multiplier_physical = 0.0
	bm.apply_game_system_settings()
	var h_hp_before_zero := h_st.get_current_hp()
	var e_hp_before_zero := e_st.get_current_hp()
	# 勇者ターンで待機し、敵から勇者へ物理100（味方→敵反射は 1/0.0 だが0ガードでダメージ0）
	var hw := BattleAction.new()
	hw.actor_id = bm.get_active_actor_id()
	hw.action_type = BattleAction.ACTION_TYPE_WAIT
	bm.submit_action(hw)
	await _step_bm(bm)

	var enemy_phys := BattleAction.new()
	enemy_phys.actor_id = bm.get_active_actor_id()
	enemy_phys.action_type = BattleAction.ACTION_TYPE_SKILL_PHYSICAL
	enemy_phys.damage_type = BattleAction.DAMAGE_TYPE_PHYSICAL
	enemy_phys.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	enemy_phys.target_ids = PackedInt32Array([hero_id])
	enemy_phys.base_power = 100
	enemy_phys.attack_power_multiplier = 0.0
	enemy_phys.hp_damage_variance = 0.0
	enemy_phys.success_rate = 1.0
	enemy_phys.affected_by_hit_rate = false
	bm.submit_action(enemy_phys)
	await _step_bm(bm)
	_assert(h_st.get_current_hp() == h_hp_before_zero - 100 and e_st.get_current_hp() == e_hp_before_zero, "反射倍率0.0指定時にゼロ除算せず反射ダメージ0で安全に処理される")
	bm.queue_free()
	await process_frame


func _test_critical_ignore_element_resist() -> void:
	print("--- 7. Critical ignore element resist (keeps weakness) ---")
	var bm := _new_bm(77)
	var sys := GameSystemDatabase.new()
	sys.agility_atb_variance = 0.0
	sys.critical_ignore_element_resist = true
	bm.game_system_database = sys

	var elem_db := ElementDatabase.new()
	var fire := ElementData.new()
	fire.element_id = "fire"
	var ice := ElementData.new()
	ice.element_id = "ice"
	elem_db.elements = Array([fire, ice], TYPE_OBJECT, &"ElementData", null)
	bm.element_database = elem_db

	var hero := _make_battler("hero", "勇者", true, 500, 10, 0, 30)
	var enemy := _make_battler("enemy", "属性敵", false, 1000, 10, 0, 5)
	enemy.element_resistances = { "fire": 0.5, "ice": -0.5 } # 炎半減(0.5倍)、氷弱点(1.5倍)

	bm.start_battle(
		Array([hero], TYPE_OBJECT, &"BattlerData", null),
		Array([enemy], TYPE_OBJECT, &"BattlerData", null)
	)
	await _step_bm(bm)
	var hero_id := bm.get_active_actor_id()
	var enemy_id := bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0]
	var e_st := bm.get_battler_state(enemy_id)

	# 炎クリティカル: 固定ダメージ100 * 耐性無視(1.0) = 100（新ダメージ計算式では固定ダメージは会心倍率対象外）
	var fire_crit := BattleAction.new()
	fire_crit.actor_id = hero_id
	fire_crit.action_type = BattleAction.ACTION_TYPE_SKILL_PHYSICAL
	fire_crit.damage_type = BattleAction.DAMAGE_TYPE_PHYSICAL
	fire_crit.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	fire_crit.target_ids = PackedInt32Array([enemy_id])
	fire_crit.base_power = 100
	fire_crit.attack_power_multiplier = 0.0
	fire_crit.hp_damage_variance = 0.0
	fire_crit.success_rate = 1.0
	fire_crit.affected_by_hit_rate = false
	fire_crit.can_critical = true
	fire_crit.skill_critical_rate = 1.0
	fire_crit.element_ids = PackedStringArray(["fire"])
	bm.submit_action(fire_crit)
	await _step_bm(bm)
	_assert(e_st.get_current_hp() == 900, "クリティカル時属性耐性無視ONで半減耐性を無視し100ダメージ (HP=%d)" % e_st.get_current_hp())

	# 敵待機 → 氷弱点クリティカル: 固定ダメージ100 * 弱点1.5 = 150
	var ew := BattleAction.new()
	ew.actor_id = bm.get_active_actor_id()
	ew.action_type = BattleAction.ACTION_TYPE_WAIT
	bm.submit_action(ew)
	await _step_bm(bm)

	var ice_crit := BattleAction.new()
	ice_crit.actor_id = bm.get_active_actor_id()
	ice_crit.action_type = BattleAction.ACTION_TYPE_SKILL_PHYSICAL
	ice_crit.damage_type = BattleAction.DAMAGE_TYPE_PHYSICAL
	ice_crit.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	ice_crit.target_ids = PackedInt32Array([enemy_id])
	ice_crit.base_power = 100
	ice_crit.attack_power_multiplier = 0.0
	ice_crit.hp_damage_variance = 0.0
	ice_crit.success_rate = 1.0
	ice_crit.affected_by_hit_rate = false
	ice_crit.can_critical = true
	ice_crit.skill_critical_rate = 1.0
	ice_crit.element_ids = PackedStringArray(["ice"])
	bm.submit_action(ice_crit)
	await _step_bm(bm)
	_assert(e_st.get_current_hp() == 750, "クリティカル時属性耐性無視ONでも弱点(1.5倍)は維持され150ダメージ (HP=%d)" % e_st.get_current_hp())
	bm.queue_free()
	await process_frame


func _test_system_db_ep_slip_caps_preemptive_post_recovery() -> void:
	print("--- 8. SystemDB EP toggle, slip KO, stat caps, preemptive min/max, post-battle recovery ---")
	var sys := GameSystemDatabase.new()
	sys.agility_atb_variance = 0.0

	# 8a. 装備EP制有効フラグ
	var hero := _make_battler("h", "勇者", true, 500, 300, 100, 50)
	hero.base_ep = 5
	hero.custom_stat_1 = 999
	var st := BattlerState.new()
	st.initialize_from_data(hero, 1, BattleManager.BATTLE_TEAM_PLAYER)
	st.set_game_system_database(sys)

	var heavy_eq := EquipmentData.new()
	heavy_eq.equipment_id = "eq_heavy"
	heavy_eq.required_ep = 50
	heavy_eq.equipable_slot_ids = PackedStringArray(["weapon"])
	sys.use_equipment_ep = true
	_assert(not st.can_equip("weapon", heavy_eq), "装備EP制ON時はEP超過装備を装備できない")
	sys.use_equipment_ep = false
	_assert(st.can_equip("weapon", heavy_eq), "装備EP制OFF時はEP超過装備でも装備できる")

	# 8b. 能力値上限12種
	sys.stat_cap_max_hp = 250
	sys.stat_cap_attack = 120
	sys.stat_cap_custom_1 = 55
	_assert(st.get_max_hp() == 250, "能力値上限(最大HP=250)が適用される (got=%d)" % st.get_max_hp())
	_assert(st.get_effective_attack() == 120, "能力値上限(攻撃力=120)が適用される (got=%d)" % st.get_effective_attack())
	_assert(st.get_effective_custom_stat_1() == 55, "能力値上限(カスタム1=55)が適用される (got=%d)" % st.get_effective_custom_stat_1())

	# 8c. 先制攻撃率下限/上限・不意打ち率下限/上限（小数点4桁）
	var bm := _new_bm(88)
	sys.preemptive_strike_enabled = true
	sys.base_preemptive_rate = 0.0100
	sys.preemptive_rate_min = 0.1234
	sys.preemptive_rate_max = 0.4567
	sys.base_surprise_rate = 0.9000
	sys.surprise_rate_min = 0.0500
	sys.surprise_rate_max = 0.3456
	bm.game_system_database = sys
	bm.start_battle(
		Array([hero], TYPE_OBJECT, &"BattlerData", null),
		Array([_make_battler("e", "敵", false, 500, 10, 0, 5)], TYPE_OBJECT, &"BattlerData", null)
	)
	_assert(absf(bm.get_effective_preemptive_rate() - 0.1234) < 0.0001, "先制攻撃率下限(0.1234)が小数点4桁でクランプされる")
	_assert(absf(bm.get_effective_surprise_rate() - 0.3456) < 0.0001, "不意打ち率上限(0.3456)が小数点4桁でクランプされる")

	# 8d. スリップダメージ戦闘不能許可 OFF→HP1生存 / ON→戦闘不能
	sys.allow_slip_damage_ko = false
	var poison := StatusEffectData.new()
	poison.status_id = "st_poison"
	poison.min_duration = 5
	poison.max_duration = 5
	var pp := StatModifierProfile.new()
	pp.hp_regen_flat = -999
	poison.stat_changes = pp

	bm.start_battle(
		Array([_make_battler("h2", "勇者", true, 100, 10, 0, 30)], TYPE_OBJECT, &"BattlerData", null),
		Array([_make_battler("e2", "敵", false, 100, 10, 0, 5)], TYPE_OBJECT, &"BattlerData", null)
	)
	await _step_bm(bm)
	var h2_id := bm.get_active_actor_id()
	var h2_st := bm.get_battler_state(h2_id)
	h2_st.add_or_refresh_status_effect(poison, 5, false)
	var w_act := BattleAction.new()
	w_act.actor_id = h2_id
	w_act.action_type = BattleAction.ACTION_TYPE_WAIT
	bm.submit_action(w_act)
	await _step_bm(bm)
	_assert(h2_st.is_alive() and h2_st.get_current_hp() == 1, "スリップダメージ戦闘不能許可OFF時はHP1で生存する (HP=%d)" % h2_st.get_current_hp())

	# 敵待機 → 許可ONにして再度行動終了 → 戦闘不能になる
	sys.allow_slip_damage_ko = true
	var ew2 := BattleAction.new()
	ew2.actor_id = bm.get_active_actor_id()
	ew2.action_type = BattleAction.ACTION_TYPE_WAIT
	bm.submit_action(ew2)
	await _step_bm(bm)
	var w_act2 := BattleAction.new()
	w_act2.actor_id = bm.get_active_actor_id()
	w_act2.action_type = BattleAction.ACTION_TYPE_WAIT
	bm.submit_action(w_act2)
	await _step_bm(bm)
	_assert(not h2_st.is_alive() and bm.get_current_state() == BattleManager.BATTLE_STATE_DEFEAT, "スリップダメージ戦闘不能許可ON時はスリップダメージで戦闘不能になる")

	# 8e. 戦闘後回復（システムDB: 蘇生+HP全回復+MP全回復）
	sys.post_battle_recover_revive = true
	sys.post_battle_recover_hp = true
	sys.post_battle_recover_mp = true
	bm.apply_post_battle_difficulty_recovery()
	_assert(h2_st.is_alive() and h2_st.get_current_hp() == h2_st.get_max_hp() and h2_st.get_current_mp() == h2_st.get_max_mp(), "難易度未設定時にシステムDBの戦闘後回復（蘇生・HP全回復・MP全回復）が適用される")
	bm.queue_free()
	await process_frame


func _test_atb_initial_variance_and_idle_cost() -> void:
	print("--- 9. ATB initial_atb, variance, idle_action_atb_cost_modifier ---")
	var bm := _new_bm(91)
	var sys := GameSystemDatabase.new()
	sys.battle_mode = BattleManager.BATTLE_MODE_ATB
	sys.atb_speed_scale = 10.0
	sys.initial_atb = 45.0
	sys.agility_atb_variance = 0.0
	sys.idle_action_atb_cost_modifier = -0.5 # 無行動時消費半減 → ゲージ+50残る
	bm.game_system_database = sys

	var h := _make_battler("h", "勇者", true, 200, 10, 0, 50)
	var e := _make_battler("e", "敵", false, 200, 10, 0, 10)
	bm.start_battle(
		Array([h], TYPE_OBJECT, &"BattlerData", null),
		Array([e], TYPE_OBJECT, &"BattlerData", null)
	)
	var h_st := bm.get_battler_state(bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_PLAYER)[0])
	_assert(absf(h_st.get_atb_gauge() - 45.0) < 0.01, "ATB開始時に初期ATB(45.0)が設定される (got=%.2f)" % h_st.get_atb_gauge())

	# ゲージ満タンまで進めて待機（無行動）
	for _t in range(120):
		if bm.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND:
			break
		await process_frame
	var wait_a := BattleAction.new()
	wait_a.actor_id = bm.get_active_actor_id()
	wait_a.action_type = BattleAction.ACTION_TYPE_WAIT
	bm.submit_action(wait_a)
	await process_frame # EXECUTE
	_assert(absf(h_st.get_atb_gauge() - 50.0) < 0.01, "無行動時消費ATB=-0.5で待機後の残ATBが50.0になる (got=%.2f)" % h_st.get_atb_gauge())

	# 無行動時消費ATB=+0.5（1.5倍消費 → -50.0）検証
	sys.idle_action_atb_cost_modifier = 0.5
	bm.apply_game_system_settings()
	for _t in range(120):
		if bm.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND and bm.get_active_actor_id() == h_st.get_instance_id():
			break
		if bm.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND:
			var ew := BattleAction.new()
			ew.actor_id = bm.get_active_actor_id()
			ew.action_type = BattleAction.ACTION_TYPE_WAIT
			bm.submit_action(ew)
		await process_frame
	var wait_b := BattleAction.new()
	wait_b.actor_id = h_st.get_instance_id()
	wait_b.action_type = BattleAction.ACTION_TYPE_WAIT
	bm.submit_action(wait_b)
	await process_frame
	_assert(absf(h_st.get_atb_gauge() - (-50.0)) < 0.01, "無行動時消費ATB=+0.5で待機後のATBが-50.0（1.5倍消費）になる (got=%.2f)" % h_st.get_atb_gauge())
	bm.queue_free()
	await process_frame


func _test_session_save_count_currency_max_gold_and_status_ui() -> void:
	print("--- 10. Save count (4..100), currency unit, max gold, status screen UI ---")
	var session := MapRuntimeSession.new()
	session.initialize_from_databases(false)
	if session.system_db == null:
		session.system_db = GameSystemDatabase.new()

	session.system_db.save_file_count = 1
	_assert(session.get_save_slot_count() == 4, "セーブファイル数下限クランプ(4)が機能する")
	session.system_db.save_file_count = 150
	_assert(session.get_save_slot_count() == 100, "セーブファイル数上限クランプ(100)が機能する")
	session.system_db.save_file_count = 20
	_assert(session.get_save_slot_count() == 20, "セーブファイル数(20)がセッションから参照できる")

	session.system_db.currency_unit = "ゼニー"
	_assert(session.get_currency_unit() == "ゼニー", "お金の単位カスタム設定が取得できる")

	session.system_db.max_gold = 1234
	session.gold = 0
	session.add_gold(5000)
	_assert(session.gold == 1234, "所持金上限(1234)で add_gold がクランプされる (got=%d)" % session.gold)

	_assert(DatabaseStorage.get_res_gameover_dir().ends_with("graphics/gameover/"), "get_res_gameover_dir が graphics/gameover/ を返す")
	_assert(DatabaseStorage.get_user_gameover_dir().ends_with("graphics/gameover/"), "get_user_gameover_dir が graphics/gameover/ を返す")
	var charapic_list := DatabaseStorage.list_graphics_subdir_paths("charapic")
	_assert(not charapic_list.is_empty(), "list_graphics_subdir_paths('charapic') で立ち絵一覧を取得できる (count=%d)" % charapic_list.size())
	_assert(charapic_list[0].to_lower().contains("/charapic/"), "取得した立ち絵パスが charapic フォルダ配下である")

	session.system_db.gameover_image_path = "res://resources/rtp/standard/graphics/window/Window.png"
	var go_tex := DatabaseStorage.resolve_graphics_subdir_texture(session.system_db.gameover_image_path, "gameover")
	_assert(go_tex != null, "ゲームオーバー画像パス(フルパス後方互換)が解決できる")

	# GameOverOverlay: 画像設定時はテキスト2種が非表示、未設定時は両方表示
	var go_overlay := GameOverOverlay.new()
	root.add_child(go_overlay)
	await process_frame
	go_overlay.show_game_over({ "title_text": "GAMEOVER", "background_texture": go_tex })
	_assert(not go_overlay._title_label.visible and not go_overlay._subtitle_label.visible, "ゲームオーバー画像設定時はテキスト2種(title/subtitle)が非表示になる")
	go_overlay.show_game_over({ "title_text": "GAMEOVER" })
	_assert(go_overlay._title_label.visible and go_overlay._subtitle_label.visible, "ゲームオーバー画像未設定時はテキスト2種(title/subtitle)が表示される")
	go_overlay.queue_free()
	await process_frame

	# ステータス画面UI検証（肩書き・キャラ説明・立ち絵背面[charapicファイル名指定]・カスタム表示切替・EP非表示）
	var hero := _make_battler("ui_hero", "テスト勇者", true, 300, 40, 20, 15)
	hero.title_name = "伝説の剣士"
	hero.description = "古の剣を受け継ぐ冒険者。"
	hero.status_portrait_path = charapic_list[0].get_file()
	hero.custom_stat_1 = 11
	hero.custom_stat_2 = 22
	var h_st := BattlerState.new()
	h_st.initialize_from_data(hero, 1, BattleManager.BATTLE_TEAM_PLAYER)
	h_st.set_game_system_database(session.system_db)
	session.party = [h_st]
	session.system_db.use_equipment_ep = false
	session.system_db.show_custom_stat_1 = true
	session.system_db.show_custom_stat_2 = false
	session.system_db.show_custom_stat_3 = false
	session.system_db.show_custom_stat_4 = false
	session.system_db.show_custom_stat_5 = false

	var menu := MapMenuScene.new()
	root.add_child(menu)
	await process_frame
	menu.open_menu(session, { "map_name": "テスト村", "player_x": 0, "player_y": 0 })
	menu.call("_switch_section", MapMenuScene.Section.STATUS)
	await process_frame

	var basic_lbl := menu.find_child("StatusBasicLabel", true, false) as Label
	var desc_lbl := menu.find_child("StatusDescriptionLabel", true, false) as Label
	var portrait_rect := menu.find_child("StatusPortraitTexture", true, false) as TextureRect
	_assert(basic_lbl != null and basic_lbl.text.contains("伝説の剣士"), "ステータス画面に味方の肩書きが表示される")
	_assert(basic_lbl != null and not basic_lbl.text.contains("EP:"), "装備EP制OFF時にステータス画面のEP表記が非表示になる")
	_assert(basic_lbl != null and basic_lbl.text.contains("カスタム1: 11") and not basic_lbl.text.contains("カスタム2:"), "カスタム能力値表示ON/OFFがステータス画面へ反映される")
	_assert(desc_lbl != null and desc_lbl.text.contains("古の剣を受け継ぐ冒険者。"), "ステータス画面にキャラ説明が表示される")
	_assert(portrait_rect != null and portrait_rect.texture != null, "立ち絵ステータス画面が graphics/charapic のファイル名指定から背面表示される")

	menu.queue_free()
	await process_frame


func _test_editor_ui_smoke() -> void:
	print("--- 11. DatabaseEditor & StatModifierProfileEditor UI smoke test ---")
	var prof_editor_script := load("res://editor/scripts/stat_modifier_profile_editor.gd") as Script
	var prof_editor := prof_editor_script.new() as Control
	root.add_child(prof_editor)
	var prof := StatModifierProfile.new()
	prof_editor.call("bind_profile", prof, ElementDatabase.new(), StatusEffectDatabase.new())
	await process_frame
	_assert(is_instance_valid(prof_editor), "StatModifierProfileEditor（リバースダメージ含む）がエラーなく構築される")
	prof_editor.queue_free()

	var db_editor_scene := load("res://editor/scenes/database_editor_scene.tscn") as PackedScene
	if db_editor_scene != null:
		var ed := db_editor_scene.instantiate()
		root.add_child(ed)
		await process_frame
		await process_frame
		var portrait_opt := ed.find_child("StatusPortraitPathOption", true, false) as OptionButton
		var gameover_opt := ed.find_child("GameoverImagePathOption", true, false) as OptionButton
		_assert(portrait_opt != null and portrait_opt.item_count >= 2, "DatabaseEditor の立ち絵選択UIが graphics/charapic 一覧 OptionButton として構築される")
		_assert(gameover_opt != null and gameover_opt.item_count >= 1, "DatabaseEditor のゲームオーバー画像選択UIが graphics/gameover 選択 OptionButton として構築される")
		_assert(is_instance_valid(ed), "DatabaseEditor シーンが新DB項目込みでエラーなく起動する")
		ed.queue_free()
	await process_frame
	await process_frame
