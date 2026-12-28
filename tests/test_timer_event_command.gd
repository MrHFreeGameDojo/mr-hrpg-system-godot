extends SceneTree

## イベントコマンド「タイマーの操作」の単体・UI描画検証テスト。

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
	_test_command_registry_and_clamping()
	await _test_map_scene_timer_ui()


func _test_command_registry_and_clamping() -> void:
	var found := false
	for entry: Dictionary in MapEventCommand.COMMAND_TYPE_LIST:
		if str(entry.get("type", "")) == MapEventCommand.TYPE_CONTROL_TIMER:
			found = true
			break
	_assert(found, "COMMAND_TYPE_LIST に control_timer が登録されている")
	_assert(MapEventCommand.is_state_command_type(MapEventCommand.TYPE_CONTROL_TIMER), "control_timer は state command")

	var session := MapRuntimeSession.new()
	session.initialize_from_databases()
	_assert(not session.timer_active, "初期状態: タイマー非アクティブ")

	# 範囲外指定のクランプ確認 (分 120->99, 秒 75->59)
	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_CONTROL_TIMER,
		"operation": "start",
		"minutes": 120,
		"seconds": 75,
	}, session)
	_assert(session.timer_active, "タイマー始動で active=true")
	_assert(session.get_timer_formatted_text() == "99:59", "範囲外値が 99:59 にクランプされた: %s" % session.get_timer_formatted_text())

	# 負数指定のクランプ確認
	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_CONTROL_TIMER,
		"operation": "start",
		"minutes": -3,
		"seconds": -10,
	}, session)
	_assert(session.get_timer_formatted_text() == "00:00", "負数指定が 00:00 にクランプされた")

	# 始動→カウントダウン→0秒到達自動停止
	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_CONTROL_TIMER,
		"operation": "start",
		"minutes": 0,
		"seconds": 5,
	}, session)
	_assert(session.get_timer_formatted_text() == "00:05", "00:05 で始動")
	var finished_early := session.tick_timer(2.0)
	_assert(not finished_early and session.timer_active, "2秒経過後は動作継続")
	_assert(session.get_timer_formatted_text() == "00:03", "残り 00:03 表示")
	var finished_now := session.tick_timer(3.5)
	_assert(finished_now and not session.timer_active, "0秒到達で自動停止し true を返した")


func _test_map_scene_timer_ui() -> void:
	var scene_res := load("res://core/scenes/map/map_prototype_scene.tscn") as PackedScene
	_assert(scene_res != null, "map_prototype_scene.tscn を読み込めた")
	if scene_res == null:
		return
	var map_scene: Node = scene_res.instantiate()
	root.add_child(map_scene)
	await process_frame

	var panel := map_scene.get("_timer_panel") as PanelContainer
	var label := map_scene.get("_timer_label") as Label
	var session := map_scene.get("_runtime_session") as MapRuntimeSession
	_assert(panel != null and label != null, "EventTimerPanel / EventTimerLabel が生成されている")
	if panel != null and label != null and session != null:
		_assert(not panel.visible, "初期状態: タイマーパネルは非表示")
		MapEventCommand.apply_state_command({
			"type": MapEventCommand.TYPE_CONTROL_TIMER,
			"operation": "start",
			"minutes": 1,
			"seconds": 30,
		}, session)
		map_scene.call("_update_timer_ui")
		_assert(panel.visible, "始動後: タイマーパネルが表示される")
		_assert(label.text == "01:30", "UIラベルに 01:30 が描画された: %s" % label.text)

		# 残り10秒以下での強調色確認
		session.start_timer(0, 9)
		map_scene.call("_update_timer_ui")
		_assert(label.text == "00:09", "UIラベルに 00:09 が描画された: %s" % label.text)
		var col: Color = label.get_theme_color("font_color")
		_assert(col.r > 0.9 and col.g < 0.6, "残り10秒以下で赤系強調色に切り替わった")

		# 停止で非表示
		MapEventCommand.apply_state_command({
			"type": MapEventCommand.TYPE_CONTROL_TIMER,
			"operation": "stop",
		}, session)
		map_scene.call("_update_timer_ui")
		_assert(not panel.visible, "停止後: タイマーパネルが非表示になる")

	map_scene.queue_free()
	await process_frame
