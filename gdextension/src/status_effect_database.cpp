#include "status_effect_database.h"

#include <algorithm>
#include <string>
#include <unordered_set>

namespace hrpg {

void StatusEffectData::_bind_methods() {
	using namespace godot;

#define BIND_STR(name)                                                                     \
	ClassDB::bind_method(D_METHOD("set_" #name, "value"), &StatusEffectData::set_##name);  \
	ClassDB::bind_method(D_METHOD("get_" #name), &StatusEffectData::get_##name);           \
	ADD_PROPERTY(PropertyInfo(Variant::STRING, #name), "set_" #name, "get_" #name)

#define BIND_BOOL(name)                                                                    \
	ClassDB::bind_method(D_METHOD("set_" #name, "value"), &StatusEffectData::set_##name);  \
	ClassDB::bind_method(D_METHOD("get_" #name), &StatusEffectData::get_##name);           \
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, #name), "set_" #name, "get_" #name)

#define BIND_INT(name, hint)                                                               \
	ClassDB::bind_method(D_METHOD("set_" #name, "value"), &StatusEffectData::set_##name);  \
	ClassDB::bind_method(D_METHOD("get_" #name), &StatusEffectData::get_##name);           \
	ADD_PROPERTY(PropertyInfo(Variant::INT, #name, PROPERTY_HINT_RANGE, hint), "set_" #name, "get_" #name)

#define BIND_FLOAT(name, hint)                                                             \
	ClassDB::bind_method(D_METHOD("set_" #name, "value"), &StatusEffectData::set_##name);  \
	ClassDB::bind_method(D_METHOD("get_" #name), &StatusEffectData::get_##name);           \
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, #name, PROPERTY_HINT_RANGE, hint), "set_" #name, "get_" #name)

	ADD_GROUP("Identity & Duration", "");
	BIND_STR(status_id);
	BIND_STR(display_name);

	ClassDB::bind_method(D_METHOD("set_description", "description"), &StatusEffectData::set_description);
	ClassDB::bind_method(D_METHOD("get_description"), &StatusEffectData::get_description);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "description", PROPERTY_HINT_MULTILINE_TEXT), "set_description", "get_description");

	BIND_STR(shared_target_status_id);

	BIND_BOOL(is_debuff);
	BIND_BOOL(is_hidden);
	BIND_BOOL(popup_enabled);
	BIND_STR(popup_display_name);
	BIND_INT(effect_priority, "-9999,9999,1");
	BIND_INT(icon_set_id, "-1,999999,1");
	BIND_INT(icon_pattern_index, "0,999999,1");
	BIND_INT(min_duration, "1,99,1");
	BIND_INT(max_duration, "1,99,1");
	BIND_BOOL(is_permanent);
	ClassDB::bind_method(D_METHOD("set_duration_calc_mode", "mode"), &StatusEffectData::set_duration_calc_mode);
	ClassDB::bind_method(D_METHOD("get_duration_calc_mode"), &StatusEffectData::get_duration_calc_mode);
	ADD_PROPERTY(
			PropertyInfo(Variant::INT, "duration_calc_mode", PROPERTY_HINT_ENUM, "Overwrite:0,Add:1"),
			"set_duration_calc_mode",
			"get_duration_calc_mode");
	BIND_INT(duration_add_max, "0,99,1");
	ClassDB::bind_method(D_METHOD("set_end_timing", "timing"), &StatusEffectData::set_end_timing);
	ClassDB::bind_method(D_METHOD("get_end_timing"), &StatusEffectData::get_end_timing);
	ADD_PROPERTY(
			PropertyInfo(Variant::INT, "end_timing", PROPERTY_HINT_ENUM, "TurnStart:0,BeforeAction:1,AfterAction:2,TurnEnd:3"),
			"set_end_timing",
			"get_end_timing");

	// 旧 default_duration 互換（既存 .tres のデシリアライズ互換維持）
	ClassDB::bind_method(D_METHOD("set_default_duration", "turns"), &StatusEffectData::set_default_duration);
	ClassDB::bind_method(D_METHOD("get_default_duration"), &StatusEffectData::get_default_duration);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "default_duration", PROPERTY_HINT_NONE, "", PROPERTY_USAGE_NO_EDITOR), "set_default_duration", "get_default_duration");

	ADD_GROUP("Messages", "");
	BIND_STR(apply_message_ally);
	BIND_STR(apply_message_enemy);
	BIND_STR(persist_message);
	BIND_STR(remove_message_ally);
	BIND_STR(remove_message_enemy);

	ADD_GROUP("Instant Death & Action Restriction", "");
	ClassDB::bind_method(D_METHOD("set_instant_death_mode", "mode"), &StatusEffectData::set_instant_death_mode);
	ClassDB::bind_method(D_METHOD("get_instant_death_mode"), &StatusEffectData::get_instant_death_mode);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "instant_death_mode", PROPERTY_HINT_ENUM, "None:0,WipeState:1,KO:2"), "set_instant_death_mode", "get_instant_death_mode");

	ClassDB::bind_method(D_METHOD("set_action_restriction", "mode"), &StatusEffectData::set_action_restriction);
	ClassDB::bind_method(D_METHOD("get_action_restriction"), &StatusEffectData::get_action_restriction);
	ADD_PROPERTY(
			PropertyInfo(Variant::INT, "action_restriction", PROPERTY_HINT_ENUM, "None:0,AttackEnemy:1,AttackAny:2,AttackAlly:3,AttackSelf:4,CannotAct:5"),
			"set_action_restriction",
			"get_action_restriction");
	BIND_FLOAT(action_restriction_chance, "0.0,1.0,0.01");
	ClassDB::bind_method(D_METHOD("set_auto_battle_priority_bonus", "bonus"), &StatusEffectData::set_auto_battle_priority_bonus);
	ClassDB::bind_method(D_METHOD("get_auto_battle_priority_bonus"), &StatusEffectData::get_auto_battle_priority_bonus);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "auto_battle_priority_bonus", PROPERTY_HINT_RANGE, "-9999,9999,1"), "set_auto_battle_priority_bonus", "get_auto_battle_priority_bonus");

	ADD_GROUP("Element Link", "");
	ClassDB::bind_method(D_METHOD("set_resist_element_ids", "ids"), &StatusEffectData::set_resist_element_ids);
	ClassDB::bind_method(D_METHOD("get_resist_element_ids"), &StatusEffectData::get_resist_element_ids);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "resist_element_ids"), "set_resist_element_ids", "get_resist_element_ids");

	ClassDB::bind_method(D_METHOD("set_power_bonus_element_ids", "ids"), &StatusEffectData::set_power_bonus_element_ids);
	ClassDB::bind_method(D_METHOD("get_power_bonus_element_ids"), &StatusEffectData::get_power_bonus_element_ids);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "power_bonus_element_ids"), "set_power_bonus_element_ids", "get_power_bonus_element_ids");

	// 旧 refer_element_power_bonus 互換（既存 .tres のデシリアライズ互換のみ維持）
	ClassDB::bind_method(D_METHOD("set_refer_element_power_bonus", "value"), &StatusEffectData::set_refer_element_power_bonus);
	ClassDB::bind_method(D_METHOD("get_refer_element_power_bonus"), &StatusEffectData::get_refer_element_power_bonus);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "refer_element_power_bonus", PROPERTY_HINT_NONE, "", PROPERTY_USAGE_NO_EDITOR), "set_refer_element_power_bonus", "get_refer_element_power_bonus");

	ADD_GROUP("Overlap Rules", "");
	const String overlap_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":StatusOverlapEntry";
	ClassDB::bind_method(D_METHOD("set_overlap_rules", "entries"), &StatusEffectData::set_overlap_rules);
	ClassDB::bind_method(D_METHOD("get_overlap_rules"), &StatusEffectData::get_overlap_rules);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "overlap_rules", PROPERTY_HINT_ARRAY_TYPE, overlap_hint), "set_overlap_rules", "get_overlap_rules");

	ADD_GROUP("Removal & Auto-Revive", "");
	BIND_FLOAT(remove_on_physical_damage_chance, "0.0,1.0,0.01");
	BIND_FLOAT(remove_on_magic_damage_chance, "0.0,1.0,0.01");
	BIND_FLOAT(remove_on_other_damage_chance, "0.0,1.0,0.01");
	BIND_FLOAT(remove_on_physical_evade_chance, "0.0,1.0,0.01");
	BIND_FLOAT(remove_on_magic_evade_chance, "0.0,1.0,0.01");
	BIND_FLOAT(remove_on_other_evade_chance, "0.0,1.0,0.01");
	// 旧 remove_on_evade_chance 互換（既存 .tres のデシリアライズ互換＋3区分自動移行のみ）
	ClassDB::bind_method(D_METHOD("set_remove_on_evade_chance", "value"), &StatusEffectData::set_remove_on_evade_chance);
	ClassDB::bind_method(D_METHOD("get_remove_on_evade_chance"), &StatusEffectData::get_remove_on_evade_chance);
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "remove_on_evade_chance", PROPERTY_HINT_NONE, "", PROPERTY_USAGE_NO_EDITOR), "set_remove_on_evade_chance", "get_remove_on_evade_chance");
	BIND_FLOAT(remove_on_deal_damage_chance, "0.0,1.0,0.01");
	BIND_FLOAT(remove_on_guard_chance, "0.0,1.0,0.01");
	BIND_BOOL(remove_on_map_move);
	BIND_BOOL(remove_on_battle_end);
	BIND_BOOL(remove_on_death);

	ADD_GROUP("On-Apply Options", "");
	BIND_BOOL(reset_atb_on_apply);
	BIND_BOOL(disable_shield_reduction);
	const String assign_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":StatusEffectValueAssignEntry";
	ClassDB::bind_method(D_METHOD("set_effect_value_assignments", "entries"), &StatusEffectData::set_effect_value_assignments);
	ClassDB::bind_method(D_METHOD("get_effect_value_assignments"), &StatusEffectData::get_effect_value_assignments);
	ClassDB::bind_method(D_METHOD("get_effective_effect_value_assignments"), &StatusEffectData::get_effective_effect_value_assignments);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "effect_value_assignments", PROPERTY_HINT_ARRAY_TYPE, assign_hint), "set_effect_value_assignments", "get_effect_value_assignments");

	// 旧単一指定互換（既存 .tres のデシリアライズ互換のみ維持）
	ClassDB::bind_method(D_METHOD("set_effect_value_source_stat", "stat"), &StatusEffectData::set_effect_value_source_stat);
	ClassDB::bind_method(D_METHOD("get_effect_value_source_stat"), &StatusEffectData::get_effect_value_source_stat);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "effect_value_source_stat", PROPERTY_HINT_NONE, "", PROPERTY_USAGE_NO_EDITOR), "set_effect_value_source_stat", "get_effect_value_source_stat");
	ClassDB::bind_method(D_METHOD("set_effect_value_source_rate", "rate"), &StatusEffectData::set_effect_value_source_rate);
	ClassDB::bind_method(D_METHOD("get_effect_value_source_rate"), &StatusEffectData::get_effect_value_source_rate);
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "effect_value_source_rate", PROPERTY_HINT_NONE, "", PROPERTY_USAGE_NO_EDITOR), "set_effect_value_source_rate", "get_effect_value_source_rate");
	ClassDB::bind_method(D_METHOD("set_effect_value_target_stat", "stat"), &StatusEffectData::set_effect_value_target_stat);
	ClassDB::bind_method(D_METHOD("get_effect_value_target_stat"), &StatusEffectData::get_effect_value_target_stat);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "effect_value_target_stat", PROPERTY_HINT_NONE, "", PROPERTY_USAGE_NO_EDITOR), "set_effect_value_target_stat", "get_effect_value_target_stat");
	const String sim_inflict_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":StatusInflictEntry";
	ClassDB::bind_method(D_METHOD("set_simultaneous_status_inflicts", "entries"), &StatusEffectData::set_simultaneous_status_inflicts);
	ClassDB::bind_method(D_METHOD("get_simultaneous_status_inflicts"), &StatusEffectData::get_simultaneous_status_inflicts);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "simultaneous_status_inflicts", PROPERTY_HINT_ARRAY_TYPE, sim_inflict_hint), "set_simultaneous_status_inflicts", "get_simultaneous_status_inflicts");

	BIND_BOOL(auto_revive_enabled);
	BIND_INT(auto_revive_hp_flat, "0,99999,1");
	BIND_FLOAT(auto_revive_hp_rate, "0.0,1.0,0.01");
	BIND_FLOAT(auto_revive_hp_level_rate, "0.0,100.0,0.1");

	const String inflict_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":StatusInflictEntry";
	ClassDB::bind_method(D_METHOD("set_on_manual_remove_status_inflicts", "entries"), &StatusEffectData::set_on_manual_remove_status_inflicts);
	ClassDB::bind_method(D_METHOD("get_on_manual_remove_status_inflicts"), &StatusEffectData::get_on_manual_remove_status_inflicts);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "on_manual_remove_status_inflicts", PROPERTY_HINT_ARRAY_TYPE, inflict_hint), "set_on_manual_remove_status_inflicts", "get_on_manual_remove_status_inflicts");

	ClassDB::bind_method(D_METHOD("set_on_auto_remove_status_inflicts", "entries"), &StatusEffectData::set_on_auto_remove_status_inflicts);
	ClassDB::bind_method(D_METHOD("get_on_auto_remove_status_inflicts"), &StatusEffectData::get_on_auto_remove_status_inflicts);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "on_auto_remove_status_inflicts", PROPERTY_HINT_ARRAY_TYPE, inflict_hint), "set_on_auto_remove_status_inflicts", "get_on_auto_remove_status_inflicts");

	// 将来の装備などとも共通構造で管理できる「ステータス変化」タブ
	ADD_GROUP("Status Changes", "");
	ClassDB::bind_method(D_METHOD("set_stat_changes", "profile"), &StatusEffectData::set_stat_changes);
	ClassDB::bind_method(D_METHOD("get_stat_changes"), &StatusEffectData::get_stat_changes);
	ADD_PROPERTY(
			PropertyInfo(Variant::OBJECT, "stat_changes", PROPERTY_HINT_RESOURCE_TYPE, "StatModifierProfile"),
			"set_stat_changes",
			"get_stat_changes");

	ADD_GROUP("Jammers", "");
	ClassDB::bind_method(D_METHOD("set_jammers", "entries"), &StatusEffectData::set_jammers);
	ClassDB::bind_method(D_METHOD("get_jammers"), &StatusEffectData::get_jammers);
	const String jammer_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":JammerEntry";
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "jammers", PROPERTY_HINT_ARRAY_TYPE, jammer_hint), "set_jammers", "get_jammers");

	BIND_CONSTANT(INSTANT_DEATH_NONE);
	BIND_CONSTANT(INSTANT_DEATH_WIPE_STATE);
	BIND_CONSTANT(INSTANT_DEATH_KO);

	BIND_CONSTANT(ACTION_RESTRICTION_NONE);
	BIND_CONSTANT(ACTION_RESTRICTION_ATTACK_ENEMY);
	BIND_CONSTANT(ACTION_RESTRICTION_ATTACK_ANY);
	BIND_CONSTANT(ACTION_RESTRICTION_ATTACK_ALLY);
	BIND_CONSTANT(ACTION_RESTRICTION_ATTACK_SELF);
	BIND_CONSTANT(ACTION_RESTRICTION_CANNOT_ACT);

	BIND_CONSTANT(STATUS_DURATION_OVERWRITE);
	BIND_CONSTANT(STATUS_DURATION_ADD);

	BIND_CONSTANT(STATUS_END_TIMING_TURN_START);
	BIND_CONSTANT(STATUS_END_TIMING_BEFORE_ACTION);
	BIND_CONSTANT(STATUS_END_TIMING_AFTER_ACTION);
	BIND_CONSTANT(STATUS_END_TIMING_TURN_END);

#undef BIND_STR
#undef BIND_BOOL
#undef BIND_INT
#undef BIND_FLOAT
}

void StatusEffectData::set_status_id(const godot::String &p_id) { status_id = p_id; }
godot::String StatusEffectData::get_status_id() const { return status_id; }
void StatusEffectData::set_display_name(const godot::String &p_name) { display_name = p_name; }
godot::String StatusEffectData::get_display_name() const { return display_name; }
void StatusEffectData::set_description(const godot::String &p_desc) { description = p_desc; }
godot::String StatusEffectData::get_description() const { return description; }
void StatusEffectData::set_default_duration(int32_t p_turns) {
	const int32_t clamped = std::max(1, p_turns);
	min_duration = clamped;
	max_duration = clamped;
}
int32_t StatusEffectData::get_default_duration() const { return min_duration; }
void StatusEffectData::set_min_duration(int32_t p_turns) { min_duration = std::max(1, p_turns); }
int32_t StatusEffectData::get_min_duration() const { return min_duration; }
void StatusEffectData::set_max_duration(int32_t p_turns) { max_duration = std::max(1, p_turns); }
int32_t StatusEffectData::get_max_duration() const { return max_duration; }
void StatusEffectData::set_is_permanent(bool p_v) { is_permanent = p_v; }
bool StatusEffectData::get_is_permanent() const { return is_permanent; }
void StatusEffectData::set_is_debuff(bool p_is_debuff) { is_debuff = p_is_debuff; }
bool StatusEffectData::get_is_debuff() const { return is_debuff; }
void StatusEffectData::set_is_hidden(bool p_v) { is_hidden = p_v; }
bool StatusEffectData::get_is_hidden() const { return is_hidden; }
void StatusEffectData::set_popup_enabled(bool p_v) { popup_enabled = p_v; }
bool StatusEffectData::get_popup_enabled() const { return popup_enabled; }
void StatusEffectData::set_popup_display_name(const godot::String &p_name) { popup_display_name = p_name; }
godot::String StatusEffectData::get_popup_display_name() const { return popup_display_name; }
void StatusEffectData::set_effect_priority(int32_t p_priority) { effect_priority = p_priority; }
int32_t StatusEffectData::get_effect_priority() const { return effect_priority; }
void StatusEffectData::set_icon_set_id(int32_t p_id) { icon_set_id = (p_id < 0) ? -1 : p_id; }
int32_t StatusEffectData::get_icon_set_id() const { return icon_set_id; }
void StatusEffectData::set_icon_pattern_index(int32_t p_index) { icon_pattern_index = std::max<int32_t>(0, p_index); }
int32_t StatusEffectData::get_icon_pattern_index() const { return icon_pattern_index; }

void StatusEffectData::set_apply_message_ally(const godot::String &p_msg) { apply_message_ally = p_msg; }
godot::String StatusEffectData::get_apply_message_ally() const { return apply_message_ally; }
void StatusEffectData::set_apply_message_enemy(const godot::String &p_msg) { apply_message_enemy = p_msg; }
godot::String StatusEffectData::get_apply_message_enemy() const { return apply_message_enemy; }
void StatusEffectData::set_persist_message(const godot::String &p_msg) { persist_message = p_msg; }
godot::String StatusEffectData::get_persist_message() const { return persist_message; }
void StatusEffectData::set_remove_message_ally(const godot::String &p_msg) { remove_message_ally = p_msg; }
godot::String StatusEffectData::get_remove_message_ally() const { return remove_message_ally; }
void StatusEffectData::set_remove_message_enemy(const godot::String &p_msg) { remove_message_enemy = p_msg; }
godot::String StatusEffectData::get_remove_message_enemy() const { return remove_message_enemy; }

void StatusEffectData::set_instant_death_mode(int32_t p_mode) { instant_death_mode = std::clamp(p_mode, 0, 2); }
int32_t StatusEffectData::get_instant_death_mode() const { return instant_death_mode; }
void StatusEffectData::set_action_restriction(int32_t p_mode) { action_restriction = std::clamp(p_mode, 0, 5); }
int32_t StatusEffectData::get_action_restriction() const { return action_restriction; }
void StatusEffectData::set_action_restriction_chance(double p_chance) { action_restriction_chance = std::clamp(p_chance, 0.0, 1.0); }
double StatusEffectData::get_action_restriction_chance() const { return action_restriction_chance; }
void StatusEffectData::set_auto_battle_priority_bonus(int32_t p_bonus) { auto_battle_priority_bonus = std::clamp(p_bonus, -9999, 9999); }
int32_t StatusEffectData::get_auto_battle_priority_bonus() const { return auto_battle_priority_bonus; }

void StatusEffectData::set_resist_element_ids(const godot::PackedStringArray &p_ids) { resist_element_ids = p_ids; }
godot::PackedStringArray StatusEffectData::get_resist_element_ids() const { return resist_element_ids; }
void StatusEffectData::set_power_bonus_element_ids(const godot::PackedStringArray &p_ids) {
	power_bonus_element_ids = p_ids;
	// 明示設定された場合は旧互換フラグを解除して独立制御とする
	refer_element_power_bonus = false;
}
godot::PackedStringArray StatusEffectData::get_power_bonus_element_ids() const { return power_bonus_element_ids; }
void StatusEffectData::set_refer_element_power_bonus(bool p_v) { refer_element_power_bonus = p_v; }
bool StatusEffectData::get_refer_element_power_bonus() const { return refer_element_power_bonus; }

void StatusEffectData::set_overlap_rules(const godot::TypedArray<StatusOverlapEntry> &p_entries) { overlap_rules = p_entries; }
godot::TypedArray<StatusOverlapEntry> StatusEffectData::get_overlap_rules() const { return overlap_rules; }

void StatusEffectData::set_remove_on_physical_damage_chance(double p_v) { remove_on_physical_damage_chance = std::clamp(p_v, 0.0, 1.0); }
double StatusEffectData::get_remove_on_physical_damage_chance() const { return remove_on_physical_damage_chance; }
void StatusEffectData::set_remove_on_magic_damage_chance(double p_v) { remove_on_magic_damage_chance = std::clamp(p_v, 0.0, 1.0); }
double StatusEffectData::get_remove_on_magic_damage_chance() const { return remove_on_magic_damage_chance; }
void StatusEffectData::set_remove_on_other_damage_chance(double p_v) { remove_on_other_damage_chance = std::clamp(p_v, 0.0, 1.0); }
double StatusEffectData::get_remove_on_other_damage_chance() const { return remove_on_other_damage_chance; }
void StatusEffectData::set_remove_on_physical_evade_chance(double p_v) { remove_on_physical_evade_chance = std::clamp(p_v, 0.0, 1.0); }
double StatusEffectData::get_remove_on_physical_evade_chance() const { return remove_on_physical_evade_chance; }
void StatusEffectData::set_remove_on_magic_evade_chance(double p_v) { remove_on_magic_evade_chance = std::clamp(p_v, 0.0, 1.0); }
double StatusEffectData::get_remove_on_magic_evade_chance() const { return remove_on_magic_evade_chance; }
void StatusEffectData::set_remove_on_other_evade_chance(double p_v) { remove_on_other_evade_chance = std::clamp(p_v, 0.0, 1.0); }
double StatusEffectData::get_remove_on_other_evade_chance() const { return remove_on_other_evade_chance; }
void StatusEffectData::set_remove_on_evade_chance(double p_v) {
	const double clamped = std::clamp(p_v, 0.0, 1.0);
	remove_on_evade_chance = clamped;
	// 旧 .tres 読み込み時に3区分がすべて0であれば自動移行する
	if (clamped > 0.0 &&
			remove_on_physical_evade_chance == 0.0 &&
			remove_on_magic_evade_chance == 0.0 &&
			remove_on_other_evade_chance == 0.0) {
		remove_on_physical_evade_chance = clamped;
		remove_on_magic_evade_chance = clamped;
		remove_on_other_evade_chance = clamped;
	}
}
double StatusEffectData::get_remove_on_evade_chance() const { return remove_on_evade_chance; }
void StatusEffectData::set_remove_on_deal_damage_chance(double p_v) { remove_on_deal_damage_chance = std::clamp(p_v, 0.0, 1.0); }
double StatusEffectData::get_remove_on_deal_damage_chance() const { return remove_on_deal_damage_chance; }
void StatusEffectData::set_remove_on_guard_chance(double p_v) { remove_on_guard_chance = std::clamp(p_v, 0.0, 1.0); }
double StatusEffectData::get_remove_on_guard_chance() const { return remove_on_guard_chance; }
void StatusEffectData::set_remove_on_map_move(bool p_v) { remove_on_map_move = p_v; }
bool StatusEffectData::get_remove_on_map_move() const { return remove_on_map_move; }
void StatusEffectData::set_remove_on_battle_end(bool p_v) { remove_on_battle_end = p_v; }
bool StatusEffectData::get_remove_on_battle_end() const { return remove_on_battle_end; }
void StatusEffectData::set_remove_on_death(bool p_v) { remove_on_death = p_v; }
bool StatusEffectData::get_remove_on_death() const { return remove_on_death; }

void StatusEffectData::set_reset_atb_on_apply(bool p_v) { reset_atb_on_apply = p_v; }
bool StatusEffectData::get_reset_atb_on_apply() const { return reset_atb_on_apply; }
void StatusEffectData::set_disable_shield_reduction(bool p_v) { disable_shield_reduction = p_v; }
bool StatusEffectData::get_disable_shield_reduction() const { return disable_shield_reduction; }
void StatusEffectData::set_duration_calc_mode(int32_t p_mode) {
	duration_calc_mode = (p_mode == STATUS_DURATION_ADD) ? STATUS_DURATION_ADD : STATUS_DURATION_OVERWRITE;
}
int32_t StatusEffectData::get_duration_calc_mode() const { return duration_calc_mode; }
void StatusEffectData::set_duration_add_max(int32_t p_max) {
	duration_add_max = (p_max <= 0) ? 99 : std::clamp(p_max, 1, 99);
}
int32_t StatusEffectData::get_duration_add_max() const { return duration_add_max; }
int32_t StatusEffectData::get_effective_duration_add_max() const {
	return (duration_add_max <= 0) ? 99 : std::clamp(duration_add_max, 1, 99);
}
void StatusEffectData::set_end_timing(int32_t p_timing) {
	end_timing = std::clamp(p_timing, static_cast<int32_t>(STATUS_END_TIMING_TURN_START), static_cast<int32_t>(STATUS_END_TIMING_TURN_END));
}
int32_t StatusEffectData::get_end_timing() const { return end_timing; }
void StatusEffectData::set_effect_value_assignments(const godot::TypedArray<StatusEffectValueAssignEntry> &p_entries) {
	effect_value_assignments = p_entries;
}
godot::TypedArray<StatusEffectValueAssignEntry> StatusEffectData::get_effect_value_assignments() const {
	return effect_value_assignments;
}
godot::TypedArray<StatusEffectValueAssignEntry> StatusEffectData::get_effective_effect_value_assignments() const {
	if (!effect_value_assignments.is_empty()) {
		return effect_value_assignments;
	}
	godot::TypedArray<StatusEffectValueAssignEntry> fallback;
	if (effect_value_source_stat != DEP_STAT_NONE &&
			effect_value_target_stat != DEP_STAT_NONE &&
			effect_value_source_rate != 0.0) {
		godot::Ref<StatusEffectValueAssignEntry> entry;
		entry.instantiate();
		entry->set_source_stat(effect_value_source_stat);
		entry->set_source_rate(effect_value_source_rate);
		entry->set_target_stat(effect_value_target_stat);
		fallback.push_back(entry);
	}
	return fallback;
}
void StatusEffectData::set_effect_value_source_stat(int32_t p_stat) {
	effect_value_source_stat = std::clamp(p_stat, static_cast<int32_t>(DEP_STAT_NONE), static_cast<int32_t>(DEP_STAT_CUSTOM_5));
}
int32_t StatusEffectData::get_effect_value_source_stat() const { return effect_value_source_stat; }
void StatusEffectData::set_effect_value_source_rate(double p_rate) {
	effect_value_source_rate = std::clamp(p_rate, -100.0, 100.0);
}
double StatusEffectData::get_effect_value_source_rate() const { return effect_value_source_rate; }
void StatusEffectData::set_effect_value_target_stat(int32_t p_stat) {
	effect_value_target_stat = std::clamp(p_stat, static_cast<int32_t>(DEP_STAT_NONE), static_cast<int32_t>(DEP_STAT_MP_REGEN_FLAT));
}
int32_t StatusEffectData::get_effect_value_target_stat() const { return effect_value_target_stat; }
void StatusEffectData::set_simultaneous_status_inflicts(const godot::TypedArray<StatusInflictEntry> &p_entries) { simultaneous_status_inflicts = p_entries; }
godot::TypedArray<StatusInflictEntry> StatusEffectData::get_simultaneous_status_inflicts() const { return simultaneous_status_inflicts; }

void StatusEffectData::set_auto_revive_enabled(bool p_v) { auto_revive_enabled = p_v; }
bool StatusEffectData::get_auto_revive_enabled() const { return auto_revive_enabled; }
void StatusEffectData::set_auto_revive_hp_flat(int32_t p_v) { auto_revive_hp_flat = std::max(0, p_v); }
int32_t StatusEffectData::get_auto_revive_hp_flat() const { return auto_revive_hp_flat; }
void StatusEffectData::set_auto_revive_hp_rate(double p_v) { auto_revive_hp_rate = std::clamp(p_v, 0.0, 1.0); }
double StatusEffectData::get_auto_revive_hp_rate() const { return auto_revive_hp_rate; }
void StatusEffectData::set_auto_revive_hp_level_rate(double p_v) { auto_revive_hp_level_rate = std::max(0.0, p_v); }
double StatusEffectData::get_auto_revive_hp_level_rate() const { return auto_revive_hp_level_rate; }

void StatusEffectData::set_on_manual_remove_status_inflicts(const godot::TypedArray<StatusInflictEntry> &p_entries) { on_manual_remove_status_inflicts = p_entries; }
godot::TypedArray<StatusInflictEntry> StatusEffectData::get_on_manual_remove_status_inflicts() const { return on_manual_remove_status_inflicts; }
void StatusEffectData::set_on_auto_remove_status_inflicts(const godot::TypedArray<StatusInflictEntry> &p_entries) { on_auto_remove_status_inflicts = p_entries; }
godot::TypedArray<StatusInflictEntry> StatusEffectData::get_on_auto_remove_status_inflicts() const { return on_auto_remove_status_inflicts; }

void StatusEffectData::set_stat_changes(const godot::Ref<StatModifierProfile> &p_profile) { stat_changes = p_profile; }
godot::Ref<StatModifierProfile> StatusEffectData::get_stat_changes() const { return stat_changes; }
void StatusEffectData::set_jammers(const godot::TypedArray<JammerEntry> &p_entries) { jammers = p_entries; }
godot::TypedArray<JammerEntry> StatusEffectData::get_jammers() const { return jammers; }
void StatusEffectData::set_shared_target_status_id(const godot::String &p_id) { shared_target_status_id = p_id.strip_edges(); }
godot::String StatusEffectData::get_shared_target_status_id() const { return shared_target_status_id; }

void StatusEffectDatabase::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_status_effects", "effects"), &StatusEffectDatabase::set_status_effects);
	ClassDB::bind_method(D_METHOD("get_status_effects"), &StatusEffectDatabase::get_status_effects);
	const String status_array_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":StatusEffectData";
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "status_effects", PROPERTY_HINT_ARRAY_TYPE, status_array_hint), "set_status_effects", "get_status_effects");

	ClassDB::bind_method(D_METHOD("get_status_effect_by_id", "status_id"), &StatusEffectDatabase::get_status_effect_by_id);
	ClassDB::bind_method(D_METHOD("resolve_shared_target_status_id", "status_id"), &StatusEffectDatabase::resolve_shared_target_status_id);
	ClassDB::bind_method(D_METHOD("resolve_shared_target_status", "status_id"), &StatusEffectDatabase::resolve_shared_target_status);
}

void StatusEffectDatabase::set_status_effects(const godot::TypedArray<StatusEffectData> &p_effects) {
	status_effects = p_effects;
}

godot::TypedArray<StatusEffectData> StatusEffectDatabase::get_status_effects() const {
	return status_effects;
}

godot::Ref<StatusEffectData> StatusEffectDatabase::get_status_effect_by_id(const godot::String &p_status_id) const {
	if (p_status_id.is_empty()) {
		return godot::Ref<StatusEffectData>();
	}
	for (int64_t i = 0; i < status_effects.size(); ++i) {
		const godot::Ref<StatusEffectData> effect = status_effects[i];
		if (effect.is_valid() && effect->get_status_id() == p_status_id) {
			return effect;
		}
	}
	return godot::Ref<StatusEffectData>();
}

godot::String StatusEffectDatabase::resolve_shared_target_status_id(const godot::String &p_status_id) const {
	const godot::Ref<StatusEffectData> resolved = resolve_shared_target_status(p_status_id);
	return resolved.is_valid() ? resolved->get_status_id() : godot::String();
}

godot::Ref<StatusEffectData> StatusEffectDatabase::resolve_shared_target_status(const godot::String &p_status_id) const {
	const godot::String start_id = p_status_id.strip_edges();
	if (start_id.is_empty()) {
		return godot::Ref<StatusEffectData>();
	}
	const godot::Ref<StatusEffectData> start_data = get_status_effect_by_id(start_id);
	if (!start_data.is_valid()) {
		return godot::Ref<StatusEffectData>();
	}
	std::unordered_set<std::string> visited;
	godot::Ref<StatusEffectData> current = start_data;
	while (current.is_valid()) {
		const godot::String cur_id = current->get_status_id().strip_edges();
		const std::string cur_key(cur_id.utf8().get_data());
		if (visited.find(cur_key) != visited.end()) {
			// 循環参照を検出した場合は呼び出し元自身へ安全にフォールバック
			return start_data;
		}
		visited.insert(cur_key);
		const godot::String next_id = current->get_shared_target_status_id().strip_edges();
		if (next_id.is_empty() || next_id == cur_id) {
			return current;
		}
		const godot::Ref<StatusEffectData> next_data = get_status_effect_by_id(next_id);
		if (!next_data.is_valid()) {
			// 参照先が存在しない場合は現在の状態異常をそのまま返す
			return current;
		}
		current = next_data;
	}
	return start_data;
}

} // namespace hrpg
