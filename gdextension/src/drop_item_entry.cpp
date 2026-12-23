#include "drop_item_entry.h"

#include <algorithm>

namespace hrpg {

void DropItemEntry::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_reward_kind", "kind"), &DropItemEntry::set_reward_kind);
	ClassDB::bind_method(D_METHOD("get_reward_kind"), &DropItemEntry::get_reward_kind);
	ADD_PROPERTY(
			PropertyInfo(Variant::INT, "reward_kind", PROPERTY_HINT_ENUM, "Item:0,Equipment:1"),
			"set_reward_kind",
			"get_reward_kind");

	ClassDB::bind_method(D_METHOD("set_target_id", "id"), &DropItemEntry::set_target_id);
	ClassDB::bind_method(D_METHOD("get_target_id"), &DropItemEntry::get_target_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "target_id"), "set_target_id", "get_target_id");

	ClassDB::bind_method(D_METHOD("set_chance_numerator", "numerator"), &DropItemEntry::set_chance_numerator);
	ClassDB::bind_method(D_METHOD("get_chance_numerator"), &DropItemEntry::get_chance_numerator);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "chance_numerator", PROPERTY_HINT_RANGE, "0,1000000,1"), "set_chance_numerator", "get_chance_numerator");

	ClassDB::bind_method(D_METHOD("set_chance_denominator", "denominator"), &DropItemEntry::set_chance_denominator);
	ClassDB::bind_method(D_METHOD("get_chance_denominator"), &DropItemEntry::get_chance_denominator);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "chance_denominator", PROPERTY_HINT_RANGE, "1,1000000,1"), "set_chance_denominator", "get_chance_denominator");

	ClassDB::bind_method(D_METHOD("set_disable_steal_bonus_count", "disable"), &DropItemEntry::set_disable_steal_bonus_count);
	ClassDB::bind_method(D_METHOD("get_disable_steal_bonus_count"), &DropItemEntry::get_disable_steal_bonus_count);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "disable_steal_bonus_count"), "set_disable_steal_bonus_count", "get_disable_steal_bonus_count");

	ClassDB::bind_method(D_METHOD("get_probability"), &DropItemEntry::get_probability);

	BIND_CONSTANT(REWARD_KIND_ITEM);
	BIND_CONSTANT(REWARD_KIND_EQUIPMENT);
}

void DropItemEntry::set_reward_kind(int32_t p_kind) {
	reward_kind = (p_kind == REWARD_KIND_EQUIPMENT) ? REWARD_KIND_EQUIPMENT : REWARD_KIND_ITEM;
}

int32_t DropItemEntry::get_reward_kind() const {
	return reward_kind;
}

void DropItemEntry::set_target_id(const godot::String &p_id) {
	target_id = p_id.strip_edges();
}

godot::String DropItemEntry::get_target_id() const {
	return target_id;
}

void DropItemEntry::set_chance_numerator(int32_t p_num) {
	chance_numerator = std::clamp(p_num, 0, 1000000);
}

int32_t DropItemEntry::get_chance_numerator() const {
	return chance_numerator;
}

void DropItemEntry::set_chance_denominator(int32_t p_denom) {
	chance_denominator = std::clamp(p_denom, 1, 1000000);
}

int32_t DropItemEntry::get_chance_denominator() const {
	return chance_denominator;
}

void DropItemEntry::set_disable_steal_bonus_count(bool p_v) {
	disable_steal_bonus_count = p_v;
}

bool DropItemEntry::get_disable_steal_bonus_count() const {
	return disable_steal_bonus_count;
}

double DropItemEntry::get_probability() const {
	if (chance_denominator <= 0 || chance_numerator <= 0) {
		return 0.0;
	}
	return std::clamp(static_cast<double>(chance_numerator) / static_cast<double>(chance_denominator), 0.0, 1.0);
}

} // namespace hrpg
