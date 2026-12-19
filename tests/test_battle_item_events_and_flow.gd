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
		print("[PASS] %s (actual='%s')" % [label, actual])
	else:
		_failed += 1
		printerr("[FAIL] %s (actual='%s', expected='%s')" % [label, actual, expected])


func _initialize() -> void:
	print("=== 戦闘アイテム・イベント5種・戦闘テスト・タイトル/マップ/初期位置 総合テスト開始 ===")
	await _test_battle_item_command()
	await _test_event_commands_and_editor_filters()
	await _test_editor_battle_test_setup_ui()
	await _test_game_title_new_game_options_and_map_ui_visibility()
	await _test_system_db_initial_position()
	print("=== 結果: PASS=%d / FAIL=%d ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _find_button_by_prefix(parent: Node, prefix: String) -> Button:
	for ch in parent.get_children():
		if ch is Button:
			var btn := ch as Button
			if btn.text.begins_with(prefix) or str(btn.get_meta("display_text", "")).begins_with(prefix):
				return btn
	return null


func _test_battle_item_command() -> void:
	print("--- 1. 戦闘時アイテムコマンドUI & 実消費・回復効果テスト ---")
	var packed := load("res://core/scenes/battle/battle_test_scene.tscn") as PackedScene
	_assert_true(packed != null, "battle_test_scene.tscn を読み込める")
	if packed == null:
		return

	var ui := packed.instantiate()
	ui.auto_start_test_battle = false
	root.add_child(ui)
	await process_frame

	var session := MapRuntimeSession.new()
	session.initialize_from_databases(false)
	session.add_party_member("hero_warrior", true)
	session.add_item("item_potion", 2)
	var hero := session.party[0]
	hero.apply_damage(80)
	var hp_before := hero.get_current_hp()

	ui.controller.battle_manager.auto_finish_presentation = true
	ui.start_event_battle(session, PackedStringArray(["enemy_sandbag"]), true, false, {})
	ui.controller.battle_manager.atb_speed_scale = 20.0
	for _i in range(120):
		await process_frame
		if ui._active_player_id >= 0:
			break

	_assert_true(ui._active_player_id >= 0, "プレイヤーのコマンド入力が開いた")

	# スキル一覧には ACTION_TYPE_ITEM が表示されないこと
	var skill_btn := _find_button_by_prefix(ui.command_buttons_box, "スキル")
	if skill_btn != null:
		skill_btn.pressed.emit()
		await process_frame
		var potion_in_skill := _find_button_by_prefix(ui._skill_item_grid, "ポーション")
		_assert_true(potion_in_skill == null, "スキル一覧にアイテム種別のポーションが表示されない")
		var back_btn: Button = ui._skill_item_back_btn
		if back_btn != null:
			back_btn.pressed.emit()
			await process_frame

	# アイテム一覧にポーションが表示され、2段階クリックで使用するとHP回復＆所持数減少すること
	var item_btn := _find_button_by_prefix(ui.command_buttons_box, "アイテム")
	_assert_true(item_btn != null, "メインコマンドに「アイテム」ボタンが存在する")
	if item_btn != null:
		item_btn.pressed.emit()
		await process_frame
		var potion_btn := _find_button_by_prefix(ui._skill_item_grid, "ポーション")
		var potion_disp := str(potion_btn.get_meta("display_text", "")) if potion_btn != null else ""
		_assert_true(potion_btn != null and potion_disp.contains("所持:2"), "アイテム一覧に「ポーション (所持:2)」が表示される")
		if potion_btn != null:
			potion_btn.pressed.emit() # 1回目：カーソル移動＆説明更新
			await process_frame
			_assert_eq_int(session.get_item_count("item_potion"), 2, "1回目クリック時はカーソル合わせのみで消費しない")
			potion_btn.pressed.emit() # 2回目：対象選択リストへ遷移
			await process_frame
			_assert_eq_int(session.get_item_count("item_potion"), 2, "対象選択遷移時点ではまだポーションを消費しない")
			var tgt_list: Node = ui.get("_target_list")
			if tgt_list != null and not tgt_list.get_buttons().is_empty():
				var tbtn: Button = tgt_list.get_buttons()[0] as Button
				tbtn.pressed.emit() # 対象1回目：選択のみ
				await process_frame
				_assert_eq_int(session.get_item_count("item_potion"), 2, "対象1回目クリック時は消費しない")
				tbtn.pressed.emit() # 対象2回目：決定・使用
			for _i in range(30):
				await process_frame
				if session.get_item_count("item_potion") == 1:
					break
			_assert_eq_int(session.get_item_count("item_potion"), 1, "2回目クリック(決定)でポーション所持数が2->1に消費される")
			_assert_true(hero.get_current_hp() > hp_before, "ポーション使用でHPが回復した")

	ui.queue_free()
	await process_frame


func _test_event_commands_and_editor_filters() -> void:
	print("--- 2. イベントコマンド5種 (Lv/EXP/アイテム/装備/スキル) & エディタ選択肢フィルタテスト ---")
	var session := MapRuntimeSession.new()
	session.initialize_from_databases(false)
	session.add_party_member("hero_warrior", true)
	session.add_party_member("hero_mage", true)
	var warrior := session.party[0]
	var mage := session.party[1]
	var w_init_lv := warrior.get_level()
	var m_init_lv := mage.get_level()

	# (A) レベル増減（単体アップ＆全体ダウン）
	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_CHANGE_LEVEL,
		"target_scope": "actor",
		"actor_id": "hero_warrior",
		"operation": "add",
		"operand_type": "const",
		"amount": 3,
	}, session)
	_assert_eq_int(warrior.get_level(), w_init_lv + 3, "レベル増減(単体+3)が反映される")
	_assert_eq_int(mage.get_level(), m_init_lv, "単体指定時は他メンバーのレベルが変わらない")

	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_CHANGE_LEVEL,
		"target_scope": "all",
		"operation": "sub",
		"operand_type": "const",
		"amount": 100,
	}, session)
	_assert_eq_int(warrior.get_level(), 1, "レベル増減(全体-100)でLv1下限クランプされる")
	_assert_eq_int(mage.get_level(), 1, "レベル増減(全体-100)で2人目もLv1になる")

	# (B) 経験値増減（増加でレベルアップ、減少でレベルダウン）
	var req1 := warrior.get_required_exp_for_next_level()
	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_CHANGE_EXP,
		"target_scope": "actor",
		"actor_id": "hero_warrior",
		"operation": "add",
		"operand_type": "const",
		"amount": req1 + 5,
	}, session)
	_assert_eq_int(warrior.get_level(), 2, "経験値増加でLv1->Lv2にレベルアップする")
	_assert_eq_int(warrior.get_experience(), 5, "余剰経験値が引き継がれる")

	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_CHANGE_EXP,
		"target_scope": "actor",
		"actor_id": "hero_warrior",
		"operation": "sub",
		"operand_type": "const",
		"amount": 10,
	}, session)
	_assert_eq_int(warrior.get_level(), 1, "経験値減少によりLv2->Lv1へレベルダウンする")
	_assert_true(warrior.get_experience() > 0, "レベルダウン後の端数経験値が正しく算出される")

	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_CHANGE_EXP,
		"target_scope": "actor",
		"actor_id": "hero_warrior",
		"operation": "sub",
		"operand_type": "const",
		"amount": 999999,
	}, session)
	_assert_eq_int(warrior.get_level(), 1, "過剰な経験値減少でもLv1未満にならない")
	_assert_eq_int(warrior.get_experience(), 0, "過剰な経験値減少でLv1・経験値0で下限クランプされる")

	# (C) アイテム増減 & 装備増減
	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_CHANGE_ITEM,
		"item_id": "item_potion",
		"operation": "add",
		"operand_type": "const",
		"amount": 4,
	}, session)
	_assert_eq_int(session.get_item_count("item_potion"), 4, "アイテム増減(+4)が反映される")

	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_CHANGE_ITEM,
		"item_id": "item_potion",
		"operation": "sub",
		"operand_type": "const",
		"amount": 2,
	}, session)
	_assert_eq_int(session.get_item_count("item_potion"), 2, "アイテム増減(-2)が反映される")

	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_CHANGE_EQUIPMENT,
		"equipment_id": "weapon_iron_sword",
		"operation": "add",
		"operand_type": "const",
		"amount": 3,
	}, session)
	_assert_eq_int(session.get_equipment_count("weapon_iron_sword"), 3, "装備増減(+3)が反映される")

	# (D) スキル増減（習得・忘却＋再同期維持）
	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_CHANGE_SKILL,
		"target_scope": "actor",
		"actor_id": "hero_warrior",
		"operation": "add",
		"skill_id": "fireball",
	}, session)
	var has_fireball := false
	for sk: SkillData in warrior.get_skills():
		if sk != null and sk.skill_id == "fireball":
			has_fireball = true
			break
	_assert_true(has_fireball, "スキル増減(覚える)でアクティブスキル fireball を習得する")

	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_CHANGE_SKILL,
		"target_scope": "actor",
		"actor_id": "hero_warrior",
		"operation": "remove",
		"skill_id": "power_slash",
	}, session)
	var has_power_slash := false
	for sk: SkillData in warrior.get_skills():
		if sk != null and sk.skill_id == "power_slash":
			has_power_slash = true
			break
	_assert_true(not has_power_slash, "スキル増減(忘れる)で元から覚えていた power_slash を忘却する")

	# レベルアップしてもイベントで覚えた/忘れた状態が維持されること
	session.change_level_targets("actor", "hero_warrior", 1)
	var still_fireball := false
	var still_no_ps := true
	for sk: SkillData in warrior.get_skills():
		if sk != null and sk.skill_id == "fireball":
			still_fireball = true
		if sk != null and sk.skill_id == "power_slash":
			still_no_ps = false
	_assert_true(still_fireball and still_no_ps, "レベル変動によるスキル再同期後もイベント習得・忘却状態が維持される")

	# (E) MapEventCommandEditor 選択肢フィルタ検証
	var cmd_editor := MapEventCommandEditor.new()
	root.add_child(cmd_editor)
	await process_frame
	cmd_editor._load_editor_databases()

	var item_opts := cmd_editor._build_item_options()
	var item_only_ok := not item_opts.is_empty()
	for io in item_opts:
		var sk := cmd_editor._skill_db.get_skill_by_id(str(io["id"]))
		if sk == null or sk.action_type != BattleAction.ACTION_TYPE_ITEM:
			item_only_ok = false
			break
	_assert_true(item_only_ok, "アイテム増減の選択肢には ACTION_TYPE_ITEM のスキルのみ含まれる")

	var sk_opts := cmd_editor._build_learnable_skill_options()
	var skill_filter_ok := not sk_opts.is_empty()
	var saw_passive := false
	var saw_active := false
	for so in sk_opts:
		var sk := cmd_editor._skill_db.get_skill_by_id(str(so["id"]))
		if sk == null or sk.action_type == BattleAction.ACTION_TYPE_ITEM:
			skill_filter_ok = false
			break
		if sk.action_type == BattleAction.ACTION_TYPE_PASSIVE:
			saw_passive = true
		else:
			saw_active = true
	_assert_true(skill_filter_ok and saw_active and saw_passive, "スキル増減の選択肢にはアクティブ/パッシブのみ含まれアイテムは除外される")

	cmd_editor.queue_free()
	await process_frame


func _test_editor_battle_test_setup_ui() -> void:
	print("--- 3. エディターの戦闘テスト設定UI (味方/レベル/装備/敵グループ選択) テスト ---")
	var packed := load("res://core/scenes/battle/battle_test_scene.tscn") as PackedScene
	var ui := packed.instantiate()
	ui.auto_start_test_battle = true
	root.add_child(ui)
	await process_frame

	_assert_true(ui._test_setup_overlay != null and ui._test_setup_overlay.visible, "戦闘テスト起動時はいきなり戦闘開始せず条件設定オーバーレイが表示される")
	_assert_eq_int(ui.controller.battle_manager.get_current_state(), BattleManager.BATTLE_STATE_IDLE, "条件設定中はまだ戦闘が開始されていない")
	_assert_true(ui._test_ally_rows.size() >= 2, "味方選択行が構築されている")
	_assert_true(ui._test_troop_entries.size() >= 1, "敵グループ選択肢が構築されている")

	# 1人目のみチェックON・Lv10に変更・2人目OFFにして戦闘開始
	if ui._test_ally_rows.size() >= 2:
		(ui._test_ally_rows[0]["check"] as CheckBox).button_pressed = true
		(ui._test_ally_rows[0]["lv_spin"] as SpinBox).value = 10
		(ui._test_ally_rows[1]["check"] as CheckBox).button_pressed = false
		ui._test_troop_opt.select(0)
		ui._on_confirm_test_setup()
		await process_frame

		_assert_true(not ui._test_setup_overlay.visible, "戦闘開始確定後に設定オーバーレイが閉じる")
		var states: Array[BattlerState] = ui.controller.battle_manager.get_all_battler_states()
		var player_states: Array[BattlerState] = []
		var enemy_states: Array[BattlerState] = []
		for st in states:
			if st.get_team() == BattleManager.BATTLE_TEAM_PLAYER:
				player_states.append(st)
			else:
				enemy_states.append(st)
		_assert_eq_int(player_states.size(), 1, "選択した1人の味方のみが戦闘に参加している")
		if not player_states.is_empty():
			_assert_eq_int(player_states[0].get_level(), 10, "設定したレベル (Lv.10) が戦闘へ反映されている")
		var first_troop := ui._test_troop_entries[0].get("troop", null) as EnemyTroopData
		if first_troop != null:
			_assert_eq_int(enemy_states.size(), first_troop.get_initial_spawn_enemy_ids().size(), "選択した敵グループの敵数のみが出現している")

	ui.queue_free()
	await process_frame


func _test_game_title_new_game_options_and_map_ui_visibility() -> void:
	print("--- 4. ゲーム側タイトル ニューゲーム全入手選択 & マップ画面UI非表示/マップテスト維持 テスト ---")
	var title_packed := load("res://core/scenes/title/game_title_scene.tscn") as PackedScene
	var title_node := title_packed.instantiate()
	root.add_child(title_node)
	await process_frame

	_assert_true(title_node._new_game_dialog != null, "ゲーム側タイトルにニューゲーム確認ダイアログが存在する")
	title_node._start_new_game_with_options(true)
	var sess_all := GameSessionManager.get_or_create_session()
	_assert_true(not sess_all.inventory_items.is_empty() and not sess_all.inventory_equipments.is_empty(), "「全部入手して開始」でアイテム・装備を全入手する")

	title_node._start_new_game_with_options(false)
	var sess_none := GameSessionManager.get_or_create_session()
	_assert_true(sess_none.inventory_items.is_empty() and sess_none.inventory_equipments.is_empty(), "「入手せず開始」で初期アイテム・装備が空になる")

	title_node.queue_free()
	await process_frame

	# ゲーム側タイトル経由時のマップ画面上部UI非表示確認
	GameSessionManager.launched_from_game_title = true
	var map_packed := load("res://core/scenes/map/map_prototype_scene.tscn") as PackedScene
	var map_game := map_packed.instantiate()
	root.add_child(map_game)
	await process_frame

	_assert_true(not map_game.chip_label.visible and not map_game.chip_select_opt.visible, "ゲーム起動時は上部キャラチップ切り替えUIが非表示")
	_assert_true(not map_game.menu_btn.visible, "ゲーム起動時は上部「メニュー (Esc)」ボタンが非表示")
	_assert_true(not map_game.editor_btn.visible, "ゲーム起動時は上部「マップ・通行エディター」ボタンが非表示")
	_assert_true(not map_game.back_btn.visible, "ゲーム起動時は上部「ゲームタイトルへ」ボタンが非表示")
	_assert_true(map_game.btn_touch_menu.visible, "ゲーム起動時も右下メニュー仮想パッドは表示されている")

	map_game.queue_free()
	await process_frame

	# マップテスト時は従来通りすべて表示されること
	GameSessionManager.launched_from_game_title = false
	var map_test := map_packed.instantiate()
	root.add_child(map_test)
	await process_frame

	_assert_true(map_test.chip_select_opt.visible and map_test.menu_btn.visible and map_test.editor_btn.visible and map_test.back_btn.visible, "マップテスト起動時は上部UIが従来通りすべて表示される")

	map_test.queue_free()
	await process_frame


func _test_system_db_initial_position() -> void:
	print("--- 5. システムDB プレイヤー初期位置設定 & マップ位置ピッカーUIテスト ---")
	var session := MapRuntimeSession.new()
	session.initialize_from_databases(false)
	var test_map := MapData.new()
	test_map.map_id = "map_2"
	test_map.width = 20
	test_map.height = 20
	test_map.player_start_pos = Vector2i(1, 2)

	session.system_db.start_map_id = "map_2"
	session.system_db.start_pos_x = 12
	session.system_db.start_pos_y = 15
	_assert_eq_str(session.resolve_initial_start_map_id(), "map_2", "システムDBの start_map_id が優先解決される")
	var resolved_pos := session.get_initial_player_start_pos(test_map)
	_assert_true(resolved_pos == Vector2i(12, 15), "システムDBの start_pos_x/y が初期位置として解決される")

	var editor_packed := load("res://editor/scenes/database_editor_scene.tscn") as PackedScene
	var editor := editor_packed.instantiate()
	root.add_child(editor)
	await process_frame

	editor._rebuild_system_detail()
	await process_frame
	var found_pick_btn := false
	var stack: Array[Node] = [editor._system_detail_box]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Button and (n as Button).text.contains("マップを見ながら指定"):
			found_pick_btn = true
			break
		for ch in n.get_children():
			stack.append(ch)
	_assert_true(found_pick_btn, "システムDB画面に「マップを見ながら指定...」ボタンが存在する")

	editor.queue_free()
	await process_frame
