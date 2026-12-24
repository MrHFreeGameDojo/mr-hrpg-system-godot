extends SceneTree

## 戦闘システム改善・機能追加（2026）統合自動テスト
## 1. クールタイム（戦闘回数・タグ共有・控え減算・セーブ/ロード）
## 2-1. 敵専用の「金を奪う」スキル＆勝利時返却ルール
## 2-2. 持続ターン計算方式（上書き／加算・加算上限クランプ）
## 2-3. 付与時ATBゲージ初期化（ATBキュー除外＆0リセット）
## 2-4. 能力値依存能力値変化（2パス計算・循環安全・自動回復固定値・マイナス割合）
## 2-5. 状態効果量代入（発動者スナップショット保存・重複上書き・セーブ復元）
## 2-6. 敵全回復（阻止値・成長・阻止耐性・複数回行動カウント1）＆ 敵シールド（クリ＋弱点同時1回・無効状態・耐性無視確定付与・リセット）
## 2-7. みやぶる（敵成功・禁止ON/味方対象失敗・耐性データ取得）
## 2-8. 先制攻撃 / 不意打ち（計算式検証・ターン制/ATB挙動・不意打ち時逃走禁止）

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


func _assert_near(actual: float, expected: float, eps: float, label: String) -> void:
	if absf(actual - expected) <= eps:
		_passed += 1
		print("[PASS] %s (=%.6f)" % [label, actual])
	else:
		_failed += 1
		printerr("[FAIL] %s (actual=%.6f, expected=%.6f)" % [label, actual, expected])


func _init() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	await _test_battle_cooldown_and_save()
	await _test_enemy_steal_gold()
	await _test_status_duration_add_mode()
	await _test_reset_atb_on_apply()
	await _test_stat_dependent_modifiers()
	await _test_status_effect_value_snapshot()
	await _test_enemy_full_heal_and_shield()
	await _test_scan_skill()
	await _test_preemptive_and_surprise()
	await _test_scripts_and_ui_integration()

	print("=== 結果: PASS=%d / FAIL=%d ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _make_battler(bid: String, dname: String, is_ally: bool, hp: int = 500, mp: int = 100, atk: int = 50, def_val: int = 20, matk: int = 50, mdef: int = 20, agi: int = 20, lv: int = 1) -> BattlerData:
	var b := BattlerData.new()
	b.battler_id = bid
	b.display_name = dname
	b.is_ally = is_ally
	b.level = lv
	b.initial_level = lv
	b.max_level = 99
	b.max_hp = hp
	b.max_mp = mp
	b.attack = atk
	b.defense = def_val
	b.magic_attack = matk
	b.magic_defense = mdef
	b.agility = agi
	b.hit_rate = 1.0
	b.evasion_rate = 0.0
	b.critical_rate = 0.0
	b.guard_rate = 0.0
	return b


func _create_bm(sys_db: GameSystemDatabase = null, skill_db: SkillDatabase = null, status_db: StatusEffectDatabase = null, elem_db: ElementDatabase = null) -> BattleManager:
	var bm := BattleManager.new()
	bm.auto_finish_presentation = true
	bm.set_random_seed(42)
	if sys_db != null:
		bm.game_system_database = sys_db
	if skill_db != null:
		bm.skill_database = skill_db
	if status_db != null:
		bm.status_effect_database = status_db
	if elem_db != null:
		bm.element_database = elem_db
	get_root().add_child(bm)
	return bm


func _step_until_wait_or_end(bm: BattleManager, max_steps: int = 300) -> void:
	for _i in range(max_steps):
		var st := bm.get_current_state()
		if st == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND or st == BattleManager.BATTLE_STATE_VICTORY or st == BattleManager.BATTLE_STATE_DEFEAT or st == BattleManager.BATTLE_STATE_ESCAPED:
			return
		await process_frame


# ----------------------------------------------------------------------------
# 1. クールタイム（戦闘回数）
# ----------------------------------------------------------------------------
func _test_battle_cooldown_and_save() -> void:
	print("--- Test 1: 戦闘回数クールタイム ---")
	var sk1 := SkillData.new()
	sk1.skill_id = "sk_once_per_battle"
	sk1.display_name = "一回限り技"
	sk1.action_type = SkillData.ACTION_TYPE_SKILL_PHYSICAL
	sk1.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	sk1.base_power = 30
	sk1.battle_cooldown = 1

	var sk2 := SkillData.new()
	sk2.skill_id = "sk_three_battles_a"
	sk2.display_name = "大技A"
	sk2.action_type = SkillData.ACTION_TYPE_SKILL_PHYSICAL
	sk2.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	sk2.base_power = 50
	sk2.battle_cooldown = 3
	sk2.cooldown_tag = "ultra_tag"

	var sk2b := SkillData.new()
	sk2b.skill_id = "sk_three_battles_b"
	sk2b.display_name = "大技B"
	sk2b.action_type = SkillData.ACTION_TYPE_SKILL_PHYSICAL
	sk2b.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	sk2b.base_power = 50
	sk2b.battle_cooldown = 2
	sk2b.cooldown_tag = "ultra_tag"

	var skill_db := SkillDatabase.new()
	skill_db.skills = [sk1, sk2, sk2b]

	var hero_data := _make_battler("hero_1", "勇者", true, 500, 100, 80, 20, 30, 20, 50)
	hero_data.skill_ids = PackedStringArray([sk1.skill_id, sk2.skill_id, sk2b.skill_id])
	var enemy_data := _make_battler("slime_1", "スライム", false, 500, 0, 10, 0, 0, 0, 10)

	var hero_state := BattlerState.new()
	hero_state.initialize_from_data(hero_data, 1, BattleManager.BATTLE_TEAM_PLAYER)
	var reserve_state := BattlerState.new()
	reserve_state.initialize_from_data(hero_data, 2, BattleManager.BATTLE_TEAM_PLAYER)

	var bm := _create_bm(null, skill_db)
	bm.start_battle_with_party_states([hero_state], [enemy_data])
	await _step_until_wait_or_end(bm)

	var enemy_id := bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0]
	_assert_true(hero_state.can_use_skill(sk1), "1戦目開始時は N=1 スキル使用可能")
	bm.submit_action(sk1.to_battle_action(hero_state.get_instance_id(), PackedInt32Array([enemy_id])))
	await _step_until_wait_or_end(bm)
	_assert_eq(hero_state.get_skill_remaining_battle_cooldown(sk1), 1, "N=1 スキル使用直後の残り戦闘CT=1")
	_assert_true(not hero_state.can_use_skill(sk1), "N=1 スキルはその戦闘中は再使用不可")

	# 敵行動を消化して勇者ターンへ戻す
	if bm.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND and bm.get_active_actor_id() == enemy_id:
		bm.execute_enemy_ai_turn(enemy_id)
		await _step_until_wait_or_end(bm)

	# N=3 タグ付きスキル使用
	bm.submit_action(sk2.to_battle_action(hero_state.get_instance_id(), PackedInt32Array([enemy_id])))
	await _step_until_wait_or_end(bm)
	_assert_eq(hero_state.get_skill_remaining_battle_cooldown(sk2), 3, "N=3 スキル使用直後の残り戦闘CT=3")
	_assert_eq(hero_state.get_skill_remaining_battle_cooldown(sk2b), 3, "同一 cooldown_tag の別スキルも残り戦闘CT=3共有")

	# 控えメンバーにもセーブ復元で残り戦闘CT=2を付与しておく
	reserve_state.restore_battle_cooldowns({ "skills": { "sk_once_per_battle": 2 }, "tags": {} })
	var session := MapRuntimeSession.new()
	session.party = [hero_state]
	session.reserve_actors = { "hero_reserve": reserve_state }

	# 敵ターン消化→味方逃走で戦闘終了
	if bm.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND and bm.get_active_actor_id() == enemy_id:
		bm.execute_enemy_ai_turn(enemy_id)
		await _step_until_wait_or_end(bm)
	bm.can_escape = true
	bm.escape_success_rate = 1.0
	bm.attempt_escape(hero_state.get_instance_id())
	session.tick_reserve_battle_cooldowns_on_battle_end()

	_assert_eq(hero_state.get_skill_remaining_battle_cooldown(sk1), 0, "逃走終了後 N=1 スキルは残り0になり次戦で使用可能")
	_assert_eq(hero_state.get_skill_remaining_battle_cooldown(sk2), 2, "逃走終了後 N=3 スキルは残り2に減算")
	_assert_eq(reserve_state.get_skill_remaining_battle_cooldown(sk1), 1, "控えメンバーも戦闘終了で残り戦闘CTが1減算")

	# セーブ＆ロード往復確認
	var saved_dict: Dictionary = hero_state.get_battle_cooldowns_for_save()
	var loaded_hero := BattlerState.new()
	loaded_hero.initialize_from_data(hero_data, 10, BattleManager.BATTLE_TEAM_PLAYER)
	loaded_hero.restore_battle_cooldowns(saved_dict)
	_assert_eq(loaded_hero.get_skill_remaining_battle_cooldown(sk2), 2, "セーブ・ロード後も残り戦闘回数CT=2が保持される")
	_assert_eq(loaded_hero.get_skill_remaining_battle_cooldown(sk2b), 2, "セーブ・ロード後もタグ共有CT=2が保持される")

	# 2戦目開始しても戦闘回数CTはリセットされない
	bm.start_battle_with_party_states([loaded_hero], [enemy_data])
	await _step_until_wait_or_end(bm)
	_assert_true(not loaded_hero.can_use_skill(sk2), "2戦目開始時も残り戦闘CT=2のため使用不可")
	_assert_true(loaded_hero.can_use_skill(sk1), "2戦目開始時に残り戦闘CT=0のスキルは使用可能")

	bm.queue_free()


# ----------------------------------------------------------------------------
# 2-1. 敵専用の「金を奪う」スキル
# ----------------------------------------------------------------------------
func _test_enemy_steal_gold() -> void:
	print("--- Test 2-1: 敵専用の金を奪うスキル ---")
	var steal_sk := SkillData.new()
	steal_sk.skill_id = "sk_steal_gold"
	steal_sk.display_name = "スリ"
	steal_sk.action_type = SkillData.ACTION_TYPE_SKILL_PHYSICAL
	steal_sk.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	steal_sk.base_power = 5
	steal_sk.steal_gold_min = 60
	steal_sk.steal_gold_max = 60
	_assert_eq(steal_sk.steal_gold_min, 60, "steal_gold_min 設定確認")
	# min > max 制御確認
	steal_sk.steal_gold_max = 30
	_assert_eq(steal_sk.steal_gold_min, 30, "max < min 時に min が自動補正される")
	steal_sk.steal_gold_min = 60
	_assert_eq(steal_sk.steal_gold_max, 60, "min > max 時に max が自動補正される")

	var kill_sk := SkillData.new()
	kill_sk.skill_id = "sk_kill"
	kill_sk.display_name = "一撃"
	kill_sk.action_type = SkillData.ACTION_TYPE_SKILL_PHYSICAL
	kill_sk.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	kill_sk.base_power = 9999

	# 味方にゴールド獲得率+100%パッシブを付与し、返却金額には倍率が掛からないことを検証
	var rich_passive := SkillData.new()
	rich_passive.skill_id = "pas_rich"
	rich_passive.action_type = SkillData.ACTION_TYPE_PASSIVE
	var rich_prof := StatModifierProfile.new()
	rich_prof.gold_gain_bonus_rate = 1.0
	rich_passive.stat_changes = rich_prof

	var skill_db := SkillDatabase.new()
	skill_db.skills = [steal_sk, kill_sk, rich_passive]

	var hero_data := _make_battler("hero_g", "勇者", true, 500, 100, 100, 0, 0, 0, 10)
	hero_data.skill_ids = PackedStringArray([steal_sk.skill_id, kill_sk.skill_id, rich_passive.skill_id])
	var thief_a := _make_battler("thief_a", "盗賊A", false, 50, 0, 10, 0, 0, 0, 60)
	thief_a.reward_gold = 10
	var thief_b := _make_battler("thief_b", "盗賊B", false, 50, 0, 10, 0, 0, 0, 50)
	thief_b.reward_gold = 10

	var bm := _create_bm(null, skill_db)
	bm.set_party_resources(100, {}, true)
	var awarded_summary: Array = []
	bm.experience_awarded.connect(func(s: Dictionary) -> void: awarded_summary.append(s))

	bm.start_battle([hero_data], [thief_a, thief_b])
	await _step_until_wait_or_end(bm)

	var hero_id := bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_PLAYER)[0]
	var enemy_ids := bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)
	var id_a := enemy_ids[0]
	var id_b := enemy_ids[1]

	# 盗賊Aが60G奪う (所持金 100 -> 40)
	bm.submit_action(steal_sk.to_battle_action(id_a, PackedInt32Array([hero_id])))
	await _step_until_wait_or_end(bm)
	_assert_eq(bm.get_party_gold(), 40, "盗賊Aが60G奪い所持金40G")
	_assert_eq(bm.get_battler_state(id_a).get_stolen_gold_amount(), 60, "盗賊A個体に60G記録")

	# 盗賊Bが60G奪おうとするが所持金40Gなので全額40Gまで奪う (所持金 40 -> 0)
	bm.submit_action(steal_sk.to_battle_action(id_b, PackedInt32Array([hero_id])))
	await _step_until_wait_or_end(bm)
	_assert_eq(bm.get_party_gold(), 0, "盗賊Bは残額40Gのみ奪い所持金0G")
	_assert_eq(bm.get_battler_state(id_b).get_stolen_gold_amount(), 40, "盗賊B個体に40G記録")

	# 味方が同じ金を奪うスキルを敵に使っても発動しない
	bm.set_party_resources(50, {}, true)
	bm.submit_action(steal_sk.to_battle_action(hero_id, PackedInt32Array([id_a])))
	await _step_until_wait_or_end(bm)
	_assert_eq(bm.get_party_gold(), 50, "味方使用時は金を奪う効果を発動しない")
	_assert_eq(bm.get_battler_state(hero_id).get_stolen_gold_amount(), 0, "味方には奪取記録なし")

	# 次ターン: 盗賊Aは待機、盗賊Bは逃走、勇者は盗賊Aを撃破して勝利
	var wait_a := BattleAction.new()
	wait_a.action_type = BattleAction.ACTION_TYPE_WAIT
	wait_a.actor_id = id_a
	bm.submit_action(wait_a)
	await _step_until_wait_or_end(bm)

	var esc_b := BattleAction.new()
	esc_b.action_type = BattleAction.ACTION_TYPE_ENEMY_ESCAPE
	esc_b.actor_id = id_b
	bm.submit_action(esc_b)
	await _step_until_wait_or_end(bm)

	bm.submit_action(kill_sk.to_battle_action(hero_id, PackedInt32Array([id_a])))
	await _step_until_wait_or_end(bm)

	_assert_eq(bm.get_current_state(), BattleManager.BATTLE_STATE_VICTORY, "盗賊A撃破・盗賊B逃走で勝利")
	_assert_true(not awarded_summary.is_empty(), "勝利リザルト通知あり")
	if not awarded_summary.is_empty():
		var sum: Dictionary = awarded_summary[0]
		# 盗賊Aの基本報酬10G × (1+1.0)=20G ＋ 奪還60G(倍率なし) = 80G。盗賊Bの40Gは逃げられたため返らない
		_assert_eq(int(sum.get("recovered_gold", 0)), 60, "倒した盗賊Aの60Gのみ返却（逃げたBの40Gは返らない）")
		_assert_eq(int(sum.get("total_gold", 0)), 80, "返却金60Gに獲得金額増加率は適用されず合計80G")

	bm.queue_free()


# ----------------------------------------------------------------------------
# 2-2. 持続ターン計算方式（上書き／加算）
# ----------------------------------------------------------------------------
func _test_status_duration_add_mode() -> void:
	print("--- Test 2-2: 持続ターン計算方式 ---")
	var st_over := StatusEffectData.new()
	st_over.status_id = "st_overwrite"
	st_over.display_name = "上書き毒"
	st_over.duration_calc_mode = StatusEffectData.STATUS_DURATION_OVERWRITE

	var st_add := StatusEffectData.new()
	st_add.status_id = "st_add"
	st_add.display_name = "加算毒"
	st_add.duration_calc_mode = StatusEffectData.STATUS_DURATION_ADD
	st_add.duration_add_max = 5

	var st_add_zero := StatusEffectData.new()
	st_add_zero.status_id = "st_add_99"
	st_add_zero.duration_calc_mode = StatusEffectData.STATUS_DURATION_ADD
	st_add_zero.duration_add_max = 0 # 0以下は99扱い

	var bdata := _make_battler("b_dur", "テスト", true)
	var bst := BattlerState.new()
	bst.initialize_from_data(bdata, 1, BattleManager.BATTLE_TEAM_PLAYER)

	bst.add_or_refresh_status_effect(st_over, 2, false)
	bst.add_or_refresh_status_effect(st_over, 3, false)
	var mods := bst.get_active_modifiers(true)
	var over_turns := 0
	for m in mods:
		if m.get("status_id") == "st_overwrite":
			over_turns = int(m.get("remaining_turns", 0))
	_assert_eq(over_turns, 3, "上書き方式: 2→3で上書き3ターン")

	bst.add_or_refresh_status_effect(st_add, 3, false)
	bst.add_or_refresh_status_effect(st_add, 4, false)
	mods = bst.get_active_modifiers(true)
	var add_turns := 0
	for m in mods:
		if m.get("status_id") == "st_add":
			add_turns = int(m.get("remaining_turns", 0))
	_assert_eq(add_turns, 5, "加算方式(上限5): 3+4→上限5でクランプ")

	bst.add_or_refresh_status_effect(st_add_zero, 60, false)
	bst.add_or_refresh_status_effect(st_add_zero, 60, false)
	mods = bst.get_active_modifiers(true)
	var add99_turns := 0
	for m in mods:
		if m.get("status_id") == "st_add_99":
			add99_turns = int(m.get("remaining_turns", 0))
	_assert_eq(add99_turns, 99, "加算上限0以下指定時は上限99扱い")


# ----------------------------------------------------------------------------
# 2-3. 付与時ATBゲージ初期化
# ----------------------------------------------------------------------------
func _test_reset_atb_on_apply() -> void:
	print("--- Test 2-3: 付与時ATBゲージ初期化 ---")
	var st_stun := StatusEffectData.new()
	st_stun.status_id = "st_atb_reset"
	st_stun.display_name = "ディレイ"
	st_stun.is_debuff = true
	st_stun.reset_atb_on_apply = true
	st_stun.min_duration = 2
	st_stun.max_duration = 2

	var status_db := StatusEffectDatabase.new()
	status_db.status_effects = [st_stun]

	var delay_sk := SkillData.new()
	delay_sk.skill_id = "sk_delay"
	delay_sk.display_name = "ディレイバスター"
	delay_sk.action_type = SkillData.ACTION_TYPE_BUFF_DEBUFF
	delay_sk.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	var inf := StatusInflictEntry.new()
	inf.status_id = "st_atb_reset"
	inf.chance = 1.0
	delay_sk.status_inflicts = [inf]

	var sys_db := GameSystemDatabase.new()
	sys_db.battle_mode = BattleManager.BATTLE_MODE_ATB
	sys_db.atb_speed_scale = 1.0

	var hero := _make_battler("h_atb", "勇者", true, 500, 100, 50, 10, 10, 10, 50)
	var enemy := _make_battler("e_atb", "ゴブリン", false, 500, 100, 10, 10, 10, 10, 50) # 同速なので同フレームで両方満タン待機キューに入る

	var bm := _create_bm(sys_db, null, status_db)
	var enemy_atb_on_exec: Array = []
	bm.start_battle([hero], [enemy])
	await _step_until_wait_or_end(bm, 600)

	var hero_id := bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_PLAYER)[0]
	var enemy_id := bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0]
	bm.action_executed.connect(func(_res: Dictionary) -> void:
		enemy_atb_on_exec.append(bm.get_battler_state(enemy_id).get_atb_gauge())
	)
	_assert_eq(bm.get_active_actor_id(), hero_id, "ATBで勇者が先に行動開始")
	_assert_true(bm.get_battler_state(enemy_id).is_atb_ready(), "敵もATB満タンで待機キューに入っている")

	bm.submit_action(delay_sk.to_battle_action(hero_id, PackedInt32Array([enemy_id])))
	# 行動実行フレーム→終了チェックフレームを消化
	await process_frame
	await process_frame
	_assert_true(not enemy_atb_on_exec.is_empty(), "ディレイ行動が実行された")
	if not enemy_atb_on_exec.is_empty():
		_assert_near(float(enemy_atb_on_exec[0]), 0.0, 0.001, "付与時ATB初期化により敵ATBが0にリセット")
	# すぐ次のフレームで敵が待機キューから行動開始しない（TIMELINE_TICKで0から再蓄積される）ことを確認
	await process_frame
	_assert_true(bm.get_current_state() == BattleManager.BATTLE_STATE_TIMELINE_TICK, "待機キューから除外され0から再蓄積状態になる")

	bm.queue_free()


# ----------------------------------------------------------------------------
# 2-4. 能力値依存能力値変化
# ----------------------------------------------------------------------------
func _test_stat_dependent_modifiers() -> void:
	print("--- Test 2-4: 能力値依存能力値変化 ---")
	var prof := StatModifierProfile.new()
	var e1 := StatDependentModifierEntry.new()
	e1.source_stat = StatDependentModifierEntry.DEP_STAT_ATTACK
	e1.target_stat = StatDependentModifierEntry.DEP_STAT_DEFENSE
	e1.rate = 0.5 # 攻撃100 * 0.5 = +50 -> 防御40+50=90
	var e2 := StatDependentModifierEntry.new()
	e2.source_stat = StatDependentModifierEntry.DEP_STAT_DEFENSE
	e2.target_stat = StatDependentModifierEntry.DEP_STAT_ATTACK
	e2.rate = 0.5 # 循環定義だがパス1の防御40 * 0.5 = +20 -> 攻撃100+20=120
	var e3 := StatDependentModifierEntry.new()
	e3.source_stat = StatDependentModifierEntry.DEP_STAT_ATTACK
	e3.target_stat = StatDependentModifierEntry.DEP_STAT_MAGIC_ATTACK
	e3.rate = -0.1 # マイナス割合: 100 * -0.1 = -10 -> 魔力50-10=40
	var e4 := StatDependentModifierEntry.new()
	e4.source_stat = StatDependentModifierEntry.DEP_STAT_ATTACK
	e4.target_stat = StatDependentModifierEntry.DEP_STAT_HP_REGEN_FLAT
	e4.rate = 0.25 # 100 * 0.25 = +25 HP自動回復
	prof.stat_dependent_modifiers = [e1, e2, e3, e4]

	var bdata := _make_battler("b_dep", "騎士", true, 500, 100, 100, 40, 50, 20, 20)
	var bst := BattlerState.new()
	bst.initialize_from_data(bdata, 1, BattleManager.BATTLE_TEAM_PLAYER)
	bst.add_equipment_profile(prof)

	_assert_eq(bst.get_effective_defense(), 90, "攻撃100×0.5=50 が防御40に加算され90")
	_assert_eq(bst.get_effective_attack(), 120, "相互依存でもパス1基準で防御40×0.5=20が攻撃100に加算され120（循環安全）")
	_assert_eq(bst.get_effective_magic_attack(), 40, "マイナス割合: 攻撃100×(-0.1)=-10 で魔法力50→40")

	# HP自動回復(固定値)への反映を戦闘ターン終了で確認
	var enemy := _make_battler("e_dep", "木人", false, 500, 0, 0, 0, 0, 0, 1)
	var bm := _create_bm()
	bm.start_battle_with_party_states([bst], [enemy])
	await _step_until_wait_or_end(bm)
	bst.apply_damage(100) # HP 500 -> 400
	var wait_act := BattleAction.new()
	wait_act.action_type = BattleAction.ACTION_TYPE_WAIT
	wait_act.actor_id = bst.get_instance_id()
	bm.submit_action(wait_act)
	await _step_until_wait_or_end(bm)
	_assert_eq(bst.get_current_hp(), 425, "能力値依存のHP自動回復(固定値 +25)がターン終了時に適用")
	bm.queue_free()


# ----------------------------------------------------------------------------
# 2-5. 状態効果量代入
# ----------------------------------------------------------------------------
func _test_status_effect_value_snapshot() -> void:
	print("--- Test 2-5: 状態効果量代入 ---")
	var st_buff := StatusEffectData.new()
	st_buff.status_id = "st_snap_atk"
	st_buff.display_name = "魔力付与"
	st_buff.min_duration = 5
	st_buff.max_duration = 5
	st_buff.effect_value_source_stat = StatDependentModifierEntry.DEP_STAT_MAGIC_ATTACK
	st_buff.effect_value_source_rate = 0.25
	st_buff.effect_value_target_stat = StatDependentModifierEntry.DEP_STAT_ATTACK

	var status_db := StatusEffectDatabase.new()
	status_db.status_effects = [st_buff]

	var buff_sk := SkillData.new()
	buff_sk.skill_id = "sk_snap_buff"
	buff_sk.action_type = SkillData.ACTION_TYPE_BUFF_DEBUFF
	buff_sk.target_scope = SkillData.TARGET_SCOPE_SINGLE_ALLY
	var inf := StatusInflictEntry.new()
	inf.status_id = "st_snap_atk"
	inf.chance = 1.0
	buff_sk.status_inflicts = [inf]

	var mage_high := _make_battler("mage_h", "大魔導士", true, 500, 100, 10, 10, 200, 10, 50)
	var mage_low := _make_battler("mage_l", "見習い", true, 500, 100, 10, 10, 100, 10, 40)
	var warrior := _make_battler("war", "戦士", true, 500, 100, 100, 10, 10, 10, 20)
	var dummy_enemy := _make_battler("e_snap", "的", false, 500, 0, 0, 0, 0, 0, 1)

	var bm := _create_bm(null, null, status_db)
	bm.start_battle([mage_high, mage_low, warrior], [dummy_enemy])
	await _step_until_wait_or_end(bm)

	var allies := bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_PLAYER)
	var id_mh := allies[0]
	var id_ml := allies[1]
	var id_w := allies[2]

	# 大魔導士(魔力200)が戦士(攻撃100)に付与 → +50 で 150
	bm.submit_action(buff_sk.to_battle_action(id_mh, PackedInt32Array([id_w])))
	await _step_until_wait_or_end(bm)
	_assert_eq(bm.get_battler_state(id_w).get_effective_attack(), 150, "付与時発動者魔力200×0.25=+50が対象攻撃力100に加算され150")

	# 付与後に大魔導士の魔力を下げても保存値が維持される
	var debuff_prof := StatModifierProfile.new()
	debuff_prof.magic_attack_flat = -150
	bm.get_battler_state(id_mh).add_equipment_profile(debuff_prof)
	_assert_eq(bm.get_battler_state(id_w).get_effective_attack(), 150, "付与後に発動者の能力値が変化しても保存値+50を維持")

	# セーブ配列に保存値が含まれること確認
	var saved_st: Array = bm.get_battler_state(id_w).get_active_status_effects_for_save()
	_assert_true(saved_st.size() == 1 and absf(float(saved_st[0].get("snapshot_value", 0.0)) - 50.0) < 0.01, "状態効果量保存値がセーブ対象に含まれる")

	# 見習い(魔力100)が重複付与 → 重複前(魔力200)の方が高いため保存値+50を維持
	bm.submit_action(buff_sk.to_battle_action(id_ml, PackedInt32Array([id_w])))
	await _step_until_wait_or_end(bm)
	_assert_eq(bm.get_battler_state(id_w).get_effective_attack(), 150, "重複付与時に新発動者能力値が低い場合は保存値+50を維持")

	# 見習いを魔力300へ強化して次の見習いの手番まで進め、重複付与 → 重複後(魔力300)の方が高いため保存値+75で上書き
	var boost_prof := StatModifierProfile.new()
	boost_prof.magic_attack_flat = 200
	bm.get_battler_state(id_ml).add_equipment_profile(boost_prof)
	for _skip in range(10):
		if bm.get_active_actor_id() == id_ml:
			break
		var w := BattleAction.new()
		w.action_type = BattleAction.ACTION_TYPE_WAIT
		w.actor_id = bm.get_active_actor_id()
		bm.submit_action(w)
		await _step_until_wait_or_end(bm)
	bm.submit_action(buff_sk.to_battle_action(id_ml, PackedInt32Array([id_w])))
	await _step_until_wait_or_end(bm)
	_assert_eq(bm.get_battler_state(id_w).get_effective_attack(), 175, "重複付与時に新発動者能力値が高い場合は保存値+75へ上書き")

	# マイナス割合でも「発動者能力値が高い方」で判定することを確認
	var st_debuff := StatusEffectData.new()
	st_debuff.status_id = "st_snap_atk_neg"
	st_debuff.display_name = "魔力低下付与"
	st_debuff.min_duration = 5
	st_debuff.max_duration = 5
	st_debuff.effect_value_source_stat = StatDependentModifierEntry.DEP_STAT_MAGIC_ATTACK
	st_debuff.effect_value_source_rate = -0.25
	st_debuff.effect_value_target_stat = StatDependentModifierEntry.DEP_STAT_ATTACK
	var war_st := bm.get_battler_state(id_w)
	war_st.remove_status_effect("st_snap_atk")
	war_st.add_or_refresh_status_effect_ex(st_debuff, 5, false, StatDependentModifierEntry.DEP_STAT_ATTACK, -50.0) # 発動者魔力200
	_assert_eq(war_st.get_effective_attack(), 50, "マイナス割合: 初回魔力200×(-0.25)=-50 → 攻撃50")
	war_st.add_or_refresh_status_effect_ex(st_debuff, 5, false, StatDependentModifierEntry.DEP_STAT_ATTACK, -25.0) # 発動者魔力100（低い）
	_assert_eq(war_st.get_effective_attack(), 50, "マイナス割合: 重複魔力100は低いため魔力200の-50を維持 → 攻撃50")
	war_st.add_or_refresh_status_effect_ex(st_debuff, 5, false, StatDependentModifierEntry.DEP_STAT_ATTACK, -75.0) # 発動者魔力300（高い）
	_assert_eq(war_st.get_effective_attack(), 25, "マイナス割合: 重複魔力300は高いため-75で上書き → 攻撃25")

	bm.queue_free()


# ----------------------------------------------------------------------------
# 2-6. 敵全回復 / シールド値
# ----------------------------------------------------------------------------
func _test_enemy_full_heal_and_shield() -> void:
	print("--- Test 2-6: 敵全回復 / シールド値 ---")
	var elem_fire := ElementData.new()
	elem_fire.element_id = "fire"
	elem_fire.display_name = "炎"
	var elem_db := ElementDatabase.new()
	elem_db.elements = [elem_fire]

	var st_break := StatusEffectData.new()
	st_break.status_id = "st_break"
	st_break.display_name = "ブレイク"
	st_break.is_debuff = true
	st_break.min_duration = 2
	st_break.max_duration = 2

	var st_shield_lock := StatusEffectData.new()
	st_shield_lock.status_id = "st_shield_lock"
	st_shield_lock.display_name = "鉄壁"
	st_shield_lock.disable_shield_reduction = true
	st_shield_lock.min_duration = 2
	st_shield_lock.max_duration = 2

	var status_db := StatusEffectDatabase.new()
	status_db.status_effects = [st_break, st_shield_lock]

	var boss := _make_battler("boss_1", "ボス", false, 1000, 0, 10, 0, 0, 0, 20, 3)
	boss.enemy_auto_full_heal_interval = 2
	boss.enemy_full_heal_block_base = 100
	boss.enemy_full_heal_block_growth = 50.0 # Lv3 -> 100 + 50*2 = 200
	boss.enemy_shield_max = 2
	boss.enemy_shield_break_status_id = "st_break"
	boss.extra_action_guaranteed = 1 # 2回行動でも全回復ターンカウントは1のみ加算の検証
	boss.element_resistances = { "fire": -0.5 } # 炎弱点 (1.5倍)
	boss.status_resistances = { "st_break": 1.0 } # ブレイク耐性100%でもシールド破壊時は確定付与！

	var hero := _make_battler("hero_b", "勇者", true, 1000, 100, 100, 10, 10, 10, 50)

	var normal_hit := SkillData.new()
	normal_hit.skill_id = "sk_norm"
	normal_hit.action_type = SkillData.ACTION_TYPE_SKILL_PHYSICAL
	normal_hit.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	normal_hit.attack_power_multiplier = 0.0
	normal_hit.base_power = 100
	normal_hit.hp_damage_variance = 0.0
	normal_hit.can_critical = false

	var weak_crit_hit := SkillData.new()
	weak_crit_hit.skill_id = "sk_weak_crit"
	weak_crit_hit.action_type = SkillData.ACTION_TYPE_SKILL_PHYSICAL
	weak_crit_hit.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	weak_crit_hit.attack_power_multiplier = 0.0
	weak_crit_hit.base_power = 20
	weak_crit_hit.hp_damage_variance = 0.0
	weak_crit_hit.element_ids = PackedStringArray(["fire"])
	weak_crit_hit.can_critical = true
	weak_crit_hit.skill_critical_rate = 1.0 # 弱点＋確定クリティカル同時発生

	var bm := _create_bm(null, null, status_db, elem_db)
	bm.start_battle([hero], [boss])
	await _step_until_wait_or_end(bm)

	var hero_id := bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_PLAYER)[0]
	var boss_id := bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0]
	var boss_st := bm.get_battler_state(boss_id)

	_assert_eq(boss_st.get_full_heal_block_threshold(), 200, "阻止値閾値 = 100 + 50*(3-1) = 200")
	_assert_eq(boss_st.get_current_shield(), 2, "初期シールド値=2")

	# 1ターン目: 非弱点・非クリで100ダメージ → シールド減らない、阻止蓄積100
	bm.submit_action(normal_hit.to_battle_action(hero_id, PackedInt32Array([boss_id])))
	await _step_until_wait_or_end(bm)
	_assert_eq(boss_st.get_current_shield(), 2, "非弱点・非クリではシールド減少なし")
	_assert_near(boss_st.get_full_heal_block_damage_accum(), 100.0, 0.01, "阻止蓄積ダメージ=100")

	# ボスは2回行動する（待機×2）→ 1ターン目終了でカウントは1のみ加算
	for _k in range(2):
		if bm.get_active_actor_id() == boss_id:
			var w := BattleAction.new()
			w.action_type = BattleAction.ACTION_TYPE_WAIT
			w.actor_id = boss_id
			bm.submit_action(w)
			await _step_until_wait_or_end(bm)
	_assert_eq(boss_st.get_full_heal_turn_counter(), 1, "2回行動しても全回復ターンカウントは1のみ加算")

	# 2ターン目: 弱点＋クリティカル同時発生 → シールドは1のみ減少(2->1)、累計ダメージ < 200 のまま
	bm.submit_action(weak_crit_hit.to_battle_action(hero_id, PackedInt32Array([boss_id])))
	await _step_until_wait_or_end(bm)
	_assert_eq(boss_st.get_current_shield(), 1, "弱点＋クリティカル同時発生でもシールド減少は1のみ")

	# ボス2ターン目終了（蓄積 < 200）→ 全回復発動＆蓄積初期化！
	for _k in range(2):
		if bm.get_active_actor_id() == boss_id:
			var w := BattleAction.new()
			w.action_type = BattleAction.ACTION_TYPE_WAIT
			w.actor_id = boss_id
			bm.submit_action(w)
			await _step_until_wait_or_end(bm)
	_assert_eq(boss_st.get_current_hp(), 1000, "阻止値未満のため2ターン周期で敵HP全回復が発動")
	_assert_near(boss_st.get_full_heal_block_damage_accum(), 0.0, 0.01, "全回復後に阻止蓄積ダメージが初期化")

	# シールド値減少無効フラグ状態の検証
	boss_st.add_or_refresh_status_effect(st_shield_lock, 2, false)
	bm.submit_action(weak_crit_hit.to_battle_action(hero_id, PackedInt32Array([boss_id])))
	await _step_until_wait_or_end(bm)
	_assert_eq(boss_st.get_current_shield(), 1, "シールド値減少無効フラグ中は弱点+クリでもシールド減少しない")
	boss_st.remove_status_effect("st_shield_lock")

	# ボス3ターン目（カウント1）
	for _k in range(2):
		if bm.get_active_actor_id() == boss_id:
			var w := BattleAction.new()
			w.action_type = BattleAction.ACTION_TYPE_WAIT
			w.actor_id = boss_id
			bm.submit_action(w)
			await _step_until_wait_or_end(bm)

	# 4ターン目: 3ターン目の45ダメージ蓄積済み。HP全回復阻止耐性 -0.6 (1.6倍蓄積) で100ダメージ → 蓄積 45 + 160 = 205 >= 200 で全回復阻止！
	# （耐性0.0なら 45+100=145 < 200 で阻止不可のため、阻止耐性倍率の効果も同時に検証）
	var weak_block_prof := StatModifierProfile.new()
	weak_block_prof.full_heal_block_resistance = -0.6
	boss_st.add_equipment_profile(weak_block_prof)
	bm.submit_action(normal_hit.to_battle_action(hero_id, PackedInt32Array([boss_id])))
	await _step_until_wait_or_end(bm)
	_assert_near(boss_st.get_full_heal_block_damage_accum(), 205.0, 0.01, "HP全回復阻止耐性-0.6により100ダメが160蓄積(累計205)")
	var hp_before_boss_turn := boss_st.get_current_hp()
	# ボス行動終了時に全回復が阻止されることを確認
	for _k in range(2):
		if bm.get_active_actor_id() == boss_id:
			var w := BattleAction.new()
			w.action_type = BattleAction.ACTION_TYPE_WAIT
			w.actor_id = boss_id
			bm.submit_action(w)
			await _step_until_wait_or_end(bm)
	_assert_eq(boss_st.get_current_hp(), hp_before_boss_turn, "阻止値以上の蓄積ダメージにより敵HP全回復が阻止された")
	_assert_near(boss_st.get_full_heal_block_damage_accum(), 0.0, 0.01, "阻止成功後も蓄積ダメージが初期化")

	# 5ターン目: シールド1 → 0でシールド破壊 → 耐性1.0無視で st_break 確定付与＆シールド初期値2へリセット
	bm.submit_action(weak_crit_hit.to_battle_action(hero_id, PackedInt32Array([boss_id])))
	await _step_until_wait_or_end(bm)
	_assert_true(boss_st.has_status_effect("st_break"), "シールド破壊時に状態耐性1.0を無視してブレイク確定付与")
	_assert_eq(boss_st.get_current_shield(), 2, "シールド破壊後にシールド値が初期値2にリセット")

	# シールド値減少耐性 1.0(無効) と -1.0(2減少で一撃破壊) の検証
	var sh_immune := StatModifierProfile.new()
	sh_immune.shield_damage_resistance = 1.0
	boss_st.add_equipment_profile(sh_immune)
	for _k in range(2):
		if bm.get_active_actor_id() == boss_id:
			var w := BattleAction.new()
			w.action_type = BattleAction.ACTION_TYPE_WAIT
			w.actor_id = boss_id
			bm.submit_action(w)
			await _step_until_wait_or_end(bm)
	bm.submit_action(weak_crit_hit.to_battle_action(hero_id, PackedInt32Array([boss_id])))
	await _step_until_wait_or_end(bm)
	_assert_eq(boss_st.get_current_shield(), 2, "シールド値減少耐性1.0で減少無効")

	var sh_weak := StatModifierProfile.new()
	sh_weak.shield_damage_resistance = -2.0 # 1.0 + (-2.0) = -1.0 -> 減少量 round(1 - (-1.0)) = 2
	boss_st.add_equipment_profile(sh_weak)
	boss_st.remove_status_effect("st_break")
	for _k in range(2):
		if bm.get_active_actor_id() == boss_id:
			var w := BattleAction.new()
			w.action_type = BattleAction.ACTION_TYPE_WAIT
			w.actor_id = boss_id
			bm.submit_action(w)
			await _step_until_wait_or_end(bm)
	bm.submit_action(weak_crit_hit.to_battle_action(hero_id, PackedInt32Array([boss_id])))
	await _step_until_wait_or_end(bm)
	_assert_true(boss_st.has_status_effect("st_break"), "シールド値減少耐性-1.0により1ヒットで2減少→一撃シールド破壊＆ブレイク付与")
	_assert_eq(boss_st.get_current_shield(), 2, "一撃破壊後もシールド値が初期値2にリセット")

	bm.queue_free()


# ----------------------------------------------------------------------------
# 2-7. みやぶる
# ----------------------------------------------------------------------------
func _test_scan_skill() -> void:
	print("--- Test 2-7: みやぶる ---")
	var elem_fire := ElementData.new()
	elem_fire.element_id = "fire"
	elem_fire.display_name = "炎"
	var elem_db := ElementDatabase.new()
	elem_db.elements = [elem_fire]

	var st_poison := StatusEffectData.new()
	st_poison.status_id = "poison"
	st_poison.display_name = "毒"
	var status_db := StatusEffectDatabase.new()
	status_db.status_effects = [st_poison]

	var scan_sk := SkillData.new()
	scan_sk.skill_id = "sk_scan"
	scan_sk.display_name = "みやぶる"
	scan_sk.action_type = SkillData.ACTION_TYPE_BUFF_DEBUFF
	scan_sk.target_scope = SkillData.TARGET_SCOPE_ALL_BOTH
	scan_sk.scan_target = true

	var hero := _make_battler("h_scan", "賢者", true, 500, 100, 10, 10, 10, 10, 50)
	var e_ok := _make_battler("e_scan_ok", "スライム", false, 300, 0, 10, 0, 0, 0, 10)
	e_ok.element_resistances = { "fire": -0.5 }
	e_ok.status_resistances = { "poison": 0.5 }
	var e_ng := _make_battler("e_scan_ng", "謎の影", false, 300, 0, 10, 0, 0, 0, 10)
	e_ng.scan_immune = true

	var bm := _create_bm(null, null, status_db, elem_db)
	var last_result: Array = []
	bm.action_executed.connect(func(res: Dictionary) -> void: last_result.append(res))
	bm.start_battle([hero], [e_ok, e_ng])
	await _step_until_wait_or_end(bm)

	var hero_id := bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_PLAYER)[0]
	var e_ids := bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)
	bm.submit_action(scan_sk.to_battle_action(hero_id, PackedInt32Array()))
	await _step_until_wait_or_end(bm)

	_assert_true(not last_result.is_empty(), "みやぶる行動結果を受信")
	if not last_result.is_empty():
		var targets: Array = last_result[0].get("targets", [])
		var ok_scanned := false
		var ng_failed := false
		var ally_failed := false
		for t in targets:
			var tid := int(t.get("target_id", -1))
			if tid == e_ids[0]:
				ok_scanned = bool(t.get("scanned", false)) and int(t.get("scan_data", {}).get("max_hp", 0)) == 300
			elif tid == e_ids[1]:
				ng_failed = bool(t.get("scan_failed", false)) and not bool(t.get("scanned", false))
			elif tid == hero_id:
				ally_failed = bool(t.get("scan_failed", false)) and not bool(t.get("scanned", false))
		_assert_true(ok_scanned, "通常敵に対するみやぶる成功＆HP/耐性データ取得")
		_assert_true(ng_failed, "みやぶる禁止ONの敵には無効")
		_assert_true(ally_failed, "味方対象にはみやぶる無効")

	bm.queue_free()


# ----------------------------------------------------------------------------
# 2-8. 先制攻撃 / 不意打ち
# ----------------------------------------------------------------------------
func _test_preemptive_and_surprise() -> void:
	print("--- Test 2-8: 先制攻撃 / 不意打ち ---")
	var sys_db := GameSystemDatabase.new()
	sys_db.battle_mode = BattleManager.BATTLE_MODE_TURN_BASED
	sys_db.preemptive_strike_enabled = true
	sys_db.disable_escape_on_surprise = true
	sys_db.base_preemptive_rate = 0.05
	sys_db.base_surprise_rate = 0.05

	var hero := _make_battler("h_pre", "勇者", true, 500, 100, 50, 10, 10, 10, 10, 20)
	var e1 := _make_battler("e_pre1", "敵1", false, 500, 0, 10, 0, 0, 0, 50, 10)
	e1.preemptive_rate_bonus = 0.2
	var e2 := _make_battler("e_pre2", "敵2", false, 500, 0, 10, 0, 0, 0, 40, 10)
	e2.preemptive_rate_bonus = 0.3 # 敵合計 +0.5

	var ally_st := BattlerState.new()
	ally_st.initialize_from_data(hero, 1, BattleManager.BATTLE_TEAM_PLAYER)
	var pre_prof := StatModifierProfile.new()
	pre_prof.preemptive_bonus_rate = 1.0    # 2倍
	pre_prof.surprise_reduction_rate = 0.5  # 半減
	ally_st.add_equipment_profile(pre_prof)

	var bm := _create_bm(sys_db)
	bm.preemptive_mode = BattleManager.PREEMPTIVE_MODE_NONE
	bm.start_battle_with_party_states([ally_st], [e1, e2])
	await _step_until_wait_or_end(bm)

	# 計算式確認:
	# 先制率 = 0.05 * (20/10) / (1 + 0.5) * (1 + 1.0) = 0.133333...
	# 不意打ち率 = 0.05 * (10/20) * (1 + 0.5) * (1 - 0.5) = 0.01875
	_assert_near(bm.get_effective_preemptive_rate(), 0.05 * 2.0 / 1.5 * 2.0, 0.0001, "先制攻撃率計算式が仕様通り")
	_assert_near(bm.get_effective_surprise_rate(), 0.05 * 0.5 * 1.5 * 0.5, 0.0001, "不意打ち率計算式が仕様通り")

	# 不意打ち減少率1.0で無効確認
	var no_sur := StatModifierProfile.new()
	no_sur.surprise_reduction_rate = 0.5 # 合計 1.0
	ally_st.add_equipment_profile(no_sur)
	_assert_near(bm.get_effective_surprise_rate(), 0.0, 0.0001, "不意打ち減少率合計1.0で不意打ち無効(0.0)")

	# ターン制：強制先制攻撃 → 敵の方が素早いが1ターン目は味方のみ行動
	bm.preemptive_mode = BattleManager.PREEMPTIVE_MODE_FORCE_PREEMPTIVE
	bm.start_battle([hero], [e1])
	await _step_until_wait_or_end(bm)
	_assert_eq(bm.get_battle_initiative_result(), BattleManager.INITIATIVE_PREEMPTIVE, "強制先制攻撃成立")
	var p_id := bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_PLAYER)[0]
	var e_id := bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0]
	_assert_eq(bm.get_active_actor_id(), p_id, "ターン制先制: 1ターン目は味方が行動")
	_assert_eq(bm.get_timeline_preview().size(), 0, "ターン制先制: 1ターン目キューに敵は入らない")

	# ターン制：強制不意打ち＋不意打ち時逃走禁止有効化
	bm.can_escape = true
	bm.preemptive_mode = BattleManager.PREEMPTIVE_MODE_FORCE_SURPRISE
	bm.start_battle([hero], [e1])
	await _step_until_wait_or_end(bm)
	_assert_eq(bm.get_battle_initiative_result(), BattleManager.INITIATIVE_SURPRISE, "強制不意打ち成立")
	e_id = bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0]
	_assert_eq(bm.get_active_actor_id(), e_id, "ターン制不意打ち: 1ターン目は敵のみ行動")
	_assert_true(not bm.is_escape_allowed(), "不意打ち時逃走禁止ONにより逃走不可")
	_assert_true(bm.is_surprise_escape_locked(), "surprise_escape_locked が true")

	# ATBモード：強制先制攻撃 → 味方ATB 100% / 敵ATB 0%
	sys_db.battle_mode = BattleManager.BATTLE_MODE_ATB
	bm.preemptive_mode = BattleManager.PREEMPTIVE_MODE_FORCE_PREEMPTIVE
	bm.start_battle([hero], [e1])
	p_id = bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_PLAYER)[0]
	e_id = bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0]
	_assert_near(bm.get_battler_state(p_id).get_atb_ratio(), 1.0, 0.001, "ATB先制: 味方初期ATB 100%")
	_assert_near(bm.get_battler_state(e_id).get_atb_ratio(), 0.0, 0.001, "ATB先制: 敵初期ATB 0%")

	# ATBモード：強制不意打ち → 敵ATB 100% / 味方ATB 0%
	bm.preemptive_mode = BattleManager.PREEMPTIVE_MODE_FORCE_SURPRISE
	bm.start_battle([hero], [e1])
	p_id = bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_PLAYER)[0]
	e_id = bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0]
	_assert_near(bm.get_battler_state(e_id).get_atb_ratio(), 1.0, 0.001, "ATB不意打ち: 敵初期ATB 100%")
	_assert_near(bm.get_battler_state(p_id).get_atb_ratio(), 0.0, 0.001, "ATB不意打ち: 味方初期ATB 0%")

	bm.queue_free()


# ----------------------------------------------------------------------------
# 3. 変更GDScriptパース・イベントコマンド・みやぶるUI統合検証
# ----------------------------------------------------------------------------
func _test_scripts_and_ui_integration() -> void:
	print("--- Test 3: 変更スクリプトロード・イベントコマンド・みやぶるUI ---")
	var paths: Array[String] = [
		"res://core/scripts/map/map_runtime_session.gd",
		"res://core/scripts/map/map_event_command.gd",
		"res://core/scripts/map/map_event_runner.gd",
		"res://core/scripts/map/map_prototype_scene.gd",
		"res://core/scripts/battle/battle_animation_player.gd",
		"res://core/scripts/battle/battle_scene_controller.gd",
		"res://core/scripts/battle/battle_test_ui.gd",
		"res://editor/scripts/map_event_command_editor.gd",
		"res://editor/scripts/stat_modifier_profile_editor.gd",
		"res://editor/scripts/database_editor.gd",
	]
	for p in paths:
		var scr := load(p)
		_assert_true(scr != null, "スクリプトのロード・パース成功: %s" % p)

	# イベントコマンド「バトルの実行」の preemptive_mode 互換＆要約表示確認
	var cmd_def: Dictionary = MapEventCommand.create_default(MapEventCommand.TYPE_BATTLE)
	_assert_eq(str(cmd_def.get("preemptive_mode", "")), "none", "バトル実行コマンドの初期値 preemptive_mode=none")
	cmd_def["preemptive_mode"] = "preemptive"
	_assert_true(MapEventCommand.format_summary(cmd_def).find("先制確定") >= 0 or MapEventCommand.format_summary(cmd_def).find("先制") >= 0, "バトルコマンド要約に先制攻撃判定が表示される")
	_assert_eq(BattleSceneController.parse_preemptive_mode("preemptive"), BattleManager.PREEMPTIVE_MODE_FORCE_PREEMPTIVE, "preemptive文字列がFORCE_PREEMPTIVEへ変換される")
	cmd_def["preemptive_mode"] = "surprise"
	_assert_true(MapEventCommand.format_summary(cmd_def).find("不意打ち") >= 0, "バトルコマンド要約に不意打ち確定が表示される")
	_assert_eq(BattleSceneController.parse_preemptive_mode("surprise"), BattleManager.PREEMPTIVE_MODE_FORCE_SURPRISE, "surprise文字列がFORCE_SURPRISEへ変換される")

	# BattleTestUI のみやぶる結果モーダル表示・閉じる確認
	var packed := load("res://core/scenes/battle/battle_test_scene.tscn") as PackedScene
	_assert_true(packed != null, "battle_test_scene.tscn ロード成功")
	if packed != null:
		var ui := packed.instantiate()
		ui.auto_start_test_battle = false
		get_root().add_child(ui)
		await process_frame
		ui._on_scan_results_ready([{
			"target_name": "テストスライム",
			"current_hp": 120,
			"max_hp": 300,
			"element_resistances": [{ "name": "炎", "value": -0.5 }],
			"status_resistances": [{ "name": "毒", "value": 1.0 }],
		}])
		await process_frame
		_assert_true(ui._scan_overlay != null and ui._scan_overlay.visible, "みやぶる結果モーダルが表示される")
		ui._close_scan_overlay()
		_assert_true(not ui._scan_overlay.visible, "みやぶる結果モーダルを閉じられる")
		ui.queue_free()
		await process_frame
