#ifndef HRPG_ENEMY_ACTION_PATTERN_H
#define HRPG_ENEMY_ACTION_PATTERN_H

#include <cstdint>

#include <godot_cpp/classes/ref.hpp>
#include <godot_cpp/classes/resource.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/string.hpp>
#include <godot_cpp/variant/typed_array.hpp>

namespace hrpg {

// 敵行動パターンの条件1件を表すリソース。
// 1つの行動パターンに複数登録でき、すべて満たしたときのみその行動パターンが候補となる（AND条件）。
class EnemyActionCondition : public godot::Resource {
	GDCLASS(EnemyActionCondition, godot::Resource)

public:
	enum ConditionType : int32_t {
		ENEMY_COND_HP_RATE = 0,     // HP割合条件
		ENEMY_COND_MP_RATE = 1,     // MP割合条件
		ENEMY_COND_TP_RATE = 2,     // TP割合条件
		ENEMY_COND_GENERIC = 3,     // 汎用条件判定
		ENEMY_COND_MULTI_ACTION = 4,// 複数行動条件（何回目の行動か）
		ENEMY_COND_PARTY_LEVEL = 5, // パーティレベル条件
		ENEMY_COND_TURN = 6         // ターン数条件 (A + B * alpha)
	};

	enum ConditionTargetScope : int32_t {
		ENEMY_COND_SCOPE_SELF = 0,       // 自分
		ENEMY_COND_SCOPE_SINGLE_FOE = 1, // 敵側1人（プレイヤーパーティ側1人）
		ENEMY_COND_SCOPE_SINGLE_ALLY = 2,// 味方側1人（敵パーティ側1人）
		ENEMY_COND_SCOPE_ALL_FOES = 3,   // 敵側全体（プレイヤーパーティ側全体）
		ENEMY_COND_SCOPE_ALL_ALLIES = 4  // 味方側全体（敵パーティ側全体）
	};

	enum PartyLevelCompareMode : int32_t {
		PARTY_LEVEL_MODE_RANGE = 0,   // 設定値A ～ 設定値B の範囲内
		PARTY_LEVEL_MODE_STRONGER = 1,// 自分より強い（パーティ平均Lv >= 自分Lv * (1 + 割合)）
		PARTY_LEVEL_MODE_WEAKER = 2   // 自分より弱い（パーティ平均Lv <= 自分Lv * (1 - 割合)）
	};

private:
	int32_t condition_type = ENEMY_COND_HP_RATE;
	int32_t target_scope = ENEMY_COND_SCOPE_SELF;

	// HP / MP / TP 条件用割合範囲 (設定値A〜設定値B)
	double min_rate = 0.0;
	double max_rate = 1.0;

	// 汎用条件判定用 (ConditionDatabase の condition_id)
	godot::String generic_condition_id;

	// 複数行動条件用 (0=回数不問で常に成立、1以上=N回目の行動)
	int32_t action_index = 0;

	// パーティレベル条件用
	int32_t party_level_mode = PARTY_LEVEL_MODE_RANGE;
	int32_t level_min = 1;
	int32_t level_max = 999;
	double level_diff_rate = 0.2;

	// ターン数条件用 (設定値A + 設定値B * alpha, alpha >= 0)
	int32_t turn_start = 1;
	int32_t turn_step = 0;

protected:
	static void _bind_methods();

public:
	EnemyActionCondition() = default;
	~EnemyActionCondition() override = default;

	void set_condition_type(int32_t p_type);
	int32_t get_condition_type() const;

	void set_target_scope(int32_t p_scope);
	int32_t get_target_scope() const;

	void set_min_rate(double p_rate);
	double get_min_rate() const;

	void set_max_rate(double p_rate);
	double get_max_rate() const;

	void set_generic_condition_id(const godot::String &p_id);
	godot::String get_generic_condition_id() const;

	void set_action_index(int32_t p_index);
	int32_t get_action_index() const;

	void set_party_level_mode(int32_t p_mode);
	int32_t get_party_level_mode() const;

	void set_level_min(int32_t p_lv);
	int32_t get_level_min() const;

	void set_level_max(int32_t p_lv);
	int32_t get_level_max() const;

	void set_level_diff_rate(double p_rate);
	double get_level_diff_rate() const;

	void set_turn_start(int32_t p_turn);
	int32_t get_turn_start() const;

	void set_turn_step(int32_t p_step);
	int32_t get_turn_step() const;
};

// 敵バトラー専用の行動パターン1件（行動・条件リスト・優先度・行動対象）
class EnemyActionPattern : public godot::Resource {
	GDCLASS(EnemyActionPattern, godot::Resource)

public:
	enum ActionKind : int32_t {
		ENEMY_ACTION_ATTACK = 0,   // 通常攻撃
		ENEMY_ACTION_SKILL = 1,    // スキル
		ENEMY_ACTION_WAIT = 2,     // 待機
		ENEMY_ACTION_DEFENSE = 3,  // 防御
		ENEMY_ACTION_ESCAPE = 4,   // 逃げる
		ENEMY_ACTION_SUMMON = 5,   // 仲間を呼ぶ
		ENEMY_ACTION_TRANSFORM = 6 // 変身
	};

	enum TransformHpMpMode : int32_t {
		TRANSFORM_KEEP_VALUE = 0, // HP/MPを現在値そのまま引き継ぐ
		TRANSFORM_FULL_RECOVER = 1, // HP/MPを全回復する
		TRANSFORM_KEEP_RATIO = 2  // HP/MPの割合をそのまま引き継ぐ
	};

	enum TargetStrategy : int32_t {
		TARGET_STRATEGY_RANDOM = 0,           // ランダム
		TARGET_STRATEGY_LOWEST_HP = 1,        // HPが最低の対象
		TARGET_STRATEGY_HIGHEST_HP = 2,       // HPが最高の対象
		TARGET_STRATEGY_LOWEST_MAX_HP = 3,    // 最大HPが最低の対象
		TARGET_STRATEGY_HIGHEST_MAX_HP = 4,   // 最大HPが最高の対象
		TARGET_STRATEGY_LOWEST_HP_RATE = 5,   // HP割合が最低の対象
		TARGET_STRATEGY_HIGHEST_HP_RATE = 6,  // HP割合が最高の対象
		TARGET_STRATEGY_CONDITION_RANDOM = 7, // 汎用条件を満たした対象のうちランダム
		TARGET_STRATEGY_DEAD_RANDOM = 8,      // 戦闘不能の対象のうちランダム
		TARGET_STRATEGY_SELF = 9              // 自分
	};

private:
	int32_t action_kind = ENEMY_ACTION_ATTACK;
	godot::String skill_id;
	godot::String summon_battler_id;
	double summon_reward_reduction_rate = 0.0; // 旧互換用（exp/gold両減少率へ同期反映）
	double summon_exp_reduction_rate = 0.0;    // 獲得経験値減少率 (0.0=減少なし, 1.0=経験値0)
	double summon_gold_reduction_rate = 0.0;   // 獲得金額減少率 (0.0=減少なし, 1.0=金額0)
	bool summon_disable_drop = false;          // 仲間呼び時ドロップ無効
	bool summon_disable_steal = false;         // 仲間呼び時盗む無効
	bool summon_disable_item_morph = false;    // 仲間呼び時アイテム変化無効
	godot::String transform_battler_id;
	int32_t transform_hp_mp_mode = TRANSFORM_KEEP_VALUE;

	godot::TypedArray<EnemyActionCondition> conditions;
	int32_t priority = 5;
	int32_t target_strategy = TARGET_STRATEGY_RANDOM;
	godot::String target_condition_id;

protected:
	static void _bind_methods();

public:
	EnemyActionPattern() = default;
	~EnemyActionPattern() override = default;

	void set_action_kind(int32_t p_kind);
	int32_t get_action_kind() const;

	void set_skill_id(const godot::String &p_id);
	godot::String get_skill_id() const;

	void set_summon_battler_id(const godot::String &p_id);
	godot::String get_summon_battler_id() const;

	void set_summon_reward_reduction_rate(double p_rate);
	double get_summon_reward_reduction_rate() const;

	void set_summon_exp_reduction_rate(double p_rate);
	double get_summon_exp_reduction_rate() const;

	void set_summon_gold_reduction_rate(double p_rate);
	double get_summon_gold_reduction_rate() const;

	void set_summon_disable_drop(bool p_disable);
	bool get_summon_disable_drop() const;

	void set_summon_disable_steal(bool p_disable);
	bool get_summon_disable_steal() const;

	void set_summon_disable_item_morph(bool p_disable);
	bool get_summon_disable_item_morph() const;

	void set_transform_battler_id(const godot::String &p_id);
	godot::String get_transform_battler_id() const;

	void set_transform_hp_mp_mode(int32_t p_mode);
	int32_t get_transform_hp_mp_mode() const;

	void set_conditions(const godot::TypedArray<EnemyActionCondition> &p_conditions);
	godot::TypedArray<EnemyActionCondition> get_conditions() const;

	void set_priority(int32_t p_priority);
	int32_t get_priority() const;

	void set_target_strategy(int32_t p_strategy);
	int32_t get_target_strategy() const;

	void set_target_condition_id(const godot::String &p_id);
	godot::String get_target_condition_id() const;
};

} // namespace hrpg

#endif // HRPG_ENEMY_ACTION_PATTERN_H
