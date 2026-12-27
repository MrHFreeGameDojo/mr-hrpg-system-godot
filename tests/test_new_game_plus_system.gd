extends SceneTree

## 二周目引き継ぎ（強くてニューゲーム・周回リセット）システムの統合単体テスト。

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	print("=== test_new_game_plus_system 開始 ===")
	_test_db_defaults()
	_test_ng_plus_reset_and_protections()
	_test_item_carryover_add_limits_and_idempotency()
	_test_actor_equip_consistency_and_gold()
	_test_save_load_stash_and_legacy_compat()
	await _test_editor_ui_generation()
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


func _make_named(key_id: String, dname: String, reset_ngp: bool) -> NamedKeyData:
	var n := NamedKeyData.new()
	n.key_id = key_id
	n.display_name = dname
	n.reset_on_new_game_plus = reset_ngp
	return n


func _create_fixture() -> MapRuntimeSession:
	var session := MapRuntimeSession.new()
	session.initialize_from_databases(false)

	var sys := GameSystemDatabase.new()
	sys.reset_gold_on_new_game_plus = false
	sys.ng_plus_count_int_var_key = "v_ng_cnt"
	sys.max_possession_count = 10
	sys.forged_equipment_limit = 100
	session.system_db = sys

	# 名前付きDB（フラグ・通常・小数点・文字列）
	var fdb := FlagNameDatabase.new()
	fdb.entries = [_make_named("f_reset", "初期化フラグ", true), _make_named("f_keep", "引継フラグ", false)]
	session.flag_name_db = fdb

	var idb := IntVarNameDatabase.new()
	idb.entries = [
		_make_named("v_reset", "初期化変数", true),
		_make_named("v_keep", "引継変数", false),
		_make_named("v_ng_cnt", "周回数", true), # 初期化ONでも保護されること
	]
	session.int_var_name_db = idb

	var fldb := FloatVarNameDatabase.new()
	fldb.entries = [_make_named("fv_reset", "初期化小数", true), _make_named("fv_keep", "引継小数", false)]
	session.float_var_name_db = fldb

	var sdb_str := StringVarNameDatabase.new()
	sdb_str.entries = [_make_named("sv_reset", "初期化文字", true), _make_named("sv_keep", "引継文字", false)]
	session.string_var_name_db = sdb_str

	# スロットDB
	var slot_db := EquipmentSlotDatabase.new()
	var s_wpn := EquipmentSlotData.new()
	s_wpn.slot_id = "weapon"
	s_wpn.display_name = "武器"
	var s_arm := EquipmentSlotData.new()
	s_arm.slot_id = "armor"
	s_arm.display_name = "防具"
	slot_db.slots = [s_wpn, s_arm]
	session.equipment_slot_db = slot_db

	# スキルDB（アイテム2種）
	var sk_db := SkillDatabase.new()
	var it_keep := SkillData.new()
	it_keep.skill_id = "it_keep"
	it_keep.display_name = "引継薬"
	it_keep.action_type = SkillData.ACTION_TYPE_ITEM
	it_keep.reset_on_new_game_plus = false

	var it_reset := SkillData.new()
	it_reset.skill_id = "it_reset"
	it_reset.display_name = "キーアイテム"
	it_reset.action_type = SkillData.ACTION_TYPE_ITEM
	it_reset.reset_on_new_game_plus = true
	sk_db.skills = [it_keep, it_reset]
	session.skill_db = sk_db

	# 装備DB（通常引継 / 通常初期化 / 錬成※初期化ONでも常時引継）
	var eq_db := EquipmentDatabase.new()
	var eq_keep := EquipmentData.new()
	eq_keep.equipment_id = "eq_keep"
	eq_keep.display_name = "引継鎧"
	eq_keep.equipment_category = EquipmentData.EQUIPMENT_CATEGORY_ARMOR
	eq_keep.equipable_slot_ids = PackedStringArray(["armor"])
	eq_keep.reset_on_new_game_plus = false

	var eq_reset := EquipmentData.new()
	eq_reset.equipment_id = "eq_reset"
	eq_reset.display_name = "消滅剣"
	eq_reset.equipment_category = EquipmentData.EQUIPMENT_CATEGORY_WEAPON
	eq_reset.equipable_slot_ids = PackedStringArray(["weapon"])
	eq_reset.reset_on_new_game_plus = true

	var eq_forged := EquipmentData.new()
	eq_forged.equipment_id = "eq_forged"
	eq_forged.display_name = "錬成聖剣"
	eq_forged.equipment_category = EquipmentData.EQUIPMENT_CATEGORY_WEAPON
	eq_forged.equipable_slot_ids = PackedStringArray(["weapon"])
	eq_forged.is_forged_equipment = true
	eq_forged.reset_on_new_game_plus = true # ONでも必ず引き継ぎ対象！
	eq_db.equipments = [eq_keep, eq_reset, eq_forged]
	session.equipment_db = eq_db

	# バトラーDB（引継味方 / 初期化味方）
	var bdb := BattlerDatabase.new()
	var hero_keep := BattlerData.new()
	hero_keep.battler_id = "actor_keep"
	hero_keep.display_name = "引継勇者"
	hero_keep.is_ally = true
	hero_keep.level = 1
	hero_keep.initial_level = 1
	hero_keep.reset_on_new_game_plus = false
	hero_keep.base_ep = 20

	var hero_reset := BattlerData.new()
	hero_reset.battler_id = "actor_reset"
	hero_reset.display_name = "初期化仲間"
	hero_reset.is_ally = true
	hero_reset.level = 1
	hero_reset.initial_level = 1
	hero_reset.reset_on_new_game_plus = true
	hero_reset.base_ep = 20
	bdb.battlers = [hero_keep, hero_reset]
	session.battler_db = bdb

	session.party.clear()
	session.reserve_actors.clear()
	var st1 := BattlerState.new()
	st1.initialize_from_data(hero_keep, 1, BattleManager.BATTLE_TEAM_PLAYER)
	st1.change_level(9) # Lv10
	var st2 := BattlerState.new()
	st2.initialize_from_data(hero_reset, 2, BattleManager.BATTLE_TEAM_PLAYER)
	st2.change_level(7) # Lv8
	session.party = [st1, st2]
	session._sync_member_contexts(st1)
	session._sync_member_contexts(st2)
	return session


func _test_db_defaults() -> void:
	print("[1] 各DBのデフォルト値検証")
	_assert_eq(BattlerData.new().reset_on_new_game_plus, false, "BattlerData default=OFF")
	_assert_eq(SkillData.new().reset_on_new_game_plus, false, "SkillData default=OFF")
	_assert_eq(EquipmentData.new().reset_on_new_game_plus, false, "EquipmentData default=OFF")
	_assert_eq(GameSystemDatabase.new().reset_gold_on_new_game_plus, false, "GameSystemDatabase gold default=OFF")
	_assert_eq(NamedKeyData.new().reset_on_new_game_plus, true, "NamedKeyData default=ON")


func _test_ng_plus_reset_and_protections() -> void:
	print("[2] 周回時データ初期化・図鑑/錬成保護・セルフ全初期化・周回数保護")
	var session := _create_fixture()
	session.has_run_game_start_event = true
	session.gold = 7777
	session.flags = { "f_reset": true, "f_keep": true, "f_unregistered": true }
	session.int_vars = { "v_reset": 99, "v_keep": 55, "v_ng_cnt": 1 }
	session.float_vars = { "fv_reset": 3.5, "fv_keep": 7.25 }
	session.string_vars = { "sv_reset": "消える", "sv_keep": "残る" }
	session.self_flags = { "map1:ev1:1": true }
	session.self_int_vars = { "map1:ev1:1": 12 }
	session.register_enemy_encyclopedia("slime_01")
	session.register_item_encyclopedia("item", "it_keep")
	session.add_item("it_keep", 4)
	session.add_item("it_reset", 2)
	session.add_equipment("eq_keep", 2)
	session.add_equipment("eq_reset", 1)
	var fg_res := session.grant_forged_equipment("eq_forged", 5, 0)
	_assert_true(bool(fg_res.get("ok", false)), "錬成装備準備")

	session.execute_new_game_plus_reset()

	_assert_eq(session.has_run_game_start_event, false, "開始イベントフラグがリセットされる")
	_assert_eq(session.gold, 7777, "所持金初期化OFFなので維持")
	_assert_true(not session.flags.has("f_reset") and not session.flags.has("f_unregistered"), "初期化ONおよび未登録フラグが消去")
	_assert_eq(bool(session.flags.get("f_keep", false)), true, "引継フラグ維持")
	_assert_true(not session.int_vars.has("v_reset"), "初期化ON通常変数消去")
	_assert_eq(int(session.int_vars.get("v_keep", 0)), 55, "引継通常変数維持")
	_assert_eq(int(session.int_vars.get("v_ng_cnt", 0)), 2, "周回数変数が+1されて初期化から保護される")
	_assert_true(not session.float_vars.has("fv_reset") and is_equal_approx(float(session.float_vars.get("fv_keep", 0.0)), 7.25), "小数点変数の初期化/維持")
	_assert_true(not session.string_vars.has("sv_reset") and str(session.string_vars.get("sv_keep", "")) == "残る", "文字列変数の初期化/維持")
	_assert_eq(session.self_flags.size(), 0, "全セルフフラグ初期化")
	_assert_eq(session.self_int_vars.size(), 0, "全セルフ通常変数初期化")
	_assert_true(session.registered_enemy_ids.has("slime_01"), "エネミー図鑑は常に維持")
	_assert_true(not session.registered_item_entries.is_empty(), "アイテム図鑑は常に維持")
	_assert_eq(session.get_item_count("it_keep"), 0, "退避期間中は所持数0")
	_assert_eq(session.get_equipment_count("eq_keep"), 0, "退避期間中は装備数0")
	_assert_eq(session.get_forged_equipment_count(), 0, "非装備錬成装備は一時退避")
	_assert_eq(session.ng_plus_stash_forged_instances.size(), 1, "reset=ONでも錬成装備は退避リストに保護")
	_assert_true(not session.ng_plus_stash_items.has("it_reset"), "reset=ONアイテムは退避されない")
	_assert_true(not session.ng_plus_stash_equipments.has("eq_reset"), "reset=ON通常装備は退避されない")


func _test_item_carryover_add_limits_and_idempotency() -> void:
	print("[3] 周回時アイテム引き継ぎ・加算・上限クランプ・二重実行防止")
	var session := _create_fixture()
	session.add_item("it_keep", 7)
	session.add_equipment("eq_keep", 6)
	session.grant_forged_equipment("eq_forged", 8, 0)

	session.execute_new_game_plus_reset()
	# 開始イベントで新規にアイテムを受け取った状態を模擬
	session.add_item("it_keep", 5)
	session.add_equipment("eq_keep", 2)

	# コマンド経由で引き継ぎ
	MapEventCommand.apply_state_command({ "type": MapEventCommand.TYPE_NG_PLUS_ITEM_CARRYOVER }, session)
	_assert_eq(session.get_item_count("it_keep"), 10, "5+7=12だが上限10にクランプ")
	_assert_eq(session.get_equipment_count("eq_keep"), 8, "2+6=8 加算復元")
	_assert_eq(session.get_forged_equipment_count(), 1, "錬成装備個体が復元")
	_assert_eq(session.get_all_forged_instances()[0].equip_level, 8, "錬成装備Lv8保持")
	_assert_eq(session.has_pending_ng_plus_item_carryover, false, "退避領域がクリアされる")

	# 二重実行しても増えない
	var dup := session.execute_new_game_plus_item_carryover()
	_assert_true(bool(dup.get("skipped", false)), "退避データ無し時の再実行はスキップ")
	_assert_eq(session.get_forged_equipment_count(), 1, "錬成装備が重複しない")


func _test_actor_equip_consistency_and_gold() -> void:
	print("[4] 味方リセット/引き継ぎ・装備整合性・所持金初期化")
	var session := _create_fixture()
	session.system_db.reset_gold_on_new_game_plus = true
	session.gold = 9999
	session.add_equipment("eq_reset", 1)
	session.add_equipment("eq_keep", 1)
	session.equip_from_inventory(0, "weapon", "eq_reset")
	session.equip_from_inventory(0, "armor", "eq_keep")
	var fg := session.grant_forged_equipment("eq_forged", 12, 0)
	var fg_id := str(fg["instance_id"])
	session.equip_forged_instance(1, "weapon", fg_id) # 初期化味方に錬成装備を装着

	session.execute_new_game_plus_reset()
	_assert_eq(session.gold, 0, "所持金初期化ONで0")
	_assert_eq(session.party[0].get_level(), 10, "引継味方はLv10維持")
	_assert_eq(session.party[1].get_level(), 1, "初期化味方はLv1へリセット")
	var eq0: Dictionary = session.party[0].get_equipped_items()
	_assert_true(not eq0.has("weapon"), "引継味方が装備していたreset=ON通常武器が安全解除")
	_assert_true(eq0.has("armor"), "引継味方が装備していたreset=OFF通常防具は維持")
	# 初期化味方が装備していた錬成装備も退避されており、復元で手元に戻る
	session.execute_new_game_plus_item_carryover()
	_assert_eq(session.get_forged_equipment_count(), 1, "初期化味方が装備していた錬成装備も欠落なく復元")
	_assert_eq(session.get_all_forged_instances()[0].equip_level, 12, "Lv12保持")


func _test_save_load_stash_and_legacy_compat() -> void:
	print("[5] 一時退避領域セーブ/ロード＆旧セーブ互換")
	var session := _create_fixture()
	session.add_item("it_keep", 3)
	session.grant_forged_equipment("eq_forged", 4, 0)
	session.execute_new_game_plus_reset()

	var summary := {
		"ng_plus_stash_items": session.ng_plus_stash_items.duplicate(true),
		"ng_plus_stash_equipments": session.ng_plus_stash_equipments.duplicate(true),
		"ng_plus_stash_forged_instances": session.ng_plus_stash_forged_instances.duplicate(true),
		"has_pending_ng_plus_item_carryover": session.has_pending_ng_plus_item_carryover,
	}
	var s2 := _create_fixture()
	s2.restore_ng_plus_stash_from_save(summary)
	_assert_true(s2.has_pending_ng_plus_item_carryover, "退避待ちフラグ復元")
	s2.execute_new_game_plus_item_carryover()
	_assert_eq(s2.get_item_count("it_keep"), 3, "ロード後アイテム引き継ぎ復元")
	_assert_eq(s2.get_forged_equipment_count(), 1, "ロード後錬成装備引き継ぎ復元")

	# 旧セーブ互換
	var s3 := _create_fixture()
	s3.restore_ng_plus_stash_from_save({})
	_assert_eq(s3.has_pending_ng_plus_item_carryover, false, "旧セーブ互換: 退避待ち=false")
	_assert_eq(s3.ng_plus_stash_items.size(), 0, "旧セーブ互換: 退避アイテム空")


func _test_editor_ui_generation() -> void:
	print("[6] エディタUI表示確認")
	var cmd_ed := MapEventCommandEditor.new()
	root.add_child(cmd_ed)
	await process_frame
	var cmds: Array = [
		MapEventCommand.create_default(MapEventCommand.TYPE_NG_PLUS_RESET),
		MapEventCommand.create_default(MapEventCommand.TYPE_NG_PLUS_ITEM_CARRYOVER),
	]
	cmd_ed.open_for_command_list("テスト", cmds, false, {})
	await process_frame
	_assert_true(cmds.size() == 2, "コマンドエディタで周回コマンド2種を表示可能")
	cmd_ed.hide()
	cmd_ed.queue_free()
	await process_frame
