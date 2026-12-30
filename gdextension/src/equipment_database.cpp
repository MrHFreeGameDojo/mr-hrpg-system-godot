#include "equipment_database.h"

#include <algorithm>
#include <cmath>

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

void EquipmentMasteryBonusEntry::_bind_methods() {
	using namespace godot;
	ClassDB::bind_method(D_METHOD("set_mastery_id", "id"), &EquipmentMasteryBonusEntry::set_mastery_id);
	ClassDB::bind_method(D_METHOD("get_mastery_id"), &EquipmentMasteryBonusEntry::get_mastery_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "mastery_id"), "set_mastery_id", "get_mastery_id");

	ClassDB::bind_method(D_METHOD("set_bonus_value", "value"), &EquipmentMasteryBonusEntry::set_bonus_value);
	ClassDB::bind_method(D_METHOD("get_bonus_value"), &EquipmentMasteryBonusEntry::get_bonus_value);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "bonus_value", PROPERTY_HINT_RANGE, "-999,999,1"), "set_bonus_value", "get_bonus_value");
}

void EquipmentMasteryBonusEntry::set_mastery_id(const godot::String &p_id) { mastery_id = p_id.strip_edges(); }
godot::String EquipmentMasteryBonusEntry::get_mastery_id() const { return mastery_id; }
void EquipmentMasteryBonusEntry::set_bonus_value(int32_t p_value) { bonus_value = p_value; }
int32_t EquipmentMasteryBonusEntry::get_bonus_value() const { return bonus_value; }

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

	ClassDB::bind_method(D_METHOD("set_mastery_cp_bonus", "bonus"), &EquipmentData::set_mastery_cp_bonus);
	ClassDB::bind_method(D_METHOD("get_mastery_cp_bonus"), &EquipmentData::get_mastery_cp_bonus);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "mastery_cp_bonus", PROPERTY_HINT_RANGE, "-99999,99999,1"), "set_mastery_cp_bonus", "get_mastery_cp_bonus");

	ClassDB::bind_method(D_METHOD("set_mastery_bonuses", "entries"), &EquipmentData::set_mastery_bonuses);
	ClassDB::bind_method(D_METHOD("get_mastery_bonuses"), &EquipmentData::get_mastery_bonuses);
	const String mb_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":EquipmentMasteryBonusEntry";
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "mastery_bonuses", PROPERTY_HINT_ARRAY_TYPE, mb_hint), "set_mastery_bonuses", "get_mastery_bonuses");

	ClassDB::bind_method(D_METHOD("set_price", "price"), &EquipmentData::set_price);
	ClassDB::bind_method(D_METHOD("get_price"), &EquipmentData::get_price);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "price", PROPERTY_HINT_RANGE, "0,999999999,1"), "set_price", "get_price");

	ClassDB::bind_method(D_METHOD("set_sell_price", "sell_price"), &EquipmentData::set_sell_price);
	ClassDB::bind_method(D_METHOD("get_sell_price"), &EquipmentData::get_sell_price);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "sell_price", PROPERTY_HINT_RANGE, "-1,999999999,1"), "set_sell_price", "get_sell_price");

#define BIND_EQ_INT_RANGE(name, range_hint)                                                 \
	ClassDB::bind_method(D_METHOD("set_" #name, "value"), &EquipmentData::set_##name);      \
	ClassDB::bind_method(D_METHOD("get_" #name), &EquipmentData::get_##name);               \
	ADD_PROPERTY(PropertyInfo(Variant::INT, #name, PROPERTY_HINT_RANGE, range_hint), "set_" #name, "get_" #name)

	BIND_EQ_INT_RANGE(price_var_1, "0,999999999,1");
	BIND_EQ_INT_RANGE(price_var_2, "0,999999999,1");
	BIND_EQ_INT_RANGE(price_var_3, "0,999999999,1");
	BIND_EQ_INT_RANGE(price_item_1, "0,999999999,1");
	BIND_EQ_INT_RANGE(price_item_2, "0,999999999,1");
	BIND_EQ_INT_RANGE(price_item_3, "0,999999999,1");
	BIND_EQ_INT_RANGE(sell_price_var_1, "-1,999999999,1");
	BIND_EQ_INT_RANGE(sell_price_var_2, "-1,999999999,1");
	BIND_EQ_INT_RANGE(sell_price_var_3, "-1,999999999,1");
	BIND_EQ_INT_RANGE(sell_price_item_1, "-1,999999999,1");
	BIND_EQ_INT_RANGE(sell_price_item_2, "-1,999999999,1");
	BIND_EQ_INT_RANGE(sell_price_item_3, "-1,999999999,1");
#undef BIND_EQ_INT_RANGE
	ClassDB::bind_method(D_METHOD("get_price_for_currency", "currency_type"), &EquipmentData::get_price_for_currency);
	ClassDB::bind_method(D_METHOD("get_sell_price_for_currency", "currency_type"), &EquipmentData::get_sell_price_for_currency);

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

	ClassDB::bind_method(D_METHOD("set_map_common_event_id", "id"), &EquipmentData::set_map_common_event_id);
	ClassDB::bind_method(D_METHOD("get_map_common_event_id"), &EquipmentData::get_map_common_event_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "map_common_event_id"), "set_map_common_event_id", "get_map_common_event_id");

	ClassDB::bind_method(D_METHOD("set_battle_pre_common_event_id", "id"), &EquipmentData::set_battle_pre_common_event_id);
	ClassDB::bind_method(D_METHOD("get_battle_pre_common_event_id"), &EquipmentData::get_battle_pre_common_event_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "battle_pre_common_event_id"), "set_battle_pre_common_event_id", "get_battle_pre_common_event_id");

	ClassDB::bind_method(D_METHOD("set_battle_post_common_event_id", "id"), &EquipmentData::set_battle_post_common_event_id);
	ClassDB::bind_method(D_METHOD("get_battle_post_common_event_id"), &EquipmentData::get_battle_post_common_event_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "battle_post_common_event_id"), "set_battle_post_common_event_id", "get_battle_post_common_event_id");

	ClassDB::bind_method(D_METHOD("set_max_possession_count", "count"), &EquipmentData::set_max_possession_count);
	ClassDB::bind_method(D_METHOD("get_max_possession_count"), &EquipmentData::get_max_possession_count);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "max_possession_count", PROPERTY_HINT_RANGE, "0,999999,1"), "set_max_possession_count", "get_max_possession_count");

	ClassDB::bind_method(D_METHOD("set_max_possession_tag", "tag"), &EquipmentData::set_max_possession_tag);
	ClassDB::bind_method(D_METHOD("get_max_possession_tag"), &EquipmentData::get_max_possession_tag);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "max_possession_tag"), "set_max_possession_tag", "get_max_possession_tag");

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

	ClassDB::bind_method(D_METHOD("set_granted_mastery_ids", "ids"), &EquipmentData::set_granted_mastery_ids);
	ClassDB::bind_method(D_METHOD("get_granted_mastery_ids"), &EquipmentData::get_granted_mastery_ids);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "granted_mastery_ids"), "set_granted_mastery_ids", "get_granted_mastery_ids");

	ClassDB::bind_method(D_METHOD("set_stat_changes", "profile"), &EquipmentData::set_stat_changes);
	ClassDB::bind_method(D_METHOD("get_stat_changes"), &EquipmentData::get_stat_changes);
	ADD_PROPERTY(
			PropertyInfo(Variant::OBJECT, "stat_changes", PROPERTY_HINT_RESOURCE_TYPE, "StatModifierProfile"),
			"set_stat_changes",
			"get_stat_changes");

	// --- 錬成装備プロパティ ---
	ClassDB::bind_method(D_METHOD("set_is_forged_equipment", "enabled"), &EquipmentData::set_is_forged_equipment);
	ClassDB::bind_method(D_METHOD("get_is_forged_equipment"), &EquipmentData::get_is_forged_equipment);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "is_forged_equipment"), "set_is_forged_equipment", "get_is_forged_equipment");

	ClassDB::bind_method(D_METHOD("set_reset_on_new_game_plus", "reset"), &EquipmentData::set_reset_on_new_game_plus);
	ClassDB::bind_method(D_METHOD("get_reset_on_new_game_plus"), &EquipmentData::get_reset_on_new_game_plus);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "reset_on_new_game_plus"), "set_reset_on_new_game_plus", "get_reset_on_new_game_plus");

#define BIND_EQ_DOUBLE(name) \
	ClassDB::bind_method(D_METHOD("set_" #name, "value"), &EquipmentData::set_##name); \
	ClassDB::bind_method(D_METHOD("get_" #name), &EquipmentData::get_##name); \
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, #name), "set_" #name, "get_" #name);

	BIND_EQ_DOUBLE(forged_level_max_hp)
	BIND_EQ_DOUBLE(forged_level_max_mp)
	BIND_EQ_DOUBLE(forged_level_attack)
	BIND_EQ_DOUBLE(forged_level_defense)
	BIND_EQ_DOUBLE(forged_level_magic_attack)
	BIND_EQ_DOUBLE(forged_level_magic_defense)
	BIND_EQ_DOUBLE(forged_level_agility)
	BIND_EQ_DOUBLE(forged_level_custom_stat_1)
	BIND_EQ_DOUBLE(forged_level_custom_stat_2)
	BIND_EQ_DOUBLE(forged_level_custom_stat_3)
	BIND_EQ_DOUBLE(forged_level_custom_stat_4)
	BIND_EQ_DOUBLE(forged_level_custom_stat_5)
	BIND_EQ_DOUBLE(forged_price_level_growth)
	BIND_EQ_DOUBLE(forged_sell_price_level_growth)
	BIND_EQ_DOUBLE(forged_ep_level_growth)
#undef BIND_EQ_DOUBLE

	ClassDB::bind_method(D_METHOD("set_forged_affix_slots", "slots"), &EquipmentData::set_forged_affix_slots);
	ClassDB::bind_method(D_METHOD("get_forged_affix_slots"), &EquipmentData::get_forged_affix_slots);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "forged_affix_slots", PROPERTY_HINT_TYPE_STRING,
		String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":ForgedEquipmentAffixSlot"),
		"set_forged_affix_slots", "get_forged_affix_slots");

	ClassDB::bind_method(D_METHOD("set_reforge_item_id", "id"), &EquipmentData::set_reforge_item_id);
	ClassDB::bind_method(D_METHOD("get_reforge_item_id"), &EquipmentData::get_reforge_item_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "reforge_item_id"), "set_reforge_item_id", "get_reforge_item_id");

	ClassDB::bind_method(D_METHOD("set_reforge_item_base_count", "count"), &EquipmentData::set_reforge_item_base_count);
	ClassDB::bind_method(D_METHOD("get_reforge_item_base_count"), &EquipmentData::get_reforge_item_base_count);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "reforge_item_base_count"), "set_reforge_item_base_count", "get_reforge_item_base_count");

	ClassDB::bind_method(D_METHOD("set_reforge_item_level_multiplier", "mult"), &EquipmentData::set_reforge_item_level_multiplier);
	ClassDB::bind_method(D_METHOD("get_reforge_item_level_multiplier"), &EquipmentData::get_reforge_item_level_multiplier);
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "reforge_item_level_multiplier"), "set_reforge_item_level_multiplier", "get_reforge_item_level_multiplier");

	ClassDB::bind_method(D_METHOD("set_salvage_item_id", "id"), &EquipmentData::set_salvage_item_id);
	ClassDB::bind_method(D_METHOD("get_salvage_item_id"), &EquipmentData::get_salvage_item_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "salvage_item_id"), "set_salvage_item_id", "get_salvage_item_id");

	ClassDB::bind_method(D_METHOD("set_salvage_item_base_count", "count"), &EquipmentData::set_salvage_item_base_count);
	ClassDB::bind_method(D_METHOD("get_salvage_item_base_count"), &EquipmentData::get_salvage_item_base_count);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "salvage_item_base_count"), "set_salvage_item_base_count", "get_salvage_item_base_count");

	ClassDB::bind_method(D_METHOD("set_salvage_item_level_multiplier", "mult"), &EquipmentData::set_salvage_item_level_multiplier);
	ClassDB::bind_method(D_METHOD("get_salvage_item_level_multiplier"), &EquipmentData::get_salvage_item_level_multiplier);
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "salvage_item_level_multiplier"), "set_salvage_item_level_multiplier", "get_salvage_item_level_multiplier");

	ClassDB::bind_method(D_METHOD("set_forged_instance_id", "id"), &EquipmentData::set_forged_instance_id);
	ClassDB::bind_method(D_METHOD("get_forged_instance_id"), &EquipmentData::get_forged_instance_id);
	ClassDB::bind_method(D_METHOD("set_forged_level", "level"), &EquipmentData::set_forged_level);
	ClassDB::bind_method(D_METHOD("get_forged_level"), &EquipmentData::get_forged_level);
	ClassDB::bind_method(D_METHOD("set_extra_stat_profiles", "profiles"), &EquipmentData::set_extra_stat_profiles);
	ClassDB::bind_method(D_METHOD("get_extra_stat_profiles"), &EquipmentData::get_extra_stat_profiles);

	ClassDB::bind_method(D_METHOD("calculate_forged_price", "level"), &EquipmentData::calculate_forged_price);
	ClassDB::bind_method(D_METHOD("calculate_forged_sell_price", "level"), &EquipmentData::calculate_forged_sell_price);
	ClassDB::bind_method(D_METHOD("calculate_forged_ep", "level"), &EquipmentData::calculate_forged_ep);
	ClassDB::bind_method(D_METHOD("calculate_reforge_item_count", "level"), &EquipmentData::calculate_reforge_item_count);
	ClassDB::bind_method(D_METHOD("calculate_salvage_item_count", "level"), &EquipmentData::calculate_salvage_item_count);
	ClassDB::bind_method(D_METHOD("build_forged_level_stat_profile", "level"), &EquipmentData::build_forged_level_stat_profile);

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

void EquipmentData::set_mastery_cp_bonus(int32_t p_bonus) { mastery_cp_bonus = p_bonus; }
int32_t EquipmentData::get_mastery_cp_bonus() const { return mastery_cp_bonus; }
void EquipmentData::set_mastery_bonuses(const godot::TypedArray<EquipmentMasteryBonusEntry> &p_entries) { mastery_bonuses = p_entries; }
godot::TypedArray<EquipmentMasteryBonusEntry> EquipmentData::get_mastery_bonuses() const { return mastery_bonuses; }
void EquipmentData::set_price(int32_t p_price) { price = std::max(0, p_price); }
int32_t EquipmentData::get_price() const { return price; }
void EquipmentData::set_sell_price(int32_t p_sell_price) { sell_price = std::max(-1, p_sell_price); }
int32_t EquipmentData::get_sell_price() const { return sell_price; }
void EquipmentData::set_price_var_1(int32_t p_price) { price_var_1 = std::max(0, p_price); }
int32_t EquipmentData::get_price_var_1() const { return price_var_1; }
void EquipmentData::set_price_var_2(int32_t p_price) { price_var_2 = std::max(0, p_price); }
int32_t EquipmentData::get_price_var_2() const { return price_var_2; }
void EquipmentData::set_price_var_3(int32_t p_price) { price_var_3 = std::max(0, p_price); }
int32_t EquipmentData::get_price_var_3() const { return price_var_3; }
void EquipmentData::set_price_item_1(int32_t p_price) { price_item_1 = std::max(0, p_price); }
int32_t EquipmentData::get_price_item_1() const { return price_item_1; }
void EquipmentData::set_price_item_2(int32_t p_price) { price_item_2 = std::max(0, p_price); }
int32_t EquipmentData::get_price_item_2() const { return price_item_2; }
void EquipmentData::set_price_item_3(int32_t p_price) { price_item_3 = std::max(0, p_price); }
int32_t EquipmentData::get_price_item_3() const { return price_item_3; }
void EquipmentData::set_sell_price_var_1(int32_t p_price) { sell_price_var_1 = std::max(-1, p_price); }
int32_t EquipmentData::get_sell_price_var_1() const { return sell_price_var_1; }
void EquipmentData::set_sell_price_var_2(int32_t p_price) { sell_price_var_2 = std::max(-1, p_price); }
int32_t EquipmentData::get_sell_price_var_2() const { return sell_price_var_2; }
void EquipmentData::set_sell_price_var_3(int32_t p_price) { sell_price_var_3 = std::max(-1, p_price); }
int32_t EquipmentData::get_sell_price_var_3() const { return sell_price_var_3; }
void EquipmentData::set_sell_price_item_1(int32_t p_price) { sell_price_item_1 = std::max(-1, p_price); }
int32_t EquipmentData::get_sell_price_item_1() const { return sell_price_item_1; }
void EquipmentData::set_sell_price_item_2(int32_t p_price) { sell_price_item_2 = std::max(-1, p_price); }
int32_t EquipmentData::get_sell_price_item_2() const { return sell_price_item_2; }
void EquipmentData::set_sell_price_item_3(int32_t p_price) { sell_price_item_3 = std::max(-1, p_price); }
int32_t EquipmentData::get_sell_price_item_3() const { return sell_price_item_3; }

int32_t EquipmentData::get_price_for_currency(const godot::String &p_currency_type) const {
	const godot::String c = p_currency_type.strip_edges().to_lower();
	if (c == "var_1") {
		return price_var_1;
	}
	if (c == "var_2") {
		return price_var_2;
	}
	if (c == "var_3") {
		return price_var_3;
	}
	if (c == "item_1") {
		return price_item_1;
	}
	if (c == "item_2") {
		return price_item_2;
	}
	if (c == "item_3") {
		return price_item_3;
	}
	return price;
}

int32_t EquipmentData::get_sell_price_for_currency(const godot::String &p_currency_type) const {
	const godot::String c = p_currency_type.strip_edges().to_lower();
	if (c == "var_1") {
		return sell_price_var_1;
	}
	if (c == "var_2") {
		return sell_price_var_2;
	}
	if (c == "var_3") {
		return sell_price_var_3;
	}
	if (c == "item_1") {
		return sell_price_item_1;
	}
	if (c == "item_2") {
		return sell_price_item_2;
	}
	if (c == "item_3") {
		return sell_price_item_3;
	}
	return sell_price;
}
void EquipmentData::set_use_item_skill_id(const godot::String &p_id) { use_item_skill_id = p_id.strip_edges(); }
godot::String EquipmentData::get_use_item_skill_id() const { return use_item_skill_id; }
void EquipmentData::set_transform_after_use_mode(int32_t p_mode) {
	transform_after_use_mode = std::clamp(p_mode, static_cast<int32_t>(ITEM_TRANSFORM_NONE), static_cast<int32_t>(ITEM_TRANSFORM_DISAPPEAR));
}
int32_t EquipmentData::get_transform_after_use_mode() const { return transform_after_use_mode; }
void EquipmentData::set_transform_after_use_id(const godot::String &p_id) { transform_after_use_id = p_id.strip_edges(); }
godot::String EquipmentData::get_transform_after_use_id() const { return transform_after_use_id; }
void EquipmentData::set_map_common_event_id(const godot::String &p_id) { map_common_event_id = p_id.strip_edges(); }
godot::String EquipmentData::get_map_common_event_id() const { return map_common_event_id; }
void EquipmentData::set_battle_pre_common_event_id(const godot::String &p_id) { battle_pre_common_event_id = p_id.strip_edges(); }
godot::String EquipmentData::get_battle_pre_common_event_id() const { return battle_pre_common_event_id; }
void EquipmentData::set_battle_post_common_event_id(const godot::String &p_id) { battle_post_common_event_id = p_id.strip_edges(); }
godot::String EquipmentData::get_battle_post_common_event_id() const { return battle_post_common_event_id; }
void EquipmentData::set_max_possession_count(int32_t p_count) { max_possession_count = std::min(999999, p_count); }
int32_t EquipmentData::get_max_possession_count() const { return max_possession_count; }
void EquipmentData::set_max_possession_tag(const godot::String &p_tag) { max_possession_tag = p_tag.strip_edges(); }
godot::String EquipmentData::get_max_possession_tag() const { return max_possession_tag; }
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
void EquipmentData::set_granted_mastery_ids(const godot::PackedStringArray &p_ids) { granted_mastery_ids = p_ids; }
godot::PackedStringArray EquipmentData::get_granted_mastery_ids() const { return granted_mastery_ids; }
void EquipmentData::set_stat_changes(const godot::Ref<StatModifierProfile> &p_profile) { stat_changes = p_profile; }
godot::Ref<StatModifierProfile> EquipmentData::get_stat_changes() const { return stat_changes; }

static inline double eq_round_2dec(double p_v) { return std::round(p_v * 100.0) / 100.0; }
static inline int32_t eq_floor_i32(double p_v) { return static_cast<int32_t>(std::floor(p_v + 1e-9)); }

void EquipmentData::set_is_forged_equipment(bool p_v) { is_forged_equipment = p_v; }
bool EquipmentData::get_is_forged_equipment() const { return is_forged_equipment; }
void EquipmentData::set_reset_on_new_game_plus(bool p_v) { reset_on_new_game_plus = p_v; }
bool EquipmentData::get_reset_on_new_game_plus() const { return reset_on_new_game_plus; }

void EquipmentData::set_forged_level_max_hp(double p_v) { forged_level_max_hp = eq_round_2dec(p_v); }
double EquipmentData::get_forged_level_max_hp() const { return forged_level_max_hp; }
void EquipmentData::set_forged_level_max_mp(double p_v) { forged_level_max_mp = eq_round_2dec(p_v); }
double EquipmentData::get_forged_level_max_mp() const { return forged_level_max_mp; }
void EquipmentData::set_forged_level_attack(double p_v) { forged_level_attack = eq_round_2dec(p_v); }
double EquipmentData::get_forged_level_attack() const { return forged_level_attack; }
void EquipmentData::set_forged_level_defense(double p_v) { forged_level_defense = eq_round_2dec(p_v); }
double EquipmentData::get_forged_level_defense() const { return forged_level_defense; }
void EquipmentData::set_forged_level_magic_attack(double p_v) { forged_level_magic_attack = eq_round_2dec(p_v); }
double EquipmentData::get_forged_level_magic_attack() const { return forged_level_magic_attack; }
void EquipmentData::set_forged_level_magic_defense(double p_v) { forged_level_magic_defense = eq_round_2dec(p_v); }
double EquipmentData::get_forged_level_magic_defense() const { return forged_level_magic_defense; }
void EquipmentData::set_forged_level_agility(double p_v) { forged_level_agility = eq_round_2dec(p_v); }
double EquipmentData::get_forged_level_agility() const { return forged_level_agility; }
void EquipmentData::set_forged_level_custom_stat_1(double p_v) { forged_level_custom_stat_1 = eq_round_2dec(p_v); }
double EquipmentData::get_forged_level_custom_stat_1() const { return forged_level_custom_stat_1; }
void EquipmentData::set_forged_level_custom_stat_2(double p_v) { forged_level_custom_stat_2 = eq_round_2dec(p_v); }
double EquipmentData::get_forged_level_custom_stat_2() const { return forged_level_custom_stat_2; }
void EquipmentData::set_forged_level_custom_stat_3(double p_v) { forged_level_custom_stat_3 = eq_round_2dec(p_v); }
double EquipmentData::get_forged_level_custom_stat_3() const { return forged_level_custom_stat_3; }
void EquipmentData::set_forged_level_custom_stat_4(double p_v) { forged_level_custom_stat_4 = eq_round_2dec(p_v); }
double EquipmentData::get_forged_level_custom_stat_4() const { return forged_level_custom_stat_4; }
void EquipmentData::set_forged_level_custom_stat_5(double p_v) { forged_level_custom_stat_5 = eq_round_2dec(p_v); }
double EquipmentData::get_forged_level_custom_stat_5() const { return forged_level_custom_stat_5; }
void EquipmentData::set_forged_price_level_growth(double p_v) { forged_price_level_growth = eq_round_2dec(p_v); }
double EquipmentData::get_forged_price_level_growth() const { return forged_price_level_growth; }
void EquipmentData::set_forged_sell_price_level_growth(double p_v) { forged_sell_price_level_growth = eq_round_2dec(p_v); }
double EquipmentData::get_forged_sell_price_level_growth() const { return forged_sell_price_level_growth; }
void EquipmentData::set_forged_ep_level_growth(double p_v) { forged_ep_level_growth = eq_round_2dec(p_v); }
double EquipmentData::get_forged_ep_level_growth() const { return forged_ep_level_growth; }

void EquipmentData::set_forged_affix_slots(const godot::TypedArray<ForgedEquipmentAffixSlot> &p_slots) {
	godot::TypedArray<ForgedEquipmentAffixSlot> clamped;
	const int64_t lim = std::min<int64_t>(p_slots.size(), ForgedEquipmentInstance::MAX_AFFIX_SLOTS);
	for (int64_t i = 0; i < lim; ++i) {
		clamped.push_back(p_slots[i]);
	}
	forged_affix_slots = clamped;
}
godot::TypedArray<ForgedEquipmentAffixSlot> EquipmentData::get_forged_affix_slots() const { return forged_affix_slots; }

void EquipmentData::set_reforge_item_id(const godot::String &p_id) { reforge_item_id = p_id; }
godot::String EquipmentData::get_reforge_item_id() const { return reforge_item_id; }
void EquipmentData::set_reforge_item_base_count(int32_t p_v) { reforge_item_base_count = std::max<int32_t>(0, p_v); }
int32_t EquipmentData::get_reforge_item_base_count() const { return reforge_item_base_count; }
void EquipmentData::set_reforge_item_level_multiplier(double p_v) { reforge_item_level_multiplier = std::max<double>(0.0, eq_round_2dec(p_v)); }
double EquipmentData::get_reforge_item_level_multiplier() const { return reforge_item_level_multiplier; }

void EquipmentData::set_salvage_item_id(const godot::String &p_id) { salvage_item_id = p_id; }
godot::String EquipmentData::get_salvage_item_id() const { return salvage_item_id; }
void EquipmentData::set_salvage_item_base_count(int32_t p_v) { salvage_item_base_count = std::max<int32_t>(0, p_v); }
int32_t EquipmentData::get_salvage_item_base_count() const { return salvage_item_base_count; }
void EquipmentData::set_salvage_item_level_multiplier(double p_v) { salvage_item_level_multiplier = std::max<double>(0.0, eq_round_2dec(p_v)); }
double EquipmentData::get_salvage_item_level_multiplier() const { return salvage_item_level_multiplier; }

void EquipmentData::set_forged_instance_id(const godot::String &p_id) { forged_instance_id = p_id; }
godot::String EquipmentData::get_forged_instance_id() const { return forged_instance_id; }
void EquipmentData::set_forged_level(int32_t p_lv) { forged_level = std::clamp<int32_t>(p_lv, 0, 999); }
int32_t EquipmentData::get_forged_level() const { return forged_level; }
void EquipmentData::set_extra_stat_profiles(const godot::TypedArray<StatModifierProfile> &p_profiles) { extra_stat_profiles = p_profiles; }
godot::TypedArray<StatModifierProfile> EquipmentData::get_extra_stat_profiles() const { return extra_stat_profiles; }

int32_t EquipmentData::calculate_forged_price(int32_t p_level) const {
	const double lv = static_cast<double>(std::clamp<int32_t>(p_level, 0, 999));
	return std::max<int32_t>(0, eq_floor_i32(static_cast<double>(std::max<int32_t>(0, price)) + lv * forged_price_level_growth));
}

int32_t EquipmentData::calculate_forged_sell_price(int32_t p_level) const {
	const double lv = static_cast<double>(std::clamp<int32_t>(p_level, 0, 999));
	const int32_t base_sell = (sell_price >= 0) ? sell_price : ((price > 0) ? std::max<int32_t>(1, price / 2) : 0);
	// 錬成装備の売却価格は必ず最低1以上にクランプする
	return std::max<int32_t>(1, eq_floor_i32(static_cast<double>(base_sell) + lv * forged_sell_price_level_growth));
}

int32_t EquipmentData::calculate_forged_ep(int32_t p_level) const {
	const double lv = static_cast<double>(std::clamp<int32_t>(p_level, 0, 999));
	return std::max<int32_t>(0, eq_floor_i32(static_cast<double>(std::max<int32_t>(0, required_ep)) + lv * forged_ep_level_growth));
}

static inline int32_t calc_level_mult_item_count(int32_t p_base, double p_mult, int32_t p_level) {
	const double lv = static_cast<double>(std::clamp<int32_t>(p_level, 0, 999));
	const double base = static_cast<double>(std::max<int32_t>(0, p_base));
	const double mult = std::max<double>(0.0, p_mult);
	return std::max<int32_t>(0, eq_floor_i32(base + (mult * lv)));
}

int32_t EquipmentData::calculate_reforge_item_count(int32_t p_level) const {
	return calc_level_mult_item_count(reforge_item_base_count, reforge_item_level_multiplier, p_level);
}

int32_t EquipmentData::calculate_salvage_item_count(int32_t p_level) const {
	return calc_level_mult_item_count(salvage_item_base_count, salvage_item_level_multiplier, p_level);
}

godot::Ref<StatModifierProfile> EquipmentData::build_forged_level_stat_profile(int32_t p_level) const {
	godot::Ref<StatModifierProfile> p;
	const double lv = static_cast<double>(std::clamp<int32_t>(p_level, 0, 999));
	if (lv <= 0.0) {
		return p;
	}
	p.instantiate();
	p->set_max_hp_flat(eq_floor_i32(forged_level_max_hp * lv));
	p->set_max_mp_flat(eq_floor_i32(forged_level_max_mp * lv));
	p->set_attack_flat(eq_floor_i32(forged_level_attack * lv));
	p->set_defense_flat(eq_floor_i32(forged_level_defense * lv));
	p->set_magic_attack_flat(eq_floor_i32(forged_level_magic_attack * lv));
	p->set_magic_defense_flat(eq_floor_i32(forged_level_magic_defense * lv));
	p->set_agility_flat(eq_floor_i32(forged_level_agility * lv));
	p->set_custom_stat_1_flat(eq_floor_i32(forged_level_custom_stat_1 * lv));
	p->set_custom_stat_2_flat(eq_floor_i32(forged_level_custom_stat_2 * lv));
	p->set_custom_stat_3_flat(eq_floor_i32(forged_level_custom_stat_3 * lv));
	p->set_custom_stat_4_flat(eq_floor_i32(forged_level_custom_stat_4 * lv));
	p->set_custom_stat_5_flat(eq_floor_i32(forged_level_custom_stat_5 * lv));
	return p;
}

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
