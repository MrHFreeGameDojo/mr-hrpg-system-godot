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

func _assert_near(actual: float, expected: float, label: String, eps: float = 1e-6) -> void:
	if absf(actual - expected) <= eps:
		_passed += 1
		print("[PASS] %s (actual=%.6f, expected=%.6f)" % [label, actual, expected])
	else:
		_failed += 1
		printerr("[FAIL] %s (actual=%.6f, expected=%.6f)" % [label, actual, expected])

func _assert_eq_int(actual: int, expected: int, label: String) -> void:
	if actual == expected:
		_passed += 1
		print("[PASS] %s (actual=%d, expected=%d)" % [label, actual, expected])
	else:
		_failed += 1
		printerr("[FAIL] %s (actual=%d, expected=%d)" % [label, actual, expected])

func _initialize() -> void:
	print("=== 消費HP減少率 (hp_cost_reduction_rate) テスト開始 ===")
	_test_data_properties()
	_test_battler_state_hp_cost_reduction()
	_test_tag_filtering_and_ignore_flag()
	await _test_battle_execution_hp_consumption()
	await _test_editor_ui_fields()
	print("=== 結果: PASS=%d / FAIL=%d ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)

func _test_data_properties() -> void:
	print("--- 1. BattlerData / StatModifierProfile / SkillData プロパティテスト ---")
	var b := BattlerData.new()
	_assert_near(b.hp_cost_reduction_rate, 0.0, "BattlerData 初期 hp_cost_reduction_rate = 0.0")
	b.hp_cost_reduction_rate = 0.25
	_assert_near(b.hp_cost_reduction_rate, 0.25, "BattlerData hp_cost_reduction_rate 設定 = 0.25")
	b.hp_cost_reduction_rate = 1.5
	_assert_near(b.hp_cost_reduction_rate, 1.0, "BattlerData hp_cost_reduction_rate 上限クランプ = 1.0")
	b.hp_cost_reduction_rate = -0.5
	_assert_near(b.hp_cost_reduction_rate, 0.0, "BattlerData hp_cost_reduction_rate 下限クランプ = 0.0")

	var p := StatModifierProfile.new()
	_assert_near(p.hp_cost_reduction_rate, 0.0, "StatModifierProfile 初期 hp_cost_reduction_rate = 0.0")
	p.hp_cost_reduction_rate = -0.3
	_assert_near(p.hp_cost_reduction_rate, -0.3, "StatModifierProfile 負値設定 (消費増) = -0.3")

	var sk := SkillData.new()
	_assert_true(not sk.ignore_hp_cost_rate, "SkillData 初期 ignore_hp_cost_rate = false")
	sk.ignore_hp_cost_rate = true
	_assert_true(sk.ignore_hp_cost_rate, "SkillData ignore_hp_cost_rate 設定 = true")

func _test_battler_state_hp_cost_reduction() -> void:
	print("--- 2. BattlerState 合算・消費HP算出テスト ---")
	var b := BattlerData.new()
	b.battler_id = "blood_knight"
	b.display_name = "BloodKnight"
	b.is_ally = true
	b.max_hp = 1000
	b.hp_cost_reduction_rate = 0.20

	var bs := BattlerState.new()
	bs.initialize_from_data(b, 1, 0)

	# 状態異常: 消費HP 30%減少
	var prof_status := StatModifierProfile.new()
	prof_status.hp_cost_reduction_rate = 0.30
	var st := StatusEffectData.new()
	st.status_id = "blood_saving"
	st.display_name = "血の節約"
	st.stat_changes = prof_status
	bs.add_or_refresh_status_effect(st, 3)

	_assert_near(bs.get_effective_hp_cost_reduction_rate(), 0.50, "バトラーDB(0.20) + 状態異常(0.30) = 0.50")

	var sk := SkillData.new()
	sk.skill_id = "blood_slash"
	sk.hp_cost = 100
	_assert_eq_int(bs.get_effective_skill_hp_cost(sk), 50, "固定消費HP 100 -> 50%減で 50")

	# 割合消費HP (現在HP 1000 の 20% = 200 -> 50%減で 100)
	var sk_rate := SkillData.new()
	sk_rate.skill_id = "sacrificial_blow"
	sk_rate.hp_cost_current_rate = 0.20
	_assert_eq_int(bs.get_effective_skill_hp_cost(sk_rate), 100, "割合消費HP 200 -> 50%減で 100")

	# 最低消費量・最大消費量クランプ確認
	sk.hp_cost_min = 60
	_assert_eq_int(bs.get_effective_skill_hp_cost(sk), 60, "hp_cost_min=60 で下限クランプ")
	sk.hp_cost_min = 0
	sk.hp_cost_max = 40
	_assert_eq_int(bs.get_effective_skill_hp_cost(sk), 40, "hp_cost_max=40 で上限クランプ")

	# 負の補正（消費増加: 0.20 - 0.70 = -0.50 -> 消費 1.5倍）
	var prof_curse := StatModifierProfile.new()
	prof_curse.hp_cost_reduction_rate = -0.70
	var st_curse := StatusEffectData.new()
	st_curse.status_id = "hp_drain_curse"
	st_curse.stat_changes = prof_curse
	bs.remove_status_effect("blood_saving")
	bs.add_or_refresh_status_effect(st_curse, 3)
	_assert_near(bs.get_effective_hp_cost_reduction_rate(), -0.50, "消費増加デバフ合算 = -0.50")
	sk.hp_cost_max = 0
	_assert_eq_int(bs.get_effective_skill_hp_cost(sk), 150, "固定消費HP 100 -> -50%で 150")

func _test_tag_filtering_and_ignore_flag() -> void:
	print("--- 3. cost_reduction_tags 共用 & ignore_hp_cost_rate テスト ---")
	var b := BattlerData.new()
	b.battler_id = "tag_tester"
	b.is_ally = true
	b.max_hp = 500
	b.hp_cost_reduction_rate = 0.20
	b.cost_reduction_tags = PackedStringArray(["dark"])

	var bs := BattlerState.new()
	bs.initialize_from_data(b, 2, 0)

	# 装備（全スキル対象）でさらに 0.30 減少
	var prof_eq := StatModifierProfile.new()
	prof_eq.hp_cost_reduction_rate = 0.30
	bs.add_equipment_profile(prof_eq)

	var sk_dark := SkillData.new()
	sk_dark.hp_cost = 100
	sk_dark.cost_reduction_tags = PackedStringArray(["dark"])
	_assert_eq_int(bs.get_effective_skill_hp_cost(sk_dark), 50, "一致タグ ['dark']: 0.20+0.30=50%減 -> 50")

	var sk_holy := SkillData.new()
	sk_holy.hp_cost = 100
	sk_holy.cost_reduction_tags = PackedStringArray(["holy"])
	_assert_eq_int(bs.get_effective_skill_hp_cost(sk_holy), 70, "不一致タグ ['holy']: 全スキル対象 0.30 のみ適用 -> 70")

	sk_dark.ignore_hp_cost_rate = true
	_assert_eq_int(bs.get_effective_skill_hp_cost(sk_dark), 100, "ignore_hp_cost_rate=true 時は減少率を無視 -> 100")

func _test_battle_execution_hp_consumption() -> void:
	print("--- 4. BattleManager 実戦闘での消費HP減少率テスト ---")
	var actor := BattlerData.new()
	actor.battler_id = "hero_blood"
	actor.display_name = "HeroBlood"
	actor.is_ally = true
	actor.max_hp = 500
	actor.attack = 50
	actor.hit_rate = 1.0
	actor.hp_cost_reduction_rate = 0.40

	var sk := SkillData.new()
	sk.skill_id = "blood_strike"
	sk.display_name = "BloodStrike"
	sk.action_type = SkillData.ACTION_TYPE_SKILL_PHYSICAL
	sk.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	sk.hp_cost = 100
	sk.attack_power_multiplier = 1.0
	sk.success_rate = 1.0
	var learn := SkillLearnEntry.new()
	learn.skill_id = "blood_strike"
	actor.learnable_skills = [learn]

	var enemy := BattlerData.new()
	enemy.battler_id = "dummy"
	enemy.display_name = "Dummy"
	enemy.is_ally = false
	enemy.max_hp = 1000
	enemy.defense = 10
	enemy.evasion_rate = 0.0

	# 速度差により HeroBlood が先攻で WAIT_FOR_COMMAND になるようにする
	actor.agility = 999
	enemy.agility = 1

	var bm := BattleManager.new()
	var sdb := SkillDatabase.new()
	sdb.skills = [sk]
	bm.skill_database = sdb
	root.add_child(bm)
	bm.start_battle([actor], [enemy])

	var states: Array[BattlerState] = bm.get_all_battler_states()
	var hero_state: BattlerState = null
	var enemy_state: BattlerState = null
	for s in states:
		if s.get_display_name() == "HeroBlood":
			hero_state = s
		elif s.get_display_name() == "Dummy":
			enemy_state = s

	# 追加状態変化でさらに 0.20 減少 -> 合計 0.60 減少 -> 実消費 HP = 40
	var prof_save := StatModifierProfile.new()
	prof_save.hp_cost_reduction_rate = 0.20
	hero_state.add_equipment_profile(prof_save)

	for _i in range(10):
		if bm.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND:
			break
		await process_frame

	var action := sk.to_battle_action(hero_state.get_instance_id(), PackedInt32Array([enemy_state.get_instance_id()]))
	var before_hp: int = hero_state.get_current_hp()
	var submitted: bool = bm.submit_action(action)
	_assert_true(submitted, "BattleManager.submit_action 成功")
	await process_frame
	var after_hp: int = hero_state.get_current_hp()
	_assert_eq_int(before_hp - after_hp, 40, "戦闘中スキル消費HP 100 が合計60%減で 40 になる")
	bm.queue_free()
	await process_frame

func _test_editor_ui_fields() -> void:
	print("--- 5. エディタ UI スモークテスト ---")
	var prof_editor := StatModifierProfileEditor.new()
	root.add_child(prof_editor)
	var prof := StatModifierProfile.new()
	prof_editor.bind_profile(prof, null, null)
	await process_frame
	var found_label := _find_label_recursive(prof_editor, "消費HP減少率")
	_assert_true(found_label, "StatModifierProfileEditor に「消費HP減少率」UI が存在する")
	prof_editor.queue_free()
	await process_frame

func _find_label_recursive(node: Node, target_text: String) -> bool:
	if node is Label and (node as Label).text == target_text:
		return true
	for child in node.get_children():
		if _find_label_recursive(child, target_text):
			return true
	return false
