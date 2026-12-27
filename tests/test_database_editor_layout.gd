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


func _initialize() -> void:
	print("=== DatabaseEditor レイアウト＆改行表示 検証テスト開始 ===")
	root.size = Vector2i(1280, 720)
	var scene := load("res://editor/scenes/database_editor_scene.tscn") as PackedScene
	_assert_true(scene != null, "database_editor_scene.tscn のロードに成功")
	if scene == null:
		quit(1)
		return

	var ed := scene.instantiate()
	root.add_child(ed)
	await process_frame
	await process_frame
	await process_frame

	var main_tabs: TabContainer = ed.get_node("MarginContainer/RootVBox/MainTabs")
	var find_tab := func(title: String) -> int:
		for i in range(main_tabs.get_tab_count()):
			if main_tabs.get_tab_title(i) == title:
				return i
		return -1
	var sys_tab: int = find_tab.call("システムDB")
	var battler_tab: int = find_tab.call("バトラーDB")
	var skill_tab: int = find_tab.call("スキルDB")
	var eq_tab: int = find_tab.call("装備DB")
	var cond_tab: int = find_tab.call("汎用条件DB")

	# 1. 他タブ切替でシステムDBへオーディオ設定が重複追加されないこと
	main_tabs.current_tab = sys_tab
	await process_frame
	var sys_count_before: int = ed._system_detail_box.get_child_count()
	for tab_i in [1, 5, 7, 9, 10]:
		main_tabs.current_tab = tab_i
		await process_frame
	var sys_count_after: int = ed._system_detail_box.get_child_count()
	_assert_true(sys_count_before == sys_count_after, "他タブ切替後もシステムDB子要素数が維持される (%d == %d)" % [sys_count_before, sys_count_after])

	# 2. 対象4DB（バトラー/スキル/装備/汎用条件）の左リスト折り返し・右ペイン横幅収まり検証
	for tab_i in [battler_tab, skill_tab, eq_tab, cond_tab]:
		main_tabs.current_tab = tab_i
		await process_frame
		await process_frame
		var tab_ctrl: Control = main_tabs.get_tab_control(tab_i)
		var list_ctrl: ItemList = _find_first_item_list(tab_ctrl)
		_assert_true(list_ctrl != null, "%s に ItemList が存在する" % tab_ctrl.name)
		if list_ctrl != null:
			_assert_true(
				list_ctrl.icon_mode == ItemList.ICON_MODE_TOP and list_ctrl.max_text_lines >= 2,
				"%s ItemList に複数行折り返し設定が適用されている" % tab_ctrl.name
			)
			_assert_true(not list_ctrl.get_h_scroll_bar().visible, "%s ItemList に横スクロールバーが出ない" % tab_ctrl.name)

		var sc_list: Array = []
		_collect_scroll_containers(tab_ctrl, sc_list)
		for sc: ScrollContainer in sc_list:
			if not sc.is_visible_in_tree():
				continue
			var content_min_x := 0.0
			if sc.get_child_count() > 0 and sc.get_child(0) is Control:
				content_min_x = (sc.get_child(0) as Control).get_combined_minimum_size().x
			_assert_true(
				not sc.get_h_scroll_bar().visible and content_min_x <= sc.size.x,
				"%s/%s 横幅がコンテナ内に収まる (%.1f <= %.1f)" % [tab_ctrl.name, sc.name, content_min_x, sc.size.x]
			)

	# 3. バトラーDBの全サブタブ（味方・敵両方）とスキルDB（パッシブ含む）で横幅超過がないこと
	main_tabs.current_tab = battler_tab
	await process_frame
	for idx in range(ed._battler_db.battlers.size()):
		var b = ed._battler_db.battlers[idx]
		if b == null:
			continue
		ed._selected_battler_idx = idx
		ed._rebuild_battler_detail()
		await process_frame
		var b_tabs: TabContainer = ed._battler_detail_tabs
		for st in range(b_tabs.get_tab_count()):
			b_tabs.current_tab = st
			await process_frame
			var sc: ScrollContainer = b_tabs.get_tab_control(st) as ScrollContainer
			if sc != null and sc.get_child_count() > 0:
				var min_x: float = (sc.get_child(0) as Control).get_combined_minimum_size().x
				_assert_true(min_x <= sc.size.x, "バトラー[%d:%s] サブタブ%d 横収まり (%.1f <= %.1f)" % [idx, b.display_name, st, min_x, sc.size.x])

	# 4. 装備DBの「装備時スキル習得」チェックボックス（データ名+ID）が折り返して右端からはみ出さないこと
	main_tabs.current_tab = eq_tab
	await process_frame
	await process_frame
	var eq_right: Control = main_tabs.get_tab_control(eq_tab).get_child(1)
	var wrapped_cb_count := 0
	var overflow_cb_count := 0
	var cbs: Array = []
	_collect_checkboxes(eq_right, cbs)
	for cb: CheckBox in cbs:
		if not cb.is_visible_in_tree():
			continue
		if cb.autowrap_mode != TextServer.AUTOWRAP_OFF and cb.size.y > 40.0:
			wrapped_cb_count += 1
		if cb.get_global_rect().end.x > eq_right.get_global_rect().end.x + 1.0:
			overflow_cb_count += 1
	_assert_true(wrapped_cb_count > 0 and overflow_cb_count == 0, "装備DB CheckBox 改行表示かつはみ出しなし (wrapped=%d, overflow=%d)" % [wrapped_cb_count, overflow_cb_count])

	# 5. 装備DB「ステータス変化」タブ（StatModifierProfileEditor）の横収まり検証
	var eq_tabs: TabContainer = eq_right.get_child(0) as TabContainer
	eq_tabs.current_tab = 1
	await process_frame
	await process_frame
	var prof_sc: ScrollContainer = eq_tabs.get_tab_control(1).get_child(0) as ScrollContainer
	var prof_min_x: float = (prof_sc.get_child(0) as Control).get_combined_minimum_size().x
	_assert_true(not prof_sc.get_h_scroll_bar().visible and prof_min_x <= prof_sc.size.x, "装備DB ステータス変化タブ 横収まり (%.1f <= %.1f)" % [prof_min_x, prof_sc.size.x])

	# 6. 汎用条件DBのフラグ条件にてフラグIDが二重表示されないこと
	main_tabs.current_tab = cond_tab
	await process_frame
	await process_frame
	var cond_right: Control = main_tabs.get_tab_control(cond_tab).get_child(1)
	var cond_cbs: Array = []
	_collect_checkboxes(cond_right, cond_cbs)
	var found_boss_flag := false
	var has_duplicate_flag_id := false
	for cb: CheckBox in cond_cbs:
		if "ボス撃破フラグ" in cb.text:
			found_boss_flag = true
			_assert_true(cb.text == "ボス撃破フラグ (boss_defeated)", "汎用条件DB フラグ条件表示が正常 (actual='%s')" % cb.text)
			if "(boss_defeated) (boss_defeated)" in cb.text:
				has_duplicate_flag_id = true
	_assert_true(found_boss_flag and not has_duplicate_flag_id, "汎用条件DB フラグ条件にフラグID二重表示がない")

	print("=== 結果: PASS=%d / FAIL=%d ===" % [_passed, _failed])
	ed.queue_free()
	quit(0 if _failed == 0 else 1)


func _find_first_item_list(node: Node) -> ItemList:
	if node is ItemList:
		return node as ItemList
	for c in node.get_children():
		var r := _find_first_item_list(c)
		if r != null:
			return r
	return null


func _collect_scroll_containers(node: Node, out: Array) -> void:
	if node is ScrollContainer:
		out.append(node)
	for c in node.get_children():
		_collect_scroll_containers(c, out)


func _collect_checkboxes(node: Node, out: Array) -> void:
	if node is CheckBox:
		out.append(node)
	for c in node.get_children():
		_collect_checkboxes(c, out)
