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


func _initialize() -> void:
	print("=== 戦闘UIボタン残留修正 & スタッフロールライセンス表示 検証開始 ===")
	await _test_battle_ui_no_stale_return_button()
	await _test_staff_roll_appends_licenses()
	print("=== 結果: PASS=%d / FAIL=%d ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _collect_button_texts(box: Node) -> PackedStringArray:
	var out := PackedStringArray()
	for ch in box.get_children():
		if ch is Button:
			out.push_back((ch as Button).text)
	return out


func _test_battle_ui_no_stale_return_button() -> void:
	print("--- 1. 戦闘UI: 勝利/逃走後の2回目戦闘開始待機中にマップへ戻るボタンが残らないことを検証 ---")
	var packed := load("res://core/scenes/battle/battle_test_scene.tscn") as PackedScene
	_assert_true(packed != null, "battle_test_scene.tscn を読み込める")
	if packed == null:
		return

	var ui := packed.instantiate()
	ui.auto_start_test_battle = false
	root.add_child(ui)
	await process_frame

	var session := MapRuntimeSession.new()
	session.initialize_from_databases()
	_assert_true(not session.party.is_empty(), "テスト用セッションにパーティが生成されている")

	var finished_outcomes: PackedStringArray = PackedStringArray()
	ui.event_battle_finished.connect(func(outcome: String) -> void:
		finished_outcomes.push_back(outcome)
	)

	# 1回目戦闘を開始 -> 勝利終了
	ui.start_event_battle(session, PackedStringArray(["enemy_goblin"]), true, false, {})
	ui._on_battle_finished(BattleManager.BATTLE_STATE_VICTORY)
	var after_win_btns := _collect_button_texts(ui.command_buttons_box)
	_assert_true(after_win_btns.has("続ける（マップへ戻る）"), "勝利終了時に「続ける（マップへ戻る）」ボタンが表示される")

	# ボタンを押してマップへ戻る（二重呼び出し耐性も確認）
	ui._finish_event_battle_overlay()
	ui._finish_event_battle_overlay()
	_assert_eq_int(finished_outcomes.size(), 1, "_finish_event_battle_overlay() 二重呼び出しでも終了通知は1回のみ")
	_assert_eq_int(ui.command_buttons_box.get_child_count(), 0, "マップ復帰直後にコマンドボタンが空になる")
	_assert_true(ui.actor_prompt_label.text == "待機中...", "マップ復帰直後にプロンプトが「待機中...」へ戻る")

	# 2回目戦闘を ATB モード（開始直後は待機状態）で開始
	ui.start_event_battle(session, PackedStringArray(["enemy_goblin"]), true, false, {})
	# ATB モードにして即座に再開始し、コマンド入力待機中の状態を再現
	ui.controller.battle_manager.battle_mode = BattleManager.BATTLE_MODE_ATB
	ui._is_event_battle = true
	ui._on_battle_finished(BattleManager.BATTLE_STATE_VICTORY)
	ui._finish_event_battle_overlay()

	# 勝利 -> ATB開始直後（システムDBのモードに依存しないよう _on_player_command_opened 未発火状態を直接確認）
	ui.start_event_battle(session, PackedStringArray(["enemy_goblin"]), true, false, {})
	var second_btns_after_win := _collect_button_texts(ui.command_buttons_box)
	_assert_true(not second_btns_after_win.has("続ける（マップへ戻る）"), "勝利後の2回目戦闘で「続ける（マップへ戻る）」ボタンが残らない")

	# 逃走 -> 2回目戦闘（敵先手 / ATB待機想定で start_event_encounter を通らない待機状態も確認）
	ui._on_battle_finished(BattleManager.BATTLE_STATE_ESCAPED)
	var after_esc_btns := _collect_button_texts(ui.command_buttons_box)
	_assert_true(after_esc_btns.has("続ける（マップへ戻る）"), "逃走終了時に「続ける（マップへ戻る）」ボタンが表示される")
	ui._finish_event_battle_overlay()
	_assert_eq_int(ui.command_buttons_box.get_child_count(), 0, "逃走後のマップ復帰直後にコマンドボタンが空になる")

	# 逃走後に2回目戦闘を開始し、さらに ATB モードでリセット直後の待機中状態を検証
	ui.start_event_battle(session, PackedStringArray(["enemy_goblin"]), true, false, {})
	var second_btns_after_esc := _collect_button_texts(ui.command_buttons_box)
	_assert_true(not second_btns_after_esc.has("続ける（マップへ戻る）"), "逃走後の2回目戦闘で「続ける（マップへ戻る）」ボタンが残らない")

	# _finish_event_battle_overlay() を経ずに直接 start_event_battle() が呼ばれた場合でもクリアされることを検証
	ui._on_battle_finished(BattleManager.BATTLE_STATE_VICTORY)
	ui.controller.battle_manager.reset_battle()
	# 敵がいない/ATB待機など command_requested が同期発火しないケースを再現するため、先に start_event_battle の先頭クリア挙動を確認
	var orig_sys_db: GameSystemDatabase = ui.controller.battle_manager.game_system_database
	if orig_sys_db != null:
		var saved_mode := orig_sys_db.battle_mode
		orig_sys_db.battle_mode = BattleManager.BATTLE_MODE_ATB
		ui.start_event_battle(session, PackedStringArray(["enemy_goblin"]), true, false, {})
		# 注意: DatabaseStorage がファイルから再ロードするため、ボタンにマップへ戻るが含まれないことを確認
		var third_btns := _collect_button_texts(ui.command_buttons_box)
		_assert_true(not third_btns.has("続ける（マップへ戻る）"), "連続再開始時にも「続ける（マップへ戻る）」ボタンが一切残らない")
		orig_sys_db.battle_mode = saved_mode

	ui.queue_free()
	await process_frame


func _collect_label_texts_recursive(node: Node, out: Array[String], flags: Dictionary) -> void:
	for ch in node.get_children():
		if ch is RichTextLabel or ch is LinkButton:
			flags["has_link_node"] = true
		if ch is Control:
			if (ch as Control).mouse_filter != Control.MOUSE_FILTER_IGNORE:
				flags["has_non_ignore_mouse"] = true
		if ch is Label:
			out.append((ch as Label).text)
		_collect_label_texts_recursive(ch, out, flags)


func _test_staff_roll_appends_licenses() -> void:
	print("--- 2. スタッフロール: DB設定表示後に3つのライセンスファイルが順番に表示されることを検証 ---")
	var overlay := StaffRollOverlay.new()
	root.add_child(overlay)
	overlay.size = Vector2(1280, 720)
	await process_frame

	var data := StaffRollData.new()
	data.staff_roll_id = "test_ending"
	data.display_name = "TEST ENDING STAFF ROLL"
	var sec := StaffRollSectionData.new()
	sec.section_title = "制作"
	var item := StaffRollItemData.new()
	item.site_name = "Test Studio"
	item.person_name = "Mr.H"
	item.url = "https://example.com"
	item.notes = "テスト備考行1\nテスト備考行2"
	sec.items.append(item)
	data.sections.append(sec)

	overlay.play_staff_roll(data, 60.0, StaffRollOverlay.SkipMode.FAST_FORWARD, 2.5)
	await process_frame
	await process_frame
	await process_frame

	var texts: Array[String] = []
	var flags := { "has_link_node": false, "has_non_ignore_mouse": false }
	_collect_label_texts_recursive(overlay._content_box, texts, flags)

	var idx_db_title := -1
	var idx_db_notes := -1
	var idx_lic_header := -1
	var idx_mrh := -1
	var idx_mplus := -1
	var idx_mit := -1

	for i in range(texts.size()):
		var t := texts[i]
		if t == "TEST ENDING STAFF ROLL":
			idx_db_title = i
		elif t.contains("テスト備考行1"):
			idx_db_notes = i
		elif t == "— LICENSES —":
			idx_lic_header = i
		elif t.contains("MrHRPGSystem LICENSE") and t.contains("魔王魂"):
			idx_mrh = i
		elif t.contains("Mplus FONT LICENSE") and t.contains("SIL OPEN FONT LICENSE Version 1.1"):
			idx_mplus = i
		elif t.contains("This game uses Godot Engine") and t.contains("THE SOFTWARE IS PROVIDED"):
			idx_mit = i

	_assert_true(idx_db_title >= 0, "DB設定のスタッフロールタイトルが表示される")
	_assert_true(idx_db_notes > idx_db_title, "DB設定のクレジット備考がタイトルの後に表示される")
	_assert_true(idx_lic_header > idx_db_notes, "ライセンス見出しがDB設定の表示終了後に配置される")
	_assert_true(idx_mrh > idx_lic_header, "MrHRPGSystem_License.txt の全文がライセンス見出しの後に配置される")
	_assert_true(idx_mplus > idx_mrh, "Mplus_OFL.txt の全文が MrHRPGSystem_License.txt の後に配置される")
	_assert_true(idx_mit > idx_mplus, "MIT_License.txt の全文が Mplus_OFL.txt の後に配置される")
	_assert_true(not flags["has_link_node"], "RichTextLabel や LinkButton は使用されていない")
	_assert_true(not flags["has_non_ignore_mouse"], "全テキストノードが MOUSE_FILTER_IGNORE である")
	_assert_true(overlay._scroll_ready, "2フレーム後に _scroll_ready が true になっている")
	var content_h := maxf(overlay._content_box.size.y, overlay._content_box.get_combined_minimum_size().y)
	_assert_true(content_h > 2000.0, "ライセンス全文を含むコンテンツ高さが十分確保されている (h=%.1f)" % content_h)

	# 2回目再生（data == null フォールバック時でも3ライセンスが表示され、重複しないこと）
	overlay._finish_immediately()
	overlay.play_staff_roll(null, 60.0, StaffRollOverlay.SkipMode.FADE_OUT_SKIP, 2.0)
	await process_frame
	await process_frame
	await process_frame

	var texts2: Array[String] = []
	var flags2 := { "has_link_node": false, "has_non_ignore_mouse": false }
	_collect_label_texts_recursive(overlay._content_box, texts2, flags2)
	var mrh_count := 0
	var mplus_count := 0
	var mit_count := 0
	for t in texts2:
		if t.contains("MrHRPGSystem LICENSE"):
			mrh_count += 1
		if t.contains("Mplus FONT LICENSE"):
			mplus_count += 1
		if t.contains("This game uses Godot Engine"):
			mit_count += 1
	_assert_eq_int(mrh_count, 1, "2回目再生(data=null)で MrHRPGSystem_License.txt が重複せず1回表示される")
	_assert_eq_int(mplus_count, 1, "2回目再生(data=null)で Mplus_OFL.txt が重複せず1回表示される")
	_assert_eq_int(mit_count, 1, "2回目再生(data=null)で MIT_License.txt が重複せず1回表示される")

	overlay.queue_free()
	await process_frame
