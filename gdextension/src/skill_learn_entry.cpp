#include "skill_learn_entry.h"

namespace hrpg {

void SkillLearnEntry::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_skill_id", "id"), &SkillLearnEntry::set_skill_id);
	ClassDB::bind_method(D_METHOD("get_skill_id"), &SkillLearnEntry::get_skill_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "skill_id"), "set_skill_id", "get_skill_id");

	ClassDB::bind_method(D_METHOD("set_learn_level", "level"), &SkillLearnEntry::set_learn_level);
	ClassDB::bind_method(D_METHOD("get_learn_level"), &SkillLearnEntry::get_learn_level);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "learn_level", PROPERTY_HINT_RANGE, "0,999,1"), "set_learn_level", "get_learn_level");
}

void SkillLearnEntry::set_skill_id(const godot::String &p_id) { skill_id = p_id; }
godot::String SkillLearnEntry::get_skill_id() const { return skill_id; }
void SkillLearnEntry::set_learn_level(int32_t p_level) { learn_level = p_level; }
int32_t SkillLearnEntry::get_learn_level() const { return learn_level; }

} // namespace hrpg
