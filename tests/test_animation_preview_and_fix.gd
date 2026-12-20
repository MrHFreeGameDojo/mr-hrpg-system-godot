extends SceneTree

## アニメーションパーツ新規作成バグ修正 & アニメーションパーツ/セット プレビュー機能のヘッドレス検証テスト。

const _DatabaseEditorScene := preload("res://editor/scenes/database_editor_scene.tscn")
const _AnimationPreviewControl := preload("res://editor/scripts/animation_preview_control.gd")
const _EffectAnimationHelper := preload("res://core/scripts/common/effect_animation_helper.gd")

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
	await _test_database_editor_anim_part_create_and_reselect()
	await _test_part_preview()
	await _test_set_preview()

	print("RESULT: PASS=%d / FAIL=%d" % [_pass_count, _fail_count])
	quit(0 if _fail_count == 0 else 1)


func _test_database_editor_anim_part_create_and_reselect() -> void:
	var editor: Control = _DatabaseEditorScene.instantiate() as Control
	root.add_child(editor)
	await process_frame
	await process_frame

	# 1. ANIM_*_OPTIONS が "id" キーを持ち enum 定数と一致すること
	for opts_name: String in ["ANIM_START_TARGET_OPTIONS", "ANIM_END_TARGET_OPTIONS", "ANIM_ANCHOR_POS_OPTIONS"]:
		var opts: Array = editor.get(opts_name)
		_check(not opts.is_empty(), "%s が空でない" % opts_name)
		var all_have_id := true
		for item in opts:
			if not (item is Dictionary) or not (item as Dictionary).has("id") or not (item as Dictionary).has("label"):
				all_have_id = false
				break
		_check(all_have_id, "%s の全要素が id と label を持つ" % opts_name)

	# 2. アニメーションパーツ新規作成 → 詳細UI構築 → 基準対象変更 → 保存/再読込 → 再選択
	var part_db: AnimationPartDatabase = editor.get("_anim_part_db") as AnimationPartDatabase
	_check(part_db != null, "editor._anim_part_db が初期化されている")
	var before_parts := part_db.parts.size()

	editor.call("_on_add_anim_part")
	await process_frame
	_check(part_db.parts.size() == before_parts + 1, "アニメーションパーツが1件追加される")

	var created: AnimationPartData = part_db.parts[part_db.parts.size() - 1] as AnimationPartData
	_check(created != null, "追加されたパーツが null でない")

	# 始点/終点の基準対象を切り替えて _rebuild_anim_part_detail() がエラーなく再構築されること
	created.start_target_type = AnimationPartData.ANIM_TARGET_ACTOR
	created.start_anchor_pos = AnimationPartData.ANIM_ANCHOR_HEAD
	created.end_target_type = AnimationPartData.ANIM_TARGET_TARGET
	created.end_anchor_pos = AnimationPartData.ANIM_ANCHOR_FEET
	created.start_offset_x_min = 40.0
	created.start_offset_x_max = -40.0 # あえて逆順
	created.curve_offset_y_min = -120.0
	created.curve_offset_y_max = -60.0
	editor.call("_rebuild_anim_part_detail")
	await process_frame

	# 一時ファイルへ保存して再読込
	var tmp_path := "user://_tmp_test_anim_part_db.tres"
	var save_err := ResourceSaver.save(part_db, tmp_path)
	_check(save_err == OK, "アニメーションパーツDBを一時保存できる")
	var reloaded := ResourceLoader.load(tmp_path) as AnimationPartDatabase
	_check(reloaded != null and reloaded.parts.size() == part_db.parts.size(), "再読込したパーツDB件数が一致する")
	if FileAccess.file_exists(tmp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_path))

	# プレビューコントロールがエディタに組み込まれていること
	var part_prev: Control = editor.get("_anim_part_preview") as Control
	var set_prev: Control = editor.get("_anim_set_preview") as Control
	_check(part_prev != null, "パーツ編集タブにプレビューControlが存在する")
	_check(set_prev != null, "セット編集タブにプレビューControlが存在する")

	# 新規アニメーションセット追加もエラーなし
	var set_db: AnimationSetDatabase = editor.get("_anim_set_db") as AnimationSetDatabase
	var before_sets := set_db.sets.size()
	editor.call("_on_add_anim_set")
	await process_frame
	_check(set_db.sets.size() == before_sets + 1, "アニメーションセットが1件追加される")

	# クリーンアップ（元DBは保存していないので破棄のみ）
	editor.queue_free()
	await process_frame


func _test_part_preview() -> void:
	var preview: Control = _AnimationPreviewControl.new()
	root.add_child(preview)
	await process_frame

	var se_db := AudioDatabase.new()

	# 1. null パーツでもクラッシュしない
	preview.call("set_part_data", null, se_db)
	var r_null: Dictionary = preview.call("play_preview")
	_check(int(r_null["skipped"]) == 1, "nullパーツ再生が安全にスキップされる")

	# 2. ファイル未設定・SEなし → ガイドのみ表示でクラッシュしない
	var empty_part := AnimationPartData.new()
	empty_part.part_id = "empty_p"
	empty_part.display_name = "空パーツ"
	empty_part.start_target_type = AnimationPartData.ANIM_TARGET_ACTOR
	empty_part.end_target_type = AnimationPartData.ANIM_TARGET_TARGET
	preview.call("set_part_data", empty_part, se_db)
	var r_empty: Dictionary = preview.call("play_preview")
	_check(bool(r_empty["guide_only"]), "未設定パーツはガイドのみ再生になる")

	# 3. 欠損ファイルでもクラッシュしない
	var missing_part := AnimationPartData.new()
	missing_part.part_id = "missing_p"
	missing_part.effect_file = "__no_such_effect__.efkefc"
	preview.call("set_part_data", missing_part, se_db)
	var r_missing: Dictionary = preview.call("play_preview")
	_check(bool(r_missing["guide_only"]), "欠損ファイルパーツは安全にフォールバックされる")

	# 4. 実在 RTP Effekseer ファイル＋全パラメータ設定
	var eff_files: PackedStringArray = _EffectAnimationHelper.list_effect_files()
	if not eff_files.is_empty():
		var real_part := AnimationPartData.new()
		real_part.part_id = "real_p"
		real_part.display_name = "実在パーツ"
		real_part.effect_file = eff_files[0]
		real_part.next_part_wait_frames = 10
		real_part.start_target_type = AnimationPartData.ANIM_TARGET_ACTOR
		real_part.start_anchor_pos = AnimationPartData.ANIM_ANCHOR_HEAD
		real_part.start_offset_x_min = -20.0
		real_part.start_offset_x_max = 20.0
		real_part.start_scale_x_min = 0.8
		real_part.start_scale_x_max = 1.2
		real_part.start_rot_x = 15.0
		real_part.start_rot_y = -10.0
		real_part.start_rot_z = 30.0
		real_part.end_target_type = AnimationPartData.ANIM_TARGET_TARGET
		real_part.end_anchor_pos = AnimationPartData.ANIM_ANCHOR_FEET
		real_part.end_rot_z = 90.0
		real_part.curve_offset_x_min = 120.0
		real_part.curve_offset_x_max = 60.0 # 逆順入力
		real_part.curve_offset_y_min = -80.0
		real_part.curve_offset_y_max = -80.0
		var se_e := AnimationSeEntry.new()
		se_e.se_id = "missing_se_ok"
		se_e.frame = 10
		real_part.se_entries = [se_e]

		preview.call("set_part_data", real_part, se_db)
		var r_real: Dictionary = preview.call("play_preview")
		_check(int(r_real["played"]) == 1, "実在エフェクトパーツのプレビュー再生が成功する")
		await process_frame
		preview.call("stop_preview", false)
	else:
		_check(false, "RTP effects フォルダに .efkefc が1件以上存在する")

	preview.queue_free()
	await process_frame


func _test_set_preview() -> void:
	var preview: Control = _AnimationPreviewControl.new()
	root.add_child(preview)
	await process_frame

	var se_db := AudioDatabase.new()
	var part_db := AnimationPartDatabase.new()
	var eff_files: PackedStringArray = _EffectAnimationHelper.list_effect_files()
	var sample_file := eff_files[0] if not eff_files.is_empty() else ""

	var p_init := AnimationPartData.new()
	p_init.part_id = "init_p"
	p_init.display_name = "初回"
	p_init.effect_file = sample_file
	var se_a := AnimationSeEntry.new()
	se_a.se_id = "test_se_a"
	se_a.frame = 0
	p_init.se_entries = [se_a]

	var p_tgt := AnimationPartData.new()
	p_tgt.part_id = "tgt_p"
	p_tgt.display_name = "対象ごと"
	p_tgt.effect_file = sample_file
	p_tgt.start_target_type = AnimationPartData.ANIM_TARGET_TARGET
	p_tgt.end_target_type = AnimationPartData.ANIM_TARGET_SAME_AS_START

	var p_missing := AnimationPartData.new()
	p_missing.part_id = "missing_file_p"
	p_missing.effect_file = "__missing__.efkefc"

	part_db.parts = [p_init, p_tgt, p_missing]

	var anim_set := AnimationSetData.new()
	anim_set.set_id = "test_set"
	anim_set.display_name = "テストセット"
	# 初回: 有効1 + 未登録1 + 空1 / 対象ごと: 有効1 + ファイル欠損1
	anim_set.initial_part_ids = PackedStringArray(["init_p", "deleted_part", ""])
	anim_set.per_target_part_ids = PackedStringArray(["tgt_p", "missing_file_p"])

	preview.call("set_set_data", anim_set, part_db, se_db)
	var r3: Dictionary = preview.call("play_preview")
	# 3体: 初回1回 + 対象ごと3回 = 4件再生, スキップ: 初回(deleted+empty)=2 + 対象ごと(missing*3)=3 = 5件
	_check(int(r3["played"]) == 4, "セットプレビュー(3体)で初回1+対象ごと3=4件再生 (actual=%d)" % int(r3["played"]))
	_check(int(r3["skipped"]) == 5, "セットプレビュー(3体)で削除/空/欠損5件スキップ (actual=%d)" % int(r3["skipped"]))

	# 対象1体切り替え確認
	preview.set("_set_target_count", 1)
	var r1: Dictionary = preview.call("play_preview")
	_check(int(r1["played"]) == 2, "セットプレビュー(1体)で初回1+対象ごと1=2件再生 (actual=%d)" % int(r1["played"]))
	_check(int(r1["skipped"]) == 3, "セットプレビュー(1体)で削除/空/欠損3件スキップ (actual=%d)" % int(r1["skipped"]))

	await process_frame
	preview.call("stop_preview", false)
	preview.queue_free()
	await process_frame
