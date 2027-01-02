extends SceneTree

## オートバトル中の味方コマンド非表示制御および
## C++ オートバトルAIの敵横列・敵縦列スキル評価の検証テスト

var _passed: int = 0
var _failed: int = 0


func _assert(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % label)
	else:
		_failed += 1
		printerr("[FAIL] %s" % label)


func _initialize() -> void:
	call_deferred("_run_all")


func _make_battler(bid: String, dname: String, is_ally: bool, hp: int = 500, atk: int = 40, agi: int = 30) -> BattlerData:
	var b := BattlerData.new()
	b.battler_id = bid
	b.display_name = dname
	b.is_ally = is_ally
	b.level = 5
	b.initial_level = 5
	b.max_level = 99
	b.max_hp = hp
	b.max_mp = 100
	b.attack = atk
	b.defense = 10
	b.agility = agi
	return b


func _run_all() -> void:
	print("=== Test Suite: Auto-Battle UI Hidden & Enemy Row/Col AI ===")
	await _test_auto_battle_row_and_col_skills()
	await _test_auto_battle_elemental_row_col_in_default_db()
	await _test_auto_battle_hides_command_panel_until_cancelled()
	print("=== Summary: PASS=%d FAIL=%d ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _test_auto_battle_row_and_col_skills() -> void:
	# 1. 敵横列スキルが単体スキルより優先され、敵が多い横列（row=0）を狙うこと
	var single_sk := SkillData.new()
	single_sk.skill_id = "sk_single"
	single_sk.display_name = "単体斬り"
	single_sk.action_type = SkillData.ACTION_TYPE_SKILL_PHYSICAL
	single_sk.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	single_sk.base_power = 100
	single_sk.attack_power_multiplier = 0.0
	single_sk.defense_power_multiplier = 0.0

	var row_sk := SkillData.new()
	row_sk.skill_id = "sk_row"
	row_sk.display_name = "横一閃"
	row_sk.action_type = SkillData.ACTION_TYPE_SKILL_PHYSICAL
	row_sk.target_scope = SkillData.TARGET_SCOPE_ENEMY_ROW
	row_sk.base_power = 80
	row_sk.attack_power_multiplier = 0.0
	row_sk.defense_power_multiplier = 0.0
	row_sk.element_ids = PackedStringArray(["fire"])

	var col_sk := SkillData.new()
	col_sk.skill_id = "sk_col"
	col_sk.display_name = "縦貫通"
	col_sk.action_type = SkillData.ACTION_TYPE_SKILL_PHYSICAL
	col_sk.target_scope = SkillData.TARGET_SCOPE_ENEMY_COL
	col_sk.base_power = 80
	col_sk.attack_power_multiplier = 0.0
	col_sk.defense_power_multiplier = 0.0
	col_sk.element_ids = PackedStringArray(["slash", "fire"])

	var hero := _make_battler("hero_rc", "列攻撃勇者", true, 500, 10, 100)
	hero.skills = [single_sk, row_sk]

	var e1 := _make_battler("e_r0c0", "敵0", false, 500, 10, 10)
	var e2 := _make_battler("e_r0c1", "敵1", false, 500, 10, 10)
	var e3 := _make_battler("e_r0c2", "敵2", false, 500, 10, 10)
	var e4 := _make_battler("e_r0c3", "敵3", false, 500, 10, 10)
	var e5 := _make_battler("e_r0c4", "敵4", false, 500, 10, 10)
	var e6 := _make_battler("e_r1c0", "敵5", false, 500, 10, 10)

	var bm := BattleManager.new()
	bm.auto_finish_presentation = true
	root.add_child(bm)
	var p_arr: Array[BattlerData] = [hero]
	var e_arr: Array[BattlerData] = [e1, e2, e3, e4, e5, e6]
	bm.start_battle(p_arr, e_arr)

	# デフォルト隊列（6体）: row=0 に 5体(col=0..4)、row=1 に 1体(col=0)
	# -> 横列最大は row=0 (5体)、縦列最大は col=0 (2体)
	var enemies: Array[BattlerState] = []
	for st: BattlerState in bm.get_all_battler_states():
		if st != null and st.get_team() == BattleManager.BATTLE_TEAM_ENEMY:
			enemies.append(st)
	var row_counts: Dictionary = {}
	var col_counts: Dictionary = {}
	for est in enemies:
		var r := est.get_formation_row()
		var c := est.get_formation_col()
		row_counts[r] = int(row_counts.get(r, 0)) + 1
		col_counts[c] = int(col_counts.get(c, 0)) + 1
	var max_row_cnt := 0
	var max_col_cnt := 0
	for k in row_counts.keys():
		max_row_cnt = maxi(max_row_cnt, int(row_counts[k]))
	for k in col_counts.keys():
		max_col_cnt = maxi(max_col_cnt, int(col_counts[k]))

	var hero_st: BattlerState = null
	for st: BattlerState in bm.get_all_battler_states():
		if st != null and st.get_team() == BattleManager.BATTLE_TEAM_PLAYER:
			hero_st = st
			break

	var act_row: BattleAction = bm.choose_auto_battle_action(hero_st, BattleManager.AUTO_TACTIC_ATTACK)
	_assert(act_row != null and act_row.skill_id == "sk_row", "敵横列スキルが単体スキルより優先して選ばれる (got=%s)" % (act_row.skill_id if act_row != null else "null"))
	if act_row != null and not act_row.target_ids.is_empty():
		var tgt_st := bm.get_battler_state(act_row.target_ids[0])
		var tgt_row := tgt_st.get_formation_row() if tgt_st != null else -1
		_assert(tgt_st != null and int(row_counts.get(tgt_row, 0)) == max_row_cnt, "敵が最も多い横列(cnt=%d)の敵がターゲットに選ばれる (row=%d, cnt=%d)" % [max_row_cnt, tgt_row, int(row_counts.get(tgt_row, 0))])

	# 2. 敵縦列スキルが単体スキルより優先され、敵が最も多い縦列（2体いる列）を狙うこと
	var hero_col := _make_battler("hero_col", "縦攻撃勇者", true, 500, 10, 100)
	hero_col.skills = [single_sk, col_sk]
	var p_arr2: Array[BattlerData] = [hero_col]
	bm.start_battle(p_arr2, e_arr)

	hero_st = null
	for st: BattlerState in bm.get_all_battler_states():
		if st != null and st.get_team() == BattleManager.BATTLE_TEAM_PLAYER:
			hero_st = st
			break

	var act_col: BattleAction = bm.choose_auto_battle_action(hero_st, BattleManager.AUTO_TACTIC_ATTACK)
	_assert(act_col != null and act_col.skill_id == "sk_col", "敵縦列スキルが単体スキルより優先して選ばれる (got=%s)" % (act_col.skill_id if act_col != null else "null"))
	if act_col != null and not act_col.target_ids.is_empty():
		var tgt_st := bm.get_battler_state(act_col.target_ids[0])
		var tgt_col := tgt_st.get_formation_col() if tgt_st != null else -1
		_assert(tgt_st != null and int(col_counts.get(tgt_col, 0)) == max_col_cnt, "敵が最も多い縦列(cnt=%d)の敵がターゲットに選ばれる (col=%d, cnt=%d)" % [max_col_cnt, tgt_col, int(col_counts.get(tgt_col, 0))])

	bm.queue_free()
	await process_frame


func _test_auto_battle_elemental_row_col_in_default_db() -> void:
	# 実際のデフォルトDB（ヤスロ二号機: flame_slash[敵縦列] / fireball[敵横列]）での検証
	var bm := BattleManager.new()
	DatabaseStorage.load_all_into_battle_manager(bm)
	bm.auto_finish_presentation = true
	root.add_child(bm)

	var bdb: BattlerDatabase = bm.battler_database
	var tdb: EnemyTroopDatabase = bm.enemy_troop_database
	var yasuro2 := bdb.get_battler_by_id("hero_warrior4") if bdb != null else null
	var sandbag_troop := tdb.get_troop_by_id("troop_sandbag") if tdb != null else null
	if yasuro2 != null and sandbag_troop != null:
		var enemies: Array[BattlerData] = []
		var slots := PackedInt32Array()
		for i in range(sandbag_troop.enemy_ids.size()):
			var eid := str(sandbag_troop.enemy_ids[i]).strip_edges()
			if eid.is_empty():
				continue
			var eb := bdb.get_battler_by_id(eid)
			if eb != null:
				enemies.append(eb)
				slots.push_back(i)
		bm.set_current_troop_id(sandbag_troop.troop_id)
		var p_arr: Array[BattlerData] = [yasuro2]
		bm.start_battle(p_arr, enemies)
		bm.set_enemy_troop_slot_indices(slots)

		var ally_st: BattlerState = null
		for st: BattlerState in bm.get_all_battler_states():
			if st != null and st.get_team() == BattleManager.BATTLE_TEAM_PLAYER:
				ally_st = st
				break
		var act := bm.choose_auto_battle_action(ally_st)
		_assert(act != null and (act.skill_id == "fireball" or act.skill_id == "flame_slash"), "デフォルトDB(ヤスロ二号機 vs サンドバッグ君3体)で通常攻撃ではなく列攻撃スキルが選ばれる (got=%s, scope=%d)" % [act.skill_id if act != null else "null", act.target_scope if act != null else -1])

	bm.queue_free()
	await process_frame


func _test_auto_battle_hides_command_panel_until_cancelled() -> void:
	var scene: PackedScene = load("res://core/scenes/battle/battle_test_scene.tscn")
	var ui: Control = scene.instantiate()
	ui.set("auto_start_test_battle", false)
	root.add_child(ui)
	await process_frame
	await process_frame

	var ctrl: BattleSceneController = ui.get("controller") as BattleSceneController
	ctrl.battle_manager.auto_finish_presentation = false
	ctrl.fallback_presentation_duration = 0.05
	if ctrl.battle_manager.game_system_database == null:
		ctrl.battle_manager.game_system_database = GameSystemDatabase.new()
	ctrl.battle_manager.game_system_database.show_battle_auto_command = true

	var hero := _make_battler("hero_auto_ui", "オート勇者", true, 900, 15, 60)
	var enemy := _make_battler("enemy_auto_ui", "オート標的", false, 900, 10, 30)
	var party: Array[BattlerData] = [hero]
	var enemies: Array[BattlerData] = [enemy]
	ctrl.start_encounter(party, enemies)

	# 最初の味方コマンドが開くのを待つ
	for _i in range(60):
		if int(ui.get("_active_player_id")) >= 0:
			break
		await process_frame

	var cmd_panel: PanelContainer = ui.get("command_panel")
	_assert(cmd_panel != null and cmd_panel.visible, "手動コマンド入力時は CommandPanel が表示されている")

	var auto_btn: Button = ui.find_child("CommandAutoButton", true, false) as Button
	_assert(auto_btn != null, "オートボタンが表示されている")
	if auto_btn != null:
		auto_btn.pressed.emit()
		await process_frame
		_assert(bool(ui.get("_auto_battle_enabled")), "オートボタン押下でオートバトルがONになる")
		_assert(not cmd_panel.visible, "オートバトルON直後に CommandPanel が非表示になる")

		# 複数フレーム・複数行動が進行してもオートバトル中は一度も CommandPanel が表示されないこと
		var showed_during_auto := false
		for _f in range(30):
			if cmd_panel.visible:
				showed_during_auto = true
				break
			await process_frame
		_assert(not showed_during_auto, "オートバトル継続中は CommandPanel が一切表示されない")

		# オートバトル解除後に次の味方コマンドで CommandPanel が再表示されること
		ui.call("_cancel_auto_battle_to_manual")
		_assert(not bool(ui.get("_auto_battle_enabled")), "オートバトルが解除された")

		var reopened := false
		for _i in range(180):
			if cmd_panel.visible:
				reopened = true
				break
			await process_frame
		_assert(reopened, "オートバトル解除後は味方コマンド入力時に CommandPanel が再び表示される")

	ui.queue_free()
	await process_frame
