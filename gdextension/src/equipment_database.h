#ifndef HRPG_EQUIPMENT_DATABASE_H
#define HRPG_EQUIPMENT_DATABASE_H

#include <cstdint>

#include <godot_cpp/classes/ref.hpp>
#include <godot_cpp/classes/resource.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/packed_string_array.hpp>
#include <godot_cpp/variant/string.hpp>
#include <godot_cpp/variant/typed_array.hpp>

#include "stat_modifier_profile.h"

namespace hrpg {

// 装備カテゴリ（武器 / 防具）
enum EquipmentCategory : int32_t {
	EQUIPMENT_CATEGORY_WEAPON = 0,
	EQUIPMENT_CATEGORY_ARMOR = 1
};

// 装備スロット（装備箇所）1件分の定義
class EquipmentSlotData : public godot::Resource {
	GDCLASS(EquipmentSlotData, godot::Resource)

private:
	godot::String slot_id = "slot_default";
	godot::String display_name = godot::String::utf8("装備箇所");
	godot::String description;

protected:
	static void _bind_methods();

public:
	EquipmentSlotData() = default;
	~EquipmentSlotData() override = default;

	void set_slot_id(const godot::String &p_id);
	godot::String get_slot_id() const;

	void set_display_name(const godot::String &p_name);
	godot::String get_display_name() const;

	void set_description(const godot::String &p_desc);
	godot::String get_description() const;
};

// 全装備スロットを単一ファイル (resources/defaultgame/data/database/equipment_slot_database.tres) で管理するデータベース
class EquipmentSlotDatabase : public godot::Resource {
	GDCLASS(EquipmentSlotDatabase, godot::Resource)

private:
	godot::TypedArray<EquipmentSlotData> slots;

protected:
	static void _bind_methods();

public:
	EquipmentSlotDatabase() = default;
	~EquipmentSlotDatabase() override = default;

	void set_slots(const godot::TypedArray<EquipmentSlotData> &p_slots);
	godot::TypedArray<EquipmentSlotData> get_slots() const;

	godot::Ref<EquipmentSlotData> get_slot_by_id(const godot::String &p_slot_id) const;
};

// 装備品（武器・防具）1件分の定義。
// ステータス変化はスキル（パッシブ）・状態異常と同一の StatModifierProfile を共用する。
class EquipmentData : public godot::Resource {
	GDCLASS(EquipmentData, godot::Resource)

private:
	godot::String equipment_id = "equip_default";
	godot::String display_name = godot::String::utf8("新規装備");
	godot::String description;

	int32_t equipment_category = EQUIPMENT_CATEGORY_WEAPON; // 0: 武器, 1: 防具
	int32_t required_ep = 1;                                // 装備に必要なEP
	int32_t price = 100;                                    // ショップ標準価格 (G)
	int32_t sell_price = -1;                                // 売却価格 (-1以下=既存の標準売却価格計算を使用)
	int32_t max_possession_count = 0;                       // 最大所持数（0以下=システムDB側を参照）
	int32_t icon_set_id = -1;                               // アイコン設定ID (-1=未設定)
	int32_t icon_pattern_index = 0;                         // アイコンパターン番号 (0始まり)

	// 装備のアイテム使用設定
	godot::String use_item_skill_id;                        // アイテムとして使用するスキルID（アイテムカテゴリのみ・空欄=使用不可）
	int32_t transform_after_use_mode = 0;                   // 発動後に変化するか（0:なし(既定), 1:アイテム, 2:装備, 3:消滅）
	godot::String transform_after_use_id;                   // 変化先ID

	// 装備条件（汎用条件DBの condition_id を参照・空欄=条件なし）
	godot::String equip_condition_id;
	// 攻撃アニメーション（味方の通常攻撃用・アニメーションセットDB参照）
	godot::String attack_animation_set_id;

	// 装備可能箇所（複数設定可）＆ 同時装備禁止箇所（複数設定可：両手剣・両手杖等）
	godot::PackedStringArray equipable_slot_ids;
	godot::PackedStringArray blocked_slot_ids;

	// 装備時スキル習得（複数設定可）
	godot::PackedStringArray granted_skill_ids;

	// ステータス変化（パッシブ・状態異常と同一の StatModifierProfile 定義を共用）
	godot::Ref<StatModifierProfile> stat_changes;

protected:
	static void _bind_methods();

public:
	EquipmentData() = default;
	~EquipmentData() override = default;

	void set_equipment_id(const godot::String &p_id);
	godot::String get_equipment_id() const;

	void set_display_name(const godot::String &p_name);
	godot::String get_display_name() const;

	void set_description(const godot::String &p_desc);
	godot::String get_description() const;

	void set_equipment_category(int32_t p_category);
	int32_t get_equipment_category() const;

	void set_required_ep(int32_t p_ep);
	int32_t get_required_ep() const;

	void set_price(int32_t p_price);
	int32_t get_price() const;

	void set_sell_price(int32_t p_sell_price);
	int32_t get_sell_price() const;

	void set_use_item_skill_id(const godot::String &p_id);
	godot::String get_use_item_skill_id() const;

	void set_transform_after_use_mode(int32_t p_mode);
	int32_t get_transform_after_use_mode() const;

	void set_transform_after_use_id(const godot::String &p_id);
	godot::String get_transform_after_use_id() const;

	void set_max_possession_count(int32_t p_count);
	int32_t get_max_possession_count() const;

	void set_icon_set_id(int32_t p_id);
	int32_t get_icon_set_id() const;

	void set_icon_pattern_index(int32_t p_index);
	int32_t get_icon_pattern_index() const;

	void set_equip_condition_id(const godot::String &p_id);
	godot::String get_equip_condition_id() const;
	void set_attack_animation_set_id(const godot::String &p_id);
	godot::String get_attack_animation_set_id() const;

	void set_equipable_slot_ids(const godot::PackedStringArray &p_ids);
	godot::PackedStringArray get_equipable_slot_ids() const;

	void set_blocked_slot_ids(const godot::PackedStringArray &p_ids);
	godot::PackedStringArray get_blocked_slot_ids() const;

	void set_granted_skill_ids(const godot::PackedStringArray &p_ids);
	godot::PackedStringArray get_granted_skill_ids() const;

	void set_stat_changes(const godot::Ref<StatModifierProfile> &p_profile);
	godot::Ref<StatModifierProfile> get_stat_changes() const;
};

// 全装備を単一ファイル (resources/defaultgame/data/database/equipment_database.tres) で管理するデータベース
class EquipmentDatabase : public godot::Resource {
	GDCLASS(EquipmentDatabase, godot::Resource)

private:
	godot::TypedArray<EquipmentData> equipments;

protected:
	static void _bind_methods();

public:
	EquipmentDatabase() = default;
	~EquipmentDatabase() override = default;

	void set_equipments(const godot::TypedArray<EquipmentData> &p_equipments);
	godot::TypedArray<EquipmentData> get_equipments() const;

	godot::Ref<EquipmentData> get_equipment_by_id(const godot::String &p_equipment_id) const;
};

} // namespace hrpg

#endif // HRPG_EQUIPMENT_DATABASE_H
