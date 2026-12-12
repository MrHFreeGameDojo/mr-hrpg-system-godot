#include "status_inflict_entry.h"

#include <algorithm>

namespace hrpg {

void StatusInflictEntry::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_status_id", "id"), &StatusInflictEntry::set_status_id);
	ClassDB::bind_method(D_METHOD("get_status_id"), &StatusInflictEntry::get_status_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "status_id"), "set_status_id", "get_status_id");

	ClassDB::bind_method(D_METHOD("set_chance", "chance"), &StatusInflictEntry::set_chance);
	ClassDB::bind_method(D_METHOD("get_chance"), &StatusInflictEntry::get_chance);
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "chance", PROPERTY_HINT_RANGE, "0.0,1.0,0.01"), "set_chance", "get_chance");

	ClassDB::bind_method(D_METHOD("set_duration_override", "turns"), &StatusInflictEntry::set_duration_override);
	ClassDB::bind_method(D_METHOD("get_duration_override"), &StatusInflictEntry::get_duration_override);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "duration_override", PROPERTY_HINT_RANGE, "0,99,1"), "set_duration_override", "get_duration_override");
}

void StatusInflictEntry::set_status_id(const godot::String &p_id) { status_id = p_id; }
godot::String StatusInflictEntry::get_status_id() const { return status_id; }
void StatusInflictEntry::set_chance(double p_chance) { chance = std::clamp(p_chance, 0.0, 1.0); }
double StatusInflictEntry::get_chance() const { return chance; }
void StatusInflictEntry::set_duration_override(int32_t p_turns) { duration_override = std::max(0, p_turns); }
int32_t StatusInflictEntry::get_duration_override() const { return duration_override; }

} // namespace hrpg
