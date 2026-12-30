extends SceneTree

var _failed: int = 0


func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		printerr("[FAIL] ", msg)
		_failed += 1


func _make_temp_png(path: String, size: Vector2i, color_fn: Callable) -> String:
	var img := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	for y in range(size.y):
		for x in range(size.x):
			img.set_pixel(x, y, color_fn.call(x, y))
	var err := img.save_png(path)
	_assert_true(err == OK, "Failed to save temp PNG: %s (err=%d)" % [path, err])
	return path


func _init() -> void:
	var session := MapRuntimeSession.new()
	session.initialize_from_databases(false)

	# 1. マップBGMの再生
	var cmd_map_bgm := MapEventCommand.create_default(MapEventCommand.TYPE_PLAY_MAP_BGM)
	_assert_true(MapEventCommand.format_summary(cmd_map_bgm).find("マップBGMの再生") >= 0, "TYPE_PLAY_MAP_BGM summary mismatch")

	# 2. クイック通知（直接指定 & 文字列変数参照）
	session.set_string_var("1", "第2章")
	session.set_string_var("2", "森の奥へ向かおう")
	_assert_true(MapEventCommand.resolve_text_or_string_var("直接", "direct", "1", session) == "直接", "direct text resolve failed")
	_assert_true(MapEventCommand.resolve_text_or_string_var("無視", "string_var", "1", session) == "第2章", "string_var text resolve failed")
	var cmd_qn := MapEventCommand.create_default(MapEventCommand.TYPE_QUICK_NOTICE)
	cmd_qn["top_mode"] = "string_var"
	cmd_qn["top_var_key"] = "1"
	cmd_qn["main_mode"] = "direct"
	cmd_qn["main_text"] = "テスト通知"
	var qn_sum := MapEventCommand.format_summary(cmd_qn)
	_assert_true(qn_sum.find("クイック通知") >= 0 and qn_sum.find("テスト通知") >= 0, "TYPE_QUICK_NOTICE summary mismatch: %s" % qn_sum)

	# 3. ピクチャのマスク機能（3コマンド & 合成ピクセル検証 & セーブ/ロード）
	var pm := PictureManager.new()
	var pic_path := "user://_tmp_test_pic.png"
	var mask_left_path := "user://_tmp_test_mask_left.png"
	var mask_hole_path := "user://_tmp_test_mask_hole.png"
	_make_temp_png(pic_path, Vector2i(16, 16), func(_x: int, _y: int) -> Color: return Color(1, 0, 0, 1))
	# 左半分が白（表示対象）、右半分が黒
	_make_temp_png(mask_left_path, Vector2i(16, 16), func(x: int, _y: int) -> Color: return Color(1, 1, 1, 1) if x < 8 else Color(0, 0, 0, 1))
	# 中央 x=2..5 が白（くり抜き対象）
	_make_temp_png(mask_hole_path, Vector2i(16, 16), func(x: int, _y: int) -> Color: return Color(1, 1, 1, 1) if (x >= 2 and x <= 5) else Color(0, 0, 0, 1))

	pm.show_picture({ "picture_id": 1, "image_path": pic_path, "duration_frames": 0 })
	pm.set_picture_mask(1, 2)
	_assert_true(int(pm.get_picture_state(1).get("mask_layer", 0)) == 2, "Picture mask layer should be 2")

	# 表示範囲追加 -> 左半分が表示 (1.0), 右半分が非表示 (0.0)
	pm.show_mask(2, mask_left_path, PictureManager.MASK_BLEND_ADD_VISIBLE)
	var mtex1 := pm.get_mask_layer_texture(2)
	_assert_true(mtex1 != null, "Mask layer texture should exist after show_mask")
	if mtex1 != null:
		var mimg1 := mtex1.get_image()
		_assert_true(mimg1.get_pixel(1, 8).r > 0.9, "Left side should be visible (>0.9)")
		_assert_true(mimg1.get_pixel(14, 8).r < 0.1, "Right side should be hidden (<0.1)")

	# 非表示範囲追加 -> x=2..5 がくり抜かれる (0.0), x=1 と x=7 は維持 (1.0)
	pm.show_mask(2, mask_hole_path, PictureManager.MASK_BLEND_ADD_HIDDEN)
	var mtex2 := pm.get_mask_layer_texture(2)
	if mtex2 != null:
		var mimg2 := mtex2.get_image()
		_assert_true(mimg2.get_pixel(3, 8).r < 0.1, "Hole region should be hidden (<0.1)")
		_assert_true(mimg2.get_pixel(1, 8).r > 0.9, "Non-hole left region should stay visible (>0.9)")
		_assert_true(mimg2.get_pixel(14, 8).r < 0.1, "Right region should stay hidden (<0.1)")

	# マスク状態のセーブ/ロード往復（pictures_changedによる相互上書き回帰テスト込み）
	var exported_pics := pm.export_states()
	var exported_masks := pm.export_mask_states()
	_assert_true(exported_masks.has("2"), "Exported masks should contain layer 2")
	session.set_picture_states(exported_pics)
	session.set_mask_layer_states(exported_masks)
	pm.pictures_changed.connect(func() -> void:
		session.set_picture_states(pm.export_states())
		session.set_mask_layer_states(pm.export_mask_states())
	)
	var saved_pics_copy := session.get_picture_states()
	var saved_masks_copy := session.get_mask_layer_states()
	pm.clear_mask(2)
	_assert_true(pm.get_mask_layer_texture(2) == null, "Mask layer 2 should be cleared")
	_assert_true(pm.get_mask_layer_ops(2).is_empty(), "Mask layer 2 ops should be empty after clear")
	pm.import_mask_states(saved_masks_copy)
	pm.import_states(saved_pics_copy)
	_assert_true(int(pm.get_picture_state(1).get("mask_layer", 0)) == 2, "Restored picture should keep mask_layer 2")
	_assert_true(pm.get_mask_layer_texture(2) != null, "Restored mask layer 2 should rebuild texture")
	_assert_true(session.get_mask_layer_states().has("2"), "Session mask_layer_states must survive restore callback")
	_assert_true(session.get_picture_states().has("1"), "Session picture_states must survive restore callback")

	# マスク範囲クランプ確認
	_assert_true(PictureManager.clamp_mask_layer(0) == 1, "mask layer min clamp failed")
	_assert_true(PictureManager.clamp_mask_layer(99) == 5, "mask layer max clamp failed")
	_assert_true(MapEventCommand.format_summary(MapEventCommand.create_default(MapEventCommand.TYPE_ENABLE_PICTURE_MASK)).find("ピクチャのマスク有効") >= 0, "TYPE_ENABLE_PICTURE_MASK summary mismatch")
	_assert_true(MapEventCommand.format_summary(MapEventCommand.create_default(MapEventCommand.TYPE_SHOW_MASK)).find("マスクの表示") >= 0, "TYPE_SHOW_MASK summary mismatch")
	_assert_true(MapEventCommand.format_summary(MapEventCommand.create_default(MapEventCommand.TYPE_CLEAR_MASK)).find("マスクの消去") >= 0, "TYPE_CLEAR_MASK summary mismatch")

	pm.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(pic_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(mask_left_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(mask_hole_path))

	# 4. 回想シーンの演出 & 5. 上下黒帯の演出
	var cmd_rc := MapEventCommand.create_default(MapEventCommand.TYPE_RECOLLECTION_EFFECT)
	var cmd_lb := MapEventCommand.create_default(MapEventCommand.TYPE_LETTERBOX_EFFECT)
	_assert_true(MapEventCommand.format_summary(cmd_rc).find("回想シーンの演出") >= 0, "TYPE_RECOLLECTION_EFFECT summary mismatch")
	_assert_true(MapEventCommand.format_summary(cmd_lb).find("上下黒帯の演出") >= 0, "TYPE_LETTERBOX_EFFECT summary mismatch")
	session.set_recollection_effect_enabled(true)
	session.set_letterbox_effect_enabled(true)
	_assert_true(session.recollection_effect_enabled, "recollection_effect_enabled should be true")
	_assert_true(session.letterbox_effect_enabled, "letterbox_effect_enabled should be true")

	# 6. マップの明かりの表示（広さ自動調整・下地・追加・初期化）
	_assert_true(MapEventCommand.clamp_light_radius(-5) == 1, "light radius min clamp failed")
	_assert_true(MapEventCommand.clamp_light_radius(0) == 1, "light radius zero clamp failed")
	_assert_true(MapEventCommand.clamp_light_radius(25) == 13, "light radius max clamp failed")
	session.set_map_light_base_mode("black")
	session.add_map_light("player", "", 99)
	session.add_map_light("event_id", "ev_torch", 0)
	var ls := session.get_map_light_state()
	_assert_true(str(ls.get("base_mode", "")) == "black", "map light base_mode should be black")
	var lights: Array = ls.get("lights", [])
	_assert_true(lights.size() == 2, "should have 2 lights")
	_assert_true(int((lights[0] as Dictionary).get("radius_tiles", 0)) == 13, "player light radius should clamp to 13")
	_assert_true(int((lights[1] as Dictionary).get("radius_tiles", 0)) == 1, "event light radius should clamp to 1")
	# 同一対象上書きで重複しないこと
	session.add_map_light("player", "", 5)
	_assert_true((session.get_map_light_state().get("lights", []) as Array).size() == 2, "updating same target should not duplicate")
	# 初期化で全クリア
	session.reset_map_light_state()
	var reset_ls := session.get_map_light_state()
	_assert_true(str(reset_ls.get("base_mode", "")) == "reset" and (reset_ls.get("lights", []) as Array).is_empty(), "reset_map_light_state should clear all")

	var cmd_ml := MapEventCommand.create_default(MapEventCommand.TYPE_MAP_LIGHT)
	_assert_true(MapEventCommand.format_summary(cmd_ml).find("マップの明かりの表示") >= 0, "TYPE_MAP_LIGHT summary mismatch")

	# 7. 全関連スクリプトのロード・構文チェック
	for spath: String in [
		"res://core/scripts/common/database_storage.gd",
		"res://core/scripts/common/picture_manager.gd",
		"res://core/scripts/map/map_event_command.gd",
		"res://core/scripts/map/map_runtime_session.gd",
		"res://core/scripts/map/map_event_runner.gd",
		"res://core/scripts/map/map_prototype_scene.gd",
		"res://editor/scripts/map_event_command_editor.gd",
	]:
		var sc := load(spath)
		_assert_true(sc != null, "Script should load cleanly: %s" % spath)

	if _failed > 0:
		printerr("FAILED: %d checks" % _failed)
		quit(1)
	else:
		print("[PASS] All 8 new event commands checks passed.")
		quit(0)
