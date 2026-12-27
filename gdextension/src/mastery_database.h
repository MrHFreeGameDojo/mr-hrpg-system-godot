#ifndef HRPG_MASTERY_DATABASE_H
#define HRPG_MASTERY_DATABASE_H

#include <cstdint>

#include <godot_cpp/classes/resource.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/string.hpp>
#include <godot_cpp/variant/typed_array.hpp>

namespace hrpg {

// 極意強化1段階分の習得スキル定義（必要CP + スキルDB参照ID）
class MasterySkillLearnEntry : public godot::Resource {
	GDCLASS(MasterySkillLearnEntry, godot::Resource)

private:
	int32_t required_points = 1;
	godot::String skill_id;

protected:
	static void _bind_methods();

public:
	MasterySkillLearnEntry() = default;
	~MasterySkillLearnEntry() override = default;

	void set_required_points(int32_t p_points);
	int32_t get_required_points() const;

	void set_skill_id(const godot::String &p_id);
	godot::String get_skill_id() const;
};

// 極意強化の解放条件（必要極意 + 必要レベル）
class MasteryRequirementEntry : public godot::Resource {
	GDCLASS(MasteryRequirementEntry, godot::Resource)

private:
	godot::String mastery_id;
	int32_t required_level = 1;

protected:
	static void _bind_methods();

public:
	MasteryRequirementEntry() = default;
	~MasteryRequirementEntry() override = default;

	void set_mastery_id(const godot::String &p_id);
	godot::String get_mastery_id() const;

	void set_required_level(int32_t p_level);
	int32_t get_required_level() const;
};

// 極意強化の派生・自動習得（習得極意 + 自極意の到達レベル）
class MasteryUnlockEntry : public godot::Resource {
	GDCLASS(MasteryUnlockEntry, godot::Resource)

private:
	godot::String mastery_id;
	int32_t unlock_level = 1;

protected:
	static void _bind_methods();

public:
	MasteryUnlockEntry() = default;
	~MasteryUnlockEntry() override = default;

	void set_mastery_id(const godot::String &p_id);
	godot::String get_mastery_id() const;

	void set_unlock_level(int32_t p_level);
	int32_t get_unlock_level() const;
};

// 味方バトラーの初期/レベル別習得極意定義（極意ID + 習得レベル）
class BattlerMasteryLearnEntry : public godot::Resource {
	GDCLASS(BattlerMasteryLearnEntry, godot::Resource)

private:
	godot::String mastery_id;
	int32_t learn_level = 1;

protected:
	static void _bind_methods();

public:
	BattlerMasteryLearnEntry() = default;
	~BattlerMasteryLearnEntry() override = default;

	void set_mastery_id(const godot::String &p_id);
	godot::String get_mastery_id() const;

	void set_learn_level(int32_t p_level);
	int32_t get_learn_level() const;
};

// 極意強化1件分のデータ定義
class MasteryData : public godot::Resource {
	GDCLASS(MasteryData, godot::Resource)

private:
	godot::String mastery_id = "mastery_default";
	godot::String display_name = godot::String::utf8("新規極意");
	godot::String description;
	godot::TypedArray<MasterySkillLearnEntry> skill_learns;
	godot::TypedArray<MasteryRequirementEntry> required_masteries;
	godot::TypedArray<MasteryUnlockEntry> unlock_masteries;

protected:
	static void _bind_methods();

public:
	MasteryData() = default;
	~MasteryData() override = default;

	void set_mastery_id(const godot::String &p_id);
	godot::String get_mastery_id() const;

	void set_display_name(const godot::String &p_name);
	godot::String get_display_name() const;

	void set_description(const godot::String &p_desc);
	godot::String get_description() const;

	void set_skill_learns(const godot::TypedArray<MasterySkillLearnEntry> &p_entries);
	godot::TypedArray<MasterySkillLearnEntry> get_skill_learns() const;

	void set_required_masteries(const godot::TypedArray<MasteryRequirementEntry> &p_entries);
	godot::TypedArray<MasteryRequirementEntry> get_required_masteries() const;

	void set_unlock_masteries(const godot::TypedArray<MasteryUnlockEntry> &p_entries);
	godot::TypedArray<MasteryUnlockEntry> get_unlock_masteries() const;

	int32_t get_max_level() const;
	int32_t get_required_points_for_step(int32_t p_step_index) const;
	int32_t get_cumulative_points_for_level(int32_t p_level) const;
};

// 極意強化データベース
class MasteryDatabase : public godot::Resource {
	GDCLASS(MasteryDatabase, godot::Resource)

private:
	godot::TypedArray<MasteryData> masteries;

protected:
	static void _bind_methods();

public:
	MasteryDatabase() = default;
	~MasteryDatabase() override = default;

	void set_masteries(const godot::TypedArray<MasteryData> &p_masteries);
	godot::TypedArray<MasteryData> get_masteries() const;

	godot::Ref<MasteryData> get_mastery_by_id(const godot::String &p_id) const;
	godot::String get_mastery_display_name(const godot::String &p_id) const;
};

} // namespace hrpg

#endif // HRPG_MASTERY_DATABASE_H
