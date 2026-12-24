#include "stat_dependent_modifier_entry.h"

#include <algorithm>

namespace hrpg {

void StatDependentModifierEntry::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_source_stat", "stat"), &StatDependentModifierEntry::set_source_stat);
	ClassDB::bind_method(D_METHOD("get_source_stat"), &StatDependentModifierEntry::get_source_stat);
	ADD_PROPERTY(
			PropertyInfo(
					Variant::INT,
					"source_stat",
					PROPERTY_HINT_ENUM,
					"None:0,MaxHP:1,MaxMP:2,Attack:3,Defense:4,MagicAttack:5,MagicDefense:6,Agility:7,Custom1:8,Custom2:9,Custom3:10,Custom4:11,Custom5:12"),
			"set_source_stat",
			"get_source_stat");

	ClassDB::bind_method(D_METHOD("set_target_stat", "stat"), &StatDependentModifierEntry::set_target_stat);
	ClassDB::bind_method(D_METHOD("get_target_stat"), &StatDependentModifierEntry::get_target_stat);
	ADD_PROPERTY(
			PropertyInfo(
					Variant::INT,
					"target_stat",
					PROPERTY_HINT_ENUM,
					"None:0,MaxHP:1,MaxMP:2,Attack:3,Defense:4,MagicAttack:5,MagicDefense:6,Agility:7,Custom1:8,Custom2:9,Custom3:10,Custom4:11,Custom5:12,HpRegenFlat:13,MpRegenFlat:14"),
			"set_target_stat",
			"get_target_stat");

	ClassDB::bind_method(D_METHOD("set_rate", "rate"), &StatDependentModifierEntry::set_rate);
	ClassDB::bind_method(D_METHOD("get_rate"), &StatDependentModifierEntry::get_rate);
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "rate", PROPERTY_HINT_RANGE, "-100.0,100.0,0.01"), "set_rate", "get_rate");

	BIND_CONSTANT(DEP_STAT_NONE);
	BIND_CONSTANT(DEP_STAT_MAX_HP);
	BIND_CONSTANT(DEP_STAT_MAX_MP);
	BIND_CONSTANT(DEP_STAT_ATTACK);
	BIND_CONSTANT(DEP_STAT_DEFENSE);
	BIND_CONSTANT(DEP_STAT_MAGIC_ATTACK);
	BIND_CONSTANT(DEP_STAT_MAGIC_DEFENSE);
	BIND_CONSTANT(DEP_STAT_AGILITY);
	BIND_CONSTANT(DEP_STAT_CUSTOM_1);
	BIND_CONSTANT(DEP_STAT_CUSTOM_2);
	BIND_CONSTANT(DEP_STAT_CUSTOM_3);
	BIND_CONSTANT(DEP_STAT_CUSTOM_4);
	BIND_CONSTANT(DEP_STAT_CUSTOM_5);
	BIND_CONSTANT(DEP_STAT_HP_REGEN_FLAT);
	BIND_CONSTANT(DEP_STAT_MP_REGEN_FLAT);
}

void StatDependentModifierEntry::set_source_stat(int32_t p_stat) {
	source_stat = std::clamp(p_stat, static_cast<int32_t>(DEP_STAT_NONE), static_cast<int32_t>(DEP_STAT_CUSTOM_5));
}

int32_t StatDependentModifierEntry::get_source_stat() const {
	return source_stat;
}

void StatDependentModifierEntry::set_target_stat(int32_t p_stat) {
	target_stat = std::clamp(p_stat, static_cast<int32_t>(DEP_STAT_NONE), static_cast<int32_t>(DEP_STAT_MP_REGEN_FLAT));
}

int32_t StatDependentModifierEntry::get_target_stat() const {
	return target_stat;
}

void StatDependentModifierEntry::set_rate(double p_rate) {
	rate = std::clamp(p_rate, -100.0, 100.0);
}

double StatDependentModifierEntry::get_rate() const {
	return rate;
}

} // namespace hrpg
