#ifndef HRPG_STAT_MODIFIER_PROFILE_H
#define HRPG_STAT_MODIFIER_PROFILE_H

#include <cstdint>

#include <godot_cpp/classes/resource.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_string_array.hpp>
#include <godot_cpp/variant/string.hpp>
#include <godot_cpp/variant/typed_array.hpp>

#include "stat_dependent_modifier_entry.h"
#include "status_inflict_entry.h"

namespace hrpg {

// 状態異常・将来の装備・パッシブスキルなどで共通利用する「ステータス変化」コンテナ Resource。
// Godot Inspector 上で整理されたグループとして編集でき、BattlerState 側で複数プロファイルを統一合算する。
class StatModifierProfile : public godot::Resource {
	GDCLASS(StatModifierProfile, godot::Resource)

private:
	// --- 割合指定（小数点: 0.0=変化なし, +0.2=+20%, -0.3=-30%） ---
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
	double hit_rate_ratio = 0.0;
	double guard_rate_ratio = 0.0;

	// --- 固定値指定 ---
	int32_t max_hp_flat = 0;
	int32_t max_mp_flat = 0;
	int32_t attack_flat = 0;
	int32_t defense_flat = 0;
	int32_t magic_attack_flat = 0;
	int32_t magic_defense_flat = 0;
	int32_t agility_flat = 0;
	int32_t custom_stat_1_flat = 0;
	int32_t custom_stat_2_flat = 0;
	int32_t custom_stat_3_flat = 0;
	int32_t custom_stat_4_flat = 0;
	int32_t custom_stat_5_flat = 0;
	double hit_rate_flat = 0.0;
	double evasion_rate_flat = 0.0;
	double critical_rate_flat = 0.0;
	double guard_rate_flat = 0.0;

	// --- 与ダメージ・回復・コスト・チャージ・狙われ度 ---
	double physical_damage_bonus_rate = 0.0;
	double magic_damage_bonus_rate = 0.0;
	double heal_bonus_rate = 0.0;
	double item_effect_bonus_rate = 0.0;
	double hp_cost_reduction_rate = 0.0;
	double mp_cost_reduction_rate = 0.0;
	double tp_cost_reduction_rate = 0.0;
	godot::PackedStringArray cost_reduction_tags; // HP/MP/TP減少率で共用（空欄=全スキル対象）
	double tp_charge_bonus_rate = 0.0;
	double target_rate_bonus = 0.0;

	// --- 行動優先度 & 行動回数追加 & スキル種別発動回数増加 ---
	int32_t action_priority = 0;
	double extra_action_chance = 0.0;      // 追加行動が発生する確率 (0.0～1.0)
	int32_t extra_action_roll_count = 0;   // 確率判定を行う回数
	int32_t extra_action_guaranteed = 0;   // 確定で増加する行動回数
	int32_t skill_type_1_extra_activations = 0;
	int32_t skill_type_2_extra_activations = 0;
	int32_t skill_type_3_extra_activations = 0;

	// --- 被ダメージ軽減・クリティカル無効・状態異常ターン増減 ---
	double physical_damage_reduction_rate = 0.0;
	double magic_damage_reduction_rate = 0.0;
	double critical_nullify_rate = 0.0;
	int32_t inflict_status_turn_bonus = 0;
	int32_t receive_status_turn_reduction = 0;

	// --- 反射・武器依存無視 ---
	double physical_damage_reflect_rate = 0.0;
	double magic_damage_reflect_rate = 0.0;
	bool ignore_weapon_evasion = false;
	bool ignore_weapon_guard = false;
	double physical_skill_reflect_rate = 0.0;
	double magic_skill_reflect_rate = 0.0;

	// --- 複数設定可能な属性耐性・属性威力・状態異常耐性 (Dictionary: id -> double) ---
	godot::Dictionary element_resistances;
	godot::Dictionary element_power_bonuses;
	godot::Dictionary status_resistances;
	// 属性弱点影響減少率（弱点時のみ影響を減少、マイナスで増加、耐性時は変化なし）
	double element_weakness_reduction_rate = 0.0;

	// --- スキルタグ & 報酬倍率 & 盗む補正 ---
	godot::PackedStringArray skill_tags;
	double exp_gain_bonus_rate = 0.0;
	double gold_gain_bonus_rate = 0.0;
	double drop_rate_bonus_rate = 0.0; // ドロップ率増加率（0.0基準 / -0.5=半減, 1.0=2倍）
	int32_t steal_bonus_count = 0; // 盗むスキル追加個数（追加分だけ盗み・ドロップ獲得個数が増加）
	double steal_bonus_rate = 0.0; // 盗むスキル追加率（盗む確率補正へ加算）

	// --- HP / MP / TP 自動回復率（プラス=回復、マイナス=ダメージ/減少、属性耐性で軽減） ---
	int32_t hp_regen_flat = 0;
	double hp_regen_max_hp_rate = 0.0;
	double hp_regen_level_rate = 0.0;
	godot::String hp_regen_element_id;
	int32_t hp_regen_absorb_mode = 0; // 0=0で止める, 1=±を反転させる
	int32_t mp_regen_flat = 0;
	double mp_regen_max_mp_rate = 0.0;
	double mp_regen_level_rate = 0.0;
	godot::String mp_regen_element_id;
	int32_t mp_regen_absorb_mode = 0;
	double tp_regen_flat = 0.0;
	double tp_regen_max_tp_rate = 0.0;
	double tp_regen_level_rate = 0.0;
	godot::String tp_regen_element_id;
	int32_t tp_regen_absorb_mode = 0;

	// --- 被弾時 HP / MP / TP 回復（プラス=回復、マイナス=ダメージ、属性耐性連動） ---
	int32_t on_hit_hp_flat = 0;
	double on_hit_hp_max_hp_rate = 0.0;
	double on_hit_hp_level_rate = 0.0;
	godot::String on_hit_hp_element_id;
	int32_t on_hit_hp_absorb_mode = 0;
	int32_t on_hit_mp_flat = 0;
	double on_hit_mp_max_mp_rate = 0.0;
	double on_hit_mp_level_rate = 0.0;
	double on_hit_mp_damage_rate = 0.0; // 被弾時（HPダメージを受けた際）のMP回復率
	godot::String on_hit_mp_element_id;
	int32_t on_hit_mp_absorb_mode = 0;
	double on_hit_tp_flat = 0.0;
	double on_hit_tp_max_tp_rate = 0.0;
	double on_hit_tp_level_rate = 0.0;
	godot::String on_hit_tp_element_id;
	int32_t on_hit_tp_absorb_mode = 0;

	// --- 防御フラグ・ダメージ減少率・ガード時SE上書き ---
	bool is_guard_state = false;
	double guard_damage_reduction_rate = 0.5;
	godot::String guard_se_override_id;

	// --- 回避係数（1以上で確定回避、-1以下で確定命中、回避率より優先）& 対象オプション ---
	int32_t evasion_coefficient = 0;
	bool evasion_coeff_physical = true;
	bool evasion_coeff_magic = false;
	bool evasion_coeff_other = false;

	// --- 無敵フラグ（ダメージ・不利状態・即死状態を完全無効化、回復は有効） ---
	bool is_invincible = false;

	// --- リバースダメージ（受けたダメージが回復に、受けた回復がダメージに反転） ---
	bool reverse_damage = false;

	// --- 攻撃時属性付与・攻撃時状態付与（通常攻撃や物理スキルのみ有効） ---
	godot::PackedStringArray attack_element_ids;
	godot::TypedArray<StatusInflictEntry> attack_status_inflicts;

	// --- 武器依存時HP/MP吸収・攻撃時異常無解除率・自動行動キャンセル率・メタル系追加ダメージ・自動付与状態＆武器欄装備可能スロット解放 ---
	double weapon_hp_drain_rate = 0.0;
	double weapon_mp_drain_rate = 0.0;
	double no_status_remove_on_attack_rate = 0.0;
	double auto_action_cancel_rate = 0.0;
	int32_t metal_bonus_damage = 0;
	double encounter_reduction_rate = 0.0; // エンカウント減少率 (0.5=50%減, 1.0以上=エンカウントなし, 負で増加)
	godot::String weapon_followup_skill_id; // 武器依存追撃スキル（1装備につき1回のみ適用）
	double weapon_followup_skill_chance = 0.0; // 武器依存追撃率 (0.0～1.0)
	godot::PackedStringArray auto_status_ids;
	godot::PackedStringArray weapon_equipable_slot_ids;

	// --- 能力値依存能力値増減・敵全回復阻止/シールド減少耐性・先制/不意打ち補正 ---
	godot::TypedArray<StatDependentModifierEntry> stat_dependent_modifiers;
	double full_heal_block_resistance = 0.0; // HP全回復阻止耐性 (0.0基準, -0.5=1.5倍, 1.0=無効)
	double shield_damage_resistance = 0.0;   // シールド値減少耐性 (0.0基準, -0.5=1.5倍, 1.0=無効)
	double surprise_reduction_rate = 0.0;    // 不意打ち減少率 (0.0基準, -0.5=1.5倍, 1.0=無効)
	double preemptive_bonus_rate = 0.0;      // 先制攻撃増加率 (0.0基準, -0.5=半減, 1.0=2倍)

protected:
	static void _bind_methods();

public:
	StatModifierProfile() = default;
	~StatModifierProfile() override = default;

	// 割合指定
	void set_max_hp_rate(double p_v);
	double get_max_hp_rate() const;
	void set_max_mp_rate(double p_v);
	double get_max_mp_rate() const;
	void set_attack_rate(double p_v);
	double get_attack_rate() const;
	void set_defense_rate(double p_v);
	double get_defense_rate() const;
	void set_magic_attack_rate(double p_v);
	double get_magic_attack_rate() const;
	void set_magic_defense_rate(double p_v);
	double get_magic_defense_rate() const;
	void set_agility_rate(double p_v);
	double get_agility_rate() const;
	void set_custom_stat_1_rate(double p_v);
	double get_custom_stat_1_rate() const;
	void set_custom_stat_2_rate(double p_v);
	double get_custom_stat_2_rate() const;
	void set_custom_stat_3_rate(double p_v);
	double get_custom_stat_3_rate() const;
	void set_custom_stat_4_rate(double p_v);
	double get_custom_stat_4_rate() const;
	void set_custom_stat_5_rate(double p_v);
	double get_custom_stat_5_rate() const;
	void set_hit_rate_ratio(double p_v);
	double get_hit_rate_ratio() const;
	void set_guard_rate_ratio(double p_v);
	double get_guard_rate_ratio() const;

	// 固定値指定
	void set_max_hp_flat(int32_t p_v);
	int32_t get_max_hp_flat() const;
	void set_max_mp_flat(int32_t p_v);
	int32_t get_max_mp_flat() const;
	void set_attack_flat(int32_t p_v);
	int32_t get_attack_flat() const;
	void set_defense_flat(int32_t p_v);
	int32_t get_defense_flat() const;
	void set_magic_attack_flat(int32_t p_v);
	int32_t get_magic_attack_flat() const;
	void set_magic_defense_flat(int32_t p_v);
	int32_t get_magic_defense_flat() const;
	void set_agility_flat(int32_t p_v);
	int32_t get_agility_flat() const;
	void set_custom_stat_1_flat(int32_t p_v);
	int32_t get_custom_stat_1_flat() const;
	void set_custom_stat_2_flat(int32_t p_v);
	int32_t get_custom_stat_2_flat() const;
	void set_custom_stat_3_flat(int32_t p_v);
	int32_t get_custom_stat_3_flat() const;
	void set_custom_stat_4_flat(int32_t p_v);
	int32_t get_custom_stat_4_flat() const;
	void set_custom_stat_5_flat(int32_t p_v);
	int32_t get_custom_stat_5_flat() const;
	void set_hit_rate_flat(double p_v);
	double get_hit_rate_flat() const;
	void set_evasion_rate_flat(double p_v);
	double get_evasion_rate_flat() const;
	void set_critical_rate_flat(double p_v);
	double get_critical_rate_flat() const;
	void set_guard_rate_flat(double p_v);
	double get_guard_rate_flat() const;

	// 与ダメージ・回復・コスト・チャージ・狙われ度
	void set_physical_damage_bonus_rate(double p_v);
	double get_physical_damage_bonus_rate() const;
	void set_magic_damage_bonus_rate(double p_v);
	double get_magic_damage_bonus_rate() const;
	void set_heal_bonus_rate(double p_v);
	double get_heal_bonus_rate() const;
	void set_item_effect_bonus_rate(double p_v);
	double get_item_effect_bonus_rate() const;
	void set_hp_cost_reduction_rate(double p_v);
	double get_hp_cost_reduction_rate() const;
	void set_mp_cost_reduction_rate(double p_v);
	double get_mp_cost_reduction_rate() const;
	void set_tp_cost_reduction_rate(double p_v);
	double get_tp_cost_reduction_rate() const;
	void set_cost_reduction_tags(const godot::PackedStringArray &p_tags);
	godot::PackedStringArray get_cost_reduction_tags() const;
	void set_tp_charge_bonus_rate(double p_v);
	double get_tp_charge_bonus_rate() const;
	void set_target_rate_bonus(double p_v);
	double get_target_rate_bonus() const;

	// 行動優先度 & 行動回数追加
	void set_action_priority(int32_t p_v);
	int32_t get_action_priority() const;
	void set_extra_action_chance(double p_v);
	double get_extra_action_chance() const;
	void set_extra_action_roll_count(int32_t p_v);
	int32_t get_extra_action_roll_count() const;
	void set_extra_action_guaranteed(int32_t p_v);
	int32_t get_extra_action_guaranteed() const;
	void set_skill_type_1_extra_activations(int32_t p_v);
	int32_t get_skill_type_1_extra_activations() const;
	void set_skill_type_2_extra_activations(int32_t p_v);
	int32_t get_skill_type_2_extra_activations() const;
	void set_skill_type_3_extra_activations(int32_t p_v);
	int32_t get_skill_type_3_extra_activations() const;

	// 被ダメージ軽減・クリティカル無効・状態異常ターン
	void set_physical_damage_reduction_rate(double p_v);
	double get_physical_damage_reduction_rate() const;
	void set_magic_damage_reduction_rate(double p_v);
	double get_magic_damage_reduction_rate() const;
	void set_critical_nullify_rate(double p_v);
	double get_critical_nullify_rate() const;
	void set_inflict_status_turn_bonus(int32_t p_v);
	int32_t get_inflict_status_turn_bonus() const;
	void set_receive_status_turn_reduction(int32_t p_v);
	int32_t get_receive_status_turn_reduction() const;

	// 反射・武器依存無視
	void set_physical_damage_reflect_rate(double p_v);
	double get_physical_damage_reflect_rate() const;
	void set_magic_damage_reflect_rate(double p_v);
	double get_magic_damage_reflect_rate() const;
	void set_ignore_weapon_evasion(bool p_v);
	bool get_ignore_weapon_evasion() const;
	void set_ignore_weapon_guard(bool p_v);
	bool get_ignore_weapon_guard() const;
	void set_physical_skill_reflect_rate(double p_v);
	double get_physical_skill_reflect_rate() const;
	void set_magic_skill_reflect_rate(double p_v);
	double get_magic_skill_reflect_rate() const;

	// 属性耐性・属性威力・状態異常耐性
	void set_element_resistances(const godot::Dictionary &p_dict);
	godot::Dictionary get_element_resistances() const;
	void set_element_power_bonuses(const godot::Dictionary &p_dict);
	godot::Dictionary get_element_power_bonuses() const;
	void set_status_resistances(const godot::Dictionary &p_dict);
	godot::Dictionary get_status_resistances() const;
	void set_element_weakness_reduction_rate(double p_v);
	double get_element_weakness_reduction_rate() const;

	// スキルタグ・報酬増加率
	void set_skill_tags(const godot::PackedStringArray &p_tags);
	godot::PackedStringArray get_skill_tags() const;
	void set_exp_gain_bonus_rate(double p_v);
	double get_exp_gain_bonus_rate() const;
	void set_gold_gain_bonus_rate(double p_v);
	double get_gold_gain_bonus_rate() const;
	void set_drop_rate_bonus_rate(double p_v);
	double get_drop_rate_bonus_rate() const;
	void set_steal_bonus_count(int32_t p_v);
	int32_t get_steal_bonus_count() const;
	void set_steal_bonus_rate(double p_v);
	double get_steal_bonus_rate() const;

	// HP / MP / TP 自動回復率（属性付き）
	void set_hp_regen_flat(int32_t p_v);
	int32_t get_hp_regen_flat() const;
	void set_hp_regen_max_hp_rate(double p_v);
	double get_hp_regen_max_hp_rate() const;
	void set_hp_regen_level_rate(double p_v);
	double get_hp_regen_level_rate() const;
	void set_hp_regen_element_id(const godot::String &p_id);
	godot::String get_hp_regen_element_id() const;
	void set_hp_regen_absorb_mode(int32_t p_mode);
	int32_t get_hp_regen_absorb_mode() const;
	void set_mp_regen_flat(int32_t p_v);
	int32_t get_mp_regen_flat() const;
	void set_mp_regen_max_mp_rate(double p_v);
	double get_mp_regen_max_mp_rate() const;
	void set_mp_regen_level_rate(double p_v);
	double get_mp_regen_level_rate() const;
	void set_mp_regen_element_id(const godot::String &p_id);
	godot::String get_mp_regen_element_id() const;
	void set_mp_regen_absorb_mode(int32_t p_mode);
	int32_t get_mp_regen_absorb_mode() const;
	void set_tp_regen_flat(double p_v);
	double get_tp_regen_flat() const;
	void set_tp_regen_max_tp_rate(double p_v);
	double get_tp_regen_max_tp_rate() const;
	void set_tp_regen_level_rate(double p_v);
	double get_tp_regen_level_rate() const;
	void set_tp_regen_element_id(const godot::String &p_id);
	godot::String get_tp_regen_element_id() const;
	void set_tp_regen_absorb_mode(int32_t p_mode);
	int32_t get_tp_regen_absorb_mode() const;

	// 被弾時 HP / MP / TP 回復
	void set_on_hit_hp_flat(int32_t p_v);
	int32_t get_on_hit_hp_flat() const;
	void set_on_hit_hp_max_hp_rate(double p_v);
	double get_on_hit_hp_max_hp_rate() const;
	void set_on_hit_hp_level_rate(double p_v);
	double get_on_hit_hp_level_rate() const;
	void set_on_hit_hp_element_id(const godot::String &p_id);
	godot::String get_on_hit_hp_element_id() const;
	void set_on_hit_hp_absorb_mode(int32_t p_mode);
	int32_t get_on_hit_hp_absorb_mode() const;
	void set_on_hit_mp_flat(int32_t p_v);
	int32_t get_on_hit_mp_flat() const;
	void set_on_hit_mp_max_mp_rate(double p_v);
	double get_on_hit_mp_max_mp_rate() const;
	void set_on_hit_mp_level_rate(double p_v);
	double get_on_hit_mp_level_rate() const;
	void set_on_hit_mp_damage_rate(double p_v);
	double get_on_hit_mp_damage_rate() const;
	void set_on_hit_mp_element_id(const godot::String &p_id);
	godot::String get_on_hit_mp_element_id() const;
	void set_on_hit_mp_absorb_mode(int32_t p_mode);
	int32_t get_on_hit_mp_absorb_mode() const;
	void set_on_hit_tp_flat(double p_v);
	double get_on_hit_tp_flat() const;
	void set_on_hit_tp_max_tp_rate(double p_v);
	double get_on_hit_tp_max_tp_rate() const;
	void set_on_hit_tp_level_rate(double p_v);
	double get_on_hit_tp_level_rate() const;
	void set_on_hit_tp_element_id(const godot::String &p_id);
	godot::String get_on_hit_tp_element_id() const;
	void set_on_hit_tp_absorb_mode(int32_t p_mode);
	int32_t get_on_hit_tp_absorb_mode() const;

	// 防御フラグ・ダメージ減少率
	void set_is_guard_state(bool p_v);
	bool get_is_guard_state() const;
	void set_guard_damage_reduction_rate(double p_v);
	double get_guard_damage_reduction_rate() const;

	// 回避係数・オプション
	void set_evasion_coefficient(int32_t p_v);
	int32_t get_evasion_coefficient() const;
	void set_evasion_coeff_physical(bool p_v);
	bool get_evasion_coeff_physical() const;
	void set_evasion_coeff_magic(bool p_v);
	bool get_evasion_coeff_magic() const;
	void set_evasion_coeff_other(bool p_v);
	bool get_evasion_coeff_other() const;

	// 無敵フラグ
	void set_is_invincible(bool p_v);
	bool get_is_invincible() const;

	// リバースダメージ
	void set_reverse_damage(bool p_v);
	bool get_reverse_damage() const;

	// 攻撃時属性付与・攻撃時状態付与（通常攻撃・物理スキルのみ）
	void set_attack_element_ids(const godot::PackedStringArray &p_ids);
	godot::PackedStringArray get_attack_element_ids() const;
	void set_attack_status_inflicts(const godot::TypedArray<StatusInflictEntry> &p_entries);
	godot::TypedArray<StatusInflictEntry> get_attack_status_inflicts() const;

	// 武器依存HP/MP吸収・攻撃時異常無解除率・自動付与状態・武器欄装備可能スロット解放（パッシブ/装備のみ）
	void set_weapon_hp_drain_rate(double p_v);
	double get_weapon_hp_drain_rate() const;
	void set_weapon_mp_drain_rate(double p_v);
	double get_weapon_mp_drain_rate() const;
	void set_no_status_remove_on_attack_rate(double p_v);
	double get_no_status_remove_on_attack_rate() const;
	void set_auto_action_cancel_rate(double p_v);
	double get_auto_action_cancel_rate() const;
	void set_metal_bonus_damage(int32_t p_v);
	int32_t get_metal_bonus_damage() const;
	void set_encounter_reduction_rate(double p_v);
	double get_encounter_reduction_rate() const;
	void set_weapon_followup_skill_id(const godot::String &p_id);
	godot::String get_weapon_followup_skill_id() const;
	void set_weapon_followup_skill_chance(double p_v);
	double get_weapon_followup_skill_chance() const;
	void set_auto_status_ids(const godot::PackedStringArray &p_ids);
	godot::PackedStringArray get_auto_status_ids() const;
	void set_weapon_equipable_slot_ids(const godot::PackedStringArray &p_slot_ids);
	godot::PackedStringArray get_weapon_equipable_slot_ids() const;

	// 能力値依存能力値増減・敵全回復阻止/シールド減少耐性・先制/不意打ち補正
	void set_stat_dependent_modifiers(const godot::TypedArray<StatDependentModifierEntry> &p_entries);
	godot::TypedArray<StatDependentModifierEntry> get_stat_dependent_modifiers() const;
	void set_full_heal_block_resistance(double p_v);
	double get_full_heal_block_resistance() const;
	void set_shield_damage_resistance(double p_v);
	double get_shield_damage_resistance() const;
	void set_surprise_reduction_rate(double p_v);
	double get_surprise_reduction_rate() const;
	void set_preemptive_bonus_rate(double p_v);
	double get_preemptive_bonus_rate() const;
	void set_guard_se_override_id(const godot::String &p_id);
	godot::String get_guard_se_override_id() const;
};

} // namespace hrpg

#endif // HRPG_STAT_MODIFIER_PROFILE_H
