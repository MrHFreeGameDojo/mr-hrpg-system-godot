extends SceneTree

## 敵グループのデフォルト位置・自動整列（上段6〜10 / 下段1〜5）および
## Y座標（足元基準）に応じた描画順（z_index / child index）の検証テスト。

const _EnemyTroopPreviewControl := preload("res://editor/scripts/enemy_troop_preview_control.gd")

var _passed: int = 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run_all")


func _assert_true(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failures.append(msg)
		push_error("[FAIL] " + msg)


func _assert_eq(actual: Variant, expected: Variant, msg: String) -> void:
	if actual == expected:
		_passed += 1
	else:
		_failures.append("%s (expected=%s actual=%s)" % [msg, str(expected), str(actual)])
		push_error("[FAIL] %s (expected=%s actual=%s)" % [msg, str(expected), str(actual)])


func _run_all() -> void:
	# 1. デフォルト座標（上段6〜10: y=136 / 下段1〜5: y=264）
	for i in range(5):
		var pf: Vector2 = _EnemyTroopPreviewControl.get_default_slot_position(i)
		var pb: Vector2 = _EnemyTroopPreviewControl.get_default_slot_position(i + 5)
		_assert_eq(pf.y, 264.0, "デフォルト座標: スロット%dは下段(y=264)" % (i + 1))
		_assert_eq(pb.y, 136.0, "デフォルト座標: スロット%dは上段(y=136)" % (i + 6))
		_assert_eq(pf.x, pb.x, "デフォルト座標: 列%dのX座標が一致する" % (i + 1))

	# 2. エディタプレビュー描画順ソート（Y昇順 → 同値時はスロット番号昇順）
	var draw_entries: Array[Dictionary] = [
		{ "slot_index": 2, "logical_pos": Vector2(400.0, 264.0) },
		{ "slot_index": 5, "logical_pos": Vector2(400.0, 136.0) },
		{ "slot_index": 0, "logical_pos": Vector2(400.0, 264.0) },
		{ "slot_index": 9, "logical_pos": Vector2(400.0, 136.0) },
		{ "slot_index": 4, "logical_pos": Vector2(400.0, 300.0) },
	]
	_EnemyTroopPreviewControl.sort_slot_draw_entries(draw_entries)
	var order: Array[int] = []
	for e: Dictionary in draw_entries:
		order.append(int(e["slot_index"]))
	_assert_eq(order, [5, 9, 0, 2, 4], "プレビュー描画順が Y昇順 → 同Y時はスロット番号昇順になっている")

	# 3. 戦闘画面 _compute_all_enemy_positions()（10体自動整列: 6〜10が上段、1〜5が下段）
	var ui_ps := load("res://core/scenes/battle/battle_test_scene.tscn") as PackedScene
	var ui: Control = ui_ps.instantiate() as Control
	root.add_child(ui)
	await process_frame

	var field_size := Vector2(1256.0, 320.0)
	var empty_db_pos: Array[Vector2] = []
	var n_sizes: Array[Vector2] = []
	var slot_ids: Array[int] = []
	for i in range(10):
		empty_db_pos.append(Vector2.ZERO)
		n_sizes.append(Vector2(108.0, 112.0))
		slot_ids.append(i)

	var pos10: Array[Vector2] = ui.call("_compute_all_enemy_positions", 10, field_size, empty_db_pos, n_sizes, slot_ids)
	_assert_true(pos10[5].y < pos10[0].y, "10体自動整列: スロット6(上段)がスロット1(下段)より上にある (%.1f < %.1f)" % [pos10[5].y, pos10[0].y])
	_assert_true(pos10[9].y < pos10[4].y, "10体自動整列: スロット10(上段)がスロット5(下段)より上にある (%.1f < %.1f)" % [pos10[9].y, pos10[4].y])
	_assert_true(pos10[0].x < pos10[4].x and pos10[5].x < pos10[9].x, "10体自動整列: 同段内はスロット番号順に左から右へ並ぶ")

	# 4. 飛び番（敵1, 2, 6, 7）自動整列でも 6,7 が上段、1,2 が下段になること
	var sparse_db: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
	var sparse_sizes: Array[Vector2] = [Vector2(108.0, 112.0), Vector2(108.0, 112.0), Vector2(108.0, 112.0), Vector2(108.0, 112.0)]
	var sparse_slots: Array[int] = [0, 1, 5, 6]
	var sparse_pos: Array[Vector2] = ui.call("_compute_all_enemy_positions", 4, field_size, sparse_db, sparse_sizes, sparse_slots)
	_assert_true(sparse_pos[2].y < sparse_pos[0].y and sparse_pos[3].y < sparse_pos[1].y, "飛び番自動整列: スロット6,7が上段、1,2が下段に配置される")

	# 5. 手動設定された既存座標は上書きされずそのまま保持されること
	var custom_db: Array[Vector2] = []
	for i in range(10):
		custom_db.append(Vector2.ZERO)
	custom_db[0] = Vector2(300.0, 110.0) # スロット1を手動で上側へ
	custom_db[5] = Vector2(300.0, 290.0) # スロット6を手動で下側へ
	var custom_sizes: Array[Vector2] = [Vector2(108.0, 112.0), Vector2(108.0, 112.0)]
	var custom_slots: Array[int] = [0, 5]
	var custom_pos: Array[Vector2] = ui.call("_compute_all_enemy_positions", 2, field_size, custom_db, custom_sizes, custom_slots)
	_assert_true(custom_pos[0].y < custom_pos[1].y, "手動座標保持: カスタム座標が自動整列ルールで上書きされない")

	# 6. 戦闘画面 _apply_enemy_draw_order（Y座標が大きいほど手前 / 同Y時はスロット番号が大きい方が手前）
	var area: Control = ui.enemy_field_area
	for ch in area.get_children():
		area.remove_child(ch)
		ch.queue_free()

	var n_a := Control.new() # slot 0, feet_y=260
	var n_b := Control.new() # slot 5, feet_y=140
	var n_c := Control.new() # slot 3, feet_y=260 (slot 0 より手前)
	area.add_child(n_a)
	area.add_child(n_b)
	area.add_child(n_c)

	var draw_items: Array[Dictionary] = [
		{ "node": n_a, "feet_y": 260.0, "slot_index": 0 },
		{ "node": n_b, "feet_y": 140.0, "slot_index": 5 },
		{ "node": n_c, "feet_y": 260.0, "slot_index": 3 },
	]
	ui.call("_apply_enemy_draw_order", draw_items)
	_assert_eq(n_b.z_index, 0, "奥(y=140)の敵の z_index が最小(0)")
	_assert_eq(n_a.z_index, 1, "同Y(y=260)でスロット番号小(0)の敵の z_index が 1")
	_assert_eq(n_c.z_index, 2, "同Y(y=260)でスロット番号大(3)の敵の z_index が最大(2)")
	_assert_true(n_b.get_index() < n_a.get_index() and n_a.get_index() < n_c.get_index(), "enemy_field_area の子順序も奥→手前に揃う")
	_assert_true(n_c.z_index < 50, "敵の z_index がエフェクト(50)・ポップアップ(80)より背面を維持する")

	ui.queue_free()
	await process_frame

	# 7. エディタ配置プレビューにバトラーの色相・彩度・明度・R/G/Bシェーダーが反映されること
	var bdb := BattlerDatabase.new()
	var sample_tex_path := ""
	var enemy_paths := EnemyGraphicHelper.list_enemy_graphic_paths("all")
	if not enemy_paths.is_empty():
		sample_tex_path = enemy_paths[0]
	var tinted_b := BattlerData.new()
	tinted_b.battler_id = "e_tinted"
	tinted_b.display_name = "色調テスト敵"
	tinted_b.enemy_graphic_path = sample_tex_path
	tinted_b.enemy_hue = 120.0
	tinted_b.enemy_saturation = -40.0
	tinted_b.enemy_brightness = 25.0
	tinted_b.enemy_red = 30.0
	tinted_b.enemy_green = -20.0
	tinted_b.enemy_blue = 50.0

	var plain_b := BattlerData.new()
	plain_b.battler_id = "e_plain"
	plain_b.display_name = "通常色敵"
	plain_b.enemy_graphic_path = sample_tex_path

	var bs: Array[BattlerData] = [tinted_b, plain_b]
	bdb.battlers = bs

	var tr := EnemyTroopData.new()
	tr.enemy_ids = PackedStringArray(["e_tinted", "e_plain"])
	tr.set_enemy_position(0, 300.0, 260.0)
	tr.set_enemy_position(1, 300.0, 140.0)

	var prev := _EnemyTroopPreviewControl.new()
	prev.size = Vector2(640.0, 220.0)
	root.add_child(prev)
	prev.set_preview_data(tr, bdb)
	await process_frame

	var tr0 := prev.get_slot_texture_rect(0)
	var tr1 := prev.get_slot_texture_rect(1)
	_assert_true(tr0 != null and tr1 != null, "プレビュースロットの TextureRect が取得できる")
	if not sample_tex_path.is_empty():
		_assert_true(tr0.material is ShaderMaterial, "色調変更済みバトラーに ShaderMaterial が適用されている")
		if tr0.material is ShaderMaterial:
			var sm := tr0.material as ShaderMaterial
			_assert_eq(float(sm.get_shader_parameter("hue_deg")), 120.0, "プレビュー hue_deg が反映される")
			_assert_eq(float(sm.get_shader_parameter("saturation")), -40.0, "プレビュー saturation が反映される")
			_assert_eq(float(sm.get_shader_parameter("brightness")), 25.0, "プレビュー brightness が反映される")
			_assert_eq(float(sm.get_shader_parameter("red_shift")), 30.0, "プレビュー red_shift が反映される")
			_assert_eq(float(sm.get_shader_parameter("green_shift")), -20.0, "プレビュー green_shift が反映される")
			_assert_eq(float(sm.get_shader_parameter("blue_shift")), 50.0, "プレビュー blue_shift が反映される")
		_assert_true(tr1.material == null, "デフォルト色調バトラーは material == null")
	_assert_true(tr0.get_parent().z_index > tr1.get_parent().z_index, "プレビュー実ノードの z_index も Y座標が大きいスロット0が手前になっている")

	prev.queue_free()
	await process_frame

	print("=== test_enemy_troop_order_and_z RESULT: passed=%d failed=%d ===" % [_passed, _failures.size()])
	quit(0 if _failures.is_empty() else 1)
