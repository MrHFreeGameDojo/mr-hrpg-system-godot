extends SceneTree

## イベントコマンド「タイルセットの変更」「指定位置の情報取得」の単体・UI検証テスト。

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
	_test_command_registry_and_summary()
	_test_location_info_resolution()
	_test_tileset_override_save_and_reset()
	await _test_runner_and_map_view()
	await _test_editor_forms()


func _test_tileset_override_save_and_reset() -> void:
	var session := MapRuntimeSession.new()
	session.initialize_from_databases()
	_assert(session.get_tileset_id_override().is_empty(), "初期状態では tileset override は空")

	var test_slot := 99
	var save_path := session.get_save_slot_path(test_slot)
	# 1. 通常マップ表示・初期化時はキー自体をセーブデータに保存しない
	var res_no_ov := session.save_to_slot(test_slot, { "map_id": "map_a", "map_name": "MapA" })
	_assert(bool(res_no_ov.get("ok", false)), "未変更状態でセーブ成功")
	var raw_no_ov := FileAccess.get_file_as_string(save_path)
	var parsed_no_ov = JSON.parse_string(raw_no_ov)
	_assert(typeof(parsed_no_ov) == TYPE_DICTIONARY and not (parsed_no_ov as Dictionary).has("current_tileset_id_override"), "未変更時はセーブデータに current_tileset_id_override が保存されない")

	# 2. イベントコマンド「タイルセットの変更」相当で設定したときのみ保存され、ロードで復元される
	session.set_tileset_id_override("castle_ts")
	var res_with_ov := session.save_to_slot(test_slot, { "map_id": "map_a", "map_name": "MapA" })
	_assert(bool(res_with_ov.get("ok", false)), "変更状態でセーブ成功")
	var raw_with_ov := FileAccess.get_file_as_string(save_path)
	var parsed_with_ov = JSON.parse_string(raw_with_ov)
	_assert(typeof(parsed_with_ov) == TYPE_DICTIONARY and str((parsed_with_ov as Dictionary).get("current_tileset_id_override", "")) == "castle_ts", "変更時はセーブデータに current_tileset_id_override が保存される")

	var loaded_session := MapRuntimeSession.new()
	loaded_session.initialize_from_databases()
	var load_res := loaded_session.load_from_slot(test_slot)
	_assert(bool(load_res.get("ok", false)), "セーブスロットロード成功")
	_assert(loaded_session.get_tileset_id_override() == "castle_ts", "ロード後に保存されたタイルセットIDが復元される")

	# テスト用セーブファイルをクリーンアップ
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))

	# 3. クリア（別マップ移動時）で空に戻る
	loaded_session.clear_tileset_id_override()
	_assert(loaded_session.get_tileset_id_override().is_empty(), "clear_tileset_id_override で初期化される")


func _test_command_registry_and_summary() -> void:
	var has_change_ts := false
	var has_loc_info := false
	for entry: Dictionary in MapEventCommand.COMMAND_TYPE_LIST:
		var t := str(entry.get("type", ""))
		if t == MapEventCommand.TYPE_CHANGE_TILESET:
			has_change_ts = true
		elif t == MapEventCommand.TYPE_GET_LOCATION_INFO:
			has_loc_info = true
	_assert(has_change_ts, "COMMAND_TYPE_LIST に change_tileset が登録されている")
	_assert(has_loc_info, "COMMAND_TYPE_LIST に get_location_info が登録されている")

	var ts_cmd := MapEventCommand.create_default(MapEventCommand.TYPE_CHANGE_TILESET)
	_assert(str(ts_cmd.get("type", "")) == MapEventCommand.TYPE_CHANGE_TILESET, "change_tileset default type")
	var ts_db := TilesetDatabase.new()
	var ts_a := MapTilesetData.new()
	ts_a.tileset_id = "castle_ts"
	ts_a.tileset_name = "お城"
	ts_db.tilesets.append(ts_a)
	ts_cmd["tileset_id"] = "castle_ts"
	var ts_summary := MapEventCommand.format_summary(ts_cmd, { "tileset_db": ts_db })
	_assert(ts_summary.contains("お城") and ts_summary.contains("castle_ts"), "change_tileset summary contains tileset name and id: %s" % ts_summary)

	var li_cmd := MapEventCommand.create_default(MapEventCommand.TYPE_GET_LOCATION_INFO)
	_assert(str(li_cmd.get("type", "")) == MapEventCommand.TYPE_GET_LOCATION_INFO, "get_location_info default type")
	_assert(MapEventCommand.LOCATION_INFO_TYPE_OPTIONS.size() == 7, "LOCATION_INFO_TYPE_OPTIONS は7項目")
	li_cmd["var_key"] = "3"
	li_cmd["info_type"] = "region"
	li_cmd["coord_mode"] = "direct"
	li_cmd["target_x"] = 4
	li_cmd["target_y"] = 7
	var li_summary_dir := MapEventCommand.format_summary(li_cmd, {})
	_assert(li_summary_dir.contains("リージョン") and li_summary_dir.contains("(4, 7)"), "get_location_info direct summary: %s" % li_summary_dir)

	li_cmd["coord_mode"] = "variable"
	li_cmd["x_var_key"] = "10"
	li_cmd["y_var_key"] = "11"
	var li_summary_var := MapEventCommand.format_summary(li_cmd, {})
	_assert(li_summary_var.contains("変数(10, 11)"), "get_location_info variable summary: %s" % li_summary_var)


func _test_location_info_resolution() -> void:
	var map_data := MapData.new()
	map_data.width = 5
	map_data.height = 5
	map_data.ensure_layer_sizes()

	var ts := MapTilesetData.new()
	ts.tileset_id = "test_ts"
	ts.ensure_autotile_arrays()
	ts.set_terrain_tag(1, 5)
	ts.set_background_tag(1, 12)
	ts.set_terrain_tag(2, 9)
	ts.set_background_tag(2, 0)

	var pos := Vector2i(2, 3)
	map_data.set_tile(1, pos, 1)
	map_data.set_tile(2, pos, 2)
	map_data.set_tile(3, pos, 7)
	map_data.set_region(pos, 42)

	var ev := MapEventData.new()
	ev.event_id = "event_15"
	ev.grid_pos = pos
	map_data.events.append(ev)

	_assert(MapData.parse_event_numeric_id("event_15", 1) == 15, "parse_event_numeric_id('event_15') == 15")
	_assert(MapData.parse_event_numeric_id("8", 1) == 8, "parse_event_numeric_id('8') == 8")
	_assert(MapData.parse_event_numeric_id("npc_shop", 3) == 3, "parse_event_numeric_id fallback == 3")

	_assert(MapEventCommand.resolve_location_info_value("terrain_tag", pos, map_data, ts) == 9, "terrain_tag resolves top non-zero tag (9)")
	_assert(MapEventCommand.resolve_location_info_value("background_tag", pos, map_data, ts) == 12, "background_tag resolves lower non-zero tag (12)")
	_assert(MapEventCommand.resolve_location_info_value("event_id", pos, map_data, ts) == 15, "event_id resolves 15")
	_assert(MapEventCommand.resolve_location_info_value("event_id", pos, map_data, ts, 99) == 99, "event_id respects override 99")
	_assert(MapEventCommand.resolve_location_info_value("layer1_tile_id", pos, map_data, ts) == 1, "layer1_tile_id == 1")
	_assert(MapEventCommand.resolve_location_info_value("layer2_tile_id", pos, map_data, ts) == 2, "layer2_tile_id == 2")
	_assert(MapEventCommand.resolve_location_info_value("layer3_tile_id", pos, map_data, ts) == 7, "layer3_tile_id == 7")
	_assert(MapEventCommand.resolve_location_info_value("region", pos, map_data, ts) == 42, "region == 42")

	var oob := Vector2i(-1, 99)
	_assert(MapEventCommand.resolve_location_info_value("terrain_tag", oob, map_data, ts) == 0, "OOB terrain_tag == 0")
	_assert(MapEventCommand.resolve_location_info_value("layer1_tile_id", oob, map_data, ts) == MapData.EMPTY_TILE, "OOB layer1_tile_id == -1")


func _test_runner_and_map_view() -> void:
	var map_data := MapData.new()
	map_data.width = 4
	map_data.height = 4
	map_data.ensure_layer_sizes()

	var ts1 := MapTilesetData.new()
	ts1.tileset_id = "ts_1"
	ts1.ensure_autotile_arrays()
	var ts2 := MapTilesetData.new()
	ts2.tileset_id = "ts_2"
	ts2.ensure_autotile_arrays()

	var view := MapViewNode.new()
	root.add_child(view)
	view.load_map(map_data, ts1, false)
	_assert(view.tileset_data == ts1, "initial tileset is ts1")
	view.change_tileset(ts2)
	_assert(view.tileset_data == ts2, "change_tileset updated tileset_data to ts2")
	view.queue_free()

	var runner := MapEventRunner.new()
	root.add_child(runner)
	var received_ts: Array[String] = []
	var received_li: Array[Dictionary] = []
	runner.change_tileset_requested.connect(func(tid: String) -> void:
		received_ts.append(tid)
	)
	runner.get_location_info_requested.connect(func(c: Dictionary) -> void:
		received_li.append(c)
	)
	var session := MapRuntimeSession.new()
	session.initialize_from_databases()
	var ev := MapEventData.new()
	ev.event_id = "ev_test"
	var p := MapEventPageData.new()
	p.commands = [
		{ "type": MapEventCommand.TYPE_CHANGE_TILESET, "tileset_id": "ts_2" },
		{
			"type": MapEventCommand.TYPE_GET_LOCATION_INFO,
			"var_key": "1",
			"info_type": "region",
			"coord_mode": "direct",
			"target_x": 1,
			"target_y": 2,
		},
	]
	ev.pages = [p]
	await runner.run_event_page(ev, p, session, "test_map")
	_assert(received_ts.size() == 1 and received_ts[0] == "ts_2", "runner emitted change_tileset_requested('ts_2')")
	_assert(received_li.size() == 1 and str(received_li[0].get("info_type", "")) == "region", "runner emitted get_location_info_requested")
	runner.queue_free()
	await process_frame


func _test_editor_forms() -> void:
	var editor := MapEventCommandEditor.new()
	root.add_child(editor)
	var ev := MapEventData.new()
	ev.event_id = "ev_editor"
	var p := MapEventPageData.new()
	p.commands = [
		MapEventCommand.create_default(MapEventCommand.TYPE_CHANGE_TILESET),
		MapEventCommand.create_default(MapEventCommand.TYPE_GET_LOCATION_INFO),
	]
	ev.pages = [p]
	editor.open_for_event(ev)
	editor._selected_idx = 0
	editor._rebuild_detail()
	_assert(editor._detail_box.get_child_count() > 0, "editor built detail UI for change_tileset")
	editor._selected_idx = 1
	editor._rebuild_detail()
	_assert(editor._detail_box.get_child_count() > 0, "editor built detail UI for get_location_info")
	editor.queue_free()
	await process_frame
