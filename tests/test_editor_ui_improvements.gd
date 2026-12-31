extends SceneTree

const _DisplayWindowHelper := preload("res://core/scripts/common/display_window_helper.gd")
const _EditorUiThemeHelper := preload("res://editor/scripts/editor_ui_theme_helper.gd")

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
	print("=== エディタUI・ネスト表示・マップ領域・リサイズ・SystemFont 総合テスト ===")
	await _test_editor_system_font()
	await _test_nested_event_command_editor()
	await _test_map_editor_layout_and_controls()
	await _test_window_mode_switching()

	print("=== 完了: PASS=%d / FAIL=%d ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _test_editor_system_font() -> void:
	print("--- 1. SystemFont フォールバック検証 ---")
	var sf: SystemFont = _EditorUiThemeHelper.get_editor_system_font()
	_assert(sf != null and sf is SystemFont, "EditorUiThemeHelper が SystemFont を生成する")
	var expected := PackedStringArray(["Yu Gothic UI", "Meiryo", "Noto Sans CJK JP", "sans-serif"])
	_assert(sf.font_names == expected, "SystemFont フォールバック順が仕様通り (%s)" % ", ".join(sf.font_names))

	var title_ps := load("res://editor/scenes/title_scene.tscn") as PackedScene
	var title_inst := title_ps.instantiate()
	root.add_child(title_inst)
	await process_frame
	_assert(title_inst.theme != null and title_inst.theme.default_font is SystemFont, "TitleScene に SystemFont テーマが適用されている")
	title_inst.queue_free()
	await process_frame

	var db_ps := load("res://editor/scenes/database_editor_scene.tscn") as PackedScene
	var db_inst := db_ps.instantiate()
	root.add_child(db_inst)
	await process_frame
	_assert(db_inst.theme != null and db_inst.theme.default_font is SystemFont, "DatabaseEditorScene に SystemFont テーマが適用されている")
	db_inst.queue_free()
	await process_frame


func _test_nested_event_command_editor() -> void:
	print("--- 2. イベントエディタのネスト表示・操作検証 ---")
	var ed := MapEventCommandEditor.new()
	root.add_child(ed)
	await process_frame
	_assert(ed.theme != null and ed.theme.default_font is SystemFont, "MapEventCommandEditor に SystemFont テーマが適用されている")

	# ネスト構造の既存イベントデータを作成: 条件分岐 -> (真: ループ -> ウェイト, 偽: メッセージ) + 選択肢
	var cond_cmd := MapEventCommand.create_default(MapEventCommand.TYPE_CONDITIONAL_BRANCH)
	var loop_cmd := MapEventCommand.create_default(MapEventCommand.TYPE_LOOP)
	var wait_cmd := MapEventCommand.create_default(MapEventCommand.TYPE_WAIT)
	var break_cmd := MapEventCommand.create_default(MapEventCommand.TYPE_BREAK_LOOP)
	loop_cmd["commands"] = [wait_cmd, break_cmd]
	var msg_else := MapEventCommand.create_default(MapEventCommand.TYPE_SHOW_TEXT)
	msg_else["text"] = "偽ルート"
	cond_cmd["then_commands"] = [loop_cmd]
	cond_cmd["else_commands"] = [msg_else]

	var choice_cmd := MapEventCommand.create_default(MapEventCommand.TYPE_SHOW_CHOICES)
	choice_cmd["cancel_type"] = -2
	choice_cmd["cancel_commands"] = []

	var root_cmds: Array = [cond_cmd, choice_cmd]
	ed.open_for_command_list("ネストテスト", root_cmds, false)
	await process_frame

	var row_texts: PackedStringArray = PackedStringArray()
	for i in range(ed._cmd_list.item_count):
		row_texts.push_back(ed._cmd_list.get_item_text(i))
	var joined := "\n".join(row_texts)

	_assert(joined.find("◆もし：") >= 0, "条件分岐の開始行が表示される")
	_assert(joined.find("│  ◆ループ") >= 0, "条件成立内のループが1段インデントで同一リストに展開される")
	_assert(joined.find("│  │  ◆ウェイト") >= 0, "ループ内のウェイトが2段インデントで展開される")
	_assert(joined.find("│  └ 以上繰り返し") >= 0, "ループの終端行（以上繰り返し）がインデント付きで表示される")
	_assert(joined.find("├ それ以外の場合") >= 0, "条件分岐の「それ以外の場合」が表示される")
	_assert(joined.find("│  ◆文章:") >= 0 or joined.find("偽ルート") >= 0, "条件不成立内のコマンドが同一リストに展開される")
	_assert(joined.find("└ 分岐終了") >= 0, "条件分岐・選択肢の終端行（分岐終了）が表示される")
	_assert(joined.find("├ 選択肢「はい」のとき") >= 0, "選択肢分岐の見出しが展開される")
	_assert(joined.find("├ キャンセルのとき") >= 0, "キャンセル時分岐の見出しが展開される")

	# ループ内のウェイト行を選択して「▼ 下へ」で並び替え -> loop_cmd["commands"] が直接更新されること
	var wait_row := ed._find_command_row_index(wait_cmd)
	_assert(wait_row >= 0, "ネスト内のウェイト行が検索できる")
	ed._selected_idx = wait_row
	ed._move_command(1)
	_assert(is_same(loop_cmd["commands"][0], break_cmd) and is_same(loop_cmd["commands"][1], wait_cmd), "ネスト内の並び替えが元配列に正しく反映される")

	# 「それ以外の場合」の末尾プレースホルダーを選択して新規コマンドを追加 -> else_commands に直接追加されること
	var else_ph_idx := -1
	for i in range(ed._display_rows.size()):
		var r: Dictionary = ed._display_rows[i]
		if str(r.get("kind", "")) == "placeholder" and is_same(r.get("parent_list", null), cond_cmd["else_commands"]):
			else_ph_idx = i
			break
	_assert(else_ph_idx >= 0, "「それ以外の場合」内の追加位置(◆)が存在する")
	ed._selected_idx = else_ph_idx
	ed._add_type_opt.select(0)
	ed._on_add_command(false)
	_assert((cond_cmd["else_commands"] as Array).size() == 2, "ネスト内の追加位置から else_commands へ直接コマンド追加できる")

	# 追加したコマンドを複製・削除できること
	ed._on_dup_command()
	_assert((cond_cmd["else_commands"] as Array).size() == 3, "ネスト内でコマンド複製できる")
	ed._on_del_command()
	_assert((cond_cmd["else_commands"] as Array).size() == 2, "ネスト内でコマンド削除できる")

	# 既存テスト互換: _selected_idx = 0 でルート先頭コマンドの詳細が構築できること
	ed._selected_idx = 0
	ed._rebuild_detail()
	_assert(ed._detail_box.get_child_count() > 0, "_selected_idx = 0 で詳細ペインが正常に構築される")

	ed.hide()
	ed.queue_free()
	await process_frame


func _test_map_editor_layout_and_controls() -> void:
	print("--- 3. マップエディタの領域拡大・スプリッタ・ズーム・スクロールバー検証 ---")
	var map_ps := load("res://editor/scenes/map_editor_scene.tscn") as PackedScene
	var map_ed := map_ps.instantiate()
	root.add_child(map_ed)
	await process_frame

	_assert(map_ed.theme != null and map_ed.theme.default_font is SystemFont, "MapEditorScene に SystemFont テーマが適用されている")
	var main_split := map_ed.get_node_or_null("MarginContainer/RootVBox/MainHBox")
	_assert(main_split is HSplitContainer, "マップエディタの MainHBox が HSplitContainer になっている")
	_assert(map_ed._side_split is VSplitContainer, "左ペインとマップ一覧が VSplitContainer で分割されている")
	_assert(map_ed._viewport_hscroll is HScrollBar and map_ed._viewport_vscroll is VScrollBar, "マップビューポートに水平・垂直スクロールバーが配置されている")
	_assert(map_ed.palette_scroll.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_AUTO, "タイルパレットの水平スクロールが有効になっている")
	_assert(map_ed._tileset_source_toggle_btn != null and not map_ed.tileset_source_box.visible, "タイルセット画像詳細設定が初期折りたたみ状態でパレット領域を拡大している")

	# 折りたたみボタンの動作確認
	map_ed._toggle_side_btn.button_pressed = false
	_assert(not map_ed._side_split.visible, "サイドパネル折りたたみボタンでマップ領域を最大化できる")
	map_ed._toggle_side_btn.button_pressed = true
	_assert(map_ed._side_split.visible, "サイドパネルを再表示できる")

	# 多段階ズーム確認
	var init_zoom: float = map_ed.canvas_camera.zoom.x
	map_ed._set_zoom_index(map_ed._zoom_index + 1)
	_assert(map_ed.canvas_camera.zoom.x > init_zoom, "ズーム拡大が機能する")
	map_ed._set_zoom_index(map_ed._zoom_index - 2)
	_assert(map_ed.canvas_camera.zoom.x < init_zoom, "ズーム縮小が機能する")
	map_ed._fit_map_to_viewport()
	_assert(map_ed.canvas_camera.zoom.x > 0.0, "全体表示フィットがエラーなく動作する")

	AudioManager.stop_all_audio()
	map_ed.queue_free()
	await process_frame


func _test_window_mode_switching() -> void:
	print("--- 4. エディタ画面 / ゲームプレイ画面のウィンドウ・ストレッチ設定切替検証 ---")
	_DisplayWindowHelper.apply_editor_window_mode(self)
	_assert(root.content_scale_mode == Window.CONTENT_SCALE_MODE_DISABLED, "デスクトップのエディタ画面は CONTENT_SCALE_MODE_DISABLED（リサイズ追従）")
	_assert(_DisplayWindowHelper.get_current_mode() == "editor", "現在モードが editor になる")

	_DisplayWindowHelper.apply_game_window_mode(self)
	_assert(root.content_scale_mode == Window.CONTENT_SCALE_MODE_CANVAS_ITEMS, "ゲーム画面は CONTENT_SCALE_MODE_CANVAS_ITEMS を維持")
	_assert(root.content_scale_aspect == Window.CONTENT_SCALE_ASPECT_KEEP, "ゲーム画面はアスペクト比維持 (KEEP)")
	_assert(root.content_scale_size == Vector2i(1280, 720), "ゲーム画面の基準解像度は 1280x720 を維持")
	_assert(_DisplayWindowHelper.get_current_mode() == "game", "現在モードが game になる")

	# 再度エディタに戻しても崩れないこと
	_DisplayWindowHelper.apply_editor_window_mode(self)
	_assert(root.content_scale_mode == Window.CONTENT_SCALE_MODE_DISABLED, "ゲームからエディタへ戻した際にリサイズ追従モードへ正常復帰する")
