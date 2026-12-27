#include "battle_action.h"

#include <algorithm>

namespace hrpg {

void BattleAction::_bind_methods() {
	using namespace godot;

#define BIND_PROP(var_type, name)                                                         \
	ClassDB::bind_method(D_METHOD("set_" #name, "value"), &BattleAction::set_##name);     \
	ClassDB::bind_method(D_METHOD("get_" #name), &BattleAction::get_##name);              \
	ADD_PROPERTY(PropertyInfo(var_type, #name), "set_" #name, "get_" #name)

	BIND_PROP(Variant::STRING, skill_id);
	BIND_PROP(Variant::INT, action_type);
	BIND_PROP(Variant::INT, damage_type);
	BIND_PROP(Variant::INT, target_scope);
	BIND_PROP(Variant::INT, actor_id);
	BIND_PROP(Variant::PACKED_INT32_ARRAY, target_ids);
	ClassDB::bind_method(D_METHOD("add_target_id", "target_id"), &BattleAction::add_target_id);
	ClassDB::bind_method(D_METHOD("clear_target_ids"), &BattleAction::clear_target_ids);
	BIND_PROP(Variant::STRING, action_name);
	BIND_PROP(Variant::STRING, use_message);

	const String stat_ref_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":StatReferenceEntry";
	ClassDB::bind_method(D_METHOD("set_attack_stat_refs", "entries"), &BattleAction::set_attack_stat_refs);
	ClassDB::bind_method(D_METHOD("get_attack_stat_refs"), &BattleAction::get_attack_stat_refs);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "attack_stat_refs", PROPERTY_HINT_ARRAY_TYPE, stat_ref_hint), "set_attack_stat_refs", "get_attack_stat_refs");

	ClassDB::bind_method(D_METHOD("set_defense_stat_refs", "entries"), &BattleAction::set_defense_stat_refs);
	ClassDB::bind_method(D_METHOD("get_defense_stat_refs"), &BattleAction::get_defense_stat_refs);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "defense_stat_refs", PROPERTY_HINT_ARRAY_TYPE, stat_ref_hint), "set_defense_stat_refs", "get_defense_stat_refs");

	BIND_PROP(Variant::FLOAT, attack_power_multiplier);
	BIND_PROP(Variant::FLOAT, defense_power_multiplier);
	BIND_PROP(Variant::INT, base_power);
	BIND_PROP(Variant::FLOAT, current_hp_power_rate);
	BIND_PROP(Variant::FLOAT, max_hp_power_rate);
	BIND_PROP(Variant::FLOAT, hp_damage_consumed_hp_multiplier);
	BIND_PROP(Variant::FLOAT, hp_damage_consumed_mp_multiplier);
	BIND_PROP(Variant::FLOAT, hp_damage_consumed_tp_multiplier);
	BIND_PROP(Variant::FLOAT, hp_damage_consumed_gold_multiplier);
	BIND_PROP(Variant::FLOAT, hp_damage_consumed_var_multiplier);
	BIND_PROP(Variant::STRING, hp_effective_condition_id);
	BIND_PROP(Variant::FLOAT, hp_effective_multiplier);
	BIND_PROP(Variant::INT, hp_max_damage);
	BIND_PROP(Variant::FLOAT, hp_damage_variance);
	BIND_PROP(Variant::STRING, hp_damage_script);

	BIND_PROP(Variant::FLOAT, mp_attack_power_multiplier);
	BIND_PROP(Variant::FLOAT, mp_defense_power_multiplier);
	BIND_PROP(Variant::INT, mp_base_power);
	BIND_PROP(Variant::FLOAT, current_mp_power_rate);
	BIND_PROP(Variant::FLOAT, max_mp_power_rate);
	BIND_PROP(Variant::FLOAT, mp_damage_consumed_hp_multiplier);
	BIND_PROP(Variant::FLOAT, mp_damage_consumed_mp_multiplier);
	BIND_PROP(Variant::FLOAT, mp_damage_consumed_tp_multiplier);
	BIND_PROP(Variant::FLOAT, mp_damage_consumed_gold_multiplier);
	BIND_PROP(Variant::FLOAT, mp_damage_consumed_var_multiplier);
	BIND_PROP(Variant::STRING, mp_effective_condition_id);
	BIND_PROP(Variant::FLOAT, mp_effective_multiplier);
	BIND_PROP(Variant::INT, mp_max_damage);
	BIND_PROP(Variant::FLOAT, mp_damage_variance);
	BIND_PROP(Variant::STRING, mp_damage_script);

	BIND_PROP(Variant::FLOAT, tp_attack_power_multiplier);
	BIND_PROP(Variant::FLOAT, tp_defense_power_multiplier);
	BIND_PROP(Variant::INT, tp_base_power);
	BIND_PROP(Variant::FLOAT, current_tp_power_rate);
	BIND_PROP(Variant::FLOAT, max_tp_power_rate);
	BIND_PROP(Variant::FLOAT, tp_damage_consumed_hp_multiplier);
	BIND_PROP(Variant::FLOAT, tp_damage_consumed_mp_multiplier);
	BIND_PROP(Variant::FLOAT, tp_damage_consumed_tp_multiplier);
	BIND_PROP(Variant::FLOAT, tp_damage_consumed_gold_multiplier);
	BIND_PROP(Variant::FLOAT, tp_damage_consumed_var_multiplier);
	BIND_PROP(Variant::STRING, tp_effective_condition_id);
	BIND_PROP(Variant::FLOAT, tp_effective_multiplier);
	BIND_PROP(Variant::FLOAT, tp_max_damage);
	BIND_PROP(Variant::FLOAT, tp_damage_variance);
	BIND_PROP(Variant::STRING, tp_damage_script);

	BIND_PROP(Variant::PACKED_STRING_ARRAY, cost_reduction_tags);
	BIND_PROP(Variant::BOOL, ignore_hp_cost_rate);
	BIND_PROP(Variant::BOOL, ignore_mp_cost_rate);
	BIND_PROP(Variant::BOOL, ignore_tp_cost_rate);
	BIND_PROP(Variant::INT, mp_cost);
	BIND_PROP(Variant::FLOAT, mp_cost_current_rate);
	BIND_PROP(Variant::FLOAT, mp_cost_max_rate);
	BIND_PROP(Variant::INT, mp_cost_min);
	BIND_PROP(Variant::INT, mp_cost_max);
	BIND_PROP(Variant::FLOAT, tp_cost);
	BIND_PROP(Variant::FLOAT, tp_cost_current_rate);
	BIND_PROP(Variant::FLOAT, tp_cost_max_rate);
	BIND_PROP(Variant::FLOAT, tp_cost_min);
	BIND_PROP(Variant::FLOAT, tp_cost_max);
	BIND_PROP(Variant::STRING, var_cost_key);
	BIND_PROP(Variant::INT, var_cost);
	BIND_PROP(Variant::FLOAT, var_cost_rate);
	BIND_PROP(Variant::INT, var_cost_min);
	BIND_PROP(Variant::INT, var_cost_max);
	BIND_PROP(Variant::FLOAT, tp_gain);

	// 旧互換
	BIND_PROP(Variant::FLOAT, power_multiplier);
	BIND_PROP(Variant::FLOAT, physical_power_multiplier);
	BIND_PROP(Variant::FLOAT, magic_power_multiplier);
	BIND_PROP(Variant::FLOAT, defense_ignore_rate);
	BIND_PROP(Variant::FLOAT, magic_defense_ignore_rate);

	BIND_PROP(Variant::FLOAT, success_rate);
	BIND_PROP(Variant::BOOL, affected_by_hit_rate);
	BIND_PROP(Variant::BOOL, can_critical);
	BIND_PROP(Variant::FLOAT, skill_critical_rate);
	BIND_PROP(Variant::INT, hp_cost);
	BIND_PROP(Variant::FLOAT, hp_cost_current_rate);
	BIND_PROP(Variant::FLOAT, hp_cost_max_rate);
	BIND_PROP(Variant::INT, hp_cost_min);
	BIND_PROP(Variant::INT, hp_cost_max);
	const String item_cost_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":ItemCostEntry";
	ClassDB::bind_method(D_METHOD("set_item_costs", "entries"), &BattleAction::set_item_costs);
	ClassDB::bind_method(D_METHOD("get_item_costs"), &BattleAction::get_item_costs);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "item_costs", PROPERTY_HINT_ARRAY_TYPE, item_cost_hint), "set_item_costs", "get_item_costs");
	BIND_PROP(Variant::INT, gold_cost);
	BIND_PROP(Variant::FLOAT, gold_cost_rate);
	BIND_PROP(Variant::INT, gold_cost_min);
	BIND_PROP(Variant::INT, gold_cost_max);
	BIND_PROP(Variant::INT, metal_bonus_hp_damage);
	BIND_PROP(Variant::INT, metal_bonus_mp_damage);
	BIND_PROP(Variant::FLOAT, metal_bonus_tp_damage);
	BIND_PROP(Variant::FLOAT, hp_damage_drain_rate);
	BIND_PROP(Variant::FLOAT, mp_damage_drain_rate);
	BIND_PROP(Variant::FLOAT, tp_damage_drain_rate);
	BIND_PROP(Variant::BOOL, allow_overheal_hp);
	BIND_PROP(Variant::BOOL, allow_overheal_mp);
	BIND_PROP(Variant::BOOL, allow_overheal_tp);

	BIND_PROP(Variant::BOOL, ignore_evasion);
	BIND_PROP(Variant::BOOL, ignore_guard);
	BIND_PROP(Variant::BOOL, ignore_guard_state);
	BIND_PROP(Variant::BOOL, ignore_self_status_resistance);
	BIND_PROP(Variant::BOOL, exclude_from_jammer);
	BIND_PROP(Variant::INT, damage_rate_override);
	BIND_PROP(Variant::INT, cover_type);
	BIND_PROP(Variant::INT, cover_turns);
	BIND_PROP(Variant::STRING, cover_hp_condition_id);
	BIND_PROP(Variant::FLOAT, cover_min_hp_rate);
	BIND_PROP(Variant::INT, cover_damage_reduction);
	BIND_PROP(Variant::BOOL, ignore_target_cover);
	BIND_PROP(Variant::INT, min_activations);
	BIND_PROP(Variant::INT, max_activations);
	BIND_PROP(Variant::INT, extra_activation_skill_type);
	BIND_PROP(Variant::BOOL, affected_by_weapon);
	BIND_PROP(Variant::BOOL, repeat_by_weapon_count);
	BIND_PROP(Variant::INT, action_priority);
	BIND_PROP(Variant::STRING, reserved_skill_id);
	BIND_PROP(Variant::INT, reserved_skill_turns);
	BIND_PROP(Variant::FLOAT, exp_gain_rate_modifier);
	BIND_PROP(Variant::FLOAT, gold_gain_rate_modifier);
	BIND_PROP(Variant::BOOL, is_escape_skill);
	BIND_PROP(Variant::FLOAT, encounter_rate_modifier);
	BIND_PROP(Variant::INT, encounter_rate_modifier_steps);
	BIND_PROP(Variant::BOOL, clear_actor_remaining_actions);
	BIND_PROP(Variant::STRING, followup_skill_id);
	BIND_PROP(Variant::FLOAT, followup_skill_chance);
	BIND_PROP(Variant::BOOL, mimic_target_action);
	BIND_PROP(Variant::BOOL, mimic_previous_action);
	BIND_PROP(Variant::BOOL, exclude_from_mimic);
	BIND_PROP(Variant::BOOL, intimidate_target);
	BIND_PROP(Variant::BOOL, capture_target);
	BIND_PROP(Variant::BOOL, release_captured_skill);
	BIND_PROP(Variant::BOOL, learn_target_skills);
	BIND_PROP(Variant::BOOL, exclude_from_skill_learning);
	BIND_PROP(Variant::BOOL, eat_target);
	BIND_PROP(Variant::BOOL, morph_target_to_item);
	BIND_PROP(Variant::FLOAT, drop_rate_modifier);
	BIND_PROP(Variant::FLOAT, steal_trigger_rate);
	BIND_PROP(Variant::FLOAT, steal_success_rate_modifier);
	BIND_PROP(Variant::INT, steal_gold_min);
	BIND_PROP(Variant::INT, steal_gold_max);
	BIND_PROP(Variant::BOOL, scan_target);

	BIND_PROP(Variant::PACKED_STRING_ARRAY, element_ids);
	BIND_PROP(Variant::BOOL, invert_element_resistance);
	BIND_PROP(Variant::BOOL, random_element_flag);
	BIND_PROP(Variant::BOOL, ignore_element_resistance_always);
	BIND_PROP(Variant::BOOL, ignore_element_power_bonus);
	BIND_PROP(Variant::BOOL, success_rate_depends_on_element_resistance);
	BIND_PROP(Variant::PACKED_STRING_ARRAY, neutralize_resist_element_ids);
	BIND_PROP(Variant::PACKED_STRING_ARRAY, boost_weakness_element_ids);
	BIND_PROP(Variant::PACKED_STRING_ARRAY, skill_tags);

	const String inflict_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":StatusInflictEntry";
	const String remove_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":StatusRemoveEntry";

	ClassDB::bind_method(D_METHOD("set_status_inflicts", "entries"), &BattleAction::set_status_inflicts);
	ClassDB::bind_method(D_METHOD("get_status_inflicts"), &BattleAction::get_status_inflicts);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "status_inflicts", PROPERTY_HINT_ARRAY_TYPE, inflict_hint), "set_status_inflicts", "get_status_inflicts");

	ClassDB::bind_method(D_METHOD("set_critical_status_inflicts", "entries"), &BattleAction::set_critical_status_inflicts);
	ClassDB::bind_method(D_METHOD("get_critical_status_inflicts"), &BattleAction::get_critical_status_inflicts);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "critical_status_inflicts", PROPERTY_HINT_ARRAY_TYPE, inflict_hint), "set_critical_status_inflicts", "get_critical_status_inflicts");

	ClassDB::bind_method(D_METHOD("set_weakness_status_inflicts", "entries"), &BattleAction::set_weakness_status_inflicts);
	ClassDB::bind_method(D_METHOD("get_weakness_status_inflicts"), &BattleAction::get_weakness_status_inflicts);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "weakness_status_inflicts", PROPERTY_HINT_ARRAY_TYPE, inflict_hint), "set_weakness_status_inflicts", "get_weakness_status_inflicts");

	ClassDB::bind_method(D_METHOD("set_item_learn_skill_ids", "ids"), &BattleAction::set_item_learn_skill_ids);
	ClassDB::bind_method(D_METHOD("get_item_learn_skill_ids"), &BattleAction::get_item_learn_skill_ids);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "item_learn_skill_ids"), "set_item_learn_skill_ids", "get_item_learn_skill_ids");

	const String growth_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":StatGrowthEntry";
	ClassDB::bind_method(D_METHOD("set_item_stat_change_entries", "entries"), &BattleAction::set_item_stat_change_entries);
	ClassDB::bind_method(D_METHOD("get_item_stat_change_entries"), &BattleAction::get_item_stat_change_entries);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "item_stat_change_entries", PROPERTY_HINT_ARRAY_TYPE, growth_hint), "set_item_stat_change_entries", "get_item_stat_change_entries");

	BIND_PROP(Variant::STRING, used_equipment_id);

	ClassDB::bind_method(D_METHOD("set_status_removes", "entries"), &BattleAction::set_status_removes);
	ClassDB::bind_method(D_METHOD("get_status_removes"), &BattleAction::get_status_removes);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "status_removes", PROPERTY_HINT_ARRAY_TYPE, remove_hint), "set_status_removes", "get_status_removes");

	BIND_PROP(Variant::BOOL, invalid_if_no_status_removed);
	BIND_PROP(Variant::BOOL, revive_target);
	BIND_PROP(Variant::BOOL, revive_fail_if_alive);

	ClassDB::bind_method(D_METHOD("set_revive_status_inflicts", "entries"), &BattleAction::set_revive_status_inflicts);
	ClassDB::bind_method(D_METHOD("get_revive_status_inflicts"), &BattleAction::get_revive_status_inflicts);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "revive_status_inflicts", PROPERTY_HINT_ARRAY_TYPE, inflict_hint), "set_revive_status_inflicts", "get_revive_status_inflicts");

	ClassDB::bind_method(D_METHOD("set_self_status_inflicts", "entries"), &BattleAction::set_self_status_inflicts);
	ClassDB::bind_method(D_METHOD("get_self_status_inflicts"), &BattleAction::get_self_status_inflicts);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "self_status_inflicts", PROPERTY_HINT_ARRAY_TYPE, inflict_hint), "set_self_status_inflicts", "get_self_status_inflicts");

	ClassDB::bind_method(D_METHOD("set_self_status_removes", "entries"), &BattleAction::set_self_status_removes);
	ClassDB::bind_method(D_METHOD("get_self_status_removes"), &BattleAction::get_self_status_removes);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "self_status_removes", PROPERTY_HINT_ARRAY_TYPE, remove_hint), "set_self_status_removes", "get_self_status_removes");

	BIND_PROP(Variant::INT, cooldown_turns);
	BIND_PROP(Variant::INT, battle_cooldown);
	BIND_PROP(Variant::STRING, cooldown_tag);

	// 汎用条件連携
	BIND_PROP(Variant::STRING, aoe_condition_id);
	BIND_PROP(Variant::STRING, hit_condition_id);
	BIND_PROP(Variant::STRING, use_condition_id);
	BIND_PROP(Variant::STRING, reflect_condition_id);
	BIND_PROP(Variant::STRING, ignore_element_resist_actor_condition_id);
	BIND_PROP(Variant::STRING, ignore_element_resist_target_condition_id);
	BIND_PROP(Variant::STRING, ignore_element_weakness_actor_condition_id);
	BIND_PROP(Variant::STRING, ignore_element_weakness_target_condition_id);
	BIND_PROP(Variant::STRING, ignore_status_resist_actor_condition_id);
	BIND_PROP(Variant::STRING, ignore_status_resist_target_condition_id);
	BIND_PROP(Variant::STRING, ignore_status_weakness_actor_condition_id);
	BIND_PROP(Variant::STRING, ignore_status_weakness_target_condition_id);

	// 後方互換プロパティ
	BIND_PROP(Variant::PACKED_STRING_ARRAY, status_effect_ids);
	BIND_PROP(Variant::FLOAT, status_effect_chance);
	BIND_PROP(Variant::INT, status_effect_duration_override);
	BIND_PROP(Variant::STRING, modifier_id);
	BIND_PROP(Variant::STRING, modifier_name);
	BIND_PROP(Variant::INT, modifier_stat);
	BIND_PROP(Variant::FLOAT, modifier_multiplier);
	BIND_PROP(Variant::INT, modifier_flat_bonus);
	BIND_PROP(Variant::FLOAT, modifier_flat_rate_bonus);
	BIND_PROP(Variant::INT, modifier_duration);
	BIND_PROP(Variant::FLOAT, modifier_chance);
	ClassDB::bind_method(D_METHOD("has_modifier"), &BattleAction::has_modifier);

	BIND_PROP(Variant::STRING, summon_battler_id);
	BIND_PROP(Variant::FLOAT, summon_reward_reduction_rate);
	BIND_PROP(Variant::FLOAT, summon_exp_reduction_rate);
	BIND_PROP(Variant::FLOAT, summon_gold_reduction_rate);
	BIND_PROP(Variant::BOOL, summon_disable_drop);
	BIND_PROP(Variant::BOOL, summon_disable_steal);
	BIND_PROP(Variant::BOOL, summon_disable_item_morph);
	BIND_PROP(Variant::STRING, transform_battler_id);
	BIND_PROP(Variant::INT, transform_hp_mp_mode);
	BIND_PROP(Variant::STRING, battle_field_status_id);
	BIND_PROP(Variant::BOOL, react_on_enemy_defeat);
	BIND_PROP(Variant::BOOL, react_on_weakness);
	BIND_PROP(Variant::BOOL, react_on_critical);
	BIND_PROP(Variant::BOOL, use_cutin);
	BIND_PROP(Variant::INT, item_slot_index);

	BIND_CONSTANT(ACTION_TYPE_ATTACK);
	BIND_CONSTANT(ACTION_TYPE_SKILL_PHYSICAL);
	BIND_CONSTANT(ACTION_TYPE_SKILL_MAGIC);
	BIND_CONSTANT(ACTION_TYPE_HEAL);
	BIND_CONSTANT(ACTION_TYPE_GUARD);
	BIND_CONSTANT(ACTION_TYPE_WAIT);
	BIND_CONSTANT(ACTION_TYPE_BUFF_DEBUFF);
	BIND_CONSTANT(ACTION_TYPE_ITEM);
	BIND_CONSTANT(ACTION_TYPE_PASSIVE);
	BIND_CONSTANT(ACTION_TYPE_ENEMY_ESCAPE);
	BIND_CONSTANT(ACTION_TYPE_ENEMY_SUMMON);
	BIND_CONSTANT(ACTION_TYPE_ENEMY_TRANSFORM);

	BIND_CONSTANT(DAMAGE_TYPE_OTHER);
	BIND_CONSTANT(DAMAGE_TYPE_PHYSICAL);
	BIND_CONSTANT(DAMAGE_TYPE_MAGIC);

	BIND_CONSTANT(DAMAGE_RATE_OVERRIDE_NONE);
	BIND_CONSTANT(DAMAGE_RATE_OVERRIDE_PHYSICAL);
	BIND_CONSTANT(DAMAGE_RATE_OVERRIDE_MAGIC);
	BIND_CONSTANT(DAMAGE_RATE_OVERRIDE_HEAL);
	BIND_CONSTANT(DAMAGE_RATE_OVERRIDE_ITEM);

	BIND_CONSTANT(COVER_TYPE_NONE);
	BIND_CONSTANT(COVER_TYPE_SELF_COVERS_SINGLE_ALLY);
	BIND_CONSTANT(COVER_TYPE_SELF_COVERS_ALL_ALLIES);
	BIND_CONSTANT(COVER_TYPE_SINGLE_ALLY_COVERS_SELF);
	BIND_CONSTANT(COVER_TYPE_SINGLE_ALLY_COVERS_OTHER_ALLIES);
	BIND_CONSTANT(COVER_TYPE_SINGLE_ENEMY_COVERS_SELF);
	BIND_CONSTANT(COVER_TYPE_SINGLE_ENEMY_COVERS_ALL_ALLIES);

#undef BIND_PROP
}

void BattleAction::set_skill_id(const godot::String &p_id) { skill_id = p_id; }
godot::String BattleAction::get_skill_id() const { return skill_id; }
void BattleAction::set_action_type(int32_t p_type) { action_type = p_type; }
int32_t BattleAction::get_action_type() const { return action_type; }
void BattleAction::set_damage_type(int32_t p_type) { damage_type = p_type; }
int32_t BattleAction::get_damage_type() const { return damage_type; }
void BattleAction::set_target_scope(int32_t p_scope) { target_scope = p_scope; }
int32_t BattleAction::get_target_scope() const { return target_scope; }
void BattleAction::set_actor_id(int32_t p_actor_id) { actor_id = p_actor_id; }
int32_t BattleAction::get_actor_id() const { return actor_id; }
void BattleAction::set_target_ids(const godot::PackedInt32Array &p_target_ids) { target_ids = p_target_ids; }
godot::PackedInt32Array BattleAction::get_target_ids() const { return target_ids; }
void BattleAction::add_target_id(int32_t p_target_id) { target_ids.push_back(p_target_id); }
void BattleAction::clear_target_ids() { target_ids.clear(); }
void BattleAction::set_action_name(const godot::String &p_name) { action_name = p_name; }
godot::String BattleAction::get_action_name() const { return action_name; }
void BattleAction::set_use_message(const godot::String &p_msg) { use_message = p_msg; }
godot::String BattleAction::get_use_message() const { return use_message; }

void BattleAction::set_attack_stat_refs(const godot::TypedArray<StatReferenceEntry> &p_entries) { attack_stat_refs = p_entries; }
godot::TypedArray<StatReferenceEntry> BattleAction::get_attack_stat_refs() const { return attack_stat_refs; }
void BattleAction::set_defense_stat_refs(const godot::TypedArray<StatReferenceEntry> &p_entries) { defense_stat_refs = p_entries; }
godot::TypedArray<StatReferenceEntry> BattleAction::get_defense_stat_refs() const { return defense_stat_refs; }

void BattleAction::set_attack_power_multiplier(double p_v) { attack_power_multiplier = std::max(0.0, p_v); }
double BattleAction::get_attack_power_multiplier() const { return attack_power_multiplier; }
void BattleAction::set_defense_power_multiplier(double p_v) { defense_power_multiplier = std::max(0.0, p_v); }
double BattleAction::get_defense_power_multiplier() const { return defense_power_multiplier; }
void BattleAction::set_base_power(int32_t p_power) { base_power = std::max(0, p_power); }
int32_t BattleAction::get_base_power() const { return base_power; }
void BattleAction::set_current_hp_power_rate(double p_v) { current_hp_power_rate = std::max(0.0, p_v); }
double BattleAction::get_current_hp_power_rate() const { return current_hp_power_rate; }
void BattleAction::set_max_hp_power_rate(double p_v) { max_hp_power_rate = std::max(0.0, p_v); }
double BattleAction::get_max_hp_power_rate() const { return max_hp_power_rate; }
void BattleAction::set_hp_damage_consumed_hp_multiplier(double p_v) { hp_damage_consumed_hp_multiplier = std::max(0.0, p_v); }
double BattleAction::get_hp_damage_consumed_hp_multiplier() const { return hp_damage_consumed_hp_multiplier; }
void BattleAction::set_hp_damage_consumed_mp_multiplier(double p_v) { hp_damage_consumed_mp_multiplier = std::max(0.0, p_v); }
double BattleAction::get_hp_damage_consumed_mp_multiplier() const { return hp_damage_consumed_mp_multiplier; }
void BattleAction::set_hp_damage_consumed_tp_multiplier(double p_v) { hp_damage_consumed_tp_multiplier = std::max(0.0, p_v); }
double BattleAction::get_hp_damage_consumed_tp_multiplier() const { return hp_damage_consumed_tp_multiplier; }
void BattleAction::set_hp_damage_consumed_gold_multiplier(double p_v) { hp_damage_consumed_gold_multiplier = std::max(0.0, p_v); }
double BattleAction::get_hp_damage_consumed_gold_multiplier() const { return hp_damage_consumed_gold_multiplier; }
void BattleAction::set_hp_damage_consumed_var_multiplier(double p_v) { hp_damage_consumed_var_multiplier = std::max(0.0, p_v); }
double BattleAction::get_hp_damage_consumed_var_multiplier() const { return hp_damage_consumed_var_multiplier; }
void BattleAction::set_hp_effective_condition_id(const godot::String &p_id) { hp_effective_condition_id = p_id; }
godot::String BattleAction::get_hp_effective_condition_id() const { return hp_effective_condition_id; }
void BattleAction::set_hp_effective_multiplier(double p_v) { hp_effective_multiplier = std::max(0.0, p_v); }
double BattleAction::get_hp_effective_multiplier() const { return hp_effective_multiplier; }
void BattleAction::set_hp_max_damage(int32_t p_v) { hp_max_damage = std::max(0, p_v); }
int32_t BattleAction::get_hp_max_damage() const { return hp_max_damage; }
void BattleAction::set_hp_damage_variance(double p_v) { hp_damage_variance = std::clamp(p_v, 0.0, 1.0); }
double BattleAction::get_hp_damage_variance() const { return hp_damage_variance; }
void BattleAction::set_hp_damage_script(const godot::String &p_script) { hp_damage_script = p_script; }
godot::String BattleAction::get_hp_damage_script() const { return hp_damage_script; }

void BattleAction::set_mp_attack_power_multiplier(double p_v) { mp_attack_power_multiplier = std::max(0.0, p_v); }
double BattleAction::get_mp_attack_power_multiplier() const { return mp_attack_power_multiplier; }
void BattleAction::set_mp_defense_power_multiplier(double p_v) { mp_defense_power_multiplier = std::max(0.0, p_v); }
double BattleAction::get_mp_defense_power_multiplier() const { return mp_defense_power_multiplier; }
void BattleAction::set_mp_base_power(int32_t p_v) { mp_base_power = std::max(0, p_v); }
int32_t BattleAction::get_mp_base_power() const { return mp_base_power; }
void BattleAction::set_current_mp_power_rate(double p_v) { current_mp_power_rate = std::max(0.0, p_v); }
double BattleAction::get_current_mp_power_rate() const { return current_mp_power_rate; }
void BattleAction::set_max_mp_power_rate(double p_v) { max_mp_power_rate = std::max(0.0, p_v); }
double BattleAction::get_max_mp_power_rate() const { return max_mp_power_rate; }
void BattleAction::set_mp_damage_consumed_hp_multiplier(double p_v) { mp_damage_consumed_hp_multiplier = std::max(0.0, p_v); }
double BattleAction::get_mp_damage_consumed_hp_multiplier() const { return mp_damage_consumed_hp_multiplier; }
void BattleAction::set_mp_damage_consumed_mp_multiplier(double p_v) { mp_damage_consumed_mp_multiplier = std::max(0.0, p_v); }
double BattleAction::get_mp_damage_consumed_mp_multiplier() const { return mp_damage_consumed_mp_multiplier; }
void BattleAction::set_mp_damage_consumed_tp_multiplier(double p_v) { mp_damage_consumed_tp_multiplier = std::max(0.0, p_v); }
double BattleAction::get_mp_damage_consumed_tp_multiplier() const { return mp_damage_consumed_tp_multiplier; }
void BattleAction::set_mp_damage_consumed_gold_multiplier(double p_v) { mp_damage_consumed_gold_multiplier = std::max(0.0, p_v); }
double BattleAction::get_mp_damage_consumed_gold_multiplier() const { return mp_damage_consumed_gold_multiplier; }
void BattleAction::set_mp_damage_consumed_var_multiplier(double p_v) { mp_damage_consumed_var_multiplier = std::max(0.0, p_v); }
double BattleAction::get_mp_damage_consumed_var_multiplier() const { return mp_damage_consumed_var_multiplier; }
void BattleAction::set_mp_effective_condition_id(const godot::String &p_id) { mp_effective_condition_id = p_id; }
godot::String BattleAction::get_mp_effective_condition_id() const { return mp_effective_condition_id; }
void BattleAction::set_mp_effective_multiplier(double p_v) { mp_effective_multiplier = std::max(0.0, p_v); }
double BattleAction::get_mp_effective_multiplier() const { return mp_effective_multiplier; }
void BattleAction::set_mp_max_damage(int32_t p_v) { mp_max_damage = std::max(0, p_v); }
int32_t BattleAction::get_mp_max_damage() const { return mp_max_damage; }
void BattleAction::set_mp_damage_variance(double p_v) { mp_damage_variance = std::clamp(p_v, 0.0, 1.0); }
double BattleAction::get_mp_damage_variance() const { return mp_damage_variance; }
void BattleAction::set_mp_damage_script(const godot::String &p_script) { mp_damage_script = p_script; }
godot::String BattleAction::get_mp_damage_script() const { return mp_damage_script; }

void BattleAction::set_tp_attack_power_multiplier(double p_v) { tp_attack_power_multiplier = std::max(0.0, p_v); }
double BattleAction::get_tp_attack_power_multiplier() const { return tp_attack_power_multiplier; }
void BattleAction::set_tp_defense_power_multiplier(double p_v) { tp_defense_power_multiplier = std::max(0.0, p_v); }
double BattleAction::get_tp_defense_power_multiplier() const { return tp_defense_power_multiplier; }
void BattleAction::set_tp_base_power(int32_t p_v) { tp_base_power = std::max(0, p_v); }
int32_t BattleAction::get_tp_base_power() const { return tp_base_power; }
void BattleAction::set_current_tp_power_rate(double p_v) { current_tp_power_rate = std::max(0.0, p_v); }
double BattleAction::get_current_tp_power_rate() const { return current_tp_power_rate; }
void BattleAction::set_max_tp_power_rate(double p_v) { max_tp_power_rate = std::max(0.0, p_v); }
double BattleAction::get_max_tp_power_rate() const { return max_tp_power_rate; }
void BattleAction::set_tp_damage_consumed_hp_multiplier(double p_v) { tp_damage_consumed_hp_multiplier = std::max(0.0, p_v); }
double BattleAction::get_tp_damage_consumed_hp_multiplier() const { return tp_damage_consumed_hp_multiplier; }
void BattleAction::set_tp_damage_consumed_mp_multiplier(double p_v) { tp_damage_consumed_mp_multiplier = std::max(0.0, p_v); }
double BattleAction::get_tp_damage_consumed_mp_multiplier() const { return tp_damage_consumed_mp_multiplier; }
void BattleAction::set_tp_damage_consumed_tp_multiplier(double p_v) { tp_damage_consumed_tp_multiplier = std::max(0.0, p_v); }
double BattleAction::get_tp_damage_consumed_tp_multiplier() const { return tp_damage_consumed_tp_multiplier; }
void BattleAction::set_tp_damage_consumed_gold_multiplier(double p_v) { tp_damage_consumed_gold_multiplier = std::max(0.0, p_v); }
double BattleAction::get_tp_damage_consumed_gold_multiplier() const { return tp_damage_consumed_gold_multiplier; }
void BattleAction::set_tp_damage_consumed_var_multiplier(double p_v) { tp_damage_consumed_var_multiplier = std::max(0.0, p_v); }
double BattleAction::get_tp_damage_consumed_var_multiplier() const { return tp_damage_consumed_var_multiplier; }
void BattleAction::set_tp_effective_condition_id(const godot::String &p_id) { tp_effective_condition_id = p_id; }
godot::String BattleAction::get_tp_effective_condition_id() const { return tp_effective_condition_id; }
void BattleAction::set_tp_effective_multiplier(double p_v) { tp_effective_multiplier = std::max(0.0, p_v); }
double BattleAction::get_tp_effective_multiplier() const { return tp_effective_multiplier; }
void BattleAction::set_tp_max_damage(double p_v) { tp_max_damage = std::max(0.0, p_v); }
double BattleAction::get_tp_max_damage() const { return tp_max_damage; }
void BattleAction::set_tp_damage_variance(double p_v) { tp_damage_variance = std::clamp(p_v, 0.0, 1.0); }
double BattleAction::get_tp_damage_variance() const { return tp_damage_variance; }
void BattleAction::set_tp_damage_script(const godot::String &p_script) { tp_damage_script = p_script; }
godot::String BattleAction::get_tp_damage_script() const { return tp_damage_script; }

void BattleAction::set_hp_cost(int32_t p_cost) { hp_cost = std::max(0, p_cost); }
int32_t BattleAction::get_hp_cost() const { return hp_cost; }
void BattleAction::set_hp_cost_current_rate(double p_v) { hp_cost_current_rate = std::clamp(p_v, 0.0, 1.0); }
double BattleAction::get_hp_cost_current_rate() const { return hp_cost_current_rate; }
void BattleAction::set_hp_cost_max_rate(double p_v) { hp_cost_max_rate = std::clamp(p_v, 0.0, 1.0); }
double BattleAction::get_hp_cost_max_rate() const { return hp_cost_max_rate; }
void BattleAction::set_hp_cost_min(int32_t p_v) { hp_cost_min = std::max(0, p_v); }
int32_t BattleAction::get_hp_cost_min() const { return hp_cost_min; }
void BattleAction::set_hp_cost_max(int32_t p_v) { hp_cost_max = std::max(0, p_v); }
int32_t BattleAction::get_hp_cost_max() const { return hp_cost_max; }
void BattleAction::set_item_costs(const godot::TypedArray<ItemCostEntry> &p_entries) { item_costs = p_entries; }
godot::TypedArray<ItemCostEntry> BattleAction::get_item_costs() const { return item_costs; }
void BattleAction::set_gold_cost(int32_t p_cost) { gold_cost = std::max(0, p_cost); }
int32_t BattleAction::get_gold_cost() const { return gold_cost; }
void BattleAction::set_gold_cost_rate(double p_v) { gold_cost_rate = std::clamp(p_v, 0.0, 1.0); }
double BattleAction::get_gold_cost_rate() const { return gold_cost_rate; }
void BattleAction::set_gold_cost_min(int32_t p_v) { gold_cost_min = std::max(0, p_v); }
int32_t BattleAction::get_gold_cost_min() const { return gold_cost_min; }
void BattleAction::set_gold_cost_max(int32_t p_v) { gold_cost_max = std::max(0, p_v); }
int32_t BattleAction::get_gold_cost_max() const { return gold_cost_max; }

void BattleAction::set_metal_bonus_hp_damage(int32_t p_v) { metal_bonus_hp_damage = p_v; }
int32_t BattleAction::get_metal_bonus_hp_damage() const { return metal_bonus_hp_damage; }
void BattleAction::set_metal_bonus_mp_damage(int32_t p_v) { metal_bonus_mp_damage = p_v; }
int32_t BattleAction::get_metal_bonus_mp_damage() const { return metal_bonus_mp_damage; }
void BattleAction::set_metal_bonus_tp_damage(double p_v) { metal_bonus_tp_damage = p_v; }
double BattleAction::get_metal_bonus_tp_damage() const { return metal_bonus_tp_damage; }
void BattleAction::set_hp_damage_drain_rate(double p_v) { hp_damage_drain_rate = std::clamp(p_v, -10.0, 10.0); }
double BattleAction::get_hp_damage_drain_rate() const { return hp_damage_drain_rate; }
void BattleAction::set_mp_damage_drain_rate(double p_v) { mp_damage_drain_rate = std::clamp(p_v, -10.0, 10.0); }
double BattleAction::get_mp_damage_drain_rate() const { return mp_damage_drain_rate; }
void BattleAction::set_tp_damage_drain_rate(double p_v) { tp_damage_drain_rate = std::clamp(p_v, -10.0, 10.0); }
double BattleAction::get_tp_damage_drain_rate() const { return tp_damage_drain_rate; }
void BattleAction::set_allow_overheal_hp(bool p_v) { allow_overheal_hp = p_v; }
bool BattleAction::get_allow_overheal_hp() const { return allow_overheal_hp; }
void BattleAction::set_allow_overheal_mp(bool p_v) { allow_overheal_mp = p_v; }
bool BattleAction::get_allow_overheal_mp() const { return allow_overheal_mp; }
void BattleAction::set_allow_overheal_tp(bool p_v) { allow_overheal_tp = p_v; }
bool BattleAction::get_allow_overheal_tp() const { return allow_overheal_tp; }

void BattleAction::set_cost_reduction_tags(const godot::PackedStringArray &p_tags) { cost_reduction_tags = p_tags; }
godot::PackedStringArray BattleAction::get_cost_reduction_tags() const { return cost_reduction_tags; }
void BattleAction::set_ignore_hp_cost_rate(bool p_v) { ignore_hp_cost_rate = p_v; }
bool BattleAction::get_ignore_hp_cost_rate() const { return ignore_hp_cost_rate; }
void BattleAction::set_ignore_mp_cost_rate(bool p_v) { ignore_mp_cost_rate = p_v; }
bool BattleAction::get_ignore_mp_cost_rate() const { return ignore_mp_cost_rate; }
void BattleAction::set_ignore_tp_cost_rate(bool p_v) { ignore_tp_cost_rate = p_v; }
bool BattleAction::get_ignore_tp_cost_rate() const { return ignore_tp_cost_rate; }
void BattleAction::set_mp_cost(int32_t p_cost) { mp_cost = std::max(0, p_cost); }
int32_t BattleAction::get_mp_cost() const { return mp_cost; }
void BattleAction::set_mp_cost_current_rate(double p_v) { mp_cost_current_rate = std::clamp(p_v, 0.0, 1.0); }
double BattleAction::get_mp_cost_current_rate() const { return mp_cost_current_rate; }
void BattleAction::set_mp_cost_max_rate(double p_v) { mp_cost_max_rate = std::clamp(p_v, 0.0, 1.0); }
double BattleAction::get_mp_cost_max_rate() const { return mp_cost_max_rate; }
void BattleAction::set_mp_cost_min(int32_t p_v) { mp_cost_min = std::max(0, p_v); }
int32_t BattleAction::get_mp_cost_min() const { return mp_cost_min; }
void BattleAction::set_mp_cost_max(int32_t p_v) { mp_cost_max = std::max(0, p_v); }
int32_t BattleAction::get_mp_cost_max() const { return mp_cost_max; }

void BattleAction::set_tp_cost(double p_cost) { tp_cost = std::max(0.0, p_cost); }
double BattleAction::get_tp_cost() const { return tp_cost; }
void BattleAction::set_tp_cost_current_rate(double p_v) { tp_cost_current_rate = std::clamp(p_v, 0.0, 1.0); }
double BattleAction::get_tp_cost_current_rate() const { return tp_cost_current_rate; }
void BattleAction::set_tp_cost_max_rate(double p_v) { tp_cost_max_rate = std::clamp(p_v, 0.0, 1.0); }
double BattleAction::get_tp_cost_max_rate() const { return tp_cost_max_rate; }
void BattleAction::set_tp_cost_min(double p_v) { tp_cost_min = std::max(0.0, p_v); }
double BattleAction::get_tp_cost_min() const { return tp_cost_min; }
void BattleAction::set_tp_cost_max(double p_v) { tp_cost_max = std::max(0.0, p_v); }
double BattleAction::get_tp_cost_max() const { return tp_cost_max; }

void BattleAction::set_var_cost_key(const godot::String &p_key) { var_cost_key = p_key; }
godot::String BattleAction::get_var_cost_key() const { return var_cost_key; }
void BattleAction::set_var_cost(int64_t p_cost) { var_cost = std::max<int64_t>(0, p_cost); }
int64_t BattleAction::get_var_cost() const { return var_cost; }
void BattleAction::set_var_cost_rate(double p_v) { var_cost_rate = std::clamp(p_v, 0.0, 1.0); }
double BattleAction::get_var_cost_rate() const { return var_cost_rate; }
void BattleAction::set_var_cost_min(int64_t p_v) { var_cost_min = std::max<int64_t>(0, p_v); }
int64_t BattleAction::get_var_cost_min() const { return var_cost_min; }
void BattleAction::set_var_cost_max(int64_t p_v) { var_cost_max = std::max<int64_t>(0, p_v); }
int64_t BattleAction::get_var_cost_max() const { return var_cost_max; }

void BattleAction::set_tp_gain(double p_gain) { tp_gain = std::max(0.0, p_gain); }
double BattleAction::get_tp_gain() const { return tp_gain; }

// 旧互換アクセサ
void BattleAction::set_power_multiplier(double p_multiplier) { attack_power_multiplier = std::max(0.0, p_multiplier); }
double BattleAction::get_power_multiplier() const { return attack_power_multiplier; }
void BattleAction::set_physical_power_multiplier(double p_multiplier) {
	physical_power_multiplier = std::max(0.0, p_multiplier);
	if (physical_power_multiplier > 0.0) {
		attack_power_multiplier = physical_power_multiplier;
	}
}
double BattleAction::get_physical_power_multiplier() const { return physical_power_multiplier; }
void BattleAction::set_magic_power_multiplier(double p_multiplier) {
	magic_power_multiplier = std::max(0.0, p_multiplier);
	if (magic_power_multiplier > 0.0 && physical_power_multiplier <= 0.0) {
		attack_power_multiplier = magic_power_multiplier;
	}
}
double BattleAction::get_magic_power_multiplier() const { return magic_power_multiplier; }
void BattleAction::set_defense_ignore_rate(double p_rate) {
	defense_ignore_rate = std::clamp(p_rate, 0.0, 1.0);
	defense_power_multiplier = std::clamp(1.0 - defense_ignore_rate, 0.0, 1.0);
}
double BattleAction::get_defense_ignore_rate() const { return defense_ignore_rate; }
void BattleAction::set_magic_defense_ignore_rate(double p_rate) {
	magic_defense_ignore_rate = std::clamp(p_rate, 0.0, 1.0);
	if (defense_ignore_rate <= 0.0) {
		defense_power_multiplier = std::clamp(1.0 - magic_defense_ignore_rate, 0.0, 1.0);
	}
}
double BattleAction::get_magic_defense_ignore_rate() const { return magic_defense_ignore_rate; }

void BattleAction::set_success_rate(double p_rate) { success_rate = std::clamp(p_rate, 0.0, 2.0); }
double BattleAction::get_success_rate() const { return success_rate; }
void BattleAction::set_affected_by_hit_rate(bool p_v) { affected_by_hit_rate = p_v; }
bool BattleAction::get_affected_by_hit_rate() const { return affected_by_hit_rate; }
void BattleAction::set_can_critical(bool p_v) { can_critical = p_v; }
bool BattleAction::get_can_critical() const { return can_critical; }
void BattleAction::set_skill_critical_rate(double p_rate) { skill_critical_rate = std::clamp(p_rate, 0.0, 1.0); }
double BattleAction::get_skill_critical_rate() const { return skill_critical_rate; }
void BattleAction::set_ignore_evasion(bool p_v) { ignore_evasion = p_v; }
bool BattleAction::get_ignore_evasion() const { return ignore_evasion; }
void BattleAction::set_ignore_guard(bool p_v) { ignore_guard = p_v; }
bool BattleAction::get_ignore_guard() const { return ignore_guard; }
void BattleAction::set_ignore_guard_state(bool p_v) { ignore_guard_state = p_v; }
bool BattleAction::get_ignore_guard_state() const { return ignore_guard_state; }
void BattleAction::set_ignore_self_status_resistance(bool p_v) { ignore_self_status_resistance = p_v; }
bool BattleAction::get_ignore_self_status_resistance() const { return ignore_self_status_resistance; }
void BattleAction::set_exclude_from_jammer(bool p_v) { exclude_from_jammer = p_v; }
bool BattleAction::get_exclude_from_jammer() const { return exclude_from_jammer; }
void BattleAction::set_damage_rate_override(int32_t p_mode) { damage_rate_override = std::clamp(p_mode, 0, 4); }
int32_t BattleAction::get_damage_rate_override() const { return damage_rate_override; }
void BattleAction::set_cover_type(int32_t p_type) { cover_type = std::clamp(p_type, 0, 6); }
int32_t BattleAction::get_cover_type() const { return cover_type; }
void BattleAction::set_cover_turns(int32_t p_turns) { cover_turns = std::max(1, p_turns); }
int32_t BattleAction::get_cover_turns() const { return cover_turns; }
void BattleAction::set_cover_hp_condition_id(const godot::String &p_id) { cover_hp_condition_id = p_id; }
godot::String BattleAction::get_cover_hp_condition_id() const { return cover_hp_condition_id; }
void BattleAction::set_cover_min_hp_rate(double p_v) { cover_min_hp_rate = std::clamp(p_v, 0.0, 1.0); }
double BattleAction::get_cover_min_hp_rate() const { return cover_min_hp_rate; }
void BattleAction::set_cover_damage_reduction(int32_t p_v) { cover_damage_reduction = std::max(0, p_v); }
int32_t BattleAction::get_cover_damage_reduction() const { return cover_damage_reduction; }
void BattleAction::set_ignore_target_cover(bool p_v) { ignore_target_cover = p_v; }
bool BattleAction::get_ignore_target_cover() const { return ignore_target_cover; }
void BattleAction::set_min_activations(int32_t p_count) { min_activations = std::max(1, p_count); }
int32_t BattleAction::get_min_activations() const { return min_activations; }
void BattleAction::set_max_activations(int32_t p_count) { max_activations = std::max(1, p_count); }
int32_t BattleAction::get_max_activations() const { return max_activations; }
void BattleAction::set_extra_activation_skill_type(int32_t p_type) { extra_activation_skill_type = std::clamp(p_type, 0, 3); }
int32_t BattleAction::get_extra_activation_skill_type() const { return extra_activation_skill_type; }
void BattleAction::set_affected_by_weapon(bool p_v) { affected_by_weapon = p_v; }
bool BattleAction::get_affected_by_weapon() const { return affected_by_weapon; }
void BattleAction::set_repeat_by_weapon_count(bool p_v) { repeat_by_weapon_count = p_v; }
bool BattleAction::get_repeat_by_weapon_count() const { return repeat_by_weapon_count; }
void BattleAction::set_action_priority(int32_t p_priority) { action_priority = p_priority; }
int32_t BattleAction::get_action_priority() const { return action_priority; }
void BattleAction::set_reserved_skill_id(const godot::String &p_id) { reserved_skill_id = p_id.strip_edges(); }
godot::String BattleAction::get_reserved_skill_id() const { return reserved_skill_id; }
void BattleAction::set_reserved_skill_turns(int32_t p_turns) { reserved_skill_turns = std::max(0, p_turns); }
int32_t BattleAction::get_reserved_skill_turns() const { return reserved_skill_turns; }
void BattleAction::set_exp_gain_rate_modifier(double p_v) { exp_gain_rate_modifier = std::clamp(p_v, -1.0, 100.0); }
double BattleAction::get_exp_gain_rate_modifier() const { return exp_gain_rate_modifier; }
void BattleAction::set_gold_gain_rate_modifier(double p_v) { gold_gain_rate_modifier = std::clamp(p_v, -1.0, 100.0); }
double BattleAction::get_gold_gain_rate_modifier() const { return gold_gain_rate_modifier; }
void BattleAction::set_is_escape_skill(bool p_v) { is_escape_skill = p_v; }
bool BattleAction::get_is_escape_skill() const { return is_escape_skill; }
void BattleAction::set_encounter_rate_modifier(double p_v) { encounter_rate_modifier = std::clamp(p_v, -10.0, 1.0); }
double BattleAction::get_encounter_rate_modifier() const { return encounter_rate_modifier; }
void BattleAction::set_encounter_rate_modifier_steps(int32_t p_steps) { encounter_rate_modifier_steps = std::max(0, p_steps); }
int32_t BattleAction::get_encounter_rate_modifier_steps() const { return encounter_rate_modifier_steps; }
void BattleAction::set_clear_actor_remaining_actions(bool p_v) { clear_actor_remaining_actions = p_v; }
bool BattleAction::get_clear_actor_remaining_actions() const { return clear_actor_remaining_actions; }
void BattleAction::set_followup_skill_id(const godot::String &p_id) { followup_skill_id = p_id.strip_edges(); }
godot::String BattleAction::get_followup_skill_id() const { return followup_skill_id; }
void BattleAction::set_followup_skill_chance(double p_v) { followup_skill_chance = std::clamp(p_v, 0.0, 1.0); }
double BattleAction::get_followup_skill_chance() const { return followup_skill_chance; }
void BattleAction::set_mimic_target_action(bool p_v) { mimic_target_action = p_v; }
bool BattleAction::get_mimic_target_action() const { return mimic_target_action; }
void BattleAction::set_mimic_previous_action(bool p_v) { mimic_previous_action = p_v; }
bool BattleAction::get_mimic_previous_action() const { return mimic_previous_action; }
void BattleAction::set_exclude_from_mimic(bool p_v) { exclude_from_mimic = p_v; }
bool BattleAction::get_exclude_from_mimic() const { return exclude_from_mimic; }
void BattleAction::set_intimidate_target(bool p_v) { intimidate_target = p_v; }
bool BattleAction::get_intimidate_target() const { return intimidate_target; }
void BattleAction::set_capture_target(bool p_v) { capture_target = p_v; }
bool BattleAction::get_capture_target() const { return capture_target; }
void BattleAction::set_release_captured_skill(bool p_v) { release_captured_skill = p_v; }
bool BattleAction::get_release_captured_skill() const { return release_captured_skill; }
void BattleAction::set_learn_target_skills(bool p_v) { learn_target_skills = p_v; }
bool BattleAction::get_learn_target_skills() const { return learn_target_skills; }
void BattleAction::set_exclude_from_skill_learning(bool p_v) { exclude_from_skill_learning = p_v; }
bool BattleAction::get_exclude_from_skill_learning() const { return exclude_from_skill_learning; }
void BattleAction::set_eat_target(bool p_v) { eat_target = p_v; }
bool BattleAction::get_eat_target() const { return eat_target; }
void BattleAction::set_morph_target_to_item(bool p_v) { morph_target_to_item = p_v; }
bool BattleAction::get_morph_target_to_item() const { return morph_target_to_item; }
void BattleAction::set_drop_rate_modifier(double p_v) { drop_rate_modifier = std::clamp(p_v, -1.0, 100.0); }
double BattleAction::get_drop_rate_modifier() const { return drop_rate_modifier; }
void BattleAction::set_steal_trigger_rate(double p_v) { steal_trigger_rate = std::clamp(p_v, 0.0, 1.0); }
double BattleAction::get_steal_trigger_rate() const { return steal_trigger_rate; }
void BattleAction::set_steal_success_rate_modifier(double p_v) { steal_success_rate_modifier = std::clamp(p_v, -1.0, 100.0); }
double BattleAction::get_steal_success_rate_modifier() const { return steal_success_rate_modifier; }
void BattleAction::set_steal_gold_min(int32_t p_v) {
	steal_gold_min = std::max(0, p_v);
	if (steal_gold_max < steal_gold_min) {
		steal_gold_max = steal_gold_min;
	}
}
int32_t BattleAction::get_steal_gold_min() const { return steal_gold_min; }
void BattleAction::set_steal_gold_max(int32_t p_v) {
	steal_gold_max = std::max(0, p_v);
	if (steal_gold_max < steal_gold_min) {
		steal_gold_min = steal_gold_max;
	}
}
int32_t BattleAction::get_steal_gold_max() const { return steal_gold_max; }
void BattleAction::set_scan_target(bool p_v) { scan_target = p_v; }
bool BattleAction::get_scan_target() const { return scan_target; }

void BattleAction::set_element_ids(const godot::PackedStringArray &p_elements) { element_ids = p_elements; }
godot::PackedStringArray BattleAction::get_element_ids() const { return element_ids; }
void BattleAction::set_invert_element_resistance(bool p_v) { invert_element_resistance = p_v; }
bool BattleAction::get_invert_element_resistance() const { return invert_element_resistance; }
void BattleAction::set_random_element_flag(bool p_v) { random_element_flag = p_v; }
bool BattleAction::get_random_element_flag() const { return random_element_flag; }
void BattleAction::set_ignore_element_resistance_always(bool p_v) { ignore_element_resistance_always = p_v; }
bool BattleAction::get_ignore_element_resistance_always() const { return ignore_element_resistance_always; }
void BattleAction::set_ignore_element_power_bonus(bool p_v) { ignore_element_power_bonus = p_v; }
bool BattleAction::get_ignore_element_power_bonus() const { return ignore_element_power_bonus; }
void BattleAction::set_success_rate_depends_on_element_resistance(bool p_v) { success_rate_depends_on_element_resistance = p_v; }
bool BattleAction::get_success_rate_depends_on_element_resistance() const { return success_rate_depends_on_element_resistance; }
void BattleAction::set_neutralize_resist_element_ids(const godot::PackedStringArray &p_elements) { neutralize_resist_element_ids = p_elements; }
godot::PackedStringArray BattleAction::get_neutralize_resist_element_ids() const { return neutralize_resist_element_ids; }
void BattleAction::set_boost_weakness_element_ids(const godot::PackedStringArray &p_elements) { boost_weakness_element_ids = p_elements; }
godot::PackedStringArray BattleAction::get_boost_weakness_element_ids() const { return boost_weakness_element_ids; }
void BattleAction::set_skill_tags(const godot::PackedStringArray &p_tags) { skill_tags = p_tags; }
godot::PackedStringArray BattleAction::get_skill_tags() const { return skill_tags; }

void BattleAction::set_status_inflicts(const godot::TypedArray<StatusInflictEntry> &p_entries) { status_inflicts = p_entries; }
godot::TypedArray<StatusInflictEntry> BattleAction::get_status_inflicts() const { return status_inflicts; }
void BattleAction::set_critical_status_inflicts(const godot::TypedArray<StatusInflictEntry> &p_entries) { critical_status_inflicts = p_entries; }
godot::TypedArray<StatusInflictEntry> BattleAction::get_critical_status_inflicts() const { return critical_status_inflicts; }
void BattleAction::set_weakness_status_inflicts(const godot::TypedArray<StatusInflictEntry> &p_entries) { weakness_status_inflicts = p_entries; }
godot::TypedArray<StatusInflictEntry> BattleAction::get_weakness_status_inflicts() const { return weakness_status_inflicts; }
void BattleAction::set_item_learn_skill_ids(const godot::PackedStringArray &p_ids) { item_learn_skill_ids = p_ids; }
godot::PackedStringArray BattleAction::get_item_learn_skill_ids() const { return item_learn_skill_ids; }
void BattleAction::set_item_stat_change_entries(const godot::TypedArray<StatGrowthEntry> &p_entries) { item_stat_change_entries = p_entries; }
godot::TypedArray<StatGrowthEntry> BattleAction::get_item_stat_change_entries() const { return item_stat_change_entries; }
void BattleAction::set_used_equipment_id(const godot::String &p_id) { used_equipment_id = p_id.strip_edges(); }
godot::String BattleAction::get_used_equipment_id() const { return used_equipment_id; }
void BattleAction::set_status_removes(const godot::TypedArray<StatusRemoveEntry> &p_entries) { status_removes = p_entries; }
godot::TypedArray<StatusRemoveEntry> BattleAction::get_status_removes() const { return status_removes; }
void BattleAction::set_invalid_if_no_status_removed(bool p_v) { invalid_if_no_status_removed = p_v; }
bool BattleAction::get_invalid_if_no_status_removed() const { return invalid_if_no_status_removed; }

void BattleAction::set_revive_target(bool p_v) { revive_target = p_v; }
bool BattleAction::get_revive_target() const { return revive_target; }
void BattleAction::set_revive_fail_if_alive(bool p_v) { revive_fail_if_alive = p_v; }
bool BattleAction::get_revive_fail_if_alive() const { return revive_fail_if_alive; }
void BattleAction::set_revive_status_inflicts(const godot::TypedArray<StatusInflictEntry> &p_entries) { revive_status_inflicts = p_entries; }
godot::TypedArray<StatusInflictEntry> BattleAction::get_revive_status_inflicts() const { return revive_status_inflicts; }

void BattleAction::set_self_status_inflicts(const godot::TypedArray<StatusInflictEntry> &p_entries) { self_status_inflicts = p_entries; }
godot::TypedArray<StatusInflictEntry> BattleAction::get_self_status_inflicts() const { return self_status_inflicts; }
void BattleAction::set_self_status_removes(const godot::TypedArray<StatusRemoveEntry> &p_entries) { self_status_removes = p_entries; }
godot::TypedArray<StatusRemoveEntry> BattleAction::get_self_status_removes() const { return self_status_removes; }

void BattleAction::set_cooldown_turns(int32_t p_turns) { cooldown_turns = std::max(0, p_turns); }
int32_t BattleAction::get_cooldown_turns() const { return cooldown_turns; }
void BattleAction::set_battle_cooldown(int32_t p_battles) { battle_cooldown = std::clamp(p_battles, 0, 9); }
int32_t BattleAction::get_battle_cooldown() const { return battle_cooldown; }
void BattleAction::set_cooldown_tag(const godot::String &p_tag) { cooldown_tag = p_tag; }
godot::String BattleAction::get_cooldown_tag() const { return cooldown_tag; }

void BattleAction::set_aoe_condition_id(const godot::String &p_id) { aoe_condition_id = p_id; }
godot::String BattleAction::get_aoe_condition_id() const { return aoe_condition_id; }
void BattleAction::set_hit_condition_id(const godot::String &p_id) { hit_condition_id = p_id; }
godot::String BattleAction::get_hit_condition_id() const { return hit_condition_id; }
void BattleAction::set_use_condition_id(const godot::String &p_id) { use_condition_id = p_id; }
godot::String BattleAction::get_use_condition_id() const { return use_condition_id; }
void BattleAction::set_reflect_condition_id(const godot::String &p_id) { reflect_condition_id = p_id; }
godot::String BattleAction::get_reflect_condition_id() const { return reflect_condition_id; }
void BattleAction::set_ignore_element_resist_actor_condition_id(const godot::String &p_id) { ignore_element_resist_actor_condition_id = p_id; }
godot::String BattleAction::get_ignore_element_resist_actor_condition_id() const { return ignore_element_resist_actor_condition_id; }
void BattleAction::set_ignore_element_resist_target_condition_id(const godot::String &p_id) { ignore_element_resist_target_condition_id = p_id; }
godot::String BattleAction::get_ignore_element_resist_target_condition_id() const { return ignore_element_resist_target_condition_id; }
void BattleAction::set_ignore_element_weakness_actor_condition_id(const godot::String &p_id) { ignore_element_weakness_actor_condition_id = p_id; }
godot::String BattleAction::get_ignore_element_weakness_actor_condition_id() const { return ignore_element_weakness_actor_condition_id; }
void BattleAction::set_ignore_element_weakness_target_condition_id(const godot::String &p_id) { ignore_element_weakness_target_condition_id = p_id; }
godot::String BattleAction::get_ignore_element_weakness_target_condition_id() const { return ignore_element_weakness_target_condition_id; }
void BattleAction::set_ignore_status_resist_actor_condition_id(const godot::String &p_id) { ignore_status_resist_actor_condition_id = p_id; }
godot::String BattleAction::get_ignore_status_resist_actor_condition_id() const { return ignore_status_resist_actor_condition_id; }
void BattleAction::set_ignore_status_resist_target_condition_id(const godot::String &p_id) { ignore_status_resist_target_condition_id = p_id; }
godot::String BattleAction::get_ignore_status_resist_target_condition_id() const { return ignore_status_resist_target_condition_id; }
void BattleAction::set_ignore_status_weakness_actor_condition_id(const godot::String &p_id) { ignore_status_weakness_actor_condition_id = p_id; }
godot::String BattleAction::get_ignore_status_weakness_actor_condition_id() const { return ignore_status_weakness_actor_condition_id; }
void BattleAction::set_ignore_status_weakness_target_condition_id(const godot::String &p_id) { ignore_status_weakness_target_condition_id = p_id; }
godot::String BattleAction::get_ignore_status_weakness_target_condition_id() const { return ignore_status_weakness_target_condition_id; }

void BattleAction::set_status_effect_ids(const godot::PackedStringArray &p_ids) { status_effect_ids = p_ids; }
godot::PackedStringArray BattleAction::get_status_effect_ids() const { return status_effect_ids; }
void BattleAction::set_status_effect_chance(double p_chance) { status_effect_chance = std::clamp(p_chance, 0.0, 1.0); }
double BattleAction::get_status_effect_chance() const { return status_effect_chance; }
void BattleAction::set_status_effect_duration_override(int32_t p_turns) { status_effect_duration_override = std::max(0, p_turns); }
int32_t BattleAction::get_status_effect_duration_override() const { return status_effect_duration_override; }

void BattleAction::set_modifier_id(const godot::String &p_id) { modifier_id = p_id; }
godot::String BattleAction::get_modifier_id() const { return modifier_id; }
void BattleAction::set_modifier_name(const godot::String &p_name) { modifier_name = p_name; }
godot::String BattleAction::get_modifier_name() const { return modifier_name; }
void BattleAction::set_modifier_stat(int32_t p_stat) { modifier_stat = p_stat; }
int32_t BattleAction::get_modifier_stat() const { return modifier_stat; }
void BattleAction::set_modifier_multiplier(double p_multiplier) { modifier_multiplier = std::clamp(p_multiplier, 0.1, 5.0); }
double BattleAction::get_modifier_multiplier() const { return modifier_multiplier; }
void BattleAction::set_modifier_flat_bonus(int32_t p_bonus) { modifier_flat_bonus = p_bonus; }
int32_t BattleAction::get_modifier_flat_bonus() const { return modifier_flat_bonus; }
void BattleAction::set_modifier_flat_rate_bonus(double p_bonus) { modifier_flat_rate_bonus = p_bonus; }
double BattleAction::get_modifier_flat_rate_bonus() const { return modifier_flat_rate_bonus; }
void BattleAction::set_modifier_duration(int32_t p_duration) { modifier_duration = std::max(1, p_duration); }
int32_t BattleAction::get_modifier_duration() const { return modifier_duration; }
void BattleAction::set_modifier_chance(double p_chance) { modifier_chance = std::clamp(p_chance, 0.0, 1.0); }
double BattleAction::get_modifier_chance() const { return modifier_chance; }

bool BattleAction::has_modifier() const {
	return !modifier_id.is_empty() && modifier_stat != STAT_TYPE_NONE && modifier_duration > 0;
}

void BattleAction::set_summon_battler_id(const godot::String &p_id) { summon_battler_id = p_id; }
godot::String BattleAction::get_summon_battler_id() const { return summon_battler_id; }
void BattleAction::set_summon_reward_reduction_rate(double p_rate) {
	const double clamped = std::clamp(p_rate, 0.0, 1.0);
	summon_reward_reduction_rate = clamped;
	summon_exp_reduction_rate = clamped;
	summon_gold_reduction_rate = clamped;
}
double BattleAction::get_summon_reward_reduction_rate() const { return summon_exp_reduction_rate; }
void BattleAction::set_summon_exp_reduction_rate(double p_rate) {
	summon_exp_reduction_rate = std::clamp(p_rate, 0.0, 1.0);
	summon_reward_reduction_rate = summon_exp_reduction_rate;
}
double BattleAction::get_summon_exp_reduction_rate() const { return summon_exp_reduction_rate; }
void BattleAction::set_summon_gold_reduction_rate(double p_rate) {
	summon_gold_reduction_rate = std::clamp(p_rate, 0.0, 1.0);
}
double BattleAction::get_summon_gold_reduction_rate() const { return summon_gold_reduction_rate; }
void BattleAction::set_summon_disable_drop(bool p_disable) { summon_disable_drop = p_disable; }
bool BattleAction::get_summon_disable_drop() const { return summon_disable_drop; }
void BattleAction::set_summon_disable_steal(bool p_disable) { summon_disable_steal = p_disable; }
bool BattleAction::get_summon_disable_steal() const { return summon_disable_steal; }
void BattleAction::set_summon_disable_item_morph(bool p_disable) { summon_disable_item_morph = p_disable; }
bool BattleAction::get_summon_disable_item_morph() const { return summon_disable_item_morph; }
void BattleAction::set_transform_battler_id(const godot::String &p_id) { transform_battler_id = p_id; }
godot::String BattleAction::get_transform_battler_id() const { return transform_battler_id; }
void BattleAction::set_transform_hp_mp_mode(int32_t p_mode) { transform_hp_mp_mode = std::clamp(p_mode, 0, 2); }
int32_t BattleAction::get_transform_hp_mp_mode() const { return transform_hp_mp_mode; }
void BattleAction::set_battle_field_status_id(const godot::String &p_id) { battle_field_status_id = p_id.strip_edges(); }
godot::String BattleAction::get_battle_field_status_id() const { return battle_field_status_id; }
void BattleAction::set_react_on_enemy_defeat(bool p_v) { react_on_enemy_defeat = p_v; }
bool BattleAction::get_react_on_enemy_defeat() const { return react_on_enemy_defeat; }
void BattleAction::set_react_on_weakness(bool p_v) { react_on_weakness = p_v; }
bool BattleAction::get_react_on_weakness() const { return react_on_weakness; }
void BattleAction::set_react_on_critical(bool p_v) { react_on_critical = p_v; }
bool BattleAction::get_react_on_critical() const { return react_on_critical; }
void BattleAction::set_use_cutin(bool p_v) { use_cutin = p_v; }
bool BattleAction::get_use_cutin() const { return use_cutin; }
void BattleAction::set_item_slot_index(int32_t p_index) { item_slot_index = p_index; }
int32_t BattleAction::get_item_slot_index() const { return item_slot_index; }

} // namespace hrpg
