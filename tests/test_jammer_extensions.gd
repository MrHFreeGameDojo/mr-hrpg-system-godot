extends SceneTree

## ジャマー＆リアクション系パッシブ統合機能の単体テスト。
## - 追加トリガー11種（戦闘開始/ターン開始/ターン終了/被ダメ/回避/ガード/与ダメ/与クリ/自身戦闘不能/味方戦闘不能/敵戦闘不能）
## - パターンA（DB設定準拠・単体ランダム）＆パターンB（対象固定・対味方無効）
## - 既存 ENEMY_ATTACK / ALLY_ATTACK との重複確認
## - 追加効果5項目（自身HP/MP/TP回復・自身状態付与[耐性・弱点無視]・自身状態解除）

var _passed: int = 0
var _failed: int = 0
var _action_logs: Array[Dictionary] = []


func _init() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	print("=== test_jammer_extensions 開始 ===")
	_test_trigger_constants()
	await _test_battle_turn_timing_jammers()
	await _test_self_take_damage_evade_guard_and_enemy_attack_diff()
	await _test_self_deal_damage_critical_and_ally_attack_diff()
	await _test_defeat_triggers_and_self_effects()
	await _test_self_effects_use_owner_stats_and_ignore_status_resistance()
	_test_jammer_entry_persistence()
	await _test_database_editor_jammer_ui()
	print("=== 完了: PASS=%d / FAIL=%d ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _wait_for_command(bm: BattleManager, max_frames: int = 30) -> bool:
	for _i in range(max_frames):
		var st := bm.get_current_state()
		if st == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND and bm.get_active_actor_id() >= 0:
			return true
		if st == BattleManager.BATTLE_STATE_VICTORY or st == BattleManager.BATTLE_STATE_DEFEAT or st == BattleManager.BATTLE_STATE_ESCAPED or st == BattleManager.BATTLE_STATE_DRAW:
			return false
		await process_frame
	return false


func _submit_and_wait(bm: BattleManager, act: BattleAction) -> bool:
	bm.submit_action(act)
	return await _wait_for_command(bm)


func _assert_true(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] ", msg)
	else:
		_failed += 1
		printerr("  [FAIL] ", msg)


func _assert_eq(actual: Variant, expected: Variant, msg: String) -> void:
	_assert_true(actual == expected, "%s (actual=%s, expected=%s)" % [msg, str(actual), str(expected)])


func _assert_near(actual: float, expected: float, msg: String, eps: float = 0.05) -> void:
	_assert_true(absf(actual - expected) <= eps, "%s (actual=%.3f, expected=%.3f)" % [msg, actual, expected])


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
	_action_logs.clear()
	bm.action_executed.connect(func(res: Dictionary) -> void:
		_action_logs.append(res)
	)
	root.add_child(bm)
	return bm


func _make_battler(bid: String, name: String, is_ally: bool, hp: int = 500, atk: int = 50, def_v: int = 10, agi: int = 20, lv: int = 10) -> BattlerData:
	var b := BattlerData.new()
	b.battler_id = bid
	b.display_name = name
	b.is_ally = is_ally
	b.level = lv
	b.max_hp = hp
	b.max_mp = 200
	b.max_tp = 100
	b.attack = atk
	b.defense = def_v
	b.magic_attack = atk
	b.magic_defense = def_v
	b.agility = agi
	b.hit_rate = 1.0
	b.evasion_rate = 0.0
	b.critical_rate = 0.0
	return b


func _make_attack_skill(sid: String, name: String, power: int = 40, scope: int = SkillData.TARGET_SCOPE_SINGLE_ENEMY, ignore_eva: bool = false, force_crit: bool = false) -> SkillData:
	var sk := SkillData.new()
	sk.skill_id = sid
	sk.display_name = name
	sk.action_type = BattleAction.ACTION_TYPE_SKILL_PHYSICAL
	sk.damage_type = BattleAction.DAMAGE_TYPE_PHYSICAL
	sk.target_scope = scope
	sk.attack_power_multiplier = 0.0
	sk.defense_power_multiplier = 0.0
	sk.base_power = power
	sk.hp_damage_variance = 0.0
	sk.success_rate = 1.0
	sk.affected_by_hit_rate = false
	sk.ignore_evasion = ignore_eva
	sk.ignore_guard = false
	sk.can_critical = force_crit
	return sk


func _make_jammer(trig: int, sid: String = "") -> JammerEntry:
	var j := JammerEntry.new()
	j.trigger_type = trig
	j.skill_id = sid
	j.trigger_rate = 1.0
	return j


func _find_jammer_logs(trig: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in _action_logs:
		if bool(e.get("is_jammer", false)) and int(e.get("jammer_trigger_type", -1)) == trig:
			out.append(e)
	return out


func _test_trigger_constants() -> void:
	print("--- 1. トリガー定数確認 ---")
	_assert_eq(BattleManager.JAMMER_TRIGGER_BATTLE_START, 7, "BATTLE_START == 7")
	_assert_eq(BattleManager.JAMMER_TRIGGER_TURN_START, 8, "TURN_START == 8")
	_assert_eq(BattleManager.JAMMER_TRIGGER_TURN_END, 9, "TURN_END == 9")
	_assert_eq(BattleManager.JAMMER_TRIGGER_SELF_TAKE_DAMAGE, 10, "SELF_TAKE_DAMAGE == 10")
	_assert_eq(BattleManager.JAMMER_TRIGGER_SELF_EVADE, 11, "SELF_EVADE == 11")
	_assert_eq(BattleManager.JAMMER_TRIGGER_SELF_GUARD, 12, "SELF_GUARD == 12")
	_assert_eq(BattleManager.JAMMER_TRIGGER_SELF_DEAL_DAMAGE, 13, "SELF_DEAL_DAMAGE == 13")
	_assert_eq(BattleManager.JAMMER_TRIGGER_SELF_DEAL_CRITICAL, 14, "SELF_DEAL_CRITICAL == 14")
	_assert_eq(BattleManager.JAMMER_TRIGGER_SELF_DEFEATED, 15, "SELF_DEFEATED == 15")
	_assert_eq(BattleManager.JAMMER_TRIGGER_ALLY_DEFEATED, 16, "ALLY_DEFEATED == 16")
	_assert_eq(BattleManager.JAMMER_TRIGGER_ENEMY_DEFEATED, 17, "ENEMY_DEFEATED == 17")


func _test_battle_turn_timing_jammers() -> void:
	print("--- 2. 戦闘開始・ターン開始・ターン終了（パターンA） ---")
	var sk_bs := _make_attack_skill("sk_bs", "先制波動", 20, SkillData.TARGET_SCOPE_SINGLE_ENEMY)
	var sk_ts := _make_attack_skill("sk_ts", "開戦追撃", 15, SkillData.TARGET_SCOPE_SINGLE_ENEMY)
	var sk_te := _make_attack_skill("sk_te", "終端波動", 10, SkillData.TARGET_SCOPE_SINGLE_ENEMY)

	var ally := _make_battler("ally_t", "勇者", true, 500, 50, 10, 50)
	ally.jammers = Array([
		_make_jammer(BattleManager.JAMMER_TRIGGER_BATTLE_START, "sk_bs"),
		_make_jammer(BattleManager.JAMMER_TRIGGER_TURN_START, "sk_ts"),
		_make_jammer(BattleManager.JAMMER_TRIGGER_TURN_END, "sk_te"),
	], TYPE_OBJECT, &"JammerEntry", null)
	var e1 := _make_battler("e1", "敵1", false, 500, 10, 0, 10)
	var e2 := _make_battler("e2", "敵2", false, 500, 10, 0, 10)

	var bm := _make_bm([sk_bs, sk_ts, sk_te])
	bm.start_battle(Array([ally], TYPE_OBJECT, &"BattlerData", null), Array([e1, e2], TYPE_OBJECT, &"BattlerData", null))
	await _wait_for_command(bm)

	var bs_logs := _find_jammer_logs(BattleManager.JAMMER_TRIGGER_BATTLE_START)
	_assert_eq(bs_logs.size(), 1, "戦闘開始時ジャマーが1回発動")
	if bs_logs.size() == 1:
		var t_res: Array = bs_logs[0].get("targets", [])
		_assert_eq(t_res.size(), 1, "パターンA単体対象はランダム1体")

	var ts_logs := _find_jammer_logs(BattleManager.JAMMER_TRIGGER_TURN_START)
	_assert_eq(ts_logs.size(), 1, "ターン1開始時ジャマーが1回発動")

	# 味方・敵が待機してターン1終了させる
	for _step in range(15):
		if not await _wait_for_command(bm):
			break
		var aid := bm.get_active_actor_id()
		var wait_act := BattleAction.new()
		wait_act.action_type = BattleAction.ACTION_TYPE_WAIT
		wait_act.target_scope = SkillData.TARGET_SCOPE_SELF
		wait_act.actor_id = aid
		wait_act.target_ids = PackedInt32Array([aid])
		bm.submit_action(wait_act)
		for _f in range(5):
			await process_frame
			if not _find_jammer_logs(BattleManager.JAMMER_TRIGGER_TURN_END).is_empty():
				break
			if bm.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND:
				break
		if not _find_jammer_logs(BattleManager.JAMMER_TRIGGER_TURN_END).is_empty():
			break

	var te_logs := _find_jammer_logs(BattleManager.JAMMER_TRIGGER_TURN_END)
	_assert_true(te_logs.size() >= 1, "ターン終了時ジャマーが発動")
	bm.queue_free()


func _test_self_take_damage_evade_guard_and_enemy_attack_diff() -> void:
	print("--- 3. 被ダメ / 回避 / ガード ＆ 既存ENEMY_ATTACKとの差異 ---")
	var sk_dmg := _make_attack_skill("sk_cnt_dmg", "被弾反撃", 25, SkillData.TARGET_SCOPE_ALL_ENEMIES) # DBは全体だがパターンBで固定
	var sk_eva := _make_attack_skill("sk_cnt_eva", "回避反撃", 30, SkillData.TARGET_SCOPE_SELF) # DBは自身だがパターンBで敵に固定
	var sk_grd := _make_attack_skill("sk_cnt_grd", "盾反撃", 35, SkillData.TARGET_SCOPE_ALL_ENEMIES)
	var sk_ea := _make_attack_skill("sk_old_ea", "旧敵攻撃反応", 10)
	var sk_atk := _make_attack_skill("sk_e_atk", "敵攻撃", 40)
	sk_atk.affected_by_hit_rate = true

	# 3-A: 被ダメージ時 (通常ヒット)
	var ally_d := _make_battler("ally_d", "騎士", true, 500, 50, 0, 10)
	ally_d.jammers = Array([
		_make_jammer(BattleManager.JAMMER_TRIGGER_SELF_TAKE_DAMAGE, "sk_cnt_dmg"),
		_make_jammer(BattleManager.JAMMER_TRIGGER_ENEMY_ATTACK, "sk_old_ea"),
	], TYPE_OBJECT, &"JammerEntry", null)
	var e1 := _make_battler("e1", "殴る敵", false, 500, 50, 0, 50)
	var e2 := _make_battler("e2", "別敵", false, 500, 50, 0, 1)
	var bm := _make_bm([sk_dmg, sk_ea, sk_atk])
	bm.start_battle(Array([ally_d], TYPE_OBJECT, &"BattlerData", null), Array([e1, e2], TYPE_OBJECT, &"BattlerData", null))
	await _wait_for_command(bm)
	var e1_id: int = bm.get_active_actor_id()
	var act := sk_atk.to_battle_action(e1_id, PackedInt32Array([bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_PLAYER)[0]]))
	bm.submit_action(act)
	await _wait_for_command(bm)
	var dmg_logs := _find_jammer_logs(BattleManager.JAMMER_TRIGGER_SELF_TAKE_DAMAGE)
	_assert_eq(dmg_logs.size(), 1, "被ダメージ時に SELF_TAKE_DAMAGE が発動")
	if dmg_logs.size() == 1:
		var t_res: Array = dmg_logs[0].get("targets", [])
		_assert_eq(t_res.size(), 1, "パターンB: スキルDBが全体でも攻撃した敵1体に固定")
		_assert_eq(int(t_res[0].get("target_id", -1)), e1_id, "対象が攻撃した敵に一致")
	_assert_eq(_find_jammer_logs(BattleManager.JAMMER_TRIGGER_ENEMY_ATTACK).size(), 1, "既存 ENEMY_ATTACK も独立に発動")
	bm.queue_free()

	# 3-B: 回避時 (SELF_TAKE_DAMAGE は不発動、SELF_EVADE は発動、ENEMY_ATTACK は発動)
	var ally_e := _make_battler("ally_e", "忍者", true, 500, 50, 0, 10)
	ally_e.evasion_rate = 1.0
	ally_e.jammers = Array([
		_make_jammer(BattleManager.JAMMER_TRIGGER_SELF_TAKE_DAMAGE, "sk_cnt_dmg"),
		_make_jammer(BattleManager.JAMMER_TRIGGER_SELF_EVADE, "sk_cnt_eva"),
		_make_jammer(BattleManager.JAMMER_TRIGGER_ENEMY_ATTACK, "sk_old_ea"),
	], TYPE_OBJECT, &"JammerEntry", null)
	var e3 := _make_battler("e3", "敵3", false, 500, 50, 0, 50)
	var bm2 := _make_bm([sk_dmg, sk_eva, sk_ea, sk_atk])
	bm2.start_battle(Array([ally_e], TYPE_OBJECT, &"BattlerData", null), Array([e3], TYPE_OBJECT, &"BattlerData", null))
	await _wait_for_command(bm2)
	var e3_id: int = bm2.get_active_actor_id()
	bm2.submit_action(sk_atk.to_battle_action(e3_id, PackedInt32Array([bm2.get_alive_battler_ids(BattleManager.BATTLE_TEAM_PLAYER)[0]])))
	await _wait_for_command(bm2)
	_assert_eq(_find_jammer_logs(BattleManager.JAMMER_TRIGGER_SELF_TAKE_DAMAGE).size(), 0, "回避時は SELF_TAKE_DAMAGE 不発動")
	_assert_eq(_find_jammer_logs(BattleManager.JAMMER_TRIGGER_SELF_EVADE).size(), 1, "回避時は SELF_EVADE が発動")
	if _find_jammer_logs(BattleManager.JAMMER_TRIGGER_SELF_EVADE).size() == 1:
		var eva_t: Array = _find_jammer_logs(BattleManager.JAMMER_TRIGGER_SELF_EVADE)[0].get("targets", [])
		_assert_eq(int(eva_t[0].get("target_id", -1)), e3_id, "回避反撃の対象が攻撃した敵に固定")
	_assert_eq(_find_jammer_logs(BattleManager.JAMMER_TRIGGER_ENEMY_ATTACK).size(), 1, "回避時も既存 ENEMY_ATTACK は発動（仕様差を確認）")
	bm2.queue_free()

	# 3-C: ガード時
	var ally_g := _make_battler("ally_g", "重騎士", true, 500, 50, 0, 60)
	ally_g.guard_rate = 1.0
	ally_g.jammers = Array([_make_jammer(BattleManager.JAMMER_TRIGGER_SELF_GUARD, "sk_cnt_grd")], TYPE_OBJECT, &"JammerEntry", null)
	var e4 := _make_battler("e4", "敵4", false, 500, 50, 0, 10)
	var bm3 := _make_bm([sk_grd, sk_atk])
	bm3.start_battle(Array([ally_g], TYPE_OBJECT, &"BattlerData", null), Array([e4], TYPE_OBJECT, &"BattlerData", null))
	await _wait_for_command(bm3)
	var ag_id: int = bm3.get_active_actor_id()
	var grd_act := BattleAction.new()
	grd_act.action_type = BattleAction.ACTION_TYPE_GUARD
	grd_act.target_scope = SkillData.TARGET_SCOPE_SELF
	grd_act.actor_id = ag_id
	grd_act.target_ids = PackedInt32Array([ag_id])
	await _submit_and_wait(bm3, grd_act)
	var e4_id: int = bm3.get_active_actor_id()
	await _submit_and_wait(bm3, sk_atk.to_battle_action(e4_id, PackedInt32Array([ag_id])))
	_assert_eq(_find_jammer_logs(BattleManager.JAMMER_TRIGGER_SELF_GUARD).size(), 1, "ガード時は SELF_GUARD が発動")
	bm3.queue_free()


func _test_self_deal_damage_critical_and_ally_attack_diff() -> void:
	print("--- 4. 与ダメ / 与クリティカル ＆ 既存ALLY_ATTACKとの差異 ---")
	var sk_follow := _make_attack_skill("sk_f", "追撃", 20)
	var sk_crit_f := _make_attack_skill("sk_cf", "会心追撃", 30)
	var sk_old_aa := _make_attack_skill("sk_old_aa", "旧味方追撃", 10)
	var sk_norm := _make_attack_skill("sk_norm", "攻撃", 40, SkillData.TARGET_SCOPE_SINGLE_ENEMY, true, false)
	var sk_crit := _make_attack_skill("sk_crit", "確定会心", 40, SkillData.TARGET_SCOPE_SINGLE_ENEMY, true, true)

	var a1 := _make_battler("a1", "味方1", true, 500, 50, 0, 100)
	var a2 := _make_battler("a2", "味方2", true, 500, 50, 0, 50)
	a2.critical_rate = 1.0
	a2.jammers = Array([
		_make_jammer(BattleManager.JAMMER_TRIGGER_SELF_DEAL_DAMAGE, "sk_f"),
		_make_jammer(BattleManager.JAMMER_TRIGGER_SELF_DEAL_CRITICAL, "sk_cf"),
		_make_jammer(BattleManager.JAMMER_TRIGGER_ALLY_ATTACK, "sk_old_aa"),
	], TYPE_OBJECT, &"JammerEntry", null)
	var enemy := _make_battler("en", "的", false, 9999, 10, 0, 1)

	var bm := _make_bm([sk_follow, sk_crit_f, sk_old_aa, sk_norm, sk_crit])
	bm.start_battle(Array([a1, a2], TYPE_OBJECT, &"BattlerData", null), Array([enemy], TYPE_OBJECT, &"BattlerData", null))
	await _wait_for_command(bm)
	var en_id: int = bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0]

	# a1（他味方）が攻撃 -> a2 の ALLY_ATTACK は発動するが SELF_DEAL_DAMAGE は発動しない
	bm.submit_action(sk_norm.to_battle_action(bm.get_active_actor_id(), PackedInt32Array([en_id])))
	await _wait_for_command(bm)
	_assert_eq(_find_jammer_logs(BattleManager.JAMMER_TRIGGER_ALLY_ATTACK).size(), 1, "味方攻撃時は既存 ALLY_ATTACK が発動")
	_assert_eq(_find_jammer_logs(BattleManager.JAMMER_TRIGGER_SELF_DEAL_DAMAGE).size(), 0, "他味方の攻撃では SELF_DEAL_DAMAGE 不発動")

	# a2 自身がクリティカル攻撃 -> SELF_DEAL_DAMAGE と SELF_DEAL_CRITICAL の両方が発動
	_action_logs.clear()
	await _submit_and_wait(bm, sk_crit.to_battle_action(bm.get_active_actor_id(), PackedInt32Array([en_id])))
	_assert_eq(_find_jammer_logs(BattleManager.JAMMER_TRIGGER_SELF_DEAL_DAMAGE).size(), 1, "自身の攻撃ヒットで SELF_DEAL_DAMAGE 発動")
	_assert_eq(_find_jammer_logs(BattleManager.JAMMER_TRIGGER_SELF_DEAL_CRITICAL).size(), 1, "自身のクリティカルで SELF_DEAL_CRITICAL 発動")
	bm.queue_free()


func _test_defeat_triggers_and_self_effects() -> void:
	print("--- 5. 戦闘不能トリガー（自身・味方・敵） ---")
	var sk_die := _make_attack_skill("sk_die", "道連れ", 50)
	var sk_rev := _make_attack_skill("sk_rev", "仇討ち", 60)
	var sk_win := _make_attack_skill("sk_win", "勝ち名乗り", 20)
	var sk_kill := _make_attack_skill("sk_kill", "一撃死", 9999)

	# 自身戦闘不能時＆味方戦闘不能時
	var a_dying := _make_battler("ad", "倒れる者", true, 10, 10, 0, 1)
	a_dying.jammers = Array([_make_jammer(BattleManager.JAMMER_TRIGGER_SELF_DEFEATED, "sk_die")], TYPE_OBJECT, &"JammerEntry", null)
	var a_watch := _make_battler("aw", "見守る者", true, 500, 10, 0, 1)
	a_watch.jammers = Array([_make_jammer(BattleManager.JAMMER_TRIGGER_ALLY_DEFEATED, "sk_rev")], TYPE_OBJECT, &"JammerEntry", null)
	var killer := _make_battler("kl", "暗殺者", false, 500, 50, 0, 100)
	var bm := _make_bm([sk_die, sk_rev, sk_kill])
	bm.start_battle(Array([a_dying, a_watch], TYPE_OBJECT, &"BattlerData", null), Array([killer], TYPE_OBJECT, &"BattlerData", null))
	await _wait_for_command(bm)
	var ad_id: int = bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_PLAYER)[0]
	bm.submit_action(sk_kill.to_battle_action(bm.get_active_actor_id(), PackedInt32Array([ad_id])))
	await _wait_for_command(bm)
	_assert_eq(_find_jammer_logs(BattleManager.JAMMER_TRIGGER_SELF_DEFEATED).size(), 1, "自身が倒れた時に SELF_DEFEATED が発動")
	_assert_eq(_find_jammer_logs(BattleManager.JAMMER_TRIGGER_ALLY_DEFEATED).size(), 1, "味方が倒れた時に ALLY_DEFEATED が発動")
	bm.queue_free()

	# 敵戦闘不能時（味方撃破では発動、敵同士の撃破では不発動）
	var a_slayer := _make_battler("as", "勇者", true, 500, 50, 0, 100)
	a_slayer.jammers = Array([_make_jammer(BattleManager.JAMMER_TRIGGER_ENEMY_DEFEATED, "sk_win")], TYPE_OBJECT, &"JammerEntry", null)
	var e_weak := _make_battler("ew", "雑魚敵", false, 10, 10, 0, 1)
	var e_boss := _make_battler("eb", "ボス", false, 500, 10, 0, 1)
	var bm2 := _make_bm([sk_win, sk_kill])
	bm2.start_battle(Array([a_slayer], TYPE_OBJECT, &"BattlerData", null), Array([e_weak, e_boss], TYPE_OBJECT, &"BattlerData", null))
	await _wait_for_command(bm2)
	var ew_id: int = bm2.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0]
	bm2.submit_action(sk_kill.to_battle_action(bm2.get_active_actor_id(), PackedInt32Array([ew_id])))
	await _wait_for_command(bm2)
	_assert_eq(_find_jammer_logs(BattleManager.JAMMER_TRIGGER_ENEMY_DEFEATED).size(), 1, "味方が敵を倒した時に ENEMY_DEFEATED が発動")
	bm2.queue_free()

	# 敵同士で敵を倒した場合は ENEMY_DEFEATED 不発動
	var a_obs := _make_battler("ao", "観測者", true, 500, 10, 0, 1)
	a_obs.jammers = Array([_make_jammer(BattleManager.JAMMER_TRIGGER_ENEMY_DEFEATED, "sk_win")], TYPE_OBJECT, &"JammerEntry", null)
	var e_atk := _make_battler("ea", "裏切り敵", false, 500, 50, 0, 100)
	var e_vic := _make_battler("ev", "被害敵", false, 10, 10, 0, 1)
	var bm3 := _make_bm([sk_win, sk_kill])
	bm3.start_battle(Array([a_obs], TYPE_OBJECT, &"BattlerData", null), Array([e_atk, e_vic], TYPE_OBJECT, &"BattlerData", null))
	await _wait_for_command(bm3)
	var ev_id: int = bm3.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[1]
	bm3.submit_action(sk_kill.to_battle_action(bm3.get_active_actor_id(), PackedInt32Array([ev_id])))
	await _wait_for_command(bm3)
	_assert_eq(_find_jammer_logs(BattleManager.JAMMER_TRIGGER_ENEMY_DEFEATED).size(), 0, "敵同士の戦闘不能では ENEMY_DEFEATED 不発動")
	bm3.queue_free()


func _test_self_effects_use_owner_stats_and_ignore_status_resistance() -> void:
	print("--- 6. 追加効果5項目（自身HP/MP/TP回復・状態付与[耐性無視]・状態解除） ---")
	var st_debuff := StatusEffectData.new()
	st_debuff.status_id = "st_cursed"
	st_debuff.display_name = "呪い"
	st_debuff.is_debuff = true
	st_debuff.min_duration = 3
	st_debuff.max_duration = 3

	var st_poison := StatusEffectData.new()
	st_poison.status_id = "st_poison"
	st_poison.display_name = "毒"
	st_poison.is_debuff = true
	st_poison.min_duration = 3
	st_poison.max_duration = 3

	var j := JammerEntry.new()
	j.trigger_type = BattleManager.JAMMER_TRIGGER_BATTLE_START
	j.skill_id = "" # スキル未設定・追加効果のみ
	j.stat_source = JammerEntry.JAMMER_STAT_SUBJECT # 対象者指定でも追加効果は自身基準
	j.trigger_rate = 1.0
	j.self_hp_recover_flat = 10.0
	j.self_hp_recover_max_rate = 0.1  # max_hp=500 -> +50
	j.self_hp_recover_level_rate = 2.0 # lv=10 -> +20 (合計 +80)
	j.self_mp_recover_flat = 5.0
	j.self_mp_recover_max_rate = 0.1  # max_mp=200 -> +20
	j.self_mp_recover_level_rate = 1.0 # lv=10 -> +10 (合計 +35)
	j.self_tp_recover_flat = 5.0
	j.self_tp_recover_max_rate = 0.1  # max_tp=100 -> +10
	j.self_tp_recover_level_rate = 0.5 # lv=10 -> +5 (合計 +20)
	var inf := StatusInflictEntry.new()
	inf.status_id = "st_cursed"
	inf.chance = 1.0
	j.self_status_inflicts = Array([inf], TYPE_OBJECT, &"StatusInflictEntry", null)
	var rem := StatusRemoveEntry.new()
	rem.status_id = "st_poison"
	rem.chance = 1.0
	j.self_status_removes = Array([rem], TYPE_OBJECT, &"StatusRemoveEntry", null)

	var ally := _make_battler("ally_fx", "保持者", true, 500, 10, 0, 10, 10)
	# 状態耐性 1.0（完全無効）を設定していても無視して付与されることを検証
	ally.status_resistances = { "st_cursed": 1.0 }
	ally.jammers = Array([j], TYPE_OBJECT, &"JammerEntry", null)
	var enemy := _make_battler("en_fx", "敵", false, 500, 10, 0, 1, 99)

	var bm := _make_bm([], [st_debuff, st_poison])
	# 戦闘開始前にHP/MP減・毒付与するため BattlerState 経由で開始
	var a_state := BattlerState.new()
	a_state.initialize_from_data(ally, 1, BattleManager.BATTLE_TEAM_PLAYER)
	a_state.apply_damage(400)      # 500 -> 100
	a_state.apply_mp_change(-150)  # 200 -> 50
	a_state.add_tp(10.0)           # 0 -> 10.0
	a_state.add_or_refresh_status_effect(st_poison, 3)

	bm.start_battle_with_party_states(
		Array([a_state], TYPE_OBJECT, &"BattlerState", null),
		Array([enemy], TYPE_OBJECT, &"BattlerData", null))

	_assert_eq(a_state.get_current_hp(), 180, "自身HP回復: 100 + (10 + 50 + 20) = 180")
	_assert_eq(a_state.get_current_mp(), 85, "自身MP回復: 50 + (5 + 20 + 10) = 85")
	_assert_near(a_state.get_current_tp(), 30.0, "自身TP回復: 10 + (5 + 10 + 5) = 30.0")
	_assert_true(a_state.has_status_effect("st_cursed"), "自身状態付与: 状態耐性1.0を無視して付与される")
	_assert_true(not a_state.has_status_effect("st_poison"), "自身状態解除: 毒が解除される")
	bm.queue_free()


func _test_jammer_entry_persistence() -> void:
	print("--- 7. JammerEntry 保存・再読み込み検証 ---")
	var tmp := "user://__tmp_jammer_ext_test.tres"
	var j := JammerEntry.new()
	j.trigger_type = BattleManager.JAMMER_TRIGGER_SELF_GUARD
	j.self_hp_recover_flat = 12.5
	j.self_hp_recover_max_rate = 0.15
	j.self_hp_recover_level_rate = 2.0
	j.self_mp_recover_flat = 5.0
	j.self_tp_recover_max_rate = 0.2
	_assert_eq(ResourceSaver.save(j, tmp), OK, "JammerEntry 保存成功")
	var loaded := ResourceLoader.load(tmp, "", ResourceLoader.CACHE_MODE_IGNORE) as JammerEntry
	_assert_true(loaded != null, "JammerEntry 再読み込み成功")
	if loaded != null:
		_assert_eq(loaded.trigger_type, BattleManager.JAMMER_TRIGGER_SELF_GUARD, "trigger_type 保持")
		_assert_near(loaded.self_hp_recover_flat, 12.5, "self_hp_recover_flat 保持")
		_assert_near(loaded.self_hp_recover_max_rate, 0.15, "self_hp_recover_max_rate 保持")
		_assert_near(loaded.self_hp_recover_level_rate, 2.0, "self_hp_recover_level_rate 保持")
		_assert_near(loaded.self_mp_recover_flat, 5.0, "self_mp_recover_flat 保持")
		_assert_near(loaded.self_tp_recover_max_rate, 0.2, "self_tp_recover_max_rate 保持")
	if FileAccess.file_exists(tmp):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))


func _test_database_editor_jammer_ui() -> void:
	print("--- 8. DatabaseEditor ジャマーUI確認 ---")
	var db_scene: PackedScene = load("res://editor/scenes/database_editor_scene.tscn")
	var ed = db_scene.instantiate()
	root.add_child(ed)
	await process_frame
	await process_frame
	_assert_eq(ed.JAMMER_TRIGGER_OPTIONS.size(), 18, "JAMMER_TRIGGER_OPTIONS は全18種（既存7+追加11）")
	ed.queue_free()
	await process_frame
