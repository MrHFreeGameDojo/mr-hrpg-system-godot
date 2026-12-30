extends SceneTree

func _init() -> void:
	var failed := 0
	var session := MapRuntimeSession.new()
	session.initialize_from_databases(false)

	# 1. オートセーブ用スロットパスが通常スロットと独立していること
	var auto_path := session.get_save_slot_path(MapRuntimeSession.AUTO_SAVE_SLOT_ID)
	var slot1_path := session.get_save_slot_path(1)
	if auto_path == slot1_path or not auto_path.ends_with(MapRuntimeSession.AUTO_SAVE_FILE_NAME):
		printerr("[FAIL] autosave path isolation failed: ", auto_path, " vs ", slot1_path)
		failed += 1

	# 2. オートセーブ未作成時のロードが安全に失敗すること
	if FileAccess.file_exists(auto_path):
		DirAccess.remove_absolute(auto_path)
	var missing_auto_load := session.load_from_slot(MapRuntimeSession.AUTO_SAVE_SLOT_ID)
	if bool(missing_auto_load.get("ok", true)):
		printerr("[FAIL] loading missing autosave should fail safely")
		failed += 1

	# 3. セーブデータ保存・読み込み（オートセーブ）が既存関数で動くこと
	session.set_flag("1", true)
	session.set_int_var("1", 42)
	var save_res := session.save_to_slot(MapRuntimeSession.AUTO_SAVE_SLOT_ID, {
		"map_id": "test_map",
		"map_name": "テストマップ",
		"player_x": 3,
		"player_y": 5,
		"player_dir": 0,
		"player_charachip": "",
	})
	if not bool(save_res.get("ok", false)) or not session.has_auto_save():
		printerr("[FAIL] autosave write failed: ", save_res)
		failed += 1

	# 4. セーブデータ操作：通常スロット未セーブ／範囲外／オートセーブ対象外は安全にスルー
	var slot999_res := session.operate_save_data_entry("slot", 999, "flag", "1", true)
	if bool(slot999_res.get("ok", true)) or not bool(slot999_res.get("skipped", false)):
		printerr("[FAIL] out-of-range slot should be skipped: ", slot999_res)
		failed += 1
	var auto_op_res := session.operate_save_data_entry("slot", MapRuntimeSession.AUTO_SAVE_SLOT_ID, "flag", "1", true)
	if bool(auto_op_res.get("ok", true)) or not bool(auto_op_res.get("skipped", false)):
		printerr("[FAIL] autosave slot should be excluded from operate_save_data_entry: ", auto_op_res)
		failed += 1

	# 5. セーブデータ操作：ExtraSave 新規作成・4種書き込み・メモリ非破壊
	var extra_path := session.get_extra_save_path()
	if FileAccess.file_exists(extra_path):
		DirAccess.remove_absolute(extra_path)
	session.set_flag("99", false)
	session.set_int_var("99", 1)
	session.set_float_var("99", 1.25)
	session.set_string_var("99", "mem")

	var ex_f := session.operate_save_data_entry("extra", 1, "flag", "99", true)
	var ex_i := session.operate_save_data_entry("extra", 1, "int_var", "99", 777)
	var ex_fl := session.operate_save_data_entry("extra", 1, "float_var", "99", 3.1415)
	var ex_s := session.operate_save_data_entry("extra", 1, "string_var", "99", "cleared")
	if not (bool(ex_f.get("ok", false)) and bool(ex_i.get("ok", false)) and bool(ex_fl.get("ok", false)) and bool(ex_s.get("ok", false))):
		printerr("[FAIL] ExtraSave operations failed")
		failed += 1
	if not extra_path.ends_with("system_save.json"):
		printerr("[FAIL] system_save.json filename mismatch: ", extra_path)
		failed += 1

	# メモリ上の値は破壊されていないこと
	if session.get_flag("99") != false or session.get_int_var("99") != 1 or not is_equal_approx(session.get_float_var("99"), 1.25) or session.get_string_var("99") != "mem":
		printerr("[FAIL] in-memory vars/flags were mutated by operate_save_data_entry")
		failed += 1

	# ExtraSave の内容確認
	var rf := FileAccess.open(extra_path, FileAccess.READ)
	var parsed: Dictionary = JSON.parse_string(rf.get_as_text()) if rf != null else {}
	if rf != null:
		rf.close()
	if bool(parsed.get("flags", {}).get("99", false)) != true or int(parsed.get("int_vars", {}).get("99", 0)) != 777 or not is_equal_approx(float(parsed.get("float_vars", {}).get("99", 0.0)), 3.1415) or str(parsed.get("string_vars", {}).get("99", "")) != "cleared":
		printerr("[FAIL] ExtraSave content mismatch: ", parsed)
		failed += 1

	# 6. 破損JSONの system_save.json が安全にスルーされること
	var bad_wf := FileAccess.open(extra_path, FileAccess.WRITE)
	if bad_wf != null:
		bad_wf.store_string("{ broken json !!!")
		bad_wf.close()
	var bad_res := session.operate_save_data_entry("extra", 1, "flag", "1", true)
	if bool(bad_res.get("ok", true)) or not bool(bad_res.get("skipped", false)):
		printerr("[FAIL] corrupted system_save.json should be skipped safely: ", bad_res)
		failed += 1

	# 7. 通常スロット既存データの部分更新（他フィールド・メモリを破壊しない）
	var slot1_backup_existed := FileAccess.file_exists(slot1_path)
	var slot1_backup_text := ""
	if slot1_backup_existed:
		var brf := FileAccess.open(slot1_path, FileAccess.READ)
		if brf != null:
			slot1_backup_text = brf.get_as_text()
			brf.close()
	var slot1_write := session.save_to_slot(1, { "map_id": "m1", "map_name": "M1", "player_x": 1, "player_y": 2, "player_dir": 0, "player_charachip": "" })
	if bool(slot1_write.get("ok", false)):
		session.set_int_var("55", 10)
		var s1_op := session.operate_save_data_entry("slot", 1, "int_var", "55", 999)
		if not bool(s1_op.get("ok", false)) or session.get_int_var("55") != 10:
			printerr("[FAIL] normal slot partial update failed or mutated memory")
			failed += 1
		var s1_summary := session.get_slot_summary(1)
		if str(s1_summary.get("map_id", "")) != "m1" or int(s1_summary.get("int_vars", {}).get("55", 0)) != 999:
			printerr("[FAIL] normal slot partial update lost data or didn't write value")
			failed += 1
	if slot1_backup_existed:
		var rwf := FileAccess.open(slot1_path, FileAccess.WRITE)
		if rwf != null:
			rwf.store_string(slot1_backup_text)
			rwf.close()
	elif FileAccess.file_exists(slot1_path):
		DirAccess.remove_absolute(slot1_path)

	# 8. コマンド生成・要約フォーマット確認
	var cmd_auto := MapEventCommand.create_default(MapEventCommand.TYPE_AUTO_SAVE)
	var cmd_op := MapEventCommand.create_default(MapEventCommand.TYPE_OPERATE_SAVE_DATA)
	if MapEventCommand.format_summary(cmd_auto).is_empty() or MapEventCommand.format_summary(cmd_op).is_empty():
		printerr("[FAIL] format_summary returned empty for new commands")
		failed += 1

	# 9. クリーンアップ（テストで作成したファイルのみ削除）
	if FileAccess.file_exists(auto_path):
		DirAccess.remove_absolute(auto_path)
	if FileAccess.file_exists(extra_path):
		DirAccess.remove_absolute(extra_path)

	if failed > 0:
		printerr("FAILED: %d checks" % failed)
		quit(1)
	else:
		print("[PASS] All autosave & save_data_operation checks passed.")
		quit(0)
