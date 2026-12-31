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
const RTP_KEMOPLE_CHARACHIP_DIR := "res://resources/rtp/kemople/graphics/charachip/"
const RTP_SYSTEM_CHARACHIP_DIR := "res://resources/rtp/system/graphics/charachip/"
const RTP_SYSTEM_TILESET_DIR := "res://resources/rtp/system/graphics/tileset/"
const RTP_SYSTEM_AUTOTILE_DIR := "res://resources/rtp/system/graphics/autotile/"
const AUTOTILE_ANIM_INTERVAL_SEC := 0.35

var map_data: MapData = null
var tileset_data: MapTilesetData = null
var tileset_texture: Texture2D = null
var autotile_textures: Dictionary = {}
var show_editor_special_tiles: bool = false
var is_editor_preview: bool = false

var _layer_bases: Dictionary = {}
var _layer_overs: Dictionary = {}
var _panorama_sprites: Array[Sprite2D] = []
var _fog_sprites: Array[Sprite2D] = []
var _panorama_configs: Array[Dictionary] = []
var _fog_configs: Array[Dictionary] = []
var _panorama_offsets: Array[Vector2] = []
var _fog_offsets: Array[Vector2] = []
var _characters_root: Node2D = null
var _player_node: MapCharacterNode = null
var _ship_node: MapCharacterNode = null
var _airship_node: MapCharacterNode = null
var _active_vehicle: int = MapTilesetData.VehicleType.NONE
var _editor_system_db: GameSystemDatabase = null
var _follower_nodes: Array[MapCharacterNode] = []
var _leader_trail: Array[Dictionary] = [] # [{ "pos": Vector2i, "dir": int }] 0=リーダーの1歩前
var _followers_enabled: bool = false
var _player_transparent: bool = false
var _event_nodes: Array[MapCharacterNode] = []
var _erased_event_scope_keys: Dictionary = {}
var _active_move_routes: Dictionary = {} # MapCharacterNode -> Dictionary (移動ルートキュー実行状態)
var _mark_block_texture: Texture2D = null

signal move_route_finished(character: MapCharacterNode, wait_key: String)
var _mark_allow_texture: Texture2D = null
var _autotile_anim_timer: float = 0.0
var _autotile_anim_frame: int = 0
var _has_animated_autotile: bool = false
var _loop_rx_min: int = 0
var _loop_rx_max: int = 0
var _loop_ry_min: int = 0
var _loop_ry_max: int = 0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ensure_layers()
	_ensure_special_mark_textures()


func _process(delta: float) -> void:
	_update_backdrop_scroll(delta)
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


func _apply_backdrop_sprite_region(sp: Sprite2D, off: Vector2, map_px: Vector2) -> void:
	if sp == null:
		return
	var span_x := float(_loop_rx_max - _loop_rx_min + 1) * map_px.x
	var span_y := float(_loop_ry_max - _loop_ry_min + 1) * map_px.y
	var origin_x := float(_loop_rx_min) * map_px.x
	var origin_y := float(_loop_ry_min) * map_px.y
	sp.position = Vector2(origin_x, origin_y)
	sp.region_rect = Rect2(-off.x + origin_x, -off.y + origin_y, span_x, span_y)


func _update_backdrop_scroll(delta: float) -> void:
	var map_px := _get_map_pixel_size()
	for i in range(_panorama_sprites.size()):
		var sp := _panorama_sprites[i]
		if sp == null or not sp.visible or sp.texture == null or i >= _panorama_configs.size():
			continue
		var cfg := _panorama_configs[i]
		var sx := float(cfg.get("scroll_x", 0.0))
		var sy := float(cfg.get("scroll_y", 0.0))
		var off := _panorama_offsets[i]
		if not is_zero_approx(sx) or not is_zero_approx(sy):
			off += Vector2(sx, sy) * delta * 16.0
			var tw := maxf(1.0, float(sp.texture.get_width()))
			var th := maxf(1.0, float(sp.texture.get_height()))
			off.x = fposmod(off.x, tw)
			off.y = fposmod(off.y, th)
			_panorama_offsets[i] = off
		_apply_backdrop_sprite_region(sp, off, map_px)

	for i in range(_fog_sprites.size()):
		var sp := _fog_sprites[i]
		if sp == null or not sp.visible or sp.texture == null or i >= _fog_configs.size():
			continue
		var cfg := _fog_configs[i]
		var sx := float(cfg.get("scroll_x", 0.0))
		var sy := float(cfg.get("scroll_y", 0.0))
		var off := _fog_offsets[i]
		if not is_zero_approx(sx) or not is_zero_approx(sy):
			off += Vector2(sx, sy) * delta * 16.0
			var tw := maxf(1.0, float(sp.texture.get_width()))
			var th := maxf(1.0, float(sp.texture.get_height()))
			off.x = fposmod(off.x, tw)
			off.y = fposmod(off.y, th)
			_fog_offsets[i] = off
		_apply_backdrop_sprite_region(sp, off, map_px)


## カメラ位置とビューポート実サイズに応じて、ループマップのタイル・遠景/フォグ・キャラ描画オフセットを同期する。
func sync_loop_render_for_camera(camera_world_pos: Vector2, viewport_world_size: Vector2) -> void:
	var loop_h := (not is_editor_preview) and map_data != null and map_data.loop_horizontal
	var loop_v := (not is_editor_preview) and map_data != null and map_data.loop_vertical
	var map_px := _get_map_pixel_size()
	var ts := float(tileset_data.tile_size if tileset_data != null else 32)
	var vp_w := maxf(ts * 4.0, viewport_world_size.x)
	var vp_h := maxf(ts * 4.0, viewport_world_size.y)

	var rx_min := 0
	var rx_max := 0
	if loop_h and map_px.x > 0.0:
		var need_x := clampi(int(ceil((vp_w * 0.5 + ts * 2.0) / map_px.x)) + 1, 1, 8)
		rx_min = -need_x
		rx_max = need_x

	var ry_min := 0
	var ry_max := 0
	if loop_v and map_px.y > 0.0:
		var need_y := clampi(int(ceil((vp_h * 0.5 + ts * 2.0) / map_px.y)) + 1, 1, 8)
		ry_min = -need_y
		ry_max = need_y

	var bounds_changed := (rx_min != _loop_rx_min or rx_max != _loop_rx_max or ry_min != _loop_ry_min or ry_max != _loop_ry_max)
	if bounds_changed:
		_loop_rx_min = rx_min
		_loop_rx_max = rx_max
		_loop_ry_min = ry_min
		_loop_ry_max = ry_max
		for i in [1, 2, 3]:
			if _layer_bases.has(i):
				(_layer_bases[i] as MapLayerCanvas).set_loop_repeat_bounds(rx_min, rx_max, ry_min, ry_max)
			if _layer_overs.has(i):
				(_layer_overs[i] as MapLayerCanvas).set_loop_repeat_bounds(rx_min, rx_max, ry_min, ry_max)
		for i in range(_panorama_sprites.size()):
			if _panorama_sprites[i] != null and _panorama_sprites[i].visible and i < _panorama_offsets.size():
				_apply_backdrop_sprite_region(_panorama_sprites[i], _panorama_offsets[i], map_px)
		for i in range(_fog_sprites.size()):
			if _fog_sprites[i] != null and _fog_sprites[i].visible and i < _fog_offsets.size():
				_apply_backdrop_sprite_region(_fog_sprites[i], _fog_offsets[i], map_px)

	# プレイヤー以外のキャラクター（イベント・乗り物・フォロワー）をカメラ最近接のループコピー座標へ配置し、
	# 小さいループマップで同一キャラが画面内に複数回映る場合はゴースト描画オフセットを設定する
	var small_gx := 0
	if loop_h and map_px.x > 0.0 and map_px.x < vp_w + ts * 2.0:
		small_gx = clampi(int(ceil((vp_w + ts * 2.0) / map_px.x)), 1, 6)
	var small_gy := 0
	if loop_v and map_px.y > 0.0 and map_px.y < vp_h + ts * 2.0:
		small_gy = clampi(int(ceil((vp_h + ts * 2.0) / map_px.y)), 1, 6)

	var ghost_offsets: Array[Vector2] = []
	if small_gx > 0 or small_gy > 0:
		for gy in range(-small_gy, small_gy + 1):
			for gx in range(-small_gx, small_gx + 1):
				if gx == 0 and gy == 0:
					continue
				ghost_offsets.append(Vector2(float(gx) * map_px.x, float(gy) * map_px.y))

	if _player_node != null and is_instance_valid(_player_node):
		_player_node.set_loop_render_state(Vector2.ZERO, ghost_offsets)

	var wrapped_chars: Array[MapCharacterNode] = []
	for ev_node: MapCharacterNode in _event_nodes:
		wrapped_chars.append(ev_node)
	for f_node: MapCharacterNode in _follower_nodes:
		wrapped_chars.append(f_node)
	if _ship_node != null:
		wrapped_chars.append(_ship_node)
	if _airship_node != null:
		wrapped_chars.append(_airship_node)

	for ch: MapCharacterNode in wrapped_chars:
		if ch == null or not is_instance_valid(ch):
			continue
		if not loop_h and not loop_v:
			ch.set_loop_render_state(Vector2.ZERO, [])
			continue
		var lpos := ch.get_logical_pixel_pos()
		var ox := 0.0
		if loop_h and map_px.x > 0.0:
			ox = round((camera_world_pos.x - (lpos.x + ts * 0.5)) / map_px.x) * map_px.x
		var oy := 0.0
		if loop_v and map_px.y > 0.0:
			oy = round((camera_world_pos.y - (lpos.y + ts * 0.5)) / map_px.y) * map_px.y
		ch.set_loop_render_state(Vector2(ox, oy), ghost_offsets)


func _get_map_pixel_size() -> Vector2:
	var ts := tileset_data.tile_size if tileset_data != null else 32
	if map_data == null:
		return Vector2(20 * ts, 15 * ts)
	return Vector2(maxi(1, map_data.width) * ts, maxi(1, map_data.height) * ts)


func _ensure_special_mark_textures() -> void:
	if _mark_block_texture == null:
		_mark_block_texture = DatabaseStorage.load_texture_from_path(MapTilesetData.MARK_BLOCK_ICON_PATH)
	if _mark_allow_texture == null:
		_mark_allow_texture = DatabaseStorage.load_texture_from_path(MapTilesetData.MARK_ALLOW_ICON_PATH)


func _ensure_layers() -> void:
	if not _layer_bases.is_empty():
		return

	# 遠景レイヤー1〜5（タイル背面、1が最奥・5が手前）
	_panorama_sprites.clear()
	_panorama_configs.clear()
	_panorama_offsets.clear()
	for i in range(MapBackdropHelper.LAYER_COUNT):
		var sp := Sprite2D.new()
		sp.name = "PanoramaLayer%d" % (i + 1)
		sp.centered = false
		sp.region_enabled = true
		sp.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		sp.z_index = -6 + i
		sp.visible = false
		add_child(sp)
		_panorama_sprites.append(sp)
		_panorama_configs.append(MapBackdropHelper.create_default_layer_entry(false))
		_panorama_offsets.append(Vector2.ZERO)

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

	# フォグレイヤー1〜5（タイル・キャラクター・飛行船前面、1が奥・5が最前面）
	_fog_sprites.clear()
	_fog_configs.clear()
	_fog_offsets.clear()
	for i in range(MapBackdropHelper.LAYER_COUNT):
		var fg := Sprite2D.new()
		fg.name = "FogLayer%d" % (i + 1)
		fg.centered = false
		fg.region_enabled = true
		fg.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		fg.z_index = 12 + i
		fg.visible = false
		add_child(fg)
		_fog_sprites.append(fg)
		_fog_configs.append(MapBackdropHelper.create_default_layer_entry(true))
		_fog_offsets.append(Vector2.ZERO)


func set_is_editor_preview(enabled: bool) -> void:
	is_editor_preview = enabled
	sync_backdrop_from_map_and_session(null)


func apply_panorama_layer(layer_index: int, config: Dictionary) -> void:
	_ensure_layers()
	var idx := clampi(layer_index, 1, MapBackdropHelper.LAYER_COUNT) - 1
	var prev_path := str(_panorama_configs[idx].get("image_path", "")).strip_edges()
	var norm := MapBackdropHelper.normalize_layer_entry(config, false)
	var raw_path := str(norm.get("image_path", "")).strip_edges()
	if prev_path != raw_path:
		_panorama_offsets[idx] = Vector2.ZERO
	_panorama_configs[idx] = norm
	var sp := _panorama_sprites[idx]
	var resolved_path := MapBackdropHelper.resolve_image_path(raw_path, MapBackdropHelper.KIND_PANORAMA)
	var editor_ok := (not is_editor_preview) or bool(norm.get("editor_visible", true))
	if resolved_path.is_empty() or not editor_ok:
		sp.texture = null
		sp.visible = false
		return
	var tex := DatabaseStorage.load_texture_from_path(resolved_path)
	sp.texture = tex
	sp.visible = (tex != null)
	if tex != null:
		var map_px := _get_map_pixel_size()
		var off := _panorama_offsets[idx]
		_apply_backdrop_sprite_region(sp, off, map_px)


func apply_fog_layer(layer_index: int, config: Dictionary) -> void:
	_ensure_layers()
	var idx := clampi(layer_index, 1, MapBackdropHelper.LAYER_COUNT) - 1
	var prev_path := str(_fog_configs[idx].get("image_path", "")).strip_edges()
	var norm := MapBackdropHelper.normalize_layer_entry(config, true)
	var raw_path := str(norm.get("image_path", "")).strip_edges()
	if prev_path != raw_path:
		_fog_offsets[idx] = Vector2.ZERO
	_fog_configs[idx] = norm
	var sp := _fog_sprites[idx]
	var resolved_path := MapBackdropHelper.resolve_image_path(raw_path, MapBackdropHelper.KIND_FOG)
	var editor_ok := (not is_editor_preview) or bool(norm.get("editor_visible", true))
	if resolved_path.is_empty() or not editor_ok:
		sp.texture = null
		sp.material = null
		sp.visible = false
		return
	var tex := DatabaseStorage.load_texture_from_path(resolved_path)
	sp.texture = tex
	sp.material = MapBackdropHelper.create_blend_material(int(norm.get("blend_mode", MapBackdropHelper.BLEND_NORMAL)))
	sp.visible = (tex != null)
	if tex != null:
		var map_px := _get_map_pixel_size()
		var off := _fog_offsets[idx]
		_apply_backdrop_sprite_region(sp, off, map_px)


func sync_backdrop_from_map_and_session(session: MapRuntimeSession = null) -> void:
	_ensure_layers()
	if map_data != null:
		map_data.ensure_backdrop_layers()
	for layer_num in range(1, MapBackdropHelper.LAYER_COUNT + 1):
		var p_cfg: Dictionary
		var f_cfg: Dictionary
		if session != null and session.has_panorama_override(layer_num):
			p_cfg = session.get_panorama_override(layer_num)
		elif map_data != null:
			p_cfg = map_data.get_panorama_layer(layer_num)
		else:
			p_cfg = MapBackdropHelper.create_default_layer_entry(false)
		if session != null and session.has_fog_override(layer_num):
			f_cfg = session.get_fog_override(layer_num)
		elif map_data != null:
			f_cfg = map_data.get_fog_layer(layer_num)
		else:
			f_cfg = MapBackdropHelper.create_default_layer_entry(true)
		apply_panorama_layer(layer_num, p_cfg)
		apply_fog_layer(layer_num, f_cfg)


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

	_loop_rx_min = 0
	_loop_rx_max = 0
	_loop_ry_min = 0
	_loop_ry_max = 0
	refresh_tile_layers()
	for i in [1, 2, 3]:
		(_layer_bases[i] as MapLayerCanvas).set_loop_repeat_bounds(0, 0, 0, 0)
		(_layer_overs[i] as MapLayerCanvas).set_loop_repeat_bounds(0, 0, 0, 0)
	sync_backdrop_from_map_and_session(null)
	if spawn_characters:
		rebuild_characters()
	else:
		clear_characters()


## 現在ロード中のマップを維持したままタイルセットのみ差し替え、レイヤーとイベント表示を更新する。
func change_tileset(p_tileset: MapTilesetData) -> void:
	_ensure_layers()
	_ensure_special_mark_textures()
	tileset_data = p_tileset
	autotile_textures.clear()
	_has_animated_autotile = false
	_autotile_anim_timer = 0.0
	_autotile_anim_frame = 0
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
	for ev_node: MapCharacterNode in _event_nodes:
		if ev_node != null and ev_node.active_page != null:
			ev_node.apply_event_page(ev_node.active_page, tileset_data, tileset_texture, true)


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
	cancel_all_move_routes(true)
	if _characters_root != null:
		for child in _characters_root.get_children():
			child.queue_free()
	_player_node = null
	_ship_node = null
	_airship_node = null
	_active_vehicle = MapTilesetData.VehicleType.NONE
	_follower_nodes.clear()
	_leader_trail.clear()
	_event_nodes.clear()
	_erased_event_scope_keys.clear()


func get_active_vehicle_type() -> int:
	return _active_vehicle


func resolve_effective_player_walk_graphic(session: MapRuntimeSession = null) -> String:
	if session != null and session.current_vehicle != MapTilesetData.VehicleType.NONE:
		var vehicle_chip := session.get_vehicle_walk_graphic_path(session.current_vehicle)
		if not vehicle_chip.is_empty():
			return vehicle_chip
	return resolve_default_player_walk_graphic(session)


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
	_player_node.map_data_ref = map_data
	_characters_root.add_child(_player_node)
	var player_chip := resolve_effective_player_walk_graphic(session)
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
		ev_node.map_data_ref = map_data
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

	if session != null:
		sync_followers_from_session(session, true)
		sync_vehicles_from_session(session)
	elif _editor_system_db != null:
		sync_editor_vehicle_previews(_editor_system_db)


func _ensure_vehicle_node(vehicle_type: int) -> MapCharacterNode:
	if _characters_root == null:
		return null
	if vehicle_type == MapTilesetData.VehicleType.SHIP:
		if _ship_node == null or not is_instance_valid(_ship_node):
			_ship_node = MapCharacterNode.new()
			_ship_node.name = "Vehicle_Ship"
			_ship_node.map_data_ref = map_data
			_characters_root.add_child(_ship_node)
		return _ship_node
	if vehicle_type == MapTilesetData.VehicleType.AIRSHIP:
		if _airship_node == null or not is_instance_valid(_airship_node):
			_airship_node = MapCharacterNode.new()
			_airship_node.name = "Vehicle_Airship"
			_airship_node.map_data_ref = map_data
			_characters_root.add_child(_airship_node)
			# 飛行船停泊時はプレイヤーが同座標に重なった際、プレイヤーが手前に見えるよう先頭側に配置
			_characters_root.move_child(_airship_node, 0)
		return _airship_node
	return null


func _apply_player_vehicle_render_state(session: MapRuntimeSession) -> void:
	_active_vehicle = session.current_vehicle if session != null else MapTilesetData.VehicleType.NONE
	if _player_node == null or not is_instance_valid(_player_node):
		return
	var eff_chip := resolve_effective_player_walk_graphic(session)
	if not eff_chip.is_empty() and _player_node.get_charachip_path() != eff_chip:
		_player_node.set_charachip_path(eff_chip)
	# 飛行船状態のプレイヤーは ☆ タイル（Layer1..3Over: z_index=4..6）より手前に描画する
	if _active_vehicle == MapTilesetData.VehicleType.AIRSHIP:
		_player_node.z_as_relative = false
		_player_node.z_index = 10
	else:
		_player_node.z_as_relative = true
		_player_node.z_index = 0


## セッション状態に合わせて、停泊中の海上船・飛行船ノードおよびプレイヤーの乗り物描画状態を同期する。
## suppress_followers=true のときはフォロワー表示を一時抑止する（海上船の降船移動中に水タイルへ一瞬表示されるのを防ぐ）。
func sync_vehicles_from_session(session: MapRuntimeSession, suppress_followers: bool = false) -> void:
	_apply_player_vehicle_render_state(session)
	if suppress_followers:
		for f_node: MapCharacterNode in _follower_nodes:
			if f_node != null and is_instance_valid(f_node):
				f_node.visible = false
	else:
		_apply_followers_visibility()
	if _characters_root == null or map_data == null:
		return

	var mid := map_data.map_id
	for vtype: int in [MapTilesetData.VehicleType.SHIP, MapTilesetData.VehicleType.AIRSHIP]:
		var should_show: bool = (
			session != null
			and session.current_vehicle != vtype
			and session.is_vehicle_placed_on_map(vtype, mid)
		)
		var node := _ensure_vehicle_node(vtype)
		if node == null:
			continue
		if not should_show:
			node.is_active_on_map = false
			node.visible = false
			node.through = true
			continue
		var st := session.get_vehicle_state(vtype)
		var vx := clampi(int(st.get("x", 0)), 0, maxi(0, map_data.width - 1))
		var vy := clampi(int(st.get("y", 0)), 0, maxi(0, map_data.height - 1))
		var vdir := clampi(int(st.get("dir", MapEventData.Direction.DOWN)), 0, 3)
		var chip := session.get_vehicle_walk_graphic_path(vtype)
		var is_air: bool = (vtype == MapTilesetData.VehicleType.AIRSHIP)
		node.setup_character(Vector2i(vx, vy), chip, vdir, is_air, false, null)
		node.is_active_on_map = true
		node.visible = true
		if is_air:
			_characters_root.move_child(node, 0)


## マップエディタプレビュー用: システム設定の初期位置がこのマップと一致する場合に乗り物画像を表示する。
func sync_editor_vehicle_previews(system_db: GameSystemDatabase) -> void:
	_editor_system_db = system_db
	if _characters_root == null or map_data == null:
		return
	var mid := map_data.map_id.strip_edges()

	var specs: Array[Dictionary] = []
	if system_db != null:
		specs = [
			{
				"type": MapTilesetData.VehicleType.SHIP,
				"map_id": system_db.ship_start_map_id.strip_edges(),
				"x": int(system_db.ship_start_pos_x),
				"y": int(system_db.ship_start_pos_y),
				"chip": system_db.ship_walk_graphic_path.strip_edges(),
			},
			{
				"type": MapTilesetData.VehicleType.AIRSHIP,
				"map_id": system_db.airship_start_map_id.strip_edges(),
				"x": int(system_db.airship_start_pos_x),
				"y": int(system_db.airship_start_pos_y),
				"chip": system_db.airship_walk_graphic_path.strip_edges(),
			},
		]

	for sp: Dictionary in specs:
		var vtype := int(sp["type"])
		var smid := str(sp["map_id"])
		var sx := int(sp["x"])
		var sy := int(sp["y"])
		var chip := str(sp["chip"])
		var placed := (not smid.is_empty() and smid == mid and sx >= 0 and sy >= 0)
		var node := _ensure_vehicle_node(vtype)
		if node == null:
			continue
		if not placed:
			node.is_active_on_map = false
			node.visible = false
			continue
		var cx := clampi(sx, 0, maxi(0, map_data.width - 1))
		var cy := clampi(sy, 0, maxi(0, map_data.height - 1))
		node.setup_character(Vector2i(cx, cy), chip, MapEventData.Direction.DOWN, true, false, null)
		node.is_active_on_map = true
		node.visible = not chip.is_empty()


func get_vehicle_node(vehicle_type: int) -> MapCharacterNode:
	if vehicle_type == MapTilesetData.VehicleType.SHIP:
		return _ship_node
	if vehicle_type == MapTilesetData.VehicleType.AIRSHIP:
		return _airship_node
	return null


## 指定乗り物から target_pos へ降船（着陸）可能かを判定する。
func can_vehicle_disembark_to(vehicle_type: int, target_pos: Vector2i) -> bool:
	if map_data == null:
		return false
	var resolved_pos := map_data.wrap_pos(target_pos)
	if not map_data.is_in_bounds(resolved_pos):
		return false
	if not map_data.is_tile_landable_for_vehicle(resolved_pos, tileset_data, vehicle_type):
		return false
	for ev_node: MapCharacterNode in _event_nodes:
		if ev_node == null or not ev_node.is_active_on_map or ev_node.through:
			continue
		if ev_node.occupies_pos(resolved_pos):
			return false
	return true


## セッション状態（パーティ構成・並び替え・隊列歩行ON/OFF・透明状態）に合わせて
## 先頭プレイヤーおよび2人目以降の隊列メンバーを即時同期する。
## force_gather=true（場所移動・マップ切替・ロード直後）または OFF->ON 切替直後は
## 全後続メンバーを先頭キャラの座標へ集合・再配置してワープや壁めり込みを防止する。
func sync_followers_from_session(session: MapRuntimeSession, force_gather: bool = false) -> void:
	if _characters_root == null or _player_node == null:
		return
	var prev_enabled := _followers_enabled
	_followers_enabled = (session != null and session.followers_enabled)
	_player_transparent = (session != null and session.player_transparent)

	# リーダー（パーティ先頭または乗船中の乗り物）の歩行画像・透明状態を同期
	var leader_chip := resolve_effective_player_walk_graphic(session)
	if not leader_chip.is_empty() and _player_node.get_charachip_path() != leader_chip:
		_player_node.set_charachip_path(leader_chip)
	_player_node.visible = not _player_transparent

	var needed_followers := maxi(0, session.party.size() - 1) if session != null else 0
	var need_gather := force_gather or (not prev_enabled and _followers_enabled) or (not _followers_enabled)

	# 余剰フォロワーノードを破棄
	while _follower_nodes.size() > needed_followers:
		var old_node: MapCharacterNode = _follower_nodes.pop_back()
		if old_node != null and is_instance_valid(old_node):
			old_node.queue_free()

	# パーティが1人以下になった時点で古い移動履歴を破棄し、再加入時のワープを防止する
	if needed_followers == 0:
		_leader_trail.clear()

	# 不足フォロワーノードを生成（同一Y座標時にリーダーが最前面に見えるよう、プレイヤーより手前の子順へ配置）
	var newly_created_indices: Array[int] = []
	while _follower_nodes.size() < needed_followers:
		var f_idx := _follower_nodes.size()
		var f_node := MapCharacterNode.new()
		f_node.name = "Follower_%d" % (f_idx + 1)
		f_node.map_data_ref = map_data
		f_node.is_follower = true
		f_node.through = true
		f_node.move_speed_tiles = _player_node.move_speed_tiles
		_characters_root.add_child(f_node)
		# プレイヤーノードの直前（かつ後続ほどさらに前）に挿入し、集合時もリーダー > 2人目 > 3人目の描画順を保つ
		_characters_root.move_child(f_node, 0)
		f_node.setup_character(
			_player_node.grid_pos,
			"",
			_player_node.direction,
			true,
			false,
			null
		)
		f_node.is_follower = true
		_follower_nodes.append(f_node)
		newly_created_indices.append(f_idx)

	# メンバー増減・並び替えに合わせて各フォロワーの歩行画像を即時更新
	for i in range(_follower_nodes.size()):
		var f_node := _follower_nodes[i]
		if f_node == null or not is_instance_valid(f_node):
			continue
		f_node.move_speed_tiles = _player_node.move_speed_tiles
		var chip_path := session.get_member_walk_graphic_path(i + 1) if session != null else ""
		if chip_path.is_empty():
			if not f_node.get_charachip_path().is_empty():
				f_node.clear_graphic()
		elif f_node.get_charachip_path() != chip_path:
			f_node.set_charachip_path(chip_path)

	if need_gather:
		gather_followers_to_player()
	else:
		# 隊列ONのまま途中加入した新規フォロワーを、履歴の該当位置または直前メンバー位置へ安全配置
		for new_idx: int in newly_created_indices:
			if new_idx < 0 or new_idx >= _follower_nodes.size():
				continue
			var f_new := _follower_nodes[new_idx]
			if new_idx < _leader_trail.size():
				var tr: Dictionary = _leader_trail[new_idx]
				f_new.snap_to_grid_pos(tr["pos"] as Vector2i, int(tr["dir"]))
			elif new_idx > 0 and new_idx - 1 < _follower_nodes.size():
				var prev_f := _follower_nodes[new_idx - 1]
				f_new.snap_to_grid_pos(prev_f.grid_pos, prev_f.direction)
			else:
				f_new.snap_to_grid_pos(_player_node.grid_pos, _player_node.direction)

	_apply_followers_visibility()


## 全後続メンバーを先頭プレイヤーの現在座標・向きへ集合させ、移動履歴をリセットする
func gather_followers_to_player() -> void:
	_leader_trail.clear()
	if _player_node == null:
		return
	var p_pos := _player_node.grid_pos
	var p_dir := _player_node.direction
	for f_node: MapCharacterNode in _follower_nodes:
		if f_node == null or not is_instance_valid(f_node):
			continue
		f_node.snap_to_grid_pos(p_pos, p_dir)
	_apply_followers_visibility()


func _apply_followers_visibility() -> void:
	var show_followers := _followers_enabled and (not _player_transparent) and (_active_vehicle == MapTilesetData.VehicleType.NONE)
	for f_node: MapCharacterNode in _follower_nodes:
		if f_node == null or not is_instance_valid(f_node):
			continue
		f_node.visible = show_followers and (not f_node.get_charachip_path().is_empty())


## リーダーが有効な1マス移動を開始した直後に履歴を記録し、後続メンバーを1マス遅れで追従させる
func _record_leader_step_and_advance_followers(prev_leader_pos: Vector2i, move_dir: int) -> void:
	if not _followers_enabled or _follower_nodes.is_empty() or _active_vehicle != MapTilesetData.VehicleType.NONE:
		_leader_trail.clear()
		return

	_leader_trail.push_front({
		"pos": prev_leader_pos,
		"dir": clampi(move_dir, 0, MapCharacterNode.SHEET_ROWS - 1),
	})
	var max_trail := maxi(1, _follower_nodes.size() + 2)
	if _leader_trail.size() > max_trail:
		_leader_trail.resize(max_trail)

	for i in range(_follower_nodes.size()):
		var f_node := _follower_nodes[i]
		if f_node == null or not is_instance_valid(f_node):
			continue
		if i >= _leader_trail.size():
			continue
		var entry: Dictionary = _leader_trail[i]
		var dst_pos: Vector2i = entry["pos"] as Vector2i
		var dst_dir: int = int(entry["dir"])
		# 連続歩行でフレーム順序によりフォロワーの前ステップが未完了だった場合は即完了させてから次歩へ繋ぐ
		if f_node.is_moving:
			f_node.complete_current_step_immediately()
		if _player_node != null:
			f_node.move_speed_tiles = _player_node.move_speed_tiles
		var diff := map_data.shortest_delta(f_node.grid_pos, dst_pos) if map_data != null else (dst_pos - f_node.grid_pos)
		var manhattan: int = absi(diff.x) + absi(diff.y)
		if manhattan == 0:
			f_node.set_direction(dst_dir)
		elif manhattan == 1:
			var step_dir := MapCharacterNode.vec_to_dir(diff)
			f_node.start_step_to(dst_pos, step_dir)
		else:
			# 不自然な壁貫通補間（ワープ補間）を防止するため、非隣接時は履歴座標へ直接再配置
			f_node.snap_to_grid_pos(dst_pos, dst_dir)


func get_follower_nodes() -> Array[MapCharacterNode]:
	return _follower_nodes


func get_leader_trail() -> Array[Dictionary]:
	return _leader_trail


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
			cancel_move_route(ev_node, true)
			ev_node.apply_event_page(null, tileset_data, tileset_texture, false)


func clear_erased_events() -> void:
	_erased_event_scope_keys.clear()


func get_player_node() -> MapCharacterNode:
	return _player_node


func get_event_nodes() -> Array[MapCharacterNode]:
	return _event_nodes


## 現在のマップ上で指定マスに存在する有効イベントの数値IDを返す（見つからない・消去済みは 0）。
func get_event_numeric_id_at(pos: Vector2i) -> int:
	if map_data == null:
		return 0
	var wrapped := map_data.wrap_pos(pos)
	if not map_data.is_in_bounds(wrapped):
		return 0
	for i in range(_event_nodes.size()):
		var ev_node: MapCharacterNode = _event_nodes[i]
		if ev_node == null or ev_node.event_data == null or ev_node.active_page == null:
			continue
		if map_data.wrap_pos(ev_node.grid_pos) == wrapped:
			return MapData.parse_event_numeric_id(ev_node.event_data.event_id, i + 1)
	return 0


func find_event_node_by_id(event_id: String) -> MapCharacterNode:
	var clean := event_id.strip_edges()
	if clean.is_empty():
		return null
	for ev_node: MapCharacterNode in _event_nodes:
		if ev_node != null and ev_node.event_data != null and ev_node.event_data.event_id == clean:
			return ev_node
	return null


## 指定イベントノードを直接移動または他イベントと位置交換し、向きを適用する。
func set_event_location_or_swap(
	target_node: MapCharacterNode,
	mode: String,
	pos: Vector2i,
	swap_node: MapCharacterNode = null,
	dir: int = -1
) -> void:
	if target_node == null or map_data == null:
		return
	if mode == "swap":
		if swap_node == null or swap_node == target_node:
			return
		var a_pos := target_node.grid_pos
		var a_dir := target_node.direction
		var b_pos := swap_node.grid_pos
		var b_dir := swap_node.direction
		target_node.snap_to_grid_pos(b_pos, dir if dir >= 0 else a_dir)
		swap_node.snap_to_grid_pos(a_pos, b_dir)
		return
	var clamped := Vector2i(
		clampi(pos.x, 0, maxi(0, map_data.width - 1)),
		clampi(pos.y, 0, maxi(0, map_data.height - 1))
	)
	target_node.snap_to_grid_pos(clamped, dir if dir >= 0 else target_node.direction)


func can_character_move_to(mover: MapCharacterNode, next_pos: Vector2i) -> bool:
	if map_data == null:
		return false
	var target_pos := map_data.wrap_pos(next_pos)
	if not map_data.is_in_bounds(target_pos):
		return false
	var is_player_mover := (mover != null and mover == _player_node)
	var move_vehicle := _active_vehicle if is_player_mover else MapTilesetData.VehicleType.NONE
	if not map_data.is_tile_passable_for_vehicle(target_pos, tileset_data, move_vehicle):
		return false

	# 基本的にプレイヤー・イベント間、およびイベント同士は互いにすり抜け不可
	if mover != null and mover.through:
		return true

	# 飛行船で飛行中のプレイヤーは地上イベント・停泊中乗り物の上を自由に通過できる
	if is_player_mover and move_vehicle == MapTilesetData.VehicleType.AIRSHIP:
		return true

	if _player_node != null and _player_node != mover and not _player_node.through and _active_vehicle != MapTilesetData.VehicleType.AIRSHIP:
		if _player_node.occupies_pos(target_pos):
			return false

	# 停泊中のすり抜け不可乗り物（海上船）との衝突判定
	if _ship_node != null and is_instance_valid(_ship_node) and _ship_node != mover and _ship_node.is_active_on_map and not _ship_node.through:
		if _ship_node.occupies_pos(target_pos):
			return false

	for ev_node: MapCharacterNode in _event_nodes:
		if ev_node == null or ev_node == mover or not ev_node.is_active_on_map or ev_node.through:
			continue
		if ev_node.occupies_pos(target_pos):
			return false

	return true


func try_move_character(mover: MapCharacterNode, dir: int, keep_direction: bool = false) -> bool:
	if mover == null or mover.is_moving:
		return false
	if not keep_direction:
		mover.set_direction(dir)
	var prev_pos := mover.grid_pos
	var raw_next := prev_pos + MapCharacterNode.dir_to_vec(dir)
	var next_pos := map_data.wrap_pos(raw_next) if map_data != null else raw_next
	if not can_character_move_to(mover, next_pos):
		return false
	mover.start_step_to(next_pos, dir, keep_direction)
	if mover == _player_node:
		_record_leader_step_and_advance_followers(prev_pos, dir)
	return true


## 指定キャラクターに移動ルートキューを設定して実行を開始する。
## 既存の移動ルートが進行中ならキャンセル（待機通知を解放）して上書きする。
func start_move_route(
		character: MapCharacterNode,
		config: Dictionary,
		session: MapRuntimeSession = null,
		wait_key: String = "") -> bool:
	if character == null or not is_instance_valid(character):
		if not wait_key.is_empty():
			move_route_finished.emit(null, wait_key)
		return false
	cancel_move_route(character, true)
	var norm := MapEventCommand.normalize_move_route_command(config)
	var route: Array = norm.get("route", [])
	if route.is_empty() or not character.is_active_on_map:
		if not wait_key.is_empty():
			move_route_finished.emit(character, wait_key)
		return false
	_active_move_routes[character] = {
		"route": route,
		"index": 0,
		"repeat": bool(norm.get("repeat", false)),
		"skippable": bool(norm.get("skippable", false)),
		"wait_key": wait_key if not bool(norm.get("repeat", false)) else "",
		"session": session,
	}
	return true


func has_active_move_route(character: MapCharacterNode) -> bool:
	return character != null and _active_move_routes.has(character)


func cancel_move_route(character: MapCharacterNode, emit_finished: bool = true) -> void:
	if character == null or not _active_move_routes.has(character):
		return
	var state: Dictionary = _active_move_routes[character]
	_active_move_routes.erase(character)
	var wkey := str(state.get("wait_key", ""))
	if emit_finished and not wkey.is_empty():
		move_route_finished.emit(character, wkey)


func cancel_all_move_routes(emit_finished: bool = true) -> void:
	if _active_move_routes.is_empty():
		return
	var pending_keys: Array[Dictionary] = []
	for ch in _active_move_routes.keys():
		var st: Dictionary = _active_move_routes[ch]
		var wkey := str(st.get("wait_key", ""))
		if emit_finished and not wkey.is_empty():
			pending_keys.append({ "ch": ch, "wait_key": wkey })
	_active_move_routes.clear()
	for entry: Dictionary in pending_keys:
		var ch_node: MapCharacterNode = entry["ch"] as MapCharacterNode
		move_route_finished.emit(ch_node, str(entry["wait_key"]))


## 進行中の全移動ルートを1ティック進める（1フレームあたり各キャラ最大1ステップ処理し無限ループを防止）
func tick_move_routes(_delta: float, session: MapRuntimeSession = null) -> void:
	if _active_move_routes.is_empty():
		return
	var targets := _active_move_routes.keys()
	for raw_ch in targets:
		if not _active_move_routes.has(raw_ch):
			continue
		var ch: MapCharacterNode = raw_ch as MapCharacterNode
		if ch == null or not is_instance_valid(ch) or not ch.is_active_on_map:
			cancel_move_route(ch, true)
			continue
		if ch.is_moving:
			continue
		var state: Dictionary = _active_move_routes[ch]
		var route: Array = state.get("route", [])
		var idx: int = int(state.get("index", 0))
		var repeat: bool = bool(state.get("repeat", false))
		var skippable: bool = bool(state.get("skippable", false))
		var eff_session: MapRuntimeSession = session if session != null else (state.get("session", null) as MapRuntimeSession)

		if idx >= route.size():
			if repeat and not route.is_empty():
				idx = 0
				state["index"] = 0
			else:
				var done_key := str(state.get("wait_key", ""))
				_active_move_routes.erase(ch)
				move_route_finished.emit(ch, done_key)
				continue

		var step: Dictionary = route[idx] as Dictionary
		var succeeded := execute_move_route_step(ch, step, eff_session)
		if not is_instance_valid(ch) or not ch.is_active_on_map:
			cancel_move_route(ch, true)
			continue
		if succeeded or skippable:
			idx += 1
			if idx >= route.size():
				if repeat and not route.is_empty():
					state["index"] = 0
				elif ch.is_moving:
					# 最終ステップが移動中の場合、移動完了後に終了通知するためインデックスを末尾に保持
					state["index"] = route.size()
				else:
					var done_key := str(state.get("wait_key", ""))
					_active_move_routes.erase(ch)
					move_route_finished.emit(ch, done_key)
			else:
				state["index"] = idx


## プレイヤーに近づく／遠ざかるための優先移動方向（最大2方向: 主軸→副軸）を返す
func _resolve_toward_player_dirs(character: MapCharacterNode, away: bool) -> Array[int]:
	var dirs: Array[int] = []
	if character == null or _player_node == null or character == _player_node:
		return dirs
	var delta := map_data.shortest_delta(character.grid_pos, _player_node.grid_pos) if map_data != null else (_player_node.grid_pos - character.grid_pos)
	if delta == Vector2i.ZERO:
		return dirs
	var dx := delta.x
	var dy := delta.y
	if away:
		dx = -dx
		dy = -dy
	var horiz_dir := MapEventData.Direction.RIGHT if dx > 0 else MapEventData.Direction.LEFT
	var vert_dir := MapEventData.Direction.DOWN if dy > 0 else MapEventData.Direction.UP
	if absi(dx) > absi(dy):
		if dx != 0:
			dirs.append(horiz_dir)
		if dy != 0:
			dirs.append(vert_dir)
	else:
		if dy != 0:
			dirs.append(vert_dir)
		if dx != 0:
			dirs.append(horiz_dir)
	return dirs


## 移動ルート内の1ステップ（全26種）を実行し、成功（次ステップへ進める）なら true を返す
func execute_move_route_step(
		character: MapCharacterNode,
		step: Dictionary,
		session: MapRuntimeSession = null) -> bool:
	if character == null or not is_instance_valid(character):
		return true
	var code := str(step.get("code", "")).strip_edges()
	match code:
		"move_down":
			return try_move_character(character, MapEventData.Direction.DOWN, false)
		"move_left":
			return try_move_character(character, MapEventData.Direction.LEFT, false)
		"move_right":
			return try_move_character(character, MapEventData.Direction.RIGHT, false)
		"move_up":
			return try_move_character(character, MapEventData.Direction.UP, false)
		"move_random":
			return try_move_character(character, randi() % 4, false)
		"move_toward_player":
			if _player_node == null or character == _player_node:
				return true
			var t_dirs := _resolve_toward_player_dirs(character, false)
			if t_dirs.is_empty():
				return true
			for d: int in t_dirs:
				if try_move_character(character, d, false):
					return true
			character.set_direction(t_dirs[0])
			return false
		"move_away_from_player":
			if _player_node == null or character == _player_node:
				return true
			var a_dirs := _resolve_toward_player_dirs(character, true)
			if a_dirs.is_empty():
				var fallback_dirs: Array[int] = [0, 1, 2, 3]
				fallback_dirs.shuffle()
				for fd: int in fallback_dirs:
					if try_move_character(character, fd, false):
						return true
				return false
			for d: int in a_dirs:
				if try_move_character(character, d, false):
					return true
			character.set_direction(a_dirs[0])
			return false
		"move_forward":
			return try_move_character(character, character.direction, false)
		"move_backward":
			var back_dir := MapCharacterNode.turn_180(character.direction)
			return try_move_character(character, back_dir, true)
		"turn_down":
			character.set_direction(MapEventData.Direction.DOWN)
			return true
		"turn_left":
			character.set_direction(MapEventData.Direction.LEFT)
			return true
		"turn_right":
			character.set_direction(MapEventData.Direction.RIGHT)
			return true
		"turn_up":
			character.set_direction(MapEventData.Direction.UP)
			return true
		"turn_90_left":
			character.set_direction(MapCharacterNode.turn_left_90(character.direction))
			return true
		"turn_90_right":
			character.set_direction(MapCharacterNode.turn_right_90(character.direction))
			return true
		"turn_180":
			character.set_direction(MapCharacterNode.turn_180(character.direction))
			return true
		"turn_90_random":
			var r90 := MapCharacterNode.turn_left_90(character.direction) if (randi() % 2 == 0) else MapCharacterNode.turn_right_90(character.direction)
			character.set_direction(r90)
			return true
		"turn_random":
			character.set_direction(randi() % 4)
			return true
		"turn_toward_player":
			if _player_node != null and character != _player_node:
				var diff := map_data.shortest_delta(character.grid_pos, _player_node.grid_pos) if map_data != null else (_player_node.grid_pos - character.grid_pos)
				if diff != Vector2i.ZERO:
					character.set_direction(MapCharacterNode.vec_to_dir(diff))
			return true
		"turn_away_from_player":
			if _player_node != null and character != _player_node:
				var diff := map_data.shortest_delta(character.grid_pos, _player_node.grid_pos) if map_data != null else (_player_node.grid_pos - character.grid_pos)
				if diff != Vector2i.ZERO:
					character.set_direction(MapCharacterNode.turn_180(MapCharacterNode.vec_to_dir(diff)))
			return true
		"self_flag_on", "self_flag_off":
			if not character.is_player and character.event_data != null and session != null and map_data != null:
				var mid := map_data.map_id if not map_data.map_id.is_empty() else "default_map"
				var scope_key := MapRuntimeSession.build_event_scope_key(mid, character.event_data.event_id)
				var slot := clampi(int(step.get("slot", 1)), 1, 5)
				session.set_self_flag(scope_key, slot, code == "self_flag_on")
				refresh_event_pages(session, mid)
			return true
		"change_speed":
			var spd := clampi(int(step.get("speed", 3)), 1, 5)
			character.set_move_speed_level(spd)
			if character == _player_node:
				for f_node: MapCharacterNode in _follower_nodes:
					if f_node != null and is_instance_valid(f_node):
						f_node.move_speed_tiles = character.move_speed_tiles
			return true
		"change_frequency":
			var freq := clampi(int(step.get("frequency", 3)), 1, 5)
			character.set_move_frequency_level(freq)
			return true
		"change_opacity":
			var opa := clampi(int(step.get("opacity", 255)), 0, 255)
			character.set_opacity_value(opa)
			return true
		"play_se":
			var aid := str(step.get("audio_id", "")).strip_edges()
			if not aid.is_empty():
				AudioManager.play_se(aid, session.se_db if session != null else null)
			return true
	return true


func get_event_at(pos: Vector2i) -> MapCharacterNode:
	var target := map_data.wrap_pos(pos) if map_data != null else pos
	for ev_node: MapCharacterNode in _event_nodes:
		if ev_node != null and ev_node.is_active_on_map and ev_node.occupies_pos(target):
			return ev_node
	return null


func get_events_at(pos: Vector2i) -> Array[MapCharacterNode]:
	var target := map_data.wrap_pos(pos) if map_data != null else pos
	var out: Array[MapCharacterNode] = []
	for ev_node: MapCharacterNode in _event_nodes:
		if ev_node != null and ev_node.is_active_on_map and ev_node.occupies_pos(target):
			out.append(ev_node)
	return out


func get_touch_event_at(pos: Vector2i, allowed_triggers: Array[int]) -> MapCharacterNode:
	var target := map_data.wrap_pos(pos) if map_data != null else pos
	for ev_node: MapCharacterNode in _event_nodes:
		if ev_node == null or not ev_node.is_active_on_map:
			continue
		if not allowed_triggers.has(ev_node.get_effective_trigger()):
			continue
		if ev_node.occupies_pos(target):
			return ev_node
	return null


## 決定キー起動可能なイベントを取得する（足元すり抜けイベント / 目の前 / カウンター越し、接触判定拡張範囲対応）。
func get_interactable_event(origin_pos: Vector2i, dir: int) -> MapCharacterNode:
	var cur_pos := map_data.wrap_pos(origin_pos) if map_data != null else origin_pos
	# 足元にすり抜け可能な決定キーイベントがあれば優先チェック
	for ev_here: MapCharacterNode in get_events_at(cur_pos):
		if ev_here.through and ev_here.get_effective_trigger() == MapEventPageData.Trigger.ACTION_BUTTON:
			return ev_here

	var dir_vec := MapCharacterNode.dir_to_vec(dir)
	var front_pos := map_data.wrap_pos(cur_pos + dir_vec) if map_data != null else (cur_pos + dir_vec)
	for ev_front: MapCharacterNode in get_events_at(front_pos):
		if ev_front.get_effective_trigger() == MapEventPageData.Trigger.ACTION_BUTTON:
			return ev_front

	if map_data != null and map_data.is_counter_tile_at(front_pos, tileset_data):
		var over_pos := map_data.wrap_pos(front_pos + dir_vec)
		for ev_over: MapCharacterNode in get_events_at(over_pos):
			if ev_over.get_effective_trigger() == MapEventPageData.Trigger.ACTION_BUTTON:
				return ev_over
	return null


static func list_charachip_paths(game_id: String = "") -> PackedStringArray:
	var gid := game_id if not game_id.is_empty() else DatabaseStorage.get_active_game_id()
	var dirs: Array[String] = [
		DatabaseStorage.get_user_charachip_dir(gid),
		DatabaseStorage.get_res_charachip_dir(gid),
		RTP_STANDARD_CHARACHIP_DIR,
		RTP_KEMOPLE_CHARACHIP_DIR,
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
	if asset_path.begins_with("res://resources/rtp/kemople/"):
		return "[rtp/kemople] %s" % base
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
