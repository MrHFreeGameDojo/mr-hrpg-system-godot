extends Resource
class_name MapData

## 3レイヤー（レイヤー1, 2, 3）とプレイヤー開始位置・イベント群を保持するマップリソース。

const EMPTY_TILE := -1

@export var map_id: String = "prototype_map"
@export var map_name: String = "プロトタイプマップ"
@export var width: int = 20
@export var height: int = 15
@export var tileset_id: String = "default"
@export var layer1: PackedInt32Array = PackedInt32Array()
@export var layer2: PackedInt32Array = PackedInt32Array()
@export var layer3: PackedInt32Array = PackedInt32Array()
@export var player_start_pos: Vector2i = Vector2i(4, 7)
@export var player_charachip_path: String = "res://resources/rtp/notprodact/graphics/charachip/Nakasuma_Blocka.png"
@export var events: Array[MapEventData] = []
## エンカウント基準歩数（0以下でエンカウント無効。1以上で設定歩数到達時に確定エンカウント）
@export var encounter_steps: int = 0
## 出現敵グループリスト: Array[{ "troop_id": String, "weight": int }]
@export var encounter_entries: Array = []
## マップ進入時に再生するBGM ID（"" = 変更しない、AudioManager.NONE_AUDIO_ID = BGMを停止）
@export var bgm_id: String = ""
## マップ全体の戦闘背景ID（戦闘背景DB参照、"" = 未設定）
@export var default_battle_background_id: String = ""
## 背景タグごとの戦闘背景設定（"1".."99" -> 戦闘背景ID）
@export var background_tag_battlebacks: Dictionary = {}


func has_encounters() -> bool:
	if encounter_steps <= 0 or encounter_entries.is_empty():
		return false
	for entry in encounter_entries:
		if typeof(entry) == TYPE_DICTIONARY:
			var tid := str(entry.get("troop_id", "")).strip_edges()
			var w := int(entry.get("weight", 1))
			if not tid.is_empty() and w > 0:
				return true
	return false


## 出現敵グループリストから出現重み（エンカウント優先度）に応じた重み付きランダム抽選を行う
func roll_encounter_troop_id() -> String:
	var candidates: Array[Dictionary] = []
	var total_weight := 0
	for entry in encounter_entries:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var tid := str(entry.get("troop_id", "")).strip_edges()
		var w := int(entry.get("weight", 1))
		if not tid.is_empty() and w > 0:
			candidates.append({ "troop_id": tid, "weight": w })
			total_weight += w
	if candidates.is_empty() or total_weight <= 0:
		return ""
	var r := randi() % total_weight
	var acc := 0
	for c: Dictionary in candidates:
		acc += int(c["weight"])
		if r < acc:
			return str(c["troop_id"])
	return str(candidates[candidates.size() - 1]["troop_id"])


func ensure_layer_sizes() -> void:
	width = maxi(1, width)
	height = maxi(1, height)
	var total := width * height
	layer1 = _resize_layer_array(layer1, total)
	layer2 = _resize_layer_array(layer2, total)
	layer3 = _resize_layer_array(layer3, total)


func _resize_layer_array(arr: PackedInt32Array, total: int) -> PackedInt32Array:
	var out := arr
	var old_size := out.size()
	out.resize(total)
	for i in range(old_size, total):
		out[i] = EMPTY_TILE
	return out


func resize_map(new_width: int, new_height: int) -> void:
	new_width = maxi(1, new_width)
	new_height = maxi(1, new_height)
	ensure_layer_sizes()
	if new_width == width and new_height == height:
		return

	layer1 = _copy_resized_grid(layer1, width, height, new_width, new_height)
	layer2 = _copy_resized_grid(layer2, width, height, new_width, new_height)
	layer3 = _copy_resized_grid(layer3, width, height, new_width, new_height)
	width = new_width
	height = new_height
	player_start_pos = Vector2i(
		clampi(player_start_pos.x, 0, width - 1),
		clampi(player_start_pos.y, 0, height - 1)
	)


func _copy_resized_grid(src: PackedInt32Array, old_w: int, old_h: int, new_w: int, new_h: int) -> PackedInt32Array:
	var dst := PackedInt32Array()
	dst.resize(new_w * new_h)
	dst.fill(EMPTY_TILE)
	var copy_w := mini(old_w, new_w)
	var copy_h := mini(old_h, new_h)
	for y in range(copy_h):
		for x in range(copy_w):
			dst[y * new_w + x] = src[y * old_w + x]
	return dst


func is_in_bounds(pos: Vector2i) -> bool:
	return pos.x >= 0 and pos.y >= 0 and pos.x < width and pos.y < height


func get_tile(layer_index: int, pos: Vector2i) -> int:
	if not is_in_bounds(pos):
		return EMPTY_TILE
	var idx := pos.y * width + pos.x
	var arr := _get_layer_array(layer_index)
	if idx < 0 or idx >= arr.size():
		return EMPTY_TILE
	return arr[idx]


func set_tile(layer_index: int, pos: Vector2i, tile_id: int) -> void:
	if not is_in_bounds(pos):
		return
	ensure_layer_sizes()
	var idx := pos.y * width + pos.x
	match layer_index:
		1:
			layer1[idx] = tile_id
		2:
			layer2[idx] = tile_id
		3:
			layer3[idx] = tile_id


func _get_layer_array(layer_index: int) -> PackedInt32Array:
	match layer_index:
		1:
			return layer1
		2:
			return layer2
		3:
			return layer3
	return PackedInt32Array()


## 指定マスがタイルセット設定に基づき通行可能かを判定する。
## レイヤー3 -> 2 -> 1 の順に走査し、
##   -1 (EMPTY_TILE) や未定義負ID (-4..-7) はスキップする。
##   -2 (全タイルセット共通 透明通行不可) は即座に通行不可 (false)。
##   -3 (全タイルセット共通 透明通行可能) は即座に通行可能 (true)。
##   ☆ (OVER) タイルはその下のレイヤーへ判定を委ねる。
## 最初に見つかった非☆タイルが ○ (ALLOW) なら通行可、✕ (BLOCK) なら通行不可。
## 全レイヤーが空 (-1) の場合は通行不可、全て ☆ タイルのみが置かれている場合は通行可。
func is_tile_passable(pos: Vector2i, tileset: MapTilesetData) -> bool:
	if not is_in_bounds(pos):
		return false

	var has_any_tile := false
	for layer_idx in [3, 2, 1]:
		var tid := get_tile(layer_idx, pos)
		if tid == EMPTY_TILE:
			continue
		if tid == MapTilesetData.TRANSPARENT_BLOCK_TILE_ID:
			return false
		if tid == MapTilesetData.TRANSPARENT_ALLOW_TILE_ID:
			return true
		if tid < 0 and not MapTilesetData.is_autotile_id(tid):
			continue
		has_any_tile = true
		if tileset == null:
			return true
		var p := tileset.get_passability(tid)
		if p == MapTilesetData.Passability.OVER:
			continue
		return p == MapTilesetData.Passability.ALLOW

	return has_any_tile


## 指定マスが「カウンター属性を持つ通行不可タイル」かどうかを判定する。
## 通行可能なマスはカウンター越し対象外（通常通り歩けるため）。
func is_counter_tile_at(pos: Vector2i, tileset: MapTilesetData) -> bool:
	if not is_in_bounds(pos) or tileset == null:
		return false
	if is_tile_passable(pos, tileset):
		return false
	for layer_idx in [3, 2, 1]:
		var tid := get_tile(layer_idx, pos)
		if tid == EMPTY_TILE:
			continue
		if (tid >= 0 or MapTilesetData.is_autotile_id(tid)) and tileset.is_counter(tid):
			return true
	return false


func get_terrain_tag_at(pos: Vector2i, tileset: MapTilesetData) -> int:
	if not is_in_bounds(pos) or tileset == null:
		return 0
	for layer_idx in [3, 2, 1]:
		var tid := get_tile(layer_idx, pos)
		if tid == EMPTY_TILE:
			continue
		if tid >= 0 or MapTilesetData.is_autotile_id(tid):
			var tag := tileset.get_terrain_tag(tid)
			if tag >= 1:
				return tag
	return 0


func get_background_tag_at(pos: Vector2i, tileset: MapTilesetData) -> int:
	if not is_in_bounds(pos) or tileset == null:
		return 0
	for layer_idx in [3, 2, 1]:
		var tid := get_tile(layer_idx, pos)
		if tid == EMPTY_TILE:
			continue
		if tid >= 0 or MapTilesetData.is_autotile_id(tid):
			var tag := tileset.get_background_tag(tid)
			if tag >= 1:
				return tag
	return 0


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


## 足元タイルの背景タグ（マップ設定 > タイルセット設定） -> マップ全体背景の順で戦闘背景IDを解決する。
func resolve_map_battle_background_id(pos: Vector2i, tileset: MapTilesetData) -> String:
	var bg_tag := get_background_tag_at(pos, tileset)
	if bg_tag >= 1:
		var map_tag_bg := get_battle_background_for_tag(bg_tag)
		if not map_tag_bg.is_empty():
			return map_tag_bg
		if tileset != null:
			var ts_tag_bg := tileset.get_battle_background_for_tag(bg_tag)
			if not ts_tag_bg.is_empty():
				return ts_tag_bg
	return default_battle_background_id.strip_edges()
