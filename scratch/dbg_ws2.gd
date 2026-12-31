extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var ps := load("res://core/scenes/title/game_title_scene.tscn") as PackedScene
	var title := ps.instantiate()
	root.add_child(title)
	await process_frame
	await process_frame

	var load_btn: Button = title.get("load_game_button")
	load_btn.pressed.emit()
	await process_frame
	await process_frame

	var t_session := MapRuntimeSession.new()
	var orig_auto_path := t_session.get_save_slot_path(MapRuntimeSession.AUTO_SAVE_SLOT_ID)
	var orig_auto_exists := FileAccess.file_exists(orig_auto_path)
	var orig_auto_raw := ""
	if orig_auto_exists:
		var arf := FileAccess.open(orig_auto_path, FileAccess.READ)
		if arf != null:
			orig_auto_raw = arf.get_as_text()
			arf.close()
		DirAccess.remove_absolute(orig_auto_path)

	for si in range(1, MapRuntimeSession.SAVE_SLOT_COUNT + 1):
		t_session.gold = 1000 + si
		t_session.save_to_slot(si, { "map_name": "T%d" % si, "player_x": si, "player_y": si })
	t_session.gold = 1004
	t_session.save_to_slot(4, { "map_name": "LAST4", "player_x": 4, "player_y": 4 })

	var load_win_panel: PanelContainer = title.get("_load_window_panel")
	(load_win_panel.find_child("LoadModeButton", true, false) as Button).pressed.emit()
	for i in range(6):
		await process_frame
		var sc: ScrollContainer = title.get("_load_slots_scroll")
		var btn4 := load_win_panel.find_child("SlotActionButton_4", true, false) as Button
		var card4: Control = btn4.get_parent().get_parent().get_parent() as Control if btn4 != null else null
		var vsb := sc.get_v_scroll_bar() if sc != null else null
		print("frame %d: scroll_y=%d vsb_max=%s sc_rect=%s c4_rect=%s" % [
			i,
			sc.scroll_vertical if sc != null else -1,
			str(vsb.max_value) if vsb != null else "null",
			str(sc.get_global_rect()) if sc != null else "null",
			str(card4.get_global_rect()) if card4 != null else "null"
		])

	if orig_auto_exists:
		var awf := FileAccess.open(orig_auto_path, FileAccess.WRITE)
		if awf != null:
			awf.store_string(orig_auto_raw)
			awf.close()
	quit(0)
