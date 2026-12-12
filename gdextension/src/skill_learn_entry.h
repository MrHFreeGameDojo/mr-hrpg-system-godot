#ifndef HRPG_SKILL_LEARN_ENTRY_H
#define HRPG_SKILL_LEARN_ENTRY_H

#include <cstdint>

#include <godot_cpp/classes/resource.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/string.hpp>

namespace hrpg {

// 味方バトラーのスキル習得定義（スキルID + 習得レベル）。
// learn_level <= 1 の場合は常時使用可能。
class SkillLearnEntry : public godot::Resource {
	GDCLASS(SkillLearnEntry, godot::Resource)

private:
	godot::String skill_id;
	int32_t learn_level = 1;

protected:
	static void _bind_methods();

public:
	SkillLearnEntry() = default;
	~SkillLearnEntry() override = default;

	void set_skill_id(const godot::String &p_id);
	godot::String get_skill_id() const;

	void set_learn_level(int32_t p_level);
	int32_t get_learn_level() const;
};

} // namespace hrpg

#endif // HRPG_SKILL_LEARN_ENTRY_H
