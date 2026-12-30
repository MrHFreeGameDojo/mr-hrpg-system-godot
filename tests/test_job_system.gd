extends SceneTree

## 職業システム（転職・職業ポイント制・職業経験値制・マルチクラス）の統合単体テスト。

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	print("=== test_job_system 開始 ===")
	_test_db_roundtrip()
	_test_sync_mode_and_unequipped_ignored()
	_test_point_mode_limits_allocation_and_reset()
	_test_multiclass_growth_multiplier()
	_test_exp_mode_and_troop_reward()
	_test_inheritance_ref_level_and_passive_req()
	_test_locks_and_event_commands()
	_test_save_load_and_legacy_compat()
	_test_battler_job_point_base_and_growth()
	await _test_menu_and_db_editor_ui()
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


func _make_skill(sid: String, dname: String, action_type: int, req_jobs: Array = []) -> SkillData:
	var sk := SkillData.new()
	sk.skill_id = sid
	sk.display_name = dname
	sk.action_type = action_type
	if action_type == BattleAction.ACTION_TYPE_PASSIVE:
		var prof := StatModifierProfile.new()
		prof.attack_flat = 15
		sk.stat_changes = prof
	if not req_jobs.is_empty():
		var typed: Array[JobRequirementEntry] = []
		for r in req_jobs:
			typed.append(r as JobRequirementEntry)
		sk.required_jobs_for_passive = typed
	return sk


func _make_req(job_id: String, lv: int) -> JobRequirementEntry:
	var r := JobRequirementEntry.new()
	r.job_id = job_id
	r.required_level = lv
	return r


func _create_fixture(mode: int) -> MapRuntimeSession:
	var session := MapRuntimeSession.new()
	session.initialize_from_databases(false)

	var sys := GameSystemDatabase.new()
	sys.job_system_mode = mode
	sys.show_menu_job_command = true
	sys.use_skill_slots = true
	sys.use_skill_slot_cp = false
	sys.job_point_max_allocated_jobs = 0
	session.system_db = sys

	# スキルDB
	var sdb := SkillDatabase.new()
	var sk_shared := _make_skill("sk_shared", "共用斬", BattleAction.ACTION_TYPE_SKILL_PHYSICAL)
	var sk_excl_allow := _make_skill("sk_excl_allow", "継承許奥義", BattleAction.ACTION_TYPE_SKILL_PHYSICAL)
	var sk_excl_forbid := _make_skill("sk_excl_forbid", "継承禁奥義", BattleAction.ACTION_TYPE_SKILL_PHYSICAL)
	var sk_ref := _make_skill("sk_ref", "合算技", BattleAction.ACTION_TYPE_SKILL_PHYSICAL)
	var sk_passive_req := _make_skill("sk_p_req", "剣豪パッシブ", BattleAction.ACTION_TYPE_PASSIVE, [_make_req("job_warrior", 2)])
	sdb.skills = [sk_shared, sk_excl_allow, sk_excl_forbid, sk_ref, sk_passive_req]
	session.skill_db = sdb

	# 極意DB
	var mdb := MasteryDatabase.new()
	var ms_war := MasteryData.new()
	ms_war.mastery_id = "ms_war"
	ms_war.display_name = "戦の極意"
	var msl := MasterySkillLearnEntry.new()
	msl.required_points = 1
	msl.skill_id = "sk_shared"
	ms_war.skill_learns = [msl]
	mdb.masteries = [ms_war]
	session.mastery_db = mdb

	# 職業DB
	var jdb := JobDatabase.new()

	var j_war := JobData.new()
	j_war.job_id = "job_warrior"
	j_war.display_name = "戦士"
	j_war.class_tag = "melee"
	j_war.max_job_level = 10
	j_war.attack_growth = 2.0
	j_war.attack_rate = 0.0
	j_war.base_job_exp = 10
	j_war.job_exp_growth_flat = 5
	j_war.always_unlocked = true
	j_war.apply_stats_when_unequipped = true
	var js_shared := JobSkillLearnEntry.new()
	js_shared.skill_id = "sk_shared"
	js_shared.learn_level = 1
	js_shared.inherit_mode = JobDatabase.JOB_INHERIT_SHARED
	var js_ea := JobSkillLearnEntry.new()
	js_ea.skill_id = "sk_excl_allow"
	js_ea.learn_level = 2
	js_ea.inherit_mode = JobDatabase.JOB_INHERIT_EXCLUSIVE_ALLOW
	var js_ef := JobSkillLearnEntry.new()
	js_ef.skill_id = "sk_excl_forbid"
	js_ef.learn_level = 2
	js_ef.inherit_mode = JobDatabase.JOB_INHERIT_EXCLUSIVE_FORBID
	j_war.learnable_skills = [js_shared, js_ea, js_ef]
	var jm := JobMasteryLearnEntry.new()
	jm.mastery_id = "ms_war"
	jm.learn_level = 2
	jm.inherit_mode = JobDatabase.JOB_INHERIT_SHARED
	j_war.learnable_masteries = [jm]

	var j_kni := JobData.new()
	j_kni.job_id = "job_knight"
	j_kni.display_name = "騎士"
	j_kni.class_tag = "melee"
	j_kni.max_job_level = 10
	j_kni.defense_growth = 3.0
	j_kni.base_job_exp = 10
	j_kni.job_exp_growth_flat = 5
	j_kni.always_unlocked = true
	j_kni.required_jobs = [_make_req("job_warrior", 2)]
	j_kni.inherit_exclusive_skill_job_ids = PackedStringArray(["job_warrior"])
	j_kni.learn_level_ref_job_ids = PackedStringArray(["job_warrior"])
	var js_ref := JobSkillLearnEntry.new()
	js_ref.skill_id = "sk_ref"
	js_ref.learn_level = 3
	js_ref.inherit_mode = JobDatabase.JOB_INHERIT_SHARED
	j_kni.learnable_skills = [js_ref]

	var j_sage := JobData.new()
	j_sage.job_id = "job_sage"
	j_sage.display_name = "賢者"
	j_sage.class_tag = "magic"
	j_sage.max_job_level = 10
	j_sage.always_unlocked = false
	j_sage.magic_attack_growth = 4.0
	j_sage.base_job_exp = 10
	j_sage.job_exp_growth_flat = 0

	var j_alloc := JobData.new()
	j_alloc.job_id = "job_trait"
	j_alloc.display_name = "資質"
	j_alloc.class_tag = "trait"
	j_alloc.max_job_level = 5
	j_alloc.allocation_only = true
	j_alloc.apply_stats_when_unequipped = true
	j_alloc.attack_growth = 5.0
	j_alloc.base_job_exp = 5
	j_alloc.job_exp_growth_flat = 0

	jdb.jobs = [j_war, j_kni, j_sage, j_alloc]
	session.job_db = jdb

	# 敵グループDB
	var tdb := EnemyTroopDatabase.new()
	var tr := EnemyTroopData.new()
	tr.troop_id = "tr_job_test"
	tr.display_name = "訓練隊"
	tr.reward_job_exp = 15
	tr.job_exp_level_cap = 5
	tdb.troops = [tr]
	session.enemy_troop_db = tdb

	# バトラーDB（味方1名）
	var bdb := BattlerDatabase.new()
	var hero := BattlerData.new()
	hero.battler_id = "actor_hero"
	hero.display_name = "テスト勇者"
	hero.is_ally = true
	hero.level = 1
	hero.initial_level = 1
	hero.max_hp = 100
	hero.attack = 20
	hero.defense = 10
	hero.magic_attack = 10
	hero.max_skill_slots = 5
	var init_j := BattlerInitialJobEntry.new()
	init_j.job_id = "job_warrior"
	init_j.job_level = 1
	init_j.is_active = true
	hero.initial_jobs = [init_j]
	hero.skill_ids = PackedStringArray(["sk_p_req"])
	bdb.battlers = [hero]
	session.battler_db = bdb

	session.party.clear()
	session.reserve_actors.clear()
	var st := BattlerState.new()
	st.initialize_from_data(hero, 1, BattleManager.BATTLE_TEAM_PLAYER)
	session.party.append(st)
	session._sync_member_contexts(st)
	session.refresh_member_skills(st, false)
	return session


func _test_db_roundtrip() -> void:
	print("[1] DB永続化ラウンドトリップ")
	var jdb := JobDatabase.new()
	var j := JobData.new()
	j.job_id = "job_rt"
	j.display_name = "テスト職"
	j.short_name = "テ職"
	j.class_tag = "tag_a"
	j.max_job_level = 50
	j.attack_rate = 0.25
	j.attack_growth = 1.75
	j.skill_tags = PackedStringArray(["sword", "slash"])
	j.equipment_tags = PackedStringArray(["heavy"])
	j.base_job_exp = 12
	j.job_exp_growth_flat = 6
	jdb.jobs = [j]
	var tmp_path := "user://_tmp_test_job_db.tres"
	var err := ResourceSaver.save(jdb, tmp_path)
	_assert_eq(err, OK, "JobDatabase保存成功")
	var loaded := ResourceLoader.load(tmp_path) as JobDatabase
	_assert_true(loaded != null and loaded.jobs.size() == 1, "JobDatabase再ロード成功")
	var lj := loaded.jobs[0] as JobData
	_assert_eq(lj.class_tag, "tag_a", "class_tag保持")
	_assert_eq(lj.max_job_level, 50, "max_job_level保持")
	_assert_true(is_equal_approx(lj.attack_growth, 1.75), "attack_growth小数保持")
	_assert_eq(lj.skill_tags.size(), 2, "skill_tags保持")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_path))


func _test_sync_mode_and_unequipped_ignored() -> void:
	print("[2] 主人公レベル同期制＆無所属補正無視")
	var session := _create_fixture(JobDatabase.JOB_SYSTEM_SYNC_ACTOR_LEVEL)
	var m := session.party[0]
	m.change_level(4 - m.get_level())
	session._sync_member_contexts(m)
	_assert_eq(m.get_job_level("job_warrior"), 4, "Sync制では職業Lvが味方Lvと同期")
	# 戦士: base_atk 20 + (4-1)*2.0 = 26（sk_p_reqはslots有効・未セットなので未適用）
	_assert_eq(m.get_effective_attack(), 26, "Sync制の所属職成長反映")
	# 割振専用職 job_trait は apply_stats_when_unequipped=true だが Sync制では無視
	_assert_eq(m.get_effective_job_ids_for_stats().size(), 1, "Sync制では所属職のみ能力値適用")
	_assert_true(not m.get_effective_job_ids_for_stats().has("job_trait"), "Sync制では無所属時補正は無視")
	# 割振専用職には所属不可
	var r_alloc := session.toggle_member_job_active(0, "job_trait")
	_assert_true(not bool(r_alloc.get("ok", false)), "割り振り専用職への所属は不可")


func _test_point_mode_limits_allocation_and_reset() -> void:
	print("[3] 職業ポイント制・割振上限・一括初期化整合性")
	var session := _create_fixture(JobDatabase.JOB_SYSTEM_POINT)
	var m := session.party[0]
	m.set_job_points(100)
	var lim := JobTagAllocationLimitEntry.new()
	lim.class_tag = "melee"
	lim.job_level_cap = 3
	lim.max_allocated_jobs = 2
	session.system_db.job_tag_allocation_limits = [lim]
	session.system_db.job_point_max_allocated_jobs = 2

	# 戦士Lv1→Lv2 (cost=10+5*1=15)
	var a1 := session.allocate_member_job_point(0, "job_warrior")
	_assert_true(bool(a1.get("ok", false)), "戦士Lv1→Lv2割振成功")
	_assert_eq(m.get_raw_job_level("job_warrior"), 2, "戦士Lv2")
	_assert_eq(m.get_job_points(), 85, "Lv1→Lv2消費15pt (100-15=85)")
	# 戦士Lv2→Lv3 (cost=10+5*2=20)
	var a2 := session.allocate_member_job_point(0, "job_warrior")
	_assert_true(bool(a2.get("ok", false)), "戦士Lv2→Lv3割振成功")
	_assert_eq(m.get_job_points(), 65, "Lv2→Lv3消費20pt (85-20=65)")
	# 戦士Lv3→Lv4 はクラスタグLv上限3で不可
	var a3 := session.allocate_member_job_point(0, "job_warrior")
	_assert_true(not bool(a3.get("ok", false)), "クラスタグ1職Lv上限で割振拒否")

	# 騎士へ転職（必要条件: 戦士Lv2 達成）
	var chg := session.toggle_member_job_active(0, "job_knight")
	_assert_true(bool(chg.get("ok", false)), "条件達成で騎士へ転職成功")
	_assert_true(m.is_job_active("job_knight") and not m.is_job_active("job_warrior"), "シングルクラスなので1職のみ所属")
	_assert_eq(m.get_raw_job_level("job_knight"), 0, "Lv0で所属しても自動的にLv1に上がらない")
	_assert_eq(m.get_job_points(), 65, "Lv0で所属しても職業ポイントを消費しない")
	_assert_eq(m.get_allocated_job_count(), 1, "Lv0所属職は割振職業数に含まれない")
	_assert_true(not bool(session.deallocate_member_job_point(0, "job_knight").get("ok", false)), "Lv0所属職はLv-できない")
	# Lv0所属状態でもステータス・スキル判定が安全に動作する（騎士Lv0による防御成長なし）
	_assert_eq(m.get_effective_defense(), 10, "Lv0所属職のステータス成長は適用されない")

	# 騎士Lv0→Lv1 (cost=10) -> 割振職数2/2
	var ak1 := session.allocate_member_job_point(0, "job_knight")
	_assert_true(bool(ak1.get("ok", false)), "騎士へ割振成功(2/2職)")
	_assert_eq(m.get_raw_job_level("job_knight"), 1, "騎士Lv0→Lv1")
	_assert_eq(m.get_job_points(), 55, "騎士Lv0→Lv1消費10pt (65-10=55)")
	# 資質(job_trait)は最大割振職業数2で拒否
	var at1 := session.allocate_member_job_point(0, "job_trait")
	_assert_true(not bool(at1.get("ok", false)), "最大割振職業数上限で3職目拒否")

	# スキルスロットに sk_shared をセットしてから一括初期化
	session.refresh_member_skills(m, false)
	var eq_res := session.equip_member_skill_slot(0, "sk_shared")
	_assert_true(bool(eq_res.get("ok", false)), "sk_shared をスキルスロットにセット")

	# 減算テスト：戦士Lv3→Lv2→Lv1→Lv0
	var d1 := session.deallocate_member_job_point(0, "job_warrior")
	_assert_true(bool(d1.get("ok", false)), "職業ポイントLv-成功")
	_assert_eq(m.get_raw_job_level("job_warrior"), 2, "Lv3→Lv2")
	_assert_eq(m.get_allocated_job_count(), 2, "戦士Lv2+騎士Lv1=2")
	_assert_true(m.is_job_active("job_knight"), "戦士Lv2なら騎士の所属維持")
	var d2 := session.deallocate_member_job_point(0, "job_warrior")
	_assert_true(bool(d2.get("ok", false)), "Lv2→Lv1成功")
	_assert_eq(m.get_raw_job_level("job_warrior"), 1, "Lv2→Lv1")
	# 騎士の必要条件(戦士Lv2)を満たさなくなったので、騎士のポイントも自動初期化・所属解除される
	_assert_eq(m.get_raw_job_level("job_knight"), 0, "前提未達になった騎士のLvも0へ初期化")
	_assert_true(not m.is_job_active("job_knight"), "前提未達になった騎士の所属が自動解除")
	_assert_eq(m.get_allocated_job_count(), 1, "Lv1でも職業割振数にカウントされる(戦士Lv1のみ=1)")
	_assert_true(not bool(session.allocate_member_job_point(0, "job_knight").get("ok", false)), "必要職業Lv未達の騎士にはポイント割振不可")
	var d3 := session.deallocate_member_job_point(0, "job_warrior")
	_assert_true(bool(d3.get("ok", false)), "Lv1→Lv0成功")
	_assert_eq(m.get_raw_job_level("job_warrior"), 0, "Lv1→Lv0")
	_assert_eq(m.get_allocated_job_count(), 0, "Lv0に戻すと割振数0")
	# 戦士Lv0→Lv1再割振でも騎士は未達のまま割振不可
	var re1 := session.allocate_member_job_point(0, "job_warrior")
	_assert_true(bool(re1.get("ok", false)), "戦士Lv0→Lv1再割振成功")
	_assert_eq(m.get_allocated_job_count(), 1, "戦士Lv1のみ割振数1/2")
	_assert_true(not bool(session.allocate_member_job_point(0, "job_knight").get("ok", false)), "戦士Lv1では必要Lv2未達のため騎士割振不可")

	# 一括初期化：全ポイント返還＆前提未達になった騎士の所属解除＆スキルスロット整合
	var rst := session.reset_member_job_points(0)
	_assert_true(bool(rst.get("ok", false)), "職業ポイント一括初期化成功")
	_assert_eq(m.get_job_points(), 100, "割振ポイントが全額返還")
	_assert_true(not m.is_job_active("job_knight"), "前提未達となった騎士の所属が自動解除")
	_assert_true(not m.get_equipped_skill_slot_ids().has("sk_shared"), "忘却したsk_sharedがスキルスロットから自動解除")


func _test_multiclass_growth_multiplier() -> void:
	print("[4] マルチクラス自動所属・解除＆(味方Lv-1)乗算")
	var session := _create_fixture(JobDatabase.JOB_SYSTEM_POINT_MULTI)
	var m := session.party[0]
	m.change_level(5 - m.get_level()) # 味方Lv-1 = 4
	m.set_job_points(200)
	_assert_true(m.is_job_active("job_warrior"), "初期Lv1の戦士はマルチクラスで自動所属")
	_assert_true(not m.is_job_active("job_knight"), "Lv0の騎士はマルチクラスで未所属")
	# Lv+で自動所属、Lv-で0になると自動解除
	_assert_true(bool(session.allocate_member_job_point(0, "job_warrior").get("ok", false)), "戦士Lv1→Lv2割振")
	_assert_true(bool(session.allocate_member_job_point(0, "job_knight").get("ok", false)), "騎士Lv0→Lv1割振")
	_assert_true(m.is_job_active("job_knight"), "マルチクラスでLv1以上になると自動所属(true)")
	_assert_true(bool(session.deallocate_member_job_point(0, "job_knight").get("ok", false)), "騎士Lv1→Lv0減算")
	_assert_true(not m.is_job_active("job_knight"), "マルチクラスでLv0になると自動未所属(false)")
	# 割り振り専用職(allocation_only)はLv1以上でも所属扱いにならない
	_assert_true(bool(session.allocate_member_job_point(0, "job_trait").get("ok", false)), "資質Lv0→Lv1割振")
	_assert_true(not m.is_job_active("job_trait"), "割り振り専用職はマルチクラスでも自動所属しない")
	session.deallocate_member_job_point(0, "job_trait")
	# イベントコマンド経由のレベル変更でも自動所属・未所属が同期される
	session.change_actor_job_levels("actor_hero", ["job_warrior"], 3, "set")
	session.change_actor_job_levels("actor_hero", ["job_knight"], 2, "set")
	_assert_true(m.is_job_active("job_warrior") and m.is_job_active("job_knight"), "Lv変更で2職自動同時所属")
	# 戦士攻撃成長: 2.0 * 3 * (5-1) = 24 -> 20 + 24 = 44
	_assert_eq(m.get_effective_attack(), 44, "マルチクラス攻撃力成長 jobLv*(actorLv-1) 反映")
	# 騎士防御成長: 3.0 * 2 * (5-1) = 24 -> 10 + 24 = 34
	_assert_eq(m.get_effective_defense(), 34, "マルチクラス防御力成長 jobLv*(actorLv-1) 反映")
	# Lv0代入で自動未所属
	session.change_actor_job_levels("actor_hero", ["job_knight"], 0, "set")
	_assert_true(not m.is_job_active("job_knight"), "イベントLv0代入でマルチクラス自動未所属")
	# 一括初期化でLv0になった職業も自動未所属
	session.reset_member_job_points(0)
	_assert_true(m.get_active_job_ids().is_empty(), "マルチクラス一括初期化で全Lv0職が未所属")


func _test_exp_mode_and_troop_reward() -> void:
	print("[5] 職業経験値制＆敵グループ獲得上限Lv")
	var session := _create_fixture(JobDatabase.JOB_SYSTEM_EXP)
	var m := session.party[0]
	m.change_level(3 - m.get_level())
	var g1 := session.grant_battle_job_exp("tr_job_test") # +15EXP (Lv1->2必要 10+5*1=15)
	_assert_true(bool(g1.get("ok", false)), "職業経験値獲得成功")
	_assert_eq(m.get_raw_job_level("job_warrior"), 2, "職業EXPでLv1→Lv2に上昇")
	# 通常モード(EXP)は growth_mult = max(0, jobLv): 2.0 * 2 = 4 -> 20 + 4 = 24
	_assert_eq(m.get_effective_attack(), 24, "通常モード(EXP)の攻撃力成長 jobLv 反映")
	# 上限Lv5を超えたら獲得不可
	m.change_level(6 - m.get_level())
	var prev_exp := m.get_job_exp("job_warrior")
	var g2 := session.grant_battle_job_exp("tr_job_test")
	_assert_eq(int(g2.get("granted", -1)), 0, "上限Lv超過時は職業経験値を獲得しない")
	_assert_eq(m.get_job_exp("job_warrior"), prev_exp, "経験値が増加していない")


func _test_inheritance_ref_level_and_passive_req() -> void:
	print("[6] 継承3種・習得レベル参照職業・パッシブ発動条件職業")
	var session := _create_fixture(JobDatabase.JOB_SYSTEM_POINT)
	var m := session.party[0]
	m.set_job_level_direct("job_warrior", 2)
	m.set_job_level_direct("job_knight", 1)
	# 騎士へ転職（騎士は job_warrior の専用スキルを継承可能＆習得Lv参照職に含む）
	session.toggle_member_job_active(0, "job_knight")
	session.refresh_member_skills(m, false)
	var learned := m.get_job_learned_skill_ids()
	_assert_true(learned.has("sk_shared"), "共用スキル習得")
	_assert_true(learned.has("sk_excl_allow"), "専用かつ継承許可スキルを継承")
	_assert_true(not learned.has("sk_excl_forbid"), "専用かつ継承禁止スキルは非継承")
	# 参照職業合算: 騎士Lv1 + 戦士Lv2 = 3 >= learn_level(3)
	_assert_true(learned.has("sk_ref"), "習得レベル参照職業の合算Lvでsk_ref習得")
	# 極意強化も騎士転職後に共用として習得
	_assert_true(m.get_unlocked_mastery_ids().has("ms_war"), "職業習得極意強化 ms_war 解放")
	# パッシブ発動条件職業チェック（sk_p_req は job_warrior Lv2 必須）
	session.system_db.use_skill_slots = false
	var p_sk: SkillData = session.skill_db.get_skill_by_id("sk_p_req")
	_assert_true(m.is_passive_skill_active(p_sk), "必要職業Lv達成時はパッシブ有効")
	m.set_job_level_direct("job_warrior", 1)
	_assert_true(not m.is_passive_skill_active(p_sk), "必要職業Lv未達時はパッシブ無効")


func _test_locks_and_event_commands() -> void:
	print("[7] ロック優先度＆イベントコマンド4種")
	var session := _create_fixture(JobDatabase.JOB_SYSTEM_POINT)
	var m := session.party[0]
	# 賢者は always_unlocked=false なので初期不可
	_assert_true(not bool(session.toggle_member_job_active(0, "job_sage").get("ok", false)), "未解放職業への転職不可")
	# イベント: 職業転職許可フラグON
	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_SET_JOB_UNLOCK_FLAG,
		"job_id": "job_sage",
		"enabled": true,
	}, session)
	_assert_true(session.is_job_unlocked_flag("job_sage"), "転職許可フラグON")

	# イベント: 職業タグのロック (magic)
	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_LOCK_JOB_TAG,
		"actor_id": "actor_hero",
		"class_tag": "magic",
		"locked": true,
	}, session)
	_assert_true(m.is_job_locked("job_sage"), "タグロックで賢者がロック")
	_assert_true(not bool(session.toggle_member_job_active(0, "job_sage").get("ok", false)), "タグロック中は転職不可")
	# レベル操作もブロックされる
	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_CHANGE_JOB_LEVEL,
		"actor_id": "actor_hero",
		"job_ids": ["job_sage"],
		"target_level": 5,
		"operation": "set",
	}, session)
	_assert_eq(m.get_raw_job_level("job_sage"), 0, "タグロック中はLv操作不可")

	# ロック解除→Lv引き上げ＆代入→転職
	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_LOCK_JOB_TAG,
		"actor_id": "actor_hero",
		"class_tag": "magic",
		"locked": false,
	}, session)
	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_CHANGE_JOB_LEVEL,
		"actor_id": "actor_hero",
		"job_ids": ["job_sage"],
		"target_level": 5,
		"operation": "set",
	}, session)
	_assert_eq(m.get_raw_job_level("job_sage"), 5, "Lv代入で5")
	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_CHANGE_JOB_LEVEL,
		"actor_id": "actor_hero",
		"job_ids": ["job_sage"],
		"target_level": 3,
		"operation": "raise",
	}, session)
	_assert_eq(m.get_raw_job_level("job_sage"), 5, "Lv引き上げで現在Lv5を下回らない")
	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_CHANGE_JOB,
		"actor_id": "actor_hero",
		"job_ids": ["job_sage"],
	}, session)
	_assert_true(m.is_job_active("job_sage"), "イベントコマンド職業の変更で賢者に転職")


func _test_save_load_and_legacy_compat() -> void:
	print("[8] セーブ/ロード互換＆旧セーブ安全初期化")
	var session := _create_fixture(JobDatabase.JOB_SYSTEM_POINT)
	var m := session.party[0]
	m.set_job_points(42)
	m.set_job_level_direct("job_warrior", 3)
	m.set_job_exp("job_warrior", 77)
	m.set_runtime_job_tag_lock("magic", true)
	session.set_job_unlock_flag("job_sage", true)

	var actor_dict: Dictionary = session._serialize_actor_state(m)
	var unlock_flags_copy: Dictionary = session.job_unlock_flags.duplicate(true)

	var session2 := _create_fixture(JobDatabase.JOB_SYSTEM_POINT)
	session2.job_unlock_flags = unlock_flags_copy
	var m2: BattlerState = session2._deserialize_actor_state(actor_dict)
	_assert_true(m2 != null, "アクター状態デシリアライズ成功")
	_assert_eq(m2.get_job_points(), 42, "job_points復元")
	_assert_eq(m2.get_raw_job_level("job_warrior"), 3, "job_levels復元")
	_assert_eq(m2.get_job_exp("job_warrior"), 77, "job_exps復元")
	_assert_true(m2.is_job_tag_locked("magic"), "runtime_job_tag_locks復元")
	_assert_true(session2.is_job_unlocked_flag("job_sage"), "job_unlock_flags復元")

	# 旧セーブ（職業フィールド欠損）でもエラーにならずデフォルト初期化
	var legacy: Dictionary = actor_dict.duplicate(true)
	legacy.erase("job_levels")
	legacy.erase("job_exps")
	legacy.erase("active_job_ids")
	legacy.erase("runtime_job_tag_locks")
	legacy.erase("job_points")
	legacy.erase("job_allocated_points")
	var session3 := _create_fixture(JobDatabase.JOB_SYSTEM_POINT)
	var m3: BattlerState = session3._deserialize_actor_state(legacy)
	_assert_true(m3 != null, "旧セーブアクターデシリアライズ成功")
	_assert_eq(m3.get_job_points(), 0, "旧セーブ互換: job_points=0")
	_assert_true(not m3.is_job_tag_locked("magic"), "旧セーブ互換: ロックなし")


func _test_menu_and_db_editor_ui() -> void:
	print("[9] メニュー職業画面＆DBエディタ職業DBタブ検証")
	var session := _create_fixture(JobDatabase.JOB_SYSTEM_POINT)
	session.party[0].set_job_points(50)
	session.system_db.job_point_tag_filters = PackedStringArray(["melee", "magic"])

	var menu_packed := load("res://core/scenes/map/map_menu_scene.tscn") as PackedScene
	var menu := menu_packed.instantiate() as MapMenuScene
	root.add_child(menu)
	await process_frame
	menu.open_menu(session, { "map_name": "テストマップ" })
	await process_frame
	var job_btn := menu._cmd_buttons.get(MapMenuScene.Section.JOB, null) as Button
	_assert_true(job_btn != null and job_btn.visible, "モード有効＆表示ONで職業コマンド表示")
	menu._switch_section(MapMenuScene.Section.JOB)
	await process_frame
	_assert_true(menu._job_action_buttons.size() >= 3, "職業画面にアクションボタンが構築される")
	# マルチクラス制時は「所属する」「解除する」ボタンが非表示かつフォーカス対象外
	session.system_db.job_system_mode = JobDatabase.JOB_SYSTEM_POINT_MULTI
	menu._rebuild_section_content()
	await process_frame
	var has_active_toggle_btn := false
	for jb: Button in menu._job_action_buttons:
		if jb != null and (jb.text == "所属する" or jb.text == "解除する" or jb.text == "転職する" or jb.text == "所属中"):
			has_active_toggle_btn = true
	_assert_true(not has_active_toggle_btn, "マルチクラス制時は所属系ボタンが非表示かつフォーカス対象外")
	session.system_db.job_system_mode = JobDatabase.JOB_SYSTEM_POINT
	# show_menu_job_command=false の時はサイドバーページング更新後も非表示になること
	session.system_db.show_menu_job_command = false
	menu._refresh_sidebar()
	_assert_true(not job_btn.visible, "メニュー時職業コマンド表示OFF時は職業ボタンが非表示")
	_assert_true(not menu._get_eligible_sidebar_buttons().has(job_btn), "OFF時はサイドバー表示対象からも除外")
	session.system_db.show_menu_job_command = true
	menu.queue_free()
	await process_frame

	# モードNONEでは非表示
	session.system_db.job_system_mode = JobDatabase.JOB_SYSTEM_NONE
	_assert_true(not session.is_job_menu_enabled(), "モードNONE時はis_job_menu_enabled=false")

	# DBエディタ職業タブ構築＆選択検証
	var ed_packed := load("res://editor/scenes/database_editor_scene.tscn") as PackedScene
	var ed := ed_packed.instantiate()
	root.add_child(ed)
	await process_frame
	_assert_true(ed._job_list != null and ed._job_detail_box != null, "DBエディタに職業DBタブが存在")
	ed._on_add_job()
	await process_frame
	_assert_true(ed._job_db != null and ed._job_db.jobs.size() >= 1, "DBエディタで職業を追加可能")
	ed.queue_free()
	await process_frame


func _test_battler_job_point_base_and_growth() -> void:
	print("[10] 味方バトラーの職業ポイント基本値・1Lv成長値")
	var hero := BattlerData.new()
	hero.battler_id = "hero_jp"
	hero.display_name = "JPテスト勇者"
	hero.is_ally = true
	hero.level = 1
	hero.initial_level = 1
	hero.base_job_points = 10
	hero.job_point_growth = 1.256 # 小数点2桁丸め -> 1.26
	_assert_true(is_equal_approx(hero.job_point_growth, 1.26), "job_point_growthが小数点2桁に丸められる (%.3f)" % hero.job_point_growth)

	var st := BattlerState.new()
	st.initialize_from_data(hero, 1, BattleManager.BATTLE_TEAM_PLAYER)
	_assert_eq(st.get_max_job_points(), 10, "Lv1の最大職業ポイント=10")
	_assert_eq(st.get_job_points(), 10, "Lv1初期job_points=10")

	# Lv1 → Lv5 (+4Lv): floor(1.26 * 4) = 5 -> max=15 (+5加算)
	st.change_level(4)
	_assert_eq(st.get_max_job_points(), 15, "Lv5の最大職業ポイント=15")
	_assert_eq(st.get_job_points(), 15, "レベルアップ差分でjob_pointsが15に増加")
