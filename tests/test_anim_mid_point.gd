extends SceneTree

## アニメーションパーツ「中間点設定 (mid_*)」・2区間補間・旧形式互換・UI/プレビュー連携の総合検証テスト。

const _BattleAnimationPlayer := preload("res://core/scripts/battle/battle_animation_player.gd")
const _EffectAnimationHelper := preload("res://core/scripts/common/effect_animation_helper.gd")
const _DatabaseEditorScene := preload("res://editor/scenes/database_editor_scene.tscn")
const _AnimationPreviewControl := preload("res://editor/scripts/animation_preview_control.gd")

var _pass_count: int = 0
var _fail_count: int = 0


func _init() -> void:
	call_deferred("_run_all")


func _check(cond: bool, msg: String) -> void:
	if cond:
		_pass_count += 1
		print("[PASS] ", msg)
	else:
		_fail_count += 1
		printerr("[FAIL] ", msg)


func _run_all() -> void:
	await _test_data_defaults_clamps_and_compat()
	await _test_two_segment_interpolation()
	await _test_editor_ui_and_preview_guide()

	print("RESULT: PASS=%d / FAIL=%d" % [_pass_count, _fail_count])
	quit(0 if _fail_count == 0 else 1)


func _test_data_defaults_clamps_and_compat() -> void:
	var p := AnimationPartData.new()
	_check(not p.mid_enabled, "mid_enabled デフォルト OFF (false)")
	_check(is_equal_approx(p.mid_ratio, 0.5), "mid_ratio デフォルト 0.5")
	_check(is_equal_approx(p.mid_scale_x_min, 1.0) and is_equal_approx(p.mid_scale_y_max, 1.0), "mid_scale デフォルト 1.0")

	p.mid_ratio = 0.0
	_check(is_equal_approx(p.mid_ratio, 0.01), "mid_ratio 下限 0.01 にクランプ")
	p.mid_ratio = 1.5
	_check(is_equal_approx(p.mid_ratio, 0.99), "mid_ratio 上限 0.99 にクランプ")
	p.mid_scale_x_max = 5000.0
	_check(is_equal_approx(p.mid_scale_x_max, 2000.0), "mid_scale 上限 2000.0 にクランプ")
	p.mid_scale_y_min = -3.0
	_check(is_equal_approx(p.mid_scale_y_min, 0.0), "mid_scale 下限 0.0 にクランプ")

	# 終点設定との非競合確認
	p.mid_enabled = true
	p.mid_ratio = 0.3
	p.mid_offset_x_min = 111.0
	p.mid_offset_x_max = 111.0
	p.mid_rot_z = 45.0
	p.end_offset_x_min = -222.0
	p.end_offset_x_max = -222.0
	p.end_rot_z = 180.0
	_check(is_equal_approx(p.mid_offset_x_min, 111.0) and is_equal_approx(p.end_offset_x_min, -222.0), "mid_* と end_* が独立保持される")
	_check(is_equal_approx(p.mid_rot_z, 45.0) and is_equal_approx(p.end_rot_z, 180.0), "mid_rot_z と end_rot_z が独立保持される")

	# 保存・再読込ラウンドトリップ
	var rt_path := "user://_tmp_mid_point_rt.tres"
	_check(ResourceSaver.save(p, rt_path) == OK, "mid_* 設定を保存できる")
	var rt := ResourceLoader.load(rt_path) as AnimationPartData
	_check(rt != null and rt.mid_enabled and is_equal_approx(rt.mid_ratio, 0.3) and is_equal_approx(rt.mid_offset_x_min, 111.0) and is_equal_approx(rt.end_offset_x_min, -222.0), "保存/再読込で mid_* と end_* の両方が保持される")
	if FileAccess.file_exists(rt_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(rt_path))

	# 旧形式（mid_* 欠落）読込互換
	var legacy_path := "user://_tmp_legacy_no_mid.tres"
	var f := FileAccess.open(legacy_path, FileAccess.WRITE)
	f.store_string("""[gd_resource type="AnimationPartData" format=3]

[resource]
part_id = "legacy_nomid"
display_name = "旧パーツ"
""")
	f.close()
	var leg := ResourceLoader.load(legacy_path) as AnimationPartData
	_check(leg != null and not leg.mid_enabled and is_equal_approx(leg.mid_ratio, 0.5), "旧形式読込時に mid_enabled=false / mid_ratio=0.5 となる")
	if FileAccess.file_exists(legacy_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(legacy_path))


func _find_emitter(player: Node2D) -> Node2D:
	for ch in player.get_children():
		if ch.get_class() == "EffekseerEmitter2D":
			return ch as Node2D
	return null


func _test_two_segment_interpolation() -> void:
	var eff_files: PackedStringArray = _EffectAnimationHelper.list_effect_files()
	if eff_files.is_empty():
		_check(false, "RTP effects フォルダに .efkefc が1件以上存在する")
		return

	var player: Node2D = _BattleAnimationPlayer.new() as Node2D
	root.add_child(player)
	await process_frame

	var p := AnimationPartData.new()
	p.part_id = "mid_interp"
	p.effect_file = eff_files[0]
	p.start_target_type = AnimationPartData.ANIM_TARGET_SCREEN_CENTER
	p.mid_target_type = AnimationPartData.ANIM_TARGET_SCREEN_CENTER
	p.end_target_type = AnimationPartData.ANIM_TARGET_SCREEN_CENTER
	# screen_center = (0, 0) で厳密計算
	p.start_offset_x_min = 0.0
	p.start_offset_x_max = 0.0
	p.start_offset_y_min = 0.0
	p.start_offset_y_max = 0.0
	p.start_scale_x_min = 1.0
	p.start_scale_x_max = 1.0
	p.start_scale_y_min = 1.0
	p.start_scale_y_max = 1.0
	p.start_rot_x = 0.0
	p.start_rot_y = 0.0

	p.mid_enabled = true
	p.mid_ratio = 0.25
	p.mid_offset_x_min = 300.0
	p.mid_offset_x_max = 300.0
	p.mid_offset_y_min = 100.0
	p.mid_offset_y_max = 100.0
	p.mid_scale_x_min = 3.0
	p.mid_scale_x_max = 3.0
	p.mid_scale_y_min = 3.0
	p.mid_scale_y_max = 3.0
	p.mid_rot_x = 90.0
	p.mid_rot_y = 0.0

	p.end_offset_x_min = 300.0
	p.end_offset_x_max = 300.0
	p.end_offset_y_min = 500.0
	p.end_offset_y_max = 500.0
	p.end_scale_x_min = 1.0
	p.end_scale_x_max = 1.0
	p.end_scale_y_min = 5.0
	p.end_scale_y_max = 5.0
	p.end_rot_x = 90.0
	p.end_rot_y = 180.0

	var resolver := func(_id: int, _anchor: int) -> Vector2: return Vector2.ZERO
	var t_ids: Array[int] = [1]
	player.call("play_animation_part_by_ids", p, 0, 1, t_ids, resolver, Vector2.ZERO, AudioDatabase.new())

	# テスト決定性のため duration を 1.0s に固定
	var active: Array = player.get("_active_instances")
	active[0]["duration"] = 1.0
	var em := _find_emitter(player)
	_check(em != null, "EffekseerEmitter2D が生成されている")

	if em != null:
		# t = 0.125 (区間1の中点 u=0.5)
		player.call("_process", 0.125)
		_check(em.position.is_equal_approx(Vector2(150.0, 50.0)), "t=0.125 座標が (150, 50) (actual=%s)" % str(em.position))
		_check(em.scale.is_equal_approx(Vector2(2.0, 2.0)), "t=0.125 拡大率が (2, 2) (actual=%s)" % str(em.scale))
		var ori1: Vector3 = em.call("get_orientation")
		_check(ori1.is_equal_approx(Vector3(45.0, 0.0, 0.0)), "t=0.125 回転が (45, 0, 0) (actual=%s)" % str(ori1))

		# t = 0.25 (ちょうど中間点)
		player.call("_process", 0.125)
		_check(em.position.is_equal_approx(Vector2(300.0, 100.0)), "t=0.25 座標が中間点 (300, 100) (actual=%s)" % str(em.position))
		_check(em.scale.is_equal_approx(Vector2(3.0, 3.0)), "t=0.25 拡大率が (3, 3) (actual=%s)" % str(em.scale))

		# t = 0.625 (区間2の中点 u=0.5)
		player.call("_process", 0.375)
		_check(em.position.is_equal_approx(Vector2(300.0, 300.0)), "t=0.625 座標が (300, 300) (actual=%s)" % str(em.position))
		_check(em.scale.is_equal_approx(Vector2(2.0, 4.0)), "t=0.625 拡大率が (2, 4) (actual=%s)" % str(em.scale))
		var ori2: Vector3 = em.call("get_orientation")
		_check(ori2.is_equal_approx(Vector3(90.0, 90.0, 0.0)), "t=0.625 回転が (90, 90, 0) (actual=%s)" % str(ori2))

		# t = 1.0 (終点)
		player.call("_process", 0.375)
		_check(em.position.is_equal_approx(Vector2(300.0, 500.0)), "t=1.0 座標が終点 (300, 500) (actual=%s)" % str(em.position))
		_check(em.scale.is_equal_approx(Vector2(1.0, 5.0)), "t=1.0 拡大率が (1, 5) (actual=%s)" % str(em.scale))

	# OFF時は従来通り中間点を無視して始点→終点補間
	player.call("clear_all")
	await process_frame
	p.mid_enabled = false
	player.call("play_animation_part_by_ids", p, 0, 1, t_ids, resolver, Vector2.ZERO, AudioDatabase.new())
	var active2: Array = player.get("_active_instances")
	active2[0]["duration"] = 1.0
	var em2: Node2D = active2[0]["emitter"] as Node2D
	if em2 != null:
		player.call("_process", 0.5)
		_check(em2.position.is_equal_approx(Vector2(150.0, 250.0)), "mid_enabled=false 時は従来補間 (150, 250) (actual=%s)" % str(em2.position))

	player.call("clear_all")
	player.queue_free()
	await process_frame


func _collect_texts(node: Node, out: PackedStringArray) -> void:
	for ch in node.get_children():
		if ch is Label:
			out.push_back((ch as Label).text)
		elif ch is CheckBox:
			out.push_back((ch as CheckBox).text)
		_collect_texts(ch, out)


func _test_editor_ui_and_preview_guide() -> void:
	var editor: Control = _DatabaseEditorScene.instantiate() as Control
	root.add_child(editor)
	await process_frame
	await process_frame
	editor.call("_on_add_anim_part")
	await process_frame

	var texts_off := PackedStringArray()
	_collect_texts(editor.get("_anim_part_detail_box") as Node, texts_off)
	_check((" | ".join(texts_off)).contains("中間点を使用する"), "中間点OFF時に『中間点を使用する』が表示されている")

	var pdb: AnimationPartDatabase = editor.get("_anim_part_db") as AnimationPartDatabase
	var part: AnimationPartData = pdb.parts[pdb.parts.size() - 1] as AnimationPartData
	part.mid_enabled = true
	editor.call("_rebuild_anim_part_detail")
	await process_frame

	var texts_on := PackedStringArray()
	_collect_texts(editor.get("_anim_part_detail_box") as Node, texts_on)
	var joined := " | ".join(texts_on)
	_check(joined.contains("中間点の再生位置"), "中間点ON時に『中間点の再生位置』が表示される")
	_check(joined.contains("中間点基準対象"), "中間点ON時に『中間点基準対象』が表示される")
	_check(joined.contains("横中間点拡大率"), "中間点ON時に『横中間点拡大率』が表示される")
	_check(joined.contains("中間点Z軸回転"), "中間点ON時に『中間点Z軸回転』が表示される")

	# プレビューガイド再生でクラッシュしない
	var prev: Control = editor.get("_anim_part_preview") as Control
	if prev != null:
		var pr: Dictionary = prev.call("play_preview")
		_check(bool(pr.get("guide_only", false)) or int(pr.get("played", 0)) >= 0, "中間点ON時のプレビュー再生が安全に動作する")
		await process_frame

	editor.queue_free()
	await process_frame
