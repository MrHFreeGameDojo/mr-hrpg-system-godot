#ifndef HRPG_STAT_RESISTANCE_CALCULATOR_H
#define HRPG_STAT_RESISTANCE_CALCULATOR_H

#include <cstdint>
#include <limits>
#include <vector>

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>

namespace hrpg {

// 汎用ステータス補正 1 要素の定義
// rate > 0.0: 増加補正 (+X%) -> 加算フェーズで合算
// rate < 0.0: 減少・減衰補正 (-X%) -> 乗算フェーズで残存率 (1.0 - 減少率) を乗算
// flat != 0.0: 固定値増減 -> 倍率計算完了後の特殊・固定値フェーズで加減算
struct StatModifierEntry {
	double rate = 0.0;
	double flat = 0.0;

	StatModifierEntry() = default;
	StatModifierEntry(double p_rate, double p_flat) : rate(p_rate), flat(p_flat) {}

	static StatModifierEntry from_rate(double p_rate) {
		return StatModifierEntry(p_rate, 0.0);
	}

	static StatModifierEntry from_multiplier(double p_multiplier) {
		if (p_multiplier < 0.0) {
			return StatModifierEntry(-1.0, 0.0);
		}
		return StatModifierEntry(p_multiplier - 1.0, 0.0);
	}

	static StatModifierEntry from_flat(double p_flat) {
		return StatModifierEntry(0.0, p_flat);
	}
};

// 汎用ステータス補正のフェーズ別計算結果
struct StatCalculationResult {
	double base_value = 0.0;
	double add_rate = 1.0;        // 加算フェーズ: 1.0 + sum(positiveModifiers)
	double mul_rate = 1.0;        // 乗算フェーズ: product(1.0 - reductionRate)
	double flat_addition = 0.0;   // 固定値加算の合計
	double flat_reduction = 0.0;  // 固定値減算の合計（非負の実数）
	double raw_value = 0.0;       // クランプ前: (baseValue * addRate * mulRate) + flatAddition - flatReduction
	double final_value = 0.0;     // クランプ後: clamp(rawValue, minCap, maxCap)

	godot::Dictionary to_dictionary() const;
};

// 属性耐性の 3 帯域計算結果
struct ElementResistanceResult {
	double damage_multiplier = 1.0;     // 最終被ダメージ倍率（負値=吸収回復、0.0=完全無効、1.0=等倍）
	double effective_resistance = 0.0;  // 等価耐性率（1.0 - damage_multiplier、例: 0.75 = +75%耐性）
	int32_t max_absorb_resistance = 0;  // 吸収帯域 (>= 100) が存在した場合の最大値
	double weakness_rate = 1.0;         // 弱点・通常帯域倍率: 1.0 + sum(|r| / 100.0)
	double mitigation_rate = 1.0;       // 軽減帯域倍率: product(1.0 - r / 100.0)
	bool is_absorbed = false;           // damage_multiplier < 0.0
	bool is_nullified = false;          // damage_multiplier == 0.0

	godot::Dictionary to_dictionary() const;
};

// 補正要素を「加算フェーズ」「乗算フェーズ」「特殊・固定値フェーズ」に分離して処理する計算クラス。
// 適用順序による差異（非可換性）や、乗算による符号反転・軽減合算での意図しない無敵化を防止する。
class StatResistanceCalculator : public godot::RefCounted {
	GDCLASS(StatResistanceCalculator, godot::RefCounted)

protected:
	static void _bind_methods();

public:
	StatResistanceCalculator() = default;
	~StatResistanceCalculator() override = default;

	// C++ コア用：汎用ステータス補正（フェーズ分離）
	static StatCalculationResult calculate_stat_phases(
			double p_base_value,
			const std::vector<StatModifierEntry> &p_modifiers,
			double p_min_cap = 0.0,
			double p_max_cap = std::numeric_limits<double>::infinity());

	// C++ コア用：属性耐性 3 帯域ルール計算
	static ElementResistanceResult calculate_element_resistance_phases(
			const std::vector<int32_t> &p_resistances,
			bool p_absorb_priority = false);

	// Godot (GDScript) バインド用 API
	static godot::Dictionary calculate_stat_detailed(
			double p_base_value,
			const godot::Array &p_modifiers,
			double p_min_cap = 0.0,
			double p_max_cap = 1e18);

	static double calculate_stat(
			double p_base_value,
			const godot::Array &p_modifiers,
			double p_min_cap = 0.0,
			double p_max_cap = 1e18);

	static godot::Dictionary calculate_element_resistance_detailed(
			const godot::PackedInt32Array &p_resistances,
			bool p_absorb_priority = false);

	static double calculate_element_damage_multiplier(
			const godot::PackedInt32Array &p_resistances,
			bool p_absorb_priority = false);
};

} // namespace hrpg

#endif // HRPG_STAT_RESISTANCE_CALCULATOR_H
