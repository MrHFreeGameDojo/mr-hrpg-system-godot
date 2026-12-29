extends SceneTree

## 隊列歩行・メニュー並び替え（システムDB設定・個別禁止含む）・マップ名表示の総合検証テスト。

const MAP_MENU_SCENE_PATH := "res://core/scenes/map/map_menu_scene.tscn"
const MAP_PROTO_SCENE_PATH := "res://core/scenes/map/map_prototype_scene.tscn"

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	call_deferred("_run_and_quit")


func _run_and_quit() -> void:
	print("=== test_followers_formation_and_map_name 開始 ===")
	await _test_system_db_and_event_command()
	await _test_followers_walking_and_edges()
	await _test_menu_formation_ui_and_locks()
	await _test_map_name_display_window()
	await _test_editor_scripts_load_and_save_persistence()
	print("=== 完了: PASS=%d / FAIL=%d ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % msg)
	else:
		_failed += 1
		printerr("[FAIL] %s" % msg)


func _assert_eq(actual: Variant, expected: Variant, msg: String) -> void:
	_assert(actual == expected, "%s (actual=%s, expected=%s)" % [msg, str(actual), str(expected)])


func _make_test_session_with_3_allies() -> MapRuntimeSession:
	var session := MapRuntimeSession.new()
	session.initialize_from_databases(false)
	var sys_db := GameSystemDatabase.new()
	sys_db.max_party_members = 4
	session.system_db = sys_db

	var chips := MapViewNode.list_charachip_paths()
	var chip_a: String = chips[0] if chips.size() > 0 else "res://resources/rtp/notprodact/graphics/charachip/Nakasuma_Blocka.png"
	var chip_b: String = chips[1] if chips.size() > 1 else chip_a
	var chip_c: String = chips[2] if chips.size() > 2 else chip_a

	var bdb := BattlerDatabase.new()
	var a1 := BattlerData.new()
	a1.battler_id = "ally_hero"
	a1.display_name = "主人公"
	a1.is_ally = true
	a1.max_hp = 200
	a1.max_mp = 50
	a1.walk_graphic_path = chip_a

	var a2 := BattlerData.new()
	a2.battler_id = "ally_mage"
	a2.display_name = "魔法使い"
	a2.is_ally = true
	a2.max_hp = 120
	a2.max_mp = 100
	a2.walk_graphic_path = chip_b

	var a3 := BattlerData.new()
	a3.battler_id = "ally_knight"
	a3.display_name = "騎士"
	a3.is_ally = true
	a3.max_hp = 260
	a3.max_mp = 30
	a3.walk_graphic_path = chip_c

	var a4 := BattlerData.new()
	a4.battler_id = "ally_thief"
	a4.display_name = "盗賊"
	a4.is_ally = true
	a4.max_hp = 160
	a4.max_mp = 40
	a4.walk_graphic_path = chip_a

	bdb.battlers = [a1, a2, a3, a4]
	session.battler_db = bdb

	session.add_party_member("ally_hero", true)
	session.add_party_member("ally_mage", true)
	session.add_party_member("ally_knight", true)
	return session


func _make_walkable_test_map(map_id: String, map_name: String) -> MapData:
	var md := MapData.new()
	md.map_id = map_id
	md.map_name = map_name
	md.width = 10
	md.height = 10
	md.player_start_pos = Vector2i(2, 5)
	md.ensure_layer_sizes()
	# 全マスを共通透明通行可能 (-3) にし、(6, 5) に共通透明通行不可 (-2) の壁を設置
	for y in range(md.height):
		for x in range(md.width):
			md.set_tile(1, Vector2i(x, y), -3)
	md.set_tile(1, Vector2i(6, 5), -2)
	return md


func _test_system_db_and_event_command() -> void:
	print("--- 1. システムDB設定 & 個別禁止イベントコマンド検証 ---")
	var sys := GameSystemDatabase.new()
	_assert(bool(sys.show_menu_formation_command), "GameSystemDatabase.show_menu_formation_command の既定値が true")
	sys.show_menu_formation_command = false
	_assert(not bool(sys.show_menu_formation_command), "show_menu_formation_command を false に変更できる")

	var found_in_list := false
	for entry: Dictionary in MapEventCommand.COMMAND_TYPE_LIST:
		if str(entry.get("type", "")) == MapEventCommand.TYPE_CHANGE_ACTOR_FORMATION_LOCK:
			found_in_list = true
			break
	_assert(found_in_list, "COMMAND_TYPE_LIST に味方の並び替えの個別禁止が登録されている")
	_assert(MapEventCommand.is_state_command_type(MapEventCommand.TYPE_CHANGE_ACTOR_FORMATION_LOCK), "味方の並び替えの個別禁止は state command")

	var session := _make_test_session_with_3_allies()
	_assert(not session.followers_enabled, "初期状態: 隊列歩行が OFF (false)")
	_assert(session.map_name_display_enabled, "初期状態: マップ名表示が ON (true)")
	_assert(not session.formation_disabled, "初期状態: 並び替え許可 (formation_disabled=false)")

	var lock_cmd := MapEventCommand.create_default(MapEventCommand.TYPE_CHANGE_ACTOR_FORMATION_LOCK)
	lock_cmd["actor_id"] = "ally_hero"
	lock_cmd["locked"] = true
	var summary := MapEventCommand.format_summary(lock_cmd, { "battler_db": session.battler_db })
	_assert(summary.contains("味方の並び替えの個別禁止") and summary.contains("主人公") and summary.contains("ON"), "個別禁止コマンドの要約表示が正しい: %s" % summary)

	MapEventCommand.apply_state_command(lock_cmd, session)
	_assert(session.is_actor_formation_locked("ally_hero"), "個別禁止ONがセッションへ反映された")
	_assert(session.is_party_member_formation_locked(0), "パーティ0番目(主人公)が個別禁止と判定される")
	_assert(not session.is_party_member_formation_locked(1), "パーティ1番目(魔法使い)は並び替え可能")

	var swap_blocked_1 := session.swap_party_members(0, 1)
	_assert(not bool(swap_blocked_1.get("ok", false)), "個別禁止キャラを1人目にした並び替えは拒否される")
	var swap_blocked_2 := session.swap_party_members(1, 0)
	_assert(not bool(swap_blocked_2.get("ok", false)), "個別禁止キャラを2人目にした並び替えは拒否される")

	var swap_ok := session.swap_party_members(1, 2)
	_assert(bool(swap_ok.get("ok", false)), "禁止されていない2人目と3人目の並び替えは成功する")
	_assert_eq(session.party[1].get_source_data().battler_id, "ally_knight", "並び替え後に2人目が騎士になる")
	_assert_eq(session.party[2].get_source_data().battler_id, "ally_mage", "並び替え後に3人目が魔法使いになる")

	lock_cmd["locked"] = false
	MapEventCommand.apply_state_command(lock_cmd, session)
	_assert(not session.is_actor_formation_locked("ally_hero"), "個別禁止OFFで解除された")
	var swap_hero_ok := session.swap_party_members(0, 1)
	_assert(bool(swap_hero_ok.get("ok", false)), "解除後は主人公も並び替えできる")

	# 全体禁止時の拒否確認
	session.set_system_restriction("formation", true)
	_assert(not session.can_execute_formation(), "formation_disabled=true 時は can_execute_formation が false")
	var swap_denied := session.swap_party_members(0, 1)
	_assert(not bool(swap_denied.get("ok", false)), "並び替え禁止中は swap_party_members が拒否される")
	session.set_system_restriction("formation", false)


func _test_followers_walking_and_edges() -> void:
	print("--- 2. マップ上の隊列歩行・壁衝突・場所移動・パーティ変動同期 ---")
	var session := _make_test_session_with_3_allies()
	var map_view := MapViewNode.new()
	root.add_child(map_view)
	await process_frame

	var md := _make_walkable_test_map("test_walk_map", "テスト草原")
	map_view.load_map(md, null, false)
	map_view.rebuild_characters(session)

	var player := map_view.get_player_node()
	var followers := map_view.get_follower_nodes()
	_assert(player != null, "プレイヤーノード生成成功")
	_assert_eq(followers.size(), 2, "3人パーティで後続フォロワーが2体生成される")
	_assert(not followers[0].visible and not followers[1].visible, "初期状態(OFF)ではフォロワーは非表示")

	# イベントコマンド「隊列歩行の変更」ON で即時反映
	var f_on := MapEventCommand.create_default(MapEventCommand.TYPE_CHANGE_FOLLOWERS)
	f_on["enabled"] = true
	MapEventCommand.apply_state_command(f_on, session)
	map_view.sync_followers_from_session(session, false)
	followers = map_view.get_follower_nodes()
	_assert(followers[0].visible and followers[1].visible, "隊列ON切替でフォロワーが即座に表示される")
	_assert_eq(followers[0].grid_pos, player.grid_pos, "ON直後は2人目が先頭位置に集合している")
	_assert_eq(followers[1].grid_pos, player.grid_pos, "ON直後は3人目が先頭位置に集合している")

	# 1歩目: (2,5) -> (3,5)
	_assert(map_view.try_move_character(player, MapEventData.Direction.RIGHT), "1歩目の右移動開始")
	player.complete_current_step_immediately()
	for fn in followers:
		fn.complete_current_step_immediately()
	_assert_eq(player.grid_pos, Vector2i(3, 5), "1歩目後リーダー座標が (3,5)")
	_assert_eq(followers[0].grid_pos, Vector2i(2, 5), "1歩目後2人目がリーダー直前位置 (2,5) へ追従")
	_assert_eq(followers[1].grid_pos, Vector2i(2, 5), "1歩目後3人目はまだ開始位置 (2,5) で待機")

	# 2歩目: (3,5) -> (4,5)
	_assert(map_view.try_move_character(player, MapEventData.Direction.RIGHT), "2歩目の右移動開始")
	player.complete_current_step_immediately()
	for fn in followers:
		fn.complete_current_step_immediately()
	_assert_eq(player.grid_pos, Vector2i(4, 5), "2歩目後リーダー座標が (4,5)")
	_assert_eq(followers[0].grid_pos, Vector2i(3, 5), "2歩目後2人目が (3,5) へ追従")
	_assert_eq(followers[1].grid_pos, Vector2i(2, 5), "2歩目後3人目が (2,5) に待機（1マスずつ間隔）")

	# 3歩目: (4,5) -> (5,5)
	_assert(map_view.try_move_character(player, MapEventData.Direction.RIGHT), "3歩目の右移動開始")
	player.complete_current_step_immediately()
	for fn in followers:
		fn.complete_current_step_immediately()
	_assert_eq(player.grid_pos, Vector2i(5, 5), "3歩目後リーダー座標が (5,5)")
	_assert_eq(followers[0].grid_pos, Vector2i(4, 5), "3歩目後2人目が (4,5) へ追従")
	_assert_eq(followers[1].grid_pos, Vector2i(3, 5), "3歩目後3人目が (3,5) へ追従")

	# 壁衝突テスト: (6,5) は通行不可 (-2)。リーダーが移動失敗したとき、フォロワーが動かずすり抜けないこと
	var moved_wall := map_view.try_move_character(player, MapEventData.Direction.RIGHT)
	_assert(not moved_wall, "壁(6,5)への移動はブロックされる")
	_assert_eq(followers[0].grid_pos, Vector2i(4, 5), "壁衝突時に2人目が不自然に動かない")
	_assert_eq(followers[1].grid_pos, Vector2i(3, 5), "壁衝突時に3人目が不自然に動かない")

	# 並び替えによる即時見た目同期
	var chip_before_0 := player.get_charachip_path()
	var chip_before_1 := followers[0].get_charachip_path()
	session.swap_party_members(0, 1)
	map_view.sync_followers_from_session(session, false)
	_assert_eq(player.get_charachip_path(), chip_before_1, "並び替え後リーダーの歩行画像が元2人目のものへ即時同期")
	_assert_eq(followers[0].get_charachip_path(), chip_before_0, "並び替え後2人目の歩行画像が元リーダーのものへ即時同期")
	_assert_eq(followers[0].grid_pos, Vector2i(4, 5), "並び替え後も隊列位置が維持される")

	# パーティ加入・離脱の即時同期
	session.add_party_member("ally_thief", true)
	map_view.sync_followers_from_session(session, false)
	_assert_eq(map_view.get_follower_nodes().size(), 3, "4人目加入でフォロワーが3体に即時増加")
	session.remove_party_member("ally_thief")
	map_view.sync_followers_from_session(session, false)
	_assert_eq(map_view.get_follower_nodes().size(), 2, "4人目離脱でフォロワーが2体に即時減少")

	# 1人以下になった際に古い移動履歴がクリアされ、再加入時にワープしないこと
	session.remove_party_member("ally_knight")
	session.remove_party_member("ally_hero")
	map_view.sync_followers_from_session(session, false)
	_assert_eq(map_view.get_follower_nodes().size(), 0, "パーティ1人化でフォロワーが0体になる")
	_assert(map_view.get_leader_trail().is_empty(), "パーティ1人化で古い移動履歴がクリアされる")
	session.add_party_member("ally_knight", true)
	map_view.sync_followers_from_session(session, false)
	followers = map_view.get_follower_nodes()
	_assert_eq(followers.size(), 1, "再加入でフォロワーが1体に復帰")
	_assert_eq(followers[0].grid_pos, player.grid_pos, "再加入フォロワーが古い座標へワープせず先頭座標へ配置される")
	session.add_party_member("ally_hero", true)
	map_view.sync_followers_from_session(session, false)

	# 場所移動直後の集合・再配置
	player.snap_to_grid_pos(Vector2i(1, 1), MapEventData.Direction.DOWN)
	map_view.sync_followers_from_session(session, true)
	followers = map_view.get_follower_nodes()
	_assert_eq(followers[0].grid_pos, Vector2i(1, 1), "場所移動直後に2人目が先頭座標(1,1)へ集合")
	_assert_eq(followers[1].grid_pos, Vector2i(1, 1), "場所移動直後に3人目が先頭座標(1,1)へ集合")
	_assert(map_view.get_leader_trail().is_empty(), "場所移動直後に移動履歴がリセットされる")

	# 隊列OFF切替で即非表示
	session.set_followers_enabled(false)
	map_view.sync_followers_from_session(session, false)
	_assert(not followers[0].visible and not followers[1].visible, "隊列OFF切替でフォロワーが即座に非表示になる")

	map_view.queue_free()
	await process_frame


func _test_menu_formation_ui_and_locks() -> void:
	print("--- 3. メニュー並び替えUI・システムDB・個別禁止・各種操作 ---")
	var packed := load(MAP_MENU_SCENE_PATH) as PackedScene
	_assert(packed != null, "map_menu_scene.tscn ロード成功")
	if packed == null:
		return
	var menu := packed.instantiate() as MapMenuScene
	root.add_child(menu)
	await process_frame

	var session := _make_test_session_with_3_allies()
	session.set_actor_formation_locked("ally_hero", true)
	menu.open_menu(session, { "map_name": "テスト街", "player_x": 1, "player_y": 1 })
	await process_frame

	var form_btn := menu.find_child("MenuFormationButton", true, false) as Button
	_assert(form_btn != null, "サイドバーに MenuFormationButton が存在する")
	_assert(form_btn != null and not form_btn.disabled, "3人パーティ＆許可時は並び替えボタンが有効")

	# システムDBで非表示にした場合
	session.system_db.show_menu_formation_command = false
	menu.call("_refresh_sidebar")
	await process_frame
	_assert(form_btn != null and not form_btn.visible, "システムDB show_menu_formation_command=false で並び替えコマンド非表示")
	session.system_db.show_menu_formation_command = true
	menu.call("_refresh_sidebar")
	await process_frame

	# イベントコマンド「並び替えの許可」禁止で無効化
	session.set_system_restriction("formation", true)
	menu.call("_refresh_sidebar")
	await process_frame
	_assert(form_btn != null and form_btn.disabled, "formation_disabled=true で並び替えコマンドが無効化される")
	session.set_system_restriction("formation", false)
	menu.call("_refresh_sidebar")
	await process_frame
	_assert(form_btn != null and not form_btn.disabled, "許可復帰で並び替えコマンドが再有効化される")

	# 並び替え画面へ遷移
	menu.call("_focus_sidebar_section_button", MapMenuScene.Section.FORMATION)
	await process_frame
	form_btn.emit_signal("pressed")
	await process_frame
	_assert_eq(int(menu.get("_current_section")), MapMenuScene.Section.FORMATION, "並び替えコマンド押下で Section.FORMATION に遷移")

	var mb0 := menu.find_child("FormationMemberButton_0", true, false) as Button
	var mb1 := menu.find_child("FormationMemberButton_1", true, false) as Button
	var mb2 := menu.find_child("FormationMemberButton_2", true, false) as Button
	_assert(mb0 != null and mb1 != null and mb2 != null, "メンバー3名分の並び替えボタンが生成された")
	_assert(mb0.disabled and mb0.text.contains("並び替え不可"), "個別禁止された主人公(0番目)のボタンは無効＆固定表示")
	_assert(not mb1.disabled and not mb2.disabled, "2人目・3人目のボタンは有効")

	# 1人目選択 (index 1: 魔法使い) -> 右クリックで選択解除
	mb1.emit_signal("pressed")
	await process_frame
	_assert_eq(int(menu.get("_formation_first_idx")), 1, "1人目クリックで _formation_first_idx=1 が選択される")

	var rclick := InputEventMouseButton.new()
	rclick.button_index = MOUSE_BUTTON_RIGHT
	rclick.pressed = true
	menu.call("_input", rclick)
	await process_frame
	_assert_eq(int(menu.get("_formation_first_idx")), -1, "右クリックで1人目の選択状態が解除される")

	# 1人目選択 -> 2人目選択 (index 1 と index 2 を入れ替え)
	mb1 = menu.find_child("FormationMemberButton_1", true, false) as Button
	mb1.emit_signal("pressed")
	await process_frame
	mb2 = menu.find_child("FormationMemberButton_2", true, false) as Button
	mb2.emit_signal("pressed")
	await process_frame
	_assert_eq(int(menu.get("_formation_first_idx")), -1, "入れ替え確定後に選択状態がリセットされる")
	_assert_eq(session.party[1].get_source_data().battler_id, "ally_knight", "メニュー操作でパーティ配列の2番目が騎士になった")
	_assert_eq(session.party[2].get_source_data().battler_id, "ally_mage", "メニュー操作でパーティ配列の3番目が魔法使いになった")

	var mb1_after := menu.find_child("FormationMemberButton_1", true, false) as Button
	_assert(mb1_after != null and mb1_after.text.contains("騎士"), "メニュー内の表示順も即時更新された")

	# 全員個別禁止時でもサイドバーの「並び替え」右キーが「コマンドへ戻る」へ安全に結線される
	session.set_actor_formation_locked("ally_knight", true)
	session.set_actor_formation_locked("ally_mage", true)
	menu.call("_rebuild_section_content")
	await process_frame
	var back_btn := menu.find_child("FormationBackButton", true, false) as Button
	_assert(back_btn != null and not form_btn.focus_neighbor_right.is_empty(), "全員個別禁止時もサイドバー右フォーカス先が設定される")
	if back_btn != null:
		_assert_eq(form_btn.get_node_or_null(form_btn.focus_neighbor_right), back_btn, "全員個別禁止時の右フォーカス先が FormationBackButton")
	session.set_actor_formation_locked("ally_knight", false)
	session.set_actor_formation_locked("ally_mage", false)

	# パーティ1人以下では無効化
	session.remove_party_member("ally_knight")
	session.remove_party_member("ally_mage")
	menu.call("_refresh_sidebar")
	await process_frame
	_assert(form_btn != null and form_btn.disabled, "パーティ1人以下で並び替えボタンが無効化される")

	menu.queue_free()
	await process_frame


func _test_map_name_display_window() -> void:
	print("--- 4. マップ上の既存ウィンドウ拡張によるマップ名表示検証 ---")
	var packed := load(MAP_PROTO_SCENE_PATH) as PackedScene
	_assert(packed != null, "map_prototype_scene.tscn ロード成功")
	if packed == null:
		return

	# ゲームタイトルから起動したプレイヤー相当モードでウィンドウ表示/非表示を検証
	var prev_launched := GameSessionManager.launched_from_game_title
	var prev_session := GameSessionManager.current_session
	GameSessionManager.launched_from_game_title = true
	var session := _make_test_session_with_3_allies()
	session.has_run_game_start_event = true
	GameSessionManager.current_session = session

	var scene := packed.instantiate()
	root.add_child(scene)
	await process_frame

	var top_bar_panel := scene.get("top_bar_panel") as PanelContainer
	var status_label := scene.get("status_label") as Label
	_assert(top_bar_panel != null and status_label != null, "既存の TopBar/PanelContainer と StatusLabel が存在する")

	# 1) 初期ON & マップ名あり -> 表示される
	var map_a := _make_walkable_test_map("map_a", "始まりの村")
	scene.set("_map_data", map_a)
	scene.call("_refresh_map_name_window", true)
	await process_frame
	_assert(top_bar_panel.visible, "初期状態(ON)かつマップ名ありで上部ウィンドウが表示される")
	_assert_eq(status_label.text, "始まりの村", "上部ウィンドウに現在のマップ名が表示される")

	# 2) マップ名表示中に別マップへ移動 -> 新しいマップ名で上書き
	var map_b := _make_walkable_test_map("map_b", "妖精の森")
	scene.set("_map_data", map_b)
	scene.call("_refresh_map_name_window", true)
	await process_frame
	_assert(top_bar_panel.visible, "別マップ移動後も上部ウィンドウが表示される")
	_assert_eq(status_label.text, "妖精の森", "別マップ移動で新しいマップ名に上書きされる")

	# 3) マップ名が空文字 -> 非表示
	var map_empty := _make_walkable_test_map("map_empty", "")
	scene.set("_map_data", map_empty)
	scene.call("_refresh_map_name_window", true)
	await process_frame
	_assert(not top_bar_panel.visible, "マップ名が空文字のときは上部ウィンドウが非表示になる")

	# 4) マップ名ありへ復帰後、イベントコマンド「マップ名表示の変更」OFF -> 非表示、ON -> 再表示
	scene.set("_map_data", map_b)
	scene.call("_refresh_map_name_window", true)
	await process_frame
	_assert(top_bar_panel.visible, "マップ名ありのマップに戻ると再表示される")

	var runner := scene.get("event_runner") as MapEventRunner
	var off_cmd := MapEventCommand.create_default(MapEventCommand.TYPE_CHANGE_MAP_NAME_DISPLAY)
	off_cmd["enabled"] = false
	await runner._execute_command_list([off_cmd], "システム", session, "")
	await process_frame
	_assert(not session.map_name_display_enabled, "イベントコマンドで map_name_display_enabled=false になる")
	_assert(not top_bar_panel.visible, "イベントコマンドOFFで上部ウィンドウが即座に非表示になる")

	var on_cmd := MapEventCommand.create_default(MapEventCommand.TYPE_CHANGE_MAP_NAME_DISPLAY)
	on_cmd["enabled"] = true
	await runner._execute_command_list([on_cmd], "システム", session, "")
	await process_frame
	_assert(session.map_name_display_enabled, "イベントコマンドで map_name_display_enabled=true に戻る")
	_assert(top_bar_panel.visible and status_label.text == "妖精の森", "イベントコマンドONで上部ウィンドウが即座に再表示される")

	GameSessionManager.launched_from_game_title = prev_launched
	GameSessionManager.current_session = prev_session
	scene.queue_free()
	await process_frame
	await process_frame


func _test_editor_scripts_load_and_save_persistence() -> void:
	print("--- 5. エディタスクリプト構文・セーブ/ロード永続化検証 ---")
	var db_ed := load("res://editor/scripts/database_editor.gd")
	var cmd_ed := load("res://editor/scripts/map_event_command_editor.gd")
	_assert(db_ed != null, "editor/scripts/database_editor.gd のコンパイル・ロード成功")
	_assert(cmd_ed != null, "editor/scripts/map_event_command_editor.gd のコンパイル・ロード成功")

	# セーブ/ロードでの個別禁止・隊列ON/OFF・マップ名表示ON/OFFの永続化検証
	var session := _make_test_session_with_3_allies()
	session.set_followers_enabled(true)
	session.set_map_name_display_enabled(false)
	session.set_system_restriction("formation", true)
	session.set_actor_formation_locked("ally_hero", true)
	var save_slot := 99
	var save_res := session.save_to_slot(save_slot, { "map_id": "test_walk_map", "map_name": "テスト草原", "player_x": 3, "player_y": 4 })
	_assert(bool(save_res.get("ok", false)), "テストスロットへのセーブ成功")

	var loaded := _make_test_session_with_3_allies()
	var load_res := loaded.load_from_slot(save_slot)
	_assert(bool(load_res.get("ok", false)), "テストスロットからのロード成功")
	_assert(loaded.followers_enabled, "セーブ/ロードで followers_enabled=true が復元される")
	_assert(not loaded.map_name_display_enabled, "セーブ/ロードで map_name_display_enabled=false が復元される")
	_assert(loaded.formation_disabled, "セーブ/ロードで formation_disabled=true が復元される")
	_assert(loaded.is_actor_formation_locked("ally_hero"), "セーブ/ロードで actor_formation_locks が復元される")

	# テスト用セーブファイルをクリーンアップ
	var save_path := session.get_save_slot_path(save_slot)
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
