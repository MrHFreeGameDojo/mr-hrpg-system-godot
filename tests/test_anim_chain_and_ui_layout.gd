extends SceneTree

## 再生終了後再生アニメ・前倒しフレーム・ループ上限(10回)・プレビューUI下部移動の総合検証テスト。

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
	await _test_data_fields_and_legacy_compat()
	await _test_chain_start_override_and_lead_frames()
	await _test_chain_loop_limit_10()
	await _test_preview_controls_below_viewport_and_editor_ui()

	print("RESULT: PASS=%d / FAIL=%d" % [_pass_count, _fail_count])
	quit(0 if _fail_count == 0 else 1)


func _test_data_fields_and_legacy_compat() -> void:
	var p := AnimationPartData.new()
	_check(p.on_end_part_id == "", "on_end_part_id 既定値が空文字")
	_check(p.end_lead_frames == 0, "end_lead_frames 既定値が 0")

	p.end_lead_frames = -12
	_check(p.end_lead_frames == 0, "end_lead_frames 負値が 0 にクランプ")
	p.on_end_part_id = " next_part "
	p.end_lead_frames = 15
	_check(p.on_end_part_id == "next_part", "on_end_part_id がトリムされて保存される")
	_check(p.end_lead_frames == 15, "end_lead_frames に正値を設定できる")

	var rt_path := "user://_tmp_chain_part_rt.tres"
	_check(ResourceSaver.save(p, rt_path) == OK, "AnimationPartData を保存できる")
	var rt := ResourceLoader.load(rt_path) as AnimationPartData
	_check(rt != null and rt.on_end_part_id == "next_part" and rt.end_lead_frames == 15, "保存/再読込で新2項目が保持される")
	if FileAccess.file_exists(rt_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(rt_path))

	var legacy_path := "user://_tmp_legacy_chain_part.tres"
	var f := FileAccess.open(legacy_path, FileAccess.WRITE)
	f.store_string("""[gd_resource type="AnimationPartData" format=3]

[resource]
part_id = "old_part"
display_name = "旧パーツ"
""")
	f.close()
	var legacy := ResourceLoader.load(legacy_path) as AnimationPartData
	_check(legacy != null and legacy.on_end_part_id == "" and legacy.end_lead_frames == 0, "旧形式パーツ読込時に新2項目がデフォルト(空文字 / 0)")
	if FileAccess.file_exists(legacy_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(legacy_path))


func _test_chain_start_override_and_lead_frames() -> void:
	var player: Node2D = _BattleAnimationPlayer.new() as Node2D
	root.add_child(player)
	await process_frame

	var se_db := AudioDatabase.new()
	var part_db := AnimationPartDatabase.new()

	# SEのみのパーツを使うことで、ファイル差による duration のブレ無く 0.6s (36F) を厳密検証
	var se_dummy := AnimationSeEntry.new()
	se_dummy.se_id = "dummy_se_for_duration"
	se_dummy.frame = 0

	var p_a := AnimationPartData.new()
	p_a.part_id = "part_a"
	p_a.display_name = "パーツA"
	p_a.start_target_type = AnimationPartData.ANIM_TARGET_SCREEN_CENTER
	p_a.end_target_type = AnimationPartData.ANIM_TARGET_SCREEN_CENTER
	p_a.end_offset_x_min = -120.0
	p_a.end_offset_x_max = -120.0
	p_a.end_offset_y_min = -180.0
	p_a.end_offset_y_max = -180.0
	p_a.se_entries = [se_dummy]
	p_a.on_end_part_id = "part_b"
	p_a.end_lead_frames = 10 # 36F - 10F = 26F で発動

	var p_b := AnimationPartData.new()
	p_b.part_id = "part_b"
	p_b.display_name = "パーツB"
	# あえて遠く離れた始点設定を入れて、直前パーツ終了位置で上書きされることを検証
	p_b.start_target_type = AnimationPartData.ANIM_TARGET_ACTOR
	p_b.start_offset_x_min = 999.0
	p_b.start_offset_x_max = 999.0
	p_b.end_target_type = AnimationPartData.ANIM_TARGET_TARGET
	p_b.se_entries = [se_dummy]

	part_db.parts = [p_a, p_b]

	var resolver := func(id: int, _anchor: int) -> Vector2:
		return Vector2(640.0, 560.0) if id == 0 else Vector2(640.0, 230.0)
	var t_ids: Array[int] = [1]

	var ok: bool = bool(player.call("play_animation_part_by_ids", p_a, 0, 1, t_ids, resolver, Vector2(640.0, 360.0), se_db, "A", true, part_db))
	_check(ok, "パーツAの再生開始成功")
	_check(int(player.call("get_pending_spawn_count")) == 1, "パーツBが再生終了前倒し待機キューに1件登録される")

	# 20F 時点ではまだ発動しない（36F - 10F = 26F）
	player.call("_process", 20.0 / 60.0)
	_check(int(player.call("get_pending_spawn_count")) == 1, "20F時点ではまだパーツBが未発動")

	# さらに 7F (計27F) 経過でパーツBが発動し、始点 p0 がパーツAの終了座標 (520, 180) になる
	player.call("_process", 7.0 / 60.0)
	_check(int(player.call("get_pending_spawn_count")) == 0, "27F時点でパーツBが発動済み")

	var snaps: Array = player.call("get_active_instances_snapshot")
	var found_b := false
	for sv in snaps:
		var s: Dictionary = sv as Dictionary
		if str(s.get("label", "")).contains("パーツB"):
			found_b = true
			var p0: Vector2 = s["p0"]
			_check(p0.is_equal_approx(Vector2(520.0, 180.0)), "連鎖パーツBの始点が直前パーツAの終了座標(520,180)に一致 (actual=%s)" % str(p0))
	_check(found_b, "連鎖パーツBのアクティブインスタンスが存在する")

	# 前倒しフレームが総再生フレーム数以上 (9999F) の場合は 0F クランプで即時発動
	player.call("clear_all")
	p_a.end_lead_frames = 9999
	player.call("play_animation_part_by_ids", p_a, 0, 1, t_ids, resolver, Vector2(640.0, 360.0), se_db, "A_clamp", true, part_db)
	player.call("_process", 0.016)
	_check(int(player.call("get_pending_spawn_count")) == 0, "過大な前倒しフレーム(9999F)が0Fにクランプされ安全に発動")

	player.call("clear_all")
	player.queue_free()
	await process_frame


func _test_chain_loop_limit_10() -> void:
	var player: Node2D = _BattleAnimationPlayer.new() as Node2D
	root.add_child(player)
	await process_frame

	var se_db := AudioDatabase.new()
	var part_db := AnimationPartDatabase.new()

	var se_dummy := AnimationSeEntry.new()
	se_dummy.se_id = "dummy_loop_se"
	se_dummy.frame = 0

	var p_loop := AnimationPartData.new()
	p_loop.part_id = "loop_p"
	p_loop.display_name = "ループパーツ"
	p_loop.se_entries = [se_dummy]
	p_loop.on_end_part_id = "loop_p"
	p_loop.end_lead_frames = 9999 # 次フレームで即連鎖
	part_db.parts = [p_loop]

	var limit_state := { "hit": false, "msg": "" }
	player.chain_limit_exceeded.connect(func(msg: String) -> void:
		limit_state["hit"] = true
		limit_state["msg"] = msg
	)

	var resolver := func(_id: int, _anchor: int) -> Vector2: return Vector2(640.0, 360.0)
	var t_ids: Array[int] = [1]
	player.call("play_animation_part_by_ids", p_loop, 0, 1, t_ids, resolver, Vector2(640.0, 360.0), se_db, "loop", true, part_db)

	for i in range(15):
		player.call("_process", 0.02)

	_check(bool(limit_state["hit"]), "自己ループ時に上限10回でエラーシグナルが発火し中断される")
	_check(int(player.call("get_pending_spawn_count")) == 0, "中断後は待機キューが空になる")

	player.call("clear_all")
	player.queue_free()
	await process_frame


func _collect_texts(node: Node, out: PackedStringArray) -> void:
	for ch in node.get_children():
		if ch is Label:
			out.push_back((ch as Label).text)
		elif ch is Button:
			out.push_back((ch as Button).text)
		_collect_texts(ch, out)


func _test_preview_controls_below_viewport_and_editor_ui() -> void:
	var prev: Control = _AnimationPreviewControl.new() as Control
	root.add_child(prev)
	await process_frame

	var vp_container: SubViewportContainer = prev.get("_vp_container") as SubViewportContainer
	var play_btn: Button = prev.get("_play_btn") as Button
	var stop_btn: Button = prev.get("_stop_btn") as Button
	var guide_chk: CheckBox = prev.get("_guide_check") as CheckBox

	_check(vp_container != null and play_btn != null and stop_btn != null and guide_chk != null, "プレビューの主要コントロールが存在する")
	var vp_y := vp_container.get_global_rect().end.y
	_check(play_btn.get_global_rect().position.y >= vp_y - 1.0, "再生ボタンがプレビュー下部に配置されている")
	_check(stop_btn.get_global_rect().position.y >= vp_y - 1.0, "停止ボタンがプレビュー下部に配置されている")
	_check(guide_chk.get_global_rect().position.y >= vp_y - 1.0, "軌道ガイドがプレビュー下部に配置されている")

	prev.queue_free()
	await process_frame

	var editor: Control = _DatabaseEditorScene.instantiate() as Control
	root.add_child(editor)
	await process_frame
	await process_frame
	editor.call("_on_add_anim_part")
	await process_frame

	var texts := PackedStringArray()
	_collect_texts(editor.get("_anim_part_detail_box") as Node, texts)
	var joined := " | ".join(texts)
	_check(joined.contains("再生終了後再生アニメ"), "パーツ編集UIに『再生終了後再生アニメ』がある")
	_check(joined.contains("再生終了前倒しフレーム"), "パーツ編集UIに『再生終了前倒しフレーム』がある")

	editor.queue_free()
	await process_frame
