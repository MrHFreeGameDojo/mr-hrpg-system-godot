extends VBoxContainer
class_name PagedSkillItemListView

## スキル／アイテム一覧の共通ページングUIコンポーネント。
## データ管理は C++ 側の MenuSkillItemListModel が担当し、本クラスは
## 36x36アイコン・X軸縮小1行テキスト・ページ送りバー・説明文エリア・
## 2段階クリック/タッチ選択およびキーボード/ゲームパッド操作を共通提供する。

signal entry_activated(global_idx: int, entry: Dictionary)
signal entry_rejected(global_idx: int, entry: Dictionary)
signal cursor_changed(slot_idx: int, global_idx: int, entry: Dictionary)
signal page_changed(page: int, total_pages: int)
signal back_requested()

const _IconGraphicHelper := preload("res://core/scripts/common/icon_graphic_helper.gd")
const _BattleFittedTextLabel := preload("res://core/scripts/battle/battle_fitted_text_label.gd")
const _PointerFocusGuard := preload("res://core/scripts/common/pointer_focus_guard.gd")
const _WindowSkinHelper := preload("res://core/scripts/common/window_skin_helper.gd")

const DEFAULT_ICON_SIZE := 36
const DEFAULT_SLOT_HEIGHT := 44

var columns: int = 2
var rows_per_page: int = 5
var show_back_button: bool = true
var slot_height: int = DEFAULT_SLOT_HEIGHT
var icon_size: int = DEFAULT_ICON_SIZE
var grid_h_separation: int = 6
var grid_v_separation: int = 4
var desc_min_height: int = 56
var show_desc_panel: bool = true
var empty_list_text: String = ""
var pad_empty_slots: bool = true
var top_focus_neighbor: Control = null
var activate_se_kind: String = "ok" # "ok" / "equip" / "none"

var model: MenuSkillItemListModel = MenuSkillItemListModel.new()
var icon_set_database: IconSetDatabase = null

var grid: GridContainer = null
var slot_buttons: Array[Button] = []
var nav_row: HBoxContainer = null
var back_btn: Button = null
var prev_btn: Button = null
var next_btn: Button = null
var page_label: Label = null
var desc_panel: PanelContainer = null
var desc_label: Label = null
var empty_label: Label = null

var _matched_font_size: int = 24
var _guard: _PointerFocusGuard = _PointerFocusGuard.new()
var _slot_style_normal: StyleBox = null
var _slot_style_selected: StyleBox = null
var _slot_style_disabled: StyleBox = null
var _slot_style_disabled_selected: StyleBox = null
var _slot_style_empty: StyleBox = null
var _is_built: bool = false


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 6)
	set_process_input(true)
	ensure_built()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	_guard.process_input_event(event)


func ensure_built() -> void:
	if _is_built:
		return
	_is_built = true

	_slot_style_normal = _WindowSkinHelper.create_selectable_stylebox(4.0, 4.0, 4.0, 4.0)
	_slot_style_selected = _WindowSkinHelper.create_cursor_stylebox(4.0, 4.0, 4.0, 4.0, "", false, Color.WHITE, true)
	_slot_style_disabled = _WindowSkinHelper.create_disabled_stylebox(4.0, 4.0, 4.0, 4.0)
	_slot_style_disabled_selected = _WindowSkinHelper.create_cursor_stylebox(4.0, 4.0, 4.0, 4.0, "", true)
	_slot_style_empty = _WindowSkinHelper.create_empty_button_stylebox(4.0, 4.0, 4.0, 4.0)

	var base_font := get_theme_font("font")
	if base_font == null:
		base_font = ThemeDB.fallback_font
	_matched_font_size = _BattleFittedTextLabel.resolve_font_size_for_height(base_font, float(icon_size), 14, 36)

	empty_label = Label.new()
	empty_label.name = "EmptyListLabel"
	empty_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	empty_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	empty_label.visible = false
	add_child(empty_label)

	# 1. グリッド／リスト本体
	grid = GridContainer.new()
	grid.name = "SkillItemGrid"
	grid.columns = maxi(1, columns)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", grid_h_separation)
	grid.add_theme_constant_override("v_separation", grid_v_separation)
	add_child(grid)

	# 2. ページ切り替えバー（戻る・前へ・ページ表示・次へ）
	nav_row = HBoxContainer.new()
	nav_row.name = "SkillItemPageBar"
	nav_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav_row.add_theme_constant_override("separation", 8)
	add_child(nav_row)

	back_btn = Button.new()
	back_btn.name = "BackButton"
	back_btn.text = "← 戻る"
	back_btn.visible = show_back_button
	back_btn.set_meta(&"system_se_kind", "none")
	_WindowSkinHelper.apply_runtime_button_style(back_btn, false, false, 10.0, 4.0, 10.0, 4.0)
	back_btn.pressed.connect(func() -> void:
		AudioManager.play_system_cancel()
		back_requested.emit()
	)
	nav_row.add_child(back_btn)

	prev_btn = Button.new()
	prev_btn.name = "PrevPageButton"
	prev_btn.text = "前へ"
	prev_btn.icon = _WindowSkinHelper.get_arrow_texture(_WindowSkinHelper.ArrowDirection.LEFT)
	prev_btn.expand_icon = true
	prev_btn.add_theme_constant_override("icon_max_width", int(float(_WindowSkinHelper.ARROW_SIZE) * _WindowSkinHelper.SKIN_RENDER_SCALE))
	prev_btn.custom_minimum_size = Vector2(0, 32)
	prev_btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	prev_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prev_btn.pressed.connect(func() -> void:
		change_page(-1)
	)
	nav_row.add_child(prev_btn)

	page_label = Label.new()
	page_label.name = "PageLabel"
	page_label.text = "1 / 1"
	page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	page_label.custom_minimum_size = Vector2(68, 0)
	nav_row.add_child(page_label)

	next_btn = Button.new()
	next_btn.name = "NextPageButton"
	next_btn.text = "次へ"
	next_btn.icon = _WindowSkinHelper.get_arrow_texture(_WindowSkinHelper.ArrowDirection.RIGHT)
	next_btn.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	next_btn.expand_icon = true
	next_btn.add_theme_constant_override("icon_max_width", int(float(_WindowSkinHelper.ARROW_SIZE) * _WindowSkinHelper.SKIN_RENDER_SCALE))
	next_btn.custom_minimum_size = Vector2(0, 32)
	next_btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	next_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	next_btn.pressed.connect(func() -> void:
		change_page(1)
	)
	nav_row.add_child(next_btn)

	# 3. 説明文エリア（ページ切り替えボタンの下）
	desc_panel = PanelContainer.new()
	desc_panel.name = "SkillItemDescPanel"
	desc_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	desc_panel.custom_minimum_size = Vector2(0, desc_min_height)
	desc_panel.visible = show_desc_panel
	_WindowSkinHelper.apply_window_style(desc_panel, 10.0, 8.0, 10.0, 8.0)
	add_child(desc_panel)

	desc_label = Label.new()
	desc_label.name = "SkillItemDescLabel"
	desc_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	desc_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_label.add_theme_font_size_override("font_size", 13)
	desc_label.add_theme_color_override("font_color", Color(0.88, 0.93, 1.0))
	desc_label.text = ""
	desc_panel.add_child(desc_label)

	_rebuild_slot_buttons()


func configure_layout(p_columns: int, p_rows_per_page: int, p_show_back_button: bool = true) -> void:
	columns = maxi(1, p_columns)
	rows_per_page = maxi(1, p_rows_per_page)
	show_back_button = p_show_back_button
	ensure_built()
	if grid != null:
		grid.columns = columns
	if back_btn != null:
		back_btn.visible = show_back_button
	var per_page := columns * rows_per_page
	model.set_items_per_page(per_page)
	if slot_buttons.size() != per_page:
		_rebuild_slot_buttons()
	render_page()


func set_rows_per_page(p_rows_per_page: int) -> void:
	var clamped_rows := maxi(1, p_rows_per_page)
	if rows_per_page == clamped_rows and slot_buttons.size() == columns * clamped_rows:
		return
	configure_layout(columns, clamped_rows, show_back_button)


func set_show_desc_panel(p_show: bool) -> void:
	show_desc_panel = p_show
	if desc_panel != null:
		desc_panel.visible = show_desc_panel


func set_top_focus_neighbor(p_ctrl: Control) -> void:
	top_focus_neighbor = p_ctrl
	if _is_built:
		_update_focus_neighbors(model.get_current_page_entry_count())


func set_icon_set_database(p_db: IconSetDatabase) -> void:
	icon_set_database = p_db


func set_model(p_model: MenuSkillItemListModel) -> void:
	if p_model == null:
		return
	model = p_model
	var per_page := maxi(1, columns * rows_per_page)
	model.set_items_per_page(per_page)
	render_page()


func set_entries(p_entries: Array[Dictionary], p_reset_nav: bool = false) -> void:
	ensure_built()
	var typed_entries: Array[Dictionary] = p_entries
	model.set_entries(typed_entries)
	if p_reset_nav:
		model.reset_navigation()
	render_page()


func reset_navigation() -> void:
	model.reset_navigation()
	_guard.reset()
	render_page()


func get_cursor_slot() -> int:
	return model.get_cursor_slot()


func get_current_page() -> int:
	return model.get_current_page()


func get_total_pages() -> int:
	return model.get_total_pages()


func get_current_page_entry_count() -> int:
	return model.get_current_page_entry_count()


func _rebuild_slot_buttons() -> void:
	if grid == null:
		return
	for ch in grid.get_children():
		grid.remove_child(ch)
		ch.queue_free()
	slot_buttons.clear()

	var per_page := maxi(1, columns * rows_per_page)
	model.set_items_per_page(per_page)

	for slot_idx in range(per_page):
		var btn := Button.new()
		btn.name = "SlotButton_%d" % slot_idx
		btn.set_meta(&"system_se_kind", "none")
		btn.set_meta(&"system_cursor_se", false)
		btn.custom_minimum_size = Vector2(0, slot_height)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.clip_contents = true
		btn.focus_mode = Control.FOCUS_ALL
		btn.text = ""
		btn.add_theme_stylebox_override("normal", _slot_style_normal)
		btn.add_theme_stylebox_override("hover", _slot_style_normal)
		btn.add_theme_stylebox_override("pressed", _slot_style_selected)
		btn.add_theme_stylebox_override("focus", _slot_style_selected)
		btn.add_theme_stylebox_override("disabled", _slot_style_empty)

		var margin := MarginContainer.new()
		margin.set_anchors_preset(Control.PRESET_FULL_RECT)
		margin.add_theme_constant_override("margin_left", 5)
		margin.add_theme_constant_override("margin_right", 6)
		margin.add_theme_constant_override("margin_top", 4)
		margin.add_theme_constant_override("margin_bottom", 4)
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(margin)

		var hb := HBoxContainer.new()
		hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
		hb.add_theme_constant_override("separation", 6)
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margin.add_child(hb)

		var icon_rect := TextureRect.new()
		icon_rect.name = "SlotIcon"
		icon_rect.custom_minimum_size = Vector2(icon_size, icon_size)
		icon_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(icon_rect)

		var text_ctrl := _BattleFittedTextLabel.new()
		text_ctrl.name = "SlotText"
		text_ctrl.custom_minimum_size = Vector2(0, icon_size)
		text_ctrl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_ctrl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		text_ctrl.font_size = _matched_font_size
		hb.add_child(text_ctrl)

		btn.set_meta("slot_index", slot_idx)
		btn.set_meta("icon_rect", icon_rect)
		btn.set_meta("text_ctrl", text_ctrl)
		btn.set_meta("display_text", "")
		btn.set_meta("can_use", false)

		var idx_copy := slot_idx
		_guard.bind_button(btn, idx_copy)
		btn.focus_entered.connect(func() -> void:
			if _guard.is_pointer_focus_blocked(idx_copy):
				return
			if idx_copy < model.get_current_page_entry_count():
				set_cursor_slot(idx_copy, false)
		)
		btn.pressed.connect(func() -> void:
			_on_slot_pressed(idx_copy)
		)

		grid.add_child(btn)
		slot_buttons.append(btn)


func change_page(delta: int) -> void:
	ensure_built()
	var focus_owner := get_viewport().gui_get_focus_owner() if get_viewport() != null else null
	var was_prev_focused := (prev_btn != null and focus_owner == prev_btn)
	var was_next_focused := (next_btn != null and focus_owner == next_btn)
	if not model.change_page(delta):
		return
	_guard.reset()
	render_page()
	if was_prev_focused:
		if prev_btn != null and not prev_btn.disabled:
			prev_btn.grab_focus()
		elif next_btn != null and not next_btn.disabled:
			next_btn.grab_focus()
		else:
			focus_first_or_current_slot()
	elif was_next_focused:
		if next_btn != null and not next_btn.disabled:
			next_btn.grab_focus()
		elif prev_btn != null and not prev_btn.disabled:
			prev_btn.grab_focus()
		else:
			focus_first_or_current_slot()
	page_changed.emit(model.get_current_page(), model.get_total_pages())


func render_page() -> void:
	ensure_built()
	var vp := get_viewport()
	var prev_focus_owner: Control = vp.gui_get_focus_owner() if vp != null else null
	var had_slot_focus := is_slot_button_focused(prev_focus_owner)
	model.clamp_page_and_cursor()
	var total_count := model.get_total_count()
	var page_count := model.get_current_page_entry_count()
	var per_page := slot_buttons.size()

	var show_empty_msg := (total_count == 0 and not empty_list_text.is_empty())
	if empty_label != null:
		empty_label.text = empty_list_text
		empty_label.visible = show_empty_msg
	if grid != null:
		grid.visible = not show_empty_msg

	for slot_idx in range(per_page):
		var btn := slot_buttons[slot_idx]
		var icon_rect := btn.get_meta("icon_rect") as TextureRect
		var text_ctrl := btn.get_meta("text_ctrl") as _BattleFittedTextLabel
		if slot_idx < page_count:
			var entry: Dictionary = model.get_entry_at_slot(slot_idx)
			var can_use := bool(entry.get("can_use", true))
			var is_dimmed := bool(entry.get("dimmed", false))
			var visually_enabled := can_use and not is_dimmed
			var label_text := str(entry.get("label_text", ""))
			var icon_tex: Texture2D = _resolve_entry_icon(entry)

			btn.visible = true
			btn.disabled = false
			btn.focus_mode = Control.FOCUS_ALL
			btn.set_meta("display_text", label_text)
			btn.set_meta("can_use", can_use)
			btn.set_meta("visually_enabled", visually_enabled)
			btn.tooltip_text = str(entry.get("description", ""))

			if icon_rect != null:
				icon_rect.texture = icon_tex
				icon_rect.modulate = Color(1, 1, 1, 1) if visually_enabled else Color(0.55, 0.55, 0.62, 0.65)
			if text_ctrl != null:
				text_ctrl.font_size = _matched_font_size
				text_ctrl.font_color = Color(0.95, 0.97, 1.0, 1.0) if visually_enabled else Color(0.58, 0.62, 0.70, 0.85)
				text_ctrl.text = label_text
		else:
			btn.visible = pad_empty_slots
			btn.disabled = true
			btn.focus_mode = Control.FOCUS_NONE
			btn.set_meta("display_text", "")
			btn.set_meta("can_use", false)
			btn.set_meta("visually_enabled", false)
			btn.tooltip_text = ""
			if icon_rect != null:
				icon_rect.texture = null
			if text_ctrl != null:
				text_ctrl.text = ""

	if prev_btn != null:
		prev_btn.disabled = not model.can_go_prev_page()
		_WindowSkinHelper.apply_runtime_button_style(prev_btn, false, prev_btn.disabled, 8.0, 4.0, 8.0, 4.0)
	if next_btn != null:
		next_btn.disabled = not model.can_go_next_page()
		_WindowSkinHelper.apply_runtime_button_style(next_btn, false, next_btn.disabled, 8.0, 4.0, 8.0, 4.0)
	if page_label != null:
		page_label.text = model.get_page_label_text()
	if back_btn != null:
		back_btn.visible = show_back_button

	_update_focus_neighbors(page_count)
	update_selection_visuals()
	if had_slot_focus:
		var cur_focus: Control = vp.gui_get_focus_owner() if vp != null else null
		if page_count > 0:
			var cur_slot := model.get_cursor_slot()
			var target_slot := cur_slot if (cur_slot >= 0 and cur_slot < page_count) else 0
			var target_btn := slot_buttons[target_slot] if target_slot < slot_buttons.size() else null
			if target_btn != null and (cur_focus == null or cur_focus != target_btn or prev_focus_owner.disabled or prev_focus_owner.focus_mode == Control.FOCUS_NONE):
				set_cursor_slot(target_slot, true)
		else:
			for fallback_btn: Button in [back_btn, prev_btn, next_btn]:
				if fallback_btn != null and fallback_btn.visible and not fallback_btn.disabled:
					fallback_btn.grab_focus()
					break


func _resolve_entry_icon(entry: Dictionary) -> Texture2D:
	var direct_icon := entry.get("icon", null) as Texture2D
	if direct_icon != null:
		return direct_icon
	if icon_set_database == null:
		return null
	var skill := entry.get("skill", null) as Object
	if skill != null:
		return _IconGraphicHelper.get_icon_atlas_for_data(icon_set_database, skill)
	var set_id := int(entry.get("icon_set_id", -1))
	var pat_idx := int(entry.get("icon_pattern_index", 0))
	if set_id < 0:
		return null
	return _IconGraphicHelper.get_icon_atlas_texture(icon_set_database, set_id, pat_idx)


func _update_focus_neighbors(page_count: int) -> void:
	var nav_target: Control = null
	if prev_btn != null and not prev_btn.disabled:
		nav_target = prev_btn
	elif next_btn != null and not next_btn.disabled:
		nav_target = next_btn
	elif back_btn != null and back_btn.visible and not back_btn.disabled:
		nav_target = back_btn

	var cols := maxi(1, columns)
	for slot_idx in range(slot_buttons.size()):
		var btn := slot_buttons[slot_idx]
		if slot_idx >= page_count:
			btn.focus_neighbor_top = NodePath()
			btn.focus_neighbor_bottom = NodePath()
			btn.focus_neighbor_left = NodePath()
			btn.focus_neighbor_right = NodePath()
			continue

		var col := slot_idx % cols
		var up_idx := slot_idx - cols
		if up_idx >= 0:
			btn.focus_neighbor_top = btn.get_path_to(slot_buttons[up_idx])
		elif top_focus_neighbor != null and is_instance_valid(top_focus_neighbor) and top_focus_neighbor.is_inside_tree():
			btn.focus_neighbor_top = btn.get_path_to(top_focus_neighbor)
		else:
			btn.focus_neighbor_top = NodePath()

		var down_idx := slot_idx + cols
		if down_idx < page_count:
			btn.focus_neighbor_bottom = btn.get_path_to(slot_buttons[down_idx])
		elif nav_target != null:
			btn.focus_neighbor_bottom = btn.get_path_to(nav_target)
		else:
			btn.focus_neighbor_bottom = NodePath()

		if cols > 1:
			btn.focus_neighbor_left = btn.get_path_to(slot_buttons[slot_idx - 1]) if col > 0 else NodePath()
			if col + 1 < cols and slot_idx + 1 < page_count:
				btn.focus_neighbor_right = btn.get_path_to(slot_buttons[slot_idx + 1])
			else:
				btn.focus_neighbor_right = btn.get_path_to(btn)
		else:
			btn.focus_neighbor_left = NodePath()
			btn.focus_neighbor_right = NodePath()

	var enabled_nav: Array[Button] = []
	for nav_btn: Button in [back_btn, prev_btn, next_btn]:
		if nav_btn != null and nav_btn.visible and not nav_btn.disabled:
			enabled_nav.append(nav_btn)

	for i in range(enabled_nav.size()):
		var nav_btn := enabled_nav[i]
		nav_btn.focus_neighbor_top = nav_btn.get_path_to(slot_buttons[page_count - 1]) if page_count > 0 else nav_btn.get_path_to(nav_btn)
		nav_btn.focus_neighbor_bottom = nav_btn.get_path_to(nav_btn)
		nav_btn.focus_neighbor_left = nav_btn.get_path_to(enabled_nav[i - 1]) if i > 0 else nav_btn.get_path_to(nav_btn)
		nav_btn.focus_neighbor_right = nav_btn.get_path_to(enabled_nav[i + 1]) if i + 1 < enabled_nav.size() else nav_btn.get_path_to(nav_btn)

	for nav_btn: Button in [back_btn, prev_btn, next_btn]:
		if nav_btn != null and (not nav_btn.visible or nav_btn.disabled):
			nav_btn.focus_neighbor_top = NodePath()
			nav_btn.focus_neighbor_bottom = NodePath()
			nav_btn.focus_neighbor_left = NodePath()
			nav_btn.focus_neighbor_right = NodePath()


func set_cursor_slot(slot_idx: int, grab_btn_focus: bool = true) -> void:
	ensure_built()
	var prev_slot := model.get_cursor_slot()
	var page_count := model.get_current_page_entry_count()
	if slot_idx < 0 or slot_idx >= page_count:
		model.set_cursor_slot(-1)
	else:
		model.set_cursor_slot(slot_idx)
		if grab_btn_focus and slot_idx < slot_buttons.size():
			slot_buttons[slot_idx].grab_focus()
	update_selection_visuals()
	var cur := model.get_cursor_slot()
	if cur >= 0 and cur != prev_slot and prev_slot >= 0:
		AudioManager.play_system_cursor()
	cursor_changed.emit(cur, model.get_selected_global_index(), model.get_selected_entry())


func focus_first_or_current_slot() -> bool:
	var page_count := model.get_current_page_entry_count()
	if page_count <= 0:
		return false
	var target := model.get_cursor_slot()
	if target < 0 or target >= page_count:
		target = 0
	set_cursor_slot(target, true)
	return true


func update_selection_visuals() -> void:
	var page_count := model.get_current_page_entry_count()
	var cur_slot := model.get_cursor_slot()
	for slot_idx in range(slot_buttons.size()):
		var btn := slot_buttons[slot_idx]
		if slot_idx >= page_count:
			btn.add_theme_stylebox_override("normal", _slot_style_empty)
			btn.add_theme_stylebox_override("hover", _slot_style_empty)
			continue
		var visually_enabled := bool(btn.get_meta("visually_enabled", bool(btn.get_meta("can_use", true))))
		var is_cur := (slot_idx == cur_slot)
		var st: StyleBox = _slot_style_normal
		var focus_st: StyleBox = _slot_style_selected if visually_enabled else _slot_style_disabled_selected
		if is_cur and not visually_enabled:
			st = _slot_style_disabled_selected
		elif is_cur:
			st = _slot_style_selected
		elif not visually_enabled:
			st = _slot_style_disabled
		btn.add_theme_stylebox_override("normal", st)
		btn.add_theme_stylebox_override("hover", focus_st if is_cur else st)
		btn.add_theme_stylebox_override("focus", focus_st)
		btn.add_theme_stylebox_override("pressed", focus_st)

	if desc_label != null:
		desc_label.text = model.get_selected_description()


func _on_slot_pressed(slot_idx: int) -> void:
	var was_pointer := _guard.consume_was_pointer(slot_idx)
	var page_count := model.get_current_page_entry_count()
	if slot_idx < 0 or slot_idx >= page_count:
		return

	# 1回目のクリック／タッチ：カーソルを合わせて説明文を更新（まだ決定しない）
	if model.get_cursor_slot() != slot_idx:
		set_cursor_slot(slot_idx, not was_pointer)
		return

	# 2回目のクリック／タッチ（またはフォーカス済みの状態で決定キー）：決定・使用
	activate_current_slot()


func activate_current_slot() -> bool:
	var global_idx := model.get_selected_global_index()
	if global_idx < 0:
		return false
	var entry := model.get_selected_entry()
	if entry.is_empty():
		return false
	if not bool(entry.get("can_use", false)):
		AudioManager.play_system_buzzer()
		entry_rejected.emit(global_idx, entry)
		return false
	match activate_se_kind:
		"equip":
			AudioManager.play_system_equip()
		"none":
			pass
		_:
			AudioManager.play_system_ok()
	entry_activated.emit(global_idx, entry)
	return true


func handle_grid_navigation_input(event: InputEvent, allow_horizontal_slot_move: bool = true) -> bool:
	if event == null:
		return false
	var page_count := model.get_current_page_entry_count()
	var cur := model.get_cursor_slot()
	var focus_owner := get_viewport().gui_get_focus_owner() if get_viewport() != null else null

	var enabled_nav: Array[Button] = []
	for nav_btn: Button in [back_btn, prev_btn, next_btn]:
		if nav_btn != null and nav_btn.visible and not nav_btn.disabled:
			enabled_nav.append(nav_btn)

	var nav_idx := enabled_nav.find(focus_owner)
	if nav_idx >= 0:
		if event.is_action_pressed("ui_accept", false):
			return false
		if event.is_action_pressed("ui_left"):
			if nav_idx > 0:
				enabled_nav[nav_idx - 1].grab_focus()
			return true
		if event.is_action_pressed("ui_right"):
			if nav_idx + 1 < enabled_nav.size():
				enabled_nav[nav_idx + 1].grab_focus()
			return true
		if event.is_action_pressed("ui_up"):
			if page_count > 0:
				var restore_slot := cur if (cur >= 0 and cur < page_count) else (page_count - 1)
				set_cursor_slot(restore_slot, true)
			return true
		if event.is_action_pressed("ui_down"):
			return true
		return false

	if allow_horizontal_slot_move and event.is_action_pressed("ui_left"):
		if page_count > 0:
			var next_slot := 0 if cur < 0 else maxi(0, cur - 1)
			set_cursor_slot(next_slot, true)
			return true
		return false
	if allow_horizontal_slot_move and event.is_action_pressed("ui_right"):
		if page_count > 0:
			var next_slot := 0 if cur < 0 else mini(page_count - 1, cur + 1)
			set_cursor_slot(next_slot, true)
			return true
		return false
	if event.is_action_pressed("ui_up"):
		if page_count > 0:
			var next_slot := 0 if cur < 0 else (cur - columns if cur >= columns else cur)
			set_cursor_slot(next_slot, true)
			return true
		return false
	if event.is_action_pressed("ui_down"):
		if page_count > 0:
			if cur < 0:
				set_cursor_slot(0, true)
				return true
			if cur + columns < page_count:
				set_cursor_slot(cur + columns, true)
				return true
			for nav_priority: Button in [prev_btn, next_btn, back_btn]:
				if nav_priority != null and nav_priority.visible and not nav_priority.disabled:
					nav_priority.grab_focus()
					return true
			return true
		return false
	if event.is_action_pressed("ui_accept", false):
		if cur >= 0 and cur < page_count:
			activate_current_slot()
			return true
	return false


func is_slot_button_focused(owner_ctrl: Control) -> bool:
	return owner_ctrl != null and slot_buttons.has(owner_ctrl)


func is_focus_inside(owner_ctrl: Control) -> bool:
	return owner_ctrl != null and (owner_ctrl == self or is_ancestor_of(owner_ctrl))
