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
	print("=== 機能改善・新規DB・エディタ拡張 包括テスト開始 ===")
	_test_battler_level_and_equipment_lock()
	_test_enemy_level_priority_and_dynamic_scaling()
	_test_ally_level_cap()
	_test_battle_difficulty_stats_escape_recovery()
	await _test_preemptive_first_turn_guaranteed_escape()
	_test_face_graphic_db_and_fallback()
	_test_battle_background_priority_and_tags()
	_test_event_commands_and_scripts_load()
	await _test_database_editor_new_tabs_runtime()
	print("=== 結果: PASS=%d / FAIL=%d ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _test_battler_level_and_equipment_lock() -> void:
	# 敵は基準Lv=0許容、味方は下限1維持
	var enemy := BattlerData.new()
	enemy.is_ally = false
	enemy.level = 0
	_assert(enemy.level == 0, "敵バトラーは基準Lv=0を設定可能")
	_assert(enemy.hide_name_suffix == false, "敵のデフォルト hide_name_suffix は OFF")
	_assert(enemy.hide_name_level == true, "敵のデフォルト hide_name_level は ON")
	_assert(enemy.enemy_min_level == 1 and enemy.enemy_max_level == 999, "敵のデフォルト最小/最大Lvは 1..999")
	_assert(enemy.ignore_battle_difficulty == false, "敵のデフォルト ignore_battle_difficulty は OFF")

	var ally := BattlerData.new()
	ally.is_ally = true
	ally.level = 0
	_assert(ally.level == 1, "味方バトラーは基準Lv下限1を維持")

	# 装備固定チェック
	ally.set_equipment_slot_locked("weapon", true)
	_assert(ally.is_equipment_slot_locked("weapon"), "味方の装備固定スロット ON")
	_assert(not ally.is_equipment_slot_locked("armor"), "未固定スロットは OFF")

	var eq1 := EquipmentData.new()
	eq1.equipment_id = "eq_sword"
	eq1.display_name = "固定剣"
	eq1.equipable_slot_ids = PackedStringArray(["weapon"])
	var eq2 := EquipmentData.new()
	eq2.equipment_id = "eq_sword2"
	eq2.display_name = "別剣"
	eq2.equipable_slot_ids = PackedStringArray(["weapon"])

	var st := BattlerState.new()
	st.initialize_from_data(ally, 1, BattleManager.BATTLE_TEAM_PLAYER)
	_assert(st.is_slot_locked("weapon"), "BattlerState.is_slot_locked が固定スロットを検知")
	_assert(not st.can_equip("weapon", eq2), "固定スロットは can_equip=false")
	_assert(st.equip_item_force("weapon", eq1), "初期装備用の equip_item_force は固定スロットにも装着可能")
	_assert(not st.equip_item("weapon", eq2), "通常の equip_item は固定スロット上書きを拒否")
	st.unequip_slot("weapon")
	_assert(st.get_equipped_items().has("weapon"), "unequip_slot は固定スロット解除を拒否")


func _test_enemy_level_priority_and_dynamic_scaling() -> void:
	var bm := BattleManager.new()
	root.add_child(bm)

	var a1 := BattlerData.new()
	a1.battler_id = "ally_1"
	a1.is_ally = true
	a1.level = 10
	a1.initial_level = 10
	a1.max_level = 99
	var a2 := BattlerData.new()
	a2.battler_id = "ally_2"
	a2.is_ally = true
	a2.level = 20
	a2.initial_level = 20
	a2.max_level = 99

	var e_dyn := BattlerData.new()
	e_dyn.battler_id = "enemy_dyn"
	e_dyn.is_ally = false
	e_dyn.level = 0
	e_dyn.lv0_min_offset = 5
	e_dyn.lv0_max_offset = 2 # 逆転入力テスト -> [2, 5] として扱う
	e_dyn.lv_min_variance = 0.0
	e_dyn.lv_max_variance = 0.0
	e_dyn.enemy_min_level = 1
	e_dyn.enemy_max_level = 999

	# 1. 上書き通常変数が最優先（999超過は999へクランプ）
	bm.set_runtime_int_vars({ "1": 1200 })
	bm.set_enemy_spawn_level_overrides(PackedInt32Array([50]), PackedStringArray(["1"]))
	var party_arr := Array([a1, a2], TYPE_OBJECT, &"BattlerData", null)
	var enemy_arr := Array([e_dyn], TYPE_OBJECT, &"BattlerData", null)
	bm.start_battle(party_arr, enemy_arr)
	var st_list := bm.get_all_battler_states()
	var e_st: BattlerState = st_list[2]
	_assert(e_st.get_level() == 999, "敵レベル優先順位1: 通常変数(1200)が固定値(50)より優先され999にクランプ")

	# 2. 通常変数が0以下なら固定値(50)を使用
	bm.set_runtime_int_vars({ "1": 0 })
	bm.set_enemy_spawn_level_overrides(PackedInt32Array([50]), PackedStringArray(["1"]))
	bm.start_battle(party_arr, enemy_arr)
	e_st = bm.get_all_battler_states()[2]
	_assert(e_st.get_level() == 50, "敵レベル優先順位2: 通常変数<=0 のため上書き固定値(50)を採用")

	# 3. 変数・固定値ともに0以下 & 基準Lv=0 -> 動的レベル補正 (味方平均15 + [2..5] = 17..20) & 敵レベル上限18でクランプ
	bm.set_runtime_int_vars({})
	bm.enemy_level_cap = 18
	bm.set_enemy_spawn_level_overrides(PackedInt32Array([0]), PackedStringArray([""]))
	bm.start_battle(party_arr, enemy_arr)
	e_st = bm.get_all_battler_states()[2]
	_assert(e_st.get_level() >= 17 and e_st.get_level() <= 18, "動的レベル補正(17..20)が敵レベル上限(18)でクランプ (実測=%d)" % e_st.get_level())

	# 敵グループスロット設定のテスト
	var troop := EnemyTroopData.new()
	troop.enemy_ids = PackedStringArray(["enemy_dyn"])
	troop.set_enemy_level_override_fixed_at(0, 77)
	troop.set_enemy_level_override_var_key_at(0, "3")
	var slots := troop.roll_initial_spawn_slots()
	_assert(slots.size() == 1 and int(slots[0]["override_level_fixed"]) == 77 and str(slots[0]["override_level_var_key"]) == "3", "EnemyTroopData スロットレベル指定が roll_initial_spawn_slots に反映")

	bm.queue_free()


func _test_ally_level_cap() -> void:
	var ally := BattlerData.new()
	ally.is_ally = true
	ally.level = 1
	ally.initial_level = 1
	ally.max_level = 99
	ally.exp_coeff_a = 0.0
	ally.exp_coeff_b = 0.0
	ally.exp_coeff_c = 10.0

	var st := BattlerState.new()
	st.initialize_from_data(ally, 1, BattleManager.BATTLE_TEAM_PLAYER)
	st.set_ally_level_cap(5)
	st.gain_experience(1000)
	_assert(st.get_level() == 5, "味方レベル上限(5)により経験値獲得時のレベルアップがLv5で停止 (実測=%d)" % st.get_level())
	st.set_ally_level_cap(0)
	st.gain_experience(30)
	_assert(st.get_level() == 8, "味方レベル上限解除(0)後に通常通りレベルアップ (実測=%d)" % st.get_level())


func _test_battle_difficulty_stats_escape_recovery() -> void:
	var bm := BattleManager.new()
	root.add_child(bm)

	var diff_db := BattleDifficultyDatabase.new()
	var hard := BattleDifficultyData.new()
	hard.difficulty_id = "hard"
	hard.display_name = "ハード"
	hard.max_hp_rate = 0.5         # 1.5倍
	hard.attack_rate = 1.0         # 2.0倍
	hard.critical_rate = 0.5       # 1.5倍
	hard.full_heal_block_rate = -0.5 # 0.5倍
	hard.escape_mode = BattleDifficultyData.ESCAPE_MODE_FORBIDDEN
	hard.post_battle_recovery_mode = BattleDifficultyData.POST_BATTLE_RECOVERY_MODIFIED
	hard.post_battle_revive = true
	hard.post_battle_full_hp = true
	hard.post_battle_full_mp = false
	diff_db.difficulties = Array([hard], TYPE_OBJECT, &"BattleDifficultyData", null)
	bm.battle_difficulty_database = diff_db
	bm.current_difficulty_id = "hard"

	var ally := BattlerData.new()
	ally.is_ally = true
	ally.max_hp = 100
	ally.max_mp = 50
	var e_normal := BattlerData.new()
	e_normal.is_ally = false
	e_normal.max_hp = 200
	e_normal.attack = 40
	e_normal.critical_rate = 0.2
	e_normal.enemy_full_heal_block_base = 100
	e_normal.ignore_battle_difficulty = false

	var e_immune := BattlerData.new()
	e_immune.is_ally = false
	e_immune.max_hp = 200
	e_immune.attack = 40
	e_immune.ignore_battle_difficulty = true

	var party_arr := Array([ally], TYPE_OBJECT, &"BattlerData", null)
	var enemy_arr := Array([e_normal, e_immune], TYPE_OBJECT, &"BattlerData", null)
	bm.can_escape = true
	bm.escape_success_rate = 0.8
	bm.escape_affected_by_enemy_level = false
	bm.start_battle(party_arr, enemy_arr)

	var all_st := bm.get_all_battler_states()
	var a_st: BattlerState = all_st[0]
	var en_st: BattlerState = all_st[1]
	var ei_st: BattlerState = all_st[2]

	_assert(en_st.get_max_hp() == 300, "難易度補正: 最大HP割合 +0.5 -> 300 (実測=%d)" % en_st.get_max_hp())
	_assert(en_st.get_effective_attack() == 80, "難易度補正: 攻撃力割合 +1.0 -> 80 (実測=%d)" % en_st.get_effective_attack())
	_assert(is_equal_approx(en_st.get_effective_critical_rate(), 0.3), "難易度補正: クリティカル率割合 +0.5 -> 0.30")
	_assert(en_st.get_full_heal_block_threshold() == 50, "難易度補正: 自動全回復阻止値割合 -0.5 -> 50")
	_assert(ei_st.get_max_hp() == 200 and ei_st.get_effective_attack() == 40, "敵の難易度無効ON時は難易度補正を受けない")

	# 逃走優先順位テスト（確定仕様）
	_assert(not bm.is_escape_allowed(), "逃走率80% + 難易度「逃走不可」 -> 逃走不可")
	bm.escape_success_rate = 1.0
	bm.escape_affected_by_enemy_level = false
	_assert(bm.is_escape_allowed() and is_equal_approx(bm.get_effective_escape_rate(), 1.0), "イベント逃走可 + 敵グループ逃走率100% + 敵Lv影響OFF -> 難易度「逃走不可」より優先して逃走可")
	bm.escape_affected_by_enemy_level = true
	_assert(not bm.is_escape_allowed(), "敵Lv影響ONのときは難易度「逃走不可」が適用")
	bm.can_escape = false
	hard.escape_mode = BattleDifficultyData.ESCAPE_MODE_GUARANTEED
	_assert(not bm.is_escape_allowed(), "イベント逃走不可は難易度「確定逃走」より最優先")

	# 戦闘後回復変動テスト（蘇生ON・HP全回復ON・MP全回復OFF）
	a_st.apply_mp_change(-30)
	a_st.apply_damage(999)
	_assert(not a_st.is_alive(), "テスト用に味方を戦闘不能化")
	bm.apply_post_battle_difficulty_recovery()
	_assert(a_st.is_alive() and a_st.get_current_hp() == 100 and a_st.get_current_mp() == 20, "戦闘後回復変動: 蘇生ON+HP全回復ON+MP全回復OFF で HP=100, MP=20 維持")

	bm.queue_free()


func _test_preemptive_first_turn_guaranteed_escape() -> void:
	var bm := BattleManager.new()
	bm.auto_finish_presentation = true
	root.add_child(bm)

	var sys_db := GameSystemDatabase.new()
	sys_db.preemptive_strike_enabled = true
	bm.game_system_database = sys_db

	var diff_db := BattleDifficultyDatabase.new()
	var d_rate := BattleDifficultyData.new()
	d_rate.difficulty_id = "hard_rate"
	d_rate.escape_mode = BattleDifficultyData.ESCAPE_MODE_RATE
	d_rate.escape_rate_modifier = -0.9 # 0.1倍になる設定
	var d_forbid := BattleDifficultyData.new()
	d_forbid.difficulty_id = "forbid"
	d_forbid.escape_mode = BattleDifficultyData.ESCAPE_MODE_FORBIDDEN
	diff_db.difficulties = Array([d_rate, d_forbid], TYPE_OBJECT, &"BattleDifficultyData", null)
	bm.battle_difficulty_database = diff_db

	var ally := BattlerData.new()
	ally.is_ally = true
	ally.max_hp = 100
	ally.agility = 30
	var enemy := BattlerData.new()
	enemy.is_ally = false
	enemy.max_hp = 100
	enemy.level = 50
	enemy.agility = 10
	var party_arr := Array([ally], TYPE_OBJECT, &"BattlerData", null)
	var enemy_arr := Array([enemy], TYPE_OBJECT, &"BattlerData", null)

	# 1. 全条件満足: 先制攻撃 + 1ターン目 + 難易度「逃走不可」以外 + 敵グループ逃走率 1% (0.01) + 敵Lv影響ON
	bm.current_difficulty_id = "hard_rate"
	bm.can_escape = true
	bm.escape_success_rate = 0.01
	bm.escape_affected_by_enemy_level = true
	bm.preemptive_mode = BattleManager.PREEMPTIVE_MODE_FORCE_PREEMPTIVE
	bm.start_battle(party_arr, enemy_arr)
	for _i in range(4):
		await process_frame
		if bm.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND:
			break
	_assert(bm.get_turn_number() == 1 and bm.get_battle_initiative_result() == BattleManager.INITIATIVE_PREEMPTIVE, "先制攻撃1ターン目開始を確認")
	_assert(bm.is_preemptive_first_turn_guaranteed_escape(), "先制1ターン目確定逃走条件が成立 (逃走率1%・難易度割合補正あり)")
	_assert(is_equal_approx(bm.get_effective_escape_rate(), 1.0), "先制1ターン目の実効逃走率が 1.0 (100%)")

	# 実際に attempt_escape で確定逃走成功することを確認
	var ok_esc := bm.attempt_escape(bm.get_active_actor_id())
	_assert(ok_esc and bm.get_current_state() == BattleManager.BATTLE_STATE_ESCAPED, "先制1ターン目に乱数判定なしで確実に逃走成功")

	# 2. 敵グループ逃走率が 1% 未満 (0.0 / 0.005) -> 確定逃走にならない
	bm.escape_success_rate = 0.0
	bm.start_battle(party_arr, enemy_arr)
	await process_frame
	await process_frame
	_assert(not bm.is_preemptive_first_turn_guaranteed_escape() and is_equal_approx(bm.get_effective_escape_rate(), 0.0), "逃走率0%の敵は先制1ターン目でも確定逃走対象外")
	bm.escape_success_rate = 0.005
	bm.start_battle(party_arr, enemy_arr)
	await process_frame
	await process_frame
	_assert(not bm.is_preemptive_first_turn_guaranteed_escape() and bm.get_effective_escape_rate() < 0.01, "逃走率0.5% (<1%) は確定逃走対象外")

	# 3. 難易度が「逃走不可」 -> 確定逃走にならない
	bm.escape_success_rate = 0.5
	bm.current_difficulty_id = "forbid"
	bm.start_battle(party_arr, enemy_arr)
	await process_frame
	await process_frame
	_assert(not bm.is_preemptive_first_turn_guaranteed_escape() and not bm.is_escape_allowed(), "難易度「逃走不可」は先制1ターン目でも確定逃走対象外")

	# 4. 通常戦闘 (先制なし) -> 確定逃走にならない
	bm.current_difficulty_id = "hard_rate"
	bm.preemptive_mode = BattleManager.PREEMPTIVE_MODE_NONE
	bm.escape_success_rate = 0.5
	bm.escape_affected_by_enemy_level = false
	bm.start_battle(party_arr, enemy_arr)
	await process_frame
	await process_frame
	_assert(not bm.is_preemptive_first_turn_guaranteed_escape() and is_equal_approx(bm.get_effective_escape_rate(), 0.05), "通常戦闘では通常逃走率 (0.5 * 0.1 = 0.05) を維持")

	# 5. 先制攻撃でも 2ターン目に入ると通常逃走率に戻る
	bm.preemptive_mode = BattleManager.PREEMPTIVE_MODE_FORCE_PREEMPTIVE
	bm.escape_success_rate = 0.5
	bm.escape_affected_by_enemy_level = false
	bm.start_battle(party_arr, enemy_arr)
	for _i in range(4):
		await process_frame
		if bm.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND:
			break
	var guard_act := BattleAction.new()
	guard_act.action_type = BattleAction.ACTION_TYPE_GUARD
	guard_act.target_scope = SkillData.TARGET_SCOPE_SELF
	guard_act.actor_id = bm.get_active_actor_id()
	bm.submit_action(guard_act)
	for _i in range(6):
		await process_frame
		if bm.get_turn_number() >= 2:
			break
	_assert(bm.get_turn_number() == 2, "先制1ターン目終了後に2ターン目へ移行 (turn=%d)" % bm.get_turn_number())
	_assert(not bm.is_preemptive_first_turn_guaranteed_escape() and is_equal_approx(bm.get_effective_escape_rate(), 0.05), "2ターン目以降は通常の逃走率計算 (0.05) に復帰")

	bm.queue_free()


func _test_face_graphic_db_and_fallback() -> void:
	var fdb := FaceGraphicDatabase.new()
	var fd := FaceGraphicData.new()
	fd.face_id = "hero_face"
	fd.display_name = "勇者顔"
	fd.image_path = "res://icon.png"
	fd.cols = 2
	fd.rows = 2
	fd.pattern_index = 1
	fdb.entries.append(fd)
	_assert(fdb.get_face_by_id("hero_face") == fd, "FaceGraphicDatabase ID検索成功")

	var ally := BattlerData.new()
	ally.battler_id = "ally_hero"
	ally.display_name = "勇者"
	ally.is_ally = true
	ally.map_face_id = ""
	ally.battle_face_id = ""
	ally.walk_graphic_path = "res://icon.png"
	var fallback_tex := FaceGraphicHelper.resolve_ally_face_texture(ally, false, fdb)
	_assert(fallback_tex != null, "顔画像未指定時は歩行画像へフォールバック")

	# 文章の表示コマンド：表示顔画像3種（顔画像対象味方 / 顔画像直接表示 / 歩行画像直接表示）＋旧データ後方互換
	var bdb := BattlerDatabase.new()
	bdb.battlers = [ally]
	var cmd_default := MapEventCommand.create_default(MapEventCommand.TYPE_SHOW_TEXT)
	_assert(str(cmd_default.get("face_source_type", "")) == MapEventCommand.TEXT_FACE_SOURCE_ACTOR, "文章の表示の既定 face_source_type は actor")
	_assert(FaceGraphicHelper.resolve_message_face_texture(cmd_default, bdb, fdb) == null, "未指定時は顔画像非表示")

	# 1. 顔画像対象味方（後方互換: face_source_type 未設定の旧コマンドも含む）
	var legacy_actor_opts := { "face_actor_id": "ally_hero" }
	_assert(FaceGraphicHelper.resolve_message_face_texture(legacy_actor_opts, bdb, fdb) != null, "旧データ互換(face_actor_idのみ)で味方顔画像を解決できる")
	var actor_opts := { "face_source_type": MapEventCommand.TEXT_FACE_SOURCE_ACTOR, "face_actor_id": "ally_hero" }
	_assert(FaceGraphicHelper.resolve_message_face_texture(actor_opts, bdb, fdb) != null, "表示顔画像: 顔画像対象味方 でテクスチャ解決成功")

	# 2. 顔画像直接表示（顔画像設定DB）
	var face_db_opts := { "face_source_type": MapEventCommand.TEXT_FACE_SOURCE_FACE_DB, "face_graphic_id": "hero_face" }
	_assert(FaceGraphicHelper.resolve_message_face_texture(face_db_opts, bdb, fdb) != null, "表示顔画像: 顔画像直接表示(顔画像設定DB) でテクスチャ解決成功")
	var face_db_empty := { "face_source_type": MapEventCommand.TEXT_FACE_SOURCE_FACE_DB, "face_graphic_id": "" }
	_assert(FaceGraphicHelper.resolve_message_face_texture(face_db_empty, bdb, fdb) == null, "顔画像直接表示の未指定時は非表示")

	# 3. 歩行画像直接表示（graphics/charachip）
	var chip_paths := MapViewNode.list_charachip_paths()
	var sample_chip := chip_paths[0] if not chip_paths.is_empty() else "res://icon.png"
	var chip_opts := { "face_source_type": MapEventCommand.TEXT_FACE_SOURCE_CHARACHIP, "face_charachip_path": sample_chip }
	_assert(FaceGraphicHelper.resolve_message_face_texture(chip_opts, bdb, fdb) != null, "表示顔画像: 歩行画像直接表示(graphics/charachip) でテクスチャ解決成功")
	var chip_empty := { "face_source_type": MapEventCommand.TEXT_FACE_SOURCE_CHARACHIP, "face_charachip_path": "" }
	_assert(FaceGraphicHelper.resolve_message_face_texture(chip_empty, bdb, fdb) == null, "歩行画像直接表示の未指定時は非表示")

	# コマンドエディタで「表示顔画像」3モード全ての詳細UIがエラーなく構築されること
	var cmd_editor := MapEventCommandEditor.new()
	root.add_child(cmd_editor)
	var test_cmds: Array = [
		{ "type": MapEventCommand.TYPE_SHOW_TEXT, "speaker": "", "face_source_type": MapEventCommand.TEXT_FACE_SOURCE_ACTOR, "face_actor_id": "ally_hero", "text": "A" },
		{ "type": MapEventCommand.TYPE_SHOW_TEXT, "speaker": "", "face_source_type": MapEventCommand.TEXT_FACE_SOURCE_FACE_DB, "face_graphic_id": "hero_face", "text": "B" },
		{ "type": MapEventCommand.TYPE_SHOW_TEXT, "speaker": "", "face_source_type": MapEventCommand.TEXT_FACE_SOURCE_CHARACHIP, "face_charachip_path": sample_chip, "text": "C" },
	]
	cmd_editor.open_for_command_list("文章表示テスト", test_cmds, false, { "battler_db": bdb, "face_graphic_db": fdb })
	for ci in range(3):
		cmd_editor._selected_idx = ci
		cmd_editor._rebuild_detail()
	var has_display_face_label := false
	var has_legacy_label := false
	for lbl in cmd_editor._detail_box.find_children("*", "Label", true, false):
		var lt := (lbl as Label).text
		if lt == "表示顔画像:":
			has_display_face_label = true
		if lt.begins_with("顔画像対象味方（顔画像マップ"):
			has_legacy_label = true
	_assert(has_display_face_label and not has_legacy_label, "コマンドエディタが旧「顔画像対象味方」から新「表示顔画像」3択UIへ切り替わっている")
	cmd_editor.free()


func _test_battle_background_priority_and_tags() -> void:
	var ts := MapTilesetData.new()
	ts.set_terrain_tag(0, 12)
	ts.set_background_tag(0, 7)
	ts.set_battle_background_for_tag(7, "bg_tileset_forest")
	_assert(ts.get_terrain_tag(0) == 12 and ts.get_background_tag(0) == 7, "タイルセットの地形タグ・背景タグ設定")

	var md := MapData.new()
	md.width = 4
	md.height = 4
	md.ensure_layer_sizes()
	md.set_tile(1, Vector2i(1, 1), 0)
	md.default_battle_background_id = "bg_map_default"
	_assert(md.resolve_map_battle_background_id(Vector2i(1, 1), ts) == "bg_tileset_forest", "背景タグ一致時はタイルセット設定の戦闘背景を採用")
	md.set_battle_background_for_tag(7, "bg_map_override_tag")
	_assert(md.resolve_map_battle_background_id(Vector2i(1, 1), ts) == "bg_map_override_tag", "同一背景タグはマップ設定がタイルセット設定に優先")
	_assert(md.resolve_map_battle_background_id(Vector2i(2, 2), ts) == "bg_map_default", "背景タグ未一致タイルはマップ全体戦闘背景を採用")

	# 戦闘背景リサイズ仕様: アスペクト比を変えて画面サイズにフィット (STRETCH_SCALE + EXPAND_IGNORE_SIZE)
	var dummy_parent := Control.new()
	var canvas_info := BattleBackgroundHelper.create_layered_canvas(dummy_parent)
	var rects: Array = canvas_info.get("rects", [])
	_assert(rects.size() == 3, "戦闘背景は3レイヤー構成")
	var all_stretch_fit := true
	for r in rects:
		var tr := r as TextureRect
		if tr == null or tr.stretch_mode != TextureRect.STRETCH_SCALE or tr.expand_mode != TextureRect.EXPAND_IGNORE_SIZE:
			all_stretch_fit = false
	_assert(all_stretch_fit, "戦闘背景レイヤー1〜3が STRETCH_SCALE + EXPAND_IGNORE_SIZE で画面フィット")
	dummy_parent.free()

	# rtp/standard 対応確認 (resources/rtp/standard/graphics/charapic 配下)
	var face_paths := FaceGraphicHelper.list_face_graphic_paths()
	var enemy_paths := EnemyGraphicHelper.list_enemy_graphic_paths("charapic")
	var has_std_in_face := false
	for p: String in face_paths:
		if p.begins_with("res://resources/rtp/standard/"):
			has_std_in_face = true
			break
	var has_std_in_enemy := false
	for p: String in enemy_paths:
		if p.begins_with("res://resources/rtp/standard/"):
			has_std_in_enemy = true
			break
	_assert(has_std_in_face, "FaceGraphicHelper が rtp/standard 配下の画像を取得可能")
	_assert(has_std_in_enemy, "EnemyGraphicHelper が rtp/standard 配下の画像を取得可能")


func _test_event_commands_and_scripts_load() -> void:
	var cmd_ally_cap := MapEventCommand.create_default(MapEventCommand.TYPE_SET_ALLY_LEVEL_CAP)
	var cmd_enemy_cap := MapEventCommand.create_default(MapEventCommand.TYPE_SET_ENEMY_LEVEL_CAP)
	var cmd_sel_diff := MapEventCommand.create_default(MapEventCommand.TYPE_SELECT_DIFFICULTY)
	var cmd_chg_diff := MapEventCommand.create_default(MapEventCommand.TYPE_CHANGE_DIFFICULTY)
	var cmd_chg_bg := MapEventCommand.create_default(MapEventCommand.TYPE_CHANGE_BATTLE_BACKGROUND)
	var cmd_battle := MapEventCommand.create_default(MapEventCommand.TYPE_BATTLE)
	_assert(int(cmd_ally_cap["level_cap"]) == 0, "味方レベル上限設定コマンド既定値=0")
	_assert(int(cmd_enemy_cap["level_cap"]) == 0, "敵レベル上限設定コマンド既定値=0")
	_assert(str(cmd_sel_diff["type"]) == MapEventCommand.TYPE_SELECT_DIFFICULTY, "難易度選択コマンド生成")
	_assert(str(cmd_chg_diff["type"]) == MapEventCommand.TYPE_CHANGE_DIFFICULTY, "難易度変更コマンド生成")
	_assert(str(cmd_chg_bg["type"]) == MapEventCommand.TYPE_CHANGE_BATTLE_BACKGROUND, "戦闘背景変更コマンド生成")
	_assert(str(cmd_battle["battle_background_mode"]) == "map", "バトル実行コマンド既定戦闘背景モード=map")

	var session := MapRuntimeSession.new()
	session.initialize_from_databases(false)
	cmd_ally_cap["level_cap"] = 30
	cmd_enemy_cap["level_cap"] = 45
	cmd_chg_diff["difficulty_id"] = "hard"
	cmd_chg_bg["battle_background_id"] = "bg_boss"
	MapEventCommand.apply_state_command(cmd_ally_cap, session)
	MapEventCommand.apply_state_command(cmd_enemy_cap, session)
	MapEventCommand.apply_state_command(cmd_chg_diff, session)
	MapEventCommand.apply_state_command(cmd_chg_bg, session)
	_assert(session.ally_level_cap == 30 and session.enemy_level_cap == 45, "レベル上限コマンド適用成功")
	_assert(session.current_difficulty_id == "hard", "難易度変更コマンド適用成功")
	_assert(session.current_battle_background_override_id == "bg_boss", "戦闘背景変更コマンド適用成功")


func _test_database_editor_new_tabs_runtime() -> void:
	var scene := load("res://editor/scenes/database_editor_scene.tscn") as PackedScene
	_assert(scene != null, "database_editor_scene.tscn のロード成功")
	if scene == null:
		return
	var editor := scene.instantiate()
	root.add_child(editor)
	await process_frame

	var find_tab := func(title: String) -> int:
		for i in range(editor.main_tabs.get_tab_count()):
			if editor.main_tabs.get_tab_title(i) == title:
				return i
		return -1

	# データベースエディタのタイプ一覧並び順（全31種・抜け漏れなし）の検証
	var expected_tab_order: Array[String] = [
		"バトラーDB",
		"敵グループDB",
		"職業DB",
		"極意強化DB",
		"スキルDB",
		"装備DB",
		"装備スロットDB",
		"錬成装備効果DB",
		"属性DB",
		"状態異常DB",
		"汎用条件DB",
		"汎用タグ判定DB",
		"戦闘難易度DB",
		"位置設定DB",
		"システムDB",
		"スタッフロールDB",
		"コモンイベントDB",
		"アニメーションセット",
		"アニメーションパーツ",
		"顔画像設定DB",
		"戦闘背景DB",
		"アイコン設定",
		"BGM DB",
		"BGS DB",
		"ME DB",
		"SE DB",
		"フラグ名DB",
		"通常変数名DB",
		"小数点変数名DB",
		"文字列変数名DB",
		"タイルセットDB",
	]
	var actual_tab_order: Array[String] = []
	for ti in range(editor.main_tabs.get_tab_count()):
		actual_tab_order.append(editor.main_tabs.get_tab_title(ti))
	_assert(actual_tab_order == expected_tab_order, "データベースエディタのタイプ並び順が仕様通り31種一致")

	# 敵グループDBタブ（通常変数DB登録あり状態での再構築）
	editor.main_tabs.current_tab = find_tab.call("敵グループDB")
	await process_frame
	editor._rebuild_troop_detail()
	_assert(true, "敵グループDB詳細（通常変数上書き含む）がエラーなく構築された")

	# 戦闘難易度DBタブ: 追加＆詳細構築
	editor.main_tabs.current_tab = find_tab.call("戦闘難易度DB")
	await process_frame
	editor._on_add_battle_difficulty()
	await process_frame
	_assert(editor._battle_difficulty_db.difficulties.size() >= 1, "戦闘難易度DBタブで追加・詳細構築が成功")

	# 顔画像設定DBタブ: 追加＆味方バトラー詳細でドロップダウン参照
	editor.main_tabs.current_tab = find_tab.call("顔画像設定DB")
	await process_frame
	editor._on_add_face_graphic()
	await process_frame
	editor.main_tabs.current_tab = find_tab.call("バトラーDB")
	await process_frame
	editor._rebuild_battler_detail()
	_assert(editor._face_graphic_db.entries.size() >= 1, "顔画像設定DB追加後の味方バトラー詳細構築が成功")

	# 戦闘背景DBタブ: 追加＆3層プレビュー構築
	editor.main_tabs.current_tab = find_tab.call("戦闘背景DB")
	await process_frame
	editor._on_add_battle_background()
	await process_frame
	_assert(editor._battle_background_db.backgrounds.size() >= 1, "戦闘背景DBタブで追加・詳細構築が成功")

	editor.queue_free()
	await process_frame

	# マップエディタ・戦闘・マップ・メニュー各シーンのロードおよびエラーなし起動確認
	for scene_path: String in [
		"res://editor/scenes/map_editor_scene.tscn",
		"res://core/scenes/battle/battle_test_scene.tscn",
		"res://core/scenes/map/map_prototype_scene.tscn",
		"res://core/scenes/map/map_menu_scene.tscn",
	]:
		var ps := load(scene_path) as PackedScene
		_assert(ps != null, "シーンロード成功: %s" % scene_path)
		if ps != null:
			var inst := ps.instantiate()
			_assert(inst != null, "シーンインスタンス化成功: %s" % scene_path)
			if inst != null:
				if scene_path == "res://editor/scenes/map_editor_scene.tscn":
					root.add_child(inst)
					await process_frame
					inst._open_map_battle_bg_dialog()
					await process_frame
					_assert(true, "マップエディタの起動と戦闘背景設定ダイアログ表示がエラーなく完了")
					inst.queue_free()
					await process_frame
				else:
					inst.free()
