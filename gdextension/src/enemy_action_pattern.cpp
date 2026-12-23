#include "enemy_action_pattern.h"

#include <algorithm>

namespace hrpg {

// ============================================================================
// EnemyActionCondition
// ============================================================================

void EnemyActionCondition::_bind_methods() {
	using namespace godot;

#define BIND_COND_PROP(var_type, name)                                                           \
	ClassDB::bind_method(D_METHOD("set_" #name, "value"), &EnemyActionCondition::set_##name);    \
	ClassDB::bind_method(D_METHOD("get_" #name), &EnemyActionCondition::get_##name);             \
	ADD_PROPERTY(PropertyInfo(var_type, #name), "set_" #name, "get_" #name)

	BIND_COND_PROP(Variant::INT, condition_type);
	BIND_COND_PROP(Variant::INT, target_scope);
	BIND_COND_PROP(Variant::FLOAT, min_rate);
	BIND_COND_PROP(Variant::FLOAT, max_rate);
	BIND_COND_PROP(Variant::STRING, generic_condition_id);
	BIND_COND_PROP(Variant::INT, action_index);
	BIND_COND_PROP(Variant::INT, party_level_mode);
	BIND_COND_PROP(Variant::INT, level_min);
	BIND_COND_PROP(Variant::INT, level_max);
	BIND_COND_PROP(Variant::FLOAT, level_diff_rate);
	BIND_COND_PROP(Variant::INT, turn_start);
	BIND_COND_PROP(Variant::INT, turn_step);

#undef BIND_COND_PROP

	BIND_CONSTANT(ENEMY_COND_HP_RATE);
	BIND_CONSTANT(ENEMY_COND_MP_RATE);
	BIND_CONSTANT(ENEMY_COND_TP_RATE);
	BIND_CONSTANT(ENEMY_COND_GENERIC);
	BIND_CONSTANT(ENEMY_COND_MULTI_ACTION);
	BIND_CONSTANT(ENEMY_COND_PARTY_LEVEL);
	BIND_CONSTANT(ENEMY_COND_TURN);

	BIND_CONSTANT(ENEMY_COND_SCOPE_SELF);
	BIND_CONSTANT(ENEMY_COND_SCOPE_SINGLE_FOE);
	BIND_CONSTANT(ENEMY_COND_SCOPE_SINGLE_ALLY);
	BIND_CONSTANT(ENEMY_COND_SCOPE_ALL_FOES);
	BIND_CONSTANT(ENEMY_COND_SCOPE_ALL_ALLIES);

	BIND_CONSTANT(PARTY_LEVEL_MODE_RANGE);
	BIND_CONSTANT(PARTY_LEVEL_MODE_STRONGER);
	BIND_CONSTANT(PARTY_LEVEL_MODE_WEAKER);
}

void EnemyActionCondition::set_condition_type(int32_t p_type) {
	condition_type = std::clamp(p_type, static_cast<int32_t>(ENEMY_COND_HP_RATE), static_cast<int32_t>(ENEMY_COND_TURN));
}
int32_t EnemyActionCondition::get_condition_type() const { return condition_type; }

void EnemyActionCondition::set_target_scope(int32_t p_scope) {
	target_scope = std::clamp(p_scope, static_cast<int32_t>(ENEMY_COND_SCOPE_SELF), static_cast<int32_t>(ENEMY_COND_SCOPE_ALL_ALLIES));
}
int32_t EnemyActionCondition::get_target_scope() const { return target_scope; }

void EnemyActionCondition::set_min_rate(double p_rate) { min_rate = std::clamp(p_rate, 0.0, 1.0); }
double EnemyActionCondition::get_min_rate() const { return min_rate; }

void EnemyActionCondition::set_max_rate(double p_rate) { max_rate = std::clamp(p_rate, 0.0, 1.0); }
double EnemyActionCondition::get_max_rate() const { return max_rate; }

void EnemyActionCondition::set_generic_condition_id(const godot::String &p_id) { generic_condition_id = p_id; }
godot::String EnemyActionCondition::get_generic_condition_id() const { return generic_condition_id; }

void EnemyActionCondition::set_action_index(int32_t p_index) { action_index = std::max(0, p_index); }
int32_t EnemyActionCondition::get_action_index() const { return action_index; }

void EnemyActionCondition::set_party_level_mode(int32_t p_mode) {
	party_level_mode = std::clamp(p_mode, static_cast<int32_t>(PARTY_LEVEL_MODE_RANGE), static_cast<int32_t>(PARTY_LEVEL_MODE_WEAKER));
}
int32_t EnemyActionCondition::get_party_level_mode() const { return party_level_mode; }

void EnemyActionCondition::set_level_min(int32_t p_lv) { level_min = std::clamp(p_lv, 1, 999); }
int32_t EnemyActionCondition::get_level_min() const { return level_min; }

void EnemyActionCondition::set_level_max(int32_t p_lv) { level_max = std::clamp(p_lv, 1, 999); }
int32_t EnemyActionCondition::get_level_max() const { return level_max; }

void EnemyActionCondition::set_level_diff_rate(double p_rate) { level_diff_rate = std::clamp(p_rate, 0.0, 10.0); }
double EnemyActionCondition::get_level_diff_rate() const { return level_diff_rate; }

void EnemyActionCondition::set_turn_start(int32_t p_turn) { turn_start = std::max(1, p_turn); }
int32_t EnemyActionCondition::get_turn_start() const { return turn_start; }

void EnemyActionCondition::set_turn_step(int32_t p_step) { turn_step = std::max(0, p_step); }
int32_t EnemyActionCondition::get_turn_step() const { return turn_step; }

// ============================================================================
// EnemyActionPattern
// ============================================================================

void EnemyActionPattern::_bind_methods() {
	using namespace godot;

#define BIND_PAT_PROP(var_type, name)                                                           \
	ClassDB::bind_method(D_METHOD("set_" #name, "value"), &EnemyActionPattern::set_##name);     \
	ClassDB::bind_method(D_METHOD("get_" #name), &EnemyActionPattern::get_##name);              \
	ADD_PROPERTY(PropertyInfo(var_type, #name), "set_" #name, "get_" #name)

	BIND_PAT_PROP(Variant::INT, action_kind);
	BIND_PAT_PROP(Variant::STRING, skill_id);
	BIND_PAT_PROP(Variant::STRING, summon_battler_id);
	// 旧互換用: 読み込み・スクリプト代入は有効、新規保存時は exp/gold 分割フィールドのみ書き出す
	ClassDB::bind_method(D_METHOD("set_summon_reward_reduction_rate", "value"), &EnemyActionPattern::set_summon_reward_reduction_rate);
	ClassDB::bind_method(D_METHOD("get_summon_reward_reduction_rate"), &EnemyActionPattern::get_summon_reward_reduction_rate);
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "summon_reward_reduction_rate", PROPERTY_HINT_NONE, "", PROPERTY_USAGE_NONE), "set_summon_reward_reduction_rate", "get_summon_reward_reduction_rate");
	BIND_PAT_PROP(Variant::FLOAT, summon_exp_reduction_rate);
	BIND_PAT_PROP(Variant::FLOAT, summon_gold_reduction_rate);
	BIND_PAT_PROP(Variant::BOOL, summon_disable_drop);
	BIND_PAT_PROP(Variant::BOOL, summon_disable_steal);
	BIND_PAT_PROP(Variant::BOOL, summon_disable_item_morph);
	BIND_PAT_PROP(Variant::STRING, transform_battler_id);
	BIND_PAT_PROP(Variant::INT, transform_hp_mp_mode);

	const String cond_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":EnemyActionCondition";
	ClassDB::bind_method(D_METHOD("set_conditions", "conditions"), &EnemyActionPattern::set_conditions);
	ClassDB::bind_method(D_METHOD("get_conditions"), &EnemyActionPattern::get_conditions);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "conditions", PROPERTY_HINT_ARRAY_TYPE, cond_hint), "set_conditions", "get_conditions");

	BIND_PAT_PROP(Variant::INT, priority);
	BIND_PAT_PROP(Variant::INT, target_strategy);
	BIND_PAT_PROP(Variant::STRING, target_condition_id);

#undef BIND_PAT_PROP

	BIND_CONSTANT(ENEMY_ACTION_ATTACK);
	BIND_CONSTANT(ENEMY_ACTION_SKILL);
	BIND_CONSTANT(ENEMY_ACTION_WAIT);
	BIND_CONSTANT(ENEMY_ACTION_DEFENSE);
	BIND_CONSTANT(ENEMY_ACTION_ESCAPE);
	BIND_CONSTANT(ENEMY_ACTION_SUMMON);
	BIND_CONSTANT(ENEMY_ACTION_TRANSFORM);

	BIND_CONSTANT(TRANSFORM_KEEP_VALUE);
	BIND_CONSTANT(TRANSFORM_FULL_RECOVER);
	BIND_CONSTANT(TRANSFORM_KEEP_RATIO);

	BIND_CONSTANT(TARGET_STRATEGY_RANDOM);
	BIND_CONSTANT(TARGET_STRATEGY_LOWEST_HP);
	BIND_CONSTANT(TARGET_STRATEGY_HIGHEST_HP);
	BIND_CONSTANT(TARGET_STRATEGY_LOWEST_MAX_HP);
	BIND_CONSTANT(TARGET_STRATEGY_HIGHEST_MAX_HP);
	BIND_CONSTANT(TARGET_STRATEGY_LOWEST_HP_RATE);
	BIND_CONSTANT(TARGET_STRATEGY_HIGHEST_HP_RATE);
	BIND_CONSTANT(TARGET_STRATEGY_CONDITION_RANDOM);
	BIND_CONSTANT(TARGET_STRATEGY_DEAD_RANDOM);
	BIND_CONSTANT(TARGET_STRATEGY_SELF);
}

void EnemyActionPattern::set_action_kind(int32_t p_kind) {
	action_kind = std::clamp(p_kind, static_cast<int32_t>(ENEMY_ACTION_ATTACK), static_cast<int32_t>(ENEMY_ACTION_TRANSFORM));
}
int32_t EnemyActionPattern::get_action_kind() const { return action_kind; }

void EnemyActionPattern::set_skill_id(const godot::String &p_id) { skill_id = p_id; }
godot::String EnemyActionPattern::get_skill_id() const { return skill_id; }

void EnemyActionPattern::set_summon_battler_id(const godot::String &p_id) { summon_battler_id = p_id; }
godot::String EnemyActionPattern::get_summon_battler_id() const { return summon_battler_id; }

void EnemyActionPattern::set_summon_reward_reduction_rate(double p_rate) {
	const double clamped = std::clamp(p_rate, 0.0, 1.0);
	summon_reward_reduction_rate = clamped;
	summon_exp_reduction_rate = clamped;
	summon_gold_reduction_rate = clamped;
}
double EnemyActionPattern::get_summon_reward_reduction_rate() const { return summon_exp_reduction_rate; }

void EnemyActionPattern::set_summon_exp_reduction_rate(double p_rate) {
	summon_exp_reduction_rate = std::clamp(p_rate, 0.0, 1.0);
	summon_reward_reduction_rate = summon_exp_reduction_rate;
}
double EnemyActionPattern::get_summon_exp_reduction_rate() const { return summon_exp_reduction_rate; }

void EnemyActionPattern::set_summon_gold_reduction_rate(double p_rate) {
	summon_gold_reduction_rate = std::clamp(p_rate, 0.0, 1.0);
}
double EnemyActionPattern::get_summon_gold_reduction_rate() const { return summon_gold_reduction_rate; }

void EnemyActionPattern::set_summon_disable_drop(bool p_disable) { summon_disable_drop = p_disable; }
bool EnemyActionPattern::get_summon_disable_drop() const { return summon_disable_drop; }

void EnemyActionPattern::set_summon_disable_steal(bool p_disable) { summon_disable_steal = p_disable; }
bool EnemyActionPattern::get_summon_disable_steal() const { return summon_disable_steal; }

void EnemyActionPattern::set_summon_disable_item_morph(bool p_disable) { summon_disable_item_morph = p_disable; }
bool EnemyActionPattern::get_summon_disable_item_morph() const { return summon_disable_item_morph; }

void EnemyActionPattern::set_transform_battler_id(const godot::String &p_id) { transform_battler_id = p_id; }
godot::String EnemyActionPattern::get_transform_battler_id() const { return transform_battler_id; }

void EnemyActionPattern::set_transform_hp_mp_mode(int32_t p_mode) {
	transform_hp_mp_mode = std::clamp(p_mode, static_cast<int32_t>(TRANSFORM_KEEP_VALUE), static_cast<int32_t>(TRANSFORM_KEEP_RATIO));
}
int32_t EnemyActionPattern::get_transform_hp_mp_mode() const { return transform_hp_mp_mode; }

void EnemyActionPattern::set_conditions(const godot::TypedArray<EnemyActionCondition> &p_conditions) { conditions = p_conditions; }
godot::TypedArray<EnemyActionCondition> EnemyActionPattern::get_conditions() const { return conditions; }

void EnemyActionPattern::set_priority(int32_t p_priority) { priority = p_priority; }
int32_t EnemyActionPattern::get_priority() const { return priority; }

void EnemyActionPattern::set_target_strategy(int32_t p_strategy) {
	target_strategy = std::clamp(p_strategy, static_cast<int32_t>(TARGET_STRATEGY_RANDOM), static_cast<int32_t>(TARGET_STRATEGY_SELF));
}
int32_t EnemyActionPattern::get_target_strategy() const { return target_strategy; }

void EnemyActionPattern::set_target_condition_id(const godot::String &p_id) { target_condition_id = p_id; }
godot::String EnemyActionPattern::get_target_condition_id() const { return target_condition_id; }

} // namespace hrpg
