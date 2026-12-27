#ifndef HRPG_JOB_DATABASE_H
#define HRPG_JOB_DATABASE_H

#include <cstdint>

#include <godot_cpp/classes/resource.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/packed_string_array.hpp>
#include <godot_cpp/variant/string.hpp>
#include <godot_cpp/variant/typed_array.hpp>

#include "stat_modifier_profile.h"

namespace hrpg {

// 職業システムの動作モード
enum JobSystemMode {
	JOB_SYSTEM_NONE = 0,              // なし（無効）
	JOB_SYSTEM_SYNC_ACTOR_LEVEL = 1,  // 主人公レベル同期制（シングルクラス）
	JOB_SYSTEM_POINT = 2,             // 職業ポイント制（シングルクラス）
	JOB_SYSTEM_EXP = 3,               // 職業経験値制（シングルクラス）
	JOB_SYSTEM_POINT_MULTI = 4,       // 職業ポイント＋主人公レベル（マルチクラス）
};

// 職業習得スキル・極意強化の継承可否
enum JobInheritMode {
	JOB_INHERIT_SHARED = 0,           // 他職業共用（デフォルト）
	JOB_INHERIT_EXCLUSIVE_ALLOW = 1,  // その職業専用かつ継承許可
	JOB_INHERIT_EXCLUSIVE_FORBID = 2, // その職業専用かつ継承禁止
};

// 必要職業1件（職業ID + 必要職業レベル）
class JobRequirementEntry : public godot::Resource {
	GDCLASS(JobRequirementEntry, godot::Resource)

private:
	godot::String job_id;
	int32_t required_level = 1;

protected:
	static void _bind_methods();

public:
	JobRequirementEntry() = default;
	~JobRequirementEntry() override = default;

	void set_job_id(const godot::String &p_id);
	godot::String get_job_id() const;

	void set_required_level(int32_t p_level);
	int32_t get_required_level() const;
};

// 職業習得スキル1件
class JobSkillLearnEntry : public godot::Resource {
	GDCLASS(JobSkillLearnEntry, godot::Resource)

private:
	godot::String skill_id;
	int32_t learn_level = 1;
	godot::TypedArray<JobRequirementEntry> required_jobs;
	int32_t inherit_mode = JOB_INHERIT_SHARED;

protected:
	static void _bind_methods();

public:
	JobSkillLearnEntry() = default;
	~JobSkillLearnEntry() override = default;

	void set_skill_id(const godot::String &p_id);
	godot::String get_skill_id() const;

	void set_learn_level(int32_t p_level);
	int32_t get_learn_level() const;

	void set_required_jobs(const godot::TypedArray<JobRequirementEntry> &p_reqs);
	godot::TypedArray<JobRequirementEntry> get_required_jobs() const;

	void set_inherit_mode(int32_t p_mode);
	int32_t get_inherit_mode() const;
};

// 職業習得極意強化1件
class JobMasteryLearnEntry : public godot::Resource {
	GDCLASS(JobMasteryLearnEntry, godot::Resource)

private:
	godot::String mastery_id;
	int32_t learn_level = 1;
	godot::TypedArray<JobRequirementEntry> required_jobs;
	int32_t inherit_mode = JOB_INHERIT_SHARED;

protected:
	static void _bind_methods();

public:
	JobMasteryLearnEntry() = default;
	~JobMasteryLearnEntry() override = default;

	void set_mastery_id(const godot::String &p_id);
	godot::String get_mastery_id() const;

	void set_learn_level(int32_t p_level);
	int32_t get_learn_level() const;

	void set_required_jobs(const godot::TypedArray<JobRequirementEntry> &p_reqs);
	godot::TypedArray<JobRequirementEntry> get_required_jobs() const;

	void set_inherit_mode(int32_t p_mode);
	int32_t get_inherit_mode() const;
};

// 味方バトラーの初期所属職業1件
class BattlerInitialJobEntry : public godot::Resource {
	GDCLASS(BattlerInitialJobEntry, godot::Resource)

private:
	godot::String job_id;
	int32_t job_level = 1;
	bool is_active = false;

protected:
	static void _bind_methods();

public:
	BattlerInitialJobEntry() = default;
	~BattlerInitialJobEntry() override = default;

	void set_job_id(const godot::String &p_id);
	godot::String get_job_id() const;

	void set_job_level(int32_t p_level);
	int32_t get_job_level() const;

	void set_is_active(bool p_active);
	bool get_is_active() const;
};

// システム設定：クラスタグ最大割振数1件
class JobTagAllocationLimitEntry : public godot::Resource {
	GDCLASS(JobTagAllocationLimitEntry, godot::Resource)

private:
	godot::String class_tag;
	int32_t job_level_cap = 0;       // 0以下=制限なし
	int32_t max_allocated_jobs = 0;  // 0以下=制限なし

protected:
	static void _bind_methods();

public:
	JobTagAllocationLimitEntry() = default;
	~JobTagAllocationLimitEntry() override = default;

	void set_class_tag(const godot::String &p_tag);
	godot::String get_class_tag() const;

	void set_job_level_cap(int32_t p_cap);
	int32_t get_job_level_cap() const;

	void set_max_allocated_jobs(int32_t p_max);
	int32_t get_max_allocated_jobs() const;
};

// 職業1件分のデータ定義
class JobData : public godot::Resource {
	GDCLASS(JobData, godot::Resource)

private:
	// 基本情報
	godot::String job_id = "job_default";
	godot::String display_name = godot::String::utf8("新規職業");
	godot::String short_name;
	godot::String description;
	int32_t max_job_level = 99;
	godot::String class_tag; // 1つの文字列のみ
	bool allocation_only = false;
	bool always_unlocked = true;
	bool apply_stats_when_unequipped = false;

	// 能力値割合補正（0.0基準）
	double max_hp_rate = 0.0;
	double max_mp_rate = 0.0;
	double attack_rate = 0.0;
	double defense_rate = 0.0;
	double magic_attack_rate = 0.0;
	double magic_defense_rate = 0.0;
	double agility_rate = 0.0;
	double custom_stat_1_rate = 0.0;
	double custom_stat_2_rate = 0.0;
	double custom_stat_3_rate = 0.0;
	double custom_stat_4_rate = 0.0;
	double custom_stat_5_rate = 0.0;

	// 1Lvあたり能力値成長（小数点2桁まで）
	double max_hp_growth = 0.0;
	double max_mp_growth = 0.0;
	double attack_growth = 0.0;
	double defense_growth = 0.0;
	double magic_attack_growth = 0.0;
	double magic_defense_growth = 0.0;
	double agility_growth = 0.0;
	double custom_stat_1_growth = 0.0;
	double custom_stat_2_growth = 0.0;
	double custom_stat_3_growth = 0.0;
	double custom_stat_4_growth = 0.0;
	double custom_stat_5_growth = 0.0;

	// 固定値補正・スロット・タグ
	double hit_rate_bonus = 0.0;
	double evasion_rate_bonus = 0.0;
	double critical_rate_bonus = 0.0;
	double guard_rate_bonus = 0.0;
	int32_t max_item_slots_bonus = 0;
	godot::PackedStringArray skill_tags;
	godot::PackedStringArray equipment_tags;

	// 習得スキル・極意強化
	godot::TypedArray<JobSkillLearnEntry> learnable_skills;
	godot::PackedStringArray inherit_exclusive_skill_job_ids;
	godot::TypedArray<JobMasteryLearnEntry> learnable_masteries;
	godot::PackedStringArray learn_level_ref_job_ids;

	// 転職条件・必要経験値（職業ポイント制と共用）
	godot::TypedArray<JobRequirementEntry> required_jobs;
	godot::PackedStringArray allowed_ally_ids;
	int32_t base_job_exp = 10;
	int32_t job_exp_growth_flat = 5;

protected:
	static void _bind_methods();

public:
	JobData() = default;
	~JobData() override = default;

	void set_job_id(const godot::String &p_id);
	godot::String get_job_id() const;
	void set_display_name(const godot::String &p_name);
	godot::String get_display_name() const;
	void set_short_name(const godot::String &p_name);
	godot::String get_short_name() const;
	void set_description(const godot::String &p_desc);
	godot::String get_description() const;
	void set_max_job_level(int32_t p_lv);
	int32_t get_max_job_level() const;
	void set_class_tag(const godot::String &p_tag);
	godot::String get_class_tag() const;
	void set_allocation_only(bool p_v);
	bool get_allocation_only() const;
	void set_always_unlocked(bool p_v);
	bool get_always_unlocked() const;
	void set_apply_stats_when_unequipped(bool p_v);
	bool get_apply_stats_when_unequipped() const;

	// 能力値割合補正
	void set_max_hp_rate(double p_v); double get_max_hp_rate() const;
	void set_max_mp_rate(double p_v); double get_max_mp_rate() const;
	void set_attack_rate(double p_v); double get_attack_rate() const;
	void set_defense_rate(double p_v); double get_defense_rate() const;
	void set_magic_attack_rate(double p_v); double get_magic_attack_rate() const;
	void set_magic_defense_rate(double p_v); double get_magic_defense_rate() const;
	void set_agility_rate(double p_v); double get_agility_rate() const;
	void set_custom_stat_1_rate(double p_v); double get_custom_stat_1_rate() const;
	void set_custom_stat_2_rate(double p_v); double get_custom_stat_2_rate() const;
	void set_custom_stat_3_rate(double p_v); double get_custom_stat_3_rate() const;
	void set_custom_stat_4_rate(double p_v); double get_custom_stat_4_rate() const;
	void set_custom_stat_5_rate(double p_v); double get_custom_stat_5_rate() const;

	// 1Lvあたり能力値成長
	void set_max_hp_growth(double p_v); double get_max_hp_growth() const;
	void set_max_mp_growth(double p_v); double get_max_mp_growth() const;
	void set_attack_growth(double p_v); double get_attack_growth() const;
	void set_defense_growth(double p_v); double get_defense_growth() const;
	void set_magic_attack_growth(double p_v); double get_magic_attack_growth() const;
	void set_magic_defense_growth(double p_v); double get_magic_defense_growth() const;
	void set_agility_growth(double p_v); double get_agility_growth() const;
	void set_custom_stat_1_growth(double p_v); double get_custom_stat_1_growth() const;
	void set_custom_stat_2_growth(double p_v); double get_custom_stat_2_growth() const;
	void set_custom_stat_3_growth(double p_v); double get_custom_stat_3_growth() const;
	void set_custom_stat_4_growth(double p_v); double get_custom_stat_4_growth() const;
	void set_custom_stat_5_growth(double p_v); double get_custom_stat_5_growth() const;

	// 固定値補正・スロット・タグ
	void set_hit_rate_bonus(double p_v); double get_hit_rate_bonus() const;
	void set_evasion_rate_bonus(double p_v); double get_evasion_rate_bonus() const;
	void set_critical_rate_bonus(double p_v); double get_critical_rate_bonus() const;
	void set_guard_rate_bonus(double p_v); double get_guard_rate_bonus() const;
	void set_max_item_slots_bonus(int32_t p_v); int32_t get_max_item_slots_bonus() const;
	void set_skill_tags(const godot::PackedStringArray &p_tags); godot::PackedStringArray get_skill_tags() const;
	void set_equipment_tags(const godot::PackedStringArray &p_tags); godot::PackedStringArray get_equipment_tags() const;

	// 習得スキル・極意強化
	void set_learnable_skills(const godot::TypedArray<JobSkillLearnEntry> &p_entries);
	godot::TypedArray<JobSkillLearnEntry> get_learnable_skills() const;
	void set_inherit_exclusive_skill_job_ids(const godot::PackedStringArray &p_ids);
	godot::PackedStringArray get_inherit_exclusive_skill_job_ids() const;
	void set_learnable_masteries(const godot::TypedArray<JobMasteryLearnEntry> &p_entries);
	godot::TypedArray<JobMasteryLearnEntry> get_learnable_masteries() const;
	void set_learn_level_ref_job_ids(const godot::PackedStringArray &p_ids);
	godot::PackedStringArray get_learn_level_ref_job_ids() const;

	// 転職条件・必要経験値
	void set_required_jobs(const godot::TypedArray<JobRequirementEntry> &p_reqs);
	godot::TypedArray<JobRequirementEntry> get_required_jobs() const;
	void set_allowed_ally_ids(const godot::PackedStringArray &p_ids);
	godot::PackedStringArray get_allowed_ally_ids() const;
	void set_base_job_exp(int32_t p_v);
	int32_t get_base_job_exp() const;
	void set_job_exp_growth_flat(int32_t p_v);
	int32_t get_job_exp_growth_flat() const;

	// 計算ヘルパー
	int32_t get_required_exp_for_next_level(int32_t p_current_level) const;
	int32_t get_cumulative_exp_for_level(int32_t p_target_level) const;
	godot::Ref<StatModifierProfile> build_stat_modifier_profile(double p_growth_multiplier) const;
};

// 職業データベース
class JobDatabase : public godot::Resource {
	GDCLASS(JobDatabase, godot::Resource)

private:
	godot::TypedArray<JobData> jobs;

protected:
	static void _bind_methods();

public:
	JobDatabase() = default;
	~JobDatabase() override = default;

	void set_jobs(const godot::TypedArray<JobData> &p_jobs);
	godot::TypedArray<JobData> get_jobs() const;

	godot::Ref<JobData> get_job_by_id(const godot::String &p_id) const;
	godot::String get_job_display_name(const godot::String &p_id) const;
};

} // namespace hrpg

#endif // HRPG_JOB_DATABASE_H
