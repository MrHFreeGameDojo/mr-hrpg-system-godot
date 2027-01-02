extends RefCounted
class_name VirtualGameDataLoader

## プレイヤー用ビルドで配布された外部ゲームデータ（非暗号化フォルダ群 data/ audios/ graphics/
## または単一暗号化パッケージ game_data.hrpgpak）を透過的に読み込む仮想ファイルローダー。
## 既存ユーザーデータ内の旧スクリプトパス (res://scripts/...) を res://core/scripts/... へ自動変換する。

const PACKAGE_FILE_NAME := "game_data.hrpgpak"
const BUNDLED_RES_GAME_DATA_DIR := "res://game_data/"
const RUNTIME_CACHE_ROOT := "user://runtime_pkg_cache/"

enum SourceMode {
	NONE = 0,
	EXTERNAL_DIR = 1,
	ENCRYPTED_PACKAGE = 2,
}

static var _initialized: bool = false
static var _source_mode: int = SourceMode.NONE
static var _external_root_dir: String = ""
static var _archive: Variant = null # GamePackageArchive
static var _materialized_cache: Dictionary = {} # virtual_path -> user:// path
static var _version_block_error: String = ""


static func initialize_if_needed(force_reinit: bool = false) -> void:
	if _initialized and not force_reinit:
		return
	reset()
	_initialized = true

	# エディター実行時は自動的に外部パッケージをマウントしない（明示的マウント時は除く）
	if not BuildMode.is_player_runtime_build():
		return

	# 1. 実行ファイルと同階層（Windows 配布版）を最優先で探索
	var exe_dir := _get_executable_dir()
	if not exe_dir.is_empty():
		var exe_pkg := exe_dir.path_join(PACKAGE_FILE_NAME)
		if FileAccess.file_exists(exe_pkg):
			if mount_encrypted_package(exe_pkg) or not _version_block_error.is_empty():
				return
		if _has_unencrypted_game_data(exe_dir):
			mount_external_dir(exe_dir)
			return

	# 2. APK / PCK 内蔵パス (res://game_data/) を探索（Android 配布版等）
	var res_pkg := BUNDLED_RES_GAME_DATA_DIR + PACKAGE_FILE_NAME
	if FileAccess.file_exists(res_pkg):
		if mount_encrypted_package(res_pkg) or not _version_block_error.is_empty():
			return
	if _has_unencrypted_game_data(BUNDLED_RES_GAME_DATA_DIR):
		mount_external_dir(BUNDLED_RES_GAME_DATA_DIR)
		return


static func reset() -> void:
	_initialized = false
	_source_mode = SourceMode.NONE
	_external_root_dir = ""
	if _archive != null and _archive.has_method("close_package"):
		_archive.call("close_package")
	_archive = null
	_materialized_cache.clear()
	_version_block_error = ""


static func has_version_block_error() -> bool:
	initialize_if_needed()
	return not _version_block_error.is_empty()


static func get_version_block_error() -> String:
	initialize_if_needed()
	return _version_block_error


static func _validate_manifest_app_version(manifest: Dictionary) -> Dictionary:
	if manifest.is_empty():
		return { "ok": true }
	var data_id := str(manifest.get("app_identifier_version", "")).strip_edges()
	var data_disp := str(manifest.get("app_version", "")).strip_edges()
	return DatabaseStorage.check_app_version_compatible(data_id, data_disp)


static func mount_external_dir(root_dir: String) -> bool:
	var norm := root_dir.replace("\\", "/")
	if not norm.ends_with("/"):
		norm += "/"
	_version_block_error = ""
	if _archive != null and _archive.has_method("close_package"):
		_archive.call("close_package")
	_archive = null
	var mpath := norm + "manifest.json"
	if FileAccess.file_exists(mpath):
		var f := FileAccess.open(mpath, FileAccess.READ)
		if f != null:
			var parsed = JSON.parse_string(f.get_as_text())
			f.close()
			if typeof(parsed) == TYPE_DICTIONARY:
				var vc := _validate_manifest_app_version(parsed as Dictionary)
				if not bool(vc.get("ok", false)):
					_source_mode = SourceMode.NONE
					_external_root_dir = ""
					_archive = null
					_materialized_cache.clear()
					_initialized = true
					_version_block_error = str(vc.get("error", "未来バージョンのゲームデータのため読み込めません。"))
					push_warning(_version_block_error)
					return false
	_source_mode = SourceMode.EXTERNAL_DIR
	_external_root_dir = norm
	_archive = null
	_materialized_cache.clear()
	_initialized = true
	return true


static func mount_encrypted_package(package_path: String, passphrase: String = "") -> bool:
	_version_block_error = ""
	if _archive != null and _archive.has_method("close_package"):
		_archive.call("close_package")
	_archive = null
	if not ClassDB.class_exists(&"GamePackageArchive"):
		return false
	var arch = ClassDB.instantiate(&"GamePackageArchive")
	if arch == null:
		return false
	if not bool(arch.call("open_package", package_path, passphrase)):
		return false
	var manifest_val: Variant = arch.call("get_manifest")
	if typeof(manifest_val) == TYPE_DICTIONARY:
		var vc := _validate_manifest_app_version(manifest_val as Dictionary)
		if not bool(vc.get("ok", false)):
			if arch.has_method("close_package"):
				arch.call("close_package")
			_source_mode = SourceMode.NONE
			_external_root_dir = ""
			_archive = null
			_materialized_cache.clear()
			_initialized = true
			_version_block_error = str(vc.get("error", "未来バージョンのゲームデータのため読み込めません。"))
			push_warning(_version_block_error)
			return false
	_archive = arch
	_source_mode = SourceMode.ENCRYPTED_PACKAGE
	_external_root_dir = ""
	_materialized_cache.clear()
	_initialized = true
	return true


static func is_active() -> bool:
	initialize_if_needed()
	return _source_mode != SourceMode.NONE


static func get_source_mode() -> int:
	initialize_if_needed()
	return _source_mode


static func get_external_root_dir() -> String:
	initialize_if_needed()
	return _external_root_dir


static func get_manifest() -> Dictionary:
	initialize_if_needed()
	if _source_mode == SourceMode.ENCRYPTED_PACKAGE and _archive != null:
		return _archive.call("get_manifest")
	if _source_mode == SourceMode.EXTERNAL_DIR:
		var mpath := _external_root_dir + "manifest.json"
		if FileAccess.file_exists(mpath):
			var f := FileAccess.open(mpath, FileAccess.READ)
			if f != null:
				var parsed = JSON.parse_string(f.get_as_text())
				f.close()
				if typeof(parsed) == TYPE_DICTIONARY:
					return parsed
	return {}


static func normalize_virtual_path(vpath: String) -> String:
	var s := vpath.strip_edges().replace("\\", "/")
	while s.begins_with("./"):
		s = s.substr(2)
	while s.begins_with("/"):
		s = s.substr(1)
	return s


static func has_file(virtual_path: String) -> bool:
	initialize_if_needed()
	var norm := normalize_virtual_path(virtual_path)
	if norm.is_empty():
		return false
	if _source_mode == SourceMode.ENCRYPTED_PACKAGE and _archive != null:
		return bool(_archive.call("has_file", norm))
	if _source_mode == SourceMode.EXTERNAL_DIR:
		return FileAccess.file_exists(_external_root_dir + norm)
	return false


static func list_files_in_dir(virtual_dir: String) -> PackedStringArray:
	initialize_if_needed()
	var out := PackedStringArray()
	var prefix := normalize_virtual_path(virtual_dir)
	if not prefix.is_empty() and not prefix.ends_with("/"):
		prefix += "/"

	if _source_mode == SourceMode.ENCRYPTED_PACKAGE and _archive != null:
		var all_files: PackedStringArray = _archive.call("list_files")
		for p: String in all_files:
			if p.begins_with(prefix):
				var rest := p.substr(prefix.length())
				if not rest.is_empty() and not rest.contains("/"):
					out.push_back(rest)
		out.sort()
		return out

	if _source_mode == SourceMode.EXTERNAL_DIR:
		var abs_dir := _external_root_dir + prefix
		var dir := DirAccess.open(abs_dir)
		if dir != null:
			dir.include_hidden = false
			dir.include_navigational = false
			dir.list_dir_begin()
			var fname := dir.get_next()
			while not fname.is_empty():
				if not dir.current_is_dir():
					out.push_back(fname)
				fname = dir.get_next()
			dir.list_dir_end()
		out.sort()
		return out

	return out


static func read_bytes(virtual_path: String) -> PackedByteArray:
	initialize_if_needed()
	var norm := normalize_virtual_path(virtual_path)
	if norm.is_empty():
		return PackedByteArray()
	if _source_mode == SourceMode.ENCRYPTED_PACKAGE and _archive != null:
		return _archive.call("read_file", norm)
	if _source_mode == SourceMode.EXTERNAL_DIR:
		var full := _external_root_dir + norm
		if FileAccess.file_exists(full):
			return FileAccess.get_file_as_bytes(full)
	return PackedByteArray()


static func read_text(virtual_path: String) -> String:
	var bytes := read_bytes(virtual_path)
	if bytes.is_empty():
		return ""
	return bytes.get_string_from_utf8()


## 仮想ファイルパスを Godot の FileAccess / ResourceLoader で開ける実体パスへ解決する。
## 暗号化パッケージの場合は復号して user://runtime_pkg_cache/ へ展開（キャッシュ）し、
## .tres ファイルは旧スクリプトパスを自動マイグレーションしてから返す。
static func resolve_materialized_path(virtual_path: String) -> String:
	initialize_if_needed()
	var norm := normalize_virtual_path(virtual_path)
	if norm.is_empty() or not has_file(norm):
		return ""

	if _source_mode == SourceMode.EXTERNAL_DIR:
		var raw_path := _external_root_dir + norm
		if norm.to_lower().ends_with(".tres"):
			return _materialize_migrated_tres_from_disk(norm, raw_path)
		return raw_path

	if _source_mode == SourceMode.ENCRYPTED_PACKAGE:
		if _materialized_cache.has(norm):
			var cached := str(_materialized_cache[norm])
			if FileAccess.file_exists(cached):
				return cached
		var bytes := read_bytes(norm)
		if bytes.is_empty():
			return ""
		var dst := RUNTIME_CACHE_ROOT + norm
		DirAccess.make_dir_recursive_absolute(dst.get_base_dir())
		if norm.to_lower().ends_with(".tres"):
			var migrated := migrate_legacy_tres_script_paths(bytes.get_string_from_utf8())
			var ft := FileAccess.open(dst, FileAccess.WRITE)
			if ft == null:
				return ""
			ft.store_string(migrated)
			ft.close()
		else:
			var fb := FileAccess.open(dst, FileAccess.WRITE)
			if fb == null:
				return ""
			fb.store_buffer(bytes)
			fb.close()
		_materialized_cache[norm] = dst
		return dst

	return ""


static func load_resource(virtual_path: String) -> Resource:
	var materialized := resolve_materialized_path(virtual_path)
	if materialized.is_empty():
		return null
	if ResourceLoader.exists(materialized) or FileAccess.file_exists(materialized):
		return ResourceLoader.load(materialized, "", ResourceLoader.CACHE_MODE_REPLACE)
	return null


static func load_texture(virtual_path: String) -> Texture2D:
	var bytes := read_bytes(virtual_path)
	if bytes.is_empty():
		return null
	var img := Image.new()
	var lower := virtual_path.to_lower()
	var err := ERR_FILE_UNRECOGNIZED
	if lower.ends_with(".png"):
		err = img.load_png_from_buffer(bytes)
	elif lower.ends_with(".jpg") or lower.ends_with(".jpeg"):
		err = img.load_jpg_from_buffer(bytes)
	elif lower.ends_with(".webp"):
		err = img.load_webp_from_buffer(bytes)
	elif lower.ends_with(".bmp"):
		err = img.load_bmp_from_buffer(bytes)
	if err != OK or img.is_empty():
		return null
	return ImageTexture.create_from_image(img)


## 旧ディレクトリ構成 (res://scripts/...) で保存された .tres のスクリプト参照を
## 新構成 (res://core/scripts/...) へ自動変換する（既存 user://game_data との後方互換維持）。
static func migrate_legacy_tres_script_paths(tres_text: String) -> String:
	if not tres_text.contains("res://scripts/"):
		return tres_text
	var out := tres_text
	out = out.replace("res://scripts/map/", "res://core/scripts/map/")
	out = out.replace("res://scripts/common/", "res://core/scripts/common/")
	out = out.replace("res://scripts/battle/", "res://core/scripts/battle/")
	out = out.replace("res://scripts/title/game_title_scene.gd", "res://core/scripts/title/game_title_scene.gd")
	return out


## ディスク上の .tres ファイル内に旧パス参照が残っていれば、書き換え済みパス（または更新後パス）を返す。
static func ensure_tres_file_migrated(file_path: String) -> String:
	if file_path.is_empty() or not file_path.to_lower().ends_with(".tres"):
		return file_path
	if not FileAccess.file_exists(file_path):
		return file_path
	var f := FileAccess.open(file_path, FileAccess.READ)
	if f == null:
		return file_path
	var text := f.get_as_text()
	f.close()
	if not text.contains("res://scripts/"):
		return file_path
	var migrated := migrate_legacy_tres_script_paths(text)
	if migrated == text:
		return file_path
	# user:// 配下ならその場で安全にマイグレーション保存、それ以外はキャッシュへ展開
	if file_path.begins_with("user://"):
		var fw := FileAccess.open(file_path, FileAccess.WRITE)
		if fw != null:
			fw.store_string(migrated)
			fw.close()
			return file_path
	var cache_path := RUNTIME_CACHE_ROOT + "migrated/" + str(file_path.hash()) + "_" + file_path.get_file()
	DirAccess.make_dir_recursive_absolute(cache_path.get_base_dir())
	var fc := FileAccess.open(cache_path, FileAccess.WRITE)
	if fc != null:
		fc.store_string(migrated)
		fc.close()
		return cache_path
	return file_path


static func _materialize_migrated_tres_from_disk(norm_vpath: String, raw_path: String) -> String:
	var f := FileAccess.open(raw_path, FileAccess.READ)
	if f == null:
		return raw_path
	var text := f.get_as_text()
	f.close()
	if not text.contains("res://scripts/"):
		return raw_path
	var dst := RUNTIME_CACHE_ROOT + norm_vpath
	DirAccess.make_dir_recursive_absolute(dst.get_base_dir())
	var fw := FileAccess.open(dst, FileAccess.WRITE)
	if fw == null:
		return raw_path
	fw.store_string(migrate_legacy_tres_script_paths(text))
	fw.close()
	return dst


static func _get_executable_dir() -> String:
	var exe_path := OS.get_executable_path()
	if exe_path.is_empty():
		return ""
	return exe_path.get_base_dir().replace("\\", "/")


static func _has_unencrypted_game_data(root_dir: String) -> bool:
	var norm := root_dir.replace("\\", "/")
	if not norm.ends_with("/"):
		norm += "/"
	return (
		FileAccess.file_exists(norm + "data/database/game_system_database.tres")
		or FileAccess.file_exists(norm + "data/database/battler_database.tres")
		or DirAccess.dir_exists_absolute(norm + "data/database")
	)
