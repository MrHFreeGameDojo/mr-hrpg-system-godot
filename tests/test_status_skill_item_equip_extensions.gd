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
	print("=== 仕様改善4点 統合検証テスト開始 ===")
	_test_status_value_assignments()
	_test_status_evade_split_and_migration()
	await _test_status_end_timings_including_ko()
	await _test_skill_conditional_status_inflicts()
	_test_item_and_equipment_extensions_map()
	await _test_equipment_transform_in_battle()
	_test_editor_scripts_load()
	print("=== 結果: PASS=%d / FAIL=%d ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)

func _make_battler(bid: String, bname: String, atk: int = 50, hp: int = 200) -> BattlerState:
	var data := BattlerData.new()
	data.battler_id = bid
	data.display_name = bname
	data.is_ally = true
	data.max_hp = hp
	data.max_mp = 50
	data.attack = atk
	data.defense = 10
	data.magic_attack = 40
	data.magic_defense = 10
	data.agility = 20
	var st := BattlerState.new()
	st.initialize_from_data(data, 1, BattleManager.BATTLE_TEAM_PLAYER)
	return st

func _test_status_value_assignments() -> void:
	var status := StatusEffectData.new()
	status.status_id = "multi_assign"
	status.display_name = "複合代入"
	status.min_duration = 3
	status.max_duration = 3

	var a1 := StatusEffectValueAssignEntry.new()
	a1.source_stat = 3 # Attack
	a1.source_rate = 0.5
	a1.target_stat = 4 # Defense
	var a2 := StatusEffectValueAssignEntry.new()
	a2.source_stat = 5 # MagicAttack
	a2.source_rate = 0.25
	a2.target_stat = 6 # MagicDefense
	status.effect_value_assignments = [a1, a2]

	var eff := status.get_effective_effect_value_assignments()
	_assert(eff.size() == 2, "StatusEffectData effect_value_assignments keeps 2 entries")

	var target := _make_battler("t1", "テスト対象", 100, 300)
	var base_def := target.get_effective_defense()
	var base_mdef := target.get_effective_magic_defense()
	target.add_or_refresh_status_effect_snapshots_array(status, 3, false, [
		{ "target_stat": 4, "value": 25.0, "rate": 0.5 },
		{ "target_stat": 6, "value": 10.0, "rate": 0.25 },
	])
	_assert(target.get_effective_defense() == base_def + 25, "First snapshot applied to defense (+25)")
	_assert(target.get_effective_magic_defense() == base_mdef + 10, "Second snapshot applied to magic_defense (+10)")

	# 重複付与でより高い値が採択されること
	target.add_or_refresh_status_effect_snapshots_array(status, 3, false, [
		{ "target_stat": 4, "value": 15.0, "rate": 0.5 },
		{ "target_stat": 6, "value": 30.0, "rate": 0.25 },
	])
	_assert(target.get_effective_defense() == base_def + 25, "Duplicate keeps higher snapshot for defense (25 > 15)")
	_assert(target.get_effective_magic_defense() == base_mdef + 30, "Duplicate updates higher snapshot for magic_defense (30 > 10)")

	# 旧単一指定のフォールバック
	var legacy := StatusEffectData.new()
	legacy.effect_value_source_stat = 3
	legacy.effect_value_source_rate = 0.5
	legacy.effect_value_target_stat = 4
	var leg_eff := legacy.get_effective_effect_value_assignments()
	_assert(leg_eff.size() == 1, "Legacy single effect_value_* falls back to 1 entry")

func _test_status_evade_split_and_migration() -> void:
	var st := StatusEffectData.new()
	st.remove_on_evade_chance = 0.3
	_assert(is_equal_approx(st.remove_on_physical_evade_chance, 0.3), "Legacy remove_on_evade_chance migrates to physical")
	_assert(is_equal_approx(st.remove_on_magic_evade_chance, 0.3), "Legacy remove_on_evade_chance migrates to magic")
	_assert(is_equal_approx(st.remove_on_other_evade_chance, 0.3), "Legacy remove_on_evade_chance migrates to other")

	var status_db: StatusEffectDatabase = load("res://resources/defaultgame/data/database/status_effect_database.tres") as StatusEffectDatabase
	_assert(status_db != null, "Existing status_effect_database.tres loads cleanly")
	if status_db != null:
		var migrated_any := false
		for s: StatusEffectData in status_db.status_effects:
			if s != null and s.remove_on_physical_evade_chance > 0.0:
				migrated_any = true
		_assert(migrated_any, "Existing remove_on_evade_chance=0.3 migrated in loaded status_effect_database.tres")

func _test_status_end_timings_including_ko() -> void:
	var st_turn_end := StatusEffectData.new()
	st_turn_end.status_id = "anti_revive"
	st_turn_end.display_name = "蘇生禁止"
	st_turn_end.min_duration = 1
	st_turn_end.max_duration = 1
	st_turn_end.end_timing = StatusEffectData.STATUS_END_TIMING_TURN_END
	st_turn_end.remove_on_death = false

	var actor := _make_battler("a1", "味方A", 50, 100)
	actor.add_or_refresh_status_effect(st_turn_end, 1, false)
	actor.apply_damage(999) # 戦闘不能にする
	_assert(not actor.is_alive(), "Actor knocked out")
	_assert(actor.has_status_effect("anti_revive"), "anti_revive persists on KO because remove_on_death=false")

	var enemy_data := BattlerData.new()
	enemy_data.battler_id = "e1"
	enemy_data.display_name = "敵1"
	enemy_data.is_ally = false
	enemy_data.max_hp = 500
	enemy_data.attack = 10
	enemy_data.agility = 10
	var enemy_db := BattlerDatabase.new()
	enemy_db.battlers = [enemy_data]
	var status_db := StatusEffectDatabase.new()
	status_db.status_effects = [st_turn_end]

	var bm := BattleManager.new()
	get_root().add_child(bm)
	bm.battler_database = enemy_db
	bm.status_effect_database = status_db
	bm.battle_mode = BattleManager.BATTLE_MODE_TURN_BASED
	bm.auto_finish_presentation = true
	var actor2 := _make_battler("a2", "味方B", 50, 100)
	actor2.add_or_refresh_status_effect(st_turn_end, 1, false)
	var actor2_ko := _make_battler("a3", "味方C", 50, 100)
	actor2_ko.add_or_refresh_status_effect(st_turn_end, 1, false)
	actor2_ko.apply_damage(999)
	bm.start_battle_with_party_states(
		Array([actor2, actor2_ko], TYPE_OBJECT, &"BattlerState", null),
		Array([enemy_data], TYPE_OBJECT, &"BattlerData", null)
	)
	# 全生存バトラー（actor2 と 敵）が行動を終えてラウンド終了 -> TurnEnd 処理発火
	var safety := 0
	var start_turn := bm.get_turn_number()
	while bm.get_turn_number() <= start_turn and safety < 30:
		safety += 1
		await process_frame
		if start_turn == 0 and bm.get_turn_number() > 0:
			start_turn = bm.get_turn_number()
		var st_code := bm.get_current_state()
		if st_code == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND:
			var aid := bm.get_active_actor_id()
			var guard_act := BattleAction.new()
			guard_act.actor_id = aid
			guard_act.action_type = BattleAction.ACTION_TYPE_GUARD
			guard_act.target_scope = SkillData.TARGET_SCOPE_SELF
			guard_act.action_name = "防御"
			bm.submit_action(guard_act)
	_assert(bm.get_turn_number() > start_turn, "Turn advanced after round finished (turn=%d)" % bm.get_turn_number())
	_assert(not actor2.has_status_effect("anti_revive"), "TurnEnd expired status on alive battler")
	_assert(not actor2_ko.has_status_effect("anti_revive"), "TurnEnd expired status on KO battler")
	bm.queue_free()
	await process_frame

func _test_skill_conditional_status_inflicts() -> void:
	var st_crit := StatusEffectData.new()
	st_crit.status_id = "crit_bleed"
	st_crit.display_name = "出血"
	st_crit.min_duration = 2
	st_crit.max_duration = 2
	var st_weak := StatusEffectData.new()
	st_weak.status_id = "weak_burn"
	st_weak.display_name = "炎上"
	st_weak.min_duration = 2
	st_weak.max_duration = 2
	var inf_c := StatusInflictEntry.new()
	inf_c.status_id = "crit_bleed"
	inf_c.chance = 1.0
	var inf_w := StatusInflictEntry.new()
	inf_w.status_id = "weak_burn"
	inf_w.chance = 1.0

	var sk := SkillData.new()
	sk.skill_id = "test_cond_sk"
	sk.display_name = "テスト技"
	sk.action_type = SkillData.ACTION_TYPE_SKILL_PHYSICAL
	sk.damage_type = SkillData.DAMAGE_TYPE_PHYSICAL
	sk.attack_power_multiplier = 1.0
	sk.critical_status_inflicts = [inf_c]
	sk.weakness_status_inflicts = [inf_w]

	var act: BattleAction = sk.to_battle_action(1, PackedInt32Array([2]))
	_assert(act.critical_status_inflicts.size() == 1, "BattleAction copies critical_status_inflicts")
	_assert(act.weakness_status_inflicts.size() == 1, "BattleAction copies weakness_status_inflicts")

	# 実戦検証: クリティカル確定(rate=1.0) & 弱点属性(fire: 200%)で両方付与され、通常命中では付与されない
	var fire := ElementData.new()
	fire.element_id = "fire"
	fire.display_name = "炎"
	var elem_db := ElementDatabase.new()
	elem_db.elements = [fire]
	var status_db := StatusEffectDatabase.new()
	status_db.status_effects = [st_crit, st_weak]

	var hero := _make_battler("h_cond", "検証者", 50, 500)
	var enemy_weak := BattlerData.new()
	enemy_weak.battler_id = "e_weak"
	enemy_weak.display_name = "炎弱点敵"
	enemy_weak.is_ally = false
	enemy_weak.max_hp = 5000
	enemy_weak.defense = 1
	enemy_weak.agility = 1
	enemy_weak.element_resistances = { "fire": -1.0 }
	var bm := BattleManager.new()
	get_root().add_child(bm)
	bm.element_database = elem_db
	bm.status_effect_database = status_db
	bm.battle_mode = BattleManager.BATTLE_MODE_TURN_BASED
	bm.auto_finish_presentation = true
	bm.start_battle_with_party_states(
		Array([hero], TYPE_OBJECT, &"BattlerState", null),
		Array([enemy_weak], TYPE_OBJECT, &"BattlerData", null)
	)
	var enemy_id := -1
	for s in bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY):
		enemy_id = int(s)
	var safety := 0
	var done := false
	while not done and safety < 15:
		safety += 1
		await process_frame
		if bm.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND and bm.get_active_actor_id() == hero.get_instance_id():
			sk.can_critical = true
			sk.skill_critical_rate = 1.0
			sk.element_ids = PackedStringArray(["fire"])
			sk.ignore_evasion = true
			sk.success_rate = 1.0
			done = bm.submit_action(sk.to_battle_action(hero.get_instance_id(), PackedInt32Array([enemy_id])))
			await process_frame
			await process_frame
	var est := bm.get_battler_state(enemy_id)
	_assert(est != null and est.has_status_effect("crit_bleed"), "Critical-only status inflicted on critical hit")
	_assert(est != null and est.has_status_effect("weak_burn"), "Weakness-only status inflicted on weakness hit")
	bm.queue_free()
	await process_frame

func _test_item_and_equipment_extensions_map() -> void:
	var def_item := SkillData.new()
	def_item.action_type = SkillData.ACTION_TYPE_ITEM
	_assert(def_item.sell_price == -1, "SkillData sell_price defaults to -1")
	_assert(def_item.transform_after_use_mode == SkillData.ITEM_TRANSFORM_DISAPPEAR, "Item transform_after_use_mode defaults to Disappear (3)")

	var def_eq := EquipmentData.new()
	_assert(def_eq.sell_price == -1, "EquipmentData sell_price defaults to -1")
	_assert(def_eq.transform_after_use_mode == EquipmentData.ITEM_TRANSFORM_NONE, "Equipment transform_after_use_mode defaults to None (0)")

	var session := MapRuntimeSession.new()
	session.skill_db = SkillDatabase.new()
	session.equipment_db = EquipmentDatabase.new()
	session.status_db = StatusEffectDatabase.new()

	var learn_normal := SkillData.new()
	learn_normal.skill_id = "sk_normal"
	learn_normal.display_name = "ファイア"
	learn_normal.action_type = SkillData.ACTION_TYPE_SKILL_MAGIC

	var learn_passive := SkillData.new()
	learn_passive.skill_id = "sk_passive"
	learn_passive.display_name = "HP強化"
	learn_passive.action_type = SkillData.ACTION_TYPE_PASSIVE

	var item_reuse := SkillData.new()
	item_reuse.skill_id = "item_reuse"
	item_reuse.display_name = "無限薬"
	item_reuse.action_type = SkillData.ACTION_TYPE_ITEM
	item_reuse.target_scope = SkillData.TARGET_SCOPE_SINGLE_ALLY
	item_reuse.price = 100
	item_reuse.sell_price = -1
	item_reuse.usable_on_map = true
	item_reuse.base_power = 30
	item_reuse.transform_after_use_mode = SkillData.ITEM_TRANSFORM_NONE

	var item_empty := SkillData.new()
	item_empty.skill_id = "item_empty"
	item_empty.display_name = "空き瓶"
	item_empty.action_type = SkillData.ACTION_TYPE_ITEM
	item_empty.price = 10
	item_empty.sell_price = 7

	var g1 := StatGrowthEntry.new()
	g1.target_stat = 3 # Attack
	g1.min_amount = 5
	g1.max_amount = 5
	var item_transform := SkillData.new()
	item_transform.skill_id = "item_book"
	item_transform.display_name = "秘伝書"
	item_transform.action_type = SkillData.ACTION_TYPE_ITEM
	item_transform.target_scope = SkillData.TARGET_SCOPE_SINGLE_ALLY
	item_transform.usable_on_map = true
	item_transform.transform_after_use_mode = SkillData.ITEM_TRANSFORM_SKILL
	item_transform.transform_after_use_id = "item_empty"
	item_transform.learn_skill_ids = PackedStringArray(["sk_normal", "sk_passive", "item_empty"])
	item_transform.stat_change_entries = [g1]

	session.skill_db.skills = [learn_normal, learn_passive, item_reuse, item_empty, item_transform]

	var eq_use := EquipmentData.new()
	eq_use.equipment_id = "eq_rod"
	eq_use.display_name = "癒しの杖"
	eq_use.price = 200
	eq_use.sell_price = 123
	eq_use.use_item_skill_id = "item_reuse"
	eq_use.transform_after_use_mode = EquipmentData.ITEM_TRANSFORM_NONE
	session.equipment_db.equipments = [eq_use]

	var hero := _make_battler("h1", "勇者", 20, 100)
	hero.apply_damage(50)
	session.party = [hero]
	session.inventory_items = { "item_reuse": 1, "item_book": 1 }
	session.inventory_equipments = { "eq_rod": 1 }

	# 売却価格
	_assert(session.get_effective_item_sell_price("item_reuse") == 50, "sell_price=-1 uses default half price (50)")
	_assert(session.get_effective_item_sell_price("item_empty") == 7, "sell_price>=0 uses explicit value (7)")
	_assert(session.get_effective_equipment_sell_price("eq_rod") == 123, "Equipment explicit sell_price=123")

	# なし（繰り返し使用可能）
	var r1 := session.use_item_on_targets("item_reuse", 0, PackedInt32Array([0]))
	_assert(bool(r1.get("ok", false)), "Reusable item used successfully")
	_assert(session.get_item_count("item_reuse") == 1, "Item with transform=None is not consumed")

	# スキル習得＋能力値変化＋アイテム変化
	var atk_before := hero.get_effective_attack()
	var r2 := session.use_item_on_targets("item_book", 0, PackedInt32Array([0]))
	_assert(bool(r2.get("ok", false)), "Book item used successfully")
	_assert(session.get_item_count("item_book") == 0, "Transformed item consumed")
	_assert(session.get_item_count("item_empty") == 1, "Transform target item gained")
	_assert(hero.get_effective_attack() == atk_before + 5, "Permanent stat growth applied (+5 ATK)")
	var learned := hero.get_extra_learned_skill_ids()
	_assert(learned.has("sk_normal") and learned.has("sk_passive"), "Normal and passive skills learned")
	_assert(not learned.has("item_empty"), "Item skill filtered out from learn_skill_ids")

	# 装備をアイテムとして使用（デフォルト=なし -> 消費しない）
	hero.apply_damage(40)
	var r3 := session.use_equipment_on_targets("eq_rod", 0, PackedInt32Array([0]))
	_assert(bool(r3.get("ok", false)), "Equipment used as item successfully")
	_assert(session.get_equipment_count("eq_rod") == 1, "Equipment with transform=None is not consumed")

	# 恒久能力値ボーナスのセーブ/ロード復元
	var saved_bonus := hero.get_permanent_stat_bonuses_for_save()
	var hero2 := _make_battler("h1", "勇者", 20, 100)
	hero2.restore_permanent_stat_bonuses(saved_bonus)
	_assert(hero2.get_effective_attack() == atk_before + 5, "Permanent stat bonus round-trips through save dict")

func _test_equipment_transform_in_battle() -> void:
	var item_heal := SkillData.new()
	item_heal.skill_id = "eq_heal_eff"
	item_heal.display_name = "杖回復"
	item_heal.action_type = SkillData.ACTION_TYPE_ITEM
	item_heal.target_scope = SkillData.TARGET_SCOPE_SELF
	item_heal.base_power = 40
	item_heal.transform_after_use_mode = SkillData.ITEM_TRANSFORM_NONE

	var eq_from := EquipmentData.new()
	eq_from.equipment_id = "eq_fragile"
	eq_from.display_name = "壊れかけの杖"
	eq_from.use_item_skill_id = "eq_heal_eff"
	eq_from.transform_after_use_mode = EquipmentData.ITEM_TRANSFORM_EQUIPMENT
	eq_from.transform_after_use_id = "eq_broken"

	var eq_to := EquipmentData.new()
	eq_to.equipment_id = "eq_broken"
	eq_to.display_name = "折れた杖"

	var sk_db := SkillDatabase.new()
	sk_db.skills = [item_heal]
	var eq_db := EquipmentDatabase.new()
	eq_db.equipments = [eq_from, eq_to]
	var e_data := BattlerData.new()
	e_data.battler_id = "e_dummy"
	e_data.display_name = "かかし"
	e_data.is_ally = false
	e_data.max_hp = 500
	e_data.agility = 1
	var b_db := BattlerDatabase.new()
	b_db.battlers = [e_data]

	var bm := BattleManager.new()
	get_root().add_child(bm)
	bm.skill_database = sk_db
	bm.equipment_database = eq_db
	bm.battler_database = b_db
	bm.battle_mode = BattleManager.BATTLE_MODE_TURN_BASED
	bm.auto_finish_presentation = true
	bm.set_party_resources(0, {}, true)
	bm.set_party_equipments({ "eq_fragile": 1 })

	var hero := _make_battler("h1", "勇者", 20, 200)
	hero.apply_damage(50)
	bm.start_battle_with_party_states(
		Array([hero], TYPE_OBJECT, &"BattlerState", null),
		Array([e_data], TYPE_OBJECT, &"BattlerData", null)
	)
	var safety := 0
	var used := false
	while not used and safety < 15:
		safety += 1
		await process_frame
		if bm.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND and bm.get_active_actor_id() == hero.get_instance_id():
			var act := item_heal.to_battle_action(bm.get_active_actor_id(), PackedInt32Array([bm.get_active_actor_id()]))
			act.used_equipment_id = "eq_fragile"
			act.action_name = eq_from.display_name
			used = bm.submit_action(act)
			await process_frame
			await process_frame
	_assert(used, "Equipment item action submitted in battle")
	var eq_after := bm.get_party_equipments()
	_assert(int(eq_after.get("eq_fragile", 0)) == 0, "Transformed equipment consumed in battle")
	_assert(int(eq_after.get("eq_broken", 0)) == 1, "Transformed destination equipment gained in battle")
	bm.queue_free()
	await process_frame

func _test_editor_scripts_load() -> void:
	var paths := [
		"res://editor/scripts/database_editor.gd",
		"res://core/scripts/map/map_runtime_session.gd",
		"res://core/scripts/map/map_shop_scene.gd",
		"res://core/scripts/map/map_menu_scene.gd",
		"res://core/scripts/battle/battle_scene_controller.gd",
		"res://core/scripts/battle/battle_test_ui.gd",
	]
	for p in paths:
		var scr = load(p)
		_assert(scr != null, "Script loads without syntax error: " + p)
