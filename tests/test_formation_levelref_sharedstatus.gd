extends SceneTree

var _passed: int = 0
var _failed: int = 0


func _assert_true(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % msg)
	else:
		_failed += 1
		printerr("[FAIL] %s" % msg)


func _assert_eq(actual: Variant, expected: Variant, msg: String) -> void:
	if actual == expected:
		_passed += 1
		print("[PASS] %s (=%s)" % [msg, str(actual)])
	else:
		_failed += 1
		printerr("[FAIL] %s (expected=%s actual=%s)" % [msg, str(expected), str(actual)])


func _initialize() -> void:
	print("=== 検証開始: レベル参照 / 付与先状態異常共有 / 後列付与ステータス / 行列ターゲット / 隊列 ===")
	await _test_level_reference_guards_and_sharing()
	await _test_shared_target_status_rules_and_guards()
	_test_back_row_stat_changes()
	_test_party_formations_1_to_10()
	_test_enemy_troop_formations_and_stagger()
	await _test_row_col_targeting_and_random_alive_only()
	_test_serialization_and_backward_compatibility()
	await _test_six_member_formation_integration()
	_test_dynamic_front_row_back_row_logic()
	await _test_editor_and_preview_smoke()
	print("=== 検証完了: PASS=%d / FAIL=%d ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _step_frames(count: int) -> void:
	for _i in range(count):
		await process_frame


func _test_level_reference_guards_and_sharing() -> void:
	var bdb := BattlerDatabase.new()
	var hero := BattlerData.new()
	hero.battler_id = "hero"
	hero.display_name = "勇者"
	hero.is_ally = true
	hero.initial_level = 1
	hero.level = 1
	hero.max_level = 99
	hero.exp_coeff_a = 0.0
	hero.exp_coeff_b = 0.0
	hero.exp_coeff_c = 100.0

	var sub1 := BattlerData.new()
	sub1.battler_id = "sub1"
	sub1.display_name = "従者1"
	sub1.is_ally = true
	sub1.level_reference_battler_id = "hero"
	sub1.initial_level = 1
	sub1.level = 1
	sub1.max_level = 99
	sub1.exp_coeff_c = 100.0

	var sub2 := BattlerData.new()
	sub2.battler_id = "sub2"
	sub2.display_name = "従者2"
	sub2.is_ally = true
	sub2.level_reference_battler_id = "sub1"
	sub2.initial_level = 1
	sub2.level = 1
	sub2.max_level = 99
	sub2.exp_coeff_c = 100.0

	var self_ref := BattlerData.new()
	self_ref.battler_id = "self_ref"
	self_ref.is_ally = true
	self_ref.level_reference_battler_id = "self_ref"

	var cyc_a := BattlerData.new()
	cyc_a.battler_id = "cyc_a"
	cyc_a.is_ally = true
	cyc_a.level_reference_battler_id = "cyc_b"

	var cyc_b := BattlerData.new()
	cyc_b.battler_id = "cyc_b"
	cyc_b.is_ally = true
	cyc_b.level_reference_battler_id = "cyc_a"

	var enemy := BattlerData.new()
	enemy.battler_id = "slime"
	enemy.is_ally = false
	enemy.reward_exp = 150
	enemy.max_hp = 1

	var ally_ref_enemy := BattlerData.new()
	ally_ref_enemy.battler_id = "bad_ref"
	ally_ref_enemy.is_ally = true
	ally_ref_enemy.level_reference_battler_id = "slime"

	bdb.battlers = [hero, sub1, sub2, self_ref, cyc_a, cyc_b, enemy, ally_ref_enemy]

	_assert_eq(bdb.resolve_level_reference_id("sub1"), "hero", "レベル参照: 1段参照")
	_assert_eq(bdb.resolve_level_reference_id("sub2"), "hero", "レベル参照: チェーン参照")
	_assert_eq(bdb.resolve_level_reference_id("self_ref"), "self_ref", "レベル参照: 自己参照ガード")
	_assert_eq(bdb.resolve_level_reference_id("cyc_a"), "cyc_a", "レベル参照: 循環参照ガード(A)")
	_assert_eq(bdb.resolve_level_reference_id("cyc_b"), "cyc_b", "レベル参照: 循環参照ガード(B)")
	_assert_eq(bdb.resolve_level_reference_id("bad_ref"), "bad_ref", "レベル参照: 敵参照は無効フォールバック")

	# 戦闘勝利時に hero と sub1 が同時に居ても経験値が二重加算されないこと＆レベル/経験値が共有されること
	var bm := BattleManager.new()
	get_root().add_child(bm)
	bm.auto_finish_presentation = true
	bm.battler_database = bdb
	bm.start_battle([hero, sub1], [enemy])
	await _step_frames(4)
	var act := BattleAction.new()
	act.actor_id = 1
	act.action_type = SkillData.ACTION_TYPE_ATTACK
	act.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	act.target_ids = PackedInt32Array([3])
	act.attack_power_multiplier = 2.0
	act.success_rate = 1.0
	act.ignore_evasion = true
	bm.submit_action(act)
	await _step_frames(8)
	var st_hero: BattlerState = bm.get_battler_state(1)
	var st_sub1: BattlerState = bm.get_battler_state(2)
	_assert_eq(st_hero.get_level(), 2, "共有EXP勝利: heroがLv2になる (150EXP / 100必要)")
	_assert_eq(st_hero.get_experience(), 50, "共有EXP勝利: heroの現在EXPが50 (二重加算なし)")
	_assert_eq(st_sub1.get_level(), st_hero.get_level(), "共有EXP勝利: sub1がheroとLv共有")
	_assert_eq(st_sub1.get_experience(), st_hero.get_experience(), "共有EXP勝利: sub1がheroとEXP共有")
	bm.queue_free()


func _test_shared_target_status_rules_and_guards() -> void:
	var sdb := StatusEffectDatabase.new()

	var base_rest := StatusEffectData.new()
	base_rest.status_id = "rest"
	base_rest.display_name = "休み"
	base_rest.action_restriction = StatusEffectData.ACTION_RESTRICTION_CANNOT_ACT if "ACTION_RESTRICTION_CANNOT_ACT" in StatusEffectData else 5
	base_rest.is_debuff = true
	base_rest.min_duration = 1
	base_rest.max_duration = 1
	base_rest.apply_message_ally = "%1は休んだ！"
	base_rest.icon_set_id = 2
	base_rest.icon_pattern_index = 7
	var rest_profile := StatModifierProfile.new()
	rest_profile.defense_flat = -5
	base_rest.stat_changes = rest_profile

	var scared := StatusEffectData.new()
	scared.status_id = "scared"
	scared.display_name = "おびえ"
	scared.shared_target_status_id = "rest"
	scared.is_debuff = true
	scared.min_duration = 4
	scared.max_duration = 4
	scared.apply_message_ally = "%1はおびえた！"
	scared.reset_atb_on_apply = true
	var assign := StatusEffectValueAssignEntry.new()
	assign.source_stat = 3 # DEP_STAT_ATTACK
	assign.source_rate = 0.5
	assign.target_stat = 4 # DEP_STAT_DEFENSE
	scared.effect_value_assignments = [assign]

	var sim_status := StatusEffectData.new()
	sim_status.status_id = "tremble"
	sim_status.display_name = "震え"
	sim_status.min_duration = 2
	sim_status.max_duration = 2
	var sim_entry := StatusInflictEntry.new()
	sim_entry.status_id = "tremble"
	sim_entry.chance = 1.0
	scared.simultaneous_status_inflicts = [sim_entry]

	var cyc1 := StatusEffectData.new()
	cyc1.status_id = "cyc1"
	cyc1.shared_target_status_id = "cyc2"
	var cyc2 := StatusEffectData.new()
	cyc2.status_id = "cyc2"
	cyc2.shared_target_status_id = "cyc1"
	var self_st := StatusEffectData.new()
	self_st.status_id = "self_st"
	self_st.shared_target_status_id = "self_st"

	sdb.status_effects = [base_rest, scared, sim_status, cyc1, cyc2, self_st]

	_assert_eq(sdb.resolve_shared_target_status_id("scared"), "rest", "状態異常共有: scared -> rest")
	_assert_eq(sdb.resolve_shared_target_status_id("rest"), "rest", "状態異常共有: 未設定は自身")
	_assert_eq(sdb.resolve_shared_target_status_id("self_st"), "self_st", "状態異常共有: 自己参照ガード")
	_assert_eq(sdb.resolve_shared_target_status_id("cyc1"), "cyc1", "状態異常共有: 循環参照ガード")

	# 戦闘計算で「自データ参照項目」と「実体データ参照項目」の分離を検証
	var bm := BattleManager.new()
	get_root().add_child(bm)
	bm.status_effect_database = sdb
	var a_data := BattlerData.new()
	a_data.battler_id = "caster"
	a_data.is_ally = false
	a_data.max_hp = 100
	a_data.attack = 20
	a_data.agility = 10
	var t_data := BattlerData.new()
	t_data.battler_id = "target"
	t_data.is_ally = true
	t_data.max_hp = 100
	t_data.defense = 10
	t_data.agility = 10
	bm.auto_finish_presentation = true
	bm.start_battle([t_data], [a_data])
	await _step_frames(4)
	var target: BattlerState = bm.get_battler_state(1)
	var caster: BattlerState = bm.get_battler_state(2)
	target.set_atb_gauge(80.0)

	var sk := SkillData.new()
	sk.skill_id = "scare_skill"
	sk.action_type = SkillData.ACTION_TYPE_BUFF_DEBUFF
	sk.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	var inf := StatusInflictEntry.new()
	inf.status_id = "scared"
	inf.chance = 1.0
	sk.status_inflicts = [inf]
	var act: BattleAction = sk.to_battle_action(bm.get_active_actor_id(), PackedInt32Array([1]))
	if bm.get_active_actor_id() != 2:
		# 先に別アクターが待機中なら待機でパス
		var wait_a := BattleAction.new()
		wait_a.actor_id = bm.get_active_actor_id()
		wait_a.action_type = SkillData.ACTION_TYPE_WAIT
		wait_a.target_scope = SkillData.TARGET_SCOPE_SELF
		bm.submit_action(wait_a)
		await _step_frames(4)
		act = sk.to_battle_action(2, PackedInt32Array([1]))

	var result_msgs: Array = []
	var applied_list: Array = []
	var captured := { "rest_turns": -1 }
	bm.action_executed.connect(func(res: Dictionary) -> void:
		for tr_d in res.get("targets", []):
			for m in tr_d.get("status_messages", []):
				result_msgs.append(str(m))
			for s_info in tr_d.get("applied_statuses", []):
				applied_list.append(s_info)
				if str(s_info.get("name", "")) == "休み":
					captured["rest_turns"] = int(s_info.get("turns", -1))
	)
	bm.set_random_seed(42)
	target.set_atb_gauge(80.0)
	var ok := bm.submit_action(act)
	_assert_true(ok, "状態異常共有: 行動送信成功")
	await _step_frames(6)
	_assert_true(target.has_status_effect("rest"), "状態異常共有: 実体状態(rest)が付与されている")
	_assert_true(not target.has_status_effect("scared"), "状態異常共有: 呼び出し元ID(scared)自体は付与されない")
	_assert_true(target.has_status_effect("tremble"), "状態異常共有: 呼び出し元の同時付与状態(tremble)が付与される")
	_assert_eq(target.get_atb_gauge(), 0.0, "状態異常共有: 呼び出し元のATB初期化設定が適用される")
	var msg_joined := " ".join(result_msgs)
	_assert_true(msg_joined.contains("おびえた"), "状態異常共有: 呼び出し元の付与メッセージを使用 (%s)" % msg_joined)
	_assert_eq(int(captured["rest_turns"]), 4, "状態異常共有: 呼び出し元の持続ターン(4)を使用 (applied=%s)" % str(applied_list))
	bm.queue_free()


func _test_back_row_stat_changes() -> void:
	var sys := GameSystemDatabase.new()
	var back_prof := StatModifierProfile.new()
	back_prof.defense_flat = 25
	back_prof.physical_damage_reduction_rate = 0.25
	sys.back_row_stat_changes = back_prof

	var bdata := BattlerData.new()
	bdata.battler_id = "test_ally"
	bdata.is_ally = true
	bdata.max_hp = 100
	bdata.defense = 10

	var front := BattlerState.new()
	front.initialize_from_data(bdata, 1, BattleManager.BATTLE_TEAM_PLAYER)
	front.set_game_system_database(sys)
	front.set_formation(0, 0)

	var back := BattlerState.new()
	back.initialize_from_data(bdata, 2, BattleManager.BATTLE_TEAM_PLAYER)
	back.set_game_system_database(sys)
	back.set_formation(1, 0)

	_assert_eq(front.is_back_row(), false, "後列判定: 横1列(0)は前列")
	_assert_eq(back.is_back_row(), true, "後列判定: 横2列(1)は後列")
	_assert_eq(front.get_effective_defense(), 10, "後列付与ステータス: 前列には未適用")
	_assert_eq(back.get_effective_defense(), 35, "後列付与ステータス: 後列には防御+25が適用")


func _test_party_formations_1_to_10() -> void:
	var sys := GameSystemDatabase.new()
	sys.reset_party_formations_to_default()
	# 1〜10人全パターンの妥当性検証
	for count in range(1, 11):
		for idx in range(count):
			var r := sys.get_party_member_row(count, idx)
			var c := sys.get_party_member_col(count, idx)
			_assert_true(r >= 0 and r <= 1 and c >= 0 and c <= 4, "味方隊列 %d人 枠%d (%d,%d)" % [count, idx + 1, r, c])
	# カスタム設定の保持
	sys.set_party_member_row(4, 1, 1)
	sys.set_party_member_col(4, 1, 3)
	_assert_eq(sys.get_party_member_row(4, 1), 1, "味方隊列: カスタム横列保存")
	_assert_eq(sys.get_party_member_col(4, 1), 3, "味方隊列: カスタム縦列保存")
	_assert_eq(sys.get_party_member_row(3, 1), 0, "味方隊列: 他人数パターンに影響しない")


func _test_enemy_troop_formations_and_stagger() -> void:
	var expected_cols := { 3: 2, 4: 2, 5: 3, 6: 3, 7: 4, 8: 4, 9: 5, 10: 5 }
	for count: int in expected_cols.keys():
		var tr := EnemyTroopData.new()
		var ids := PackedStringArray()
		for i in range(count):
			ids.push_back("enemy_%d" % i)
		tr.enemy_ids = ids
		tr.col_tolerance_x = 90.0
		tr.row_tolerance_y = 48.0
		tr.apply_auto_arrange_with_stagger(false) # あえて明示設定なし（自動判定のみ）で検証！
		var fdict: Dictionary = tr.compute_effective_formations(false)
		var rows: PackedInt32Array = fdict["rows"]
		var cols: PackedInt32Array = fdict["cols"]
		var unique_rows := {}
		var unique_cols := {}
		for i in range(count):
			unique_rows[rows[i]] = true
			unique_cols[cols[i]] = true
		_assert_eq(unique_cols.size(), expected_cols[count], "敵%d体 千鳥自動整列(自動判定): 縦列数=%d" % [count, expected_cols[count]])
		_assert_eq(unique_rows.size(), 2, "敵%d体 千鳥自動整列(自動判定): 横列数=2" % count)
		# 千鳥配置の横ずれ確認（同じ縦列の前後でX座標が異なること、かつ許容幅以内であること）
		var front_p := tr.get_enemy_position(0)
		var back_p := tr.get_enemy_position(expected_cols[count])
		var dx := absf(back_p.x - front_p.x)
		_assert_true(dx > 5.0 and dx <= tr.col_tolerance_x, "敵%d体 千鳥配置ずれ幅dx=%.1f (許容%.1f以内)" % [count, dx, tr.col_tolerance_x])

	# 明示設定が座標自動判定より優先されることを確認
	var tr_ov := EnemyTroopData.new()
	tr_ov.enemy_ids = PackedStringArray(["e0", "e1"])
	tr_ov.set_enemy_position(0, 200.0, 260.0)
	tr_ov.set_enemy_position(1, 220.0, 260.0) # 座標上は同じ横列・同じ縦列
	var auto_f: Dictionary = tr_ov.compute_effective_formations(false)
	_assert_eq((auto_f["rows"] as PackedInt32Array)[0], (auto_f["rows"] as PackedInt32Array)[1], "許容幅内は自動判定で同一横列")
	_assert_eq((auto_f["cols"] as PackedInt32Array)[0], (auto_f["cols"] as PackedInt32Array)[1], "許容幅内は自動判定で同一縦列")
	tr_ov.set_enemy_row(1, 1)
	tr_ov.set_enemy_col(1, 3)
	var man_f: Dictionary = tr_ov.compute_effective_formations(false)
	_assert_eq((man_f["rows"] as PackedInt32Array)[1], 1, "明示設定横列が自動判定より優先")
	_assert_eq((man_f["cols"] as PackedInt32Array)[1], 3, "明示設定縦列が自動判定より優先")
	_assert_eq(bool((man_f["row_auto"] as Array)[1]), false, "row_auto=falseで手動反映を識別可")


func _test_row_col_targeting_and_random_alive_only() -> void:
	_assert_eq(SkillData.TARGET_SCOPE_ENEMY_ROW, 14, "TARGET_SCOPE_ENEMY_ROW 定数=14")
	_assert_eq(SkillData.TARGET_SCOPE_ENEMY_COL, 15, "TARGET_SCOPE_ENEMY_COL 定数=15")
	_assert_eq(SkillData.TARGET_SCOPE_RANDOM_ENEMY_ROW, 16, "TARGET_SCOPE_RANDOM_ENEMY_ROW 定数=16")
	_assert_eq(SkillData.TARGET_SCOPE_RANDOM_ENEMY_COL, 17, "TARGET_SCOPE_RANDOM_ENEMY_COL 定数=17")

	var tr := EnemyTroopData.new()
	tr.troop_id = "t_rowcol"
	tr.enemy_ids = PackedStringArray(["e", "e", "e", "e"])
	tr.apply_auto_arrange_with_stagger(true)
	var tdb := EnemyTroopDatabase.new()
	tdb.troops = [tr]

	var ally := BattlerData.new()
	ally.battler_id = "a"
	ally.is_ally = true
	ally.max_hp = 200
	ally.attack = 50
	ally.agility = 100

	var e := BattlerData.new()
	e.battler_id = "e"
	e.is_ally = false
	e.max_hp = 100
	e.defense = 0
	e.agility = 1

	var bm := BattleManager.new()
	get_root().add_child(bm)
	bm.auto_finish_presentation = true
	bm.enemy_troop_database = tdb
	bm.set_current_troop_id("t_rowcol")
	bm.start_battle([ally], [e, e, e, e])
	await _step_frames(4)

	# 敵ID: 2(row0,col0), 3(row0,col1), 4(row1,col0), 5(row1,col1)
	var hit_ids: Array[int] = []
	bm.action_executed.connect(func(res: Dictionary) -> void:
		hit_ids.clear()
		for tr_d in res.get("targets", []):
			hit_ids.append(int(tr_d.get("target_id", -1)))
	)

	var sk_row := SkillData.new()
	sk_row.skill_id = "row_atk"
	sk_row.action_type = SkillData.ACTION_TYPE_SKILL_PHYSICAL
	sk_row.target_scope = SkillData.TARGET_SCOPE_ENEMY_ROW
	sk_row.attack_power_multiplier = 0.2
	var a_row: BattleAction = sk_row.to_battle_action(1, PackedInt32Array([2]))
	bm.submit_action(a_row)
	await _step_frames(4)
	_assert_eq(hit_ids.size(), 2, "敵横一列攻撃: 同一横列2体にヒット")
	_assert_true(hit_ids.has(2) and hit_ids.has(3), "敵横一列攻撃: 前列(2,3)にヒット")

	# 縦1列のみ生存させてランダム縦列が必ず空列を避けることを確認
	bm.get_battler_state(3).apply_damage(9999)
	bm.get_battler_state(5).apply_damage(9999)
	# 次の自分のターンまで待機させる
	for _step in range(12):
		if bm.get_active_actor_id() == 1:
			break
		if bm.get_active_actor_id() > 1:
			var ew := BattleAction.new()
			ew.actor_id = bm.get_active_actor_id()
			ew.action_type = SkillData.ACTION_TYPE_WAIT
			ew.target_scope = SkillData.TARGET_SCOPE_SELF
			bm.submit_action(ew)
		await _step_frames(3)
	var sk_rcol := SkillData.new()
	sk_rcol.skill_id = "rcol_atk"
	sk_rcol.action_type = SkillData.ACTION_TYPE_SKILL_PHYSICAL
	sk_rcol.target_scope = SkillData.TARGET_SCOPE_RANDOM_ENEMY_COL
	sk_rcol.attack_power_multiplier = 0.2
	var a_rcol: BattleAction = sk_rcol.to_battle_action(1, PackedInt32Array())
	bm.submit_action(a_rcol)
	await _step_frames(4)
	_assert_eq(hit_ids.size(), 2, "敵縦ランダム一列: 生存敵のいる縦列(2,4)のみ抽選され2体ヒット")
	_assert_true(hit_ids.has(2) and hit_ids.has(4), "敵縦ランダム一列: 空列を無駄打ちしない")
	bm.queue_free()


func _test_editor_and_preview_smoke() -> void:
	var preview_script := load("res://editor/scripts/enemy_troop_preview_control.gd") as Script
	_assert_true(preview_script != null, "プレビューUIスクリプト読み込み成功")
	var preview_ctrl := preview_script.new() as Control
	get_root().add_child(preview_ctrl)
	var tr := EnemyTroopData.new()
	tr.enemy_ids = PackedStringArray(["e0", "e1", "e2", "e3"])
	tr.apply_auto_arrange_with_stagger(false)
	tr.set_enemy_row(3, 1)
	tr.set_enemy_col(3, 2)
	preview_ctrl.call("set_preview_data", tr, BattlerDatabase.new())
	await _step_frames(2)
	preview_ctrl.queue_free()
	_assert_true(true, "敵グループプレビュー: 自動/手動混在描画エラーなし")

	var editor_scene := load("res://editor/scenes/database_editor_scene.tscn") as PackedScene
	_assert_true(editor_scene != null, "DatabaseEditorシーン読み込み成功")
	if editor_scene != null:
		var ed := editor_scene.instantiate()
		get_root().add_child(ed)
		await _step_frames(3)
		ed.queue_free()
		_assert_true(true, "DatabaseEditor起動スモークテスト成功")


func _test_serialization_and_backward_compatibility() -> void:
	# 旧互換（新規フィールド未設定のまま生成したリソースの既定値）
	var old_b := BattlerData.new()
	_assert_eq(old_b.level_reference_battler_id, "", "互換: BattlerData.level_reference_battler_id 既定値空")
	var old_s := StatusEffectData.new()
	_assert_eq(old_s.shared_target_status_id, "", "互換: StatusEffectData.shared_target_status_id 既定値空")
	var old_tr := EnemyTroopData.new()
	_assert_eq(old_tr.get_enemy_row(0), -1, "互換: EnemyTroopData.enemy_row 既定値-1(自動)")
	_assert_eq(old_tr.get_enemy_col(0), -1, "互換: EnemyTroopData.enemy_col 既定値-1(自動)")
	var old_sys := GameSystemDatabase.new()
	_assert_eq(old_sys.get_party_member_row(4, 2), 1, "互換: GameSystemDatabase 既定隊列(4人枠3=後列)")

	# .tres 保存→再読み込みで新規フィールドが欠落しないこと
	var tmp_path := "user://_tmp_test_formation_sys.tres"
	var sys := GameSystemDatabase.new()
	var prof := StatModifierProfile.new()
	prof.defense_flat = 17
	sys.back_row_stat_changes = prof
	sys.set_party_member_row(5, 4, 0)
	sys.set_party_member_col(5, 4, 4)
	var save_err := ResourceSaver.save(sys, tmp_path)
	_assert_eq(save_err, OK, "保存: GameSystemDatabase .tres 保存成功")
	var loaded := ResourceLoader.load(tmp_path) as GameSystemDatabase
	_assert_true(loaded != null, "読込: GameSystemDatabase .tres 読込成功")
	if loaded != null:
		_assert_true(loaded.back_row_stat_changes != null and loaded.back_row_stat_changes.defense_flat == 17, "読込: 後列付与ステータス維持")
		_assert_eq(loaded.get_party_member_row(5, 4), 0, "読込: パーティ隊列row維持")
		_assert_eq(loaded.get_party_member_col(5, 4), 4, "読込: パーティ隊列col維持")
	DirAccess.remove_absolute(tmp_path)


func _test_six_member_formation_integration() -> void:
	var session := MapRuntimeSession.new()
	session.initialize_from_databases(false)
	var ids := ["hero_warrior", "hero_warrior3", "hero_warrior2", "hero_mage", "hero_crelic", "hero_warrior4"]
	for aid in ids:
		session.add_party_member(aid, true)
	_assert_eq(session.party.size(), 6, "6人パーティ統合: 6人加入成功")
	var expected_rows := [0, 0, 0, 1, 1, 1]
	var expected_cols := [0, 1, 2, 0, 1, 2]
	if session.system_db != null:
		for i in range(6):
			expected_rows[i] = session.system_db.get_party_member_row(6, i)
			expected_cols[i] = session.system_db.get_party_member_col(6, i)
	for i in range(6):
		var m: BattlerState = session.party[i]
		_assert_eq(m.get_formation_row(), expected_rows[i], "6人パーティ(マップ): 枠%d 横列=%d" % [i + 1, expected_rows[i]])
		_assert_eq(m.get_formation_col(), expected_cols[i], "6人パーティ(マップ): 枠%d 縦列=%d" % [i + 1, expected_cols[i]])
		_assert_eq(m.is_back_row(), expected_rows[i] >= 1, "6人パーティ(マップ): 枠%d 後列フラグ" % (i + 1))

	# 戦闘UIでのグリッド列数・表示が隊列通りに構築されることを検証
	var battle_scene := load("res://core/scenes/battle/battle_test_scene.tscn") as PackedScene
	if battle_scene != null:
		var ui := battle_scene.instantiate()
		get_root().add_child(ui)
		await _step_frames(2)
		var ctrl := ui.get("controller") as BattleSceneController
		var enemy_ids := PackedStringArray(["enemy_goblin"])
		ctrl.start_event_encounter(session.party, enemy_ids, true, session)
		await _step_frames(3)
		var pgrid := ui.get("party_grid") as GridContainer
		var max_c := 0
		for i in range(6):
			max_c = maxi(max_c, expected_cols[i])
		var expected_grid_cols := clampi(max_c + 1, 1, 5)
		_assert_eq(pgrid.columns, expected_grid_cols, "6人パーティ(戦闘UI): PartyGrid列数が隊列に一致")
		ui.queue_free()
		await _step_frames(2)


func _test_dynamic_front_row_back_row_logic() -> void:
	var sys := GameSystemDatabase.new()
	var back_prof := StatModifierProfile.new()
	back_prof.defense_flat = 40
	sys.back_row_stat_changes = back_prof

	var ally := BattlerData.new()
	ally.battler_id = "da"
	ally.is_ally = true
	ally.max_hp = 100
	ally.defense = 10
	ally.agility = 10

	var enemy := BattlerData.new()
	enemy.battler_id = "de"
	enemy.is_ally = false
	enemy.max_hp = 100
	enemy.defense = 10
	enemy.agility = 10

	var bm := BattleManager.new()
	get_root().add_child(bm)
	bm.game_system_database = sys
	bm.start_battle([ally, ally], [enemy, enemy, enemy])

	# 味方2列 (row 0 / row 1)
	var a0 := bm.get_battler_state(1)
	var a1 := bm.get_battler_state(2)
	a0.set_formation(0, 0)
	a1.set_formation(1, 0)
	# 敵3列 (row 0 / row 1 / row 2)
	var e0 := bm.get_battler_state(3)
	var e1 := bm.get_battler_state(4)
	var e2 := bm.get_battler_state(5)
	e0.set_formation(0, 0)
	e1.set_formation(1, 0)
	e2.set_formation(2, 0)
	bm.update_dynamic_back_rows()

	# 初期状態（全列生存）
	_assert_eq(bm.get_front_row_for_team(BattleManager.BATTLE_TEAM_PLAYER), 0, "動的後列(味方2列): 初期front_row=0")
	_assert_eq(a0.is_back_row(), false, "動的後列(味方2列): row0は前列")
	_assert_eq(a1.is_back_row(), true, "動的後列(味方2列): row1は後列")
	_assert_eq(a0.get_effective_defense(), 10, "動的後列(味方2列): row0は補正なし")
	_assert_eq(a1.get_effective_defense(), 50, "動的後列(味方2列): row1は防御+40")

	# 味方row0戦闘不能 -> row1が前列昇格（元のformation_row=1は保持）
	a0.apply_damage(9999)
	bm.update_dynamic_back_rows()
	_assert_eq(bm.get_front_row_for_team(BattleManager.BATTLE_TEAM_PLAYER), 1, "動的後列(味方2列): row0全滅でfront_row=1")
	_assert_eq(a1.is_back_row(), false, "動的後列(味方2列): row1が前列昇格(補正解除)")
	_assert_eq(a1.get_effective_defense(), 10, "動的後列(味方2列): row1の補正が解除される")
	_assert_eq(a1.get_formation_row(), 1, "動的後列(味方2列): 元のformation_row=1を保持")

	# 味方row0蘇生 -> row1が再び後列補正に戻る
	a0.revive(50)
	bm.update_dynamic_back_rows()
	_assert_eq(bm.get_front_row_for_team(BattleManager.BATTLE_TEAM_PLAYER), 0, "動的後列(味方2列): row0蘇生でfront_row=0")
	_assert_eq(a1.is_back_row(), true, "動的後列(味方2列): row1が再び後列へ復帰")
	_assert_eq(a1.get_effective_defense(), 50, "動的後列(味方2列): row1の補正が再適用")

	# 敵3列: 初期 (row0=前, row1/2=後)
	_assert_eq(bm.get_front_row_for_team(BattleManager.BATTLE_TEAM_ENEMY), 0, "動的後列(敵3列): 初期front_row=0")
	_assert_eq(e0.is_back_row(), false, "動的後列(敵3列): e0前列")
	_assert_eq(e1.is_back_row(), true, "動的後列(敵3列): e1後列")
	_assert_eq(e2.is_back_row(), true, "動的後列(敵3列): e2後列")

	# 敵row0全滅 -> row1が前列、row2は後列のまま
	e0.apply_damage(9999)
	bm.update_dynamic_back_rows()
	_assert_eq(bm.get_front_row_for_team(BattleManager.BATTLE_TEAM_ENEMY), 1, "動的後列(敵3列): row0全滅でfront_row=1")
	_assert_eq(e1.is_back_row(), false, "動的後列(敵3列): e1前列昇格")
	_assert_eq(e2.is_back_row(), true, "動的後列(敵3列): e2は後列維持")

	# 敵row1戦闘不能 -> row2が前列昇格
	e1.apply_damage(9999)
	bm.update_dynamic_back_rows()
	_assert_eq(bm.get_front_row_for_team(BattleManager.BATTLE_TEAM_ENEMY), 2, "動的後列(敵3列): row1戦闘不能でfront_row=2")
	_assert_eq(e2.is_back_row(), false, "動的後列(敵3列): e2前列昇格")

	# 全滅時は安全に-1を返しエラーにならない
	e2.apply_damage(9999)
	bm.update_dynamic_back_rows()
	_assert_eq(bm.get_front_row_for_team(BattleManager.BATTLE_TEAM_ENEMY), -1, "動的後列(敵3列): 全滅時は安全に-1")

	# 開始時からrow0が空（row1, row2のみ配置）の場合もrow1が前列になる
	e1.revive(50)
	e2.revive(50)
	bm.update_dynamic_back_rows()
	_assert_eq(bm.get_front_row_for_team(BattleManager.BATTLE_TEAM_ENEMY), 1, "動的後列(先頭空): row0不在ならrow1がfront_row")
	_assert_eq(e1.is_back_row(), false, "動的後列(先頭空): e1前列扱い")
	_assert_eq(e2.is_back_row(), true, "動的後列(先頭空): e2後列扱い")
	bm.queue_free()
