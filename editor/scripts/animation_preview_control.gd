extends VBoxContainer
class_name AnimationPreviewControl

## アニメーションパーツ / アニメーションセット DB 編集画面用の共通プレビューUI。
## SubViewport 内に戦闘画面と同じ 1280x720 論理座標系を構築し、
## BattleAnimationPlayer 経由で Effekseer エフェクト・色調・移動・拡大・回転・曲線・SE を再生する。

const _BattleAnimationPlayer := preload("res://core/scripts/battle/battle_animation_player.gd")
const _EffectAnimationHelper := preload("res://core/scripts/common/effect_animation_helper.gd")

const MODE_PART := 0
const MODE_SET := 1

const LOGICAL_SIZE := Vector2(1280.0, 720.0)
const SCREEN_CENTER := Vector2(640.0, 360.0)
const ACTOR_ID := 0
const TARGET_IDS_ONE: Array[int] = [1]
const TARGET_IDS_THREE: Array[int] = [1, 2, 3]
const SE_FPS := 60.0

const ACTOR_POS := Vector2(640.0, 560.0)
const ACTOR_BOX := Vector2(96.0, 112.0)
const TARGET_SINGLE_POS := Vector2(640.0, 230.0)
const TARGET_MULTI_POSITIONS: Array[Vector2] = [
	Vector2(390.0, 230.0),
	Vector2(640.0, 195.0),
	Vector2(890.0, 230.0),
]
const TARGET_BOX := Vector2(108.0, 120.0)

var _mode: int = MODE_PART
var _part: AnimationPartData = null
var _anim_set: AnimationSetData = null
var _part_db: AnimationPartDatabase = null
var _se_db: AudioDatabase = null
var _set_target_count: int = 3
var _show_guide: bool = true

var _title_label: Label = null
var _play_btn: Button = null
var _stop_btn: Button = null
var _target_count_lbl: Label = null
var _target_count_opt: OptionButton = null
var _guide_check: CheckBox = null
var _status_label: Label = null

var _vp_container: SubViewportContainer = null
var _viewport: SubViewport = null
var _stage_backdrop: Node2D = null
var _anim_player: Node2D = null
var _stage_overlay: Node2D = null

var _is_playing_preview: bool = false
var _preview_elapsed: float = 0.0
var _wait_mark_frames: int = 0
var _wait_mark_announced: bool = false
var _guide_only_instances: Array[Dictionary] = []
var _last_warning: String = ""
var _initialized: bool = false


func _ready() -> void:
	_ensure_ui()


func _exit_tree() -> void:
	var was_playing := _is_playing_preview
	stop_preview(was_playing)


func _ensure_ui() -> void:
	if _initialized:
		return
	_initialized = true

	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 4)

	var frame := PanelContainer.new()
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(frame)

	var inner := VBoxContainer.new()
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.add_theme_constant_override("separation", 4)
	frame.add_child(inner)

	# 上部ヘッダーバー（タイトル・対象数・ステータス）
	var top_bar := HBoxContainer.new()
	top_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_theme_constant_override("separation", 8)
	inner.add_child(top_bar)

	_title_label = Label.new()
	_title_label.text = "アニメーションプレビュー"
	_title_label.add_theme_color_override("font_color", Color(0.82, 0.90, 1.0))
	top_bar.add_child(_title_label)

	_target_count_lbl = Label.new()
	_target_count_lbl.text = "ダミー対象:"
	top_bar.add_child(_target_count_lbl)

	_target_count_opt = OptionButton.new()
	_target_count_opt.add_item("1体", 1)
	_target_count_opt.add_item("3体", 3)
	_target_count_opt.select(1)
	_target_count_opt.item_selected.connect(func(idx: int) -> void:
		_set_target_count = _target_count_opt.get_item_id(idx)
		_redraw_stage()
	)
	top_bar.add_child(_target_count_opt)

	_status_label = Label.new()
	_status_label.text = "待機中"
	_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_status_label.add_theme_color_override("font_color", Color(0.75, 0.80, 0.88))
	_status_label.clip_text = true
	top_bar.add_child(_status_label)

	# プレビュー領域 (SubViewportContainer + SubViewport)
	_vp_container = SubViewportContainer.new()
	_vp_container.stretch = true
	_vp_container.custom_minimum_size = Vector2(560, 230)
	_vp_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.add_child(_vp_container)

	_viewport = SubViewport.new()
	_viewport.transparent_bg = false
	_viewport.handle_input_locally = false
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_viewport.size = Vector2i(640, 230)
	_viewport.size_changed.connect(_update_viewport_transform)
	_vp_container.add_child(_viewport)

	_stage_backdrop = Node2D.new()
	_stage_backdrop.name = "StageBackdrop"
	_stage_backdrop.z_index = 0
	_stage_backdrop.draw.connect(_draw_backdrop)
	_viewport.add_child(_stage_backdrop)

	_anim_player = _BattleAnimationPlayer.new()
	_anim_player.name = "PreviewAnimationPlayer"
	_anim_player.chain_limit_exceeded.connect(func(msg: String) -> void:
		_last_warning = msg
		_set_status(msg, true)
	)
	_viewport.add_child(_anim_player)

	_stage_overlay = Node2D.new()
	_stage_overlay.name = "StageOverlay"
	_stage_overlay.z_index = 60
	_stage_overlay.draw.connect(_draw_overlay)
	_viewport.add_child(_stage_overlay)

	# 下部操作バー（再生 / 停止 / 軌道ガイド）
	var ctrl_margin := MarginContainer.new()
	ctrl_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ctrl_margin.add_theme_constant_override("margin_top", 4)
	ctrl_margin.add_theme_constant_override("margin_bottom", 2)
	ctrl_margin.add_theme_constant_override("margin_left", 2)
	ctrl_margin.add_theme_constant_override("margin_right", 2)
	inner.add_child(ctrl_margin)

	var ctrl_bar := HBoxContainer.new()
	ctrl_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ctrl_bar.add_theme_constant_override("separation", 10)
	ctrl_margin.add_child(ctrl_bar)

	_play_btn = Button.new()
	_play_btn.text = "▶ 再生"
	_play_btn.custom_minimum_size = Vector2(92, 0)
	_play_btn.pressed.connect(func() -> void: play_preview())
	ctrl_bar.add_child(_play_btn)

	_stop_btn = Button.new()
	_stop_btn.text = "■ 停止"
	_stop_btn.custom_minimum_size = Vector2(76, 0)
	_stop_btn.pressed.connect(func() -> void: stop_preview(true))
	ctrl_bar.add_child(_stop_btn)

	_guide_check = CheckBox.new()
	_guide_check.text = "軌道ガイド"
	_guide_check.button_pressed = _show_guide
	_guide_check.toggled.connect(func(pressed: bool) -> void:
		_show_guide = pressed
		_redraw_stage()
	)
	ctrl_bar.add_child(_guide_check)

	_update_mode_ui()
	_update_viewport_transform()
	_redraw_stage()


func _update_mode_ui() -> void:
	if _title_label != null:
		_title_label.text = "アニメーションパーツ プレビュー" if _mode == MODE_PART else "アニメーションセット プレビュー"
	var show_tgt_opt := (_mode == MODE_SET)
	if _target_count_lbl != null:
		_target_count_lbl.visible = show_tgt_opt
	if _target_count_opt != null:
		_target_count_opt.visible = show_tgt_opt


func _update_viewport_transform() -> void:
	if _viewport == null:
		return
	var vp_size := Vector2(_viewport.size)
	if vp_size.x <= 1.0 or vp_size.y <= 1.0:
		return
	var scale_ratio := minf(vp_size.x / LOGICAL_SIZE.x, vp_size.y / LOGICAL_SIZE.y)
	var draw_size := LOGICAL_SIZE * scale_ratio
	var offset := (vp_size - draw_size) * 0.5
	_viewport.canvas_transform = Transform2D(0.0, Vector2(scale_ratio, scale_ratio), 0.0, offset)


func _redraw_stage() -> void:
	if _stage_backdrop != null:
		_stage_backdrop.queue_redraw()
	if _stage_overlay != null:
		_stage_overlay.queue_redraw()


func _set_status(msg: String, is_warn: bool = false) -> void:
	if _status_label == null:
		return
	_status_label.text = msg
	_status_label.add_theme_color_override(
		"font_color",
		Color(1.0, 0.78, 0.45) if is_warn else Color(0.76, 0.84, 0.94)
	)


func set_part_data(part: AnimationPartData, se_db: AudioDatabase, part_db: AnimationPartDatabase = null) -> void:
	_ensure_ui()
	var changed_target := (_mode != MODE_PART or _part != part)
	_mode = MODE_PART
	_part = part
	_anim_set = null
	_part_db = part_db
	_se_db = se_db
	_update_mode_ui()
	if changed_target:
		stop_preview(false)
		_last_warning = ""
		if _part == null:
			_set_status("パーツ未選択")
		elif _part.effect_file.strip_edges().is_empty():
			_set_status("待機中（アニメファイル未設定）", true)
		else:
			_set_status("待機中")
	_redraw_stage()


func set_set_data(anim_set: AnimationSetData, part_db: AnimationPartDatabase, se_db: AudioDatabase) -> void:
	_ensure_ui()
	var changed_target := (_mode != MODE_SET or _anim_set != anim_set)
	_mode = MODE_SET
	_part = null
	_anim_set = anim_set
	_part_db = part_db
	_se_db = se_db
	_update_mode_ui()
	if changed_target:
		stop_preview(false)
		_last_warning = ""
		_set_status("セット未選択" if _anim_set == null else "待機中")
	_redraw_stage()


## パラメータ編集時に静的ガイドを更新する。
func refresh_guide() -> void:
	_redraw_stage()


func _get_active_target_ids() -> Array[int]:
	if _mode == MODE_PART:
		return TARGET_IDS_ONE
	return TARGET_IDS_ONE if _set_target_count <= 1 else TARGET_IDS_THREE


func _get_battler_center(battler_id: int) -> Vector2:
	if battler_id == ACTOR_ID:
		return ACTOR_POS
	if _mode == MODE_PART or _set_target_count <= 1:
		return TARGET_SINGLE_POS
	var idx := clampi(battler_id - 1, 0, TARGET_MULTI_POSITIONS.size() - 1)
	return TARGET_MULTI_POSITIONS[idx]


func _get_battler_box(battler_id: int) -> Vector2:
	return ACTOR_BOX if battler_id == ACTOR_ID else TARGET_BOX


func _resolve_anchor(battler_id: int, anchor_pos: int) -> Vector2:
	var center := _get_battler_center(battler_id)
	var box := _get_battler_box(battler_id)
	match anchor_pos:
		AnimationPartData.ANIM_ANCHOR_HEAD:
			return center + Vector2(0.0, -box.y * 0.5)
		AnimationPartData.ANIM_ANCHOR_FEET:
			return center + Vector2(0.0, box.y * 0.5)
		_:
			return center


func _resolve_preview_point(
		target_type: int,
		anchor_pos: int,
		target_id: int,
		target_ids: Array[int],
		fallback_pos: Vector2,
		is_end_point: bool,
		mid_pos: Vector2 = Vector2.ZERO,
		has_mid_pos: bool = false) -> Vector2:
	match target_type:
		AnimationPartData.ANIM_TARGET_ACTOR:
			return _resolve_anchor(ACTOR_ID, anchor_pos)
		AnimationPartData.ANIM_TARGET_TARGET:
			return _resolve_anchor(target_id, anchor_pos)
		AnimationPartData.ANIM_TARGET_SCREEN_CENTER:
			return SCREEN_CENTER
		AnimationPartData.ANIM_TARGET_SAME_AS_MID:
			if is_end_point and has_mid_pos:
				return mid_pos
			return fallback_pos
		_:
			if is_end_point:
				return fallback_pos
			if target_ids.is_empty():
				return SCREEN_CENTER
			var sum := Vector2.ZERO
			for tid: int in target_ids:
				sum += _get_battler_center(tid)
			return sum / float(target_ids.size())


func _process(delta: float) -> void:
	if not _is_playing_preview:
		return
	_preview_elapsed += delta

	# ガイド専用再生の経過更新
	if not _guide_only_instances.is_empty():
		var next_guides: Array[Dictionary] = []
		for g: Dictionary in _guide_only_instances:
			var el := float(g["elapsed"]) + delta
			var dur := maxf(0.05, float(g["duration"]))
			g["elapsed"] = el
			if el < dur:
				next_guides.append(g)
		_guide_only_instances = next_guides

	var player_alive: bool = (_anim_player != null and bool(_anim_player.call("is_playing")))
	var guide_alive: bool = (not _guide_only_instances.is_empty())
	var frame_num := int(floor(_preview_elapsed * SE_FPS))
	var wait_pending := (_wait_mark_frames > 0 and frame_num < _wait_mark_frames)
	if _wait_mark_frames > 0 and not _wait_mark_announced and frame_num >= _wait_mark_frames:
		_wait_mark_announced = true
		if _mode == MODE_SET:
			_last_warning = "次セット/後続処理タイミング到達 (%dF)" % _wait_mark_frames

	if player_alive or guide_alive or wait_pending:
		if _last_warning.is_empty():
			if _wait_mark_frames > 0 and frame_num < _wait_mark_frames:
				_set_status("再生中 (%dF / ウェイト %dF)" % [frame_num, _wait_mark_frames])
			else:
				_set_status("再生中 (%dF)" % frame_num)
		else:
			_set_status("%s (%dF)" % [_last_warning, frame_num], true)
		if _stage_overlay != null:
			_stage_overlay.queue_redraw()
	else:
		_is_playing_preview = false
		if _last_warning.is_empty():
			_set_status("再生完了")
		else:
			_set_status(_last_warning + " / 再生完了", true)
		if _stage_overlay != null:
			_stage_overlay.queue_redraw()


func stop_preview(stop_se: bool = false) -> void:
	_is_playing_preview = false
	_preview_elapsed = 0.0
	_wait_mark_frames = 0
	_wait_mark_announced = false
	_guide_only_instances.clear()
	if _anim_player != null:
		_anim_player.clear_all()
	if stop_se:
		AudioManager.stop_all_se()
	_set_status("待機中")
	_redraw_stage()


func play_preview() -> Dictionary:
	_ensure_ui()
	stop_preview(true)

	var result := { "played": 0, "skipped": 0, "guide_only": false }
	_last_warning = ""
	_preview_elapsed = 0.0

	var target_ids := _get_active_target_ids()
	var resolver := Callable(self, "_resolve_anchor")

	if _mode == MODE_PART:
		if _part == null:
			_set_status("パーツが未選択です", true)
			result["skipped"] = 1
			return result

		var eff_name := _part.effect_file.strip_edges()
		var eff_exists := (not eff_name.is_empty() and _EffectAnimationHelper.load_effekseer_effect(eff_name) != null)
		var has_se := false
		for se_entry in _part.se_entries:
			if se_entry is AnimationSeEntry and not (se_entry as AnimationSeEntry).se_id.strip_edges().is_empty():
				has_se = true
				break

		var ok: bool = bool(_anim_player.play_animation_part_by_ids(
			_part,
			ACTOR_ID,
			target_ids[0],
			target_ids,
			resolver,
			SCREEN_CENTER,
			_se_db,
			_part.display_name,
			true,
			_part_db
		))
		_wait_mark_frames = maxi(0, _part.next_part_wait_frames)
		_wait_mark_announced = false

		if ok:
			result["played"] = 1
			if not eff_exists:
				_last_warning = "ファイル未検出/未設定のためSE・軌道のみ"
			_is_playing_preview = true
		else:
			# エフェクト未存在かつSE無しでも、パラメータの軌道確認だけはガイドで再生する
			result["skipped"] = 1
			result["guide_only"] = true
			_spawn_guide_only_for_part(_part, target_ids[0], target_ids)
			_last_warning = "ファイル未設定（ガイドのみ表示）" if eff_name.is_empty() else "ファイル未検出（ガイドのみ表示）"
			_is_playing_preview = true

		if not eff_exists and has_se:
			_set_status(_last_warning, true)
		elif result["guide_only"]:
			_set_status(_last_warning, true)
		elif _wait_mark_frames > 0:
			_set_status("再生中 (0F / 次パーツウェイト %dF)" % _wait_mark_frames)
		else:
			_set_status("再生中 (0F)")
		_redraw_stage()
		return result

	# MODE_SET
	if _anim_set == null:
		_set_status("アニメーションセットが未選択です", true)
		result["skipped"] = 1
		return result
	if _part_db == null:
		_set_status("アニメーションパーツDBが未ロードです", true)
		result["skipped"] = 1
		return result

	var stats := {}
	var played: int = int(_anim_player.play_animation_set_by_ids(
		_anim_set,
		ACTOR_ID,
		target_ids,
		resolver,
		SCREEN_CENTER,
		_part_db,
		_se_db,
		stats
	))
	var skipped: int = int(stats.get("skipped", 0))
	_wait_mark_frames = maxi(0, _anim_set.next_set_wait_frames)
	_wait_mark_announced = false
	result["played"] = played
	result["skipped"] = skipped
	result["next_set_wait_frames"] = _wait_mark_frames

	if played > 0 or _wait_mark_frames > 0:
		_is_playing_preview = true
		if skipped > 0:
			_last_warning = "再生:%d件 / スキップ:%d件" % [played, skipped]
			_set_status(_last_warning, true)
		elif _wait_mark_frames > 0:
			_set_status("再生中 (0F / 次セットウェイト %dF)" % _wait_mark_frames)
		else:
			_set_status("再生中 (0F)")
	else:
		_is_playing_preview = false
		if skipped > 0:
			_last_warning = "有効なパーツがありません（スキップ:%d件）" % skipped
		else:
			_last_warning = "初回再生／対象ごと再生アニメが未登録です"
		_set_status(_last_warning, true)

	_redraw_stage()
	return result


func _spawn_guide_only_for_part(part: AnimationPartData, target_id: int, all_target_ids: Array[int]) -> void:
	var base_start := _resolve_preview_point(part.start_target_type, part.start_anchor_pos, target_id, all_target_ids, SCREEN_CENTER, false)
	var start_off := Vector2(
		_EffectAnimationHelper.roll_safe_range(part.start_offset_x_min, part.start_offset_x_max),
		_EffectAnimationHelper.roll_safe_range(part.start_offset_y_min, part.start_offset_y_max)
	)
	var p0 := base_start + start_off

	var mid_on := bool(part.mid_enabled)
	var mid_ratio := clampf(float(part.mid_ratio), 0.01, 0.99)
	var p_mid := Vector2.ZERO
	if mid_on:
		var base_mid := _resolve_preview_point(part.mid_target_type, part.mid_anchor_pos, target_id, all_target_ids, p0, true)
		var mid_off := Vector2(
			_EffectAnimationHelper.roll_safe_range(part.mid_offset_x_min, part.mid_offset_x_max),
			_EffectAnimationHelper.roll_safe_range(part.mid_offset_y_min, part.mid_offset_y_max)
		)
		p_mid = base_mid + mid_off

	var eff_end_target := part.end_target_type
	if not mid_on and eff_end_target == AnimationPartData.ANIM_TARGET_SAME_AS_MID:
		eff_end_target = AnimationPartData.ANIM_TARGET_SAME_AS_START
	var base_end := _resolve_preview_point(eff_end_target, part.end_anchor_pos, target_id, all_target_ids, p0, true, p_mid, mid_on)
	var end_off := Vector2(
		_EffectAnimationHelper.roll_safe_range(part.end_offset_x_min, part.end_offset_x_max),
		_EffectAnimationHelper.roll_safe_range(part.end_offset_y_min, part.end_offset_y_max)
	)
	var p2 := base_end + end_off

	var curve_off := Vector2(
		_EffectAnimationHelper.roll_safe_range(part.curve_offset_x_min, part.curve_offset_x_max),
		_EffectAnimationHelper.roll_safe_range(part.curve_offset_y_min, part.curve_offset_y_max)
	)
	var p1 := (p0 + p2) * 0.5 + curve_off
	var p1_b := p1
	if mid_on:
		var curve_off_2 := Vector2(
			_EffectAnimationHelper.roll_safe_range(part.curve_offset_2_x_min, part.curve_offset_2_x_max),
			_EffectAnimationHelper.roll_safe_range(part.curve_offset_2_y_min, part.curve_offset_2_y_max)
		)
		p1 = (p0 + p_mid) * 0.5 + curve_off
		p1_b = (p_mid + p2) * 0.5 + curve_off_2

	_guide_only_instances.append({
		"p0": p0,
		"p1": p1,
		"p2": p2,
		"mid_enabled": mid_on,
		"mid_ratio": mid_ratio,
		"p_mid": p_mid,
		"p1_b": p1_b,
		"elapsed": 0.0,
		"duration": 0.6,
		"is_initial": true,
	})


func _draw_backdrop() -> void:
	var bg := Rect2(Vector2.ZERO, LOGICAL_SIZE)
	_stage_backdrop.draw_rect(bg, Color(0.06, 0.08, 0.14, 1.0), true)

	# 100pxグリッド
	var grid_col := Color(0.20, 0.26, 0.38, 0.35)
	var gx := 100.0
	while gx < LOGICAL_SIZE.x:
		_stage_backdrop.draw_line(Vector2(gx, 0.0), Vector2(gx, LOGICAL_SIZE.y), grid_col, 1.5)
		gx += 100.0
	var gy := 100.0
	while gy < LOGICAL_SIZE.y:
		_stage_backdrop.draw_line(Vector2(0.0, gy), Vector2(LOGICAL_SIZE.x, gy), grid_col, 1.5)
		gy += 100.0

	# 画面中央十字
	var center_col := Color(0.45, 0.58, 0.78, 0.45)
	_stage_backdrop.draw_line(SCREEN_CENTER + Vector2(-28.0, 0.0), SCREEN_CENTER + Vector2(28.0, 0.0), center_col, 2.0)
	_stage_backdrop.draw_line(SCREEN_CENTER + Vector2(0.0, -28.0), SCREEN_CENTER + Vector2(0.0, 28.0), center_col, 2.0)

	# 枠線
	_stage_backdrop.draw_rect(bg, Color(0.42, 0.58, 0.82, 0.9), false, 3.0)

	var font: Font = ThemeDB.fallback_font
	if font != null:
		_stage_backdrop.draw_string(font, Vector2(18.0, 32.0), "基準画面: 1280 x 720", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.66, 0.78, 0.94, 0.85))
		_stage_backdrop.draw_string(font, SCREEN_CENTER + Vector2(10.0, -10.0), "画面中央", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.62, 0.74, 0.90, 0.72))

	# ダミー対象者
	var target_ids := _get_active_target_ids()
	for ti in range(target_ids.size()):
		var tid := target_ids[ti]
		var lbl := "対象者" if target_ids.size() == 1 else ("対象%d" % (ti + 1))
		_draw_dummy_battler(tid, lbl, Color(0.95, 0.58, 0.35, 0.90), Color(0.32, 0.16, 0.14, 0.65), font)

	# 複数対象時の全体重心マーカー
	if target_ids.size() > 1:
		var sum := Vector2.ZERO
		for tid: int in target_ids:
			sum += _get_battler_center(tid)
		var centroid := sum / float(target_ids.size())
		_stage_backdrop.draw_circle(centroid, 7.0, Color(1.0, 0.86, 0.32, 0.85))
		if font != null:
			_stage_backdrop.draw_string(font, centroid + Vector2(12.0, 6.0), "全体重心", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1.0, 0.88, 0.45, 0.85))

	# ダミー発動者
	_draw_dummy_battler(ACTOR_ID, "発動者", Color(0.42, 0.82, 1.0, 0.92), Color(0.12, 0.24, 0.38, 0.68), font)


func _draw_dummy_battler(battler_id: int, label_text: String, border_col: Color, fill_col: Color, font: Font) -> void:
	var center := _get_battler_center(battler_id)
	var box := _get_battler_box(battler_id)
	var rect := Rect2(center - box * 0.5, box)
	_stage_backdrop.draw_rect(rect, fill_col, true)
	_stage_backdrop.draw_rect(rect, border_col, false, 3.0)

	# 基準位置ドット（頭上・中央・足元）
	var head := _resolve_anchor(battler_id, AnimationPartData.ANIM_ANCHOR_HEAD)
	var feet := _resolve_anchor(battler_id, AnimationPartData.ANIM_ANCHOR_FEET)
	_stage_backdrop.draw_circle(head, 5.5, Color(0.98, 0.92, 0.55, 0.95))
	_stage_backdrop.draw_circle(center, 5.5, Color(0.95, 0.98, 1.0, 0.95))
	_stage_backdrop.draw_circle(feet, 5.5, Color(0.55, 0.95, 0.72, 0.95))

	if font != null:
		_stage_backdrop.draw_string(font, Vector2(rect.position.x - 20.0, rect.position.y - 12.0), label_text, HORIZONTAL_ALIGNMENT_CENTER, box.x + 40.0, 22, border_col)


func _draw_bezier_curve(p0: Vector2, p1: Vector2, p2: Vector2, color: Color, width: float) -> void:
	var steps := 24
	var prev := p0
	for i in range(1, steps + 1):
		var t := float(i) / float(steps)
		var inv_t := 1.0 - t
		var pt := inv_t * inv_t * p0 + 2.0 * inv_t * t * p1 + t * t * p2
		_stage_overlay.draw_line(prev, pt, color, width)
		prev = pt


func _draw_overlay() -> void:
	if not _show_guide:
		return

	# 再生中の実インスタンス（またはガイド専用インスタンス）を描画
	var live_drawn := false
	if _anim_player != null:
		var snaps: Array = _anim_player.call("get_active_instances_snapshot")
		for snap_v in snaps:
			var snap: Dictionary = snap_v as Dictionary
			live_drawn = true
			var p0: Vector2 = snap["p0"]
			var p1: Vector2 = snap["p1"]
			var p2: Vector2 = snap["p2"]
			var t: float = float(snap["t"])
			var is_init: bool = bool(snap["is_initial"])
			var line_col := Color(0.45, 0.92, 1.0, 0.65) if is_init else Color(1.0, 0.72, 0.38, 0.65)
			var mid_on: bool = bool(snap.get("mid_enabled", false))
			var cur := Vector2.ZERO
			if mid_on:
				var p_mid: Vector2 = snap["p_mid"]
				var p1_b: Vector2 = snap["p1_b"]
				var ratio := clampf(float(snap.get("mid_ratio", 0.5)), 0.01, 0.99)
				_draw_bezier_curve(p0, p1, p_mid, line_col, 2.5)
				_draw_bezier_curve(p_mid, p1_b, p2, line_col, 2.5)
				_stage_overlay.draw_circle(p_mid, 7.0, Color(1.0, 0.88, 0.25, 0.92))
				if t <= ratio:
					var u := clampf(t / ratio, 0.0, 1.0)
					var inv_u := 1.0 - u
					cur = inv_u * inv_u * p0 + 2.0 * inv_u * u * p1 + u * u * p_mid
				else:
					var u := clampf((t - ratio) / (1.0 - ratio), 0.0, 1.0)
					var inv_u := 1.0 - u
					cur = inv_u * inv_u * p_mid + 2.0 * inv_u * u * p1_b + u * u * p2
			else:
				_draw_bezier_curve(p0, p1, p2, line_col, 2.5)
				var inv_t := 1.0 - t
				cur = inv_t * inv_t * p0 + 2.0 * inv_t * t * p1 + t * t * p2
			_stage_overlay.draw_circle(p0, 7.0, Color(0.35, 0.98, 0.55, 0.90))
			_stage_overlay.draw_circle(p2, 7.0, Color(1.0, 0.38, 0.42, 0.90))
			_stage_overlay.draw_circle(cur, 11.0, Color(1.0, 1.0, 1.0, 0.92))

	for g: Dictionary in _guide_only_instances:
		live_drawn = true
		var p0: Vector2 = g["p0"]
		var p1: Vector2 = g["p1"]
		var p2: Vector2 = g["p2"]
		var dur := maxf(0.05, float(g["duration"]))
		var t := clampf(float(g["elapsed"]) / dur, 0.0, 1.0)
		var mid_on: bool = bool(g.get("mid_enabled", false))
		var cur := Vector2.ZERO
		if mid_on:
			var p_mid: Vector2 = g["p_mid"]
			var p1_b: Vector2 = g["p1_b"]
			var ratio := clampf(float(g.get("mid_ratio", 0.5)), 0.01, 0.99)
			_draw_bezier_curve(p0, p1, p_mid, Color(0.55, 0.85, 1.0, 0.75), 3.0)
			_draw_bezier_curve(p_mid, p1_b, p2, Color(0.55, 0.85, 1.0, 0.75), 3.0)
			_stage_overlay.draw_circle(p_mid, 8.0, Color(1.0, 0.88, 0.25, 0.95))
			if t <= ratio:
				var u := clampf(t / ratio, 0.0, 1.0)
				var inv_u := 1.0 - u
				cur = inv_u * inv_u * p0 + 2.0 * inv_u * u * p1 + u * u * p_mid
			else:
				var u := clampf((t - ratio) / (1.0 - ratio), 0.0, 1.0)
				var inv_u := 1.0 - u
				cur = inv_u * inv_u * p_mid + 2.0 * inv_u * u * p1_b + u * u * p2
		else:
			_draw_bezier_curve(p0, p1, p2, Color(0.55, 0.85, 1.0, 0.75), 3.0)
			var inv_t := 1.0 - t
			cur = inv_t * inv_t * p0 + 2.0 * inv_t * t * p1 + t * t * p2
		_stage_overlay.draw_circle(p0, 8.0, Color(0.35, 0.98, 0.55, 0.95))
		_stage_overlay.draw_circle(p2, 8.0, Color(1.0, 0.38, 0.42, 0.95))
		_stage_overlay.draw_circle(cur, 13.0, Color(1.0, 0.96, 0.55, 0.95))

	# パーツ編集時の待機中ガイド（中間値＋ランダム誤差範囲枠）
	if not live_drawn and _mode == MODE_PART and _part != null:
		var target_ids := _get_active_target_ids()
		var tid := target_ids[0]
		var base_s := _resolve_preview_point(_part.start_target_type, _part.start_anchor_pos, tid, target_ids, SCREEN_CENTER, false)
		var s_lo := Vector2(minf(_part.start_offset_x_min, _part.start_offset_x_max), minf(_part.start_offset_y_min, _part.start_offset_y_max))
		var s_hi := Vector2(maxf(_part.start_offset_x_min, _part.start_offset_x_max), maxf(_part.start_offset_y_min, _part.start_offset_y_max))
		var p0 := base_s + (s_lo + s_hi) * 0.5

		var mid_on := bool(_part.mid_enabled)
		var base_m := Vector2.ZERO
		var m_lo := Vector2.ZERO
		var m_hi := Vector2.ZERO
		var p_mid := Vector2.ZERO
		if mid_on:
			base_m = _resolve_preview_point(_part.mid_target_type, _part.mid_anchor_pos, tid, target_ids, p0, true)
			m_lo = Vector2(minf(_part.mid_offset_x_min, _part.mid_offset_x_max), minf(_part.mid_offset_y_min, _part.mid_offset_y_max))
			m_hi = Vector2(maxf(_part.mid_offset_x_min, _part.mid_offset_x_max), maxf(_part.mid_offset_y_min, _part.mid_offset_y_max))
			p_mid = base_m + (m_lo + m_hi) * 0.5

		var eff_end_t := _part.end_target_type
		if not mid_on and eff_end_t == AnimationPartData.ANIM_TARGET_SAME_AS_MID:
			eff_end_t = AnimationPartData.ANIM_TARGET_SAME_AS_START
		var base_e := _resolve_preview_point(eff_end_t, _part.end_anchor_pos, tid, target_ids, p0, true, p_mid, mid_on)
		var e_lo := Vector2(minf(_part.end_offset_x_min, _part.end_offset_x_max), minf(_part.end_offset_y_min, _part.end_offset_y_max))
		var e_hi := Vector2(maxf(_part.end_offset_x_min, _part.end_offset_x_max), maxf(_part.end_offset_y_min, _part.end_offset_y_max))
		var p2 := base_e + (e_lo + e_hi) * 0.5

		var c_mid := Vector2(
			(_part.curve_offset_x_min + _part.curve_offset_x_max) * 0.5,
			(_part.curve_offset_y_min + _part.curve_offset_y_max) * 0.5
		)
		var font: Font = ThemeDB.fallback_font

		if s_hi.x > s_lo.x or s_hi.y > s_lo.y:
			_stage_overlay.draw_rect(Rect2(base_s + s_lo, s_hi - s_lo), Color(0.35, 0.95, 0.55, 0.45), false, 2.0)
		if e_hi.x > e_lo.x or e_hi.y > e_lo.y:
			_stage_overlay.draw_rect(Rect2(base_e + e_lo, e_hi - e_lo), Color(1.0, 0.45, 0.45, 0.45), false, 2.0)

		if mid_on:
			var c2_mid := Vector2(
				(_part.curve_offset_2_x_min + _part.curve_offset_2_x_max) * 0.5,
				(_part.curve_offset_2_y_min + _part.curve_offset_2_y_max) * 0.5
			)
			var p1_a := (p0 + p_mid) * 0.5 + c_mid
			var p1_b := (p_mid + p2) * 0.5 + c2_mid
			if m_hi.x > m_lo.x or m_hi.y > m_lo.y:
				_stage_overlay.draw_rect(Rect2(base_m + m_lo, m_hi - m_lo), Color(1.0, 0.88, 0.25, 0.45), false, 2.0)
			_draw_bezier_curve(p0, p1_a, p_mid, Color(0.60, 0.85, 1.0, 0.50), 2.5)
			_draw_bezier_curve(p_mid, p1_b, p2, Color(1.0, 0.82, 0.40, 0.50), 2.5)
			_stage_overlay.draw_circle(p_mid, 8.0, Color(1.0, 0.88, 0.25, 0.92))
			if font != null:
				_stage_overlay.draw_string(font, p_mid + Vector2(12.0, -8.0), "中間点(%d%%)" % int(round(clampf(float(_part.mid_ratio), 0.01, 0.99) * 100.0)), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1.0, 0.90, 0.35, 0.95))
		else:
			var p1 := (p0 + p2) * 0.5 + c_mid
			_draw_bezier_curve(p0, p1, p2, Color(0.60, 0.85, 1.0, 0.45), 2.5)

		_stage_overlay.draw_circle(p0, 8.0, Color(0.35, 0.98, 0.55, 0.85))
		_stage_overlay.draw_circle(p2, 8.0, Color(1.0, 0.38, 0.42, 0.85))
		if font != null:
			_stage_overlay.draw_string(font, p0 + Vector2(12.0, -8.0), "始点", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.45, 1.0, 0.65, 0.92))
			if p0.distance_to(p2) > 20.0:
				_stage_overlay.draw_string(font, p2 + Vector2(12.0, 20.0), "終点", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1.0, 0.52, 0.55, 0.92))
