extends RefCounted
class_name MapRuntimeSession

## マップ探索・メニュープロトタイプ用のパーティ・所持品・装備・セーブ/ロード管理クラス。
## 各種データベースを読み込み、味方パーティの BattlerState 構築、アイテム/スキル使用、
## 装備変更（EP上限・ブロック対象スロット反映）、および JSON セーブ/ロードを管理する。

const SAVE_SLOT_COUNT := 5
const SAVE_SUBDIR := "saves/"
const SAVE_META_FILE := "save_meta.json"
const INT_VAR_MIN: int = -999999999999
const INT_VAR_MAX: int = 999999999999
const FLOAT_VAR_MIN: float = -999999999999.0
const FLOAT_VAR_MAX: float = 999999999999.0
const GOLD_MAX: int = 999999999999
const SELF_SLOT_MIN: int = 1
const SELF_SLOT_MAX: int = 5

var battler_db: BattlerDatabase = null
var skill_db: SkillDatabase = null
var equipment_db: EquipmentDatabase = null
var equipment_slot_db: EquipmentSlotDatabase = null
var status_db: StatusEffectDatabase = null
var element_db: ElementDatabase = null
var condition_db: ConditionDatabase = null
var tag_condition_db: TagConditionDatabase = null
var system_db: GameSystemDatabase = null
var enemy_troop_db: EnemyTroopDatabase = null
var flag_name_db: FlagNameDatabase = null
var int_var_name_db: IntVarNameDatabase = null
var float_var_name_db: FloatVarNameDatabase = null
var string_var_name_db: StringVarNameDatabase = null
var staff_roll_db: StaffRollDatabase = null
var bgm_db: AudioDatabase = null
var bgs_db: AudioDatabase = null
var me_db: AudioDatabase = null
var se_db: AudioDatabase = null
var icon_set_db: IconSetDatabase = null

var party: Array[BattlerState] = []
var reserve_actors: Dictionary = {}        # battler_id (String) -> BattlerState（離脱時の状態退避用）
var inventory_items: Dictionary = {}       # skill_id (String) -> count (int)
var inventory_equipments: Dictionary = {}  # equipment_id (String) -> count (int)
var gold: int = 500
var play_time_seconds: float = 0.0
var has_run_game_start_event: bool = false
var current_map_id: String = ""
var encounter_step_counter: int = 0
## スキルによるマップ上のエンカウント率操作（効果値・残り持続歩数、セーブ対象）
var encounter_rate_modifier_value: float = 0.0
var encounter_rate_modifier_steps_remaining: int = 0

## システム禁止フラグ（イベントコマンド「システム禁止フラグ操作」で切替）
var save_disabled: bool = false
var menu_disabled: bool = false
var encounter_disabled: bool = false

## セッション中のオーディオ設定（「戦闘BGMの変更」等コマンドで変更、セーブ対象）
var current_battle_bgm_id: String = ""
var current_victory_me_id: String = ""
var current_victory_bgm_id: String = ""

## イベントコマンド用のフラグ・各種変数ストレージ
var flags: Dictionary = {}          # flag_key (String) -> bool (ON/OFF)
var int_vars: Dictionary = {}       # var_key (String) -> int (±999,999,999,999)
var float_vars: Dictionary = {}     # var_key (String) -> float (±999,999,999,999.0)
var string_vars: Dictionary = {}    # var_key (String) -> String
## 各マップイベント固有のセルフフラグ・セルフ通常変数 (event_scope_key -> { "1".."5": val })
var self_flags: Dictionary = {}
var self_int_vars: Dictionary = {}
var _next_actor_instance_id: int = 1
var start_origin: String = "new_game"
var loaded_from_slot: int = -1


func initialize_from_databases(grant_all_items_and_equips: bool = true) -> void:
	battler_db = DatabaseStorage.load_database(DatabaseStorage.BATTLER_DB_FILE) as BattlerDatabase
	skill_db = DatabaseStorage.load_database(DatabaseStorage.SKILL_DB_FILE) as SkillDatabase
	equipment_db = DatabaseStorage.load_database(DatabaseStorage.EQUIPMENT_DB_FILE) as EquipmentDatabase
	equipment_slot_db = DatabaseStorage.load_database(DatabaseStorage.EQUIPMENT_SLOT_DB_FILE) as EquipmentSlotDatabase
	status_db = DatabaseStorage.load_database(DatabaseStorage.STATUS_DB_FILE) as StatusEffectDatabase
	element_db = DatabaseStorage.load_database(DatabaseStorage.ELEMENT_DB_FILE) as ElementDatabase
	condition_db = DatabaseStorage.load_database(DatabaseStorage.CONDITION_DB_FILE) as ConditionDatabase
	tag_condition_db = DatabaseStorage.load_database(DatabaseStorage.TAG_CONDITION_DB_FILE) as TagConditionDatabase
	system_db = DatabaseStorage.load_database(DatabaseStorage.SYSTEM_DB_FILE) as GameSystemDatabase
	enemy_troop_db = DatabaseStorage.load_database(DatabaseStorage.ENEMY_TROOP_DB_FILE) as EnemyTroopDatabase
	flag_name_db = DatabaseStorage.load_database(DatabaseStorage.FLAG_NAME_DB_FILE) as FlagNameDatabase
	int_var_name_db = DatabaseStorage.load_database(DatabaseStorage.INT_VAR_NAME_DB_FILE) as IntVarNameDatabase
	float_var_name_db = DatabaseStorage.load_database(DatabaseStorage.FLOAT_VAR_NAME_DB_FILE) as FloatVarNameDatabase
	string_var_name_db = DatabaseStorage.load_database(DatabaseStorage.STRING_VAR_NAME_DB_FILE) as StringVarNameDatabase
	staff_roll_db = DatabaseStorage.load_staff_roll_database()
	bgm_db = DatabaseStorage.load_audio_database(DatabaseStorage.AUDIO_CATEGORY_BGM)
	bgs_db = DatabaseStorage.load_audio_database(DatabaseStorage.AUDIO_CATEGORY_BGS)
	me_db = DatabaseStorage.load_audio_database(DatabaseStorage.AUDIO_CATEGORY_ME)
	se_db = DatabaseStorage.load_audio_database(DatabaseStorage.AUDIO_CATEGORY_SE)
	icon_set_db = DatabaseStorage.load_database(DatabaseStorage.ICON_SET_DB_FILE) as IconSetDatabase

	# 仕様: ゲーム開始時はパーティメンバー0人で開始し、ゲーム開始時自動実行イベント等で加入させる
	party.clear()
	reserve_actors.clear()
	inventory_items.clear()
	inventory_equipments.clear()
	flags.clear()
	int_vars.clear()
	float_vars.clear()
	string_vars.clear()
	self_flags.clear()
	self_int_vars.clear()
	gold = 500
	play_time_seconds = 0.0
	has_run_game_start_event = false
	current_map_id = resolve_initial_start_map_id()
	encounter_step_counter = 0
	encounter_rate_modifier_value = 0.0
	encounter_rate_modifier_steps_remaining = 0
	save_disabled = false
	menu_disabled = false
	encounter_disabled = false
	current_battle_bgm_id = system_db.battle_bgm_id if system_db != null else ""
	current_victory_me_id = system_db.victory_me_id if system_db != null else ""
	current_victory_bgm_id = system_db.victory_bgm_id if system_db != null else ""
	_next_actor_instance_id = 1
	start_origin = "new_game"
	loaded_from_slot = -1

	if grant_all_items_and_equips:
		# プロトタイプ確認用の初期所持アイテム（action_type == ITEM を各5個）
		if skill_db != null:
			for sk: SkillData in skill_db.skills:
				if sk != null and sk.action_type == BattleAction.ACTION_TYPE_ITEM and not sk.skill_id.is_empty():
					inventory_items[sk.skill_id] = 5

		# プロトタイプ確認用の初期所持装備（全装備を各2個）
		if equipment_db != null:
			for eq: EquipmentData in equipment_db.equipments:
				if eq != null and not eq.equipment_id.is_empty():
					inventory_equipments[eq.equipment_id] = 2

	_sync_all_flag_contexts()


func resolve_initial_start_map_id() -> String:
	if system_db != null:
		var sys_map := system_db.start_map_id.strip_edges()
		if not sys_map.is_empty():
			return sys_map
	return DatabaseStorage.get_default_start_map_id()


func get_initial_player_start_pos(map_data: MapData) -> Vector2i:
	if map_data == null:
		return Vector2i.ZERO
	if system_db != null:
		var sys_map := system_db.start_map_id.strip_edges()
		if not sys_map.is_empty() and map_data.map_id == sys_map and system_db.start_pos_x >= 0 and system_db.start_pos_y >= 0:
			return Vector2i(
				clampi(system_db.start_pos_x, 0, maxi(0, map_data.width - 1)),
				clampi(system_db.start_pos_y, 0, maxi(0, map_data.height - 1))
			)
	return map_data.player_start_pos


func _sync_member_contexts(state: BattlerState) -> void:
	if state == null:
		return
	state.set_condition_context(condition_db, tag_condition_db, 1)
	state.set_database_context(status_db, element_db)
	state.set_equipment_slot_database(equipment_slot_db)
	state.set_runtime_flags(flags)


func _sync_all_flag_contexts() -> void:
	if condition_db != null:
		condition_db.set_runtime_flags(flags)
	for m: BattlerState in party:
		if m != null:
			m.set_runtime_flags(flags)
	for aid in reserve_actors.keys():
		var rm = reserve_actors[aid]
		if rm is BattlerState:
			(rm as BattlerState).set_runtime_flags(flags)


## 先頭パーティメンバーに設定された味方歩行画像パスを返す（パーティ未加入・未設定時は味方バトラーDBからフォールバック）
func get_leader_walk_graphic_path() -> String:
	if not party.is_empty() and party[0] != null:
		var src: BattlerData = party[0].get_source_data()
		if src != null and not src.walk_graphic_path.strip_edges().is_empty():
			return src.walk_graphic_path.strip_edges()
	if battler_db != null:
		for b: BattlerData in battler_db.battlers:
			if b != null and b.is_ally and not b.walk_graphic_path.strip_edges().is_empty():
				return b.walk_graphic_path.strip_edges()
	return ""


## システム禁止フラグの設定 ("save" | "menu" | "encounter")
func set_system_restriction(flag_target: String, disabled: bool) -> void:
	match flag_target:
		"save":
			save_disabled = disabled
		"menu":
			menu_disabled = disabled
		"encounter":
			encounter_disabled = disabled


func is_system_restricted(flag_target: String) -> bool:
	match flag_target:
		"save":
			return save_disabled
		"menu":
			return menu_disabled
		"encounter":
			return encounter_disabled
	return false


## パーティメンバー全員のエンカウント減少率を合算して返す（パッシブ・装備・状態異常＋マップスキル補正）
func get_party_encounter_reduction_rate() -> float:
	var total := 0.0
	for m: BattlerState in party:
		if m == null:
			continue
		_sync_member_contexts(m)
		total += m.get_effective_encounter_reduction_rate()
	if encounter_rate_modifier_steps_remaining > 0:
		total += encounter_rate_modifier_value
	return clampf(total, -10.0, 5.0)


## エンカウント減少率を考慮した実効必要歩数を返す。
## エンカウント無効（base_steps <= 0 または 減少率 >= 100%）の場合は -1 を返す。
func get_effective_encounter_steps(base_steps: int) -> int:
	if base_steps <= 0:
		return -1
	var reduction := get_party_encounter_reduction_rate()
	if reduction >= 1.0 - 1e-6:
		return -1
	# 0.5 → denom=0.5 → 必要歩数2倍（発生率半減） / -1.0 → denom=2.0 → 必要歩数半分（発生率2倍）
	var denom := maxf(0.01, 1.0 - reduction)
	return maxi(1, int(round(float(base_steps) / denom)))


## マップ上のスキル等でエンカウント率操作を設定する（0.5=半減, -1.0=2倍）
func apply_encounter_rate_modifier(modifier_value: float, duration_steps: int) -> void:
	if duration_steps <= 0 or is_zero_approx(modifier_value):
		return
	encounter_rate_modifier_value = clampf(modifier_value, -10.0, 1.0)
	encounter_rate_modifier_steps_remaining = maxi(0, duration_steps)


## 戦闘終了時（勝利・逃走・敗北を問わず）に控えメンバーの残り戦闘回数クールタイムを1減算する。
## （戦闘参加メンバーは BattleManager 側で減算済みのため、控えのみ減算して二重減算を防止する）
func tick_reserve_battle_cooldowns_on_battle_end() -> void:
	for aid in reserve_actors.keys():
		var rm = reserve_actors[aid]
		if rm is BattlerState:
			(rm as BattlerState).tick_battle_cooldowns_on_battle_end()


## マップ上でプレイヤーが1歩移動した際の処理（移動時解除フラグONの状態異常・エンカウント率操作歩数減算）
func on_player_map_step() -> PackedStringArray:
	var messages: PackedStringArray = PackedStringArray()
	if encounter_rate_modifier_steps_remaining > 0:
		encounter_rate_modifier_steps_remaining -= 1
		if encounter_rate_modifier_steps_remaining <= 0:
			encounter_rate_modifier_steps_remaining = 0
			encounter_rate_modifier_value = 0.0
			messages.push_back("エンカウント率操作の効果が切れた。")
	for m: BattlerState in party:
		if m == null:
			continue
		var removed: PackedStringArray = m.remove_statuses_on_map_move()
		for st_name in removed:
			messages.push_back("%s の [%s] が移動により解除された。" % [m.get_display_name(), str(st_name)])
	return messages


func get_max_party_members() -> int:
	if system_db != null:
		return clampi(int(system_db.max_party_members), 1, 10)
	return 4


func _create_actor_state(b_data: BattlerData) -> BattlerState:
	if b_data == null:
		return null
	var state := BattlerState.new()
	state.initialize_from_data(b_data, _next_actor_instance_id, BattleManager.BATTLE_TEAM_PLAYER)
	_next_actor_instance_id += 1
	_sync_member_contexts(state)
	refresh_member_skills(state, false)
	_apply_initial_equipment(state)
	refresh_member_skills(state, true)
	return state


func add_party_member(actor_id: String, initialize_actor: bool = false) -> Dictionary:
	var aid := actor_id.strip_edges()
	if aid.is_empty():
		return { "ok": false, "reason": "invalid_id", "message": "対象アクターIDが空です。" }
	if battler_db == null:
		return { "ok": false, "reason": "no_db", "message": "バトラーDBが読み込まれていません。" }

	# 既にパーティに所属している場合は重複加入させない
	for m: BattlerState in party:
		if m != null and m.get_source_data() != null and m.get_source_data().battler_id == aid:
			return { "ok": false, "reason": "already_in_party", "message": "既にパーティに所属しています。" }

	var max_members := get_max_party_members()
	if party.size() >= max_members:
		return { "ok": false, "reason": "party_full", "message": "パーティ人数が最大(%d人)に達しています。" % max_members }

	var b_data: BattlerData = battler_db.get_battler_by_id(aid)
	if b_data == null or not b_data.is_ally:
		return { "ok": false, "reason": "not_found", "message": "指定された味方バトラー(%s)が見つかりません。" % aid }

	var state: BattlerState = null
	if not initialize_actor and reserve_actors.has(aid) and reserve_actors[aid] is BattlerState:
		state = reserve_actors[aid] as BattlerState
		reserve_actors.erase(aid)
		_sync_member_contexts(state)
		refresh_member_skills(state, false)
	else:
		reserve_actors.erase(aid)
		state = _create_actor_state(b_data)

	if state == null:
		return { "ok": false, "reason": "create_failed", "message": "アクター状態の生成に失敗しました。" }

	party.append(state)
	return { "ok": true, "reason": "added", "message": "%s がパーティに加わった！" % state.get_display_name() }


func remove_party_member(actor_id: String) -> Dictionary:
	var aid := actor_id.strip_edges()
	if aid.is_empty():
		return { "ok": false, "reason": "invalid_id", "message": "対象アクターIDが空です。" }
	for i in range(party.size()):
		var m := party[i]
		if m != null and m.get_source_data() != null and m.get_source_data().battler_id == aid:
			party.remove_at(i)
			reserve_actors[aid] = m
			return { "ok": true, "reason": "removed", "message": "%s がパーティから外れた。" % m.get_display_name() }
	return { "ok": false, "reason": "not_in_party", "message": "指定された味方はパーティにいません。" }


func _resolve_target_members(target_scope: String, actor_id: String) -> Array[BattlerState]:
	var result: Array[BattlerState] = []
	if target_scope == "all":
		for m: BattlerState in party:
			if m != null:
				result.append(m)
	else:
		var member := find_party_member(actor_id)
		if member != null:
			result.append(member)
	return result


func full_recover_targets(target_scope: String, actor_id: String = "") -> void:
	for m: BattlerState in _resolve_target_members(target_scope, actor_id):
		m.full_recover()


func change_hp_targets(target_scope: String, actor_id: String, delta: int, allow_knockout: bool) -> void:
	for m: BattlerState in _resolve_target_members(target_scope, actor_id):
		m.change_hp_by_event(delta, allow_knockout)


func change_mp_targets(target_scope: String, actor_id: String, delta: int) -> void:
	for m: BattlerState in _resolve_target_members(target_scope, actor_id):
		m.change_mp_by_event(delta)


func change_tp_targets(target_scope: String, actor_id: String, delta: float) -> void:
	for m: BattlerState in _resolve_target_members(target_scope, actor_id):
		m.change_tp_by_event(delta)


func change_level_targets(target_scope: String, actor_id: String, delta: int) -> void:
	for m: BattlerState in _resolve_target_members(target_scope, actor_id):
		var diff := m.change_level(delta, true)
		if diff != 0:
			refresh_member_skills(m, false)


func change_exp_targets(target_scope: String, actor_id: String, delta: int) -> void:
	for m: BattlerState in _resolve_target_members(target_scope, actor_id):
		var lv_diff := m.gain_experience(delta)
		if lv_diff != 0:
			refresh_member_skills(m, false)


func change_skill_targets(target_scope: String, actor_id: String, skill_id: String, operation: String = "add") -> void:
	var sid := skill_id.strip_edges()
	if sid.is_empty():
		return
	for m: BattlerState in _resolve_target_members(target_scope, actor_id):
		if operation == "remove":
			m.forget_skill_by_id(sid)
		else:
			m.learn_skill_by_id(sid)
		refresh_member_skills(m, false)


func change_status_targets(target_scope: String, actor_id: String, status_id: String, operation: String = "add") -> void:
	var sid := status_id.strip_edges()
	if sid.is_empty():
		return
	var targets := _resolve_target_members(target_scope, actor_id)
	if targets.is_empty():
		return
	if operation == "remove":
		for m: BattlerState in targets:
			m.remove_status_effect(sid)
		return
	if status_db == null:
		return
	var st: StatusEffectData = status_db.get_status_effect_by_id(sid)
	if st == null:
		return
	var turns: int = -1 if st.is_permanent else maxi(1, int(st.min_duration))
	for m: BattlerState in targets:
		m.add_or_refresh_status_effect(st, turns, false)
		# 即死設定（HP0で戦闘不能）の状態異常を付与した場合は戦闘不能も適用
		if st.instant_death_mode == 2 and m.is_alive():
			m.change_hp_by_event(-m.get_current_hp(), true)


func _apply_initial_equipment(member: BattlerState) -> void:
	if member == null or equipment_db == null:
		return
	var src: BattlerData = member.get_source_data()
	if src == null:
		return
	var init_eq: Dictionary = src.initial_equipment
	for slot_id in init_eq.keys():
		var eq_id := str(init_eq[slot_id])
		if eq_id.is_empty():
			continue
		var eq: EquipmentData = equipment_db.get_equipment_by_id(eq_id)
		if eq != null and member.can_equip(str(slot_id), eq):
			member.equip_item(str(slot_id), eq)


func refresh_member_skills(member: BattlerState, refill_resources: bool = false) -> void:
	if member == null:
		return
	var src: BattlerData = member.get_source_data()
	var resolved: Array[SkillData] = []
	var seen_ids := {}
	var forgotten_ids: PackedStringArray = member.get_forgotten_skill_ids()

	var append_skill_by_id := func(sid: String) -> void:
		if sid.is_empty() or seen_ids.has(sid) or forgotten_ids.has(sid) or skill_db == null:
			return
		var sk: SkillData = skill_db.get_skill_by_id(sid)
		if sk != null:
			resolved.append(sk)
			seen_ids[sid] = true

	if src != null:
		var lv := member.get_level()
		for entry: SkillLearnEntry in src.learnable_skills:
			if entry != null and entry.learn_level <= lv:
				append_skill_by_id.call(entry.skill_id)
		for sid: String in src.skill_ids:
			append_skill_by_id.call(sid)
		for sk_direct: SkillData in src.skills:
			if sk_direct != null and not seen_ids.has(sk_direct.skill_id) and not forgotten_ids.has(sk_direct.skill_id):
				resolved.append(sk_direct)
				seen_ids[sk_direct.skill_id] = true

	for granted_sid: String in member.get_equipment_granted_skill_ids():
		append_skill_by_id.call(granted_sid)

	for extra_sid: String in member.get_extra_learned_skill_ids():
		append_skill_by_id.call(extra_sid)

	var typed := Array(resolved, TYPE_OBJECT, &"SkillData", null)
	member.set_resolved_skills(typed, refill_resources)


func get_item_data(skill_id: String) -> SkillData:
	if skill_db == null or skill_id.is_empty():
		return null
	return skill_db.get_skill_by_id(skill_id)


func get_equipment_data(equipment_id: String) -> EquipmentData:
	if equipment_db == null or equipment_id.is_empty():
		return null
	return equipment_db.get_equipment_by_id(equipment_id)


func get_slot_list() -> Array[EquipmentSlotData]:
	var result: Array[EquipmentSlotData] = []
	if equipment_slot_db == null:
		return result
	for slot: EquipmentSlotData in equipment_slot_db.slots:
		if slot != null:
			result.append(slot)
	return result


func is_ally_target_scope(scope: int) -> bool:
	return MenuSkillItemListModel.is_ally_target_scope(scope)


func is_all_ally_scope(scope: int) -> bool:
	return MenuSkillItemListModel.is_all_ally_scope(scope)


func is_skill_visible_on_map(member: BattlerState, skill: SkillData) -> bool:
	if member != null:
		_sync_member_contexts(member)
	return MenuSkillItemListModel.is_skill_visible_on_map(member, skill, condition_db, tag_condition_db, flags)


func can_use_item_on_map(item: SkillData) -> bool:
	return MenuSkillItemListModel.can_use_item_on_map(item)


func can_use_skill_on_map(skill: SkillData) -> bool:
	return MenuSkillItemListModel.can_use_skill_on_map(skill)


func _resolve_map_skill_rate_multiplier(user: BattlerState, skill: SkillData, default_rate: float) -> float:
	if user == null or skill == null:
		return maxf(0.1, default_rate)
	match skill.damage_rate_override:
		BattleAction.DAMAGE_RATE_OVERRIDE_PHYSICAL:
			return maxf(0.1, 1.0 + user.get_effective_physical_damage_bonus_rate())
		BattleAction.DAMAGE_RATE_OVERRIDE_MAGIC:
			return maxf(0.1, 1.0 + user.get_effective_magic_damage_bonus_rate())
		BattleAction.DAMAGE_RATE_OVERRIDE_HEAL:
			return maxf(0.1, 1.0 + user.get_effective_heal_bonus_rate())
		BattleAction.DAMAGE_RATE_OVERRIDE_ITEM:
			return maxf(0.1, user.get_effective_item_effect_rate())
		_:
			return maxf(0.1, default_rate)


func can_pay_skill_costs_on_map(user: BattlerState, skill: SkillData) -> Dictionary:
	return MenuSkillItemListModel.evaluate_map_skill_costs(
		user,
		skill,
		gold,
		int_vars,
		inventory_items,
		skill_db,
		int_var_name_db
	)


func _apply_map_item_effect_to_targets(item: SkillData, user: BattlerState, target_indices: PackedInt32Array) -> Dictionary:
	var default_item_rate := user.get_effective_item_effect_rate() if user != null else 1.0
	var item_rate := _resolve_map_skill_rate_multiplier(user, item, default_item_rate)
	var mult := item.attack_power_multiplier if item.attack_power_multiplier > 0.0 else 1.0

	var any_effect := false
	var logs: PackedStringArray = PackedStringArray()

	for tidx in target_indices:
		if tidx < 0 or tidx >= party.size():
			continue
		var target := party[tidx]
		var target_effects: PackedStringArray = PackedStringArray()

		if not target.is_alive():
			if item.revive_target:
				var rev_hp := maxi(1, int(round(maxf(1.0, float(item.base_power) * mult) * item_rate)))
				var gained := target.revive(rev_hp)
				target_effects.push_back("蘇生(HP+%d)" % gained)
				any_effect = true
		else:
			var can_heal_hp := (
				(item.allow_overheal_hp and target.get_current_hp() <= target.get_max_hp())
				or (not item.allow_overheal_hp and target.get_current_hp() < target.get_max_hp())
			)
			if item.base_power > 0 and can_heal_hp:
				var heal_amount := maxi(1, int(round(maxf(1.0, float(item.base_power) * mult) * item_rate)))
				var healed := target.apply_heal_ex(heal_amount, item.allow_overheal_hp)
				if healed > 0:
					target_effects.push_back("HP+%d" % healed)
					any_effect = true
			var can_heal_mp := (
				(item.allow_overheal_mp and target.get_current_mp() <= target.get_max_mp())
				or (not item.allow_overheal_mp and target.get_current_mp() < target.get_max_mp())
			)
			if item.mp_base_power > 0 and can_heal_mp:
				var mp_amount := maxi(1, int(round(float(item.mp_base_power) * item_rate)))
				var mp_delta := target.apply_mp_change_ex(mp_amount, item.allow_overheal_mp)
				if mp_delta > 0:
					target_effects.push_back("MP+%d" % mp_delta)
					any_effect = true
			var can_heal_tp := (
				(item.allow_overheal_tp and target.get_current_tp() <= float(target.get_max_tp()) + 1e-6)
				or (not item.allow_overheal_tp and target.get_current_tp() < float(target.get_max_tp()) - 1e-6)
			)
			if item.tp_base_power > 0.0 and can_heal_tp:
				var tp_delta := target.apply_tp_change_ex(item.tp_base_power, item.allow_overheal_tp)
				if tp_delta > 0.0:
					target_effects.push_back("TP+%.1f" % tp_delta)
					any_effect = true
			for rem: StatusRemoveEntry in item.status_removes:
				if rem != null and target.has_status_effect(rem.status_id):
					if target.remove_status_effect(rem.status_id):
						var st_name := rem.status_id
						if status_db != null:
							var st := status_db.get_status_effect_by_id(rem.status_id)
							if st != null:
								st_name = st.display_name
						target_effects.push_back("%s解除" % st_name)
						any_effect = true
			# 使用時スキル習得（通常スキル・パッシブのみ）
			for lsid_raw in item.learn_skill_ids:
				var lsid := str(lsid_raw).strip_edges()
				if lsid.is_empty():
					continue
				var lsk: SkillData = skill_db.get_skill_by_id(lsid) if skill_db != null else null
				if lsk != null and lsk.action_type == SkillData.ACTION_TYPE_ITEM:
					continue
				if target.learn_skill_by_id(lsid):
					var lsk_name := lsk.display_name if (lsk != null and not lsk.display_name.is_empty()) else lsid
					target_effects.push_back("%s習得" % lsk_name)
					any_effect = true
			# 使用時能力値変化（恒久加算）
			for ge: StatGrowthEntry in item.stat_change_entries:
				if ge == null:
					continue
				var gstat := int(ge.target_stat)
				var gmin := mini(int(ge.min_amount), int(ge.max_amount))
				var gmax := maxi(int(ge.min_amount), int(ge.max_amount))
				var rolled := randi_range(gmin, gmax) if gmax > gmin else gmin
				if rolled != 0:
					var actual := target.add_permanent_stat_bonus(gstat, rolled)
					if actual != 0:
						var sname := BattlerState.get_dependent_stat_display_name(gstat)
						var sign_str := "+" if actual > 0 else ""
						target_effects.push_back("%s%s%d" % [sname, sign_str, actual])
						any_effect = true

		if not target_effects.is_empty():
			logs.push_back("%s: %s" % [target.get_display_name(), ", ".join(target_effects)])

	# マップ専用のエンカウント率操作効果（0.5=半減, -1.0=2倍）
	var enc_mod := float(item.encounter_rate_modifier)
	var enc_steps := int(item.encounter_rate_modifier_steps)
	if not is_zero_approx(enc_mod) and enc_steps > 0:
		apply_encounter_rate_modifier(enc_mod, enc_steps)
		any_effect = true
		logs.push_back("エンカウント率操作 %.2f（%d歩）" % [enc_mod, enc_steps])

	return { "any_effect": any_effect, "logs": logs }


func _apply_transform_after_use_on_map(is_equipment: bool, source_id: String, mode: int, target_id: String) -> String:
	if mode == SkillData.ITEM_TRANSFORM_NONE:
		return ""
	if is_equipment:
		add_equipment(source_id, -1)
	else:
		add_item(source_id, -1)
	if mode == SkillData.ITEM_TRANSFORM_SKILL and not target_id.is_empty():
		var to_item := get_item_data(target_id)
		if to_item != null:
			add_item(target_id, 1)
			return "%s に変化した！" % to_item.display_name
	elif mode == SkillData.ITEM_TRANSFORM_EQUIPMENT and not target_id.is_empty():
		var to_eq := get_equipment_data(target_id)
		if to_eq != null:
			add_equipment(target_id, 1)
			return "%s に変化した！" % to_eq.display_name
	return ""


func use_item_on_targets(item_id: String, user_idx: int, target_indices: PackedInt32Array) -> Dictionary:
	var count := int(inventory_items.get(item_id, 0))
	if count <= 0:
		return { "ok": false, "message": "対象アイテムを所持していません。" }
	var item := get_item_data(item_id)
	if not can_use_item_on_map(item):
		return { "ok": false, "message": "このアイテムはマップ上では使用できません。" }
	if target_indices.is_empty():
		return { "ok": false, "message": "使用対象が選択されていません。" }

	var user: BattlerState = party[user_idx] if (user_idx >= 0 and user_idx < party.size()) else (party[0] if not party.is_empty() else null)
	var eff := _apply_map_item_effect_to_targets(item, user, target_indices)
	var any_effect := bool(eff.get("any_effect", false))
	var logs: PackedStringArray = eff.get("logs", PackedStringArray())

	if not any_effect:
		return { "ok": false, "message": "効果がなかったため %s は消費されませんでした。" % item.display_name }

	var tf_msg := _apply_transform_after_use_on_map(false, item_id, int(item.transform_after_use_mode), str(item.transform_after_use_id))
	var msg := "%s を使用しました！（%s）" % [item.display_name, " / ".join(logs)]
	if not tf_msg.is_empty():
		msg += " " + tf_msg
	return {
		"ok": true,
		"message": msg,
	}


func use_equipment_on_targets(equip_id: String, user_idx: int, target_indices: PackedInt32Array) -> Dictionary:
	var count := get_equipment_count(equip_id)
	if count <= 0:
		return { "ok": false, "message": "対象装備を所持していません。" }
	var eq := get_equipment_data(equip_id)
	if eq == null or eq.use_item_skill_id.is_empty():
		return { "ok": false, "message": "この装備はアイテムとして使用できません。" }
	var item := get_item_data(eq.use_item_skill_id)
	if not can_use_item_on_map(item):
		return { "ok": false, "message": "この装備はマップ上では使用できません。" }
	if target_indices.is_empty():
		return { "ok": false, "message": "使用対象が選択されていません。" }

	var user: BattlerState = party[user_idx] if (user_idx >= 0 and user_idx < party.size()) else (party[0] if not party.is_empty() else null)
	var eff := _apply_map_item_effect_to_targets(item, user, target_indices)
	var any_effect := bool(eff.get("any_effect", false))
	var logs: PackedStringArray = eff.get("logs", PackedStringArray())

	if not any_effect:
		return { "ok": false, "message": "効果がなかったため %s は使用されませんでした。" % eq.display_name }

	var tf_msg := _apply_transform_after_use_on_map(true, equip_id, int(eq.transform_after_use_mode), str(eq.transform_after_use_id))
	var msg := "%s を使用しました！（%s）" % [eq.display_name, " / ".join(logs)]
	if not tf_msg.is_empty():
		msg += " " + tf_msg
	return {
		"ok": true,
		"message": msg,
	}


func use_skill_on_targets(user_idx: int, skill: SkillData, target_indices: PackedInt32Array) -> Dictionary:
	if user_idx < 0 or user_idx >= party.size():
		return { "ok": false, "message": "使用者が不正です。" }
	var user := party[user_idx]
	if not user.is_alive():
		return { "ok": false, "message": "%s は戦闘不能のためスキルを使えません。" % user.get_display_name() }
	if not can_use_skill_on_map(skill):
		return { "ok": false, "message": "「%s」はマップ上では使用できません。" % (skill.display_name if skill != null else "") }
	if target_indices.is_empty():
		return { "ok": false, "message": "対象が選択されていません。" }

	var cost_check := can_pay_skill_costs_on_map(user, skill)
	if not bool(cost_check.get("ok", false)):
		return { "ok": false, "message": str(cost_check.get("reason", "コストが不足しています。")) }

	var hp_cost := int(cost_check.get("hp_cost", 0))
	var mp_cost := int(cost_check.get("mp_cost", 0))
	var tp_cost := float(cost_check.get("tp_cost", 0.0))
	var gold_cost := int(cost_check.get("gold_cost", 0))
	var var_cost_key := str(cost_check.get("var_cost_key", ""))
	var var_cost := int(cost_check.get("var_cost", 0))

	var heal_bonus := _resolve_map_skill_rate_multiplier(user, skill, 1.0 + user.get_effective_heal_bonus_rate())
	var ref_atk := float(user.get_effective_magic_attack())
	var any_effect := false
	var logs: PackedStringArray = PackedStringArray()

	for tidx in target_indices:
		if tidx < 0 or tidx >= party.size():
			continue
		var target := party[tidx]
		var target_effects: PackedStringArray = PackedStringArray()

		# HP回復量算出（消費HP/MP/TP倍率も考慮）
		var raw_hp := (
			ref_atk * skill.attack_power_multiplier
			+ float(target.get_current_hp()) * skill.current_hp_power_rate
			+ float(target.get_max_hp()) * skill.max_hp_power_rate
			+ float(hp_cost) * skill.hp_damage_consumed_hp_multiplier
			+ float(mp_cost) * skill.hp_damage_consumed_mp_multiplier
			+ tp_cost * skill.hp_damage_consumed_tp_multiplier
			+ float(skill.base_power)
		)
		var hp_val := 0
		if raw_hp > 0.0:
			hp_val = maxi(1, int(round(raw_hp * heal_bonus)))
			if skill.hp_max_damage > 0:
				hp_val = mini(hp_val, skill.hp_max_damage)

		if not target.is_alive():
			if skill.revive_target:
				var gained := target.revive(maxi(1, hp_val))
				target_effects.push_back("蘇生(HP+%d)" % gained)
				any_effect = true
		else:
			if skill.revive_target and skill.revive_fail_if_alive:
				continue
			var can_heal_hp := (
				(skill.allow_overheal_hp and target.get_current_hp() <= target.get_max_hp())
				or (not skill.allow_overheal_hp and target.get_current_hp() < target.get_max_hp())
			)
			if hp_val > 0 and can_heal_hp:
				var healed := target.apply_heal_ex(hp_val, skill.allow_overheal_hp)
				if healed > 0:
					target_effects.push_back("HP+%d" % healed)
					any_effect = true

			var raw_mp := (
				ref_atk * skill.mp_attack_power_multiplier
				+ float(target.get_current_mp()) * skill.current_mp_power_rate
				+ float(target.get_max_mp()) * skill.max_mp_power_rate
				+ float(hp_cost) * skill.mp_damage_consumed_hp_multiplier
				+ float(mp_cost) * skill.mp_damage_consumed_mp_multiplier
				+ tp_cost * skill.mp_damage_consumed_tp_multiplier
				+ float(skill.mp_base_power)
			)
			var can_heal_mp := (
				(skill.allow_overheal_mp and target.get_current_mp() <= target.get_max_mp())
				or (not skill.allow_overheal_mp and target.get_current_mp() < target.get_max_mp())
			)
			if raw_mp > 0.0 and can_heal_mp:
				var mp_val := maxi(1, int(round(raw_mp * heal_bonus)))
				if skill.mp_max_damage > 0:
					mp_val = mini(mp_val, skill.mp_max_damage)
				var mp_delta := target.apply_mp_change_ex(mp_val, skill.allow_overheal_mp)
				if mp_delta > 0:
					target_effects.push_back("MP+%d" % mp_delta)
					any_effect = true

			var raw_tp := (
				float(target.get_current_tp()) * skill.current_tp_power_rate
				+ float(target.get_max_tp()) * skill.max_tp_power_rate
				+ float(hp_cost) * skill.tp_damage_consumed_hp_multiplier
				+ float(mp_cost) * skill.tp_damage_consumed_mp_multiplier
				+ tp_cost * skill.tp_damage_consumed_tp_multiplier
				+ skill.tp_base_power
			)
			var can_heal_tp := (
				(skill.allow_overheal_tp and target.get_current_tp() <= float(target.get_max_tp()) + 1e-6)
				or (not skill.allow_overheal_tp and target.get_current_tp() < float(target.get_max_tp()) - 1e-6)
			)
			if raw_tp > 0.0 and can_heal_tp:
				var tp_val := raw_tp * heal_bonus
				if skill.tp_max_damage > 0.0:
					tp_val = minf(tp_val, skill.tp_max_damage)
				var tp_delta := target.apply_tp_change_ex(tp_val, skill.allow_overheal_tp)
				if tp_delta > 0.0:
					target_effects.push_back("TP+%.1f" % tp_delta)
					any_effect = true

			for rem: StatusRemoveEntry in skill.status_removes:
				if rem != null and target.has_status_effect(rem.status_id):
					if target.remove_status_effect(rem.status_id):
						var st_name := rem.status_id
						if status_db != null:
							var st := status_db.get_status_effect_by_id(rem.status_id)
							if st != null:
								st_name = st.display_name
						target_effects.push_back("%s解除" % st_name)
						any_effect = true

		if not target_effects.is_empty():
			logs.push_back("%s: %s" % [target.get_display_name(), ", ".join(target_effects)])

	# マップ専用のエンカウント率操作効果（0.5=半減, -1.0=2倍）
	var enc_mod := float(skill.encounter_rate_modifier)
	var enc_steps := int(skill.encounter_rate_modifier_steps)
	if not is_zero_approx(enc_mod) and enc_steps > 0:
		apply_encounter_rate_modifier(enc_mod, enc_steps)
		any_effect = true
		logs.push_back("エンカウント率操作 %.2f（%d歩）" % [enc_mod, enc_steps])

	if not any_effect:
		return { "ok": false, "message": "回復・解除できる対象がいなかったため、コストは消費されませんでした。" }

	if hp_cost > 0:
		user.consume_hp(hp_cost)
	if mp_cost > 0:
		user.consume_mp(mp_cost)
	if tp_cost > 0.0:
		user.consume_tp(tp_cost)
	if gold_cost > 0:
		add_gold(-gold_cost)
	if not var_cost_key.is_empty() and var_cost > 0:
		set_int_var(var_cost_key, get_int_var(var_cost_key) - var_cost)
	for entry: ItemCostEntry in skill.item_costs:
		if entry != null and not entry.item_id.is_empty() and entry.count > 0:
			add_item(entry.item_id, -entry.count)

	return {
		"ok": true,
		"message": "%s は %s を唱えた！（%s）" % [user.get_display_name(), skill.display_name, " / ".join(logs)],
	}


func equip_from_inventory(member_idx: int, slot_id: String, equip_id: String) -> Dictionary:
	if member_idx < 0 or member_idx >= party.size():
		return { "ok": false, "message": "キャラクターが不正です。" }
	var count := int(inventory_equipments.get(equip_id, 0))
	if count <= 0:
		return { "ok": false, "message": "その装備を所持していません。" }
	var eq := get_equipment_data(equip_id)
	if eq == null:
		return { "ok": false, "message": "装備データが見つかりません。" }

	var member := party[member_idx]
	member.set_condition_context(condition_db, tag_condition_db, 1)
	if not member.is_equip_condition_met(eq):
		var cond_name := eq.equip_condition_id
		if condition_db != null:
			var cd := condition_db.get_condition_by_id(eq.equip_condition_id)
			if cd != null and not cd.display_name.is_empty():
				cond_name = cd.display_name
		return { "ok": false, "message": "装備条件「%s」を満たしていません。" % cond_name }
	if not member.can_equip(slot_id, eq):
		return { "ok": false, "message": "装備条件（スロット・同時装備禁止・EP上限）を満たしていません。" }

	var before_equipped: Dictionary = member.get_equipped_items().duplicate()
	if not member.equip_item(slot_id, eq):
		return { "ok": false, "message": "装備の変更に失敗しました。" }

	# バッグから新装備を1個消費
	if count <= 1:
		inventory_equipments.erase(equip_id)
	else:
		inventory_equipments[equip_id] = count - 1

	# 変更前の装備と変更後の装備を比較し、外れた装備（上書き・両手ブロック含む）をバッグへ返却
	var after_equipped: Dictionary = member.get_equipped_items()
	for prev_slot in before_equipped.keys():
		var prev_eq: EquipmentData = before_equipped[prev_slot]
		if prev_eq == null:
			continue
		var after_eq: EquipmentData = after_equipped.get(prev_slot, null)
		if after_eq == null or after_eq.equipment_id != prev_eq.equipment_id:
			var pid := prev_eq.equipment_id
			inventory_equipments[pid] = int(inventory_equipments.get(pid, 0)) + 1

	refresh_member_skills(member, false)
	return {
		"ok": true,
		"message": "%s に「%s」を装備しました。" % [member.get_display_name(), eq.display_name],
	}


func unequip_to_inventory(member_idx: int, slot_id: String) -> Dictionary:
	if member_idx < 0 or member_idx >= party.size():
		return { "ok": false, "message": "キャラクターが不正です。" }
	var member := party[member_idx]
	var before_equipped: Dictionary = member.get_equipped_items().duplicate()
	if not before_equipped.has(slot_id):
		return { "ok": false, "message": "そのスロットには何も装備されていません。" }
	var removed_eq: EquipmentData = before_equipped[slot_id]
	member.unequip_slot(slot_id)
	if removed_eq != null and not removed_eq.equipment_id.is_empty():
		var rid := removed_eq.equipment_id
		inventory_equipments[rid] = int(inventory_equipments.get(rid, 0)) + 1
	refresh_member_skills(member, false)
	return {
		"ok": true,
		"message": "%s の「%s」を外しました。" % [member.get_display_name(), removed_eq.display_name if removed_eq != null else slot_id],
	}


func apply_debug_half_damage() -> String:
	var affected := 0
	for m: BattlerState in party:
		if m == null or not m.is_alive():
			continue
		var hp_dmg := maxi(1, m.get_current_hp() / 2)
		if m.get_current_hp() > 1:
			m.apply_damage(mini(hp_dmg, m.get_current_hp() - 1))
		var mp_dmg := m.get_current_mp() / 2
		if mp_dmg > 0:
			m.consume_mp(mp_dmg)
		affected += 1
	return "テスト用: パーティ %d 名のHP・MPを半減しました（回復テストにご利用ください）。" % affected


func get_save_dir() -> String:
	return DatabaseStorage.get_user_game_dir(DatabaseStorage.get_active_game_id()) + SAVE_SUBDIR


func get_save_slot_path(slot_idx: int) -> String:
	return get_save_dir() + "slot_%d.json" % slot_idx


func get_save_meta_path() -> String:
	return get_save_dir() + SAVE_META_FILE


func _write_last_saved_slot(slot_idx: int) -> void:
	var save_dir := get_save_dir()
	var mk_err := DirAccess.make_dir_recursive_absolute(save_dir)
	if mk_err != OK and mk_err != ERR_ALREADY_EXISTS:
		return
	var wf := FileAccess.open(get_save_meta_path(), FileAccess.WRITE)
	if wf == null:
		return
	wf.store_string(JSON.stringify({ "last_saved_slot": slot_idx }, "\t"))
	wf.close()


func get_last_saved_slot() -> int:
	var meta_path := get_save_meta_path()
	if not FileAccess.file_exists(meta_path):
		return -1
	var rf := FileAccess.open(meta_path, FileAccess.READ)
	if rf == null:
		return -1
	var parsed = JSON.parse_string(rf.get_as_text())
	rf.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return -1
	var slot_idx := int((parsed as Dictionary).get("last_saved_slot", -1))
	if slot_idx < 1 or slot_idx > SAVE_SLOT_COUNT:
		return -1
	if not bool(get_slot_summary(slot_idx).get("exists", false)):
		return -1
	return slot_idx


func get_default_load_screen_slot() -> int:
	var last_slot := get_last_saved_slot()
	if last_slot >= 1:
		return last_slot
	return 1


func get_default_save_screen_slot() -> int:
	if start_origin == "load_game" and loaded_from_slot >= 1 and loaded_from_slot <= SAVE_SLOT_COUNT:
		return loaded_from_slot
	for slot_idx in range(1, SAVE_SLOT_COUNT + 1):
		if not bool(get_slot_summary(slot_idx).get("exists", false)):
			return slot_idx
	return 1


func get_slot_summary(slot_idx: int) -> Dictionary:
	var path := get_save_slot_path(slot_idx)
	if not FileAccess.file_exists(path):
		return { "exists": false, "slot": slot_idx }
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return { "exists": false, "slot": slot_idx }
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return { "exists": false, "slot": slot_idx }
	var summary: Dictionary = parsed.duplicate(true)
	summary["exists"] = true
	summary["slot"] = slot_idx
	return summary


func _serialize_actor_state(m: BattlerState) -> Dictionary:
	var src: BattlerData = m.get_source_data()
	var eq_ids := {}
	var eq_dict: Dictionary = m.get_equipped_items()
	for slot_id in eq_dict.keys():
		var eq: EquipmentData = eq_dict[slot_id]
		if eq != null:
			eq_ids[str(slot_id)] = eq.equipment_id
	return {
		"battler_id": src.battler_id if src != null else "",
		"display_name": m.get_display_name(),
		"level": m.get_level(),
		"experience": m.get_experience(),
		"current_hp": m.get_current_hp(),
		"max_hp": m.get_max_hp(),
		"current_mp": m.get_current_mp(),
		"max_mp": m.get_max_mp(),
		"current_tp": m.get_current_tp(),
		"equipped_ids": eq_ids,
		"status_effects": m.get_active_status_effects_for_save(),
		"extra_learned_skill_ids": Array(m.get_extra_learned_skill_ids()),
		"forgotten_skill_ids": Array(m.get_forgotten_skill_ids()),
		"captured_skill_id": m.get_captured_skill_id(),
		"captured_enemy_name": m.get_captured_enemy_name(),
		"battle_cooldowns": m.get_battle_cooldowns_for_save(),
		"permanent_stat_bonuses": m.get_permanent_stat_bonuses_for_save(),
	}


func _deserialize_actor_state(p_dict: Dictionary) -> BattlerState:
	if battler_db == null or typeof(p_dict) != TYPE_DICTIONARY:
		return null
	var bid := str(p_dict.get("battler_id", ""))
	var b_data: BattlerData = battler_db.get_battler_by_id(bid)
	if b_data == null:
		return null
	var st := BattlerState.new()
	st.initialize_from_data(b_data, _next_actor_instance_id, BattleManager.BATTLE_TEAM_PLAYER)
	_next_actor_instance_id += 1
	_sync_member_contexts(st)
	st.clear_equipped_items()
	var extra_learned := PackedStringArray()
	for sid in p_dict.get("extra_learned_skill_ids", []):
		var s := str(sid).strip_edges()
		if not s.is_empty() and not extra_learned.has(s):
			extra_learned.push_back(s)
	st.set_extra_learned_skill_ids(extra_learned)
	var forgotten_sids := PackedStringArray()
	for sid in p_dict.get("forgotten_skill_ids", []):
		var s := str(sid).strip_edges()
		if not s.is_empty() and not forgotten_sids.has(s):
			forgotten_sids.push_back(s)
	st.set_forgotten_skill_ids(forgotten_sids)
	st.set_captured_skill(
		str(p_dict.get("captured_skill_id", "")),
		str(p_dict.get("captured_enemy_name", ""))
	)
	# 先にレベル・HP/MP/TPを復元してから装備装着（レベル条件付き装備を正しく再装着するため）
	st.restore_runtime_state(
		int(p_dict.get("level", st.get_level())),
		int(p_dict.get("experience", 0)),
		int(p_dict.get("current_hp", st.get_max_hp())),
		int(p_dict.get("current_mp", st.get_max_mp())),
		float(p_dict.get("current_tp", 0.0))
	)
	refresh_member_skills(st, false)
	var eq_ids = p_dict.get("equipped_ids", {})
	if typeof(eq_ids) == TYPE_DICTIONARY and equipment_db != null:
		for slot_id in eq_ids.keys():
			var eq: EquipmentData = equipment_db.get_equipment_by_id(str(eq_ids[slot_id]))
			if eq != null:
				st.equip_item(str(slot_id), eq)
	# 付与中状態異常の復元
	var saved_statuses = p_dict.get("status_effects", [])
	if typeof(saved_statuses) == TYPE_ARRAY and status_db != null:
		for entry in saved_statuses:
			if typeof(entry) != TYPE_DICTIONARY:
				continue
			var sid := str(entry.get("status_id", ""))
			var st_data: StatusEffectData = status_db.get_status_effect_by_id(sid)
			if st_data != null:
				var rem_turns := int(entry.get("remaining_turns", -1 if st_data.is_permanent else maxi(1, int(st_data.min_duration))))
				var saved_snaps = entry.get("snapshots", null)
				if typeof(saved_snaps) == TYPE_ARRAY and not (saved_snaps as Array).is_empty():
					st.add_or_refresh_status_effect_snapshots_array(st_data, rem_turns, false, saved_snaps as Array)
				else:
					var snap_stat := int(entry.get("snapshot_target_stat", 0))
					var snap_val := float(entry.get("snapshot_value", 0.0))
					st.add_or_refresh_status_effect_ex(st_data, rem_turns, false, snap_stat, snap_val)
	# 恒久能力値ボーナスの復元（既存セーブ未記載時は空）
	var saved_perm_stats = p_dict.get("permanent_stat_bonuses", {})
	if typeof(saved_perm_stats) == TYPE_DICTIONARY:
		st.restore_permanent_stat_bonuses(saved_perm_stats)
	# 戦闘をまたぐ残り戦闘回数クールタイムの復元（既存セーブ未記載時は空）
	var saved_bcd = p_dict.get("battle_cooldowns", {})
	if typeof(saved_bcd) == TYPE_DICTIONARY:
		st.restore_battle_cooldowns(saved_bcd)
	# 装備・状態異常補正適用後に現在値を再同期
	st.restore_runtime_state(
		int(p_dict.get("level", st.get_level())),
		int(p_dict.get("experience", 0)),
		int(p_dict.get("current_hp", st.get_max_hp())),
		int(p_dict.get("current_mp", st.get_max_mp())),
		float(p_dict.get("current_tp", 0.0))
	)
	refresh_member_skills(st, false)
	return st


func save_to_slot(slot_idx: int, map_context: Dictionary) -> Dictionary:
	var save_dir := get_save_dir()
	var mk_err := DirAccess.make_dir_recursive_absolute(save_dir)
	if mk_err != OK and mk_err != ERR_ALREADY_EXISTS:
		return { "ok": false, "message": "セーブフォルダの作成に失敗しました。" }

	var party_arr: Array = []
	for m: BattlerState in party:
		if m != null:
			party_arr.append(_serialize_actor_state(m))

	var reserve_dict: Dictionary = {}
	for aid in reserve_actors.keys():
		var rm = reserve_actors[aid]
		if rm is BattlerState:
			reserve_dict[str(aid)] = _serialize_actor_state(rm as BattlerState)

	var save_bgm_id := str(map_context.get("playing_bgm_id", "")) if map_context.has("playing_bgm_id") else AudioManager.get_current_bgm_id()
	var save_bgs_id := str(map_context.get("playing_bgs_id", "")) if map_context.has("playing_bgs_id") else AudioManager.get_current_bgs_id()
	var payload := {
		"version": 3,
		"saved_at": Time.get_datetime_string_from_system(false, true),
		"game_id": DatabaseStorage.get_active_game_id(),
		"game_name": DatabaseStorage.get_active_game_name(),
		"map_id": str(map_context.get("map_id", current_map_id)),
		"map_name": str(map_context.get("map_name", "プロトタイプマップ")),
		"player_pos": [
			int(map_context.get("player_x", 0)),
			int(map_context.get("player_y", 0)),
		],
		"player_dir": int(map_context.get("player_dir", MapEventData.Direction.DOWN)),
		"player_charachip": str(map_context.get("player_charachip", "")),
		"gold": gold,
		"play_time_seconds": int(play_time_seconds),
		"has_run_game_start_event": has_run_game_start_event,
		"encounter_step_counter": encounter_step_counter,
		"encounter_rate_modifier_value": encounter_rate_modifier_value,
		"encounter_rate_modifier_steps_remaining": encounter_rate_modifier_steps_remaining,
		"save_disabled": save_disabled,
		"menu_disabled": menu_disabled,
		"encounter_disabled": encounter_disabled,
		"current_battle_bgm_id": current_battle_bgm_id,
		"current_victory_me_id": current_victory_me_id,
		"current_victory_bgm_id": current_victory_bgm_id,
		"playing_bgm_id": save_bgm_id,
		"playing_bgs_id": save_bgs_id,
		"party": party_arr,
		"reserve_actors": reserve_dict,
		"inventory_items": inventory_items.duplicate(true),
		"inventory_equipments": inventory_equipments.duplicate(true),
		"flags": flags.duplicate(true),
		"int_vars": int_vars.duplicate(true),
		"float_vars": float_vars.duplicate(true),
		"string_vars": string_vars.duplicate(true),
		"self_flags": self_flags.duplicate(true),
		"self_int_vars": self_int_vars.duplicate(true),
	}

	var path := get_save_slot_path(slot_idx)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return { "ok": false, "message": "セーブファイルを開けませんでした: %s" % path }
	f.store_string(JSON.stringify(payload, "\t"))
	f.close()
	_write_last_saved_slot(slot_idx)
	return {
		"ok": true,
		"message": "スロット %d にセーブしました（%s）。" % [slot_idx, payload["saved_at"]],
		"path": path,
	}


func load_from_slot(slot_idx: int) -> Dictionary:
	var summary := get_slot_summary(slot_idx)
	if not summary.get("exists", false):
		return { "ok": false, "message": "スロット %d にはセーブデータがありません。" % slot_idx }

	gold = int(summary.get("gold", 500))
	play_time_seconds = float(summary.get("play_time_seconds", 0.0))
	has_run_game_start_event = bool(summary.get("has_run_game_start_event", true))
	current_map_id = str(summary.get("map_id", DatabaseStorage.get_default_start_map_id()))
	encounter_step_counter = maxi(0, int(summary.get("encounter_step_counter", 0)))
	encounter_rate_modifier_value = float(summary.get("encounter_rate_modifier_value", 0.0))
	encounter_rate_modifier_steps_remaining = maxi(0, int(summary.get("encounter_rate_modifier_steps_remaining", 0)))
	save_disabled = bool(summary.get("save_disabled", false))
	menu_disabled = bool(summary.get("menu_disabled", false))
	encounter_disabled = bool(summary.get("encounter_disabled", false))
	current_battle_bgm_id = str(summary.get("current_battle_bgm_id", system_db.battle_bgm_id if system_db != null else "")) if summary.has("current_battle_bgm_id") else (system_db.battle_bgm_id if system_db != null else "")
	current_victory_me_id = str(summary.get("current_victory_me_id", system_db.victory_me_id if system_db != null else "")) if summary.has("current_victory_me_id") else (system_db.victory_me_id if system_db != null else "")
	current_victory_bgm_id = str(summary.get("current_victory_bgm_id", system_db.victory_bgm_id if system_db != null else "")) if summary.has("current_victory_bgm_id") else (system_db.victory_bgm_id if system_db != null else "")

	var saved_items = summary.get("inventory_items", {})
	inventory_items.clear()
	if typeof(saved_items) == TYPE_DICTIONARY:
		for k in saved_items.keys():
			var iid := str(k)
			var cnt := mini(int(saved_items[k]), get_max_item_count(iid))
			if cnt > 0:
				inventory_items[iid] = cnt

	var saved_equips = summary.get("inventory_equipments", {})
	inventory_equipments.clear()
	if typeof(saved_equips) == TYPE_DICTIONARY:
		for k in saved_equips.keys():
			var eid := str(k)
			var cnt := mini(int(saved_equips[k]), get_max_equipment_count(eid))
			if cnt > 0:
				inventory_equipments[eid] = cnt

	# フラグ・通常変数・小数点変数・文字列変数の復元
	flags.clear()
	var saved_flags = summary.get("flags", {})
	if typeof(saved_flags) == TYPE_DICTIONARY:
		for k in saved_flags.keys():
			flags[str(k)] = bool(saved_flags[k])

	int_vars.clear()
	var saved_ints = summary.get("int_vars", {})
	if typeof(saved_ints) == TYPE_DICTIONARY:
		for k in saved_ints.keys():
			int_vars[str(k)] = clamp_int_var(int(saved_ints[k]))

	float_vars.clear()
	var saved_floats = summary.get("float_vars", {})
	if typeof(saved_floats) == TYPE_DICTIONARY:
		for k in saved_floats.keys():
			float_vars[str(k)] = clamp_float_var(float(saved_floats[k]))

	string_vars.clear()
	var saved_strings = summary.get("string_vars", {})
	if typeof(saved_strings) == TYPE_DICTIONARY:
		for k in saved_strings.keys():
			string_vars[str(k)] = str(saved_strings[k])

	# セルフフラグ・セルフ通常変数の復元
	self_flags.clear()
	var saved_self_flags = summary.get("self_flags", {})
	if typeof(saved_self_flags) == TYPE_DICTIONARY:
		for scope_k in saved_self_flags.keys():
			var slots_dict = saved_self_flags[scope_k]
			if typeof(slots_dict) == TYPE_DICTIONARY:
				var restored_slots: Dictionary = {}
				for slot_k in slots_dict.keys():
					var slot_i := int(slot_k)
					if slot_i >= SELF_SLOT_MIN and slot_i <= SELF_SLOT_MAX:
						restored_slots[str(slot_i)] = bool(slots_dict[slot_k])
				if not restored_slots.is_empty():
					self_flags[str(scope_k)] = restored_slots

	self_int_vars.clear()
	var saved_self_ints = summary.get("self_int_vars", {})
	if typeof(saved_self_ints) == TYPE_DICTIONARY:
		for scope_k in saved_self_ints.keys():
			var slots_dict = saved_self_ints[scope_k]
			if typeof(slots_dict) == TYPE_DICTIONARY:
				var restored_slots: Dictionary = {}
				for slot_k in slots_dict.keys():
					var slot_i := int(slot_k)
					if slot_i >= SELF_SLOT_MIN and slot_i <= SELF_SLOT_MAX:
						restored_slots[str(slot_i)] = clamp_int_var(int(slots_dict[slot_k]))
				if not restored_slots.is_empty():
					self_int_vars[str(scope_k)] = restored_slots

	# パーティおよび控えアクターの復元（0人パーティも正しく復元する）
	_next_actor_instance_id = 1
	if battler_db != null and summary.has("party"):
		var saved_party: Array = summary.get("party", [])
		var restored_party: Array[BattlerState] = []
		for p_dict in saved_party:
			var st := _deserialize_actor_state(p_dict)
			if st != null:
				restored_party.append(st)
		party = restored_party

	reserve_actors.clear()
	var saved_reserve = summary.get("reserve_actors", {})
	if battler_db != null and typeof(saved_reserve) == TYPE_DICTIONARY:
		for aid in saved_reserve.keys():
			var st := _deserialize_actor_state(saved_reserve[aid])
			if st != null:
				reserve_actors[str(aid)] = st

	_sync_all_flag_contexts()
	start_origin = "load_game"
	loaded_from_slot = slot_idx

	var pos_arr: Array = summary.get("player_pos", [0, 0])
	var map_ctx := {
		"map_id": current_map_id,
		"map_name": str(summary.get("map_name", "")),
		"player_x": int(pos_arr[0]) if pos_arr.size() >= 1 else 0,
		"player_y": int(pos_arr[1]) if pos_arr.size() >= 2 else 0,
		"player_dir": int(summary.get("player_dir", MapEventData.Direction.DOWN)),
		"player_charachip": str(summary.get("player_charachip", "")),
		"playing_bgm_id": str(summary.get("playing_bgm_id", "")),
		"playing_bgs_id": str(summary.get("playing_bgs_id", "")),
	}
	return {
		"ok": true,
		"message": "スロット %d のセーブデータを読み込みました。" % slot_idx,
		"map_context": map_ctx,
	}


func build_suggested_save_backup_filename(slot_idx: int) -> String:
	var gid := DatabaseStorage.get_active_game_id()
	var dt := Time.get_datetime_dict_from_system()
	return "%s_slot%d_%04d%02d%02d_%02d%02d%02d.json" % [
		gid if not gid.is_empty() else "save",
		slot_idx,
		int(dt["year"]),
		int(dt["month"]),
		int(dt["day"]),
		int(dt["hour"]),
		int(dt["minute"]),
		int(dt["second"]),
	]


func validate_external_save_file(src_path: String) -> Dictionary:
	var norm_path := src_path.strip_edges()
	if norm_path.is_empty() or not FileAccess.file_exists(norm_path):
		return { "ok": false, "message": "指定されたファイルが見つかりません。" }
	var f := FileAccess.open(norm_path, FileAccess.READ)
	if f == null:
		return { "ok": false, "message": "セーブファイルを開けませんでした: %s" % norm_path }
	var raw_text := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(raw_text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return { "ok": false, "message": "有効な JSON 形式のセーブデータではありません。" }
	var dict := parsed as Dictionary
	if not dict.has("party") or (not dict.has("version") and not dict.has("map_id")):
		return { "ok": false, "message": "セーブデータの必須項目が不足しています。" }
	return {
		"ok": true,
		"summary": dict,
		"raw_text": raw_text,
	}


func export_save_slot_to_file(slot_idx: int, dest_path: String) -> Dictionary:
	if slot_idx < 1 or slot_idx > SAVE_SLOT_COUNT:
		return { "ok": false, "message": "不正なセーブスロット番号です: %d" % slot_idx }
	var src_path := get_save_slot_path(slot_idx)
	if not FileAccess.file_exists(src_path):
		return { "ok": false, "message": "スロット %d にはセーブデータがありません。" % slot_idx }
	var norm_dest := dest_path.strip_edges()
	if norm_dest.is_empty():
		return { "ok": false, "message": "書き出し先のファイルパスが指定されていません。" }

	var rf := FileAccess.open(src_path, FileAccess.READ)
	if rf == null:
		return { "ok": false, "message": "元のセーブファイルを読み込めませんでした。" }
	var raw_text := rf.get_as_text()
	rf.close()

	var parent_dir := norm_dest.get_base_dir()
	if not parent_dir.is_empty():
		DirAccess.make_dir_recursive_absolute(parent_dir)

	var wf := FileAccess.open(norm_dest, FileAccess.WRITE)
	if wf == null:
		return { "ok": false, "message": "バックアップファイルに書き込めませんでした: %s" % norm_dest }
	wf.store_string(raw_text)
	wf.close()
	return {
		"ok": true,
		"message": "スロット %d のセーブデータをバックアップしました:\n%s" % [slot_idx, norm_dest],
		"path": norm_dest,
	}


func import_save_slot_from_file(slot_idx: int, src_path: String) -> Dictionary:
	if slot_idx < 1 or slot_idx > SAVE_SLOT_COUNT:
		return { "ok": false, "message": "不正なセーブスロット番号です: %d" % slot_idx }
	var check := validate_external_save_file(src_path)
	if not bool(check.get("ok", false)):
		return check

	var save_dir := get_save_dir()
	var mk_err := DirAccess.make_dir_recursive_absolute(save_dir)
	if mk_err != OK and mk_err != ERR_ALREADY_EXISTS:
		return { "ok": false, "message": "セーブフォルダの作成に失敗しました。" }

	var dest_path := get_save_slot_path(slot_idx)
	var wf := FileAccess.open(dest_path, FileAccess.WRITE)
	if wf == null:
		return { "ok": false, "message": "スロット %d のセーブファイルに書き込めませんでした。" % slot_idx }
	var summary := check.get("summary", {}) as Dictionary
	wf.store_string(JSON.stringify(summary, "\t"))
	wf.close()
	return {
		"ok": true,
		"message": "外部セーブファイルをスロット %d に読み込みました。" % slot_idx,
		"path": dest_path,
	}


func delete_save_slot(slot_idx: int) -> Dictionary:
	if slot_idx < 1 or slot_idx > SAVE_SLOT_COUNT:
		return { "ok": false, "message": "不正なセーブスロット番号です: %d" % slot_idx }
	var path := get_save_slot_path(slot_idx)
	if not FileAccess.file_exists(path):
		return { "ok": false, "message": "スロット %d にはセーブデータがありません。" % slot_idx }
	var err := DirAccess.remove_absolute(path)
	if err != OK:
		return { "ok": false, "message": "スロット %d のセーブファイル削除に失敗しました (err=%d)。" % [slot_idx, err] }
	var meta_path := get_save_meta_path()
	if FileAccess.file_exists(meta_path):
		var rf := FileAccess.open(meta_path, FileAccess.READ)
		if rf != null:
			var parsed = JSON.parse_string(rf.get_as_text())
			rf.close()
			if typeof(parsed) == TYPE_DICTIONARY and int((parsed as Dictionary).get("last_saved_slot", -1)) == slot_idx:
				DirAccess.remove_absolute(meta_path)
	return {
		"ok": true,
		"message": "スロット %d のセーブデータを削除しました。" % slot_idx,
	}


static func format_play_time(seconds: float) -> String:
	var total := maxi(0, int(seconds))
	var h := total / 3600
	var m := (total % 3600) / 60
	var s := total % 60
	return "%02d:%02d:%02d" % [h, m, s]


# ============================================================================
# フラグ・通常変数・小数点変数・文字列変数 操作 API
# ============================================================================

static func normalize_var_key(raw_key: String) -> String:
	var k := raw_key.strip_edges()
	return k if not k.is_empty() else "1"


static func clamp_int_var(value: int) -> int:
	if value < INT_VAR_MIN:
		return INT_VAR_MIN
	if value > INT_VAR_MAX:
		return INT_VAR_MAX
	return value


static func clamp_float_var(value: float) -> float:
	if is_nan(value):
		return 0.0
	if is_inf(value):
		return FLOAT_VAR_MAX if value > 0.0 else FLOAT_VAR_MIN
	return clampf(value, FLOAT_VAR_MIN, FLOAT_VAR_MAX)


func get_flag(flag_key: String) -> bool:
	var k := normalize_var_key(flag_key)
	return bool(flags.get(k, false))


func set_flag(flag_key: String, value: bool) -> void:
	var k := normalize_var_key(flag_key)
	flags[k] = value
	_sync_all_flag_contexts()


func toggle_flag(flag_key: String) -> bool:
	var next := not get_flag(flag_key)
	set_flag(flag_key, next)
	return next


func get_int_var_display_name(var_key: String) -> String:
	var k := var_key.strip_edges()
	if k.is_empty():
		return ""
	if int_var_name_db != null:
		var dname := str(int_var_name_db.get_display_name_by_id(k))
		if not dname.is_empty():
			return dname
	return k


func get_int_var(var_key: String) -> int:
	var k := normalize_var_key(var_key)
	return clamp_int_var(int(int_vars.get(k, 0)))


func set_int_var(var_key: String, value: int) -> int:
	var k := normalize_var_key(var_key)
	var clamped := clamp_int_var(value)
	int_vars[k] = clamped
	return clamped


func operate_int_var(var_key: String, op: String, operand: int) -> int:
	var cur := get_int_var(var_key)
	var rhs := clamp_int_var(operand)
	var result: int = cur
	match op:
		"set":
			result = rhs
		"add":
			result = clamp_int_var(cur + rhs)
		"sub":
			result = clamp_int_var(cur - rhs)
		"mul":
			# 64bitオーバーフローを防止しつつ ±999,999,999,999 に丸める
			var prod_f: float = float(cur) * float(rhs)
			if prod_f >= float(INT_VAR_MAX):
				result = INT_VAR_MAX
			elif prod_f <= float(INT_VAR_MIN):
				result = INT_VAR_MIN
			else:
				result = clamp_int_var(cur * rhs)
		"div":
			if rhs != 0:
				result = clamp_int_var(int(cur / rhs))
		"mod":
			if rhs != 0:
				result = clamp_int_var(cur % rhs)
	return set_int_var(var_key, result)


func get_float_var(var_key: String) -> float:
	var k := normalize_var_key(var_key)
	return clamp_float_var(float(float_vars.get(k, 0.0)))


func set_float_var(var_key: String, value: float) -> float:
	var k := normalize_var_key(var_key)
	var clamped := clamp_float_var(value)
	float_vars[k] = clamped
	return clamped


func operate_float_var(var_key: String, op: String, operand: float) -> float:
	var cur := get_float_var(var_key)
	var rhs := clamp_float_var(operand)
	var result: float = cur
	match op:
		"set":
			result = rhs
		"add":
			result = cur + rhs
		"sub":
			result = cur - rhs
		"mul":
			result = cur * rhs
		"div":
			if not is_zero_approx(rhs):
				result = cur / rhs
	return set_float_var(var_key, result)


func get_string_var(var_key: String) -> String:
	var k := normalize_var_key(var_key)
	return str(string_vars.get(k, ""))


func set_string_var(var_key: String, value: String) -> String:
	var k := normalize_var_key(var_key)
	string_vars[k] = value
	return value


func operate_string_var(var_key: String, op: String, operand: String) -> String:
	var cur := get_string_var(var_key)
	match op:
		"set":
			return set_string_var(var_key, operand)
		"append":
			return set_string_var(var_key, cur + operand)
		"clear":
			return set_string_var(var_key, "")
	return cur


## 各マップイベント固有のスコープキーを生成する（event_id が空＝ゲーム開始時イベント等は空文字列を返す）
static func build_event_scope_key(map_id: String, event_id: String) -> String:
	var eid := event_id.strip_edges()
	if eid.is_empty():
		return ""
	var mid := map_id.strip_edges()
	return "%s::%s" % [mid if not mid.is_empty() else "default_map", eid]


static func normalize_self_slot(slot: int) -> int:
	if slot < SELF_SLOT_MIN or slot > SELF_SLOT_MAX:
		return -1
	return slot


func get_self_flag(event_scope_key: String, slot: int) -> bool:
	var sk := event_scope_key.strip_edges()
	var ns := normalize_self_slot(slot)
	if sk.is_empty() or ns < 0:
		return false
	if not self_flags.has(sk):
		return false
	var bucket: Dictionary = self_flags[sk]
	return bool(bucket.get(str(ns), false))


func set_self_flag(event_scope_key: String, slot: int, value: bool) -> void:
	var sk := event_scope_key.strip_edges()
	var ns := normalize_self_slot(slot)
	if sk.is_empty() or ns < 0:
		return
	if not self_flags.has(sk):
		self_flags[sk] = {}
	self_flags[sk][str(ns)] = value


func toggle_self_flag(event_scope_key: String, slot: int) -> bool:
	var sk := event_scope_key.strip_edges()
	var ns := normalize_self_slot(slot)
	if sk.is_empty() or ns < 0:
		return false
	var next := not get_self_flag(sk, ns)
	set_self_flag(sk, ns, next)
	return next


func get_self_int_var(event_scope_key: String, slot: int) -> int:
	var sk := event_scope_key.strip_edges()
	var ns := normalize_self_slot(slot)
	if sk.is_empty() or ns < 0:
		return 0
	if not self_int_vars.has(sk):
		return 0
	var bucket: Dictionary = self_int_vars[sk]
	return clamp_int_var(int(bucket.get(str(ns), 0)))


func set_self_int_var(event_scope_key: String, slot: int, value: int) -> int:
	var sk := event_scope_key.strip_edges()
	var ns := normalize_self_slot(slot)
	if sk.is_empty() or ns < 0:
		return 0
	if not self_int_vars.has(sk):
		self_int_vars[sk] = {}
	var clamped := clamp_int_var(value)
	self_int_vars[sk][str(ns)] = clamped
	return clamped


func operate_self_int_var(event_scope_key: String, slot: int, op: String, operand: int) -> int:
	var sk := event_scope_key.strip_edges()
	var ns := normalize_self_slot(slot)
	if sk.is_empty() or ns < 0:
		return 0
	var cur := get_self_int_var(sk, ns)
	var rhs := clamp_int_var(operand)
	var result: int = cur
	match op:
		"set":
			result = rhs
		"add":
			result = clamp_int_var(cur + rhs)
		"sub":
			result = clamp_int_var(cur - rhs)
		"mul":
			var prod_f: float = float(cur) * float(rhs)
			if prod_f >= float(INT_VAR_MAX):
				result = INT_VAR_MAX
			elif prod_f <= float(INT_VAR_MIN):
				result = INT_VAR_MIN
			else:
				result = clamp_int_var(cur * rhs)
		"div":
			if rhs != 0:
				result = clamp_int_var(int(cur / rhs))
		"mod":
			if rhs != 0:
				result = clamp_int_var(cur % rhs)
	return set_self_int_var(sk, ns, result)


## 文章中の変数プレースホルダを展開する（\V[id], \F[id], \S[id], \B[id], \SV[1..5], \SB[1..5], \G）。
func expand_text_placeholders(raw: String, event_scope_key: String = "") -> String:
	var text := raw.replace("\\G", "%d" % gold)
	var re := RegEx.new()
	if re.compile("\\\\(SV|SB|[VFSB])\\[([^\\]]+)\\]") == OK:
		var matches := re.search_all(text)
		for i in range(matches.size() - 1, -1, -1):
			var m: RegExMatch = matches[i]
			var kind := m.get_string(1)
			var key := m.get_string(2)
			var repl := ""
			match kind:
				"V":
					repl = str(get_int_var(key))
				"F":
					repl = "%.4f" % get_float_var(key)
					repl = repl.rstrip("0").rstrip(".")
				"S":
					repl = get_string_var(key)
				"B":
					repl = "ON" if get_flag(key) else "OFF"
				"SV":
					repl = str(get_self_int_var(event_scope_key, int(key)))
				"SB":
					repl = "ON" if get_self_flag(event_scope_key, int(key)) else "OFF"
			text = text.substr(0, m.get_start()) + repl + text.substr(m.get_end())
	return text


# ============================================================================
# 所持品・所持金・主人公能力値参照・ショップ売買 API
# ============================================================================

func get_default_max_possession_count() -> int:
	if system_db != null:
		return clampi(int(system_db.max_possession_count), 1, 999999)
	return 99


func get_max_item_count(item_id: String) -> int:
	var item := get_item_data(item_id)
	if item != null and item.max_possession_count > 0:
		return int(item.max_possession_count)
	return get_default_max_possession_count()


func get_max_equipment_count(equip_id: String) -> int:
	var eq := get_equipment_data(equip_id)
	if eq != null and eq.max_possession_count > 0:
		return int(eq.max_possession_count)
	return get_default_max_possession_count()


func get_item_count(item_id: String) -> int:
	return maxi(0, int(inventory_items.get(item_id, 0)))


func add_item(item_id: String, delta: int) -> void:
	if item_id.is_empty():
		return
	var next := mini(get_item_count(item_id) + delta, get_max_item_count(item_id))
	if next <= 0:
		inventory_items.erase(item_id)
	else:
		inventory_items[item_id] = next


func get_equipment_count(equip_id: String) -> int:
	return maxi(0, int(inventory_equipments.get(equip_id, 0)))


func add_equipment(equip_id: String, delta: int) -> void:
	if equip_id.is_empty():
		return
	var next := mini(get_equipment_count(equip_id) + delta, get_max_equipment_count(equip_id))
	if next <= 0:
		inventory_equipments.erase(equip_id)
	else:
		inventory_equipments[equip_id] = next


func add_gold(delta: int) -> int:
	gold = clampi(gold + delta, 0, GOLD_MAX)
	return gold


func find_party_member(actor_id: String = "") -> BattlerState:
	if party.is_empty():
		return null
	var trimmed := actor_id.strip_edges()
	if trimmed.is_empty():
		return party[0]
	if trimmed.begins_with("#"):
		var idx := int(trimmed.substr(1))
		if idx >= 0 and idx < party.size():
			return party[idx]
	for m: BattlerState in party:
		if m == null:
			continue
		var src: BattlerData = m.get_source_data()
		if src != null and src.battler_id == trimmed:
			return m
		if m.get_display_name() == trimmed:
			return m
	return null


func get_member_stat_value(member: BattlerState, stat_key: String) -> float:
	if member == null:
		return 0.0
	member.set_condition_context(condition_db, tag_condition_db, 1)
	match stat_key:
		"level":
			return float(member.get_level())
		"experience":
			return float(member.get_experience())
		"current_hp":
			return float(member.get_current_hp())
		"current_mp":
			return float(member.get_current_mp())
		"current_tp":
			return float(member.get_current_tp())
		"max_hp":
			return float(member.get_max_hp())
		"max_mp":
			return float(member.get_max_mp())
		"max_tp":
			return float(member.get_max_tp())
		"attack":
			return float(member.get_effective_attack())
		"defense":
			return float(member.get_effective_defense())
		"magic_attack":
			return float(member.get_effective_magic_attack())
		"magic_defense":
			return float(member.get_effective_magic_defense())
		"agility":
			return float(member.get_effective_agility())
		"custom_1":
			return float(member.get_effective_custom_stat_1())
		"custom_2":
			return float(member.get_effective_custom_stat_2())
		"custom_3":
			return float(member.get_effective_custom_stat_3())
		"custom_4":
			return float(member.get_effective_custom_stat_4())
		"custom_5":
			return float(member.get_effective_custom_stat_5())
	return 0.0


func get_default_item_price(item_id: String) -> int:
	var item := get_item_data(item_id)
	if item == null:
		return 0
	return maxi(0, int(item.price))


func get_default_equipment_price(equip_id: String) -> int:
	var eq := get_equipment_data(equip_id)
	if eq == null:
		return 0
	return maxi(0, int(eq.price))


func get_effective_item_sell_price(item_id: String) -> int:
	var item := get_item_data(item_id)
	if item == null:
		return 0
	if int(item.sell_price) >= 0:
		return int(item.sell_price)
	return get_sell_price(maxi(0, int(item.price)))


func get_effective_equipment_sell_price(equip_id: String) -> int:
	var eq := get_equipment_data(equip_id)
	if eq == null:
		return 0
	if int(eq.sell_price) >= 0:
		return int(eq.sell_price)
	return get_sell_price(maxi(0, int(eq.price)))


static func get_sell_price(base_price: int) -> int:
	if base_price <= 0:
		return 0
	return maxi(1, int(base_price / 2))


func buy_goods(kind: String, goods_id: String, unit_price: int, quantity: int) -> Dictionary:
	if quantity <= 0:
		return { "ok": false, "message": "購入個数は1以上を指定してください。" }
	var price := maxi(0, unit_price)
	var total := price * quantity
	if gold < total:
		return { "ok": false, "message": "所持金が不足しています（必要: %d G / 所持: %d G）。" % [total, gold] }

	var dname := goods_id
	if kind == "equipment":
		var eq := get_equipment_data(goods_id)
		if eq == null:
			return { "ok": false, "message": "対象装備がデータベースに見つかりません。" }
		dname = eq.display_name
		var max_cnt := get_max_equipment_count(goods_id)
		var owned := get_equipment_count(goods_id)
		if owned + quantity > max_cnt:
			return { "ok": false, "message": "「%s」は最大所持数（%d）を超えて購入できません。" % [dname, max_cnt] }
		add_equipment(goods_id, quantity)
	else:
		var item := get_item_data(goods_id)
		if item == null:
			return { "ok": false, "message": "対象アイテムがデータベースに見つかりません。" }
		dname = item.display_name
		var max_cnt := get_max_item_count(goods_id)
		var owned := get_item_count(goods_id)
		if owned + quantity > max_cnt:
			return { "ok": false, "message": "「%s」は最大所持数（%d）を超えて購入できません。" % [dname, max_cnt] }
		add_item(goods_id, quantity)

	gold = maxi(0, gold - total)
	return {
		"ok": true,
		"message": "「%s」を %d 個購入しました（-%d G / 残高 %d G）。" % [dname, quantity, total, gold],
	}


func sell_goods(kind: String, goods_id: String, unit_price: int, quantity: int) -> Dictionary:
	if quantity <= 0:
		return { "ok": false, "message": "売却個数は1以上を指定してください。" }
	var owned := get_equipment_count(goods_id) if kind == "equipment" else get_item_count(goods_id)
	if owned < quantity:
		return { "ok": false, "message": "所持数が不足しています（所持: %d）。" % owned }

	var dname := goods_id
	if kind == "equipment":
		var eq := get_equipment_data(goods_id)
		if eq != null:
			dname = eq.display_name
		add_equipment(goods_id, -quantity)
	else:
		var item := get_item_data(goods_id)
		if item != null:
			dname = item.display_name
		add_item(goods_id, -quantity)

	var total := maxi(0, unit_price) * quantity
	add_gold(total)
	return {
		"ok": true,
		"message": "「%s」を %d 個売却しました（+%d G / 残高 %d G）。" % [dname, quantity, total, gold],
	}
