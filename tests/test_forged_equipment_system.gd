extends SceneTree

## 錬成装備システムの統合単体テスト。

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	print("=== test_forged_equipment_system 開始 ===")
	_test_db_roundtrip_and_formulas()
	_test_grant_stats_and_affix_effects()
	_test_possession_limit_and_shop_guard()
	_test_recycle_balance_and_limit_edge()
	_test_reforge_salvage_and_equipped_protection()
	_test_save_load_and_legacy_compat()
	await _test_overlay_and_db_editor_ui()
	print("=== 完了: PASS=%d / FAIL=%d ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _assert_true(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] ", msg)
	else:
		_failed += 1
		printerr("  [FAIL] ", msg)


func _assert_eq(actual: Variant, expected: Variant, msg: String) -> void:
	_assert_true(actual == expected, "%s (actual=%s, expected=%s)" % [msg, str(actual), str(expected)])


func _create_fixture() -> MapRuntimeSession:
	var session := MapRuntimeSession.new()
	session.initialize_from_databases(false)

	var sys := GameSystemDatabase.new()
	sys.forged_equipment_limit = 100
	sys.use_equipment_ep = true
	sys.currency_unit = "G"
	session.system_db = sys

	# スロットDB
	var slot_db := EquipmentSlotDatabase.new()
	var s_wpn := EquipmentSlotData.new()
	s_wpn.slot_id = "weapon"
	s_wpn.display_name = "武器"
	slot_db.slots = [s_wpn]
	session.equipment_slot_db = slot_db

	# スキルDB（アイテム・使用スキル・パッシブ）
	var sk_db := SkillDatabase.new()
	var it_ore := SkillData.new()
	it_ore.skill_id = "it_ore"
	it_ore.display_name = "錬成鉱石"
	it_ore.action_type = SkillData.ACTION_TYPE_ITEM

	var sk_act := SkillData.new()
	sk_act.skill_id = "sk_fire_blade"
	sk_act.display_name = "炎刃"
	sk_act.action_type = BattleAction.ACTION_TYPE_SKILL_PHYSICAL

	var sk_pas := SkillData.new()
	sk_pas.skill_id = "sk_pas_might"
	sk_pas.display_name = "怪力付与"
	sk_pas.action_type = BattleAction.ACTION_TYPE_PASSIVE
	var p_prof := StatModifierProfile.new()
	p_prof.attack_flat = 7
	sk_pas.stat_changes = p_prof
	sk_db.skills = [it_ore, sk_act, sk_pas]
	session.skill_db = sk_db

	# 錬成装備効果DB
	var fdb := ForgedEquipmentEffectDatabase.new()
	var eff1 := ForgedEquipmentEffectData.new()
	eff1.effect_id = "eff_fierce"
	eff1.display_name = "猛攻"
	eff1.name_affix = "猛攻の"
	eff1.detail_description = "攻撃力上昇"
	eff1.level_attack = 1.5
	var e1_prof := StatModifierProfile.new()
	e1_prof.attack_flat = 5
	eff1.stat_changes = e1_prof
	fdb.effects = [eff1]
	session.forged_effect_db = fdb

	# 装備DB（錬成装備 + 通常装備）
	var eq_db := EquipmentDatabase.new()
	var fg := EquipmentData.new()
	fg.equipment_id = "fg_sword"
	fg.display_name = "錬成剣"
	fg.equipment_category = EquipmentData.EQUIPMENT_CATEGORY_WEAPON
	fg.equipable_slot_ids = PackedStringArray(["weapon"])
	fg.price = 100
	fg.sell_price = 0 # 下限1保証テスト用
	fg.required_ep = 2
	fg.is_forged_equipment = true
	fg.forged_level_attack = 2.0
	fg.forged_price_level_growth = 10.5
	fg.forged_sell_price_level_growth = 0.0
	fg.forged_ep_level_growth = 0.5
	var base_prof := StatModifierProfile.new()
	base_prof.attack_flat = 10
	fg.stat_changes = base_prof
	fg.reforge_item_id = "it_ore"
	fg.reforge_item_base_count = 2
	fg.reforge_item_level_multiplier = 1.1 # Lv10で floor(2 + 1.1*10)=13
	fg.salvage_item_id = "it_ore"
	fg.salvage_item_base_count = 1
	fg.salvage_item_level_multiplier = 1.2 # Lv10で floor(1 + 1.2*10)=13

	# 追加効果スロット2つ（効果DB + パッシブ）
	var sl1 := ForgedEquipmentAffixSlot.new()
	var c1 := ForgedEquipmentAffixCandidate.new()
	c1.source_kind = ForgedEquipmentEffectDatabase.FORGED_AFFIX_SOURCE_EFFECT
	c1.source_id = "eff_fierce"
	c1.priority = 10
	sl1.candidates = [c1]

	var sl2 := ForgedEquipmentAffixSlot.new()
	var c2 := ForgedEquipmentAffixCandidate.new()
	c2.source_kind = ForgedEquipmentEffectDatabase.FORGED_AFFIX_SOURCE_SKILL
	c2.source_id = "sk_pas_might"
	c2.priority = 10
	sl2.candidates = [c2]
	fg.forged_affix_slots = [sl1, sl2]

	var eq_zero := EquipmentData.new()
	eq_zero.equipment_id = "fg_zero"
	eq_zero.display_name = "無価値剣"
	eq_zero.is_forged_equipment = true
	eq_zero.price = 0
	eq_zero.sell_price = 0
	eq_zero.forged_sell_price_level_growth = -5.0

	eq_db.equipments = [fg, eq_zero]
	session.equipment_db = eq_db

	# 味方バトラー
	var bdb := BattlerDatabase.new()
	var hero := BattlerData.new()
	hero.battler_id = "hero_fg"
	hero.display_name = "鍛冶勇者"
	hero.is_ally = true
	hero.level = 1
	hero.initial_level = 1
	hero.max_hp = 100
	hero.attack = 20
	hero.base_ep = 20
	bdb.battlers = [hero]
	session.battler_db = bdb

	session.party.clear()
	session.reserve_actors.clear()
	var st := BattlerState.new()
	st.initialize_from_data(hero, 1, BattleManager.BATTLE_TEAM_PLAYER)
	session.party.append(st)
	session._sync_member_contexts(st)
	return session


func _test_db_roundtrip_and_formulas() -> void:
	print("[1] DB永続化ラウンドトリップ＆価格/EP/売値下限計算")
	var fdb := ForgedEquipmentEffectDatabase.new()
	var eff := ForgedEquipmentEffectData.new()
	eff.effect_id = "eff_rt"
	eff.display_name = "鋭利"
	eff.name_affix = "鋭利な"
	eff.detail_description = "攻撃力成長"
	eff.level_attack = 1.25
	var prof := StatModifierProfile.new()
	prof.attack_flat = 8
	eff.stat_changes = prof
	fdb.effects = [eff]
	var tmp := "user://_tmp_forged_eff_db.tres"
	_assert_eq(ResourceSaver.save(fdb, tmp), OK, "ForgedEquipmentEffectDatabase保存成功")
	var loaded := ResourceLoader.load(tmp) as ForgedEquipmentEffectDatabase
	_assert_true(loaded != null and loaded.effects.size() == 1, "再ロード成功")
	var le := loaded.effects[0] as ForgedEquipmentEffectData
	_assert_eq(le.name_affix, "鋭利な", "name_affix保持")
	_assert_true(is_equal_approx(le.level_attack, 1.25), "level_attack小数2桁保持")
	_assert_eq(le.stat_changes.attack_flat, 8, "StatModifierProfile流用保持")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))

	var session := _create_fixture()
	var fg := session.get_equipment_data("fg_sword")
	_assert_eq(fg.calculate_forged_price(10), 205, "購入価格Lv成長 floor(100+10*10.5)=205")
	_assert_eq(fg.calculate_forged_ep(5), 4, "EPLv成長 floor(2+5*0.5)=4")
	_assert_eq(fg.calculate_forged_sell_price(10), 1, "売値0以下でも最低1保証")
	var fg_zero := session.get_equipment_data("fg_zero")
	_assert_eq(fg_zero.calculate_forged_sell_price(99), 1, "マイナス成長の売値も最低1保証")
	_assert_eq(fg.calculate_reforge_item_count(0), 2, "再錬成個数Lv0=2")
	_assert_eq(fg.calculate_reforge_item_count(10), 13, "再錬成個数Lv10=floor(2+1.1*10)=13")
	_assert_eq(fg.calculate_salvage_item_count(0), 1, "分解個数Lv0=1")
	_assert_eq(fg.calculate_salvage_item_count(10), 13, "分解個数Lv10=floor(1+1.2*10)=13")
	var fg_base0 := EquipmentData.new()
	fg_base0.reforge_item_base_count = 0
	fg_base0.reforge_item_level_multiplier = 1.5
	fg_base0.salvage_item_base_count = 0
	fg_base0.salvage_item_level_multiplier = 0.5
	_assert_eq(fg_base0.calculate_reforge_item_count(5), 7, "再錬成基本0でも floor(0+1.5*5)=7")
	_assert_eq(fg_base0.calculate_salvage_item_count(5), 2, "分解基本0でも floor(0+0.5*5)=2")

	# システム設定クランプ（100〜500）
	session.system_db.forged_equipment_limit = 50
	_assert_eq(session.system_db.forged_equipment_limit, 100, "上限下限クランプ100")
	session.system_db.forged_equipment_limit = 999
	_assert_eq(session.system_db.forged_equipment_limit, 500, "上限上限クランプ500")


func _test_grant_stats_and_affix_effects() -> void:
	print("[2] 錬成装備入手・個体ステータス反映・追加効果・付与名詞")
	var session := _create_fixture()
	# イベントコマンド「錬成装備入手」経由
	MapEventCommand.apply_state_command({
		"type": MapEventCommand.TYPE_GRANT_FORGED_EQUIP,
		"equipment_id": "fg_sword",
		"equip_level": 4,
		"affix_count": 2,
	}, session)
	_assert_eq(session.get_forged_equipment_count(), 1, "錬成装備1個入手")
	var inst: ForgedEquipmentInstance = session.get_all_forged_instances()[0]
	_assert_eq(inst.equip_level, 4, "Lv4")
	_assert_eq(inst.affixes.size(), 2, "追加効果2個付与")
	var dname := session.get_forged_instance_display_name(inst)
	_assert_true(dname.contains("猛攻の"), "付与名詞が装備名に反映")
	_assert_true(dname.ends_with(" +4") and not dname.contains("Lv"), "Lv1以上は +4 形式で表示される")

	# Lv0 / Lv1 / Lv2 の表示名チェック
	var inst_lv0 := ForgedEquipmentInstance.new()
	inst_lv0.base_equipment_id = "fg_sword"
	inst_lv0.equip_level = 0
	_assert_eq(session.get_forged_instance_display_name(inst_lv0), "錬成剣", "Lv0はレベル表記なし")
	var inst_lv1 := ForgedEquipmentInstance.new()
	inst_lv1.base_equipment_id = "fg_sword"
	inst_lv1.equip_level = 1
	_assert_eq(session.get_forged_instance_display_name(inst_lv1), "錬成剣 +1", "Lv1は +1 表記")
	var inst_lv2 := ForgedEquipmentInstance.new()
	inst_lv2.base_equipment_id = "fg_sword"
	inst_lv2.equip_level = 2
	_assert_eq(session.get_forged_instance_display_name(inst_lv2), "錬成剣 +2", "Lv2は +2 表記")

	var eq_res := session.equip_forged_instance(0, "weapon", inst.instance_id)
	_assert_true(bool(eq_res.get("ok", false)), "錬成装備個体を装着成功")
	# 計算:
	# hero base atk = 20
	# fg base atk_flat = 10
	# fg lv4 atk = floor(4*2.0) = 8
	# eff_fierce flat = 5, lv4 = floor(4*1.5) = 6
	# sk_pas_might flat = 7
	# total = 20 + 10 + 8 + 5 + 6 + 7 = 56
	_assert_eq(session.party[0].get_effective_attack(), 56, "基礎+Lv成長+効果DB+パッシブ全反映(56)")


func _test_possession_limit_and_shop_guard() -> void:
	print("[3] 所持個数上限ガード（入手・add_equipment・店購入）")
	var session := _create_fixture()
	session.system_db.forged_equipment_limit = 100
	session.gold = 999999
	for _i in range(100):
		session.grant_forged_equipment("fg_sword", 1, 0)
	_assert_eq(session.get_forged_equipment_count(), 100, "100個ちょうど所持")
	var over := session.grant_forged_equipment("fg_sword", 1, 0)
	_assert_true(not bool(over.get("ok", false)), "上限100でgrant拒否")
	_assert_eq(session.get_equipment_addable_count("fg_sword"), 0, "addable_count=0")
	session.add_equipment("fg_sword", 3)
	_assert_eq(session.get_forged_equipment_count(), 100, "add_equipment経由でも上限超過しない")
	var buy_res := session.buy_goods("equipment", "fg_sword", 100, 1)
	_assert_true(not bool(buy_res.get("ok", false)), "ショップ購入でも上限超過拒否")


func _test_recycle_balance_and_limit_edge() -> void:
	print("[4] リサイクルバランス算出＆上限到達時実行可能チェック")
	var session := _create_fixture()
	_assert_eq(session.calculate_recycle_result_level(10, 10, 10, -1), 10, "同Lv素材はmin/maxでクランプ")
	_assert_eq(session.calculate_recycle_result_level(10, 10, 10, 1), 10, "同Lv素材は+1しても10")
	_assert_eq(session.calculate_recycle_result_level(5, 10, 15, -1), 9, "平均10-1=9")
	_assert_eq(session.calculate_recycle_result_level(5, 10, 15, 0), 10, "平均10+0=10")
	_assert_eq(session.calculate_recycle_result_level(5, 10, 15, 1), 11, "平均10+1=11")

	# 上限100到達状態でも 3消費→1生成 で 98個になり成功する
	session.system_db.forged_equipment_limit = 100
	for i in range(100):
		session.grant_forged_equipment("fg_sword", 5 + (i % 6), 1)
	var all := session.get_all_forged_instances()
	var mats := [all[0].instance_id, all[1].instance_id, all[2].instance_id]
	var rec := session.recycle_forged_instances(mats)
	_assert_true(bool(rec.get("ok", false)), "上限到達状態でもリサイクル成功")
	_assert_eq(session.get_forged_equipment_count(), 98, "100-3+1=98個")


func _test_reforge_salvage_and_equipped_protection() -> void:
	print("[5] 再錬成・分解・装備中アイテム保護")
	var session := _create_fixture()
	var g := session.grant_forged_equipment("fg_sword", 10, 2)
	var fid := str(g["instance_id"])

	# 装備中は保護される
	session.equip_forged_instance(0, "weapon", fid)
	_assert_true(not bool(session.reforge_forged_instance(fid).get("ok", false)), "装備中は再錬成不可")
	_assert_true(not bool(session.salvage_forged_instance(fid).get("ok", false)), "装備中は分解不可")
	_assert_true(not bool(session.sell_forged_instance(fid).get("ok", false)), "装備中は売却不可")

	# 装備解除
	session.unequip_to_inventory(0, "weapon")
	_assert_true(not session.is_forged_instance_equipped(fid), "解除後は非装備")
	_assert_eq(session.get_forged_equipment_count(), 1, "解除後も個体数維持（二重増減なし）")

	# 再錬成: アイテム不足→拒否（Lv10必要数は floor(2+1.1*10)=13）
	_assert_true(not bool(session.reforge_forged_instance(fid).get("ok", false)), "必要アイテム不足時は再錬成不可")
	session.add_item("it_ore", 20)
	var rf := session.reforge_forged_instance(fid)
	_assert_true(bool(rf.get("ok", false)), "必要アイテム消費で再錬成成功")
	_assert_eq(session.get_item_count("it_ore"), 7, "20 - 13(Lv10必要数) = 7")

	# 分解: Lv10 -> it_ore +13 (floor(1+1.2*10)=13)
	var sv := session.salvage_forged_instance(fid)
	_assert_true(bool(sv.get("ok", false)), "分解成功")
	_assert_eq(session.get_forged_equipment_count(), 0, "分解後個体削除")
	_assert_eq(session.get_item_count("it_ore"), 20, "7 + 13 = 20")


func _test_save_load_and_legacy_compat() -> void:
	print("[6] セーブ/ロード互換＆旧セーブ安全初期化")
	var session := _create_fixture()
	var g := session.grant_forged_equipment("fg_sword", 6, 2)
	var fid := str(g["instance_id"])
	session.equip_forged_instance(0, "weapon", fid)

	var saved_list: Array = session.serialize_forged_instances_for_save()
	var actor_dict: Dictionary = session._serialize_actor_state(session.party[0])

	var s2 := _create_fixture()
	s2.restore_forged_instances_from_save(saved_list, 10)
	var m2 := s2._deserialize_actor_state(actor_dict)
	_assert_eq(s2.get_forged_equipment_count(), 1, "個体リスト復元")
	_assert_true(m2 != null, "アクター復元")
	var eq_map: Dictionary = m2.get_equipped_items()
	var weq := eq_map.get("weapon", null) as EquipmentData
	_assert_true(weq != null and weq.get_forged_instance_id() == fid, "装備中の錬成個体ID復元")
	_assert_eq(weq.get_forged_level(), 6, "装備中の錬成Lv6復元")

	# 旧セーブ互換（欠損時は空）
	var s3 := _create_fixture()
	s3.restore_forged_instances_from_save([], 1)
	var legacy_actor: Dictionary = actor_dict.duplicate(true)
	legacy_actor.erase("equipped_forged_instance_ids")
	var m3 := s3._deserialize_actor_state(legacy_actor)
	_assert_eq(s3.get_forged_equipment_count(), 0, "旧セーブ互換: 個体0")
	_assert_true(m3 != null, "旧セーブアクター復元成功")


func _test_overlay_and_db_editor_ui() -> void:
	print("[7] 専用UIオーバーレイ＆DBエディタタブ生成検証")
	var session := _create_fixture()
	session.grant_forged_equipment("fg_sword", 2, 1)
	session.grant_forged_equipment("fg_sword", 3, 1)
	session.grant_forged_equipment("fg_sword", 4, 1)
	var ov := ForgedEquipmentOverlay.new()
	root.add_child(ov)
	await process_frame
	# 3モード共通: カーソル音 & 決定後フォーカス維持の検証
	var am := AudioManager.ensure_instance()
	var sample_se_path := ""
	var real_se_db := DatabaseStorage.load_audio_database(DatabaseStorage.AUDIO_CATEGORY_SE)
	if real_se_db != null:
		for re: AudioEntryData in real_se_db.entries:
			if re != null and not re.file_path.strip_edges().is_empty():
				sample_se_path = re.file_path
				break
	_assert_true(not sample_se_path.is_empty(), "テスト用SEファイルパスを取得できた")
	var se_db := AudioDatabase.new()
	var se_entries: Array[AudioEntryData] = []
	for pair in [["se_cursor", "カーソル"], ["se_ok", "決定"], ["se_cancel", "キャンセル"], ["se_buzzer", "ブザー"]]:
		var e := AudioEntryData.new()
		e.audio_id = str(pair[0])
		e.display_name = str(pair[1])
		e.volume = 100
		e.frequency = 100
		e.file_path = sample_se_path
		se_entries.append(e)
	se_db.entries = se_entries
	session.se_db = se_db
	session.system_db.cursor_se_id = "se_cursor"
	session.system_db.ok_se_id = "se_ok"
	session.system_db.cancel_se_id = "se_cancel"
	session.system_db.buzzer_se_id = "se_buzzer"
	session.add_item("it_ore", 50)
	for mode in ["reforge", "salvage", "recycle"]:
		if session.get_forged_equipment_count() < 3:
			while session.get_forged_equipment_count() < 3:
				session.grant_forged_equipment("fg_sword", 2 + session.get_forged_equipment_count(), 1)
		AudioManager.reset_system_se_debounce()
		ov.open(session, mode)
		await process_frame
		_assert_true(ov.visible and ov._item_buttons.size() == 3, "%s UIが開き3件表示される" % mode)
		_assert_eq(ov.get_viewport().gui_get_focus_owner(), ov._item_buttons[0], "%s 起動直後は先頭ボタンにフォーカス" % mode)
		_assert_eq(am._last_system_se_kind, "", "%s 起動直後の初回フォーカスではカーソル音が鳴らない" % mode)

		# キー操作での移動 → カーソル音が鳴る
		var key_down := InputEventKey.new()
		key_down.keycode = KEY_DOWN
		key_down.pressed = true
		ov._track_input_device(key_down)
		AudioManager.reset_system_se_debounce()
		ov._item_buttons[1].grab_focus()
		await process_frame
		_assert_eq(am._last_system_se_kind, "cursor", "%s キー移動でカーソル音が鳴る" % mode)

		# 実行ボタンへキー移動 → カーソル音が鳴る
		AudioManager.reset_system_se_debounce()
		ov._exec_btn.grab_focus()
		await process_frame
		_assert_eq(am._last_system_se_kind, "cursor", "%s 実行ボタンへのキー移動でカーソル音が鳴る" % mode)
		ov._item_buttons[0].grab_focus()
		await process_frame

		# キー決定後 → フォーカスが維持される
		var target_btn: Button = ov._item_buttons[0]
		var target_fid := str(target_btn.get_meta(&"instance_id", ""))
		target_btn.pressed.emit()
		await process_frame
		var cur_focus := ov.get_viewport().gui_get_focus_owner()
		_assert_true(cur_focus != null and ov.is_ancestor_of(cur_focus) and str(cur_focus.get_meta(&"instance_id", "")) == target_fid, "%s 装備ボタン決定後にフォーカスが維持される" % mode)

		# マウス決定後 → フォーカスが維持される
		var mouse_ev := InputEventMouseButton.new()
		mouse_ev.button_index = MOUSE_BUTTON_LEFT
		mouse_ev.pressed = true
		ov._track_input_device(mouse_ev)
		var cur_btn := ov.get_viewport().gui_get_focus_owner() as Button
		cur_btn.pressed.emit() # 選択解除
		await process_frame
		var after_mouse_focus := ov.get_viewport().gui_get_focus_owner()
		_assert_true(after_mouse_focus != null and ov.is_ancestor_of(after_mouse_focus), "%s マウス決定後もフォーカスが維持される" % mode)

		# 必要数選択して実行ダイアログ → キャンセル → フォーカス復帰
		if mode == "recycle":
			for i in range(3):
				ov._item_buttons[i].pressed.emit()
		else:
			ov._item_buttons[0].pressed.emit()
		await process_frame
		ov._on_exec_pressed()
		await process_frame
		ov._confirm_dialog.hide()
		ov._confirm_dialog.canceled.emit()
		await process_frame
		_assert_eq(ov.get_viewport().gui_get_focus_owner(), ov._exec_btn, "%s 確認キャンセル後に実行ボタンへフォーカス復帰" % mode)

		# 確認ダイアログ確定（実行成功） → フォーカスが維持される
		ov._on_exec_pressed()
		await process_frame
		ov._confirm_dialog.hide()
		ov._confirm_dialog.confirmed.emit()
		await process_frame
		var after_exec_focus := ov.get_viewport().gui_get_focus_owner()
		_assert_true(after_exec_focus != null and ov.is_ancestor_of(after_exec_focus), "%s 実行確定後もフォーカスが維持される" % mode)
		if mode == "reforge":
			_assert_eq(str(after_exec_focus.get_meta(&"instance_id", "")), target_fid, "reforge 確定後は同一装備ボタンにフォーカス維持")
	ov.queue_free()
	await process_frame

	# 後続の装備画面バッグ検証用に3個へ揃える
	while session.get_forged_equipment_count() < 3:
		session.grant_forged_equipment("fg_sword", 2 + session.get_forged_equipment_count(), 1)

	# 装備画面バッグ一覧に非装備の錬成装備個体が表示されること
	var menu_packed := load("res://core/scenes/map/map_menu_scene.tscn") as PackedScene
	var menu := menu_packed.instantiate() as MapMenuScene
	root.add_child(menu)
	await process_frame
	menu.open_menu(session, { "map_name": "テストマップ" })
	await process_frame
	var bag_entries: Array[Dictionary] = menu._build_equip_bag_entries(session.party[0], "weapon")
	var found_forged_cnt := 0
	for e in bag_entries:
		if bool(e.get("is_forged", false)):
			found_forged_cnt += 1
	_assert_eq(found_forged_cnt, 3, "装備画面バッグ一覧に錬成装備個体3件が表示される")
	menu.queue_free()
	await process_frame

	var ed_packed := load("res://editor/scenes/database_editor_scene.tscn") as PackedScene
	var ed := ed_packed.instantiate()
	root.add_child(ed)
	await process_frame
	_assert_true(ed._forged_effect_list != null and ed._forged_effect_profile_editor != null, "DBエディタに錬成装備効果DBタブ＆共通ステータス変化エディタが存在")
	ed._on_add_forged_effect()
	await process_frame
	_assert_true(ed._forged_effect_db != null and ed._forged_effect_db.effects.size() >= 1, "DBエディタで錬成装備効果を追加可能")
	ed.queue_free()
	await process_frame
