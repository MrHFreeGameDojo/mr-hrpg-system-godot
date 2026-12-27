#ifndef HRPG_FORMULA_EVALUATOR_H
#define HRPG_FORMULA_EVALUATOR_H

#include <cstdint>

#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/string.hpp>

#include "battler_state.h"

namespace hrpg {

// 数式スクリプトの評価用途（モードごとに専用参照の有効範囲を制御する）
enum FormulaMode {
	FORMULA_MODE_DAMAGE = 0,
	FORMULA_MODE_HIT_RATE = 1,
	FORMULA_MODE_CRITICAL_RATE = 2,
	FORMULA_MODE_STATUS_INFLICT_RATE = 3,
	FORMULA_MODE_STATUS_DURATION = 4,
};

// 数式スクリプト評価時に参照するコンテキスト
struct FormulaContext {
	FormulaMode mode = FORMULA_MODE_DAMAGE;
	const BattlerState *actor = nullptr;
	const BattlerState *target = nullptr;
	const godot::Dictionary *int_vars = nullptr;
	const godot::Dictionary *float_vars = nullptr;
	int64_t party_gold = 0;

	// ダメージ計算専用
	double atkrate = 2.0;
	double defrate = 1.0;
	double hpcost = 0.0;
	double mpcost = 0.0;
	double tpcost = 0.0;
	double goldcost = 0.0;
	double variablecost = 0.0;

	// 命中率計算専用
	double actor_hit = 1.0;
	double actor_eva = 0.0;
	double target_hit = 1.0;
	double target_eva = 0.0;
	double skillhit = 1.0;
	double hit_success = 1.0;

	// クリティカル率計算専用
	double actor_cri = 0.0;
	double actor_cev = 0.0;
	double target_cri = 0.0;
	double target_cev = 0.0;
	double skillcri = 0.0;

	// 状態付与率計算専用
	double status_success = 0.0;

	// 状態ターン数計算専用
	double status_turn = 0.0;
};

// ダメージ計算・命中率・クリティカル率・状態付与率・状態ターン数向けの C++ 数式評価器。
// 再帰下降パーサにより例外を使わず安全に評価し、エラー時は false とエラーメッセージを返す。
class FormulaEvaluator {
public:
	static bool evaluate(
			const godot::String &p_script,
			const FormulaContext &p_ctx,
			double &r_result,
			godot::String &r_error);
};

} // namespace hrpg

#endif // HRPG_FORMULA_EVALUATOR_H
