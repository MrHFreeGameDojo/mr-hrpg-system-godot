extends SceneTree

const _EnemyGraphicHelper := preload("res://core/scripts/common/enemy_graphic_helper.gd")
const _EnemyGraphicPickerDialog := preload("res://editor/scripts/enemy_graphic_picker_dialog.gd")

var _passed: int = 0
var _failed: int = 0


func _assert_true(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % label)
	else:
		_failed += 1
		printerr("[FAIL] %s" % label)


func _assert_eq_int(actual: int, expected: int, label: String) -> void:
	if actual == expected:
		_passed += 1
		print("[PASS] %s (actual=%d, expected=%d)" % [label, actual, expected])
	else:
		_failed += 1
		printerr("[FAIL] %s (actual=%d, expected=%d)" % [label, actual, expected])


func _initialize() -> void:
	print("=== 戦闘画面3層レイアウト & 味方ステータスウィンドウ 検証開始 ===")
	root.size = Vector2i(1280, 720)
	await _test_layout_and_actor_window()
	print("=== 結果: PASS=%d / FAIL=%d ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _make_ally(id: String, name: String, agi: int) -> BattlerData:
	var b := BattlerData.new()
	b.battler_id = id
	b.display_name = name
	b.is_ally = true
	b.max_hp = 999999999
	b.max_mp = 99999
	b.max_tp = 100
	b.attack = 50
	b.defense = 20
	b.agility = agi
	return b


func _make_enemy(id: String, name: String, agi: int) -> BattlerData:
	var b := BattlerData.new()
	b.battler_id = id
	b.display_name = name
	b.is_ally = false
	b.max_hp = 500
	b.attack = 20
	b.defense = 10
	b.agility = agi
	var pat := EnemyActionPattern.new()
	pat.action_kind = EnemyActionPattern.ENEMY_ACTION_ATTACK
	pat.priority = 10
	b.action_patterns = [pat]
	return b


func _test_layout_and_actor_window() -> void:
	var packed := load("res://core/scenes/battle/battle_test_scene.tscn") as PackedScene
	_assert_true(packed != null, "battle_test_scene.tscn を読み込める")
	if packed == null:
		return

	var ui := packed.instantiate()
	ui.auto_start_test_battle = false
	root.add_child(ui)
	await process_frame
	await process_frame

	var ctrl: Node = ui.get("controller")
	ctrl.battle_manager.auto_finish_presentation = true

	# 1. 味方4人・同種敵2体で開始（5人以下で1段、敵識別記号A/B確認）
	var party_4: Array[BattlerData] = [
		_make_ally("a1", "勇者", 50),
		_make_ally("a2", "魔法使い", 40),
		_make_ally("a3", "僧侶", 30),
		_make_ally("a4", "盗賊", 20),
	]
	var enemies_2: Array[BattlerData] = [
		_make_enemy("slime", "スライム", 15),
		_make_enemy("slime", "スライム", 12),
	]
	ctrl.start_encounter(party_4, enemies_2)
	await process_frame
	await process_frame

	var party_grid: GridContainer = ui.get("party_grid")
	_assert_eq_int(party_grid.columns, 5, "PartyGrid の列数が 5 列である")
	_assert_eq_int(party_grid.get_child_count(), 4, "味方4人時は4枠のみ生成（下段空枠なし）")
	_assert_true(party_grid.size.y <= 145.0, "味方5人以下時は1段高さに収まっている (h=%.1f)" % party_grid.size.y)

	# 味方ウィンドウの文字サイズ拡大確認（名前・HPラベル・数値が視認しやすいサイズ以上）
	if party_grid.get_child_count() > 0:
		var first_card: Node = party_grid.get_child(0)
		var found_large_title := false
		var found_large_val := false
		for lbl: Label in first_card.find_children("*", "Label", true, false):
			var fs := lbl.get_theme_font_size("font_size")
			if lbl.text == "HP" and fs >= 13:
				found_large_title = true
			if lbl.text == "999999999" and fs >= 8:
				found_large_val = true
		_assert_true(found_large_title, "味方ウィンドウのステータスラベル (HP) の文字サイズが拡大されている (>=13)")
		_assert_true(found_large_val, "味方ウィンドウの高桁数数値も適切に縮小・表示されている")

	# 敵識別記号 A, B の確認
	var enemy_field: Control = ui.get("enemy_field_area")
	var found_a := false
	var found_b := false
	for ch in enemy_field.get_children():
		for lbl in ch.find_children("*", "Label", true, false):
			var t := (lbl as Label).text
			if t.contains("スライム A"):
				found_a = true
			if t.contains("スライム B"):
				found_b = true
	_assert_true(found_a and found_b, "同種敵2体に識別記号 A, B が付与されている")

	# 行動順バーが横幅内に収まり見切れていないこと
	var turn_bar: PanelContainer = ui.get("turn_order_bar")
	var turn_hbox: HBoxContainer = ui.get("turn_order_hbox")
	_assert_true(turn_hbox.get_child_count() >= 1, "行動順バーにアイコンが生成されている")
	if turn_hbox.get_child_count() > 0:
		var last_icon: Control = turn_hbox.get_child(turn_hbox.get_child_count() - 1) as Control
		_assert_true(last_icon.position.x + last_icon.size.x <= turn_bar.size.x + 2.0, "行動順バーの末尾アイコンがバー幅内に収まっている")

	# ターゲットホバー連動強調の確認
	var alive_enemies: PackedInt32Array = ctrl.battle_manager.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)
	if not alive_enemies.is_empty():
		var eid := alive_enemies[0]
		ui.call("_on_battler_hover_entered", eid)
		await process_frame
		var t_nodes: Dictionary = ui.get("_turn_order_nodes")
		if t_nodes.has(eid):
			var tpanel: PanelContainer = t_nodes[eid]
			_assert_true(tpanel.scale.x > 1.05, "ターゲットホバー時に行動順バー上の該当アイコンが拡大強調される")
		ui.call("_on_battler_hover_exited", eid)

	# 2. 64bit高桁数テキストのフォント縮小確認
	var test_lbl := Label.new()
	test_lbl.text = "9223372036854775807"
	ui.call("_fit_label_font_to_width", test_lbl, 76.0, 15, 8)
	var fitted_sz := test_lbl.get_theme_font_size("font_size")
	_assert_true(fitted_sz < 15 and fitted_sz >= 8, "64bit整数文字列に対してフォントサイズが自動縮小される (size=%d)" % fitted_sz)
	test_lbl.queue_free()

	# 3. 状態異常ローテーション確認（アイコン設定DB＋状態異常DBの複数付与時にアイコンが切り替わること）
	var states: Array[BattlerState] = ctrl.battle_manager.get_all_battler_states()
	var hero_st: BattlerState = null
	for s in states:
		if s != null and s.get_team() == BattleManager.BATTLE_TEAM_PLAYER:
			hero_st = s
			break
	if hero_st != null:
		var icon_db := IconSetDatabase.new()
		var icon_set := IconSetData.new()
		icon_set.icon_set_id = 0
		icon_set.display_name = "標準"
		icon_set.image_path = "res://resources/rtp/standard/graphics/icon/MrH_IconSet001.png"
		icon_set.h_frames = 16
		icon_set.v_frames = 21
		icon_db.icon_sets = [icon_set]

		var st_a := StatusEffectData.new()
		st_a.status_id = "test_st_a"
		st_a.display_name = "毒テスト"
		st_a.is_debuff = true
		st_a.icon_set_id = 0
		st_a.icon_pattern_index = 2

		var st_b := StatusEffectData.new()
		st_b.status_id = "test_st_b"
		st_b.display_name = "強化テスト"
		st_b.is_debuff = false
		st_b.icon_set_id = 0
		st_b.icon_pattern_index = 18

		var sdb := StatusEffectDatabase.new()
		sdb.status_effects = [st_a, st_b]
		ctrl.battle_manager.icon_set_database = icon_db
		ctrl.battle_manager.status_effect_database = sdb

		hero_st.add_or_refresh_status_effect(st_a, 3, false)
		hero_st.add_or_refresh_status_effect(st_b, 3, false)
		ui.call("_refresh_all_ui")
		await process_frame
		var cards: Dictionary = ui.get("_battler_cards")
		var hcard: Dictionary = cards.get(hero_st.get_instance_id(), {})
		var badge: PanelContainer = hcard.get("status_badge", null)
		_assert_true(badge != null and badge.visible, "状態異常/バフ付与時に左下隅の状態バッジが表示される")
		var icon_rect: TextureRect = badge.get_meta("icon_rect") as TextureRect
		_assert_true(icon_rect != null and icon_rect.texture is AtlasTexture, "状態バッジに AtlasTexture が設定されている")
		var first_tex: Texture2D = icon_rect.texture
		ui.call("_advance_status_icon_rotations")
		var second_tex: Texture2D = icon_rect.texture
		_assert_true(first_tex != second_tex, "複数状態付与時にアイコン表示が切り替わる")

	# 4. 味方10人時（5列×2段）の確認
	var party_10: Array[BattlerData] = []
	for i in range(10):
		party_10.append(_make_ally("p%d" % i, "仲間%d" % (i + 1), 30 - i))
	ctrl.start_encounter(party_10, enemies_2)
	await process_frame
	await process_frame
	_assert_eq_int(party_grid.get_child_count(), 10, "味方10人時は10枠が5列×2段で生成される")
	_assert_true(party_grid.size.y >= 260.0, "味方10人時は2段高さになっている (h=%.1f)" % party_grid.size.y)

	# 5. 敵画像(charapic)・拡大率・枠なし一枚絵・色調整 (色相/彩度/明度/RGB) の戦闘画面反映検証
	var colored_enemy := _make_enemy("slime_red", "カラースライム", 60)
	var sample_paths := _EnemyGraphicHelper.list_enemy_graphic_paths("all")
	var has_charapic := false
	var has_charachip := false
	for sp: String in sample_paths:
		if sp.contains("/charapic/"):
			has_charapic = true
		if sp.contains("/charachip/"):
			has_charachip = true
	_assert_true(has_charapic and not has_charachip, "敵画像候補に charapic が含まれ charachip は除外されている")

	var sample_img := sample_paths[0] if not sample_paths.is_empty() else "res://icon.png"
	colored_enemy.enemy_graphic_path = sample_img
	colored_enemy.enemy_hue = 120.0
	colored_enemy.enemy_saturation = 40.0
	colored_enemy.enemy_brightness = 15.0
	colored_enemy.enemy_red = 50.0
	colored_enemy.enemy_green = -20.0
	colored_enemy.enemy_blue = 30.0
	colored_enemy.enemy_scale = 1.0
	var colored_enemies: Array[BattlerData] = [colored_enemy]
	ctrl.start_encounter(party_4, colored_enemies)
	await process_frame
	await process_frame

	var enemy_root_no_frame := false
	var size_1x := Vector2.ZERO
	var enemy_shader_ok := false
	if enemy_field.get_child_count() > 0:
		var eroot := enemy_field.get_child(0)
		enemy_root_no_frame = not (eroot is PanelContainer)
	_assert_true(enemy_root_no_frame, "敵表示ノードのルートに外枠用 PanelContainer が使われていない")

	for tr: TextureRect in enemy_field.find_children("*", "TextureRect", true, false):
		if tr.texture != null and tr.material is ShaderMaterial:
			size_1x = tr.size
			var smat := tr.material as ShaderMaterial
			if is_equal_approx(float(smat.get_shader_parameter("hue_deg")), 120.0) \
					and is_equal_approx(float(smat.get_shader_parameter("saturation")), 40.0) \
					and is_equal_approx(float(smat.get_shader_parameter("brightness")), 15.0) \
					and is_equal_approx(float(smat.get_shader_parameter("red_shift")), 50.0) \
					and is_equal_approx(float(smat.get_shader_parameter("green_shift")), -20.0) \
					and is_equal_approx(float(smat.get_shader_parameter("blue_shift")), 30.0):
				enemy_shader_ok = true
	_assert_true(enemy_shader_ok, "敵表示エリアの敵画像に色相・彩度・明度・R/G/Bシェーダーパラメータが反映される")

	colored_enemy.enemy_scale = 2.5
	ctrl.start_encounter(party_4, colored_enemies)
	await process_frame
	await process_frame
	var size_2_5x := Vector2.ZERO
	for tr: TextureRect in enemy_field.find_children("*", "TextureRect", true, false):
		if tr.texture != null and tr.material is ShaderMaterial:
			size_2_5x = tr.size
	_assert_true(size_2_5x.x > size_1x.x and size_2_5x.y > size_1x.y, "敵画像の拡大率 (2.5x) が戦闘画面の描画サイズに反映される (%.0fx%.0f -> %.0fx%.0f)" % [size_1x.x, size_1x.y, size_2_5x.x, size_2_5x.y])

	var turn_shader_ok := false
	for tr: TextureRect in turn_hbox.find_children("*", "TextureRect", true, false):
		if tr.texture != null and tr.material is ShaderMaterial:
			var smat := tr.material as ShaderMaterial
			if is_equal_approx(float(smat.get_shader_parameter("hue_deg")), 120.0):
				turn_shader_ok = true
	_assert_true(turn_shader_ok, "行動順バーの敵アイコンにも色調整シェーダーが反映される")

	# 6. EnemyGraphicPickerDialog の選択・拡大率・色調整連携検証
	var picker := _EnemyGraphicPickerDialog.new()
	root.add_child(picker)
	await process_frame
	var picked_result := {}
	picker.open_picker(sample_img, { "hue": 45.0, "red": 25.0, "scale": 2.5 }, true, "テスト", func(p: String, c: Dictionary) -> void:
		picked_result["path"] = p
		picked_result["colors"] = c
	)
	await process_frame
	_assert_true(picker._preview_texture_rect.material is ShaderMaterial, "選択ダイアログのプレビューに色調整シェーダーが適用されている")
	picker.call("_on_confirmed")
	await process_frame
	_assert_true(str(picked_result.get("path", "")) == sample_img, "選択ダイアログから敵画像パスが返される")
	_assert_true(is_equal_approx(float((picked_result.get("colors", {}) as Dictionary).get("hue", 0.0)), 45.0), "選択ダイアログから色相パラメータが返される")
	_assert_true(is_equal_approx(float((picked_result.get("colors", {}) as Dictionary).get("scale", 1.0)), 2.5), "選択ダイアログから拡大率パラメータが返される")
	picker.queue_free()

	ui.queue_free()
	await process_frame
