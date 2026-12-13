extends SceneTree

var _passed: int = 0
var _failed: int = 0


func _assert_eq_str(actual: String, expected: String, label: String) -> void:
	if actual == expected:
		_passed += 1
		print("[PASS] %s (actual='%s')" % [label, actual])
	else:
		_failed += 1
		printerr("[FAIL] %s (actual='%s', expected='%s')" % [label, actual, expected])


func _assert_true(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % label)
	else:
		_failed += 1
		printerr("[FAIL] %s" % label)


func _initialize() -> void:
	print("=== C++ GDExtension 日本語UTF-8文字列 & 敵行動ログ検証テスト開始 ===")
	_test_resource_default_strings()
	await _test_database_editor_new_skill_use_message()
	await _test_enemy_action_battle_logs()
	print("=== 結果: PASS=%d / FAIL=%d ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _test_resource_default_strings() -> void:
	print("--- 1. リソース新規生成時の初期日本語文字列検証 ---")
	_assert_eq_str(SkillData.new().use_message, "%2 の %1！", "SkillData.use_message の既定値")
	_assert_eq_str(AudioEntryData.new().display_name, "新規オーディオ", "AudioEntryData.display_name の既定値")
	_assert_eq_str(TagConditionData.new().display_name, "新規タグ判定", "TagConditionData.display_name の既定値")
	_assert_eq_str(ConditionData.new().display_name, "新規汎用条件", "ConditionData.display_name の既定値")
	_assert_eq_str(ElementData.new().display_name, "無属性", "ElementData.display_name の既定値")
	_assert_eq_str(EnemyTroopData.new().display_name, "新規敵グループ", "EnemyTroopData.display_name の既定値")
	_assert_eq_str(EquipmentSlotData.new().display_name, "装備箇所", "EquipmentSlotData.display_name の既定値")
	_assert_eq_str(EquipmentData.new().display_name, "新規装備", "EquipmentData.display_name の既定値")
	_assert_eq_str(NamedKeyData.new().display_name, "新規項目", "NamedKeyData.display_name の既定値")
	_assert_eq_str(StatusEffectData.new().display_name, "状態異常", "StatusEffectData.display_name の既定値")


func _test_database_editor_new_skill_use_message() -> void:
	print("--- 2. DatabaseEditor スキル新規作成時の使用時文章UI表示検証 ---")
	var packed := load("res://editor/scenes/database_editor_scene.tscn") as PackedScene
	_assert_true(packed != null, "database_editor_scene.tscn を読み込める")
	if packed == null:
		return

	var editor := packed.instantiate()
	root.add_child(editor)
	await process_frame

	editor._on_add_skill()
	await process_frame

	var added_skill: SkillData = editor._skill_db.skills.back()
	_assert_eq_str(added_skill.use_message, "%2 の %1！", "新規追加した SkillData の use_message")

	var found_use_message_edit := false
	var stack: Array[Node] = [editor._skill_detail_box]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is LineEdit and (n as LineEdit).placeholder_text == "例: %2 の %1！":
			found_use_message_edit = true
			_assert_eq_str((n as LineEdit).text, "%2 の %1！", "UI上の使用時文章 LineEdit 表示")
		for ch in n.get_children():
			stack.append(ch)
	_assert_true(found_use_message_edit, "スキル詳細UIに使用時文章 LineEdit が存在する")

	editor.queue_free()
	await process_frame


func _make_pat(kind: int, skill_id: String = "", summon_id: String = "", trans_id: String = "") -> EnemyActionPattern:
	var pat := EnemyActionPattern.new()
	pat.action_kind = kind
	pat.skill_id = skill_id
	pat.summon_battler_id = summon_id
	pat.transform_battler_id = trans_id
	return pat


func _make_battler(id: String, b_name: String, is_ally: bool, patterns: Array[EnemyActionPattern] = []) -> BattlerData:
	var b := BattlerData.new()
	b.battler_id = id
	b.display_name = b_name
	b.is_ally = is_ally
	b.max_hp = 500
	b.max_mp = 200
	b.attack = 10
	b.defense = 5
	b.agility = 10 if is_ally else 100
	b.hit_rate = 1.0
	b.evasion_rate = 0.0
	if not is_ally:
		var typed: Array[EnemyActionPattern] = []
		for p in patterns:
			typed.append(p)
		b.action_patterns = typed
	return b


func _run_single_enemy_action(pat: EnemyActionPattern, extra_skills: Array[SkillData] = [], extra_battlers: Array[BattlerData] = [], max_enemies: int = 4) -> PackedStringArray:
	var ctrl_script := load("res://core/scripts/battle/battle_scene_controller.gd")
	var ctrl: Node = ctrl_script.new()

	var bm := BattleManager.new()
	bm.auto_finish_presentation = true
	bm.battle_mode = BattleManager.BATTLE_MODE_TURN_BASED

	var skill_db := SkillDatabase.new()
	var s_arr: Array[SkillData] = []
	for s in extra_skills:
		s_arr.append(s)
	skill_db.skills = s_arr
	bm.skill_database = skill_db

	var ally := _make_battler("ally_1", "勇者", true)
	var pats: Array[EnemyActionPattern] = []
	if pat != null:
		pats.append(pat)
	var enemy := _make_battler("enemy_1", "スライム", false, pats)

	var b_db := BattlerDatabase.new()
	var b_arr: Array[BattlerData] = [ally, enemy]
	for eb in extra_battlers:
		b_arr.append(eb)
	b_db.battlers = b_arr
	bm.battler_database = b_db
	bm.max_enemy_count = max_enemies

	ctrl.battle_manager = bm
	ctrl.add_child(bm)
	root.add_child(ctrl)

	var logs := PackedStringArray()
	ctrl.battle_log_emitted.connect(func(msg: String) -> void:
		logs.push_back(msg)
	)

	var party_arr: Array[BattlerData] = [ally]
	var enemy_arr: Array[BattlerData] = [enemy]
	bm.start_battle(party_arr, enemy_arr)
	for _i in range(25):
		await process_frame
		if logs.size() >= 3:
			break

	ctrl.queue_free()
	await process_frame
	return logs


func _has_log_line(logs: PackedStringArray, expected: String) -> bool:
	for line in logs:
		if line == expected:
			return true
	return false


func _test_enemy_action_battle_logs() -> void:
	print("--- 3. 敵の行動時ログ（攻撃/待機/防御/逃げる/仲間呼び/変身/スキル）UTF-8検証 ---")

	var logs_atk := await _run_single_enemy_action(_make_pat(EnemyActionPattern.ENEMY_ACTION_ATTACK))
	_assert_true(_has_log_line(logs_atk, "スライム の 攻撃！"), "敵の通常攻撃ログが文字化けしない")

	var logs_wait := await _run_single_enemy_action(_make_pat(EnemyActionPattern.ENEMY_ACTION_WAIT))
	_assert_true(_has_log_line(logs_wait, "スライム は様子を見ている。"), "敵の待機ログが文字化けしない")

	var logs_def := await _run_single_enemy_action(_make_pat(EnemyActionPattern.ENEMY_ACTION_DEFENSE))
	_assert_true(_has_log_line(logs_def, "スライム は身を守っている！"), "敵の防御ログが文字化けしない")

	var logs_esc := await _run_single_enemy_action(_make_pat(EnemyActionPattern.ENEMY_ACTION_ESCAPE))
	_assert_true(_has_log_line(logs_esc, "スライム は逃げ出した！"), "敵の逃げるログが文字化けしない")

	var goblin := _make_battler("enemy_goblin", "ゴブリン", false)
	var logs_sum := await _run_single_enemy_action(_make_pat(EnemyActionPattern.ENEMY_ACTION_SUMMON, "", "enemy_goblin"), [], [goblin], 4)
	_assert_true(_has_log_line(logs_sum, "スライム は ゴブリン を呼び出した！"), "敵の仲間呼びログが文字化けしない")

	var king := _make_battler("enemy_king", "キングスライム", false)
	var logs_tr := await _run_single_enemy_action(_make_pat(EnemyActionPattern.ENEMY_ACTION_TRANSFORM, "", "", "enemy_king"), [], [king])
	_assert_true(_has_log_line(logs_tr, "スライム は キングスライム に変身した！"), "敵の変身ログが文字化けしない")

	var logs_fb := await _run_single_enemy_action(null)
	_assert_true(_has_log_line(logs_fb, "スライム は様子を見ている。"), "敵のパターン未設定時フォールバック待機ログが文字化けしない")

	var def_skill := SkillData.new()
	def_skill.skill_id = "default_msg_skill"
	def_skill.display_name = "体当たり"
	def_skill.mp_cost = 0
	var logs_skill := await _run_single_enemy_action(_make_pat(EnemyActionPattern.ENEMY_ACTION_SKILL, "default_msg_skill"), [def_skill])
	_assert_true(_has_log_line(logs_skill, "スライム の 体当たり！"), "新規スキルの既定使用時文章での敵スキル使用ログが文字化けしない")
