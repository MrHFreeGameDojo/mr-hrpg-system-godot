extends Control
class_name MapShopScene

## マップ上で開くショップ画面（アイテム・装備の購入 / 売却）。
## イベントコマンド「ショップの実行」から呼び出され、商品ラインナップ・個別価格・
## 購入専用モード・装備プレビュー（装備条件 / EP / 能力値差）に対応する。

signal shop_closed()

enum ShopTab {
	BUY = 0,
	SELL = 1,
}

var _session: MapRuntimeSession = null
var _shop_name: String = "ショップ"
var _purchase_only: bool = false
var _goods_entries: Array[Dictionary] = [] # { kind, id, price }

var _current_tab: int = ShopTab.BUY
var _selected_index: int = -1
var _quantity: int = 1

var _title_label: Label = null
var _gold_label: Label = null
var _feedback_label: Label = null
var _buy_tab_btn: Button = null
var _sell_tab_btn: Button = null
var _close_btn: Button = null
var _list_box: VBoxContainer = null
var _detail_box: VBoxContainer = null


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()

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
	_purchase_only = bool(config.get("purchase_only", false))
	_goods_entries = _resolve_goods_entries(config.get("goods", []))
	_current_tab = ShopTab.BUY
	_selected_index = 0 if not _goods_entries.is_empty() else -1
	_quantity = 1
	visible = true
	_set_feedback("いらっしゃいませ！商品を選んでください（Esc キーで店を出ます）。", false)
	_refresh_all()


func close_shop() -> void:
	visible = false
	shop_closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if GameOptionsManager.is_cancel_pressed_event(event, false):
		close_shop()
		get_viewport().set_input_as_handled()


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
			var unit_price := 0
			if kind == "equipment":
				var eq := _session.get_equipment_data(gid)
				if eq == null:
					continue
				unit_price = maxi(0, int(entry.get("price", eq.price))) if use_custom else _session.get_default_equipment_price(gid)
			else:
				kind = "item"
				var item := _session.get_item_data(gid)
				if item == null:
					continue
				unit_price = maxi(0, int(entry.get("price", item.price))) if use_custom else _session.get_default_item_price(gid)
			result.append({
				"kind": kind,
				"id": gid,
				"price": unit_price,
			})
		return result

	# 商品リスト未指定時は DB の全アイテム・全装備を標準価格で自動陳列
	if _session.skill_db != null:
		for sk: SkillData in _session.skill_db.skills:
			if sk != null and sk.action_type == BattleAction.ACTION_TYPE_ITEM and not sk.skill_id.is_empty():
				result.append({
					"kind": "item",
					"id": sk.skill_id,
					"price": _session.get_default_item_price(sk.skill_id),
				})
	if _session.equipment_db != null:
		for eq: EquipmentData in _session.equipment_db.equipments:
			if eq != null and not eq.equipment_id.is_empty():
				result.append({
					"kind": "equipment",
					"id": eq.equipment_id,
					"price": _session.get_default_equipment_price(eq.equipment_id),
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

	# 上部ヘッダーバー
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
	_buy_tab_btn.text = "購入する"
	_buy_tab_btn.custom_minimum_size = Vector2(110, 38)
	_buy_tab_btn.pressed.connect(func() -> void:
		_current_tab = ShopTab.BUY
		_selected_index = 0
		_quantity = 1
		_refresh_all()
	)
	header_row.add_child(_buy_tab_btn)

	_sell_tab_btn = Button.new()
	_sell_tab_btn.text = "売却する"
	_sell_tab_btn.custom_minimum_size = Vector2(110, 38)
	_sell_tab_btn.pressed.connect(func() -> void:
		if _purchase_only:
			return
		_current_tab = ShopTab.SELL
		_selected_index = 0
		_quantity = 1
		_refresh_all()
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
	_close_btn.text = "店を出る (Esc)"
	_close_btn.custom_minimum_size = Vector2(128, 38)
	_close_btn.pressed.connect(close_shop)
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

	# メイン2ペイン（左: 商品/所持品リスト、右: 詳細・個数・装備比較）
	var split := HBoxContainer.new()
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 12)
	root_vbox.add_child(split)

	var left_panel := PanelContainer.new()
	left_panel.custom_minimum_size = Vector2(440, 0)
	left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	WindowSkinHelper.apply_window_style(left_panel, 8.0, 8.0, 8.0, 8.0)
	split.add_child(left_panel)

	var left_pad := MarginContainer.new()
	left_pad.add_theme_constant_override("margin_left", 10)
	left_pad.add_theme_constant_override("margin_top", 10)
	left_pad.add_theme_constant_override("margin_right", 10)
	left_pad.add_theme_constant_override("margin_bottom", 10)
	left_panel.add_child(left_pad)

	var left_scroll := ScrollContainer.new()
	left_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_pad.add_child(left_scroll)

	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 6)
	left_scroll.add_child(_list_box)
	WindowSkinHelper.attach_scroll_arrows(left_scroll, left_panel)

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
		var base_price := _session.get_default_item_price(iid)
		entries.append({
			"kind": "item",
			"id": iid,
			"price": MapRuntimeSession.get_sell_price(base_price),
		})

	var eq_ids: Array = _session.inventory_equipments.keys()
	eq_ids.sort()
	for raw_id in eq_ids:
		var eid := str(raw_id)
		var cnt := _session.get_equipment_count(eid)
		if cnt <= 0:
			continue
		var base_price := _session.get_default_equipment_price(eid)
		entries.append({
			"kind": "equipment",
			"id": eid,
			"price": MapRuntimeSession.get_sell_price(base_price),
		})
	return entries


func _refresh_all() -> void:
	if _session == null:
		return
	_title_label.text = _shop_name + ("（購入専用）" if _purchase_only else "")
	_gold_label.text = "所持金: %d G" % _session.gold
	WindowSkinHelper.apply_runtime_button_style(_buy_tab_btn, _current_tab == ShopTab.BUY, false, 10.0, 4.0, 10.0, 4.0)
	_sell_tab_btn.disabled = _purchase_only
	WindowSkinHelper.apply_runtime_button_style(_sell_tab_btn, _current_tab == ShopTab.SELL, _purchase_only, 10.0, 4.0, 10.0, 4.0)

	for child in _list_box.get_children():
		child.queue_free()
	for child in _detail_box.get_children():
		child.queue_free()

	var entries: Array[Dictionary] = _goods_entries if _current_tab == ShopTab.BUY else _collect_sell_entries()
	var hdr := Label.new()
	hdr.text = "販売商品一覧" if _current_tab == ShopTab.BUY else "売却できる所持品一覧"
	hdr.add_theme_color_override("font_color", Color(0.68, 0.88, 1.0))
	_list_box.add_child(hdr)

	if entries.is_empty():
		_selected_index = -1
		var empty_l := Label.new()
		empty_l.text = "（販売中の商品がありません）" if _current_tab == ShopTab.BUY else "（売却できる所持品がありません）"
		_list_box.add_child(empty_l)
		return

	_selected_index = clampi(_selected_index, 0, entries.size() - 1)

	for i in range(entries.size()):
		var e: Dictionary = entries[i]
		var kind := str(e["kind"])
		var gid := str(e["id"])
		var unit_price := int(e["price"])
		var owned := _session.get_equipment_count(gid) if kind == "equipment" else _session.get_item_count(gid)
		var max_own := _session.get_max_equipment_count(gid) if kind == "equipment" else _session.get_max_item_count(gid)
		var label_name := gid
		var tag := "[装備]" if kind == "equipment" else "[道具]"
		if kind == "equipment":
			var eq := _session.get_equipment_data(gid)
			if eq != null:
				label_name = eq.display_name
		else:
			var item := _session.get_item_data(gid)
			if item != null:
				label_name = item.display_name

		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(0, 38)
		btn.text = "%s %s   |   %d G   (所持: %d/%d)" % [tag, label_name, unit_price, owned, max_own]
		var is_unusable := (_current_tab == ShopTab.BUY and (_session.gold < unit_price or owned >= max_own))
		WindowSkinHelper.apply_runtime_button_style(btn, i == _selected_index, is_unusable, 10.0, 6.0, 10.0, 6.0)
		var idx := i
		btn.pressed.connect(func() -> void:
			_selected_index = idx
			_quantity = 1
			_refresh_all()
		)
		_list_box.add_child(btn)

	_rebuild_detail(entries[_selected_index])


func _rebuild_detail(entry: Dictionary) -> void:
	var kind := str(entry["kind"])
	var gid := str(entry["id"])
	var unit_price := int(entry["price"])
	var owned := _session.get_equipment_count(gid) if kind == "equipment" else _session.get_item_count(gid)
	var max_own := _session.get_max_equipment_count(gid) if kind == "equipment" else _session.get_max_item_count(gid)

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

	var title := Label.new()
	title.text = "%s   （単価: %d G / 所持数: %d/%d）" % [dname, unit_price, owned, max_own]
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color(1.0, 0.94, 0.70))
	_detail_box.add_child(title)

	var desc_l := Label.new()
	desc_l.text = desc if not desc.is_empty() else "（説明なし）"
	desc_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(desc_l)

	# 売買数量コントロール
	var max_qty := 99
	var room := maxi(0, max_own - owned)
	if _current_tab == ShopTab.BUY:
		if unit_price > 0:
			max_qty = mini(99, mini(room, int(_session.gold / unit_price)))
		else:
			max_qty = mini(99, room)
	else:
		max_qty = owned

	if max_qty > 0:
		_quantity = clampi(_quantity, 1, max_qty)
	else:
		_quantity = 1

	_detail_box.add_child(HSeparator.new())

	var qty_row := HBoxContainer.new()
	qty_row.add_theme_constant_override("separation", 6)
	_detail_box.add_child(qty_row)

	var qty_lbl := Label.new()
	qty_lbl.text = "個数: %d   |   合計: %d G" % [_quantity, unit_price * _quantity]
	qty_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	qty_lbl.add_theme_font_size_override("font_size", 15)
	qty_row.add_child(qty_lbl)

	var add_qty_btn := func(label_txt: String, delta: int, set_max: bool = false) -> void:
		var b := Button.new()
		b.text = label_txt
		b.custom_minimum_size = Vector2(48, 34)
		b.disabled = (max_qty <= 0)
		WindowSkinHelper.apply_runtime_button_style(b, false, b.disabled, 6.0, 4.0, 6.0, 4.0)
		b.pressed.connect(func() -> void:
			if set_max:
				_quantity = maxi(1, max_qty)
			else:
				_quantity = clampi(_quantity + delta, 1, maxi(1, max_qty))
			_refresh_all()
		)
		qty_row.add_child(b)

	add_qty_btn.call("-10", -10)
	add_qty_btn.call("-1", -1)
	add_qty_btn.call("+1", 1)
	add_qty_btn.call("+10", 10)
	add_qty_btn.call("最大", 0, true)

	var exec_btn := Button.new()
	exec_btn.custom_minimum_size = Vector2(0, 44)
	if _current_tab == ShopTab.BUY:
		exec_btn.text = "購入する（%d G）" % (unit_price * _quantity)
		exec_btn.disabled = (room <= 0 or _quantity > room or _session.gold < unit_price * _quantity)
		exec_btn.pressed.connect(func() -> void:
			var res := _session.buy_goods(kind, gid, unit_price, _quantity)
			_set_feedback(str(res.get("message", "")), not bool(res.get("ok", false)))
			_quantity = 1
			_refresh_all()
		)
	else:
		exec_btn.text = "売却する（+%d G）" % (unit_price * _quantity)
		exec_btn.disabled = (owned <= 0 or _quantity > owned)
		exec_btn.pressed.connect(func() -> void:
			var res := _session.sell_goods(kind, gid, unit_price, _quantity)
			_set_feedback(str(res.get("message", "")), not bool(res.get("ok", false)))
			_quantity = 1
			_refresh_all()
		)
	WindowSkinHelper.apply_runtime_button_style(exec_btn, false, exec_btn.disabled, 10.0, 6.0, 10.0, 6.0)
	_detail_box.add_child(exec_btn)

	# 装備品ならパーティ全員の装備可否・装備条件・EP確認を表示
	if eq_data != null and not _session.party.is_empty():
		_detail_box.add_child(HSeparator.new())
		var eq_hdr := Label.new()
		eq_hdr.text = "装備プレビュー（必要EP: %d / 装備可能箇所: %s）" % [
			eq_data.required_ep,
			", ".join(eq_data.equipable_slot_ids) if not eq_data.equipable_slot_ids.is_empty() else "全スロット",
		]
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
			var cond_ok := m.is_equip_condition_met(eq_data)
			var can_eq := not target_slot.is_empty() and m.can_equip(target_slot, eq_data)
			var state_str := "装備可能" if can_eq else ("装備条件未達" if not cond_ok else "装備不可/EP不足")
			var row_l := Label.new()
			row_l.text = "  %s (Lv.%d / 残EP:%d): %s" % [m.get_display_name(), m.get_level(), m.get_remaining_ep(), state_str]
			row_l.add_theme_font_size_override("font_size", 13)
			row_l.modulate = Color(0.62, 0.96, 0.72) if can_eq else Color(0.85, 0.65, 0.65)
			_detail_box.add_child(row_l)
