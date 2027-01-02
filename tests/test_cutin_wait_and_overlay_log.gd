extends SceneTree

## カットイン完了待機（カットインが消えるまで次の処理を止める）および
## 行動順UI下・敵画像上オーバーレイ蓄積型戦闘ログ仕様の検証テスト

var _passed: int = 0
var _failed: int = 0


func _assert(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % label)
	else:
		_failed += 1
		printerr("[FAIL] %s" % label)


func _initialize() -> void:
	call_deferred("_run_all")


func _make_battler(bid: String, dname: String, is_ally: bool, hp: int = 200, atk: int = 40, agi: int = 30) -> BattlerData:
	var b := BattlerData.new()
	b.battler_id = bid
	b.display_name = dname
	b.is_ally = is_ally
	b.level = 5
	b.initial_level = 5
	b.max_level = 99
	b.max_hp = hp
	b.max_mp = 50
	b.attack = atk
	b.defense = 10
	b.agility = agi
	return b


func _run_all() -> void:
	print("=== Test Suite: Cut-in Blocking & Overlay Battle Log ===")
	await _test_overlay_battle_log_behavior_and_layout()
	await _test_battle_log_auto_clear_on_player_command()
	await _test_cutin_blocks_followup_until_hidden()
	print("=== Summary: PASS=%d FAIL=%d ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _test_overlay_battle_log_behavior_and_layout() -> void:
	var scene: PackedScene = load("res://core/scenes/battle/battle_test_scene.tscn")
	var ui: Control = scene.instantiate()
	ui.set("auto_start_test_battle", false)
	root.add_child(ui)
	await process_frame
	await process_frame

	var ctrl: BattleSceneController = ui.get("controller") as BattleSceneController
	ctrl.battle_manager.auto_finish_presentation = true
	var hero := _make_battler("hero_log", "テスト勇者", true, 200, 40, 50)
	var enemy := _make_battler("enemy_log", "テストスライム", false, 200, 15, 10)
	var party: Array[BattlerData] = [hero]
	var enemies: Array[BattlerData] = [enemy]
	ctrl.start_encounter(party, enemies)
	await process_frame
	await process_frame

	var turn_order_bar: PanelContainer = ui.get("turn_order_bar")
	var enemy_field_area: Control = ui.get("enemy_field_area")
	var log_panel: PanelContainer = ui.get("log_panel")
	var battle_log: RichTextLabel = ui.get("battle_log")

	_assert(log_panel != null and battle_log != null, "LogPanel と BattleLog が存在する")
	_assert(not battle_log.scroll_active, "BattleLog はスクロール無効である")
	_assert(log_panel.mouse_filter == Control.MOUSE_FILTER_IGNORE, "LogPanel はマウス透過である")
	_assert(battle_log.mouse_filter == Control.MOUSE_FILTER_IGNORE, "BattleLog はマウス透過である")
	_assert(log_panel.z_index > 9 and log_panel.z_index < 20, "LogPanel の z_index が敵画像より手前かつコマンドパネルより背面 (%d)" % log_panel.z_index)

	# ログクリア時の非表示確認および敵エリア・敵ノード位置の退避
	ui.call("_clear_battle_log")
	await process_frame
	_assert(not log_panel.visible, "ログが空のとき LogPanel は非表示")

	var field_rect_before := enemy_field_area.get_global_rect()
	var enemy_nodes_before: Dictionary = {}
	var en_map: Dictionary = ui.get("_enemy_nodes")
	for bid in en_map.keys():
		var en_ctrl: Control = en_map[bid] as Control
		if en_ctrl != null:
			enemy_nodes_before[bid] = en_ctrl.position

	# 最大行数を超えるログを蓄積して、古い方から削除されることを検証
	var max_lines: int = int(ui.get("BATTLE_LOG_MAX_LINES"))
	_assert(max_lines >= 3, "BATTLE_LOG_MAX_LINES が妥当な正の値 (%d)" % max_lines)
	for i in range(1, max_lines + 4):
		ui.call("_append_log", "テストログ行 %d" % i)
	await process_frame
	await process_frame

	_assert(log_panel.visible, "ログ追加後は LogPanel が表示される")
	var lines: Array = ui.get("_battle_log_lines")
	_assert(lines.size() == max_lines, "ログ行数が最大行数 %d に制限されている (actual=%d)" % [max_lines, lines.size()])
	_assert(str(lines[0]) == "テストログ行 4", "古い行から削除され先頭が 'テストログ行 4' になっている (got=%s)" % str(lines[0]))
	_assert(str(lines[lines.size() - 1]) == "テストログ行 %d" % (max_lines + 3), "末尾が最新行になっている")

	# 位置関係：行動順UIの下、敵エリアの上部に重なっており、敵エリアと敵位置が壊れていないこと
	var turn_rect := turn_order_bar.get_global_rect()
	var field_rect_after := enemy_field_area.get_global_rect()
	var log_rect := log_panel.get_global_rect()

	_assert(log_rect.position.y >= turn_rect.end.y - 1.0, "LogPanel は行動順UI(TurnOrderBar)の下にある (log_y=%.1f, turn_end_y=%.1f)" % [log_rect.position.y, turn_rect.end.y])
	_assert(absf(log_rect.position.y - field_rect_after.position.y) <= 2.0, "LogPanel の上端が EnemyFieldArea の上端に重なっている (log_y=%.1f, field_y=%.1f)" % [log_rect.position.y, field_rect_after.position.y])
	_assert(absf(log_rect.size.x - field_rect_after.size.x) <= 2.0, "LogPanel の幅が EnemyFieldArea と一致している (log_w=%.1f, field_w=%.1f)" % [log_rect.size.x, field_rect_after.size.x])
	_assert(field_rect_before.is_equal_approx(field_rect_after), "ログ表示前後で EnemyFieldArea の枠サイズ・位置が変わっていない")

	var enemy_pos_preserved := true
	for bid in enemy_nodes_before.keys():
		var en_ctrl: Control = en_map.get(bid, null) as Control
		if en_ctrl == null or not en_ctrl.position.is_equal_approx(enemy_nodes_before[bid]):
			enemy_pos_preserved = false
			break
	_assert(enemy_pos_preserved, "ログ表示前後で敵キャラの表示位置が変わっていない")

	ui.queue_free()
	await process_frame


func _test_battle_log_auto_clear_on_player_command() -> void:
	var scene: PackedScene = load("res://core/scenes/battle/battle_test_scene.tscn")
	var ui: Control = scene.instantiate()
	ui.set("auto_start_test_battle", false)
	ui.set("battle_log_auto_clear_frames", 10)
	root.add_child(ui)
	await process_frame
	await process_frame

	var ctrl: BattleSceneController = ui.get("controller") as BattleSceneController
	ctrl.battle_manager.auto_finish_presentation = true
	var hero := _make_battler("hero_ac", "自動消去勇者", true, 200, 40, 100)
	var enemy := _make_battler("enemy_ac", "自動消去標的", false, 200, 15, 1)
	var party: Array[BattlerData] = [hero]
	var enemies: Array[BattlerData] = [enemy]
	ctrl.start_encounter(party, enemies)

	# 味方コマンドが開くまで進める（戦闘開始ログ・ターン開始ログが出ている状態）
	for _i in range(60):
		if int(ui.get("_active_player_id")) >= 0:
			break
		await process_frame

	var log_panel: PanelContainer = ui.get("log_panel")
	_assert(int(ui.get("_active_player_id")) >= 0, "味方コマンド入力が開始された")
	_assert(log_panel.visible and not (ui.get("_battle_log_lines") as Array).is_empty(), "味方コマンド開始直後は戦闘ログが表示されている")

	# 経過前（5フレーム経過）はまだ消えていない
	for _f in range(5):
		await process_frame
	_assert(log_panel.visible, "自動消去フレーム到達前（5フレーム目）はログが表示されたまま")

	# 合計10フレーム以上経過で自動消去される
	for _f in range(8):
		await process_frame
	_assert(not log_panel.visible and (ui.get("_battle_log_lines") as Array).is_empty(), "味方コマンド開始から一定フレーム経過で戦闘ログが自動消去される")

	# コマンド中に新規ログが出た場合も再表示され、一定フレーム後に再び消える
	ui.call("_append_log", "コマンド中の通知ログ")
	await process_frame
	_assert(log_panel.visible, "コマンド中の新規ログで再表示される")
	for _f in range(12):
		await process_frame
	_assert(not log_panel.visible, "コマンド中の新規ログも一定フレーム後に自動消去される")

	ui.queue_free()
	await process_frame


func _test_cutin_blocks_followup_until_hidden() -> void:
	var scene: PackedScene = load("res://core/scenes/battle/battle_test_scene.tscn")
	var ui: Control = scene.instantiate()
	ui.set("auto_start_test_battle", false)
	root.add_child(ui)
	await process_frame
	await process_frame

	var ctrl: BattleSceneController = ui.get("controller") as BattleSceneController
	ctrl.battle_manager.auto_finish_presentation = false
	ctrl.fallback_presentation_duration = 0.05

	var cutin_skill := SkillData.new()
	cutin_skill.skill_id = "sk_cutin_block"
	cutin_skill.display_name = "極・斬撃"
	cutin_skill.action_type = SkillData.ACTION_TYPE_SKILL_PHYSICAL
	cutin_skill.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	cutin_skill.base_power = 25
	cutin_skill.affected_by_hit_rate = false
	cutin_skill.use_cutin = true

	var sdb := SkillDatabase.new()
	var sk_arr: Array[SkillData] = [cutin_skill]
	sdb.skills = sk_arr
	ctrl.battle_manager.skill_database = sdb

	var hero := _make_battler("hero_ci_blk", "カットイン勇者", true, 200, 40, 100)
	var enemy := _make_battler("enemy_ci_blk", "カットイン標的", false, 500, 10, 1)
	var party: Array[BattlerData] = [hero]
	var enemies: Array[BattlerData] = [enemy]
	ctrl.start_encounter(party, enemies)

	for _i in range(60):
		if ctrl.battle_manager.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND:
			break
		await process_frame

	var events := {
		"cutin_started": false,
		"anim_fired": false,
		"popup_fired": false,
		"executed_notified": false,
		"cutin_visible_when_anim_fired": true,
	}
	ctrl.cutin_requested.connect(func(_st: BattlerState, _act: String, _tex: Texture2D) -> void:
		events["cutin_started"] = true
	)
	ctrl.action_animation_requested.connect(func(_res: Dictionary) -> void:
		events["anim_fired"] = true
		var ov: Control = ui.get("_cutin_overlay") as Control
		events["cutin_visible_when_anim_fired"] = (ov != null and ov.visible)
	)
	ctrl.action_popup_ready.connect(func(_res: Dictionary) -> void:
		events["popup_fired"] = true
	)
	ctrl.action_executed_notified.connect(func(_res: Dictionary) -> void:
		events["executed_notified"] = true
	)

	var aid := ctrl.battle_manager.get_active_actor_id()
	var eids := ctrl.battle_manager.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)
	ctrl.submit_player_skill(aid, cutin_skill, PackedInt32Array([eids[0]]))
	await process_frame

	var cutin_overlay: Control = ui.get("_cutin_overlay") as Control
	_assert(bool(events["cutin_started"]), "カットイン演出が開始された")
	_assert(cutin_overlay != null and cutin_overlay.visible, "カットイン表示中は CutinOverlay が表示されている")
	_assert(ctrl.is_waiting_for_cutin(), "カットイン表示中は BattleSceneController が待機状態になっている")
	_assert(not bool(events["anim_fired"]), "カットイン表示中は後続アニメーションが開始されていない")
	_assert(not bool(events["popup_fired"]), "カットイン表示中はダメージポップアップが開始されていない")
	_assert(not bool(events["executed_notified"]), "カットイン表示中は行動完了通知が発火していない")

	# カットインが完全に消えるまで待機（0.62s + 余裕）
	await create_timer(BattleSceneController.CUTIN_TOTAL_DURATION_SEC + 0.25).timeout
	await process_frame

	_assert(cutin_overlay != null and not cutin_overlay.visible, "カットイン完了後に CutinOverlay が非表示になった")
	_assert(not ctrl.is_waiting_for_cutin(), "カットイン完了後に待機状態が解除された")
	_assert(bool(events["anim_fired"]), "カットイン完了後に後続アニメーションが実行された")
	_assert(not bool(events["cutin_visible_when_anim_fired"]), "後続アニメーション開始時点ではカットインはすでに消えている")
	_assert(bool(events["popup_fired"]), "カットイン完了後にダメージポップアップが実行された")
	_assert(bool(events["executed_notified"]), "カットイン完了後に行動完了通知が発火した")

	ui.queue_free()
	await process_frame
