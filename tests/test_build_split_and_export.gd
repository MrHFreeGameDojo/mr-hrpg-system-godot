extends SceneTree

## ビルド構成の分離（エディター版 / プレイヤー専用ランタイム版）、
## C++ パッケージ化・禁則スキャン、ゲーム出力機能（Windows .zip / Android .apk）、
## タイトル画面クレジット、プレイヤー版デバッグUI非表示化の総合検証テスト。

var _pass_count: int = 0
var _fail_count: int = 0


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_pass_count += 1
	else:
		_fail_count += 1
		printerr("[FAIL] ", msg)


func _assert_eq(actual: Variant, expected: Variant, msg: String) -> void:
	if actual == expected:
		_pass_count += 1
	else:
		_fail_count += 1
		printerr("[FAIL] %s (expected=%s, actual=%s)" % [msg, str(expected), str(actual)])


func _initialize() -> void:
	call_deferred("_run_all_tests")


func _run_all_tests() -> void:
	print("=== test_build_split_and_export START ===")

	_test_cpp_build_variant_and_package_archive()
	_test_config_and_export_presets()
	_test_virtual_game_data_loader_and_migration()
	_test_game_exporter_windows_and_android()
	await _test_title_scenes_and_credits()
	await _test_player_build_debug_ui_hiding()

	# テスト終了前に状態を必ずクリーンに戻す
	BuildMode.clear_test_override()
	VirtualGameDataLoader.reset()

	print("=== test_build_split_and_export END: PASS=%d / FAIL=%d ===" % [_pass_count, _fail_count])
	quit(0 if _fail_count == 0 else 1)


func _test_cpp_build_variant_and_package_archive() -> void:
	print("--- 1. C++ GDExtension ビルド種別・暗号化パッケージ・禁則スキャン検証 ---")
	_assert(ClassDB.class_exists(&"GamePackageArchive"), "GamePackageArchive クラスが登録されている")
	_assert(ClassDB.class_exists(&"EditorPackageBuilder"), "エディタービルドで EditorPackageBuilder が登録されている")
	_assert(GamePackageArchive.is_editor_build(), "エディターDLLでは GamePackageArchive.is_editor_build() == true")
	_assert_eq(GamePackageArchive.get_build_variant(), "editor", "GamePackageArchive.get_build_variant() == 'editor'")

	var tmp_dir := "user://test_build_split_tmp/"
	DirAccess.make_dir_recursive_absolute(tmp_dir)
	var pak_path := tmp_dir + "sample.hrpgpak"

	var builder := EditorPackageBuilder.new()
	var sample_text := "日本語テキスト検証: 勇者アレックス Lv.10"
	var sample_manifest := JSON.stringify({ "game_id": "testgame", "game_name": "テストRPG" })
	var sample_bin := PackedByteArray([0, 1, 2, 127, 128, 254, 255])

	_assert(builder.add_file_bytes("data/hello.txt", sample_text.to_utf8_buffer()), "テキストファイル追加成功")
	_assert(builder.add_file_bytes("manifest.json", sample_manifest.to_utf8_buffer()), "manifest.json 追加成功")
	_assert(builder.add_file_bytes("graphics/raw.bin", sample_bin), "バイナリファイル追加成功")
	_assert_eq(builder.get_entry_count(), 3, "登録エントリ数が 3")

	var build_res := builder.build_package(pak_path, "secret_pass_01")
	_assert(bool(build_res.get("ok", false)), "暗号化パッケージ生成成功")
	_assert(FileAccess.file_exists(pak_path), "パッケージファイルがディスクに出力されている")

	# 平文がそのまま含まれていないことを確認（暗号化確認）
	var raw_bytes := FileAccess.get_file_as_bytes(pak_path)
	_assert(raw_bytes.size() > 44, "パッケージサイズがヘッダより大きい")
	_assert(not raw_bytes.get_string_from_ascii().contains("hello.txt"), "ファイル名インデックスが暗号化されている")

	# 誤ったパスフレーズでは復号失敗（または整合性NG）
	var wrong_arch := GamePackageArchive.new()
	var wrong_opened := wrong_arch.open_package(pak_path, "wrong_pass")
	if wrong_opened:
		_assert(wrong_arch.read_text_file("data/hello.txt") != sample_text, "誤パスフレーズで平文復元されない")
	else:
		_assert(true, "誤パスフレーズでオープン拒否")

	# 正しいパスフレーズで完全復号
	var arch := GamePackageArchive.new()
	_assert(arch.open_package(pak_path, "secret_pass_01"), "正パスフレーズでパッケージオープン成功")
	_assert(arch.has_file("data/hello.txt"), "仮想パス data/hello.txt が存在する")
	_assert_eq(arch.read_text_file("data/hello.txt"), sample_text, "UTF-8 テキストが完全一致で復号される")
	_assert_eq(arch.read_file("graphics/raw.bin"), sample_bin, "バイナリデータが完全一致で復号される")
	var mf := arch.get_manifest()
	_assert_eq(str(mf.get("game_name", "")), "テストRPG", "manifest.json が正しく取得できる")
	arch.close_package()

	# C++ 商用禁則素材スキャン検証
	var scan_dir := tmp_dir + "scan_target/"
	DirAccess.make_dir_recursive_absolute(scan_dir)
	var write_res := EditorPackageBuilder.write_text_file(scan_dir + "dummy.tres", "path = \"res://resources/rtp/notprodact/graphics/test.png\"\n")
	_assert(bool(write_res.get("ok", false)), "EditorPackageBuilder.write_text_file が成功する")
	var matches := EditorPackageBuilder.scan_forbidden_references(PackedStringArray([scan_dir]), "rtp/notprodact", false)
	_assert_eq(matches.size(), 1, "C++ 商用禁則素材スキャンが 1 件検出する")

	# ランタイムDLLバイナリも bin/ に生成済みであることを確認
	_assert(FileAccess.file_exists("res://bin/libmrhrpg_editor.windows.template_debug.x86_64.dll"), "エディター版 Windows DLL が bin/ に存在する")
	_assert(FileAccess.file_exists("res://bin/libmrhrpg_runtime.windows.template_debug.x86_64.dll"), "プレイヤー版 Windows DLL が bin/ に存在する")

	_remove_dir_recursive(tmp_dir)


func _test_config_and_export_presets() -> void:
	print("--- 2. project.godot / .gdextension / export_presets.cfg / 分岐判定検証 ---")
	BuildMode.clear_test_override()
	_assert(not BuildMode.is_player_runtime_build(), "エディター環境では is_player_runtime_build() == false")
	_assert_eq(BuildMode.get_entry_scene_path(), BuildMode.EDITOR_TITLE_SCENE_PATH, "エディター環境でのエントリー先はエディタータイトル")

	BuildMode.set_player_runtime_override_for_test(true)
	_assert(BuildMode.is_player_runtime_build(), "プレイヤー版オーバーライド時は is_player_runtime_build() == true")
	_assert_eq(BuildMode.get_entry_scene_path(), BuildMode.GAME_TITLE_SCENE_PATH, "プレイヤー版でのエントリー先はゲームタイトル")
	BuildMode.clear_test_override()

	var gdext_text := FileAccess.get_file_as_string("res://bin/battle_core.gdextension")
	_assert(gdext_text.contains("libmrhrpg_editor.windows.template_debug.x86_64.dll"), ".gdextension に editor DLL 定義がある")
	_assert(gdext_text.contains("windows.debug.x86_64.player_build"), ".gdextension に player_build 分岐定義がある")
	_assert(gdext_text.contains("libmrhrpg_runtime.windows.template_debug.x86_64.dll"), ".gdextension に runtime DLL 定義がある")
	_assert(gdext_text.contains("android.release.arm64.player_build"), ".gdextension に Android player_build 分岐定義がある")

	var presets_text := FileAccess.get_file_as_string("res://export_presets.cfg")
	_assert(presets_text.contains("name=\"Editor - Windows Desktop\""), "Editor Windows プリセットが存在する")
	_assert(presets_text.contains("name=\"Editor - Android\""), "Editor Android プリセットが存在する")
	_assert(presets_text.contains("name=\"Player - Windows Desktop\""), "Player Windows プリセットが存在する")
	_assert(presets_text.contains("name=\"Player - Android\""), "Player Android プリセットが存在する")
	_assert(presets_text.contains("custom_features=\"player_build\""), "Player プリセットに custom_features=player_build が設定されている")
	_assert(presets_text.contains("export_path=\"resources/editor/output/Game.exe\""), "Player Windows 出力先が resources/editor/output/Game.exe")
	_assert(presets_text.contains("export_path=\"resources/editor/output/Game.apk\""), "Player Android 出力先が resources/editor/output/Game.apk")
	_assert(presets_text.contains("editor/*, resources/editor/*"), "Player プリセットが editor/* と resources/editor/* を除外している")
	_assert(presets_text.contains("package/unique_name=\"com.mrhfreegame.mrhrpgsystem.editor\""), "Editor Android のパッケージIDが com.mrhfreegame.mrhrpgsystem.editor に設定されている")
	_assert(presets_text.contains("package/name=\"MrHRPGSystem\""), "Editor Android のアプリ名が MrHRPGSystem に設定されている")
	var player_and_idx := presets_text.find("[preset.3.options]")
	_assert(player_and_idx >= 0 and presets_text.substr(player_and_idx).contains("package/signed=false"), "Player Android ベースAPKは未署名出力 (package/signed=false) になっている")


func _test_virtual_game_data_loader_and_migration() -> void:
	print("--- 3. VirtualGameDataLoader & 旧 .tres パスマイグレーション検証 ---")
	var legacy_tres := "[ext_resource type=\"Script\" path=\"res://scripts/map/map_data.gd\" id=\"1\"]\n[ext_resource type=\"Script\" path=\"res://scripts/map/staff_roll_database.gd\" id=\"2\"]\n"
	var migrated := VirtualGameDataLoader.migrate_legacy_tres_script_paths(legacy_tres)
	_assert(migrated.contains("res://core/scripts/map/map_data.gd"), "旧 map_data.gd パスが core/scripts/map へ変換される")
	_assert(migrated.contains("res://core/scripts/map/staff_roll_database.gd"), "旧 staff_roll_database.gd パスが core/scripts/map へ変換される")
	_assert(not migrated.contains("res://scripts/map/"), "旧パスが残存していない")

	# 暗号化パッケージからの GameSystemDatabase 透過読み込み検証
	var tmp_dir := "user://test_vloader_tmp/"
	DirAccess.make_dir_recursive_absolute(tmp_dir)
	var pak_path := tmp_dir + "game_data.hrpgpak"

	var custom_sys := GameSystemDatabase.new()
	custom_sys.game_name = "仮想ローダー検証ゲーム"
	var tmp_sys_tres := tmp_dir + "game_system_database.tres"
	ResourceSaver.save(custom_sys, tmp_sys_tres)

	var builder := EditorPackageBuilder.new()
	builder.add_file_from_disk("data/database/game_system_database.tres", tmp_sys_tres)
	var bres := builder.build_package(pak_path)
	_assert(bool(bres.get("ok", false)), "仮想ローダー検証用パッケージ作成成功")

	_assert(VirtualGameDataLoader.mount_encrypted_package(pak_path), "VirtualGameDataLoader 暗号化マウント成功")
	var loaded_sys := DatabaseStorage.load_database(DatabaseStorage.SYSTEM_DB_FILE) as GameSystemDatabase
	_assert(loaded_sys != null, "DatabaseStorage が暗号化パッケージから GameSystemDatabase をロードできる")
	if loaded_sys != null:
		_assert_eq(loaded_sys.game_name, "仮想ローダー検証ゲーム", "ロードされた game_name が暗号化パッケージの値と一致")

	VirtualGameDataLoader.reset()
	_remove_dir_recursive(tmp_dir)


func _test_game_exporter_windows_and_android() -> void:
	print("--- 4. GameExporter (Windows .zip / Android .apk 出力) 検証 ---")
	var expected_dl := OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)
	if expected_dl.is_empty():
		expected_dl = OS.get_user_data_dir()
	_assert_eq(GameExporter.get_output_dir(false), expected_dl.path_join("MrHRPGSOutput"), "出力先が Download/MrHRPGSOutput である")

	var tmp_root := "user://test_exporter_tmp/"
	var fake_rt_dir := tmp_root + "runtime_base/"
	var fake_out_dir := tmp_root + "out/"
	DirAccess.make_dir_recursive_absolute(fake_rt_dir)
	DirAccess.make_dir_recursive_absolute(fake_out_dir)

	# ダミー Windows ランタイム (Game.exe + Game.pck)
	var f_exe := FileAccess.open(fake_rt_dir + "Game.exe", FileAccess.WRITE)
	f_exe.store_string("MZ_DUMMY_EXE")
	f_exe.close()
	var f_pck := FileAccess.open(fake_rt_dir + "Game.pck", FileAccess.WRITE)
	f_pck.store_string("GDPC_DUMMY_PCK")
	f_pck.close()

	# ダミー Android ベース APK (ZIP形式 + 旧署名ファイル)
	var base_apk_packer := ZIPPacker.new()
	_assert_eq(base_apk_packer.open(fake_rt_dir + "Game.apk"), OK, "ダミーベース APK 生成オープン")
	base_apk_packer.start_file("AndroidManifest.xml")
	base_apk_packer.write_file("DUMMY_MANIFEST".to_utf8_buffer())
	base_apk_packer.close_file()
	base_apk_packer.start_file("META-INF/CERT.SF")
	base_apk_packer.write_file("OLD_SIGNATURE".to_utf8_buffer())
	base_apk_packer.close_file()
	base_apk_packer.close()

	# (A) Windows 非暗号化 .zip
	var win_plain := GameExporter.export_windows_zip(false, "", fake_out_dir, fake_rt_dir)
	_assert(bool(win_plain.get("ok", false)), "Windows 非暗号化 ZIP 出力成功")
	var zr1 := ZIPReader.new()
	_assert_eq(zr1.open(str(win_plain.get("path", ""))), OK, "出力 Windows 非暗号化 ZIP を開ける")
	_assert(zr1.file_exists("Game.exe"), "Windows ZIP に Game.exe が含まれる")
	_assert(zr1.file_exists("Game.pck"), "Windows ZIP に Game.pck が含まれる")
	_assert(zr1.file_exists("data/database/game_system_database.tres"), "Windows 非暗号化 ZIP に DB ファイルが含まれる")
	_assert(zr1.file_exists("manifest.json"), "Windows 非暗号化 ZIP に manifest.json が含まれる")
	_assert(not zr1.file_exists("Game.apk"), "Windows ZIP に Android APK が混入していない")
	zr1.close()

	# (B) Windows 暗号化 .zip
	var win_enc := GameExporter.export_windows_zip(true, "", fake_out_dir, fake_rt_dir)
	_assert(bool(win_enc.get("ok", false)), "Windows 暗号化 ZIP 出力成功")
	var zr2 := ZIPReader.new()
	_assert_eq(zr2.open(str(win_enc.get("path", ""))), OK, "出力 Windows 暗号化 ZIP を開ける")
	_assert(zr2.file_exists("Game.exe"), "Windows 暗号化 ZIP に Game.exe が含まれる")
	_assert(zr2.file_exists("game_data.hrpgpak"), "Windows 暗号化 ZIP に game_data.hrpgpak が含まれる")
	_assert(not zr2.file_exists("data/database/game_system_database.tres"), "暗号化時は平文 DB が直接同梱されない")
	var pak_bytes := zr2.read_file("game_data.hrpgpak")
	zr2.close()
	var arch_win := GamePackageArchive.new()
	_assert(arch_win.open_package_from_buffer(pak_bytes), "Windows 暗号化 ZIP 内の game_data.hrpgpak を復号オープンできる")
	_assert(arch_win.has_file("data/database/game_system_database.tres"), "復号パッケージ内に DB が存在する")
	arch_win.close_package()

	# (C) Android 非暗号化 .apk
	var and_plain := GameExporter.export_android_apk(false, "", fake_out_dir, fake_rt_dir)
	_assert(bool(and_plain.get("ok", false)), "Android 非暗号化 APK 出力成功")
	var zr3 := ZIPReader.new()
	_assert_eq(zr3.open(str(and_plain.get("path", ""))), OK, "出力 Android 非暗号化 APK を開ける")
	_assert(zr3.file_exists("AndroidManifest.xml"), "APK に元の AndroidManifest.xml が維持されている")
	_assert(not zr3.file_exists("META-INF/CERT.SF"), "APK から古い署名ファイルが除去されている")
	_assert(zr3.file_exists("assets/game_data/data/database/game_system_database.tres"), "APK の assets/game_data/ に DB が組み込まれている")
	zr3.close()

	# (D) Android 暗号化 .apk
	var and_enc := GameExporter.export_android_apk(true, "", fake_out_dir, fake_rt_dir)
	_assert(bool(and_enc.get("ok", false)), "Android 暗号化 APK 出力成功")
	var zr4 := ZIPReader.new()
	_assert_eq(zr4.open(str(and_enc.get("path", ""))), OK, "出力 Android 暗号化 APK を開ける")
	_assert(zr4.file_exists("assets/game_data/game_data.hrpgpak"), "APK に暗号化パッケージが組み込まれている")
	var apk_pak_bytes := zr4.read_file("assets/game_data/game_data.hrpgpak")
	zr4.close()
	var arch_and := GamePackageArchive.new()
	_assert(arch_and.open_package_from_buffer(apk_pak_bytes), "APK 内暗号化パッケージを復号オープンできる")
	_assert(arch_and.has_file("manifest.json"), "APK 復号パッケージ内に manifest.json がある")
	arch_and.close_package()

	# (E) 制作者キーストア (.hrpgks) 作成・検証 & 実ベース APK 書き換え + v2 署名検証
	_assert(ClassDB.class_exists(&"EditorAndroidApkTools"), "EditorAndroidApkTools クラスが登録されている")
	_assert(EditorAndroidApkTools.is_valid_package_id("com.creator.mygame"), "有効なパッケージURL判定")
	_assert(not EditorAndroidApkTools.is_valid_package_id("invalidpkg"), "ドット無しパッケージURL拒否")
	_assert(not EditorAndroidApkTools.is_valid_package_id("com.123bad.game"), "数字始まりセグメント拒否")

	var ks_path := tmp_root + "creator_test.hrpgks"
	var ks_res := GameExporter.create_creator_keystore(ks_path, "com.creator.testrpg", "制作者テストRPG", "creator_alias", "pass12345")
	_assert(bool(ks_res.get("ok", false)), "制作者キーストア (.hrpgks) 新規作成成功")
	_assert(FileAccess.file_exists(ks_path), "制作者キーストアファイルが保存されている")

	var ks_bad := GameExporter.inspect_creator_keystore(ks_path, "wrongpass")
	_assert(not bool(ks_bad.get("ok", false)), "誤パスワードでキーストア復号が拒否される")
	var ks_ok := GameExporter.inspect_creator_keystore(ks_path, "pass12345")
	_assert(bool(ks_ok.get("ok", false)), "正パスワードでキーストア検証成功")
	_assert_eq(str(ks_ok.get("alias", "")), "creator_alias", "キーストア内のエイリアスが一致する")
	_assert_eq(str(ks_ok.get("package_id", "")), "com.creator.testrpg", "キーストア内のパッケージURLが一致する")

	if FileAccess.file_exists("res://resources/editor/output/Game.apk"):
		var real_opts := {
			"package_id": "com.creator.testrpg",
			"app_name": "制作者テストRPG",
			"sign_mode": "native_hrpgks",
			"keystore_path": ks_path,
			"alias": "creator_alias",
			"keystore_password": "pass12345",
		}
		var real_apk_res := GameExporter.export_android_apk(true, "", fake_out_dir, "", "", real_opts)
		_assert(bool(real_apk_res.get("ok", false)), "実ベース APK からの制作者署名済み APK 出力成功")
		_assert(bool(real_apk_res.get("signed", false)), "APK Signature Scheme v2 で署名済みになっている")
		var real_apk_path := str(real_apk_res.get("path", ""))
		_assert(FileAccess.file_exists(real_apk_path), "生成された実 APK が存在する")

	var migrated_sys_bytes := GameExporter._read_file_bytes_with_tres_migration("res://resources/defaultgame/data/database/game_system_database.tres")
	_assert(not migrated_sys_bytes.is_empty() and migrated_sys_bytes.get_string_from_utf8().contains("GameSystemDatabase"), "GameExporter が標準DB(.tres)のバイト列を正常に取得できる")

	_remove_dir_recursive(tmp_root)


func _test_title_scenes_and_credits() -> void:
	print("--- 5. エディター側 / ゲーム側タイトル画面メニュー・クレジット検証 ---")
	BuildMode.clear_test_override()

	# エディター側タイトル画面
	var ed_packed := load("res://editor/scenes/title_scene.tscn") as PackedScene
	_assert(ed_packed != null, "エディタータイトルシーンが読み込める")
	var ed_scene := ed_packed.instantiate()
	root.add_child(ed_scene)
	await process_frame

	var ed_vbox: Node = ed_scene.get_node_or_null("CenterContainer/PanelContainer/VBoxContainer")
	_assert(ed_vbox != null, "エディタータイトル VBox が存在する")
	var export_btn := ed_vbox.get_node_or_null("GameExportButton") as Button
	var ed_credits_btn := ed_vbox.get_node_or_null("CreditsButton") as Button
	_assert(export_btn != null and export_btn.text == "ゲーム出力", "エディタータイトルに「ゲーム出力」ボタンがある")
	_assert(ed_credits_btn != null and ed_credits_btn.text == "クレジット", "エディタータイトルに既存「クレジット」ボタンが維持されている")

	# ゲーム出力ダイアログのレイアウトサイズ・Android制作者設定UI・「商用禁則素材」文言を検証
	var export_dlg := ed_scene.get("_game_export_dialog") as GameExportDialog
	_assert(export_dlg != null, "エディタータイトルに GameExportDialog が存在する")
	if export_dlg != null:
		export_dlg.open_dialog()
		await process_frame
		_assert(export_dlg.size.y <= 620, "ゲーム出力ダイアログが縦に過剰に伸びていない (height=%d)" % export_dlg.size.y)
		var forbidden_lbl: Label = export_dlg.get("_forbidden_status_label")
		_assert(forbidden_lbl != null and forbidden_lbl.text.contains("商用禁則素材"), "ゲーム出力ダイアログの状態表示が「商用禁則素材」表記である")
		var rescan_btn := export_dlg.find_child("RescanForbiddenButton", true, false) as Button
		_assert(rescan_btn != null and rescan_btn.text == "商用禁則素材を再チェック", "再チェックボタンが「商用禁則素材を再チェック」である")
		_assert(export_dlg.find_child("PackageIdEdit", true, false) is LineEdit, "ゲーム出力ダイアログにパッケージURL入力欄がある")
		_assert(export_dlg.find_child("AppNameEdit", true, false) is LineEdit, "ゲーム出力ダイアログにアプリ名入力欄がある")
		_assert(export_dlg.find_child("SignModeOption", true, false) is OptionButton, "ゲーム出力ダイアログに署名方式選択欄がある")
		_assert(export_dlg.find_child("KeystorePathEdit", true, false) is LineEdit, "ゲーム出力ダイアログにキーストア入力欄がある")
		_assert(export_dlg.find_child("AliasEdit", true, false) is LineEdit, "ゲーム出力ダイアログにエイリアス入力欄がある")
		_assert(export_dlg.find_child("PasswordEdit", true, false) is LineEdit, "ゲーム出力ダイアログにパスワード入力欄がある")
		_assert(export_dlg.find_child("CreateKeystoreButton", true, false) is Button, "ゲーム出力ダイアログにキーストア新規作成ボタンがある")
		export_dlg.hide()

	var ed_credits_text: String = ed_scene.call("build_editor_credits_text")
	var ed_sections := [
		"license_MrH/MrHRPGSystem_License.txt",
		"license_MrH/MrHRPGSystem_Credit.txt",
		"license_MrH/Effekseer_LICENSE.txt",
		"license_MrH/Mplus_OFL.txt",
		"license/MIT_License.txt",
		"license/COPYRIGHT.txt",
	]
	var ed_prev_pos := -1
	for sec_name: String in ed_sections:
		var pos := ed_credits_text.find(sec_name)
		_assert(pos > ed_prev_pos, "エディター側クレジットに指定順で含まれる: %s" % sec_name)
		ed_prev_pos = pos

	ed_scene.call("_on_credits_pressed")
	await process_frame
	var ed_credits_view := ed_scene.get("_credits_text_view") as RichTextLabel
	_assert(ed_credits_view != null and ed_credits_view.text == ed_credits_text, "エディタータイトルでクレジットを開くと同じ6ファイル順テキストが表示される")
	var ed_credits_dlg := ed_scene.get("_credits_dialog") as AcceptDialog
	if ed_credits_dlg != null:
		ed_credits_dlg.hide()

	ed_scene.queue_free()
	await process_frame

	# ゲーム側タイトル画面
	var gm_packed := load("res://core/scenes/title/game_title_scene.tscn") as PackedScene
	_assert(gm_packed != null, "ゲーム側タイトルシーンが読み込める")
	var gm_scene := gm_packed.instantiate()
	root.add_child(gm_scene)
	await process_frame

	var gm_vbox: Node = gm_scene.get_node_or_null("CenterContainer/PanelContainer/Margin/VBoxContainer")
	_assert(gm_vbox != null, "ゲーム側タイトル VBox が存在する")
	var gm_credits_btn := gm_vbox.get_node_or_null("CreditsButton") as Button
	var gm_export_btn := gm_vbox.get_node_or_null("GameExportButton") as Button
	_assert(gm_credits_btn != null and gm_credits_btn.text == "クレジット", "ゲーム側タイトルに「クレジット」ボタンがある")
	_assert(gm_export_btn == null, "ゲーム側タイトルに「ゲーム出力」ボタンが存在しない")

	var credits_text: String = gm_scene.call("build_game_credits_text")
	_assert(not credits_text.contains("license_MrH/MrHRPGSystem_License.txt"), "ゲーム側クレジットに MrHRPGSystem_License.txt は含まれない")
	var gm_sections := [
		"スタッフロール / ゲーム権利表記",
		"license_MrH/MrHRPGSystem_Credit.txt",
		"license_MrH/Effekseer_LICENSE.txt",
		"license_MrH/Mplus_OFL.txt",
		"license/MIT_License.txt",
		"license/COPYRIGHT.txt",
	]
	var gm_prev_pos := -1
	for sec_name: String in gm_sections:
		var pos := credits_text.find(sec_name)
		_assert(pos > gm_prev_pos, "ゲーム側クレジットに指定順で含まれる: %s" % sec_name)
		gm_prev_pos = pos

	var sys_db := DatabaseStorage.load_database(DatabaseStorage.SYSTEM_DB_FILE) as GameSystemDatabase
	var sr_db := DatabaseStorage.load_staff_roll_database()
	_assert(sys_db != null and not sys_db.credits_staff_roll_id.strip_edges().is_empty(), "システムDBにクレジット用スタッフロールIDが設定されている")
	if sys_db != null and sr_db != null:
		var target_sr := sr_db.get_staff_roll_by_id(sys_db.credits_staff_roll_id)
		_assert(target_sr != null, "システムDB指定のスタッフロールIDがスタッフロールDBに存在する")
		if target_sr != null and not target_sr.display_name.strip_edges().is_empty():
			_assert(credits_text.contains(target_sr.display_name.strip_edges()), "ゲーム側クレジットにシステムDB指定スタッフロールのタイトルが含まれる")
		if target_sr != null and not target_sr.sections.is_empty():
			var first_sec: StaffRollSectionData = target_sr.sections[0]
			if first_sec != null and not first_sec.section_title.strip_edges().is_empty():
				_assert(credits_text.contains(first_sec.section_title.strip_edges()), "ゲーム側クレジットにシステムDB指定スタッフロールのセクション名が含まれる")
		var non_selected_sr := sr_db.get_staff_roll_by_id("staff_roll_fake")
		if non_selected_sr != null and sys_db.credits_staff_roll_id != "staff_roll_fake":
			_assert(not credits_text.contains(non_selected_sr.display_name.strip_edges()), "システムDB未指定のスタッフロール（仮エンド用等）は含まれない")

	var fake_sr_text: String = gm_scene.call("_format_staff_roll_by_id", "staff_roll_fake")
	_assert(fake_sr_text.contains("仮エンド用スタッフロール"), "システムDBで別スタッフロールIDを指定した場合は対象スタッフロールが出力される")
	var empty_sr_text: String = gm_scene.call("_format_staff_roll_by_id", "")
	_assert(empty_sr_text.is_empty(), "スタッフロールIDが空の場合はスタッフロール出力が空になる")
	var missing_sr_text: String = gm_scene.call("_format_staff_roll_by_id", "non_existent_staff_roll")
	_assert(missing_sr_text.contains("見つかりません"), "存在しないスタッフロールID指定時にエラーメッセージが返る")
	var missing_file_text: String = gm_scene.call("_load_license_text", "res://resources/license_MrH/NON_EXISTENT_LICENSE.txt")
	_assert(missing_file_text.contains("見つかりません"), "存在しないライセンスファイルに対して安全なエラーハンドリングを行う")

	gm_scene.queue_free()
	await process_frame


func _test_player_build_debug_ui_hiding() -> void:
	print("--- 6. プレイヤー用ビルド時のデバッグUI非表示化検証 ---")

	# --- 6-1: ニューゲーム全アイテム入手確認ダイアログ ---
	BuildMode.set_player_runtime_override_for_test(false)
	var gm_packed := load("res://core/scenes/title/game_title_scene.tscn") as PackedScene
	var gm_editor := gm_packed.instantiate()
	root.add_child(gm_editor)
	await process_frame
	_assert(gm_editor.get("_new_game_dialog") != null, "エディター実行時はニューゲーム全アイテム確認ダイアログが存在する")
	gm_editor.queue_free()
	await process_frame

	BuildMode.set_player_runtime_override_for_test(true)
	var gm_player := gm_packed.instantiate()
	root.add_child(gm_player)
	await process_frame
	_assert(gm_player.get("_new_game_dialog") == null, "プレイヤー版ビルドではニューゲーム全アイテム確認ダイアログが生成されない")
	_assert(not gm_player.subtitle_label.visible, "プレイヤー版ビルドではデータフォルダ表記のサブタイトルが非表示")
	gm_player.queue_free()
	await process_frame

	# --- 6-2: マップ画面上部HUD（マップ名のみ） ---
	var map_packed := load("res://core/scenes/map/map_prototype_scene.tscn") as PackedScene
	BuildMode.set_player_runtime_override_for_test(false)
	var map_editor := map_packed.instantiate()
	root.add_child(map_editor)
	await process_frame
	var ed_hud_text: String = map_editor.status_label.text
	_assert(ed_hud_text.contains("位置:") and ed_hud_text.contains("ズーム:"), "エディター実行時はマップHUDに位置・ズームが表示される")
	map_editor.queue_free()
	await process_frame

	BuildMode.set_player_runtime_override_for_test(true)
	var map_player := map_packed.instantiate()
	root.add_child(map_player)
	await process_frame
	var pl_hud_text: String = map_player.status_label.text
	var expected_map_name: String = map_player.get("_map_data").map_name
	_assert_eq(pl_hud_text, expected_map_name, "プレイヤー版ビルドではマップHUDがマップ名のみ表示になる")
	_assert(not pl_hud_text.contains("位置:") and not pl_hud_text.contains("ズーム:") and not pl_hud_text.contains("x"), "プレイヤー版HUDにサイズ・位置・ズームが含まれない")
	map_player.queue_free()
	await process_frame

	# --- 6-3: マップメニュー画面（テストボタン削除 & 現在地座標削除） ---
	var menu_packed := load("res://core/scenes/map/map_menu_scene.tscn") as PackedScene
	var session := MapRuntimeSession.new()
	session.initialize_from_databases(false)
	var ctx := { "map_name": "始まりの村", "player_x": 7, "player_y": 12, "player_dir": 0 }

	BuildMode.set_player_runtime_override_for_test(false)
	var menu_ed := menu_packed.instantiate() as MapMenuScene
	root.add_child(menu_ed)
	await process_frame
	menu_ed.open_menu(session, ctx)
	var ed_dmg_btn: Button = menu_ed.get("_test_dmg_btn")
	var ed_map_lbl: Label = menu_ed.get("_info_map_label")
	_assert(ed_dmg_btn != null and ed_dmg_btn.visible, "エディター実行時はメニューに「テスト: 全員HP/MP半減」が表示される")
	_assert(ed_map_lbl.text.contains("(7, 12)"), "エディター実行時はメニュー現在地に座標が表示される")
	menu_ed.queue_free()
	await process_frame

	BuildMode.set_player_runtime_override_for_test(true)
	var menu_pl := menu_packed.instantiate() as MapMenuScene
	root.add_child(menu_pl)
	await process_frame
	menu_pl.open_menu(session, ctx)
	var pl_dmg_btn: Button = menu_pl.get("_test_dmg_btn")
	var pl_map_lbl: Label = menu_pl.get("_info_map_label")
	_assert(pl_dmg_btn != null and not pl_dmg_btn.visible, "プレイヤー版ビルドではメニューの「テスト: 全員HP/MP半減」が非表示になる")
	_assert_eq(pl_map_lbl.text, "現在地: 始まりの村", "プレイヤー版ビルドではメニュー現在地から座標が削除される")
	menu_pl.queue_free()
	await process_frame

	# --- 6-4: 戦闘画面上部モード表示（ATB/ターン & ゲームシステムDB設定削除） ---
	var bt_packed := load("res://core/scenes/battle/battle_test_scene.tscn") as PackedScene
	BuildMode.set_player_runtime_override_for_test(false)
	var bt_ed := bt_packed.instantiate()
	bt_ed.auto_start_test_battle = false
	root.add_child(bt_ed)
	await process_frame
	bt_ed.call("_refresh_all_ui")
	var ed_mode_text: String = bt_ed.mode_label.text
	_assert(ed_mode_text.contains("現在モード:") and ed_mode_text.contains("ゲームシステムDB設定"), "エディター実行時は戦闘画面に現在モード・DB設定が表示される")
	bt_ed.queue_free()
	await process_frame

	BuildMode.set_player_runtime_override_for_test(true)
	var bt_pl := bt_packed.instantiate()
	bt_pl.auto_start_test_battle = false
	root.add_child(bt_pl)
	await process_frame
	bt_pl.call("_refresh_all_ui")
	var pl_mode_text: String = bt_pl.mode_label.text
	_assert(not pl_mode_text.contains("現在モード") and not pl_mode_text.contains("ATB") and not pl_mode_text.contains("ターン制") and not pl_mode_text.contains("ゲームシステムDB設定"), "プレイヤー版ビルドでは戦闘画面の現在モード・ATB/ターン制・ゲームシステムDB設定が非表示になる")
	_assert(pl_mode_text.begins_with("ターン:"), "プレイヤー版ビルドではターン数表示のみ残る")
	bt_pl.queue_free()
	await process_frame

	BuildMode.clear_test_override()


func _remove_dir_recursive(dir_path: String) -> void:
	var norm := dir_path.trim_suffix("/")
	if not DirAccess.dir_exists_absolute(norm):
		return
	var d := DirAccess.open(norm)
	if d != null:
		d.include_hidden = true
		d.include_navigational = false
		d.list_dir_begin()
		var fname := d.get_next()
		while not fname.is_empty():
			var full := norm + "/" + fname
			if d.current_is_dir():
				_remove_dir_recursive(full)
			else:
				DirAccess.remove_absolute(full)
			fname = d.get_next()
		d.list_dir_end()
	DirAccess.remove_absolute(norm)
