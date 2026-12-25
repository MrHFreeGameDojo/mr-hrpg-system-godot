extends SceneTree

var _passed := 0
var _failed := 0

func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("[PASS] ", msg)
	else:
		_failed += 1
		push_error("[FAIL] " + msg)
		print("[FAIL] ", msg)

func _init() -> void:
	call_deferred("_run_all")

func _run_all() -> void:
	print("=== 戦闘不能/控えメンバー 経験値獲得率テスト開始 ===")
	_test_defaults()
	await _test_ko_member_exp_rate()
	_test_reserve_member_exp_rate()
	_test_scripts_load()
	print("=== 結果: PASS=%d / FAIL=%d ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)

func _make_ally(bid: String, bname: String, agi: int = 30) -> BattlerState:
	var data := BattlerData.new()
	data.battler_id = bid
	data.display_name = bname
	data.is_ally = true
	data.max_hp = 200
	data.attack = 100
	data.defense = 10
	data.agility = agi
	data.exp_coeff_a = 0.0
	data.exp_coeff_b = 0.0
	data.exp_coeff_c = 50.0
	var st := BattlerState.new()
	st.initialize_from_data(data, 1, BattleManager.BATTLE_TEAM_PLAYER)
	return st

func _test_defaults() -> void:
	var sys := GameSystemDatabase.new()
	_assert(is_equal_approx(sys.ko_member_exp_rate, 0.0), "Default ko_member_exp_rate is 0.0")
	_assert(is_equal_approx(sys.reserve_member_exp_rate, 0.0), "Default reserve_member_exp_rate is 0.0")
	sys.ko_member_exp_rate = 0.5
	sys.reserve_member_exp_rate = 1.0
	_assert(is_equal_approx(sys.ko_member_exp_rate, 0.5), "ko_member_exp_rate accepts 0.5")
	_assert(is_equal_approx(sys.reserve_member_exp_rate, 1.0), "reserve_member_exp_rate accepts 1.0")

func _test_ko_member_exp_rate() -> void:
	var sys := GameSystemDatabase.new()
	sys.ko_member_exp_rate = 0.5

	var alive_hero := _make_ally("h_alive", "生存勇者", 50)
	var ko_hero := _make_ally("h_ko", "戦闘不能戦士", 40)
	ko_hero.apply_damage(999)
	_assert(not ko_hero.is_alive(), "KO hero is knocked out before battle")

	var enemy := BattlerData.new()
	enemy.battler_id = "e_slime"
	enemy.display_name = "スライム"
	enemy.is_ally = false
	enemy.max_hp = 1
	enemy.defense = 0
	enemy.agility = 1
	enemy.reward_exp = 40

	var bm := BattleManager.new()
	get_root().add_child(bm)
	bm.game_system_database = sys
	bm.battle_mode = BattleManager.BATTLE_MODE_TURN_BASED
	bm.auto_finish_presentation = true
	bm.start_battle_with_party_states(
		Array([alive_hero, ko_hero], TYPE_OBJECT, &"BattlerState", null),
		Array([enemy], TYPE_OBJECT, &"BattlerData", null)
	)
	var enemy_id := -1
	for s in bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY):
		enemy_id = int(s)

	var safety := 0
	var finished := false
	while not finished and safety < 20:
		safety += 1
		await process_frame
		if bm.get_current_state() == BattleManager.BATTLE_STATE_VICTORY:
			finished = true
		elif bm.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND:
			var atk := BattleAction.new()
			atk.actor_id = bm.get_active_actor_id()
			atk.action_type = BattleAction.ACTION_TYPE_ATTACK
			atk.damage_type = BattleAction.DAMAGE_TYPE_PHYSICAL
			atk.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
			atk.target_ids = PackedInt32Array([enemy_id])
			atk.attack_power_multiplier = 2.0
			atk.ignore_evasion = true
			atk.success_rate = 1.0
			bm.submit_action(atk)

	_assert(finished, "Battle ended in victory")
	_assert(alive_hero.get_experience() == 40, "Alive hero gained 100% EXP (40)")
	_assert(ko_hero.get_experience() == 20, "KO hero gained 50% EXP (20)")
	bm.queue_free()
	await process_frame

func _test_reserve_member_exp_rate() -> void:
	var session := MapRuntimeSession.new()
	session.system_db = GameSystemDatabase.new()
	session.system_db.reserve_member_exp_rate = 0.75
	var reserve_hero := _make_ally("h_res", "控え魔法使い", 20)
	session.reserve_actors = { "h_res": reserve_hero }

	var ui := preload("res://core/scripts/battle/battle_test_ui.gd").new()
	ui._is_event_battle = true
	ui._event_session = session
	ui._on_reward_exp_earned(100)
	_assert(reserve_hero.get_experience() == 25 and reserve_hero.get_level() == 2, "Reserve hero gained 75 EXP and leveled up (exp=%d, lv=%d)" % [reserve_hero.get_experience(), reserve_hero.get_level()])
	ui.free()

func _test_scripts_load() -> void:
	for p in [
		"res://editor/scripts/database_editor.gd",
		"res://core/scripts/battle/battle_scene_controller.gd",
		"res://core/scripts/battle/battle_test_ui.gd",
	]:
		_assert(load(p) != null, "Script loads cleanly: " + p)
