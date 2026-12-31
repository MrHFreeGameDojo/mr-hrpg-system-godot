extends SceneTree

## 128×128 ウィンドウスキン描画仕様・システムDB設定・ランタイムUI適用・エディター非干渉の総合検証テスト。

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
	print("=== ウィンドウスキンシステム総合検証テスト開始 ===")
	root.size = Vector2i(1280, 720)
	call_deferred("_run_all")


func _run_all() -> void:
	_test_database_and_paths()
	_test_geometry_and_slices()
	_test_pause_sign_animation_and_scroll_arrows()
	await _test_runtime_scenes_and_editor_isolation()

	WindowSkinHelper.clear_cache()
	print("=== 結果: PASS=%d / FAIL=%d ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _test_database_and_paths() -> void:
	print("--- 1. GameSystemDatabase 設定・パス解決テスト ---")
	var sys_db := DatabaseStorage.load_database(DatabaseStorage.SYSTEM_DB_FILE) as GameSystemDatabase
	_assert_true(sys_db != null, "game_system_database.tres を読み込める")
	if sys_db != null:
		_assert_eq(
			sys_db.window_skin_path,
			"res://resources/rtp/standard/graphics/window/Window.png",
			"標準DBの window_skin_path が Window.png を指している"
		)
		var orig := sys_db.window_skin_path
		sys_db.window_skin_path = "CustomWindow.png"
		_assert_eq(sys_db.get_window_skin_path(), "CustomWindow.png", "C++ GameSystemDatabase の getter/setter が機能する")
		sys_db.window_skin_path = orig

	var cands := WindowSkinHelper.resolve_window_skin_candidate_paths("MySkin.png", "defaultgame")
	_assert_true(cands.size() >= 3, "ウィンドウスキン候補パスが複数解決される")
	_assert_true(cands[0].contains("/graphics/window/MySkin.png"), "user側 graphics/window が最優先される")
	_assert_true(cands[cands.size() - 1].ends_with("Window.png"), "末尾フォールバックが標準 Window.png である")

	var tex := WindowSkinHelper.load_window_skin_texture()
	_assert_true(tex != null, "既定の Window.png テクスチャを読み込める")
	if tex != null:
		_assert_eq(tex.get_width(), 128, "Window.png の横幅が 128px である")
		_assert_eq(tex.get_height(), 128, "Window.png の高さが 128px である")


func _test_geometry_and_slices() -> void:
	print("--- 2. 128×128 各領域切り出し・描画ジオメトリ計算テスト ---")
	var tex := WindowSkinHelper.load_window_skin_texture()
	var bundle := WindowSkinHelper.get_skin_bundle(tex)
	_assert_true(not bundle.is_empty(), "スキンバンドルが生成される")
	if not bundle.is_empty():
		_assert_eq((bundle["base"] as Texture2D).get_size(), Vector2(64, 64), "① 背景ベースが 64x64 である")
		_assert_eq((bundle["pattern"] as Texture2D).get_size(), Vector2(64, 64), "② 背景パターンが 64x64 である")
		_assert_eq((bundle["corner_tl"] as Texture2D).get_size(), Vector2(16, 16), "③ 左上コーナーが 16x16 である")
		_assert_eq((bundle["corner_tr"] as Texture2D).get_size(), Vector2(16, 16), "③ 右上コーナーが 16x16 である")
		_assert_eq((bundle["corner_bl"] as Texture2D).get_size(), Vector2(16, 16), "③ 左下コーナーが 16x16 である")
		_assert_eq((bundle["corner_br"] as Texture2D).get_size(), Vector2(16, 16), "③ 右下コーナーが 16x16 である")
		_assert_eq((bundle["edge_top"] as Texture2D).get_size(), Vector2(32, 16), "③ 上辺が 32x16 である")
		_assert_eq((bundle["edge_bottom"] as Texture2D).get_size(), Vector2(32, 16), "③ 下辺が 32x16 である")
		_assert_eq((bundle["edge_left"] as Texture2D).get_size(), Vector2(16, 32), "③ 左辺が 16x32 である")
		_assert_eq((bundle["edge_right"] as Texture2D).get_size(), Vector2(16, 32), "③ 右辺が 16x32 である")
		var arrows: Array = bundle["arrows"]
		_assert_eq(arrows.size(), 4, "③ スクロール矢印が 4 方向ある")
		for dir_idx in range(4):
			_assert_eq((arrows[dir_idx] as Texture2D).get_size(), Vector2(16, 16), "③ スクロール矢印[%d]が 16x16 である" % dir_idx)

	_assert_eq(WindowSkinHelper.ARROW_RECTS[WindowSkinHelper.ArrowDirection.UP], Rect2i(88, 16, 16, 16), "上矢印座標 (88,16,16,16)")
	_assert_eq(WindowSkinHelper.ARROW_RECTS[WindowSkinHelper.ArrowDirection.RIGHT], Rect2i(96, 24, 16, 16), "右矢印座標 (96,24,16,16)")
	_assert_eq(WindowSkinHelper.ARROW_RECTS[WindowSkinHelper.ArrowDirection.DOWN], Rect2i(88, 32, 16, 16), "下矢印座標 (88,32,16,16)")
	_assert_eq(WindowSkinHelper.ARROW_RECTS[WindowSkinHelper.ArrowDirection.LEFT], Rect2i(80, 24, 16, 16), "左矢印座標 (80,24,16,16)")

	# 200x100 ウィンドウで 3px 内側・ベースα192・150%パターンタイリング・150%枠 (24x24角, 48x24 / 24x48辺) を検証
	var ops := WindowSkinHelper.compute_window_draw_ops(Rect2(10, 20, 200, 100))
	_assert_eq(ops["inner_rect"], Rect2(13, 23, 194, 94), "①② 背景・パターンは上下左右3px内側に収まる (13,23,194,94)")
	_assert_true(is_equal_approx(float(ops["base_alpha"]), 192.0 / 255.0), "① ウィンドウ背景ベース透明度が 192/255 である")

	var pat_tiles: Array = ops["pattern_tiles"]
	# 150%拡大: 64*1.5=96px単位。194 = 96*2 + 2 (3列), 94 = 94 (1行) => 3タイル
	_assert_eq(pat_tiles.size(), 3, "② 194x94 内側領域に対して 150%(96x96) パターンが 3x1=3 タイルに分割される")
	var last_pat: Dictionary = pat_tiles[pat_tiles.size() - 1]
	_assert_eq(last_pat["dst"], Rect2(13 + 192, 23, 2, 94), "② 端のパターンタイルが3px内側領域にクリップされる")
	_assert_true(is_equal_approx((last_pat["local_src"] as Rect2).size.x, 2.0 / 1.5), "② 端のパターンタイルの元切り出し幅も 150% 比率に一致する")

	var corners: Dictionary = ops["corners"]
	_assert_eq(corners["tl"]["dst"], Rect2(10, 20, 24, 24), "③ 左上コーナーが 150%拡大の 24x24 で配置される")
	_assert_eq(corners["br"]["dst"], Rect2(10 + 200 - 24, 20 + 100 - 24, 24, 24), "③ 右下コーナーが 150%拡大の 24x24 で配置される")

	var top_edges: Array = ops["edge_top"]
	# 150%拡大: 幅32*1.5=48px, 高さ16*1.5=24px。辺内側幅 200 - 48 = 152 = 48*3 + 8 => 4本
	_assert_eq(top_edges.size(), 4, "③ 上辺(150% 幅48)が 152px に対して 4 本タイリングされる")
	_assert_eq(top_edges[3]["dst"], Rect2(10 + 24 + 144, 20, 8, 24), "③ 右端の上辺タイル幅が残り 8px・高さ 24px に収まる")

	var left_edges: Array = ops["edge_left"]
	# 150%拡大: 高さ32*1.5=48px, 幅16*1.5=24px。辺内側高さ 100 - 48 = 52 = 48*1 + 4 => 2本
	_assert_eq(left_edges.size(), 2, "③ 左辺(150% 高さ48)が 52px に対して 2 本タイリングされる")
	_assert_eq(left_edges[1]["dst"], Rect2(10, 20 + 24 + 48, 24, 4), "③ 下端の左辺タイル高さが残り 4px・幅 24px に収まる")

	# ④ 9スライス検証（150%拡大：元周囲2px => 周囲3px枠固定）
	var cursor_ops := WindowSkinHelper.compute_nine_slice_ops(Rect2(0, 0, 120, 40), WindowSkinHelper.CURSOR_ORIGIN)
	_assert_eq(cursor_ops.size(), 9, "④ カーソル 9スライスが 9 パーツ生成される")
	var by_slice := {}
	for op: Dictionary in cursor_ops:
		by_slice[op["slice"]] = op
	_assert_eq(by_slice["tl"]["dst"], Rect2(0, 0, 3, 3), "④ カーソル左上角が 150% の 3x3 である")
	_assert_eq(by_slice["t"]["dst"], Rect2(3, 0, 114, 3), "④ カーソル上辺が横のみ伸縮・高さ3px固定である")
	_assert_eq(by_slice["l"]["dst"], Rect2(0, 3, 3, 34), "④ カーソル左辺が縦のみ伸縮・幅3px固定である")
	_assert_eq(by_slice["c"]["dst"], Rect2(3, 3, 114, 34), "④ カーソル中央部が全体サイズに合わせて縦横伸縮する")

	var sel_ops := WindowSkinHelper.compute_nine_slice_ops(Rect2(0, 0, 80, 30), WindowSkinHelper.SELECTABLE_ORIGIN)
	var sel_by_slice := {}
	for op: Dictionary in sel_ops:
		sel_by_slice[op["slice"]] = op
	_assert_eq(sel_by_slice["t"]["sheet_src"], Rect2(66, 96, 28, 2), "④ 選択可能背景 (64,96) の上辺元座標が (66,96,28,2) である")
	_assert_eq(sel_by_slice["br"]["dst"], Rect2(77, 27, 3, 3), "④ 選択可能背景の右下3px角が 3x3 である")

	var dis_ops := WindowSkinHelper.compute_nine_slice_ops(Rect2(0, 0, 80, 30), WindowSkinHelper.DISABLED_ORIGIN)
	var dis_by_slice := {}
	for op: Dictionary in dis_ops:
		dis_by_slice[op["slice"]] = op
	_assert_eq(dis_by_slice["t"]["sheet_src"], Rect2(98, 96, 28, 2), "④ 選択不能背景 (96,96) の上辺元座標が (98,96,28,2) である")
	_assert_eq(dis_by_slice["br"]["dst"], Rect2(77, 27, 3, 3), "④ 選択不能背景の右下3px角が 3x3 である")


func _test_pause_sign_animation_and_scroll_arrows() -> void:
	print("--- 3. ポーズサイン2×2ループ＆スクロール矢印オーバーレイ検証 ---")
	_assert_eq(WindowSkinHelper.PAUSE_FRAME_RECTS[0], Rect2i(96, 64, 16, 16), "ポーズサイン[0] 左上 (96,64,16,16)")
	_assert_eq(WindowSkinHelper.PAUSE_FRAME_RECTS[1], Rect2i(112, 64, 16, 16), "ポーズサイン[1] 右上 (112,64,16,16)")
	_assert_eq(WindowSkinHelper.PAUSE_FRAME_RECTS[2], Rect2i(96, 80, 16, 16), "ポーズサイン[2] 左下 (96,80,16,16)")
	_assert_eq(WindowSkinHelper.PAUSE_FRAME_RECTS[3], Rect2i(112, 80, 16, 16), "ポーズサイン[3] 右下 (112,80,16,16)")

	var sign := WindowPauseSign.new()
	sign.frame_interval = 0.1
	root.add_child(sign)
	_assert_eq(sign.get_combined_minimum_size(), Vector2(24, 24), "ポーズサイン表示サイズが 150% (24x24) である")
	_assert_eq(sign.get_current_frame(), 0, "ポーズサイン初期フレームは 0 (左上)")
	sign.advance_time(0.11)
	_assert_eq(sign.get_current_frame(), 1, "ポーズサイン次フレームは 1 (右上)")
	sign.advance_time(0.11)
	_assert_eq(sign.get_current_frame(), 2, "ポーズサイン次フレームは 2 (左下)")
	sign.advance_time(0.11)
	_assert_eq(sign.get_current_frame(), 3, "ポーズサイン次フレームは 3 (右下)")
	sign.advance_time(0.11)
	_assert_eq(sign.get_current_frame(), 0, "ポーズサインが 3 の後に 0 (左上) へループする")
	sign.queue_free()


func _test_runtime_scenes_and_editor_isolation() -> void:
	print("--- 4. ゲーム本編UI適用＆エディターUI非変更検証 ---")
	# Title Scene & ロードゲームカスタムウィンドウ / セーブ操作検証
	var title_ps := load("res://core/scenes/title/game_title_scene.tscn") as PackedScene
	var title := title_ps.instantiate()
	root.add_child(title)
	await process_frame
	var title_panel: PanelContainer = title.get_node("CenterContainer/PanelContainer")
	_assert_true(title_panel.get_theme_stylebox("panel") is WindowSkinStyleBox, "タイトル画面ウィンドウに WindowSkinStyleBox が適用されている")

	var load_game_btn: Button = title.get("load_game_button")
	load_game_btn.grab_focus()
	await process_frame
	await _simulate_action_press_ws("ui_accept")
	var load_overlay: Control = title.get("_load_overlay")
	var load_win_panel: PanelContainer = title.get("_load_window_panel")
	_assert_true(load_overlay != null and load_overlay.visible, "ロードゲーム押下でカスタムロードオーバーレイが表示される")
	_assert_true(title.get("_load_dialog") == null, "ロード画面が OS 標準 AcceptDialog を使用していない")
	_assert_true(load_win_panel != null and load_win_panel.get_theme_stylebox("panel") is WindowSkinStyleBox, "ロード画面ウィンドウに WindowSkinStyleBox が適用されている")

	var load_mode_btn := load_win_panel.find_child("LoadModeButton", true, false) as Button
	var save_ops_btn := load_win_panel.find_child("SaveOpsModeButton", true, false) as Button
	var load_close_btn := load_win_panel.find_child("LoadCloseButton", true, false) as Button
	_assert_true(load_mode_btn != null and load_mode_btn.text == "ロード", "ロードゲーム画面に「ロード」項目がある")
	_assert_true(save_ops_btn != null and save_ops_btn.text == "セーブ操作", "ロードゲーム画面に「セーブ操作」項目がある")
	_assert_true(load_close_btn != null, "ロードゲーム画面に「閉じる」項目がある")
	_assert_true(load_mode_btn != null and load_mode_btn.get_theme_stylebox("normal") is WindowSkinStyleBox, "ロードゲーム画面のボタンに WindowSkinStyleBox が適用されている")
	_assert_true(root.gui_get_focus_owner() == load_mode_btn, "ロードゲーム表示直後に「ロード」へフォーカスが当たっている")

	# 1回の方向キー入力で確実に「ロード」⇔「セーブ操作」が切り替わること
	await _simulate_action_press_ws("ui_down")
	_assert_true(root.gui_get_focus_owner() == save_ops_btn, "1回目の下キーで「ロード」から「セーブ操作」へ即座に移動する")
	await _simulate_action_press_ws("ui_up")
	_assert_true(root.gui_get_focus_owner() == load_mode_btn, "1回目の上キーで「セーブ操作」から「ロード」へ即座に戻る")
	await _simulate_action_press_ws("ui_up")
	_assert_true(root.gui_get_focus_owner() == load_mode_btn, "先頭で上キーを押しても背後のタイトル画面ボタンへフォーカスが逃げない")

	# 「ロード」画面遷移と戻り
	load_mode_btn.pressed.emit()
	await process_frame
	var load_scroll_arrows := load_win_panel.find_children("*", "WindowScrollArrowsOverlay", true, false)
	_assert_true(not load_scroll_arrows.is_empty(), "ロードスロット一覧に WindowScrollArrowsOverlay が組み込まれている")
	var slot_back_btn := load_win_panel.find_child("SlotListBackButton", true, false) as Button
	_assert_true(slot_back_btn != null and slot_back_btn.text == "戻る", "ロードスロット画面に「戻る」ボタンがある")
	slot_back_btn.pressed.emit()
	await process_frame
	_assert_true(load_win_panel.find_child("SaveOpsModeButton", true, false) != null, "「戻る」でロードゲームルートメニューに戻る")

	# 「セーブ操作」メニュー遷移
	(load_win_panel.find_child("SaveOpsModeButton", true, false) as Button).pressed.emit()
	await process_frame
	var backup_btn := load_win_panel.find_child("BackupSaveButton", true, false) as Button
	var import_btn := load_win_panel.find_child("ImportSaveButton", true, false) as Button
	var delete_btn := load_win_panel.find_child("DeleteSaveButton", true, false) as Button
	var ops_back_btn := load_win_panel.find_child("SaveOpsBackButton", true, false) as Button
	_assert_true(backup_btn != null and backup_btn.text == "セーブファイルの外部バックアップ", "セーブ操作に「セーブファイルの外部バックアップ」がある")
	_assert_true(import_btn != null and import_btn.text == "セーブファイルの外部読み込み", "セーブ操作に「セーブファイルの外部読み込み」がある")
	_assert_true(delete_btn != null and delete_btn.text == "セーブファイルの削除", "セーブ操作に「セーブファイルの削除」がある")
	_assert_true(ops_back_btn != null and ops_back_btn.text == "戻る", "セーブ操作に「戻る」がある")

	# スロット5を使ってバックアップ・削除・外部読み込みを実動作検証（元のスロット5があれば退避して復元）
	var t_session: MapRuntimeSession = GameSessionManager.get_or_create_session()
	var slot5_path := t_session.get_save_slot_path(5)
	var had_orig_slot5 := FileAccess.file_exists(slot5_path)
	var orig_slot5_raw := ""
	if had_orig_slot5:
		var rf := FileAccess.open(slot5_path, FileAccess.READ)
		if rf != null:
			orig_slot5_raw = rf.get_as_text()
			rf.close()

	t_session.gold = 7777
	var save_res := t_session.save_to_slot(5, { "map_name": "テストセーブ地", "player_x": 3, "player_y": 4 })
	_assert_true(bool(save_res.get("ok", false)), "検証用スロット5のセーブに成功")

	var temp_backup_path := ProjectSettings.globalize_path("user://_test_save_backup_slot5.json")
	if FileAccess.file_exists(temp_backup_path):
		DirAccess.remove_absolute(temp_backup_path)

	# 外部バックアップ実行とモーダルウィンドウ表示
	title.call("_execute_backup_to_path", 5, temp_backup_path)
	await process_frame
	_assert_true(FileAccess.file_exists(temp_backup_path), "外部バックアップで JSON ファイルが書き出される")
	var modal_panel: PanelContainer = title.get("_load_modal_panel")
	var modal_overlay: Control = title.get("_load_modal_overlay")
	_assert_true(modal_overlay != null and modal_overlay.visible and modal_panel.get_theme_stylebox("panel") is WindowSkinStyleBox, "通知モーダルに WindowSkinStyleBox が適用されている")
	title.call("_close_load_modal")
	await process_frame

	# 削除確認モーダルと削除実行
	title.call("_confirm_delete_slot", 5)
	await process_frame
	_assert_true(modal_overlay.visible and modal_panel.get_theme_stylebox("panel") is WindowSkinStyleBox, "削除確認モーダルが表示され WindowSkinStyleBox が適用されている")
	var modal_ok_btn := modal_panel.find_child("ModalOkButton", true, false) as Button
	_assert_true(modal_ok_btn != null and modal_ok_btn.text == "削除する", "削除確認モーダルに「削除する」ボタンがある")
	modal_ok_btn.pressed.emit()
	await process_frame
	_assert_true(not FileAccess.file_exists(slot5_path), "削除実行でスロット5のセーブファイルが削除される")
	title.call("_close_load_modal")
	await process_frame

	# 外部読み込み実行でスロット5復元
	title.call("_handle_import_file_selected", 5, temp_backup_path)
	await process_frame
	var restored_sum := t_session.get_slot_summary(5)
	_assert_true(bool(restored_sum.get("exists", false)) and int(restored_sum.get("gold", 0)) == 7777, "外部読み込みでスロット5のセーブデータが復元される")
	title.call("_close_load_modal")
	await process_frame

	# 後片付け（テスト用ファイル削除＆スロット5原状回復）
	if FileAccess.file_exists(temp_backup_path):
		DirAccess.remove_absolute(temp_backup_path)
	if had_orig_slot5:
		var wf := FileAccess.open(slot5_path, FileAccess.WRITE)
		if wf != null:
			wf.store_string(orig_slot5_raw)
			wf.close()
	elif FileAccess.file_exists(slot5_path):
		DirAccess.remove_absolute(slot5_path)

	# セーブ操作の「戻る」でロードゲームメニューへ戻る
	var cur_ops_back := load_win_panel.find_child("SaveOpsBackButton", true, false) as Button
	if cur_ops_back != null:
		cur_ops_back.pressed.emit()
		await process_frame
	_assert_true(load_win_panel.find_child("LoadModeButton", true, false) != null, "セーブ操作の「戻る」でロードゲームメニューへ戻る")

	# ロード画面の初期カーソル＆キー入力連動スクロール検証（最後にセーブしたデータ4へ自動フォーカス・記録無し時はデータ1）
	var orig_slots_backup: Dictionary = {}
	var orig_ws_meta_exists := FileAccess.file_exists(t_session.get_save_meta_path())
	var orig_ws_meta_raw := ""
	var orig_auto_path := t_session.get_save_slot_path(MapRuntimeSession.AUTO_SAVE_SLOT_ID)
	var orig_auto_exists := FileAccess.file_exists(orig_auto_path)
	var orig_auto_raw := ""
	if orig_auto_exists:
		var arf_ws := FileAccess.open(orig_auto_path, FileAccess.READ)
		if arf_ws != null:
			orig_auto_raw = arf_ws.get_as_text()
			arf_ws.close()
		DirAccess.remove_absolute(orig_auto_path)
	if orig_ws_meta_exists:
		var mrf_ws := FileAccess.open(t_session.get_save_meta_path(), FileAccess.READ)
		if mrf_ws != null:
			orig_ws_meta_raw = mrf_ws.get_as_text()
			mrf_ws.close()
	for si in range(1, MapRuntimeSession.SAVE_SLOT_COUNT + 1):
		var sp := t_session.get_save_slot_path(si)
		if FileAccess.file_exists(sp):
			var rf_s := FileAccess.open(sp, FileAccess.READ)
			if rf_s != null:
				orig_slots_backup[si] = rf_s.get_as_text()
				rf_s.close()
		t_session.gold = 1000 + si
		t_session.save_to_slot(si, { "map_name": "スクロールテスト%d" % si, "player_x": si, "player_y": si })
	# 最後にセーブしたデータをスロット4にする
	t_session.gold = 1004
	t_session.save_to_slot(4, { "map_name": "最終セーブ4", "player_x": 4, "player_y": 4 })

	(load_win_panel.find_child("LoadModeButton", true, false) as Button).pressed.emit()
	await process_frame
	await process_frame
	await process_frame
	var load_scroll: ScrollContainer = title.get("_load_slots_scroll")
	var load_slots_box: VBoxContainer = title.get("_load_slots_box")
	_assert_true(load_scroll != null and load_slots_box != null, "ロードスロット一覧の ScrollContainer が存在する")
	if load_scroll != null and load_slots_box != null:
		var last_saved4_btn := load_win_panel.find_child("SlotActionButton_4", true, false) as Button
		_assert_true(root.gui_get_focus_owner() == last_saved4_btn, "ロード画面の初期表示時に最後にセーブしたデータ(スロット4)へフォーカスが合う")
		if last_saved4_btn != null:
			var last_saved4_card := last_saved4_btn.get_parent().get_parent().get_parent() as Control
			var sc_rect4 := load_scroll.get_global_rect()
			var c4_rect := last_saved4_card.get_global_rect()
			_assert_true(c4_rect.position.y >= sc_rect4.position.y - 1.0 and c4_rect.end.y <= sc_rect4.end.y + 1.0, "最終セーブスロット4初期フォーカス時にカード全体が表示領域内へ自動スクロール追従する")
		await _simulate_action_press_ws("ui_down")
		await process_frame
		var slot5_btn := load_win_panel.find_child("SlotActionButton_5", true, false) as Button
		_assert_true(root.gui_get_focus_owner() == slot5_btn, "ロード画面で下キー入力するとスロット5へフォーカスが移動する")
		_assert_true(load_scroll.scroll_vertical > 0, "スロット5へフォーカス移動時にリストが自動スクロールする (scroll_y=%d)" % load_scroll.scroll_vertical)
		var slot5_card: Control = slot5_btn.get_parent().get_parent().get_parent() as Control
		var sc_rect := load_scroll.get_global_rect()
		var c5_rect := slot5_card.get_global_rect()
		_assert_true(c5_rect.position.y >= sc_rect.position.y - 1.0 and c5_rect.end.y <= sc_rect.end.y + 1.0, "スクロール後にスロット5のカード全体が表示領域内に収まっている")
		for _step in range(4):
			await _simulate_action_press_ws("ui_up")
		await process_frame
		var slot1_btn := load_win_panel.find_child("SlotActionButton_1", true, false) as Button
		_assert_true(root.gui_get_focus_owner() == slot1_btn, "上キーでスロット1へフォーカスが戻る")
		_assert_true(load_scroll.scroll_vertical == 0, "スロット1へ戻ると先頭位置へ自動スクロールバックする (scroll_y=%d)" % load_scroll.scroll_vertical)

	# 最終セーブ記録がない状態ではデータ1へ初期フォーカスが合うこと
	if FileAccess.file_exists(t_session.get_save_meta_path()):
		DirAccess.remove_absolute(t_session.get_save_meta_path())
	title.call("_set_load_menu_mode", 0)
	await process_frame
	(load_win_panel.find_child("LoadModeButton", true, false) as Button).pressed.emit()
	await process_frame
	await process_frame
	var fallback_scroll: ScrollContainer = title.get("_load_slots_scroll")
	var init_slot1_btn := load_win_panel.find_child("SlotActionButton_1", true, false) as Button
	_assert_true(root.gui_get_focus_owner() == init_slot1_btn, "最終セーブ記録がない場合はデータ1へ初期フォーカスが合う")
	if fallback_scroll != null and init_slot1_btn != null:
		var init_slot1_card := init_slot1_btn.get_parent().get_parent().get_parent() as Control
		var sc_rect_init := fallback_scroll.get_global_rect()
		var c1_rect_init := init_slot1_card.get_global_rect()
		_assert_true(c1_rect_init.position.y >= sc_rect_init.position.y - 1.0 and c1_rect_init.end.y <= sc_rect_init.end.y + 1.0, "ロード画面の初期表示時にスロット1カード全体が表示領域内に収まっている")

	# スロット1〜4が空でスロット5のみ有効な状態でロード画面を開いた際も初期フォーカス先へスクロール追従すること
	for si_del in range(1, 5):
		var sp_del := t_session.get_save_slot_path(si_del)
		if FileAccess.file_exists(sp_del):
			DirAccess.remove_absolute(sp_del)
	title.call("_set_load_menu_mode", 0)
	await process_frame
	(load_win_panel.find_child("LoadModeButton", true, false) as Button).pressed.emit()
	await process_frame
	await process_frame
	await process_frame
	var only5_scroll: ScrollContainer = title.get("_load_slots_scroll")
	var only5_btn := load_win_panel.find_child("SlotActionButton_5", true, false) as Button
	_assert_true(root.gui_get_focus_owner() == only5_btn, "スロット5のみ有効な場合、初期表示時にスロット5へフォーカスが合う")
	if only5_scroll != null and only5_btn != null:
		var only5_card := only5_btn.get_parent().get_parent().get_parent() as Control
		var o_sc_rect := only5_scroll.get_global_rect()
		var o_c5_rect := only5_card.get_global_rect()
		_assert_true(only5_scroll.scroll_vertical > 0, "初期フォーカス先が画面外の場合は開いた直後に自動スクロールする (scroll_y=%d)" % only5_scroll.scroll_vertical)
		_assert_true(o_c5_rect.position.y >= o_sc_rect.position.y - 1.0 and o_c5_rect.end.y <= o_sc_rect.end.y + 1.0, "初期スクロール追従後にスロット5カード全体が表示領域内に収まっている")

	# 全スロットとメタの元データを復元
	for si in range(1, MapRuntimeSession.SAVE_SLOT_COUNT + 1):
		var sp := t_session.get_save_slot_path(si)
		if orig_slots_backup.has(si):
			var wf_s := FileAccess.open(sp, FileAccess.WRITE)
			if wf_s != null:
				wf_s.store_string(str(orig_slots_backup[si]))
				wf_s.close()
		elif FileAccess.file_exists(sp):
			DirAccess.remove_absolute(sp)
	if orig_auto_exists:
		var awf_ws := FileAccess.open(orig_auto_path, FileAccess.WRITE)
		if awf_ws != null:
			awf_ws.store_string(orig_auto_raw)
			awf_ws.close()
	elif FileAccess.file_exists(orig_auto_path):
		DirAccess.remove_absolute(orig_auto_path)
	if orig_ws_meta_exists:
		var mwf_ws := FileAccess.open(t_session.get_save_meta_path(), FileAccess.WRITE)
		if mwf_ws != null:
			mwf_ws.store_string(orig_ws_meta_raw)
			mwf_ws.close()
	elif FileAccess.file_exists(t_session.get_save_meta_path()):
		DirAccess.remove_absolute(t_session.get_save_meta_path())

	title.call("_close_load_overlay")
	await process_frame

	# クレジット画面のカスタムウィンドウ描画＆キー操作仕様検証
	var credits_btn: Button = title.get("_credits_button")
	_assert_true(credits_btn != null, "タイトル画面に「クレジット」ボタンがある")
	credits_btn.pressed.emit()
	await process_frame
	await process_frame
	var credits_overlay: Control = title.get("_credits_overlay")
	var credits_win_panel: PanelContainer = title.get("_credits_window_panel")
	var credits_text_panel: PanelContainer = title.get("_credits_text_panel")
	var credits_text_view: RichTextLabel = title.get("_credits_text_view")
	_assert_true(credits_overlay != null and credits_overlay.visible, "クレジット押下でカスタムオーバーレイが表示される")
	_assert_true(title.get("_credits_dialog") == null, "クレジット画面が OS 標準 AcceptDialog を使用していない")
	_assert_true(credits_win_panel != null and credits_win_panel.get_theme_stylebox("panel") is WindowSkinStyleBox, "クレジットウィンドウに WindowSkinStyleBox が適用されている")
	_assert_true(credits_text_panel != null and credits_text_panel.get_theme_stylebox("panel") is WindowSkinStyleBox, "クレジット本文枠に WindowSkinStyleBox が適用されている")
	var jump_staff_btn := credits_win_panel.find_child("CreditsJumpStaffButton", true, false) as Button
	var jump_mrh_btn := credits_win_panel.find_child("CreditsJumpMrHButton", true, false) as Button
	var jump_effekseer_btn := credits_win_panel.find_child("CreditsJumpEffekseerButton", true, false) as Button
	var jump_copy_btn := credits_win_panel.find_child("CreditsJumpCopyButton", true, false) as Button
	_assert_true(jump_effekseer_btn != null, "クレジット画面に Effekseer ジャンプボタンがある")
	_assert_true(root.gui_get_focus_owner() == jump_staff_btn, "クレジット表示直後に先頭ジャンプ先にフォーカスがある")
	_assert_true(jump_staff_btn.get_theme_stylebox("normal") is WindowSkinStyleBox, "クレジットジャンプボタンに WindowSkinStyleBox が適用されている")

	# 上下キーで文章がスクロールし、カーソルは維持されること
	var vbar := credits_text_view.get_v_scroll_bar()
	var scroll_before := vbar.value
	await _simulate_action_press_ws("ui_down")
	await _simulate_action_press_ws("ui_down")
	_assert_true(vbar.value > scroll_before, "クレジット画面で下キー入力により文章が下にスクロールする (v=%.1f)" % vbar.value)
	_assert_true(root.gui_get_focus_owner() == jump_staff_btn, "上下キーでスクロールしてもジャンプ先のカーソル位置が維持される")
	await _simulate_action_press_ws("ui_up")
	await _simulate_action_press_ws("ui_up")
	_assert_true(vbar.value <= scroll_before + 0.5, "クレジット画面で上キー入力により文章が上にスクロールバックする")

	# 左右キーでジャンプ先カーソル移動＆決定キーでジャンプ先へ移動
	await _simulate_action_press_ws("ui_right")
	_assert_true(root.gui_get_focus_owner() == jump_mrh_btn, "右キー1回で次のジャンプ先へカーソル移動する")
	await _simulate_action_press_ws("ui_left")
	_assert_true(root.gui_get_focus_owner() == jump_staff_btn, "左キー1回で前のジャンプ先へカーソル戻る")
	for _k in range(5):
		await _simulate_action_press_ws("ui_right")
	_assert_true(root.gui_get_focus_owner() == jump_copy_btn, "右キーで COPYRIGHT ジャンプ先へ移動する")
	await _simulate_action_press_ws("ui_accept")
	_assert_true(vbar.value > 10.0, "決定キー押下で選択中のジャンプ先(COPYRIGHT)へスクロール移動する (v=%.1f)" % vbar.value)
	await _simulate_action_press_ws("ui_cancel")
	_assert_true(not credits_overlay.visible, "クレジット画面がキャンセルキーで閉じる")

	# ゲーム終了画面のカスタムウィンドウ描画検証
	var quit_btn: Button = title.get("quit_game_button")
	quit_btn.pressed.emit()
	await process_frame
	var quit_overlay: Control = title.get("_quit_overlay")
	var quit_win_panel: PanelContainer = title.get("_quit_window_panel")
	_assert_true(quit_overlay != null and quit_overlay.visible, "ゲーム終了押下でカスタムオーバーレイが表示される")
	_assert_true(title.get("_quit_dialog") == null, "ゲーム終了画面が OS 標準 AcceptDialog を使用していない")
	_assert_true(quit_win_panel != null and quit_win_panel.get_theme_stylebox("panel") is WindowSkinStyleBox, "ゲーム終了ウィンドウに WindowSkinStyleBox が適用されている")
	var quit_cancel_btn := quit_win_panel.find_child("QuitCancelButton", true, false) as Button
	_assert_true(quit_cancel_btn != null and quit_cancel_btn.get_theme_stylebox("normal") is WindowSkinStyleBox, "ゲーム終了ウィンドウのボタンに WindowSkinStyleBox が適用されている")
	await _simulate_action_press_ws("ui_cancel")
	_assert_true(not quit_overlay.visible, "ゲーム終了オーバーレイがキャンセルキーで閉じる")

	title.queue_free()
	await process_frame

	# Map Menu Scene
	var menu_ps := load("res://core/scenes/map/map_menu_scene.tscn") as PackedScene
	var menu: MapMenuScene = menu_ps.instantiate() as MapMenuScene
	root.add_child(menu)
	await process_frame
	var session := MapRuntimeSession.new()
	session.initialize_from_databases(false)
	menu.open_menu(session, { "map_name": "test" })
	await process_frame
	menu.call("_switch_section", MapMenuScene.Section.ITEM)
	await process_frame
	var list_view: PagedSkillItemListView = menu.get("_active_list_view")
	_assert_true(list_view != null, "メニューに PagedSkillItemListView が存在する")
	if list_view != null:
		_assert_true(list_view.desc_panel.get_theme_stylebox("panel") is WindowSkinStyleBox, "メニュー説明ウィンドウに WindowSkinStyleBox が適用されている")
		_assert_true(list_view.prev_btn.icon != null and list_view.prev_btn.expand_icon and list_view.prev_btn.get_theme_constant("icon_max_width") == 24, "PagedSkillItemListView の前へボタンが 150%(24px) 左矢印設定である")
		_assert_true(list_view.next_btn.icon != null and list_view.next_btn.expand_icon and list_view.next_btn.get_theme_constant("icon_max_width") == 24, "PagedSkillItemListView の次へボタンが 150%(24px) 右矢印設定である")
		_assert_true((list_view.get("_slot_style_normal") as WindowSkinStyleBox).draw_mode == WindowSkinStyleBox.DrawMode.SELECTABLE, "選択可能項目の通常背景が SELECTABLE (64,96) である")
		_assert_true((list_view.get("_slot_style_disabled") as WindowSkinStyleBox).draw_mode == WindowSkinStyleBox.DrawMode.DISABLED, "選択不能項目の背景が DISABLED (96,96) である")
	menu.queue_free()
	await process_frame

	# Battle Scene
	var battle_ps := load("res://core/scenes/battle/battle_test_scene.tscn") as PackedScene
	var battle := battle_ps.instantiate()
	battle.auto_start_test_battle = false
	root.add_child(battle)
	await process_frame
	_assert_true((battle.get("command_panel") as PanelContainer).get_theme_stylebox("panel") is WindowSkinStyleBox, "戦闘コマンドパネルに WindowSkinStyleBox が適用されている")
	_assert_true((battle.get("log_panel") as PanelContainer).get_theme_stylebox("panel") is WindowSkinStyleBox, "戦闘ログパネルに WindowSkinStyleBox が適用されている")
	battle.queue_free()
	await process_frame

	# Map Prototype Scene (MessagePanel + MessagePauseSign + transparent style)
	var map_ps := load("res://core/scenes/map/map_prototype_scene.tscn") as PackedScene
	var map_scene := map_ps.instantiate()
	root.add_child(map_scene)
	await process_frame
	var msg_panel: PanelContainer = map_scene.get("message_panel")
	var pause_sign: Control = map_scene.get("_message_pause_sign")
	_assert_true(msg_panel != null and msg_panel.get_theme_stylebox("panel") is WindowSkinStyleBox, "マップメッセージウィンドウ既定状態に WindowSkinStyleBox が適用されている")
	_assert_true(pause_sign != null and pause_sign is WindowPauseSign, "メッセージウィンドウに WindowPauseSign が組み込まれている")
	map_scene.call("_open_message", "NPC", "テストメッセージ", { "position": 0, "window_style": 0 })
	await process_frame
	_assert_true(pause_sign.visible, "メッセージ表示中はポーズサインが表示される")
	map_scene.call("_open_message", "NPC", "透明メッセージ", { "position": 0, "window_style": 1 })
	await process_frame
	_assert_true(msg_panel.get_theme_stylebox("panel") is StyleBoxEmpty, "透明ウィンドウ指定時は StyleBoxEmpty が維持される")
	map_scene.call("_close_message")
	map_scene.queue_free()
	await process_frame

	# Map Shop Scene (panels & scroll arrows)
	var shop_ps := load("res://core/scenes/map/map_shop_scene.tscn") as PackedScene
	var shop: MapShopScene = shop_ps.instantiate() as MapShopScene
	root.add_child(shop)
	await process_frame
	shop.open_shop(session, { "shop_name": "テスト屋", "purchase_only": false, "goods": [] })
	await process_frame
	var shop_panels := shop.find_children("*", "PanelContainer", true, false)
	var shop_arrows := shop.find_children("*", "WindowScrollArrowsOverlay", true, false)
	_assert_true(shop_panels.size() >= 4 and (shop_panels[0] as PanelContainer).get_theme_stylebox("panel") is WindowSkinStyleBox, "ショップ画面のウィンドウに WindowSkinStyleBox が適用されている")
	_assert_true(shop_arrows.size() >= 1, "ショップ画面に WindowScrollArrowsOverlay が組み込まれている")
	shop.queue_free()
	await process_frame

	# Database Editor (ウィンドウ見た目非変更 & システム設定追加確認)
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
	var opt := ed._system_detail_box.find_child("SystemWindowSkinOption", true, false) as OptionButton
	var edit := ed._system_detail_box.find_child("SystemWindowSkinPathEdit", true, false) as LineEdit
	_assert_true(opt != null and edit != null, "データベースエディタのシステム設定にウィンドウスキン指定UIが追加されている")
	var found_sr_label := false
	for lbl in ed._system_detail_box.find_children("*", "Label", true, false):
		if (lbl as Label).text == "クレジット用スタッフロール":
			found_sr_label = true
			break
	_assert_true(found_sr_label, "データベースエディタのシステム設定に「クレジット用スタッフロール」選択項目がある")

	var found_skin_on_editor := false
	for p in ed.find_children("*", "PanelContainer", true, false):
		if (p as PanelContainer).get_theme_stylebox("panel") is WindowSkinStyleBox:
			found_skin_on_editor = true
			break
	_assert_true(not found_skin_on_editor, "エディターUIの PanelContainer には WindowSkinStyleBox が一切適用されていない")
	ed.queue_free()
	await process_frame


func _simulate_action_press_ws(action_name: String) -> void:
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
