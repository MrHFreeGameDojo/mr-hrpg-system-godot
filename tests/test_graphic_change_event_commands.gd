extends SceneTree

## イベントコマンド「ウィンドウ画像の変更」「味方の画像変更」「乗り物の画像変更」の単体・UI検証テスト。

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
	_test_state_commands_and_overrides()
	await _test_window_skin_refresh_and_editor_forms()


func _test_registry_and_summaries() -> void:
	var has_ws := false
	var has_actor := false
	var has_vehicle := false
	for entry: Dictionary in MapEventCommand.COMMAND_TYPE_LIST:
		var t := str(entry.get("type", ""))
		if t == MapEventCommand.TYPE_CHANGE_WINDOW_SKIN:
			has_ws = true
		elif t == MapEventCommand.TYPE_CHANGE_ACTOR_GRAPHIC:
			has_actor = true
		elif t == MapEventCommand.TYPE_CHANGE_VEHICLE_GRAPHIC:
			has_vehicle = true
	_assert(has_ws, "COMMAND_TYPE_LIST に change_window_skin が登録されている")
	_assert(has_actor, "COMMAND_TYPE_LIST に change_actor_graphic が登録されている")
	_assert(has_vehicle, "COMMAND_TYPE_LIST に change_vehicle_graphic が登録されている")
	_assert(MapEventCommand.ACTOR_GRAPHIC_SLOT_OPTIONS.size() == 5, "味方画像種別が5種別登録されている")
	_assert(MapEventCommand.is_state_command_type(MapEventCommand.TYPE_CHANGE_WINDOW_SKIN), "change_window_skin は state command")
	_assert(MapEventCommand.is_state_command_type(MapEventCommand.TYPE_CHANGE_ACTOR_GRAPHIC), "change_actor_graphic は state command")
	_assert(MapEventCommand.is_state_command_type(MapEventCommand.TYPE_CHANGE_VEHICLE_GRAPHIC), "change_vehicle_graphic は state command")

	var ws_cmd := MapEventCommand.create_default(MapEventCommand.TYPE_CHANGE_WINDOW_SKIN)
	ws_cmd["window_skin_path"] = "res://resources/rtp/standard/graphics/window/Window.png"
	var ws_sum := MapEventCommand.format_summary(ws_cmd, {})
	_assert(ws_sum.contains("Window.png"), "change_window_skin summary: %s" % ws_sum)

	var ag_cmd := MapEventCommand.create_default(MapEventCommand.TYPE_CHANGE_ACTOR_GRAPHIC)
	ag_cmd["slot_key"] = "cutin_graphic_path"
	ag_cmd["graphic_value"] = "res://test/hero_cutin.png"
	var ag_sum := MapEventCommand.format_summary(ag_cmd, {})
	_assert(ag_sum.contains("カットイン") and ag_sum.contains("hero_cutin.png"), "change_actor_graphic summary: %s" % ag_sum)

	var vg_cmd := MapEventCommand.create_default(MapEventCommand.TYPE_CHANGE_VEHICLE_GRAPHIC)
	vg_cmd["vehicle_type"] = "airship"
	vg_cmd["graphic_path"] = "res://test/airship_alt.png"
	var vg_sum := MapEventCommand.format_summary(vg_cmd, {})
	_assert(vg_sum.contains("飛行船") and vg_sum.contains("airship_alt.png"), "change_vehicle_graphic summary: %s" % vg_sum)


func _test_state_commands_and_overrides() -> void:
	var session := MapRuntimeSession.new()
	session.initialize_from_databases()

	# ウィンドウ画像変更
	var test_skin := "res://resources/rtp/standard/graphics/window/Window_Alt.png"
	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_CHANGE_WINDOW_SKIN,
		"window_skin_path": test_skin,
	}, session)
	_assert(session.window_skin_path_override == test_skin, "session.window_skin_path_override updated")
	_assert(WindowSkinHelper.resolve_active_window_skin_path() == test_skin, "WindowSkinHelper resolves runtime override")
	_assert(session.get_active_window_skin_path() == test_skin, "session.get_active_window_skin_path() matches")

	# 味方画像変更（5種別すべて）
	var target_aid := ""
	if not session.party.is_empty() and session.party[0] != null and session.party[0].get_source_data() != null:
		target_aid = session.party[0].get_source_data().battler_id
	elif session.battler_db != null:
		for b: BattlerData in session.battler_db.battlers:
			if b != null and b.is_ally:
				target_aid = b.battler_id
				break
	_assert(not target_aid.is_empty(), "テスト対象の味方バトラーが存在する: %s" % target_aid)
	var test_slots := {
		"walk_graphic_path": "res://test/walk_alt.png",
		"map_face_id": "face_map_alt",
		"battle_face_id": "face_battle_alt",
		"status_portrait_path": "res://test/status_alt.png",
		"cutin_graphic_path": "res://test/cutin_alt.png",
	}
	for slot_key: String in test_slots.keys():
		var val := str(test_slots[slot_key])
		MapEventCommand.apply_state_command({
			"type": MapEventCommand.TYPE_CHANGE_ACTOR_GRAPHIC,
			"actor_id": target_aid,
			"slot_key": slot_key,
			"graphic_value": val,
		}, session)
		_assert(session.get_actor_graphic(target_aid, slot_key) == val, "actor graphic updated: %s = %s" % [slot_key, val])

	# 乗り物画像変更（海上船・飛行船）
	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_CHANGE_VEHICLE_GRAPHIC,
		"vehicle_type": "ship",
		"graphic_path": "res://test/ship_alt.png",
	}, session)
	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_CHANGE_VEHICLE_GRAPHIC,
		"vehicle_type": "airship",
		"graphic_path": "res://test/airship_alt.png",
	}, session)
	_assert(session.get_vehicle_walk_graphic_path(MapRuntimeSession.VEHICLE_SHIP) == "res://test/ship_alt.png", "ship graphic override updated")
	_assert(session.get_vehicle_walk_graphic_path(MapRuntimeSession.VEHICLE_AIRSHIP) == "res://test/airship_alt.png", "airship graphic override updated")

	# クリア確認（システムDB既定へ戻す）
	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_CHANGE_WINDOW_SKIN,
		"window_skin_path": "",
	}, session)
	_assert(session.window_skin_path_override.is_empty(), "window skin override cleared")
	_assert(WindowSkinHelper.runtime_window_skin_override.is_empty(), "WindowSkinHelper runtime override cleared")

	# バグ修正回帰: restore_actor_original_graphics() で元画像パスへ復元されること
	var orig_cutin_before := ""
	if session.battler_db != null:
		var b_ref := session.battler_db.get_battler_by_id(target_aid)
		if b_ref != null:
			orig_cutin_before = b_ref.cutin_graphic_path
	_assert(orig_cutin_before == "res://test/cutin_alt.png", "override applied to runtime BattlerData")
	session.restore_actor_original_graphics(target_aid)
	var restored_cutin := ""
	if session.battler_db != null:
		var b_ref2 := session.battler_db.get_battler_by_id(target_aid)
		if b_ref2 != null:
			restored_cutin = b_ref2.cutin_graphic_path
	_assert(restored_cutin != "res://test/cutin_alt.png", "restore_actor_original_graphics restored original cutin path")


func _test_window_skin_refresh_and_editor_forms() -> void:
	var panel := PanelContainer.new()
	root.add_child(panel)
	WindowSkinHelper.apply_window_style(panel, 8.0, 8.0, 8.0, 8.0)
	WindowSkinHelper.refresh_window_skins_in_tree(panel)
	_assert(panel.get_theme_stylebox("panel") is WindowSkinStyleBox, "panel uses WindowSkinStyleBox")
	panel.queue_free()

	var editor := MapEventCommandEditor.new()
	root.add_child(editor)
	var ev := MapEventData.new()
	ev.event_id = "ev_gfx"
	var p := MapEventPageData.new()
	p.commands = [
		MapEventCommand.create_default(MapEventCommand.TYPE_CHANGE_WINDOW_SKIN),
		MapEventCommand.create_default(MapEventCommand.TYPE_CHANGE_ACTOR_GRAPHIC),
		MapEventCommand.create_default(MapEventCommand.TYPE_CHANGE_VEHICLE_GRAPHIC),
	]
	ev.pages = [p]
	editor.open_for_event(ev)
	for i in range(3):
		editor._selected_idx = i
		editor._rebuild_detail()
		_assert(editor._detail_box.get_child_count() > 0, "editor built detail UI for cmd #%d" % i)
	editor.queue_free()
	await process_frame
