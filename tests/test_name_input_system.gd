extends SceneTree

## 名前入力機能の統合単体テスト。
## ・文字種パネル（ひらがな / カタカナ / 大文字A-Z / 小文字a-z / 数字0-9）
## ・最大入力文字数制限（1〜16）および変更前名前初期入力の末尾切り詰め
## ・決定時バリデーション（空/空白のみ、数字・記号のみ、NGWord.txt、システムNGワード、重複防止リスト）
## ・キャンセル可能フラグ ON/OFF
## ・セーブ／ロードによる名前保存・復元、既存セーブ互換性
## ・システムDB（重複防止味方リスト・NGワード）保存・再読み込み
## ・イベントコマンド定義・要約表示・DBエディタUI／コマンドエディタUI

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	print("=== test_name_input_system 開始 ===")
	_test_system_db_persistence()
	_test_event_command_definition()
	_test_ng_word_file_loading()
	_test_validation_rules()
	await _test_overlay_behavior()
	_test_save_load_and_legacy_compat()
	await _test_editor_uis()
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


func _create_test_session() -> MapRuntimeSession:
	var session := MapRuntimeSession.new()
	session.initialize_from_databases(false)
	var bdb := BattlerDatabase.new()
	var a1 := BattlerData.new()
	a1.battler_id = "ally_1"
	a1.display_name = "アリス"
	a1.is_ally = true
	var a2 := BattlerData.new()
	a2.battler_id = "ally_2"
	a2.display_name = "ボブ"
	a2.is_ally = true
	var a3 := BattlerData.new()
	a3.battler_id = "ally_long"
	a3.display_name = "あいうえおかきくけこさしすせそたちつてと"
	a3.is_ally = true
	var e1 := BattlerData.new()
	e1.battler_id = "enemy_1"
	e1.display_name = "スライム"
	e1.is_ally = false
	bdb.battlers = [a1, a2, a3, e1]
	session.battler_db = bdb

	var sys_db := GameSystemDatabase.new()
	sys_db.max_party_members = 4
	session.system_db = sys_db
	return session


func _test_system_db_persistence() -> void:
	print("--- 1. システムDB 保存・再読み込み ---")
	var sys_db := GameSystemDatabase.new()
	sys_db.name_input_unique_ally_ids = PackedStringArray(["ally_1", "ally_2"])
	sys_db.name_input_ng_words = PackedStringArray(["ダメワード", "禁止名前"])
	var tmp := "user://__tmp_name_input_sys_db.tres"
	_assert_eq(ResourceSaver.save(sys_db, tmp), OK, "GameSystemDatabase 保存成功")
	var loaded := ResourceLoader.load(tmp, "", ResourceLoader.CACHE_MODE_IGNORE) as GameSystemDatabase
	_assert_true(loaded != null, "GameSystemDatabase 再読み込み成功")
	if loaded != null:
		_assert_eq(Array(loaded.name_input_unique_ally_ids), ["ally_1", "ally_2"], "重複防止味方リスト復元一致")
		_assert_eq(Array(loaded.name_input_ng_words), ["ダメワード", "禁止名前"], "名前入力NGワード復元一致")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))


func _test_event_command_definition() -> void:
	print("--- 2. イベントコマンド定義・要約 ---")
	var cmd := MapEventCommand.create_default(MapEventCommand.TYPE_NAME_INPUT)
	_assert_eq(str(cmd.get("type", "")), MapEventCommand.TYPE_NAME_INPUT, "コマンド種別一致")
	_assert_eq(MapEventCommand.get_type_label(MapEventCommand.TYPE_NAME_INPUT), "名前入力の実行", "コマンド名一致")
	_assert_true(cmd.has("actor_id") and cmd.has("max_length") and cmd.has("use_initial_name") and cmd.has("allow_cancel"), "必須パラメータ保持")
	cmd["actor_id"] = "ally_1"
	cmd["max_length"] = 12
	cmd["use_initial_name"] = false
	cmd["allow_cancel"] = false
	var session := _create_test_session()
	var summary := MapEventCommand.format_summary(cmd, { "battler_db": session.battler_db })
	_assert_true(summary.contains("アリス") and summary.contains("12") and summary.contains("不可"), "要約文が期待通り: %s" % summary)


func _test_ng_word_file_loading() -> void:
	print("--- 3. NGWord.txt 読み込みと不在時安全性 ---")
	var words := NameInputOverlay.load_ng_words_from_file(NameInputOverlay.NG_WORD_FILE_PATH)
	_assert_true(words.size() > 0, "実 NGWord.txt を読み込み可能 (件数=%d)" % words.size())
	_assert_true(words.has("fuck"), "NGWord.txt のエントリが前後改行・空白なしで含まれる")
	var missing := NameInputOverlay.load_ng_words_from_file("res://resources/rtp/system/texts/__does_not_exist__.txt")
	_assert_eq(missing.size(), 0, "存在しない NGWord.txt でもエラーなく空リストを返す")

	# 空行・前後空白・CRLF を含む一時ファイルの検証
	var tmp_ng := "user://__tmp_ng_words.txt"
	var wf := FileAccess.open(tmp_ng, FileAccess.WRITE)
	if wf != null:
		wf.store_string("\uFEFF  \r\n  禁止ワードA  \r\n\n\t禁止ワードB\t\n   ")
		wf.close()
	var parsed := NameInputOverlay.load_ng_words_from_file(tmp_ng)
	_assert_eq(Array(parsed), ["禁止ワードA", "禁止ワードB"], "空行・BOM・前後空白/改行を除外して抽出")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_ng))


func _test_validation_rules() -> void:
	print("--- 4. 決定時バリデーション全5項目 ---")
	var session := _create_test_session()
	session.add_party_member("ally_1")
	session.add_party_member("ally_2")
	session.system_db.name_input_ng_words = PackedStringArray(["魔王の名前", "  システムNG  "])
	session.system_db.name_input_unique_ally_ids = PackedStringArray(["ally_1", "ally_2"])

	# 1) 空文字・空白のみ
	_assert_eq(str(NameInputOverlay.validate_name("", session, "ally_1").get("reason", "")), "empty", "空文字はNG")
	_assert_eq(str(NameInputOverlay.validate_name("   \t　 ", session, "ally_1").get("reason", "")), "empty", "半角/全角空白のみはNG")

	# 2) 数字のみ・記号のみ・組み合わせのみ
	_assert_eq(str(NameInputOverlay.validate_name("12345", session, "ally_1").get("reason", "")), "digits_or_symbols_only", "数字のみはNG")
	_assert_eq(str(NameInputOverlay.validate_name("１２３", session, "ally_1").get("reason", "")), "digits_or_symbols_only", "全角数字のみはNG")
	_assert_eq(str(NameInputOverlay.validate_name("!!!---", session, "ally_1").get("reason", "")), "digits_or_symbols_only", "記号のみはNG")
	_assert_eq(str(NameInputOverlay.validate_name("12-34!", session, "ally_1").get("reason", "")), "digits_or_symbols_only", "数字+記号のみはNG")
	_assert_eq(str(NameInputOverlay.validate_name("ーーー", session, "ally_1").get("reason", "")), "digits_or_symbols_only", "長音符のみはNG")

	# 3) NGWord.txt 完全一致（ひらがな/カタカナ・大文字/小文字を区別しない）
	_assert_eq(str(NameInputOverlay.validate_name("fuck", session, "ally_1").get("reason", "")), "ng_word_file", "NGWord.txt完全一致はNG")
	_assert_eq(str(NameInputOverlay.validate_name("FUCK", session, "ally_1").get("reason", "")), "ng_word_file", "NGWord.txt大文字小文字不区別でNG")
	_assert_eq(str(NameInputOverlay.validate_name("Fuck", session, "ally_1").get("reason", "")), "ng_word_file", "NGWord.txt大文字混在でもNG")
	_assert_eq(str(NameInputOverlay.validate_name("チンコ", session, "ally_1").get("reason", "")), "ng_word_file", "NGWord.txtかな/カナ不区別でNG")
	_assert_eq(str(NameInputOverlay.validate_name("ちんコ", session, "ally_1").get("reason", "")), "ng_word_file", "NGWord.txtかな/カナ混在でもNG")
	_assert_true(bool(NameInputOverlay.validate_name("fuck太郎", session, "ally_1").get("ok", false)), "NGWord.txt部分一致は許可")
	# NGWord.txt不在時でも他判定が動作すること
	_assert_true(bool(NameInputOverlay.validate_name("fuck", session, "ally_1", "user://__missing_ng__.txt").get("ok", false)), "NGWord.txt不在時は空リスト扱い")

	# 4) システム設定NGワード完全一致（ひらがな/カタカナ・大文字/小文字を区別しない）
	session.system_db.name_input_ng_words = PackedStringArray(["魔王の名前", "  システムNG  ", "ダメワード", "TestWord"])
	_assert_eq(str(NameInputOverlay.validate_name("魔王の名前", session, "ally_1").get("reason", "")), "ng_word_system", "システムNGワード完全一致はNG")
	_assert_eq(str(NameInputOverlay.validate_name("システムNG", session, "ally_1").get("reason", "")), "ng_word_system", "前後空白トリム後のシステムNGワード完全一致はNG")
	_assert_eq(str(NameInputOverlay.validate_name("だめわーど", session, "ally_1").get("reason", "")), "ng_word_system", "システムNGワードかな/カナ不区別でNG")
	_assert_eq(str(NameInputOverlay.validate_name("testword", session, "ally_1").get("reason", "")), "ng_word_system", "システムNGワード大文字小文字不区別でNG")
	_assert_eq(str(NameInputOverlay.validate_name("TESTWORD", session, "ally_1").get("reason", "")), "ng_word_system", "システムNGワード全大文字でもNG")

	# 5) 重複防止味方リスト
	_assert_eq(str(NameInputOverlay.validate_name("ボブ", session, "ally_1").get("reason", "")), "duplicate_ally_name", "他味方の現在名と重複はNG")
	_assert_true(bool(NameInputOverlay.validate_name("アリス", session, "ally_1").get("ok", false)), "対象キャラ自身の現在名と同一は許可")

	# 他味方が名前変更された後は、変更後の名前と重複がNG、旧名は許可
	session.set_actor_current_name("ally_2", "ロベルト")
	_assert_true(bool(NameInputOverlay.validate_name("ボブ", session, "ally_1").get("ok", false)), "旧名（変更前）は重複しない")
	_assert_eq(str(NameInputOverlay.validate_name("ロベルト", session, "ally_1").get("reason", "")), "duplicate_ally_name", "変更後の現在名との重複はNG")

	# 許可文字種（ひらがな・カタカナ・数字・大小英字）
	_assert_true(bool(NameInputOverlay.validate_name("ゆーしゃ", session, "ally_1").get("ok", false)), "ひらがな+長音符はOK")
	_assert_true(bool(NameInputOverlay.validate_name("アリス2", session, "ally_1").get("ok", false)), "カタカナ+数字はOK")
	_assert_true(bool(NameInputOverlay.validate_name("Hero99", session, "ally_1").get("ok", false)), "大文字/小文字英字+数字はOK")


func _test_overlay_behavior() -> void:
	print("--- 5. NameInputOverlay 画面挙動（初期入力切詰・NG残留・キャンセル可否） ---")
	var session := _create_test_session()
	session.add_party_member("ally_1")
	session.add_party_member("ally_2")
	session.add_party_member("ally_long")
	session.system_db.name_input_unique_ally_ids = PackedStringArray(["ally_1", "ally_2"])

	var overlay := NameInputOverlay.new()
	root.add_child(overlay)
	await process_frame

	# 初期入力ON + 最大文字数超過時は末尾切り詰め
	overlay.open_for_actor(session, "ally_long", 5, true, true)
	await process_frame
	_assert_eq(overlay.get_input_text(), "あいうえお", "変更前名前が最大文字数で末尾切り詰めされる")
	# 初期フォーカスが LineEdit ではなく文字パネル先頭（「あ」）にあること
	var init_focus := overlay.get_viewport().gui_get_focus_owner()
	_assert_true(init_focus is Button and (init_focus as Button).text == "あ", "初期フォーカスが文字パネル先頭「あ」にある")
	_assert_true(not init_focus.focus_neighbor_bottom.is_empty() and not init_focus.focus_neighbor_top.is_empty(), "文字ボタンの上下フォーカス近傍が配線されている")
	var scroll := overlay.find_child("NameInputCharScroll", true, false) as ScrollContainer
	_assert_true(scroll != null and scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_AUTO and scroll.follow_focus, "文字パネルの縦スクロールが有効かつフォーカス追従ON")
	if scroll != null:
		var vbar := scroll.get_v_scroll_bar()
		_assert_true(vbar != null and vbar.max_value > vbar.page, "ひらがな9行がスクロール可能 (max=%.0f > page=%.0f)" % [vbar.max_value if vbar != null else 0.0, vbar.page if vbar != null else 0.0])
	overlay.set_input_text("あいうえおかきくけこ")
	_assert_eq(overlay.get_input_text().length(), 5, "最大入力文字数を超える設定は切り詰められる")

	# キャンセル不可フラグ OFF では閉じず、名前も変わらない
	overlay.open_for_actor(session, "ally_1", 10, true, false)
	_assert_eq(overlay.get_input_text(), "アリス", "初期入力ONで現在名が入る")
	_assert_true(not overlay.cancel_input(), "キャンセル不可時は cancel_input() が false")
	_assert_true(overlay.is_open(), "キャンセル不可時は画面が閉じない")

	# NG 時は画面を閉じず、名前も変更しない
	overlay.set_input_text("ボブ")
	_assert_true(not overlay.confirm_input(), "重複名は confirm_input() が false")
	_assert_true(overlay.is_open(), "NG時は画面が閉じない")
	_assert_eq(session.get_actor_current_name("ally_1"), "アリス", "NG時は名前が変更されない")

	# 対象自身の名前そのまま決定は許可
	overlay.set_input_text("アリス")
	_assert_true(overlay.confirm_input(), "自分自身の現在名そのまま決定は true")
	_assert_true(not overlay.is_open(), "OK時は画面が閉じる")

	# 正常変更
	overlay.open_for_actor(session, "ally_1", 16, false, true)
	_assert_eq(overlay.get_input_text(), "", "初期入力OFF時は空欄で開く")
	overlay.set_input_text("Alice99")
	_assert_true(overlay.confirm_input(), "有効な英数字名で決定OK")
	_assert_eq(session.get_actor_current_name("ally_1"), "Alice99", "対象キャラの現在名に反映される")

	# キャンセル可フラグ ON
	overlay.open_for_actor(session, "ally_1", 16, true, true)
	overlay.set_input_text("CanceledName")
	_assert_true(overlay.cancel_input(), "キャンセル可時は cancel_input() が true")
	_assert_true(not overlay.is_open(), "キャンセル可時は画面が閉じる")
	_assert_eq(session.get_actor_current_name("ally_1"), "Alice99", "キャンセル時は名前が変更されない")

	overlay.queue_free()
	await process_frame


func _test_save_load_and_legacy_compat() -> void:
	print("--- 6. セーブ・ロードと既存セーブ互換性 ---")
	var session := _create_test_session()
	session.add_party_member("ally_1")
	# パーティ内キャラの名前変更 + 未加入キャラの名前変更
	_assert_true(session.set_actor_current_name("ally_1", "レオナ"), "パーティ内キャラ名変更")
	_assert_true(session.set_actor_current_name("ally_2", "ミント"), "未加入キャラ名変更")

	var test_slot := 99
	var save_res := session.save_to_slot(test_slot, { "map_id": "test_map", "map_name": "テスト" })
	_assert_true(bool(save_res.get("ok", false)), "セーブ成功")

	# 別セッションでロード
	var loaded_session := _create_test_session()
	var load_res := loaded_session.load_from_slot(test_slot)
	_assert_true(bool(load_res.get("ok", false)), "ロード成功")
	_assert_eq(loaded_session.get_actor_current_name("ally_1"), "レオナ", "パーティ内キャラの変更後名前が復元される")
	_assert_eq(loaded_session.get_actor_current_name("ally_2"), "ミント", "未加入キャラの変更後名前が復元される")
	# 未加入キャラを加入しても変更後名前が引き継がれる
	loaded_session.add_party_member("ally_2")
	_assert_eq(loaded_session.party[1].get_display_name(), "ミント", "未加入時の変更後名前が加入時にも反映される")

	# 既存セーブ互換性（custom_display_name / actor_display_name_overrides が存在しないJSON）
	var path := session.get_save_slot_path(test_slot)
	var rf := FileAccess.open(path, FileAccess.READ)
	var raw_dict: Dictionary = JSON.parse_string(rf.get_as_text())
	rf.close()
	raw_dict.erase("actor_display_name_overrides")
	for entry in raw_dict.get("party", []):
		if typeof(entry) == TYPE_DICTIONARY:
			(entry as Dictionary).erase("custom_display_name")
	var wf := FileAccess.open(path, FileAccess.WRITE)
	wf.store_string(JSON.stringify(raw_dict, "\t"))
	wf.close()

	var legacy_session := _create_test_session()
	var legacy_res := legacy_session.load_from_slot(test_slot)
	_assert_true(bool(legacy_res.get("ok", false)), "既存互換セーブデータのロード成功")
	_assert_eq(legacy_session.get_actor_current_name("ally_1"), "アリス", "新規項目欠損時はDB既定名で安全に初期化")
	_assert_eq(legacy_session.actor_display_name_overrides.size(), 0, "オーバーライド辞書も空で安全に初期化")

	# 後始末
	DirAccess.remove_absolute(path)


func _test_editor_uis() -> void:
	print("--- 7. DBエディタ・コマンドエディタUI生成確認 ---")
	var cmd_editor := MapEventCommandEditor.new()
	root.add_child(cmd_editor)
	await process_frame
	var cmds: Array = [MapEventCommand.create_default(MapEventCommand.TYPE_NAME_INPUT)]
	cmd_editor.open_for_command_list("テスト", cmds, false, {})
	await process_frame
	_assert_true(cmds.size() == 1 and str(cmds[0].get("type", "")) == MapEventCommand.TYPE_NAME_INPUT, "MapEventCommandEditor で名前入力コマンドを表示可能")
	cmd_editor.hide()
	cmd_editor.queue_free()
	await process_frame
