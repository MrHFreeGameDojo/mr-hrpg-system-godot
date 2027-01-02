#include "stat_modifier_profile.h"

#include <algorithm>

namespace hrpg {

void StatModifierProfile::_bind_methods() {
	using namespace godot;

#define BIND_FLOAT_PROP(name, hint_range)                                                            \
	ClassDB::bind_method(D_METHOD("set_" #name, "value"), &StatModifierProfile::set_##name);        \
	ClassDB::bind_method(D_METHOD("get_" #name), &StatModifierProfile::get_##name);                 \
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, #name, PROPERTY_HINT_RANGE, hint_range), "set_" #name, "get_" #name)

#define BIND_INT_PROP(name, hint_range)                                                              \
	ClassDB::bind_method(D_METHOD("set_" #name, "value"), &StatModifierProfile::set_##name);        \
	ClassDB::bind_method(D_METHOD("get_" #name), &StatModifierProfile::get_##name);                 \
	ADD_PROPERTY(PropertyInfo(Variant::INT, #name, PROPERTY_HINT_RANGE, hint_range), "set_" #name, "get_" #name)

#define BIND_BOOL_PROP(name)                                                                         \
	ClassDB::bind_method(D_METHOD("set_" #name, "value"), &StatModifierProfile::set_##name);        \
	ClassDB::bind_method(D_METHOD("get_" #name), &StatModifierProfile::get_##name);                 \
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, #name), "set_" #name, "get_" #name)

	// 1. 割合指定（小数点）
	ADD_GROUP("Stat Change Rates (Decimal)", "");
	BIND_FLOAT_PROP(max_hp_rate, "-0.9,10.0,0.01");
	BIND_FLOAT_PROP(max_mp_rate, "-0.9,10.0,0.01");
	BIND_FLOAT_PROP(attack_rate, "-0.9,10.0,0.01");
	BIND_FLOAT_PROP(defense_rate, "-0.9,10.0,0.01");
	BIND_FLOAT_PROP(magic_attack_rate, "-0.9,10.0,0.01");
	BIND_FLOAT_PROP(magic_defense_rate, "-0.9,10.0,0.01");
	BIND_FLOAT_PROP(agility_rate, "-0.9,10.0,0.01");
	BIND_FLOAT_PROP(custom_stat_1_rate, "-5.0,10.0,0.01");
	BIND_FLOAT_PROP(custom_stat_2_rate, "-5.0,10.0,0.01");
	BIND_FLOAT_PROP(custom_stat_3_rate, "-5.0,10.0,0.01");
	BIND_FLOAT_PROP(custom_stat_4_rate, "-5.0,10.0,0.01");
	BIND_FLOAT_PROP(custom_stat_5_rate, "-5.0,10.0,0.01");
	BIND_FLOAT_PROP(hit_rate_ratio, "-0.9,5.0,0.01");
	BIND_FLOAT_PROP(guard_rate_ratio, "-0.9,5.0,0.01");

	// 2. 固定値指定
	ADD_GROUP("Stat Change Flats", "");
	BIND_INT_PROP(max_hp_flat, "-99999,99999,1");
	BIND_INT_PROP(max_mp_flat, "-9999,9999,1");
	BIND_INT_PROP(attack_flat, "-9999,9999,1");
	BIND_INT_PROP(defense_flat, "-9999,9999,1");
	BIND_INT_PROP(magic_attack_flat, "-9999,9999,1");
	BIND_INT_PROP(magic_defense_flat, "-9999,9999,1");
	BIND_INT_PROP(agility_flat, "-9999,9999,1");
	BIND_INT_PROP(custom_stat_1_flat, "-9999,9999,1");
	BIND_INT_PROP(custom_stat_2_flat, "-9999,9999,1");
	BIND_INT_PROP(custom_stat_3_flat, "-9999,9999,1");
	BIND_INT_PROP(custom_stat_4_flat, "-9999,9999,1");
	BIND_INT_PROP(custom_stat_5_flat, "-9999,9999,1");
	BIND_FLOAT_PROP(hit_rate_flat, "-2.0,2.0,0.01");
	BIND_FLOAT_PROP(evasion_rate_flat, "-1.0,1.0,0.01");
	BIND_FLOAT_PROP(critical_rate_flat, "-1.0,1.0,0.01");
	BIND_FLOAT_PROP(guard_rate_flat, "-1.0,1.0,0.01");

	// 3. 効果倍率・コスト・チャージ・狙われ度
	ADD_GROUP("Combat & Cost Bonuses", "");
	BIND_FLOAT_PROP(physical_damage_bonus_rate, "-0.9,10.0,0.01");
	BIND_FLOAT_PROP(magic_damage_bonus_rate, "-0.9,10.0,0.01");
	BIND_FLOAT_PROP(heal_bonus_rate, "-0.9,10.0,0.01");
	BIND_FLOAT_PROP(item_effect_bonus_rate, "-0.9,10.0,0.01");
	BIND_FLOAT_PROP(hp_cost_reduction_rate, "-1.0,1.0,0.01");
	BIND_FLOAT_PROP(mp_cost_reduction_rate, "-1.0,1.0,0.01");
	BIND_FLOAT_PROP(tp_cost_reduction_rate, "-1.0,1.0,0.01");
	ClassDB::bind_method(D_METHOD("set_cost_reduction_tags", "tags"), &StatModifierProfile::set_cost_reduction_tags);
	ClassDB::bind_method(D_METHOD("get_cost_reduction_tags"), &StatModifierProfile::get_cost_reduction_tags);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "cost_reduction_tags"), "set_cost_reduction_tags", "get_cost_reduction_tags");
	BIND_FLOAT_PROP(tp_charge_bonus_rate, "-1.0,10.0,0.01");
	BIND_FLOAT_PROP(target_rate_bonus, "-0.95,10.0,0.01");

	// 4. 行動優先度・連続行動・スキル種別発動回数増加
	ADD_GROUP("Action Priority & Multi-Action", "");
	BIND_INT_PROP(action_priority, "-999,999,1");
	BIND_FLOAT_PROP(extra_action_chance, "0.0,1.0,0.01");
	BIND_INT_PROP(extra_action_roll_count, "0,10,1");
	BIND_INT_PROP(extra_action_guaranteed, "0,10,1");
	BIND_INT_PROP(skill_type_1_extra_activations, "-10,20,1");
	BIND_INT_PROP(skill_type_2_extra_activations, "-10,20,1");
	BIND_INT_PROP(skill_type_3_extra_activations, "-10,20,1");

	// 5. 被ダメージ軽減・クリティカル無効・状態異常ターン
	ADD_GROUP("Defense & Status Duration", "");
	BIND_FLOAT_PROP(physical_damage_reduction_rate, "-2.0,1.0,0.01");
	BIND_FLOAT_PROP(magic_damage_reduction_rate, "-2.0,1.0,0.01");
	BIND_FLOAT_PROP(critical_nullify_rate, "0.0,1.0,0.01");
	BIND_INT_PROP(inflict_status_turn_bonus, "-10,20,1");
	BIND_INT_PROP(receive_status_turn_reduction, "-10,20,1");

	// 6. 反射・武器依存無視
	ADD_GROUP("Reflection & Ignore", "");
	BIND_FLOAT_PROP(physical_damage_reflect_rate, "0.0,5.0,0.01");
	BIND_FLOAT_PROP(magic_damage_reflect_rate, "0.0,5.0,0.01");
	BIND_BOOL_PROP(ignore_weapon_evasion);
	BIND_BOOL_PROP(ignore_weapon_guard);
	BIND_FLOAT_PROP(physical_skill_reflect_rate, "0.0,1.0,0.01");
	BIND_FLOAT_PROP(magic_skill_reflect_rate, "0.0,1.0,0.01");

	// 7. 属性耐性・属性威力・状態異常耐性
	ADD_GROUP("Elements & Status Resistances", "");
	ClassDB::bind_method(D_METHOD("set_element_resistances", "dict"), &StatModifierProfile::set_element_resistances);
	ClassDB::bind_method(D_METHOD("get_element_resistances"), &StatModifierProfile::get_element_resistances);
	ADD_PROPERTY(PropertyInfo(Variant::DICTIONARY, "element_resistances"), "set_element_resistances", "get_element_resistances");

	ClassDB::bind_method(D_METHOD("set_element_power_bonuses", "dict"), &StatModifierProfile::set_element_power_bonuses);
	ClassDB::bind_method(D_METHOD("get_element_power_bonuses"), &StatModifierProfile::get_element_power_bonuses);
	ADD_PROPERTY(PropertyInfo(Variant::DICTIONARY, "element_power_bonuses"), "set_element_power_bonuses", "get_element_power_bonuses");

	ClassDB::bind_method(D_METHOD("set_status_resistances", "dict"), &StatModifierProfile::set_status_resistances);
	ClassDB::bind_method(D_METHOD("get_status_resistances"), &StatModifierProfile::get_status_resistances);
	ADD_PROPERTY(PropertyInfo(Variant::DICTIONARY, "status_resistances"), "set_status_resistances", "get_status_resistances");

	BIND_FLOAT_PROP(element_weakness_reduction_rate, "-5.0,1.0,0.01");

	// 8. スキルタグ・取得経験値/金額増加率
	ADD_GROUP("Tags & Rewards", "");
	ClassDB::bind_method(D_METHOD("set_skill_tags", "tags"), &StatModifierProfile::set_skill_tags);
	ClassDB::bind_method(D_METHOD("get_skill_tags"), &StatModifierProfile::get_skill_tags);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "skill_tags"), "set_skill_tags", "get_skill_tags");
	BIND_FLOAT_PROP(exp_gain_bonus_rate, "-0.9,10.0,0.01");
	BIND_FLOAT_PROP(gold_gain_bonus_rate, "-0.9,10.0,0.01");
	BIND_FLOAT_PROP(drop_rate_bonus_rate, "-1.0,10.0,0.01");
	BIND_INT_PROP(steal_bonus_count, "0,99,1");
	BIND_FLOAT_PROP(steal_bonus_rate, "-1.0,10.0,0.01");

	// 9. HP / MP / TP 自動回復率（プラス=回復、マイナス=ダメージ/減少、属性耐性連動）
	ADD_GROUP("Auto Regeneration / Slip", "");
	BIND_INT_PROP(hp_regen_flat, "-99999,99999,1");
	BIND_FLOAT_PROP(hp_regen_max_hp_rate, "-1.0,1.0,0.01");
	BIND_FLOAT_PROP(hp_regen_level_rate, "-100.0,100.0,0.1");
	ClassDB::bind_method(D_METHOD("set_hp_regen_element_id", "id"), &StatModifierProfile::set_hp_regen_element_id);
	ClassDB::bind_method(D_METHOD("get_hp_regen_element_id"), &StatModifierProfile::get_hp_regen_element_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "hp_regen_element_id"), "set_hp_regen_element_id", "get_hp_regen_element_id");
	ClassDB::bind_method(D_METHOD("set_hp_regen_absorb_mode", "mode"), &StatModifierProfile::set_hp_regen_absorb_mode);
	ClassDB::bind_method(D_METHOD("get_hp_regen_absorb_mode"), &StatModifierProfile::get_hp_regen_absorb_mode);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "hp_regen_absorb_mode", PROPERTY_HINT_ENUM, "ClampZero:0,Invert:1"), "set_hp_regen_absorb_mode", "get_hp_regen_absorb_mode");

	BIND_INT_PROP(mp_regen_flat, "-9999,9999,1");
	BIND_FLOAT_PROP(mp_regen_max_mp_rate, "-1.0,1.0,0.01");
	BIND_FLOAT_PROP(mp_regen_level_rate, "-100.0,100.0,0.1");
	ClassDB::bind_method(D_METHOD("set_mp_regen_element_id", "id"), &StatModifierProfile::set_mp_regen_element_id);
	ClassDB::bind_method(D_METHOD("get_mp_regen_element_id"), &StatModifierProfile::get_mp_regen_element_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "mp_regen_element_id"), "set_mp_regen_element_id", "get_mp_regen_element_id");
	ClassDB::bind_method(D_METHOD("set_mp_regen_absorb_mode", "mode"), &StatModifierProfile::set_mp_regen_absorb_mode);
	ClassDB::bind_method(D_METHOD("get_mp_regen_absorb_mode"), &StatModifierProfile::get_mp_regen_absorb_mode);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "mp_regen_absorb_mode", PROPERTY_HINT_ENUM, "ClampZero:0,Invert:1"), "set_mp_regen_absorb_mode", "get_mp_regen_absorb_mode");

	BIND_FLOAT_PROP(tp_regen_flat, "-9999.0,9999.0,0.1");
	BIND_FLOAT_PROP(tp_regen_max_tp_rate, "-1.0,1.0,0.01");
	BIND_FLOAT_PROP(tp_regen_level_rate, "-100.0,100.0,0.1");
	ClassDB::bind_method(D_METHOD("set_tp_regen_element_id", "id"), &StatModifierProfile::set_tp_regen_element_id);
	ClassDB::bind_method(D_METHOD("get_tp_regen_element_id"), &StatModifierProfile::get_tp_regen_element_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "tp_regen_element_id"), "set_tp_regen_element_id", "get_tp_regen_element_id");
	ClassDB::bind_method(D_METHOD("set_tp_regen_absorb_mode", "mode"), &StatModifierProfile::set_tp_regen_absorb_mode);
	ClassDB::bind_method(D_METHOD("get_tp_regen_absorb_mode"), &StatModifierProfile::get_tp_regen_absorb_mode);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "tp_regen_absorb_mode", PROPERTY_HINT_ENUM, "ClampZero:0,Invert:1"), "set_tp_regen_absorb_mode", "get_tp_regen_absorb_mode");

	// 10. 被弾時 HP / MP / TP 回復（プラス=回復、マイナス=ダメージ、属性耐性連動）
	ADD_GROUP("On-Hit HP/MP/TP Recovery", "");
	BIND_INT_PROP(on_hit_hp_flat, "-99999,99999,1");
	BIND_FLOAT_PROP(on_hit_hp_max_hp_rate, "-1.0,1.0,0.01");
	BIND_FLOAT_PROP(on_hit_hp_level_rate, "-100.0,100.0,0.1");
	ClassDB::bind_method(D_METHOD("set_on_hit_hp_element_id", "id"), &StatModifierProfile::set_on_hit_hp_element_id);
	ClassDB::bind_method(D_METHOD("get_on_hit_hp_element_id"), &StatModifierProfile::get_on_hit_hp_element_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "on_hit_hp_element_id"), "set_on_hit_hp_element_id", "get_on_hit_hp_element_id");
	ClassDB::bind_method(D_METHOD("set_on_hit_hp_absorb_mode", "mode"), &StatModifierProfile::set_on_hit_hp_absorb_mode);
	ClassDB::bind_method(D_METHOD("get_on_hit_hp_absorb_mode"), &StatModifierProfile::get_on_hit_hp_absorb_mode);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "on_hit_hp_absorb_mode", PROPERTY_HINT_ENUM, "ClampZero:0,Invert:1"), "set_on_hit_hp_absorb_mode", "get_on_hit_hp_absorb_mode");

	BIND_INT_PROP(on_hit_mp_flat, "-9999,9999,1");
	BIND_FLOAT_PROP(on_hit_mp_max_mp_rate, "-1.0,1.0,0.01");
	BIND_FLOAT_PROP(on_hit_mp_level_rate, "-100.0,100.0,0.1");
	BIND_FLOAT_PROP(on_hit_mp_damage_rate, "-10.0,10.0,0.01");
	ClassDB::bind_method(D_METHOD("set_on_hit_mp_element_id", "id"), &StatModifierProfile::set_on_hit_mp_element_id);
	ClassDB::bind_method(D_METHOD("get_on_hit_mp_element_id"), &StatModifierProfile::get_on_hit_mp_element_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "on_hit_mp_element_id"), "set_on_hit_mp_element_id", "get_on_hit_mp_element_id");
	ClassDB::bind_method(D_METHOD("set_on_hit_mp_absorb_mode", "mode"), &StatModifierProfile::set_on_hit_mp_absorb_mode);
	ClassDB::bind_method(D_METHOD("get_on_hit_mp_absorb_mode"), &StatModifierProfile::get_on_hit_mp_absorb_mode);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "on_hit_mp_absorb_mode", PROPERTY_HINT_ENUM, "ClampZero:0,Invert:1"), "set_on_hit_mp_absorb_mode", "get_on_hit_mp_absorb_mode");

	BIND_FLOAT_PROP(on_hit_tp_flat, "-9999.0,9999.0,0.1");
	BIND_FLOAT_PROP(on_hit_tp_max_tp_rate, "-1.0,1.0,0.01");
	BIND_FLOAT_PROP(on_hit_tp_level_rate, "-100.0,100.0,0.1");
	ClassDB::bind_method(D_METHOD("set_on_hit_tp_element_id", "id"), &StatModifierProfile::set_on_hit_tp_element_id);
	ClassDB::bind_method(D_METHOD("get_on_hit_tp_element_id"), &StatModifierProfile::get_on_hit_tp_element_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "on_hit_tp_element_id"), "set_on_hit_tp_element_id", "get_on_hit_tp_element_id");
	ClassDB::bind_method(D_METHOD("set_on_hit_tp_absorb_mode", "mode"), &StatModifierProfile::set_on_hit_tp_absorb_mode);
	ClassDB::bind_method(D_METHOD("get_on_hit_tp_absorb_mode"), &StatModifierProfile::get_on_hit_tp_absorb_mode);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "on_hit_tp_absorb_mode", PROPERTY_HINT_ENUM, "ClampZero:0,Invert:1"), "set_on_hit_tp_absorb_mode", "get_on_hit_tp_absorb_mode");

	// 11. 防御フラグ・回避係数・無敵・攻撃時属性/状態付与
	ADD_GROUP("Guard, Evasion Coefficient, Invincibility & Attack Imbue", "");
	BIND_BOOL_PROP(is_guard_state);
	BIND_FLOAT_PROP(guard_damage_reduction_rate, "0.0,1.0,0.01");
	BIND_INT_PROP(evasion_coefficient, "-10,10,1");
	BIND_BOOL_PROP(evasion_coeff_physical);
	BIND_BOOL_PROP(evasion_coeff_magic);
	BIND_BOOL_PROP(evasion_coeff_other);
	BIND_BOOL_PROP(is_invincible);

	ClassDB::bind_method(D_METHOD("set_attack_element_ids", "ids"), &StatModifierProfile::set_attack_element_ids);
	ClassDB::bind_method(D_METHOD("get_attack_element_ids"), &StatModifierProfile::get_attack_element_ids);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "attack_element_ids"), "set_attack_element_ids", "get_attack_element_ids");

	const String inflict_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":StatusInflictEntry";
	ClassDB::bind_method(D_METHOD("set_attack_status_inflicts", "entries"), &StatModifierProfile::set_attack_status_inflicts);
	ClassDB::bind_method(D_METHOD("get_attack_status_inflicts"), &StatModifierProfile::get_attack_status_inflicts);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "attack_status_inflicts", PROPERTY_HINT_ARRAY_TYPE, inflict_hint), "set_attack_status_inflicts", "get_attack_status_inflicts");

	// 12. 武器依存HP/MP吸収・攻撃時異常無解除率・自動付与状態（パッシブ/装備のみ）
	ADD_GROUP("Drain, No-Remove & Auto Status", "");
	BIND_FLOAT_PROP(weapon_hp_drain_rate, "0.0,5.0,0.01");
	BIND_FLOAT_PROP(weapon_mp_drain_rate, "0.0,5.0,0.01");
	BIND_FLOAT_PROP(no_status_remove_on_attack_rate, "0.0,1.0,0.01");
	BIND_FLOAT_PROP(auto_action_cancel_rate, "0.0,1.0,0.01");
	BIND_INT_PROP(metal_bonus_damage, "-9999,9999,1");
	BIND_FLOAT_PROP(encounter_reduction_rate, "-5.0,5.0,0.01");
	ClassDB::bind_method(D_METHOD("set_weapon_followup_skill_id", "skill_id"), &StatModifierProfile::set_weapon_followup_skill_id);
	ClassDB::bind_method(D_METHOD("get_weapon_followup_skill_id"), &StatModifierProfile::get_weapon_followup_skill_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "weapon_followup_skill_id"), "set_weapon_followup_skill_id", "get_weapon_followup_skill_id");
	BIND_FLOAT_PROP(weapon_followup_skill_chance, "0.0,1.0,0.01");
	ClassDB::bind_method(D_METHOD("set_auto_status_ids", "ids"), &StatModifierProfile::set_auto_status_ids);
	ClassDB::bind_method(D_METHOD("get_auto_status_ids"), &StatModifierProfile::get_auto_status_ids);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "auto_status_ids"), "set_auto_status_ids", "get_auto_status_ids");
	ClassDB::bind_method(D_METHOD("set_weapon_equipable_slot_ids", "slot_ids"), &StatModifierProfile::set_weapon_equipable_slot_ids);
	ClassDB::bind_method(D_METHOD("get_weapon_equipable_slot_ids"), &StatModifierProfile::get_weapon_equipable_slot_ids);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "weapon_equipable_slot_ids"), "set_weapon_equipable_slot_ids", "get_weapon_equipable_slot_ids");

	// 13. 能力値依存能力値増減・敵全回復阻止/シールド減少耐性・先制/不意打ち補正
	ADD_GROUP("Stat Dependent & Battle Modifiers", "");
	const String dep_mod_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":StatDependentModifierEntry";
	ClassDB::bind_method(D_METHOD("set_stat_dependent_modifiers", "entries"), &StatModifierProfile::set_stat_dependent_modifiers);
	ClassDB::bind_method(D_METHOD("get_stat_dependent_modifiers"), &StatModifierProfile::get_stat_dependent_modifiers);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "stat_dependent_modifiers", PROPERTY_HINT_ARRAY_TYPE, dep_mod_hint), "set_stat_dependent_modifiers", "get_stat_dependent_modifiers");
	BIND_FLOAT_PROP(full_heal_block_resistance, "-10.0,10.0,0.01");
	BIND_FLOAT_PROP(shield_damage_resistance, "-10.0,10.0,0.01");
	BIND_FLOAT_PROP(surprise_reduction_rate, "-10.0,10.0,0.01");
	BIND_FLOAT_PROP(preemptive_bonus_rate, "-10.0,10.0,0.01");
	BIND_BOOL_PROP(reverse_damage);
	ClassDB::bind_method(D_METHOD("set_guard_se_override_id", "id"), &StatModifierProfile::set_guard_se_override_id);
	ClassDB::bind_method(D_METHOD("get_guard_se_override_id"), &StatModifierProfile::get_guard_se_override_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "guard_se_override_id"), "set_guard_se_override_id", "get_guard_se_override_id");

#undef BIND_FLOAT_PROP
#undef BIND_INT_PROP
#undef BIND_BOOL_PROP
}

// 割合指定
void StatModifierProfile::set_max_hp_rate(double p_v) { max_hp_rate = p_v; }
double StatModifierProfile::get_max_hp_rate() const { return max_hp_rate; }
void StatModifierProfile::set_max_mp_rate(double p_v) { max_mp_rate = p_v; }
double StatModifierProfile::get_max_mp_rate() const { return max_mp_rate; }
void StatModifierProfile::set_attack_rate(double p_v) { attack_rate = p_v; }
double StatModifierProfile::get_attack_rate() const { return attack_rate; }
void StatModifierProfile::set_defense_rate(double p_v) { defense_rate = p_v; }
double StatModifierProfile::get_defense_rate() const { return defense_rate; }
void StatModifierProfile::set_magic_attack_rate(double p_v) { magic_attack_rate = p_v; }
double StatModifierProfile::get_magic_attack_rate() const { return magic_attack_rate; }
void StatModifierProfile::set_magic_defense_rate(double p_v) { magic_defense_rate = p_v; }
double StatModifierProfile::get_magic_defense_rate() const { return magic_defense_rate; }
void StatModifierProfile::set_agility_rate(double p_v) { agility_rate = p_v; }
double StatModifierProfile::get_agility_rate() const { return agility_rate; }
void StatModifierProfile::set_custom_stat_1_rate(double p_v) { custom_stat_1_rate = p_v; }
double StatModifierProfile::get_custom_stat_1_rate() const { return custom_stat_1_rate; }
void StatModifierProfile::set_custom_stat_2_rate(double p_v) { custom_stat_2_rate = p_v; }
double StatModifierProfile::get_custom_stat_2_rate() const { return custom_stat_2_rate; }
void StatModifierProfile::set_custom_stat_3_rate(double p_v) { custom_stat_3_rate = p_v; }
double StatModifierProfile::get_custom_stat_3_rate() const { return custom_stat_3_rate; }
void StatModifierProfile::set_custom_stat_4_rate(double p_v) { custom_stat_4_rate = p_v; }
double StatModifierProfile::get_custom_stat_4_rate() const { return custom_stat_4_rate; }
void StatModifierProfile::set_custom_stat_5_rate(double p_v) { custom_stat_5_rate = p_v; }
double StatModifierProfile::get_custom_stat_5_rate() const { return custom_stat_5_rate; }
void StatModifierProfile::set_hit_rate_ratio(double p_v) { hit_rate_ratio = p_v; }
double StatModifierProfile::get_hit_rate_ratio() const { return hit_rate_ratio; }
void StatModifierProfile::set_guard_rate_ratio(double p_v) { guard_rate_ratio = p_v; }
double StatModifierProfile::get_guard_rate_ratio() const { return guard_rate_ratio; }

// 固定値指定
void StatModifierProfile::set_max_hp_flat(int32_t p_v) { max_hp_flat = p_v; }
int32_t StatModifierProfile::get_max_hp_flat() const { return max_hp_flat; }
void StatModifierProfile::set_max_mp_flat(int32_t p_v) { max_mp_flat = p_v; }
int32_t StatModifierProfile::get_max_mp_flat() const { return max_mp_flat; }
void StatModifierProfile::set_attack_flat(int32_t p_v) { attack_flat = p_v; }
int32_t StatModifierProfile::get_attack_flat() const { return attack_flat; }
void StatModifierProfile::set_defense_flat(int32_t p_v) { defense_flat = p_v; }
int32_t StatModifierProfile::get_defense_flat() const { return defense_flat; }
void StatModifierProfile::set_magic_attack_flat(int32_t p_v) { magic_attack_flat = p_v; }
int32_t StatModifierProfile::get_magic_attack_flat() const { return magic_attack_flat; }
void StatModifierProfile::set_magic_defense_flat(int32_t p_v) { magic_defense_flat = p_v; }
int32_t StatModifierProfile::get_magic_defense_flat() const { return magic_defense_flat; }
void StatModifierProfile::set_agility_flat(int32_t p_v) { agility_flat = p_v; }
int32_t StatModifierProfile::get_agility_flat() const { return agility_flat; }
void StatModifierProfile::set_custom_stat_1_flat(int32_t p_v) { custom_stat_1_flat = p_v; }
int32_t StatModifierProfile::get_custom_stat_1_flat() const { return custom_stat_1_flat; }
void StatModifierProfile::set_custom_stat_2_flat(int32_t p_v) { custom_stat_2_flat = p_v; }
int32_t StatModifierProfile::get_custom_stat_2_flat() const { return custom_stat_2_flat; }
void StatModifierProfile::set_custom_stat_3_flat(int32_t p_v) { custom_stat_3_flat = p_v; }
int32_t StatModifierProfile::get_custom_stat_3_flat() const { return custom_stat_3_flat; }
void StatModifierProfile::set_custom_stat_4_flat(int32_t p_v) { custom_stat_4_flat = p_v; }
int32_t StatModifierProfile::get_custom_stat_4_flat() const { return custom_stat_4_flat; }
void StatModifierProfile::set_custom_stat_5_flat(int32_t p_v) { custom_stat_5_flat = p_v; }
int32_t StatModifierProfile::get_custom_stat_5_flat() const { return custom_stat_5_flat; }
void StatModifierProfile::set_hit_rate_flat(double p_v) { hit_rate_flat = p_v; }
double StatModifierProfile::get_hit_rate_flat() const { return hit_rate_flat; }
void StatModifierProfile::set_evasion_rate_flat(double p_v) { evasion_rate_flat = p_v; }
double StatModifierProfile::get_evasion_rate_flat() const { return evasion_rate_flat; }
void StatModifierProfile::set_critical_rate_flat(double p_v) { critical_rate_flat = p_v; }
double StatModifierProfile::get_critical_rate_flat() const { return critical_rate_flat; }
void StatModifierProfile::set_guard_rate_flat(double p_v) { guard_rate_flat = p_v; }
double StatModifierProfile::get_guard_rate_flat() const { return guard_rate_flat; }

// 与ダメージ・回復・コスト・チャージ・狙われ度
void StatModifierProfile::set_physical_damage_bonus_rate(double p_v) { physical_damage_bonus_rate = p_v; }
double StatModifierProfile::get_physical_damage_bonus_rate() const { return physical_damage_bonus_rate; }
void StatModifierProfile::set_magic_damage_bonus_rate(double p_v) { magic_damage_bonus_rate = p_v; }
double StatModifierProfile::get_magic_damage_bonus_rate() const { return magic_damage_bonus_rate; }
void StatModifierProfile::set_heal_bonus_rate(double p_v) { heal_bonus_rate = p_v; }
double StatModifierProfile::get_heal_bonus_rate() const { return heal_bonus_rate; }
void StatModifierProfile::set_item_effect_bonus_rate(double p_v) { item_effect_bonus_rate = p_v; }
double StatModifierProfile::get_item_effect_bonus_rate() const { return item_effect_bonus_rate; }
void StatModifierProfile::set_hp_cost_reduction_rate(double p_v) { hp_cost_reduction_rate = p_v; }
double StatModifierProfile::get_hp_cost_reduction_rate() const { return hp_cost_reduction_rate; }
void StatModifierProfile::set_mp_cost_reduction_rate(double p_v) { mp_cost_reduction_rate = p_v; }
double StatModifierProfile::get_mp_cost_reduction_rate() const { return mp_cost_reduction_rate; }
void StatModifierProfile::set_tp_cost_reduction_rate(double p_v) { tp_cost_reduction_rate = p_v; }
double StatModifierProfile::get_tp_cost_reduction_rate() const { return tp_cost_reduction_rate; }
void StatModifierProfile::set_cost_reduction_tags(const godot::PackedStringArray &p_tags) { cost_reduction_tags = p_tags; }
godot::PackedStringArray StatModifierProfile::get_cost_reduction_tags() const { return cost_reduction_tags; }
void StatModifierProfile::set_tp_charge_bonus_rate(double p_v) { tp_charge_bonus_rate = p_v; }
double StatModifierProfile::get_tp_charge_bonus_rate() const { return tp_charge_bonus_rate; }
void StatModifierProfile::set_target_rate_bonus(double p_v) { target_rate_bonus = p_v; }
double StatModifierProfile::get_target_rate_bonus() const { return target_rate_bonus; }

// 行動優先度・連続行動
void StatModifierProfile::set_action_priority(int32_t p_v) { action_priority = p_v; }
int32_t StatModifierProfile::get_action_priority() const { return action_priority; }
void StatModifierProfile::set_extra_action_chance(double p_v) { extra_action_chance = std::clamp(p_v, 0.0, 1.0); }
double StatModifierProfile::get_extra_action_chance() const { return extra_action_chance; }
void StatModifierProfile::set_extra_action_roll_count(int32_t p_v) { extra_action_roll_count = std::max(0, p_v); }
int32_t StatModifierProfile::get_extra_action_roll_count() const { return extra_action_roll_count; }
void StatModifierProfile::set_extra_action_guaranteed(int32_t p_v) { extra_action_guaranteed = std::max(0, p_v); }
int32_t StatModifierProfile::get_extra_action_guaranteed() const { return extra_action_guaranteed; }
void StatModifierProfile::set_skill_type_1_extra_activations(int32_t p_v) { skill_type_1_extra_activations = p_v; }
int32_t StatModifierProfile::get_skill_type_1_extra_activations() const { return skill_type_1_extra_activations; }
void StatModifierProfile::set_skill_type_2_extra_activations(int32_t p_v) { skill_type_2_extra_activations = p_v; }
int32_t StatModifierProfile::get_skill_type_2_extra_activations() const { return skill_type_2_extra_activations; }
void StatModifierProfile::set_skill_type_3_extra_activations(int32_t p_v) { skill_type_3_extra_activations = p_v; }
int32_t StatModifierProfile::get_skill_type_3_extra_activations() const { return skill_type_3_extra_activations; }

// 被ダメージ軽減・クリティカル無効・状態異常ターン
void StatModifierProfile::set_physical_damage_reduction_rate(double p_v) { physical_damage_reduction_rate = p_v; }
double StatModifierProfile::get_physical_damage_reduction_rate() const { return physical_damage_reduction_rate; }
void StatModifierProfile::set_magic_damage_reduction_rate(double p_v) { magic_damage_reduction_rate = p_v; }
double StatModifierProfile::get_magic_damage_reduction_rate() const { return magic_damage_reduction_rate; }
void StatModifierProfile::set_critical_nullify_rate(double p_v) { critical_nullify_rate = std::clamp(p_v, 0.0, 1.0); }
double StatModifierProfile::get_critical_nullify_rate() const { return critical_nullify_rate; }
void StatModifierProfile::set_inflict_status_turn_bonus(int32_t p_v) { inflict_status_turn_bonus = p_v; }
int32_t StatModifierProfile::get_inflict_status_turn_bonus() const { return inflict_status_turn_bonus; }
void StatModifierProfile::set_receive_status_turn_reduction(int32_t p_v) { receive_status_turn_reduction = p_v; }
int32_t StatModifierProfile::get_receive_status_turn_reduction() const { return receive_status_turn_reduction; }

// 反射・武器依存無視
void StatModifierProfile::set_physical_damage_reflect_rate(double p_v) { physical_damage_reflect_rate = std::max(0.0, p_v); }
double StatModifierProfile::get_physical_damage_reflect_rate() const { return physical_damage_reflect_rate; }
void StatModifierProfile::set_magic_damage_reflect_rate(double p_v) { magic_damage_reflect_rate = std::max(0.0, p_v); }
double StatModifierProfile::get_magic_damage_reflect_rate() const { return magic_damage_reflect_rate; }
void StatModifierProfile::set_ignore_weapon_evasion(bool p_v) { ignore_weapon_evasion = p_v; }
bool StatModifierProfile::get_ignore_weapon_evasion() const { return ignore_weapon_evasion; }
void StatModifierProfile::set_ignore_weapon_guard(bool p_v) { ignore_weapon_guard = p_v; }
bool StatModifierProfile::get_ignore_weapon_guard() const { return ignore_weapon_guard; }
void StatModifierProfile::set_physical_skill_reflect_rate(double p_v) { physical_skill_reflect_rate = std::clamp(p_v, 0.0, 1.0); }
double StatModifierProfile::get_physical_skill_reflect_rate() const { return physical_skill_reflect_rate; }
void StatModifierProfile::set_magic_skill_reflect_rate(double p_v) { magic_skill_reflect_rate = std::clamp(p_v, 0.0, 1.0); }
double StatModifierProfile::get_magic_skill_reflect_rate() const { return magic_skill_reflect_rate; }

// 属性耐性・属性威力・状態異常耐性
void StatModifierProfile::set_element_resistances(const godot::Dictionary &p_dict) { element_resistances = p_dict; }
godot::Dictionary StatModifierProfile::get_element_resistances() const { return element_resistances; }
void StatModifierProfile::set_element_power_bonuses(const godot::Dictionary &p_dict) { element_power_bonuses = p_dict; }
godot::Dictionary StatModifierProfile::get_element_power_bonuses() const { return element_power_bonuses; }
void StatModifierProfile::set_status_resistances(const godot::Dictionary &p_dict) { status_resistances = p_dict; }
godot::Dictionary StatModifierProfile::get_status_resistances() const { return status_resistances; }
void StatModifierProfile::set_element_weakness_reduction_rate(double p_v) { element_weakness_reduction_rate = std::clamp(p_v, -5.0, 1.0); }
double StatModifierProfile::get_element_weakness_reduction_rate() const { return element_weakness_reduction_rate; }

void StatModifierProfile::set_skill_tags(const godot::PackedStringArray &p_tags) { skill_tags = p_tags; }
godot::PackedStringArray StatModifierProfile::get_skill_tags() const { return skill_tags; }
void StatModifierProfile::set_exp_gain_bonus_rate(double p_v) { exp_gain_bonus_rate = std::clamp(p_v, -0.9, 10.0); }
double StatModifierProfile::get_exp_gain_bonus_rate() const { return exp_gain_bonus_rate; }
void StatModifierProfile::set_gold_gain_bonus_rate(double p_v) { gold_gain_bonus_rate = std::clamp(p_v, -0.9, 10.0); }
double StatModifierProfile::get_gold_gain_bonus_rate() const { return gold_gain_bonus_rate; }
void StatModifierProfile::set_drop_rate_bonus_rate(double p_v) { drop_rate_bonus_rate = std::clamp(p_v, -1.0, 10.0); }
double StatModifierProfile::get_drop_rate_bonus_rate() const { return drop_rate_bonus_rate; }
void StatModifierProfile::set_steal_bonus_count(int32_t p_v) { steal_bonus_count = std::clamp(p_v, 0, 99); }
int32_t StatModifierProfile::get_steal_bonus_count() const { return steal_bonus_count; }
void StatModifierProfile::set_steal_bonus_rate(double p_v) { steal_bonus_rate = std::clamp(p_v, -1.0, 10.0); }
double StatModifierProfile::get_steal_bonus_rate() const { return steal_bonus_rate; }

// HP / MP / TP 自動回復率
void StatModifierProfile::set_hp_regen_flat(int32_t p_v) { hp_regen_flat = p_v; }
int32_t StatModifierProfile::get_hp_regen_flat() const { return hp_regen_flat; }
void StatModifierProfile::set_hp_regen_max_hp_rate(double p_v) { hp_regen_max_hp_rate = p_v; }
double StatModifierProfile::get_hp_regen_max_hp_rate() const { return hp_regen_max_hp_rate; }
void StatModifierProfile::set_hp_regen_level_rate(double p_v) { hp_regen_level_rate = p_v; }
double StatModifierProfile::get_hp_regen_level_rate() const { return hp_regen_level_rate; }
void StatModifierProfile::set_hp_regen_element_id(const godot::String &p_id) { hp_regen_element_id = p_id; }
godot::String StatModifierProfile::get_hp_regen_element_id() const { return hp_regen_element_id; }
void StatModifierProfile::set_hp_regen_absorb_mode(int32_t p_mode) { hp_regen_absorb_mode = std::clamp(p_mode, 0, 1); }
int32_t StatModifierProfile::get_hp_regen_absorb_mode() const { return hp_regen_absorb_mode; }
void StatModifierProfile::set_mp_regen_flat(int32_t p_v) { mp_regen_flat = p_v; }
int32_t StatModifierProfile::get_mp_regen_flat() const { return mp_regen_flat; }
void StatModifierProfile::set_mp_regen_max_mp_rate(double p_v) { mp_regen_max_mp_rate = p_v; }
double StatModifierProfile::get_mp_regen_max_mp_rate() const { return mp_regen_max_mp_rate; }
void StatModifierProfile::set_mp_regen_level_rate(double p_v) { mp_regen_level_rate = p_v; }
double StatModifierProfile::get_mp_regen_level_rate() const { return mp_regen_level_rate; }
void StatModifierProfile::set_mp_regen_element_id(const godot::String &p_id) { mp_regen_element_id = p_id; }
godot::String StatModifierProfile::get_mp_regen_element_id() const { return mp_regen_element_id; }
void StatModifierProfile::set_mp_regen_absorb_mode(int32_t p_mode) { mp_regen_absorb_mode = std::clamp(p_mode, 0, 1); }
int32_t StatModifierProfile::get_mp_regen_absorb_mode() const { return mp_regen_absorb_mode; }
void StatModifierProfile::set_tp_regen_flat(double p_v) { tp_regen_flat = p_v; }
double StatModifierProfile::get_tp_regen_flat() const { return tp_regen_flat; }
void StatModifierProfile::set_tp_regen_max_tp_rate(double p_v) { tp_regen_max_tp_rate = p_v; }
double StatModifierProfile::get_tp_regen_max_tp_rate() const { return tp_regen_max_tp_rate; }
void StatModifierProfile::set_tp_regen_level_rate(double p_v) { tp_regen_level_rate = p_v; }
double StatModifierProfile::get_tp_regen_level_rate() const { return tp_regen_level_rate; }
void StatModifierProfile::set_tp_regen_element_id(const godot::String &p_id) { tp_regen_element_id = p_id; }
godot::String StatModifierProfile::get_tp_regen_element_id() const { return tp_regen_element_id; }
void StatModifierProfile::set_tp_regen_absorb_mode(int32_t p_mode) { tp_regen_absorb_mode = std::clamp(p_mode, 0, 1); }
int32_t StatModifierProfile::get_tp_regen_absorb_mode() const { return tp_regen_absorb_mode; }

// 被弾時 HP / MP / TP 回復
void StatModifierProfile::set_on_hit_hp_flat(int32_t p_v) { on_hit_hp_flat = p_v; }
int32_t StatModifierProfile::get_on_hit_hp_flat() const { return on_hit_hp_flat; }
void StatModifierProfile::set_on_hit_hp_max_hp_rate(double p_v) { on_hit_hp_max_hp_rate = p_v; }
double StatModifierProfile::get_on_hit_hp_max_hp_rate() const { return on_hit_hp_max_hp_rate; }
void StatModifierProfile::set_on_hit_hp_level_rate(double p_v) { on_hit_hp_level_rate = p_v; }
double StatModifierProfile::get_on_hit_hp_level_rate() const { return on_hit_hp_level_rate; }
void StatModifierProfile::set_on_hit_hp_element_id(const godot::String &p_id) { on_hit_hp_element_id = p_id; }
godot::String StatModifierProfile::get_on_hit_hp_element_id() const { return on_hit_hp_element_id; }
void StatModifierProfile::set_on_hit_hp_absorb_mode(int32_t p_mode) { on_hit_hp_absorb_mode = std::clamp(p_mode, 0, 1); }
int32_t StatModifierProfile::get_on_hit_hp_absorb_mode() const { return on_hit_hp_absorb_mode; }
void StatModifierProfile::set_on_hit_mp_flat(int32_t p_v) { on_hit_mp_flat = p_v; }
int32_t StatModifierProfile::get_on_hit_mp_flat() const { return on_hit_mp_flat; }
void StatModifierProfile::set_on_hit_mp_max_mp_rate(double p_v) { on_hit_mp_max_mp_rate = p_v; }
double StatModifierProfile::get_on_hit_mp_max_mp_rate() const { return on_hit_mp_max_mp_rate; }
void StatModifierProfile::set_on_hit_mp_level_rate(double p_v) { on_hit_mp_level_rate = p_v; }
double StatModifierProfile::get_on_hit_mp_level_rate() const { return on_hit_mp_level_rate; }
void StatModifierProfile::set_on_hit_mp_damage_rate(double p_v) { on_hit_mp_damage_rate = p_v; }
double StatModifierProfile::get_on_hit_mp_damage_rate() const { return on_hit_mp_damage_rate; }
void StatModifierProfile::set_on_hit_mp_element_id(const godot::String &p_id) { on_hit_mp_element_id = p_id; }
godot::String StatModifierProfile::get_on_hit_mp_element_id() const { return on_hit_mp_element_id; }
void StatModifierProfile::set_on_hit_mp_absorb_mode(int32_t p_mode) { on_hit_mp_absorb_mode = std::clamp(p_mode, 0, 1); }
int32_t StatModifierProfile::get_on_hit_mp_absorb_mode() const { return on_hit_mp_absorb_mode; }
void StatModifierProfile::set_on_hit_tp_flat(double p_v) { on_hit_tp_flat = p_v; }
double StatModifierProfile::get_on_hit_tp_flat() const { return on_hit_tp_flat; }
void StatModifierProfile::set_on_hit_tp_max_tp_rate(double p_v) { on_hit_tp_max_tp_rate = p_v; }
double StatModifierProfile::get_on_hit_tp_max_tp_rate() const { return on_hit_tp_max_tp_rate; }
void StatModifierProfile::set_on_hit_tp_level_rate(double p_v) { on_hit_tp_level_rate = p_v; }
double StatModifierProfile::get_on_hit_tp_level_rate() const { return on_hit_tp_level_rate; }
void StatModifierProfile::set_on_hit_tp_element_id(const godot::String &p_id) { on_hit_tp_element_id = p_id; }
godot::String StatModifierProfile::get_on_hit_tp_element_id() const { return on_hit_tp_element_id; }
void StatModifierProfile::set_on_hit_tp_absorb_mode(int32_t p_mode) { on_hit_tp_absorb_mode = std::clamp(p_mode, 0, 1); }
int32_t StatModifierProfile::get_on_hit_tp_absorb_mode() const { return on_hit_tp_absorb_mode; }

// 防御フラグ・ダメージ減少率
void StatModifierProfile::set_is_guard_state(bool p_v) { is_guard_state = p_v; }
bool StatModifierProfile::get_is_guard_state() const { return is_guard_state; }
void StatModifierProfile::set_guard_damage_reduction_rate(double p_v) { guard_damage_reduction_rate = std::clamp(p_v, 0.0, 1.0); }
double StatModifierProfile::get_guard_damage_reduction_rate() const { return guard_damage_reduction_rate; }

// 回避係数・オプション
void StatModifierProfile::set_evasion_coefficient(int32_t p_v) { evasion_coefficient = p_v; }
int32_t StatModifierProfile::get_evasion_coefficient() const { return evasion_coefficient; }
void StatModifierProfile::set_evasion_coeff_physical(bool p_v) { evasion_coeff_physical = p_v; }
bool StatModifierProfile::get_evasion_coeff_physical() const { return evasion_coeff_physical; }
void StatModifierProfile::set_evasion_coeff_magic(bool p_v) { evasion_coeff_magic = p_v; }
bool StatModifierProfile::get_evasion_coeff_magic() const { return evasion_coeff_magic; }
void StatModifierProfile::set_evasion_coeff_other(bool p_v) { evasion_coeff_other = p_v; }
bool StatModifierProfile::get_evasion_coeff_other() const { return evasion_coeff_other; }

// 無敵フラグ
void StatModifierProfile::set_is_invincible(bool p_v) { is_invincible = p_v; }
bool StatModifierProfile::get_is_invincible() const { return is_invincible; }
void StatModifierProfile::set_reverse_damage(bool p_v) { reverse_damage = p_v; }
bool StatModifierProfile::get_reverse_damage() const { return reverse_damage; }

// 攻撃時属性付与・攻撃時状態付与
void StatModifierProfile::set_attack_element_ids(const godot::PackedStringArray &p_ids) { attack_element_ids = p_ids; }
godot::PackedStringArray StatModifierProfile::get_attack_element_ids() const { return attack_element_ids; }
void StatModifierProfile::set_attack_status_inflicts(const godot::TypedArray<StatusInflictEntry> &p_entries) { attack_status_inflicts = p_entries; }
godot::TypedArray<StatusInflictEntry> StatModifierProfile::get_attack_status_inflicts() const { return attack_status_inflicts; }

void StatModifierProfile::set_weapon_hp_drain_rate(double p_v) { weapon_hp_drain_rate = std::max(0.0, p_v); }
double StatModifierProfile::get_weapon_hp_drain_rate() const { return weapon_hp_drain_rate; }
void StatModifierProfile::set_weapon_mp_drain_rate(double p_v) { weapon_mp_drain_rate = std::max(0.0, p_v); }
double StatModifierProfile::get_weapon_mp_drain_rate() const { return weapon_mp_drain_rate; }
void StatModifierProfile::set_no_status_remove_on_attack_rate(double p_v) { no_status_remove_on_attack_rate = std::clamp(p_v, 0.0, 1.0); }
double StatModifierProfile::get_no_status_remove_on_attack_rate() const { return no_status_remove_on_attack_rate; }
void StatModifierProfile::set_auto_action_cancel_rate(double p_v) { auto_action_cancel_rate = std::clamp(p_v, 0.0, 1.0); }
double StatModifierProfile::get_auto_action_cancel_rate() const { return auto_action_cancel_rate; }
void StatModifierProfile::set_metal_bonus_damage(int32_t p_v) { metal_bonus_damage = p_v; }
int32_t StatModifierProfile::get_metal_bonus_damage() const { return metal_bonus_damage; }
void StatModifierProfile::set_encounter_reduction_rate(double p_v) { encounter_reduction_rate = std::clamp(p_v, -5.0, 5.0); }
double StatModifierProfile::get_encounter_reduction_rate() const { return encounter_reduction_rate; }
void StatModifierProfile::set_weapon_followup_skill_id(const godot::String &p_id) { weapon_followup_skill_id = p_id.strip_edges(); }
godot::String StatModifierProfile::get_weapon_followup_skill_id() const { return weapon_followup_skill_id; }
void StatModifierProfile::set_weapon_followup_skill_chance(double p_v) { weapon_followup_skill_chance = std::clamp(p_v, 0.0, 1.0); }
double StatModifierProfile::get_weapon_followup_skill_chance() const { return weapon_followup_skill_chance; }
void StatModifierProfile::set_auto_status_ids(const godot::PackedStringArray &p_ids) { auto_status_ids = p_ids; }
godot::PackedStringArray StatModifierProfile::get_auto_status_ids() const { return auto_status_ids; }
void StatModifierProfile::set_weapon_equipable_slot_ids(const godot::PackedStringArray &p_slot_ids) { weapon_equipable_slot_ids = p_slot_ids; }
godot::PackedStringArray StatModifierProfile::get_weapon_equipable_slot_ids() const { return weapon_equipable_slot_ids; }

void StatModifierProfile::set_stat_dependent_modifiers(const godot::TypedArray<StatDependentModifierEntry> &p_entries) { stat_dependent_modifiers = p_entries; }
godot::TypedArray<StatDependentModifierEntry> StatModifierProfile::get_stat_dependent_modifiers() const { return stat_dependent_modifiers; }
void StatModifierProfile::set_full_heal_block_resistance(double p_v) { full_heal_block_resistance = std::clamp(p_v, -10.0, 10.0); }
double StatModifierProfile::get_full_heal_block_resistance() const { return full_heal_block_resistance; }
void StatModifierProfile::set_shield_damage_resistance(double p_v) { shield_damage_resistance = std::clamp(p_v, -10.0, 10.0); }
double StatModifierProfile::get_shield_damage_resistance() const { return shield_damage_resistance; }
void StatModifierProfile::set_surprise_reduction_rate(double p_v) { surprise_reduction_rate = std::clamp(p_v, -10.0, 10.0); }
double StatModifierProfile::get_surprise_reduction_rate() const { return surprise_reduction_rate; }
void StatModifierProfile::set_preemptive_bonus_rate(double p_v) { preemptive_bonus_rate = std::clamp(p_v, -10.0, 10.0); }
double StatModifierProfile::get_preemptive_bonus_rate() const { return preemptive_bonus_rate; }
void StatModifierProfile::set_guard_se_override_id(const godot::String &p_id) { guard_se_override_id = p_id.strip_edges(); }
godot::String StatModifierProfile::get_guard_se_override_id() const { return guard_se_override_id; }

} // namespace hrpg
