extends SceneTree

## 条件分岐コマンド拡張（タイマー / 味方キャラ / 戦闘バトラー / キャラクター / 乗り物 / 錬成装備の個数）の総合検証テスト。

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


func _build_test_session() -> MapRuntimeSession:
	var session := MapRuntimeSession.new()

	# SystemDB
	var sys_db := GameSystemDatabase.new()
	sys_db.use_skill_slots = false
	sys_db.use_item_slots = false
	sys_db.job_system_mode = 4 # JOB_SYSTEM_POINT_MULTI
	session.system_db = sys_db

	# StatusDB
	var status_db := StatusEffectDatabase.new()
	var st_poison := StatusEffectData.new()
	st_poison.status_id = "st_poison"
	st_poison.display_name = "毒"
	var st_auto_regen := StatusEffectData.new()
	st_auto_regen.status_id = "st_auto_regen"
	st_auto_regen.display_name = "自動再生"
	status_db.status_effects = [st_poison, st_auto_regen]
	session.status_db = status_db

	# SkillDB (アクティブ・パッシブ・アイテム)
	var skill_db := SkillDatabase.new()
	var sk_slash := SkillData.new()
	sk_slash.skill_id = "sk_slash"
	sk_slash.display_name = "スラッシュ"
	sk_slash.action_type = BattleAction.ACTION_TYPE_SKILL_PHYSICAL

	var sk_passive := SkillData.new()
	sk_passive.skill_id = "sk_auto_passive"
	sk_passive.display_name = "常時再生パッシブ"
	sk_passive.action_type = BattleAction.ACTION_TYPE_PASSIVE
	var p_prof := StatModifierProfile.new()
	p_prof.auto_status_ids = PackedStringArray(["st_auto_regen"])
	sk_passive.stat_changes = p_prof

	var sk_potion := SkillData.new()
	sk_potion.skill_id = "item_potion"
	sk_potion.display_name = "ポーション"
	sk_potion.action_type = BattleAction.ACTION_TYPE_ITEM

	skill_db.skills = [sk_slash, sk_passive, sk_potion]
	session.skill_db = skill_db

	# EquipmentDB
	var eq_db := EquipmentDatabase.new()
	var eq_sword := EquipmentData.new()
	eq_sword.equipment_id = "eq_sword"
	eq_sword.display_name = "鉄の剣"

	var eq_forged := EquipmentData.new()
	eq_forged.equipment_id = "eq_forged_blade"
	eq_forged.display_name = "錬成ブレード"
	eq_forged.is_forged_equipment = true

	eq_db.equipments = [eq_sword, eq_forged]
	session.equipment_db = eq_db

	# JobDB
	var job_db := JobDatabase.new()
	var j_warrior := JobData.new()
	j_warrior.job_id = "job_warrior"
	j_warrior.display_name = "戦士"
	var j_mage := JobData.new()
	j_mage.job_id = "job_mage"
	j_mage.display_name = "魔導士"
	job_db.jobs = [j_warrior, j_mage]
	session.job_db = job_db

	# MasteryDB
	var mastery_db := MasteryDatabase.new()
	var m_sword := MasteryData.new()
	m_sword.mastery_id = "mas_sword"
	m_sword.display_name = "剣の極意"
	mastery_db.masteries = [m_sword]
	session.mastery_db = mastery_db

	# ConditionDB
	var cond_db := ConditionDatabase.new()
	var c_hp_low_flag := ConditionData.new()
	c_hp_low_flag.condition_id = "cond_hp_and_flag"
	c_hp_low_flag.display_name = "HP50以下かつFlag1"
	c_hp_low_flag.hp_max_enabled = true
	c_hp_low_flag.hp_max_value = 50
	c_hp_low_flag.required_flag_ids = PackedStringArray(["1"])

	var c_auto_status := ConditionData.new()
	c_auto_status.condition_id = "cond_has_auto_regen"
	c_auto_status.display_name = "自動再生付与中"
	c_auto_status.required_status_ids = PackedStringArray(["st_auto_regen"])

	cond_db.conditions = [c_hp_low_flag, c_auto_status]
	session.condition_db = cond_db
	session.tag_condition_db = TagConditionDatabase.new()

	# BattlerDB (味方2 + 敵1)
	var b_db := BattlerDatabase.new()
	var a1 := BattlerData.new()
	a1.battler_id = "ally_1"
	a1.display_name = "アリス"
	a1.title_name = "見習い剣士"
	a1.is_ally = true
	a1.max_hp = 100
	a1.max_mp = 40
	a1.max_tp = 100
	a1.max_item_slots = 4
	a1.skill_ids = PackedStringArray(["sk_slash"])

	var a2 := BattlerData.new()
	a2.battler_id = "ally_2"
	a2.display_name = "ボブ"
	a2.title_name = "旅の魔導士"
	a2.is_ally = true
	a2.max_hp = 80
	a2.max_mp = 60
	a2.max_tp = 100

	var e1 := BattlerData.new()
	e1.battler_id = "enemy_1"
	e1.display_name = "スライム"
	e1.is_ally = false
	e1.max_hp = 200
	e1.max_mp = 0
	e1.max_tp = 0

	b_db.battlers = [a1, a2, e1]
	session.battler_db = b_db

	# BattleDifficultyDB
	var diff_db := BattleDifficultyDatabase.new()
	var d_normal := BattleDifficultyData.new()
	d_normal.difficulty_id = "diff_normal"
	d_normal.display_name = "ノーマル"
	var d_hard := BattleDifficultyData.new()
	d_hard.difficulty_id = "diff_hard"
	d_hard.display_name = "ハード"
	diff_db.difficulties = [d_normal, d_hard]
	session.battle_difficulty_db = diff_db

	# 初期パーティ: ally_1 を戦闘メンバー、ally_2 を控え
	session.add_party_member("ally_1")
	session.add_party_member_to_reserve("ally_2")

	return session


func _run_all() -> void:
	_test_timer_conditions()
	_test_ally_conditions()
	_test_battle_battler_conditions()
	_test_character_vehicle_forged_conditions()
	_test_difficulty_conditions()
	_test_backward_compatibility_and_safety()
	await _test_runner_integration()
	await _test_editor_ui_smoke()


func _test_timer_conditions() -> void:
	var session := _build_test_session()

	# 停止中は false
	var cmd_le := {
		"type": MapEventCommand.TYPE_CONDITIONAL_BRANCH,
		"condition_type": "timer",
		"timer_minutes": 1,
		"timer_seconds": 30,
		"op": "<=",
	}
	_assert(not MapEventCommand.evaluate_condition(cmd_le, session), "タイマー停止中は <= 1分30秒でも false")

	# 1分30秒 (= 90秒) で開始
	session.start_timer(1, 30)
	_assert(MapEventCommand.evaluate_condition(cmd_le, session), "タイマー 1:30 <= 1:30 は true")

	var cmd_eq := cmd_le.duplicate()
	cmd_eq["op"] = "=="
	_assert(MapEventCommand.evaluate_condition(cmd_eq, session), "タイマー 1:30 == 1:30 は true")

	var cmd_gt := {
		"type": MapEventCommand.TYPE_CONDITIONAL_BRANCH,
		"condition_type": "timer",
		"timer_minutes": 1,
		"timer_seconds": 29,
		"op": ">",
	}
	_assert(MapEventCommand.evaluate_condition(cmd_gt, session), "タイマー 1:30 > 1:29 は true")

	var cmd_lt := {
		"type": MapEventCommand.TYPE_CONDITIONAL_BRANCH,
		"condition_type": "timer",
		"timer_minutes": 1,
		"timer_seconds": 30,
		"op": "<",
	}
	_assert(not MapEventCommand.evaluate_condition(cmd_lt, session), "タイマー 1:30 < 1:30 は false")


func _test_ally_conditions() -> void:
	var session := _build_test_session()
	var a1 := session.find_party_member("ally_1")

	# 1. パーティ・戦闘メンバー・控え
	_assert(MapEventCommand.evaluate_condition({ "condition_type": "ally_character", "actor_id": "ally_1", "ally_sub_type": "in_party" }, session), "戦闘メンバー ally_1 はパーティにいる")
	_assert(MapEventCommand.evaluate_condition({ "condition_type": "ally_character", "actor_id": "ally_1", "ally_sub_type": "in_battle_members" }, session), "ally_1 は戦闘メンバーにいる")
	_assert(not MapEventCommand.evaluate_condition({ "condition_type": "ally_character", "actor_id": "ally_1", "ally_sub_type": "in_standby" }, session), "ally_1 は控えにいない")

	_assert(MapEventCommand.evaluate_condition({ "condition_type": "ally_character", "actor_id": "ally_2", "ally_sub_type": "in_party" }, session), "控え ally_2 はパーティにいる")
	_assert(not MapEventCommand.evaluate_condition({ "condition_type": "ally_character", "actor_id": "ally_2", "ally_sub_type": "in_battle_members" }, session), "ally_2 は戦闘メンバーにいない")
	_assert(MapEventCommand.evaluate_condition({ "condition_type": "ally_character", "actor_id": "ally_2", "ally_sub_type": "in_standby" }, session), "ally_2 は控えにいる")

	# 控えから外したらパーティにも控えにもいない
	session.remove_party_member("ally_2")
	_assert(not MapEventCommand.evaluate_condition({ "condition_type": "ally_character", "actor_id": "ally_2", "ally_sub_type": "in_party" }, session), "離脱後 ally_2 はパーティにいない")
	_assert(not MapEventCommand.evaluate_condition({ "condition_type": "ally_character", "actor_id": "ally_2", "ally_sub_type": "in_standby" }, session), "離脱後 ally_2 は控えにいない")

	# 2. 名前・肩書き
	_assert(MapEventCommand.evaluate_condition({ "condition_type": "ally_character", "actor_id": "ally_1", "ally_sub_type": "name_is", "ally_text_value": "アリス" }, session), "初期名一致")
	session.set_actor_current_name("ally_1", "勇者アリス")
	_assert(MapEventCommand.evaluate_condition({ "condition_type": "ally_character", "actor_id": "ally_1", "ally_sub_type": "name_is", "ally_text_value": "勇者アリス" }, session), "変更後名前一致")
	_assert(not MapEventCommand.evaluate_condition({ "condition_type": "ally_character", "actor_id": "ally_1", "ally_sub_type": "name_is", "ally_text_value": "アリス" }, session), "旧名は不一致")

	_assert(MapEventCommand.evaluate_condition({ "condition_type": "ally_character", "actor_id": "ally_1", "ally_sub_type": "title_is", "ally_text_value": "見習い剣士" }, session), "初期肩書き一致")
	session.set_actor_current_title("ally_1", "蒼の剣聖")
	_assert(MapEventCommand.evaluate_condition({ "condition_type": "ally_character", "actor_id": "ally_1", "ally_sub_type": "title_is", "ally_text_value": "蒼の剣聖" }, session), "変更後肩書き一致")

	# 敵IDや不存在IDは空文字比較でも false
	_assert(not MapEventCommand.evaluate_condition({ "condition_type": "ally_character", "actor_id": "enemy_1", "ally_sub_type": "title_is", "ally_text_value": "" }, session), "敵IDで肩書き判定は false")
	_assert(not MapEventCommand.evaluate_condition({ "condition_type": "ally_character", "actor_id": "unknown_actor", "ally_sub_type": "name_is", "ally_text_value": "" }, session), "不存在IDで名前判定は false")

	# 3. 職業
	_assert(not MapEventCommand.evaluate_condition({ "condition_type": "ally_character", "actor_id": "ally_1", "ally_sub_type": "has_job", "job_id": "job_warrior" }, session), "未所属職業は false")
	a1.set_job_active("job_warrior", true, true)
	_assert(MapEventCommand.evaluate_condition({ "condition_type": "ally_character", "actor_id": "ally_1", "ally_sub_type": "has_job", "job_id": "job_warrior" }, session), "所属職業は true")
	_assert(not MapEventCommand.evaluate_condition({ "condition_type": "ally_character", "actor_id": "ally_1", "ally_sub_type": "has_job", "job_id": "job_invalid" }, session), "無効職業IDは false")

	# 4. 極意強化
	_assert(not MapEventCommand.evaluate_condition({ "condition_type": "ally_character", "actor_id": "ally_1", "ally_sub_type": "has_mastery", "mastery_id": "mas_sword" }, session), "未習得極意は false")
	session.change_actor_mastery("ally_1", "mas_sword", "add")
	_assert(MapEventCommand.evaluate_condition({ "condition_type": "ally_character", "actor_id": "ally_1", "ally_sub_type": "has_mastery", "mastery_id": "mas_sword" }, session), "習得済み極意は true")

	# 5. スキル習得（スキル・パッシブのみ）
	_assert(MapEventCommand.evaluate_condition({ "condition_type": "ally_character", "actor_id": "ally_1", "ally_sub_type": "has_skill", "skill_id": "sk_slash" }, session), "初期習得スキルは true")
	_assert(not MapEventCommand.evaluate_condition({ "condition_type": "ally_character", "actor_id": "ally_1", "ally_sub_type": "has_skill", "skill_id": "sk_auto_passive" }, session), "未習得パッシブは false")
	a1.learn_skill_by_id("sk_auto_passive")
	session.refresh_member_skills(a1, false)
	_assert(MapEventCommand.evaluate_condition({ "condition_type": "ally_character", "actor_id": "ally_1", "ally_sub_type": "has_skill", "skill_id": "sk_auto_passive" }, session), "習得後パッシブは true")
	_assert(not MapEventCommand.evaluate_condition({ "condition_type": "ally_character", "actor_id": "ally_1", "ally_sub_type": "has_skill", "skill_id": "item_potion" }, session), "アイテムIDをスキル習得判定に渡しても false")

	# 6. スキルセット（スキルスロット制ON/OFF）
	a1.set_equipped_skill_slot_ids(PackedStringArray(["sk_slash"]))
	session.system_db.use_skill_slots = false
	_assert(not MapEventCommand.evaluate_condition({ "condition_type": "ally_character", "actor_id": "ally_1", "ally_sub_type": "skill_equipped", "skill_id": "sk_slash" }, session), "スキルスロット制無効時は false")
	session.system_db.use_skill_slots = true
	_assert(MapEventCommand.evaluate_condition({ "condition_type": "ally_character", "actor_id": "ally_1", "ally_sub_type": "skill_equipped", "skill_id": "sk_slash" }, session), "スキルスロット制有効＆セット済みは true")
	_assert(not MapEventCommand.evaluate_condition({ "condition_type": "ally_character", "actor_id": "ally_1", "ally_sub_type": "skill_equipped", "skill_id": "sk_auto_passive" }, session), "未セットスキルは false")

	# 7. アイテムセット（アイテムスロット制ON/OFF）
	a1.set_item_slots(PackedStringArray(["item_potion"]))
	session.system_db.use_item_slots = false
	_assert(not MapEventCommand.evaluate_condition({ "condition_type": "ally_character", "actor_id": "ally_1", "ally_sub_type": "item_equipped", "item_id": "item_potion" }, session), "アイテムスロット制無効時は false")
	session.system_db.use_item_slots = true
	_assert(MapEventCommand.evaluate_condition({ "condition_type": "ally_character", "actor_id": "ally_1", "ally_sub_type": "item_equipped", "item_id": "item_potion" }, session), "アイテムスロット制有効＆セット済みは true")
	_assert(not MapEventCommand.evaluate_condition({ "condition_type": "ally_character", "actor_id": "ally_1", "ally_sub_type": "item_equipped", "item_id": "sk_slash" }, session), "非アイテムIDをアイテムセット判定に渡しても false")

	# 8. 装備済み（通常装備＆錬成装備）
	_assert(not MapEventCommand.evaluate_condition({ "condition_type": "ally_character", "actor_id": "ally_1", "ally_sub_type": "equip_equipped", "equipment_id": "eq_sword" }, session), "未装備は false")
	a1.equip_item_force("weapon", session.equipment_db.get_equipment_by_id("eq_sword"))
	_assert(MapEventCommand.evaluate_condition({ "condition_type": "ally_character", "actor_id": "ally_1", "ally_sub_type": "equip_equipped", "equipment_id": "eq_sword" }, session), "装備済みは true")
	var granted_res := session.grant_forged_equipment("eq_forged_blade", 3, 0)
	var forged_inst := session.get_forged_instance(str(granted_res.get("instance_id", "")))
	var forged_eq_data := session.build_forged_equipment_data(forged_inst)
	a1.equip_item_force("weapon2", forged_eq_data)
	_assert(MapEventCommand.evaluate_condition({ "condition_type": "ally_character", "actor_id": "ally_1", "ally_sub_type": "equip_equipped", "equipment_id": "eq_forged_blade" }, session), "錬成装備の装備済み判定もベース装備IDで true")

	# 9. 状態異常（通常＆オートステート）
	session.system_db.use_skill_slots = false # パッシブ常時有効化
	_assert(MapEventCommand.evaluate_condition({ "condition_type": "ally_character", "actor_id": "ally_1", "ally_sub_type": "has_status", "status_id": "st_auto_regen" }, session), "パッシブ由来のオートステートを状態異常として検知")
	_assert(not MapEventCommand.evaluate_condition({ "condition_type": "ally_character", "actor_id": "ally_1", "ally_sub_type": "has_status", "status_id": "st_poison" }, session), "未付与状態異常は false")
	a1.add_or_refresh_status_effect(session.status_db.get_status_effect_by_id("st_poison"), 3)
	_assert(MapEventCommand.evaluate_condition({ "condition_type": "ally_character", "actor_id": "ally_1", "ally_sub_type": "has_status", "status_id": "st_poison" }, session), "通常付与状態異常は true")

	# 10. 汎用条件
	a1.restore_runtime_state(1, 0, 40, 20, 10.0)
	session.set_flag("1", false)
	_assert(not MapEventCommand.evaluate_condition({ "condition_type": "ally_character", "actor_id": "ally_1", "ally_sub_type": "general_condition", "condition_id": "cond_hp_and_flag" }, session), "汎用条件：Flag1 OFF 時は false")
	session.set_flag("1", true)
	_assert(MapEventCommand.evaluate_condition({ "condition_type": "ally_character", "actor_id": "ally_1", "ally_sub_type": "general_condition", "condition_id": "cond_hp_and_flag" }, session), "汎用条件：HP40<=50 かつ Flag1 ON で true")
	_assert(MapEventCommand.evaluate_condition({ "condition_type": "ally_character", "actor_id": "ally_1", "ally_sub_type": "general_condition", "condition_id": "cond_has_auto_regen" }, session), "汎用条件：オートステート条件が true")
	_assert(not MapEventCommand.evaluate_condition({ "condition_type": "ally_character", "actor_id": "ally_1", "ally_sub_type": "general_condition", "condition_id": "" }, session), "汎用条件：未設定IDは false")
	_assert(not MapEventCommand.evaluate_condition({ "condition_type": "ally_character", "actor_id": "ally_1", "ally_sub_type": "general_condition", "condition_id": "cond_missing" }, session), "汎用条件：無効IDは false")


func _test_battle_battler_conditions() -> void:
	var session := _build_test_session()
	var a1 := session.find_party_member("ally_1")
	a1.learn_skill_by_id("sk_auto_passive")
	session.refresh_member_skills(a1, false)
	a1.restore_runtime_state(1, 0, 50, 10, 25.0) # HP 50/100 (50%), MP 10/40 (25%), TP 25/100 (25%)

	# 敵バトラー（MaxMP=0, MaxTP=0 のゼロ除算ガード検証も兼ねる）
	var e1 := BattlerState.new()
	e1.initialize_from_data(session.battler_db.get_battler_by_id("enemy_1"), 101, 1)
	e1.set_troop_slot_index(0)
	e1.set_database_context(session.status_db, session.element_db)
	e1.set_condition_context(session.condition_db, session.tag_condition_db, 1)
	e1.restore_runtime_state(1, 0, 60, 0, 0.0) # HP 60/200 (30%), MP 0/0, TP 0/0
	e1.add_or_refresh_status_effect(session.status_db.get_status_effect_by_id("st_poison"), 2)

	var ctx := {
		"battle_ally_states": [a1],
		"battle_enemy_states": [e1],
	}

	# 非戦闘時（空コンテキスト）は安全に false
	_assert(not MapEventCommand.evaluate_condition({ "condition_type": "battle_battler", "battler_team": "ally", "slot_index": 1, "battle_sub_type": "hp_rate", "op": "<=", "battle_rate_percent": 100.0 }, session, "", {}), "非戦闘中の戦闘バトラー条件は false")
	# 不在スロットは安全に false
	_assert(not MapEventCommand.evaluate_condition({ "condition_type": "battle_battler", "battler_team": "ally", "slot_index": 3, "battle_sub_type": "hp_value", "op": ">=", "battle_fixed_value": 0 }, session, "", ctx), "不在スロットは false")

	# 割合比較
	_assert(MapEventCommand.evaluate_condition({ "condition_type": "battle_battler", "battler_team": "ally", "slot_index": 1, "battle_sub_type": "hp_rate", "op": "==", "battle_rate_percent": 50.0 }, session, "", ctx), "味方#1 HP割合 == 50%")
	_assert(MapEventCommand.evaluate_condition({ "condition_type": "battle_battler", "battler_team": "ally", "slot_index": 1, "battle_sub_type": "mp_rate", "op": "==", "battle_rate_percent": 25.0 }, session, "", ctx), "味方#1 MP割合 == 25%")
	_assert(MapEventCommand.evaluate_condition({ "condition_type": "battle_battler", "battler_team": "ally", "slot_index": 1, "battle_sub_type": "tp_rate", "op": "==", "battle_rate_percent": 25.0 }, session, "", ctx), "味方#1 TP割合 == 25%")
	_assert(MapEventCommand.evaluate_condition({ "condition_type": "battle_battler", "battler_team": "enemy", "slot_index": 1, "battle_sub_type": "hp_rate", "op": "==", "battle_rate_percent": 30.0 }, session, "", ctx), "敵#1 HP割合 == 30%")

	# ゼロ除算ガード（MaxMP=0, MaxTP=0 でもクラッシュせず 0% 扱い）
	_assert(MapEventCommand.evaluate_condition({ "condition_type": "battle_battler", "battler_team": "enemy", "slot_index": 1, "battle_sub_type": "mp_rate", "op": "==", "battle_rate_percent": 0.0 }, session, "", ctx), "MaxMP=0 の MP割合はゼロ除算せず 0%")
	_assert(MapEventCommand.evaluate_condition({ "condition_type": "battle_battler", "battler_team": "enemy", "slot_index": 1, "battle_sub_type": "tp_rate", "op": "==", "battle_rate_percent": 0.0 }, session, "", ctx), "MaxTP=0 の TP割合はゼロ除算せず 0%")

	# 固定値比較
	_assert(MapEventCommand.evaluate_condition({ "condition_type": "battle_battler", "battler_team": "ally", "slot_index": 1, "battle_sub_type": "hp_value", "op": "==", "battle_fixed_value": 50 }, session, "", ctx), "味方#1 HP固定値 == 50")
	_assert(MapEventCommand.evaluate_condition({ "condition_type": "battle_battler", "battler_team": "ally", "slot_index": 1, "battle_sub_type": "mp_value", "op": ">=", "battle_fixed_value": 10 }, session, "", ctx), "味方#1 MP固定値 >= 10")
	_assert(MapEventCommand.evaluate_condition({ "condition_type": "battle_battler", "battler_team": "ally", "slot_index": 1, "battle_sub_type": "tp_value", "op": "==", "battle_fixed_value": 25.0 }, session, "", ctx), "味方#1 TP固定値 == 25.0")

	# 状態異常（オートステート＆通常）・汎用条件
	_assert(MapEventCommand.evaluate_condition({ "condition_type": "battle_battler", "battler_team": "ally", "slot_index": 1, "battle_sub_type": "has_status", "status_id": "st_auto_regen" }, session, "", ctx), "戦闘味方#1 オートステート検知")
	_assert(MapEventCommand.evaluate_condition({ "condition_type": "battle_battler", "battler_team": "enemy", "slot_index": 1, "battle_sub_type": "has_status", "status_id": "st_poison" }, session, "", ctx), "戦闘敵#1 毒状態検知")
	session.set_flag("1", true)
	_assert(MapEventCommand.evaluate_condition({ "condition_type": "battle_battler", "battler_team": "ally", "slot_index": 1, "battle_sub_type": "general_condition", "condition_id": "cond_hp_and_flag" }, session, "", ctx), "戦闘味方#1 汎用条件成立")
	_assert(not MapEventCommand.evaluate_condition({ "condition_type": "battle_battler", "battler_team": "enemy", "slot_index": 1, "battle_sub_type": "general_condition", "condition_id": "cond_hp_and_flag" }, session, "", ctx), "戦闘敵#1 HP60>50 のため汎用条件不成立")


func _test_character_vehicle_forged_conditions() -> void:
	var session := _build_test_session()

	# キャラクター向き（カスタムリゾルバで検証）
	var resolver := func(target_type: String, event_id: String, scope_key: String) -> Dictionary:
		if target_type == "player":
			return { "direction": 8 } # 上
		if target_type == "this_event" and scope_key == "map_1::ev_self":
			return { "direction": 4 } # 左
		if target_type == "event_id" and event_id == "ev_npc":
			return { "direction": 6 } # 右
		return {}
	var ctx := { "character_resolver": resolver }

	_assert(MapEventCommand.evaluate_condition({ "condition_type": "character", "character_target_type": "player", "character_direction": MapEventData.Direction.UP }, session, "map_1::ev_self", ctx), "プレイヤー上向き == true")
	_assert(not MapEventCommand.evaluate_condition({ "condition_type": "character", "character_target_type": "player", "character_direction": MapEventData.Direction.DOWN }, session, "map_1::ev_self", ctx), "プレイヤー下向き == false")
	_assert(MapEventCommand.evaluate_condition({ "condition_type": "character", "character_target_type": "this_event", "character_direction": MapEventData.Direction.LEFT }, session, "map_1::ev_self", ctx), "このイベント左向き == true")
	_assert(MapEventCommand.evaluate_condition({ "condition_type": "character", "character_target_type": "event_id", "character_event_id": "ev_npc", "character_direction": MapEventData.Direction.RIGHT }, session, "map_1::ev_self", ctx), "指定イベント右向き == true")
	_assert(not MapEventCommand.evaluate_condition({ "condition_type": "character", "character_target_type": "event_id", "character_event_id": "ev_missing", "character_direction": MapEventData.Direction.DOWN }, session, "map_1::ev_self", ctx), "不在イベント向き == false")

	# 乗り物
	session.current_vehicle = MapRuntimeSession.VEHICLE_NONE
	_assert(not MapEventCommand.evaluate_condition({ "condition_type": "vehicle", "vehicle_type": "ship" }, session), "未乗船時は海上船 false")
	_assert(not MapEventCommand.evaluate_condition({ "condition_type": "vehicle", "vehicle_type": "airship" }, session), "未乗船時は飛行船 false")
	session.current_vehicle = MapRuntimeSession.VEHICLE_SHIP
	_assert(MapEventCommand.evaluate_condition({ "condition_type": "vehicle", "vehicle_type": "ship" }, session), "海上船乗船中は ship true")
	_assert(not MapEventCommand.evaluate_condition({ "condition_type": "vehicle", "vehicle_type": "airship" }, session), "海上船乗船中は airship false")
	session.current_vehicle = MapRuntimeSession.VEHICLE_AIRSHIP
	_assert(MapEventCommand.evaluate_condition({ "condition_type": "vehicle", "vehicle_type": "airship" }, session), "飛行船乗船中は airship true")

	# 錬成装備の個数
	_assert(MapEventCommand.evaluate_condition({ "condition_type": "forged_equipment_count", "op": "==", "forged_count_value": 0 }, session), "初期錬成装備個数 == 0")
	session.grant_forged_equipment("eq_forged_blade", 1, 0)
	session.grant_forged_equipment("eq_forged_blade", 2, 0)
	_assert(MapEventCommand.evaluate_condition({ "condition_type": "forged_equipment_count", "op": ">=", "forged_count_value": 2 }, session), "錬成装備2個 >= 2 は true")
	_assert(not MapEventCommand.evaluate_condition({ "condition_type": "forged_equipment_count", "op": ">", "forged_count_value": 2 }, session), "錬成装備2個 > 2 は false")


func _test_difficulty_conditions() -> void:
	var session := _build_test_session()

	# 現在の難易度未設定時は false
	_assert(not MapEventCommand.evaluate_condition({ "condition_type": "difficulty", "difficulty_id": "diff_normal" }, session), "現在難易度未設定時は false")
	_assert(not MapEventCommand.evaluate_condition({ "condition_type": "difficulty", "difficulty_id": "" }, session), "対象・現在ともに未設定でも false")

	# 一致・不一致
	session.set_current_difficulty_id("diff_normal")
	_assert(MapEventCommand.evaluate_condition({ "condition_type": "difficulty", "difficulty_id": "diff_normal" }, session), "現在難易度 == 対象難易度で true")
	_assert(not MapEventCommand.evaluate_condition({ "condition_type": "difficulty", "difficulty_id": "diff_hard" }, session), "現在難易度 != 対象難易度で false")

	# 削除済み・無効IDの安全ガード
	_assert(not MapEventCommand.evaluate_condition({ "condition_type": "difficulty", "difficulty_id": "diff_deleted" }, session), "対象難易度が削除済みIDの場合は false")
	session.set_current_difficulty_id("diff_deleted")
	_assert(not MapEventCommand.evaluate_condition({ "condition_type": "difficulty", "difficulty_id": "diff_deleted" }, session), "現在・対象ともにDBに存在しない削除済みIDでも false")

	# DB未設定・空DBの安全ガード
	session.set_current_difficulty_id("diff_normal")
	session.battle_difficulty_db = BattleDifficultyDatabase.new()
	_assert(not MapEventCommand.evaluate_condition({ "condition_type": "difficulty", "difficulty_id": "diff_normal" }, session), "空の戦闘難易度DBでは false")
	session.battle_difficulty_db = null
	_assert(not MapEventCommand.evaluate_condition({ "condition_type": "difficulty", "difficulty_id": "diff_normal" }, session), "戦闘難易度DB null では false")


func _test_backward_compatibility_and_safety() -> void:
	var session := _build_test_session()
	session.set_flag("1", true)
	session.set_int_var("1", 42)
	session.gold = 500

	# 既存の3引数呼び出し＆旧辞書フォーマット互換
	_assert(MapEventCommand.evaluate_condition({ "condition_type": "flag", "flag_key": "1", "expected_flag": true }, session, ""), "既存 flag 条件の後方互換")
	_assert(MapEventCommand.evaluate_condition({ "condition_type": "int_var", "var_key": "1", "op": "==", "rhs_type": "const", "int_value": 42 }, session, ""), "既存 int_var 条件の後方互換")
	_assert(MapEventCommand.evaluate_condition({ "condition_type": "gold", "op": ">=", "gold_value": 500 }, session, ""), "既存 gold 条件の後方互換")
	_assert(MapEventCommand.evaluate_condition({ "condition_type": "gold", "gold_value": 400 }, session, ""), "op 未指定時は要約表示と同じ '>=' で評価される")

	# DB未設定・nullセッション時の安全ガード
	_assert(not MapEventCommand.evaluate_condition({ "condition_type": "timer" }, null), "session null でクラッシュせず false")
	var empty_session := MapRuntimeSession.new()
	_assert(not MapEventCommand.evaluate_condition({ "condition_type": "ally_character", "actor_id": "ally_1", "ally_sub_type": "general_condition", "condition_id": "c1" }, empty_session), "DB未設定セッションでクラッシュせず false")


func _test_runner_integration() -> void:
	var session := _build_test_session()
	var runner := MapEventRunner.new()
	root.add_child(runner)
	await process_frame

	var a1 := session.find_party_member("ally_1")
	a1.restore_runtime_state(1, 0, 20, 10, 0.0) # 20%
	runner.set_battle_context([a1], [])
	runner.set_character_resolver(func(t: String, _eid: String, _sk: String) -> Dictionary:
		return { "direction": 2 } if t == "player" else {}
	)

	var cmds: Array = [
		{
			"type": MapEventCommand.TYPE_CONDITIONAL_BRANCH,
			"condition_type": "battle_battler",
			"battler_team": "ally",
			"slot_index": 1,
			"battle_sub_type": "hp_rate",
			"op": "<=",
			"battle_rate_percent": 25.0,
			"then_commands": [
				{ "type": MapEventCommand.TYPE_SET_FLAG, "flag_key": "10", "value": true },
			],
			"else_commands": [],
		},
		{
			"type": MapEventCommand.TYPE_CONDITIONAL_BRANCH,
			"condition_type": "character",
			"character_target_type": "player",
			"character_direction": MapEventData.Direction.DOWN,
			"then_commands": [
				{ "type": MapEventCommand.TYPE_SET_FLAG, "flag_key": "11", "value": true },
			],
			"else_commands": [],
		},
	]
	await runner.run_game_start_event(cmds, session)
	_assert(session.get_flag("10"), "MapEventRunner 経由で戦闘バトラー条件分岐が成立")
	_assert(session.get_flag("11"), "MapEventRunner 経由でキャラクター向き条件分岐が成立")

	runner.clear_battle_context()
	runner.queue_free()
	await process_frame


func _test_editor_ui_smoke() -> void:
	var session := _build_test_session()
	var editor := MapEventCommandEditor.new()
	root.add_child(editor)
	await process_frame

	var overrides := {
		"battler_db": session.battler_db,
		"skill_db": session.skill_db,
		"equipment_db": session.equipment_db,
		"status_db": session.status_db,
		"condition_db": session.condition_db,
		"battle_difficulty_db": session.battle_difficulty_db,
		"job_db": session.job_db,
		"mastery_db": session.mastery_db,
		"system_db": session.system_db,
	}

	var test_cmds: Array = [
		{ "type": MapEventCommand.TYPE_CONDITIONAL_BRANCH, "condition_type": "timer", "timer_minutes": 1, "timer_seconds": 30, "op": "<=" },
		{ "type": MapEventCommand.TYPE_CONDITIONAL_BRANCH, "condition_type": "character", "character_target_type": "event_id", "character_event_id": "ev_1", "character_direction": MapEventData.Direction.UP },
		{ "type": MapEventCommand.TYPE_CONDITIONAL_BRANCH, "condition_type": "vehicle", "vehicle_type": "airship" },
		{ "type": MapEventCommand.TYPE_CONDITIONAL_BRANCH, "condition_type": "forged_equipment_count", "op": ">=", "forged_count_value": 3 },
		{ "type": MapEventCommand.TYPE_CONDITIONAL_BRANCH, "condition_type": "difficulty", "difficulty_id": "diff_hard" },
		{ "type": MapEventCommand.TYPE_CONDITIONAL_BRANCH, "condition_type": "int_var", "op": "contains", "int_value": 1 },
		{ "type": MapEventCommand.TYPE_CONDITIONAL_BRANCH, "condition_type": "item_count", "item_kind": "equipment", "item_id": "item_potion", "op": ">=", "count_value": 1 },
	]
	for sub_opt: Dictionary in MapEventCommand.COND_ALLY_SUBTYPE_OPTIONS:
		test_cmds.append({
			"type": MapEventCommand.TYPE_CONDITIONAL_BRANCH,
			"condition_type": "ally_character",
			"actor_id": "ally_1",
			"ally_sub_type": str(sub_opt["id"]),
		})
	for bsub_opt: Dictionary in MapEventCommand.COND_BATTLE_BATTLER_SUBTYPE_OPTIONS:
		test_cmds.append({
			"type": MapEventCommand.TYPE_CONDITIONAL_BRANCH,
			"condition_type": "battle_battler",
			"battler_team": "ally",
			"slot_index": 1,
			"battle_sub_type": str(bsub_opt["id"]),
		})

	editor.open_for_command_list("条件分岐拡張UIスモーク", test_cmds, false, overrides)
	await process_frame

	for i in range(test_cmds.size()):
		editor._selected_idx = i
		editor._rebuild_detail()
		var summary := MapEventCommand.format_summary(test_cmds[i], editor._get_db_context())
		_assert(editor._detail_box.get_child_count() > 2 and summary.begins_with("◆条件分岐:"), "エディタUI＆要約生成OK: %s" % summary)

	_assert(str(test_cmds[5].get("op", "")) == ">=", "数値系条件に文字列演算子 'contains' が残っていたら '>=' へ自動補正")
	_assert(str(test_cmds[6].get("item_id", "")) == "eq_sword", "item_count の種別切替後に古いアイテムIDが残っていたら先頭装備IDへ自動補正")

	editor.hide()
	editor.queue_free()
	await process_frame
