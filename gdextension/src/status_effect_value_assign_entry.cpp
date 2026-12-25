#include "status_effect_value_assign_entry.h"

#include <algorithm>

namespace hrpg {

void StatusEffectValueAssignEntry::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_source_stat", "stat"), &StatusEffectValueAssignEntry::set_source_stat);
	ClassDB::bind_method(D_METHOD("get_source_stat"), &StatusEffectValueAssignEntry::get_source_stat);
	ADD_PROPERTY(
			PropertyInfo(
					Variant::INT,
					"source_stat",
					PROPERTY_HINT_ENUM,
					"None:0,MaxHP:1,MaxMP:2,Attack:3,Defense:4,MagicAttack:5,MagicDefense:6,Agility:7,Custom1:8,Custom2:9,Custom3:10,Custom4:11,Custom5:12"),
			"set_source_stat",
			"get_source_stat");

	ClassDB::bind_method(D_METHOD("set_source_rate", "rate"), &StatusEffectValueAssignEntry::set_source_rate);
	ClassDB::bind_method(D_METHOD("get_source_rate"), &StatusEffectValueAssignEntry::get_source_rate);
	ADD_PROPERTY(
			PropertyInfo(Variant::FLOAT, "source_rate", PROPERTY_HINT_RANGE, "-100.0,100.0,0.01"),
			"set_source_rate",
			"get_source_rate");

	ClassDB::bind_method(D_METHOD("set_target_stat", "stat"), &StatusEffectValueAssignEntry::set_target_stat);
	ClassDB::bind_method(D_METHOD("get_target_stat"), &StatusEffectValueAssignEntry::get_target_stat);
	ADD_PROPERTY(
			PropertyInfo(
					Variant::INT,
					"target_stat",
					PROPERTY_HINT_ENUM,
					"None:0,MaxHP:1,MaxMP:2,Attack:3,Defense:4,MagicAttack:5,MagicDefense:6,Agility:7,Custom1:8,Custom2:9,Custom3:10,Custom4:11,Custom5:12,HpRegenFlat:13,MpRegenFlat:14"),
			"set_target_stat",
			"get_target_stat");
}

void StatusEffectValueAssignEntry::set_source_stat(int32_t p_stat) {
	source_stat = std::clamp(p_stat, static_cast<int32_t>(DEP_STAT_NONE), static_cast<int32_t>(DEP_STAT_CUSTOM_5));
}

int32_t StatusEffectValueAssignEntry::get_source_stat() const {
	return source_stat;
}

void StatusEffectValueAssignEntry::set_source_rate(double p_rate) {
	source_rate = std::clamp(p_rate, -100.0, 100.0);
}

double StatusEffectValueAssignEntry::get_source_rate() const {
	return source_rate;
}

void StatusEffectValueAssignEntry::set_target_stat(int32_t p_stat) {
	target_stat = std::clamp(p_stat, static_cast<int32_t>(DEP_STAT_NONE), static_cast<int32_t>(DEP_STAT_MP_REGEN_FLAT));
}

int32_t StatusEffectValueAssignEntry::get_target_stat() const {
	return target_stat;
}

} // namespace hrpg
