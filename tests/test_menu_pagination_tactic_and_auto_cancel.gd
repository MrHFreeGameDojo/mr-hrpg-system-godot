extends SceneTree

## 依頼6の単体テスト:
## 1. マップメニュー左サイドバーの「前へ」「次へ」ページ分け（1ページ6件以下）
## 2. 作戦変更コマンド・作戦変更画面（メンバー別作戦変更・作戦変更禁止対応）
## 3. 戦闘終了時／開始時のオートバトル解除（手動入力復帰）
## 4. オートバトル中の解除（キャンセルキー / マウス左長押し / タッチ長押し）

const MAP_MENU_SCENE_PATH := "res://core/scenes/map/map_menu_scene.tscn"
const BATTLE_SCENE_PATH := "res://core/scenes/battle/battle_test_scene.tscn"

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	print("=== test_menu_pagination_tactic_and_auto_cancel 開始 ===")
	await _test_menu_pagination_and_tactic()
	await _test_tactic_save_load_persistence()
	await _test_battle_auto_cancel_and_reset()
	print("=== 完了: PASS=%d / FAIL=%d ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _assert_true(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] ", msg)
	else:
		_failed += 1
		printerr("  [FAIL] ", msg)


func _assert_eq(actual: Variant, expected: Variant, msg: String) -> void:
	_assert_true(actual == expected, "%s (actual=%s, expected=%s)" % [msg, str(actual), str(expected)])


func _make_session() -> MapRuntimeSession:
	var session := MapRuntimeSession.new()
	var sys_db := GameSystemDatabase.new()
	sys_db.show_menu_teleport_command = true
	sys_db.show_menu_enemy_encyclopedia_command = true
	sys_db.show_menu_item_encyclopedia_command = true
	sys_db.show_battle_auto_command = true
	session.system_db = sys_db

	var ally_free := BattlerData.new()
	ally_free.battler_id = "ally_free"
	ally_free.display_name = "アリス"
	ally_free.is_ally = true
	ally_free.max_hp = 120
	ally_free.max_mp = 50
	ally_free.lock_auto_tactic = false

	var ally_locked := BattlerData.new()
	ally_locked.battler_id = "ally_locked"
	ally_locked.display_name = "ボブ"
	ally_locked.is_ally = true
	ally_locked.max_hp = 150
	ally_locked.max_mp = 40
	ally_locked.lock_auto_tactic = true

	var st1 := BattlerState.new()
	st1.initialize_from_data(ally_free, 1, true)
	var st2 := BattlerState.new()
	st2.initialize_from_data(ally_locked, 2, true)
	session.party = [st1, st2]
	return session


func _count_visible_sidebar_buttons(menu: Node) -> int:
	var all_btns: Array = menu.get("_sidebar_all_buttons")
	var cnt: int = 0
	for b in all_btns:
		if b is Button and (b as Button).visible:
			cnt += 1
	return cnt


func _test_menu_pagination_and_tactic() -> void:
	print("--- 1. メニュー左サイドバーページ分け & 作戦変更画面 ---")
	var packed := load(MAP_MENU_SCENE_PATH) as PackedScene
	_assert_true(packed != null, "map_menu_scene.tscn ロード成功")
	if packed == null:
		return
	var menu := packed.instantiate() as Control
	root.add_child(menu)
	await process_frame

	var session := _make_session()
	menu.call("open_menu", session, { "map_name": "テストマップ", "player_x": 1, "player_y": 2 })
	await process_frame

	var per_page: int = int(menu.get("SIDEBAR_COMMANDS_PER_PAGE"))
	_assert_eq(per_page, 6, "1ページあたりのコマンド数が6")

	var prev_btn := menu.find_child("SidebarPrevPageButton", true, false) as Button
	var next_btn := menu.find_child("SidebarNextPageButton", true, false) as Button
	var page_lbl := menu.find_child("SidebarPageLabel", true, false) as Label
	var tactic_btn := menu.find_child("MenuTacticButton", true, false) as Button
	var tp_btn := menu.find_child("MenuTeleportButton", true, false) as Button

	_assert_true(prev_btn != null and next_btn != null and page_lbl != null, "前へ/次へ/ページ表示ラベルが存在")
	_assert_true(tactic_btn != null, "作戦変更コマンドボタン(MenuTacticButton)が存在")
	_assert_true(tactic_btn != null and tactic_btn.text == "作戦変更", "作戦変更ボタンの文言が正しい")

	var visible_p1: int = _count_visible_sidebar_buttons(menu)
	_assert_true(visible_p1 > 0 and visible_p1 <= per_page, "1ページ目の表示コマンド数が上限以下 (%d <= %d)" % [visible_p1, per_page])
	_assert_true(prev_btn != null and prev_btn.disabled, "1ページ目では「前へ」が無効")
	_assert_true(next_btn != null and not next_btn.disabled, "複数ページ時は「次へ」が有効")
	_assert_true(page_lbl != null and page_lbl.text.begins_with("1 / "), "ページラベルが 1 / N 表示")

	var first_page_btns: Array[String] = []
	for b in menu.get("_sidebar_all_buttons"):
		if b is Button and (b as Button).visible:
			first_page_btns.append((b as Button).text)

	if next_btn != null:
		next_btn.emit_signal("pressed")
		await process_frame
	var visible_p2: int = _count_visible_sidebar_buttons(menu)
	_assert_true(visible_p2 > 0 and visible_p2 <= per_page, "2ページ目の表示コマンド数が上限以下 (%d <= %d)" % [visible_p2, per_page])
	_assert_true(prev_btn != null and not prev_btn.disabled, "2ページ目では「前へ」が有効")
	_assert_true(page_lbl != null and page_lbl.text.begins_with("2 / "), "ページラベルが 2 / N 表示")

	var second_page_btns: Array[String] = []
	for b in menu.get("_sidebar_all_buttons"):
		if b is Button and (b as Button).visible:
			second_page_btns.append((b as Button).text)
	_assert_true(first_page_btns != second_page_btns, "「次へ」押下で表示コマンドが切り替わる")

	# 最終ページまで進めて「次へ」が無効になることを確認
	var total_pages: int = int(menu.call("_get_sidebar_total_pages"))
	_assert_true(total_pages >= 2, "全コマンドON時に2ページ以上へ分割 (%d)" % total_pages)
	while next_btn != null and not next_btn.disabled:
		next_btn.emit_signal("pressed")
		await process_frame
	_assert_true(next_btn != null and next_btn.disabled, "最終ページでは「次へ」が無効")
	_assert_true(page_lbl != null and page_lbl.text == "%d / %d" % [total_pages, total_pages], "最終ページのラベルが正しい")

	# 「前へ」で1ページ目へ戻せる
	while prev_btn != null and not prev_btn.disabled:
		prev_btn.emit_signal("pressed")
		await process_frame
	_assert_true(prev_btn != null and prev_btn.disabled, "「前へ」で先頭ページに戻れる")
	_assert_eq(page_lbl.text if page_lbl != null else "", "1 / %d" % total_pages, "先頭ページのラベルが 1 / N")

	# テレポート・図鑑OFFでも1ページ上限以下かつ正常ページ数
	session.system_db.show_menu_teleport_command = false
	session.system_db.show_menu_enemy_encyclopedia_command = false
	session.system_db.show_menu_item_encyclopedia_command = false
	menu.call("_refresh_sidebar")
	await process_frame
	var vis_off: int = _count_visible_sidebar_buttons(menu)
	_assert_true(vis_off > 0 and vis_off <= per_page, "追加コマンドOFF時も表示数が上限以下 (%d <= %d)" % [vis_off, per_page])
	_assert_true(tp_btn != null and not tp_btn.visible, "テレポートOFF時は非表示")

	# 別ページのセクションをフォーカスすると自動ページ切替される
	menu.call("_focus_sidebar_section_button", 5) # Section.SAVE
	await process_frame
	var save_btn: Button = menu.get("_cmd_buttons").get(5, null) as Button
	_assert_true(save_btn != null and save_btn.visible, "別ページセクションのフォーカス時に該当ページへ自動切替")

	# 作戦変更コマンド確定 → 作戦変更画面遷移
	menu.call("_focus_sidebar_section_button", 7) # Section.TACTIC
	await process_frame
	_assert_true(tactic_btn != null and tactic_btn.visible, "作戦変更ボタンのあるページが表示される")
	if tactic_btn != null:
		tactic_btn.emit_signal("pressed")
		await process_frame
	_assert_eq(int(menu.get("_current_section")), 7, "作戦変更コマンド確定で Section.TACTIC に遷移")

	var opt0 := menu.find_child("TacticOption_0", true, false) as OptionButton
	var opt1 := menu.find_child("TacticOption_1", true, false) as OptionButton
	_assert_true(opt0 != null and opt1 != null, "メンバー別の作戦OptionButtonが生成される")
	if opt0 != null:
		_assert_true(not opt0.disabled, "作戦変更可能なメンバーのOptionButtonは有効")
		_assert_eq(opt0.item_count, 5, "作戦選択肢が5種類")
		opt0.emit_signal("item_selected", 2) # 回復型
		await process_frame
		_assert_eq(session.party[0].get_auto_battle_tactic(), BattleManager.AUTO_TACTIC_HEAL, "メンバー0の作戦が回復型に更新される")
		opt0.emit_signal("item_selected", 4) # 節約型
		await process_frame
		_assert_eq(session.party[0].get_auto_battle_tactic(), BattleManager.AUTO_TACTIC_SAVE, "メンバー0の作戦が節約型に更新される")
	if opt1 != null:
		_assert_true(opt1.disabled, "作戦変更禁止メンバーのOptionButtonは無効")

	# 全員ロック時・非ロック時のフォーカスヘルパー確認
	var focused_ok: bool = bool(menu.call("_focus_tactic_initial_option"))
	_assert_true(focused_ok, "作戦変更画面で先頭の有効OptionButtonへフォーカス移動可能")
	_assert_true(opt0 != null and opt0.has_focus(), "TacticOption_0 がフォーカスを取得")

	menu.queue_free()
	await process_frame


func _test_tactic_save_load_persistence() -> void:
	print("--- 1.5. auto_battle_tactic セーブ/ロード永続化 ---")
	var session := _make_session()
	var bdb := BattlerDatabase.new()
	var allies: Array[BattlerData] = []
	for m in session.party:
		if m != null and m.get_source_data() != null:
			allies.append(m.get_source_data())
	bdb.battlers = allies
	session.battler_db = bdb

	session.party[0].set_auto_battle_tactic(BattleManager.AUTO_TACTIC_SUPPORT)
	session.party[1].set_auto_battle_tactic(BattleManager.AUTO_TACTIC_SAVE)

	var d0: Dictionary = session.call("_serialize_actor_state", session.party[0])
	var d1: Dictionary = session.call("_serialize_actor_state", session.party[1])
	_assert_eq(int(d0.get("auto_battle_tactic", -1)), BattleManager.AUTO_TACTIC_SUPPORT, "シリアライズに補助型が保存される")
	_assert_eq(int(d1.get("auto_battle_tactic", -1)), BattleManager.AUTO_TACTIC_SAVE, "シリアライズに節約型が保存される")

	var r0: BattlerState = session.call("_deserialize_actor_state", d0) as BattlerState
	var r1: BattlerState = session.call("_deserialize_actor_state", d1) as BattlerState
	_assert_true(r0 != null and r1 != null, "デシリアライズ成功")
	if r0 != null:
		_assert_eq(r0.get_auto_battle_tactic(), BattleManager.AUTO_TACTIC_SUPPORT, "デシリアライズで補助型が復元される")
	if r1 != null:
		_assert_eq(r1.get_auto_battle_tactic(), BattleManager.AUTO_TACTIC_SAVE, "デシリアライズで節約型が復元される")

	# 既存セーブ互換（auto_battle_tactic キー未記載時はバランス型）
	var legacy_dict: Dictionary = d0.duplicate(true)
	legacy_dict.erase("auto_battle_tactic")
	var r_legacy: BattlerState = session.call("_deserialize_actor_state", legacy_dict) as BattlerState
	_assert_true(r_legacy != null and r_legacy.get_auto_battle_tactic() == BattleManager.AUTO_TACTIC_BALANCED, "キー未記載の既存セーブはバランス型へフォールバック")

	# 範囲外の値は安全にクランプされる
	var oob_dict: Dictionary = d0.duplicate(true)
	oob_dict["auto_battle_tactic"] = 99
	var r_oob: BattlerState = session.call("_deserialize_actor_state", oob_dict) as BattlerState
	_assert_true(r_oob != null and r_oob.get_auto_battle_tactic() == BattleManager.AUTO_TACTIC_SAVE, "上限超過値は節約型(4)へクランプされる")


func _make_cancel_action_event() -> InputEventAction:
	var ev := InputEventAction.new()
	ev.action = "ui_cancel"
	ev.pressed = true
	return ev


func _make_mouse_left_event(pressed: bool) -> InputEventMouseButton:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = pressed
	return ev


func _make_touch_event(pressed: bool) -> InputEventScreenTouch:
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.pressed = pressed
	return ev


func _test_battle_auto_cancel_and_reset() -> void:
	print("--- 2. 戦闘オート解除（終了リセット / キャンセルキー / マウス長押し / タッチ長押し） ---")
	var packed := load(BATTLE_SCENE_PATH) as PackedScene
	_assert_true(packed != null, "battle_test_scene.tscn ロード成功")
	if packed == null:
		return
	var ui := packed.instantiate() as Control
	root.add_child(ui)
	await process_frame
	ui.visible = true

	# 1) 戦闘終了時にオート解除
	ui.set("_auto_battle_enabled", true)
	ui.set("_auto_cancel_holding", true)
	ui.set("_auto_cancel_hold_elapsed", 0.3)
	ui.call("_on_battle_finished", BattleManager.BATTLE_STATE_VICTORY)
	_assert_true(not bool(ui.get("_auto_battle_enabled")), "戦闘終了時(_on_battle_finished)にオートが解除される")
	_assert_true(not bool(ui.get("_auto_cancel_holding")), "戦闘終了時に長押し状態がリセットされる")

	# 2) テストバトル再起動時にオート解除
	ui.set("_auto_battle_enabled", true)
	ui.call("_launch_configured_test_battle")
	_assert_true(not bool(ui.get("_auto_battle_enabled")), "テストバトル開始時(_launch_configured_test_battle)にオートが解除される")

	# 3) キャンセルキーで手動入力へ戻る
	ui.set("_auto_battle_enabled", true)
	ui.call("_input", _make_cancel_action_event())
	_assert_true(not bool(ui.get("_auto_battle_enabled")), "オート中のキャンセルキー押下で手動入力に戻る")

	# 4) マウス短押しではオート解除されない
	ui.set("_auto_battle_enabled", true)
	ui.call("_input", _make_mouse_left_event(true))
	ui.call("_process", 0.2)
	ui.call("_input", _make_mouse_left_event(false))
	ui.call("_process", 0.6)
	_assert_true(bool(ui.get("_auto_battle_enabled")), "マウス左短押し(0.2s)ではオート解除されない")

	# 5) マウス左長押し(>=0.5s)で手動入力へ戻る
	ui.set("_auto_battle_enabled", true)
	ui.call("_input", _make_mouse_left_event(true))
	ui.call("_process", 0.3)
	_assert_true(bool(ui.get("_auto_battle_enabled")), "マウス左長押し途中(0.3s)ではまだオートON")
	ui.call("_process", 0.25)
	_assert_true(not bool(ui.get("_auto_battle_enabled")), "マウス左長押し(0.55s)で手動入力に戻る")

	# 6) ロングタップ（タッチ長押し >=0.5s）で手動入力へ戻る
	ui.set("_auto_battle_enabled", true)
	ui.call("_input", _make_touch_event(true))
	ui.call("_process", 0.3)
	_assert_true(bool(ui.get("_auto_battle_enabled")), "ロングタップ途中(0.3s)ではまだオートON")
	ui.call("_process", 0.25)
	_assert_true(not bool(ui.get("_auto_battle_enabled")), "ロングタップ(0.55s)で手動入力に戻る")

	ui.queue_free()
	AudioManager.stop_all_audio()
	await process_frame
	await process_frame
