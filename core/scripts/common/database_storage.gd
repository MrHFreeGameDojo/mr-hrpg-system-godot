extends RefCounted
class_name DatabaseStorage

## 複数ゲームデータの共存管理と、エディタ (res://resources/defaultgame/data/database/) / アプリ (user://game_data/<id>/data/database/) の
## 読み書き・ZIP 書き出し (Downloadフォルダ) ・ストレージからの ZIP 読み込みを担う共通ストレージ層。

const RES_ROOT_DIR := "res://resources/"
const DEFAULT_GAME_ID := "defaultgame"
const LEGACY_DEFAULT_GAME_ID := "default"
const DATA_SUBDIR := "data/"
const DATABASE_SUBDIR := "database/"
const MAP_SUBDIR := "map/"
const GRAPHICS_SUBDIR := "graphics/"
const AUDIOS_SUBDIR := "audios/"
const AUDIO_CATEGORY_BGM := "bgm"
const AUDIO_CATEGORY_BGS := "bgs"
const AUDIO_CATEGORY_ME := "me"
const AUDIO_CATEGORY_SE := "se"
const RTP_MAOU_AUDIOS_DIR := RES_ROOT_DIR + "rtp/maoudamasii/" + AUDIOS_SUBDIR
const RTP_KEMOPLE_AUDIOS_DIR := RES_ROOT_DIR + "rtp/kemople/" + AUDIOS_SUBDIR
const SOUNDFONT_PRIMARY_PATH := "res://soundfont/public_domain_benten.sf2"
const SOUNDFONT_FALLBACK_PATH := RES_ROOT_DIR + "soundfont/public_domain_benten.sf2"
const DATA_DATABASE_REL_DIR := DATA_SUBDIR + DATABASE_SUBDIR
const DATA_MAP_REL_DIR := DATA_SUBDIR + MAP_SUBDIR
const CHARACHIP_REL_DIR := GRAPHICS_SUBDIR + "charachip/"
const CHARAPIC_REL_DIR := GRAPHICS_SUBDIR + "charapic/"
const FACE_REL_DIR := GRAPHICS_SUBDIR + "face/"
const GAMEOVER_REL_DIR := GRAPHICS_SUBDIR + "gameover/"
const PICTURE_REL_DIR := GRAPHICS_SUBDIR + "picture/"
const MASK_REL_DIR := GRAPHICS_SUBDIR + "mask/"
const TILESET_REL_DIR := GRAPHICS_SUBDIR + "tileset/"
const AUTOTILE_REL_DIR := GRAPHICS_SUBDIR + "autotile/"
const ENEMY_REL_DIR := GRAPHICS_SUBDIR + "enemy/"
const BATTLEBACK1_REL_DIR := GRAPHICS_SUBDIR + "battleback1/"
const BATTLEBACK2_REL_DIR := GRAPHICS_SUBDIR + "battleback2/"
const BATTLEBACK3_REL_DIR := GRAPHICS_SUBDIR + "battleback3/"
const ICONS_REL_DIR := GRAPHICS_SUBDIR + "icon/"
const RTP_STANDARD_ICONS_DIR := RES_ROOT_DIR + "rtp/standard/" + ICONS_REL_DIR
const EFFECTS_REL_DIR := "effects/"
const RTP_STANDARD_EFFECTS_DIR := RES_ROOT_DIR + "rtp/standard/" + EFFECTS_REL_DIR
const WINDOW_REL_DIR := GRAPHICS_SUBDIR + "window/"
const RTP_STANDARD_WINDOW_DIR := RES_ROOT_DIR + "rtp/standard/" + WINDOW_REL_DIR
const DEFAULT_WINDOW_SKIN_PATH := RTP_STANDARD_WINDOW_DIR + "Window.png"
const RES_DIR := RES_ROOT_DIR + DEFAULT_GAME_ID + "/" + DATA_DATABASE_REL_DIR
const RES_MAP_DIR := RES_ROOT_DIR + DEFAULT_GAME_ID + "/" + DATA_MAP_REL_DIR
const LEGACY_USER_DIR := "user://databases/"
const GAME_DATA_ROOT := "user://game_data/"
const INDEX_PATH := "user://game_data_index.json"
const NOTPRODACT_REF_KEYWORD := "rtp/notprodact"

const DEFAULT_TILESET_FILE := "default_tileset.tres"
const PROTOTYPE_MAP_FILE := "prototype_map.tres"
const MAP_INDEX_FILE := "map_index.json"

const ELEMENT_DB_FILE := "element_database.tres"
const STATUS_DB_FILE := "status_effect_database.tres"
const TAG_CONDITION_DB_FILE := "tag_condition_database.tres"
const CONDITION_DB_FILE := "condition_database.tres"
const SKILL_DB_FILE := "skill_database.tres"
const EQUIPMENT_SLOT_DB_FILE := "equipment_slot_database.tres"
const EQUIPMENT_DB_FILE := "equipment_database.tres"
const BATTLER_DB_FILE := "battler_database.tres"
const ENEMY_TROOP_DB_FILE := "enemy_troop_database.tres"
const BATTLE_DIFFICULTY_DB_FILE := "battle_difficulty_database.tres"
const FLAG_NAME_DB_FILE := "flag_name_database.tres"
const INT_VAR_NAME_DB_FILE := "int_var_name_database.tres"
const FLOAT_VAR_NAME_DB_FILE := "float_var_name_database.tres"
const STRING_VAR_NAME_DB_FILE := "string_var_name_database.tres"
const STAFF_ROLL_DB_FILE := "staff_roll_database.tres"
const BGM_DB_FILE := "bgm_database.tres"
const BGS_DB_FILE := "bgs_database.tres"
const ME_DB_FILE := "me_database.tres"
const SE_DB_FILE := "se_database.tres"
const SYSTEM_DB_FILE := "game_system_database.tres"
const TILESET_DB_FILE := "tileset_database.tres"
const ICON_SET_DB_FILE := "icon_set_database.tres"
const FACE_GRAPHIC_DB_FILE := "face_graphic_database.tres"
const BATTLE_BACKGROUND_DB_FILE := "battle_background_database.tres"
const ANIMATION_SET_DB_FILE := "animation_set_database.tres"
const ANIMATION_PART_DB_FILE := "animation_part_database.tres"
const COMMON_EVENT_DB_FILE := "common_event_database.tres"
const LOCATION_DB_FILE := "location_database.tres"
const MASTERY_DB_FILE := "mastery_database.tres"
const JOB_DB_FILE := "job_database.tres"
const FORGED_EFFECT_DB_FILE := "forged_equipment_effect_database.tres"

const ALL_DB_FILES: Array[String] = [
	ELEMENT_DB_FILE,
	STATUS_DB_FILE,
	TAG_CONDITION_DB_FILE,
	CONDITION_DB_FILE,
	EQUIPMENT_SLOT_DB_FILE,
	EQUIPMENT_DB_FILE,
	SKILL_DB_FILE,
	BATTLER_DB_FILE,
	ENEMY_TROOP_DB_FILE,
	BATTLE_DIFFICULTY_DB_FILE,
	FLAG_NAME_DB_FILE,
	INT_VAR_NAME_DB_FILE,
	FLOAT_VAR_NAME_DB_FILE,
	STRING_VAR_NAME_DB_FILE,
	STAFF_ROLL_DB_FILE,
	BGM_DB_FILE,
	BGS_DB_FILE,
	ME_DB_FILE,
	SE_DB_FILE,
	SYSTEM_DB_FILE,
	TILESET_DB_FILE,
	ICON_SET_DB_FILE,
	FACE_GRAPHIC_DB_FILE,
	BATTLE_BACKGROUND_DB_FILE,
	ANIMATION_SET_DB_FILE,
	ANIMATION_PART_DB_FILE,
	COMMON_EVENT_DB_FILE,
	LOCATION_DB_FILE,
	MASTERY_DB_FILE,
	JOB_DB_FILE,
	FORGED_EFFECT_DB_FILE,
]


static func _resolve_game_id(game_id: String = "") -> String:
	return game_id if not game_id.is_empty() else get_active_game_id()


static func get_res_game_dir(game_id: String = "") -> String:
	return RES_ROOT_DIR + _resolve_game_id(game_id) + "/"


static func get_res_charachip_dir(game_id: String = "") -> String:
	return get_res_game_dir(game_id) + CHARACHIP_REL_DIR


static func get_res_tileset_dir(game_id: String = "") -> String:
	return get_res_game_dir(game_id) + TILESET_REL_DIR


static func get_res_autotile_dir(game_id: String = "") -> String:
	return get_res_game_dir(game_id) + AUTOTILE_REL_DIR


static func get_res_enemy_dir(game_id: String = "") -> String:
	return get_res_game_dir(game_id) + ENEMY_REL_DIR


static func get_res_charapic_dir(game_id: String = "") -> String:
	return get_res_game_dir(game_id) + CHARAPIC_REL_DIR


static func get_res_face_dir(game_id: String = "") -> String:
	return get_res_game_dir(game_id) + FACE_REL_DIR


static func get_res_gameover_dir(game_id: String = "") -> String:
	return get_res_game_dir(game_id) + GAMEOVER_REL_DIR


static func get_res_picture_dir(game_id: String = "") -> String:
	return get_res_game_dir(game_id) + PICTURE_REL_DIR


static func get_res_battleback_dir(layer_num: int, game_id: String = "") -> String:
	return get_res_game_dir(game_id) + (GRAPHICS_SUBDIR + "battleback%d/" % clampi(layer_num, 1, 3))


static func get_res_icons_dir(game_id: String = "") -> String:
	return get_res_game_dir(game_id) + ICONS_REL_DIR


static func get_res_window_dir(game_id: String = "") -> String:
	return get_res_game_dir(game_id) + WINDOW_REL_DIR


static func get_res_effects_dir(game_id: String = "") -> String:
	return get_res_game_dir(game_id) + EFFECTS_REL_DIR


static func get_user_effects_dir(game_id: String = "") -> String:
	return get_user_game_dir(_resolve_game_id(game_id)) + EFFECTS_REL_DIR


static func get_user_game_dir(game_id: String) -> String:
	return GAME_DATA_ROOT + game_id + "/"


static func get_user_charachip_dir(game_id: String = "") -> String:
	return get_user_game_dir(_resolve_game_id(game_id)) + CHARACHIP_REL_DIR


static func get_user_tileset_dir(game_id: String = "") -> String:
	return get_user_game_dir(_resolve_game_id(game_id)) + TILESET_REL_DIR


static func get_user_autotile_dir(game_id: String = "") -> String:
	return get_user_game_dir(_resolve_game_id(game_id)) + AUTOTILE_REL_DIR


static func get_user_enemy_dir(game_id: String = "") -> String:
	return get_user_game_dir(_resolve_game_id(game_id)) + ENEMY_REL_DIR


static func get_user_charapic_dir(game_id: String = "") -> String:
	return get_user_game_dir(_resolve_game_id(game_id)) + CHARAPIC_REL_DIR


static func get_user_face_dir(game_id: String = "") -> String:
	return get_user_game_dir(_resolve_game_id(game_id)) + FACE_REL_DIR


static func get_user_gameover_dir(game_id: String = "") -> String:
	return get_user_game_dir(_resolve_game_id(game_id)) + GAMEOVER_REL_DIR


static func get_user_picture_dir(game_id: String = "") -> String:
	return get_user_game_dir(_resolve_game_id(game_id)) + PICTURE_REL_DIR


static func get_user_battleback_dir(layer_num: int, game_id: String = "") -> String:
	return get_user_game_dir(_resolve_game_id(game_id)) + (GRAPHICS_SUBDIR + "battleback%d/" % clampi(layer_num, 1, 3))


static func get_user_icons_dir(game_id: String = "") -> String:
	return get_user_game_dir(_resolve_game_id(game_id)) + ICONS_REL_DIR


static func get_user_window_dir(game_id: String = "") -> String:
	return get_user_game_dir(_resolve_game_id(game_id)) + WINDOW_REL_DIR


static func get_rtp_audio_dir(category: String) -> String:
	match category:
		AUDIO_CATEGORY_BGM, AUDIO_CATEGORY_ME, AUDIO_CATEGORY_SE:
			return RTP_MAOU_AUDIOS_DIR + category + "/"
		_:
			# BGS は (プロジェクトフォルダ名)/audios/bgs のみを参照する
			return ""


static func get_rtp_audio_dirs(category: String) -> PackedStringArray:
	var dirs := PackedStringArray()
	match category:
		AUDIO_CATEGORY_BGM:
			dirs.push_back(RTP_MAOU_AUDIOS_DIR + category + "/")
			dirs.push_back(RTP_KEMOPLE_AUDIOS_DIR + category + "/")
		AUDIO_CATEGORY_ME, AUDIO_CATEGORY_SE:
			dirs.push_back(RTP_MAOU_AUDIOS_DIR + category + "/")
	return dirs


static func is_rtp_audio_path(audio_path: String) -> bool:
	var raw := audio_path.strip_edges()
	return raw.contains("rtp/maoudamasii") or raw.contains("rtp/kemople")


static func get_res_audio_dir(category: String, game_id: String = "") -> String:
	return get_res_game_dir(game_id) + AUDIOS_SUBDIR + category + "/"


static func get_user_audio_dir(category: String, game_id: String = "") -> String:
	return get_user_game_dir(_resolve_game_id(game_id)) + AUDIOS_SUBDIR + category + "/"


static func get_user_data_dir(game_id: String) -> String:
	return get_user_game_dir(game_id) + DATA_SUBDIR


static func get_user_database_dir(game_id: String) -> String:
	return get_user_game_dir(game_id) + DATA_DATABASE_REL_DIR


static func get_user_map_dir(game_id: String) -> String:
	return get_user_game_dir(game_id) + DATA_MAP_REL_DIR


static func _migrate_slot_database_files(game_id: String) -> void:
	var legacy_dir := get_user_game_dir(game_id)
	var target_dir := get_user_database_dir(game_id)
	for file_name: String in ALL_DB_FILES:
		var old_path := legacy_dir + file_name
		var new_path := target_dir + file_name
		if FileAccess.file_exists(old_path):
			DirAccess.make_dir_recursive_absolute(target_dir)
			if not FileAccess.file_exists(new_path):
				if DirAccess.copy_absolute(old_path, new_path) == OK:
					DirAccess.remove_absolute(old_path)
			else:
				DirAccess.remove_absolute(old_path)


static func _migrate_legacy_default_slot(index_data: Dictionary) -> bool:
	var changed := false
	var games: Array = index_data.get("games", [])
	var has_defaultgame := false
	var legacy_idx := -1
	for i in range(games.size()):
		var gid := str(games[i].get("id", ""))
		if gid == DEFAULT_GAME_ID:
			has_defaultgame = true
		elif gid == LEGACY_DEFAULT_GAME_ID:
			legacy_idx = i

	if legacy_idx >= 0 and not has_defaultgame:
		games[legacy_idx]["id"] = DEFAULT_GAME_ID
		index_data["games"] = games
		if str(index_data.get("active_id", "")) == LEGACY_DEFAULT_GAME_ID:
			index_data["active_id"] = DEFAULT_GAME_ID

		# 旧 user://game_data/default/ を user://game_data/defaultgame/data/database/ へ移行
		var old_slot_dir := get_user_game_dir(LEGACY_DEFAULT_GAME_ID)
		if DirAccess.dir_exists_absolute(old_slot_dir):
			var new_db_dir := get_user_database_dir(DEFAULT_GAME_ID)
			DirAccess.make_dir_recursive_absolute(new_db_dir)
			for file_name: String in ALL_DB_FILES:
				for candidate: String in [old_slot_dir + DATA_DATABASE_REL_DIR + file_name, old_slot_dir + file_name]:
					var dst_path := new_db_dir + file_name
					if FileAccess.file_exists(candidate) and not FileAccess.file_exists(dst_path):
						DirAccess.copy_absolute(candidate, dst_path)
			_remove_dir_recursive(old_slot_dir)
		changed = true

	# 全スロットについて旧直下配置 (user://game_data/<id>/*.tres) を data/database/ へ移行
	for g in games:
		var gid := str(g.get("id", ""))
		if not gid.is_empty():
			_migrate_slot_database_files(gid)

	return changed


static func _remove_dir_recursive(dir_path: String) -> void:
	var normalized := dir_path.trim_suffix("/")
	if not DirAccess.dir_exists_absolute(normalized):
		return
	var dir := DirAccess.open(normalized)
	if dir != null:
		dir.include_hidden = true
		dir.include_navigational = false
		dir.list_dir_begin()
		var fname := dir.get_next()
		while not fname.is_empty():
			var full_path := normalized + "/" + fname
			if dir.current_is_dir():
				_remove_dir_recursive(full_path)
			else:
				DirAccess.remove_absolute(full_path)
			fname = dir.get_next()
		dir.list_dir_end()
	DirAccess.remove_absolute(normalized)


static func _ensure_initialized() -> void:
	DirAccess.make_dir_recursive_absolute(GAME_DATA_ROOT)
	if FileAccess.file_exists(INDEX_PATH):
		return

	var initial_index := {
		"active_id": DEFAULT_GAME_ID,
		"games": [
			{
				"id": DEFAULT_GAME_ID,
				"name": "標準データ (Default)",
				"updated_at": Time.get_datetime_string_from_system(false, true),
			}
		],
	}
	_write_index(initial_index)

	# 旧バージョンの user://databases/ があれば defaultgame/data/database/ スロットへ移行する
	if DirAccess.dir_exists_absolute(LEGACY_USER_DIR):
		var target_dir := get_user_database_dir(DEFAULT_GAME_ID)
		DirAccess.make_dir_recursive_absolute(target_dir)
		for file_name: String in ALL_DB_FILES:
			var old_path: String = LEGACY_USER_DIR + file_name
			var new_path: String = target_dir + file_name
			if FileAccess.file_exists(old_path) and not FileAccess.file_exists(new_path):
				DirAccess.copy_absolute(old_path, new_path)


static func _read_index() -> Dictionary:
	_ensure_initialized()
	var file := FileAccess.open(INDEX_PATH, FileAccess.READ)
	if file == null:
		return {
			"active_id": DEFAULT_GAME_ID,
			"games": [{ "id": DEFAULT_GAME_ID, "name": "標準データ (Default)", "updated_at": "" }],
		}
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return {
			"active_id": DEFAULT_GAME_ID,
			"games": [{ "id": DEFAULT_GAME_ID, "name": "標準データ (Default)", "updated_at": "" }],
		}
	var games: Array = parsed.get("games", [])
	if games.is_empty():
		games.append({ "id": DEFAULT_GAME_ID, "name": "標準データ (Default)", "updated_at": "" })
		parsed["games"] = games
	if str(parsed.get("active_id", "")).is_empty():
		parsed["active_id"] = str(games[0].get("id", DEFAULT_GAME_ID))
	if _migrate_legacy_default_slot(parsed):
		_write_index(parsed)
	return parsed


static func _write_index(index_data: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(GAME_DATA_ROOT)
	var file := FileAccess.open(INDEX_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(index_data, "\t"))
		file.close()


static func list_game_profiles() -> Array:
	var idx := _read_index()
	var games: Array = idx.get("games", [])
	return games.duplicate(true)


static func get_active_game_id() -> String:
	var idx := _read_index()
	return str(idx.get("active_id", DEFAULT_GAME_ID))


static func get_active_game_name() -> String:
	var active_id := get_active_game_id()
	for g in list_game_profiles():
		if str(g.get("id", "")) == active_id:
			return str(g.get("name", active_id))
	return active_id


static func set_active_game_id(game_id: String) -> bool:
	var idx := _read_index()
	var games: Array = idx.get("games", [])
	for g in games:
		if str(g.get("id", "")) == game_id:
			idx["active_id"] = game_id
			_write_index(idx)
			return true
	return false


static func is_valid_folder_name(folder_name: String) -> bool:
	if folder_name.is_empty():
		return false
	for i in range(folder_name.length()):
		var c := folder_name[i]
		var is_lower := (c >= "a" and c <= "z")
		var is_upper := (c >= "A" and c <= "Z")
		var is_digit := (c >= "0" and c <= "9")
		if not (is_lower or is_upper or is_digit):
			return false
	return true


static func is_folder_name_taken(folder_name: String, exclude_game_id: String = "") -> bool:
	var lowered := folder_name.to_lower()
	var exclude_lowered := exclude_game_id.to_lower()
	for g in list_game_profiles():
		var gid := str(g.get("id", ""))
		if not exclude_game_id.is_empty() and gid == exclude_game_id:
			continue
		if gid.to_lower() == lowered:
			return true
	if exclude_game_id.is_empty() or lowered != exclude_lowered:
		if DirAccess.dir_exists_absolute(GAME_DATA_ROOT + folder_name):
			return true
	if DirAccess.dir_exists_absolute(RES_ROOT_DIR + folder_name):
		return true
	return false


static func validate_new_folder_name(folder_name: String, exclude_game_id: String = "") -> Dictionary:
	var trimmed := folder_name.strip_edges()
	if trimmed.is_empty():
		return { "ok": false, "error": "フォルダ名を入力してください。" }
	if trimmed != folder_name:
		return { "ok": false, "error": "フォルダ名の前後に空白を含めることはできません。" }
	if not is_valid_folder_name(folder_name):
		return { "ok": false, "error": "フォルダ名は半角英数（A-Z, a-z, 0-9）のみ使用できます。" }
	if is_folder_name_taken(folder_name, exclude_game_id):
		return { "ok": false, "error": "同じフォルダ名（大文字・小文字違いを含む）が既に存在します。" }
	return { "ok": true, "error": "" }


static func generate_default_folder_name() -> String:
	var counter := maxi(2, list_game_profiles().size() + 1)
	var candidate := "game%d" % counter
	while is_folder_name_taken(candidate):
		counter += 1
		candidate = "game%d" % counter
	return candidate


static func _sanitize_id(raw_name: String) -> String:
	var base := raw_name.strip_edges().to_lower()
	var out := ""
	for i in range(base.length()):
		var c := base[i]
		if (c >= "a" and c <= "z") or (c >= "0" and c <= "9"):
			out += c
	if out.is_empty():
		out = "game"
	return out


static func _generate_unique_game_id(preferred_name: String) -> String:
	var base := _sanitize_id(preferred_name)
	var candidate := base
	var counter := 2
	while is_folder_name_taken(candidate):
		candidate = "%s%d" % [base, counter]
		counter += 1
	return candidate


static func _create_empty_database(file_name: String) -> Resource:
	match file_name:
		ELEMENT_DB_FILE:
			return ElementDatabase.new()
		STATUS_DB_FILE:
			return StatusEffectDatabase.new()
		TAG_CONDITION_DB_FILE:
			return TagConditionDatabase.new()
		CONDITION_DB_FILE:
			return ConditionDatabase.new()
		EQUIPMENT_SLOT_DB_FILE:
			return EquipmentSlotDatabase.new()
		EQUIPMENT_DB_FILE:
			return EquipmentDatabase.new()
		SKILL_DB_FILE:
			return SkillDatabase.new()
		BATTLER_DB_FILE:
			return BattlerDatabase.new()
		ENEMY_TROOP_DB_FILE:
			return EnemyTroopDatabase.new()
		BATTLE_DIFFICULTY_DB_FILE:
			return BattleDifficultyDatabase.new()
		FLAG_NAME_DB_FILE:
			return FlagNameDatabase.new()
		INT_VAR_NAME_DB_FILE:
			return IntVarNameDatabase.new()
		FLOAT_VAR_NAME_DB_FILE:
			return FloatVarNameDatabase.new()
		STRING_VAR_NAME_DB_FILE:
			return StringVarNameDatabase.new()
		STAFF_ROLL_DB_FILE:
			return StaffRollDatabase.new()
		BGM_DB_FILE, BGS_DB_FILE, ME_DB_FILE, SE_DB_FILE:
			return AudioDatabase.new()
		SYSTEM_DB_FILE:
			return GameSystemDatabase.new()
		TILESET_DB_FILE:
			var tdb := TilesetDatabase.new()
			tdb.ensure_valid_entries()
			return tdb
		ICON_SET_DB_FILE:
			return IconSetDatabase.new()
		FACE_GRAPHIC_DB_FILE:
			return FaceGraphicDatabase.new()
		BATTLE_BACKGROUND_DB_FILE:
			return BattleBackgroundDatabase.new()
		ANIMATION_SET_DB_FILE:
			return AnimationSetDatabase.new()
		ANIMATION_PART_DB_FILE:
			return AnimationPartDatabase.new()
		COMMON_EVENT_DB_FILE:
			return CommonEventDatabase.new()
		LOCATION_DB_FILE:
			return LocationDatabase.new()
		MASTERY_DB_FILE:
			return MasteryDatabase.new()
		JOB_DB_FILE:
			return JobDatabase.new()
		FORGED_EFFECT_DB_FILE:
			return ForgedEquipmentEffectDatabase.new()
	return null


static func get_game_name_by_id(game_id: String) -> String:
	for g in list_game_profiles():
		if str(g.get("id", "")) == game_id:
			return str(g.get("name", game_id))
	return game_id


static func create_game_profile_with_result(
		display_name: String,
		folder_name: String = "",
		copy_from_id: String = "",
		create_empty: bool = false) -> Dictionary:
	var clean_name := display_name.strip_edges()
	if clean_name.is_empty():
		clean_name = "新規ゲームデータ"

	if not create_empty and not copy_from_id.is_empty():
		var src_ver_check := check_game_profile_version_compatible(copy_from_id)
		if not bool(src_ver_check.get("ok", true)):
			return src_ver_check

	var new_id := ""
	if not folder_name.is_empty():
		var validation := validate_new_folder_name(folder_name)
		if not validation.get("ok", false):
			return { "ok": false, "error": str(validation.get("error", "フォルダ名が不正です。")) }
		new_id = folder_name
	else:
		new_id = _generate_unique_game_id(clean_name)

	var new_dir := get_user_database_dir(new_id)
	var mk_err := DirAccess.make_dir_recursive_absolute(new_dir)
	if mk_err != OK and mk_err != ERR_ALREADY_EXISTS:
		return { "ok": false, "error": "フォルダを作成できませんでした (Error %d): %s" % [mk_err, new_dir] }

	# 作成元の決定:
	# - create_empty == true: 全9データベースを空の新規インスタンスで初期化
	# - copy_from_id 非空: 指定された既存スロットから複製
	# - copy_from_id 空: 標準テンプレート (res://resources/defaultgame/data/database/) から複製
	for file_name: String in ALL_DB_FILES:
		var dst_path: String = new_dir + file_name
		var out_res: Resource = null
		if create_empty:
			out_res = _create_empty_database(file_name)
		else:
			var src_path: String = RES_DIR + file_name
			if not copy_from_id.is_empty():
				var candidate := get_load_path_for(copy_from_id, file_name)
				if FileAccess.file_exists(candidate) or ResourceLoader.exists(candidate):
					src_path = candidate
			var res := ResourceLoader.load(src_path, "", ResourceLoader.CACHE_MODE_REPLACE)
			if res != null:
				out_res = res.duplicate(true)
			else:
				out_res = _create_empty_database(file_name)

		if out_res != null:
			if file_name == SYSTEM_DB_FILE and out_res is GameSystemDatabase:
				(out_res as GameSystemDatabase).game_name = clean_name
			ResourceSaver.save(out_res, dst_path)

	# マップ用ファイル (tileset / prototype_map) も存在すれば新スロットへ複製
	var new_map_dir := get_user_map_dir(new_id)
	DirAccess.make_dir_recursive_absolute(new_map_dir)
	# ゲーム固有のキャラチップ・タイルセット・オートタイル・敵画像配置フォルダも用意
	DirAccess.make_dir_recursive_absolute(get_user_charachip_dir(new_id))
	DirAccess.make_dir_recursive_absolute(get_user_tileset_dir(new_id))
	DirAccess.make_dir_recursive_absolute(get_user_autotile_dir(new_id))
	DirAccess.make_dir_recursive_absolute(get_user_enemy_dir(new_id))
	DirAccess.make_dir_recursive_absolute(get_user_charapic_dir(new_id))
	DirAccess.make_dir_recursive_absolute(get_user_face_dir(new_id))
	DirAccess.make_dir_recursive_absolute(get_user_gameover_dir(new_id))
	DirAccess.make_dir_recursive_absolute(get_user_battleback_dir(1, new_id))
	DirAccess.make_dir_recursive_absolute(get_user_battleback_dir(2, new_id))
	DirAccess.make_dir_recursive_absolute(get_user_battleback_dir(3, new_id))
	DirAccess.make_dir_recursive_absolute(get_user_icons_dir(new_id))
	DirAccess.make_dir_recursive_absolute(get_user_window_dir(new_id))
	for audio_cat: String in [AUDIO_CATEGORY_BGM, AUDIO_CATEGORY_BGS, AUDIO_CATEGORY_ME, AUDIO_CATEGORY_SE]:
		DirAccess.make_dir_recursive_absolute(get_user_audio_dir(audio_cat, new_id))
	if not create_empty:
		for map_file: String in [DEFAULT_TILESET_FILE, PROTOTYPE_MAP_FILE]:
			var map_src := RES_MAP_DIR + map_file
			if not copy_from_id.is_empty():
				var map_cand := get_map_load_path_for(copy_from_id, map_file)
				if FileAccess.file_exists(map_cand) or ResourceLoader.exists(map_cand):
					map_src = map_cand
			if FileAccess.file_exists(map_src) or ResourceLoader.exists(map_src):
				var mres := ResourceLoader.load(map_src, "", ResourceLoader.CACHE_MODE_REPLACE)
				if mres != null:
					ResourceSaver.save(mres.duplicate(true), new_map_dir + map_file)

	var idx := _read_index()
	var games: Array = idx.get("games", [])
	games.append({
		"id": new_id,
		"name": clean_name,
		"updated_at": Time.get_datetime_string_from_system(false, true),
		"app_version": AppVersion.DISPLAY_VERSION,
		"app_identifier_version": AppVersion.IDENTIFIER_VERSION,
	})
	idx["games"] = games
	idx["active_id"] = new_id
	_write_index(idx)
	return { "ok": true, "id": new_id, "name": clean_name }


static func create_game_profile(
		display_name: String,
		copy_from_id: String = "",
		create_empty: bool = false,
		folder_name: String = "") -> String:
	var res := create_game_profile_with_result(display_name, folder_name, copy_from_id, create_empty)
	if res.get("ok", false):
		return str(res.get("id", ""))
	return ""


static func rename_game_profile_full(
		game_id: String,
		new_name: String,
		new_folder_name: String = "",
		sync_system_db: bool = true) -> Dictionary:
	var clean_name := new_name.strip_edges()
	if clean_name.is_empty():
		return { "ok": false, "error": "ゲーム名を入力してください。" }

	if sync_system_db:
		var ver_check := check_game_profile_version_compatible(game_id)
		if not bool(ver_check.get("ok", true)):
			return ver_check

	var idx := _read_index()
	var games: Array = idx.get("games", [])
	var target_idx := -1
	for i in range(games.size()):
		if str(games[i].get("id", "")) == game_id:
			target_idx = i
			break
	if target_idx < 0:
		return { "ok": false, "error": "対象のゲームデータが見つかりません。" }

	var target_id := game_id
	var folder_changed := false
	if not new_folder_name.is_empty() and new_folder_name != game_id:
		if game_id == DEFAULT_GAME_ID:
			return { "ok": false, "error": "標準データ (%s) のフォルダ名は変更できません。" % DEFAULT_GAME_ID }
		var check := validate_new_folder_name(new_folder_name, game_id)
		if not check.get("ok", false):
			return { "ok": false, "error": str(check.get("error", "フォルダ名が不正です。")) }

		var old_dir := get_user_game_dir(game_id).trim_suffix("/")
		var new_dir := get_user_game_dir(new_folder_name).trim_suffix("/")
		if DirAccess.dir_exists_absolute(old_dir):
			var ren_err := OK
			if old_dir.to_lower() == new_dir.to_lower():
				var tmp_dir := old_dir + "__renaming_tmp"
				while DirAccess.dir_exists_absolute(tmp_dir):
					tmp_dir += "_"
				ren_err = DirAccess.rename_absolute(old_dir, tmp_dir)
				if ren_err == OK:
					ren_err = DirAccess.rename_absolute(tmp_dir, new_dir)
					if ren_err != OK:
						DirAccess.rename_absolute(tmp_dir, old_dir)
			else:
				ren_err = DirAccess.rename_absolute(old_dir, new_dir)
			if ren_err != OK:
				return { "ok": false, "error": "フォルダ名の変更に失敗しました (Error %d)。" % ren_err }
		else:
			DirAccess.make_dir_recursive_absolute(get_user_database_dir(new_folder_name))

		target_id = new_folder_name
		folder_changed = true

	games[target_idx]["id"] = target_id
	games[target_idx]["name"] = clean_name
	games[target_idx]["updated_at"] = Time.get_datetime_string_from_system(false, true)
	idx["games"] = games
	if str(idx.get("active_id", "")) == game_id:
		idx["active_id"] = target_id
	_write_index(idx)

	if sync_system_db:
		var load_path := get_load_path_for(target_id, SYSTEM_DB_FILE)
		var sys_db: GameSystemDatabase = null
		if ResourceLoader.exists(load_path) or FileAccess.file_exists(load_path):
			sys_db = ResourceLoader.load(load_path, "", ResourceLoader.CACHE_MODE_REPLACE) as GameSystemDatabase
		if sys_db == null:
			sys_db = GameSystemDatabase.new()
		else:
			sys_db = sys_db.duplicate(true) as GameSystemDatabase
		if sys_db != null:
			sys_db.game_name = clean_name
			var save_path := get_save_path_for(target_id, SYSTEM_DB_FILE)
			if not is_using_res_master(target_id):
				DirAccess.make_dir_recursive_absolute(save_path.get_base_dir())
			ResourceSaver.save(sys_db, save_path)

	return {
		"ok": true,
		"id": target_id,
		"name": clean_name,
		"folder_changed": folder_changed,
	}


static func rename_game_profile(game_id: String, new_name: String, sync_system_db: bool = true) -> bool:
	var res := rename_game_profile_full(game_id, new_name, "", sync_system_db)
	return bool(res.get("ok", false))


static func get_delete_block_reason(game_id: String = "") -> String:
	var gid := game_id if not game_id.is_empty() else get_active_game_id()
	if gid == DEFAULT_GAME_ID:
		return "標準データ (%s) は削除できません。" % DEFAULT_GAME_ID
	if list_game_profiles().size() <= 1:
		return "ゲームデータが1つだけのため削除できません。新規作成後に削除できます。"
	return ""


static func can_delete_game_profile(game_id: String = "") -> bool:
	return get_delete_block_reason(game_id).is_empty()


static func delete_game_profile(game_id: String) -> bool:
	if game_id == DEFAULT_GAME_ID:
		return false
	var idx := _read_index()
	var games: Array = idx.get("games", [])
	if games.size() <= 1:
		return false
	var removed := false
	var next_games: Array = []
	for g in games:
		if str(g.get("id", "")) == game_id:
			removed = true
		else:
			next_games.append(g)
	if not removed:
		return false

	# スロットディレクトリ配下を再帰削除
	_remove_dir_recursive(get_user_game_dir(game_id))

	idx["games"] = next_games
	if str(idx.get("active_id", "")) == game_id:
		idx["active_id"] = str(next_games[0].get("id", DEFAULT_GAME_ID))
	_write_index(idx)
	return true


static func is_using_res_master(game_id: String = "") -> bool:
	if BuildMode.is_player_runtime_build():
		return false
	var gid := game_id if not game_id.is_empty() else get_active_game_id()
	# Godot エディタ実行中かつ「標準データ (defaultgame)」を選択している場合のみ、プロジェクト直下の res://resources/defaultgame/data/database/ を直接編集する
	return OS.has_feature("editor") and gid == DEFAULT_GAME_ID


static func is_using_user_storage() -> bool:
	return not is_using_res_master()


static func get_storage_display_path() -> String:
	var gid := get_active_game_id()
	if is_using_res_master(gid):
		return RES_DIR + " [%s]" % get_active_game_name()
	return "%s [%s]" % [get_user_database_dir(gid), get_active_game_name()]


static func get_save_path_for(game_id: String, file_name: String) -> String:
	if is_using_res_master(game_id):
		return RES_DIR + file_name
	return get_user_database_dir(game_id) + file_name


static func get_load_path_for(game_id: String, file_name: String) -> String:
	if is_using_res_master(game_id):
		return RES_DIR + file_name
	var user_path := get_user_database_dir(game_id) + file_name
	if FileAccess.file_exists(user_path):
		return user_path
	var legacy_user_path := get_user_game_dir(game_id) + file_name
	if FileAccess.file_exists(legacy_user_path):
		return legacy_user_path
	return RES_DIR + file_name


static func get_save_path(file_name: String) -> String:
	return get_save_path_for(get_active_game_id(), file_name)


static func get_load_path(file_name: String) -> String:
	return get_load_path_for(get_active_game_id(), file_name)


static func load_database(file_name: String) -> Resource:
	if VirtualGameDataLoader.is_active():
		var vres := VirtualGameDataLoader.load_resource(DATA_DATABASE_REL_DIR + file_name)
		if vres != null:
			return vres
	var path := get_load_path(file_name)
	path = VirtualGameDataLoader.ensure_tres_file_migrated(path)
	if ResourceLoader.exists(path) or FileAccess.file_exists(path):
		var res := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_REPLACE)
		if res != null:
			return res
	return null


static func save_database(res: Resource, file_name: String) -> Error:
	if res == null:
		return ERR_INVALID_PARAMETER
	var gid := get_active_game_id()
	if not is_using_res_master(gid):
		var slot_db_dir := get_user_database_dir(gid)
		var mk_err := DirAccess.make_dir_recursive_absolute(slot_db_dir)
		if mk_err != OK and mk_err != ERR_ALREADY_EXISTS:
			return mk_err
	var save_path := get_save_path_for(gid, file_name)
	var err := ResourceSaver.save(res, save_path)
	if err == OK:
		_touch_updated_at(gid)
	return err


static func _touch_updated_at(game_id: String) -> void:
	var idx := _read_index()
	var games: Array = idx.get("games", [])
	for i in range(games.size()):
		if str(games[i].get("id", "")) == game_id:
			games[i]["updated_at"] = Time.get_datetime_string_from_system(false, true)
			games[i]["app_version"] = AppVersion.DISPLAY_VERSION
			games[i]["app_identifier_version"] = AppVersion.IDENTIFIER_VERSION
			idx["games"] = games
			_write_index(idx)
			return


## ローカルに保存されたゲームデータプロファイルが現在のアプリバージョンで読み込み可能かを判定する。
## 未来バージョンで作成・保存されたデータのみブロックし、古いバージョンや未記録データ（旧形式）は許可する。
static func check_game_profile_version_compatible(game_id: String = "") -> Dictionary:
	var gid := _resolve_game_id(game_id)
	var idx := _read_index()
	var games: Array = idx.get("games", [])
	for g in games:
		if str(g.get("id", "")) == gid:
			var entry_id_ver := str(g.get("app_identifier_version", "")).strip_edges()
			var entry_disp_ver := str(g.get("app_version", "")).strip_edges()
			var res := check_app_version_compatible(entry_id_ver, entry_disp_ver)
			if not bool(res.get("ok", true)):
				return res
			break
	# プロファイルフォルダ直下に manifest.json が配置されている場合も併せて確認する
	if not is_using_res_master(gid):
		var manifest_path := get_user_game_dir(gid) + "manifest.json"
		if FileAccess.file_exists(manifest_path):
			var mf := FileAccess.open(manifest_path, FileAccess.READ)
			if mf != null:
				var parsed: Variant = JSON.parse_string(mf.get_as_text())
				mf.close()
				if typeof(parsed) == TYPE_DICTIONARY:
					var d: Dictionary = parsed
					var m_id_ver := str(d.get("app_identifier_version", "")).strip_edges()
					var m_disp_ver := str(d.get("app_version", "")).strip_edges()
					var m_res := check_app_version_compatible(m_id_ver, m_disp_ver)
					if not bool(m_res.get("ok", true)):
						return m_res
	return { "ok": true, "version_blocked": false, "error": "" }


static func reset_user_databases() -> void:
	var gid := get_active_game_id()
	if is_using_res_master(gid):
		return
	for target_dir: String in [get_user_database_dir(gid), get_user_game_dir(gid)]:
		var dir := DirAccess.open(target_dir)
		if dir == null:
			continue
		for file_name: String in ALL_DB_FILES:
			if dir.file_exists(file_name):
				dir.remove(file_name)


static func get_downloads_dir() -> String:
	var dl := OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)
	if dl.is_empty():
		return OS.get_user_data_dir()
	return dl


static func build_suggested_export_filename() -> String:
	var safe_name := _sanitize_id(get_active_game_id())
	var dt := Time.get_datetime_dict_from_system()
	return "MrHRPG_%s_%04d%02d%02d_%02d%02d%02d.zip" % [
		safe_name,
		int(dt["year"]),
		int(dt["month"]),
		int(dt["day"]),
		int(dt["hour"]),
		int(dt["minute"]),
		int(dt["second"]),
	]


## 現在のゲームデータ（または指定リソース群）を ZIP ファイルとして書き出す
static func export_to_zip(zip_path: String, in_memory_dbs: Dictionary = {}) -> Dictionary:
	if zip_path.is_empty():
		return { "ok": false, "error": "書き出し先パスが空です。" }
	var ver_check := check_game_profile_version_compatible()
	if not bool(ver_check.get("ok", true)):
		return ver_check

	var parent_dir := zip_path.get_base_dir()
	if not parent_dir.is_empty():
		DirAccess.make_dir_recursive_absolute(parent_dir)

	var packer := ZIPPacker.new()
	var open_err := packer.open(zip_path)
	if open_err != OK:
		return {
			"ok": false,
			"error": "ファイルを作成できませんでした (Error %d): %s" % [open_err, zip_path],
			"error_code": open_err,
		}

	var zip_db_files: Array = []
	for file_name: String in ALL_DB_FILES:
		zip_db_files.append(DATA_DATABASE_REL_DIR + file_name)

	var sys_db_for_manifest: GameSystemDatabase = in_memory_dbs.get(SYSTEM_DB_FILE, null) as GameSystemDatabase
	if sys_db_for_manifest == null:
		sys_db_for_manifest = load_database(SYSTEM_DB_FILE) as GameSystemDatabase
	var manifest := {
		"format": "mr_hrpg_database_pack",
		"version": 2,
		"app_name": AppVersion.APP_NAME,
		"app_version": AppVersion.DISPLAY_VERSION,
		"app_identifier_version": AppVersion.IDENTIFIER_VERSION,
		"game_id": get_active_game_id(),
		"game_name": get_active_game_name(),
		"game_version_display": sys_db_for_manifest.format_game_version_string() if sys_db_for_manifest != null and sys_db_for_manifest.has_method("format_game_version_string") else "",
		"game_version_id": int(sys_db_for_manifest.game_version_id) if sys_db_for_manifest != null else 0,
		"exported_at": Time.get_datetime_string_from_system(false, true),
		"database_dir": DATA_DATABASE_REL_DIR,
		"files": zip_db_files,
	}
	packer.start_file("manifest.json")
	packer.write_file(JSON.stringify(manifest, "\t").to_utf8_buffer())
	packer.close_file()

	var temp_dir := "user://tmp_export/"
	DirAccess.make_dir_recursive_absolute(temp_dir)

	for file_name: String in ALL_DB_FILES:
		var bytes := PackedByteArray()
		if in_memory_dbs.has(file_name) and in_memory_dbs[file_name] != null:
			var db_res: Resource = in_memory_dbs[file_name] as Resource
			var tmp_file: String = temp_dir + file_name
			if db_res != null and ResourceSaver.save(db_res, tmp_file) == OK:
				bytes = FileAccess.get_file_as_bytes(tmp_file)
				DirAccess.remove_absolute(tmp_file)
		if bytes.is_empty():
			var load_path := get_load_path(file_name)
			if FileAccess.file_exists(load_path):
				bytes = FileAccess.get_file_as_bytes(load_path)
			else:
				var res := ResourceLoader.load(load_path, "", ResourceLoader.CACHE_MODE_REPLACE)
				if res != null:
					var tmp_file2: String = temp_dir + file_name
					if ResourceSaver.save(res, tmp_file2) == OK:
						bytes = FileAccess.get_file_as_bytes(tmp_file2)
						DirAccess.remove_absolute(tmp_file2)

		if not bytes.is_empty():
			packer.start_file(DATA_DATABASE_REL_DIR + file_name)
			packer.write_file(bytes)
			packer.close_file()

	packer.close()
	return { "ok": true, "path": zip_path }


## データのアプリ識別バージョンが現在のアプリバージョン以下（互換あり）か判定する。
## 未来バージョンのゲームデータ読み込みによる設定消失・エラーを防止するため、未来バージョンのみ拒否する。
static func check_app_version_compatible(data_app_identifier_version: String, data_app_display_version: String = "") -> Dictionary:
	var target_id := data_app_identifier_version.strip_edges()
	var target_label := data_app_display_version.strip_edges()
	var is_future := false
	if not target_id.is_empty():
		var parsed_id := AppVersion.parse_identifier_parts(target_id)
		if not parsed_id.is_empty() and AppVersion.compare_identifier_versions(target_id, AppVersion.IDENTIFIER_VERSION) > 0:
			is_future = true
	elif not target_label.is_empty():
		# 識別バージョン未記載で表示バージョンのみある場合は、同じ桁体系の DISPLAY_VERSION 同士で比較する
		var parsed_disp := AppVersion.parse_identifier_parts(target_label)
		if not parsed_disp.is_empty() and AppVersion.compare_identifier_versions(target_label, AppVersion.DISPLAY_VERSION) > 0:
			is_future = true
	else:
		return { "ok": true }

	if is_future:
		if target_label.is_empty():
			target_label = target_id
		var shown_id := target_id if not target_id.is_empty() else target_label
		return {
			"ok": false,
			"version_blocked": true,
			"error": "このゲームデータは現在のバージョン（%s / ID: %s）より新しいバージョン（%s / ID: %s）で作成されているため読み込めません。最新のアプリへ更新してください。" % [
				AppVersion.DISPLAY_VERSION,
				AppVersion.IDENTIFIER_VERSION,
				target_label,
				shown_id,
			],
		}
	return { "ok": true }


## ストレージ内の ZIP ファイルからゲームデータを読み込む
## as_new_profile == true の場合は新しい共存スロットを作成して読み込み、false の場合は現在のスロットへ上書きする
static func import_from_zip(zip_path: String, as_new_profile: bool = true) -> Dictionary:
	if not FileAccess.file_exists(zip_path):
		return { "ok": false, "error": "指定されたファイルが見つかりません: " + zip_path }

	var reader := ZIPReader.new()
	var open_err := reader.open(zip_path)
	if open_err != OK:
		return { "ok": false, "error": "ZIPファイルを開けませんでした (Error %d)" % open_err }

	var imported_name := zip_path.get_file().get_basename()
	var imported_app_version := ""
	var imported_app_identifier_version := ""
	if reader.file_exists("manifest.json"):
		var m_bytes := reader.read_file("manifest.json")
		var m_parsed = JSON.parse_string(m_bytes.get_string_from_utf8())
		if typeof(m_parsed) == TYPE_DICTIONARY:
			if not str(m_parsed.get("game_name", "")).is_empty():
				imported_name = str(m_parsed.get("game_name"))
			imported_app_version = str(m_parsed.get("app_version", ""))
			imported_app_identifier_version = str(m_parsed.get("app_identifier_version", ""))

	# 未来バージョンのゲームデータ読み込みをガード（古いバージョン・未記載データは通常通り読み込み許可）
	var ver_check := check_app_version_compatible(imported_app_identifier_version, imported_app_version)
	if not bool(ver_check.get("ok", false)):
		reader.close()
		return ver_check

	# 新構造 (data/database/<file_name>) を優先し、旧構造 (ZIP直下 <file_name>) も互換読込する
	var found_zip_paths: Dictionary = {}
	for file_name: String in ALL_DB_FILES:
		var nested_zip_path: String = DATA_DATABASE_REL_DIR + file_name
		if reader.file_exists(nested_zip_path):
			found_zip_paths[file_name] = nested_zip_path
		elif reader.file_exists(file_name):
			found_zip_paths[file_name] = file_name

	if found_zip_paths.is_empty():
		reader.close()
		return { "ok": false, "error": "有効なデータベースファイル (.tres) が ZIP 内に含まれていません。" }

	var target_id := get_active_game_id()
	if as_new_profile:
		target_id = create_game_profile(imported_name, "")
		if target_id.is_empty():
			reader.close()
			return { "ok": false, "error": "新しいゲームデータプロファイルの作成に失敗しました。" }
	else:
		# 上書きインポート時、対象フォルダ直下に古い manifest.json が残っているとバージョン不整合を起こすため削除する
		if not is_using_res_master(target_id):
			var stale_manifest := get_user_game_dir(target_id) + "manifest.json"
			if FileAccess.file_exists(stale_manifest):
				DirAccess.remove_absolute(stale_manifest)

	for file_name: String in found_zip_paths.keys():
		var bytes := reader.read_file(str(found_zip_paths[file_name]))
		var dst_path := get_save_path_for(target_id, file_name)
		var dst_dir := dst_path.get_base_dir()
		if not dst_dir.is_empty() and not is_using_res_master(target_id):
			DirAccess.make_dir_recursive_absolute(dst_dir)
		var f := FileAccess.open(dst_path, FileAccess.WRITE)
		if f != null:
			f.store_buffer(bytes)
			f.close()
			# ResourceLoader のキャッシュを更新
			ResourceLoader.load(dst_path, "", ResourceLoader.CACHE_MODE_REPLACE)

	reader.close()

	# インポートされたシステムDBとプロファイル名の整合を取る
	var sys_path := get_load_path_for(target_id, SYSTEM_DB_FILE)
	var sys_db := ResourceLoader.load(sys_path, "", ResourceLoader.CACHE_MODE_REPLACE) as GameSystemDatabase
	if sys_db != null:
		var db_game_name := sys_db.game_name.strip_edges()
		if db_game_name.is_empty():
			sys_db.game_name = imported_name
			ResourceSaver.save(sys_db, get_save_path_for(target_id, SYSTEM_DB_FILE))
		else:
			imported_name = db_game_name
			rename_game_profile(target_id, db_game_name, false)

	_touch_updated_at(target_id)
	return {
		"ok": true,
		"game_id": target_id,
		"game_name": imported_name,
		"file_count": found_zip_paths.size(),
		"app_version": imported_app_version,
		"app_identifier_version": imported_app_identifier_version,
	}


static func list_zip_files_in_downloads() -> PackedStringArray:
	var result := PackedStringArray()
	var dl_dir := get_downloads_dir()
	var dir := DirAccess.open(dl_dir)
	if dir == null:
		return result
	dir.list_dir_begin()
	var fname := dir.get_next()
	while not fname.is_empty():
		if not dir.current_is_dir() and fname.to_lower().ends_with(".zip"):
			result.push_back(dl_dir.path_join(fname))
		fname = dir.get_next()
	dir.list_dir_end()
	result.sort()
	result.reverse()
	return result


static func load_face_graphic_database() -> FaceGraphicDatabase:
	var db := load_database(FACE_GRAPHIC_DB_FILE) as FaceGraphicDatabase
	if db == null:
		db = FaceGraphicDatabase.new()
	return db


static func load_battle_background_database() -> BattleBackgroundDatabase:
	var db := load_database(BATTLE_BACKGROUND_DB_FILE) as BattleBackgroundDatabase
	if db == null:
		db = BattleBackgroundDatabase.new()
	return db


static func load_location_database() -> LocationDatabase:
	var db := load_database(LOCATION_DB_FILE) as LocationDatabase
	if db == null:
		db = LocationDatabase.new()
	return db


static func load_mastery_database() -> MasteryDatabase:
	var db := load_database(MASTERY_DB_FILE) as MasteryDatabase
	if db == null:
		db = MasteryDatabase.new()
	return db


static func load_job_database() -> JobDatabase:
	var db := load_database(JOB_DB_FILE) as JobDatabase
	if db == null:
		db = JobDatabase.new()
	return db


static func load_forged_effect_database() -> ForgedEquipmentEffectDatabase:
	var db := load_database(FORGED_EFFECT_DB_FILE) as ForgedEquipmentEffectDatabase
	if db == null:
		db = ForgedEquipmentEffectDatabase.new()
	return db


## graphics/picture 配下（アクティブゲーム・標準RTP）の画像パス一覧を返す
static func list_picture_files() -> PackedStringArray:
	var found := {}
	var roots: Array[String] = [
		get_res_picture_dir(),
		get_user_picture_dir(),
		RES_ROOT_DIR + "rtp/standard/" + PICTURE_REL_DIR,
	]
	for root_dir: String in roots:
		var dir := DirAccess.open(root_dir)
		if dir == null:
			continue
		dir.list_dir_begin()
		while true:
			var fname := dir.get_next()
			if fname.is_empty():
				break
			if dir.current_is_dir() or fname.begins_with("."):
				continue
			var low := fname.to_lower()
			if low.ends_with(".import") or low.ends_with(".uid"):
				continue
			if low.ends_with(".png") or low.ends_with(".jpg") or low.ends_with(".jpeg") or low.ends_with(".webp"):
				var full_path := root_dir.path_join(fname)
				if not found.has(fname):
					found[fname] = full_path
		dir.list_dir_end()
	var keys: Array = found.keys()
	keys.sort()
	var result := PackedStringArray()
	for k in keys:
		result.push_back(str(found[k]))
	return result


static func load_all_into_battle_manager(bm: BattleManager) -> void:
	if bm == null:
		return

	var elem_db := load_database(ELEMENT_DB_FILE) as ElementDatabase
	if elem_db != null:
		bm.element_database = elem_db

	var status_db := load_database(STATUS_DB_FILE) as StatusEffectDatabase
	if status_db != null:
		bm.status_effect_database = status_db

	var tag_db := load_database(TAG_CONDITION_DB_FILE) as TagConditionDatabase
	if tag_db != null:
		bm.tag_condition_database = tag_db

	var cond_db := load_database(CONDITION_DB_FILE) as ConditionDatabase
	if cond_db != null:
		bm.condition_database = cond_db

	var slot_db := load_database(EQUIPMENT_SLOT_DB_FILE) as EquipmentSlotDatabase
	if slot_db != null:
		bm.equipment_slot_database = slot_db

	var equip_db := load_database(EQUIPMENT_DB_FILE) as EquipmentDatabase
	if equip_db != null:
		bm.equipment_database = equip_db

	var skill_db := load_database(SKILL_DB_FILE) as SkillDatabase
	if skill_db != null:
		bm.skill_database = skill_db

	var battler_db := load_database(BATTLER_DB_FILE) as BattlerDatabase
	if battler_db != null:
		bm.battler_database = battler_db

	var troop_db := load_database(ENEMY_TROOP_DB_FILE) as EnemyTroopDatabase
	if troop_db != null:
		bm.enemy_troop_database = troop_db

	var diff_db := load_database(BATTLE_DIFFICULTY_DB_FILE) as BattleDifficultyDatabase
	if diff_db != null:
		bm.battle_difficulty_database = diff_db

	var sys_db := load_database(SYSTEM_DB_FILE) as GameSystemDatabase
	if sys_db != null:
		bm.game_system_database = sys_db

	var icon_set_db := load_database(ICON_SET_DB_FILE) as IconSetDatabase
	if icon_set_db != null:
		bm.icon_set_database = icon_set_db

	var anim_set_db := load_database(ANIMATION_SET_DB_FILE) as AnimationSetDatabase
	if anim_set_db == null:
		anim_set_db = AnimationSetDatabase.new()
	bm.animation_set_database = anim_set_db

	var anim_part_db := load_database(ANIMATION_PART_DB_FILE) as AnimationPartDatabase
	if anim_part_db == null:
		anim_part_db = AnimationPartDatabase.new()
	bm.animation_part_database = anim_part_db

	bm.apply_game_system_settings()


# ============================================================================
# マップ・タイルセット用ストレージ (data/map/)
# ============================================================================

static func get_map_save_path_for(game_id: String, file_name: String) -> String:
	if is_using_res_master(game_id):
		return RES_MAP_DIR + file_name
	return get_user_map_dir(game_id) + file_name


static func get_map_load_path_for(game_id: String, file_name: String) -> String:
	if is_using_res_master(game_id):
		return RES_MAP_DIR + file_name
	var user_path := get_user_map_dir(game_id) + file_name
	if FileAccess.file_exists(user_path):
		return user_path
	return RES_MAP_DIR + file_name


static func get_map_storage_display_path() -> String:
	var gid := get_active_game_id()
	if is_using_res_master(gid):
		return RES_MAP_DIR + " [%s]" % get_active_game_name()
	return "%s [%s]" % [get_user_map_dir(gid), get_active_game_name()]


static func load_map_resource(file_name: String) -> Resource:
	if VirtualGameDataLoader.is_active():
		var vres := VirtualGameDataLoader.load_resource(DATA_MAP_REL_DIR + file_name)
		if vres != null:
			return vres
	var path := get_map_load_path_for(get_active_game_id(), file_name)
	path = VirtualGameDataLoader.ensure_tres_file_migrated(path)
	if ResourceLoader.exists(path) or FileAccess.file_exists(path):
		return ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_REPLACE)
	return null


static func save_map_resource(res: Resource, file_name: String) -> Error:
	if res == null:
		return ERR_INVALID_PARAMETER
	var gid := get_active_game_id()
	var save_path := get_map_save_path_for(gid, file_name)
	var save_dir := save_path.get_base_dir()
	if not save_dir.is_empty():
		var mk_err := DirAccess.make_dir_recursive_absolute(save_dir)
		if mk_err != OK and mk_err != ERR_ALREADY_EXISTS:
			return mk_err
	var err := ResourceSaver.save(res, save_path)
	if err == OK:
		_touch_updated_at(gid)
	return err


## タイルセット専用データベースを読み込む。未作成の場合は既存の default_tileset.tres から自動移行する。
static func load_tileset_database() -> TilesetDatabase:
	var db := load_database(TILESET_DB_FILE) as TilesetDatabase
	if db != null:
		db.ensure_valid_entries()
		_migrate_legacy_autotile_paths(db)
		return db

	db = TilesetDatabase.new()
	var legacy_ts := load_map_resource(DEFAULT_TILESET_FILE) as MapTilesetData
	if legacy_ts != null:
		var migrated := legacy_ts.duplicate(true) as MapTilesetData
		if migrated != null:
			migrated.ensure_autotile_arrays()
			# 旧データでオートタイル未設定ならデフォルト柵プリセット(-8/-9)を補完
			if migrated.get_autotile_texture_path(-8).is_empty() and migrated.get_autotile_texture_path(-9).is_empty():
				migrated.set_autotile_texture_path(-8, "res://resources/rtp/notprodact/graphics/autotile/MrH_RetroRPG_Auto1.png")
				migrated.set_passability(-8, MapTilesetData.Passability.BLOCK)
				migrated.set_autotile_texture_path(-9, "res://resources/rtp/notprodact/graphics/autotile/MrH_RetroRPG_Auto2.png")
				migrated.set_passability(-9, MapTilesetData.Passability.BLOCK)
			db.tilesets.append(migrated)
	db.ensure_valid_entries()
	return db


static func _migrate_legacy_autotile_paths(db: TilesetDatabase) -> void:
	if db == null:
		return
	const OLD_PREFIX := "res://resources/rtp/notprodact/graphics/tileset/"
	const NEW_PREFIX := "res://resources/rtp/notprodact/graphics/autotile/"
	for ts: MapTilesetData in db.tilesets:
		if ts == null:
			continue
		for slot in range(MapTilesetData.AUTOTILE_COUNT):
			var aid := MapTilesetData.slot_to_autotile_id(slot)
			var p := ts.get_autotile_texture_path(aid)
			if p.begins_with(OLD_PREFIX):
				var moved := NEW_PREFIX + p.substr(OLD_PREFIX.length())
				if not (ResourceLoader.exists(p) or FileAccess.file_exists(p)) and (ResourceLoader.exists(moved) or FileAccess.file_exists(moved)):
					ts.set_autotile_texture_path(aid, moved)


## タイルセット専用データベースを保存する。
static func save_tileset_database(db: TilesetDatabase) -> Error:
	if db == null:
		return ERR_INVALID_PARAMETER
	db.ensure_valid_entries()
	return save_database(db, TILESET_DB_FILE)


## 指定マップの tileset_id に対応するタイルセット設定を TilesetDatabase から取得する。
static func resolve_tileset_for_map(map_data: MapData, tileset_db: TilesetDatabase = null) -> MapTilesetData:
	var db := tileset_db if tileset_db != null else load_tileset_database()
	var target_id := map_data.tileset_id if map_data != null else "default"
	return db.get_tileset_or_default(target_id)


## スタッフロールデータベースを読み込む（未作成時はデフォルトサンプルを返す）。
static func load_staff_roll_database() -> StaffRollDatabase:
	var db := load_database(STAFF_ROLL_DB_FILE) as StaffRollDatabase
	if db != null:
		db.ensure_valid_entries()
		return db
	return StaffRollDatabase.create_default_database()


static func save_staff_roll_database(db: StaffRollDatabase) -> Error:
	if db == null:
		return ERR_INVALID_PARAMETER
	db.ensure_valid_entries()
	return save_database(db, STAFF_ROLL_DB_FILE)


## コモンイベントデータベースを読み込む（未作成時は空のデータベースを返す）。
static func load_common_event_database() -> CommonEventDatabase:
	var db := load_database(COMMON_EVENT_DB_FILE) as CommonEventDatabase
	if db != null:
		return db
	return CommonEventDatabase.new()


static func save_common_event_database(db: CommonEventDatabase) -> Error:
	if db == null:
		return ERR_INVALID_PARAMETER
	return save_database(db, COMMON_EVENT_DB_FILE)


# ============================================================================
# 複数マップ管理 API (data/map/map_index.json & <map_id>.tres)
# ============================================================================

static func sanitize_map_id(raw_id: String) -> String:
	var base := raw_id.strip_edges().to_lower()
	var out := ""
	for i in range(base.length()):
		var c := base[i]
		var ok := (c >= "a" and c <= "z") or (c >= "0" and c <= "9") or c == "_" or c == "-"
		if ok:
			out += c
	return out if not out.is_empty() else "map_1"


static func map_id_to_file_name(map_id: String) -> String:
	var sid := sanitize_map_id(map_id)
	if sid == "prototype_map":
		return PROTOTYPE_MAP_FILE
	return sid + ".tres"


static func _read_map_index_dict(game_id: String = "") -> Dictionary:
	if VirtualGameDataLoader.is_active():
		var vtext := VirtualGameDataLoader.read_text(DATA_MAP_REL_DIR + MAP_INDEX_FILE)
		if not vtext.is_empty():
			var vparsed = JSON.parse_string(vtext)
			if typeof(vparsed) == TYPE_DICTIONARY:
				return vparsed
	var gid := _resolve_game_id(game_id)
	var path := get_map_load_path_for(gid, MAP_INDEX_FILE)
	if FileAccess.file_exists(path):
		var f := FileAccess.open(path, FileAccess.READ)
		if f != null:
			var parsed = JSON.parse_string(f.get_as_text())
			f.close()
			if typeof(parsed) == TYPE_DICTIONARY:
				return parsed
	return { "start_map_id": "prototype_map", "maps": [] }


static func _write_map_index_dict(index_dict: Dictionary, game_id: String = "") -> Error:
	var gid := _resolve_game_id(game_id)
	var save_path := get_map_save_path_for(gid, MAP_INDEX_FILE)
	var save_dir := save_path.get_base_dir()
	if not save_dir.is_empty():
		DirAccess.make_dir_recursive_absolute(save_dir)
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f == null:
		return ERR_CANT_OPEN
	f.store_string(JSON.stringify(index_dict, "\t"))
	f.close()
	return OK


static func _scan_map_files_in_dir(dir_path: String) -> PackedStringArray:
	var files := PackedStringArray()
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return files
	dir.list_dir_begin()
	var fname := dir.get_next()
	while not fname.is_empty():
		if not dir.current_is_dir():
			var lower := fname.to_lower()
			if lower.ends_with(".tres") and fname != DEFAULT_TILESET_FILE:
				files.push_back(fname)
		fname = dir.get_next()
	dir.list_dir_end()
	files.sort()
	return files


## 登録済みおよびディスク上の全マップ一覧を返す: Array[{ "map_id", "file_name", "map_name" }]
static func list_map_entries(game_id: String = "") -> Array[Dictionary]:
	var gid := _resolve_game_id(game_id)
	var idx := _read_map_index_dict(gid)
	var result: Array[Dictionary] = []
	var seen_ids := {}

	var raw_list: Array = idx.get("maps", [])
	for item in raw_list:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var mid := sanitize_map_id(str(item.get("map_id", "")))
		if seen_ids.has(mid):
			continue
		var fname := str(item.get("file_name", map_id_to_file_name(mid)))
		var exists_in_vloader := VirtualGameDataLoader.is_active() and VirtualGameDataLoader.has_file(DATA_MAP_REL_DIR + fname)
		var load_p := get_map_load_path_for(gid, fname)
		if not exists_in_vloader and not (FileAccess.file_exists(load_p) or ResourceLoader.exists(load_p)):
			# prototype_map のみデフォルトフォールバックを許容
			if mid != "prototype_map":
				continue
		seen_ids[mid] = true
		result.append({
			"map_id": mid,
			"file_name": fname,
			"map_name": str(item.get("map_name", mid)),
		})

	# 仮想ローダー内に未登録のマップ .tres があれば補完
	if VirtualGameDataLoader.is_active():
		for vfname: String in VirtualGameDataLoader.list_files_in_dir(DATA_MAP_REL_DIR):
			var vlower := vfname.to_lower()
			if not vlower.ends_with(".tres") or vfname == DEFAULT_TILESET_FILE:
				continue
			var vmid := sanitize_map_id(vfname.get_basename())
			if seen_ids.has(vmid):
				continue
			var vmres := VirtualGameDataLoader.load_resource(DATA_MAP_REL_DIR + vfname) as MapData
			if vmres == null:
				continue
			var vresolved := sanitize_map_id(vmres.map_id if not vmres.map_id.strip_edges().is_empty() else vmid)
			if seen_ids.has(vresolved):
				continue
			seen_ids[vresolved] = true
			result.append({
				"map_id": vresolved,
				"file_name": vfname,
				"map_name": vmres.map_name if not vmres.map_name.strip_edges().is_empty() else vresolved,
			})

	# インデックス未登録のマップ .tres を自動検出して補完
	var dirs: Array[String] = []
	if not is_using_res_master(gid):
		dirs.append(get_user_map_dir(gid))
	dirs.append(RES_MAP_DIR)
	for d: String in dirs:
		for fname: String in _scan_map_files_in_dir(d):
			var mid := sanitize_map_id(fname.get_basename())
			if seen_ids.has(mid):
				continue
			var load_p := VirtualGameDataLoader.ensure_tres_file_migrated(get_map_load_path_for(gid, fname))
			var mres := ResourceLoader.load(load_p, "", ResourceLoader.CACHE_MODE_IGNORE) as MapData
			if mres == null:
				continue
			var resolved_id := sanitize_map_id(mres.map_id if not mres.map_id.strip_edges().is_empty() else mid)
			if seen_ids.has(resolved_id):
				continue
			seen_ids[resolved_id] = true
			result.append({
				"map_id": resolved_id,
				"file_name": fname,
				"map_name": mres.map_name if not mres.map_name.strip_edges().is_empty() else resolved_id,
			})

	if result.is_empty():
		result.append({
			"map_id": "prototype_map",
			"file_name": PROTOTYPE_MAP_FILE,
			"map_name": "プロトタイプマップ",
		})
	return result


## 文字列 map_id から1始まりの整数マップIDを返す（未登録時は 0）
static func get_map_numeric_id(map_id: String, game_id: String = "") -> int:
	var clean_id := sanitize_map_id(map_id) if not map_id.strip_edges().is_empty() else ""
	if clean_id.is_empty():
		return 0
	var entries := list_map_entries(game_id)
	for i in range(entries.size()):
		if str(entries[i].get("map_id", "")) == clean_id:
			return i + 1
	return 0


## 1始まりの整数マップIDから文字列 map_id を解決する（範囲外は空文字）
static func resolve_map_id_from_numeric_id(numeric_id: int, game_id: String = "") -> String:
	if numeric_id <= 0:
		return ""
	var entries := list_map_entries(game_id)
	if numeric_id <= entries.size():
		return str(entries[numeric_id - 1].get("map_id", ""))
	return ""


static func get_default_start_map_id(game_id: String = "") -> String:
	var gid := _resolve_game_id(game_id)
	var idx := _read_map_index_dict(gid)
	var entries := list_map_entries(gid)
	var preferred := sanitize_map_id(str(idx.get("start_map_id", "prototype_map")))
	for e: Dictionary in entries:
		if str(e.get("map_id", "")) == preferred:
			return preferred
	return str(entries[0].get("map_id", "prototype_map")) if not entries.is_empty() else "prototype_map"


static func set_default_start_map_id(map_id: String, game_id: String = "") -> void:
	var gid := _resolve_game_id(game_id)
	var idx := _read_map_index_dict(gid)
	idx["start_map_id"] = sanitize_map_id(map_id)
	if not idx.has("maps") or (idx["maps"] as Array).is_empty():
		idx["maps"] = list_map_entries(gid)
	_write_map_index_dict(idx, gid)


static func load_map_by_id(map_id: String, fallback_to_default: bool = true) -> MapData:
	var gid := get_active_game_id()
	var target_id := sanitize_map_id(map_id) if not map_id.strip_edges().is_empty() else get_default_start_map_id(gid)
	var entries := list_map_entries(gid)
	var file_name := map_id_to_file_name(target_id)
	for e: Dictionary in entries:
		if str(e.get("map_id", "")) == target_id:
			file_name = str(e.get("file_name", file_name))
			break
	var loaded := load_map_resource(file_name) as MapData
	if loaded != null:
		if loaded.map_id.strip_edges().is_empty():
			loaded.map_id = target_id
		return loaded
	if fallback_to_default:
		var fallback := load_map_resource(PROTOTYPE_MAP_FILE) as MapData
		if fallback != null:
			return fallback
		return MapDefaultPreset.create_prototype_map()
	return null


static func save_map_by_id(map_data: MapData) -> Error:
	if map_data == null:
		return ERR_INVALID_PARAMETER
	var gid := get_active_game_id()
	map_data.map_id = sanitize_map_id(map_data.map_id)
	var file_name := map_id_to_file_name(map_data.map_id)
	var err := save_map_resource(map_data, file_name)
	if err != OK:
		return err

	var idx := _read_map_index_dict(gid)
	var entries := list_map_entries(gid)
	var updated := false
	for i in range(entries.size()):
		if str(entries[i].get("map_id", "")) == map_data.map_id:
			entries[i]["file_name"] = file_name
			entries[i]["map_name"] = map_data.map_name
			updated = true
			break
	if not updated:
		entries.append({
			"map_id": map_data.map_id,
			"file_name": file_name,
			"map_name": map_data.map_name,
		})
	idx["maps"] = entries
	if str(idx.get("start_map_id", "")).is_empty():
		idx["start_map_id"] = str(entries[0].get("map_id", "prototype_map"))
	_write_map_index_dict(idx, gid)
	return OK


static func delete_map_by_id(map_id: String) -> bool:
	var gid := get_active_game_id()
	var target_id := sanitize_map_id(map_id)
	var entries := list_map_entries(gid)
	if entries.size() <= 1:
		return false
	var next_entries: Array[Dictionary] = []
	var removed_file := ""
	for e: Dictionary in entries:
		if str(e.get("map_id", "")) == target_id:
			removed_file = str(e.get("file_name", map_id_to_file_name(target_id)))
		else:
			next_entries.append(e)
	if removed_file.is_empty():
		return false

	var save_path := get_map_save_path_for(gid, removed_file)
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)

	var idx := _read_map_index_dict(gid)
	idx["maps"] = next_entries
	if str(idx.get("start_map_id", "")) == target_id and not next_entries.is_empty():
		idx["start_map_id"] = str(next_entries[0].get("map_id", "prototype_map"))
	_write_map_index_dict(idx, gid)
	return true


static func generate_unique_map_id(prefix: String = "map") -> String:
	var entries := list_map_entries()
	var used := {}
	for e: Dictionary in entries:
		used[str(e.get("map_id", ""))] = true
	var n := entries.size() + 1
	var candidate := "%s_%d" % [sanitize_map_id(prefix), n]
	while used.has(candidate):
		n += 1
		candidate = "%s_%d" % [sanitize_map_id(prefix), n]
	return candidate


# ============================================================================
# 画像アセット読み込みヘルパー (res://・user://・外部パス対応)
# ============================================================================

## res:// のインポート済みリソースおよび user:// / ローカルストレージ上の未インポート画像ファイルを読み込む。
static func load_texture_from_path(tex_path: String) -> Texture2D:
	if tex_path.is_empty():
		return null

	if VirtualGameDataLoader.is_active():
		var v_candidates := _extract_virtual_subpath_candidates(tex_path, GRAPHICS_SUBDIR)
		for vp: String in v_candidates:
			if VirtualGameDataLoader.has_file(vp):
				var vtex := VirtualGameDataLoader.load_texture(vp)
				if vtex != null:
					return vtex

	var candidates := _build_texture_candidate_paths(tex_path)
	for candidate: String in candidates:
		if ResourceLoader.exists(candidate):
			var loaded := ResourceLoader.load(candidate)
			if loaded is Texture2D:
				return loaded as Texture2D
		var direct_tex := _load_image_texture_direct(candidate)
		if direct_tex != null:
			return direct_tex
	return null


static func _build_texture_candidate_paths(tex_path: String) -> PackedStringArray:
	var candidates := PackedStringArray()
	candidates.push_back(tex_path)

	# フォルダ名変更や別スロット複製後に旧ゲームフォルダ内の graphics/ を指していた場合のフォールバック
	var graphics_marker := "/" + GRAPHICS_SUBDIR
	var g_idx := tex_path.find(graphics_marker)
	if g_idx >= 0:
		var rel_from_graphics := tex_path.substr(g_idx + 1)
		var active_user := get_user_game_dir(get_active_game_id()) + rel_from_graphics
		var active_res := get_res_game_dir() + rel_from_graphics
		if active_user != tex_path:
			candidates.push_back(active_user)
		if active_res != tex_path:
			candidates.push_back(active_res)
	return candidates


static func _load_image_texture_direct(file_path: String) -> Texture2D:
	if file_path.is_empty() or not FileAccess.file_exists(file_path):
		return null
	var bytes := FileAccess.get_file_as_bytes(file_path)
	if bytes.is_empty():
		return null
	var img := Image.new()
	var lower := file_path.to_lower()
	var err := ERR_FILE_UNRECOGNIZED
	if lower.ends_with(".png"):
		err = img.load_png_from_buffer(bytes)
	elif lower.ends_with(".jpg") or lower.ends_with(".jpeg"):
		err = img.load_jpg_from_buffer(bytes)
	elif lower.ends_with(".webp"):
		err = img.load_webp_from_buffer(bytes)
	elif lower.ends_with(".bmp"):
		err = img.load_bmp_from_buffer(bytes)
	else:
		err = img.load(file_path)
	if err != OK or img.is_empty():
		return null
	return ImageTexture.create_from_image(img)


## graphics/<subdir_name>/ 配下の画像ファイルパス一覧を返す（user -> res -> rtp/standard -> rtp/kemople -> rtp/system -> rtp/notprodact）。
static func list_graphics_subdir_paths(subdir_name: String, game_id: String = "") -> PackedStringArray:
	var sub_lower := subdir_name.strip_edges().to_lower()
	if sub_lower.is_empty():
		return PackedStringArray()
	var sub_camel := subdir_name.strip_edges()
	var gid := _resolve_game_id(game_id)
	var user_root := get_user_game_dir(gid)
	var res_root := get_res_game_dir(gid)
	var lower_rel := GRAPHICS_SUBDIR + sub_lower + "/"
	var camel_rel := "Graphics/" + sub_camel + "/"
	var dirs: Array[String] = [
		user_root + lower_rel,
		user_root + camel_rel,
		res_root + lower_rel,
		res_root + camel_rel,
		RES_ROOT_DIR + "rtp/standard/" + lower_rel,
		RES_ROOT_DIR + "rtp/standard/" + camel_rel,
		RES_ROOT_DIR + "rtp/kemople/" + lower_rel,
		RES_ROOT_DIR + "rtp/kemople/" + camel_rel,
		RES_ROOT_DIR + "rtp/system/" + lower_rel,
		RES_ROOT_DIR + "rtp/system/" + camel_rel,
		RES_ROOT_DIR + "rtp/notprodact/" + lower_rel,
		RES_ROOT_DIR + "rtp/notprodact/" + camel_rel,
	]
	var allowed_exts := PackedStringArray([".png", ".webp", ".jpg", ".jpeg", ".bmp"])
	var out := PackedStringArray()
	var seen := {}
	for d: String in dirs:
		var dir := DirAccess.open(d)
		if dir == null:
			continue
		var dir_items := PackedStringArray()
		dir.list_dir_begin()
		var fname := dir.get_next()
		while not fname.is_empty():
			if not dir.current_is_dir():
				var clean := fname
				if clean.to_lower().ends_with(".import"):
					clean = clean.substr(0, clean.length() - ".import".length())
				var lower := clean.to_lower()
				for ext: String in allowed_exts:
					if lower.ends_with(ext):
						dir_items.push_back(d + clean)
						break
			fname = dir.get_next()
		dir.list_dir_end()
		dir_items.sort()
		for p: String in dir_items:
			var key := p.to_lower() if OS.get_name() == "Windows" else p
			if not seen.has(key):
				seen[key] = true
				out.push_back(p)
	return out


static func format_graphics_subdir_display_name(asset_path: String, category_label: String, game_id: String = "") -> String:
	var clean := asset_path.strip_edges()
	if clean.is_empty():
		return "(未設定)"
	var base := clean.get_file().get_basename()
	var gid := _resolve_game_id(game_id)
	if clean.begins_with(get_user_game_dir(gid)):
		return "[%s/%s] %s" % [gid, category_label, base]
	if clean.begins_with(get_res_game_dir(gid)):
		return "[%s(res)/%s] %s" % [gid, category_label, base]
	var lower := clean.to_lower()
	if lower.contains("/rtp/standard/"):
		return "[rtp/standard/%s] %s" % [category_label, base]
	if lower.contains("/rtp/kemople/"):
		return "[rtp/kemople/%s] %s" % [category_label, base]
	if lower.contains("/rtp/system/"):
		return "[rtp/system/%s] %s" % [category_label, base]
	if lower.contains("/rtp/notprodact/"):
		return "[rtp/notprodact/%s] %s" % [category_label, base]
	if lower.contains("/rtp/"):
		return "[rtp/%s] %s" % [category_label, base]
	return "[%s] %s" % [category_label, base]


## 指定パスまたはファイル名を graphics/<subdir_name>/ 配下から解決して Texture2D を返す。
static func resolve_graphics_subdir_texture(path_or_name: String, subdir_name: String, game_id: String = "") -> Texture2D:
	var clean := path_or_name.strip_edges()
	if clean.is_empty():
		return null
	# フルパス・既存データ指定がある場合は優先的にそのまま読み込む（後方互換）
	if clean.contains("/") or clean.contains("\\"):
		var direct := load_texture_from_path(clean)
		if direct != null:
			return direct
	var target_file := clean.get_file().to_lower()
	var target_base := clean.get_file().get_basename().to_lower()
	var sub_lower := subdir_name.strip_edges().to_lower()
	var gid := _resolve_game_id(game_id)
	var candidate_paths := list_graphics_subdir_paths(subdir_name, gid)
	for p: String in candidate_paths:
		var pf := p.get_file().to_lower()
		var pb := p.get_file().get_basename().to_lower()
		if pf == target_file or pb == target_base:
			var t := load_texture_from_path(p)
			if t != null:
				return t
	# 配布ZIP(VirtualGameDataLoader)有効時など、DirAccess に出ない場合の直接候補構築
	if not sub_lower.is_empty():
		var file_name := clean.get_file()
		var direct_rel_candidates: Array[String] = [
			get_user_game_dir(gid) + GRAPHICS_SUBDIR + sub_lower + "/" + file_name,
			get_res_game_dir(gid) + GRAPHICS_SUBDIR + sub_lower + "/" + file_name,
			RES_ROOT_DIR + "rtp/standard/" + GRAPHICS_SUBDIR + sub_lower + "/" + file_name,
			RES_ROOT_DIR + "rtp/kemople/" + GRAPHICS_SUBDIR + sub_lower + "/" + file_name,
		]
		for c: String in direct_rel_candidates:
			var t := load_texture_from_path(c)
			if t != null:
				return t
	return null


# ============================================================================
# オーディオアセット・サウンドフォント解決ヘルパー
# ============================================================================

static func resolve_soundfont_path() -> String:
	if FileAccess.file_exists(SOUNDFONT_PRIMARY_PATH) or ResourceLoader.exists(SOUNDFONT_PRIMARY_PATH):
		return SOUNDFONT_PRIMARY_PATH
	if FileAccess.file_exists(SOUNDFONT_FALLBACK_PATH) or ResourceLoader.exists(SOUNDFONT_FALLBACK_PATH):
		return SOUNDFONT_FALLBACK_PATH
	return SOUNDFONT_FALLBACK_PATH


static func get_allowed_audio_extensions(category: String) -> PackedStringArray:
	if category == AUDIO_CATEGORY_BGM or category == AUDIO_CATEGORY_ME:
		return PackedStringArray([".mid", ".ogg"])
	return PackedStringArray([".ogg"])


static func is_supported_audio_file(file_path: String, category: String) -> bool:
	var lower := file_path.to_lower()
	for ext: String in get_allowed_audio_extensions(category):
		if lower.ends_with(ext):
			return true
	return false


static func resolve_audio_file_path(audio_path: String) -> String:
	var raw := audio_path.strip_edges()
	if raw.is_empty():
		return ""

	if VirtualGameDataLoader.is_active() and not is_rtp_audio_path(raw):
		var v_candidates := _extract_virtual_subpath_candidates(raw, AUDIOS_SUBDIR)
		for vp: String in v_candidates:
			if VirtualGameDataLoader.has_file(vp):
				var mat := VirtualGameDataLoader.resolve_materialized_path(vp)
				if not mat.is_empty():
					return mat

	var candidates := PackedStringArray()
	candidates.push_back(raw)
	if not raw.begins_with("res://") and not raw.begins_with("user://"):
		candidates.push_back(RES_ROOT_DIR + raw.trim_prefix("/"))
		candidates.push_back(get_user_game_dir(get_active_game_id()) + raw.trim_prefix("/"))
		candidates.push_back(get_res_game_dir() + raw.trim_prefix("/"))

	# フォルダ名変更や別スロット複製後のフォールバック
	var audio_marker := "/" + AUDIOS_SUBDIR
	var a_idx := raw.find(audio_marker)
	if a_idx >= 0 and not is_rtp_audio_path(raw):
		var rel_from_audios := raw.substr(a_idx + 1)
		var active_user := get_user_game_dir(get_active_game_id()) + rel_from_audios
		var active_res := get_res_game_dir() + rel_from_audios
		if active_user != raw:
			candidates.push_back(active_user)
		if active_res != raw:
			candidates.push_back(active_res)

	for cand: String in candidates:
		if FileAccess.file_exists(cand) or ResourceLoader.exists(cand):
			return cand
	return raw


## 指定カテゴリの参照可能フォルダから対応拡張子の音声ファイル一覧を列挙する（UI選択時にオンデマンド呼び出し）。
static func list_audio_file_paths(category: String, game_id: String = "") -> PackedStringArray:
	var gid := _resolve_game_id(game_id)
	var dirs := PackedStringArray()
	dirs.push_back(get_user_audio_dir(category, gid))
	dirs.push_back(get_res_audio_dir(category, gid))
	for rtp_dir: String in get_rtp_audio_dirs(category):
		if not rtp_dir.is_empty():
			dirs.push_back(rtp_dir)

	var allowed_exts := get_allowed_audio_extensions(category)
	var seen := {}
	var out := PackedStringArray()

	for dir_path: String in dirs:
		if dir_path.is_empty():
			continue
		var normalized := dir_path if dir_path.ends_with("/") else (dir_path + "/")
		var dir := DirAccess.open(normalized)
		if dir == null:
			continue
		var dir_items := PackedStringArray()
		var dir_seen := {}
		dir.include_hidden = false
		dir.include_navigational = false
		dir.list_dir_begin()
		var fname := dir.get_next()
		while not fname.is_empty():
			if not dir.current_is_dir():
				var clean := fname
				if clean.to_lower().ends_with(".import"):
					clean = clean.substr(0, clean.length() - ".import".length())
				var lower_clean := clean.to_lower()
				var ext_ok := false
				for ext: String in allowed_exts:
					if lower_clean.ends_with(ext):
						ext_ok = true
						break
				if ext_ok:
					var full := normalized + clean
					if not seen.has(full) and not dir_seen.has(full):
						dir_seen[full] = true
						dir_items.push_back(full)
			fname = dir.get_next()
		dir.list_dir_end()
		dir_items.sort()
		for item: String in dir_items:
			seen[item] = true
			out.push_back(item)
	return out


static func format_audio_file_display_name(audio_path: String, game_id: String = "") -> String:
	var raw := audio_path.strip_edges()
	if raw.is_empty():
		return "(未設定)"
	var gid := _resolve_game_id(game_id)
	var fname := raw.get_file()
	if raw.begins_with(RTP_MAOU_AUDIOS_DIR):
		return "[rtp/maoudamasii] %s" % fname
	if raw.begins_with(RTP_KEMOPLE_AUDIOS_DIR):
		return "[rtp/kemople] %s" % fname
	if raw.begins_with(get_user_game_dir(gid) + AUDIOS_SUBDIR):
		return "[%s] %s" % [gid, fname]
	if raw.begins_with(get_res_game_dir(gid) + AUDIOS_SUBDIR):
		return "[%s (res)] %s" % [gid, fname]
	return fname


static func get_audio_db_file_by_category(category: String) -> String:
	match category:
		AUDIO_CATEGORY_BGM:
			return BGM_DB_FILE
		AUDIO_CATEGORY_BGS:
			return BGS_DB_FILE
		AUDIO_CATEGORY_ME:
			return ME_DB_FILE
		AUDIO_CATEGORY_SE:
			return SE_DB_FILE
	return BGM_DB_FILE


static func load_audio_database(category: String) -> AudioDatabase:
	var db := load_database(get_audio_db_file_by_category(category)) as AudioDatabase
	if db != null:
		return db
	return AudioDatabase.new()


# ============================================================================
# データ内の文字列・パス参照検索 (rtp/notprodact 洗い出し用)
# ============================================================================

## データ内から「rtp/notprodact」の文字列およびリソース参照を検索して一覧表示する。
static func find_notprodact_references(
		include_scripts_and_scenes: bool = false,
		print_result: bool = true) -> Array[Dictionary]:
	return find_data_references(NOTPRODACT_REF_KEYWORD, include_scripts_and_scenes, print_result)


## 指定キーワードの文字列・パス参照をデータファイル（.tres/.res/.json 等）およびロードしたリソースから検索する。
static func find_data_references(
		query: String = NOTPRODACT_REF_KEYWORD,
		include_scripts_and_scenes: bool = false,
		print_result: bool = true) -> Array[Dictionary]:
	var matches: Array[Dictionary] = []
	if query.strip_edges().is_empty():
		if print_result:
			print("[ReferenceScan] 検索キーワードが空です。")
		return matches

	var target_files := _collect_reference_scan_files(include_scripts_and_scenes)
	for file_path: String in target_files:
		var lower := file_path.to_lower()
		if _is_text_scannable_file(lower):
			_scan_text_file_references(file_path, query, matches)
		if lower.ends_with(".tres") or lower.ends_with(".res"):
			_scan_resource_object_references(file_path, query, matches)

	if print_result:
		print(format_reference_scan_report(matches, query))
	return matches


## 検索結果配列を見やすい一覧文字列に整形する。
static func format_reference_scan_report(
		matches: Array[Dictionary],
		query: String = NOTPRODACT_REF_KEYWORD) -> String:
	var lines := PackedStringArray()
	lines.push_back("============================================================")
	lines.push_back("参照検索結果: \"%s\" (一致件数: %d 件)" % [query, matches.size()])
	lines.push_back("============================================================")
	if matches.is_empty():
		lines.push_back("一致する参照は見つかりませんでした。")
		return "\n".join(lines)

	for i in range(matches.size()):
		var m: Dictionary = matches[i]
		var file_path := str(m.get("file_path", ""))
		var source_type := str(m.get("source", ""))
		var location := str(m.get("location", ""))
		var value_str := str(m.get("value", ""))
		lines.push_back("[%d] (%s) %s :: %s" % [i + 1, source_type, file_path, location])
		lines.push_back("    -> %s" % value_str)
	return "\n".join(lines)


static func _extract_virtual_subpath_candidates(raw_path: String, subdir: String) -> PackedStringArray:
	var out := PackedStringArray()
	var norm := raw_path.strip_edges().replace("\\", "/")
	if norm.begins_with(subdir):
		out.push_back(norm)
	var marker := "/" + subdir
	var idx := norm.find(marker)
	if idx >= 0:
		var rel := norm.substr(idx + 1)
		if not out.has(rel):
			out.push_back(rel)
	return out


static func _collect_reference_scan_files(include_scripts_and_scenes: bool) -> PackedStringArray:
	var found := {}
	var roots: Array[String] = [RES_ROOT_DIR, GAME_DATA_ROOT, LEGACY_USER_DIR]
	if include_scripts_and_scenes:
		roots.append("res://core/")
		roots.append("res://editor/")

	for root_dir: String in roots:
		_collect_files_recursive(root_dir, found, true)

	if FileAccess.file_exists(INDEX_PATH):
		found[INDEX_PATH] = true

	var out := PackedStringArray()
	for k in found.keys():
		out.push_back(str(k))
	out.sort()
	return out


static func _collect_files_recursive(dir_path: String, out_set: Dictionary, skip_rtp_and_license: bool) -> void:
	var normalized := dir_path.trim_suffix("/")
	if normalized.is_empty():
		return
	if skip_rtp_and_license:
		if normalized == "res://resources/rtp" or normalized == "res://resources/license" or normalized == "res://resources/license_MrH":
			return
	var dir := DirAccess.open(normalized)
	if dir == null:
		return
	dir.include_hidden = false
	dir.include_navigational = false
	dir.list_dir_begin()
	var fname := dir.get_next()
	while not fname.is_empty():
		var full_path := normalized + "/" + fname
		if dir.current_is_dir():
			_collect_files_recursive(full_path, out_set, skip_rtp_and_license)
		else:
			var lower := fname.to_lower()
			if _is_scannable_data_extension(lower):
				out_set[full_path] = true
		fname = dir.get_next()
	dir.list_dir_end()


static func _is_scannable_data_extension(lower_name: String) -> bool:
	return (
		lower_name.ends_with(".tres")
		or lower_name.ends_with(".res")
		or lower_name.ends_with(".json")
		or lower_name.ends_with(".cfg")
		or lower_name.ends_with(".txt")
		or lower_name.ends_with(".tscn")
		or lower_name.ends_with(".gd")
	)


static func _is_text_scannable_file(lower_path: String) -> bool:
	return (
		lower_path.ends_with(".tres")
		or lower_path.ends_with(".json")
		or lower_path.ends_with(".cfg")
		or lower_path.ends_with(".txt")
		or lower_path.ends_with(".tscn")
		or lower_path.ends_with(".gd")
	)


static func _scan_text_file_references(file_path: String, query: String, matches: Array[Dictionary]) -> void:
	var f := FileAccess.open(file_path, FileAccess.READ)
	if f == null:
		return
	var line_no := 0
	while not f.eof_reached():
		var line := f.get_line()
		line_no += 1
		if line.containsn(query):
			matches.append({
				"source": "text",
				"file_path": file_path,
				"location": "L%d" % line_no,
				"line": line_no,
				"property": "",
				"value": line.strip_edges(),
			})
	f.close()


static func _scan_resource_object_references(file_path: String, query: String, matches: Array[Dictionary]) -> void:
	if not (ResourceLoader.exists(file_path) or FileAccess.file_exists(file_path)):
		return
	var res := ResourceLoader.load(file_path, "", ResourceLoader.CACHE_MODE_IGNORE)
	if res == null:
		return
	var visited := {}
	_scan_variant_references(res, file_path, "", query, matches, visited)


static func _scan_variant_references(
		val: Variant,
		file_path: String,
		prop_path: String,
		query: String,
		matches: Array[Dictionary],
		visited: Dictionary) -> void:
	var t := typeof(val)
	match t:
		TYPE_STRING, TYPE_STRING_NAME, TYPE_NODE_PATH:
			var s := str(val)
			if s.containsn(query):
				matches.append({
					"source": "resource",
					"file_path": file_path,
					"location": prop_path if not prop_path.is_empty() else "(root)",
					"line": 0,
					"property": prop_path,
					"value": s,
				})
		TYPE_ARRAY:
			var arr: Array = val
			for i in range(arr.size()):
				var next_path := "%s[%d]" % [prop_path, i]
				_scan_variant_references(arr[i], file_path, next_path, query, matches, visited)
		TYPE_PACKED_STRING_ARRAY:
			var psa: PackedStringArray = val
			for i in range(psa.size()):
				var next_path := "%s[%d]" % [prop_path, i]
				_scan_variant_references(psa[i], file_path, next_path, query, matches, visited)
		TYPE_DICTIONARY:
			var dict: Dictionary = val
			for k in dict.keys():
				var key_path := "%s{%s}" % [prop_path, str(k)]
				_scan_variant_references(k, file_path, key_path + ".key", query, matches, visited)
				_scan_variant_references(dict[k], file_path, key_path, query, matches, visited)
		TYPE_OBJECT:
			var obj: Object = val
			if obj == null:
				return
			var oid := obj.get_instance_id()
			if visited.has(oid):
				return
			visited[oid] = true
			if obj is Resource:
				var r := obj as Resource
				if not r.resource_path.is_empty() and r.resource_path != file_path and r.resource_path.containsn(query):
					matches.append({
						"source": "resource",
						"file_path": file_path,
						"location": (prop_path + ".resource_path") if not prop_path.is_empty() else "resource_path",
						"line": 0,
						"property": prop_path,
						"value": r.resource_path,
					})
			for pinfo: Dictionary in obj.get_property_list():
				var usage: int = int(pinfo.get("usage", 0))
				if (usage & PROPERTY_USAGE_STORAGE) == 0:
					continue
				var pname := str(pinfo.get("name", ""))
				if pname == "script" or pname == "resource_local_to_scene" or pname == "resource_name" or pname == "resource_path":
					continue
				var pval = obj.get(pname)
				var next_path := pname if prop_path.is_empty() else "%s.%s" % [prop_path, pname]
				_scan_variant_references(pval, file_path, next_path, query, matches, visited)
