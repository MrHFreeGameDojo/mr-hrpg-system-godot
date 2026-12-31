extends Resource
class_name MapData

## 3レイヤー（レイヤー1, 2, 3）とプレイヤー開始位置・イベント群を保持するマップリソース。

const EMPTY_TILE := -1
const REGION_EMPTY := 0
const REGION_MIN := 1
const REGION_MAX := 255

const WEATHER_KEEP := -1
const WEATHER_NONE := 0
const WEATHER_RAIN := 1
const WEATHER_SNOW := 2
const WEATHER_POWER_MIN := 0
const WEATHER_POWER_MAX := 9

const WEATHER_SETTING_OPTIONS: Array[Dictionary] = [
	{ "id": WEATHER_KEEP, "label": "変更なし" },
	{ "id": WEATHER_NONE, "label": "晴れ（なし）" },
	{ "id": WEATHER_RAIN, "label": "雨" },
	{ "id": WEATHER_SNOW, "label": "雪" },
]

@export var map_id: String = "prototype_map"
@export var map_name: String = "プロトタイプマップ"
@export var width: int = 20
@export var height: int = 15
@export var tileset_id: String = "default"
@export var layer1: PackedInt32Array = PackedInt32Array()
@export var layer2: PackedInt32Array = PackedInt32Array()
@export var layer3: PackedInt32Array = PackedInt32Array()
## リージョン設定レイヤー（1レイヤーのみ。0=未設定, 1〜255=リージョン番号）
@export var region_layer: PackedInt32Array = PackedInt32Array()
@export var player_start_pos: Vector2i = Vector2i(4, 7)
@export var player_charachip_path: String = "res://resources/rtp/notprodact/graphics/charachip/Nakasuma_Blocka.png"
@export var events: Array[MapEventData] = []
## エンカウント基準歩数（0以下でエンカウント無効。1以上で設定歩数到達時に確定エンカウント）
@export var encounter_steps: int = 0
## 出現敵グループリスト: Array[{ "troop_id": String, "weight": int, "region_ids": Array[int] }]
@export var encounter_entries: Array = []
## マップ進入時に再生するBGM ID（"" = 変更しない、AudioManager.NONE_AUDIO_ID = BGMを停止）
@export var bgm_id: String = ""
## マップ進入時に再生するBGS ID（"" = 変更しない、AudioManager.NONE_AUDIO_ID = BGSを停止）
@export var bgs_id: String = ""
## マップ全体の戦闘背景ID（戦闘背景DB参照、"" = 未設定）
@export var default_battle_background_id: String = ""
## 背景タグごとの戦闘背景設定（"1".."99" -> 戦闘背景ID）
@export var background_tag_battlebacks: Dictionary = {}
## 遠景レイヤー設定（1〜5 / 各要素: image_path, scroll_x, scroll_y, editor_visible）
@export var panorama_layers: Array = []
## フォグレイヤー設定（1〜5 / 各要素: image_path, scroll_x, scroll_y, blend_mode, editor_visible）
@export var fog_layers: Array = []
## マップ遷移時の天候設定（-1=変更なし, 0=晴れ（なし）, 1=雨, 2=雪）
@export var weather_type: int = WEATHER_KEEP
## マップ遷移時の天候の強さ（0〜9）
@export var weather_power: int = 0
## マップループ設定（横にループ / 縦にループ）
@export var loop_horizontal: bool = false
@export var loop_vertical: bool = false


func get_clamped_weather_power() -> int:
	return clampi(weather_power, WEATHER_POWER_MIN, WEATHER_POWER_MAX)


func get_weather_setting_label() -> String:
	match weather_type:
		WEATHER_NONE:
			return "晴れ（なし）"
		WEATHER_RAIN:
			return "雨"
		WEATHER_SNOW:
			return "雪"
		_:
			return "変更なし"


## ループ設定に応じて座標をラップする（ループOFFの軸はそのまま返し、範囲外判定に委ねる）。
func wrap_pos(pos: Vector2i) -> Vector2i:
	var x := pos.x
	var y := pos.y
	if loop_horizontal and width > 0:
		x = posmod(x, width)
	if loop_vertical and height > 0:
		y = posmod(y, height)
	return Vector2i(x, y)


## ループ設定を考慮して指定座標がマップ上の有効座標かを返す。
func is_valid_pos(pos: Vector2i) -> bool:
	return is_in_bounds(wrap_pos(pos))


## ループ設定を考慮した from_pos -> to_pos の最短符号付きタイル差分を返す。
func shortest_delta(from_pos: Vector2i, to_pos: Vector2i) -> Vector2i:
	var dx := to_pos.x - from_pos.x
	var dy := to_pos.y - from_pos.y
	if loop_horizontal and width > 0:
		dx = posmod(dx, width)
		if dx > width / 2:
			dx -= width
	if loop_vertical and height > 0:
		dy = posmod(dy, height)
		if dy > height / 2:
			dy -= height
	return Vector2i(dx, dy)


## エンカウント設定の出現リージョン指定配列を正規化する（重複排除・範囲クランプ・昇順ソート）
static func normalize_encounter_region_ids(raw_regions: Variant) -> Array[int]:
	var seen: Dictionary = {}
	var out: Array[int] = []
	if typeof(raw_regions) == TYPE_ARRAY or typeof(raw_regions) == TYPE_PACKED_INT32_ARRAY:
		for item in raw_regions:
			var r := int(item)
			if r >= REGION_MIN and r <= REGION_MAX and not seen.has(r):
				seen[r] = true
				out.append(r)
	out.sort()
	return out


## エンカウントエントリが指定リージョン上で出現候補になるかを判定する。
## region_ids が未設定（空）ならマップ全体で候補、1つ以上ある場合は該当リージョン上のみ候補。
static func is_encounter_entry_allowed_in_region(entry: Dictionary, region_id: int) -> bool:
	var regions := normalize_encounter_region_ids(entry.get("region_ids", []))
	if regions.is_empty():
		return true
	return region_id >= REGION_MIN and regions.has(region_id)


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


func has_encounters_for_region(region_id: int) -> bool:
	if encounter_steps <= 0 or encounter_entries.is_empty():
		return false
	for entry in encounter_entries:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var tid := str(entry.get("troop_id", "")).strip_edges()
		var w := int(entry.get("weight", 1))
		if tid.is_empty() or w <= 0:
			continue
		if is_encounter_entry_allowed_in_region(entry, region_id):
			return true
	return false


## 出現敵グループリストから出現重み（エンカウント優先度）に応じた重み付きランダム抽選を行う。
## region_id >= 0 の場合はリージョン指定によるフィルタリングを適用する（< 0 は全件対象）。
func roll_encounter_troop_id(region_id: int = -1) -> String:
	var candidates: Array[Dictionary] = []
	var total_weight := 0
	for entry in encounter_entries:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var tid := str(entry.get("troop_id", "")).strip_edges()
		var w := int(entry.get("weight", 1))
		if tid.is_empty() or w <= 0:
			continue
		if region_id >= 0 and not is_encounter_entry_allowed_in_region(entry, region_id):
			continue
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
	layer1 = _resize_layer_array(layer1, total, EMPTY_TILE)
	layer2 = _resize_layer_array(layer2, total, EMPTY_TILE)
	layer3 = _resize_layer_array(layer3, total, EMPTY_TILE)
	region_layer = _resize_layer_array(region_layer, total, REGION_EMPTY)
	ensure_backdrop_layers()


func ensure_backdrop_layers() -> void:
	panorama_layers = MapBackdropHelper.normalize_layers_array(panorama_layers, false)
	fog_layers = MapBackdropHelper.normalize_layers_array(fog_layers, true)


func get_panorama_layer(layer_index: int) -> Dictionary:
	ensure_backdrop_layers()
	var idx := clampi(layer_index, 1, MapBackdropHelper.LAYER_COUNT) - 1
	return (panorama_layers[idx] as Dictionary).duplicate(true)


func set_panorama_layer(layer_index: int, config: Dictionary) -> void:
	ensure_backdrop_layers()
	var idx := clampi(layer_index, 1, MapBackdropHelper.LAYER_COUNT) - 1
	panorama_layers[idx] = MapBackdropHelper.normalize_layer_entry(config, false)


func get_fog_layer(layer_index: int) -> Dictionary:
	ensure_backdrop_layers()
	var idx := clampi(layer_index, 1, MapBackdropHelper.LAYER_COUNT) - 1
	return (fog_layers[idx] as Dictionary).duplicate(true)


func set_fog_layer(layer_index: int, config: Dictionary) -> void:
	ensure_backdrop_layers()
	var idx := clampi(layer_index, 1, MapBackdropHelper.LAYER_COUNT) - 1
	fog_layers[idx] = MapBackdropHelper.normalize_layer_entry(config, true)


func _resize_layer_array(arr: PackedInt32Array, total: int, fill_val: int = EMPTY_TILE) -> PackedInt32Array:
	var out := arr
	var old_size := out.size()
	out.resize(total)
	for i in range(old_size, total):
		out[i] = fill_val
	return out


func resize_map(new_width: int, new_height: int) -> void:
	new_width = maxi(1, new_width)
	new_height = maxi(1, new_height)
	ensure_layer_sizes()
	if new_width == width and new_height == height:
		return

	layer1 = _copy_resized_grid(layer1, width, height, new_width, new_height, EMPTY_TILE)
	layer2 = _copy_resized_grid(layer2, width, height, new_width, new_height, EMPTY_TILE)
	layer3 = _copy_resized_grid(layer3, width, height, new_width, new_height, EMPTY_TILE)
	region_layer = _copy_resized_grid(region_layer, width, height, new_width, new_height, REGION_EMPTY)
	width = new_width
	height = new_height
	player_start_pos = Vector2i(
		clampi(player_start_pos.x, 0, width - 1),
		clampi(player_start_pos.y, 0, height - 1)
	)


func _copy_resized_grid(src: PackedInt32Array, old_w: int, old_h: int, new_w: int, new_h: int, fill_val: int = EMPTY_TILE) -> PackedInt32Array:
	var dst := PackedInt32Array()
	dst.resize(new_w * new_h)
	dst.fill(fill_val)
	var copy_w := mini(old_w, new_w)
	var copy_h := mini(old_h, new_h)
	for y in range(copy_h):
		for x in range(copy_w):
			dst[y * new_w + x] = src[y * old_w + x]
	return dst


func get_region(pos: Vector2i) -> int:
	var p := wrap_pos(pos)
	if not is_in_bounds(p):
		return REGION_EMPTY
	var idx := p.y * width + p.x
	if idx < 0 or idx >= region_layer.size():
		return REGION_EMPTY
	return clampi(region_layer[idx], REGION_EMPTY, REGION_MAX)


func set_region(pos: Vector2i, region_id: int) -> void:
	if not is_in_bounds(pos):
		return
	ensure_layer_sizes()
	var idx := pos.y * width + pos.x
	region_layer[idx] = clampi(region_id, REGION_EMPTY, REGION_MAX)


func is_in_bounds(pos: Vector2i) -> bool:
	return pos.x >= 0 and pos.y >= 0 and pos.x < width and pos.y < height


func get_tile(layer_index: int, pos: Vector2i) -> int:
	var p := wrap_pos(pos)
	if not is_in_bounds(p):
		return EMPTY_TILE
	var idx := p.y * width + p.x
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


## 指定マスの有効な通行フラグ (MapTilesetData.Passability) を解決する。
## レイヤー3 -> 2 -> 1 の順に走査し、
##   -1 (EMPTY_TILE) や未定義負ID (-4..-7) はスキップする。
##   -2 (全タイルセット共通 透明通行不可) は BLOCK。
##   -3 (全タイルセット共通 透明通行可能) は ALLOW。
##   ☆ (OVER) タイルはその下のレイヤーへ判定を委ねる。
##   最初に見つかった非☆タイルの通行フラグ (○/✕/水/高山/森) を返す。
##   全レイヤーが空 (-1) の場合は -1（空マス＝通行不可・着陸不可）、全て ☆ タイルのみなら OVER を返す。
func get_effective_passability(pos: Vector2i, tileset: MapTilesetData) -> int:
	var wrapped_pos := wrap_pos(pos)
	if not is_in_bounds(wrapped_pos):
		return -1

	var has_over_tile := false
	for layer_idx in [3, 2, 1]:
		var tid := get_tile(layer_idx, wrapped_pos)
		if tid == EMPTY_TILE:
			continue
		if tid == MapTilesetData.TRANSPARENT_BLOCK_TILE_ID:
			return MapTilesetData.Passability.BLOCK
		if tid == MapTilesetData.TRANSPARENT_ALLOW_TILE_ID:
			return MapTilesetData.Passability.ALLOW
		if tid < 0 and not MapTilesetData.is_autotile_id(tid):
			continue
		if tileset == null:
			return MapTilesetData.Passability.ALLOW
		var p := tileset.get_passability(tid)
		if p == MapTilesetData.Passability.OVER:
			has_over_tile = true
			continue
		return p

	return MapTilesetData.Passability.OVER if has_over_tile else -1


## 指定マスが移動手段（徒歩 / 海上船 / 飛行船）で通行可能かを判定する。
func is_tile_passable_for_vehicle(pos: Vector2i, tileset: MapTilesetData, vehicle_type: int) -> bool:
	var eff := get_effective_passability(pos, tileset)
	if eff < 0:
		return false
	return MapTilesetData.is_passability_walkable_for_vehicle(eff, vehicle_type)


## 指定マスが指定乗り物（海上船 / 飛行船）から降船（着陸）可能かを判定する。
func is_tile_landable_for_vehicle(pos: Vector2i, tileset: MapTilesetData, vehicle_type: int) -> bool:
	var eff := get_effective_passability(pos, tileset)
	if eff < 0:
		return false
	return MapTilesetData.is_passability_landable_from_vehicle(eff, vehicle_type)


## 指定マスが徒歩で通行可能かを判定する（既存API互換）。
func is_tile_passable(pos: Vector2i, tileset: MapTilesetData) -> bool:
	return is_tile_passable_for_vehicle(pos, tileset, MapTilesetData.VehicleType.NONE)


## 指定マスが「カウンター属性を持つ通行不可タイル」かどうかを判定する。
## 通行可能なマスはカウンター越し対象外（通常通り歩けるため）。
func is_counter_tile_at(pos: Vector2i, tileset: MapTilesetData) -> bool:
	var p := wrap_pos(pos)
	if not is_in_bounds(p) or tileset == null:
		return false
	if is_tile_passable(p, tileset):
		return false
	for layer_idx in [3, 2, 1]:
		var tid := get_tile(layer_idx, p)
		if tid == EMPTY_TILE:
			continue
		if (tid >= 0 or MapTilesetData.is_autotile_id(tid)) and tileset.is_counter(tid):
			return true
	return false


func get_terrain_tag_at(pos: Vector2i, tileset: MapTilesetData) -> int:
	var p := wrap_pos(pos)
	if not is_in_bounds(p) or tileset == null:
		return 0
	for layer_idx in [3, 2, 1]:
		var tid := get_tile(layer_idx, p)
		if tid == EMPTY_TILE:
			continue
		if tid >= 0 or MapTilesetData.is_autotile_id(tid):
			var tag := tileset.get_terrain_tag(tid)
			if tag >= 1:
				return tag
	return 0


func get_background_tag_at(pos: Vector2i, tileset: MapTilesetData) -> int:
	var p := wrap_pos(pos)
	if not is_in_bounds(p) or tileset == null:
		return 0
	for layer_idx in [3, 2, 1]:
		var tid := get_tile(layer_idx, p)
		if tid == EMPTY_TILE:
			continue
		if tid >= 0 or MapTilesetData.is_autotile_id(tid):
			var tag := tileset.get_background_tag(tid)
			if tag >= 1:
				return tag
	return 0


## 指定イベントID文字列を数値化する（整数文字列または末尾数値、なければ fallback_index）。
static func parse_event_numeric_id(raw_event_id: String, fallback_index: int = 0) -> int:
	var clean := raw_event_id.strip_edges()
	if clean.is_valid_int():
		return clean.to_int()
	var digits := ""
	var i := clean.length() - 1
	while i >= 0:
		var ch := clean[i]
		if ch >= "0" and ch <= "9":
			digits = ch + digits
			i -= 1
		else:
			break
	if not digits.is_empty():
		return digits.to_int()
	return fallback_index


## 指定位置にあるイベントIDを数値として返す（見つからない場合は 0）。
func get_event_numeric_id_at(pos: Vector2i) -> int:
	var p := wrap_pos(pos)
	if not is_in_bounds(p):
		return 0
	for i in range(events.size()):
		var ev: MapEventData = events[i]
		if ev != null and wrap_pos(ev.grid_pos) == p:
			return MapData.parse_event_numeric_id(ev.event_id, i + 1)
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
