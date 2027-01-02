extends Node2D
class_name BattleAnimationPlayer

## 戦闘画面上で Effekseer アニメーションセット／アニメーションパーツを再生するオーバーレイノード。
## 始点→終点の2次ベジェ曲線移動、ランダム範囲の座標ズレ／拡大率／曲線誤差、
## 3軸回転 (orientation)、パーツ／セット間ウェイト制御、フレーム指定SE再生に対応する。

const _EffectAnimationHelper := preload("res://core/scripts/common/effect_animation_helper.gd")

signal chain_limit_exceeded(message: String)

const DEFAULT_DURATION_SEC := 0.6
const SE_FPS := 60.0
const MAX_ON_END_CHAIN_DEPTH := 10

var _active_instances: Array[Dictionary] = []
var _pending_part_spawns: Array[Dictionary] = []
var _pending_callbacks: Array[Dictionary] = []
var _pending_wait_callbacks: Array[Dictionary] = []
var _wait_tag_seq: int = 0


func _ready() -> void:
	z_index = 50


func _process(delta: float) -> void:
	# 1. ウェイト待機中のパーツ再生を進行
	if not _pending_part_spawns.is_empty():
		var next_pending: Array[Dictionary] = []
		for item: Dictionary in _pending_part_spawns:
			var rem: float = float(item["remaining_sec"]) - delta
			if rem <= 0.0:
				_spawn_part_by_ids(
					item["part"] as AnimationPartData,
					int(item["actor_id"]),
					int(item["target_id"]),
					item["all_target_ids"] as Array[int],
					item["anchor_resolver"] as Callable,
					item["screen_center"] as Vector2,
					item.get("se_db", null) as AudioDatabase,
					str(item.get("label", "")),
					bool(item.get("is_initial", true)),
					item.get("anim_part_db", null) as AnimationPartDatabase,
					bool(item.get("has_start_override", false)),
					item.get("start_override_pos", Vector2.ZERO) as Vector2,
					int(item.get("chain_depth", 0)),
					item.get("point_override", {}) as Dictionary,
					str(item.get("wait_tag", ""))
				)
			else:
				item["remaining_sec"] = rem
				next_pending.append(item)
		_pending_part_spawns = next_pending

	# 2. アクティブインスタンス更新
	if not _active_instances.is_empty():
		var next_list: Array[Dictionary] = []
		for inst: Dictionary in _active_instances:
			var elapsed: float = float(inst["elapsed"]) + delta
			var duration: float = maxf(0.05, float(inst["duration"]))
			var t: float = clampf(elapsed / duration, 0.0, 1.0)
			inst["elapsed"] = elapsed

			# 60fps基準で再生フレーム到達したSEを発火
			var cur_frame: float = elapsed * SE_FPS
			var se_queue: Array = inst["se_queue"]
			var se_db: AudioDatabase = inst.get("se_db", null) as AudioDatabase
			for se_item in se_queue:
				if not bool(se_item["played"]) and cur_frame >= float(se_item["frame"]):
					se_item["played"] = true
					var se_id: String = str(se_item["se_id"])
					if not se_id.is_empty() and se_db != null:
						AudioManager.play_se(se_id, se_db)

			var emitter: Node2D = inst.get("emitter", null) as Node2D
			if emitter != null and is_instance_valid(emitter):
				var p0: Vector2 = inst["p0"]
				var p1: Vector2 = inst["p1"]
				var p2: Vector2 = inst["p2"]
				var s0: Vector2 = inst["scale_start"]
				var s1: Vector2 = inst["scale_end"]
				var r0: Vector3 = inst["rot_start"]
				var r1: Vector3 = inst["rot_end"]
				var orient_s: bool = bool(inst.get("start_orient_to_move", false))
				var orient_m: bool = bool(inst.get("mid_orient_to_move", false))
				var orient_e: bool = bool(inst.get("end_orient_to_move", false))
				var last_ang: float = float(inst.get("last_move_angle_deg", 0.0))
				var mid_on: bool = bool(inst.get("mid_enabled", false))
				var cur_rot := r0
				var seg_tangent := Vector2.ZERO
				var orient_w := 0.0
				if mid_on:
					var p_mid: Vector2 = inst["p_mid"]
					var p1_b: Vector2 = inst["p1_b"]
					var sm: Vector2 = inst["scale_mid"]
					var rm: Vector3 = inst["rot_mid"]
					var ratio: float = clampf(float(inst.get("mid_ratio", 0.5)), 0.01, 0.99)
					if t <= ratio:
						var u: float = clampf(t / ratio, 0.0, 1.0)
						var inv_u: float = 1.0 - u
						emitter.position = inv_u * inv_u * p0 + 2.0 * inv_u * u * p1 + u * u * p_mid
						emitter.scale = s0.lerp(sm, u)
						cur_rot = r0.lerp(rm, u)
						seg_tangent = _compute_bezier_tangent(p0, p1, p_mid, u)
						orient_w = lerpf(1.0 if orient_s else 0.0, 1.0 if orient_m else 0.0, u)
					else:
						var u: float = clampf((t - ratio) / (1.0 - ratio), 0.0, 1.0)
						var inv_u: float = 1.0 - u
						emitter.position = inv_u * inv_u * p_mid + 2.0 * inv_u * u * p1_b + u * u * p2
						emitter.scale = sm.lerp(s1, u)
						cur_rot = rm.lerp(r1, u)
						seg_tangent = _compute_bezier_tangent(p_mid, p1_b, p2, u)
						orient_w = lerpf(1.0 if orient_m else 0.0, 1.0 if orient_e else 0.0, u)
				else:
					# 従来2次ベジェ曲線補間（始点→終点）
					var inv_t: float = 1.0 - t
					emitter.position = inv_t * inv_t * p0 + 2.0 * inv_t * t * p1 + t * t * p2
					emitter.scale = s0.lerp(s1, t)
					cur_rot = r0.lerp(r1, t)
					seg_tangent = _compute_bezier_tangent(p0, p1, p2, t)
					orient_w = lerpf(1.0 if orient_s else 0.0, 1.0 if orient_e else 0.0, t)

				if orient_w > 0.0001:
					var move_ang := last_ang
					if seg_tangent.length_squared() > 1e-6:
						var candidate := rad_to_deg(seg_tangent.angle())
						if is_finite(candidate):
							move_ang = candidate
							inst["last_move_angle_deg"] = move_ang
					cur_rot.z += move_ang * orient_w

				if emitter.has_method("set_orientation"):
					# EffekseerEmitter2D.orientation は度数法 (Vector3 degrees) を受け取る
					emitter.call("set_orientation", cur_rot)

			var all_se_done := true
			for se_item in se_queue:
				if not bool(se_item["played"]):
					all_se_done = false
					break

			var emitter_alive := (emitter != null and is_instance_valid(emitter))
			var emitter_playing := false
			if emitter_alive and emitter.has_method("is_playing"):
				emitter_playing = bool(emitter.call("is_playing"))

			if elapsed >= duration and all_se_done and not emitter_playing:
				if emitter_alive:
					emitter.queue_free()
			else:
				next_list.append(inst)

		_active_instances = next_list

	# 3. 次セット/後続処理ウェイト完了コールバックを進行（再入時に上書き消失しないよう分離）
	if not _pending_callbacks.is_empty():
		var next_cbs: Array[Dictionary] = []
		var fired_cbs: Array[Callable] = []
		for cb_item: Dictionary in _pending_callbacks:
			var rem: float = float(cb_item["remaining_sec"]) - delta
			if rem <= 0.0:
				var cb: Callable = cb_item["callback"] as Callable
				if cb.is_valid():
					fired_cbs.append(cb)
			else:
				cb_item["remaining_sec"] = rem
				next_cbs.append(cb_item)
		_pending_callbacks = next_cbs
		for cb: Callable in fired_cbs:
			if cb.is_valid():
				cb.call()

	# 4. wait_tag 単位の再生完了コールバックを発火（再入時に上書き消失しないよう分離）
	if not _pending_wait_callbacks.is_empty():
		var next_wait_cbs: Array[Dictionary] = []
		var fired_wait_cbs: Array[Callable] = []
		for wcb: Dictionary in _pending_wait_callbacks:
			var wtag: String = str(wcb.get("wait_tag", ""))
			if _is_wait_tag_active(wtag):
				next_wait_cbs.append(wcb)
			else:
				var cb: Callable = wcb["callback"] as Callable
				if cb.is_valid():
					fired_wait_cbs.append(cb)
		_pending_wait_callbacks = next_wait_cbs
		for cb: Callable in fired_wait_cbs:
			if cb.is_valid():
				cb.call()


func _is_wait_tag_active(wait_tag: String) -> bool:
	if wait_tag.is_empty():
		return false
	for inst: Dictionary in _active_instances:
		if str(inst.get("wait_tag", "")) == wait_tag:
			return true
	for item: Dictionary in _pending_part_spawns:
		if str(item.get("wait_tag", "")) == wait_tag:
			return true
	return false


func clear_all() -> void:
	for inst: Dictionary in _active_instances:
		var emitter: Node2D = inst.get("emitter", null) as Node2D
		if emitter != null and is_instance_valid(emitter):
			emitter.queue_free()
	_active_instances.clear()
	_pending_part_spawns.clear()
	_pending_callbacks.clear()
	_pending_wait_callbacks.clear()


func is_playing() -> bool:
	return (not _active_instances.is_empty()) or (not _pending_part_spawns.is_empty()) or (not _pending_callbacks.is_empty()) or (not _pending_wait_callbacks.is_empty())


func get_pending_spawn_count() -> int:
	return _pending_part_spawns.size()


## プレビュー描画用に現在のアクティブインスタンスの軌道情報を返す。
func get_active_instances_snapshot() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for inst: Dictionary in _active_instances:
		var elapsed: float = float(inst["elapsed"])
		var duration: float = maxf(0.05, float(inst["duration"]))
		out.append({
			"p0": inst["p0"],
			"p1": inst["p1"],
			"p2": inst["p2"],
			"mid_enabled": bool(inst.get("mid_enabled", false)),
			"mid_ratio": float(inst.get("mid_ratio", 0.5)),
			"p_mid": inst.get("p_mid", Vector2.ZERO),
			"p1_b": inst.get("p1_b", Vector2.ZERO),
			"elapsed": elapsed,
			"duration": duration,
			"t": clampf(elapsed / duration, 0.0, 1.0),
			"has_emitter": (inst.get("emitter", null) != null and is_instance_valid(inst.get("emitter", null))),
			"label": str(inst.get("label", "")),
			"is_initial": bool(inst.get("is_initial", false)),
		})
	return out


## 行動結果辞書から再生すべきアニメーションセットID群を解決して再生する。
func play_for_action_result(
		result: Dictionary,
		actor_state: BattlerState,
		target_states: Array[BattlerState],
		anchor_resolver: Callable,
		screen_center: Vector2,
		anim_set_db: AnimationSetDatabase,
		anim_part_db: AnimationPartDatabase,
		skill_db: SkillDatabase,
		se_db: AudioDatabase,
		on_after_sets: Callable = Callable()) -> int:
	if anim_set_db == null or anim_part_db == null or actor_state == null:
		if on_after_sets.is_valid():
			on_after_sets.call()
		return 0

	var played_count := 0
	var set_delay_frames := 0
	var action_type: int = int(result.get("action_type", -1))
	var skill_id: String = str(result.get("skill_id", "")).strip_edges()
	var skill: SkillData = skill_db.get_skill_by_id(skill_id) if (skill_db != null and not skill_id.is_empty()) else null

	var normal_set_ids := _collect_normal_attack_animation_set_ids(actor_state)
	var queue: Array[Dictionary] = []

	if skill != null:
		var actor_only: Array[BattlerState] = [actor_state]
		# 1. 発動時発動側アニメーション（対象＝発動者）
		for entry in skill.cast_actor_animations:
			for set_id: String in _resolve_skill_anim_entry(entry, normal_set_ids):
				queue.append({ "set_id": set_id, "targets": actor_only })
		# 2. 発動時対象側アニメーション（対象＝ターゲット群）
		for entry in skill.cast_target_animations:
			for set_id: String in _resolve_skill_anim_entry(entry, normal_set_ids):
				queue.append({ "set_id": set_id, "targets": target_states })
		# 3. メインアニメーション（複数可）
		for entry in skill.animations:
			for set_id: String in _resolve_skill_anim_entry(entry, normal_set_ids):
				queue.append({ "set_id": set_id, "targets": target_states })
	elif action_type == BattleAction.ACTION_TYPE_ATTACK:
		# 通常攻撃：味方は装備武器の攻撃アニメ、敵は武器アニメを再生
		for set_id: String in normal_set_ids:
			queue.append({ "set_id": set_id, "targets": target_states })

	# シールド破壊アニメーション（破壊された敵個体ごと）
	var result_targets: Array = result.get("targets", [])
	for t_entry in result_targets:
		if typeof(t_entry) != TYPE_DICTIONARY:
			continue
		if bool(t_entry.get("shield_broken", false)):
			var sb_set_id: String = str(t_entry.get("shield_break_animation_set_id", "")).strip_edges()
			if not sb_set_id.is_empty():
				var tid: int = int(t_entry.get("target_id", -1))
				var matched_target: Array[BattlerState] = []
				for ts: BattlerState in target_states:
					if ts != null and ts.get_instance_id() == tid:
						matched_target.append(ts)
						break
				if not matched_target.is_empty():
					queue.append({ "set_id": sb_set_id, "targets": matched_target })

	# 敵HP自動全回復アニメーション
	if bool(result.get("enemy_full_heal_triggered", false)):
		var fh_set_id: String = str(result.get("enemy_full_heal_animation_set_id", "")).strip_edges()
		if not fh_set_id.is_empty():
			var actor_only_fh: Array[BattlerState] = [actor_state]
			queue.append({ "set_id": fh_set_id, "targets": actor_only_fh })

	for q: Dictionary in queue:
		var sid: String = str(q["set_id"])
		var anim_set: AnimationSetData = anim_set_db.get_set_by_id(sid)
		if anim_set == null:
			continue
		var tgt_states: Array[BattlerState] = q["targets"]
		var actor_id: int = actor_state.get_instance_id()
		var target_ids: Array[int] = []
		for t: BattlerState in tgt_states:
			if t != null:
				target_ids.append(t.get_instance_id())
		played_count += play_animation_set_by_ids(anim_set, actor_id, target_ids, anchor_resolver, screen_center, anim_part_db, se_db, {}, set_delay_frames)
		set_delay_frames += maxi(0, anim_set.next_set_wait_frames)

	if on_after_sets.is_valid():
		if set_delay_frames <= 0:
			on_after_sets.call()
		else:
			_pending_callbacks.append({
				"remaining_sec": float(set_delay_frames) / SE_FPS,
				"callback": on_after_sets,
			})

	return played_count


func _collect_normal_attack_animation_set_ids(actor_state: BattlerState) -> PackedStringArray:
	var out := PackedStringArray()
	if actor_state == null:
		return out
	var src: BattlerData = actor_state.get_source_data()
	if actor_state.get_team() == BattleManager.BATTLE_TEAM_ENEMY:
		if src != null:
			var wid := src.weapon_animation_set_id.strip_edges()
			if not wid.is_empty():
				out.push_back(wid)
		return out

	# 味方側：武器装備時は装備DBの attack_animation_set_id を優先、素手（武器未装備）時は味方バトラーDBの weapon_animation_set_id を参照
	var has_equipped_weapon := false
	var eq_dict: Dictionary = actor_state.get_equipped_items()
	for slot_key in eq_dict.keys():
		var eq: EquipmentData = eq_dict[slot_key] as EquipmentData
		if eq != null and eq.equipment_category == EquipmentData.EQUIPMENT_CATEGORY_WEAPON:
			has_equipped_weapon = true
			var aid := eq.attack_animation_set_id.strip_edges()
			if not aid.is_empty():
				out.push_back(aid)
	if not has_equipped_weapon and src != null:
		var wid := src.weapon_animation_set_id.strip_edges()
		if not wid.is_empty():
			out.push_back(wid)
	return out


func _resolve_skill_anim_entry(entry: Variant, normal_set_ids: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	if not (entry is SkillAnimationEntry):
		return out
	var e: SkillAnimationEntry = entry as SkillAnimationEntry
	match e.mode:
		SkillAnimationEntry.SKILL_ANIM_MODE_NORMAL_ATTACK:
			for sid: String in normal_set_ids:
				out.push_back(sid)
		SkillAnimationEntry.SKILL_ANIM_MODE_SET:
			var set_id := e.animation_set_id.strip_edges()
			if not set_id.is_empty():
				out.push_back(set_id)
		_:
			pass
	return out


func play_animation_set(
		set_id: String,
		actor_state: BattlerState,
		target_states: Array[BattlerState],
		anchor_resolver: Callable,
		screen_center: Vector2,
		anim_set_db: AnimationSetDatabase,
		anim_part_db: AnimationPartDatabase,
		se_db: AudioDatabase) -> int:
	if anim_set_db == null or anim_part_db == null or set_id.is_empty():
		return 0
	var anim_set: AnimationSetData = anim_set_db.get_set_by_id(set_id)
	if anim_set == null:
		return 0

	var actor_id: int = actor_state.get_instance_id() if actor_state != null else -1
	var target_ids: Array[int] = []
	for t: BattlerState in target_states:
		if t != null:
			target_ids.append(t.get_instance_id())
	return play_animation_set_by_ids(anim_set, actor_id, target_ids, anchor_resolver, screen_center, anim_part_db, se_db)


func _can_part_play(part: AnimationPartData) -> bool:
	if part == null:
		return false
	if _EffectAnimationHelper.load_effekseer_effect(part.effect_file) != null:
		return true
	for se_entry in part.se_entries:
		if se_entry is AnimationSeEntry and not (se_entry as AnimationSeEntry).se_id.strip_edges().is_empty():
			return true
	return false


## 解決済みの始点・中間点・終点座標を用いてアニメーションセットを再生する（マップ・バトル共通イベントコマンド用）。
func play_animation_set_with_points(
		anim_set: AnimationSetData,
		start_pos: Vector2,
		mid_enabled: bool,
		mid_pos: Vector2,
		end_pos: Vector2,
		anim_part_db: AnimationPartDatabase,
		se_db: AudioDatabase,
		on_finished: Callable = Callable()) -> int:
	if anim_set == null or anim_part_db == null:
		if on_finished.is_valid():
			on_finished.call()
		return 0

	_wait_tag_seq += 1
	var wait_tag := "pts_%d" % _wait_tag_seq
	var point_override := {
		"enabled": true,
		"start": start_pos,
		"mid_enabled": mid_enabled,
		"mid": mid_pos,
		"end": end_pos,
	}
	var played := play_animation_set_by_ids(
		anim_set,
		-1,
		[],
		Callable(),
		end_pos,
		anim_part_db,
		se_db,
		{},
		0,
		point_override,
		wait_tag
	)
	if on_finished.is_valid():
		if played <= 0 or not _is_wait_tag_active(wait_tag):
			on_finished.call()
		else:
			_pending_wait_callbacks.append({
				"wait_tag": wait_tag,
				"callback": on_finished,
			})
	return played


func _schedule_or_spawn_part(
		part: AnimationPartData,
		actor_id: int,
		target_id: int,
		all_target_ids: Array[int],
		anchor_resolver: Callable,
		screen_center: Vector2,
		se_db: AudioDatabase,
		label: String,
		is_initial: bool,
		delay_frames: int,
		anim_part_db: AnimationPartDatabase = null,
		point_override: Dictionary = {},
		wait_tag: String = "") -> bool:
	if not _can_part_play(part):
		return false
	if delay_frames <= 0:
		return _spawn_part_by_ids(part, actor_id, target_id, all_target_ids, anchor_resolver, screen_center, se_db, label, is_initial, anim_part_db, false, Vector2.ZERO, 0, point_override, wait_tag)
	_pending_part_spawns.append({
		"remaining_sec": float(delay_frames) / SE_FPS,
		"part": part,
		"actor_id": actor_id,
		"target_id": target_id,
		"all_target_ids": all_target_ids.duplicate(),
		"anchor_resolver": anchor_resolver,
		"screen_center": screen_center,
		"se_db": se_db,
		"label": label,
		"is_initial": is_initial,
		"anim_part_db": anim_part_db,
		"has_start_override": false,
		"start_override_pos": Vector2.ZERO,
		"chain_depth": 0,
		"point_override": point_override.duplicate(true),
		"wait_tag": wait_tag,
	})
	return true


## BattlerState を介さず ID ベースでアニメーションセットを直接再生する（エディタプレビュー等でも共用）。
func play_animation_set_by_ids(
		anim_set: AnimationSetData,
		actor_id: int,
		target_ids: Array[int],
		anchor_resolver: Callable,
		screen_center: Vector2,
		anim_part_db: AnimationPartDatabase,
		se_db: AudioDatabase,
		stats: Dictionary = {},
		base_delay_frames: int = 0,
		point_override: Dictionary = {},
		wait_tag: String = "") -> int:
	if anim_set == null or anim_part_db == null:
		return 0

	var played := 0
	var skipped := 0
	var first_target_id: int = target_ids[0] if not target_ids.is_empty() else actor_id
	var part_delay := maxi(0, base_delay_frames)

	# 1. 初回再生アニメ（1回だけ再生、各パーツの next_part_wait_frames を反映）
	for part_id: String in anim_set.initial_part_ids:
		var clean_pid := part_id.strip_edges()
		if clean_pid.is_empty():
			skipped += 1
			continue
		var part: AnimationPartData = anim_part_db.get_part_by_id(clean_pid)
		if part == null:
			skipped += 1
			continue
		if _schedule_or_spawn_part(part, actor_id, first_target_id, target_ids, anchor_resolver, screen_center, se_db, "初回:" + part.display_name, true, part_delay, anim_part_db, point_override, wait_tag):
			played += 1
		else:
			skipped += 1
		part_delay += maxi(0, part.next_part_wait_frames)

	# 2. 対象ごと再生のアニメ（パーツ順に進み、同一パーツを全対象へ同時再生してから次パーツへウェイト）
	var per_target_ids: Array[int] = []
	if not target_ids.is_empty():
		per_target_ids = target_ids
	elif actor_id >= 0:
		per_target_ids = [actor_id]
	elif bool(point_override.get("enabled", false)):
		per_target_ids = [-1]

	var per_tgt_delay := part_delay
	for part_id: String in anim_set.per_target_part_ids:
		var clean_pid := part_id.strip_edges()
		if clean_pid.is_empty():
			skipped += per_target_ids.size()
			continue
		var part: AnimationPartData = anim_part_db.get_part_by_id(clean_pid)
		if part == null:
			skipped += per_target_ids.size()
			continue
		for ti in range(per_target_ids.size()):
			var tid: int = per_target_ids[ti]
			if _schedule_or_spawn_part(part, actor_id, tid, target_ids, anchor_resolver, screen_center, se_db, "対象%d:%s" % [ti + 1, part.display_name], false, per_tgt_delay, anim_part_db, point_override, wait_tag):
				played += 1
			else:
				skipped += 1
		per_tgt_delay += maxi(0, part.next_part_wait_frames)

	stats["played"] = played
	stats["skipped"] = skipped
	stats["end_part_delay_frames"] = per_tgt_delay
	stats["next_set_wait_frames"] = maxi(0, anim_set.next_set_wait_frames)
	return played


## BattlerState を介さず ID ベースで単一アニメーションパーツを直接再生する（プレビュー共用）。
func play_animation_part_by_ids(
		part: AnimationPartData,
		actor_id: int,
		target_id: int,
		all_target_ids: Array[int],
		anchor_resolver: Callable,
		screen_center: Vector2,
		se_db: AudioDatabase,
		label: String = "",
		is_initial: bool = true,
		anim_part_db: AnimationPartDatabase = null) -> bool:
	if part == null:
		return false
	return _spawn_part_by_ids(part, actor_id, target_id, all_target_ids, anchor_resolver, screen_center, se_db, label, is_initial, anim_part_db)


static func _compute_bezier_tangent(a: Vector2, c: Vector2, b: Vector2, u: float) -> Vector2:
	var cu := clampf(u, 0.0, 1.0)
	return 2.0 * (1.0 - cu) * (c - a) + 2.0 * cu * (b - c)


func _resolve_point_by_ids(
		target_type: int,
		anchor_pos: int,
		actor_id: int,
		target_id: int,
		all_target_ids: Array[int],
		anchor_resolver: Callable,
		screen_center: Vector2,
		fallback_pos: Vector2,
		is_end_point: bool,
		mid_pos: Vector2 = Vector2.ZERO,
		has_mid_pos: bool = false) -> Vector2:
	match target_type:
		AnimationPartData.ANIM_TARGET_ACTOR:
			if actor_id >= 0 and anchor_resolver.is_valid():
				return anchor_resolver.call(actor_id, anchor_pos)
			return screen_center
		AnimationPartData.ANIM_TARGET_TARGET:
			if target_id >= 0 and anchor_resolver.is_valid():
				return anchor_resolver.call(target_id, anchor_pos)
			return screen_center
		AnimationPartData.ANIM_TARGET_SCREEN_CENTER:
			return screen_center
		AnimationPartData.ANIM_TARGET_SAME_AS_MID:
			if is_end_point and has_mid_pos:
				return mid_pos
			return fallback_pos
		_:
			if is_end_point:
				# 終点「始点と同じ」
				return fallback_pos
			# 始点「全体対象用」：全対象の重心（なければ画面中央）
			if all_target_ids.is_empty() or not anchor_resolver.is_valid():
				return screen_center
			var sum := Vector2.ZERO
			var cnt := 0
			for tid: int in all_target_ids:
				if tid >= 0:
					sum += anchor_resolver.call(tid, AnimationPartData.ANIM_ANCHOR_CENTER)
					cnt += 1
			return (sum / float(cnt)) if cnt > 0 else screen_center


func _spawn_part(
		part: AnimationPartData,
		actor_state: BattlerState,
		target_state: BattlerState,
		all_targets: Array[BattlerState],
		anchor_resolver: Callable,
		screen_center: Vector2,
		se_db: AudioDatabase) -> bool:
	var actor_id: int = actor_state.get_instance_id() if actor_state != null else -1
	var target_id: int = target_state.get_instance_id() if target_state != null else -1
	var all_ids: Array[int] = []
	for t: BattlerState in all_targets:
		if t != null:
			all_ids.append(t.get_instance_id())
	return _spawn_part_by_ids(part, actor_id, target_id, all_ids, anchor_resolver, screen_center, se_db)


func _spawn_part_by_ids(
		part: AnimationPartData,
		actor_id: int,
		target_id: int,
		all_target_ids: Array[int],
		anchor_resolver: Callable,
		screen_center: Vector2,
		se_db: AudioDatabase,
		label: String = "",
		is_initial: bool = true,
		anim_part_db: AnimationPartDatabase = null,
		has_start_override: bool = false,
		start_override_pos: Vector2 = Vector2.ZERO,
		chain_depth: int = 0,
		point_override: Dictionary = {},
		wait_tag: String = "") -> bool:
	var eff_res: Resource = _EffectAnimationHelper.load_effekseer_effect(part.effect_file)
	var se_queue: Array = []
	var max_se_frame := 0
	for se_entry in part.se_entries:
		if se_entry is AnimationSeEntry:
			var se_id := (se_entry as AnimationSeEntry).se_id.strip_edges()
			var fr := maxi(0, (se_entry as AnimationSeEntry).frame)
			if not se_id.is_empty():
				se_queue.append({ "se_id": se_id, "frame": fr, "played": false })
				max_se_frame = maxi(max_se_frame, fr)

	# エフェクト未存在かつSE未設定なら安全にスキップ
	if eff_res == null and se_queue.is_empty():
		return false

	var use_point_override := bool(point_override.get("enabled", false))
	var p0 := start_override_pos
	if use_point_override and not has_start_override:
		var start_off := Vector2(
			_EffectAnimationHelper.roll_safe_range(part.start_offset_x_min, part.start_offset_x_max),
			_EffectAnimationHelper.roll_safe_range(part.start_offset_y_min, part.start_offset_y_max)
		)
		p0 = (point_override.get("start", screen_center) as Vector2) + start_off
	elif not has_start_override:
		var base_start := _resolve_point_by_ids(
			part.start_target_type,
			part.start_anchor_pos,
			actor_id,
			target_id,
			all_target_ids,
			anchor_resolver,
			screen_center,
			screen_center,
			false
		)
		var start_off := Vector2(
			_EffectAnimationHelper.roll_safe_range(part.start_offset_x_min, part.start_offset_x_max),
			_EffectAnimationHelper.roll_safe_range(part.start_offset_y_min, part.start_offset_y_max)
		)
		p0 = base_start + start_off

	# 中間点を有効にしている場合は、終点「中間点と同じ」解決のため中間点を先に計算する
	var mid_enabled := bool(point_override.get("mid_enabled", false)) if use_point_override else bool(part.mid_enabled)
	var mid_ratio := clampf(float(part.mid_ratio), 0.01, 0.99)
	var p_mid := Vector2.ZERO
	var scale_mid := Vector2.ONE
	var rot_mid := Vector3.ZERO
	if mid_enabled:
		var base_mid := (point_override.get("mid", p0) as Vector2) if use_point_override else _resolve_point_by_ids(
			part.mid_target_type,
			part.mid_anchor_pos,
			actor_id,
			target_id,
			all_target_ids,
			anchor_resolver,
			screen_center,
			p0,
			true
		)
		var mid_off := Vector2(
			_EffectAnimationHelper.roll_safe_range(part.mid_offset_x_min, part.mid_offset_x_max),
			_EffectAnimationHelper.roll_safe_range(part.mid_offset_y_min, part.mid_offset_y_max)
		)
		p_mid = base_mid + mid_off
		scale_mid = Vector2(
			_EffectAnimationHelper.roll_safe_range(part.mid_scale_x_min, part.mid_scale_x_max),
			_EffectAnimationHelper.roll_safe_range(part.mid_scale_y_min, part.mid_scale_y_max)
		)
		rot_mid = Vector3(part.mid_rot_x, part.mid_rot_y, part.mid_rot_z)

	var eff_end_target := part.end_target_type
	if not mid_enabled and eff_end_target == AnimationPartData.ANIM_TARGET_SAME_AS_MID:
		eff_end_target = AnimationPartData.ANIM_TARGET_SAME_AS_START

	var base_end := (point_override.get("end", p0) as Vector2) if use_point_override else _resolve_point_by_ids(
		eff_end_target,
		part.end_anchor_pos,
		actor_id,
		target_id,
		all_target_ids,
		anchor_resolver,
		screen_center,
		p0,
		true,
		p_mid,
		mid_enabled
	)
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
	if mid_enabled:
		var curve_off_2 := Vector2(
			_EffectAnimationHelper.roll_safe_range(part.curve_offset_2_x_min, part.curve_offset_2_x_max),
			_EffectAnimationHelper.roll_safe_range(part.curve_offset_2_y_min, part.curve_offset_2_y_max)
		)
		p1 = (p0 + p_mid) * 0.5 + curve_off
		p1_b = (p_mid + p2) * 0.5 + curve_off_2

	var scale_start := Vector2(
		_EffectAnimationHelper.roll_safe_range(part.start_scale_x_min, part.start_scale_x_max),
		_EffectAnimationHelper.roll_safe_range(part.start_scale_y_min, part.start_scale_y_max)
	)
	var scale_end := Vector2(
		_EffectAnimationHelper.roll_safe_range(part.end_scale_x_min, part.end_scale_x_max),
		_EffectAnimationHelper.roll_safe_range(part.end_scale_y_min, part.end_scale_y_max)
	)
	var rot_start := Vector3(part.start_rot_x, part.start_rot_y, part.start_rot_z)
	var rot_end := Vector3(part.end_rot_x, part.end_rot_y, part.end_rot_z)
	var start_orient := bool(part.start_orient_to_move)
	var mid_orient := bool(part.mid_orient_to_move)
	var end_orient := bool(part.end_orient_to_move)
	var init_move_angle_deg := 0.0
	var init_tan := _compute_bezier_tangent(p0, p1, p_mid if mid_enabled else p2, 0.0)
	if init_tan.length_squared() > 1e-6:
		var cand := rad_to_deg(init_tan.angle())
		if is_finite(cand):
			init_move_angle_deg = cand
	var init_rot := rot_start
	if start_orient:
		init_rot.z += init_move_angle_deg

	var duration := DEFAULT_DURATION_SEC
	var emitter: Node2D = null
	if eff_res != null and ClassDB.class_exists(&"EffekseerEmitter2D"):
		if eff_res.has_method("calculate_duration"):
			var calc_d: float = float(eff_res.call("calculate_duration"))
			if calc_d > 0.05:
				duration = calc_d
		var inst: Variant = ClassDB.instantiate(&"EffekseerEmitter2D")
		if inst is Node2D:
			emitter = inst as Node2D
			emitter.set("effect", eff_res)
			emitter.set("autoplay", false)
			emitter.set("autofree", false)
			emitter.position = p0
			emitter.scale = scale_start
			if emitter.has_method("set_orientation"):
				# EffekseerEmitter2D.orientation は度数法 (Vector3 degrees) を受け取る
				emitter.call("set_orientation", init_rot)
			add_child(emitter)
			if emitter.has_method("play"):
				emitter.call("play")
			# play() 後に回転が初期化される場合に備えて始点回転を再適用
			if emitter.has_method("set_orientation"):
				emitter.call("set_orientation", init_rot)

	if max_se_frame > 0:
		duration = maxf(duration, float(max_se_frame) / SE_FPS)

	_active_instances.append({
		"emitter": emitter,
		"elapsed": 0.0,
		"duration": duration,
		"p0": p0,
		"p1": p1,
		"p2": p2,
		"mid_enabled": mid_enabled,
		"mid_ratio": mid_ratio,
		"p_mid": p_mid,
		"p1_b": p1_b,
		"scale_start": scale_start,
		"scale_mid": scale_mid,
		"scale_end": scale_end,
		"rot_start": rot_start,
		"rot_mid": rot_mid,
		"rot_end": rot_end,
		"start_orient_to_move": start_orient,
		"mid_orient_to_move": mid_orient,
		"end_orient_to_move": end_orient,
		"last_move_angle_deg": init_move_angle_deg,
		"se_queue": se_queue,
		"se_db": se_db,
		"label": label,
		"is_initial": is_initial,
		"wait_tag": wait_tag,
	})

	# 再生終了後再生アニメ（終了前倒しフレーム対応・循環上限 MAX_ON_END_CHAIN_DEPTH）
	var next_pid := part.on_end_part_id.strip_edges()
	if not next_pid.is_empty() and anim_part_db != null:
		var next_depth := chain_depth + 1
		if next_depth >= MAX_ON_END_CHAIN_DEPTH:
			var err_msg := "再生終了後再生アニメの連鎖回数が上限（%d回）に達したため、以降の連鎖再生を中断しました。(part=%s -> %s)" % [MAX_ON_END_CHAIN_DEPTH, part.part_id, next_pid]
			push_error(err_msg)
			chain_limit_exceeded.emit(err_msg)
		else:
			var next_part: AnimationPartData = anim_part_db.get_part_by_id(next_pid)
			if next_part != null:
				var lead_sec := float(maxi(0, part.end_lead_frames)) / SE_FPS
				var trigger_sec := maxf(0.0, duration - lead_sec)
				_pending_part_spawns.append({
					"remaining_sec": trigger_sec,
					"part": next_part,
					"actor_id": actor_id,
					"target_id": target_id,
					"all_target_ids": all_target_ids.duplicate(),
					"anchor_resolver": anchor_resolver,
					"screen_center": screen_center,
					"se_db": se_db,
					"label": "連鎖:%s" % next_part.display_name,
					"is_initial": is_initial,
					"anim_part_db": anim_part_db,
					"has_start_override": true,
					"start_override_pos": p2,
					"chain_depth": next_depth,
					"point_override": ({
						"enabled": true,
						"start": p2,
						"mid_enabled": false,
						"mid": p2,
						"end": p2,
					} if use_point_override else {}),
					"wait_tag": wait_tag,
				})
	return true
