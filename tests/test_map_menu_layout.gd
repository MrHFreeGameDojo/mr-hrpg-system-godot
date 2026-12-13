extends SceneTree

var _passed: int = 0
var _failed: int = 0


func _assert_true(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % label)
	else:
		_failed += 1
		printerr("[FAIL] %s" % label)


func _initialize() -> void:
	print("=== MapMenuScene レイアウト＆改行表示 検証テスト開始 ===")
	root.size = Vector2i(1280, 720)
	var menu_scene := load("res://core/scenes/map/map_menu_scene.tscn") as PackedScene
	_assert_true(menu_scene != null, "map_menu_scene.tscn のロードに成功")
	if menu_scene == null:
		quit(1)
		return

	var menu: MapMenuScene = menu_scene.instantiate() as MapMenuScene
	root.add_child(menu)
	await process_frame

	var session := MapRuntimeSession.new()
	session.initialize_from_databases()

	var long_item := SkillData.new()
	long_item.skill_id = "__test_long_item"
	long_item.display_name = "とても長いアイテム名テスト_奇跡の超回復エリクサー改二_最大文字幅超過検証用アイテム"
	long_item.description = "とても長いアイテム説明文テスト_改行されずにレイアウトが崩れないか確認するための長文テキストです_スペースなし連続文字列_ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
	long_item.action_type = BattleAction.ACTION_TYPE_ITEM
	long_item.usable_on_map = true
	long_item.target_scope = SkillData.TARGET_SCOPE_SINGLE_ALLY
	session.skill_db.skills.append(long_item)
	session.inventory_items[long_item.skill_id] = 5

	var long_skill := SkillData.new()
	long_skill.skill_id = "__test_long_skill"
	long_skill.display_name = "とても長いスキル名テスト_究極奥義・蒼穹閃光連撃ヒーリングライト改"
	long_skill.description = "とても長いスキル説明文テスト_スペースなしの非常に長い文章が続いた場合でも必ず折り返して表示されることを確認するための説明文です_1234567890"
	long_skill.action_type = BattleAction.ACTION_TYPE_HEAL
	long_skill.usable_on_map = true
	long_skill.target_scope = SkillData.TARGET_SCOPE_SINGLE_ALLY
	long_skill.mp_cost = 10
	session.skill_db.skills.append(long_skill)

	var long_eq := EquipmentData.new()
	long_eq.equipment_id = "__test_long_equip"
	long_eq.display_name = "とても長い装備名テスト_伝説の聖騎士が愛用した破邪の双刃大剣エクセリオン改"
	long_eq.description = "とても長い装備説明文テスト_改行されずに装備するボタンが右へ押し出されて押せなくなる不具合を再現するための長文説明テキストです_0123456789"
	long_eq.required_ep = 1
	long_eq.equipable_slot_ids = PackedStringArray()
	session.equipment_db.equipments.append(long_eq)
	session.inventory_equipments[long_eq.equipment_id] = 2

	var joined := false
	for bt: BattlerData in session.battler_db.battlers:
		if bt != null and bt.is_ally:
			var jres := session.add_party_member(bt.battler_id, true)
			if bool(jres.get("ok", false)):
				joined = true
				break
	_assert_true(joined and not session.party.is_empty(), "テスト用味方メンバーの加入に成功")
	if session.party.is_empty():
		quit(1)
		return

	var m: BattlerState = session.party[0]
	var bdata: BattlerData = m.get_source_data()
	if bdata != null:
		var le := SkillLearnEntry.new()
		le.skill_id = long_skill.skill_id
		le.learn_level = 1
		var arr := bdata.learnable_skills.duplicate()
		arr.append(le)
		bdata.learnable_skills = arr
		session.refresh_member_skills(m, false)

	var slots := session.get_slot_list()
	_assert_true(not slots.is_empty(), "装備スロットが存在する")
	if not slots.is_empty():
		session.equip_from_inventory(0, slots[0].slot_id, long_eq.equipment_id)
		session.inventory_equipments[long_eq.equipment_id] = 2

	menu.open_menu(session, { "map_name": "長文テストマップ", "player_x": 0, "player_y": 0 })
	await process_frame

	# 1. アイテム画面
	menu._switch_section(MapMenuScene.Section.ITEM)
	menu._selected_item_id = long_item.skill_id
	menu._rebuild_section_content()
	await process_frame
	await process_frame
	_assert_section_fits(menu, "アイテム")
	var item_btn := _find_button_containing(menu._content_box, "とても長いアイテム名テスト")
	_assert_true(item_btn != null and item_btn.size.y > 40.0, "アイテム一覧の長文ボタンが改行されて高さが増えている")
	var item_title := _find_label_containing(menu._content_box, "とても長いアイテム名テスト")
	_assert_true(item_title != null and item_title.get_line_count() >= 2, "アイテム詳細タイトルが改行されている")
	var item_desc := _find_label_containing(menu._content_box, "とても長いアイテム説明文テスト")
	_assert_true(item_desc != null and item_desc.get_line_count() >= 2, "アイテム詳細説明文が改行されている")

	# 2. スキル画面
	menu._switch_section(MapMenuScene.Section.SKILL)
	await process_frame
	var sk_btn := _find_button_containing(menu._content_box, "とても長いスキル名テスト")
	_assert_true(sk_btn != null and sk_btn.size.y > 40.0, "スキル一覧の長文ボタンが改行されて高さが増えている")
	if sk_btn != null:
		sk_btn.pressed.emit()
	await process_frame
	await process_frame
	_assert_section_fits(menu, "スキル")
	var sk_title := _find_label_containing(menu._content_box, "とても長いスキル名テスト")
	_assert_true(sk_title != null and sk_title.get_line_count() >= 2, "スキル詳細タイトルが改行されている")
	var sk_desc := _find_label_containing(menu._content_box, "とても長いスキル説明文テスト")
	_assert_true(sk_desc != null and sk_desc.get_line_count() >= 2, "スキル詳細説明文が改行されている")

	# 3. 装備画面（「装備する」ボタンが画面内に収まり実際に押せること）
	menu._switch_section(MapMenuScene.Section.EQUIP)
	await process_frame
	await process_frame
	_assert_section_fits(menu, "装備")
	var slot_btn := _find_button_containing(menu._content_box, "とても長い装備名テスト")
	_assert_true(slot_btn != null and slot_btn.size.y > 40.0, "装備スロットの長文ボタンが改行されて高さが増えている")
	var eq_name_lbl := _find_label_containing(menu._content_box, "とても長い装備名テスト")
	_assert_true(eq_name_lbl != null and eq_name_lbl.get_line_count() >= 2, "所持装備の装備名ラベルが改行されている")
	var eq_desc_lbl := _find_label_containing(menu._content_box, "とても長い装備説明文テスト")
	_assert_true(eq_desc_lbl != null and eq_desc_lbl.get_line_count() >= 2, "所持装備の説明文ラベルが改行されている")

	var equip_btns: Array = []
	_collect_buttons_by_text(menu._content_box, "装備する", equip_btns)
	_assert_true(not equip_btns.is_empty(), "装備するボタンが存在する")
	var sc_ctrl: Control = menu._content_box.get_parent() as Control
	var sc_rect: Rect2 = sc_ctrl.get_global_rect()
	for eb: Button in equip_btns:
		var er: Rect2 = eb.get_global_rect()
		_assert_true(
			er.position.x >= sc_rect.position.x and er.end.x <= sc_rect.end.x + 1.0 and er.end.x <= 1280.0,
			"「装備する」ボタンが画面・パネル内に収まっている (rect=%s, limit=%.1f)" % [str(er), sc_rect.end.x]
		)

	# 実際に先頭の有効な「装備する」ボタンを押して装備変更できることも検証
	var pressed_ok := false
	for eb: Button in equip_btns:
		if not eb.disabled:
			eb.pressed.emit()
			pressed_ok = true
			break
	await process_frame
	_assert_true(pressed_ok, "「装備する」ボタンを押下して装備変更処理を実行できる")

	# 4. ステータス / パーティ / セーブ画面もはみ出しなし
	for sec_info in [
		{ "sec": MapMenuScene.Section.PARTY, "name": "パーティ" },
		{ "sec": MapMenuScene.Section.STATUS, "name": "ステータス" },
		{ "sec": MapMenuScene.Section.SAVE, "name": "セーブ" },
	]:
		menu._switch_section(sec_info["sec"])
		await process_frame
		await process_frame
		_assert_section_fits(menu, str(sec_info["name"]))

	print("=== 結果: PASS=%d / FAIL=%d ===" % [_passed, _failed])
	menu.queue_free()
	quit(0 if _failed == 0 else 1)


func _assert_section_fits(menu: MapMenuScene, label: String) -> void:
	var sc: Control = menu._content_box.get_parent() as Control
	var sc_rect: Rect2 = sc.get_global_rect()
	_assert_true(sc_rect.end.x <= 1280.0 + 1.0, "%s: ScrollContainer がウィンドウ幅(1280)内に収まっている (end_x=%.1f)" % [label, sc_rect.end.x])
	var over_count := _count_overflow_nodes(menu._content_box, sc_rect)
	_assert_true(over_count == 0, "%s: コンテンツ内に横はみ出しノードがない (overflow=%d)" % [label, over_count])


func _count_overflow_nodes(node: Node, limit_rect: Rect2) -> int:
	var cnt := 0
	if node is Control:
		var c := node as Control
		if not c.is_visible_in_tree():
			return 0
		if c.get_global_rect().end.x > limit_rect.end.x + 1.0:
			cnt += 1
	for ch in node.get_children():
		cnt += _count_overflow_nodes(ch, limit_rect)
	return cnt


func _find_button_containing(node: Node, needle: String) -> Button:
	if node is Button and needle in (node as Button).text:
		return node as Button
	for ch in node.get_children():
		var r := _find_button_containing(ch, needle)
		if r != null:
			return r
	return null


func _find_label_containing(node: Node, needle: String) -> Label:
	if node is Label and needle in (node as Label).text:
		return node as Label
	for ch in node.get_children():
		var r := _find_label_containing(ch, needle)
		if r != null:
			return r
	return null


func _collect_buttons_by_text(node: Node, exact_text: String, out: Array) -> void:
	if node is Button and (node as Button).text == exact_text:
		out.append(node)
	for ch in node.get_children():
		_collect_buttons_by_text(ch, exact_text, out)
