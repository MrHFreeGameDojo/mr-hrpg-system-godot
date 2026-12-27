extends SceneTree

## オートバトル関連機能の単体テスト。
## - 作戦タイプ5種（バランス/攻撃/回復/補助/節約）の回復ライン・行動方針
## - オートコマンドで使用禁止スキルの除外
## - 節約型（コスト・CTありスキル除外、0コスト＆CT0スキルは使用）
## - 補助型（攻撃技不使用）
## - 状態異常のオートバトル優先度加算値反映・重複付与除外
## - 単体/全体評価（実効ダメージ・実効回復量）
## - フォールバック（有効行動なし時は防御）

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	print("=== test_auto_battle_system 開始 ===")
	_test_properties_and_persistence()
	_test_tactic_heal_thresholds()
	_test_auto_ai_heal_revive_and_cure_priority()
	_test_auto_ai_attack_scope_and_support()
	_test_auto_ai_save_and_forbid_and_fallback()
	_test_enemy_buff_dispel_and_duplicate_avoidance()
	await _test_database_editor_ui()
	print("=== 完了: PASS=%d / FAIL=%d ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _assert_true(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] ", msg)
	else:
		_failed += 1
		printerr("  [FAIL] ", msg)


func _assert_eq(actual: Variant, expected: Variant, msg: String) -> void:
	_assert_true(actual == expected, "%s (actual=%s, expected=%s)" % [msg, str(actual), str(expected)])


func _assert_near(actual: float, expected: float, msg: String) -> void:
	_assert_true(absf(actual - expected) < 0.001, "%s (actual=%.3f, expected=%.3f)" % [msg, actual, expected])


func _make_battler(bid: String, name: String, is_ally: bool, hp: int = 100, atk: int = 30, skills: Array = []) -> BattlerData:
	var b := BattlerData.new()
	b.battler_id = bid
	b.display_name = name
	b.is_ally = is_ally
	b.max_hp = hp
	b.max_mp = 100
	b.max_tp = 100
	b.attack = atk
	b.defense = 0
	b.magic_attack = atk
	b.magic_defense = 0
	b.agility = 20
	b.skills = Array(skills, TYPE_OBJECT, &"SkillData", null)
	return b


func _make_bm(skills: Array = [], statuses: Array = []) -> BattleManager:
	var bm := BattleManager.new()
	var sdb := SkillDatabase.new()
	sdb.skills = Array(skills, TYPE_OBJECT, &"SkillData", null)
	bm.skill_database = sdb
	var stdb := StatusEffectDatabase.new()
	stdb.status_effects = Array(statuses, TYPE_OBJECT, &"StatusEffectData", null)
	bm.status_effect_database = stdb
	bm.battle_mode = BattleManager.BATTLE_MODE_TURN_BASED
	bm.auto_finish_presentation = true
	root.add_child(bm)
	return bm


func _test_properties_and_persistence() -> void:
	print("--- 1. プロパティ保存・再読み込み ---")
	var b := BattlerData.new()
	b.is_ally = true
	b.auto_battle_ai = true
	b.lock_auto_tactic = true
	var sk := SkillData.new()
	sk.forbid_auto_command = true
	var st := StatusEffectData.new()
	st.auto_battle_priority_bonus = 75
	var sys := GameSystemDatabase.new()
	sys.show_battle_auto_command = true

	var pb := "user://__tmp_ab_b.tres"
	var psk := "user://__tmp_ab_sk.tres"
	var pst := "user://__tmp_ab_st.tres"
	var psys := "user://__tmp_ab_sys.tres"
	ResourceSaver.save(b, pb)
	ResourceSaver.save(sk, psk)
	ResourceSaver.save(st, pst)
	ResourceSaver.save(sys, psys)
	var lb := ResourceLoader.load(pb, "", ResourceLoader.CACHE_MODE_IGNORE) as BattlerData
	var lsk := ResourceLoader.load(psk, "", ResourceLoader.CACHE_MODE_IGNORE) as SkillData
	var lst := ResourceLoader.load(pst, "", ResourceLoader.CACHE_MODE_IGNORE) as StatusEffectData
	var lsys := ResourceLoader.load(psys, "", ResourceLoader.CACHE_MODE_IGNORE) as GameSystemDatabase
	_assert_true(lb.auto_battle_ai and lb.lock_auto_tactic, "BattlerData オート項目保持")
	_assert_true(lsk.forbid_auto_command, "SkillData forbid_auto_command 保持")
	_assert_eq(lst.auto_battle_priority_bonus, 75, "StatusEffectData 優先度加算値 保持")
	_assert_true(lsys.show_battle_auto_command, "GameSystemDatabase 戦闘時オートコマンド表示 保持")
	for p: String in [pb, psk, pst, psys]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _test_tactic_heal_thresholds() -> void:
	print("--- 2. 作戦タイプ別回復ライン ---")
	_assert_near(BattleManager.get_auto_tactic_heal_threshold(BattleManager.AUTO_TACTIC_BALANCED), 0.50, "バランス型 50%")
	_assert_near(BattleManager.get_auto_tactic_heal_threshold(BattleManager.AUTO_TACTIC_ATTACK), 0.10, "攻撃型 10%")
	_assert_near(BattleManager.get_auto_tactic_heal_threshold(BattleManager.AUTO_TACTIC_HEAL), 0.80, "回復型 80%")
	_assert_near(BattleManager.get_auto_tactic_heal_threshold(BattleManager.AUTO_TACTIC_SUPPORT), 0.40, "補助型 40%")
	_assert_near(BattleManager.get_auto_tactic_heal_threshold(BattleManager.AUTO_TACTIC_SAVE), 0.50, "節約型 50%")


func _test_auto_ai_heal_revive_and_cure_priority() -> void:
	print("--- 3. 蘇生・回復（回復ライン差）・状態異常解除（優先度加算値） ---")
	var st_low := StatusEffectData.new()
	st_low.status_id = "st_low"
	st_low.is_debuff = true
	st_low.auto_battle_priority_bonus = 0
	var st_high := StatusEffectData.new()
	st_high.status_id = "st_high"
	st_high.is_debuff = true
	st_high.auto_battle_priority_bonus = 200

	var sk_heal := SkillData.new()
	sk_heal.skill_id = "sk_heal"
	sk_heal.action_type = BattleAction.ACTION_TYPE_HEAL
	sk_heal.target_scope = SkillData.TARGET_SCOPE_SINGLE_ALLY
	sk_heal.attack_power_multiplier = 0.0
	sk_heal.base_power = 80
	sk_heal.mp_cost = 5

	var sk_revive := SkillData.new()
	sk_revive.skill_id = "sk_revive"
	sk_revive.action_type = BattleAction.ACTION_TYPE_HEAL
	sk_revive.target_scope = SkillData.TARGET_SCOPE_SINGLE_ALLY
	sk_revive.revive_target = true
	sk_revive.base_power = 50
	sk_revive.mp_cost = 10

	var sk_cure_low := SkillData.new()
	sk_cure_low.skill_id = "sk_cure_low"
	sk_cure_low.action_type = BattleAction.ACTION_TYPE_BUFF_DEBUFF
	sk_cure_low.target_scope = SkillData.TARGET_SCOPE_SINGLE_ALLY
	var rl := StatusRemoveEntry.new()
	rl.status_id = "st_low"
	rl.chance = 1.0
	sk_cure_low.status_removes = Array([rl], TYPE_OBJECT, &"StatusRemoveEntry", null)

	var sk_cure_high := SkillData.new()
	sk_cure_high.skill_id = "sk_cure_high"
	sk_cure_high.action_type = BattleAction.ACTION_TYPE_BUFF_DEBUFF
	sk_cure_high.target_scope = SkillData.TARGET_SCOPE_SINGLE_ALLY
	var rh := StatusRemoveEntry.new()
	rh.status_id = "st_high"
	rh.chance = 1.0
	sk_cure_high.status_removes = Array([rh], TYPE_OBJECT, &"StatusRemoveEntry", null)

	var a1_data := _make_battler("a1", "僧侶", true, 100, 20, [sk_heal, sk_revive, sk_cure_low, sk_cure_high])
	var a2_data := _make_battler("a2", "戦士", true, 100, 20)
	var e1_data := _make_battler("e1", "敵", false, 200, 10)
	var bm := _make_bm([sk_heal, sk_revive, sk_cure_low, sk_cure_high], [st_low, st_high])

	var a1 := BattlerState.new()
	a1.initialize_from_data(a1_data, 1, BattleManager.BATTLE_TEAM_PLAYER)
	var a2 := BattlerState.new()
	a2.initialize_from_data(a2_data, 2, BattleManager.BATTLE_TEAM_PLAYER)
	a2.apply_damage(30) # HP 70%

	bm.start_battle_with_party_states(Array([a1, a2], TYPE_OBJECT, &"BattlerState", null), Array([e1_data], TYPE_OBJECT, &"BattlerData", null))

	# HP 70%: 回復型(80%) -> 回復 / 攻撃型(10%) -> 攻撃
	var act_heal_mode := bm.choose_auto_battle_action(a1, BattleManager.AUTO_TACTIC_HEAL)
	_assert_eq(act_heal_mode.skill_id, "sk_heal", "HP70%時 回復型(80%)は回復技を選択")
	var act_atk_mode := bm.choose_auto_battle_action(a1, BattleManager.AUTO_TACTIC_ATTACK)
	_assert_true(act_atk_mode.skill_id != "sk_heal", "HP70%時 攻撃型(10%)は回復せず攻撃")

	# 状態異常解除: 優先度加算値が高い st_high の解除技を優先
	a2.add_or_refresh_status_effect(st_low, 3)
	a2.add_or_refresh_status_effect(st_high, 3)
	var act_cure := bm.choose_auto_battle_action(a1, BattleManager.AUTO_TACTIC_BALANCED)
	_assert_eq(act_cure.skill_id, "sk_cure_high", "オートバトル優先度加算値が高い状態異常の解除を優先")

	# 戦闘不能味方がいる場合は蘇生技を最優先
	a2.apply_damage(999)
	var act_rev := bm.choose_auto_battle_action(a1, BattleManager.AUTO_TACTIC_BALANCED)
	_assert_eq(act_rev.skill_id, "sk_revive", "戦闘不能の味方がいる場合は蘇生技を選択")
	bm.queue_free()


func _test_auto_ai_attack_scope_and_support() -> void:
	print("--- 4. 攻撃範囲評価（単体vs全体） & 補助型 ---")
	var sk_single := SkillData.new()
	sk_single.skill_id = "sk_single"
	sk_single.action_type = BattleAction.ACTION_TYPE_SKILL_PHYSICAL
	sk_single.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	sk_single.attack_power_multiplier = 0.0
	sk_single.base_power = 90

	var sk_all := SkillData.new()
	sk_all.skill_id = "sk_all"
	sk_all.action_type = BattleAction.ACTION_TYPE_SKILL_PHYSICAL
	sk_all.target_scope = SkillData.TARGET_SCOPE_ALL_ENEMIES
	sk_all.attack_power_multiplier = 0.0
	sk_all.base_power = 60

	var a_data := _make_battler("a", "勇者", true, 100, 20, [sk_single, sk_all])
	var e1 := _make_battler("e1", "敵1", false, 200, 10)
	var e2 := _make_battler("e2", "敵2", false, 200, 10)
	var e3 := _make_battler("e3", "敵3", false, 200, 10)

	# 敵3体なら全体技(60*3=180 > 90)
	var bm_multi := _make_bm([sk_single, sk_all])
	bm_multi.start_battle(Array([a_data], TYPE_OBJECT, &"BattlerData", null), Array([e1, e2, e3], TYPE_OBJECT, &"BattlerData", null))
	var actor_m := bm_multi.get_battler_state(bm_multi.get_alive_battler_ids(BattleManager.BATTLE_TEAM_PLAYER)[0])
	var act_m := bm_multi.choose_auto_battle_action(actor_m, BattleManager.AUTO_TACTIC_ATTACK)
	_assert_eq(act_m.skill_id, "sk_all", "敵複数時は合計効率の高い全体技を選択")
	bm_multi.queue_free()

	# 敵1体なら単体高火力技(90 > 60)
	var bm_one := _make_bm([sk_single, sk_all])
	bm_one.start_battle(Array([a_data], TYPE_OBJECT, &"BattlerData", null), Array([e1], TYPE_OBJECT, &"BattlerData", null))
	var actor_o := bm_one.get_battler_state(bm_one.get_alive_battler_ids(BattleManager.BATTLE_TEAM_PLAYER)[0])
	var act_o := bm_one.choose_auto_battle_action(actor_o, BattleManager.AUTO_TACTIC_ATTACK)
	_assert_eq(act_o.skill_id, "sk_single", "敵1体時は単体高火力技を選択")
	bm_one.queue_free()


func _test_auto_ai_save_and_forbid_and_fallback() -> void:
	print("--- 5. 節約型・使用禁止・補助型フォールバック ---")
	var sk_cost := SkillData.new()
	sk_cost.skill_id = "sk_cost"
	sk_cost.action_type = BattleAction.ACTION_TYPE_SKILL_PHYSICAL
	sk_cost.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	sk_cost.base_power = 200
	sk_cost.mp_cost = 5

	var sk_ct := SkillData.new()
	sk_ct.skill_id = "sk_ct"
	sk_ct.action_type = BattleAction.ACTION_TYPE_SKILL_PHYSICAL
	sk_ct.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	sk_ct.base_power = 200
	sk_ct.cooldown_turns = 2

	var sk_free := SkillData.new()
	sk_free.skill_id = "sk_free"
	sk_free.action_type = BattleAction.ACTION_TYPE_SKILL_PHYSICAL
	sk_free.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	sk_free.base_power = 80

	var sk_forbid := SkillData.new()
	sk_forbid.skill_id = "sk_forbid"
	sk_forbid.action_type = BattleAction.ACTION_TYPE_SKILL_PHYSICAL
	sk_forbid.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	sk_forbid.base_power = 999
	sk_forbid.forbid_auto_command = true

	var a_data := _make_battler("as", "節約家", true, 100, 10, [sk_cost, sk_ct, sk_free, sk_forbid])
	var e_data := _make_battler("es", "敵", false, 500, 10)
	var bm := _make_bm([sk_cost, sk_ct, sk_free, sk_forbid])
	bm.start_battle(Array([a_data], TYPE_OBJECT, &"BattlerData", null), Array([e_data], TYPE_OBJECT, &"BattlerData", null))
	var actor := bm.get_battler_state(bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_PLAYER)[0])

	var act_save := bm.choose_auto_battle_action(actor, BattleManager.AUTO_TACTIC_SAVE)
	_assert_eq(act_save.skill_id, "sk_free", "節約型はコスト・CT・禁止スキルを除外し0コストCT0スキルを選択")

	# 補助型で補助・回復技が一切ない場合は防御フォールバック（攻撃技不使用）
	var act_sup := bm.choose_auto_battle_action(actor, BattleManager.AUTO_TACTIC_SUPPORT)
	_assert_eq(act_sup.action_type, BattleAction.ACTION_TYPE_GUARD, "補助型で有効な補助/回復技がない場合は防御")
	bm.queue_free()


func _test_enemy_buff_dispel_and_duplicate_avoidance() -> void:
	print("--- 6. 敵バフ解除 & 重複付与回避 ---")
	var st_buff := StatusEffectData.new()
	st_buff.status_id = "st_atk_up"
	st_buff.is_debuff = false
	st_buff.min_duration = 3
	st_buff.max_duration = 3

	var sk_dispel := SkillData.new()
	sk_dispel.skill_id = "sk_dispel"
	sk_dispel.action_type = BattleAction.ACTION_TYPE_BUFF_DEBUFF
	sk_dispel.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	var rm := StatusRemoveEntry.new()
	rm.status_id = "st_atk_up"
	rm.chance = 1.0
	sk_dispel.status_removes = Array([rm], TYPE_OBJECT, &"StatusRemoveEntry", null)

	var sk_buff := SkillData.new()
	sk_buff.skill_id = "sk_buff"
	sk_buff.action_type = BattleAction.ACTION_TYPE_BUFF_DEBUFF
	sk_buff.target_scope = SkillData.TARGET_SCOPE_SINGLE_ALLY
	var inf := StatusInflictEntry.new()
	inf.status_id = "st_atk_up"
	inf.chance = 1.0
	sk_buff.status_inflicts = Array([inf], TYPE_OBJECT, &"StatusInflictEntry", null)

	var a_data := _make_battler("ad", "軍師", true, 100, 10, [sk_dispel, sk_buff])
	var e_data := _make_battler("ed", "敵", false, 500, 10)
	var bm := _make_bm([sk_dispel, sk_buff], [st_buff])
	bm.start_battle(Array([a_data], TYPE_OBJECT, &"BattlerData", null), Array([e_data], TYPE_OBJECT, &"BattlerData", null))
	var actor := bm.get_battler_state(bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_PLAYER)[0])
	var enemy := bm.get_battler_state(bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0])

	enemy.add_or_refresh_status_effect(st_buff, 3)
	var act_dis := bm.choose_auto_battle_action(actor, BattleManager.AUTO_TACTIC_SUPPORT)
	_assert_eq(act_dis.skill_id, "sk_dispel", "敵にバフがかかっている場合はバフ解除技を選択")

	# 敵バフが消えて味方自身に既に同じバフがある場合、重複付与せず防御
	enemy.remove_status_effect("st_atk_up")
	actor.add_or_refresh_status_effect(st_buff, 3)
	var act_dup := bm.choose_auto_battle_action(actor, BattleManager.AUTO_TACTIC_SUPPORT)
	_assert_eq(act_dup.action_type, BattleAction.ACTION_TYPE_GUARD, "既に同じバフが付与されている対象には無駄な重ねがけをしない")
	bm.queue_free()


func _test_database_editor_ui() -> void:
	print("--- 7. DatabaseEditor オートバトルUI確認 ---")
	var db_scene: PackedScene = load("res://editor/scenes/database_editor_scene.tscn")
	var ed = db_scene.instantiate()
	root.add_child(ed)
	await process_frame
	await process_frame
	_assert_true(_find_label_recursive(ed._system_detail_box, "戦闘時オートコマンド表示"), "システムDBに「戦闘時オートコマンド表示」UIあり")
	ed.queue_free()
	await process_frame


func _find_label_recursive(node: Node, target_text: String) -> bool:
	if node == null:
		return false
	if node is Label and (node as Label).text == target_text:
		return true
	if node is CheckBox and (node as CheckBox).text == target_text:
		return true
	for ch in node.get_children():
		if _find_label_recursive(ch, target_text):
			return true
	return false
