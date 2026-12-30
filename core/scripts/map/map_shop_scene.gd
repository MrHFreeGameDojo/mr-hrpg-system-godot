extends Control
class_name MapShopScene

## マップ上で開くショップ画面（アイテム・装備の購入 / 売却）。
## イベントコマンド「ショップの実行」から呼び出され、商品ラインナップ・個別価格・
## 購入専用モード・装備プレビュー（装備条件 / EP / 能力値差）に対応する。
## キーボード／ゲームパッドで完結操作できるよう、COMMAND / LIST / DETAIL の
## 3段階フォーカス遷移とページ分け（前へ／次へ）・専用システムSEを備える。

signal shop_closed()

enum ShopTab {
	BUY = 0,
	SELL = 1,
}

enum ShopFocusPhase {
	COMMAND = 0,
	LIST = 1,
	DETAIL = 2,
}

const _PagedSkillItemListView := preload("res://core/scripts/common/paged_skill_item_list_view.gd")

const SHOP_LIST_COLUMNS := 1
const SHOP_LIST_ROWS_PER_PAGE := 9

var _session: MapRuntimeSession = null
var _shop_name: String = "ショップ"
var _currency_type: String = "gold"
var _purchase_only: bool = false
var _sell_only: bool = false
var _buy_price_multiplier: float = 1.0
var _sell_price_multiplier: float = 1.0
var _goods_entries: Array[Dictionary] = [] # { kind, id, price }

var _current_tab: int = ShopTab.BUY
var _focus_phase: int = ShopFocusPhase.COMMAND
var _selected_index: int = -1
var _quantity: int = 1
var _last_input_was_pointer: bool = false
var _suppress_cursor_se: bool = false
var _last_focused_ctrl: Control = null

var _title_label: Label = null
var _gold_label: Label = null
var _feedback_label: Label = null
var _buy_tab_btn: Button = null
var _sell_tab_btn: Button = null
var _close_btn: Button = null
var _list_header_label: Label = null
var _list_view: _PagedSkillItemListView = null
var _detail_box: VBoxContainer = null

# 右ペイン数量・確定UIの参照（再生成せず値だけ更新してフォーカスを維持するため）
var _detail_current_entry: Dictionary = {}
var _detail_unit_price: int = 0
var _detail_owned: int = 0
var _detail_max_own: int = 0
var _detail_room: int = 0
var _detail_max_qty: int = 0
var _detail_qty_label: Label = null
var _detail_qty_buttons: Array[Button] = []
var _detail_exec_btn: Button = null


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()
	preload("res://core/scripts/common/touch_ui_helper.gd").apply_scrollbar_theme(self)
	preload("res://core/scripts/common/system_se_ui_helper.gd").attach_to_scene(self)

	# 単体プレビュー起動時は標準セッション＋全商品で開く
	if _session == null and get_parent() == get_tree().root:
		var standalone := MapRuntimeSession.new()
		standalone.initialize_from_databases()
		open_shop(standalone, { "shop_name": "ショップ単体プレビュー", "purchase_only": false, "goods": [] })


func open_shop(session: MapRuntimeSession, config: Dictionary = {}) -> void:
	_session = session
	_shop_name = str(config.get("shop_name", "ショップ")).strip_edges()
	if _shop_name.is_empty():
		_shop_name = "ショップ"
	_currency_type = str(config.get("currency_type", "gold")).strip_edges().to_lower()
	if _currency_type.is_empty():
		_currency_type = "gold"
	_sell_only = bool(config.get("sell_only", false))
	_purchase_only = bool(config.get("purchase_only", false)) and not _sell_only
	if config.has("buy_price_multiplier"):
		_buy_price_multiplier = maxf(0.0, float(config.get("buy_price_multiplier", 1.0)))
	else:
		_buy_price_multiplier = MapEventCommand.resolve_rate_multiplier(config, "buy_price_rate_mode", "buy_price_rate_percent", "buy_price_rate_var_key", _session, 100.0)
	if config.has("sell_price_multiplier"):
		_sell_price_multiplier = maxf(0.0, float(config.get("sell_price_multiplier", 1.0)))
	else:
		_sell_price_multiplier = MapEventCommand.resolve_rate_multiplier(config, "sell_price_rate_mode", "sell_price_rate_percent", "sell_price_rate_var_key", _session, 100.0)
	_goods_entries = _resolve_goods_entries(config.get("goods", []))
	_current_tab = ShopTab.SELL if _sell_only else ShopTab.BUY
	_focus_phase = ShopFocusPhase.COMMAND
	var init_entries := _get_current_entries()
	_selected_index = 0 if not init_entries.is_empty() else -1
	_quantity = 1
	_last_input_was_pointer = false
	_last_focused_ctrl = null
	if _list_view != null:
		_list_view.set_icon_set_database(_session.icon_set_db if _session != null else null)
		_list_view.reset_navigation()
	visible = true
	var cur_info := _session.resolve_shop_currency_info(_currency_type) if _session != null else { "valid": true, "label": "所持金" }
	if not bool(cur_info.get("valid", true)):
		_set_feedback("使用通貨（%s）がシステムDBで未設定のため取引できません。" % str(cur_info.get("label", "")), true)
	else:
		_set_feedback("いらっしゃいませ！コマンドを選んでください（キャンセルキーで店を出ます）。", false)
	_refresh_all(true)
	_focus_command_phase(_sell_tab_btn if _sell_only else _buy_tab_btn, true)


func close_shop() -> void:
	visible = false
	_focus_phase = ShopFocusPhase.COMMAND
	shop_closed.emit()


func get_focus_phase() -> int:
	return _focus_phase


func get_list_view() -> _PagedSkillItemListView:
	return _list_view


func get_detail_quantity_buttons() -> Array[Button]:
	return _detail_qty_buttons


func get_detail_exec_button() -> Button:
	return _detail_exec_btn


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton or event is InputEventMouseMotion or event is InputEventScreenTouch or event is InputEventScreenDrag:
		_last_input_was_pointer = true
	elif event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion:
		if event is InputEventKey and not (event as InputEventKey).pressed:
			return
		if event is InputEventJoypadButton and not (event as InputEventJoypadButton).pressed:
			return
		_last_input_was_pointer = false


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return

	if GameOptionsManager.is_cancel_pressed_event(event, false):
		_handle_cancel()
		get_viewport().set_input_as_handled()
		return

	var focus_owner := get_viewport().gui_get_focus_owner() if get_viewport() != null else null
	if _focus_phase == ShopFocusPhase.LIST and _list_view != null:
		if _list_view.is_focus_inside(focus_owner):
			# スロットボタン上での左右キーは確定ウィンドウ等へ絶対に飛ばさず消費する
			if _list_view.is_slot_button_focused(focus_owner) and (event.is_action_pressed(&"ui_left") or event.is_action_pressed(&"ui_right")):
				get_viewport().set_input_as_handled()
				return
			if _list_view.handle_grid_navigation_input(event, false):
				_lock_list_view_focus_neighbors()
				_apply_phase_focus_modes()
				get_viewport().set_input_as_handled()
				return


func _sync_focus_phase_from_owner() -> void:
	if get_viewport() == null:
		return
	var owner_ctrl := get_viewport().gui_get_focus_owner()
	if owner_ctrl == null:
		return
	var detected_phase := _focus_phase
	if owner_ctrl == _buy_tab_btn or owner_ctrl == _sell_tab_btn or owner_ctrl == _close_btn:
		detected_phase = ShopFocusPhase.COMMAND
	elif _list_view != null and _list_view.is_focus_inside(owner_ctrl):
		detected_phase = ShopFocusPhase.LIST
	elif owner_ctrl == _detail_exec_btn or _detail_qty_buttons.has(owner_ctrl):
		detected_phase = ShopFocusPhase.DETAIL
	if detected_phase != _focus_phase:
		_focus_phase = detected_phase
		_apply_phase_focus_modes()


func _handle_cancel() -> void:
	_sync_focus_phase_from_owner()
	_play_shop_se(AudioManager.SYSTEM_SE_KIND_CANCEL)
	match _focus_phase:
		ShopFocusPhase.DETAIL:
			_focus_list_phase(true)
		ShopFocusPhase.LIST:
			_focus_command_phase(_sell_tab_btn if _current_tab == ShopTab.SELL else _buy_tab_btn, true)
		_:
			close_shop()


func _apply_phase_focus_modes() -> void:
	# 非アクティブな階層のボタンは FOCUS_CLICK にすることで、
	# マウスクリック操作を維持しつつ方向キー／Tabキーでの他ウィンドウ漏れ出しを完全に防止する。
	var cmd_mode: Control.FocusMode = Control.FOCUS_ALL if _focus_phase == ShopFocusPhase.COMMAND else Control.FOCUS_CLICK
	for b: Button in [_buy_tab_btn, _sell_tab_btn, _close_btn]:
		if b != null and is_instance_valid(b):
			b.focus_mode = Control.FOCUS_NONE if b.disabled else cmd_mode

	var list_mode: Control.FocusMode = Control.FOCUS_ALL if _focus_phase == ShopFocusPhase.LIST else Control.FOCUS_CLICK
	if _list_view != null:
		var page_count := _list_view.get_current_page_entry_count()
		for i in range(_list_view.slot_buttons.size()):
			var sb := _list_view.slot_buttons[i]
			if sb != null and is_instance_valid(sb):
				sb.focus_mode = list_mode if (i < page_count and not sb.disabled) else Control.FOCUS_NONE
		for nav_b: Button in [_list_view.prev_btn, _list_view.next_btn]:
			if nav_b != null and is_instance_valid(nav_b):
				nav_b.focus_mode = Control.FOCUS_NONE if (not nav_b.visible or nav_b.disabled) else list_mode

	var detail_mode: Control.FocusMode = Control.FOCUS_ALL if _focus_phase == ShopFocusPhase.DETAIL else Control.FOCUS_CLICK
	for qb: Button in _detail_qty_buttons:
		if qb != null and is_instance_valid(qb):
			qb.focus_mode = Control.FOCUS_NONE if qb.disabled else detail_mode
	if _detail_exec_btn != null and is_instance_valid(_detail_exec_btn):
		_detail_exec_btn.focus_mode = Control.FOCUS_NONE if _detail_exec_btn.disabled else detail_mode


func _lock_list_view_focus_neighbors() -> void:
	if _list_view == null:
		return
	var page_count := _list_view.get_current_page_entry_count()
	var has_nav := (
		(_list_view.prev_btn != null and _list_view.prev_btn.visible and not _list_view.prev_btn.disabled)
		or (_list_view.next_btn != null and _list_view.next_btn.visible and not _list_view.next_btn.disabled)
	)
	for i in range(mini(page_count, _list_view.slot_buttons.size())):
		var btn := _list_view.slot_buttons[i]
		if btn == null or not is_instance_valid(btn):
			continue
		# 単列一覧の左右キーを自己ロックし、右隣の個数調整・確定ウィンドウへ漏れないようにする
		btn.focus_neighbor_left = btn.get_path_to(btn)
		btn.focus_neighbor_right = btn.get_path_to(btn)
		if i == 0:
			btn.focus_neighbor_top = btn.get_path_to(btn)
		if i == page_count - 1 and not has_nav:
			btn.focus_neighbor_bottom = btn.get_path_to(btn)


func _play_shop_se(kind: String) -> void:
	var sys_db: GameSystemDatabase = _session.system_db if (_session != null and _session.system_db != null) else null
	var se_db: AudioDatabase = _session.se_db if (_session != null and _session.se_db != null) else null
	match kind:
		AudioManager.SYSTEM_SE_KIND_CURSOR:
			AudioManager.play_system_cursor(sys_db, se_db)
		AudioManager.SYSTEM_SE_KIND_OK:
			AudioManager.play_system_ok(sys_db, se_db)
		AudioManager.SYSTEM_SE_KIND_CANCEL:
			AudioManager.play_system_cancel(sys_db, se_db)
		AudioManager.SYSTEM_SE_KIND_BUZZER:
			AudioManager.play_system_buzzer(sys_db, se_db)
		AudioManager.SYSTEM_SE_KIND_SHOP:
			AudioManager.play_system_shop(sys_db, se_db)


func _bind_shop_button_se(btn: Button, on_focus_callback: Callable = Callable()) -> void:
	if btn == null:
		return
	btn.set_meta(&"system_se_kind", "none")
	btn.set_meta(&"system_cursor_se", false)
	btn.focus_entered.connect(func() -> void:
		var prev := _last_focused_ctrl
		_last_focused_ctrl = btn
		if not _suppress_cursor_se and not _last_input_was_pointer and prev != null and prev != btn:
			_play_shop_se(AudioManager.SYSTEM_SE_KIND_CURSOR)
		if on_focus_callback.is_valid():
			on_focus_callback.call()
	)


func _focus_command_phase(target_btn: Button = null, suppress_cursor: bool = false) -> void:
	_focus_phase = ShopFocusPhase.COMMAND
	var btn := target_btn
	if btn == null or btn.disabled or not btn.visible:
		if not _sell_only and _buy_tab_btn != null and not _buy_tab_btn.disabled:
			btn = _buy_tab_btn
		elif not _purchase_only and _sell_tab_btn != null and not _sell_tab_btn.disabled:
			btn = _sell_tab_btn
		else:
			btn = _close_btn
	_update_command_focus_neighbors()
	_apply_phase_focus_modes()
	if btn != null and is_instance_valid(btn) and not btn.disabled:
		_suppress_cursor_se = suppress_cursor
		btn.grab_focus()
		_last_focused_ctrl = btn
		_suppress_cursor_se = false


func _focus_list_phase(suppress_cursor: bool = false) -> bool:
	var entries := _get_current_entries()
	if entries.is_empty() or _list_view == null:
		_set_feedback("（販売中の商品がありません）" if _current_tab == ShopTab.BUY else "（売却できる所持品がありません）", false)
		_focus_command_phase(_sell_tab_btn if _current_tab == ShopTab.SELL else _buy_tab_btn, true)
		return false
	_focus_phase = ShopFocusPhase.LIST
	_lock_list_view_focus_neighbors()
	_apply_phase_focus_modes()
	_suppress_cursor_se = suppress_cursor
	var ok := _list_view.focus_first_or_current_slot()
	if ok:
		var slot := _list_view.get_cursor_slot()
		if slot >= 0 and slot < _list_view.slot_buttons.size():
			_last_focused_ctrl = _list_view.slot_buttons[slot]
	_suppress_cursor_se = false
	return ok


func _focus_detail_phase(suppress_cursor: bool = false) -> void:
	_focus_phase = ShopFocusPhase.DETAIL
	_update_detail_focus_neighbors()
	_apply_phase_focus_modes()
	var target: Button = null
	if _detail_exec_btn != null and is_instance_valid(_detail_exec_btn) and not _detail_exec_btn.disabled:
		target = _detail_exec_btn
	else:
		for qb: Button in _detail_qty_buttons:
			if qb != null and is_instance_valid(qb) and not qb.disabled:
				target = qb
				break
	_suppress_cursor_se = suppress_cursor
	if target != null:
		target.grab_focus()
		_last_focused_ctrl = target
	elif get_viewport() != null:
		# すべてのボタンが無効な商品でもキャンセルで一覧へ戻れるよう、現在のフォーカスを一旦外す
		var cur_focus := get_viewport().gui_get_focus_owner()
		if cur_focus != null:
			cur_focus.release_focus()
		_last_focused_ctrl = null
	_suppress_cursor_se = false


func _update_command_focus_neighbors() -> void:
	if _buy_tab_btn == null or _sell_tab_btn == null or _close_btn == null:
		return
	var cmds: Array[Button] = []
	if not _sell_only and not _buy_tab_btn.disabled:
		cmds.append(_buy_tab_btn)
	else:
		_buy_tab_btn.focus_neighbor_left = NodePath()
		_buy_tab_btn.focus_neighbor_right = NodePath()
		_buy_tab_btn.focus_neighbor_top = NodePath()
		_buy_tab_btn.focus_neighbor_bottom = NodePath()
	if not _purchase_only and not _sell_tab_btn.disabled:
		cmds.append(_sell_tab_btn)
	else:
		_sell_tab_btn.focus_neighbor_left = NodePath()
		_sell_tab_btn.focus_neighbor_right = NodePath()
		_sell_tab_btn.focus_neighbor_top = NodePath()
		_sell_tab_btn.focus_neighbor_bottom = NodePath()
	cmds.append(_close_btn)

	for i in range(cmds.size()):
		var b := cmds[i]
		var prev_b := cmds[i - 1] if i > 0 else cmds[cmds.size() - 1]
		var next_b := cmds[i + 1] if i + 1 < cmds.size() else cmds[0]
		b.focus_neighbor_left = b.get_path_to(prev_b)
		b.focus_neighbor_right = b.get_path_to(next_b)
		b.focus_neighbor_top = b.get_path_to(prev_b)
		b.focus_neighbor_bottom = b.get_path_to(next_b)


func _update_detail_focus_neighbors() -> void:
	var enabled_qty: Array[Button] = []
	for qb: Button in _detail_qty_buttons:
		if qb != null and is_instance_valid(qb) and not qb.disabled:
			enabled_qty.append(qb)
		elif qb != null and is_instance_valid(qb):
			qb.focus_neighbor_left = NodePath()
			qb.focus_neighbor_right = NodePath()
			qb.focus_neighbor_top = NodePath()
			qb.focus_neighbor_bottom = NodePath()

	var exec_ok := (_detail_exec_btn != null and is_instance_valid(_detail_exec_btn) and not _detail_exec_btn.disabled)

	for i in range(enabled_qty.size()):
		var b := enabled_qty[i]
		b.focus_neighbor_left = b.get_path_to(enabled_qty[i - 1]) if i > 0 else b.get_path_to(b)
		b.focus_neighbor_right = b.get_path_to(enabled_qty[i + 1]) if i + 1 < enabled_qty.size() else b.get_path_to(b)
		b.focus_neighbor_top = b.get_path_to(b)
		b.focus_neighbor_bottom = b.get_path_to(_detail_exec_btn) if exec_ok else b.get_path_to(b)

	if _detail_exec_btn != null and is_instance_valid(_detail_exec_btn):
		if exec_ok:
			var up_target: Button = enabled_qty[0] if not enabled_qty.is_empty() else _detail_exec_btn
			_detail_exec_btn.focus_neighbor_top = _detail_exec_btn.get_path_to(up_target)
			_detail_exec_btn.focus_neighbor_bottom = _detail_exec_btn.get_path_to(_detail_exec_btn)
			_detail_exec_btn.focus_neighbor_left = _detail_exec_btn.get_path_to(_detail_exec_btn)
			_detail_exec_btn.focus_neighbor_right = _detail_exec_btn.get_path_to(_detail_exec_btn)
		else:
			_detail_exec_btn.focus_neighbor_top = NodePath()
			_detail_exec_btn.focus_neighbor_bottom = NodePath()
			_detail_exec_btn.focus_neighbor_left = NodePath()
			_detail_exec_btn.focus_neighbor_right = NodePath()


func _apply_price_multiplier(base_price: int, mult: float) -> int:
	return maxi(0, int(round(float(maxi(0, base_price)) * maxf(0.0, mult))))


func _resolve_goods_entries(raw_goods: Variant) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if _session == null:
		return result

	if typeof(raw_goods) == TYPE_ARRAY and not (raw_goods as Array).is_empty():
		for entry in (raw_goods as Array):
			if typeof(entry) != TYPE_DICTIONARY:
				continue
			var kind := str(entry.get("kind", "item"))
			var gid := str(entry.get("id", ""))
			if gid.is_empty():
				continue
			var use_custom := bool(entry.get("use_custom_price", false))
			var base_price := 0
			if kind == "equipment":
				var eq := _session.get_equipment_data(gid)
				if eq == null:
					continue
				base_price = maxi(0, int(entry.get("price", eq.price))) if use_custom else _session.get_default_equipment_price_for_currency(gid, _currency_type)
			else:
				kind = "item"
				var item := _session.get_item_data(gid)
				if item == null:
					continue
				base_price = maxi(0, int(entry.get("price", item.price))) if use_custom else _session.get_default_item_price_for_currency(gid, _currency_type)
			result.append({
				"kind": kind,
				"id": gid,
				"price": _apply_price_multiplier(base_price, _buy_price_multiplier),
			})
		return result

	# 商品リスト未指定時は DB の全アイテム・全装備を標準価格 × 購入価格倍率で自動陳列
	if _session.skill_db != null:
		for sk: SkillData in _session.skill_db.skills:
			if sk != null and sk.action_type == BattleAction.ACTION_TYPE_ITEM and not sk.skill_id.is_empty():
				result.append({
					"kind": "item",
					"id": sk.skill_id,
					"price": _apply_price_multiplier(_session.get_default_item_price_for_currency(sk.skill_id, _currency_type), _buy_price_multiplier),
				})
	if _session.equipment_db != null:
		for eq: EquipmentData in _session.equipment_db.equipments:
			if eq != null and not eq.equipment_id.is_empty():
				result.append({
					"kind": "equipment",
					"id": eq.equipment_id,
					"price": _apply_price_multiplier(_session.get_default_equipment_price_for_currency(eq.equipment_id, _currency_type), _buy_price_multiplier),
				})
	return result


func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.03, 0.05, 0.09, 0.82)
	add_child(backdrop)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_bottom", 20)
	add_child(margin)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 10)
	margin.add_child(root_vbox)

	# 上部ヘッダーバー（コマンド選択ウィンドウ：「購入する」「売却する」「店を出る」）
	var header_panel := PanelContainer.new()
	WindowSkinHelper.apply_window_style(header_panel, 6.0, 6.0, 6.0, 6.0)
	root_vbox.add_child(header_panel)
	var h_pad := MarginContainer.new()
	h_pad.add_theme_constant_override("margin_left", 14)
	h_pad.add_theme_constant_override("margin_top", 10)
	h_pad.add_theme_constant_override("margin_right", 14)
	h_pad.add_theme_constant_override("margin_bottom", 10)
	header_panel.add_child(h_pad)

	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 12)
	h_pad.add_child(header_row)

	_title_label = Label.new()
	_title_label.text = "ショップ"
	_title_label.add_theme_font_size_override("font_size", 22)
	_title_label.add_theme_color_override("font_color", Color(0.75, 0.92, 1.0))
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_row.add_child(_title_label)

	_buy_tab_btn = Button.new()
	_buy_tab_btn.name = "BuyCommandButton"
	_buy_tab_btn.text = "購入する"
	_buy_tab_btn.custom_minimum_size = Vector2(110, 38)
	_buy_tab_btn.focus_mode = Control.FOCUS_ALL
	_bind_shop_button_se(_buy_tab_btn, func() -> void:
		if not _sell_only and _focus_phase == ShopFocusPhase.COMMAND and _current_tab != ShopTab.BUY:
			_current_tab = ShopTab.BUY
			_selected_index = 0
			_quantity = 1
			_refresh_all(true)
	)
	_buy_tab_btn.pressed.connect(func() -> void:
		if _sell_only:
			_play_shop_se(AudioManager.SYSTEM_SE_KIND_BUZZER)
			return
		_play_shop_se(AudioManager.SYSTEM_SE_KIND_OK)
		_current_tab = ShopTab.BUY
		_selected_index = 0
		_quantity = 1
		_refresh_all(true)
		_focus_list_phase(true)
	)
	header_row.add_child(_buy_tab_btn)

	_sell_tab_btn = Button.new()
	_sell_tab_btn.name = "SellCommandButton"
	_sell_tab_btn.text = "売却する"
	_sell_tab_btn.custom_minimum_size = Vector2(110, 38)
	_sell_tab_btn.focus_mode = Control.FOCUS_ALL
	_bind_shop_button_se(_sell_tab_btn, func() -> void:
		if not _purchase_only and _focus_phase == ShopFocusPhase.COMMAND and _current_tab != ShopTab.SELL:
			_current_tab = ShopTab.SELL
			_selected_index = 0
			_quantity = 1
			_refresh_all(true)
	)
	_sell_tab_btn.pressed.connect(func() -> void:
		if _purchase_only:
			_play_shop_se(AudioManager.SYSTEM_SE_KIND_BUZZER)
			return
		_play_shop_se(AudioManager.SYSTEM_SE_KIND_OK)
		_current_tab = ShopTab.SELL
		_selected_index = 0
		_quantity = 1
		_refresh_all(true)
		_focus_list_phase(true)
	)
	header_row.add_child(_sell_tab_btn)

	_gold_label = Label.new()
	_gold_label.text = "所持金: 0 G"
	_gold_label.add_theme_font_size_override("font_size", 18)
	_gold_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
	_gold_label.custom_minimum_size = Vector2(170, 0)
	_gold_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	header_row.add_child(_gold_label)

	_close_btn = Button.new()
	_close_btn.name = "CloseCommandButton"
	_close_btn.text = "店を出る"
	_close_btn.custom_minimum_size = Vector2(118, 38)
	_close_btn.focus_mode = Control.FOCUS_ALL
	_bind_shop_button_se(_close_btn)
	_close_btn.pressed.connect(func() -> void:
		_play_shop_se(AudioManager.SYSTEM_SE_KIND_OK)
		close_shop()
	)
	WindowSkinHelper.apply_runtime_button_style(_close_btn, false, false, 10.0, 4.0, 10.0, 4.0)
	header_row.add_child(_close_btn)

	# フィードバック帯
	var fb_panel := PanelContainer.new()
	WindowSkinHelper.apply_window_style(fb_panel, 6.0, 6.0, 6.0, 6.0)
	root_vbox.add_child(fb_panel)
	var fb_pad := MarginContainer.new()
	fb_pad.add_theme_constant_override("margin_left", 12)
	fb_pad.add_theme_constant_override("margin_top", 6)
	fb_pad.add_theme_constant_override("margin_right", 12)
	fb_pad.add_theme_constant_override("margin_bottom", 6)
	fb_panel.add_child(fb_pad)

	_feedback_label = Label.new()
	_feedback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback_label.add_theme_font_size_override("font_size", 13)
	fb_pad.add_child(_feedback_label)

	# メイン2ペイン（左: ページ分け商品/所持品リスト、右: 詳細・個数調整・装備比較）
	var split := HBoxContainer.new()
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 12)
	root_vbox.add_child(split)

	var left_panel := PanelContainer.new()
	left_panel.custom_minimum_size = Vector2(480, 0)
	left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	WindowSkinHelper.apply_window_style(left_panel, 8.0, 8.0, 8.0, 8.0)
	split.add_child(left_panel)

	var left_pad := MarginContainer.new()
	left_pad.add_theme_constant_override("margin_left", 10)
	left_pad.add_theme_constant_override("margin_top", 10)
	left_pad.add_theme_constant_override("margin_right", 10)
	left_pad.add_theme_constant_override("margin_bottom", 10)
	left_panel.add_child(left_pad)

	var left_vbox := VBoxContainer.new()
	left_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_vbox.add_theme_constant_override("separation", 6)
	left_pad.add_child(left_vbox)

	_list_header_label = Label.new()
	_list_header_label.text = "販売商品一覧"
	_list_header_label.add_theme_color_override("font_color", Color(0.68, 0.88, 1.0))
	left_vbox.add_child(_list_header_label)

	# 移動時／戦闘時のアイテム・スキル選択と同一のページングUIコンポーネント（36x36アイコン + X軸縮小1行テキスト + 前へ/次へ）
	_list_view = _PagedSkillItemListView.new()
	_list_view.name = "ShopItemListView"
	_list_view.activate_se_kind = "ok"
	_list_view.set_show_desc_panel(false)
	_list_view.configure_layout(SHOP_LIST_COLUMNS, SHOP_LIST_ROWS_PER_PAGE, false)
	_list_view.cursor_changed.connect(_on_list_cursor_changed)
	_list_view.entry_activated.connect(_on_list_entry_activated)
	_list_view.page_changed.connect(func(_page: int, _total_pages: int) -> void:
		_lock_list_view_focus_neighbors()
		_apply_phase_focus_modes()
	)
	left_vbox.add_child(_list_view)

	var right_panel := PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	WindowSkinHelper.apply_window_style(right_panel, 8.0, 8.0, 8.0, 8.0)
	split.add_child(right_panel)

	var right_pad := MarginContainer.new()
	right_pad.add_theme_constant_override("margin_left", 14)
	right_pad.add_theme_constant_override("margin_top", 12)
	right_pad.add_theme_constant_override("margin_right", 14)
	right_pad.add_theme_constant_override("margin_bottom", 12)
	right_panel.add_child(right_pad)

	var right_scroll := ScrollContainer.new()
	right_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right_pad.add_child(right_scroll)

	_detail_box = VBoxContainer.new()
	_detail_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_box.add_theme_constant_override("separation", 10)
	right_scroll.add_child(_detail_box)
	WindowSkinHelper.attach_scroll_arrows(right_scroll, right_panel)

	_update_command_focus_neighbors()


func _set_feedback(msg: String, is_error: bool) -> void:
	if _feedback_label == null:
		return
	_feedback_label.text = msg
	_feedback_label.modulate = Color(1.0, 0.55, 0.55) if is_error else Color(0.84, 0.95, 1.0)


func _collect_sell_entries() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	if _session == null:
		return entries
	var item_ids: Array = _session.inventory_items.keys()
	item_ids.sort()
	for raw_id in item_ids:
		var iid := str(raw_id)
		var cnt := _session.get_item_count(iid)
		if cnt <= 0:
			continue
		var sell_price := _apply_price_multiplier(_session.get_effective_item_sell_price_for_currency(iid, _currency_type), _sell_price_multiplier)
		entries.append({
			"kind": "item",
			"id": iid,
			"price": sell_price,
		})

	var eq_ids: Array = _session.inventory_equipments.keys()
	eq_ids.sort()
	for raw_id in eq_ids:
		var eid := str(raw_id)
		var cnt := _session.get_equipment_count(eid)
		if cnt <= 0:
			continue
		var sell_price := _apply_price_multiplier(_session.get_effective_equipment_sell_price_for_currency(eid, _currency_type), _sell_price_multiplier)
		entries.append({
			"kind": "equipment",
			"id": eid,
			"price": sell_price,
		})
	return entries


func _get_current_entries() -> Array[Dictionary]:
	return _goods_entries if _current_tab == ShopTab.BUY else _collect_sell_entries()


func _build_paged_list_entries(raw_entries: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if _session == null:
		return out
	for e: Dictionary in raw_entries:
		var kind := str(e["kind"])
		var gid := str(e["id"])
		var unit_price := int(e["price"])
		var owned := _session.get_equipment_count(gid) if kind == "equipment" else _session.get_item_count(gid)
		var max_own := _session.get_max_equipment_count(gid) if kind == "equipment" else _session.get_max_item_count(gid)
		var addable := _session.get_equipment_addable_count(gid) if kind == "equipment" else _session.get_item_addable_count(gid)
		var label_name := gid
		var desc := ""
		var icon_set_id := -1
		var icon_pattern_index := 0
		if kind == "equipment":
			var eq := _session.get_equipment_data(gid)
			if eq != null:
				label_name = eq.display_name
				desc = eq.description
				icon_set_id = eq.icon_set_id
				icon_pattern_index = eq.icon_pattern_index
		else:
			var item := _session.get_item_data(gid)
			if item != null:
				label_name = item.display_name
				desc = item.description
				icon_set_id = item.icon_set_id
				icon_pattern_index = item.icon_pattern_index

		var cur_bal := _session.get_shop_currency_balance(_currency_type) if _session != null else 0
		var is_unusable := (_current_tab == ShopTab.BUY and (cur_bal < unit_price or addable <= 0))
		var cur_info := _session.resolve_shop_currency_info(_currency_type) if _session != null else { "unit": "G" }
		var cur_unit := str(cur_info.get("unit", "G"))
		out.append({
			"kind": kind,
			"id": gid,
			"price": unit_price,
			"label_text": "%s   %d %s  (%d/%d)" % [label_name, unit_price, cur_unit, owned, max_own],
			"description": desc,
			"icon_set_id": icon_set_id,
			"icon_pattern_index": icon_pattern_index,
			"can_use": true,
			"dimmed": is_unusable,
		})
	return out


func _on_list_cursor_changed(_slot_idx: int, global_idx: int, entry: Dictionary) -> void:
	if global_idx < 0 or entry.is_empty():
		return
	if _selected_index == global_idx:
		return
	_selected_index = global_idx
	_quantity = 1
	_rebuild_detail(entry)


func _on_list_entry_activated(global_idx: int, entry: Dictionary) -> void:
	if global_idx < 0 or entry.is_empty():
		return
	_selected_index = global_idx
	_quantity = 1
	_rebuild_detail(entry)
	_focus_detail_phase(true)


func _refresh_all(reset_nav: bool = false) -> void:
	if _session == null:
		return
	var mode_suffix := ""
	if _sell_only:
		mode_suffix = "（売却専用）"
	elif _purchase_only:
		mode_suffix = "（購入専用）"
	_title_label.text = _shop_name + mode_suffix
	var cur_info := _session.resolve_shop_currency_info(_currency_type)
	_gold_label.text = "%s: %d %s" % [str(cur_info.get("label", "所持金")), _session.get_shop_currency_balance(_currency_type), str(cur_info.get("unit", "G"))]
	_buy_tab_btn.disabled = _sell_only
	WindowSkinHelper.apply_runtime_button_style(_buy_tab_btn, _current_tab == ShopTab.BUY, _sell_only, 10.0, 4.0, 10.0, 4.0)
	_sell_tab_btn.disabled = _purchase_only
	WindowSkinHelper.apply_runtime_button_style(_sell_tab_btn, _current_tab == ShopTab.SELL, _purchase_only, 10.0, 4.0, 10.0, 4.0)
	_update_command_focus_neighbors()

	var raw_entries := _get_current_entries()
	if _list_header_label != null:
		_list_header_label.text = "販売商品一覧" if _current_tab == ShopTab.BUY else "売却できる所持品一覧"

	var paged_entries := _build_paged_list_entries(raw_entries)
	if _list_view != null:
		_list_view.empty_list_text = "（販売中の商品がありません）" if _current_tab == ShopTab.BUY else "（売却できる所持品がありません）"
		_list_view.set_icon_set_database(_session.icon_set_db)
		_list_view.set_entries(paged_entries, reset_nav)

	if raw_entries.is_empty():
		_selected_index = -1
		_clear_detail()
		return

	_selected_index = clampi(_selected_index, 0, raw_entries.size() - 1)
	if _list_view != null:
		var per_page := maxi(1, SHOP_LIST_COLUMNS * SHOP_LIST_ROWS_PER_PAGE)
		var target_page := int(_selected_index / per_page)
		var target_slot := _selected_index % per_page
		_list_view.model.set_current_page(target_page)
		_list_view.model.set_cursor_slot(target_slot)
		_list_view.render_page()
		_lock_list_view_focus_neighbors()

	_rebuild_detail(raw_entries[_selected_index])
	_apply_phase_focus_modes()


func _clear_detail() -> void:
	_detail_current_entry = {}
	_detail_qty_label = null
	_detail_qty_buttons.clear()
	_detail_exec_btn = null
	if _detail_box == null:
		return
	for child in _detail_box.get_children():
		child.queue_free()


func _update_detail_quantity_ui() -> void:
	var cur_info := _session.resolve_shop_currency_info(_currency_type) if _session != null else { "unit": "G", "valid": true }
	var cur_unit := str(cur_info.get("unit", "G"))
	var cur_bal := _session.get_shop_currency_balance(_currency_type) if _session != null else 0
	var cur_valid := bool(cur_info.get("valid", true))
	if _detail_qty_label != null and is_instance_valid(_detail_qty_label):
		_detail_qty_label.text = "個数: %d   |   合計: %d %s" % [_quantity, _detail_unit_price * _quantity, cur_unit]
	for b: Button in _detail_qty_buttons:
		if b != null and is_instance_valid(b):
			b.disabled = (not cur_valid or _detail_max_qty <= 0)
			WindowSkinHelper.apply_runtime_button_style(b, false, b.disabled, 6.0, 4.0, 6.0, 4.0)
	if _detail_exec_btn != null and is_instance_valid(_detail_exec_btn):
		if _current_tab == ShopTab.BUY:
			_detail_exec_btn.text = "購入する（%d %s）" % [_detail_unit_price * _quantity, cur_unit]
			_detail_exec_btn.disabled = (not cur_valid or _detail_room <= 0 or _quantity > _detail_room or cur_bal < _detail_unit_price * _quantity)
		else:
			_detail_exec_btn.text = "売却する（+%d %s）" % [_detail_unit_price * _quantity, cur_unit]
			_detail_exec_btn.disabled = (not cur_valid or _detail_owned <= 0 or _quantity > _detail_owned)
		WindowSkinHelper.apply_runtime_button_style(_detail_exec_btn, false, _detail_exec_btn.disabled, 10.0, 6.0, 10.0, 6.0)
	_update_detail_focus_neighbors()
	_apply_phase_focus_modes()


func _rebuild_detail(entry: Dictionary) -> void:
	_clear_detail()
	if _session == null or entry.is_empty():
		return

	_detail_current_entry = entry.duplicate()
	var kind := str(entry["kind"])
	var gid := str(entry["id"])
	var unit_price := int(entry["price"])
	var owned := _session.get_equipment_count(gid) if kind == "equipment" else _session.get_item_count(gid)
	var max_own := _session.get_max_equipment_count(gid) if kind == "equipment" else _session.get_max_item_count(gid)

	_detail_unit_price = unit_price
	_detail_owned = owned
	_detail_max_own = max_own

	var dname := gid
	var desc := ""
	var eq_data: EquipmentData = null
	if kind == "equipment":
		eq_data = _session.get_equipment_data(gid)
		if eq_data != null:
			dname = eq_data.display_name
			desc = eq_data.description
	else:
		var item_data := _session.get_item_data(gid)
		if item_data != null:
			dname = item_data.display_name
			desc = item_data.description

	var cur_info := _session.resolve_shop_currency_info(_currency_type)
	var cur_unit := str(cur_info.get("unit", "G"))
	var cur_bal := _session.get_shop_currency_balance(_currency_type)
	var title := Label.new()
	title.text = "%s   （単価: %d %s / 所持数: %d/%d）" % [dname, unit_price, cur_unit, owned, max_own]
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color(1.0, 0.94, 0.70))
	_detail_box.add_child(title)

	var pos_tag := _session.get_equipment_possession_tag(gid) if kind == "equipment" else _session.get_item_possession_tag(gid)
	var pos_tag_limit := _session.get_possession_tag_limit(pos_tag)
	if pos_tag_limit > 0:
		var pos_tag_total := _session.get_possession_tag_total_count(pos_tag)
		var pos_tag_rem := _session.get_possession_tag_remaining_capacity(pos_tag)
		var tag_lbl := Label.new()
		tag_lbl.text = "共有所持数タグ「%s」: %d/%d（残り %d 個まで所持可）" % [pos_tag, pos_tag_total, pos_tag_limit, pos_tag_rem]
		tag_lbl.add_theme_font_size_override("font_size", 13)
		tag_lbl.add_theme_color_override("font_color", Color(0.98, 0.78, 0.50) if pos_tag_rem <= 0 else Color(0.68, 0.90, 1.0))
		_detail_box.add_child(tag_lbl)

	var desc_l := Label.new()
	desc_l.text = desc if not desc.is_empty() else "（説明なし）"
	desc_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(desc_l)

	# 売買数量コントロール
	var max_qty := 99
	var room := _session.get_equipment_addable_count(gid) if kind == "equipment" else _session.get_item_addable_count(gid)
	if _current_tab == ShopTab.BUY:
		if unit_price > 0:
			max_qty = mini(99, mini(room, maxi(0, int(cur_bal / unit_price))))
		else:
			max_qty = mini(99, room)
	else:
		max_qty = owned

	_detail_room = room
	_detail_max_qty = max_qty

	if max_qty > 0:
		_quantity = clampi(_quantity, 1, max_qty)
	else:
		_quantity = 1

	_detail_box.add_child(HSeparator.new())

	var qty_row := HBoxContainer.new()
	qty_row.add_theme_constant_override("separation", 6)
	_detail_box.add_child(qty_row)

	_detail_qty_label = Label.new()
	_detail_qty_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_qty_label.add_theme_font_size_override("font_size", 15)
	qty_row.add_child(_detail_qty_label)

	var add_qty_btn := func(label_txt: String, delta: int, set_max: bool = false) -> void:
		var b := Button.new()
		b.text = label_txt
		b.custom_minimum_size = Vector2(48, 34)
		b.focus_mode = Control.FOCUS_ALL
		_bind_shop_button_se(b, func() -> void:
			_focus_phase = ShopFocusPhase.DETAIL
			_apply_phase_focus_modes()
		)
		b.pressed.connect(func() -> void:
			_play_shop_se(AudioManager.SYSTEM_SE_KIND_OK)
			if set_max:
				_quantity = maxi(1, _detail_max_qty)
			else:
				_quantity = clampi(_quantity + delta, 1, maxi(1, _detail_max_qty))
			_update_detail_quantity_ui()
		)
		qty_row.add_child(b)
		_detail_qty_buttons.append(b)

	add_qty_btn.call("-10", -10)
	add_qty_btn.call("-1", -1)
	add_qty_btn.call("+1", 1)
	add_qty_btn.call("+10", 10)
	add_qty_btn.call("最大", 0, true)

	_detail_exec_btn = Button.new()
	_detail_exec_btn.name = "ShopExecButton"
	_detail_exec_btn.custom_minimum_size = Vector2(0, 44)
	_detail_exec_btn.focus_mode = Control.FOCUS_ALL
	_bind_shop_button_se(_detail_exec_btn, func() -> void:
		_focus_phase = ShopFocusPhase.DETAIL
		_apply_phase_focus_modes()
	)
	_detail_exec_btn.pressed.connect(func() -> void:
		_execute_transaction(kind, gid, unit_price)
	)
	_detail_box.add_child(_detail_exec_btn)
	_update_detail_quantity_ui()

	# 装備品ならパーティ全員の装備可否・装備条件・EP確認を表示
	if eq_data != null and not _session.party.is_empty():
		_detail_box.add_child(HSeparator.new())
		var use_ep := _session.is_equipment_ep_enabled()
		var eq_hdr := Label.new()
		var slots_txt := ", ".join(eq_data.equipable_slot_ids) if not eq_data.equipable_slot_ids.is_empty() else "全スロット"
		eq_hdr.text = ("装備プレビュー（必要EP: %d / 装備可能箇所: %s）" % [eq_data.required_ep, slots_txt]) if use_ep else ("装備プレビュー（装備可能箇所: %s）" % slots_txt)
		eq_hdr.add_theme_color_override("font_color", Color(0.68, 0.88, 1.0))
		_detail_box.add_child(eq_hdr)

		var target_slot := eq_data.equipable_slot_ids[0] if not eq_data.equipable_slot_ids.is_empty() else ""
		if target_slot.is_empty():
			var slots := _session.get_slot_list()
			if not slots.is_empty():
				target_slot = slots[0].slot_id

		for m: BattlerState in _session.party:
			if m == null:
				continue
			m.set_condition_context(_session.condition_db, _session.tag_condition_db, 1)
			m.set_game_system_database(_session.system_db)
			var cond_ok := m.is_equip_condition_met(eq_data)
			var can_eq := not target_slot.is_empty() and m.can_equip(target_slot, eq_data)
			var state_str := "装備可能" if can_eq else ("装備条件未達" if not cond_ok else ("装備不可/EP不足" if use_ep else "装備不可"))
			var row_l := Label.new()
			row_l.text = ("  %s (Lv.%d / 残EP:%d): %s" % [m.get_display_name(), m.get_level(), m.get_remaining_ep(), state_str]) if use_ep else ("  %s (Lv.%d): %s" % [m.get_display_name(), m.get_level(), state_str])
			row_l.add_theme_font_size_override("font_size", 13)
			row_l.modulate = Color(0.62, 0.96, 0.72) if can_eq else Color(0.85, 0.65, 0.65)
			_detail_box.add_child(row_l)


func _execute_transaction(kind: String, gid: String, unit_price: int) -> void:
	if _session == null:
		return
	var res: Dictionary
	if _current_tab == ShopTab.BUY:
		res = _session.buy_goods_with_currency(kind, gid, unit_price, _quantity, _currency_type)
	else:
		res = _session.sell_goods_with_currency(kind, gid, unit_price, _quantity, _currency_type)
	var ok := bool(res.get("ok", false))
	_play_shop_se(AudioManager.SYSTEM_SE_KIND_SHOP if ok else AudioManager.SYSTEM_SE_KIND_BUZZER)
	_set_feedback(str(res.get("message", "")), not ok)
	_quantity = 1
	_refresh_all(false)

	var entries := _get_current_entries()
	if entries.is_empty():
		_focus_command_phase(_sell_tab_btn if _current_tab == ShopTab.SELL else _buy_tab_btn, true)
		return
	if _current_tab == ShopTab.SELL:
		var still_exists := false
		for i in range(entries.size()):
			if str(entries[i]["kind"]) == kind and str(entries[i]["id"]) == gid:
				still_exists = true
				_selected_index = i
				break
		if not still_exists:
			_focus_list_phase(true)
			return
	_focus_detail_phase(true)
