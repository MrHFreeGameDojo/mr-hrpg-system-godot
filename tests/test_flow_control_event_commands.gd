extends SceneTree

## マップイベントコマンド（ループ / ループの中断 / イベント処理の中断 / ラベル / ラベルジャンプ）の検証テスト。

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


func _make_session() -> MapRuntimeSession:
	var session := MapRuntimeSession.new()
	session.initialize_from_databases()
	return session


func _make_runner() -> MapEventRunner:
	var runner := MapEventRunner.new()
	root.add_child(runner)
	return runner


func _cmd_add_var(var_key: String, amount: int) -> Dictionary:
	return {
		"type": MapEventCommand.TYPE_SET_INT_VAR,
		"var_key": var_key,
		"operation": "add",
		"operand_type": "const",
		"const_value": amount,
	}


func _cmd_set_var(var_key: String, value: int) -> Dictionary:
	return {
		"type": MapEventCommand.TYPE_SET_INT_VAR,
		"var_key": var_key,
		"operation": "set",
		"operand_type": "const",
		"const_value": value,
	}


func _cmd_if_var_ge(var_key: String, rhs: int, then_cmds: Array, else_cmds: Array = []) -> Dictionary:
	return {
		"type": MapEventCommand.TYPE_CONDITIONAL_BRANCH,
		"condition_type": "int_var",
		"var_key": var_key,
		"op": ">=",
		"rhs_type": "const",
		"int_value": rhs,
		"then_commands": then_cmds,
		"else_commands": else_cmds,
	}


func _run_all() -> void:
	_test_definitions_and_helpers()
	await _test_loop_and_nested_break()
	await _test_exit_event_and_common_event_scope()
	await _test_label_jumps_and_nested_paths()
	await _test_editor_ui_smoke()


func _test_definitions_and_helpers() -> void:
	var expected_types: Array[String] = [
		MapEventCommand.TYPE_LOOP,
		MapEventCommand.TYPE_BREAK_LOOP,
		MapEventCommand.TYPE_EXIT_EVENT,
		MapEventCommand.TYPE_LABEL,
		MapEventCommand.TYPE_JUMP_TO_LABEL,
	]
	for t: String in expected_types:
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

	var sample_cmds: Array = [
		{ "type": MapEventCommand.TYPE_LABEL, "label_name": " start " },
		{
			"type": MapEventCommand.TYPE_LOOP,
			"commands": [
				{ "type": MapEventCommand.TYPE_LABEL, "label_name": "in_loop" },
				{ "type": MapEventCommand.TYPE_LABEL, "label_name": "start" }, # 重複
			],
		},
		_cmd_if_var_ge("1", 1, [
			{ "type": MapEventCommand.TYPE_LABEL, "label_name": "in_then" },
		]),
	]
	var labels := MapEventCommand.collect_label_names(sample_cmds)
	_assert(labels == PackedStringArray(["start", "in_loop", "in_then"]), "collect_label_names がネスト含め出現順・重複なしで収集: %s" % str(labels))

	var p_in_loop := MapEventCommand.find_label_path(sample_cmds, "in_loop")
	_assert(p_in_loop.size() == 2 and bool(p_in_loop[1]["is_loop"]) and int(p_in_loop[1]["index"]) == 0, "find_label_path がループ内ラベルのパスを解決")
	var p_missing := MapEventCommand.find_label_path(sample_cmds, "missing")
	_assert(p_missing.is_empty(), "存在しないラベルの find_label_path は空")


func _test_loop_and_nested_break() -> void:
	var session := _make_session()
	var runner := _make_runner()
	await process_frame

	# 1. ループ + 条件分岐内 break_loop + ループ外 break_loop（無視） + 2重ループ内側 break_loop
	var cmds: Array = [
		_cmd_set_var("1", 0),
		_cmd_set_var("2", 0),
		{ "type": MapEventCommand.TYPE_BREAK_LOOP }, # ループ外なので無視されて次へ進む
		{
			"type": MapEventCommand.TYPE_LOOP,
			"commands": [
				_cmd_add_var("1", 1),
				{
					"type": MapEventCommand.TYPE_LOOP,
					"commands": [
						_cmd_add_var("2", 1),
						{ "type": MapEventCommand.TYPE_BREAK_LOOP }, # 内側ループだけ中断
						_cmd_add_var("2", 100), # 実行されない
					],
				},
				_cmd_if_var_ge("1", 4, [
					{ "type": MapEventCommand.TYPE_BREAK_LOOP }, # 外側ループを中断
				]),
			],
		},
		_cmd_set_var("3", 99),
	]
	await runner.run_game_start_event(cmds, session)
	_assert(session.get_int_var("1") == 4, "外側ループがちょうど4回実行された: %d" % session.get_int_var("1"))
	_assert(session.get_int_var("2") == 4, "内側ループが各周回1回で中断された: %d" % session.get_int_var("2"))
	_assert(session.get_int_var("3") == 99, "ループ脱出後の後続コマンドが実行された: %d" % session.get_int_var("3"))

	# 2. 無限ループ安全ガード（空ループ & 非終了ループ）
	var guard_cmds: Array = [
		_cmd_set_var("4", 0),
		{ "type": MapEventCommand.TYPE_LOOP, "commands": [] }, # 空ループはスキップ
		_cmd_set_var("4", 1),
		{
			"type": MapEventCommand.TYPE_LOOP,
			"commands": [
				_cmd_add_var("4", 1),
			],
		},
		_cmd_set_var("5", 77), # ガード中断により未到達
	]
	await runner.run_game_start_event(guard_cmds, session)
	_assert(session.get_int_var("4") > 1000, "非終了ループが上限まで回ってから安全停止した: %d" % session.get_int_var("4"))
	_assert(session.get_int_var("5") == 0, "安全ガード発動後はイベント終了した")

	runner.queue_free()
	await process_frame


func _test_exit_event_and_common_event_scope() -> void:
	var session := _make_session()
	var runner := _make_runner()
	await process_frame

	# コモンイベント内で exit_event した場合、コモンイベントのみ終了して呼び出し元に戻ることを確認
	var ce_db := CommonEventDatabase.new()
	var ce := CommonEventData.new()
	ce.event_id = "ce_exit_test"
	ce.display_name = "中断テストCE"
	ce.commands = [
		_cmd_set_var("10", 10),
		{
			"type": MapEventCommand.TYPE_LOOP,
			"commands": [
				{ "type": MapEventCommand.TYPE_EXIT_EVENT },
			],
		},
		_cmd_set_var("10", 999), # 実行されない
	]
	ce_db.events.append(ce)
	session.common_event_db = ce_db

	var cmds: Array = [
		{ "type": MapEventCommand.TYPE_CALL_COMMON_EVENT, "common_event_id": "ce_exit_test" },
		_cmd_set_var("11", 20), # コモンイベント中断後に必ず実行される
		{
			"type": MapEventCommand.TYPE_LOOP,
			"commands": [
				_cmd_set_var("12", 30),
				{ "type": MapEventCommand.TYPE_EXIT_EVENT },
				_cmd_set_var("12", 999), # 実行されない
			],
		},
		_cmd_set_var("13", 40), # ルート側の exit_event により実行されない
	]
	await runner.run_game_start_event(cmds, session)
	_assert(session.get_int_var("10") == 10, "コモンイベント内の exit_event 以降がスキップされた: %d" % session.get_int_var("10"))
	_assert(session.get_int_var("11") == 20, "コモンイベントの exit_event 後、呼び出し元の次コマンドへ戻った: %d" % session.get_int_var("11"))
	_assert(session.get_int_var("12") == 30, "ルートイベント内ループからの exit_event が動作した: %d" % session.get_int_var("12"))
	_assert(session.get_int_var("13") == 0, "ルートイベントの exit_event 以降がスキップされた: %d" % session.get_int_var("13"))

	runner.queue_free()
	await process_frame


func _test_label_jumps_and_nested_paths() -> void:
	var session := _make_session()
	var runner := _make_runner()
	await process_frame

	# 1. 前方ジャンプ + 存在しないラベルのスキップ + 条件付き後方ジャンプ
	var cmds: Array = [
		_cmd_set_var("20", 0),
		{ "type": MapEventCommand.TYPE_JUMP_TO_LABEL, "label_name": "does_not_exist" }, # スキップ
		_cmd_add_var("20", 1),
		{ "type": MapEventCommand.TYPE_JUMP_TO_LABEL, "label_name": "skip_target" },
		_cmd_add_var("20", 100), # 飛ばされる
		{ "type": MapEventCommand.TYPE_LABEL, "label_name": "skip_target" },
		{ "type": MapEventCommand.TYPE_LABEL, "label_name": "retry" },
		_cmd_add_var("20", 1),
		_cmd_if_var_ge("20", 4, [], [
			{ "type": MapEventCommand.TYPE_JUMP_TO_LABEL, "label_name": "retry" },
		]),
	]
	await runner.run_game_start_event(cmds, session)
	_assert(session.get_int_var("20") == 4, "前方ジャンプ・未定義スキップ・ネスト内からの後方ジャンプが正しく動作: %d" % session.get_int_var("20"))

	# 2. 外側からループ内部のラベルへジャンプし、そのままループ継続後に break_loop で親階層の後続へ戻る
	var nested_cmds: Array = [
		_cmd_set_var("21", 0),
		{ "type": MapEventCommand.TYPE_JUMP_TO_LABEL, "label_name": "inside_loop" },
		{
			"type": MapEventCommand.TYPE_LOOP,
			"commands": [
				_cmd_add_var("21", 10),
				{ "type": MapEventCommand.TYPE_LABEL, "label_name": "inside_loop" },
				_cmd_add_var("21", 1),
				_cmd_if_var_ge("21", 12, [
					{ "type": MapEventCommand.TYPE_BREAK_LOOP },
				]),
			],
		},
		_cmd_set_var("22", 55),
	]
	# トレース: inside_loop へジャンプ -> +1 (1) -> 12未満なのでループ先頭へ -> +10 (11) -> +1 (12) -> >=12 で break -> var[22]=55
	await runner.run_game_start_event(nested_cmds, session)
	_assert(session.get_int_var("21") == 12, "ループ内ラベルへのジャンプ後に次周回と break_loop が正しく動作: %d" % session.get_int_var("21"))
	_assert(session.get_int_var("22") == 55, "ループ内ラベル経由で脱出後に親の後続コマンドへ戻った: %d" % session.get_int_var("22"))

	runner.queue_free()
	await process_frame


func _test_editor_ui_smoke() -> void:
	var editor := MapEventCommandEditor.new()
	root.add_child(editor)
	await process_frame

	var test_cmds: Array = [
		MapEventCommand.create_default(MapEventCommand.TYPE_LOOP),
		MapEventCommand.create_default(MapEventCommand.TYPE_BREAK_LOOP),
		MapEventCommand.create_default(MapEventCommand.TYPE_EXIT_EVENT),
		{ "type": MapEventCommand.TYPE_LABEL, "label_name": "top" },
		{ "type": MapEventCommand.TYPE_JUMP_TO_LABEL, "label_name": "top" },
	]
	editor.open_for_command_list("フロー制御テスト", test_cmds)
	await process_frame

	for i in range(test_cmds.size()):
		editor._selected_idx = i
		editor._rebuild_detail()
		_assert(editor._detail_box.get_child_count() > 2, "エディタ詳細UI構築成功: index=%d type=%s" % [i, str(test_cmds[i]["type"])])

	editor.hide()
	editor.queue_free()
	await process_frame
