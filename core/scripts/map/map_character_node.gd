extends Node2D
class_name MapCharacterNode

## マップ上のプレイヤー・イベントを表すキャラクターノード。
## 横3コマ×縦4方向（上から下・左・右・上）のキャラチップ規格に加え、
## 通常タイル（タイルID 0以上）のイベント描画、半歩ずらしオフセット、
## 拡張接触判定範囲およびページ別出現状態に対応する。

const SHEET_COLS := 3
const SHEET_ROWS := 4
const TILE_SIZE := 32
const STEP_SEQUENCE: Array[int] = [1, 2, 1, 0]

@export var is_player: bool = false
@export var is_follower: bool = false
@export var event_data: MapEventData = null
@export var through: bool = false
@export var move_speed_tiles: float = 4.5
@export var anim_interval_sec: float = 0.14

var grid_pos: Vector2i = Vector2i.ZERO
var target_grid_pos: Vector2i = Vector2i.ZERO
var direction: int = MapEventData.Direction.DOWN
var is_moving: bool = false

## イベントページ制御状態
var active_page: MapEventPageData = null
var is_active_on_map: bool = true
var graphic_type: int = MapEventPageData.GraphicType.CHARACHIP
var graphic_tile_id: int = -1
var offset_half_left: bool = false
var offset_half_up: bool = false
var hit_expand_left: int = 0
var hit_expand_right: int = 0
var hit_expand_up: int = 0
var hit_expand_down: int = 0
var opacity_value: int = 255
var _move_speed_override: int = -1
var _move_frequency_override: int = -1
var map_data_ref: MapData = null

var charachip_path: String:
	get:
		return _charachip_path

var _sprite: Sprite2D = null
var _move_progress: float = 0.0
var _move_from_px: Vector2 = Vector2.ZERO
var _move_to_px: Vector2 = Vector2.ZERO
var _logical_pos_px: Vector2 = Vector2.ZERO
var _loop_render_offset_px: Vector2 = Vector2.ZERO
var _loop_ghost_offsets: Array[Vector2] = []
var _anim_timer: float = 0.0
var _anim_seq_index: int = 0
var _is_walking_anim: bool = false
var _idle_reset_pending: bool = false
var _charachip_path: String = ""
var _base_sprite_pos: Vector2 = Vector2.ZERO

## キャラ移動完了時に発火（連続入力やAI更新用）
signal step_finished(character: MapCharacterNode)


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ensure_sprite()
	_apply_sprite_frame()


func _ensure_sprite() -> void:
	if _sprite != null:
		return
	_sprite = Sprite2D.new()
	_sprite.centered = false
	_sprite.hframes = SHEET_COLS
	_sprite.vframes = SHEET_ROWS
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_sprite)


func _get_visual_offset_px() -> Vector2:
	var ox := -float(TILE_SIZE) * 0.5 if offset_half_left else 0.0
	var oy := -float(TILE_SIZE) * 0.5 if offset_half_up else 0.0
	return Vector2(ox, oy)


func _update_sprite_position() -> void:
	if _sprite != null:
		_sprite.position = _base_sprite_pos + _get_visual_offset_px()
	if not _loop_ghost_offsets.is_empty():
		queue_redraw()


func _apply_visual_position() -> void:
	position = _logical_pos_px + _loop_render_offset_px


func get_logical_pixel_pos() -> Vector2:
	return _logical_pos_px


func set_loop_render_state(offset_px: Vector2, ghost_offsets: Array[Vector2] = []) -> void:
	var offset_changed := not _loop_render_offset_px.is_equal_approx(offset_px)
	var ghosts_changed := _loop_ghost_offsets.size() != ghost_offsets.size()
	if not ghosts_changed:
		for i in range(ghost_offsets.size()):
			if not _loop_ghost_offsets[i].is_equal_approx(ghost_offsets[i]):
				ghosts_changed = true
				break
	if offset_changed:
		_loop_render_offset_px = offset_px
		_apply_visual_position()
	if ghosts_changed:
		_loop_ghost_offsets = ghost_offsets
		queue_redraw()


func _draw() -> void:
	if _loop_ghost_offsets.is_empty() or _sprite == null or not _sprite.visible or _sprite.texture == null:
		return
	var tex := _sprite.texture
	var src_rect: Rect2
	if _sprite.region_enabled:
		src_rect = _sprite.region_rect
	else:
		var fw := float(tex.get_width()) / float(maxi(1, _sprite.hframes))
		var fh := float(tex.get_height()) / float(maxi(1, _sprite.vframes))
		var fc := _sprite.frame_coords
		src_rect = Rect2(float(fc.x) * fw, float(fc.y) * fh, fw, fh)
	var sp_pos := _sprite.position
	for ghost_off: Vector2 in _loop_ghost_offsets:
		draw_texture_rect_region(tex, Rect2(sp_pos + ghost_off, src_rect.size), src_rect)


## エフェクト再生用の頭上・中央・足元アンカー座標をキャンバス座標で返す（半歩ずらし・実スプライト高さ対応）。
func get_animation_anchor_canvas_pos(anchor_pos: int) -> Vector2:
	var vis_off := _get_visual_offset_px()
	var center_x := float(TILE_SIZE) * 0.5 + vis_off.x
	var feet_y := float(TILE_SIZE) + vis_off.y
	var sprite_h := float(TILE_SIZE)
	if _sprite != null and _sprite.texture != null:
		var vframes := maxi(1, _sprite.vframes)
		sprite_h = float(_sprite.texture.get_height()) / float(vframes)
	var head_y := feet_y - sprite_h
	var local_pos := Vector2(center_x, feet_y - sprite_h * 0.5)
	match anchor_pos:
		AnimationPartData.ANIM_ANCHOR_HEAD:
			local_pos.y = head_y
		AnimationPartData.ANIM_ANCHOR_FEET:
			local_pos.y = feet_y
	return get_global_transform_with_canvas() * local_pos


func setup_character(
		start_pos: Vector2i,
		chip_path: String,
		dir: int = MapEventData.Direction.DOWN,
		is_through: bool = false,
		player_flag: bool = false,
		ev_data: MapEventData = null) -> void:
	_ensure_sprite()
	is_player = player_flag
	event_data = ev_data
	through = is_through
	is_active_on_map = true
	offset_half_left = false
	offset_half_up = false
	hit_expand_left = 0
	hit_expand_right = 0
	hit_expand_up = 0
	hit_expand_down = 0
	opacity_value = 255
	modulate.a = 1.0
	_move_speed_override = -1
	_move_frequency_override = -1
	grid_pos = start_pos
	target_grid_pos = start_pos
	is_moving = false
	_move_progress = 0.0
	direction = clampi(dir, 0, SHEET_ROWS - 1)
	_logical_pos_px = Vector2(grid_pos.x * TILE_SIZE, grid_pos.y * TILE_SIZE)
	_apply_visual_position()
	set_charachip_path(chip_path)
	reset_to_idle_frame()


func clear_graphic() -> void:
	_ensure_sprite()
	graphic_type = MapEventPageData.GraphicType.NONE
	graphic_tile_id = -1
	_charachip_path = ""
	_sprite.texture = null
	_sprite.region_enabled = false
	_sprite.visible = false


func set_charachip_path(chip_path: String) -> void:
	_ensure_sprite()
	graphic_type = MapEventPageData.GraphicType.CHARACHIP
	graphic_tile_id = -1
	_charachip_path = chip_path
	var tex := DatabaseStorage.load_texture_from_path(chip_path)
	if tex == null:
		_sprite.texture = null
		_sprite.region_enabled = false
		_sprite.visible = false
		return

	_sprite.texture = tex
	_sprite.region_enabled = false
	_sprite.visible = true
	_sprite.hframes = SHEET_COLS
	_sprite.vframes = SHEET_ROWS
	# キャラチップは横3マス・縦4マスでサイズ可変（32x36, 32x40, 56x64等）のため、
	# タイル幅中央・タイル底辺（足元）揃えで配置する
	var frame_w := float(tex.get_width()) / float(SHEET_COLS)
	var frame_h := float(tex.get_height()) / float(SHEET_ROWS)
	_base_sprite_pos = Vector2((float(TILE_SIZE) - frame_w) * 0.5, float(TILE_SIZE) - frame_h)
	_update_sprite_position()
	_apply_sprite_frame()


## 通常タイル（タイルID 0以上）をイベントグラフィックとして設定・描画する
func set_tile_graphic(tileset_data: MapTilesetData, tileset_texture: Texture2D, tile_id: int) -> void:
	_ensure_sprite()
	graphic_type = MapEventPageData.GraphicType.TILE
	graphic_tile_id = maxi(0, tile_id)
	_charachip_path = ""

	var tex := tileset_texture
	if tex == null and tileset_data != null:
		tex = tileset_data.load_texture()
	if tex == null or tileset_data == null or tile_id < 0:
		_sprite.texture = null
		_sprite.region_enabled = false
		_sprite.visible = false
		return

	var ts := maxi(2, tileset_data.tile_size)
	var cols := maxi(1, tileset_data.columns)
	var rows := tileset_data.get_row_count(tex)
	var src_col := tile_id % cols
	var src_row := tile_id / cols
	if src_row >= rows:
		_sprite.texture = null
		_sprite.region_enabled = false
		_sprite.visible = false
		return

	_sprite.texture = tex
	_sprite.hframes = 1
	_sprite.vframes = 1
	_sprite.frame = 0
	_sprite.region_enabled = true
	_sprite.region_rect = Rect2(src_col * ts, src_row * ts, ts, ts)
	_sprite.visible = true
	_base_sprite_pos = Vector2((float(TILE_SIZE) - float(ts)) * 0.5, float(TILE_SIZE) - float(ts))
	_update_sprite_position()


## MapEventPageData を反映する（page == null なら出現条件未達として非表示・判定無効）
func apply_event_page(
		page: MapEventPageData,
		tileset_data: MapTilesetData,
		tileset_texture: Texture2D,
		preserve_direction: bool = false) -> void:
	active_page = page
	if page == null:
		is_active_on_map = false
		visible = false
		through = true
		_move_speed_override = -1
		_move_frequency_override = -1
		hit_expand_left = 0
		hit_expand_right = 0
		hit_expand_up = 0
		hit_expand_down = 0
		return

	is_active_on_map = true
	visible = true
	through = page.through
	_move_speed_override = -1
	_move_frequency_override = -1
	move_speed_tiles = MapEventPageData.move_speed_to_tiles_per_sec(page.move_speed)
	offset_half_left = page.offset_half_left
	offset_half_up = page.offset_half_up
	hit_expand_left = maxi(0, page.hit_expand_left)
	hit_expand_right = maxi(0, page.hit_expand_right)
	hit_expand_up = maxi(0, page.hit_expand_up)
	hit_expand_down = maxi(0, page.hit_expand_down)
	if not preserve_direction:
		direction = clampi(page.direction, 0, SHEET_ROWS - 1)

	match page.graphic_type:
		MapEventPageData.GraphicType.TILE:
			set_tile_graphic(tileset_data, tileset_texture, page.tile_id)
		MapEventPageData.GraphicType.NONE:
			clear_graphic()
		_:
			if page.charachip_path.strip_edges().is_empty():
				clear_graphic()
			else:
				set_charachip_path(page.charachip_path)
	_update_sprite_position()


func get_charachip_path() -> String:
	return _charachip_path


func set_direction(dir: int) -> void:
	direction = clampi(dir, 0, SHEET_ROWS - 1)
	_apply_sprite_frame()


func reset_to_idle_frame() -> void:
	_is_walking_anim = false
	_idle_reset_pending = false
	_anim_seq_index = 0
	_anim_timer = 0.0
	_apply_sprite_frame()


func get_effective_trigger() -> int:
	if active_page != null:
		return active_page.trigger
	return MapEventPageData.Trigger.ACTION_BUTTON


func get_effective_move_type() -> int:
	if active_page != null:
		return active_page.move_type
	if event_data != null:
		return event_data.move_type
	return MapEventData.MoveType.FIXED


func get_effective_move_speed() -> int:
	if _move_speed_override >= 1:
		return clampi(_move_speed_override, 1, 5)
	if active_page != null:
		return clampi(active_page.move_speed, 1, 5)
	return 3


func get_effective_move_frequency() -> int:
	if _move_frequency_override >= 1:
		return clampi(_move_frequency_override, 1, 5)
	if active_page != null:
		return clampi(active_page.move_frequency, 1, 5)
	return 3


func set_move_speed_level(level: int) -> void:
	var lv := clampi(level, 1, 5)
	_move_speed_override = lv
	move_speed_tiles = MapEventPageData.move_speed_to_tiles_per_sec(lv)


func set_move_frequency_level(level: int) -> void:
	_move_frequency_override = clampi(level, 1, 5)


func set_opacity_value(val: int) -> void:
	opacity_value = clampi(val, 0, 255)
	modulate.a = float(opacity_value) / 255.0


func _pos_in_expanded_area(base_pos: Vector2i, test_pos: Vector2i) -> bool:
	var diff: Vector2i
	if map_data_ref != null:
		var wrapped_test := map_data_ref.wrap_pos(test_pos)
		if not map_data_ref.is_in_bounds(wrapped_test):
			return false
		diff = map_data_ref.shortest_delta(map_data_ref.wrap_pos(base_pos), wrapped_test)
	else:
		diff = test_pos - base_pos
	return (
		diff.x >= -hit_expand_left
		and diff.x <= hit_expand_right
		and diff.y >= -hit_expand_up
		and diff.y <= hit_expand_down
	)


func get_hit_rect_tiles() -> Rect2i:
	return Rect2i(
		grid_pos.x - hit_expand_left,
		grid_pos.y - hit_expand_up,
		1 + hit_expand_left + hit_expand_right,
		1 + hit_expand_up + hit_expand_down
	)


func occupies_pos(pos: Vector2i) -> bool:
	if not is_active_on_map or is_follower:
		return false
	var test_pos := map_data_ref.wrap_pos(pos) if map_data_ref != null else pos
	if is_player:
		var cur_g := map_data_ref.wrap_pos(grid_pos) if map_data_ref != null else grid_pos
		var tgt_g := map_data_ref.wrap_pos(target_grid_pos) if map_data_ref != null else target_grid_pos
		return test_pos == cur_g or (is_moving and test_pos == tgt_g)
	if _pos_in_expanded_area(grid_pos, test_pos):
		return true
	if is_moving and _pos_in_expanded_area(target_grid_pos, test_pos):
		return true
	return false


## 途中補間をキャンセルし、指定グリッド座標・向きへ即座に配置する（場所移動直後の集合・再配置用）
func snap_to_grid_pos(pos: Vector2i, dir: int) -> void:
	grid_pos = pos
	target_grid_pos = pos
	is_moving = false
	_move_progress = 0.0
	direction = clampi(dir, 0, SHEET_ROWS - 1)
	_logical_pos_px = Vector2(grid_pos.x * TILE_SIZE, grid_pos.y * TILE_SIZE)
	_apply_visual_position()
	reset_to_idle_frame()


## 進行中の1マス移動を到達点へ確定完了させる（連続移動時のフレーム順序ズレ防止用）
func complete_current_step_immediately() -> void:
	if not is_moving:
		return
	grid_pos = target_grid_pos
	_logical_pos_px = Vector2(grid_pos.x * TILE_SIZE, grid_pos.y * TILE_SIZE)
	_apply_visual_position()
	is_moving = false
	_move_progress = 0.0
	_idle_reset_pending = true
	_apply_sprite_frame()


func start_step_to(next_pos: Vector2i, move_dir: int, keep_direction: bool = false) -> void:
	if not keep_direction:
		direction = clampi(move_dir, 0, SHEET_ROWS - 1)
	target_grid_pos = next_pos
	_move_from_px = Vector2(grid_pos.x * TILE_SIZE, grid_pos.y * TILE_SIZE)
	var step_vec := dir_to_vec(move_dir)
	if step_vec != Vector2i.ZERO and (next_pos - grid_pos) != step_vec:
		# ループ境界をまたぐ1マス移動：移動方向へ1マス先まで滑らかに補間し、完了時にラップ後座標へ着地させる
		_move_to_px = _move_from_px + Vector2(step_vec.x * TILE_SIZE, step_vec.y * TILE_SIZE)
	else:
		_move_to_px = Vector2(next_pos.x * TILE_SIZE, next_pos.y * TILE_SIZE)
	_logical_pos_px = _move_from_px
	_apply_visual_position()
	_move_progress = 0.0
	_idle_reset_pending = false

	if not _is_walking_anim:
		# 停止状態から歩き出す瞬間のみ 2(col 1) -> 3(col 2 / index 1) へ進める
		_is_walking_anim = true
		_anim_seq_index = 1
		_anim_timer = 0.0
	is_moving = true
	_apply_sprite_frame()


func _process(delta: float) -> void:
	if not is_moving:
		if _idle_reset_pending:
			reset_to_idle_frame()
		return

	var interval := maxf(0.01, anim_interval_sec)
	_anim_timer += delta
	while _anim_timer >= interval:
		_anim_timer -= interval
		_anim_seq_index = (_anim_seq_index + 1) % STEP_SEQUENCE.size()
		_apply_sprite_frame()

	_move_progress += delta * move_speed_tiles
	if _move_progress >= 1.0:
		grid_pos = target_grid_pos
		_logical_pos_px = Vector2(grid_pos.x * TILE_SIZE, grid_pos.y * TILE_SIZE)
		_apply_visual_position()
		is_moving = false
		_move_progress = 0.0
		step_finished.emit(self)
		# 同フレーム／次フレーム開始時の連続移動（連続入力・フォロワー追従・移動ルート等）では
		# 歩行アニメの位相を維持し、そのまま停止が確定した場合は次フレームで待機コマ(左から2番目)へ戻す
		if not is_moving:
			_idle_reset_pending = true
	else:
		_logical_pos_px = _move_from_px.lerp(_move_to_px, _move_progress)
		_apply_visual_position()


func _apply_sprite_frame() -> void:
	if _sprite == null or _sprite.texture == null:
		return
	if graphic_type != MapEventPageData.GraphicType.CHARACHIP:
		return
	var col: int = STEP_SEQUENCE[_anim_seq_index] if (is_moving or _is_walking_anim) else 1
	_sprite.frame_coords = Vector2i(col, direction)
	if not _loop_ghost_offsets.is_empty():
		queue_redraw()


static func dir_to_vec(dir: int) -> Vector2i:
	match dir:
		MapEventData.Direction.DOWN:
			return Vector2i(0, 1)
		MapEventData.Direction.LEFT:
			return Vector2i(-1, 0)
		MapEventData.Direction.RIGHT:
			return Vector2i(1, 0)
		MapEventData.Direction.UP:
			return Vector2i(0, -1)
	return Vector2i.ZERO


static func vec_to_dir(v: Vector2i) -> int:
	if abs(v.y) >= abs(v.x):
		return MapEventData.Direction.DOWN if v.y >= 0 else MapEventData.Direction.UP
	return MapEventData.Direction.RIGHT if v.x >= 0 else MapEventData.Direction.LEFT


## 反時計回りに90度回転した向きを返す（下→右→上→左→下）
static func turn_left_90(dir: int) -> int:
	match clampi(dir, 0, SHEET_ROWS - 1):
		MapEventData.Direction.DOWN:
			return MapEventData.Direction.RIGHT
		MapEventData.Direction.RIGHT:
			return MapEventData.Direction.UP
		MapEventData.Direction.UP:
			return MapEventData.Direction.LEFT
		MapEventData.Direction.LEFT:
			return MapEventData.Direction.DOWN
	return MapEventData.Direction.DOWN


## 時計回りに90度回転した向きを返す（下→左→上→右→下）
static func turn_right_90(dir: int) -> int:
	match clampi(dir, 0, SHEET_ROWS - 1):
		MapEventData.Direction.DOWN:
			return MapEventData.Direction.LEFT
		MapEventData.Direction.LEFT:
			return MapEventData.Direction.UP
		MapEventData.Direction.UP:
			return MapEventData.Direction.RIGHT
		MapEventData.Direction.RIGHT:
			return MapEventData.Direction.DOWN
	return MapEventData.Direction.DOWN


## 180度反転した向きを返す（下⇔上、左⇔右）
static func turn_180(dir: int) -> int:
	match clampi(dir, 0, SHEET_ROWS - 1):
		MapEventData.Direction.DOWN:
			return MapEventData.Direction.UP
		MapEventData.Direction.UP:
			return MapEventData.Direction.DOWN
		MapEventData.Direction.LEFT:
			return MapEventData.Direction.RIGHT
		MapEventData.Direction.RIGHT:
			return MapEventData.Direction.LEFT
	return MapEventData.Direction.DOWN
