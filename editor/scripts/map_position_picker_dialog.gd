extends AcceptDialog
class_name MapPositionPickerDialog

## イベントコマンド「場所移動」などの移動先座標を、実際のマップを見ながら
## クリック／タップで指定し、「確定」ボタンで決定するダイアログ。

signal position_confirmed(map_id: String, grid_pos: Vector2i)

const DRAG_PAN_THRESHOLD_PX := 12.0
const ZOOM_STEPS: Array[float] = [1.0, 1.5, 2.0]


## マップ座標ピッカー用のオーバーレイ描画ノード
class PickerOverlayNode extends Node2D:
	var map_data: MapData = null
	var tileset_data: MapTilesetData = null
	var show_grid: bool = true
	var show_passability: bool = false
	var selected_pos: Vector2i = Vector2i.ZERO
	var hover_pos: Vector2i = Vector2i(-1, -1)

	func _draw() -> void:
		if map_data == null:
			return
		var ts := tileset_data.tile_size if tileset_data != null else 32
		var w := map_data.width
		var h := map_data.height
		var font := ThemeDB.fallback_font

		# マップ外枠
		draw_rect(Rect2(0, 0, w * ts, h * ts), Color(0.75, 0.85, 1.0, 0.75), false, 1.5)

		if show_grid:
			var grid_col := Color(1.0, 1.0, 1.0, 0.18)
			for x in range(1, w):
				draw_line(Vector2(x * ts, 0), Vector2(x * ts, h * ts), grid_col, 1.0)
			for y in range(1, h):
				draw_line(Vector2(0, y * ts), Vector2(w * ts, y * ts), grid_col, 1.0)

		if show_passability and tileset_data != null and font != null:
			for y in range(h):
				for x in range(w):
					var pos := Vector2i(x, y)
					var eff := map_data.get_effective_passability(pos, tileset_data)
					var has_over := false
					for l in [1, 2, 3]:
						var tid := map_data.get_tile(l, pos)
						if (tid >= 0 or MapTilesetData.is_autotile_id(tid)) and tileset_data.get_passability(tid) == MapTilesetData.Passability.OVER:
							has_over = true
							break
					var sym := "✕"
					var col := Color(1.0, 0.42, 0.42)
					if eff >= 0:
						if eff == MapTilesetData.Passability.ALLOW and has_over:
							sym = "☆"
							col = Color(1.0, 0.92, 0.35)
						else:
							sym = MapTilesetData.get_passability_symbol(eff)
							col = TilesetPaletteControl._pass_color(eff)
					draw_string(font, Vector2(x * ts + 8, y * ts + 22), sym, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, col)

		# プレイヤー初期位置（参考表示）
		if map_data.is_in_bounds(map_data.player_start_pos):
			var p_rect := Rect2(map_data.player_start_pos.x * ts + 3, map_data.player_start_pos.y * ts + 3, ts - 6, ts - 6)
			draw_rect(p_rect, Color(0.35, 0.80, 1.0, 0.55), false, 1.5)
			if font != null:
				draw_string(font, p_rect.position + Vector2(2, 11), "P", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.35, 0.80, 1.0, 0.8))

		# 既存イベント位置（参考表示）
		for i in range(map_data.events.size()):
			var ev := map_data.events[i]
			if ev == null or not map_data.is_in_bounds(ev.grid_pos):
				continue
			var e_rect := Rect2(ev.grid_pos.x * ts + 4, ev.grid_pos.y * ts + 4, ts - 8, ts - 8)
			draw_rect(e_rect, Color(1.0, 0.62, 0.25, 0.65), false, 1.2)
			if font != null:
				draw_string(font, e_rect.position + Vector2(2, 20), "E%d" % (i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1.0, 0.72, 0.35, 0.85))

		# ホバー中のマス
		if map_data.is_in_bounds(hover_pos) and hover_pos != selected_pos:
			var h_rect := Rect2(hover_pos.x * ts + 1, hover_pos.y * ts + 1, ts - 2, ts - 2)
			draw_rect(h_rect, Color(1.0, 1.0, 1.0, 0.20), true)
			draw_rect(h_rect, Color(1.0, 1.0, 1.0, 0.75), false, 1.5)

		# 選択中の移動先座標マーカー
		if map_data.is_in_bounds(selected_pos):
			var sx := float(selected_pos.x * ts)
			var sy := float(selected_pos.y * ts)
			var outer_rect := Rect2(sx + 1, sy + 1, ts - 2, ts - 2)
			var inner_rect := Rect2(sx + 4, sy + 4, ts - 8, ts - 8)
			draw_rect(outer_rect, Color(0.20, 0.92, 1.0, 0.32), true)
			draw_rect(outer_rect, Color(1.0, 0.92, 0.20, 1.0), false, 2.5)
			draw_rect(inner_rect, Color(0.15, 0.95, 1.0, 0.95), false, 1.5)
			var cx := sx + float(ts) * 0.5
			var cy := sy + float(ts) * 0.5
			draw_line(Vector2(cx - 5, cy), Vector2(cx + 5, cy), Color(1.0, 1.0, 0.55, 0.95), 1.5)
			draw_line(Vector2(cx, cy - 5), Vector2(cx, cy + 5), Color(1.0, 1.0, 0.55, 0.95), 1.5)


var _root_vbox: VBoxContainer = null
var _map_label: Label = null
var _map_opt: OptionButton = null
var _zoom_btn: Button = null
var _center_btn: Button = null
var _pass_check: CheckBox = null
var _pan_mode_check: CheckBox = null
var _coord_label: Label = null
var _hint_label: Label = null
var _viewport_container: SubViewportContainer = null
var _sub_viewport: SubViewport = null
var _map_view: MapViewNode = null
var _overlay: PickerOverlayNode = null
var _camera: Camera2D = null

var _map_options: Array[Dictionary] = []
var _selected_map_id: String = ""
var _selected_pos: Vector2i = Vector2i.ZERO
var _map_data: MapData = null
var _tileset_data: MapTilesetData = null
var _context: Dictionary = {}
var _on_confirmed_callback: Callable = Callable()
var _is_rebuilding: bool = false
var _zoom_index: int = 1
var _current_zoom: float = 1.5
var _open_generation: int = 0
var _pending_initial_center: bool = false

var _is_panning: bool = false
var _last_pan_mouse: Vector2 = Vector2.ZERO
var _left_pressed: bool = false
var _left_press_pos: Vector2 = Vector2.ZERO
var _left_drag_panning: bool = false


func _init() -> void:
	title = "場所移動先をマップから指定"
	ok_button_text = "確定"
	min_size = Vector2i(780, 520)
	size = Vector2i(980, 600)


func _ready() -> void:
	add_cancel_button("キャンセル")
	_build_ui()
	confirmed.connect(_on_confirmed)
	canceled.connect(_on_closed)
	close_requested.connect(_on_closed)


func _build_ui() -> void:
	_root_vbox = VBoxContainer.new()
	_root_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_root_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root_vbox.add_theme_constant_override("separation", 6)
	add_child(_root_vbox)

	# ツールバー（初回表示前の折り返し縦膨張を防ぐため HBoxContainer を使用）
	var toolbar := HBoxContainer.new()
	toolbar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toolbar.add_theme_constant_override("separation", 6)
	_root_vbox.add_child(toolbar)

	_map_label = Label.new()
	_map_label.text = "移動先マップ:"
	toolbar.add_child(_map_label)

	_map_opt = OptionButton.new()
	_map_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_opt.custom_minimum_size = Vector2(180, 0)
	_map_opt.clip_text = true
	_map_opt.item_selected.connect(_on_map_opt_selected)
	toolbar.add_child(_map_opt)

	_zoom_btn = Button.new()
	_zoom_btn.text = "ズーム: 150%"
	_zoom_btn.pressed.connect(func() -> void:
		_zoom_index = (_zoom_index + 1) % ZOOM_STEPS.size()
		_set_zoom(ZOOM_STEPS[_zoom_index])
	)
	toolbar.add_child(_zoom_btn)

	_center_btn = Button.new()
	_center_btn.text = "選択マスへ移動"
	_center_btn.pressed.connect(_center_camera_on_selected)
	toolbar.add_child(_center_btn)

	_pass_check = CheckBox.new()
	_pass_check.text = "通行記号"
	_pass_check.tooltip_text = "タイルの通行判定記号 (○/✕/☆) を重ねて表示します"
	_pass_check.toggled.connect(func(pressed: bool) -> void:
		if _overlay != null:
			_overlay.show_passability = pressed
			_overlay.queue_redraw()
	)
	toolbar.add_child(_pass_check)

	_pan_mode_check = CheckBox.new()
	_pan_mode_check.text = "カメラ移動"
	_pan_mode_check.tooltip_text = "ONにすると左ドラッグ／指ドラッグで常にマップをスクロールします"
	toolbar.add_child(_pan_mode_check)

	# 座標表示＋操作案内
	var info_row := HBoxContainer.new()
	info_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_row.add_theme_constant_override("separation", 10)
	_root_vbox.add_child(info_row)

	_coord_label = Label.new()
	_coord_label.add_theme_font_size_override("font_size", 14)
	_coord_label.add_theme_color_override("font_color", Color(0.55, 0.92, 1.0))
	info_row.add_child(_coord_label)

	_hint_label = Label.new()
	_hint_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint_label.add_theme_font_size_override("font_size", 11)
	_hint_label.modulate = Color(0.76, 0.84, 0.94)
	_hint_label.text = "マスをクリック/タップして仮指定し、下の「確定」で決定（ドラッグで移動可）"
	_hint_label.tooltip_text = _hint_label.text
	_hint_label.clip_text = true
	_hint_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	info_row.add_child(_hint_label)

	# マップビューポート
	var vp_panel := PanelContainer.new()
	vp_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vp_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vp_panel.custom_minimum_size = Vector2(560, 340)
	_root_vbox.add_child(vp_panel)

	_viewport_container = SubViewportContainer.new()
	_viewport_container.stretch = true
	_viewport_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_viewport_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_viewport_container.gui_input.connect(_on_viewport_gui_input)
	_viewport_container.resized.connect(_on_viewport_container_resized)
	vp_panel.add_child(_viewport_container)

	_sub_viewport = SubViewport.new()
	_sub_viewport.handle_input_locally = false
	_sub_viewport.size = Vector2i(800, 440)
	_sub_viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_sub_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_viewport_container.add_child(_sub_viewport)

	_map_view = MapViewNode.new()
	_map_view.name = "PickerMapView"
	_map_view.show_editor_special_tiles = true
	_sub_viewport.add_child(_map_view)

	_overlay = PickerOverlayNode.new()
	_overlay.name = "PickerOverlay"
	_overlay.z_index = 20
	_sub_viewport.add_child(_overlay)

	_camera = Camera2D.new()
	_camera.name = "PickerCamera"
	_camera.enabled = true
	_camera.anchor_mode = Camera2D.ANCHOR_MODE_DRAG_CENTER
	_camera.position_smoothing_enabled = false
	_camera.zoom = Vector2(_current_zoom, _current_zoom)
	_sub_viewport.add_child(_camera)
	_camera.make_current()


## マップ座標指定ダイアログを開く。
## context には任意で current_map_id / current_map_data / current_tileset_data / tileset_db を渡せる。
func open_picker(
		initial_map_id: String,
		initial_pos: Vector2i,
		on_confirmed: Callable = Callable(),
		context: Dictionary = {}) -> void:
	_open_generation += 1
	var gen := _open_generation
	_context = context
	_on_confirmed_callback = on_confirmed
	title = str(context.get("dialog_title", "場所移動先をマップから指定"))
	if _map_label != null:
		_map_label.text = str(context.get("map_label", "移動先マップ:"))
	_selected_map_id = initial_map_id.strip_edges()
	_selected_pos = Vector2i(maxi(0, initial_pos.x), maxi(0, initial_pos.y))
	_pending_initial_center = true
	_is_panning = false
	_left_pressed = false
	_left_drag_panning = false
	if _pan_mode_check != null:
		_pan_mode_check.button_pressed = false

	# 先にダイアログを表示し、論理ビューポートサイズと SubViewportContainer の確定を開始する
	var ratio := 0.92 if (get_parent() is Window) else 0.86
	popup_centered_ratio(ratio)

	if _sub_viewport != null:
		_sub_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_rebuild_map_options()
	_load_selected_map()
	_sync_viewport_after_open(gen)


func _sync_viewport_after_open(gen: int) -> void:
	if get_tree() == null:
		return
	for step in range(2):
		await get_tree().process_frame
		if not visible or gen != _open_generation:
			return
		if _root_vbox != null:
			_root_vbox.queue_sort()
		_sync_sub_viewport_size()
		if _camera != null:
			_camera.enabled = true
			_camera.make_current()
			_camera.zoom = Vector2(_current_zoom, _current_zoom)
			_center_camera_on_selected()
			_camera.reset_smoothing()
			_camera.force_update_scroll()
		if _map_view != null:
			_map_view.refresh_tile_layers()
		if _overlay != null:
			_overlay.queue_redraw()
	_pending_initial_center = false


func _sync_sub_viewport_size() -> void:
	if _viewport_container == null or _sub_viewport == null:
		return
	var cs := _viewport_container.size
	if cs.x < 2.0 or cs.y < 2.0:
		return
	var target := Vector2i(int(round(cs.x)), int(round(cs.y)))
	if _sub_viewport.size != target:
		_sub_viewport.size = target


func _on_viewport_container_resized() -> void:
	if not visible:
		return
	_sync_sub_viewport_size()
	if _camera != null:
		_camera.make_current()
		if _pending_initial_center:
			_center_camera_on_selected()
		_camera.force_update_scroll()
	if _overlay != null:
		_overlay.queue_redraw()


func _rebuild_map_options() -> void:
	_is_rebuilding = true
	_map_options.clear()
	_map_opt.clear()

	if bool(_context.get("allow_same_map_option", true)):
		var cur_ctx_map := _context.get("current_map_data", null) as MapData
		var same_label := "(同一マップ内移動)"
		if cur_ctx_map != null and not cur_ctx_map.map_name.strip_edges().is_empty():
			same_label = "(同一マップ: %s)" % cur_ctx_map.map_name
		_map_options.append({ "id": "", "label": same_label })

	for me: Dictionary in DatabaseStorage.list_map_entries():
		var mid := str(me.get("map_id", ""))
		var mname := str(me.get("map_name", mid))
		_map_options.append({ "id": mid, "label": "%s [%s]" % [mname, mid] })

	if not bool(_context.get("allow_same_map_option", true)) and _selected_map_id.is_empty() and not _map_options.is_empty():
		_selected_map_id = str(_map_options[0]["id"])

	var has_cur := false
	for mo in _map_options:
		if str(mo["id"]) == _selected_map_id:
			has_cur = true
			break
	if not _selected_map_id.is_empty() and not has_cur:
		_map_options.append({ "id": _selected_map_id, "label": "(未登録マップ) %s" % _selected_map_id })

	var sel_idx := 0
	for i in range(_map_options.size()):
		_map_opt.add_item(str(_map_options[i]["label"]), i)
		if str(_map_options[i]["id"]) == _selected_map_id:
			sel_idx = i
	_map_opt.select(sel_idx)
	_is_rebuilding = false


func _on_map_opt_selected(idx: int) -> void:
	if _is_rebuilding or idx < 0 or idx >= _map_options.size():
		return
	_selected_map_id = str(_map_options[idx]["id"])
	_pending_initial_center = true
	_load_selected_map()
	_sync_viewport_after_open(_open_generation)


func _load_selected_map() -> void:
	var ctx_map := _context.get("current_map_data", null) as MapData
	var ctx_map_id := str(_context.get("current_map_id", "")).strip_edges()
	var ctx_ts := _context.get("current_tileset_data", null) as MapTilesetData
	var ctx_ts_db := _context.get("tileset_db", null) as TilesetDatabase

	var target_map: MapData = null
	var use_ctx_ts := false

	if _selected_map_id.is_empty():
		if ctx_map != null:
			target_map = ctx_map
			use_ctx_ts = true
		else:
			target_map = DatabaseStorage.load_map_by_id(DatabaseStorage.get_default_start_map_id(), true)
	else:
		if ctx_map != null and (ctx_map.map_id == _selected_map_id or ctx_map_id == _selected_map_id):
			target_map = ctx_map
			use_ctx_ts = true
		else:
			target_map = DatabaseStorage.load_map_by_id(_selected_map_id, true)

	if target_map == null:
		target_map = MapDefaultPreset.create_prototype_map()

	_map_data = target_map
	if use_ctx_ts and ctx_ts != null:
		_tileset_data = ctx_ts
	else:
		_tileset_data = DatabaseStorage.resolve_tileset_for_map(_map_data, ctx_ts_db)

	_selected_pos = Vector2i(
		clampi(_selected_pos.x, 0, maxi(0, _map_data.width - 1)),
		clampi(_selected_pos.y, 0, maxi(0, _map_data.height - 1))
	)

	if _map_view != null:
		_map_view.load_map(_map_data, _tileset_data, true)
	if _overlay != null:
		_overlay.map_data = _map_data
		_overlay.tileset_data = _tileset_data
		_overlay.selected_pos = _selected_pos
		_overlay.hover_pos = Vector2i(-1, -1)
		_overlay.queue_redraw()

	_center_camera_on_selected()
	_update_coord_label()


func _set_zoom(new_zoom: float) -> void:
	_current_zoom = clampf(new_zoom, 0.75, 3.0)
	if _camera != null:
		_camera.zoom = Vector2(_current_zoom, _current_zoom)
		_camera.force_update_scroll()
	if _zoom_btn != null:
		_zoom_btn.text = "ズーム: %d%%" % int(round(_current_zoom * 100.0))


func _center_camera_on_selected() -> void:
	if _camera == null or _map_data == null:
		return
	var ts := float(_tileset_data.tile_size if _tileset_data != null else 32)
	_camera.position = Vector2(
		(float(_selected_pos.x) + 0.5) * ts,
		(float(_selected_pos.y) + 0.5) * ts
	)
	_camera.force_update_scroll()


func _viewport_pos_to_tile(vp_pos: Vector2) -> Vector2i:
	if _viewport_container == null or _sub_viewport == null or _camera == null:
		return Vector2i(-1, -1)
	var container_size := _viewport_container.size
	var vp_size := Vector2(_sub_viewport.size)
	if container_size.x <= 0.0 or container_size.y <= 0.0 or vp_size.x <= 0.0 or vp_size.y <= 0.0:
		return Vector2i(-1, -1)
	var scaled_pos := Vector2(
		vp_pos.x * (vp_size.x / container_size.x),
		vp_pos.y * (vp_size.y / container_size.y)
	)
	var cam_center := _camera.get_screen_center_position()
	var world_pos := (scaled_pos - vp_size * 0.5) / _camera.zoom + cam_center
	var ts := _tileset_data.tile_size if _tileset_data != null else 32
	return Vector2i(floori(world_pos.x / float(ts)), floori(world_pos.y / float(ts)))


func _select_tile(tile_pos: Vector2i) -> void:
	if _map_data == null or not _map_data.is_in_bounds(tile_pos):
		return
	_selected_pos = tile_pos
	if _overlay != null:
		_overlay.selected_pos = _selected_pos
		_overlay.queue_redraw()
	_update_coord_label()


func _update_coord_label() -> void:
	if _coord_label == null:
		return
	if _map_data == null:
		_coord_label.text = "選択中: -"
		return
	var mname := _map_data.map_name if not _map_data.map_name.strip_edges().is_empty() else _map_data.map_id
	var passable := _map_data.is_tile_passable(_selected_pos, _tileset_data)
	var pass_txt := "通行: ○" if passable else "通行: ✕ (通行不可)"
	_coord_label.text = "選択中: %s  (%d, %d)  |  %s" % [mname, _selected_pos.x, _selected_pos.y, pass_txt]
	if passable:
		_coord_label.add_theme_color_override("font_color", Color(0.55, 0.95, 0.72))
	else:
		_coord_label.add_theme_color_override("font_color", Color(1.0, 0.58, 0.52))


func _on_viewport_gui_input(event: InputEvent) -> void:
	if _map_data == null:
		return

	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			_set_zoom(_current_zoom + 0.25)
			return
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			_set_zoom(_current_zoom - 0.25)
			return

		if event.button_index == MOUSE_BUTTON_MIDDLE or event.button_index == MOUSE_BUTTON_RIGHT:
			_is_panning = event.pressed
			_last_pan_mouse = event.position
			return

		if event.button_index == MOUSE_BUTTON_LEFT:
			if _pan_mode_check != null and _pan_mode_check.button_pressed:
				_is_panning = event.pressed
				_last_pan_mouse = event.position
				return
			if event.pressed:
				_left_pressed = true
				_left_press_pos = event.position
				_last_pan_mouse = event.position
				_left_drag_panning = false
			else:
				var was_click := _left_pressed and not _left_drag_panning
				_left_pressed = false
				_left_drag_panning = false
				if was_click:
					var tile_pos := _viewport_pos_to_tile(event.position)
					_select_tile(tile_pos)

	elif event is InputEventMouseMotion:
		if _is_panning:
			var delta_screen: Vector2 = event.position - _last_pan_mouse
			_last_pan_mouse = event.position
			if _camera != null:
				_camera.position -= delta_screen / _camera.zoom
				_camera.force_update_scroll()
			return

		if _left_pressed:
			if not _left_drag_panning and event.position.distance_to(_left_press_pos) >= DRAG_PAN_THRESHOLD_PX:
				_left_drag_panning = true
				_last_pan_mouse = event.position
			if _left_drag_panning:
				var delta_drag: Vector2 = event.position - _last_pan_mouse
				_last_pan_mouse = event.position
				if _camera != null:
					_camera.position -= delta_drag / _camera.zoom
					_camera.force_update_scroll()
				return

		var hover_tile := _viewport_pos_to_tile(event.position)
		if _overlay != null and _overlay.hover_pos != hover_tile:
			_overlay.hover_pos = hover_tile
			_overlay.queue_redraw()


func _on_closed() -> void:
	_pending_initial_center = false
	if _sub_viewport != null:
		_sub_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED


func _on_confirmed() -> void:
	_on_closed()
	position_confirmed.emit(_selected_map_id, _selected_pos)
	if _on_confirmed_callback.is_valid():
		_on_confirmed_callback.call(_selected_map_id, _selected_pos)
