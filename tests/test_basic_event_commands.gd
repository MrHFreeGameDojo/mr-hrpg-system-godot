extends SceneTree

## 追加した7つの基本イベントコマンドの単体検証テスト。
## 対象:
##   コメント文 / 並び替えの許可 / マップ名表示の変更 / 透明状態の変更 /
##   隊列歩行の変更 / イベントの一時消去 / セーブ画面の呼び出し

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


func _run_all() -> void:
	_test_command_registry_and_defaults()
	_test_state_commands_apply()
	await _test_runner_signals_and_comment()
	_test_map_view_erase_event()


func _test_command_registry_and_defaults() -> void:
	var expected_types: Array[String] = [
		MapEventCommand.TYPE_COMMENT,
		MapEventCommand.TYPE_CHANGE_FORMATION_ACCESS,
		MapEventCommand.TYPE_CHANGE_MAP_NAME_DISPLAY,
		MapEventCommand.TYPE_CHANGE_TRANSPARENCY,
		MapEventCommand.TYPE_CHANGE_FOLLOWERS,
		MapEventCommand.TYPE_ERASE_EVENT,
		MapEventCommand.TYPE_OPEN_SAVE,
	]
	for cmd_type: String in expected_types:
		var found := false
		for entry: Dictionary in MapEventCommand.COMMAND_TYPE_LIST:
			if str(entry.get("type", "")) == cmd_type:
				found = true
				break
		_assert(found, "COMMAND_TYPE_LIST に %s が登録されている" % cmd_type)
		var def_cmd := MapEventCommand.create_default(cmd_type)
		_assert(str(def_cmd.get("type", "")) == cmd_type, "create_default(%s) の type が一致" % cmd_type)
		var summary := MapEventCommand.format_summary(def_cmd)
		_assert(not summary.is_empty() and not summary.begins_with("◆不明コマンド"), "format_summary(%s) が有効: %s" % [cmd_type, summary])

	var comment_cmd := MapEventCommand.create_default(MapEventCommand.TYPE_COMMENT)
	comment_cmd["text"] = "テスト用コメント"
	_assert(MapEventCommand.format_summary(comment_cmd).contains("テスト用コメント"), "コメント文の要約に本文が含まれる")


func _test_state_commands_apply() -> void:
	var session := MapRuntimeSession.new()
	session.initialize_from_databases()

	_assert(not session.formation_disabled, "初期状態: 並び替え許可 (formation_disabled=false)")
	_assert(session.map_name_display_enabled, "初期状態: マップ名表示ON")
	_assert(not session.player_transparent, "初期状態: 透明状態OFF")
	_assert(not session.followers_enabled, "初期状態: 隊列歩行OFF")

	var form_cmd := MapEventCommand.create_default(MapEventCommand.TYPE_CHANGE_FORMATION_ACCESS)
	form_cmd["enabled"] = false
	_assert(MapEventCommand.is_state_command_type(MapEventCommand.TYPE_CHANGE_FORMATION_ACCESS), "並び替えの許可は state command")
	MapEventCommand.apply_state_command(form_cmd, session)
	_assert(session.is_system_restricted("formation"), "並び替え禁止が反映された")

	var map_name_cmd := MapEventCommand.create_default(MapEventCommand.TYPE_CHANGE_MAP_NAME_DISPLAY)
	map_name_cmd["enabled"] = false
	_assert(MapEventCommand.is_state_command_type(MapEventCommand.TYPE_CHANGE_MAP_NAME_DISPLAY), "マップ名表示の変更は state command")
	MapEventCommand.apply_state_command(map_name_cmd, session)
	_assert(not session.map_name_display_enabled, "マップ名表示OFFが反映された")

	var trans_cmd := MapEventCommand.create_default(MapEventCommand.TYPE_CHANGE_TRANSPARENCY)
	trans_cmd["enabled"] = true
	_assert(MapEventCommand.is_state_command_type(MapEventCommand.TYPE_CHANGE_TRANSPARENCY), "透明状態の変更は state command")
	MapEventCommand.apply_state_command(trans_cmd, session)
	_assert(session.player_transparent, "透明状態ONが反映された")

	var followers_cmd := MapEventCommand.create_default(MapEventCommand.TYPE_CHANGE_FOLLOWERS)
	followers_cmd["enabled"] = true
	_assert(MapEventCommand.is_state_command_type(MapEventCommand.TYPE_CHANGE_FOLLOWERS), "隊列歩行の変更は state command")
	MapEventCommand.apply_state_command(followers_cmd, session)
	_assert(session.followers_enabled, "隊列歩行ONが反映された")
	followers_cmd["enabled"] = false
	MapEventCommand.apply_state_command(followers_cmd, session)
	_assert(not session.followers_enabled, "隊列歩行OFFが反映された")


func _test_runner_signals_and_comment() -> void:
	var runner := MapEventRunner.new()
	var session := MapRuntimeSession.new()
	session.initialize_from_databases()

	var erased_keys: Array[String] = []
	var save_called: Array[bool] = [false]
	runner.erase_event_requested.connect(func(scope_key: String) -> void:
		erased_keys.append(scope_key)
	)
	runner.save_requested.connect(func() -> void:
		save_called[0] = true
		runner.call_deferred("notify_save_closed")
	)

	var cmds: Array = [
		{ "type": MapEventCommand.TYPE_COMMENT, "text": "実行されないメモ" },
		{ "type": MapEventCommand.TYPE_CHANGE_TRANSPARENCY, "enabled": true },
		{ "type": MapEventCommand.TYPE_OPEN_SAVE },
		{ "type": MapEventCommand.TYPE_ERASE_EVENT },
		{ "type": MapEventCommand.TYPE_CHANGE_TRANSPARENCY, "enabled": false },
	]
	await runner._execute_command_list(cmds, "テスト", session, "map01::ev01")
	_assert(save_called[0], "セーブ画面の呼び出しで save_requested が発火した")
	_assert(erased_keys.size() == 1 and erased_keys[0] == "map01::ev01", "イベントの一時消去で scope_key が通知された")
	_assert(session.player_transparent, "一時消去後のコマンドは実行されない")
	runner.queue_free()


func _test_map_view_erase_event() -> void:
	var map_view := MapViewNode.new()
	map_view.erase_event_by_scope_key("map01::ev02")
	_assert(map_view._erased_event_scope_keys.has("map01::ev02"), "erase_event_by_scope_key がキーを記録する")
	map_view.clear_erased_events()
	_assert(map_view._erased_event_scope_keys.is_empty(), "clear_erased_events で記録がクリアされる")
	map_view.free()
