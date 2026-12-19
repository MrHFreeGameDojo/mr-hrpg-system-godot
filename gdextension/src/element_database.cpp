#include "element_database.h"

#include <algorithm>

namespace hrpg {

void ElementData::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_element_id", "id"), &ElementData::set_element_id);
	ClassDB::bind_method(D_METHOD("get_element_id"), &ElementData::get_element_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "element_id"), "set_element_id", "get_element_id");

	ClassDB::bind_method(D_METHOD("set_display_name", "name"), &ElementData::set_display_name);
	ClassDB::bind_method(D_METHOD("get_display_name"), &ElementData::get_display_name);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "display_name"), "set_display_name", "get_display_name");

	ClassDB::bind_method(D_METHOD("set_is_hidden", "hidden"), &ElementData::set_is_hidden);
	ClassDB::bind_method(D_METHOD("get_is_hidden"), &ElementData::get_is_hidden);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "is_hidden"), "set_is_hidden", "get_is_hidden");

	ClassDB::bind_method(D_METHOD("set_element_type", "type"), &ElementData::set_element_type);
	ClassDB::bind_method(D_METHOD("get_element_type"), &ElementData::get_element_type);
	ADD_PROPERTY(
			PropertyInfo(Variant::INT, "element_type", PROPERTY_HINT_ENUM, "PhysicalMax:0,MagicMax:1,OtherMax:2,OtherMultiply:3"),
			"set_element_type",
			"get_element_type");

	ClassDB::bind_method(D_METHOD("set_icon_set_id", "id"), &ElementData::set_icon_set_id);
	ClassDB::bind_method(D_METHOD("get_icon_set_id"), &ElementData::get_icon_set_id);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "icon_set_id", PROPERTY_HINT_RANGE, "-1,999999,1"), "set_icon_set_id", "get_icon_set_id");

	ClassDB::bind_method(D_METHOD("set_icon_pattern_index", "index"), &ElementData::set_icon_pattern_index);
	ClassDB::bind_method(D_METHOD("get_icon_pattern_index"), &ElementData::get_icon_pattern_index);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "icon_pattern_index", PROPERTY_HINT_RANGE, "0,999999,1"), "set_icon_pattern_index", "get_icon_pattern_index");

	BIND_CONSTANT(ELEMENT_TYPE_PHYSICAL_MAX);
	BIND_CONSTANT(ELEMENT_TYPE_MAGIC_MAX);
	BIND_CONSTANT(ELEMENT_TYPE_OTHER_MAX);
	BIND_CONSTANT(ELEMENT_TYPE_OTHER_MULTIPLY);
}

void ElementData::set_element_id(const godot::String &p_id) {
	element_id = p_id;
}

godot::String ElementData::get_element_id() const {
	return element_id;
}

void ElementData::set_display_name(const godot::String &p_name) {
	display_name = p_name;
}

godot::String ElementData::get_display_name() const {
	return display_name;
}

void ElementData::set_is_hidden(bool p_hidden) {
	is_hidden = p_hidden;
}

bool ElementData::get_is_hidden() const {
	return is_hidden;
}

void ElementData::set_element_type(int32_t p_type) {
	element_type = std::clamp(p_type, static_cast<int32_t>(ELEMENT_TYPE_PHYSICAL_MAX), static_cast<int32_t>(ELEMENT_TYPE_OTHER_MULTIPLY));
}

int32_t ElementData::get_element_type() const {
	return element_type;
}

void ElementData::set_icon_set_id(int32_t p_id) {
	icon_set_id = (p_id < 0) ? -1 : p_id;
}

int32_t ElementData::get_icon_set_id() const {
	return icon_set_id;
}

void ElementData::set_icon_pattern_index(int32_t p_index) {
	icon_pattern_index = std::max<int32_t>(0, p_index);
}

int32_t ElementData::get_icon_pattern_index() const {
	return icon_pattern_index;
}

void ElementDatabase::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_elements", "elements"), &ElementDatabase::set_elements);
	ClassDB::bind_method(D_METHOD("get_elements"), &ElementDatabase::get_elements);
	const String elem_array_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":ElementData";
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "elements", PROPERTY_HINT_ARRAY_TYPE, elem_array_hint), "set_elements", "get_elements");

#define BIND_RESIST_LIMIT(name)                                                                                \
	ClassDB::bind_method(D_METHOD("set_" #name, "value"), &ElementDatabase::set_##name);                       \
	ClassDB::bind_method(D_METHOD("get_" #name), &ElementDatabase::get_##name);                                \
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, #name, PROPERTY_HINT_RANGE, "-10.0,10.0,0.01"), "set_" #name, "get_" #name)

	ADD_GROUP("Resistance Clamp Limits", "");
	BIND_RESIST_LIMIT(ally_equip_passive_max_resistance);
	BIND_RESIST_LIMIT(ally_equip_passive_min_resistance);
	BIND_RESIST_LIMIT(enemy_equip_passive_max_resistance);
	BIND_RESIST_LIMIT(enemy_equip_passive_min_resistance);
	BIND_RESIST_LIMIT(ally_final_max_resistance);
	BIND_RESIST_LIMIT(ally_final_min_resistance);
	BIND_RESIST_LIMIT(enemy_final_max_resistance);
	BIND_RESIST_LIMIT(enemy_final_min_resistance);

#undef BIND_RESIST_LIMIT

	ClassDB::bind_method(D_METHOD("set_absorb_priority", "priority"), &ElementDatabase::set_absorb_priority);
	ClassDB::bind_method(D_METHOD("get_absorb_priority"), &ElementDatabase::get_absorb_priority);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "absorb_priority"), "set_absorb_priority", "get_absorb_priority");

	ClassDB::bind_method(D_METHOD("clamp_equip_passive_resistance", "resist", "is_ally"), &ElementDatabase::clamp_equip_passive_resistance);
	ClassDB::bind_method(D_METHOD("clamp_final_resistance", "resist", "is_ally"), &ElementDatabase::clamp_final_resistance);
	ClassDB::bind_method(D_METHOD("get_element_type_by_id", "element_id"), &ElementDatabase::get_element_type_by_id);
	ClassDB::bind_method(D_METHOD("get_element_by_id", "element_id"), &ElementDatabase::get_element_by_id);
	ClassDB::bind_method(D_METHOD("get_element_display_name", "element_id"), &ElementDatabase::get_element_display_name);
}

void ElementDatabase::set_elements(const godot::TypedArray<ElementData> &p_elements) {
	elements = p_elements;
}

godot::TypedArray<ElementData> ElementDatabase::get_elements() const {
	return elements;
}

void ElementDatabase::set_ally_equip_passive_max_resistance(double p_v) { ally_equip_passive_max_resistance = p_v; }
double ElementDatabase::get_ally_equip_passive_max_resistance() const { return ally_equip_passive_max_resistance; }
void ElementDatabase::set_ally_equip_passive_min_resistance(double p_v) { ally_equip_passive_min_resistance = p_v; }
double ElementDatabase::get_ally_equip_passive_min_resistance() const { return ally_equip_passive_min_resistance; }
void ElementDatabase::set_enemy_equip_passive_max_resistance(double p_v) { enemy_equip_passive_max_resistance = p_v; }
double ElementDatabase::get_enemy_equip_passive_max_resistance() const { return enemy_equip_passive_max_resistance; }
void ElementDatabase::set_enemy_equip_passive_min_resistance(double p_v) { enemy_equip_passive_min_resistance = p_v; }
double ElementDatabase::get_enemy_equip_passive_min_resistance() const { return enemy_equip_passive_min_resistance; }
void ElementDatabase::set_ally_final_max_resistance(double p_v) { ally_final_max_resistance = p_v; }
double ElementDatabase::get_ally_final_max_resistance() const { return ally_final_max_resistance; }
void ElementDatabase::set_ally_final_min_resistance(double p_v) { ally_final_min_resistance = p_v; }
double ElementDatabase::get_ally_final_min_resistance() const { return ally_final_min_resistance; }
void ElementDatabase::set_enemy_final_max_resistance(double p_v) { enemy_final_max_resistance = p_v; }
double ElementDatabase::get_enemy_final_max_resistance() const { return enemy_final_max_resistance; }
void ElementDatabase::set_enemy_final_min_resistance(double p_v) { enemy_final_min_resistance = p_v; }
double ElementDatabase::get_enemy_final_min_resistance() const { return enemy_final_min_resistance; }
void ElementDatabase::set_absorb_priority(bool p_priority) { absorb_priority = p_priority; }
bool ElementDatabase::get_absorb_priority() const { return absorb_priority; }

double ElementDatabase::clamp_equip_passive_resistance(double p_resist, bool p_is_ally) const {
	const double lo = p_is_ally ? ally_equip_passive_min_resistance : enemy_equip_passive_min_resistance;
	const double hi = p_is_ally ? ally_equip_passive_max_resistance : enemy_equip_passive_max_resistance;
	return std::clamp(p_resist, std::min(lo, hi), std::max(lo, hi));
}

double ElementDatabase::clamp_final_resistance(double p_resist, bool p_is_ally) const {
	const double lo = p_is_ally ? ally_final_min_resistance : enemy_final_min_resistance;
	const double hi = p_is_ally ? ally_final_max_resistance : enemy_final_max_resistance;
	return std::clamp(p_resist, std::min(lo, hi), std::max(lo, hi));
}

int32_t ElementDatabase::get_element_type_by_id(const godot::String &p_element_id) const {
	const godot::Ref<ElementData> elem = get_element_by_id(p_element_id);
	if (elem.is_valid()) {
		return elem->get_element_type();
	}
	return ELEMENT_TYPE_OTHER_MAX;
}

godot::Ref<ElementData> ElementDatabase::get_element_by_id(const godot::String &p_element_id) const {
	if (p_element_id.is_empty()) {
		return godot::Ref<ElementData>();
	}
	for (int64_t i = 0; i < elements.size(); ++i) {
		const godot::Ref<ElementData> elem = elements[i];
		if (elem.is_valid() && elem->get_element_id() == p_element_id) {
			return elem;
		}
	}
	return godot::Ref<ElementData>();
}

godot::String ElementDatabase::get_element_display_name(const godot::String &p_element_id) const {
	const godot::Ref<ElementData> elem = get_element_by_id(p_element_id);
	if (elem.is_valid()) {
		return elem->get_display_name();
	}
	return p_element_id;
}

} // namespace hrpg
