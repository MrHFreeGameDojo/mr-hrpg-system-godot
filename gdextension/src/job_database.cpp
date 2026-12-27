#include "job_database.h"

#include <algorithm>
#include <cmath>

namespace hrpg {

// ============================================================================
// JobRequirementEntry
// ============================================================================

void JobRequirementEntry::_bind_methods() {
	using namespace godot;
	ClassDB::bind_method(D_METHOD("set_job_id", "id"), &JobRequirementEntry::set_job_id);
	ClassDB::bind_method(D_METHOD("get_job_id"), &JobRequirementEntry::get_job_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "job_id"), "set_job_id", "get_job_id");

	ClassDB::bind_method(D_METHOD("set_required_level", "level"), &JobRequirementEntry::set_required_level);
	ClassDB::bind_method(D_METHOD("get_required_level"), &JobRequirementEntry::get_required_level);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "required_level", PROPERTY_HINT_RANGE, "1,999,1"), "set_required_level", "get_required_level");
}

void JobRequirementEntry::set_job_id(const godot::String &p_id) { job_id = p_id.strip_edges(); }
godot::String JobRequirementEntry::get_job_id() const { return job_id; }
void JobRequirementEntry::set_required_level(int32_t p_level) { required_level = std::clamp(p_level, 1, 999); }
int32_t JobRequirementEntry::get_required_level() const { return required_level; }

// ============================================================================
// JobSkillLearnEntry
// ============================================================================

void JobSkillLearnEntry::_bind_methods() {
	using namespace godot;
	ClassDB::bind_method(D_METHOD("set_skill_id", "id"), &JobSkillLearnEntry::set_skill_id);
	ClassDB::bind_method(D_METHOD("get_skill_id"), &JobSkillLearnEntry::get_skill_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "skill_id"), "set_skill_id", "get_skill_id");

	ClassDB::bind_method(D_METHOD("set_learn_level", "level"), &JobSkillLearnEntry::set_learn_level);
	ClassDB::bind_method(D_METHOD("get_learn_level"), &JobSkillLearnEntry::get_learn_level);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "learn_level", PROPERTY_HINT_RANGE, "1,999,1"), "set_learn_level", "get_learn_level");

	const String req_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":JobRequirementEntry";
	ClassDB::bind_method(D_METHOD("set_required_jobs", "reqs"), &JobSkillLearnEntry::set_required_jobs);
	ClassDB::bind_method(D_METHOD("get_required_jobs"), &JobSkillLearnEntry::get_required_jobs);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "required_jobs", PROPERTY_HINT_ARRAY_TYPE, req_hint), "set_required_jobs", "get_required_jobs");

	ClassDB::bind_method(D_METHOD("set_inherit_mode", "mode"), &JobSkillLearnEntry::set_inherit_mode);
	ClassDB::bind_method(D_METHOD("get_inherit_mode"), &JobSkillLearnEntry::get_inherit_mode);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "inherit_mode", PROPERTY_HINT_ENUM, "Shared:0,ExclusiveAllow:1,ExclusiveForbid:2"), "set_inherit_mode", "get_inherit_mode");
}

void JobSkillLearnEntry::set_skill_id(const godot::String &p_id) { skill_id = p_id.strip_edges(); }
godot::String JobSkillLearnEntry::get_skill_id() const { return skill_id; }
void JobSkillLearnEntry::set_learn_level(int32_t p_level) { learn_level = std::clamp(p_level, 1, 999); }
int32_t JobSkillLearnEntry::get_learn_level() const { return learn_level; }
void JobSkillLearnEntry::set_required_jobs(const godot::TypedArray<JobRequirementEntry> &p_reqs) { required_jobs = p_reqs; }
godot::TypedArray<JobRequirementEntry> JobSkillLearnEntry::get_required_jobs() const { return required_jobs; }
void JobSkillLearnEntry::set_inherit_mode(int32_t p_mode) { inherit_mode = std::clamp(p_mode, 0, 2); }
int32_t JobSkillLearnEntry::get_inherit_mode() const { return inherit_mode; }

// ============================================================================
// JobMasteryLearnEntry
// ============================================================================

void JobMasteryLearnEntry::_bind_methods() {
	using namespace godot;
	ClassDB::bind_method(D_METHOD("set_mastery_id", "id"), &JobMasteryLearnEntry::set_mastery_id);
	ClassDB::bind_method(D_METHOD("get_mastery_id"), &JobMasteryLearnEntry::get_mastery_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "mastery_id"), "set_mastery_id", "get_mastery_id");

	ClassDB::bind_method(D_METHOD("set_learn_level", "level"), &JobMasteryLearnEntry::set_learn_level);
	ClassDB::bind_method(D_METHOD("get_learn_level"), &JobMasteryLearnEntry::get_learn_level);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "learn_level", PROPERTY_HINT_RANGE, "1,999,1"), "set_learn_level", "get_learn_level");

	const String req_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":JobRequirementEntry";
	ClassDB::bind_method(D_METHOD("set_required_jobs", "reqs"), &JobMasteryLearnEntry::set_required_jobs);
	ClassDB::bind_method(D_METHOD("get_required_jobs"), &JobMasteryLearnEntry::get_required_jobs);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "required_jobs", PROPERTY_HINT_ARRAY_TYPE, req_hint), "set_required_jobs", "get_required_jobs");

	ClassDB::bind_method(D_METHOD("set_inherit_mode", "mode"), &JobMasteryLearnEntry::set_inherit_mode);
	ClassDB::bind_method(D_METHOD("get_inherit_mode"), &JobMasteryLearnEntry::get_inherit_mode);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "inherit_mode", PROPERTY_HINT_ENUM, "Shared:0,ExclusiveAllow:1,ExclusiveForbid:2"), "set_inherit_mode", "get_inherit_mode");
}

void JobMasteryLearnEntry::set_mastery_id(const godot::String &p_id) { mastery_id = p_id.strip_edges(); }
godot::String JobMasteryLearnEntry::get_mastery_id() const { return mastery_id; }
void JobMasteryLearnEntry::set_learn_level(int32_t p_level) { learn_level = std::clamp(p_level, 1, 999); }
int32_t JobMasteryLearnEntry::get_learn_level() const { return learn_level; }
void JobMasteryLearnEntry::set_required_jobs(const godot::TypedArray<JobRequirementEntry> &p_reqs) { required_jobs = p_reqs; }
godot::TypedArray<JobRequirementEntry> JobMasteryLearnEntry::get_required_jobs() const { return required_jobs; }
void JobMasteryLearnEntry::set_inherit_mode(int32_t p_mode) { inherit_mode = std::clamp(p_mode, 0, 2); }
int32_t JobMasteryLearnEntry::get_inherit_mode() const { return inherit_mode; }

// ============================================================================
// BattlerInitialJobEntry
// ============================================================================

void BattlerInitialJobEntry::_bind_methods() {
	using namespace godot;
	ClassDB::bind_method(D_METHOD("set_job_id", "id"), &BattlerInitialJobEntry::set_job_id);
	ClassDB::bind_method(D_METHOD("get_job_id"), &BattlerInitialJobEntry::get_job_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "job_id"), "set_job_id", "get_job_id");

	ClassDB::bind_method(D_METHOD("set_job_level", "level"), &BattlerInitialJobEntry::set_job_level);
	ClassDB::bind_method(D_METHOD("get_job_level"), &BattlerInitialJobEntry::get_job_level);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "job_level", PROPERTY_HINT_RANGE, "1,999,1"), "set_job_level", "get_job_level");

	ClassDB::bind_method(D_METHOD("set_is_active", "active"), &BattlerInitialJobEntry::set_is_active);
	ClassDB::bind_method(D_METHOD("get_is_active"), &BattlerInitialJobEntry::get_is_active);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "is_active"), "set_is_active", "get_is_active");
}

void BattlerInitialJobEntry::set_job_id(const godot::String &p_id) { job_id = p_id.strip_edges(); }
godot::String BattlerInitialJobEntry::get_job_id() const { return job_id; }
void BattlerInitialJobEntry::set_job_level(int32_t p_level) { job_level = std::clamp(p_level, 1, 999); }
int32_t BattlerInitialJobEntry::get_job_level() const { return job_level; }
void BattlerInitialJobEntry::set_is_active(bool p_active) { is_active = p_active; }
bool BattlerInitialJobEntry::get_is_active() const { return is_active; }

// ============================================================================
// JobTagAllocationLimitEntry
// ============================================================================

void JobTagAllocationLimitEntry::_bind_methods() {
	using namespace godot;
	ClassDB::bind_method(D_METHOD("set_class_tag", "tag"), &JobTagAllocationLimitEntry::set_class_tag);
	ClassDB::bind_method(D_METHOD("get_class_tag"), &JobTagAllocationLimitEntry::get_class_tag);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "class_tag"), "set_class_tag", "get_class_tag");

	ClassDB::bind_method(D_METHOD("set_job_level_cap", "cap"), &JobTagAllocationLimitEntry::set_job_level_cap);
	ClassDB::bind_method(D_METHOD("get_job_level_cap"), &JobTagAllocationLimitEntry::get_job_level_cap);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "job_level_cap", PROPERTY_HINT_RANGE, "0,999,1"), "set_job_level_cap", "get_job_level_cap");

	ClassDB::bind_method(D_METHOD("set_max_allocated_jobs", "max_jobs"), &JobTagAllocationLimitEntry::set_max_allocated_jobs);
	ClassDB::bind_method(D_METHOD("get_max_allocated_jobs"), &JobTagAllocationLimitEntry::get_max_allocated_jobs);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "max_allocated_jobs", PROPERTY_HINT_RANGE, "0,999,1"), "set_max_allocated_jobs", "get_max_allocated_jobs");
}

void JobTagAllocationLimitEntry::set_class_tag(const godot::String &p_tag) { class_tag = p_tag.strip_edges(); }
godot::String JobTagAllocationLimitEntry::get_class_tag() const { return class_tag; }
void JobTagAllocationLimitEntry::set_job_level_cap(int32_t p_cap) { job_level_cap = std::clamp(p_cap, 0, 999); }
int32_t JobTagAllocationLimitEntry::get_job_level_cap() const { return job_level_cap; }
void JobTagAllocationLimitEntry::set_max_allocated_jobs(int32_t p_max) { max_allocated_jobs = std::clamp(p_max, 0, 999); }
int32_t JobTagAllocationLimitEntry::get_max_allocated_jobs() const { return max_allocated_jobs; }

// ============================================================================
// JobData
// ============================================================================

#define BIND_JOB_DOUBLE(name, hint)                                                              \
	ClassDB::bind_method(D_METHOD("set_" #name, "value"), &JobData::set_##name);                 \
	ClassDB::bind_method(D_METHOD("get_" #name), &JobData::get_##name);                          \
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, #name, PROPERTY_HINT_RANGE, hint), "set_" #name, "get_" #name)

void JobData::_bind_methods() {
	using namespace godot;

	ADD_GROUP("Basic Info", "");
	ClassDB::bind_method(D_METHOD("set_job_id", "id"), &JobData::set_job_id);
	ClassDB::bind_method(D_METHOD("get_job_id"), &JobData::get_job_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "job_id"), "set_job_id", "get_job_id");

	ClassDB::bind_method(D_METHOD("set_display_name", "name"), &JobData::set_display_name);
	ClassDB::bind_method(D_METHOD("get_display_name"), &JobData::get_display_name);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "display_name"), "set_display_name", "get_display_name");

	ClassDB::bind_method(D_METHOD("set_short_name", "name"), &JobData::set_short_name);
	ClassDB::bind_method(D_METHOD("get_short_name"), &JobData::get_short_name);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "short_name"), "set_short_name", "get_short_name");

	ClassDB::bind_method(D_METHOD("set_description", "desc"), &JobData::set_description);
	ClassDB::bind_method(D_METHOD("get_description"), &JobData::get_description);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "description", PROPERTY_HINT_MULTILINE_TEXT), "set_description", "get_description");

	ClassDB::bind_method(D_METHOD("set_max_job_level", "lv"), &JobData::set_max_job_level);
	ClassDB::bind_method(D_METHOD("get_max_job_level"), &JobData::get_max_job_level);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "max_job_level", PROPERTY_HINT_RANGE, "1,999,1"), "set_max_job_level", "get_max_job_level");

	ClassDB::bind_method(D_METHOD("set_class_tag", "tag"), &JobData::set_class_tag);
	ClassDB::bind_method(D_METHOD("get_class_tag"), &JobData::get_class_tag);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "class_tag"), "set_class_tag", "get_class_tag");

	ClassDB::bind_method(D_METHOD("set_allocation_only", "enabled"), &JobData::set_allocation_only);
	ClassDB::bind_method(D_METHOD("get_allocation_only"), &JobData::get_allocation_only);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "allocation_only"), "set_allocation_only", "get_allocation_only");

	ClassDB::bind_method(D_METHOD("set_always_unlocked", "enabled"), &JobData::set_always_unlocked);
	ClassDB::bind_method(D_METHOD("get_always_unlocked"), &JobData::get_always_unlocked);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "always_unlocked"), "set_always_unlocked", "get_always_unlocked");

	ClassDB::bind_method(D_METHOD("set_apply_stats_when_unequipped", "enabled"), &JobData::set_apply_stats_when_unequipped);
	ClassDB::bind_method(D_METHOD("get_apply_stats_when_unequipped"), &JobData::get_apply_stats_when_unequipped);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "apply_stats_when_unequipped"), "set_apply_stats_when_unequipped", "get_apply_stats_when_unequipped");

	ADD_GROUP("Stat Rates", "");
	BIND_JOB_DOUBLE(max_hp_rate, "-10.0,100.0,0.01");
	BIND_JOB_DOUBLE(max_mp_rate, "-10.0,100.0,0.01");
	BIND_JOB_DOUBLE(attack_rate, "-10.0,100.0,0.01");
	BIND_JOB_DOUBLE(defense_rate, "-10.0,100.0,0.01");
	BIND_JOB_DOUBLE(magic_attack_rate, "-10.0,100.0,0.01");
	BIND_JOB_DOUBLE(magic_defense_rate, "-10.0,100.0,0.01");
	BIND_JOB_DOUBLE(agility_rate, "-10.0,100.0,0.01");
	BIND_JOB_DOUBLE(custom_stat_1_rate, "-10.0,100.0,0.01");
	BIND_JOB_DOUBLE(custom_stat_2_rate, "-10.0,100.0,0.01");
	BIND_JOB_DOUBLE(custom_stat_3_rate, "-10.0,100.0,0.01");
	BIND_JOB_DOUBLE(custom_stat_4_rate, "-10.0,100.0,0.01");
	BIND_JOB_DOUBLE(custom_stat_5_rate, "-10.0,100.0,0.01");

	ADD_GROUP("Stat Growth", "");
	BIND_JOB_DOUBLE(max_hp_growth, "-9999.0,9999.0,0.01");
	BIND_JOB_DOUBLE(max_mp_growth, "-9999.0,9999.0,0.01");
	BIND_JOB_DOUBLE(attack_growth, "-9999.0,9999.0,0.01");
	BIND_JOB_DOUBLE(defense_growth, "-9999.0,9999.0,0.01");
	BIND_JOB_DOUBLE(magic_attack_growth, "-9999.0,9999.0,0.01");
	BIND_JOB_DOUBLE(magic_defense_growth, "-9999.0,9999.0,0.01");
	BIND_JOB_DOUBLE(agility_growth, "-9999.0,9999.0,0.01");
	BIND_JOB_DOUBLE(custom_stat_1_growth, "-9999.0,9999.0,0.01");
	BIND_JOB_DOUBLE(custom_stat_2_growth, "-9999.0,9999.0,0.01");
	BIND_JOB_DOUBLE(custom_stat_3_growth, "-9999.0,9999.0,0.01");
	BIND_JOB_DOUBLE(custom_stat_4_growth, "-9999.0,9999.0,0.01");
	BIND_JOB_DOUBLE(custom_stat_5_growth, "-9999.0,9999.0,0.01");

	ADD_GROUP("Flat Rates, Slots & Tags", "");
	BIND_JOB_DOUBLE(hit_rate_bonus, "-10.0,10.0,0.01");
	BIND_JOB_DOUBLE(evasion_rate_bonus, "-10.0,10.0,0.01");
	BIND_JOB_DOUBLE(critical_rate_bonus, "-10.0,10.0,0.01");
	BIND_JOB_DOUBLE(guard_rate_bonus, "-10.0,10.0,0.01");

	ClassDB::bind_method(D_METHOD("set_max_item_slots_bonus", "bonus"), &JobData::set_max_item_slots_bonus);
	ClassDB::bind_method(D_METHOD("get_max_item_slots_bonus"), &JobData::get_max_item_slots_bonus);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "max_item_slots_bonus", PROPERTY_HINT_RANGE, "-99,99,1"), "set_max_item_slots_bonus", "get_max_item_slots_bonus");

	ClassDB::bind_method(D_METHOD("set_skill_tags", "tags"), &JobData::set_skill_tags);
	ClassDB::bind_method(D_METHOD("get_skill_tags"), &JobData::get_skill_tags);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "skill_tags"), "set_skill_tags", "get_skill_tags");

	ClassDB::bind_method(D_METHOD("set_equipment_tags", "tags"), &JobData::set_equipment_tags);
	ClassDB::bind_method(D_METHOD("get_equipment_tags"), &JobData::get_equipment_tags);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "equipment_tags"), "set_equipment_tags", "get_equipment_tags");

	ADD_GROUP("Learnables", "");
	const String sk_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":JobSkillLearnEntry";
	ClassDB::bind_method(D_METHOD("set_learnable_skills", "entries"), &JobData::set_learnable_skills);
	ClassDB::bind_method(D_METHOD("get_learnable_skills"), &JobData::get_learnable_skills);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "learnable_skills", PROPERTY_HINT_ARRAY_TYPE, sk_hint), "set_learnable_skills", "get_learnable_skills");

	ClassDB::bind_method(D_METHOD("set_inherit_exclusive_skill_job_ids", "ids"), &JobData::set_inherit_exclusive_skill_job_ids);
	ClassDB::bind_method(D_METHOD("get_inherit_exclusive_skill_job_ids"), &JobData::get_inherit_exclusive_skill_job_ids);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "inherit_exclusive_skill_job_ids"), "set_inherit_exclusive_skill_job_ids", "get_inherit_exclusive_skill_job_ids");

	const String ms_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":JobMasteryLearnEntry";
	ClassDB::bind_method(D_METHOD("set_learnable_masteries", "entries"), &JobData::set_learnable_masteries);
	ClassDB::bind_method(D_METHOD("get_learnable_masteries"), &JobData::get_learnable_masteries);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "learnable_masteries", PROPERTY_HINT_ARRAY_TYPE, ms_hint), "set_learnable_masteries", "get_learnable_masteries");

	ClassDB::bind_method(D_METHOD("set_learn_level_ref_job_ids", "ids"), &JobData::set_learn_level_ref_job_ids);
	ClassDB::bind_method(D_METHOD("get_learn_level_ref_job_ids"), &JobData::get_learn_level_ref_job_ids);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "learn_level_ref_job_ids"), "set_learn_level_ref_job_ids", "get_learn_level_ref_job_ids");

	ADD_GROUP("Requirements & Exp", "");
	const String req_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":JobRequirementEntry";
	ClassDB::bind_method(D_METHOD("set_required_jobs", "reqs"), &JobData::set_required_jobs);
	ClassDB::bind_method(D_METHOD("get_required_jobs"), &JobData::get_required_jobs);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "required_jobs", PROPERTY_HINT_ARRAY_TYPE, req_hint), "set_required_jobs", "get_required_jobs");

	ClassDB::bind_method(D_METHOD("set_allowed_ally_ids", "ids"), &JobData::set_allowed_ally_ids);
	ClassDB::bind_method(D_METHOD("get_allowed_ally_ids"), &JobData::get_allowed_ally_ids);
	ADD_PROPERTY(PropertyInfo(Variant::PACKED_STRING_ARRAY, "allowed_ally_ids"), "set_allowed_ally_ids", "get_allowed_ally_ids");

	ClassDB::bind_method(D_METHOD("set_base_job_exp", "value"), &JobData::set_base_job_exp);
	ClassDB::bind_method(D_METHOD("get_base_job_exp"), &JobData::get_base_job_exp);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "base_job_exp", PROPERTY_HINT_RANGE, "0,999999,1"), "set_base_job_exp", "get_base_job_exp");

	ClassDB::bind_method(D_METHOD("set_job_exp_growth_flat", "value"), &JobData::set_job_exp_growth_flat);
	ClassDB::bind_method(D_METHOD("get_job_exp_growth_flat"), &JobData::get_job_exp_growth_flat);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "job_exp_growth_flat", PROPERTY_HINT_RANGE, "0,999999,1"), "set_job_exp_growth_flat", "get_job_exp_growth_flat");

	ClassDB::bind_method(D_METHOD("get_required_exp_for_next_level", "current_level"), &JobData::get_required_exp_for_next_level);
	ClassDB::bind_method(D_METHOD("get_cumulative_exp_for_level", "target_level"), &JobData::get_cumulative_exp_for_level);
	ClassDB::bind_method(D_METHOD("build_stat_modifier_profile", "growth_multiplier"), &JobData::build_stat_modifier_profile);
}

#undef BIND_JOB_DOUBLE

void JobData::set_job_id(const godot::String &p_id) { job_id = p_id.strip_edges(); }
godot::String JobData::get_job_id() const { return job_id; }
void JobData::set_display_name(const godot::String &p_name) { display_name = p_name; }
godot::String JobData::get_display_name() const { return display_name; }
void JobData::set_short_name(const godot::String &p_name) { short_name = p_name; }
godot::String JobData::get_short_name() const { return short_name; }
void JobData::set_description(const godot::String &p_desc) { description = p_desc; }
godot::String JobData::get_description() const { return description; }
void JobData::set_max_job_level(int32_t p_lv) { max_job_level = std::clamp(p_lv, 1, 999); }
int32_t JobData::get_max_job_level() const { return max_job_level; }
void JobData::set_class_tag(const godot::String &p_tag) { class_tag = p_tag.strip_edges(); }
godot::String JobData::get_class_tag() const { return class_tag; }
void JobData::set_allocation_only(bool p_v) { allocation_only = p_v; }
bool JobData::get_allocation_only() const { return allocation_only; }
void JobData::set_always_unlocked(bool p_v) { always_unlocked = p_v; }
bool JobData::get_always_unlocked() const { return always_unlocked; }
void JobData::set_apply_stats_when_unequipped(bool p_v) { apply_stats_when_unequipped = p_v; }
bool JobData::get_apply_stats_when_unequipped() const { return apply_stats_when_unequipped; }

#define IMPL_JOB_DOUBLE(name)                                        \
	void JobData::set_##name(double p_v) { name = p_v; }             \
	double JobData::get_##name() const { return name; }

IMPL_JOB_DOUBLE(max_hp_rate)
IMPL_JOB_DOUBLE(max_mp_rate)
IMPL_JOB_DOUBLE(attack_rate)
IMPL_JOB_DOUBLE(defense_rate)
IMPL_JOB_DOUBLE(magic_attack_rate)
IMPL_JOB_DOUBLE(magic_defense_rate)
IMPL_JOB_DOUBLE(agility_rate)
IMPL_JOB_DOUBLE(custom_stat_1_rate)
IMPL_JOB_DOUBLE(custom_stat_2_rate)
IMPL_JOB_DOUBLE(custom_stat_3_rate)
IMPL_JOB_DOUBLE(custom_stat_4_rate)
IMPL_JOB_DOUBLE(custom_stat_5_rate)

IMPL_JOB_DOUBLE(max_hp_growth)
IMPL_JOB_DOUBLE(max_mp_growth)
IMPL_JOB_DOUBLE(attack_growth)
IMPL_JOB_DOUBLE(defense_growth)
IMPL_JOB_DOUBLE(magic_attack_growth)
IMPL_JOB_DOUBLE(magic_defense_growth)
IMPL_JOB_DOUBLE(agility_growth)
IMPL_JOB_DOUBLE(custom_stat_1_growth)
IMPL_JOB_DOUBLE(custom_stat_2_growth)
IMPL_JOB_DOUBLE(custom_stat_3_growth)
IMPL_JOB_DOUBLE(custom_stat_4_growth)
IMPL_JOB_DOUBLE(custom_stat_5_growth)

IMPL_JOB_DOUBLE(hit_rate_bonus)
IMPL_JOB_DOUBLE(evasion_rate_bonus)
IMPL_JOB_DOUBLE(critical_rate_bonus)
IMPL_JOB_DOUBLE(guard_rate_bonus)

#undef IMPL_JOB_DOUBLE

void JobData::set_max_item_slots_bonus(int32_t p_v) { max_item_slots_bonus = std::clamp(p_v, -99, 99); }
int32_t JobData::get_max_item_slots_bonus() const { return max_item_slots_bonus; }
void JobData::set_skill_tags(const godot::PackedStringArray &p_tags) { skill_tags = p_tags; }
godot::PackedStringArray JobData::get_skill_tags() const { return skill_tags; }
void JobData::set_equipment_tags(const godot::PackedStringArray &p_tags) { equipment_tags = p_tags; }
godot::PackedStringArray JobData::get_equipment_tags() const { return equipment_tags; }

void JobData::set_learnable_skills(const godot::TypedArray<JobSkillLearnEntry> &p_entries) { learnable_skills = p_entries; }
godot::TypedArray<JobSkillLearnEntry> JobData::get_learnable_skills() const { return learnable_skills; }
void JobData::set_inherit_exclusive_skill_job_ids(const godot::PackedStringArray &p_ids) { inherit_exclusive_skill_job_ids = p_ids; }
godot::PackedStringArray JobData::get_inherit_exclusive_skill_job_ids() const { return inherit_exclusive_skill_job_ids; }
void JobData::set_learnable_masteries(const godot::TypedArray<JobMasteryLearnEntry> &p_entries) { learnable_masteries = p_entries; }
godot::TypedArray<JobMasteryLearnEntry> JobData::get_learnable_masteries() const { return learnable_masteries; }
void JobData::set_learn_level_ref_job_ids(const godot::PackedStringArray &p_ids) { learn_level_ref_job_ids = p_ids; }
godot::PackedStringArray JobData::get_learn_level_ref_job_ids() const { return learn_level_ref_job_ids; }

void JobData::set_required_jobs(const godot::TypedArray<JobRequirementEntry> &p_reqs) { required_jobs = p_reqs; }
godot::TypedArray<JobRequirementEntry> JobData::get_required_jobs() const { return required_jobs; }
void JobData::set_allowed_ally_ids(const godot::PackedStringArray &p_ids) { allowed_ally_ids = p_ids; }
godot::PackedStringArray JobData::get_allowed_ally_ids() const { return allowed_ally_ids; }
void JobData::set_base_job_exp(int32_t p_v) { base_job_exp = std::max(0, p_v); }
int32_t JobData::get_base_job_exp() const { return base_job_exp; }
void JobData::set_job_exp_growth_flat(int32_t p_v) { job_exp_growth_flat = std::max(0, p_v); }
int32_t JobData::get_job_exp_growth_flat() const { return job_exp_growth_flat; }

int32_t JobData::get_required_exp_for_next_level(int32_t p_current_level) const {
	const int32_t k = std::max(0, p_current_level);
	return std::max(0, base_job_exp + job_exp_growth_flat * k);
}

int32_t JobData::get_cumulative_exp_for_level(int32_t p_target_level) const {
	if (p_target_level <= 1) {
		return 0;
	}
	const int32_t clamped = std::min(p_target_level, max_job_level);
	int32_t total = 0;
	for (int32_t lv = 1; lv < clamped; ++lv) {
		total += get_required_exp_for_next_level(lv);
	}
	return total;
}

godot::Ref<StatModifierProfile> JobData::build_stat_modifier_profile(double p_growth_multiplier) const {
	godot::Ref<StatModifierProfile> prof;
	prof.instantiate();
	prof->set_max_hp_rate(max_hp_rate);
	prof->set_max_mp_rate(max_mp_rate);
	prof->set_attack_rate(attack_rate);
	prof->set_defense_rate(defense_rate);
	prof->set_magic_attack_rate(magic_attack_rate);
	prof->set_magic_defense_rate(magic_defense_rate);
	prof->set_agility_rate(agility_rate);
	prof->set_custom_stat_1_rate(custom_stat_1_rate);
	prof->set_custom_stat_2_rate(custom_stat_2_rate);
	prof->set_custom_stat_3_rate(custom_stat_3_rate);
	prof->set_custom_stat_4_rate(custom_stat_4_rate);
	prof->set_custom_stat_5_rate(custom_stat_5_rate);

	const double m = std::max(0.0, p_growth_multiplier);
	prof->set_max_hp_flat(static_cast<int32_t>(std::floor(max_hp_growth * m + 1e-9)));
	prof->set_max_mp_flat(static_cast<int32_t>(std::floor(max_mp_growth * m + 1e-9)));
	prof->set_attack_flat(static_cast<int32_t>(std::floor(attack_growth * m + 1e-9)));
	prof->set_defense_flat(static_cast<int32_t>(std::floor(defense_growth * m + 1e-9)));
	prof->set_magic_attack_flat(static_cast<int32_t>(std::floor(magic_attack_growth * m + 1e-9)));
	prof->set_magic_defense_flat(static_cast<int32_t>(std::floor(magic_defense_growth * m + 1e-9)));
	prof->set_agility_flat(static_cast<int32_t>(std::floor(agility_growth * m + 1e-9)));
	prof->set_custom_stat_1_flat(static_cast<int32_t>(std::floor(custom_stat_1_growth * m + 1e-9)));
	prof->set_custom_stat_2_flat(static_cast<int32_t>(std::floor(custom_stat_2_growth * m + 1e-9)));
	prof->set_custom_stat_3_flat(static_cast<int32_t>(std::floor(custom_stat_3_growth * m + 1e-9)));
	prof->set_custom_stat_4_flat(static_cast<int32_t>(std::floor(custom_stat_4_growth * m + 1e-9)));
	prof->set_custom_stat_5_flat(static_cast<int32_t>(std::floor(custom_stat_5_growth * m + 1e-9)));

	prof->set_hit_rate_flat(hit_rate_bonus);
	prof->set_evasion_rate_flat(evasion_rate_bonus);
	prof->set_critical_rate_flat(critical_rate_bonus);
	prof->set_guard_rate_flat(guard_rate_bonus);
	prof->set_skill_tags(skill_tags);
	return prof;
}

// ============================================================================
// JobDatabase
// ============================================================================

void JobDatabase::_bind_methods() {
	using namespace godot;
	const String job_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":JobData";
	ClassDB::bind_method(D_METHOD("set_jobs", "jobs"), &JobDatabase::set_jobs);
	ClassDB::bind_method(D_METHOD("get_jobs"), &JobDatabase::get_jobs);
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "jobs", PROPERTY_HINT_ARRAY_TYPE, job_hint), "set_jobs", "get_jobs");

	ClassDB::bind_method(D_METHOD("get_job_by_id", "id"), &JobDatabase::get_job_by_id);
	ClassDB::bind_method(D_METHOD("get_job_display_name", "id"), &JobDatabase::get_job_display_name);

	BIND_CONSTANT(JOB_SYSTEM_NONE);
	BIND_CONSTANT(JOB_SYSTEM_SYNC_ACTOR_LEVEL);
	BIND_CONSTANT(JOB_SYSTEM_POINT);
	BIND_CONSTANT(JOB_SYSTEM_EXP);
	BIND_CONSTANT(JOB_SYSTEM_POINT_MULTI);
	BIND_CONSTANT(JOB_INHERIT_SHARED);
	BIND_CONSTANT(JOB_INHERIT_EXCLUSIVE_ALLOW);
	BIND_CONSTANT(JOB_INHERIT_EXCLUSIVE_FORBID);
}

void JobDatabase::set_jobs(const godot::TypedArray<JobData> &p_jobs) { jobs = p_jobs; }
godot::TypedArray<JobData> JobDatabase::get_jobs() const { return jobs; }

godot::Ref<JobData> JobDatabase::get_job_by_id(const godot::String &p_id) const {
	const godot::String target = p_id.strip_edges();
	if (target.is_empty()) {
		return godot::Ref<JobData>();
	}
	for (int64_t i = 0; i < jobs.size(); ++i) {
		const godot::Ref<JobData> j = jobs[i];
		if (j.is_valid() && j->get_job_id() == target) {
			return j;
		}
	}
	return godot::Ref<JobData>();
}

godot::String JobDatabase::get_job_display_name(const godot::String &p_id) const {
	const godot::Ref<JobData> j = get_job_by_id(p_id);
	if (j.is_valid()) {
		const godot::String dn = j->get_display_name();
		return dn.is_empty() ? j->get_job_id() : dn;
	}
	return p_id;
}

} // namespace hrpg
