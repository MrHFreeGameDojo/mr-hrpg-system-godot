extends SceneTree

const _MaterialManagerDialog := preload("res://editor/scripts/material_manager_dialog.gd")

var _passed: int = 0
var _failed: int = 0


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % msg)
	else:
		_failed += 1
		printerr("[FAIL] %s" % msg)


func _initialize() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	print("=== 素材管理機能（MaterialManagerDialog / EditorMaterialManager）回帰テスト ===")
	await _test_dialog_layout_no_vertical_shift()
	await _test_material_manager_core_operations()
	await _test_godot_auto_import_end_to_end()
	await _test_release_user_dir_effekseer_direct_load()
	print("=== 完了: PASS=%d / FAIL=%d ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _test_dialog_layout_no_vertical_shift() -> void:
	print("--- 1. effects 未存在状態から efkefc 読み込み時の縦サイズズレ検証 ---")
	# 720p 実画面相当のルートウィンドウサイズを設定
	root.size = Vector2i(1280, 720)
	await process_frame

	var dlg := _MaterialManagerDialog.new()
	root.add_child(dlg)
	await process_frame

	dlg.open_manager("effects", "")
	await process_frame
	await process_frame

	var initial_size: Vector2i = dlg.size
	_assert(initial_size.x > 0 and initial_size.y > 0, "初期ダイアログサイズが正の値 (%s)" % str(initial_size))
	_assert(dlg.get_contents_minimum_size().y <= float(initial_size.y),
		"初期状態の最小縦サイズ (%.1f) がダイアログ高さ (%d) 以下" % [dlg.get_contents_minimum_size().y, initial_size.y])

	# effects 未存在状態から .efkefc を読み込んで選択した状態をシミュレート
	dlg._current_items = [{
		"file_name": "slash_long_effect_test_001.efkefc",
		"rel_path": "effects/slash_long_effect_test_001.efkefc",
		"full_path": "user://__test_dummy_no_effects__/effects/slash_long_effect_test_001.efkefc",
		"size_bytes": 24576,
	}]
	dlg._file_list.clear()
	dlg._file_list.add_item("slash_long_effect_test_001.efkefc  (24.0 KB)")
	dlg._file_list.select(0)
	dlg._on_file_item_selected(0)
	await process_frame
	await process_frame

	var after_efk_size: Vector2i = dlg.size
	_assert(after_efk_size == initial_size,
		"efkefc 選択後もダイアログサイズがズレない (initial=%s, after=%s)" % [str(initial_size), str(after_efk_size)])
	_assert(dlg.get_contents_minimum_size().y <= float(initial_size.y),
		"efkefc 選択後の最小縦サイズ (%.1f) がダイアログ高さ (%d) 以下" % [dlg.get_contents_minimum_size().y, initial_size.y])

	# 長文の不足素材メッセージが入っても縦サイズがズレないこと
	dlg._effect_status_label.text = "関連素材が不足しているためプレビューできません: Texture/spark_01.png（Godot 未インポート。エディタを再読み込みしてください）, Texture/spark_02.png（Godot 未インポート。エディタを再読み込みしてください）, Texture/glow_03.png（Godot 未インポート。エディタを再読み込みしてください）, Material/blur_01.efkmat, Model/arc_01.efkmodel"
	await process_frame
	await process_frame

	var after_long_text_size: Vector2i = dlg.size
	_assert(after_long_text_size == initial_size,
		"長文の不足素材メッセージ表示後もダイアログ縦サイズがズレない (initial=%s, after=%s)" % [str(initial_size), str(after_long_text_size)])

	# SubViewport の更新モードと中央配置同期の検証（エフェクト表示中は有効、別カテゴリ切替時は無効化されること）
	_assert(dlg._effect_viewport.render_target_update_mode == SubViewport.UPDATE_WHEN_PARENT_VISIBLE,
		"エフェクト表示中の SubViewport が UPDATE_WHEN_PARENT_VISIBLE に設定されている (mode=%d)" % int(dlg._effect_viewport.render_target_update_mode))
	var expected_center := Vector2(dlg._effect_viewport.size) * 0.5
	_assert(dlg._effect_emitter_root.position.is_equal_approx(expected_center),
		"エフェクト再生基準位置がビューポート中央と一致 (%s == %s)" % [str(dlg._effect_emitter_root.position), str(expected_center)])

	# 確認ダイアログの折り返し設定検証
	_assert(dlg._confirm_overwrite_import_dialog.dialog_autowrap, "インポート上書き確認ダイアログに autowrap が有効")
	_assert(dlg._confirm_overwrite_export_dialog.dialog_autowrap, "エクスポート上書き確認ダイアログに autowrap が有効")
	_assert(dlg._confirm_delete_dialog.dialog_autowrap, "削除確認ダイアログに autowrap が有効")
	_assert(dlg._notice_dialog.dialog_autowrap, "通知ダイアログに autowrap が有効")

	# 他カテゴリ（音声・画像・非対応）へ切り替えてもサイズ不変
	dlg._on_category_selected("audios")
	await process_frame
	_assert(dlg.size == initial_size, "audios 切替後もダイアログサイズが維持される")
	dlg._on_category_selected("graphics")
	await process_frame
	_assert(dlg.size == initial_size, "graphics 切替後もダイアログサイズが維持される")

	dlg.hide()
	await process_frame
	_assert(dlg._image_preview_rect.texture == null, "非表示時に画像プレビューのテクスチャ参照が解放される")

	dlg.queue_free()
	await process_frame


func _test_material_manager_core_operations() -> void:
	print("--- 2. EditorMaterialManager C++ コア操作（effects 未存在からのインポート・削除・RTP保護）検証 ---")
	var test_root := "user://__test_material_manager_root__/"
	var src_dir := "user://__test_material_manager_src__/"
	_cleanup_dir_recursive(test_root)
	_cleanup_dir_recursive(src_dir)

	DirAccess.make_dir_recursive_absolute(test_root)
	DirAccess.make_dir_recursive_absolute(src_dir + "Texture/")

	# ダミーの最小限 PNG とダミー .efkefc (EFKE + EDIT チャンク) を生成
	var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	img.fill(Color(1.0, 0.5, 0.2, 1.0))
	var png_path := src_dir + "Texture/test_spark.png"
	img.save_png(png_path)

	var efk_path := src_dir + "test_slash.efkefc"
	var xml_bytes := "<EffekseerProject><ColorTexture>Texture/test_spark.png</ColorTexture></EffekseerProject>".to_utf8_buffer()
	var efk_bytes := PackedByteArray()
	efk_bytes.append_array("EFKE".to_ascii_buffer())
	efk_bytes.append_array(PackedByteArray([1, 0, 0, 0]))
	efk_bytes.append_array("EDIT".to_ascii_buffer())
	var xlen: int = xml_bytes.size()
	efk_bytes.append_array(PackedByteArray([xlen & 0xFF, (xlen >> 8) & 0xFF, (xlen >> 16) & 0xFF, (xlen >> 24) & 0xFF]))
	efk_bytes.append_array(xml_bytes)
	var wf := FileAccess.open(efk_path, FileAccess.WRITE)
	wf.store_buffer(efk_bytes)
	wf.close()

	# effects フォルダが存在しない状態を確認
	_assert(not DirAccess.dir_exists_absolute(test_root + "effects/"), "インポート前は effects フォルダが存在しない")
	var before_list := EditorMaterialManager.list_materials(test_root, "effects", "")
	_assert(before_list.is_empty(), "effects 未存在時の list_materials は空配列を返す")

	# インポート実行（effects フォルダ自動作成＋依存 Texture 自動インポート）
	var imp_res := EditorMaterialManager.import_material(efk_path, test_root, "effects", "", false)
	_assert(bool(imp_res.get("ok", false)), "effects 未存在状態から .efkefc インポート成功")
	var imported_deps: PackedStringArray = imp_res.get("imported_dependencies", PackedStringArray())
	_assert(imported_deps.has("Texture/test_spark.png"), "依存テクスチャ Texture/test_spark.png が自動インポートされた")
	_assert(FileAccess.file_exists(test_root + "effects/test_slash.efkefc"), "effects/test_slash.efkefc が作成された")
	_assert(FileAccess.file_exists(test_root + "effects/Texture/test_spark.png"), "effects/Texture/test_spark.png が作成された")

	# 上書き確認フラグ検証
	var dup_res := EditorMaterialManager.import_material(efk_path, test_root, "effects", "", false)
	_assert(bool(dup_res.get("needs_overwrite", false)), "同名ファイル再インポート時に needs_overwrite=true を返す")

	# 削除検証
	var del_res := EditorMaterialManager.delete_material(test_root + "effects/test_slash.efkefc", test_root, "effects", "")
	_assert(bool(del_res.get("ok", false)), "インポートした .efkefc の削除に成功")
	_assert(not FileAccess.file_exists(test_root + "effects/test_slash.efkefc"), "削除後にファイルが存在しない")

	# RTP 保護検証
	_assert(EditorMaterialManager.is_rtp_protected_path("res://resources/rtp/standard/effects/test.efkefc", true),
		"RTP パスが保護対象として判定される")

	_cleanup_dir_recursive(test_root)
	_cleanup_dir_recursive(src_dir)


func _test_godot_auto_import_end_to_end() -> void:
	print("--- 3. res:// 配下への .efkefc インポート→Godot自動インポート→即時ロード→削除時 .import 掃除 検証 ---")
	var res_test_root := "res://resources/__test_godot_auto_import__/"
	var src_dir := "user://__test_auto_import_src__/"
	_cleanup_dir_recursive(res_test_root)
	_cleanup_dir_recursive(src_dir)
	DirAccess.make_dir_recursive_absolute(src_dir)

	# 実在の RTP .efkefc を 1 つインポート元へコピー（依存ファイルがあれば一緒にコピー）
	var sample_efk := ""
	var rtp_eff_dir := "res://resources/rtp/standard/effects/"
	var d := DirAccess.open(rtp_eff_dir)
	if d != null:
		d.list_dir_begin()
		var f := d.get_next()
		while not f.is_empty():
			if f.to_lower().ends_with(".efkefc"):
				sample_efk = rtp_eff_dir + f
				break
			f = d.get_next()
		d.list_dir_end()
	_assert(not sample_efk.is_empty(), "テスト用サンプル .efkefc が見つかった (%s)" % sample_efk)
	if sample_efk.is_empty():
		return

	var src_efk := src_dir + "auto_import_sample.efkefc"
	var src_bytes := FileAccess.get_file_as_bytes(sample_efk)
	var wf := FileAccess.open(src_efk, FileAccess.WRITE)
	wf.store_buffer(src_bytes)
	wf.close()

	# 依存テクスチャ・マテリアル等もインポート元へコピー
	var deps := EditorMaterialManager.extract_efkefc_dependencies(sample_efk)
	for dep_rel: String in deps:
		var dep_src := rtp_eff_dir + dep_rel
		if FileAccess.file_exists(dep_src):
			var dep_dst := src_dir + dep_rel
			DirAccess.make_dir_recursive_absolute(dep_dst.get_base_dir())
			var dwf := FileAccess.open(dep_dst, FileAccess.WRITE)
			dwf.store_buffer(FileAccess.get_file_as_bytes(dep_src))
			dwf.close()

	# res:// へのインポートをシミュレート
	var imp_res := EditorMaterialManager.import_material(src_efk, res_test_root, "effects", "", true)
	_assert(bool(imp_res.get("ok", false)), "res:// テスト先への .efkefc コピー成功")
	var dst_efk := str(imp_res.get("dest_path", ""))
	_assert(not ResourceLoader.exists(dst_efk), "Godot 自動インポート前は ResourceLoader.exists() == false")

	var dlg := _MaterialManagerDialog.new()
	root.add_child(dlg)
	await process_frame
	_assert(dlg._can_run_godot_auto_import(dst_efk), "res:// パスに対して Godot 自動インポートが有効と判定される")

	var finished_state := [false, false]
	dlg.godot_auto_import_finished.connect(func(ok: bool) -> void:
		finished_state[0] = true
		finished_state[1] = ok
	)
	dlg._start_godot_auto_import({
		"imported_name": "auto_import_sample.efkefc",
		"dest_path": dst_efk,
		"target_cat": "effects",
		"target_sub": "",
		"imported_deps": imp_res.get("imported_dependencies", PackedStringArray()),
		"missing_deps": PackedStringArray(),
	})
	var timeout_ms := Time.get_ticks_msec() + 45000
	while not finished_state[0] and Time.get_ticks_msec() < timeout_ms:
		await process_frame

	_assert(finished_state[0] and finished_state[1], "バックグラウンド Godot 自動インポートが正常終了した")
	_assert(FileAccess.file_exists(dst_efk + ".import"), ".efkefc.import ファイルが自動生成された")
	_assert(ResourceLoader.exists(dst_efk), "自動インポート直後に同一プロセスで ResourceLoader.exists() == true")

	var loaded := EffectAnimationHelper.load_effekseer_effect(dst_efk)
	_assert(loaded != null and loaded.is_class("EffekseerEffect"),
		"自動インポート直後に EffectAnimationHelper.load_effekseer_effect() で EffekseerEffect をロードできた")

	# 削除時に .import サイドカーも掃除されること
	var del_res := EditorMaterialManager.delete_material(dst_efk, res_test_root, "effects", "")
	_assert(bool(del_res.get("ok", false)), "res:// 配下の .efkefc 削除成功")
	_assert(not FileAccess.file_exists(dst_efk + ".import"), "削除時に .efkefc.import サイドカーも併せて削除された")

	dlg.queue_free()
	await process_frame
	_cleanup_dir_recursive(res_test_root)
	_cleanup_dir_recursive(src_dir)


func _test_release_user_dir_effekseer_direct_load() -> void:
	print("--- 4. リリース版想定 (user://) での .efkefc 直接ロード（.import なし）検証 ---")
	var user_test_root := "user://__test_release_user_project__/"
	var src_dir := "user://__test_release_src__/"
	_cleanup_dir_recursive(user_test_root)
	_cleanup_dir_recursive(src_dir)
	DirAccess.make_dir_recursive_absolute(src_dir)

	var rtp_eff_dir := "res://resources/rtp/standard/effects/"
	var sample_efk := rtp_eff_dir + "Attack_Blow_001.efkefc"
	var src_efk := src_dir + "release_sample.efkefc"
	var wf := FileAccess.open(src_efk, FileAccess.WRITE)
	wf.store_buffer(FileAccess.get_file_as_bytes(sample_efk))
	wf.close()

	var deps := EditorMaterialManager.extract_efkefc_dependencies(sample_efk)
	for dep_rel: String in deps:
		var dep_src := rtp_eff_dir + dep_rel
		if FileAccess.file_exists(dep_src):
			var dep_dst := src_dir + dep_rel
			DirAccess.make_dir_recursive_absolute(dep_dst.get_base_dir())
			var dwf := FileAccess.open(dep_dst, FileAccess.WRITE)
			dwf.store_buffer(FileAccess.get_file_as_bytes(dep_src))
			dwf.close()

	var imp_res := EditorMaterialManager.import_material(src_efk, user_test_root, "effects", "", true)
	_assert(bool(imp_res.get("ok", false)), "user:// プロジェクトフォルダへの .efkefc インポート成功")
	var dst_efk := str(imp_res.get("dest_path", ""))
	_assert(dst_efk.begins_with("user://"), "保存先パスが user:// 配下 (%s)" % dst_efk)

	var dlg := _MaterialManagerDialog.new()
	root.add_child(dlg)
	await process_frame
	_assert(not dlg._can_run_godot_auto_import(dst_efk), "user:// パスでは外部 Godot --import を不要と判定する")
	_assert(dlg._find_missing_effect_dependencies(dst_efk).is_empty(), "user:// 配下の依存素材が不足なしと判定される")

	EffectAnimationHelper.clear_cache()
	var loaded := EffectAnimationHelper.load_effekseer_effect(dst_efk)
	_assert(loaded != null and loaded.is_class("EffekseerEffect"),
		"リリース版 (user://) で .import なしでも EffekseerEffect を直接ロードできた")
	if loaded != null:
		_assert(loaded.resource_path == dst_efk, "EffekseerEffect の resource_path が設定されている (%s)" % loaded.resource_path)
		var db: PackedByteArray = loaded.get("data_bytes")
		var sr: Dictionary = loaded.get("subresources")
		_assert(db.size() > 0 and db.slice(0, 4).get_string_from_ascii() == "SKFE",
			"ロードされた EffekseerEffect に有効な SKFE バイナリ (%d bytes) が格納されている" % db.size())
		_assert(sr.size() == deps.size() and sr.size() > 0,
			"全依存テクスチャ (%d/%d) が subresources にロードされている" % [sr.size(), deps.size()])
		var all_valid := true
		for k in sr.keys():
			if sr[k] == null or not (sr[k] is Texture2D) or not ResourceLoader.has_cached(dst_efk.get_base_dir().path_join(str(k))):
				all_valid = false
		_assert(all_valid, "subresources の各テクスチャが有効な Texture2D かつ ResourceCache 登録済みである")

	dlg.queue_free()
	await process_frame
	_cleanup_dir_recursive(user_test_root)
	_cleanup_dir_recursive(src_dir)


func _cleanup_dir_recursive(dir_path: String) -> void:
	if not DirAccess.dir_exists_absolute(dir_path):
		return
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var fname := dir.get_next()
	while not fname.is_empty():
		if fname != "." and fname != "..":
			var full := dir_path.path_join(fname)
			if dir.current_is_dir():
				_cleanup_dir_recursive(full + "/")
			else:
				DirAccess.remove_absolute(full)
		fname = dir.get_next()
	dir.list_dir_end()
	DirAccess.remove_absolute(dir_path)
