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


func _find_button_by_prefix(parent: Node, prefix: String) -> Button:
	for ch in parent.get_children():
		if ch is Button:
			var btn := ch as Button
			if btn.text.begins_with(prefix) or str(btn.get_meta("display_text", "")).begins_with(prefix):
				return btn
	return null


func _initialize() -> void:
	print("=== 戦闘UI折り返し・戦闘ログ幅維持・防御コマンド挙動 回帰テスト開始 ===")
	root.size = Vector2i(1280, 720)
	var packed := load("res://core/scenes/battle/battle_test_scene.tscn") as PackedScene
	_assert_true(packed != null, "battle_test_scene.tscn を読み込める")
	if packed == null:
		quit(1)
		return

	var ui := packed.instantiate()
	ui.auto_start_test_battle = false
	root.add_child(ui)
	await process_frame
	await process_frame

	var hero := BattlerData.new()
	hero.battler_id = "hero_long"
	hero.display_name = "とてもとても長い名前の勇者アレキサンダー三世改"
	hero.is_ally = true
	hero.max_hp = 1000
	hero.max_mp = 100
	hero.attack = 40
	hero.defense = 10
	hero.agility = 30

	var long_skill := SkillData.new()
	long_skill.skill_id = "skill_long"
	long_skill.display_name = "超絶極大宇宙銀河破壊究極奥義ファイナルエクスプロージョン・改二式（追加説明付きでさらにとても長い名前のスキルテスト用文字列）"
	long_skill.action_type = SkillData.ACTION_TYPE_SKILL_PHYSICAL
	long_skill.damage_type = SkillData.DAMAGE_TYPE_PHYSICAL
	long_skill.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	long_skill.mp_cost = 10
	long_skill.usable_in_battle = true

	var short_skill := SkillData.new()
	short_skill.skill_id = "skill_short"
	short_skill.display_name = "斬撃"
	short_skill.action_type = SkillData.ACTION_TYPE_SKILL_PHYSICAL
	short_skill.damage_type = SkillData.DAMAGE_TYPE_PHYSICAL
	short_skill.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	short_skill.mp_cost = 5
	short_skill.usable_in_battle = true

	var long_item := SkillData.new()
	long_item.skill_id = "item_long"
	long_item.display_name = "伝説の秘境で採れたとても希少でよく効く超特大回復エリクサーDX（さらにものすごく長いアイテム名のテスト用文字列）"
	long_item.action_type = SkillData.ACTION_TYPE_ITEM
	long_item.damage_type = SkillData.DAMAGE_TYPE_OTHER
	long_item.target_scope = SkillData.TARGET_SCOPE_SINGLE_ALLY
	long_item.usable_in_battle = true

	hero.skills = [long_skill, short_skill, long_item]

	var enemy := BattlerData.new()
	enemy.battler_id = "enemy_long"
	enemy.display_name = "ものすごく長大な名称の暗黒竜バハムート・ゼロ"
	enemy.is_ally = false
	enemy.max_hp = 2000
	enemy.attack = 100
	enemy.defense = 10
	enemy.agility = 29
	var pat := EnemyActionPattern.new()
	pat.action_kind = EnemyActionPattern.ENEMY_ACTION_ATTACK
	pat.priority = 10
	enemy.action_patterns = [pat]

	var ctrl: Node = ui.get("controller")
	ctrl.battle_manager.auto_finish_presentation = true
	ctrl.battle_manager.set_random_seed(42)

	var sdb := SkillDatabase.new()
	sdb.skills = [long_skill, short_skill, long_item]
	ctrl.battle_manager.skill_database = sdb
	ctrl.battle_manager.set_party_resources(0, {"item_long": 3}, true)

	var party: Array[BattlerData] = [hero]
	var enemies: Array[BattlerData] = [enemy]
	ctrl.start_encounter(party, enemies)
	ctrl.battle_manager.atb_speed_scale = 20.0

	for _i in range(120):
		await process_frame
		if ui.get("_active_player_id") > 0:
			break

	_assert_true(ui.get("_active_player_id") > 0, "プレイヤーのコマンド入力が開始された")

	var cmd_panel: PanelContainer = ui.get("command_panel")
	var log_panel: PanelContainer = ui.get_node("MarginContainer/RootVBox/BottomArea/LogPanel")
	var battle_log_node: RichTextLabel = ui.get("battle_log")
	var prompt_lbl: Label = ui.get("actor_prompt_label")
	var cmd_box: GridContainer = ui.get("command_buttons_box")

	# 1. 対象確認文字列の自動改行検証
	_assert_true(cmd_panel != null and cmd_panel.visible, "コマンド入力開始時に CommandPanel ポップアップが表示されている")
	_assert_true(prompt_lbl.autowrap_mode != TextServer.AUTOWRAP_OFF, "ActorPromptLabel の自動改行が有効である")
	_assert_true(not prompt_lbl.clip_text, "ActorPromptLabel の clip_text が無効である")
	_assert_true(prompt_lbl.get_line_count() >= 2, "長い対象確認文字列が複数行に改行される (lines=%d)" % prompt_lbl.get_line_count())
	_assert_true(log_panel.size.x >= 200.0, "メインメニュー時に LogPanel の幅が維持されている (%.1f)" % log_panel.size.x)

	# 2. スキル一覧（2×5グリッド・縦サイズ維持＆横スケール縮小・戦闘ログ幅維持検証）
	var skill_menu_btn := _find_button_by_prefix(cmd_box, "スキル")
	_assert_true(skill_menu_btn != null, "スキルボタンが存在する")
	if skill_menu_btn != null:
		skill_menu_btn.pressed.emit()
		await process_frame
		await process_frame

		var grid: GridContainer = ui.get("_skill_item_grid")
		var long_skill_btn := _find_button_by_prefix(grid, "超絶極大宇宙")
		var short_skill_btn := _find_button_by_prefix(grid, "斬撃")
		_assert_true(long_skill_btn != null, "長いスキル名のスロットが表示されている")
		_assert_true(short_skill_btn != null, "短いスキル名のスロットが表示されている")
		if long_skill_btn != null and short_skill_btn != null:
			var long_txt_ctrl: Control = long_skill_btn.get_meta("text_ctrl") as Control
			var short_txt_ctrl: Control = short_skill_btn.get_meta("text_ctrl") as Control
			_assert_true(is_equal_approx(long_skill_btn.size.y, short_skill_btn.size.y), "長いスキルと短いスキルのスロット高さが一致している (%.1f == %.1f)" % [long_skill_btn.size.y, short_skill_btn.size.y])
			_assert_true(int(long_txt_ctrl.get("font_size")) == int(short_txt_ctrl.get("font_size")), "フォントの縦サイズが維持されている (%d == %d)" % [int(long_txt_ctrl.get("font_size")), int(short_txt_ctrl.get("font_size"))])
			_assert_true(float(long_txt_ctrl.get("last_x_scale")) < 1.0, "長いスキル名で横スケール(X)が縮小されている (x_scale=%.3f)" % float(long_txt_ctrl.get("last_x_scale")))
			_assert_true(is_equal_approx(float(short_txt_ctrl.get("last_x_scale")), 1.0), "短いスキル名では横スケールが1.0のまま (x_scale=%.3f)" % float(short_txt_ctrl.get("last_x_scale")))
			_assert_true(long_skill_btn.size.x <= cmd_panel.size.x, "長いスキルスロットが CommandPanel 幅内に収まっている (%.1f <= %.1f)" % [long_skill_btn.size.x, cmd_panel.size.x])

		_assert_true(battle_log_node.size.x >= 180.0, "スキル一覧時に BattleLog の幅が維持されている (%.1f)" % battle_log_node.size.x)

		var back_btn: Button = ui.get("_skill_item_back_btn")
		if back_btn != null:
			back_btn.pressed.emit()
			await process_frame

	# 3. アイテム一覧（2×5グリッド・横スケール縮小・戦闘ログ幅維持検証）
	var item_menu_btn := _find_button_by_prefix(cmd_box, "アイテム")
	_assert_true(item_menu_btn != null, "アイテムボタンが存在する")
	if item_menu_btn != null:
		item_menu_btn.pressed.emit()
		await process_frame
		await process_frame

		var grid: GridContainer = ui.get("_skill_item_grid")
		var long_item_btn := _find_button_by_prefix(grid, "伝説の秘境で採れた")
		var back_btn: Button = ui.get("_skill_item_back_btn")
		_assert_true(long_item_btn != null, "長いアイテム名のスロットが表示されている")
		if long_item_btn != null and back_btn != null:
			var long_txt_ctrl: Control = long_item_btn.get_meta("text_ctrl") as Control
			_assert_true(float(long_txt_ctrl.get("last_x_scale")) < 1.0, "長いアイテム名で横スケール(X)が縮小されている (x_scale=%.3f)" % float(long_txt_ctrl.get("last_x_scale")))
			_assert_true(long_item_btn.size.x <= cmd_panel.size.x, "長いアイテムスロットが CommandPanel 幅内に収まっている (%.1f <= %.1f)" % [long_item_btn.size.x, cmd_panel.size.x])

		_assert_true(battle_log_node.size.x >= 180.0, "アイテム一覧時に BattleLog の幅が維持されている (%.1f)" % battle_log_node.size.x)

		if back_btn != null:
			back_btn.pressed.emit()
			await process_frame

	# 4. 防御コマンドのログ抑制と防御状態・被ダメ軽減検証
	var turn_logs: Array[String] = []
	ctrl.battle_log_emitted.connect(func(line: String) -> void:
		turn_logs.append(line)
	)

	var actor_id: int = ui.get("_active_player_id")
	var hero_state: BattlerState = ctrl.battle_manager.get_battler_state(actor_id)
	var hp_before_non_guard := hero_state.get_current_hp()
	var atk_btn := _find_button_by_prefix(cmd_box, "攻撃")
	_assert_true(atk_btn != null, "攻撃ボタンが存在する")
	atk_btn.pressed.emit()
	await process_frame
	var tgt_list: Node = ui.get("_target_list")
	if tgt_list != null and not tgt_list.get_buttons().is_empty():
		var tgt_btn: Button = tgt_list.get_buttons()[0] as Button
		tgt_btn.pressed.emit()
		await process_frame
		tgt_btn.pressed.emit()

	for _i in range(200):
		await process_frame
		if ui.get("_active_player_id") > 0:
			break
	var dmg_non_guard := hp_before_non_guard - hero_state.get_current_hp()
	_assert_true(dmg_non_guard > 0, "ターン1（非防御）で敵からダメージを受けた (dmg=%d)" % dmg_non_guard)

	# ターン2: 防御コマンドを実行し、直後のログだけを捕捉
	turn_logs.clear()
	var hp_before_guard := hero_state.get_current_hp()
	var guard_btn := _find_button_by_prefix(cmd_box, "防御")
	_assert_true(guard_btn != null, "防御ボタンが存在する")
	guard_btn.pressed.emit()
	await process_frame

	var has_guard_use_log := false
	var has_false_nodmg_log := false
	for l in turn_logs:
		if l.contains("の 防御"):
			has_guard_use_log = true
		if l.contains("攻撃を完全に防いだ") or l.contains("ノーダメージ"):
			has_false_nodmg_log = true

	_assert_true(has_guard_use_log, "防御コマンド使用時の行動ログが出力されている")
	_assert_true(not has_false_nodmg_log, "防御コマンド使用時に誤ったノーダメージメッセージが表示されない")
	_assert_true(hero_state.get_is_guarding(), "防御コマンド使用直後に BattlerState.get_is_guarding() が true である")
	_assert_true(hero_state.is_effective_guarding(), "防御コマンド使用直後に BattlerState.is_effective_guarding() が true である")

	var party_grid_node: Node = ui.get("party_grid")
	var card_shows_guard := false
	if party_grid_node != null:
		for card in party_grid_node.get_children():
			for sub in card.find_children("*", "Label", true, false):
				if (sub as Label).text.contains("[防]"):
					card_shows_guard = true
	_assert_true(card_shows_guard, "防御コマンド使用直後の味方カードに [防] が表示されている")

	# 敵が攻撃して次の味方ターンが来るまで待機
	for _i in range(200):
		await process_frame
		if ui.get("_active_player_id") > 0:
			break
	var dmg_guard := hp_before_guard - hero_state.get_current_hp()
	var has_guard_reduce_log := false
	for l in turn_logs:
		if l.contains("[防御軽減]"):
			has_guard_reduce_log = true

	_assert_true(has_guard_reduce_log, "防御中の敵攻撃で [防御軽減] ログが出力される")
	_assert_true(dmg_guard > 0 and dmg_guard < int(round(dmg_non_guard * 0.7)), "防御中の被ダメージが非防御時より大幅に軽減されている (guard=%d, non_guard=%d)" % [dmg_guard, dmg_non_guard])
	_assert_true(not hero_state.get_is_guarding(), "自分の次のターン開始時に防御状態が解除される")

	ui.queue_free()
	await process_frame
	print("=== 結果: PASS=%d / FAIL=%d ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
