extends SceneTree

## 状態異常DBポップアップ設定項目 & 戦闘時ポップアップ表示システムの総合検証テスト。

const _BattlePopupLayer := preload("res://core/scripts/battle/battle_popup_layer.gd")
const _DatabaseEditorScene := preload("res://editor/scenes/database_editor_scene.tscn")
const _BattleTestScene := preload("res://core/scenes/battle/battle_test_scene.tscn")

var _pass_count: int = 0
var _fail_count: int = 0


func _init() -> void:
	call_deferred("_run_all")


func _check(cond: bool, msg: String) -> void:
	if cond:
		_pass_count += 1
		print("[PASS] ", msg)
	else:
		_fail_count += 1
		printerr("[FAIL] ", msg)


func _run_all() -> void:
	await _test_status_popup_fields_and_legacy_compat()
	await _test_popup_layer_events_and_stagger()
	await _test_popup_editor_ui_and_battle_integration()

	print("RESULT: PASS=%d / FAIL=%d" % [_pass_count, _fail_count])
	quit(0 if _fail_count == 0 else 1)


func _test_status_popup_fields_and_legacy_compat() -> void:
	var st := StatusEffectData.new()
	_check(st.popup_enabled == true, "StatusEffectData.popup_enabled デフォルト値が true (ON)")
	_check(st.popup_display_name == "", "StatusEffectData.popup_display_name デフォルト値が空文字")

	st.popup_enabled = false
	st.popup_display_name = "どく"
	var tmp_path := "user://_tmp_status_popup_rt.tres"
	_check(ResourceSaver.save(st, tmp_path) == OK, "StatusEffectData の新2項目を保存できる")
	var rt := ResourceLoader.load(tmp_path) as StatusEffectData
	_check(rt != null and rt.popup_enabled == false and rt.popup_display_name == "どく", "保存/再読込で新2項目が保持される")
	if FileAccess.file_exists(tmp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_path))

	# 旧形式（新2項目なし）読込互換
	var legacy_path := "user://_tmp_legacy_status_popup.tres"
	var f := FileAccess.open(legacy_path, FileAccess.WRITE)
	f.store_string("""[gd_resource type="StatusEffectData" format=3]

[resource]
status_id = "legacy_poison"
display_name = "猛毒"
""")
	f.close()
	var legacy := ResourceLoader.load(legacy_path) as StatusEffectData
	_check(legacy != null and legacy.status_id == "legacy_poison", "旧形式 StatusEffectData をエラーなく読込できる")
	_check(legacy != null and legacy.popup_enabled == true, "旧形式 StatusEffectData の popup_enabled がデフォルト true")
	_check(legacy != null and legacy.popup_display_name == "", "旧形式 StatusEffectData の popup_display_name がデフォルト空文字")
	if FileAccess.file_exists(legacy_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(legacy_path))


func _test_popup_layer_events_and_stagger() -> void:
	var layer: Control = _BattlePopupLayer.new() as Control
	layer.size = Vector2(1280.0, 720.0)
	root.add_child(layer)
	await process_frame

	var status_db := StatusEffectDatabase.new()
	var s_poison := StatusEffectData.new()
	s_poison.status_id = "poison"
	s_poison.display_name = "毒状態"
	s_poison.is_debuff = true
	s_poison.popup_enabled = true
	s_poison.popup_display_name = "毒"

	var s_silent := StatusEffectData.new()
	s_silent.status_id = "silent_flag"
	s_silent.display_name = "内部フラグ"
	s_silent.popup_enabled = false

	var s_fallback := StatusEffectData.new()
	s_fallback.status_id = "burn"
	s_fallback.display_name = "火傷"
	s_fallback.popup_enabled = true
	s_fallback.popup_display_name = "" # 通常名へフォールバック

	status_db.status_effects = [s_poison, s_silent, s_fallback]

	var r_poison: Dictionary = _BattlePopupLayer.resolve_status_popup("毒状態", status_db)
	_check(bool(r_poison["show"]) and str(r_poison["label"]) == "毒", "popup_display_name 設定時はそれを優先表示")
	var r_silent: Dictionary = _BattlePopupLayer.resolve_status_popup("内部フラグ", status_db)
	_check(not bool(r_silent["show"]), "popup_enabled=false の状態異常は非表示")
	var r_fb: Dictionary = _BattlePopupLayer.resolve_status_popup("火傷", status_db)
	_check(bool(r_fb["show"]) and str(r_fb["label"]) == "火傷", "popup_display_name 空文字時は通常名にフォールバック")

	var resolver := func(bid: int) -> Vector2:
		return Vector2(400.0 if bid == 1 else 800.0, 260.0)

	# 対象1: クリティカルHPダメージ + MP回復 + 状態付与(毒/内部フラグ/火傷) + 状態解除(毒)
	# 対象2: MISS
	var res := {
		"succeeded": true,
		"actor_id": 0,
		"targets": [
			{
				"target_id": 1,
				"hp_delta": -150,
				"is_critical": true,
				"mp_delta": 20,
				"applied_statuses": [
					{ "name": "毒状態", "turns": 3 },
					{ "name": "内部フラグ", "turns": 3 },
					{ "name": "火傷", "turns": 2 },
				],
				"removed_statuses": ["毒状態", "内部フラグ"],
			},
			{
				"target_id": 2,
				"is_evaded": true,
			},
		],
	}

	var spawned: int = int(layer.call("spawn_for_action_result", res, resolver, status_db))
	# 対象1: crit dmg(1) + MP heal(1) + remove 毒(1) + apply 毒(1) + apply 火傷(1) = 5 (内部フラグ2件は除外)
	# 対象2: MISS(1) -> 合計 6
	_check(spawned == 6, "対象1(5件)+対象2(MISS 1件)=6件生成 (actual=%d)" % spawned)
	_check(int(layer.call("get_active_count")) == 2, "0F時点で各対象の1件目が即時表示 (actual=%d)" % int(layer.call("get_active_count")))
	_check(int(layer.call("get_pending_count")) == 4, "同時発生4件が重なり防止スタッガー待機中 (actual=%d)" % int(layer.call("get_pending_count")))

	# スタッガー経過で全件出現し、表示テキストが期待通りであること
	layer.call("_process", 0.5)
	_check(int(layer.call("get_pending_count")) == 0, "0.5s経過でスタッガー待機分がすべて出現")
	var texts := PackedStringArray()
	for ch in layer.get_children():
		if ch is Label:
			texts.push_back((ch as Label).text)
	_check(texts.has("150!"), "クリティカルダメージ '150!' が表示されている")
	_check(texts.has("MP +20"), "MP回復 'MP +20' が表示されている")
	_check(texts.has("+毒"), "カスタム表示名付与 '+毒' が表示されている")
	_check(texts.has("-毒"), "カスタム表示名解除 '-毒' が表示されている")
	_check(texts.has("+火傷"), "通常名フォールバック付与 '+火傷' が表示されている")
	_check(not texts.has("+内部フラグ") and not texts.has("-内部フラグ"), "popup_enabled=false の状態異常が表示されていない")
	_check(texts.has("MISS"), "回避 'MISS' が表示されている")

	# フェード完了後に全ノードが自動破棄されること
	layer.call("_process", 1.2)
	_check(int(layer.call("get_active_count")) == 0, "フェードアウト完了後に全ポップアップが自動破棄される")

	# clear_all() 安全性
	layer.call("spawn_for_action_result", res, resolver, status_db)
	layer.call("clear_all")
	_check(int(layer.call("get_active_count")) == 0 and int(layer.call("get_pending_count")) == 0, "clear_all() で残存・待機中ポップアップを安全に全消去")

	layer.queue_free()
	await process_frame


func _collect_labels_text(node: Node, out: PackedStringArray) -> void:
	for ch in node.get_children():
		if ch is Label:
			out.push_back((ch as Label).text)
		elif ch is CheckBox:
			out.push_back((ch as CheckBox).text)
		_collect_labels_text(ch, out)


func _test_popup_editor_ui_and_battle_integration() -> void:
	var editor: Control = _DatabaseEditorScene.instantiate() as Control
	root.add_child(editor)
	await process_frame
	await process_frame

	editor.call("_on_add_status")
	await process_frame
	var texts := PackedStringArray()
	_collect_labels_text(editor.get("_status_basic_box") as Node, texts)
	var joined := " | ".join(texts)
	_check(joined.contains("ポップアップの有無"), "状態異常DBエディタに『ポップアップの有無』欄がある")
	_check(joined.contains("ポップアップ表示名"), "状態異常DBエディタに『ポップアップ表示名』欄がある")
	editor.queue_free()
	await process_frame

	var ui: Control = _BattleTestScene.instantiate() as Control
	root.add_child(ui)
	await process_frame
	_check(ui.get("_popup_layer") != null, "戦闘画面に BattlePopupLayer が組み込まれている")
	# _on_action_popup_ready 経路を直接実行して BattleManager プロパティ参照エラーが無いことを確認
	var dummy_res := { "succeeded": true, "actor_id": -1, "targets": [{ "target_id": 1, "hp_delta": -42 }] }
	ui.call("_on_action_popup_ready", dummy_res)
	await process_frame
	var pl: Control = ui.get("_popup_layer") as Control
	_check(pl != null and int(pl.call("get_active_count")) == 1, "_on_action_popup_ready 経由でエラーなくポップアップが表示される")
	ui.queue_free()
	await process_frame
