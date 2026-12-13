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
		print("[PASS] %s (actual='%s', expected='%s')" % [label, actual, expected])
	else:
		_failed += 1
		printerr("[FAIL] %s (actual='%s', expected='%s')" % [label, actual, expected])

func _assert_near(actual: float, expected: float, label: String, eps: float = 1e-5) -> void:
	if absf(actual - expected) <= eps:
		_passed += 1
		print("[PASS] %s (actual=%.5f, expected=%.5f)" % [label, actual, expected])
	else:
		_failed += 1
		printerr("[FAIL] %s (actual=%.5f, expected=%.5f)" % [label, actual, expected])

func _initialize() -> void:
	print("=== 仕様変更・機能追加(項目1〜7) 統合テスト開始 ===")
	_test_item2_battler_rates()
	_test_item3_troop_spawn_rate()
	await _test_item4_skill_decimal_tp_and_var_cost()
	await _test_item5_element_resist_power_separation()
	_test_item6_max_possession_count()
	await _test_item7_stat_modifier_extensions()
	await _test_item1_and_editor_ui()
	print("=== 結果: PASS=%d / FAIL=%d ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)

func _test_item2_battler_rates() -> void:
	print("--- 項目2: 与アイテム効果増加率 / TPチャージ増加率 ---")
	var b := BattlerData.new()
	_assert_near(b.item_effect_rate, 0.0, "BattlerData.item_effect_rate 既定値 = 0.0")
	_assert_near(b.tp_charge_rate, 0.0, "BattlerData.tp_charge_rate 既定値 = 0.0")

	b.item_effect_rate = 0.5
	b.tp_charge_rate = -1.0
	var st := BattlerState.new()
	st.initialize_from_data(b, 1, BattleManager.BATTLE_TEAM_PLAYER)
	_assert_near(st.get_effective_item_effect_rate(), 1.5, "与アイテム効果増加率 0.5 -> 1.5倍")
	_assert_near(st.get_effective_tp_charge_rate(), 0.0, "TPチャージ増加率 -1.0 -> 0.0倍")

	b.item_effect_rate = 1.0
	b.tp_charge_rate = 0.5
	st.initialize_from_data(b, 1, BattleManager.BATTLE_TEAM_PLAYER)
	_assert_near(st.get_effective_item_effect_rate(), 2.0, "与アイテム効果増加率 1.0 -> 2.0倍")
	_assert_near(st.get_effective_tp_charge_rate(), 1.5, "TPチャージ増加率 0.5 -> 1.5倍")

	# 負の範囲クランプ (-1.0)
	b.item_effect_rate = -2.0
	_assert_near(b.item_effect_rate, -1.0, "item_effect_rate 下限クランプ = -1.0")

func _test_item3_troop_spawn_rate() -> void:
	print("--- 項目3: 敵グループ 出現率 ---")
	var tr := EnemyTroopData.new()
	tr.enemy_ids = PackedStringArray(["enemy_a", "enemy_b", "enemy_c"])
	tr.max_enemy_count = 10
	_assert_near(tr.get_enemy_spawn_rate(0), 1.0, "未設定スロットの出現率既定 = 1.0")
	tr.set_enemy_spawn_rate(0, 1.0)
	tr.set_enemy_spawn_rate(1, 0.0)
	tr.set_enemy_spawn_rate(2, 0.2505)
	_assert_near(tr.get_enemy_spawn_rate(2), 0.2505, "出現率 0.2505 設定維持")

	for _k in range(10):
		var rolled: PackedStringArray = tr.roll_initial_spawn_enemy_ids()
		_assert_true(rolled.has("enemy_a"), "出現率1.0の enemy_a は出現")
		_assert_true(not rolled.has("enemy_b"), "出現率0.0の enemy_b は出現しない")

	# 全敵が0.0でも最低1体は出現保証
	tr.set_enemy_spawn_rate(0, 0.0)
	tr.set_enemy_spawn_rate(2, 0.0)
	var fallback: PackedStringArray = tr.roll_initial_spawn_enemy_ids()
	_assert_true(fallback.size() >= 1, "全出現率0.0でも最低1体出現保証")

func _test_item4_skill_decimal_tp_and_var_cost() -> void:
	print("--- 項目4: 消費TP小数点対応 & 消費変数 ---")
	var b := BattlerData.new()
	b.max_hp = 500
	b.max_mp = 100
	b.max_tp = 100
	b.initial_tp = 50
	var st := BattlerState.new()
	st.initialize_from_data(b, 1, BattleManager.BATTLE_TEAM_PLAYER)

	var sk := SkillData.new()
	sk.skill_id = "dec_tp_var"
	sk.display_name = "精密消費スキル"
	sk.action_type = BattleAction.ACTION_TYPE_SKILL_PHYSICAL
	sk.tp_cost = 12.5
	sk.tp_gain = 0.0
	sk.var_cost_key = "1"
	sk.var_cost = 5
	sk.var_cost_rate = 0.25
	sk.var_cost_min = 10
	sk.var_cost_max = 30

	_assert_near(st.get_effective_skill_tp_cost(sk), 12.5, "消費TP(固定値) 小数点 12.5")
	_assert_eq_int(st.get_effective_skill_var_cost(sk, 10), 10, "消費変数 minクランプ: 5 + 10*0.25 = 8 -> min=10")
	_assert_eq_int(st.get_effective_skill_var_cost(sk, 40), 15, "消費変数 通常計算: 5 + 40*0.25 = 15")
	_assert_eq_int(st.get_effective_skill_var_cost(sk, 200), 30, "消費変数 maxクランプ: 5 + 200*0.25 = 55 -> max=30")

	# BattleManager での変数チェック & 消費
	b.agility = 999
	var enemy := BattlerData.new()
	enemy.battler_id = "dummy"
	enemy.display_name = "Dummy"
	enemy.is_ally = false
	enemy.max_hp = 500
	enemy.agility = 1

	var bm := BattleManager.new()
	bm.auto_finish_presentation = true
	var sdb := SkillDatabase.new()
	sdb.skills = [sk]
	bm.skill_database = sdb
	root.add_child(bm)
	bm.set_party_resources(0, {}, true)
	bm.set_runtime_int_vars({"1": 10})
	bm.start_battle([b], [enemy])

	for _i in range(10):
		if bm.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND:
			break
		await process_frame

	var hero_st: BattlerState = null
	var enemy_st: BattlerState = null
	for s in bm.get_all_battler_states():
		if s.get_team() == BattleManager.BATTLE_TEAM_PLAYER:
			hero_st = s
		else:
			enemy_st = s

	bm.set_runtime_int_vars({"1": 9})
	_assert_true(not bm.can_battler_use_skill(hero_st.get_instance_id(), sk), "変数不足 (9 < min 10) で使用不可")

	bm.set_runtime_int_vars({"1": 40})
	_assert_true(bm.can_battler_use_skill(hero_st.get_instance_id(), sk), "変数十分 (40 >= 15) で使用可能")

	var item4_results: Array = []
	bm.action_executed.connect(func(res: Dictionary) -> void:
		item4_results.append(res)
	)
	var action := sk.to_battle_action(hero_st.get_instance_id(), PackedInt32Array([enemy_st.get_instance_id()]))
	var submitted: bool = bm.submit_action(action)
	_assert_true(submitted, "項目4 submit_action 成功")
	await process_frame
	_assert_eq_int(int(bm.get_runtime_int_vars().get("1", -1)), 25, "戦闘実行後に変数が 40 - 15 = 25 に減少")
	_assert_true(not item4_results.is_empty(), "項目4 action_executed 受信")
	_assert_near(float(item4_results[0].get("actor_tp_delta", 0.0)), -12.5, "action_executed.actor_tp_delta が -12.5")
	_assert_near(hero_st.get_current_tp(), 37.5, "行動後TPは 50 - 12.5 = 37.5")

	bm.queue_free()
	await process_frame

	# MapRuntimeSession 上の変数コスト判定＆消費テスト
	var session := MapRuntimeSession.new()
	session.party = [hero_st]
	hero_st.restore_runtime_state(1, 0, 500, 100, 50.0)
	session.set_int_var("1", 9)
	var chk_ng := session.can_pay_skill_costs_on_map(hero_st, sk)
	_assert_true(not bool(chk_ng.get("ok", true)), "マップ上で変数不足時は使用不可")
	session.set_int_var("1", 40)
	var chk_ok := session.can_pay_skill_costs_on_map(hero_st, sk)
	_assert_true(bool(chk_ok.get("ok", false)), "マップ上で変数十分時は使用可")
	_assert_eq_int(int(chk_ok.get("var_cost", 0)), 15, "マップ上での実効変数消費量 = 15")

func _test_item5_element_resist_power_separation() -> void:
	print("--- 項目5: 属性耐性と属性威力の計算分離 ---")
	var edb := ElementDatabase.new()
	var fire := ElementData.new()
	fire.element_id = "fire"
	fire.display_name = "炎"
	fire.element_type = ElementData.ELEMENT_TYPE_MAGIC_MAX
	edb.elements = [fire]

	var actor := BattlerData.new()
	actor.battler_id = "mage"
	actor.display_name = "Mage"
	actor.is_ally = true
	actor.magic_attack = 100
	actor.agility = 999
	actor.element_power_bonuses = {"fire": 1.0} # 属性威力 +100% (倍率 2.0)

	var target_neutral := BattlerData.new()
	target_neutral.battler_id = "t_neutral"
	target_neutral.display_name = "Neutral"
	target_neutral.is_ally = false
	target_neutral.max_hp = 5000
	target_neutral.magic_defense = 0
	target_neutral.agility = 1

	var target_res := BattlerData.new()
	target_res.battler_id = "t_res"
	target_res.display_name = "Resist"
	target_res.is_ally = false
	target_res.max_hp = 5000
	target_res.magic_defense = 0
	target_res.agility = 1
	target_res.element_resistances = {"fire": 0.2} # 属性耐性 +20% (耐性倍率 0.8)

	var sk := SkillData.new()
	sk.skill_id = "fire_bolt"
	sk.display_name = "ファイア"
	sk.action_type = BattleAction.ACTION_TYPE_SKILL_MAGIC
	sk.damage_type = BattleAction.DAMAGE_TYPE_MAGIC
	sk.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	sk.attack_power_multiplier = 1.0
	sk.defense_power_multiplier = 0.0
	sk.base_power = 0
	sk.hp_damage_variance = 0.0
	sk.can_critical = false
	sk.element_ids = PackedStringArray(["fire"])

	var bm := BattleManager.new()
	bm.auto_finish_presentation = true
	bm.element_database = edb
	var sdb := SkillDatabase.new()
	sdb.skills = [sk]
	bm.skill_database = sdb
	root.add_child(bm)
	bm.set_random_seed(12345)
	bm.start_battle([actor], [target_res])

	var captured_results: Array = []
	bm.action_executed.connect(func(res: Dictionary) -> void:
		captured_results.append(res)
	)

	var actor_st: BattlerState = null
	var target_st: BattlerState = null
	for s in bm.get_all_battler_states():
		if s.get_team() == BattleManager.BATTLE_TEAM_PLAYER:
			actor_st = s
		else:
			target_st = s

	for _i in range(5):
		if bm.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND:
			break
		await process_frame

	var action := sk.to_battle_action(actor_st.get_instance_id(), PackedInt32Array([target_st.get_instance_id()]))
	bm.submit_action(action)
	await process_frame

	_assert_true(not captured_results.is_empty(), "属性分離テスト action_executed 受信")
	var t_res_arr: Array = captured_results[0].get("targets", [])
	_assert_true(not t_res_arr.is_empty(), "ターゲット結果存在")
	var eff: Dictionary = t_res_arr[0]
	# UI用 element_multiplier は耐性のみ 0.8 (旧実装では 0.8 * 2.0 = 1.6 だった)
	_assert_near(float(eff.get("element_multiplier", 0.0)), 0.8, "UI用 element_multiplier は耐性倍率のみ(0.8)")
	# 基礎ダメージ = 100 * 2 * 1.0 = 200 -> 耐性0.8 × 威力2.0 = 320ダメージ
	_assert_eq_int(-int(eff.get("hp_delta", 0)), 320, "ダメージ計算は耐性(0.8)後に威力(2.0)を別枠乗算 (200 * 0.8 * 2.0 = 320)")

	bm.queue_free()

func _test_item6_max_possession_count() -> void:
	print("--- 項目6: 最大所持数 ---")
	var session := MapRuntimeSession.new()
	var sys_db := GameSystemDatabase.new()
	sys_db.max_possession_count = 15
	session.system_db = sys_db

	var sk_db := SkillDatabase.new()
	var item_default := SkillData.new()
	item_default.skill_id = "potion_def"
	item_default.display_name = "通常ポーション"
	item_default.action_type = BattleAction.ACTION_TYPE_ITEM
	item_default.max_possession_count = 0 # 0以下 -> システムDB(15)参照

	var item_custom := SkillData.new()
	item_custom.skill_id = "elixir_5"
	item_custom.display_name = "エリクサー"
	item_custom.action_type = BattleAction.ACTION_TYPE_ITEM
	item_custom.max_possession_count = 5
	sk_db.skills = [item_default, item_custom]
	session.skill_db = sk_db

	var eq_db := EquipmentDatabase.new()
	var eq_default := EquipmentData.new()
	eq_default.equipment_id = "sword_def"
	eq_default.display_name = "剣"
	eq_default.max_possession_count = 0

	var eq_custom := EquipmentData.new()
	eq_custom.equipment_id = "ring_2"
	eq_custom.display_name = "指輪"
	eq_custom.max_possession_count = 2
	eq_db.equipments = [eq_default, eq_custom]
	session.equipment_db = eq_db

	_assert_eq_int(session.get_max_item_count("potion_def"), 15, "アイテム max<=0 はシステムDB(15)参照")
	_assert_eq_int(session.get_max_item_count("elixir_5"), 5, "アイテム 個別最大所持数(5)")
	_assert_eq_int(session.get_max_equipment_count("sword_def"), 15, "装備 max<=0 はシステムDB(15)参照")
	_assert_eq_int(session.get_max_equipment_count("ring_2"), 2, "装備 個別最大所持数(2)")

	session.add_item("potion_def", 30)
	_assert_eq_int(session.get_item_count("potion_def"), 15, "add_item クランプ -> 15")
	session.add_equipment("ring_2", 10)
	_assert_eq_int(session.get_equipment_count("ring_2"), 2, "add_equipment クランプ -> 2")

	session.gold = 99999
	var buy_over := session.buy_goods("item", "elixir_5", 10, 6)
	_assert_true(not bool(buy_over.get("ok", true)), "最大所持数超過の購入を拒否")
	var buy_ok := session.buy_goods("item", "elixir_5", 10, 5)
	_assert_true(bool(buy_ok.get("ok", false)), "最大所持数以内の購入は成功")

func _test_item7_stat_modifier_extensions() -> void:
	print("--- 項目7: ステータス変化(TP自動回復・被弾時TP回復・100%超挙動・被弾時MP回復率) ---")
	var edb := ElementDatabase.new()
	var fire := ElementData.new()
	fire.element_id = "fire"
	fire.display_name = "炎"
	edb.elements = [fire]

	var prof_regen := StatModifierProfile.new()
	prof_regen.hp_regen_flat = -100 # 炎スリップダメージ (-100)
	prof_regen.hp_regen_element_id = "fire"
	prof_regen.hp_regen_absorb_mode = 0 # 0で止める
	prof_regen.tp_regen_flat = 5.5
	prof_regen.tp_regen_max_tp_rate = 0.1 # max_tp=100 -> 10.0 -> 合計 15.5

	var prof_absorb := StatModifierProfile.new()
	prof_absorb.mp_regen_flat = -40
	prof_absorb.mp_regen_element_id = "fire"
	prof_absorb.mp_regen_absorb_mode = 1 # 反転する

	var prof_on_hit := StatModifierProfile.new()
	prof_on_hit.on_hit_mp_damage_rate = 0.25
	prof_on_hit.on_hit_tp_flat = 4.5

	var actor := BattlerData.new()
	actor.battler_id = "attacker"
	actor.display_name = "Attacker"
	actor.is_ally = true
	actor.attack = 50
	actor.hit_rate = 1.0
	actor.agility = 1

	var defender := BattlerData.new()
	defender.battler_id = "defender"
	defender.display_name = "Defender"
	defender.is_ally = false
	defender.max_hp = 1000
	defender.max_mp = 200
	defender.max_tp = 100
	defender.initial_tp = 0
	defender.defense = 0
	defender.evasion_rate = 0.0
	defender.guard_rate = 0.0
	defender.agility = 999
	defender.element_resistances = {"fire": 1.5} # 耐性150% -> scale = -0.5

	var bm := BattleManager.new()
	bm.auto_finish_presentation = true
	bm.element_database = edb
	root.add_child(bm)
	bm.start_battle([actor], [defender])

	var atk_st: BattlerState = null
	var def_st: BattlerState = null
	for s in bm.get_all_battler_states():
		if s.get_team() == BattleManager.BATTLE_TEAM_PLAYER:
			atk_st = s
		else:
			def_st = s

	def_st.restore_runtime_state(1, 0, 800, 100, 0.0)
	def_st.add_equipment_profile(prof_regen)
	def_st.add_equipment_profile(prof_absorb)
	def_st.add_equipment_profile(prof_on_hit)

	# Defender 先攻: 待機実行 -> ターン終了時 regen が発火
	for _i in range(5):
		if bm.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND:
			break
		await process_frame

	var captured: Array = []
	bm.action_executed.connect(func(res: Dictionary) -> void:
		captured.append(res)
	)

	var wait_act := BattleAction.new()
	wait_act.action_type = BattleAction.ACTION_TYPE_WAIT
	wait_act.actor_id = def_st.get_instance_id()
	bm.submit_action(wait_act)
	await process_frame

	var regen_res: Dictionary = captured[0]
	_assert_eq_int(int(regen_res.get("actor_regen_hp_delta", -999)), 0, "HP自動ダメージ(-100) × 耐性150% + 0止めモード -> 0")
	_assert_eq_int(int(regen_res.get("actor_regen_mp_delta", 0)), 20, "MP自動ダメージ(-40) × 耐性150% + 反転モード -> +20回復")
	_assert_near(float(regen_res.get("actor_regen_tp_delta", 0.0)), 15.5, "TP自動回復 5.5 + 10.0 = 15.5")

	# 次に Attacker が Defender に物理攻撃 -> 被弾時MP回復率(0.25) & 被弾時TP回復(4.5)
	for _i in range(20):
		if bm.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND:
			break
		await process_frame

	var sk_hit := SkillData.new()
	sk_hit.skill_id = "hit_100"
	sk_hit.action_type = BattleAction.ACTION_TYPE_ATTACK
	sk_hit.damage_type = BattleAction.DAMAGE_TYPE_PHYSICAL
	sk_hit.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	sk_hit.success_rate = 1.0
	sk_hit.ignore_evasion = true
	sk_hit.ignore_guard = true
	sk_hit.attack_power_multiplier = 1.0 # 50*2 = 100ダメージ
	sk_hit.defense_power_multiplier = 0.0
	sk_hit.hp_damage_variance = 0.0
	sk_hit.can_critical = false
	var hit_act := sk_hit.to_battle_action(atk_st.get_instance_id(), PackedInt32Array([def_st.get_instance_id()]))
	var hit_sub: bool = bm.submit_action(hit_act)
	_assert_true(hit_sub, "項目7 被弾テスト submit_action 成功")
	await process_frame

	_assert_true(captured.size() >= 2, "項目7 2回目 action_executed 受信")
	var hit_res: Dictionary = captured[1]
	var hit_t: Dictionary = hit_res.get("targets", [])[0]
	_assert_eq_int(-int(hit_t.get("hp_delta", 0)), 100, "被弾HPダメージ = 100")
	_assert_eq_int(int(hit_t.get("on_hit_mp_delta", 0)), 25, "被弾時MP回復率 0.25 × 100 = 25回復")
	_assert_near(float(hit_t.get("on_hit_tp_delta", 0.0)), 4.5, "被弾時TP回復 = 4.5")

	bm.queue_free()

func _test_item1_and_editor_ui() -> void:
	print("--- 項目1 & 全UI検証: DatabaseEditor / StatModifierProfileEditor ---")
	var prof_ed := StatModifierProfileEditor.new()
	root.add_child(prof_ed)
	var p := StatModifierProfile.new()
	prof_ed.bind_profile(p, null, null)
	await process_frame
	_assert_true(_find_label_recursive(prof_ed, "TP自動回復（固定値）"), "StatModifierProfileEditor に TP自動回復 UI あり")
	_assert_true(_find_label_recursive(prof_ed, "被弾時TP回復（固定値）"), "StatModifierProfileEditor に 被弾時TP回復 UI あり")
	_assert_true(_find_label_recursive(prof_ed, "被弾時MP回復率（HPダメージ割合）"), "StatModifierProfileEditor に 被弾時MP回復率 UI あり")
	_assert_true(_find_label_recursive(prof_ed, "HP自動回復：属性耐性100%超時の挙動"), "StatModifierProfileEditor に 100%超挙動 UI あり")
	prof_ed.queue_free()

	var db_scene: PackedScene = load("res://editor/scenes/database_editor_scene.tscn")
	_assert_true(db_scene != null, "database_editor_scene.tscn ロード成功")
	var ed: Control = db_scene.instantiate() as Control
	root.add_child(ed)
	await process_frame

	# バトラーUI: 変更されたラベル・ステップ
	_assert_true(_find_label_recursive(ed, "与アイテム効果増加率"), "バトラーUI「与アイテム効果増加率」表示")
	_assert_true(_find_label_recursive(ed, "TPチャージ増加率"), "バトラーUI「TPチャージ増加率」表示")

	# 敵バトラーを選択して報酬係数 0.001 / 行動パターン条件 0.01 チェック
	var enemy_b_idx := -1
	for i in range(ed._battler_db.battlers.size()):
		if ed._battler_db.battlers[i] != null and not ed._battler_db.battlers[i].is_ally:
			enemy_b_idx = i
			break
	if enemy_b_idx >= 0:
		ed._selected_battler_idx = enemy_b_idx
		ed._rebuild_battler_detail()
		await process_frame
		var exp_a_spin := _find_spinbox_by_label(ed._battler_basic_box, "獲得EXP 成長係数A (×Lv²)")
		_assert_true(exp_a_spin != null and absf(exp_a_spin.step - 0.001) < 1e-7, "獲得EXP成長係数A step = 0.001")
		var gold_b_spin := _find_spinbox_by_label(ed._battler_basic_box, "獲得金額 成長係数B (×Lv)")
		_assert_true(gold_b_spin != null and absf(gold_b_spin.step - 0.001) < 1e-7, "獲得金額成長係数B step = 0.001")
		var cond_rate_spin := _find_spinbox_by_label(ed._battler_rates_box, "割合A:")
		if cond_rate_spin != null:
			_assert_true(absf(cond_rate_spin.step - 0.01) < 1e-7, "敵行動パターン HP/MP/TP割合条件 step = 0.01")

	# リスト上部ボタン「挿入」「上へ」「下へ」と操作検証（バトラーDBでテスト・保存はしない）
	var battler_tab: Node = ed.main_tabs.get_child(0)
	var insert_btn := _find_button_recursive(battler_tab, "挿入")
	var up_btn := _find_button_recursive(battler_tab, "上へ")
	var down_btn := _find_button_recursive(battler_tab, "下へ")
	_assert_true(insert_btn != null and up_btn != null and down_btn != null, "リスト上部に 挿入 / 上へ / 下へ ボタンが存在")

	var orig_count: int = ed._battler_db.battlers.size()
	if orig_count >= 2:
		var first_id: String = ed._battler_db.battlers[0].battler_id
		var second_id: String = ed._battler_db.battlers[1].battler_id
		ed._battler_list.select(0)
		ed._battler_list.item_selected.emit(0)
		await process_frame

		# 「下へ」で 0 <-> 1 入れ替え
		down_btn.pressed.emit()
		await process_frame
		_assert_eq_str(ed._battler_db.battlers[1].battler_id, first_id, "「下へ」でバトラー0が1へ移動")
		_assert_eq_str(ed._battler_db.battlers[0].battler_id, second_id, "「下へ」でバトラー1が0へ移動")

		# 「上へ」で元に戻す
		up_btn.pressed.emit()
		await process_frame
		_assert_eq_str(ed._battler_db.battlers[0].battler_id, first_id, "「上へ」でバトラーが元の位置0へ戻る")

		# 「挿入」で位置0へ新規割り込み
		insert_btn.pressed.emit()
		await process_frame
		_assert_eq_int(ed._battler_db.battlers.size(), orig_count + 1, "「挿入」で要素数+1")
		_assert_true(ed._battler_db.battlers[1].battler_id == first_id, "「挿入」により選択位置0に挿入され元0番目が1番目へシフト")

		# PopupMenu の コピー / 切り取り / 貼り付け 確認
		var popup: PopupMenu = _find_popup_menu(ed._battler_list)
		_assert_true(popup != null, "ItemList にコンテキストメニュー PopupMenu が存在する")
		_assert_eq_str(popup.get_item_text(0), "選択位置に挿入", "コンテキストメニュー項目0 = 選択位置に挿入")
		_assert_eq_str(popup.get_item_text(1), "コピー", "コンテキストメニュー項目1 = コピー")
		_assert_eq_str(popup.get_item_text(2), "切り取り", "コンテキストメニュー項目2 = 切り取り")
		_assert_eq_str(popup.get_item_text(3), "貼り付け", "コンテキストメニュー項目3 = 貼り付け")

		# 今挿入した要素(index 0)を切り取って index 1 の前に貼り付け
		var inserted_id: String = ed._battler_db.battlers[0].battler_id
		popup.id_pressed.emit(2) # 切り取り
		await process_frame
		_assert_eq_int(ed._battler_db.battlers.size(), orig_count, "切り取りで要素数が元の数に戻る")
		ed._battler_list.select(1)
		ed._battler_list.item_selected.emit(1)
		popup.id_pressed.emit(3) # 貼り付け (index 1 の位置に挿入)
		await process_frame
		_assert_eq_int(ed._battler_db.battlers.size(), orig_count + 1, "貼り付けで要素数+1")
		_assert_eq_str(ed._battler_db.battlers[1].battler_id, inserted_id, "切り取り後の初回貼り付けは元のIDを維持して挿入")

		# コピー -> 貼り付け
		popup.id_pressed.emit(1) # コピー
		popup.id_pressed.emit(3) # 貼り付け
		await process_frame
		_assert_eq_int(ed._battler_db.battlers.size(), orig_count + 2, "コピー後の貼り付けで要素数+1")
		_assert_true(ed._battler_db.battlers[1].battler_id != inserted_id, "コピー後の貼り付けでは一意IDが付与される")

	# スキルタブ確認（消費変数・小数TP・非アイテム時最大所持数非表示 -> アイテム時のみ表示）
	var non_item_idx := -1
	var item_idx := -1
	for i in range(ed._skill_db.skills.size()):
		var sk_i = ed._skill_db.skills[i]
		if sk_i != null:
			if sk_i.action_type == 7 and item_idx < 0:
				item_idx = i
			elif sk_i.action_type != 7 and sk_i.action_type != 8 and non_item_idx < 0:
				non_item_idx = i
	if non_item_idx >= 0:
		ed._selected_skill_idx = non_item_idx
		ed._rebuild_skill_detail()
		await process_frame
		_assert_true(_find_label_recursive(ed._skill_detail_box, "消費変数（参照元: 通常変数名DB）"), "スキルDBに「消費変数（参照元: 通常変数名DB）」UIあり")
		var tp_spin := _find_spinbox_by_label(ed._skill_detail_box, "消費TP（固定値）")
		_assert_true(tp_spin != null and is_equal_approx(tp_spin.step, 0.1), "消費TP（固定値）SpinBox step = 0.1")
		_assert_true(not _find_label_recursive(ed._skill_detail_box, "最大所持数（0以下=システムDB参照）"), "非アイテムスキルには最大所持数を表示しない")

		# 攻撃力倍率の変更が保存・再読み込みで元に戻らないことを検証
		var atk_spin := _find_spinbox_by_label(ed._skill_detail_box, "攻撃力倍率")
		_assert_true(atk_spin != null, "スキルDBに「攻撃力倍率」SpinBox あり")
		if atk_spin != null:
			atk_spin.value = 3.25
			await process_frame
			var tmp_path := "user://__tmp_skill_save_test.tres"
			var save_err := ResourceSaver.save(ed._skill_db, tmp_path)
			_assert_eq_int(save_err, OK, "攻撃力倍率変更後の一時保存に成功")
			var reloaded_db := ResourceLoader.load(tmp_path, "", ResourceLoader.CACHE_MODE_IGNORE) as SkillDatabase
			_assert_true(reloaded_db != null and reloaded_db.skills.size() > non_item_idx, "一時保存した SkillDatabase の再読み込みに成功")
			if reloaded_db != null and reloaded_db.skills.size() > non_item_idx:
				_assert_near(reloaded_db.skills[non_item_idx].attack_power_multiplier, 3.25, "再読み込み後も攻撃力倍率 3.25 が維持される")
			DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_path))
	if item_idx >= 0:
		ed._selected_skill_idx = item_idx
		ed._rebuild_skill_detail()
		await process_frame
		_assert_true(_find_label_recursive(ed._skill_detail_box, "最大所持数（0以下=システムDB参照）"), "アイテム種別スキルには最大所持数を表示する")

	# システムDB最大所持数
	_assert_true(_find_label_recursive(ed._system_detail_box, "最大所持数（アイテム・装備の既定上限）"), "システムDBに「最大所持数」UIあり")

	# 装備DB最大所持数
	_assert_true(_find_label_recursive(ed._equipment_basic_box, "最大所持数（0以下=システムDB参照）"), "装備DBに「最大所持数」UIあり")

	# 敵グループ出現率 SpinBox step=0.0001
	var spawn_spin := _find_spinbox_by_label(ed._troop_detail_box, "出現率:")
	_assert_true(spawn_spin != null and absf(spawn_spin.step - 0.0001) < 1e-7, "敵グループ 出現率 SpinBox step = 0.0001")

	# タイルセットDBの挿入・上へ・下へ・PopupMenu
	var ts_panel: Node = ed._tileset_editor_panel
	_assert_true(_find_button_recursive(ts_panel, "挿入") != null, "タイルセットDBに 挿入 ボタンあり")
	_assert_true(_find_button_recursive(ts_panel, "上へ") != null, "タイルセットDBに 上へ ボタンあり")
	_assert_true(_find_button_recursive(ts_panel, "下へ") != null, "タイルセットDBに 下へ ボタンあり")
	_assert_true(_find_popup_menu(ts_panel._tileset_list) != null, "タイルセットDBに PopupMenu あり")

	ed.queue_free()

func _find_label_recursive(node: Node, target_text: String) -> bool:
	if node == null:
		return false
	if node is Label and (node as Label).text == target_text:
		return true
	for child in node.get_children():
		if _find_label_recursive(child, target_text):
			return true
	return false

func _find_button_recursive(node: Node, target_text: String) -> Button:
	if node == null:
		return null
	if node is Button and (node as Button).text == target_text:
		return node as Button
	for child in node.get_children():
		var res := _find_button_recursive(child, target_text)
		if res != null:
			return res
	return null

func _find_popup_menu(node: Node) -> PopupMenu:
	if node == null:
		return null
	for child in node.get_children():
		if child is PopupMenu:
			return child as PopupMenu
	return null

func _find_spinbox_by_label(node: Node, label_text: String) -> SpinBox:
	if node == null:
		return null
	if node is HBoxContainer:
		var has_lbl := false
		var found_spin: SpinBox = null
		for c in node.get_children():
			if c is Label and (c as Label).text == label_text:
				has_lbl = true
			elif c is SpinBox:
				found_spin = c as SpinBox
		if has_lbl and found_spin != null:
			return found_spin
	for child in node.get_children():
		var res := _find_spinbox_by_label(child, label_text)
		if res != null:
			return res
	return null
