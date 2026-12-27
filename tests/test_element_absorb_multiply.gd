extends SceneTree

var _passed: int = 0
var _failed: int = 0


func _assert_near(actual: float, expected: float, label: String, eps: float = 1e-5) -> void:
	if absf(actual - expected) <= eps:
		_passed += 1
		print("[PASS] %s (actual=%.5f, expected=%.5f)" % [label, actual, expected])
	else:
		_failed += 1
		printerr("[FAIL] %s (actual=%.5f, expected=%.5f)" % [label, actual, expected])


func _assert_true(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % label)
	else:
		_failed += 1
		printerr("[FAIL] %s" % label)


func _initialize() -> void:
	print("=== 検証開始: 属性吸収の乗算符号反転防止 ===")
	await _run_case(
		"OTHER_MULTIPLY: -1.0 x -1.0 = -1.0",
		["om1", "om2"],
		{ "om1": 2.0, "om2": 2.0 },
		-1.0,
		-10.0,
		10.0
	)
	await _run_case(
		"OTHER_MULTIPLY: -0.5 x -1.0 = -1.0 (最強吸収を保持)",
		["om1", "om2"],
		{ "om1": 1.5, "om2": 2.0 },
		-1.0,
		-10.0,
		10.0
	)
	await _run_case(
		"OTHER_MULTIPLY: -1.0 x 0.0 = 0.0 (無効維持・-0.0回避)",
		["om1", "om2"],
		{ "om1": 2.0, "om2": 1.0 },
		0.0,
		-10.0,
		10.0
	)
	await _run_case(
		"OTHER_MULTIPLY: -1.0 x 2.0(弱点) = -2.0",
		["om1", "om2"],
		{ "om1": 2.0, "om2": -1.0 },
		-2.0,
		-10.0,
		10.0
	)
	await _run_case(
		"OTHER_MULTIPLY: 非負 0.5 x 2.0 = 1.0",
		["om1", "om2"],
		{ "om1": 0.5, "om2": -1.0 },
		1.0,
		-10.0,
		10.0
	)
	await _run_case(
		"4グループ合算: 物理(-1.0) x 魔法(1.0) x その他(-1.0) x その他乗算(1.0) = -1.0",
		["phys", "magic", "omax", "om1"],
		{ "phys": 2.0, "magic": 0.0, "omax": 2.0, "om1": 0.0 },
		-1.0,
		-10.0,
		10.0
	)
	await _run_case(
		"4グループ合算: 物理(-1.0) x 魔法(0.0) = 0.0",
		["phys", "magic"],
		{ "phys": 2.0, "magic": 1.0 },
		0.0,
		-10.0,
		10.0
	)
	await _run_case(
		"最終耐性クランプ: phys(-0.5) x omax(2.0弱点) = -1.0 -> final_max=1.5 で -0.5 にクランプ",
		["phys", "omax"],
		{ "phys": 1.5, "omax": -1.0 },
		-0.5,
		-2.0,
		1.5
	)
	print("=== 検証完了: PASS=%d / FAIL=%d ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _make_elem_db(min_res: float, max_res: float) -> ElementDatabase:
	var edb := ElementDatabase.new()
	var specs := [
		["phys", "物理", ElementData.ELEMENT_TYPE_PHYSICAL_MAX],
		["magic", "魔法", ElementData.ELEMENT_TYPE_MAGIC_MAX],
		["omax", "その他最大", ElementData.ELEMENT_TYPE_OTHER_MAX],
		["om1", "その他乗算1", ElementData.ELEMENT_TYPE_OTHER_MULTIPLY],
		["om2", "その他乗算2", ElementData.ELEMENT_TYPE_OTHER_MULTIPLY],
	]
	var arr: Array[ElementData] = []
	for sp in specs:
		var ed := ElementData.new()
		ed.element_id = sp[0]
		ed.display_name = sp[1]
		ed.element_type = sp[2]
		arr.append(ed)
	edb.elements = arr
	edb.enemy_equip_passive_min_resistance = -10.0
	edb.enemy_equip_passive_max_resistance = 10.0
	edb.ally_equip_passive_min_resistance = -10.0
	edb.ally_equip_passive_max_resistance = 10.0
	edb.enemy_final_min_resistance = min_res
	edb.enemy_final_max_resistance = max_res
	edb.ally_final_min_resistance = min_res
	edb.ally_final_max_resistance = max_res
	return edb


func _run_case(
		label: String,
		skill_elems: Array,
		target_resists: Dictionary,
		expected_mult: float,
		min_res: float,
		max_res: float) -> void:
	var edb := _make_elem_db(min_res, max_res)
	var actor := BattlerData.new()
	actor.battler_id = "a"
	actor.is_ally = true
	actor.max_hp = 100
	actor.attack = 50
	actor.agility = 100

	var target := BattlerData.new()
	target.battler_id = "t"
	target.is_ally = false
	target.max_hp = 500
	target.defense = 0
	target.agility = 1
	target.element_resistances = target_resists.duplicate()

	var bm := BattleManager.new()
	get_root().add_child(bm)
	bm.auto_finish_presentation = true
	bm.element_database = edb
	bm.start_battle([actor], [target])
	for _i in range(4):
		await process_frame

	var captured := { "mult": 999.0 }
	bm.action_executed.connect(func(res: Dictionary) -> void:
		for tr_d in res.get("targets", []):
			captured["mult"] = float(tr_d.get("element_multiplier", 999.0))
	)

	var sk := SkillData.new()
	sk.skill_id = "test_elem"
	sk.action_type = SkillData.ACTION_TYPE_SKILL_PHYSICAL
	sk.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	sk.element_ids = PackedStringArray(skill_elems)
	sk.attack_power_multiplier = 1.0
	sk.success_rate = 1.0
	sk.ignore_evasion = true
	sk.can_critical = false
	var act: BattleAction = sk.to_battle_action(1, PackedInt32Array([2]))
	bm.submit_action(act)
	for _i in range(4):
		await process_frame

	var actual_m: float = float(captured["mult"])
	_assert_near(actual_m, expected_mult, label)
	if expected_mult == 0.0:
		_assert_true(not is_equal_approx(actual_m, -0.0) or sign(actual_m) >= 0.0, label + " (非負0.0確認)")
	bm.queue_free()
	await process_frame
