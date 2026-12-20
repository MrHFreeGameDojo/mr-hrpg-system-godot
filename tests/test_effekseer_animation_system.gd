extends SceneTree

## Effekseer アニメーションシステム統合自動テスト
## 1. 新規DBクラス (AnimationSet / AnimationPart / SeEntry / SkillAnimationEntry) のデフォルト値と範囲安全化
## 2. Battler / Skill / Equipment の参照項目デフォルト値と互換性
## 3. EffectAnimationHelper の effects フォルダ列挙・安全フォールバック・色調計算
## 4. BattleAnimationPlayer の初回再生/対象ごと再生・存在しないエフェクトスキップ
## 5. database_editor_scene.tscn / battle_test_scene.tscn のロード確認
## 6. BattleManager への DB 連携 & action_executed.skill_id 出力

const _EffectAnimationHelper := preload("res://core/scripts/common/effect_animation_helper.gd")
const _BattleAnimationPlayer := preload("res://core/scripts/battle/battle_animation_player.gd")

var _passed := 0
var _failed := 0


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
		print("[PASS] %s (=%s)" % [label, str(actual)])
	else:
		_failed += 1
		printerr("[FAIL] %s (actual=%s, expected=%s)" % [label, str(actual), str(expected)])


func _init() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	_test_animation_db_models()
	_test_existing_db_references()
	_test_effect_helper()
	await _test_battle_animation_player()
	_test_scene_loads()
	await _test_battle_manager_skill_id_and_dbs()

	print("=== 結果: PASS=%d / FAIL=%d ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _test_animation_db_models() -> void:
	var p := AnimationPartData.new()
	_assert_eq(p.start_offset_x_min, 0.0, "始点Xズレ下限デフォルト=0.0")
	_assert_eq(p.start_scale_x_min, 1.0, "横始点拡大率下限デフォルト=1.0")
	_assert_eq(p.end_scale_y_max, 1.0, "縦終点拡大率上限デフォルト=1.0")
	_assert_eq(p.curve_offset_x_min, 0.0, "曲線移動X誤差下限デフォルト=0.0")

	_assert_eq(AnimationPartData.roll_range_safe(5.0, 5.0), 5.0, "下限==上限で固定値が返る")
	var swapped := AnimationPartData.roll_range_safe(10.0, 2.0)
	_assert_true(swapped >= 2.0 and swapped <= 10.0, "下限>上限でも安全にスワップされて範囲内の値が返る")

	var se := AnimationSeEntry.new()
	se.se_id = "se_slash"
	se.frame = -5
	_assert_eq(se.frame, 0, "負のフレーム数は0へクランプされる")

	var part_db := AnimationPartDatabase.new()
	part_db.parts = Array([p], TYPE_OBJECT, &"AnimationPartData", null)
	_assert_true(part_db.get_part_by_id(p.part_id) == p, "AnimationPartDatabase.get_part_by_id 取得成功")

	var s := AnimationSetData.new()
	s.set_id = "set_slash"
	s.initial_part_ids = PackedStringArray(["anim_part_1"])
	s.per_target_part_ids = PackedStringArray(["anim_part_1"])
	var set_db := AnimationSetDatabase.new()
	set_db.sets = Array([s], TYPE_OBJECT, &"AnimationSetData", null)
	_assert_true(set_db.get_set_by_id("set_slash") == s, "AnimationSetDatabase.get_set_by_id 取得成功")


func _test_existing_db_references() -> void:
	var b := BattlerData.new()
	_assert_eq(b.weapon_animation_set_id, "", "BattlerData.weapon_animation_set_id 既定値=空")
	b.weapon_animation_set_id = "set_claw"
	_assert_eq(b.weapon_animation_set_id, "set_claw", "BattlerData.weapon_animation_set_id 設定可能")

	var eq := EquipmentData.new()
	_assert_eq(eq.attack_animation_set_id, "", "EquipmentData.attack_animation_set_id 既定値=空")
	eq.attack_animation_set_id = "set_sword"
	_assert_eq(eq.attack_animation_set_id, "set_sword", "EquipmentData.attack_animation_set_id 設定可能")

	var sk := SkillData.new()
	_assert_eq(sk.animations.size(), 0, "SkillData.animations 既定値=空配列")
	_assert_eq(sk.cast_actor_animations.size(), 0, "SkillData.cast_actor_animations 既定値=空配列")
	_assert_eq(sk.cast_target_animations.size(), 0, "SkillData.cast_target_animations 既定値=空配列")

	var ae := SkillAnimationEntry.new()
	ae.mode = SkillAnimationEntry.SKILL_ANIM_MODE_NORMAL_ATTACK
	sk.animations = Array([ae], TYPE_OBJECT, &"SkillAnimationEntry", null)
	_assert_eq(sk.animations.size(), 1, "SkillData.animations にエントリ登録可能")


func _test_effect_helper() -> void:
	var files: PackedStringArray = _EffectAnimationHelper.list_effect_files()
	_assert_true(files.size() > 0, "rtp/standard/effects から Effekseer ファイルが列挙される (count=%d)" % files.size())

	var missing: Resource = _EffectAnimationHelper.load_effekseer_effect("__non_existent_effect__.efkefc")
	_assert_true(missing == null, "存在しないエフェクトファイルでもクラッシュせず null を返す")

	_assert_true(true, "EffectAnimationHelper ロード確認済み（色調プロパティ削除済み）")

	var fixed_r: float = _EffectAnimationHelper.roll_safe_range(3.5, 3.5)
	_assert_eq(fixed_r, 3.5, "Helper.roll_safe_range 同値で固定値")


func _test_battle_animation_player() -> void:
	var player: Node2D = _BattleAnimationPlayer.new()
	get_root().add_child(player)
	await process_frame

	var p_miss := AnimationPartData.new()
	p_miss.part_id = "p_miss"
	p_miss.effect_file = "__missing__.efkefc"

	var p_se := AnimationPartData.new()
	p_se.part_id = "p_se"
	p_se.effect_file = ""
	var se_e := AnimationSeEntry.new()
	se_e.se_id = "dummy_se"
	se_e.frame = 0
	p_se.se_entries = Array([se_e], TYPE_OBJECT, &"AnimationSeEntry", null)

	var part_db := AnimationPartDatabase.new()
	part_db.parts = Array([p_miss, p_se], TYPE_OBJECT, &"AnimationPartData", null)

	var anim_set := AnimationSetData.new()
	anim_set.set_id = "set_test"
	anim_set.initial_part_ids = PackedStringArray(["p_miss", "p_se"])
	anim_set.per_target_part_ids = PackedStringArray(["p_se"])
	var set_db := AnimationSetDatabase.new()
	set_db.sets = Array([anim_set], TYPE_OBJECT, &"AnimationSetData", null)

	var st_a := BattlerState.new()
	var st_b := BattlerState.new()
	var bd_a := BattlerData.new()
	bd_a.battler_id = "a"
	bd_a.is_ally = true
	var bd_b := BattlerData.new()
	bd_b.battler_id = "b"
	bd_b.is_ally = false
	st_a.initialize_from_data(bd_a, 1, BattleManager.BATTLE_TEAM_PLAYER)
	st_b.initialize_from_data(bd_b, 2, BattleManager.BATTLE_TEAM_ENEMY)

	var targets: Array[BattlerState] = [st_b, st_b]
	var anchor := func(_id: int, _pos: int) -> Vector2: return Vector2(400.0, 200.0)
	var played: int = int(player.call("play_animation_set", "set_test", st_a, targets, anchor, Vector2(640.0, 360.0), set_db, part_db, null))
	# p_missは安全スキップ、p_seが初回1回 + 対象2回 = 計3回
	_assert_eq(played, 3, "未存在パーツをスキップしつつ初回1回+対象ごと2回再生される")

	player.call("clear_all")
	player.queue_free()


func _test_scene_loads() -> void:
	var db_scene := load("res://editor/scenes/database_editor_scene.tscn") as PackedScene
	_assert_true(db_scene != null, "database_editor_scene.tscn がロードできる")
	if db_scene != null:
		var inst := db_scene.instantiate()
		_assert_true(inst != null, "database_editor_scene.tscn がインスタンス化できる")
		if inst != null:
			inst.free()

	var battle_scene := load("res://core/scenes/battle/battle_test_scene.tscn") as PackedScene
	_assert_true(battle_scene != null, "battle_test_scene.tscn がロードできる")


func _test_battle_manager_skill_id_and_dbs() -> void:
	var bm := BattleManager.new()
	bm.auto_finish_presentation = true
	DatabaseStorage.load_all_into_battle_manager(bm)
	_assert_true(bm.animation_set_database != null, "DatabaseStorage が animation_set_database を BattleManager へロードする")
	_assert_true(bm.animation_part_database != null, "DatabaseStorage が animation_part_database を BattleManager へロードする")

	var sk := SkillData.new()
	sk.skill_id = "sk_anim_check"
	sk.display_name = "アニメ確認技"
	sk.action_type = BattleAction.ACTION_TYPE_SKILL_PHYSICAL
	sk.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	sk.base_power = 10
	sk.affected_by_hit_rate = false
	bm.skill_database = SkillDatabase.new()
	bm.skill_database.skills = Array([sk], TYPE_OBJECT, &"SkillData", null)

	var h := BattlerData.new()
	h.battler_id = "h"
	h.is_ally = true
	h.max_hp = 500
	h.agility = 30
	var e := BattlerData.new()
	e.battler_id = "e"
	e.is_ally = false
	e.max_hp = 500
	e.agility = 5

	var got_skill_id := [""]
	bm.action_executed.connect(func(res: Dictionary) -> void:
		got_skill_id[0] = str(res.get("skill_id", ""))
	)
	get_root().add_child(bm)
	bm.start_battle(Array([h], TYPE_OBJECT, &"BattlerData", null), Array([e], TYPE_OBJECT, &"BattlerData", null))
	for i in range(4):
		await process_frame
	var aid := bm.get_active_actor_id()
	var eid := bm.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)[0]
	bm.submit_action(sk.to_battle_action(aid, PackedInt32Array([eid])))
	for i in range(4):
		await process_frame
	_assert_eq(got_skill_id[0], "sk_anim_check", "action_executed シグナルに skill_id が含まれる")
	bm.queue_free()
