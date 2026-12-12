#include "enemy_troop_database.h"

#include <algorithm>

namespace hrpg {

// ============================================================================
// EnemyTroopData
// ============================================================================

void EnemyTroopData::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_troop_id", "id"), &EnemyTroopData::set_troop_id);
	ClassDB::bind_method(D_METHOD("get_troop_id"), &EnemyTroopData::get_troop_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "troop_id"), "set_troop_id", "get_troop_id");

	ClassDB::bind_method(D_METHOD("set_display_name", "name"), &EnemyTroopData::set_display_name);
	ClassDB::bind_method(D_METHOD("get_display_name"), &EnemyTroopData::get_display_name);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "display_name"), "set_display_name", "get_display_name");

	ClassDB::bind_method(D_METHOD("set_enemy_ids", "enemy_ids"), &EnemyTroopData::set_enemy_ids);
	ClassDB::bind_method(D_METHOD("get_enemy_ids"), &EnemyTroopData::get_enemy_ids);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "enemy_ids"), "set_enemy_ids", "get_enemy_ids");

	ClassDB::bind_method(D_METHOD("set_max_enemy_count", "count"), &EnemyTroopData::set_max_enemy_count);
	ClassDB::bind_method(D_METHOD("get_max_enemy_count"), &EnemyTroopData::get_max_enemy_count);
	ADD_PROPERTY(
			PropertyInfo(Variant::INT, "max_enemy_count", PROPERTY_HINT_RANGE, "1,10,1"),
			"set_max_enemy_count",
			"get_max_enemy_count");

	ClassDB::bind_method(D_METHOD("get_initial_spawn_enemy_ids"), &EnemyTroopData::get_initial_spawn_enemy_ids);

	BIND_CONSTANT(MAX_TROOP_ENEMIES);
}

void EnemyTroopData::set_troop_id(const godot::String &p_id) { troop_id = p_id; }
godot::String EnemyTroopData::get_troop_id() const { return troop_id; }

void EnemyTroopData::set_display_name(const godot::String &p_name) { display_name = p_name; }
godot::String EnemyTroopData::get_display_name() const { return display_name; }

void EnemyTroopData::set_enemy_ids(const godot::PackedStringArray &p_ids) {
	godot::PackedStringArray clamped;
	const int64_t limit = std::min<int64_t>(p_ids.size(), MAX_TROOP_ENEMIES);
	for (int64_t i = 0; i < limit; ++i) {
		clamped.push_back(p_ids[i]);
	}
	enemy_ids = clamped;
}

godot::PackedStringArray EnemyTroopData::get_enemy_ids() const { return enemy_ids; }

void EnemyTroopData::set_max_enemy_count(int32_t p_count) {
	max_enemy_count = std::clamp(p_count, 1, MAX_TROOP_ENEMIES);
}

int32_t EnemyTroopData::get_max_enemy_count() const { return max_enemy_count; }

godot::PackedStringArray EnemyTroopData::get_initial_spawn_enemy_ids() const {
	godot::PackedStringArray out;
	const int64_t cap = std::min<int64_t>(std::clamp(max_enemy_count, 1, MAX_TROOP_ENEMIES), MAX_TROOP_ENEMIES);
	for (int64_t i = 0; i < enemy_ids.size() && out.size() < cap; ++i) {
		const godot::String eid = enemy_ids[i].strip_edges();
		if (!eid.is_empty()) {
			out.push_back(eid);
		}
	}
	return out;
}

// ============================================================================
// EnemyTroopDatabase
// ============================================================================

void EnemyTroopDatabase::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_troops", "troops"), &EnemyTroopDatabase::set_troops);
	ClassDB::bind_method(D_METHOD("get_troops"), &EnemyTroopDatabase::get_troops);
	ADD_PROPERTY(
			PropertyInfo(Variant::ARRAY, "troops", PROPERTY_HINT_ARRAY_TYPE, "EnemyTroopData"),
			"set_troops",
			"get_troops");

	ClassDB::bind_method(D_METHOD("get_troop_by_id", "troop_id"), &EnemyTroopDatabase::get_troop_by_id);
	ClassDB::bind_method(D_METHOD("get_troop_display_name", "troop_id"), &EnemyTroopDatabase::get_troop_display_name);
}

void EnemyTroopDatabase::set_troops(const godot::TypedArray<EnemyTroopData> &p_troops) { troops = p_troops; }
godot::TypedArray<EnemyTroopData> EnemyTroopDatabase::get_troops() const { return troops; }

godot::Ref<EnemyTroopData> EnemyTroopDatabase::get_troop_by_id(const godot::String &p_troop_id) const {
	for (int64_t i = 0; i < troops.size(); ++i) {
		const godot::Ref<EnemyTroopData> troop = troops[i];
		if (troop.is_valid() && troop->get_troop_id() == p_troop_id) {
			return troop;
		}
	}
	return godot::Ref<EnemyTroopData>();
}

godot::String EnemyTroopDatabase::get_troop_display_name(const godot::String &p_troop_id) const {
	const godot::Ref<EnemyTroopData> troop = get_troop_by_id(p_troop_id);
	if (troop.is_valid() && !troop->get_display_name().is_empty()) {
		return troop->get_display_name();
	}
	return p_troop_id;
}

} // namespace hrpg
