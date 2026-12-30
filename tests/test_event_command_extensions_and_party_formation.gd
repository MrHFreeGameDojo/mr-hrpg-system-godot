extends SceneTree

const _PartyFormationOverlay := preload("res://core/scripts/map/party_formation_overlay.gd")

var _failed: int = 0

func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		printerr("[FAIL] ", msg)
		_failed += 1


func _initialize() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	var session := MapRuntimeSession.new()
	session.initialize_from_databases(false)

	# ---------------------------------------------------------
	# 1. 文章の表示：表示種別（暗くする・ノベル風）
	# ---------------------------------------------------------
	var style_ids: Array[int] = []
	for opt in MapEventCommand.TEXT_WINDOW_STYLE_OPTIONS:
		style_ids.append(int(opt["id"]))
	_assert_true(style_ids.has(2) and style_ids.has(3), "TEXT_WINDOW_STYLE_OPTIONS must include 2 (dim) and 3 (novel)")
	var cmd_dim := MapEventCommand.create_default(MapEventCommand.TYPE_SHOW_TEXT)
	cmd_dim["window_style"] = 2
	var cmd_novel := MapEventCommand.create_default(MapEventCommand.TYPE_SHOW_TEXT)
	cmd_novel["window_style"] = 3
	_assert_true(MapEventCommand.format_summary(cmd_dim).find("暗くする") >= 0, "format_summary should show 暗くする")
	_assert_true(MapEventCommand.format_summary(cmd_novel).find("ノベル風") >= 0, "format_summary should show ノベル風")

	# ---------------------------------------------------------
	# 2. ショップの実行：購入/売却価格倍率・個別価格乗算・売却専用モード
	# ---------------------------------------------------------
	var first_item_id := ""
	var first_item_default_price := 0
	if session.skill_db != null:
		for sk: SkillData in session.skill_db.skills:
			if sk != null and sk.action_type == BattleAction.ACTION_TYPE_ITEM and sk.price > 0:
				first_item_id = sk.skill_id
				first_item_default_price = session.get_default_item_price(first_item_id)
				break
	_assert_true(not first_item_id.is_empty(), "Need at least one priced item in skill_db")

	if not first_item_id.is_empty():
		session.add_item(first_item_id, 2)
		session.set_float_var("10", 1.5)
		session.set_float_var("11", 0.5)

		var shop := MapShopScene.new()
		root.add_child(shop)
		await process_frame

		# 2-a: 個別価格 200 × 購入倍率 150% (割合直接) = 300 / 売却倍率 小数点変数(0.5倍)
		shop.open_shop(session, {
			"shop_name": "テスト商店",
			"purchase_only": false,
			"sell_only": false,
			"buy_price_rate_mode": "percent",
			"buy_price_rate_percent": 150.0,
			"sell_price_rate_mode": "float_var",
			"sell_price_rate_var_key": "11",
			"goods": [
				{ "kind": "item", "id": first_item_id, "use_custom_price": true, "price": 200 },
			],
		})
		_assert_true(shop._goods_entries.size() == 1 and int(shop._goods_entries[0]["price"]) == 300,
			"Custom price 200 * 150%% must be 300, got: %s" % str(shop._goods_entries))
		var sell_entries := shop._collect_sell_entries()
		var expected_sell := maxi(0, int(round(float(session.get_effective_item_sell_price(first_item_id)) * 0.5)))
		var found_sell_price := -1
		for se in sell_entries:
			if str(se["id"]) == first_item_id:
				found_sell_price = int(se["price"])
		_assert_true(found_sell_price == expected_sell,
			"Sell price must be base_sell * 0.5 (%d), got %d" % [expected_sell, found_sell_price])

		# 2-b: 個別価格未設定（通常価格）× 小数点変数(1.5倍) + 売却専用モード
		shop.open_shop(session, {
			"shop_name": "買取専門店",
			"purchase_only": false,
			"sell_only": true,
			"buy_price_rate_mode": "float_var",
			"buy_price_rate_var_key": "10",
			"sell_price_rate_mode": "percent",
			"sell_price_rate_percent": 200.0,
			"goods": [
				{ "kind": "item", "id": first_item_id, "use_custom_price": false, "price": 9999 },
			],
		})
		var expected_buy := maxi(0, int(round(float(first_item_default_price) * 1.5)))
		_assert_true(shop._goods_entries.size() == 1 and int(shop._goods_entries[0]["price"]) == expected_buy,
			"Default price %d * 1.5 must be %d, got %s" % [first_item_default_price, expected_buy, str(shop._goods_entries)])
		_assert_true(shop._sell_only and shop._buy_tab_btn.disabled and shop._current_tab == MapShopScene.ShopTab.SELL,
			"Sell-only mode must disable buy tab and default to SELL tab")

		shop.queue_free()

	# ---------------------------------------------------------
	# 3. バトルの実行：マップエンカウント指定 & C++ BattleManager 報酬倍率
	# ---------------------------------------------------------
	var cmd_battle := MapEventCommand.create_default(MapEventCommand.TYPE_BATTLE)
	cmd_battle["enemy_troop_id"] = MapEventCommand.BATTLE_TROOP_MAP_ENCOUNTER
	cmd_battle["exp_rate_mode"] = "percent"
	cmd_battle["exp_rate_percent"] = 200.0
	cmd_battle["gold_rate_mode"] = "float_var"
	cmd_battle["gold_rate_var_key"] = "11" # 0.5
	cmd_battle["drop_rate_mode"] = "percent"
	cmd_battle["drop_rate_percent"] = 0.0
	_assert_true(MapEventCommand.format_summary(cmd_battle).find("マップのエンカウントと同じ") >= 0,
		"Battle summary should display マップのエンカウントと同じ")

	var exp_m := MapEventCommand.resolve_rate_multiplier(cmd_battle, "exp_rate_mode", "exp_rate_percent", "exp_rate_var_key", session, 100.0)
	var gold_m := MapEventCommand.resolve_rate_multiplier(cmd_battle, "gold_rate_mode", "gold_rate_percent", "gold_rate_var_key", session, 100.0)
	var drop_m := MapEventCommand.resolve_rate_multiplier(cmd_battle, "drop_rate_mode", "drop_rate_percent", "drop_rate_var_key", session, 100.0)
	_assert_true(is_equal_approx(exp_m, 2.0) and is_equal_approx(gold_m, 0.5) and is_equal_approx(drop_m, 0.0),
		"Battle rate multipliers mismatch: %f / %f / %f" % [exp_m, gold_m, drop_m])

	var bm := BattleManager.new()
	bm.set_event_reward_rate_multipliers(2.0, 0.5, 0.0)
	_assert_true(is_equal_approx(bm.get_event_exp_rate_multiplier(), 2.0), "BattleManager exp mult getter mismatch")
	_assert_true(is_equal_approx(bm.get_event_gold_rate_multiplier(), 0.5), "BattleManager gold mult getter mismatch")
	_assert_true(is_equal_approx(bm.get_event_drop_rate_multiplier(), 0.0), "BattleManager drop mult getter mismatch")
	bm.free()

	# ---------------------------------------------------------
	# 4. パーティメンバーの増減：控え関連3操作
	# ---------------------------------------------------------
	var ally_ids: Array[String] = []
	if session.battler_db != null:
		for b: BattlerData in session.battler_db.battlers:
			if b != null and b.is_ally and not b.battler_id.is_empty():
				ally_ids.append(b.battler_id)
	_assert_true(ally_ids.size() >= 3, "Need at least 3 ally battlers in DB for party/formation tests")

	if ally_ids.size() >= 3:
		var a1 := ally_ids[0]
		var a2 := ally_ids[1]
		var a3 := ally_ids[2]

		# a1 を戦闘へ加入
		MapEventCommand.apply_state_command({ "type": MapEventCommand.TYPE_CHANGE_PARTY, "actor_id": a1, "operation": "add" }, session)
		_assert_true(session.is_actor_in_party(a1) and not session.is_actor_in_standby(a1), "a1 should be in party")

		# a2 を「控えに入れる」で直接控えに追加
		MapEventCommand.apply_state_command({ "type": MapEventCommand.TYPE_CHANGE_PARTY, "actor_id": a2, "operation": "add_to_reserve" }, session)
		_assert_true(not session.is_actor_in_party(a2) and session.is_actor_in_standby(a2), "a2 should be in standby")

		# a3 は未加入なので「戦闘メンバーにいるなら控えに入れる」しても何もしない
		MapEventCommand.apply_state_command({ "type": MapEventCommand.TYPE_CHANGE_PARTY, "actor_id": a3, "operation": "move_party_to_reserve" }, session)
		_assert_true(not session.is_actor_in_party(a3) and not session.is_actor_in_standby(a3), "unjoined a3 must not enter standby")

		# a3 は控えにいないので「控えメンバーにいるなら戦闘メンバーに入れる」しても何もしない
		MapEventCommand.apply_state_command({ "type": MapEventCommand.TYPE_CHANGE_PARTY, "actor_id": a3, "operation": "move_reserve_to_party" }, session)
		_assert_true(not session.is_actor_in_party(a3), "unjoined a3 must not enter party")

		# a2 は控えにいるので「控えメンバーにいるなら戦闘メンバーに入れる」で戦闘メンバーへ移動
		MapEventCommand.apply_state_command({ "type": MapEventCommand.TYPE_CHANGE_PARTY, "actor_id": a2, "operation": "move_reserve_to_party" }, session)
		_assert_true(session.is_actor_in_party(a2) and not session.is_actor_in_standby(a2), "a2 should move from standby to party")

		# a2 は戦闘メンバーにいるので「戦闘メンバーにいるなら控えに入れる」で控えへ移動
		MapEventCommand.apply_state_command({ "type": MapEventCommand.TYPE_CHANGE_PARTY, "actor_id": a2, "operation": "move_party_to_reserve" }, session)
		_assert_true(not session.is_actor_in_party(a2) and session.is_actor_in_standby(a2), "a2 should move from party to standby")

		# ---------------------------------------------------------
		# 5. パーティ編成画面＆編成ルール（0人禁止・固定メンバー拒否）
		# ---------------------------------------------------------
		var cmd_form := MapEventCommand.create_default(MapEventCommand.TYPE_EXECUTE_PARTY_FORMATION)
		_assert_true(MapEventCommand.format_summary(cmd_form) == "◆パーティ編成の実行", "Party formation summary mismatch")

		# 現在: party = [a1], standby = [a2]
		# 5-a: 戦闘メンバーが1人の時に控えへ外そうとすると拒否（0人禁止）
		var res_zero := session.formation_swap_or_move("party", 0, "standby", -1)
		_assert_true(not bool(res_zero.get("ok", true)) and str(res_zero.get("reason", "")) == "party_min_one" and session.party.size() == 1,
			"Party must never become 0 members: %s" % str(res_zero))

		# 5-b: 編成固定メンバー a1 は控え a2 と入れ替え不可
		session.set_actor_formation_locked(a1, true)
		var res_lock := session.formation_swap_or_move("party", 0, "standby", 0)
		_assert_true(not bool(res_lock.get("ok", true)) and str(res_lock.get("reason", "")) == "actor_locked" and session.is_actor_in_party(a1),
			"Locked actor a1 must not be swapped: %s" % str(res_lock))

		# PartyFormationOverlay UI 側で固定メンバーを押しても選択状態にならないこと
		var overlay := _PartyFormationOverlay.new()
		root.add_child(overlay)
		await process_frame
		overlay.open_formation(session)
		overlay._on_slot_pressed("party", 0)
		_assert_true(overlay._selected_zone.is_empty(), "Clicking locked actor in PartyFormationOverlay must not select it")

		# 5-c: 固定解除後は a1 と a2 の入れ替え・a3 の参加・外しが正常に動作
		session.set_actor_formation_locked(a1, false)
		var res_swap := session.formation_swap_or_move("party", 0, "standby", 0)
		_assert_true(bool(res_swap.get("ok", false)) and session.is_actor_in_party(a2) and session.is_actor_in_standby(a1),
			"Unlocked swap party[0] <-> standby[0] should succeed: %s" % str(res_swap))

		# 控え a1 を戦闘空き枠へ参加 -> party = [a2, a1] (2人) -> a1 を控えへ外せる
		var res_join := session.formation_swap_or_move("standby", 0, "party", -1)
		_assert_true(bool(res_join.get("ok", false)) and session.party.size() == 2, "Joining from standby should succeed")
		var res_out := session.formation_swap_or_move("party", 1, "standby", -1)
		_assert_true(bool(res_out.get("ok", false)) and session.party.size() == 1 and session.is_actor_in_standby(a1),
			"Moving to standby when party size >= 2 should succeed")

		overlay.queue_free()

	if _failed > 0:
		printerr("FAILED: %d checks" % _failed)
		quit(1)
	else:
		print("[PASS] All event command extensions & party formation checks passed.")
		quit(0)
