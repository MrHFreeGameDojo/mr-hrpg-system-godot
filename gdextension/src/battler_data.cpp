#include "battler_data.h"

#include <algorithm>
#include <cmath>

namespace hrpg {

void BattlerData::_bind_methods() {
	using namespace godot;

#define BIND_INT_PROP(name, hint_range)                                                      \
	ClassDB::bind_method(D_METHOD("set_" #name, "value"), &BattlerData::set_##name);         \
	ClassDB::bind_method(D_METHOD("get_" #name), &BattlerData::get_##name);                  \
	ADD_PROPERTY(PropertyInfo(Variant::INT, #name, PROPERTY_HINT_RANGE, hint_range), "set_" #name, "get_" #name)

#define BIND_FLOAT_PROP(name, hint_range)                                                    \
	ClassDB::bind_method(D_METHOD("set_" #name, "value"), &BattlerData::set_##name);         \
	ClassDB::bind_method(D_METHOD("get_" #name), &BattlerData::get_##name);                  \
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, #name, PROPERTY_HINT_RANGE, hint_range), "set_" #name, "get_" #name)

	ADD_GROUP("Identity", "");
	ClassDB::bind_method(D_METHOD("set_battler_id", "id"), &BattlerData::set_battler_id);
	ClassDB::bind_method(D_METHOD("get_battler_id"), &BattlerData::get_battler_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "battler_id"), "set_battler_id", "get_battler_id");

	ClassDB::bind_method(D_METHOD("set_display_name", "name"), &BattlerData::set_display_name);
	ClassDB::bind_method(D_METHOD("get_display_name"), &BattlerData::get_display_name);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "display_name"), "set_display_name", "get_display_name");

	ClassDB::bind_method(D_METHOD("set_description", "description"), &BattlerData::set_description);
	ClassDB::bind_method(D_METHOD("get_description"), &BattlerData::get_description);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "description", PROPERTY_HINT_MULTILINE_TEXT), "set_description", "get_description");

	ClassDB::bind_method(D_METHOD("set_title_name", "title"), &BattlerData::set_title_name);
	ClassDB::bind_method(D_METHOD("get_title_name"), &BattlerData::get_title_name);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "title_name"), "set_title_name", "get_title_name");

	ClassDB::bind_method(D_METHOD("set_status_portrait_path", "path"), &BattlerData::set_status_portrait_path);
	ClassDB::bind_method(D_METHOD("get_status_portrait_path"), &BattlerData::get_status_portrait_path);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "status_portrait_path"), "set_status_portrait_path", "get_status_portrait_path");

	ClassDB::bind_method(D_METHOD("set_cutin_graphic_path", "path"), &BattlerData::set_cutin_graphic_path);
	ClassDB::bind_method(D_METHOD("get_cutin_graphic_path"), &BattlerData::get_cutin_graphic_path);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "cutin_graphic_path"), "set_cutin_graphic_path", "get_cutin_graphic_path");

	ClassDB::bind_method(D_METHOD("set_is_ally", "is_ally"), &BattlerData::set_is_ally);
	ClassDB::bind_method(D_METHOD("get_is_ally"), &BattlerData::get_is_ally);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "is_ally"), "set_is_ally", "get_is_ally");

	ClassDB::bind_method(D_METHOD("set_is_metal_body", "is_metal_body"), &BattlerData::set_is_metal_body);
	ClassDB::bind_method(D_METHOD("get_is_metal_body"), &BattlerData::get_is_metal_body);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "is_metal_body"), "set_is_metal_body", "get_is_metal_body");

	ClassDB::bind_method(D_METHOD("set_battle_start_status_ids", "ids"), &BattlerData::set_battle_start_status_ids);
	ClassDB::bind_method(D_METHOD("get_battle_start_status_ids"), &BattlerData::get_battle_start_status_ids);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "battle_start_status_ids"), "set_battle_start_status_ids", "get_battle_start_status_ids");

	ClassDB::bind_method(D_METHOD("set_walk_graphic_path", "path"), &BattlerData::set_walk_graphic_path);
	ClassDB::bind_method(D_METHOD("get_walk_graphic_path"), &BattlerData::get_walk_graphic_path);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "walk_graphic_path"), "set_walk_graphic_path", "get_walk_graphic_path");

	ClassDB::bind_method(D_METHOD("set_enemy_graphic_path", "path"), &BattlerData::set_enemy_graphic_path);
	ClassDB::bind_method(D_METHOD("get_enemy_graphic_path"), &BattlerData::get_enemy_graphic_path);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "enemy_graphic_path"), "set_enemy_graphic_path", "get_enemy_graphic_path");

	BIND_FLOAT_PROP(enemy_hue, "-180.0,180.0,1.0");
	BIND_FLOAT_PROP(enemy_saturation, "-100.0,100.0,1.0");
	BIND_FLOAT_PROP(enemy_brightness, "-100.0,100.0,1.0");
	BIND_FLOAT_PROP(enemy_red, "-100.0,100.0,1.0");
	BIND_FLOAT_PROP(enemy_green, "-100.0,100.0,1.0");
	BIND_FLOAT_PROP(enemy_blue, "-100.0,100.0,1.0");
	BIND_FLOAT_PROP(enemy_scale, "0.1,10.0,0.05");
	ClassDB::bind_method(D_METHOD("set_weapon_animation_set_id", "set_id"), &BattlerData::set_weapon_animation_set_id);
	ClassDB::bind_method(D_METHOD("get_weapon_animation_set_id"), &BattlerData::get_weapon_animation_set_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "weapon_animation_set_id"), "set_weapon_animation_set_id", "get_weapon_animation_set_id");

	ADD_GROUP("Level & Experience", "");
	BIND_INT_PROP(level, "0,999,1");
	BIND_INT_PROP(initial_level, "1,999,1");
	BIND_INT_PROP(max_level, "1,999,1");
	BIND_INT_PROP(lv0_min_offset, "-999,999,1");
	BIND_INT_PROP(lv0_max_offset, "-999,999,1");
	BIND_FLOAT_PROP(lv_min_variance, "0.0,10.0,0.01");
	BIND_FLOAT_PROP(lv_max_variance, "0.0,10.0,0.01");
	BIND_INT_PROP(enemy_min_level, "1,999,1");
	BIND_INT_PROP(enemy_max_level, "1,999,1");
	ClassDB::bind_method(D_METHOD("set_hide_name_suffix", "hide"), &BattlerData::set_hide_name_suffix);
	ClassDB::bind_method(D_METHOD("get_hide_name_suffix"), &BattlerData::get_hide_name_suffix);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "hide_name_suffix"), "set_hide_name_suffix", "get_hide_name_suffix");
	ClassDB::bind_method(D_METHOD("set_hide_name_level", "hide"), &BattlerData::set_hide_name_level);
	ClassDB::bind_method(D_METHOD("get_hide_name_level"), &BattlerData::get_hide_name_level);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "hide_name_level"), "set_hide_name_level", "get_hide_name_level");
	ClassDB::bind_method(D_METHOD("set_ignore_battle_difficulty", "ignore"), &BattlerData::set_ignore_battle_difficulty);
	ClassDB::bind_method(D_METHOD("get_ignore_battle_difficulty"), &BattlerData::get_ignore_battle_difficulty);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "ignore_battle_difficulty"), "set_ignore_battle_difficulty", "get_ignore_battle_difficulty");
	ClassDB::bind_method(D_METHOD("set_summon_tag", "tag"), &BattlerData::set_summon_tag);
	ClassDB::bind_method(D_METHOD("get_summon_tag"), &BattlerData::get_summon_tag);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "summon_tag"), "set_summon_tag", "get_summon_tag");
	ClassDB::bind_method(D_METHOD("set_defeat_effect", "effect"), &BattlerData::set_defeat_effect);
	ClassDB::bind_method(D_METHOD("get_defeat_effect"), &BattlerData::get_defeat_effect);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "defeat_effect", PROPERTY_HINT_ENUM, "Normal:0,Boss:1,Instant:2,Keep:3"), "set_defeat_effect", "get_defeat_effect");
	BIND_CONSTANT(DEFEAT_EFFECT_NORMAL);
	BIND_CONSTANT(DEFEAT_EFFECT_BOSS);
	BIND_CONSTANT(DEFEAT_EFFECT_INSTANT);
	BIND_CONSTANT(DEFEAT_EFFECT_KEEP);

	ClassDB::bind_method(D_METHOD("set_encyclopedia_display_name", "name"), &BattlerData::set_encyclopedia_display_name);
	ClassDB::bind_method(D_METHOD("get_encyclopedia_display_name"), &BattlerData::get_encyclopedia_display_name);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "encyclopedia_display_name"), "set_encyclopedia_display_name", "get_encyclopedia_display_name");

	ClassDB::bind_method(D_METHOD("set_encyclopedia_shared_battler_id", "id"), &BattlerData::set_encyclopedia_shared_battler_id);
	ClassDB::bind_method(D_METHOD("get_encyclopedia_shared_battler_id"), &BattlerData::get_encyclopedia_shared_battler_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "encyclopedia_shared_battler_id"), "set_encyclopedia_shared_battler_id", "get_encyclopedia_shared_battler_id");

	ClassDB::bind_method(D_METHOD("set_encyclopedia_extra_descriptions", "entries"), &BattlerData::set_encyclopedia_extra_descriptions);
	ClassDB::bind_method(D_METHOD("get_encyclopedia_extra_descriptions"), &BattlerData::get_encyclopedia_extra_descriptions);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "encyclopedia_extra_descriptions"), "set_encyclopedia_extra_descriptions", "get_encyclopedia_extra_descriptions");

	ClassDB::bind_method(D_METHOD("set_encyclopedia_category_tag", "tag"), &BattlerData::set_encyclopedia_category_tag);
	ClassDB::bind_method(D_METHOD("get_encyclopedia_category_tag"), &BattlerData::get_encyclopedia_category_tag);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "encyclopedia_category_tag"), "set_encyclopedia_category_tag", "get_encyclopedia_category_tag");

	ClassDB::bind_method(D_METHOD("set_encyclopedia_category_display_name", "name"), &BattlerData::set_encyclopedia_category_display_name);
	ClassDB::bind_method(D_METHOD("get_encyclopedia_category_display_name"), &BattlerData::get_encyclopedia_category_display_name);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "encyclopedia_category_display_name"), "set_encyclopedia_category_display_name", "get_encyclopedia_category_display_name");
	ClassDB::bind_method(D_METHOD("set_disable_exp_level_diff_correction", "disable"), &BattlerData::set_disable_exp_level_diff_correction);
	ClassDB::bind_method(D_METHOD("get_disable_exp_level_diff_correction"), &BattlerData::get_disable_exp_level_diff_correction);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "disable_exp_level_diff_correction"), "set_disable_exp_level_diff_correction", "get_disable_exp_level_diff_correction");
	ClassDB::bind_method(D_METHOD("set_disable_gold_level_diff_correction", "disable"), &BattlerData::set_disable_gold_level_diff_correction);
	ClassDB::bind_method(D_METHOD("get_disable_gold_level_diff_correction"), &BattlerData::get_disable_gold_level_diff_correction);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "disable_gold_level_diff_correction"), "set_disable_gold_level_diff_correction", "get_disable_gold_level_diff_correction");
	BIND_INT_PROP(experience, "0,99999999,1");
	ClassDB::bind_method(D_METHOD("set_level_reference_battler_id", "battler_id"), &BattlerData::set_level_reference_battler_id);
	ClassDB::bind_method(D_METHOD("get_level_reference_battler_id"), &BattlerData::get_level_reference_battler_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "level_reference_battler_id"), "set_level_reference_battler_id", "get_level_reference_battler_id");
	BIND_FLOAT_PROP(exp_coeff_a, "0.0,10000.0,0.1");
	BIND_FLOAT_PROP(exp_coeff_b, "0.0,10000.0,0.1");
	BIND_FLOAT_PROP(exp_coeff_c, "0.0,100000.0,0.1");
	BIND_INT_PROP(reward_exp, "0,999999,1");
	BIND_FLOAT_PROP(reward_exp_coeff_a, "0.0,10000.0,0.001");
	BIND_FLOAT_PROP(reward_exp_coeff_b, "0.0,10000.0,0.001");
	BIND_INT_PROP(reward_gold, "0,999999,1");
	BIND_FLOAT_PROP(reward_gold_coeff_a, "0.0,10000.0,0.001");
	BIND_FLOAT_PROP(reward_gold_coeff_b, "0.0,10000.0,0.001");
	ClassDB::bind_method(D_METHOD("calculate_required_exp", "level"), &BattlerData::calculate_required_exp);
	ClassDB::bind_method(D_METHOD("calculate_cumulative_exp", "target_level"), &BattlerData::calculate_cumulative_exp);
	ClassDB::bind_method(D_METHOD("calculate_reward_exp", "level"), &BattlerData::calculate_reward_exp);
	ClassDB::bind_method(D_METHOD("calculate_reward_gold", "level"), &BattlerData::calculate_reward_gold);

	ADD_GROUP("Resources", "");
	BIND_INT_PROP(max_hp, "1,999999,1");
	BIND_INT_PROP(max_mp, "0,99999,1");
	BIND_INT_PROP(max_tp, "0,9999,1");
	BIND_INT_PROP(initial_tp, "0,9999,1");

	ADD_GROUP("Stats", "");
	BIND_INT_PROP(attack, "0,9999,1");
	BIND_INT_PROP(defense, "0,9999,1");
	BIND_INT_PROP(magic_attack, "0,9999,1");
	BIND_INT_PROP(magic_defense, "0,9999,1");
	BIND_INT_PROP(agility, "1,9999,1");

	ADD_GROUP("Custom Stats", "custom_stat_");
	BIND_INT_PROP(custom_stat_1, "-9999,9999,1");
	BIND_INT_PROP(custom_stat_2, "-9999,9999,1");
	BIND_INT_PROP(custom_stat_3, "-9999,9999,1");
	BIND_INT_PROP(custom_stat_4, "-9999,9999,1");
	BIND_INT_PROP(custom_stat_5, "-9999,9999,1");

	ADD_GROUP("Growth Per Level (Decimal)", "");
	BIND_FLOAT_PROP(max_hp_growth, "0.0,9999.0,0.01");
	BIND_FLOAT_PROP(max_mp_growth, "0.0,999.0,0.01");
	BIND_FLOAT_PROP(attack_growth, "0.0,999.0,0.01");
	BIND_FLOAT_PROP(defense_growth, "0.0,999.0,0.01");
	BIND_FLOAT_PROP(magic_attack_growth, "0.0,999.0,0.01");
	BIND_FLOAT_PROP(magic_defense_growth, "0.0,999.0,0.01");
	BIND_FLOAT_PROP(agility_growth, "0.0,999.0,0.01");
	BIND_FLOAT_PROP(custom_stat_1_growth, "-999.0,999.0,0.01");
	BIND_FLOAT_PROP(custom_stat_2_growth, "-999.0,999.0,0.01");
	BIND_FLOAT_PROP(custom_stat_3_growth, "-999.0,999.0,0.01");
	BIND_FLOAT_PROP(custom_stat_4_growth, "-999.0,999.0,0.01");
	BIND_FLOAT_PROP(custom_stat_5_growth, "-999.0,999.0,0.01");

	ADD_GROUP("Physical Combat Rates", "");
	BIND_FLOAT_PROP(hit_rate, "0.0,2.0,0.01");
	BIND_FLOAT_PROP(evasion_rate, "0.0,1.0,0.01");
	BIND_FLOAT_PROP(critical_rate, "0.0,1.0,0.01");
	BIND_FLOAT_PROP(guard_rate, "0.0,1.0,0.01");

	ADD_GROUP("Effect & Cost Rates", "");
	BIND_FLOAT_PROP(physical_damage_bonus_rate, "-0.9,10.0,0.01");
	BIND_FLOAT_PROP(magic_damage_bonus_rate, "-0.9,10.0,0.01");
	BIND_FLOAT_PROP(heal_bonus_rate, "-0.9,10.0,0.01");
	BIND_FLOAT_PROP(item_effect_rate, "-1.0,10.0,0.01");
	BIND_FLOAT_PROP(hp_cost_reduction_rate, "0.0,1.0,0.01");
	BIND_FLOAT_PROP(mp_cost_reduction_rate, "0.0,1.0,0.01");
	BIND_FLOAT_PROP(tp_cost_reduction_rate, "0.0,1.0,0.01");
	ClassDB::bind_method(D_METHOD("set_cost_reduction_tags", "tags"), &BattlerData::set_cost_reduction_tags);
	ClassDB::bind_method(D_METHOD("get_cost_reduction_tags"), &BattlerData::get_cost_reduction_tags);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "cost_reduction_tags"), "set_cost_reduction_tags", "get_cost_reduction_tags");
	BIND_FLOAT_PROP(tp_charge_rate, "-1.0,10.0,0.01");

	ADD_GROUP("Reflection & Multi-Action", "");
	BIND_FLOAT_PROP(physical_skill_reflect_rate, "0.0,1.0,0.01");
	BIND_FLOAT_PROP(magic_skill_reflect_rate, "0.0,1.0,0.01");
	BIND_FLOAT_PROP(extra_action_chance, "0.0,1.0,0.01");
	BIND_INT_PROP(extra_action_roll_count, "0,10,1");
	BIND_INT_PROP(extra_action_guaranteed, "0,10,1");

	ADD_GROUP("Tags & Attack Properties", "");
	ClassDB::bind_method(D_METHOD("set_skill_tags", "tags"), &BattlerData::set_skill_tags);
	ClassDB::bind_method(D_METHOD("get_skill_tags"), &BattlerData::get_skill_tags);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "skill_tags"), "set_skill_tags", "get_skill_tags");

	ClassDB::bind_method(D_METHOD("set_equipment_tags", "tags"), &BattlerData::set_equipment_tags);
	ClassDB::bind_method(D_METHOD("get_equipment_tags"), &BattlerData::get_equipment_tags);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "equipment_tags"), "set_equipment_tags", "get_equipment_tags");

	ClassDB::bind_method(D_METHOD("set_attack_element_ids", "elements"), &BattlerData::set_attack_element_ids);
	ClassDB::bind_method(D_METHOD("get_attack_element_ids"), &BattlerData::get_attack_element_ids);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "attack_element_ids"), "set_attack_element_ids", "get_attack_element_ids");

	ClassDB::bind_method(D_METHOD("set_attack_status_inflicts", "entries"), &BattlerData::set_attack_status_inflicts);
	ClassDB::bind_method(D_METHOD("get_attack_status_inflicts"), &BattlerData::get_attack_status_inflicts);
	const String inflict_array_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":StatusInflictEntry";
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "attack_status_inflicts", PROPERTY_HINT_ARRAY_TYPE, inflict_array_hint), "set_attack_status_inflicts", "get_attack_status_inflicts");

	ADD_GROUP("Elements & Status Resistances", "");
	ClassDB::bind_method(D_METHOD("set_element_resistances", "dict"), &BattlerData::set_element_resistances);
	ClassDB::bind_method(D_METHOD("get_element_resistances"), &BattlerData::get_element_resistances);
	ADD_PROPERTY(PropertyInfo(Variant::DICTIONARY, "element_resistances"), "set_element_resistances", "get_element_resistances");

	ClassDB::bind_method(D_METHOD("set_element_power_bonuses", "dict"), &BattlerData::set_element_power_bonuses);
	ClassDB::bind_method(D_METHOD("get_element_power_bonuses"), &BattlerData::get_element_power_bonuses);
	ADD_PROPERTY(PropertyInfo(Variant::DICTIONARY, "element_power_bonuses"), "set_element_power_bonuses", "get_element_power_bonuses");

	ClassDB::bind_method(D_METHOD("set_status_resistances", "dict"), &BattlerData::set_status_resistances);
	ClassDB::bind_method(D_METHOD("get_status_resistances"), &BattlerData::get_status_resistances);
	ADD_PROPERTY(PropertyInfo(Variant::DICTIONARY, "status_resistances"), "set_status_resistances", "get_status_resistances");

	ADD_GROUP("Ally Equipment & EP", "");
	BIND_INT_PROP(base_ep, "0,9999,1");
	BIND_FLOAT_PROP(ep_growth, "0.0,999.0,0.01");
	BIND_INT_PROP(base_cp, "0,99999,1");
	BIND_FLOAT_PROP(cp_growth, "0.0,9999.0,0.01");
	BIND_INT_PROP(base_job_points, "0,99999,1");
	BIND_FLOAT_PROP(job_point_growth, "0.0,9999.0,0.01");
	BIND_INT_PROP(max_skill_slots, "0,999,1");
	ClassDB::bind_method(D_METHOD("set_initial_equipment", "dict"), &BattlerData::set_initial_equipment);
	ClassDB::bind_method(D_METHOD("get_initial_equipment"), &BattlerData::get_initial_equipment);
	ADD_PROPERTY(PropertyInfo(Variant::DICTIONARY, "initial_equipment"), "set_initial_equipment", "get_initial_equipment");
	ClassDB::bind_method(D_METHOD("set_weapon_equipable_slot_ids", "slot_ids"), &BattlerData::set_weapon_equipable_slot_ids);
	ClassDB::bind_method(D_METHOD("get_weapon_equipable_slot_ids"), &BattlerData::get_weapon_equipable_slot_ids);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "weapon_equipable_slot_ids"), "set_weapon_equipable_slot_ids", "get_weapon_equipable_slot_ids");
	ClassDB::bind_method(D_METHOD("set_locked_equipment_slot_ids", "slot_ids"), &BattlerData::set_locked_equipment_slot_ids);
	ClassDB::bind_method(D_METHOD("get_locked_equipment_slot_ids"), &BattlerData::get_locked_equipment_slot_ids);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "locked_equipment_slot_ids"), "set_locked_equipment_slot_ids", "get_locked_equipment_slot_ids");
	ClassDB::bind_method(D_METHOD("is_equipment_slot_locked", "slot_id"), &BattlerData::is_equipment_slot_locked);
	ClassDB::bind_method(D_METHOD("set_equipment_slot_locked", "slot_id", "locked"), &BattlerData::set_equipment_slot_locked);
	ClassDB::bind_method(D_METHOD("set_map_face_id", "face_id"), &BattlerData::set_map_face_id);
	ClassDB::bind_method(D_METHOD("get_map_face_id"), &BattlerData::get_map_face_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "map_face_id"), "set_map_face_id", "get_map_face_id");
	ClassDB::bind_method(D_METHOD("set_battle_face_id", "face_id"), &BattlerData::set_battle_face_id);
	ClassDB::bind_method(D_METHOD("get_battle_face_id"), &BattlerData::get_battle_face_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "battle_face_id"), "set_battle_face_id", "get_battle_face_id");
	BIND_INT_PROP(max_item_slots, "0,99,1");
	ClassDB::bind_method(D_METHOD("set_auto_battle_ai", "enabled"), &BattlerData::set_auto_battle_ai);
	ClassDB::bind_method(D_METHOD("get_auto_battle_ai"), &BattlerData::get_auto_battle_ai);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "auto_battle_ai"), "set_auto_battle_ai", "get_auto_battle_ai");
	ClassDB::bind_method(D_METHOD("set_always_auto_battle", "enabled"), &BattlerData::set_always_auto_battle);
	ClassDB::bind_method(D_METHOD("get_always_auto_battle"), &BattlerData::get_always_auto_battle);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "always_auto_battle"), "set_always_auto_battle", "get_always_auto_battle");
	ClassDB::bind_method(D_METHOD("set_lock_auto_tactic", "locked"), &BattlerData::set_lock_auto_tactic);
	ClassDB::bind_method(D_METHOD("get_lock_auto_tactic"), &BattlerData::get_lock_auto_tactic);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "lock_auto_tactic"), "set_lock_auto_tactic", "get_lock_auto_tactic");

	ADD_GROUP("Skills", "");
	ClassDB::bind_method(D_METHOD("set_learnable_skills", "entries"), &BattlerData::set_learnable_skills);
	ClassDB::bind_method(D_METHOD("get_learnable_skills"), &BattlerData::get_learnable_skills);
	const String learn_array_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":SkillLearnEntry";
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "learnable_skills", PROPERTY_HINT_ARRAY_TYPE, learn_array_hint), "set_learnable_skills", "get_learnable_skills");

	ClassDB::bind_method(D_METHOD("set_learnable_masteries", "entries"), &BattlerData::set_learnable_masteries);
	ClassDB::bind_method(D_METHOD("get_learnable_masteries"), &BattlerData::get_learnable_masteries);
	const String mastery_learn_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":BattlerMasteryLearnEntry";
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "learnable_masteries", PROPERTY_HINT_ARRAY_TYPE, mastery_learn_hint), "set_learnable_masteries", "get_learnable_masteries");

	ADD_GROUP("Jobs", "");
	const String init_job_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":BattlerInitialJobEntry";
	ClassDB::bind_method(D_METHOD("set_initial_jobs", "entries"), &BattlerData::set_initial_jobs);
	ClassDB::bind_method(D_METHOD("get_initial_jobs"), &BattlerData::get_initial_jobs);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "initial_jobs", PROPERTY_HINT_ARRAY_TYPE, init_job_hint), "set_initial_jobs", "get_initial_jobs");

	ClassDB::bind_method(D_METHOD("set_job_change_allowed_tags", "tags"), &BattlerData::set_job_change_allowed_tags);
	ClassDB::bind_method(D_METHOD("get_job_change_allowed_tags"), &BattlerData::get_job_change_allowed_tags);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "job_change_allowed_tags"), "set_job_change_allowed_tags", "get_job_change_allowed_tags");

	ClassDB::bind_method(D_METHOD("set_job_lock_tags", "tags"), &BattlerData::set_job_lock_tags);
	ClassDB::bind_method(D_METHOD("get_job_lock_tags"), &BattlerData::get_job_lock_tags);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "job_lock_tags"), "set_job_lock_tags", "get_job_lock_tags");

	ClassDB::bind_method(D_METHOD("set_forbidden_job_ids", "ids"), &BattlerData::set_forbidden_job_ids);
	ClassDB::bind_method(D_METHOD("get_forbidden_job_ids"), &BattlerData::get_forbidden_job_ids);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "forbidden_job_ids"), "set_forbidden_job_ids", "get_forbidden_job_ids");

	ClassDB::bind_method(D_METHOD("set_forbid_job_change", "forbid"), &BattlerData::set_forbid_job_change);
	ClassDB::bind_method(D_METHOD("get_forbid_job_change"), &BattlerData::get_forbid_job_change);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "forbid_job_change"), "set_forbid_job_change", "get_forbid_job_change");

	ClassDB::bind_method(D_METHOD("set_reset_on_new_game_plus", "reset"), &BattlerData::set_reset_on_new_game_plus);
	ClassDB::bind_method(D_METHOD("get_reset_on_new_game_plus"), &BattlerData::get_reset_on_new_game_plus);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "reset_on_new_game_plus"), "set_reset_on_new_game_plus", "get_reset_on_new_game_plus");

	ClassDB::bind_method(D_METHOD("set_skill_ids", "skill_ids"), &BattlerData::set_skill_ids);
	ClassDB::bind_method(D_METHOD("get_skill_ids"), &BattlerData::get_skill_ids);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "skill_ids"), "set_skill_ids", "get_skill_ids");

	ClassDB::bind_method(D_METHOD("set_skills", "skills"), &BattlerData::set_skills);
	ClassDB::bind_method(D_METHOD("get_skills"), &BattlerData::get_skills);
	const String skill_array_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":SkillData";
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "skills", PROPERTY_HINT_ARRAY_TYPE, skill_array_hint), "set_skills", "get_skills");

	ADD_GROUP("Enemy Action Patterns", "");
	ClassDB::bind_method(D_METHOD("set_action_patterns", "patterns"), &BattlerData::set_action_patterns);
	ClassDB::bind_method(D_METHOD("get_action_patterns"), &BattlerData::get_action_patterns);
	const String pattern_array_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":EnemyActionPattern";
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "action_patterns", PROPERTY_HINT_ARRAY_TYPE, pattern_array_hint), "set_action_patterns", "get_action_patterns");

	ADD_GROUP("Enemy Special & Drops", "");
	BIND_FLOAT_PROP(intimidate_effectiveness, "0.0,10.0,0.01");
	ClassDB::bind_method(D_METHOD("set_capture_skill_id", "id"), &BattlerData::set_capture_skill_id);
	ClassDB::bind_method(D_METHOD("get_capture_skill_id"), &BattlerData::get_capture_skill_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "capture_skill_id"), "set_capture_skill_id", "get_capture_skill_id");
	BIND_FLOAT_PROP(capture_rate, "0.0,1.0,0.01");
	ClassDB::bind_method(D_METHOD("set_eat_skill_id", "id"), &BattlerData::set_eat_skill_id);
	ClassDB::bind_method(D_METHOD("get_eat_skill_id"), &BattlerData::get_eat_skill_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "eat_skill_id"), "set_eat_skill_id", "get_eat_skill_id");
	BIND_FLOAT_PROP(eat_rate, "0.0,1.0,0.01");
	ClassDB::bind_method(D_METHOD("set_steal_immune", "immune"), &BattlerData::set_steal_immune);
	ClassDB::bind_method(D_METHOD("get_steal_immune"), &BattlerData::get_steal_immune);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "steal_immune"), "set_steal_immune", "get_steal_immune");

	const String drop_array_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":DropItemEntry";
	ClassDB::bind_method(D_METHOD("set_drop_items", "entries"), &BattlerData::set_drop_items);
	ClassDB::bind_method(D_METHOD("get_drop_items"), &BattlerData::get_drop_items);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "drop_items", PROPERTY_HINT_ARRAY_TYPE, drop_array_hint), "set_drop_items", "get_drop_items");

	ClassDB::bind_method(D_METHOD("set_steal_items", "entries"), &BattlerData::set_steal_items);
	ClassDB::bind_method(D_METHOD("get_steal_items"), &BattlerData::get_steal_items);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "steal_items", PROPERTY_HINT_ARRAY_TYPE, drop_array_hint), "set_steal_items", "get_steal_items");

	ClassDB::bind_method(D_METHOD("set_item_morph_items", "entries"), &BattlerData::set_item_morph_items);
	ClassDB::bind_method(D_METHOD("get_item_morph_items"), &BattlerData::get_item_morph_items);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "item_morph_items", PROPERTY_HINT_ARRAY_TYPE, drop_array_hint), "set_item_morph_items", "get_item_morph_items");

	ADD_GROUP("Enemy Full Heal, Shield, Scan & Initiative", "");
	BIND_INT_PROP(enemy_auto_full_heal_interval, "0,999,1");
	BIND_INT_PROP(enemy_full_heal_block_base, "0,99999999,1");
	BIND_FLOAT_PROP(enemy_full_heal_block_growth, "0.0,999999.0,0.1");
	ClassDB::bind_method(D_METHOD("set_enemy_full_heal_animation_set_id", "id"), &BattlerData::set_enemy_full_heal_animation_set_id);
	ClassDB::bind_method(D_METHOD("get_enemy_full_heal_animation_set_id"), &BattlerData::get_enemy_full_heal_animation_set_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "enemy_full_heal_animation_set_id"), "set_enemy_full_heal_animation_set_id", "get_enemy_full_heal_animation_set_id");
	ClassDB::bind_method(D_METHOD("set_enemy_shield_break_status_id", "id"), &BattlerData::set_enemy_shield_break_status_id);
	ClassDB::bind_method(D_METHOD("get_enemy_shield_break_status_id"), &BattlerData::get_enemy_shield_break_status_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "enemy_shield_break_status_id"), "set_enemy_shield_break_status_id", "get_enemy_shield_break_status_id");
	BIND_INT_PROP(enemy_shield_max, "0,999,1");
	ClassDB::bind_method(D_METHOD("set_enemy_shield_break_animation_set_id", "id"), &BattlerData::set_enemy_shield_break_animation_set_id);
	ClassDB::bind_method(D_METHOD("get_enemy_shield_break_animation_set_id"), &BattlerData::get_enemy_shield_break_animation_set_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "enemy_shield_break_animation_set_id"), "set_enemy_shield_break_animation_set_id", "get_enemy_shield_break_animation_set_id");
	ClassDB::bind_method(D_METHOD("set_scan_immune", "immune"), &BattlerData::set_scan_immune);
	ClassDB::bind_method(D_METHOD("get_scan_immune"), &BattlerData::get_scan_immune);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "scan_immune"), "set_scan_immune", "get_scan_immune");
	BIND_FLOAT_PROP(preemptive_rate_bonus, "-10.0,10.0,0.01");

	ADD_GROUP("Jammers", "");
	ClassDB::bind_method(D_METHOD("set_jammers", "entries"), &BattlerData::set_jammers);
	ClassDB::bind_method(D_METHOD("get_jammers"), &BattlerData::get_jammers);
	const String jammer_array_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":JammerEntry";
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "jammers", PROPERTY_HINT_ARRAY_TYPE, jammer_array_hint), "set_jammers", "get_jammers");

#undef BIND_INT_PROP
#undef BIND_FLOAT_PROP
}

void BattlerData::set_battler_id(const godot::String &p_id) { battler_id = p_id; }
godot::String BattlerData::get_battler_id() const { return battler_id; }
void BattlerData::set_display_name(const godot::String &p_name) { display_name = p_name; }
godot::String BattlerData::get_display_name() const { return display_name; }
void BattlerData::set_description(const godot::String &p_desc) { description = p_desc; }
godot::String BattlerData::get_description() const { return description; }
void BattlerData::set_title_name(const godot::String &p_title) { title_name = p_title; }
godot::String BattlerData::get_title_name() const { return title_name; }
void BattlerData::set_status_portrait_path(const godot::String &p_path) { status_portrait_path = p_path.strip_edges(); }
godot::String BattlerData::get_status_portrait_path() const { return status_portrait_path; }
void BattlerData::set_cutin_graphic_path(const godot::String &p_path) { cutin_graphic_path = p_path.strip_edges(); }
godot::String BattlerData::get_cutin_graphic_path() const { return cutin_graphic_path; }
void BattlerData::set_is_ally(bool p_is_ally) {
	is_ally = p_is_ally;
	if (is_ally && level < 1) {
		level = 1;
	}
}
bool BattlerData::get_is_ally() const { return is_ally; }
void BattlerData::set_is_metal_body(bool p_v) { is_metal_body = p_v; }
bool BattlerData::get_is_metal_body() const { return is_metal_body; }
void BattlerData::set_battle_start_status_ids(const godot::PackedStringArray &p_ids) { battle_start_status_ids = p_ids; }
godot::PackedStringArray BattlerData::get_battle_start_status_ids() const { return battle_start_status_ids; }
void BattlerData::set_walk_graphic_path(const godot::String &p_path) { walk_graphic_path = p_path; }
godot::String BattlerData::get_walk_graphic_path() const { return walk_graphic_path; }
void BattlerData::set_enemy_graphic_path(const godot::String &p_path) { enemy_graphic_path = p_path; }
godot::String BattlerData::get_enemy_graphic_path() const { return enemy_graphic_path; }
void BattlerData::set_enemy_hue(double p_v) { enemy_hue = std::clamp(p_v, -180.0, 180.0); }
double BattlerData::get_enemy_hue() const { return enemy_hue; }
void BattlerData::set_enemy_saturation(double p_v) { enemy_saturation = std::clamp(p_v, -100.0, 100.0); }
double BattlerData::get_enemy_saturation() const { return enemy_saturation; }
void BattlerData::set_enemy_brightness(double p_v) { enemy_brightness = std::clamp(p_v, -100.0, 100.0); }
double BattlerData::get_enemy_brightness() const { return enemy_brightness; }
void BattlerData::set_enemy_red(double p_v) { enemy_red = std::clamp(p_v, -100.0, 100.0); }
double BattlerData::get_enemy_red() const { return enemy_red; }
void BattlerData::set_enemy_green(double p_v) { enemy_green = std::clamp(p_v, -100.0, 100.0); }
double BattlerData::get_enemy_green() const { return enemy_green; }
void BattlerData::set_enemy_blue(double p_v) { enemy_blue = std::clamp(p_v, -100.0, 100.0); }
double BattlerData::get_enemy_blue() const { return enemy_blue; }
void BattlerData::set_enemy_scale(double p_v) { enemy_scale = std::clamp(p_v, 0.1, 10.0); }
double BattlerData::get_enemy_scale() const { return enemy_scale; }
void BattlerData::set_weapon_animation_set_id(const godot::String &p_id) { weapon_animation_set_id = p_id.strip_edges(); }
godot::String BattlerData::get_weapon_animation_set_id() const { return weapon_animation_set_id; }

void BattlerData::set_level(int32_t p_level) { level = std::clamp(p_level, is_ally ? 1 : 0, 999); }
int32_t BattlerData::get_level() const { return level; }
void BattlerData::set_initial_level(int32_t p_level) { initial_level = std::max(1, p_level); }
int32_t BattlerData::get_initial_level() const { return initial_level; }
void BattlerData::set_max_level(int32_t p_level) { max_level = std::max(1, p_level); }
int32_t BattlerData::get_max_level() const { return max_level; }
void BattlerData::set_experience(int32_t p_exp) { experience = std::max(0, p_exp); }
int32_t BattlerData::get_experience() const { return experience; }
void BattlerData::set_exp_coeff_a(double p_v) { exp_coeff_a = std::max(0.0, p_v); }
double BattlerData::get_exp_coeff_a() const { return exp_coeff_a; }
void BattlerData::set_exp_coeff_b(double p_v) { exp_coeff_b = std::max(0.0, p_v); }
double BattlerData::get_exp_coeff_b() const { return exp_coeff_b; }
void BattlerData::set_exp_coeff_c(double p_v) { exp_coeff_c = std::max(0.0, p_v); }
double BattlerData::get_exp_coeff_c() const { return exp_coeff_c; }
void BattlerData::set_reward_exp(int32_t p_exp) { reward_exp = std::max(0, p_exp); }
int32_t BattlerData::get_reward_exp() const { return reward_exp; }
void BattlerData::set_reward_exp_coeff_a(double p_v) { reward_exp_coeff_a = std::max(0.0, p_v); }
double BattlerData::get_reward_exp_coeff_a() const { return reward_exp_coeff_a; }
void BattlerData::set_reward_exp_coeff_b(double p_v) { reward_exp_coeff_b = std::max(0.0, p_v); }
double BattlerData::get_reward_exp_coeff_b() const { return reward_exp_coeff_b; }
void BattlerData::set_reward_gold(int32_t p_gold) { reward_gold = std::max(0, p_gold); }
int32_t BattlerData::get_reward_gold() const { return reward_gold; }
void BattlerData::set_reward_gold_coeff_a(double p_v) { reward_gold_coeff_a = std::max(0.0, p_v); }
double BattlerData::get_reward_gold_coeff_a() const { return reward_gold_coeff_a; }
void BattlerData::set_reward_gold_coeff_b(double p_v) { reward_gold_coeff_b = std::max(0.0, p_v); }
double BattlerData::get_reward_gold_coeff_b() const { return reward_gold_coeff_b; }

int64_t BattlerData::calculate_required_exp(int32_t p_level) const {
	const double lv = static_cast<double>(std::max(1, p_level));
	const double required = exp_coeff_a * lv * lv + exp_coeff_b * lv + exp_coeff_c;
	const long long rounded = std::llround(required);
	return std::max<int64_t>(1, static_cast<int64_t>(rounded));
}

int64_t BattlerData::calculate_cumulative_exp(int32_t p_target_level) const {
	if (p_target_level <= 1) {
		return 0;
	}
	int64_t total = 0;
	for (int32_t lv = 1; lv < p_target_level; ++lv) {
		total += calculate_required_exp(lv);
	}
	return total;
}

int32_t BattlerData::calculate_reward_exp(int32_t p_level) const {
	const double lv = static_cast<double>(std::max(1, p_level));
	const double grown = static_cast<double>(reward_exp) + reward_exp_coeff_a * lv * lv + reward_exp_coeff_b * lv;
	return std::max(0, static_cast<int32_t>(std::lround(grown)));
}

int32_t BattlerData::calculate_reward_gold(int32_t p_level) const {
	const double lv = static_cast<double>(std::max(1, p_level));
	const double grown = static_cast<double>(reward_gold) + reward_gold_coeff_a * lv * lv + reward_gold_coeff_b * lv;
	return std::max(0, static_cast<int32_t>(std::lround(grown)));
}

void BattlerData::set_max_hp(int32_t p_value) { max_hp = std::max(1, p_value); }
int32_t BattlerData::get_max_hp() const { return max_hp; }
void BattlerData::set_max_mp(int32_t p_value) { max_mp = std::max(0, p_value); }
int32_t BattlerData::get_max_mp() const { return max_mp; }
void BattlerData::set_max_tp(int32_t p_value) { max_tp = std::max(0, p_value); }
int32_t BattlerData::get_max_tp() const { return max_tp; }
void BattlerData::set_initial_tp(int32_t p_value) { initial_tp = std::max(0, p_value); }
int32_t BattlerData::get_initial_tp() const { return initial_tp; }
void BattlerData::set_base_ep(int32_t p_value) { base_ep = std::max(0, p_value); }
int32_t BattlerData::get_base_ep() const { return base_ep; }
void BattlerData::set_ep_growth(double p_v) { ep_growth = std::max(0.0, p_v); }
double BattlerData::get_ep_growth() const { return ep_growth; }
void BattlerData::set_base_cp(int32_t p_value) { base_cp = std::max(0, p_value); }
int32_t BattlerData::get_base_cp() const { return base_cp; }
void BattlerData::set_cp_growth(double p_v) { cp_growth = std::max(0.0, p_v); }
double BattlerData::get_cp_growth() const { return cp_growth; }
void BattlerData::set_base_job_points(int32_t p_value) { base_job_points = std::max(0, p_value); }
int32_t BattlerData::get_base_job_points() const { return base_job_points; }
void BattlerData::set_job_point_growth(double p_v) { job_point_growth = std::max(0.0, std::round(p_v * 100.0) / 100.0); }
double BattlerData::get_job_point_growth() const { return job_point_growth; }
void BattlerData::set_max_skill_slots(int32_t p_slots) { max_skill_slots = std::clamp(p_slots, 0, 999); }
int32_t BattlerData::get_max_skill_slots() const { return max_skill_slots; }
void BattlerData::set_attack(int32_t p_value) { attack = std::max(0, p_value); }
int32_t BattlerData::get_attack() const { return attack; }
void BattlerData::set_defense(int32_t p_value) { defense = std::max(0, p_value); }
int32_t BattlerData::get_defense() const { return defense; }
void BattlerData::set_magic_attack(int32_t p_value) { magic_attack = std::max(0, p_value); }
int32_t BattlerData::get_magic_attack() const { return magic_attack; }
void BattlerData::set_magic_defense(int32_t p_value) { magic_defense = std::max(0, p_value); }
int32_t BattlerData::get_magic_defense() const { return magic_defense; }
void BattlerData::set_agility(int32_t p_value) { agility = std::max(1, p_value); }
int32_t BattlerData::get_agility() const { return agility; }

void BattlerData::set_custom_stat_1(int32_t p_value) { custom_stat_1 = p_value; }
int32_t BattlerData::get_custom_stat_1() const { return custom_stat_1; }
void BattlerData::set_custom_stat_2(int32_t p_value) { custom_stat_2 = p_value; }
int32_t BattlerData::get_custom_stat_2() const { return custom_stat_2; }
void BattlerData::set_custom_stat_3(int32_t p_value) { custom_stat_3 = p_value; }
int32_t BattlerData::get_custom_stat_3() const { return custom_stat_3; }
void BattlerData::set_custom_stat_4(int32_t p_value) { custom_stat_4 = p_value; }
int32_t BattlerData::get_custom_stat_4() const { return custom_stat_4; }
void BattlerData::set_custom_stat_5(int32_t p_value) { custom_stat_5 = p_value; }
int32_t BattlerData::get_custom_stat_5() const { return custom_stat_5; }

void BattlerData::set_max_hp_growth(double p_v) { max_hp_growth = p_v; }
double BattlerData::get_max_hp_growth() const { return max_hp_growth; }
void BattlerData::set_max_mp_growth(double p_v) { max_mp_growth = p_v; }
double BattlerData::get_max_mp_growth() const { return max_mp_growth; }
void BattlerData::set_attack_growth(double p_v) { attack_growth = p_v; }
double BattlerData::get_attack_growth() const { return attack_growth; }
void BattlerData::set_defense_growth(double p_v) { defense_growth = p_v; }
double BattlerData::get_defense_growth() const { return defense_growth; }
void BattlerData::set_magic_attack_growth(double p_v) { magic_attack_growth = p_v; }
double BattlerData::get_magic_attack_growth() const { return magic_attack_growth; }
void BattlerData::set_magic_defense_growth(double p_v) { magic_defense_growth = p_v; }
double BattlerData::get_magic_defense_growth() const { return magic_defense_growth; }
void BattlerData::set_agility_growth(double p_v) { agility_growth = p_v; }
double BattlerData::get_agility_growth() const { return agility_growth; }
void BattlerData::set_custom_stat_1_growth(double p_v) { custom_stat_1_growth = p_v; }
double BattlerData::get_custom_stat_1_growth() const { return custom_stat_1_growth; }
void BattlerData::set_custom_stat_2_growth(double p_v) { custom_stat_2_growth = p_v; }
double BattlerData::get_custom_stat_2_growth() const { return custom_stat_2_growth; }
void BattlerData::set_custom_stat_3_growth(double p_v) { custom_stat_3_growth = p_v; }
double BattlerData::get_custom_stat_3_growth() const { return custom_stat_3_growth; }
void BattlerData::set_custom_stat_4_growth(double p_v) { custom_stat_4_growth = p_v; }
double BattlerData::get_custom_stat_4_growth() const { return custom_stat_4_growth; }
void BattlerData::set_custom_stat_5_growth(double p_v) { custom_stat_5_growth = p_v; }
double BattlerData::get_custom_stat_5_growth() const { return custom_stat_5_growth; }

void BattlerData::set_hit_rate(double p_rate) { hit_rate = std::clamp(p_rate, 0.0, 2.0); }
double BattlerData::get_hit_rate() const { return hit_rate; }
void BattlerData::set_evasion_rate(double p_rate) { evasion_rate = std::clamp(p_rate, 0.0, 1.0); }
double BattlerData::get_evasion_rate() const { return evasion_rate; }
void BattlerData::set_critical_rate(double p_rate) { critical_rate = std::clamp(p_rate, 0.0, 1.0); }
double BattlerData::get_critical_rate() const { return critical_rate; }
void BattlerData::set_guard_rate(double p_rate) { guard_rate = std::clamp(p_rate, 0.0, 1.0); }
double BattlerData::get_guard_rate() const { return guard_rate; }

void BattlerData::set_physical_damage_bonus_rate(double p_rate) { physical_damage_bonus_rate = std::clamp(p_rate, -0.9, 10.0); }
double BattlerData::get_physical_damage_bonus_rate() const { return physical_damage_bonus_rate; }
void BattlerData::set_magic_damage_bonus_rate(double p_rate) { magic_damage_bonus_rate = std::clamp(p_rate, -0.9, 10.0); }
double BattlerData::get_magic_damage_bonus_rate() const { return magic_damage_bonus_rate; }
void BattlerData::set_heal_bonus_rate(double p_rate) { heal_bonus_rate = std::clamp(p_rate, -0.9, 10.0); }
double BattlerData::get_heal_bonus_rate() const { return heal_bonus_rate; }
void BattlerData::set_item_effect_rate(double p_rate) { item_effect_rate = std::clamp(p_rate, -1.0, 10.0); }
double BattlerData::get_item_effect_rate() const { return item_effect_rate; }
void BattlerData::set_hp_cost_reduction_rate(double p_rate) { hp_cost_reduction_rate = std::clamp(p_rate, 0.0, 1.0); }
double BattlerData::get_hp_cost_reduction_rate() const { return hp_cost_reduction_rate; }
void BattlerData::set_mp_cost_reduction_rate(double p_rate) { mp_cost_reduction_rate = std::clamp(p_rate, 0.0, 1.0); }
double BattlerData::get_mp_cost_reduction_rate() const { return mp_cost_reduction_rate; }
void BattlerData::set_tp_cost_reduction_rate(double p_rate) { tp_cost_reduction_rate = std::clamp(p_rate, 0.0, 1.0); }
double BattlerData::get_tp_cost_reduction_rate() const { return tp_cost_reduction_rate; }
void BattlerData::set_cost_reduction_tags(const godot::PackedStringArray &p_tags) { cost_reduction_tags = p_tags; }
godot::PackedStringArray BattlerData::get_cost_reduction_tags() const { return cost_reduction_tags; }
void BattlerData::set_tp_charge_rate(double p_rate) { tp_charge_rate = std::clamp(p_rate, -1.0, 10.0); }
double BattlerData::get_tp_charge_rate() const { return tp_charge_rate; }

void BattlerData::set_physical_skill_reflect_rate(double p_rate) { physical_skill_reflect_rate = std::clamp(p_rate, 0.0, 1.0); }
double BattlerData::get_physical_skill_reflect_rate() const { return physical_skill_reflect_rate; }
void BattlerData::set_magic_skill_reflect_rate(double p_rate) { magic_skill_reflect_rate = std::clamp(p_rate, 0.0, 1.0); }
double BattlerData::get_magic_skill_reflect_rate() const { return magic_skill_reflect_rate; }
void BattlerData::set_extra_action_chance(double p_v) { extra_action_chance = std::clamp(p_v, 0.0, 1.0); }
double BattlerData::get_extra_action_chance() const { return extra_action_chance; }
void BattlerData::set_extra_action_roll_count(int32_t p_v) { extra_action_roll_count = std::max(0, p_v); }
int32_t BattlerData::get_extra_action_roll_count() const { return extra_action_roll_count; }
void BattlerData::set_extra_action_guaranteed(int32_t p_v) { extra_action_guaranteed = std::max(0, p_v); }
int32_t BattlerData::get_extra_action_guaranteed() const { return extra_action_guaranteed; }

void BattlerData::set_skill_tags(const godot::PackedStringArray &p_tags) { skill_tags = p_tags; }
godot::PackedStringArray BattlerData::get_skill_tags() const { return skill_tags; }
void BattlerData::set_equipment_tags(const godot::PackedStringArray &p_tags) { equipment_tags = p_tags; }
godot::PackedStringArray BattlerData::get_equipment_tags() const { return equipment_tags; }
void BattlerData::set_attack_element_ids(const godot::PackedStringArray &p_elements) { attack_element_ids = p_elements; }
godot::PackedStringArray BattlerData::get_attack_element_ids() const { return attack_element_ids; }
void BattlerData::set_attack_status_inflicts(const godot::TypedArray<StatusInflictEntry> &p_entries) { attack_status_inflicts = p_entries; }
godot::TypedArray<StatusInflictEntry> BattlerData::get_attack_status_inflicts() const { return attack_status_inflicts; }

void BattlerData::set_element_resistances(const godot::Dictionary &p_dict) { element_resistances = p_dict; }
godot::Dictionary BattlerData::get_element_resistances() const { return element_resistances; }
void BattlerData::set_element_power_bonuses(const godot::Dictionary &p_dict) { element_power_bonuses = p_dict; }
godot::Dictionary BattlerData::get_element_power_bonuses() const { return element_power_bonuses; }
void BattlerData::set_status_resistances(const godot::Dictionary &p_dict) { status_resistances = p_dict; }
godot::Dictionary BattlerData::get_status_resistances() const { return status_resistances; }

void BattlerData::set_initial_equipment(const godot::Dictionary &p_dict) { initial_equipment = p_dict; }
godot::Dictionary BattlerData::get_initial_equipment() const { return initial_equipment; }
void BattlerData::set_weapon_equipable_slot_ids(const godot::PackedStringArray &p_slot_ids) { weapon_equipable_slot_ids = p_slot_ids; }
godot::PackedStringArray BattlerData::get_weapon_equipable_slot_ids() const { return weapon_equipable_slot_ids; }
void BattlerData::set_locked_equipment_slot_ids(const godot::PackedStringArray &p_slot_ids) { locked_equipment_slot_ids = p_slot_ids; }
godot::PackedStringArray BattlerData::get_locked_equipment_slot_ids() const { return locked_equipment_slot_ids; }
bool BattlerData::is_equipment_slot_locked(const godot::String &p_slot_id) const {
	const godot::String sid = p_slot_id.strip_edges();
	if (sid.is_empty()) {
		return false;
	}
	return locked_equipment_slot_ids.has(sid);
}
void BattlerData::set_equipment_slot_locked(const godot::String &p_slot_id, bool p_locked) {
	const godot::String sid = p_slot_id.strip_edges();
	if (sid.is_empty()) {
		return;
	}
	godot::PackedStringArray next;
	bool found = false;
	for (int64_t i = 0; i < locked_equipment_slot_ids.size(); ++i) {
		const godot::String cur = locked_equipment_slot_ids[i].strip_edges();
		if (cur == sid) {
			found = true;
			if (p_locked) {
				next.push_back(sid);
			}
		} else if (!cur.is_empty()) {
			next.push_back(cur);
		}
	}
	if (p_locked && !found) {
		next.push_back(sid);
	}
	locked_equipment_slot_ids = next;
}
void BattlerData::set_map_face_id(const godot::String &p_id) { map_face_id = p_id.strip_edges(); }
godot::String BattlerData::get_map_face_id() const { return map_face_id; }
void BattlerData::set_battle_face_id(const godot::String &p_id) { battle_face_id = p_id.strip_edges(); }
godot::String BattlerData::get_battle_face_id() const { return battle_face_id; }
void BattlerData::set_max_item_slots(int32_t p_slots) { max_item_slots = std::clamp(p_slots, 0, 99); }
int32_t BattlerData::get_max_item_slots() const { return max_item_slots; }
void BattlerData::set_auto_battle_ai(bool p_v) { auto_battle_ai = p_v; }
bool BattlerData::get_auto_battle_ai() const { return auto_battle_ai; }
void BattlerData::set_always_auto_battle(bool p_v) { always_auto_battle = p_v; }
bool BattlerData::get_always_auto_battle() const { return always_auto_battle; }
void BattlerData::set_lock_auto_tactic(bool p_v) { lock_auto_tactic = p_v; }
bool BattlerData::get_lock_auto_tactic() const { return lock_auto_tactic; }

void BattlerData::set_summon_tag(const godot::String &p_tag) { summon_tag = p_tag.strip_edges(); }
godot::String BattlerData::get_summon_tag() const { return summon_tag; }
void BattlerData::set_defeat_effect(int32_t p_effect) {
	defeat_effect = std::clamp(p_effect, static_cast<int32_t>(DEFEAT_EFFECT_NORMAL), static_cast<int32_t>(DEFEAT_EFFECT_KEEP));
}
int32_t BattlerData::get_defeat_effect() const { return defeat_effect; }
void BattlerData::set_encyclopedia_display_name(const godot::String &p_name) { encyclopedia_display_name = p_name; }
godot::String BattlerData::get_encyclopedia_display_name() const { return encyclopedia_display_name; }
void BattlerData::set_encyclopedia_shared_battler_id(const godot::String &p_id) { encyclopedia_shared_battler_id = p_id.strip_edges(); }
godot::String BattlerData::get_encyclopedia_shared_battler_id() const { return encyclopedia_shared_battler_id; }
void BattlerData::set_encyclopedia_extra_descriptions(const godot::Array &p_entries) { encyclopedia_extra_descriptions = p_entries; }
godot::Array BattlerData::get_encyclopedia_extra_descriptions() const { return encyclopedia_extra_descriptions; }
void BattlerData::set_encyclopedia_category_tag(const godot::String &p_tag) { encyclopedia_category_tag = p_tag.strip_edges(); }
godot::String BattlerData::get_encyclopedia_category_tag() const { return encyclopedia_category_tag; }
void BattlerData::set_encyclopedia_category_display_name(const godot::String &p_name) { encyclopedia_category_display_name = p_name; }
godot::String BattlerData::get_encyclopedia_category_display_name() const { return encyclopedia_category_display_name; }
void BattlerData::set_disable_exp_level_diff_correction(bool p_v) { disable_exp_level_diff_correction = p_v; }
bool BattlerData::get_disable_exp_level_diff_correction() const { return disable_exp_level_diff_correction; }
void BattlerData::set_disable_gold_level_diff_correction(bool p_v) { disable_gold_level_diff_correction = p_v; }
bool BattlerData::get_disable_gold_level_diff_correction() const { return disable_gold_level_diff_correction; }

void BattlerData::set_lv0_min_offset(int32_t p_v) { lv0_min_offset = std::clamp(p_v, -999, 999); }
int32_t BattlerData::get_lv0_min_offset() const { return lv0_min_offset; }
void BattlerData::set_lv0_max_offset(int32_t p_v) { lv0_max_offset = std::clamp(p_v, -999, 999); }
int32_t BattlerData::get_lv0_max_offset() const { return lv0_max_offset; }
void BattlerData::set_lv_min_variance(double p_v) { lv_min_variance = std::clamp(p_v, 0.0, 10.0); }
double BattlerData::get_lv_min_variance() const { return lv_min_variance; }
void BattlerData::set_lv_max_variance(double p_v) { lv_max_variance = std::clamp(p_v, 0.0, 10.0); }
double BattlerData::get_lv_max_variance() const { return lv_max_variance; }
void BattlerData::set_enemy_min_level(int32_t p_v) { enemy_min_level = std::clamp(p_v, 1, 999); }
int32_t BattlerData::get_enemy_min_level() const { return enemy_min_level; }
void BattlerData::set_enemy_max_level(int32_t p_v) { enemy_max_level = std::clamp(p_v, 1, 999); }
int32_t BattlerData::get_enemy_max_level() const { return enemy_max_level; }
void BattlerData::set_hide_name_suffix(bool p_v) { hide_name_suffix = p_v; }
bool BattlerData::get_hide_name_suffix() const { return hide_name_suffix; }
void BattlerData::set_hide_name_level(bool p_v) { hide_name_level = p_v; }
bool BattlerData::get_hide_name_level() const { return hide_name_level; }
void BattlerData::set_ignore_battle_difficulty(bool p_v) { ignore_battle_difficulty = p_v; }
bool BattlerData::get_ignore_battle_difficulty() const { return ignore_battle_difficulty; }
void BattlerData::set_learnable_skills(const godot::TypedArray<SkillLearnEntry> &p_entries) { learnable_skills = p_entries; }
godot::TypedArray<SkillLearnEntry> BattlerData::get_learnable_skills() const { return learnable_skills; }
void BattlerData::set_learnable_masteries(const godot::TypedArray<BattlerMasteryLearnEntry> &p_entries) { learnable_masteries = p_entries; }
godot::TypedArray<BattlerMasteryLearnEntry> BattlerData::get_learnable_masteries() const { return learnable_masteries; }
void BattlerData::set_initial_jobs(const godot::TypedArray<BattlerInitialJobEntry> &p_entries) { initial_jobs = p_entries; }
godot::TypedArray<BattlerInitialJobEntry> BattlerData::get_initial_jobs() const { return initial_jobs; }
void BattlerData::set_job_change_allowed_tags(const godot::PackedStringArray &p_tags) { job_change_allowed_tags = p_tags; }
godot::PackedStringArray BattlerData::get_job_change_allowed_tags() const { return job_change_allowed_tags; }
void BattlerData::set_job_lock_tags(const godot::PackedStringArray &p_tags) { job_lock_tags = p_tags; }
godot::PackedStringArray BattlerData::get_job_lock_tags() const { return job_lock_tags; }
void BattlerData::set_forbidden_job_ids(const godot::PackedStringArray &p_ids) { forbidden_job_ids = p_ids; }
godot::PackedStringArray BattlerData::get_forbidden_job_ids() const { return forbidden_job_ids; }
void BattlerData::set_forbid_job_change(bool p_v) { forbid_job_change = p_v; }
bool BattlerData::get_forbid_job_change() const { return forbid_job_change; }
void BattlerData::set_reset_on_new_game_plus(bool p_v) { reset_on_new_game_plus = p_v; }
bool BattlerData::get_reset_on_new_game_plus() const { return reset_on_new_game_plus; }
void BattlerData::set_skill_ids(const godot::PackedStringArray &p_skill_ids) { skill_ids = p_skill_ids; }
godot::PackedStringArray BattlerData::get_skill_ids() const { return skill_ids; }
void BattlerData::set_skills(const godot::TypedArray<SkillData> &p_skills) { skills = p_skills; }
godot::TypedArray<SkillData> BattlerData::get_skills() const { return skills; }
void BattlerData::set_action_patterns(const godot::TypedArray<EnemyActionPattern> &p_patterns) { action_patterns = p_patterns; }
godot::TypedArray<EnemyActionPattern> BattlerData::get_action_patterns() const { return action_patterns; }
void BattlerData::set_intimidate_effectiveness(double p_v) { intimidate_effectiveness = std::clamp(p_v, 0.0, 10.0); }
double BattlerData::get_intimidate_effectiveness() const { return intimidate_effectiveness; }
void BattlerData::set_capture_skill_id(const godot::String &p_id) { capture_skill_id = p_id.strip_edges(); }
godot::String BattlerData::get_capture_skill_id() const { return capture_skill_id; }
void BattlerData::set_capture_rate(double p_v) { capture_rate = std::clamp(p_v, 0.0, 1.0); }
double BattlerData::get_capture_rate() const { return capture_rate; }
void BattlerData::set_eat_skill_id(const godot::String &p_id) { eat_skill_id = p_id.strip_edges(); }
godot::String BattlerData::get_eat_skill_id() const { return eat_skill_id; }
void BattlerData::set_eat_rate(double p_v) { eat_rate = std::clamp(p_v, 0.0, 1.0); }
double BattlerData::get_eat_rate() const { return eat_rate; }
void BattlerData::set_steal_immune(bool p_v) { steal_immune = p_v; }
bool BattlerData::get_steal_immune() const { return steal_immune; }
void BattlerData::set_drop_items(const godot::TypedArray<DropItemEntry> &p_entries) { drop_items = p_entries; }
godot::TypedArray<DropItemEntry> BattlerData::get_drop_items() const { return drop_items; }
void BattlerData::set_steal_items(const godot::TypedArray<DropItemEntry> &p_entries) { steal_items = p_entries; }
godot::TypedArray<DropItemEntry> BattlerData::get_steal_items() const { return steal_items; }
void BattlerData::set_item_morph_items(const godot::TypedArray<DropItemEntry> &p_entries) { item_morph_items = p_entries; }
godot::TypedArray<DropItemEntry> BattlerData::get_item_morph_items() const { return item_morph_items; }
void BattlerData::set_enemy_auto_full_heal_interval(int32_t p_turns) { enemy_auto_full_heal_interval = std::max(0, p_turns); }
int32_t BattlerData::get_enemy_auto_full_heal_interval() const { return enemy_auto_full_heal_interval; }
void BattlerData::set_enemy_full_heal_block_base(int32_t p_v) { enemy_full_heal_block_base = std::max(0, p_v); }
int32_t BattlerData::get_enemy_full_heal_block_base() const { return enemy_full_heal_block_base; }
void BattlerData::set_enemy_full_heal_block_growth(double p_v) { enemy_full_heal_block_growth = std::max(0.0, p_v); }
double BattlerData::get_enemy_full_heal_block_growth() const { return enemy_full_heal_block_growth; }
void BattlerData::set_enemy_full_heal_animation_set_id(const godot::String &p_id) { enemy_full_heal_animation_set_id = p_id.strip_edges(); }
godot::String BattlerData::get_enemy_full_heal_animation_set_id() const { return enemy_full_heal_animation_set_id; }
void BattlerData::set_enemy_shield_break_status_id(const godot::String &p_id) { enemy_shield_break_status_id = p_id.strip_edges(); }
godot::String BattlerData::get_enemy_shield_break_status_id() const { return enemy_shield_break_status_id; }
void BattlerData::set_enemy_shield_max(int32_t p_v) { enemy_shield_max = std::max(0, p_v); }
int32_t BattlerData::get_enemy_shield_max() const { return enemy_shield_max; }
void BattlerData::set_enemy_shield_break_animation_set_id(const godot::String &p_id) { enemy_shield_break_animation_set_id = p_id.strip_edges(); }
godot::String BattlerData::get_enemy_shield_break_animation_set_id() const { return enemy_shield_break_animation_set_id; }
void BattlerData::set_scan_immune(bool p_v) { scan_immune = p_v; }
bool BattlerData::get_scan_immune() const { return scan_immune; }
void BattlerData::set_preemptive_rate_bonus(double p_v) { preemptive_rate_bonus = std::clamp(p_v, -10.0, 10.0); }
double BattlerData::get_preemptive_rate_bonus() const { return preemptive_rate_bonus; }
void BattlerData::set_jammers(const godot::TypedArray<JammerEntry> &p_entries) { jammers = p_entries; }
godot::TypedArray<JammerEntry> BattlerData::get_jammers() const { return jammers; }
void BattlerData::set_level_reference_battler_id(const godot::String &p_id) { level_reference_battler_id = p_id.strip_edges(); }
godot::String BattlerData::get_level_reference_battler_id() const { return level_reference_battler_id; }

} // namespace hrpg
