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


func _find_button_by_prefix(parent: Node, prefix: String) -> Button:
	for ch in parent.get_children():
		if ch is Button:
			var btn := ch as Button
			if btn.text.begins_with(prefix) or str(btn.get_meta("display_text", "")).begins_with(prefix):
				return btn
	return null


func _initialize() -> void:
	print("=== 戦闘スキル/アイテム 2x5グリッド・ページ切替・説明文・2段階操作テスト開始 ===")
	root.size = Vector2i(1280, 720)
	await _test_skill_and_item_grid_ui()
	print("=== 結果: PASS=%d / FAIL=%d ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _test_skill_and_item_grid_ui() -> void:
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
	var bm: BattleManager = ctrl.battle_manager
	bm.auto_finish_presentation = true
	bm.set_random_seed(7)

	var icon_db := IconSetDatabase.new()
	var iset := IconSetData.new()
	iset.icon_set_id = 0
	iset.image_path = "res://resources/rtp/standard/graphics/icon/MrH_IconSet001.png"
	iset.h_frames = 16
	iset.v_frames = 21
	icon_db.icon_sets = [iset]
	bm.icon_set_database = icon_db

	# スキル12個作成（アイコンあり・未設定・範囲外・長名を含む）
	var skills: Array[SkillData] = []
	for i in range(12):
		var sk := SkillData.new()
		sk.skill_id = "sk_%d" % i
		if i == 0:
			sk.display_name = "とても長すぎてスロット横幅を確実に超える超絶必殺技テスト名称その1"
			sk.icon_set_id = 0
			sk.icon_pattern_index = 1
		elif i == 1:
			sk.display_name = "斬り"
			sk.icon_set_id = -1 # 未設定
		elif i == 2:
			sk.display_name = "範囲外アイコン技"
			sk.icon_set_id = 0
			sk.icon_pattern_index = 999 # 範囲外
		else:
			sk.display_name = "技%d" % (i + 1)
			sk.icon_set_id = 0
			sk.icon_pattern_index = i
		sk.description = "スキル%dの説明文です。" % (i + 1)
		sk.action_type = SkillData.ACTION_TYPE_SKILL_PHYSICAL
		sk.damage_type = SkillData.DAMAGE_TYPE_PHYSICAL
		sk.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
		sk.base_power = 10
		sk.usable_in_battle = true
		skills.append(sk)

	# アイテム12個作成
	var items: Array[SkillData] = []
	for i in range(12):
		var it := SkillData.new()
		it.skill_id = "it_%d" % i
		it.display_name = "薬草%d" % (i + 1)
		it.description = "アイテム%dの説明文です。" % (i + 1)
		it.action_type = SkillData.ACTION_TYPE_ITEM
		it.damage_type = SkillData.DAMAGE_TYPE_OTHER
		it.target_scope = SkillData.TARGET_SCOPE_SINGLE_ALLY
		it.icon_set_id = 0 if (i % 2 == 0) else -1
		it.icon_pattern_index = 16 + i
		it.usable_in_battle = true
		items.append(it)

	var all_skills: Array[SkillData] = []
	all_skills.append_array(skills)
	all_skills.append_array(items)
	var sdb := SkillDatabase.new()
	sdb.skills = all_skills
	bm.skill_database = sdb
	var inv := {}
	for i in range(12):
		inv["it_%d" % i] = 3
	bm.set_party_resources(0, inv, true)

	var hero := BattlerData.new()
	hero.battler_id = "hero"
	hero.display_name = "勇者"
	hero.is_ally = true
	hero.max_hp = 500
	hero.max_mp = 100
	hero.agility = 50
	hero.skills = skills

	var enemy := BattlerData.new()
	enemy.battler_id = "slime"
	enemy.display_name = "スライム"
	enemy.is_ally = false
	enemy.max_hp = 500
	enemy.agility = 10
	var pat := EnemyActionPattern.new()
	pat.action_kind = EnemyActionPattern.ENEMY_ACTION_WAIT
	enemy.action_patterns = [pat]

	var party_arr: Array[BattlerData] = [hero]
	var enemy_arr: Array[BattlerData] = [enemy]
	ctrl.start_encounter(party_arr, enemy_arr)
	bm.atb_speed_scale = 20.0
	for _i in range(120):
		await process_frame
		if ui.get("_active_player_id") > 0:
			break
	_assert_true(ui.get("_active_player_id") > 0, "コマンド入力が開始された")

	# スキル画面へ移行
	var cmd_box: GridContainer = ui.get("command_buttons_box")
	var skill_menu_btn := _find_button_by_prefix(cmd_box, "スキル")
	_assert_true(skill_menu_btn != null, "「スキル」ボタンがある")
	skill_menu_btn.pressed.emit()
	await process_frame
	await process_frame

	var grid: GridContainer = ui.get("_skill_item_grid")
	var prev_btn: Button = ui.get("_skill_item_prev_btn")
	var next_btn: Button = ui.get("_skill_item_next_btn")
	var page_lbl: Label = ui.get("_skill_item_page_label")
	var desc_lbl: Label = ui.get("_skill_item_desc_label")
	var desc_panel: PanelContainer = ui.get("_skill_item_desc_panel")
	var slots: Array = ui.get("_skill_item_slot_buttons")

	_assert_eq_int(grid.columns, 2, "グリッド列数が 2 (横2項目)")
	_assert_eq_int(slots.size(), 10, "1ページあたりのスロット数が 10 (縦5行×横2列)")
	_assert_true(prev_btn != null and prev_btn.text == "前へ" and prev_btn.disabled, "先頭ページでは「前へ」が無効")
	_assert_true(next_btn != null and next_btn.text == "次へ" and not next_btn.disabled, "12項目時先頭ページでは「次へ」が有効")
	_assert_eq_str(page_lbl.text, "1 / 2", "ページ表示が 1 / 2")
	_assert_true(prev_btn.get_global_rect().position.y >= grid.get_global_rect().end.y - 1.0, "ページ切り替えボタンがグリッドの直下に配置されている")
	_assert_true(desc_panel.get_global_rect().position.y >= prev_btn.get_global_rect().end.y - 1.0, "説明文エリアがページ切り替えボタンの下に配置されている")
	_assert_eq_int(int(ui.get("_skill_item_cursor_slot")), 0, "スキル一覧を開いた直後に先頭スロット0へ初期カーソルが合う")
	_assert_true(ui.get_viewport().gui_get_focus_owner() == slots[0], "スキル一覧を開いた直後に先頭スロットボタンへ自動フォーカスされる")
	_assert_eq_str(desc_lbl.text, "スキル1の説明文です。", "初期フォーカスされたスキル1の説明文が表示される")

	# スロット0 (アイコンあり・長名) / スロット1 (アイコン未設定) / スロット2 (範囲外アイコン)
	var s0: Button = slots[0]
	var s1: Button = slots[1]
	var s2: Button = slots[2]
	var s0_icon: TextureRect = s0.get_meta("icon_rect") as TextureRect
	var s1_icon: TextureRect = s1.get_meta("icon_rect") as TextureRect
	var s2_icon: TextureRect = s2.get_meta("icon_rect") as TextureRect
	var s0_txt: Control = s0.get_meta("text_ctrl") as Control
	var s1_txt: Control = s1.get_meta("text_ctrl") as Control
	_assert_true(s0_icon.size == Vector2(36, 36), "アイコン表示サイズが 36x36 (24x24の150%)")
	_assert_eq_int(s0_icon.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST, "アイコンフィルタが NEAREST")
	_assert_true(s0_icon.texture is AtlasTexture, "有効アイコン設定で AtlasTexture が表示される")
	_assert_true(s1_icon.texture == null, "アイコン未設定時は空白フォールバック")
	_assert_true(s2_icon.texture == null, "パターン範囲外時は空白フォールバック")
	_assert_true(int(s0_txt.get("font_size")) == int(s1_txt.get("font_size")), "長名と短名でフォント縦サイズが同一")
	_assert_true(float(s0_txt.get("last_x_scale")) < 1.0, "横幅オーバー時はフォント縦サイズ維持のままXスケールのみ縮小 (x=%.3f)" % float(s0_txt.get("last_x_scale")))
	_assert_true(is_equal_approx(float(s1_txt.get("last_x_scale")), 1.0), "横幅内に収まる場合はXスケール=1.0")

	# スロット5を1回クリックで選択のみ行い、キー操作で「次へ」を選択・決定してページ2へ切替
	var active_before := int(ui.get("_active_player_id"))
	var s5: Button = slots[5]
	s5.pressed.emit()
	await process_frame
	_assert_eq_int(int(ui.get("_skill_item_cursor_slot")), 5, "別スロット5を1回クリックするとカーソルが5へ移動")
	_assert_eq_str(desc_lbl.text, "スキル6の説明文です。", "説明文がスキル6へ更新される")
	_assert_eq_int(int(ui.get("_active_player_id")), active_before, "1回目クリックではまだスキルが決定・実行されない")

	# キー操作（下キーで最下行→次へへ降りて決定）でページ切替ができること
	(slots[8] as Button).grab_focus()
	await process_frame
	await _simulate_action_press_bt(ui, "ui_down")
	_assert_true(ui.get_viewport().gui_get_focus_owner() == next_btn, "最下行から下キーで有効な「次へ」ボタンへフォーカスが移動する")
	await _simulate_action_press_bt(ui, "ui_accept")
	_assert_eq_str(page_lbl.text, "2 / 2", "キー操作で「次へ」を決定すると2ページ目へ切り替わる")
	_assert_true(not prev_btn.disabled and next_btn.disabled, "最終ページでは「前へ」有効・「次へ」無効")
	_assert_true(ui.get_viewport().gui_get_focus_owner() == prev_btn, "「次へ」無効化時は有効な「前へ」へフォーカスが維持される")
	await _simulate_action_press_bt(ui, "ui_accept")
	_assert_eq_str(page_lbl.text, "1 / 2", "キー操作で「前へ」を決定すると1ページ目へ戻る")
	next_btn.pressed.emit()
	await process_frame
	_assert_eq_str(page_lbl.text, "2 / 2", "次へボタンで2ページ目へ切り替わる")
	_assert_eq_int(int(ui.get("_skill_item_cursor_slot")), 1, "2ページ目(2項目)へ切替時カーソルが範囲内の末尾1へ安全補正される")
	_assert_eq_str(desc_lbl.text, "スキル12の説明文です。", "補正後のカーソル位置(スキル12)の説明文が表示される")
	_assert_true((slots[2] as Button).disabled and (slots[2].get_meta("icon_rect") as TextureRect).texture == null, "空スロット(2以降)は無効・空白")

	# 2ページ目のカーソル合致スロット(1)を再度クリック -> 対象リスト選択状態へ遷移（まだ実行されない）
	var p2_s1: Button = slots[1]
	p2_s1.pressed.emit()
	await process_frame
	_assert_eq_str(str(ui.get("_command_menu_mode")), "target", "スキル決定で対象リスト選択モードへ遷移した")
	_assert_true(int(ui.get("_active_player_id")) == active_before and ui.get("command_panel").visible, "対象リスト遷移時点ではまだ行動実行されない")

	var target_list: Node = ui.get("_target_list")
	var target_btns: Array = target_list.get_buttons()
	_assert_true(not target_btns.is_empty(), "対象リストに敵対象ボタンが存在する")
	_assert_eq_int(int(target_list.get_cursor_index()), 0, "対象リストを開いた直後に先頭対象0へ初期カーソルが合う")
	_assert_true(ui.get_viewport().gui_get_focus_owner() == target_btns[0], "対象リストを開いた直後に先頭対象ボタンへ自動フォーカスされる")
	await _simulate_action_press_bt(ui, "ui_accept")
	_assert_true(int(ui.get("_active_player_id")) < 0 or not ui.get("command_panel").visible, "初期フォーカス済みの対象0を決定キーで実行できる")

	# 次ターンを待ってアイテム一覧の初期フォーカス・キーページ送り＆対象初期フォーカスを確認
	for _i in range(120):
		await process_frame
		if ui.get("_active_player_id") > 0:
			break
	var item_menu_btn := _find_button_by_prefix(cmd_box, "アイテム")
	_assert_true(item_menu_btn != null, "次ターンで「アイテム」ボタンがある")
	item_menu_btn.pressed.emit()
	await process_frame
	await process_frame
	_assert_eq_str(page_lbl.text, "1 / 2", "アイテム12個でも2ページ構成になる")
	_assert_eq_int(int(ui.get("_skill_item_cursor_slot")), 0, "アイテム一覧を開いた直後に先頭スロット0へ初期カーソルが合う")
	_assert_true(ui.get_viewport().gui_get_focus_owner() == slots[0], "アイテム一覧を開いた直後に先頭スロットボタンへ自動フォーカスされる")
	var it0_icon: TextureRect = (slots[0] as Button).get_meta("icon_rect") as TextureRect
	_assert_true(it0_icon.texture is AtlasTexture, "アイテムアイコンも AtlasTexture で表示される")

	# キー操作でアイテム一覧の「次へ」「前へ」が使えること
	(slots[8] as Button).grab_focus()
	await process_frame
	await _simulate_action_press_bt(ui, "ui_down")
	_assert_true(ui.get_viewport().gui_get_focus_owner() == next_btn, "アイテム一覧でも最下行から下キーで「次へ」へフォーカス移動する")
	await _simulate_action_press_bt(ui, "ui_accept")
	_assert_eq_str(page_lbl.text, "2 / 2", "アイテム一覧でキー決定により次ページへ切り替わる")
	await _simulate_action_press_bt(ui, "ui_accept")
	_assert_eq_str(page_lbl.text, "1 / 2", "アイテム一覧でキー決定により前ページへ戻る")
	await _simulate_action_press_bt(ui, "ui_up")
	_assert_true(slots.has(ui.get_viewport().gui_get_focus_owner()), "ページバーから上キーでアイテムスロットへ戻る")

	# スロット1を1回目クリック -> 説明文更新、2回目クリックで対象リスト遷移 -> 対象0初期フォーカスから決定で使用完了
	(slots[1] as Button).pressed.emit()
	await process_frame
	_assert_eq_str(desc_lbl.text, "アイテム2の説明文です。", "アイテム1回目クリックで説明文更新")
	(slots[1] as Button).pressed.emit()
	await process_frame
	_assert_eq_str(str(ui.get("_command_menu_mode")), "target", "アイテム2回目クリックで対象リスト選択モードへ遷移")
	var item_tgt_btns: Array = target_list.get_buttons()
	_assert_true(not item_tgt_btns.is_empty(), "アイテム対象リストに味方対象が存在する")
	_assert_eq_int(int(target_list.get_cursor_index()), 0, "アイテム対象リストでも先頭対象0へ初期フォーカスされる")
	await _simulate_mouse_click(ui, item_tgt_btns[0] as Button)
	_assert_true(int(ui.get("_active_player_id")) < 0 or not ui.get("command_panel").visible, "選択済み対象をクリックしてアイテムが使用される")

	# さらに次ターンで攻撃コマンド -> 対象リスト遷移 -> 2段階選択も検証
	for _i in range(120):
		await process_frame
		if ui.get("_active_player_id") > 0:
			break
	var atk_btn := _find_button_by_prefix(cmd_box, "攻撃")
	_assert_true(atk_btn != null, "攻撃コマンドボタンがある")

	# キャラコマンド3列×2行グリッド配置と方向キー・決定キー操作検証
	_assert_eq_int(cmd_box.columns, 3, "キャラコマンドが横3列グリッドである")
	var cmd_children := cmd_box.get_children()
	_assert_eq_int(cmd_children.size(), 6, "キャラコマンドが3x2の6マスで構成されている")
	if cmd_children.size() >= 6:
		_assert_eq_str((cmd_children[0] as Button).text, "攻撃", "上段左が「攻撃」")
		_assert_eq_str((cmd_children[1] as Button).text, "スキル", "上段中が「スキル」")
		_assert_eq_str((cmd_children[2] as Button).text, "アイテム", "上段右が「アイテム」")
		_assert_eq_str((cmd_children[3] as Button).text, "防御", "下段左が「防御」")
		_assert_true((cmd_children[4] as Button).text.begins_with("逃げる"), "下段中が「逃げる」")
		_assert_true(not (cmd_children[5] is Button), "下段右が空きマスである")
		_assert_true((cmd_children[3] as Control).get_global_rect().position.y > (cmd_children[0] as Control).get_global_rect().position.y + 4.0, "下段コマンドが上段より下に配置されている")
		var cmd_panel: PanelContainer = ui.get("command_panel")
		var cmd_scroll: ScrollContainer = ui.get("command_scroll")
		_assert_eq_int(cmd_scroll.vertical_scroll_mode, ScrollContainer.SCROLL_MODE_DISABLED, "キャラコマンド3x2表示中は縦スクロール無効で全体表示される")
		var sc_rect := cmd_scroll.get_global_rect()
		var pn_rect := cmd_panel.get_global_rect()
		var top_r := (cmd_children[0] as Control).get_global_rect()
		var bot_r := (cmd_children[4] as Control).get_global_rect()
		_assert_true(top_r.position.y >= sc_rect.position.y - 1.0 and bot_r.end.y <= sc_rect.end.y + 1.0 and bot_r.end.y <= pn_rect.end.y + 1.0, "キャラコマンド3x2の上段・下段全体がスクロールなしでウィンドウ内に収まっている")

	_assert_true(ui.get_viewport().gui_get_focus_owner() == cmd_children[0], "ターン開始時に先頭コマンド「攻撃」へ初期フォーカスがある")
	await _simulate_action_press_bt(ui, "ui_right")
	_assert_true(ui.get_viewport().gui_get_focus_owner() == cmd_children[1], "右キーで「攻撃」→「スキル」へ移動する")
	await _simulate_action_press_bt(ui, "ui_right")
	_assert_true(ui.get_viewport().gui_get_focus_owner() == cmd_children[2], "右キーで「スキル」→「アイテム」へ移動する")
	await _simulate_action_press_bt(ui, "ui_left")
	_assert_true(ui.get_viewport().gui_get_focus_owner() == cmd_children[1], "左キーで「アイテム」→「スキル」へ戻る")
	await _simulate_action_press_bt(ui, "ui_down")
	_assert_true(ui.get_viewport().gui_get_focus_owner() == cmd_children[4], "下キーで「スキル」→「逃げる」へ移動する")
	await _simulate_action_press_bt(ui, "ui_left")
	_assert_true(ui.get_viewport().gui_get_focus_owner() == cmd_children[3], "左キーで「逃げる」→「防御」へ移動する")
	await _simulate_action_press_bt(ui, "ui_up")
	_assert_true(ui.get_viewport().gui_get_focus_owner() == cmd_children[0], "上キーで「防御」→「攻撃」へ移動する")
	await _simulate_action_press_bt(ui, "ui_accept")
	_assert_eq_str(str(ui.get("_command_menu_mode")), "target", "決定キーで「攻撃」を実行して対象選択へ遷移する")
	await _simulate_action_press_bt(ui, "ui_cancel")
	_assert_eq_str(str(ui.get("_command_menu_mode")), "main", "キャンセルでメインコマンドへ戻る")

	atk_btn = _find_button_by_prefix(cmd_box, "攻撃")
	atk_btn.pressed.emit()
	await process_frame
	_assert_eq_str(str(ui.get("_command_menu_mode")), "target", "攻撃押下で対象リスト選択モードへ遷移する")
	var atk_tgt_btns: Array = target_list.get_buttons()
	_assert_eq_int(int(target_list.get_cursor_index()), 0, "攻撃対象選択でも開いた直後に先頭対象0へ初期フォーカスされる")
	await _simulate_mouse_click(ui, atk_tgt_btns[0] as Button)
	await process_frame
	_assert_true(int(ui.get("_active_player_id")) < 0 or not ui.get("command_panel").visible, "選択済み攻撃対象をクリックすると攻撃が実行される")

	ui.queue_free()
	await process_frame


func _simulate_action_press_bt(ui: Node, action_name: String) -> void:
	var vp := ui.get_viewport()
	var down := InputEventAction.new()
	down.action = action_name
	down.pressed = true
	vp.push_input(down, true)
	await process_frame
	var up := InputEventAction.new()
	up.action = action_name
	up.pressed = false
	vp.push_input(up, true)
	await process_frame


func _simulate_mouse_click(ui: Node, ctrl: Control) -> void:
	var vp := ui.get_viewport()
	var center := ctrl.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = center
	motion.global_position = center
	vp.push_input(motion, true)

	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.button_mask = MOUSE_BUTTON_MASK_LEFT
	down.pressed = true
	down.position = center
	down.global_position = center
	vp.push_input(down, true)

	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.button_mask = 0
	up.pressed = false
	up.position = center
	up.global_position = center
	vp.push_input(up, true)
	await process_frame
