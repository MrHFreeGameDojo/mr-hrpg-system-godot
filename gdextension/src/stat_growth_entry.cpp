#include "stat_growth_entry.h"

#include <algorithm>

namespace hrpg {

void StatGrowthEntry::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_target_stat", "stat"), &StatGrowthEntry::set_target_stat);
	ClassDB::bind_method(D_METHOD("get_target_stat"), &StatGrowthEntry::get_target_stat);
	ADD_PROPERTY(
			PropertyInfo(
					Variant::INT,
					"target_stat",
					PROPERTY_HINT_ENUM,
					"MaxHP:1,MaxMP:2,Attack:3,Defense:4,MagicAttack:5,MagicDefense:6,Agility:7,Custom1:8,Custom2:9,Custom3:10,Custom4:11,Custom5:12"),
			"set_target_stat",
			"get_target_stat");

	ClassDB::bind_method(D_METHOD("set_min_amount", "amount"), &StatGrowthEntry::set_min_amount);
	ClassDB::bind_method(D_METHOD("get_min_amount"), &StatGrowthEntry::get_min_amount);
	ADD_PROPERTY(
			PropertyInfo(Variant::INT, "min_amount", PROPERTY_HINT_RANGE, "-999999,999999,1"),
			"set_min_amount",
			"get_min_amount");

	ClassDB::bind_method(D_METHOD("set_max_amount", "amount"), &StatGrowthEntry::set_max_amount);
	ClassDB::bind_method(D_METHOD("get_max_amount"), &StatGrowthEntry::get_max_amount);
	ADD_PROPERTY(
			PropertyInfo(Variant::INT, "max_amount", PROPERTY_HINT_RANGE, "-999999,999999,1"),
			"set_max_amount",
			"get_max_amount");
}

void StatGrowthEntry::set_target_stat(int32_t p_stat) {
	target_stat = std::clamp(p_stat, static_cast<int32_t>(DEP_STAT_MAX_HP), static_cast<int32_t>(DEP_STAT_CUSTOM_5));
}

int32_t StatGrowthEntry::get_target_stat() const {
	return target_stat;
}

void StatGrowthEntry::set_min_amount(int32_t p_amount) {
	min_amount = std::clamp(p_amount, -999999, 999999);
}

int32_t StatGrowthEntry::get_min_amount() const {
	return min_amount;
}

void StatGrowthEntry::set_max_amount(int32_t p_amount) {
	max_amount = std::clamp(p_amount, -999999, 999999);
}

int32_t StatGrowthEntry::get_max_amount() const {
	return max_amount;
}

} // namespace hrpg
