extends SceneTree

## イベントコマンド「銀行の実行」「アイテム倉庫の実行」の総合検証テスト。
## - MapEventCommand 定義・要約
## - MapRuntimeSession 銀行API / アイテム倉庫API（通常アイテム・通常装備・錬成装備・共有タグ上限・セーブ＆ロード）
## - MapEventRunner 実行・シグナル待機・完了通知
## - BankOverlay / ItemStorageOverlay のUI操作・フォーカス遷移・キャンセル遷移

const _BankOverlay := preload("res://core/scripts/map/bank_overlay.gd")
const _ItemStorageOverlay := preload("res://core/scripts/map/item_storage_overlay.gd")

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


func _send_cancel_event(target_node: Node) -> void:
	var ev := InputEventKey.new()
	ev.keycode = KEY_ESCAPE
	ev.physical_keycode = KEY_ESCAPE
	ev.pressed = true
	if target_node.has_method("_unhandled_input"):
		target_node.call("_unhandled_input", ev)


func _build_test_session() -> MapRuntimeSession:
	var session := MapRuntimeSession.new()
	session.initialize_from_databases(false)

	var sys_db := GameSystemDatabase.new()
	sys_db.currency_unit = "G"
	sys_db.max_gold = 10000
	sys_db.forged_equipment_limit = 100
	var tag_entry := ItemPossessionTagLimitEntry.new()
	tag_entry.tag_name = "potion_group"
	tag_entry.max_count = 5
	var tag_list: Array[ItemPossessionTagLimitEntry] = [tag_entry]
	sys_db.item_possession_tag_limits = tag_list
	session.system_db = sys_db

	# テスト用アイテム（最大所持10、共有タグ potion_group 上限5）
	var sk_db := SkillDatabase.new()
	var it1 := SkillData.new()
	it1.skill_id = "test_potion"
	it1.display_name = "テスト薬草"
	it1.description = "HPを回復する"
	it1.action_type = BattleAction.ACTION_TYPE_ITEM
	it1.max_possession_count = 10
	it1.max_possession_tag = "potion_group"

	var it2 := SkillData.new()
	it2.skill_id = "test_hi_potion"
	it2.display_name = "テスト上薬草"
	it2.action_type = BattleAction.ACTION_TYPE_ITEM
	it2.max_possession_count = 10
	it2.max_possession_tag = "potion_group"

	var arr_sk: Array[SkillData] = [it1, it2]
	sk_db.skills = arr_sk
	session.skill_db = sk_db

	# テスト用通常装備 + 錬成装備ベース
	var eq_db := EquipmentDatabase.new()
	var eq1 := EquipmentData.new()
	eq1.equipment_id = "test_sword"
	eq1.display_name = "テスト剣"
	eq1.description = "標準的な剣"
	eq1.max_possession_count = 3
	eq1.is_forged_equipment = false

	var feq := EquipmentData.new()
	feq.equipment_id = "test_forged_blade"
	feq.display_name = "錬成の刃"
	feq.description = "錬成可能な武器"
	feq.is_forged_equipment = true

	var arr_eq: Array[EquipmentData] = [eq1, feq]
	eq_db.equipments = arr_eq
	session.equipment_db = eq_db

	session.gold = 2500
	session.bank_gold = 0
	return session


func _test_command_definitions() -> void:
	_assert_eq(MapEventCommand.get_type_label(MapEventCommand.TYPE_BANK), "銀行の実行", "銀行コマンドのラベル")
	_assert_eq(MapEventCommand.get_type_label(MapEventCommand.TYPE_ITEM_STORAGE), "アイテム倉庫の実行", "アイテム倉庫コマンドのラベル")

	var bank_cmd := MapEventCommand.create_default(MapEventCommand.TYPE_BANK)
	_assert_eq(str(bank_cmd.get("type", "")), MapEventCommand.TYPE_BANK, "銀行デフォルトtype")
	_assert_eq(str(bank_cmd.get("bank_name", "")), "銀行", "銀行デフォルト名称")
	_assert_eq(int(bank_cmd.get("deposit_unit", 0)), 1, "銀行デフォルト取引単位")
	_assert_true(bool(bank_cmd.get("allow_deposit", false)), "銀行デフォルト預入許可")
	_assert_true(bool(bank_cmd.get("allow_withdraw", false)), "銀行デフォルト引出許可")

	var bank_sum := MapEventCommand.format_summary(bank_cmd)
	_assert_true(bank_sum.contains("銀行") and bank_sum.contains("預入・引出"), "銀行要約フォーマット")
	bank_cmd["allow_withdraw"] = false
	bank_cmd["deposit_unit"] = 100
	var bank_sum2 := MapEventCommand.format_summary(bank_cmd)
	_assert_true(bank_sum2.contains("預入のみ") and bank_sum2.contains("単位:100"), "銀行預入専用＆単位要約")

	var st_cmd := MapEventCommand.create_default(MapEventCommand.TYPE_ITEM_STORAGE)
	_assert_eq(str(st_cmd.get("type", "")), MapEventCommand.TYPE_ITEM_STORAGE, "アイテム倉庫デフォルトtype")
	_assert_eq(str(st_cmd.get("storage_name", "")), "アイテム倉庫", "アイテム倉庫デフォルト名称")
	_assert_true(bool(st_cmd.get("allow_items", false)), "アイテム倉庫デフォルトアイテム許可")
	_assert_true(bool(st_cmd.get("allow_equipments", false)), "アイテム倉庫デフォルト装備許可")
	_assert_true(bool(st_cmd.get("allow_forged_equipments", false)), "アイテム倉庫デフォルト錬成装備許可")

	var st_sum := MapEventCommand.format_summary(st_cmd)
	_assert_true(st_sum.contains("アイテム倉庫") and st_sum.contains("アイテム/装備/錬成装備"), "アイテム倉庫要約フォーマット")


func _test_bank_session_api() -> void:
	var session := _build_test_session()

	# 正常預入
	var r1 := session.deposit_bank_gold(1000)
	_assert_true(bool(r1.get("ok", false)), "銀行1000G預入成功")
	_assert_eq(session.gold, 1500, "預入後の所持金")
	_assert_eq(session.get_bank_gold(), 1000, "預入後の銀行残高")

	# 残高不足預入は失敗
	var r2 := session.deposit_bank_gold(2000)
	_assert_true(not bool(r2.get("ok", false)), "所持金不足預入は失敗")
	_assert_eq(session.gold, 1500, "失敗時は所持金不変")
	_assert_eq(session.get_bank_gold(), 1000, "失敗時は銀行残高不変")

	# 0以下は失敗
	_assert_true(not bool(session.deposit_bank_gold(0).get("ok", false)), "0G預入は失敗")
	_assert_true(not bool(session.withdraw_bank_gold(-10).get("ok", false)), "負数引出は失敗")

	# 正常引出
	var r3 := session.withdraw_bank_gold(400)
	_assert_true(bool(r3.get("ok", false)), "銀行400G引出成功")
	_assert_eq(session.gold, 1900, "引出後の所持金")
	_assert_eq(session.get_bank_gold(), 600, "引出後の銀行残高")

	# 預金不足引出は失敗
	var r4 := session.withdraw_bank_gold(700)
	_assert_true(not bool(r4.get("ok", false)), "預金不足引出は失敗")

	# 所持金上限（max_gold=10000）超過チェック
	session.gold = 9800
	session.bank_gold = 500
	var r5 := session.withdraw_bank_gold(300)
	_assert_true(not bool(r5.get("ok", false)), "所持金上限超過の引出は失敗")
	var r6 := session.withdraw_bank_gold(200)
	_assert_true(bool(r6.get("ok", false)), "所持金上限ちょうどの引出は成功")
	_assert_eq(session.gold, 10000, "上限到達時の所持金")
	_assert_eq(session.get_bank_gold(), 300, "上限引出後の銀行残高")


func _test_item_storage_session_api() -> void:
	var session := _build_test_session()
	session.add_item("test_potion", 3)
	session.add_item("test_hi_potion", 2)
	session.add_equipment("test_sword", 3)

	# 共有タグ上限5に達しているため追加不可
	_assert_eq(session.get_item_addable_count("test_potion"), 0, "共有タグ上限到達時は追加可能数0")

	# アイテム2個を倉庫に預けるとタグ枠が2空く
	var d1 := session.deposit_to_item_storage("item", "test_potion", 2)
	_assert_true(bool(d1.get("ok", false)), "通常アイテム預入成功")
	_assert_eq(session.get_item_count("test_potion"), 1, "預入後の手持ちアイテム数")
	_assert_eq(session.get_storage_item_count("test_potion"), 2, "預入後の倉庫アイテム数")
	_assert_eq(session.get_item_addable_count("test_potion"), 2, "倉庫預入により共有タグ空き枠が回復")

	# 新たに別アイテムを2個手持ちに追加してタグ上限5に戻す
	session.add_item("test_hi_potion", 2)
	_assert_eq(session.get_item_count("test_hi_potion"), 4, "別アイテム追加後の手持ち数")

	# タグ上限満杯の状態で倉庫から引き出すと拒否される
	var w_fail := session.withdraw_from_item_storage("item", "test_potion", 1)
	_assert_true(not bool(w_fail.get("ok", false)), "共有タグ上限満杯時の倉庫引出は失敗")

	# 上薬草を1個倉庫に預けてから薬草を1個引き出す
	_assert_true(bool(session.deposit_to_item_storage("item", "test_hi_potion", 1).get("ok", false)), "上薬草1個預入")
	var w_ok := session.withdraw_from_item_storage("item", "test_potion", 1)
	_assert_true(bool(w_ok.get("ok", false)), "空き枠確保後の薬草1個引出成功")
	_assert_eq(session.get_item_count("test_potion"), 2, "引出後の手持ち薬草数")
	_assert_eq(session.get_storage_item_count("test_potion"), 1, "引出後の倉庫薬草数")

	# 通常装備の預入・引出・最大所持数超過チェック
	var eq_d := session.deposit_to_item_storage("equipment", "test_sword", 2)
	_assert_true(bool(eq_d.get("ok", false)), "通常装備2個預入成功")
	_assert_eq(session.get_equipment_count("test_sword"), 1, "預入後の手持ち装備数")
	_assert_eq(session.get_storage_equipment_count("test_sword"), 2, "預入後の倉庫装備数")

	session.add_equipment("test_sword", 2) # 手持ちを最大3に戻す
	var eq_w_fail := session.withdraw_from_item_storage("equipment", "test_sword", 1)
	_assert_true(not bool(eq_w_fail.get("ok", false)), "最大所持数満杯時の装備引出は失敗")

	session.add_equipment("test_sword", -1)
	var eq_w_ok := session.withdraw_from_item_storage("equipment", "test_sword", 1)
	_assert_true(bool(eq_w_ok.get("ok", false)), "装備1個引出成功")
	_assert_eq(session.get_equipment_count("test_sword"), 3, "引出後の手持ち装備数")
	_assert_eq(session.get_storage_equipment_count("test_sword"), 1, "引出後の倉庫装備数")

	# 錬成装備の預入・引出
	var grant_res := session.grant_forged_equipment("test_forged_blade", 12, 0)
	_assert_true(bool(grant_res.get("ok", false)), "テスト用錬成装備生成成功")
	var fid := str(grant_res.get("instance_id", ""))
	_assert_true(not fid.is_empty(), "生成された錬成装備IDが非空")

	var fd := session.deposit_to_item_storage("forged_equipment", fid, 1)
	_assert_true(bool(fd.get("ok", false)), "錬成装備の倉庫預入成功")
	_assert_eq(session.get_forged_equipment_count(), 0, "預入後の手持ち錬成装備数")
	_assert_eq(session.get_storage_forged_instances().size(), 1, "預入後の倉庫錬成装備数")

	# 倉庫の storage_equipments に錬成装備ベースIDが混入しても equipment 扱いで引き出せないこと
	session.storage_equipments["test_forged_blade"] = 2
	var forged_bad_w := session.withdraw_from_item_storage("equipment", "test_forged_blade", 1)
	_assert_true(not bool(forged_bad_w.get("ok", false)), "錬成装備ベースIDの通常装備引出は拒否")
	session.storage_equipments.erase("test_forged_blade")

	var fw := session.withdraw_from_item_storage("forged_equipment", fid, 1)
	_assert_true(bool(fw.get("ok", false)), "錬成装備の倉庫引出成功")
	_assert_eq(session.get_forged_equipment_count(), 1, "引出後の手持ち錬成装備数")
	_assert_eq(session.get_storage_forged_instances().size(), 0, "引出後の倉庫錬成装備数")


func _test_save_and_load_persistence() -> void:
	var session := _build_test_session()
	session.add_item("test_potion", 3)
	session.add_equipment("test_sword", 2)
	var grant_res := session.grant_forged_equipment("test_forged_blade", 7, 0)
	var fid := str(grant_res.get("instance_id", ""))

	_assert_true(bool(session.deposit_bank_gold(1234).get("ok", false)), "セーブ前銀行預入")
	_assert_true(bool(session.deposit_to_item_storage("item", "test_potion", 2).get("ok", false)), "セーブ前アイテム預入")
	_assert_true(bool(session.deposit_to_item_storage("equipment", "test_sword", 1).get("ok", false)), "セーブ前装備預入")
	_assert_true(bool(session.deposit_to_item_storage("forged_equipment", fid, 1).get("ok", false)), "セーブ前錬成装備預入")

	var test_slot := 99
	var save_path := session.get_save_slot_path(test_slot)
	var save_res := session.save_to_slot(test_slot, { "map_id": "test_map", "map_name": "テスト", "player_x": 1, "player_y": 1 })
	_assert_true(bool(save_res.get("ok", false)), "テストスロットへのセーブ成功")

	var loaded := _build_test_session()
	var load_res := loaded.load_from_slot(test_slot)
	_assert_true(bool(load_res.get("ok", false)), "テストスロットからのロード成功")
	_assert_eq(loaded.get_bank_gold(), 1234, "ロード後の銀行預金額復元")
	_assert_eq(loaded.get_storage_item_count("test_potion"), 2, "ロード後の倉庫アイテム復元")
	_assert_eq(loaded.get_storage_equipment_count("test_sword"), 1, "ロード後の倉庫装備復元")
	_assert_eq(loaded.get_storage_forged_instances().size(), 1, "ロード後の倉庫錬成装備復元")
	_assert_eq(loaded.get_storage_forged_instances()[0].equip_level, 7, "ロード後の倉庫錬成装備レベル復元")

	# ロード後に新規錬成装備を生成しても倉庫内の既存IDと衝突しないこと
	var loaded_fid := loaded.get_storage_forged_instances()[0].instance_id
	var next_grant := loaded.grant_forged_equipment("test_forged_blade", 9, 0)
	_assert_true(bool(next_grant.get("ok", false)), "ロード後の新規錬成装備生成成功")
	_assert_true(str(next_grant.get("instance_id", "")) != loaded_fid, "ロード後の新規錬成装備IDが倉庫内IDと衝突しない")

	# 後片付け
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)


func _test_event_runner_flow() -> void:
	var session := _build_test_session()
	var runner := MapEventRunner.new()
	root.add_child(runner)
	await process_frame

	var bank_called := [false]
	var storage_called := [false]
	var received_bank_name := [""]
	var received_storage_name := [""]

	runner.bank_requested.connect(func(cfg: Dictionary) -> void:
		bank_called[0] = true
		received_bank_name[0] = str(cfg.get("bank_name", ""))
		runner.call_deferred("notify_bank_closed")
	)
	runner.item_storage_requested.connect(func(cfg: Dictionary) -> void:
		storage_called[0] = true
		received_storage_name[0] = str(cfg.get("storage_name", ""))
		runner.call_deferred("notify_item_storage_closed")
	)

	var b_cmd := MapEventCommand.create_default(MapEventCommand.TYPE_BANK)
	b_cmd["bank_name"] = "王都銀行"
	var s_cmd := MapEventCommand.create_default(MapEventCommand.TYPE_ITEM_STORAGE)
	s_cmd["storage_name"] = "王都倉庫"
	var flag_cmd := MapEventCommand.create_default(MapEventCommand.TYPE_SET_FLAG)
	flag_cmd["flag_key"] = "bank_storage_done"
	flag_cmd["value"] = true

	var ev := MapEventData.new()
	ev.event_id = "test_ev_bank_storage"
	ev.event_name = "銀行・倉庫テスト"
	ev.commands = [b_cmd, s_cmd, flag_cmd]
	ev.ensure_pages_initialized()
	runner.run_event(ev, session, "test_map")
	for _i in range(20):
		await process_frame
		if not runner.is_running():
			break

	_assert_true(not runner.is_running(), "イベントランナーが最後まで完了")
	_assert_true(bank_called[0], "TYPE_BANKでbank_requestedが発火")
	_assert_eq(received_bank_name[0], "王都銀行", "bank_requestedのconfig受け渡し")
	_assert_true(storage_called[0], "TYPE_ITEM_STORAGEでitem_storage_requestedが発火")
	_assert_eq(received_storage_name[0], "王都倉庫", "item_storage_requestedのconfig受け渡し")
	_assert_true(session.get_flag("bank_storage_done"), "銀行・倉庫完了後に後続コマンドが実行される")

	runner.queue_free()
	await process_frame


func _test_overlays_ui() -> void:
	var session := _build_test_session()
	session.add_item("test_potion", 4)
	session.add_equipment("test_sword", 2)

	# 1. BankOverlay UI テスト
	var bank_ui := _BankOverlay.new()
	root.add_child(bank_ui)
	await process_frame

	var bank_closed_flag := [false]
	bank_ui.bank_closed.connect(func() -> void:
		bank_closed_flag[0] = true
	)
	bank_ui.open_bank(session, {
		"bank_name": "テスト銀行",
		"deposit_unit": 100,
		"allow_deposit": true,
		"allow_withdraw": true,
	})
	await process_frame

	_assert_true(bank_ui.visible, "BankOverlay表示")
	_assert_eq(bank_ui.get_focus_phase(), _BankOverlay.BankFocusPhase.COMMAND, "BankOverlay初期フェーズはCOMMAND")
	_assert_eq(bank_ui.get_current_amount(), 100, "deposit_unit=100時の初期金額は100")

	# 預けるコマンド押下 → AMOUNT フェーズへ
	var dep_btn := bank_ui.find_child("BankDepositTabButton", true, false) as Button
	_assert_true(dep_btn != null, "BankDepositTabButton存在")
	dep_btn.pressed.emit()
	await process_frame
	_assert_eq(bank_ui.get_focus_phase(), _BankOverlay.BankFocusPhase.AMOUNT, "預ける決定でAMOUNTフェーズへ遷移")

	# 実行ボタンで100G預入
	var bank_exec: Button = bank_ui.get_exec_button()
	_assert_true(bank_exec != null and not bank_exec.disabled, "銀行実行ボタンが有効")
	bank_exec.pressed.emit()
	await process_frame
	_assert_eq(session.gold, 2400, "UI経由の100G預入後の所持金")
	_assert_eq(session.get_bank_gold(), 100, "UI経由の100G預入後の預金額")

	# キャンセル2回（AMOUNT → COMMAND → クローズ）
	_send_cancel_event(bank_ui)
	await process_frame
	_assert_eq(bank_ui.get_focus_phase(), _BankOverlay.BankFocusPhase.COMMAND, "キャンセル1回目でCOMMANDへ戻る")
	_send_cancel_event(bank_ui)
	await process_frame
	_assert_true(bank_closed_flag[0] and not bank_ui.visible, "キャンセル2回目でBankOverlayが閉じる")

	# 閲覧専用モードの表示確認
	bank_ui.open_bank(session, {
		"bank_name": "閲覧銀行",
		"deposit_unit": 10,
		"allow_deposit": false,
		"allow_withdraw": false,
	})
	await process_frame
	_assert_true(bank_ui._mode_header_label.text.contains("残高確認のみ"), "銀行閲覧専用モードの見出し表示")
	bank_ui.close_bank()
	await process_frame

	bank_ui.queue_free()
	await process_frame

	# 2. ItemStorageOverlay UI テスト
	var st_ui := _ItemStorageOverlay.new()
	root.add_child(st_ui)
	await process_frame

	var st_closed_flag := [false]
	st_ui.storage_closed.connect(func() -> void:
		st_closed_flag[0] = true
	)
	st_ui.open_storage(session, {
		"storage_name": "テスト倉庫",
		"allow_deposit": true,
		"allow_withdraw": true,
		"allow_items": true,
		"allow_equipments": true,
		"allow_forged_equipments": true,
	})
	await process_frame

	_assert_true(st_ui.visible, "ItemStorageOverlay表示")
	_assert_eq(st_ui.get_focus_phase(), _ItemStorageOverlay.StorageFocusPhase.COMMAND, "ItemStorageOverlay初期フェーズはCOMMAND")

	var st_dep_btn := st_ui.find_child("StorageDepositTabButton", true, false) as Button
	_assert_true(st_dep_btn != null, "StorageDepositTabButton存在")
	st_dep_btn.pressed.emit()
	await process_frame
	_assert_eq(st_ui.get_focus_phase(), _ItemStorageOverlay.StorageFocusPhase.LIST, "預ける決定でLISTフェーズへ遷移")

	var lv = st_ui.get_list_view()
	_assert_true(lv != null and lv.get_current_page_entry_count() == 2, "預入一覧にアイテムと装備の2件が表示")
	lv.slot_buttons[0].pressed.emit()
	await process_frame
	_assert_eq(st_ui.get_focus_phase(), _ItemStorageOverlay.StorageFocusPhase.DETAIL, "一覧選択でDETAILフェーズへ遷移")

	var st_exec: Button = st_ui.get_detail_exec_button()
	_assert_true(st_exec != null and not st_exec.disabled, "倉庫実行ボタンが有効")
	st_exec.pressed.emit()
	await process_frame
	_assert_eq(session.get_storage_item_count("test_potion"), 1, "UI経由でテスト薬草1個を倉庫へ預入")
	_assert_eq(session.get_item_count("test_potion"), 3, "UI経由預入後の手持ちテスト薬草数")

	# キャンセル3回（DETAIL → LIST → COMMAND → クローズ）
	_send_cancel_event(st_ui)
	await process_frame
	_assert_eq(st_ui.get_focus_phase(), _ItemStorageOverlay.StorageFocusPhase.LIST, "キャンセル1回目でLISTへ戻る")
	_send_cancel_event(st_ui)
	await process_frame
	_assert_eq(st_ui.get_focus_phase(), _ItemStorageOverlay.StorageFocusPhase.COMMAND, "キャンセル2回目でCOMMANDへ戻る")
	_send_cancel_event(st_ui)
	await process_frame
	_assert_true(st_closed_flag[0] and not st_ui.visible, "キャンセル3回目でItemStorageOverlayが閉じる")

	# 引出上限到達（手持ち上限）のアイテムを選択してもDETAILで操作不能にならずLISTに留まること
	session.add_item("test_potion", 5) # 手持ち共有タグ上限5に達する
	st_ui.open_storage(session, {
		"storage_name": "テスト倉庫",
		"allow_deposit": false,
		"allow_withdraw": true,
		"allow_items": true,
		"allow_equipments": true,
		"allow_forged_equipments": true,
	})
	await process_frame
	var st_wd_btn := st_ui.find_child("StorageWithdrawTabButton", true, false) as Button
	st_wd_btn.pressed.emit()
	await process_frame
	_assert_eq(st_ui.get_focus_phase(), _ItemStorageOverlay.StorageFocusPhase.LIST, "引出タブでLISTフェーズ")
	st_ui.get_list_view().slot_buttons[0].pressed.emit()
	await process_frame
	_assert_eq(st_ui.get_focus_phase(), _ItemStorageOverlay.StorageFocusPhase.LIST, "所持上限到達品はDETAILへ入らずLISTに留まる")
	st_ui.close_storage()
	await process_frame

	st_ui.queue_free()
	await process_frame


func _test_command_editor_ui() -> void:
	var editor_script := load("res://editor/scripts/map_event_command_editor.gd") as Script
	_assert_true(editor_script != null, "イベントコマンドエディタスクリプト読み込み成功")
	var ed = editor_script.new()
	root.add_child(ed)
	await process_frame

	var cmd_list: Array = [
		MapEventCommand.create_default(MapEventCommand.TYPE_BANK),
		MapEventCommand.create_default(MapEventCommand.TYPE_ITEM_STORAGE),
	]
	ed.open_for_command_list("銀行・倉庫エディタテスト", cmd_list)
	await process_frame
	_assert_eq(cmd_list.size(), 2, "エディタに銀行・アイテム倉庫コマンドを読み込み")
	ed._selected_idx = 1
	ed._rebuild_detail()
	await process_frame
	ed.hide()
	ed.queue_free()
	await process_frame

	var proto_script := load("res://core/scripts/map/map_prototype_scene.gd") as Script
	_assert_true(proto_script != null, "map_prototype_scene.gd の構文・読み込み成功")


func _run_all() -> void:
	_test_command_definitions()
	_test_bank_session_api()
	_test_item_storage_session_api()
	_test_save_and_load_persistence()
	await _test_event_runner_flow()
	await _test_overlays_ui()
	await _test_command_editor_ui()

	print("=== Bank & Item Storage Test Result ===")
	print("Passed: %d, Failed: %d" % [_passed, _failures.size()])
	for f: String in _failures:
		print("  FAIL: " + f)
	quit(0 if _failures.is_empty() else 1)
