#ifndef HRPG_EQUIPMENT_DATABASE_H
#define HRPG_EQUIPMENT_DATABASE_H

#include <cstdint>

#include <godot_cpp/classes/ref.hpp>
#include <godot_cpp/classes/resource.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/packed_string_array.hpp>
#include <godot_cpp/variant/string.hpp>
#include <godot_cpp/variant/typed_array.hpp>

#include "forged_equipment_database.h"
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

// 装備品（武器・防具）1件分の極意強化増減エントリ（極意強化DBを参照・複数設定可）
class EquipmentMasteryBonusEntry : public godot::Resource {
	GDCLASS(EquipmentMasteryBonusEntry, godot::Resource)

private:
	godot::String mastery_id;
	int32_t bonus_value = 0;

protected:
	static void _bind_methods();

public:
	EquipmentMasteryBonusEntry() = default;
	~EquipmentMasteryBonusEntry() override = default;

	void set_mastery_id(const godot::String &p_id);
	godot::String get_mastery_id() const;

	void set_bonus_value(int32_t p_value);
	int32_t get_bonus_value() const;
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
	int32_t mastery_cp_bonus = 0;                           // 旧形式互換用（単一整数・最大CP補正値）
	godot::TypedArray<EquipmentMasteryBonusEntry> mastery_bonuses; // 新形式：極意強化増減リスト（極意強化DB参照・複数設定可）
	int32_t price = 100;                                    // 購入価格 (G)
	int32_t sell_price = -1;                                // 売却価格 (G) (-1以下=既存の標準売却価格計算を使用)
	int32_t price_var_1 = 0;                                // 購入価格（変数1）
	int32_t price_var_2 = 0;                                // 購入価格（変数2）
	int32_t price_var_3 = 0;                                // 購入価格（変数3）
	int32_t price_item_1 = 0;                               // 購入価格（アイテム1）
	int32_t price_item_2 = 0;                               // 購入価格（アイテム2）
	int32_t price_item_3 = 0;                               // 購入価格（アイテム3）
	int32_t sell_price_var_1 = -1;                          // 売却価格（変数1）(-1以下=標準計算)
	int32_t sell_price_var_2 = -1;                          // 売却価格（変数2）(-1以下=標準計算)
	int32_t sell_price_var_3 = -1;                          // 売却価格（変数3）(-1以下=標準計算)
	int32_t sell_price_item_1 = -1;                         // 売却価格（アイテム1）(-1以下=標準計算)
	int32_t sell_price_item_2 = -1;                         // 売却価格（アイテム2）(-1以下=標準計算)
	int32_t sell_price_item_3 = -1;                         // 売却価格（アイテム3）(-1以下=標準計算)
	int32_t max_possession_count = 0;                       // 最大所持数（0以下=システムDB側を参照）
	godot::String max_possession_tag;                       // アイテム最大所持数タグ（空欄=タグ共有なし）
	int32_t icon_set_id = -1;                               // アイコン設定ID (-1=未設定)
	int32_t icon_pattern_index = 0;                         // アイコンパターン番号 (0始まり)

	// 装備のアイテム使用設定
	godot::String use_item_skill_id;                        // アイテムとして使用するスキルID（アイテムカテゴリのみ・空欄=使用不可）
	int32_t transform_after_use_mode = 0;                   // 発動後に変化するか（0:なし(既定), 1:アイテム, 2:装備, 3:消滅）
	godot::String transform_after_use_id;                   // 変化先ID

	// コモンイベント呼び出し設定（空欄＝未指定）
	godot::String map_common_event_id;
	godot::String battle_pre_common_event_id;
	godot::String battle_post_common_event_id;

	// 装備条件（汎用条件DBの condition_id を参照・空欄=条件なし）
	godot::String equip_condition_id;
	// 攻撃アニメーション（味方の通常攻撃用・アニメーションセットDB参照）
	godot::String attack_animation_set_id;

	// 装備可能箇所（複数設定可）＆ 同時装備禁止箇所（複数設定可：両手剣・両手杖等）
	godot::PackedStringArray equipable_slot_ids;
	godot::PackedStringArray blocked_slot_ids;

	// 装備時スキル習得（複数設定可）
	godot::PackedStringArray granted_skill_ids;

	// 装備時極意強化習得（複数設定可）
	godot::PackedStringArray granted_mastery_ids;

	// ステータス変化（パッシブ・状態異常と同一の StatModifierProfile 定義を共用）
	godot::Ref<StatModifierProfile> stat_changes;

	// --- 錬成装備設定 ---
	bool is_forged_equipment = false;
	bool reset_on_new_game_plus = false; // 周回時初期化（デフォルトOFF・錬成装備は常に引き継ぎ）
	double forged_level_max_hp = 0.0;
	double forged_level_max_mp = 0.0;
	double forged_level_attack = 0.0;
	double forged_level_defense = 0.0;
	double forged_level_magic_attack = 0.0;
	double forged_level_magic_defense = 0.0;
	double forged_level_agility = 0.0;
	double forged_level_custom_stat_1 = 0.0;
	double forged_level_custom_stat_2 = 0.0;
	double forged_level_custom_stat_3 = 0.0;
	double forged_level_custom_stat_4 = 0.0;
	double forged_level_custom_stat_5 = 0.0;
	double forged_price_level_growth = 0.0;
	double forged_sell_price_level_growth = 0.0;
	double forged_ep_level_growth = 0.0;
	godot::TypedArray<ForgedEquipmentAffixSlot> forged_affix_slots; // 最大6スロット
	godot::String reforge_item_id;
	int32_t reforge_item_base_count = 1;
	double reforge_item_level_multiplier = 1.0;
	godot::String salvage_item_id;
	int32_t salvage_item_base_count = 1;
	double salvage_item_level_multiplier = 1.0;

	// --- ランタイム個体スナップショット用 ---
	godot::String forged_instance_id;
	int32_t forged_level = 0;
	godot::TypedArray<StatModifierProfile> extra_stat_profiles;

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

	void set_mastery_cp_bonus(int32_t p_bonus);
	int32_t get_mastery_cp_bonus() const;

	void set_mastery_bonuses(const godot::TypedArray<EquipmentMasteryBonusEntry> &p_entries);
	godot::TypedArray<EquipmentMasteryBonusEntry> get_mastery_bonuses() const;

	void set_price(int32_t p_price);
	int32_t get_price() const;

	void set_sell_price(int32_t p_sell_price);
	int32_t get_sell_price() const;

	void set_price_var_1(int32_t p_price);
	int32_t get_price_var_1() const;
	void set_price_var_2(int32_t p_price);
	int32_t get_price_var_2() const;
	void set_price_var_3(int32_t p_price);
	int32_t get_price_var_3() const;
	void set_price_item_1(int32_t p_price);
	int32_t get_price_item_1() const;
	void set_price_item_2(int32_t p_price);
	int32_t get_price_item_2() const;
	void set_price_item_3(int32_t p_price);
	int32_t get_price_item_3() const;
	void set_sell_price_var_1(int32_t p_price);
	int32_t get_sell_price_var_1() const;
	void set_sell_price_var_2(int32_t p_price);
	int32_t get_sell_price_var_2() const;
	void set_sell_price_var_3(int32_t p_price);
	int32_t get_sell_price_var_3() const;
	void set_sell_price_item_1(int32_t p_price);
	int32_t get_sell_price_item_1() const;
	void set_sell_price_item_2(int32_t p_price);
	int32_t get_sell_price_item_2() const;
	void set_sell_price_item_3(int32_t p_price);
	int32_t get_sell_price_item_3() const;
	int32_t get_price_for_currency(const godot::String &p_currency_type) const;
	int32_t get_sell_price_for_currency(const godot::String &p_currency_type) const;

	void set_use_item_skill_id(const godot::String &p_id);
	godot::String get_use_item_skill_id() const;

	void set_transform_after_use_mode(int32_t p_mode);
	int32_t get_transform_after_use_mode() const;

	void set_transform_after_use_id(const godot::String &p_id);
	godot::String get_transform_after_use_id() const;

	void set_map_common_event_id(const godot::String &p_id);
	godot::String get_map_common_event_id() const;
	void set_battle_pre_common_event_id(const godot::String &p_id);
	godot::String get_battle_pre_common_event_id() const;
	void set_battle_post_common_event_id(const godot::String &p_id);
	godot::String get_battle_post_common_event_id() const;

	void set_max_possession_count(int32_t p_count);
	int32_t get_max_possession_count() const;

	void set_max_possession_tag(const godot::String &p_tag);
	godot::String get_max_possession_tag() const;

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

	void set_granted_mastery_ids(const godot::PackedStringArray &p_ids);
	godot::PackedStringArray get_granted_mastery_ids() const;

	void set_stat_changes(const godot::Ref<StatModifierProfile> &p_profile);
	godot::Ref<StatModifierProfile> get_stat_changes() const;

	// --- 錬成装備プロパティ ---
	void set_is_forged_equipment(bool p_v); bool get_is_forged_equipment() const;
	void set_reset_on_new_game_plus(bool p_v); bool get_reset_on_new_game_plus() const;
	void set_forged_level_max_hp(double p_v); double get_forged_level_max_hp() const;
	void set_forged_level_max_mp(double p_v); double get_forged_level_max_mp() const;
	void set_forged_level_attack(double p_v); double get_forged_level_attack() const;
	void set_forged_level_defense(double p_v); double get_forged_level_defense() const;
	void set_forged_level_magic_attack(double p_v); double get_forged_level_magic_attack() const;
	void set_forged_level_magic_defense(double p_v); double get_forged_level_magic_defense() const;
	void set_forged_level_agility(double p_v); double get_forged_level_agility() const;
	void set_forged_level_custom_stat_1(double p_v); double get_forged_level_custom_stat_1() const;
	void set_forged_level_custom_stat_2(double p_v); double get_forged_level_custom_stat_2() const;
	void set_forged_level_custom_stat_3(double p_v); double get_forged_level_custom_stat_3() const;
	void set_forged_level_custom_stat_4(double p_v); double get_forged_level_custom_stat_4() const;
	void set_forged_level_custom_stat_5(double p_v); double get_forged_level_custom_stat_5() const;
	void set_forged_price_level_growth(double p_v); double get_forged_price_level_growth() const;
	void set_forged_sell_price_level_growth(double p_v); double get_forged_sell_price_level_growth() const;
	void set_forged_ep_level_growth(double p_v); double get_forged_ep_level_growth() const;
	void set_forged_affix_slots(const godot::TypedArray<ForgedEquipmentAffixSlot> &p_slots);
	godot::TypedArray<ForgedEquipmentAffixSlot> get_forged_affix_slots() const;
	void set_reforge_item_id(const godot::String &p_id); godot::String get_reforge_item_id() const;
	void set_reforge_item_base_count(int32_t p_v); int32_t get_reforge_item_base_count() const;
	void set_reforge_item_level_multiplier(double p_v); double get_reforge_item_level_multiplier() const;
	void set_salvage_item_id(const godot::String &p_id); godot::String get_salvage_item_id() const;
	void set_salvage_item_base_count(int32_t p_v); int32_t get_salvage_item_base_count() const;
	void set_salvage_item_level_multiplier(double p_v); double get_salvage_item_level_multiplier() const;

	// --- ランタイム個体スナップショット用 ---
	void set_forged_instance_id(const godot::String &p_id); godot::String get_forged_instance_id() const;
	void set_forged_level(int32_t p_lv); int32_t get_forged_level() const;
	void set_extra_stat_profiles(const godot::TypedArray<StatModifierProfile> &p_profiles);
	godot::TypedArray<StatModifierProfile> get_extra_stat_profiles() const;

	// --- 錬成装備計算ヘルパー ---
	int32_t calculate_forged_price(int32_t p_level) const;
	int32_t calculate_forged_sell_price(int32_t p_level) const;
	int32_t calculate_forged_ep(int32_t p_level) const;
	int32_t calculate_reforge_item_count(int32_t p_level) const;
	int32_t calculate_salvage_item_count(int32_t p_level) const;
	godot::Ref<StatModifierProfile> build_forged_level_stat_profile(int32_t p_level) const;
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
