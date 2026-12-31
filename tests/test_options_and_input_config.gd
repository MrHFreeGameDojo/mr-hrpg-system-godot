extends SceneTree

## オプション画面（タイトル／メニュー）、音量設定、キーボード＆ゲームパッドの
## キーコンフィグ制約（固定キー・許可キー一覧・重複禁止）、およびゲーム全体への入力統合の検証テスト。

var _passed: int = 0
var _failed: int = 0


func _assert_true(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % label)
	else:
		_failed += 1
		printerr("[FAIL] %s" % label)


func _assert_eq(actual: Variant, expected: Variant, label: String) -> void:
	if actual == expected:
		_passed += 1
		print("[PASS] %s (actual=%s, expected=%s)" % [label, str(actual), str(expected)])
	else:
		_failed += 1
		printerr("[FAIL] %s (actual=%s, expected=%s)" % [label, str(actual), str(expected)])


func _initialize() -> void:
	print("=== オプション・キーコンフィグ・ゲームパッド入力統合テスト開始 ===")
	root.size = Vector2i(1280, 720)
	call_deferred("_run_all")


func _make_key_ev(keycode: int, pressed: bool = true) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = keycode as Key
	ev.pressed = pressed
	return ev


func _make_joy_btn_ev(button_index: int, pressed: bool = true) -> InputEventJoypadButton:
	var ev := InputEventJoypadButton.new()
	ev.button_index = button_index as JoyButton
	ev.pressed = pressed
	return ev


func _make_joy_axis_ev(axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var ev := InputEventJoypadMotion.new()
	ev.axis = axis
	ev.axis_value = value
	return ev


func _simulate_action(action_name: String) -> void:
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


func _simulate_key(keycode: int) -> void:
	root.push_input(_make_key_ev(keycode, true), true)
	await process_frame
	root.push_input(_make_key_ev(keycode, false), true)
	await process_frame


func _simulate_joy_btn(button_index: int) -> void:
	root.push_input(_make_joy_btn_ev(button_index, true), true)
	await process_frame
	root.push_input(_make_joy_btn_ev(button_index, false), true)
	await process_frame


func _run_all() -> void:
	# 既存 options.json のバックアップ
	var opt_path := GameOptionsManager.get_options_file_path()
	var had_orig_opt := FileAccess.file_exists(opt_path)
	var orig_opt_raw := ""
	if had_orig_opt:
		var rf := FileAccess.open(opt_path, FileAccess.READ)
		if rf != null:
			orig_opt_raw = rf.get_as_text()
			rf.close()

	GameOptionsManager.ensure_initialized(true)
	GameOptionsManager.reset_to_defaults(true)

	# -------------------------------------------------------------------------
	# 1. デフォルト設定・音量連動・固定キー・許可キー・重複禁止ロジック検証
	# -------------------------------------------------------------------------
	_assert_eq(GameOptionsManager.get_bgm_volume(), 100, "BGM音量の初期値が100%")
	_assert_eq(GameOptionsManager.get_bgs_volume(), 100, "BGS音量の初期値が100%")
	_assert_eq(GameOptionsManager.get_me_volume(), 100, "ME音量の初期値が100%")
	_assert_eq(GameOptionsManager.get_se_volume(), 100, "SE音量の初期値が100%")
	_assert_eq(GameOptionsManager.get_cursor_repeat_speed(), 2, "長押しカーソル移動速度の初期値が2(普通)")
	_assert_true(GameOptionsManager.get_cursor_repeat_interval() > 0.08, "初期カーソルリピート間隔がOS既定(~0.03秒)より操作しやすい速度に設定されている")

	_assert_eq(GameOptionsManager.get_keyboard_binding("accept"), KEY_Z, "キーボード決定キーの初期割り当てが Z")
	_assert_eq(GameOptionsManager.get_keyboard_binding("cancel"), KEY_X, "キーボードキャンセルキーの初期割り当てが X")
	_assert_eq(GameOptionsManager.get_keyboard_binding("up"), KEY_W, "キーボード上キーの初期割り当てが W")
	_assert_eq(GameOptionsManager.get_keyboard_binding("left"), KEY_A, "キーボード左キーの初期割り当てが A")
	_assert_eq(GameOptionsManager.get_keyboard_binding("right"), KEY_D, "キーボード右キーの初期割り当てが D")
	_assert_eq(GameOptionsManager.get_keyboard_binding("down"), KEY_S, "キーボード下キーの初期割り当てが S")
	_assert_eq(GameOptionsManager.get_gamepad_binding("accept"), JOY_BUTTON_A, "ゲームパッド決定キーの初期割り当てがボタン1(JOY_BUTTON_A)")
	_assert_eq(GameOptionsManager.get_gamepad_binding("cancel"), JOY_BUTTON_B, "ゲームパッドキャンセルキーの初期割り当てがボタン2(JOY_BUTTON_B)")

	# 音量設定の AudioManager 反映検証
	GameOptionsManager.set_bgm_volume(45, true)
	GameOptionsManager.set_bgs_volume(55, true)
	GameOptionsManager.set_me_volume(65, true)
	GameOptionsManager.set_se_volume(75, true)
	_assert_eq(AudioManager.get_bgm_volume(), 45, "BGM音量が AudioManager に即時反映される")
	_assert_eq(AudioManager.get_bgs_volume(), 55, "BGS音量が AudioManager に即時反映される")
	_assert_eq(AudioManager.get_me_volume(), 65, "ME音量が AudioManager に即時反映される")
	_assert_eq(AudioManager.get_se_volume(), 75, "SE音量が AudioManager に即時反映される")

	# 全48個の許可キー一覧検証（数字・記号上段13 + 1段目12 + 2段目12 + 3段目11）
	var required_allowed_keys: Array[int] = [
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0, KEY_MINUS, KEY_ASCIICIRCUM, KEY_YEN,
		KEY_Q, KEY_W, KEY_E, KEY_R, KEY_T, KEY_Y, KEY_U, KEY_I, KEY_O, KEY_P, KEY_AT, KEY_BRACKETLEFT,
		KEY_A, KEY_S, KEY_D, KEY_F, KEY_G, KEY_H, KEY_J, KEY_K, KEY_L, KEY_SEMICOLON, KEY_COLON, KEY_BRACKETRIGHT,
		KEY_Z, KEY_X, KEY_C, KEY_V, KEY_B, KEY_N, KEY_M, KEY_COMMA, KEY_PERIOD, KEY_SLASH, KEY_BACKSLASH,
	]
	var all_allowed_ok := true
	for kc: int in required_allowed_keys:
		if not GameOptionsManager.is_allowed_keyboard_key(kc):
			all_allowed_ok = false
			break
	_assert_true(all_allowed_ok and required_allowed_keys.size() == 48, "仕様指定の全48キーボードキーが割り当て可能として許可されている")

	# 固定キーおよび許可外キーの割り当て拒否
	for fixed_kc: int in [KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE, KEY_UP, KEY_LEFT, KEY_RIGHT, KEY_DOWN]:
		var fix_res := GameOptionsManager.set_keyboard_binding("accept", fixed_kc, false)
		_assert_true(not bool(fix_res.get("ok", true)), "固定キー(%s)の割り当て変更は拒否される" % OS.get_keycode_string(fixed_kc))
	_assert_true(not bool(GameOptionsManager.set_keyboard_binding("accept", KEY_SPACE, false).get("ok", true)), "許可一覧外キー(Space)の割り当ては拒否される")
	_assert_true(not bool(GameOptionsManager.set_keyboard_binding("accept", KEY_F1, false).get("ok", true)), "許可一覧外キー(F1)の割り当ては拒否される")

	# 重複割り当ての禁止（キーボード）
	var dup_kb := GameOptionsManager.set_keyboard_binding("accept", KEY_X, false)
	_assert_true(not bool(dup_kb.get("ok", true)), "キャンセルと重複するキー(X)を決定キーへ割り当てできない")
	_assert_eq(GameOptionsManager.get_keyboard_binding("accept"), KEY_Z, "重複拒否後も元の割り当て(Z)が維持される")

	# 重複割り当ての禁止（ゲームパッド）＋ 十字キー拒否
	var dup_gp := GameOptionsManager.set_gamepad_binding("accept", JOY_BUTTON_B, false)
	_assert_true(not bool(dup_gp.get("ok", true)), "キャンセルと重複するボタン2を決定キーへ割り当てできない")
	var dpad_gp := GameOptionsManager.set_gamepad_binding("accept", JOY_BUTTON_DPAD_UP, false)
	_assert_true(not bool(dpad_gp.get("ok", true)), "方向操作用の十字キーは決定ボタンへ割り当てできない")

	# -------------------------------------------------------------------------
	# 2. InputMap 入力統合検証（固定キー・カスタムキー・ゲームパッド）
	# -------------------------------------------------------------------------
	_assert_true(InputMap.event_is_action(_make_key_ev(KEY_ENTER), &"ui_accept"), "固定 Enter が ui_accept として機能する")
	_assert_true(InputMap.event_is_action(_make_key_ev(KEY_Z), &"ui_accept"), "初期決定キー Z が ui_accept として機能する")
	_assert_true(InputMap.event_is_action(_make_joy_btn_ev(JOY_BUTTON_A), &"ui_accept"), "初期ゲームパッドボタン1が ui_accept として機能する")
	_assert_true(InputMap.event_is_action(_make_key_ev(KEY_ESCAPE), &"ui_cancel"), "固定 Esc が ui_cancel として機能する")
	_assert_true(InputMap.event_is_action(_make_key_ev(KEY_X), &"ui_cancel"), "初期キャンセルキー X が ui_cancel として機能する")
	_assert_true(InputMap.event_is_action(_make_joy_btn_ev(JOY_BUTTON_B), &"ui_cancel"), "初期ゲームパッドボタン2が ui_cancel として機能する")
	_assert_true(InputMap.event_is_action(_make_key_ev(KEY_UP), &"ui_up") and InputMap.event_is_action(_make_key_ev(KEY_W), &"ui_up") and InputMap.event_is_action(_make_joy_btn_ev(JOY_BUTTON_DPAD_UP), &"ui_up") and InputMap.event_is_action(_make_joy_axis_ev(JOY_AXIS_LEFT_Y, -1.0), &"ui_up"), "上操作が方向キー・W・十字キー・左スティックで統一されている")
	_assert_true(InputMap.event_is_action(_make_key_ev(KEY_LEFT), &"ui_left") and InputMap.event_is_action(_make_key_ev(KEY_A), &"ui_left") and InputMap.event_is_action(_make_joy_btn_ev(JOY_BUTTON_DPAD_LEFT), &"ui_left"), "左操作が方向キー・A・十字キーで統一されている")
	_assert_true(InputMap.event_is_action(_make_key_ev(KEY_RIGHT), &"ui_right") and InputMap.event_is_action(_make_key_ev(KEY_D), &"ui_right") and InputMap.event_is_action(_make_joy_btn_ev(JOY_BUTTON_DPAD_RIGHT), &"ui_right"), "右操作が方向キー・D・十字キーで統一されている")
	_assert_true(InputMap.event_is_action(_make_key_ev(KEY_DOWN), &"ui_down") and InputMap.event_is_action(_make_key_ev(KEY_S), &"ui_down") and InputMap.event_is_action(_make_joy_btn_ev(JOY_BUTTON_DPAD_DOWN), &"ui_down"), "下操作が方向キー・S・十字キーで統一されている")

	# カスタム割り当て変更が InputMap へ即時反映されること（Z->Q, X->C, ボタン1->ボタン3, ボタン2->ボタン4）
	_assert_true(bool(GameOptionsManager.set_keyboard_binding("accept", KEY_Q, true).get("ok", false)), "決定キーを Q へ変更できる")
	_assert_true(bool(GameOptionsManager.set_keyboard_binding("cancel", KEY_C, true).get("ok", false)), "キャンセルキーを C へ変更できる")
	_assert_true(bool(GameOptionsManager.set_gamepad_binding("accept", JOY_BUTTON_X, true).get("ok", false)), "ゲームパッド決定をボタン3へ変更できる")
	_assert_true(bool(GameOptionsManager.set_gamepad_binding("cancel", JOY_BUTTON_Y, true).get("ok", false)), "ゲームパッドキャンセルをボタン4へ変更できる")
	_assert_true(InputMap.event_is_action(_make_key_ev(KEY_Q), &"ui_accept") and not InputMap.event_is_action(_make_key_ev(KEY_Z), &"ui_accept"), "変更後は Q が決定、旧 Z は決定から外れる")
	_assert_true(InputMap.event_is_action(_make_key_ev(KEY_ENTER), &"ui_accept"), "変更後も固定 Enter は決定のまま維持される")
	_assert_true(InputMap.event_is_action(_make_key_ev(KEY_C), &"ui_cancel") and not InputMap.event_is_action(_make_key_ev(KEY_X), &"ui_cancel"), "変更後は C がキャンセル、旧 X はキャンセルから外れる")
	_assert_true(InputMap.event_is_action(_make_key_ev(KEY_ESCAPE), &"ui_cancel"), "変更後も固定 Esc はキャンセルのまま維持される")
	_assert_true(InputMap.event_is_action(_make_joy_btn_ev(JOY_BUTTON_X), &"ui_accept") and not InputMap.event_is_action(_make_joy_btn_ev(JOY_BUTTON_A), &"ui_accept"), "ゲームパッド決定がボタン3へ切り替わる")
	_assert_true(InputMap.event_is_action(_make_joy_btn_ev(JOY_BUTTON_Y), &"ui_cancel") and not InputMap.event_is_action(_make_joy_btn_ev(JOY_BUTTON_B), &"ui_cancel"), "ゲームパッドキャンセルがボタン4へ切り替わる")

	# 記号キー（^, \, \(ろ)）も設定・永続化・再読込できること
	_assert_true(bool(GameOptionsManager.set_keyboard_binding("up", KEY_ASCIICIRCUM, true).get("ok", false)), "上キーに記号 ^ を割り当てできる")
	_assert_true(bool(GameOptionsManager.set_keyboard_binding("down", KEY_YEN, true).get("ok", false)), "下キーに記号 \\(上段) を割り当てできる")
	_assert_true(bool(GameOptionsManager.set_keyboard_binding("left", KEY_BACKSLASH, true).get("ok", false)), "左キーに記号 \\(ろ) を割り当てできる")
	GameOptionsManager.load_options()
	_assert_eq(GameOptionsManager.get_keyboard_binding("accept"), KEY_Q, "options.json から決定キー(Q)を再読込できる")
	_assert_eq(GameOptionsManager.get_keyboard_binding("up"), KEY_ASCIICIRCUM, "options.json から上キー(^)を再読込できる")
	_assert_eq(GameOptionsManager.get_keyboard_binding("down"), KEY_YEN, "options.json から下キー(\\)を再読込できる")
	_assert_eq(GameOptionsManager.get_keyboard_binding("left"), KEY_BACKSLASH, "options.json から左キー(\\(ろ))を再読込できる")
	_assert_eq(GameOptionsManager.get_gamepad_binding("accept"), JOY_BUTTON_X, "options.json からゲームパッド決定(ボタン3)を再読込できる")
	_assert_eq(GameOptionsManager.get_bgm_volume(), 45, "options.json からBGM音量(45)を再読込できる")

	# -------------------------------------------------------------------------
	# 3. タイトル画面の「オプション」UI操作テスト（音量・キー変更・ゲームパッド操作）
	# -------------------------------------------------------------------------
	GameOptionsManager.reset_to_defaults(true)
	var title_ps := load("res://core/scenes/title/game_title_scene.tscn") as PackedScene
	var title := title_ps.instantiate()
	root.add_child(title)
	await process_frame
	await process_frame

	var title_opt_btn: Button = title.get("_options_button")
	var title_opt_ov: OptionsOverlay = title.get("_options_overlay")
	_assert_true(title_opt_btn != null and title_opt_btn.text == "オプション", "タイトル画面に「オプション」ボタンがある")
	_assert_true(title_opt_ov != null, "タイトル画面に OptionsOverlay が組み込まれている")
	title_opt_btn.pressed.emit()
	await process_frame
	await process_frame
	_assert_true(title_opt_ov.visible, "タイトル画面の「オプション」押下でオプション画面が開く")
	_assert_true(title_opt_ov.get_window_panel().get_theme_stylebox("panel") is WindowSkinStyleBox, "オプション画面にカスタムウィンドウスキンが適用されている")

	var bgm_btn := title_opt_ov.find_child("OptionVolumeBgmButton", true, false) as Button
	_assert_true(root.gui_get_focus_owner() == bgm_btn, "オプション画面を開いた直後に先頭項目(BGM音量)へフォーカスが合う")
	await _simulate_action("ui_left")
	_assert_eq(GameOptionsManager.get_bgm_volume(), 95, "左キーでBGM音量が 100% -> 95% に下がる")
	await _simulate_action("ui_right")
	_assert_eq(GameOptionsManager.get_bgm_volume(), 100, "右キーでBGM音量が 95% -> 100% に戻る")

	# キーボード決定キーをUIキャプチャで J に変更、続けてキャンセルと重複する X は拒否
	var kb_accept_btn := title_opt_ov.find_child("OptionKbAcceptButton", true, false) as Button
	kb_accept_btn.grab_focus()
	await process_frame
	await _simulate_action("ui_accept")
	_assert_true(title_opt_ov.is_capturing(), "決定キー行の決定でキー入力待機状態になる")
	await _simulate_key(KEY_J)
	_assert_true(not title_opt_ov.is_capturing(), "許可キー(J)入力で待機状態が終了する")
	_assert_eq(GameOptionsManager.get_keyboard_binding("accept"), KEY_J, "UI経由で決定キーが J へ変更された")

	await _simulate_action("ui_accept")
	await _simulate_key(KEY_X)
	_assert_eq(GameOptionsManager.get_keyboard_binding("accept"), KEY_J, "UI経由でもキャンセル(X)との重複割り当ては拒否され J が維持される")

	# ゲームパッド決定キーをUIキャプチャでボタン3(JOY_BUTTON_X)へ変更
	var gp_accept_btn := title_opt_ov.find_child("OptionGpAcceptButton", true, false) as Button
	gp_accept_btn.grab_focus()
	await process_frame
	await _simulate_action("ui_accept")
	_assert_true(title_opt_ov.is_capturing(), "ゲームパッド決定行の決定でボタン入力待機状態になる")
	await _simulate_joy_btn(JOY_BUTTON_X)
	_assert_eq(GameOptionsManager.get_gamepad_binding("accept"), JOY_BUTTON_X, "UI経由でゲームパッド決定がボタン3へ変更された")

	# ゲームパッドのキャンセルボタン(ボタン2 = JOY_BUTTON_B)でオプション画面を閉じる
	await _simulate_joy_btn(JOY_BUTTON_B)
	_assert_true(not title_opt_ov.visible, "ゲームパッドのキャンセルボタンでオプション画面を閉じられる")
	_assert_true(root.gui_get_focus_owner() == title_opt_btn, "オプション画面を閉じるとタイトル画面の「オプション」ボタンへフォーカスが戻る")

	title.queue_free()
	await process_frame

	# -------------------------------------------------------------------------
	# 4. マップメニュー画面の「オプション」UI操作テスト
	# -------------------------------------------------------------------------
	GameOptionsManager.reset_to_defaults(true)
	var menu_ps := load("res://core/scenes/map/map_menu_scene.tscn") as PackedScene
	var menu := menu_ps.instantiate() as MapMenuScene
	root.add_child(menu)
	var session := MapRuntimeSession.new()
	session.initialize_from_databases(false)
	menu.open_menu(session, { "map_name": "テスト" })
	await process_frame
	await process_frame

	var menu_opt_btn: Button = menu.get("_options_menu_btn")
	var menu_opt_ov: OptionsOverlay = menu.get("_options_overlay")
	_assert_true(menu_opt_btn != null and menu_opt_btn.text == "オプション", "メニュー画面に「オプション」ボタンがある")
	_assert_true(menu_opt_ov != null, "メニュー画面に OptionsOverlay が組み込まれている")
	# サイドバーページングで「オプション」ボタンのあるページへ切り替えてフォーカス
	var eligible_btns: Array = menu.call("_get_eligible_sidebar_buttons")
	var opt_idx := eligible_btns.find(menu_opt_btn)
	if opt_idx >= 0:
		var per_page := int(MapMenuScene.SIDEBAR_COMMANDS_PER_PAGE)
		menu.set("_sidebar_page", int(floor(float(opt_idx) / float(per_page))))
		menu.call("_refresh_sidebar_pagination")
	menu_opt_btn.grab_focus()
	await process_frame
	# カスタム決定キー(Z)の実キー入力でオプション画面を開けること
	await _simulate_key(KEY_Z)
	_assert_true(menu_opt_ov.visible, "メニュー画面でカスタム決定キー(Z)によりオプション画面が開く")
	# カスタムキャンセルキー(X)の実キー入力でオプション画面を閉じられること
	await _simulate_key(KEY_X)
	_assert_true(not menu_opt_ov.visible, "カスタムキャンセルキー(X)でメニュー内オプション画面が閉じる")
	_assert_true(root.gui_get_focus_owner() == menu_opt_btn, "オプション画面を閉じるとメニューの「オプション」ボタンへフォーカスが戻る")

	menu.queue_free()
	await process_frame

	# -------------------------------------------------------------------------
	# 5. 「長押しカーソル移動速度」UI操作・永続化・速度反映検証
	# -------------------------------------------------------------------------
	GameOptionsManager.reset_to_defaults(true)
	var title2 := title_ps.instantiate()
	root.add_child(title2)
	await process_frame

	var title2_opt_btn: Button = title2.get("_options_button")
	var title2_opt_ov: OptionsOverlay = title2.get("_options_overlay")
	title2_opt_btn.pressed.emit()
	await process_frame
	await process_frame

	var repeat_btn := title2_opt_ov.find_child("OptionCursorRepeatSpeedButton", true, false) as Button
	var repeat_val := title2_opt_ov.find_child("OptionCursorRepeatSpeedButtonValue", true, false) as Label
	var repeat_minus := title2_opt_ov.find_child("OptionCursorRepeatSpeedButtonMinus", true, false) as Button
	var repeat_plus := title2_opt_ov.find_child("OptionCursorRepeatSpeedButtonPlus", true, false) as Button
	_assert_true(repeat_btn != null and repeat_val != null and repeat_minus != null and repeat_plus != null, "オプション画面に「長押しカーソル移動速度」UI項目が追加されている")
	_assert_true(repeat_val.text.contains("普通"), "初期表示ラベルが「普通」である")

	repeat_btn.grab_focus()
	await process_frame
	await _simulate_action("ui_left")
	_assert_eq(GameOptionsManager.get_cursor_repeat_speed(), 1, "左キーでカーソル移動速度が 2(普通) -> 1(遅い) に変更される")
	await _simulate_action("ui_left")
	_assert_eq(GameOptionsManager.get_cursor_repeat_speed(), 0, "左キーでカーソル移動速度が 1(遅い) -> 0(とても遅い) に変更される")
	repeat_plus.pressed.emit()
	await process_frame
	_assert_eq(GameOptionsManager.get_cursor_repeat_speed(), 1, "＋ボタンでカーソル移動速度が 0 -> 1 に上がる")

	# options.json へ永続化・再読込確認
	GameOptionsManager.set_cursor_repeat_speed(4, true)
	GameOptionsManager.load_options()
	_assert_eq(GameOptionsManager.get_cursor_repeat_speed(), 4, "options.json から長押しカーソル移動速度(4:とても速い)を再読込できる")

	title2_opt_ov.close_options()
	await process_frame

	# OS由来のキーボード echo イベントが抑止され、オプション速度に応じてリピート数が変わること
	var repeater_cls := preload("res://core/scripts/common/game_input_repeat_controller.gd")
	var repeater = repeater_cls.ensure_instance()
	repeater_cls.clear_all_held_states()
	var ng_btn: Button = title2.get("new_game_button")
	var lg_btn: Button = title2.get("load_game_button")
	var op_btn: Button = title2.get("_options_button")
	var cr_btn: Button = title2.get("_credits_button")
	var qt_btn: Button = title2.get("quit_game_button")
	ng_btn.grab_focus()
	await process_frame

	var kb_down := _make_key_ev(KEY_DOWN, true)
	root.push_input(kb_down, true)
	await process_frame
	_assert_true(root.gui_get_focus_owner() == lg_btn, "キーボード下キー初回押下で次のボタンへ移動する")
	# OS echo 連打を流しても直接は進まない（速度制御下に置かれる）
	for _e in range(5):
		var kb_echo := _make_key_ev(KEY_DOWN, true)
		kb_echo.echo = true
		root.push_input(kb_echo, true)
	await process_frame
	_assert_true(root.gui_get_focus_owner() == lg_btn, "OS由来の高速キーボードechoイベントは直接フォーカスを暴走させない")
	root.push_input(_make_key_ev(KEY_DOWN, false), true)
	await process_frame

	# 速度「とても遅い (0)」vs「とても速い (4)」で同じ長押し時間(0.32秒)の移動回数を比較
	GameOptionsManager.set_cursor_repeat_speed(0, false) # initial=0.42, interval=0.28
	ng_btn.grab_focus()
	await process_frame
	root.push_input(_make_joy_btn_ev(JOY_BUTTON_DPAD_DOWN, true), true)
	await process_frame # load_game_button (1回目)
	repeater.step_repeat(0.32) # 0.42 未満なのでまだリピートしない
	await process_frame
	_assert_true(root.gui_get_focus_owner() == lg_btn, "速度「とても遅い」では 0.32秒経過時点ではまだ追加移動しない")
	root.push_input(_make_joy_btn_ev(JOY_BUTTON_DPAD_DOWN, false), true)
	await process_frame

	GameOptionsManager.set_cursor_repeat_speed(4, false) # initial=0.18, interval=0.05
	ng_btn.grab_focus()
	await process_frame
	root.push_input(_make_joy_btn_ev(JOY_BUTTON_DPAD_DOWN, true), true)
	await process_frame # load_game_button (1回目)
	repeater.step_repeat(0.30) # 0.18 + 0.05 + 0.05 -> 3回追加移動 (options -> credits -> quit)
	await process_frame
	_assert_true(root.gui_get_focus_owner() == qt_btn, "速度「とても速い」＋ゲームパッド下長押しで複数回連続移動し末尾(ゲーム終了)まで到達する")
	root.push_input(_make_joy_btn_ev(JOY_BUTTON_DPAD_DOWN, false), true)
	await process_frame
	_assert_true(op_btn != null and cr_btn != null, "タイトルメニューボタン参照が存在する")

	# -------------------------------------------------------------------------
	# 6. クレジット画面：ゲームパッド上下入力の長押し連続スクロール検証
	# -------------------------------------------------------------------------
	GameOptionsManager.reset_to_defaults(true)
	cr_btn.pressed.emit()
	await process_frame
	await process_frame
	var credits_view: RichTextLabel = title2.get("_credits_text_view")
	var vbar := credits_view.get_v_scroll_bar()
	var s0 := vbar.value

	# ゲームパッド D-Pad 下長押し
	root.push_input(_make_joy_btn_ev(JOY_BUTTON_DPAD_DOWN, true), true)
	await process_frame
	var s_first := vbar.value
	_assert_true(s_first > s0, "クレジット画面でゲームパッド下入力1回目にスクロールする (v=%.1f)" % s_first)
	repeater.step_repeat(0.31) # 初回遅延(0.30s)超過 -> 1回リピート
	await process_frame
	repeater.step_repeat(0.15) # 間隔(0.14s)超過 -> さらに1回リピート
	await process_frame
	repeater.step_repeat(0.15)
	await process_frame
	var s_dpad_held := vbar.value
	_assert_true(s_dpad_held > s_first + 80.0, "ゲームパッドD-Pad下長押し中、継続的に下方向へスクロールする (%.1f -> %.1f)" % [s_first, s_dpad_held])
	root.push_input(_make_joy_btn_ev(JOY_BUTTON_DPAD_DOWN, false), true)
	await process_frame
	repeater.step_repeat(0.50)
	await process_frame
	_assert_eq(vbar.value, s_dpad_held, "ゲームパッドD-Pad下を離すとスクロールが停止する")

	# ゲームパッド D-Pad 上長押しで連続スクロールバック
	root.push_input(_make_joy_btn_ev(JOY_BUTTON_DPAD_UP, true), true)
	await process_frame
	var s_up_first := vbar.value
	repeater.step_repeat(0.65) # 複数回上へリピート
	await process_frame
	_assert_true(vbar.value < s_up_first - 80.0, "ゲームパッドD-Pad上長押し中、継続的に上方向へスクロールバックする (%.1f -> %.1f)" % [s_up_first, vbar.value])
	root.push_input(_make_joy_btn_ev(JOY_BUTTON_DPAD_UP, false), true)
	await process_frame

	# ゲームパッド左スティック下長押しでも同様に連続スクロールすること
	var s_stick0 := vbar.value
	root.push_input(_make_joy_axis_ev(JOY_AXIS_LEFT_Y, 1.0), true)
	await process_frame
	# スティック値揺れ（0.85）を送っても異常リセットしない
	root.push_input(_make_joy_axis_ev(JOY_AXIS_LEFT_Y, 0.85), true)
	await process_frame
	repeater.step_repeat(0.62)
	await process_frame
	var s_stick_held := vbar.value
	_assert_true(s_stick_held > s_stick0 + 80.0, "ゲームパッド左スティック下長押しでも継続的にスクロールする (%.1f -> %.1f)" % [s_stick0, s_stick_held])
	root.push_input(_make_joy_axis_ev(JOY_AXIS_LEFT_Y, 0.0), true)
	await process_frame

	title2.queue_free()
	await process_frame

	# 元の options.json を復元
	if had_orig_opt:
		var wf := FileAccess.open(opt_path, FileAccess.WRITE)
		if wf != null:
			wf.store_string(orig_opt_raw)
			wf.close()
		GameOptionsManager.load_options()
		GameOptionsManager.apply_audio_volumes()
		GameOptionsManager.apply_input_map()
	else:
		if FileAccess.file_exists(opt_path):
			DirAccess.remove_absolute(opt_path)
		GameOptionsManager.reset_to_defaults(false)

	print("=== 結果: PASS=%d / FAIL=%d ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
