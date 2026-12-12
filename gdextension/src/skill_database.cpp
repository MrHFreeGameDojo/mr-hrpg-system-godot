#include "skill_database.h"

namespace hrpg {

void SkillDatabase::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_skills", "skills"), &SkillDatabase::set_skills);
	ClassDB::bind_method(D_METHOD("get_skills"), &SkillDatabase::get_skills);
	const String skill_array_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":SkillData";
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "skills", PROPERTY_HINT_ARRAY_TYPE, skill_array_hint), "set_skills", "get_skills");

	ClassDB::bind_method(D_METHOD("get_skill_by_id", "skill_id"), &SkillDatabase::get_skill_by_id);
	ClassDB::bind_method(D_METHOD("get_skills_by_ids", "skill_ids"), &SkillDatabase::get_skills_by_ids);
}

void SkillDatabase::set_skills(const godot::TypedArray<SkillData> &p_skills) {
	skills = p_skills;
}

godot::TypedArray<SkillData> SkillDatabase::get_skills() const {
	return skills;
}

godot::Ref<SkillData> SkillDatabase::get_skill_by_id(const godot::String &p_skill_id) const {
	if (p_skill_id.is_empty()) {
		return godot::Ref<SkillData>();
	}
	for (int64_t i = 0; i < skills.size(); ++i) {
		const godot::Ref<SkillData> skill = skills[i];
		if (skill.is_valid() && skill->get_skill_id() == p_skill_id) {
			return skill;
		}
	}
	return godot::Ref<SkillData>();
}

godot::TypedArray<SkillData> SkillDatabase::get_skills_by_ids(const godot::PackedStringArray &p_skill_ids) const {
	godot::TypedArray<SkillData> resolved;
	for (int64_t i = 0; i < p_skill_ids.size(); ++i) {
		const godot::Ref<SkillData> skill = get_skill_by_id(p_skill_ids[i]);
		if (skill.is_valid()) {
			resolved.push_back(skill);
		}
	}
	return resolved;
}

} // namespace hrpg
