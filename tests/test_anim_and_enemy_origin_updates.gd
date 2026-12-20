extends SceneTree

## アニメーションパーツSE UI・始点XYZ回転・拡大率上限2000.0・敵キャラ足元原点化の検証テスト。

const _DatabaseEditorScene := preload("res://editor/scenes/database_editor_scene.tscn")
const _BattleAnimationPlayer := preload("res://core/scripts/battle/battle_animation_player.gd")
const _EffectAnimationHelper := preload("res://core/scripts/common/effect_animation_helper.gd")
const _EnemyTroopPreviewControl := preload("res://editor/scripts/enemy_troop_preview_control.gd")
const _BattleTestScene := preload("res://core/scenes/battle/battle_test_scene.tscn")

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
	await _test_scale_limits()
	await _test_rotation_degrees_applied()
	await _test_se_list_layout_and_spinbox_max()
	await _test_enemy_feet_origin_and_anchors()
	await _test_troop_preview_defaults()

	print("RESULT: PASS=%d / FAIL=%d" % [_pass_count, _fail_count])
	quit(0 if _fail_count == 0 else 1)


func _test_scale_limits() -> void:
	var p := AnimationPartData.new()
	p.start_scale_x_min = 500.0
	p.start_scale_x_max = 2000.0
	p.start_scale_y_min = 1234.5
	p.start_scale_y_max = 9999.0
	p.end_scale_x_min = -5.0
	p.end_scale_x_max = 2000.0
	p.end_scale_y_min = 100.0
	p.end_scale_y_max = 2500.0

	_check(is_equal_approx(p.start_scale_x_min, 500.0), "start_scale_x_min が 500.0 を保持")
	_check(is_equal_approx(p.start_scale_x_max, 2000.0), "start_scale_x_max が 2000.0 を保持")
	_check(is_equal_approx(p.start_scale_y_min, 1234.5), "start_scale_y_min が 1234.5 を保持")
	_check(is_equal_approx(p.start_scale_y_max, 2000.0), "start_scale_y_max が 2000.0 にクランプ")
	_check(is_equal_approx(p.end_scale_x_min, 0.0), "end_scale_x_min の負値が 0.0 にクランプ")
	_check(is_equal_approx(p.end_scale_x_max, 2000.0), "end_scale_x_max が 2000.0 を保持")
	_check(is_equal_approx(p.end_scale_y_max, 2000.0), "end_scale_y_max が 2000.0 にクランプ")


func _test_rotation_degrees_applied() -> void:
	var eff_files: PackedStringArray = _EffectAnimationHelper.list_effect_files()
	if eff_files.is_empty():
		_check(false, "RTP effects フォルダに .efkefc が1件以上存在する")
		return

	var player: Node2D = _BattleAnimationPlayer.new() as Node2D
	root.add_child(player)
	await process_frame

	var p := AnimationPartData.new()
	p.part_id = "rot_test"
	p.effect_file = eff_files[0]
	p.start_rot_x = 90.0
	p.start_rot_y = -45.0
	p.start_rot_z = 120.0
	p.end_rot_x = 90.0
	p.end_rot_y = -45.0
	p.end_rot_z = 120.0

	var resolver := func(_id: int, _anchor: int) -> Vector2: return Vector2(640.0, 360.0)
	var target_ids: Array[int] = [1]
	var ok: bool = bool(player.call("play_animation_part_by_ids", p, 0, 1, target_ids, resolver, Vector2(640.0, 360.0), AudioDatabase.new()))
	_check(ok, "回転テスト用パーツの再生開始成功")

	var emitter: Node2D = null
	for ch in player.get_children():
		if ch.get_class() == "EffekseerEmitter2D":
			emitter = ch as Node2D
			break
	_check(emitter != null, "EffekseerEmitter2D が生成されている")
	if emitter != null:
		var ori: Vector3 = emitter.call("get_orientation")
		_check(ori.is_equal_approx(Vector3(90.0, -45.0, 120.0)), "始点XYZ回転が度数法でそのまま適用されている (actual=%s)" % str(ori))
		await process_frame
		var ori2: Vector3 = emitter.call("get_orientation")
		_check(ori2.is_equal_approx(Vector3(90.0, -45.0, 120.0)), "1フレーム経過後もXYZ回転(度)が維持されている (actual=%s)" % str(ori2))

	player.call("clear_all")
	player.queue_free()
	await process_frame


func _collect_controls(node: Node, out: Array[Control]) -> void:
	for ch in node.get_children():
		if ch is Control:
			out.append(ch as Control)
		_collect_controls(ch, out)


func _test_se_list_layout_and_spinbox_max() -> void:
	var editor: Control = _DatabaseEditorScene.instantiate() as Control
	root.add_child(editor)
	await process_frame
	await process_frame

	editor.call("_on_add_anim_part")
	var part_db: AnimationPartDatabase = editor.get("_anim_part_db") as AnimationPartDatabase
	var p: AnimationPartData = part_db.parts[part_db.parts.size() - 1] as AnimationPartData
	var se_entry := AnimationSeEntry.new()
	se_entry.frame = 12
	p.se_entries = [se_entry]
	editor.call("_rebuild_anim_part_detail")
	await process_frame

	var detail_box: Node = editor.get("_anim_part_detail_box") as Node
	var ctrls: Array[Control] = []
	_collect_controls(detail_box, ctrls)

	var found_se_opt := false
	var se_opt_ok := false
	var spin_2000_count := 0
	for c in ctrls:
		if c is SpinBox and is_equal_approx((c as SpinBox).max_value, 2000.0):
			spin_2000_count += 1
		if c is OptionButton:
			var opt := c as OptionButton
			if opt.get_parent() is HBoxContainer and opt.autowrap_mode == TextServer.AUTOWRAP_OFF and opt.clip_text and opt.custom_minimum_size.x >= 200.0:
				found_se_opt = true
				var parent_row := opt.get_parent() as HBoxContainer
				se_opt_ok = (parent_row.size_flags_horizontal & Control.SIZE_EXPAND_FILL) != 0 and (parent_row.get_parent() as Control).size_flags_horizontal & Control.SIZE_EXPAND_FILL != 0

	_check(spin_2000_count == 8, "拡大率のSpinBox(始点/終点 x/y min/max 8個)の上限が2000.0 (actual=%d)" % spin_2000_count)
	_check(found_se_opt and se_opt_ok, "SEリストのOptionButtonが横並び・折り返しなし・親コンテナ横拡張設定になっている")

	editor.queue_free()
	await process_frame


func _test_enemy_feet_origin_and_anchors() -> void:
	var ui: Control = _BattleTestScene.instantiate() as Control
	root.add_child(ui)
	await process_frame
	await process_frame

	# ダミー enemy_field_area 上で _compute_all_enemy_positions を直接検証
	var field_size := Vector2(1256.0, 320.0)
	var db_pos: Array[Vector2] = [Vector2(400.0, 220.0), Vector2(600.0, 220.0)]
	var n_sizes: Array[Vector2] = [Vector2(108.0, 112.0), Vector2(140.0, 188.0)] # sprite高さ 64 と 140
	var slots: Array[int] = [0, 1]
	var positions: Array[Vector2] = ui.call("_compute_all_enemy_positions", 2, field_size, db_pos, n_sizes, slots)

	# 2体のスプライト足元Y（node.position.y + nsz.y - 28.0）がどちらも 220.0 に揃うこと
	var feet0_y: float = positions[0].y + n_sizes[0].y - 28.0
	var feet1_y: float = positions[1].y + n_sizes[1].y - 28.0
	var center0_x: float = positions[0].x + n_sizes[0].x * 0.5
	var center1_x: float = positions[1].x + n_sizes[1].x * 0.5
	_check(is_equal_approx(center0_x, 400.0) and is_equal_approx(center1_x, 600.0), "敵X座標が中央基準で一致 (%.1f, %.1f)" % [center0_x, center1_x])
	_check(is_equal_approx(feet0_y, 220.0) and is_equal_approx(feet1_y, 220.0), "高さの異なる敵2体の足元Yが同一座標220.0に揃う (%.1f, %.1f)" % [feet0_y, feet1_y])

	# アニメーション基準位置（頭上 / 中央 / 足元）が sprite_box の正確な上端 / 中央 / 下端を返すこと
	var dummy_node := Control.new()
	dummy_node.position = Vector2(300.0, 100.0)
	dummy_node.size = Vector2(120.0, 168.0)
	var dummy_sprite := Control.new()
	dummy_sprite.position = Vector2(10.0, 20.0)
	dummy_sprite.size = Vector2(100.0, 120.0)
	dummy_node.add_child(dummy_sprite)
	dummy_node.set_meta("sprite_box", dummy_sprite)
	ui.add_child(dummy_node)
	await process_frame

	var enemy_nodes: Dictionary = ui.get("_enemy_nodes")
	enemy_nodes[9999] = dummy_node

	var head_pt: Vector2 = ui.call("_resolve_battler_animation_anchor", 9999, AnimationPartData.ANIM_ANCHOR_HEAD)
	var center_pt: Vector2 = ui.call("_resolve_battler_animation_anchor", 9999, AnimationPartData.ANIM_ANCHOR_CENTER)
	var feet_pt: Vector2 = ui.call("_resolve_battler_animation_anchor", 9999, AnimationPartData.ANIM_ANCHOR_FEET)
	var srect := dummy_sprite.get_global_rect()
	_check(head_pt.is_equal_approx(Vector2(srect.position.x + srect.size.x * 0.5, srect.position.y)), "敵アニメ基準『頭上』が画像上端中央と一致")
	_check(center_pt.is_equal_approx(srect.position + srect.size * 0.5), "敵アニメ基準『中央』が画像中央と一致")
	_check(feet_pt.is_equal_approx(Vector2(srect.position.x + srect.size.x * 0.5, srect.end.y)), "敵アニメ基準『足元』が画像下端中央と一致")

	enemy_nodes.erase(9999)
	dummy_node.queue_free()
	ui.queue_free()
	await process_frame


func _test_troop_preview_defaults() -> void:
	var prev: Control = _EnemyTroopPreviewControl.new() as Control
	var troop := EnemyTroopData.new()
	prev.call("set_preview_data", troop, BattlerDatabase.new())
	root.add_child(prev)
	await process_frame
	var d0: Vector2 = _EnemyTroopPreviewControl.get_default_slot_position(0)
	var d5: Vector2 = _EnemyTroopPreviewControl.get_default_slot_position(5)
	_check(is_equal_approx(d0.y, 264.0) and is_equal_approx(d5.y, 136.0), "敵グループプレビュー既定座標が下段1〜5(264)/上段6〜10(136)の足元基準Yになっている (%.0f, %.0f)" % [d0.y, d5.y])
	prev.queue_free()
	await process_frame
