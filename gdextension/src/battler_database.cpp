#include "battler_database.h"

#include <string>
#include <unordered_set>

namespace hrpg {

void BattlerDatabase::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_battlers", "battlers"), &BattlerDatabase::set_battlers);
	ClassDB::bind_method(D_METHOD("get_battlers"), &BattlerDatabase::get_battlers);
	const String battler_array_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":BattlerData";
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "battlers", PROPERTY_HINT_ARRAY_TYPE, battler_array_hint), "set_battlers", "get_battlers");

	ClassDB::bind_method(D_METHOD("get_battler_by_id", "battler_id"), &BattlerDatabase::get_battler_by_id);
	ClassDB::bind_method(D_METHOD("get_battlers_by_ids", "battler_ids"), &BattlerDatabase::get_battlers_by_ids);
	ClassDB::bind_method(D_METHOD("resolve_level_reference_id", "battler_id"), &BattlerDatabase::resolve_level_reference_id);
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

godot::String BattlerDatabase::resolve_level_reference_id(const godot::String &p_battler_id) const {
	const godot::String start_id = p_battler_id.strip_edges();
	if (start_id.is_empty()) {
		return godot::String();
	}
	std::unordered_set<std::string> visited;
	godot::String current_id = start_id;
	while (true) {
		const std::string cur_key(current_id.utf8().get_data());
		if (visited.find(cur_key) != visited.end()) {
			// 循環参照または自己参照を検出したため開始IDに安全にフォールバック
			return start_id;
		}
		visited.insert(cur_key);
		const godot::Ref<BattlerData> cur = get_battler_by_id(current_id);
		if (!cur.is_valid() || !cur->get_is_ally()) {
			return start_id;
		}
		const godot::String next_id = cur->get_level_reference_battler_id().strip_edges();
		if (next_id.is_empty() || next_id == current_id) {
			return current_id;
		}
		const godot::Ref<BattlerData> next = get_battler_by_id(next_id);
		if (!next.is_valid() || !next->get_is_ally()) {
			// 参照先が未存在または敵バトラーの場合は現在のIDを採用
			return current_id;
		}
		current_id = next_id;
	}
}

} // namespace hrpg
