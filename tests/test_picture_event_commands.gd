extends SceneTree

## イベントコマンド「ピクチャの表示 / 移動 / 回転 / 色変更 / 消去」および PictureManager の総合検証テスト。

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


func _approx(a: float, b: float, eps: float = 0.05) -> bool:
	return absf(a - b) <= eps


func _run_all() -> void:
	_test_command_registry_and_summaries()
	_test_origin_and_easing_math()
	_test_picture_manager_operations()
	_test_bugfix_regressions()
	await _test_event_runner_and_session_roundtrip()


func _test_command_registry_and_summaries() -> void:
	var expected_types: Array[String] = [
		MapEventCommand.TYPE_SHOW_PICTURE,
		MapEventCommand.TYPE_MOVE_PICTURE,
		MapEventCommand.TYPE_ROTATE_PICTURE,
		MapEventCommand.TYPE_TINT_PICTURE,
		MapEventCommand.TYPE_ERASE_PICTURE,
	]
	for t: String in expected_types:
		var found := false
		for entry: Dictionary in MapEventCommand.COMMAND_TYPE_LIST:
			if str(entry.get("type", "")) == t:
				found = true
				break
		_assert(found, "COMMAND_TYPE_LIST に %s が登録されている" % t)
		var def_cmd := MapEventCommand.create_default(t)
		_assert(str(def_cmd.get("type", "")) == t, "create_default(%s) が正しいtypeを返す" % t)
		var summary := MapEventCommand.format_summary(def_cmd)
		_assert(not summary.begins_with("◆不明コマンド"), "format_summary(%s) が要約を返す: %s" % [t, summary])


func _test_origin_and_easing_math() -> void:
	# 1〜100番のクランプ
	_assert(PictureManager.clamp_picture_id(0) == 1, "番号0が1にクランプされる")
	_assert(PictureManager.clamp_picture_id(101) == 100, "番号101が100にクランプされる")
	_assert(PictureManager.clamp_picture_id(50) == 50, "番号50はそのまま")

	# 9点原点すべて
	var expected_origins: Array[Vector2] = [
		Vector2(0.0, 0.0), Vector2(0.5, 0.0), Vector2(1.0, 0.0),
		Vector2(0.0, 0.5), Vector2(0.5, 0.5), Vector2(1.0, 0.5),
		Vector2(0.0, 1.0), Vector2(0.5, 1.0), Vector2(1.0, 1.0),
	]
	for i in range(9):
		var f := PictureManager.get_origin_factor(i)
		_assert(f.is_equal_approx(expected_origins[i]), "原点 %d (%s) の係数が正しい: %s" % [i, PictureManager.get_origin_label(i), str(f)])

	# 補間4種の中間値 (t = 0.5)
	_assert(_approx(PictureManager.evaluate_easing(0.5, PictureManager.EASING_LINEAR), 0.5), "Linear(0.5) == 0.5")
	_assert(_approx(PictureManager.evaluate_easing(0.5, PictureManager.EASING_EASE_IN), 0.25), "EaseIn(0.5) == 0.25")
	_assert(_approx(PictureManager.evaluate_easing(0.5, PictureManager.EASING_EASE_OUT), 0.75), "EaseOut(0.5) == 0.75")
	_assert(_approx(PictureManager.evaluate_easing(0.5, PictureManager.EASING_EASE_IN_OUT), 0.5), "EaseInOut(0.5) == 0.5")
	_assert(PictureManager.evaluate_easing(0.25, PictureManager.EASING_EASE_IN_OUT) < 0.25, "EaseInOut(0.25) < 0.25")
	_assert(PictureManager.evaluate_easing(0.75, PictureManager.EASING_EASE_IN_OUT) > 0.75, "EaseInOut(0.75) > 0.75")


func _create_temp_test_png(path: String, w: int, h: int) -> bool:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.8, 0.4, 0.2, 1.0))
	return img.save_png(path) == OK


func _test_picture_manager_operations() -> void:
	var tmp_path := "user://test_picture_100x60.png"
	_assert(_create_temp_test_png(tmp_path, 100, 60), "テスト用100x60 PNG画像を生成できた")

	var pm := PictureManager.new()
	root.add_child(pm)

	var finished_waits: Array[String] = []
	pm.picture_wait_finished.connect(func(wk: String) -> void:
		finished_waits.append(wk)
	)

	# 1. ピクチャの表示（補間あり・ウェイトあり・中央原点・加算合成）
	var show_wk := pm.show_picture({
		"picture_id": 10,
		"image_path": tmp_path,
		"origin": PictureManager.ORIGIN_CENTER,
		"x": 320.0,
		"y": 180.0,
		"scale_x": 150.0,
		"scale_y": 80.0,
		"opacity": 200,
		"blend_mode": PictureManager.BLEND_ADD,
		"duration_frames": 20,
		"easing_type": PictureManager.EASING_LINEAR,
		"wait_for_completion": true,
	})
	_assert(not show_wk.is_empty(), "補間あり表示でウェイトキーが返る")
	_assert(pm.has_picture(10), "ピクチャ#10が登録されている")
	var sp10 := pm.get_picture_sprite(10)
	_assert(sp10 != null, "ピクチャ#10のSprite2Dが生成されている")
	_assert(sp10.offset.is_equal_approx(Vector2(-50.0, -30.0)), "中央原点オフセットが (-50, -30): %s" % str(sp10.offset))
	_assert(sp10.position.is_equal_approx(Vector2(320.0, 180.0)), "初期位置が (320, 180)")
	_assert(sp10.scale.is_equal_approx(Vector2(1.5, 0.8)), "初期拡大率が (1.5, 0.8)")
	_assert(sp10.z_index == 10, "描画順 z_index == 10")
	_assert(sp10.material is CanvasItemMaterial and (sp10.material as CanvasItemMaterial).blend_mode == CanvasItemMaterial.BLEND_MODE_ADD, "デフォルト色調＋加算合成で CanvasItemMaterial(ADD) が適用")
	_assert(_approx(float(pm.get_picture_state(10).get("opacity", -1.0)), 0.0), "補間開始時の不透明度は 0")

	pm.step_frames(10.0)
	_assert(_approx(float(pm.get_picture_state(10).get("opacity", -1.0)), 100.0), "10/20フレーム後の不透明度が 100")
	_assert(not finished_waits.has(show_wk), "補間途中ではウェイト完了していない")

	pm.step_frames(10.0)
	_assert(_approx(float(pm.get_picture_state(10).get("opacity", -1.0)), 200.0), "20/20フレーム後の不透明度が 200")
	_assert(finished_waits.has(show_wk), "表示補間完了でウェイト通知が発火した")

	# 2. ピクチャの移動（右下原点・減算合成・EaseOut・ウェイトあり）
	var move_wk := pm.move_picture({
		"picture_id": 10,
		"origin": PictureManager.ORIGIN_BOTTOM_RIGHT,
		"x": 520.0,
		"y": 380.0,
		"scale_x": 200.0,
		"scale_y": 100.0,
		"opacity": 120,
		"blend_mode": PictureManager.BLEND_SUB,
		"duration_frames": 20,
		"easing_type": PictureManager.EASING_EASE_OUT,
		"wait_for_completion": true,
	})
	_assert(sp10.offset.is_equal_approx(Vector2(-100.0, -60.0)), "右下原点オフセットが (-100, -60): %s" % str(sp10.offset))
	pm.step_frames(10.0) # EaseOut(0.5) = 0.75 -> x = 320 + 200*0.75 = 470
	_assert(_approx(float(pm.get_picture_state(10).get("x", 0.0)), 470.0), "EaseOut移動の10フレーム後 X == 470")
	pm.step_frames(10.0)
	_assert(_approx(float(pm.get_picture_state(10).get("x", 0.0)), 520.0), "移動完了後 X == 520")
	_assert(_approx(float(pm.get_picture_state(10).get("opacity", 0.0)), 120.0), "移動完了後 不透明度 == 120")
	_assert(finished_waits.has(move_wk), "移動完了でウェイト通知が発火した")

	# 3. ピクチャの回転（速度 +3.0 -> 15フレームで45度、0で停止）
	pm.rotate_picture({ "picture_id": 10, "speed": 3.0 })
	pm.step_frames(15.0)
	_assert(_approx(float(pm.get_picture_state(10).get("angle", 0.0)), 45.0), "速度3で15フレーム後の角度 == 45度")
	_assert(_approx(sp10.rotation_degrees, 45.0), "Sprite2D.rotation_degrees == 45度")
	pm.rotate_picture({ "picture_id": 10, "speed": 0.0 })
	pm.step_frames(10.0)
	_assert(_approx(float(pm.get_picture_state(10).get("angle", 0.0)), 45.0), "速度0設定後は角度45度で停止維持")

	# 4. ピクチャの色変更（減算合成＋トーンのシェーダー両立）
	var tint_wk := pm.tint_picture({
		"picture_id": 10,
		"red": 100,
		"green": -50,
		"blue": 20,
		"gray": 128,
		"duration_frames": 10,
		"wait_for_completion": true,
	})
	pm.step_frames(5.0)
	var mid_tone := pm.get_picture_state(10).get("tone", {}) as Dictionary
	_assert(_approx(float(mid_tone.get("red", 0.0)), 50.0), "色変更5/10フレーム後 R == 50")
	_assert(_approx(float(mid_tone.get("gray", 0.0)), 64.0), "色変更5/10フレーム後 Gray == 64")
	_assert(sp10.material is ShaderMaterial, "色変更適用時は ShaderMaterial が適用されている")
	pm.step_frames(5.0)
	_assert(finished_waits.has(tint_wk), "色変更完了でウェイト通知が発火した")
	var smat := sp10.material as ShaderMaterial
	var shader_code := smat.shader.code if (smat != null and smat.shader != null) else ""
	_assert(shader_code.contains("render_mode blend_sub;"), "減算合成＋色変更時に blend_sub シェーダーが使われている")

	# 5. セーブ/ロード状態エクスポート＆インポート
	var exported := pm.export_states()
	var pm2 := PictureManager.new()
	root.add_child(pm2)
	pm2.import_states(exported)
	_assert(pm2.has_picture(10), "import_states 後にピクチャ#10が復元される")
	var st2 := pm2.get_picture_state(10)
	_assert(_approx(float(st2.get("x", 0.0)), 520.0) and _approx(float(st2.get("angle", 0.0)), 45.0), "座標・角度が復元される")
	_assert(int(st2.get("blend_mode", -1)) == PictureManager.BLEND_SUB, "合成モード(減算)が復元される")
	pm2.queue_free()

	# 6. 存在しない番号への移動でもハングせず即通知
	finished_waits.clear()
	pm.move_picture({
		"picture_id": 99,
		"x": 100.0,
		"y": 100.0,
		"duration_frames": 30,
		"wait_for_completion": true,
		"wait_key": "missing_99_wait",
	})
	_assert(finished_waits.has("missing_99_wait"), "存在しない番号の移動でもウェイトが即解除される")

	# 7. ピクチャの消去（進行中ウェイトも安全解除）
	finished_waits.clear()
	var pending_wk := pm.move_picture({
		"picture_id": 10,
		"x": 0.0,
		"y": 0.0,
		"duration_frames": 60,
		"wait_for_completion": true,
	})
	pm.erase_picture(10)
	_assert(not pm.has_picture(10), "erase_picture(10) でピクチャ#10が消去された")
	_assert(finished_waits.has(pending_wk), "消去時に進行中ウェイトが安全に解放された")

	pm.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_path))


func _test_event_runner_and_session_roundtrip() -> void:
	var tmp_path := "user://test_picture_runner.png"
	_create_temp_test_png(tmp_path, 64, 64)

	var session := MapRuntimeSession.new()
	session.initialize_from_databases()
	session.set_int_var("1", 240)
	session.set_int_var("2", 160)

	var pm := PictureManager.new()
	root.add_child(pm)
	var runner := MapEventRunner.new()
	root.add_child(runner)

	pm.picture_wait_finished.connect(runner.notify_picture_effect_finished)
	pm.pictures_changed.connect(func() -> void:
		session.set_picture_states(pm.export_states())
	)
	runner.show_picture_requested.connect(func(cfg: Dictionary) -> void:
		pm.show_picture(cfg)
	)
	runner.move_picture_requested.connect(func(cfg: Dictionary) -> void:
		pm.move_picture(cfg)
	)
	runner.rotate_picture_requested.connect(func(cfg: Dictionary) -> void:
		pm.rotate_picture(cfg)
	)
	runner.tint_picture_requested.connect(func(cfg: Dictionary) -> void:
		pm.tint_picture(cfg)
	)
	runner.erase_picture_requested.connect(func(cfg: Dictionary) -> void:
		pm.erase_picture(int(cfg.get("picture_id", 1)))
	)

	var commands: Array = [
		{
			"type": MapEventCommand.TYPE_SHOW_PICTURE,
			"picture_id": 100,
			"image_path": tmp_path,
			"origin": PictureManager.ORIGIN_TOP_LEFT,
			"coord_mode": "variable",
			"x_var_key": "1",
			"y_var_key": "2",
			"scale_x": 100.0,
			"scale_y": 100.0,
			"opacity": 255,
			"blend_mode": PictureManager.BLEND_NORMAL,
			"duration_frames": 6,
			"easing_type": PictureManager.EASING_LINEAR,
			"wait_for_completion": true,
		},
		{
			"type": MapEventCommand.TYPE_ROTATE_PICTURE,
			"picture_id": 100,
			"speed": 5.0,
		},
		{
			"type": MapEventCommand.TYPE_MOVE_PICTURE,
			"picture_id": 100,
			"origin": PictureManager.ORIGIN_CENTER,
			"coord_mode": "direct",
			"x": 400.0,
			"y": 300.0,
			"scale_x": 120.0,
			"scale_y": 120.0,
			"opacity": 180,
			"blend_mode": PictureManager.BLEND_ADD,
			"duration_frames": 6,
			"easing_type": PictureManager.EASING_EASE_IN_OUT,
			"wait_for_completion": true,
		},
		{
			"type": MapEventCommand.TYPE_TINT_PICTURE,
			"picture_id": 100,
			"red": 40,
			"green": 20,
			"blue": -30,
			"gray": 50,
			"duration_frames": 6,
			"wait_for_completion": true,
		},
		# 存在しない番号の移動（ウェイトONでもハングせず次へ進む）
		{
			"type": MapEventCommand.TYPE_MOVE_PICTURE,
			"picture_id": 77,
			"origin": PictureManager.ORIGIN_CENTER,
			"coord_mode": "direct",
			"x": 10.0,
			"y": 10.0,
			"scale_x": 100.0,
			"scale_y": 100.0,
			"opacity": 255,
			"blend_mode": PictureManager.BLEND_NORMAL,
			"duration_frames": 10,
			"easing_type": PictureManager.EASING_LINEAR,
			"wait_for_completion": true,
		},
	]

	var done_flag := [false]
	runner.event_finished.connect(func() -> void:
		done_flag[0] = true
	)
	runner.run_game_start_event(commands, session)

	# フレームを進めてすべてのウェイトを完了させる
	var guard := 0
	while not done_flag[0] and guard < 60:
		pm.step_frames(3.0)
		await process_frame
		guard += 1

	_assert(done_flag[0], "MapEventRunner 経由でウェイト付きピクチャコマンド列が完了した")
	_assert(pm.has_picture(100), "イベント完了後にピクチャ#100が表示されている")
	var st100 := pm.get_picture_state(100)
	_assert(_approx(float(st100.get("x", 0.0)), 400.0) and _approx(float(st100.get("y", 0.0)), 300.0), "最終位置 (400, 300)")
	_assert(int(st100.get("origin", -1)) == PictureManager.ORIGIN_CENTER, "最終原点が中央")
	_assert(int(st100.get("blend_mode", -1)) == PictureManager.BLEND_ADD, "最終合成が加算")
	_assert(float(st100.get("angle", 0.0)) > 0.0, "回転が進行している: %s" % str(st100.get("angle", 0.0)))
	_assert(session.get_picture_states().has("100"), "MapRuntimeSession にピクチャ#100状態が同期されている")

	# 消去コマンドを実行
	done_flag[0] = false
	runner.run_game_start_event([
		{ "type": MapEventCommand.TYPE_ERASE_PICTURE, "picture_id": 100 },
	], session)
	await process_frame
	_assert(done_flag[0], "ピクチャの消去イベントが完了した")
	_assert(not pm.has_picture(100), "ピクチャ#100が消去された")
	_assert(not session.get_picture_states().has("100"), "セッションからもピクチャ#100が消去された")

	runner.queue_free()
	pm.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_path))


func _test_bugfix_regressions() -> void:
	# 1. トーンシェーダーでテクスチャ色が2乗されないこと
	var shader := PictureManager._get_tone_shader(PictureManager.BLEND_NORMAL)
	_assert(shader != null and not shader.code.contains("texture(TEXTURE, UV) * COLOR"), "シェーダーに texture*COLOR の2乗バグがない")
	_assert(shader != null and shader.code.contains("vec4 tex = COLOR;"), "シェーダーが vec4 tex = COLOR; を使用している")

	# 2. 存在しない画像の null がキャッシュされず、後から配置すれば読み込めること
	var late_path := "user://test_picture_late_create.png"
	if FileAccess.file_exists(late_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(late_path))
	_assert(PictureManager.load_picture_texture(late_path) == null, "未存在ファイルは null を返す")
	_assert(_create_temp_test_png(late_path, 32, 32), "後からテスト画像を生成した")
	_assert(PictureManager.load_picture_texture(late_path) != null, "null 非キャッシュのため後続ロードでテクスチャを取得できた")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(late_path))

	# 3. 完了コールバック内で erase_picture してもゾンビピクチャが再生成されないこと
	var pm := PictureManager.new()
	root.add_child(pm)
	var move_wk := pm.show_picture({
		"picture_id": 5,
		"opacity": 255,
		"duration_frames": 5,
		"wait_for_completion": true,
	})
	var erased_in_cb := [false]
	pm.picture_wait_finished.connect(func(wk: String) -> void:
		if wk == move_wk:
			pm.erase_picture(5)
			erased_in_cb[0] = true
	)
	pm.step_frames(5.0)
	_assert(erased_in_cb[0], "step_frames 完了コールバックが発火した")
	_assert(not pm.has_picture(5), "完了コールバック内で消去したピクチャ#5が残っていない")
	_assert(pm.get_picture_sprite(5) == null, "完了コールバック内で消去したピクチャ#5のSprite2Dが再生成されていない")

	# 4. clear_all_pictures が pictures_changed を1回だけ発火すること
	pm.show_picture({ "picture_id": 1, "opacity": 255 })
	pm.show_picture({ "picture_id": 2, "opacity": 255 })
	pm.show_picture({ "picture_id": 3, "opacity": 255 })
	var changed_count := [0]
	pm.pictures_changed.connect(func() -> void:
		changed_count[0] += 1
	)
	pm.clear_all_pictures()
	_assert(changed_count[0] == 1, "clear_all_pictures で pictures_changed が1回だけ発火する (actual=%d)" % changed_count[0])
	pm.queue_free()

	# 5. MapEventRunner が無関係な wait_key をリーク蓄積しないこと
	var runner := MapEventRunner.new()
	root.add_child(runner)
	runner.notify_picture_effect_finished("unrelated_key_1")
	runner.notify_picture_effect_finished("unrelated_key_2")
	_assert(runner._completed_picture_wait_keys.is_empty(), "無関係な wait_key が _completed_picture_wait_keys に蓄積されない")
	runner.queue_free()
