#include "stat_reference_entry.h"

#include <algorithm>

namespace hrpg {

void StatReferenceEntry::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_stat_type", "stat_type"), &StatReferenceEntry::set_stat_type);
	ClassDB::bind_method(D_METHOD("get_stat_type"), &StatReferenceEntry::get_stat_type);
	ADD_PROPERTY(
			PropertyInfo(
					Variant::INT,
					"stat_type",
					PROPERTY_HINT_ENUM,
					"Attack:1,Defense:2,MagicAttack:3,MagicDefense:4,Agility:5,Custom1:6,Custom2:7,Custom3:8,Custom4:9,Custom5:10"),
			"set_stat_type",
			"get_stat_type");

	ClassDB::bind_method(D_METHOD("set_multiplier", "multiplier"), &StatReferenceEntry::set_multiplier);
	ClassDB::bind_method(D_METHOD("get_multiplier"), &StatReferenceEntry::get_multiplier);
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "multiplier", PROPERTY_HINT_RANGE, "-10.0,10.0,0.05"), "set_multiplier", "get_multiplier");
}

void StatReferenceEntry::set_stat_type(int32_t p_type) { stat_type = std::clamp(p_type, static_cast<int32_t>(STAT_TYPE_ATTACK), static_cast<int32_t>(STAT_TYPE_CUSTOM_5)); }
int32_t StatReferenceEntry::get_stat_type() const { return stat_type; }
void StatReferenceEntry::set_multiplier(double p_mult) { multiplier = p_mult; }
double StatReferenceEntry::get_multiplier() const { return multiplier; }

} // namespace hrpg
