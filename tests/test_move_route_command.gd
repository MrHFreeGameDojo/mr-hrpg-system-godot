extends SceneTree

## イベントコマンド「移動ルートの設定」（全26種コマンド・キュー実行・3種オプション・排他制御・エディタUI）の検証テスト。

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
	_test_command_registry_and_normalization()
	_test_character_rotations_and_properties()
	await _test_all_26_steps_execution()
	await _test_queue_skippable_repeat_and_override()
	await _test_runner_wait_and_non_wait()
	await _test_editor_ui_and_checkbox_exclusivity()


func _test_command_registry_and_normalization() -> void:
	var found := false
	for entry: Dictionary in MapEventCommand.COMMAND_TYPE_LIST:
		if str(entry.get("type", "")) == MapEventCommand.TYPE_SET_MOVE_ROUTE:
			found = true
			break
	_assert(found, "COMMAND_TYPE_LIST に set_move_route が登録されている")

	_assert(MapEventCommand.MOVE_ROUTE_ACTION_LIST.size() == 26, "MOVE_ROUTE_ACTION_LIST が全26種定義されている (%d)" % MapEventCommand.MOVE_ROUTE_ACTION_LIST.size())
	var seen_codes := {}
	for act: Dictionary in MapEventCommand.MOVE_ROUTE_ACTION_LIST:
		var code := str(act.get("code", ""))
		seen_codes[code] = true
		var st := MapEventCommand.create_default_move_route_step(code)
		_assert(str(st.get("code", "")) == code, "create_default_move_route_step(%s) が有効辞書を返す" % code)
		var lbl := MapEventCommand.format_move_route_step_summary(st, {})
		_assert(not lbl.is_empty(), "format_move_route_step_summary(%s) が非空" % code)
	_assert(seen_codes.size() == 26, "全26種の移動ルートコードが重複なく一意")

	var def_cmd := MapEventCommand.create_default(MapEventCommand.TYPE_SET_MOVE_ROUTE)
	_assert(str(def_cmd.get("target_type", "")) == MapEventCommand.MOVE_ROUTE_TARGET_THIS_EVENT, "デフォルト対象は this_event")
	_assert(not bool(def_cmd.get("repeat", true)) and bool(def_cmd.get("wait_for_completion", false)), "デフォルトは repeat=false, wait=true")

	# 排他ルール検証: repeat=true と wait_for_completion=true の同時指定は wait=false に正規化される
	var conflict_cmd := {
		"type": MapEventCommand.TYPE_SET_MOVE_ROUTE,
		"target_type": MapEventCommand.MOVE_ROUTE_TARGET_PLAYER,
		"route": [
			{ "code": "move_up" },
			{ "code": "self_flag_on", "slot": 99 },
			{ "code": "change_speed", "speed": 9 },
			{ "code": "change_frequency", "frequency": -1 },
			{ "code": "change_opacity", "opacity": 999 },
			{ "code": "play_se", "audio_id": "se_test" },
		],
		"repeat": true,
		"skippable": true,
		"wait_for_completion": true,
	}
	var norm := MapEventCommand.normalize_move_route_command(conflict_cmd)
	_assert(bool(norm["repeat"]) == true and bool(norm["wait_for_completion"]) == false, "normalize: repeat=true 時は wait_for_completion=false に排他正規化される")
	var nr: Array = norm["route"]
	_assert(nr.size() == 6, "normalize: 全6ステップが保持される")
	_assert(int(nr[1]["slot"]) == 5, "normalize: self_flag slot が 1..5 にクランプ")
	_assert(int(nr[2]["speed"]) == 5, "normalize: speed が 1..5 にクランプ")
	_assert(int(nr[3]["frequency"]) == 1, "normalize: frequency が 1..5 にクランプ")
	_assert(int(nr[4]["opacity"]) == 255, "normalize: opacity が 0..255 にクランプ")
	_assert(str(nr[5]["audio_id"]) == "se_test", "normalize: play_se の audio_id が保持される")

	var sum_p := MapEventCommand.format_summary(norm, {})
	_assert(sum_p.contains("プレイヤー") and sum_p.contains("6件") and sum_p.contains("繰返") and sum_p.contains("飛ばす") and not sum_p.contains("完了待ち"), "format_summary (player): %s" % sum_p)

	var ev_cmd := MapEventCommand.create_default(MapEventCommand.TYPE_SET_MOVE_ROUTE)
	ev_cmd["target_type"] = MapEventCommand.MOVE_ROUTE_TARGET_EVENT_ID
	ev_cmd["target_event_id"] = "ev_guard"
	ev_cmd["route"] = [{ "code": "turn_180" }]
	var sum_e := MapEventCommand.format_summary(ev_cmd, {})
	_assert(sum_e.contains("ev_guard") and sum_e.contains("180度回転") and sum_e.contains("完了待ち"), "format_summary (event_id): %s" % sum_e)


func _test_character_rotations_and_properties() -> void:
	# 左に90度回転: DOWN -> RIGHT -> UP -> LEFT -> DOWN
	var d := MapEventData.Direction.DOWN
	d = MapCharacterNode.turn_left_90(d)
	_assert(d == MapEventData.Direction.RIGHT, "turn_left_90: DOWN -> RIGHT")
	d = MapCharacterNode.turn_left_90(d)
	_assert(d == MapEventData.Direction.UP, "turn_left_90: RIGHT -> UP")
	d = MapCharacterNode.turn_left_90(d)
	_assert(d == MapEventData.Direction.LEFT, "turn_left_90: UP -> LEFT")
	d = MapCharacterNode.turn_left_90(d)
	_assert(d == MapEventData.Direction.DOWN, "turn_left_90: LEFT -> DOWN")

	# 右に90度回転: DOWN -> LEFT -> UP -> RIGHT -> DOWN
	d = MapCharacterNode.turn_right_90(MapEventData.Direction.DOWN)
	_assert(d == MapEventData.Direction.LEFT, "turn_right_90: DOWN -> LEFT")
	d = MapCharacterNode.turn_right_90(d)
	_assert(d == MapEventData.Direction.UP, "turn_right_90: LEFT -> UP")
	d = MapCharacterNode.turn_right_90(d)
	_assert(d == MapEventData.Direction.RIGHT, "turn_right_90: UP -> RIGHT")
	d = MapCharacterNode.turn_right_90(d)
	_assert(d == MapEventData.Direction.DOWN, "turn_right_90: RIGHT -> DOWN")

	# 180度回転
	_assert(MapCharacterNode.turn_180(MapEventData.Direction.DOWN) == MapEventData.Direction.UP, "turn_180: DOWN -> UP")
	_assert(MapCharacterNode.turn_180(MapEventData.Direction.LEFT) == MapEventData.Direction.RIGHT, "turn_180: LEFT -> RIGHT")

	# 速度・頻度・不透明度の上書き
	var ch := MapCharacterNode.new()
	ch.set_move_speed_level(5)
	ch.set_move_frequency_level(1)
	ch.set_opacity_value(128)
	_assert(ch.get_effective_move_speed() == 5 and is_equal_approx(ch.move_speed_tiles, MapEventPageData.move_speed_to_tiles_per_sec(5)), "set_move_speed_level(5) が反映される")
	_assert(ch.get_effective_move_frequency() == 1, "set_move_frequency_level(1) が反映される")
	_assert(ch.opacity_value == 128 and is_equal_approx(ch.modulate.a, 128.0 / 255.0), "set_opacity_value(128) が modulate.a へ反映される")
	ch.free()


func _create_open_test_map() -> Dictionary:
	var ts := MapTilesetData.new()
	ts.passabilities = PackedInt32Array([
		MapTilesetData.Passability.ALLOW,
		MapTilesetData.Passability.BLOCK,
	])

	var md := MapData.new()
	md.map_id = "test_mr_map"
	md.width = 12
	md.height = 12
	md.player_start_pos = Vector2i(2, 2)
	md.ensure_layer_sizes()
	for y in range(md.height):
		for x in range(md.width):
			md.set_tile(1, Vector2i(x, y), 0)

	var ev := MapEventData.new()
	ev.event_id = "ev_mover"
	ev.event_name = "移動NPC"
	ev.grid_pos = Vector2i(6, 6)
	var p1 := MapEventPageData.new()
	p1.direction = MapEventData.Direction.DOWN
	var p2 := MapEventPageData.new()
	p2.direction = MapEventData.Direction.UP
	p2.conditions = [{ "type": "self_flag", "self_slot": 2, "expected_bool": true }]
	ev.pages = [p1, p2]
	md.events.append(ev)
	return { "map": md, "tileset": ts }


func _test_all_26_steps_execution() -> void:
	var env := _create_open_test_map()
	var md: MapData = env["map"]
	var ts: MapTilesetData = env["tileset"]
	var session := MapRuntimeSession.new()
	session.initialize_from_databases()
	var view := MapViewNode.new()
	root.add_child(view)
	view.load_map(md, ts, false)
	view.rebuild_characters(session)

	var player := view.get_player_node()
	var ev_node := view.find_event_node_by_id("ev_mover")
	_assert(player != null and ev_node != null, "テスト用プレイヤーとイベントノードを生成")

	# 1-4: 上下左右移動
	_assert(view.execute_move_route_step(ev_node, { "code": "move_down" }, session), "move_down 成功")
	ev_node.complete_current_step_immediately()
	_assert(ev_node.grid_pos == Vector2i(6, 7) and ev_node.direction == MapEventData.Direction.DOWN, "move_down -> (6,7)")

	_assert(view.execute_move_route_step(ev_node, { "code": "move_left" }, session), "move_left 成功")
	ev_node.complete_current_step_immediately()
	_assert(ev_node.grid_pos == Vector2i(5, 7) and ev_node.direction == MapEventData.Direction.LEFT, "move_left -> (5,7)")

	_assert(view.execute_move_route_step(ev_node, { "code": "move_right" }, session), "move_right 成功")
	ev_node.complete_current_step_immediately()
	_assert(ev_node.grid_pos == Vector2i(6, 7) and ev_node.direction == MapEventData.Direction.RIGHT, "move_right -> (6,7)")

	_assert(view.execute_move_route_step(ev_node, { "code": "move_up" }, session), "move_up 成功")
	ev_node.complete_current_step_immediately()
	_assert(ev_node.grid_pos == Vector2i(6, 6) and ev_node.direction == MapEventData.Direction.UP, "move_up -> (6,6)")

	# 5: ランダム移動
	var before_rand := ev_node.grid_pos
	_assert(view.execute_move_route_step(ev_node, { "code": "move_random" }, session), "move_random 成功")
	ev_node.complete_current_step_immediately()
	_assert(absi(ev_node.grid_pos.x - before_rand.x) + absi(ev_node.grid_pos.y - before_rand.y) == 1, "move_random で1マス移動")

	# 6-7: プレイヤーに近づく / プレイヤーから遠ざかる
	ev_node.snap_to_grid_pos(Vector2i(6, 2), MapEventData.Direction.DOWN)
	# player は (2,2) なので近づく=LEFT, 遠ざかる=RIGHT
	_assert(view.execute_move_route_step(ev_node, { "code": "move_toward_player" }, session), "move_toward_player 成功")
	ev_node.complete_current_step_immediately()
	_assert(ev_node.grid_pos == Vector2i(5, 2) and ev_node.direction == MapEventData.Direction.LEFT, "move_toward_player -> (5,2) LEFT")

	_assert(view.execute_move_route_step(ev_node, { "code": "move_away_from_player" }, session), "move_away_from_player 成功")
	ev_node.complete_current_step_immediately()
	_assert(ev_node.grid_pos == Vector2i(6, 2) and ev_node.direction == MapEventData.Direction.RIGHT, "move_away_from_player -> (6,2) RIGHT")

	# 8-9: 一歩前進 / 一歩後退（後退は向き維持）
	ev_node.snap_to_grid_pos(Vector2i(6, 6), MapEventData.Direction.RIGHT)
	_assert(view.execute_move_route_step(ev_node, { "code": "move_forward" }, session), "move_forward 成功")
	ev_node.complete_current_step_immediately()
	_assert(ev_node.grid_pos == Vector2i(7, 6) and ev_node.direction == MapEventData.Direction.RIGHT, "move_forward -> (7,6) RIGHT")

	_assert(view.execute_move_route_step(ev_node, { "code": "move_backward" }, session), "move_backward 成功")
	ev_node.complete_current_step_immediately()
	_assert(ev_node.grid_pos == Vector2i(6, 6) and ev_node.direction == MapEventData.Direction.RIGHT, "move_backward -> (6,6) で向き RIGHT を維持")

	# 10-20: 向き変更・回転11種
	view.execute_move_route_step(ev_node, { "code": "turn_down" }, session)
	_assert(ev_node.direction == MapEventData.Direction.DOWN, "turn_down")
	view.execute_move_route_step(ev_node, { "code": "turn_left" }, session)
	_assert(ev_node.direction == MapEventData.Direction.LEFT, "turn_left")
	view.execute_move_route_step(ev_node, { "code": "turn_right" }, session)
	_assert(ev_node.direction == MapEventData.Direction.RIGHT, "turn_right")
	view.execute_move_route_step(ev_node, { "code": "turn_up" }, session)
	_assert(ev_node.direction == MapEventData.Direction.UP, "turn_up")
	view.execute_move_route_step(ev_node, { "code": "turn_90_left" }, session)
	_assert(ev_node.direction == MapEventData.Direction.LEFT, "turn_90_left (UP -> LEFT)")
	view.execute_move_route_step(ev_node, { "code": "turn_90_right" }, session)
	_assert(ev_node.direction == MapEventData.Direction.UP, "turn_90_right (LEFT -> UP)")
	view.execute_move_route_step(ev_node, { "code": "turn_180" }, session)
	_assert(ev_node.direction == MapEventData.Direction.DOWN, "turn_180 (UP -> DOWN)")
	var before_r90 := ev_node.direction
	view.execute_move_route_step(ev_node, { "code": "turn_90_random" }, session)
	_assert(ev_node.direction == MapCharacterNode.turn_left_90(before_r90) or ev_node.direction == MapCharacterNode.turn_right_90(before_r90), "turn_90_random は左右90度のいずれか")
	view.execute_move_route_step(ev_node, { "code": "turn_random" }, session)
	_assert(ev_node.direction >= 0 and ev_node.direction <= 3, "turn_random は 0..3")

	ev_node.snap_to_grid_pos(Vector2i(6, 2), MapEventData.Direction.DOWN)
	view.execute_move_route_step(ev_node, { "code": "turn_toward_player" }, session)
	_assert(ev_node.direction == MapEventData.Direction.LEFT, "turn_toward_player (player at 2,2 -> LEFT)")
	view.execute_move_route_step(ev_node, { "code": "turn_away_from_player" }, session)
	_assert(ev_node.direction == MapEventData.Direction.RIGHT, "turn_away_from_player (player at 2,2 -> RIGHT)")

	# 21-22: セルフフラグON/OFF (1〜5) とイベントページ自動切替
	var scope_key := MapRuntimeSession.build_event_scope_key(md.map_id, "ev_mover")
	_assert(not session.get_self_flag(scope_key, 2), "初期状態はセルフフラグ2=OFF")
	view.execute_move_route_step(ev_node, { "code": "self_flag_on", "slot": 2 }, session)
	_assert(session.get_self_flag(scope_key, 2) and ev_node.active_page == md.events[0].pages[1], "self_flag_on(2) でセッション更新＆ページ2へ切替")
	view.execute_move_route_step(ev_node, { "code": "self_flag_off", "slot": 2 }, session)
	_assert(not session.get_self_flag(scope_key, 2) and ev_node.active_page == md.events[0].pages[0], "self_flag_off(2) でセッション更新＆ページ1へ復帰")

	# 23-26: 移動速度・移動頻度・不透明度・SE再生
	view.execute_move_route_step(ev_node, { "code": "change_speed", "speed": 4 }, session)
	_assert(ev_node.get_effective_move_speed() == 4, "change_speed(4)")
	view.execute_move_route_step(ev_node, { "code": "change_frequency", "frequency": 2 }, session)
	_assert(ev_node.get_effective_move_frequency() == 2, "change_frequency(2)")
	view.execute_move_route_step(ev_node, { "code": "change_opacity", "opacity": 64 }, session)
	_assert(ev_node.opacity_value == 64 and is_equal_approx(ev_node.modulate.a, 64.0 / 255.0), "change_opacity(64)")
	_assert(view.execute_move_route_step(ev_node, { "code": "play_se", "audio_id": "" }, session), "play_se がエラーなく完了")

	view.queue_free()
	await process_frame


func _test_queue_skippable_repeat_and_override() -> void:
	var env := _create_open_test_map()
	var md: MapData = env["map"]
	var ts: MapTilesetData = env["tileset"]
	var session := MapRuntimeSession.new()
	session.initialize_from_databases()
	var view := MapViewNode.new()
	root.add_child(view)
	view.load_map(md, ts, false)
	view.rebuild_characters(session)

	var ev_node := view.find_event_node_by_id("ev_mover")
	var finished_keys: Array[String] = []
	view.move_route_finished.connect(func(_ch: MapCharacterNode, wkey: String) -> void:
		finished_keys.append(wkey)
	)

	# 1. skippable=true: マップ左上端(0,0)で上へ移動(不可)→右を向く(可)
	ev_node.snap_to_grid_pos(Vector2i(0, 0), MapEventData.Direction.DOWN)
	view.start_move_route(ev_node, {
		"route": [{ "code": "move_up" }, { "code": "turn_right" }],
		"repeat": false,
		"skippable": true,
		"wait_for_completion": true,
	}, session, "wk_skip")
	view.tick_move_routes(0.016, session) # move_up 失敗→スキップ
	view.tick_move_routes(0.016, session) # turn_right 実行＆完了
	_assert(ev_node.direction == MapEventData.Direction.RIGHT and not view.has_active_move_route(ev_node), "skippable=true で移動不可コマンドを飛ばして完了")
	_assert(finished_keys.has("wk_skip"), "完了時に move_route_finished(wk_skip) が発火")

	# 2. skippable=false: 壁で止まり続け、別ルート上書き時に旧wait_keyが解放されること
	ev_node.snap_to_grid_pos(Vector2i(0, 0), MapEventData.Direction.DOWN)
	view.start_move_route(ev_node, {
		"route": [{ "code": "move_up" }, { "code": "turn_right" }],
		"repeat": false,
		"skippable": false,
		"wait_for_completion": true,
	}, session, "wk_block")
	view.tick_move_routes(0.016, session)
	view.tick_move_routes(0.016, session)
	_assert(view.has_active_move_route(ev_node) and ev_node.direction == MapEventData.Direction.UP, "skippable=false は移動不可時に待機を継続")
	_assert(not finished_keys.has("wk_block"), "待機中はまだ完了通知されない")

	# 上書きで wk_block が解放されること
	view.start_move_route(ev_node, {
		"route": [{ "code": "turn_left" }, { "code": "turn_right" }],
		"repeat": true,
		"skippable": false,
		"wait_for_completion": true, # repeat=true のため内部では無視される
	}, session, "wk_repeat_ignored")
	_assert(finished_keys.has("wk_block"), "新ルート上書き時に旧 wait_key(wk_block) が安全に解放される")

	# 3. repeat=true: 複数周回してもアクティブのまま維持される
	view.tick_move_routes(0.016, session)
	_assert(ev_node.direction == MapEventData.Direction.LEFT, "repeat 1ステップ目: LEFT")
	view.tick_move_routes(0.016, session)
	_assert(ev_node.direction == MapEventData.Direction.RIGHT, "repeat 2ステップ目: RIGHT")
	view.tick_move_routes(0.016, session)
	_assert(ev_node.direction == MapEventData.Direction.LEFT and view.has_active_move_route(ev_node), "repeat 3ステップ目(2周目先頭): LEFT で継続")

	# 4. 最終ステップが移動コマンドのとき、is_moving 完了まで完了通知されないこと
	ev_node.snap_to_grid_pos(Vector2i(5, 5), MapEventData.Direction.DOWN)
	view.start_move_route(ev_node, {
		"route": [{ "code": "move_right" }],
		"repeat": false,
		"skippable": false,
		"wait_for_completion": true,
	}, session, "wk_last_move")
	view.tick_move_routes(0.016, session)
	_assert(ev_node.is_moving and not finished_keys.has("wk_last_move"), "最終ステップ移動中はまだ完了通知されない")
	ev_node.complete_current_step_immediately()
	view.tick_move_routes(0.016, session)
	_assert(finished_keys.has("wk_last_move") and not view.has_active_move_route(ev_node), "最終ステップの移動完了後に move_route_finished が発火")

	# 5. move_toward_player の副軸フォールバック（主軸に通行不可壁があるとき副軸へ移動）
	md.set_tile(1, Vector2i(5, 4), 1) # (6,4) -> (5,4) をブロック
	ev_node.snap_to_grid_pos(Vector2i(6, 4), MapEventData.Direction.DOWN)
	# player は (2,2) なので主軸=LEFT((5,4)は壁)、副軸=UP((6,3)は通行可)
	_assert(view.execute_move_route_step(ev_node, { "code": "move_toward_player" }, session), "move_toward_player 副軸フォールバック成功")
	ev_node.complete_current_step_immediately()
	_assert(ev_node.grid_pos == Vector2i(6, 3) and ev_node.direction == MapEventData.Direction.UP, "壁を迂回して副軸(UP -> 6,3)へ移動")

	# 6. バグ修正回帰: erase_event_by_scope_key() 時に移動ルートが即時キャンセル＆wait_key解放されること
	var ev_scope := MapRuntimeSession.build_event_scope_key(md.map_id, "ev_mover")
	view.start_move_route(ev_node, {
		"route": [{ "code": "turn_left" }, { "code": "turn_right" }],
		"repeat": false,
		"skippable": false,
		"wait_for_completion": true,
	}, session, "wk_erased")
	view.erase_event_by_scope_key(ev_scope)
	_assert(not view.has_active_move_route(ev_node) and finished_keys.has("wk_erased"), "erase_event_by_scope_key で移動ルートが即時キャンセル＆wait_key解放")

	# 7. バグ修正回帰: 非出現化(apply_event_page null)時に速度・頻度オーバーライドがリセットされること
	ev_node.set_move_speed_level(5)
	ev_node.set_move_frequency_level(1)
	ev_node.apply_event_page(null, ts, null, false)
	_assert(ev_node.get_effective_move_speed() == 3 and ev_node.get_effective_move_frequency() == 3, "apply_event_page(null) で速度・頻度オーバーライドがリセット")

	# 8. バグ修正回帰: self_flag_on で対象イベントが非出現になったとき同一ティック内で即キャンセルされること
	view.clear_erased_events()
	var p_vanish := MapEventPageData.new()
	p_vanish.conditions = [{ "type": "self_flag", "self_slot": 3, "expected_bool": false }]
	ev_node.event_data.pages = [p_vanish]
	session.set_self_flag(ev_scope, 3, false)
	ev_node.apply_event_page(p_vanish, ts, null, false)
	view.start_move_route(ev_node, {
		"route": [{ "code": "self_flag_on", "slot": 3 }, { "code": "turn_right" }],
		"repeat": false,
		"skippable": false,
		"wait_for_completion": true,
	}, session, "wk_vanish")
	view.tick_move_routes(0.016, session)
	_assert(not ev_node.is_active_on_map and not view.has_active_move_route(ev_node) and finished_keys.has("wk_vanish"), "self_flag_on で非出現化した瞬間に移動ルートが即時キャンセル＆wait_key解放")

	view.queue_free()
	await process_frame


func _test_runner_wait_and_non_wait() -> void:
	var env := _create_open_test_map()
	var md: MapData = env["map"]
	var ts: MapTilesetData = env["tileset"]
	var session := MapRuntimeSession.new()
	session.initialize_from_databases()
	var view := MapViewNode.new()
	root.add_child(view)
	view.load_map(md, ts, false)
	view.rebuild_characters(session)

	var runner := MapEventRunner.new()
	root.add_child(runner)

	runner.set_move_route_requested.connect(func(cfg: Dictionary, scope_key: String) -> void:
		var wait_key := str(cfg.get("wait_key", ""))
		var target_type := str(cfg.get("target_type", MapEventCommand.MOVE_ROUTE_TARGET_THIS_EVENT))
		var target: MapCharacterNode = null
		if target_type == MapEventCommand.MOVE_ROUTE_TARGET_PLAYER:
			target = view.get_player_node()
		else:
			var parts := scope_key.split("::")
			var tid := parts[parts.size() - 1] if parts.size() >= 2 else ""
			target = view.find_event_node_by_id(tid)
		if target == null:
			if not wait_key.is_empty():
				runner.notify_move_route_finished(wait_key)
			return
		view.start_move_route(target, cfg, session, wait_key)
	)
	view.move_route_finished.connect(func(_ch: MapCharacterNode, wkey: String) -> void:
		if not wkey.is_empty():
			runner.notify_move_route_finished(wkey)
	)

	var ev := md.events[0]
	var page := MapEventPageData.new()
	page.commands = [
		{
			"type": MapEventCommand.TYPE_SET_MOVE_ROUTE,
			"target_type": MapEventCommand.MOVE_ROUTE_TARGET_THIS_EVENT,
			"route": [{ "code": "turn_left" }, { "code": "turn_up" }],
			"repeat": false,
			"skippable": false,
			"wait_for_completion": true,
		},
		{
			"type": MapEventCommand.TYPE_SET_FLAG,
			"flag_key": "after_wait",
			"operation": "on",
		},
	]

	# 非同期でイベント開始し、完了前は after_wait が OFF、ティック完了後に ON になることを確認
	var run_done := { "done": false }
	var run_coro := func() -> void:
		await runner.run_event_page(ev, page, session, md.map_id)
		run_done["done"] = true
	run_coro.call()

	await process_frame
	_assert(not session.get_flag("after_wait"), "wait_for_completion=true: ルート完了前は後続コマンドを実行しない")
	view.tick_move_routes(0.016, session)
	await process_frame
	_assert(not session.get_flag("after_wait"), "wait_for_completion=true: 1ステップ目完了後もまだ待機中")
	view.tick_move_routes(0.016, session)
	await process_frame
	await process_frame
	_assert(session.get_flag("after_wait") and bool(run_done["done"]), "wait_for_completion=true: 最終ステップ完了後に後続コマンドが実行される")

	# wait=false (repeat=true) は即座に後続コマンドへ進むこと
	var page_nowait := MapEventPageData.new()
	page_nowait.commands = [
		{
			"type": MapEventCommand.TYPE_SET_MOVE_ROUTE,
			"target_type": MapEventCommand.MOVE_ROUTE_TARGET_PLAYER,
			"route": [{ "code": "turn_left" }, { "code": "turn_right" }],
			"repeat": true,
			"skippable": false,
			"wait_for_completion": true,
		},
		{
			"type": MapEventCommand.TYPE_SET_FLAG,
			"flag_key": "after_repeat",
			"operation": "on",
		},
	]
	await runner.run_event_page(ev, page_nowait, session, md.map_id)
	_assert(session.get_flag("after_repeat"), "repeat=true はウェイトせず即座に後続コマンドを実行する")
	_assert(view.has_active_move_route(view.get_player_node()), "プレイヤーの repeat 移動ルートがバックグラウンドで継続中")

	runner.queue_free()
	view.queue_free()
	await process_frame


func _test_editor_ui_and_checkbox_exclusivity() -> void:
	var editor := MapEventCommandEditor.new()
	root.add_child(editor)
	var ev := MapEventData.new()
	ev.event_id = "ev_ed_mr"
	var mr_cmd := MapEventCommand.create_default(MapEventCommand.TYPE_SET_MOVE_ROUTE)
	mr_cmd["route"] = [
		MapEventCommand.create_default_move_route_step("move_down"),
		MapEventCommand.create_default_move_route_step("self_flag_on"),
		MapEventCommand.create_default_move_route_step("change_speed"),
		MapEventCommand.create_default_move_route_step("change_frequency"),
		MapEventCommand.create_default_move_route_step("change_opacity"),
		MapEventCommand.create_default_move_route_step("play_se"),
	]
	ev.commands = [mr_cmd]
	editor.open_for_event(ev)
	editor._selected_idx = 0
	editor._rebuild_detail()
	_assert(editor._detail_box.get_child_count() > 0, "エディタが set_move_route 詳細フォームを構築")

	var repeat_cb := editor._detail_box.find_child("MoveRouteRepeatCheckBox", true, false) as CheckBox
	var skip_cb := editor._detail_box.find_child("MoveRouteSkippableCheckBox", true, false) as CheckBox
	var wait_cb := editor._detail_box.find_child("MoveRouteWaitCheckBox", true, false) as CheckBox
	_assert(repeat_cb != null and skip_cb != null and wait_cb != null, "3種チェックボックスが生成されている")
	_assert(not repeat_cb.button_pressed and not skip_cb.button_pressed and wait_cb.button_pressed, "初期チェック状態: repeat=OFF, skip=OFF, wait=ON")

	# 繰り返す ON -> ウェイト自動で OFF
	repeat_cb.button_pressed = true
	_assert(bool(mr_cmd["repeat"]) == true and bool(mr_cmd["wait_for_completion"]) == false and not wait_cb.button_pressed, "UI排他: 繰り返すONでウェイトが自動でOFF")

	# 飛ばす ON は両方と独立に同時設定可能
	skip_cb.button_pressed = true
	_assert(bool(mr_cmd["skippable"]) == true and bool(mr_cmd["repeat"]) == true, "UI独立: 移動できない場合は飛ばすは繰り返しと同時にON可能")

	# ウェイト ON -> 繰り返す自動で OFF（飛ばすは維持）
	wait_cb.button_pressed = true
	_assert(bool(mr_cmd["wait_for_completion"]) == true and bool(mr_cmd["repeat"]) == false and not repeat_cb.button_pressed and bool(mr_cmd["skippable"]) == true, "UI排他: ウェイトONで繰り返すが自動でOFF、飛ばすは維持")

	# バグ修正回帰: 別の set_move_route コマンドへ切り替えると _move_route_selected_idx がリセットされること
	editor._move_route_selected_idx = 3
	var mr_cmd2 := MapEventCommand.create_default(MapEventCommand.TYPE_SET_MOVE_ROUTE)
	mr_cmd2["route"] = [MapEventCommand.create_default_move_route_step("move_up"), MapEventCommand.create_default_move_route_step("move_left")]
	ev.commands.append(mr_cmd2)
	editor._selected_idx = 1
	editor._rebuild_detail()
	_assert(editor._move_route_selected_idx == -1, "別コマンドへ切替時に _move_route_selected_idx が -1 にリセットされる")

	editor.queue_free()
	await process_frame
