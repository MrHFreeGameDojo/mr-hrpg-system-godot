#ifndef HRPG_SKILL_DATABASE_H
#define HRPG_SKILL_DATABASE_H

#include <godot_cpp/classes/ref.hpp>
#include <godot_cpp/classes/resource.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/packed_string_array.hpp>
#include <godot_cpp/variant/string.hpp>
#include <godot_cpp/variant/typed_array.hpp>

#include "skill_data.h"

namespace hrpg {

// 複数の SkillData を単一の .tres ファイルで一元管理するためのデータベース Resource。
// Godot エディタ上で全スキルを一覧・編集でき、skill_id による検索 API を提供する。
class SkillDatabase : public godot::Resource {
	GDCLASS(SkillDatabase, godot::Resource)

private:
	godot::TypedArray<SkillData> skills;

protected:
	static void _bind_methods();

public:
	SkillDatabase() = default;
	~SkillDatabase() override = default;

	void set_skills(const godot::TypedArray<SkillData> &p_skills);
	godot::TypedArray<SkillData> get_skills() const;

	// skill_id から対応する SkillData を検索（見つからない場合は無効 Ref）
	godot::Ref<SkillData> get_skill_by_id(const godot::String &p_skill_id) const;

	// skill_id 配列から SkillData 配列を一括解決
	godot::TypedArray<SkillData> get_skills_by_ids(const godot::PackedStringArray &p_skill_ids) const;
};

} // namespace hrpg

#endif // HRPG_SKILL_DATABASE_H
