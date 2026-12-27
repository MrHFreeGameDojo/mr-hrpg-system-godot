#ifndef HRPG_STATUS_EFFECT_DATABASE_H
#define HRPG_STATUS_EFFECT_DATABASE_H

#include <cstdint>

#include <godot_cpp/classes/ref.hpp>
#include <godot_cpp/classes/resource.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/packed_string_array.hpp>
#include <godot_cpp/variant/string.hpp>
#include <godot_cpp/variant/typed_array.hpp>

#include "battle_types.h"
#include "jammer_entry.h"
#include "stat_modifier_profile.h"
#include "status_effect_value_assign_entry.h"
#include "status_inflict_entry.h"
#include "status_overlap_entry.h"

namespace hrpg {

// 状態異常（バフ・デバフ含む）の1件分の定義。
// ステータス変化は将来の装備などとも共通化できる StatModifierProfile タブで管理する。
class StatusEffectData : public godot::Resource {
	GDCLASS(StatusEffectData, godot::Resource)

private:
	godot::String status_id = "status_default";
	godot::String display_name = godot::String::utf8("状態異常");
	godot::String description;
	godot::String shared_target_status_id; // 付与先状態異常共有（空欄=自分自身を付与）
	bool is_debuff = false;
	bool is_hidden = false;
	bool popup_enabled = true;
	godot::String popup_display_name;
	int32_t effect_priority = 0;
	int32_t icon_set_id = -1;
	int32_t icon_pattern_index = 0;

	// 持続ターン（最低/最大分離 + 永久持続フラグ + ターン計算方式/加算上限）
	int32_t min_duration = 3;
	int32_t max_duration = 3;
	bool is_permanent = false; // true: 基本永久持続（付与側でduration_override>=1指定時は有限持続）
	int32_t duration_calc_mode = STATUS_DURATION_OVERWRITE;
	int32_t duration_add_max = 99; // 0以下指定時は99扱い、最大99
	int32_t end_timing = STATUS_END_TIMING_AFTER_ACTION; // 終了タイミング（デフォルト=自分の行動が終わった時）

	// 文章設定（%1=対象名, %2=状態名）
	godot::String apply_message_ally;
	godot::String apply_message_enemy;
	godot::String persist_message;
	godot::String remove_message_ally;
	godot::String remove_message_enemy;

	// 即死状態 (0:即死でない, 1:全滅状態, 2:HPを0にして戦闘不能)
	int32_t instant_death_mode = INSTANT_DEATH_NONE;

	// 行動制限 (0:なし, 1:敵攻撃, 2:敵味方攻撃, 3:味方攻撃, 4:自分攻撃, 5:行動不能) と確率
	int32_t action_restriction = ACTION_RESTRICTION_NONE;
	double action_restriction_chance = 1.0;
	int32_t auto_battle_priority_bonus = 0;

	// 状態耐性の属性耐性乗算（複数設定可）＆ 状態付与率の属性威力増加率参照（別項目で複数設定可）
	godot::PackedStringArray resist_element_ids;
	godot::PackedStringArray power_bonus_element_ids;
	bool refer_element_power_bonus = false; // 旧互換用（power_bonus_element_ids が空のときのみフォールバック参照）

	// 状態異常の重複時に変化または解除する設定（複数設定可）
	godot::TypedArray<StatusOverlapEntry> overlap_rules;

	// 解除タイミング
	double remove_on_physical_damage_chance = 0.0;
	double remove_on_magic_damage_chance = 0.0;
	double remove_on_other_damage_chance = 0.0;
	double remove_on_physical_evade_chance = 0.0;
	double remove_on_magic_evade_chance = 0.0;
	double remove_on_other_evade_chance = 0.0;
	double remove_on_evade_chance = 0.0; // 旧互換用（非表示）
	double remove_on_deal_damage_chance = 0.0;
	double remove_on_guard_chance = 0.0;
	bool remove_on_map_move = false;
	bool remove_on_battle_end = false;
	bool remove_on_death = true;

	// 付与時オプション（ATB初期化・シールド減少無効・状態効果量代入（複数）・同時付与状態）
	bool reset_atb_on_apply = false;
	bool disable_shield_reduction = false;
	godot::TypedArray<StatusEffectValueAssignEntry> effect_value_assignments;
	// 旧単一指定互換（非表示・effect_value_assignments が空のときフォールバック参照）
	int32_t effect_value_source_stat = DEP_STAT_NONE;
	double effect_value_source_rate = 0.0;
	int32_t effect_value_target_stat = DEP_STAT_NONE;
	godot::TypedArray<StatusInflictEntry> simultaneous_status_inflicts;

	// 戦闘不能時自動蘇生（固定値 + 最大HP割合 + レベル倍率、発動時にこの状態を解除）
	bool auto_revive_enabled = false;
	int32_t auto_revive_hp_flat = 0;
	double auto_revive_hp_rate = 0.0;
	double auto_revive_hp_level_rate = 0.0;

	// 状態解除時付与状態（手動解除 / 自動解除）
	godot::TypedArray<StatusInflictEntry> on_manual_remove_status_inflicts;
	godot::TypedArray<StatusInflictEntry> on_auto_remove_status_inflicts;

	// ステータス変化タブ（将来の装備アイテム等と同一の StatModifierProfile 構造を共有）
	godot::Ref<StatModifierProfile> stat_changes;

	// ジャマー設定リスト（複数登録可）
	godot::TypedArray<JammerEntry> jammers;

protected:
	static void _bind_methods();

public:
	StatusEffectData() = default;
	~StatusEffectData() override = default;

	void set_status_id(const godot::String &p_id);
	godot::String get_status_id() const;

	void set_display_name(const godot::String &p_name);
	godot::String get_display_name() const;

	void set_description(const godot::String &p_desc);
	godot::String get_description() const;

	void set_shared_target_status_id(const godot::String &p_id);
	godot::String get_shared_target_status_id() const;

	// 旧 default_duration 互換（min_duration / max_duration へマップ）
	void set_default_duration(int32_t p_turns);
	int32_t get_default_duration() const;

	void set_min_duration(int32_t p_turns);
	int32_t get_min_duration() const;

	void set_max_duration(int32_t p_turns);
	int32_t get_max_duration() const;

	void set_is_permanent(bool p_v);
	bool get_is_permanent() const;

	void set_duration_calc_mode(int32_t p_mode);
	int32_t get_duration_calc_mode() const;

	void set_duration_add_max(int32_t p_max);
	int32_t get_duration_add_max() const;
	int32_t get_effective_duration_add_max() const;

	void set_end_timing(int32_t p_timing);
	int32_t get_end_timing() const;

	void set_is_debuff(bool p_is_debuff);
	bool get_is_debuff() const;

	void set_is_hidden(bool p_v);
	bool get_is_hidden() const;

	void set_popup_enabled(bool p_v);
	bool get_popup_enabled() const;

	void set_popup_display_name(const godot::String &p_name);
	godot::String get_popup_display_name() const;

	void set_effect_priority(int32_t p_priority);
	int32_t get_effect_priority() const;

	void set_icon_set_id(int32_t p_id);
	int32_t get_icon_set_id() const;

	void set_icon_pattern_index(int32_t p_index);
	int32_t get_icon_pattern_index() const;

	// 文章
	void set_apply_message_ally(const godot::String &p_msg);
	godot::String get_apply_message_ally() const;
	void set_apply_message_enemy(const godot::String &p_msg);
	godot::String get_apply_message_enemy() const;
	void set_persist_message(const godot::String &p_msg);
	godot::String get_persist_message() const;
	void set_remove_message_ally(const godot::String &p_msg);
	godot::String get_remove_message_ally() const;
	void set_remove_message_enemy(const godot::String &p_msg);
	godot::String get_remove_message_enemy() const;

	// 即死・行動制限
	void set_instant_death_mode(int32_t p_mode);
	int32_t get_instant_death_mode() const;
	void set_action_restriction(int32_t p_mode);
	int32_t get_action_restriction() const;
	void set_action_restriction_chance(double p_chance);
	double get_action_restriction_chance() const;
	void set_auto_battle_priority_bonus(int32_t p_bonus);
	int32_t get_auto_battle_priority_bonus() const;

	// 属性連動
	void set_resist_element_ids(const godot::PackedStringArray &p_ids);
	godot::PackedStringArray get_resist_element_ids() const;
	void set_power_bonus_element_ids(const godot::PackedStringArray &p_ids);
	godot::PackedStringArray get_power_bonus_element_ids() const;
	void set_refer_element_power_bonus(bool p_v);
	bool get_refer_element_power_bonus() const;

	// 重複時の変化・解除設定
	void set_overlap_rules(const godot::TypedArray<StatusOverlapEntry> &p_entries);
	godot::TypedArray<StatusOverlapEntry> get_overlap_rules() const;

	// 解除タイミング
	void set_remove_on_physical_damage_chance(double p_v);
	double get_remove_on_physical_damage_chance() const;
	void set_remove_on_magic_damage_chance(double p_v);
	double get_remove_on_magic_damage_chance() const;
	void set_remove_on_other_damage_chance(double p_v);
	double get_remove_on_other_damage_chance() const;
	void set_remove_on_physical_evade_chance(double p_v);
	double get_remove_on_physical_evade_chance() const;
	void set_remove_on_magic_evade_chance(double p_v);
	double get_remove_on_magic_evade_chance() const;
	void set_remove_on_other_evade_chance(double p_v);
	double get_remove_on_other_evade_chance() const;
	void set_remove_on_evade_chance(double p_v);
	double get_remove_on_evade_chance() const;
	void set_remove_on_deal_damage_chance(double p_v);
	double get_remove_on_deal_damage_chance() const;
	void set_remove_on_guard_chance(double p_v);
	double get_remove_on_guard_chance() const;
	void set_remove_on_map_move(bool p_v);
	bool get_remove_on_map_move() const;
	void set_remove_on_battle_end(bool p_v);
	bool get_remove_on_battle_end() const;
	void set_remove_on_death(bool p_v);
	bool get_remove_on_death() const;

	// 付与時オプション
	void set_reset_atb_on_apply(bool p_v);
	bool get_reset_atb_on_apply() const;
	void set_disable_shield_reduction(bool p_v);
	bool get_disable_shield_reduction() const;
	void set_effect_value_assignments(const godot::TypedArray<StatusEffectValueAssignEntry> &p_entries);
	godot::TypedArray<StatusEffectValueAssignEntry> get_effect_value_assignments() const;
	godot::TypedArray<StatusEffectValueAssignEntry> get_effective_effect_value_assignments() const;
	void set_effect_value_source_stat(int32_t p_stat);
	int32_t get_effect_value_source_stat() const;
	void set_effect_value_source_rate(double p_rate);
	double get_effect_value_source_rate() const;
	void set_effect_value_target_stat(int32_t p_stat);
	int32_t get_effect_value_target_stat() const;
	void set_simultaneous_status_inflicts(const godot::TypedArray<StatusInflictEntry> &p_entries);
	godot::TypedArray<StatusInflictEntry> get_simultaneous_status_inflicts() const;

	// 自動蘇生
	void set_auto_revive_enabled(bool p_v);
	bool get_auto_revive_enabled() const;
	void set_auto_revive_hp_flat(int32_t p_v);
	int32_t get_auto_revive_hp_flat() const;
	void set_auto_revive_hp_rate(double p_v);
	double get_auto_revive_hp_rate() const;
	void set_auto_revive_hp_level_rate(double p_v);
	double get_auto_revive_hp_level_rate() const;

	// 解除時付与状態
	void set_on_manual_remove_status_inflicts(const godot::TypedArray<StatusInflictEntry> &p_entries);
	godot::TypedArray<StatusInflictEntry> get_on_manual_remove_status_inflicts() const;
	void set_on_auto_remove_status_inflicts(const godot::TypedArray<StatusInflictEntry> &p_entries);
	godot::TypedArray<StatusInflictEntry> get_on_auto_remove_status_inflicts() const;

	void set_stat_changes(const godot::Ref<StatModifierProfile> &p_profile);
	godot::Ref<StatModifierProfile> get_stat_changes() const;

	void set_jammers(const godot::TypedArray<JammerEntry> &p_entries);
	godot::TypedArray<JammerEntry> get_jammers() const;
};

// 全状態異常を単一ファイル (resources/defaultgame/data/database/status_effect_database.tres) で管理するデータベース Resource
class StatusEffectDatabase : public godot::Resource {
	GDCLASS(StatusEffectDatabase, godot::Resource)

private:
	godot::TypedArray<StatusEffectData> status_effects;

protected:
	static void _bind_methods();

public:
	StatusEffectDatabase() = default;
	~StatusEffectDatabase() override = default;

	void set_status_effects(const godot::TypedArray<StatusEffectData> &p_effects);
	godot::TypedArray<StatusEffectData> get_status_effects() const;

	godot::Ref<StatusEffectData> get_status_effect_by_id(const godot::String &p_status_id) const;

	// 付与先状態異常共有チェーンを循環参照ガード付きで解決する（未設定・無効・循環時は自分自身を返す）
	godot::String resolve_shared_target_status_id(const godot::String &p_status_id) const;
	godot::Ref<StatusEffectData> resolve_shared_target_status(const godot::String &p_status_id) const;
};

} // namespace hrpg

#endif // HRPG_STATUS_EFFECT_DATABASE_H
