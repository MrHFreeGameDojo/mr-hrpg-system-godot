#include "mastery_database.h"

#include <algorithm>

namespace hrpg {

// ============================================================================
// MasterySkillLearnEntry
// ============================================================================

void MasterySkillLearnEntry::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_required_points", "points"), &MasterySkillLearnEntry::set_required_points);
	ClassDB::bind_method(D_METHOD("get_required_points"), &MasterySkillLearnEntry::get_required_points);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "required_points", PROPERTY_HINT_RANGE, "0,99999,1"), "set_required_points", "get_required_points");

	ClassDB::bind_method(D_METHOD("set_skill_id", "id"), &MasterySkillLearnEntry::set_skill_id);
	ClassDB::bind_method(D_METHOD("get_skill_id"), &MasterySkillLearnEntry::get_skill_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "skill_id"), "set_skill_id", "get_skill_id");
}

void MasterySkillLearnEntry::set_required_points(int32_t p_points) {
	required_points = std::max(0, p_points);
}

int32_t MasterySkillLearnEntry::get_required_points() const {
	return required_points;
}

void MasterySkillLearnEntry::set_skill_id(const godot::String &p_id) {
	skill_id = p_id.strip_edges();
}

godot::String MasterySkillLearnEntry::get_skill_id() const {
	return skill_id;
}

// ============================================================================
// MasteryRequirementEntry
// ============================================================================

void MasteryRequirementEntry::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_mastery_id", "id"), &MasteryRequirementEntry::set_mastery_id);
	ClassDB::bind_method(D_METHOD("get_mastery_id"), &MasteryRequirementEntry::get_mastery_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "mastery_id"), "set_mastery_id", "get_mastery_id");

	ClassDB::bind_method(D_METHOD("set_required_level", "level"), &MasteryRequirementEntry::set_required_level);
	ClassDB::bind_method(D_METHOD("get_required_level"), &MasteryRequirementEntry::get_required_level);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "required_level", PROPERTY_HINT_RANGE, "1,999,1"), "set_required_level", "get_required_level");
}

void MasteryRequirementEntry::set_mastery_id(const godot::String &p_id) {
	mastery_id = p_id.strip_edges();
}

godot::String MasteryRequirementEntry::get_mastery_id() const {
	return mastery_id;
}

void MasteryRequirementEntry::set_required_level(int32_t p_level) {
	required_level = std::clamp(p_level, 1, 999);
}

int32_t MasteryRequirementEntry::get_required_level() const {
	return required_level;
}

// ============================================================================
// MasteryUnlockEntry
// ============================================================================

void MasteryUnlockEntry::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_mastery_id", "id"), &MasteryUnlockEntry::set_mastery_id);
	ClassDB::bind_method(D_METHOD("get_mastery_id"), &MasteryUnlockEntry::get_mastery_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "mastery_id"), "set_mastery_id", "get_mastery_id");

	ClassDB::bind_method(D_METHOD("set_unlock_level", "level"), &MasteryUnlockEntry::set_unlock_level);
	ClassDB::bind_method(D_METHOD("get_unlock_level"), &MasteryUnlockEntry::get_unlock_level);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "unlock_level", PROPERTY_HINT_RANGE, "1,999,1"), "set_unlock_level", "get_unlock_level");
}

void MasteryUnlockEntry::set_mastery_id(const godot::String &p_id) {
	mastery_id = p_id.strip_edges();
}

godot::String MasteryUnlockEntry::get_mastery_id() const {
	return mastery_id;
}

void MasteryUnlockEntry::set_unlock_level(int32_t p_level) {
	unlock_level = std::clamp(p_level, 1, 999);
}

int32_t MasteryUnlockEntry::get_unlock_level() const {
	return unlock_level;
}

// ============================================================================
// BattlerMasteryLearnEntry
// ============================================================================

void BattlerMasteryLearnEntry::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_mastery_id", "id"), &BattlerMasteryLearnEntry::set_mastery_id);
	ClassDB::bind_method(D_METHOD("get_mastery_id"), &BattlerMasteryLearnEntry::get_mastery_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "mastery_id"), "set_mastery_id", "get_mastery_id");

	ClassDB::bind_method(D_METHOD("set_learn_level", "level"), &BattlerMasteryLearnEntry::set_learn_level);
	ClassDB::bind_method(D_METHOD("get_learn_level"), &BattlerMasteryLearnEntry::get_learn_level);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "learn_level", PROPERTY_HINT_RANGE, "1,999,1"), "set_learn_level", "get_learn_level");
}

void BattlerMasteryLearnEntry::set_mastery_id(const godot::String &p_id) {
	mastery_id = p_id.strip_edges();
}

godot::String BattlerMasteryLearnEntry::get_mastery_id() const {
	return mastery_id;
}

void BattlerMasteryLearnEntry::set_learn_level(int32_t p_level) {
	learn_level = std::clamp(p_level, 1, 999);
}

int32_t BattlerMasteryLearnEntry::get_learn_level() const {
	return learn_level;
}

// ============================================================================
// MasteryData
// ============================================================================

void MasteryData::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_mastery_id", "id"), &MasteryData::set_mastery_id);
	ClassDB::bind_method(D_METHOD("get_mastery_id"), &MasteryData::get_mastery_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "mastery_id"), "set_mastery_id", "get_mastery_id");

	ClassDB::bind_method(D_METHOD("set_display_name", "name"), &MasteryData::set_display_name);
	ClassDB::bind_method(D_METHOD("get_display_name"), &MasteryData::get_display_name);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "display_name"), "set_display_name", "get_display_name");

	ClassDB::bind_method(D_METHOD("set_description", "desc"), &MasteryData::set_description);
	ClassDB::bind_method(D_METHOD("get_description"), &MasteryData::get_description);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "description", PROPERTY_HINT_MULTILINE_TEXT), "set_description", "get_description");

	const String skill_learn_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":MasterySkillLearnEntry";
	ClassDB::bind_method(D_METHOD("set_skill_learns", "entries"), &MasteryData::set_skill_learns);
	ClassDB::bind_method(D_METHOD("get_skill_learns"), &MasteryData::get_skill_learns);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "skill_learns", PROPERTY_HINT_ARRAY_TYPE, skill_learn_hint), "set_skill_learns", "get_skill_learns");

	const String req_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":MasteryRequirementEntry";
	ClassDB::bind_method(D_METHOD("set_required_masteries", "entries"), &MasteryData::set_required_masteries);
	ClassDB::bind_method(D_METHOD("get_required_masteries"), &MasteryData::get_required_masteries);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "required_masteries", PROPERTY_HINT_ARRAY_TYPE, req_hint), "set_required_masteries", "get_required_masteries");

	const String unlock_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":MasteryUnlockEntry";
	ClassDB::bind_method(D_METHOD("set_unlock_masteries", "entries"), &MasteryData::set_unlock_masteries);
	ClassDB::bind_method(D_METHOD("get_unlock_masteries"), &MasteryData::get_unlock_masteries);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "unlock_masteries", PROPERTY_HINT_ARRAY_TYPE, unlock_hint), "set_unlock_masteries", "get_unlock_masteries");

	ClassDB::bind_method(D_METHOD("get_max_level"), &MasteryData::get_max_level);
	ClassDB::bind_method(D_METHOD("get_required_points_for_step", "step_index"), &MasteryData::get_required_points_for_step);
	ClassDB::bind_method(D_METHOD("get_cumulative_points_for_level", "level"), &MasteryData::get_cumulative_points_for_level);
}

void MasteryData::set_mastery_id(const godot::String &p_id) {
	mastery_id = p_id.strip_edges();
}

godot::String MasteryData::get_mastery_id() const {
	return mastery_id;
}

void MasteryData::set_display_name(const godot::String &p_name) {
	display_name = p_name;
}

godot::String MasteryData::get_display_name() const {
	return display_name;
}

void MasteryData::set_description(const godot::String &p_desc) {
	description = p_desc;
}

godot::String MasteryData::get_description() const {
	return description;
}

void MasteryData::set_skill_learns(const godot::TypedArray<MasterySkillLearnEntry> &p_entries) {
	skill_learns = p_entries;
}

godot::TypedArray<MasterySkillLearnEntry> MasteryData::get_skill_learns() const {
	return skill_learns;
}

void MasteryData::set_required_masteries(const godot::TypedArray<MasteryRequirementEntry> &p_entries) {
	required_masteries = p_entries;
}

godot::TypedArray<MasteryRequirementEntry> MasteryData::get_required_masteries() const {
	return required_masteries;
}

void MasteryData::set_unlock_masteries(const godot::TypedArray<MasteryUnlockEntry> &p_entries) {
	unlock_masteries = p_entries;
}

godot::TypedArray<MasteryUnlockEntry> MasteryData::get_unlock_masteries() const {
	return unlock_masteries;
}

int32_t MasteryData::get_max_level() const {
	return static_cast<int32_t>(skill_learns.size());
}

int32_t MasteryData::get_required_points_for_step(int32_t p_step_index) const {
	if (p_step_index < 0 || p_step_index >= skill_learns.size()) {
		return 0;
	}
	const godot::Ref<MasterySkillLearnEntry> entry = skill_learns[p_step_index];
	return entry.is_valid() ? std::max(0, entry->get_required_points()) : 0;
}

int32_t MasteryData::get_cumulative_points_for_level(int32_t p_level) const {
	if (p_level <= 0) {
		return 0;
	}
	const int32_t clamped = std::min(p_level, get_max_level());
	int32_t sum = 0;
	for (int32_t i = 0; i < clamped; ++i) {
		sum += get_required_points_for_step(i);
	}
	return sum;
}

// ============================================================================
// MasteryDatabase
// ============================================================================

void MasteryDatabase::_bind_methods() {
	using namespace godot;

	const String mastery_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":MasteryData";
	ClassDB::bind_method(D_METHOD("set_masteries", "masteries"), &MasteryDatabase::set_masteries);
	ClassDB::bind_method(D_METHOD("get_masteries"), &MasteryDatabase::get_masteries);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "masteries", PROPERTY_HINT_ARRAY_TYPE, mastery_hint), "set_masteries", "get_masteries");

	ClassDB::bind_method(D_METHOD("get_mastery_by_id", "id"), &MasteryDatabase::get_mastery_by_id);
	ClassDB::bind_method(D_METHOD("get_mastery_display_name", "id"), &MasteryDatabase::get_mastery_display_name);
}

void MasteryDatabase::set_masteries(const godot::TypedArray<MasteryData> &p_masteries) {
	masteries = p_masteries;
}

godot::TypedArray<MasteryData> MasteryDatabase::get_masteries() const {
	return masteries;
}

godot::Ref<MasteryData> MasteryDatabase::get_mastery_by_id(const godot::String &p_id) const {
	const godot::String target = p_id.strip_edges();
	if (target.is_empty()) {
		return godot::Ref<MasteryData>();
	}
	for (int64_t i = 0; i < masteries.size(); ++i) {
		const godot::Ref<MasteryData> m = masteries[i];
		if (m.is_valid() && m->get_mastery_id() == target) {
			return m;
		}
	}
	return godot::Ref<MasteryData>();
}

godot::String MasteryDatabase::get_mastery_display_name(const godot::String &p_id) const {
	const godot::Ref<MasteryData> m = get_mastery_by_id(p_id);
	if (m.is_valid()) {
		const godot::String dn = m->get_display_name();
		return dn.is_empty() ? m->get_mastery_id() : dn;
	}
	return p_id;
}

} // namespace hrpg
