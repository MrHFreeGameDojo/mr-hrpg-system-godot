extends SceneTree

## 戦闘中イベントコマンド3種（敵出現・敵変身・戦闘行動の強制）の徹底検証テスト。
## ターン制・ATB両モードでの配列操作・行動順キュー割り込み・ラストターゲット/ランダム/個別指定を確認する。

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	call_deferred("_run_and_quit")


func _run_and_quit() -> void:
	await _run_all()
	print("RESULT: passed=%d failed=%d" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % msg)
	else:
		_failed += 1
		push_error("[FAIL] %s" % msg)


func _make_battler_data(id: String, name: String, is_ally: bool, hp: int, mp: int, atk: int, agi: int) -> BattlerData:
	var d := BattlerData.new()
	d.battler_id = id
	d.display_name = name
	d.is_ally = is_ally
	d.max_hp = hp
	d.max_mp = mp
	d.attack = atk
	d.defense = 5
	d.agility = agi
	d.level = 10
	return d


func _setup_battle_manager(mode: int) -> Dictionary:
	var bm := BattleManager.new()
	bm.battle_mode = mode
	bm.auto_finish_presentation = true
	bm.set_random_seed(12345)

	var b_db := BattlerDatabase.new()
	var ally1 := _make_battler_data("ally_1", "勇者", true, 300, 100, 40, 30)
	var ally2 := _make_battler_data("ally_2", "魔法使い", true, 220, 150, 20, 20)
	var enemy1 := _make_battler_data("enemy_slime", "スライム", false, 200, 50, 25, 10)
	var enemy2 := _make_battler_data("enemy_goblin", "ゴブリン", false, 250, 50, 30, 15)
	var enemy_boss := _make_battler_data("enemy_dragon", "ドラゴン", false, 500, 200, 60, 25)
	b_db.battlers.append(ally1)
	b_db.battlers.append(ally2)
	b_db.battlers.append(enemy1)
	b_db.battlers.append(enemy2)
	b_db.battlers.append(enemy_boss)
	bm.battler_database = b_db

	var s_db := SkillDatabase.new()
	var fire := SkillData.new()
	fire.skill_id = "skill_fire"
	fire.display_name = "ファイア"
	fire.action_type = SkillData.ACTION_TYPE_SKILL_MAGIC
	fire.target_scope = 0 # TARGET_SCOPE_SINGLE_ENEMY
	fire.base_power = 40
	fire.mp_cost = 0
	s_db.skills.append(fire)

	var heal := SkillData.new()
	heal.skill_id = "skill_heal"
	heal.display_name = "ヒール"
	heal.action_type = SkillData.ACTION_TYPE_HEAL
	heal.target_scope = 2 # TARGET_SCOPE_SINGLE_ALLY
	heal.base_power = 50
	heal.mp_cost = 0
	s_db.skills.append(heal)
	bm.skill_database = s_db

	var party_arr: Array[BattlerData] = [ally1, ally2]
	var enemy_arr: Array[BattlerData] = [enemy1]
	bm.set_enemy_troop_slot_indices(PackedInt32Array([0]))
	bm.start_battle(party_arr, enemy_arr)

	var allies: Array = []
	var enemies: Array = []
	for bs in bm.get_all_battler_states():
		if bs is BattlerState:
			if (bs as BattlerState).get_team() == BattleManager.BATTLE_TEAM_PLAYER:
				allies.append(bs)
			else:
				enemies.append(bs)

	return {
		"bm": bm,
		"allies": allies,
		"enemies": enemies,
	}


func _run_all() -> void:
	_test_registry_and_summaries()
	_test_appear_and_transform()
	await _test_forced_action_turn_based()
	await _test_forced_action_atb_preserves_gauge()


func _test_registry_and_summaries() -> void:
	var expected_types: Array[String] = [
		MapEventCommand.TYPE_BATTLE_ENEMY_APPEAR,
		MapEventCommand.TYPE_BATTLE_ENEMY_TRANSFORM,
		MapEventCommand.TYPE_BATTLE_FORCE_ACTION,
	]
	for t: String in expected_types:
		var found := false
		for entry: Dictionary in MapEventCommand.COMMAND_TYPE_LIST:
			if str(entry.get("type", "")) == t:
				found = true
				break
		_assert(found, "COMMAND_TYPE_LIST に %s が登録されている" % t)
		_assert(MapEventCommand.is_battle_command_type(t), "%s は battle command" % t)
		var def_cmd := MapEventCommand.create_default(t)
		var summary := MapEventCommand.format_summary(def_cmd)
		_assert(not summary.is_empty() and not summary.begins_with("◆不明コマンド"), "format_summary(%s) が有効: %s" % [t, summary])


func _test_appear_and_transform() -> void:
	var ctx := _setup_battle_manager(BattleManager.BATTLE_MODE_TURN_BASED)
	var bm: BattleManager = ctx["bm"]
	var allies: Array = ctx["allies"]
	var enemies: Array = ctx["enemies"]

	_assert(enemies.size() == 1, "初期敵数は1体")

	# 1. 空きスロット出現 -> slot 1 (敵2) に出現
	MapEventCommand.apply_battle_command({
		"type": MapEventCommand.TYPE_BATTLE_ENEMY_APPEAR,
		"battler_id": "enemy_goblin",
		"slot_mode": "empty",
	}, null, allies, enemies, bm)
	_assert(enemies.size() == 2, "空きスロット出現で敵配列が2体になった")
	var spawned_goblin := enemies[1] as BattlerState
	_assert(spawned_goblin.get_troop_slot_index() == 1, "空きスロットが troop_slot_index=1 に割り当てられた")

	# 2. 指定スロット出現 (敵5 -> troop_slot_index=4)
	MapEventCommand.apply_battle_command({
		"type": MapEventCommand.TYPE_BATTLE_ENEMY_APPEAR,
		"battler_id": "enemy_slime",
		"slot_mode": "index",
		"slot_index": 5,
	}, null, allies, enemies, bm)
	_assert(enemies.size() == 3, "敵5スロット指定出現で敵配列が3体になった")
	var enemy5 := enemies[2] as BattlerState
	_assert(enemy5.get_troop_slot_index() == 4, "敵5指定が troop_slot_index=4 に割り当てられた")

	# 3. 既に生存敵がいるスロット1指定 -> 安全にスキップ
	MapEventCommand.apply_battle_command({
		"type": MapEventCommand.TYPE_BATTLE_ENEMY_APPEAR,
		"battler_id": "enemy_goblin",
		"slot_mode": "index",
		"slot_index": 1,
	}, null, allies, enemies, bm)
	_assert(enemies.size() == 3, "占有スロット指定は安全にスキップされた")

	# 4. 上限チェック
	bm.max_enemy_count = 3
	MapEventCommand.apply_battle_command({
		"type": MapEventCommand.TYPE_BATTLE_ENEMY_APPEAR,
		"battler_id": "enemy_goblin",
		"slot_mode": "empty",
	}, null, allies, enemies, bm)
	_assert(enemies.size() == 3, "max_enemy_count 上限到達時は安全にスキップされた")

	# 5. バトラーの変身（飛び番スロット敵5をドラゴンに変身、HP全回復モード=1）
	enemy5.change_hp_by_event(-100, false)
	_assert(enemy5.get_current_hp() == 100, "変身前に敵5のHPが100へ減少")
	MapEventCommand.apply_battle_command({
		"type": MapEventCommand.TYPE_BATTLE_ENEMY_TRANSFORM,
		"enemy_index": 5,
		"battler_id": "enemy_dragon",
		"hp_mp_mode": 1, # TRANSFORM_FULL_RECOVER
	}, null, allies, enemies, bm)
	_assert(enemy5.get_display_name() == "ドラゴン", "敵5がドラゴンに変身した")
	_assert(enemy5.get_current_hp() == enemy5.get_max_hp(), "HP全回復モードで最大HP(500)に回復した")

	# 6. 未存在スロットの変身 -> 安全にスキップ
	var ok_oob := bm.transform_enemy_by_event(10, "enemy_dragon", 0)
	_assert(not ok_oob, "未存在スロット敵10の変身は安全に false を返した")

	bm.free()


func _test_forced_action_turn_based() -> void:
	var ctx := _setup_battle_manager(BattleManager.BATTLE_MODE_TURN_BASED)
	var bm: BattleManager = ctx["bm"]
	root.add_child(bm)
	var allies: Array = ctx["allies"]
	var enemies: Array = ctx["enemies"]

	# 敵2（ゴブリン）を追加
	bm.appear_enemy_by_event("enemy_goblin", 2)
	enemies.clear()
	for bs in bm.get_all_battler_states():
		if bs is BattlerState and (bs as BattlerState).get_team() == BattleManager.BATTLE_TEAM_ENEMY:
			enemies.append(bs)

	var ally1 := allies[0] as BattlerState
	var ally2 := allies[1] as BattlerState
	var enemy1 := enemies[0] as BattlerState
	var enemy2 := enemies[1] as BattlerState

	# ターン開始 → 素早さ最高の ally1 がコマンド入力待ちになるまで進める
	for _i in range(10):
		if bm.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND:
			break
		await process_frame
	_assert(bm.get_active_actor_id() == ally1.get_instance_id(), "ターン制: 最初の行動者が ally1")

	# ally1 が enemy2 を通常攻撃 → ラストターゲットに enemy2 が記録される
	var atk := BattleAction.new()
	atk.action_type = BattleAction.ACTION_TYPE_ATTACK
	atk.target_scope = 0
	atk.actor_id = ally1.get_instance_id()
	atk.target_ids = PackedInt32Array([enemy2.get_instance_id()])
	atk.power_multiplier = 1.0
	bm.submit_action(atk)
	await process_frame
	_assert(bm.get_last_target_id(ally1.get_instance_id()) == enemy2.get_instance_id(), "ally1 のラストターゲットに enemy2 が記録された")

	# 割り込み1: ally1 にラストターゲット(enemy2)へファイアを強制実行
	var executed_logs: Array[Dictionary] = []
	bm.action_executed.connect(func(res: Dictionary) -> void:
		executed_logs.append(res)
	)
	var hp_e2_before := enemy2.get_current_hp()
	MapEventCommand.apply_battle_command({
		"type": MapEventCommand.TYPE_BATTLE_FORCE_ACTION,
		"actor_team": "ally",
		"actor_index": 1,
		"skill_id": "skill_fire",
		"target_mode": "last_target",
	}, null, allies, enemies, bm)
	_assert(bm.get_forced_action_queue_size() == 1, "強制行動キューに1件積まれた")

	# 割り込み2: enemy1 に個別指定(味方2=ally2)へ通常攻撃を強制実行
	var hp_a2_before := ally2.get_current_hp()
	MapEventCommand.apply_battle_command({
		"type": MapEventCommand.TYPE_BATTLE_FORCE_ACTION,
		"actor_team": "enemy",
		"actor_index": 1,
		"skill_id": "",
		"target_mode": "index",
		"target_team": "ally",
		"target_index": 2,
	}, null, allies, enemies, bm)
	_assert(bm.get_forced_action_queue_size() == 2, "強制行動キューに2件積まれた")

	# 割り込み3: enemy2 にランダム対象へファイアを強制実行
	MapEventCommand.apply_battle_command({
		"type": MapEventCommand.TYPE_BATTLE_FORCE_ACTION,
		"actor_team": "enemy",
		"actor_index": 2,
		"skill_id": "skill_fire",
		"target_mode": "random",
	}, null, allies, enemies, bm)
	_assert(bm.get_forced_action_queue_size() == 3, "強制行動キューに3件積まれた")

	# 次のティック（WAIT_FOR_COMMAND中なら割り込み起動）で3件すべてが最優先割り込みで順次実行される
	bm.process_forced_action_if_ready()
	for _i in range(10):
		await process_frame
		if bm.get_forced_action_queue_size() == 0 and bm.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND:
			break
	_assert(bm.get_forced_action_queue_size() == 0, "強制行動キュー3件がすべて消費された")
	_assert(executed_logs.size() >= 3, "割り込み強制行動3件が実行通知された (count=%d)" % executed_logs.size())
	_assert(enemy2.get_current_hp() < hp_e2_before, "ラストターゲット指定で enemy2 にダメージが入った")
	_assert(ally2.get_current_hp() < hp_a2_before, "個別指定(味方2)で ally2 にダメージが入った")
	_assert(bm.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND and bm.get_active_actor_id() == ally2.get_instance_id(), "割り込み後、通常の行動順(ally2)が壊れず再開された")

	bm.queue_free()
	await process_frame


func _test_forced_action_atb_preserves_gauge() -> void:
	var ctx := _setup_battle_manager(BattleManager.BATTLE_MODE_ATB)
	var bm: BattleManager = ctx["bm"]
	bm.atb_speed_scale = 20.0
	root.add_child(bm)
	var allies: Array = ctx["allies"]
	var enemies: Array = ctx["enemies"]

	var ally1 := allies[0] as BattlerState
	var enemy1 := enemies[0] as BattlerState

	# ATBゲージを進めて、コマンド入力待ちになるまで進める
	for _i in range(120):
		if bm.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND:
			break
		await process_frame
	_assert(bm.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND, "ATB: コマンド入力待ちへ遷移した")
	var waiting_actor_id := bm.get_active_actor_id()
	var enemy_atb_before := enemy1.get_atb_ratio()
	var ally1_hp_before := ally1.get_current_hp()

	# コマンド入力待ち中に enemy1 へ強制行動を割り込み実行（対象: 味方1）
	bm.enqueue_forced_action(BattleManager.BATTLE_TEAM_ENEMY, 1, "", 2, 1, BattleManager.BATTLE_TEAM_PLAYER)
	var started := bm.process_forced_action_if_ready()
	_assert(started, "ATBコマンド入力待ち中に強制行動が割り込み起動した")
	_assert(ally1.get_current_hp() < ally1_hp_before, "ATB割り込みで ally1 にダメージが入った")
	_assert(is_equal_approx(enemy1.get_atb_ratio(), enemy_atb_before), "強制行動した enemy1 のATBゲージが消費されていない")
	_assert(bm.get_active_actor_id() == waiting_actor_id, "割り込み後、元の active_actor_id が復元されている")

	bm.queue_free()
	await process_frame
