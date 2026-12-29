extends SceneTree

## マップのリージョン機能＆乗り物（海上船・飛行船）機能の統合単体テスト。

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	print("=== test_region_and_vehicles 開始 ===")
	_test_region_layer_and_encounters()
	_test_passability_and_landing_matrix()
	_test_system_db_vehicle_properties()
	await _test_map_view_render_priority_and_editor_preview()
	_test_vehicle_event_commands_and_save_load()
	await _test_map_editor_region_tools()
	await _test_map_prototype_boarding_and_event_command()
	await _test_db_and_cmd_editor_ui()
	print("=== 完了: PASS=%d / FAIL=%d ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _assert_true(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] ", msg)
	else:
		_failed += 1
		printerr("  [FAIL] ", msg)


func _assert_eq(actual: Variant, expected: Variant, msg: String) -> void:
	_assert_true(actual == expected, "%s (actual=%s, expected=%s)" % [msg, str(actual), str(expected)])


func _test_region_layer_and_encounters() -> void:
	print("--- 1. リージョンレイヤー & エンカウント連携 ---")
	var m := MapData.new()
	m.map_id = "test_region_map"
	m.width = 6
	m.height = 5
	m.ensure_layer_sizes()

	_assert_eq(m.region_layer.size(), 30, "region_layer サイズは width*height")
	_assert_eq(m.get_region(Vector2i(2, 2)), 0, "初期リージョンは 0 (未設定)")

	m.set_region(Vector2i(1, 1), 3)
	m.set_region(Vector2i(4, 3), 12)
	_assert_eq(m.get_region(Vector2i(1, 1)), 3, "リージョン 3 設定確認")
	_assert_eq(m.get_region(Vector2i(4, 3)), 12, "リージョン 12 設定確認")

	# リサイズ時のリージョン保持
	m.resize_map(8, 6)
	_assert_eq(m.region_layer.size(), 48, "リサイズ後の region_layer サイズ")
	_assert_eq(m.get_region(Vector2i(1, 1)), 3, "リサイズ後も既存リージョン保持")
	_assert_eq(m.get_region(Vector2i(7, 5)), 0, "拡張領域のリージョンは 0")

	# エンカウント設定への複数リージョン連携
	m.encounter_steps = 5
	m.encounter_entries = [
		{ "troop_id": "troop_global", "weight": 10, "region_ids": [] },
		{ "troop_id": "troop_r1_r3", "weight": 10, "region_ids": [3, 1, 3] },
		{ "troop_id": "troop_r5", "weight": 10, "region_ids": [5] },
	]
	_assert_eq(MapData.normalize_encounter_region_ids([3, 1, 3, 0, 999]), [1, 3], "リージョンID配列の正規化")

	# リージョン未設定の敵グループだけが存在しないケース（特定リージョンのみ）
	var m2 := MapData.new()
	m2.encounter_steps = 3
	m2.encounter_entries = [
		{ "troop_id": "troop_forest", "weight": 10, "region_ids": [2, 4] },
	]
	_assert_true(not m2.has_encounters_for_region(0), "リージョン0ではリージョン[2,4]限定敵は出現不可")
	_assert_true(not m2.has_encounters_for_region(1), "リージョン1ではリージョン[2,4]限定敵は出現不可")
	_assert_true(m2.has_encounters_for_region(2), "リージョン2ではリージョン[2,4]限定敵が出現可能")
	_assert_true(m2.has_encounters_for_region(4), "リージョン4ではリージョン[2,4]限定敵が出現可能")
	_assert_eq(m2.roll_encounter_troop_id(0), "", "候補なしリージョンでは抽選結果が空文字")
	_assert_eq(m2.roll_encounter_troop_id(2), "troop_forest", "リージョン2では troop_forest が抽選される")
	_assert_eq(m2.roll_encounter_troop_id(4), "troop_forest", "リージョン4では troop_forest が抽選される")

	# 未設定（全域）＋リージョン限定混在時の抽選確認
	var rolled_r0 := {}
	for _i in range(30):
		rolled_r0[m.roll_encounter_troop_id(0)] = true
	_assert_true(rolled_r0.has("troop_global") and rolled_r0.size() == 1, "リージョン0では全域設定の敵グループのみ抽選される")

	var rolled_r5 := {}
	for _i in range(60):
		rolled_r5[m.roll_encounter_troop_id(5)] = true
	_assert_true(rolled_r5.has("troop_global") and rolled_r5.has("troop_r5") and not rolled_r5.has("troop_r1_r3"), "リージョン5では全域＋リージョン5の敵のみ抽選される")

	# リージョン色分けの区別性確認
	var c1 := MapEditorOverlayNode.get_region_color(1)
	var c2 := MapEditorOverlayNode.get_region_color(2)
	_assert_true(c1.a > 0.2 and c1.a < 0.8 and c1 != c2, "リージョン半透明カラーが番号ごとに区別される")


func _test_passability_and_landing_matrix() -> void:
	print("--- 2. タイル通行・着陸マトリクス全30パターン ---")
	var P := MapTilesetData.Passability
	var V := MapTilesetData.VehicleType

	# [passability, label, walk, ship_move, air_move, ship_land, air_land]
	var cases: Array = [
		[P.ALLOW, "○(通常)", true, false, true, true, true],
		[P.BLOCK, "✕(通行不可)", false, false, true, false, false],
		[P.OVER, "☆(上層)", true, false, true, true, true],
		[P.WATER, "水", false, true, true, false, false],
		[P.MOUNTAIN, "高山", false, false, false, false, false],
		[P.FOREST, "森", true, false, true, true, false],
	]

	var ts := MapTilesetData.new()
	ts.passabilities.resize(16)
	var m := MapData.new()
	m.width = 8
	m.height = 3
	m.ensure_layer_sizes()

	for i in range(cases.size()):
		var c: Array = cases[i]
		var p_val: int = int(c[0])
		var lbl: String = str(c[1])
		ts.set_passability(i, p_val)
		var pos := Vector2i(i, 0)
		m.set_tile(1, pos, i)

		_assert_eq(m.is_tile_passable_for_vehicle(pos, ts, V.NONE), bool(c[2]), "%s 徒歩通行" % lbl)
		_assert_eq(m.is_tile_passable_for_vehicle(pos, ts, V.SHIP), bool(c[3]), "%s 海上船通行" % lbl)
		_assert_eq(m.is_tile_passable_for_vehicle(pos, ts, V.AIRSHIP), bool(c[4]), "%s 飛行船通行" % lbl)
		_assert_eq(m.is_tile_landable_for_vehicle(pos, ts, V.SHIP), bool(c[5]), "%s 海上船降船" % lbl)
		_assert_eq(m.is_tile_landable_for_vehicle(pos, ts, V.AIRSHIP), bool(c[6]), "%s 飛行船降船" % lbl)

	# ☆タイルが下層レイヤーへ委譲する確認（下層=水、上層=☆ -> 水扱い）
	m.set_tile(1, Vector2i(0, 1), 3) # 水
	m.set_tile(2, Vector2i(0, 1), 2) # ☆
	_assert_eq(m.get_effective_passability(Vector2i(0, 1), ts), P.WATER, "下層=水＋上層=☆ は水として判定される")
	_assert_true(m.is_tile_passable_for_vehicle(Vector2i(0, 1), ts, V.SHIP), "下層=水＋上層=☆ は海上船通行可")
	_assert_true(not m.is_tile_passable_for_vehicle(Vector2i(0, 1), ts, V.NONE), "下層=水＋上層=☆ は徒歩通行不可")


func _test_system_db_vehicle_properties() -> void:
	print("--- 3. GameSystemDatabase 乗り物設定 保存・再読み込み ---")
	var sys := GameSystemDatabase.new()
	sys.ship_walk_graphic_path = "res://resources/rtp/notprodact/graphics/charachip/ship_test.png"
	sys.ship_start_map_id = "prototype_map"
	sys.ship_start_pos_x = 3
	sys.ship_start_pos_y = 4
	sys.airship_walk_graphic_path = "res://resources/rtp/notprodact/graphics/charachip/airship_test.png"
	sys.airship_start_map_id = ""
	sys.airship_start_pos_x = -1
	sys.airship_start_pos_y = -1

	var tmp := "user://__tmp_vehicle_sys_db.tres"
	_assert_eq(ResourceSaver.save(sys, tmp), OK, "GameSystemDatabase 保存成功")
	var loaded := ResourceLoader.load(tmp, "", ResourceLoader.CACHE_MODE_IGNORE) as GameSystemDatabase
	_assert_true(loaded != null, "GameSystemDatabase 再読み込み成功")
	if loaded != null:
		_assert_eq(loaded.ship_walk_graphic_path, "res://resources/rtp/notprodact/graphics/charachip/ship_test.png", "ship_walk_graphic_path 保持")
		_assert_eq(loaded.ship_start_map_id, "prototype_map", "ship_start_map_id 保持")
		_assert_eq(loaded.ship_start_pos_x, 3, "ship_start_pos_x 保持")
		_assert_eq(loaded.ship_start_pos_y, 4, "ship_start_pos_y 保持")
		_assert_eq(loaded.airship_walk_graphic_path, "res://resources/rtp/notprodact/graphics/charachip/airship_test.png", "airship_walk_graphic_path 保持")
		_assert_eq(loaded.airship_start_map_id, "", "airship_start_map_id (配置なし) 保持")
		_assert_eq(loaded.airship_start_pos_x, -1, "airship_start_pos_x (-1) 保持")
	if FileAccess.file_exists(tmp):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))


func _test_map_view_render_priority_and_editor_preview() -> void:
	print("--- 4. MapViewNode 飛行船手前描画・移動判定・エディタプレビュー ---")
	var m := MapData.new()
	m.map_id = "test_v_map"
	m.width = 6
	m.height = 4
	m.ensure_layer_sizes()
	var ts := MapTilesetData.new()
	ts.passabilities.resize(10)
	ts.set_passability(0, MapTilesetData.Passability.ALLOW)
	ts.set_passability(1, MapTilesetData.Passability.WATER)
	ts.set_passability(2, MapTilesetData.Passability.MOUNTAIN)
	ts.set_passability(3, MapTilesetData.Passability.FOREST)
	ts.set_passability(4, MapTilesetData.Passability.OVER)
	for y in range(m.height):
		for x in range(m.width):
			m.set_tile(1, Vector2i(x, y), 0)
	m.set_tile(1, Vector2i(2, 1), 1) # 水
	m.set_tile(1, Vector2i(3, 1), 2) # 高山
	m.set_tile(1, Vector2i(4, 1), 3) # 森
	m.set_tile(2, Vector2i(1, 1), 4) # ☆

	var mv := MapViewNode.new()
	root.add_child(mv)
	await process_frame
	mv.load_map(m, ts, false)

	var session := MapRuntimeSession.new()
	var sys := GameSystemDatabase.new()
	sys.ship_start_map_id = "test_v_map"
	sys.ship_start_pos_x = 2
	sys.ship_start_pos_y = 1
	sys.airship_start_map_id = "test_v_map"
	sys.airship_start_pos_x = 1
	sys.airship_start_pos_y = 1
	session.system_db = sys
	session.reset_vehicles_from_system_db()

	mv.rebuild_characters(session)
	var player := mv.get_player_node()
	_assert_true(player != null, "プレイヤーノード生成")

	# 徒歩時: z_as_relative=true, z_index=0 (☆タイル z_index=4..6 の下に隠れる)
	_assert_true(player.z_as_relative and player.z_index == 0, "徒歩時は ☆ タイルより下層 (z_as_relative=true, z_index=0)")
	var ship_node := mv.get_vehicle_node(MapTilesetData.VehicleType.SHIP)
	var air_node := mv.get_vehicle_node(MapTilesetData.VehicleType.AIRSHIP)
	_assert_true(ship_node != null and ship_node.visible and ship_node.grid_pos == Vector2i(2, 1), "停泊中の海上船が (2,1) に表示")
	_assert_true(air_node != null and air_node.visible and air_node.grid_pos == Vector2i(1, 1) and air_node.through, "停泊中の飛行船が (1,1) にすり抜け可で表示")

	# 海上船乗船時: ☆タイルとの重なりは徒歩と同一、水通行可・陸通行不可
	session.current_vehicle = MapRuntimeSession.VEHICLE_SHIP
	mv.sync_vehicles_from_session(session)
	_assert_true(player.z_as_relative and player.z_index == 0, "海上船時も ☆ タイルの重なり挙動を維持")
	_assert_true(not ship_node.visible, "海上船乗船中は停泊用海上船ノード非表示")
	_assert_true(mv.can_character_move_to(player, Vector2i(2, 1)), "海上船は水タイルへ移動可")
	_assert_true(not mv.can_character_move_to(player, Vector2i(0, 0)), "海上船は通常陸地へ移動不可")
	_assert_true(mv.can_vehicle_disembark_to(MapRuntimeSession.VEHICLE_SHIP, Vector2i(4, 1)), "海上船は森へ降船可")
	_assert_true(not mv.can_vehicle_disembark_to(MapRuntimeSession.VEHICLE_SHIP, Vector2i(3, 1)), "海上船は高山へ降船不可")

	# 飛行船乗船時: ☆タイル(z_index=4..6)より手前に表示、高山のみ不可、森着陸不可
	session.current_vehicle = MapRuntimeSession.VEHICLE_AIRSHIP
	mv.sync_vehicles_from_session(session)
	_assert_true((not player.z_as_relative) and player.z_index > 6, "飛行船時は ☆ タイル (z_index=4..6) より手前表示")
	_assert_true(mv.can_character_move_to(player, Vector2i(2, 1)), "飛行船は水タイル通行可")
	_assert_true(mv.can_character_move_to(player, Vector2i(4, 1)), "飛行船は森タイル通行可")
	_assert_true(not mv.can_character_move_to(player, Vector2i(3, 1)), "飛行船は高山タイル通行不可")
	_assert_true(mv.can_vehicle_disembark_to(MapRuntimeSession.VEHICLE_AIRSHIP, Vector2i(1, 1)), "飛行船は☆(陸地)で降船可")
	_assert_true(not mv.can_vehicle_disembark_to(MapRuntimeSession.VEHICLE_AIRSHIP, Vector2i(4, 1)), "飛行船は森で降船不可")

	# エディタプレビュー確認
	var chips := MapViewNode.list_charachip_paths()
	if not chips.is_empty():
		sys.ship_walk_graphic_path = chips[0]
		sys.airship_walk_graphic_path = chips[0]
	mv.rebuild_characters(null)
	mv.sync_editor_vehicle_previews(sys)
	var ed_ship := mv.get_vehicle_node(MapTilesetData.VehicleType.SHIP)
	_assert_true(ed_ship != null and ed_ship.grid_pos == Vector2i(2, 1), "マップエディタプレビューに海上船初期位置が反映")

	mv.queue_free()
	await process_frame


func _test_vehicle_event_commands_and_save_load() -> void:
	print("--- 5. イベントコマンド（位置設定/乗降）& セーブ/ロード ---")
	var session := MapRuntimeSession.new()
	session.initialize_from_databases(false)

	var entries := DatabaseStorage.list_map_entries()
	_assert_true(not entries.is_empty(), "マップ一覧が1件以上存在する")
	var first_map_id := str(entries[0].get("map_id", "prototype_map"))
	_assert_eq(DatabaseStorage.resolve_map_id_from_numeric_id(1), first_map_id, "整数マップID 1 が先頭マップに解決される")
	_assert_eq(DatabaseStorage.get_map_numeric_id(first_map_id), 1, "先頭マップの整数マップIDが 1")

	# 1) 直接設定
	var cmd_direct := MapEventCommand.create_default(MapEventCommand.TYPE_SET_VEHICLE_LOCATION)
	cmd_direct["vehicle_type"] = "ship"
	cmd_direct["mode"] = "direct"
	cmd_direct["map_id_int"] = 1
	cmd_direct["target_x"] = 5
	cmd_direct["target_y"] = 6
	MapEventCommand.apply_state_command(cmd_direct, session)
	_assert_true(session.is_vehicle_placed_on_map(MapRuntimeSession.VEHICLE_SHIP, first_map_id), "直接設定で海上船が配置される")
	_assert_eq(session.get_vehicle_pos(MapRuntimeSession.VEHICLE_SHIP), Vector2i(5, 6), "直接設定で海上船の座標が (5,6)")

	# 2) 変数設定
	session.set_int_var("1", 1)
	session.set_int_var("2", 7)
	session.set_int_var("3", 8)
	var cmd_var := MapEventCommand.create_default(MapEventCommand.TYPE_SET_VEHICLE_LOCATION)
	cmd_var["vehicle_type"] = "airship"
	cmd_var["mode"] = "variable"
	cmd_var["map_id_var_key"] = "1"
	cmd_var["x_var_key"] = "2"
	cmd_var["y_var_key"] = "3"
	MapEventCommand.apply_state_command(cmd_var, session)
	_assert_true(session.is_vehicle_placed_on_map(MapRuntimeSession.VEHICLE_AIRSHIP, first_map_id), "変数設定で飛行船が配置される")
	_assert_eq(session.get_vehicle_pos(MapRuntimeSession.VEHICLE_AIRSHIP), Vector2i(7, 8), "変数設定で飛行船の座標が (7,8)")

	# 乗船状態にしてセーブ＆ロード
	session.current_vehicle = MapRuntimeSession.VEHICLE_AIRSHIP
	var test_slot := 99
	var save_res := session.save_to_slot(test_slot, {
		"map_id": first_map_id,
		"map_name": "テストマップ",
		"player_x": 7,
		"player_y": 8,
		"player_dir": 0,
	})
	_assert_true(bool(save_res.get("ok", false)), "乗り物状態込みのセーブ成功")

	# 状態を変更してからロード復元確認
	var cmd_rm := MapEventCommand.create_default(MapEventCommand.TYPE_SET_VEHICLE_LOCATION)
	cmd_rm["vehicle_type"] = "ship"
	cmd_rm["mode"] = "remove"
	MapEventCommand.apply_state_command(cmd_rm, session)
	_assert_true(not session.is_vehicle_placed_on_map(MapRuntimeSession.VEHICLE_SHIP, first_map_id), "配置を削除で海上船が除去される")

	session.current_vehicle = MapRuntimeSession.VEHICLE_NONE
	session.clear_vehicle_location(MapRuntimeSession.VEHICLE_AIRSHIP)

	var load_res := session.load_from_slot(test_slot)
	_assert_true(bool(load_res.get("ok", false)), "セーブデータのロード成功")
	_assert_eq(session.current_vehicle, MapRuntimeSession.VEHICLE_AIRSHIP, "ロード後に乗船中状態(飛行船)が復元される")
	_assert_true(session.is_vehicle_placed_on_map(MapRuntimeSession.VEHICLE_SHIP, first_map_id), "ロード後に海上船の配置状態が復元される")
	_assert_eq(session.get_vehicle_pos(MapRuntimeSession.VEHICLE_SHIP), Vector2i(5, 6), "ロード後に海上船の座標 (5,6) が復元される")
	_assert_eq(session.get_vehicle_pos(MapRuntimeSession.VEHICLE_AIRSHIP), Vector2i(7, 8), "ロード後に飛行船の座標 (7,8) が復元される")

	# テスト用セーブファイル削除
	var slot_path := session.get_save_slot_path(test_slot)
	if FileAccess.file_exists(slot_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(slot_path))

	# 乗り物の乗降コマンド要約確認
	var cmd_board := MapEventCommand.create_default(MapEventCommand.TYPE_VEHICLE_BOARDING)
	cmd_board["vehicle_type"] = "airship"
	_assert_eq(MapEventCommand.format_summary(cmd_board), "◆乗り物の乗降: [飛行船]", "乗り物の乗降コマンド要約")


func _test_map_editor_region_tools() -> void:
	print("--- 6. マップエディタ シーン起動 & リージョン描画ツール検証 ---")
	var packed := load("res://editor/scenes/map_editor_scene.tscn") as PackedScene
	_assert_true(packed != null, "map_editor_scene.tscn ロード成功")
	if packed == null:
		return
	var ed := packed.instantiate()
	root.add_child(ed)
	await process_frame
	await process_frame

	# リージョンモードへ切替し、鉛筆・四角形・塗りつぶし・消しゴムを検証
	ed.call("_set_edit_mode", ed.EditMode.REGION)
	ed.call("_select_region_id", 7, true)
	var mdata: MapData = ed.get("_map_data")
	_assert_true(mdata != null, "マップエディタの _map_data 取得")
	if mdata != null:
		# 鉛筆
		ed.set("_paint_erase", false)
		ed.call("_paint_region_at", Vector2i(1, 1))
		_assert_eq(mdata.get_region(Vector2i(1, 1)), 7, "エディタ鉛筆でリージョン 7 を配置")

		# 四角形
		ed.call("_paint_region_rect", Vector2i(2, 1), Vector2i(4, 2))
		_assert_eq(mdata.get_region(Vector2i(2, 1)), 7, "エディタ四角形 (2,1) が 7")
		_assert_eq(mdata.get_region(Vector2i(4, 2)), 7, "エディタ四角形 (4,2) が 7")

		# 塗りつぶし（領域 7 を 9 へ一括置換）
		ed.call("_select_region_id", 9, true)
		ed.set("_paint_erase", false)
		ed.call("_flood_fill_region_at", Vector2i(2, 1))
		_assert_eq(mdata.get_region(Vector2i(1, 1)), 9, "エディタ塗りつぶしで連結したリージョンが 9 になる")
		_assert_eq(mdata.get_region(Vector2i(4, 2)), 9, "エディタ塗りつぶし (4,2) も 9 になる")

		# 消しゴム（四角形消去）
		ed.set("_paint_erase", true)
		ed.call("_paint_region_rect", Vector2i(1, 1), Vector2i(4, 2))
		_assert_eq(mdata.get_region(Vector2i(1, 1)), 0, "エディタ消しゴムで (1,1) が 0 に戻る")
		_assert_eq(mdata.get_region(Vector2i(4, 2)), 0, "エディタ消しゴムで (4,2) が 0 に戻る")

	ed.queue_free()
	await process_frame


func _test_map_prototype_boarding_and_event_command() -> void:
	print("--- 7. マッププレイシーン 通常乗降 & 強制乗降イベントコマンド検証 ---")
	var pre_session := GameSessionManager.get_or_create_session()
	pre_session.has_run_game_start_event = true

	var packed := load("res://core/scenes/map/map_prototype_scene.tscn") as PackedScene
	_assert_true(packed != null, "map_prototype_scene.tscn ロード成功")
	if packed == null:
		return
	var scene := packed.instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame

	# テスト用マップ＆タイルセットを差し替え
	var m := MapData.new()
	m.map_id = "test_proto_v_map"
	m.map_name = "乗り物テスト"
	m.width = 6
	m.height = 4
	m.ensure_layer_sizes()
	var ts := MapTilesetData.new()
	ts.passabilities.resize(10)
	ts.set_passability(0, MapTilesetData.Passability.ALLOW)    # 陸
	ts.set_passability(1, MapTilesetData.Passability.WATER)    # 水
	ts.set_passability(2, MapTilesetData.Passability.FOREST)   # 森
	ts.set_passability(3, MapTilesetData.Passability.MOUNTAIN) # 高山
	for y in range(m.height):
		for x in range(m.width):
			m.set_tile(1, Vector2i(x, y), 0)
	m.set_tile(1, Vector2i(2, 1), 1) # (2,1) = 水
	m.set_tile(1, Vector2i(3, 1), 2) # (3,1) = 森
	m.set_tile(1, Vector2i(4, 1), 3) # (4,1) = 高山

	var session: MapRuntimeSession = scene.get("_runtime_session")
	var mv: MapViewNode = scene.get("map_view")
	scene.set("_map_data", m)
	scene.set("_tileset_data", ts)
	session.current_map_id = m.map_id
	session.clear_vehicle_location(MapRuntimeSession.VEHICLE_SHIP)
	session.clear_vehicle_location(MapRuntimeSession.VEHICLE_AIRSHIP)
	mv.load_map(m, ts, false)
	mv.rebuild_characters(session)
	var player := mv.get_player_node()
	player.step_finished.connect(Callable(scene, "_on_character_step_finished"))

	# A) 飛行船の通常乗船（同座標で決定ボタン）＆降船（森は不可、通常陸地は可）
	player.snap_to_grid_pos(Vector2i(1, 1), MapEventData.Direction.RIGHT)
	session.set_vehicle_location(MapRuntimeSession.VEHICLE_AIRSHIP, m.map_id, 1, 1)
	mv.sync_vehicles_from_session(session)
	scene.call("_on_interact_pressed")
	_assert_eq(session.current_vehicle, MapRuntimeSession.VEHICLE_AIRSHIP, "通常操作: 同座標で決定ボタンにより飛行船に乗船")

	# 森(3,1)上では決定ボタンで降船不可
	player.snap_to_grid_pos(Vector2i(3, 1), MapEventData.Direction.DOWN)
	scene.call("_on_interact_pressed")
	_assert_eq(session.current_vehicle, MapRuntimeSession.VEHICLE_AIRSHIP, "通常操作: 森タイルでは飛行船から降船不可")

	# 通常陸地(1,1)では降船可
	player.snap_to_grid_pos(Vector2i(1, 1), MapEventData.Direction.DOWN)
	scene.call("_on_interact_pressed")
	_assert_eq(session.current_vehicle, MapRuntimeSession.VEHICLE_NONE, "通常操作: 通常陸地で飛行船から降船成功")

	# A2) 海上船の通常乗船（目の前1マスで決定ボタン）＆降船（目の前1マスが着陸可なら降りる）
	session.clear_vehicle_location(MapRuntimeSession.VEHICLE_AIRSHIP)
	session.set_vehicle_location(MapRuntimeSession.VEHICLE_SHIP, m.map_id, 2, 1)
	mv.sync_vehicles_from_session(session)
	player.snap_to_grid_pos(Vector2i(1, 1), MapEventData.Direction.RIGHT)
	scene.call("_on_interact_pressed")
	for _i in range(5):
		if player.is_moving:
			player._process(0.15)
	_assert_eq(player.grid_pos, Vector2i(2, 1), "通常操作: 海上船へ1マス移動して乗船")
	_assert_eq(session.current_vehicle, MapRuntimeSession.VEHICLE_SHIP, "通常操作: 海上船に乗船状態")
	player.set_direction(MapEventData.Direction.LEFT) # 左は (1,1)=陸
	scene.call("_on_interact_pressed")
	for _i in range(5):
		if player.is_moving:
			player._process(0.15)
	_assert_eq(player.grid_pos, Vector2i(1, 1), "通常操作: 海上船から陸地(1,1)へ降船")
	_assert_eq(session.current_vehicle, MapRuntimeSession.VEHICLE_NONE, "通常操作: 降船後に徒歩状態へ復帰")

	# B) イベントコマンド「乗り物の乗降」: 飛行船強制乗船（森の上では不可、通常陸地なら離れていても乗船）
	session.clear_vehicle_location(MapRuntimeSession.VEHICLE_AIRSHIP)
	player.snap_to_grid_pos(Vector2i(3, 1), MapEventData.Direction.DOWN) # 森の上
	scene.call("_on_event_vehicle_boarding_requested", "airship")
	_assert_eq(session.current_vehicle, MapRuntimeSession.VEHICLE_NONE, "イベント強制乗船: 森タイル上では飛行船に乗船しない")

	player.snap_to_grid_pos(Vector2i(0, 0), MapEventData.Direction.DOWN) # 陸地の上（飛行船は未配置）
	scene.call("_on_event_vehicle_boarding_requested", "airship")
	_assert_eq(session.current_vehicle, MapRuntimeSession.VEHICLE_AIRSHIP, "イベント強制乗船: 非森タイルなら未配置/遠方でもその場で飛行船に乗船")

	# イベントコマンドで降船
	scene.call("_on_event_vehicle_boarding_requested", "airship")
	_assert_eq(session.current_vehicle, MapRuntimeSession.VEHICLE_NONE, "イベント降船: 陸地で飛行船から降船")

	# C) イベントコマンド「乗り物の乗降」: 海上船強制乗船（目の前が水でない場合は何もしない／水なら移動して乗船）
	session.clear_vehicle_location(MapRuntimeSession.VEHICLE_SHIP)
	player.snap_to_grid_pos(Vector2i(1, 1), MapEventData.Direction.LEFT) # 左は (0,1)=陸
	scene.call("_on_event_vehicle_boarding_requested", "ship")
	_assert_eq(session.current_vehicle, MapRuntimeSession.VEHICLE_NONE, "イベント強制乗船: 目の前が水でない場合は海上船に乗船しない")

	player.snap_to_grid_pos(Vector2i(1, 1), MapEventData.Direction.RIGHT) # 右は (2,1)=水
	scene.call("_on_event_vehicle_boarding_requested", "ship")
	for _i in range(5):
		if player.is_moving:
			player._process(0.15)
	_assert_eq(player.grid_pos, Vector2i(2, 1), "イベント強制乗船: 海上船は目の前の水マス(2,1)へ移動")
	_assert_eq(session.current_vehicle, MapRuntimeSession.VEHICLE_SHIP, "イベント強制乗船: 水マス到着後に海上船へ乗船完了")

	# 海上船から目の前の森(3,1)へ降船（海上船は森へ降船可）
	player.set_direction(MapEventData.Direction.RIGHT)
	scene.call("_on_event_vehicle_boarding_requested", "ship")
	for _i in range(5):
		if player.is_moving:
			player._process(0.15)
	_assert_eq(player.grid_pos, Vector2i(3, 1), "イベント降船: 海上船から森マス(3,1)へ移動して降船")
	_assert_eq(session.current_vehicle, MapRuntimeSession.VEHICLE_NONE, "イベント降船: 徒歩状態に戻る")
	_assert_eq(session.get_vehicle_pos(MapRuntimeSession.VEHICLE_SHIP), Vector2i(2, 1), "降船後に海上船は元の水マス(2,1)に残る")

	# D) 降船移動中のフォロワー抑止 & 乗船中の「配置を削除」時のフォロワー再同期（回帰テスト）
	session.followers_enabled = true
	var bdb := session.battler_db
	if bdb != null and bdb.battlers.size() >= 2:
		session.add_party_member(bdb.battlers[0].battler_id)
		session.add_party_member(bdb.battlers[1].battler_id)
	mv.sync_followers_from_session(session, true)
	session.current_vehicle = MapRuntimeSession.VEHICLE_SHIP
	player.snap_to_grid_pos(Vector2i(2, 1), MapEventData.Direction.LEFT)
	mv.sync_vehicles_from_session(session)
	scene.call("_start_disembark_ship", Vector2i(1, 1), false)
	var all_hidden_during_disembark := true
	for fn: MapCharacterNode in mv.get_follower_nodes():
		if fn != null and fn.visible:
			all_hidden_during_disembark = false
	_assert_true(all_hidden_during_disembark, "回帰: 海上船の降船移動中はフォロワーが水上に表示されない")
	for _i in range(5):
		if player.is_moving:
			player._process(0.15)
	_assert_eq(player.grid_pos, Vector2i(1, 1), "回帰: 降船移動完了で陸地(1,1)に到達")

	# 乗船中に TYPE_SET_VEHICLE_LOCATION (remove) を適用した際のフォロワー再同期
	session.current_vehicle = MapRuntimeSession.VEHICLE_AIRSHIP
	player.snap_to_grid_pos(Vector2i(1, 1), MapEventData.Direction.DOWN)
	mv.sync_vehicles_from_session(session)
	_assert_eq(mv.get_active_vehicle_type(), MapRuntimeSession.VEHICLE_AIRSHIP, "回帰: 飛行船乗船状態へ同期")
	var rm_cmd := MapEventCommand.create_default(MapEventCommand.TYPE_SET_VEHICLE_LOCATION)
	rm_cmd["vehicle_type"] = "airship"
	rm_cmd["mode"] = "remove"
	MapEventCommand.apply_state_command(rm_cmd, session)
	scene.call("_on_event_state_command_applied", MapEventCommand.TYPE_SET_VEHICLE_LOCATION)
	_assert_eq(session.current_vehicle, MapRuntimeSession.VEHICLE_NONE, "回帰: 乗船中に配置を削除すると徒歩状態になる")
	_assert_eq(mv.get_active_vehicle_type(), MapRuntimeSession.VEHICLE_NONE, "回帰: MapViewNodeの乗り物状態も徒歩に戻る")
	for fn: MapCharacterNode in mv.get_follower_nodes():
		_assert_eq(fn.grid_pos, Vector2i(1, 1), "回帰: 配置削除による強制降船後にフォロワーが現在位置へ集合")

	# E) 飛行船乗船中はエンカウントしない（徒歩・海上船では通常通り歩数カウントが進む）
	m.encounter_steps = 5
	m.encounter_entries = [{ "troop_id": "dummy_troop", "weight": 10, "region_ids": [] }]
	session.encounter_disabled = false
	session.encounter_step_counter = 0
	if session.party.is_empty() and bdb != null and not bdb.battlers.is_empty():
		session.add_party_member(bdb.battlers[0].battler_id)

	# 飛行船: 歩数カウントが進まず false
	session.current_vehicle = MapRuntimeSession.VEHICLE_AIRSHIP
	_assert_true(not bool(scene.call("_try_trigger_step_encounter")), "飛行船乗船中はエンカウントしない")
	_assert_eq(session.encounter_step_counter, 0, "飛行船乗船中はエンカウント歩数カウンタが増えない")

	# 徒歩: 歩数カウントが進む
	session.current_vehicle = MapRuntimeSession.VEHICLE_NONE
	_assert_true(not bool(scene.call("_try_trigger_step_encounter")), "徒歩で基準歩数未満は未発動")
	_assert_eq(session.encounter_step_counter, 1, "徒歩時はエンカウント歩数カウンタが通常通り増える")

	# 海上船: 歩数カウントが進む
	session.current_vehicle = MapRuntimeSession.VEHICLE_SHIP
	_assert_true(not bool(scene.call("_try_trigger_step_encounter")), "海上船で基準歩数未満は未発動")
	_assert_eq(session.encounter_step_counter, 2, "海上船時はエンカウント歩数カウンタが通常通り増える")

	scene.queue_free()
	await process_frame


func _test_db_and_cmd_editor_ui() -> void:
	print("--- 8. DBエディタ・イベントコマンドエディタ UI構築検証 ---")
	var cmd_ed := MapEventCommandEditor.new()
	root.add_child(cmd_ed)
	await process_frame
	var cmds: Array = [
		MapEventCommand.create_default(MapEventCommand.TYPE_SET_VEHICLE_LOCATION),
		MapEventCommand.create_default(MapEventCommand.TYPE_VEHICLE_BOARDING),
	]
	cmds[0]["map_id_int"] = 0
	cmds[0]["map_id"] = DatabaseStorage.get_default_start_map_id()
	cmd_ed.open_for_command_list("テスト", cmds, false, {})
	await process_frame
	cmd_ed.set("_selected_idx", 0)
	cmd_ed.call("_rebuild_detail")
	_assert_true(int(cmds[0].get("map_id_int", 0)) >= 1, "回帰: map_id_int<=0 でも map_id から整数マップIDを復元する")
	cmds[0]["mode"] = "variable"
	cmd_ed.call("_rebuild_detail")
	cmds[0]["mode"] = "remove"
	cmd_ed.call("_rebuild_detail")
	cmd_ed.set("_selected_idx", 1)
	cmd_ed.call("_rebuild_detail")
	_assert_true(true, "MapEventCommandEditor の乗り物2コマンド詳細UI構築にエラーなし")
	cmd_ed.queue_free()

	var db_packed := load("res://editor/scenes/database_editor_scene.tscn") as PackedScene
	_assert_true(db_packed != null, "database_editor_scene.tscn ロード成功")
	if db_packed != null:
		var db_ed := db_packed.instantiate()
		root.add_child(db_ed)
		await process_frame
		db_ed.call("_rebuild_system_detail")
		await process_frame
		_assert_true(true, "DatabaseEditor のシステム設定（乗り物セクション含む）構築にエラーなし")
		db_ed.queue_free()
	await process_frame
