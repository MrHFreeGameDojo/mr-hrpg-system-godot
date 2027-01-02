extends SceneTree

var _passed: int = 0
var _failed: int = 0


func _assert(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s" % label)
	else:
		_failed += 1
		push_error("  [FAIL] %s" % label)


func _initialize() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	print("=== ドロップ率増加率 / ゲームバージョン / 未来バージョンガード 検証テスト開始 ===")
	await _test_drop_rate_bonus_core()
	_test_game_version_format_and_props()
	await _test_editor_ui_positions()
	await _test_game_title_version_display()
	await _test_future_version_guards()
	print("=== 結果: PASS=%d / FAIL=%d ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _test_drop_rate_bonus_core() -> void:
	print("--- 1. ドロップ率増加率 (StatModifierProfile / BattlerState / BattleManager) ---")
	var prof1 := StatModifierProfile.new()
	prof1.drop_rate_bonus_rate = 1.0
	_assert(absf(prof1.drop_rate_bonus_rate - 1.0) < 1e-6, "StatModifierProfile.drop_rate_bonus_rate = 1.0")
	prof1.drop_rate_bonus_rate = -5.0
	_assert(absf(prof1.drop_rate_bonus_rate - (-1.0)) < 1e-6, "StatModifierProfile.drop_rate_bonus_rate 下限クランプ -1.0")
	prof1.drop_rate_bonus_rate = 0.5

	var prof2 := StatModifierProfile.new()
	prof2.drop_rate_bonus_rate = 0.5

	var ally_data := BattlerData.new()
	ally_data.battler_id = "test_ally_drop"
	ally_data.display_name = "テスト味方"
	ally_data.is_ally = true
	ally_data.max_hp = 200
	ally_data.attack = 100

	var ally_state := BattlerState.new()
	ally_state.initialize_from_data(ally_data, BattleManager.BATTLE_TEAM_PLAYER, 0)
	ally_state.add_equipment_profile(prof1)
	ally_state.add_equipment_profile(prof2)
	_assert(absf(ally_state.get_effective_drop_rate_bonus_rate() - 1.0) < 1e-6, "BattlerState.get_effective_drop_rate_bonus_rate() 合算 0.5 + 0.5 = 1.0")

	# BattleManager でのドロップ率反映テスト（0.5確率 × (1.0 + 1.0) = 1.0 確定ドロップ vs -1.0 で 0.0 確定ドロップなし）
	var enemy_data := BattlerData.new()
	enemy_data.battler_id = "test_enemy_drop"
	enemy_data.display_name = "テスト敵"
	enemy_data.is_ally = false
	enemy_data.max_hp = 10
	var de := DropItemEntry.new()
	de.reward_kind = DropItemEntry.REWARD_KIND_ITEM
	de.target_id = "test_drop_potion"
	de.chance_numerator = 1
	de.chance_denominator = 2 # 50%
	enemy_data.drop_items = [de]

	# ケースA & B: 実際に勝利させて drop_bonus_rate = +1.0 (100%確定) と -1.0 (0%確定) を確認
	var slot_db := EquipmentSlotDatabase.new()
	var slot_acc := EquipmentSlotData.new()
	slot_acc.slot_id = "accessory"
	slot_acc.display_name = "装飾品"
	slot_db.slots = [slot_acc]

	var eq_db := EquipmentDatabase.new()
	var eq_double := EquipmentData.new()
	eq_double.equipment_id = "eq_drop_2x"
	eq_double.display_name = "幸運の指輪"
	eq_double.equipable_slot_ids = PackedStringArray(["accessory"])
	eq_double.stat_changes = StatModifierProfile.new()
	eq_double.stat_changes.drop_rate_bonus_rate = 1.0
	var eq_zero := EquipmentData.new()
	eq_zero.equipment_id = "eq_drop_0x"
	eq_zero.display_name = "不運の指輪"
	eq_zero.equipable_slot_ids = PackedStringArray(["accessory"])
	eq_zero.stat_changes = StatModifierProfile.new()
	eq_zero.stat_changes.drop_rate_bonus_rate = -1.0
	eq_db.equipments = [eq_double, eq_zero]

	var a_double := BattlerData.new()
	a_double.battler_id = "a_double"
	a_double.display_name = "味方2倍"
	a_double.is_ally = true
	a_double.max_hp = 200
	a_double.attack = 200
	a_double.agility = 100
	a_double.initial_equipment = { "accessory": "eq_drop_2x" }

	enemy_data.reward_exp = 10

	var captured_summaries: Array = []
	var bm_win := BattleManager.new()
	bm_win.auto_finish_presentation = true
	bm_win.set_random_seed(20270102)
	root.add_child(bm_win)
	bm_win.set_equipment_slot_database(slot_db)
	bm_win.set_equipment_database(eq_db)
	bm_win.connect("experience_awarded", func(summary: Dictionary) -> void:
		captured_summaries.append(summary)
	)
	var atk_skill := SkillData.new()
	atk_skill.skill_id = "test_kill"
	atk_skill.display_name = "テスト斬"
	atk_skill.action_type = BattleAction.ACTION_TYPE_SKILL_PHYSICAL
	atk_skill.target_scope = 0 # SingleEnemy
	atk_skill.base_power = 9999
	atk_skill.success_rate = 1.0
	atk_skill.affected_by_hit_rate = false

	# +1.0 -> 50% * 2.0 = 100% ドロップ (5回連続成功確認)
	var all_hit := true
	var got_bonus_field := false
	var checked_effective := false
	for _i in range(5):
		captured_summaries.clear()
		bm_win.start_battle([a_double], [enemy_data])
		for _s in range(30):
			if bm_win.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND and bm_win.get_active_actor_id() >= 0:
				break
			await process_frame
		var actor_id: int = bm_win.get_active_actor_id()
		var enemy_ids: PackedInt32Array = bm_win.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)
		if not checked_effective:
			var b0: BattlerState = bm_win.get_battler_state(actor_id)
			if b0 != null:
				_assert(absf(b0.get_effective_drop_rate_bonus_rate() - 1.0) < 1e-6, "BattleManager内装備適用後のドロップ率増加率=1.0")
			checked_effective = true
		bm_win.submit_action(atk_skill.to_battle_action(actor_id, PackedInt32Array([enemy_ids[0]])))
		for _s in range(30):
			if not captured_summaries.is_empty():
				break
			await process_frame
		if captured_summaries.is_empty():
			all_hit = false
			break
		var sum: Dictionary = captured_summaries[0]
		if absf(float(sum.get("drop_bonus_rate", 0.0)) - 1.0) < 1e-6:
			got_bonus_field = true
		var items: Dictionary = sum.get("loot_items", {})
		if int(items.get("test_drop_potion", 0)) < 1:
			all_hit = false
	_assert(all_hit, "ドロップ率増加率 +1.0 (2倍) で基本50%アイテムが5回連続100%ドロップ")
	_assert(got_bonus_field, "勝利サマリーに drop_bonus_rate = 1.0 が記録される")

	# -1.0 -> 50% * 0.0 = 0% ドロップなし (5回連続0件確認)
	var a_zero := a_double.duplicate(true) as BattlerData
	a_zero.initial_equipment = { "accessory": "eq_drop_0x" }
	var all_miss := true
	for _i in range(5):
		captured_summaries.clear()
		bm_win.start_battle([a_zero], [enemy_data])
		for _s in range(30):
			if bm_win.get_current_state() == BattleManager.BATTLE_STATE_WAIT_FOR_COMMAND and bm_win.get_active_actor_id() >= 0:
				break
			await process_frame
		var actor_id: int = bm_win.get_active_actor_id()
		var enemy_ids: PackedInt32Array = bm_win.get_alive_battler_ids(BattleManager.BATTLE_TEAM_ENEMY)
		bm_win.submit_action(atk_skill.to_battle_action(actor_id, PackedInt32Array([enemy_ids[0]])))
		for _s in range(30):
			if not captured_summaries.is_empty():
				break
			await process_frame
		if captured_summaries.is_empty():
			all_miss = false
			break
		var items: Dictionary = captured_summaries[0].get("loot_items", {})
		if int(items.get("test_drop_potion", 0)) > 0:
			all_miss = false
	_assert(all_miss, "ドロップ率増加率 -1.0 (0倍) でアイテムが5回連続ドロップしない")
	bm_win.queue_free()
	await process_frame


func _test_game_version_format_and_props() -> void:
	print("--- 2. GameSystemDatabase バージョン項目・表示フォーマット ---")
	var sys := GameSystemDatabase.new()
	_assert(sys.game_version_major == 1 and sys.game_version_minor == 0 and sys.game_version_sub == 0, "既定バージョン数値 1.0.0")
	_assert(sys.game_version_prefix == "Ver" and sys.game_version_suffix == "", "既定前置='Ver' / 後置=''")
	_assert(sys.game_version_id == 1, "既定識別数値 = 1")
	_assert(sys.format_game_version_string() == "Ver.1.0.0", "既定フォーマット 'Ver.1.0.0'")

	sys.game_version_prefix = "Ver"
	sys.game_version_major = 2
	sys.game_version_minor = 3
	sys.game_version_sub = 4
	sys.game_version_suffix = "beta"
	sys.game_version_id = 20304
	_assert(sys.format_game_version_string() == "Ver.2.3.4.beta", "全項目指定フォーマット 'Ver.2.3.4.beta'")

	sys.game_version_prefix = ""
	sys.game_version_suffix = ""
	_assert(sys.format_game_version_string() == "2.3.4", "前置・後置空文字フォーマット '2.3.4'")

	sys.game_version_suffix = "rc1"
	_assert(sys.format_game_version_string() == "2.3.4.rc1", "後置のみ指定フォーマット '2.3.4.rc1'")


func _collect_label_texts(node: Node, out: PackedStringArray) -> void:
	if node is Label:
		out.push_back((node as Label).text.strip_edges())
	for c in node.get_children():
		if not c.is_queued_for_deletion():
			_collect_label_texts(c, out)


func _test_editor_ui_positions() -> void:
	print("--- 3. エディターUI 挿入位置検証 ---")
	var scene := load("res://editor/scenes/database_editor_scene.tscn") as PackedScene
	var ed := scene.instantiate()
	root.add_child(ed)
	await process_frame
	await process_frame

	# ステータス変化エディター（装備DBのステータス変化タブ）のフィールド効果順序確認
	ed._selected_equipment_idx = 0
	ed._rebuild_equipment_detail()
	await process_frame
	var prof_labels := PackedStringArray()
	_collect_label_texts(ed._equipment_profile_editor, prof_labels)
	var idx_gold := prof_labels.find("取得金額増加率")
	var idx_drop := prof_labels.find("ドロップ率増加率（0.0基準 / -0.5=半減, 1.0=2倍）")
	var idx_surp := prof_labels.find("不意打ち減少率（0.0基準 / -0.5=1.5倍, 1.0=無効）")
	_assert(idx_gold >= 0 and idx_drop > idx_gold and idx_surp > idx_drop,
		"ステータス変化: 取得金額増加率(%d) < ドロップ率増加率(%d) < 不意打ち減少率(%d)" % [idx_gold, idx_drop, idx_surp])

	# システムDB ゲーム基本情報のバージョン6項目位置確認
	ed._rebuild_system_detail()
	await process_frame
	var sys_labels := PackedStringArray()
	_collect_label_texts(ed._system_detail_box, sys_labels)
	var idx_name := sys_labels.find("ゲーム名")
	var idx_maj := sys_labels.find("バージョン（メジャー）")
	var idx_min := sys_labels.find("バージョン（マイナー）")
	var idx_sub := sys_labels.find("バージョン（サブ）")
	var idx_pre := sys_labels.find("バージョン（前置）")
	var idx_suf := sys_labels.find("バージョン（後置）")
	var idx_vid := sys_labels.find("バージョン（識別数値）")
	var idx_sr := sys_labels.find("クレジット用スタッフロール")
	_assert(
		idx_name >= 0 and idx_maj > idx_name and idx_min > idx_maj and idx_sub > idx_min
		and idx_pre > idx_sub and idx_suf > idx_pre and idx_vid > idx_suf and idx_sr > idx_vid,
		"システムDB: ゲーム名 < バージョン6項目 < クレジット用スタッフロール"
	)

	# スキルDB ダメージ判定区分・発動者倍率参照（案A）の表示・順序確認
	ed._selected_skill_idx = 0
	ed._rebuild_skill_detail()
	await process_frame
	var skill_labels := PackedStringArray()
	_collect_label_texts(ed._skill_detail_box, skill_labels)
	var idx_sec := skill_labels.find("■ ダメージ判定区分・発動者倍率参照")
	var idx_dt := skill_labels.find("ダメージ判定区分（防御・反射・ガード・回避）")
	var idx_ov := skill_labels.find("発動者倍率の参照上書き（与ダメ・回復・アイテム）")
	_assert(
		idx_sec >= 0 and idx_dt > idx_sec and idx_ov > idx_dt,
		"スキルDB(案A): セクション見出し(%d) < ダメージ判定区分(%d) < 発動者倍率の参照上書き(%d)" % [idx_sec, idx_dt, idx_ov]
	)

	ed.queue_free()
	await process_frame


func _test_game_title_version_display() -> void:
	print("--- 4. ゲーム側タイトル画面 右下バージョン表示 ---")
	var title_scene := load("res://core/scenes/title/game_title_scene.tscn") as PackedScene
	var inst := title_scene.instantiate()
	root.add_child(inst)
	await process_frame
	await process_frame
	var v_lbl := inst.find_child("GameVersionLabel", true, false) as Label
	_assert(v_lbl != null, "ゲーム側タイトル画面に GameVersionLabel が存在する")
	if v_lbl != null:
		var sys_db := DatabaseStorage.load_database(DatabaseStorage.SYSTEM_DB_FILE) as GameSystemDatabase
		var expected := sys_db.format_game_version_string() if sys_db != null else ""
		_assert(v_lbl.text == expected and not expected.is_empty(), "右下バージョン表示テキスト一致 ('%s' == '%s')" % [v_lbl.text, expected])
		_assert(v_lbl.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT and v_lbl.vertical_alignment == VERTICAL_ALIGNMENT_BOTTOM, "右下アライメント設定済み")
	inst.queue_free()
	await process_frame


func _test_future_version_guards() -> void:
	print("--- 5. 未来バージョンデータ読み込みガード検証 ---")
	# 5a. DatabaseStorage.check_app_version_compatible
	_assert(bool(DatabaseStorage.check_app_version_compatible("").get("ok", false)), "アプリバージョン未指定（旧データ）は許可")
	_assert(bool(DatabaseStorage.check_app_version_compatible("0.0.0.1").get("ok", false)), "古いアプリバージョン (0.0.0.1) は許可")
	_assert(bool(DatabaseStorage.check_app_version_compatible(AppVersion.IDENTIFIER_VERSION).get("ok", false)), "同一アプリバージョンは許可")
	var fut_app := DatabaseStorage.check_app_version_compatible("99.0.0.0", "Ver.99.0.0")
	_assert(not bool(fut_app.get("ok", true)) and bool(fut_app.get("version_blocked", false)), "未来アプリバージョン (99.0.0.0) はブロック")

	# 5b. ZIPインポートの未来バージョン拒否テスト
	var tmp_dir := "user://tmp_test_ver_guard/"
	DirAccess.make_dir_recursive_absolute(tmp_dir)
	var fut_zip := tmp_dir + "future_game.zip"
	var zp := ZIPPacker.new()
	if zp.open(fut_zip) == OK:
		var manifest := {
			"format": "mr_hrpg_database_pack",
			"version": 2,
			"app_version": "Ver.99.9.9",
			"app_identifier_version": "99.9.9.9",
			"game_name": "未来ゲーム",
		}
		zp.start_file("manifest.json")
		zp.write_file(JSON.stringify(manifest).to_utf8_buffer())
		zp.close_file()
		zp.start_file("data/database/game_system_database.tres")
		zp.write_file("[gd_resource type=\"GameSystemDatabase\" format=3]\n[resource]\n".to_utf8_buffer())
		zp.close_file()
		zp.close()
	var imp_res := DatabaseStorage.import_from_zip(fut_zip, true)
	_assert(not bool(imp_res.get("ok", true)) and bool(imp_res.get("version_blocked", false)), "ZIPインポート: 未来バージョンのゲームデータをブロック")
	DirAccess.remove_absolute(fut_zip)

	# 5c. VirtualGameDataLoader の未来バージョンマウント拒否テスト
	var ext_fut_dir := tmp_dir + "ext_future/"
	DirAccess.make_dir_recursive_absolute(ext_fut_dir)
	var mf := FileAccess.open(ext_fut_dir + "manifest.json", FileAccess.WRITE)
	mf.store_string(JSON.stringify({ "app_version": "Ver.99.0.0", "app_identifier_version": "99.0.0.0" }))
	mf.close()
	var mount_fut := VirtualGameDataLoader.mount_external_dir(ext_fut_dir)
	_assert(not mount_fut and VirtualGameDataLoader.has_version_block_error(), "VirtualGameDataLoader: 未来バージョンの外部フォルダをブロック")

	var ext_old_dir := tmp_dir + "ext_old/"
	DirAccess.make_dir_recursive_absolute(ext_old_dir)
	var mf2 := FileAccess.open(ext_old_dir + "manifest.json", FileAccess.WRITE)
	mf2.store_string(JSON.stringify({ "app_version": "Ver.0.0.1", "app_identifier_version": "0.0.0.1" }))
	mf2.close()
	var mount_old := VirtualGameDataLoader.mount_external_dir(ext_old_dir)
	_assert(mount_old and not VirtualGameDataLoader.has_version_block_error(), "VirtualGameDataLoader: 古いバージョンの外部フォルダは正常マウント")
	VirtualGameDataLoader.reset()

	# 5d. MapRuntimeSession セーブデータの未来ゲームバージョン／未来アプリバージョン拒否 & 古いデータ許可
	var session := MapRuntimeSession.new()
	var cur_sys := GameSystemDatabase.new()
	cur_sys.game_version_major = 1
	cur_sys.game_version_minor = 2
	cur_sys.game_version_sub = 0
	cur_sys.game_version_id = 10
	session.system_db = cur_sys

	var old_save := { "version": 3, "party": [], "map_id": "map_001", "game_version_id": 5, "app_identifier_version": "0.0.0.1" }
	_assert(bool(session.check_save_version_compatibility(old_save).get("ok", false)), "セーブ読込: 古いゲームバージョン(5 <= 10)＆古いアプリバージョンは許可")

	var legacy_save := { "version": 3, "party": [], "map_id": "map_001" }
	_assert(bool(session.check_save_version_compatibility(legacy_save).get("ok", false)), "セーブ読込: バージョン未記録の旧セーブデータは許可")

	var same_save := { "version": 3, "party": [], "map_id": "map_001", "game_version_id": 10, "app_identifier_version": AppVersion.IDENTIFIER_VERSION }
	_assert(bool(session.check_save_version_compatibility(same_save).get("ok", false)), "セーブ読込: 同一ゲームバージョン(10 == 10)は許可")

	var fut_gver_save := { "version": 3, "party": [], "map_id": "map_001", "game_version_id": 11, "game_version_display": "Ver.2.0.0" }
	var res_fg := session.check_save_version_compatibility(fut_gver_save)
	_assert(not bool(res_fg.get("ok", true)) and bool(res_fg.get("version_blocked", false)), "セーブ読込: 未来のゲームバージョン識別数値(11 > 10)をブロック")

	var fut_aver_save := { "version": 3, "party": [], "map_id": "map_001", "game_version_id": 10, "app_identifier_version": "99.0.0.0", "app_version": "Ver.99.0.0" }
	var res_fa := session.check_save_version_compatibility(fut_aver_save)
	_assert(not bool(res_fa.get("ok", true)) and bool(res_fa.get("version_blocked", false)), "セーブ読込: 未来のアプリバージョン(99.0.0.0)をブロック")

	# 5e. 表示バージョンのみ（識別バージョン空）の比較エッジケース
	_assert(bool(DatabaseStorage.check_app_version_compatible("", AppVersion.DISPLAY_VERSION).get("ok", false)), "表示バージョンのみ: 現在バージョン(%s)は許可" % AppVersion.DISPLAY_VERSION)
	_assert(bool(DatabaseStorage.check_app_version_compatible("", "Ver.0.0.1").get("ok", false)), "表示バージョンのみ: 古いバージョン(Ver.0.0.1)は許可")
	var fut_disp_only := DatabaseStorage.check_app_version_compatible("", "Ver.99.0.0")
	_assert(not bool(fut_disp_only.get("ok", true)) and bool(fut_disp_only.get("version_blocked", false)), "表示バージョンのみ: 未来バージョン(Ver.99.0.0)はブロック")
	var fut_v_prefix := DatabaseStorage.check_app_version_compatible("", "v1.0.0.beta")
	_assert(not bool(fut_v_prefix.get("ok", true)) and bool(fut_v_prefix.get("version_blocked", false)), "表示バージョンのみ: 前置v・後置beta付き未来バージョン(v1.0.0.beta)はブロック")

	# 5f. DatabaseStorage.check_game_profile_version_compatible & 複製/名称変更ガード
	var fake_gid := "tmpverguard999"
	var fake_dir := DatabaseStorage.get_user_game_dir(fake_gid)
	DirAccess.make_dir_recursive_absolute(fake_dir)
	var fmf := FileAccess.open(fake_dir + "manifest.json", FileAccess.WRITE)
	fmf.store_string(JSON.stringify({ "app_version": "Ver.99.0.0", "app_identifier_version": "99.0.0.0" }))
	fmf.close()
	var prof_fut := DatabaseStorage.check_game_profile_version_compatible(fake_gid)
	_assert(not bool(prof_fut.get("ok", true)) and bool(prof_fut.get("version_blocked", false)), "ローカルプロファイル: 未来バージョンのゲームデータをブロック")
	var copy_fut := DatabaseStorage.create_game_profile_with_result("複製テスト", "tmpcopyver999", fake_gid, false)
	_assert(not bool(copy_fut.get("ok", true)) and bool(copy_fut.get("version_blocked", false)), "ローカルプロファイル: 未来バージョンからの複製をブロック")
	var ren_fut := DatabaseStorage.rename_game_profile_full(fake_gid, "改名テスト", "", true)
	_assert(not bool(ren_fut.get("ok", true)) and bool(ren_fut.get("version_blocked", false)), "ローカルプロファイル: 未来バージョンの名称変更(.tres再保存)をブロック")
	var fmf2 := FileAccess.open(fake_dir + "manifest.json", FileAccess.WRITE)
	fmf2.store_string(JSON.stringify({ "app_version": "Ver.0.0.1", "app_identifier_version": "0.0.0.1" }))
	fmf2.close()
	var prof_old := DatabaseStorage.check_game_profile_version_compatible(fake_gid)
	_assert(bool(prof_old.get("ok", false)), "ローカルプロファイル: 古いバージョンのゲームデータは許可")
	DirAccess.remove_absolute(fake_dir + "manifest.json")
	DirAccess.remove_absolute(fake_dir)

	# 5g. operate_save_data_entry の未来バージョンセーブ保護
	var ex_path := session.get_extra_save_path()
	var ex_backup := ""
	var ex_had_file := FileAccess.file_exists(ex_path)
	if ex_had_file:
		var rf_bk := FileAccess.open(ex_path, FileAccess.READ)
		if rf_bk != null:
			ex_backup = rf_bk.get_as_text()
			rf_bk.close()
	DirAccess.make_dir_recursive_absolute(session.get_save_dir())
	var wf_ex := FileAccess.open(ex_path, FileAccess.WRITE)
	wf_ex.store_string(JSON.stringify({ "version": 3, "is_extra_save": true, "game_version_id": 999, "game_version_display": "Ver.99.0.0", "flags": { "1": false } }))
	wf_ex.close()
	var op_fut := session.operate_save_data_entry("extra", 0, "flag", "1", true)
	_assert(not bool(op_fut.get("ok", true)) and bool(op_fut.get("version_blocked", false)), "セーブ操作: 未来バージョンのエクストラセーブ書き換えをブロック")
	if ex_had_file:
		var wf_rst := FileAccess.open(ex_path, FileAccess.WRITE)
		wf_rst.store_string(ex_backup)
		wf_rst.close()
	else:
		DirAccess.remove_absolute(ex_path)

	# 5h. GameTitleScene: 未来バージョンブロック時のボタン無効化・エラー表示・ロゴスキップ検証
	VirtualGameDataLoader.mount_external_dir(ext_fut_dir)
	var t_scene := load("res://core/scenes/title/game_title_scene.tscn") as PackedScene
	var t_inst := t_scene.instantiate()
	root.add_child(t_inst)
	await process_frame
	await process_frame
	_assert(t_inst.new_game_button.disabled and t_inst.load_game_button.disabled, "タイトル画面(未来ブロック): はじめから/つづきからボタン無効化")
	_assert(t_inst.status_label.text.find("新しいバージョン") >= 0, "タイトル画面(未来ブロック): ステータス欄に未来バージョン警告を表示")
	var tv_lbl := t_inst.find_child("GameVersionLabel", true, false) as Label
	_assert(tv_lbl != null and not tv_lbl.visible, "タイトル画面(未来ブロック): 未来DB未読込のためバージョン表示を隠す")
	t_inst.queue_free()
	await process_frame
	VirtualGameDataLoader.reset()

	# 5i. GameSystemDatabase バージョン6項目の .tres 保存・再読込往復検証
	var sys_save := GameSystemDatabase.new()
	sys_save.game_version_major = 3
	sys_save.game_version_minor = 14
	sys_save.game_version_sub = 159
	sys_save.game_version_prefix = "Rev"
	sys_save.game_version_suffix = "rc2"
	sys_save.game_version_id = 314159
	var sys_tmp_path := tmp_dir + "sys_ver_roundtrip.tres"
	var sv_err := ResourceSaver.save(sys_save, sys_tmp_path)
	var sys_reloaded := ResourceLoader.load(sys_tmp_path, "", ResourceLoader.CACHE_MODE_REPLACE) as GameSystemDatabase
	_assert(sv_err == OK and sys_reloaded != null and sys_reloaded.format_game_version_string() == "Rev.3.14.159.rc2" and sys_reloaded.game_version_id == 314159,
		"GameSystemDatabase バージョン6項目の保存・再読込往復一致")
	DirAccess.remove_absolute(sys_tmp_path)

	# 後始末
	DirAccess.remove_absolute(ext_fut_dir + "manifest.json")
	DirAccess.remove_absolute(ext_fut_dir)
	DirAccess.remove_absolute(ext_old_dir + "manifest.json")
	DirAccess.remove_absolute(ext_old_dir)
	DirAccess.remove_absolute(tmp_dir)
