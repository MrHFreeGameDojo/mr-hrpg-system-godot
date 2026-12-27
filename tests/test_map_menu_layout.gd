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


func _assert_eq_int(actual: int, expected: int, label: String) -> void:
	if actual == expected:
		_passed += 1
		print("[PASS] %s (actual=%d, expected=%d)" % [label, actual, expected])
	else:
		_failed += 1
		printerr("[FAIL] %s (actual=%d, expected=%d)" % [label, actual, expected])


func _assert_eq_str(actual: String, expected: String, label: String) -> void:
	if actual == expected:
		_passed += 1
		print("[PASS] %s (actual='%s', expected='%s')" % [label, actual, expected])
	else:
		_failed += 1
		printerr("[FAIL] %s (actual='%s', expected='%s')" % [label, actual, expected])


func _initialize() -> void:
	print("=== MapMenuScene アイテム・スキル新UI＆レイアウト統合テスト開始 ===")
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
	session.initialize_from_databases(false)

	# アイコン設定DBをテスト用に確実に準備
	var icon_db := IconSetDatabase.new()
	var iset := IconSetData.new()
	iset.icon_set_id = 0
	iset.image_path = "res://resources/rtp/standard/graphics/icon/MrH_IconSet001.png"
	iset.h_frames = 16
	iset.v_frames = 21
	icon_db.icon_sets = [iset]
	session.icon_set_db = icon_db

	# 1ページに収まる少量アイテム（長文アイテム + 短名アイテム + 戦闘専用アイテム）
	var long_item := SkillData.new()
	long_item.skill_id = "00_test_long_item"
	long_item.display_name = "とても長いアイテム名テスト_奇跡の超回復エリクサー改二_最大文字幅超過検証用アイテム"
	long_item.description = "とても長いアイテム説明文テスト_改行されずにレイアウトが崩れないか確認するための長文テキストです_スペースなし連続文字列_ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
	long_item.action_type = BattleAction.ACTION_TYPE_ITEM
	long_item.usable_on_map = true
	long_item.target_scope = SkillData.TARGET_SCOPE_SINGLE_ALLY
	long_item.base_power = 50
	long_item.icon_set_id = 0
	long_item.icon_pattern_index = 1
	session.skill_db.skills.append(long_item)
	session.inventory_items[long_item.skill_id] = 2

	var short_item := SkillData.new()
	short_item.skill_id = "01_test_short_item"
	short_item.display_name = "薬草"
	short_item.description = "短い薬草の説明文です。"
	short_item.action_type = BattleAction.ACTION_TYPE_ITEM
	short_item.usable_on_map = true
	short_item.target_scope = SkillData.TARGET_SCOPE_SINGLE_ALLY
	short_item.base_power = 30
	short_item.icon_set_id = -1
	session.skill_db.skills.append(short_item)
	session.inventory_items[short_item.skill_id] = 1

	var battle_only_item := SkillData.new()
	battle_only_item.skill_id = "02_test_battle_item"
	battle_only_item.display_name = "爆弾"
	battle_only_item.description = "戦闘専用の爆弾です。"
	battle_only_item.action_type = BattleAction.ACTION_TYPE_ITEM
	battle_only_item.usable_on_map = false
	battle_only_item.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	battle_only_item.icon_set_id = 0
	battle_only_item.icon_pattern_index = 999 # 範囲外
	session.skill_db.skills.append(battle_only_item)
	session.inventory_items[battle_only_item.skill_id] = 3

	var long_skill := SkillData.new()
	long_skill.skill_id = "sk_00_long"
	long_skill.display_name = "とても長いスキル名テスト_究極奥義・蒼穹閃光連撃ヒーリングライト改"
	long_skill.description = "とても長いスキル説明文テスト_スペースなしの非常に長い文章が続いた場合でも必ず折り返して表示されることを確認するための説明文です_1234567890"
	long_skill.action_type = BattleAction.ACTION_TYPE_HEAL
	long_skill.usable_on_map = true
	long_skill.target_scope = SkillData.TARGET_SCOPE_SINGLE_ALLY
	long_skill.base_power = 40
	long_skill.mp_cost = 10
	long_skill.icon_set_id = 0
	long_skill.icon_pattern_index = 2
	session.skill_db.skills.append(long_skill)

	var passive_skill := SkillData.new()
	passive_skill.skill_id = "sk_01_passive"
	passive_skill.display_name = "体力強化"
	passive_skill.description = "パッシブスキルの説明文です。"
	passive_skill.action_type = BattleAction.ACTION_TYPE_PASSIVE
	passive_skill.usable_on_map = false
	passive_skill.icon_set_id = -1
	session.skill_db.skills.append(passive_skill)

	var long_eq := EquipmentData.new()
	long_eq.equipment_id = "__test_long_equip"
	long_eq.display_name = "とても長い装備名テスト_伝説の聖騎士が愛用した破邪の双刃大剣エクセリオン改"
	long_eq.description = "とても長い装備説明文テスト_下部説明欄の幅を超過した場合でもはみ出さずに自動的に折り返されて複数行で表示されることを確認するための非常に長い説明文テキストです_ABCDEFGHIJKLMNOPQRSTUVWXYZ_0123456789_0123456789"
	long_eq.required_ep = 1
	long_eq.icon_set_id = 0
	long_eq.icon_pattern_index = 3
	long_eq.equipable_slot_ids = PackedStringArray()
	session.equipment_db.equipments.append(long_eq)
	session.inventory_equipments[long_eq.equipment_id] = 2

	var short_eq := EquipmentData.new()
	short_eq.equipment_id = "__test_short_equip"
	short_eq.display_name = "木の棒"
	short_eq.description = "短い木の棒の説明文です。"
	short_eq.required_ep = 1
	short_eq.icon_set_id = -1
	short_eq.equipable_slot_ids = PackedStringArray()
	session.equipment_db.equipments.append(short_eq)
	session.inventory_equipments[short_eq.equipment_id] = 1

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
	m.change_hp_by_event(-80, false)
	var bdata: BattlerData = m.get_source_data()
	var extra_skills: Array[SkillData] = [long_skill, passive_skill]
	for idx in range(10):
		var sk_extra := SkillData.new()
		sk_extra.skill_id = "sk_extra_%02d" % idx
		sk_extra.display_name = "回復技%d" % (idx + 1)
		sk_extra.description = "回復技%dの説明文です。" % (idx + 1)
		sk_extra.action_type = BattleAction.ACTION_TYPE_HEAL
		sk_extra.usable_on_map = true
		sk_extra.target_scope = SkillData.TARGET_SCOPE_SINGLE_ALLY
		sk_extra.base_power = 20
		sk_extra.mp_cost = 5
		sk_extra.icon_set_id = 0
		sk_extra.icon_pattern_index = 16 + idx
		session.skill_db.skills.append(sk_extra)
		extra_skills.append(sk_extra)

	if bdata != null:
		var arr := bdata.learnable_skills.duplicate()
		for sk_add in extra_skills:
			var le := SkillLearnEntry.new()
			le.skill_id = sk_add.skill_id
			le.learn_level = 1
			arr.append(le)
		bdata.learnable_skills = arr
		session.refresh_member_skills(m, false)

	var slots := session.get_slot_list()
	_assert_true(not slots.is_empty(), "装備スロットが存在する")
	if not slots.is_empty():
		session.equip_from_inventory(0, slots[0].slot_id, long_eq.equipment_id)
		session.inventory_equipments[long_eq.equipment_id] = 2
		if slots.size() > 1:
			m.unequip_slot(slots[1].slot_id)

	menu.open_menu(session, { "map_name": "長文＆新UIテストマップ", "player_x": 0, "player_y": 0 })
	await process_frame
	_assert_true(menu.get_viewport().gui_get_focus_owner() == menu._cmd_buttons[MapMenuScene.Section.PARTY], "メニュー開始直後に左サイドバー先頭コマンドへ自動フォーカスが当たる")

	# =========================================================================
	# 1. アイテム画面（1ページ収容時・1カラム・アイコン・X軸縮小・2段階操作・対象選択遷移）
	# =========================================================================
	menu._switch_section(MapMenuScene.Section.ITEM)
	await process_frame
	await process_frame
	_assert_section_fits(menu, "アイテム一覧")

	var item_view = menu._active_list_view
	_assert_true(item_view != null, "アイテム一覧の共通 PagedSkillItemListView が生成されている")
	_assert_eq_int(item_view.grid.columns, 2, "アイテム一覧が横2列である")
	_assert_eq_int(item_view.rows_per_page, 5, "アイテム一覧が縦5行である")
	_assert_eq_int(item_view.slot_buttons.size(), 10, "アイテム1ページあたりスロット数が10 (2x5) である")
	_assert_eq_int(menu._content_scroll.vertical_scroll_mode, ScrollContainer.SCROLL_MODE_DISABLED, "アイテム一覧ではスクロールバーが禁止されている")
	_assert_true(item_view.get_global_rect().end.y <= menu._content_scroll.get_global_rect().end.y + 1.0, "アイテム一覧が1画面の高さ内に収まっている")
	_assert_eq_str(item_view.page_label.text, "1 / 1", "1ページ収容時は 1 / 1 が表示される")
	_assert_true(item_view.prev_btn.disabled and item_view.next_btn.disabled, "1ページ収容時は「前へ」「次へ」ともに無効化されている")
	_assert_eq_str(item_view.desc_label.text, "", "初期未選択時は説明文が空白である")

	var s0: Button = item_view.slot_buttons[0]
	var s1: Button = item_view.slot_buttons[1]
	var s2: Button = item_view.slot_buttons[2]
	var s0_icon := s0.get_meta("icon_rect") as TextureRect
	var s1_icon := s1.get_meta("icon_rect") as TextureRect
	var s2_icon := s2.get_meta("icon_rect") as TextureRect
	var s0_txt := s0.get_meta("text_ctrl") as Control
	var s1_txt := s1.get_meta("text_ctrl") as Control

	_assert_true(s0.size.y <= 48.0, "アイテム長文スロットが改行せず1行高さのまま維持されている (h=%.1f)" % s0.size.y)
	_assert_true(s0_icon.size == Vector2(36, 36), "アイテムアイコン表示サイズが 36x36 (150%) である")
	_assert_eq_int(s0_icon.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST, "アイテムアイコンフィルタが NEAREST")
	_assert_true(s0_icon.texture is AtlasTexture, "有効アイコン設定で AtlasTexture が表示される")
	_assert_true(s1_icon.texture == null, "アイコン未設定時は空白フォールバック")
	_assert_true(s2_icon.texture == null, "アイコン範囲外時は空白フォールバック")
	_assert_true(int(s0_txt.get("font_size")) == int(s1_txt.get("font_size")), "長名と短名でフォント縦サイズが同一")
	_assert_true(float(s0_txt.get("last_x_scale")) < 1.0, "長名アイテムはXスケールのみ縮小 (x=%.3f)" % float(s0_txt.get("last_x_scale")))
	_assert_true(is_equal_approx(float(s1_txt.get("last_x_scale")), 1.0), "短名アイテムはXスケール=1.0")

	# 1回目「実マウスクリック（1回かつ一瞬）」: 選択＆説明文表示のみ（フォーカス先行取得で決定が暴発しないこと）
	await _simulate_mouse_click(s1)
	_assert_eq_int(item_view.get_cursor_slot(), 1, "実クリック(一瞬)1回目でスロット1へカーソル移動")
	_assert_eq_str(item_view.desc_label.text, "短い薬草の説明文です。", "実クリック1回目で説明文がスロット1へ更新される")
	_assert_true(not menu._item_target_mode, "実クリック1回目ではカーソル合わせのみで決定・対象選択へ進まない")

	# 非選択中の別項目(s0)へ実クリック（一瞬） -> カーソル移動のみで決定しない
	await _simulate_mouse_click(s0)
	_assert_eq_int(item_view.get_cursor_slot(), 0, "別項目への実クリック(一瞬)でカーソルがスロット0に移動")
	_assert_true("とても長いアイテム説明文テスト" in item_view.desc_label.text, "アイテム1回目クリックで説明文が更新される")
	_assert_true(not menu._item_target_mode, "アイテム1回目クリックではまだ対象選択へ進まない")

	# 戦闘専用アイテムは1回目で説明確認できるが、2回目決定でも対象選択へ進まない
	s2.pressed.emit()
	await process_frame
	_assert_eq_str(item_view.desc_label.text, "戦闘専用の爆弾です。", "戦闘専用アイテムも1回目クリックで説明文表示できる")
	s2.pressed.emit()
	await process_frame
	_assert_true(not menu._item_target_mode, "戦闘専用アイテムは2回目決定で対象選択へ進まない")

	# 再度スロット0を実クリック1回目選択 -> 実クリック2回目決定で対象選択画面へ遷移
	await _simulate_mouse_click(s0)
	_assert_true(not menu._item_target_mode, "再選択1回目実クリックではまだ決定しない")
	await _simulate_mouse_click(s0)
	await process_frame
	_assert_true(menu._item_target_mode, "同じアイテムの2回目実クリックで対象選択画面へ遷移する")
	_assert_section_fits(menu, "アイテム対象選択")
	var item_title := _find_label_containing(menu._content_box, "とても長いアイテム名テスト")
	_assert_true(item_title != null and item_title.get_line_count() >= 2, "対象選択画面のアイテムタイトルが改行されている")
	var item_desc := _find_label_containing(menu._content_box, "とても長いアイテム説明文テスト")
	_assert_true(item_desc != null and item_desc.get_line_count() >= 2, "対象選択画面のアイテム説明文が改行されている")

	# 対象選択画面へ遷移した直後に先頭対象へ自動フォーカスされ、決定操作で使用できること
	var hp_before := m.get_current_hp()
	var tgt_btn := _find_button_containing(menu._content_box, m.get_display_name())
	_assert_true(tgt_btn != null, "対象選択ボタンが表示されている")
	_assert_eq_int(menu._active_target_list.get_cursor_index(), 0, "アイテム対象選択画面の初期状態で先頭対象0にカーソルが合う")
	_assert_true(menu.get_viewport().gui_get_focus_owner() == tgt_btn, "アイテム対象選択画面へ遷移直後に先頭対象ボタンへ自動フォーカスされる")
	if tgt_btn != null:
		await _simulate_mouse_click(tgt_btn)
		await process_frame
	_assert_true(m.get_current_hp() > hp_before, "初期フォーカス済み対象を決定クリックしてアイテムを使用しHPが回復する")
	_assert_eq_int(session.get_item_count(long_item.skill_id), 1, "アイテム使用で所持数が2->1に減少する")
	_assert_true(menu._item_target_mode, "在庫が残っている間は連続使用のため対象選択に留まる")
	_assert_eq_int(menu._active_target_list.get_cursor_index(), 0, "連続使用後も先頭対象0にカーソルとフォーカスが維持される")

	# 対象選択画面で「一覧に戻る」にフォーカスしてキー決定 -> 使用されず一覧画面へ戻る（メニューは閉じない）
	var back_to_list_btn := _find_button_containing(menu._content_box, "一覧に戻る")
	_assert_true(back_to_list_btn != null, "対象選択画面に「← 一覧に戻る」ボタンがある")
	if back_to_list_btn != null:
		var count_before_back := session.get_item_count(long_item.skill_id)
		back_to_list_btn.grab_focus()
		await process_frame
		await _simulate_action_press("ui_accept")
		await process_frame
		_assert_eq_int(session.get_item_count(long_item.skill_id), count_before_back, "「一覧に戻る」キー決定時はアイテムが誤使用されない")
	_assert_true(menu.visible and not menu._item_target_mode, "「一覧に戻る」キー決定でメニューを閉じずにアイテム一覧に戻る")

	# アイテムを複数ページ（15個）に増やしてページング検証
	for i in range(12):
		var extra_it := SkillData.new()
		extra_it.skill_id = "10_extra_%02d" % i
		extra_it.display_name = "追加薬%d" % (i + 1)
		extra_it.description = "追加薬%dの説明" % (i + 1)
		extra_it.action_type = BattleAction.ACTION_TYPE_ITEM
		extra_it.usable_on_map = true
		extra_it.target_scope = SkillData.TARGET_SCOPE_SINGLE_ALLY
		extra_it.base_power = 10
		session.skill_db.skills.append(extra_it)
		session.inventory_items[extra_it.skill_id] = 2

	menu._switch_section(MapMenuScene.Section.ITEM)
	await process_frame
	await process_frame
	var paged_item_view = menu._active_list_view
	_assert_eq_int(paged_item_view.rows_per_page, 5, "アイテム一覧の縦行数が5行である")
	_assert_eq_int(paged_item_view.slot_buttons.size(), 10, "アイテム一覧の1ページスロット数が10 (2x5) である")
	_assert_eq_int(paged_item_view.get_total_pages(), 2, "15件のアイテムで2ページ構成(10+5)になる")
	_assert_true(paged_item_view.prev_btn.disabled and not paged_item_view.next_btn.disabled, "1ページ目では「前へ」無効・「次へ」有効")
	while not paged_item_view.next_btn.disabled:
		paged_item_view.next_btn.pressed.emit()
		await process_frame
	_assert_true(not paged_item_view.prev_btn.disabled and paged_item_view.next_btn.disabled, "最終ページでは「前へ」有効・「次へ」無効")

	# キーボード／ゲームパッドフォーカス移動で1段階目選択 → 決定で2段階目確定
	var focus_slot := paged_item_view.slot_buttons[0] as Button
	focus_slot.grab_focus()
	await process_frame
	_assert_eq_int(paged_item_view.get_cursor_slot(), 0, "フォーカス移動で1段階目選択が完了する")
	focus_slot.pressed.emit()
	await process_frame
	await process_frame
	_assert_true(menu._item_target_mode, "フォーカス済みスロットでの決定で対象選択へ進む")

	# =========================================================================
	# 2. スキル画面（1カラム・ページング・X軸縮小・2段階決定・キャンセル戻り）
	# =========================================================================
	menu._switch_section(MapMenuScene.Section.SKILL)
	await process_frame
	await process_frame
	_assert_section_fits(menu, "スキル一覧")

	var sk_view = menu._active_list_view
	_assert_true(sk_view != null, "スキル一覧の共通 PagedSkillItemListView が生成されている")
	_assert_eq_int(sk_view.grid.columns, 2, "スキル一覧が横2列である")
	_assert_eq_int(sk_view.rows_per_page, 5, "スキル一覧が縦5行である")
	_assert_eq_int(sk_view.slot_buttons.size(), 10, "スキル1ページあたりスロット数が10 (2x5) である")
	_assert_eq_int(menu._content_scroll.vertical_scroll_mode, ScrollContainer.SCROLL_MODE_DISABLED, "スキル一覧ではスクロールバーが禁止されている")
	_assert_true(sk_view.get_global_rect().end.y <= menu._content_scroll.get_global_rect().end.y + 1.0, "スキル一覧が1画面の高さ内に収まっている")
	_assert_true(sk_view.get_total_pages() >= 2, "複数スキルで複数ページ構成になる (pages=%d)" % sk_view.get_total_pages())
	_assert_true(sk_view.prev_btn.disabled and not sk_view.next_btn.disabled, "スキル1ページ目では「前へ」無効・「次へ」有効")
	_assert_eq_str(sk_view.desc_label.text, "", "スキル初期未選択時は説明文が空白")

	var sk_s0: Button = sk_view.slot_buttons[0]
	var sk_s0_icon := sk_s0.get_meta("icon_rect") as TextureRect
	var sk_font_size: int = int(sk_s0.get_meta("text_ctrl").get("font_size"))
	_assert_true(sk_s0.size.y <= 48.0, "スキルスロットが1行高さに収まっている (h=%.1f)" % sk_s0.size.y)
	_assert_true(sk_s0_icon.size == Vector2(36, 36), "スキルアイコンサイズが 36x36 である")

	# long_skill が載っているページまで「次へ」で移動して探索
	var long_sk_slot: Button = null
	for _p in range(sk_view.get_total_pages()):
		for sb: Button in sk_view.slot_buttons:
			if "とても長いスキル名テスト" in str(sb.get_meta("display_text", "")):
				long_sk_slot = sb
				break
		if long_sk_slot != null or sk_view.next_btn.disabled:
			break
		sk_view.next_btn.pressed.emit()
		await process_frame

	_assert_true(long_sk_slot != null, "ページ送りで長名テストスキルを発見できる")
	if long_sk_slot != null:
		var lsk_icon := long_sk_slot.get_meta("icon_rect") as TextureRect
		var lsk_txt := long_sk_slot.get_meta("text_ctrl") as Control
		_assert_true(lsk_icon.texture is AtlasTexture, "長名スキルアイコンが AtlasTexture 表示")
		_assert_true(float(lsk_txt.get("last_x_scale")) < 1.0, "長名スキルはXスケールのみ縮小 (x=%.3f)" % float(lsk_txt.get("last_x_scale")))

		# 1回目クリック -> 説明文更新 / 2回目クリック -> 対象選択
		long_sk_slot.pressed.emit()
		await process_frame
		_assert_true("とても長いスキル説明文テスト" in sk_view.desc_label.text, "スキル1回目クリックで説明文が更新される")
		_assert_true(not menu._skill_target_mode, "スキル1回目クリックでは対象選択へ進まない")

		long_sk_slot.pressed.emit()
		await process_frame
		await process_frame
	_assert_true(menu._skill_target_mode, "スキル2回目クリックで対象選択画面へ遷移する")
	_assert_section_fits(menu, "スキル対象選択")
	var sk_title := _find_label_containing(menu._content_box, "とても長いスキル名テスト")
	_assert_true(sk_title != null and sk_title.get_line_count() >= 2, "対象選択画面のスキルタイトルが改行されている")
	var sk_desc := _find_label_containing(menu._content_box, "とても長いスキル説明文テスト")
	_assert_true(sk_desc != null and sk_desc.get_line_count() >= 2, "対象選択画面のスキル説明文が改行されている")

	# スキル対象選択でも遷移直後に先頭対象へ自動フォーカスされること
	var mp_before_sk := m.get_current_mp()
	var sk_tgt_btn: Button = menu._active_target_list.get_buttons()[0] if menu._active_target_list != null and not menu._active_target_list.get_buttons().is_empty() else null
	_assert_eq_int(menu._active_target_list.get_cursor_index(), 0, "スキル対象選択の初期状態で先頭対象0にカーソルが合う")
	_assert_true(menu.get_viewport().gui_get_focus_owner() == sk_tgt_btn, "スキル対象選択へ遷移直後に先頭対象ボタンへ自動フォーカスされる")
	if sk_tgt_btn != null:
		await _simulate_mouse_click(sk_tgt_btn)
		await process_frame
	_assert_true(m.get_current_mp() < mp_before_sk, "初期フォーカス済みスキル対象を決定してスキルが使用される")

	# キャンセル（Escキー相当）でスキル対象選択 -> スキル一覧へ戻り、さらにEscで直前のメニューコマンド「スキル」へ戻る
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	menu._unhandled_input(esc)
	await process_frame
	_assert_true(menu.visible and menu._current_section == MapMenuScene.Section.SKILL and not menu._skill_target_mode, "対象選択中のEscでスキル一覧へ戻る")
	menu._unhandled_input(esc)
	await process_frame
	_assert_true(menu.visible and menu.get_viewport().gui_get_focus_owner() == menu._cmd_buttons[MapMenuScene.Section.SKILL], "一覧中のEscでメニューコマンドの「スキル」へカーソルが復元される")

	# =========================================================================
	# 3. 装備画面（アイコン・X軸縮小・説明欄・装備を外す・ページ送り）
	# =========================================================================
	menu._switch_section(MapMenuScene.Section.EQUIP)
	await process_frame
	await process_frame
	_assert_section_fits(menu, "装備")

	var eq_slot_view = menu._equip_slot_view
	var eq_bag_view = menu._equip_bag_view
	var eq_desc_label: Label = menu._equip_desc_label
	_assert_true(eq_slot_view != null and eq_bag_view != null, "装備スロット欄・所持装備欄の PagedSkillItemListView が生成されている")
	_assert_eq_int(menu._content_scroll.vertical_scroll_mode, ScrollContainer.SCROLL_MODE_DISABLED, "装備画面ではスクロールバーが禁止されている")
	_assert_true(not eq_slot_view.desc_panel.visible and not eq_bag_view.desc_panel.visible, "左右リスト内の個別説明パネルは非表示")
	_assert_true(eq_desc_label != null and eq_desc_label.get_parent().get_global_rect().end.y <= menu._content_scroll.get_global_rect().end.y + 1.0, "装備下部説明欄が1画面の高さ内に収まっている")

	# 装備するボタンが廃止されていること
	var old_equip_btns: Array = []
	_collect_buttons_by_text(menu._content_box, "装備する", old_equip_btns)
	_assert_true(old_equip_btns.is_empty(), "所持装備欄の個別「装備する」ボタンは削除されている")

	# 所持装備リスト内に各項目ごとの説明文ラベルが存在しないこと（下部説明欄のみ）
	var bag_desc_lbl := _find_label_containing(eq_bag_view, "とても長い装備説明文テスト")
	_assert_true(bag_desc_lbl == null, "所持装備リスト内の項目説明文が削除されている")

	# 装備スロット欄：アイコン（36x36 / NEAREST / AtlasTexture）とフォントサイズ・X軸縮小
	var es0: Button = eq_slot_view.slot_buttons[0]
	var es1: Button = eq_slot_view.slot_buttons[1]
	var es0_icon := es0.get_meta("icon_rect") as TextureRect
	var es1_icon := es1.get_meta("icon_rect") as TextureRect
	var es0_txt := es0.get_meta("text_ctrl") as Control
	_assert_true(es0.size.y <= 48.0, "装備スロット長文が改行せず1行高さに収まっている (h=%.1f)" % es0.size.y)
	_assert_true(es0_icon.size == Vector2(36, 36), "装備スロットアイコンサイズが 36x36 である")
	_assert_eq_int(es0_icon.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST, "装備スロットアイコンフィルタが NEAREST")
	_assert_true(es0_icon.texture is AtlasTexture, "装備中スロットに装備アイコン(AtlasTexture)が表示される")
	_assert_true(es1_icon.texture == null, "未装備スロットのアイコンは空白である")
	_assert_true(int(es0_txt.get("font_size")) == sk_font_size, "装備スロットのフォントサイズがスキル・アイテム画面と同一")
	_assert_true(float(es0_txt.get("last_x_scale")) < 1.0, "装備スロット長文はXスケールのみ縮小 (x=%.3f)" % float(es0_txt.get("last_x_scale")))

	# 初期選択スロット(0)の現在装備の説明が下部説明欄に表示されること
	_assert_true("とても長い装備説明文テスト" in eq_desc_label.text, "初期状態で装備中スロットの説明文が下部説明欄に表示される")
	_assert_true(eq_desc_label.get_line_count() >= 2, "下部説明欄の長文が折り返されて表示されている")

	# 未装備スロット(1)をクリックすると下部説明欄が空欄になること
	await _simulate_mouse_click(es1)
	_assert_eq_str(menu._selected_slot_id, slots[1].slot_id, "スロット1クリックで選択スロットが切り替わる")
	_assert_eq_str(eq_desc_label.text, "", "未装備スロット選択時は下部説明欄が空欄になる")

	# 再びスロット0を選択して元の装備の説明に戻す
	await _simulate_mouse_click(es0)
	_assert_eq_str(menu._selected_slot_id, slots[0].slot_id, "スロット0クリックで選択スロットが戻る")
	_assert_true("とても長い装備説明文テスト" in eq_desc_label.text, "スロット0再選択で下部説明欄に装備説明が戻る")

	# 所持装備欄：先頭に「装備を外す」、以降に装備（長名・短名・アイコン・X軸縮小）
	var eb0: Button = eq_bag_view.slot_buttons[0]
	var eb1: Button = eq_bag_view.slot_buttons[1]
	var eb2: Button = eq_bag_view.slot_buttons[2]
	_assert_eq_str(str(eb0.get_meta("display_text", "")), "装備を外す", "所持装備リストの先頭項目が「装備を外す」である")
	_assert_true((eb0.get_meta("icon_rect") as TextureRect).texture == null, "「装備を外す」のアイコンは空白である")
	var eb1_icon := eb1.get_meta("icon_rect") as TextureRect
	var eb2_icon := eb2.get_meta("icon_rect") as TextureRect
	var eb1_txt := eb1.get_meta("text_ctrl") as Control
	var eb2_txt := eb2.get_meta("text_ctrl") as Control
	_assert_true(eb1.size.y <= 48.0, "所持装備長文が改行せず1行高さに収まっている (h=%.1f)" % eb1.size.y)
	_assert_true(eb1_icon.size == Vector2(36, 36), "所持装備アイコンサイズが 36x36 である")
	_assert_true(eb1_icon.texture is AtlasTexture, "所持装備アイコンが AtlasTexture 表示")
	_assert_true(eb2_icon.texture == null, "アイコン未設定装備は空白フォールバック")
	_assert_true(int(eb1_txt.get("font_size")) == int(es0_txt.get("font_size")) and int(eb1_txt.get("font_size")) == int(eb2_txt.get("font_size")), "所持装備のフォントサイズがスロット・長名・短名で同一")
	_assert_true(float(eb1_txt.get("last_x_scale")) < 1.0, "所持装備長文はXスケールのみ縮小 (x=%.3f)" % float(eb1_txt.get("last_x_scale")))
	_assert_true(is_equal_approx(float(eb2_txt.get("last_x_scale")), 1.0), "所持装備短名(木の棒)はXスケール=1.0")

	# 所持装備(eb2: 木の棒)を1回目クリック -> 下部説明欄更新のみ（まだ装備変更しない）
	await _simulate_mouse_click(eb2)
	_assert_eq_str(eq_desc_label.text, "短い木の棒の説明文です。", "所持装備1回目クリックで下部説明欄が更新される")
	_assert_eq_str(m.get_equipped_items()[slots[0].slot_id].equipment_id, long_eq.equipment_id, "所持装備1回目クリックではまだ装備変更されない")

	# 「装備を外す」(eb0)を1回目クリック -> 空欄、2回目クリック -> 装備解除
	await _simulate_mouse_click(eb0)
	_assert_eq_str(eq_desc_label.text, "", "「装備を外す」選択時は下部説明欄が空欄になる")
	_assert_true(m.get_equipped_items().has(slots[0].slot_id), "「装備を外す」1回目クリックではまだ外れない")
	await _simulate_mouse_click(eb0)
	await process_frame
	_assert_true(not m.get_equipped_items().has(slots[0].slot_id), "「装備を外す」2回目クリックで選択スロットの装備が外れる")
	_assert_true("（なし）" in str(es0.get_meta("display_text", "")), "装備解除後のスロット欄表示が（なし）に更新される")
	_assert_true((es0.get_meta("icon_rect") as TextureRect).texture == null, "装備解除後のスロットアイコンが空白になる")

	# 所持装備(eb2: 木の棒)を1回目クリック -> 2回目クリックで装備できること
	await _simulate_mouse_click(eb2)
	_assert_eq_str(eq_desc_label.text, "短い木の棒の説明文です。", "所持装備選択で下部説明欄が再更新される")
	await _simulate_mouse_click(eb2)
	await process_frame
	_assert_true(m.get_equipped_items().has(slots[0].slot_id) and m.get_equipped_items()[slots[0].slot_id].equipment_id == short_eq.equipment_id, "所持装備2回目クリックで装備変更を実行できる")

	# 装備画面のページ送りテスト（スロット6件以上 + 所持装備5件以上）
	var extra_slot := EquipmentSlotData.new()
	extra_slot.slot_id = "extra_slot_6"
	extra_slot.display_name = "予備"
	session.equipment_slot_db.slots.append(extra_slot)
	for ei in range(6):
		var ex_eq := EquipmentData.new()
		ex_eq.equipment_id = "zz_extra_eq_%02d" % ei
		ex_eq.display_name = "予備装備%d" % (ei + 1)
		ex_eq.description = "予備装備%dの説明" % (ei + 1)
		ex_eq.required_ep = 1
		ex_eq.equipable_slot_ids = PackedStringArray()
		session.equipment_db.equipments.append(ex_eq)
		session.inventory_equipments[ex_eq.equipment_id] = 1

	menu._switch_section(MapMenuScene.Section.EQUIP)
	await process_frame
	await process_frame
	var paged_slot_view = menu._equip_slot_view
	var paged_bag_view = menu._equip_bag_view
	_assert_eq_int(paged_slot_view.get_total_pages(), 2, "6スロットで装備スロット欄が2ページになる")
	_assert_true(paged_slot_view.prev_btn.disabled and not paged_slot_view.next_btn.disabled, "スロット欄1ページ目では「前へ」無効・「次へ」有効")
	paged_slot_view.next_btn.pressed.emit()
	await process_frame
	_assert_eq_str(paged_slot_view.page_label.text, "2 / 2", "スロット欄「次へ」で 2 / 2 へ遷移する")
	_assert_true(not paged_slot_view.prev_btn.disabled and paged_slot_view.next_btn.disabled, "スロット欄2ページ目では「前へ」有効・「次へ」無効")
	paged_slot_view.prev_btn.pressed.emit()
	await process_frame
	_assert_eq_str(paged_slot_view.page_label.text, "1 / 2", "スロット欄「前へ」で 1 / 2 へ戻る")

	_assert_true(paged_bag_view.get_total_pages() >= 2, "所持装備多数で所持装備欄が複数ページになる (pages=%d)" % paged_bag_view.get_total_pages())
	_assert_true(paged_bag_view.prev_btn.disabled and not paged_bag_view.next_btn.disabled, "所持装備欄1ページ目では「前へ」無効・「次へ」有効")
	paged_bag_view.next_btn.grab_focus()
	await process_frame
	await _simulate_action_press("ui_accept")
	_assert_eq_int(paged_bag_view.get_current_page(), 1, "所持装備欄「次へ」キー決定で2ページ目へ遷移する")
	_assert_true(paged_bag_view.is_focus_inside(menu.get_viewport().gui_get_focus_owner()) and not paged_slot_view.is_focus_inside(menu.get_viewport().gui_get_focus_owner()), "所持装備欄「次へ」キー決定後もフォーカスがスロット欄へ飛ばず所持装備欄内に留まる")
	# 最終ページ到達後に左キーを押してもスロット欄へ飛ばず前へボタン等に留まる
	await _simulate_action_press("ui_left")
	_assert_true(paged_bag_view.is_focus_inside(menu.get_viewport().gui_get_focus_owner()) and not paged_slot_view.is_focus_inside(menu.get_viewport().gui_get_focus_owner()), "所持装備欄ページバーで左キーを押してもスロット欄へ飛ばず所持装備欄内に留まる")
	paged_bag_view.prev_btn.grab_focus()
	await process_frame
	await _simulate_action_press("ui_accept")
	_assert_eq_int(paged_bag_view.get_current_page(), 0, "所持装備欄「前へ」キー決定で1ページ目へ戻る")
	_assert_true(paged_bag_view.is_focus_inside(menu.get_viewport().gui_get_focus_owner()) and not paged_slot_view.is_focus_inside(menu.get_viewport().gui_get_focus_owner()), "所持装備欄「前へ」キー決定後もフォーカスがスロット欄へ飛ばず所持装備欄内に留まる")

	# 未装備状態で最後のページ末尾にある所持数1個の装備を装着すると装備スロット欄へ自動でフォーカスが戻り方向キーが効くこと
	var slot0_unequip_res := session.unequip_to_inventory(0, slots[0].slot_id)
	_assert_true(bool(slot0_unequip_res.get("ok", false)), "検証前にスロット0の装備を解除できる")
	menu._switch_section(MapMenuScene.Section.EQUIP)
	await process_frame
	await process_frame
	paged_slot_view = menu._equip_slot_view
	paged_bag_view = menu._equip_bag_view
	var last_bag_page := paged_bag_view.get_total_pages() - 1
	if last_bag_page > 0:
		paged_bag_view.change_page(last_bag_page)
		await process_frame
	var last_slot_idx := paged_bag_view.get_current_page_entry_count() - 1
	_assert_true(last_slot_idx >= 0, "所持装備の最終ページに末尾項目が存在する")
	paged_bag_view.set_cursor_slot(last_slot_idx, true)
	await process_frame
	var equipped_target_id := str(paged_bag_view.model.get_selected_entry().get("id", ""))
	await _simulate_action_press("ui_accept")
	await process_frame
	var focus_after_equip := menu.get_viewport().gui_get_focus_owner()
	_assert_true(m.get_equipped_items().has(slots[0].slot_id) and m.get_equipped_items()[slots[0].slot_id].equipment_id == equipped_target_id, "最後の1個の装備をキー決定で装備できる")
	_assert_true(focus_after_equip != null and paged_slot_view.is_slot_button_focused(focus_after_equip), "装備装着後は装備スロット選択へ自動的にフォーカスが戻る")
	await _simulate_action_press("ui_down")
	var focus_after_dir := menu.get_viewport().gui_get_focus_owner()
	_assert_true(focus_after_dir != null and paged_slot_view.is_slot_button_focused(focus_after_dir) and focus_after_dir != focus_after_equip, "装備スロット復帰直後に方向キー（下）でスロット移動が正常に効く")
	await _simulate_action_press("ui_up")

	# キーボード操作でのペイン移動と装備解除後のスロット欄復帰・Esc戻り（カーソル位置記憶）
	paged_slot_view.focus_first_or_current_slot()
	await process_frame
	var ev_right := InputEventAction.new()
	ev_right.action = "ui_right"
	ev_right.pressed = true
	menu._unhandled_input(ev_right)
	await process_frame
	_assert_true(paged_bag_view.is_focus_inside(menu.get_viewport().gui_get_focus_owner()), "装備スロット欄で右キー押下すると所持装備欄へフォーカスが移動する")
	# 先頭「装備を外す」を決定すると装備スロット選択へ自動でフォーカスが戻ること
	paged_bag_view.set_cursor_slot(0, true)
	await process_frame
	await _simulate_action_press("ui_accept")
	await process_frame
	_assert_true(not m.get_equipped_items().has(slots[0].slot_id), "「装備を外す」決定で装備解除される")
	_assert_true(paged_slot_view.is_slot_button_focused(menu.get_viewport().gui_get_focus_owner()), "「装備を外す」実行後も装備スロット選択へ自動的にフォーカスが戻る")
	menu._unhandled_input(ev_right)
	await process_frame
	menu._unhandled_input(esc)
	await process_frame
	_assert_true(paged_slot_view.is_focus_inside(menu.get_viewport().gui_get_focus_owner()), "所持装備欄でEsc押下すると装備スロット欄へ戻る")
	menu._unhandled_input(esc)
	await process_frame
	_assert_true(menu.visible and menu.get_viewport().gui_get_focus_owner() == menu._cmd_buttons[MapMenuScene.Section.EQUIP], "装備スロット欄でEsc押下するとメニューコマンドの「装備」にカーソルが復元される")
	# アイテム／スキル画面からキャンセルで戻った際も直前のメニューコマンド位置へカーソルが戻ること
	menu._cmd_buttons[MapMenuScene.Section.ITEM].grab_focus()
	await process_frame
	menu._cmd_buttons[MapMenuScene.Section.ITEM].pressed.emit()
	await process_frame
	_assert_true(menu._active_list_view != null and menu._active_list_view.is_slot_button_focused(menu.get_viewport().gui_get_focus_owner()), "アイテムコマンド決定でアイテム一覧へ入る")
	await _simulate_action_press("ui_cancel")
	_assert_true(menu.visible and menu.get_viewport().gui_get_focus_owner() == menu._cmd_buttons[MapMenuScene.Section.ITEM], "アイテム一覧からキャンセルで戻るとメニューコマンドの「アイテム」にカーソルが復元される")

	# =========================================================================
	# 4. ステータス / パーティ / セーブ画面もはみ出しなし
	# =========================================================================
	for sec_info in [
		{ "sec": MapMenuScene.Section.PARTY, "name": "パーティ" },
		{ "sec": MapMenuScene.Section.STATUS, "name": "ステータス" },
		{ "sec": MapMenuScene.Section.SAVE, "name": "セーブ" },
	]:
		menu._switch_section(sec_info["sec"])
		await process_frame
		await process_frame
		_assert_section_fits(menu, str(sec_info["name"]))

	# パーティ決定時のフォーカス遷移＆画面外への上下移動・自動スクロール追従検証（5名パーティ・高さ520px）
	var orig_party_count := session.party.size()
	var added_party_members: Array[BattlerState] = []
	for pi in range(4):
		var extra_bd := BattlerData.new()
		extra_bd.battler_id = "__test_party_scroll_%02d" % pi
		extra_bd.display_name = "検証仲間%d" % (pi + 2)
		extra_bd.is_ally = true
		extra_bd.max_hp = 200
		extra_bd.max_mp = 60
		var extra_st := BattlerState.new()
		extra_st.initialize_from_data(extra_bd, pi + 100, BattleManager.BATTLE_TEAM_PLAYER)
		session.party.append(extra_st)
		added_party_members.append(extra_st)

	root.size = Vector2i(1280, 520)
	var sidebar_party_btn: Button = menu._cmd_buttons[MapMenuScene.Section.PARTY] as Button
	sidebar_party_btn.grab_focus()
	await process_frame
	await _simulate_action_press("ui_accept")
	await process_frame
	var party_skill_0 := menu._content_box.find_child("PartySkillButton_0", true, false) as Button
	_assert_true(party_skill_0 != null and menu.get_viewport().gui_get_focus_owner() == party_skill_0, "メニューコマンド「パーティ」決定でパーティ概要欄の先頭項目へフォーカスが移動する")
	await _simulate_action_press("ui_cancel")
	_assert_true(menu.visible and menu.get_viewport().gui_get_focus_owner() == sidebar_party_btn, "パーティ概要欄からキャンセルでメニューコマンド「パーティ」へ戻る")
	await _simulate_action_press("ui_right")
	await process_frame
	_assert_true(menu.get_viewport().gui_get_focus_owner() == party_skill_0, "「パーティ」から右キーでパーティ概要欄の先頭項目へフォーカスが移動する")
	for _pstep in range(session.party.size() - 1):
		await _simulate_action_press("ui_down")
	await process_frame
	var last_p_idx := session.party.size() - 1
	var party_skill_last := menu._content_box.find_child("PartySkillButton_%d" % last_p_idx, true, false) as Button
	_assert_true(party_skill_last != null and menu.get_viewport().gui_get_focus_owner() == party_skill_last, "パーティ概要欄で下キー入力により画面外の末尾メンバーへカーソルが移動する")
	_assert_true(menu._content_scroll.scroll_vertical > 0, "画面外の末尾メンバーへ移動時にリストが自動スクロール追従する (scroll_y=%d)" % menu._content_scroll.scroll_vertical)
	if party_skill_last != null:
		var last_p_card := party_skill_last.get_parent().get_parent().get_parent().get_parent() as Control
		var p_sc_rect := menu._content_scroll.get_global_rect()
		var p_last_rect := last_p_card.get_global_rect()
		_assert_true(p_last_rect.position.y >= p_sc_rect.position.y - 1.0 and p_last_rect.end.y <= p_sc_rect.end.y + 1.0, "自動スクロール後に末尾メンバーカード全体が表示領域内に収まっている")
	await _simulate_action_press("ui_right")
	var party_eq_last := menu._content_box.find_child("PartyEquipButton_%d" % last_p_idx, true, false) as Button
	_assert_true(menu.get_viewport().gui_get_focus_owner() == party_eq_last, "パーティ概要カード内で右キーにより「スキル」→「装備」へ移動できる")
	for _pstep in range(session.party.size() - 1):
		await _simulate_action_press("ui_up")
	await process_frame
	var party_eq_0 := menu._content_box.find_child("PartyEquipButton_0", true, false) as Button
	_assert_true(menu.get_viewport().gui_get_focus_owner() == party_eq_0, "パーティ概要欄で上キー入力により先頭メンバーへ戻る")
	_assert_true(menu._content_scroll.scroll_vertical == 0, "先頭メンバーへ戻ると先頭位置へ自動スクロールバックする (scroll_y=%d)" % menu._content_scroll.scroll_vertical)

	while session.party.size() > orig_party_count:
		session.party.pop_back()
	root.size = Vector2i(1280, 720)

	# スキル・装備・ステータス画面のキャラ決定後フォーカス移動＆ステータス画面キー入力スクロール検証
	menu._switch_section(MapMenuScene.Section.SKILL)
	await process_frame
	var sk_member_btn := menu._content_box.find_child("MemberSelectorButton_0", true, false) as Button
	_assert_true(sk_member_btn != null, "スキル画面にキャラクター決定ボタンが存在する")
	if sk_member_btn != null:
		sk_member_btn.grab_focus()
		await process_frame
		await _simulate_action_press("ui_accept")
		_assert_true(menu._active_list_view != null and menu._active_list_view.is_slot_button_focused(menu.get_viewport().gui_get_focus_owner()), "スキル画面でキャラ決定後にスキル一覧へフォーカスが移動する")

	menu._switch_section(MapMenuScene.Section.EQUIP)
	await process_frame
	var eq_member_btn := menu._content_box.find_child("MemberSelectorButton_0", true, false) as Button
	if eq_member_btn != null:
		eq_member_btn.grab_focus()
		await process_frame
		await _simulate_action_press("ui_accept")
		_assert_true(menu._equip_slot_view != null and menu._equip_slot_view.is_slot_button_focused(menu.get_viewport().gui_get_focus_owner()), "装備画面でキャラ決定後に装備スロット欄へフォーカスが移動する")

	# ステータス画面に十分な縦コンテンツ（複数状態異常）を用意し、1280x720でスクロールを検証
	for st_idx in range(22):
		var st_def := StatusEffectData.new()
		st_def.status_id = "__test_scroll_st_%02d" % st_idx
		st_def.display_name = "テスト状態%02d" % (st_idx + 1)
		st_def.is_permanent = true
		m.add_or_refresh_status_effect(st_def, -1, false)

	menu._cmd_buttons[MapMenuScene.Section.STATUS].grab_focus()
	await process_frame
	menu._cmd_buttons[MapMenuScene.Section.STATUS].pressed.emit()
	await process_frame
	await process_frame
	var st_member_btn := menu._content_box.find_child("MemberSelectorButton_0", true, false) as Button
	if st_member_btn != null:
		st_member_btn.grab_focus()
		await process_frame
		await _simulate_action_press("ui_accept")
		_assert_true(menu.get_viewport().gui_get_focus_owner() == menu._content_scroll, "ステータス画面でキャラ決定後にスクロール領域へフォーカスが移動する")
		await _simulate_action_press("ui_down")
		await _simulate_action_press("ui_down")
		_assert_true(menu._content_scroll.scroll_vertical > 0, "ステータス画面で下キー入力により上下スクロールする (scroll_y=%d)" % menu._content_scroll.scroll_vertical)
		await _simulate_action_press("ui_up")
		await _simulate_action_press("ui_up")
		_assert_eq_int(menu._content_scroll.scroll_vertical, 0, "ステータス画面で上キー入力により先頭へスクロールバックする")
		# 左キーでメニューコマンドへ戻り、再度右キーでキャラクター選択へ移ること
		await _simulate_action_press("ui_left")
		_assert_true(menu.get_viewport().gui_get_focus_owner() == menu._cmd_buttons[MapMenuScene.Section.STATUS], "ステータス詳細から左キーでメニューコマンドの「ステータス」へ戻る")
		await _simulate_action_press("ui_right")
		var st_member_btn_cur := menu._content_box.find_child("MemberSelectorButton_0", true, false) as Button
		_assert_true(st_member_btn_cur != null and menu.get_viewport().gui_get_focus_owner() == st_member_btn_cur, "ステータスから再度右キーでキャラクター選択リストへフォーカスが移る")
		# キャラ確定後にキャンセルキーを押すと、まずキャラ選択へ戻り、再度キャンセルでメニューコマンド「ステータス」へ戻ること
		await _simulate_action_press("ui_accept")
		_assert_true(menu.get_viewport().gui_get_focus_owner() == menu._content_scroll, "キャラ再確定で詳細スクロール領域へ移る")
		await _simulate_action_press("ui_cancel")
		var st_member_btn_after_cancel := menu._content_box.find_child("MemberSelectorButton_0", true, false) as Button
		_assert_true(st_member_btn_after_cancel != null and menu.get_viewport().gui_get_focus_owner() == st_member_btn_after_cancel, "ステータス詳細からキャンセルキーでまずキャラクター選択状態へ戻る")
		await _simulate_action_press("ui_cancel")
		_assert_true(menu.visible and menu.get_viewport().gui_get_focus_owner() == menu._cmd_buttons[MapMenuScene.Section.STATUS], "キャラクター選択状態でさらにキャンセルキーを押すとメニューコマンドの「ステータス」へ戻る")

	# マップメニュー「ゲーム終了（タイトルへ）」カスタムウィンドウ検証
	menu._on_quit_menu_pressed()
	await process_frame
	_assert_true(menu._quit_overlay != null and menu._quit_overlay.visible, "メニューのゲーム終了押下でカスタム確認オーバーレイが表示される")
	_assert_true(menu._quit_window_panel != null and menu._quit_window_panel.get_theme_stylebox("panel") is WindowSkinStyleBox, "メニューのゲーム終了確認ウィンドウに WindowSkinStyleBox が適用されている")
	await _simulate_action_press("ui_cancel")
	_assert_true(not menu._quit_overlay.visible, "ゲーム終了確認ウィンドウがキャンセルキーで閉じる")

	# セーブ画面のキー入力連動スクロール＆開始経路別初期カーソル位置検証（5スロットにデータを作成）
	var orig_save_backups: Dictionary = {}
	var orig_meta_exists := FileAccess.file_exists(session.get_save_meta_path())
	var orig_meta_raw := ""
	if orig_meta_exists:
		var mrf := FileAccess.open(session.get_save_meta_path(), FileAccess.READ)
		if mrf != null:
			orig_meta_raw = mrf.get_as_text()
			mrf.close()
	var orig_start_origin := session.start_origin
	var orig_loaded_slot := session.loaded_from_slot
	var orig_system_db: GameSystemDatabase = session.system_db
	# DatabaseStorage.load_database() が CACHE_MODE_REPLACE で共有 Resource を再読込するため、
	# テスト中は独立インスタンスに差し替えて save_file_count = 5 に固定する。
	var test_system_db: GameSystemDatabase = orig_system_db.duplicate(true) as GameSystemDatabase if orig_system_db != null else GameSystemDatabase.new()
	test_system_db.save_file_count = MapRuntimeSession.SAVE_SLOT_COUNT
	session.system_db = test_system_db
	for si in range(1, MapRuntimeSession.SAVE_SLOT_COUNT + 1):
		var sp := session.get_save_slot_path(si)
		if FileAccess.file_exists(sp):
			var rf := FileAccess.open(sp, FileAccess.READ)
			if rf != null:
				orig_save_backups[si] = rf.get_as_text()
				rf.close()
		session.gold = 500 + si
		session.save_to_slot(si, { "map_name": "セーブスクロール検証%d" % si, "player_x": si, "player_y": si })
	session.start_origin = "new_game"
	session.loaded_from_slot = -1

	root.size = Vector2i(1280, 520)
	var sidebar_save_btn: Button = menu._cmd_buttons[MapMenuScene.Section.SAVE] as Button
	sidebar_save_btn.grab_focus()
	await process_frame
	sidebar_save_btn.pressed.emit()
	await process_frame
	await process_frame
	var save1_btn := menu._content_box.find_child("SaveSlotButton_1", true, false) as Button
	_assert_true(menu.get_viewport().gui_get_focus_owner() == save1_btn, "セーブ画面を開いた直後にスロット1へ初期フォーカスが当たる")
	if save1_btn != null:
		var save1_card_init := save1_btn.get_parent().get_parent().get_parent().get_parent() as Control
		var ms_rect_init := menu._content_scroll.get_global_rect()
		var mc1_rect_init := save1_card_init.get_global_rect()
		_assert_true(mc1_rect_init.position.y >= ms_rect_init.position.y - 1.0 and mc1_rect_init.end.y <= ms_rect_init.end.y + 1.0, "セーブ画面の初期表示時にスロット1カード全体が表示領域内に収まっている")
	# スクロール位置が下にずれた状態から初期スロットへ戻るケースも追従すること
	menu._content_scroll.scroll_vertical = 200
	sidebar_save_btn.grab_focus()
	await process_frame
	await _simulate_action_press("ui_right")
	await process_frame
	_assert_true(menu.get_viewport().gui_get_focus_owner() == save1_btn and menu._content_scroll.scroll_vertical == 0, "右キーでセーブ画面スロット1へ入ると先頭位置へスクロール追従する (scroll_y=%d)" % menu._content_scroll.scroll_vertical)
	for _step in range(4):
		await _simulate_action_press("ui_down")
	await process_frame
	var save5_btn := menu._content_box.find_child("SaveSlotButton_5", true, false) as Button
	_assert_true(menu.get_viewport().gui_get_focus_owner() == save5_btn, "セーブ画面で下キー4回入力するとスロット5へフォーカスが移動する")
	_assert_true(menu._content_scroll.scroll_vertical > 0, "セーブ画面でスロット5移動時に自動スクロールする (scroll_y=%d)" % menu._content_scroll.scroll_vertical)
	if save5_btn != null:
		var save5_card := save5_btn.get_parent().get_parent().get_parent().get_parent() as Control
		var ms_rect := menu._content_scroll.get_global_rect()
		var mc5_rect := save5_card.get_global_rect()
		_assert_true(mc5_rect.position.y >= ms_rect.position.y - 1.0 and mc5_rect.end.y <= ms_rect.end.y + 1.0, "セーブ画面スクロール後にスロット5カード全体が表示領域内に収まっている")
	for _step in range(4):
		await _simulate_action_press("ui_up")
	await process_frame
	_assert_true(menu.get_viewport().gui_get_focus_owner() == save1_btn, "セーブ画面で上キー4回入力するとスロット1へ戻る")
	_assert_true(menu._content_scroll.scroll_vertical == 0, "セーブ画面でスロット1に戻ると先頭位置へ自動スクロールバックする (scroll_y=%d)" % menu._content_scroll.scroll_vertical)

	# 上書きセーブのキャンセル後に元のセーブスロットへフォーカスが戻り方向キーが効くこと
	await _simulate_action_press("ui_down")
	var save2_btn := menu._content_box.find_child("SaveSlotButton_2", true, false) as Button
	_assert_true(menu.get_viewport().gui_get_focus_owner() == save2_btn, "スロット2のセーブボタンへ移動できる")
	await _simulate_action_press("ui_accept")
	_assert_true(menu._overwrite_save_overlay != null and menu._overwrite_save_overlay.visible, "既存スロットのセーブ決定で上書き確認ダイアログが表示される")
	await _simulate_action_press("ui_cancel")
	_assert_true(not menu._overwrite_save_overlay.visible, "上書き確認ダイアログがキャンセルで閉じる")
	_assert_true(menu.get_viewport().gui_get_focus_owner() == save2_btn, "上書き確認キャンセル後に元のスロット2セーブボタンへフォーカスが戻る")
	await _simulate_action_press("ui_down")
	var save3_btn := menu._content_box.find_child("SaveSlotButton_3", true, false) as Button
	_assert_true(menu.get_viewport().gui_get_focus_owner() == save3_btn, "上書き確認キャンセル後に方向キーでスロット3へ移動できる")

	# メニュー画面からのロード時に確認ダイアログを表示し、キャンセルで元に戻り、「はい」でロード実行されること
	await _simulate_action_press("ui_up")
	await _simulate_action_press("ui_right")
	var load2_btn := menu._content_box.find_child("LoadSlotButton_2", true, false) as Button
	_assert_true(menu.get_viewport().gui_get_focus_owner() == load2_btn, "スロット2のロードボタンへ移動できる")
	var gold_before_load := session.gold
	session.gold = 99999
	await _simulate_action_press("ui_accept")
	_assert_true(menu._overwrite_save_overlay.visible, "ロードボタン決定で即ロードせずロード確認ダイアログが表示される")
	_assert_eq_int(session.gold, 99999, "ロード確認ダイアログ表示時点ではまだロードが実行されない")
	_assert_eq_str(menu._overwrite_save_ok_btn.text, "はい", "ロード確認ダイアログに「はい」ボタンがある")
	await _simulate_action_press("ui_cancel")
	_assert_true(not menu._overwrite_save_overlay.visible, "ロード確認ダイアログをキャンセルできる")
	_assert_eq_int(session.gold, 99999, "ロード確認キャンセル時はロードされない")
	_assert_true(menu.get_viewport().gui_get_focus_owner() == load2_btn, "ロード確認キャンセル後に元のロードボタンへフォーカスが戻る")
	await _simulate_action_press("ui_down")
	var load3_btn := menu._content_box.find_child("LoadSlotButton_3", true, false) as Button
	_assert_true(menu.get_viewport().gui_get_focus_owner() == load3_btn, "ロード確認キャンセル後に方向キー操作が継続できる")
	await _simulate_action_press("ui_up")
	await _simulate_action_press("ui_accept")
	_assert_true(menu._overwrite_save_overlay.visible, "再度ロードボタン決定で確認ダイアログが表示される")
	await _simulate_action_press("ui_left")
	_assert_true(menu.get_viewport().gui_get_focus_owner() == menu._overwrite_save_ok_btn, "左キーで「はい」ボタンへ移動できる")
	await _simulate_action_press("ui_accept")
	await process_frame
	_assert_true(not menu._overwrite_save_overlay.visible, "「はい」決定でロード確認ダイアログが閉じる")
	_assert_eq_int(session.gold, 502, "「はい」決定でスロット2のデータ(gold=502)がロードされる")

	# ロードゲーム開始経路時（load_from_slot(2) 実行後）のセーブ画面初期カーソルがロード元スロット2になること
	sidebar_save_btn.grab_focus()
	await process_frame
	sidebar_save_btn.pressed.emit()
	await process_frame
	await process_frame
	var loaded_slot2_save_btn := menu._content_box.find_child("SaveSlotButton_2", true, false) as Button
	_assert_true(menu.get_viewport().gui_get_focus_owner() == loaded_slot2_save_btn, "ロードゲームで開始後はロード元スロット(2)にセーブ画面の初期カーソルが合う")

	# ニューゲーム開始経路時でスロット1,2埋まり・3..5空きの場合、最初の空きデータ(スロット3)に初期カーソルが合うこと
	session.start_origin = "new_game"
	session.loaded_from_slot = -1
	for del_i in range(3, MapRuntimeSession.SAVE_SLOT_COUNT + 1):
		session.delete_save_slot(del_i)
	sidebar_save_btn.grab_focus()
	await process_frame
	sidebar_save_btn.pressed.emit()
	await process_frame
	await process_frame
	var empty_slot3_save_btn := menu._content_box.find_child("SaveSlotButton_3", true, false) as Button
	_assert_true(menu.get_viewport().gui_get_focus_owner() == empty_slot3_save_btn, "ニューゲーム開始時は最初の空きデータ(スロット3)にセーブ画面の初期カーソルが合う")

	session.gold = gold_before_load
	session.start_origin = orig_start_origin
	session.loaded_from_slot = orig_loaded_slot
	session.system_db = orig_system_db

	root.size = Vector2i(1280, 720)
	for si in range(1, MapRuntimeSession.SAVE_SLOT_COUNT + 1):
		var sp := session.get_save_slot_path(si)
		if orig_save_backups.has(si):
			var wf := FileAccess.open(sp, FileAccess.WRITE)
			if wf != null:
				wf.store_string(str(orig_save_backups[si]))
				wf.close()
		elif FileAccess.file_exists(sp):
			DirAccess.remove_absolute(sp)
	if orig_meta_exists:
		var mwf := FileAccess.open(session.get_save_meta_path(), FileAccess.WRITE)
		if mwf != null:
			mwf.store_string(orig_meta_raw)
			mwf.close()
	elif FileAccess.file_exists(session.get_save_meta_path()):
		DirAccess.remove_absolute(session.get_save_meta_path())

	# =========================================================================
	# 5. C++ MenuSkillItemListModel データ管理・ページング境界検証
	# =========================================================================
	var cpp_model := MenuSkillItemListModel.new()
	cpp_model.set_items_per_page(4)
	_assert_eq_int(cpp_model.get_total_pages(), 1, "C++モデル: 空一覧時は総ページ数=1")
	_assert_true(not cpp_model.can_go_prev_page() and not cpp_model.can_go_next_page(), "C++モデル: 空一覧時は前後ページ無効")
	cpp_model.build_map_item_entries(session.skill_db, session.inventory_items)
	_assert_true(cpp_model.get_total_count() == 15 and cpp_model.get_total_pages() == 4, "C++モデル: 15件/4件毎=4ページ")
	cpp_model.set_cursor_slot(3)
	_assert_true(cpp_model.change_page(3), "C++モデル: 最終ページ(3)へ移動")
	_assert_eq_int(cpp_model.get_current_page_entry_count(), 3, "C++モデル: 最終ページ件数は3件")
	_assert_eq_int(cpp_model.get_cursor_slot(), 2, "C++モデル: カーソルが最終ページ末尾(2)へクランプされる")
	_assert_true(cpp_model.select_entry_by_id("00_test_long_item"), "C++モデル: ID指定で該当ページ・カーソルを選択できる")
	_assert_eq_int(cpp_model.get_current_page(), 0, "C++モデル: 先頭ID選択後はページ0に戻る")

	print("=== 結果: PASS=%d / FAIL=%d ===" % [_passed, _failed])
	menu.queue_free()
	await process_frame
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


func _simulate_mouse_click(ctrl: Control) -> void:
	var center := ctrl.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = center
	motion.global_position = center
	root.push_input(motion, true)

	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.button_mask = MOUSE_BUTTON_MASK_LEFT
	down.pressed = true
	down.position = center
	down.global_position = center
	root.push_input(down, true)

	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.button_mask = 0
	up.pressed = false
	up.position = center
	up.global_position = center
	root.push_input(up, true)
	await process_frame


func _simulate_action_press(action_name: String) -> void:
	var down := InputEventAction.new()
	down.action = action_name
	down.pressed = true
	root.push_input(down, true)
	await process_frame
	var up := InputEventAction.new()
	up.action = action_name
	up.pressed = false
	root.push_input(up, true)
	await process_frame


func _collect_buttons_by_text(node: Node, exact_text: String, out: Array) -> void:
	if node is Button and (node as Button).text == exact_text:
		out.append(node)
	for ch in node.get_children():
		_collect_buttons_by_text(ch, exact_text, out)
