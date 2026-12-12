#include "battler_database.h"

namespace hrpg {

void BattlerDatabase::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_battlers", "battlers"), &BattlerDatabase::set_battlers);
	ClassDB::bind_method(D_METHOD("get_battlers"), &BattlerDatabase::get_battlers);
	const String battler_array_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":BattlerData";
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "battlers", PROPERTY_HINT_ARRAY_TYPE, battler_array_hint), "set_battlers", "get_battlers");

	ClassDB::bind_method(D_METHOD("get_battler_by_id", "battler_id"), &BattlerDatabase::get_battler_by_id);
	ClassDB::bind_method(D_METHOD("get_battlers_by_ids", "battler_ids"), &BattlerDatabase::get_battlers_by_ids);
}

void BattlerDatabase::set_battlers(const godot::TypedArray<BattlerData> &p_battlers) {
	battlers = p_battlers;
}

godot::TypedArray<BattlerData> BattlerDatabase::get_battlers() const {
	return battlers;
}

godot::Ref<BattlerData> BattlerDatabase::get_battler_by_id(const godot::String &p_battler_id) const {
	if (p_battler_id.is_empty()) {
		return godot::Ref<BattlerData>();
	}
	for (int64_t i = 0; i < battlers.size(); ++i) {
		const godot::Ref<BattlerData> battler = battlers[i];
		if (battler.is_valid() && battler->get_battler_id() == p_battler_id) {
			return battler;
		}
	}
	return godot::Ref<BattlerData>();
}

godot::TypedArray<BattlerData> BattlerDatabase::get_battlers_by_ids(const godot::PackedStringArray &p_battler_ids) const {
	godot::TypedArray<BattlerData> resolved;
	for (int64_t i = 0; i < p_battler_ids.size(); ++i) {
		const godot::Ref<BattlerData> battler = get_battler_by_id(p_battler_ids[i]);
		if (battler.is_valid()) {
			resolved.push_back(battler);
		}
	}
	return resolved;
}

} // namespace hrpg
