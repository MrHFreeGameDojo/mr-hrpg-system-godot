extends SceneTree

const _TouchUiHelper := preload("res://core/scripts/common/touch_ui_helper.gd")
const _EditorUiThemeHelper := preload("res://editor/scripts/editor_ui_theme_helper.gd")
const _EditorTouchAndKeyboardHelper := preload("res://editor/scripts/editor_touch_and_keyboard_helper.gd")

var _passed: int = 0
var _failed: int = 0


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % msg)
	else:
		_failed += 1
		printerr("[FAIL] %s" % msg)


func _initialize() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	print("=== エディタUI 6項目改善 総合テスト開始 ===")
	await _test_android_editor_sizing_and_touch_scroll()
	await _test_touch_option_picker_and_cleanup()
	await _test_android_map_list_visibility()
	await _test_virtual_keyboard_auto_scroll()
	await _test_map_editor_event_name_caret_and_unified_settings()
	await _test_database_editor_reorganized_tabs()

	_TouchUiHelper.clear_test_overrides()
	_EditorTouchAndKeyboardHelper.clear_test_virtual_keyboard_height()
	print("=== 完了: PASS=%d / FAIL=%d ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _test_android_editor_sizing_and_touch_scroll() -> void:
	print("--- 1 & 6. Android版エディタUIサイズ拡大・タッチスクロールボタン検証 ---")
	# PC環境
	_TouchUiHelper.set_test_overrides(false, false)
	var pc_theme: Theme = _EditorUiThemeHelper.get_editor_theme()
	_assert(pc_theme.default_font_size == _EditorUiThemeHelper.DEFAULT_EDITOR_FONT_SIZE, "PC版エディタテーマは通常フォントサイズ(14px)")

	# Android環境
	_TouchUiHelper.set_test_overrides(true, true)
	var and_theme: Theme = _EditorUiThemeHelper.get_editor_theme()
	_assert(and_theme.default_font_size == _EditorUiThemeHelper.ANDROID_EDITOR_FONT_SIZE, "Android版エディタテーマは視認性バランス調整済みフォントサイズ(%dpx)" % _EditorUiThemeHelper.ANDROID_EDITOR_FONT_SIZE)
	_assert(and_theme.get_constant("separation", "HSplitContainer") >= 12, "Android版はスプリッタ間隔がタッチ用に確保されている")
	_assert(_TouchUiHelper.TOUCH_SCROLLBAR_THICKNESS >= 20 and _TouchUiHelper.TOUCH_SCROLLBAR_THICKNESS <= 28, "タッチスクロールバー幅が操作性と視認性を両立している (%dpx)" % _TouchUiHelper.TOUCH_SCROLLBAR_THICKNESS)

	# ScrollContainer + ボタンに装着して検証
	var host := Control.new()
	host.size = Vector2(800, 600)
	root.add_child(host)
	_EditorUiThemeHelper.apply_editor_theme(host)
	var helper := _EditorTouchAndKeyboardHelper.attach_to(host, true, true)

	var sc := ScrollContainer.new()
	sc.position = Vector2(0, 0)
	sc.size = Vector2(500, 260)
	host.add_child(sc)

	var vb := VBoxContainer.new()
	vb.custom_minimum_size = Vector2(460, 0)
	sc.add_child(vb)

	var first_btn: Button = null
	for i in range(20):
		var b := Button.new()
		b.text = "項目 %d" % (i + 1)
		vb.add_child(b)
		if first_btn == null:
			first_btn = b

	await process_frame
	await process_frame

	_assert(first_btn.custom_minimum_size.y >= _EditorUiThemeHelper.ANDROID_MIN_CONTROL_HEIGHT, "Android版でボタン最小高さが%.0fpx以上に自動設定される" % _EditorUiThemeHelper.ANDROID_MIN_CONTROL_HEIGHT)
	_assert(sc.scroll_deadzone >= _TouchUiHelper.TOUCH_SCROLL_DEADZONE, "ScrollContainer の scroll_deadzone がタッチ操作用に設定される")
	_assert(sc.get_child_count() == 1, "ScrollContainer に余計な子ノードを追加せずレイアウトを壊さない")
	_assert(helper._scroll_button_entries.size() >= 1, "タッチ用 ▲/▼ スクロールボタンがフローティング装着されている")

	# ▼ボタン押下でスクロールが進むこと
	var entry: Dictionary = helper._scroll_button_entries[0]
	var down_btn := entry["down_btn"] as Button
	var up_btn := entry["up_btn"] as Button
	_assert(up_btn != null and down_btn != null, "▲/▼ スクロールボタンインスタンスが存在する")
	var before_y := sc.scroll_vertical
	down_btn.button_down.emit()
	down_btn.button_up.emit()
	_assert(sc.scroll_vertical > before_y, "▼ボタンタップで下にスクロールする (%d -> %d)" % [before_y, sc.scroll_vertical])
	var mid_y := sc.scroll_vertical
	up_btn.button_down.emit()
	up_btn.button_up.emit()
	_assert(sc.scroll_vertical < mid_y, "▲ボタンタップで上にスクロールする (%d -> %d)" % [mid_y, sc.scroll_vertical])

	host.queue_free()
	await process_frame

	# Android論理解像度 (1200x675) でエディタータイトル画面が見切れないことを検証
	var title_ps := load("res://editor/scenes/title_scene.tscn") as PackedScene
	var title_inst := title_ps.instantiate() as Control
	title_inst.set_anchors_preset(Control.PRESET_TOP_LEFT)
	title_inst.size = Vector2(1200.0, 675.0)
	root.add_child(title_inst)
	await process_frame
	await process_frame
	var title_panel := title_inst.get_node_or_null("CenterContainer/PanelContainer") as PanelContainer
	_assert(title_panel != null, "Androidタイトル画面の PanelContainer が存在する")
	if title_panel != null:
		var panel_min := title_panel.get_combined_minimum_size()
		_assert(panel_min.y <= 675.0 - 24.0, "Androidタイトル画面の高さ(%.1fpx)が論理ビューポート高(675px)内に余裕をもって収まる" % panel_min.y)
		_assert(panel_min.x <= 1200.0 - 24.0, "Androidタイトル画面の幅(%.1fpx)が論理ビューポート幅(1200px)内に収まる" % panel_min.x)
	title_inst.queue_free()
	await process_frame
	_TouchUiHelper.clear_test_overrides()


func _test_virtual_keyboard_auto_scroll() -> void:
	print("--- 2. 仮想キーボード表示時の自動スクロール・一時スペーサー検証 ---")
	_EditorTouchAndKeyboardHelper.clear_test_virtual_keyboard_height()
	var host := Control.new()
	host.size = Vector2(800, 600)
	root.add_child(host)
	var helper := _EditorTouchAndKeyboardHelper.attach_to(host, false, false)

	var sc := ScrollContainer.new()
	sc.position = Vector2(0, 0)
	sc.size = Vector2(600, 560)
	host.add_child(sc)

	var vb := VBoxContainer.new()
	vb.custom_minimum_size = Vector2(560, 0)
	sc.add_child(vb)

	var bottom_edit: LineEdit = null
	for i in range(18):
		var le := LineEdit.new()
		le.custom_minimum_size = Vector2(400, 36)
		le.text = "入力欄 %d" % (i + 1)
		vb.add_child(le)
		bottom_edit = le

	await process_frame
	await process_frame

	# 最下部付近の入力欄にフォーカス＋仮想キーボード300px出現をシミュレート
	bottom_edit.grab_focus()
	_EditorTouchAndKeyboardHelper.set_test_virtual_keyboard_height(300)
	await process_frame
	await process_frame
	await process_frame

	var spacer := vb.get_node_or_null(_EditorTouchAndKeyboardHelper.SPACER_NODE_NAME) as Control
	_assert(spacer != null and spacer.custom_minimum_size.y > 0.0, "仮想キーボード表示時に ScrollContainer 下部へ一時スペーサーが自動挿入される")
	_assert(sc.scroll_vertical > 0, "最下部入力欄が仮想キーボードに隠れない位置へ自動スクロールした (scroll_vertical=%d)" % sc.scroll_vertical)

	# キーボードを閉じるとスペーサーが自動除去されること
	_EditorTouchAndKeyboardHelper.set_test_virtual_keyboard_height(0)
	await process_frame
	await process_frame
	_assert(helper._active_spacer_node == null, "仮想キーボード閉鎖後に一時スペーサーが自動解除される")

	_EditorTouchAndKeyboardHelper.clear_test_virtual_keyboard_height()
	host.queue_free()
	await process_frame


func _test_map_editor_event_name_caret_and_unified_settings() -> void:
	print("--- 3 & 4. マップエディタ：イベント名キャレット保持 & マップ設定ウィンドウ統合検証 ---")
	var map_ps := load("res://editor/scenes/map_editor_scene.tscn") as PackedScene
	var map_ed := map_ps.instantiate()
	root.add_child(map_ed)
	await process_frame

	# イベント追加＆イベント名入力時のキャレット維持検証
	map_ed._on_add_event_pressed()
	await process_frame
	map_ed.ev_name_edit.grab_focus()
	map_ed.ev_name_edit.text = "村人"
	map_ed.ev_name_edit.caret_column = 2
	map_ed.ev_name_edit.text_changed.emit("村人")
	_assert(map_ed.ev_name_edit.caret_column == 2, "イベント名入力後にカーソル位置(caret_column=2)が左端へ戻らず維持される")
	map_ed.ev_name_edit.text = "村人A"
	map_ed.ev_name_edit.caret_column = 3
	map_ed.ev_name_edit.text_changed.emit("村人A")
	_assert(map_ed.ev_name_edit.caret_column == 3, "連続入力後もカーソル位置(caret_column=3)が維持される")
	var list_txt: String = map_ed.event_list.get_item_text(map_ed._selected_event_idx)
	_assert(list_txt.find("村人A") >= 0, "イベント一覧の表示名もリアルタイム更新される (%s)" % list_txt)

	# マップ設定バーの整理と統合ウィンドウ5タブ検証
	var toolbar := map_ed.map_name_edit.get_parent() as Container
	var toolbar_btn_texts: Array[String] = []
	for ch in toolbar.get_children():
		if ch is Button and not (ch is OptionButton):
			toolbar_btn_texts.append((ch as Button).text)
	_assert(toolbar_btn_texts.has("マップ設定..."), "マップ設定バーに統合ボタン「マップ設定...」が存在する")
	_assert(not toolbar_btn_texts.any(func(t: String) -> bool: return t.begins_with("BGM:") or t.begins_with("エンカウント:") or t.begins_with("戦闘背景:") or t.begins_with("遠景/フォグ:")), "重複していた個別設定ボタンがマップ設定バーから整理されている")

	_assert(map_ed._map_settings_dialog != null and map_ed._map_settings_dialog.title == "マップ設定", "統合ウィンドウのタイトルが「マップ設定」になっている")
	_assert(map_ed._map_settings_tabs != null and map_ed._map_settings_tabs.get_tab_count() == 5, "マップ設定ウィンドウに5タブが統合されている (actual=%d)" % (map_ed._map_settings_tabs.get_tab_count() if map_ed._map_settings_tabs != null else -1))

	var expected_tabs := ["基本（天候・ループ）", "マップBGM", "遠景・フォグ", "エンカウント", "戦闘背景"]
	for ti in range(expected_tabs.size()):
		_assert(map_ed._map_settings_tabs.get_tab_title(ti) == expected_tabs[ti], "タブ%dが「%s」になっている" % [ti, expected_tabs[ti]])

	# 各個別オープン入口が統合ウィンドウの対応タブを開くこと（後方互換確認）
	map_ed._open_map_bgm_dialog()
	_assert(map_ed._map_settings_dialog.visible and map_ed._map_settings_tabs.current_tab == 1, "_open_map_bgm_dialog でマップBGMタブ(1)が開く")
	map_ed._open_map_backdrop_dialog()
	_assert(map_ed._map_settings_tabs.current_tab == 2, "_open_map_backdrop_dialog で遠景・フォグタブ(2)が開く")
	map_ed._open_encounter_dialog()
	_assert(map_ed._map_settings_tabs.current_tab == 3, "_open_encounter_dialog でエンカウントタブ(3)が開く")
	map_ed._open_map_battle_bg_dialog()
	_assert(map_ed._map_settings_tabs.current_tab == 4, "_open_map_battle_bg_dialog で戦闘背景タブ(4)が開く")

	# マップ設定タブのクリップ＆縦スクロール＆高さ不変検証
	_assert(map_ed._map_settings_tabs.clip_contents, "MapSettingsTabs に clip_contents が有効で下に伸びない")
	_assert(not map_ed._map_settings_dialog.wrap_controls, "MapSettingsDialog の wrap_controls が false（子サイズで下に伸びない）")
	map_ed._map_settings_tabs.current_tab = 0
	await process_frame
	var base_dlg_h: int = map_ed._map_settings_dialog.size.y
	for ti in range(map_ed._map_settings_tabs.get_tab_count()):
		map_ed._map_settings_tabs.current_tab = ti
		await process_frame
		var tab_ctrl := map_ed._map_settings_tabs.get_tab_control(ti) as Control
		_assert(tab_ctrl is ScrollContainer and tab_ctrl.clip_contents, "マップ設定タブ%d (%s) が ScrollContainer かつ clip_contents 有効" % [ti, expected_tabs[ti]])
		_assert(map_ed._map_settings_dialog.size.y == base_dlg_h, "マップ設定タブ%d (%s) 切替時にダイアログ高さが変化しない (%d == %d)" % [ti, expected_tabs[ti], map_ed._map_settings_dialog.size.y, base_dlg_h])
	map_ed._map_settings_dialog.hide()

	# 全モード切替時のサイドパネル横幅統一検証
	var left_panel := map_ed._side_split.get_node("LeftPanel") as PanelContainer
	map_ed._set_edit_mode(map_ed.EditMode.ENTITIES)
	await process_frame
	var entity_w: float = left_panel.size.x
	for mode_info in [
		{ "mode": map_ed.EditMode.LAYER1, "name": "レイヤー1" },
		{ "mode": map_ed.EditMode.LAYER2, "name": "レイヤー2" },
		{ "mode": map_ed.EditMode.LAYER3, "name": "レイヤー3" },
		{ "mode": map_ed.EditMode.PASSABILITY, "name": "通行設定" },
		{ "mode": map_ed.EditMode.REGION, "name": "リージョン" },
	]:
		map_ed._set_edit_mode(int(mode_info["mode"]))
		await process_frame
		_assert(is_equal_approx(left_panel.size.x, entity_w), "%s モードのサイドパネル幅(%.1f)がキャラ/イベント時(%.1f)と一致" % [str(mode_info["name"]), left_panel.size.x, entity_w])

	AudioManager.stop_all_audio()
	map_ed.queue_free()
	await process_frame


func _test_database_editor_reorganized_tabs() -> void:
	print("--- 5. データベースエディタ（バトラーDB〜システムDB）全15タブ構築検証 ---")
	var db_ps := load("res://editor/scenes/database_editor_scene.tscn") as PackedScene
	var db_ed := db_ps.instantiate()
	root.add_child(db_ed)
	await process_frame

	var tabs := db_ed.get_node("MarginContainer/RootVBox/MainTabs") as TabContainer
	var target_tab_names := [
		"バトラーDB",
		"敵グループDB",
		"職業DB",
		"極意強化DB",
		"スキルDB",
		"装備DB",
		"装備スロットDB",
		"錬成装備効果DB",
		"属性DB",
		"状態異常DB",
		"汎用条件DB",
		"汎用タグ判定DB",
		"戦闘難易度DB",
		"位置設定DB",
		"システムDB",
	]
	var checked_count := 0
	for tname: String in target_tab_names:
		var idx := -1
		for i in range(tabs.get_tab_count()):
			if tabs.get_tab_title(i) == tname:
				idx = i
				break
		_assert(idx >= 0, "タブ「%s」が存在する" % tname)
		if idx >= 0:
			tabs.current_tab = idx
			await process_frame
			checked_count += 1
	_assert(checked_count == target_tab_names.size(), "バトラーDB〜システムDBの全%dタブがエラーなく切り替え・構築できた" % target_tab_names.size())

	db_ed.queue_free()
	await process_frame


func _test_touch_option_picker_and_cleanup() -> void:
	print("--- 7. タッチ用長い OptionButton ピッカー & 破棄ノードクリーンアップ検証 ---")
	_TouchUiHelper.set_test_overrides(true, true)
	var host := Control.new()
	host.size = Vector2(1200, 675)
	root.add_child(host)
	var helper := _EditorTouchAndKeyboardHelper.attach_to(host, true, true)

	# 20項目持つ画像選択相当の OptionButton で末尾(19)を選択状態から先頭付近(1)へ変更
	var opt := OptionButton.new()
	for i in range(20):
		opt.add_item("立ち絵_%02d.png" % i, i)
	opt.select(19)
	host.add_child(opt)

	var emitted_box: Array[int] = [-1]
	opt.item_selected.connect(func(idx: int) -> void:
		emitted_box[0] = idx
	)

	# 遅延装飾の完了を待つ
	await process_frame
	await process_frame

	opt.get_popup().about_to_popup.emit()
	await process_frame
	await process_frame

	_assert(helper._option_picker_dialog != null and helper._option_picker_dialog.visible, "長い OptionButton 開閉時にタッチ用検索付き一覧ピッカーが表示される")
	_assert(helper._option_picker_list != null and helper._option_picker_list.item_count == 20, "ピッカー一覧に全20項目が展開される")
	if helper._option_picker_list != null:
		helper._option_picker_list.select(1)
		helper._confirm_option_picker_selection()
		helper._option_picker_dialog.hide()
	_assert(opt.selected == 1 and emitted_box[0] == 1, "上部項目(index=1)を決定すると最下部へ戻らず正しく選択される (selected=%d, emitted=%d)" % [opt.selected, emitted_box[0]])

	# ScrollContainer の動的追加→破棄で _attached_targets がリークしないこと
	var sc := ScrollContainer.new()
	sc.size = Vector2(300, 240)
	host.add_child(sc)
	await process_frame
	await process_frame
	var before_cnt: int = helper._attached_targets.size()
	_assert(before_cnt >= 1, "動的追加された ScrollContainer が遅延装飾で登録される")
	sc.queue_free()
	await process_frame
	await process_frame
	_assert(helper._attached_targets.size() < before_cnt, "破棄された ScrollContainer が _attached_targets から自動クリーンアップされる")

	host.queue_free()
	await process_frame
	_TouchUiHelper.clear_test_overrides()


func _test_android_map_list_visibility() -> void:
	print("--- 8. Android版マップエディタ：サイドパネルのマップ一覧表示高さ検証 ---")
	_TouchUiHelper.set_test_overrides(true, true)
	var map_ps := load("res://editor/scenes/map_editor_scene.tscn") as PackedScene
	var map_ed := map_ps.instantiate() as Control
	map_ed.set_anchors_preset(Control.PRESET_TOP_LEFT)
	map_ed.size = Vector2(1200.0, 675.0)
	root.add_child(map_ed)
	await process_frame
	await process_frame

	var map_list := map_ed.get("_map_list") as ItemList
	_assert(map_list != null, "Android版マップエディタに _map_list が存在する")
	if map_list != null:
		_assert(map_list.custom_minimum_size.y >= 100.0, "Android版マップ一覧に十分な最小高さ(%.1fpx)が確保されている" % map_list.custom_minimum_size.y)
		_assert(map_list.size.y >= 80.0, "Android版(1200x675)でマップ一覧の実描画高さ(%.1fpx)が潰れず確保されている" % map_list.size.y)
		_assert(map_list.item_count >= 1, "マップ一覧にマップ項目が表示されている (count=%d)" % map_list.item_count)

	AudioManager.stop_all_audio()
	map_ed.queue_free()
	await process_frame
	_TouchUiHelper.clear_test_overrides()
