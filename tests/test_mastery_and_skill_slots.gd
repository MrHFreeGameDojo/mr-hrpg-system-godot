extends SceneTree

## 極意強化・スキルスロット制・CP共有システムの統合単体テスト。

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	print("=== test_mastery_and_skill_slots 開始 ===")
	_test_db_persistence()
	_test_cp_and_shared_budget()
	_test_skill_slot_constraints_and_passive_activation()
	_test_mastery_unlock_requirements_and_reset()
	_test_equipment_granted_masteries_and_legacy_compat()
	_test_save_load_and_legacy_compat()
	await _test_menu_ui_visibility_and_sections()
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


func _make_skill(sid: String, dname: String, action_type: int, req_cp: int, no_slot: bool = false, forbid_tags: Array = []) -> SkillData:
	var sk := SkillData.new()
	sk.skill_id = sid
	sk.display_name = dname
	sk.action_type = action_type
	sk.required_cp = req_cp
	sk.no_skill_slot_required = no_slot
	sk.skill_slot_forbid_tags = PackedStringArray(forbid_tags)
	if action_type == BattleAction.ACTION_TYPE_PASSIVE:
		var prof := StatModifierProfile.new()
		prof.attack_flat = 10
		sk.stat_changes = prof
	return sk


func _create_fixture() -> MapRuntimeSession:
	var session := MapRuntimeSession.new()
	session.initialize_from_databases(false)

	# スキルDB
	var sdb := SkillDatabase.new()
	var sk_slash := _make_skill("sk_slash", "斬撃", BattleAction.ACTION_TYPE_SKILL_PHYSICAL, 3, false, ["stance"])
	var sk_bash := _make_skill("sk_bash", "強撃", BattleAction.ACTION_TYPE_SKILL_PHYSICAL, 3, false, ["stance"])
	var sk_fire := _make_skill("sk_fire", "ファイア", BattleAction.ACTION_TYPE_SKILL_MAGIC, 4, false, [])
	var sk_free := _make_skill("sk_free", "基本攻撃強化", BattleAction.ACTION_TYPE_PASSIVE, 5, true, [])
	var sk_passive_atk := _make_skill("sk_p_atk", "剛力", BattleAction.ACTION_TYPE_PASSIVE, 4, false, [])
	var sk_ultimate := _make_skill("sk_ult", "奥義", BattleAction.ACTION_TYPE_SKILL_PHYSICAL, 5, false, [])
	var sk_item := _make_skill("sk_item", "薬草", BattleAction.ACTION_TYPE_ITEM, 0, false, [])
	sdb.skills = [sk_slash, sk_bash, sk_fire, sk_free, sk_passive_atk, sk_ultimate, sk_item]
	session.skill_db = sdb

	# 極意強化DB
	var mdb := MasteryDatabase.new()
	var m_base := MasteryData.new()
	m_base.mastery_id = "m_sword"
	m_base.display_name = "剣の極意"
	var sl1 := MasterySkillLearnEntry.new()
	sl1.required_points = 2
	sl1.skill_id = "sk_p_atk"
	var sl2 := MasterySkillLearnEntry.new()
	sl2.required_points = 3
	sl2.skill_id = "sk_fire"
	m_base.skill_learns = [sl1, sl2]
	var unl := MasteryUnlockEntry.new()
	unl.mastery_id = "m_high"
	unl.unlock_level = 2
	m_base.unlock_masteries = [unl]

	var m_high := MasteryData.new()
	m_high.mastery_id = "m_high"
	m_high.display_name = "剣聖の極意"
	var hsl1 := MasterySkillLearnEntry.new()
	hsl1.required_points = 4
	hsl1.skill_id = "sk_ult"
	m_high.skill_learns = [hsl1]
	var req := MasteryRequirementEntry.new()
	req.mastery_id = "m_sword"
	req.required_level = 2
	m_high.required_masteries = [req]
	mdb.masteries = [m_base, m_high]
	session.mastery_db = mdb

	# 装備DB
	var edb := EquipmentDatabase.new()
	var eq_ring := EquipmentData.new()
	eq_ring.equipment_id = "eq_cp_ring"
	eq_ring.display_name = "極意の指輪"
	eq_ring.required_ep = 1
	eq_ring.mastery_cp_bonus = 5
	eq_ring.equipable_slot_ids = PackedStringArray(["weapon"])
	edb.equipments = [eq_ring]
	session.equipment_db = edb

	# バトラーDB
	var bdb := BattlerDatabase.new()
	var hero := BattlerData.new()
	hero.battler_id = "hero_test"
	hero.display_name = "テスト勇者"
	hero.is_ally = true
	hero.level = 3
	hero.initial_level = 3
	hero.attack = 20
	hero.base_ep = 10
	hero.base_cp = 10
	hero.cp_growth = 1.5 # Lv3 -> 10 + floor(1.5 * 2) = 13
	hero.max_skill_slots = 2
	hero.skill_ids = PackedStringArray(["sk_slash", "sk_bash", "sk_free", "sk_item"])
	var bm := BattlerMasteryLearnEntry.new()
	bm.mastery_id = "m_sword"
	bm.learn_level = 1
	hero.learnable_masteries = [bm]
	bdb.battlers = [hero]
	session.battler_db = bdb

	# システムDB
	var sys_db := GameSystemDatabase.new()
	sys_db.max_party_members = 4
	sys_db.show_menu_mastery_command = true
	sys_db.use_skill_slots = true
	sys_db.use_skill_slot_cp = true
	session.system_db = sys_db

	session.add_party_member("hero_test")
	return session


func _test_db_persistence() -> void:
	print("--- 1. 新規/拡張DB 保存・再読み込み ---")
	var mdb := MasteryDatabase.new()
	var m := MasteryData.new()
	m.mastery_id = "m_1"
	m.display_name = "炎の極意"
	var e1 := MasterySkillLearnEntry.new()
	e1.required_points = 3
	e1.skill_id = "sk_1"
	var e2 := MasterySkillLearnEntry.new()
	e2.required_points = 5
	e2.skill_id = "sk_2"
	m.skill_learns = [e1, e2]
	mdb.masteries = [m]
	var tmp_m := "user://__tmp_mastery_db.tres"
	_assert_eq(ResourceSaver.save(mdb, tmp_m), OK, "MasteryDatabase 保存成功")
	var loaded_m := ResourceLoader.load(tmp_m, "", ResourceLoader.CACHE_MODE_IGNORE) as MasteryDatabase
	_assert_true(loaded_m != null, "MasteryDatabase 読込成功")
	if loaded_m != null:
		var lm := loaded_m.get_mastery_by_id("m_1")
		_assert_true(lm != null, "極意データ取得")
		_assert_eq(lm.get_cumulative_points_for_level(2), 8, "累計必要ポイント計算(3+5=8)")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_m))

	var sys := GameSystemDatabase.new()
	sys.show_menu_mastery_command = true
	sys.use_skill_slots = true
	sys.use_skill_slot_cp = true
	var tmp_s := "user://__tmp_sys_mastery.tres"
	_assert_eq(ResourceSaver.save(sys, tmp_s), OK, "GameSystemDatabase 保存成功")
	var loaded_s := ResourceLoader.load(tmp_s, "", ResourceLoader.CACHE_MODE_IGNORE) as GameSystemDatabase
	_assert_true(loaded_s.show_menu_mastery_command and loaded_s.use_skill_slots and loaded_s.use_skill_slot_cp, "システムフラグ復元")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_s))


func _test_cp_and_shared_budget() -> void:
	print("--- 2. CP 計算・共有・CP有効フラグON/OFF ---")
	var session := _create_fixture()
	var m := session.party[0]
	_assert_eq(m.get_max_cp(), 13, "最大CP = 10 + floor(1.5*(3-1)) = 13")
	_assert_eq(m.get_remaining_cp(), 13, "初期残りCP = 13")

	# 極意Lv1 (2CP消費) + スロットセット(3CP消費) = 5CP消費 -> 残り8
	_assert_true(bool(session.level_up_member_mastery(0, "m_sword").get("ok", false)), "剣の極意 Lv1 強化")
	_assert_true(bool(session.equip_member_skill_slot(0, "sk_slash").get("ok", false)), "斬撃セット(3CP)")
	_assert_eq(m.get_used_mastery_cp(), 2, "極意消費CP=2")
	_assert_eq(m.get_used_skill_slot_cp(), 3, "スロット消費CP=3")
	_assert_eq(m.get_remaining_cp(), 8, "共有残りCP=8")

	# スキルスロット制CP有効フラグ OFF にするとスロット消費CP=0
	session.system_db.use_skill_slot_cp = false
	_assert_eq(m.get_used_skill_slot_cp(), 0, "CPフラグOFF時はスロット消費CP=0")
	_assert_eq(m.get_remaining_cp(), 11, "CPフラグOFF時の残りCP=11")
	session.system_db.use_skill_slot_cp = true


func _test_skill_slot_constraints_and_passive_activation() -> void:
	print("--- 3. スキルスロット制約とパッシブ発動制御 ---")
	var session := _create_fixture()
	var m := session.party[0]
	# タグ共通パース・比較
	_assert_eq(Array(BattlerState.parse_tags_csv(" stance, fire ,stance, ")), ["stance", "fire"], "タグパース共通関数")
	_assert_true(BattlerState.has_overlapping_tag(PackedStringArray(["a", "stance"]), PackedStringArray(["stance", "b"])), "タグ重複判定")

	# 「スキルセット不要」パッシブはセット不可だが常時発動(+10 ATK)
	var no_slot_check := m.check_skill_slot_equip("sk_free")
	_assert_eq(str(no_slot_check.get("reason", "")), "no_slot_required", "スロット不要スキルはセット不可")
	_assert_eq(m.get_effective_attack(), 30, "スロット不要パッシブはセットしなくても常時発動(20+10=30)")

	# 極意Lv1で「剛力」(パッシブ +10 ATK, 4CP)習得 → セット前は発動しない
	_assert_true(bool(session.level_up_member_mastery(0, "m_sword").get("ok", false)), "剛力習得")
	_assert_eq(m.get_effective_attack(), 30, "未セットのパッシブは効果未発動")
	_assert_true(bool(session.equip_member_skill_slot(0, "sk_p_atk").get("ok", false)), "剛力セット")
	_assert_eq(m.get_effective_attack(), 40, "セット済みパッシブは効果発動(30+10=40)")

	# 禁止タグ重複 (stance) — スロットに空きがある状態 (1/2) で重複タグが弾かれることを検証
	_assert_true(bool(session.unequip_member_skill_slot(0, "sk_p_atk").get("ok", false)), "剛力を一時解除")
	_assert_true(bool(session.equip_member_skill_slot(0, "sk_slash").get("ok", false)), "斬撃セット(stance)")
	var tag_check := m.check_skill_slot_equip("sk_bash")
	_assert_eq(str(tag_check.get("reason", "")), "forbid_tag", "同一禁止タグの同時セット不可")

	# 再度剛力をセットしてスロット上限 (2/2) を検証
	_assert_true(bool(session.equip_member_skill_slot(0, "sk_p_atk").get("ok", false)), "剛力を再セット")
	session.level_up_member_mastery(0, "m_sword") # sk_fire習得
	var full_check := m.check_skill_slot_equip("sk_fire")
	_assert_eq(str(full_check.get("reason", "")), "slot_full", "スロット上限超過はセット不可")

	# get_skills() はスロット適用済みのみ（sk_free, sk_p_atk, sk_slash, sk_item）
	var active_ids: Array[String] = []
	for sk in m.get_skills():
		if sk is SkillData:
			active_ids.append((sk as SkillData).skill_id)
	_assert_true(active_ids.has("sk_free") and active_ids.has("sk_slash") and not active_ids.has("sk_bash"), "get_skills() がスロット制に追従")


func _test_mastery_unlock_requirements_and_reset() -> void:
	print("--- 4. 極意派生解放・前提条件・一括リセット整合性 ---")
	var session := _create_fixture()
	var m := session.party[0]
	_assert_eq(Array(m.get_unlocked_mastery_ids()), ["m_sword"], "初期解放は剣の極意のみ")
	# Lv1 -> 未解放
	session.level_up_member_mastery(0, "m_sword")
	_assert_eq(Array(m.get_unlocked_mastery_ids()), ["m_sword"], "Lv1では派生未解放")
	# Lv2 -> m_high 派生解放
	var up2 := session.level_up_member_mastery(0, "m_sword")
	_assert_true(bool(up2.get("ok", false)), "Lv2強化成功")
	_assert_true(m.get_unlocked_mastery_ids().has("m_high"), "Lv2到達で剣聖の極意が派生解放")
	_assert_true(m.are_mastery_requirements_met("m_high"), "必要極意条件を達成")

	# 習得した sk_p_atk をスロットセットしてから一括リセット
	_assert_true(bool(session.equip_member_skill_slot(0, "sk_p_atk").get("ok", false)), "極意スキルをスロットへセット")
	var reset_res := session.reset_member_masteries(0)
	_assert_true(bool(reset_res.get("ok", false)), "一括リセット成功")
	_assert_eq(int(reset_res.get("refunded_cp", 0)), 5, "返還CP=2+3=5")
	_assert_true(not m.has_skill_in_slot("sk_p_atk"), "忘却したスキルがスキルスロットから自動解除される")
	_assert_eq(m.get_remaining_cp(), 13, "残りCPが全額返還される")


func _test_equipment_granted_masteries_and_legacy_compat() -> void:
	print("--- 5. 装備「装備時極意強化習得」・解除時整合・旧形式互換 ---")
	var session := _create_fixture()
	var m := session.party[0]

	# 装備付与専用の極意（m_eq_base -> Lv1で m_eq_sub 派生解放）と習得スキルを追加
	var sk_eq := _make_skill("sk_eq_m", "装備極意技", BattleAction.ACTION_TYPE_SKILL_PHYSICAL, 2, false, [])
	var sk_eq_sub := _make_skill("sk_eq_sub", "派生極意技", BattleAction.ACTION_TYPE_PASSIVE, 2, false, [])
	var sk_list: Array[SkillData] = []
	for s in session.skill_db.skills:
		if s != null:
			sk_list.append(s)
	sk_list.append(sk_eq)
	sk_list.append(sk_eq_sub)
	session.skill_db.skills = sk_list

	var m_eq_base := MasteryData.new()
	m_eq_base.mastery_id = "m_eq_base"
	m_eq_base.display_name = "秘剣の極意"
	var esl1 := MasterySkillLearnEntry.new()
	esl1.required_points = 3
	esl1.skill_id = "sk_eq_m"
	m_eq_base.skill_learns = [esl1]
	var eunl := MasteryUnlockEntry.new()
	eunl.mastery_id = "m_eq_sub"
	eunl.unlock_level = 1
	m_eq_base.unlock_masteries = [eunl]

	var m_eq_sub := MasteryData.new()
	m_eq_sub.mastery_id = "m_eq_sub"
	m_eq_sub.display_name = "秘剣奥義の極意"
	var essl1 := MasterySkillLearnEntry.new()
	essl1.required_points = 2
	essl1.skill_id = "sk_eq_sub"
	m_eq_sub.skill_learns = [essl1]
	var ereq := MasteryRequirementEntry.new()
	ereq.mastery_id = "m_eq_base"
	ereq.required_level = 1
	m_eq_sub.required_masteries = [ereq]

	var m_list: Array[MasteryData] = []
	for md in session.mastery_db.masteries:
		if md != null:
			m_list.append(md)
	m_list.append(m_eq_base)
	m_list.append(m_eq_sub)
	session.mastery_db.masteries = m_list

	# 装備DBへ「装備時極意強化習得」装備を追加（武器・防具・上書き用武器）
	var eq_granted_w := EquipmentData.new()
	eq_granted_w.equipment_id = "eq_gm_weapon"
	eq_granted_w.display_name = "秘剣の刀"
	eq_granted_w.required_ep = 1
	eq_granted_w.equipable_slot_ids = PackedStringArray(["weapon"])
	eq_granted_w.granted_mastery_ids = PackedStringArray(["m_eq_base"])

	var eq_granted_a := EquipmentData.new()
	eq_granted_a.equipment_id = "eq_gm_armor"
	eq_granted_a.display_name = "秘剣の護符"
	eq_granted_a.required_ep = 1
	eq_granted_a.equipable_slot_ids = PackedStringArray(["armor"])
	eq_granted_a.granted_mastery_ids = PackedStringArray(["m_eq_base"])

	var eq_plain_w := EquipmentData.new()
	eq_plain_w.equipment_id = "eq_plain_weapon"
	eq_plain_w.display_name = "鉄の剣"
	eq_plain_w.required_ep = 1
	eq_plain_w.equipable_slot_ids = PackedStringArray(["weapon"])

	# 旧形式（mastery_bonuses 残存）装備も用意
	var eq_legacy_list := EquipmentData.new()
	eq_legacy_list.equipment_id = "eq_legacy_bonus"
	eq_legacy_list.display_name = "旧極意の指輪"
	eq_legacy_list.required_ep = 1
	eq_legacy_list.mastery_cp_bonus = 5
	var lb := EquipmentMasteryBonusEntry.new()
	lb.mastery_id = "m_eq_base"
	lb.bonus_value = 2
	eq_legacy_list.mastery_bonuses = [lb]
	eq_legacy_list.equipable_slot_ids = PackedStringArray(["weapon"])

	# 錬成装備ベース（granted_mastery_ids を引き継ぐか確認）
	var eq_forged_base := EquipmentData.new()
	eq_forged_base.equipment_id = "eq_forged_gm"
	eq_forged_base.display_name = "錬成秘剣"
	eq_forged_base.is_forged_equipment = true
	eq_forged_base.required_ep = 1
	eq_forged_base.equipable_slot_ids = PackedStringArray(["weapon"])
	eq_forged_base.granted_mastery_ids = PackedStringArray(["m_eq_base"])

	var eq_list: Array[EquipmentData] = []
	for ex in session.equipment_db.equipments:
		if ex != null:
			eq_list.append(ex)
	eq_list.append(eq_granted_w)
	eq_list.append(eq_granted_a)
	eq_list.append(eq_plain_w)
	eq_list.append(eq_legacy_list)
	eq_list.append(eq_forged_base)
	session.equipment_db.equipments = eq_list

	# 1) DB保存・再読込検証
	var tmp_eq := "user://__tmp_equip_gm_db.tres"
	_assert_eq(ResourceSaver.save(session.equipment_db, tmp_eq), OK, "granted_mastery_ids 付き EquipmentDatabase 保存成功")
	var loaded_eq_db := ResourceLoader.load(tmp_eq, "", ResourceLoader.CACHE_MODE_IGNORE) as EquipmentDatabase
	_assert_true(loaded_eq_db != null, "EquipmentDatabase 再読込成功")
	if loaded_eq_db != null:
		var leq := loaded_eq_db.get_equipment_by_id("eq_gm_weapon")
		_assert_true(leq != null and Array(leq.granted_mastery_ids) == ["m_eq_base"], "granted_mastery_ids が正しく保存・復元される")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_eq))

	# 2) 旧形式（mastery_cp_bonus / mastery_bonuses）は安全に無視され空選択相当になること
	session.add_equipment("eq_legacy_bonus", 1)
	_assert_true(bool(session.equip_from_inventory(0, "weapon", "eq_legacy_bonus").get("ok", false)), "旧形式装備を装着")
	_assert_eq(m.get_max_cp(), 13, "旧 mastery_cp_bonus=5 は適用されず最大CP=13のまま")
	_assert_eq(m.get_equipment_mastery_bonus("m_eq_base"), 0, "旧 mastery_bonuses は適用されず補正0")
	_assert_true(not m.get_unlocked_mastery_ids().has("m_eq_base"), "旧形式装備では極意が習得されない（空選択扱い）")
	session.unequip_to_inventory(0, "weapon")

	# 3) 未装備時は利用不可 → 装備すると習得状態になりCP割振・派生解放・スキル習得可能
	_assert_true(not m.get_unlocked_mastery_ids().has("m_eq_base"), "未装備時は m_eq_base 未習得")
	_assert_eq(str(session.check_mastery_level_up(m, "m_eq_base").get("reason", "")), "locked", "未装備時はCP割振不可")
	session.add_equipment("eq_gm_weapon", 1)
	session.add_equipment("eq_gm_armor", 1)
	session.add_equipment("eq_plain_weapon", 1)
	_assert_true(bool(session.equip_from_inventory(0, "weapon", "eq_gm_weapon").get("ok", false)), "秘剣の刀を装備")
	_assert_true(m.get_unlocked_mastery_ids().has("m_eq_base"), "装備中は m_eq_base を習得状態")
	_assert_true(bool(session.level_up_member_mastery(0, "m_eq_base").get("ok", false)), "装備中の極意へCP割振(3CP)")
	_assert_true(m.get_unlocked_mastery_ids().has("m_eq_sub"), "派生極意 m_eq_sub が解放")
	_assert_true(bool(session.level_up_member_mastery(0, "m_eq_sub").get("ok", false)), "派生極意へCP割振(2CP)")
	_assert_eq(m.get_used_mastery_cp(), 5, "極意消費CP = 3 + 2 = 5")
	_assert_true(bool(session.equip_member_skill_slot(0, "sk_eq_m").get("ok", false)), "装備極意技をスロットセット(2CP)")
	_assert_true(bool(session.equip_member_skill_slot(0, "sk_eq_sub").get("ok", false)), "派生極意技をスロットセット(2CP)")
	_assert_eq(m.get_remaining_cp(), 4, "残りCP = 13 - 5 - 4 = 4")

	# 4) 別装備でも同じ極意を習得している場合は、片方を外しても維持される
	_assert_true(bool(session.equip_from_inventory(0, "armor", "eq_gm_armor").get("ok", false)), "秘剣の護符も装備")
	_assert_true(bool(session.unequip_to_inventory(0, "weapon").get("ok", false)), "刀を外しても護符が同極意を保持")
	_assert_true(m.get_unlocked_mastery_ids().has("m_eq_base"), "別装備があるため m_eq_base 習得維持")
	_assert_eq(m.get_mastery_level("m_eq_base"), 1, "m_eq_base Lv1維持")
	_assert_eq(m.get_mastery_level("m_eq_sub"), 1, "派生 m_eq_sub Lv1維持")
	_assert_true(m.has_skill_in_slot("sk_eq_m") and m.has_skill_in_slot("sk_eq_sub"), "スロットも維持")

	# 5) 最後の付与装備（護符）を外すと、未習得化＋派生極意も含めてCP返還＋スキル忘却・スロット自動解除
	var uneq_res := session.unequip_to_inventory(0, "armor")
	_assert_true(bool(uneq_res.get("ok", false)), "護符を解除")
	_assert_true(not m.get_unlocked_mastery_ids().has("m_eq_base"), "単独要因の解除で m_eq_base が未習得へ戻る")
	_assert_true(not m.get_unlocked_mastery_ids().has("m_eq_sub"), "依存派生極意 m_eq_sub も未習得へ戻る")
	_assert_eq(m.get_mastery_level("m_eq_base"), 0, "m_eq_base Lv0へリセット")
	_assert_eq(m.get_mastery_level("m_eq_sub"), 0, "m_eq_sub Lv0へリセット")
	_assert_eq(m.get_used_mastery_cp(), 0, "割り振りCPが全額返還される")
	_assert_true(not m.has_skill_in_slot("sk_eq_m") and not m.has_skill_in_slot("sk_eq_sub"), "忘却したスキルがスロットから自動解除")
	_assert_eq(m.get_remaining_cp(), 13, "残りCPが初期値13へ戻る")

	# 6) 装備上書き（equip_from_inventory）でも同様に整合性が保たれる
	session.equip_from_inventory(0, "weapon", "eq_gm_weapon")
	session.level_up_member_mastery(0, "m_eq_base")
	session.equip_member_skill_slot(0, "sk_eq_m")
	_assert_true(bool(session.equip_from_inventory(0, "weapon", "eq_plain_weapon").get("ok", false)), "鉄の剣で上書き装備")
	_assert_true(not m.get_unlocked_mastery_ids().has("m_eq_base"), "上書きで外れた極意が未習得化")
	_assert_eq(m.get_used_mastery_cp(), 0, "上書き解除時もCP返還")
	_assert_true(not m.has_skill_in_slot("sk_eq_m"), "上書き解除時もスロット自動解除")

	# 7) 味方習得極意強化でも持っている場合は装備解除後も維持される
	var hero := session.battler_db.get_battler_by_id("hero_test")
	var bm2 := BattlerMasteryLearnEntry.new()
	bm2.mastery_id = "m_eq_base"
	bm2.learn_level = 1
	var bml := hero.learnable_masteries.duplicate()
	bml.append(bm2)
	hero.learnable_masteries = bml
	session.equip_from_inventory(0, "weapon", "eq_gm_weapon")
	session.level_up_member_mastery(0, "m_eq_base")
	session.unequip_to_inventory(0, "weapon")
	_assert_true(m.get_unlocked_mastery_ids().has("m_eq_base") and m.get_mastery_level("m_eq_base") == 1, "味方習得と重複している場合は解除後も維持")

	# 8) 錬成装備でも granted_mastery_ids が引き継がれる
	var f_inst := ForgedEquipmentInstance.new()
	f_inst.instance_id = "fg_gm_1"
	f_inst.base_equipment_id = "eq_forged_gm"
	f_inst.equip_level = 1
	var built_fg := session.build_forged_equipment_data(f_inst)
	_assert_true(built_fg != null and Array(built_fg.granted_mastery_ids) == ["m_eq_base"], "錬成装備にも granted_mastery_ids が引き継がれる")


func _test_save_load_and_legacy_compat() -> void:
	print("--- 6. セーブ・ロードと既存セーブ互換 ---")
	var session := _create_fixture()
	session.level_up_member_mastery(0, "m_sword")
	session.equip_member_skill_slot(0, "sk_p_atk")
	var slot := 98
	_assert_true(bool(session.save_to_slot(slot, { "map_id": "m", "map_name": "n" }).get("ok", false)), "セーブ成功")

	var loaded := _create_fixture()
	_assert_true(bool(loaded.load_from_slot(slot).get("ok", false)), "ロード成功")
	var lm := loaded.party[0]
	_assert_eq(lm.get_mastery_level("m_sword"), 1, "極意レベル復元")
	_assert_true(lm.has_skill_in_slot("sk_p_atk"), "スキルスロット復元")

	# 新規フィールド削除で既存互換テスト
	var path := session.get_save_slot_path(slot)
	var rf := FileAccess.open(path, FileAccess.READ)
	var raw: Dictionary = JSON.parse_string(rf.get_as_text())
	rf.close()
	for p in raw.get("party", []):
		if typeof(p) == TYPE_DICTIONARY:
			(p as Dictionary).erase("mastery_levels")
			(p as Dictionary).erase("equipped_skill_slot_ids")
	var wf := FileAccess.open(path, FileAccess.WRITE)
	wf.store_string(JSON.stringify(raw, "\t"))
	wf.close()

	var legacy := _create_fixture()
	_assert_true(bool(legacy.load_from_slot(slot).get("ok", false)), "既存互換ロード成功")
	_assert_eq(legacy.party[0].get_used_mastery_cp(), 0, "欠損時は極意消費CP=0")
	_assert_eq(legacy.party[0].get_used_skill_slot_count(), 0, "欠損時はスキルスロット0")
	DirAccess.remove_absolute(path)


func _test_menu_ui_visibility_and_sections() -> void:
	print("--- 7. メニュー画面（表示条件・スキル設定・極意強化） ---")
	var menu := MapMenuScene.new()
	root.add_child(menu)
	await process_frame

	var session := _create_fixture()
	menu.open_menu(session, { "map_name": "テスト" })
	await process_frame
	var sk_btn := menu.find_child("MenuSkillSlotButton", true, false) as Button
	var m_btn := menu.find_child("MenuMasteryButton", true, false) as Button
	_assert_true(sk_btn != null and m_btn != null, "サイドバーに「スキル設定」「極意強化」ボタン存在")

	# フラグOFF時は非表示
	session.system_db.use_skill_slots = false
	session.system_db.show_menu_mastery_command = false
	menu._refresh_sidebar()
	_assert_true(not sk_btn.visible and not m_btn.visible, "フラグOFF時は両コマンド非表示")

	# フラグON時は表示され、各セクション構築可能
	session.system_db.use_skill_slots = true
	session.system_db.show_menu_mastery_command = true
	menu._refresh_sidebar()

	# サイドバー「次へ」「前へ」実行後にフォーカスが失われないこと
	var next_btn := menu.find_child("SidebarNextPageButton", true, false) as Button
	var prev_btn := menu.find_child("SidebarPrevPageButton", true, false) as Button
	if next_btn != null and not next_btn.disabled:
		next_btn.grab_focus()
		menu._change_sidebar_page(1)
		await process_frame
		var fo_next := menu.get_viewport().gui_get_focus_owner()
		_assert_true(fo_next != null and fo_next.visible and not (fo_next is BaseButton and (fo_next as BaseButton).disabled), "サイドバー「次へ」後に有効なフォーカスを維持")
	if prev_btn != null and not prev_btn.disabled:
		prev_btn.grab_focus()
		menu._change_sidebar_page(-1)
		await process_frame
		var fo_prev := menu.get_viewport().gui_get_focus_owner()
		_assert_true(fo_prev != null and fo_prev.visible and not (fo_prev is BaseButton and (fo_prev as BaseButton).disabled), "サイドバー「前へ」後に有効なフォーカスを維持")

	# スキルスロット画面でキャラ選択確定後にスキル操作ボタンへフォーカスが移ること
	menu._switch_section(MapMenuScene.Section.SKILL_SLOT)
	await process_frame
	menu._focus_after_member_selected()
	await process_frame
	var fo_sk := menu.get_viewport().gui_get_focus_owner()
	_assert_true(fo_sk != null and menu._skill_slot_action_buttons.has(fo_sk), "スキルスロット画面でキャラ確定後にスキルボタンへフォーカス遷移")

	# 極意強化画面でキャラ選択確定後に極意操作ボタンへフォーカスが移ること
	menu._switch_section(MapMenuScene.Section.MASTERY)
	await process_frame
	var reset_btn := menu.find_child("MasteryResetAllButton", true, false) as Button
	_assert_true(reset_btn != null, "極意強化画面に「一括リセット」ボタン表示")
	menu._focus_after_member_selected()
	await process_frame
	var fo_ms := menu.get_viewport().gui_get_focus_owner()
	_assert_true(fo_ms != null and menu._mastery_action_buttons.has(fo_ms), "極意強化画面でキャラ確定後に極意ボタンへフォーカス遷移")

	menu.queue_free()
	await process_frame

	# DBエディタの極意強化タブで「+ 習得スキル段階を追加」相当の再構築がエラーなく動作すること
	var db_scene := load("res://editor/scenes/database_editor_scene.tscn") as PackedScene
	if db_scene != null:
		var db_ed := db_scene.instantiate()
		root.add_child(db_ed)
		await process_frame
		db_ed.call("_on_add_mastery")
		var mdb_obj: MasteryDatabase = db_ed.get("_mastery_db")
		if mdb_obj != null and not mdb_obj.masteries.is_empty():
			var m0 := mdb_obj.masteries[mdb_obj.masteries.size() - 1] as MasteryData
			var sl := MasterySkillLearnEntry.new()
			sl.required_points = 3
			m0.skill_learns = [sl]
			db_ed.call("_rebuild_mastery_detail")
			await process_frame
			_assert_eq(m0.skill_learns.size(), 1, "DBエディタ極意強化の習得スキル段階追加＆再構築がエラーなく完了")
		# DBエディタの装備詳細に「装備時極意強化習得」チェックボックス一覧が表示され、ON/OFFできること
		db_ed.call("_on_add_equipment")
		await process_frame
		var gm_grid := db_ed.find_child("EquipmentGrantedMasteriesGrid", true, false) as GridContainer
		var old_mb_panel := db_ed.find_child("EquipmentMasteryBonusesPanel", true, false)
		_assert_true(gm_grid != null, "装備DB詳細に EquipmentGrantedMasteriesGrid が存在")
		_assert_true(old_mb_panel == null, "旧 EquipmentMasteryBonusesPanel は存在しない")
		if gm_grid != null and gm_grid.get_child_count() > 0:
			var cb := gm_grid.get_child(0) as CheckBox
			_assert_true(cb != null, "極意強化のチェックボックスが生成されている")
			if cb != null:
				var edb_obj: EquipmentDatabase = db_ed.get("_equipment_db")
				if edb_obj != null and not edb_obj.equipments.is_empty():
					var eq_last := edb_obj.equipments[edb_obj.equipments.size() - 1] as EquipmentData
					cb.button_pressed = true
					await process_frame
					_assert_eq(eq_last.granted_mastery_ids.size(), 1, "チェックONで granted_mastery_ids に追加される")
					cb.button_pressed = false
					await process_frame
					_assert_eq(eq_last.granted_mastery_ids.size(), 0, "チェックOFFで granted_mastery_ids から削除される")
		db_ed.queue_free()
		await process_frame
