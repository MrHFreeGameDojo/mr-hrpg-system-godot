#include "battle_calculator.h"

#include <algorithm>
#include <cmath>
#include <limits>
#include <random>

#include <godot_cpp/variant/utility_functions.hpp>

namespace hrpg {

namespace {

godot::String pick_apply_message(const godot::Ref<BattlerState> &p_target, const godot::Ref<StatusEffectData> &p_status) {
	if (!p_target.is_valid() || !p_status.is_valid()) {
		return godot::String();
	}
	const godot::String tmpl = (p_target->get_team() == BATTLE_TEAM_PLAYER)
			? p_status->get_apply_message_ally()
			: p_status->get_apply_message_enemy();
	return p_target->format_status_message(tmpl, p_status->get_display_name());
}

godot::String pick_remove_message(const godot::Ref<BattlerState> &p_target, const godot::Ref<StatusEffectData> &p_status) {
	if (!p_target.is_valid() || !p_status.is_valid()) {
		return godot::String();
	}
	const godot::String tmpl = (p_target->get_team() == BATTLE_TEAM_PLAYER)
			? p_status->get_remove_message_ally()
			: p_status->get_remove_message_enemy();
	return p_target->format_status_message(tmpl, p_status->get_display_name());
}

} // namespace

BattleCalculator::BattleCalculator(uint32_t p_seed) {
	if (p_seed == 0) {
		std::random_device rd;
		rng.seed(rd());
	} else {
		rng.seed(p_seed);
	}
}

void BattleCalculator::set_seed(uint32_t p_seed) { rng.seed(p_seed); }
void BattleCalculator::set_critical_multiplier(double p_multiplier) { critical_multiplier = std::max(1.0, p_multiplier); }
void BattleCalculator::set_guard_damage_reduction_rate(double p_rate) { guard_damage_multiplier = std::clamp(1.0 - p_rate, 0.0, 1.0); }
void BattleCalculator::set_variance_ratio(double p_ratio) { variance_ratio = std::clamp(p_ratio, 0.0, 1.0); }
void BattleCalculator::set_critical_ignore_element_resist(bool p_ignore) { critical_ignore_element_resist = p_ignore; }
void BattleCalculator::set_game_system_database(const godot::Ref<GameSystemDatabase> &p_db) {
	system_db_ref = p_db;
	if (system_db_ref.is_valid()) {
		critical_ignore_element_resist = system_db_ref->get_critical_ignore_element_resist();
	}
}

godot::Ref<GameSystemDatabase> BattleCalculator::get_effective_system_db() const {
	return active_system_db.is_valid() ? active_system_db : system_db_ref;
}

double BattleCalculator::get_sys_attack_power_multiplier() const {
	const godot::Ref<GameSystemDatabase> db = get_effective_system_db();
	return db.is_valid() ? db->get_attack_power_multiplier() : 2.0;
}

double BattleCalculator::get_sys_defense_power_multiplier() const {
	const godot::Ref<GameSystemDatabase> db = get_effective_system_db();
	return db.is_valid() ? db->get_defense_power_multiplier() : 1.0;
}

double BattleCalculator::get_sys_critical_power_multiplier() const {
	const godot::Ref<GameSystemDatabase> db = get_effective_system_db();
	return db.is_valid() ? db->get_critical_power_multiplier() : 2.0;
}

double BattleCalculator::get_sys_critical_defense_multiplier() const {
	const godot::Ref<GameSystemDatabase> db = get_effective_system_db();
	return db.is_valid() ? db->get_critical_defense_multiplier() : 1.0;
}

double BattleCalculator::get_sys_dual_wield_power_multiplier() const {
	const godot::Ref<GameSystemDatabase> db = get_effective_system_db();
	return db.is_valid() ? db->get_dual_wield_power_multiplier() : 0.5;
}

void BattleCalculator::compute_stat_rates(bool p_is_critical, double &r_atk_rate, double &r_def_rate) const {
	const double sys_atk = get_sys_attack_power_multiplier();
	const double sys_def = get_sys_defense_power_multiplier();
	if (p_is_critical) {
		const double crit_pow = get_sys_critical_power_multiplier();
		const double crit_def = get_sys_critical_defense_multiplier();
		r_atk_rate = sys_atk * crit_pow;
		r_def_rate = sys_def * crit_pow * crit_def;
	} else {
		r_atk_rate = sys_atk;
		r_def_rate = sys_def;
	}
}

FormulaContext BattleCalculator::make_formula_context(
		FormulaMode p_mode,
		const godot::Ref<BattlerState> &p_actor,
		const godot::Ref<BattlerState> &p_target) const {
	FormulaContext ctx;
	ctx.mode = p_mode;
	ctx.actor = p_actor.is_valid() ? p_actor.ptr() : nullptr;
	ctx.target = p_target.is_valid() ? p_target.ptr() : nullptr;
	ctx.int_vars = active_runtime_int_vars;
	ctx.float_vars = active_runtime_float_vars;
	ctx.party_gold = (active_party_gold_ptr != nullptr)
			? static_cast<int64_t>(*active_party_gold_ptr)
			: active_party_gold_fallback;
	ctx.hpcost = static_cast<double>(active_consumed_hp);
	ctx.mpcost = static_cast<double>(active_consumed_mp);
	ctx.tpcost = active_consumed_tp;
	ctx.goldcost = static_cast<double>(active_consumed_gold);
	ctx.variablecost = static_cast<double>(active_consumed_var);
	return ctx;
}

bool BattleCalculator::evaluate_formula_with_warning(
		const godot::String &p_script,
		const FormulaContext &p_ctx,
		const char *p_label,
		double &r_value) const {
	const godot::String trimmed = p_script.strip_edges();
	if (trimmed.is_empty()) {
		return false;
	}
	godot::String err;
	if (FormulaEvaluator::evaluate(trimmed, p_ctx, r_value, err)) {
		return true;
	}
	const godot::String msg = godot::String::utf8("BattleCalculator: ")
			+ godot::String::utf8(p_label)
			+ godot::String::utf8(" の評価に失敗したため既存処理へフォールバックします (式: '")
			+ trimmed
			+ godot::String::utf8("', 理由: ")
			+ err
			+ godot::String::utf8(")");
	godot::UtilityFunctions::push_warning(msg);
	return false;
}

bool BattleCalculator::evaluate_damage_script(
		const godot::String &p_script,
		const godot::Ref<BattlerState> &p_actor,
		const godot::Ref<BattlerState> &p_target,
		bool p_is_critical,
		const char *p_label,
		double &r_value) const {
	const godot::String trimmed = p_script.strip_edges();
	if (trimmed.is_empty()) {
		return false;
	}
	double atk_stat_rate = 2.0;
	double def_stat_rate = 1.0;
	compute_stat_rates(p_is_critical, atk_stat_rate, def_stat_rate);
	FormulaContext fctx = make_formula_context(FORMULA_MODE_DAMAGE, p_actor, p_target);
	fctx.atkrate = atk_stat_rate;
	fctx.defrate = def_stat_rate;
	return evaluate_formula_with_warning(trimmed, fctx, p_label, r_value);
}

double BattleCalculator::compute_hp_consumed_bonus(
		const godot::Ref<BattleAction> &p_action,
		int32_t p_consumed_hp,
		int32_t p_consumed_mp,
		double p_consumed_tp,
		int32_t p_consumed_gold,
		int64_t p_consumed_var) {
	if (!p_action.is_valid()) {
		return 0.0;
	}
	return static_cast<double>(p_consumed_hp) * p_action->get_hp_damage_consumed_hp_multiplier()
			+ static_cast<double>(p_consumed_mp) * p_action->get_hp_damage_consumed_mp_multiplier()
			+ p_consumed_tp * p_action->get_hp_damage_consumed_tp_multiplier()
			+ static_cast<double>(p_consumed_gold) * p_action->get_hp_damage_consumed_gold_multiplier()
			+ static_cast<double>(p_consumed_var) * p_action->get_hp_damage_consumed_var_multiplier();
}

double BattleCalculator::compute_mp_consumed_bonus(
		const godot::Ref<BattleAction> &p_action,
		int32_t p_consumed_hp,
		int32_t p_consumed_mp,
		double p_consumed_tp,
		int32_t p_consumed_gold,
		int64_t p_consumed_var) {
	if (!p_action.is_valid()) {
		return 0.0;
	}
	return static_cast<double>(p_consumed_hp) * p_action->get_mp_damage_consumed_hp_multiplier()
			+ static_cast<double>(p_consumed_mp) * p_action->get_mp_damage_consumed_mp_multiplier()
			+ p_consumed_tp * p_action->get_mp_damage_consumed_tp_multiplier()
			+ static_cast<double>(p_consumed_gold) * p_action->get_mp_damage_consumed_gold_multiplier()
			+ static_cast<double>(p_consumed_var) * p_action->get_mp_damage_consumed_var_multiplier();
}

double BattleCalculator::compute_tp_consumed_bonus(
		const godot::Ref<BattleAction> &p_action,
		int32_t p_consumed_hp,
		int32_t p_consumed_mp,
		double p_consumed_tp,
		int32_t p_consumed_gold,
		int64_t p_consumed_var) {
	if (!p_action.is_valid()) {
		return 0.0;
	}
	return static_cast<double>(p_consumed_hp) * p_action->get_tp_damage_consumed_hp_multiplier()
			+ static_cast<double>(p_consumed_mp) * p_action->get_tp_damage_consumed_mp_multiplier()
			+ p_consumed_tp * p_action->get_tp_damage_consumed_tp_multiplier()
			+ static_cast<double>(p_consumed_gold) * p_action->get_tp_damage_consumed_gold_multiplier()
			+ static_cast<double>(p_consumed_var) * p_action->get_tp_damage_consumed_var_multiplier();
}

double BattleCalculator::compute_reflect_damage_scale(
		const godot::Ref<GameSystemDatabase> &p_system_db,
		int32_t p_damage_type,
		int32_t p_reflector_team,
		int32_t p_receiver_team) {
	if (!p_system_db.is_valid()) {
		return 1.0;
	}
	double base_mult = p_system_db->get_reflect_multiplier_other();
	if (p_damage_type == DAMAGE_TYPE_PHYSICAL) {
		base_mult = p_system_db->get_reflect_multiplier_physical();
	} else if (p_damage_type == DAMAGE_TYPE_MAGIC) {
		base_mult = p_system_db->get_reflect_multiplier_magic();
	}
	// 0指定時のゼロ除算を安全にガード（反射ダメージ 0 扱い）
	if (base_mult <= 1e-9) {
		return 0.0;
	}
	if (p_reflector_team == BATTLE_TEAM_PLAYER && p_receiver_team == BATTLE_TEAM_ENEMY) {
		// 味方→敵への反射：0.5 で 2.0 倍
		return 1.0 / base_mult;
	}
	if (p_reflector_team == BATTLE_TEAM_ENEMY && p_receiver_team == BATTLE_TEAM_PLAYER) {
		// 敵→味方への反射：0.5 で 0.5 倍
		return base_mult;
	}
	return 1.0;
}

double BattleCalculator::roll_variance() {
	return roll_variance(variance_ratio);
}

double BattleCalculator::roll_variance(double p_ratio) {
	const double clamped = std::clamp(p_ratio, 0.0, 1.0);
	if (clamped <= 0.0) {
		return 1.0;
	}
	std::uniform_real_distribution<double> dist(1.0 - clamped, 1.0 + clamped);
	return dist(rng);
}

bool BattleCalculator::roll_chance(double p_chance) {
	if (p_chance <= 0.0) {
		return false;
	}
	if (p_chance >= 1.0) {
		return true;
	}
	std::uniform_real_distribution<double> dist(0.0, 1.0);
	return dist(rng) < p_chance;
}

int32_t BattleCalculator::roll_int_range(int32_t p_min, int32_t p_max) {
	const int32_t lo = std::min(p_min, p_max);
	const int32_t hi = std::max(p_min, p_max);
	if (lo == hi) {
		return lo;
	}
	std::uniform_int_distribution<int32_t> dist(lo, hi);
	return dist(rng);
}

double BattleCalculator::roll_double_range(double p_min, double p_max) {
	const double lo = std::min(p_min, p_max);
	const double hi = std::max(p_min, p_max);
	if (lo >= hi) {
		return lo;
	}
	std::uniform_real_distribution<double> dist(lo, hi);
	return dist(rng);
}

int32_t BattleCalculator::roll_action_count(const godot::Ref<BattlerState> &p_actor) {
	if (!p_actor.is_valid()) {
		return 1;
	}
	int32_t count = 1 + p_actor->get_extra_action_guaranteed_total();
	const std::vector<ExtraActionRollSpec> specs = p_actor->get_extra_action_roll_specs();
	for (const auto &spec : specs) {
		for (int32_t i = 0; i < spec.roll_count; ++i) {
			if (roll_chance(spec.chance)) {
				++count;
			}
		}
	}
	return std::max(1, count);
}

int32_t BattleCalculator::roll_activation_count(
		const godot::Ref<BattlerState> &p_actor,
		const godot::Ref<BattleAction> &p_action) {
	return roll_activation_count_for_weapon(p_actor, p_action, false, godot::Ref<EquipmentData>());
}

int32_t BattleCalculator::roll_activation_count_for_weapon(
		const godot::Ref<BattlerState> &p_actor,
		const godot::Ref<BattleAction> &p_action,
		bool p_filter_by_weapon,
		const godot::Ref<EquipmentData> &p_weapon) {
	if (!p_action.is_valid()) {
		return 1;
	}
	BattlerState::ScopedWeaponFilter actor_scope(p_actor.ptr(), p_filter_by_weapon, p_weapon);
	const int32_t base_count = std::max(1, roll_int_range(p_action->get_min_activations(), p_action->get_max_activations()));
	const int32_t skill_type = p_action->get_extra_activation_skill_type();
	const int32_t raw_bonus = (p_actor.is_valid() && skill_type >= 1 && skill_type <= 3)
			? p_actor->get_extra_skill_activations(skill_type)
			: 0;
	const int32_t bonus = std::max(0, raw_bonus);
	return std::max(1, base_count * (1 + bonus));
}

void BattleCalculator::compute_element_multipliers(
		const godot::Ref<BattlerState> &p_actor,
		const godot::Ref<BattlerState> &p_target,
		const godot::Ref<BattleAction> &p_action,
		const godot::PackedStringArray &p_element_ids,
		const godot::Ref<ElementDatabase> &p_element_db,
		bool p_ignore_element_resist,
		bool p_ignore_element_weakness,
		double &r_resist_multiplier,
		double &r_power_multiplier) const {
	r_resist_multiplier = 1.0;
	r_power_multiplier = 1.0;
	if (p_element_ids.is_empty() || !p_actor.is_valid() || !p_target.is_valid()) {
		return;
	}

	const bool ignore_resist_always = p_action.is_valid() && p_action->get_ignore_element_resistance_always();
	const bool ignore_power_bonus = p_action.is_valid() && p_action->get_ignore_element_power_bonus();
	const bool invert_resist = p_action.is_valid() && p_action->get_invert_element_resistance();
	const godot::PackedStringArray neutralize_elems = p_action.is_valid() ? p_action->get_neutralize_resist_element_ids() : godot::PackedStringArray();
	const godot::PackedStringArray boost_weak_elems = p_action.is_valid() ? p_action->get_boost_weakness_element_ids() : godot::PackedStringArray();
	double weakness_reduction = 0.0;
	{
		BattlerState::ScopedWeaponFilterPause target_pause(p_target.ptr());
		weakness_reduction = p_target->get_effective_element_weakness_reduction_rate();
	}

	// 属性耐性と属性威力を別枠で属性タイプ別に集計:
	//   物理(最大値)・魔法(最大値)・その他(最大値) → 各グループ内の最大倍率
	//   その他(乗算) → 該当全属性の倍率の総積
	bool has_phys_r = false;
	double phys_best_r = -std::numeric_limits<double>::infinity();
	bool has_phys_p = false;
	double phys_best_p = -std::numeric_limits<double>::infinity();

	bool has_magic_r = false;
	double magic_best_r = -std::numeric_limits<double>::infinity();
	bool has_magic_p = false;
	double magic_best_p = -std::numeric_limits<double>::infinity();

	bool has_other_max_r = false;
	double other_max_best_r = -std::numeric_limits<double>::infinity();
	bool has_other_max_p = false;
	double other_max_best_p = -std::numeric_limits<double>::infinity();

	bool has_other_mult = false;
	bool other_mult_has_absorb = false;
	double other_mult_min_absorb = 0.0;
	double other_mult_nonneg_r = 1.0;
	double other_mult_p = 1.0;

	bool any_valid = false;
	for (int64_t i = 0; i < p_element_ids.size(); ++i) {
		const godot::String elem_id = p_element_ids[i];
		if (elem_id.is_empty()) {
			continue;
		}
		any_valid = true;
		const double power_mult = ignore_power_bonus ? 1.0 : std::max(0.0, 1.0 + p_actor->get_element_power_bonus(elem_id));
		double resist_mult = 1.0;
		if (!ignore_resist_always) {
			double resist = 0.0;
			{
				BattlerState::ScopedWeaponFilterPause target_pause(p_target.ptr());
				resist = p_target->get_element_resistance(elem_id);
			}
			// 属性耐性反転（属性倍率 1.0 を基準に反転: mult' = 2.0 - mult ⇔ resist' = -resist）
			if (invert_resist) {
				resist = -resist;
			}
			// 耐性時威力通常属性（指定属性に耐性を持っている場合は通常化）
			if (resist > 0.0 && neutralize_elems.has(elem_id)) {
				resist = 0.0;
			}
			// 弱点時威力上昇属性（指定属性に弱点を持っている場合は耐性をさらに -0.5 加算 = 威力+50%）
			if (resist < 0.0 && boost_weak_elems.has(elem_id)) {
				resist -= 0.5;
			}
			// 属性耐性無視: 正の耐性のみ無視（属性弱点はそのまま影響）
			if (p_ignore_element_resist && resist > 0.0) {
				resist = 0.0;
			}
			// 属性弱点無視: 負の弱点のみ無視（属性耐性はそのまま影響）
			if (p_ignore_element_weakness && resist < 0.0) {
				resist = 0.0;
			}
			resist_mult = 1.0 - resist;
			if (resist < 0.0) {
				const double weakness = -resist;
				const double adjusted_weakness = std::max(0.0, weakness * std::max(0.0, 1.0 - weakness_reduction));
				resist_mult = 1.0 + adjusted_weakness;
			}
		}

		const int32_t elem_type = p_element_db.is_valid()
				? p_element_db->get_element_type_by_id(elem_id)
				: static_cast<int32_t>(ELEMENT_TYPE_OTHER_MAX);

		auto update_max_val = [](bool &has_flag, double &best_v, double v) {
			if (!has_flag || v > best_v) {
				has_flag = true;
				best_v = v;
			}
		};

		switch (elem_type) {
			case ELEMENT_TYPE_PHYSICAL_MAX:
				update_max_val(has_phys_r, phys_best_r, resist_mult);
				update_max_val(has_phys_p, phys_best_p, power_mult);
				break;
			case ELEMENT_TYPE_MAGIC_MAX:
				update_max_val(has_magic_r, magic_best_r, resist_mult);
				update_max_val(has_magic_p, magic_best_p, power_mult);
				break;
			case ELEMENT_TYPE_OTHER_MULTIPLY:
				has_other_mult = true;
				if (resist_mult < 0.0) {
					// 負値（吸収）同士の乗算で符号反転しないよう、最も強い吸収率（最小値）を保持する
					if (!other_mult_has_absorb || resist_mult < other_mult_min_absorb) {
						other_mult_has_absorb = true;
						other_mult_min_absorb = resist_mult;
					}
				} else {
					other_mult_nonneg_r *= resist_mult;
				}
				other_mult_p *= power_mult;
				break;
			case ELEMENT_TYPE_OTHER_MAX:
			default:
				update_max_val(has_other_max_r, other_max_best_r, resist_mult);
				update_max_val(has_other_max_p, other_max_best_p, power_mult);
				break;
		}
	}

	if (!any_valid) {
		return;
	}

	double total_resist_mult = 1.0;
	double total_power_mult = 1.0;
	bool any_absorb = false;
	auto combine_resist = [&](double v) {
		if (v < 0.0) {
			any_absorb = true;
			total_resist_mult *= std::abs(v);
		} else {
			total_resist_mult *= v;
		}
	};
	if (has_phys_r) {
		combine_resist(phys_best_r);
	}
	if (has_phys_p) {
		total_power_mult *= phys_best_p;
	}
	if (has_magic_r) {
		combine_resist(magic_best_r);
	}
	if (has_magic_p) {
		total_power_mult *= magic_best_p;
	}
	if (has_other_max_r) {
		combine_resist(other_max_best_r);
	}
	if (has_other_max_p) {
		total_power_mult *= other_max_best_p;
	}
	if (has_other_mult) {
		double other_mult_r = other_mult_has_absorb
				? (other_mult_nonneg_r * other_mult_min_absorb)
				: other_mult_nonneg_r;
		if (other_mult_r == 0.0) {
			other_mult_r = 0.0;
		}
		combine_resist(other_mult_r);
		total_power_mult *= other_mult_p;
	}
	if (total_resist_mult == 0.0) {
		total_resist_mult = 0.0; // -0.0 を回避
	} else if (any_absorb) {
		total_resist_mult = -std::abs(total_resist_mult);
	}

	// 最終計算後の味方/敵それぞれの最大・最小耐性値でクランプ
	if (p_element_db.is_valid() && !ignore_resist_always) {
		const double effective_resist = 1.0 - total_resist_mult;
		const double clamped_resist = p_element_db->clamp_final_resistance(effective_resist, p_target->is_ally_character());
		total_resist_mult = 1.0 - clamped_resist;
		if (total_resist_mult == 0.0) {
			total_resist_mult = 0.0; // -0.0 を回避
		}
	}

	r_resist_multiplier = total_resist_mult;
	r_power_multiplier = total_power_mult;
}

double BattleCalculator::resolve_damage_rate_multiplier(
		const godot::Ref<BattlerState> &p_actor,
		const godot::Ref<BattleAction> &p_action,
		double p_default_multiplier) const {
	if (!p_actor.is_valid() || !p_action.is_valid()) {
		return p_default_multiplier;
	}
	switch (p_action->get_damage_rate_override()) {
		case DAMAGE_RATE_OVERRIDE_PHYSICAL:
			return std::max(0.1, 1.0 + p_actor->get_effective_physical_damage_bonus_rate());
		case DAMAGE_RATE_OVERRIDE_MAGIC:
			return std::max(0.1, 1.0 + p_actor->get_effective_magic_damage_bonus_rate());
		case DAMAGE_RATE_OVERRIDE_HEAL:
			return std::max(0.1, 1.0 + p_actor->get_effective_heal_bonus_rate());
		case DAMAGE_RATE_OVERRIDE_ITEM:
			return std::max(0.0, p_actor->get_effective_item_effect_rate());
		case DAMAGE_RATE_OVERRIDE_NONE:
		default:
			return p_default_multiplier;
	}
}

bool BattleCalculator::check_hit(
		const godot::Ref<BattlerState> &p_actor,
		const godot::Ref<BattlerState> &p_target,
		const godot::Ref<BattleAction> &p_action,
		double p_element_resist_multiplier,
		bool &r_was_evaded,
		bool p_filter_by_weapon,
		const godot::Ref<EquipmentData> &p_weapon) {
	r_was_evaded = false;
	if (!p_action.is_valid()) {
		return true;
	}

	// 回避係数判定（1以上で確定回避、-1以下で確定命中、回避率より優先される）
	if (p_target.is_valid() && p_target->is_alive()) {
		BattlerState::ScopedWeaponFilterPause target_pause(p_target.ptr());
		const int32_t eva_coeff = p_target->get_effective_evasion_coefficient(p_action->get_damage_type());
		if (eva_coeff >= 1) {
			r_was_evaded = true;
			return false;
		}
		if (eva_coeff <= -1) {
			return true;
		}
	}

	double success = p_action->get_success_rate();
	// 成功率属性耐性依存（命中率が属性耐性に影響する）
	if (p_action->get_success_rate_depends_on_element_resistance()) {
		success *= std::max(0.0, p_element_resist_multiplier);
	}
	if (!p_action->get_affected_by_hit_rate()) {
		return roll_chance(success);
	}

	// 仕様: 実際の命中率 = スキルの成功率 × 発動者の命中率 × (1 - 対象者の回避率)
	// 回避率を無視する場合は回避率を 0 とみなす
	const double hit_rate = p_actor.is_valid() ? p_actor->get_effective_hit_rate() : 1.0;
	const bool ignore_eva = p_action->get_ignore_evasion()
			|| (p_action->get_affected_by_weapon() && p_actor.is_valid() && p_actor->get_ignore_weapon_evasion_for_weapon(p_filter_by_weapon, p_weapon));
	double evasion = 0.0;
	double target_hit_rate = 1.0;
	if (p_target.is_valid()) {
		BattlerState::ScopedWeaponFilterPause target_pause(p_target.ptr());
		target_hit_rate = p_target->get_effective_hit_rate();
		if (!ignore_eva) {
			evasion = p_target->get_effective_evasion_rate();
		}
	}
	const double base_hit = success * hit_rate;
	double actual_hit_rate = base_hit * std::clamp(1.0 - evasion, 0.0, 1.0);

	// 命中率スクリプト（空欄で既存計算を維持／指定時は計算を上書き、エラー時は警告を出してフォールバック）
	const godot::Ref<GameSystemDatabase> sys_db = get_effective_system_db();
	if (sys_db.is_valid() && !sys_db->get_hit_rate_script().strip_edges().is_empty()) {
		FormulaContext fctx = make_formula_context(FORMULA_MODE_HIT_RATE, p_actor, p_target);
		fctx.actor_hit = hit_rate;
		fctx.actor_eva = p_actor.is_valid() ? p_actor->get_effective_evasion_rate() : 0.0;
		fctx.target_hit = target_hit_rate;
		fctx.target_eva = evasion;
		fctx.skillhit = success;
		fctx.hit_success = base_hit;
		double script_hit = 0.0;
		if (evaluate_formula_with_warning(sys_db->get_hit_rate_script(), fctx, "命中率スクリプト", script_hit)) {
			actual_hit_rate = std::clamp(script_hit, 0.0, 1.0);
		}
	}

	if (roll_chance(actual_hit_rate)) {
		return true;
	}
	if (evasion > 0.0) {
		r_was_evaded = true;
	}
	return false;
}

bool BattleCalculator::has_any_removable_status(
		const godot::Ref<BattlerState> &p_target,
		const godot::TypedArray<StatusRemoveEntry> &p_removes) const {
	if (!p_target.is_valid()) {
		return false;
	}
	const auto removable = p_target->get_removable_status_data_list();
	for (int64_t i = 0; i < p_removes.size(); ++i) {
		const godot::Ref<StatusRemoveEntry> entry = p_removes[i];
		if (!entry.is_valid()) {
			continue;
		}
		const godot::String sid = entry->get_status_id();
		for (const auto &st : removable) {
			if (st.is_valid() && st->get_status_id() == sid) {
				return true;
			}
		}
	}
	return false;
}

void BattleCalculator::handle_removed_statuses(
		const godot::Ref<BattlerState> &p_actor,
		const godot::Ref<BattlerState> &p_target,
		const std::vector<godot::Ref<StatusEffectData>> &p_removed_list,
		bool p_is_manual,
		const godot::Ref<StatusEffectDatabase> &p_status_db,
		std::vector<godot::String> &r_applied_names,
		std::vector<int32_t> &r_applied_turns,
		std::vector<godot::String> &r_status_messages,
		bool &r_auto_revived,
		int32_t p_chain_depth) {
	if (!p_target.is_valid() || p_removed_list.empty()) {
		return;
	}
	for (const auto &removed_data : p_removed_list) {
		if (!removed_data.is_valid()) {
			continue;
		}
		const godot::String msg = pick_remove_message(p_target, removed_data);
		if (!msg.is_empty()) {
			r_status_messages.push_back(msg);
		}
		if (p_chain_depth >= 5 || !p_target->is_alive() || !p_status_db.is_valid()) {
			continue;
		}
		const godot::TypedArray<StatusInflictEntry> next_inflicts = p_is_manual
				? removed_data->get_on_manual_remove_status_inflicts()
				: removed_data->get_on_auto_remove_status_inflicts();
		if (!next_inflicts.is_empty()) {
			apply_status_inflict_list(
					p_actor,
					p_target,
					next_inflicts,
					p_status_db,
					r_applied_names,
					r_applied_turns,
					r_status_messages,
					r_auto_revived,
					false,
					false,
					false,
					false,
					p_chain_depth + 1);
		}
	}
}

std::vector<StatusEffectSnapshot> BattleCalculator::compute_status_effect_snapshots(
		const godot::Ref<BattlerState> &p_actor,
		const godot::Ref<StatusEffectData> &p_status) {
	std::vector<StatusEffectSnapshot> snapshots;
	if (!p_actor.is_valid() || !p_status.is_valid()) {
		return snapshots;
	}
	const godot::TypedArray<StatusEffectValueAssignEntry> assigns = p_status->get_effective_effect_value_assignments();
	for (int64_t i = 0; i < assigns.size(); ++i) {
		const godot::Ref<StatusEffectValueAssignEntry> entry = assigns[i];
		if (!entry.is_valid()) {
			continue;
		}
		const int32_t src_stat = entry->get_source_stat();
		const int32_t dst_stat = entry->get_target_stat();
		const double rate = entry->get_source_rate();
		if (src_stat == DEP_STAT_NONE || dst_stat == DEP_STAT_NONE || rate == 0.0) {
			continue;
		}
		StatusEffectSnapshot snap;
		snap.target_stat = dst_stat;
		snap.rate = rate;
		snap.value = p_actor->get_dependent_stat_value(src_stat) * rate;
		snapshots.push_back(snap);
	}
	return snapshots;
}

void BattleCalculator::apply_status_inflict_list(
		const godot::Ref<BattlerState> &p_actor,
		const godot::Ref<BattlerState> &p_target,
		const godot::TypedArray<StatusInflictEntry> &p_entries,
		const godot::Ref<StatusEffectDatabase> &p_status_db,
		std::vector<godot::String> &r_applied_names,
		std::vector<int32_t> &r_applied_turns,
		std::vector<godot::String> &r_status_messages,
		bool &r_auto_revived,
		bool p_ignore_status_resist,
		bool p_ignore_status_weakness,
		bool p_ignore_element_resist,
		bool p_ignore_element_weakness,
		int32_t p_chain_depth,
		std::vector<godot::String> *p_removed_names,
		bool p_ignore_self_status_resist,
		std::unordered_set<std::string> *p_visited_status_ids,
		bool *p_applied_buff,
		bool *p_applied_debuff,
		bool *p_atb_reset) {
	if (!p_status_db.is_valid() || !p_target.is_valid() || !p_target->is_alive() || p_entries.is_empty()) {
		return;
	}

	// 同時付与同士の相互参照による無限ループ防止用ガード（同一付与チェーン内）
	std::unordered_set<std::string> local_visited;
	std::unordered_set<std::string> *visited = (p_visited_status_ids != nullptr) ? p_visited_status_ids : &local_visited;

	const int32_t turn_bonus = p_actor.is_valid() ? p_actor->get_effective_inflict_status_turn_bonus() : 0;
	int32_t turn_reduce = 0;
	bool target_invincible = false;
	{
		BattlerState::ScopedWeaponFilterPause target_pause(p_target.ptr());
		turn_reduce = p_target->get_effective_receive_status_turn_reduction();
		target_invincible = p_target->is_invincible();
	}
	const bool is_self = (p_actor.is_valid() && p_actor->get_instance_id() == p_target->get_instance_id());

	for (int64_t i = 0; i < p_entries.size(); ++i) {
		const godot::Ref<StatusInflictEntry> entry = p_entries[i];
		if (!entry.is_valid() || entry->get_status_id().is_empty()) {
			continue;
		}
		const godot::Ref<StatusEffectData> status_data = p_status_db->get_status_effect_by_id(entry->get_status_id());
		if (!status_data.is_valid()) {
			continue;
		}
		const std::string status_id_std(status_data->get_status_id().utf8().get_data());
		// 同時付与チェーンで既に処理済みの状態IDは再付与をスキップ（相互参照ループ防止）
		if (p_chain_depth > 0 && visited->find(status_id_std) != visited->end()) {
			continue;
		}

		// 付与先状態異常共有の解決（循環参照・自己参照・未存在は自分自身に安全フォールバック）
		// - 自データ (status_data): 付与メッセージ / 持続ターン数 / 状態耐性判定 / 属性威力増加率 / ATB初期化 / 効果量代入 / 同時付与状態
		// - 実体データ (entity_status): 実際にバトラーへ付与・管理する状態異常（アイコン / フラグ / 行動制限 / 即死 / 能力変化 等）
		const godot::Ref<StatusEffectData> resolved_entity = p_status_db->resolve_shared_target_status(status_data->get_status_id());
		const godot::Ref<StatusEffectData> entity_status = resolved_entity.is_valid() ? resolved_entity : status_data;

		// 無敵状態は不利な状態異常と即死状態を完全に無効化する
		const bool is_debuff = status_data->get_is_debuff();
		const int32_t instant_death_mode = entity_status->get_instant_death_mode();
		if (target_invincible && (is_debuff || entity_status->get_is_debuff() || instant_death_mode != INSTANT_DEATH_NONE)) {
			continue;
		}

		// 不利な状態異常（is_debuff == true）の場合のみ対象の状態異常耐性/弱点を適用
		// ただし「自分への状態付与の耐性無視」がONかつ自分自身への付与の場合は常に 1.0 とする
		double resist_mult = 1.0;
		if (is_debuff && !(is_self && p_ignore_self_status_resist)) {
			BattlerState::ScopedWeaponFilterPause target_pause(p_target.ptr());
			double status_res = p_target->get_status_resistance(entry->get_status_id());
			if (p_ignore_status_resist && status_res > 0.0) {
				status_res = 0.0;
			}
			if (p_ignore_status_weakness && status_res < 0.0) {
				status_res = 0.0;
			}
			resist_mult = std::max(0.0, 1.0 - status_res);

			// 状態耐性の属性耐性乗算（複数属性設定可）
			const godot::PackedStringArray res_elems = status_data->get_resist_element_ids();
			for (int64_t ei = 0; ei < res_elems.size(); ++ei) {
				const godot::String eid = res_elems[ei];
				if (eid.is_empty()) {
					continue;
				}
				double e_res = p_target->get_element_resistance(eid);
				if (p_ignore_element_resist && e_res > 0.0) {
					e_res = 0.0;
				}
				if (p_ignore_element_weakness && e_res < 0.0) {
					e_res = 0.0;
				}
				resist_mult *= std::max(0.0, 1.0 - e_res);
			}
		}

		// 状態付与率の属性威力増加率参照（属性耐性乗算とは独立した power_bonus_element_ids を参照）
		// 旧互換: power_bonus_element_ids が空で refer_element_power_bonus == true の場合のみ resist_element_ids を参照
		double power_mult = 1.0;
		if (p_actor.is_valid()) {
			godot::PackedStringArray power_elems = status_data->get_power_bonus_element_ids();
			if (power_elems.is_empty() && status_data->get_refer_element_power_bonus()) {
				power_elems = status_data->get_resist_element_ids();
			}
			double best_power = 1.0;
			bool found_elem = false;
			for (int64_t ei = 0; ei < power_elems.size(); ++ei) {
				const godot::String eid = power_elems[ei];
				if (eid.is_empty()) {
					continue;
				}
				const double pm = std::max(0.0, 1.0 + p_actor->get_element_power_bonus(eid));
				if (!found_elem || pm > best_power) {
					best_power = pm;
					found_elem = true;
				}
			}
			if (found_elem) {
				power_mult = best_power;
			}
		}

		double effective_chance = entry->get_chance() * resist_mult * power_mult;
		// 状態付与率スクリプト（既存の最終付与率を success として評価、エラー時は既存値へフォールバック）
		const godot::Ref<GameSystemDatabase> sys_db = get_effective_system_db();
		if (sys_db.is_valid() && !sys_db->get_status_inflict_rate_script().strip_edges().is_empty()) {
			FormulaContext fctx = make_formula_context(FORMULA_MODE_STATUS_INFLICT_RATE, p_actor, p_target);
			fctx.status_success = effective_chance;
			double script_chance = 0.0;
			if (evaluate_formula_with_warning(sys_db->get_status_inflict_rate_script(), fctx, "状態付与率スクリプト", script_chance)) {
				effective_chance = script_chance;
			}
		}
		if (!roll_chance(effective_chance)) {
			continue;
		}

		// 持続ターン算出ヘルパー
		auto compute_duration_for_status = [&](const godot::Ref<StatusEffectData> &p_st, int32_t p_override) -> int32_t {
			if (!p_st.is_valid()) {
				return 0;
			}
			const bool st_debuff = p_st->get_is_debuff();
			int32_t final_turns = 0;
			if (p_override > 0) {
				final_turns = st_debuff ? (p_override + turn_bonus - turn_reduce) : std::max(1, p_override + turn_bonus);
			} else if (p_st->get_is_permanent()) {
				return -1; // 永久持続
			} else {
				const int32_t base_turns = roll_int_range(p_st->get_min_duration(), p_st->get_max_duration());
				final_turns = st_debuff ? (base_turns + turn_bonus - turn_reduce) : std::max(1, base_turns + turn_bonus);
			}
			final_turns = std::max(0, final_turns);
			// 状態ターン数スクリプト（既存の最終持続ターン数を turn として評価、エラー時は既存値へフォールバック）
			if (sys_db.is_valid() && !sys_db->get_status_duration_script().strip_edges().is_empty()) {
				FormulaContext fctx = make_formula_context(FORMULA_MODE_STATUS_DURATION, p_actor, p_target);
				fctx.status_turn = static_cast<double>(final_turns);
				double script_turns = 0.0;
				if (evaluate_formula_with_warning(sys_db->get_status_duration_script(), fctx, "状態ターン数スクリプト", script_turns)) {
					final_turns = std::max<int32_t>(0, static_cast<int32_t>(std::lround(script_turns)));
				}
			}
			return final_turns;
		};

		// 重複時の変化・解除ルール評価:
		// 対象に現在付与中の状態異常の overlap_rules に incoming_id が一致した場合、
		// 元の状態と incoming 状態は通常付与されず、変化先状態へ変化（空なら元状態を解除のみ）する。
		const godot::String incoming_id = entity_status->get_status_id();
		bool overlap_handled = false;
		const std::vector<godot::Ref<StatusEffectData>> active_statuses = p_target->get_active_status_data_list();
		struct OverlapMatch {
			godot::Ref<StatusEffectData> existing_status;
			godot::String result_status_id;
		};
		std::vector<OverlapMatch> overlap_matches;
		for (const auto &existing_st : active_statuses) {
			if (!existing_st.is_valid()) {
				continue;
			}
			const godot::TypedArray<StatusOverlapEntry> rules = existing_st->get_overlap_rules();
			for (int64_t ri = 0; ri < rules.size(); ++ri) {
				const godot::Ref<StatusOverlapEntry> rule = rules[ri];
				if (rule.is_valid() && rule->get_trigger_status_id() == incoming_id) {
					overlap_matches.push_back({ existing_st, rule->get_result_status_id() });
					break;
				}
			}
		}

		if (!overlap_matches.empty()) {
			overlap_handled = true;
			for (const auto &m : overlap_matches) {
				const godot::String existing_id = m.existing_status->get_status_id();
				const godot::String res_id = m.result_status_id;
				if (res_id.is_empty()) {
					// 解除のみ（incoming 状態も付与されない）
					godot::Ref<StatusEffectData> removed_data;
					godot::String removed_name;
					if (p_target->remove_status_effect_with_data(existing_id, removed_data, removed_name)) {
						if (p_removed_names != nullptr) {
							p_removed_names->push_back(removed_name.is_empty() ? existing_id : removed_name);
						}
						const godot::String rem_msg = pick_remove_message(p_target, removed_data.is_valid() ? removed_data : m.existing_status);
						if (!rem_msg.is_empty()) {
							r_status_messages.push_back(rem_msg);
						}
					}
					continue;
				}

				const godot::Ref<StatusEffectData> result_st = p_status_db->get_status_effect_by_id(res_id);
				if (!result_st.is_valid()) {
					continue;
				}
				const godot::Ref<StatusEffectData> resolved_res_entity = p_status_db->resolve_shared_target_status(result_st->get_status_id());
				const godot::Ref<StatusEffectData> result_entity = resolved_res_entity.is_valid() ? resolved_res_entity : result_st;

				// 既存状態と別状態へ変化する場合は既存状態を除去してから変化先を付与
				if (result_entity->get_status_id() != existing_id) {
					p_target->remove_status_effect(existing_id);
				}

				if (result_entity->get_instant_death_mode() == INSTANT_DEATH_KO) {
					const godot::String apply_msg = pick_apply_message(p_target, result_st);
					if (!apply_msg.is_empty()) {
						r_status_messages.push_back(apply_msg);
					}
					r_applied_names.push_back(result_entity->get_display_name());
					r_applied_turns.push_back(0);
					bool ko_auto_revived = false;
					std::vector<godot::Ref<StatusEffectData>> ko_removed;
					{
						BattlerState::ScopedWeaponFilterPause target_pause(p_target.ptr());
						p_target->force_knockout(ko_auto_revived, ko_removed);
					}
					if (ko_auto_revived) {
						r_auto_revived = true;
					}
					handle_removed_statuses(
							p_actor,
							p_target,
							ko_removed,
							false,
							p_status_db,
							r_applied_names,
							r_applied_turns,
							r_status_messages,
							r_auto_revived,
							p_chain_depth + 1);
					if (!p_target->is_alive()) {
						return;
					}
					continue;
				}

				const int32_t result_turns = compute_duration_for_status(result_st, entry->get_duration_override());
				if (result_turns == 0) {
					continue;
				}
				const std::vector<StatusEffectSnapshot> snaps = compute_status_effect_snapshots(p_actor, result_st);
				{
					BattlerState::ScopedWeaponFilterPause target_pause(p_target.ptr());
					p_target->add_or_refresh_status_effect_snapshots(result_entity, result_turns, is_self, snaps);
				}
				if (result_st->get_reset_atb_on_apply()) {
					p_target->reset_atb();
					if (active_atb_reset_fn) {
						active_atb_reset_fn(p_target->get_instance_id());
					}
					if (p_atb_reset != nullptr) {
						*p_atb_reset = true;
					}
				}
				r_applied_names.push_back(result_entity->get_display_name());
				r_applied_turns.push_back(result_turns);
				if (result_st->get_is_debuff() || result_entity->get_is_debuff()) {
					if (p_applied_debuff != nullptr) {
						*p_applied_debuff = true;
					}
				} else {
					if (p_applied_buff != nullptr) {
						*p_applied_buff = true;
					}
				}
				const godot::String apply_msg = pick_apply_message(p_target, result_st);
				if (!apply_msg.is_empty()) {
					r_status_messages.push_back(apply_msg);
				}
				if (p_chain_depth < 32 && p_target->is_alive() && !result_st->get_simultaneous_status_inflicts().is_empty()) {
					const std::string res_id_std(result_st->get_status_id().utf8().get_data());
					visited->insert(status_id_std);
					visited->insert(res_id_std);
					apply_status_inflict_list(
							p_actor,
							p_target,
							result_st->get_simultaneous_status_inflicts(),
							p_status_db,
							r_applied_names,
							r_applied_turns,
							r_status_messages,
							r_auto_revived,
							p_ignore_status_resist,
							p_ignore_status_weakness,
							p_ignore_element_resist,
							p_ignore_element_weakness,
							p_chain_depth + 1,
							p_removed_names,
							p_ignore_self_status_resist,
							visited,
							p_applied_buff,
							p_applied_debuff,
							p_atb_reset);
				}
			}
		}

		if (overlap_handled) {
			continue;
		}

		// 即死状態モード2（なったらHPを0にして戦闘不能に）
		if (instant_death_mode == INSTANT_DEATH_KO) {
			const godot::String apply_msg = pick_apply_message(p_target, status_data);
			if (!apply_msg.is_empty()) {
				r_status_messages.push_back(apply_msg);
			}
			r_applied_names.push_back(entity_status->get_display_name());
			r_applied_turns.push_back(0);

			bool ko_auto_revived = false;
			std::vector<godot::Ref<StatusEffectData>> ko_removed;
			{
				BattlerState::ScopedWeaponFilterPause target_pause(p_target.ptr());
				p_target->force_knockout(ko_auto_revived, ko_removed);
			}
			if (ko_auto_revived) {
				r_auto_revived = true;
			}
			handle_removed_statuses(
					p_actor,
					p_target,
					ko_removed,
					false,
					p_status_db,
					r_applied_names,
					r_applied_turns,
					r_status_messages,
					r_auto_revived,
					p_chain_depth + 1);
			if (!p_target->is_alive()) {
				return;
			}
			continue;
		}

		// 持続ターン決定:
		// duration_override >= 1 指定時は永久持続状態であっても有限持続になる
		const int32_t final_turns = compute_duration_for_status(status_data, entry->get_duration_override());
		if (final_turns == 0) {
			continue;
		}

		const std::vector<StatusEffectSnapshot> snaps = compute_status_effect_snapshots(p_actor, status_data);
		{
			BattlerState::ScopedWeaponFilterPause target_pause(p_target.ptr());
			p_target->add_or_refresh_status_effect_snapshots(entity_status, final_turns, is_self, snaps);
		}
		if (status_data->get_reset_atb_on_apply()) {
			p_target->reset_atb();
			if (active_atb_reset_fn) {
				active_atb_reset_fn(p_target->get_instance_id());
			}
			if (p_atb_reset != nullptr) {
				*p_atb_reset = true;
			}
		}
		r_applied_names.push_back(entity_status->get_display_name());
		r_applied_turns.push_back(final_turns);
		if (is_debuff || entity_status->get_is_debuff()) {
			if (p_applied_debuff != nullptr) {
				*p_applied_debuff = true;
			}
		} else {
			if (p_applied_buff != nullptr) {
				*p_applied_buff = true;
			}
		}
		const godot::String apply_msg = pick_apply_message(p_target, status_data);
		if (!apply_msg.is_empty()) {
			r_status_messages.push_back(apply_msg);
		}
		// 同時付与状態（同一チェーン内 visited ガードによる相互参照無限ループ防止付き）
		visited->insert(status_id_std);
		if (p_chain_depth < 32 && p_target->is_alive() && !status_data->get_simultaneous_status_inflicts().is_empty()) {
			apply_status_inflict_list(
					p_actor,
					p_target,
					status_data->get_simultaneous_status_inflicts(),
					p_status_db,
					r_applied_names,
					r_applied_turns,
					r_status_messages,
					r_auto_revived,
					p_ignore_status_resist,
					p_ignore_status_weakness,
					p_ignore_element_resist,
					p_ignore_element_weakness,
					p_chain_depth + 1,
					p_removed_names,
					p_ignore_self_status_resist,
					visited,
					p_applied_buff,
					p_applied_debuff,
					p_atb_reset);
		}
	}
}

void BattleCalculator::apply_status_remove_list(
		const godot::Ref<BattlerState> &p_actor,
		const godot::Ref<BattlerState> &p_target,
		const godot::TypedArray<StatusRemoveEntry> &p_entries,
		const godot::Ref<StatusEffectDatabase> &p_status_db,
		std::vector<godot::String> &r_removed_names,
		std::vector<godot::String> &r_applied_names,
		std::vector<int32_t> &r_applied_turns,
		std::vector<godot::String> &r_status_messages,
		bool &r_auto_revived) {
	if (!p_target.is_valid() || p_entries.is_empty()) {
		return;
	}
	std::vector<godot::Ref<StatusEffectData>> manually_removed;
	for (int64_t i = 0; i < p_entries.size(); ++i) {
		const godot::Ref<StatusRemoveEntry> entry = p_entries[i];
		if (!entry.is_valid() || entry->get_status_id().is_empty()) {
			continue;
		}
		if (!p_target->has_status_effect(entry->get_status_id())) {
			continue;
		}
		if (!roll_chance(entry->get_chance())) {
			continue;
		}
		godot::Ref<StatusEffectData> removed_data;
		godot::String removed_name;
		if (p_target->remove_status_effect_with_data(entry->get_status_id(), removed_data, removed_name)) {
			r_removed_names.push_back(removed_name.is_empty() ? entry->get_status_id() : removed_name);
			if (removed_data.is_valid()) {
				manually_removed.push_back(removed_data);
			}
		}
	}
	handle_removed_statuses(
			p_actor,
			p_target,
			manually_removed,
			true,
			p_status_db,
			r_applied_names,
			r_applied_turns,
			r_status_messages,
			r_auto_revived,
			0);
}

void BattleCalculator::try_apply_legacy_status_and_modifier(
		const godot::Ref<BattlerState> &p_actor,
		const godot::Ref<BattlerState> &p_target,
		const godot::Ref<BattleAction> &p_action,
		const godot::Ref<StatusEffectDatabase> &p_status_db,
		TargetEffectResult &r_effect,
		bool p_ignore_status_resist,
		bool p_ignore_status_weakness,
		bool p_ignore_element_resist,
		bool p_ignore_element_weakness) {
	if (!p_action.is_valid() || !p_target.is_valid() || !p_target->is_alive()) {
		return;
	}

	// 旧 status_effect_ids 互換
	const godot::PackedStringArray legacy_ids = p_action->get_status_effect_ids();
	const bool ignore_self_res = p_action->get_ignore_self_status_resistance();
	if (!legacy_ids.is_empty() && p_status_db.is_valid()) {
		godot::TypedArray<StatusInflictEntry> converted;
		for (int64_t i = 0; i < legacy_ids.size(); ++i) {
			godot::Ref<StatusInflictEntry> e;
			e.instantiate();
			e->set_status_id(legacy_ids[i]);
			e->set_chance(p_action->get_status_effect_chance());
			e->set_duration_override(p_action->get_status_effect_duration_override());
			converted.push_back(e);
		}
		apply_status_inflict_list(
				p_actor,
				p_target,
				converted,
				p_status_db,
				r_effect.applied_status_names,
				r_effect.applied_status_turns,
				r_effect.status_messages,
				r_effect.auto_revived,
				p_ignore_status_resist,
				p_ignore_status_weakness,
				p_ignore_element_resist,
				p_ignore_element_weakness,
				0,
				&r_effect.removed_status_names,
				ignore_self_res,
				nullptr,
				&r_effect.applied_buff_status,
				&r_effect.applied_debuff_status);
	}

	// 旧単体 modifier_* 互換（不利な変化のみ状態異常耐性/弱点を適用）
	if (p_action->has_modifier()) {
		const bool is_debuff_mod = (p_action->get_modifier_multiplier() < 1.0)
				|| (p_action->get_modifier_flat_bonus() < 0)
				|| (p_action->get_modifier_flat_rate_bonus() < 0.0);
		if (p_target->is_invincible() && is_debuff_mod) {
			return;
		}
		const bool is_self = (p_actor.is_valid() && p_actor->get_instance_id() == p_target->get_instance_id());
		double resist = (is_debuff_mod && !(is_self && ignore_self_res)) ? p_target->get_status_resistance(p_action->get_modifier_id()) : 0.0;
		if (p_ignore_status_resist && resist > 0.0) {
			resist = 0.0;
		}
		if (p_ignore_status_weakness && resist < 0.0) {
			resist = 0.0;
		}
		double effective_chance = p_action->get_modifier_chance() * std::max(0.0, 1.0 - resist);
		const godot::Ref<GameSystemDatabase> sys_db = get_effective_system_db();
		if (sys_db.is_valid() && !sys_db->get_status_inflict_rate_script().strip_edges().is_empty()) {
			FormulaContext fctx = make_formula_context(FORMULA_MODE_STATUS_INFLICT_RATE, p_actor, p_target);
			fctx.status_success = effective_chance;
			double script_chance = 0.0;
			if (evaluate_formula_with_warning(sys_db->get_status_inflict_rate_script(), fctx, "状態付与率スクリプト", script_chance)) {
				effective_chance = script_chance;
			}
		}
		if (roll_chance(effective_chance)) {
			const int32_t turn_bonus = p_actor.is_valid() ? p_actor->get_effective_inflict_status_turn_bonus() : 0;
			const int32_t turn_reduce = p_target->get_effective_receive_status_turn_reduction();
			int32_t final_turns = std::max(0, p_action->get_modifier_duration() + turn_bonus - turn_reduce);
			if (sys_db.is_valid() && !sys_db->get_status_duration_script().strip_edges().is_empty()) {
				FormulaContext fctx = make_formula_context(FORMULA_MODE_STATUS_DURATION, p_actor, p_target);
				fctx.status_turn = static_cast<double>(final_turns);
				double script_turns = 0.0;
				if (evaluate_formula_with_warning(sys_db->get_status_duration_script(), fctx, "状態ターン数スクリプト", script_turns)) {
					final_turns = std::max<int32_t>(0, static_cast<int32_t>(std::lround(script_turns)));
				}
			}
			if (final_turns > 0) {
				StatusModifier mod;
				mod.modifier_id = p_action->get_modifier_id();
				mod.display_name = p_action->get_modifier_name().is_empty() ? p_action->get_action_name() : p_action->get_modifier_name();
				mod.stat_type = p_action->get_modifier_stat();
				mod.multiplier = p_action->get_modifier_multiplier();
				mod.flat_bonus = p_action->get_modifier_flat_bonus();
				mod.flat_rate_bonus = p_action->get_modifier_flat_rate_bonus();
				mod.remaining_turns = final_turns;
				mod.just_applied = (p_actor.is_valid() && p_actor->get_instance_id() == p_target->get_instance_id());
				p_target->add_or_refresh_modifier(mod);
				r_effect.modifier_applied = true;
				if (mod.is_buff()) {
					r_effect.applied_buff_status = true;
				}
				if (mod.is_debuff()) {
					r_effect.applied_debuff_status = true;
				}
				r_effect.applied_modifier_name = mod.display_name;
				r_effect.applied_modifier_turns = mod.remaining_turns;
			}
		}
	}
}

double BattleCalculator::resolve_ref_attack(
		const godot::Ref<BattlerState> &p_actor,
		const godot::Ref<BattleAction> &p_action) const {
	if (!p_actor.is_valid() || !p_action.is_valid()) {
		return 0.0;
	}
	const godot::TypedArray<StatReferenceEntry> refs = p_action->get_attack_stat_refs();
	if (!refs.is_empty()) {
		return p_actor->evaluate_stat_references(refs);
	}
	// 未設定時は行動種別・ダメージタイプに応じたデフォルト能力値を参照
	const int32_t act_type = p_action->get_action_type();
	const int32_t dmg_type = p_action->get_damage_type();
	if (act_type == ACTION_TYPE_SKILL_MAGIC || act_type == ACTION_TYPE_HEAL || dmg_type == DAMAGE_TYPE_MAGIC) {
		return static_cast<double>(p_actor->get_effective_magic_attack());
	}
	return static_cast<double>(p_actor->get_effective_attack());
}

double BattleCalculator::resolve_ref_defense(
		const godot::Ref<BattlerState> &p_target,
		const godot::Ref<BattleAction> &p_action) const {
	if (!p_target.is_valid() || !p_action.is_valid()) {
		return 0.0;
	}
	const godot::TypedArray<StatReferenceEntry> refs = p_action->get_defense_stat_refs();
	if (!refs.is_empty()) {
		return p_target->evaluate_stat_references(refs);
	}
	const int32_t act_type = p_action->get_action_type();
	const int32_t dmg_type = p_action->get_damage_type();
	if (act_type == ACTION_TYPE_SKILL_MAGIC || dmg_type == DAMAGE_TYPE_MAGIC) {
		return static_cast<double>(p_target->get_effective_magic_defense());
	}
	return static_cast<double>(p_target->get_effective_defense());
}

int32_t BattleCalculator::compute_skill_damage(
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
		bool p_filter_by_weapon,
		const godot::Ref<EquipmentData> &p_weapon,
		double p_dual_wield_multiplier,
		int32_t p_consumed_gold,
		int64_t p_consumed_var) {
	const double atk_mult = p_action->get_attack_power_multiplier();
	const double def_mult = p_action->get_defense_power_multiplier();
	const int32_t base_pow = p_action->get_base_power();
	const double curr_hp_rate = p_action->get_current_hp_power_rate();
	const double max_hp_rate = p_action->get_max_hp_power_rate();
	const double consumed_part = compute_hp_consumed_bonus(p_action, p_consumed_hp, p_consumed_mp, p_consumed_tp, p_consumed_gold, p_consumed_var);
	const godot::String hp_script = p_action->get_hp_damage_script().strip_edges();

	// ガード・クリティカルはMP/TPダメージにも引き継げるよう先に評価
	const int32_t dmg_type = p_action->get_damage_type();
	bool state_or_manual_guard = false;
	{
		BattlerState::ScopedWeaponFilterPause target_pause(p_target.ptr());
		state_or_manual_guard = !p_action->get_ignore_guard_state() && p_target->is_effective_guarding();
	}
	r_is_passive_guard = false;
	r_is_guarded = state_or_manual_guard;

	if (dmg_type == DAMAGE_TYPE_PHYSICAL) {
		const bool ignore_grd = p_action->get_ignore_guard()
				|| (p_action->get_affected_by_weapon() && p_actor.is_valid() && p_actor->get_ignore_weapon_guard_for_weapon(p_filter_by_weapon, p_weapon));
		if (!state_or_manual_guard && !ignore_grd) {
			BattlerState::ScopedWeaponFilterPause target_pause(p_target.ptr());
			r_is_passive_guard = roll_chance(p_target->get_effective_guard_rate());
		}
		r_is_guarded = state_or_manual_guard || r_is_passive_guard;
	}

	r_is_critical = false;
	if (p_action->get_can_critical()) {
		const double actor_cri = p_actor->get_effective_critical_rate();
		const double skill_cri = p_action->get_skill_critical_rate();
		double target_cri = 0.0;
		double target_cev = 0.0;
		{
			BattlerState::ScopedWeaponFilterPause target_pause(p_target.ptr());
			target_cri = p_target->get_effective_critical_rate();
			target_cev = p_target->get_effective_critical_nullify_rate();
		}
		const double crit_sum = skill_cri + actor_cri;
		const double nullify_factor = std::clamp(1.0 - target_cev, 0.0, 1.0);
		double actual_crit_rate = std::clamp(crit_sum * nullify_factor, 0.0, 1.0);

		// クリティカル率スクリプト（空欄で既存計算を維持／指定時は計算を上書き、エラー時は警告を出してフォールバック）
		const godot::Ref<GameSystemDatabase> sys_db = get_effective_system_db();
		if (sys_db.is_valid() && !sys_db->get_critical_rate_script().strip_edges().is_empty()) {
			FormulaContext fctx = make_formula_context(FORMULA_MODE_CRITICAL_RATE, p_actor, p_target);
			fctx.actor_cri = actor_cri;
			fctx.actor_cev = p_actor->get_effective_critical_nullify_rate();
			fctx.target_cri = target_cri;
			fctx.target_cev = target_cev;
			fctx.skillcri = skill_cri;
			double script_cri = 0.0;
			if (evaluate_formula_with_warning(sys_db->get_critical_rate_script(), fctx, "クリティカル率スクリプト", script_cri)) {
				actual_crit_rate = std::clamp(script_cri, 0.0, 1.0);
			}
		}
		r_is_critical = roll_chance(actual_crit_rate);
	}

	// HPダメージ要素が一切設定されていない場合（MP/TPダメージ専用スキル等）は 0 を返す
	if (hp_script.is_empty() && atk_mult <= 0.0 && base_pow <= 0 && curr_hp_rate <= 0.0 && max_hp_rate <= 0.0 && consumed_part <= 0.0) {
		return 0;
	}

	double atk_stat_rate = 2.0;
	double def_stat_rate = 1.0;
	compute_stat_rates(r_is_critical, atk_stat_rate, def_stat_rate);
	const double dw_mult = std::max(0.0, p_dual_wield_multiplier);

	bool used_script = false;
	double raw_damage = 0.0;
	if (!hp_script.is_empty()) {
		double script_val = 0.0;
		if (evaluate_damage_script(hp_script, p_actor, p_target, r_is_critical, "HPダメージスクリプト", script_val)) {
			used_script = true;
			// スクリプト戻り値自体はそのまま扱い、後段で別途二刀流時威力倍率を掛ける
			raw_damage = std::max(0.0, script_val) * dw_mult;
			if (raw_damage <= 0.0) {
				return 0;
			}
		}
	}

	if (!used_script) {
		if (atk_mult <= 0.0 && base_pow <= 0 && curr_hp_rate <= 0.0 && max_hp_rate <= 0.0 && consumed_part <= 0.0) {
			return 0;
		}
		const double ref_atk = resolve_ref_attack(p_actor, p_action);
		double ref_def = 0.0;
		double ratio_part = 0.0;
		{
			BattlerState::ScopedWeaponFilterPause target_pause(p_target.ptr());
			ref_def = resolve_ref_defense(p_target, p_action);
			ratio_part = static_cast<double>(p_target->get_current_hp()) * curr_hp_rate
					+ static_cast<double>(p_target->get_max_hp()) * max_hp_rate;
		}
		// 能力値分ダメージ = max(0, 固定ダメージ + (攻撃側能力値 * 攻撃側能力値倍率 - (防御側能力値 * 防御側能力値倍率) * 防御力倍率) * 攻撃力倍率)
		const double stat_part = std::max(0.0,
				static_cast<double>(base_pow)
						+ (ref_atk * atk_stat_rate - (ref_def * def_stat_rate) * def_mult) * atk_mult);
		// 二刀流時補正 = 能力値分ダメージ * 二刀流時威力倍率（右手・非二刀流は 1.0）
		const double dual_adjusted_stat = stat_part * dw_mult;
		if (dw_mult <= 0.0 && ratio_part <= 0.0 && consumed_part <= 0.0) {
			return 0;
		}
		raw_damage = std::max(1.0, dual_adjusted_stat + ratio_part + consumed_part);
	}

	double default_bonus_mult = 1.0;
	double reduction_mult = 1.0;
	if (dmg_type == DAMAGE_TYPE_PHYSICAL) {
		default_bonus_mult = std::max(0.1, 1.0 + p_actor->get_effective_physical_damage_bonus_rate());
		BattlerState::ScopedWeaponFilterPause target_pause(p_target.ptr());
		reduction_mult = std::max(0.0, 1.0 - p_target->get_effective_physical_damage_reduction_rate());
	} else if (dmg_type == DAMAGE_TYPE_MAGIC) {
		default_bonus_mult = std::max(0.1, 1.0 + p_actor->get_effective_magic_damage_bonus_rate());
		BattlerState::ScopedWeaponFilterPause target_pause(p_target.ptr());
		reduction_mult = std::max(0.0, 1.0 - p_target->get_effective_magic_damage_reduction_rate());
	}
	raw_damage *= resolve_damage_rate_multiplier(p_actor, p_action, default_bonus_mult);

	double guard_mult = 1.0;
	if (r_is_guarded) {
		BattlerState::ScopedWeaponFilterPause target_pause(p_target.ptr());
		guard_mult = state_or_manual_guard
				? p_target->get_effective_guard_damage_multiplier()
				: guard_damage_multiplier;
		raw_damage *= guard_mult;
	}

	const double eff_elem_resist = (r_is_critical && critical_ignore_element_resist && p_element_resist_multiplier < 1.0)
			? 1.0
			: p_element_resist_multiplier;

	raw_damage *= reduction_mult * eff_elem_resist * p_effective_multiplier * roll_variance(p_action->get_hp_damage_variance());
	raw_damage *= p_element_power_multiplier;

	if (eff_elem_resist == 0.0 || p_element_power_multiplier == 0.0 || reduction_mult <= 0.0 || p_effective_multiplier <= 0.0 || guard_mult <= 0.0) {
		return 0;
	}
	if (raw_damage < 0.0) {
		return std::min(-1, static_cast<int32_t>(std::lround(raw_damage)));
	}
	int32_t final_dmg = used_script
			? std::max(0, static_cast<int32_t>(std::lround(raw_damage)))
			: std::max(1, static_cast<int32_t>(std::lround(raw_damage)));
	if (p_action->get_hp_max_damage() > 0) {
		final_dmg = std::min(final_dmg, p_action->get_hp_max_damage());
	}
	return final_dmg;
}

int32_t BattleCalculator::compute_mp_damage(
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
		double p_dual_wield_multiplier,
		int32_t p_consumed_gold,
		int64_t p_consumed_var) {
	const double atk_mult = p_action->get_mp_attack_power_multiplier();
	const double def_mult = p_action->get_mp_defense_power_multiplier();
	const int32_t base_pow = p_action->get_mp_base_power();
	const double curr_rate = p_action->get_current_mp_power_rate();
	const double max_rate = p_action->get_max_mp_power_rate();
	const double consumed_part = compute_mp_consumed_bonus(p_action, p_consumed_hp, p_consumed_mp, p_consumed_tp, p_consumed_gold, p_consumed_var);
	const godot::String mp_script = p_action->get_mp_damage_script().strip_edges();

	if (mp_script.is_empty() && atk_mult <= 0.0 && base_pow <= 0 && curr_rate <= 0.0 && max_rate <= 0.0 && consumed_part <= 0.0) {
		return 0;
	}

	double atk_stat_rate = 2.0;
	double def_stat_rate = 1.0;
	compute_stat_rates(p_is_heal ? false : p_is_critical, atk_stat_rate, def_stat_rate);
	const double dw_mult = std::max(0.0, p_dual_wield_multiplier);

	if (p_is_heal) {
		if (p_effective_multiplier <= 0.0) {
			return 0;
		}
		bool used_script = false;
		double raw = 0.0;
		if (!mp_script.is_empty()) {
			double script_val = 0.0;
			if (evaluate_damage_script(mp_script, p_actor, p_target, false, "MPダメージスクリプト", script_val)) {
				used_script = true;
				raw = std::max(0.0, script_val);
				if (raw <= 0.0) {
					return 0;
				}
			}
		}
		if (!used_script) {
			if (atk_mult <= 0.0 && base_pow <= 0 && curr_rate <= 0.0 && max_rate <= 0.0 && consumed_part <= 0.0) {
				return 0;
			}
			const double ref_atk = resolve_ref_attack(p_actor, p_action);
			double ratio_part = 0.0;
			{
				BattlerState::ScopedWeaponFilterPause target_pause(p_target.ptr());
				ratio_part = static_cast<double>(p_target->get_current_mp()) * curr_rate
						+ static_cast<double>(p_target->get_max_mp()) * max_rate;
			}
			raw = std::max(1.0, ref_atk * atk_mult + ratio_part + consumed_part + static_cast<double>(base_pow));
		}
		const double heal_bonus = resolve_damage_rate_multiplier(p_actor, p_action, std::max(0.1, 1.0 + p_actor->get_effective_heal_bonus_rate()));
		int32_t val = used_script
				? std::max(0, static_cast<int32_t>(std::lround(raw * heal_bonus * p_effective_multiplier * roll_variance(p_action->get_mp_damage_variance()))))
				: std::max(1, static_cast<int32_t>(std::lround(raw * heal_bonus * p_effective_multiplier * roll_variance(p_action->get_mp_damage_variance()))));
		if (p_action->get_mp_max_damage() > 0) {
			val = std::min(val, p_action->get_mp_max_damage());
		}
		return val;
	}

	bool used_script = false;
	double raw_dmg = 0.0;
	if (!mp_script.is_empty()) {
		double script_val = 0.0;
		if (evaluate_damage_script(mp_script, p_actor, p_target, p_is_critical, "MPダメージスクリプト", script_val)) {
			used_script = true;
			raw_dmg = std::max(0.0, script_val) * dw_mult;
			if (raw_dmg <= 0.0) {
				return 0;
			}
		}
	}

	if (!used_script) {
		if (atk_mult <= 0.0 && base_pow <= 0 && curr_rate <= 0.0 && max_rate <= 0.0 && consumed_part <= 0.0) {
			return 0;
		}
		const double ref_atk = resolve_ref_attack(p_actor, p_action);
		double ref_def = 0.0;
		double ratio_part = 0.0;
		{
			BattlerState::ScopedWeaponFilterPause target_pause(p_target.ptr());
			ref_def = resolve_ref_defense(p_target, p_action);
			ratio_part = static_cast<double>(p_target->get_current_mp()) * curr_rate
					+ static_cast<double>(p_target->get_max_mp()) * max_rate;
		}
		const double stat_part = std::max(0.0,
				static_cast<double>(base_pow)
						+ (ref_atk * atk_stat_rate - (ref_def * def_stat_rate) * def_mult) * atk_mult);
		const double dual_adjusted_stat = stat_part * dw_mult;
		if (dw_mult <= 0.0 && ratio_part <= 0.0 && consumed_part <= 0.0) {
			return 0;
		}
		raw_dmg = std::max(1.0, dual_adjusted_stat + ratio_part + consumed_part);
	}

	const int32_t dmg_type = p_action->get_damage_type();
	double default_bonus_mult = 1.0;
	double reduction_mult = 1.0;
	if (dmg_type == DAMAGE_TYPE_PHYSICAL) {
		default_bonus_mult = std::max(0.1, 1.0 + p_actor->get_effective_physical_damage_bonus_rate());
		BattlerState::ScopedWeaponFilterPause target_pause(p_target.ptr());
		reduction_mult = std::max(0.0, 1.0 - p_target->get_effective_physical_damage_reduction_rate());
	} else if (dmg_type == DAMAGE_TYPE_MAGIC) {
		default_bonus_mult = std::max(0.1, 1.0 + p_actor->get_effective_magic_damage_bonus_rate());
		BattlerState::ScopedWeaponFilterPause target_pause(p_target.ptr());
		reduction_mult = std::max(0.0, 1.0 - p_target->get_effective_magic_damage_reduction_rate());
	}
	raw_dmg *= resolve_damage_rate_multiplier(p_actor, p_action, default_bonus_mult);
	double guard_mult = 1.0;
	if (p_is_guarded) {
		BattlerState::ScopedWeaponFilterPause target_pause(p_target.ptr());
		const bool state_guard = !p_action->get_ignore_guard_state() && p_target->is_effective_guarding();
		guard_mult = state_guard ? p_target->get_effective_guard_damage_multiplier() : guard_damage_multiplier;
		raw_dmg *= guard_mult;
	}
	const double eff_elem_resist = (p_is_critical && critical_ignore_element_resist && p_element_resist_multiplier < 1.0)
			? 1.0
			: p_element_resist_multiplier;
	raw_dmg *= reduction_mult * eff_elem_resist * p_effective_multiplier * roll_variance(p_action->get_mp_damage_variance());
	raw_dmg *= p_element_power_multiplier;
	if (eff_elem_resist == 0.0 || p_element_power_multiplier == 0.0 || reduction_mult <= 0.0 || p_effective_multiplier <= 0.0 || guard_mult <= 0.0) {
		return 0;
	}
	if (raw_dmg < 0.0) {
		return std::min(-1, static_cast<int32_t>(std::lround(raw_dmg)));
	}
	int32_t final_mp_dmg = used_script
			? std::max(0, static_cast<int32_t>(std::lround(raw_dmg)))
			: std::max(1, static_cast<int32_t>(std::lround(raw_dmg)));
	if (p_action->get_mp_max_damage() > 0) {
		final_mp_dmg = std::min(final_mp_dmg, p_action->get_mp_max_damage());
	}
	return final_mp_dmg;
}

double BattleCalculator::compute_tp_damage(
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
		double p_dual_wield_multiplier,
		int32_t p_consumed_gold,
		int64_t p_consumed_var) {
	const double atk_mult = p_action->get_tp_attack_power_multiplier();
	const double def_mult = p_action->get_tp_defense_power_multiplier();
	const int32_t base_pow = p_action->get_tp_base_power();
	const double curr_rate = p_action->get_current_tp_power_rate();
	const double max_rate = p_action->get_max_tp_power_rate();
	const double consumed_part = compute_tp_consumed_bonus(p_action, p_consumed_hp, p_consumed_mp, p_consumed_tp, p_consumed_gold, p_consumed_var);
	const godot::String tp_script = p_action->get_tp_damage_script().strip_edges();

	if (tp_script.is_empty() && atk_mult <= 0.0 && base_pow <= 0 && curr_rate <= 0.0 && max_rate <= 0.0 && consumed_part <= 0.0) {
		return 0.0;
	}

	double atk_stat_rate = 2.0;
	double def_stat_rate = 1.0;
	compute_stat_rates(p_is_heal ? false : p_is_critical, atk_stat_rate, def_stat_rate);
	const double dw_mult = std::max(0.0, p_dual_wield_multiplier);

	if (p_is_heal) {
		if (p_effective_multiplier <= 0.0) {
			return 0.0;
		}
		bool used_script = false;
		double raw = 0.0;
		if (!tp_script.is_empty()) {
			double script_val = 0.0;
			if (evaluate_damage_script(tp_script, p_actor, p_target, false, "TPダメージスクリプト", script_val)) {
				used_script = true;
				raw = std::max(0.0, script_val);
				if (raw <= 0.0) {
					return 0.0;
				}
			}
		}
		if (!used_script) {
			if (atk_mult <= 0.0 && base_pow <= 0 && curr_rate <= 0.0 && max_rate <= 0.0 && consumed_part <= 0.0) {
				return 0.0;
			}
			const double ref_atk = resolve_ref_attack(p_actor, p_action);
			double ratio_part = 0.0;
			{
				BattlerState::ScopedWeaponFilterPause target_pause(p_target.ptr());
				ratio_part = p_target->get_current_tp() * curr_rate
						+ static_cast<double>(p_target->get_max_tp()) * max_rate;
			}
			raw = std::max(0.1, ref_atk * atk_mult + ratio_part + consumed_part + static_cast<double>(base_pow));
		}
		const double heal_bonus = resolve_damage_rate_multiplier(p_actor, p_action, std::max(0.1, 1.0 + p_actor->get_effective_heal_bonus_rate()));
		double val = used_script
				? std::max(0.0, std::round(raw * heal_bonus * p_effective_multiplier * roll_variance(p_action->get_tp_damage_variance()) * 10.0) / 10.0)
				: std::max(0.1, std::round(raw * heal_bonus * p_effective_multiplier * roll_variance(p_action->get_tp_damage_variance()) * 10.0) / 10.0);
		if (p_action->get_tp_max_damage() > 0.0) {
			val = std::min(val, p_action->get_tp_max_damage());
		}
		return val;
	}

	bool used_script = false;
	double raw_dmg = 0.0;
	if (!tp_script.is_empty()) {
		double script_val = 0.0;
		if (evaluate_damage_script(tp_script, p_actor, p_target, p_is_critical, "TPダメージスクリプト", script_val)) {
			used_script = true;
			raw_dmg = std::max(0.0, script_val) * dw_mult;
			if (raw_dmg <= 0.0) {
				return 0.0;
			}
		}
	}

	if (!used_script) {
		if (atk_mult <= 0.0 && base_pow <= 0 && curr_rate <= 0.0 && max_rate <= 0.0 && consumed_part <= 0.0) {
			return 0.0;
		}
		const double ref_atk = resolve_ref_attack(p_actor, p_action);
		double ref_def = 0.0;
		double ratio_part = 0.0;
		{
			BattlerState::ScopedWeaponFilterPause target_pause(p_target.ptr());
			ref_def = resolve_ref_defense(p_target, p_action);
			ratio_part = p_target->get_current_tp() * curr_rate
					+ static_cast<double>(p_target->get_max_tp()) * max_rate;
		}
		const double stat_part = std::max(0.0,
				static_cast<double>(base_pow)
						+ (ref_atk * atk_stat_rate - (ref_def * def_stat_rate) * def_mult) * atk_mult);
		const double dual_adjusted_stat = stat_part * dw_mult;
		if (dw_mult <= 0.0 && ratio_part <= 0.0 && consumed_part <= 0.0) {
			return 0.0;
		}
		raw_dmg = std::max(0.1, dual_adjusted_stat + ratio_part + consumed_part);
	}

	const int32_t dmg_type = p_action->get_damage_type();
	double default_bonus_mult = 1.0;
	double reduction_mult = 1.0;
	if (dmg_type == DAMAGE_TYPE_PHYSICAL) {
		default_bonus_mult = std::max(0.1, 1.0 + p_actor->get_effective_physical_damage_bonus_rate());
		BattlerState::ScopedWeaponFilterPause target_pause(p_target.ptr());
		reduction_mult = std::max(0.0, 1.0 - p_target->get_effective_physical_damage_reduction_rate());
	} else if (dmg_type == DAMAGE_TYPE_MAGIC) {
		default_bonus_mult = std::max(0.1, 1.0 + p_actor->get_effective_magic_damage_bonus_rate());
		BattlerState::ScopedWeaponFilterPause target_pause(p_target.ptr());
		reduction_mult = std::max(0.0, 1.0 - p_target->get_effective_magic_damage_reduction_rate());
	}
	raw_dmg *= resolve_damage_rate_multiplier(p_actor, p_action, default_bonus_mult);
	double guard_mult = 1.0;
	if (p_is_guarded) {
		BattlerState::ScopedWeaponFilterPause target_pause(p_target.ptr());
		const bool state_guard = !p_action->get_ignore_guard_state() && p_target->is_effective_guarding();
		guard_mult = state_guard ? p_target->get_effective_guard_damage_multiplier() : guard_damage_multiplier;
		raw_dmg *= guard_mult;
	}
	const double eff_elem_resist = (p_is_critical && critical_ignore_element_resist && p_element_resist_multiplier < 1.0)
			? 1.0
			: p_element_resist_multiplier;
	raw_dmg *= reduction_mult * eff_elem_resist * p_effective_multiplier * roll_variance(p_action->get_tp_damage_variance());
	raw_dmg *= p_element_power_multiplier;
	if (eff_elem_resist == 0.0 || p_element_power_multiplier == 0.0 || reduction_mult <= 0.0 || p_effective_multiplier <= 0.0 || guard_mult <= 0.0) {
		return 0.0;
	}
	double final_tp_dmg = std::round(raw_dmg * 10.0) / 10.0;
	if (final_tp_dmg > 0.0 && p_action->get_tp_max_damage() > 0.0) {
		final_tp_dmg = std::min(final_tp_dmg, p_action->get_tp_max_damage());
	}
	return final_tp_dmg;
}

int32_t BattleCalculator::compute_heal_amount(
		const godot::Ref<BattlerState> &p_actor,
		const godot::Ref<BattlerState> &p_target,
		const godot::Ref<BattleAction> &p_action,
		double p_effective_multiplier,
		int32_t p_consumed_hp,
		int32_t p_consumed_mp,
		double p_consumed_tp,
		int32_t p_consumed_gold,
		int64_t p_consumed_var) {
	// 行動種別が回復の場合は対象の防御力・抵抗力に影響されない
	const double atk_mult = p_action->get_attack_power_multiplier();
	const int32_t base_pow = p_action->get_base_power();
	const double curr_hp_rate = p_action->get_current_hp_power_rate();
	const double max_hp_rate = p_action->get_max_hp_power_rate();
	const double consumed_part = compute_hp_consumed_bonus(p_action, p_consumed_hp, p_consumed_mp, p_consumed_tp, p_consumed_gold, p_consumed_var);
	const godot::String hp_script = p_action->get_hp_damage_script().strip_edges();
	if ((hp_script.is_empty() && atk_mult <= 0.0 && base_pow <= 0 && curr_hp_rate <= 0.0 && max_hp_rate <= 0.0 && consumed_part <= 0.0) || p_effective_multiplier <= 0.0) {
		return 0;
	}

	bool used_script = false;
	double raw = 0.0;
	if (!hp_script.is_empty()) {
		double script_val = 0.0;
		if (evaluate_damage_script(hp_script, p_actor, p_target, false, "HPダメージスクリプト", script_val)) {
			used_script = true;
			raw = std::max(0.0, script_val);
			if (raw <= 0.0) {
				return 0;
			}
		}
	}

	if (!used_script) {
		if (atk_mult <= 0.0 && base_pow <= 0 && curr_hp_rate <= 0.0 && max_hp_rate <= 0.0 && consumed_part <= 0.0) {
			return 0;
		}
		const double ref_atk = resolve_ref_attack(p_actor, p_action);
		double ratio_part = 0.0;
		if (p_target.is_valid()) {
			BattlerState::ScopedWeaponFilterPause target_pause(p_target.ptr());
			ratio_part = static_cast<double>(p_target->get_current_hp()) * curr_hp_rate
					+ static_cast<double>(p_target->get_max_hp()) * max_hp_rate;
		}
		raw = std::max(1.0, ref_atk * atk_mult + ratio_part + consumed_part + static_cast<double>(base_pow));
	}

	const double heal_bonus = resolve_damage_rate_multiplier(p_actor, p_action, std::max(0.1, 1.0 + p_actor->get_effective_heal_bonus_rate()));
	int32_t val = used_script
			? std::max(0, static_cast<int32_t>(std::lround(raw * heal_bonus * p_effective_multiplier * roll_variance(p_action->get_hp_damage_variance()))))
			: std::max(1, static_cast<int32_t>(std::lround(raw * heal_bonus * p_effective_multiplier * roll_variance(p_action->get_hp_damage_variance()))));
	if (p_action->get_hp_max_damage() > 0) {
		val = std::min(val, p_action->get_hp_max_damage());
	}
	return val;
}

int32_t BattleCalculator::compute_item_effect_amount(
		const godot::Ref<BattlerState> &p_actor,
		const godot::Ref<BattleAction> &p_action) {
	const double mult = p_action->get_attack_power_multiplier();
	const double effective_mult = (mult > 0.0) ? mult : 1.0;
	const double base = static_cast<double>(p_action->get_base_power()) * effective_mult;
	const double rate_mult = resolve_damage_rate_multiplier(p_actor, p_action, std::max(0.0, p_actor->get_effective_item_effect_rate()));
	const double scaled = std::max(1.0, base) * rate_mult;
	return std::max(0, static_cast<int32_t>(std::lround(scaled)));
}

int32_t BattleCalculator::compute_item_hp_amount(
		const godot::Ref<BattlerState> &p_actor,
		const godot::Ref<BattlerState> &p_target,
		const godot::Ref<BattleAction> &p_action,
		int32_t p_consumed_hp,
		int32_t p_consumed_mp,
		double p_consumed_tp,
		int32_t p_consumed_gold,
		int64_t p_consumed_var,
		double p_dual_wield_multiplier) {
	const godot::String hp_script = p_action->get_hp_damage_script().strip_edges();
	const double consumed_part = compute_hp_consumed_bonus(p_action, p_consumed_hp, p_consumed_mp, p_consumed_tp, p_consumed_gold, p_consumed_var);
	const double curr_rate = p_action->get_current_hp_power_rate();
	const double max_rate = p_action->get_max_hp_power_rate();
	const int32_t base_pow = p_action->get_base_power();
	const double rate_mult = resolve_damage_rate_multiplier(p_actor, p_action, std::max(0.0, p_actor->get_effective_item_effect_rate()));

	if (!hp_script.is_empty()) {
		double script_val = 0.0;
		if (evaluate_damage_script(hp_script, p_actor, p_target, false, "HPダメージスクリプト", script_val)) {
			const double raw = std::max(0.0, script_val) * std::max(0.0, p_dual_wield_multiplier);
			if (raw <= 0.0 || rate_mult <= 0.0) {
				return 0;
			}
			return std::max(0, static_cast<int32_t>(std::lround(raw * rate_mult * roll_variance(p_action->get_hp_damage_variance()))));
		}
	}

	if (base_pow <= 0 && consumed_part <= 0.0 && curr_rate <= 0.0 && max_rate <= 0.0) {
		return 0;
	}
	const double mult = p_action->get_attack_power_multiplier();
	const double effective_mult = (mult > 0.0) ? mult : 1.0;
	double ratio_part = 0.0;
	if (p_target.is_valid()) {
		BattlerState::ScopedWeaponFilterPause target_pause(p_target.ptr());
		ratio_part = static_cast<double>(p_target->get_current_hp()) * curr_rate
				+ static_cast<double>(p_target->get_max_hp()) * max_rate;
	}
	const double base = static_cast<double>(base_pow) * effective_mult + ratio_part + consumed_part;
	return std::max(0, static_cast<int32_t>(std::lround(std::max(1.0, base) * rate_mult)));
}

int32_t BattleCalculator::compute_item_mp_amount(
		const godot::Ref<BattlerState> &p_actor,
		const godot::Ref<BattlerState> &p_target,
		const godot::Ref<BattleAction> &p_action,
		int32_t p_consumed_hp,
		int32_t p_consumed_mp,
		double p_consumed_tp,
		int32_t p_consumed_gold,
		int64_t p_consumed_var,
		double p_dual_wield_multiplier) {
	const godot::String mp_script = p_action->get_mp_damage_script().strip_edges();
	const double consumed_part = compute_mp_consumed_bonus(p_action, p_consumed_hp, p_consumed_mp, p_consumed_tp, p_consumed_gold, p_consumed_var);
	const double curr_rate = p_action->get_current_mp_power_rate();
	const double max_rate = p_action->get_max_mp_power_rate();
	const int32_t base_pow = p_action->get_mp_base_power();
	const double rate_mult = resolve_damage_rate_multiplier(p_actor, p_action, std::max(0.0, p_actor->get_effective_item_effect_rate()));

	if (!mp_script.is_empty()) {
		double script_val = 0.0;
		if (evaluate_damage_script(mp_script, p_actor, p_target, false, "MPダメージスクリプト", script_val)) {
			const double raw = std::max(0.0, script_val) * std::max(0.0, p_dual_wield_multiplier);
			if (raw <= 0.0 || rate_mult <= 0.0) {
				return 0;
			}
			return std::max(0, static_cast<int32_t>(std::lround(raw * rate_mult * roll_variance(p_action->get_mp_damage_variance()))));
		}
	}

	if (base_pow <= 0 && consumed_part <= 0.0 && curr_rate <= 0.0 && max_rate <= 0.0) {
		return 0;
	}
	const double mult = p_action->get_mp_attack_power_multiplier();
	const double effective_mult = (mult > 0.0) ? mult : 1.0;
	double ratio_part = 0.0;
	if (p_target.is_valid()) {
		BattlerState::ScopedWeaponFilterPause target_pause(p_target.ptr());
		ratio_part = static_cast<double>(p_target->get_current_mp()) * curr_rate
				+ static_cast<double>(p_target->get_max_mp()) * max_rate;
	}
	const double base = static_cast<double>(base_pow) * effective_mult + ratio_part + consumed_part;
	return std::max(0, static_cast<int32_t>(std::lround(std::max(1.0, base) * rate_mult)));
}

double BattleCalculator::compute_item_tp_amount(
		const godot::Ref<BattlerState> &p_actor,
		const godot::Ref<BattlerState> &p_target,
		const godot::Ref<BattleAction> &p_action,
		int32_t p_consumed_hp,
		int32_t p_consumed_mp,
		double p_consumed_tp,
		int32_t p_consumed_gold,
		int64_t p_consumed_var,
		double p_dual_wield_multiplier) {
	const godot::String tp_script = p_action->get_tp_damage_script().strip_edges();
	const double consumed_part = compute_tp_consumed_bonus(p_action, p_consumed_hp, p_consumed_mp, p_consumed_tp, p_consumed_gold, p_consumed_var);
	const double curr_rate = p_action->get_current_tp_power_rate();
	const double max_rate = p_action->get_max_tp_power_rate();
	const int32_t base_pow = p_action->get_tp_base_power();
	const double rate_mult = resolve_damage_rate_multiplier(p_actor, p_action, std::max(0.0, p_actor->get_effective_item_effect_rate()));

	if (!tp_script.is_empty()) {
		double script_val = 0.0;
		if (evaluate_damage_script(tp_script, p_actor, p_target, false, "TPダメージスクリプト", script_val)) {
			const double raw = std::max(0.0, script_val) * std::max(0.0, p_dual_wield_multiplier);
			if (raw <= 0.0 || rate_mult <= 0.0) {
				return 0.0;
			}
			return std::max(0.0, std::round(raw * rate_mult * roll_variance(p_action->get_tp_damage_variance()) * 10.0) / 10.0);
		}
	}

	if (base_pow <= 0 && consumed_part <= 0.0 && curr_rate <= 0.0 && max_rate <= 0.0) {
		return 0.0;
	}
	const double mult = p_action->get_tp_attack_power_multiplier();
	const double effective_mult = (mult > 0.0) ? mult : 1.0;
	double ratio_part = 0.0;
	if (p_target.is_valid()) {
		BattlerState::ScopedWeaponFilterPause target_pause(p_target.ptr());
		ratio_part = p_target->get_current_tp() * curr_rate
				+ static_cast<double>(p_target->get_max_tp()) * max_rate;
	}
	const double base = static_cast<double>(base_pow) * effective_mult + ratio_part + consumed_part;
	return std::max(0.0, std::round(std::max(0.1, base) * rate_mult * 10.0) / 10.0);
}

ActionExecutionResult BattleCalculator::execute_action(
		const godot::Ref<BattlerState> &p_actor,
		const godot::Ref<BattleAction> &p_action,
		const std::vector<godot::Ref<BattlerState>> &p_targets,
		const godot::Ref<StatusEffectDatabase> &p_status_db,
		int32_t p_current_turn,
		const godot::Ref<ConditionDatabase> &p_cond_db,
		const godot::Ref<TagConditionDatabase> &p_tag_db,
		int32_t p_effective_scope,
		const ActionExecuteContext &p_ctx) {
	ActionExecutionResult result;

	if (!p_actor.is_valid() || !p_action.is_valid()) {
		result.succeeded = false;
		result.failure_reason = "Invalid actor or action.";
		return result;
	}

	result.actor_id = p_actor->get_instance_id();
	result.action_type = p_action->get_action_type();
	result.damage_type = p_action->get_damage_type();
	result.skill_id = p_action->get_skill_id();
	result.action_name = p_action->get_action_name();
	result.use_cutin = p_action->get_use_cutin();

	// 使用時文章の展開 (%1 = スキル名, %2 = 発動者名)
	godot::String msg = p_action->get_use_message();
	if (!msg.is_empty()) {
		msg = msg.replace("%1", result.action_name).replace("%2", p_actor->get_display_name());
		result.use_message = msg;
	}

	if (!p_actor->is_alive() && !p_ctx.allow_dead_actor) {
		result.succeeded = false;
		result.failure_reason = "Actor is defeated.";
		return result;
	}

	if (p_action->get_action_type() == ACTION_TYPE_PASSIVE) {
		result.succeeded = false;
		result.failure_reason = "Passive skills cannot be manually executed.";
		return result;
	}

	// アイテムスロット制：有効時、味方が装備由来でない通常アイテムを使う場合はアイテムスロットへのセットが必須
	if (p_actor->get_team() == BATTLE_TEAM_PLAYER &&
			p_action->get_action_type() == ACTION_TYPE_ITEM &&
			p_action->get_used_equipment_id().is_empty()) {
		const godot::Ref<GameSystemDatabase> sys_db = p_ctx.system_db.is_valid() ? p_ctx.system_db : p_actor->get_game_system_database();
		if (sys_db.is_valid() && sys_db->get_use_item_slots()) {
			const int32_t slot_idx = p_action->get_item_slot_index();
			const godot::String target_iid = p_action->get_skill_id().strip_edges();
			if (slot_idx >= 0) {
				if (p_actor->get_item_slot_at(slot_idx) != target_iid || target_iid.is_empty()) {
					result.succeeded = false;
					result.failure_reason = "Item slot is empty or mismatched.";
					return result;
				}
			} else if (!p_actor->has_item_in_slots(target_iid)) {
				result.succeeded = false;
				result.failure_reason = "Item is not equipped in item slot.";
				return result;
			}
		}
	}

	const godot::PackedStringArray action_skill_tags = p_action->get_skill_tags();
	auto eval_cond = [&](const godot::String &p_cond_id, const godot::Ref<BattlerState> &p_subject) -> bool {
		if (p_cond_id.is_empty()) {
			return false;
		}
		if (!p_cond_db.is_valid()) {
			return false;
		}
		return p_cond_db->evaluate_condition_raw(p_cond_id, p_subject.ptr(), p_current_turn, p_tag_db, action_skill_tags, p_ctx.runtime_flags);
	};
	// 弱点/耐性無視系8種専用：「無条件ON」予約IDの場合は汎用条件DBの評価をスキップして常に有効にする
	auto eval_ignore_cond = [&](const godot::String &p_cond_id, const godot::Ref<BattlerState> &p_subject) -> bool {
		if (p_cond_id == CONDITION_ID_ALWAYS_ON) {
			return true;
		}
		return eval_cond(p_cond_id, p_subject);
	};

	// 使用条件チェック（発動者の条件非合致で使用不可）
	if (!p_action->get_use_condition_id().is_empty() && !eval_cond(p_action->get_use_condition_id(), p_actor)) {
		result.succeeded = false;
		result.failure_reason = "Use condition not met.";
		return result;
	}

	// クールタイム確認（ターン単位および戦闘回数単位）
	if (p_actor->get_action_remaining_cooldown(p_action->get_skill_id(), p_action->get_cooldown_tag()) > 0 ||
			(p_action->get_action_type() != ACTION_TYPE_PASSIVE &&
					p_action->get_action_type() != ACTION_TYPE_ITEM &&
					p_actor->get_action_remaining_battle_cooldown(p_action->get_skill_id(), p_action->get_cooldown_tag()) > 0)) {
		result.succeeded = false;
		result.failure_reason = "Skill is on cooldown.";
		return result;
	}

	struct ScopedAtbResetCallback {
		std::function<void(int32_t)> &slot;
		std::function<void(int32_t)> prev;
		ScopedAtbResetCallback(std::function<void(int32_t)> &p_slot, const std::function<void(int32_t)> &p_next)
				: slot(p_slot), prev(p_slot) {
			slot = p_next;
		}
		~ScopedAtbResetCallback() {
			slot = prev;
		}
	};
	ScopedAtbResetCallback scoped_atb_cb(active_atb_reset_fn, p_ctx.on_atb_reset_fn);

	struct ScopedFormulaRuntimeContext {
		BattleCalculator *calc = nullptr;
		godot::Ref<GameSystemDatabase> prev_sys_db;
		const godot::Dictionary *prev_int_vars = nullptr;
		const godot::Dictionary *prev_float_vars = nullptr;
		const int32_t *prev_gold_ptr = nullptr;
		int64_t prev_gold_fallback = 0;
		int32_t prev_consumed_hp = 0;
		int32_t prev_consumed_mp = 0;
		double prev_consumed_tp = 0.0;
		int32_t prev_consumed_gold = 0;
		int64_t prev_consumed_var = 0;

		ScopedFormulaRuntimeContext(
				BattleCalculator *p_calc,
				const godot::Ref<GameSystemDatabase> &p_sys_db,
				const ActionExecuteContext &p_exec_ctx)
				: calc(p_calc) {
			prev_sys_db = calc->active_system_db;
			prev_int_vars = calc->active_runtime_int_vars;
			prev_float_vars = calc->active_runtime_float_vars;
			prev_gold_ptr = calc->active_party_gold_ptr;
			prev_gold_fallback = calc->active_party_gold_fallback;
			prev_consumed_hp = calc->active_consumed_hp;
			prev_consumed_mp = calc->active_consumed_mp;
			prev_consumed_tp = calc->active_consumed_tp;
			prev_consumed_gold = calc->active_consumed_gold;
			prev_consumed_var = calc->active_consumed_var;

			calc->active_system_db = p_sys_db;
			calc->active_runtime_int_vars = (p_exec_ctx.runtime_int_vars != nullptr)
					? p_exec_ctx.runtime_int_vars
					: p_exec_ctx.formula_int_vars;
			calc->active_runtime_float_vars = p_exec_ctx.formula_float_vars;
			calc->active_party_gold_ptr = p_exec_ctx.party_gold;
			calc->active_party_gold_fallback = p_exec_ctx.formula_party_gold;
			calc->active_consumed_hp = 0;
			calc->active_consumed_mp = 0;
			calc->active_consumed_tp = 0.0;
			calc->active_consumed_gold = 0;
			calc->active_consumed_var = 0;
		}
		~ScopedFormulaRuntimeContext() {
			calc->active_system_db = prev_sys_db;
			calc->active_runtime_int_vars = prev_int_vars;
			calc->active_runtime_float_vars = prev_float_vars;
			calc->active_party_gold_ptr = prev_gold_ptr;
			calc->active_party_gold_fallback = prev_gold_fallback;
			calc->active_consumed_hp = prev_consumed_hp;
			calc->active_consumed_mp = prev_consumed_mp;
			calc->active_consumed_tp = prev_consumed_tp;
			calc->active_consumed_gold = prev_consumed_gold;
			calc->active_consumed_var = prev_consumed_var;
		}
	};
	const godot::Ref<GameSystemDatabase> resolved_sys_db = p_ctx.system_db.is_valid()
			? p_ctx.system_db
			: (system_db_ref.is_valid() ? system_db_ref : p_actor->get_game_system_database());
	ScopedFormulaRuntimeContext scoped_formula_ctx(this, resolved_sys_db, p_ctx);

	// 割合・最低/最大・消費ポイント減少タグ・消費率無視込みの実効消費HP/MP/TP/所持金/アイテムを算出
	const int32_t effective_hp_cost = p_actor->calculate_effective_hp_cost(
			p_action->get_hp_cost(),
			p_action->get_hp_cost_current_rate(),
			p_action->get_hp_cost_max_rate(),
			p_action->get_hp_cost_min(),
			p_action->get_hp_cost_max(),
			p_action->get_cost_reduction_tags(),
			p_action->get_ignore_hp_cost_rate());
	if (effective_hp_cost > 0 && p_actor->get_current_hp() <= effective_hp_cost) {
		result.succeeded = false;
		result.failure_reason = "Insufficient HP.";
		return result;
	}

	const int32_t effective_mp_cost = p_actor->calculate_effective_mp_cost(
			p_action->get_mp_cost(),
			p_action->get_mp_cost_current_rate(),
			p_action->get_mp_cost_max_rate(),
			p_action->get_mp_cost_min(),
			p_action->get_mp_cost_max(),
			p_action->get_cost_reduction_tags(),
			p_action->get_ignore_mp_cost_rate());
	const double effective_tp_cost = p_actor->calculate_effective_tp_cost(
			p_action->get_tp_cost(),
			p_action->get_tp_cost_current_rate(),
			p_action->get_tp_cost_max_rate(),
			p_action->get_tp_cost_min(),
			p_action->get_tp_cost_max(),
			p_action->get_cost_reduction_tags(),
			p_action->get_ignore_tp_cost_rate());
	if (p_actor->get_current_mp() < effective_mp_cost || (p_actor->get_current_tp() + 1e-6) < effective_tp_cost) {
		result.succeeded = false;
		result.failure_reason = "Insufficient MP or TP.";
		return result;
	}

	// 味方側の消費所持金・消費変数・消費アイテムチェック
	int32_t effective_gold_cost = 0;
	int64_t effective_var_cost = 0;
	const godot::String var_cost_key = p_action->get_var_cost_key();
	godot::Dictionary required_items;
	if (p_actor->get_team() == BATTLE_TEAM_PLAYER) {
		if (p_ctx.party_gold != nullptr) {
			effective_gold_cost = p_actor->calculate_effective_gold_cost(
					p_action->get_gold_cost(),
					p_action->get_gold_cost_rate(),
					p_action->get_gold_cost_min(),
					p_action->get_gold_cost_max(),
					*p_ctx.party_gold);
			if (*p_ctx.party_gold < effective_gold_cost) {
				result.succeeded = false;
				result.failure_reason = "Insufficient Gold.";
				return result;
			}
		}
		if (p_ctx.runtime_int_vars != nullptr && !var_cost_key.is_empty()) {
			const int64_t cur_var = p_ctx.runtime_int_vars->has(var_cost_key)
					? static_cast<int64_t>((*p_ctx.runtime_int_vars)[var_cost_key])
					: 0;
			effective_var_cost = p_actor->calculate_effective_var_cost(
					p_action->get_var_cost(),
					p_action->get_var_cost_rate(),
					p_action->get_var_cost_min(),
					p_action->get_var_cost_max(),
					cur_var);
			if (cur_var < effective_var_cost) {
				result.succeeded = false;
				result.failure_reason = "Insufficient Variable.";
				return result;
			}
		}
		if (p_ctx.party_inventory != nullptr) {
			const godot::Ref<GameSystemDatabase> sys_db_inv = p_ctx.system_db.is_valid() ? p_ctx.system_db : p_actor->get_game_system_database();
			const bool item_slot_mode = sys_db_inv.is_valid() && sys_db_inv->get_use_item_slots() && p_action->get_used_equipment_id().is_empty();
			if (!item_slot_mode && p_ctx.consume_self_item && p_action->get_action_type() == ACTION_TYPE_ITEM && !p_action->get_skill_id().is_empty()) {
				const godot::String self_iid = p_action->get_skill_id();
				const int32_t prev_req = required_items.has(self_iid) ? static_cast<int32_t>(required_items[self_iid]) : 0;
				required_items[self_iid] = prev_req + 1;
			}
			const godot::TypedArray<ItemCostEntry> item_costs = p_action->get_item_costs();
			for (int64_t i = 0; i < item_costs.size(); ++i) {
				const godot::Ref<ItemCostEntry> entry = item_costs[i];
				if (!entry.is_valid() || entry->get_item_id().is_empty() || entry->get_count() <= 0) {
					continue;
				}
				const godot::String iid = entry->get_item_id();
				const int32_t prev_req = required_items.has(iid) ? static_cast<int32_t>(required_items[iid]) : 0;
				required_items[iid] = prev_req + entry->get_count();
			}
			const godot::Array req_keys = required_items.keys();
			for (int64_t i = 0; i < req_keys.size(); ++i) {
				const godot::String iid = godot::String(req_keys[i]);
				const int32_t need = static_cast<int32_t>(required_items[iid]);
				const int32_t have = p_ctx.party_inventory->has(iid) ? static_cast<int32_t>((*p_ctx.party_inventory)[iid]) : 0;
				if (have < need) {
					result.succeeded = false;
					result.failure_reason = "Insufficient Items.";
					return result;
				}
			}
		}
	}

	const int32_t consumed_hp = p_actor->consume_hp(effective_hp_cost);
	const int32_t consumed_mp = p_actor->consume_mp(effective_mp_cost);
	const double consumed_tp = p_actor->consume_tp(effective_tp_cost);
	int32_t consumed_gold = 0;
	int64_t consumed_var = 0;
	result.actor_hp_delta = -consumed_hp;
	result.actor_mp_delta = -consumed_mp;
	result.actor_tp_delta = -consumed_tp;

	if (p_actor->get_team() == BATTLE_TEAM_PLAYER) {
		if (p_ctx.party_gold != nullptr && effective_gold_cost > 0) {
			*p_ctx.party_gold = std::max(0, *p_ctx.party_gold - effective_gold_cost);
			result.actor_gold_delta = -effective_gold_cost;
			consumed_gold = effective_gold_cost;
		} else if (p_ctx.party_gold == nullptr && (p_action->get_gold_cost() > 0 || p_action->get_gold_cost_rate() > 0.0)) {
			// リソース非強制モード（テスト戦闘等）でも消費金額倍率・goldcost を評価可能にする
			const int32_t ref_gold = static_cast<int32_t>(std::clamp<int64_t>(active_party_gold_fallback, 0, 2147483647LL));
			consumed_gold = p_actor->calculate_effective_gold_cost(
					p_action->get_gold_cost(),
					p_action->get_gold_cost_rate(),
					p_action->get_gold_cost_min(),
					p_action->get_gold_cost_max(),
					ref_gold);
		}
		if (p_ctx.runtime_int_vars != nullptr && !var_cost_key.is_empty() && effective_var_cost > 0) {
			const int64_t cur_var = p_ctx.runtime_int_vars->has(var_cost_key)
					? static_cast<int64_t>((*p_ctx.runtime_int_vars)[var_cost_key])
					: 0;
			(*p_ctx.runtime_int_vars)[var_cost_key] = std::max<int64_t>(0, cur_var - effective_var_cost);
			result.actor_var_cost_key = var_cost_key;
			result.actor_var_cost_delta = -effective_var_cost;
			consumed_var = effective_var_cost;
		} else if (p_ctx.runtime_int_vars == nullptr && !var_cost_key.is_empty() && (p_action->get_var_cost() > 0 || p_action->get_var_cost_rate() > 0.0)) {
			const int64_t cur_var = (active_runtime_int_vars != nullptr && active_runtime_int_vars->has(var_cost_key))
					? static_cast<int64_t>((*active_runtime_int_vars)[var_cost_key])
					: 0;
			consumed_var = p_actor->calculate_effective_var_cost(
					p_action->get_var_cost(),
					p_action->get_var_cost_rate(),
					p_action->get_var_cost_min(),
					p_action->get_var_cost_max(),
					cur_var);
		}
		if (p_ctx.party_inventory != nullptr && !required_items.is_empty()) {
			const godot::Array req_keys = required_items.keys();
			for (int64_t i = 0; i < req_keys.size(); ++i) {
				const godot::String iid = godot::String(req_keys[i]);
				const int32_t need = static_cast<int32_t>(required_items[iid]);
				const int32_t have = p_ctx.party_inventory->has(iid) ? static_cast<int32_t>((*p_ctx.party_inventory)[iid]) : 0;
				const int32_t remain = std::max(0, have - need);
				if (remain <= 0) {
					p_ctx.party_inventory->erase(iid);
				} else {
					(*p_ctx.party_inventory)[iid] = remain;
				}
				result.consumed_items[iid] = need;
			}
		}
	}

	// 数式スクリプトのコスト専用変数 (hpcost/mpcost/tpcost/goldcost/variablecost) へ反映
	active_consumed_hp = consumed_hp;
	active_consumed_mp = consumed_mp;
	active_consumed_tp = consumed_tp;
	active_consumed_gold = consumed_gold;
	active_consumed_var = consumed_var;

	// クールタイム適用（タグあり=同一タグ一括、タグなし=個別 / ターン単位 ＆ 戦闘回数単位）
	if (p_action->get_cooldown_turns() > 0) {
		p_actor->apply_cooldown(p_action->get_skill_id(), p_action->get_cooldown_tag(), p_action->get_cooldown_turns());
	}
	if (p_action->get_battle_cooldown() > 0 &&
			p_action->get_action_type() != ACTION_TYPE_PASSIVE &&
			p_action->get_action_type() != ACTION_TYPE_ITEM) {
		p_actor->apply_battle_cooldown(p_action->get_skill_id(), p_action->get_cooldown_tag(), p_action->get_battle_cooldown());
	}

	const int32_t act_type = p_action->get_action_type();
	const bool affected_by_weapon = p_action->get_affected_by_weapon();
	const bool repeat_by_weapon = p_action->get_repeat_by_weapon_count();
	const bool is_weapon_attack_eligible = (act_type == ACTION_TYPE_ATTACK ||
			act_type == ACTION_TYPE_SKILL_PHYSICAL ||
			act_type == ACTION_TYPE_SKILL_MAGIC);
	godot::PackedStringArray base_elements = p_action->get_element_ids();
	// ランダム属性フラグ: スキル付与属性の中からランダムに1個を抽出して付与
	if (p_action->get_random_element_flag() && base_elements.size() > 1) {
		const int32_t pick = roll_int_range(0, static_cast<int32_t>(base_elements.size()) - 1);
		godot::PackedStringArray picked;
		picked.push_back(base_elements[pick]);
		base_elements = picked;
	}

	if (act_type == ACTION_TYPE_GUARD) {
		p_actor->set_is_guarding(true);
		const double tp_gained = p_actor->add_tp(p_action->get_tp_gain());
		result.actor_tp_delta += tp_gained;

		TargetEffectResult self_effect;
		self_effect.target_id = p_actor->get_instance_id();
		self_effect.tp_delta = tp_gained;
		self_effect.is_guarded = true;
		result.target_results.push_back(self_effect);
		result.succeeded = true;
		return result;
	}
	if (act_type == ACTION_TYPE_WAIT) {
		result.succeeded = true;
		return result;
	}

	// 武器数連撃パス構築（ON時は装備武器ごとに発動回数・二刀流威力倍率を計算、素手時は1回扱い）
	struct WeaponAttackPass {
		godot::Ref<EquipmentData> weapon;
		bool filter_by_weapon = false;
		int32_t hit_count = 1;
		double dual_wield_multiplier = 1.0;
	};
	std::vector<WeaponAttackPass> attack_passes;
	int32_t total_activation_count = 0;
	if (repeat_by_weapon) {
		const auto equipped_weapon_entries = p_actor->get_equipped_weapon_entries();
		if (equipped_weapon_entries.empty()) {
			const int32_t cnt = roll_activation_count_for_weapon(p_actor, p_action, true, godot::Ref<EquipmentData>());
			attack_passes.push_back({ godot::Ref<EquipmentData>(), true, cnt, 1.0 });
			total_activation_count += cnt;
		} else {
			const bool is_dual_wield = (equipped_weapon_entries.size() >= 2);
			const double offhand_mult = is_dual_wield ? get_sys_dual_wield_power_multiplier() : 1.0;
			const godot::Ref<EquipmentSlotDatabase> slot_db = p_actor->get_equipment_slot_database();
			auto is_right_hand_slot = [&](const std::string &p_slot_id) -> bool {
				if (p_slot_id == "right_hand") {
					return true;
				}
				if (slot_db.is_valid()) {
					const godot::Ref<EquipmentSlotData> sdata = slot_db->get_slot_by_id(godot::String::utf8(p_slot_id.c_str()));
					if (sdata.is_valid() && sdata->get_display_name() == godot::String::utf8("右手")) {
						return true;
					}
				}
				return false;
			};
			bool has_explicit_right_hand = false;
			for (const auto &w_entry : equipped_weapon_entries) {
				if (is_right_hand_slot(w_entry.first)) {
					has_explicit_right_hand = true;
					break;
				}
			}
			for (size_t wi = 0; wi < equipped_weapon_entries.size(); ++wi) {
				const auto &w_entry = equipped_weapon_entries[wi];
				const int32_t cnt = roll_activation_count_for_weapon(p_actor, p_action, true, w_entry.second);
				const bool is_right = has_explicit_right_hand ? is_right_hand_slot(w_entry.first) : (wi == 0);
				// 右手の武器で攻撃した場合は二刀流時威力倍率を 1.0（等倍）として扱う
				const double dw_mult = (!is_dual_wield || is_right) ? 1.0 : offhand_mult;
				attack_passes.push_back({ w_entry.second, true, cnt, dw_mult });
				total_activation_count += cnt;
			}
		}
	} else {
		const int32_t cnt = roll_activation_count(p_actor, p_action);
		attack_passes.push_back({ godot::Ref<EquipmentData>(), false, cnt, 1.0 });
		total_activation_count = cnt;
	}
	result.activation_count = std::max(1, total_activation_count);

	const int32_t scope = (p_effective_scope >= 0) ? p_effective_scope : p_action->get_target_scope();
	const bool is_random_scope = (scope == TARGET_SCOPE_RANDOM_ENEMY ||
			scope == TARGET_SCOPE_RANDOM_ALLY ||
			scope == TARGET_SCOPE_RANDOM_BOTH);
	const bool allow_dead_target = (act_type == ACTION_TYPE_HEAL && p_action->get_revive_target());
	const int32_t dmg_type = p_action->get_damage_type();

	// 発動者側の属性耐性/弱点無視・状態耐性/弱点無視条件を事前評価
	const bool actor_ignore_elem_resist = eval_ignore_cond(p_action->get_ignore_element_resist_actor_condition_id(), p_actor);
	const bool actor_ignore_elem_weakness = eval_ignore_cond(p_action->get_ignore_element_weakness_actor_condition_id(), p_actor);
	const bool actor_ignore_status_resist = eval_ignore_cond(p_action->get_ignore_status_resist_actor_condition_id(), p_actor);
	const bool actor_ignore_status_weakness = eval_ignore_cond(p_action->get_ignore_status_weakness_actor_condition_id(), p_actor);
	const bool ignore_self_status_res = p_action->get_ignore_self_status_resistance();
	const bool allow_overheal_hp = p_action->get_allow_overheal_hp();
	const bool allow_overheal_mp = p_action->get_allow_overheal_mp();
	const bool allow_overheal_tp = p_action->get_allow_overheal_tp();
	const bool has_stat_override = p_ctx.stat_override_battler.is_valid();
	const godot::Ref<BattlerState> stat_actor = has_stat_override ? p_ctx.stat_override_battler : p_actor;
	bool actor_dealt_any_damage = false;

	for (const auto &pass : attack_passes) {
		godot::PackedStringArray elements = base_elements;
		if (affected_by_weapon && is_weapon_attack_eligible) {
			auto append_unique_elems = [&elements](const godot::PackedStringArray &p_src) {
				for (int64_t ei = 0; ei < p_src.size(); ++ei) {
					if (!p_src[ei].is_empty() && !elements.has(p_src[ei])) {
						elements.push_back(p_src[ei]);
					}
				}
			};
			append_unique_elems(p_actor->get_attack_element_ids());
			append_unique_elems(p_actor->get_profile_attack_element_ids_for_weapon(pass.filter_by_weapon, pass.weapon));
		}

		for (int32_t hit = 0; hit < pass.hit_count; ++hit) {
		std::vector<godot::Ref<BattlerState>> hit_targets;
		if (is_random_scope) {
			std::vector<godot::Ref<BattlerState>> candidates;
			for (const auto &t : p_targets) {
				if (t.is_valid() && !t->is_escaped() && !t->is_overwritten_by_summon() && (allow_dead_target || t->is_alive())) {
					candidates.push_back(t);
				}
			}
			if (!candidates.empty()) {
				const int32_t pick = roll_int_range(0, static_cast<int32_t>(candidates.size()) - 1);
				hit_targets.push_back(candidates[static_cast<size_t>(pick)]);
			}
		} else {
			for (const auto &t : p_targets) {
				if (t.is_valid() && !t->is_escaped() && !t->is_overwritten_by_summon() && (allow_dead_target || t->is_alive())) {
					hit_targets.push_back(t);
				}
			}
		}

		if (hit_targets.empty()) {
			break;
		}

		for (const auto &orig_target : hit_targets) {
			if (!orig_target.is_valid() || orig_target->is_escaped() || orig_target->is_overwritten_by_summon() || (!allow_dead_target && !orig_target->is_alive())) {
				continue;
			}

			godot::Ref<BattlerState> target = orig_target;
			TargetEffectResult effect;
			int32_t cover_dmg_reduction = 0;

			// かばう解決（敵対行動かつ対象側かばう無視(敵対象のみ)がOFFのとき）
			const bool is_enemy_target = (orig_target->get_team() != p_actor->get_team());
			const bool is_hostile_action = (act_type == ACTION_TYPE_ATTACK ||
					act_type == ACTION_TYPE_SKILL_PHYSICAL ||
					act_type == ACTION_TYPE_SKILL_MAGIC ||
					((act_type == ACTION_TYPE_BUFF_DEBUFF || act_type == ACTION_TYPE_ITEM) && is_enemy_target));
			const bool ignore_cover = p_action->get_ignore_target_cover() && is_enemy_target;
			if (is_hostile_action && !ignore_cover && orig_target->is_alive() &&
					orig_target->get_instance_id() != p_actor->get_instance_id() && p_ctx.resolve_cover_fn) {
				int32_t red_val = 0;
				const godot::Ref<BattlerState> protector = p_ctx.resolve_cover_fn(orig_target, red_val);
				if (protector.is_valid() && protector->is_alive() && protector->get_instance_id() != orig_target->get_instance_id()) {
					target = protector;
					cover_dmg_reduction = std::max(0, red_val);
					effect.is_covered = true;
					effect.covered_by_id = protector->get_instance_id();
					effect.original_target_id = orig_target->get_instance_id();
				}
			}

			// スキル反射判定（汎用反射条件 OR 物理/魔法スキル反射率）
			const godot::Ref<GameSystemDatabase> eff_sys_db = p_ctx.system_db.is_valid() ? p_ctx.system_db : system_db_ref;
			double skill_reflect_scale = 1.0;
			const bool reflectable_action = (act_type == ACTION_TYPE_SKILL_PHYSICAL ||
					act_type == ACTION_TYPE_SKILL_MAGIC ||
					act_type == ACTION_TYPE_BUFF_DEBUFF);
			if (target->is_alive() && target->get_instance_id() != p_actor->get_instance_id()) {
				bool reflected = false;
				if (!p_action->get_reflect_condition_id().is_empty() && eval_cond(p_action->get_reflect_condition_id(), target)) {
					reflected = true;
				} else if (reflectable_action) {
					double reflect_rate = 0.0;
					if (dmg_type == DAMAGE_TYPE_PHYSICAL) {
						reflect_rate = target->get_effective_physical_skill_reflect_rate();
					} else if (dmg_type == DAMAGE_TYPE_MAGIC) {
						reflect_rate = target->get_effective_magic_skill_reflect_rate();
					}
					if (reflect_rate > 0.0 && roll_chance(reflect_rate)) {
						reflected = true;
					}
				}
				if (reflected) {
					effect.is_skill_reflected = true;
					effect.reflected_by_id = target->get_instance_id();
					skill_reflect_scale = compute_reflect_damage_scale(
							eff_sys_db,
							dmg_type,
							target->get_team(),
							p_actor->get_team());
					target = p_actor;
					cover_dmg_reduction = 0;
				}
			}

			effect.target_id = target->get_instance_id();

			// 行動種別=回復かつ対象蘇生時、「対象が戦闘不能でない場合は命中失敗」が選択されていれば生存対象はミス扱い
			if (act_type == ACTION_TYPE_HEAL &&
					p_action->get_revive_target() &&
					p_action->get_revive_fail_if_alive() &&
					target->is_alive()) {
				effect.is_missed = true;
				result.target_results.push_back(effect);
				continue;
			}

			// 汎用命中条件チェック（対象者の条件非合致で命中に失敗）
			if (!p_action->get_hit_condition_id().is_empty() && !eval_cond(p_action->get_hit_condition_id(), target)) {
				effect.is_missed = true;
				result.target_results.push_back(effect);
				continue;
			}

			// 対象状態無解除時無効チェック
			if (p_action->get_invalid_if_no_status_removed() &&
					!has_any_removable_status(target, p_action->get_status_removes())) {
				effect.is_missed = true;
				result.target_results.push_back(effect);
				continue;
			}

			const bool ignore_elem_resist = actor_ignore_elem_resist || eval_ignore_cond(p_action->get_ignore_element_resist_target_condition_id(), target);
			const bool ignore_elem_weakness = actor_ignore_elem_weakness || eval_ignore_cond(p_action->get_ignore_element_weakness_target_condition_id(), target);
			const bool ignore_status_resist = actor_ignore_status_resist || eval_ignore_cond(p_action->get_ignore_status_resist_target_condition_id(), target);
			const bool ignore_status_weakness = actor_ignore_status_weakness || eval_ignore_cond(p_action->get_ignore_status_weakness_target_condition_id(), target);

			// 属性耐性倍率と属性威力倍率を別枠で事前算出（UI表示は属性耐性倍率のみ使用）
			// 命中判定（回避係数 > 成功率(×属性耐性依存) × 発動者命中率 × (1 - 対象回避率)）
			double elem_resist_mult = 1.0;
			double elem_power_mult = 1.0;
			bool was_evaded = false;
			bool hit_succeeded = false;
			{
				BattlerState::ScopedWeaponFilter actor_scope(p_actor.ptr(), pass.filter_by_weapon, pass.weapon);
				compute_element_multipliers(
						p_actor,
						target,
						p_action,
						elements,
						p_ctx.element_db,
						ignore_elem_resist,
						ignore_elem_weakness,
						elem_resist_mult,
						elem_power_mult);
				hit_succeeded = check_hit(p_actor, target, p_action, elem_resist_mult, was_evaded, pass.filter_by_weapon, pass.weapon);
			}
			if (!hit_succeeded) {
				effect.is_missed = true;
				effect.is_evaded = was_evaded;

				// 回避で解除する状態異常の判定（攻撃種別ごと3区分、自動付与状態は除外）
				if (was_evaded && target->is_alive()) {
					const int32_t evade_dmg_type = p_action->get_damage_type();
					std::vector<godot::Ref<StatusEffectData>> evade_removed;
					const auto active_list = target->get_removable_status_data_list();
					for (const auto &st : active_list) {
						if (!st.is_valid()) {
							continue;
						}
						double evade_rem_chance = st->get_remove_on_other_evade_chance();
						if (evade_dmg_type == DAMAGE_TYPE_PHYSICAL) {
							evade_rem_chance = st->get_remove_on_physical_evade_chance();
						} else if (evade_dmg_type == DAMAGE_TYPE_MAGIC) {
							evade_rem_chance = st->get_remove_on_magic_evade_chance();
						}
						if (evade_rem_chance > 0.0 && roll_chance(evade_rem_chance)) {
							godot::Ref<StatusEffectData> rdata;
							godot::String rname;
							if (target->remove_status_effect_with_data(st->get_status_id(), rdata, rname)) {
								effect.removed_status_names.push_back(rname);
								if (rdata.is_valid()) {
									evade_removed.push_back(rdata);
								}
							}
						}
					}
					handle_removed_statuses(
							p_actor,
							target,
							evade_removed,
							false,
							p_status_db,
							effect.applied_status_names,
							effect.applied_status_turns,
							effect.status_messages,
							effect.auto_revived,
							0);
				}

				result.target_results.push_back(effect);
				continue;
			}

			// HP / MP / TP 威力特効条件の評価（対象者合致で特効倍率を適用）
			const double hp_eff_mult = (!p_action->get_hp_effective_condition_id().is_empty() && eval_cond(p_action->get_hp_effective_condition_id(), target))
					? p_action->get_hp_effective_multiplier()
					: 1.0;
			const double mp_eff_mult = (!p_action->get_mp_effective_condition_id().is_empty() && eval_cond(p_action->get_mp_effective_condition_id(), target))
					? p_action->get_mp_effective_multiplier()
					: 1.0;
			const double tp_eff_mult = (!p_action->get_tp_effective_condition_id().is_empty() && eval_cond(p_action->get_tp_effective_condition_id(), target))
					? p_action->get_tp_effective_multiplier()
					: 1.0;

			// 行動種別ごとの効果適用
			const bool use_stat_weapon_filter = pass.filter_by_weapon && !has_stat_override;
			const bool target_reverse_damage = target->is_alive() && target->has_reverse_damage();
			if (act_type == ACTION_TYPE_HEAL) {
				effect.is_original_heal = true;
				int32_t heal_val = 0;
				{
					BattlerState::ScopedWeaponFilter actor_scope(stat_actor.ptr(), use_stat_weapon_filter, pass.weapon);
					heal_val = compute_heal_amount(stat_actor, target, p_action, hp_eff_mult, consumed_hp, consumed_mp, consumed_tp, consumed_gold, consumed_var);
				}
				if (!target->is_alive()) {
					if (p_action->get_revive_target() && !target->is_escaped() && !target->is_overwritten_by_summon()) {
						const int32_t revived_hp = target->revive(std::max(1, heal_val));
						if (revived_hp > 0) {
							effect.revived = true;
							effect.hp_delta = revived_hp;
							effect.raw_hp_delta = std::max(1, heal_val);
							BattlerState::ScopedWeaponFilter actor_scope(p_actor.ptr(), pass.filter_by_weapon, pass.weapon);
							apply_status_inflict_list(
									p_actor,
									target,
									p_action->get_revive_status_inflicts(),
									p_status_db,
									effect.applied_status_names,
									effect.applied_status_turns,
									effect.status_messages,
									effect.auto_revived,
									ignore_status_resist,
									ignore_status_weakness,
									ignore_elem_resist,
									ignore_elem_weakness,
									0,
									&effect.removed_status_names,
									ignore_self_status_res,
									nullptr,
									&effect.applied_buff_status,
									&effect.applied_debuff_status);
						} else {
							effect.is_missed = true;
						}
					} else {
						effect.is_missed = true;
					}
				} else if (heal_val > 0) {
					if (target_reverse_damage) {
						if (target->is_invincible()) {
							effect.invincible_blocked = true;
						} else {
							std::vector<godot::Ref<StatusEffectData>> auto_rem;
							const int32_t dealt = target->apply_damage_detailed(heal_val, effect.auto_revived, auto_rem);
							effect.hp_delta = -dealt;
							effect.raw_hp_delta = -heal_val;
							effect.defeated = !target->is_alive();
							if (!auto_rem.empty()) {
								handle_removed_statuses(p_actor, target, auto_rem, false, p_status_db, effect.applied_status_names, effect.applied_status_turns, effect.status_messages, effect.auto_revived, 0);
							}
						}
					} else {
						effect.hp_delta = target->apply_heal_ex(heal_val, allow_overheal_hp);
						effect.raw_hp_delta = heal_val;
					}
				}

				// 回復スキルに MP/TP 回復量が設定されている場合も適用（リバースダメージ時は減少へ反転）
				if (target->is_alive()) {
					int32_t mp_heal = 0;
					{
						BattlerState::ScopedWeaponFilter actor_scope(stat_actor.ptr(), use_stat_weapon_filter, pass.weapon);
						mp_heal = compute_mp_damage(stat_actor, target, p_action, 1.0, 1.0, mp_eff_mult, consumed_hp, consumed_mp, consumed_tp, false, false, true, 1.0, consumed_gold, consumed_var);
					}
					if (mp_heal > 0) {
						if (target_reverse_damage) {
							if (target->is_invincible()) {
								effect.invincible_blocked = true;
							} else {
								effect.mp_delta = target->apply_mp_change(-mp_heal);
							}
						} else {
							effect.mp_delta = target->apply_mp_change_ex(mp_heal, allow_overheal_mp);
						}
					}
					double tp_heal = 0.0;
					{
						BattlerState::ScopedWeaponFilter actor_scope(stat_actor.ptr(), use_stat_weapon_filter, pass.weapon);
						tp_heal = compute_tp_damage(stat_actor, target, p_action, 1.0, 1.0, tp_eff_mult, consumed_hp, consumed_mp, consumed_tp, false, false, true, 1.0, consumed_gold, consumed_var);
					}
					if (tp_heal > 0.0) {
						if (target_reverse_damage) {
							if (target->is_invincible()) {
								effect.invincible_blocked = true;
							} else {
								effect.tp_damage_delta = target->apply_tp_change(-tp_heal);
							}
						} else {
							effect.tp_damage_delta = target->apply_tp_change_ex(tp_heal, allow_overheal_tp);
						}
					}

					{
						BattlerState::ScopedWeaponFilter actor_scope(p_actor.ptr(), pass.filter_by_weapon, pass.weapon);
						apply_status_remove_list(p_actor, target, p_action->get_status_removes(), p_status_db, effect.removed_status_names, effect.applied_status_names, effect.applied_status_turns, effect.status_messages, effect.auto_revived);
						apply_status_inflict_list(p_actor, target, p_action->get_status_inflicts(), p_status_db, effect.applied_status_names, effect.applied_status_turns, effect.status_messages, effect.auto_revived, ignore_status_resist, ignore_status_weakness, ignore_elem_resist, ignore_elem_weakness, 0, &effect.removed_status_names, ignore_self_status_res, nullptr, &effect.applied_buff_status, &effect.applied_debuff_status, &effect.atb_reset);
						if (elem_resist_mult > 1.0 + 1e-6 && !p_action->get_weakness_status_inflicts().is_empty()) {
							apply_status_inflict_list(p_actor, target, p_action->get_weakness_status_inflicts(), p_status_db, effect.applied_status_names, effect.applied_status_turns, effect.status_messages, effect.auto_revived, ignore_status_resist, ignore_status_weakness, ignore_elem_resist, ignore_elem_weakness, 0, &effect.removed_status_names, ignore_self_status_res, nullptr, &effect.applied_buff_status, &effect.applied_debuff_status, &effect.atb_reset);
						}
						try_apply_legacy_status_and_modifier(p_actor, target, p_action, p_status_db, effect, ignore_status_resist, ignore_status_weakness, ignore_elem_resist, ignore_elem_weakness);
					}
				}
			} else if (act_type == ACTION_TYPE_BUFF_DEBUFF) {
				if (target->is_alive()) {
					BattlerState::ScopedWeaponFilter actor_scope(p_actor.ptr(), pass.filter_by_weapon, pass.weapon);
					apply_status_remove_list(p_actor, target, p_action->get_status_removes(), p_status_db, effect.removed_status_names, effect.applied_status_names, effect.applied_status_turns, effect.status_messages, effect.auto_revived);
					apply_status_inflict_list(p_actor, target, p_action->get_status_inflicts(), p_status_db, effect.applied_status_names, effect.applied_status_turns, effect.status_messages, effect.auto_revived, ignore_status_resist, ignore_status_weakness, ignore_elem_resist, ignore_elem_weakness, 0, &effect.removed_status_names, ignore_self_status_res, nullptr, &effect.applied_buff_status, &effect.applied_debuff_status, &effect.atb_reset);
					if (elem_resist_mult > 1.0 + 1e-6 && !p_action->get_weakness_status_inflicts().is_empty()) {
						apply_status_inflict_list(p_actor, target, p_action->get_weakness_status_inflicts(), p_status_db, effect.applied_status_names, effect.applied_status_turns, effect.status_messages, effect.auto_revived, ignore_status_resist, ignore_status_weakness, ignore_elem_resist, ignore_elem_weakness, 0, &effect.removed_status_names, ignore_self_status_res, nullptr, &effect.applied_buff_status, &effect.applied_debuff_status, &effect.atb_reset);
					}
					try_apply_legacy_status_and_modifier(p_actor, target, p_action, p_status_db, effect, ignore_status_resist, ignore_status_weakness, ignore_elem_resist, ignore_elem_weakness);
				}
			} else if (act_type == ACTION_TYPE_ITEM) {
				const bool is_offensive_item = (scope == TARGET_SCOPE_SINGLE_ENEMY ||
						scope == TARGET_SCOPE_ALL_ENEMIES ||
						scope == TARGET_SCOPE_RANDOM_ENEMY ||
						scope == TARGET_SCOPE_ENEMY_ROW ||
						scope == TARGET_SCOPE_ENEMY_COL ||
						scope == TARGET_SCOPE_RANDOM_ENEMY_ROW ||
						scope == TARGET_SCOPE_RANDOM_ENEMY_COL);
				const bool has_item_hp_setting = (!p_action->get_hp_damage_script().strip_edges().is_empty() ||
						p_action->get_base_power() > 0 ||
						p_action->get_current_hp_power_rate() > 0.0 ||
						p_action->get_max_hp_power_rate() > 0.0 ||
						compute_hp_consumed_bonus(p_action, consumed_hp, consumed_mp, consumed_tp, consumed_gold, consumed_var) > 0.0);
				const bool has_item_mp_setting = (!p_action->get_mp_damage_script().strip_edges().is_empty() ||
						p_action->get_mp_base_power() > 0 ||
						p_action->get_current_mp_power_rate() > 0.0 ||
						p_action->get_max_mp_power_rate() > 0.0 ||
						compute_mp_consumed_bonus(p_action, consumed_hp, consumed_mp, consumed_tp, consumed_gold, consumed_var) > 0.0);
				const bool has_item_tp_setting = (!p_action->get_tp_damage_script().strip_edges().is_empty() ||
						p_action->get_tp_base_power() > 0 ||
						p_action->get_current_tp_power_rate() > 0.0 ||
						p_action->get_max_tp_power_rate() > 0.0 ||
						compute_tp_consumed_bonus(p_action, consumed_hp, consumed_mp, consumed_tp, consumed_gold, consumed_var) > 0.0);
				const bool has_item_hp_damage = (is_offensive_item && has_item_hp_setting);
				int32_t item_applied_damage = 0;
				int32_t actor_item_metal_bonus = 0;
				{
					BattlerState::ScopedWeaponFilter actor_scope(stat_actor.ptr(), use_stat_weapon_filter, pass.weapon);
					actor_item_metal_bonus = stat_actor->get_effective_metal_bonus_damage();
				}
				if (has_item_hp_setting && target->is_alive()) {
					int32_t amount = 0;
					{
						BattlerState::ScopedWeaponFilter actor_scope(stat_actor.ptr(), use_stat_weapon_filter, pass.weapon);
						amount = compute_item_hp_amount(stat_actor, target, p_action, consumed_hp, consumed_mp, consumed_tp, consumed_gold, consumed_var, pass.dual_wield_multiplier);
					}
					if (is_offensive_item) {
						effect.element_multiplier = elem_resist_mult;
						effect.is_element_damage_evaluated = true;
						int32_t scaled = static_cast<int32_t>(std::lround((static_cast<double>(amount) * elem_resist_mult * hp_eff_mult) * elem_power_mult));
						if (scaled > 0 && p_action->get_hp_max_damage() > 0) {
							scaled = std::min(scaled, p_action->get_hp_max_damage());
						}
						if (effect.is_covered && cover_dmg_reduction > 0 && scaled > 0) {
							scaled = std::max(0, scaled - cover_dmg_reduction);
						}
						if (scaled > 0 && target->is_metal_body()) {
							const int32_t metal_bonus = p_action->get_metal_bonus_hp_damage() + actor_item_metal_bonus;
							scaled = std::max(0, 1 + metal_bonus);
							effect.is_metal_body_reduced = true;
						}
						if (target_reverse_damage) {
							scaled = -scaled;
						}
						if (scaled > 0) {
							if (target->is_invincible()) {
								effect.invincible_blocked = true;
							} else {
								std::vector<godot::Ref<StatusEffectData>> auto_removed;
								item_applied_damage = target->apply_damage_detailed(scaled, effect.auto_revived, auto_removed);
								effect.hp_delta = -item_applied_damage;
								effect.raw_hp_delta = -scaled;
								effect.defeated = !target->is_alive();
								if (item_applied_damage > 0) {
									actor_dealt_any_damage = true;
									if (target->get_team() == BATTLE_TEAM_ENEMY) {
										target->record_full_heal_block_damage(item_applied_damage);
									}
								}
								handle_removed_statuses(p_actor, target, auto_removed, false, p_status_db, effect.applied_status_names, effect.applied_status_turns, effect.status_messages, effect.auto_revived, 0);
							}
						} else if (scaled < 0) {
							effect.hp_delta = target->apply_heal_ex(-scaled, allow_overheal_hp);
							effect.raw_hp_delta = -scaled;
						}
					} else {
						effect.is_original_heal = true;
						int32_t heal_amt = static_cast<int32_t>(std::lround(static_cast<double>(amount) * hp_eff_mult));
						if (heal_amt > 0 && p_action->get_hp_max_damage() > 0) {
							heal_amt = std::min(heal_amt, p_action->get_hp_max_damage());
						}
						if (target_reverse_damage && heal_amt > 0) {
							if (target->is_invincible()) {
								effect.invincible_blocked = true;
							} else {
								std::vector<godot::Ref<StatusEffectData>> auto_removed;
								const int32_t dealt = target->apply_damage_detailed(heal_amt, effect.auto_revived, auto_removed);
								effect.hp_delta = -dealt;
								effect.raw_hp_delta = -heal_amt;
								effect.defeated = !target->is_alive();
								handle_removed_statuses(p_actor, target, auto_removed, false, p_status_db, effect.applied_status_names, effect.applied_status_turns, effect.status_messages, effect.auto_revived, 0);
							}
						} else if (heal_amt > 0) {
							effect.hp_delta = target->apply_heal_ex(heal_amt, allow_overheal_hp);
							effect.raw_hp_delta = heal_amt;
						}
					}
				}
				const bool allow_item_additional_effects = (!has_item_hp_damage || item_applied_damage > 0);
				if (target->is_alive() && allow_item_additional_effects) {
					// アイテムのMPダメージ／MP回復（使用スキルと同一のスクリプト・消費量倍率ロジックを適用）
					if (has_item_mp_setting) {
						int32_t mp_amt = 0;
						{
							BattlerState::ScopedWeaponFilter actor_scope(stat_actor.ptr(), use_stat_weapon_filter, pass.weapon);
							mp_amt = compute_item_mp_amount(stat_actor, target, p_action, consumed_hp, consumed_mp, consumed_tp, consumed_gold, consumed_var, pass.dual_wield_multiplier);
						}
						if (is_offensive_item) {
							int32_t mp_scaled = static_cast<int32_t>(std::lround((static_cast<double>(mp_amt) * elem_resist_mult * mp_eff_mult) * elem_power_mult));
							if (mp_scaled > 0 && p_action->get_mp_max_damage() > 0) {
								mp_scaled = std::min(mp_scaled, p_action->get_mp_max_damage());
							}
							if (mp_scaled > 0 && target->is_metal_body()) {
								mp_scaled = std::max(0, 1 + p_action->get_metal_bonus_mp_damage() + actor_item_metal_bonus);
							}
							if (target_reverse_damage) {
								mp_scaled = -mp_scaled;
							}
							if (mp_scaled > 0) {
								if (target->is_invincible()) {
									effect.invincible_blocked = true;
								} else {
									effect.mp_delta = target->apply_mp_change(-mp_scaled);
									if (effect.mp_delta < 0) {
										actor_dealt_any_damage = true;
									}
								}
							} else if (mp_scaled < 0) {
								effect.mp_delta = target->apply_mp_change_ex(-mp_scaled, allow_overheal_mp);
							}
						} else {
							int32_t mp_heal = static_cast<int32_t>(std::lround(static_cast<double>(mp_amt) * mp_eff_mult));
							if (mp_heal > 0 && p_action->get_mp_max_damage() > 0) {
								mp_heal = std::min(mp_heal, p_action->get_mp_max_damage());
							}
							if (target_reverse_damage && mp_heal > 0) {
								if (target->is_invincible()) {
									effect.invincible_blocked = true;
								} else {
									effect.mp_delta = target->apply_mp_change(-mp_heal);
								}
							} else if (mp_heal > 0) {
								effect.mp_delta = target->apply_mp_change_ex(mp_heal, allow_overheal_mp);
							}
						}
					}

					// アイテムのTPダメージ／TP回復（使用スキルと同一のスクリプト・消費量倍率ロジックを適用）
					if (has_item_tp_setting) {
						double tp_amt = 0.0;
						{
							BattlerState::ScopedWeaponFilter actor_scope(stat_actor.ptr(), use_stat_weapon_filter, pass.weapon);
							tp_amt = compute_item_tp_amount(stat_actor, target, p_action, consumed_hp, consumed_mp, consumed_tp, consumed_gold, consumed_var, pass.dual_wield_multiplier);
						}
						if (is_offensive_item) {
							double tp_scaled = std::round((tp_amt * elem_resist_mult * tp_eff_mult * elem_power_mult) * 10.0) / 10.0;
							if (tp_scaled > 0.0 && p_action->get_tp_max_damage() > 0.0) {
								tp_scaled = std::min(tp_scaled, p_action->get_tp_max_damage());
							}
							if (tp_scaled > 0.0 && target->is_metal_body()) {
								tp_scaled = std::max(0.0, std::round((1.0 + p_action->get_metal_bonus_tp_damage() + static_cast<double>(actor_item_metal_bonus)) * 10.0) / 10.0);
							}
							if (target_reverse_damage) {
								tp_scaled = -tp_scaled;
							}
							if (tp_scaled > 0.0) {
								if (target->is_invincible()) {
									effect.invincible_blocked = true;
								} else {
									effect.tp_damage_delta = target->apply_tp_change(-tp_scaled);
									if (effect.tp_damage_delta < -1e-6) {
										actor_dealt_any_damage = true;
									}
								}
							} else if (tp_scaled < 0.0) {
								effect.tp_damage_delta = target->apply_tp_change_ex(-tp_scaled, allow_overheal_tp);
							}
						} else {
							double tp_heal = std::round((tp_amt * tp_eff_mult) * 10.0) / 10.0;
							if (tp_heal > 0.0 && p_action->get_tp_max_damage() > 0.0) {
								tp_heal = std::min(tp_heal, p_action->get_tp_max_damage());
							}
							if (target_reverse_damage && tp_heal > 0.0) {
								if (target->is_invincible()) {
									effect.invincible_blocked = true;
								} else {
									effect.tp_damage_delta = target->apply_tp_change(-tp_heal);
								}
							} else if (tp_heal > 0.0) {
								effect.tp_damage_delta = target->apply_tp_change_ex(tp_heal, allow_overheal_tp);
							}
						}
					}

					BattlerState::ScopedWeaponFilter actor_scope(p_actor.ptr(), pass.filter_by_weapon, pass.weapon);
					apply_status_remove_list(p_actor, target, p_action->get_status_removes(), p_status_db, effect.removed_status_names, effect.applied_status_names, effect.applied_status_turns, effect.status_messages, effect.auto_revived);
					apply_status_inflict_list(p_actor, target, p_action->get_status_inflicts(), p_status_db, effect.applied_status_names, effect.applied_status_turns, effect.status_messages, effect.auto_revived, ignore_status_resist, ignore_status_weakness, ignore_elem_resist, ignore_elem_weakness, 0, &effect.removed_status_names, ignore_self_status_res, nullptr, &effect.applied_buff_status, &effect.applied_debuff_status, &effect.atb_reset);
					if (is_offensive_item && elem_resist_mult > 1.0 + 1e-6 && !p_action->get_weakness_status_inflicts().is_empty()) {
						apply_status_inflict_list(p_actor, target, p_action->get_weakness_status_inflicts(), p_status_db, effect.applied_status_names, effect.applied_status_turns, effect.status_messages, effect.auto_revived, ignore_status_resist, ignore_status_weakness, ignore_elem_resist, ignore_elem_weakness, 0, &effect.removed_status_names, ignore_self_status_res, nullptr, &effect.applied_buff_status, &effect.applied_debuff_status, &effect.atb_reset);
					}
					try_apply_legacy_status_and_modifier(p_actor, target, p_action, p_status_db, effect, ignore_status_resist, ignore_status_weakness, ignore_elem_resist, ignore_elem_weakness);

					// アイテム使用時スキル習得（通常スキル・パッシブのみ）
					const godot::PackedStringArray learn_ids = p_action->get_item_learn_skill_ids();
					for (int64_t li = 0; li < learn_ids.size(); ++li) {
						const godot::String lsid = learn_ids[li].strip_edges();
						if (lsid.is_empty()) {
							continue;
						}
						godot::Ref<SkillData> learn_sk;
						if (p_ctx.skill_db.is_valid()) {
							learn_sk = p_ctx.skill_db->get_skill_by_id(lsid);
							if (learn_sk.is_valid() && learn_sk->get_action_type() == ACTION_TYPE_ITEM) {
								continue;
							}
						}
						if (target->learn_skill_by_id(lsid)) {
							const godot::String disp = (learn_sk.is_valid() && !learn_sk->get_display_name().is_empty()) ? learn_sk->get_display_name() : lsid;
							effect.learned_skill_names.push_back(disp);
							result.item_learned_skill_names.push_back(disp);
						}
					}

					// アイテム使用時能力値変化（恒久加算）
					const godot::TypedArray<StatGrowthEntry> growth_entries = p_action->get_item_stat_change_entries();
					for (int64_t gi = 0; gi < growth_entries.size(); ++gi) {
						const godot::Ref<StatGrowthEntry> ge = growth_entries[gi];
						if (!ge.is_valid()) {
							continue;
						}
						const int32_t gstat = ge->get_target_stat();
						const int32_t gmin = std::min(ge->get_min_amount(), ge->get_max_amount());
						const int32_t gmax = std::max(ge->get_min_amount(), ge->get_max_amount());
						const int32_t rolled = roll_int_range(gmin, gmax);
						if (rolled != 0) {
							const int32_t actual = target->add_permanent_stat_bonus(gstat, rolled);
							if (actual != 0) {
								const godot::String stat_name = BattlerState::get_dependent_stat_display_name(gstat);
								const godot::String sign_str = (actual > 0) ? godot::String("+") : godot::String();
								const godot::String msg = stat_name + sign_str + godot::String::num_int64(actual);
								effect.stat_growth_messages.push_back(msg);
								result.item_stat_growth_messages.push_back(target->get_display_name() + godot::String::utf8(" の ") + msg);
							}
						}
					}
				}
			} else {
				// 攻撃系（ACTION_TYPE_ATTACK / ACTION_TYPE_SKILL_PHYSICAL / ACTION_TYPE_SKILL_MAGIC）
				effect.element_multiplier = elem_resist_mult;
				const bool has_hp_damage_setting = (!p_action->get_hp_damage_script().strip_edges().is_empty() ||
						p_action->get_attack_power_multiplier() > 0.0 ||
						p_action->get_base_power() > 0 ||
						p_action->get_current_hp_power_rate() > 0.0 ||
						p_action->get_max_hp_power_rate() > 0.0 ||
						p_action->get_hp_damage_consumed_hp_multiplier() > 0.0 ||
						p_action->get_hp_damage_consumed_mp_multiplier() > 0.0 ||
						p_action->get_hp_damage_consumed_tp_multiplier() > 0.0 ||
						p_action->get_hp_damage_consumed_gold_multiplier() > 0.0 ||
						p_action->get_hp_damage_consumed_var_multiplier() > 0.0);
				const bool has_mp_damage_setting = (!p_action->get_mp_damage_script().strip_edges().is_empty() ||
						p_action->get_mp_attack_power_multiplier() > 0.0 ||
						p_action->get_mp_base_power() > 0 ||
						p_action->get_current_mp_power_rate() > 0.0 ||
						p_action->get_max_mp_power_rate() > 0.0 ||
						p_action->get_mp_damage_consumed_hp_multiplier() > 0.0 ||
						p_action->get_mp_damage_consumed_mp_multiplier() > 0.0 ||
						p_action->get_mp_damage_consumed_tp_multiplier() > 0.0 ||
						p_action->get_mp_damage_consumed_gold_multiplier() > 0.0 ||
						p_action->get_mp_damage_consumed_var_multiplier() > 0.0);
				const bool has_tp_damage_setting = (!p_action->get_tp_damage_script().strip_edges().is_empty() ||
						p_action->get_tp_attack_power_multiplier() > 0.0 ||
						p_action->get_tp_base_power() > 0 ||
						p_action->get_current_tp_power_rate() > 0.0 ||
						p_action->get_max_tp_power_rate() > 0.0 ||
						p_action->get_tp_damage_consumed_hp_multiplier() > 0.0 ||
						p_action->get_tp_damage_consumed_mp_multiplier() > 0.0 ||
						p_action->get_tp_damage_consumed_tp_multiplier() > 0.0 ||
						p_action->get_tp_damage_consumed_gold_multiplier() > 0.0 ||
						p_action->get_tp_damage_consumed_var_multiplier() > 0.0);
				effect.is_element_damage_evaluated = (has_hp_damage_setting || has_mp_damage_setting || has_tp_damage_setting);

				bool is_crit = false;
				bool is_guarded = false;
				bool is_passive_guard = false;
				int32_t damage = 0;
				int32_t actor_metal_bonus = 0;
				{
					BattlerState::ScopedWeaponFilter actor_scope(stat_actor.ptr(), use_stat_weapon_filter, pass.weapon);
					damage = compute_skill_damage(
							stat_actor,
							target,
							p_action,
							elem_resist_mult,
							elem_power_mult,
							hp_eff_mult,
							consumed_hp,
							consumed_mp,
							consumed_tp,
							is_crit,
							is_guarded,
							is_passive_guard,
							use_stat_weapon_filter,
							pass.weapon,
							pass.dual_wield_multiplier,
							consumed_gold,
							consumed_var);
					actor_metal_bonus = stat_actor->get_effective_metal_bonus_damage();
				}

				// スキル反射時の反射倍率を適用（0指定時はダメージ0）
				if (effect.is_skill_reflected && damage != 0) {
					if (skill_reflect_scale <= 1e-9) {
						damage = 0;
					} else {
						const double scaled_refl = static_cast<double>(damage) * skill_reflect_scale;
						damage = (scaled_refl >= 0.0)
								? std::max(1, static_cast<int32_t>(std::lround(scaled_refl)))
								: std::min(-1, static_cast<int32_t>(std::lround(scaled_refl)));
					}
				}

				// クリティカル時属性耐性無視が適用された場合、表示上の耐性倍率も 1.0 に揃える
				if (is_crit && critical_ignore_element_resist && elem_resist_mult < 1.0) {
					effect.element_multiplier = 1.0;
				}

				// かばうダメージ防御値（肩代わりした場合のみ軽減・本人が直接狙われた場合は適用しない）
				if (effect.is_covered && cover_dmg_reduction > 0 && damage > 0) {
					damage = std::max(0, damage - cover_dmg_reduction);
				}

				// メタルボディ判定（HPダメージ）
				if (damage > 0 && target->is_metal_body()) {
					const int32_t total_metal_hp = p_action->get_metal_bonus_hp_damage() + actor_metal_bonus;
					if (is_crit) {
						damage = std::max(0, damage + total_metal_hp);
					} else {
						damage = std::max(0, 1 + total_metal_hp);
						effect.is_metal_body_reduced = true;
					}
				}

				// リバースダメージ（ダメージ⇔回復を反転）
				if (target_reverse_damage) {
					damage = -damage;
				}

				int32_t applied_damage = 0;
				std::vector<godot::Ref<StatusEffectData>> auto_removed_on_hit;
				if (damage > 0) {
					if (target->is_invincible()) {
						// 無敵フラグはダメージを完全無効化
						damage = 0;
						effect.invincible_blocked = true;
					} else {
						applied_damage = target->apply_damage_detailed(damage, effect.auto_revived, auto_removed_on_hit);
						effect.hp_delta = -applied_damage;
						effect.raw_hp_delta = -damage;
						if (applied_damage > 0) {
							actor_dealt_any_damage = true;
							if (target->get_team() == BATTLE_TEAM_ENEMY) {
								target->record_full_heal_block_damage(applied_damage);
							}
						}
					}
				} else if (damage < 0) {
					effect.hp_delta = target->apply_heal_ex(-damage, allow_overheal_hp);
					effect.raw_hp_delta = -damage;
				}

				if (!auto_removed_on_hit.empty()) {
					handle_removed_statuses(p_actor, target, auto_removed_on_hit, false, p_status_db, effect.applied_status_names, effect.applied_status_turns, effect.status_messages, effect.auto_revived, 0);
				}

				// 被弾時 TP 獲得: 最大HP相当のダメージで最大TPの50%が溜まる
				double target_tp_gain = 0.0;
				if (applied_damage > 0 && target->is_alive() && target->get_max_hp() > 0 && target->get_max_tp() > 0) {
					const double raw_tp = (static_cast<double>(applied_damage) / static_cast<double>(target->get_max_hp()))
							* (static_cast<double>(target->get_max_tp()) * 0.5);
					target_tp_gain = target->add_tp(raw_tp);
				}

				effect.tp_delta = target_tp_gain;
				effect.is_critical = is_crit;
				effect.is_guarded = is_guarded;
				effect.is_passive_guard = is_passive_guard;
				if (is_guarded || is_passive_guard) {
					BattlerState::ScopedWeaponFilterPause target_pause(target.ptr());
					effect.guard_se_override_id = target->get_effective_guard_se_override_id();
				}

				// 仕様: HPダメージが設定されたスキルでHPがノーダメージだった場合、対象への追加効果を発動しない
				const bool allow_target_additional_effects = (!has_hp_damage_setting || applied_damage > 0);

				// MPダメージ・TPダメージの適用（メタルボディ対応）
				int32_t applied_mp_damage = 0;
				double applied_tp_damage = 0.0;
				if (target->is_alive() && allow_target_additional_effects) {
					int32_t mp_dmg = 0;
					{
						BattlerState::ScopedWeaponFilter actor_scope(stat_actor.ptr(), use_stat_weapon_filter, pass.weapon);
						mp_dmg = compute_mp_damage(stat_actor, target, p_action, elem_resist_mult, elem_power_mult, mp_eff_mult, consumed_hp, consumed_mp, consumed_tp, is_crit, is_guarded, false, pass.dual_wield_multiplier, consumed_gold, consumed_var);
					}
					if (effect.is_skill_reflected && mp_dmg != 0) {
						if (skill_reflect_scale <= 1e-9) {
							mp_dmg = 0;
						} else {
							const double sr = static_cast<double>(mp_dmg) * skill_reflect_scale;
							mp_dmg = (sr >= 0.0) ? std::max(1, static_cast<int32_t>(std::lround(sr))) : std::min(-1, static_cast<int32_t>(std::lround(sr)));
						}
					}
					if (mp_dmg > 0 && target->is_metal_body()) {
						const int32_t total_metal_mp = p_action->get_metal_bonus_mp_damage() + actor_metal_bonus;
						mp_dmg = is_crit ? std::max(0, mp_dmg + total_metal_mp) : std::max(0, 1 + total_metal_mp);
					}
					if (target_reverse_damage) {
						mp_dmg = -mp_dmg;
					}
					if (mp_dmg > 0) {
						if (target->is_invincible()) {
							effect.invincible_blocked = true;
						} else {
							effect.mp_delta = target->apply_mp_change(-mp_dmg);
							if (effect.mp_delta < 0) {
								applied_mp_damage = -effect.mp_delta;
								actor_dealt_any_damage = true;
							}
						}
					} else if (mp_dmg < 0) {
						effect.mp_delta = target->apply_mp_change_ex(-mp_dmg, allow_overheal_mp);
					}

					double tp_dmg = 0.0;
					{
						BattlerState::ScopedWeaponFilter actor_scope(stat_actor.ptr(), use_stat_weapon_filter, pass.weapon);
						tp_dmg = compute_tp_damage(stat_actor, target, p_action, elem_resist_mult, elem_power_mult, tp_eff_mult, consumed_hp, consumed_mp, consumed_tp, is_crit, is_guarded, false, pass.dual_wield_multiplier, consumed_gold, consumed_var);
					}
					if (effect.is_skill_reflected && std::abs(tp_dmg) > 1e-9) {
						if (skill_reflect_scale <= 1e-9) {
							tp_dmg = 0.0;
						} else {
							tp_dmg = std::round(tp_dmg * skill_reflect_scale * 10.0) / 10.0;
						}
					}
					if (tp_dmg > 0.0 && target->is_metal_body()) {
						const double total_metal_tp = p_action->get_metal_bonus_tp_damage() + static_cast<double>(actor_metal_bonus);
						tp_dmg = is_crit
								? std::max(0.0, std::round((tp_dmg + total_metal_tp) * 10.0) / 10.0)
								: std::max(0.0, std::round((1.0 + total_metal_tp) * 10.0) / 10.0);
					}
					if (target_reverse_damage) {
						tp_dmg = -tp_dmg;
					}
					if (tp_dmg > 0.0) {
						if (target->is_invincible()) {
							effect.invincible_blocked = true;
						} else {
							effect.tp_damage_delta = target->apply_tp_change(-tp_dmg);
							if (effect.tp_damage_delta < -1e-6) {
								applied_tp_damage = -effect.tp_damage_delta;
								actor_dealt_any_damage = true;
							}
						}
					} else if (tp_dmg < 0.0) {
						effect.tp_damage_delta = target->apply_tp_change_ex(-tp_dmg, allow_overheal_tp);
					}
				}

				// 武器依存時 HP吸収率・MP吸収率（武器影響ON時に与えたダメージに応じた割合で攻撃者が吸収）
				if (applied_damage > 0 && p_actor->is_alive() && affected_by_weapon) {
					const double hp_drain_rate = p_actor->get_effective_weapon_hp_drain_rate_for_weapon(pass.filter_by_weapon, pass.weapon);
					if (hp_drain_rate > 0.0) {
						const int32_t drain_hp = std::max(1, static_cast<int32_t>(std::lround(static_cast<double>(applied_damage) * hp_drain_rate)));
						effect.drained_hp += p_actor->apply_heal_ex(drain_hp, allow_overheal_hp);
					}
					const double mp_drain_rate = p_actor->get_effective_weapon_mp_drain_rate_for_weapon(pass.filter_by_weapon, pass.weapon);
					if (mp_drain_rate > 0.0) {
						const int32_t drain_mp = std::max(1, static_cast<int32_t>(std::lround(static_cast<double>(applied_damage) * mp_drain_rate)));
						effect.drained_mp += p_actor->apply_mp_change_ex(drain_mp, allow_overheal_mp);
					}
				}

				// スキルの与ダメージ吸収率 (HP/MP/TP: プラスで吸収回復、マイナスで反動ダメージ)
				if (p_actor->is_alive()) {
					const double sk_hp_drain = p_action->get_hp_damage_drain_rate();
					if (applied_damage > 0 && std::abs(sk_hp_drain) > 1e-9) {
						const int32_t amt = std::max(1, static_cast<int32_t>(std::lround(static_cast<double>(applied_damage) * std::abs(sk_hp_drain))));
						if (sk_hp_drain > 0.0) {
							effect.drained_hp += p_actor->apply_heal_ex(amt, allow_overheal_hp);
						} else if (!p_actor->is_invincible()) {
							bool recoil_rev = false;
							std::vector<godot::Ref<StatusEffectData>> recoil_rem;
							const int32_t dealt = p_actor->apply_damage_detailed(amt, recoil_rev, recoil_rem);
							effect.drained_hp -= dealt;
							if (!recoil_rem.empty()) {
								handle_removed_statuses(p_actor, p_actor, recoil_rem, false, p_status_db, result.self_applied_status_names, result.self_applied_status_turns, result.status_messages, recoil_rev, 0);
							}
						}
					}
					const double sk_mp_drain = p_action->get_mp_damage_drain_rate();
					const int32_t mp_drain_base = (applied_mp_damage > 0) ? applied_mp_damage : ((!has_mp_damage_setting && applied_damage > 0) ? applied_damage : 0);
					if (p_actor->is_alive() && mp_drain_base > 0 && std::abs(sk_mp_drain) > 1e-9) {
						const int32_t amt = std::max(1, static_cast<int32_t>(std::lround(static_cast<double>(mp_drain_base) * std::abs(sk_mp_drain))));
						if (sk_mp_drain > 0.0) {
							effect.drained_mp += p_actor->apply_mp_change_ex(amt, allow_overheal_mp);
						} else if (!p_actor->is_invincible()) {
							effect.drained_mp += p_actor->apply_mp_change(-amt);
						}
					}
					const double sk_tp_drain = p_action->get_tp_damage_drain_rate();
					const double tp_drain_base = (applied_tp_damage > 0.0) ? applied_tp_damage : ((!has_tp_damage_setting && applied_damage > 0) ? static_cast<double>(applied_damage) : 0.0);
					if (p_actor->is_alive() && tp_drain_base > 0.0 && std::abs(sk_tp_drain) > 1e-9) {
						const double amt = std::max(0.1, std::round(tp_drain_base * std::abs(sk_tp_drain) * 10.0) / 10.0);
						if (sk_tp_drain > 0.0) {
							effect.drained_tp += p_actor->apply_tp_change_ex(amt, allow_overheal_tp);
						} else if (!p_actor->is_invincible()) {
							effect.drained_tp += p_actor->apply_tp_change(-amt);
						}
					}
				}

				// ガード率発動時の「ガードで解除率」判定（防御コマンドではない・自動付与状態は除外）
				if (is_passive_guard && target->is_alive()) {
					std::vector<godot::Ref<StatusEffectData>> guard_removed;
					const auto active_list = target->get_removable_status_data_list();
					for (const auto &st : active_list) {
						if (st.is_valid() && st->get_remove_on_guard_chance() > 0.0 && roll_chance(st->get_remove_on_guard_chance())) {
							godot::Ref<StatusEffectData> rdata;
							godot::String rname;
							if (target->remove_status_effect_with_data(st->get_status_id(), rdata, rname)) {
								effect.removed_status_names.push_back(rname);
								if (rdata.is_valid()) {
									guard_removed.push_back(rdata);
								}
							}
						}
					}
					handle_removed_statuses(p_actor, target, guard_removed, false, p_status_db, effect.applied_status_names, effect.applied_status_turns, effect.status_messages, effect.auto_revived, 0);
				}

				// ダメージを受けた場合の「物理/魔法/その他ダメージで解除」＆「被弾時HP/MP回復」（自動付与状態は除外）
				if (applied_damage > 0 && target->is_alive()) {
					double no_remove_rate = 0.0;
					{
						BattlerState::ScopedWeaponFilter actor_scope(p_actor.ptr(), pass.filter_by_weapon, pass.weapon);
						no_remove_rate = p_actor->get_effective_no_status_remove_on_attack_rate();
					}
					std::vector<godot::Ref<StatusEffectData>> dmg_removed;
					const auto active_list = target->get_removable_status_data_list();
					for (const auto &st : active_list) {
						if (!st.is_valid()) {
							continue;
						}
						double rem_chance = 0.0;
						if (dmg_type == DAMAGE_TYPE_PHYSICAL) {
							rem_chance = st->get_remove_on_physical_damage_chance();
						} else if (dmg_type == DAMAGE_TYPE_MAGIC) {
							rem_chance = st->get_remove_on_magic_damage_chance();
						} else {
							rem_chance = st->get_remove_on_other_damage_chance();
						}
						if (rem_chance > 0.0) {
							// 攻撃時異常無解除率（不利な状態のみ解除をスキップしてダメージを与えられる）
							if (st->get_is_debuff() && no_remove_rate > 0.0 && roll_chance(no_remove_rate)) {
								continue;
							}
							if (roll_chance(rem_chance)) {
								godot::Ref<StatusEffectData> rdata;
								godot::String rname;
								if (target->remove_status_effect_with_data(st->get_status_id(), rdata, rname)) {
									effect.removed_status_names.push_back(rname);
									if (rdata.is_valid()) {
										dmg_removed.push_back(rdata);
									}
								}
							}
						}
					}
					handle_removed_statuses(p_actor, target, dmg_removed, false, p_status_db, effect.applied_status_names, effect.applied_status_turns, effect.status_messages, effect.auto_revived, 0);

					// 被弾時 HP / MP / TP 回復（プラス=回復、マイナス=ダメージ、属性耐性連動）
					if (target->is_alive()) {
						std::vector<godot::Ref<StatusEffectData>> on_hit_removed;
						bool on_hit_revived = false;
						target->apply_on_hit_recovery(applied_damage, effect.on_hit_hp_delta, effect.on_hit_mp_delta, effect.on_hit_tp_delta, on_hit_revived, on_hit_removed);
						if (on_hit_revived) {
							effect.auto_revived = true;
						}
						handle_removed_statuses(p_actor, target, on_hit_removed, false, p_status_db, effect.applied_status_names, effect.applied_status_turns, effect.status_messages, effect.auto_revived, 0);
					}
				}

				effect.defeated = !target->is_alive();

				// ダメージタイプ別のダメージ反射率（システムDBの反射倍率・0除算ガード適用）
				if (applied_damage > 0 && target->get_instance_id() != p_actor->get_instance_id() && p_actor->is_alive() && !p_actor->is_invincible()) {
					double reflect_rate = 0.0;
					if (dmg_type == DAMAGE_TYPE_PHYSICAL) {
						reflect_rate = target->get_effective_physical_damage_reflect_rate();
					} else if (dmg_type == DAMAGE_TYPE_MAGIC) {
						reflect_rate = target->get_effective_magic_damage_reflect_rate();
					}
					if (reflect_rate > 0.0) {
						const double refl_scale = compute_reflect_damage_scale(
								eff_sys_db,
								dmg_type,
								target->get_team(),
								p_actor->get_team());
						if (refl_scale > 1e-9) {
							const int32_t raw_reflect = std::max(1, static_cast<int32_t>(std::lround(static_cast<double>(applied_damage) * reflect_rate * refl_scale)));
							if (p_actor->has_reverse_damage()) {
								p_actor->apply_heal_ex(raw_reflect, allow_overheal_hp);
								effect.reflected_damage = -raw_reflect;
							} else {
								bool actor_auto_rev = false;
								std::vector<godot::Ref<StatusEffectData>> actor_rem;
								effect.reflected_damage = p_actor->apply_damage_detailed(raw_reflect, actor_auto_rev, actor_rem);
								if (!actor_rem.empty()) {
									handle_removed_statuses(target, p_actor, actor_rem, false, p_status_db, result.self_applied_status_names, result.self_applied_status_turns, result.status_messages, actor_auto_rev, 0);
								}
							}
						}
					}
				}

				if (target->is_alive() && allow_target_additional_effects) {
					{
						BattlerState::ScopedWeaponFilter actor_scope(p_actor.ptr(), pass.filter_by_weapon, pass.weapon);
						apply_status_remove_list(p_actor, target, p_action->get_status_removes(), p_status_db, effect.removed_status_names, effect.applied_status_names, effect.applied_status_turns, effect.status_messages, effect.auto_revived);
						apply_status_inflict_list(p_actor, target, p_action->get_status_inflicts(), p_status_db, effect.applied_status_names, effect.applied_status_turns, effect.status_messages, effect.auto_revived, ignore_status_resist, ignore_status_weakness, ignore_elem_resist, ignore_elem_weakness, 0, &effect.removed_status_names, ignore_self_status_res, nullptr, &effect.applied_buff_status, &effect.applied_debuff_status, &effect.atb_reset);
						if (is_crit && !p_action->get_critical_status_inflicts().is_empty()) {
							apply_status_inflict_list(p_actor, target, p_action->get_critical_status_inflicts(), p_status_db, effect.applied_status_names, effect.applied_status_turns, effect.status_messages, effect.auto_revived, ignore_status_resist, ignore_status_weakness, ignore_elem_resist, ignore_elem_weakness, 0, &effect.removed_status_names, ignore_self_status_res, nullptr, &effect.applied_buff_status, &effect.applied_debuff_status, &effect.atb_reset);
						}
						if (elem_resist_mult > 1.0 + 1e-6 && !p_action->get_weakness_status_inflicts().is_empty()) {
							apply_status_inflict_list(p_actor, target, p_action->get_weakness_status_inflicts(), p_status_db, effect.applied_status_names, effect.applied_status_turns, effect.status_messages, effect.auto_revived, ignore_status_resist, ignore_status_weakness, ignore_elem_resist, ignore_elem_weakness, 0, &effect.removed_status_names, ignore_self_status_res, nullptr, &effect.applied_buff_status, &effect.applied_debuff_status, &effect.atb_reset);
						}
						try_apply_legacy_status_and_modifier(p_actor, target, p_action, p_status_db, effect, ignore_status_resist, ignore_status_weakness, ignore_elem_resist, ignore_elem_weakness);
						// 武器影響ON時：キャラ自身（BattlerData）および装備・状態異常・パッシブ由来の攻撃時状態付与を適用
						if (affected_by_weapon) {
							apply_status_inflict_list(
									p_actor,
									target,
									p_actor->get_attack_status_inflicts(),
									p_status_db,
									effect.applied_status_names,
									effect.applied_status_turns,
									effect.status_messages,
									effect.auto_revived,
									ignore_status_resist,
									ignore_status_weakness,
									ignore_elem_resist,
									ignore_elem_weakness,
									0,
									&effect.removed_status_names,
									ignore_self_status_res,
									nullptr,
									&effect.applied_buff_status,
									&effect.applied_debuff_status,
									&effect.atb_reset);
							apply_status_inflict_list(
									p_actor,
									target,
									p_actor->get_profile_attack_status_inflicts_for_weapon(pass.filter_by_weapon, pass.weapon),
									p_status_db,
									effect.applied_status_names,
									effect.applied_status_turns,
									effect.status_messages,
									effect.auto_revived,
									ignore_status_resist,
									ignore_status_weakness,
									ignore_elem_resist,
									ignore_elem_weakness,
									0,
									&effect.removed_status_names,
									ignore_self_status_res,
									nullptr,
									&effect.applied_buff_status,
									&effect.applied_debuff_status,
									&effect.atb_reset);
						}
					}
					effect.defeated = !target->is_alive();
				}

				// 敵シールド減少・破壊判定（1ヒットにつき1回のみ判定：クリティカルまたは弱点で減少、同時発生でも1回扱い）
				if (target->is_alive() &&
						target->get_team() == BATTLE_TEAM_ENEMY &&
						target->get_current_shield() > 0 &&
						!target->has_disable_shield_reduction_status() &&
						(is_crit || elem_resist_mult > 1.0 + 1e-6)) {
					const double shield_res = target->get_effective_shield_damage_resistance();
					const int32_t shield_dec = static_cast<int32_t>(std::lround(std::max(0.0, 1.0 - shield_res)));
					if (shield_dec > 0) {
						const int32_t next_shield = std::max(0, target->get_current_shield() - shield_dec);
						target->set_current_shield(next_shield);
						effect.shield_reduced = shield_dec;
						effect.shield_remaining = next_shield;
						if (next_shield == 0) {
							effect.shield_broken = true;
							const godot::Ref<BattlerData> tdata = target->get_source_data();
							if (tdata.is_valid()) {
								effect.shield_break_animation_set_id = tdata->get_enemy_shield_break_animation_set_id();
								const godot::String break_st_id = tdata->get_enemy_shield_break_status_id();
								if (!break_st_id.is_empty() && p_status_db.is_valid()) {
									const godot::Ref<StatusEffectData> break_st = p_status_db->get_status_effect_by_id(break_st_id);
									if (break_st.is_valid()) {
										// シールド破壊時付与状態は状態耐性無視・確定付与
										effect.shield_break_status_name = break_st->get_display_name();
										if (break_st->get_instant_death_mode() == INSTANT_DEATH_KO) {
											effect.applied_status_names.push_back(break_st->get_display_name());
											effect.applied_status_turns.push_back(0);
											bool ko_rev = false;
											std::vector<godot::Ref<StatusEffectData>> ko_rem;
											target->force_knockout(ko_rev, ko_rem);
											if (ko_rev) {
												effect.auto_revived = true;
											}
											handle_removed_statuses(p_actor, target, ko_rem, false, p_status_db, effect.applied_status_names, effect.applied_status_turns, effect.status_messages, effect.auto_revived, 1);
										} else {
											const int32_t break_turns = break_st->get_is_permanent()
													? -1
													: std::max(1, roll_int_range(break_st->get_min_duration(), break_st->get_max_duration()));
											const std::vector<StatusEffectSnapshot> break_snaps = compute_status_effect_snapshots(p_actor, break_st);
											target->add_or_refresh_status_effect_snapshots(break_st, break_turns, false, break_snaps);
											if (break_st->get_reset_atb_on_apply()) {
												target->reset_atb();
												if (active_atb_reset_fn) {
													active_atb_reset_fn(target->get_instance_id());
												}
												effect.atb_reset = true;
											}
											effect.applied_status_names.push_back(break_st->get_display_name());
											effect.applied_status_turns.push_back(break_turns);
											const godot::String msg_tmpl = break_st->get_apply_message_enemy();
											if (!msg_tmpl.is_empty()) {
												effect.status_messages.push_back(target->format_status_message(msg_tmpl, break_st->get_display_name()));
											}
											if (target->is_alive() && !break_st->get_simultaneous_status_inflicts().is_empty()) {
												apply_status_inflict_list(
														p_actor,
														target,
														break_st->get_simultaneous_status_inflicts(),
														p_status_db,
														effect.applied_status_names,
														effect.applied_status_turns,
														effect.status_messages,
														effect.auto_revived,
														true,
														false,
														true,
														false,
														1,
														&effect.removed_status_names,
														false,
														nullptr,
														&effect.applied_buff_status,
														&effect.applied_debuff_status,
														&effect.atb_reset);
											}
										}
									}
								}
							}
							// 付与後、シールド値は初期値にリセットされる
							target->reset_shield_to_max();
							effect.shield_remaining = target->get_current_shield();
							effect.defeated = !target->is_alive();
						}
					}
				}
			}

			result.target_results.push_back(effect);
		}
		}
	}

	// 所持者の与ダメージ時解除率判定（相手にダメージを与えた場合、発動者自身の該当状態異常を解除）
	if (actor_dealt_any_damage && p_actor->is_alive()) {
		std::vector<godot::Ref<StatusEffectData>> deal_dmg_removed;
		const auto actor_removable = p_actor->get_removable_status_data_list();
		for (const auto &st : actor_removable) {
			if (st.is_valid() && st->get_remove_on_deal_damage_chance() > 0.0 && roll_chance(st->get_remove_on_deal_damage_chance())) {
				godot::Ref<StatusEffectData> rdata;
				godot::String rname;
				if (p_actor->remove_status_effect_with_data(st->get_status_id(), rdata, rname)) {
					result.self_removed_status_names.push_back(rname);
					if (rdata.is_valid()) {
						deal_dmg_removed.push_back(rdata);
					}
				}
			}
		}
		bool self_rem_rev = false;
		handle_removed_statuses(p_actor, p_actor, deal_dmg_removed, false, p_status_db, result.self_applied_status_names, result.self_applied_status_turns, result.status_messages, self_rem_rev, 0);
	}

	// 自分への状態解除・状態付与
	if (p_actor->is_alive()) {
		bool self_rev = false;
		apply_status_remove_list(p_actor, p_actor, p_action->get_self_status_removes(), p_status_db, result.self_removed_status_names, result.self_applied_status_names, result.self_applied_status_turns, result.status_messages, self_rev);
		apply_status_inflict_list(
				p_actor,
				p_actor,
				p_action->get_self_status_inflicts(),
				p_status_db,
				result.self_applied_status_names,
				result.self_applied_status_turns,
				result.status_messages,
				self_rev,
				actor_ignore_status_resist,
				actor_ignore_status_weakness,
				actor_ignore_elem_resist,
				actor_ignore_elem_weakness,
				0,
				&result.self_removed_status_names,
				ignore_self_status_res);
	}

	result.actor_tp_delta += p_actor->add_tp(p_action->get_tp_gain());
	result.succeeded = true;
	return result;
}

} // namespace hrpg
