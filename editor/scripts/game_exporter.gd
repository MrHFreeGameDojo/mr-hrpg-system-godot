extends RefCounted
class_name GameExporter

## エディターからの配布用ゲームパッケージ出力エンジン（エディター専用）。
## resources/editor/output に格納されたプレイヤー用ランタイム（Windows / Android）をベースに、
## 選択中のゲームデータ（非暗号化フォルダ群 または C++ EditorPackageBuilder による単一暗号化パッケージ）を組み込み、
## OS のダウンロードフォルダ配下の MrHRPGSOutput フォルダへ出力する。
## Android 出力時は制作者が指定したパッケージURL (ID)・アプリ名・キーストア・エイリアス・パスワードでの
## 書き換え・署名（C++ APK Signature Scheme v2 による Android/PC 両対応署名、および PC の apksigner 署名）に対応する。

const OUTPUT_SUBDIR_NAME := "MrHRPGSOutput"
const RUNTIME_BASE_RES_DIR := "res://resources/editor/output/"
const PACKAGE_FILE_NAME := "game_data.hrpgpak"
const APK_ASSET_PREFIX := "assets/game_data/"
const EXPORT_SETTINGS_FILE := "export_settings.json"
const KEYSTORES_DIR := "user://keystores/"


## 出力先フォルダ（OSのダウンロードフォルダ配下の MrHRPGSOutput）を返す。
static func get_output_dir(ensure_exists: bool = false) -> String:
	var dl_dir := OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)
	if dl_dir.is_empty():
		dl_dir = OS.get_user_data_dir()
	var out_dir := dl_dir.path_join(OUTPUT_SUBDIR_NAME)
	if ensure_exists:
		DirAccess.make_dir_recursive_absolute(out_dir)
	return out_dir


## 制作者用キーストアの既定保存フォルダ (user://keystores/) を返す。
static func get_default_keystore_dir(ensure_exists: bool = false) -> String:
	if ensure_exists:
		DirAccess.make_dir_recursive_absolute(KEYSTORES_DIR)
	return KEYSTORES_DIR


## ゲームIDごとの出力設定（パッケージURL・アプリ名・キーストアパス・エイリアス等）を保存する（パスワードは保存しない）。
static func save_game_export_settings(game_id: String, settings: Dictionary) -> void:
	var gid := game_id if not game_id.is_empty() else DatabaseStorage.get_active_game_id()
	var dir_path := DatabaseStorage.get_user_game_dir(gid)
	DirAccess.make_dir_recursive_absolute(dir_path)
	var clean := {
		"package_id": str(settings.get("package_id", "")),
		"app_name": str(settings.get("app_name", "")),
		"sign_mode": str(settings.get("sign_mode", "native_hrpgks")),
		"keystore_path": str(settings.get("keystore_path", "")),
		"alias": str(settings.get("alias", "")),
	}
	var f := FileAccess.open(dir_path + EXPORT_SETTINGS_FILE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(clean, "\t"))
		f.close()


## ゲームIDごとの出力設定を読み込む。
static func load_game_export_settings(game_id: String = "") -> Dictionary:
	var gid := game_id if not game_id.is_empty() else DatabaseStorage.get_active_game_id()
	var path := DatabaseStorage.get_user_game_dir(gid) + EXPORT_SETTINGS_FILE
	if FileAccess.file_exists(path):
		var f := FileAccess.open(path, FileAccess.READ)
		if f != null:
			var parsed = JSON.parse_string(f.get_as_text())
			f.close()
			if typeof(parsed) == TYPE_DICTIONARY:
				return parsed
	var gname := DatabaseStorage.get_game_name_by_id(gid)
	var safe_id := _sanitize_alnum_lower(gid, "mygame")
	return {
		"package_id": "com.creator.%s" % safe_id,
		"app_name": gname if not gname.is_empty() else "MrHRPG Game",
		"sign_mode": "native_hrpgks",
		"keystore_path": KEYSTORES_DIR + "%s_release.hrpgks" % safe_id,
		"alias": safe_id,
	}


## 制作者用キーストア (.hrpgks) を作成する（Windows / Android 両対応）。
static func create_creator_keystore(
		output_path: String,
		package_id: String,
		app_name: String,
		alias: String,
		passphrase: String,
		validity_days: int = 10000) -> Dictionary:
	if not ClassDB.class_exists(&"EditorAndroidApkTools"):
		return { "ok": false, "error": "EditorAndroidApkTools が利用できません（エディター用 GDExtension が必要です）。" }
	return ClassDB.class_call_static(
		&"EditorAndroidApkTools",
		&"create_creator_keystore",
		output_path,
		package_id,
		app_name,
		alias,
		passphrase,
		validity_days
	)


## 制作者用キーストア (.hrpgks) の内容とパスワードを検証する。
static func inspect_creator_keystore(keystore_path: String, passphrase: String) -> Dictionary:
	if not ClassDB.class_exists(&"EditorAndroidApkTools"):
		return { "ok": false, "error": "EditorAndroidApkTools が利用できません。" }
	return ClassDB.class_call_static(&"EditorAndroidApkTools", &"inspect_creator_keystore", keystore_path, passphrase)


## resources/editor/output 配下のランタイムファイル配置状況を確認する。
static func inspect_runtime_templates(base_dir_override: String = "") -> Dictionary:
	var base_dir := _resolve_runtime_base_dir(base_dir_override)
	var win_files := _collect_windows_runtime_files(base_dir)
	var apk_path := _find_android_base_apk(base_dir)

	var has_win_exe := false
	for entry: Dictionary in win_files:
		if str(entry.get("rel_path", "")).to_lower().ends_with(".exe"):
			has_win_exe = true
			break

	return {
		"base_dir": base_dir,
		"windows_ready": has_win_exe,
		"windows_files": win_files,
		"android_ready": not apk_path.is_empty(),
		"android_apk_path": apk_path,
	}


## 選択中ゲームデータ内の商用禁則素材（rtp/notprodact）参照をスキャンする。
static func scan_active_game_forbidden_refs(game_id: String = "") -> Array:
	var gid := game_id if not game_id.is_empty() else DatabaseStorage.get_active_game_id()
	var roots := PackedStringArray()
	if DatabaseStorage.is_using_res_master(gid):
		roots.push_back(DatabaseStorage.get_res_game_dir(gid) + DatabaseStorage.DATA_SUBDIR)
	else:
		roots.push_back(DatabaseStorage.get_user_data_dir(gid))

	if ClassDB.class_exists(&"EditorPackageBuilder"):
		return ClassDB.class_call_static(&"EditorPackageBuilder", &"scan_forbidden_references", roots, DatabaseStorage.NOTPRODACT_REF_KEYWORD, false)

	var all_matches := DatabaseStorage.find_notprodact_references(false, false)
	var filtered: Array = []
	for m: Dictionary in all_matches:
		var fp := str(m.get("file_path", ""))
		for r: String in roots:
			if fp.begins_with(r.trim_suffix("/")):
				filtered.append(m)
				break
	return filtered


## Windows 配布用 .zip を出力する。
static func export_windows_zip(
		encrypt_data: bool = false,
		passphrase: String = "",
		output_dir_override: String = "",
		runtime_dir_override: String = "",
		game_id: String = "") -> Dictionary:
	var gid := game_id if not game_id.is_empty() else DatabaseStorage.get_active_game_id()
	var gname := DatabaseStorage.get_game_name_by_id(gid)

	var template_info := inspect_runtime_templates(runtime_dir_override)
	if not bool(template_info.get("windows_ready", false)):
		return {
			"ok": false,
			"error": "Windows 用プレイヤーランタイム (Game.exe 等) が %s に見つかりません。\n先に Godot の「Player - Windows Desktop」プリセットで resources/editor/output/Game.exe へエクスポートしてください。" % str(template_info.get("base_dir", RUNTIME_BASE_RES_DIR)),
		}

	var out_dir := output_dir_override if not output_dir_override.is_empty() else get_output_dir(true)
	DirAccess.make_dir_recursive_absolute(out_dir)

	var zip_name := _build_output_filename(gid, "windows", encrypt_data, "zip")
	var zip_path := out_dir.path_join(zip_name)

	var game_entries := _collect_game_data_entries(gid, gname, encrypt_data)
	if game_entries.is_empty():
		return { "ok": false, "error": "出力対象のゲームデータが見つかりませんでした。" }

	var packaged_bytes := PackedByteArray()
	if encrypt_data:
		var pak_res := _build_encrypted_package_bytes(game_entries, passphrase)
		if not bool(pak_res.get("ok", false)):
			return pak_res
		packaged_bytes = pak_res.get("bytes", PackedByteArray())

	var packer := ZIPPacker.new()
	var open_err := packer.open(zip_path)
	if open_err != OK:
		return { "ok": false, "error": "ZIP ファイルを作成できませんでした (Error %d): %s" % [open_err, zip_path] }

	var written_files := 0
	var win_files: Array = template_info.get("windows_files", [])
	for rt_entry: Dictionary in win_files:
		var rel_path := str(rt_entry.get("rel_path", ""))
		var abs_path := str(rt_entry.get("abs_path", ""))
		if rel_path.is_empty() or abs_path.is_empty():
			continue
		var rt_bytes := FileAccess.get_file_as_bytes(abs_path)
		packer.start_file(rel_path)
		packer.write_file(rt_bytes)
		packer.close_file()
		written_files += 1

	if encrypt_data:
		packer.start_file(PACKAGE_FILE_NAME)
		packer.write_file(packaged_bytes)
		packer.close_file()
		written_files += 1
	else:
		for g_entry: Dictionary in game_entries:
			var vpath := str(g_entry.get("virtual_path", ""))
			var bytes: PackedByteArray = g_entry.get("bytes", PackedByteArray())
			if vpath.is_empty():
				continue
			packer.start_file(vpath)
			packer.write_file(bytes)
			packer.close_file()
			written_files += 1

	packer.close()
	return {
		"ok": true,
		"platform": "windows",
		"encrypted": encrypt_data,
		"path": zip_path,
		"file_count": written_files,
		"game_data_count": game_entries.size(),
		"game_id": gid,
		"game_name": gname,
	}


## Android 配布用 .apk を出力する。
## android_options:
##   package_id        : String (例: "com.creator.mygame")
##   app_name          : String (例: "マイRPG")
##   sign_mode         : "native_hrpgks" | "external_keystore" | "debug"
##   keystore_path     : String
##   alias             : String
##   keystore_password : String
static func export_android_apk(
		encrypt_data: bool = false,
		passphrase: String = "",
		output_dir_override: String = "",
		runtime_dir_override: String = "",
		game_id: String = "",
		android_options: Dictionary = {}) -> Dictionary:
	var gid := game_id if not game_id.is_empty() else DatabaseStorage.get_active_game_id()
	var gname := DatabaseStorage.get_game_name_by_id(gid)

	var template_info := inspect_runtime_templates(runtime_dir_override)
	var base_apk_path := str(template_info.get("android_apk_path", ""))
	if base_apk_path.is_empty() or not FileAccess.file_exists(base_apk_path):
		return {
			"ok": false,
			"error": "Android 用ベース APK (Game.apk 等) が %s に見つかりません。\n先に Godot の「Player - Android」プリセットで resources/editor/output/Game.apk へエクスポートしてください。" % str(template_info.get("base_dir", RUNTIME_BASE_RES_DIR)),
		}

	var out_dir := output_dir_override if not output_dir_override.is_empty() else get_output_dir(true)
	DirAccess.make_dir_recursive_absolute(out_dir)

	var apk_name := _build_output_filename(gid, "android", encrypt_data, "apk")
	var apk_path := out_dir.path_join(apk_name)

	var game_entries := _collect_game_data_entries(gid, gname, encrypt_data)
	if game_entries.is_empty():
		return { "ok": false, "error": "出力対象のゲームデータが見つかりませんでした。" }

	var extra_entries: Dictionary = {}
	if encrypt_data:
		var pak_res := _build_encrypted_package_bytes(game_entries, passphrase)
		if not bool(pak_res.get("ok", false)):
			return pak_res
		extra_entries[APK_ASSET_PREFIX + PACKAGE_FILE_NAME] = pak_res.get("bytes", PackedByteArray())
	else:
		for g_entry: Dictionary in game_entries:
			var vpath := str(g_entry.get("virtual_path", ""))
			var bytes: PackedByteArray = g_entry.get("bytes", PackedByteArray())
			if not vpath.is_empty():
				extra_entries[APK_ASSET_PREFIX + vpath] = bytes

	var pkg_id := str(android_options.get("package_id", "")).strip_edges()
	var app_name := str(android_options.get("app_name", "")).strip_edges()
	var sign_mode := str(android_options.get("sign_mode", "")).strip_edges()
	var ks_path := str(android_options.get("keystore_path", "")).strip_edges()
	var ks_alias := str(android_options.get("alias", "")).strip_edges()
	var ks_pass := str(android_options.get("keystore_password", ""))

	if sign_mode.is_empty():
		if not ks_path.is_empty() and ks_path.to_lower().ends_with(".hrpgks"):
			sign_mode = "native_hrpgks"
		elif not ks_path.is_empty():
			sign_mode = "external_keystore"
		else:
			sign_mode = "debug"

	if ClassDB.class_exists(&"EditorAndroidApkTools"):
		if sign_mode == "external_keystore" and OS.get_name() == "Android":
			return {
				"ok": false,
				"error": "Android 端末上では外部 .keystore / .jks 形式での署名ができません。「制作者キーストア (.hrpgks)」を選択または新規作成してください。",
			}

		var cpp_sign_mode := "native_hrpgks" if sign_mode == "native_hrpgks" else "unsigned"
		var build_res: Dictionary = ClassDB.class_call_static(
			&"EditorAndroidApkTools",
			&"build_and_sign_apk",
			base_apk_path,
			apk_path,
			extra_entries,
			pkg_id,
			app_name,
			ks_path,
			ks_alias,
			ks_pass,
			cpp_sign_mode
		)
		if not bool(build_res.get("ok", false)):
			return build_res

		var signed := false
		var sign_note := ""
		if sign_mode == "native_hrpgks":
			signed = bool(build_res.get("signed_v2", false))
			sign_note = "制作者キーストア (.hrpgks) を用いて APK Signature Scheme v2 で署名しました (Alias: %s)。" % (ks_alias if not ks_alias.is_empty() else "default")
		elif sign_mode == "external_keystore":
			var ext_sign := _sign_apk_with_external_keystore(apk_path, ks_path, ks_alias, ks_pass)
			signed = bool(ext_sign.get("signed", false))
			sign_note = str(ext_sign.get("note", ""))
			if not signed:
				return { "ok": false, "error": sign_note }
		else:
			var dbg_sign := _try_resign_apk(apk_path)
			signed = bool(dbg_sign.get("signed", false))
			sign_note = str(dbg_sign.get("note", ""))

		return {
			"ok": true,
			"platform": "android",
			"encrypted": encrypt_data,
			"path": apk_path,
			"file_count": int(build_res.get("file_count", 0)),
			"game_data_count": game_entries.size(),
			"game_id": gid,
			"game_name": gname,
			"package_id": pkg_id,
			"app_name": app_name,
			"signed": signed,
			"sign_note": sign_note,
		}

	# フォールバック (EditorAndroidApkTools 未使用時)
	var reader := ZIPReader.new()
	var r_err := reader.open(base_apk_path)
	if r_err != OK:
		return { "ok": false, "error": "ベース APK を開けませんでした (Error %d): %s" % [r_err, base_apk_path] }

	var packer := ZIPPacker.new()
	var w_err := packer.open(apk_path)
	if w_err != OK:
		reader.close()
		return { "ok": false, "error": "出力 APK ファイルを作成できませんでした (Error %d): %s" % [w_err, apk_path] }

	var written_files := 0
	for existing_path: String in reader.get_files():
		if existing_path.ends_with("/"):
			continue
		if _is_apk_signature_entry(existing_path) or existing_path.begins_with(APK_ASSET_PREFIX):
			continue
		var existing_bytes := reader.read_file(existing_path)
		packer.start_file(existing_path)
		packer.write_file(existing_bytes)
		packer.close_file()
		written_files += 1
	reader.close()

	for k in extra_entries.keys():
		packer.start_file(str(k))
		packer.write_file(extra_entries[k])
		packer.close_file()
		written_files += 1
	packer.close()

	var sign_info := _try_resign_apk(apk_path)
	return {
		"ok": true,
		"platform": "android",
		"encrypted": encrypt_data,
		"path": apk_path,
		"file_count": written_files,
		"game_data_count": game_entries.size(),
		"game_id": gid,
		"game_name": gname,
		"signed": bool(sign_info.get("signed", false)),
		"sign_note": str(sign_info.get("note", "")),
	}


static func _sanitize_alnum_lower(raw_text: String, fallback: String = "game") -> String:
	var s := raw_text.strip_edges().to_lower()
	var clean := ""
	for i in range(s.length()):
		var c := s[i]
		if (c >= "a" and c <= "z") or (c >= "0" and c <= "9"):
			clean += c
	return clean if not clean.is_empty() else fallback


static func _build_output_filename(game_id: String, platform_tag: String, encrypt_data: bool, ext: String) -> String:
	var safe_id := game_id.strip_edges().to_lower()
	var clean := ""
	for i in range(safe_id.length()):
		var c := safe_id[i]
		if (c >= "a" and c <= "z") or (c >= "0" and c <= "9") or c == "_" or c == "-":
			clean += c
	if clean.is_empty():
		clean = "game"
	var mode_tag := "enc" if encrypt_data else "plain"
	var dt := Time.get_datetime_dict_from_system()
	return "%s_%s_%s_%04d%02d%02d_%02d%02d%02d.%s" % [
		clean,
		platform_tag,
		mode_tag,
		int(dt["year"]),
		int(dt["month"]),
		int(dt["day"]),
		int(dt["hour"]),
		int(dt["minute"]),
		int(dt["second"]),
		ext,
	]


static func _resolve_runtime_base_dir(override_dir: String = "") -> String:
	if not override_dir.is_empty():
		var norm := override_dir.replace("\\", "/")
		return norm if norm.ends_with("/") else (norm + "/")
	if DirAccess.dir_exists_absolute(RUNTIME_BASE_RES_DIR):
		return RUNTIME_BASE_RES_DIR
	var exe_dir := OS.get_executable_path().get_base_dir()
	if not exe_dir.is_empty():
		var beside_exe := exe_dir.path_join("resources/editor/output").replace("\\", "/") + "/"
		if DirAccess.dir_exists_absolute(beside_exe):
			return beside_exe
	return RUNTIME_BASE_RES_DIR


static func _collect_windows_runtime_files(base_dir: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	_collect_runtime_files_recursive(base_dir, "", out)
	return out


static func _collect_runtime_files_recursive(root_dir: String, rel_prefix: String, out: Array[Dictionary]) -> void:
	var current_dir := root_dir + rel_prefix
	var dir := DirAccess.open(current_dir)
	if dir == null:
		return
	dir.include_hidden = false
	dir.include_navigational = false
	dir.list_dir_begin()
	var fname := dir.get_next()
	while not fname.is_empty():
		var rel_path := rel_prefix + fname
		var abs_path := root_dir + rel_path
		if dir.current_is_dir():
			_collect_runtime_files_recursive(root_dir, rel_path + "/", out)
		else:
			var lower := fname.to_lower()
			var skip := (
				lower.ends_with(".apk")
				or lower.ends_with(".idsig")
				or lower.ends_with(".aab")
				or lower.ends_with(".import")
				or lower.ends_with(".uid")
				or lower.ends_with(".gdignore")
			)
			if not skip:
				out.append({ "rel_path": rel_path, "abs_path": abs_path })
		fname = dir.get_next()
	dir.list_dir_end()


static func _find_android_base_apk(base_dir: String) -> String:
	var preferred := base_dir + "Game.apk"
	if FileAccess.file_exists(preferred):
		return preferred
	var dir := DirAccess.open(base_dir)
	if dir == null:
		return ""
	dir.include_hidden = false
	dir.include_navigational = false
	dir.list_dir_begin()
	var fname := dir.get_next()
	var found := ""
	while not fname.is_empty():
		if not dir.current_is_dir() and fname.to_lower().ends_with(".apk"):
			found = base_dir + fname
			break
		fname = dir.get_next()
	dir.list_dir_end()
	return found


static func _is_apk_signature_entry(zip_path: String) -> bool:
	var upper := zip_path.to_upper()
	if not upper.begins_with("META-INF/"):
		return false
	return (
		upper == "META-INF/MANIFEST.MF"
		or upper.ends_with(".SF")
		or upper.ends_with(".RSA")
		or upper.ends_with(".DSA")
		or upper.ends_with(".EC")
	)


static func _collect_game_data_entries(game_id: String, game_name: String, encrypt_data: bool) -> Array[Dictionary]:
	var entries_by_vpath: Dictionary = {} # virtual_path -> PackedByteArray

	# 1. data/database/*.tres
	for file_name: String in DatabaseStorage.ALL_DB_FILES:
		var load_path := DatabaseStorage.get_load_path_for(game_id, file_name)
		var bytes := _read_file_bytes_with_tres_migration(load_path)
		if not bytes.is_empty():
			entries_by_vpath[DatabaseStorage.DATA_DATABASE_REL_DIR + file_name] = bytes

	# 2. data/map/map_index.json および各マップ .tres
	var idx_path := DatabaseStorage.get_map_load_path_for(game_id, DatabaseStorage.MAP_INDEX_FILE)
	if FileAccess.file_exists(idx_path):
		entries_by_vpath[DatabaseStorage.DATA_MAP_REL_DIR + DatabaseStorage.MAP_INDEX_FILE] = FileAccess.get_file_as_bytes(idx_path)

	var map_entries := DatabaseStorage.list_map_entries(game_id)
	for m_entry: Dictionary in map_entries:
		var m_fname := str(m_entry.get("file_name", ""))
		if m_fname.is_empty():
			continue
		var m_path := DatabaseStorage.get_map_load_path_for(game_id, m_fname)
		var m_bytes := _read_file_bytes_with_tres_migration(m_path)
		if not m_bytes.is_empty():
			entries_by_vpath[DatabaseStorage.DATA_MAP_REL_DIR + m_fname] = m_bytes

	var def_ts_path := DatabaseStorage.get_map_load_path_for(game_id, DatabaseStorage.DEFAULT_TILESET_FILE)
	var def_ts_bytes := _read_file_bytes_with_tres_migration(def_ts_path)
	if not def_ts_bytes.is_empty():
		entries_by_vpath[DatabaseStorage.DATA_MAP_REL_DIR + DatabaseStorage.DEFAULT_TILESET_FILE] = def_ts_bytes

	# 3. audios/ (ゲーム固有フォルダ：res 側 -> user 側の順で上書き収集)
	for cat: String in [
		DatabaseStorage.AUDIO_CATEGORY_BGM,
		DatabaseStorage.AUDIO_CATEGORY_BGS,
		DatabaseStorage.AUDIO_CATEGORY_ME,
		DatabaseStorage.AUDIO_CATEGORY_SE,
	]:
		var rel_dir := DatabaseStorage.AUDIOS_SUBDIR + cat + "/"
		_collect_asset_dir_into(DatabaseStorage.get_res_audio_dir(cat, game_id), rel_dir, entries_by_vpath)
		if not DatabaseStorage.is_using_res_master(game_id):
			_collect_asset_dir_into(DatabaseStorage.get_user_audio_dir(cat, game_id), rel_dir, entries_by_vpath)

	# 4. graphics/ (ゲーム固有フォルダ：res 側 -> user 側の順で上書き収集)
	for g_rel: String in [
		DatabaseStorage.CHARACHIP_REL_DIR,
		DatabaseStorage.CHARAPIC_REL_DIR,
		DatabaseStorage.FACE_REL_DIR,
		DatabaseStorage.GAMEOVER_REL_DIR,
		DatabaseStorage.TILESET_REL_DIR,
		DatabaseStorage.AUTOTILE_REL_DIR,
		DatabaseStorage.ENEMY_REL_DIR,
		DatabaseStorage.BATTLEBACK1_REL_DIR,
		DatabaseStorage.BATTLEBACK2_REL_DIR,
		DatabaseStorage.BATTLEBACK3_REL_DIR,
		DatabaseStorage.ICONS_REL_DIR,
		DatabaseStorage.WINDOW_REL_DIR,
	]:
		_collect_asset_dir_into(DatabaseStorage.get_res_game_dir(game_id) + g_rel, g_rel, entries_by_vpath)
		if not DatabaseStorage.is_using_res_master(game_id):
			_collect_asset_dir_into(DatabaseStorage.get_user_game_dir(game_id) + g_rel, g_rel, entries_by_vpath)

	# 5. manifest.json
	var sorted_paths: Array = entries_by_vpath.keys()
	sorted_paths.sort()
	var sys_load_path := DatabaseStorage.get_load_path_for(game_id, DatabaseStorage.SYSTEM_DB_FILE)
	var sys_db_exp: GameSystemDatabase = null
	if ResourceLoader.exists(sys_load_path) or FileAccess.file_exists(sys_load_path):
		sys_db_exp = ResourceLoader.load(sys_load_path, "", ResourceLoader.CACHE_MODE_REPLACE) as GameSystemDatabase
	var manifest := {
		"format": "mr_hrpg_game_distribution",
		"version": 1,
		"app_name": AppVersion.APP_NAME,
		"app_version": AppVersion.DISPLAY_VERSION,
		"app_identifier_version": AppVersion.IDENTIFIER_VERSION,
		"game_id": game_id,
		"game_name": game_name,
		"game_version_display": sys_db_exp.format_game_version_string() if sys_db_exp != null and sys_db_exp.has_method("format_game_version_string") else "",
		"game_version_id": int(sys_db_exp.game_version_id) if sys_db_exp != null else 0,
		"encrypted": encrypt_data,
		"exported_at": Time.get_datetime_string_from_system(false, true),
		"files": sorted_paths,
	}
	entries_by_vpath["manifest.json"] = JSON.stringify(manifest, "\t").to_utf8_buffer()

	var result: Array[Dictionary] = []
	var final_paths: Array = entries_by_vpath.keys()
	final_paths.sort()
	for vp in final_paths:
		result.append({
			"virtual_path": str(vp),
			"bytes": entries_by_vpath[vp],
		})
	return result


static func _read_file_bytes_with_tres_migration(file_path: String) -> PackedByteArray:
	if file_path.is_empty():
		return PackedByteArray()
	if FileAccess.file_exists(file_path):
		var bytes := FileAccess.get_file_as_bytes(file_path)
		if bytes.is_empty():
			return bytes
		if file_path.to_lower().ends_with(".tres"):
			var text := bytes.get_string_from_utf8()
			var migrated := VirtualGameDataLoader.migrate_legacy_tres_script_paths(text)
			if migrated != text:
				return migrated.to_utf8_buffer()
		return bytes

	# リリース版 PCK 内では .tres がバイナリ (.res) + .tres.remap へ変換され
	# FileAccess.file_exists() が false になるため、ResourceLoader 経由で .tres として復元する
	if file_path.to_lower().ends_with(".tres") and ResourceLoader.exists(file_path):
		var res := ResourceLoader.load(file_path, "", ResourceLoader.CACHE_MODE_REPLACE)
		if res != null:
			var tmp_dir := "user://tmp_export"
			DirAccess.make_dir_recursive_absolute(tmp_dir)
			var tmp_path := tmp_dir.path_join("_tmp_res_%s" % file_path.get_file())
			if ResourceSaver.save(res, tmp_path) == OK and FileAccess.file_exists(tmp_path):
				var saved_bytes := FileAccess.get_file_as_bytes(tmp_path)
				DirAccess.remove_absolute(tmp_path)
				if not saved_bytes.is_empty():
					var text := saved_bytes.get_string_from_utf8()
					var migrated := VirtualGameDataLoader.migrate_legacy_tres_script_paths(text)
					if migrated != text:
						return migrated.to_utf8_buffer()
					return saved_bytes
	return PackedByteArray()


static func _collect_asset_dir_into(abs_dir: String, virtual_prefix: String, out_map: Dictionary) -> void:
	if abs_dir.is_empty():
		return
	var norm := abs_dir if abs_dir.ends_with("/") else (abs_dir + "/")
	var dir := DirAccess.open(norm)
	if dir == null:
		return
	dir.include_hidden = false
	dir.include_navigational = false
	dir.list_dir_begin()
	var fname := dir.get_next()
	while not fname.is_empty():
		var full := norm + fname
		var vpath := virtual_prefix + fname
		if dir.current_is_dir():
			_collect_asset_dir_into(full, vpath + "/", out_map)
		else:
			var lower := fname.to_lower()
			if not lower.ends_with(".import") and not lower.ends_with(".uid") and not lower.ends_with(".gdignore"):
				var b := FileAccess.get_file_as_bytes(full)
				if not b.is_empty():
					out_map[vpath] = b
		fname = dir.get_next()
	dir.list_dir_end()


static func _build_encrypted_package_bytes(game_entries: Array[Dictionary], passphrase: String) -> Dictionary:
	if not ClassDB.class_exists(&"EditorPackageBuilder"):
		return {
			"ok": false,
			"error": "暗号化パッケージ出力機能 (EditorPackageBuilder) が利用できません。エディター用 GDExtension (editor_build=yes) で実行してください。",
		}
	var builder = ClassDB.instantiate(&"EditorPackageBuilder")
	if builder == null:
		return { "ok": false, "error": "EditorPackageBuilder の生成に失敗しました。" }

	for g_entry: Dictionary in game_entries:
		var vpath := str(g_entry.get("virtual_path", ""))
		var bytes: PackedByteArray = g_entry.get("bytes", PackedByteArray())
		if not vpath.is_empty():
			builder.call("add_file_bytes", vpath, bytes)

	var tmp_pak := "user://tmp_export/" + PACKAGE_FILE_NAME
	var res: Dictionary = builder.call("build_package", tmp_pak, passphrase)
	if not bool(res.get("ok", false)):
		return res
	var pak_bytes := FileAccess.get_file_as_bytes(tmp_pak)
	DirAccess.remove_absolute(tmp_pak)
	if pak_bytes.is_empty():
		return { "ok": false, "error": "生成された暗号化パッケージの読み込みに失敗しました。" }
	return { "ok": true, "bytes": pak_bytes }


static func _sign_apk_with_external_keystore(apk_path: String, ks_path: String, alias: String, password: String) -> Dictionary:
	if OS.get_name() == "Android":
		return {
			"signed": false,
			"note": "Android 端末上では外部 .keystore / .jks への apksigner 署名を実行できません。",
		}
	if ks_path.is_empty() or not FileAccess.file_exists(ks_path):
		return { "signed": false, "note": "指定されたキーストアファイルが見つかりません: %s" % ks_path }
	if alias.strip_edges().is_empty():
		return { "signed": false, "note": "キーストアのエイリアスを指定してください。" }
	if password.is_empty():
		return { "signed": false, "note": "キーストアのパスワードを入力してください。" }

	var apksigner := _find_apksigner_executable()
	if apksigner.is_empty():
		return { "signed": false, "note": "Android SDK の apksigner が見つかりませんでした。" }

	var output := []
	var args := PackedStringArray([
		"sign",
		"--ks", ks_path,
		"--ks-pass", "pass:" + password,
		"--key-pass", "pass:" + password,
		"--ks-key-alias", alias.strip_edges(),
		apk_path,
	])
	var exit_code := OS.execute(apksigner, args, output, true)
	if exit_code == 0:
		return {
			"signed": true,
			"note": "外部キーストア (%s / Alias: %s) で apksigner 署名しました。" % [ks_path.get_file(), alias.strip_edges()],
		}
	var err_detail := "\n".join(PackedStringArray(output)).strip_edges()
	return {
		"signed": false,
		"note": "apksigner 署名に失敗しました (ExitCode=%d): %s" % [exit_code, err_detail],
	}


static func _try_resign_apk(apk_path: String) -> Dictionary:
	if OS.get_name() == "Android":
		return {
			"signed": false,
			"note": "Android 端末上ではデバッグ自動署名できないため、制作者キーストア (.hrpgks) を選択または新規作成して出力してください。",
		}

	var apksigner := _find_apksigner_executable()
	var keystore := _find_debug_keystore()
	if apksigner.is_empty() or keystore.is_empty():
		return {
			"signed": false,
			"note": "apksigner または debug.keystore が見つからなかったため未署名 APK として出力しました。\n制作者キーストア (.hrpgks) を選択すると apksigner 不要で直接 v2 署名できます。",
		}

	var output := []
	var args := PackedStringArray([
		"sign",
		"--ks", keystore,
		"--ks-pass", "pass:android",
		"--key-pass", "pass:android",
		"--ks-key-alias", "androiddebugkey",
		apk_path,
	])
	var exit_code := OS.execute(apksigner, args, output, true)
	if exit_code == 0:
		return {
			"signed": true,
			"note": "デバッグキーストア (%s) で自動署名しました。" % keystore.get_file(),
		}
	return {
		"signed": false,
		"note": "自動再署名に失敗したため未署名 APK として出力しました (ExitCode=%d)。" % exit_code,
	}


static func _find_apksigner_executable() -> String:
	var sdk_candidates := PackedStringArray()
	var env_home := OS.get_environment("ANDROID_HOME")
	if not env_home.is_empty():
		sdk_candidates.push_back(env_home)
	var env_root := OS.get_environment("ANDROID_SDK_ROOT")
	if not env_root.is_empty():
		sdk_candidates.push_back(env_root)
	var local_app := OS.get_environment("LOCALAPPDATA")
	if not local_app.is_empty():
		sdk_candidates.push_back(local_app.path_join("Android/Sdk"))

	var exe_name := "apksigner.bat" if OS.get_name() == "Windows" else "apksigner"
	for sdk: String in sdk_candidates:
		var bt_dir := sdk.path_join("build-tools")
		var d := DirAccess.open(bt_dir)
		if d == null:
			continue
		var versions := PackedStringArray()
		d.list_dir_begin()
		var v := d.get_next()
		while not v.is_empty():
			if d.current_is_dir() and not v.begins_with("."):
				versions.push_back(v)
			v = d.get_next()
		d.list_dir_end()
		versions.sort()
		versions.reverse()
		for ver: String in versions:
			var cand := bt_dir.path_join(ver).path_join(exe_name)
			if FileAccess.file_exists(cand):
				return cand
	return ""


static func _find_debug_keystore() -> String:
	var home := OS.get_environment("USERPROFILE")
	if home.is_empty():
		home = OS.get_environment("HOME")
	if home.is_empty():
		return ""
	var cand := home.path_join(".android/debug.keystore")
	if FileAccess.file_exists(cand):
		return cand
	return ""
