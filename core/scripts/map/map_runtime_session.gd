extends RefCounted
class_name MapRuntimeSession

const _ScreenTransitionHelper := preload("res://core/scripts/common/screen_transition_helper.gd")

## マップ探索・メニュープロトタイプ用のパーティ・所持品・装備・セーブ/ロード管理クラス。
## 各種データベースを読み込み、味方パーティの BattlerState 構築、アイテム/スキル使用、
## 装備変更（EP上限・ブロック対象スロット反映）、および JSON セーブ/ロードを管理する。

const SAVE_SLOT_COUNT := 5
const SAVE_SUBDIR := "saves/"
const SAVE_META_FILE := "save_meta.json"
const AUTO_SAVE_SLOT_ID := 0
const AUTO_SAVE_FILE_NAME := "autosave.json"
const EXTRA_SAVE_FILE_NAME := "system_save.json"
const INT_VAR_MIN: int = -999999999999
const INT_VAR_MAX: int = 999999999999
const FLOAT_VAR_MIN: float = -999999999999.0
const FLOAT_VAR_MAX: float = 999999999999.0
const GOLD_MAX: int = 999999999999
const BANK_GOLD_MAX: int = 999999999999
const STORAGE_MAX_STACK: int = 9999
const SELF_SLOT_MIN: int = 1
const SELF_SLOT_MAX: int = 5

var battler_db: BattlerDatabase = null
var skill_db: SkillDatabase = null
var equipment_db: EquipmentDatabase = null
var equipment_slot_db: EquipmentSlotDatabase = null
var status_db: StatusEffectDatabase = null
var element_db: ElementDatabase = null
var condition_db: ConditionDatabase = null
var tag_condition_db: TagConditionDatabase = null
var system_db: GameSystemDatabase = null
var enemy_troop_db: EnemyTroopDatabase = null
var battle_difficulty_db: BattleDifficultyDatabase = null
var flag_name_db: FlagNameDatabase = null
var int_var_name_db: IntVarNameDatabase = null
var float_var_name_db: FloatVarNameDatabase = null
var string_var_name_db: StringVarNameDatabase = null
var staff_roll_db: StaffRollDatabase = null
var bgm_db: AudioDatabase = null
var bgs_db: AudioDatabase = null
var me_db: AudioDatabase = null
var se_db: AudioDatabase = null
var icon_set_db: IconSetDatabase = null
var face_graphic_db: FaceGraphicDatabase = null
var battle_background_db: BattleBackgroundDatabase = null
var common_event_db: CommonEventDatabase = null
var location_db: LocationDatabase = null
var mastery_db: MasteryDatabase = null
var job_db: JobDatabase = null
var forged_effect_db: ForgedEquipmentEffectDatabase = null

const ESCAPE_PERMISSION_DENY := 0
const ESCAPE_PERMISSION_ALLOW_NO_TELEPORT := 1
const ESCAPE_PERMISSION_ALLOW := 2

const VEHICLE_NONE := MapTilesetData.VehicleType.NONE
const VEHICLE_SHIP := MapTilesetData.VehicleType.SHIP
const VEHICLE_AIRSHIP := MapTilesetData.VehicleType.AIRSHIP

var party: Array[BattlerState] = []
var reserve_actors: Dictionary = {}        # battler_id (String) -> BattlerState（離脱時の状態退避・控え保持用）
var standby_actor_ids: Array[String] = []  # パーティ編成対象の控えメンバーIDリスト（順序保持）
var actor_display_name_overrides: Dictionary = {} # battler_id (String) -> 変更後表示名（未加入キャラ含む）
var actor_title_name_overrides: Dictionary = {}   # battler_id (String) -> 変更後肩書き（未加入キャラ含む）
var inventory_items: Dictionary = {}       # skill_id (String) -> count (int)
var inventory_equipments: Dictionary = {}  # equipment_id (String) -> count (int)
var gold: int = 500
## 銀行・アイテム倉庫データ（セーブ対象）
var bank_gold: int = 0
var storage_items: Dictionary = {}             # skill_id (String) -> count (int)
var storage_equipments: Dictionary = {}        # equipment_id (String) -> count (int)
var storage_forged_instances: Dictionary = {}  # instance_id (String) -> ForgedEquipmentInstance
var play_time_seconds: float = 0.0
var has_run_game_start_event: bool = false
var current_map_id: String = ""
var encounter_step_counter: int = 0
## スキルによるマップ上のエンカウント率操作（効果値・残り持続歩数、セーブ対象）
var encounter_rate_modifier_value: float = 0.0
var encounter_rate_modifier_steps_remaining: int = 0

## システム禁止フラグ（イベントコマンド「メニュー／セーブ／エンカウント／並び替えの許可」で切替）
var save_disabled: bool = false
var menu_disabled: bool = false
var encounter_disabled: bool = false
var formation_disabled: bool = false
## 味方ごとの並び替え個別禁止フラグ（イベントコマンド「味方の並び替えの個別禁止」で切替・セーブ対象）
## battler_id (String) -> bool (true=並び替え禁止 / false=並び替え可)
var actor_formation_locks: Dictionary = {}
var actor_equip_locks: Dictionary = {}
var inventory_stashes: Dictionary = {} # slot_key ("1".."20") -> { "items": Dictionary, "equipments": Dictionary, "forged_instances": Array }
## マップ表示関連フラグ（イベントコマンドで切替・セーブ対象）
var map_name_display_enabled: bool = true
var player_transparent: bool = false
var followers_enabled: bool = false
## イベントコマンド「タイマーの操作」用状態（分0〜99・秒0〜59、セーブ対象）
var timer_active: bool = false
var timer_seconds: float = 0.0

## テレポート・エスケープ制御（イベントコマンド・スキルで切替・セーブ対象）
var escape_location_id: String = ""
var escape_map_id: String = ""
var escape_pos_x: int = 0
var escape_pos_y: int = 0
var escape_permission: int = ESCAPE_PERMISSION_DENY
var teleport_allowed: bool = true
var _test_play_override: Variant = null

## 乗り物状態（海上船・飛行船の現在位置／配置の有無、現在乗船中の乗り物、セーブ対象）
var current_vehicle: int = VEHICLE_NONE
var vehicles: Dictionary = {}

## 図鑑登録データ（セーブ対象）
var registered_enemy_ids: Array[String] = []
var registered_item_entries: Array[String] = [] # "item:<id>" | "equipment:<id>"

## 職業転職許可フラグ（イベントコマンド「職業転職許可フラグ操作」で切替・セーブ対象）
var job_unlock_flags: Dictionary = {} # job_id (String) -> bool
var forged_instances: Dictionary = {} # instance_id (String) -> ForgedEquipmentInstance
var _next_forged_instance_seq: int = 1
# 二周目引き継ぎ一時退避領域（周回時データ初期化〜周回時アイテム引き継ぎの間保持）
var ng_plus_stash_items: Dictionary = {}
var ng_plus_stash_equipments: Dictionary = {}
var ng_plus_stash_forged_instances: Array = []
var has_pending_ng_plus_item_carryover: bool = false

## レベル上限設定（イベントコマンドで切替・セーブ対象、0=上限なし）
var ally_level_cap: int = 0
var enemy_level_cap: int = 0

## 現在の戦闘難易度ID（""=未設定／デフォルト無補正、セーブ対象）
var current_difficulty_id: String = ""

## イベントコマンド「戦闘背景の変更」による戦闘背景上書きID（""=上書きなし、"__none__"=なし、セーブ対象）
var current_battle_background_override_id: String = ""

## イベントコマンド「タイルセットの変更」による現在マップのタイルセットID上書き（""=未変更・セーブ対象外）
var current_tileset_id_override: String = ""

## イベントコマンドによる現在マップの遠景・フォグ上書き（レイヤー番号文字列 "1".."5" -> 設定Dictionary、セーブ対象）
var current_panorama_overrides: Dictionary = {}
var current_fog_overrides: Dictionary = {}

## イベントコマンド「天候の設定」用状態（マップ遷移時も維持・セーブ対象）
var weather_state: Dictionary = {
	"weather_type": MapWeatherLayer.WEATHER_NONE,
	"target_type": MapWeatherLayer.WEATHER_NONE,
	"target_power": 0,
	"current_strength": 0.0,
	"remaining_frames": 0,
}

## 画面の色変更・フェード状態（セーブ対象）
var screen_tone_state: Dictionary = {
	"red": 0.0,
	"green": 0.0,
	"blue": 0.0,
	"gray": 0.0,
}
var screen_faded_out: bool = false
var screen_fade_color: Dictionary = {
	"r": 0,
	"g": 0,
	"b": 0,
}

## ピクチャ表示状態（1〜100番・セーブ対象）
var picture_states: Dictionary = {}
## ピクチャマスクレイヤー状態（1〜5・セーブ対象）
var mask_layer_states: Dictionary = {}
## 回想シーン・上下黒帯の演出状態（セーブ対象）
var recollection_effect_enabled: bool = false
var letterbox_effect_enabled: bool = false
## マップの明かり状態（セーブ対象）
var map_light_state: Dictionary = {
	"base_mode": "reset", # "reset" | "dark" | "black"
	"lights": [],         # Array[{ "target_type": String, "event_id": String, "radius_tiles": int }]
}

## イベントコマンドによる画像差し替えオーバーライド（セーブ対象）
var window_skin_path_override: String = ""
var actor_graphic_overrides: Dictionary = {} # actor_id (String) -> { slot_key: path_or_id }
var _actor_original_graphics: Dictionary = {} # actor_id (String) -> { slot_key: original_path_or_id }
var vehicle_graphic_overrides: Dictionary = {} # "ship" | "airship" -> charachip_path

## セッション中のオーディオ設定（「戦闘BGMの変更」等コマンドで変更、セーブ対象）
var current_battle_bgm_id: String = ""
var current_victory_me_id: String = ""
var current_victory_bgm_id: String = ""

## イベントコマンド用のフラグ・各種変数ストレージ
var flags: Dictionary = {}          # flag_key (String) -> bool (ON/OFF)
var int_vars: Dictionary = {}       # var_key (String) -> int (±999,999,999,999)
var float_vars: Dictionary = {}     # var_key (String) -> float (±999,999,999,999.0)
var string_vars: Dictionary = {}    # var_key (String) -> String
## 各マップイベント固有のセルフフラグ・セルフ通常変数 (event_scope_key -> { "1".."5": val })
var self_flags: Dictionary = {}
var self_int_vars: Dictionary = {}
var _next_actor_instance_id: int = 1
var start_origin: String = "new_game"
var loaded_from_slot: int = -1


func initialize_from_databases(grant_all_items_and_equips: bool = true) -> void:
	battler_db = DatabaseStorage.load_database(DatabaseStorage.BATTLER_DB_FILE) as BattlerDatabase
	skill_db = DatabaseStorage.load_database(DatabaseStorage.SKILL_DB_FILE) as SkillDatabase
	equipment_db = DatabaseStorage.load_database(DatabaseStorage.EQUIPMENT_DB_FILE) as EquipmentDatabase
	equipment_slot_db = DatabaseStorage.load_database(DatabaseStorage.EQUIPMENT_SLOT_DB_FILE) as EquipmentSlotDatabase
	status_db = DatabaseStorage.load_database(DatabaseStorage.STATUS_DB_FILE) as StatusEffectDatabase
	element_db = DatabaseStorage.load_database(DatabaseStorage.ELEMENT_DB_FILE) as ElementDatabase
	condition_db = DatabaseStorage.load_database(DatabaseStorage.CONDITION_DB_FILE) as ConditionDatabase
	tag_condition_db = DatabaseStorage.load_database(DatabaseStorage.TAG_CONDITION_DB_FILE) as TagConditionDatabase
	system_db = DatabaseStorage.load_database(DatabaseStorage.SYSTEM_DB_FILE) as GameSystemDatabase
	enemy_troop_db = DatabaseStorage.load_database(DatabaseStorage.ENEMY_TROOP_DB_FILE) as EnemyTroopDatabase
	battle_difficulty_db = DatabaseStorage.load_database(DatabaseStorage.BATTLE_DIFFICULTY_DB_FILE) as BattleDifficultyDatabase
	flag_name_db = DatabaseStorage.load_database(DatabaseStorage.FLAG_NAME_DB_FILE) as FlagNameDatabase
	int_var_name_db = DatabaseStorage.load_database(DatabaseStorage.INT_VAR_NAME_DB_FILE) as IntVarNameDatabase
	float_var_name_db = DatabaseStorage.load_database(DatabaseStorage.FLOAT_VAR_NAME_DB_FILE) as FloatVarNameDatabase
	string_var_name_db = DatabaseStorage.load_database(DatabaseStorage.STRING_VAR_NAME_DB_FILE) as StringVarNameDatabase
	staff_roll_db = DatabaseStorage.load_staff_roll_database()
	bgm_db = DatabaseStorage.load_audio_database(DatabaseStorage.AUDIO_CATEGORY_BGM)
	bgs_db = DatabaseStorage.load_audio_database(DatabaseStorage.AUDIO_CATEGORY_BGS)
	me_db = DatabaseStorage.load_audio_database(DatabaseStorage.AUDIO_CATEGORY_ME)
	se_db = DatabaseStorage.load_audio_database(DatabaseStorage.AUDIO_CATEGORY_SE)
	icon_set_db = DatabaseStorage.load_database(DatabaseStorage.ICON_SET_DB_FILE) as IconSetDatabase
	face_graphic_db = DatabaseStorage.load_face_graphic_database()
	battle_background_db = DatabaseStorage.load_battle_background_database()
	common_event_db = DatabaseStorage.load_common_event_database()
	location_db = DatabaseStorage.load_location_database()
	mastery_db = DatabaseStorage.load_mastery_database()
	job_db = DatabaseStorage.load_job_database()
	forged_effect_db = DatabaseStorage.load_forged_effect_database()

	# 仕様: ゲーム開始時はパーティメンバー0人で開始し、ゲーム開始時自動実行イベント等で加入させる
	party.clear()
	reserve_actors.clear()
	standby_actor_ids.clear()
	actor_display_name_overrides.clear()
	actor_title_name_overrides.clear()
	inventory_items.clear()
	inventory_equipments.clear()
	flags.clear()
	int_vars.clear()
	float_vars.clear()
	string_vars.clear()
	self_flags.clear()
	self_int_vars.clear()
	gold = 500
	bank_gold = 0
	storage_items.clear()
	storage_equipments.clear()
	storage_forged_instances.clear()
	play_time_seconds = 0.0
	has_run_game_start_event = false
	current_map_id = resolve_initial_start_map_id()
	clear_tileset_id_override()
	encounter_step_counter = 0
	encounter_rate_modifier_value = 0.0
	encounter_rate_modifier_steps_remaining = 0
	save_disabled = false
	menu_disabled = false
	encounter_disabled = false
	formation_disabled = false
	actor_formation_locks.clear()
	actor_equip_locks.clear()
	inventory_stashes.clear()
	map_name_display_enabled = true
	player_transparent = false
	followers_enabled = false
	timer_active = false
	timer_seconds = 0.0
	clear_escape_location()
	escape_permission = ESCAPE_PERMISSION_DENY
	teleport_allowed = true
	reset_vehicles_from_system_db()
	registered_enemy_ids.clear()
	registered_item_entries.clear()
	job_unlock_flags.clear()
	forged_instances.clear()
	_next_forged_instance_seq = 1
	clear_ng_plus_stash()
	ally_level_cap = 0
	enemy_level_cap = 0
	current_difficulty_id = ""
	current_battle_background_override_id = ""
	current_tileset_id_override = ""
	clear_backdrop_overrides()
	weather_state = {
		"weather_type": MapWeatherLayer.WEATHER_NONE,
		"target_type": MapWeatherLayer.WEATHER_NONE,
		"target_power": 0,
		"current_strength": 0.0,
		"remaining_frames": 0,
	}
	screen_tone_state = {
		"red": 0.0,
		"green": 0.0,
		"blue": 0.0,
		"gray": 0.0,
	}
	screen_faded_out = false
	screen_fade_color = { "r": 0, "g": 0, "b": 0 }
	picture_states.clear()
	mask_layer_states.clear()
	recollection_effect_enabled = false
	letterbox_effect_enabled = false
	reset_map_light_state()
	window_skin_path_override = ""
	WindowSkinHelper.set_runtime_window_skin_override("")
	restore_actor_original_graphics()
	actor_graphic_overrides.clear()
	vehicle_graphic_overrides.clear()
	current_battle_bgm_id = system_db.battle_bgm_id if system_db != null else ""
	current_victory_me_id = system_db.victory_me_id if system_db != null else ""
	current_victory_bgm_id = system_db.victory_bgm_id if system_db != null else ""
	_next_actor_instance_id = 1
	start_origin = "new_game"
	loaded_from_slot = -1

	if grant_all_items_and_equips:
		# プロトタイプ確認用の初期所持アイテム（action_type == ITEM を各5個）
		if skill_db != null:
			for sk: SkillData in skill_db.skills:
				if sk != null and sk.action_type == BattleAction.ACTION_TYPE_ITEM and not sk.skill_id.is_empty():
					inventory_items[sk.skill_id] = 5

		# プロトタイプ確認用の初期所持装備（全装備を各2個）
		if equipment_db != null:
			for eq: EquipmentData in equipment_db.equipments:
				if eq != null and not eq.equipment_id.is_empty():
					inventory_equipments[eq.equipment_id] = 2

	_sync_all_flag_contexts()


func resolve_initial_start_map_id() -> String:
	if system_db != null:
		var sys_map := system_db.start_map_id.strip_edges()
		if not sys_map.is_empty():
			return sys_map
	return DatabaseStorage.get_default_start_map_id()


func get_initial_player_start_pos(map_data: MapData) -> Vector2i:
	if map_data == null:
		return Vector2i.ZERO
	if system_db != null:
		var sys_map := system_db.start_map_id.strip_edges()
		if not sys_map.is_empty() and map_data.map_id == sys_map and system_db.start_pos_x >= 0 and system_db.start_pos_y >= 0:
			return Vector2i(
				clampi(system_db.start_pos_x, 0, maxi(0, map_data.width - 1)),
				clampi(system_db.start_pos_y, 0, maxi(0, map_data.height - 1))
			)
	return map_data.player_start_pos


static func vehicle_type_to_key(vehicle_type: int) -> String:
	match vehicle_type:
		VEHICLE_SHIP:
			return "ship"
		VEHICLE_AIRSHIP:
			return "airship"
		_:
			return ""


static func vehicle_key_to_type(vehicle_key: String) -> int:
	match vehicle_key.strip_edges().to_lower():
		"ship":
			return VEHICLE_SHIP
		"airship":
			return VEHICLE_AIRSHIP
		_:
			return VEHICLE_NONE


static func get_vehicle_display_name(vehicle_type: int) -> String:
	match vehicle_type:
		VEHICLE_SHIP:
			return "海上船"
		VEHICLE_AIRSHIP:
			return "飛行船"
		_:
			return "徒歩"


func reset_vehicles_from_system_db() -> void:
	current_vehicle = VEHICLE_NONE
	var ship_map := system_db.ship_start_map_id.strip_edges() if system_db != null else ""
	var ship_x := int(system_db.ship_start_pos_x) if system_db != null else -1
	var ship_y := int(system_db.ship_start_pos_y) if system_db != null else -1
	var ship_placed := (not ship_map.is_empty() and ship_x >= 0 and ship_y >= 0)

	var air_map := system_db.airship_start_map_id.strip_edges() if system_db != null else ""
	var air_x := int(system_db.airship_start_pos_x) if system_db != null else -1
	var air_y := int(system_db.airship_start_pos_y) if system_db != null else -1
	var air_placed := (not air_map.is_empty() and air_x >= 0 and air_y >= 0)

	vehicles = {
		"ship": {
			"placed": ship_placed,
			"map_id": ship_map if ship_placed else "",
			"x": ship_x if ship_placed else -1,
			"y": ship_y if ship_placed else -1,
			"dir": MapEventData.Direction.DOWN,
		},
		"airship": {
			"placed": air_placed,
			"map_id": air_map if air_placed else "",
			"x": air_x if air_placed else -1,
			"y": air_y if air_placed else -1,
			"dir": MapEventData.Direction.DOWN,
		},
	}


func get_vehicle_state(vehicle_type: int) -> Dictionary:
	var key := vehicle_type_to_key(vehicle_type)
	if key.is_empty():
		return { "placed": false, "map_id": "", "x": -1, "y": -1, "dir": MapEventData.Direction.DOWN }
	if not vehicles.has(key) or typeof(vehicles[key]) != TYPE_DICTIONARY:
		vehicles[key] = { "placed": false, "map_id": "", "x": -1, "y": -1, "dir": MapEventData.Direction.DOWN }
	return vehicles[key] as Dictionary


func is_vehicle_placed_on_map(vehicle_type: int, map_id: String) -> bool:
	var st := get_vehicle_state(vehicle_type)
	if not bool(st.get("placed", false)):
		return false
	var v_mid := str(st.get("map_id", "")).strip_edges()
	var t_mid := map_id.strip_edges()
	return (not v_mid.is_empty()) and v_mid == t_mid and int(st.get("x", -1)) >= 0 and int(st.get("y", -1)) >= 0


func get_vehicle_pos(vehicle_type: int) -> Vector2i:
	var st := get_vehicle_state(vehicle_type)
	return Vector2i(int(st.get("x", -1)), int(st.get("y", -1)))


func get_vehicle_walk_graphic_path(vehicle_type: int) -> String:
	var vkey := vehicle_type_to_key(vehicle_type)
	if not vkey.is_empty() and vehicle_graphic_overrides.has(vkey):
		var ov := str(vehicle_graphic_overrides[vkey]).strip_edges()
		if not ov.is_empty():
			return ov
	if system_db == null:
		return ""
	match vehicle_type:
		VEHICLE_SHIP:
			return system_db.ship_walk_graphic_path.strip_edges()
		VEHICLE_AIRSHIP:
			return system_db.airship_walk_graphic_path.strip_edges()
		_:
			return ""


func set_vehicle_walk_graphic_path(vehicle_type: int, graphic_path: String) -> void:
	var vkey := vehicle_type_to_key(vehicle_type)
	if vkey.is_empty():
		return
	var clean_path := graphic_path.strip_edges()
	if clean_path.is_empty():
		vehicle_graphic_overrides.erase(vkey)
	else:
		vehicle_graphic_overrides[vkey] = clean_path


func set_window_skin_path_override(skin_path: String) -> void:
	window_skin_path_override = skin_path.strip_edges()
	WindowSkinHelper.set_runtime_window_skin_override(window_skin_path_override)


func get_active_window_skin_path() -> String:
	if not window_skin_path_override.strip_edges().is_empty():
		return window_skin_path_override.strip_edges()
	return WindowSkinHelper.resolve_active_window_skin_path()


func set_actor_graphic(actor_id: String, slot_key: String, value: String) -> bool:
	var aid := actor_id.strip_edges()
	if aid.is_empty():
		var leader := find_party_member("")
		if leader != null and leader.get_source_data() != null and leader.get_source_data().is_ally:
			aid = leader.get_source_data().battler_id
	if aid.is_empty():
		return false
	if slot_key not in ["walk_graphic_path", "map_face_id", "battle_face_id", "status_portrait_path", "cutin_graphic_path"]:
		return false
	_capture_actor_original_graphic(aid, slot_key)
	var clean_val := value.strip_edges()
	var entry: Dictionary = {}
	if actor_graphic_overrides.has(aid) and typeof(actor_graphic_overrides[aid]) == TYPE_DICTIONARY:
		entry = (actor_graphic_overrides[aid] as Dictionary).duplicate()
	entry[slot_key] = clean_val
	actor_graphic_overrides[aid] = entry
	_apply_actor_graphic_override_to_data(aid, slot_key, clean_val)
	return true


func get_actor_graphic(actor_id: String, slot_key: String) -> String:
	var aid := actor_id.strip_edges()
	if aid.is_empty():
		return ""
	if actor_graphic_overrides.has(aid) and typeof(actor_graphic_overrides[aid]) == TYPE_DICTIONARY:
		var entry := actor_graphic_overrides[aid] as Dictionary
		if entry.has(slot_key):
			return str(entry[slot_key]).strip_edges()
	if battler_db != null:
		var b_data: BattlerData = battler_db.get_battler_by_id(aid)
		if b_data != null:
			return str(b_data.get(slot_key)).strip_edges()
	return ""


func _apply_actor_graphic_override_to_data(aid: String, slot_key: String, clean_val: String) -> void:
	_capture_actor_original_graphic(aid, slot_key)
	for m: BattlerState in party:
		if m != null and m.get_source_data() != null and m.get_source_data().battler_id == aid:
			m.get_source_data().set(slot_key, clean_val)
	if reserve_actors.has(aid) and reserve_actors[aid] is BattlerState:
		var rs := reserve_actors[aid] as BattlerState
		if rs.get_source_data() != null:
			rs.get_source_data().set(slot_key, clean_val)
	if battler_db != null:
		var b_data: BattlerData = battler_db.get_battler_by_id(aid)
		if b_data != null and b_data.is_ally:
			b_data.set(slot_key, clean_val)


func _capture_actor_original_graphic(aid: String, slot_key: String) -> void:
	var orig_entry: Dictionary = {}
	if _actor_original_graphics.has(aid) and typeof(_actor_original_graphics[aid]) == TYPE_DICTIONARY:
		orig_entry = _actor_original_graphics[aid] as Dictionary
	if orig_entry.has(slot_key):
		return
	var orig_val := ""
	var found := false
	if battler_db != null:
		var b_data: BattlerData = battler_db.get_battler_by_id(aid)
		if b_data != null:
			orig_val = str(b_data.get(slot_key))
			found = true
	if not found:
		for m: BattlerState in party:
			if m != null and m.get_source_data() != null and m.get_source_data().battler_id == aid:
				orig_val = str(m.get_source_data().get(slot_key))
				found = true
				break
	if found:
		orig_entry[slot_key] = orig_val
		_actor_original_graphics[aid] = orig_entry


func restore_actor_original_graphics(target_actor_id: String = "") -> void:
	var keys_to_restore: Array = []
	if target_actor_id.strip_edges().is_empty():
		keys_to_restore = _actor_original_graphics.keys()
	elif _actor_original_graphics.has(target_actor_id.strip_edges()):
		keys_to_restore = [target_actor_id.strip_edges()]
	for raw_aid in keys_to_restore:
		var aid := str(raw_aid)
		if typeof(_actor_original_graphics[raw_aid]) != TYPE_DICTIONARY:
			continue
		var orig_entry := _actor_original_graphics[raw_aid] as Dictionary
		for raw_slot in orig_entry.keys():
			var slot_key := str(raw_slot)
			var orig_val := str(orig_entry[raw_slot])
			for m: BattlerState in party:
				if m != null and m.get_source_data() != null and m.get_source_data().battler_id == aid:
					m.get_source_data().set(slot_key, orig_val)
			if reserve_actors.has(aid) and reserve_actors[aid] is BattlerState:
				var rs := reserve_actors[aid] as BattlerState
				if rs.get_source_data() != null:
					rs.get_source_data().set(slot_key, orig_val)
			if battler_db != null:
				var b_data: BattlerData = battler_db.get_battler_by_id(aid)
				if b_data != null and b_data.is_ally:
					b_data.set(slot_key, orig_val)
		if target_actor_id.strip_edges().is_empty():
			_actor_original_graphics.erase(raw_aid)
		else:
			_actor_original_graphics.erase(target_actor_id.strip_edges())


func _reapply_all_actor_graphic_overrides() -> void:
	for raw_aid in actor_graphic_overrides.keys():
		var aid := str(raw_aid).strip_edges()
		if aid.is_empty() or typeof(actor_graphic_overrides[raw_aid]) != TYPE_DICTIONARY:
			continue
		var entry := actor_graphic_overrides[raw_aid] as Dictionary
		for raw_slot in entry.keys():
			var slot_key := str(raw_slot).strip_edges()
			if slot_key in ["walk_graphic_path", "map_face_id", "battle_face_id", "status_portrait_path", "cutin_graphic_path"]:
				_apply_actor_graphic_override_to_data(aid, slot_key, str(entry[raw_slot]).strip_edges())


func set_vehicle_location(vehicle_type: int, map_id: String, x: int, y: int, dir: int = -1) -> void:
	var key := vehicle_type_to_key(vehicle_type)
	if key.is_empty():
		return
	var clean_mid := map_id.strip_edges()
	if clean_mid.is_empty() or x < 0 or y < 0:
		clear_vehicle_location(vehicle_type)
		return
	var prev := get_vehicle_state(vehicle_type)
	var next_dir := clampi(dir, 0, 3) if dir >= 0 else clampi(int(prev.get("dir", MapEventData.Direction.DOWN)), 0, 3)
	vehicles[key] = {
		"placed": true,
		"map_id": clean_mid,
		"x": maxi(0, x),
		"y": maxi(0, y),
		"dir": next_dir,
	}


func clear_vehicle_location(vehicle_type: int) -> void:
	var key := vehicle_type_to_key(vehicle_type)
	if key.is_empty():
		return
	vehicles[key] = {
		"placed": false,
		"map_id": "",
		"x": -1,
		"y": -1,
		"dir": MapEventData.Direction.DOWN,
	}
	if current_vehicle == vehicle_type:
		current_vehicle = VEHICLE_NONE


func sync_boarded_vehicle_position(map_id: String, pos: Vector2i, dir: int) -> void:
	if current_vehicle == VEHICLE_NONE:
		return
	set_vehicle_location(current_vehicle, map_id, pos.x, pos.y, dir)


func _serialize_vehicles_for_save() -> Dictionary:
	var out: Dictionary = {}
	for vtype: int in [VEHICLE_SHIP, VEHICLE_AIRSHIP]:
		var key := vehicle_type_to_key(vtype)
		var st := get_vehicle_state(vtype)
		out[key] = {
			"placed": bool(st.get("placed", false)),
			"map_id": str(st.get("map_id", "")),
			"x": int(st.get("x", -1)),
			"y": int(st.get("y", -1)),
			"dir": clampi(int(st.get("dir", MapEventData.Direction.DOWN)), 0, 3),
		}
	return out


func _restore_vehicles_from_save(summary: Dictionary) -> void:
	reset_vehicles_from_system_db()
	if summary.has("current_vehicle"):
		current_vehicle = clampi(int(summary.get("current_vehicle", VEHICLE_NONE)), VEHICLE_NONE, VEHICLE_AIRSHIP)
	var saved_v = summary.get("vehicles", null)
	if typeof(saved_v) == TYPE_DICTIONARY:
		for vtype: int in [VEHICLE_SHIP, VEHICLE_AIRSHIP]:
			var key := vehicle_type_to_key(vtype)
			if not saved_v.has(key) or typeof(saved_v[key]) != TYPE_DICTIONARY:
				continue
			var d: Dictionary = saved_v[key]
			var placed := bool(d.get("placed", false))
			var mid := str(d.get("map_id", "")).strip_edges()
			var vx := int(d.get("x", -1))
			var vy := int(d.get("y", -1))
			var vdir := clampi(int(d.get("dir", MapEventData.Direction.DOWN)), 0, 3)
			if placed and not mid.is_empty() and vx >= 0 and vy >= 0:
				vehicles[key] = {
					"placed": true,
					"map_id": mid,
					"x": vx,
					"y": vy,
					"dir": vdir,
				}
			else:
				vehicles[key] = {
					"placed": false,
					"map_id": "",
					"x": -1,
					"y": -1,
					"dir": MapEventData.Direction.DOWN,
				}


func _sync_member_contexts(state: BattlerState) -> void:
	if state == null:
		return
	state.set_condition_context(condition_db, tag_condition_db, 1)
	state.set_database_context(status_db, element_db)
	state.set_equipment_slot_database(equipment_slot_db)
	state.set_game_system_database(system_db)
	state.set_mastery_database(mastery_db)
	state.set_job_database(job_db)
	var unlocked_jids := PackedStringArray()
	for jk in job_unlock_flags.keys():
		if bool(job_unlock_flags[jk]):
			var jid_str := str(jk).strip_edges()
			if not jid_str.is_empty():
				unlocked_jids.push_back(jid_str)
	state.set_unlocked_job_ids_context(unlocked_jids)
	state.set_runtime_flags(flags)
	state.set_ally_level_cap(ally_level_cap)


func get_save_slot_count() -> int:
	if system_db != null:
		return clampi(int(system_db.save_file_count), 4, 100)
	return SAVE_SLOT_COUNT


func get_currency_unit() -> String:
	if system_db != null:
		var u := system_db.currency_unit.strip_edges()
		if not u.is_empty():
			return u
	return "G"


func get_max_gold() -> int:
	if system_db != null:
		return clampi(int(system_db.max_gold), 0, GOLD_MAX)
	return GOLD_MAX


func is_equipment_ep_enabled() -> bool:
	if system_db != null:
		return bool(system_db.use_equipment_ep)
	return true


func is_item_slot_system_enabled() -> bool:
	if system_db != null:
		return bool(system_db.use_item_slots)
	return false


func is_skill_slot_system_enabled() -> bool:
	if system_db != null:
		return bool(system_db.use_skill_slots)
	return false


func is_skill_slot_cp_enabled() -> bool:
	if system_db != null:
		return bool(system_db.use_skill_slot_cp)
	return false


func is_mastery_menu_enabled() -> bool:
	if system_db != null:
		return bool(system_db.show_menu_mastery_command)
	return false


func is_job_system_enabled() -> bool:
	if system_db != null:
		return int(system_db.job_system_mode) != JobDatabase.JOB_SYSTEM_NONE
	return false


func is_job_menu_enabled() -> bool:
	if system_db != null:
		return bool(system_db.show_menu_job_command) and int(system_db.job_system_mode) != JobDatabase.JOB_SYSTEM_NONE
	return false


func set_job_unlock_flag(job_id: String, enabled: bool) -> void:
	var jid := job_id.strip_edges()
	if jid.is_empty():
		return
	job_unlock_flags[jid] = enabled
	for m: BattlerState in party:
		if m != null:
			_sync_member_contexts(m)
	for aid in reserve_actors.keys():
		var rm = reserve_actors[aid]
		if rm is BattlerState:
			_sync_member_contexts(rm as BattlerState)


func is_job_unlocked_flag(job_id: String) -> bool:
	var jid := job_id.strip_edges()
	return bool(job_unlock_flags.get(jid, false))


func _sync_all_job_contexts() -> void:
	for m: BattlerState in party:
		if m != null:
			_sync_member_contexts(m)
			refresh_member_skills(m, false)
	for aid in reserve_actors.keys():
		var rm = reserve_actors[aid]
		if rm is BattlerState:
			_sync_member_contexts(rm as BattlerState)
			refresh_member_skills(rm as BattlerState, false)


func change_actor_jobs(actor_id: String, job_ids: Array, force: bool = false) -> Dictionary:
	var member := find_party_member(actor_id)
	if member == null:
		var aid := actor_id.strip_edges()
		if not aid.is_empty() and reserve_actors.has(aid) and reserve_actors[aid] is BattlerState:
			member = reserve_actors[aid] as BattlerState
	if member == null or job_db == null:
		return { "ok": false, "message": "対象味方または職業DBが見つかりません。" }
	_sync_member_contexts(member)
	if not member.is_job_system_enabled():
		return { "ok": false, "message": "職業システムが無効です。" }
	var applied := PackedStringArray()
	var failed_msgs := PackedStringArray()
	if member.is_job_multiclass():
		for raw_jid in job_ids:
			var jid := str(raw_jid).strip_edges()
			if jid.is_empty():
				continue
			if force or bool(member.check_job_change(jid, false).get("ok", false)):
				if member.set_job_active(jid, true, force):
					applied.push_back(job_db.get_job_display_name(jid))
			else:
				failed_msgs.push_back(str(member.check_job_change(jid, false).get("message", jid)))
	else:
		# シングルクラス時は先頭1件を優先適用
		for raw_jid in job_ids:
			var jid := str(raw_jid).strip_edges()
			if jid.is_empty():
				continue
			if force or bool(member.check_job_change(jid, false).get("ok", false)):
				if member.set_job_active(jid, true, force):
					applied.push_back(job_db.get_job_display_name(jid))
					break
			else:
				failed_msgs.push_back(str(member.check_job_change(jid, false).get("message", jid)))
	refresh_member_skills(member, false)
	member.sanitize_skill_slots()
	if applied.is_empty():
		return { "ok": false, "message": " / ".join(failed_msgs) if not failed_msgs.is_empty() else "職業を変更できませんでした。" }
	return { "ok": true, "message": "%s の職業を「%s」に変更しました。" % [member.get_display_name(), "、".join(applied)] }


func change_actor_job_levels(actor_id: String, job_ids: Array, target_level: int, operation: String = "set") -> Dictionary:
	var member := find_party_member(actor_id)
	if member == null:
		var aid := actor_id.strip_edges()
		if not aid.is_empty() and reserve_actors.has(aid) and reserve_actors[aid] is BattlerState:
			member = reserve_actors[aid] as BattlerState
	if member == null or job_db == null:
		return { "ok": false, "message": "対象味方または職業DBが見つかりません。" }
	_sync_member_contexts(member)
	var lv := clampi(target_level, 0, 999)
	var changed := 0
	for raw_jid in job_ids:
		var jid := str(raw_jid).strip_edges()
		if jid.is_empty() or member.is_job_locked(jid):
			continue
		var cur_lv := member.get_raw_job_level(jid)
		if operation == "raise":
			if cur_lv < lv:
				member.set_job_level_direct(jid, lv)
				changed += 1
		else:
			member.set_job_level_direct(jid, lv)
			changed += 1
	refresh_member_skills(member, false)
	member.sanitize_skill_slots()
	return { "ok": changed > 0, "changed": changed }


func lock_actor_job_tag(actor_id: String, class_tag: String, locked: bool) -> bool:
	var member := find_party_member(actor_id)
	if member == null:
		var aid := actor_id.strip_edges()
		if not aid.is_empty() and reserve_actors.has(aid) and reserve_actors[aid] is BattlerState:
			member = reserve_actors[aid] as BattlerState
	if member == null:
		return false
	member.set_runtime_job_tag_lock(class_tag, locked)
	return true


func toggle_member_job_active(member_idx: int, job_id: String) -> Dictionary:
	if member_idx < 0 or member_idx >= party.size():
		return { "ok": false, "message": "対象キャラクターが見つかりません。" }
	var m := party[member_idx]
	if m == null or job_db == null:
		return { "ok": false, "message": "対象キャラクターまたは職業DBが無効です。" }
	_sync_member_contexts(m)
	if m.is_job_multiclass():
		return { "ok": false, "message": "マルチクラス制では職業レベル1以上で自動所属（Lv0で自動解除）されます。" }
	var jid := job_id.strip_edges()
	var jname := job_db.get_job_display_name(jid)
	if m.is_job_active(jid):
		if not m.set_job_active(jid, false, false):
			return { "ok": false, "message": "「%s」はロックまたは変更禁止のため外せません。" % jname }
		refresh_member_skills(m, false)
		m.sanitize_skill_slots()
		return { "ok": true, "message": "%s の職業「%s」を解除しました。" % [m.get_display_name(), jname] }
	var chk := m.check_job_change(jid, false)
	if not bool(chk.get("ok", false)):
		return chk
	if not m.set_job_active(jid, true, false):
		return { "ok": false, "message": "「%s」へ転職できませんでした（現在の職業がロック中の可能性があります）。" % jname }
	refresh_member_skills(m, false)
	m.sanitize_skill_slots()
	return { "ok": true, "message": "%s は「%s」になった！" % [m.get_display_name(), jname] }


func allocate_member_job_point(member_idx: int, job_id: String) -> Dictionary:
	if member_idx < 0 or member_idx >= party.size():
		return { "ok": false, "message": "対象キャラクターが見つかりません。" }
	var m := party[member_idx]
	if m == null or job_db == null:
		return { "ok": false, "message": "対象キャラクターまたは職業DBが無効です。" }
	_sync_member_contexts(m)
	var chk := m.check_job_point_allocate(job_id)
	if not bool(chk.get("ok", false)):
		return chk
	if not m.allocate_job_point_level(job_id):
		return { "ok": false, "message": "職業ポイントの割り振りに失敗しました。" }
	refresh_member_skills(m, false)
	return { "ok": true, "message": "%s の「%s」が Lv%d になった！" % [m.get_display_name(), job_db.get_job_display_name(job_id), m.get_raw_job_level(job_id)] }


func deallocate_member_job_point(member_idx: int, job_id: String) -> Dictionary:
	if member_idx < 0 or member_idx >= party.size():
		return { "ok": false, "message": "対象キャラクターが見つかりません。" }
	var m := party[member_idx]
	if m == null or job_db == null:
		return { "ok": false, "message": "対象キャラクターまたは職業DBが無効です。" }
	_sync_member_contexts(m)
	var before_lvs := m.get_job_levels_for_save()
	var before_actives := m.get_active_job_ids()
	var before_pts := m.get_job_points()
	if not m.deallocate_job_point_level(job_id):
		return { "ok": false, "message": "この職業のレベルは下げられません（未割振またはロック中）。" }
	refresh_member_skills(m, false)
	m.sanitize_skill_slots()
	var reset_names := PackedStringArray()
	var target_id := job_id.strip_edges()
	for k in before_lvs.keys():
		var kid := str(k)
		if kid == target_id:
			continue
		if int(before_lvs[k]) > 0 and m.get_raw_job_level(kid) <= 0:
			reset_names.push_back(job_db.get_job_display_name(kid))
	for aid: String in before_actives:
		if aid == target_id:
			continue
		if not m.is_job_active(aid):
			var dname := job_db.get_job_display_name(aid)
			if not reset_names.has(dname):
				reset_names.push_back(dname)
	var refunded_total := maxi(0, m.get_job_points() - before_pts)
	var msg := "%s の「%s」を Lv%d に下げました。" % [m.get_display_name(), job_db.get_job_display_name(job_id), m.get_raw_job_level(job_id)]
	if not reset_names.is_empty():
		msg += "（前提未達のため初期化・所属解除: %s / 返還計: %d pt）" % ["・".join(reset_names), refunded_total]
	return { "ok": true, "reset_jobs": reset_names, "refunded_points": refunded_total, "message": msg }


func reset_member_job_points(member_idx: int) -> Dictionary:
	if member_idx < 0 or member_idx >= party.size():
		return { "ok": false, "message": "対象キャラクターが見つかりません。" }
	var m := party[member_idx]
	if m == null:
		return { "ok": false, "message": "対象キャラクターが無効です。" }
	_sync_member_contexts(m)
	var refunded := m.reset_all_job_points()
	refresh_member_skills(m, false)
	var san := m.sanitize_skill_slots()
	var removed_ids: PackedStringArray = san.get("removed_skill_ids", PackedStringArray())
	var msg := "%s の職業ポイント割り振りを一括初期化しました（返還: %d pt）。" % [m.get_display_name(), refunded]
	if not removed_ids.is_empty():
		msg += "\n忘却等によりスキルスロットから自動解除: %s" % _format_removed_skill_names(m, removed_ids)
	return { "ok": true, "refunded_points": refunded, "removed_skill_ids": removed_ids, "message": msg }


## 戦闘勝利時の職業経験値付与（職業経験値制でのみ有効）
func grant_battle_job_exp(troop_id: String) -> Dictionary:
	if system_db == null or int(system_db.job_system_mode) != JobDatabase.JOB_SYSTEM_EXP or enemy_troop_db == null:
		return { "ok": false, "granted": 0 }
	var troop: EnemyTroopData = enemy_troop_db.get_troop_by_id(troop_id.strip_edges())
	if troop == null or troop.reward_job_exp <= 0:
		return { "ok": false, "granted": 0 }
	var cap_lv := troop.job_exp_level_cap
	var granted_members := 0
	for m: BattlerState in party:
		if m == null or not m.is_alive():
			continue
		if cap_lv > 0 and m.get_level() > cap_lv:
			continue
		_sync_member_contexts(m)
		var actives := m.get_active_job_ids()
		if actives.is_empty():
			continue
		for jid: String in actives:
			m.gain_job_exp(jid, troop.reward_job_exp)
		refresh_member_skills(m, false)
		granted_members += 1
	return { "ok": true, "granted": granted_members, "job_exp": troop.reward_job_exp }


func _format_removed_mastery_names(removed_ids: PackedStringArray) -> String:
	var names := PackedStringArray()
	for mid: String in removed_ids:
		if mastery_db != null:
			names.push_back(mastery_db.get_mastery_display_name(mid))
		else:
			names.push_back(mid)
	return "、".join(names)


func _format_removed_skill_names(member: BattlerState, removed_ids: PackedStringArray) -> String:
	var names := PackedStringArray()
	for sid: String in removed_ids:
		var sk := get_item_data(sid)
		if sk != null and not sk.display_name.is_empty():
			names.push_back(sk.display_name)
		elif member != null:
			var lsk := member.find_learned_skill_by_id(sid)
			names.push_back(lsk.display_name if (lsk != null and not lsk.display_name.is_empty()) else sid)
		else:
			names.push_back(sid)
	return "、".join(names)


func equip_member_skill_slot(member_idx: int, skill_id: String) -> Dictionary:
	if member_idx < 0 or member_idx >= party.size():
		return { "ok": false, "message": "対象キャラクターが見つかりません。" }
	var m := party[member_idx]
	if m == null:
		return { "ok": false, "message": "対象キャラクターが無効です。" }
	_sync_member_contexts(m)
	var check := m.check_skill_slot_equip(skill_id)
	if not bool(check.get("ok", false)):
		return { "ok": false, "reason": str(check.get("reason", "")), "message": str(check.get("message", "セットできません。")) }
	if not m.equip_skill_slot(skill_id):
		return { "ok": false, "message": "スキルスロットへのセットに失敗しました。" }
	var sk := m.find_learned_skill_by_id(skill_id)
	var sname := sk.display_name if sk != null else skill_id
	return { "ok": true, "message": "%s のスキルスロットに「%s」をセットしました。" % [m.get_display_name(), sname] }


func unequip_member_skill_slot(member_idx: int, skill_id: String) -> Dictionary:
	if member_idx < 0 or member_idx >= party.size():
		return { "ok": false, "message": "対象キャラクターが見つかりません。" }
	var m := party[member_idx]
	if m == null:
		return { "ok": false, "message": "対象キャラクターが無効です。" }
	_sync_member_contexts(m)
	if not m.unequip_skill_slot(skill_id):
		return { "ok": false, "message": "指定スキルはセットされていません。" }
	var sk := m.find_learned_skill_by_id(skill_id)
	var sname := sk.display_name if sk != null else skill_id
	return { "ok": true, "message": "%s のスキルスロットから「%s」を外しました。" % [m.get_display_name(), sname] }


func check_mastery_level_up(member: BattlerState, mastery_id: String) -> Dictionary:
	if member == null or mastery_db == null:
		return { "ok": false, "reason": "invalid", "next_cost": 0, "message": "極意強化DBが読み込まれていません。" }
	_sync_member_contexts(member)
	var mid := mastery_id.strip_edges()
	var mdata: MasteryData = mastery_db.get_mastery_by_id(mid)
	if mdata == null:
		return { "ok": false, "reason": "not_found", "next_cost": 0, "message": "指定された極意が見つかりません。" }
	var unlocked := member.get_unlocked_mastery_ids()
	if not unlocked.has(mid):
		return { "ok": false, "reason": "locked", "next_cost": 0, "message": "未解放の極意です。" }
	var cur_lv := member.get_raw_mastery_level(mid)
	var max_lv := mdata.get_max_level()
	if cur_lv >= max_lv:
		return { "ok": false, "reason": "max_level", "next_cost": 0, "message": "すでに最大レベルです。" }
	if not member.are_mastery_requirements_met(mid):
		return { "ok": false, "reason": "requirements_not_met", "next_cost": mdata.get_required_points_for_step(cur_lv), "message": "必要極意の条件を満たしていません。" }
	var next_cost := mdata.get_required_points_for_step(cur_lv)
	if member.get_remaining_cp() < next_cost:
		return { "ok": false, "reason": "insufficient_cp", "next_cost": next_cost, "message": "残りCPが不足しています（必要: %d / 残り: %d）。" % [next_cost, member.get_remaining_cp()] }
	return { "ok": true, "reason": "", "next_cost": next_cost, "message": "" }


func level_up_member_mastery(member_idx: int, mastery_id: String) -> Dictionary:
	if member_idx < 0 or member_idx >= party.size():
		return { "ok": false, "message": "対象キャラクターが見つかりません。" }
	var m := party[member_idx]
	if m == null or mastery_db == null:
		return { "ok": false, "message": "対象キャラクターまたは極意強化DBが無効です。" }
	_sync_member_contexts(m)
	var mid := mastery_id.strip_edges()
	var check := check_mastery_level_up(m, mid)
	if not bool(check.get("ok", false)):
		return check
	var before_unlocked := m.get_unlocked_mastery_ids()
	var next_lv := m.get_raw_mastery_level(mid) + 1
	m.set_mastery_level(mid, next_lv)
	refresh_member_skills(m, false)
	var after_unlocked := m.get_unlocked_mastery_ids()
	var newly_unlocked := PackedStringArray()
	for uid: String in after_unlocked:
		if not before_unlocked.has(uid):
			newly_unlocked.push_back(mastery_db.get_mastery_display_name(uid))
	var mdata: MasteryData = mastery_db.get_mastery_by_id(mid)
	var mname := mdata.display_name if mdata != null else mid
	var msg := "%s の極意「%s」が Lv%d になった！" % [m.get_display_name(), mname, next_lv]
	if mdata != null and next_lv - 1 < mdata.skill_learns.size():
		var sentry := mdata.skill_learns[next_lv - 1] as MasterySkillLearnEntry
		if sentry != null and not sentry.skill_id.is_empty():
			var sk := get_item_data(sentry.skill_id)
			if sk != null and not sk.display_name.is_empty():
				msg += "（スキル「%s」習得）" % sk.display_name
	if not newly_unlocked.is_empty():
		msg += "（派生極意「%s」解放）" % "、".join(newly_unlocked)
	return { "ok": true, "level": next_lv, "newly_unlocked": newly_unlocked, "message": msg }


func reset_member_masteries(member_idx: int) -> Dictionary:
	if member_idx < 0 or member_idx >= party.size():
		return { "ok": false, "message": "対象キャラクターが見つかりません。" }
	var m := party[member_idx]
	if m == null:
		return { "ok": false, "message": "対象キャラクターが無効です。" }
	_sync_member_contexts(m)
	var refunded := m.get_used_mastery_cp()
	m.clear_mastery_levels()
	refresh_member_skills(m, false)
	var san := m.sanitize_skill_slots()
	var removed_ids: PackedStringArray = san.get("removed_skill_ids", PackedStringArray())
	var msg := "%s の極意強化を一括リセットしました（返還CP: %d）。" % [m.get_display_name(), refunded]
	if not removed_ids.is_empty():
		msg += "\n忘却等によりスキルスロットから自動解除: %s" % _format_removed_skill_names(m, removed_ids)
	return { "ok": true, "refunded_cp": refunded, "removed_skill_ids": removed_ids, "message": msg }


func set_member_item_slot(member_idx: int, slot_idx: int, item_id: String) -> Dictionary:
	if member_idx < 0 or member_idx >= party.size():
		return { "ok": false, "message": "対象キャラクターが見つかりません。" }
	var m := party[member_idx]
	if m == null:
		return { "ok": false, "message": "対象キャラクターが無効です。" }
	var max_slots := m.get_max_item_slots()
	if slot_idx < 0 or slot_idx >= max_slots:
		return { "ok": false, "message": "スロット番号が範囲外です（最大 %d 枠）。" % max_slots }
	var clean_id := item_id.strip_edges()
	if clean_id.is_empty():
		return clear_member_item_slot(member_idx, slot_idx)
	var cur_id := m.get_item_slot_at(slot_idx).strip_edges()
	# 同一アイテムが既にセットされている場合は何もせず終了する
	if cur_id == clean_id:
		var same_item := get_item_data(clean_id)
		var same_name := same_item.display_name if same_item != null else clean_id
		return { "ok": true, "unchanged": true, "message": "%s のアイテムスロット %d にはすでに「%s」がセットされています。" % [m.get_display_name(), slot_idx + 1, same_name] }
	var item := get_item_data(clean_id)
	if item == null:
		return { "ok": false, "message": "指定されたアイテムが見つかりません。" }
	# 共有インベントリの在庫チェック
	if get_item_count(clean_id) < 1:
		return { "ok": false, "message": "共有インベントリに「%s」がありません。" % item.display_name }
	# 既に別のアイテムが装備されていた場合は、上書き前に共有インベントリへ +1 して返却（上限クランプによる消失を防止）
	if not cur_id.is_empty():
		inventory_items[cur_id] = get_item_count(cur_id) + 1
	# 新しく装備するアイテムを共有インベントリから -1（0 になったらキー削除）
	add_item(clean_id, -1)
	if not m.set_item_slot(slot_idx, clean_id):
		# 万一セットに失敗した場合はインベントリ変更をロールバック
		inventory_items[clean_id] = get_item_count(clean_id) + 1
		if not cur_id.is_empty():
			add_item(cur_id, -1)
		return { "ok": false, "message": "アイテムスロットへの設定に失敗しました。" }
	var prev_note := ""
	if not cur_id.is_empty():
		var prev_item := get_item_data(cur_id)
		var prev_name := prev_item.display_name if prev_item != null else cur_id
		prev_note = "（「%s」を所持品へ返却）" % prev_name
	return { "ok": true, "unchanged": false, "message": "%s のアイテムスロット %d に「%s」を装備しました。%s" % [m.get_display_name(), slot_idx + 1, item.display_name, prev_note] }


func clear_member_item_slot(member_idx: int, slot_idx: int) -> Dictionary:
	if member_idx < 0 or member_idx >= party.size():
		return { "ok": false, "message": "対象キャラクターが見つかりません。" }
	var m := party[member_idx]
	if m == null:
		return { "ok": false, "message": "対象キャラクターが無効です。" }
	var max_slots := m.get_max_item_slots()
	if slot_idx < 0 or slot_idx >= max_slots:
		return { "ok": false, "message": "スロット番号が範囲外です（最大 %d 枠）。" % max_slots }
	var cur_id := m.get_item_slot_at(slot_idx).strip_edges()
	# 空きスロットなら処理しない
	if cur_id.is_empty():
		return { "ok": false, "message": "対象スロットはすでに空です。" }
	# 共有インベントリへ +1 して返却（上限クランプによる消失を防止）
	inventory_items[cur_id] = get_item_count(cur_id) + 1
	m.clear_item_slot(slot_idx)
	var item := get_item_data(cur_id)
	var dname := item.display_name if item != null else cur_id
	return { "ok": true, "unchanged": false, "message": "%s のアイテムスロット %d から「%s」を外して所持品に戻しました。" % [m.get_display_name(), slot_idx + 1, dname] }


func is_custom_stat_shown(custom_index: int) -> bool:
	if system_db != null:
		return bool(system_db.is_custom_stat_shown(custom_index))
	return true


func set_ally_level_cap(cap: int) -> void:
	ally_level_cap = clampi(cap, 0, 999)
	for m: BattlerState in party:
		if m != null:
			m.set_ally_level_cap(ally_level_cap)
	for aid in reserve_actors.keys():
		var rm = reserve_actors[aid]
		if rm is BattlerState:
			(rm as BattlerState).set_ally_level_cap(ally_level_cap)


func set_enemy_level_cap(cap: int) -> void:
	enemy_level_cap = clampi(cap, 0, 999)


func set_current_difficulty_id(diff_id: String) -> void:
	current_difficulty_id = diff_id.strip_edges()


func set_battle_background_override_id(bg_id: String) -> void:
	current_battle_background_override_id = bg_id.strip_edges()


func set_tileset_id_override(tileset_id: String) -> void:
	current_tileset_id_override = tileset_id.strip_edges()


func clear_tileset_id_override() -> void:
	current_tileset_id_override = ""


func get_tileset_id_override() -> String:
	return current_tileset_id_override.strip_edges()


func get_selectable_difficulties() -> Array[BattleDifficultyData]:
	var result: Array[BattleDifficultyData] = []
	if battle_difficulty_db == null:
		return result
	for entry in battle_difficulty_db.difficulties:
		var d := entry as BattleDifficultyData
		if d == null:
			continue
		var flag_key := d.selectable_flag_key.strip_edges()
		if flag_key.is_empty() or get_flag(flag_key):
			result.append(d)
	return result


func _sync_all_flag_contexts() -> void:
	if condition_db != null:
		condition_db.set_runtime_flags(flags)
	for m: BattlerState in party:
		if m != null:
			m.set_runtime_flags(flags)
	for aid in reserve_actors.keys():
		var rm = reserve_actors[aid]
		if rm is BattlerState:
			(rm as BattlerState).set_runtime_flags(flags)
	sync_party_formations()


## システムDBのパーティ人数別隊列設定 (1〜10人) を現在のパーティメンバー全員へ反映する
## 生存メンバーのうち最も前の行 (formation_row が最小) を基準に、動的に後列判定を更新する
func sync_party_formations() -> void:
	var psize := party.size()
	if psize <= 0:
		return
	var clamped_size := clampi(psize, 1, 10)
	for i in range(psize):
		var m: BattlerState = party[i]
		if m == null:
			continue
		var r: int = system_db.get_party_member_row(clamped_size, i) if system_db != null else GameSystemDatabase.get_default_formation_row(clamped_size, i)
		var c: int = system_db.get_party_member_col(clamped_size, i) if system_db != null else GameSystemDatabase.get_default_formation_col(clamped_size, i)
		m.set_formation(r, c)
	var front_row := -1
	for m: BattlerState in party:
		if m == null or not m.is_alive() or m.is_escaped():
			continue
		var r := m.get_formation_row()
		if front_row < 0 or r < front_row:
			front_row = r
	if front_row >= 0:
		for m: BattlerState in party:
			if m == null:
				continue
			m.set_back_row_active(m.get_formation_row() > front_row)


## 先頭パーティメンバーに設定された味方歩行画像パスを返す（パーティ未加入・未設定時は味方バトラーDBからフォールバック）
func get_leader_walk_graphic_path() -> String:
	if not party.is_empty() and party[0] != null:
		var src: BattlerData = party[0].get_source_data()
		if src != null:
			var ov := get_actor_graphic(src.battler_id, "walk_graphic_path")
			if not ov.is_empty():
				return ov
			if not src.walk_graphic_path.strip_edges().is_empty():
				return src.walk_graphic_path.strip_edges()
	if battler_db != null:
		for b: BattlerData in battler_db.battlers:
			if b != null and b.is_ally:
				var ov2 := get_actor_graphic(b.battler_id, "walk_graphic_path")
				if not ov2.is_empty():
					return ov2
				if not b.walk_graphic_path.strip_edges().is_empty():
					return b.walk_graphic_path.strip_edges()
	return ""


## 指定パーティインデックスのメンバーの歩行画像パスを返す（未設定時は空文字）
func get_member_walk_graphic_path(member_idx: int) -> String:
	if member_idx < 0 or member_idx >= party.size():
		return ""
	var m: BattlerState = party[member_idx]
	if m == null:
		return ""
	var src: BattlerData = m.get_source_data()
	if src == null:
		return ""
	return get_actor_graphic(src.battler_id, "walk_graphic_path")


## パーティ全員分の歩行画像パスを隊列順で返す
func get_party_walk_graphic_paths() -> PackedStringArray:
	var out := PackedStringArray()
	for i in range(party.size()):
		if i == 0:
			out.push_back(get_leader_walk_graphic_path())
		else:
			out.push_back(get_member_walk_graphic_path(i))
	return out


## システムDBでメニューの「並び替え」コマンドが表示有効になっているか返す
func is_formation_menu_shown() -> bool:
	if system_db != null:
		return bool(system_db.show_menu_formation_command)
	return true


## 現在の状態でメニューからの並び替えが実行可能か返す（禁止フラグ・2人以上条件）
func can_execute_formation() -> bool:
	return (not formation_disabled) and party.size() >= 2


## 並び替えが実行できない理由メッセージを返す（実行可能な場合は空文字）
func get_formation_disabled_reason() -> String:
	if formation_disabled:
		return "現在は並び替えが禁止されています。"
	if party.size() < 2:
		return "パーティメンバーが2人以上いないため並び替えできません。"
	return ""


## 味方ごとの並び替え個別禁止フラグを設定する（true=禁止 / false=許可）
func set_actor_formation_locked(actor_id: String, locked: bool) -> void:
	var aid := actor_id.strip_edges()
	if aid.is_empty():
		return
	if locked:
		actor_formation_locks[aid] = true
	else:
		actor_formation_locks.erase(aid)


## 指定味方IDが並び替え個別禁止になっているか返す
func is_actor_formation_locked(actor_id: String) -> bool:
	var aid := actor_id.strip_edges()
	if aid.is_empty():
		return false
	return bool(actor_formation_locks.get(aid, false))


## 指定パーティインデックスのメンバーが並び替え個別禁止になっているか返す
func is_party_member_formation_locked(member_idx: int) -> bool:
	if member_idx < 0 or member_idx >= party.size():
		return false
	var m: BattlerState = party[member_idx]
	if m == null or m.get_source_data() == null:
		return false
	return is_actor_formation_locked(m.get_source_data().battler_id)


func find_party_member_index(actor_id: String) -> int:
	var aid := actor_id.strip_edges()
	if aid.is_empty():
		return -1
	for i in range(party.size()):
		var m: BattlerState = party[i]
		if m != null and m.get_source_data() != null and m.get_source_data().battler_id == aid:
			return i
	return -1


## 味方ごとの装備変更個別禁止フラグを設定する（true=禁止 / false=許可）
func set_actor_equip_locked(actor_id: String, locked: bool) -> void:
	var aid := actor_id.strip_edges()
	if aid.is_empty():
		return
	if locked:
		actor_equip_locks[aid] = true
	else:
		actor_equip_locks.erase(aid)


func is_actor_equip_locked(actor_id: String) -> bool:
	var aid := actor_id.strip_edges()
	if aid.is_empty():
		return false
	return bool(actor_equip_locks.get(aid, false))


func is_party_member_equip_locked(member_idx: int) -> bool:
	if member_idx < 0 or member_idx >= party.size():
		return false
	var m: BattlerState = party[member_idx]
	if m == null or m.get_source_data() == null:
		return false
	return is_actor_equip_locked(m.get_source_data().battler_id)


## 極意強化の増減（覚える / 忘れる）。パーティ・控えの両方を対象とする。
func change_actor_mastery(actor_id: String, mastery_id: String, operation: String) -> Dictionary:
	var aid := actor_id.strip_edges()
	var mid := mastery_id.strip_edges()
	if aid.is_empty() or mid.is_empty():
		return { "ok": false, "message": "対象味方または極意IDが空です。" }
	var target: BattlerState = find_party_member(aid)
	if target == null and reserve_actors.has(aid) and reserve_actors[aid] is BattlerState:
		target = reserve_actors[aid] as BattlerState
	if target == null:
		return { "ok": false, "message": "対象味方が見つかりません。" }
	_sync_member_contexts(target)
	if operation == "remove":
		target.forget_mastery(mid)
		target.sanitize_masteries()
		refresh_member_skills(target, false)
		target.sanitize_skill_slots()
		return { "ok": true, "message": "%s は極意「%s」を忘れた。" % [target.get_display_name(), mid] }
	else:
		target.learn_mastery(mid)
		refresh_member_skills(target, false)
		return { "ok": true, "message": "%s は極意「%s」を覚えた。" % [target.get_display_name(), mid] }


## イベントコマンド「スキルのセット」：スキルスロット制有効時のみスロットにセット／解除する。
## 空きやCP不足・未セットの場合はエラーを出さず安全にスルーする。
func set_actor_skill_slot_by_event(actor_id: String, skill_id: String, operation: String) -> Dictionary:
	if not is_skill_slot_system_enabled():
		return { "ok": false, "skipped": true, "reason": "disabled", "message": "スキルスロット制が無効のためスルーしました。" }
	var aid := actor_id.strip_edges()
	var sid := skill_id.strip_edges()
	if aid.is_empty() or sid.is_empty():
		return { "ok": false, "skipped": true, "reason": "invalid_id", "message": "対象味方またはスキルIDが空のためスルーしました。" }
	var target: BattlerState = find_party_member(aid)
	if target == null and reserve_actors.has(aid) and reserve_actors[aid] is BattlerState:
		target = reserve_actors[aid] as BattlerState
	if target == null:
		return { "ok": false, "skipped": true, "reason": "not_found", "message": "対象味方が見つからないためスルーしました。" }
	_sync_member_contexts(target)
	refresh_member_skills(target, false)
	if operation == "unequip":
		var un_ok := target.unequip_skill_slot(sid)
		return { "ok": un_ok, "skipped": not un_ok, "reason": "unequipped" if un_ok else "not_equipped" }
	else:
		var check := target.check_skill_slot_equip(sid)
		if not bool(check.get("ok", false)):
			return { "ok": false, "skipped": true, "reason": str(check.get("reason", "cannot_equip")) }
		var eq_ok := target.equip_skill_slot(sid)
		return { "ok": eq_ok, "skipped": not eq_ok, "reason": "equipped" if eq_ok else "failed" }


## イベントコマンド「アイテムのランダム獲得」：獲得優先度の重み付き抽選で1件獲得する。
func grant_random_item(candidates: Array) -> Dictionary:
	var valid_entries: Array[Dictionary] = []
	var total_weight: int = 0
	for raw in candidates:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = raw
		var w := maxi(0, int(entry.get("priority", 1)))
		if w <= 0:
			continue
		var kind := str(entry.get("kind", "item")).strip_edges()
		if kind == "item":
			var iid := str(entry.get("item_id", "")).strip_edges()
			if iid.is_empty():
				continue
		elif kind == "equipment":
			var eid := str(entry.get("equipment_id", "")).strip_edges()
			if eid.is_empty():
				continue
		elif kind == "forged_equipment":
			var feid := str(entry.get("forged_equipment_id", "")).strip_edges()
			if feid.is_empty():
				continue
		else:
			continue
		valid_entries.append(entry)
		total_weight += w

	if valid_entries.is_empty() or total_weight <= 0:
		return { "ok": false, "skipped": true, "reason": "no_candidates", "message": "有効な獲得候補がありません。" }

	var roll := randi_range(1, total_weight)
	var acc := 0
	var chosen: Dictionary = valid_entries[valid_entries.size() - 1]
	for entry: Dictionary in valid_entries:
		acc += maxi(0, int(entry.get("priority", 1)))
		if roll <= acc:
			chosen = entry
			break

	var c_kind := str(chosen.get("kind", "item")).strip_edges()
	match c_kind:
		"item":
			var iid := str(chosen.get("item_id", "")).strip_edges()
			var qty := clampi(int(chosen.get("count", 1)), 0, 999999)
			if qty > 0:
				add_item(iid, qty)
			return { "ok": true, "kind": "item", "id": iid, "count": qty }
		"equipment":
			var eid := str(chosen.get("equipment_id", "")).strip_edges()
			var qty := clampi(int(chosen.get("count", 1)), 0, 999999)
			if qty > 0:
				add_equipment(eid, qty)
			return { "ok": true, "kind": "equipment", "id": eid, "count": qty }
		"forged_equipment":
			var feid := str(chosen.get("forged_equipment_id", "")).strip_edges()
			var lv := clampi(int(chosen.get("equip_level", 1)), 1, 999)
			var affix := clampi(int(chosen.get("affix_count", 0)), 0, 6)
			var fres := grant_forged_equipment(feid, lv, affix)
			fres["kind"] = "forged_equipment"
			fres["id"] = feid
			return fres
	return { "ok": false, "skipped": true }


## イベントコマンド「アイテムの退避」：現在バッグにあるアイテム／装備／未装備錬成装備を指定スロット(1〜20)に退避し、バッグから外す。
func stash_inventory(slot_idx: int) -> Dictionary:
	var s_idx := clampi(slot_idx, 1, 20)
	var skey := str(s_idx)

	var unequipped_forged: Array = []
	var keep_forged: Dictionary = {}
	for fid_raw in forged_instances.keys():
		var fid := str(fid_raw)
		var inst := forged_instances[fid_raw] as ForgedEquipmentInstance
		if inst == null:
			continue
		if is_forged_instance_equipped(fid):
			keep_forged[fid] = inst
		else:
			unequipped_forged.append(inst.to_save_dict())

	# 既存スロットに退避データが残っている場合はマージして上書き消失を防ぐ
	var prev_stash: Dictionary = (inventory_stashes.get(skey, {}) as Dictionary) if typeof(inventory_stashes.get(skey, null)) == TYPE_DICTIONARY else {}
	var next_items: Dictionary = (prev_stash.get("items", {}) as Dictionary).duplicate(true) if typeof(prev_stash.get("items", null)) == TYPE_DICTIONARY else {}
	for k in inventory_items.keys():
		var iid := str(k)
		next_items[iid] = int(next_items.get(iid, 0)) + maxi(0, int(inventory_items[k]))

	var next_equips: Dictionary = (prev_stash.get("equipments", {}) as Dictionary).duplicate(true) if typeof(prev_stash.get("equipments", null)) == TYPE_DICTIONARY else {}
	for k in inventory_equipments.keys():
		var eid := str(k)
		next_equips[eid] = int(next_equips.get(eid, 0)) + maxi(0, int(inventory_equipments[k]))

	var next_forged: Array = (prev_stash.get("forged_instances", []) as Array).duplicate(true) if typeof(prev_stash.get("forged_instances", null)) == TYPE_ARRAY else []
	for row in unequipped_forged:
		next_forged.append(row)

	inventory_stashes[skey] = {
		"items": next_items,
		"equipments": next_equips,
		"forged_instances": next_forged,
	}
	inventory_items.clear()
	inventory_equipments.clear()
	forged_instances = keep_forged
	return { "ok": true, "slot": s_idx, "message": "所持品を退避スロット %d に退避しました。" % s_idx }


## イベントコマンド「アイテムの復元」：指定スロット(1〜20)に退避したアイテム／装備／錬成装備をバッグへ戻す。
func restore_inventory(slot_idx: int) -> Dictionary:
	var s_idx := clampi(slot_idx, 1, 20)
	var skey := str(s_idx)
	if not inventory_stashes.has(skey) or typeof(inventory_stashes[skey]) != TYPE_DICTIONARY:
		return { "ok": false, "skipped": true, "slot": s_idx, "message": "退避スロット %d は空です。" % s_idx }
	var stash: Dictionary = inventory_stashes[skey]
	var saved_items = stash.get("items", {})
	if typeof(saved_items) == TYPE_DICTIONARY:
		for k in saved_items.keys():
			var qty := maxi(0, int(saved_items[k]))
			if qty > 0:
				add_item(str(k), qty)
	var saved_equips = stash.get("equipments", {})
	if typeof(saved_equips) == TYPE_DICTIONARY:
		for k in saved_equips.keys():
			var qty := maxi(0, int(saved_equips[k]))
			if qty > 0:
				add_equipment(str(k), qty)
	var saved_forged = stash.get("forged_instances", [])
	if typeof(saved_forged) == TYPE_ARRAY:
		for row in saved_forged:
			if typeof(row) != TYPE_DICTIONARY:
				continue
			var inst := ForgedEquipmentInstance.from_save_dict(row as Dictionary)
			if inst == null or inst.instance_id.is_empty():
				continue
			if forged_instances.has(inst.instance_id):
				inst.instance_id = _generate_forged_instance_id()
			else:
				var parts := inst.instance_id.split("_")
				if parts.size() >= 2:
					var tail := parts[parts.size() - 1]
					if tail.is_valid_int():
						_next_forged_instance_seq = maxi(_next_forged_instance_seq, int(tail) + 1)
			forged_instances[inst.instance_id] = inst
	inventory_stashes.erase(skey)
	return { "ok": true, "slot": s_idx, "message": "退避スロット %d の所持品を復元しました。" % s_idx }


## パーティメンバー2名の順番を入れ替える（全体禁止・人数制限・個別禁止を検証し、隊列情報も同期）
func swap_party_members(index_a: int, index_b: int) -> Dictionary:
	if formation_disabled:
		return { "ok": false, "reason": "formation_disabled", "message": "現在は並び替えが禁止されています。" }
	if party.size() < 2:
		return { "ok": false, "reason": "party_too_small", "message": "パーティメンバーが2人以上いないため並び替えできません。" }
	if index_a < 0 or index_a >= party.size() or index_b < 0 or index_b >= party.size():
		return { "ok": false, "reason": "out_of_range", "message": "指定されたメンバー番号が範囲外です。" }
	if index_a == index_b:
		return { "ok": false, "reason": "same_member", "message": "同じメンバーが選択されました。" }
	if is_party_member_formation_locked(index_a):
		var name_a := party[index_a].get_display_name() if party[index_a] != null else ""
		return { "ok": false, "reason": "actor_locked", "message": "%s は並び替えが禁止されています。" % name_a }
	if is_party_member_formation_locked(index_b):
		var name_b := party[index_b].get_display_name() if party[index_b] != null else ""
		return { "ok": false, "reason": "actor_locked", "message": "%s は並び替えが禁止されています。" % name_b }

	var before_a := party[index_a].get_display_name() if party[index_a] != null else ""
	var before_b := party[index_b].get_display_name() if party[index_b] != null else ""
	var tmp: BattlerState = party[index_a]
	party[index_a] = party[index_b]
	party[index_b] = tmp
	sync_party_formations()
	return {
		"ok": true,
		"reason": "swapped",
		"message": "%s と %s の順番を入れ替えました。" % [before_a, before_b],
	}


## システム禁止フラグの設定 ("save" | "menu" | "encounter" | "formation")
func set_system_restriction(flag_target: String, disabled: bool) -> void:
	match flag_target:
		"save":
			save_disabled = disabled
		"menu":
			menu_disabled = disabled
		"encounter":
			encounter_disabled = disabled
		"formation":
			formation_disabled = disabled


func is_system_restricted(flag_target: String) -> bool:
	match flag_target:
		"save":
			return save_disabled
		"menu":
			return menu_disabled
		"encounter":
			return encounter_disabled
		"formation":
			return formation_disabled
	return false


func set_map_name_display_enabled(enabled: bool) -> void:
	map_name_display_enabled = enabled


func set_player_transparent(transparent: bool) -> void:
	player_transparent = transparent


func set_followers_enabled(enabled: bool) -> void:
	followers_enabled = enabled


## タイマーを始動する（分: 0〜99、秒: 0〜59 にクランプ）
func start_timer(minutes: int, seconds: int) -> void:
	var m := clampi(minutes, 0, 99)
	var s := clampi(seconds, 0, 59)
	timer_seconds = float(m * 60 + s)
	timer_active = true


## タイマーを停止して非表示状態に戻す
func stop_timer() -> void:
	timer_active = false
	timer_seconds = 0.0


## タイマーを delta 秒進める。0秒に到達して自動停止したフレームのみ true を返す。
func tick_timer(delta: float) -> bool:
	if not timer_active:
		return false
	timer_seconds = maxf(0.0, timer_seconds - maxf(0.0, delta))
	if timer_seconds <= 0.0:
		timer_active = false
		return true
	return false


## 秒数を MM:SS 形式に整形する（00:00〜99:59）
static func format_timer_seconds(total_sec: float) -> String:
	var clamped_sec := clampi(int(ceil(maxf(0.0, total_sec))), 0, 99 * 60 + 59)
	var mins := int(clamped_sec / 60)
	var secs := clamped_sec % 60
	return "%02d:%02d" % [mins, secs]


func get_timer_formatted_text() -> String:
	return format_timer_seconds(timer_seconds)


## テストプレイ判定（テスト用オーバーライド対応）
func is_test_play_mode() -> bool:
	if _test_play_override != null:
		return bool(_test_play_override)
	return BuildMode.is_editor_available()


func set_test_play_override_for_test(enabled: Variant) -> void:
	_test_play_override = enabled


func set_escape_location_id(loc_id: String) -> void:
	escape_location_id = loc_id.strip_edges()
	escape_map_id = ""
	escape_pos_x = 0
	escape_pos_y = 0


func set_escape_location_point(map_id: String, x: int, y: int) -> void:
	escape_location_id = ""
	escape_map_id = map_id.strip_edges()
	escape_pos_x = maxi(0, x)
	escape_pos_y = maxi(0, y)


func clear_escape_location() -> void:
	escape_location_id = ""
	escape_map_id = ""
	escape_pos_x = 0
	escape_pos_y = 0


func set_escape_permission(perm: int) -> void:
	escape_permission = clampi(perm, ESCAPE_PERMISSION_DENY, ESCAPE_PERMISSION_ALLOW)


func set_teleport_allowed(allowed: bool) -> void:
	teleport_allowed = allowed


## テレポート／エスケープ実行後の初期化処理（エスケープ位置=未設定 / エスケープ許可=禁止）
func reset_escape_state_after_travel() -> void:
	clear_escape_location()
	escape_permission = ESCAPE_PERMISSION_DENY


## テレポート利用可否（テレポート許可がON かつ エスケープ許可が「許可（テレポート禁止）」以外）
func can_use_teleport() -> bool:
	return teleport_allowed and escape_permission != ESCAPE_PERMISSION_ALLOW_NO_TELEPORT


## エスケープ先の LocationData を返す（未設定・無効なら null）
func get_escape_location_data() -> LocationData:
	if not escape_map_id.is_empty():
		var loc := LocationData.new()
		loc.location_id = "__escape_point__"
		loc.display_name = "エスケープ位置"
		loc.map_id = escape_map_id
		loc.pos_x = escape_pos_x
		loc.pos_y = escape_pos_y
		loc.direction = -1
		return loc
	if escape_location_id.is_empty() or location_db == null:
		return null
	return location_db.get_location_by_id(escape_location_id)


## エスケープ利用可否
func can_use_escape() -> bool:
	return escape_permission != ESCAPE_PERMISSION_DENY and get_escape_location_data() != null


## 位置設定1件のテレポート条件（AND評価）を判定する
func is_location_condition_met(loc: LocationData) -> bool:
	if loc == null:
		return false
	for cond in loc.teleport_conditions:
		if typeof(cond) != TYPE_DICTIONARY:
			continue
		var ctype := str(cond.get("condition_type", LocationData.COND_TYPE_FLAG))
		if ctype == LocationData.COND_TYPE_TEST_ONLY:
			if not is_test_play_mode():
				return false
		else:
			var fkey := str(cond.get("flag_key", "1")).strip_edges()
			var expected := bool(cond.get("expected", true))
			if get_flag(fkey) != expected:
				return false
	return true


## テレポート選択画面に表示可能な位置一覧を返す
func get_available_teleport_locations() -> Array[LocationData]:
	var out: Array[LocationData] = []
	if location_db == null:
		return out
	for loc: LocationData in location_db.entries:
		if loc == null or not loc.show_in_teleport_command:
			continue
		if is_location_condition_met(loc):
			out.append(loc)
	return out


## LocationData から黒暗転移動用設定 Dictionary を生成する
func build_transfer_config_from_location(loc: LocationData) -> Dictionary:
	if loc == null:
		return {}
	return {
		"map_id": loc.map_id,
		"target_x": loc.pos_x,
		"target_y": loc.pos_y,
		"direction": loc.direction,
		"transition_type": _ScreenTransitionHelper.TransitionType.SIMPLE_SWITCH,
		"color_r": 0,
		"color_g": 0,
		"color_b": 0,
	}


## マップスキル（テレポート・エスケープ）確定時のコスト支払い
func consume_map_skill_cost(user_idx: int, skill: SkillData) -> Dictionary:
	if user_idx < 0 or user_idx >= party.size() or skill == null:
		return { "ok": false, "message": "スキル使用者またはスキルが無効です。" }
	var user := party[user_idx]
	if user == null or not user.is_alive():
		return { "ok": false, "message": "使用者が戦闘不能のためスキルを使えません。" }
	var cost_check := can_pay_skill_costs_on_map(user, skill)
	if not bool(cost_check.get("ok", false)):
		return { "ok": false, "message": str(cost_check.get("reason", "コストが不足しています。")) }
	var hp_cost := int(cost_check.get("hp_cost", 0))
	var mp_cost := int(cost_check.get("mp_cost", 0))
	var tp_cost := float(cost_check.get("tp_cost", 0.0))
	var gold_cost := int(cost_check.get("gold_cost", 0))
	var var_cost_key := str(cost_check.get("var_cost_key", ""))
	var var_cost := int(cost_check.get("var_cost", 0))
	if hp_cost > 0:
		user.consume_hp(hp_cost)
	if mp_cost > 0:
		user.consume_mp(mp_cost)
	if tp_cost > 0.0:
		user.consume_tp(tp_cost)
	if gold_cost > 0:
		add_gold(-gold_cost)
	if not var_cost_key.is_empty() and var_cost > 0:
		set_int_var(var_cost_key, get_int_var(var_cost_key) - var_cost)
	for entry: ItemCostEntry in skill.item_costs:
		if entry != null and not entry.item_id.is_empty() and entry.count > 0:
			add_item(entry.item_id, -entry.count)
	return { "ok": true, "message": "%s は %s を唱えた！" % [user.get_display_name(), skill.display_name] }


# ============================================================================
# エネミー図鑑・アイテム図鑑 API
# ============================================================================

## 図鑑ID共有を解決して登録キーのバトラーIDを返す（循環参照ガード付き）
func resolve_enemy_encyclopedia_id(battler_id: String) -> String:
	var cur := battler_id.strip_edges()
	if cur.is_empty():
		return ""
	var visited := {}
	while not cur.is_empty() and not visited.has(cur):
		visited[cur] = true
		var b: BattlerData = battler_db.get_battler_by_id(cur) if battler_db != null else null
		if b == null:
			break
		var shared := b.encyclopedia_shared_battler_id.strip_edges()
		if shared.is_empty() or shared == cur:
			break
		cur = shared
	return cur


func register_enemy_encyclopedia(battler_id: String) -> void:
	var key := resolve_enemy_encyclopedia_id(battler_id)
	if key.is_empty():
		return
	if not registered_enemy_ids.has(key):
		registered_enemy_ids.append(key)


func unregister_enemy_encyclopedia(battler_id: String) -> void:
	var key := resolve_enemy_encyclopedia_id(battler_id)
	registered_enemy_ids.erase(key)


func is_enemy_encyclopedia_registered(battler_id: String) -> bool:
	var key := resolve_enemy_encyclopedia_id(battler_id)
	return not key.is_empty() and registered_enemy_ids.has(key)


static func _make_item_encyclopedia_key(kind: String, id: String) -> String:
	var clean_id := id.strip_edges()
	if clean_id.is_empty():
		return ""
	var norm_kind := "equipment" if kind == "equipment" else "item"
	return "%s:%s" % [norm_kind, clean_id]


func register_item_encyclopedia(kind: String, id: String) -> void:
	var key := _make_item_encyclopedia_key(kind, id)
	if key.is_empty():
		return
	if not registered_item_entries.has(key):
		registered_item_entries.append(key)


func unregister_item_encyclopedia(kind: String, id: String) -> void:
	var key := _make_item_encyclopedia_key(kind, id)
	registered_item_entries.erase(key)


func is_item_encyclopedia_registered(kind: String, id: String) -> bool:
	var key := _make_item_encyclopedia_key(kind, id)
	return not key.is_empty() and registered_item_entries.has(key)


func _build_enemy_encyclopedia_description(b: BattlerData) -> String:
	if b == null:
		return ""
	var lines: PackedStringArray = PackedStringArray()
	var base_desc := b.description.strip_edges()
	if not base_desc.is_empty():
		lines.push_back(base_desc)
	for extra in b.encyclopedia_extra_descriptions:
		if typeof(extra) != TYPE_DICTIONARY:
			continue
		var d: Dictionary = extra
		var fkey := str(d.get("flag_key", "")).strip_edges()
		var txt := str(d.get("text", "")).strip_edges()
		if txt.is_empty():
			continue
		if fkey.is_empty() or get_flag(fkey):
			lines.push_back(txt)
	return "\n".join(lines)


func get_enemy_encyclopedia_entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if battler_db == null:
		return out
	var order_ids := PackedStringArray()
	if system_db != null and not system_db.encyclopedia_enemy_order.is_empty():
		order_ids = system_db.encyclopedia_enemy_order
	else:
		for b: BattlerData in battler_db.battlers:
			if b != null and not b.is_ally and not b.battler_id.is_empty():
				order_ids.push_back(b.battler_id)
	for raw_id in order_ids:
		var bid := str(raw_id).strip_edges()
		var b: BattlerData = battler_db.get_battler_by_id(bid)
		if b == null or b.is_ally:
			continue
		var disp_name := b.encyclopedia_display_name.strip_edges()
		if disp_name.is_empty():
			disp_name = b.display_name
		var cat_tag := b.encyclopedia_category_tag.strip_edges()
		var cat_name := b.encyclopedia_category_display_name.strip_edges()
		var meta_parts := PackedStringArray()
		if not cat_name.is_empty():
			meta_parts.push_back("分類: %s" % cat_name)
		meta_parts.push_back("HP: %d / ATK: %d / DEF: %d / AGI: %d" % [b.max_hp, b.attack, b.defense, b.agility])
		var enemy_tex: Texture2D = null
		if not b.enemy_graphic_path.strip_edges().is_empty():
			enemy_tex = EnemyGraphicHelper.load_enemy_texture(b.enemy_graphic_path)
		out.append({
			"id": bid,
			"display_name": disp_name,
			"category_tag": cat_tag,
			"category_display_name": cat_name,
			"description": _build_enemy_encyclopedia_description(b),
			"meta_text": "  |  ".join(meta_parts),
			"registered": is_enemy_encyclopedia_registered(bid),
			"texture": enemy_tex,
		})
	return out


func get_enemy_encyclopedia_completion() -> Dictionary:
	var entries := get_enemy_encyclopedia_entries()
	var total := entries.size()
	var reg := 0
	for e: Dictionary in entries:
		if bool(e.get("registered", false)):
			reg += 1
	return { "registered": reg, "total": total, "rate": (float(reg) / float(total)) if total > 0 else 0.0 }


func get_item_encyclopedia_entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var order: Array = []
	if system_db != null and not system_db.encyclopedia_item_order.is_empty():
		order = system_db.encyclopedia_item_order
	else:
		if skill_db != null:
			for sk: SkillData in skill_db.skills:
				if sk != null and sk.action_type == BattleAction.ACTION_TYPE_ITEM and not sk.skill_id.is_empty():
					order.append({ "kind": "item", "id": sk.skill_id })
		if equipment_db != null:
			for eq: EquipmentData in equipment_db.equipments:
				if eq != null and not eq.equipment_id.is_empty():
					order.append({ "kind": "equipment", "id": eq.equipment_id })
	for raw in order:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var d: Dictionary = raw
		var kind := "equipment" if str(d.get("kind", "item")) == "equipment" else "item"
		var eid := str(d.get("id", "")).strip_edges()
		if eid.is_empty():
			continue
		if kind == "equipment":
			var eq := get_equipment_data(eid)
			if eq == null:
				continue
			out.append({
				"kind": "equipment",
				"id": eid,
				"display_name": eq.display_name,
				"description": eq.description,
				"meta_text": "種別: 装備  |  価格: %d %s" % [eq.price, get_currency_unit()],
				"registered": is_item_encyclopedia_registered("equipment", eid),
				"texture": null,
			})
		else:
			var sk := get_item_data(eid)
			if sk == null:
				continue
			out.append({
				"kind": "item",
				"id": eid,
				"display_name": sk.display_name,
				"description": sk.description,
				"meta_text": "種別: アイテム  |  価格: %d %s" % [sk.price, get_currency_unit()],
				"registered": is_item_encyclopedia_registered("item", eid),
				"texture": null,
			})
	return out


func get_item_encyclopedia_completion() -> Dictionary:
	var entries := get_item_encyclopedia_entries()
	var total := entries.size()
	var reg := 0
	for e: Dictionary in entries:
		if bool(e.get("registered", false)):
			reg += 1
	return { "registered": reg, "total": total, "rate": (float(reg) / float(total)) if total > 0 else 0.0 }


## パーティメンバー全員のエンカウント減少率を合算して返す（パッシブ・装備・状態異常＋マップスキル補正）
func get_party_encounter_reduction_rate() -> float:
	var total := 0.0
	for m: BattlerState in party:
		if m == null:
			continue
		_sync_member_contexts(m)
		total += m.get_effective_encounter_reduction_rate()
	if encounter_rate_modifier_steps_remaining > 0:
		total += encounter_rate_modifier_value
	return clampf(total, -10.0, 5.0)


## エンカウント減少率を考慮した実効必要歩数を返す。
## エンカウント無効（base_steps <= 0 または 減少率 >= 100%）の場合は -1 を返す。
func get_effective_encounter_steps(base_steps: int) -> int:
	if base_steps <= 0:
		return -1
	var reduction := get_party_encounter_reduction_rate()
	if reduction >= 1.0 - 1e-6:
		return -1
	# 0.5 → denom=0.5 → 必要歩数2倍（発生率半減） / -1.0 → denom=2.0 → 必要歩数半分（発生率2倍）
	var denom := maxf(0.01, 1.0 - reduction)
	return maxi(1, int(round(float(base_steps) / denom)))


## マップ上のスキル等でエンカウント率操作を設定する（0.5=半減, -1.0=2倍）
func apply_encounter_rate_modifier(modifier_value: float, duration_steps: int) -> void:
	if duration_steps <= 0 or is_zero_approx(modifier_value):
		return
	encounter_rate_modifier_value = clampf(modifier_value, -10.0, 1.0)
	encounter_rate_modifier_steps_remaining = maxi(0, duration_steps)


## 戦闘終了時（勝利・逃走・敗北を問わず）に控えメンバーの残り戦闘回数クールタイムを1減算する。
## （戦闘参加メンバーは BattleManager 側で減算済みのため、控えのみ減算して二重減算を防止する）
func tick_reserve_battle_cooldowns_on_battle_end() -> void:
	for aid in reserve_actors.keys():
		var rm = reserve_actors[aid]
		if rm is BattlerState:
			(rm as BattlerState).tick_battle_cooldowns_on_battle_end()


## マップ上でプレイヤーが1歩移動した際の処理（移動時解除フラグONの状態異常・エンカウント率操作歩数減算）
func on_player_map_step() -> PackedStringArray:
	var messages: PackedStringArray = PackedStringArray()
	if encounter_rate_modifier_steps_remaining > 0:
		encounter_rate_modifier_steps_remaining -= 1
		if encounter_rate_modifier_steps_remaining <= 0:
			encounter_rate_modifier_steps_remaining = 0
			encounter_rate_modifier_value = 0.0
			messages.push_back("エンカウント率操作の効果が切れた。")
	for m: BattlerState in party:
		if m == null:
			continue
		var removed: PackedStringArray = m.remove_statuses_on_map_move()
		for st_name in removed:
			messages.push_back("%s の [%s] が移動により解除された。" % [m.get_display_name(), str(st_name)])
	return messages


func get_max_party_members() -> int:
	if system_db != null:
		return clampi(int(system_db.max_party_members), 1, 10)
	return 4


func _create_actor_state(b_data: BattlerData) -> BattlerState:
	if b_data == null:
		return null
	var state := BattlerState.new()
	state.initialize_from_data(b_data, _next_actor_instance_id, BattleManager.BATTLE_TEAM_PLAYER)
	_next_actor_instance_id += 1
	var bid := b_data.battler_id.strip_edges()
	if not bid.is_empty() and actor_display_name_overrides.has(bid):
		var override_name := str(actor_display_name_overrides[bid])
		if not override_name.is_empty():
			state.set_custom_display_name(override_name)
	_sync_member_contexts(state)
	refresh_member_skills(state, false)
	_apply_initial_equipment(state)
	refresh_member_skills(state, true)
	return state


func add_party_member(actor_id: String, initialize_actor: bool = false) -> Dictionary:
	var aid := actor_id.strip_edges()
	if aid.is_empty():
		return { "ok": false, "reason": "invalid_id", "message": "対象アクターIDが空です。" }
	if battler_db == null:
		return { "ok": false, "reason": "no_db", "message": "バトラーDBが読み込まれていません。" }

	# 既にパーティに所属している場合は重複加入させない
	for m: BattlerState in party:
		if m != null and m.get_source_data() != null and m.get_source_data().battler_id == aid:
			return { "ok": false, "reason": "already_in_party", "message": "既にパーティに所属しています。" }

	var max_members := get_max_party_members()
	if party.size() >= max_members:
		return { "ok": false, "reason": "party_full", "message": "パーティ人数が最大(%d人)に達しています。" % max_members }

	var b_data: BattlerData = battler_db.get_battler_by_id(aid)
	if b_data == null or not b_data.is_ally:
		return { "ok": false, "reason": "not_found", "message": "指定された味方バトラー(%s)が見つかりません。" % aid }

	var state: BattlerState = null
	if not initialize_actor and reserve_actors.has(aid) and reserve_actors[aid] is BattlerState:
		state = reserve_actors[aid] as BattlerState
		reserve_actors.erase(aid)
		standby_actor_ids.erase(aid)
		_sync_member_contexts(state)
		refresh_member_skills(state, false)
	else:
		reserve_actors.erase(aid)
		standby_actor_ids.erase(aid)
		state = _create_actor_state(b_data)

	if state == null:
		return { "ok": false, "reason": "create_failed", "message": "アクター状態の生成に失敗しました。" }

	party.append(state)
	var preferred := aid if not initialize_actor else aid
	# 新加入キャラが既存の参照元/参照先とレベル参照関係にある場合、既存側を優先して同期
	var root_id := get_effective_level_reference_id(aid)
	var existing_peer := ""
	for m: BattlerState in party:
		if m == null or m == state or m.get_source_data() == null:
			continue
		if get_effective_level_reference_id(m.get_source_data().battler_id) == root_id:
			existing_peer = m.get_source_data().battler_id
			break
	if existing_peer.is_empty():
		for rk in reserve_actors.keys():
			var rm = reserve_actors[rk]
			if rm is BattlerState and (rm as BattlerState).get_source_data() != null:
				if get_effective_level_reference_id(str(rk)) == root_id:
					existing_peer = str(rk)
					break
	sync_shared_levels(existing_peer if not existing_peer.is_empty() else preferred)
	sync_party_formations()
	return { "ok": true, "reason": "added", "message": "%s がパーティに加わった！" % state.get_display_name() }


func remove_party_member(actor_id: String) -> Dictionary:
	var aid := actor_id.strip_edges()
	if aid.is_empty():
		return { "ok": false, "reason": "invalid_id", "message": "対象アクターIDが空です。" }
	standby_actor_ids.erase(aid)
	for i in range(party.size()):
		var m := party[i]
		if m != null and m.get_source_data() != null and m.get_source_data().battler_id == aid:
			party.remove_at(i)
			m.set_formation(0, 0)
			reserve_actors[aid] = m
			sync_party_formations()
			return { "ok": true, "reason": "removed", "message": "%s がパーティから外れた。" % m.get_display_name() }
	return { "ok": false, "reason": "not_in_party", "message": "指定された味方はパーティにいません。" }


func is_actor_in_party(actor_id: String) -> bool:
	var aid := actor_id.strip_edges()
	if aid.is_empty():
		return false
	for m: BattlerState in party:
		if m != null and m.get_source_data() != null and m.get_source_data().battler_id == aid:
			return true
	return false


func is_actor_in_standby(actor_id: String) -> bool:
	var aid := actor_id.strip_edges()
	if aid.is_empty():
		return false
	return standby_actor_ids.has(aid) and reserve_actors.has(aid) and reserve_actors[aid] is BattlerState


func get_standby_members() -> Array[BattlerState]:
	var result: Array[BattlerState] = []
	for aid: String in standby_actor_ids:
		if reserve_actors.has(aid) and reserve_actors[aid] is BattlerState:
			result.append(reserve_actors[aid] as BattlerState)
	return result


func _sync_shared_levels_for_actor(aid: String, state: BattlerState) -> void:
	var root_id := get_effective_level_reference_id(aid)
	var existing_peer := ""
	for m: BattlerState in party:
		if m == null or m == state or m.get_source_data() == null:
			continue
		if get_effective_level_reference_id(m.get_source_data().battler_id) == root_id:
			existing_peer = m.get_source_data().battler_id
			break
	if existing_peer.is_empty():
		for rk in reserve_actors.keys():
			var rm = reserve_actors[rk]
			if rm is BattlerState and rm != state and (rm as BattlerState).get_source_data() != null:
				if get_effective_level_reference_id(str(rk)) == root_id:
					existing_peer = str(rk)
					break
	sync_shared_levels(existing_peer if not existing_peer.is_empty() else aid)


## 指定アクターを控えメンバーに入れる（戦闘メンバーにいれば移す、未加入なら生成して控えへ）
func add_party_member_to_reserve(actor_id: String, initialize_actor: bool = false) -> Dictionary:
	var aid := actor_id.strip_edges()
	if aid.is_empty():
		return { "ok": false, "reason": "invalid_id", "message": "対象アクターIDが空です。" }
	if battler_db == null:
		return { "ok": false, "reason": "no_db", "message": "バトラーDBが読み込まれていません。" }
	var b_data: BattlerData = battler_db.get_battler_by_id(aid)
	if b_data == null or not b_data.is_ally:
		return { "ok": false, "reason": "not_found", "message": "指定された味方バトラー(%s)が見つかりません。" % aid }

	var state: BattlerState = null
	# 戦闘メンバーにいる場合は外して控えへ
	for i in range(party.size()):
		var m := party[i]
		if m != null and m.get_source_data() != null and m.get_source_data().battler_id == aid:
			party.remove_at(i)
			m.set_formation(0, 0)
			if not initialize_actor:
				state = m
			break

	if state == null:
		if not initialize_actor and reserve_actors.has(aid) and reserve_actors[aid] is BattlerState:
			state = reserve_actors[aid] as BattlerState
			_sync_member_contexts(state)
			refresh_member_skills(state, false)
		else:
			state = _create_actor_state(b_data)

	if state == null:
		return { "ok": false, "reason": "create_failed", "message": "アクター状態の生成に失敗しました。" }

	reserve_actors[aid] = state
	if not standby_actor_ids.has(aid):
		standby_actor_ids.append(aid)
	_sync_shared_levels_for_actor(aid, state)
	sync_party_formations()
	return { "ok": true, "reason": "added_to_reserve", "message": "%s を控えメンバーに入れた。" % state.get_display_name() }


## 戦闘メンバーにいる場合のみ控えメンバーに入れる
func move_party_member_to_reserve(actor_id: String) -> Dictionary:
	var aid := actor_id.strip_edges()
	if aid.is_empty():
		return { "ok": false, "reason": "invalid_id", "message": "対象アクターIDが空です。" }
	for i in range(party.size()):
		var m := party[i]
		if m != null and m.get_source_data() != null and m.get_source_data().battler_id == aid:
			party.remove_at(i)
			m.set_formation(0, 0)
			reserve_actors[aid] = m
			if not standby_actor_ids.has(aid):
				standby_actor_ids.append(aid)
			sync_party_formations()
			return { "ok": true, "reason": "moved_to_reserve", "message": "%s を控えメンバーへ移動した。" % m.get_display_name() }
	return { "ok": false, "reason": "not_in_party", "message": "指定された味方は戦闘メンバーにいません。" }


## 控えメンバーにいる場合のみ戦闘メンバーに入れる（最大人数制限あり）
func move_reserve_member_to_party(actor_id: String) -> Dictionary:
	var aid := actor_id.strip_edges()
	if aid.is_empty():
		return { "ok": false, "reason": "invalid_id", "message": "対象アクターIDが空です。" }
	if not is_actor_in_standby(aid):
		return { "ok": false, "reason": "not_in_standby", "message": "指定された味方は控えメンバーにいません。" }
	if is_actor_in_party(aid):
		return { "ok": false, "reason": "already_in_party", "message": "既に戦闘メンバーに所属しています。" }
	var max_members := get_max_party_members()
	if party.size() >= max_members:
		return { "ok": false, "reason": "party_full", "message": "戦闘メンバーが最大(%d人)に達しています。" % max_members }

	var state := reserve_actors[aid] as BattlerState
	reserve_actors.erase(aid)
	standby_actor_ids.erase(aid)
	_sync_member_contexts(state)
	refresh_member_skills(state, false)
	party.append(state)
	_sync_shared_levels_for_actor(aid, state)
	sync_party_formations()
	return { "ok": true, "reason": "moved_to_party", "message": "%s を戦闘メンバーに加えた。" % state.get_display_name() }


## パーティ編成画面用：戦闘メンバー（"party"）と控えメンバー（"standby"）の入れ替え・移動を行う。
## dst_idx == -1 は対象ゾーンの空き枠（末尾）への移動を意味する。
## 戦闘メンバーが0人になる操作および編成不可（固定）メンバーの操作は拒否する。
func formation_swap_or_move(src_zone: String, src_idx: int, dst_zone: String, dst_idx: int) -> Dictionary:
	var standby_list := get_standby_members()
	var src_member: BattlerState = null
	var src_aid := ""
	if src_zone == "party":
		if src_idx < 0 or src_idx >= party.size():
			return { "ok": false, "reason": "out_of_range", "message": "選択元が無効です。" }
		src_member = party[src_idx]
	elif src_zone == "standby":
		if src_idx < 0 or src_idx >= standby_list.size():
			return { "ok": false, "reason": "out_of_range", "message": "選択元が無効です。" }
		src_member = standby_list[src_idx]
	else:
		return { "ok": false, "reason": "invalid_zone", "message": "無効な領域です。" }

	if src_member == null or src_member.get_source_data() == null:
		return { "ok": false, "reason": "invalid_member", "message": "対象メンバーが無効です。" }
	src_aid = src_member.get_source_data().battler_id
	if is_actor_formation_locked(src_aid):
		return { "ok": false, "reason": "actor_locked", "message": "%s は編成固定のため変更できません。" % src_member.get_display_name() }

	# 同一位置選択
	if src_zone == dst_zone and src_idx == dst_idx:
		return { "ok": false, "reason": "same_slot", "message": "同じ位置が選択されました。" }

	# 戦闘メンバー同士の入れ替え
	if src_zone == "party" and dst_zone == "party":
		if dst_idx < 0 or dst_idx >= party.size():
			return { "ok": false, "reason": "out_of_range", "message": "入れ替え先が無効です。" }
		var dst_m := party[dst_idx]
		if dst_m == null or dst_m.get_source_data() == null:
			return { "ok": false, "reason": "invalid_member", "message": "対象メンバーが無効です。" }
		if is_actor_formation_locked(dst_m.get_source_data().battler_id):
			return { "ok": false, "reason": "actor_locked", "message": "%s は編成固定のため変更できません。" % dst_m.get_display_name() }
		party[src_idx] = dst_m
		party[dst_idx] = src_member
		sync_party_formations()
		return { "ok": true, "reason": "swapped_party", "message": "%s と %s の順番を入れ替えました。" % [src_member.get_display_name(), dst_m.get_display_name()] }

	# 控えメンバー同士の入れ替え
	if src_zone == "standby" and dst_zone == "standby":
		if dst_idx < 0 or dst_idx >= standby_list.size():
			return { "ok": false, "reason": "out_of_range", "message": "入れ替え先が無効です。" }
		var dst_sm := standby_list[dst_idx]
		if dst_sm == null or dst_sm.get_source_data() == null:
			return { "ok": false, "reason": "invalid_member", "message": "対象メンバーが無効です。" }
		var dst_aid := dst_sm.get_source_data().battler_id
		if is_actor_formation_locked(dst_aid):
			return { "ok": false, "reason": "actor_locked", "message": "%s は編成固定のため変更できません。" % dst_sm.get_display_name() }
		var idx_a := standby_actor_ids.find(src_aid)
		var idx_b := standby_actor_ids.find(dst_aid)
		if idx_a >= 0 and idx_b >= 0:
			standby_actor_ids[idx_a] = dst_aid
			standby_actor_ids[idx_b] = src_aid
		return { "ok": true, "reason": "swapped_standby", "message": "%s と %s の控え順を入れ替えました。" % [src_member.get_display_name(), dst_sm.get_display_name()] }

	# 戦闘メンバー -> 控え（入れ替えまたは外す）
	if src_zone == "party" and dst_zone == "standby":
		if dst_idx >= 0 and dst_idx < standby_list.size():
			var dst_sm := standby_list[dst_idx]
			if dst_sm == null or dst_sm.get_source_data() == null:
				return { "ok": false, "reason": "invalid_member", "message": "対象メンバーが無効です。" }
			var dst_aid := dst_sm.get_source_data().battler_id
			if is_actor_formation_locked(dst_aid):
				return { "ok": false, "reason": "actor_locked", "message": "%s は編成固定のため変更できません。" % dst_sm.get_display_name() }
			# 直接入れ替え（戦闘人数は変わらない）
			reserve_actors.erase(dst_aid)
			src_member.set_formation(0, 0)
			reserve_actors[src_aid] = src_member
			var pos_s := standby_actor_ids.find(dst_aid)
			if pos_s >= 0:
				standby_actor_ids[pos_s] = src_aid
			else:
				standby_actor_ids.append(src_aid)
			_sync_member_contexts(dst_sm)
			refresh_member_skills(dst_sm, false)
			party[src_idx] = dst_sm
			sync_party_formations()
			return { "ok": true, "reason": "swapped_party_standby", "message": "%s と %s を入れ替えました。" % [src_member.get_display_name(), dst_sm.get_display_name()] }
		else:
			# 空き枠へ移動（戦闘から外す）：戦闘メンバーが0人にならないよう制御
			if party.size() <= 1:
				return { "ok": false, "reason": "party_min_one", "message": "戦闘メンバーは最低1人必要です。" }
			party.remove_at(src_idx)
			src_member.set_formation(0, 0)
			reserve_actors[src_aid] = src_member
			if not standby_actor_ids.has(src_aid):
				standby_actor_ids.append(src_aid)
			sync_party_formations()
			return { "ok": true, "reason": "moved_to_standby", "message": "%s を控えメンバーに移動しました。" % src_member.get_display_name() }

	# 控え -> 戦闘メンバー（入れ替えまたは参加）
	if src_zone == "standby" and dst_zone == "party":
		if dst_idx >= 0 and dst_idx < party.size():
			var dst_pm := party[dst_idx]
			if dst_pm == null or dst_pm.get_source_data() == null:
				return { "ok": false, "reason": "invalid_member", "message": "対象メンバーが無効です。" }
			var dst_aid := dst_pm.get_source_data().battler_id
			if is_actor_formation_locked(dst_aid):
				return { "ok": false, "reason": "actor_locked", "message": "%s は編成固定のため変更できません。" % dst_pm.get_display_name() }
			reserve_actors.erase(src_aid)
			dst_pm.set_formation(0, 0)
			reserve_actors[dst_aid] = dst_pm
			var pos_s := standby_actor_ids.find(src_aid)
			if pos_s >= 0:
				standby_actor_ids[pos_s] = dst_aid
			else:
				standby_actor_ids.append(dst_aid)
			_sync_member_contexts(src_member)
			refresh_member_skills(src_member, false)
			party[dst_idx] = src_member
			sync_party_formations()
			return { "ok": true, "reason": "swapped_standby_party", "message": "%s と %s を入れ替えました。" % [src_member.get_display_name(), dst_pm.get_display_name()] }
		else:
			# 空き枠へ追加（戦闘メンバーに参加）
			var max_members := get_max_party_members()
			if party.size() >= max_members:
				return { "ok": false, "reason": "party_full", "message": "戦闘メンバーが最大(%d人)に達しています。" % max_members }
			reserve_actors.erase(src_aid)
			standby_actor_ids.erase(src_aid)
			_sync_member_contexts(src_member)
			refresh_member_skills(src_member, false)
			party.append(src_member)
			sync_party_formations()
			return { "ok": true, "reason": "moved_to_party", "message": "%s を戦闘メンバーに加えました。" % src_member.get_display_name() }

	return { "ok": false, "reason": "unsupported", "message": "この操作は実行できません。" }


## 指定した味方バトラーの「現在の名前」を返す（パーティ → 控え → オーバーライド → DB既定名の優先順）
func get_actor_current_name(actor_id: String) -> String:
	var aid := actor_id.strip_edges()
	if aid.is_empty():
		return ""
	for m: BattlerState in party:
		if m != null and m.get_source_data() != null and m.get_source_data().battler_id == aid:
			return m.get_display_name()
	if reserve_actors.has(aid) and reserve_actors[aid] is BattlerState:
		return (reserve_actors[aid] as BattlerState).get_display_name()
	if actor_display_name_overrides.has(aid):
		var ov := str(actor_display_name_overrides[aid])
		if not ov.is_empty():
			return ov
	if battler_db != null:
		var b_data: BattlerData = battler_db.get_battler_by_id(aid)
		if b_data != null:
			return b_data.display_name
	return ""


## 指定した味方バトラーの「現在の名前」を更新する（パーティ・控え・未加入すべてに対応）
func set_actor_current_name(actor_id: String, new_name: String) -> bool:
	var aid := actor_id.strip_edges()
	if aid.is_empty() or new_name.is_empty():
		return false
	var found_state := false
	for m: BattlerState in party:
		if m != null and m.get_source_data() != null and m.get_source_data().battler_id == aid:
			m.set_custom_display_name(new_name)
			found_state = true
			break
	if reserve_actors.has(aid) and reserve_actors[aid] is BattlerState:
		(reserve_actors[aid] as BattlerState).set_custom_display_name(new_name)
		found_state = true
	if not found_state and battler_db != null:
		var b_data: BattlerData = battler_db.get_battler_by_id(aid)
		if b_data == null or not b_data.is_ally:
			return false
	actor_display_name_overrides[aid] = new_name
	return true


## 味方指定（直接ID または 文字列変数参照）から有効な味方バトラーIDを解決する。
## 文字列変数参照時に該当キャラが存在しない、または敵バトラーの場合は空文字を返して呼び出し元でスルーさせる。
func resolve_ally_actor_id_by_ref(actor_source_type: String, actor_id: String, string_var_key: String = "") -> String:
	var lookup := actor_id.strip_edges()
	if actor_source_type == "string_var":
		lookup = get_string_var(string_var_key).strip_edges()
		if lookup.is_empty():
			return ""
	elif lookup.is_empty():
		var leader := find_party_member("")
		if leader != null and leader.get_source_data() != null and leader.get_source_data().is_ally:
			return leader.get_source_data().battler_id
		return ""

	if battler_db != null:
		var by_id: BattlerData = battler_db.get_battler_by_id(lookup)
		if by_id != null:
			return by_id.battler_id if by_id.is_ally else ""
		for b: BattlerData in battler_db.battlers:
			if b == null:
				continue
			if b.is_ally:
				var cur_name := get_actor_current_name(b.battler_id)
				if b.display_name == lookup or cur_name == lookup:
					return b.battler_id
			elif b.display_name == lookup:
				# 敵バトラーに一致した場合は安全のためスルー
				return ""

	# DB未登録でもパーティ/控えに存在する味方（カスタム名含む）をチェック
	for m: BattlerState in party:
		if m == null or m.get_source_data() == null or not m.get_source_data().is_ally:
			continue
		if m.get_source_data().battler_id == lookup or m.get_display_name() == lookup:
			return m.get_source_data().battler_id
	for r_id in reserve_actors.keys():
		var rm = reserve_actors[r_id]
		if rm is BattlerState and (rm as BattlerState).get_source_data() != null and (rm as BattlerState).get_source_data().is_ally:
			var rbs := rm as BattlerState
			if rbs.get_source_data().battler_id == lookup or rbs.get_display_name() == lookup:
				return rbs.get_source_data().battler_id
	return ""


## 指定した味方バトラーの「現在の肩書き」を返す（上書き未設定時はDBの title_name）
func get_actor_current_title(actor_id: String) -> String:
	var aid := actor_id.strip_edges()
	if aid.is_empty():
		return ""
	if actor_title_name_overrides.has(aid):
		return str(actor_title_name_overrides[aid])
	if battler_db != null:
		var b_data: BattlerData = battler_db.get_battler_by_id(aid)
		if b_data != null:
			return b_data.title_name
	return ""


## 指定した味方バトラーの「現在の肩書き」を更新する（敵・該当なしは false でスルー）
func set_actor_current_title(actor_id: String, new_title: String) -> bool:
	var aid := actor_id.strip_edges()
	if aid.is_empty():
		return false
	if battler_db != null:
		var b_data: BattlerData = battler_db.get_battler_by_id(aid)
		if b_data == null or not b_data.is_ally:
			return false
	else:
		var exists := false
		for m: BattlerState in party:
			if m != null and m.get_source_data() != null and m.get_source_data().battler_id == aid and m.get_source_data().is_ally:
				exists = true
				break
		if not exists and not reserve_actors.has(aid):
			return false
	actor_title_name_overrides[aid] = new_title
	return true


## stat_key ("max_hp".."custom_5") を C++ BattlerState の DEP_STAT_* 整数値へ変換する
static func resolve_dep_stat_id(stat_key: String) -> int:
	match stat_key:
		"max_hp":
			return 1
		"max_mp":
			return 2
		"attack":
			return 3
		"defense":
			return 4
		"magic_attack":
			return 5
		"magic_defense":
			return 6
		"agility":
			return 7
		"custom_1":
			return 8
		"custom_2":
			return 9
		"custom_3":
			return 10
		"custom_4":
			return 11
		"custom_5":
			return 12
	return 0


## 対象の味方の恒久能力値ボーナスを増減する（1回の変化量を -999999〜999999 にクランプ）
func change_stat_targets(target_scope: String, actor_id: String, stat_key: String, delta: int) -> void:
	var dep_stat_id := resolve_dep_stat_id(stat_key)
	if dep_stat_id <= 0:
		return
	var clamped_delta := clampi(delta, -999999, 999999)
	if clamped_delta == 0:
		return
	for m: BattlerState in _resolve_target_members(target_scope, actor_id):
		if m != null:
			m.add_permanent_stat_bonus(dep_stat_id, clamped_delta)


## イベントコマンド「装備の変更」：所持・装備可能チェック付きでスロットを差し替える。
## equip_id が空の場合は対象スロットの装備を外してインベントリへ返却する。
func change_actor_equipment_by_event(actor_id: String, slot_id: String, equip_id: String) -> bool:
	var resolved_aid := actor_id.strip_edges()
	var member_idx := -1
	for i in range(party.size()):
		var m := party[i]
		if m == null or m.get_source_data() == null or not m.get_source_data().is_ally:
			continue
		if resolved_aid.is_empty() or m.get_source_data().battler_id == resolved_aid:
			member_idx = i
			break
	if member_idx < 0:
		return false
	var clean_slot := slot_id.strip_edges()
	var clean_eq_id := equip_id.strip_edges()
	if clean_slot.is_empty():
		if clean_eq_id.is_empty():
			return false
		var eq_check := get_equipment_data(clean_eq_id)
		if eq_check == null or eq_check.equipable_slot_ids.is_empty():
			return false
		var member := party[member_idx]
		member.set_condition_context(condition_db, tag_condition_db, 1)
		for cand_slot: String in eq_check.equipable_slot_ids:
			var sc := cand_slot.strip_edges()
			if sc.is_empty():
				continue
			if member.can_equip(sc, eq_check):
				clean_slot = sc
				break
		if clean_slot.is_empty():
			clean_slot = str(eq_check.equipable_slot_ids[0]).strip_edges()
		if clean_slot.is_empty():
			return false
	if clean_eq_id.is_empty():
		var un_res := unequip_to_inventory(member_idx, clean_slot)
		return bool(un_res.get("ok", false))
	var eq_data := get_equipment_data(clean_eq_id)
	if eq_data == null:
		return false
	if not eq_data.equipable_slot_ids.has(clean_slot):
		return false
	var eq_res := equip_from_inventory(member_idx, clean_slot, clean_eq_id)
	return bool(eq_res.get("ok", false))


func _resolve_target_members(target_scope: String, actor_id: String) -> Array[BattlerState]:
	var result: Array[BattlerState] = []
	if target_scope == "all":
		for m: BattlerState in party:
			if m != null:
				result.append(m)
	else:
		var member := find_party_member(actor_id)
		if member != null:
			result.append(member)
	return result


func full_recover_targets(target_scope: String, actor_id: String = "") -> void:
	for m: BattlerState in _resolve_target_members(target_scope, actor_id):
		m.full_recover()


func change_hp_targets(target_scope: String, actor_id: String, delta: int, allow_knockout: bool) -> void:
	for m: BattlerState in _resolve_target_members(target_scope, actor_id):
		m.change_hp_by_event(delta, allow_knockout)


func change_mp_targets(target_scope: String, actor_id: String, delta: int) -> void:
	for m: BattlerState in _resolve_target_members(target_scope, actor_id):
		m.change_mp_by_event(delta)


func change_tp_targets(target_scope: String, actor_id: String, delta: float) -> void:
	for m: BattlerState in _resolve_target_members(target_scope, actor_id):
		m.change_tp_by_event(delta)


func get_effective_level_reference_id(actor_id: String) -> String:
	var aid := actor_id.strip_edges()
	if aid.is_empty():
		return ""
	if battler_db != null:
		return battler_db.resolve_level_reference_id(aid)
	return aid


func sync_shared_levels(preferred_actor_id: String = "") -> void:
	if battler_db == null:
		return
	var all_states: Dictionary = {}
	for m: BattlerState in party:
		if m != null and m.get_source_data() != null:
			var bid := m.get_source_data().battler_id.strip_edges()
			if not bid.is_empty():
				all_states[bid] = m
	for rk in reserve_actors.keys():
		var rm = reserve_actors[rk]
		if rm is BattlerState:
			var st := rm as BattlerState
			if st.get_source_data() != null:
				var rbid := st.get_source_data().battler_id.strip_edges()
				if not rbid.is_empty():
					all_states[rbid] = st
	if all_states.is_empty():
		return

	var groups: Dictionary = {}
	for bid_var in all_states.keys():
		var bid := str(bid_var)
		var root_id := battler_db.resolve_level_reference_id(bid)
		if root_id.is_empty():
			root_id = bid
		if not groups.has(root_id):
			groups[root_id] = []
		(groups[root_id] as Array).append(bid)

	var pref := preferred_actor_id.strip_edges()
	for root_var in groups.keys():
		var root_id := str(root_var)
		var members: Array = groups[root_id]
		if members.size() <= 1:
			continue
		var source_id := ""
		if not pref.is_empty() and members.has(pref) and all_states.has(pref):
			source_id = pref
		elif members.has(root_id) and all_states.has(root_id):
			source_id = root_id
		else:
			source_id = str(members[0])
		var src_state: BattlerState = all_states.get(source_id) as BattlerState
		if src_state == null:
			continue
		for mid_var in members:
			var mid := str(mid_var)
			if mid == source_id:
				continue
			var dst_state: BattlerState = all_states.get(mid) as BattlerState
			if dst_state == null:
				continue
			var prev_lv := dst_state.get_level()
			dst_state.copy_level_and_exp_from(src_state)
			if dst_state.get_level() != prev_lv:
				refresh_member_skills(dst_state, false)


func change_level_targets(target_scope: String, actor_id: String, delta: int) -> void:
	var seen_roots: Dictionary = {}
	var any_leveled_up := false
	for m: BattlerState in _resolve_target_members(target_scope, actor_id):
		var bid := m.get_source_data().battler_id if m.get_source_data() != null else ""
		var root_id := get_effective_level_reference_id(bid)
		if not root_id.is_empty() and seen_roots.has(root_id):
			continue
		if not root_id.is_empty():
			seen_roots[root_id] = true
		var diff := m.change_level(delta, true)
		if diff > 0:
			any_leveled_up = true
		if diff != 0:
			refresh_member_skills(m, false)
		sync_shared_levels(bid)
	if any_leveled_up:
		AudioManager.play_system_level_up_me(system_db, me_db)


func change_exp_targets(target_scope: String, actor_id: String, delta: int) -> void:
	var seen_roots: Dictionary = {}
	var any_leveled_up := false
	for m: BattlerState in _resolve_target_members(target_scope, actor_id):
		var bid := m.get_source_data().battler_id if m.get_source_data() != null else ""
		var root_id := get_effective_level_reference_id(bid)
		if not root_id.is_empty() and seen_roots.has(root_id):
			continue
		if not root_id.is_empty():
			seen_roots[root_id] = true
		var lv_diff := m.gain_experience(delta)
		if lv_diff > 0:
			any_leveled_up = true
		if lv_diff != 0:
			refresh_member_skills(m, false)
		sync_shared_levels(bid)
	if any_leveled_up:
		AudioManager.play_system_level_up_me(system_db, me_db)


func change_skill_targets(target_scope: String, actor_id: String, skill_id: String, operation: String = "add") -> void:
	var sid := skill_id.strip_edges()
	if sid.is_empty():
		return
	for m: BattlerState in _resolve_target_members(target_scope, actor_id):
		if operation == "remove":
			m.forget_skill_by_id(sid)
		else:
			m.learn_skill_by_id(sid)
		refresh_member_skills(m, false)


func change_status_targets(target_scope: String, actor_id: String, status_id: String, operation: String = "add") -> void:
	var sid := status_id.strip_edges()
	if sid.is_empty():
		return
	var targets := _resolve_target_members(target_scope, actor_id)
	if targets.is_empty():
		return
	if operation == "remove":
		for m: BattlerState in targets:
			m.remove_status_effect(sid)
		return
	if status_db == null:
		return
	var st: StatusEffectData = status_db.get_status_effect_by_id(sid)
	if st == null:
		return
	var turns: int = -1 if st.is_permanent else maxi(1, int(st.min_duration))
	for m: BattlerState in targets:
		m.add_or_refresh_status_effect(st, turns, false)
		# 即死設定（HP0で戦闘不能）の状態異常を付与した場合は戦闘不能も適用
		if st.instant_death_mode == 2 and m.is_alive():
			m.change_hp_by_event(-m.get_current_hp(), true)


func _apply_initial_equipment(member: BattlerState) -> void:
	if member == null or equipment_db == null:
		return
	var src: BattlerData = member.get_source_data()
	if src == null:
		return
	var init_eq: Dictionary = src.initial_equipment
	for slot_id in init_eq.keys():
		var eq_id := str(init_eq[slot_id])
		if eq_id.is_empty():
			continue
		var eq: EquipmentData = equipment_db.get_equipment_by_id(eq_id)
		if eq != null:
			member.equip_item_force(str(slot_id), eq)


func refresh_member_skills(member: BattlerState, refill_resources: bool = false) -> void:
	if member == null:
		return
	var src: BattlerData = member.get_source_data()
	var resolved: Array[SkillData] = []
	var seen_ids := {}
	var forgotten_ids: PackedStringArray = member.get_forgotten_skill_ids()

	var append_skill_by_id := func(sid: String) -> void:
		if sid.is_empty() or seen_ids.has(sid) or forgotten_ids.has(sid) or skill_db == null:
			return
		var sk: SkillData = skill_db.get_skill_by_id(sid)
		if sk != null:
			resolved.append(sk)
			seen_ids[sid] = true

	if src != null:
		var lv := member.get_level()
		for entry: SkillLearnEntry in src.learnable_skills:
			if entry != null and entry.learn_level <= lv:
				append_skill_by_id.call(entry.skill_id)
		for sid: String in src.skill_ids:
			append_skill_by_id.call(sid)
		for sk_direct: SkillData in src.skills:
			if sk_direct != null and not seen_ids.has(sk_direct.skill_id) and not forgotten_ids.has(sk_direct.skill_id):
				resolved.append(sk_direct)
				seen_ids[sk_direct.skill_id] = true

	for granted_sid: String in member.get_equipment_granted_skill_ids():
		append_skill_by_id.call(granted_sid)

	for extra_sid: String in member.get_extra_learned_skill_ids():
		append_skill_by_id.call(extra_sid)

	for mastery_sid: String in member.get_mastery_learned_skill_ids():
		append_skill_by_id.call(mastery_sid)

	for job_sid: String in member.get_job_learned_skill_ids():
		append_skill_by_id.call(job_sid)

	var typed := Array(resolved, TYPE_OBJECT, &"SkillData", null)
	member.set_resolved_skills(typed, refill_resources)


func get_item_data(skill_id: String) -> SkillData:
	if skill_db == null or skill_id.is_empty():
		return null
	return skill_db.get_skill_by_id(skill_id)


func get_equipment_data(equipment_id: String) -> EquipmentData:
	if equipment_db == null or equipment_id.is_empty():
		return null
	return equipment_db.get_equipment_by_id(equipment_id)


func get_slot_list() -> Array[EquipmentSlotData]:
	var result: Array[EquipmentSlotData] = []
	if equipment_slot_db == null:
		return result
	for slot: EquipmentSlotData in equipment_slot_db.slots:
		if slot != null:
			result.append(slot)
	return result


func is_ally_target_scope(scope: int) -> bool:
	return MenuSkillItemListModel.is_ally_target_scope(scope)


func is_all_ally_scope(scope: int) -> bool:
	return MenuSkillItemListModel.is_all_ally_scope(scope)


func is_skill_visible_on_map(member: BattlerState, skill: SkillData) -> bool:
	if member != null:
		_sync_member_contexts(member)
	return MenuSkillItemListModel.is_skill_visible_on_map(member, skill, condition_db, tag_condition_db, flags)


func can_use_item_on_map(item: SkillData) -> bool:
	return MenuSkillItemListModel.can_use_item_on_map(item)


func can_use_skill_on_map(skill: SkillData) -> bool:
	return MenuSkillItemListModel.can_use_skill_on_map(skill)


func can_use_equipment_on_map(eq: EquipmentData) -> bool:
	if eq == null:
		return false
	if not eq.map_common_event_id.strip_edges().is_empty():
		return true
	if not eq.use_item_skill_id.is_empty():
		return can_use_item_on_map(get_item_data(eq.use_item_skill_id))
	return false


func _resolve_map_skill_rate_multiplier(user: BattlerState, skill: SkillData, default_rate: float) -> float:
	if user == null or skill == null:
		return maxf(0.1, default_rate)
	match skill.damage_rate_override:
		BattleAction.DAMAGE_RATE_OVERRIDE_PHYSICAL:
			return maxf(0.1, 1.0 + user.get_effective_physical_damage_bonus_rate())
		BattleAction.DAMAGE_RATE_OVERRIDE_MAGIC:
			return maxf(0.1, 1.0 + user.get_effective_magic_damage_bonus_rate())
		BattleAction.DAMAGE_RATE_OVERRIDE_HEAL:
			return maxf(0.1, 1.0 + user.get_effective_heal_bonus_rate())
		BattleAction.DAMAGE_RATE_OVERRIDE_ITEM:
			return maxf(0.1, user.get_effective_item_effect_rate())
		_:
			return maxf(0.1, default_rate)


func can_pay_skill_costs_on_map(user: BattlerState, skill: SkillData) -> Dictionary:
	return MenuSkillItemListModel.evaluate_map_skill_costs(
		user,
		skill,
		gold,
		int_vars,
		inventory_items,
		skill_db,
		int_var_name_db
	)


func _apply_map_item_effect_to_targets(item: SkillData, user: BattlerState, target_indices: PackedInt32Array) -> Dictionary:
	var default_item_rate := user.get_effective_item_effect_rate() if user != null else 1.0
	var item_rate := _resolve_map_skill_rate_multiplier(user, item, default_item_rate)
	var mult := item.attack_power_multiplier if item.attack_power_multiplier > 0.0 else 1.0

	var any_effect := false
	var logs: PackedStringArray = PackedStringArray()

	for tidx in target_indices:
		if tidx < 0 or tidx >= party.size():
			continue
		var target := party[tidx]
		var target_effects: PackedStringArray = PackedStringArray()

		if not target.is_alive():
			if item.revive_target:
				var rev_hp := maxi(1, int(round(maxf(1.0, float(item.base_power) * mult) * item_rate)))
				var gained := target.revive(rev_hp)
				target_effects.push_back("蘇生(HP+%d)" % gained)
				any_effect = true
		else:
			var can_heal_hp := (
				(item.allow_overheal_hp and target.get_current_hp() <= target.get_max_hp())
				or (not item.allow_overheal_hp and target.get_current_hp() < target.get_max_hp())
			)
			if item.base_power > 0 and can_heal_hp:
				var heal_amount := maxi(1, int(round(maxf(1.0, float(item.base_power) * mult) * item_rate)))
				var healed := target.apply_heal_ex(heal_amount, item.allow_overheal_hp)
				if healed > 0:
					target_effects.push_back("HP+%d" % healed)
					any_effect = true
			var can_heal_mp := (
				(item.allow_overheal_mp and target.get_current_mp() <= target.get_max_mp())
				or (not item.allow_overheal_mp and target.get_current_mp() < target.get_max_mp())
			)
			if item.mp_base_power > 0 and can_heal_mp:
				var mp_amount := maxi(1, int(round(float(item.mp_base_power) * item_rate)))
				var mp_delta := target.apply_mp_change_ex(mp_amount, item.allow_overheal_mp)
				if mp_delta > 0:
					target_effects.push_back("MP+%d" % mp_delta)
					any_effect = true
			var can_heal_tp := (
				(item.allow_overheal_tp and target.get_current_tp() <= float(target.get_max_tp()) + 1e-6)
				or (not item.allow_overheal_tp and target.get_current_tp() < float(target.get_max_tp()) - 1e-6)
			)
			if item.tp_base_power > 0 and can_heal_tp:
				var tp_delta := target.apply_tp_change_ex(float(item.tp_base_power), item.allow_overheal_tp)
				if tp_delta > 0.0:
					target_effects.push_back("TP+%.1f" % tp_delta)
					any_effect = true
			for rem: StatusRemoveEntry in item.status_removes:
				if rem != null and target.has_status_effect(rem.status_id):
					if target.remove_status_effect(rem.status_id):
						var st_name := rem.status_id
						if status_db != null:
							var st := status_db.get_status_effect_by_id(rem.status_id)
							if st != null:
								st_name = st.display_name
						target_effects.push_back("%s解除" % st_name)
						any_effect = true
			# 使用時スキル習得（通常スキル・パッシブのみ）
			for lsid_raw in item.learn_skill_ids:
				var lsid := str(lsid_raw).strip_edges()
				if lsid.is_empty():
					continue
				var lsk: SkillData = skill_db.get_skill_by_id(lsid) if skill_db != null else null
				if lsk != null and lsk.action_type == SkillData.ACTION_TYPE_ITEM:
					continue
				if target.learn_skill_by_id(lsid):
					var lsk_name := lsk.display_name if (lsk != null and not lsk.display_name.is_empty()) else lsid
					target_effects.push_back("%s習得" % lsk_name)
					any_effect = true
			# 使用時能力値変化（恒久加算）
			for ge: StatGrowthEntry in item.stat_change_entries:
				if ge == null:
					continue
				var gstat := int(ge.target_stat)
				var gmin := mini(int(ge.min_amount), int(ge.max_amount))
				var gmax := maxi(int(ge.min_amount), int(ge.max_amount))
				var rolled := randi_range(gmin, gmax) if gmax > gmin else gmin
				if rolled != 0:
					var actual := target.add_permanent_stat_bonus(gstat, rolled)
					if actual != 0:
						var sname := BattlerState.get_dependent_stat_display_name(gstat)
						var sign_str := "+" if actual > 0 else ""
						target_effects.push_back("%s%s%d" % [sname, sign_str, actual])
						any_effect = true

		if not target_effects.is_empty():
			logs.push_back("%s: %s" % [target.get_display_name(), ", ".join(target_effects)])

	# マップ専用のエンカウント率操作効果（0.5=半減, -1.0=2倍）
	var enc_mod := float(item.encounter_rate_modifier)
	var enc_steps := int(item.encounter_rate_modifier_steps)
	if not is_zero_approx(enc_mod) and enc_steps > 0:
		apply_encounter_rate_modifier(enc_mod, enc_steps)
		any_effect = true
		logs.push_back("エンカウント率操作 %.2f（%d歩）" % [enc_mod, enc_steps])

	return { "any_effect": any_effect, "logs": logs }


func _apply_transform_after_use_on_map(is_equipment: bool, source_id: String, mode: int, target_id: String) -> String:
	if mode == SkillData.ITEM_TRANSFORM_NONE:
		return ""
	if is_equipment:
		add_equipment(source_id, -1)
	else:
		add_item(source_id, -1)
	if mode == SkillData.ITEM_TRANSFORM_SKILL and not target_id.is_empty():
		var to_item := get_item_data(target_id)
		if to_item != null:
			add_item(target_id, 1)
			return "%s に変化した！" % to_item.display_name
	elif mode == SkillData.ITEM_TRANSFORM_EQUIPMENT and not target_id.is_empty():
		var to_eq := get_equipment_data(target_id)
		if to_eq != null:
			add_equipment(target_id, 1)
			return "%s に変化した！" % to_eq.display_name
	return ""


func use_item_on_targets(item_id: String, user_idx: int, target_indices: PackedInt32Array) -> Dictionary:
	var count := int(inventory_items.get(item_id, 0))
	if count <= 0:
		return { "ok": false, "message": "対象アイテムを所持していません。" }
	var item := get_item_data(item_id)
	if not can_use_item_on_map(item):
		return { "ok": false, "message": "このアイテムはマップ上では使用できません。" }
	var common_event_ids := PackedStringArray()
	var map_ce_id := item.map_common_event_id.strip_edges()
	if not map_ce_id.is_empty():
		common_event_ids.push_back(map_ce_id)
	if target_indices.is_empty() and common_event_ids.is_empty():
		return { "ok": false, "message": "使用対象が選択されていません。" }

	var user: BattlerState = party[user_idx] if (user_idx >= 0 and user_idx < party.size()) else (party[0] if not party.is_empty() else null)
	var eff := _apply_map_item_effect_to_targets(item, user, target_indices)
	var any_effect := bool(eff.get("any_effect", false))
	var logs: PackedStringArray = eff.get("logs", PackedStringArray())

	if not any_effect and common_event_ids.is_empty():
		return { "ok": false, "message": "効果がなかったため %s は消費されませんでした。" % item.display_name }

	var tf_msg := _apply_transform_after_use_on_map(false, item_id, int(item.transform_after_use_mode), str(item.transform_after_use_id))
	var msg := "%s を使用しました！" % item.display_name
	if not logs.is_empty():
		msg = "%s を使用しました！（%s）" % [item.display_name, " / ".join(logs)]
	if not tf_msg.is_empty():
		msg += " " + tf_msg
	return {
		"ok": true,
		"message": msg,
		"common_event_ids": common_event_ids,
	}


func use_equipment_on_targets(equip_id: String, user_idx: int, target_indices: PackedInt32Array) -> Dictionary:
	var count := get_equipment_count(equip_id)
	if count <= 0:
		return { "ok": false, "message": "対象装備を所持していません。" }
	var eq := get_equipment_data(equip_id)
	if eq == null or not can_use_equipment_on_map(eq):
		return { "ok": false, "message": "この装備はマップ上では使用できません。" }
	var item: SkillData = get_item_data(eq.use_item_skill_id) if not eq.use_item_skill_id.is_empty() else null
	var common_event_ids := PackedStringArray()
	if item != null:
		var item_ce_id := item.map_common_event_id.strip_edges()
		if not item_ce_id.is_empty():
			common_event_ids.push_back(item_ce_id)
	var eq_ce_id := eq.map_common_event_id.strip_edges()
	if not eq_ce_id.is_empty() and not common_event_ids.has(eq_ce_id):
		common_event_ids.push_back(eq_ce_id)

	var any_effect := false
	var logs: PackedStringArray = PackedStringArray()
	if item != null and can_use_item_on_map(item):
		if target_indices.is_empty() and common_event_ids.is_empty():
			return { "ok": false, "message": "使用対象が選択されていません。" }
		if not target_indices.is_empty():
			var user: BattlerState = party[user_idx] if (user_idx >= 0 and user_idx < party.size()) else (party[0] if not party.is_empty() else null)
			var eff := _apply_map_item_effect_to_targets(item, user, target_indices)
			any_effect = bool(eff.get("any_effect", false))
			logs = eff.get("logs", PackedStringArray())

	if not any_effect and common_event_ids.is_empty():
		return { "ok": false, "message": "効果がなかったため %s は使用されませんでした。" % eq.display_name }

	var tf_msg := _apply_transform_after_use_on_map(true, equip_id, int(eq.transform_after_use_mode), str(eq.transform_after_use_id))
	var msg := "%s を使用しました！" % eq.display_name
	if not logs.is_empty():
		msg = "%s を使用しました！（%s）" % [eq.display_name, " / ".join(logs)]
	if not tf_msg.is_empty():
		msg += " " + tf_msg
	return {
		"ok": true,
		"message": msg,
		"common_event_ids": common_event_ids,
	}


func use_skill_on_targets(user_idx: int, skill: SkillData, target_indices: PackedInt32Array) -> Dictionary:
	if user_idx < 0 or user_idx >= party.size():
		return { "ok": false, "message": "使用者が不正です。" }
	var user := party[user_idx]
	if not user.is_alive():
		return { "ok": false, "message": "%s は戦闘不能のためスキルを使えません。" % user.get_display_name() }
	if not can_use_skill_on_map(skill):
		return { "ok": false, "message": "「%s」はマップ上では使用できません。" % (skill.display_name if skill != null else "") }
	var common_event_ids := PackedStringArray()
	var map_ce_id := skill.map_common_event_id.strip_edges()
	if not map_ce_id.is_empty():
		common_event_ids.push_back(map_ce_id)
	if target_indices.is_empty() and common_event_ids.is_empty():
		return { "ok": false, "message": "対象が選択されていません。" }

	var cost_check := can_pay_skill_costs_on_map(user, skill)
	if not bool(cost_check.get("ok", false)):
		return { "ok": false, "message": str(cost_check.get("reason", "コストが不足しています。")) }

	var hp_cost := int(cost_check.get("hp_cost", 0))
	var mp_cost := int(cost_check.get("mp_cost", 0))
	var tp_cost := float(cost_check.get("tp_cost", 0.0))
	var gold_cost := int(cost_check.get("gold_cost", 0))
	var var_cost_key := str(cost_check.get("var_cost_key", ""))
	var var_cost := int(cost_check.get("var_cost", 0))

	var heal_bonus := _resolve_map_skill_rate_multiplier(user, skill, 1.0 + user.get_effective_heal_bonus_rate())
	var ref_atk := float(user.get_effective_magic_attack())
	var any_effect := false
	var logs: PackedStringArray = PackedStringArray()

	for tidx in target_indices:
		if tidx < 0 or tidx >= party.size():
			continue
		var target := party[tidx]
		var target_effects: PackedStringArray = PackedStringArray()

		# HP回復量算出（消費HP/MP/TP/金額/変数値倍率も考慮）
		var raw_hp := (
			ref_atk * skill.attack_power_multiplier
			+ float(target.get_current_hp()) * skill.current_hp_power_rate
			+ float(target.get_max_hp()) * skill.max_hp_power_rate
			+ float(hp_cost) * skill.hp_damage_consumed_hp_multiplier
			+ float(mp_cost) * skill.hp_damage_consumed_mp_multiplier
			+ tp_cost * skill.hp_damage_consumed_tp_multiplier
			+ float(gold_cost) * skill.hp_damage_consumed_gold_multiplier
			+ float(var_cost) * skill.hp_damage_consumed_var_multiplier
			+ float(skill.base_power)
		)
		var hp_val := 0
		if raw_hp > 0.0:
			hp_val = maxi(1, int(round(raw_hp * heal_bonus)))
			if skill.hp_max_damage > 0:
				hp_val = mini(hp_val, skill.hp_max_damage)

		if not target.is_alive():
			if skill.revive_target:
				var gained := target.revive(maxi(1, hp_val))
				target_effects.push_back("蘇生(HP+%d)" % gained)
				any_effect = true
		else:
			if skill.revive_target and skill.revive_fail_if_alive:
				continue
			var can_heal_hp := (
				(skill.allow_overheal_hp and target.get_current_hp() <= target.get_max_hp())
				or (not skill.allow_overheal_hp and target.get_current_hp() < target.get_max_hp())
			)
			if hp_val > 0 and can_heal_hp:
				var healed := target.apply_heal_ex(hp_val, skill.allow_overheal_hp)
				if healed > 0:
					target_effects.push_back("HP+%d" % healed)
					any_effect = true

			var raw_mp := (
				ref_atk * skill.mp_attack_power_multiplier
				+ float(target.get_current_mp()) * skill.current_mp_power_rate
				+ float(target.get_max_mp()) * skill.max_mp_power_rate
				+ float(hp_cost) * skill.mp_damage_consumed_hp_multiplier
				+ float(mp_cost) * skill.mp_damage_consumed_mp_multiplier
				+ tp_cost * skill.mp_damage_consumed_tp_multiplier
				+ float(gold_cost) * skill.mp_damage_consumed_gold_multiplier
				+ float(var_cost) * skill.mp_damage_consumed_var_multiplier
				+ float(skill.mp_base_power)
			)
			var can_heal_mp := (
				(skill.allow_overheal_mp and target.get_current_mp() <= target.get_max_mp())
				or (not skill.allow_overheal_mp and target.get_current_mp() < target.get_max_mp())
			)
			if raw_mp > 0.0 and can_heal_mp:
				var mp_val := maxi(1, int(round(raw_mp * heal_bonus)))
				if skill.mp_max_damage > 0:
					mp_val = mini(mp_val, skill.mp_max_damage)
				var mp_delta := target.apply_mp_change_ex(mp_val, skill.allow_overheal_mp)
				if mp_delta > 0:
					target_effects.push_back("MP+%d" % mp_delta)
					any_effect = true

			var raw_tp := (
				float(target.get_current_tp()) * skill.current_tp_power_rate
				+ float(target.get_max_tp()) * skill.max_tp_power_rate
				+ float(hp_cost) * skill.tp_damage_consumed_hp_multiplier
				+ float(mp_cost) * skill.tp_damage_consumed_mp_multiplier
				+ tp_cost * skill.tp_damage_consumed_tp_multiplier
				+ float(gold_cost) * skill.tp_damage_consumed_gold_multiplier
				+ float(var_cost) * skill.tp_damage_consumed_var_multiplier
				+ float(skill.tp_base_power)
			)
			var can_heal_tp := (
				(skill.allow_overheal_tp and target.get_current_tp() <= float(target.get_max_tp()) + 1e-6)
				or (not skill.allow_overheal_tp and target.get_current_tp() < float(target.get_max_tp()) - 1e-6)
			)
			if raw_tp > 0.0 and can_heal_tp:
				var tp_val := raw_tp * heal_bonus
				if skill.tp_max_damage > 0.0:
					tp_val = minf(tp_val, skill.tp_max_damage)
				var tp_delta := target.apply_tp_change_ex(tp_val, skill.allow_overheal_tp)
				if tp_delta > 0.0:
					target_effects.push_back("TP+%.1f" % tp_delta)
					any_effect = true

			for rem: StatusRemoveEntry in skill.status_removes:
				if rem != null and target.has_status_effect(rem.status_id):
					if target.remove_status_effect(rem.status_id):
						var st_name := rem.status_id
						if status_db != null:
							var st := status_db.get_status_effect_by_id(rem.status_id)
							if st != null:
								st_name = st.display_name
						target_effects.push_back("%s解除" % st_name)
						any_effect = true

		if not target_effects.is_empty():
			logs.push_back("%s: %s" % [target.get_display_name(), ", ".join(target_effects)])

	# マップ専用のエンカウント率操作効果（0.5=半減, -1.0=2倍）
	var enc_mod := float(skill.encounter_rate_modifier)
	var enc_steps := int(skill.encounter_rate_modifier_steps)
	if not is_zero_approx(enc_mod) and enc_steps > 0:
		apply_encounter_rate_modifier(enc_mod, enc_steps)
		any_effect = true
		logs.push_back("エンカウント率操作 %.2f（%d歩）" % [enc_mod, enc_steps])

	if not any_effect and common_event_ids.is_empty():
		return { "ok": false, "message": "回復・解除できる対象がいなかったため、コストは消費されませんでした。" }

	if hp_cost > 0:
		user.consume_hp(hp_cost)
	if mp_cost > 0:
		user.consume_mp(mp_cost)
	if tp_cost > 0.0:
		user.consume_tp(tp_cost)
	if gold_cost > 0:
		add_gold(-gold_cost)
	if not var_cost_key.is_empty() and var_cost > 0:
		set_int_var(var_cost_key, get_int_var(var_cost_key) - var_cost)
	for entry: ItemCostEntry in skill.item_costs:
		if entry != null and not entry.item_id.is_empty() and entry.count > 0:
			add_item(entry.item_id, -entry.count)

	var skill_msg := "%s は %s を唱えた！" % [user.get_display_name(), skill.display_name]
	if not logs.is_empty():
		skill_msg = "%s は %s を唱えた！（%s）" % [user.get_display_name(), skill.display_name, " / ".join(logs)]
	return {
		"ok": true,
		"message": skill_msg,
		"common_event_ids": common_event_ids,
	}


func equip_from_inventory(member_idx: int, slot_id: String, equip_id: String) -> Dictionary:
	if member_idx < 0 or member_idx >= party.size():
		return { "ok": false, "message": "キャラクターが不正です。" }
	var count := int(inventory_equipments.get(equip_id, 0))
	if count <= 0:
		return { "ok": false, "message": "その装備を所持していません。" }
	var eq := get_equipment_data(equip_id)
	if eq == null:
		return { "ok": false, "message": "装備データが見つかりません。" }

	var member := party[member_idx]
	if is_party_member_equip_locked(member_idx):
		return { "ok": false, "message": "%s は装備変更が禁止されています。" % member.get_display_name() }
	if member.is_slot_locked(slot_id):
		return { "ok": false, "message": "このスロットは装備固定のため変更できません。" }
	member.set_condition_context(condition_db, tag_condition_db, 1)
	if not member.is_equip_condition_met(eq):
		var cond_name := eq.equip_condition_id
		if condition_db != null:
			var cd := condition_db.get_condition_by_id(eq.equip_condition_id)
			if cd != null and not cd.display_name.is_empty():
				cond_name = cd.display_name
		return { "ok": false, "message": "装備条件「%s」を満たしていません。" % cond_name }
	if not member.can_equip(slot_id, eq):
		return { "ok": false, "message": "装備条件（スロット・同時装備禁止・EP上限）を満たしていません。" }

	var before_equipped: Dictionary = member.get_equipped_items().duplicate()
	if not member.equip_item(slot_id, eq):
		return { "ok": false, "message": "装備の変更に失敗しました。" }

	# バッグから新装備を1個消費
	if count <= 1:
		inventory_equipments.erase(equip_id)
	else:
		inventory_equipments[equip_id] = count - 1

	# 変更前の装備と変更後の装備を比較し、外れた装備（上書き・両手ブロック含む）をバッグへ返却
	var after_equipped: Dictionary = member.get_equipped_items()
	for prev_slot in before_equipped.keys():
		var prev_eq: EquipmentData = before_equipped[prev_slot]
		if prev_eq == null:
			continue
		var after_eq: EquipmentData = after_equipped.get(prev_slot, null)
		if after_eq == null or after_eq.equipment_id != prev_eq.equipment_id or after_eq.get_forged_instance_id() != prev_eq.get_forged_instance_id():
			if prev_eq.get_forged_instance_id().is_empty():
				var pid := prev_eq.equipment_id
				inventory_equipments[pid] = int(inventory_equipments.get(pid, 0)) + 1

	var msan := member.sanitize_masteries()
	var removed_masteries: PackedStringArray = msan.get("removed_mastery_ids", PackedStringArray())
	var refunded_cp: int = int(msan.get("refunded_cp", 0))
	refresh_member_skills(member, false)
	var san := member.sanitize_skill_slots()
	var removed_ids: PackedStringArray = san.get("removed_skill_ids", PackedStringArray())
	var msg := "%s に「%s」を装備しました。" % [member.get_display_name(), eq.display_name]
	if not removed_masteries.is_empty():
		msg += "（未習得化により極意解除: %s / 返還CP:%d）" % [_format_removed_mastery_names(removed_masteries), refunded_cp]
	if not removed_ids.is_empty():
		msg += "（整合性調整で解除: %s）" % _format_removed_skill_names(member, removed_ids)
	if bool(san.get("still_negative_cp", false)):
		msg += " ※残りCPがマイナス（%d）です。極意強化の調整が必要です。" % int(san.get("remaining_cp", 0))
	return {
		"ok": true,
		"message": msg,
	}


func unequip_to_inventory(member_idx: int, slot_id: String) -> Dictionary:
	if member_idx < 0 or member_idx >= party.size():
		return { "ok": false, "message": "キャラクターが不正です。" }
	var member := party[member_idx]
	if is_party_member_equip_locked(member_idx):
		return { "ok": false, "message": "%s は装備変更が禁止されています。" % member.get_display_name() }
	if member.is_slot_locked(slot_id):
		return { "ok": false, "message": "このスロットは装備固定のため外せません。" }
	var before_equipped: Dictionary = member.get_equipped_items().duplicate()
	if not before_equipped.has(slot_id):
		return { "ok": false, "message": "そのスロットには何も装備されていません。" }
	var removed_eq: EquipmentData = before_equipped[slot_id]
	member.unequip_slot(slot_id)
	if removed_eq != null and not removed_eq.equipment_id.is_empty():
		if removed_eq.get_forged_instance_id().is_empty():
			var rid := removed_eq.equipment_id
			inventory_equipments[rid] = int(inventory_equipments.get(rid, 0)) + 1
	var msan := member.sanitize_masteries()
	var removed_masteries: PackedStringArray = msan.get("removed_mastery_ids", PackedStringArray())
	var refunded_cp: int = int(msan.get("refunded_cp", 0))
	refresh_member_skills(member, false)
	var san := member.sanitize_skill_slots()
	var removed_ids: PackedStringArray = san.get("removed_skill_ids", PackedStringArray())
	var msg := "%s の「%s」を外しました。" % [member.get_display_name(), removed_eq.display_name if removed_eq != null else slot_id]
	if not removed_masteries.is_empty():
		msg += "（未習得化により極意解除: %s / 返還CP:%d）" % [_format_removed_mastery_names(removed_masteries), refunded_cp]
	if not removed_ids.is_empty():
		msg += "（整合性調整で解除: %s）" % _format_removed_skill_names(member, removed_ids)
	if bool(san.get("still_negative_cp", false)):
		msg += " ※残りCPがマイナス（%d）です。極意強化の調整が必要です。" % int(san.get("remaining_cp", 0))
	return {
		"ok": true,
		"message": msg,
	}


func apply_debug_half_damage() -> String:
	var affected := 0
	for m: BattlerState in party:
		if m == null or not m.is_alive():
			continue
		var hp_dmg := maxi(1, m.get_current_hp() / 2)
		if m.get_current_hp() > 1:
			m.apply_damage(mini(hp_dmg, m.get_current_hp() - 1))
		var mp_dmg := m.get_current_mp() / 2
		if mp_dmg > 0:
			m.consume_mp(mp_dmg)
		affected += 1
	return "テスト用: パーティ %d 名のHP・MPを半減しました（回復テストにご利用ください）。" % affected


func get_save_dir() -> String:
	return DatabaseStorage.get_user_game_dir(DatabaseStorage.get_active_game_id()) + SAVE_SUBDIR


static func is_auto_save_slot(slot_idx: int) -> bool:
	return slot_idx == AUTO_SAVE_SLOT_ID


func get_auto_save_path() -> String:
	return get_save_dir() + AUTO_SAVE_FILE_NAME


func get_extra_save_path() -> String:
	return get_save_dir() + EXTRA_SAVE_FILE_NAME


func has_auto_save() -> bool:
	return bool(get_slot_summary(AUTO_SAVE_SLOT_ID).get("exists", false))


func get_save_slot_path(slot_idx: int) -> String:
	if is_auto_save_slot(slot_idx):
		return get_auto_save_path()
	return get_save_dir() + "slot_%d.json" % slot_idx


func get_save_meta_path() -> String:
	return get_save_dir() + SAVE_META_FILE


func _write_last_saved_slot(slot_idx: int) -> void:
	var save_dir := get_save_dir()
	var mk_err := DirAccess.make_dir_recursive_absolute(save_dir)
	if mk_err != OK and mk_err != ERR_ALREADY_EXISTS:
		return
	var wf := FileAccess.open(get_save_meta_path(), FileAccess.WRITE)
	if wf == null:
		return
	wf.store_string(JSON.stringify({ "last_saved_slot": slot_idx }, "\t"))
	wf.close()


func get_last_saved_slot() -> int:
	var meta_path := get_save_meta_path()
	if not FileAccess.file_exists(meta_path):
		return -1
	var rf := FileAccess.open(meta_path, FileAccess.READ)
	if rf == null:
		return -1
	var parsed = JSON.parse_string(rf.get_as_text())
	rf.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return -1
	var max_slots := get_save_slot_count()
	var slot_idx := int((parsed as Dictionary).get("last_saved_slot", -1))
	if slot_idx < 1 or slot_idx > max_slots:
		return -1
	if not bool(get_slot_summary(slot_idx).get("exists", false)):
		return -1
	return slot_idx


func get_default_load_screen_slot() -> int:
	var last_slot := get_last_saved_slot()
	if last_slot >= 1:
		return last_slot
	return 1


func get_default_save_screen_slot() -> int:
	var max_slots := get_save_slot_count()
	if start_origin == "load_game" and loaded_from_slot >= 1 and loaded_from_slot <= max_slots:
		return loaded_from_slot
	for slot_idx in range(1, max_slots + 1):
		if not bool(get_slot_summary(slot_idx).get("exists", false)):
			return slot_idx
	return 1


func get_slot_summary(slot_idx: int) -> Dictionary:
	var path := get_save_slot_path(slot_idx)
	if not FileAccess.file_exists(path):
		return { "exists": false, "slot": slot_idx }
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return { "exists": false, "slot": slot_idx }
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return { "exists": false, "slot": slot_idx }
	var summary: Dictionary = parsed.duplicate(true)
	summary["exists"] = true
	summary["slot"] = slot_idx
	return summary


func _serialize_actor_state(m: BattlerState) -> Dictionary:
	var src: BattlerData = m.get_source_data()
	var eq_ids := {}
	var eq_forged_ids := {}
	var eq_dict: Dictionary = m.get_equipped_items()
	for slot_id in eq_dict.keys():
		var eq: EquipmentData = eq_dict[slot_id]
		if eq != null:
			eq_ids[str(slot_id)] = eq.equipment_id
			var fid := eq.get_forged_instance_id()
			if not fid.is_empty():
				eq_forged_ids[str(slot_id)] = fid
	return {
		"battler_id": src.battler_id if src != null else "",
		"display_name": m.get_display_name(),
		"custom_display_name": m.get_custom_display_name(),
		"level": m.get_level(),
		"experience": m.get_experience(),
		"current_hp": m.get_current_hp(),
		"max_hp": m.get_max_hp(),
		"current_mp": m.get_current_mp(),
		"max_mp": m.get_max_mp(),
		"current_tp": m.get_current_tp(),
		"equipped_ids": eq_ids,
		"equipped_forged_instance_ids": eq_forged_ids,
		"status_effects": m.get_active_status_effects_for_save(),
		"extra_learned_skill_ids": Array(m.get_extra_learned_skill_ids()),
		"forgotten_skill_ids": Array(m.get_forgotten_skill_ids()),
		"extra_learned_mastery_ids": Array(m.get_extra_learned_mastery_ids()),
		"forgotten_mastery_ids": Array(m.get_forgotten_mastery_ids()),
		"captured_skill_id": m.get_captured_skill_id(),
		"captured_enemy_name": m.get_captured_enemy_name(),
		"battle_cooldowns": m.get_battle_cooldowns_for_save(),
		"permanent_stat_bonuses": m.get_permanent_stat_bonuses_for_save(),
		"item_slots": Array(m.get_item_slots()),
		"mastery_levels": m.get_mastery_levels_for_save(),
		"equipped_skill_slot_ids": Array(m.get_equipped_skill_slot_ids()),
		"job_levels": m.get_job_levels_for_save(),
		"job_exps": m.get_job_exps_for_save(),
		"active_job_ids": Array(m.get_active_job_ids()),
		"runtime_job_tag_locks": m.get_runtime_job_tag_locks_for_save(),
		"job_points": m.get_job_points(),
		"job_allocated_points": m.get_job_allocated_points_for_save(),
		"auto_battle_tactic": m.get_auto_battle_tactic(),
	}


func _deserialize_actor_state(p_dict: Dictionary) -> BattlerState:
	if battler_db == null or typeof(p_dict) != TYPE_DICTIONARY:
		return null
	var bid := str(p_dict.get("battler_id", ""))
	var b_data: BattlerData = battler_db.get_battler_by_id(bid)
	if b_data == null:
		return null
	var st := BattlerState.new()
	st.initialize_from_data(b_data, _next_actor_instance_id, BattleManager.BATTLE_TEAM_PLAYER)
	_next_actor_instance_id += 1
	st.set_custom_display_name(str(p_dict.get("custom_display_name", "")))
	_sync_member_contexts(st)
	st.clear_equipped_items()
	var extra_learned := PackedStringArray()
	for sid in p_dict.get("extra_learned_skill_ids", []):
		var s := str(sid).strip_edges()
		if not s.is_empty() and not extra_learned.has(s):
			extra_learned.push_back(s)
	st.set_extra_learned_skill_ids(extra_learned)
	var forgotten_sids := PackedStringArray()
	for sid in p_dict.get("forgotten_skill_ids", []):
		var s := str(sid).strip_edges()
		if not s.is_empty() and not forgotten_sids.has(s):
			forgotten_sids.push_back(s)
	st.set_forgotten_skill_ids(forgotten_sids)
	st.set_captured_skill(
		str(p_dict.get("captured_skill_id", "")),
		str(p_dict.get("captured_enemy_name", ""))
	)
	# 先にレベル・HP/MP/TPを復元してから装備装着（レベル条件付き装備を正しく再装着するため）
	st.restore_runtime_state(
		int(p_dict.get("level", st.get_level())),
		int(p_dict.get("experience", 0)),
		int(p_dict.get("current_hp", st.get_max_hp())),
		int(p_dict.get("current_mp", st.get_max_mp())),
		float(p_dict.get("current_tp", 0.0))
	)
	refresh_member_skills(st, false)
	var eq_ids = p_dict.get("equipped_ids", {})
	var eq_forged_ids = p_dict.get("equipped_forged_instance_ids", {})
	if typeof(eq_ids) == TYPE_DICTIONARY and equipment_db != null:
		for slot_id in eq_ids.keys():
			var s_slot := str(slot_id)
			var fid := str(eq_forged_ids.get(s_slot, "")) if typeof(eq_forged_ids) == TYPE_DICTIONARY else ""
			if not fid.is_empty() and forged_instances.has(fid):
				var built_eq := build_forged_equipment_data(forged_instances[fid] as ForgedEquipmentInstance)
				if built_eq != null:
					st.equip_item_force(s_slot, built_eq)
					continue
			var eq: EquipmentData = equipment_db.get_equipment_by_id(str(eq_ids[slot_id]))
			if eq != null:
				st.equip_item_force(s_slot, eq)
	# 付与中状態異常の復元
	var saved_statuses = p_dict.get("status_effects", [])
	if typeof(saved_statuses) == TYPE_ARRAY and status_db != null:
		for entry in saved_statuses:
			if typeof(entry) != TYPE_DICTIONARY:
				continue
			var sid := str(entry.get("status_id", ""))
			var st_data: StatusEffectData = status_db.get_status_effect_by_id(sid)
			if st_data != null:
				var rem_turns := int(entry.get("remaining_turns", -1 if st_data.is_permanent else maxi(1, int(st_data.min_duration))))
				var saved_snaps = entry.get("snapshots", null)
				if typeof(saved_snaps) == TYPE_ARRAY and not (saved_snaps as Array).is_empty():
					st.add_or_refresh_status_effect_snapshots_array(st_data, rem_turns, false, saved_snaps as Array)
				else:
					var snap_stat := int(entry.get("snapshot_target_stat", 0))
					var snap_val := float(entry.get("snapshot_value", 0.0))
					st.add_or_refresh_status_effect_ex(st_data, rem_turns, false, snap_stat, snap_val)
	# 恒久能力値ボーナスの復元（既存セーブ未記載時は空）
	var saved_perm_stats = p_dict.get("permanent_stat_bonuses", {})
	if typeof(saved_perm_stats) == TYPE_DICTIONARY:
		st.restore_permanent_stat_bonuses(saved_perm_stats)
	# 戦闘をまたぐ残り戦闘回数クールタイムの復元（既存セーブ未記載時は空）
	var saved_bcd = p_dict.get("battle_cooldowns", {})
	if typeof(saved_bcd) == TYPE_DICTIONARY:
		st.restore_battle_cooldowns(saved_bcd)
	# アイテムスロットの復元（既存セーブ未記載時は空スロット）
	var saved_item_slots = p_dict.get("item_slots", [])
	if typeof(saved_item_slots) == TYPE_ARRAY:
		var slot_arr := PackedStringArray()
		for s_item in saved_item_slots:
			slot_arr.push_back(str(s_item).strip_edges())
		st.set_item_slots(slot_arr)
	# 極意強化レベルの復元（既存セーブ未記載時は空辞書）
	var saved_masteries = p_dict.get("mastery_levels", {})
	if typeof(saved_masteries) == TYPE_DICTIONARY:
		st.restore_mastery_levels(saved_masteries)
	else:
		st.clear_mastery_levels()
	var extra_masteries := PackedStringArray()
	for mid in p_dict.get("extra_learned_mastery_ids", []):
		var sm := str(mid).strip_edges()
		if not sm.is_empty() and not extra_masteries.has(sm):
			extra_masteries.push_back(sm)
	st.set_extra_learned_mastery_ids(extra_masteries)
	var forgotten_masteries := PackedStringArray()
	for mid in p_dict.get("forgotten_mastery_ids", []):
		var sm := str(mid).strip_edges()
		if not sm.is_empty() and not forgotten_masteries.has(sm):
			forgotten_masteries.push_back(sm)
	st.set_forgotten_mastery_ids(forgotten_masteries)
	# スキルスロット装着済みIDの復元（既存セーブ未記載時は空配列）
	var saved_skill_slots = p_dict.get("equipped_skill_slot_ids", [])
	var skill_slot_arr := PackedStringArray()
	if typeof(saved_skill_slots) == TYPE_ARRAY:
		for s_sk in saved_skill_slots:
			var s_clean := str(s_sk).strip_edges()
			if not s_clean.is_empty():
				skill_slot_arr.push_back(s_clean)
	st.set_equipped_skill_slot_ids(skill_slot_arr)
	# 職業システム状態の復元（既存セーブ未記載時はデフォルト値で安全に初期化）
	var saved_job_lvs = p_dict.get("job_levels", {})
	if typeof(saved_job_lvs) == TYPE_DICTIONARY and not (saved_job_lvs as Dictionary).is_empty():
		st.restore_job_levels(saved_job_lvs)
	var saved_job_exps = p_dict.get("job_exps", {})
	if typeof(saved_job_exps) == TYPE_DICTIONARY:
		st.restore_job_exps(saved_job_exps)
	var saved_active_jobs = p_dict.get("active_job_ids", null)
	if typeof(saved_active_jobs) == TYPE_ARRAY:
		var aj_arr := PackedStringArray()
		for j in saved_active_jobs:
			var jid := str(j).strip_edges()
			if not jid.is_empty():
				aj_arr.push_back(jid)
		st.set_active_job_ids(aj_arr)
	var saved_jlocks = p_dict.get("runtime_job_tag_locks", {})
	if typeof(saved_jlocks) == TYPE_DICTIONARY:
		st.restore_runtime_job_tag_locks(saved_jlocks)
	st.set_job_points(int(p_dict.get("job_points", 0)))
	var saved_jalloc = p_dict.get("job_allocated_points", {})
	if typeof(saved_jalloc) == TYPE_DICTIONARY:
		st.restore_job_allocated_points(saved_jalloc)
	# オートバトル作戦の復元（既存セーブ未記載時はバランス型）
	st.set_auto_battle_tactic(clampi(
		int(p_dict.get("auto_battle_tactic", BattleManager.AUTO_TACTIC_BALANCED)),
		BattleManager.AUTO_TACTIC_BALANCED,
		BattleManager.AUTO_TACTIC_SAVE
	))
	# 装備・状態異常補正適用後に現在値を再同期
	st.restore_runtime_state(
		int(p_dict.get("level", st.get_level())),
		int(p_dict.get("experience", 0)),
		int(p_dict.get("current_hp", st.get_max_hp())),
		int(p_dict.get("current_mp", st.get_max_mp())),
		float(p_dict.get("current_tp", 0.0))
	)
	refresh_member_skills(st, false)
	st.sanitize_skill_slots()
	return st


func save_to_slot(slot_idx: int, map_context: Dictionary) -> Dictionary:
	var save_dir := get_save_dir()
	var mk_err := DirAccess.make_dir_recursive_absolute(save_dir)
	if mk_err != OK and mk_err != ERR_ALREADY_EXISTS:
		return { "ok": false, "message": "セーブフォルダの作成に失敗しました。" }

	var party_arr: Array = []
	for m: BattlerState in party:
		if m != null:
			party_arr.append(_serialize_actor_state(m))

	var reserve_dict: Dictionary = {}
	for aid in reserve_actors.keys():
		var rm = reserve_actors[aid]
		if rm is BattlerState:
			reserve_dict[str(aid)] = _serialize_actor_state(rm as BattlerState)

	var save_bgm_id := str(map_context.get("playing_bgm_id", "")) if map_context.has("playing_bgm_id") else AudioManager.get_current_bgm_id()
	var save_bgs_id := str(map_context.get("playing_bgs_id", "")) if map_context.has("playing_bgs_id") else AudioManager.get_current_bgs_id()
	var cur_sys_db := system_db if system_db != null else (DatabaseStorage.load_database(DatabaseStorage.SYSTEM_DB_FILE) as GameSystemDatabase)
	var cur_game_ver_id := int(cur_sys_db.game_version_id) if cur_sys_db != null else 0
	var cur_game_ver_disp := cur_sys_db.format_game_version_string() if cur_sys_db != null and cur_sys_db.has_method("format_game_version_string") else ""
	var payload := {
		"version": 3,
		"app_version": AppVersion.DISPLAY_VERSION,
		"app_identifier_version": AppVersion.IDENTIFIER_VERSION,
		"game_version_id": cur_game_ver_id,
		"game_version_display": cur_game_ver_disp,
		"saved_at": Time.get_datetime_string_from_system(false, true),
		"game_id": DatabaseStorage.get_active_game_id(),
		"game_name": DatabaseStorage.get_active_game_name(),
		"map_id": str(map_context.get("map_id", current_map_id)),
		"map_name": str(map_context.get("map_name", "プロトタイプマップ")),
		"player_pos": [
			int(map_context.get("player_x", 0)),
			int(map_context.get("player_y", 0)),
		],
		"player_dir": int(map_context.get("player_dir", MapEventData.Direction.DOWN)),
		"player_charachip": str(map_context.get("player_charachip", "")),
		"gold": gold,
		"bank_gold": bank_gold,
		"storage_items": storage_items.duplicate(true),
		"storage_equipments": storage_equipments.duplicate(true),
		"storage_forged_instances": serialize_storage_forged_instances_for_save(),
		"play_time_seconds": int(play_time_seconds),
		"has_run_game_start_event": has_run_game_start_event,
		"encounter_step_counter": encounter_step_counter,
		"encounter_rate_modifier_value": encounter_rate_modifier_value,
		"encounter_rate_modifier_steps_remaining": encounter_rate_modifier_steps_remaining,
		"save_disabled": save_disabled,
		"menu_disabled": menu_disabled,
		"encounter_disabled": encounter_disabled,
		"formation_disabled": formation_disabled,
		"actor_formation_locks": actor_formation_locks.duplicate(true),
		"actor_equip_locks": actor_equip_locks.duplicate(true),
		"inventory_stashes": inventory_stashes.duplicate(true),
		"map_name_display_enabled": map_name_display_enabled,
		"player_transparent": player_transparent,
		"followers_enabled": followers_enabled,
		"timer_active": timer_active,
		"timer_seconds": timer_seconds,
		"escape_location_id": escape_location_id,
		"escape_map_id": escape_map_id,
		"escape_pos_x": escape_pos_x,
		"escape_pos_y": escape_pos_y,
		"escape_permission": escape_permission,
		"teleport_allowed": teleport_allowed,
		"current_vehicle": current_vehicle,
		"vehicles": _serialize_vehicles_for_save(),
		"registered_enemy_ids": registered_enemy_ids.duplicate(),
		"registered_item_entries": registered_item_entries.duplicate(),
		"job_unlock_flags": job_unlock_flags.duplicate(true),
		"forged_instances": serialize_forged_instances_for_save(),
		"next_forged_instance_seq": _next_forged_instance_seq,
		"ng_plus_stash_items": ng_plus_stash_items.duplicate(true),
		"ng_plus_stash_equipments": ng_plus_stash_equipments.duplicate(true),
		"ng_plus_stash_forged_instances": ng_plus_stash_forged_instances.duplicate(true),
		"has_pending_ng_plus_item_carryover": has_pending_ng_plus_item_carryover,
		"ally_level_cap": ally_level_cap,
		"enemy_level_cap": enemy_level_cap,
		"current_difficulty_id": current_difficulty_id,
		"current_battle_background_override_id": current_battle_background_override_id,
		"window_skin_path_override": window_skin_path_override,
		"actor_graphic_overrides": actor_graphic_overrides.duplicate(true),
		"vehicle_graphic_overrides": vehicle_graphic_overrides.duplicate(true),
		"current_battle_bgm_id": current_battle_bgm_id,
		"current_victory_me_id": current_victory_me_id,
		"current_victory_bgm_id": current_victory_bgm_id,
		"playing_bgm_id": save_bgm_id,
		"playing_bgs_id": save_bgs_id,
		"party": party_arr,
		"reserve_actors": reserve_dict,
		"standby_actor_ids": standby_actor_ids.duplicate(),
		"actor_display_name_overrides": actor_display_name_overrides.duplicate(true),
		"actor_title_name_overrides": actor_title_name_overrides.duplicate(true),
		"inventory_items": inventory_items.duplicate(true),
		"inventory_equipments": inventory_equipments.duplicate(true),
		"flags": flags.duplicate(true),
		"int_vars": int_vars.duplicate(true),
		"float_vars": float_vars.duplicate(true),
		"string_vars": string_vars.duplicate(true),
		"self_flags": self_flags.duplicate(true),
		"self_int_vars": self_int_vars.duplicate(true),
	}
	if not current_tileset_id_override.strip_edges().is_empty():
		payload["current_tileset_id_override"] = current_tileset_id_override.strip_edges()
	payload["current_panorama_overrides"] = current_panorama_overrides.duplicate(true)
	payload["current_fog_overrides"] = current_fog_overrides.duplicate(true)
	payload["weather_state"] = weather_state.duplicate(true)
	payload["screen_tone_state"] = screen_tone_state.duplicate(true)
	payload["screen_faded_out"] = screen_faded_out
	payload["screen_fade_color"] = screen_fade_color.duplicate(true)
	payload["picture_states"] = picture_states.duplicate(true)
	payload["mask_layer_states"] = mask_layer_states.duplicate(true)
	payload["recollection_effect_enabled"] = recollection_effect_enabled
	payload["letterbox_effect_enabled"] = letterbox_effect_enabled
	payload["map_light_state"] = map_light_state.duplicate(true)

	var path := get_save_slot_path(slot_idx)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return { "ok": false, "message": "セーブファイルを開けませんでした: %s" % path }
	f.store_string(JSON.stringify(payload, "\t"))
	f.close()
	if not is_auto_save_slot(slot_idx):
		_write_last_saved_slot(slot_idx)
	var msg := "オートセーブしました（%s）。" % payload["saved_at"] if is_auto_save_slot(slot_idx) else "スロット %d にセーブしました（%s）。" % [slot_idx, payload["saved_at"]]
	return {
		"ok": true,
		"message": msg,
		"path": path,
	}


func check_save_version_compatibility(save_dict: Dictionary) -> Dictionary:
	# 1. アプリの識別バージョン比較（未来のアプリで作成されたデータは読み込めないようにガード）
	var saved_app_id := str(save_dict.get("app_identifier_version", "")).strip_edges()
	var saved_app_disp := str(save_dict.get("app_version", "")).strip_edges()
	var app_check := DatabaseStorage.check_app_version_compatible(saved_app_id, saved_app_disp)
	if not bool(app_check.get("ok", false)):
		return {
			"ok": false,
			"version_blocked": true,
			"message": str(app_check.get("error", "未来バージョンのアプリで作成されたデータのため読み込めません。")),
		}

	# 2. ゲームバージョン識別数値比較（現在のゲームバージョンより未来のデータは読み込めないようにガード）
	if save_dict.has("game_version_id"):
		var saved_gver_id := int(save_dict.get("game_version_id", 0))
		var cur_sys_db := system_db if system_db != null else (DatabaseStorage.load_database(DatabaseStorage.SYSTEM_DB_FILE) as GameSystemDatabase)
		if cur_sys_db != null:
			var cur_gver_id := int(cur_sys_db.game_version_id)
			if saved_gver_id > cur_gver_id:
				var cur_disp := cur_sys_db.format_game_version_string() if cur_sys_db.has_method("format_game_version_string") else str(cur_gver_id)
				var saved_disp := str(save_dict.get("game_version_display", "")).strip_edges()
				if saved_disp.is_empty():
					saved_disp = "識別数値 %d" % saved_gver_id
				return {
					"ok": false,
					"version_blocked": true,
					"message": "このデータは現在のバージョン（%s / 識別数値: %d）より新しいバージョン（%s / 識別数値: %d）で作成されているため読み込めません。" % [
						cur_disp,
						cur_gver_id,
						saved_disp,
						saved_gver_id,
					],
				}
	return { "ok": true }


func load_from_slot(slot_idx: int) -> Dictionary:
	var summary := get_slot_summary(slot_idx)
	if not summary.get("exists", false):
		var empty_msg := "オートセーブデータがありません。" if is_auto_save_slot(slot_idx) else "スロット %d にはセーブデータがありません。" % slot_idx
		return { "ok": false, "message": empty_msg }

	var ver_check := check_save_version_compatibility(summary)
	if not bool(ver_check.get("ok", false)):
		return {
			"ok": false,
			"version_blocked": true,
			"message": str(ver_check.get("message", "未来バージョンのデータのため読み込めません。")),
		}

	gold = int(summary.get("gold", 500))
	bank_gold = clampi(int(summary.get("bank_gold", 0)), 0, get_bank_max_gold())
	storage_items.clear()
	var saved_st_items = summary.get("storage_items", {})
	if typeof(saved_st_items) == TYPE_DICTIONARY:
		for k in saved_st_items.keys():
			var iid := str(k).strip_edges()
			var cnt := clampi(int(saved_st_items[k]), 0, STORAGE_MAX_STACK)
			if not iid.is_empty() and cnt > 0:
				storage_items[iid] = cnt
	storage_equipments.clear()
	var saved_st_equips = summary.get("storage_equipments", {})
	if typeof(saved_st_equips) == TYPE_DICTIONARY:
		for k in saved_st_equips.keys():
			var eid := str(k).strip_edges()
			var cnt := clampi(int(saved_st_equips[k]), 0, STORAGE_MAX_STACK)
			if not eid.is_empty() and cnt > 0:
				storage_equipments[eid] = cnt
	play_time_seconds = float(summary.get("play_time_seconds", 0.0))
	has_run_game_start_event = bool(summary.get("has_run_game_start_event", true))
	current_map_id = str(summary.get("map_id", DatabaseStorage.get_default_start_map_id()))
	encounter_step_counter = maxi(0, int(summary.get("encounter_step_counter", 0)))
	encounter_rate_modifier_value = float(summary.get("encounter_rate_modifier_value", 0.0))
	encounter_rate_modifier_steps_remaining = maxi(0, int(summary.get("encounter_rate_modifier_steps_remaining", 0)))
	save_disabled = bool(summary.get("save_disabled", false))
	menu_disabled = bool(summary.get("menu_disabled", false))
	encounter_disabled = bool(summary.get("encounter_disabled", false))
	formation_disabled = bool(summary.get("formation_disabled", false))
	actor_formation_locks.clear()
	var saved_form_locks = summary.get("actor_formation_locks", {})
	if typeof(saved_form_locks) == TYPE_DICTIONARY:
		for lk in saved_form_locks.keys():
			var laid := str(lk).strip_edges()
			if not laid.is_empty() and bool(saved_form_locks[lk]):
				actor_formation_locks[laid] = true
	actor_equip_locks.clear()
	var saved_equip_locks = summary.get("actor_equip_locks", {})
	if typeof(saved_equip_locks) == TYPE_DICTIONARY:
		for lk in saved_equip_locks.keys():
			var laid := str(lk).strip_edges()
			if not laid.is_empty() and bool(saved_equip_locks[lk]):
				actor_equip_locks[laid] = true
	inventory_stashes.clear()
	var saved_stashes = summary.get("inventory_stashes", {})
	if typeof(saved_stashes) == TYPE_DICTIONARY:
		inventory_stashes = (saved_stashes as Dictionary).duplicate(true)
	map_name_display_enabled = bool(summary.get("map_name_display_enabled", true))
	player_transparent = bool(summary.get("player_transparent", false))
	followers_enabled = bool(summary.get("followers_enabled", false))
	timer_active = bool(summary.get("timer_active", false))
	timer_seconds = clampf(float(summary.get("timer_seconds", 0.0)), 0.0, float(99 * 60 + 59))
	escape_location_id = str(summary.get("escape_location_id", "")).strip_edges()
	escape_map_id = str(summary.get("escape_map_id", "")).strip_edges()
	escape_pos_x = maxi(0, int(summary.get("escape_pos_x", 0)))
	escape_pos_y = maxi(0, int(summary.get("escape_pos_y", 0)))
	escape_permission = clampi(int(summary.get("escape_permission", ESCAPE_PERMISSION_DENY)), ESCAPE_PERMISSION_DENY, ESCAPE_PERMISSION_ALLOW)
	teleport_allowed = bool(summary.get("teleport_allowed", true))
	_restore_vehicles_from_save(summary)
	registered_enemy_ids.clear()
	var saved_reg_e = summary.get("registered_enemy_ids", [])
	if typeof(saved_reg_e) == TYPE_ARRAY:
		for x in saved_reg_e:
			var s := str(x).strip_edges()
			if not s.is_empty() and not registered_enemy_ids.has(s):
				registered_enemy_ids.append(s)
	registered_item_entries.clear()
	var saved_reg_i = summary.get("registered_item_entries", [])
	if typeof(saved_reg_i) == TYPE_ARRAY:
		for x in saved_reg_i:
			var s := str(x).strip_edges()
			if not s.is_empty() and not registered_item_entries.has(s):
				registered_item_entries.append(s)
	job_unlock_flags.clear()
	var saved_j_unlocks = summary.get("job_unlock_flags", {})
	if typeof(saved_j_unlocks) == TYPE_DICTIONARY:
		for jk in saved_j_unlocks.keys():
			var jid := str(jk).strip_edges()
			if not jid.is_empty():
				job_unlock_flags[jid] = bool(saved_j_unlocks[jk])
	restore_forged_instances_from_save(summary.get("forged_instances", []), int(summary.get("next_forged_instance_seq", 1)))
	restore_storage_forged_instances_from_save(summary.get("storage_forged_instances", []))
	restore_ng_plus_stash_from_save(summary)
	ally_level_cap = clampi(int(summary.get("ally_level_cap", 0)), 0, 999)
	enemy_level_cap = clampi(int(summary.get("enemy_level_cap", 0)), 0, 999)
	current_difficulty_id = str(summary.get("current_difficulty_id", "")).strip_edges()
	current_battle_background_override_id = str(summary.get("current_battle_background_override_id", "")).strip_edges()
	current_tileset_id_override = str(summary.get("current_tileset_id_override", "")).strip_edges()
	current_panorama_overrides.clear()
	var saved_panos = summary.get("current_panorama_overrides", {})
	if typeof(saved_panos) == TYPE_DICTIONARY:
		for k in saved_panos.keys():
			var lnum := clampi(int(str(k)), 1, MapBackdropHelper.LAYER_COUNT)
			current_panorama_overrides[str(lnum)] = MapBackdropHelper.normalize_layer_entry(saved_panos[k], false)
	current_fog_overrides.clear()
	var saved_fogs = summary.get("current_fog_overrides", {})
	if typeof(saved_fogs) == TYPE_DICTIONARY:
		for k in saved_fogs.keys():
			var lnum := clampi(int(str(k)), 1, MapBackdropHelper.LAYER_COUNT)
			current_fog_overrides[str(lnum)] = MapBackdropHelper.normalize_layer_entry(saved_fogs[k], true)
	var saved_weather = summary.get("weather_state", {})
	if typeof(saved_weather) == TYPE_DICTIONARY:
		weather_state = {
			"weather_type": clampi(int(saved_weather.get("weather_type", MapWeatherLayer.WEATHER_NONE)), MapWeatherLayer.WEATHER_NONE, MapWeatherLayer.WEATHER_SNOW),
			"target_type": clampi(int(saved_weather.get("target_type", MapWeatherLayer.WEATHER_NONE)), MapWeatherLayer.WEATHER_NONE, MapWeatherLayer.WEATHER_SNOW),
			"target_power": clampi(int(saved_weather.get("target_power", 0)), MapWeatherLayer.POWER_MIN, MapWeatherLayer.POWER_MAX),
			"current_strength": clampf(float(saved_weather.get("current_strength", 0.0)), 0.0, float(MapWeatherLayer.POWER_MAX)),
			"remaining_frames": maxi(0, int(saved_weather.get("remaining_frames", 0))),
		}
	else:
		weather_state = {
			"weather_type": MapWeatherLayer.WEATHER_NONE,
			"target_type": MapWeatherLayer.WEATHER_NONE,
			"target_power": 0,
			"current_strength": 0.0,
			"remaining_frames": 0,
		}
	var saved_tone = summary.get("screen_tone_state", {})
	if typeof(saved_tone) == TYPE_DICTIONARY:
		screen_tone_state = {
			"red": clampf(float(saved_tone.get("red", 0.0)), -255.0, 255.0),
			"green": clampf(float(saved_tone.get("green", 0.0)), -255.0, 255.0),
			"blue": clampf(float(saved_tone.get("blue", 0.0)), -255.0, 255.0),
			"gray": clampf(float(saved_tone.get("gray", 0.0)), 0.0, 255.0),
		}
	else:
		screen_tone_state = { "red": 0.0, "green": 0.0, "blue": 0.0, "gray": 0.0 }
	screen_faded_out = bool(summary.get("screen_faded_out", false))
	var saved_fcol = summary.get("screen_fade_color", {})
	if typeof(saved_fcol) == TYPE_DICTIONARY:
		screen_fade_color = {
			"r": clampi(int(saved_fcol.get("r", 0)), 0, 255),
			"g": clampi(int(saved_fcol.get("g", 0)), 0, 255),
			"b": clampi(int(saved_fcol.get("b", 0)), 0, 255),
		}
	else:
		screen_fade_color = { "r": 0, "g": 0, "b": 0 }
	picture_states.clear()
	var saved_pics = summary.get("picture_states", {})
	if typeof(saved_pics) == TYPE_DICTIONARY:
		picture_states = (saved_pics as Dictionary).duplicate(true)
	mask_layer_states.clear()
	var saved_masks = summary.get("mask_layer_states", {})
	if typeof(saved_masks) == TYPE_DICTIONARY:
		mask_layer_states = (saved_masks as Dictionary).duplicate(true)
	recollection_effect_enabled = bool(summary.get("recollection_effect_enabled", false))
	letterbox_effect_enabled = bool(summary.get("letterbox_effect_enabled", false))
	var saved_light = summary.get("map_light_state", {})
	if typeof(saved_light) == TYPE_DICTIONARY:
		set_map_light_state(saved_light as Dictionary)
	else:
		reset_map_light_state()
	current_battle_bgm_id = str(summary.get("current_battle_bgm_id", system_db.battle_bgm_id if system_db != null else "")) if summary.has("current_battle_bgm_id") else (system_db.battle_bgm_id if system_db != null else "")
	current_victory_me_id = str(summary.get("current_victory_me_id", system_db.victory_me_id if system_db != null else "")) if summary.has("current_victory_me_id") else (system_db.victory_me_id if system_db != null else "")
	current_victory_bgm_id = str(summary.get("current_victory_bgm_id", system_db.victory_bgm_id if system_db != null else "")) if summary.has("current_victory_bgm_id") else (system_db.victory_bgm_id if system_db != null else "")

	var saved_items = summary.get("inventory_items", {})
	inventory_items.clear()
	if typeof(saved_items) == TYPE_DICTIONARY:
		for k in saved_items.keys():
			var iid := str(k)
			var raw_cnt := maxi(0, int(saved_items[k]))
			var cnt := mini(raw_cnt, get_item_addable_count(iid))
			if cnt > 0:
				inventory_items[iid] = cnt

	var saved_equips = summary.get("inventory_equipments", {})
	inventory_equipments.clear()
	if typeof(saved_equips) == TYPE_DICTIONARY:
		for k in saved_equips.keys():
			var eid := str(k)
			var raw_cnt := maxi(0, int(saved_equips[k]))
			var cnt := mini(raw_cnt, get_equipment_addable_count(eid))
			if cnt > 0:
				inventory_equipments[eid] = cnt

	# フラグ・通常変数・小数点変数・文字列変数の復元
	flags.clear()
	var saved_flags = summary.get("flags", {})
	if typeof(saved_flags) == TYPE_DICTIONARY:
		for k in saved_flags.keys():
			flags[str(k)] = bool(saved_flags[k])

	int_vars.clear()
	var saved_ints = summary.get("int_vars", {})
	if typeof(saved_ints) == TYPE_DICTIONARY:
		for k in saved_ints.keys():
			int_vars[str(k)] = clamp_int_var(int(saved_ints[k]))

	float_vars.clear()
	var saved_floats = summary.get("float_vars", {})
	if typeof(saved_floats) == TYPE_DICTIONARY:
		for k in saved_floats.keys():
			float_vars[str(k)] = clamp_float_var(float(saved_floats[k]))

	string_vars.clear()
	var saved_strings = summary.get("string_vars", {})
	if typeof(saved_strings) == TYPE_DICTIONARY:
		for k in saved_strings.keys():
			string_vars[str(k)] = str(saved_strings[k])

	# セルフフラグ・セルフ通常変数の復元
	self_flags.clear()
	var saved_self_flags = summary.get("self_flags", {})
	if typeof(saved_self_flags) == TYPE_DICTIONARY:
		for scope_k in saved_self_flags.keys():
			var slots_dict = saved_self_flags[scope_k]
			if typeof(slots_dict) == TYPE_DICTIONARY:
				var restored_slots: Dictionary = {}
				for slot_k in slots_dict.keys():
					var slot_i := int(slot_k)
					if slot_i >= SELF_SLOT_MIN and slot_i <= SELF_SLOT_MAX:
						restored_slots[str(slot_i)] = bool(slots_dict[slot_k])
				if not restored_slots.is_empty():
					self_flags[str(scope_k)] = restored_slots

	self_int_vars.clear()
	var saved_self_ints = summary.get("self_int_vars", {})
	if typeof(saved_self_ints) == TYPE_DICTIONARY:
		for scope_k in saved_self_ints.keys():
			var slots_dict = saved_self_ints[scope_k]
			if typeof(slots_dict) == TYPE_DICTIONARY:
				var restored_slots: Dictionary = {}
				for slot_k in slots_dict.keys():
					var slot_i := int(slot_k)
					if slot_i >= SELF_SLOT_MIN and slot_i <= SELF_SLOT_MAX:
						restored_slots[str(slot_i)] = clamp_int_var(int(slots_dict[slot_k]))
				if not restored_slots.is_empty():
					self_int_vars[str(scope_k)] = restored_slots

	# パーティおよび控えアクターの復元（0人パーティも正しく復元する）
	actor_display_name_overrides.clear()
	var saved_name_overrides = summary.get("actor_display_name_overrides", {})
	if typeof(saved_name_overrides) == TYPE_DICTIONARY:
		for k in saved_name_overrides.keys():
			var ov_aid := str(k).strip_edges()
			var ov_name := str(saved_name_overrides[k])
			if not ov_aid.is_empty() and not ov_name.is_empty():
				actor_display_name_overrides[ov_aid] = ov_name
	actor_title_name_overrides.clear()
	var saved_title_overrides = summary.get("actor_title_name_overrides", {})
	if typeof(saved_title_overrides) == TYPE_DICTIONARY:
		for k in saved_title_overrides.keys():
			var ov_tid := str(k).strip_edges()
			if not ov_tid.is_empty():
				actor_title_name_overrides[ov_tid] = str(saved_title_overrides[k])
	window_skin_path_override = str(summary.get("window_skin_path_override", "")).strip_edges()
	WindowSkinHelper.set_runtime_window_skin_override(window_skin_path_override)
	restore_actor_original_graphics()
	actor_graphic_overrides.clear()
	var saved_actor_graphics = summary.get("actor_graphic_overrides", {})
	if typeof(saved_actor_graphics) == TYPE_DICTIONARY:
		for k in saved_actor_graphics.keys():
			var g_aid := str(k).strip_edges()
			if not g_aid.is_empty() and typeof(saved_actor_graphics[k]) == TYPE_DICTIONARY:
				actor_graphic_overrides[g_aid] = (saved_actor_graphics[k] as Dictionary).duplicate(true)
	vehicle_graphic_overrides.clear()
	var saved_vehicle_graphics = summary.get("vehicle_graphic_overrides", {})
	if typeof(saved_vehicle_graphics) == TYPE_DICTIONARY:
		for k in saved_vehicle_graphics.keys():
			var vk := str(k).strip_edges()
			var vp := str(saved_vehicle_graphics[k]).strip_edges()
			if not vk.is_empty() and not vp.is_empty():
				vehicle_graphic_overrides[vk] = vp
	_reapply_all_actor_graphic_overrides()

	_next_actor_instance_id = 1
	if battler_db != null and summary.has("party"):
		var saved_party: Array = summary.get("party", [])
		var restored_party: Array[BattlerState] = []
		for p_dict in saved_party:
			var st := _deserialize_actor_state(p_dict)
			if st != null:
				restored_party.append(st)
		party = restored_party

	reserve_actors.clear()
	var saved_reserve = summary.get("reserve_actors", {})
	if battler_db != null and typeof(saved_reserve) == TYPE_DICTIONARY:
		for aid in saved_reserve.keys():
			var st := _deserialize_actor_state(saved_reserve[aid])
			if st != null:
				reserve_actors[str(aid)] = st

	standby_actor_ids.clear()
	if summary.has("standby_actor_ids") and typeof(summary.get("standby_actor_ids")) == TYPE_ARRAY:
		for raw_sid in (summary.get("standby_actor_ids") as Array):
			var sid := str(raw_sid).strip_edges()
			if not sid.is_empty() and reserve_actors.has(sid) and not standby_actor_ids.has(sid):
				standby_actor_ids.append(sid)
	else:
		# 旧セーブ互換：standby_actor_ids 未記載時は reserve_actors をそのまま引き継ぐ
		for aid in reserve_actors.keys():
			var sid := str(aid).strip_edges()
			if not sid.is_empty() and not standby_actor_ids.has(sid):
				standby_actor_ids.append(sid)

	_sync_all_flag_contexts()
	sync_shared_levels()
	start_origin = "load_game"
	loaded_from_slot = slot_idx

	var pos_arr: Array = summary.get("player_pos", [0, 0])
	var map_ctx := {
		"map_id": current_map_id,
		"map_name": str(summary.get("map_name", "")),
		"player_x": int(pos_arr[0]) if pos_arr.size() >= 1 else 0,
		"player_y": int(pos_arr[1]) if pos_arr.size() >= 2 else 0,
		"player_dir": int(summary.get("player_dir", MapEventData.Direction.DOWN)),
		"player_charachip": str(summary.get("player_charachip", "")),
		"playing_bgm_id": str(summary.get("playing_bgm_id", "")),
		"playing_bgs_id": str(summary.get("playing_bgs_id", "")),
	}
	var load_msg := "オートセーブデータを読み込みました。" if is_auto_save_slot(slot_idx) else "スロット %d のセーブデータを読み込みました。" % slot_idx
	return {
		"ok": true,
		"message": load_msg,
		"map_context": map_ctx,
	}


## 通常セーブスロットまたはエクストラセーブ内のフラグ／変数を直接書き換える。
## 現在プレイ中のメモリ上のフラグ／変数は一切変更せず、対象JSONファイルのみを読み書きする。
func operate_save_data_entry(target_kind: String, slot_idx: int, op_kind: String, var_key: String, value: Variant) -> Dictionary:
	var is_extra := (target_kind == "extra")
	var path := ""
	if is_extra:
		path = get_extra_save_path()
	else:
		# 通常スロットのみ対象（オートセーブ用スロット・範囲外スロットは安全にスルー）
		if slot_idx < 1 or slot_idx > get_save_slot_count():
			return { "ok": false, "skipped": true, "message": "対象スロット %d は範囲外のためスルーしました。" % slot_idx }
		path = get_save_slot_path(slot_idx)

	var data: Dictionary = {}
	if FileAccess.file_exists(path):
		var rf := FileAccess.open(path, FileAccess.READ)
		if rf == null:
			return { "ok": false, "skipped": true, "message": "セーブファイルを開けなかったためスルーしました。" }
		var text := rf.get_as_text()
		rf.close()
		var json := JSON.new()
		if json.parse(text) != OK or typeof(json.data) != TYPE_DICTIONARY:
			return { "ok": false, "skipped": true, "message": "セーブデータの読み込みに失敗したためスルーしました。" }
		data = (json.data as Dictionary).duplicate(true)
		var ver_check := check_save_version_compatibility(data)
		if not bool(ver_check.get("ok", false)):
			return {
				"ok": false,
				"skipped": true,
				"version_blocked": true,
				"message": str(ver_check.get("message", "未来バージョンのセーブデータのため書き換えをスキップしました。")),
			}
	else:
		if not is_extra:
			# 通常スロットが未セーブの場合はエラーを出さずスルー
			return { "ok": false, "skipped": true, "message": "スロット %d は未セーブのためスルーしました。" % slot_idx }
		var mk_err := DirAccess.make_dir_recursive_absolute(get_save_dir())
		if mk_err != OK and mk_err != ERR_ALREADY_EXISTS:
			return { "ok": false, "skipped": true, "message": "セーブフォルダの作成に失敗しました。" }
		var cur_sys_db_ex := system_db if system_db != null else (DatabaseStorage.load_database(DatabaseStorage.SYSTEM_DB_FILE) as GameSystemDatabase)
		data = {
			"version": 3,
			"app_version": AppVersion.DISPLAY_VERSION,
			"app_identifier_version": AppVersion.IDENTIFIER_VERSION,
			"game_version_id": int(cur_sys_db_ex.game_version_id) if cur_sys_db_ex != null else 0,
			"game_version_display": cur_sys_db_ex.format_game_version_string() if cur_sys_db_ex != null and cur_sys_db_ex.has_method("format_game_version_string") else "",
			"is_extra_save": true,
			"game_id": DatabaseStorage.get_active_game_id(),
			"game_name": DatabaseStorage.get_active_game_name(),
			"flags": {},
			"int_vars": {},
			"float_vars": {},
			"string_vars": {},
		}

	var clean_key := normalize_var_key(var_key)
	if clean_key.is_empty():
		return { "ok": false, "skipped": true, "message": "対象キーが空のためスルーしました。" }

	match op_kind:
		"flag":
			var d_flags: Dictionary = (data.get("flags", {}) as Dictionary).duplicate(true) if typeof(data.get("flags", null)) == TYPE_DICTIONARY else {}
			d_flags[clean_key] = bool(value)
			data["flags"] = d_flags
		"int_var":
			var d_ints: Dictionary = (data.get("int_vars", {}) as Dictionary).duplicate(true) if typeof(data.get("int_vars", null)) == TYPE_DICTIONARY else {}
			d_ints[clean_key] = clamp_int_var(int(value))
			data["int_vars"] = d_ints
		"float_var":
			var d_floats: Dictionary = (data.get("float_vars", {}) as Dictionary).duplicate(true) if typeof(data.get("float_vars", null)) == TYPE_DICTIONARY else {}
			d_floats[clean_key] = clamp_float_var(float(value))
			data["float_vars"] = d_floats
		"string_var":
			var d_strings: Dictionary = (data.get("string_vars", {}) as Dictionary).duplicate(true) if typeof(data.get("string_vars", null)) == TYPE_DICTIONARY else {}
			d_strings[clean_key] = str(value)
			data["string_vars"] = d_strings
		_:
			return { "ok": false, "skipped": true, "message": "未対応の操作種別です: %s" % op_kind }

	data["saved_at"] = Time.get_datetime_string_from_system(false, true)
	var wf := FileAccess.open(path, FileAccess.WRITE)
	if wf == null:
		return { "ok": false, "skipped": true, "message": "セーブファイルへの書き込みに失敗しました: %s" % path }
	wf.store_string(JSON.stringify(data, "\t"))
	wf.close()
	return { "ok": true, "skipped": false, "path": path, "message": "セーブデータを更新しました。" }


func build_suggested_save_backup_filename(slot_idx: int) -> String:
	var gid := DatabaseStorage.get_active_game_id()
	var dt := Time.get_datetime_dict_from_system()
	return "%s_slot%d_%04d%02d%02d_%02d%02d%02d.json" % [
		gid if not gid.is_empty() else "save",
		slot_idx,
		int(dt["year"]),
		int(dt["month"]),
		int(dt["day"]),
		int(dt["hour"]),
		int(dt["minute"]),
		int(dt["second"]),
	]


func validate_external_save_file(src_path: String) -> Dictionary:
	var norm_path := src_path.strip_edges()
	if norm_path.is_empty() or not FileAccess.file_exists(norm_path):
		return { "ok": false, "message": "指定されたファイルが見つかりません。" }
	var f := FileAccess.open(norm_path, FileAccess.READ)
	if f == null:
		return { "ok": false, "message": "セーブファイルを開けませんでした: %s" % norm_path }
	var raw_text := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(raw_text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return { "ok": false, "message": "有効な JSON 形式のセーブデータではありません。" }
	var dict := parsed as Dictionary
	if not dict.has("party") or (not dict.has("version") and not dict.has("map_id")):
		return { "ok": false, "message": "セーブデータの必須項目が不足しています。" }
	var ver_check := check_save_version_compatibility(dict)
	if not bool(ver_check.get("ok", false)):
		return ver_check
	return {
		"ok": true,
		"summary": dict,
		"raw_text": raw_text,
	}


func export_save_slot_to_file(slot_idx: int, dest_path: String) -> Dictionary:
	if slot_idx < 1 or slot_idx > get_save_slot_count():
		return { "ok": false, "message": "不正なセーブスロット番号です: %d" % slot_idx }
	var src_path := get_save_slot_path(slot_idx)
	if not FileAccess.file_exists(src_path):
		return { "ok": false, "message": "スロット %d にはセーブデータがありません。" % slot_idx }
	var norm_dest := dest_path.strip_edges()
	if norm_dest.is_empty():
		return { "ok": false, "message": "書き出し先のファイルパスが指定されていません。" }

	var rf := FileAccess.open(src_path, FileAccess.READ)
	if rf == null:
		return { "ok": false, "message": "元のセーブファイルを読み込めませんでした。" }
	var raw_text := rf.get_as_text()
	rf.close()

	var parent_dir := norm_dest.get_base_dir()
	if not parent_dir.is_empty():
		DirAccess.make_dir_recursive_absolute(parent_dir)

	var wf := FileAccess.open(norm_dest, FileAccess.WRITE)
	if wf == null:
		return { "ok": false, "message": "バックアップファイルに書き込めませんでした: %s" % norm_dest }
	wf.store_string(raw_text)
	wf.close()
	return {
		"ok": true,
		"message": "スロット %d のセーブデータをバックアップしました:\n%s" % [slot_idx, norm_dest],
		"path": norm_dest,
	}


func import_save_slot_from_file(slot_idx: int, src_path: String) -> Dictionary:
	if slot_idx < 1 or slot_idx > get_save_slot_count():
		return { "ok": false, "message": "不正なセーブスロット番号です: %d" % slot_idx }
	var check := validate_external_save_file(src_path)
	if not bool(check.get("ok", false)):
		return check

	var save_dir := get_save_dir()
	var mk_err := DirAccess.make_dir_recursive_absolute(save_dir)
	if mk_err != OK and mk_err != ERR_ALREADY_EXISTS:
		return { "ok": false, "message": "セーブフォルダの作成に失敗しました。" }

	var dest_path := get_save_slot_path(slot_idx)
	var wf := FileAccess.open(dest_path, FileAccess.WRITE)
	if wf == null:
		return { "ok": false, "message": "スロット %d のセーブファイルに書き込めませんでした。" % slot_idx }
	var summary := check.get("summary", {}) as Dictionary
	wf.store_string(JSON.stringify(summary, "\t"))
	wf.close()
	return {
		"ok": true,
		"message": "外部セーブファイルをスロット %d に読み込みました。" % slot_idx,
		"path": dest_path,
	}


func delete_save_slot(slot_idx: int) -> Dictionary:
	if slot_idx < 1 or slot_idx > get_save_slot_count():
		return { "ok": false, "message": "不正なセーブスロット番号です: %d" % slot_idx }
	var path := get_save_slot_path(slot_idx)
	if not FileAccess.file_exists(path):
		return { "ok": false, "message": "スロット %d にはセーブデータがありません。" % slot_idx }
	var err := DirAccess.remove_absolute(path)
	if err != OK:
		return { "ok": false, "message": "スロット %d のセーブファイル削除に失敗しました (err=%d)。" % [slot_idx, err] }
	var meta_path := get_save_meta_path()
	if FileAccess.file_exists(meta_path):
		var rf := FileAccess.open(meta_path, FileAccess.READ)
		if rf != null:
			var parsed = JSON.parse_string(rf.get_as_text())
			rf.close()
			if typeof(parsed) == TYPE_DICTIONARY and int((parsed as Dictionary).get("last_saved_slot", -1)) == slot_idx:
				DirAccess.remove_absolute(meta_path)
	return {
		"ok": true,
		"message": "スロット %d のセーブデータを削除しました。" % slot_idx,
	}


static func format_play_time(seconds: float) -> String:
	var total := maxi(0, int(seconds))
	var h := total / 3600
	var m := (total % 3600) / 60
	var s := total % 60
	return "%02d:%02d:%02d" % [h, m, s]


# ============================================================================
# フラグ・通常変数・小数点変数・文字列変数 操作 API
# ============================================================================

static func normalize_var_key(raw_key: String) -> String:
	var k := raw_key.strip_edges()
	return k if not k.is_empty() else "1"


static func clamp_int_var(value: int) -> int:
	if value < INT_VAR_MIN:
		return INT_VAR_MIN
	if value > INT_VAR_MAX:
		return INT_VAR_MAX
	return value


static func clamp_float_var(value: float) -> float:
	if is_nan(value):
		return 0.0
	if is_inf(value):
		return FLOAT_VAR_MAX if value > 0.0 else FLOAT_VAR_MIN
	return clampf(value, FLOAT_VAR_MIN, FLOAT_VAR_MAX)


func get_flag(flag_key: String) -> bool:
	var k := normalize_var_key(flag_key)
	return bool(flags.get(k, false))


func set_flag(flag_key: String, value: bool) -> void:
	var k := normalize_var_key(flag_key)
	flags[k] = value
	_sync_all_flag_contexts()


func toggle_flag(flag_key: String) -> bool:
	var next := not get_flag(flag_key)
	set_flag(flag_key, next)
	return next


func get_int_var_display_name(var_key: String) -> String:
	var k := var_key.strip_edges()
	if k.is_empty():
		return ""
	if int_var_name_db != null:
		var dname := str(int_var_name_db.get_display_name_by_id(k))
		if not dname.is_empty():
			return dname
	return k


func get_int_var(var_key: String) -> int:
	var k := normalize_var_key(var_key)
	return clamp_int_var(int(int_vars.get(k, 0)))


func set_int_var(var_key: String, value: int) -> int:
	var k := normalize_var_key(var_key)
	var clamped := clamp_int_var(value)
	int_vars[k] = clamped
	return clamped


func operate_int_var(var_key: String, op: String, operand: int) -> int:
	var cur := get_int_var(var_key)
	var rhs := clamp_int_var(operand)
	var result: int = cur
	match op:
		"set":
			result = rhs
		"add":
			result = clamp_int_var(cur + rhs)
		"sub":
			result = clamp_int_var(cur - rhs)
		"mul":
			# 64bitオーバーフローを防止しつつ ±999,999,999,999 に丸める
			var prod_f: float = float(cur) * float(rhs)
			if prod_f >= float(INT_VAR_MAX):
				result = INT_VAR_MAX
			elif prod_f <= float(INT_VAR_MIN):
				result = INT_VAR_MIN
			else:
				result = clamp_int_var(cur * rhs)
		"div":
			if rhs != 0:
				result = clamp_int_var(int(cur / rhs))
		"mod":
			if rhs != 0:
				result = clamp_int_var(cur % rhs)
	return set_int_var(var_key, result)


func get_float_var(var_key: String) -> float:
	var k := normalize_var_key(var_key)
	return clamp_float_var(float(float_vars.get(k, 0.0)))


func set_float_var(var_key: String, value: float) -> float:
	var k := normalize_var_key(var_key)
	var clamped := clamp_float_var(value)
	float_vars[k] = clamped
	return clamped


func operate_float_var(var_key: String, op: String, operand: float) -> float:
	var cur := get_float_var(var_key)
	var rhs := clamp_float_var(operand)
	var result: float = cur
	match op:
		"set":
			result = rhs
		"add":
			result = cur + rhs
		"sub":
			result = cur - rhs
		"mul":
			result = cur * rhs
		"div":
			if absf(rhs) > 1e-12:
				result = cur / rhs
	return set_float_var(var_key, result)


func get_string_var(var_key: String) -> String:
	var k := normalize_var_key(var_key)
	return str(string_vars.get(k, ""))


func set_string_var(var_key: String, value: String) -> String:
	var k := normalize_var_key(var_key)
	string_vars[k] = value
	return value


func operate_string_var(var_key: String, op: String, operand: String) -> String:
	var cur := get_string_var(var_key)
	match op:
		"set":
			return set_string_var(var_key, operand)
		"append":
			return set_string_var(var_key, cur + operand)
		"clear":
			return set_string_var(var_key, "")
	return cur


## 各マップイベント固有のスコープキーを生成する（event_id が空＝ゲーム開始時イベント等は空文字列を返す）
static func build_event_scope_key(map_id: String, event_id: String) -> String:
	var eid := event_id.strip_edges()
	if eid.is_empty():
		return ""
	var mid := map_id.strip_edges()
	return "%s::%s" % [mid if not mid.is_empty() else "default_map", eid]


static func normalize_self_slot(slot: int) -> int:
	if slot < SELF_SLOT_MIN or slot > SELF_SLOT_MAX:
		return -1
	return slot


func get_self_flag(event_scope_key: String, slot: int) -> bool:
	var sk := event_scope_key.strip_edges()
	var ns := normalize_self_slot(slot)
	if sk.is_empty() or ns < 0:
		return false
	if not self_flags.has(sk):
		return false
	var bucket: Dictionary = self_flags[sk]
	return bool(bucket.get(str(ns), false))


func set_self_flag(event_scope_key: String, slot: int, value: bool) -> void:
	var sk := event_scope_key.strip_edges()
	var ns := normalize_self_slot(slot)
	if sk.is_empty() or ns < 0:
		return
	if not self_flags.has(sk):
		self_flags[sk] = {}
	self_flags[sk][str(ns)] = value


func toggle_self_flag(event_scope_key: String, slot: int) -> bool:
	var sk := event_scope_key.strip_edges()
	var ns := normalize_self_slot(slot)
	if sk.is_empty() or ns < 0:
		return false
	var next := not get_self_flag(sk, ns)
	set_self_flag(sk, ns, next)
	return next


func get_self_int_var(event_scope_key: String, slot: int) -> int:
	var sk := event_scope_key.strip_edges()
	var ns := normalize_self_slot(slot)
	if sk.is_empty() or ns < 0:
		return 0
	if not self_int_vars.has(sk):
		return 0
	var bucket: Dictionary = self_int_vars[sk]
	return clamp_int_var(int(bucket.get(str(ns), 0)))


func set_self_int_var(event_scope_key: String, slot: int, value: int) -> int:
	var sk := event_scope_key.strip_edges()
	var ns := normalize_self_slot(slot)
	if sk.is_empty() or ns < 0:
		return 0
	if not self_int_vars.has(sk):
		self_int_vars[sk] = {}
	var clamped := clamp_int_var(value)
	self_int_vars[sk][str(ns)] = clamped
	return clamped


func operate_self_int_var(event_scope_key: String, slot: int, op: String, operand: int) -> int:
	var sk := event_scope_key.strip_edges()
	var ns := normalize_self_slot(slot)
	if sk.is_empty() or ns < 0:
		return 0
	var cur := get_self_int_var(sk, ns)
	var rhs := clamp_int_var(operand)
	var result: int = cur
	match op:
		"set":
			result = rhs
		"add":
			result = clamp_int_var(cur + rhs)
		"sub":
			result = clamp_int_var(cur - rhs)
		"mul":
			var prod_f: float = float(cur) * float(rhs)
			if prod_f >= float(INT_VAR_MAX):
				result = INT_VAR_MAX
			elif prod_f <= float(INT_VAR_MIN):
				result = INT_VAR_MIN
			else:
				result = clamp_int_var(cur * rhs)
		"div":
			if rhs != 0:
				result = clamp_int_var(int(cur / rhs))
		"mod":
			if rhs != 0:
				result = clamp_int_var(cur % rhs)
	return set_self_int_var(sk, ns, result)


## 文章中の変数プレースホルダを展開する（\V[id], \F[id], \S[id], \B[id], \SV[1..5], \SB[1..5], \G）。
func expand_text_placeholders(raw: String, event_scope_key: String = "") -> String:
	var text := raw.replace("\\G", "%d" % gold)
	var re := RegEx.new()
	if re.compile("\\\\(SV|SB|[VFSB])\\[([^\\]]+)\\]") == OK:
		var matches := re.search_all(text)
		for i in range(matches.size() - 1, -1, -1):
			var m: RegExMatch = matches[i]
			var kind := m.get_string(1)
			var key := m.get_string(2)
			var repl := ""
			match kind:
				"V":
					repl = str(get_int_var(key))
				"F":
					repl = "%.4f" % get_float_var(key)
					repl = repl.rstrip("0").rstrip(".")
				"S":
					repl = get_string_var(key)
				"B":
					repl = "ON" if get_flag(key) else "OFF"
				"SV":
					repl = str(get_self_int_var(event_scope_key, int(key)))
				"SB":
					repl = "ON" if get_self_flag(event_scope_key, int(key)) else "OFF"
			text = text.substr(0, m.get_start()) + repl + text.substr(m.get_end())
	return text


# ============================================================================
# 所持品・所持金・主人公能力値参照・ショップ売買 API
# ============================================================================

func get_default_max_possession_count() -> int:
	if system_db != null:
		return clampi(int(system_db.max_possession_count), 1, 999999)
	return 99


func get_max_item_count(item_id: String) -> int:
	var item := get_item_data(item_id)
	if item != null and item.max_possession_count > 0:
		return int(item.max_possession_count)
	return get_default_max_possession_count()


func get_max_equipment_count(equip_id: String) -> int:
	var eq := get_equipment_data(equip_id)
	if eq != null and eq.max_possession_count > 0:
		return int(eq.max_possession_count)
	return get_default_max_possession_count()


func get_item_possession_tag(item_id: String) -> String:
	var item := get_item_data(item_id)
	if item != null:
		return item.max_possession_tag.strip_edges()
	return ""


func get_equipment_possession_tag(equip_id: String) -> String:
	var eq := get_equipment_data(equip_id)
	if eq != null:
		return eq.max_possession_tag.strip_edges()
	return ""


## システムDBのタグ共有最大所持数（0以下=制限なし）
func get_possession_tag_limit(tag: String) -> int:
	var clean_tag := tag.strip_edges()
	if clean_tag.is_empty() or system_db == null:
		return 0
	return maxi(0, int(system_db.get_item_possession_tag_limit(clean_tag)))


## 指定タグを持つ所持アイテム・装備の合計所持数
func get_possession_tag_total_count(tag: String) -> int:
	var clean_tag := tag.strip_edges()
	if clean_tag.is_empty():
		return 0
	var total := 0
	for k in inventory_items.keys():
		var iid := str(k)
		var cnt := maxi(0, int(inventory_items.get(k, 0)))
		if cnt > 0 and get_item_possession_tag(iid) == clean_tag:
			total += cnt
	for k in inventory_equipments.keys():
		var eid := str(k)
		var cnt := maxi(0, int(inventory_equipments.get(k, 0)))
		if cnt > 0 and get_equipment_possession_tag(eid) == clean_tag:
			total += cnt
	return total


## 指定タグの残り空き枠（制限なしの場合は -1）
func get_possession_tag_remaining_capacity(tag: String) -> int:
	var limit := get_possession_tag_limit(tag)
	if limit <= 0:
		return -1
	return maxi(0, limit - get_possession_tag_total_count(tag))


## 個別最大所持数とタグ共有最大所持数の両方を考慮した追加可能数
func get_item_addable_count(item_id: String) -> int:
	var indiv_room := maxi(0, get_max_item_count(item_id) - get_item_count(item_id))
	var tag := get_item_possession_tag(item_id)
	var tag_room := get_possession_tag_remaining_capacity(tag)
	if tag_room >= 0:
		return mini(indiv_room, tag_room)
	return indiv_room


## 個別最大所持数とタグ共有最大所持数、および錬成装備所持上限を考慮した追加可能数
func get_equipment_addable_count(equip_id: String) -> int:
	var eq := get_equipment_data(equip_id)
	if eq != null and eq.is_forged_equipment:
		return maxi(0, get_forged_equipment_limit() - get_forged_equipment_count())
	var indiv_room := maxi(0, get_max_equipment_count(equip_id) - get_equipment_count(equip_id))
	var tag := get_equipment_possession_tag(equip_id)
	var tag_room := get_possession_tag_remaining_capacity(tag)
	if tag_room >= 0:
		return mini(indiv_room, tag_room)
	return indiv_room


func get_item_count(item_id: String) -> int:
	return maxi(0, int(inventory_items.get(item_id, 0)))


func add_item(item_id: String, delta: int) -> void:
	if item_id.is_empty():
		return
	var cur := get_item_count(item_id)
	var next := cur
	if delta > 0:
		var added := mini(delta, get_item_addable_count(item_id))
		next = cur + added
		if added > 0:
			register_item_encyclopedia("item", item_id)
	elif delta < 0:
		next = cur + delta
	if next <= 0:
		inventory_items.erase(item_id)
	else:
		inventory_items[item_id] = next


func get_equipment_count(equip_id: String) -> int:
	var eq := get_equipment_data(equip_id)
	if eq != null and eq.is_forged_equipment:
		var cnt := 0
		for inst_raw in forged_instances.values():
			var inst := inst_raw as ForgedEquipmentInstance
			if inst != null and inst.base_equipment_id == equip_id:
				cnt += 1
		return cnt
	return maxi(0, int(inventory_equipments.get(equip_id, 0)))


func add_equipment(equip_id: String, delta: int) -> void:
	if equip_id.is_empty():
		return
	var eq := get_equipment_data(equip_id)
	if eq != null and eq.is_forged_equipment:
		if delta > 0:
			for _i in range(delta):
				var res := grant_forged_equipment(equip_id, 0, 0)
				if not bool(res.get("ok", false)):
					break
		elif delta < 0:
			var need := -delta
			var to_remove: Array[String] = []
			for fid in forged_instances.keys():
				if to_remove.size() >= need:
					break
				var inst := forged_instances[fid] as ForgedEquipmentInstance
				if inst != null and inst.base_equipment_id == equip_id and not is_forged_instance_equipped(str(fid)):
					to_remove.append(str(fid))
			for fid in to_remove:
				forged_instances.erase(fid)
		return
	var cur := get_equipment_count(equip_id)
	var next := cur
	if delta > 0:
		var added := mini(delta, get_equipment_addable_count(equip_id))
		next = cur + added
		if added > 0:
			register_item_encyclopedia("equipment", equip_id)
	elif delta < 0:
		next = cur + delta
	if next <= 0:
		inventory_equipments.erase(equip_id)
	else:
		inventory_equipments[equip_id] = next


func add_gold(delta: int) -> int:
	gold = clampi(gold + delta, 0, get_max_gold())
	return gold


func find_party_member(actor_id: String = "") -> BattlerState:
	if party.is_empty():
		return null
	var trimmed := actor_id.strip_edges()
	if trimmed.is_empty():
		return party[0]
	if trimmed.begins_with("#"):
		var idx := int(trimmed.substr(1))
		if idx >= 0 and idx < party.size():
			return party[idx]
	for m: BattlerState in party:
		if m == null:
			continue
		var src: BattlerData = m.get_source_data()
		if src != null and src.battler_id == trimmed:
			return m
		if m.get_display_name() == trimmed:
			return m
	return null


func get_member_stat_value(member: BattlerState, stat_key: String) -> float:
	if member == null:
		return 0.0
	member.set_condition_context(condition_db, tag_condition_db, 1)
	match stat_key:
		"level":
			return float(member.get_level())
		"experience":
			return float(member.get_experience())
		"current_hp":
			return float(member.get_current_hp())
		"current_mp":
			return float(member.get_current_mp())
		"current_tp":
			return float(member.get_current_tp())
		"max_hp":
			return float(member.get_max_hp())
		"max_mp":
			return float(member.get_max_mp())
		"max_tp":
			return float(member.get_max_tp())
		"attack":
			return float(member.get_effective_attack())
		"defense":
			return float(member.get_effective_defense())
		"magic_attack":
			return float(member.get_effective_magic_attack())
		"magic_defense":
			return float(member.get_effective_magic_defense())
		"agility":
			return float(member.get_effective_agility())
		"custom_1":
			return float(member.get_effective_custom_stat_1())
		"custom_2":
			return float(member.get_effective_custom_stat_2())
		"custom_3":
			return float(member.get_effective_custom_stat_3())
		"custom_4":
			return float(member.get_effective_custom_stat_4())
		"custom_5":
			return float(member.get_effective_custom_stat_5())
	return 0.0


func get_default_item_price(item_id: String) -> int:
	return get_default_item_price_for_currency(item_id, "gold")


func get_default_item_price_for_currency(item_id: String, currency_type: String) -> int:
	var item := get_item_data(item_id)
	if item == null:
		return 0
	return maxi(0, int(item.get_price_for_currency(currency_type)))


func get_default_equipment_price(equip_id: String) -> int:
	return get_default_equipment_price_for_currency(equip_id, "gold")


func get_default_equipment_price_for_currency(equip_id: String, currency_type: String) -> int:
	var eq := get_equipment_data(equip_id)
	if eq == null:
		return 0
	return maxi(0, int(eq.get_price_for_currency(currency_type)))


func get_effective_item_sell_price(item_id: String) -> int:
	return get_effective_item_sell_price_for_currency(item_id, "gold")


func get_effective_item_sell_price_for_currency(item_id: String, currency_type: String) -> int:
	var item := get_item_data(item_id)
	if item == null:
		return 0
	var sp := int(item.get_sell_price_for_currency(currency_type))
	if sp >= 0:
		return sp
	return get_sell_price(maxi(0, int(item.get_price_for_currency(currency_type))))


func get_effective_equipment_sell_price(equip_id: String) -> int:
	return get_effective_equipment_sell_price_for_currency(equip_id, "gold")


func get_effective_equipment_sell_price_for_currency(equip_id: String, currency_type: String) -> int:
	var eq := get_equipment_data(equip_id)
	if eq == null:
		return 0
	var c := currency_type.strip_edges().to_lower()
	if eq.is_forged_equipment and (c.is_empty() or c == "gold"):
		return eq.calculate_forged_sell_price(0)
	var sp := int(eq.get_sell_price_for_currency(currency_type))
	if sp >= 0:
		return sp
	return get_sell_price(maxi(0, int(eq.get_price_for_currency(currency_type))))


static func get_sell_price(base_price: int) -> int:
	if base_price <= 0:
		return 0
	return maxi(1, int(base_price / 2))


## ショップ通貨設定（"gold" | "var_1".."var_3" | "item_1".."item_3"）を解決して返す共通関数。
func resolve_shop_currency_info(currency_type: String = "gold") -> Dictionary:
	var c := currency_type.strip_edges().to_lower()
	if c.begins_with("var_"):
		var idx := int(c.substr(4)) - 1
		var entry: ShopCurrencyEntry = system_db.get_variable_currency(idx) if system_db != null else null
		var var_key := entry.target_id.strip_edges() if entry != null else ""
		var unit := entry.unit.strip_edges() if entry != null else ""
		if unit.is_empty():
			unit = "pt"
		var label := "変数通貨%d" % (idx + 1)
		if int_var_name_db != null and not var_key.is_empty():
			var vname := str(int_var_name_db.get_display_name_by_id(var_key)).strip_edges()
			if not vname.is_empty() and vname != var_key:
				label = vname
			else:
				label = "変数[%s]" % var_key
		elif not var_key.is_empty():
			label = "変数[%s]" % var_key
		return {
			"type": c,
			"kind": "int_var",
			"index": idx,
			"target_id": var_key,
			"unit": unit,
			"label": label,
			"valid": (not var_key.is_empty()),
		}
	if c.begins_with("item_"):
		var idx := int(c.substr(5)) - 1
		var entry: ShopCurrencyEntry = system_db.get_item_currency(idx) if system_db != null else null
		var item_id := entry.target_id.strip_edges() if entry != null else ""
		var unit := entry.unit.strip_edges() if entry != null else ""
		if unit.is_empty():
			unit = "個"
		var item_data := get_item_data(item_id) if not item_id.is_empty() else null
		var label := ("アイテム通貨%d" % (idx + 1)) if item_data == null else item_data.display_name
		return {
			"type": c,
			"kind": "item",
			"index": idx,
			"target_id": item_id,
			"unit": unit,
			"label": label,
			"valid": (item_data != null),
		}
	return {
		"type": "gold",
		"kind": "gold",
		"index": -1,
		"target_id": "",
		"unit": get_currency_unit(),
		"label": "所持金",
		"valid": true,
	}


func get_shop_currency_balance(currency_type: String = "gold") -> int:
	var info := resolve_shop_currency_info(currency_type)
	match str(info["kind"]):
		"int_var":
			if not bool(info["valid"]):
				return 0
			return get_int_var(str(info["target_id"]))
		"item":
			if not bool(info["valid"]):
				return 0
			return get_item_count(str(info["target_id"]))
		_:
			return gold


func get_shop_currency_max_balance(currency_type: String = "gold") -> int:
	var info := resolve_shop_currency_info(currency_type)
	match str(info["kind"]):
		"int_var":
			return INT_VAR_MAX
		"item":
			if not bool(info["valid"]):
				return 0
			return get_max_item_count(str(info["target_id"]))
		_:
			return get_max_gold()


func _adjust_shop_currency_balance(currency_type: String, delta: int) -> void:
	var info := resolve_shop_currency_info(currency_type)
	match str(info["kind"]):
		"int_var":
			if bool(info["valid"]):
				var key := str(info["target_id"])
				set_int_var(key, clamp_int_var(get_int_var(key) + delta))
		"item":
			if bool(info["valid"]):
				add_item(str(info["target_id"]), delta)
		_:
			add_gold(delta)


func buy_goods(kind: String, goods_id: String, unit_price: int, quantity: int) -> Dictionary:
	return buy_goods_with_currency(kind, goods_id, unit_price, quantity, "gold")


func buy_goods_with_currency(kind: String, goods_id: String, unit_price: int, quantity: int, currency_type: String = "gold") -> Dictionary:
	if quantity <= 0:
		return { "ok": false, "message": "購入個数は1以上を指定してください。" }
	var cur_info := resolve_shop_currency_info(currency_type)
	if not bool(cur_info["valid"]):
		return { "ok": false, "message": "ショップの使用通貨（%s）がシステムDBで設定されていません。" % str(cur_info["label"]) }
	var price := maxi(0, unit_price)
	var total := price * quantity
	var unit := str(cur_info["unit"])
	var balance := get_shop_currency_balance(currency_type)
	if balance < total:
		return { "ok": false, "message": "%sが不足しています（必要: %d %s / 所持: %d %s）。" % [str(cur_info["label"]), total, unit, balance, unit] }

	var dname := goods_id
	if kind == "equipment":
		var eq := get_equipment_data(goods_id)
		if eq == null:
			return { "ok": false, "message": "対象装備がデータベースに見つかりません。" }
		dname = eq.display_name
		if eq.is_forged_equipment:
			var f_rem := get_forged_equipment_limit() - get_forged_equipment_count()
			if quantity > f_rem:
				return { "ok": false, "message": "錬成装備の所持上限（%d個）に達しているため購入できません（残り %d 個まで）。" % [get_forged_equipment_limit(), maxi(0, f_rem)] }
		else:
			var max_cnt := get_max_equipment_count(goods_id)
			var owned := get_equipment_count(goods_id)
			if owned + quantity > max_cnt:
				return { "ok": false, "message": "「%s」は最大所持数（%d）を超えて購入できません。" % [dname, max_cnt] }
			var eq_tag := get_equipment_possession_tag(goods_id)
			var eq_tag_limit := get_possession_tag_limit(eq_tag)
			if eq_tag_limit > 0:
				var eq_tag_rem := get_possession_tag_remaining_capacity(eq_tag)
				if quantity > eq_tag_rem:
					return { "ok": false, "message": "「%s」はタグ「%s」の共有最大所持数（%d）を超えて購入できません（残り %d 個まで）。" % [dname, eq_tag, eq_tag_limit, eq_tag_rem] }
		_adjust_shop_currency_balance(currency_type, -total)
		add_equipment(goods_id, quantity)
	else:
		var item := get_item_data(goods_id)
		if item == null:
			return { "ok": false, "message": "対象アイテムがデータベースに見つかりません。" }
		dname = item.display_name
		var max_cnt := get_max_item_count(goods_id)
		var owned := get_item_count(goods_id)
		if owned + quantity > max_cnt:
			return { "ok": false, "message": "「%s」は最大所持数（%d）を超えて購入できません。" % [dname, max_cnt] }
		var it_tag := get_item_possession_tag(goods_id)
		var it_tag_limit := get_possession_tag_limit(it_tag)
		if it_tag_limit > 0:
			var it_tag_rem := get_possession_tag_remaining_capacity(it_tag)
			if quantity > it_tag_rem:
				return { "ok": false, "message": "「%s」はタグ「%s」の共有最大所持数（%d）を超えて購入できません（残り %d 個まで）。" % [dname, it_tag, it_tag_limit, it_tag_rem] }
		_adjust_shop_currency_balance(currency_type, -total)
		add_item(goods_id, quantity)

	var after_bal := get_shop_currency_balance(currency_type)
	return {
		"ok": true,
		"message": "「%s」を %d 個購入しました（-%d %s / 残高 %d %s）。" % [dname, quantity, total, unit, after_bal, unit],
	}


func sell_goods(kind: String, goods_id: String, unit_price: int, quantity: int) -> Dictionary:
	return sell_goods_with_currency(kind, goods_id, unit_price, quantity, "gold")


func sell_goods_with_currency(kind: String, goods_id: String, unit_price: int, quantity: int, currency_type: String = "gold") -> Dictionary:
	if quantity <= 0:
		return { "ok": false, "message": "売却個数は1以上を指定してください。" }
	var cur_info := resolve_shop_currency_info(currency_type)
	if not bool(cur_info["valid"]):
		return { "ok": false, "message": "ショップの使用通貨（%s）がシステムDBで設定されていません。" % str(cur_info["label"]) }
	var owned := get_equipment_count(goods_id) if kind == "equipment" else get_item_count(goods_id)
	if owned < quantity:
		return { "ok": false, "message": "所持数が不足しています（所持: %d）。" % owned }

	var total := maxi(0, unit_price) * quantity
	if str(cur_info["kind"]) == "item" and total > 0:
		var cur_item_id := str(cur_info["target_id"])
		var cur_addable := get_item_addable_count(cur_item_id)
		if kind == "item" and goods_id == cur_item_id:
			cur_addable += quantity
		if total > cur_addable:
			return { "ok": false, "message": "%sの所持上限を超えるため売却できません（残り %d %s まで受取可能）。" % [str(cur_info["label"]), maxi(0, cur_addable), str(cur_info["unit"])] }

	var dname := goods_id
	if kind == "equipment":
		var eq := get_equipment_data(goods_id)
		if eq != null:
			dname = eq.display_name
		add_equipment(goods_id, -quantity)
	else:
		var item := get_item_data(goods_id)
		if item != null:
			dname = item.display_name
		add_item(goods_id, -quantity)

	_adjust_shop_currency_balance(currency_type, total)
	var unit := str(cur_info["unit"])
	var after_bal := get_shop_currency_balance(currency_type)
	return {
		"ok": true,
		"message": "「%s」を %d 個売却しました（+%d %s / 残高 %d %s）。" % [dname, quantity, total, unit, after_bal, unit],
	}


# ============================================================================
# 銀行・アイテム倉庫システム API
# ============================================================================

func get_bank_gold() -> int:
	return clampi(bank_gold, 0, get_bank_max_gold())


func get_bank_max_gold() -> int:
	return BANK_GOLD_MAX


func deposit_bank_gold(amount: int) -> Dictionary:
	var unit := get_currency_unit()
	if amount <= 0:
		return { "ok": false, "message": "預ける金額は 1 %s 以上を指定してください。" % unit }
	if gold < amount:
		return { "ok": false, "message": "所持金が不足しています（所持: %d %s）。" % [gold, unit] }
	var bank_max := get_bank_max_gold()
	var bank_room := maxi(0, bank_max - bank_gold)
	if bank_room <= 0:
		return { "ok": false, "message": "銀行の預金上限（%d %s）に達しているため預けられません。" % [bank_max, unit] }
	if amount > bank_room:
		return { "ok": false, "message": "銀行の預金上限（%d %s）を超えるため預けられません（残り %d %s まで）。" % [bank_max, unit, bank_room, unit] }
	gold -= amount
	bank_gold += amount
	return {
		"ok": true,
		"amount": amount,
		"gold": gold,
		"bank_gold": bank_gold,
		"message": "%d %s を預けました（所持金: %d %s / 預金額: %d %s）。" % [amount, unit, gold, unit, bank_gold, unit],
	}


func withdraw_bank_gold(amount: int) -> Dictionary:
	var unit := get_currency_unit()
	if amount <= 0:
		return { "ok": false, "message": "引き出す金額は 1 %s 以上を指定してください。" % unit }
	if bank_gold < amount:
		return { "ok": false, "message": "預金額が不足しています（預金額: %d %s）。" % [bank_gold, unit] }
	var max_g := get_max_gold()
	var gold_room := maxi(0, max_g - gold)
	if gold_room <= 0:
		return { "ok": false, "message": "所持金が上限（%d %s）に達しているため引き出せません。" % [max_g, unit] }
	if amount > gold_room:
		return { "ok": false, "message": "所持金の上限（%d %s）を超えるため引き出せません（残り %d %s まで）。" % [max_g, unit, gold_room, unit] }
	bank_gold -= amount
	gold += amount
	return {
		"ok": true,
		"amount": amount,
		"gold": gold,
		"bank_gold": bank_gold,
		"message": "%d %s を引き出しました（所持金: %d %s / 預金額: %d %s）。" % [amount, unit, gold, unit, bank_gold, unit],
	}


func get_storage_max_stack() -> int:
	return STORAGE_MAX_STACK


func get_storage_item_count(item_id: String) -> int:
	return maxi(0, int(storage_items.get(item_id.strip_edges(), 0)))


func get_storage_equipment_count(equip_id: String) -> int:
	return maxi(0, int(storage_equipments.get(equip_id.strip_edges(), 0)))


func get_storage_forged_instances() -> Array[ForgedEquipmentInstance]:
	var out: Array[ForgedEquipmentInstance] = []
	for raw in storage_forged_instances.values():
		if raw is ForgedEquipmentInstance:
			out.append(raw as ForgedEquipmentInstance)
	out.sort_custom(func(a: ForgedEquipmentInstance, b: ForgedEquipmentInstance) -> bool:
		return a.instance_id < b.instance_id
	)
	return out


func get_storage_total_entry_count() -> int:
	var total := 0
	for cnt in storage_items.values():
		total += maxi(0, int(cnt))
	for cnt in storage_equipments.values():
		total += maxi(0, int(cnt))
	total += storage_forged_instances.size()
	return total


func serialize_storage_forged_instances_for_save() -> Array:
	var out: Array = []
	for fid in storage_forged_instances.keys():
		var inst := storage_forged_instances[fid] as ForgedEquipmentInstance
		if inst != null:
			out.append(inst.to_save_dict())
	return out


func restore_storage_forged_instances_from_save(raw_list: Variant) -> void:
	storage_forged_instances.clear()
	if raw_list is Array:
		for row in raw_list:
			if typeof(row) != TYPE_DICTIONARY:
				continue
			var inst := ForgedEquipmentInstance.from_save_dict(row as Dictionary)
			if inst != null and not inst.instance_id.is_empty():
				storage_forged_instances[inst.instance_id] = inst
				if inst.instance_id.begins_with("fg_"):
					var n := int(inst.instance_id.substr(3))
					if n >= _next_forged_instance_seq:
						_next_forged_instance_seq = n + 1


func deposit_to_item_storage(kind: String, target_id: String, quantity: int = 1) -> Dictionary:
	var clean_id := target_id.strip_edges()
	if clean_id.is_empty():
		return { "ok": false, "message": "対象が指定されていません。" }

	if kind == "forged_equipment":
		if not forged_instances.has(clean_id):
			return { "ok": false, "message": "指定された錬成装備を所持していません。" }
		if is_forged_instance_equipped(clean_id):
			return { "ok": false, "message": "装備中の錬成装備は倉庫に預けられません。" }
		var inst := forged_instances[clean_id] as ForgedEquipmentInstance
		if inst == null:
			return { "ok": false, "message": "指定された錬成装備データが無効です。" }
		var base_eq := get_equipment_data(inst.base_equipment_id)
		var dname := ("%s Lv.%d" % [base_eq.display_name, inst.equip_level]) if base_eq != null else ("%s Lv.%d" % [inst.base_equipment_id, inst.equip_level])
		forged_instances.erase(clean_id)
		storage_forged_instances[clean_id] = inst
		return {
			"ok": true,
			"kind": "forged_equipment",
			"id": clean_id,
			"quantity": 1,
			"message": "錬成装備「%s」を倉庫に預けました。" % dname,
		}

	if quantity <= 0:
		return { "ok": false, "message": "預ける個数は1以上を指定してください。" }

	var max_stack := get_storage_max_stack()
	if kind == "equipment":
		var eq := get_equipment_data(clean_id)
		if eq != null and eq.is_forged_equipment:
			return { "ok": false, "message": "錬成装備は個体（forged_equipment）として預けてください。" }
		var owned := get_equipment_count(clean_id)
		if owned < quantity:
			return { "ok": false, "message": "手持ち個数が不足しています（手持ち: %d）。" % owned }
		var stored := get_storage_equipment_count(clean_id)
		var eq_room := maxi(0, max_stack - stored)
		if quantity > eq_room:
			return { "ok": false, "message": "倉庫の保管上限（%d個）を超えて預けられません。" % max_stack }
		var dname := eq.display_name if eq != null else clean_id
		add_equipment(clean_id, -quantity)
		storage_equipments[clean_id] = stored + quantity
		return {
			"ok": true,
			"kind": "equipment",
			"id": clean_id,
			"quantity": quantity,
			"message": "「%s」を %d 個倉庫に預けました（倉庫内: %d）。" % [dname, quantity, stored + quantity],
		}

	# kind == "item"
	var owned_item := get_item_count(clean_id)
	if owned_item < quantity:
		return { "ok": false, "message": "手持ち個数が不足しています（手持ち: %d）。" % owned_item }
	var stored_item := get_storage_item_count(clean_id)
	var item_room := maxi(0, max_stack - stored_item)
	if quantity > item_room:
		return { "ok": false, "message": "倉庫の保管上限（%d個）を超えて預けられません。" % max_stack }
	var item_data := get_item_data(clean_id)
	var item_name := item_data.display_name if item_data != null else clean_id
	add_item(clean_id, -quantity)
	storage_items[clean_id] = stored_item + quantity
	return {
		"ok": true,
		"kind": "item",
		"id": clean_id,
		"quantity": quantity,
		"message": "「%s」を %d 個倉庫に預けました（倉庫内: %d）。" % [item_name, quantity, stored_item + quantity],
	}


func withdraw_from_item_storage(kind: String, target_id: String, quantity: int = 1) -> Dictionary:
	var clean_id := target_id.strip_edges()
	if clean_id.is_empty():
		return { "ok": false, "message": "対象が指定されていません。" }

	if kind == "forged_equipment":
		if not storage_forged_instances.has(clean_id):
			return { "ok": false, "message": "指定された錬成装備は倉庫にありません。" }
		var lim := get_forged_equipment_limit()
		if get_forged_equipment_count() >= lim:
			return { "ok": false, "message": "錬成装備の手持ち上限（%d個）に達しているため引き出せません。" % lim }
		var inst := storage_forged_instances[clean_id] as ForgedEquipmentInstance
		if inst == null:
			return { "ok": false, "message": "指定された錬成装備データが無効です。" }
		storage_forged_instances.erase(clean_id)
		if forged_instances.has(inst.instance_id):
			inst.instance_id = _generate_forged_instance_id()
		forged_instances[inst.instance_id] = inst
		var base_eq := get_equipment_data(inst.base_equipment_id)
		var dname := ("%s Lv.%d" % [base_eq.display_name, inst.equip_level]) if base_eq != null else ("%s Lv.%d" % [inst.base_equipment_id, inst.equip_level])
		return {
			"ok": true,
			"kind": "forged_equipment",
			"id": inst.instance_id,
			"quantity": 1,
			"message": "錬成装備「%s」を倉庫から引き出しました。" % dname,
		}

	if quantity <= 0:
		return { "ok": false, "message": "引き出す個数は1以上を指定してください。" }

	if kind == "equipment":
		var stored := get_storage_equipment_count(clean_id)
		if stored < quantity:
			return { "ok": false, "message": "倉庫の個数が不足しています（倉庫内: %d）。" % stored }
		var eq := get_equipment_data(clean_id)
		if eq != null and eq.is_forged_equipment:
			return { "ok": false, "message": "錬成装備は個体（forged_equipment）として引き出してください。" }
		var dname := eq.display_name if eq != null else clean_id
		var addable := get_equipment_addable_count(clean_id)
		if quantity > addable:
			var eq_tag := get_equipment_possession_tag(clean_id)
			var eq_tag_limit := get_possession_tag_limit(eq_tag)
			if eq_tag_limit > 0 and get_possession_tag_remaining_capacity(eq_tag) < quantity:
				return { "ok": false, "message": "「%s」はタグ「%s」の共有最大所持数（%d）を超えて引き出せません（残り %d 個まで）。" % [dname, eq_tag, eq_tag_limit, maxi(0, addable)] }
			return { "ok": false, "message": "「%s」は最大所持数（%d）を超えて引き出せません（残り %d 個まで）。" % [dname, get_max_equipment_count(clean_id), maxi(0, addable)] }
		var next_stored := stored - quantity
		if next_stored <= 0:
			storage_equipments.erase(clean_id)
		else:
			storage_equipments[clean_id] = next_stored
		add_equipment(clean_id, quantity)
		return {
			"ok": true,
			"kind": "equipment",
			"id": clean_id,
			"quantity": quantity,
			"message": "「%s」を %d 個倉庫から引き出しました（手持ち: %d）。" % [dname, quantity, get_equipment_count(clean_id)],
		}

	# kind == "item"
	var stored_item := get_storage_item_count(clean_id)
	if stored_item < quantity:
		return { "ok": false, "message": "倉庫の個数が不足しています（倉庫内: %d）。" % stored_item }
	var item_data := get_item_data(clean_id)
	var item_name := item_data.display_name if item_data != null else clean_id
	var item_addable := get_item_addable_count(clean_id)
	if quantity > item_addable:
		var it_tag := get_item_possession_tag(clean_id)
		var it_tag_limit := get_possession_tag_limit(it_tag)
		if it_tag_limit > 0 and get_possession_tag_remaining_capacity(it_tag) < quantity:
			return { "ok": false, "message": "「%s」はタグ「%s」の共有最大所持数（%d）を超えて引き出せません（残り %d 個まで）。" % [item_name, it_tag, it_tag_limit, maxi(0, item_addable)] }
		return { "ok": false, "message": "「%s」は最大所持数（%d）を超えて引き出せません（残り %d 個まで）。" % [item_name, get_max_item_count(clean_id), maxi(0, item_addable)] }
	var next_stored_item := stored_item - quantity
	if next_stored_item <= 0:
		storage_items.erase(clean_id)
	else:
		storage_items[clean_id] = next_stored_item
	add_item(clean_id, quantity)
	return {
		"ok": true,
		"kind": "item",
		"id": clean_id,
		"quantity": quantity,
		"message": "「%s」を %d 個倉庫から引き出しました（手持ち: %d）。" % [item_name, quantity, get_item_count(clean_id)],
	}


# ============================================================================
# 錬成装備システム API
# ============================================================================

func get_forged_equipment_limit() -> int:
	if system_db == null:
		return 100
	return clampi(int(system_db.forged_equipment_limit), 100, 500)


func get_forged_equipment_count() -> int:
	return forged_instances.size()


func serialize_forged_instances_for_save() -> Array:
	var out: Array = []
	for fid in forged_instances.keys():
		var inst := forged_instances[fid] as ForgedEquipmentInstance
		if inst != null:
			out.append(inst.to_save_dict())
	return out


func restore_forged_instances_from_save(raw_list: Variant, saved_seq: int = 1) -> void:
	forged_instances.clear()
	_next_forged_instance_seq = maxi(1, saved_seq)
	if raw_list is Array:
		for row in raw_list:
			if typeof(row) != TYPE_DICTIONARY:
				continue
			var inst := ForgedEquipmentInstance.from_save_dict(row as Dictionary)
			if inst != null and not inst.instance_id.is_empty():
				forged_instances[inst.instance_id] = inst
				if inst.instance_id.begins_with("fg_"):
					var n := int(inst.instance_id.substr(3))
					if n >= _next_forged_instance_seq:
						_next_forged_instance_seq = n + 1


func _generate_forged_instance_id() -> String:
	var fid := "fg_%d" % _next_forged_instance_seq
	_next_forged_instance_seq += 1
	while forged_instances.has(fid) or storage_forged_instances.has(fid):
		fid = "fg_%d" % _next_forged_instance_seq
		_next_forged_instance_seq += 1
	return fid


func is_forged_instance_equipped(instance_id: String) -> bool:
	var fid := instance_id.strip_edges()
	if fid.is_empty():
		return false
	for m: BattlerState in party:
		if m == null:
			continue
		var eq_dict: Dictionary = m.get_equipped_items()
		for eq_raw in eq_dict.values():
			var eq := eq_raw as EquipmentData
			if eq != null and eq.get_forged_instance_id() == fid:
				return true
	for rm_raw in reserve_actors.values():
		var rm := rm_raw as BattlerState
		if rm == null:
			continue
		var eq_dict: Dictionary = rm.get_equipped_items()
		for eq_raw in eq_dict.values():
			var eq := eq_raw as EquipmentData
			if eq != null and eq.get_forged_instance_id() == fid:
				return true
	return false


func get_forged_instance(instance_id: String) -> ForgedEquipmentInstance:
	var raw = forged_instances.get(instance_id.strip_edges(), null)
	return raw as ForgedEquipmentInstance


func get_all_forged_instances() -> Array[ForgedEquipmentInstance]:
	var out: Array[ForgedEquipmentInstance] = []
	for raw in forged_instances.values():
		if raw is ForgedEquipmentInstance:
			out.append(raw as ForgedEquipmentInstance)
	out.sort_custom(func(a: ForgedEquipmentInstance, b: ForgedEquipmentInstance) -> bool:
		return a.instance_id < b.instance_id
	)
	return out


func get_unequipped_forged_instances() -> Array[ForgedEquipmentInstance]:
	var out: Array[ForgedEquipmentInstance] = []
	for inst: ForgedEquipmentInstance in get_all_forged_instances():
		if not is_forged_instance_equipped(inst.instance_id):
			out.append(inst)
	return out


func get_forged_instance_sell_price(instance_id: String) -> int:
	var inst := get_forged_instance(instance_id)
	if inst == null:
		return 1
	var base_eq := get_equipment_data(inst.base_equipment_id)
	if base_eq == null:
		return 1
	return base_eq.calculate_forged_sell_price(inst.equip_level)


func get_forged_instance_price(instance_id: String) -> int:
	var inst := get_forged_instance(instance_id)
	if inst == null:
		return 0
	var base_eq := get_equipment_data(inst.base_equipment_id)
	if base_eq == null:
		return 0
	return base_eq.calculate_forged_price(inst.equip_level)


func sell_forged_instance(instance_id: String) -> Dictionary:
	var inst := get_forged_instance(instance_id)
	if inst == null:
		return { "ok": false, "message": "対象の錬成装備が見つかりません。" }
	if is_forged_instance_equipped(inst.instance_id):
		return { "ok": false, "message": "装備中の錬成装備は売却できません。" }
	var price := get_forged_instance_sell_price(inst.instance_id)
	var dname := get_forged_instance_display_name(inst)
	forged_instances.erase(inst.instance_id)
	add_gold(price)
	var unit := get_currency_unit()
	return { "ok": true, "gold": price, "message": "「%s」を売却しました（+%d %s）。" % [dname, price, unit] }


func _pick_weighted_affix_candidate(slot: ForgedEquipmentAffixSlot) -> ForgedEquipmentAffixCandidate:
	if slot == null or slot.candidates.is_empty():
		return null
	var valid: Array[ForgedEquipmentAffixCandidate] = []
	var total_weight := 0
	for c_raw in slot.candidates:
		var c := c_raw as ForgedEquipmentAffixCandidate
		if c == null or c.source_id.strip_edges().is_empty():
			continue
		var w := maxi(1, int(c.priority))
		valid.append(c)
		total_weight += w
	if valid.is_empty() or total_weight <= 0:
		return null
	var roll := randi_range(1, total_weight)
	var acc := 0
	for c: ForgedEquipmentAffixCandidate in valid:
		acc += maxi(1, int(c.priority))
		if roll <= acc:
			var picked := ForgedEquipmentAffixCandidate.new()
			picked.source_kind = c.source_kind
			picked.source_id = c.source_id
			picked.priority = c.priority
			return picked
	return null


func roll_forged_affixes(base_eq: EquipmentData, affix_count: int) -> Array[ForgedEquipmentAffixCandidate]:
	var out: Array[ForgedEquipmentAffixCandidate] = []
	if base_eq == null or affix_count <= 0:
		return out
	var max_n := clampi(affix_count, 0, ForgedEquipmentInstance.MAX_AFFIX_SLOTS)
	var slots: Array = base_eq.forged_affix_slots
	var valid_slots: Array[ForgedEquipmentAffixSlot] = []
	for s_raw in slots:
		var s := s_raw as ForgedEquipmentAffixSlot
		if s != null and not s.candidates.is_empty():
			valid_slots.append(s)
	if valid_slots.is_empty():
		return out
	var limit := mini(max_n, valid_slots.size())
	for i in range(limit):
		var picked := _pick_weighted_affix_candidate(valid_slots[i])
		if picked != null:
			out.append(picked)
	return out


func grant_forged_equipment(equip_id: String, equip_level: int = 0, affix_count: int = 0) -> Dictionary:
	var base_eq := get_equipment_data(equip_id)
	if base_eq == null:
		return { "ok": false, "message": "対象の装備データが見つかりません。" }
	if not base_eq.is_forged_equipment:
		return { "ok": false, "message": "「%s」は錬成装備フラグがONになっていません。" % base_eq.display_name }
	var lim := get_forged_equipment_limit()
	if forged_instances.size() >= lim:
		return { "ok": false, "message": "錬成装備の所持上限（%d個）に達しているため入手できません。" % lim }
	var inst := ForgedEquipmentInstance.new()
	inst.instance_id = _generate_forged_instance_id()
	inst.base_equipment_id = base_eq.equipment_id
	inst.equip_level = clampi(equip_level, 0, 999)
	inst.affixes = roll_forged_affixes(base_eq, affix_count)
	forged_instances[inst.instance_id] = inst
	register_item_encyclopedia("equipment", base_eq.equipment_id)
	return {
		"ok": true,
		"instance": inst,
		"instance_id": inst.instance_id,
		"message": "「%s」を入手しました。" % get_forged_instance_display_name(inst),
	}


func get_forged_instance_display_name(inst: ForgedEquipmentInstance) -> String:
	if inst == null:
		return ""
	var base_eq := get_equipment_data(inst.base_equipment_id)
	var base_name := base_eq.display_name if base_eq != null else inst.base_equipment_id
	var affixes_txt := PackedStringArray()
	for a_raw in inst.affixes:
		var a := a_raw as ForgedEquipmentAffixCandidate
		if a == null or a.source_id.is_empty():
			continue
		if a.source_kind == ForgedEquipmentEffectDatabase.FORGED_AFFIX_SOURCE_EFFECT and forged_effect_db != null:
			var eff := forged_effect_db.get_effect_by_id(a.source_id)
			if eff != null and not eff.name_affix.strip_edges().is_empty():
				affixes_txt.push_back(eff.name_affix.strip_edges())
	var prefix := (" ".join(affixes_txt) + " ") if not affixes_txt.is_empty() else ""
	var lv_suffix := (" +%d" % inst.equip_level) if inst.equip_level >= 1 else ""
	return "%s%s%s" % [prefix, base_name, lv_suffix]


func get_forged_instance_detail_text(inst: ForgedEquipmentInstance) -> String:
	if inst == null:
		return ""
	var lines := PackedStringArray()
	var base_eq := get_equipment_data(inst.base_equipment_id)
	if base_eq != null:
		if not base_eq.description.strip_edges().is_empty():
			lines.push_back(base_eq.description.strip_edges())
		lines.push_back("EP: %d / 売値: %d %s" % [
			base_eq.calculate_forged_ep(inst.equip_level),
			base_eq.calculate_forged_sell_price(inst.equip_level),
			get_currency_unit()
		])
	for a_raw in inst.affixes:
		var a := a_raw as ForgedEquipmentAffixCandidate
		if a == null or a.source_id.is_empty():
			continue
		if a.source_kind == ForgedEquipmentEffectDatabase.FORGED_AFFIX_SOURCE_EFFECT and forged_effect_db != null:
			var eff := forged_effect_db.get_effect_by_id(a.source_id)
			if eff != null:
				var d := eff.detail_description.strip_edges()
				lines.push_back("・%s" % (d if not d.is_empty() else eff.display_name))
		elif a.source_kind == ForgedEquipmentEffectDatabase.FORGED_AFFIX_SOURCE_SKILL and skill_db != null:
			var sk := skill_db.get_skill_by_id(a.source_id)
			if sk != null:
				var kind_s := "パッシブ" if sk.action_type == BattleAction.ACTION_TYPE_PASSIVE else "スキル"
				lines.push_back("・[%s] %s" % [kind_s, sk.display_name])
	return "\n".join(lines)


func build_forged_equipment_data(inst: ForgedEquipmentInstance) -> EquipmentData:
	if inst == null:
		return null
	var base_eq := get_equipment_data(inst.base_equipment_id)
	if base_eq == null:
		return null
	var copy := base_eq.duplicate(false) as EquipmentData
	if copy == null:
		return null
	copy.set_forged_instance_id(inst.instance_id)
	copy.set_forged_level(inst.equip_level)
	copy.display_name = get_forged_instance_display_name(inst)
	copy.description = get_forged_instance_detail_text(inst)
	copy.required_ep = base_eq.calculate_forged_ep(inst.equip_level)
	copy.price = base_eq.calculate_forged_price(inst.equip_level)
	copy.sell_price = base_eq.calculate_forged_sell_price(inst.equip_level)

	var extras: Array[StatModifierProfile] = []
	var lv_prof := base_eq.build_forged_level_stat_profile(inst.equip_level)
	if lv_prof != null:
		extras.append(lv_prof)

	var granted := PackedStringArray()
	for sid: String in base_eq.granted_skill_ids:
		if not sid.is_empty() and not granted.has(sid):
			granted.push_back(sid)

	for a_raw in inst.affixes:
		var a := a_raw as ForgedEquipmentAffixCandidate
		if a == null or a.source_id.is_empty():
			continue
		if a.source_kind == ForgedEquipmentEffectDatabase.FORGED_AFFIX_SOURCE_EFFECT and forged_effect_db != null:
			var eff := forged_effect_db.get_effect_by_id(a.source_id)
			if eff != null:
				var eff_lv_prof := eff.build_level_stat_profile(inst.equip_level)
				if eff_lv_prof != null:
					extras.append(eff_lv_prof)
				if eff.stat_changes != null:
					extras.append(eff.stat_changes)
		elif a.source_kind == ForgedEquipmentEffectDatabase.FORGED_AFFIX_SOURCE_SKILL and skill_db != null:
			var sk := skill_db.get_skill_by_id(a.source_id)
			if sk != null and sk.action_type != SkillData.ACTION_TYPE_ITEM and sk.action_type <= SkillData.ACTION_TYPE_PASSIVE:
				# パッシブの stat_changes は granted_skill_ids 経由で BattlerState が1回のみ適用するため extra_stat_profiles へは二重登録しない
				if not granted.has(sk.skill_id):
					granted.push_back(sk.skill_id)

	copy.granted_skill_ids = granted
	copy.granted_mastery_ids = base_eq.granted_mastery_ids.duplicate()
	copy.set_extra_stat_profiles(extras)
	return copy


func equip_forged_instance(member_idx: int, slot_id: String, instance_id: String) -> Dictionary:
	if member_idx < 0 or member_idx >= party.size():
		return { "ok": false, "message": "キャラクターが不正です。" }
	var inst := get_forged_instance(instance_id)
	if inst == null:
		return { "ok": false, "message": "対象の錬成装備が見つかりません。" }
	if is_forged_instance_equipped(inst.instance_id):
		return { "ok": false, "message": "この錬成装備はすでに他のスロット／キャラが装備中です。" }
	var eq := build_forged_equipment_data(inst)
	if eq == null:
		return { "ok": false, "message": "錬成装備データの構築に失敗しました。" }
	var member := party[member_idx]
	if is_party_member_equip_locked(member_idx):
		return { "ok": false, "message": "%s は装備変更が禁止されています。" % member.get_display_name() }
	if member.is_slot_locked(slot_id):
		return { "ok": false, "message": "このスロットは装備固定のため変更できません。" }
	member.set_condition_context(condition_db, tag_condition_db, 1)
	if not member.is_equip_condition_met(eq):
		return { "ok": false, "message": "装備条件を満たしていません。" }
	if not member.can_equip(slot_id, eq):
		return { "ok": false, "message": "装備条件（スロット・同時装備禁止・EP上限）を満たしていません。" }
	var before_equipped: Dictionary = member.get_equipped_items().duplicate()
	if not member.equip_item(slot_id, eq):
		return { "ok": false, "message": "装備の変更に失敗しました。" }
	var after_equipped: Dictionary = member.get_equipped_items()
	for prev_slot in before_equipped.keys():
		var prev_eq: EquipmentData = before_equipped[prev_slot]
		if prev_eq == null:
			continue
		var after_eq: EquipmentData = after_equipped.get(prev_slot, null)
		if after_eq == null or after_eq.equipment_id != prev_eq.equipment_id or after_eq.get_forged_instance_id() != prev_eq.get_forged_instance_id():
			if prev_eq.get_forged_instance_id().is_empty():
				var pid := prev_eq.equipment_id
				inventory_equipments[pid] = int(inventory_equipments.get(pid, 0)) + 1
	var msan := member.sanitize_masteries()
	var removed_masteries: PackedStringArray = msan.get("removed_mastery_ids", PackedStringArray())
	var refunded_cp: int = int(msan.get("refunded_cp", 0))
	refresh_member_skills(member, false)
	var san := member.sanitize_skill_slots()
	var removed_ids: PackedStringArray = san.get("removed_skill_ids", PackedStringArray())
	var msg := "%s に「%s」を装備しました。" % [member.get_display_name(), eq.display_name]
	if not removed_masteries.is_empty():
		msg += "（未習得化により極意解除: %s / 返還CP:%d）" % [_format_removed_mastery_names(removed_masteries), refunded_cp]
	if not removed_ids.is_empty():
		msg += "（整合性調整で解除: %s）" % _format_removed_skill_names(member, removed_ids)
	return { "ok": true, "message": msg }


func calculate_recycle_result_level(lv1: int, lv2: int, lv3: int, rand_offset: int = 999) -> int:
	var min_lv := mini(lv1, mini(lv2, lv3))
	var max_lv := maxi(lv1, maxi(lv2, lv3))
	var avg_lv := int(floor(float(lv1 + lv2 + lv3) / 3.0))
	var offset := rand_offset if (rand_offset >= -1 and rand_offset <= 1) else randi_range(-1, 1)
	return clampi(clampi(avg_lv + offset, min_lv, max_lv), 0, 999)


func recycle_forged_instances(instance_ids: Array) -> Dictionary:
	if instance_ids.size() != 3:
		return { "ok": false, "message": "リサイクルする錬成装備を3つ選択してください。" }
	var unique_ids: Array[String] = []
	var mats: Array[ForgedEquipmentInstance] = []
	for raw_id in instance_ids:
		var fid := str(raw_id).strip_edges()
		if fid.is_empty() or unique_ids.has(fid):
			return { "ok": false, "message": "同じ錬成装備を重複して選択できません。" }
		var inst := get_forged_instance(fid)
		if inst == null:
			return { "ok": false, "message": "選択された錬成装備が見つかりません。" }
		if is_forged_instance_equipped(fid):
			return { "ok": false, "message": "装備中の錬成装備はリサイクル素材に使用できません。" }
		unique_ids.append(fid)
		mats.append(inst)

	# 素材3個消費後に1個生成されるため (現在数 - 3 + 1 <= 上限) で判定
	var lim := get_forged_equipment_limit()
	if forged_instances.size() - 3 + 1 > lim:
		return { "ok": false, "message": "錬成装備の所持上限（%d個）を超えるため実行できません。" % lim }

	var base_pick: ForgedEquipmentInstance = mats[randi_range(0, 2)]
	var new_base_id := base_pick.base_equipment_id
	var new_lv := calculate_recycle_result_level(mats[0].equip_level, mats[1].equip_level, mats[2].equip_level)
	var avg_affix_cnt := int(floor(float(mats[0].affixes.size() + mats[1].affixes.size() + mats[2].affixes.size()) / 3.0))
	var base_eq := get_equipment_data(new_base_id)
	if base_eq != null and avg_affix_cnt == 0 and not base_eq.forged_affix_slots.is_empty():
		avg_affix_cnt = 1

	# 素材を先に消費してから生成
	for fid in unique_ids:
		forged_instances.erase(fid)

	var gen := grant_forged_equipment(new_base_id, new_lv, avg_affix_cnt)
	if not bool(gen.get("ok", false)):
		return gen
	return {
		"ok": true,
		"instance": gen.get("instance", null),
		"instance_id": str(gen.get("instance_id", "")),
		"message": "リサイクル成功！「%s」を生成しました。" % get_forged_instance_display_name(gen["instance"] as ForgedEquipmentInstance),
	}


func reforge_forged_instance(instance_id: String) -> Dictionary:
	var inst := get_forged_instance(instance_id)
	if inst == null:
		return { "ok": false, "message": "対象の錬成装備が見つかりません。" }
	if is_forged_instance_equipped(inst.instance_id):
		return { "ok": false, "message": "装備中の錬成装備は再錬成できません。先に外してください。" }
	var base_eq := get_equipment_data(inst.base_equipment_id)
	if base_eq == null:
		return { "ok": false, "message": "元装備データが見つかりません。" }
	var req_item_id := base_eq.reforge_item_id.strip_edges()
	var req_count := base_eq.calculate_reforge_item_count(inst.equip_level)
	if not req_item_id.is_empty() and req_count > 0:
		var have := get_item_count(req_item_id)
		if have < req_count:
			var item_data := get_item_data(req_item_id)
			var iname := item_data.display_name if item_data != null else req_item_id
			return { "ok": false, "message": "必要アイテム「%s」が不足しています（必要: %d / 所持: %d）。" % [iname, req_count, have] }
		add_item(req_item_id, -req_count)
	var target_affix_cnt := inst.affixes.size()
	if target_affix_cnt <= 0:
		target_affix_cnt = mini(base_eq.forged_affix_slots.size(), ForgedEquipmentInstance.MAX_AFFIX_SLOTS)
	inst.affixes = roll_forged_affixes(base_eq, target_affix_cnt)
	return {
		"ok": true,
		"instance": inst,
		"message": "再錬成完了！「%s」に更新しました。" % get_forged_instance_display_name(inst),
	}


func salvage_forged_instance(instance_id: String) -> Dictionary:
	var inst := get_forged_instance(instance_id)
	if inst == null:
		return { "ok": false, "message": "対象の錬成装備が見つかりません。" }
	if is_forged_instance_equipped(inst.instance_id):
		return { "ok": false, "message": "装備中の錬成装備は分解できません。先に外してください。" }
	var base_eq := get_equipment_data(inst.base_equipment_id)
	if base_eq == null:
		return { "ok": false, "message": "元装備データが見つかりません。" }
	var dname := get_forged_instance_display_name(inst)
	var item_id := base_eq.salvage_item_id.strip_edges()
	var gain_count := base_eq.calculate_salvage_item_count(inst.equip_level)
	forged_instances.erase(inst.instance_id)
	var gain_msg := ""
	if not item_id.is_empty() and gain_count > 0:
		add_item(item_id, gain_count)
		var item_data := get_item_data(item_id)
		var iname := item_data.display_name if item_data != null else item_id
		gain_msg = "「%s」を %d 個入手しました。" % [iname, gain_count]
	return {
		"ok": true,
		"item_id": item_id,
		"count": gain_count,
		"message": "「%s」を分解しました。%s" % [dname, gain_msg],
	}


# ============================================================================
# 二周目引き継ぎ（強くてニューゲーム・周回リセット）API
# ============================================================================

func clear_ng_plus_stash() -> void:
	ng_plus_stash_items.clear()
	ng_plus_stash_equipments.clear()
	ng_plus_stash_forged_instances.clear()
	has_pending_ng_plus_item_carryover = false


func restore_ng_plus_stash_from_save(summary: Dictionary) -> void:
	clear_ng_plus_stash()
	if typeof(summary) != TYPE_DICTIONARY:
		return
	var si = summary.get("ng_plus_stash_items", {})
	if typeof(si) == TYPE_DICTIONARY:
		for k in si.keys():
			var c := maxi(0, int(si[k]))
			if c > 0:
				ng_plus_stash_items[str(k)] = c
	var se = summary.get("ng_plus_stash_equipments", {})
	if typeof(se) == TYPE_DICTIONARY:
		for k in se.keys():
			var c := maxi(0, int(se[k]))
			if c > 0:
				ng_plus_stash_equipments[str(k)] = c
	var sf = summary.get("ng_plus_stash_forged_instances", [])
	if sf is Array:
		for row in sf:
			if typeof(row) == TYPE_DICTIONARY:
				ng_plus_stash_forged_instances.append((row as Dictionary).duplicate(true))
	has_pending_ng_plus_item_carryover = bool(summary.get("has_pending_ng_plus_item_carryover", false))


func _should_reset_named_key_on_ng_plus(db: Object, key_str: String) -> bool:
	if db == null or not db.has_method("get_entry_by_id"):
		return true
	var entry = db.call("get_entry_by_id", key_str)
	if entry == null:
		return true
	return bool(entry.reset_on_new_game_plus)


func _filter_dict_for_ng_plus(src: Dictionary, db: Object) -> Dictionary:
	var kept: Dictionary = {}
	for k in src.keys():
		var ks := str(k)
		if not _should_reset_named_key_on_ng_plus(db, ks):
			kept[ks] = src[k]
	return kept


func _process_actor_for_ng_plus(member: BattlerState, kept_forged_ids: Dictionary) -> BattlerState:
	if member == null:
		return null
	var src := member.get_source_data()
	if src == null:
		return member
	if src.reset_on_new_game_plus:
		actor_display_name_overrides.erase(src.battler_id)
		actor_title_name_overrides.erase(src.battler_id)
		restore_actor_original_graphics(src.battler_id)
		actor_graphic_overrides.erase(src.battler_id)
		var fresh := BattlerState.new()
		fresh.initialize_from_data(src, _next_actor_instance_id, BattleManager.BATTLE_TEAM_PLAYER)
		_next_actor_instance_id += 1
		_sync_member_contexts(fresh)
		_apply_initial_equipment(fresh)
		refresh_member_skills(fresh, false)
		return fresh

	# 引き継ぎ味方：装備中の通常装備で「周回時初期化」ONのものは安全に解除。錬成装備は常に保持。
	var eq_dict: Dictionary = member.get_equipped_items().duplicate()
	var changed_eq := false
	for slot_id in eq_dict.keys():
		var eq := eq_dict[slot_id] as EquipmentData
		if eq == null:
			continue
		var fid := eq.get_forged_instance_id()
		if not fid.is_empty():
			kept_forged_ids[fid] = true
			continue
		var base_eq := get_equipment_data(eq.equipment_id)
		if base_eq != null and not base_eq.is_forged_equipment and base_eq.reset_on_new_game_plus:
			member.unequip_slot(str(slot_id))
			changed_eq = true
	if changed_eq:
		_sync_member_contexts(member)
		refresh_member_skills(member, false)
		member.sanitize_skill_slots()
	return member


## 周回時データ初期化：
## - 引き継ぎ対象のアイテム・装備・非装備錬成装備を一時退避領域へ保持してインベントリを初期化
## - 錬成装備・エネミー図鑑・アイテム図鑑は常に引き継ぎ対象として保護
## - 全マップイベントのセルフフラグ・セルフ通常変数は例外なく初期化
## - 周回プレイ数記憶通常変数を +1 して初期化から保護
func execute_new_game_plus_reset() -> Dictionary:
	clear_ng_plus_stash()

	# 1. アイテムの一時退避（スキルDBのアイテムのみ・reset_on_new_game_plus==false）
	for iid_raw in inventory_items.keys():
		var iid := str(iid_raw)
		var cnt := maxi(0, int(inventory_items[iid_raw]))
		if cnt <= 0:
			continue
		var item_data := get_item_data(iid)
		if item_data != null and not item_data.reset_on_new_game_plus:
			ng_plus_stash_items[iid] = cnt

	# 2. 通常装備の一時退避（非錬成かつ reset_on_new_game_plus==false）
	for eid_raw in inventory_equipments.keys():
		var eid := str(eid_raw)
		var cnt := maxi(0, int(inventory_equipments[eid_raw]))
		if cnt <= 0:
			continue
		var eq_data := get_equipment_data(eid)
		if eq_data != null and not eq_data.is_forged_equipment and not eq_data.reset_on_new_game_plus:
			ng_plus_stash_equipments[eid] = cnt

	# 3. イベントコマンドによる味方画像変更を全員分リセットしてから味方バトラー処理を実施
	restore_actor_original_graphics()
	actor_graphic_overrides.clear()
	var kept_forged_ids: Dictionary = {}
	var next_party: Array[BattlerState] = []
	for m: BattlerState in party:
		var processed := _process_actor_for_ng_plus(m, kept_forged_ids)
		if processed != null:
			next_party.append(processed)
	party = next_party

	var next_reserve: Dictionary = {}
	for aid in reserve_actors.keys():
		var rm := reserve_actors[aid] as BattlerState
		var processed_rm := _process_actor_for_ng_plus(rm, kept_forged_ids)
		if processed_rm != null:
			next_reserve[str(aid)] = processed_rm
	reserve_actors = next_reserve
	var next_standby: Array[String] = []
	for sid: String in standby_actor_ids:
		if reserve_actors.has(sid) and not next_standby.has(sid):
			next_standby.append(sid)
	standby_actor_ids = next_standby

	# 4. 非装備（またはリセット対象味方が装備していた）錬成装備を個体リストとして退避し、いったん除去
	var remaining_forged: Dictionary = {}
	for fid_raw in forged_instances.keys():
		var fid := str(fid_raw)
		var inst := forged_instances[fid_raw] as ForgedEquipmentInstance
		if inst == null:
			continue
		if kept_forged_ids.has(fid):
			remaining_forged[fid] = inst
		else:
			ng_plus_stash_forged_instances.append(inst.to_save_dict())
	forged_instances = remaining_forged

	inventory_items.clear()
	inventory_equipments.clear()
	has_pending_ng_plus_item_carryover = true

	# 5. 周回プレイ数記憶通常変数の事前退避＆+1
	var count_key := ""
	var next_ng_count := 0
	if system_db != null:
		count_key = system_db.ng_plus_count_int_var_key.strip_edges()
		if not count_key.is_empty():
			next_ng_count = int(int_vars.get(count_key, 0)) + 1

	# 6. フラグ・各種変数の選択初期化（デフォルトON）
	flags = _filter_dict_for_ng_plus(flags, flag_name_db)
	int_vars = _filter_dict_for_ng_plus(int_vars, int_var_name_db)
	float_vars = _filter_dict_for_ng_plus(float_vars, float_var_name_db)
	string_vars = _filter_dict_for_ng_plus(string_vars, string_var_name_db)

	if not count_key.is_empty():
		int_vars[count_key] = clamp_int_var(next_ng_count)

	# 7. 全イベントのセルフフラグ・セルフ通常変数を例外なく初期化
	self_flags.clear()
	self_int_vars.clear()

	# 8. 所持金・銀行預金・アイテム倉庫
	if system_db != null and system_db.reset_gold_on_new_game_plus:
		gold = 0
		bank_gold = 0
	var kept_storage_items: Dictionary = {}
	for iid_raw in storage_items.keys():
		var iid := str(iid_raw)
		var cnt := maxi(0, int(storage_items[iid_raw]))
		if cnt <= 0:
			continue
		var item_data := get_item_data(iid)
		if item_data != null and not item_data.reset_on_new_game_plus:
			kept_storage_items[iid] = cnt
	storage_items = kept_storage_items
	var kept_storage_equips: Dictionary = {}
	for eid_raw in storage_equipments.keys():
		var eid := str(eid_raw)
		var cnt := maxi(0, int(storage_equipments[eid_raw]))
		if cnt <= 0:
			continue
		var eq_data := get_equipment_data(eid)
		if eq_data != null and not eq_data.is_forged_equipment and not eq_data.reset_on_new_game_plus:
			kept_storage_equips[eid] = cnt
	storage_equipments = kept_storage_equips

	# 9. 進行状態・ゲーム開始フラグ初期化（※図鑑 registered_enemy_ids / registered_item_entries は絶対に維持）
	has_run_game_start_event = false
	current_map_id = resolve_initial_start_map_id()
	clear_tileset_id_override()
	encounter_step_counter = 0
	encounter_rate_modifier_value = 0.0
	encounter_rate_modifier_steps_remaining = 0
	save_disabled = false
	menu_disabled = false
	encounter_disabled = false
	formation_disabled = false
	actor_formation_locks.clear()
	actor_equip_locks.clear()
	inventory_stashes.clear()
	map_name_display_enabled = true
	player_transparent = false
	followers_enabled = false
	timer_active = false
	timer_seconds = 0.0
	clear_escape_location()
	escape_permission = ESCAPE_PERMISSION_DENY
	teleport_allowed = true
	reset_vehicles_from_system_db()
	vehicle_graphic_overrides.clear()
	current_difficulty_id = ""
	current_battle_background_override_id = ""
	clear_backdrop_overrides()
	weather_state = {
		"weather_type": MapWeatherLayer.WEATHER_NONE,
		"target_type": MapWeatherLayer.WEATHER_NONE,
		"target_power": 0,
		"current_strength": 0.0,
		"remaining_frames": 0,
	}
	screen_tone_state = {
		"red": 0.0,
		"green": 0.0,
		"blue": 0.0,
		"gray": 0.0,
	}
	screen_faded_out = false
	screen_fade_color = { "r": 0, "g": 0, "b": 0 }
	picture_states.clear()
	mask_layer_states.clear()
	recollection_effect_enabled = false
	letterbox_effect_enabled = false
	reset_map_light_state()
	window_skin_path_override = ""
	WindowSkinHelper.set_runtime_window_skin_override("")
	current_battle_bgm_id = system_db.battle_bgm_id if system_db != null else ""
	current_victory_me_id = system_db.victory_me_id if system_db != null else ""
	current_victory_bgm_id = system_db.victory_bgm_id if system_db != null else ""

	return {
		"ok": true,
		"stashed_items": ng_plus_stash_items.size(),
		"stashed_equipments": ng_plus_stash_equipments.size(),
		"stashed_forged": ng_plus_stash_forged_instances.size(),
		"ng_plus_count": next_ng_count if not count_key.is_empty() else -1,
		"start_map_id": current_map_id,
	}


## 周回時アイテム引き継ぎ：一時退避していたアイテム・通常装備・錬成装備個体を現在の所持データへ加算復元する。
func execute_new_game_plus_item_carryover() -> Dictionary:
	if not has_pending_ng_plus_item_carryover:
		return { "ok": false, "skipped": true, "message": "引き継ぎ待ちの退避データがありません。" }

	var added_items := 0
	for iid_raw in ng_plus_stash_items.keys():
		var iid := str(iid_raw)
		var cnt := maxi(0, int(ng_plus_stash_items[iid_raw]))
		if cnt <= 0:
			continue
		var before := get_item_count(iid)
		add_item(iid, cnt)
		added_items += maxi(0, get_item_count(iid) - before)

	var added_equips := 0
	for eid_raw in ng_plus_stash_equipments.keys():
		var eid := str(eid_raw)
		var cnt := maxi(0, int(ng_plus_stash_equipments[eid_raw]))
		if cnt <= 0:
			continue
		var before := get_equipment_count(eid)
		add_equipment(eid, cnt)
		added_equips += maxi(0, get_equipment_count(eid) - before)

	var added_forged := 0
	var skipped_forged := 0
	var lim := get_forged_equipment_limit()
	for row in ng_plus_stash_forged_instances:
		if typeof(row) != TYPE_DICTIONARY:
			continue
		if forged_instances.size() >= lim:
			skipped_forged += 1
			continue
		var inst := ForgedEquipmentInstance.from_save_dict(row as Dictionary)
		if inst == null or inst.base_equipment_id.strip_edges().is_empty():
			continue
		if inst.instance_id.strip_edges().is_empty() or forged_instances.has(inst.instance_id):
			inst.instance_id = _generate_forged_instance_id()
		forged_instances[inst.instance_id] = inst
		added_forged += 1

	clear_ng_plus_stash()
	return {
		"ok": true,
		"skipped": false,
		"added_items": added_items,
		"added_equipments": added_equips,
		"added_forged": added_forged,
		"skipped_forged": skipped_forged,
	}


# ============================================================================
# 遠景・フォグ（5レイヤー）および天候のランタイム状態管理
# ============================================================================

func clear_backdrop_overrides() -> void:
	current_panorama_overrides.clear()
	current_fog_overrides.clear()


func set_panorama_override(layer_index: int, config: Dictionary) -> void:
	var lnum := clampi(layer_index, 1, MapBackdropHelper.LAYER_COUNT)
	current_panorama_overrides[str(lnum)] = MapBackdropHelper.normalize_layer_entry(config, false)


func has_panorama_override(layer_index: int) -> bool:
	var lnum := clampi(layer_index, 1, MapBackdropHelper.LAYER_COUNT)
	return current_panorama_overrides.has(str(lnum))


func get_panorama_override(layer_index: int) -> Dictionary:
	var lnum := clampi(layer_index, 1, MapBackdropHelper.LAYER_COUNT)
	var k := str(lnum)
	if not current_panorama_overrides.has(k):
		return MapBackdropHelper.create_default_layer_entry(false)
	return MapBackdropHelper.normalize_layer_entry(current_panorama_overrides[k], false)


func set_fog_override(layer_index: int, config: Dictionary) -> void:
	var lnum := clampi(layer_index, 1, MapBackdropHelper.LAYER_COUNT)
	current_fog_overrides[str(lnum)] = MapBackdropHelper.normalize_layer_entry(config, true)


func has_fog_override(layer_index: int) -> bool:
	var lnum := clampi(layer_index, 1, MapBackdropHelper.LAYER_COUNT)
	return current_fog_overrides.has(str(lnum))


func get_fog_override(layer_index: int) -> Dictionary:
	var lnum := clampi(layer_index, 1, MapBackdropHelper.LAYER_COUNT)
	var k := str(lnum)
	if not current_fog_overrides.has(k):
		return MapBackdropHelper.create_default_layer_entry(true)
	return MapBackdropHelper.normalize_layer_entry(current_fog_overrides[k], true)


func set_weather_state(state: Dictionary) -> void:
	weather_state = {
		"weather_type": clampi(int(state.get("weather_type", MapWeatherLayer.WEATHER_NONE)), MapWeatherLayer.WEATHER_NONE, MapWeatherLayer.WEATHER_SNOW),
		"target_type": clampi(int(state.get("target_type", state.get("weather_type", MapWeatherLayer.WEATHER_NONE))), MapWeatherLayer.WEATHER_NONE, MapWeatherLayer.WEATHER_SNOW),
		"target_power": clampi(int(state.get("target_power", 0)), MapWeatherLayer.POWER_MIN, MapWeatherLayer.POWER_MAX),
		"current_strength": clampf(float(state.get("current_strength", 0.0)), 0.0, float(MapWeatherLayer.POWER_MAX)),
		"remaining_frames": maxi(0, int(state.get("remaining_frames", 0))),
	}


func get_weather_state() -> Dictionary:
	return weather_state.duplicate(true)


func set_screen_tone_state(tone: Dictionary) -> void:
	screen_tone_state = {
		"red": clampf(float(tone.get("red", 0.0)), -255.0, 255.0),
		"green": clampf(float(tone.get("green", 0.0)), -255.0, 255.0),
		"blue": clampf(float(tone.get("blue", 0.0)), -255.0, 255.0),
		"gray": clampf(float(tone.get("gray", 0.0)), 0.0, 255.0),
	}


func get_screen_tone_state() -> Dictionary:
	return screen_tone_state.duplicate(true)


func set_screen_faded_out(faded: bool, color_r: int = -1, color_g: int = -1, color_b: int = -1) -> void:
	screen_faded_out = faded
	if color_r >= 0 and color_g >= 0 and color_b >= 0:
		screen_fade_color = {
			"r": clampi(color_r, 0, 255),
			"g": clampi(color_g, 0, 255),
			"b": clampi(color_b, 0, 255),
		}


func set_picture_states(states: Dictionary) -> void:
	picture_states = states.duplicate(true)


func get_picture_states() -> Dictionary:
	return picture_states.duplicate(true)


func set_mask_layer_states(states: Dictionary) -> void:
	mask_layer_states = states.duplicate(true)


func get_mask_layer_states() -> Dictionary:
	return mask_layer_states.duplicate(true)


func set_recollection_effect_enabled(enabled: bool) -> void:
	recollection_effect_enabled = enabled


func set_letterbox_effect_enabled(enabled: bool) -> void:
	letterbox_effect_enabled = enabled


func reset_map_light_state() -> void:
	map_light_state = {
		"base_mode": "reset",
		"lights": [],
	}


func set_map_light_base_mode(base_mode: String) -> void:
	var mode := base_mode.strip_edges()
	if mode != "black" and mode != "dark":
		mode = "reset"
	map_light_state["base_mode"] = mode


func add_map_light(target_type: String, event_id: String, radius_tiles: int) -> void:
	var norm_target := target_type.strip_edges()
	if norm_target != "player" and norm_target != "event_id":
		norm_target = "player"
	var norm_eid := event_id.strip_edges() if norm_target == "event_id" else ""
	var norm_radius := MapEventCommand.clamp_light_radius(radius_tiles)
	var lights: Array = map_light_state.get("lights", [])
	# 同一対象の既存明かりがあれば上書き更新して重複を防ぐ
	var updated := false
	for i in range(lights.size()):
		if typeof(lights[i]) != TYPE_DICTIONARY:
			continue
		var entry := lights[i] as Dictionary
		if str(entry.get("target_type", "")) == norm_target and str(entry.get("event_id", "")) == norm_eid:
			entry["radius_tiles"] = norm_radius
			lights[i] = entry
			updated = true
			break
	if not updated:
		lights.append({
			"target_type": norm_target,
			"event_id": norm_eid,
			"radius_tiles": norm_radius,
		})
	map_light_state["lights"] = lights


func set_map_light_state(state: Dictionary) -> void:
	var mode := str(state.get("base_mode", "reset")).strip_edges()
	if mode != "black" and mode != "dark":
		mode = "reset"
	var clean_lights: Array = []
	var raw_lights = state.get("lights", [])
	if typeof(raw_lights) == TYPE_ARRAY:
		for raw in raw_lights:
			if typeof(raw) != TYPE_DICTIONARY:
				continue
			var d := raw as Dictionary
			var tt := str(d.get("target_type", "player")).strip_edges()
			if tt != "player" and tt != "event_id":
				continue
			var eid := str(d.get("event_id", "")).strip_edges() if tt == "event_id" else ""
			if tt == "event_id" and eid.is_empty():
				continue
			clean_lights.append({
				"target_type": tt,
				"event_id": eid,
				"radius_tiles": MapEventCommand.clamp_light_radius(int(d.get("radius_tiles", 4))),
			})
	map_light_state = {
		"base_mode": mode,
		"lights": clean_lights,
	}


func get_map_light_state() -> Dictionary:
	return map_light_state.duplicate(true)
