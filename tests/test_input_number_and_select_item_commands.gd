extends SceneTree

## マップイベントコマンド「数値入力の処理」「アイテム選択の処理」の検証テスト。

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


func _make_session(grant_all: bool = false) -> MapRuntimeSession:
	var session := MapRuntimeSession.new()
	session.initialize_from_databases(grant_all)
	return session


func _make_runner() -> MapEventRunner:
	var runner := MapEventRunner.new()
	root.add_child(runner)
	return runner


func _run_all() -> void:
	_test_definitions_and_helpers()
	await _test_input_number_runner()
	await _test_select_item_runner()
	await _test_editor_ui_smoke()


func _test_definitions_and_helpers() -> void:
	for t: String in [MapEventCommand.TYPE_INPUT_NUMBER, MapEventCommand.TYPE_SELECT_ITEM]:
		var found := false
		for entry: Dictionary in MapEventCommand.COMMAND_TYPE_LIST:
			if str(entry.get("type", "")) == t:
				found = true
				break
		_assert(found, "COMMAND_TYPE_LIST に %s が登録されている" % t)
		var def_cmd := MapEventCommand.create_default(t)
		_assert(str(def_cmd.get("type", "")) == t, "create_default(%s) の type が一致" % t)
		var summary := MapEventCommand.format_summary(def_cmd)
		_assert(not summary.begins_with("◆不明コマンド"), "format_summary(%s) が有効: %s" % [t, summary])

	_assert(MapEventCommand.clamp_number_input_digits(0) == 1, "桁数0が1にクランプされる")
	_assert(MapEventCommand.clamp_number_input_digits(13) == 12, "桁数13が12にクランプされる")
	_assert(MapEventCommand.clamp_number_input_digits(6) == 6, "桁数6が維持される")
	_assert(MapEventCommand.clamp_number_input_value(-5, 3) == 0, "負数が0にクランプされる")
	_assert(MapEventCommand.clamp_number_input_value(12345, 3) == 999, "3桁超過値が999にクランプされる")
	_assert(MapEventCommand.clamp_number_input_value(999999999999, 12) == 999999999999, "12桁最大値が維持される")

	var session := _make_session(false)
	var sk_db := SkillDatabase.new()
	var sk1 := SkillData.new()
	sk1.skill_id = "potion"
	sk1.display_name = "ポーション"
	sk1.action_type = BattleAction.ACTION_TYPE_ITEM
	var sk2 := SkillData.new()
	sk2.skill_id = "ether"
	sk2.display_name = "エーテル"
	sk2.action_type = BattleAction.ACTION_TYPE_ITEM
	var sk3 := SkillData.new()
	sk3.skill_id = "fire"
	sk3.display_name = "ファイア"
	sk3.action_type = BattleAction.ACTION_TYPE_SKILL_MAGIC
	sk_db.skills.assign([sk1, sk2, sk3])
	session.skill_db = sk_db
	session.inventory_items = {
		"potion": 3,
		"ether": 0,
		"raw_item": 2,
		"fire": 1,
	}
	var items := MapEventCommand.collect_selectable_items(session)
	_assert(items.size() == 2, "所持個数>0のアイテム2種のみ収集された: %d" % items.size())
	_assert(str(items[0]["id"]) == "potion" and str(items[0]["label"]) == "ポーション ×3", "DB登録アイテムの表示名・個数が正しい")
	_assert(str(items[1]["id"]) == "raw_item" and str(items[1]["label"]) == "raw_item ×2", "DB未登録アイテムがID補完された")


func _test_input_number_runner() -> void:
	var session := _make_session(false)
	var runner := _make_runner()
	await process_frame

	# 1. キーパッド入力（桁数制限あり）→ 決定 → 通常変数反映
	session.set_int_var("1", 0)
	var cmds_ok: Array = [
		{
			"type": MapEventCommand.TYPE_INPUT_NUMBER,
			"var_key": "1",
			"digits": 3,
			"prompt": "暗証番号を入力",
			"allow_cancel": true,
		},
	]
	runner.run_game_start_event(cmds_ok, session)
	await process_frame
	_assert(runner.is_showing_number_input(), "数値入力オーバーレイが表示されている")
	var keypad_node := runner._number_panel.find_child("*GridContainer*", true, false) as GridContainer
	if keypad_node != null and keypad_node.get_child_count() == 12:
		var first_kb := keypad_node.get_child(0) as Button
		_assert(first_kb != null and first_kb.focus_mode == Control.FOCUS_ALL, "数値入力キーパッドボタンは FOCUS_ALL で上下左右移動可能")
		_assert(runner._number_ok_btn.get_node_or_null(runner._number_ok_btn.focus_neighbor_top) == keypad_node.get_child(11), "決定ボタンの上キーで ⌫ ボタンへ移動できる")
		_assert(runner._number_cancel_btn.get_node_or_null(runner._number_cancel_btn.focus_neighbor_top) == keypad_node.get_child(9), "キャンセルボタンの上キーで C ボタンへ移動できる")
		_assert(runner._number_ok_btn.get_meta(&"system_cursor_se", true) == false and first_kb.get_meta(&"system_cursor_se", true) == false, "カーソル移動SEの二重鳴り防止メタが設定されている")
	runner._on_number_keypad_pressed("4")
	runner._on_number_keypad_pressed("2")
	runner._on_number_keypad_pressed("7")
	runner._on_number_keypad_pressed("9") # 3桁上限なので無視される
	_assert(runner._number_value_label.text == "427", "桁数上限(3)を超えて入力されない: %s" % runner._number_value_label.text)
	runner._finish_number_input(true)
	await process_frame
	_assert(not runner.is_showing_number_input(), "決定後に数値入力オーバーレイが閉じた")
	_assert(session.get_int_var("1") == 427, "通常変数[1]に427が代入された: %d" % session.get_int_var("1"))

	# 2. キャンセル時は通常変数を変更しない
	session.set_int_var("2", 55)
	var cmds_cancel: Array = [
		{
			"type": MapEventCommand.TYPE_INPUT_NUMBER,
			"var_key": "2",
			"digits": 12,
			"allow_cancel": true,
		},
	]
	runner.run_game_start_event(cmds_cancel, session)
	await process_frame
	runner._on_number_keypad_pressed("C")
	runner._on_number_keypad_pressed("9")
	runner._finish_number_input(false)
	await process_frame
	_assert(session.get_int_var("2") == 55, "キャンセル時に通常変数[2]が維持された: %d" % session.get_int_var("2"))

	# 3. allow_cancel=false ではキャンセル無効
	session.set_int_var("3", 123456789012)
	var cmds_no_cancel: Array = [
		{
			"type": MapEventCommand.TYPE_INPUT_NUMBER,
			"var_key": "3",
			"digits": 12,
			"allow_cancel": false,
		},
	]
	runner.run_game_start_event(cmds_no_cancel, session)
	await process_frame
	runner._finish_number_input(false)
	await process_frame
	_assert(runner.is_showing_number_input(), "allow_cancel=false でキャンセルが無視された")
	_assert(runner._number_ok_btn.get_node_or_null(runner._number_ok_btn.focus_neighbor_top) == runner._number_keypad_btns[10], "allow_cancel=false 時、決定ボタンの上キーで 0 ボタンへ移動できる")
	runner._finish_number_input(true)
	await process_frame
	_assert(session.get_int_var("3") == 123456789012, "12桁初期値がそのまま通常変数[3]に反映された: %d" % session.get_int_var("3"))

	runner.queue_free()
	await process_frame


func _test_select_item_runner() -> void:
	var session := _make_session(false)
	var runner := _make_runner()
	await process_frame

	# 1. 所持アイテム0種類 → 文字列変数に空文字代入して即終了
	session.set_string_var("1", "keep_before")
	var cmds_empty: Array = [
		{
			"type": MapEventCommand.TYPE_SELECT_ITEM,
			"var_key": "1",
			"allow_cancel": true,
		},
	]
	await runner.run_game_start_event(cmds_empty, session)
	_assert(session.get_string_var("1") == "", "所持アイテム0種で文字列変数[1]に空文字が代入された")

	# 2. アイテム選択 → 文字列変数にID代入
	var sk_db := SkillDatabase.new()
	var sk1 := SkillData.new()
	sk1.skill_id = "herb"
	sk1.display_name = "やくそう"
	sk1.action_type = BattleAction.ACTION_TYPE_ITEM
	var sk2 := SkillData.new()
	sk2.skill_id = "bomb"
	sk2.display_name = "ばくだん"
	sk2.action_type = BattleAction.ACTION_TYPE_ITEM
	sk_db.skills.assign([sk1, sk2])
	session.skill_db = sk_db
	session.inventory_items = { "herb": 4, "bomb": 1 }

	var cmds_pick: Array = [
		{
			"type": MapEventCommand.TYPE_SELECT_ITEM,
			"var_key": "1",
			"prompt": "渡すアイテムを選択",
			"allow_cancel": true,
		},
	]
	runner.run_game_start_event(cmds_pick, session)
	await process_frame
	_assert(runner.is_showing_choices(), "アイテム選択で選択オーバーレイが表示された")
	runner._finish_choice(1, "ok")
	await process_frame
	_assert(session.get_string_var("1") == "bomb", "文字列変数[1]に選択アイテムID 'bomb' が代入された: %s" % session.get_string_var("1"))

	# 3. キャンセル → 文字列変数に空文字代入
	runner.run_game_start_event(cmds_pick, session)
	await process_frame
	runner._finish_choice(-2, "cancel")
	await process_frame
	_assert(session.get_string_var("1") == "", "キャンセル時に文字列変数[1]へ空文字が代入された")

	# 4. 多アイテム（15種）時のスクロールコンテナ高さ制限とプレースホルダー非展開
	session.set_string_var("9", "EXPANDED")
	var many_skills: Array[SkillData] = []
	var many_inv: Dictionary = {}
	for i in range(15):
		var sk := SkillData.new()
		sk.skill_id = "item_%02d" % i
		sk.display_name = ("アイテム\\s[9]" if i == 0 else "アイテム%02d" % i)
		sk.action_type = BattleAction.ACTION_TYPE_ITEM
		many_skills.append(sk)
		many_inv[sk.skill_id] = i + 1
	var many_db := SkillDatabase.new()
	many_db.skills.assign(many_skills)
	session.skill_db = many_db
	session.inventory_items = many_inv
	runner.run_game_start_event(cmds_pick, session)
	await process_frame
	_assert(runner._choice_scroll != null and runner._choice_scroll.custom_minimum_size.y <= 400.0, "多アイテム時に選択リストが最大高さ400pxでスクロール制限される")
	var first_item_btn := runner._choice_buttons_box.get_child(0) as Button
	_assert(first_item_btn != null and not first_item_btn.text.contains("EXPANDED"), "アイテム選択でプレースホルダー誤展開されない")
	runner._finish_choice(0, "ok")
	await process_frame
	_assert(session.get_string_var("1") == "item_00", "多アイテム選択で 'item_00' が代入された")

	# 5. _reset_wait_states() が _waiting_number_input / _number_backdrop を確実にリセット
	runner._waiting_number_input = true
	runner._number_backdrop.visible = true
	runner._reset_wait_states()
	_assert(not runner.is_showing_number_input() and not runner._number_backdrop.visible, "_reset_wait_states() で数値入力状態とオーバーレイがクリアされる")

	runner.queue_free()
	await process_frame


func _test_editor_ui_smoke() -> void:
	var editor := MapEventCommandEditor.new()
	root.add_child(editor)
	await process_frame

	var test_cmds: Array = [
		MapEventCommand.create_default(MapEventCommand.TYPE_INPUT_NUMBER),
		MapEventCommand.create_default(MapEventCommand.TYPE_SELECT_ITEM),
	]
	editor.open_for_command_list("入力・アイテム選択テスト", test_cmds)
	await process_frame

	for i in range(test_cmds.size()):
		editor._selected_idx = i
		editor._rebuild_detail()
		_assert(editor._detail_box.get_child_count() > 2, "エディタ詳細UI構築成功: index=%d type=%s" % [i, str(test_cmds[i]["type"])])

	editor.hide()
	editor.queue_free()
	await process_frame
