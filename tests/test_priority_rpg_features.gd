extends SceneTree

## 優先実装項目の統合自動テスト
## 1. 敵グループ1～10座標 & スロット抽選 & プレビュー基準座標
## 2. 発動予約スキル / 発動予約ターン
## 3. 経験値・金額獲得率操作
## 4. 逃走スキル（味方: 逃走不可時選択不可 / 敵: 常時離脱・報酬対象外）
## 5. エンカウント率操作 / 持続歩数
## 6. 発動者行動消去
## 7. 追撃スキル & 武器依存追撃スキル（1装備1回 / 100回ネスト上限中断）
## 8. 状態異常 同時付与状態の相互参照ループ防止

var _passed := 0
var _failed := 0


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
	_test_enemy_troop_positions()
	_test_encounter_rate_modifier()
	await _test_reserved_skill()
	await _test_reward_rate_modifiers()
	await _test_escape_skill()
	await _test_clear_actor_remaining_actions()
	await _test_followup_loop_limit_100()
	await _test_weapon_followup_once_per_equip()
	await _test_simultaneous_status_cycle_guard()

	print("=== 結果: PASS=%d / FAIL=%d ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _make_battler(bid: String, name: String, is_ally: bool, hp: int = 500, mp: int = 100, agi: int = 10) -> BattlerData:
	var b := BattlerData.new()
	b.battler_id = bid
	b.display_name = name
	b.is_ally = is_ally
	b.max_hp = hp
	b.max_mp = mp
	b.attack = 30
	b.defense = 10
	b.magic_attack = 20
	b.magic_defense = 10
	b.agility = agi
	b.reward_exp = 100
	b.reward_gold = 200
	return b


func _make_battle_manager() -> BattleManager:
	var bm := BattleManager.new()
	bm.auto_finish_presentation = true
	bm.set_random_seed(42)
	bm.skill_database = SkillDatabase.new()
	bm.battler_database = BattlerDatabase.new()
	bm.status_effect_database = StatusEffectDatabase.new()
	bm.equipment_database = EquipmentDatabase.new()
	bm.equipment_slot_database = EquipmentSlotDatabase.new()
	var slot_r := EquipmentSlotData.new()
	slot_r.slot_id = "weapon_r"
	slot_r.display_name = "右手"
	var slot_l := EquipmentSlotData.new()
	slot_l.slot_id = "weapon_l"
	slot_l.display_name = "左手"
	bm.equipment_slot_database.slots = Array([slot_r, slot_l], TYPE_OBJECT, &"EquipmentSlotData", null)
	get_root().add_child(bm)
	return bm


func _step_battle(_bm: BattleManager, ticks: int = 5) -> void:
	for i in range(ticks):
		await process_frame


func _test_enemy_troop_positions() -> void:
	var tr := EnemyTroopData.new()
	tr.troop_id = "t_pos"
	tr.enemy_ids = PackedStringArray(["e1", "", "e2"])
	tr.enemy_spawn_rates = PackedFloat64Array([1.0, 1.0, 1.0])
	_assert_true(not tr.has_custom_enemy_position(0), "未設定スロット座標は後方互換デフォルト(false)")
	tr.set_enemy_position(0, 320.0, 150.0)
	tr.set_enemy_position(9, 1020.0, 240.0)
	_assert_eq(tr.get_enemy_position(0), Vector2(320.0, 150.0), "スロット1座標が取得できる")
	_assert_eq(tr.get_enemy_position(9), Vector2(1020.0, 240.0), "スロット10(空)座標が取得できる")
	var slots: Array = tr.roll_initial_spawn_slots()
	_assert_eq(slots.size(), 2, "空スロットを除き2体出現抽選される")
	_assert_eq(int(slots[0]["slot_index"]), 0, "1体目のスロット番号が0")
	_assert_eq(int(slots[1]["slot_index"]), 2, "2体目のスロット番号が2（空スロット1を保持）")

	var preview_script: GDScript = load("res://editor/scripts/enemy_troop_preview_control.gd") as GDScript
	_assert_true(preview_script != null, "EnemyTroopPreviewControl スクリプトがロードできる")


func _test_encounter_rate_modifier() -> void:
	var session := MapRuntimeSession.new()
	session.initialize_from_databases(false)
	var base := 20
	_assert_eq(session.get_effective_encounter_steps(base), 20, "エンカウント率操作0.0で歩数変動なし")

	session.apply_encounter_rate_modifier(0.5, 3)
	_assert_eq(session.get_effective_encounter_steps(base), 40, "エンカウント率操作0.5で必要歩数2倍(発生率半減)")

	session.apply_encounter_rate_modifier(-1.0, 2)
	_assert_eq(session.get_effective_encounter_steps(base), 10, "エンカウント率操作-1.0で必要歩数半分(発生率2倍)")

	session.on_player_map_step()
	_assert_eq(session.encounter_rate_modifier_steps_remaining, 1, "1歩移動で残り歩数が1減る")
	session.on_player_map_step()
	_assert_eq(session.encounter_rate_modifier_steps_remaining, 0, "2歩目で効果終了")
	_assert_eq(session.get_effective_encounter_steps(base), 20, "効果終了後に元の歩数へ戻る")

	# マップ上スキル（ステルス等：BUFF_DEBUFF・戦闘不可・移動時使用可・エンカウント率操作）が使用可能判定になるか検証
	var stealth := SkillData.new()
	stealth.skill_id = "sk_stealth"
	stealth.display_name = "ステルス"
	stealth.action_type = BattleAction.ACTION_TYPE_BUFF_DEBUFF
	stealth.target_scope = SkillData.TARGET_SCOPE_SELF
	stealth.usable_in_battle = false
	stealth.usable_on_map = true
	stealth.encounter_rate_modifier = 0.5
	stealth.encounter_rate_modifier_steps = 10
	_assert_true(MenuSkillItemListModel.can_use_skill_on_map(stealth), "エンカウント率操作スキルがマップ上で使用可能と判定される")
	_assert_true(session.can_use_skill_on_map(stealth), "MapRuntimeSession でもマップ使用可能と判定される")

	var stealth_item := SkillData.new()
	stealth_item.skill_id = "it_stealth"
	stealth_item.display_name = "忍びの煙"
	stealth_item.action_type = BattleAction.ACTION_TYPE_ITEM
	stealth_item.target_scope = SkillData.TARGET_SCOPE_ALL_ALLIES
	stealth_item.usable_in_battle = false
	stealth_item.usable_on_map = true
	stealth_item.encounter_rate_modifier = 0.5
	stealth_item.encounter_rate_modifier_steps = 10
	_assert_true(MenuSkillItemListModel.can_use_item_on_map(stealth_item), "エンカウント率操作アイテムがマップ上で使用可能と判定される")


func _test_reserved_skill() -> void:
	var bm := _make_battle_manager()
	var s_res := SkillData.new()
	s_res.skill_id = "sk_boom"
	s_res.display_name = "遅延爆発"
	s_res.action_type = BattleAction.ACTION_TYPE_SKILL_PHYSICAL
	s_res.damage_type = BattleAction.DAMAGE_TYPE_PHYSICAL
	s_res.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	s_res.base_power = 80
	s_res.hp_damage_variance = 0.0
	s_res.affected_by_hit_rate = false

	var s_cast := SkillData.new()
	s_cast.skill_id = "sk_reserve"
	s_cast.display_name = "予約魔弾"
	s_cast.action_type = BattleAction.ACTION_TYPE_BUFF_DEBUFF
	s_cast.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	s_cast.affected_by_hit_rate = false
	s_cast.reserved_skill_id = "sk_boom"
	s_cast.reserved_skill_turns = 1

	bm.skill_database.skills = Array([s_res, s_cast], TYPE_OBJECT, &"SkillData", null)
	var hero := _make_battler("hero", "勇者", true, 500, 100, 20)
	var slime := _make_battler("slime", "スライム", false, 500, 100, 5)
	bm.battler_database.battlers = Array([hero, slime], TYPE_OBJECT, &"BattlerData", null)

	var triggered := [0]
	bm.action_executed.connect(func(res: Dictionary) -> void:
		if bool(res.get("is_reserved_trigger", false)):
			triggered[0] += 1
	)

	bm.start_battle(Array([hero], TYPE_OBJECT, &"BattlerData", null), Array([slime], TYPE_OBJECT, &"BattlerData", null))
	await _step_battle(bm, 4)
	var aid := bm.get_active_actor_id()
	var enemy_id := bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0]
	var act := s_cast.to_battle_action(aid, PackedInt32Array([enemy_id]))
	bm.submit_action(act)
	await _step_battle(bm, 4)
	_assert_eq(bm.get_reserved_skills().size(), 1, "予約スキルがキューに登録される")

	# 敵のターンを消化してターン2へ進める
	var eid_turn := bm.get_active_actor_id()
	bm.execute_enemy_ai_turn(eid_turn)
	await _step_battle(bm, 6)
	_assert_eq(triggered[0], 1, "指定ターン経過後に予約スキルが発動する")
	bm.queue_free()


func _test_reward_rate_modifiers() -> void:
	var bm := _make_battle_manager()
	var s_double := SkillData.new()
	s_double.skill_id = "sk_double_reward"
	s_double.display_name = "お宝倍増"
	s_double.action_type = BattleAction.ACTION_TYPE_SKILL_PHYSICAL
	s_double.damage_type = BattleAction.DAMAGE_TYPE_PHYSICAL
	s_double.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	s_double.base_power = 9999
	s_double.affected_by_hit_rate = false
	s_double.exp_gain_rate_modifier = 1.0 # 2.0倍
	s_double.gold_gain_rate_modifier = -0.5 # 0.5倍
	bm.skill_database.skills = Array([s_double], TYPE_OBJECT, &"SkillData", null)

	var hero := _make_battler("hero", "勇者", true, 500, 100, 20)
	var slime := _make_battler("slime", "スライム", false, 100, 0, 5)
	slime.reward_exp = 100
	slime.reward_gold = 200
	bm.battler_database.battlers = Array([hero, slime], TYPE_OBJECT, &"BattlerData", null)

	var captured := {}
	bm.experience_awarded.connect(func(summary: Dictionary) -> void:
		captured["exp"] = int(summary.get("total_exp", -1))
		captured["gold"] = int(summary.get("total_gold", -1))
	)
	bm.start_battle(Array([hero], TYPE_OBJECT, &"BattlerData", null), Array([slime], TYPE_OBJECT, &"BattlerData", null))
	await _step_battle(bm, 4)
	var aid := bm.get_active_actor_id()
	var enemy_id := bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0]
	bm.submit_action(s_double.to_battle_action(aid, PackedInt32Array([enemy_id])))
	await _step_battle(bm, 5)
	_assert_eq(int(captured.get("exp", -1)), 200, "経験値獲得率操作+1.0で経験値が2.0倍")
	_assert_eq(int(captured.get("gold", -1)), 100, "金額獲得率操作-0.5で金額が0.5倍")
	bm.queue_free()


func _test_escape_skill() -> void:
	var bm := _make_battle_manager()
	bm.can_escape = false
	bm.escape_success_rate = 1.0

	var s_esc := SkillData.new()
	s_esc.skill_id = "sk_esc"
	s_esc.display_name = "煙玉"
	s_esc.action_type = BattleAction.ACTION_TYPE_BUFF_DEBUFF
	s_esc.target_scope = SkillData.TARGET_SCOPE_SELF
	s_esc.is_escape_skill = true
	bm.skill_database.skills = Array([s_esc], TYPE_OBJECT, &"SkillData", null)

	var hero := _make_battler("hero", "勇者", true, 500, 100, 20)
	var slime := _make_battler("slime", "スライム", false, 500, 0, 10)
	slime.reward_exp = 150
	bm.battler_database.battlers = Array([hero, slime], TYPE_OBJECT, &"BattlerData", null)

	var awarded := [false]
	bm.experience_awarded.connect(func(_s: Dictionary) -> void: awarded[0] = true)

	bm.start_battle(Array([hero], TYPE_OBJECT, &"BattlerData", null), Array([slime], TYPE_OBJECT, &"BattlerData", null))
	await _step_battle(bm, 4)
	var aid := bm.get_active_actor_id()
	_assert_true(not bm.can_battler_use_skill(aid, s_esc), "逃走不可戦闘では味方の逃走スキルが選択不可")

	# 味方が待機して敵が逃走スキルを使用（逃走不可設定でも離脱＆報酬0）
	var wait_act := BattleAction.new()
	wait_act.actor_id = aid
	wait_act.action_type = BattleAction.ACTION_TYPE_WAIT
	wait_act.target_scope = SkillData.TARGET_SCOPE_SELF
	bm.submit_action(wait_act)
	await _step_battle(bm, 4)
	var eid := bm.get_active_actor_id()
	bm.submit_action(s_esc.to_battle_action(eid, PackedInt32Array([eid])))
	await _step_battle(bm, 5)
	_assert_true(bm.get_battler_state(eid).is_escaped(), "敵は逃走不可戦闘でも離脱する")
	_assert_true(not awarded[0], "離脱した敵からは報酬が得られない")
	bm.queue_free()


func _test_clear_actor_remaining_actions() -> void:
	var bm := _make_battle_manager()
	var s_big := SkillData.new()
	s_big.skill_id = "sk_big"
	s_big.display_name = "全力大技"
	s_big.action_type = BattleAction.ACTION_TYPE_SKILL_PHYSICAL
	s_big.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	s_big.base_power = 10
	s_big.affected_by_hit_rate = false
	s_big.clear_actor_remaining_actions = true
	bm.skill_database.skills = Array([s_big], TYPE_OBJECT, &"SkillData", null)

	var p_multi := StatModifierProfile.new()
	p_multi.extra_action_guaranteed = 2 # 通常なら3回行動
	var passive := SkillData.new()
	passive.skill_id = "p_multi"
	passive.action_type = BattleAction.ACTION_TYPE_PASSIVE
	passive.stat_changes = p_multi

	var hero := _make_battler("hero", "勇者", true, 500, 100, 20)
	hero.skills = Array([passive], TYPE_OBJECT, &"SkillData", null)
	var slime := _make_battler("slime", "スライム", false, 500, 0, 5)
	bm.battler_database.battlers = Array([hero, slime], TYPE_OBJECT, &"BattlerData", null)

	var rem_reported := [-1]
	bm.action_executed.connect(func(res: Dictionary) -> void:
		if str(res.get("action_name", "")) == "全力大技":
			rem_reported[0] = int(res.get("remaining_actions", -1))
	)
	bm.start_battle(Array([hero], TYPE_OBJECT, &"BattlerData", null), Array([slime], TYPE_OBJECT, &"BattlerData", null))
	await _step_battle(bm, 4)
	var aid := bm.get_active_actor_id()
	var eid := bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0]
	bm.submit_action(s_big.to_battle_action(aid, PackedInt32Array([eid])))
	await _step_battle(bm, 4)
	_assert_eq(rem_reported[0], 0, "発動者行動消去で残り行動回数が0になる")
	bm.queue_free()


func _test_followup_loop_limit_100() -> void:
	var bm := _make_battle_manager()
	var s_loop := SkillData.new()
	s_loop.skill_id = "sk_loop"
	s_loop.display_name = "無限追撃テスト"
	s_loop.action_type = BattleAction.ACTION_TYPE_SKILL_PHYSICAL
	s_loop.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	s_loop.base_power = 1
	s_loop.affected_by_hit_rate = false
	s_loop.followup_skill_id = "sk_loop"
	s_loop.followup_skill_chance = 1.0
	bm.skill_database.skills = Array([s_loop], TYPE_OBJECT, &"SkillData", null)

	var hero := _make_battler("hero", "勇者", true, 500, 100, 20)
	var slime := _make_battler("slime", "スライム", false, 50000, 0, 5)
	bm.battler_database.battlers = Array([hero, slime], TYPE_OBJECT, &"BattlerData", null)

	var followup_count := [0]
	var limit_hit := [false]
	bm.action_executed.connect(func(res: Dictionary) -> void:
		if bool(res.get("is_followup", false)):
			followup_count[0] += 1
		if bool(res.get("chain_limit_exceeded", false)):
			limit_hit[0] = true
	)
	bm.start_battle(Array([hero], TYPE_OBJECT, &"BattlerData", null), Array([slime], TYPE_OBJECT, &"BattlerData", null))
	await _step_battle(bm, 4)
	var aid := bm.get_active_actor_id()
	var eid := bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0]
	bm.submit_action(s_loop.to_battle_action(aid, PackedInt32Array([eid])))
	await _step_battle(bm, 4)
	_assert_true(limit_hit[0], "追撃ネスト上限100回で中断エラーフラグが立つ")
	_assert_eq(followup_count[0], 100, "追撃回数が上限100回で正確に停止する")
	bm.queue_free()


func _test_weapon_followup_once_per_equip() -> void:
	var bm := _make_battle_manager()
	var s_f := SkillData.new()
	s_f.skill_id = "sk_wf"
	s_f.display_name = "武器追撃"
	s_f.action_type = BattleAction.ACTION_TYPE_SKILL_PHYSICAL
	s_f.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	s_f.base_power = 5
	s_f.affected_by_hit_rate = false

	var s_atk := SkillData.new()
	s_atk.skill_id = "sk_watk"
	s_atk.display_name = "武器連撃"
	s_atk.action_type = BattleAction.ACTION_TYPE_SKILL_PHYSICAL
	s_atk.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	s_atk.base_power = 5
	s_atk.affected_by_hit_rate = false
	s_atk.affected_by_weapon = true
	s_atk.repeat_by_weapon_count = true
	bm.skill_database.skills = Array([s_f, s_atk], TYPE_OBJECT, &"SkillData", null)

	var wp_prof := StatModifierProfile.new()
	wp_prof.weapon_followup_skill_id = "sk_wf"
	wp_prof.weapon_followup_skill_chance = 1.0
	var sword := EquipmentData.new()
	sword.equipment_id = "eq_sword"
	sword.display_name = "追撃の剣"
	sword.equipment_category = EquipmentData.EQUIPMENT_CATEGORY_WEAPON
	sword.equipable_slot_ids = PackedStringArray(["weapon_r", "weapon_l"])
	sword.stat_changes = wp_prof
	bm.equipment_database.equipments = Array([sword], TYPE_OBJECT, &"EquipmentData", null)

	var hero := _make_battler("hero", "勇者", true, 500, 100, 20)
	hero.initial_equipment = { "weapon_r": "eq_sword", "weapon_l": "eq_sword" }
	var slime := _make_battler("slime", "スライム", false, 5000, 0, 5)
	bm.battler_database.battlers = Array([hero, slime], TYPE_OBJECT, &"BattlerData", null)

	var wf_count := [0]
	bm.action_executed.connect(func(res: Dictionary) -> void:
		if bool(res.get("is_followup", false)) and str(res.get("action_name", "")) == "武器追撃":
			wf_count[0] += 1
	)
	bm.start_battle(Array([hero], TYPE_OBJECT, &"BattlerData", null), Array([slime], TYPE_OBJECT, &"BattlerData", null))
	await _step_battle(bm, 4)
	var aid := bm.get_active_actor_id()
	var eid := bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0]
	bm.submit_action(s_atk.to_battle_action(aid, PackedInt32Array([eid])))
	await _step_battle(bm, 4)
	_assert_eq(wf_count[0], 2, "二刀流（武器2個）でも1装備につき1回のみ追撃発動")
	bm.queue_free()


func _test_simultaneous_status_cycle_guard() -> void:
	var st_db := StatusEffectDatabase.new()
	var st_a := StatusEffectData.new()
	st_a.status_id = "st_a"
	st_a.display_name = "状態A"
	st_a.min_duration = 3
	st_a.max_duration = 3
	var inf_b := StatusInflictEntry.new()
	inf_b.status_id = "st_b"
	inf_b.chance = 1.0
	st_a.simultaneous_status_inflicts = Array([inf_b], TYPE_OBJECT, &"StatusInflictEntry", null)

	var st_b := StatusEffectData.new()
	st_b.status_id = "st_b"
	st_b.display_name = "状態B"
	st_b.min_duration = 3
	st_b.max_duration = 3
	var inf_a := StatusInflictEntry.new()
	inf_a.status_id = "st_a"
	inf_a.chance = 1.0
	st_b.simultaneous_status_inflicts = Array([inf_a], TYPE_OBJECT, &"StatusInflictEntry", null)

	st_db.status_effects = Array([st_a, st_b], TYPE_OBJECT, &"StatusEffectData", null)

	var s_inf := SkillData.new()
	s_inf.skill_id = "sk_inf_a"
	s_inf.display_name = "状態A付与"
	s_inf.action_type = BattleAction.ACTION_TYPE_BUFF_DEBUFF
	s_inf.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	s_inf.affected_by_hit_rate = false
	var e_a := StatusInflictEntry.new()
	e_a.status_id = "st_a"
	e_a.chance = 1.0
	s_inf.status_inflicts = Array([e_a], TYPE_OBJECT, &"StatusInflictEntry", null)

	var bm := _make_battle_manager()
	bm.status_effect_database = st_db
	bm.skill_database.skills = Array([s_inf], TYPE_OBJECT, &"SkillData", null)
	var hero := _make_battler("hero", "勇者", true, 500, 100, 20)
	var slime := _make_battler("slime", "スライム", false, 500, 0, 5)
	bm.battler_database.battlers = Array([hero, slime], TYPE_OBJECT, &"BattlerData", null)
	bm.start_battle(Array([hero], TYPE_OBJECT, &"BattlerData", null), Array([slime], TYPE_OBJECT, &"BattlerData", null))
	await _step_battle(bm, 4)
	var aid := bm.get_active_actor_id()
	var eid := bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0]
	bm.submit_action(s_inf.to_battle_action(aid, PackedInt32Array([eid])))
	await _step_battle(bm, 4)
	var enemy_st := bm.get_battler_state(eid)
	_assert_true(enemy_st.has_status_effect("st_a") and enemy_st.has_status_effect("st_b"), "相互参照の同時付与状態A↔Bが無限ループせず両方付与される")
	bm.queue_free()
