#include "item_cost_entry.h"

#include <algorithm>

namespace hrpg {

void ItemCostEntry::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_item_id", "id"), &ItemCostEntry::set_item_id);
	ClassDB::bind_method(D_METHOD("get_item_id"), &ItemCostEntry::get_item_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "item_id"), "set_item_id", "get_item_id");

	ClassDB::bind_method(D_METHOD("set_count", "count"), &ItemCostEntry::set_count);
	ClassDB::bind_method(D_METHOD("get_count"), &ItemCostEntry::get_count);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "count", PROPERTY_HINT_RANGE, "1,999,1"), "set_count", "get_count");
}

void ItemCostEntry::set_item_id(const godot::String &p_id) { item_id = p_id; }
godot::String ItemCostEntry::get_item_id() const { return item_id; }
void ItemCostEntry::set_count(int32_t p_count) { count = std::max(1, p_count); }
int32_t ItemCostEntry::get_count() const { return count; }

} // namespace hrpg
