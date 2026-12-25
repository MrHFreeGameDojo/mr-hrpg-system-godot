#include "equipment_database.h"

#include <algorithm>

namespace hrpg {

// ============================================================================
// EquipmentSlotData / EquipmentSlotDatabase
// ============================================================================

void EquipmentSlotData::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_slot_id", "id"), &EquipmentSlotData::set_slot_id);
	ClassDB::bind_method(D_METHOD("get_slot_id"), &EquipmentSlotData::get_slot_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "slot_id"), "set_slot_id", "get_slot_id");

	ClassDB::bind_method(D_METHOD("set_display_name", "name"), &EquipmentSlotData::set_display_name);
	ClassDB::bind_method(D_METHOD("get_display_name"), &EquipmentSlotData::get_display_name);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "display_name"), "set_display_name", "get_display_name");

	ClassDB::bind_method(D_METHOD("set_description", "desc"), &EquipmentSlotData::set_description);
	ClassDB::bind_method(D_METHOD("get_description"), &EquipmentSlotData::get_description);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "description", PROPERTY_HINT_MULTILINE_TEXT), "set_description", "get_description");
}

void EquipmentSlotData::set_slot_id(const godot::String &p_id) { slot_id = p_id; }
godot::String EquipmentSlotData::get_slot_id() const { return slot_id; }
void EquipmentSlotData::set_display_name(const godot::String &p_name) { display_name = p_name; }
godot::String EquipmentSlotData::get_display_name() const { return display_name; }
void EquipmentSlotData::set_description(const godot::String &p_desc) { description = p_desc; }
godot::String EquipmentSlotData::get_description() const { return description; }

void EquipmentSlotDatabase::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_slots", "slots"), &EquipmentSlotDatabase::set_slots);
	ClassDB::bind_method(D_METHOD("get_slots"), &EquipmentSlotDatabase::get_slots);
	const String arr_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":EquipmentSlotData";
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "slots", PROPERTY_HINT_ARRAY_TYPE, arr_hint), "set_slots", "get_slots");

	ClassDB::bind_method(D_METHOD("get_slot_by_id", "slot_id"), &EquipmentSlotDatabase::get_slot_by_id);
}

void EquipmentSlotDatabase::set_slots(const godot::TypedArray<EquipmentSlotData> &p_slots) { slots = p_slots; }
godot::TypedArray<EquipmentSlotData> EquipmentSlotDatabase::get_slots() const { return slots; }

godot::Ref<EquipmentSlotData> EquipmentSlotDatabase::get_slot_by_id(const godot::String &p_slot_id) const {
	if (p_slot_id.is_empty()) {
		return godot::Ref<EquipmentSlotData>();
	}
	for (int64_t i = 0; i < slots.size(); ++i) {
		const godot::Ref<EquipmentSlotData> s = slots[i];
		if (s.is_valid() && s->get_slot_id() == p_slot_id) {
			return s;
		}
	}
	return godot::Ref<EquipmentSlotData>();
}

// ============================================================================
// EquipmentData / EquipmentDatabase
// ============================================================================

void EquipmentData::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_equipment_id", "id"), &EquipmentData::set_equipment_id);
	ClassDB::bind_method(D_METHOD("get_equipment_id"), &EquipmentData::get_equipment_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "equipment_id"), "set_equipment_id", "get_equipment_id");

	ClassDB::bind_method(D_METHOD("set_display_name", "name"), &EquipmentData::set_display_name);
	ClassDB::bind_method(D_METHOD("get_display_name"), &EquipmentData::get_display_name);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "display_name"), "set_display_name", "get_display_name");

	ClassDB::bind_method(D_METHOD("set_description", "desc"), &EquipmentData::set_description);
	ClassDB::bind_method(D_METHOD("get_description"), &EquipmentData::get_description);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "description", PROPERTY_HINT_MULTILINE_TEXT), "set_description", "get_description");

	ClassDB::bind_method(D_METHOD("set_equipment_category", "category"), &EquipmentData::set_equipment_category);
	ClassDB::bind_method(D_METHOD("get_equipment_category"), &EquipmentData::get_equipment_category);
	ADD_PROPERTY(
			PropertyInfo(Variant::INT, "equipment_category", PROPERTY_HINT_ENUM, "Weapon:0,Armor:1"),
			"set_equipment_category",
			"get_equipment_category");

	ClassDB::bind_method(D_METHOD("set_required_ep", "ep"), &EquipmentData::set_required_ep);
	ClassDB::bind_method(D_METHOD("get_required_ep"), &EquipmentData::get_required_ep);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "required_ep", PROPERTY_HINT_RANGE, "0,9999,1"), "set_required_ep", "get_required_ep");

	ClassDB::bind_method(D_METHOD("set_price", "price"), &EquipmentData::set_price);
	ClassDB::bind_method(D_METHOD("get_price"), &EquipmentData::get_price);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "price", PROPERTY_HINT_RANGE, "0,999999999,1"), "set_price", "get_price");

	ClassDB::bind_method(D_METHOD("set_sell_price", "sell_price"), &EquipmentData::set_sell_price);
	ClassDB::bind_method(D_METHOD("get_sell_price"), &EquipmentData::get_sell_price);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "sell_price", PROPERTY_HINT_RANGE, "-1,999999999,1"), "set_sell_price", "get_sell_price");

	ClassDB::bind_method(D_METHOD("set_use_item_skill_id", "skill_id"), &EquipmentData::set_use_item_skill_id);
	ClassDB::bind_method(D_METHOD("get_use_item_skill_id"), &EquipmentData::get_use_item_skill_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "use_item_skill_id"), "set_use_item_skill_id", "get_use_item_skill_id");

	ClassDB::bind_method(D_METHOD("set_transform_after_use_mode", "mode"), &EquipmentData::set_transform_after_use_mode);
	ClassDB::bind_method(D_METHOD("get_transform_after_use_mode"), &EquipmentData::get_transform_after_use_mode);
	ADD_PROPERTY(
			PropertyInfo(Variant::INT, "transform_after_use_mode", PROPERTY_HINT_ENUM, "None:0,ItemSkill:1,Equipment:2,Disappear:3"),
			"set_transform_after_use_mode",
			"get_transform_after_use_mode");

	ClassDB::bind_method(D_METHOD("set_transform_after_use_id", "id"), &EquipmentData::set_transform_after_use_id);
	ClassDB::bind_method(D_METHOD("get_transform_after_use_id"), &EquipmentData::get_transform_after_use_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "transform_after_use_id"), "set_transform_after_use_id", "get_transform_after_use_id");

	ClassDB::bind_method(D_METHOD("set_max_possession_count", "count"), &EquipmentData::set_max_possession_count);
	ClassDB::bind_method(D_METHOD("get_max_possession_count"), &EquipmentData::get_max_possession_count);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "max_possession_count", PROPERTY_HINT_RANGE, "0,999999,1"), "set_max_possession_count", "get_max_possession_count");

	ClassDB::bind_method(D_METHOD("set_icon_set_id", "id"), &EquipmentData::set_icon_set_id);
	ClassDB::bind_method(D_METHOD("get_icon_set_id"), &EquipmentData::get_icon_set_id);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "icon_set_id", PROPERTY_HINT_RANGE, "-1,999999,1"), "set_icon_set_id", "get_icon_set_id");

	ClassDB::bind_method(D_METHOD("set_icon_pattern_index", "index"), &EquipmentData::set_icon_pattern_index);
	ClassDB::bind_method(D_METHOD("get_icon_pattern_index"), &EquipmentData::get_icon_pattern_index);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "icon_pattern_index", PROPERTY_HINT_RANGE, "0,999999,1"), "set_icon_pattern_index", "get_icon_pattern_index");

	ClassDB::bind_method(D_METHOD("set_equip_condition_id", "id"), &EquipmentData::set_equip_condition_id);
	ClassDB::bind_method(D_METHOD("get_equip_condition_id"), &EquipmentData::get_equip_condition_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "equip_condition_id"), "set_equip_condition_id", "get_equip_condition_id");

	ClassDB::bind_method(D_METHOD("set_attack_animation_set_id", "set_id"), &EquipmentData::set_attack_animation_set_id);
	ClassDB::bind_method(D_METHOD("get_attack_animation_set_id"), &EquipmentData::get_attack_animation_set_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "attack_animation_set_id"), "set_attack_animation_set_id", "get_attack_animation_set_id");

	ClassDB::bind_method(D_METHOD("set_equipable_slot_ids", "ids"), &EquipmentData::set_equipable_slot_ids);
	ClassDB::bind_method(D_METHOD("get_equipable_slot_ids"), &EquipmentData::get_equipable_slot_ids);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "equipable_slot_ids"), "set_equipable_slot_ids", "get_equipable_slot_ids");

	ClassDB::bind_method(D_METHOD("set_blocked_slot_ids", "ids"), &EquipmentData::set_blocked_slot_ids);
	ClassDB::bind_method(D_METHOD("get_blocked_slot_ids"), &EquipmentData::get_blocked_slot_ids);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "blocked_slot_ids"), "set_blocked_slot_ids", "get_blocked_slot_ids");

	ClassDB::bind_method(D_METHOD("set_granted_skill_ids", "ids"), &EquipmentData::set_granted_skill_ids);
	ClassDB::bind_method(D_METHOD("get_granted_skill_ids"), &EquipmentData::get_granted_skill_ids);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "granted_skill_ids"), "set_granted_skill_ids", "get_granted_skill_ids");

	ClassDB::bind_method(D_METHOD("set_stat_changes", "profile"), &EquipmentData::set_stat_changes);
	ClassDB::bind_method(D_METHOD("get_stat_changes"), &EquipmentData::get_stat_changes);
	ADD_PROPERTY(
			PropertyInfo(Variant::OBJECT, "stat_changes", PROPERTY_HINT_RESOURCE_TYPE, "StatModifierProfile"),
			"set_stat_changes",
			"get_stat_changes");

	BIND_CONSTANT(EQUIPMENT_CATEGORY_WEAPON);
	BIND_CONSTANT(EQUIPMENT_CATEGORY_ARMOR);
	BIND_CONSTANT(ITEM_TRANSFORM_NONE);
	BIND_CONSTANT(ITEM_TRANSFORM_SKILL);
	BIND_CONSTANT(ITEM_TRANSFORM_EQUIPMENT);
	BIND_CONSTANT(ITEM_TRANSFORM_DISAPPEAR);
}

void EquipmentData::set_equipment_id(const godot::String &p_id) { equipment_id = p_id; }
godot::String EquipmentData::get_equipment_id() const { return equipment_id; }
void EquipmentData::set_display_name(const godot::String &p_name) { display_name = p_name; }
godot::String EquipmentData::get_display_name() const { return display_name; }
void EquipmentData::set_description(const godot::String &p_desc) { description = p_desc; }
godot::String EquipmentData::get_description() const { return description; }
void EquipmentData::set_equipment_category(int32_t p_category) { equipment_category = std::clamp(p_category, 0, 1); }
int32_t EquipmentData::get_equipment_category() const { return equipment_category; }
void EquipmentData::set_required_ep(int32_t p_ep) { required_ep = std::max(0, p_ep); }
int32_t EquipmentData::get_required_ep() const { return required_ep; }
void EquipmentData::set_price(int32_t p_price) { price = std::max(0, p_price); }
int32_t EquipmentData::get_price() const { return price; }
void EquipmentData::set_sell_price(int32_t p_sell_price) { sell_price = std::max(-1, p_sell_price); }
int32_t EquipmentData::get_sell_price() const { return sell_price; }
void EquipmentData::set_use_item_skill_id(const godot::String &p_id) { use_item_skill_id = p_id.strip_edges(); }
godot::String EquipmentData::get_use_item_skill_id() const { return use_item_skill_id; }
void EquipmentData::set_transform_after_use_mode(int32_t p_mode) {
	transform_after_use_mode = std::clamp(p_mode, static_cast<int32_t>(ITEM_TRANSFORM_NONE), static_cast<int32_t>(ITEM_TRANSFORM_DISAPPEAR));
}
int32_t EquipmentData::get_transform_after_use_mode() const { return transform_after_use_mode; }
void EquipmentData::set_transform_after_use_id(const godot::String &p_id) { transform_after_use_id = p_id.strip_edges(); }
godot::String EquipmentData::get_transform_after_use_id() const { return transform_after_use_id; }
void EquipmentData::set_max_possession_count(int32_t p_count) { max_possession_count = std::min(999999, p_count); }
int32_t EquipmentData::get_max_possession_count() const { return max_possession_count; }
void EquipmentData::set_icon_set_id(int32_t p_id) { icon_set_id = (p_id < 0) ? -1 : p_id; }
int32_t EquipmentData::get_icon_set_id() const { return icon_set_id; }
void EquipmentData::set_icon_pattern_index(int32_t p_index) { icon_pattern_index = std::max<int32_t>(0, p_index); }
int32_t EquipmentData::get_icon_pattern_index() const { return icon_pattern_index; }
void EquipmentData::set_equip_condition_id(const godot::String &p_id) { equip_condition_id = p_id; }
godot::String EquipmentData::get_equip_condition_id() const { return equip_condition_id; }
void EquipmentData::set_attack_animation_set_id(const godot::String &p_id) { attack_animation_set_id = p_id.strip_edges(); }
godot::String EquipmentData::get_attack_animation_set_id() const { return attack_animation_set_id; }
void EquipmentData::set_equipable_slot_ids(const godot::PackedStringArray &p_ids) { equipable_slot_ids = p_ids; }
godot::PackedStringArray EquipmentData::get_equipable_slot_ids() const { return equipable_slot_ids; }
void EquipmentData::set_blocked_slot_ids(const godot::PackedStringArray &p_ids) { blocked_slot_ids = p_ids; }
godot::PackedStringArray EquipmentData::get_blocked_slot_ids() const { return blocked_slot_ids; }
void EquipmentData::set_granted_skill_ids(const godot::PackedStringArray &p_ids) { granted_skill_ids = p_ids; }
godot::PackedStringArray EquipmentData::get_granted_skill_ids() const { return granted_skill_ids; }
void EquipmentData::set_stat_changes(const godot::Ref<StatModifierProfile> &p_profile) { stat_changes = p_profile; }
godot::Ref<StatModifierProfile> EquipmentData::get_stat_changes() const { return stat_changes; }

void EquipmentDatabase::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_equipments", "equipments"), &EquipmentDatabase::set_equipments);
	ClassDB::bind_method(D_METHOD("get_equipments"), &EquipmentDatabase::get_equipments);
	const String arr_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":EquipmentData";
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "equipments", PROPERTY_HINT_ARRAY_TYPE, arr_hint), "set_equipments", "get_equipments");

	ClassDB::bind_method(D_METHOD("get_equipment_by_id", "equipment_id"), &EquipmentDatabase::get_equipment_by_id);
}

void EquipmentDatabase::set_equipments(const godot::TypedArray<EquipmentData> &p_equipments) { equipments = p_equipments; }
godot::TypedArray<EquipmentData> EquipmentDatabase::get_equipments() const { return equipments; }

godot::Ref<EquipmentData> EquipmentDatabase::get_equipment_by_id(const godot::String &p_equipment_id) const {
	if (p_equipment_id.is_empty()) {
		return godot::Ref<EquipmentData>();
	}
	for (int64_t i = 0; i < equipments.size(); ++i) {
		const godot::Ref<EquipmentData> e = equipments[i];
		if (e.is_valid() && e->get_equipment_id() == p_equipment_id) {
			return e;
		}
	}
	return godot::Ref<EquipmentData>();
}

} // namespace hrpg
