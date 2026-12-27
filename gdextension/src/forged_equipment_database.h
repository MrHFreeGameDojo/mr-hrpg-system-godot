#ifndef HRPG_FORGED_EQUIPMENT_DATABASE_H
#define HRPG_FORGED_EQUIPMENT_DATABASE_H

#include <cstdint>

#include <godot_cpp/classes/ref.hpp>
#include <godot_cpp/classes/resource.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/string.hpp>
#include <godot_cpp/variant/typed_array.hpp>

#include "stat_modifier_profile.h"

namespace hrpg {

// 錬成装備追加効果の参照種別
enum ForgedAffixSourceKind : int32_t {
	FORGED_AFFIX_SOURCE_EFFECT = 0, // 錬成装備効果DB
	FORGED_AFFIX_SOURCE_SKILL = 1,  // スキルDB（使用スキル・パッシブのみ）
};

// 錬成装備追加効果候補（および付与済み1件）
class ForgedEquipmentAffixCandidate : public godot::Resource {
	GDCLASS(ForgedEquipmentAffixCandidate, godot::Resource)

private:
	int32_t source_kind = FORGED_AFFIX_SOURCE_EFFECT;
	godot::String source_id;
	int32_t priority = 1;

protected:
	static void _bind_methods();

public:
	ForgedEquipmentAffixCandidate() = default;
	~ForgedEquipmentAffixCandidate() override = default;

	void set_source_kind(int32_t p_kind);
	int32_t get_source_kind() const;

	void set_source_id(const godot::String &p_id);
	godot::String get_source_id() const;

	void set_priority(int32_t p_priority);
	int32_t get_priority() const;

	godot::Dictionary to_save_dict() const;
	static godot::Ref<ForgedEquipmentAffixCandidate> from_save_dict(const godot::Dictionary &p_dict);
};

// 錬成装備追加効果スロット（最大6スロット中の1スロット）
class ForgedEquipmentAffixSlot : public godot::Resource {
	GDCLASS(ForgedEquipmentAffixSlot, godot::Resource)

private:
	godot::TypedArray<ForgedEquipmentAffixCandidate> candidates;

protected:
	static void _bind_methods();

public:
	ForgedEquipmentAffixSlot() = default;
	~ForgedEquipmentAffixSlot() override = default;

	void set_candidates(const godot::TypedArray<ForgedEquipmentAffixCandidate> &p_candidates);
	godot::TypedArray<ForgedEquipmentAffixCandidate> get_candidates() const;
};

// 錬成装備効果DB 1件分の定義
class ForgedEquipmentEffectData : public godot::Resource {
	GDCLASS(ForgedEquipmentEffectData, godot::Resource)

private:
	godot::String effect_id = "forged_eff_default";
	godot::String display_name = godot::String::utf8("新規錬成効果");
	godot::String name_affix;          // 装備名付与名詞
	godot::String detail_description;  // 詳細説明文追加効果説明文

	// 装備レベル依存能力値（小数点2桁まで設定可）
	double level_max_hp = 0.0;
	double level_max_mp = 0.0;
	double level_attack = 0.0;
	double level_defense = 0.0;
	double level_magic_attack = 0.0;
	double level_magic_defense = 0.0;
	double level_agility = 0.0;
	double level_custom_stat_1 = 0.0;
	double level_custom_stat_2 = 0.0;
	double level_custom_stat_3 = 0.0;
	double level_custom_stat_4 = 0.0;
	double level_custom_stat_5 = 0.0;

	// その他パラメータ（既存の「ステータス変化」定義を完全流用）
	godot::Ref<StatModifierProfile> stat_changes;

protected:
	static void _bind_methods();

public:
	ForgedEquipmentEffectData() = default;
	~ForgedEquipmentEffectData() override = default;

	void set_effect_id(const godot::String &p_id);
	godot::String get_effect_id() const;

	void set_display_name(const godot::String &p_name);
	godot::String get_display_name() const;

	void set_name_affix(const godot::String &p_affix);
	godot::String get_name_affix() const;

	void set_detail_description(const godot::String &p_desc);
	godot::String get_detail_description() const;

	void set_level_max_hp(double p_v); double get_level_max_hp() const;
	void set_level_max_mp(double p_v); double get_level_max_mp() const;
	void set_level_attack(double p_v); double get_level_attack() const;
	void set_level_defense(double p_v); double get_level_defense() const;
	void set_level_magic_attack(double p_v); double get_level_magic_attack() const;
	void set_level_magic_defense(double p_v); double get_level_magic_defense() const;
	void set_level_agility(double p_v); double get_level_agility() const;
	void set_level_custom_stat_1(double p_v); double get_level_custom_stat_1() const;
	void set_level_custom_stat_2(double p_v); double get_level_custom_stat_2() const;
	void set_level_custom_stat_3(double p_v); double get_level_custom_stat_3() const;
	void set_level_custom_stat_4(double p_v); double get_level_custom_stat_4() const;
	void set_level_custom_stat_5(double p_v); double get_level_custom_stat_5() const;

	void set_stat_changes(const godot::Ref<StatModifierProfile> &p_profile);
	godot::Ref<StatModifierProfile> get_stat_changes() const;

	// 指定装備レベル分のレベル依存能力値フラット補正プロファイルを生成
	godot::Ref<StatModifierProfile> build_level_stat_profile(int32_t p_equip_level) const;
};

// 錬成装備効果データベース
class ForgedEquipmentEffectDatabase : public godot::Resource {
	GDCLASS(ForgedEquipmentEffectDatabase, godot::Resource)

private:
	godot::TypedArray<ForgedEquipmentEffectData> effects;

protected:
	static void _bind_methods();

public:
	ForgedEquipmentEffectDatabase() = default;
	~ForgedEquipmentEffectDatabase() override = default;

	void set_effects(const godot::TypedArray<ForgedEquipmentEffectData> &p_effects);
	godot::TypedArray<ForgedEquipmentEffectData> get_effects() const;

	godot::Ref<ForgedEquipmentEffectData> get_effect_by_id(const godot::String &p_id) const;
	godot::String get_effect_display_name(const godot::String &p_id) const;
};

// 錬成装備の個体データ1件
class ForgedEquipmentInstance : public godot::Resource {
	GDCLASS(ForgedEquipmentInstance, godot::Resource)

private:
	godot::String instance_id;
	godot::String base_equipment_id;
	int32_t equip_level = 0; // 0..999
	godot::TypedArray<ForgedEquipmentAffixCandidate> affixes; // 最大6個

protected:
	static void _bind_methods();

public:
	static constexpr int32_t MAX_AFFIX_SLOTS = 6;
	static constexpr int32_t MIN_EQUIP_LEVEL = 0;
	static constexpr int32_t MAX_EQUIP_LEVEL = 999;

	ForgedEquipmentInstance() = default;
	~ForgedEquipmentInstance() override = default;

	void set_instance_id(const godot::String &p_id);
	godot::String get_instance_id() const;

	void set_base_equipment_id(const godot::String &p_id);
	godot::String get_base_equipment_id() const;

	void set_equip_level(int32_t p_level);
	int32_t get_equip_level() const;

	void set_affixes(const godot::TypedArray<ForgedEquipmentAffixCandidate> &p_affixes);
	godot::TypedArray<ForgedEquipmentAffixCandidate> get_affixes() const;

	godot::Dictionary to_save_dict() const;
	static godot::Ref<ForgedEquipmentInstance> from_save_dict(const godot::Dictionary &p_dict);
};

} // namespace hrpg

#endif // HRPG_FORGED_EQUIPMENT_DATABASE_H
