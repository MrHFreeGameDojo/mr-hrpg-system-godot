extends SceneTree

## 終点「中間点と同じ」・曲線移動誤差2区間・移動方向を向くZ軸自動補正の総合検証テスト。

const _BattleAnimationPlayer := preload("res://core/scripts/battle/battle_animation_player.gd")
const _EffectAnimationHelper := preload("res://core/scripts/common/effect_animation_helper.gd")
const _DatabaseEditorScene := preload("res://editor/scenes/database_editor_scene.tscn")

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
	await _test_data_fallback_and_compat()
	await _test_same_as_mid_and_two_curves()
	await _test_orient_to_move_and_zero_dist()
	await _test_editor_ui_visibility()

	print("RESULT: PASS=%d / FAIL=%d" % [_pass_count, _fail_count])
	quit(0 if _fail_count == 0 else 1)


func _test_data_fallback_and_compat() -> void:
	var p := AnimationPartData.new()
	p.mid_enabled = true
	p.end_target_type = AnimationPartData.ANIM_TARGET_SAME_AS_MID
	_check(p.end_target_type == AnimationPartData.ANIM_TARGET_SAME_AS_MID, "中間点ON時に終点へ『中間点と同じ』を設定可能")

	# 中間点OFFで自動的に『始点と同じ』へフォールバック
	p.mid_enabled = false
	_check(p.end_target_type == AnimationPartData.ANIM_TARGET_SAME_AS_START, "中間点OFF時に終点が自動的に『始点と同じ』へ切替")

	# 新項目デフォルト値
	_check(not p.start_orient_to_move and not p.mid_orient_to_move and not p.end_orient_to_move, "移動方向補正3フラグのデフォルトが false")
	_check(is_equal_approx(p.curve_offset_2_x_min, 0.0) and is_equal_approx(p.curve_offset_2_y_max, 0.0), "後半曲線移動誤差デフォルトが 0.0")

	# 保存・再読込ラウンドトリップ（mid_enabled=true + SAME_AS_MID）
	p.mid_enabled = true
	p.end_target_type = AnimationPartData.ANIM_TARGET_SAME_AS_MID
	p.curve_offset_2_x_min = 75.0
	p.curve_offset_2_x_max = 75.0
	p.start_orient_to_move = true
	p.mid_orient_to_move = true
	p.end_orient_to_move = true
	var rt_path := "user://_tmp_mid_feat_rt.tres"
	_check(ResourceSaver.save(p, rt_path) == OK, "新項目を含む AnimationPartData を保存可能")
	var rt := ResourceLoader.load(rt_path) as AnimationPartData
	_check(rt != null and rt.mid_enabled and rt.end_target_type == AnimationPartData.ANIM_TARGET_SAME_AS_MID and is_equal_approx(rt.curve_offset_2_x_min, 75.0) and rt.start_orient_to_move and rt.mid_orient_to_move and rt.end_orient_to_move, "保存/再読込で全項目が保持される")
	if FileAccess.file_exists(rt_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(rt_path))

	# 旧形式読込互換
	var legacy_path := "user://_tmp_legacy_mid_feat.tres"
	var f := FileAccess.open(legacy_path, FileAccess.WRITE)
	f.store_string("""[gd_resource type="AnimationPartData" format=3]

[resource]
part_id = "legacy_mf"
display_name = "旧パーツ"
""")
	f.close()
	var leg := ResourceLoader.load(legacy_path) as AnimationPartData
	_check(leg != null and not leg.start_orient_to_move and not leg.mid_orient_to_move and not leg.end_orient_to_move and is_equal_approx(leg.curve_offset_2_x_min, 0.0), "旧形式読込時に新項目がデフォルト値(false / 0.0)")
	if FileAccess.file_exists(legacy_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(legacy_path))


func _test_same_as_mid_and_two_curves() -> void:
	var player: Node2D = _BattleAnimationPlayer.new() as Node2D
	root.add_child(player)
	await process_frame

	var se := AnimationSeEntry.new()
	se.se_id = "dummy"
	se.frame = 0

	var p := AnimationPartData.new()
	p.part_id = "curve2"
	p.se_entries = [se]
	p.start_target_type = AnimationPartData.ANIM_TARGET_SCREEN_CENTER
	p.mid_enabled = true
	p.mid_target_type = AnimationPartData.ANIM_TARGET_SCREEN_CENTER
	p.mid_offset_x_min = 200.0
	p.mid_offset_x_max = 200.0
	p.mid_offset_y_min = 100.0
	p.mid_offset_y_max = 100.0
	p.end_target_type = AnimationPartData.ANIM_TARGET_SAME_AS_MID
	p.end_offset_x_min = 50.0
	p.end_offset_x_max = 50.0
	p.end_offset_y_min = -40.0
	p.end_offset_y_max = -40.0
	p.curve_offset_x_min = 10.0
	p.curve_offset_x_max = 10.0
	p.curve_offset_y_min = -30.0
	p.curve_offset_y_max = -30.0
	p.curve_offset_2_x_min = -20.0
	p.curve_offset_2_x_max = -20.0
	p.curve_offset_2_y_min = 60.0
	p.curve_offset_2_y_max = 60.0

	var resolver := func(_id: int, _anchor: int) -> Vector2: return Vector2.ZERO
	var t_ids: Array[int] = [1]
	player.call("play_animation_part_by_ids", p, 0, 1, t_ids, resolver, Vector2.ZERO, AudioDatabase.new())
	var snap: Dictionary = player.call("get_active_instances_snapshot")[0]
	var p0: Vector2 = snap["p0"]
	var p_mid: Vector2 = snap["p_mid"]
	var p2: Vector2 = snap["p2"]
	var p1: Vector2 = snap["p1"]
	var p1_b: Vector2 = snap["p1_b"]

	_check(p_mid.is_equal_approx(Vector2(200.0, 100.0)), "中間点座標 (200, 100)")
	_check(p2.is_equal_approx(Vector2(250.0, 60.0)), "終点『中間点と同じ』+ズレ = (250, 60) (actual=%s)" % str(p2))
	_check(p1.is_equal_approx((p0 + p_mid) * 0.5 + Vector2(10.0, -30.0)), "前半制御点 p1 に curve_offset が反映")
	_check(p1_b.is_equal_approx((p_mid + p2) * 0.5 + Vector2(-20.0, 60.0)), "後半制御点 p1_b に curve_offset_2 が反映")

	player.call("clear_all")
	player.queue_free()
	await process_frame


func _test_orient_to_move_and_zero_dist() -> void:
	var eff_files: PackedStringArray = _EffectAnimationHelper.list_effect_files()
	if eff_files.is_empty():
		_check(false, "RTP effects フォルダに .efkefc が存在")
		return

	var player: Node2D = _BattleAnimationPlayer.new() as Node2D
	root.add_child(player)
	await process_frame

	# 真下移動 (0,0)->(0,200): 移動方向角 = +90° + 手動 Z = 10° => 100°
	var p := AnimationPartData.new()
	p.part_id = "orient_down"
	p.effect_file = eff_files[0]
	p.start_target_type = AnimationPartData.ANIM_TARGET_SCREEN_CENTER
	p.end_target_type = AnimationPartData.ANIM_TARGET_SCREEN_CENTER
	p.end_offset_y_min = 200.0
	p.end_offset_y_max = 200.0
	p.start_rot_z = 10.0
	p.end_rot_z = 10.0
	p.start_orient_to_move = true
	p.end_orient_to_move = true

	var resolver := func(_id: int, _anchor: int) -> Vector2: return Vector2.ZERO
	var t_ids: Array[int] = [1]
	player.call("play_animation_part_by_ids", p, 0, 1, t_ids, resolver, Vector2.ZERO, AudioDatabase.new())
	var active: Array = player.get("_active_instances")
	active[0]["duration"] = 1.0
	var em: Node2D = active[0]["emitter"] as Node2D
	if em != null:
		var ori0: Vector3 = em.call("get_orientation")
		_check(is_equal_approx(ori0.z, 100.0), "真下移動の開始Z角 = 90° + 10° = 100° (actual=%.2f)" % ori0.z)
		player.call("_process", 0.5)
		var ori1: Vector3 = em.call("get_orientation")
		_check(is_equal_approx(ori1.z, 100.0), "真下移動の中間Z角 = 100° (actual=%.2f)" % ori1.z)

	# 移動距離 0 (0,0)->(0,0): NaN にならず手動角 25° になる
	player.call("clear_all")
	await process_frame
	p.end_offset_y_min = 0.0
	p.end_offset_y_max = 0.0
	p.start_rot_z = 25.0
	p.end_rot_z = 25.0
	player.call("play_animation_part_by_ids", p, 0, 1, t_ids, resolver, Vector2.ZERO, AudioDatabase.new())
	var active2: Array = player.get("_active_instances")
	active2[0]["duration"] = 1.0
	var em2: Node2D = active2[0]["emitter"] as Node2D
	if em2 != null:
		player.call("_process", 0.5)
		var ori_z: Vector3 = em2.call("get_orientation")
		_check(is_finite(ori_z.z) and is_equal_approx(ori_z.z, 25.0), "移動距離0でもNaNにならず手動角 25° (actual=%.2f)" % ori_z.z)

	player.call("clear_all")
	player.queue_free()
	await process_frame


func _collect_ui_info(node: Node, labels: PackedStringArray, opt_items: PackedStringArray) -> void:
	for ch in node.get_children():
		if ch is Label:
			labels.push_back((ch as Label).text)
		elif ch is CheckBox:
			labels.push_back((ch as CheckBox).text)
		elif ch is OptionButton:
			var ob := ch as OptionButton
			for i in range(ob.item_count):
				opt_items.push_back(ob.get_item_text(i))
		_collect_ui_info(ch, labels, opt_items)


func _test_editor_ui_visibility() -> void:
	var editor: Control = _DatabaseEditorScene.instantiate() as Control
	root.add_child(editor)
	await process_frame
	await process_frame
	editor.call("_on_add_anim_part")
	await process_frame

	var labels_off := PackedStringArray()
	var opts_off := PackedStringArray()
	_collect_ui_info(editor.get("_anim_part_detail_box") as Node, labels_off, opts_off)
	_check(not opts_off.has("中間点と同じ"), "中間点OFF時は終点選択肢に『中間点と同じ』が表示されない")
	_check(not (" | ".join(labels_off)).contains("曲線移動X誤差（後半）"), "中間点OFF時は後半曲線誤差が非表示")

	var pdb: AnimationPartDatabase = editor.get("_anim_part_db") as AnimationPartDatabase
	var part: AnimationPartData = pdb.parts[pdb.parts.size() - 1] as AnimationPartData
	part.mid_enabled = true
	part.end_target_type = AnimationPartData.ANIM_TARGET_SAME_AS_MID
	editor.call("_rebuild_anim_part_detail")
	await process_frame

	var labels_on := PackedStringArray()
	var opts_on := PackedStringArray()
	_collect_ui_info(editor.get("_anim_part_detail_box") as Node, labels_on, opts_on)
	_check(opts_on.has("中間点と同じ"), "中間点ON時は終点選択肢に『中間点と同じ』が表示される")
	_check((" | ".join(labels_on)).contains("曲線移動X誤差（後半）"), "中間点ON時は後半曲線誤差が表示される")
	_check((" | ".join(labels_on)).contains("移動方向を向く（Z軸自動補正）"), "移動方向を向くチェックボックスが表示される")

	# OFF に戻すと end_target_type が SAME_AS_START へ自動切替される
	part.mid_enabled = false
	editor.call("_rebuild_anim_part_detail")
	await process_frame
	_check(part.end_target_type == AnimationPartData.ANIM_TARGET_SAME_AS_START, "UI側でも中間点OFF時に終点が『始点と同じ』へ戻る")

	editor.queue_free()
	await process_frame
