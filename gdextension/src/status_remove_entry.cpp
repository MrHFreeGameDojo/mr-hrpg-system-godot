#include "status_remove_entry.h"

#include <algorithm>

namespace hrpg {

void StatusRemoveEntry::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_status_id", "id"), &StatusRemoveEntry::set_status_id);
	ClassDB::bind_method(D_METHOD("get_status_id"), &StatusRemoveEntry::get_status_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "status_id"), "set_status_id", "get_status_id");

	ClassDB::bind_method(D_METHOD("set_chance", "chance"), &StatusRemoveEntry::set_chance);
	ClassDB::bind_method(D_METHOD("get_chance"), &StatusRemoveEntry::get_chance);
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "chance", PROPERTY_HINT_RANGE, "0.0,1.0,0.01"), "set_chance", "get_chance");
}

void StatusRemoveEntry::set_status_id(const godot::String &p_id) { status_id = p_id; }
godot::String StatusRemoveEntry::get_status_id() const { return status_id; }
void StatusRemoveEntry::set_chance(double p_chance) { chance = std::clamp(p_chance, 0.0, 1.0); }
double StatusRemoveEntry::get_chance() const { return chance; }

} // namespace hrpg
