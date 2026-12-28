extends SceneTree

## 追加した6つのオーディオ・待機系イベントコマンドの単体検証テスト。
## 対象:
##   ウェイト / SEの停止 / BGMのフェードアウト / BGSのフェードアウト / BGMの保存 / BGMの再開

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
	_test_registry_and_summaries()
	await _test_runner_audio_and_wait()


func _test_registry_and_summaries() -> void:
	var expected_types: Array[String] = [
		MapEventCommand.TYPE_WAIT,
		MapEventCommand.TYPE_STOP_SE,
		MapEventCommand.TYPE_FADEOUT_BGM,
		MapEventCommand.TYPE_FADEOUT_BGS,
		MapEventCommand.TYPE_SAVE_BGM,
		MapEventCommand.TYPE_REPLAY_BGM,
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
		_assert(not summary.is_empty() and not summary.begins_with("◆不明コマンド"), "format_summary(%s) が有効: %s" % [t, summary])


func _test_runner_audio_and_wait() -> void:
	var runner := MapEventRunner.new()
	root.add_child(runner)

	var cmds: Array = [
		{ "type": MapEventCommand.TYPE_SAVE_BGM },
		{ "type": MapEventCommand.TYPE_STOP_SE },
		{ "type": MapEventCommand.TYPE_FADEOUT_BGM, "duration_sec": 0.0 },
		{ "type": MapEventCommand.TYPE_FADEOUT_BGS, "duration_sec": 0.0 },
		{ "type": MapEventCommand.TYPE_WAIT, "frames": 2 },
		{ "type": MapEventCommand.TYPE_REPLAY_BGM },
	]
	await runner._execute_command_list(cmds, "テスト", null, "")
	var saved := AudioManager.get_saved_bgm_state()
	_assert(saved.has("audio_id") and saved.has("playing") and saved.has("position"), "BGMの保存で状態スナップショットが記録された")
	_assert(AudioManager.get_current_bgm_id().is_empty(), "フェードアウト0秒でBGMが停止された")
	_assert(AudioManager.get_current_bgs_id().is_empty(), "フェードアウト0秒でBGSが停止された")
	runner.queue_free()
