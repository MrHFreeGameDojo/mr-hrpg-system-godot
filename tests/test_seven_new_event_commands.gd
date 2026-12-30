extends SceneTree

var _failed: int = 0

func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		printerr("[FAIL] ", msg)
		_failed += 1


func _init() -> void:
	var session := MapRuntimeSession.new()
	session.initialize_from_databases(false)

	var ally_id := ""
	if session.battler_db != null:
		for b: BattlerData in session.battler_db.battlers:
			if b != null and b.is_ally and not b.battler_id.is_empty():
				ally_id = b.battler_id
				break
	_assert_true(not ally_id.is_empty(), "Need at least one ally in battler_db")

	if not ally_id.is_empty():
		session.add_party_member(ally_id, true)
		var member := session.find_party_member(ally_id)
		_assert_true(member != null, "Added ally should be found")

		# 1. 極意強化の増減（C++ learn_mastery / forget_mastery）
		var mastery_id := ""
		if session.mastery_db != null and session.mastery_db.get("masteries") is Array:
			for m_raw in session.mastery_db.masteries:
				var md := m_raw as MasteryData
				if md != null and not md.mastery_id.is_empty():
					mastery_id = md.mastery_id
					break
		if not mastery_id.is_empty():
			MapEventCommand.apply_state_command({
				"type": MapEventCommand.TYPE_CHANGE_MASTERY,
				"operation": "add",
				"actor_id": ally_id,
				"mastery_id": mastery_id,
			}, session)
			_assert_true(member.get_unlocked_mastery_ids().has(mastery_id), "Mastery should be unlocked after add")

			MapEventCommand.apply_state_command({
				"type": MapEventCommand.TYPE_CHANGE_MASTERY,
				"operation": "remove",
				"actor_id": ally_id,
				"mastery_id": mastery_id,
			}, session)
			_assert_true(not member.get_unlocked_mastery_ids().has(mastery_id), "Mastery should be removed after forget")

		# 2. スキルのセット（スキルスロット制無効時は安全にスルー）
		var cmd_slot := MapEventCommand.create_default(MapEventCommand.TYPE_SET_SKILL_SLOT)
		cmd_slot["actor_id"] = ally_id
		cmd_slot["skill_id"] = "dummy_skill"
		var slot_res := session.set_actor_skill_slot_by_event(ally_id, "dummy_skill", "equip")
		if not session.is_skill_slot_system_enabled():
			_assert_true(bool(slot_res.get("skipped", false)), "Skill slot op should skip safely when system disabled")
		_assert_true(not MapEventCommand.format_summary(cmd_slot).is_empty(), "TYPE_SET_SKILL_SLOT summary should not be empty")

		# 3. 味方の装備変更の個別禁止
		MapEventCommand.apply_state_command({
			"type": MapEventCommand.TYPE_CHANGE_ACTOR_EQUIP_LOCK,
			"actor_id": ally_id,
			"locked": true,
		}, session)
		_assert_true(session.is_actor_equip_locked(ally_id), "Actor equip lock should be ON")
		var eq_res := session.equip_from_inventory(0, "weapon", "nonexistent")
		_assert_true(not bool(eq_res.get("ok", true)), "Locked actor must reject equip_from_inventory")
		var uneq_res := session.unequip_to_inventory(0, "weapon")
		_assert_true(not bool(uneq_res.get("ok", true)), "Locked actor must reject unequip_to_inventory")

		MapEventCommand.apply_state_command({
			"type": MapEventCommand.TYPE_CHANGE_ACTOR_EQUIP_LOCK,
			"actor_id": ally_id,
			"locked": false,
		}, session)
		_assert_true(not session.is_actor_equip_locked(ally_id), "Actor equip lock should be OFF")

	# 4. アイテムのランダム獲得（重み付き抽選）
	var item_id := ""
	if session.skill_db != null:
		for sk: SkillData in session.skill_db.skills:
			if sk != null and sk.action_type == BattleAction.ACTION_TYPE_ITEM and not sk.skill_id.is_empty():
				item_id = sk.skill_id
				break
	if not item_id.is_empty():
		var before_cnt := session.get_item_count(item_id)
		var rres := session.grant_random_item([
			{ "kind": "item", "item_id": item_id, "count": 3, "priority": 100 },
		])
		_assert_true(bool(rres.get("ok", false)) and session.get_item_count(item_id) == before_cnt + 3,
			"grant_random_item should add 3 items")

		# 5. アイテムの退避・復元（スロット1〜20）
		var st_res := session.stash_inventory(5)
		_assert_true(bool(st_res.get("ok", false)) and session.get_item_count(item_id) == 0,
			"stash_inventory should remove items from bag")
		var rs_res := session.restore_inventory(5)
		_assert_true(bool(rs_res.get("ok", false)) and session.get_item_count(item_id) == before_cnt + 3,
			"restore_inventory should restore items to bag")
		var empty_rs := session.restore_inventory(5)
		_assert_true(bool(empty_rs.get("skipped", false)), "restoring already-emptied slot should skip safely")

	# 6. 職業画面の実行コマンド要約・デフォルト
	var cmd_job := MapEventCommand.create_default(MapEventCommand.TYPE_OPEN_JOB_SCREEN)
	cmd_job["actor_id"] = ally_id
	_assert_true(MapEventCommand.format_summary(cmd_job).find("職業画面の実行") >= 0, "TYPE_OPEN_JOB_SCREEN summary mismatch")

	# 7. 全関連スクリプトのコンパイル・ロード確認（構文チェック）
	for spath: String in [
		"res://core/scripts/map/map_runtime_session.gd",
		"res://core/scripts/map/map_event_command.gd",
		"res://core/scripts/map/map_event_runner.gd",
		"res://core/scripts/map/map_menu_scene.gd",
		"res://core/scripts/map/map_prototype_scene.gd",
		"res://core/scripts/map/map_shop_scene.gd",
		"res://core/scripts/map/party_formation_overlay.gd",
		"res://core/scripts/title/game_title_scene.gd",
		"res://core/scripts/battle/battle_scene_controller.gd",
		"res://core/scripts/battle/battle_test_ui.gd",
		"res://editor/scripts/map_event_command_editor.gd",
	]:
		var sc := load(spath)
		_assert_true(sc != null, "Script should load cleanly without parse error: %s" % spath)

	if _failed > 0:
		printerr("FAILED: %d checks" % _failed)
		quit(1)
	else:
		print("[PASS] All 7 new event commands checks passed.")
		quit(0)
