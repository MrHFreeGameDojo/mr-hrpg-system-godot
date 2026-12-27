extends SceneTree

## システム設定「ショップ音」・選択肢効果音・ショップ画面（3段階フォーカス／ページ分け／36x36アイコン／SE）検証テスト。

var _failures: Array[String] = []
var _passed: int = 0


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


func _make_test_audio_stream() -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = 8000
	wav.stereo = false
	var bytes := PackedByteArray()
	bytes.resize(160)
	bytes.fill(0)
	wav.data = bytes
	return wav


func _make_test_se_db() -> AudioDatabase:
	var real_se_db := DatabaseStorage.load_audio_database(DatabaseStorage.AUDIO_CATEGORY_SE)
	var sample_path := ""
	if real_se_db != null and not real_se_db.entries.is_empty():
		for re: AudioEntryData in real_se_db.entries:
			if re != null and not re.file_path.strip_edges().is_empty():
				sample_path = re.file_path
				break
	if sample_path.is_empty():
		# フォールバック：標準 RTP 内の SE ディレクトリから .ogg を1件探す
		var dir := DirAccess.open("res://resources/rtp/standard/audio/se")
		if dir != null:
			dir.list_dir_begin()
			var f := dir.get_next()
			while not f.is_empty():
				if not dir.current_is_dir() and f.to_lower().ends_with(".ogg"):
					sample_path = "res://resources/rtp/standard/audio/se/" + f
					break
				f = dir.get_next()
			dir.list_dir_end()

	var se_db := AudioDatabase.new()
	var ids := [
		["se_cursor", "Cursor"],
		["se_ok", "OK"],
		["se_cancel", "Cancel"],
		["se_buzzer", "Buzzer"],
		["se_shop", "Shop"],
	]
	var arr: Array[AudioEntryData] = []
	for pair in ids:
		var e := AudioEntryData.new()
		e.audio_id = str(pair[0])
		e.display_name = str(pair[1])
		e.volume = 100
		e.frequency = 100
		e.file_path = sample_path
		arr.append(e)
	se_db.entries = arr
	return se_db


func _prepare_dummy_wav_files() -> PackedStringArray:
	return PackedStringArray()


func _make_test_sys_db() -> GameSystemDatabase:
	var sys_db := GameSystemDatabase.new()
	sys_db.cursor_se_id = "se_cursor"
	sys_db.ok_se_id = "se_ok"
	sys_db.cancel_se_id = "se_cancel"
	sys_db.buzzer_se_id = "se_buzzer"
	sys_db.shop_se_id = "se_shop"
	return sys_db


func _send_cancel_event(target_node: Node) -> void:
	var ev := InputEventKey.new()
	ev.keycode = KEY_ESCAPE
	ev.physical_keycode = KEY_ESCAPE
	ev.pressed = true
	if target_node.has_method("_unhandled_input"):
		target_node.call("_unhandled_input", ev)


func _send_key_press_to_input(target_node: Node, keycode: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = keycode
	ev.physical_keycode = keycode
	ev.pressed = true
	if target_node.has_method("_input"):
		target_node.call("_input", ev)


func _run_all() -> void:
	var dummy_files := _prepare_dummy_wav_files()
	var am := AudioManager.ensure_instance()
	await process_frame
	var prev_sys_db: GameSystemDatabase = am._cached_system_db
	var prev_sys_loaded: bool = am._system_db_loaded
	var prev_se_db: AudioDatabase = am._cached_dbs.get(DatabaseStorage.AUDIO_CATEGORY_SE, null) as AudioDatabase
	AudioManager.reset_system_se_debounce()

	# 1. GameSystemDatabase.shop_se_id 既定値・保存・読み込み・AudioManager 確認
	var default_sys := GameSystemDatabase.new()
	_assert_eq(default_sys.shop_se_id, "", "GameSystemDatabase.shop_se_id の既定値は空文字")

	var test_sys := _make_test_sys_db()
	var test_se_db := _make_test_se_db()
	am._cached_system_db = test_sys
	am._system_db_loaded = true
	am._cached_dbs[DatabaseStorage.AUDIO_CATEGORY_SE] = test_se_db
	var save_path := "user://__test_system_shop_se.tres"
	var err := ResourceSaver.save(test_sys, save_path)
	_assert_eq(err, OK, "shop_se_id を含む GameSystemDatabase を保存できる")
	var loaded_sys := ResourceLoader.load(save_path) as GameSystemDatabase
	_assert_true(loaded_sys != null, "保存した GameSystemDatabase を再読み込みできる")
	if loaded_sys != null:
		_assert_eq(loaded_sys.shop_se_id, "se_shop", "再読み込み後も shop_se_id が維持される")
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)

	_assert_eq(AudioManager.get_system_se_id(AudioManager.SYSTEM_SE_KIND_SHOP, test_sys), "se_shop", "AudioManager.get_system_se_id('shop') が shop_se_id を返す")
	AudioManager.reset_system_se_debounce()
	var shop_played := AudioManager.play_system_shop(test_sys, test_se_db)
	_assert_true(shop_played, "AudioManager.play_system_shop() がショップSEを再生できる")
	_assert_eq(AudioManager.ensure_instance()._last_system_se_kind, "shop", "再生されたSE種別が 'shop'")

	# 2. DBエディタのシステム設定タブに「ショップ音」が存在すること
	var ed_ps := load("res://editor/scenes/database_editor_scene.tscn") as PackedScene
	var ed := ed_ps.instantiate()
	root.add_child(ed)
	await process_frame
	await process_frame
	var main_tabs: TabContainer = ed.get_node("MarginContainer/RootVBox/MainTabs")
	for i in range(main_tabs.get_tab_count()):
		if main_tabs.get_tab_title(i) == "システムDB":
			main_tabs.current_tab = i
			break
	await process_frame
	var found_shop_se_label := false
	for lbl in ed._system_detail_box.find_children("*", "Label", true, false):
		if (lbl as Label).text == "ショップ音":
			found_shop_se_label = true
			break
	_assert_true(found_shop_se_label, "DBエディタのシステム設定に「ショップ音」ラベルが存在する")
	ed.queue_free()
	await process_frame

	# 3. テスト用セッション作成（商品12件＋売却可能アイテム1種）
	var session := MapRuntimeSession.new()
	session.system_db = test_sys
	session.se_db = test_se_db
	session.skill_db = SkillDatabase.new()
	session.equipment_db = EquipmentDatabase.new()
	session.icon_set_db = IconSetDatabase.new()
	session.gold = 5000
	var skills: Array[SkillData] = []
	for i in range(12):
		var sk := SkillData.new()
		sk.skill_id = "item_%02d" % i
		sk.display_name = "テスト道具%02d" % i
		sk.description = "テスト用説明 %d" % i
		sk.action_type = BattleAction.ACTION_TYPE_ITEM
		sk.price = 100 + i * 10
		skills.append(sk)
	session.skill_db.skills = skills
	session.inventory_items["item_00"] = 5

	# 4. イベントコマンド「選択肢」の効果音テスト
	var runner := MapEventRunner.new()
	runner._active_session = session
	root.add_child(runner)
	await process_frame

	var picked_holder := { "val": -999 }
	var run_choice_task := func(cancel_t: int) -> void:
		picked_holder["val"] = await runner._show_choices_and_wait("どれを選ぶ？", ["A", "B", "C"], cancel_t, session, "")

	AudioManager.reset_system_se_debounce()
	run_choice_task.call(-2)
	await process_frame

	var choice_btns := runner._choice_buttons_box.get_children()
	_assert_eq(choice_btns.size(), 3, "選択肢ボタンが3つ生成されている")
	_assert_eq(AudioManager.ensure_instance()._last_system_se_kind, "", "選択肢表示直後の初回フォーカスではカーソルSEが鳴らない")

	# キー移動で2番目のボタンへフォーカス移動 → カーソルSE
	_send_key_press_to_input(runner, KEY_DOWN)
	AudioManager.reset_system_se_debounce()
	(choice_btns[1] as Button).grab_focus()
	await process_frame
	_assert_eq(AudioManager.ensure_instance()._last_system_se_kind, "cursor", "選択肢のカーソル移動でカーソル音が鳴る")

	# 決定（pressed） → 決定SE
	AudioManager.reset_system_se_debounce()
	(choice_btns[1] as Button).pressed.emit()
	await process_frame
	_assert_eq(AudioManager.ensure_instance()._last_system_se_kind, "ok", "選択肢の決定で決定音が鳴る")
	_assert_eq(int(picked_holder["val"]), 1, "選択肢の戻り値が選択インデックス(1)になる")

	# キャンセル → キャンセルSE
	AudioManager.reset_system_se_debounce()
	run_choice_task.call(-2)
	await process_frame
	AudioManager.reset_system_se_debounce()
	_send_cancel_event(runner)
	await process_frame
	_assert_eq(AudioManager.ensure_instance()._last_system_se_kind, "cancel", "選択肢のキャンセルでキャンセル音が鳴る")
	_assert_eq(int(picked_holder["val"]), -2, "選択肢キャンセル時の戻り値が -2 になる")

	runner.queue_free()
	await process_frame

	# 5. ショップ画面のフォーカス遷移・ページ分け・アイコン・効果音テスト
	var shop_ps := load("res://core/scenes/map/map_shop_scene.tscn") as PackedScene
	var shop := shop_ps.instantiate() as MapShopScene
	root.add_child(shop)
	await process_frame

	var goods: Array[Dictionary] = []
	for i in range(12):
		goods.append({ "kind": "item", "id": "item_%02d" % i, "use_custom_price": false })

	AudioManager.reset_system_se_debounce()
	shop.open_shop(session, { "shop_name": "SE検証屋", "purchase_only": false, "goods": goods })
	await process_frame

	_assert_eq(shop.get_focus_phase(), MapShopScene.ShopFocusPhase.COMMAND, "ショップ起動直後は COMMAND フェーズ")
	_assert_eq(root.gui_get_focus_owner(), shop._buy_tab_btn, "ショップ起動直後は「購入する」にフォーカスがある")

	# (A) コマンド間カーソル移動 → カーソルSE
	_send_key_press_to_input(shop, KEY_RIGHT)
	AudioManager.reset_system_se_debounce()
	shop._sell_tab_btn.grab_focus()
	await process_frame
	_assert_eq(AudioManager.ensure_instance()._last_system_se_kind, "cursor", "ショップのコマンド移動でカーソル音が鳴る")

	# 「購入する」へ戻り決定 → 決定音 + LIST フェーズへ移動
	shop._buy_tab_btn.grab_focus()
	await process_frame
	AudioManager.reset_system_se_debounce()
	shop._buy_tab_btn.pressed.emit()
	await process_frame
	_assert_eq(AudioManager.ensure_instance()._last_system_se_kind, "ok", "「購入する」決定時に決定音が鳴る")
	_assert_eq(shop.get_focus_phase(), MapShopScene.ShopFocusPhase.LIST, "「購入する」決定後は LIST フェーズへ移動")

	# (B) ページ分け & 36x36アイコン確認
	var lv := shop.get_list_view()
	_assert_true(lv != null, "ショップ左ペインに PagedSkillItemListView が配置されている")
	if lv != null:
		_assert_eq(lv.icon_size, 36, "ショップ一覧アイコンサイズが 36x36（24x24の150%）")
		_assert_true(lv.get_total_pages() >= 2, "商品12件でページ数が2以上になる")
		_assert_eq(lv.prev_btn.text, "前へ", "「前へ」ボタンが存在する")
		_assert_eq(lv.next_btn.text, "次へ", "「次へ」ボタンが存在する")
		var first_slot_btn := lv.slot_buttons[0]
		var icon_rect := first_slot_btn.get_meta("icon_rect") as TextureRect
		var text_ctrl := first_slot_btn.get_meta("text_ctrl") as Control
		_assert_true(icon_rect != null and icon_rect.custom_minimum_size == Vector2(36, 36), "各スロットに 36x36 アイコン表示領域がある")
		_assert_true(text_ctrl != null and text_ctrl.get_script().resource_path.ends_with("battle_fitted_text_label.gd"), "項目名に X軸縮小対応の _BattleFittedTextLabel が使われている")

		# ページ送り動作確認
		lv.change_page(1)
		await process_frame
		_assert_eq(lv.get_current_page(), 1, "「次へ」操作で2ページ目へ遷移できる")
		lv.change_page(-1)
		await process_frame
		_assert_eq(lv.get_current_page(), 0, "「前へ」操作で1ページ目へ戻れる")

		# 左ペイン内に ScrollContainer がないこと
		var left_scrolls := lv.find_children("*", "ScrollContainer", true, false)
		_assert_eq(left_scrolls.size(), 0, "ショップ商品一覧に ScrollContainer が使われていない")

		# LIST フェーズで方向キー漏れ出し防止（左右ロック & 他階層 FOCUS_CLICK）が効いていること
		var slot0 := lv.slot_buttons[0]
		_assert_eq(slot0.focus_neighbor_left, slot0.get_path_to(slot0), "LIST 先頭スロットの左隣が自己ロックされている")
		_assert_eq(slot0.focus_neighbor_right, slot0.get_path_to(slot0), "LIST 先頭スロットの右隣が自己ロックされている")
		_assert_eq(slot0.focus_neighbor_top, slot0.get_path_to(slot0), "LIST 先頭スロットの上隣が自己ロックされている")
		_assert_eq(shop._buy_tab_btn.focus_mode, Control.FOCUS_CLICK, "LIST 中は COMMAND ボタンが FOCUS_CLICK になっている")
		var detail_exec_in_list := shop.get_detail_exec_button()
		_assert_eq(detail_exec_in_list.focus_mode, Control.FOCUS_CLICK, "LIST 中は確定ボタンが FOCUS_CLICK になっている")

		# 右キーを押しても個数調整・確定ウィンドウへ移動しないこと
		lv.set_cursor_slot(0, true)
		await process_frame
		var right_ev := InputEventKey.new()
		right_ev.keycode = KEY_RIGHT
		right_ev.physical_keycode = KEY_RIGHT
		right_ev.pressed = true
		root.push_input(right_ev)
		await process_frame
		_assert_eq(shop.get_focus_phase(), MapShopScene.ShopFocusPhase.LIST, "LIST で右キーを押しても LIST フェーズに留まる")
		_assert_eq(root.gui_get_focus_owner(), slot0, "LIST で右キーを押してもフォーカスがスロットに留まる")

		# ページ送り後も左右ロックと FOCUS_CLICK が維持されること
		lv.change_page(1)
		await process_frame
		var p2_slot0 := lv.slot_buttons[0]
		_assert_eq(p2_slot0.focus_neighbor_right, p2_slot0.get_path_to(p2_slot0), "ページ送り後も右隣が自己ロックされている")
		_assert_eq(shop.get_detail_exec_button().focus_mode, Control.FOCUS_CLICK, "ページ送り後も確定ボタンが FOCUS_CLICK のまま")
		lv.change_page(-1)
		await process_frame
		lv.set_cursor_slot(0, true)
		await process_frame

		# 項目決定 → 決定音 + DETAIL フェーズへ移動
		AudioManager.reset_system_se_debounce()
		lv.activate_current_slot()
		await process_frame
		_assert_eq(AudioManager.ensure_instance()._last_system_se_kind, "ok", "商品決定時に決定音が鳴る")
		_assert_eq(shop.get_focus_phase(), MapShopScene.ShopFocusPhase.DETAIL, "商品決定後は DETAIL フェーズへ移動")
		_assert_eq(lv.slot_buttons[0].focus_mode, Control.FOCUS_CLICK, "DETAIL 中は一覧スロットが FOCUS_CLICK になっている")
		_assert_eq(shop._buy_tab_btn.focus_mode, Control.FOCUS_CLICK, "DETAIL 中はコマンドボタンが FOCUS_CLICK になっている")

	# (C) 個数調整ボタン5種の決定音＆フォーカス維持・購入確定でショップ音
	var qty_btns := shop.get_detail_quantity_buttons()
	_assert_eq(qty_btns.size(), 5, "個数調整ボタンが5種存在する")
	var plus_one_btn: Button = qty_btns[2]
	plus_one_btn.grab_focus()
	await process_frame
	AudioManager.reset_system_se_debounce()
	plus_one_btn.pressed.emit()
	await process_frame
	_assert_eq(AudioManager.ensure_instance()._last_system_se_kind, "ok", "個数調整ボタン押下時に決定音が鳴る")
	_assert_eq(root.gui_get_focus_owner(), plus_one_btn, "個数調整ボタン押下後もフォーカスが維持される")

	var exec_btn := shop.get_detail_exec_button()
	_assert_true(exec_btn != null, "「購入する」確定ボタンが存在する")
	var gold_before := session.gold
	var cnt_before := session.get_item_count("item_00")
	AudioManager.reset_system_se_debounce()
	exec_btn.pressed.emit()
	await process_frame
	_assert_eq(AudioManager.ensure_instance()._last_system_se_kind, "shop", "購入確定時にシステム設定の「ショップ音」が鳴る")
	_assert_true(session.gold < gold_before and session.get_item_count("item_00") == cnt_before + 2, "2個購入が正常に反映される")

	# DETAIL キャンセル → キャンセル音 + LIST 復帰
	AudioManager.reset_system_se_debounce()
	_send_cancel_event(shop)
	await process_frame
	_assert_eq(AudioManager.ensure_instance()._last_system_se_kind, "cancel", "DETAIL のキャンセルでキャンセル音が鳴る")
	_assert_eq(shop.get_focus_phase(), MapShopScene.ShopFocusPhase.LIST, "DETAIL のキャンセルで LIST へフォーカス復帰")

	# LIST キャンセル → キャンセル音 + COMMAND 復帰
	AudioManager.reset_system_se_debounce()
	_send_cancel_event(shop)
	await process_frame
	_assert_eq(AudioManager.ensure_instance()._last_system_se_kind, "cancel", "LIST のキャンセルでキャンセル音が鳴る")
	_assert_eq(shop.get_focus_phase(), MapShopScene.ShopFocusPhase.COMMAND, "LIST のキャンセルで COMMAND へフォーカス復帰")

	# 売却タブ → 決定 → 売却確定でショップ音
	shop._sell_tab_btn.pressed.emit()
	await process_frame
	_assert_eq(shop.get_focus_phase(), MapShopScene.ShopFocusPhase.LIST, "「売却する」決定で LIST フェーズへ移動")

	# フェーズ変数が LIST のままでも、実際のフォーカスが DETAIL ボタンにあればキャンセルで 1 階層前の LIST へ戻ること
	shop.get_detail_exec_button().grab_focus()
	await process_frame
	AudioManager.reset_system_se_debounce()
	_send_cancel_event(shop)
	await process_frame
	_assert_eq(AudioManager.ensure_instance()._last_system_se_kind, "cancel", "実フォーカスが DETAIL 時のキャンセルでキャンセル音が鳴る")
	_assert_eq(shop.get_focus_phase(), MapShopScene.ShopFocusPhase.LIST, "実フォーカスが DETAIL 時のキャンセルで COMMAND ではなく LIST へ戻る")
	_assert_true(lv.is_focus_inside(root.gui_get_focus_owner()), "キャンセル復帰後のフォーカスが一覧ウィンドウ内にある")

	lv.activate_current_slot()
	await process_frame
	_assert_eq(shop.get_focus_phase(), MapShopScene.ShopFocusPhase.DETAIL, "売却対象決定で DETAIL フェーズへ移動")
	var sell_exec_btn := shop.get_detail_exec_button()
	AudioManager.reset_system_se_debounce()
	sell_exec_btn.pressed.emit()
	await process_frame
	_assert_eq(AudioManager.ensure_instance()._last_system_se_kind, "shop", "売却確定時にシステム設定の「ショップ音」が鳴る")

	# COMMAND キャンセル → キャンセル音 + ショップ終了
	_send_cancel_event(shop) # DETAIL -> LIST
	await process_frame
	_send_cancel_event(shop) # LIST -> COMMAND
	await process_frame
	var closed_flag := { "closed": false }
	shop.shop_closed.connect(func() -> void: closed_flag["closed"] = true)
	AudioManager.reset_system_se_debounce()
	_send_cancel_event(shop) # COMMAND -> CLOSE
	await process_frame
	_assert_eq(AudioManager.ensure_instance()._last_system_se_kind, "cancel", "COMMAND のキャンセルでキャンセル音が鳴る")
	_assert_true(bool(closed_flag["closed"]) and not shop.visible, "COMMAND のキャンセルでショップ画面が終了する")

	shop.queue_free()
	await process_frame

	am._cached_system_db = prev_sys_db
	am._system_db_loaded = prev_sys_loaded
	if prev_se_db != null:
		am._cached_dbs[DatabaseStorage.AUDIO_CATEGORY_SE] = prev_se_db
	else:
		am._cached_dbs.erase(DatabaseStorage.AUDIO_CATEGORY_SE)

	for p in dummy_files:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)

	print("=== test_shop_and_choice_se_ui RESULT: passed=%d failed=%d ===" % [_passed, _failures.size()])
	quit(0 if _failures.is_empty() else 1)
