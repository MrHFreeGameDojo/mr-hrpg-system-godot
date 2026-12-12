#include "stat_resistance_calculator.h"

#include <algorithm>
#include <cmath>

namespace hrpg {

godot::Dictionary StatCalculationResult::to_dictionary() const {
	godot::Dictionary dict;
	dict["base_value"] = base_value;
	dict["add_rate"] = add_rate;
	dict["mul_rate"] = mul_rate;
	dict["flat_addition"] = flat_addition;
	dict["flat_reduction"] = flat_reduction;
	dict["raw_value"] = raw_value;
	dict["final_value"] = final_value;
	return dict;
}

godot::Dictionary ElementResistanceResult::to_dictionary() const {
	godot::Dictionary dict;
	dict["damage_multiplier"] = damage_multiplier;
	dict["effective_resistance"] = effective_resistance;
	dict["max_absorb_resistance"] = max_absorb_resistance;
	dict["weakness_rate"] = weakness_rate;
	dict["mitigation_rate"] = mitigation_rate;
	dict["is_absorbed"] = is_absorbed;
	dict["is_nullified"] = is_nullified;
	return dict;
}

void StatResistanceCalculator::_bind_methods() {
	using namespace godot;

	ClassDB::bind_static_method(
			"StatResistanceCalculator",
			D_METHOD("calculate_stat_detailed", "base_value", "modifiers", "min_cap", "max_cap"),
			&StatResistanceCalculator::calculate_stat_detailed,
			DEFVAL(0.0),
			DEFVAL(1e18));
	ClassDB::bind_static_method(
			"StatResistanceCalculator",
			D_METHOD("calculate_stat", "base_value", "modifiers", "min_cap", "max_cap"),
			&StatResistanceCalculator::calculate_stat,
			DEFVAL(0.0),
			DEFVAL(1e18));
	ClassDB::bind_static_method(
			"StatResistanceCalculator",
			D_METHOD("calculate_element_resistance_detailed", "resistances", "absorb_priority"),
			&StatResistanceCalculator::calculate_element_resistance_detailed,
			DEFVAL(false));
	ClassDB::bind_static_method(
			"StatResistanceCalculator",
			D_METHOD("calculate_element_damage_multiplier", "resistances", "absorb_priority"),
			&StatResistanceCalculator::calculate_element_damage_multiplier,
			DEFVAL(false));
}

StatCalculationResult StatResistanceCalculator::calculate_stat_phases(
		double p_base_value,
		const std::vector<StatModifierEntry> &p_modifiers,
		double p_min_cap,
		double p_max_cap) {
	StatCalculationResult result;
	result.base_value = p_base_value;

	double add_rate = 1.0;
	double mul_rate = 1.0;
	double flat_addition = 0.0;
	double flat_reduction = 0.0;

	// 性質ごとの計算フェーズへ振り分け（入力順序に依存しない可換計算）
	for (const StatModifierEntry &mod : p_modifiers) {
		// 1. 加算フェーズ（増加補正: +X% / 倍率 1.0 超）
		if (mod.rate > 0.0) {
			add_rate += mod.rate;
		} else if (mod.rate < 0.0) {
			// 2. 乗算フェーズ（減少・減衰補正: 残存率 1.0 - 減少率 を乗算し 0 以下への符号反転を防ぐ）
			const double reduction_rate = -mod.rate;
			const double remaining_rate = std::clamp(1.0 - reduction_rate, 0.0, 1.0);
			mul_rate *= remaining_rate;
		}

		// 3. 固定値フェーズ用集計（倍率計算完了後に実数加減算を行う）
		if (mod.flat > 0.0) {
			flat_addition += mod.flat;
		} else if (mod.flat < 0.0) {
			flat_reduction += -mod.flat;
		}
	}

	const double min_cap = std::min(p_min_cap, p_max_cap);
	const double max_cap = std::max(p_min_cap, p_max_cap);
	const double raw_value = (p_base_value * add_rate * mul_rate) + flat_addition - flat_reduction;

	result.add_rate = add_rate;
	result.mul_rate = mul_rate;
	result.flat_addition = flat_addition;
	result.flat_reduction = flat_reduction;
	result.raw_value = raw_value;
	result.final_value = std::clamp(raw_value, min_cap, max_cap);
	return result;
}

ElementResistanceResult StatResistanceCalculator::calculate_element_resistance_phases(
		const std::vector<int32_t> &p_resistances,
		bool p_absorb_priority) {
	ElementResistanceResult result;

	bool has_absorb = false;
	int32_t max_absorb = 0;
	std::vector<int32_t> mitigations;
	int64_t weakness_sum = 0;

	// 1. 各耐性要素を 3 帯域（吸収 >=100 / 軽減 1..99 / 弱点 <=0）へ分類
	for (const int32_t r : p_resistances) {
		if (r >= 100) {
			if (!has_absorb || r > max_absorb) {
				has_absorb = true;
				max_absorb = r;
			}
		} else if (r > 0) {
			mitigations.push_back(r);
		} else if (r < 0) {
			weakness_sum += static_cast<int64_t>(r);
		}
	}

	// 2. 吸収帯域が存在する場合の特殊・上書き判定
	if (has_absorb) {
		result.max_absorb_resistance = max_absorb;
		if (p_absorb_priority) {
			// 吸収絶対優先モード：弱点デバフや軽減を無視して最大吸収値のみを採用
			double mult = -((static_cast<double>(max_absorb) - 100.0) / 100.0);
			if (mult == 0.0) {
				mult = 0.0; // -0.0 の正規化
			}
			result.damage_multiplier = mult;
			result.effective_resistance = 1.0 - mult;
			result.is_absorbed = (mult < 0.0);
			result.is_nullified = (mult == 0.0);
			return result;
		}

		// デフォルト：最大吸収値から弱点デバフ分を加減算してから帯域を再判定
		const int64_t adjusted = static_cast<int64_t>(max_absorb) + weakness_sum;
		if (adjusted >= 100) {
			double mult = -((static_cast<double>(adjusted) - 100.0) / 100.0);
			if (mult == 0.0) {
				mult = 0.0;
			}
			result.damage_multiplier = mult;
			result.effective_resistance = 1.0 - mult;
			result.is_absorbed = (mult < 0.0);
			result.is_nullified = (mult == 0.0);
			return result;
		}

		// 弱点分は最大吸収値との相殺で消費済みとし、残余値を対応帯域へ再配置
		weakness_sum = 0;
		if (adjusted > 0) {
			mitigations.push_back(static_cast<int32_t>(adjusted));
		} else if (adjusted < 0) {
			weakness_sum = adjusted;
		}
	}

	// 3. 加算フェーズ（弱点帯域：0 以下の要素をすべて加算）
	const double weakness_rate = 1.0 + (static_cast<double>(-weakness_sum) / 100.0);

	// 4. 乗算フェーズ（軽減帯域：0 < r < 100 の要素の残存率を乗算）
	double mitigation_rate = 1.0;
	for (const int32_t r : mitigations) {
		mitigation_rate *= (1.0 - (static_cast<double>(r) / 100.0));
	}

	const double damage_multiplier = weakness_rate * mitigation_rate;
	result.weakness_rate = weakness_rate;
	result.mitigation_rate = mitigation_rate;
	result.damage_multiplier = damage_multiplier;
	result.effective_resistance = 1.0 - damage_multiplier;
	result.is_absorbed = (damage_multiplier < 0.0);
	result.is_nullified = (damage_multiplier == 0.0);
	return result;
}

static std::vector<StatModifierEntry> parse_modifier_array(const godot::Array &p_modifiers) {
	std::vector<StatModifierEntry> list;
	list.reserve(static_cast<size_t>(p_modifiers.size()));

	for (int64_t i = 0; i < p_modifiers.size(); ++i) {
		const godot::Variant &item = p_modifiers[i];
		if (item.get_type() == godot::Variant::DICTIONARY) {
			const godot::Dictionary dict = item;
			double rate = 0.0;
			if (dict.has("rate")) {
				rate = static_cast<double>(dict["rate"]);
			} else if (dict.has("multiplier")) {
				const double mult = static_cast<double>(dict["multiplier"]);
				rate = (mult < 0.0) ? -1.0 : (mult - 1.0);
			}
			const double flat = dict.has("flat") ? static_cast<double>(dict["flat"]) : 0.0;
			list.emplace_back(rate, flat);
		} else if (item.get_type() == godot::Variant::FLOAT || item.get_type() == godot::Variant::INT) {
			list.emplace_back(static_cast<double>(item), 0.0);
		}
	}
	return list;
}

godot::Dictionary StatResistanceCalculator::calculate_stat_detailed(
		double p_base_value,
		const godot::Array &p_modifiers,
		double p_min_cap,
		double p_max_cap) {
	const std::vector<StatModifierEntry> mods = parse_modifier_array(p_modifiers);
	return calculate_stat_phases(p_base_value, mods, p_min_cap, p_max_cap).to_dictionary();
}

double StatResistanceCalculator::calculate_stat(
		double p_base_value,
		const godot::Array &p_modifiers,
		double p_min_cap,
		double p_max_cap) {
	const std::vector<StatModifierEntry> mods = parse_modifier_array(p_modifiers);
	return calculate_stat_phases(p_base_value, mods, p_min_cap, p_max_cap).final_value;
}

godot::Dictionary StatResistanceCalculator::calculate_element_resistance_detailed(
		const godot::PackedInt32Array &p_resistances,
		bool p_absorb_priority) {
	std::vector<int32_t> list;
	list.reserve(static_cast<size_t>(p_resistances.size()));
	for (int64_t i = 0; i < p_resistances.size(); ++i) {
		list.push_back(p_resistances[i]);
	}
	return calculate_element_resistance_phases(list, p_absorb_priority).to_dictionary();
}

double StatResistanceCalculator::calculate_element_damage_multiplier(
		const godot::PackedInt32Array &p_resistances,
		bool p_absorb_priority) {
	std::vector<int32_t> list;
	list.reserve(static_cast<size_t>(p_resistances.size()));
	for (int64_t i = 0; i < p_resistances.size(); ++i) {
		list.push_back(p_resistances[i]);
	}
	return calculate_element_resistance_phases(list, p_absorb_priority).damage_multiplier;
}

} // namespace hrpg
