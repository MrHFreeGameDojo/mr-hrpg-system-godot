extends Node
class_name BattleSceneController

## C++ (GDExtension) の BattleManager と Godot 側の UI・演出を仲介するコントローラ基盤。
## 戦闘ロジックは C++ 側へ委譲し、このスクリプトは入力受付・UI更新・演出完了通知に専念する。

## UI 側（コマンドウィンドウ等）へプレイヤー入力開始を通知するシグナル
signal player_command_opened(actor_id: int, actor_state: BattlerState)
## バトラー状態・タイムラインの再描画を促すシグナル
signal battle_ui_refresh_requested()
## ATB ゲージ更新を UI へ中継するシグナル
signal atb_bars_updated(battler_ids: PackedInt32Array, gauges: PackedFloat64Array)
## 戦闘ログ表示用シグナル
signal battle_log_emitted(message: String)
## 戦闘終了通知（勝敗 UI 表示用）
signal battle_finished(result_state: int)
## 戦闘勝利時の獲得ゴールド通知（マップセッション反映用）
signal reward_gold_earned(total_gold: int)
## 戦闘勝利時の獲得アイテム・装備通知（ドロップ／盗む／アイテム変化の確定分・マップセッション反映用）
signal reward_loot_earned(loot_items: Dictionary, loot_equipments: Dictionary)
signal reward_exp_earned(total_exp: int)
## 戦闘中のスキル消費による所持金・アイテム変動通知（マップセッション反映用）
signal party_resources_changed(gold_delta: int, consumed_items: Dictionary)
signal party_transform_resources_changed(consumed_equipments: Dictionary, gained_items: Dictionary, gained_equipments: Dictionary)
## 戦闘中のスキル消費による通常変数変動通知（マップセッション反映用）
signal runtime_int_vars_changed(var_key: String, delta: int)
## 行動実行時の Effekseer アニメーション再生要求シグナル
signal action_animation_requested(result: Dictionary)
## アニメーションセットのウェイト経過後、ダメージポップアップ等の後続処理を開始するシグナル
signal action_popup_ready(result: Dictionary)
## 「みやぶる」発動時に解析結果を UI モーダルへ渡すシグナル
signal scan_results_ready(scan_entries: Array)
## 先制攻撃・不意打ちの判定結果を UI へ通知するシグナル
signal battle_initiative_announced(initiative: int, escape_locked: bool)
## コモンイベント連携用の戦闘ライフサイクル中継シグナル
signal battle_started_notified(mode: int)
signal turn_started_notified(turn_number: int)
signal turn_ended_notified(turn_number: int)
signal action_starting_notified(action_info: Dictionary)
signal action_executed_notified(result: Dictionary)
signal battler_knocked_out_notified(battler_id: int, state: BattlerState)
## 敵グループ連戦・カットイン演出中継シグナル
signal chain_battle_requested(chain_info: Dictionary)
signal chain_battle_ended_notified(chain_end_common_event_id: String)
signal cutin_requested(actor_state: BattlerState, action_name: String, cutin_texture: Texture2D)
signal cutin_finished()
## 戦闘終了後のレベルアップ通知シグナル（UI側の勝利ME/レベルアップME連携用）
signal level_ups_awarded(level_ups: Array)

const ANIM_WAIT_FPS := 60.0
const CUTIN_FADE_IN_SEC := 0.12
const CUTIN_HOLD_SEC := 0.32
const CUTIN_FADE_OUT_SEC := 0.18
const CUTIN_TOTAL_DURATION_SEC := CUTIN_FADE_IN_SEC + CUTIN_HOLD_SEC + CUTIN_FADE_OUT_SEC
const CUTIN_MIN_WAIT_SEC := CUTIN_TOTAL_DURATION_SEC
const DEFEAT_NORMAL_FLASH_SEC := 0.14
const DEFEAT_NORMAL_FADE_SEC := 0.50
const DEFEAT_BOSS_FLASH_SEC := 0.55
const DEFEAT_BOSS_COLLAPSE_SEC := 2.50
const DEFEAT_BOSS_LOOP_SE_INTERVAL_SEC := 1.0

var _pending_action_followups: Array[Dictionary] = []
var _is_inside_action_execution: bool = false
var _pending_action_kos: Array[Dictionary] = []
var _deferred_ko_ids: Dictionary = {} # battler_id -> true（ダメージポップアップ後に撃破演出を開始するための一時保留）
var _pre_action_ui_snapshots: Dictionary = {} # 行動開始直前に退避した HP/MP/TP/状態表示スナップショット
var _held_ui_snapshots: Dictionary = {} # アニメーション表示中に維持する HP/MP/TP/状態表示スナップショット
var _cached_face_graphic_db: FaceGraphicDatabase = null
## BattleTestUI が勝利ME直後にレベルアップMEを順次再生する場合は true に設定する
var defer_level_up_me_to_victory_sequence: bool = false
## BattleTestUI がボス撃破演出（フラッシュ・崩落開始・崩落中1秒間隔SE）を駆動する場合は true に設定する
var boss_defeat_handled_by_ui: bool = false
## BattleTestUI がカットイン演出の完了通知（notify_cutin_finished）を駆動する場合は true に設定する
var cutin_handled_by_ui: bool = false
var _waiting_for_cutin: bool = false
var _cutin_seq_id: int = 0
## マップ側で暗転直前に戦闘開始音（battle_start_se_id）を再生済みの場合は true に設定し二重再生を防ぐ
var skip_next_battle_start_se: bool = false
var se_db_override: AudioDatabase = null
var me_db_override: AudioDatabase = null

@export var battle_manager: BattleManager
@export var use_all_battlers_from_database: bool = true
@export var initial_party_ids: PackedStringArray = PackedStringArray(["hero_warrior", "hero_mage"])
@export var initial_enemy_ids: PackedStringArray = PackedStringArray(["enemy_goblin", "enemy_orc"])
@export var initial_party: Array[BattlerData] = []
@export var initial_enemies: Array[BattlerData] = []
@export var auto_start_on_ready: bool = false
## 演出アニメーション未実装の検証フェーズで使用する仮の待機秒数
@export var fallback_presentation_duration: float = 0.25


func _ready() -> void:
	if battle_manager == null:
		battle_manager = get_node_or_null("BattleManager") as BattleManager

	if battle_manager == null:
		push_warning("BattleSceneController: BattleManager ノードが割り当てられていません。")
		return

	_connect_battle_signals()

	if auto_start_on_ready:
		restart_initial_encounter()


func _connect_battle_signals() -> void:
	battle_manager.battle_started.connect(_on_battle_started)
	battle_manager.battle_initiative_determined.connect(_on_battle_initiative_determined)
	battle_manager.state_changed.connect(_on_state_changed)
	battle_manager.turn_started.connect(_on_turn_started)
	battle_manager.turn_ended.connect(_on_turn_ended)
	battle_manager.status_timing_processed.connect(_on_status_timing_processed)
	battle_manager.command_requested.connect(_on_command_requested)
	battle_manager.action_starting.connect(_on_action_starting)
	battle_manager.action_executed.connect(_on_action_executed)
	battle_manager.battler_knocked_out.connect(_on_battler_knocked_out)
	battle_manager.battler_status_changed.connect(_on_battler_status_changed)
	battle_manager.atb_updated.connect(_on_atb_updated)
	battle_manager.experience_awarded.connect(_on_experience_awarded)
	battle_manager.chain_battle_triggered.connect(_on_chain_battle_triggered)
	battle_manager.chain_battle_ended.connect(_on_chain_battle_ended)
	battle_manager.battle_ended.connect(_on_battle_ended)


## 戦闘開始エントリポイント
func start_encounter(party: Array[BattlerData], enemies: Array[BattlerData]) -> void:
	if battle_manager == null:
		return
	battle_manager.start_battle(party, enemies)


## 初期設定のパーティ・敵で戦闘を再開始する（Android の user://databases/ を含む最新 DB を自動反映）
func restart_initial_encounter() -> void:
	if battle_manager == null:
		return

	# Android / エクスポート実行時は user://databases/ の編集済みDBを優先適用
	DatabaseStorage.load_all_into_battle_manager(battle_manager)
	battle_manager.is_test_battle = true
	battle_manager.escape_success_rate = 1.0
	battle_manager.escape_affected_by_enemy_level = false
	battle_manager.preemptive_mode = BattleManager.PREEMPTIVE_MODE_NONE
	battle_manager.max_enemy_count = EnemyTroopData.MAX_TROOP_ENEMIES
	battle_manager.clear_party_resources()
	battle_manager.set_runtime_flags({})
	battle_manager.set_runtime_int_vars({})
	battle_manager.set_runtime_float_vars({})
	battle_manager.ally_level_cap = 0
	battle_manager.enemy_level_cap = 0
	battle_manager.current_difficulty_id = ""
	battle_manager.set_current_troop_id("")
	battle_manager.clear_enemy_spawn_level_overrides()

	if battle_manager.battler_database != null:
		if use_all_battlers_from_database:
			var allies: Array[BattlerData] = []
			var enemies: Array[BattlerData] = []
			for battler in battle_manager.battler_database.battlers:
				if battler == null:
					continue
				if battler.is_ally:
					allies.append(battler)
				else:
					enemies.append(battler)
			if not allies.is_empty() and not enemies.is_empty():
				battle_manager.start_battle(allies, enemies)
				return

		if not initial_party_ids.is_empty() and not initial_enemy_ids.is_empty():
			battle_manager.start_battle_by_ids(initial_party_ids, initial_enemy_ids)
			return

	if initial_party.is_empty() or initial_enemies.is_empty():
		return
	start_encounter(initial_party, initial_enemies)


static func parse_preemptive_mode(mode_value: Variant) -> int:
	if typeof(mode_value) == TYPE_INT:
		return clampi(int(mode_value), BattleManager.PREEMPTIVE_MODE_NONE, BattleManager.PREEMPTIVE_MODE_FORCE_SURPRISE)
	match str(mode_value).strip_edges().to_lower():
		"random":
			return BattleManager.PREEMPTIVE_MODE_RANDOM
		"preemptive":
			return BattleManager.PREEMPTIVE_MODE_FORCE_PREEMPTIVE
		"surprise":
			return BattleManager.PREEMPTIVE_MODE_FORCE_SURPRISE
		_:
			return BattleManager.PREEMPTIVE_MODE_NONE


## イベントコマンド「バトルの実行」用：現在パーティの BattlerState を引き継いで戦闘を開始する
func start_event_encounter(
		party_states: Array[BattlerState],
		enemy_ids: PackedStringArray,
		can_escape: bool = true,
		session: MapRuntimeSession = null,
		max_enemy_count: int = 10,
		escape_success_rate: float = 1.0,
		escape_affected_by_enemy_level: bool = false,
		enemy_slot_indices: PackedInt32Array = PackedInt32Array(),
		preemptive_mode_value: Variant = "none",
		enemy_level_override_fixed: PackedInt32Array = PackedInt32Array(),
		enemy_level_override_var_keys: PackedStringArray = PackedStringArray(),
		victory_condition: int = BattleManager.TROOP_VICTORY_ALL_ENEMIES,
		victory_target_slot_indices: PackedInt32Array = PackedInt32Array(),
		turn_limit_result: int = BattleManager.TROOP_TURN_RESULT_VICTORY,
		turn_limit_turns: int = 0,
		troop_id: String = "",
		exp_rate_multiplier: float = 1.0,
		gold_rate_multiplier: float = 1.0,
		drop_rate_multiplier: float = 1.0) -> void:
	if battle_manager == null:
		return

	DatabaseStorage.load_all_into_battle_manager(battle_manager)
	battle_manager.set_current_troop_id(troop_id)
	battle_manager.can_escape = can_escape
	battle_manager.escape_success_rate = clampf(escape_success_rate, 0.0, 1.0)
	battle_manager.escape_affected_by_enemy_level = escape_affected_by_enemy_level
	battle_manager.preemptive_mode = parse_preemptive_mode(preemptive_mode_value)
	battle_manager.is_test_battle = false
	battle_manager.max_enemy_count = clampi(max_enemy_count, 1, EnemyTroopData.MAX_TROOP_ENEMIES)
	battle_manager.set_troop_battle_rules(victory_condition, victory_target_slot_indices, turn_limit_result, turn_limit_turns)
	if session != null:
		battle_manager.set_party_resources(session.gold, session.inventory_items.duplicate(true), true)
		battle_manager.set_party_equipments(session.inventory_equipments.duplicate(true))
		battle_manager.set_runtime_flags(session.flags.duplicate(true))
		battle_manager.set_runtime_int_vars(session.int_vars.duplicate(true))
		battle_manager.set_runtime_float_vars(session.float_vars.duplicate(true))
		battle_manager.ally_level_cap = session.ally_level_cap
		battle_manager.enemy_level_cap = session.enemy_level_cap
		battle_manager.current_difficulty_id = session.current_difficulty_id
	else:
		battle_manager.clear_party_resources()
		battle_manager.set_runtime_flags({})
		battle_manager.set_runtime_int_vars({})
		battle_manager.ally_level_cap = 0
		battle_manager.enemy_level_cap = 0
		battle_manager.current_difficulty_id = ""
	battle_manager.set_enemy_spawn_level_overrides(enemy_level_override_fixed, enemy_level_override_var_keys)

	var enemies := _resolve_enemy_battler_list(enemy_ids)
	var typed_party := Array(party_states, TYPE_OBJECT, &"BattlerState", null)
	var typed_enemies := Array(enemies, TYPE_OBJECT, &"BattlerData", null)
	battle_manager.start_battle_with_party_states(typed_party, typed_enemies)
	battle_manager.set_event_reward_rate_multipliers(exp_rate_multiplier, gold_rate_multiplier, drop_rate_multiplier)
	if not enemy_slot_indices.is_empty():
		battle_manager.set_enemy_troop_slot_indices(enemy_slot_indices)


## エディターの戦闘テスト用：指定された味方 BattlerState 配列と敵グループから戦闘を開始する
func start_custom_test_encounter(
		party_states: Array[BattlerState],
		enemy_ids: PackedStringArray,
		max_enemy_count: int = EnemyTroopData.MAX_TROOP_ENEMIES,
		escape_success_rate: float = 1.0,
		escape_affected_by_enemy_level: bool = false,
		enemy_slot_indices: PackedInt32Array = PackedInt32Array(),
		enemy_level_override_fixed: PackedInt32Array = PackedInt32Array(),
		enemy_level_override_var_keys: PackedStringArray = PackedStringArray(),
		victory_condition: int = BattleManager.TROOP_VICTORY_ALL_ENEMIES,
		victory_target_slot_indices: PackedInt32Array = PackedInt32Array(),
		turn_limit_result: int = BattleManager.TROOP_TURN_RESULT_VICTORY,
		turn_limit_turns: int = 0,
		troop_id: String = "",
		exp_rate_multiplier: float = 1.0,
		gold_rate_multiplier: float = 1.0,
		drop_rate_multiplier: float = 1.0) -> void:
	if battle_manager == null:
		return

	DatabaseStorage.load_all_into_battle_manager(battle_manager)
	battle_manager.set_current_troop_id(troop_id)
	battle_manager.can_escape = true
	battle_manager.escape_success_rate = clampf(escape_success_rate, 0.0, 1.0)
	battle_manager.escape_affected_by_enemy_level = escape_affected_by_enemy_level
	battle_manager.preemptive_mode = BattleManager.PREEMPTIVE_MODE_NONE
	battle_manager.is_test_battle = true
	battle_manager.max_enemy_count = clampi(max_enemy_count, 1, EnemyTroopData.MAX_TROOP_ENEMIES)
	battle_manager.set_troop_battle_rules(victory_condition, victory_target_slot_indices, turn_limit_result, turn_limit_turns)
	battle_manager.clear_party_resources()
	battle_manager.set_runtime_flags({})
	battle_manager.set_runtime_int_vars({})
	battle_manager.set_runtime_float_vars({})
	battle_manager.ally_level_cap = 0
	battle_manager.enemy_level_cap = 0
	battle_manager.current_difficulty_id = ""
	battle_manager.set_enemy_spawn_level_overrides(enemy_level_override_fixed, enemy_level_override_var_keys)

	var enemies := _resolve_enemy_battler_list(enemy_ids)
	var typed_party := Array(party_states, TYPE_OBJECT, &"BattlerState", null)
	var typed_enemies := Array(enemies, TYPE_OBJECT, &"BattlerData", null)
	battle_manager.start_battle_with_party_states(typed_party, typed_enemies)
	battle_manager.set_event_reward_rate_multipliers(exp_rate_multiplier, gold_rate_multiplier, drop_rate_multiplier)
	if not enemy_slot_indices.is_empty():
		battle_manager.set_enemy_troop_slot_indices(enemy_slot_indices)


func _resolve_enemy_battler_list(enemy_ids: PackedStringArray) -> Array[BattlerData]:
	var enemies: Array[BattlerData] = []
	if battle_manager.battler_database != null:
		for eid: String in enemy_ids:
			var b: BattlerData = battle_manager.battler_database.get_battler_by_id(eid)
			if b != null:
				enemies.append(b)
		if enemies.is_empty():
			for b: BattlerData in battle_manager.battler_database.battlers:
				if b != null and not b.is_ally:
					enemies.append(b)
					if enemies.size() >= 2:
						break
	return enemies


## 逃走コマンド送信ヘルパー
func submit_player_escape(actor_id: int) -> bool:
	if battle_manager == null:
		return false
	if not battle_manager.is_escape_allowed():
		if battle_manager.is_surprise_escape_locked():
			battle_log_emitted.emit("[逃走不可] 不意打ちのためこの戦闘からは逃げられない！")
		else:
			battle_log_emitted.emit("[逃走不可] この戦闘からは逃げられない！")
		return false
	return battle_manager.attempt_escape(actor_id)


## ターン制 / ATB の実行時切り替え（BattleManager.BATTLE_MODE_TURN_BASED または BATTLE_MODE_ATB）
func switch_battle_mode(mode: int) -> void:
	if battle_manager == null:
		return
	battle_manager.battle_mode = mode
	var mode_label := "ATB" if mode == BattleManager.BATTLE_MODE_ATB else "ターン制"
	battle_log_emitted.emit("[システム] 戦闘モードを %s へ切り替えました。" % mode_label)
	battle_ui_refresh_requested.emit()


## ATB 入力中ウェイトの切り替え
func set_atb_wait_mode(wait_enabled: bool) -> void:
	if battle_manager == null:
		return
	battle_manager.atb_wait_during_input = wait_enabled
	var label := "ウェイト" if wait_enabled else "アクティブ"
	battle_log_emitted.emit("[システム] ATB入力モードを %s へ変更しました。" % label)


## UI ボタン等からプレイヤーの通常攻撃を送信するヘルパー
func submit_player_attack(actor_id: int, target_id: int) -> bool:
	var action := BattleAction.new()
	action.action_type = BattleAction.ACTION_TYPE_ATTACK
	action.target_scope = SkillData.TARGET_SCOPE_SINGLE_ENEMY
	action.actor_id = actor_id
	action.action_name = "通常攻撃"
	action.add_target_id(target_id)
	action.power_multiplier = 1.0
	action.tp_gain = 10
	action.affected_by_weapon = true
	action.repeat_by_weapon_count = true
	return battle_manager.submit_action(action)


## UI ボタン等からプレイヤーの防御を送信するヘルパー
func submit_player_guard(actor_id: int) -> bool:
	var action := BattleAction.new()
	action.action_type = BattleAction.ACTION_TYPE_GUARD
	action.target_scope = SkillData.TARGET_SCOPE_SELF
	action.actor_id = actor_id
	action.action_name = "防御"
	action.tp_gain = 15
	return battle_manager.submit_action(action)


## SkillData リソースから行動を生成して送信するヘルパー
func submit_player_skill(actor_id: int, skill: SkillData, target_ids: PackedInt32Array = PackedInt32Array(), item_slot_index: int = -1) -> bool:
	if battle_manager == null or skill == null:
		return false
	var action: BattleAction = skill.to_battle_action(actor_id, target_ids)
	action.item_slot_index = item_slot_index
	return battle_manager.submit_action(action)


## 装備をアイテムとして使用する行動を生成して送信するヘルパー
func submit_player_equipment_item(actor_id: int, equip: EquipmentData, item_skill: SkillData, target_ids: PackedInt32Array = PackedInt32Array()) -> bool:
	if battle_manager == null or equip == null:
		return false
	var action: BattleAction = null
	if item_skill != null:
		action = item_skill.to_battle_action(actor_id, target_ids)
	else:
		action = BattleAction.new()
		action.action_type = BattleAction.ACTION_TYPE_ITEM
		action.target_scope = SkillData.TARGET_SCOPE_SELF
		action.actor_id = actor_id
		action.target_ids = target_ids
		action.use_message = "%2 は %1 を使った！"
	action.used_equipment_id = equip.equipment_id
	action.action_name = equip.display_name
	return battle_manager.submit_action(action)


## 演出・アニメーション再生完了時に外部演出ノードまたはタイマーから呼び出す
func finish_presentation() -> void:
	if battle_manager != null:
		battle_manager.notify_presentation_finished()


## UI 側のカットイン演出が完全に消えたタイミングで呼び出し、後続の行動処理を再開する
func notify_cutin_finished() -> void:
	if _waiting_for_cutin:
		_waiting_for_cutin = false
		cutin_finished.emit()


## 現在カットイン完了待ちで後続処理を停止中かどうかを返す
func is_waiting_for_cutin() -> bool:
	return _waiting_for_cutin


func _on_battle_started(mode: int) -> void:
	_cutin_seq_id += 1
	if _waiting_for_cutin:
		notify_cutin_finished()
	_pending_action_followups.clear()
	_pending_action_kos.clear()
	_deferred_ko_ids.clear()
	_pre_action_ui_snapshots.clear()
	_held_ui_snapshots.clear()
	_is_inside_action_execution = false
	var mode_label := "ATB" if mode == BattleManager.BATTLE_MODE_ATB else "ターン制"
	battle_log_emitted.emit("========== 戦闘開始（モード: %s） ==========" % mode_label)
	if skip_next_battle_start_se:
		skip_next_battle_start_se = false
	else:
		var sys_db := _get_system_db()
		if sys_db != null:
			_play_battle_se_id(sys_db.battle_start_se_id)
	battle_started_notified.emit(mode)
	battle_ui_refresh_requested.emit()


func _on_battle_initiative_determined(initiative: int, escape_locked: bool) -> void:
	if initiative == BattleManager.INITIATIVE_PREEMPTIVE:
		battle_log_emitted.emit("★ 先制攻撃！ 味方の先手を取った！")
	elif initiative == BattleManager.INITIATIVE_SURPRISE:
		if escape_locked:
			battle_log_emitted.emit("⚠ 不意打ちを受けた！（この戦闘は逃走不可）")
		else:
			battle_log_emitted.emit("⚠ 不意打ちを受けた！ 敵に先手を取られた！")
	battle_initiative_announced.emit(initiative, escape_locked)
	battle_ui_refresh_requested.emit()


func _on_state_changed(_old_state: int, _new_state: int) -> void:
	battle_ui_refresh_requested.emit()


func _on_turn_started(turn_number: int) -> void:
	battle_log_emitted.emit("--- ターン %d ---" % turn_number)
	turn_started_notified.emit(turn_number)
	battle_ui_refresh_requested.emit()


func _on_turn_ended(turn_number: int) -> void:
	turn_ended_notified.emit(turn_number)


func _on_action_starting(action_info: Dictionary) -> void:
	_is_inside_action_execution = true
	_capture_pre_action_ui_snapshots()
	var sys_db := _get_system_db()
	if sys_db != null:
		_play_battle_se_id(sys_db.action_se_id)
	action_starting_notified.emit(action_info)


func _capture_pre_action_ui_snapshots() -> void:
	_pre_action_ui_snapshots.clear()
	if battle_manager == null:
		return
	for st: BattlerState in battle_manager.get_all_battler_states():
		if st == null:
			continue
		var bid: int = st.get_instance_id()
		var st_entries: Array = []
		if st.has_method(&"get_active_status_entries"):
			st_entries = st.get_active_status_entries()
		_pre_action_ui_snapshots[bid] = {
			"hp": st.get_current_hp(),
			"max_hp": st.get_max_hp(),
			"mp": st.get_current_mp(),
			"max_mp": st.get_max_mp(),
			"tp": st.get_current_tp(),
			"max_tp": st.get_max_tp(),
			"shield": st.get_current_shield(),
			"max_shield": st.get_max_shield(),
			"alive": st.is_alive(),
			"status_entries": st_entries.duplicate(true),
		}


## アニメーション表示中に維持すべき HP/MP/TP/状態表示スナップショットを返す（未保留時は空辞書）
func get_ui_display_snapshot(battler_id: int) -> Dictionary:
	return _held_ui_snapshots.get(battler_id, {}) as Dictionary


## 現在アニメーション待機中で UI 表示スナップショットを維持中かどうかを返す
func is_ui_snapshot_held() -> bool:
	return not _held_ui_snapshots.is_empty()


func is_ko_visual_deferred(battler_id: int) -> bool:
	return _deferred_ko_ids.has(battler_id)


func _on_battler_knocked_out(battler_id: int, state: BattlerState) -> void:
	# 行動実行中の戦闘不能はアニメーション再生・ダメージポップアップ完了後まで保留する
	if state != null and not state.is_escaped():
		if _is_inside_action_execution:
			_deferred_ko_ids[battler_id] = true
			_pending_action_kos.append({
				"battler_id": battler_id,
				"state": state,
			})
			return
		# BattleManager が action_executed の直後に battler_knocked_out を発火するケースに対応
		if not _pending_action_followups.is_empty():
			for i in range(_pending_action_followups.size() - 1, -1, -1):
				var fu: Dictionary = _pending_action_followups[i]
				var res_d: Dictionary = fu.get("result", {})
				var matched_target := false
				if int(res_d.get("actor_id", -1)) == battler_id:
					matched_target = true
				else:
					for raw_t in res_d.get("targets", []):
						if typeof(raw_t) == TYPE_DICTIONARY and int((raw_t as Dictionary).get("target_id", -1)) == battler_id:
							matched_target = true
							break
				if matched_target:
					var fu_kos: Array = fu.get("kos", [])
					fu_kos.append({
						"battler_id": battler_id,
						"state": state,
					})
					fu["kos"] = fu_kos
					_pending_action_followups[i] = fu
					_deferred_ko_ids[battler_id] = true
					return
	_flush_single_ko(battler_id, state)


func _flush_ko_batch(ko_batch: Array) -> void:
	for entry in ko_batch:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var bid: int = int(entry.get("battler_id", -1))
		var st: BattlerState = entry.get("state", null) as BattlerState
		_deferred_ko_ids.erase(bid)
		if st != null and st.is_alive():
			continue
		_flush_single_ko(bid, st)


func _flush_single_ko(battler_id: int, state: BattlerState) -> void:
	_deferred_ko_ids.erase(battler_id)
	var sys_db := _get_system_db()
	if sys_db != null and state != null and not state.is_escaped():
		if state.get_team() == BattleManager.BATTLE_TEAM_PLAYER:
			_play_battle_se_id(sys_db.ally_ko_se_id)
		elif state.get_team() == BattleManager.BATTLE_TEAM_ENEMY:
			var src: BattlerData = state.get_source_data()
			var defeat_eff: int = src.defeat_effect if src != null else BattlerData.DEFEAT_EFFECT_NORMAL
			if defeat_eff == BattlerData.DEFEAT_EFFECT_NORMAL:
				_play_battle_se_id(sys_db.enemy_ko_se_id)
			elif defeat_eff == BattlerData.DEFEAT_EFFECT_BOSS and not boss_defeat_handled_by_ui:
				_play_battle_se_id(sys_db.boss_defeat_flash_se_id)
	battler_knocked_out_notified.emit(battler_id, state)


func _on_status_timing_processed(messages: Array) -> void:
	for m in messages:
		var msg := str(m)
		if not msg.is_empty():
			battle_log_emitted.emit("  %s" % msg)


func _on_command_requested(actor_id: int, actor_state: BattlerState) -> void:
	if actor_state == null:
		return

	battle_ui_refresh_requested.emit()

	if actor_state.get_team() == BattleManager.BATTLE_TEAM_PLAYER:
		# 常時オートバトルONの味方は常に個別オートコマンドで行動する
		if actor_state.is_always_auto_battle() and battle_manager != null:
			var auto_act := battle_manager.choose_auto_battle_action(actor_state)
			if auto_act != null:
				battle_manager.submit_action(auto_act)
				return
		# プレイヤー側：UI へコマンド入力開始を通知
		player_command_opened.emit(actor_id, actor_state)
	else:
		# 敵側：簡易 AI（コストが足りるスキルを確率で使用、それ以外は通常攻撃）
		_execute_simple_enemy_ai(actor_id, actor_state)


func _execute_simple_enemy_ai(enemy_id: int, _enemy_state: BattlerState) -> void:
	if battle_manager == null:
		return
	battle_manager.execute_enemy_ai_turn(enemy_id)


## 狙われ度 (get_effective_target_weight) に応じた重み付きランダムで対象IDを選出
func _pick_weighted_target_id(candidate_ids: PackedInt32Array) -> int:
	if candidate_ids.is_empty():
		return -1
	var total_weight := 0.0
	var weights: PackedFloat64Array = PackedFloat64Array()
	for id in candidate_ids:
		var state: BattlerState = battle_manager.get_battler_state(id)
		var w := state.get_effective_target_weight() if state != null else 1.0
		weights.push_back(w)
		total_weight += w

	var roll := randf() * total_weight
	var acc := 0.0
	for i in range(candidate_ids.size()):
		acc += weights[i]
		if roll <= acc:
			return candidate_ids[i]
	return candidate_ids[candidate_ids.size() - 1]


func _process(delta: float) -> void:
	if _pending_action_followups.is_empty():
		return
	var next_list: Array[Dictionary] = []
	for item: Dictionary in _pending_action_followups:
		var rem: float = float(item["remaining_sec"]) - delta
		if rem <= 0.0:
			var logs: PackedStringArray = item["logs"]
			for msg: String in logs:
				battle_log_emitted.emit(msg)
			var res_dict := item["result"] as Dictionary
			# アニメーション表示後 〜 ダメージ/回復ポップアップ前に HP/MP/TP/状態ゲージを更新する
			_held_ui_snapshots.clear()
			battle_ui_refresh_requested.emit()
			_play_action_result_ses(res_dict)
			action_popup_ready.emit(res_dict)
			_flush_ko_batch(item.get("kos", []))
		else:
			item["remaining_sec"] = rem
			next_list.append(item)
	_pending_action_followups = next_list


func _collect_normal_attack_set_ids(actor_state: BattlerState) -> PackedStringArray:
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


func _resolve_skill_entry_set_ids(entry: Variant, normal_set_ids: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	if not (entry is SkillAnimationEntry):
		return out
	var e := entry as SkillAnimationEntry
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


## 行動に紐づく全アニメーションセットの next_set_wait_frames 合計（60fps基準）を算出する。
func compute_action_animation_wait_frames(result: Dictionary) -> int:
	if battle_manager == null or battle_manager.animation_set_database == null:
		return 0
	var actor_id: int = int(result.get("actor_id", -1))
	var actor_state: BattlerState = battle_manager.get_battler_state(actor_id)
	if actor_state == null:
		return 0
	var action_type: int = int(result.get("action_type", -1))
	var skill_id: String = str(result.get("skill_id", "")).strip_edges()
	var skill: SkillData = battle_manager.skill_database.get_skill_by_id(skill_id) if (battle_manager.skill_database != null and not skill_id.is_empty()) else null
	var normal_set_ids := _collect_normal_attack_set_ids(actor_state)
	var set_ids := PackedStringArray()

	if skill != null:
		for entry in skill.cast_actor_animations:
			for sid: String in _resolve_skill_entry_set_ids(entry, normal_set_ids):
				set_ids.push_back(sid)
		for entry in skill.cast_target_animations:
			for sid: String in _resolve_skill_entry_set_ids(entry, normal_set_ids):
				set_ids.push_back(sid)
		for entry in skill.animations:
			for sid: String in _resolve_skill_entry_set_ids(entry, normal_set_ids):
				set_ids.push_back(sid)
	elif action_type == BattleAction.ACTION_TYPE_ATTACK:
		for sid: String in normal_set_ids:
			set_ids.push_back(sid)

	# シールド破壊アニメおよび敵HP自動全回復アニメのウェイトも合算
	for t_entry in result.get("targets", []):
		if typeof(t_entry) == TYPE_DICTIONARY and bool(t_entry.get("shield_broken", false)):
			var sb_id := str(t_entry.get("shield_break_animation_set_id", "")).strip_edges()
			if not sb_id.is_empty():
				set_ids.push_back(sb_id)
	if bool(result.get("enemy_full_heal_triggered", false)):
		var fh_id := str(result.get("enemy_full_heal_animation_set_id", "")).strip_edges()
		if not fh_id.is_empty():
			set_ids.push_back(fh_id)

	var total_wait := 0
	for sid: String in set_ids:
		var anim_set: AnimationSetData = battle_manager.animation_set_database.get_set_by_id(sid)
		if anim_set != null:
			total_wait += maxi(0, anim_set.next_set_wait_frames)
	return total_wait


func _on_action_executed(result: Dictionary) -> void:
	var actor_id: int = result.get("actor_id", -1)
	var actor_state: BattlerState = battle_manager.get_battler_state(actor_id)
	var actor_name := actor_state.get_display_name() if actor_state != null else "Unknown"
	var action_type: int = int(result.get("action_type", -1))
	var action_name: String = result.get("action_name", "")

	var wait_frames := 0
	var use_cutin := false
	var delayed_logs := PackedStringArray()
	if not result.get("succeeded", false):
		if bool(result.get("jammer_interrupted", false)):
			var int_msg: String = str(result.get("use_message", ""))
			if not int_msg.is_empty():
				battle_log_emitted.emit("[割り込みキャンセル] %s" % int_msg)
			else:
				battle_log_emitted.emit("[割り込みキャンセル] %s の %s はキャンセルされた！" % [actor_name, action_name])
		else:
			battle_log_emitted.emit("%s の %s は失敗した（%s）" % [actor_name, action_name, result.get("failure_reason", "")])
	else:
		wait_frames = compute_action_animation_wait_frames(result)
		use_cutin = bool(result.get("use_cutin", false))
		if use_cutin and actor_state != null:
			# カットインが完全に消えるまで HP/MP/TP 表示を維持し、後続処理（ログ・アニメ・ダメージ・次行動）をすべて停止する
			if not _pre_action_ui_snapshots.is_empty():
				_held_ui_snapshots = _pre_action_ui_snapshots.duplicate(true)
			if _cached_face_graphic_db == null:
				_cached_face_graphic_db = DatabaseStorage.load_face_graphic_database()
			var cutin_tex := resolve_cutin_texture(actor_state.get_source_data(), _cached_face_graphic_db)
			var wait_seq := _cutin_seq_id
			if cutin_handled_by_ui:
				_waiting_for_cutin = true
				cutin_requested.emit(actor_state, action_name, cutin_tex)
				if _waiting_for_cutin:
					await cutin_finished
			else:
				cutin_requested.emit(actor_state, action_name, cutin_tex)
				if not battle_manager.auto_finish_presentation and is_inside_tree():
					await get_tree().create_timer(CUTIN_TOTAL_DURATION_SEC).timeout
			if wait_seq != _cutin_seq_id or not is_inside_tree():
				return
		action_animation_requested.emit(result)
		var use_msg: String = result.get("use_message", "")
		var jammer_msg: String = str(result.get("jammer_message", ""))
		var is_jammer: bool = bool(result.get("is_jammer", false))
		var act_count: int = result.get("activation_count", 1)
		var count_suffix := "（%d回発動）" % act_count if act_count > 1 else ""
		var aoe_suffix := " [全体化!]" if result.get("aoe_expanded", false) else ""
		var prefix := ""
		if is_jammer:
			prefix = "[割り込み] " if bool(result.get("jammer_interrupted", false)) else "[ジャマー] "
		elif bool(result.get("is_reserved_trigger", false)):
			prefix = "[予約発動] "
		elif bool(result.get("is_followup", false)):
			prefix = "[追撃] "
		elif bool(result.get("is_mimic", false)):
			prefix = "[ものまね] "
		elif bool(result.get("is_capture_release", false)):
			prefix = "[放つ] "
		if is_jammer and not jammer_msg.is_empty():
			battle_log_emitted.emit("%s%s%s%s" % [prefix, jammer_msg, count_suffix, aoe_suffix])
		elif not use_msg.is_empty():
			battle_log_emitted.emit("%s%s%s%s" % [prefix, use_msg, count_suffix, aoe_suffix])
		else:
			battle_log_emitted.emit("%s%s の %s！%s%s" % [prefix, actor_name, action_name, count_suffix, aoe_suffix])
		if bool(result.get("chain_limit_exceeded", false)):
			var s_msgs: Array = result.get("status_messages", [])
			for sm in s_msgs:
				battle_log_emitted.emit("  [エラー] %s" % str(sm))

		# コスト消費／自身回復ログ＆セッション同期（HP / MP / TP / 所持金 / アイテム）
		var actor_hp_delta: int = result.get("actor_hp_delta", 0)
		if actor_hp_delta < 0:
			battle_log_emitted.emit("  [HP消費] %s は HP を %d 消費した。" % [actor_name, -actor_hp_delta])
		elif actor_hp_delta > 0 and is_jammer:
			battle_log_emitted.emit("  [HP回復] %s の HP が %d 回復した。" % [actor_name, actor_hp_delta])
		var actor_mp_delta: int = result.get("actor_mp_delta", 0)
		if actor_mp_delta > 0 and is_jammer:
			battle_log_emitted.emit("  [MP回復] %s の MP が %d 回復した。" % [actor_name, actor_mp_delta])
		var actor_tp_delta: float = float(result.get("actor_tp_delta", 0.0))
		if actor_tp_delta > 0.0 and is_jammer:
			battle_log_emitted.emit("  [TP回復] %s の TP が %.1f 回復した。" % [actor_name, actor_tp_delta])
		var actor_gold_delta: int = result.get("actor_gold_delta", 0)
		var consumed_items: Dictionary = result.get("consumed_items", {})
		if actor_gold_delta < 0:
			battle_log_emitted.emit("  [所持金消費] %d %s を消費した。" % [-actor_gold_delta, _get_currency_unit()])
		if not consumed_items.is_empty():
			var item_parts: PackedStringArray = PackedStringArray()
			for item_id in consumed_items.keys():
				var cnt := int(consumed_items[item_id])
				var item_label := str(item_id)
				if battle_manager.skill_database != null:
					var sk := battle_manager.skill_database.get_skill_by_id(str(item_id))
					if sk != null and not sk.display_name.is_empty():
						item_label = sk.display_name
				item_parts.push_back("%s×%d" % [item_label, cnt])
			battle_log_emitted.emit("  [アイテム消費] %s を消費した。" % ", ".join(item_parts))
		if actor_gold_delta != 0 or not consumed_items.is_empty():
			party_resources_changed.emit(actor_gold_delta, consumed_items)
		var consumed_equips: Dictionary = result.get("consumed_equipments", {})
		var gained_items: Dictionary = result.get("gained_items", {})
		var gained_equips: Dictionary = result.get("gained_equipments", {})
		if not consumed_equips.is_empty() or not gained_items.is_empty() or not gained_equips.is_empty():
			party_transform_resources_changed.emit(consumed_equips, gained_items, gained_equips)
		var tf_result_name := str(result.get("transform_result_name", ""))
		if not tf_result_name.is_empty():
			battle_log_emitted.emit("  [変化] %s は %s に変化した！" % [action_name, tf_result_name])
		var item_learned: Array = result.get("item_learned_skills", [])
		for lsk_name in item_learned:
			battle_log_emitted.emit("  [習得] %s を覚えた！" % str(lsk_name))
		var item_growth_msgs: Array = result.get("item_stat_growth_messages", [])
		for gm in item_growth_msgs:
			battle_log_emitted.emit("  [能力値変化] %s" % str(gm))
		var total_stolen_gold: int = int(result.get("total_stolen_gold", 0))
		if total_stolen_gold > 0:
			party_resources_changed.emit(-total_stolen_gold, {})
		var actor_var_key: String = str(result.get("actor_var_cost_key", ""))
		var actor_var_delta: int = int(result.get("actor_var_cost_delta", 0))
		if not actor_var_key.is_empty() and actor_var_delta != 0:
			battle_log_emitted.emit("  [変数消費] %s を %d 消費した。" % [actor_var_key, -actor_var_delta])
			runtime_int_vars_changed.emit(actor_var_key, actor_var_delta)

		var cover_summary: String = str(result.get("applied_cover_summary", ""))
		if not cover_summary.is_empty():
			battle_log_emitted.emit("  [かばう] %s" % cover_summary)

		var emit_target_log := func(msg: String) -> void:
			if wait_frames > 0:
				delayed_logs.push_back(msg)
			else:
				battle_log_emitted.emit(msg)

		var scan_entries: Array = []
		var targets: Array = result.get("targets", [])
		for entry in targets:
			var target_id: int = entry.get("target_id", -1)
			var target_state: BattlerState = battle_manager.get_battler_state(target_id)
			var target_name := target_state.get_display_name() if target_state != null else "Unknown"
			var hp_delta: int = int(entry.get("hp_delta", 0))
			var raw_hp_delta: int = int(entry.get("raw_hp_delta", 0))
			var disp_hp_delta: int = raw_hp_delta if raw_hp_delta != 0 else hp_delta

			if entry.get("is_covered", false):
				var orig_state: BattlerState = battle_manager.get_battler_state(entry.get("original_target_id", -1))
				var orig_name := orig_state.get_display_name() if orig_state != null else "対象"
				emit_target_log.call("  [かばう!] %s が %s をかばった！" % [target_name, orig_name])

			if entry.get("is_skill_reflected", false):
				var reflector_state: BattlerState = battle_manager.get_battler_state(entry.get("reflected_by_id", -1))
				var reflector_name := reflector_state.get_display_name() if reflector_state != null else "対象"
				emit_target_log.call("  [反射!] %s がスキルを %s へ跳ね返した！" % [reflector_name, target_name])

			if entry.get("is_evaded", false):
				emit_target_log.call("  %s は攻撃を回避した！" % target_name)
				for rem_name in entry.get("removed_statuses", []):
					emit_target_log.call("  %s の [%s] が解除された！" % [target_name, str(rem_name)])
				for smsg in entry.get("status_messages", []):
					emit_target_log.call("  %s" % str(smsg))
				continue
			if entry.get("is_missed", false):
				emit_target_log.call("  %s への行動は失敗した！" % target_name)
				continue

			if entry.get("invincible_blocked", false):
				emit_target_log.call("  [無敵!] %s はダメージを完全に無効化した！" % target_name)
			elif entry.get("revived", false):
				emit_target_log.call("  [蘇生!] %s は HP %d で蘇生した！" % [target_name, disp_hp_delta])
			else:
				var elem_mult: float = entry.get("element_multiplier", 1.0)
				if disp_hp_delta < 0:
					var tags := ""
					if elem_mult > 1.01:
						tags += " [弱点 x%.2f]" % elem_mult
					elif elem_mult < 0.99 and elem_mult > 0.0:
						tags += " [耐性 x%.2f]" % elem_mult
					if entry.get("is_metal_body_reduced", false):
						tags += " [メタル軽減]"
					if entry.get("is_critical", false):
						tags += " [会心!]"
					if entry.get("is_passive_guard", false):
						tags += " [ガード!]"
					elif entry.get("is_guarded", false):
						tags += " [防御軽減]"
					emit_target_log.call("  %s に %d のダメージ！%s" % [target_name, -disp_hp_delta, tags])
				elif disp_hp_delta > 0:
					var heal_tag := " [属性吸収]" if elem_mult < 0.0 else ""
					emit_target_log.call("  %s の HP が %d 回復！%s" % [target_name, disp_hp_delta, heal_tag])
				elif elem_mult == 0.0:
					emit_target_log.call("  %s は攻撃を無効化した！" % target_name)
				elif entry.get("is_passive_guard", false):
					emit_target_log.call("  [ガード!] %s は攻撃を完全に防いだ！（ノーダメージ）" % target_name)
				elif entry.get("is_guarded", false) and action_type != BattleAction.ACTION_TYPE_GUARD:
					emit_target_log.call("  [防御] %s は攻撃を完全に防いだ！（ノーダメージ）" % target_name)

			if entry.get("auto_revived", false):
				emit_target_log.call("  [自動蘇生!] %s は戦闘不能から自動的に蘇生した！" % target_name)

			var mp_delta: int = entry.get("mp_delta", 0)
			if mp_delta < 0:
				emit_target_log.call("  %s の MP に %d のダメージ！" % [target_name, -mp_delta])
			elif mp_delta > 0:
				emit_target_log.call("  %s の MP が %d 回復！" % [target_name, mp_delta])

			var tp_dmg_delta: float = entry.get("tp_damage_delta", 0.0)
			if tp_dmg_delta < -0.05:
				emit_target_log.call("  %s の TP に %.1f のダメージ！" % [target_name, -tp_dmg_delta])
			elif tp_dmg_delta > 0.05:
				emit_target_log.call("  %s の TP が %.1f 回復！" % [target_name, tp_dmg_delta])

			var drained_hp: int = entry.get("drained_hp", 0)
			var drained_mp: int = entry.get("drained_mp", 0)
			var drained_tp: float = entry.get("drained_tp", 0.0)
			if drained_hp > 0:
				emit_target_log.call("  [HP吸収] %s は HP を %d 吸収した！" % [actor_name, drained_hp])
			elif drained_hp < 0:
				emit_target_log.call("  [HP反動] %s は反動で %d のダメージを受けた！" % [actor_name, -drained_hp])
			if drained_mp > 0:
				emit_target_log.call("  [MP吸収] %s は MP を %d 吸収した！" % [actor_name, drained_mp])
			elif drained_mp < 0:
				emit_target_log.call("  [MP反動] %s は反動で MP を %d 失った！" % [actor_name, -drained_mp])
			if drained_tp > 0.05:
				emit_target_log.call("  [TP吸収] %s は TP を %.1f 吸収した！" % [actor_name, drained_tp])
			elif drained_tp < -0.05:
				emit_target_log.call("  [TP反動] %s は反動で TP を %.1f 失った！" % [actor_name, -drained_tp])

			var oh_hp: int = entry.get("on_hit_hp_delta", 0)
			var oh_mp: int = entry.get("on_hit_mp_delta", 0)
			var oh_tp: float = float(entry.get("on_hit_tp_delta", 0.0))
			if oh_hp > 0:
				emit_target_log.call("  [被弾時回復] %s の HP が %d 回復！" % [target_name, oh_hp])
			elif oh_hp < 0:
				emit_target_log.call("  [被弾時反動] %s は %d のダメージを受けた！" % [target_name, -oh_hp])
			if oh_mp > 0:
				emit_target_log.call("  [被弾時回復] %s の MP が %d 回復！" % [target_name, oh_mp])
			elif oh_mp < 0:
				emit_target_log.call("  [被弾時MP減] %s の MP が %d 減少！" % [target_name, -oh_mp])
			if oh_tp > 0.05:
				emit_target_log.call("  [被弾時回復] %s の TP が %.1f 回復！" % [target_name, oh_tp])
			elif oh_tp < -0.05:
				emit_target_log.call("  [被弾時TP減] %s の TP が %.1f 減少！" % [target_name, -oh_tp])

			var reflected_dmg: int = entry.get("reflected_damage", 0)
			if reflected_dmg > 0:
				emit_target_log.call("  [ダメージ反射] %s は %d の反射ダメージを受けた！" % [actor_name, reflected_dmg])

			var removed_statuses: Array = entry.get("removed_statuses", [])
			for rem_name in removed_statuses:
				emit_target_log.call("  %s の [%s] が解除された！" % [target_name, str(rem_name)])

			if entry.get("modifier_applied", false):
				var mod_name: String = entry.get("applied_modifier_name", "")
				var mod_turns: int = entry.get("applied_modifier_turns", 0)
				emit_target_log.call("  %s に [%s]（%dターン）が付与された！" % [target_name, mod_name, mod_turns])

			var applied_statuses: Array = entry.get("applied_statuses", [])
			for st in applied_statuses:
				var st_turns: int = st.get("turns", 0)
				var turn_str := "永続" if st_turns < 0 else ("%dターン" % st_turns)
				emit_target_log.call("  %s に状態異常 [%s]（%s）が付与された！" % [target_name, st.get("name", ""), turn_str])

			for smsg in entry.get("status_messages", []):
				emit_target_log.call("  %s" % str(smsg))

			var stolen_items: Array = entry.get("stolen_items", [])
			if not stolen_items.is_empty():
				var st_labels := PackedStringArray()
				for s_it in stolen_items:
					st_labels.push_back(str(s_it))
				emit_target_log.call("  [盗む] %s から %s を盗んだ！" % [target_name, ", ".join(st_labels)])

			var learned_skills: Array = entry.get("learned_skills", [])
			if not learned_skills.is_empty():
				var lrn_labels := PackedStringArray()
				for l_sk in learned_skills:
					lrn_labels.push_back(str(l_sk))
				emit_target_log.call("  [ラーニング] %s は %s を覚えた！" % [actor_name, ", ".join(lrn_labels)])

			if entry.get("intimidated", false):
				emit_target_log.call("  [威嚇] %s は怯えて逃げ出した！" % target_name)

			if entry.get("captured", false):
				var cap_sk_name := str(entry.get("captured_skill_name", ""))
				if cap_sk_name.is_empty():
					emit_target_log.call("  [捕獲] %s を捕獲した！" % target_name)
				else:
					emit_target_log.call("  [捕獲] %s を捕獲した！（放つ: %s）" % [target_name, cap_sk_name])

			if entry.get("eaten", false):
				emit_target_log.call("  [食べる] %s を食べた！" % target_name)
				var eat_sk_name := str(entry.get("eaten_learned_skill_name", ""))
				if not eat_sk_name.is_empty():
					emit_target_log.call("  [習得] %s は %s を覚えた！" % [actor_name, eat_sk_name])

			if entry.get("morphed_to_item", false):
				var morph_name := str(entry.get("morphed_item_name", ""))
				emit_target_log.call("  [アイテム変化] %s は %s に変化した！" % [target_name, morph_name])

			var stolen_gold_amt: int = int(entry.get("stolen_gold", 0))
			if stolen_gold_amt > 0:
				emit_target_log.call("  [金奪取] %s は %s から %d %s を奪った！" % [actor_name, target_name, stolen_gold_amt, _get_currency_unit()])

			if entry.get("atb_reset", false):
				emit_target_log.call("  [ATB初期化] %s の ATBゲージが初期化された！" % target_name)

			var shield_red: int = int(entry.get("shield_reduced", 0))
			if shield_red > 0:
				if entry.get("shield_broken", false):
					var sb_st := str(entry.get("shield_break_status_name", ""))
					if sb_st.is_empty():
						emit_target_log.call("  [シールド破壊!] %s のシールドを破壊した！" % target_name)
					else:
						emit_target_log.call("  [シールド破壊!] %s のシールドを破壊し [%s] を付与した！" % [target_name, sb_st])
				else:
					emit_target_log.call("  [シールド] %s のシールドが %d 減少（残り %d）" % [target_name, shield_red, int(entry.get("shield_remaining", 0))])

			if entry.get("scanned", false):
				var sdata: Dictionary = entry.get("scan_data", {})
				scan_entries.append(sdata)
				emit_target_log.call(_format_scan_log_summary(sdata))
			elif entry.get("scan_failed", false):
				emit_target_log.call("  [みやぶる] %s には効かなかった！" % target_name)

			if entry.get("defeated", false):
				emit_target_log.call("  %s は倒れた！" % target_name)

		if not scan_entries.is_empty():
			scan_results_ready.emit(scan_entries)

		var self_removed: Array = result.get("self_removed_statuses", [])
		for rem_name in self_removed:
			battle_log_emitted.emit("  [自身] %s の [%s] が解除された！" % [actor_name, str(rem_name)])

		var self_applied: Array = result.get("self_applied_statuses", [])
		for st in self_applied:
			var st_turns: int = st.get("turns", 0)
			var turn_str := "永続" if st_turns < 0 else ("%dターン" % st_turns)
			battle_log_emitted.emit("  [自身] %s に [%s]（%s）が付与された！" % [actor_name, st.get("name", ""), turn_str])

		for smsg in result.get("status_messages", []):
			battle_log_emitted.emit("  %s" % str(smsg))

		var regen_hp: int = result.get("actor_regen_hp_delta", 0)
		var regen_mp: int = result.get("actor_regen_mp_delta", 0)
		var regen_tp: float = float(result.get("actor_regen_tp_delta", 0.0))
		if regen_hp > 0:
			battle_log_emitted.emit("  [自動回復] %s の HP が %d 回復！" % [actor_name, regen_hp])
		elif regen_hp < 0:
			battle_log_emitted.emit("  [継続ダメージ] %s は %d のダメージを受けた！" % [actor_name, -regen_hp])
		if regen_mp > 0:
			battle_log_emitted.emit("  [自動回復] %s の MP が %d 回復！" % [actor_name, regen_mp])
		elif regen_mp < 0:
			battle_log_emitted.emit("  [MP減少] %s の MP が %d 減少！" % [actor_name, -regen_mp])
		if regen_tp > 0.05:
			battle_log_emitted.emit("  [自動回復] %s の TP が %.1f 回復！" % [actor_name, regen_tp])
		elif regen_tp < -0.05:
			battle_log_emitted.emit("  [TP減少] %s の TP が %.1f 減少！" % [actor_name, -regen_tp])

		var field_name := str(result.get("applied_battle_field_name", ""))
		if not field_name.is_empty():
			var field_turns := int(result.get("applied_battle_field_turns", 0))
			var ft_str := "永続" if field_turns < 0 else ("%dターン" % field_turns)
			battle_log_emitted.emit("  [戦闘フィールド] 戦場が [%s]（%s）に変化した！" % [field_name, ft_str])

		if bool(result.get("react_triggered", false)):
			var react_reason := str(result.get("react_reason", ""))
			battle_log_emitted.emit("  [再行動!] %s は %s により再び行動できる！" % [actor_name, react_reason])

		var remaining_actions: int = result.get("remaining_actions", 0)
		if remaining_actions > 0:
			battle_log_emitted.emit("  [連続行動!] %s はさらに続けて行動できる（残り %d 回）" % [actor_name, remaining_actions])

		var expired: Array = result.get("expired_modifiers", [])
		for expired_name in expired:
			battle_log_emitted.emit("  %s の [%s] の効果が切れた。" % [actor_name, str(expired_name)])

		if bool(result.get("enemy_full_heal_triggered", false)):
			var fh_amt: int = int(result.get("enemy_full_heal_amount", 0))
			battle_log_emitted.emit("  [自動全回復!] %s の HP が全回復した！（+%d）" % [actor_name, fh_amt])
		elif bool(result.get("enemy_full_heal_blocked", false)):
			battle_log_emitted.emit("  [全回復阻止!] %s の HP自動全回復を阻止した！" % actor_name)

	_is_inside_action_execution = false
	var ko_batch := _pending_action_kos.duplicate()
	_pending_action_kos.clear()

	var need_trailing_refresh := true
	if result.get("succeeded", false):
		if wait_frames > 0:
			# アニメーション再生中は行動前の HP/MP/TP/状態ゲージを維持する
			if not _pre_action_ui_snapshots.is_empty():
				_held_ui_snapshots = _pre_action_ui_snapshots.duplicate(true)
			_pending_action_followups.append({
				"remaining_sec": float(wait_frames) / ANIM_WAIT_FPS,
				"logs": delayed_logs,
				"result": result,
				"kos": ko_batch,
			})
		else:
			# アニメーション待機なしでも「UI更新 → SE・ポップアップ → 撃破演出」の順を守る
			_held_ui_snapshots.clear()
			battle_ui_refresh_requested.emit()
			_play_action_result_ses(result)
			action_popup_ready.emit(result)
			_flush_ko_batch(ko_batch)
			need_trailing_refresh = false
	else:
		_held_ui_snapshots.clear()
		_flush_ko_batch(ko_batch)

	_pre_action_ui_snapshots.clear()
	action_executed_notified.emit(result)
	if need_trailing_refresh:
		battle_ui_refresh_requested.emit()

	# 演出自動完了が無効な場合はアニメセットウェイト＋撃破エフェクト完了まで待ってから C++ コアへ通知
	if not battle_manager.auto_finish_presentation:
		var anim_wait := float(wait_frames) / ANIM_WAIT_FPS
		var ko_wait := compute_action_ko_effect_wait_sec(result, ko_batch)
		var pres_wait := maxf(fallback_presentation_duration, anim_wait + ko_wait)
		if pres_wait > 0.0:
			await get_tree().create_timer(pres_wait).timeout
		finish_presentation()


## 行動で撃破された敵の撃破エフェクト（通常・ボス撃破）が最後まで完了するまでの待機秒数を算出する
func compute_action_ko_effect_wait_sec(result: Dictionary, ko_batch: Array = []) -> float:
	var max_wait := 0.0
	var seen_ids: Dictionary = {}

	for entry in ko_batch:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var ed := entry as Dictionary
		var bid: int = int(ed.get("battler_id", -1))
		if bid < 0 or seen_ids.has(bid):
			continue
		seen_ids[bid] = true
		var st: BattlerState = ed.get("state", null) as BattlerState
		if st == null and battle_manager != null:
			st = battle_manager.get_battler_state(bid)
		max_wait = maxf(max_wait, _get_ko_effect_wait_for_state(st))

	if bool(result.get("succeeded", false)):
		for raw_t in result.get("targets", []):
			if typeof(raw_t) != TYPE_DICTIONARY:
				continue
			var td := raw_t as Dictionary
			if not bool(td.get("defeated", false)):
				continue
			var bid: int = int(td.get("target_id", -1))
			if bid < 0 or seen_ids.has(bid):
				continue
			seen_ids[bid] = true
			var st: BattlerState = battle_manager.get_battler_state(bid) if battle_manager != null else null
			max_wait = maxf(max_wait, _get_ko_effect_wait_for_state(st))
	return max_wait


func _get_ko_effect_wait_for_state(st: BattlerState) -> float:
	if st == null or st.get_team() != BattleManager.BATTLE_TEAM_ENEMY or st.is_escaped():
		return 0.0
	var src: BattlerData = st.get_source_data()
	var eff: int = src.defeat_effect if src != null else BattlerData.DEFEAT_EFFECT_NORMAL
	if eff == BattlerData.DEFEAT_EFFECT_NORMAL:
		return DEFEAT_NORMAL_FLASH_SEC + DEFEAT_NORMAL_FADE_SEC
	if eff == BattlerData.DEFEAT_EFFECT_BOSS:
		return DEFEAT_BOSS_FLASH_SEC + DEFEAT_BOSS_COLLAPSE_SEC
	return 0.0


static func resolve_cutin_texture(battler_data: BattlerData, face_db: FaceGraphicDatabase = null) -> Texture2D:
	if battler_data == null:
		return null
	var cpath := battler_data.cutin_graphic_path.strip_edges()
	if not cpath.is_empty():
		var ctex := DatabaseStorage.resolve_graphics_subdir_texture(cpath, "charapic")
		if ctex != null:
			return ctex
	# フォールバック：味方は「顔画像バトル」設定、敵は「敵画像」
	if battler_data.is_ally:
		return FaceGraphicHelper.resolve_ally_face_texture(battler_data, true, face_db)
	return EnemyGraphicHelper.load_enemy_texture(battler_data.enemy_graphic_path)


func _on_chain_battle_triggered(chain_info: Dictionary) -> void:
	var next_tid := str(chain_info.get("next_troop_id", "")).strip_edges()
	var chain_num := int(chain_info.get("chain_count", 1))
	var next_name := next_tid
	if battle_manager != null and battle_manager.enemy_troop_database != null and not next_tid.is_empty():
		next_name = battle_manager.enemy_troop_database.get_troop_display_name(next_tid)
	battle_log_emitted.emit("========== 連戦 %d戦目：%s が現れた！ ==========" % [chain_num, next_name])
	if chain_battle_requested.get_connections().is_empty():
		if battle_manager != null and not next_tid.is_empty():
			battle_manager.proceed_to_chain_battle(next_tid)
			battle_ui_refresh_requested.emit()
		return
	chain_battle_requested.emit(chain_info)


func _on_chain_battle_ended(chain_end_common_event_id: String) -> void:
	chain_battle_ended_notified.emit(chain_end_common_event_id)


func _on_battler_status_changed(_battler_id: int, _state: BattlerState) -> void:
	battle_ui_refresh_requested.emit()


func _on_atb_updated(battler_ids: PackedInt32Array, gauges: PackedFloat64Array) -> void:
	atb_bars_updated.emit(battler_ids, gauges)


func _on_experience_awarded(summary: Dictionary) -> void:
	var total_exp: int = summary.get("total_exp", 0)
	var total_gold: int = summary.get("total_gold", 0)
	var recovered_gold: int = summary.get("recovered_gold", 0)
	var loot_items: Dictionary = summary.get("loot_items", {})
	var loot_equipments: Dictionary = summary.get("loot_equipments", {})
	if total_exp > 0:
		reward_exp_earned.emit(total_exp)
	if total_gold > 0:
		reward_gold_earned.emit(total_gold)
	if not loot_items.is_empty() or not loot_equipments.is_empty():
		reward_loot_earned.emit(loot_items, loot_equipments)
	var cur_unit := _get_currency_unit()
	if recovered_gold > 0:
		battle_log_emitted.emit("[奪還] 奪われていた %d %s を取り返した！" % [recovered_gold, cur_unit])
	var ko_exp: int = int(summary.get("ko_exp", 0))
	if total_exp > 0 or total_gold > 0:
		if ko_exp > 0:
			battle_log_emitted.emit("[報酬] 生存味方は %d EXP（戦闘不能: %d EXP）と %d %s を獲得した！" % [total_exp, ko_exp, total_gold, cur_unit])
		else:
			battle_log_emitted.emit("[報酬] 生存味方は %d EXP と %d %s を獲得した！" % [total_exp, total_gold, cur_unit])
	var loot_entries: Array = summary.get("loot_display_entries", [])
	if not loot_entries.is_empty():
		var parts := PackedStringArray()
		for row in loot_entries:
			if typeof(row) != TYPE_DICTIONARY:
				continue
			var lname := str(row.get("name", ""))
			var lcnt := int(row.get("count", 0))
			if lcnt > 1:
				parts.push_back("%s×%d" % [lname, lcnt])
			elif lcnt == 1:
				parts.push_back(lname)
		if not parts.is_empty():
			battle_log_emitted.emit("[獲得品] %s を手に入れた！" % ", ".join(parts))
	var level_ups: Array = summary.get("level_ups", [])
	for lv_info in level_ups:
		battle_log_emitted.emit("  [LEVEL UP!] %s は Lv.%d に上がった！" % [lv_info.get("display_name", ""), lv_info.get("new_level", 1)])
	if not level_ups.is_empty():
		var sys_db := _get_system_db()
		if sys_db != null:
			_play_battle_se_id(sys_db.level_up_se_id)
			if not defer_level_up_me_to_victory_sequence:
				AudioManager.play_system_level_up_me(sys_db, me_db_override)
		level_ups_awarded.emit(level_ups)


func _get_system_db() -> GameSystemDatabase:
	if battle_manager != null and battle_manager.game_system_database != null:
		return battle_manager.game_system_database
	return DatabaseStorage.load_database(DatabaseStorage.SYSTEM_DB_FILE) as GameSystemDatabase


func _play_battle_se_id(se_id: String) -> bool:
	var aid := se_id.strip_edges()
	if aid.is_empty() or aid == AudioManager.NONE_AUDIO_ID:
		return false
	return AudioManager.play_se(aid, se_db_override)


func _play_action_result_ses(result: Dictionary) -> void:
	var sys_db := _get_system_db()
	if sys_db == null or not bool(result.get("succeeded", false)):
		return

	var played_ids: Dictionary = {}
	var play_once := func(se_id: String) -> void:
		var aid := se_id.strip_edges()
		if aid.is_empty() or aid == AudioManager.NONE_AUDIO_ID or played_ids.has(aid):
			return
		played_ids[aid] = true
		_play_battle_se_id(aid)

	if bool(result.get("actor_escaped", false)):
		play_once.call(sys_db.escape_se_id)

	var damage_type: int = int(result.get("damage_type", -1))
	var action_type: int = int(result.get("action_type", -1))
	var targets: Array = result.get("targets", [])
	for raw_entry in targets:
		if typeof(raw_entry) != TYPE_DICTIONARY:
			continue
		var entry := raw_entry as Dictionary
		if bool(entry.get("is_skill_reflected", false)):
			play_once.call(AudioManager.resolve_reflect_se_id(sys_db, damage_type, action_type))

		if bool(entry.get("is_missed", false)) or bool(entry.get("is_evaded", false)):
			play_once.call(sys_db.skill_miss_se_id)
			continue

		if (bool(entry.get("is_guarded", false)) or bool(entry.get("is_passive_guard", false))) and action_type != BattleAction.ACTION_TYPE_GUARD:
			play_once.call(AudioManager.resolve_guard_se_id(sys_db, str(entry.get("guard_se_override_id", ""))))

		if bool(entry.get("is_element_damage_evaluated", false)) and not bool(entry.get("is_original_heal", false)) and not bool(entry.get("invincible_blocked", false)):
			var elem_mult: float = float(entry.get("element_multiplier", 1.0))
			play_once.call(AudioManager.resolve_element_affinity_se_id(sys_db, elem_mult, false))

		var target_id: int = int(entry.get("target_id", -1))
		var target_state: BattlerState = battle_manager.get_battler_state(target_id) if battle_manager != null else null
		var is_enemy_target := (target_state != null and target_state.get_team() == BattleManager.BATTLE_TEAM_ENEMY)
		var is_ally_target := (target_state != null and target_state.get_team() == BattleManager.BATTLE_TEAM_PLAYER)
		var hp_delta: int = int(entry.get("hp_delta", 0))
		var raw_hp_delta: int = int(entry.get("raw_hp_delta", 0))
		var disp_hp_delta: int = raw_hp_delta if raw_hp_delta != 0 else hp_delta
		var mp_delta: int = int(entry.get("mp_delta", 0))
		var tp_dmg_delta: float = float(entry.get("tp_damage_delta", 0.0))
		if bool(entry.get("is_original_heal", false)) and (disp_hp_delta > 0 or mp_delta > 0 or tp_dmg_delta > 0.0 or bool(entry.get("revived", false))):
			play_once.call(sys_db.heal_se_id)
		if disp_hp_delta < 0:
			if is_enemy_target:
				play_once.call(sys_db.enemy_damage_se_id)
			elif is_ally_target:
				play_once.call(sys_db.ally_damage_se_id)
		if bool(entry.get("is_critical", false)):
			if is_enemy_target:
				play_once.call(sys_db.enemy_critical_se_id)
			elif is_ally_target:
				play_once.call(sys_db.ally_critical_se_id)


func _get_currency_unit() -> String:
	if battle_manager != null and battle_manager.game_system_database != null:
		var u := battle_manager.game_system_database.currency_unit.strip_edges()
		if not u.is_empty():
			return u
	return "G"


func _on_battle_ended(result_state: int) -> void:
	_cutin_seq_id += 1
	if _waiting_for_cutin:
		notify_cutin_finished()
	_is_inside_action_execution = false
	if _pending_action_followups.is_empty():
		_held_ui_snapshots.clear()
		_pre_action_ui_snapshots.clear()
	if not _pending_action_kos.is_empty():
		var stray_kos := _pending_action_kos.duplicate()
		_pending_action_kos.clear()
		_flush_ko_batch(stray_kos)
	if result_state == BattleManager.BATTLE_STATE_VICTORY:
		battle_log_emitted.emit("========== 戦闘に勝利した！ ==========")
	elif result_state == BattleManager.BATTLE_STATE_ESCAPED:
		var sys_db := _get_system_db()
		if sys_db != null:
			_play_battle_se_id(sys_db.escape_se_id)
		battle_log_emitted.emit("========== 戦闘から逃げ出した！ ==========")
	elif result_state == BattleManager.BATTLE_STATE_DRAW:
		battle_log_emitted.emit("========== 相打ち（引き分け）になった…… ==========")
	elif result_state == BattleManager.BATTLE_STATE_ABORTED:
		battle_log_emitted.emit("========== 戦闘が中断された！ ==========")
	else:
		battle_log_emitted.emit("========== 全滅してしまった…… ==========")
	battle_ui_refresh_requested.emit()
	battle_finished.emit(result_state)


func _format_scan_log_summary(sdata: Dictionary) -> String:
	var dname := str(sdata.get("display_name", "敵"))
	var hp := int(sdata.get("current_hp", 0))
	var mhp := int(sdata.get("max_hp", 0))
	var weak_parts := PackedStringArray()
	var res_parts := PackedStringArray()
	for row in sdata.get("element_resistances", []):
		if typeof(row) != TYPE_DICTIONARY:
			continue
		var ename := str(row.get("name", ""))
		var mult := float(row.get("damage_multiplier", 1.0))
		if mult > 1.01:
			weak_parts.push_back("%s(%.0f%%)" % [ename, mult * 100.0])
		elif mult < 0.0:
			res_parts.push_back("%s(吸収)" % ename)
		elif is_zero_approx(mult):
			res_parts.push_back("%s(無効)" % ename)
		elif mult < 0.99:
			res_parts.push_back("%s(%.0f%%)" % [ename, mult * 100.0])
	var detail_parts := PackedStringArray()
	detail_parts.push_back("HP %d/%d" % [hp, mhp])
	if not weak_parts.is_empty():
		detail_parts.push_back("弱点:" + ", ".join(weak_parts))
	if not res_parts.is_empty():
		detail_parts.push_back("耐性:" + ", ".join(res_parts))
	return "  [みやぶる] %s (%s)" % [dname, " / ".join(detail_parts)]
