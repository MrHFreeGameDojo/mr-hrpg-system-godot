extends Node2D
class_name MapViewNode

## 3レイヤー（下層1-3 + キャラクターYSort + ☆上層1-3）の描画と、
## タイル通行判定・プレイヤー/イベント間のすり抜け不可制御を一元管理するマップ表示ノード。

const CHARACHIP_DIR := "res://resources/rtp/notprodact/graphics/charachip/"
const TILESET_DIR := "res://resources/rtp/notprodact/graphics/tileset/"
const AUTOTILE_DIR := "res://resources/rtp/notprodact/graphics/autotile/"
const RTP_STANDARD_CHARACHIP_DIR := "res://resources/rtp/standard/graphics/charachip/"
const RTP_STANDARD_TILESET_DIR := "res://resources/rtp/standard/graphics/tileset/"
const RTP_STANDARD_AUTOTILE_DIR := "res://resources/rtp/standard/graphics/autotile/"
const RTP_SYSTEM_CHARACHIP_DIR := "res://resources/rtp/system/graphics/charachip/"
const RTP_SYSTEM_TILESET_DIR := "res://resources/rtp/system/graphics/tileset/"
const RTP_SYSTEM_AUTOTILE_DIR := "res://resources/rtp/system/graphics/autotile/"
const AUTOTILE_ANIM_INTERVAL_SEC := 0.35

var map_data: MapData = null
var tileset_data: MapTilesetData = null
var tileset_texture: Texture2D = null
var autotile_textures: Dictionary = {}
var show_editor_special_tiles: bool = false

var _layer_bases: Dictionary = {}
var _layer_overs: Dictionary = {}
var _characters_root: Node2D = null
var _player_node: MapCharacterNode = null
var _event_nodes: Array[MapCharacterNode] = []
var _erased_event_scope_keys: Dictionary = {}
var _mark_block_texture: Texture2D = null
var _mark_allow_texture: Texture2D = null
var _autotile_anim_timer: float = 0.0
var _autotile_anim_frame: int = 0
var _has_animated_autotile: bool = false


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ensure_layers()
	_ensure_special_mark_textures()


func _process(delta: float) -> void:
	if not _has_animated_autotile:
		return
	_autotile_anim_timer += delta
	if _autotile_anim_timer >= AUTOTILE_ANIM_INTERVAL_SEC:
		_autotile_anim_timer -= AUTOTILE_ANIM_INTERVAL_SEC
		_autotile_anim_frame += 1
		for i in [1, 2, 3]:
			if _layer_bases.has(i):
				(_layer_bases[i] as MapLayerCanvas).set_autotile_anim_frame(_autotile_anim_frame)
			if _layer_overs.has(i):
				(_layer_overs[i] as MapLayerCanvas).set_autotile_anim_frame(_autotile_anim_frame)


func _ensure_special_mark_textures() -> void:
	if _mark_block_texture == null:
		_mark_block_texture = DatabaseStorage.load_texture_from_path(MapTilesetData.MARK_BLOCK_ICON_PATH)
	if _mark_allow_texture == null:
		_mark_allow_texture = DatabaseStorage.load_texture_from_path(MapTilesetData.MARK_ALLOW_ICON_PATH)


func _ensure_layers() -> void:
	if not _layer_bases.is_empty():
		return

	for i in [1, 2, 3]:
		var base := MapLayerCanvas.new()
		base.name = "Layer%dBase" % i
		base.z_index = i - 1
		add_child(base)
		_layer_bases[i] = base

	_characters_root = Node2D.new()
	_characters_root.name = "CharactersRoot"
	_characters_root.y_sort_enabled = true
	_characters_root.z_index = 3
	add_child(_characters_root)

	for i in [1, 2, 3]:
		var over := MapLayerCanvas.new()
		over.name = "Layer%dOver" % i
		over.z_index = 3 + i
		add_child(over)
		_layer_overs[i] = over


func load_map(p_map: MapData, p_tileset: MapTilesetData, spawn_characters: bool = true) -> void:
	_ensure_layers()
	_ensure_special_mark_textures()
	map_data = p_map
	tileset_data = p_tileset
	autotile_textures.clear()
	_has_animated_autotile = false
	_autotile_anim_timer = 0.0
	_autotile_anim_frame = 0
	if map_data != null:
		map_data.ensure_layer_sizes()
	if tileset_data != null:
		tileset_texture = tileset_data.load_texture()
		tileset_data.ensure_size_for_texture(tileset_texture)
		var ts_px := maxi(2, tileset_data.tile_size)
		for slot in range(MapTilesetData.AUTOTILE_COUNT):
			var tid := MapTilesetData.slot_to_autotile_id(slot)
			var auto_tex := tileset_data.load_autotile_texture(tid)
			if auto_tex != null:
				autotile_textures[tid] = auto_tex
				if int(auto_tex.get_width()) >= ts_px * 2:
					_has_animated_autotile = true
	else:
		tileset_texture = null

	refresh_tile_layers()
	if spawn_characters:
		rebuild_characters()
	else:
		clear_characters()


func refresh_tile_layers() -> void:
	_ensure_layers()
	_ensure_special_mark_textures()
	for i in [1, 2, 3]:
		var base: MapLayerCanvas = _layer_bases[i]
		var over: MapLayerCanvas = _layer_overs[i]
		base.configure(
			map_data,
			tileset_data,
			tileset_texture,
			i,
			false,
			autotile_textures,
			show_editor_special_tiles,
			_mark_block_texture,
			_mark_allow_texture,
			_autotile_anim_frame
		)
		over.configure(
			map_data,
			tileset_data,
			tileset_texture,
			i,
			true,
			autotile_textures,
			show_editor_special_tiles,
			_mark_block_texture,
			_mark_allow_texture,
			_autotile_anim_frame
		)


func set_layer_dimming(active_layer: int) -> void:
	## エディタ用: active_layer が 1..3 のとき他レイヤーをやや半透明にする。0 以下で全レイヤー通常表示。
	for i in [1, 2, 3]:
		var alpha := 1.0 if (active_layer <= 0 or active_layer == i) else 0.45
		(_layer_bases[i] as CanvasItem).modulate = Color(1, 1, 1, alpha)
		(_layer_overs[i] as CanvasItem).modulate = Color(1, 1, 1, alpha)


func clear_characters() -> void:
	if _characters_root != null:
		for child in _characters_root.get_children():
			child.queue_free()
	_player_node = null
	_event_nodes.clear()
	_erased_event_scope_keys.clear()


func resolve_default_player_walk_graphic(session: MapRuntimeSession = null) -> String:
	# 1. パーティ先頭メンバーのバトラーDB「歩行画像」を最優先参照
	if session != null:
		var leader_path := session.get_leader_walk_graphic_path()
		if not leader_path.is_empty():
			return leader_path
	# 2. 味方バトラーDB内で歩行画像が設定されている最初の味方バトラーを参照
	var bdb: BattlerDatabase = session.battler_db if (session != null and session.battler_db != null) else (DatabaseStorage.load_database(DatabaseStorage.BATTLER_DB_FILE) as BattlerDatabase)
	if bdb != null:
		for b: BattlerData in bdb.battlers:
			if b != null and b.is_ally and not b.walk_graphic_path.strip_edges().is_empty():
				return b.walk_graphic_path.strip_edges()
	# 3. いずれも未設定の旧データのみマップ側のフォールバックを参照
	if map_data != null:
		return map_data.player_charachip_path
	return ""


func rebuild_characters(
		session: MapRuntimeSession = null,
		preview_event_idx: int = -1,
		preview_page_idx: int = -1) -> void:
	clear_characters()
	if map_data == null:
		return

	_player_node = MapCharacterNode.new()
	_player_node.name = "Player"
	_characters_root.add_child(_player_node)
	var player_chip := resolve_default_player_walk_graphic(session)
	var start_pos := session.get_initial_player_start_pos(map_data) if session != null else map_data.player_start_pos
	_player_node.setup_character(
		start_pos,
		player_chip,
		MapEventData.Direction.DOWN,
		false,
		true,
		null
	)

	var mid := map_data.map_id if not map_data.map_id.is_empty() else "default_map"
	for i in range(map_data.events.size()):
		var ev: MapEventData = map_data.events[i]
		if ev == null:
			continue
		ev.ensure_pages_initialized()
		var ev_node := MapCharacterNode.new()
		ev_node.name = "Event_%s" % ev.event_id
		_characters_root.add_child(ev_node)
		ev_node.setup_character(
			ev.grid_pos,
			"",
			ev.direction,
			ev.through,
			false,
			ev
		)
		var active_p: MapEventPageData = null
		if session != null:
			var scope_key := MapRuntimeSession.build_event_scope_key(mid, ev.event_id)
			active_p = ev.resolve_active_page(session, scope_key)
		else:
			if i == preview_event_idx and preview_page_idx >= 0 and preview_page_idx < ev.pages.size():
				active_p = ev.pages[preview_page_idx]
			elif not ev.pages.is_empty():
				active_p = ev.pages[0]
		ev_node.apply_event_page(active_p, tileset_data, tileset_texture, false)
		_event_nodes.append(ev_node)


## セッション状態（フラグ・変数・アイテム・パーティ）の変化に合わせて全イベントページの出現状態を再評価する
func refresh_event_pages(session: MapRuntimeSession, map_id: String = "") -> void:
	if map_data == null:
		return
	var mid := map_id if not map_id.is_empty() else (map_data.map_id if not map_data.map_id.is_empty() else "default_map")
	for ev_node: MapCharacterNode in _event_nodes:
		if ev_node == null or ev_node.event_data == null:
			continue
		var ev := ev_node.event_data
		ev.ensure_pages_initialized()
		var scope_key := MapRuntimeSession.build_event_scope_key(mid, ev.event_id)
		if _erased_event_scope_keys.has(scope_key):
			if ev_node.active_page != null:
				ev_node.apply_event_page(null, tileset_data, tileset_texture, false)
			continue
		var next_page := ev.resolve_active_page(session, scope_key)
		var same_page := (next_page == ev_node.active_page)
		if not same_page:
			ev_node.apply_event_page(next_page, tileset_data, tileset_texture, false)


## 指定スコープキーのイベントを現在のマップ上で一時消去する（マップ再読込・移動で復元）
func erase_event_by_scope_key(scope_key: String) -> void:
	var clean_key := scope_key.strip_edges()
	if clean_key.is_empty():
		return
	_erased_event_scope_keys[clean_key] = true
	if map_data == null:
		return
	var mid := map_data.map_id if not map_data.map_id.is_empty() else "default_map"
	for ev_node: MapCharacterNode in _event_nodes:
		if ev_node == null or ev_node.event_data == null:
			continue
		if MapRuntimeSession.build_event_scope_key(mid, ev_node.event_data.event_id) == clean_key:
			ev_node.apply_event_page(null, tileset_data, tileset_texture, false)


func clear_erased_events() -> void:
	_erased_event_scope_keys.clear()


func get_player_node() -> MapCharacterNode:
	return _player_node


func get_event_nodes() -> Array[MapCharacterNode]:
	return _event_nodes


func can_character_move_to(mover: MapCharacterNode, next_pos: Vector2i) -> bool:
	if map_data == null:
		return false
	if not map_data.is_tile_passable(next_pos, tileset_data):
		return false

	# 基本的にプレイヤー・イベント間、およびイベント同士は互いにすり抜け不可
	if mover != null and mover.through:
		return true

	if _player_node != null and _player_node != mover and not _player_node.through:
		if _player_node.occupies_pos(next_pos):
			return false

	for ev_node: MapCharacterNode in _event_nodes:
		if ev_node == null or ev_node == mover or not ev_node.is_active_on_map or ev_node.through:
			continue
		if ev_node.occupies_pos(next_pos):
			return false

	return true


func try_move_character(mover: MapCharacterNode, dir: int) -> bool:
	if mover == null or mover.is_moving:
		return false
	mover.set_direction(dir)
	var next_pos := mover.grid_pos + MapCharacterNode.dir_to_vec(dir)
	if not can_character_move_to(mover, next_pos):
		return false
	mover.start_step_to(next_pos, dir)
	return true


func get_event_at(pos: Vector2i) -> MapCharacterNode:
	for ev_node: MapCharacterNode in _event_nodes:
		if ev_node != null and ev_node.is_active_on_map and ev_node.occupies_pos(pos):
			return ev_node
	return null


func get_events_at(pos: Vector2i) -> Array[MapCharacterNode]:
	var out: Array[MapCharacterNode] = []
	for ev_node: MapCharacterNode in _event_nodes:
		if ev_node != null and ev_node.is_active_on_map and ev_node.occupies_pos(pos):
			out.append(ev_node)
	return out


func get_touch_event_at(pos: Vector2i, allowed_triggers: Array[int]) -> MapCharacterNode:
	for ev_node: MapCharacterNode in _event_nodes:
		if ev_node == null or not ev_node.is_active_on_map:
			continue
		if not allowed_triggers.has(ev_node.get_effective_trigger()):
			continue
		if ev_node.occupies_pos(pos):
			return ev_node
	return null


## 決定キー起動可能なイベントを取得する（足元すり抜けイベント / 目の前 / カウンター越し、接触判定拡張範囲対応）。
func get_interactable_event(origin_pos: Vector2i, dir: int) -> MapCharacterNode:
	# 足元にすり抜け可能な決定キーイベントがあれば優先チェック
	for ev_here: MapCharacterNode in get_events_at(origin_pos):
		if ev_here.through and ev_here.get_effective_trigger() == MapEventPageData.Trigger.ACTION_BUTTON:
			return ev_here

	var dir_vec := MapCharacterNode.dir_to_vec(dir)
	var front_pos := origin_pos + dir_vec
	for ev_front: MapCharacterNode in get_events_at(front_pos):
		if ev_front.get_effective_trigger() == MapEventPageData.Trigger.ACTION_BUTTON:
			return ev_front

	if map_data != null and map_data.is_counter_tile_at(front_pos, tileset_data):
		for ev_over: MapCharacterNode in get_events_at(front_pos + dir_vec):
			if ev_over.get_effective_trigger() == MapEventPageData.Trigger.ACTION_BUTTON:
				return ev_over
	return null


static func list_charachip_paths(game_id: String = "") -> PackedStringArray:
	var gid := game_id if not game_id.is_empty() else DatabaseStorage.get_active_game_id()
	var dirs: Array[String] = [
		DatabaseStorage.get_user_charachip_dir(gid),
		DatabaseStorage.get_res_charachip_dir(gid),
		RTP_STANDARD_CHARACHIP_DIR,
		RTP_SYSTEM_CHARACHIP_DIR,
		CHARACHIP_DIR,
	]
	return _list_png_assets_from_dirs(dirs)


static func list_tileset_paths(game_id: String = "") -> PackedStringArray:
	var gid := game_id if not game_id.is_empty() else DatabaseStorage.get_active_game_id()
	var dirs: Array[String] = [
		DatabaseStorage.get_user_tileset_dir(gid),
		DatabaseStorage.get_res_tileset_dir(gid),
		RTP_STANDARD_TILESET_DIR,
		RTP_SYSTEM_TILESET_DIR,
		TILESET_DIR,
	]
	return _list_png_assets_from_dirs(dirs)


static func list_autotile_paths(game_id: String = "") -> PackedStringArray:
	var gid := game_id if not game_id.is_empty() else DatabaseStorage.get_active_game_id()
	var dirs: Array[String] = [
		DatabaseStorage.get_user_autotile_dir(gid),
		DatabaseStorage.get_res_autotile_dir(gid),
		RTP_STANDARD_AUTOTILE_DIR,
		RTP_SYSTEM_AUTOTILE_DIR,
		AUTOTILE_DIR,
	]
	return _list_png_assets_from_dirs(dirs)


static func format_asset_display_name(asset_path: String, game_id: String = "") -> String:
	if asset_path.is_empty():
		return "(未設定)"
	var gid := game_id if not game_id.is_empty() else DatabaseStorage.get_active_game_id()
	var base := asset_path.get_file().get_basename()
	var user_cc := DatabaseStorage.get_user_charachip_dir(gid)
	var user_ts := DatabaseStorage.get_user_tileset_dir(gid)
	var user_at := DatabaseStorage.get_user_autotile_dir(gid)
	var res_cc := DatabaseStorage.get_res_charachip_dir(gid)
	var res_ts := DatabaseStorage.get_res_tileset_dir(gid)
	var res_at := DatabaseStorage.get_res_autotile_dir(gid)
	if asset_path.begins_with(user_cc) or asset_path.begins_with(user_ts) or asset_path.begins_with(user_at):
		return "[%s] %s" % [gid, base]
	if asset_path.begins_with(res_cc) or asset_path.begins_with(res_ts) or asset_path.begins_with(res_at):
		return "[%s (res)] %s" % [gid, base]
	if asset_path.begins_with("res://resources/rtp/standard/"):
		return "[rtp/standard] %s" % base
	if asset_path.begins_with("res://resources/rtp/notprodact/"):
		return "[rtp/notprodact] %s" % base
	if asset_path.begins_with("res://resources/rtp/system/"):
		return "[rtp/system] %s" % base
	return "[外部] %s" % asset_path.get_file()


static func _list_png_assets_from_dirs(dir_paths: Array[String]) -> PackedStringArray:
	var out := PackedStringArray()
	var seen_paths := {}
	for dir_path: String in dir_paths:
		for full_path: String in _list_png_assets(dir_path):
			if not seen_paths.has(full_path):
				seen_paths[full_path] = true
				out.push_back(full_path)
	return out


static func _list_png_assets(dir_path: String) -> PackedStringArray:
	var seen := {}
	var normalized_dir := dir_path if dir_path.ends_with("/") else (dir_path + "/")
	var dir := DirAccess.open(normalized_dir)
	if dir != null:
		dir.list_dir_begin()
		var fname := dir.get_next()
		while not fname.is_empty():
			if not dir.current_is_dir():
				var clean := fname
				if clean.to_lower().ends_with(".png.import"):
					clean = clean.substr(0, clean.length() - ".import".length())
				if clean.to_lower().ends_with(".png"):
					seen[normalized_dir + clean] = true
			fname = dir.get_next()
		dir.list_dir_end()
	var out := PackedStringArray()
	for k in seen.keys():
		out.push_back(str(k))
	out.sort()
	return out
