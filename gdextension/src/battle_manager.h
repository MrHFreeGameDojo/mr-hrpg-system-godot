#ifndef HRPG_BATTLE_MANAGER_H
#define HRPG_BATTLE_MANAGER_H

#include <cstdint>
#include <deque>
#include <memory>
#include <unordered_map>
#include <vector>

#include <godot_cpp/classes/node.hpp>
#include <godot_cpp/classes/ref.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_float64_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <godot_cpp/variant/packed_string_array.hpp>
#include <godot_cpp/variant/typed_array.hpp>

#include "animation_database.h"
#include "battle_action.h"
#include "battle_calculator.h"
#include "battle_difficulty_database.h"
#include "battle_timeline.h"
#include "battle_types.h"
#include "battler_data.h"
#include "battler_database.h"
#include "battler_state.h"
#include "condition_database.h"
#include "element_database.h"
#include "enemy_action_pattern.h"
#include "enemy_troop_database.h"
#include "equipment_database.h"
#include "game_system_database.h"
#include "icon_set_database.h"
#include "skill_database.h"
#include "status_effect_database.h"

namespace hrpg {

// 戦闘全体のステートマシンおよび進行を統括する Node クラス。
// ターン制 / ATB を battle_mode プロパティで切り替え可能とし、
// 画面表示・入力UI・アニメーション演出とは Signal / メソッド経由で疎結合に連携する。
class BattleManager : public godot::Node {
	GDCLASS(BattleManager, godot::Node)

private:
	int32_t battle_mode = BATTLE_MODE_TURN_BASED;
	int32_t current_state = BATTLE_STATE_IDLE;
	int32_t turn_number = 0;

	double atb_speed_scale = 1.0;
	bool atb_wait_during_input = true;
	bool auto_finish_presentation = false;
	bool can_escape = true;
	double escape_success_rate = 1.0;
	bool escape_affected_by_enemy_level = false;
	int32_t preemptive_mode = PREEMPTIVE_MODE_NONE;
	int32_t battle_initiative_result = INITIATIVE_NORMAL;
	bool surprise_escape_locked = false;
	bool is_test_battle = false;
	int32_t max_enemy_count = EnemyTroopData::MAX_TROOP_ENEMIES;
	int32_t ally_level_cap = 0; // 0=上限なし, 1..999=味方レベル上限
	int32_t enemy_level_cap = 0; // 0=上限なし, 1..999=敵動的レベル上限
	int32_t troop_victory_condition = TROOP_VICTORY_ALL_ENEMIES;
	godot::PackedInt32Array troop_victory_target_slots;
	int32_t troop_turn_limit_result = TROOP_TURN_RESULT_VICTORY;
	int32_t troop_turn_limit_turns = 0;
	godot::Ref<StatusEffectData> active_battle_field_status;
	int32_t active_battle_field_turns = 0;
	int32_t actor_react_count_this_turn = 0;
	bool actor_performed_real_action_this_turn = false;
	int32_t atb_turn_action_counter = 0;
	godot::PackedInt32Array pending_enemy_level_override_fixed;
	godot::PackedStringArray pending_enemy_level_override_var_keys;

	// パーティ所持金・所持アイテム・ランタイムフラグ/変数連携（味方スキル消費・フラグ条件評価用）
	bool enforce_party_resources = false;
	int32_t party_gold = 0;
	godot::Dictionary party_inventory;
	godot::Dictionary party_equipments;
	godot::Dictionary runtime_flags;
	godot::Dictionary runtime_int_vars;
	godot::Dictionary runtime_float_vars;

	// 戦闘中にスキル等で蓄積される経験値・金額・ドロップ獲得率操作（基準値 0.0、倍率 = 1.0 + 値）
	double battle_exp_rate_modifier = 0.0;
	double battle_gold_rate_modifier = 0.0;
	double battle_drop_rate_modifier = 0.0;

	// イベントコマンド「バトルの実行」から指定される報酬倍率（乗算、基準値 1.0 = 100%）
	double event_exp_rate_multiplier = 1.0;
	double event_gold_rate_multiplier = 1.0;
	double event_drop_rate_multiplier = 1.0;

	// 戦闘中に盗む・アイテム変化で仮獲得したアイテム・装備（勝利時のみ確定、逃走・敗北時は破棄）
	godot::Dictionary pending_loot_items;
	godot::Dictionary pending_loot_equipments;

	// 仲間呼びタグごとの召喚済み回数（現ウェーブ内・タグ無しは "" キー）
	std::unordered_map<std::string, int32_t> summon_count_by_tag;

	// 仲間呼びによるスロット上書きで置換・消滅した戦闘不能敵（勝利時の報酬・ドロップ精算のみ保持し、蘇生・対象選択からは完全除外）
	std::vector<godot::Ref<BattlerState>> overwritten_defeated_enemies;

	// 敵グループ連戦管理＆連戦報酬のまとめ蓄積バッファ
	static constexpr int32_t MAX_CHAIN_BATTLES = 100;
	godot::String current_troop_id;
	int32_t chain_battle_count = 0;
	godot::Dictionary pending_chain_info;
	godot::String last_chain_end_common_event_id;
	int32_t accumulated_base_exp = 0;
	int32_t accumulated_base_gold = 0;
	int32_t accumulated_recovered_gold = 0;
	godot::Dictionary accumulated_loot_items;
	godot::Dictionary accumulated_loot_equipments;

	// ものまね用の行動履歴（戦闘全体の直前行動 ＆ バトラーごとの最終行動）
	struct MimicActionRecord {
		godot::Ref<BattleAction> action;
		bool valid = false;
	};
	MimicActionRecord last_mimicable_action_global;
	std::unordered_map<int32_t, MimicActionRecord> last_mimicable_action_by_battler;

	// 発動予約スキルキュー（指定ターン数経過後に自動発動）
	struct ReservedSkillEntry {
		int32_t actor_id = -1;
		godot::String skill_id;
		godot::PackedInt32Array target_ids;
		int32_t remaining_turns = 0;
	};
	std::vector<ReservedSkillEntry> reserved_skills;

	// イベントコマンド「戦闘行動の強制」用の割り込みキュー＆ラストターゲット履歴
	struct ForcedActionEntry {
		int32_t actor_id = -1;
		int32_t action_kind = EnemyActionPattern::ENEMY_ACTION_ATTACK;
		godot::String skill_id;
		int32_t target_mode = 0; // 0: last_target, 1: random, 2: index
		int32_t target_team = -1; // -1: 自動, 0: 味方, 1: 敵
		int32_t target_index_1based = 1;
		// 敵専用：仲間を呼ぶパラメータ（EnemyActionPattern と同一仕様）
		godot::String summon_battler_id;
		double summon_exp_reduction_rate = 0.0;
		double summon_gold_reduction_rate = 0.0;
		bool summon_disable_drop = false;
		bool summon_disable_steal = false;
		bool summon_disable_item_morph = false;
		// 敵専用：変身パラメータ（EnemyActionPattern と同一仕様）
		godot::String transform_battler_id;
		int32_t transform_hp_mp_mode = EnemyActionPattern::TRANSFORM_KEEP_VALUE;
	};
	std::deque<ForcedActionEntry> forced_action_queue;
	bool is_executing_forced_action = false;
	int32_t saved_active_actor_id = -1;
	int32_t saved_remaining_actions = 0;
	int32_t saved_action_ordinal = 1;
	std::unordered_map<int32_t, int32_t> last_target_id_by_battler;
	int32_t last_target_id_global = -1;

	// 追撃・武器依存追撃・将来のカウンター／ジャマー等で共通利用するネスト上限カウンタ
	ActionChainGuard action_chain_guard;
	// ジャマーの連鎖（無限ループ）防止フラグ
	bool is_executing_jammer = false;

	// アクティブなかばう効果
	struct ActiveCoverEffect {
		int32_t protector_id = -1;
		int32_t protected_id = -1;
		int32_t remaining_turns = 1;
		bool just_applied = false;
		godot::String hp_condition_id;
		double min_hp_rate = 0.0;
		int32_t damage_reduction = 0;
	};
	std::vector<ActiveCoverEffect> active_covers;

	godot::Ref<SkillDatabase> skill_database;
	godot::Ref<BattlerDatabase> battler_database;
	godot::Ref<ElementDatabase> element_database;
	godot::Ref<StatusEffectDatabase> status_effect_database;
	godot::Ref<GameSystemDatabase> game_system_database;
	godot::Ref<ConditionDatabase> condition_database;
	godot::Ref<TagConditionDatabase> tag_condition_database;
	godot::Ref<EquipmentDatabase> equipment_database;
	godot::Ref<EquipmentSlotDatabase> equipment_slot_database;
	godot::Ref<EnemyTroopDatabase> enemy_troop_database;
	godot::Ref<BattleDifficultyDatabase> battle_difficulty_database;
	godot::String current_difficulty_id;
	godot::Ref<IconSetDatabase> icon_set_database;
	godot::Ref<AnimationSetDatabase> animation_set_database;
	godot::Ref<AnimationPartDatabase> animation_part_database;

	std::vector<godot::Ref<BattlerState>> battlers;
	std::unique_ptr<IBattleTimeline> timeline;
	BattleCalculator calculator;

	int32_t active_actor_id = -1;
	int32_t remaining_actions_for_actor = 0;
	int32_t current_actor_action_ordinal = 1;
	int32_t next_instance_id_seq = 1;
	int32_t pending_restricted_mode = ACTION_RESTRICTION_NONE;
	godot::Ref<BattleAction> pending_action;
	bool event_paused = false;
	bool pre_action_notified = false;
	std::unordered_map<int32_t, bool> last_known_alive_by_battler;

	void change_state(int32_t p_new_state);
	void reset_alive_tracking();
	void refresh_alive_tracking_and_emit_ko();
	void rebuild_timeline();
	void apply_formations_to_battlers();
	void sync_shared_levels_in_battle();
	godot::TypedArray<SkillData> resolve_skills_for_battler(
			const godot::Ref<BattlerData> &p_data,
			int32_t p_level = 1,
			const godot::PackedStringArray &p_extra_skill_ids = godot::PackedStringArray(),
			const godot::PackedStringArray &p_forgotten_skill_ids = godot::PackedStringArray()) const;
	void apply_initial_equipment_and_auto_statuses(const godot::Ref<BattlerState> &p_state, const godot::Ref<BattlerData> &p_data);
	int32_t resolve_enemy_spawn_level(
			const godot::Ref<BattlerData> &p_data,
			int32_t p_fixed_override,
			const godot::String &p_var_key_override) const;
	void apply_battle_start_statuses_and_cooldowns(const godot::Ref<BattlerState> &p_state);
	void apply_battle_end_status_removals();
	void evaluate_and_apply_battle_initiative();
	void notify_battler_atb_reset(int32_t p_battler_id);
	godot::Dictionary build_scan_data_for_battler(const godot::Ref<BattlerState> &p_target) const;
	void rebuild_battler_resolved_skills(const godot::Ref<BattlerState> &p_state, bool p_refill = false) const;
	void finalize_temp_learned_skills_on_battle_end();
	void record_mimicable_action(const godot::Ref<BattlerState> &p_actor, const godot::Ref<BattleAction> &p_action);
	godot::Ref<BattleAction> clone_action_for_derived_cast(
			const godot::Ref<BattleAction> &p_template,
			const godot::Ref<BattlerState> &p_actor,
			const godot::Ref<BattleAction> &p_cost_source,
			const godot::PackedInt32Array &p_preferred_targets) const;
	godot::String resolve_loot_display_name(int32_t p_reward_kind, const godot::String &p_target_id) const;
	void add_pending_loot(int32_t p_reward_kind, const godot::String &p_target_id, int32_t p_count);
	void apply_special_skill_effects(
			const godot::Ref<BattlerState> &p_actor,
			const godot::Ref<BattleAction> &p_action,
			ActionExecutionResult &r_exec_result);
	void roll_victory_drops(
			godot::Dictionary &r_loot_items,
			godot::Dictionary &r_loot_equipments,
			godot::Array &r_loot_display_entries);
	godot::String apply_cover_effect_from_action(
			const godot::Ref<BattlerState> &p_actor,
			const godot::Ref<BattleAction> &p_action,
			const std::vector<godot::Ref<BattlerState>> &p_targets);
	godot::Ref<BattlerState> resolve_cover_for_target(
			const godot::Ref<BattlerState> &p_orig_target,
			int32_t &r_damage_reduction) const;
	void tick_covers_on_actor_turn_end(int32_t p_actor_id);
	void finish_actor_turn(const godot::Ref<BattlerState> &p_actor, ActionExecutionResult &r_exec_result);
	void emit_action_result_signals(
			const godot::Ref<BattlerState> &p_actor,
			const ActionExecutionResult &p_exec_result,
			const godot::Ref<BattlerState> &p_summoned = godot::Ref<BattlerState>());
	void register_reserved_skill_if_needed(
			const godot::Ref<BattlerState> &p_actor,
			const godot::Ref<BattleAction> &p_action);
	bool process_followup_queue(
			const godot::Ref<BattlerState> &p_actor,
			const godot::Ref<BattleAction> &p_initial_action,
			const std::vector<godot::Ref<BattlerState>> &p_initial_targets,
			ActionExecutionResult &r_initial_result);
	bool matches_jammer_element_filter(
			const godot::Ref<JammerEntry> &p_jammer,
			const godot::Ref<BattlerState> &p_orig_actor,
			const godot::Ref<BattleAction> &p_orig_action) const;
	bool evaluate_jammer_condition(
			const godot::Ref<JammerEntry> &p_jammer,
			const godot::Ref<BattlerState> &p_owner,
			const godot::Ref<SkillData> &p_jammer_skill) const;
	void apply_jammer_self_effects(
			const godot::Ref<BattlerState> &p_owner,
			const godot::Ref<JammerEntry> &p_jammer,
			ActionExecutionResult &r_res);
	bool execute_jammer_action(
			const godot::Ref<BattlerState> &p_owner,
			const godot::Ref<JammerEntry> &p_jammer,
			const godot::PackedInt32Array &p_target_ids,
			const godot::Ref<BattlerState> &p_subject,
			bool p_is_interrupt,
			bool &r_party_escaped,
			bool p_pattern_a = false,
			bool p_force_fixed_enemy_targets = false,
			bool p_allow_dead_owner = false);
	bool process_timing_jammers(int32_t p_trigger_type);
	bool process_interrupt_jammers(
			const godot::Ref<BattlerState> &p_orig_actor,
			const godot::Ref<BattleAction> &p_orig_action,
			const std::vector<godot::Ref<BattlerState>> &p_orig_targets,
			bool &r_party_escaped);
	bool process_post_action_jammers(
			const godot::Ref<BattlerState> &p_orig_actor,
			const godot::Ref<BattleAction> &p_orig_action,
			const std::vector<godot::Ref<BattlerState>> &p_orig_targets,
			const ActionExecutionResult &p_orig_result);
	void process_reserved_skills_on_turn_start();
	void reset_event_battle_queues();
	godot::Ref<BattlerState> find_battler_by_team_and_index(
			int32_t p_team,
			int32_t p_index_1based,
			bool p_alive_only = true) const;
	godot::PackedInt32Array resolve_forced_action_target_ids(
			const godot::Ref<BattlerState> &p_actor,
			int32_t p_target_scope,
			const ForcedActionEntry &p_entry);
	bool try_pop_and_start_forced_action();
	void restore_after_forced_action();
	int32_t find_first_free_enemy_troop_slot() const;
	godot::Ref<BattlerState> find_battler_internal(int32_t p_battler_id) const;
	int32_t resolve_effective_scope(
			const godot::Ref<BattlerState> &p_actor,
			const godot::Ref<BattleAction> &p_action,
			bool &r_aoe_expanded) const;
	std::vector<godot::Ref<BattlerState>> resolve_targets(
			const godot::Ref<BattlerState> &p_actor,
			const godot::Ref<BattleAction> &p_action,
			int32_t p_effective_scope) const;
	bool try_begin_restricted_action(const godot::Ref<BattlerState> &p_actor);

	void handle_turn_start();
	void handle_timeline_tick(double p_delta);
	void handle_wait_for_command(double p_delta);
	void handle_execute_action();
	void handle_check_battle_end();
	void handle_round_end();
	void accumulate_current_wave_rewards();
	void clear_chain_reward_buffers();
	bool can_summon_enemy_data(const godot::Ref<BattlerData> &p_summon_data) const;
	void remove_ko_enemies_in_slot_for_overwrite(int32_t p_slot_index);
	void finalize_victory();
	void finalize_battle_end_state(int32_t p_end_state);
	void apply_battle_field_from_action(const godot::Ref<BattleAction> &p_action, ActionExecutionResult &r_exec_result);
	void tick_battle_field_on_turn_end();
	void sync_battle_field_to_all_battlers();

	void emit_atb_update();
	godot::Dictionary convert_execution_result_to_dict(const ActionExecutionResult &p_result) const;
	bool has_alive_battler_in_team(int32_t p_team) const;
	bool is_player_defeated() const;
	bool is_enemy_defeated() const;
	int32_t count_alive_enemies() const;
	double get_player_party_average_level() const;
	double get_enemy_party_average_level() const;
	bool evaluate_enemy_action_condition(
			const godot::Ref<BattlerState> &p_actor,
			const godot::Ref<EnemyActionCondition> &p_cond) const;
	bool evaluate_enemy_pattern_conditions(
			const godot::Ref<BattlerState> &p_actor,
			const godot::Ref<EnemyActionPattern> &p_pattern) const;
	godot::PackedInt32Array resolve_enemy_pattern_targets(
			const godot::Ref<BattlerState> &p_actor,
			const godot::Ref<EnemyActionPattern> &p_pattern,
			const godot::Ref<SkillData> &p_skill,
			bool &r_target_valid);
	godot::Ref<BattleAction> build_enemy_action_from_pattern(
			const godot::Ref<BattlerState> &p_actor,
			const godot::Ref<EnemyActionPattern> &p_pattern,
			bool &r_executable);

protected:
	static void _bind_methods();

public:
	BattleManager();
	~BattleManager() override = default;

	void _process(double p_delta) override;

	// 設定プロパティ
	void set_battle_mode(int32_t p_mode);
	int32_t get_battle_mode() const;

	void set_atb_speed_scale(double p_scale);
	double get_atb_speed_scale() const;

	void set_atb_wait_during_input(bool p_wait);
	bool get_atb_wait_during_input() const;

	void set_auto_finish_presentation(bool p_auto);
	bool get_auto_finish_presentation() const;

	void set_event_paused(bool p_paused);
	bool is_event_paused() const;

	void set_can_escape(bool p_can_escape);
	bool get_can_escape() const;

	void set_escape_success_rate(double p_rate);
	double get_escape_success_rate() const;

	void set_escape_affected_by_enemy_level(bool p_affected);
	bool get_escape_affected_by_enemy_level() const;

	double get_effective_escape_rate() const;
	bool is_escape_allowed() const;
	bool is_preemptive_first_turn_guaranteed_escape() const;

	void set_preemptive_mode(int32_t p_mode);
	int32_t get_preemptive_mode() const;
	int32_t get_battle_initiative_result() const;
	bool is_surprise_escape_locked() const;
	double get_effective_preemptive_rate() const;
	double get_effective_surprise_rate() const;

	void set_is_test_battle(bool p_is_test);
	bool get_is_test_battle() const;

	void set_max_enemy_count(int32_t p_count);
	int32_t get_max_enemy_count() const;
	void set_ally_level_cap(int32_t p_cap);
	int32_t get_ally_level_cap() const;
	void set_enemy_level_cap(int32_t p_cap);
	int32_t get_enemy_level_cap() const;
	void set_enemy_spawn_level_overrides(
			const godot::PackedInt32Array &p_fixed_levels,
			const godot::PackedStringArray &p_var_keys);
	void clear_enemy_spawn_level_overrides();
	void set_enemy_troop_slot_indices(const godot::PackedInt32Array &p_slot_indices);
	void refresh_formations();
	void update_dynamic_back_rows();
	int32_t get_front_row_for_team(int32_t p_team) const;
	void set_troop_battle_rules(
			int32_t p_victory_condition,
			const godot::PackedInt32Array &p_victory_target_slots,
			int32_t p_turn_limit_result,
			int32_t p_turn_limit_turns);
	void clear_troop_battle_rules();
	int32_t get_troop_victory_condition() const;
	godot::PackedInt32Array get_troop_victory_target_slots() const;
	int32_t get_troop_turn_limit_result() const;
	int32_t get_troop_turn_limit_turns() const;
	void set_current_troop_id(const godot::String &p_troop_id);
	godot::String get_current_troop_id() const;
	int32_t get_chain_battle_count() const;
	bool has_pending_chain_battle() const;
	godot::Dictionary get_pending_chain_info() const;
	bool proceed_to_chain_battle(const godot::String &p_next_troop_id);
	int32_t get_summon_count_for_tag(const godot::String &p_tag) const;
	bool can_summon_battler_id(const godot::String &p_battler_id) const;
	godot::Ref<StatusEffectData> get_active_battle_field_status() const;
	godot::String get_active_battle_field_id() const;
	godot::String get_active_battle_field_name() const;
	int32_t get_active_battle_field_turns() const;
	void set_battle_field_by_event(const godot::Ref<StatusEffectData> &p_status, int32_t p_turns = -1);
	void clear_battle_field();

	double get_battle_exp_rate_modifier() const;
	double get_battle_gold_rate_modifier() const;
	double get_battle_drop_rate_modifier() const;
	void set_event_reward_rate_multipliers(double p_exp_mult, double p_gold_mult, double p_drop_mult);
	double get_event_exp_rate_multiplier() const;
	double get_event_gold_rate_multiplier() const;
	double get_event_drop_rate_multiplier() const;
	godot::Dictionary get_pending_loot_items() const;
	godot::Dictionary get_pending_loot_equipments() const;
	godot::Array get_reserved_skills() const;
	int32_t get_action_chain_depth() const;
	int32_t get_max_action_chain_depth() const;

	void process_status_end_timing_for_all(int32_t p_end_timing);
	void process_status_end_timing_for_battler(
			const godot::Ref<BattlerState> &p_battler,
			int32_t p_end_timing,
			godot::Array &r_messages);
	void apply_item_or_equip_transform_after_use(
			const godot::Ref<BattlerState> &p_actor,
			const godot::Ref<BattleAction> &p_action,
			ActionExecutionResult &r_exec_result);
	void set_party_equipments(const godot::Dictionary &p_equipments);
	godot::Dictionary get_party_equipments() const;
	void set_party_resources(int32_t p_gold, const godot::Dictionary &p_inventory, bool p_enforce = true);
	int32_t get_party_gold() const;
	godot::Dictionary get_party_inventory() const;
	void clear_party_resources();

	void set_runtime_flags(const godot::Dictionary &p_flags);
	godot::Dictionary get_runtime_flags() const;
	void set_runtime_int_vars(const godot::Dictionary &p_vars);
	godot::Dictionary get_runtime_int_vars() const;
	void set_runtime_float_vars(const godot::Dictionary &p_vars);
	godot::Dictionary get_runtime_float_vars() const;
	godot::Array get_active_covers() const;

	void set_skill_database(const godot::Ref<SkillDatabase> &p_db);
	godot::Ref<SkillDatabase> get_skill_database() const;

	void set_battler_database(const godot::Ref<BattlerDatabase> &p_db);
	godot::Ref<BattlerDatabase> get_battler_database() const;

	void set_element_database(const godot::Ref<ElementDatabase> &p_db);
	godot::Ref<ElementDatabase> get_element_database() const;

	void set_status_effect_database(const godot::Ref<StatusEffectDatabase> &p_db);
	godot::Ref<StatusEffectDatabase> get_status_effect_database() const;

	void set_game_system_database(const godot::Ref<GameSystemDatabase> &p_db);
	godot::Ref<GameSystemDatabase> get_game_system_database() const;
	void set_condition_database(const godot::Ref<ConditionDatabase> &p_db);
	godot::Ref<ConditionDatabase> get_condition_database() const;
	void set_tag_condition_database(const godot::Ref<TagConditionDatabase> &p_db);
	godot::Ref<TagConditionDatabase> get_tag_condition_database() const;
	void set_equipment_database(const godot::Ref<EquipmentDatabase> &p_db);
	godot::Ref<EquipmentDatabase> get_equipment_database() const;
	void set_equipment_slot_database(const godot::Ref<EquipmentSlotDatabase> &p_db);
	godot::Ref<EquipmentSlotDatabase> get_equipment_slot_database() const;
	void set_enemy_troop_database(const godot::Ref<EnemyTroopDatabase> &p_db);
	godot::Ref<EnemyTroopDatabase> get_enemy_troop_database() const;
	void set_battle_difficulty_database(const godot::Ref<BattleDifficultyDatabase> &p_db);
	godot::Ref<BattleDifficultyDatabase> get_battle_difficulty_database() const;
	void set_current_difficulty_id(const godot::String &p_id);
	godot::String get_current_difficulty_id() const;
	godot::Ref<BattleDifficultyData> get_active_battle_difficulty() const;
	void apply_post_battle_difficulty_recovery();
	void set_icon_set_database(const godot::Ref<IconSetDatabase> &p_db);
	godot::Ref<IconSetDatabase> get_icon_set_database() const;
	void set_animation_set_database(const godot::Ref<AnimationSetDatabase> &p_db);
	godot::Ref<AnimationSetDatabase> get_animation_set_database() const;
	void set_animation_part_database(const godot::Ref<AnimationPartDatabase> &p_db);
	godot::Ref<AnimationPartDatabase> get_animation_part_database() const;
	void apply_game_system_settings();
	bool is_skill_visible_for_battler(int32_t p_battler_id, const godot::Ref<SkillData> &p_skill) const;
	bool can_battler_use_skill(int32_t p_battler_id, const godot::Ref<SkillData> &p_skill) const;

	// 乱数シード設定（テスト・リプレイ用）
	void set_random_seed(int32_t p_seed);

	// 戦闘ライフサイクル操作
	void start_battle(
			const godot::TypedArray<BattlerData> &p_party,
			const godot::TypedArray<BattlerData> &p_enemies);
	void start_battle_by_ids(
			const godot::PackedStringArray &p_party_ids,
			const godot::PackedStringArray &p_enemy_ids);
	void start_battle_with_party_states(
			const godot::TypedArray<BattlerState> &p_party_states,
			const godot::TypedArray<BattlerData> &p_enemies);
	void reset_battle();

	// 行動入力・逃走・演出完了通知（Godot/GDScript 側から呼び出す）
	bool submit_action(const godot::Ref<BattleAction> &p_action);
	bool execute_enemy_ai_turn(int32_t p_actor_id);
	bool attempt_escape(int32_t p_actor_id = -1);
	void notify_presentation_finished();

	// 戦闘イベントコマンド用API（敵出現・変身・強制行動キュー割り込み）
	godot::Ref<BattlerState> appear_enemy_by_event(
			const godot::String &p_battler_id,
			int32_t p_slot_index_1based = 0);
	bool transform_enemy_by_event(
			int32_t p_enemy_index_1based,
			const godot::String &p_new_battler_id,
			int32_t p_hp_mp_mode = 0);
	bool enqueue_forced_action(
			int32_t p_actor_team,
			int32_t p_actor_index_1based,
			const godot::String &p_skill_id,
			int32_t p_target_mode = 0,
			int32_t p_target_index_1based = 1,
			int32_t p_target_team = -1);
	bool enqueue_forced_action_ex(
			int32_t p_actor_team,
			int32_t p_actor_index_1based,
			const godot::Dictionary &p_action_params);
	bool process_forced_action_if_ready();
	int32_t get_forced_action_queue_size() const;
	void clear_forced_action_queue();
	int32_t get_last_target_id(int32_t p_actor_id = -1) const;

	// 状態照会API（UI同期用）
	int32_t get_current_state() const;
	int32_t get_turn_number() const;
	int32_t get_active_actor_id() const;
	godot::Ref<BattlerState> get_battler_state(int32_t p_battler_id) const;
	godot::TypedArray<BattlerState> get_all_battler_states() const;
	godot::PackedInt32Array get_alive_battler_ids(int32_t p_team) const;
	godot::Ref<BattleAction> choose_auto_battle_action(const godot::Ref<BattlerState> &p_actor, int32_t p_tactic = -1);
	static double get_auto_tactic_heal_threshold(int32_t p_tactic);
	godot::PackedInt32Array get_timeline_preview() const;
};

} // namespace hrpg

#endif // HRPG_BATTLE_MANAGER_H
