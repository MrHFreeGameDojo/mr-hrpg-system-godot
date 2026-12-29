extends SceneTree

## イベント移動速度・移動頻度、および「イベントの位置設定」「隊列メンバーの集合」「マップのスクロール」検証テスト。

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
	_test_move_speed_and_frequency_data()
	_test_command_registry_and_summaries()
	await _test_map_view_and_runner()
	await _test_editor_forms()


func _test_move_speed_and_frequency_data() -> void:
	var p := MapEventPageData.new()
	_assert(p.move_speed == 3, "default move_speed is 3 (通常)")
	_assert(p.move_frequency == 3, "default move_frequency is 3 (通常)")

	var s1 := MapEventPageData.move_speed_to_tiles_per_sec(1)
	var s2 := MapEventPageData.move_speed_to_tiles_per_sec(2)
	var s3 := MapEventPageData.move_speed_to_tiles_per_sec(3)
	var s4 := MapEventPageData.move_speed_to_tiles_per_sec(4)
	var s5 := MapEventPageData.move_speed_to_tiles_per_sec(5)
	_assert(s1 < s2 and s2 < s3 and s3 < s4 and s4 < s5, "move_speed strictly increases 1->5")

	var f1 := MapEventPageData.move_frequency_to_wait_sec(1)
	var f2 := MapEventPageData.move_frequency_to_wait_sec(2)
	var f3 := MapEventPageData.move_frequency_to_wait_sec(3)
	var f4 := MapEventPageData.move_frequency_to_wait_sec(4)
	var f5 := MapEventPageData.move_frequency_to_wait_sec(5)
	_assert(f1 > f2 and f2 > f3 and f3 > f4 and f4 > f5 and f5 == 0.0, "move_frequency wait strictly decreases 1->5 (5==0.0)")

	p.move_speed = 5
	p.move_frequency = 1
	var dup := p.duplicate_page()
	_assert(dup.move_speed == 5 and dup.move_frequency == 1, "duplicate_page preserves move_speed & move_frequency")

	var node := MapCharacterNode.new()
	node.apply_event_page(p, null, null, false)
	_assert(node.get_effective_move_speed() == 5, "MapCharacterNode effective move_speed == 5")
	_assert(node.get_effective_move_frequency() == 1, "MapCharacterNode effective move_frequency == 1")
	_assert(is_equal_approx(node.move_speed_tiles, s5), "MapCharacterNode move_speed_tiles updated to level 5")
	node.free()


func _test_command_registry_and_summaries() -> void:
	var has_loc := false
	var has_gather := false
	var has_scroll := false
	for entry: Dictionary in MapEventCommand.COMMAND_TYPE_LIST:
		var t := str(entry.get("type", ""))
		if t == MapEventCommand.TYPE_SET_EVENT_LOCATION:
			has_loc = true
		elif t == MapEventCommand.TYPE_GATHER_FOLLOWERS:
			has_gather = true
		elif t == MapEventCommand.TYPE_SCROLL_MAP:
			has_scroll = true
	_assert(has_loc, "COMMAND_TYPE_LIST に set_event_location が登録されている")
	_assert(has_gather, "COMMAND_TYPE_LIST に gather_followers が登録されている")
	_assert(has_scroll, "COMMAND_TYPE_LIST に scroll_map が登録されている")

	var loc_dir := MapEventCommand.create_default(MapEventCommand.TYPE_SET_EVENT_LOCATION)
	loc_dir["target_x"] = 6
	loc_dir["target_y"] = 8
	loc_dir["direction"] = 2
	var s_dir := MapEventCommand.format_summary(loc_dir, {})
	_assert(s_dir.contains("(6, 8)") and s_dir.contains("右"), "set_event_location direct summary: %s" % s_dir)

	var loc_var := MapEventCommand.create_default(MapEventCommand.TYPE_SET_EVENT_LOCATION)
	loc_var["mode"] = "variable"
	loc_var["x_var_key"] = "4"
	loc_var["y_var_key"] = "5"
	var s_var := MapEventCommand.format_summary(loc_var, {})
	_assert(s_var.contains("変数(4, 5)"), "set_event_location variable summary: %s" % s_var)

	var loc_swap := MapEventCommand.create_default(MapEventCommand.TYPE_SET_EVENT_LOCATION)
	loc_swap["mode"] = "swap"
	loc_swap["swap_event_id"] = "ev_b"
	var s_swap := MapEventCommand.format_summary(loc_swap, {})
	_assert(s_swap.contains("ev_b"), "set_event_location swap summary: %s" % s_swap)

	var gather_cmd := MapEventCommand.create_default(MapEventCommand.TYPE_GATHER_FOLLOWERS)
	_assert(MapEventCommand.format_summary(gather_cmd, {}).contains("隊列メンバーの集合"), "gather_followers summary")

	var scroll_cmd := MapEventCommand.create_default(MapEventCommand.TYPE_SCROLL_MAP)
	scroll_cmd["direction"] = 3
	scroll_cmd["distance"] = 5
	scroll_cmd["speed"] = 4
	var s_scroll := MapEventCommand.format_summary(scroll_cmd, {})
	_assert(s_scroll.contains("上") and s_scroll.contains("5マス") and s_scroll.contains("速度:4"), "scroll_map summary: %s" % s_scroll)


func _test_map_view_and_runner() -> void:
	var map_data := MapData.new()
	map_data.width = 10
	map_data.height = 10
	map_data.ensure_layer_sizes()

	var ev_a := MapEventData.new()
	ev_a.event_id = "ev_a"
	ev_a.grid_pos = Vector2i(1, 2)
	var ev_b := MapEventData.new()
	ev_b.event_id = "ev_b"
	ev_b.grid_pos = Vector2i(7, 8)
	map_data.events.append(ev_a)
	map_data.events.append(ev_b)

	var view := MapViewNode.new()
	root.add_child(view)
	view.load_map(map_data, MapTilesetData.new(), true)
	var node_a := view.find_event_node_by_id("ev_a")
	var node_b := view.find_event_node_by_id("ev_b")
	_assert(node_a != null and node_b != null, "find_event_node_by_id found ev_a & ev_b")

	view.set_event_location_or_swap(node_a, "direct", Vector2i(4, 5), null, 2)
	_assert(node_a.grid_pos == Vector2i(4, 5) and node_a.direction == 2, "direct move set pos (4,5) and dir=2")

	view.set_event_location_or_swap(node_a, "swap", Vector2i.ZERO, node_b, 1)
	_assert(node_a.grid_pos == Vector2i(7, 8) and node_b.grid_pos == Vector2i(4, 5), "swap exchanged ev_a and ev_b positions")
	_assert(node_a.direction == 1, "swap applied new direction to target")

	# バグ修正回帰: swap相手が null の場合に (0,0) へ落ちないこと
	view.set_event_location_or_swap(node_a, "swap", Vector2i.ZERO, null, 3)
	_assert(node_a.grid_pos == Vector2i(7, 8) and node_a.direction == 1, "swap with null does not move target to (0,0)")

	# バグ修正回帰: change_tileset がイベントの向きを維持すること
	view.change_tileset(MapTilesetData.new())
	_assert(node_a.direction == 1, "change_tileset preserves event direction")
	view.queue_free()

	var runner := MapEventRunner.new()
	root.add_child(runner)
	var flags := { "loc": false, "gather": false, "scroll": false }
	runner.set_event_location_requested.connect(func(_c: Dictionary, _s: String) -> void:
		flags["loc"] = true
	)
	runner.gather_followers_requested.connect(func() -> void:
		flags["gather"] = true
	)
	runner.scroll_map_requested.connect(func(_cfg: Dictionary) -> void:
		flags["scroll"] = true
	)
	var session := MapRuntimeSession.new()
	session.initialize_from_databases()
	var ev := MapEventData.new()
	ev.event_id = "ev_run"
	var page := MapEventPageData.new()
	page.commands = [
		MapEventCommand.create_default(MapEventCommand.TYPE_SET_EVENT_LOCATION),
		MapEventCommand.create_default(MapEventCommand.TYPE_GATHER_FOLLOWERS),
		{ "type": MapEventCommand.TYPE_SCROLL_MAP, "direction": 0, "distance": 2, "speed": 3, "wait_for_completion": false },
	]
	ev.pages = [page]
	await runner.run_event_page(ev, page, session, "test_map")
	_assert(bool(flags["loc"]) and bool(flags["gather"]) and bool(flags["scroll"]), "runner emitted all 3 signals")
	runner.queue_free()
	await process_frame


func _test_editor_forms() -> void:
	var editor := MapEventCommandEditor.new()
	root.add_child(editor)
	var ev := MapEventData.new()
	ev.event_id = "ev_ed"
	var p := MapEventPageData.new()
	p.commands = [
		MapEventCommand.create_default(MapEventCommand.TYPE_SET_EVENT_LOCATION),
		MapEventCommand.create_default(MapEventCommand.TYPE_GATHER_FOLLOWERS),
		MapEventCommand.create_default(MapEventCommand.TYPE_SCROLL_MAP),
	]
	ev.pages = [p]
	editor.open_for_event(ev)
	for i in range(3):
		editor._selected_idx = i
		editor._rebuild_detail()
		_assert(editor._detail_box.get_child_count() > 0, "editor built detail UI for cmd #%d" % i)
	editor.queue_free()
	await process_frame
