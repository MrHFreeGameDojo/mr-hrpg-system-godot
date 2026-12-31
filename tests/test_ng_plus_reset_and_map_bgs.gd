extends SceneTree

var _pass_count: int = 0
var _fail_count: int = 0


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_pass_count += 1
		print("[PASS] %s" % msg)
	else:
		_fail_count += 1
		printerr("[FAIL] %s" % msg)


func _initialize() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	print("=== 周回時状態初期化 & マップBGS設定 検証テスト開始 ===")
	await _test_ng_plus_session_reset()
	await _test_map_bgs_data_and_editor_ui()
	print("=== 完了: PASS=%d / FAIL=%d ===" % [_pass_count, _fail_count])
	quit(0 if _fail_count == 0 else 1)


func _test_ng_plus_session_reset() -> void:
	var session := MapRuntimeSession.new()
	session.initialize_from_databases(false)

	# 1. 乗り物の位置・搭乗・画像を変更
	session.set_vehicle_location(MapRuntimeSession.VEHICLE_SHIP, "dummy_map_ship", 12, 13, MapEventData.Direction.RIGHT)
	session.set_vehicle_location(MapRuntimeSession.VEHICLE_AIRSHIP, "dummy_map_air", 20, 21, MapEventData.Direction.UP)
	session.current_vehicle = MapRuntimeSession.VEHICLE_AIRSHIP
	session.set_vehicle_walk_graphic_path(MapRuntimeSession.VEHICLE_SHIP, "res://dummy_ship.png")
	session.set_vehicle_walk_graphic_path(MapRuntimeSession.VEHICLE_AIRSHIP, "res://dummy_airship.png")

	# 2. マップ・画面・演出状態を変更
	session.set_map_light_base_mode("black")
	session.add_map_light("player", "", 3)
	session.set_screen_tone_state({ "red": -68.0, "green": -68.0, "blue": 0.0, "gray": 128.0 })
	session.screen_faded_out = true
	session.screen_fade_color = { "r": 255, "g": 255, "b": 255 }
	session.set_picture_states({ "1": { "id": 1, "image_path": "res://dummy_pic.png" } })
	session.set_mask_layer_states({ "1": { "image_path": "res://dummy_mask.png" } })
	session.set_weather_state({
		"weather_type": MapWeatherLayer.WEATHER_RAIN,
		"target_type": MapWeatherLayer.WEATHER_RAIN,
		"target_power": 7,
		"current_strength": 1.0,
		"remaining_frames": 0,
	})
	session.recollection_effect_enabled = true
	session.letterbox_effect_enabled = true

	# 3. イベントコマンド由来の各種状態を変更
	session.current_battle_bgm_id = "__custom_battle_bgm__"
	session.current_victory_me_id = "__custom_victory_me__"
	session.current_victory_bgm_id = "__custom_victory_bgm__"
	session.save_disabled = true
	session.menu_disabled = true
	session.teleport_allowed = false
	session.escape_permission = MapRuntimeSession.ESCAPE_PERMISSION_ALLOW
	session.encounter_disabled = true
	session.set_current_difficulty_id("hard_mode_test")
	session.formation_disabled = true
	session.actor_formation_locks["hero"] = true
	session.set_window_skin_path_override("res://dummy_window_skin.png")
	session.map_name_display_enabled = false

	# 引き継ぎ対象味方（reset_on_new_game_plus = false）の画像変更も周回時にリセットされるか確認
	var test_actor_id := ""
	var orig_walk_path := ""
	var prev_reset_flag := true
	if session.battler_db != null:
		for b: BattlerData in session.battler_db.battlers:
			if b != null and b.is_ally and not b.battler_id.is_empty():
				test_actor_id = b.battler_id
				orig_walk_path = b.walk_graphic_path
				prev_reset_flag = b.reset_on_new_game_plus
				b.reset_on_new_game_plus = false
				session.add_party_member(test_actor_id)
				session.set_actor_graphic(test_actor_id, "walk_graphic_path", "res://dummy_actor_walk.png")
				break

	# 周回時データ初期化を実行
	var res := session.execute_new_game_plus_reset()
	_assert(bool(res.get("ok", false)), "execute_new_game_plus_reset が成功する")

	# 1. 乗り物位置・搭乗・画像
	_assert(session.current_vehicle == MapRuntimeSession.VEHICLE_NONE, "周回後に乗り物搭乗状態が徒歩に戻る")
	var expected_ship_map := session.system_db.ship_start_map_id.strip_edges() if session.system_db != null else ""
	var expected_ship_x := int(session.system_db.ship_start_pos_x) if session.system_db != null else -1
	var expected_ship_y := int(session.system_db.ship_start_pos_y) if session.system_db != null else -1
	var expected_ship_placed := (not expected_ship_map.is_empty() and expected_ship_x >= 0 and expected_ship_y >= 0)
	var ship_st := session.get_vehicle_state(MapRuntimeSession.VEHICLE_SHIP)
	_assert(bool(ship_st.get("placed", false)) == expected_ship_placed and str(ship_st.get("map_id", "")) == (expected_ship_map if expected_ship_placed else ""), "海上船の位置がシステムDB初期値に戻る")

	var expected_air_map := session.system_db.airship_start_map_id.strip_edges() if session.system_db != null else ""
	var expected_air_x := int(session.system_db.airship_start_pos_x) if session.system_db != null else -1
	var expected_air_y := int(session.system_db.airship_start_pos_y) if session.system_db != null else -1
	var expected_air_placed := (not expected_air_map.is_empty() and expected_air_x >= 0 and expected_air_y >= 0)
	var air_st := session.get_vehicle_state(MapRuntimeSession.VEHICLE_AIRSHIP)
	_assert(bool(air_st.get("placed", false)) == expected_air_placed and str(air_st.get("map_id", "")) == (expected_air_map if expected_air_placed else ""), "飛行船の位置がシステムDB初期値に戻る")
	_assert(session.vehicle_graphic_overrides.is_empty(), "乗り物の画像変更がリセットされる")

	# 2. マップ・画面・演出状態
	var light_st := session.get_map_light_state()
	_assert(str(light_st.get("base_mode", "")) == "reset" and (light_st.get("lights", []) as Array).is_empty(), "マップの明かり状態が初期値に戻る")
	var tone_st := session.get_screen_tone_state()
	_assert(is_zero_approx(float(tone_st.get("red", 1.0))) and is_zero_approx(float(tone_st.get("green", 1.0))) and is_zero_approx(float(tone_st.get("blue", 1.0))) and is_zero_approx(float(tone_st.get("gray", 1.0))), "画面の色（色調）が初期値に戻る")
	_assert(not session.screen_faded_out, "画面フェードアウト状態がリセットされる")
	_assert(session.get_picture_states().is_empty(), "ピクチャ表示状態が初期化される")
	_assert(session.get_mask_layer_states().is_empty(), "マスク状態が初期化される")
	var w_st := session.get_weather_state()
	_assert(int(w_st.get("weather_type", -1)) == MapWeatherLayer.WEATHER_NONE, "天候状態が晴れ（なし）に戻る")
	_assert(not session.recollection_effect_enabled, "回想シーン演出がOFFに戻る")
	_assert(not session.letterbox_effect_enabled, "上下黒帯演出がOFFに戻る")

	# 3. イベントコマンド由来の状態
	var def_battle_bgm := session.system_db.battle_bgm_id if session.system_db != null else ""
	var def_victory_me := session.system_db.victory_me_id if session.system_db != null else ""
	var def_victory_bgm := session.system_db.victory_bgm_id if session.system_db != null else ""
	_assert(session.current_battle_bgm_id == def_battle_bgm, "戦闘BGMがシステムDB既定に戻る")
	_assert(session.current_victory_me_id == def_victory_me, "勝利MEがシステムDB既定に戻る")
	_assert(session.current_victory_bgm_id == def_victory_bgm, "勝利BGMがシステムDB既定に戻る")
	_assert(not session.save_disabled, "セーブ許可が初期値(許可)に戻る")
	_assert(not session.menu_disabled, "メニュー許可が初期値(許可)に戻る")
	_assert(session.teleport_allowed, "テレポート許可が初期値(許可)に戻る")
	_assert(session.escape_permission == MapRuntimeSession.ESCAPE_PERMISSION_DENY, "エスケープ許可が初期値に戻る")
	_assert(not session.encounter_disabled, "エンカウント許可が初期値(許可)に戻る")
	_assert(session.current_difficulty_id.is_empty(), "難易度が初期値に戻る")
	_assert(not session.formation_disabled and session.actor_formation_locks.is_empty(), "並び替え許可・個別ロックが初期値に戻る")
	_assert(session.window_skin_path_override.is_empty(), "ウィンドウ画像変更が初期値に戻る")
	_assert(session.map_name_display_enabled, "マップ名表示が初期値(ON)に戻る")
	_assert(session.actor_graphic_overrides.is_empty(), "味方の画像変更オーバーライドが全員分クリアされる")
	if not test_actor_id.is_empty() and session.battler_db != null:
		var restored_b: BattlerData = session.battler_db.get_battler_by_id(test_actor_id)
		_assert(restored_b != null and restored_b.walk_graphic_path == orig_walk_path, "引き継ぎ対象味方の歩行グラフィックも元画像へ復元される")
		if restored_b != null:
			restored_b.reset_on_new_game_plus = prev_reset_flag
	await process_frame


func _test_map_bgs_data_and_editor_ui() -> void:
	# 既存マップ読込時の後方互換性（bgs_id 未保存 -> "" 変更しない）
	var fresh_map := MapData.new()
	_assert(fresh_map.bgs_id == "", "新規MapDataのbgs_idは空文字（変更しない/前のBGSを維持）")

	var default_map_id := DatabaseStorage.get_default_start_map_id()
	var loaded_map := DatabaseStorage.load_map_by_id(default_map_id)
	_assert(loaded_map != null, "既存マップデータをエラーなく読み込める")
	if loaded_map != null:
		_assert(loaded_map.bgs_id is String, "既存マップデータのbgs_idが文字列として安全にフォールバックされる")

	# MapEditorScene のマップ設定（マップBGMタブ内）のマップBGS UI検証
	var editor_scene := load("res://editor/scenes/map_editor_scene.tscn") as PackedScene
	_assert(editor_scene != null, "map_editor_scene.tscn をロードできる")
	if editor_scene == null:
		return
	var editor := editor_scene.instantiate()
	root.add_child(editor)
	await process_frame
	await process_frame

	var mode_opt := editor.get("_map_bgs_mode_opt") as OptionButton
	var db_row := editor.get("_map_bgs_db_row") as HBoxContainer
	var bgs_opt := editor.get("_map_bgs_opt") as OptionButton
	_assert(mode_opt != null, "マップエディタにマップBGSモード選択OptionButtonが存在する")
	_assert(db_row != null and bgs_opt != null, "マップエディタにBGSDB参照用行とOptionButtonが存在する")
	if mode_opt != null:
		_assert(mode_opt.item_count == 3, "マップBGSモード選択肢が3件ある")
		_assert(mode_opt.get_item_text(0) == "変更しない/前のBGSを維持", "選択肢0が「変更しない/前のBGSを維持」")
		_assert(mode_opt.get_item_text(1) == "なし/BGSを停止", "選択肢1が「なし/BGSを停止」")
		_assert(mode_opt.get_item_text(2) == "BGSDBを参照", "選択肢2が「BGSDBを参照」")

		var map_data := editor.get("_map_data") as MapData
		if map_data != null:
			var orig_bgs := map_data.bgs_id
			# モード1: なし/BGSを停止
			mode_opt.select(1)
			mode_opt.item_selected.emit(1)
			_assert(map_data.bgs_id == AudioManager.NONE_AUDIO_ID, "「なし/BGSを停止」選択でbgs_idがNONE_AUDIO_IDになる")
			_assert(db_row != null and not db_row.visible, "「なし/BGSを停止」選択時はBGSDB行が非表示")
			# モード2: BGSDBを参照
			mode_opt.select(2)
			mode_opt.item_selected.emit(2)
			_assert(db_row != null and db_row.visible, "「BGSDBを参照」選択時はBGSDB行が表示される")
			# モード0: 変更しない/前のBGSを維持
			mode_opt.select(0)
			mode_opt.item_selected.emit(0)
			_assert(map_data.bgs_id == "", "「変更しない/前のBGSを維持」選択でbgs_idが空文字になる")
			_assert(db_row != null and not db_row.visible, "「変更しない/前のBGSを維持」選択時はBGSDB行が非表示")
			map_data.bgs_id = orig_bgs

	editor.queue_free()
	await process_frame
