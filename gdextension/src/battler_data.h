#ifndef HRPG_BATTLER_DATA_H
#define HRPG_BATTLER_DATA_H

#include <cstdint>

#include <godot_cpp/classes/resource.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_string_array.hpp>
#include <godot_cpp/variant/string.hpp>
#include <godot_cpp/variant/typed_array.hpp>

#include "drop_item_entry.h"
#include "enemy_action_pattern.h"
#include "jammer_entry.h"
#include "job_database.h"
#include "mastery_database.h"
#include "skill_data.h"
#include "skill_learn_entry.h"
#include "status_inflict_entry.h"

namespace hrpg {

// 味方・敵の静的データ定義。
// レベル・味方経験値（A*Lv^2 + B*Lv + C）・小数点成長率12種・物理限定4率・各種倍率・複数属性耐性を保持する。
class BattlerData : public godot::Resource {
	GDCLASS(BattlerData, godot::Resource)

private:
	godot::String battler_id = "battler_default";
	godot::String display_name = "Unnamed";
	godot::String description; // 共通：キャラ説明（味方はステータス画面で表示）
	godot::String title_name; // 味方のみ：肩書き
	godot::String status_portrait_path; // 味方のみ：立ち絵ステータス画面（背面表示）
	godot::String cutin_graphic_path; // 共通（敵・味方）：立ち絵カットイン（graphics/charapic 参照）
	bool is_ally = false;
	bool is_metal_body = false;
	godot::PackedStringArray battle_start_status_ids;
	godot::String walk_graphic_path; // 味方バトラーのみ：マップ上での歩行グラフィックパス
	godot::String enemy_graphic_path; // 敵バトラーのみ：戦闘画面の敵画像パス
	double enemy_hue = 0.0;           // 敵画像の色相 (-180.0 ～ 180.0)
	double enemy_saturation = 0.0;    // 敵画像の彩度 (-100.0 ～ 100.0)
	double enemy_brightness = 0.0;    // 敵画像の明度 (-100.0 ～ 100.0)
	double enemy_red = 0.0;           // 敵画像の赤度合い (-100.0 ～ 100.0)
	double enemy_green = 0.0;         // 敵画像の緑度合い (-100.0 ～ 100.0)
	double enemy_blue = 0.0;          // 敵画像の青度合い (-100.0 ～ 100.0)
	double enemy_scale = 1.0;         // 敵画像の拡大率 (0.1 ～ 10.0)
	godot::String weapon_animation_set_id; // 敵バトラーのみ：通常攻撃の武器アニメ（アニメーションセットDB参照）

	// レベル & 経験値（経験値・初期/最終レベルは味方側で使用）
	int32_t level = 1;
	int32_t initial_level = 1;
	int32_t max_level = 99;
	int32_t experience = 0;
	godot::String level_reference_battler_id; // 味方のみ：レベル・経験値を共有する参照先味方バトラーID（空欄=独立）
	double exp_coeff_a = 10.0;
	double exp_coeff_b = 20.0;
	double exp_coeff_c = 30.0;
	// 敵バトラー専用：Lv0時の動的レベル補正・名前表示制御・難易度無効
	int32_t lv0_min_offset = 0;
	int32_t lv0_max_offset = 0;
	double lv_min_variance = 0.0;
	double lv_max_variance = 0.0;
	int32_t enemy_min_level = 1;
	int32_t enemy_max_level = 999;
	bool hide_name_suffix = false;
	bool hide_name_level = true;
	bool ignore_battle_difficulty = false;
	godot::String summon_tag; // 敵のみ：仲間呼びタグ（空欄=タグ無し）
	bool disable_exp_level_diff_correction = false; // 敵のみ：獲得経験値補正禁止
	bool disable_gold_level_diff_correction = false; // 敵のみ：獲得金額補正禁止
	// 敵のみ：エネミー図鑑設定
	godot::String encyclopedia_display_name;
	godot::String encyclopedia_shared_battler_id;
	godot::Array encyclopedia_extra_descriptions; // [{ "flag_key": "1", "text": "..." }]
	godot::String encyclopedia_category_tag;
	godot::String encyclopedia_category_display_name;
	int32_t defeat_effect = DEFEAT_EFFECT_NORMAL; // 敵専用：撃破エフェクト (0=通常, 1=ボス撃破, 2=瞬間消去, 3=消えない)

	// 味方バトラー専用：装備固定スロット・顔画像設定DB参照・最大アイテムスロット数
	godot::PackedStringArray locked_equipment_slot_ids;
	godot::String map_face_id;
	godot::String battle_face_id;
	int32_t max_item_slots = 0;
	bool auto_battle_ai = false;
	bool always_auto_battle = false;
	bool lock_auto_tactic = false;

	// 敵撃破時の獲得経験値・金額（基本値 + 係数A * Lv^2 + 係数B * Lv）
	int32_t reward_exp = 25;
	double reward_exp_coeff_a = 0.0;
	double reward_exp_coeff_b = 0.0;
	int32_t reward_gold = 20;
	double reward_gold_coeff_a = 0.0;
	double reward_gold_coeff_b = 0.0;

	// Lv1 基準の基本リソース
	int32_t max_hp = 100;
	int32_t max_mp = 30;
	int32_t max_tp = 100;
	int32_t initial_tp = 0;
	int32_t base_ep = 10;     // 味方用：基本EP（装備必要ポイント上限）
	double ep_growth = 1.0;   // 味方用：1LvあたりのEP成長値（小数点対応）
	int32_t base_cp = 0;      // 味方用：基本CP（極意強化・スキルスロット共用）
	double cp_growth = 0.0;   // 味方用：1LvあたりのCP成長値（小数点対応）
	int32_t base_job_points = 0;    // 味方用：職業ポイント基本値（整数）
	double job_point_growth = 0.0;  // 味方用：1Lv職業ポイント成長値（小数点2桁まで）
	int32_t max_skill_slots = 0; // 味方用：最大スキルスロット数

	// Lv1 基準の基本能力値
	int32_t attack = 15;
	int32_t defense = 10;
	int32_t magic_attack = 12;
	int32_t magic_defense = 10;
	int32_t agility = 10;

	// Lv1 基準のカスタム能力値 1～5
	int32_t custom_stat_1 = 0;
	int32_t custom_stat_2 = 0;
	int32_t custom_stat_3 = 0;
	int32_t custom_stat_4 = 0;
	int32_t custom_stat_5 = 0;

	// 1レベルあたりの成長率（小数点指定）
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

	// 物理攻撃のみに影響する率パラメータ
	double hit_rate = 0.95;
	double evasion_rate = 0.05;
	double critical_rate = 0.05;
	double guard_rate = 0.05;

	// 各種効果倍率・軽減率・チャージ率
	double physical_damage_bonus_rate = 0.0;
	double magic_damage_bonus_rate = 0.0;
	double heal_bonus_rate = 0.0;
	double item_effect_rate = 0.0;
	double hp_cost_reduction_rate = 0.0;
	double mp_cost_reduction_rate = 0.0;
	double tp_cost_reduction_rate = 0.0;
	godot::PackedStringArray cost_reduction_tags; // HP/MP/TP減少率で共用（空欄=全スキル対象）
	double tp_charge_rate = 0.0;

	// スキル反射率（状態異常DBと同様の仕様）
	double physical_skill_reflect_rate = 0.0;
	double magic_skill_reflect_rate = 0.0;

	// 行動回数追加（状態異常DBと同様の仕様）
	double extra_action_chance = 0.0;
	int32_t extra_action_roll_count = 0;
	int32_t extra_action_guaranteed = 0;

	// タグ（スキル判定用・味方装備可能判定用）
	godot::PackedStringArray skill_tags;
	godot::PackedStringArray equipment_tags;

	// 通常攻撃時の属性（複数）および付与状態（複数・付与率/持続ターン上書き付き）
	godot::PackedStringArray attack_element_ids;
	godot::TypedArray<StatusInflictEntry> attack_status_inflicts;

	// 複数設定可能な属性耐性・属性威力・状態異常耐性 (Dictionary: id -> double)
	godot::Dictionary element_resistances;
	godot::Dictionary element_power_bonuses;
	godot::Dictionary status_resistances;

	// 味方初期装備 (Dictionary: slot_id -> equipment_id) ＆ 武器欄装備可能スロット解放（二刀流用など）
	godot::Dictionary initial_equipment;
	godot::PackedStringArray weapon_equipable_slot_ids;

	// スキル参照（味方用習得レベル付き + 敵/互換用 skill_ids）
	godot::TypedArray<SkillLearnEntry> learnable_skills;
	godot::TypedArray<BattlerMasteryLearnEntry> learnable_masteries; // 味方用：習得極意強化
	godot::TypedArray<BattlerInitialJobEntry> initial_jobs;          // 味方用：初期所属職業
	godot::PackedStringArray job_change_allowed_tags;                // 味方用：クラスチェンジ可能タグ
	godot::PackedStringArray job_lock_tags;                          // 味方用：クラスロックタグ
	godot::PackedStringArray forbidden_job_ids;                      // 味方用：転職禁止職業
	bool forbid_job_change = false;                                  // 味方用：職業変更禁止
	bool reset_on_new_game_plus = false;                             // 味方用：周回時初期化（デフォルトOFF）
	godot::PackedStringArray skill_ids;
	godot::TypedArray<SkillData> skills;

	// 敵バトラー専用：行動パターンリスト
	godot::TypedArray<EnemyActionPattern> action_patterns;

	// 敵バトラー専用：威嚇・捕獲・食べる・盗む・ドロップ・アイテム変化
	double intimidate_effectiveness = 1.0; // 威嚇有効度（倍率・0.0=無効）
	godot::String capture_skill_id;        // 捕獲スキル（スキルDB参照：パッシブ・アイテム除く）
	double capture_rate = 0.0;             // 捕獲率 (0.0〜1.0)
	godot::String eat_skill_id;            // 食べるスキル（スキルDB参照：パッシブ・アイテム除く）
	double eat_rate = 0.0;                 // 食べる率 (0.0〜1.0)
	bool steal_immune = false;             // 盗む無効
	godot::TypedArray<DropItemEntry> drop_items;
	godot::TypedArray<DropItemEntry> steal_items;
	godot::TypedArray<DropItemEntry> item_morph_items;

	// 敵バトラー専用：敵全回復 / シールド値 / みやぶる禁止 / 先制攻撃率増加値
	int32_t enemy_auto_full_heal_interval = 0;         // 敵HP自動全回復ターン間隔（0以下=無効）
	int32_t enemy_full_heal_block_base = 0;            // 阻止値基本
	double enemy_full_heal_block_growth = 0.0;         // 阻止値成長（1Lvあたり）
	godot::String enemy_full_heal_animation_set_id;    // 全回復アニメ（アニメーションセットDB参照）
	godot::String enemy_shield_break_status_id;        // 敵シールド破壊時付与状態（状態異常DB参照）
	int32_t enemy_shield_max = 0;                      // シールド値（0以下=無効）
	godot::String enemy_shield_break_animation_set_id; // シールド破壊アニメ（アニメーションセットDB参照）
	bool scan_immune = false;                          // みやぶる禁止
	double preemptive_rate_bonus = 0.0;                // 先制攻撃率増加値（±%、例: 0.1=+10%）

	// ジャマー設定リスト（バトラー共通：複数登録可）
	godot::TypedArray<JammerEntry> jammers;

protected:
	static void _bind_methods();

public:
	BattlerData() = default;
	~BattlerData() override = default;

	void set_battler_id(const godot::String &p_id);
	godot::String get_battler_id() const;
	void set_display_name(const godot::String &p_name);
	godot::String get_display_name() const;
	void set_description(const godot::String &p_desc);
	godot::String get_description() const;
	void set_title_name(const godot::String &p_title);
	godot::String get_title_name() const;
	void set_status_portrait_path(const godot::String &p_path);
	godot::String get_status_portrait_path() const;
	void set_cutin_graphic_path(const godot::String &p_path);
	godot::String get_cutin_graphic_path() const;
	void set_is_ally(bool p_is_ally);
	bool get_is_ally() const;
	void set_is_metal_body(bool p_v);
	bool get_is_metal_body() const;
	void set_battle_start_status_ids(const godot::PackedStringArray &p_ids);
	godot::PackedStringArray get_battle_start_status_ids() const;
	void set_walk_graphic_path(const godot::String &p_path);
	godot::String get_walk_graphic_path() const;
	void set_enemy_graphic_path(const godot::String &p_path);
	godot::String get_enemy_graphic_path() const;
	void set_enemy_hue(double p_v);
	double get_enemy_hue() const;
	void set_enemy_saturation(double p_v);
	double get_enemy_saturation() const;
	void set_enemy_brightness(double p_v);
	double get_enemy_brightness() const;
	void set_enemy_red(double p_v);
	double get_enemy_red() const;
	void set_enemy_green(double p_v);
	double get_enemy_green() const;
	void set_enemy_blue(double p_v);
	double get_enemy_blue() const;
	void set_enemy_scale(double p_v);
	double get_enemy_scale() const;
	void set_weapon_animation_set_id(const godot::String &p_id);
	godot::String get_weapon_animation_set_id() const;

	// レベル・経験値
	void set_level(int32_t p_level);
	int32_t get_level() const;
	void set_initial_level(int32_t p_level);
	int32_t get_initial_level() const;
	void set_max_level(int32_t p_level);
	int32_t get_max_level() const;
	void set_experience(int32_t p_exp);
	int32_t get_experience() const;
	void set_level_reference_battler_id(const godot::String &p_id);
	godot::String get_level_reference_battler_id() const;
	void set_exp_coeff_a(double p_v);
	double get_exp_coeff_a() const;
	void set_exp_coeff_b(double p_v);
	double get_exp_coeff_b() const;
	void set_exp_coeff_c(double p_v);
	double get_exp_coeff_c() const;
	void set_reward_exp(int32_t p_exp);
	int32_t get_reward_exp() const;
	void set_reward_exp_coeff_a(double p_v);
	double get_reward_exp_coeff_a() const;
	void set_reward_exp_coeff_b(double p_v);
	double get_reward_exp_coeff_b() const;
	void set_reward_gold(int32_t p_gold);
	int32_t get_reward_gold() const;
	void set_reward_gold_coeff_a(double p_v);
	double get_reward_gold_coeff_a() const;
	void set_reward_gold_coeff_b(double p_v);
	double get_reward_gold_coeff_b() const;

	// 必要経験値計算: A * Lv^2 + B * Lv + C / 累計必要経験値 / 敵報酬計算: base + A * Lv^2 + B * Lv
	int64_t calculate_required_exp(int32_t p_level) const;
	int64_t calculate_cumulative_exp(int32_t p_target_level) const;
	int32_t calculate_reward_exp(int32_t p_level) const;
	int32_t calculate_reward_gold(int32_t p_level) const;

	// 基本ステータス
	void set_max_hp(int32_t p_value);
	int32_t get_max_hp() const;
	void set_max_mp(int32_t p_value);
	int32_t get_max_mp() const;
	void set_max_tp(int32_t p_value);
	int32_t get_max_tp() const;
	void set_initial_tp(int32_t p_value);
	int32_t get_initial_tp() const;
	void set_base_ep(int32_t p_value);
	int32_t get_base_ep() const;
	void set_ep_growth(double p_v);
	double get_ep_growth() const;
	void set_base_cp(int32_t p_value);
	int32_t get_base_cp() const;
	void set_cp_growth(double p_v);
	double get_cp_growth() const;
	void set_base_job_points(int32_t p_value);
	int32_t get_base_job_points() const;
	void set_job_point_growth(double p_v);
	double get_job_point_growth() const;
	void set_max_skill_slots(int32_t p_slots);
	int32_t get_max_skill_slots() const;
	void set_attack(int32_t p_value);
	int32_t get_attack() const;
	void set_defense(int32_t p_value);
	int32_t get_defense() const;
	void set_magic_attack(int32_t p_value);
	int32_t get_magic_attack() const;
	void set_magic_defense(int32_t p_value);
	int32_t get_magic_defense() const;
	void set_agility(int32_t p_value);
	int32_t get_agility() const;

	// カスタム能力値 1～5
	void set_custom_stat_1(int32_t p_value);
	int32_t get_custom_stat_1() const;
	void set_custom_stat_2(int32_t p_value);
	int32_t get_custom_stat_2() const;
	void set_custom_stat_3(int32_t p_value);
	int32_t get_custom_stat_3() const;
	void set_custom_stat_4(int32_t p_value);
	int32_t get_custom_stat_4() const;
	void set_custom_stat_5(int32_t p_value);
	int32_t get_custom_stat_5() const;

	// 1レベルあたりの成長率（小数点）
	void set_max_hp_growth(double p_v);
	double get_max_hp_growth() const;
	void set_max_mp_growth(double p_v);
	double get_max_mp_growth() const;
	void set_attack_growth(double p_v);
	double get_attack_growth() const;
	void set_defense_growth(double p_v);
	double get_defense_growth() const;
	void set_magic_attack_growth(double p_v);
	double get_magic_attack_growth() const;
	void set_magic_defense_growth(double p_v);
	double get_magic_defense_growth() const;
	void set_agility_growth(double p_v);
	double get_agility_growth() const;
	void set_custom_stat_1_growth(double p_v);
	double get_custom_stat_1_growth() const;
	void set_custom_stat_2_growth(double p_v);
	double get_custom_stat_2_growth() const;
	void set_custom_stat_3_growth(double p_v);
	double get_custom_stat_3_growth() const;
	void set_custom_stat_4_growth(double p_v);
	double get_custom_stat_4_growth() const;
	void set_custom_stat_5_growth(double p_v);
	double get_custom_stat_5_growth() const;

	// 物理限定4率
	void set_hit_rate(double p_rate);
	double get_hit_rate() const;
	void set_evasion_rate(double p_rate);
	double get_evasion_rate() const;
	void set_critical_rate(double p_rate);
	double get_critical_rate() const;
	void set_guard_rate(double p_rate);
	double get_guard_rate() const;

	// 各種効果倍率・軽減・チャージ率
	void set_physical_damage_bonus_rate(double p_rate);
	double get_physical_damage_bonus_rate() const;
	void set_magic_damage_bonus_rate(double p_rate);
	double get_magic_damage_bonus_rate() const;
	void set_heal_bonus_rate(double p_rate);
	double get_heal_bonus_rate() const;
	void set_item_effect_rate(double p_rate);
	double get_item_effect_rate() const;
	void set_hp_cost_reduction_rate(double p_rate);
	double get_hp_cost_reduction_rate() const;
	void set_mp_cost_reduction_rate(double p_rate);
	double get_mp_cost_reduction_rate() const;
	void set_tp_cost_reduction_rate(double p_rate);
	double get_tp_cost_reduction_rate() const;
	void set_cost_reduction_tags(const godot::PackedStringArray &p_tags);
	godot::PackedStringArray get_cost_reduction_tags() const;
	void set_tp_charge_rate(double p_rate);
	double get_tp_charge_rate() const;

	// スキル反射率・行動回数
	void set_physical_skill_reflect_rate(double p_rate);
	double get_physical_skill_reflect_rate() const;
	void set_magic_skill_reflect_rate(double p_rate);
	double get_magic_skill_reflect_rate() const;
	void set_extra_action_chance(double p_v);
	double get_extra_action_chance() const;
	void set_extra_action_roll_count(int32_t p_v);
	int32_t get_extra_action_roll_count() const;
	void set_extra_action_guaranteed(int32_t p_v);
	int32_t get_extra_action_guaranteed() const;

	// スキルタグ・装備タグ・攻撃時属性/状態付与
	void set_skill_tags(const godot::PackedStringArray &p_tags);
	godot::PackedStringArray get_skill_tags() const;
	void set_equipment_tags(const godot::PackedStringArray &p_tags);
	godot::PackedStringArray get_equipment_tags() const;
	void set_attack_element_ids(const godot::PackedStringArray &p_elements);
	godot::PackedStringArray get_attack_element_ids() const;
	void set_attack_status_inflicts(const godot::TypedArray<StatusInflictEntry> &p_entries);
	godot::TypedArray<StatusInflictEntry> get_attack_status_inflicts() const;

	// 耐性・属性威力
	void set_element_resistances(const godot::Dictionary &p_dict);
	godot::Dictionary get_element_resistances() const;
	void set_element_power_bonuses(const godot::Dictionary &p_dict);
	godot::Dictionary get_element_power_bonuses() const;
	void set_status_resistances(const godot::Dictionary &p_dict);
	godot::Dictionary get_status_resistances() const;

	// 初期装備・武器欄装備可能スロット解放・習得スキル参照
	void set_initial_equipment(const godot::Dictionary &p_dict);
	godot::Dictionary get_initial_equipment() const;
	void set_weapon_equipable_slot_ids(const godot::PackedStringArray &p_slot_ids);
	godot::PackedStringArray get_weapon_equipable_slot_ids() const;
	void set_locked_equipment_slot_ids(const godot::PackedStringArray &p_slot_ids);
	godot::PackedStringArray get_locked_equipment_slot_ids() const;
	bool is_equipment_slot_locked(const godot::String &p_slot_id) const;
	void set_equipment_slot_locked(const godot::String &p_slot_id, bool p_locked);
	void set_map_face_id(const godot::String &p_id);
	godot::String get_map_face_id() const;
	void set_battle_face_id(const godot::String &p_id);
	godot::String get_battle_face_id() const;
	void set_max_item_slots(int32_t p_slots);
	int32_t get_max_item_slots() const;
	void set_auto_battle_ai(bool p_v);
	bool get_auto_battle_ai() const;
	void set_always_auto_battle(bool p_v);
	bool get_always_auto_battle() const;
	void set_lock_auto_tactic(bool p_v);
	bool get_lock_auto_tactic() const;

	// 敵専用：Lv0動的レベル補正・名前表示制御・難易度無効・仲間呼びタグ・報酬Lv差補正禁止
	void set_summon_tag(const godot::String &p_tag);
	godot::String get_summon_tag() const;
	void set_defeat_effect(int32_t p_effect);
	int32_t get_defeat_effect() const;
	void set_encyclopedia_display_name(const godot::String &p_name);
	godot::String get_encyclopedia_display_name() const;
	void set_encyclopedia_shared_battler_id(const godot::String &p_id);
	godot::String get_encyclopedia_shared_battler_id() const;
	void set_encyclopedia_extra_descriptions(const godot::Array &p_entries);
	godot::Array get_encyclopedia_extra_descriptions() const;
	void set_encyclopedia_category_tag(const godot::String &p_tag);
	godot::String get_encyclopedia_category_tag() const;
	void set_encyclopedia_category_display_name(const godot::String &p_name);
	godot::String get_encyclopedia_category_display_name() const;
	void set_disable_exp_level_diff_correction(bool p_v);
	bool get_disable_exp_level_diff_correction() const;
	void set_disable_gold_level_diff_correction(bool p_v);
	bool get_disable_gold_level_diff_correction() const;
	void set_lv0_min_offset(int32_t p_v);
	int32_t get_lv0_min_offset() const;
	void set_lv0_max_offset(int32_t p_v);
	int32_t get_lv0_max_offset() const;
	void set_lv_min_variance(double p_v);
	double get_lv_min_variance() const;
	void set_lv_max_variance(double p_v);
	double get_lv_max_variance() const;
	void set_enemy_min_level(int32_t p_v);
	int32_t get_enemy_min_level() const;
	void set_enemy_max_level(int32_t p_v);
	int32_t get_enemy_max_level() const;
	void set_hide_name_suffix(bool p_v);
	bool get_hide_name_suffix() const;
	void set_hide_name_level(bool p_v);
	bool get_hide_name_level() const;
	void set_ignore_battle_difficulty(bool p_v);
	bool get_ignore_battle_difficulty() const;
	void set_learnable_skills(const godot::TypedArray<SkillLearnEntry> &p_entries);
	godot::TypedArray<SkillLearnEntry> get_learnable_skills() const;
	void set_learnable_masteries(const godot::TypedArray<BattlerMasteryLearnEntry> &p_entries);
	godot::TypedArray<BattlerMasteryLearnEntry> get_learnable_masteries() const;
	void set_initial_jobs(const godot::TypedArray<BattlerInitialJobEntry> &p_entries);
	godot::TypedArray<BattlerInitialJobEntry> get_initial_jobs() const;
	void set_job_change_allowed_tags(const godot::PackedStringArray &p_tags);
	godot::PackedStringArray get_job_change_allowed_tags() const;
	void set_job_lock_tags(const godot::PackedStringArray &p_tags);
	godot::PackedStringArray get_job_lock_tags() const;
	void set_forbidden_job_ids(const godot::PackedStringArray &p_ids);
	godot::PackedStringArray get_forbidden_job_ids() const;
	void set_forbid_job_change(bool p_v);
	bool get_forbid_job_change() const;
	void set_reset_on_new_game_plus(bool p_v);
	bool get_reset_on_new_game_plus() const;
	void set_skill_ids(const godot::PackedStringArray &p_skill_ids);
	godot::PackedStringArray get_skill_ids() const;
	void set_skills(const godot::TypedArray<SkillData> &p_skills);
	godot::TypedArray<SkillData> get_skills() const;
	void set_action_patterns(const godot::TypedArray<EnemyActionPattern> &p_patterns);
	godot::TypedArray<EnemyActionPattern> get_action_patterns() const;
	void set_intimidate_effectiveness(double p_v);
	double get_intimidate_effectiveness() const;
	void set_capture_skill_id(const godot::String &p_id);
	godot::String get_capture_skill_id() const;
	void set_capture_rate(double p_v);
	double get_capture_rate() const;
	void set_eat_skill_id(const godot::String &p_id);
	godot::String get_eat_skill_id() const;
	void set_eat_rate(double p_v);
	double get_eat_rate() const;
	void set_steal_immune(bool p_v);
	bool get_steal_immune() const;
	void set_drop_items(const godot::TypedArray<DropItemEntry> &p_entries);
	godot::TypedArray<DropItemEntry> get_drop_items() const;
	void set_steal_items(const godot::TypedArray<DropItemEntry> &p_entries);
	godot::TypedArray<DropItemEntry> get_steal_items() const;
	void set_item_morph_items(const godot::TypedArray<DropItemEntry> &p_entries);
	godot::TypedArray<DropItemEntry> get_item_morph_items() const;
	void set_enemy_auto_full_heal_interval(int32_t p_turns);
	int32_t get_enemy_auto_full_heal_interval() const;
	void set_enemy_full_heal_block_base(int32_t p_v);
	int32_t get_enemy_full_heal_block_base() const;
	void set_enemy_full_heal_block_growth(double p_v);
	double get_enemy_full_heal_block_growth() const;
	void set_enemy_full_heal_animation_set_id(const godot::String &p_id);
	godot::String get_enemy_full_heal_animation_set_id() const;
	void set_enemy_shield_break_status_id(const godot::String &p_id);
	godot::String get_enemy_shield_break_status_id() const;
	void set_enemy_shield_max(int32_t p_v);
	int32_t get_enemy_shield_max() const;
	void set_enemy_shield_break_animation_set_id(const godot::String &p_id);
	godot::String get_enemy_shield_break_animation_set_id() const;
	void set_scan_immune(bool p_v);
	bool get_scan_immune() const;
	void set_preemptive_rate_bonus(double p_v);
	double get_preemptive_rate_bonus() const;
	void set_jammers(const godot::TypedArray<JammerEntry> &p_entries);
	godot::TypedArray<JammerEntry> get_jammers() const;
};

} // namespace hrpg

#endif // HRPG_BATTLER_DATA_H
