extends SceneTree

## バトラー（味方）DB「武器アニメ」項目および戦闘時の武器アニメ参照優先順位の検証テスト

const _BattleAnimationPlayer := preload("res://core/scripts/battle/battle_animation_player.gd")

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


func _make_battler(bid: String, dname: String, is_ally: bool, weapon_anim_id: String = "") -> BattlerData:
	var b := BattlerData.new()
	b.battler_id = bid
	b.display_name = dname
	b.is_ally = is_ally
	b.level = 5
	b.initial_level = 5
	b.max_level = 99
	b.max_hp = 200
	b.max_mp = 50
	b.attack = 30
	b.defense = 10
	b.agility = 20
	b.weapon_animation_set_id = weapon_anim_id
	return b


func _run_all() -> void:
	print("=== Test Suite: Ally Weapon Animation ===")
	_test_defaults_and_backward_compat()
	_test_save_and_reload_ally_weapon_anim()
	await _test_runtime_weapon_animation_resolution()
	await _test_editor_ui_ally_weapon_anim()
	print("=== Summary: PASS=%d FAIL=%d ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _test_defaults_and_backward_compat() -> void:
	var ally := BattlerData.new()
	ally.is_ally = true
	var enemy := BattlerData.new()
	enemy.is_ally = false
	_assert(ally.weapon_animation_set_id == "", "味方 BattlerData の weapon_animation_set_id デフォルト値は空文字")
	_assert(ally.weapon_animation_set_id == enemy.weapon_animation_set_id, "味方と敵の初期値が一致している")

	# 既存デフォルトDB（weapon_animation_set_id 未定義の味方を含む）がエラーなく読み込めること
	var bdb := ResourceLoader.load("res://resources/defaultgame/data/database/battler_database.tres") as BattlerDatabase
	_assert(bdb != null and not bdb.battlers.is_empty(), "既存 battler_database.tres をエラーなく読み込める")
	if bdb != null:
		var checked_ally := false
		for b: BattlerData in bdb.battlers:
			if b != null and b.is_ally:
				_assert(typeof(b.weapon_animation_set_id) == TYPE_STRING, "既存味方バトラー(%s)の weapon_animation_set_id が String として安全に補完される" % b.battler_id)
				checked_ally = true
				break
		_assert(checked_ally, "既存DB内に味方バトラーが確認できた")


func _test_save_and_reload_ally_weapon_anim() -> void:
	var tmp_path := "user://test_ally_weapon_anim_db.tres"
	var db := BattlerDatabase.new()
	var ally := _make_battler("ally_save_test", "保存テスト味方", true, "anim_set_barehand_01")
	var arr: Array[BattlerData] = [ally]
	db.battlers = arr
	var err := ResourceSaver.save(db, tmp_path)
	_assert(err == OK, "味方バトラーの weapon_animation_set_id を含むDBを保存できる")

	var loaded := ResourceLoader.load(tmp_path, "", ResourceLoader.CACHE_MODE_IGNORE) as BattlerDatabase
	_assert(loaded != null and loaded.battlers.size() == 1, "保存したDBを再読み込みできる")
	if loaded != null and loaded.battlers.size() == 1:
		_assert(loaded.battlers[0].weapon_animation_set_id == "anim_set_barehand_01", "再読み込み後も weapon_animation_set_id が保持されている (got=%s)" % loaded.battlers[0].weapon_animation_set_id)

	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_path))


func _test_runtime_weapon_animation_resolution() -> void:
	# アニメーションセットDB（素手用: 12F, 武器用: 25F, 敵用: 18F）
	var anim_db := AnimationSetDatabase.new()
	var set_bare := AnimationSetData.new()
	set_bare.set_id = "anim_barehand"
	set_bare.display_name = "素手パンチ"
	set_bare.next_set_wait_frames = 12
	var set_sword := AnimationSetData.new()
	set_sword.set_id = "anim_sword"
	set_sword.display_name = "剣斬撃"
	set_sword.next_set_wait_frames = 25
	var set_enemy := AnimationSetData.new()
	set_enemy.set_id = "anim_enemy_claw"
	set_enemy.display_name = "敵ひっかき"
	set_enemy.next_set_wait_frames = 18
	var sets: Array[AnimationSetData] = [set_bare, set_sword, set_enemy]
	anim_db.sets = sets

	# 装備スロットDB（武器スロット・防具スロット）
	var slot_db := EquipmentSlotDatabase.new()
	var slot_w := EquipmentSlotData.new()
	slot_w.slot_id = "weapon"
	slot_w.display_name = "武器"
	var slot_a := EquipmentSlotData.new()
	slot_a.slot_id = "armor"
	slot_a.display_name = "防具"
	var slots: Array[EquipmentSlotData] = [slot_w, slot_a]
	slot_db.slots = slots

	# 装備データ
	var sword := EquipmentData.new()
	sword.equipment_id = "eq_sword"
	sword.display_name = "テスト剣"
	sword.equipment_category = EquipmentData.EQUIPMENT_CATEGORY_WEAPON
	sword.equipable_slot_ids = PackedStringArray(["weapon"])
	sword.attack_animation_set_id = "anim_sword"

	var sword_no_anim := EquipmentData.new()
	sword_no_anim.equipment_id = "eq_sword_no_anim"
	sword_no_anim.display_name = "アニメ未設定剣"
	sword_no_anim.equipment_category = EquipmentData.EQUIPMENT_CATEGORY_WEAPON
	sword_no_anim.equipable_slot_ids = PackedStringArray(["weapon"])
	sword_no_anim.attack_animation_set_id = ""

	var armor := EquipmentData.new()
	armor.equipment_id = "eq_armor"
	armor.display_name = "テスト鎧"
	armor.equipment_category = EquipmentData.EQUIPMENT_CATEGORY_ARMOR
	armor.equipable_slot_ids = PackedStringArray(["armor"])

	var eq_db := EquipmentDatabase.new()
	var eqs: Array[EquipmentData] = [sword, sword_no_anim, armor]
	eq_db.equipments = eqs

	var ally_data := _make_battler("ally_bare", "格闘家", true, "anim_barehand")
	var enemy_data := _make_battler("enemy_claw", "爪モンスター", false, "anim_enemy_claw")
	var ally_invalid_data := _make_battler("ally_inv", "無効ID味方", true, "nonexistent_anim_999")

	var ctrl := BattleSceneController.new()
	var bm := BattleManager.new()
	bm.name = "BattleManager"
	bm.animation_set_database = anim_db
	bm.equipment_slot_database = slot_db
	bm.equipment_database = eq_db
	bm.auto_finish_presentation = true
	ctrl.add_child(bm)
	ctrl.battle_manager = bm
	root.add_child(ctrl)

	var anim_player := _BattleAnimationPlayer.new()
	root.add_child(anim_player)

	var p_arr: Array[BattlerData] = [ally_data, ally_invalid_data]
	var e_arr: Array[BattlerData] = [enemy_data]
	bm.start_battle(p_arr, e_arr)

	var ally_st: BattlerState = null
	var ally_inv_st: BattlerState = null
	var enemy_st: BattlerState = null
	for st: BattlerState in bm.get_all_battler_states():
		if st == null:
			continue
		var bid := st.get_source_data().battler_id
		if bid == "ally_bare":
			ally_st = st
		elif bid == "ally_inv":
			ally_inv_st = st
		elif bid == "enemy_claw":
			enemy_st = st

	# ケース1: 素手（武器未装備）時はバトラー（味方）DBの武器アニメを参照
	var bare_ids_player: PackedStringArray = anim_player.call("_collect_normal_attack_animation_set_ids", ally_st)
	var bare_ids_ctrl: PackedStringArray = ctrl.call("_collect_normal_attack_set_ids", ally_st)
	_assert(bare_ids_player == PackedStringArray(["anim_barehand"]), "素手時: BattleAnimationPlayer が味方DBの武器アニメを参照 (got=%s)" % str(bare_ids_player))
	_assert(bare_ids_ctrl == PackedStringArray(["anim_barehand"]), "素手時: BattleSceneController が味方DBの武器アニメを参照 (got=%s)" % str(bare_ids_ctrl))
	var wait_bare := ctrl.compute_action_animation_wait_frames({
		"actor_id": ally_st.get_instance_id(),
		"action_type": BattleAction.ACTION_TYPE_ATTACK,
		"skill_id": "",
		"targets": [],
	})
	_assert(wait_bare == 12, "素手時: 味方DB武器アニメのウェイト(12F)が正しく計算される (got=%d)" % wait_bare)

	# ケース2: 防具のみ装備（武器未装備）時は素手扱いで味方DBの武器アニメを参照
	ally_st.equip_item("armor", armor)
	var armor_only_ids: PackedStringArray = anim_player.call("_collect_normal_attack_animation_set_ids", ally_st)
	_assert(armor_only_ids == PackedStringArray(["anim_barehand"]), "防具のみ装備時: 素手扱いで味方DBの武器アニメを参照 (got=%s)" % str(armor_only_ids))

	# ケース3: 武器を装備している場合は装備DBの攻撃アニメーションを優先参照
	ally_st.equip_item("weapon", sword)
	var weapon_ids_player: PackedStringArray = anim_player.call("_collect_normal_attack_animation_set_ids", ally_st)
	var weapon_ids_ctrl: PackedStringArray = ctrl.call("_collect_normal_attack_set_ids", ally_st)
	_assert(weapon_ids_player == PackedStringArray(["anim_sword"]), "武器装備時: BattleAnimationPlayer が装備DBの攻撃アニメを優先参照 (got=%s)" % str(weapon_ids_player))
	_assert(weapon_ids_ctrl == PackedStringArray(["anim_sword"]), "武器装備時: BattleSceneController が装備DBの攻撃アニメを優先参照 (got=%s)" % str(weapon_ids_ctrl))
	var wait_sword := ctrl.compute_action_animation_wait_frames({
		"actor_id": ally_st.get_instance_id(),
		"action_type": BattleAction.ACTION_TYPE_ATTACK,
		"skill_id": "",
		"targets": [],
	})
	_assert(wait_sword == 25, "武器装備時: 装備DB攻撃アニメのウェイト(25F)が正しく計算される (got=%d)" % wait_sword)

	# ケース4: 武器を装備しているが装備側の攻撃アニメが未設定の場合は素手アニメにフォールバックしない
	ally_st.equip_item("weapon", sword_no_anim)
	var weapon_no_anim_ids: PackedStringArray = anim_player.call("_collect_normal_attack_animation_set_ids", ally_st)
	_assert(weapon_no_anim_ids.is_empty(), "武器装備時(装備側アニメ未設定): 素手アニメへフォールバックせず空となる (got=%s)" % str(weapon_no_anim_ids))

	# ケース5: 武器を外して再び素手に戻すと味方DBの武器アニメに戻る
	ally_st.unequip_slot("weapon")
	var unequip_ids: PackedStringArray = anim_player.call("_collect_normal_attack_animation_set_ids", ally_st)
	_assert(unequip_ids == PackedStringArray(["anim_barehand"]), "武器解除後(素手): 再び味方DBの武器アニメを参照する (got=%s)" % str(unequip_ids))

	# ケース6: 無効なアニメーションセットIDでもクラッシュせず安全に 0F / 0件処理される
	var wait_invalid := ctrl.compute_action_animation_wait_frames({
		"actor_id": ally_inv_st.get_instance_id(),
		"action_type": BattleAction.ACTION_TYPE_ATTACK,
		"skill_id": "",
		"targets": [],
	})
	_assert(wait_invalid == 0, "無効なアニメーションIDでもクラッシュせずウェイト 0F で安全処理される (got=%d)" % wait_invalid)

	# ケース7: 敵バトラーの武器アニメ参照挙動に影響がないこと
	var enemy_ids: PackedStringArray = anim_player.call("_collect_normal_attack_animation_set_ids", enemy_st)
	_assert(enemy_ids == PackedStringArray(["anim_enemy_claw"]), "敵バトラーの武器アニメ参照が従来通り動作する (got=%s)" % str(enemy_ids))
	var wait_enemy := ctrl.compute_action_animation_wait_frames({
		"actor_id": enemy_st.get_instance_id(),
		"action_type": BattleAction.ACTION_TYPE_ATTACK,
		"skill_id": "",
		"targets": [],
	})
	_assert(wait_enemy == 18, "敵バトラーの武器アニメウェイト(18F)が従来通り計算される (got=%d)" % wait_enemy)

	anim_player.queue_free()
	ctrl.queue_free()
	await process_frame


func _test_editor_ui_ally_weapon_anim() -> void:
	var editor_scene := load("res://editor/scenes/database_editor_scene.tscn") as PackedScene
	_assert(editor_scene != null, "database_editor_scene.tscn を読み込める")
	if editor_scene == null:
		return
	var ed := editor_scene.instantiate()
	root.add_child(ed)
	await process_frame
	await process_frame

	# 味方バトラーを選択して詳細UIを再構築し、「武器アニメ」ラベルが表示されていることを確認
	var bdb: BattlerDatabase = ed.get("_battler_db") as BattlerDatabase
	if bdb != null:
		var ally_idx := -1
		for i in range(bdb.battlers.size()):
			if bdb.battlers[i] != null and bdb.battlers[i].is_ally:
				ally_idx = i
				break
		if ally_idx >= 0:
			ed.set("_selected_battler_idx", ally_idx)
			ed.call("_rebuild_battler_detail")
			await process_frame
			var basic_box: Node = ed.get("_battler_basic_box")
			var found_weapon_anim_label := false
			if basic_box != null:
				var stack: Array[Node] = [basic_box]
				while not stack.is_empty():
					var n: Node = stack.pop_back()
					if n is Label and (n as Label).text.contains("武器アニメ"):
						found_weapon_anim_label = true
						break
					for c in n.get_children():
						stack.append(c)
			_assert(found_weapon_anim_label, "DBエディタの味方バトラー詳細画面に「武器アニメ」項目が表示されている")

	ed.queue_free()
	await process_frame
