extends SceneTree

## アニメーションパーツ色調3項目削除 & パーツ/セット表示ウェイトフレーム数追加の総合検証テスト。

const _BattleAnimationPlayer := preload("res://core/scripts/battle/battle_animation_player.gd")
const _EffectAnimationHelper := preload("res://core/scripts/common/effect_animation_helper.gd")
const _DatabaseEditorScene := preload("res://editor/scenes/database_editor_scene.tscn")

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
	await _test_data_structure_and_legacy_compat()
	await _test_part_and_set_wait_queue()
	await _test_controller_wait_calculation_and_followup()
	await _test_editor_ui_fields()

	print("RESULT: PASS=%d / FAIL=%d" % [_pass_count, _fail_count])
	quit(0 if _fail_count == 0 else 1)


func _test_data_structure_and_legacy_compat() -> void:
	var part := AnimationPartData.new()
	var prop_names := PackedStringArray()
	for p in part.get_property_list():
		prop_names.push_back(str(p["name"]))

	_check(not prop_names.has("hue"), "AnimationPartData から hue が削除されている")
	_check(not prop_names.has("saturation"), "AnimationPartData から saturation が削除されている")
	_check(not prop_names.has("brightness"), "AnimationPartData から brightness が削除されている")
	_check(prop_names.has("next_part_wait_frames"), "AnimationPartData に next_part_wait_frames が存在する")
	_check(part.next_part_wait_frames == 0, "next_part_wait_frames 既定値が 0")
	part.next_part_wait_frames = -10
	_check(part.next_part_wait_frames == 0, "next_part_wait_frames の負値が 0 にクランプされる")
	part.next_part_wait_frames = 24
	_check(part.next_part_wait_frames == 24, "next_part_wait_frames に正値を設定できる")

	var anim_set := AnimationSetData.new()
	_check(anim_set.next_set_wait_frames == 0, "next_set_wait_frames 既定値が 0")
	anim_set.next_set_wait_frames = -5
	_check(anim_set.next_set_wait_frames == 0, "next_set_wait_frames の負値が 0 にクランプされる")
	anim_set.next_set_wait_frames = 35
	_check(anim_set.next_set_wait_frames == 35, "next_set_wait_frames に正値を設定できる")

	# 旧形式（hue/saturation/brightness あり、新2項目なし）の .tres を読み込み、エラーなし & デフォルト0になること
	var legacy_part_path := "user://_tmp_legacy_anim_part.tres"
	var f1 := FileAccess.open(legacy_part_path, FileAccess.WRITE)
	f1.store_string("""[gd_resource type="AnimationPartData" format=3]

[resource]
part_id = "legacy_p1"
display_name = "旧パーツ"
hue = 45.0
saturation = 30.0
brightness = -20.0
""")
	f1.close()
	var loaded_p := ResourceLoader.load(legacy_part_path) as AnimationPartData
	_check(loaded_p != null and loaded_p.part_id == "legacy_p1", "旧形式 AnimationPartData をエラーなく読込できる")
	_check(loaded_p != null and loaded_p.next_part_wait_frames == 0, "旧形式パーツの next_part_wait_frames が既定値 0")
	if FileAccess.file_exists(legacy_part_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(legacy_part_path))

	var legacy_set_path := "user://_tmp_legacy_anim_set.tres"
	var f2 := FileAccess.open(legacy_set_path, FileAccess.WRITE)
	f2.store_string("""[gd_resource type="AnimationSetData" format=3]

[resource]
set_id = "legacy_s1"
display_name = "旧セット"
""")
	f2.close()
	var loaded_s := ResourceLoader.load(legacy_set_path) as AnimationSetData
	_check(loaded_s != null and loaded_s.set_id == "legacy_s1", "旧形式 AnimationSetData をエラーなく読込できる")
	_check(loaded_s != null and loaded_s.next_set_wait_frames == 0, "旧形式セットの next_set_wait_frames が既定値 0")
	if FileAccess.file_exists(legacy_set_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(legacy_set_path))

	# 新項目の保存/再読込ラウンドトリップ
	var rt_path := "user://_tmp_rt_anim_set.tres"
	_check(ResourceSaver.save(anim_set, rt_path) == OK, "AnimationSetData を保存できる")
	var rt_s := ResourceLoader.load(rt_path) as AnimationSetData
	_check(rt_s != null and rt_s.next_set_wait_frames == 35, "next_set_wait_frames が保存/再読込で保持される")
	if FileAccess.file_exists(rt_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(rt_path))


func _test_part_and_set_wait_queue() -> void:
	var eff_files: PackedStringArray = _EffectAnimationHelper.list_effect_files()
	if eff_files.is_empty():
		_check(false, "RTP effects フォルダに .efkefc が1件以上存在する")
		return
	var sample_eff := eff_files[0]

	var player: Node2D = _BattleAnimationPlayer.new() as Node2D
	root.add_child(player)
	await process_frame

	var part_db := AnimationPartDatabase.new()
	var p0 := AnimationPartData.new()
	p0.part_id = "p0"
	p0.display_name = "P0"
	p0.effect_file = sample_eff
	p0.next_part_wait_frames = 10

	var p1 := AnimationPartData.new()
	p1.part_id = "p1"
	p1.display_name = "P1"
	p1.effect_file = sample_eff
	p1.next_part_wait_frames = 0

	var p2 := AnimationPartData.new()
	p2.part_id = "p2"
	p2.display_name = "P2"
	p2.effect_file = sample_eff
	p2.next_part_wait_frames = 12

	var p3 := AnimationPartData.new()
	p3.part_id = "p3"
	p3.display_name = "P3"
	p3.effect_file = sample_eff
	p3.next_part_wait_frames = 0

	part_db.parts = [p0, p1, p2, p3]

	var s1 := AnimationSetData.new()
	s1.set_id = "s1"
	s1.display_name = "Set1"
	s1.initial_part_ids = PackedStringArray(["p0", "p1"])
	s1.per_target_part_ids = PackedStringArray(["p2", "p3"])
	s1.next_set_wait_frames = 15

	var resolver := func(_id: int, _anchor: int) -> Vector2: return Vector2(640.0, 360.0)
	var t_ids: Array[int] = [1, 2]
	var stats := {}
	var played: int = int(player.call("play_animation_set_by_ids", s1, 0, t_ids, resolver, Vector2(640.0, 360.0), part_db, AudioDatabase.new(), stats, 0))
	_check(played == 6, "セット全体で6件スケジュール (initial 2 + per_target 2*2, actual=%d)" % played)
	_check(int(player.call("get_pending_spawn_count")) == 5, "0F時点では P0 だけ即時再生し残り5件がウェイト待機中 (actual=%d)" % int(player.call("get_pending_spawn_count")))

	# 10F 経過（P1 x1 + P2 x2 が起動し、P3 x2 が残る）
	player.call("_process", 10.0 / 60.0 + 0.005)
	_check(int(player.call("get_pending_spawn_count")) == 2, "10F経過後に P1/P2x2 が起動し残り2件(P3x2)待機 (actual=%d)" % int(player.call("get_pending_spawn_count")))

	# さらに 12F 経過（P3 x2 が起動し、0件になる）
	player.call("_process", 12.0 / 60.0 + 0.005)
	_check(int(player.call("get_pending_spawn_count")) == 0, "さらに12F経過後に全パーツが起動済み (actual=%d)" % int(player.call("get_pending_spawn_count")))

	player.call("clear_all")
	player.queue_free()
	await process_frame


func _test_controller_wait_calculation_and_followup() -> void:
	var bm := BattleManager.new()
	var set_db := AnimationSetDatabase.new()
	var part_db := AnimationPartDatabase.new()
	var sk_db := SkillDatabase.new()
	var bat_db := BattlerDatabase.new()

	var eff_files: PackedStringArray = _EffectAnimationHelper.list_effect_files()
	var sample_eff := eff_files[0] if not eff_files.is_empty() else ""

	var p := AnimationPartData.new()
	p.part_id = "wp"
	p.effect_file = sample_eff
	part_db.parts = [p]

	var sa := AnimationSetData.new()
	sa.set_id = "sa"
	sa.initial_part_ids = PackedStringArray(["wp"])
	sa.next_set_wait_frames = 15

	var sb := AnimationSetData.new()
	sb.set_id = "sb"
	sb.initial_part_ids = PackedStringArray(["wp"])
	sb.next_set_wait_frames = 20

	set_db.sets = [sa, sb]

	var sk := SkillData.new()
	sk.skill_id = "sk_wait"
	sk.display_name = "ウェイトスキル"
	var e1 := SkillAnimationEntry.new()
	e1.mode = SkillAnimationEntry.SKILL_ANIM_MODE_SET
	e1.animation_set_id = "sa"
	var e2 := SkillAnimationEntry.new()
	e2.mode = SkillAnimationEntry.SKILL_ANIM_MODE_SET
	e2.animation_set_id = "sb"
	sk.animations = [e1, e2]
	sk_db.skills = [sk]

	var hero := BattlerData.new()
	hero.battler_id = "h1"
	hero.display_name = "勇者"
	hero.max_hp = 100
	var enemy := BattlerData.new()
	enemy.battler_id = "e1"
	enemy.display_name = "敵"
	enemy.max_hp = 100
	bat_db.battlers = [hero, enemy]

	bm.battler_database = bat_db
	bm.skill_database = sk_db
	bm.animation_set_database = set_db
	bm.animation_part_database = part_db
	bm.auto_finish_presentation = true

	var ctrl := BattleSceneController.new()
	ctrl.battle_manager = bm
	root.add_child(ctrl)
	await process_frame

	bm.start_battle(Array([hero], TYPE_OBJECT, &"BattlerData", null), Array([enemy], TYPE_OBJECT, &"BattlerData", null))

	var actor_id: int = bm.get_all_battler_states()[0].get_instance_id()
	var target_id: int = bm.get_all_battler_states()[1].get_instance_id()
	var dummy_res := {
		"succeeded": true,
		"actor_id": actor_id,
		"action_type": BattleAction.ACTION_TYPE_SKILL_PHYSICAL,
		"action_name": "ウェイトスキル",
		"skill_id": "sk_wait",
		"targets": [{ "target_id": target_id, "hp_delta": -10 }],
	}

	_check(ctrl.compute_action_animation_wait_frames(dummy_res) == 35, "2セット合計ウェイトが 35F として算出される")

	var popup_fired := { "count": 0 }
	ctrl.action_popup_ready.connect(func(_r: Dictionary) -> void: popup_fired["count"] += 1)
	ctrl.call("_on_action_executed", dummy_res)
	_check(int(popup_fired["count"]) == 0, "ウェイト経過前は action_popup_ready が発火しない")

	ctrl.call("_process", 20.0 / 60.0)
	_check(int(popup_fired["count"]) == 0, "20F時点ではまだ action_popup_ready が発火しない")

	ctrl.call("_process", 16.0 / 60.0)
	_check(int(popup_fired["count"]) == 1, "35F経過後に action_popup_ready が発火する")

	ctrl.queue_free()
	await process_frame


func _collect_labels_text(node: Node, out: PackedStringArray) -> void:
	for ch in node.get_children():
		if ch is Label:
			out.push_back((ch as Label).text)
		_collect_labels_text(ch, out)


func _test_editor_ui_fields() -> void:
	var editor: Control = _DatabaseEditorScene.instantiate() as Control
	root.add_child(editor)
	await process_frame
	await process_frame

	editor.call("_on_add_anim_part")
	editor.call("_on_add_anim_set")
	await process_frame

	var part_labels := PackedStringArray()
	_collect_labels_text(editor.get("_anim_part_detail_box") as Node, part_labels)
	var joined_part := " | ".join(part_labels)
	_check(not joined_part.contains("色相"), "パーツ編集UIから『色相』が削除されている")
	_check(not joined_part.contains("彩度"), "パーツ編集UIから『彩度』が削除されている")
	_check(not joined_part.contains("明度"), "パーツ編集UIから『明度』が削除されている")
	_check(joined_part.contains("次アニメパーツ表示ウェイトフレーム数"), "パーツ編集UIに『次アニメパーツ表示ウェイトフレーム数』が追加されている")

	var set_labels := PackedStringArray()
	_collect_labels_text(editor.get("_anim_set_detail_box") as Node, set_labels)
	var joined_set := " | ".join(set_labels)
	_check(joined_set.contains("次アニメセット表示ウェイトフレーム数"), "セット編集UIに『次アニメセット表示ウェイトフレーム数』が追加されている")

	editor.queue_free()
	await process_frame
