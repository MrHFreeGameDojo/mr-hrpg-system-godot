extends Control
class_name BattlePopupLayer

## 戦闘画面上にダメージ数値・回復数値・MISS・状態異常／バフの付与・解除ポップアップを表示するオーバーレイ。
## 同一バトラーへの連続・同時発生時は縦オフセットと短いフレーム間隔でスタッガー表示し、
## 跳ね上がり → 保持 → フェードアウト → queue_free() までを安全に一元管理する。

const COLOR_HP_DAMAGE := Color(1.0, 1.0, 1.0, 1.0)
const COLOR_HP_DAMAGE_CRIT := Color(1.0, 0.84, 0.24, 1.0)
const COLOR_HP_HEAL := Color(0.38, 0.96, 0.56, 1.0)
const COLOR_MP_DAMAGE := Color(0.36, 0.78, 1.0, 1.0)
const COLOR_MP_HEAL := Color(0.50, 0.96, 1.0, 1.0)
const COLOR_MISS := Color(0.82, 0.85, 0.90, 1.0)
const COLOR_ELEM_WEAK := Color(1.0, 0.78, 0.22, 1.0)
const COLOR_ELEM_RESIST := Color(0.55, 0.82, 1.0, 1.0)
const COLOR_ELEM_BLOCK := Color(0.76, 0.80, 0.86, 1.0)
const COLOR_ELEM_ABSORB := Color(0.42, 0.98, 0.62, 1.0)
const COLOR_BUFF_APPLY := Color(1.0, 0.90, 0.52, 1.0)
const COLOR_DEBUFF_APPLY := Color(1.0, 0.62, 0.72, 1.0)
const COLOR_STATUS_REMOVE := Color(0.72, 0.80, 0.90, 1.0)

const OUTLINE_DARK := Color(0.06, 0.04, 0.08, 0.95)
const OUTLINE_CRIT := Color(0.28, 0.08, 0.0, 0.98)

const FONT_SIZE_NORMAL := 24
const FONT_SIZE_CRIT := 32
const FONT_SIZE_STATUS := 20

const POPUP_HOP_SEC := 0.18
const POPUP_HOLD_END_SEC := 0.72
const POPUP_TOTAL_SEC := 1.05
const STACK_OFFSET_Y := 28.0
const STACK_OFFSET_X := 14.0
const STAGGER_SEC := 0.08

var _pending_popups: Array[Dictionary] = []
var _active_popups: Array[Dictionary] = []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 80


func _exit_tree() -> void:
	clear_all()


func clear_all() -> void:
	for item: Dictionary in _active_popups:
		var lbl: Label = item.get("label", null) as Label
		if lbl != null and is_instance_valid(lbl):
			lbl.queue_free()
	_active_popups.clear()
	_pending_popups.clear()


func get_active_count() -> int:
	return _active_popups.size()


func get_pending_count() -> int:
	return _pending_popups.size()


func _process(delta: float) -> void:
	# 1. スタッガー待機中のポップアップ生成
	if not _pending_popups.is_empty():
		var next_pending: Array[Dictionary] = []
		for p: Dictionary in _pending_popups:
			var rem: float = float(p["delay"]) - delta
			if rem <= 0.0:
				_instantiate_popup(p)
			else:
				p["delay"] = rem
				next_pending.append(p)
		_pending_popups = next_pending

	# 2. アクティブポップアップのアニメーション更新
	if _active_popups.is_empty():
		return
	var next_active: Array[Dictionary] = []
	for item: Dictionary in _active_popups:
		var lbl: Label = item.get("label", null) as Label
		if lbl == null or not is_instance_valid(lbl):
			continue
		var elapsed: float = float(item["elapsed"]) + delta
		item["elapsed"] = elapsed
		if elapsed >= POPUP_TOTAL_SEC:
			lbl.queue_free()
			continue

		var base_pos: Vector2 = item["base_pos"]
		var is_crit: bool = bool(item["is_crit"])
		var y_off := 0.0
		var alpha := 1.0
		var sc := 1.0

		if elapsed < POPUP_HOP_SEC:
			var u := clampf(elapsed / POPUP_HOP_SEC, 0.0, 1.0)
			# 上へ放物線状に跳ね上がる
			y_off = -30.0 * (1.0 - (1.0 - u) * (1.0 - u))
			var peak := 1.24 if is_crit else 1.12
			sc = lerpf(peak, 1.0, u)
		elif elapsed < POPUP_HOLD_END_SEC:
			var u := clampf((elapsed - POPUP_HOP_SEC) / (POPUP_HOLD_END_SEC - POPUP_HOP_SEC), 0.0, 1.0)
			y_off = -30.0 - 6.0 * u
			sc = 1.0
		else:
			var u := clampf((elapsed - POPUP_HOLD_END_SEC) / (POPUP_TOTAL_SEC - POPUP_HOLD_END_SEC), 0.0, 1.0)
			y_off = -36.0 - 16.0 * u
			alpha = 1.0 - u
			sc = 1.0

		lbl.position = base_pos + Vector2(0.0, y_off)
		lbl.scale = Vector2(sc, sc)
		lbl.modulate.a = clampf(alpha, 0.0, 1.0)
		next_active.append(item)

	_active_popups = next_active


func _instantiate_popup(spec: Dictionary) -> void:
	var lbl := Label.new()
	lbl.text = str(spec["text"])
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var fsize: int = int(spec["font_size"])
	var color: Color = spec["color"]
	var outline: Color = spec["outline_color"]
	lbl.add_theme_font_size_override("font_size", fsize)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", outline)
	lbl.add_theme_constant_override("outline_size", 5 if bool(spec["is_crit"]) else 4)

	var box_w := maxf(120.0, float(lbl.text.length()) * float(fsize) * 0.95 + 24.0)
	var box_h := float(fsize) + 12.0
	lbl.custom_minimum_size = Vector2(box_w, box_h)
	lbl.size = Vector2(box_w, box_h)
	lbl.pivot_offset = Vector2(box_w * 0.5, box_h * 0.5)

	var anchor: Vector2 = spec["anchor"]
	var stack_idx: int = int(spec["stack_index"])
	var jitter_x := 0.0
	if stack_idx > 0:
		jitter_x = STACK_OFFSET_X if (stack_idx % 2 == 1) else -STACK_OFFSET_X
	var base_pos := Vector2(anchor.x - box_w * 0.5 + jitter_x, anchor.y - box_h * 0.5 - float(stack_idx) * STACK_OFFSET_Y)

	var vp_size := size
	if vp_size.x > 64.0 and vp_size.y > 64.0:
		base_pos.x = clampf(base_pos.x, 4.0, maxf(4.0, vp_size.x - box_w - 4.0))
		base_pos.y = clampf(base_pos.y, 4.0, maxf(4.0, vp_size.y - box_h - 4.0))

	lbl.position = base_pos
	add_child(lbl)

	_active_popups.append({
		"label": lbl,
		"base_pos": base_pos,
		"elapsed": 0.0,
		"is_crit": bool(spec["is_crit"]),
	})


const ELEMENT_POPUP_EPSILON := 1e-6


## 属性倍率から属性相性ポップアップの表示テキストと色を解決する。
## （元の効果が回復効果、または無敵で無効化された場合は表示しない）
static func resolve_element_affinity_popup(
		element_multiplier: float,
		is_original_heal: bool = false,
		invincible_blocked: bool = false) -> Dictionary:
	if is_original_heal or invincible_blocked:
		return { "show": false, "text": "", "color": COLOR_MISS }
	if element_multiplier < -ELEMENT_POPUP_EPSILON:
		return { "show": true, "text": "RESIST！", "color": COLOR_ELEM_ABSORB }
	if absf(element_multiplier) <= ELEMENT_POPUP_EPSILON:
		return { "show": true, "text": "Block！", "color": COLOR_ELEM_BLOCK }
	if element_multiplier < 1.0 - ELEMENT_POPUP_EPSILON:
		return { "show": true, "text": "RESIST!", "color": COLOR_ELEM_RESIST }
	if element_multiplier > 1.0 + ELEMENT_POPUP_EPSILON:
		return { "show": true, "text": "WAKE！", "color": COLOR_ELEM_WEAK }
	return { "show": false, "text": "", "color": COLOR_MISS }


## StatusEffectDatabase から状態異常のポップアップ可否と表示名を解決する。
static func resolve_status_popup(raw_name: String, status_db: StatusEffectDatabase) -> Dictionary:
	var clean_name := raw_name.strip_edges()
	if clean_name.is_empty():
		return { "show": false, "label": "", "is_debuff": false }
	if status_db != null:
		for st: StatusEffectData in status_db.status_effects:
			if st == null:
				continue
			if st.display_name == clean_name or st.status_id == clean_name:
				if not st.popup_enabled:
					return { "show": false, "label": "", "is_debuff": st.is_debuff }
				var custom := st.popup_display_name.strip_edges()
				return {
					"show": true,
					"label": custom if not custom.is_empty() else st.display_name,
					"is_debuff": st.is_debuff,
				}
	# 状態異常DBに無い簡易バフ/デバフ等は通常表示
	return { "show": true, "label": clean_name, "is_debuff": false }


## 1件のポップアップをキューへ登録する。
func enqueue_popup(
		battler_id: int,
		text: String,
		color: Color,
		anchor_resolver: Callable,
		stack_index: int = 0,
		is_crit: bool = false,
		font_size: int = FONT_SIZE_NORMAL,
		outline_color: Color = OUTLINE_DARK,
		delay_sec: float = -1.0) -> void:
	if text.strip_edges().is_empty():
		return
	var anchor := Vector2(640.0, 260.0)
	if anchor_resolver.is_valid():
		anchor = anchor_resolver.call(battler_id)
	var actual_delay := (float(stack_index) * STAGGER_SEC) if delay_sec < 0.0 else maxf(0.0, delay_sec)
	var spec := {
		"battler_id": battler_id,
		"text": text,
		"color": color,
		"outline_color": outline_color,
		"anchor": anchor,
		"stack_index": maxi(0, stack_index),
		"is_crit": is_crit,
		"font_size": font_size,
		"delay": actual_delay,
	}
	if actual_delay <= 0.0:
		_instantiate_popup(spec)
	else:
		_pending_popups.append(spec)


## 行動結果辞書から全対象＋発動者のポップアップを生成・スタッガー登録する。
## 戻り値は生成／キュー登録したポップアップ件数。
func spawn_for_action_result(
		result: Dictionary,
		anchor_resolver: Callable,
		status_db: StatusEffectDatabase) -> int:
	if result.is_empty() or not bool(result.get("succeeded", false)):
		return 0

	var stack_by_id: Dictionary = {}
	var next_stack := func(bid: int) -> int:
		var idx := int(stack_by_id.get(bid, 0))
		stack_by_id[bid] = idx + 1
		return idx

	var spawned := 0
	var actor_id: int = int(result.get("actor_id", -1))
	var targets: Array = result.get("targets", [])

	for entry_v in targets:
		if not (entry_v is Dictionary):
			continue
		var entry: Dictionary = entry_v as Dictionary
		var tid: int = int(entry.get("target_id", -1))
		if tid < 0:
			continue

		# 回避 / ミス
		if bool(entry.get("is_evaded", false)) or bool(entry.get("is_missed", false)):
			enqueue_popup(tid, "MISS", COLOR_MISS, anchor_resolver, next_stack.call(tid), false, FONT_SIZE_NORMAL)
			spawned += 1
			for rem_name in entry.get("removed_statuses", []):
				var info := resolve_status_popup(str(rem_name), status_db)
				if bool(info["show"]):
					enqueue_popup(tid, "-%s" % str(info["label"]), COLOR_STATUS_REMOVE, anchor_resolver, next_stack.call(tid), false, FONT_SIZE_STATUS)
					spawned += 1
			continue

		# 属性相性ポップアップ（弱点/大弱点="WAKE！" 耐性/大耐性="RESIST!" 無効="Block！" 吸収="RESIST！"）
		if bool(entry.get("is_element_damage_evaluated", false)):
			var elem_info := resolve_element_affinity_popup(
				float(entry.get("element_multiplier", 1.0)),
				bool(entry.get("is_original_heal", false)),
				bool(entry.get("invincible_blocked", false))
			)
			if bool(elem_info["show"]):
				enqueue_popup(
					tid,
					str(elem_info["text"]),
					elem_info["color"] as Color,
					anchor_resolver,
					next_stack.call(tid),
					false,
					FONT_SIZE_STATUS
				)
				spawned += 1

		# HPダメージ / HP回復 / 蘇生 / 無敵（表示値はHP上下限で丸める前の本来の算出値を優先）
		var hp_delta: int = int(entry.get("hp_delta", 0))
		var raw_hp_delta: int = int(entry.get("raw_hp_delta", 0))
		var disp_hp_delta: int = raw_hp_delta if raw_hp_delta != 0 else hp_delta
		var is_crit: bool = bool(entry.get("is_critical", false))
		if bool(entry.get("invincible_blocked", false)):
			enqueue_popup(tid, "0", COLOR_MISS, anchor_resolver, next_stack.call(tid), false, FONT_SIZE_NORMAL)
			spawned += 1
		elif bool(entry.get("revived", false)) and disp_hp_delta > 0:
			enqueue_popup(tid, "+%d" % disp_hp_delta, COLOR_HP_HEAL, anchor_resolver, next_stack.call(tid), false, FONT_SIZE_NORMAL)
			spawned += 1
		elif disp_hp_delta < 0:
			var dmg_txt := ("%d!" % (-disp_hp_delta)) if is_crit else ("%d" % (-disp_hp_delta))
			enqueue_popup(
				tid,
				dmg_txt,
				COLOR_HP_DAMAGE_CRIT if is_crit else COLOR_HP_DAMAGE,
				anchor_resolver,
				next_stack.call(tid),
				is_crit,
				FONT_SIZE_CRIT if is_crit else FONT_SIZE_NORMAL,
				OUTLINE_CRIT if is_crit else OUTLINE_DARK
			)
			spawned += 1
		elif disp_hp_delta > 0:
			enqueue_popup(tid, "+%d" % disp_hp_delta, COLOR_HP_HEAL, anchor_resolver, next_stack.call(tid), false, FONT_SIZE_NORMAL)
			spawned += 1

		# MPダメージ / MP回復
		var mp_delta: int = int(entry.get("mp_delta", 0))
		if mp_delta < 0:
			enqueue_popup(tid, "MP %d" % mp_delta, COLOR_MP_DAMAGE, anchor_resolver, next_stack.call(tid), false, FONT_SIZE_NORMAL)
			spawned += 1
		elif mp_delta > 0:
			enqueue_popup(tid, "MP +%d" % mp_delta, COLOR_MP_HEAL, anchor_resolver, next_stack.call(tid), false, FONT_SIZE_NORMAL)
			spawned += 1

		# 被弾時HP/MP変化
		var oh_hp: int = int(entry.get("on_hit_hp_delta", 0))
		if oh_hp < 0:
			enqueue_popup(tid, "%d" % (-oh_hp), COLOR_HP_DAMAGE, anchor_resolver, next_stack.call(tid), false, FONT_SIZE_NORMAL)
			spawned += 1
		elif oh_hp > 0:
			enqueue_popup(tid, "+%d" % oh_hp, COLOR_HP_HEAL, anchor_resolver, next_stack.call(tid), false, FONT_SIZE_NORMAL)
			spawned += 1
		var oh_mp: int = int(entry.get("on_hit_mp_delta", 0))
		if oh_mp < 0:
			enqueue_popup(tid, "MP %d" % oh_mp, COLOR_MP_DAMAGE, anchor_resolver, next_stack.call(tid), false, FONT_SIZE_NORMAL)
			spawned += 1
		elif oh_mp > 0:
			enqueue_popup(tid, "MP +%d" % oh_mp, COLOR_MP_HEAL, anchor_resolver, next_stack.call(tid), false, FONT_SIZE_NORMAL)
			spawned += 1

		# ダメージ反射・吸収（発動者側）
		if actor_id >= 0:
			var reflected_dmg: int = int(entry.get("reflected_damage", 0))
			if reflected_dmg > 0:
				enqueue_popup(actor_id, "%d" % reflected_dmg, COLOR_HP_DAMAGE, anchor_resolver, next_stack.call(actor_id), false, FONT_SIZE_NORMAL)
				spawned += 1
			var drained_hp: int = int(entry.get("drained_hp", 0))
			if drained_hp > 0:
				enqueue_popup(actor_id, "+%d" % drained_hp, COLOR_HP_HEAL, anchor_resolver, next_stack.call(actor_id), false, FONT_SIZE_NORMAL)
				spawned += 1
			elif drained_hp < 0:
				enqueue_popup(actor_id, "%d" % (-drained_hp), COLOR_HP_DAMAGE, anchor_resolver, next_stack.call(actor_id), false, FONT_SIZE_NORMAL)
				spawned += 1
			var drained_mp: int = int(entry.get("drained_mp", 0))
			if drained_mp > 0:
				enqueue_popup(actor_id, "MP +%d" % drained_mp, COLOR_MP_HEAL, anchor_resolver, next_stack.call(actor_id), false, FONT_SIZE_NORMAL)
				spawned += 1
			elif drained_mp < 0:
				enqueue_popup(actor_id, "MP %d" % drained_mp, COLOR_MP_DAMAGE, anchor_resolver, next_stack.call(actor_id), false, FONT_SIZE_NORMAL)
				spawned += 1

		# 状態異常解除
		for rem_name in entry.get("removed_statuses", []):
			var info := resolve_status_popup(str(rem_name), status_db)
			if bool(info["show"]):
				enqueue_popup(tid, "-%s" % str(info["label"]), COLOR_STATUS_REMOVE, anchor_resolver, next_stack.call(tid), false, FONT_SIZE_STATUS)
				spawned += 1

		# 簡易バフ/デバフ付与
		if bool(entry.get("modifier_applied", false)):
			var mod_name := str(entry.get("applied_modifier_name", "")).strip_edges()
			if not mod_name.is_empty():
				enqueue_popup(tid, "+%s" % mod_name, COLOR_BUFF_APPLY, anchor_resolver, next_stack.call(tid), false, FONT_SIZE_STATUS)
				spawned += 1

		# 状態異常付与
		for st_v in entry.get("applied_statuses", []):
			var st_name := str((st_v as Dictionary).get("name", "")) if st_v is Dictionary else str(st_v)
			var info := resolve_status_popup(st_name, status_db)
			if bool(info["show"]):
				var col := COLOR_DEBUFF_APPLY if bool(info["is_debuff"]) else COLOR_BUFF_APPLY
				enqueue_popup(tid, "+%s" % str(info["label"]), col, anchor_resolver, next_stack.call(tid), false, FONT_SIZE_STATUS)
				spawned += 1

	# 発動者自身の状態解除・付与・スリップダメージ/自動回復
	if actor_id >= 0:
		var regen_hp: int = int(result.get("actor_regen_hp_delta", 0))
		if regen_hp < 0:
			enqueue_popup(actor_id, "%d" % (-regen_hp), COLOR_HP_DAMAGE, anchor_resolver, next_stack.call(actor_id), false, FONT_SIZE_NORMAL)
			spawned += 1
		elif regen_hp > 0:
			enqueue_popup(actor_id, "+%d" % regen_hp, COLOR_HP_HEAL, anchor_resolver, next_stack.call(actor_id), false, FONT_SIZE_NORMAL)
			spawned += 1
		var regen_mp: int = int(result.get("actor_regen_mp_delta", 0))
		if regen_mp < 0:
			enqueue_popup(actor_id, "MP %d" % regen_mp, COLOR_MP_DAMAGE, anchor_resolver, next_stack.call(actor_id), false, FONT_SIZE_NORMAL)
			spawned += 1
		elif regen_mp > 0:
			enqueue_popup(actor_id, "MP +%d" % regen_mp, COLOR_MP_HEAL, anchor_resolver, next_stack.call(actor_id), false, FONT_SIZE_NORMAL)
			spawned += 1
		for rem_name in result.get("self_removed_statuses", []):
			var info := resolve_status_popup(str(rem_name), status_db)
			if bool(info["show"]):
				enqueue_popup(actor_id, "-%s" % str(info["label"]), COLOR_STATUS_REMOVE, anchor_resolver, next_stack.call(actor_id), false, FONT_SIZE_STATUS)
				spawned += 1
		for st_v in result.get("self_applied_statuses", []):
			var st_name := str((st_v as Dictionary).get("name", "")) if st_v is Dictionary else str(st_v)
			var info := resolve_status_popup(st_name, status_db)
			if bool(info["show"]):
				var col := COLOR_DEBUFF_APPLY if bool(info["is_debuff"]) else COLOR_BUFF_APPLY
				enqueue_popup(actor_id, "+%s" % str(info["label"]), col, anchor_resolver, next_stack.call(actor_id), false, FONT_SIZE_STATUS)
				spawned += 1

	return spawned
