#ifndef HRPG_BATTLE_CALCULATOR_H
#define HRPG_BATTLE_CALCULATOR_H

#include <cstdint>
#include <functional>
#include <random>
#include <string>
#include <unordered_set>
#include <vector>

#include <godot_cpp/classes/ref.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_string_array.hpp>
#include <godot_cpp/variant/typed_array.hpp>

#include "battle_action.h"
#include "battle_types.h"
#include "battler_state.h"
#include "condition_database.h"
#include "element_database.h"
#include "formula_evaluator.h"
#include "game_system_database.h"
#include "skill_database.h"
#include "status_effect_database.h"
#include "status_inflict_entry.h"
#include "status_remove_entry.h"

namespace hrpg {

// 行動実行時の拡張コンテキスト（属性DB・所持金/アイテム消費・フラグ・かばう解決コールバック）
struct ActionExecuteContext {
	godot::Ref<ElementDatabase> element_db;
	godot::Ref<SkillDatabase> skill_db;
	godot::Ref<GameSystemDatabase> system_db;
	int32_t *party_gold = nullptr;
	godot::Dictionary *party_inventory = nullptr;
	const godot::Dictionary *runtime_flags = nullptr;
	godot::Dictionary *runtime_int_vars = nullptr;
	const godot::Dictionary *formula_int_vars = nullptr;
	const godot::Dictionary *formula_float_vars = nullptr;
	int64_t formula_party_gold = 0;
	godot::Ref<BattlerState> stat_override_battler;
	bool consume_self_item = true;
	bool allow_dead_actor = false;
	std::function<godot::Ref<BattlerState>(const godot::Ref<BattlerState> &, int32_t &)> resolve_cover_fn;
	std::function<void(int32_t)> on_atb_reset_fn;
};

// ダメージ・属性・反射・無効・回復・蘇生・状態付与/解除・多段発動・クールタイム・汎用条件を担う純粋 C++ クラス。
class BattleCalculator {
private:
	std::mt19937 rng;
	double critical_multiplier = 1.5;
	double guard_damage_multiplier = 0.5;
	double variance_ratio = 0.1;
	bool critical_ignore_element_resist = false;
	godot::Ref<GameSystemDatabase> system_db_ref;
	godot::Ref<GameSystemDatabase> active_system_db;
	const godot::Dictionary *active_runtime_int_vars = nullptr;
	const godot::Dictionary *active_runtime_float_vars = nullptr;
	const int32_t *active_party_gold_ptr = nullptr;
	int64_t active_party_gold_fallback = 0;
	int32_t active_consumed_hp = 0;
	int32_t active_consumed_mp = 0;
	double active_consumed_tp = 0.0;
	int32_t active_consumed_gold = 0;
	int64_t active_consumed_var = 0;
	std::function<void(int32_t)> active_atb_reset_fn;

	godot::Ref<GameSystemDatabase> get_effective_system_db() const;
	double get_sys_attack_power_multiplier() const;
	double get_sys_defense_power_multiplier() const;
	double get_sys_critical_power_multiplier() const;
	double get_sys_critical_defense_multiplier() const;
	double get_sys_dual_wield_power_multiplier() const;
	void compute_stat_rates(bool p_is_critical, double &r_atk_rate, double &r_def_rate) const;
	FormulaContext make_formula_context(
			FormulaMode p_mode,
			const godot::Ref<BattlerState> &p_actor,
			const godot::Ref<BattlerState> &p_target) const;
	bool evaluate_formula_with_warning(
			const godot::String &p_script,
			const FormulaContext &p_ctx,
			const char *p_label,
			double &r_value) const;
	bool evaluate_damage_script(
			const godot::String &p_script,
			const godot::Ref<BattlerState> &p_actor,
			const godot::Ref<BattlerState> &p_target,
			bool p_is_critical,
			const char *p_label,
			double &r_value) const;
	static double compute_hp_consumed_bonus(
			const godot::Ref<BattleAction> &p_action,
			int32_t p_consumed_hp,
			int32_t p_consumed_mp,
			double p_consumed_tp,
			int32_t p_consumed_gold,
			int64_t p_consumed_var);
	static double compute_mp_consumed_bonus(
			const godot::Ref<BattleAction> &p_action,
			int32_t p_consumed_hp,
			int32_t p_consumed_mp,
			double p_consumed_tp,
			int32_t p_consumed_gold,
			int64_t p_consumed_var);
	static double compute_tp_consumed_bonus(
			const godot::Ref<BattleAction> &p_action,
			int32_t p_consumed_hp,
			int32_t p_consumed_mp,
			double p_consumed_tp,
			int32_t p_consumed_gold,
			int64_t p_consumed_var);

	static double compute_reflect_damage_scale(
			const godot::Ref<GameSystemDatabase> &p_system_db,
			int32_t p_damage_type,
			int32_t p_reflector_team,
			int32_t p_receiver_team);

	double roll_variance();
	double roll_variance(double p_ratio);
	static std::vector<StatusEffectSnapshot> compute_status_effect_snapshots(
			const godot::Ref<BattlerState> &p_actor,
			const godot::Ref<StatusEffectData> &p_status);

public:
	int32_t roll_int_range(int32_t p_min, int32_t p_max);
	double roll_double_range(double p_min, double p_max);

	void compute_element_multipliers(
			const godot::Ref<BattlerState> &p_actor,
			const godot::Ref<BattlerState> &p_target,
			const godot::Ref<BattleAction> &p_action,
			const godot::PackedStringArray &p_element_ids,
			const godot::Ref<ElementDatabase> &p_element_db,
			bool p_ignore_element_resist,
			bool p_ignore_element_weakness,
			double &r_resist_multiplier,
			double &r_power_multiplier) const;

	double resolve_damage_rate_multiplier(
			const godot::Ref<BattlerState> &p_actor,
			const godot::Ref<BattleAction> &p_action,
			double p_default_multiplier) const;

	bool check_hit(
			const godot::Ref<BattlerState> &p_actor,
			const godot::Ref<BattlerState> &p_target,
			const godot::Ref<BattleAction> &p_action,
			double p_element_resist_multiplier,
			bool &r_was_evaded,
			bool p_filter_by_weapon = false,
			const godot::Ref<EquipmentData> &p_weapon = godot::Ref<EquipmentData>());

	bool has_any_removable_status(
			const godot::Ref<BattlerState> &p_target,
			const godot::TypedArray<StatusRemoveEntry> &p_removes) const;

	void apply_status_inflict_list(
			const godot::Ref<BattlerState> &p_actor,
			const godot::Ref<BattlerState> &p_target,
			const godot::TypedArray<StatusInflictEntry> &p_entries,
			const godot::Ref<StatusEffectDatabase> &p_status_db,
			std::vector<godot::String> &r_applied_names,
			std::vector<int32_t> &r_applied_turns,
			std::vector<godot::String> &r_status_messages,
			bool &r_auto_revived,
			bool p_ignore_status_resist = false,
			bool p_ignore_status_weakness = false,
			bool p_ignore_element_resist = false,
			bool p_ignore_element_weakness = false,
			int32_t p_chain_depth = 0,
			std::vector<godot::String> *p_removed_names = nullptr,
			bool p_ignore_self_status_resist = false,
			std::unordered_set<std::string> *p_visited_status_ids = nullptr,
			bool *p_applied_buff = nullptr,
			bool *p_applied_debuff = nullptr,
			bool *p_atb_reset = nullptr);

	void apply_status_remove_list(
			const godot::Ref<BattlerState> &p_actor,
			const godot::Ref<BattlerState> &p_target,
			const godot::TypedArray<StatusRemoveEntry> &p_entries,
			const godot::Ref<StatusEffectDatabase> &p_status_db,
			std::vector<godot::String> &r_removed_names,
			std::vector<godot::String> &r_applied_names,
			std::vector<int32_t> &r_applied_turns,
			std::vector<godot::String> &r_status_messages,
			bool &r_auto_revived);

	void try_apply_legacy_status_and_modifier(
			const godot::Ref<BattlerState> &p_actor,
			const godot::Ref<BattlerState> &p_target,
			const godot::Ref<BattleAction> &p_action,
			const godot::Ref<StatusEffectDatabase> &p_status_db,
			TargetEffectResult &r_effect,
			bool p_ignore_status_resist = false,
			bool p_ignore_status_weakness = false,
			bool p_ignore_element_resist = false,
			bool p_ignore_element_weakness = false);

	double resolve_ref_attack(
			const godot::Ref<BattlerState> &p_actor,
			const godot::Ref<BattleAction> &p_action) const;

	double resolve_ref_defense(
			const godot::Ref<BattlerState> &p_target,
			const godot::Ref<BattleAction> &p_action) const;

	int32_t compute_skill_damage(
			const godot::Ref<BattlerState> &p_actor,
			const godot::Ref<BattlerState> &p_target,
			const godot::Ref<BattleAction> &p_action,
			double p_element_resist_multiplier,
			double p_element_power_multiplier,
			double p_effective_multiplier,
			int32_t p_consumed_hp,
			int32_t p_consumed_mp,
			double p_consumed_tp,
			bool &r_is_critical,
			bool &r_is_guarded,
			bool &r_is_passive_guard,
			bool p_filter_by_weapon = false,
			const godot::Ref<EquipmentData> &p_weapon = godot::Ref<EquipmentData>(),
			double p_dual_wield_multiplier = 1.0,
			int32_t p_consumed_gold = 0,
			int64_t p_consumed_var = 0);

	int32_t compute_mp_damage(
			const godot::Ref<BattlerState> &p_actor,
			const godot::Ref<BattlerState> &p_target,
			const godot::Ref<BattleAction> &p_action,
			double p_element_resist_multiplier,
			double p_element_power_multiplier,
			double p_effective_multiplier,
			int32_t p_consumed_hp,
			int32_t p_consumed_mp,
			double p_consumed_tp,
			bool p_is_critical,
			bool p_is_guarded,
			bool p_is_heal,
			double p_dual_wield_multiplier = 1.0,
			int32_t p_consumed_gold = 0,
			int64_t p_consumed_var = 0);

	double compute_tp_damage(
			const godot::Ref<BattlerState> &p_actor,
			const godot::Ref<BattlerState> &p_target,
			const godot::Ref<BattleAction> &p_action,
			double p_element_resist_multiplier,
			double p_element_power_multiplier,
			double p_effective_multiplier,
			int32_t p_consumed_hp,
			int32_t p_consumed_mp,
			double p_consumed_tp,
			bool p_is_critical,
			bool p_is_guarded,
			bool p_is_heal,
			double p_dual_wield_multiplier = 1.0,
			int32_t p_consumed_gold = 0,
			int64_t p_consumed_var = 0);

	int32_t compute_heal_amount(
			const godot::Ref<BattlerState> &p_actor,
			const godot::Ref<BattlerState> &p_target,
			const godot::Ref<BattleAction> &p_action,
			double p_effective_multiplier,
			int32_t p_consumed_hp,
			int32_t p_consumed_mp,
			double p_consumed_tp,
			int32_t p_consumed_gold = 0,
			int64_t p_consumed_var = 0);

	int32_t compute_item_effect_amount(
			const godot::Ref<BattlerState> &p_actor,
			const godot::Ref<BattleAction> &p_action);

	int32_t compute_item_hp_amount(
			const godot::Ref<BattlerState> &p_actor,
			const godot::Ref<BattlerState> &p_target,
			const godot::Ref<BattleAction> &p_action,
			int32_t p_consumed_hp,
			int32_t p_consumed_mp,
			double p_consumed_tp,
			int32_t p_consumed_gold,
			int64_t p_consumed_var,
			double p_dual_wield_multiplier = 1.0);

	int32_t compute_item_mp_amount(
			const godot::Ref<BattlerState> &p_actor,
			const godot::Ref<BattlerState> &p_target,
			const godot::Ref<BattleAction> &p_action,
			int32_t p_consumed_hp,
			int32_t p_consumed_mp,
			double p_consumed_tp,
			int32_t p_consumed_gold,
			int64_t p_consumed_var,
			double p_dual_wield_multiplier = 1.0);

	double compute_item_tp_amount(
			const godot::Ref<BattlerState> &p_actor,
			const godot::Ref<BattlerState> &p_target,
			const godot::Ref<BattleAction> &p_action,
			int32_t p_consumed_hp,
			int32_t p_consumed_mp,
			double p_consumed_tp,
			int32_t p_consumed_gold,
			int64_t p_consumed_var,
			double p_dual_wield_multiplier = 1.0);

public:
	explicit BattleCalculator(uint32_t p_seed = 0);

	void set_seed(uint32_t p_seed);
	void set_critical_multiplier(double p_multiplier);
	void set_guard_damage_reduction_rate(double p_rate);
	void set_variance_ratio(double p_ratio);
	void set_critical_ignore_element_resist(bool p_ignore);
	void set_game_system_database(const godot::Ref<GameSystemDatabase> &p_db);

	bool roll_chance(double p_chance);
	int32_t roll_action_count(const godot::Ref<BattlerState> &p_actor);
	int32_t roll_activation_count(const godot::Ref<BattlerState> &p_actor, const godot::Ref<BattleAction> &p_action);
	int32_t roll_activation_count_for_weapon(
			const godot::Ref<BattlerState> &p_actor,
			const godot::Ref<BattleAction> &p_action,
			bool p_filter_by_weapon,
			const godot::Ref<EquipmentData> &p_weapon);

	// 解除された状態異常に対するメッセージ出力と解除時付与状態（手動/自動）を実行
	void handle_removed_statuses(
			const godot::Ref<BattlerState> &p_actor,
			const godot::Ref<BattlerState> &p_target,
			const std::vector<godot::Ref<StatusEffectData>> &p_removed_list,
			bool p_is_manual,
			const godot::Ref<StatusEffectDatabase> &p_status_db,
			std::vector<godot::String> &r_applied_names,
			std::vector<int32_t> &r_applied_turns,
			std::vector<godot::String> &r_status_messages,
			bool &r_auto_revived,
			int32_t p_chain_depth = 0);

	ActionExecutionResult execute_action(
			const godot::Ref<BattlerState> &p_actor,
			const godot::Ref<BattleAction> &p_action,
			const std::vector<godot::Ref<BattlerState>> &p_targets,
			const godot::Ref<StatusEffectDatabase> &p_status_db = godot::Ref<StatusEffectDatabase>(),
			int32_t p_current_turn = 1,
			const godot::Ref<ConditionDatabase> &p_cond_db = godot::Ref<ConditionDatabase>(),
			const godot::Ref<TagConditionDatabase> &p_tag_db = godot::Ref<TagConditionDatabase>(),
			int32_t p_effective_scope = -1,
			const ActionExecuteContext &p_ctx = ActionExecuteContext());
};

} // namespace hrpg

#endif // HRPG_BATTLE_CALCULATOR_H
