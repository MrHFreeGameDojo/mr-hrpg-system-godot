extends SceneTree

## ショップ使用通貨（所持金 / 変数通貨1〜3 / アイテム通貨1〜3）と
## システムDB・スキル（アイテム）価格拡張の総合検証テスト。

var _failures: Array[String] = []
var _passed: int = 0


func _init() -> void:
	call_deferred("_run_all")


func _assert_true(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failures.append(msg)
		push_error("[FAIL] " + msg)


func _assert_eq(actual: Variant, expected: Variant, msg: String) -> void:
	if actual == expected:
		_passed += 1
	else:
		_failures.append("%s (expected=%s actual=%s)" % [msg, str(expected), str(actual)])
		push_error("[FAIL] %s (expected=%s actual=%s)" % [msg, str(expected), str(actual)])


func _build_session() -> MapRuntimeSession:
	var session := MapRuntimeSession.new()
	session.initialize_from_databases(false)

	var sys_db := GameSystemDatabase.new()
	sys_db.currency_unit = "G"
	sys_db.max_gold = 999999
	sys_db.max_possession_count = 99

	# 変数通貨（4個入れても3個にクランプされること）
	var vc1 := ShopCurrencyEntry.new()
	vc1.target_id = "10"
	vc1.unit = "pt"
	var vc2 := ShopCurrencyEntry.new()
	vc2.target_id = "11"
	vc2.unit = "枚"
	var vc3 := ShopCurrencyEntry.new()
	vc3.target_id = "12"
	vc3.unit = "勲章"
	var vc4 := ShopCurrencyEntry.new()
	vc4.target_id = "13"
	vc4.unit = "過剰"
	var vc_arr: Array[ShopCurrencyEntry] = [vc1, vc2, vc3, vc4]
	sys_db.variable_currencies = vc_arr

	# アイテム通貨
	var ic1 := ShopCurrencyEntry.new()
	ic1.target_id = "coin_silver"
	ic1.unit = "銀貨"
	var ic2 := ShopCurrencyEntry.new()
	ic2.target_id = "coin_gold"
	ic2.unit = "金貨"
	var ic_arr: Array[ShopCurrencyEntry] = [ic1, ic2]
	sys_db.item_currencies = ic_arr

	session.system_db = sys_db

	# スキル（アイテム）
	var sk_db := SkillDatabase.new()
	var item_potion := SkillData.new()
	item_potion.skill_id = "potion"
	item_potion.display_name = "薬草"
	item_potion.action_type = BattleAction.ACTION_TYPE_ITEM
	item_potion.price = 100
	item_potion.sell_price = 40
	item_potion.price_var_1 = 20
	item_potion.sell_price_var_1 = 15
	item_potion.price_var_2 = 5
	item_potion.sell_price_var_2 = -1 # 標準計算（半額 -> 2）
	item_potion.price_var_3 = 50
	item_potion.sell_price_var_3 = 25
	item_potion.price_item_1 = 3
	item_potion.sell_price_item_1 = 2
	item_potion.price_item_2 = 1
	item_potion.sell_price_item_2 = 0
	item_potion.price_item_3 = 10
	item_potion.sell_price_item_3 = -1 # 標準計算（半額 -> 5）

	var coin_silver := SkillData.new()
	coin_silver.skill_id = "coin_silver"
	coin_silver.display_name = "銀のコイン"
	coin_silver.action_type = BattleAction.ACTION_TYPE_ITEM
	coin_silver.max_possession_count = 99

	var coin_gold := SkillData.new()
	coin_gold.skill_id = "coin_gold"
	coin_gold.display_name = "金のコイン"
	coin_gold.action_type = BattleAction.ACTION_TYPE_ITEM
	coin_gold.max_possession_count = 99

	var sk_arr: Array[SkillData] = [item_potion, coin_silver, coin_gold]
	sk_db.skills = sk_arr
	session.skill_db = sk_db

	# 装備（変数1〜3・アイテム1〜3の購入/売却価格）
	var eq_db := EquipmentDatabase.new()
	var eq_sword := EquipmentData.new()
	eq_sword.equipment_id = "test_currency_sword"
	eq_sword.display_name = "通貨検証の剣"
	eq_sword.price = 300
	eq_sword.sell_price = 120
	eq_sword.price_var_1 = 40
	eq_sword.sell_price_var_1 = 30
	eq_sword.price_var_2 = 15
	eq_sword.sell_price_var_2 = -1 # 半額 -> 7
	eq_sword.price_var_3 = 80
	eq_sword.sell_price_var_3 = 50
	eq_sword.price_item_1 = 4
	eq_sword.sell_price_item_1 = 2
	eq_sword.price_item_2 = 2
	eq_sword.sell_price_item_2 = 0
	eq_sword.price_item_3 = 12
	eq_sword.sell_price_item_3 = -1 # 半額 -> 6
	var eq_arr: Array[EquipmentData] = [eq_sword]
	eq_db.equipments = eq_arr
	session.equipment_db = eq_db

	session.gold = 500
	session.set_int_var("10", 100)
	session.set_int_var("11", 10)
	session.add_item("coin_silver", 10)
	session.add_item("coin_gold", 2)
	return session


func _test_db_and_command_definitions() -> void:
	var session := _build_session()
	_assert_eq(session.system_db.variable_currencies.size(), 3, "変数通貨は最大3個まで保持")
	_assert_eq(session.system_db.get_variable_currency(0).target_id, "10", "変数通貨1のtarget_id")
	_assert_eq(session.system_db.get_variable_currency(0).unit, "pt", "変数通貨1の単位")
	_assert_eq(session.system_db.get_item_currency(0).target_id, "coin_silver", "アイテム通貨1のtarget_id")
	_assert_eq(session.system_db.get_item_currency(0).unit, "銀貨", "アイテム通貨1の単位")
	_assert_true(session.system_db.get_variable_currency(3) == null, "変数通貨4番目はnull")

	var cmd := MapEventCommand.create_default(MapEventCommand.TYPE_SHOP)
	_assert_eq(str(cmd.get("currency_type", "")), "gold", "ショップデフォルト使用通貨はgold")
	cmd["currency_type"] = "var_1"
	var sum_v1 := MapEventCommand.format_summary(cmd)
	_assert_true(sum_v1.contains("通貨:変数通貨 1"), "要約に通貨名が表示される")
	cmd["currency_type"] = "item_2"
	var sum_i2 := MapEventCommand.format_summary(cmd)
	_assert_true(sum_i2.contains("通貨:アイテム通貨 2"), "要約にアイテム通貨名が表示される")


func _test_currency_prices_and_transactions() -> void:
	var session := _build_session()

	# 価格参照
	_assert_eq(session.get_default_item_price_for_currency("potion", "gold"), 100, "G購入価格")
	_assert_eq(session.get_effective_item_sell_price_for_currency("potion", "gold"), 40, "G売却価格")
	_assert_eq(session.get_default_item_price_for_currency("potion", "var_1"), 20, "変数1購入価格")
	_assert_eq(session.get_effective_item_sell_price_for_currency("potion", "var_1"), 15, "変数1売却価格")
	_assert_eq(session.get_default_item_price_for_currency("potion", "var_2"), 5, "変数2購入価格")
	_assert_eq(session.get_effective_item_sell_price_for_currency("potion", "var_2"), 2, "変数2売却価格(-1=標準半額)")
	_assert_eq(session.get_default_item_price_for_currency("potion", "item_1"), 3, "アイテム1購入価格")
	_assert_eq(session.get_effective_item_sell_price_for_currency("potion", "item_1"), 2, "アイテム1売却価格")
	_assert_eq(session.get_effective_item_sell_price_for_currency("potion", "item_2"), 0, "アイテム2売却価格(明示0)")
	_assert_eq(session.get_effective_item_sell_price_for_currency("potion", "item_3"), 5, "アイテム3売却価格(-1=標準半額)")

	# 装備の通貨別価格参照
	_assert_eq(session.get_default_equipment_price_for_currency("test_currency_sword", "gold"), 300, "装備G購入価格")
	_assert_eq(session.get_effective_equipment_sell_price_for_currency("test_currency_sword", "gold"), 120, "装備G売却価格")
	_assert_eq(session.get_default_equipment_price_for_currency("test_currency_sword", "var_1"), 40, "装備変数1購入価格")
	_assert_eq(session.get_effective_equipment_sell_price_for_currency("test_currency_sword", "var_1"), 30, "装備変数1売却価格")
	_assert_eq(session.get_effective_equipment_sell_price_for_currency("test_currency_sword", "var_2"), 7, "装備変数2売却価格(-1=標準半額)")
	_assert_eq(session.get_default_equipment_price_for_currency("test_currency_sword", "item_1"), 4, "装備アイテム1購入価格")
	_assert_eq(session.get_effective_equipment_sell_price_for_currency("test_currency_sword", "item_1"), 2, "装備アイテム1売却価格")
	_assert_eq(session.get_effective_equipment_sell_price_for_currency("test_currency_sword", "item_2"), 0, "装備アイテム2売却価格(明示0)")
	_assert_eq(session.get_effective_equipment_sell_price_for_currency("test_currency_sword", "item_3"), 6, "装備アイテム3売却価格(-1=標準半額)")

	# 変数通貨での装備購入・売却
	var evr1 := session.buy_goods_with_currency("equipment", "test_currency_sword", 40, 1, "var_1")
	_assert_true(bool(evr1.get("ok", false)), "変数通貨1で装備購入")
	_assert_eq(session.get_int_var("10"), 60, "装備購入後の変数1残高")
	_assert_eq(session.get_equipment_count("test_currency_sword"), 1, "装備購入後の所持数")
	var evr2 := session.sell_goods_with_currency("equipment", "test_currency_sword", 30, 1, "var_1")
	_assert_true(bool(evr2.get("ok", false)), "変数通貨1で装備売却")
	_assert_eq(session.get_int_var("10"), 90, "装備売却後の変数1残高")
	session.set_int_var("10", 100)

	# 変数通貨での購入・売却
	var vr1 := session.buy_goods_with_currency("item", "potion", 20, 3, "var_1")
	_assert_true(bool(vr1.get("ok", false)), "変数通貨1で薬草3個購入")
	_assert_eq(session.get_int_var("10"), 40, "購入後の変数1残高")
	_assert_eq(session.get_item_count("potion"), 3, "購入後の薬草所持数")
	_assert_eq(session.gold, 500, "変数通貨取引では所持金Gは変化しない")

	var vr2 := session.sell_goods_with_currency("item", "potion", 15, 1, "var_1")
	_assert_true(bool(vr2.get("ok", false)), "変数通貨1で薬草1個売却")
	_assert_eq(session.get_int_var("10"), 55, "売却後の変数1残高")
	_assert_eq(session.get_item_count("potion"), 2, "売却後の薬草所持数")

	# アイテム通貨での購入・売却
	var ir1 := session.buy_goods_with_currency("item", "potion", 3, 2, "item_1")
	_assert_true(bool(ir1.get("ok", false)), "アイテム通貨1で薬草2個購入")
	_assert_eq(session.get_item_count("coin_silver"), 4, "購入後の銀貨数")
	_assert_eq(session.get_item_count("potion"), 4, "購入後の薬草数")

	var ir_fail := session.buy_goods_with_currency("item", "potion", 3, 2, "item_1")
	_assert_true(not bool(ir_fail.get("ok", false)), "銀貨不足時の購入は失敗")

	var ir2 := session.sell_goods_with_currency("item", "potion", 2, 1, "item_1")
	_assert_true(bool(ir2.get("ok", false)), "アイテム通貨1で薬草1個売却")
	_assert_eq(session.get_item_count("coin_silver"), 6, "売却後の銀貨数")

	# 未設定のアイテム通貨3は拒否されること
	var uncfg := session.buy_goods_with_currency("item", "potion", 10, 1, "item_3")
	_assert_true(not bool(uncfg.get("ok", false)), "未設定アイテム通貨3は購入不可")

	# アイテム通貨の売却代金が通貨アイテム上限を超える場合は売却を拒否し消失を防ぐこと
	session.add_item("coin_silver", 99)
	_assert_eq(session.get_item_count("coin_silver"), 99, "銀貨を手持ち上限99個に設定")
	var over_sell := session.sell_goods_with_currency("item", "potion", 2, 1, "item_1")
	_assert_true(not bool(over_sell.get("ok", false)), "アイテム通貨上限超過の売却は拒否される")
	_assert_eq(session.get_item_count("potion"), 3, "売却拒否時は薬草が減らない")


func _test_shop_ui_with_currency() -> void:
	var session := _build_session()
	var shop_scene := load("res://core/scenes/map/map_shop_scene.tscn") as PackedScene
	_assert_true(shop_scene != null, "map_shop_scene.tscn 読み込み成功")
	var shop := shop_scene.instantiate() as MapShopScene
	root.add_child(shop)
	await process_frame

	shop.open_shop(session, {
		"shop_name": "銀貨交換所",
		"currency_type": "item_1",
		"purchase_only": false,
		"goods": [{ "kind": "item", "id": "potion", "use_custom_price": false }],
	})
	await process_frame

	_assert_true(shop._gold_label.text.contains("10 銀貨"), "ヘッダーにアイテム通貨残高と単位が表示")
	var buy_btn := shop.find_child("BuyCommandButton", true, false) as Button
	buy_btn.pressed.emit()
	await process_frame
	shop.get_list_view().slot_buttons[0].pressed.emit()
	await process_frame
	var exec_btn := shop.get_detail_exec_button()
	_assert_true(exec_btn != null and exec_btn.text.contains("3 銀貨"), "購入ボタンに銀貨単価が表示")
	exec_btn.pressed.emit()
	await process_frame
	_assert_eq(session.get_item_count("coin_silver"), 7, "ショップUI経由で購入後の銀貨数")
	_assert_eq(session.get_item_count("potion"), 1, "ショップUI経由で購入後の薬草数")

	# 変数通貨が負数でもクラッシュせず購入不可・max_qty==0になること
	session.set_int_var("10", -50)
	shop.open_shop(session, {
		"shop_name": "負数テスト店",
		"currency_type": "var_1",
		"purchase_only": false,
		"goods": [{ "kind": "item", "id": "potion", "use_custom_price": false }],
	})
	await process_frame
	_assert_eq(shop._detail_max_qty, 0, "負数の変数通貨では購入可能最大数が0")
	_assert_true(shop.get_detail_exec_button().disabled, "負数の変数通貨では購入ボタンが無効")
	session.set_int_var("10", 100)

	# 未設定通貨でショップを開いたときは警告フィードバックを表示すること
	shop.open_shop(session, {
		"shop_name": "未設定通貨店",
		"currency_type": "item_3",
		"purchase_only": false,
		"goods": [{ "kind": "item", "id": "potion", "use_custom_price": false }],
	})
	await process_frame
	_assert_true(shop._feedback_label.text.contains("未設定"), "未設定通貨ショップで警告フィードバック表示")

	shop.queue_free()
	await process_frame


func _test_editors_load_and_build() -> void:
	var cmd_ed_script := load("res://editor/scripts/map_event_command_editor.gd") as Script
	_assert_true(cmd_ed_script != null, "map_event_command_editor.gd 読み込み成功")
	var cmd_ed = cmd_ed_script.new()
	root.add_child(cmd_ed)
	await process_frame
	var cmd_list: Array = [MapEventCommand.create_default(MapEventCommand.TYPE_SHOP)]
	cmd_list[0]["currency_type"] = "var_1"
	var test_session := _build_session()
	var overrides := {
		"system_db": test_session.system_db,
		"skill_db": test_session.skill_db,
		"equipment_db": test_session.equipment_db,
	}
	cmd_ed.open_for_command_list("ショップ通貨テスト", cmd_list, false, overrides)
	await process_frame
	var found_cur_price_in_catalog := false
	for child in cmd_ed.find_children("*", "OptionButton", true, false):
		var ob := child as OptionButton
		if ob != null:
			for oi in range(ob.item_count):
				if ob.get_item_text(oi).contains("20pt") or ob.get_item_text(oi).contains("40pt"):
					found_cur_price_in_catalog = true
					break
	_assert_true(found_cur_price_in_catalog, "イベントコマンドエディタの商品カタログに通貨別価格・単位が表示される")
	cmd_ed.hide()
	cmd_ed.queue_free()
	await process_frame

	var db_ed_scene := load("res://editor/scenes/database_editor_scene.tscn") as PackedScene
	_assert_true(db_ed_scene != null, "database_editor_scene.tscn 読み込み成功")
	var db_ed := db_ed_scene.instantiate()
	root.add_child(db_ed)
	await process_frame
	await process_frame

	# システムDBの変数通貨プルダウンに通常変数名が表示されること
	var iv_db := IntVarNameDatabase.new()
	var iv1 := NamedKeyData.new()
	iv1.key_id = "10"
	iv1.display_name = "カジノコイン"
	var iv_arr: Array[NamedKeyData] = [iv1]
	iv_db.entries = iv_arr
	db_ed._int_var_name_db = iv_db
	var vc := ShopCurrencyEntry.new()
	vc.target_id = "10"
	vc.unit = "枚"
	var vcs: Array[ShopCurrencyEntry] = [vc]
	db_ed._system_db.variable_currencies = vcs
	db_ed._rebuild_system_detail()
	await process_frame

	var found_var_label := false
	var found_var_selected := false
	if db_ed._system_detail_box != null:
		for child in db_ed._system_detail_box.find_children("*", "OptionButton", true, false):
			var ob := child as OptionButton
			if ob != null:
				for oi in range(ob.item_count):
					var txt := ob.get_item_text(oi)
					if txt.contains("カジノコイン") and txt.contains("10"):
						found_var_label = true
						if ob.selected == oi:
							found_var_selected = true
						break
	_assert_true(found_var_label, "システムDB変数通貨プルダウンに通常変数名「カジノコイン (10)」が表示される")
	_assert_true(found_var_selected, "システムDB変数通貨プルダウンで設定中の通常変数「10」が選択状態になる")

	# 装備DBに「購入価格（G）」「売却価格（G）」および別通貨12項目ラベルが表示されること
	var eq_labels: Dictionary = {}
	if db_ed._equipment_basic_box != null:
		for lbl_node in db_ed._equipment_basic_box.find_children("*", "Label", true, false):
			var lb := lbl_node as Label
			if lb != null:
				eq_labels[lb.text] = true
	_assert_true(eq_labels.has("購入価格（G）"), "装備DBに「購入価格（G）」ラベルあり")
	_assert_true(eq_labels.has("売却価格（G） (-1以下=標準計算)"), "装備DBに「売却価格（G）」ラベルあり")
	_assert_true(eq_labels.has("購入価格（変数1）"), "装備DBに「購入価格（変数1）」ラベルあり")
	_assert_true(eq_labels.has("売却価格（アイテム3） (-1以下=標準計算)"), "装備DBに「売却価格（アイテム3）」ラベルあり")

	db_ed.queue_free()
	await process_frame


func _run_all() -> void:
	_test_db_and_command_definitions()
	_test_currency_prices_and_transactions()
	await _test_shop_ui_with_currency()
	await _test_editors_load_and_build()

	print("=== Shop Currency System Test Result ===")
	print("Passed: %d, Failed: %d" % [_passed, _failures.size()])
	for f: String in _failures:
		print("  FAIL: " + f)
	quit(0 if _failures.is_empty() else 1)
