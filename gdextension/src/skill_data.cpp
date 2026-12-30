#include "skill_data.h"

#include <algorithm>

namespace hrpg {

void SkillData::_bind_methods() {
	using namespace godot;

#define BIND_INT_RANGE(name, range_hint)                                                 \
	ClassDB::bind_method(D_METHOD("set_" #name, "value"), &SkillData::set_##name);       \
	ClassDB::bind_method(D_METHOD("get_" #name), &SkillData::get_##name);                \
	ADD_PROPERTY(PropertyInfo(Variant::INT, #name, PROPERTY_HINT_RANGE, range_hint), "set_" #name, "get_" #name)

#define BIND_FLOAT_RANGE(name, range_hint)                                               \
	ClassDB::bind_method(D_METHOD("set_" #name, "value"), &SkillData::set_##name);       \
	ClassDB::bind_method(D_METHOD("get_" #name), &SkillData::get_##name);                \
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, #name, PROPERTY_HINT_RANGE, range_hint), "set_" #name, "get_" #name)

#define BIND_BOOL(name)                                                                  \
	ClassDB::bind_method(D_METHOD("set_" #name, "value"), &SkillData::set_##name);       \
	ClassDB::bind_method(D_METHOD("get_" #name), &SkillData::get_##name);                \
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, #name), "set_" #name, "get_" #name)

	ADD_GROUP("Identity", "");
	ClassDB::bind_method(D_METHOD("set_skill_id", "id"), &SkillData::set_skill_id);
	ClassDB::bind_method(D_METHOD("get_skill_id"), &SkillData::get_skill_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "skill_id"), "set_skill_id", "get_skill_id");

	ClassDB::bind_method(D_METHOD("set_display_name", "name"), &SkillData::set_display_name);
	ClassDB::bind_method(D_METHOD("get_display_name"), &SkillData::get_display_name);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "display_name"), "set_display_name", "get_display_name");

	ClassDB::bind_method(D_METHOD("set_description", "description"), &SkillData::set_description);
	ClassDB::bind_method(D_METHOD("get_description"), &SkillData::get_description);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "description", PROPERTY_HINT_MULTILINE_TEXT), "set_description", "get_description");

	ClassDB::bind_method(D_METHOD("set_use_message", "message"), &SkillData::set_use_message);
	ClassDB::bind_method(D_METHOD("get_use_message"), &SkillData::get_use_message);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "use_message"), "set_use_message", "get_use_message");

	BIND_INT_RANGE(price, "0,999999999,1");
	BIND_INT_RANGE(sell_price, "-1,999999999,1");
	BIND_INT_RANGE(price_var_1, "0,999999999,1");
	BIND_INT_RANGE(price_var_2, "0,999999999,1");
	BIND_INT_RANGE(price_var_3, "0,999999999,1");
	BIND_INT_RANGE(price_item_1, "0,999999999,1");
	BIND_INT_RANGE(price_item_2, "0,999999999,1");
	BIND_INT_RANGE(price_item_3, "0,999999999,1");
	BIND_INT_RANGE(sell_price_var_1, "-1,999999999,1");
	BIND_INT_RANGE(sell_price_var_2, "-1,999999999,1");
	BIND_INT_RANGE(sell_price_var_3, "-1,999999999,1");
	BIND_INT_RANGE(sell_price_item_1, "-1,999999999,1");
	BIND_INT_RANGE(sell_price_item_2, "-1,999999999,1");
	BIND_INT_RANGE(sell_price_item_3, "-1,999999999,1");
	ClassDB::bind_method(D_METHOD("get_price_for_currency", "currency_type"), &SkillData::get_price_for_currency);
	ClassDB::bind_method(D_METHOD("get_sell_price_for_currency", "currency_type"), &SkillData::get_sell_price_for_currency);
	BIND_INT_RANGE(max_possession_count, "0,999999,1");
	ClassDB::bind_method(D_METHOD("set_max_possession_tag", "tag"), &SkillData::set_max_possession_tag);
	ClassDB::bind_method(D_METHOD("get_max_possession_tag"), &SkillData::get_max_possession_tag);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "max_possession_tag"), "set_max_possession_tag", "get_max_possession_tag");
	ClassDB::bind_method(D_METHOD("set_transform_after_use_mode", "mode"), &SkillData::set_transform_after_use_mode);
	ClassDB::bind_method(D_METHOD("get_transform_after_use_mode"), &SkillData::get_transform_after_use_mode);
	ADD_PROPERTY(
			PropertyInfo(Variant::INT, "transform_after_use_mode", PROPERTY_HINT_ENUM, "None:0,ItemSkill:1,Equipment:2,Disappear:3"),
			"set_transform_after_use_mode",
			"get_transform_after_use_mode");
	ClassDB::bind_method(D_METHOD("set_transform_after_use_id", "id"), &SkillData::set_transform_after_use_id);
	ClassDB::bind_method(D_METHOD("get_transform_after_use_id"), &SkillData::get_transform_after_use_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "transform_after_use_id"), "set_transform_after_use_id", "get_transform_after_use_id");
	ClassDB::bind_method(D_METHOD("set_learn_skill_ids", "ids"), &SkillData::set_learn_skill_ids);
	ClassDB::bind_method(D_METHOD("get_learn_skill_ids"), &SkillData::get_learn_skill_ids);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "learn_skill_ids"), "set_learn_skill_ids", "get_learn_skill_ids");
	const String growth_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":StatGrowthEntry";
	ClassDB::bind_method(D_METHOD("set_stat_change_entries", "entries"), &SkillData::set_stat_change_entries);
	ClassDB::bind_method(D_METHOD("get_stat_change_entries"), &SkillData::get_stat_change_entries);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "stat_change_entries", PROPERTY_HINT_ARRAY_TYPE, growth_hint), "set_stat_change_entries", "get_stat_change_entries");
	BIND_INT_RANGE(icon_set_id, "-1,999999,1");
	BIND_INT_RANGE(icon_pattern_index, "0,999999,1");

	ADD_GROUP("Behavior & Scope", "");
	ClassDB::bind_method(D_METHOD("set_action_type", "type"), &SkillData::set_action_type);
	ClassDB::bind_method(D_METHOD("get_action_type"), &SkillData::get_action_type);
	ADD_PROPERTY(
			PropertyInfo(
					Variant::INT,
					"action_type",
					PROPERTY_HINT_ENUM,
					"Attack:0,PhysicalSkill:1,MagicSkill:2,Heal:3,Guard:4,Wait:5,BuffDebuff:6,Item:7,Passive:8"),
			"set_action_type",
			"get_action_type");

	ClassDB::bind_method(D_METHOD("set_damage_type", "type"), &SkillData::set_damage_type);
	ClassDB::bind_method(D_METHOD("get_damage_type"), &SkillData::get_damage_type);
	ADD_PROPERTY(
			PropertyInfo(
					Variant::INT,
					"damage_type",
					PROPERTY_HINT_ENUM,
					"Other:0,Physical:1,Magic:2"),
			"set_damage_type",
			"get_damage_type");

	ClassDB::bind_method(D_METHOD("set_target_scope", "scope"), &SkillData::set_target_scope);
	ClassDB::bind_method(D_METHOD("get_target_scope"), &SkillData::get_target_scope);
	ADD_PROPERTY(
			PropertyInfo(
					Variant::INT,
					"target_scope",
					PROPERTY_HINT_ENUM,
					"SingleEnemy:0,AllEnemies:1,SingleAlly:2,AllAllies:3,Self:4,RandomAlly:5,SingleAllyExceptSelf:6,AllAlliesExceptSelf:7,RandomEnemy:8,AllBoth:9,RandomBoth:10,AllBothExceptSelf:11,SelfAndSingleEnemy:12,SelfAndAllEnemies:13"),
			"set_target_scope",
			"get_target_scope");

	const String stat_ref_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":StatReferenceEntry";
	ADD_GROUP("Stat References", "");
	ClassDB::bind_method(D_METHOD("set_attack_stat_refs", "entries"), &SkillData::set_attack_stat_refs);
	ClassDB::bind_method(D_METHOD("get_attack_stat_refs"), &SkillData::get_attack_stat_refs);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "attack_stat_refs", PROPERTY_HINT_ARRAY_TYPE, stat_ref_hint), "set_attack_stat_refs", "get_attack_stat_refs");

	ClassDB::bind_method(D_METHOD("set_defense_stat_refs", "entries"), &SkillData::set_defense_stat_refs);
	ClassDB::bind_method(D_METHOD("get_defense_stat_refs"), &SkillData::get_defense_stat_refs);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "defense_stat_refs", PROPERTY_HINT_ARRAY_TYPE, stat_ref_hint), "set_defense_stat_refs", "get_defense_stat_refs");

	ADD_GROUP("HP Power", "");
	BIND_FLOAT_RANGE(attack_power_multiplier, "0.0,20.0,0.05");
	BIND_FLOAT_RANGE(defense_power_multiplier, "0.0,10.0,0.05");
	BIND_INT_RANGE(base_power, "0,99999,1");
	BIND_FLOAT_RANGE(current_hp_power_rate, "0.0,5.0,0.01");
	BIND_FLOAT_RANGE(max_hp_power_rate, "0.0,5.0,0.01");
	BIND_FLOAT_RANGE(hp_damage_consumed_hp_multiplier, "0.0,100.0,0.05");
	BIND_FLOAT_RANGE(hp_damage_consumed_mp_multiplier, "0.0,100.0,0.05");
	BIND_FLOAT_RANGE(hp_damage_consumed_tp_multiplier, "0.0,100.0,0.05");
	BIND_FLOAT_RANGE(hp_damage_consumed_gold_multiplier, "0.0,100.0,0.05");
	BIND_FLOAT_RANGE(hp_damage_consumed_var_multiplier, "0.0,100.0,0.05");
	ClassDB::bind_method(D_METHOD("set_hp_effective_condition_id", "id"), &SkillData::set_hp_effective_condition_id);
	ClassDB::bind_method(D_METHOD("get_hp_effective_condition_id"), &SkillData::get_hp_effective_condition_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "hp_effective_condition_id"), "set_hp_effective_condition_id", "get_hp_effective_condition_id");
	BIND_FLOAT_RANGE(hp_effective_multiplier, "0.0,20.0,0.05");
	BIND_INT_RANGE(hp_max_damage, "0,9999999,1");
	BIND_FLOAT_RANGE(hp_damage_variance, "0.0,1.0,0.01");
	ClassDB::bind_method(D_METHOD("set_hp_damage_script", "script"), &SkillData::set_hp_damage_script);
	ClassDB::bind_method(D_METHOD("get_hp_damage_script"), &SkillData::get_hp_damage_script);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "hp_damage_script"), "set_hp_damage_script", "get_hp_damage_script");

	ADD_GROUP("MP Power", "");
	BIND_FLOAT_RANGE(mp_attack_power_multiplier, "0.0,20.0,0.05");
	BIND_FLOAT_RANGE(mp_defense_power_multiplier, "0.0,10.0,0.05");
	BIND_INT_RANGE(mp_base_power, "0,99999,1");
	BIND_FLOAT_RANGE(current_mp_power_rate, "0.0,5.0,0.01");
	BIND_FLOAT_RANGE(max_mp_power_rate, "0.0,5.0,0.01");
	BIND_FLOAT_RANGE(mp_damage_consumed_hp_multiplier, "0.0,100.0,0.05");
	BIND_FLOAT_RANGE(mp_damage_consumed_mp_multiplier, "0.0,100.0,0.05");
	BIND_FLOAT_RANGE(mp_damage_consumed_tp_multiplier, "0.0,100.0,0.05");
	BIND_FLOAT_RANGE(mp_damage_consumed_gold_multiplier, "0.0,100.0,0.05");
	BIND_FLOAT_RANGE(mp_damage_consumed_var_multiplier, "0.0,100.0,0.05");
	ClassDB::bind_method(D_METHOD("set_mp_effective_condition_id", "id"), &SkillData::set_mp_effective_condition_id);
	ClassDB::bind_method(D_METHOD("get_mp_effective_condition_id"), &SkillData::get_mp_effective_condition_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "mp_effective_condition_id"), "set_mp_effective_condition_id", "get_mp_effective_condition_id");
	BIND_FLOAT_RANGE(mp_effective_multiplier, "0.0,20.0,0.05");
	BIND_INT_RANGE(mp_max_damage, "0,9999999,1");
	BIND_FLOAT_RANGE(mp_damage_variance, "0.0,1.0,0.01");
	ClassDB::bind_method(D_METHOD("set_mp_damage_script", "script"), &SkillData::set_mp_damage_script);
	ClassDB::bind_method(D_METHOD("get_mp_damage_script"), &SkillData::get_mp_damage_script);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "mp_damage_script"), "set_mp_damage_script", "get_mp_damage_script");

	ADD_GROUP("TP Power", "");
	BIND_FLOAT_RANGE(tp_attack_power_multiplier, "0.0,20.0,0.05");
	BIND_FLOAT_RANGE(tp_defense_power_multiplier, "0.0,10.0,0.05");
	BIND_INT_RANGE(tp_base_power, "0,9999,1");
	BIND_FLOAT_RANGE(current_tp_power_rate, "0.0,5.0,0.01");
	BIND_FLOAT_RANGE(max_tp_power_rate, "0.0,5.0,0.01");
	BIND_FLOAT_RANGE(tp_damage_consumed_hp_multiplier, "0.0,100.0,0.05");
	BIND_FLOAT_RANGE(tp_damage_consumed_mp_multiplier, "0.0,100.0,0.05");
	BIND_FLOAT_RANGE(tp_damage_consumed_tp_multiplier, "0.0,100.0,0.05");
	BIND_FLOAT_RANGE(tp_damage_consumed_gold_multiplier, "0.0,100.0,0.05");
	BIND_FLOAT_RANGE(tp_damage_consumed_var_multiplier, "0.0,100.0,0.05");
	ClassDB::bind_method(D_METHOD("set_tp_effective_condition_id", "id"), &SkillData::set_tp_effective_condition_id);
	ClassDB::bind_method(D_METHOD("get_tp_effective_condition_id"), &SkillData::get_tp_effective_condition_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "tp_effective_condition_id"), "set_tp_effective_condition_id", "get_tp_effective_condition_id");
	BIND_FLOAT_RANGE(tp_effective_multiplier, "0.0,20.0,0.05");
	BIND_FLOAT_RANGE(tp_max_damage, "0.0,99999.0,0.1");
	BIND_FLOAT_RANGE(tp_damage_variance, "0.0,1.0,0.01");
	ClassDB::bind_method(D_METHOD("set_tp_damage_script", "script"), &SkillData::set_tp_damage_script);
	ClassDB::bind_method(D_METHOD("get_tp_damage_script"), &SkillData::get_tp_damage_script);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "tp_damage_script"), "set_tp_damage_script", "get_tp_damage_script");

	ADD_GROUP("Cost & TP Gain", "");
	ClassDB::bind_method(D_METHOD("set_cost_reduction_tags", "tags"), &SkillData::set_cost_reduction_tags);
	ClassDB::bind_method(D_METHOD("get_cost_reduction_tags"), &SkillData::get_cost_reduction_tags);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "cost_reduction_tags"), "set_cost_reduction_tags", "get_cost_reduction_tags");
	BIND_BOOL(ignore_hp_cost_rate);
	BIND_BOOL(ignore_mp_cost_rate);
	BIND_BOOL(ignore_tp_cost_rate);
	BIND_INT_RANGE(mp_cost, "0,9999,1");
	BIND_FLOAT_RANGE(mp_cost_current_rate, "0.0,1.0,0.01");
	BIND_FLOAT_RANGE(mp_cost_max_rate, "0.0,1.0,0.01");
	BIND_INT_RANGE(mp_cost_min, "0,9999,1");
	BIND_INT_RANGE(mp_cost_max, "0,9999,1");
	BIND_FLOAT_RANGE(tp_cost, "0.0,9999.0,0.1");
	BIND_FLOAT_RANGE(tp_cost_current_rate, "0.0,1.0,0.01");
	BIND_FLOAT_RANGE(tp_cost_max_rate, "0.0,1.0,0.01");
	BIND_FLOAT_RANGE(tp_cost_min, "0.0,9999.0,0.1");
	BIND_FLOAT_RANGE(tp_cost_max, "0.0,9999.0,0.1");
	ClassDB::bind_method(D_METHOD("set_var_cost_key", "key"), &SkillData::set_var_cost_key);
	ClassDB::bind_method(D_METHOD("get_var_cost_key"), &SkillData::get_var_cost_key);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "var_cost_key"), "set_var_cost_key", "get_var_cost_key");
	BIND_INT_RANGE(var_cost, "0,999999999999,1");
	BIND_FLOAT_RANGE(var_cost_rate, "0.0,1.0,0.01");
	BIND_INT_RANGE(var_cost_min, "0,999999999999,1");
	BIND_INT_RANGE(var_cost_max, "0,999999999999,1");
	BIND_FLOAT_RANGE(tp_gain, "0.0,999.0,0.1");

	// 旧互換プロパティ（既存 .tres の読み込み互換のみ維持・再保存時は出力しない）
	ClassDB::bind_method(D_METHOD("set_power_multiplier", "multiplier"), &SkillData::set_power_multiplier);
	ClassDB::bind_method(D_METHOD("get_power_multiplier"), &SkillData::get_power_multiplier);
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "power_multiplier", PROPERTY_HINT_NONE, "", PROPERTY_USAGE_NONE), "set_power_multiplier", "get_power_multiplier");
	ClassDB::bind_method(D_METHOD("set_physical_power_multiplier", "multiplier"), &SkillData::set_physical_power_multiplier);
	ClassDB::bind_method(D_METHOD("get_physical_power_multiplier"), &SkillData::get_physical_power_multiplier);
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "physical_power_multiplier", PROPERTY_HINT_NONE, "", PROPERTY_USAGE_NONE), "set_physical_power_multiplier", "get_physical_power_multiplier");
	ClassDB::bind_method(D_METHOD("set_magic_power_multiplier", "multiplier"), &SkillData::set_magic_power_multiplier);
	ClassDB::bind_method(D_METHOD("get_magic_power_multiplier"), &SkillData::get_magic_power_multiplier);
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "magic_power_multiplier", PROPERTY_HINT_NONE, "", PROPERTY_USAGE_NONE), "set_magic_power_multiplier", "get_magic_power_multiplier");
	ClassDB::bind_method(D_METHOD("set_defense_ignore_rate", "rate"), &SkillData::set_defense_ignore_rate);
	ClassDB::bind_method(D_METHOD("get_defense_ignore_rate"), &SkillData::get_defense_ignore_rate);
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "defense_ignore_rate", PROPERTY_HINT_NONE, "", PROPERTY_USAGE_NONE), "set_defense_ignore_rate", "get_defense_ignore_rate");
	ClassDB::bind_method(D_METHOD("set_magic_defense_ignore_rate", "rate"), &SkillData::set_magic_defense_ignore_rate);
	ClassDB::bind_method(D_METHOD("get_magic_defense_ignore_rate"), &SkillData::get_magic_defense_ignore_rate);
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "magic_defense_ignore_rate", PROPERTY_HINT_NONE, "", PROPERTY_USAGE_NONE), "set_magic_defense_ignore_rate", "get_magic_defense_ignore_rate");

	ADD_GROUP("HP / Item / Gold Cost & Overheal / Drain / Metal", "");
	BIND_INT_RANGE(hp_cost, "0,999999,1");
	BIND_FLOAT_RANGE(hp_cost_current_rate, "0.0,1.0,0.01");
	BIND_FLOAT_RANGE(hp_cost_max_rate, "0.0,1.0,0.01");
	BIND_INT_RANGE(hp_cost_min, "0,999999,1");
	BIND_INT_RANGE(hp_cost_max, "0,999999,1");
	const String item_cost_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":ItemCostEntry";
	ClassDB::bind_method(D_METHOD("set_item_costs", "entries"), &SkillData::set_item_costs);
	ClassDB::bind_method(D_METHOD("get_item_costs"), &SkillData::get_item_costs);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "item_costs", PROPERTY_HINT_ARRAY_TYPE, item_cost_hint), "set_item_costs", "get_item_costs");
	BIND_INT_RANGE(gold_cost, "0,99999999,1");
	BIND_FLOAT_RANGE(gold_cost_rate, "0.0,1.0,0.01");
	BIND_INT_RANGE(gold_cost_min, "0,99999999,1");
	BIND_INT_RANGE(gold_cost_max, "0,99999999,1");

	BIND_INT_RANGE(metal_bonus_hp_damage, "-9999,9999,1");
	BIND_INT_RANGE(metal_bonus_mp_damage, "-9999,9999,1");
	BIND_FLOAT_RANGE(metal_bonus_tp_damage, "-9999.0,9999.0,0.1");
	BIND_FLOAT_RANGE(hp_damage_drain_rate, "-10.0,10.0,0.01");
	BIND_FLOAT_RANGE(mp_damage_drain_rate, "-10.0,10.0,0.01");
	BIND_FLOAT_RANGE(tp_damage_drain_rate, "-10.0,10.0,0.01");
	BIND_BOOL(allow_overheal_hp);
	BIND_BOOL(allow_overheal_mp);
	BIND_BOOL(allow_overheal_tp);

	ADD_GROUP("Accuracy, Critical & Activations", "");
	BIND_FLOAT_RANGE(success_rate, "0.0,2.0,0.01");
	BIND_BOOL(affected_by_hit_rate);
	BIND_BOOL(can_critical);
	BIND_FLOAT_RANGE(skill_critical_rate, "0.0,1.0,0.01");
	BIND_BOOL(ignore_evasion);
	BIND_BOOL(ignore_guard);
	BIND_BOOL(ignore_guard_state);
	BIND_BOOL(ignore_self_status_resistance);
	BIND_BOOL(exclude_from_jammer);
	ClassDB::bind_method(D_METHOD("set_damage_rate_override", "mode"), &SkillData::set_damage_rate_override);
	ClassDB::bind_method(D_METHOD("get_damage_rate_override"), &SkillData::get_damage_rate_override);
	ADD_PROPERTY(
			PropertyInfo(Variant::INT, "damage_rate_override", PROPERTY_HINT_ENUM, "None:0,Physical:1,Magic:2,Heal:3,Item:4"),
			"set_damage_rate_override",
			"get_damage_rate_override");
	BIND_BOOL(usable_on_map);
	BIND_BOOL(usable_in_battle);
	BIND_BOOL(usable_in_test_only);
	ClassDB::bind_method(D_METHOD("set_display_condition_id", "id"), &SkillData::set_display_condition_id);
	ClassDB::bind_method(D_METHOD("get_display_condition_id"), &SkillData::get_display_condition_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "display_condition_id"), "set_display_condition_id", "get_display_condition_id");

	ADD_GROUP("Animations", "");
	const String anim_entry_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":SkillAnimationEntry";
	ClassDB::bind_method(D_METHOD("set_animations", "entries"), &SkillData::set_animations);
	ClassDB::bind_method(D_METHOD("get_animations"), &SkillData::get_animations);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "animations", PROPERTY_HINT_ARRAY_TYPE, anim_entry_hint), "set_animations", "get_animations");
	ClassDB::bind_method(D_METHOD("set_cast_actor_animations", "entries"), &SkillData::set_cast_actor_animations);
	ClassDB::bind_method(D_METHOD("get_cast_actor_animations"), &SkillData::get_cast_actor_animations);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "cast_actor_animations", PROPERTY_HINT_ARRAY_TYPE, anim_entry_hint), "set_cast_actor_animations", "get_cast_actor_animations");
	ClassDB::bind_method(D_METHOD("set_cast_target_animations", "entries"), &SkillData::set_cast_target_animations);
	ClassDB::bind_method(D_METHOD("get_cast_target_animations"), &SkillData::get_cast_target_animations);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "cast_target_animations", PROPERTY_HINT_ARRAY_TYPE, anim_entry_hint), "set_cast_target_animations", "get_cast_target_animations");

	ADD_GROUP("Reserved, Rewards, Escape & Followup", "");
	ClassDB::bind_method(D_METHOD("set_reserved_skill_id", "id"), &SkillData::set_reserved_skill_id);
	ClassDB::bind_method(D_METHOD("get_reserved_skill_id"), &SkillData::get_reserved_skill_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "reserved_skill_id"), "set_reserved_skill_id", "get_reserved_skill_id");
	BIND_INT_RANGE(reserved_skill_turns, "0,99,1");
	BIND_FLOAT_RANGE(exp_gain_rate_modifier, "-1.0,100.0,0.01");
	BIND_FLOAT_RANGE(gold_gain_rate_modifier, "-1.0,100.0,0.01");
	BIND_BOOL(is_escape_skill);
	BIND_BOOL(is_map_teleport_skill);
	BIND_BOOL(is_map_escape_skill);
	BIND_BOOL(forbid_auto_command);
	BIND_FLOAT_RANGE(encounter_rate_modifier, "-10.0,1.0,0.01");
	BIND_INT_RANGE(encounter_rate_modifier_steps, "0,9999,1");
	BIND_BOOL(clear_actor_remaining_actions);
	ClassDB::bind_method(D_METHOD("set_followup_skill_id", "id"), &SkillData::set_followup_skill_id);
	ClassDB::bind_method(D_METHOD("get_followup_skill_id"), &SkillData::get_followup_skill_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "followup_skill_id"), "set_followup_skill_id", "get_followup_skill_id");
	BIND_FLOAT_RANGE(followup_skill_chance, "0.0,1.0,0.01");

	ADD_GROUP("Special Actions & Loot", "");
	BIND_BOOL(mimic_target_action);
	BIND_BOOL(mimic_previous_action);
	BIND_BOOL(exclude_from_mimic);
	BIND_BOOL(intimidate_target);
	BIND_BOOL(capture_target);
	BIND_BOOL(release_captured_skill);
	BIND_BOOL(learn_target_skills);
	BIND_BOOL(exclude_from_skill_learning);
	BIND_BOOL(eat_target);
	BIND_BOOL(morph_target_to_item);
	BIND_FLOAT_RANGE(drop_rate_modifier, "-1.0,100.0,0.01");
	BIND_FLOAT_RANGE(steal_trigger_rate, "0.0,1.0,0.01");
	BIND_FLOAT_RANGE(steal_success_rate_modifier, "-1.0,100.0,0.01");
	BIND_INT_RANGE(steal_gold_min, "0,99999999,1");
	BIND_INT_RANGE(steal_gold_max, "0,99999999,1");
	BIND_BOOL(scan_target);

	ADD_GROUP("Cover", "");
	ClassDB::bind_method(D_METHOD("set_cover_type", "type"), &SkillData::set_cover_type);
	ClassDB::bind_method(D_METHOD("get_cover_type"), &SkillData::get_cover_type);
	ADD_PROPERTY(
			PropertyInfo(
					Variant::INT,
					"cover_type",
					PROPERTY_HINT_ENUM,
					"None:0,SelfCoversSingleAlly:1,SelfCoversAllAllies:2,SingleAllyCoversSelf:3,SingleAllyCoversOtherAllies:4,SingleEnemyCoversSelf:5,SingleEnemyCoversAllAllies:6"),
			"set_cover_type",
			"get_cover_type");
	BIND_INT_RANGE(cover_turns, "1,99,1");
	ClassDB::bind_method(D_METHOD("set_cover_hp_condition_id", "id"), &SkillData::set_cover_hp_condition_id);
	ClassDB::bind_method(D_METHOD("get_cover_hp_condition_id"), &SkillData::get_cover_hp_condition_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "cover_hp_condition_id"), "set_cover_hp_condition_id", "get_cover_hp_condition_id");
	BIND_FLOAT_RANGE(cover_min_hp_rate, "0.0,1.0,0.01");
	BIND_INT_RANGE(cover_damage_reduction, "0,999999,1");
	BIND_BOOL(ignore_target_cover);
	BIND_INT_RANGE(min_activations, "1,20,1");
	BIND_INT_RANGE(max_activations, "1,20,1");
	ClassDB::bind_method(D_METHOD("set_extra_activation_skill_type", "type"), &SkillData::set_extra_activation_skill_type);
	ClassDB::bind_method(D_METHOD("get_extra_activation_skill_type"), &SkillData::get_extra_activation_skill_type);
	ADD_PROPERTY(
			PropertyInfo(Variant::INT, "extra_activation_skill_type", PROPERTY_HINT_ENUM, "None:0,SkillType1:1,SkillType2:2,SkillType3:3"),
			"set_extra_activation_skill_type",
			"get_extra_activation_skill_type");
	BIND_BOOL(affected_by_weapon);
	BIND_BOOL(repeat_by_weapon_count);
	BIND_INT_RANGE(action_priority, "-999,999,1");

	ADD_GROUP("Cooldown", "");
	BIND_INT_RANGE(cooldown_turns, "0,99,1");
	BIND_INT_RANGE(initial_cooldown_turns, "0,99,1");
	BIND_INT_RANGE(battle_cooldown, "0,9,1");
	ClassDB::bind_method(D_METHOD("set_cooldown_tag", "tag"), &SkillData::set_cooldown_tag);
	ClassDB::bind_method(D_METHOD("get_cooldown_tag"), &SkillData::get_cooldown_tag);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "cooldown_tag"), "set_cooldown_tag", "get_cooldown_tag");

	ADD_GROUP("Skill Slot & CP", "");
	ClassDB::bind_method(D_METHOD("set_no_skill_slot_required", "required"), &SkillData::set_no_skill_slot_required);
	ClassDB::bind_method(D_METHOD("get_no_skill_slot_required"), &SkillData::get_no_skill_slot_required);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "no_skill_slot_required"), "set_no_skill_slot_required", "get_no_skill_slot_required");

	ClassDB::bind_method(D_METHOD("set_required_cp", "cp"), &SkillData::set_required_cp);
	ClassDB::bind_method(D_METHOD("get_required_cp"), &SkillData::get_required_cp);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "required_cp", PROPERTY_HINT_RANGE, "0,99999,1"), "set_required_cp", "get_required_cp");

	ClassDB::bind_method(D_METHOD("set_skill_slot_forbid_tags", "tags"), &SkillData::set_skill_slot_forbid_tags);
	ClassDB::bind_method(D_METHOD("get_skill_slot_forbid_tags"), &SkillData::get_skill_slot_forbid_tags);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "skill_slot_forbid_tags"), "set_skill_slot_forbid_tags", "get_skill_slot_forbid_tags");

	ADD_GROUP("Generic Conditions", "");
#define BIND_COND_STR(name)                                                              \
	ClassDB::bind_method(D_METHOD("set_" #name, "id"), &SkillData::set_##name);          \
	ClassDB::bind_method(D_METHOD("get_" #name), &SkillData::get_##name);                \
	ADD_PROPERTY(PropertyInfo(Variant::STRING, #name), "set_" #name, "get_" #name)
	BIND_COND_STR(aoe_condition_id);
	BIND_COND_STR(hit_condition_id);
	BIND_COND_STR(use_condition_id);
	BIND_COND_STR(reflect_condition_id);
	BIND_COND_STR(ignore_element_resist_actor_condition_id);
	BIND_COND_STR(ignore_element_resist_target_condition_id);
	BIND_COND_STR(ignore_element_weakness_actor_condition_id);
	BIND_COND_STR(ignore_element_weakness_target_condition_id);
	BIND_COND_STR(ignore_status_resist_actor_condition_id);
	BIND_COND_STR(ignore_status_resist_target_condition_id);
	BIND_COND_STR(ignore_status_weakness_actor_condition_id);
	BIND_COND_STR(ignore_status_weakness_target_condition_id);
	BIND_COND_STR(passive_condition_id);
	const String req_job_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":JobRequirementEntry";
	ClassDB::bind_method(D_METHOD("set_required_jobs_for_passive", "reqs"), &SkillData::set_required_jobs_for_passive);
	ClassDB::bind_method(D_METHOD("get_required_jobs_for_passive"), &SkillData::get_required_jobs_for_passive);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "required_jobs_for_passive", PROPERTY_HINT_ARRAY_TYPE, req_job_hint), "set_required_jobs_for_passive", "get_required_jobs_for_passive");

	ClassDB::bind_method(D_METHOD("set_reset_on_new_game_plus", "reset"), &SkillData::set_reset_on_new_game_plus);
	ClassDB::bind_method(D_METHOD("get_reset_on_new_game_plus"), &SkillData::get_reset_on_new_game_plus);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "reset_on_new_game_plus"), "set_reset_on_new_game_plus", "get_reset_on_new_game_plus");
#undef BIND_COND_STR

	// パッシブスキル専用ステータス変化（状態異常と同一の StatModifierProfile 定義を参照）
	ADD_GROUP("Passive Status Changes", "");
	BIND_INT_RANGE(effect_priority, "-9999,9999,1");
	BIND_BOOL(is_hidden);
	ClassDB::bind_method(D_METHOD("set_stat_changes", "profile"), &SkillData::set_stat_changes);
	ClassDB::bind_method(D_METHOD("get_stat_changes"), &SkillData::get_stat_changes);
	ADD_PROPERTY(
			PropertyInfo(Variant::OBJECT, "stat_changes", PROPERTY_HINT_RESOURCE_TYPE, "StatModifierProfile"),
			"set_stat_changes",
			"get_stat_changes");
	ClassDB::bind_method(D_METHOD("set_jammers", "entries"), &SkillData::set_jammers);
	ClassDB::bind_method(D_METHOD("get_jammers"), &SkillData::get_jammers);
	const String jammer_array_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":JammerEntry";
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "jammers", PROPERTY_HINT_ARRAY_TYPE, jammer_array_hint), "set_jammers", "get_jammers");
	ClassDB::bind_method(D_METHOD("is_passive"), &SkillData::is_passive);

	ADD_GROUP("Common Events", "");
	ClassDB::bind_method(D_METHOD("set_map_common_event_id", "id"), &SkillData::set_map_common_event_id);
	ClassDB::bind_method(D_METHOD("get_map_common_event_id"), &SkillData::get_map_common_event_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "map_common_event_id"), "set_map_common_event_id", "get_map_common_event_id");

	ClassDB::bind_method(D_METHOD("set_battle_pre_common_event_id", "id"), &SkillData::set_battle_pre_common_event_id);
	ClassDB::bind_method(D_METHOD("get_battle_pre_common_event_id"), &SkillData::get_battle_pre_common_event_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "battle_pre_common_event_id"), "set_battle_pre_common_event_id", "get_battle_pre_common_event_id");

	ClassDB::bind_method(D_METHOD("set_battle_post_common_event_id", "id"), &SkillData::set_battle_post_common_event_id);
	ClassDB::bind_method(D_METHOD("get_battle_post_common_event_id"), &SkillData::get_battle_post_common_event_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "battle_post_common_event_id"), "set_battle_post_common_event_id", "get_battle_post_common_event_id");

	ADD_GROUP("Battle Field & Re-Action", "");
	ClassDB::bind_method(D_METHOD("set_battle_field_status_id", "id"), &SkillData::set_battle_field_status_id);
	ClassDB::bind_method(D_METHOD("get_battle_field_status_id"), &SkillData::get_battle_field_status_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "battle_field_status_id"), "set_battle_field_status_id", "get_battle_field_status_id");
	BIND_BOOL(react_on_enemy_defeat);
	BIND_BOOL(react_on_weakness);
	BIND_BOOL(react_on_critical);
	BIND_BOOL(use_cutin);

	ADD_GROUP("Elements & Tags", "");
	ClassDB::bind_method(D_METHOD("set_element_ids", "elements"), &SkillData::set_element_ids);
	ClassDB::bind_method(D_METHOD("get_element_ids"), &SkillData::get_element_ids);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "element_ids"), "set_element_ids", "get_element_ids");
	BIND_BOOL(invert_element_resistance);
	BIND_BOOL(random_element_flag);
	BIND_BOOL(ignore_element_resistance_always);
	BIND_BOOL(ignore_element_power_bonus);
	BIND_BOOL(success_rate_depends_on_element_resistance);
	ClassDB::bind_method(D_METHOD("set_neutralize_resist_element_ids", "elements"), &SkillData::set_neutralize_resist_element_ids);
	ClassDB::bind_method(D_METHOD("get_neutralize_resist_element_ids"), &SkillData::get_neutralize_resist_element_ids);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "neutralize_resist_element_ids"), "set_neutralize_resist_element_ids", "get_neutralize_resist_element_ids");
	ClassDB::bind_method(D_METHOD("set_boost_weakness_element_ids", "elements"), &SkillData::set_boost_weakness_element_ids);
	ClassDB::bind_method(D_METHOD("get_boost_weakness_element_ids"), &SkillData::get_boost_weakness_element_ids);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "boost_weakness_element_ids"), "set_boost_weakness_element_ids", "get_boost_weakness_element_ids");

	ClassDB::bind_method(D_METHOD("set_skill_tags", "tags"), &SkillData::set_skill_tags);
	ClassDB::bind_method(D_METHOD("get_skill_tags"), &SkillData::get_skill_tags);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "skill_tags"), "set_skill_tags", "get_skill_tags");

	const String inflict_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":StatusInflictEntry";
	const String remove_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":StatusRemoveEntry";

	ADD_GROUP("Status Effects & Revive", "");
	ClassDB::bind_method(D_METHOD("set_status_inflicts", "entries"), &SkillData::set_status_inflicts);
	ClassDB::bind_method(D_METHOD("get_status_inflicts"), &SkillData::get_status_inflicts);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "status_inflicts", PROPERTY_HINT_ARRAY_TYPE, inflict_hint), "set_status_inflicts", "get_status_inflicts");

	ClassDB::bind_method(D_METHOD("set_critical_status_inflicts", "entries"), &SkillData::set_critical_status_inflicts);
	ClassDB::bind_method(D_METHOD("get_critical_status_inflicts"), &SkillData::get_critical_status_inflicts);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "critical_status_inflicts", PROPERTY_HINT_ARRAY_TYPE, inflict_hint), "set_critical_status_inflicts", "get_critical_status_inflicts");

	ClassDB::bind_method(D_METHOD("set_weakness_status_inflicts", "entries"), &SkillData::set_weakness_status_inflicts);
	ClassDB::bind_method(D_METHOD("get_weakness_status_inflicts"), &SkillData::get_weakness_status_inflicts);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "weakness_status_inflicts", PROPERTY_HINT_ARRAY_TYPE, inflict_hint), "set_weakness_status_inflicts", "get_weakness_status_inflicts");

	ClassDB::bind_method(D_METHOD("set_status_removes", "entries"), &SkillData::set_status_removes);
	ClassDB::bind_method(D_METHOD("get_status_removes"), &SkillData::get_status_removes);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "status_removes", PROPERTY_HINT_ARRAY_TYPE, remove_hint), "set_status_removes", "get_status_removes");

	BIND_BOOL(invalid_if_no_status_removed);
	BIND_BOOL(revive_target);
	BIND_BOOL(revive_fail_if_alive);

	ClassDB::bind_method(D_METHOD("set_revive_status_inflicts", "entries"), &SkillData::set_revive_status_inflicts);
	ClassDB::bind_method(D_METHOD("get_revive_status_inflicts"), &SkillData::get_revive_status_inflicts);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "revive_status_inflicts", PROPERTY_HINT_ARRAY_TYPE, inflict_hint), "set_revive_status_inflicts", "get_revive_status_inflicts");

	ClassDB::bind_method(D_METHOD("set_self_status_inflicts", "entries"), &SkillData::set_self_status_inflicts);
	ClassDB::bind_method(D_METHOD("get_self_status_inflicts"), &SkillData::get_self_status_inflicts);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "self_status_inflicts", PROPERTY_HINT_ARRAY_TYPE, inflict_hint), "set_self_status_inflicts", "get_self_status_inflicts");

	ClassDB::bind_method(D_METHOD("set_self_status_removes", "entries"), &SkillData::set_self_status_removes);
	ClassDB::bind_method(D_METHOD("get_self_status_removes"), &SkillData::get_self_status_removes);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "self_status_removes", PROPERTY_HINT_ARRAY_TYPE, remove_hint), "set_self_status_removes", "get_self_status_removes");

	// 旧方式互換プロパティ（既存 .tres 読み込み互換のため維持）
	ClassDB::bind_method(D_METHOD("set_status_effect_ids", "ids"), &SkillData::set_status_effect_ids);
	ClassDB::bind_method(D_METHOD("get_status_effect_ids"), &SkillData::get_status_effect_ids);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "status_effect_ids", PROPERTY_HINT_NONE, "", PROPERTY_USAGE_NO_EDITOR), "set_status_effect_ids", "get_status_effect_ids");

	ClassDB::bind_method(D_METHOD("set_status_effect_chance", "chance"), &SkillData::set_status_effect_chance);
	ClassDB::bind_method(D_METHOD("get_status_effect_chance"), &SkillData::get_status_effect_chance);
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "status_effect_chance", PROPERTY_HINT_NONE, "", PROPERTY_USAGE_NO_EDITOR), "set_status_effect_chance", "get_status_effect_chance");

	ClassDB::bind_method(D_METHOD("set_status_effect_duration_override", "turns"), &SkillData::set_status_effect_duration_override);
	ClassDB::bind_method(D_METHOD("get_status_effect_duration_override"), &SkillData::get_status_effect_duration_override);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "status_effect_duration_override", PROPERTY_HINT_NONE, "", PROPERTY_USAGE_NO_EDITOR), "set_status_effect_duration_override", "get_status_effect_duration_override");

	ClassDB::bind_method(D_METHOD("set_modifier_id", "id"), &SkillData::set_modifier_id);
	ClassDB::bind_method(D_METHOD("get_modifier_id"), &SkillData::get_modifier_id);
	ClassDB::bind_method(D_METHOD("set_modifier_name", "name"), &SkillData::set_modifier_name);
	ClassDB::bind_method(D_METHOD("get_modifier_name"), &SkillData::get_modifier_name);
	ClassDB::bind_method(D_METHOD("set_modifier_stat", "stat"), &SkillData::set_modifier_stat);
	ClassDB::bind_method(D_METHOD("get_modifier_stat"), &SkillData::get_modifier_stat);
	ClassDB::bind_method(D_METHOD("set_modifier_multiplier", "multiplier"), &SkillData::set_modifier_multiplier);
	ClassDB::bind_method(D_METHOD("get_modifier_multiplier"), &SkillData::get_modifier_multiplier);
	ClassDB::bind_method(D_METHOD("set_modifier_flat_bonus", "bonus"), &SkillData::set_modifier_flat_bonus);
	ClassDB::bind_method(D_METHOD("get_modifier_flat_bonus"), &SkillData::get_modifier_flat_bonus);
	ClassDB::bind_method(D_METHOD("set_modifier_flat_rate_bonus", "bonus"), &SkillData::set_modifier_flat_rate_bonus);
	ClassDB::bind_method(D_METHOD("get_modifier_flat_rate_bonus"), &SkillData::get_modifier_flat_rate_bonus);
	ClassDB::bind_method(D_METHOD("set_modifier_duration", "duration"), &SkillData::set_modifier_duration);
	ClassDB::bind_method(D_METHOD("get_modifier_duration"), &SkillData::get_modifier_duration);
	ClassDB::bind_method(D_METHOD("set_modifier_chance", "chance"), &SkillData::set_modifier_chance);
	ClassDB::bind_method(D_METHOD("get_modifier_chance"), &SkillData::get_modifier_chance);

	ClassDB::bind_method(D_METHOD("has_modifier"), &SkillData::has_modifier);
	ClassDB::bind_method(D_METHOD("to_battle_action", "actor_id", "target_ids"), &SkillData::to_battle_action);

	// 定数公開（ActionType + 全14種 TargetScope + DamageType + StatType）
	BIND_CONSTANT(ACTION_TYPE_ATTACK);
	BIND_CONSTANT(ACTION_TYPE_SKILL_PHYSICAL);
	BIND_CONSTANT(ACTION_TYPE_SKILL_MAGIC);
	BIND_CONSTANT(ACTION_TYPE_HEAL);
	BIND_CONSTANT(ACTION_TYPE_GUARD);
	BIND_CONSTANT(ACTION_TYPE_WAIT);
	BIND_CONSTANT(ACTION_TYPE_BUFF_DEBUFF);
	BIND_CONSTANT(ACTION_TYPE_ITEM);
	BIND_CONSTANT(ACTION_TYPE_PASSIVE);

	BIND_CONSTANT(ITEM_TRANSFORM_NONE);
	BIND_CONSTANT(ITEM_TRANSFORM_SKILL);
	BIND_CONSTANT(ITEM_TRANSFORM_EQUIPMENT);
	BIND_CONSTANT(ITEM_TRANSFORM_DISAPPEAR);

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

	BIND_CONSTANT(TARGET_SCOPE_SINGLE_ENEMY);
	BIND_CONSTANT(TARGET_SCOPE_ALL_ENEMIES);
	BIND_CONSTANT(TARGET_SCOPE_SINGLE_ALLY);
	BIND_CONSTANT(TARGET_SCOPE_ALL_ALLIES);
	BIND_CONSTANT(TARGET_SCOPE_SELF);
	BIND_CONSTANT(TARGET_SCOPE_RANDOM_ALLY);
	BIND_CONSTANT(TARGET_SCOPE_SINGLE_ALLY_EXCEPT_SELF);
	BIND_CONSTANT(TARGET_SCOPE_ALL_ALLIES_EXCEPT_SELF);
	BIND_CONSTANT(TARGET_SCOPE_RANDOM_ENEMY);
	BIND_CONSTANT(TARGET_SCOPE_ALL_BOTH);
	BIND_CONSTANT(TARGET_SCOPE_RANDOM_BOTH);
	BIND_CONSTANT(TARGET_SCOPE_ALL_BOTH_EXCEPT_SELF);
	BIND_CONSTANT(TARGET_SCOPE_SELF_AND_SINGLE_ENEMY);
	BIND_CONSTANT(TARGET_SCOPE_SELF_AND_ALL_ENEMIES);
	BIND_CONSTANT(TARGET_SCOPE_ENEMY_ROW);
	BIND_CONSTANT(TARGET_SCOPE_ENEMY_COL);
	BIND_CONSTANT(TARGET_SCOPE_RANDOM_ENEMY_ROW);
	BIND_CONSTANT(TARGET_SCOPE_RANDOM_ENEMY_COL);

	BIND_CONSTANT(DAMAGE_TYPE_OTHER);
	BIND_CONSTANT(DAMAGE_TYPE_PHYSICAL);
	BIND_CONSTANT(DAMAGE_TYPE_MAGIC);

	BIND_CONSTANT(STAT_TYPE_NONE);
	BIND_CONSTANT(STAT_TYPE_ATTACK);
	BIND_CONSTANT(STAT_TYPE_DEFENSE);
	BIND_CONSTANT(STAT_TYPE_MAGIC_ATTACK);
	BIND_CONSTANT(STAT_TYPE_MAGIC_DEFENSE);
	BIND_CONSTANT(STAT_TYPE_AGILITY);
	BIND_CONSTANT(STAT_TYPE_CUSTOM_1);
	BIND_CONSTANT(STAT_TYPE_CUSTOM_2);
	BIND_CONSTANT(STAT_TYPE_CUSTOM_3);
	BIND_CONSTANT(STAT_TYPE_CUSTOM_4);
	BIND_CONSTANT(STAT_TYPE_CUSTOM_5);
	BIND_CONSTANT(STAT_TYPE_HIT_RATE);
	BIND_CONSTANT(STAT_TYPE_EVASION_RATE);
	BIND_CONSTANT(STAT_TYPE_CRITICAL_RATE);
	BIND_CONSTANT(STAT_TYPE_GUARD_RATE);
	BIND_CONSTANT(STAT_TYPE_PHYSICAL_DAMAGE_BONUS_RATE);
	BIND_CONSTANT(STAT_TYPE_MAGIC_DAMAGE_BONUS_RATE);
	BIND_CONSTANT(STAT_TYPE_HEAL_BONUS_RATE);
	BIND_CONSTANT(STAT_TYPE_ITEM_EFFECT_RATE);
	BIND_CONSTANT(STAT_TYPE_MP_COST_REDUCTION_RATE);
	BIND_CONSTANT(STAT_TYPE_TP_CHARGE_RATE);

#undef BIND_INT_RANGE
#undef BIND_FLOAT_RANGE
#undef BIND_BOOL
}

void SkillData::set_skill_id(const godot::String &p_id) { skill_id = p_id; }
godot::String SkillData::get_skill_id() const { return skill_id; }
void SkillData::set_display_name(const godot::String &p_name) { display_name = p_name; }
godot::String SkillData::get_display_name() const { return display_name; }
void SkillData::set_description(const godot::String &p_desc) { description = p_desc; }
godot::String SkillData::get_description() const { return description; }
void SkillData::set_use_message(const godot::String &p_msg) { use_message = p_msg; }
godot::String SkillData::get_use_message() const { return use_message; }
void SkillData::set_price(int32_t p_price) { price = std::max(0, p_price); }
int32_t SkillData::get_price() const { return price; }
void SkillData::set_sell_price(int32_t p_sell_price) { sell_price = std::max(-1, p_sell_price); }
int32_t SkillData::get_sell_price() const { return sell_price; }
void SkillData::set_price_var_1(int32_t p_price) { price_var_1 = std::max(0, p_price); }
int32_t SkillData::get_price_var_1() const { return price_var_1; }
void SkillData::set_price_var_2(int32_t p_price) { price_var_2 = std::max(0, p_price); }
int32_t SkillData::get_price_var_2() const { return price_var_2; }
void SkillData::set_price_var_3(int32_t p_price) { price_var_3 = std::max(0, p_price); }
int32_t SkillData::get_price_var_3() const { return price_var_3; }
void SkillData::set_price_item_1(int32_t p_price) { price_item_1 = std::max(0, p_price); }
int32_t SkillData::get_price_item_1() const { return price_item_1; }
void SkillData::set_price_item_2(int32_t p_price) { price_item_2 = std::max(0, p_price); }
int32_t SkillData::get_price_item_2() const { return price_item_2; }
void SkillData::set_price_item_3(int32_t p_price) { price_item_3 = std::max(0, p_price); }
int32_t SkillData::get_price_item_3() const { return price_item_3; }
void SkillData::set_sell_price_var_1(int32_t p_price) { sell_price_var_1 = std::max(-1, p_price); }
int32_t SkillData::get_sell_price_var_1() const { return sell_price_var_1; }
void SkillData::set_sell_price_var_2(int32_t p_price) { sell_price_var_2 = std::max(-1, p_price); }
int32_t SkillData::get_sell_price_var_2() const { return sell_price_var_2; }
void SkillData::set_sell_price_var_3(int32_t p_price) { sell_price_var_3 = std::max(-1, p_price); }
int32_t SkillData::get_sell_price_var_3() const { return sell_price_var_3; }
void SkillData::set_sell_price_item_1(int32_t p_price) { sell_price_item_1 = std::max(-1, p_price); }
int32_t SkillData::get_sell_price_item_1() const { return sell_price_item_1; }
void SkillData::set_sell_price_item_2(int32_t p_price) { sell_price_item_2 = std::max(-1, p_price); }
int32_t SkillData::get_sell_price_item_2() const { return sell_price_item_2; }
void SkillData::set_sell_price_item_3(int32_t p_price) { sell_price_item_3 = std::max(-1, p_price); }
int32_t SkillData::get_sell_price_item_3() const { return sell_price_item_3; }

int32_t SkillData::get_price_for_currency(const godot::String &p_currency_type) const {
	const godot::String c = p_currency_type.strip_edges().to_lower();
	if (c == "var_1") {
		return price_var_1;
	}
	if (c == "var_2") {
		return price_var_2;
	}
	if (c == "var_3") {
		return price_var_3;
	}
	if (c == "item_1") {
		return price_item_1;
	}
	if (c == "item_2") {
		return price_item_2;
	}
	if (c == "item_3") {
		return price_item_3;
	}
	return price;
}

int32_t SkillData::get_sell_price_for_currency(const godot::String &p_currency_type) const {
	const godot::String c = p_currency_type.strip_edges().to_lower();
	if (c == "var_1") {
		return sell_price_var_1;
	}
	if (c == "var_2") {
		return sell_price_var_2;
	}
	if (c == "var_3") {
		return sell_price_var_3;
	}
	if (c == "item_1") {
		return sell_price_item_1;
	}
	if (c == "item_2") {
		return sell_price_item_2;
	}
	if (c == "item_3") {
		return sell_price_item_3;
	}
	return sell_price;
}
void SkillData::set_max_possession_count(int32_t p_count) { max_possession_count = std::min(999999, p_count); }
int32_t SkillData::get_max_possession_count() const { return max_possession_count; }
void SkillData::set_max_possession_tag(const godot::String &p_tag) { max_possession_tag = p_tag.strip_edges(); }
godot::String SkillData::get_max_possession_tag() const { return max_possession_tag; }
void SkillData::set_transform_after_use_mode(int32_t p_mode) {
	transform_after_use_mode = std::clamp(p_mode, static_cast<int32_t>(ITEM_TRANSFORM_NONE), static_cast<int32_t>(ITEM_TRANSFORM_DISAPPEAR));
}
int32_t SkillData::get_transform_after_use_mode() const { return transform_after_use_mode; }
void SkillData::set_transform_after_use_id(const godot::String &p_id) { transform_after_use_id = p_id.strip_edges(); }
godot::String SkillData::get_transform_after_use_id() const { return transform_after_use_id; }
void SkillData::set_learn_skill_ids(const godot::PackedStringArray &p_ids) { learn_skill_ids = p_ids; }
godot::PackedStringArray SkillData::get_learn_skill_ids() const { return learn_skill_ids; }
void SkillData::set_stat_change_entries(const godot::TypedArray<StatGrowthEntry> &p_entries) { stat_change_entries = p_entries; }
godot::TypedArray<StatGrowthEntry> SkillData::get_stat_change_entries() const { return stat_change_entries; }
void SkillData::set_icon_set_id(int32_t p_id) { icon_set_id = (p_id < 0) ? -1 : p_id; }
int32_t SkillData::get_icon_set_id() const { return icon_set_id; }
void SkillData::set_icon_pattern_index(int32_t p_index) { icon_pattern_index = std::max<int32_t>(0, p_index); }
int32_t SkillData::get_icon_pattern_index() const { return icon_pattern_index; }

void SkillData::set_action_type(int32_t p_type) { action_type = p_type; }
int32_t SkillData::get_action_type() const { return action_type; }
void SkillData::set_damage_type(int32_t p_type) { damage_type = p_type; }
int32_t SkillData::get_damage_type() const { return damage_type; }
void SkillData::set_target_scope(int32_t p_scope) { target_scope = p_scope; }
int32_t SkillData::get_target_scope() const { return target_scope; }

void SkillData::set_attack_stat_refs(const godot::TypedArray<StatReferenceEntry> &p_entries) { attack_stat_refs = p_entries; }
godot::TypedArray<StatReferenceEntry> SkillData::get_attack_stat_refs() const { return attack_stat_refs; }
void SkillData::set_defense_stat_refs(const godot::TypedArray<StatReferenceEntry> &p_entries) { defense_stat_refs = p_entries; }
godot::TypedArray<StatReferenceEntry> SkillData::get_defense_stat_refs() const { return defense_stat_refs; }

void SkillData::set_attack_power_multiplier(double p_v) {
	attack_power_multiplier = std::max(0.0, p_v);
	has_explicit_attack_power_multiplier = true;
	physical_power_multiplier = 0.0;
	magic_power_multiplier = 0.0;
}
double SkillData::get_attack_power_multiplier() const { return attack_power_multiplier; }
void SkillData::set_defense_power_multiplier(double p_v) {
	defense_power_multiplier = std::max(0.0, p_v);
	has_explicit_defense_power_multiplier = true;
	defense_ignore_rate = 0.0;
	magic_defense_ignore_rate = 0.0;
}
double SkillData::get_defense_power_multiplier() const { return defense_power_multiplier; }
void SkillData::set_base_power(int32_t p_power) { base_power = std::max(0, p_power); }
int32_t SkillData::get_base_power() const { return base_power; }
void SkillData::set_current_hp_power_rate(double p_v) { current_hp_power_rate = std::max(0.0, p_v); }
double SkillData::get_current_hp_power_rate() const { return current_hp_power_rate; }
void SkillData::set_max_hp_power_rate(double p_v) { max_hp_power_rate = std::max(0.0, p_v); }
double SkillData::get_max_hp_power_rate() const { return max_hp_power_rate; }
void SkillData::set_hp_damage_consumed_hp_multiplier(double p_v) { hp_damage_consumed_hp_multiplier = std::max(0.0, p_v); }
double SkillData::get_hp_damage_consumed_hp_multiplier() const { return hp_damage_consumed_hp_multiplier; }
void SkillData::set_hp_damage_consumed_mp_multiplier(double p_v) { hp_damage_consumed_mp_multiplier = std::max(0.0, p_v); }
double SkillData::get_hp_damage_consumed_mp_multiplier() const { return hp_damage_consumed_mp_multiplier; }
void SkillData::set_hp_damage_consumed_tp_multiplier(double p_v) { hp_damage_consumed_tp_multiplier = std::max(0.0, p_v); }
double SkillData::get_hp_damage_consumed_tp_multiplier() const { return hp_damage_consumed_tp_multiplier; }
void SkillData::set_hp_damage_consumed_gold_multiplier(double p_v) { hp_damage_consumed_gold_multiplier = std::max(0.0, p_v); }
double SkillData::get_hp_damage_consumed_gold_multiplier() const { return hp_damage_consumed_gold_multiplier; }
void SkillData::set_hp_damage_consumed_var_multiplier(double p_v) { hp_damage_consumed_var_multiplier = std::max(0.0, p_v); }
double SkillData::get_hp_damage_consumed_var_multiplier() const { return hp_damage_consumed_var_multiplier; }
void SkillData::set_hp_effective_condition_id(const godot::String &p_id) { hp_effective_condition_id = p_id; }
godot::String SkillData::get_hp_effective_condition_id() const { return hp_effective_condition_id; }
void SkillData::set_hp_effective_multiplier(double p_v) { hp_effective_multiplier = std::max(0.0, p_v); }
double SkillData::get_hp_effective_multiplier() const { return hp_effective_multiplier; }
void SkillData::set_hp_max_damage(int32_t p_v) { hp_max_damage = std::max(0, p_v); }
int32_t SkillData::get_hp_max_damage() const { return hp_max_damage; }
void SkillData::set_hp_damage_variance(double p_v) { hp_damage_variance = std::clamp(p_v, 0.0, 1.0); }
double SkillData::get_hp_damage_variance() const { return hp_damage_variance; }
void SkillData::set_hp_damage_script(const godot::String &p_script) { hp_damage_script = p_script; }
godot::String SkillData::get_hp_damage_script() const { return hp_damage_script; }

void SkillData::set_mp_attack_power_multiplier(double p_v) { mp_attack_power_multiplier = std::max(0.0, p_v); }
double SkillData::get_mp_attack_power_multiplier() const { return mp_attack_power_multiplier; }
void SkillData::set_mp_defense_power_multiplier(double p_v) { mp_defense_power_multiplier = std::max(0.0, p_v); }
double SkillData::get_mp_defense_power_multiplier() const { return mp_defense_power_multiplier; }
void SkillData::set_mp_base_power(int32_t p_v) { mp_base_power = std::max(0, p_v); }
int32_t SkillData::get_mp_base_power() const { return mp_base_power; }
void SkillData::set_current_mp_power_rate(double p_v) { current_mp_power_rate = std::max(0.0, p_v); }
double SkillData::get_current_mp_power_rate() const { return current_mp_power_rate; }
void SkillData::set_max_mp_power_rate(double p_v) { max_mp_power_rate = std::max(0.0, p_v); }
double SkillData::get_max_mp_power_rate() const { return max_mp_power_rate; }
void SkillData::set_mp_damage_consumed_hp_multiplier(double p_v) { mp_damage_consumed_hp_multiplier = std::max(0.0, p_v); }
double SkillData::get_mp_damage_consumed_hp_multiplier() const { return mp_damage_consumed_hp_multiplier; }
void SkillData::set_mp_damage_consumed_mp_multiplier(double p_v) { mp_damage_consumed_mp_multiplier = std::max(0.0, p_v); }
double SkillData::get_mp_damage_consumed_mp_multiplier() const { return mp_damage_consumed_mp_multiplier; }
void SkillData::set_mp_damage_consumed_tp_multiplier(double p_v) { mp_damage_consumed_tp_multiplier = std::max(0.0, p_v); }
double SkillData::get_mp_damage_consumed_tp_multiplier() const { return mp_damage_consumed_tp_multiplier; }
void SkillData::set_mp_damage_consumed_gold_multiplier(double p_v) { mp_damage_consumed_gold_multiplier = std::max(0.0, p_v); }
double SkillData::get_mp_damage_consumed_gold_multiplier() const { return mp_damage_consumed_gold_multiplier; }
void SkillData::set_mp_damage_consumed_var_multiplier(double p_v) { mp_damage_consumed_var_multiplier = std::max(0.0, p_v); }
double SkillData::get_mp_damage_consumed_var_multiplier() const { return mp_damage_consumed_var_multiplier; }
void SkillData::set_mp_effective_condition_id(const godot::String &p_id) { mp_effective_condition_id = p_id; }
godot::String SkillData::get_mp_effective_condition_id() const { return mp_effective_condition_id; }
void SkillData::set_mp_effective_multiplier(double p_v) { mp_effective_multiplier = std::max(0.0, p_v); }
double SkillData::get_mp_effective_multiplier() const { return mp_effective_multiplier; }
void SkillData::set_mp_max_damage(int32_t p_v) { mp_max_damage = std::max(0, p_v); }
int32_t SkillData::get_mp_max_damage() const { return mp_max_damage; }
void SkillData::set_mp_damage_variance(double p_v) { mp_damage_variance = std::clamp(p_v, 0.0, 1.0); }
double SkillData::get_mp_damage_variance() const { return mp_damage_variance; }
void SkillData::set_mp_damage_script(const godot::String &p_script) { mp_damage_script = p_script; }
godot::String SkillData::get_mp_damage_script() const { return mp_damage_script; }

void SkillData::set_tp_attack_power_multiplier(double p_v) { tp_attack_power_multiplier = std::max(0.0, p_v); }
double SkillData::get_tp_attack_power_multiplier() const { return tp_attack_power_multiplier; }
void SkillData::set_tp_defense_power_multiplier(double p_v) { tp_defense_power_multiplier = std::max(0.0, p_v); }
double SkillData::get_tp_defense_power_multiplier() const { return tp_defense_power_multiplier; }
void SkillData::set_tp_base_power(int32_t p_v) { tp_base_power = std::max(0, p_v); }
int32_t SkillData::get_tp_base_power() const { return tp_base_power; }
void SkillData::set_current_tp_power_rate(double p_v) { current_tp_power_rate = std::max(0.0, p_v); }
double SkillData::get_current_tp_power_rate() const { return current_tp_power_rate; }
void SkillData::set_max_tp_power_rate(double p_v) { max_tp_power_rate = std::max(0.0, p_v); }
double SkillData::get_max_tp_power_rate() const { return max_tp_power_rate; }
void SkillData::set_tp_damage_consumed_hp_multiplier(double p_v) { tp_damage_consumed_hp_multiplier = std::max(0.0, p_v); }
double SkillData::get_tp_damage_consumed_hp_multiplier() const { return tp_damage_consumed_hp_multiplier; }
void SkillData::set_tp_damage_consumed_mp_multiplier(double p_v) { tp_damage_consumed_mp_multiplier = std::max(0.0, p_v); }
double SkillData::get_tp_damage_consumed_mp_multiplier() const { return tp_damage_consumed_mp_multiplier; }
void SkillData::set_tp_damage_consumed_tp_multiplier(double p_v) { tp_damage_consumed_tp_multiplier = std::max(0.0, p_v); }
double SkillData::get_tp_damage_consumed_tp_multiplier() const { return tp_damage_consumed_tp_multiplier; }
void SkillData::set_tp_damage_consumed_gold_multiplier(double p_v) { tp_damage_consumed_gold_multiplier = std::max(0.0, p_v); }
double SkillData::get_tp_damage_consumed_gold_multiplier() const { return tp_damage_consumed_gold_multiplier; }
void SkillData::set_tp_damage_consumed_var_multiplier(double p_v) { tp_damage_consumed_var_multiplier = std::max(0.0, p_v); }
double SkillData::get_tp_damage_consumed_var_multiplier() const { return tp_damage_consumed_var_multiplier; }
void SkillData::set_tp_effective_condition_id(const godot::String &p_id) { tp_effective_condition_id = p_id; }
godot::String SkillData::get_tp_effective_condition_id() const { return tp_effective_condition_id; }
void SkillData::set_tp_effective_multiplier(double p_v) { tp_effective_multiplier = std::max(0.0, p_v); }
double SkillData::get_tp_effective_multiplier() const { return tp_effective_multiplier; }
void SkillData::set_tp_max_damage(double p_v) { tp_max_damage = std::max(0.0, p_v); }
double SkillData::get_tp_max_damage() const { return tp_max_damage; }
void SkillData::set_tp_damage_variance(double p_v) { tp_damage_variance = std::clamp(p_v, 0.0, 1.0); }
double SkillData::get_tp_damage_variance() const { return tp_damage_variance; }
void SkillData::set_tp_damage_script(const godot::String &p_script) { tp_damage_script = p_script; }
godot::String SkillData::get_tp_damage_script() const { return tp_damage_script; }

void SkillData::set_cost_reduction_tags(const godot::PackedStringArray &p_tags) { cost_reduction_tags = p_tags; }
godot::PackedStringArray SkillData::get_cost_reduction_tags() const { return cost_reduction_tags; }
void SkillData::set_ignore_hp_cost_rate(bool p_v) { ignore_hp_cost_rate = p_v; }
bool SkillData::get_ignore_hp_cost_rate() const { return ignore_hp_cost_rate; }
void SkillData::set_ignore_mp_cost_rate(bool p_v) { ignore_mp_cost_rate = p_v; }
bool SkillData::get_ignore_mp_cost_rate() const { return ignore_mp_cost_rate; }
void SkillData::set_ignore_tp_cost_rate(bool p_v) { ignore_tp_cost_rate = p_v; }
bool SkillData::get_ignore_tp_cost_rate() const { return ignore_tp_cost_rate; }
void SkillData::set_mp_cost(int32_t p_cost) { mp_cost = std::max(0, p_cost); }
int32_t SkillData::get_mp_cost() const { return mp_cost; }
void SkillData::set_mp_cost_current_rate(double p_v) { mp_cost_current_rate = std::clamp(p_v, 0.0, 1.0); }
double SkillData::get_mp_cost_current_rate() const { return mp_cost_current_rate; }
void SkillData::set_mp_cost_max_rate(double p_v) { mp_cost_max_rate = std::clamp(p_v, 0.0, 1.0); }
double SkillData::get_mp_cost_max_rate() const { return mp_cost_max_rate; }
void SkillData::set_mp_cost_min(int32_t p_v) { mp_cost_min = std::max(0, p_v); }
int32_t SkillData::get_mp_cost_min() const { return mp_cost_min; }
void SkillData::set_mp_cost_max(int32_t p_v) { mp_cost_max = std::max(0, p_v); }
int32_t SkillData::get_mp_cost_max() const { return mp_cost_max; }

void SkillData::set_tp_cost(double p_cost) { tp_cost = std::max(0.0, p_cost); }
double SkillData::get_tp_cost() const { return tp_cost; }
void SkillData::set_tp_cost_current_rate(double p_v) { tp_cost_current_rate = std::clamp(p_v, 0.0, 1.0); }
double SkillData::get_tp_cost_current_rate() const { return tp_cost_current_rate; }
void SkillData::set_tp_cost_max_rate(double p_v) { tp_cost_max_rate = std::clamp(p_v, 0.0, 1.0); }
double SkillData::get_tp_cost_max_rate() const { return tp_cost_max_rate; }
void SkillData::set_tp_cost_min(double p_v) { tp_cost_min = std::max(0.0, p_v); }
double SkillData::get_tp_cost_min() const { return tp_cost_min; }
void SkillData::set_tp_cost_max(double p_v) { tp_cost_max = std::max(0.0, p_v); }
double SkillData::get_tp_cost_max() const { return tp_cost_max; }

void SkillData::set_var_cost_key(const godot::String &p_key) { var_cost_key = p_key; }
godot::String SkillData::get_var_cost_key() const { return var_cost_key; }
void SkillData::set_var_cost(int64_t p_cost) { var_cost = std::max<int64_t>(0, p_cost); }
int64_t SkillData::get_var_cost() const { return var_cost; }
void SkillData::set_var_cost_rate(double p_v) { var_cost_rate = std::clamp(p_v, 0.0, 1.0); }
double SkillData::get_var_cost_rate() const { return var_cost_rate; }
void SkillData::set_var_cost_min(int64_t p_v) { var_cost_min = std::max<int64_t>(0, p_v); }
int64_t SkillData::get_var_cost_min() const { return var_cost_min; }
void SkillData::set_var_cost_max(int64_t p_v) { var_cost_max = std::max<int64_t>(0, p_v); }
int64_t SkillData::get_var_cost_max() const { return var_cost_max; }

void SkillData::set_tp_gain(double p_gain) { tp_gain = std::max(0.0, p_gain); }
double SkillData::get_tp_gain() const { return tp_gain; }

// 旧互換アクセサ
void SkillData::set_power_multiplier(double p_multiplier) {
	if (!has_explicit_attack_power_multiplier) {
		attack_power_multiplier = std::max(0.0, p_multiplier);
	}
}
double SkillData::get_power_multiplier() const { return attack_power_multiplier; }
void SkillData::set_physical_power_multiplier(double p_multiplier) {
	physical_power_multiplier = std::max(0.0, p_multiplier);
	if (!has_explicit_attack_power_multiplier && physical_power_multiplier > 0.0) {
		attack_power_multiplier = physical_power_multiplier;
	}
}
double SkillData::get_physical_power_multiplier() const { return physical_power_multiplier; }
void SkillData::set_magic_power_multiplier(double p_multiplier) {
	magic_power_multiplier = std::max(0.0, p_multiplier);
	if (!has_explicit_attack_power_multiplier && magic_power_multiplier > 0.0 && physical_power_multiplier <= 0.0) {
		attack_power_multiplier = magic_power_multiplier;
	}
}
double SkillData::get_magic_power_multiplier() const { return magic_power_multiplier; }
void SkillData::set_defense_ignore_rate(double p_rate) {
	defense_ignore_rate = std::clamp(p_rate, 0.0, 1.0);
	if (!has_explicit_defense_power_multiplier) {
		defense_power_multiplier = std::clamp(1.0 - defense_ignore_rate, 0.0, 1.0);
	}
}
double SkillData::get_defense_ignore_rate() const { return defense_ignore_rate; }
void SkillData::set_magic_defense_ignore_rate(double p_rate) {
	magic_defense_ignore_rate = std::clamp(p_rate, 0.0, 1.0);
	if (!has_explicit_defense_power_multiplier && defense_ignore_rate <= 0.0) {
		defense_power_multiplier = std::clamp(1.0 - magic_defense_ignore_rate, 0.0, 1.0);
	}
}
double SkillData::get_magic_defense_ignore_rate() const { return magic_defense_ignore_rate; }

void SkillData::set_success_rate(double p_rate) { success_rate = std::clamp(p_rate, 0.0, 2.0); }
double SkillData::get_success_rate() const { return success_rate; }
void SkillData::set_affected_by_hit_rate(bool p_v) { affected_by_hit_rate = p_v; }
bool SkillData::get_affected_by_hit_rate() const { return affected_by_hit_rate; }
void SkillData::set_can_critical(bool p_v) { can_critical = p_v; }
bool SkillData::get_can_critical() const { return can_critical; }
void SkillData::set_skill_critical_rate(double p_rate) { skill_critical_rate = std::clamp(p_rate, 0.0, 1.0); }
double SkillData::get_skill_critical_rate() const { return skill_critical_rate; }
void SkillData::set_ignore_evasion(bool p_v) { ignore_evasion = p_v; }
bool SkillData::get_ignore_evasion() const { return ignore_evasion; }
void SkillData::set_hp_cost(int32_t p_cost) { hp_cost = std::max(0, p_cost); }
int32_t SkillData::get_hp_cost() const { return hp_cost; }
void SkillData::set_hp_cost_current_rate(double p_v) { hp_cost_current_rate = std::clamp(p_v, 0.0, 1.0); }
double SkillData::get_hp_cost_current_rate() const { return hp_cost_current_rate; }
void SkillData::set_hp_cost_max_rate(double p_v) { hp_cost_max_rate = std::clamp(p_v, 0.0, 1.0); }
double SkillData::get_hp_cost_max_rate() const { return hp_cost_max_rate; }
void SkillData::set_hp_cost_min(int32_t p_v) { hp_cost_min = std::max(0, p_v); }
int32_t SkillData::get_hp_cost_min() const { return hp_cost_min; }
void SkillData::set_hp_cost_max(int32_t p_v) { hp_cost_max = std::max(0, p_v); }
int32_t SkillData::get_hp_cost_max() const { return hp_cost_max; }
void SkillData::set_item_costs(const godot::TypedArray<ItemCostEntry> &p_entries) { item_costs = p_entries; }
godot::TypedArray<ItemCostEntry> SkillData::get_item_costs() const { return item_costs; }
void SkillData::set_gold_cost(int32_t p_cost) { gold_cost = std::max(0, p_cost); }
int32_t SkillData::get_gold_cost() const { return gold_cost; }
void SkillData::set_gold_cost_rate(double p_v) { gold_cost_rate = std::clamp(p_v, 0.0, 1.0); }
double SkillData::get_gold_cost_rate() const { return gold_cost_rate; }
void SkillData::set_gold_cost_min(int32_t p_v) { gold_cost_min = std::max(0, p_v); }
int32_t SkillData::get_gold_cost_min() const { return gold_cost_min; }
void SkillData::set_gold_cost_max(int32_t p_v) { gold_cost_max = std::max(0, p_v); }
int32_t SkillData::get_gold_cost_max() const { return gold_cost_max; }

void SkillData::set_metal_bonus_hp_damage(int32_t p_v) { metal_bonus_hp_damage = p_v; }
int32_t SkillData::get_metal_bonus_hp_damage() const { return metal_bonus_hp_damage; }
void SkillData::set_metal_bonus_mp_damage(int32_t p_v) { metal_bonus_mp_damage = p_v; }
int32_t SkillData::get_metal_bonus_mp_damage() const { return metal_bonus_mp_damage; }
void SkillData::set_metal_bonus_tp_damage(double p_v) { metal_bonus_tp_damage = p_v; }
double SkillData::get_metal_bonus_tp_damage() const { return metal_bonus_tp_damage; }
void SkillData::set_hp_damage_drain_rate(double p_v) { hp_damage_drain_rate = std::clamp(p_v, -10.0, 10.0); }
double SkillData::get_hp_damage_drain_rate() const { return hp_damage_drain_rate; }
void SkillData::set_mp_damage_drain_rate(double p_v) { mp_damage_drain_rate = std::clamp(p_v, -10.0, 10.0); }
double SkillData::get_mp_damage_drain_rate() const { return mp_damage_drain_rate; }
void SkillData::set_tp_damage_drain_rate(double p_v) { tp_damage_drain_rate = std::clamp(p_v, -10.0, 10.0); }
double SkillData::get_tp_damage_drain_rate() const { return tp_damage_drain_rate; }
void SkillData::set_allow_overheal_hp(bool p_v) { allow_overheal_hp = p_v; }
bool SkillData::get_allow_overheal_hp() const { return allow_overheal_hp; }
void SkillData::set_allow_overheal_mp(bool p_v) { allow_overheal_mp = p_v; }
bool SkillData::get_allow_overheal_mp() const { return allow_overheal_mp; }
void SkillData::set_allow_overheal_tp(bool p_v) { allow_overheal_tp = p_v; }
bool SkillData::get_allow_overheal_tp() const { return allow_overheal_tp; }

void SkillData::set_ignore_guard(bool p_v) { ignore_guard = p_v; }
bool SkillData::get_ignore_guard() const { return ignore_guard; }
void SkillData::set_ignore_guard_state(bool p_v) { ignore_guard_state = p_v; }
bool SkillData::get_ignore_guard_state() const { return ignore_guard_state; }
void SkillData::set_ignore_self_status_resistance(bool p_v) { ignore_self_status_resistance = p_v; }
bool SkillData::get_ignore_self_status_resistance() const { return ignore_self_status_resistance; }
void SkillData::set_exclude_from_jammer(bool p_v) { exclude_from_jammer = p_v; }
bool SkillData::get_exclude_from_jammer() const { return exclude_from_jammer; }
void SkillData::set_damage_rate_override(int32_t p_mode) { damage_rate_override = std::clamp(p_mode, 0, 4); }
int32_t SkillData::get_damage_rate_override() const { return damage_rate_override; }
void SkillData::set_usable_on_map(bool p_v) { usable_on_map = p_v; }
bool SkillData::get_usable_on_map() const { return usable_on_map; }
void SkillData::set_usable_in_battle(bool p_v) { usable_in_battle = p_v; }
bool SkillData::get_usable_in_battle() const { return usable_in_battle; }
void SkillData::set_usable_in_test_only(bool p_v) { usable_in_test_only = p_v; }
bool SkillData::get_usable_in_test_only() const { return usable_in_test_only; }
void SkillData::set_display_condition_id(const godot::String &p_id) { display_condition_id = p_id; }
godot::String SkillData::get_display_condition_id() const { return display_condition_id; }
void SkillData::set_animations(const godot::TypedArray<SkillAnimationEntry> &p_entries) { animations = p_entries; }
godot::TypedArray<SkillAnimationEntry> SkillData::get_animations() const { return animations; }
void SkillData::set_cast_actor_animations(const godot::TypedArray<SkillAnimationEntry> &p_entries) { cast_actor_animations = p_entries; }
godot::TypedArray<SkillAnimationEntry> SkillData::get_cast_actor_animations() const { return cast_actor_animations; }
void SkillData::set_cast_target_animations(const godot::TypedArray<SkillAnimationEntry> &p_entries) { cast_target_animations = p_entries; }
godot::TypedArray<SkillAnimationEntry> SkillData::get_cast_target_animations() const { return cast_target_animations; }
void SkillData::set_reserved_skill_id(const godot::String &p_id) { reserved_skill_id = p_id.strip_edges(); }
godot::String SkillData::get_reserved_skill_id() const { return reserved_skill_id; }
void SkillData::set_reserved_skill_turns(int32_t p_turns) { reserved_skill_turns = std::max(0, p_turns); }
int32_t SkillData::get_reserved_skill_turns() const { return reserved_skill_turns; }
void SkillData::set_exp_gain_rate_modifier(double p_v) { exp_gain_rate_modifier = std::clamp(p_v, -1.0, 100.0); }
double SkillData::get_exp_gain_rate_modifier() const { return exp_gain_rate_modifier; }
void SkillData::set_gold_gain_rate_modifier(double p_v) { gold_gain_rate_modifier = std::clamp(p_v, -1.0, 100.0); }
double SkillData::get_gold_gain_rate_modifier() const { return gold_gain_rate_modifier; }
void SkillData::set_is_escape_skill(bool p_v) { is_escape_skill = p_v; }
bool SkillData::get_is_escape_skill() const { return is_escape_skill; }
void SkillData::set_is_map_teleport_skill(bool p_v) {
	is_map_teleport_skill = p_v;
	if (p_v) {
		usable_on_map = true;
		usable_in_battle = false;
		is_map_escape_skill = false;
	}
}
bool SkillData::get_is_map_teleport_skill() const { return is_map_teleport_skill; }
void SkillData::set_is_map_escape_skill(bool p_v) {
	is_map_escape_skill = p_v;
	if (p_v) {
		usable_on_map = true;
		usable_in_battle = false;
		is_map_teleport_skill = false;
	}
}
bool SkillData::get_is_map_escape_skill() const { return is_map_escape_skill; }
void SkillData::set_forbid_auto_command(bool p_v) { forbid_auto_command = p_v; }
bool SkillData::get_forbid_auto_command() const { return forbid_auto_command; }
void SkillData::set_encounter_rate_modifier(double p_v) { encounter_rate_modifier = std::clamp(p_v, -10.0, 1.0); }
double SkillData::get_encounter_rate_modifier() const { return encounter_rate_modifier; }
void SkillData::set_encounter_rate_modifier_steps(int32_t p_steps) { encounter_rate_modifier_steps = std::max(0, p_steps); }
int32_t SkillData::get_encounter_rate_modifier_steps() const { return encounter_rate_modifier_steps; }
void SkillData::set_clear_actor_remaining_actions(bool p_v) { clear_actor_remaining_actions = p_v; }
bool SkillData::get_clear_actor_remaining_actions() const { return clear_actor_remaining_actions; }
void SkillData::set_followup_skill_id(const godot::String &p_id) { followup_skill_id = p_id.strip_edges(); }
godot::String SkillData::get_followup_skill_id() const { return followup_skill_id; }
void SkillData::set_followup_skill_chance(double p_v) { followup_skill_chance = std::clamp(p_v, 0.0, 1.0); }
double SkillData::get_followup_skill_chance() const { return followup_skill_chance; }
void SkillData::set_mimic_target_action(bool p_v) { mimic_target_action = p_v; }
bool SkillData::get_mimic_target_action() const { return mimic_target_action; }
void SkillData::set_mimic_previous_action(bool p_v) { mimic_previous_action = p_v; }
bool SkillData::get_mimic_previous_action() const { return mimic_previous_action; }
void SkillData::set_exclude_from_mimic(bool p_v) { exclude_from_mimic = p_v; }
bool SkillData::get_exclude_from_mimic() const { return exclude_from_mimic; }
void SkillData::set_intimidate_target(bool p_v) { intimidate_target = p_v; }
bool SkillData::get_intimidate_target() const { return intimidate_target; }
void SkillData::set_capture_target(bool p_v) { capture_target = p_v; }
bool SkillData::get_capture_target() const { return capture_target; }
void SkillData::set_release_captured_skill(bool p_v) { release_captured_skill = p_v; }
bool SkillData::get_release_captured_skill() const { return release_captured_skill; }
void SkillData::set_learn_target_skills(bool p_v) { learn_target_skills = p_v; }
bool SkillData::get_learn_target_skills() const { return learn_target_skills; }
void SkillData::set_exclude_from_skill_learning(bool p_v) { exclude_from_skill_learning = p_v; }
bool SkillData::get_exclude_from_skill_learning() const { return exclude_from_skill_learning; }
void SkillData::set_eat_target(bool p_v) { eat_target = p_v; }
bool SkillData::get_eat_target() const { return eat_target; }
void SkillData::set_morph_target_to_item(bool p_v) { morph_target_to_item = p_v; }
bool SkillData::get_morph_target_to_item() const { return morph_target_to_item; }
void SkillData::set_drop_rate_modifier(double p_v) { drop_rate_modifier = std::clamp(p_v, -1.0, 100.0); }
double SkillData::get_drop_rate_modifier() const { return drop_rate_modifier; }
void SkillData::set_steal_trigger_rate(double p_v) { steal_trigger_rate = std::clamp(p_v, 0.0, 1.0); }
double SkillData::get_steal_trigger_rate() const { return steal_trigger_rate; }
void SkillData::set_steal_success_rate_modifier(double p_v) { steal_success_rate_modifier = std::clamp(p_v, -1.0, 100.0); }
double SkillData::get_steal_success_rate_modifier() const { return steal_success_rate_modifier; }
void SkillData::set_steal_gold_min(int32_t p_v) {
	steal_gold_min = std::max(0, p_v);
	if (steal_gold_max < steal_gold_min) {
		steal_gold_max = steal_gold_min;
	}
}
int32_t SkillData::get_steal_gold_min() const { return steal_gold_min; }
void SkillData::set_steal_gold_max(int32_t p_v) {
	steal_gold_max = std::max(0, p_v);
	if (steal_gold_max < steal_gold_min) {
		steal_gold_min = steal_gold_max;
	}
}
int32_t SkillData::get_steal_gold_max() const { return steal_gold_max; }
void SkillData::set_scan_target(bool p_v) { scan_target = p_v; }
bool SkillData::get_scan_target() const { return scan_target; }
void SkillData::set_cover_type(int32_t p_type) { cover_type = std::clamp(p_type, 0, 6); }
int32_t SkillData::get_cover_type() const { return cover_type; }
void SkillData::set_cover_turns(int32_t p_turns) { cover_turns = std::max(1, p_turns); }
int32_t SkillData::get_cover_turns() const { return cover_turns; }
void SkillData::set_cover_hp_condition_id(const godot::String &p_id) { cover_hp_condition_id = p_id; }
godot::String SkillData::get_cover_hp_condition_id() const { return cover_hp_condition_id; }
void SkillData::set_cover_min_hp_rate(double p_v) { cover_min_hp_rate = std::clamp(p_v, 0.0, 1.0); }
double SkillData::get_cover_min_hp_rate() const { return cover_min_hp_rate; }
void SkillData::set_cover_damage_reduction(int32_t p_v) { cover_damage_reduction = std::max(0, p_v); }
int32_t SkillData::get_cover_damage_reduction() const { return cover_damage_reduction; }
void SkillData::set_ignore_target_cover(bool p_v) { ignore_target_cover = p_v; }
bool SkillData::get_ignore_target_cover() const { return ignore_target_cover; }
void SkillData::set_min_activations(int32_t p_count) { min_activations = std::max(1, p_count); }
int32_t SkillData::get_min_activations() const { return min_activations; }
void SkillData::set_max_activations(int32_t p_count) { max_activations = std::max(1, p_count); }
int32_t SkillData::get_max_activations() const { return max_activations; }
void SkillData::set_extra_activation_skill_type(int32_t p_type) { extra_activation_skill_type = std::clamp(p_type, 0, 3); }
int32_t SkillData::get_extra_activation_skill_type() const { return extra_activation_skill_type; }
void SkillData::set_affected_by_weapon(bool p_v) { affected_by_weapon = p_v; }
bool SkillData::get_affected_by_weapon() const { return affected_by_weapon; }
void SkillData::set_repeat_by_weapon_count(bool p_v) { repeat_by_weapon_count = p_v; }
bool SkillData::get_repeat_by_weapon_count() const { return repeat_by_weapon_count; }
void SkillData::set_action_priority(int32_t p_priority) { action_priority = p_priority; }
int32_t SkillData::get_action_priority() const { return action_priority; }

void SkillData::set_element_ids(const godot::PackedStringArray &p_elements) { element_ids = p_elements; }
godot::PackedStringArray SkillData::get_element_ids() const { return element_ids; }
void SkillData::set_invert_element_resistance(bool p_v) { invert_element_resistance = p_v; }
bool SkillData::get_invert_element_resistance() const { return invert_element_resistance; }
void SkillData::set_random_element_flag(bool p_v) { random_element_flag = p_v; }
bool SkillData::get_random_element_flag() const { return random_element_flag; }
void SkillData::set_ignore_element_resistance_always(bool p_v) { ignore_element_resistance_always = p_v; }
bool SkillData::get_ignore_element_resistance_always() const { return ignore_element_resistance_always; }
void SkillData::set_ignore_element_power_bonus(bool p_v) { ignore_element_power_bonus = p_v; }
bool SkillData::get_ignore_element_power_bonus() const { return ignore_element_power_bonus; }
void SkillData::set_success_rate_depends_on_element_resistance(bool p_v) { success_rate_depends_on_element_resistance = p_v; }
bool SkillData::get_success_rate_depends_on_element_resistance() const { return success_rate_depends_on_element_resistance; }
void SkillData::set_neutralize_resist_element_ids(const godot::PackedStringArray &p_elements) { neutralize_resist_element_ids = p_elements; }
godot::PackedStringArray SkillData::get_neutralize_resist_element_ids() const { return neutralize_resist_element_ids; }
void SkillData::set_boost_weakness_element_ids(const godot::PackedStringArray &p_elements) { boost_weakness_element_ids = p_elements; }
godot::PackedStringArray SkillData::get_boost_weakness_element_ids() const { return boost_weakness_element_ids; }
void SkillData::set_skill_tags(const godot::PackedStringArray &p_tags) { skill_tags = p_tags; }
godot::PackedStringArray SkillData::get_skill_tags() const { return skill_tags; }

void SkillData::set_status_inflicts(const godot::TypedArray<StatusInflictEntry> &p_entries) { status_inflicts = p_entries; }
godot::TypedArray<StatusInflictEntry> SkillData::get_status_inflicts() const { return status_inflicts; }
void SkillData::set_critical_status_inflicts(const godot::TypedArray<StatusInflictEntry> &p_entries) { critical_status_inflicts = p_entries; }
godot::TypedArray<StatusInflictEntry> SkillData::get_critical_status_inflicts() const { return critical_status_inflicts; }
void SkillData::set_weakness_status_inflicts(const godot::TypedArray<StatusInflictEntry> &p_entries) { weakness_status_inflicts = p_entries; }
godot::TypedArray<StatusInflictEntry> SkillData::get_weakness_status_inflicts() const { return weakness_status_inflicts; }
void SkillData::set_status_removes(const godot::TypedArray<StatusRemoveEntry> &p_entries) { status_removes = p_entries; }
godot::TypedArray<StatusRemoveEntry> SkillData::get_status_removes() const { return status_removes; }
void SkillData::set_invalid_if_no_status_removed(bool p_v) { invalid_if_no_status_removed = p_v; }
bool SkillData::get_invalid_if_no_status_removed() const { return invalid_if_no_status_removed; }

void SkillData::set_revive_target(bool p_v) { revive_target = p_v; }
bool SkillData::get_revive_target() const { return revive_target; }
void SkillData::set_revive_fail_if_alive(bool p_v) { revive_fail_if_alive = p_v; }
bool SkillData::get_revive_fail_if_alive() const { return revive_fail_if_alive; }
void SkillData::set_revive_status_inflicts(const godot::TypedArray<StatusInflictEntry> &p_entries) { revive_status_inflicts = p_entries; }
godot::TypedArray<StatusInflictEntry> SkillData::get_revive_status_inflicts() const { return revive_status_inflicts; }

void SkillData::set_self_status_inflicts(const godot::TypedArray<StatusInflictEntry> &p_entries) { self_status_inflicts = p_entries; }
godot::TypedArray<StatusInflictEntry> SkillData::get_self_status_inflicts() const { return self_status_inflicts; }
void SkillData::set_self_status_removes(const godot::TypedArray<StatusRemoveEntry> &p_entries) { self_status_removes = p_entries; }
godot::TypedArray<StatusRemoveEntry> SkillData::get_self_status_removes() const { return self_status_removes; }

void SkillData::set_cooldown_turns(int32_t p_turns) { cooldown_turns = std::max(0, p_turns); }
int32_t SkillData::get_cooldown_turns() const { return cooldown_turns; }
void SkillData::set_initial_cooldown_turns(int32_t p_turns) { initial_cooldown_turns = std::max(0, p_turns); }
int32_t SkillData::get_initial_cooldown_turns() const { return initial_cooldown_turns; }
void SkillData::set_battle_cooldown(int32_t p_battles) { battle_cooldown = std::clamp(p_battles, 0, 9); }
int32_t SkillData::get_battle_cooldown() const { return battle_cooldown; }
void SkillData::set_cooldown_tag(const godot::String &p_tag) { cooldown_tag = p_tag; }
godot::String SkillData::get_cooldown_tag() const { return cooldown_tag; }

void SkillData::set_no_skill_slot_required(bool p_v) { no_skill_slot_required = p_v; }
bool SkillData::get_no_skill_slot_required() const { return no_skill_slot_required; }
void SkillData::set_required_cp(int32_t p_cp) { required_cp = std::max(0, p_cp); }
int32_t SkillData::get_required_cp() const { return required_cp; }
void SkillData::set_skill_slot_forbid_tags(const godot::PackedStringArray &p_tags) { skill_slot_forbid_tags = p_tags; }
godot::PackedStringArray SkillData::get_skill_slot_forbid_tags() const { return skill_slot_forbid_tags; }

void SkillData::set_aoe_condition_id(const godot::String &p_id) { aoe_condition_id = p_id; }
godot::String SkillData::get_aoe_condition_id() const { return aoe_condition_id; }
void SkillData::set_hit_condition_id(const godot::String &p_id) { hit_condition_id = p_id; }
godot::String SkillData::get_hit_condition_id() const { return hit_condition_id; }
void SkillData::set_use_condition_id(const godot::String &p_id) { use_condition_id = p_id; }
godot::String SkillData::get_use_condition_id() const { return use_condition_id; }
void SkillData::set_reflect_condition_id(const godot::String &p_id) { reflect_condition_id = p_id; }
godot::String SkillData::get_reflect_condition_id() const { return reflect_condition_id; }
void SkillData::set_ignore_element_resist_actor_condition_id(const godot::String &p_id) { ignore_element_resist_actor_condition_id = p_id; }
godot::String SkillData::get_ignore_element_resist_actor_condition_id() const { return ignore_element_resist_actor_condition_id; }
void SkillData::set_ignore_element_resist_target_condition_id(const godot::String &p_id) { ignore_element_resist_target_condition_id = p_id; }
godot::String SkillData::get_ignore_element_resist_target_condition_id() const { return ignore_element_resist_target_condition_id; }
void SkillData::set_ignore_element_weakness_actor_condition_id(const godot::String &p_id) { ignore_element_weakness_actor_condition_id = p_id; }
godot::String SkillData::get_ignore_element_weakness_actor_condition_id() const { return ignore_element_weakness_actor_condition_id; }
void SkillData::set_ignore_element_weakness_target_condition_id(const godot::String &p_id) { ignore_element_weakness_target_condition_id = p_id; }
godot::String SkillData::get_ignore_element_weakness_target_condition_id() const { return ignore_element_weakness_target_condition_id; }
void SkillData::set_ignore_status_resist_actor_condition_id(const godot::String &p_id) { ignore_status_resist_actor_condition_id = p_id; }
godot::String SkillData::get_ignore_status_resist_actor_condition_id() const { return ignore_status_resist_actor_condition_id; }
void SkillData::set_ignore_status_resist_target_condition_id(const godot::String &p_id) { ignore_status_resist_target_condition_id = p_id; }
godot::String SkillData::get_ignore_status_resist_target_condition_id() const { return ignore_status_resist_target_condition_id; }
void SkillData::set_ignore_status_weakness_actor_condition_id(const godot::String &p_id) { ignore_status_weakness_actor_condition_id = p_id; }
godot::String SkillData::get_ignore_status_weakness_actor_condition_id() const { return ignore_status_weakness_actor_condition_id; }
void SkillData::set_ignore_status_weakness_target_condition_id(const godot::String &p_id) { ignore_status_weakness_target_condition_id = p_id; }
godot::String SkillData::get_ignore_status_weakness_target_condition_id() const { return ignore_status_weakness_target_condition_id; }

void SkillData::set_passive_condition_id(const godot::String &p_id) { passive_condition_id = p_id; }
godot::String SkillData::get_passive_condition_id() const { return passive_condition_id; }
void SkillData::set_required_jobs_for_passive(const godot::TypedArray<JobRequirementEntry> &p_reqs) { required_jobs_for_passive = p_reqs; }
godot::TypedArray<JobRequirementEntry> SkillData::get_required_jobs_for_passive() const { return required_jobs_for_passive; }
void SkillData::set_reset_on_new_game_plus(bool p_v) { reset_on_new_game_plus = p_v; }
bool SkillData::get_reset_on_new_game_plus() const { return reset_on_new_game_plus; }
void SkillData::set_effect_priority(int32_t p_priority) { effect_priority = p_priority; }
int32_t SkillData::get_effect_priority() const { return effect_priority; }
void SkillData::set_is_hidden(bool p_v) { is_hidden = p_v; }
bool SkillData::get_is_hidden() const { return is_hidden; }
void SkillData::set_stat_changes(const godot::Ref<StatModifierProfile> &p_profile) { stat_changes = p_profile; }
godot::Ref<StatModifierProfile> SkillData::get_stat_changes() const { return stat_changes; }
void SkillData::set_jammers(const godot::TypedArray<JammerEntry> &p_entries) { jammers = p_entries; }
godot::TypedArray<JammerEntry> SkillData::get_jammers() const { return jammers; }
bool SkillData::is_passive() const { return action_type == ACTION_TYPE_PASSIVE; }

void SkillData::set_map_common_event_id(const godot::String &p_id) { map_common_event_id = p_id.strip_edges(); }
godot::String SkillData::get_map_common_event_id() const { return map_common_event_id; }
void SkillData::set_battle_pre_common_event_id(const godot::String &p_id) { battle_pre_common_event_id = p_id.strip_edges(); }
godot::String SkillData::get_battle_pre_common_event_id() const { return battle_pre_common_event_id; }
void SkillData::set_battle_post_common_event_id(const godot::String &p_id) { battle_post_common_event_id = p_id.strip_edges(); }
godot::String SkillData::get_battle_post_common_event_id() const { return battle_post_common_event_id; }

void SkillData::set_battle_field_status_id(const godot::String &p_id) { battle_field_status_id = p_id.strip_edges(); }
godot::String SkillData::get_battle_field_status_id() const { return battle_field_status_id; }
void SkillData::set_react_on_enemy_defeat(bool p_v) { react_on_enemy_defeat = p_v; }
bool SkillData::get_react_on_enemy_defeat() const { return react_on_enemy_defeat; }
void SkillData::set_react_on_weakness(bool p_v) { react_on_weakness = p_v; }
bool SkillData::get_react_on_weakness() const { return react_on_weakness; }
void SkillData::set_react_on_critical(bool p_v) { react_on_critical = p_v; }
bool SkillData::get_react_on_critical() const { return react_on_critical; }
void SkillData::set_use_cutin(bool p_v) { use_cutin = p_v; }
bool SkillData::get_use_cutin() const { return use_cutin; }

void SkillData::set_status_effect_ids(const godot::PackedStringArray &p_ids) { status_effect_ids = p_ids; }
godot::PackedStringArray SkillData::get_status_effect_ids() const { return status_effect_ids; }
void SkillData::set_status_effect_chance(double p_chance) { status_effect_chance = std::clamp(p_chance, 0.0, 1.0); }
double SkillData::get_status_effect_chance() const { return status_effect_chance; }
void SkillData::set_status_effect_duration_override(int32_t p_turns) { status_effect_duration_override = std::max(0, p_turns); }
int32_t SkillData::get_status_effect_duration_override() const { return status_effect_duration_override; }

void SkillData::set_modifier_id(const godot::String &p_id) { modifier_id = p_id; }
godot::String SkillData::get_modifier_id() const { return modifier_id; }
void SkillData::set_modifier_name(const godot::String &p_name) { modifier_name = p_name; }
godot::String SkillData::get_modifier_name() const { return modifier_name; }
void SkillData::set_modifier_stat(int32_t p_stat) { modifier_stat = p_stat; }
int32_t SkillData::get_modifier_stat() const { return modifier_stat; }
void SkillData::set_modifier_multiplier(double p_multiplier) { modifier_multiplier = std::clamp(p_multiplier, 0.1, 5.0); }
double SkillData::get_modifier_multiplier() const { return modifier_multiplier; }
void SkillData::set_modifier_flat_bonus(int32_t p_bonus) { modifier_flat_bonus = p_bonus; }
int32_t SkillData::get_modifier_flat_bonus() const { return modifier_flat_bonus; }
void SkillData::set_modifier_flat_rate_bonus(double p_bonus) { modifier_flat_rate_bonus = p_bonus; }
double SkillData::get_modifier_flat_rate_bonus() const { return modifier_flat_rate_bonus; }
void SkillData::set_modifier_duration(int32_t p_duration) { modifier_duration = std::max(1, p_duration); }
int32_t SkillData::get_modifier_duration() const { return modifier_duration; }
void SkillData::set_modifier_chance(double p_chance) { modifier_chance = std::clamp(p_chance, 0.0, 1.0); }
double SkillData::get_modifier_chance() const { return modifier_chance; }

bool SkillData::has_modifier() const {
	return !modifier_id.is_empty() && modifier_stat != STAT_TYPE_NONE && modifier_duration > 0;
}

godot::Ref<BattleAction> SkillData::to_battle_action(
		int32_t p_actor_id,
		const godot::PackedInt32Array &p_target_ids) const {
	godot::Ref<BattleAction> action;
	action.instantiate();
	action->set_skill_id(skill_id);
	action->set_action_type(action_type);
	action->set_damage_type(damage_type);
	action->set_target_scope(target_scope);
	action->set_actor_id(p_actor_id);
	action->set_target_ids(p_target_ids);
	action->set_action_name(display_name);
	action->set_use_message(use_message);

	action->set_attack_stat_refs(attack_stat_refs);
	action->set_defense_stat_refs(defense_stat_refs);
	action->set_attack_power_multiplier(attack_power_multiplier);
	action->set_defense_power_multiplier(defense_power_multiplier);
	action->set_base_power(base_power);
	action->set_current_hp_power_rate(current_hp_power_rate);
	action->set_max_hp_power_rate(max_hp_power_rate);
	action->set_hp_damage_consumed_hp_multiplier(hp_damage_consumed_hp_multiplier);
	action->set_hp_damage_consumed_mp_multiplier(hp_damage_consumed_mp_multiplier);
	action->set_hp_damage_consumed_tp_multiplier(hp_damage_consumed_tp_multiplier);
	action->set_hp_damage_consumed_gold_multiplier(hp_damage_consumed_gold_multiplier);
	action->set_hp_damage_consumed_var_multiplier(hp_damage_consumed_var_multiplier);
	action->set_hp_effective_condition_id(hp_effective_condition_id);
	action->set_hp_effective_multiplier(hp_effective_multiplier);
	action->set_hp_max_damage(hp_max_damage);
	action->set_hp_damage_variance(hp_damage_variance);
	action->set_hp_damage_script(hp_damage_script);

	action->set_mp_attack_power_multiplier(mp_attack_power_multiplier);
	action->set_mp_defense_power_multiplier(mp_defense_power_multiplier);
	action->set_mp_base_power(mp_base_power);
	action->set_current_mp_power_rate(current_mp_power_rate);
	action->set_max_mp_power_rate(max_mp_power_rate);
	action->set_mp_damage_consumed_hp_multiplier(mp_damage_consumed_hp_multiplier);
	action->set_mp_damage_consumed_mp_multiplier(mp_damage_consumed_mp_multiplier);
	action->set_mp_damage_consumed_tp_multiplier(mp_damage_consumed_tp_multiplier);
	action->set_mp_damage_consumed_gold_multiplier(mp_damage_consumed_gold_multiplier);
	action->set_mp_damage_consumed_var_multiplier(mp_damage_consumed_var_multiplier);
	action->set_mp_effective_condition_id(mp_effective_condition_id);
	action->set_mp_effective_multiplier(mp_effective_multiplier);
	action->set_mp_max_damage(mp_max_damage);
	action->set_mp_damage_variance(mp_damage_variance);
	action->set_mp_damage_script(mp_damage_script);

	action->set_tp_attack_power_multiplier(tp_attack_power_multiplier);
	action->set_tp_defense_power_multiplier(tp_defense_power_multiplier);
	action->set_tp_base_power(tp_base_power);
	action->set_current_tp_power_rate(current_tp_power_rate);
	action->set_max_tp_power_rate(max_tp_power_rate);
	action->set_tp_damage_consumed_hp_multiplier(tp_damage_consumed_hp_multiplier);
	action->set_tp_damage_consumed_mp_multiplier(tp_damage_consumed_mp_multiplier);
	action->set_tp_damage_consumed_tp_multiplier(tp_damage_consumed_tp_multiplier);
	action->set_tp_damage_consumed_gold_multiplier(tp_damage_consumed_gold_multiplier);
	action->set_tp_damage_consumed_var_multiplier(tp_damage_consumed_var_multiplier);
	action->set_tp_effective_condition_id(tp_effective_condition_id);
	action->set_tp_effective_multiplier(tp_effective_multiplier);
	action->set_tp_max_damage(tp_max_damage);
	action->set_tp_damage_variance(tp_damage_variance);
	action->set_tp_damage_script(tp_damage_script);

	action->set_hp_cost(hp_cost);
	action->set_hp_cost_current_rate(hp_cost_current_rate);
	action->set_hp_cost_max_rate(hp_cost_max_rate);
	action->set_hp_cost_min(hp_cost_min);
	action->set_hp_cost_max(hp_cost_max);
	action->set_item_costs(item_costs);
	action->set_gold_cost(gold_cost);
	action->set_gold_cost_rate(gold_cost_rate);
	action->set_gold_cost_min(gold_cost_min);
	action->set_gold_cost_max(gold_cost_max);
	action->set_metal_bonus_hp_damage(metal_bonus_hp_damage);
	action->set_metal_bonus_mp_damage(metal_bonus_mp_damage);
	action->set_metal_bonus_tp_damage(metal_bonus_tp_damage);
	action->set_hp_damage_drain_rate(hp_damage_drain_rate);
	action->set_mp_damage_drain_rate(mp_damage_drain_rate);
	action->set_tp_damage_drain_rate(tp_damage_drain_rate);
	action->set_allow_overheal_hp(allow_overheal_hp);
	action->set_allow_overheal_mp(allow_overheal_mp);
	action->set_allow_overheal_tp(allow_overheal_tp);

	action->set_cost_reduction_tags(cost_reduction_tags);
	action->set_ignore_hp_cost_rate(ignore_hp_cost_rate);
	action->set_ignore_mp_cost_rate(ignore_mp_cost_rate);
	action->set_ignore_tp_cost_rate(ignore_tp_cost_rate);
	action->set_mp_cost(mp_cost);
	action->set_mp_cost_current_rate(mp_cost_current_rate);
	action->set_mp_cost_max_rate(mp_cost_max_rate);
	action->set_mp_cost_min(mp_cost_min);
	action->set_mp_cost_max(mp_cost_max);
	action->set_tp_cost(tp_cost);
	action->set_tp_cost_current_rate(tp_cost_current_rate);
	action->set_tp_cost_max_rate(tp_cost_max_rate);
	action->set_tp_cost_min(tp_cost_min);
	action->set_tp_cost_max(tp_cost_max);
	action->set_var_cost_key(var_cost_key);
	action->set_var_cost(var_cost);
	action->set_var_cost_rate(var_cost_rate);
	action->set_var_cost_min(var_cost_min);
	action->set_var_cost_max(var_cost_max);
	action->set_tp_gain(tp_gain);

	action->set_success_rate(success_rate);
	action->set_affected_by_hit_rate(affected_by_hit_rate);
	action->set_can_critical(can_critical);
	action->set_skill_critical_rate(skill_critical_rate);
	action->set_ignore_evasion(ignore_evasion);
	action->set_ignore_guard(ignore_guard);
	action->set_ignore_guard_state(ignore_guard_state);
	action->set_ignore_self_status_resistance(ignore_self_status_resistance);
	action->set_exclude_from_jammer(exclude_from_jammer);
	action->set_damage_rate_override(damage_rate_override);
	action->set_cover_type(cover_type);
	action->set_cover_turns(cover_turns);
	action->set_cover_hp_condition_id(cover_hp_condition_id);
	action->set_cover_min_hp_rate(cover_min_hp_rate);
	action->set_cover_damage_reduction(cover_damage_reduction);
	action->set_ignore_target_cover(ignore_target_cover);
	action->set_min_activations(min_activations);
	action->set_max_activations(max_activations);
	action->set_extra_activation_skill_type(extra_activation_skill_type);
	action->set_affected_by_weapon(affected_by_weapon);
	action->set_repeat_by_weapon_count(repeat_by_weapon_count);
	action->set_action_priority(action_priority);
	action->set_reserved_skill_id(reserved_skill_id);
	action->set_reserved_skill_turns(reserved_skill_turns);
	action->set_exp_gain_rate_modifier(exp_gain_rate_modifier);
	action->set_gold_gain_rate_modifier(gold_gain_rate_modifier);
	action->set_is_escape_skill(is_escape_skill);
	action->set_encounter_rate_modifier(encounter_rate_modifier);
	action->set_encounter_rate_modifier_steps(encounter_rate_modifier_steps);
	action->set_clear_actor_remaining_actions(clear_actor_remaining_actions);
	action->set_followup_skill_id(followup_skill_id);
	action->set_followup_skill_chance(followup_skill_chance);
	action->set_mimic_target_action(mimic_target_action);
	action->set_mimic_previous_action(mimic_previous_action);
	action->set_exclude_from_mimic(exclude_from_mimic);
	action->set_intimidate_target(intimidate_target);
	action->set_capture_target(capture_target);
	action->set_release_captured_skill(release_captured_skill);
	action->set_learn_target_skills(learn_target_skills);
	action->set_exclude_from_skill_learning(exclude_from_skill_learning);
	action->set_eat_target(eat_target);
	action->set_morph_target_to_item(morph_target_to_item);
	action->set_drop_rate_modifier(drop_rate_modifier);
	action->set_steal_trigger_rate(steal_trigger_rate);
	action->set_steal_success_rate_modifier(steal_success_rate_modifier);
	action->set_steal_gold_min(steal_gold_min);
	action->set_steal_gold_max(steal_gold_max);
	action->set_scan_target(scan_target);

	action->set_element_ids(element_ids);
	action->set_invert_element_resistance(invert_element_resistance);
	action->set_random_element_flag(random_element_flag);
	action->set_ignore_element_resistance_always(ignore_element_resistance_always);
	action->set_ignore_element_power_bonus(ignore_element_power_bonus);
	action->set_success_rate_depends_on_element_resistance(success_rate_depends_on_element_resistance);
	action->set_neutralize_resist_element_ids(neutralize_resist_element_ids);
	action->set_boost_weakness_element_ids(boost_weakness_element_ids);
	action->set_skill_tags(skill_tags);

	action->set_status_inflicts(status_inflicts);
	action->set_critical_status_inflicts(critical_status_inflicts);
	action->set_weakness_status_inflicts(weakness_status_inflicts);
	action->set_status_removes(status_removes);
	action->set_invalid_if_no_status_removed(invalid_if_no_status_removed);
	action->set_revive_target(revive_target);
	action->set_revive_fail_if_alive(revive_fail_if_alive);
	action->set_revive_status_inflicts(revive_status_inflicts);
	action->set_self_status_inflicts(self_status_inflicts);
	action->set_self_status_removes(self_status_removes);
	action->set_item_learn_skill_ids(learn_skill_ids);
	action->set_item_stat_change_entries(stat_change_entries);

	action->set_cooldown_turns(cooldown_turns);
	action->set_battle_cooldown(battle_cooldown);
	action->set_cooldown_tag(cooldown_tag);
	action->set_battle_field_status_id(battle_field_status_id);
	action->set_react_on_enemy_defeat(react_on_enemy_defeat);
	action->set_react_on_weakness(react_on_weakness);
	action->set_react_on_critical(react_on_critical);
	action->set_use_cutin(use_cutin);

	action->set_aoe_condition_id(aoe_condition_id);
	action->set_hit_condition_id(hit_condition_id);
	action->set_use_condition_id(use_condition_id);
	action->set_reflect_condition_id(reflect_condition_id);
	action->set_ignore_element_resist_actor_condition_id(ignore_element_resist_actor_condition_id);
	action->set_ignore_element_resist_target_condition_id(ignore_element_resist_target_condition_id);
	action->set_ignore_element_weakness_actor_condition_id(ignore_element_weakness_actor_condition_id);
	action->set_ignore_element_weakness_target_condition_id(ignore_element_weakness_target_condition_id);
	action->set_ignore_status_resist_actor_condition_id(ignore_status_resist_actor_condition_id);
	action->set_ignore_status_resist_target_condition_id(ignore_status_resist_target_condition_id);
	action->set_ignore_status_weakness_actor_condition_id(ignore_status_weakness_actor_condition_id);
	action->set_ignore_status_weakness_target_condition_id(ignore_status_weakness_target_condition_id);

	action->set_status_effect_ids(status_effect_ids);
	action->set_status_effect_chance(status_effect_chance);
	action->set_status_effect_duration_override(status_effect_duration_override);

	if (has_modifier()) {
		action->set_modifier_id(modifier_id);
		action->set_modifier_name(modifier_name.is_empty() ? display_name : modifier_name);
		action->set_modifier_stat(modifier_stat);
		action->set_modifier_multiplier(modifier_multiplier);
		action->set_modifier_flat_bonus(modifier_flat_bonus);
		action->set_modifier_flat_rate_bonus(modifier_flat_rate_bonus);
		action->set_modifier_duration(modifier_duration);
		action->set_modifier_chance(modifier_chance);
	}

	return action;
}

} // namespace hrpg
