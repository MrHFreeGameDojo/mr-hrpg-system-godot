#include "enemy_troop_database.h"

#include <algorithm>
#include <random>
#include <vector>

namespace hrpg {

// ============================================================================
// EnemyTroopRandomEntry
// ============================================================================

void EnemyTroopRandomEntry::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_enemy_id", "enemy_id"), &EnemyTroopRandomEntry::set_enemy_id);
	ClassDB::bind_method(D_METHOD("get_enemy_id"), &EnemyTroopRandomEntry::get_enemy_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "enemy_id"), "set_enemy_id", "get_enemy_id");

	ClassDB::bind_method(D_METHOD("set_weight", "weight"), &EnemyTroopRandomEntry::set_weight);
	ClassDB::bind_method(D_METHOD("get_weight"), &EnemyTroopRandomEntry::get_weight);
	ADD_PROPERTY(
			PropertyInfo(Variant::FLOAT, "weight", PROPERTY_HINT_RANGE, "0.0,999999.0,0.01"),
			"set_weight",
			"get_weight");
}

void EnemyTroopRandomEntry::set_enemy_id(const godot::String &p_id) { enemy_id = p_id; }
godot::String EnemyTroopRandomEntry::get_enemy_id() const { return enemy_id; }

void EnemyTroopRandomEntry::set_weight(double p_weight) {
	weight = std::max(0.0, p_weight);
}
double EnemyTroopRandomEntry::get_weight() const { return weight; }

// ============================================================================
// EnemyTroopChainCondition
// ============================================================================

void EnemyTroopChainCondition::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_condition_type", "type"), &EnemyTroopChainCondition::set_condition_type);
	ClassDB::bind_method(D_METHOD("get_condition_type"), &EnemyTroopChainCondition::get_condition_type);
	ADD_PROPERTY(
			PropertyInfo(Variant::INT, "condition_type", PROPERTY_HINT_ENUM,
					"Probability:0,ChainCountLE:1,ChainCountGE:2,ChainCountMod:3,FlagOn:4,FlagOff:5,TurnLE:6,TurnGE:7,TurnMod:8"),
			"set_condition_type",
			"get_condition_type");

	ClassDB::bind_method(D_METHOD("set_probability", "probability"), &EnemyTroopChainCondition::set_probability);
	ClassDB::bind_method(D_METHOD("get_probability"), &EnemyTroopChainCondition::get_probability);
	ADD_PROPERTY(
			PropertyInfo(Variant::FLOAT, "probability", PROPERTY_HINT_RANGE, "0.0,1.0,0.01"),
			"set_probability",
			"get_probability");

	ClassDB::bind_method(D_METHOD("set_value_a", "value"), &EnemyTroopChainCondition::set_value_a);
	ClassDB::bind_method(D_METHOD("get_value_a"), &EnemyTroopChainCondition::get_value_a);
	ADD_PROPERTY(
			PropertyInfo(Variant::INT, "value_a", PROPERTY_HINT_RANGE, "0,9999,1"),
			"set_value_a",
			"get_value_a");

	ClassDB::bind_method(D_METHOD("set_value_b", "value"), &EnemyTroopChainCondition::set_value_b);
	ClassDB::bind_method(D_METHOD("get_value_b"), &EnemyTroopChainCondition::get_value_b);
	ADD_PROPERTY(
			PropertyInfo(Variant::INT, "value_b", PROPERTY_HINT_RANGE, "0,9999,1"),
			"set_value_b",
			"get_value_b");

	ClassDB::bind_method(D_METHOD("set_flag_key", "key"), &EnemyTroopChainCondition::set_flag_key);
	ClassDB::bind_method(D_METHOD("get_flag_key"), &EnemyTroopChainCondition::get_flag_key);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "flag_key"), "set_flag_key", "get_flag_key");

	ClassDB::bind_method(D_METHOD("evaluate", "chain_count", "current_turn", "flags", "rand_01"), &EnemyTroopChainCondition::evaluate);

	BIND_CONSTANT(CHAIN_COND_PROBABILITY);
	BIND_CONSTANT(CHAIN_COND_CHAIN_COUNT_LE);
	BIND_CONSTANT(CHAIN_COND_CHAIN_COUNT_GE);
	BIND_CONSTANT(CHAIN_COND_CHAIN_COUNT_MOD);
	BIND_CONSTANT(CHAIN_COND_FLAG_ON);
	BIND_CONSTANT(CHAIN_COND_FLAG_OFF);
	BIND_CONSTANT(CHAIN_COND_TURN_LE);
	BIND_CONSTANT(CHAIN_COND_TURN_GE);
	BIND_CONSTANT(CHAIN_COND_TURN_MOD);
}

void EnemyTroopChainCondition::set_condition_type(int32_t p_type) {
	condition_type = std::clamp(p_type, static_cast<int32_t>(CHAIN_COND_PROBABILITY), static_cast<int32_t>(CHAIN_COND_TURN_MOD));
}
int32_t EnemyTroopChainCondition::get_condition_type() const { return condition_type; }
void EnemyTroopChainCondition::set_probability(double p_prob) { probability = std::clamp(p_prob, 0.0, 1.0); }
double EnemyTroopChainCondition::get_probability() const { return probability; }
void EnemyTroopChainCondition::set_value_a(int32_t p_v) { value_a = std::max(0, p_v); }
int32_t EnemyTroopChainCondition::get_value_a() const { return value_a; }
void EnemyTroopChainCondition::set_value_b(int32_t p_v) { value_b = std::max(0, p_v); }
int32_t EnemyTroopChainCondition::get_value_b() const { return value_b; }
void EnemyTroopChainCondition::set_flag_key(const godot::String &p_key) { flag_key = p_key.strip_edges(); }
godot::String EnemyTroopChainCondition::get_flag_key() const { return flag_key; }

static bool matches_linear_sequence(int32_t p_target, int32_t p_offset, int32_t p_step) {
	if (p_step <= 0) {
		return p_target == p_offset;
	}
	return (p_target >= p_offset) && (((p_target - p_offset) % p_step) == 0);
}

bool EnemyTroopChainCondition::evaluate(int32_t p_chain_count, int32_t p_current_turn, const godot::Dictionary &p_flags, double p_rand_01) const {
	switch (condition_type) {
		case CHAIN_COND_PROBABILITY:
			if (probability >= 1.0) {
				return true;
			}
			if (probability <= 0.0) {
				return false;
			}
			return p_rand_01 < probability;
		case CHAIN_COND_CHAIN_COUNT_LE:
			return p_chain_count <= value_a;
		case CHAIN_COND_CHAIN_COUNT_GE:
			return p_chain_count >= value_a;
		case CHAIN_COND_CHAIN_COUNT_MOD:
			return matches_linear_sequence(p_chain_count, value_a, value_b);
		case CHAIN_COND_FLAG_ON: {
			if (flag_key.is_empty()) {
				return false;
			}
			return static_cast<bool>(p_flags.get(flag_key, false));
		}
		case CHAIN_COND_FLAG_OFF: {
			if (flag_key.is_empty()) {
				return false;
			}
			return !static_cast<bool>(p_flags.get(flag_key, false));
		}
		case CHAIN_COND_TURN_LE:
			return p_current_turn <= value_a;
		case CHAIN_COND_TURN_GE:
			return p_current_turn >= value_a;
		case CHAIN_COND_TURN_MOD:
			return matches_linear_sequence(p_current_turn, value_a, value_b);
		default:
			return false;
	}
}

// ============================================================================
// EnemyTroopChainEntry
// ============================================================================

void EnemyTroopChainEntry::_bind_methods() {
	using namespace godot;

	const String cond_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":EnemyTroopChainCondition";
	ClassDB::bind_method(D_METHOD("set_conditions", "conditions"), &EnemyTroopChainEntry::set_conditions);
	ClassDB::bind_method(D_METHOD("get_conditions"), &EnemyTroopChainEntry::get_conditions);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "conditions", PROPERTY_HINT_ARRAY_TYPE, cond_hint), "set_conditions", "get_conditions");

	ClassDB::bind_method(D_METHOD("set_next_troop_id", "troop_id"), &EnemyTroopChainEntry::set_next_troop_id);
	ClassDB::bind_method(D_METHOD("get_next_troop_id"), &EnemyTroopChainEntry::get_next_troop_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "next_troop_id"), "set_next_troop_id", "get_next_troop_id");

	ClassDB::bind_method(D_METHOD("set_pre_common_event_id", "id"), &EnemyTroopChainEntry::set_pre_common_event_id);
	ClassDB::bind_method(D_METHOD("get_pre_common_event_id"), &EnemyTroopChainEntry::get_pre_common_event_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "pre_common_event_id"), "set_pre_common_event_id", "get_pre_common_event_id");

	ClassDB::bind_method(D_METHOD("set_post_common_event_id", "id"), &EnemyTroopChainEntry::set_post_common_event_id);
	ClassDB::bind_method(D_METHOD("get_post_common_event_id"), &EnemyTroopChainEntry::get_post_common_event_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "post_common_event_id"), "set_post_common_event_id", "get_post_common_event_id");

	ClassDB::bind_method(D_METHOD("evaluate_conditions", "chain_count", "current_turn", "flags"), &EnemyTroopChainEntry::evaluate_conditions);
}

void EnemyTroopChainEntry::set_conditions(const godot::TypedArray<EnemyTroopChainCondition> &p_conditions) { conditions = p_conditions; }
godot::TypedArray<EnemyTroopChainCondition> EnemyTroopChainEntry::get_conditions() const { return conditions; }
void EnemyTroopChainEntry::set_next_troop_id(const godot::String &p_id) { next_troop_id = p_id.strip_edges(); }
godot::String EnemyTroopChainEntry::get_next_troop_id() const { return next_troop_id; }
void EnemyTroopChainEntry::set_pre_common_event_id(const godot::String &p_id) { pre_common_event_id = p_id.strip_edges(); }
godot::String EnemyTroopChainEntry::get_pre_common_event_id() const { return pre_common_event_id; }
void EnemyTroopChainEntry::set_post_common_event_id(const godot::String &p_id) { post_common_event_id = p_id.strip_edges(); }
godot::String EnemyTroopChainEntry::get_post_common_event_id() const { return post_common_event_id; }

bool EnemyTroopChainEntry::evaluate_conditions(int32_t p_chain_count, int32_t p_current_turn, const godot::Dictionary &p_flags) const {
	if (next_troop_id.strip_edges().is_empty()) {
		return false;
	}
	std::random_device rd;
	std::mt19937 rng(rd());
	std::uniform_real_distribution<double> dist(0.0, 1.0);
	for (int64_t i = 0; i < conditions.size(); ++i) {
		const godot::Ref<EnemyTroopChainCondition> cond = conditions[i];
		if (!cond.is_valid()) {
			continue;
		}
		if (!cond->evaluate(p_chain_count, p_current_turn, p_flags, dist(rng))) {
			return false;
		}
	}
	return true;
}

// ============================================================================
// EnemyTroopData
// ============================================================================

void EnemyTroopData::_bind_methods() {
	using namespace godot;

	ClassDB::bind_static_method("EnemyTroopData", D_METHOD("get_random_group_token", "group_index"), &EnemyTroopData::get_random_group_token);
	ClassDB::bind_static_method("EnemyTroopData", D_METHOD("get_random_group_index_from_token", "token"), &EnemyTroopData::get_random_group_index_from_token);
	ClassDB::bind_static_method("EnemyTroopData", D_METHOD("get_random_group_display_name", "group_index"), &EnemyTroopData::get_random_group_display_name);

	ClassDB::bind_method(D_METHOD("set_troop_id", "id"), &EnemyTroopData::set_troop_id);
	ClassDB::bind_method(D_METHOD("get_troop_id"), &EnemyTroopData::get_troop_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "troop_id"), "set_troop_id", "get_troop_id");

	ClassDB::bind_method(D_METHOD("set_display_name", "name"), &EnemyTroopData::set_display_name);
	ClassDB::bind_method(D_METHOD("get_display_name"), &EnemyTroopData::get_display_name);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "display_name"), "set_display_name", "get_display_name");

	ClassDB::bind_method(D_METHOD("set_enemy_ids", "enemy_ids"), &EnemyTroopData::set_enemy_ids);
	ClassDB::bind_method(D_METHOD("get_enemy_ids"), &EnemyTroopData::get_enemy_ids);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "enemy_ids"), "set_enemy_ids", "get_enemy_ids");

	ClassDB::bind_method(D_METHOD("set_enemy_spawn_rates", "rates"), &EnemyTroopData::set_enemy_spawn_rates);
	ClassDB::bind_method(D_METHOD("get_enemy_spawn_rates"), &EnemyTroopData::get_enemy_spawn_rates);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_FLOAT64_ARRAY, "enemy_spawn_rates"), "set_enemy_spawn_rates", "get_enemy_spawn_rates");

	ClassDB::bind_method(D_METHOD("set_enemy_spawn_rate", "index", "rate"), &EnemyTroopData::set_enemy_spawn_rate);
	ClassDB::bind_method(D_METHOD("get_enemy_spawn_rate", "index"), &EnemyTroopData::get_enemy_spawn_rate);

	ClassDB::bind_method(D_METHOD("set_enemy_x_positions", "xs"), &EnemyTroopData::set_enemy_x_positions);
	ClassDB::bind_method(D_METHOD("get_enemy_x_positions"), &EnemyTroopData::get_enemy_x_positions);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_FLOAT64_ARRAY, "enemy_x_positions"), "set_enemy_x_positions", "get_enemy_x_positions");

	ClassDB::bind_method(D_METHOD("set_enemy_y_positions", "ys"), &EnemyTroopData::set_enemy_y_positions);
	ClassDB::bind_method(D_METHOD("get_enemy_y_positions"), &EnemyTroopData::get_enemy_y_positions);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_FLOAT64_ARRAY, "enemy_y_positions"), "set_enemy_y_positions", "get_enemy_y_positions");

	ClassDB::bind_method(D_METHOD("set_enemy_position", "index", "x", "y"), &EnemyTroopData::set_enemy_position);
	ClassDB::bind_method(D_METHOD("set_enemy_x", "index", "x"), &EnemyTroopData::set_enemy_x);
	ClassDB::bind_method(D_METHOD("set_enemy_y", "index", "y"), &EnemyTroopData::set_enemy_y);
	ClassDB::bind_method(D_METHOD("get_enemy_x", "index"), &EnemyTroopData::get_enemy_x);
	ClassDB::bind_method(D_METHOD("get_enemy_y", "index"), &EnemyTroopData::get_enemy_y);
	ClassDB::bind_method(D_METHOD("get_enemy_position", "index"), &EnemyTroopData::get_enemy_position);
	ClassDB::bind_method(D_METHOD("has_custom_enemy_position", "index"), &EnemyTroopData::has_custom_enemy_position);

	ClassDB::bind_method(D_METHOD("set_enemy_rows", "rows"), &EnemyTroopData::set_enemy_rows);
	ClassDB::bind_method(D_METHOD("get_enemy_rows"), &EnemyTroopData::get_enemy_rows);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_INT32_ARRAY, "enemy_rows"), "set_enemy_rows", "get_enemy_rows");

	ClassDB::bind_method(D_METHOD("set_enemy_cols", "cols"), &EnemyTroopData::set_enemy_cols);
	ClassDB::bind_method(D_METHOD("get_enemy_cols"), &EnemyTroopData::get_enemy_cols);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_INT32_ARRAY, "enemy_cols"), "set_enemy_cols", "get_enemy_cols");

	ClassDB::bind_method(D_METHOD("set_enemy_row", "index", "row"), &EnemyTroopData::set_enemy_row);
	ClassDB::bind_method(D_METHOD("get_enemy_row", "index"), &EnemyTroopData::get_enemy_row);
	ClassDB::bind_method(D_METHOD("set_enemy_col", "index", "col"), &EnemyTroopData::set_enemy_col);
	ClassDB::bind_method(D_METHOD("get_enemy_col", "index"), &EnemyTroopData::get_enemy_col);
	ClassDB::bind_method(D_METHOD("set_enemy_formation", "index", "row", "col"), &EnemyTroopData::set_enemy_formation);
	ClassDB::bind_method(D_METHOD("reset_enemy_formations_to_auto"), &EnemyTroopData::reset_enemy_formations_to_auto);

	ClassDB::bind_method(D_METHOD("set_row_tolerance_y", "value"), &EnemyTroopData::set_row_tolerance_y);
	ClassDB::bind_method(D_METHOD("get_row_tolerance_y"), &EnemyTroopData::get_row_tolerance_y);
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "row_tolerance_y", PROPERTY_HINT_RANGE, "0.0,500.0,1.0"), "set_row_tolerance_y", "get_row_tolerance_y");

	ClassDB::bind_method(D_METHOD("set_col_tolerance_x", "value"), &EnemyTroopData::set_col_tolerance_x);
	ClassDB::bind_method(D_METHOD("get_col_tolerance_x"), &EnemyTroopData::get_col_tolerance_x);
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "col_tolerance_x", PROPERTY_HINT_RANGE, "0.0,500.0,1.0"), "set_col_tolerance_x", "get_col_tolerance_x");

	ClassDB::bind_static_method("EnemyTroopData", D_METHOD("get_default_slot_position_static", "slot_index"), &EnemyTroopData::get_default_slot_position_static);
	ClassDB::bind_static_method("EnemyTroopData", D_METHOD("get_auto_arrange_cols", "enemy_count"), &EnemyTroopData::get_auto_arrange_cols);
	ClassDB::bind_static_method("EnemyTroopData", D_METHOD("get_auto_arrange_rows", "enemy_count"), &EnemyTroopData::get_auto_arrange_rows);
	ClassDB::bind_method(D_METHOD("compute_auto_arranged_positions", "enemy_count"), &EnemyTroopData::compute_auto_arranged_positions);
	ClassDB::bind_method(D_METHOD("apply_auto_arrange_with_stagger", "also_set_explicit_formation"), &EnemyTroopData::apply_auto_arrange_with_stagger, DEFVAL(true));
	ClassDB::bind_method(D_METHOD("compute_effective_formations", "include_empty_slots"), &EnemyTroopData::compute_effective_formations, DEFVAL(false));

	ClassDB::bind_method(D_METHOD("set_enemy_level_override_fixed", "levels"), &EnemyTroopData::set_enemy_level_override_fixed);
	ClassDB::bind_method(D_METHOD("get_enemy_level_override_fixed"), &EnemyTroopData::get_enemy_level_override_fixed);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_INT32_ARRAY, "enemy_level_override_fixed"), "set_enemy_level_override_fixed", "get_enemy_level_override_fixed");
	ClassDB::bind_method(D_METHOD("set_enemy_level_override_fixed_at", "index", "level"), &EnemyTroopData::set_enemy_level_override_fixed_at);
	ClassDB::bind_method(D_METHOD("get_enemy_level_override_fixed_at", "index"), &EnemyTroopData::get_enemy_level_override_fixed_at);

	ClassDB::bind_method(D_METHOD("set_enemy_level_override_var_keys", "keys"), &EnemyTroopData::set_enemy_level_override_var_keys);
	ClassDB::bind_method(D_METHOD("get_enemy_level_override_var_keys"), &EnemyTroopData::get_enemy_level_override_var_keys);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "enemy_level_override_var_keys"), "set_enemy_level_override_var_keys", "get_enemy_level_override_var_keys");
	ClassDB::bind_method(D_METHOD("set_enemy_level_override_var_key_at", "index", "key"), &EnemyTroopData::set_enemy_level_override_var_key_at);
	ClassDB::bind_method(D_METHOD("get_enemy_level_override_var_key_at", "index"), &EnemyTroopData::get_enemy_level_override_var_key_at);

	ClassDB::bind_method(D_METHOD("set_max_enemy_count", "count"), &EnemyTroopData::set_max_enemy_count);
	ClassDB::bind_method(D_METHOD("get_max_enemy_count"), &EnemyTroopData::get_max_enemy_count);
	ADD_PROPERTY(
			PropertyInfo(Variant::INT, "max_enemy_count", PROPERTY_HINT_RANGE, "1,10,1"),
			"set_max_enemy_count",
			"get_max_enemy_count");

	ClassDB::bind_method(D_METHOD("set_escape_success_rate", "rate"), &EnemyTroopData::set_escape_success_rate);
	ClassDB::bind_method(D_METHOD("get_escape_success_rate"), &EnemyTroopData::get_escape_success_rate);
	ADD_PROPERTY(
			PropertyInfo(Variant::FLOAT, "escape_success_rate", PROPERTY_HINT_RANGE, "0.0,1.0,0.0001"),
			"set_escape_success_rate",
			"get_escape_success_rate");

	ClassDB::bind_method(D_METHOD("set_escape_affected_by_enemy_level", "affected"), &EnemyTroopData::set_escape_affected_by_enemy_level);
	ClassDB::bind_method(D_METHOD("get_escape_affected_by_enemy_level"), &EnemyTroopData::get_escape_affected_by_enemy_level);
	ADD_PROPERTY(
			PropertyInfo(Variant::BOOL, "escape_affected_by_enemy_level"),
			"set_escape_affected_by_enemy_level",
			"get_escape_affected_by_enemy_level");

	ClassDB::bind_method(D_METHOD("calculate_escape_rate", "party_avg_level", "enemy_avg_level"), &EnemyTroopData::calculate_escape_rate);

	ClassDB::bind_method(D_METHOD("set_random_group_1", "entries"), &EnemyTroopData::set_random_group_1);
	ClassDB::bind_method(D_METHOD("get_random_group_1"), &EnemyTroopData::get_random_group_1);
	ADD_PROPERTY(
			PropertyInfo(Variant::ARRAY, "random_group_1", PROPERTY_HINT_ARRAY_TYPE, "EnemyTroopRandomEntry"),
			"set_random_group_1",
			"get_random_group_1");

	ClassDB::bind_method(D_METHOD("set_random_group_2", "entries"), &EnemyTroopData::set_random_group_2);
	ClassDB::bind_method(D_METHOD("get_random_group_2"), &EnemyTroopData::get_random_group_2);
	ADD_PROPERTY(
			PropertyInfo(Variant::ARRAY, "random_group_2", PROPERTY_HINT_ARRAY_TYPE, "EnemyTroopRandomEntry"),
			"set_random_group_2",
			"get_random_group_2");

	ClassDB::bind_method(D_METHOD("set_random_group_3", "entries"), &EnemyTroopData::set_random_group_3);
	ClassDB::bind_method(D_METHOD("get_random_group_3"), &EnemyTroopData::get_random_group_3);
	ADD_PROPERTY(
			PropertyInfo(Variant::ARRAY, "random_group_3", PROPERTY_HINT_ARRAY_TYPE, "EnemyTroopRandomEntry"),
			"set_random_group_3",
			"get_random_group_3");

	ADD_GROUP("Common Events", "");
	ClassDB::bind_method(D_METHOD("set_common_event_battle_start", "id"), &EnemyTroopData::set_common_event_battle_start);
	ClassDB::bind_method(D_METHOD("get_common_event_battle_start"), &EnemyTroopData::get_common_event_battle_start);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "common_event_battle_start"), "set_common_event_battle_start", "get_common_event_battle_start");

	ClassDB::bind_method(D_METHOD("set_common_event_battle_end", "id"), &EnemyTroopData::set_common_event_battle_end);
	ClassDB::bind_method(D_METHOD("get_common_event_battle_end"), &EnemyTroopData::get_common_event_battle_end);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "common_event_battle_end"), "set_common_event_battle_end", "get_common_event_battle_end");

	ClassDB::bind_method(D_METHOD("set_common_event_turn_start", "id"), &EnemyTroopData::set_common_event_turn_start);
	ClassDB::bind_method(D_METHOD("get_common_event_turn_start"), &EnemyTroopData::get_common_event_turn_start);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "common_event_turn_start"), "set_common_event_turn_start", "get_common_event_turn_start");

	ClassDB::bind_method(D_METHOD("set_common_event_turn_end", "id"), &EnemyTroopData::set_common_event_turn_end);
	ClassDB::bind_method(D_METHOD("get_common_event_turn_end"), &EnemyTroopData::get_common_event_turn_end);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "common_event_turn_end"), "set_common_event_turn_end", "get_common_event_turn_end");

	ClassDB::bind_method(D_METHOD("set_common_event_action_start", "id"), &EnemyTroopData::set_common_event_action_start);
	ClassDB::bind_method(D_METHOD("get_common_event_action_start"), &EnemyTroopData::get_common_event_action_start);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "common_event_action_start"), "set_common_event_action_start", "get_common_event_action_start");

	ClassDB::bind_method(D_METHOD("set_common_event_action_end", "id"), &EnemyTroopData::set_common_event_action_end);
	ClassDB::bind_method(D_METHOD("get_common_event_action_end"), &EnemyTroopData::get_common_event_action_end);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "common_event_action_end"), "set_common_event_action_end", "get_common_event_action_end");

	ClassDB::bind_method(D_METHOD("set_common_event_ko", "id"), &EnemyTroopData::set_common_event_ko);
	ClassDB::bind_method(D_METHOD("get_common_event_ko"), &EnemyTroopData::get_common_event_ko);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "common_event_ko"), "set_common_event_ko", "get_common_event_ko");

	ADD_GROUP("Victory & Turn Limit", "");
	ClassDB::bind_method(D_METHOD("set_victory_condition", "condition"), &EnemyTroopData::set_victory_condition);
	ClassDB::bind_method(D_METHOD("get_victory_condition"), &EnemyTroopData::get_victory_condition);
	ADD_PROPERTY(
			PropertyInfo(Variant::INT, "victory_condition", PROPERTY_HINT_ENUM, "AllEnemies:0,SpecificEnemies:1"),
			"set_victory_condition",
			"get_victory_condition");

	ClassDB::bind_method(D_METHOD("set_victory_target_slot_indices", "slots"), &EnemyTroopData::set_victory_target_slot_indices);
	ClassDB::bind_method(D_METHOD("get_victory_target_slot_indices"), &EnemyTroopData::get_victory_target_slot_indices);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_INT32_ARRAY, "victory_target_slot_indices"), "set_victory_target_slot_indices", "get_victory_target_slot_indices");

	ClassDB::bind_method(D_METHOD("set_turn_limit_result", "result"), &EnemyTroopData::set_turn_limit_result);
	ClassDB::bind_method(D_METHOD("get_turn_limit_result"), &EnemyTroopData::get_turn_limit_result);
	ADD_PROPERTY(
			PropertyInfo(Variant::INT, "turn_limit_result", PROPERTY_HINT_ENUM, "Victory:0,Defeat:1,Draw:2,Abort:3"),
			"set_turn_limit_result",
			"get_turn_limit_result");

	ClassDB::bind_method(D_METHOD("set_turn_limit_turns", "turns"), &EnemyTroopData::set_turn_limit_turns);
	ClassDB::bind_method(D_METHOD("get_turn_limit_turns"), &EnemyTroopData::get_turn_limit_turns);
	ADD_PROPERTY(
			PropertyInfo(Variant::INT, "turn_limit_turns", PROPERTY_HINT_RANGE, "0,9999,1"),
			"set_turn_limit_turns",
			"get_turn_limit_turns");

	ADD_GROUP("Chain Battles", "");
	const String chain_entry_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":EnemyTroopChainEntry";
	ClassDB::bind_method(D_METHOD("set_chain_entries", "entries"), &EnemyTroopData::set_chain_entries);
	ClassDB::bind_method(D_METHOD("get_chain_entries"), &EnemyTroopData::get_chain_entries);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "chain_entries", PROPERTY_HINT_ARRAY_TYPE, chain_entry_hint), "set_chain_entries", "get_chain_entries");

	ClassDB::bind_method(D_METHOD("set_common_event_chain_end", "id"), &EnemyTroopData::set_common_event_chain_end);
	ClassDB::bind_method(D_METHOD("get_common_event_chain_end"), &EnemyTroopData::get_common_event_chain_end);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "common_event_chain_end"), "set_common_event_chain_end", "get_common_event_chain_end");

	ClassDB::bind_method(D_METHOD("set_job_exp_level_cap", "cap"), &EnemyTroopData::set_job_exp_level_cap);
	ClassDB::bind_method(D_METHOD("get_job_exp_level_cap"), &EnemyTroopData::get_job_exp_level_cap);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "job_exp_level_cap", PROPERTY_HINT_RANGE, "0,999,1"), "set_job_exp_level_cap", "get_job_exp_level_cap");

	ClassDB::bind_method(D_METHOD("set_reward_job_exp", "exp"), &EnemyTroopData::set_reward_job_exp);
	ClassDB::bind_method(D_METHOD("get_reward_job_exp"), &EnemyTroopData::get_reward_job_exp);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "reward_job_exp", PROPERTY_HINT_RANGE, "0,999999,1"), "set_reward_job_exp", "get_reward_job_exp");

	BIND_CONSTANT(TROOP_VICTORY_ALL_ENEMIES);
	BIND_CONSTANT(TROOP_VICTORY_SPECIFIC_ENEMIES);
	BIND_CONSTANT(TROOP_TURN_RESULT_VICTORY);
	BIND_CONSTANT(TROOP_TURN_RESULT_DEFEAT);
	BIND_CONSTANT(TROOP_TURN_RESULT_DRAW);
	BIND_CONSTANT(TROOP_TURN_RESULT_ABORT);

	ClassDB::bind_method(D_METHOD("get_random_group_entries", "group_index"), &EnemyTroopData::get_random_group_entries);
	ClassDB::bind_method(D_METHOD("roll_random_group_enemy_id", "group_index"), &EnemyTroopData::roll_random_group_enemy_id);
	ClassDB::bind_method(D_METHOD("get_initial_spawn_enemy_ids"), &EnemyTroopData::get_initial_spawn_enemy_ids);
	ClassDB::bind_method(D_METHOD("roll_initial_spawn_enemy_ids"), &EnemyTroopData::roll_initial_spawn_enemy_ids);
	ClassDB::bind_method(D_METHOD("roll_initial_spawn_slots"), &EnemyTroopData::roll_initial_spawn_slots);

	BIND_CONSTANT(MAX_TROOP_ENEMIES);
}

godot::String EnemyTroopData::get_random_group_token(int32_t p_group_index) {
	switch (p_group_index) {
		case 1:
			return godot::String(RANDOM_GROUP_1_TOKEN);
		case 2:
			return godot::String(RANDOM_GROUP_2_TOKEN);
		case 3:
			return godot::String(RANDOM_GROUP_3_TOKEN);
		default:
			return godot::String();
	}
}

int32_t EnemyTroopData::get_random_group_index_from_token(const godot::String &p_token) {
	const godot::String trimmed = p_token.strip_edges();
	if (trimmed == RANDOM_GROUP_1_TOKEN) {
		return 1;
	}
	if (trimmed == RANDOM_GROUP_2_TOKEN) {
		return 2;
	}
	if (trimmed == RANDOM_GROUP_3_TOKEN) {
		return 3;
	}
	return 0;
}

godot::String EnemyTroopData::get_random_group_display_name(int32_t p_group_index) {
	switch (p_group_index) {
		case 1:
			return godot::String::utf8("ランダムグループ1");
		case 2:
			return godot::String::utf8("ランダムグループ2");
		case 3:
			return godot::String::utf8("ランダムグループ3");
		default:
			return godot::String();
	}
}

void EnemyTroopData::set_troop_id(const godot::String &p_id) { troop_id = p_id; }
godot::String EnemyTroopData::get_troop_id() const { return troop_id; }

void EnemyTroopData::set_display_name(const godot::String &p_name) { display_name = p_name; }
godot::String EnemyTroopData::get_display_name() const { return display_name; }

void EnemyTroopData::set_enemy_ids(const godot::PackedStringArray &p_ids) {
	godot::PackedStringArray clamped;
	const int64_t limit = std::min<int64_t>(p_ids.size(), MAX_TROOP_ENEMIES);
	for (int64_t i = 0; i < limit; ++i) {
		clamped.push_back(p_ids[i]);
	}
	enemy_ids = clamped;
}

godot::PackedStringArray EnemyTroopData::get_enemy_ids() const { return enemy_ids; }

void EnemyTroopData::set_enemy_spawn_rates(const godot::PackedFloat64Array &p_rates) {
	godot::PackedFloat64Array clamped;
	const int64_t limit = std::min<int64_t>(p_rates.size(), MAX_TROOP_ENEMIES);
	for (int64_t i = 0; i < limit; ++i) {
		clamped.push_back(std::clamp(p_rates[i], 0.0, 1.0));
	}
	enemy_spawn_rates = clamped;
}

godot::PackedFloat64Array EnemyTroopData::get_enemy_spawn_rates() const { return enemy_spawn_rates; }

void EnemyTroopData::set_enemy_spawn_rate(int32_t p_index, double p_rate) {
	if (p_index < 0 || p_index >= MAX_TROOP_ENEMIES) {
		return;
	}
	const int64_t target_size = std::max<int64_t>(enemy_spawn_rates.size(), static_cast<int64_t>(p_index) + 1);
	while (enemy_spawn_rates.size() < target_size) {
		enemy_spawn_rates.push_back(1.0);
	}
	enemy_spawn_rates.set(p_index, std::clamp(p_rate, 0.0, 1.0));
}

double EnemyTroopData::get_enemy_spawn_rate(int32_t p_index) const {
	if (p_index < 0 || p_index >= enemy_spawn_rates.size()) {
		return 1.0;
	}
	return std::clamp(enemy_spawn_rates[p_index], 0.0, 1.0);
}

void EnemyTroopData::set_enemy_x_positions(const godot::PackedFloat64Array &p_xs) {
	godot::PackedFloat64Array clamped;
	const int64_t limit = std::min<int64_t>(p_xs.size(), MAX_TROOP_ENEMIES);
	for (int64_t i = 0; i < limit; ++i) {
		clamped.push_back(std::clamp(p_xs[i], 0.0, 9999.0));
	}
	enemy_x_positions = clamped;
}

godot::PackedFloat64Array EnemyTroopData::get_enemy_x_positions() const { return enemy_x_positions; }

void EnemyTroopData::set_enemy_y_positions(const godot::PackedFloat64Array &p_ys) {
	godot::PackedFloat64Array clamped;
	const int64_t limit = std::min<int64_t>(p_ys.size(), MAX_TROOP_ENEMIES);
	for (int64_t i = 0; i < limit; ++i) {
		clamped.push_back(std::clamp(p_ys[i], 0.0, 9999.0));
	}
	enemy_y_positions = clamped;
}

godot::PackedFloat64Array EnemyTroopData::get_enemy_y_positions() const { return enemy_y_positions; }

void EnemyTroopData::set_enemy_position(int32_t p_index, double p_x, double p_y) {
	set_enemy_x(p_index, p_x);
	set_enemy_y(p_index, p_y);
}

void EnemyTroopData::set_enemy_x(int32_t p_index, double p_x) {
	if (p_index < 0 || p_index >= MAX_TROOP_ENEMIES) {
		return;
	}
	const int64_t target_size = std::max<int64_t>(enemy_x_positions.size(), static_cast<int64_t>(p_index) + 1);
	while (enemy_x_positions.size() < target_size) {
		enemy_x_positions.push_back(0.0);
	}
	enemy_x_positions.set(p_index, std::clamp(p_x, 0.0, 9999.0));
}

void EnemyTroopData::set_enemy_y(int32_t p_index, double p_y) {
	if (p_index < 0 || p_index >= MAX_TROOP_ENEMIES) {
		return;
	}
	const int64_t target_size = std::max<int64_t>(enemy_y_positions.size(), static_cast<int64_t>(p_index) + 1);
	while (enemy_y_positions.size() < target_size) {
		enemy_y_positions.push_back(0.0);
	}
	enemy_y_positions.set(p_index, std::clamp(p_y, 0.0, 9999.0));
}

double EnemyTroopData::get_enemy_x(int32_t p_index) const {
	if (p_index < 0 || p_index >= enemy_x_positions.size()) {
		return 0.0;
	}
	return enemy_x_positions[p_index];
}

double EnemyTroopData::get_enemy_y(int32_t p_index) const {
	if (p_index < 0 || p_index >= enemy_y_positions.size()) {
		return 0.0;
	}
	return enemy_y_positions[p_index];
}

godot::Vector2 EnemyTroopData::get_enemy_position(int32_t p_index) const {
	return godot::Vector2(static_cast<float>(get_enemy_x(p_index)), static_cast<float>(get_enemy_y(p_index)));
}

bool EnemyTroopData::has_custom_enemy_position(int32_t p_index) const {
	const double x = get_enemy_x(p_index);
	const double y = get_enemy_y(p_index);
	return (x != 0.0 || y != 0.0);
}

void EnemyTroopData::set_enemy_rows(const godot::PackedInt32Array &p_rows) {
	godot::PackedInt32Array clamped;
	const int64_t limit = std::min<int64_t>(p_rows.size(), MAX_TROOP_ENEMIES);
	for (int64_t i = 0; i < limit; ++i) {
		clamped.push_back(std::clamp(p_rows[i], -1, MAX_TROOP_ENEMIES - 1));
	}
	enemy_rows = clamped;
}

godot::PackedInt32Array EnemyTroopData::get_enemy_rows() const { return enemy_rows; }

void EnemyTroopData::set_enemy_cols(const godot::PackedInt32Array &p_cols) {
	godot::PackedInt32Array clamped;
	const int64_t limit = std::min<int64_t>(p_cols.size(), MAX_TROOP_ENEMIES);
	for (int64_t i = 0; i < limit; ++i) {
		clamped.push_back(std::clamp(p_cols[i], -1, MAX_TROOP_ENEMIES - 1));
	}
	enemy_cols = clamped;
}

godot::PackedInt32Array EnemyTroopData::get_enemy_cols() const { return enemy_cols; }

void EnemyTroopData::set_enemy_row(int32_t p_index, int32_t p_row) {
	if (p_index < 0 || p_index >= MAX_TROOP_ENEMIES) {
		return;
	}
	const int64_t target_size = std::max<int64_t>(enemy_rows.size(), static_cast<int64_t>(p_index) + 1);
	while (enemy_rows.size() < target_size) {
		enemy_rows.push_back(-1);
	}
	enemy_rows.set(p_index, std::clamp(p_row, -1, MAX_TROOP_ENEMIES - 1));
}

int32_t EnemyTroopData::get_enemy_row(int32_t p_index) const {
	if (p_index < 0 || p_index >= enemy_rows.size()) {
		return -1;
	}
	return std::clamp(enemy_rows[p_index], -1, MAX_TROOP_ENEMIES - 1);
}

void EnemyTroopData::set_enemy_col(int32_t p_index, int32_t p_col) {
	if (p_index < 0 || p_index >= MAX_TROOP_ENEMIES) {
		return;
	}
	const int64_t target_size = std::max<int64_t>(enemy_cols.size(), static_cast<int64_t>(p_index) + 1);
	while (enemy_cols.size() < target_size) {
		enemy_cols.push_back(-1);
	}
	enemy_cols.set(p_index, std::clamp(p_col, -1, MAX_TROOP_ENEMIES - 1));
}

int32_t EnemyTroopData::get_enemy_col(int32_t p_index) const {
	if (p_index < 0 || p_index >= enemy_cols.size()) {
		return -1;
	}
	return std::clamp(enemy_cols[p_index], -1, MAX_TROOP_ENEMIES - 1);
}

void EnemyTroopData::set_enemy_formation(int32_t p_index, int32_t p_row, int32_t p_col) {
	set_enemy_row(p_index, p_row);
	set_enemy_col(p_index, p_col);
}

void EnemyTroopData::reset_enemy_formations_to_auto() {
	enemy_rows.clear();
	enemy_cols.clear();
}

void EnemyTroopData::set_row_tolerance_y(double p_v) {
	row_tolerance_y = std::clamp(p_v, 0.0, 500.0);
}

double EnemyTroopData::get_row_tolerance_y() const { return row_tolerance_y; }

void EnemyTroopData::set_col_tolerance_x(double p_v) {
	col_tolerance_x = std::clamp(p_v, 0.0, 500.0);
}

double EnemyTroopData::get_col_tolerance_x() const { return col_tolerance_x; }

godot::Vector2 EnemyTroopData::get_default_slot_position_static(int32_t p_slot_index) {
	const int32_t sidx = std::clamp(p_slot_index, 0, MAX_TROOP_ENEMIES - 1);
	const int32_t row = sidx / 5;
	const int32_t col = sidx % 5;
	const double x = std::round(1256.0 * (static_cast<double>(col + 1) / 6.0));
	const double y = (row == 0) ? 264.0 : 136.0;
	return godot::Vector2(static_cast<float>(x), static_cast<float>(y));
}

int32_t EnemyTroopData::get_auto_arrange_cols(int32_t p_enemy_count) {
	const int32_t count = std::clamp(p_enemy_count, 1, MAX_TROOP_ENEMIES);
	if (count <= 2) {
		return count;
	}
	// 3〜4体:2列, 5〜6体:3列, 7〜8体:4列, 9〜10体:5列
	return std::clamp((count + 1) / 2, 1, 5);
}

int32_t EnemyTroopData::get_auto_arrange_rows(int32_t p_enemy_count) {
	const int32_t count = std::clamp(p_enemy_count, 1, MAX_TROOP_ENEMIES);
	return (count <= 2) ? 1 : 2;
}

godot::Array EnemyTroopData::compute_auto_arranged_positions(int32_t p_enemy_count) const {
	godot::Array result;
	const int32_t count = std::clamp(p_enemy_count, 0, MAX_TROOP_ENEMIES);
	if (count <= 0) {
		return result;
	}
	constexpr double field_w = 1256.0;
	const int32_t num_cols = get_auto_arrange_cols(count);
	const int32_t num_rows = get_auto_arrange_rows(count);
	const double spacing_x = field_w / static_cast<double>(num_cols + 1);
	// 千鳥配置: 後列を横に少しずらす。ただし列判定許容幅 (col_tolerance_x) 内に確実に収める。
	const double max_tol_stagger = (col_tolerance_x > 1.0) ? (col_tolerance_x * 0.45) : 0.0;
	const double stagger_x = (num_rows >= 2) ? std::min(max_tol_stagger, spacing_x * 0.25) : 0.0;

	for (int32_t i = 0; i < count; ++i) {
		const int32_t row = i / num_cols;
		const int32_t col = i % num_cols;
		const double base_x = spacing_x * static_cast<double>(col + 1);
		double x = base_x;
		double y = 220.0;
		if (num_rows >= 2) {
			if (row == 0) {
				// 前列（下段）: やや左
				x = base_x - stagger_x * 0.5;
				y = 264.0;
			} else {
				// 後列（上段）: やや右（千鳥配置で前列に隠れにくくする）
				x = base_x + stagger_x * 0.5;
				y = 136.0;
			}
		}
		x = std::round(std::clamp(x, 60.0, field_w - 60.0));
		y = std::round(y);
		result.push_back(godot::Vector2(static_cast<float>(x), static_cast<float>(y)));
	}
	return result;
}

void EnemyTroopData::apply_auto_arrange_with_stagger(bool p_also_set_explicit_formation) {
	// 有効な敵スロット（空でないスロット）を抽出
	std::vector<int32_t> active_slots;
	for (int32_t i = 0; i < MAX_TROOP_ENEMIES; ++i) {
		if (i < enemy_ids.size() && !enemy_ids[i].strip_edges().is_empty()) {
			active_slots.push_back(i);
		}
	}
	if (active_slots.empty()) {
		return;
	}
	const int32_t count = static_cast<int32_t>(active_slots.size());
	const int32_t num_cols = get_auto_arrange_cols(count);
	const godot::Array positions = compute_auto_arranged_positions(count);
	for (int32_t k = 0; k < count; ++k) {
		const int32_t sidx = active_slots[k];
		const godot::Vector2 pos = positions[k];
		set_enemy_position(sidx, pos.x, pos.y);
		if (p_also_set_explicit_formation) {
			const int32_t r = k / num_cols;
			const int32_t c = k % num_cols;
			set_enemy_formation(sidx, r, c);
		}
	}
}

godot::Dictionary EnemyTroopData::compute_effective_formations(bool p_include_empty_slots) const {
	struct SlotPos {
		int32_t slot_index = 0;
		double x = 0.0;
		double y = 0.0;
		bool active = false;
	};
	std::vector<SlotPos> targets;
	std::vector<SlotPos> all_slots;
	all_slots.reserve(MAX_TROOP_ENEMIES);
	for (int32_t i = 0; i < MAX_TROOP_ENEMIES; ++i) {
		const bool has_enemy = (i < enemy_ids.size() && !enemy_ids[i].strip_edges().is_empty());
		const godot::Vector2 p = has_custom_enemy_position(i)
				? get_enemy_position(i)
				: get_default_slot_position_static(i);
		SlotPos sp{ i, static_cast<double>(p.x), static_cast<double>(p.y), has_enemy };
		all_slots.push_back(sp);
		if (p_include_empty_slots || has_enemy) {
			targets.push_back(sp);
		}
	}

	// 自動判定（有効スロットが空の場合は全スロットを対象にフォールバック）
	if (targets.empty()) {
		targets = all_slots;
	}

	std::vector<int32_t> auto_rows(MAX_TROOP_ENEMIES, 0);
	std::vector<int32_t> auto_cols(MAX_TROOP_ENEMIES, 0);

	// 横列（row）判定: Y座標の降順（下＝手前＝前列 row 0、上＝奥＝後列 row 1...）
	{
		std::vector<SlotPos> by_y = targets;
		std::sort(by_y.begin(), by_y.end(), [](const SlotPos &a, const SlotPos &b) {
			if (std::abs(a.y - b.y) > 1e-6) {
				return a.y > b.y;
			}
			return a.slot_index < b.slot_index;
		});
		int32_t cur_row = 0;
		double anchor_y = by_y.front().y;
		for (const auto &sp : by_y) {
			if (std::abs(sp.y - anchor_y) > row_tolerance_y + 1e-6) {
				++cur_row;
				anchor_y = sp.y;
			}
			auto_rows[sp.slot_index] = cur_row;
		}
		// 空スロットを除外した場合、空スロットは最も近い既存行に割り当てる
		if (!p_include_empty_slots) {
			for (const auto &sp : all_slots) {
				if (!sp.active) {
					int32_t best_row = (sp.slot_index >= 5) ? 1 : 0;
					double best_dist = 1e18;
					for (const auto &t : by_y) {
						const double d = std::abs(sp.y - t.y);
						if (d < best_dist) {
							best_dist = d;
							best_row = auto_rows[t.slot_index];
						}
					}
					auto_rows[sp.slot_index] = best_row;
				}
			}
		}
	}

	// 縦列（col）判定: X座標の昇順（左＝col 0、右＝col 1...）
	{
		std::vector<SlotPos> by_x = targets;
		std::sort(by_x.begin(), by_x.end(), [](const SlotPos &a, const SlotPos &b) {
			if (std::abs(a.x - b.x) > 1e-6) {
				return a.x < b.x;
			}
			return a.slot_index < b.slot_index;
		});
		int32_t cur_col = 0;
		double anchor_x = by_x.front().x;
		for (const auto &sp : by_x) {
			if (std::abs(sp.x - anchor_x) > col_tolerance_x + 1e-6) {
				++cur_col;
				anchor_x = sp.x;
			}
			auto_cols[sp.slot_index] = cur_col;
		}
		if (!p_include_empty_slots) {
			for (const auto &sp : all_slots) {
				if (!sp.active) {
					int32_t best_col = sp.slot_index % 5;
					double best_dist = 1e18;
					for (const auto &t : by_x) {
						const double d = std::abs(sp.x - t.x);
						if (d < best_dist) {
							best_dist = d;
							best_col = auto_cols[t.slot_index];
						}
					}
					auto_cols[sp.slot_index] = best_col;
				}
			}
		}
	}

	// 明示設定が有効（>= 0）なら座標からの自動判定よりも優先する
	godot::PackedInt32Array out_rows;
	godot::PackedInt32Array out_cols;
	godot::Array out_row_auto;
	godot::Array out_col_auto;
	out_rows.resize(MAX_TROOP_ENEMIES);
	out_cols.resize(MAX_TROOP_ENEMIES);
	for (int32_t i = 0; i < MAX_TROOP_ENEMIES; ++i) {
		const int32_t exp_r = get_enemy_row(i);
		const int32_t exp_c = get_enemy_col(i);
		if (exp_r >= 0) {
			out_rows.set(i, exp_r);
			out_row_auto.push_back(false);
		} else {
			out_rows.set(i, auto_rows[i]);
			out_row_auto.push_back(true);
		}
		if (exp_c >= 0) {
			out_cols.set(i, exp_c);
			out_col_auto.push_back(false);
		} else {
			out_cols.set(i, auto_cols[i]);
			out_col_auto.push_back(true);
		}
	}

	godot::Dictionary dict;
	dict["rows"] = out_rows;
	dict["cols"] = out_cols;
	dict["row_auto"] = out_row_auto;
	dict["col_auto"] = out_col_auto;
	return dict;
}

void EnemyTroopData::set_enemy_level_override_fixed(const godot::PackedInt32Array &p_levels) {
	godot::PackedInt32Array clamped;
	const int64_t limit = std::min<int64_t>(p_levels.size(), MAX_TROOP_ENEMIES);
	for (int64_t i = 0; i < limit; ++i) {
		clamped.push_back(std::clamp(p_levels[i], 0, 999));
	}
	enemy_level_override_fixed = clamped;
}

godot::PackedInt32Array EnemyTroopData::get_enemy_level_override_fixed() const {
	return enemy_level_override_fixed;
}

void EnemyTroopData::set_enemy_level_override_fixed_at(int32_t p_index, int32_t p_level) {
	if (p_index < 0 || p_index >= MAX_TROOP_ENEMIES) {
		return;
	}
	const int64_t target_size = std::max<int64_t>(enemy_level_override_fixed.size(), static_cast<int64_t>(p_index) + 1);
	while (enemy_level_override_fixed.size() < target_size) {
		enemy_level_override_fixed.push_back(0);
	}
	enemy_level_override_fixed.set(p_index, std::clamp(p_level, 0, 999));
}

int32_t EnemyTroopData::get_enemy_level_override_fixed_at(int32_t p_index) const {
	if (p_index < 0 || p_index >= enemy_level_override_fixed.size()) {
		return 0;
	}
	return std::clamp(enemy_level_override_fixed[p_index], 0, 999);
}

void EnemyTroopData::set_enemy_level_override_var_keys(const godot::PackedStringArray &p_keys) {
	godot::PackedStringArray clamped;
	const int64_t limit = std::min<int64_t>(p_keys.size(), MAX_TROOP_ENEMIES);
	for (int64_t i = 0; i < limit; ++i) {
		clamped.push_back(p_keys[i].strip_edges());
	}
	enemy_level_override_var_keys = clamped;
}

godot::PackedStringArray EnemyTroopData::get_enemy_level_override_var_keys() const {
	return enemy_level_override_var_keys;
}

void EnemyTroopData::set_enemy_level_override_var_key_at(int32_t p_index, const godot::String &p_key) {
	if (p_index < 0 || p_index >= MAX_TROOP_ENEMIES) {
		return;
	}
	const int64_t target_size = std::max<int64_t>(enemy_level_override_var_keys.size(), static_cast<int64_t>(p_index) + 1);
	while (enemy_level_override_var_keys.size() < target_size) {
		enemy_level_override_var_keys.push_back(godot::String());
	}
	enemy_level_override_var_keys.set(p_index, p_key.strip_edges());
}

godot::String EnemyTroopData::get_enemy_level_override_var_key_at(int32_t p_index) const {
	if (p_index < 0 || p_index >= enemy_level_override_var_keys.size()) {
		return godot::String();
	}
	return enemy_level_override_var_keys[p_index].strip_edges();
}

void EnemyTroopData::set_max_enemy_count(int32_t p_count) {
	max_enemy_count = std::clamp(p_count, 1, MAX_TROOP_ENEMIES);
}

int32_t EnemyTroopData::get_max_enemy_count() const { return max_enemy_count; }

void EnemyTroopData::set_escape_success_rate(double p_rate) {
	escape_success_rate = std::clamp(p_rate, 0.0, 1.0);
}

double EnemyTroopData::get_escape_success_rate() const { return escape_success_rate; }

void EnemyTroopData::set_escape_affected_by_enemy_level(bool p_affected) {
	escape_affected_by_enemy_level = p_affected;
}

bool EnemyTroopData::get_escape_affected_by_enemy_level() const { return escape_affected_by_enemy_level; }

double EnemyTroopData::calculate_escape_rate(double p_party_avg_level, double p_enemy_avg_level) const {
	const double base_rate = std::clamp(escape_success_rate, 0.0, 1.0);
	if (!escape_affected_by_enemy_level) {
		return base_rate;
	}
	if (p_enemy_avg_level <= 0.0) {
		return base_rate;
	}
	const double safe_party_avg = std::max(0.0, p_party_avg_level);
	return std::clamp(base_rate * (safe_party_avg / p_enemy_avg_level), 0.0, 1.0);
}

void EnemyTroopData::set_random_group_1(const godot::TypedArray<EnemyTroopRandomEntry> &p_entries) {
	random_group_1 = p_entries;
}
godot::TypedArray<EnemyTroopRandomEntry> EnemyTroopData::get_random_group_1() const { return random_group_1; }

void EnemyTroopData::set_random_group_2(const godot::TypedArray<EnemyTroopRandomEntry> &p_entries) {
	random_group_2 = p_entries;
}
godot::TypedArray<EnemyTroopRandomEntry> EnemyTroopData::get_random_group_2() const { return random_group_2; }

void EnemyTroopData::set_random_group_3(const godot::TypedArray<EnemyTroopRandomEntry> &p_entries) {
	random_group_3 = p_entries;
}
godot::TypedArray<EnemyTroopRandomEntry> EnemyTroopData::get_random_group_3() const { return random_group_3; }

void EnemyTroopData::set_common_event_battle_start(const godot::String &p_id) { common_event_battle_start = p_id.strip_edges(); }
godot::String EnemyTroopData::get_common_event_battle_start() const { return common_event_battle_start; }
void EnemyTroopData::set_common_event_battle_end(const godot::String &p_id) { common_event_battle_end = p_id.strip_edges(); }
godot::String EnemyTroopData::get_common_event_battle_end() const { return common_event_battle_end; }
void EnemyTroopData::set_common_event_turn_start(const godot::String &p_id) { common_event_turn_start = p_id.strip_edges(); }
godot::String EnemyTroopData::get_common_event_turn_start() const { return common_event_turn_start; }
void EnemyTroopData::set_common_event_turn_end(const godot::String &p_id) { common_event_turn_end = p_id.strip_edges(); }
godot::String EnemyTroopData::get_common_event_turn_end() const { return common_event_turn_end; }
void EnemyTroopData::set_common_event_action_start(const godot::String &p_id) { common_event_action_start = p_id.strip_edges(); }
godot::String EnemyTroopData::get_common_event_action_start() const { return common_event_action_start; }
void EnemyTroopData::set_common_event_action_end(const godot::String &p_id) { common_event_action_end = p_id.strip_edges(); }
godot::String EnemyTroopData::get_common_event_action_end() const { return common_event_action_end; }
void EnemyTroopData::set_common_event_ko(const godot::String &p_id) { common_event_ko = p_id.strip_edges(); }
godot::String EnemyTroopData::get_common_event_ko() const { return common_event_ko; }

void EnemyTroopData::set_victory_condition(int32_t p_cond) {
	victory_condition = std::clamp(p_cond, static_cast<int32_t>(TROOP_VICTORY_ALL_ENEMIES), static_cast<int32_t>(TROOP_VICTORY_SPECIFIC_ENEMIES));
}
int32_t EnemyTroopData::get_victory_condition() const { return victory_condition; }

void EnemyTroopData::set_victory_target_slot_indices(const godot::PackedInt32Array &p_slots) {
	godot::PackedInt32Array clean;
	for (int64_t i = 0; i < p_slots.size(); ++i) {
		const int32_t idx = p_slots[i];
		if (idx >= 0 && idx < MAX_TROOP_ENEMIES && !clean.has(idx)) {
			clean.push_back(idx);
		}
	}
	victory_target_slot_indices = clean;
}
godot::PackedInt32Array EnemyTroopData::get_victory_target_slot_indices() const { return victory_target_slot_indices; }

void EnemyTroopData::set_turn_limit_result(int32_t p_result) {
	turn_limit_result = std::clamp(p_result, static_cast<int32_t>(TROOP_TURN_RESULT_VICTORY), static_cast<int32_t>(TROOP_TURN_RESULT_ABORT));
}
int32_t EnemyTroopData::get_turn_limit_result() const { return turn_limit_result; }

void EnemyTroopData::set_turn_limit_turns(int32_t p_turns) {
	turn_limit_turns = std::clamp(p_turns, 0, 9999);
}
int32_t EnemyTroopData::get_turn_limit_turns() const { return turn_limit_turns; }

void EnemyTroopData::set_chain_entries(const godot::TypedArray<EnemyTroopChainEntry> &p_entries) { chain_entries = p_entries; }
godot::TypedArray<EnemyTroopChainEntry> EnemyTroopData::get_chain_entries() const { return chain_entries; }
void EnemyTroopData::set_common_event_chain_end(const godot::String &p_id) { common_event_chain_end = p_id.strip_edges(); }
godot::String EnemyTroopData::get_common_event_chain_end() const { return common_event_chain_end; }
void EnemyTroopData::set_job_exp_level_cap(int32_t p_cap) { job_exp_level_cap = std::clamp(p_cap, 0, 999); }
int32_t EnemyTroopData::get_job_exp_level_cap() const { return job_exp_level_cap; }
void EnemyTroopData::set_reward_job_exp(int32_t p_exp) { reward_job_exp = std::max(0, p_exp); }
int32_t EnemyTroopData::get_reward_job_exp() const { return reward_job_exp; }

godot::TypedArray<EnemyTroopRandomEntry> EnemyTroopData::get_random_group_entries(int32_t p_group_index) const {
	switch (p_group_index) {
		case 1:
			return random_group_1;
		case 2:
			return random_group_2;
		case 3:
			return random_group_3;
		default:
			return godot::TypedArray<EnemyTroopRandomEntry>();
	}
}

godot::String EnemyTroopData::roll_random_group_enemy_id(int32_t p_group_index) const {
	const godot::TypedArray<EnemyTroopRandomEntry> entries = get_random_group_entries(p_group_index);
	struct WeightedCandidate {
		godot::String enemy_id;
		double weight;
	};
	std::vector<WeightedCandidate> candidates;
	double total_weight = 0.0;
	for (int64_t i = 0; i < entries.size(); ++i) {
		const godot::Ref<EnemyTroopRandomEntry> entry = entries[i];
		if (!entry.is_valid()) {
			continue;
		}
		const godot::String eid = entry->get_enemy_id().strip_edges();
		const double w = entry->get_weight();
		if (!eid.is_empty() && w > 0.0) {
			candidates.push_back({ eid, w });
			total_weight += w;
		}
	}
	if (candidates.empty() || total_weight <= 0.0) {
		return godot::String();
	}

	std::random_device rd;
	std::mt19937 rng(rd());
	std::uniform_real_distribution<double> dist(0.0, total_weight);
	double pick = dist(rng);
	for (const auto &c : candidates) {
		pick -= c.weight;
		if (pick <= 0.0) {
			return c.enemy_id;
		}
	}
	return candidates.back().enemy_id;
}

godot::PackedStringArray EnemyTroopData::get_initial_spawn_enemy_ids() const {
	godot::PackedStringArray out;
	const int64_t cap = std::min<int64_t>(std::clamp(max_enemy_count, 1, MAX_TROOP_ENEMIES), MAX_TROOP_ENEMIES);
	for (int64_t i = 0; i < enemy_ids.size() && out.size() < cap; ++i) {
		godot::String eid = enemy_ids[i].strip_edges();
		const int32_t grp_idx = get_random_group_index_from_token(eid);
		if (grp_idx >= 1 && grp_idx <= 3) {
			const godot::TypedArray<EnemyTroopRandomEntry> grp_entries = get_random_group_entries(grp_idx);
			godot::String resolved;
			for (int64_t gi = 0; gi < grp_entries.size(); ++gi) {
				const godot::Ref<EnemyTroopRandomEntry> entry = grp_entries[gi];
				if (entry.is_valid() && !entry->get_enemy_id().strip_edges().is_empty() && entry->get_weight() > 0.0) {
					resolved = entry->get_enemy_id().strip_edges();
					break;
				}
			}
			eid = resolved;
		}
		if (!eid.is_empty()) {
			out.push_back(eid);
		}
	}
	return out;
}

godot::PackedStringArray EnemyTroopData::roll_initial_spawn_enemy_ids() const {
	godot::PackedStringArray out;
	const godot::TypedArray<godot::Dictionary> slots = roll_initial_spawn_slots();
	for (int64_t i = 0; i < slots.size(); ++i) {
		const godot::Dictionary entry = slots[i];
		const godot::String eid = godot::String(entry.get("enemy_id", ""));
		if (!eid.is_empty()) {
			out.push_back(eid);
		}
	}
	return out;
}

godot::TypedArray<godot::Dictionary> EnemyTroopData::roll_initial_spawn_slots() const {
	godot::TypedArray<godot::Dictionary> out;
	const int64_t cap = std::min<int64_t>(std::clamp(max_enemy_count, 1, MAX_TROOP_ENEMIES), MAX_TROOP_ENEMIES);
	std::random_device rd;
	std::mt19937 rng(rd());
	std::uniform_real_distribution<double> dist(0.0, 1.0);

	struct Candidate {
		int32_t slot_index;
		godot::String id;
		double rate;
	};
	std::vector<Candidate> valid_candidates;
	double positive_weight_sum = 0.0;

	for (int64_t i = 0; i < enemy_ids.size() && out.size() < cap; ++i) {
		godot::String eid = enemy_ids[i].strip_edges();
		const int32_t grp_idx = get_random_group_index_from_token(eid);
		if (grp_idx >= 1 && grp_idx <= 3) {
			eid = roll_random_group_enemy_id(grp_idx);
		}
		if (eid.is_empty()) {
			continue;
		}
		const double rate = get_enemy_spawn_rate(static_cast<int32_t>(i));
		valid_candidates.push_back({ static_cast<int32_t>(i), eid, rate });
		if (rate > 0.0) {
			positive_weight_sum += rate;
		}
		if (rate >= 1.0 || (rate > 0.0 && dist(rng) < rate)) {
			godot::Dictionary d;
			d["slot_index"] = static_cast<int32_t>(i);
			d["enemy_id"] = eid;
			d["override_level_fixed"] = get_enemy_level_override_fixed_at(static_cast<int32_t>(i));
			d["override_level_var_key"] = get_enemy_level_override_var_key_at(static_cast<int32_t>(i));
			out.push_back(d);
		}
	}

	// 全員が抽選漏れした場合も、戦闘開始不能を防ぐため1体は保証出現させる
	if (out.is_empty() && !valid_candidates.empty() && cap > 0) {
		auto push_slot_entry = [&](const Candidate &c) {
			godot::Dictionary d;
			d["slot_index"] = c.slot_index;
			d["enemy_id"] = c.id;
			d["override_level_fixed"] = get_enemy_level_override_fixed_at(c.slot_index);
			d["override_level_var_key"] = get_enemy_level_override_var_key_at(c.slot_index);
			out.push_back(d);
		};
		if (positive_weight_sum > 0.0) {
			std::uniform_real_distribution<double> wdist(0.0, positive_weight_sum);
			double pick = wdist(rng);
			for (const auto &c : valid_candidates) {
				if (c.rate <= 0.0) {
					continue;
				}
				pick -= c.rate;
				if (pick <= 0.0) {
					push_slot_entry(c);
					break;
				}
			}
			if (out.is_empty()) {
				for (const auto &c : valid_candidates) {
					if (c.rate > 0.0) {
						push_slot_entry(c);
						break;
					}
				}
			}
		} else {
			push_slot_entry(valid_candidates[0]);
		}
	}
	return out;
}

// ============================================================================
// EnemyTroopDatabase
// ============================================================================

void EnemyTroopDatabase::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_troops", "troops"), &EnemyTroopDatabase::set_troops);
	ClassDB::bind_method(D_METHOD("get_troops"), &EnemyTroopDatabase::get_troops);
	ADD_PROPERTY(
			PropertyInfo(Variant::ARRAY, "troops", PROPERTY_HINT_ARRAY_TYPE, "EnemyTroopData"),
			"set_troops",
			"get_troops");

	ClassDB::bind_method(D_METHOD("get_troop_by_id", "troop_id"), &EnemyTroopDatabase::get_troop_by_id);
	ClassDB::bind_method(D_METHOD("get_troop_display_name", "troop_id"), &EnemyTroopDatabase::get_troop_display_name);
}

void EnemyTroopDatabase::set_troops(const godot::TypedArray<EnemyTroopData> &p_troops) { troops = p_troops; }
godot::TypedArray<EnemyTroopData> EnemyTroopDatabase::get_troops() const { return troops; }

godot::Ref<EnemyTroopData> EnemyTroopDatabase::get_troop_by_id(const godot::String &p_troop_id) const {
	for (int64_t i = 0; i < troops.size(); ++i) {
		const godot::Ref<EnemyTroopData> troop = troops[i];
		if (troop.is_valid() && troop->get_troop_id() == p_troop_id) {
			return troop;
		}
	}
	return godot::Ref<EnemyTroopData>();
}

godot::String EnemyTroopDatabase::get_troop_display_name(const godot::String &p_troop_id) const {
	const godot::Ref<EnemyTroopData> troop = get_troop_by_id(p_troop_id);
	if (troop.is_valid() && !troop->get_display_name().is_empty()) {
		return troop->get_display_name();
	}
	return p_troop_id;
}

} // namespace hrpg
