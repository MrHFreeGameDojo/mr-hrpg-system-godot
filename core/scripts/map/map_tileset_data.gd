extends Resource
class_name MapTilesetData

## 32×32規格のタイルセット定義（ベースマップチップ 0以上 + オートタイル -8〜-79）
## および各タイルの通行判定を保持するリソース。
##
## タイルID仕様:
##   0 以上 : ベースマップチップ画像（タイルセットごとに設定）
##   -1     : 透明チップ（空タイル / 配置なし）
##   -2     : 全タイルセット共通 透明チップ（通行不可 ✕）
##   -3     : 全タイルセット共通 透明チップ（通行可能 ○）
##   -8〜-79: オートタイル（72スロット、画像はそれぞれ個別に指定可能）

enum Passability {
	ALLOW = 0,    ## ○: 通行可能（通常陸地・キャラの下に描画）
	BLOCK = 1,    ## ✕: 通行不可
	OVER = 2,     ## ☆: 通行可能（キャラの上に隠れる上層描画・乗り物判定は○と同等）
	WATER = 3,    ## 水: 海上船・飛行船通行可、徒歩不可、着陸不可
	MOUNTAIN = 4, ## 高山: 全通行不可・全着陸不可
	FOREST = 5,   ## 森: 徒歩・飛行船通行可、海上船不可、海上船降船可、飛行船降船不可
}

enum VehicleType {
	NONE = 0,    ## 徒歩
	SHIP = 1,    ## 海上船
	AIRSHIP = 2, ## 飛行船
}

const PASSABILITY_COUNT := 6

const EMPTY_TILE_ID := -1
const TRANSPARENT_BLOCK_TILE_ID := -2
const TRANSPARENT_ALLOW_TILE_ID := -3
const AUTOTILE_ID_MAX := -8
const AUTOTILE_ID_MIN := -79
const AUTOTILE_COUNT := 72
const AUTOTILE_PATTERN_ROWS := 5
const MARK_BLOCK_ICON_PATH := "res://resources/rtp/system/graphics/tileset/Mark1.png"
const MARK_ALLOW_ICON_PATH := "res://resources/rtp/system/graphics/tileset/Mark2.png"

@export var tileset_id: String = "default"
@export var tileset_name: String = "基本タイルセット (RetroRPG Base)"
## タイルID 0以上で使用するベースマップチップ画像パス
@export var texture_path: String = "res://resources/rtp/notprodact/graphics/tileset/MrH_RetroRPG_Base.png"
@export var tile_size: int = 32
@export var columns: int = 8
## インデックス = tile_id (row * columns + col), 値 = Passability (0:○, 1:✕, 2:☆)
@export var passabilities: PackedInt32Array = PackedInt32Array()
## インデックス = tile_id (row * columns + col), 値 = カウンター属性 (0:通常, 1:カウンター)
@export var counters: PackedInt32Array = PackedInt32Array()
## オートタイル (-8〜-79, 72スロット) の個別画像パス。index = -8 - tile_id (0..71)
@export var autotile_texture_paths: PackedStringArray = PackedStringArray()
## オートタイル (-8〜-79, 72スロット) の個別通行判定。index = -8 - tile_id (0..71)
@export var autotile_passabilities: PackedInt32Array = PackedInt32Array()
## オートタイル (-8〜-79, 72スロット) の個別カウンター属性 (0:通常, 1:カウンター)。index = -8 - tile_id (0..71)
@export var autotile_counters: PackedInt32Array = PackedInt32Array()
## ベースタイルの地形タグ (0=未設定, 1〜99)
@export var terrain_tags: PackedInt32Array = PackedInt32Array()
## オートタイルの地形タグ (0=未設定, 1〜99)
@export var autotile_terrain_tags: PackedInt32Array = PackedInt32Array()
## ベースタイルの背景タグ (0=未設定, 1〜99)
@export var background_tags: PackedInt32Array = PackedInt32Array()
## オートタイルの背景タグ (0=未設定, 1〜99)
@export var autotile_background_tags: PackedInt32Array = PackedInt32Array()
## 背景タグ番号 (String "1".."99") -> 戦闘背景ID (String)
@export var background_tag_battlebacks: Dictionary = {}


static func is_autotile_id(tile_id: int) -> bool:
	return tile_id <= AUTOTILE_ID_MAX and tile_id >= AUTOTILE_ID_MIN


static func is_common_transparent_tile(tile_id: int) -> bool:
	return tile_id == TRANSPARENT_BLOCK_TILE_ID or tile_id == TRANSPARENT_ALLOW_TILE_ID


static func autotile_id_to_slot(tile_id: int) -> int:
	if not is_autotile_id(tile_id):
		return -1
	return AUTOTILE_ID_MAX - tile_id


static func slot_to_autotile_id(slot: int) -> int:
	return AUTOTILE_ID_MAX - slot


static func can_edit_passability(tile_id: int) -> bool:
	return tile_id >= 0 or is_autotile_id(tile_id)


static func can_edit_counter(tile_id: int) -> bool:
	return tile_id >= 0 or is_autotile_id(tile_id)


func ensure_autotile_arrays() -> void:
	if autotile_texture_paths.size() < AUTOTILE_COUNT:
		var old_len := autotile_texture_paths.size()
		autotile_texture_paths.resize(AUTOTILE_COUNT)
		for i in range(old_len, AUTOTILE_COUNT):
			autotile_texture_paths[i] = ""
	elif autotile_texture_paths.size() > AUTOTILE_COUNT:
		autotile_texture_paths.resize(AUTOTILE_COUNT)

	if autotile_passabilities.size() < AUTOTILE_COUNT:
		var old_p_len := autotile_passabilities.size()
		autotile_passabilities.resize(AUTOTILE_COUNT)
		for i in range(old_p_len, AUTOTILE_COUNT):
			autotile_passabilities[i] = Passability.ALLOW
	elif autotile_passabilities.size() > AUTOTILE_COUNT:
		autotile_passabilities.resize(AUTOTILE_COUNT)

	if autotile_counters.size() < AUTOTILE_COUNT:
		var old_c_len := autotile_counters.size()
		autotile_counters.resize(AUTOTILE_COUNT)
		for i in range(old_c_len, AUTOTILE_COUNT):
			autotile_counters[i] = 0
	elif autotile_counters.size() > AUTOTILE_COUNT:
		autotile_counters.resize(AUTOTILE_COUNT)

	if autotile_terrain_tags.size() < AUTOTILE_COUNT:
		var old_tt_len := autotile_terrain_tags.size()
		autotile_terrain_tags.resize(AUTOTILE_COUNT)
		for i in range(old_tt_len, AUTOTILE_COUNT):
			autotile_terrain_tags[i] = 0
	elif autotile_terrain_tags.size() > AUTOTILE_COUNT:
		autotile_terrain_tags.resize(AUTOTILE_COUNT)

	if autotile_background_tags.size() < AUTOTILE_COUNT:
		var old_bt_len := autotile_background_tags.size()
		autotile_background_tags.resize(AUTOTILE_COUNT)
		for i in range(old_bt_len, AUTOTILE_COUNT):
			autotile_background_tags[i] = 0
	elif autotile_background_tags.size() > AUTOTILE_COUNT:
		autotile_background_tags.resize(AUTOTILE_COUNT)


func get_autotile_texture_path(tile_id: int) -> String:
	var slot := autotile_id_to_slot(tile_id)
	if slot < 0:
		return ""
	ensure_autotile_arrays()
	return autotile_texture_paths[slot]


func set_autotile_texture_path(tile_id: int, path: String) -> void:
	var slot := autotile_id_to_slot(tile_id)
	if slot < 0:
		return
	ensure_autotile_arrays()
	autotile_texture_paths[slot] = path


func load_autotile_texture(tile_id: int) -> Texture2D:
	var p := get_autotile_texture_path(tile_id)
	if p.is_empty():
		return null
	return DatabaseStorage.load_texture_from_path(p)


func get_row_count(tex: Texture2D = null) -> int:
	var t := tex if tex != null else load_texture()
	if t == null or tile_size <= 0:
		return maxi(1, ceili(float(passabilities.size()) / float(maxi(1, columns))))
	return maxi(1, int(t.get_height()) / tile_size)


func get_tile_count(tex: Texture2D = null) -> int:
	return maxi(1, columns) * get_row_count(tex)


func ensure_size_for_texture(tex: Texture2D = null) -> void:
	ensure_autotile_arrays()
	var total := get_tile_count(tex)
	if passabilities.size() < total:
		var old_size := passabilities.size()
		passabilities.resize(total)
		for i in range(old_size, total):
			passabilities[i] = Passability.ALLOW
	if counters.size() < total:
		var old_c_size := counters.size()
		counters.resize(total)
		for i in range(old_c_size, total):
			counters[i] = 0
	if terrain_tags.size() < total:
		var old_t_size := terrain_tags.size()
		terrain_tags.resize(total)
		for i in range(old_t_size, total):
			terrain_tags[i] = 0
	if background_tags.size() < total:
		var old_b_size := background_tags.size()
		background_tags.resize(total)
		for i in range(old_b_size, total):
			background_tags[i] = 0


func load_texture() -> Texture2D:
	return DatabaseStorage.load_texture_from_path(texture_path)


func get_passability(tile_id: int) -> int:
	if tile_id == TRANSPARENT_BLOCK_TILE_ID:
		return Passability.BLOCK
	if tile_id == TRANSPARENT_ALLOW_TILE_ID:
		return Passability.ALLOW
	if is_autotile_id(tile_id):
		var slot := autotile_id_to_slot(tile_id)
		ensure_autotile_arrays()
		return autotile_passabilities[slot]
	if tile_id < 0:
		return Passability.ALLOW
	if tile_id >= passabilities.size():
		return Passability.ALLOW
	return passabilities[tile_id]


func set_passability(tile_id: int, value: int) -> void:
	var clamped := clampi(value, Passability.ALLOW, Passability.FOREST)
	if is_autotile_id(tile_id):
		var slot := autotile_id_to_slot(tile_id)
		ensure_autotile_arrays()
		autotile_passabilities[slot] = clamped
		return
	if tile_id < 0:
		return
	if tile_id >= passabilities.size():
		var old_size := passabilities.size()
		passabilities.resize(tile_id + 1)
		for i in range(old_size, tile_id + 1):
			passabilities[i] = Passability.ALLOW
	passabilities[tile_id] = clamped


func cycle_passability(tile_id: int) -> int:
	if not can_edit_passability(tile_id):
		return get_passability(tile_id)
	var next_val := (get_passability(tile_id) + 1) % PASSABILITY_COUNT
	set_passability(tile_id, next_val)
	return next_val


## 指定通行フラグが対象移動手段（徒歩 / 海上船 / 飛行船）で通行可能かを返す。
static func is_passability_walkable_for_vehicle(pass_val: int, vehicle_type: int) -> bool:
	match vehicle_type:
		VehicleType.SHIP:
			return pass_val == Passability.WATER
		VehicleType.AIRSHIP:
			return pass_val != Passability.MOUNTAIN
		_:
			return pass_val == Passability.ALLOW or pass_val == Passability.OVER or pass_val == Passability.FOREST


## 指定通行フラグが対象乗り物（海上船 / 飛行船）から降船（着陸）可能かを返す。
static func is_passability_landable_from_vehicle(pass_val: int, vehicle_type: int) -> bool:
	match vehicle_type:
		VehicleType.SHIP:
			return pass_val == Passability.ALLOW or pass_val == Passability.OVER or pass_val == Passability.FOREST
		VehicleType.AIRSHIP:
			return pass_val == Passability.ALLOW or pass_val == Passability.OVER
		_:
			return false


func is_counter(tile_id: int) -> bool:
	if is_autotile_id(tile_id):
		var slot := autotile_id_to_slot(tile_id)
		ensure_autotile_arrays()
		return autotile_counters[slot] != 0
	if tile_id < 0 or tile_id >= counters.size():
		return false
	return counters[tile_id] != 0


func set_counter(tile_id: int, enabled: bool) -> void:
	var val := 1 if enabled else 0
	if is_autotile_id(tile_id):
		var slot := autotile_id_to_slot(tile_id)
		ensure_autotile_arrays()
		autotile_counters[slot] = val
		return
	if tile_id < 0:
		return
	if tile_id >= counters.size():
		var old_size := counters.size()
		counters.resize(tile_id + 1)
		for i in range(old_size, tile_id + 1):
			counters[i] = 0
	counters[tile_id] = val


func toggle_counter(tile_id: int) -> bool:
	if not can_edit_counter(tile_id):
		return false
	var next_val := not is_counter(tile_id)
	set_counter(tile_id, next_val)
	return next_val


func get_terrain_tag(tile_id: int) -> int:
	if is_autotile_id(tile_id):
		var slot := autotile_id_to_slot(tile_id)
		ensure_autotile_arrays()
		return clampi(autotile_terrain_tags[slot], 0, 99)
	if tile_id < 0 or tile_id >= terrain_tags.size():
		return 0
	return clampi(terrain_tags[tile_id], 0, 99)


func set_terrain_tag(tile_id: int, tag_num: int) -> void:
	var val := clampi(tag_num, 0, 99)
	if is_autotile_id(tile_id):
		var slot := autotile_id_to_slot(tile_id)
		ensure_autotile_arrays()
		autotile_terrain_tags[slot] = val
		return
	if tile_id < 0:
		return
	if tile_id >= terrain_tags.size():
		var old_size := terrain_tags.size()
		terrain_tags.resize(tile_id + 1)
		for i in range(old_size, tile_id + 1):
			terrain_tags[i] = 0
	terrain_tags[tile_id] = val


func get_background_tag(tile_id: int) -> int:
	if is_autotile_id(tile_id):
		var slot := autotile_id_to_slot(tile_id)
		ensure_autotile_arrays()
		return clampi(autotile_background_tags[slot], 0, 99)
	if tile_id < 0 or tile_id >= background_tags.size():
		return 0
	return clampi(background_tags[tile_id], 0, 99)


func set_background_tag(tile_id: int, tag_num: int) -> void:
	var val := clampi(tag_num, 0, 99)
	if is_autotile_id(tile_id):
		var slot := autotile_id_to_slot(tile_id)
		ensure_autotile_arrays()
		autotile_background_tags[slot] = val
		return
	if tile_id < 0:
		return
	if tile_id >= background_tags.size():
		var old_size := background_tags.size()
		background_tags.resize(tile_id + 1)
		for i in range(old_size, tile_id + 1):
			background_tags[i] = 0
	background_tags[tile_id] = val


func get_battle_background_for_tag(tag_num: int) -> String:
	if tag_num < 1 or tag_num > 99:
		return ""
	var k := str(tag_num)
	if background_tag_battlebacks.has(k):
		return str(background_tag_battlebacks[k]).strip_edges()
	if background_tag_battlebacks.has(tag_num):
		return str(background_tag_battlebacks[tag_num]).strip_edges()
	return ""


func set_battle_background_for_tag(tag_num: int, bg_id: String) -> void:
	if tag_num < 1 or tag_num > 99:
		return
	var k := str(tag_num)
	var clean := bg_id.strip_edges()
	background_tag_battlebacks.erase(tag_num)
	if clean.is_empty():
		background_tag_battlebacks.erase(k)
	else:
		background_tag_battlebacks[k] = clean


static func get_counter_label(enabled: bool) -> String:
	return "◆ カウンター: ON" if enabled else "カウンター: OFF"


static func get_tile_display_label(tile_id: int) -> String:
	if tile_id == EMPTY_TILE_ID:
		return "タイル #-1 (透明・空)"
	if tile_id == TRANSPARENT_BLOCK_TILE_ID:
		return "タイル #-2 (共通・透明通行不可 ✕)"
	if tile_id == TRANSPARENT_ALLOW_TILE_ID:
		return "タイル #-3 (共通・透明通行可 ○)"
	if is_autotile_id(tile_id):
		var slot := autotile_id_to_slot(tile_id) + 1
		return "オートタイル #%d (枠%d)" % [tile_id, slot]
	return "ベースタイル #%d" % tile_id


static func get_passability_symbol(pass_val: int) -> String:
	match pass_val:
		Passability.BLOCK:
			return "✕"
		Passability.OVER:
			return "☆"
		Passability.WATER:
			return "水"
		Passability.MOUNTAIN:
			return "山"
		Passability.FOREST:
			return "森"
		_:
			return "○"


static func get_passability_label(pass_val: int) -> String:
	match pass_val:
		Passability.BLOCK:
			return "✕ 通行不可"
		Passability.OVER:
			return "☆ 上層表示(隠れる)"
		Passability.WATER:
			return "水 (海上船可/徒歩不可)"
		Passability.MOUNTAIN:
			return "高山 (全通行不可)"
		Passability.FOREST:
			return "森 (徒歩可/飛行船着陸不可)"
		_:
			return "○ 通行可"
