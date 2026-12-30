#ifndef HRPG_SKILL_DATA_H
#define HRPG_SKILL_DATA_H

#include <cstdint>

#include <godot_cpp/classes/ref.hpp>
#include <godot_cpp/classes/resource.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <godot_cpp/variant/packed_string_array.hpp>
#include <godot_cpp/variant/string.hpp>
#include <godot_cpp/variant/typed_array.hpp>

#include "animation_database.h"
#include "battle_action.h"
#include "battle_types.h"
#include "item_cost_entry.h"
#include "jammer_entry.h"
#include "job_database.h"
#include "stat_growth_entry.h"
#include "stat_modifier_profile.h"
#include "stat_reference_entry.h"
#include "status_inflict_entry.h"
#include "status_remove_entry.h"

namespace hrpg {

// エディタおよびゲーム内データベースエディターで編集可能なスキルデータ定義。
class SkillData : public godot::Resource {
	GDCLASS(SkillData, godot::Resource)

private:
	godot::String skill_id = "skill_default";
	godot::String display_name = "Skill";
	godot::String description;
	godot::String use_message = godot::String::utf8("%2 の %1！"); // %1=スキル名, %2=発動者
	int32_t price = 50;                      // アイテム等の購入価格 (G)
	int32_t sell_price = -1;                 // 売却価格 (G) (-1以下=既存の標準売却価格計算を使用)
	int32_t price_var_1 = 0;                 // 購入価格（変数1）
	int32_t price_var_2 = 0;                 // 購入価格（変数2）
	int32_t price_var_3 = 0;                 // 購入価格（変数3）
	int32_t price_item_1 = 0;                // 購入価格（アイテム1）
	int32_t price_item_2 = 0;                // 購入価格（アイテム2）
	int32_t price_item_3 = 0;                // 購入価格（アイテム3）
	int32_t sell_price_var_1 = -1;           // 売却価格（変数1）(-1以下=標準計算)
	int32_t sell_price_var_2 = -1;           // 売却価格（変数2）(-1以下=標準計算)
	int32_t sell_price_var_3 = -1;           // 売却価格（変数3）(-1以下=標準計算)
	int32_t sell_price_item_1 = -1;          // 売却価格（アイテム1）(-1以下=標準計算)
	int32_t sell_price_item_2 = -1;          // 売却価格（アイテム2）(-1以下=標準計算)
	int32_t sell_price_item_3 = -1;          // 売却価格（アイテム3）(-1以下=標準計算)
	int32_t max_possession_count = 0;        // 最大所持数（アイテム種別のみ・0以下=システムDB側を参照）
	godot::String max_possession_tag;        // アイテム最大所持数タグ（アイテム種別のみ・空欄=タグ共有なし）
	int32_t transform_after_use_mode = ITEM_TRANSFORM_DISAPPEAR; // 発動後に変化するか（既定=消滅: 従来互換）
	godot::String transform_after_use_id;    // 変化先ID（アイテムID または 装備ID）
	godot::PackedStringArray learn_skill_ids; // 使用時スキル習得（通常スキル・パッシブのみ）
	godot::TypedArray<StatGrowthEntry> stat_change_entries; // 使用時能力値変化（複数設定可）
	int32_t icon_set_id = -1;                // アイコン設定ID (-1=未設定)
	int32_t icon_pattern_index = 0;          // アイコンパターン番号 (0始まり)

	int32_t action_type = ACTION_TYPE_SKILL_PHYSICAL;
	int32_t damage_type = DAMAGE_TYPE_PHYSICAL;
	int32_t target_scope = TARGET_SCOPE_SINGLE_ENEMY;

	// 攻撃力参照能力値・防御力参照能力値（複数設定・能力値ごとの倍率指定）
	godot::TypedArray<StatReferenceEntry> attack_stat_refs;
	godot::TypedArray<StatReferenceEntry> defense_stat_refs;

	// HPダメージ（攻撃力倍率・防御力倍率へ統合 + 固定威力 + 現在/最大HP割合威力 + 特効/最大ダメージ）
	double attack_power_multiplier = 1.0;
	double defense_power_multiplier = 1.0;
	bool has_explicit_attack_power_multiplier = false;
	bool has_explicit_defense_power_multiplier = false;
	int32_t base_power = 0;
	double current_hp_power_rate = 0.0;
	double max_hp_power_rate = 0.0;
	double hp_damage_consumed_hp_multiplier = 0.0;
	double hp_damage_consumed_mp_multiplier = 0.0;
	double hp_damage_consumed_tp_multiplier = 0.0;
	double hp_damage_consumed_gold_multiplier = 0.0;
	double hp_damage_consumed_var_multiplier = 0.0;
	godot::String hp_effective_condition_id;
	double hp_effective_multiplier = 1.0;
	int32_t hp_max_damage = 0;
	double hp_damage_variance = 0.1; // HPダメージ分散率 (0.2=±20%, 最大1.0=±100%)
	godot::String hp_damage_script;  // HPダメージスクリプト（空欄で既存の設定を適用）

	// MPダメージ（別項目 + 特効/最大ダメージ/分散率）
	double mp_attack_power_multiplier = 0.0;
	double mp_defense_power_multiplier = 0.0;
	int32_t mp_base_power = 0;
	double current_mp_power_rate = 0.0;
	double max_mp_power_rate = 0.0;
	double mp_damage_consumed_hp_multiplier = 0.0;
	double mp_damage_consumed_mp_multiplier = 0.0;
	double mp_damage_consumed_tp_multiplier = 0.0;
	double mp_damage_consumed_gold_multiplier = 0.0;
	double mp_damage_consumed_var_multiplier = 0.0;
	godot::String mp_effective_condition_id;
	double mp_effective_multiplier = 1.0;
	int32_t mp_max_damage = 0;
	double mp_damage_variance = 0.1; // MPダメージ分散率 (0.2=±20%, 最大1.0=±100%)
	godot::String mp_damage_script;  // MPダメージスクリプト（空欄で既存の設定を適用）

	// TPダメージ（別項目 + 特効/最大ダメージ/分散率）
	double tp_attack_power_multiplier = 0.0;
	double tp_defense_power_multiplier = 0.0;
	int32_t tp_base_power = 0;
	double current_tp_power_rate = 0.0;
	double max_tp_power_rate = 0.0;
	double tp_damage_consumed_hp_multiplier = 0.0;
	double tp_damage_consumed_mp_multiplier = 0.0;
	double tp_damage_consumed_tp_multiplier = 0.0;
	double tp_damage_consumed_gold_multiplier = 0.0;
	double tp_damage_consumed_var_multiplier = 0.0;
	godot::String tp_effective_condition_id;
	double tp_effective_multiplier = 1.0;
	double tp_max_damage = 0.0;
	double tp_damage_variance = 0.1; // TPダメージ分散率 (0.2=±20%, 最大1.0=±100%)
	godot::String tp_damage_script;  // TPダメージスクリプト（空欄で既存の設定を適用）

	// コスト（HP/MP/TP/アイテム/所持金）・消費ポイント減少タグ・獲得TP
	int32_t hp_cost = 0;
	double hp_cost_current_rate = 0.0;
	double hp_cost_max_rate = 0.0;
	int32_t hp_cost_min = 0;
	int32_t hp_cost_max = 0;
	godot::TypedArray<ItemCostEntry> item_costs;
	int32_t gold_cost = 0;
	double gold_cost_rate = 0.0;
	int32_t gold_cost_min = 0;
	int32_t gold_cost_max = 0;
	godot::PackedStringArray cost_reduction_tags;
	bool ignore_hp_cost_rate = false;
	bool ignore_mp_cost_rate = false;
	bool ignore_tp_cost_rate = false;
	int32_t mp_cost = 0;
	double mp_cost_current_rate = 0.0;
	double mp_cost_max_rate = 0.0;
	int32_t mp_cost_min = 0;
	int32_t mp_cost_max = 0;
	double tp_cost = 0.0;
	double tp_cost_current_rate = 0.0;
	double tp_cost_max_rate = 0.0;
	double tp_cost_min = 0.0;
	double tp_cost_max = 0.0;
	godot::String var_cost_key;
	int64_t var_cost = 0;
	double var_cost_rate = 0.0;
	int64_t var_cost_min = 0;
	int64_t var_cost_max = 0;
	double tp_gain = 10.0;

	// 旧互換用（非表示）
	double physical_power_multiplier = 0.0;
	double magic_power_multiplier = 0.0;
	double defense_ignore_rate = 0.0;
	double magic_defense_ignore_rate = 0.0;

	// メタル系追加ダメージ量・与ダメージ吸収率・最大値超え回復許可
	int32_t metal_bonus_hp_damage = 0;
	int32_t metal_bonus_mp_damage = 0;
	double metal_bonus_tp_damage = 0.0;
	double hp_damage_drain_rate = 0.0;
	double mp_damage_drain_rate = 0.0;
	double tp_damage_drain_rate = 0.0;
	bool allow_overheal_hp = false;
	bool allow_overheal_mp = false;
	bool allow_overheal_tp = false;

	// 命中・クリティカル・無視・発動制御・計算上書き・かばう関連
	double success_rate = 1.0;
	bool affected_by_hit_rate = true;
	bool can_critical = true;
	double skill_critical_rate = 0.0;
	bool ignore_evasion = false;
	bool ignore_guard = false;
	bool ignore_guard_state = false;
	bool ignore_self_status_resistance = false;
	bool exclude_from_jammer = false;
	int32_t damage_rate_override = DAMAGE_RATE_OVERRIDE_NONE;
	bool usable_on_map = false;
	bool usable_in_battle = true;
	bool usable_in_test_only = false;
	godot::String display_condition_id;
	// アニメーション参照（複数設定可）
	godot::TypedArray<SkillAnimationEntry> animations;
	godot::TypedArray<SkillAnimationEntry> cast_actor_animations;
	godot::TypedArray<SkillAnimationEntry> cast_target_animations;
	// 優先項目: 発動予約 / 報酬率操作 / 逃走 / エンカウント率操作 / 行動消去 / 追撃
	godot::String reserved_skill_id;
	int32_t reserved_skill_turns = 0;
	double exp_gain_rate_modifier = 0.0;
	double gold_gain_rate_modifier = 0.0;
	bool is_escape_skill = false;
	bool is_map_teleport_skill = false;
	bool is_map_escape_skill = false;
	bool forbid_auto_command = false;
	double encounter_rate_modifier = 0.0;
	int32_t encounter_rate_modifier_steps = 0;
	bool clear_actor_remaining_actions = false;
	godot::String followup_skill_id;
	double followup_skill_chance = 0.0;

	// 特殊効果: ものまね / 威嚇 / 捕獲 / ラーニング / 食べる / アイテム変化 / ドロップ・盗む操作
	bool mimic_target_action = false;
	bool mimic_previous_action = false;
	bool exclude_from_mimic = false;
	bool intimidate_target = false;
	bool capture_target = false;
	bool release_captured_skill = false;
	bool learn_target_skills = false;
	bool exclude_from_skill_learning = false;
	bool eat_target = false;
	bool morph_target_to_item = false;
	double drop_rate_modifier = 0.0;
	double steal_trigger_rate = 0.0;
	double steal_success_rate_modifier = 0.0;
	int32_t steal_gold_min = 0; // お金を奪う（敵のみ）最小値
	int32_t steal_gold_max = 0; // お金を奪う（敵のみ）最大値
	bool scan_target = false;   // 対象をみやぶる
	int32_t min_activations = 1;
	int32_t max_activations = 1;
	int32_t extra_activation_skill_type = 0; // 0=なし, 1..3
	bool affected_by_weapon = false;       // 武器特性の影響を受けるか
	bool repeat_by_weapon_count = false;   // 武器の数だけ連撃を行うか
	int32_t action_priority = 0;
	int32_t cover_type = COVER_TYPE_NONE;
	int32_t cover_turns = 1;
	godot::String cover_hp_condition_id;
	double cover_min_hp_rate = 0.0;
	int32_t cover_damage_reduction = 0;
	bool ignore_target_cover = false;

	// 付与属性・属性拡張オプション・スキルタグ
	godot::PackedStringArray element_ids;
	bool invert_element_resistance = false;
	bool random_element_flag = false;
	bool ignore_element_resistance_always = false;
	bool ignore_element_power_bonus = false;
	bool success_rate_depends_on_element_resistance = false;
	godot::PackedStringArray neutralize_resist_element_ids;
	godot::PackedStringArray boost_weakness_element_ids;
	godot::PackedStringArray skill_tags;

	// 対象への状態付与・条件付き状態付与・状態解除・無解除時無効
	godot::TypedArray<StatusInflictEntry> status_inflicts;
	godot::TypedArray<StatusInflictEntry> critical_status_inflicts;
	godot::TypedArray<StatusInflictEntry> weakness_status_inflicts;
	godot::TypedArray<StatusRemoveEntry> status_removes;
	bool invalid_if_no_status_removed = false;

	// 蘇生（行動種別=回復時のみ）＆蘇生時状態付与
	bool revive_target = false;
	bool revive_fail_if_alive = false; // true: 対象が戦闘不能でない場合は命中判定に失敗
	godot::TypedArray<StatusInflictEntry> revive_status_inflicts;

	// 自分への状態付与・状態解除
	godot::TypedArray<StatusInflictEntry> self_status_inflicts;
	godot::TypedArray<StatusRemoveEntry> self_status_removes;

	// クールタイム・開始時クールタイム・戦闘回数クールタイム・クールタイムタグ
	int32_t cooldown_turns = 0;
	int32_t initial_cooldown_turns = 0;
	int32_t battle_cooldown = 0; // 0〜9（戦闘回数単位のクールタイム、0以下=なし）
	godot::String cooldown_tag;

	// スキルスロット制・CP設定（使用スキル・パッシブのみ）
	bool no_skill_slot_required = false;
	int32_t required_cp = 0;
	godot::PackedStringArray skill_slot_forbid_tags;

	// 汎用条件連携（空欄=条件なし）
	godot::String aoe_condition_id;
	godot::String hit_condition_id;
	godot::String use_condition_id;
	godot::String reflect_condition_id;
	godot::String ignore_element_resist_actor_condition_id;
	godot::String ignore_element_resist_target_condition_id;
	godot::String ignore_element_weakness_actor_condition_id;
	godot::String ignore_element_weakness_target_condition_id;
	godot::String ignore_status_resist_actor_condition_id;
	godot::String ignore_status_resist_target_condition_id;
	godot::String ignore_status_weakness_actor_condition_id;
	godot::String ignore_status_weakness_target_condition_id;

	// パッシブスキル用発動条件・効果優先度・非表示フラグ ＆ ステータス変化
	godot::String passive_condition_id;
	godot::TypedArray<JobRequirementEntry> required_jobs_for_passive; // パッシブのみ：発動条件職業一覧
	bool reset_on_new_game_plus = false; // アイテム用：周回時初期化（デフォルトOFF）
	int32_t effect_priority = 0;
	bool is_hidden = false;
	godot::Ref<StatModifierProfile> stat_changes;
	godot::TypedArray<JammerEntry> jammers;

	// コモンイベント呼び出し設定（使用スキル／アイテム用・空欄＝未指定）
	godot::String map_common_event_id;
	godot::String battle_pre_common_event_id;
	godot::String battle_post_common_event_id;

	// 変化戦闘フィールド（状態異常DB参照）＆ 再行動条件 ＆ カットイン使用
	godot::String battle_field_status_id;
	bool react_on_enemy_defeat = false;
	bool react_on_weakness = false;
	bool react_on_critical = false;
	bool use_cutin = false;

	// 旧方式との後方互換フィールド
	godot::PackedStringArray status_effect_ids;
	double status_effect_chance = 1.0;
	int32_t status_effect_duration_override = 0;
	godot::String modifier_id;
	godot::String modifier_name;
	int32_t modifier_stat = STAT_TYPE_NONE;
	double modifier_multiplier = 1.0;
	int32_t modifier_flat_bonus = 0;
	double modifier_flat_rate_bonus = 0.0;
	int32_t modifier_duration = 3;
	double modifier_chance = 1.0;

protected:
	static void _bind_methods();

public:
	SkillData() = default;
	~SkillData() override = default;

	void set_skill_id(const godot::String &p_id);
	godot::String get_skill_id() const;
	void set_display_name(const godot::String &p_name);
	godot::String get_display_name() const;
	void set_description(const godot::String &p_desc);
	godot::String get_description() const;
	void set_use_message(const godot::String &p_msg);
	godot::String get_use_message() const;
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
	void set_max_possession_count(int32_t p_count);
	int32_t get_max_possession_count() const;
	void set_max_possession_tag(const godot::String &p_tag);
	godot::String get_max_possession_tag() const;
	void set_transform_after_use_mode(int32_t p_mode);
	int32_t get_transform_after_use_mode() const;
	void set_transform_after_use_id(const godot::String &p_id);
	godot::String get_transform_after_use_id() const;
	void set_learn_skill_ids(const godot::PackedStringArray &p_ids);
	godot::PackedStringArray get_learn_skill_ids() const;
	void set_stat_change_entries(const godot::TypedArray<StatGrowthEntry> &p_entries);
	godot::TypedArray<StatGrowthEntry> get_stat_change_entries() const;
	void set_icon_set_id(int32_t p_id);
	int32_t get_icon_set_id() const;
	void set_icon_pattern_index(int32_t p_index);
	int32_t get_icon_pattern_index() const;

	void set_action_type(int32_t p_type);
	int32_t get_action_type() const;
	void set_damage_type(int32_t p_type);
	int32_t get_damage_type() const;
	void set_target_scope(int32_t p_scope);
	int32_t get_target_scope() const;

	// 参照能力値・統合HP/MP/TPダメージ・割合コスト
	void set_attack_stat_refs(const godot::TypedArray<StatReferenceEntry> &p_entries);
	godot::TypedArray<StatReferenceEntry> get_attack_stat_refs() const;
	void set_defense_stat_refs(const godot::TypedArray<StatReferenceEntry> &p_entries);
	godot::TypedArray<StatReferenceEntry> get_defense_stat_refs() const;

	void set_attack_power_multiplier(double p_v);
	double get_attack_power_multiplier() const;
	void set_defense_power_multiplier(double p_v);
	double get_defense_power_multiplier() const;
	void set_base_power(int32_t p_power);
	int32_t get_base_power() const;
	void set_current_hp_power_rate(double p_v);
	double get_current_hp_power_rate() const;
	void set_max_hp_power_rate(double p_v);
	double get_max_hp_power_rate() const;
	void set_hp_damage_consumed_hp_multiplier(double p_v);
	double get_hp_damage_consumed_hp_multiplier() const;
	void set_hp_damage_consumed_mp_multiplier(double p_v);
	double get_hp_damage_consumed_mp_multiplier() const;
	void set_hp_damage_consumed_tp_multiplier(double p_v);
	double get_hp_damage_consumed_tp_multiplier() const;
	void set_hp_damage_consumed_gold_multiplier(double p_v);
	double get_hp_damage_consumed_gold_multiplier() const;
	void set_hp_damage_consumed_var_multiplier(double p_v);
	double get_hp_damage_consumed_var_multiplier() const;
	void set_hp_effective_condition_id(const godot::String &p_id);
	godot::String get_hp_effective_condition_id() const;
	void set_hp_effective_multiplier(double p_v);
	double get_hp_effective_multiplier() const;
	void set_hp_max_damage(int32_t p_v);
	int32_t get_hp_max_damage() const;
	void set_hp_damage_variance(double p_v);
	double get_hp_damage_variance() const;
	void set_hp_damage_script(const godot::String &p_script);
	godot::String get_hp_damage_script() const;

	void set_mp_attack_power_multiplier(double p_v);
	double get_mp_attack_power_multiplier() const;
	void set_mp_defense_power_multiplier(double p_v);
	double get_mp_defense_power_multiplier() const;
	void set_mp_base_power(int32_t p_v);
	int32_t get_mp_base_power() const;
	void set_current_mp_power_rate(double p_v);
	double get_current_mp_power_rate() const;
	void set_max_mp_power_rate(double p_v);
	double get_max_mp_power_rate() const;
	void set_mp_damage_consumed_hp_multiplier(double p_v);
	double get_mp_damage_consumed_hp_multiplier() const;
	void set_mp_damage_consumed_mp_multiplier(double p_v);
	double get_mp_damage_consumed_mp_multiplier() const;
	void set_mp_damage_consumed_tp_multiplier(double p_v);
	double get_mp_damage_consumed_tp_multiplier() const;
	void set_mp_damage_consumed_gold_multiplier(double p_v);
	double get_mp_damage_consumed_gold_multiplier() const;
	void set_mp_damage_consumed_var_multiplier(double p_v);
	double get_mp_damage_consumed_var_multiplier() const;
	void set_mp_effective_condition_id(const godot::String &p_id);
	godot::String get_mp_effective_condition_id() const;
	void set_mp_effective_multiplier(double p_v);
	double get_mp_effective_multiplier() const;
	void set_mp_max_damage(int32_t p_v);
	int32_t get_mp_max_damage() const;
	void set_mp_damage_variance(double p_v);
	double get_mp_damage_variance() const;
	void set_mp_damage_script(const godot::String &p_script);
	godot::String get_mp_damage_script() const;

	void set_tp_attack_power_multiplier(double p_v);
	double get_tp_attack_power_multiplier() const;
	void set_tp_defense_power_multiplier(double p_v);
	double get_tp_defense_power_multiplier() const;
	void set_tp_base_power(int32_t p_v);
	int32_t get_tp_base_power() const;
	void set_current_tp_power_rate(double p_v);
	double get_current_tp_power_rate() const;
	void set_max_tp_power_rate(double p_v);
	double get_max_tp_power_rate() const;
	void set_tp_damage_consumed_hp_multiplier(double p_v);
	double get_tp_damage_consumed_hp_multiplier() const;
	void set_tp_damage_consumed_mp_multiplier(double p_v);
	double get_tp_damage_consumed_mp_multiplier() const;
	void set_tp_damage_consumed_tp_multiplier(double p_v);
	double get_tp_damage_consumed_tp_multiplier() const;
	void set_tp_damage_consumed_gold_multiplier(double p_v);
	double get_tp_damage_consumed_gold_multiplier() const;
	void set_tp_damage_consumed_var_multiplier(double p_v);
	double get_tp_damage_consumed_var_multiplier() const;
	void set_tp_effective_condition_id(const godot::String &p_id);
	godot::String get_tp_effective_condition_id() const;
	void set_tp_effective_multiplier(double p_v);
	double get_tp_effective_multiplier() const;
	void set_tp_max_damage(double p_v);
	double get_tp_max_damage() const;
	void set_tp_damage_variance(double p_v);
	double get_tp_damage_variance() const;
	void set_tp_damage_script(const godot::String &p_script);
	godot::String get_tp_damage_script() const;

	void set_hp_cost(int32_t p_cost);
	int32_t get_hp_cost() const;
	void set_hp_cost_current_rate(double p_v);
	double get_hp_cost_current_rate() const;
	void set_hp_cost_max_rate(double p_v);
	double get_hp_cost_max_rate() const;
	void set_hp_cost_min(int32_t p_v);
	int32_t get_hp_cost_min() const;
	void set_hp_cost_max(int32_t p_v);
	int32_t get_hp_cost_max() const;
	void set_item_costs(const godot::TypedArray<ItemCostEntry> &p_entries);
	godot::TypedArray<ItemCostEntry> get_item_costs() const;
	void set_gold_cost(int32_t p_cost);
	int32_t get_gold_cost() const;
	void set_gold_cost_rate(double p_v);
	double get_gold_cost_rate() const;
	void set_gold_cost_min(int32_t p_v);
	int32_t get_gold_cost_min() const;
	void set_gold_cost_max(int32_t p_v);
	int32_t get_gold_cost_max() const;

	void set_metal_bonus_hp_damage(int32_t p_v);
	int32_t get_metal_bonus_hp_damage() const;
	void set_metal_bonus_mp_damage(int32_t p_v);
	int32_t get_metal_bonus_mp_damage() const;
	void set_metal_bonus_tp_damage(double p_v);
	double get_metal_bonus_tp_damage() const;
	void set_hp_damage_drain_rate(double p_v);
	double get_hp_damage_drain_rate() const;
	void set_mp_damage_drain_rate(double p_v);
	double get_mp_damage_drain_rate() const;
	void set_tp_damage_drain_rate(double p_v);
	double get_tp_damage_drain_rate() const;
	void set_allow_overheal_hp(bool p_v);
	bool get_allow_overheal_hp() const;
	void set_allow_overheal_mp(bool p_v);
	bool get_allow_overheal_mp() const;
	void set_allow_overheal_tp(bool p_v);
	bool get_allow_overheal_tp() const;

	void set_cost_reduction_tags(const godot::PackedStringArray &p_tags);
	godot::PackedStringArray get_cost_reduction_tags() const;
	void set_ignore_hp_cost_rate(bool p_v);
	bool get_ignore_hp_cost_rate() const;
	void set_ignore_mp_cost_rate(bool p_v);
	bool get_ignore_mp_cost_rate() const;
	void set_ignore_tp_cost_rate(bool p_v);
	bool get_ignore_tp_cost_rate() const;
	void set_mp_cost(int32_t p_cost);
	int32_t get_mp_cost() const;
	void set_mp_cost_current_rate(double p_v);
	double get_mp_cost_current_rate() const;
	void set_mp_cost_max_rate(double p_v);
	double get_mp_cost_max_rate() const;
	void set_mp_cost_min(int32_t p_v);
	int32_t get_mp_cost_min() const;
	void set_mp_cost_max(int32_t p_v);
	int32_t get_mp_cost_max() const;

	void set_tp_cost(double p_cost);
	double get_tp_cost() const;
	void set_tp_cost_current_rate(double p_v);
	double get_tp_cost_current_rate() const;
	void set_tp_cost_max_rate(double p_v);
	double get_tp_cost_max_rate() const;
	void set_tp_cost_min(double p_v);
	double get_tp_cost_min() const;
	void set_tp_cost_max(double p_v);
	double get_tp_cost_max() const;

	void set_var_cost_key(const godot::String &p_key);
	godot::String get_var_cost_key() const;
	void set_var_cost(int64_t p_cost);
	int64_t get_var_cost() const;
	void set_var_cost_rate(double p_v);
	double get_var_cost_rate() const;
	void set_var_cost_min(int64_t p_v);
	int64_t get_var_cost_min() const;
	void set_var_cost_max(int64_t p_v);
	int64_t get_var_cost_max() const;

	void set_tp_gain(double p_gain);
	double get_tp_gain() const;

	// 旧互換アクセサ
	void set_power_multiplier(double p_multiplier);
	double get_power_multiplier() const;
	void set_physical_power_multiplier(double p_multiplier);
	double get_physical_power_multiplier() const;
	void set_magic_power_multiplier(double p_multiplier);
	double get_magic_power_multiplier() const;
	void set_defense_ignore_rate(double p_rate);
	double get_defense_ignore_rate() const;
	void set_magic_defense_ignore_rate(double p_rate);
	double get_magic_defense_ignore_rate() const;

	void set_success_rate(double p_rate);
	double get_success_rate() const;
	void set_affected_by_hit_rate(bool p_v);
	bool get_affected_by_hit_rate() const;
	void set_can_critical(bool p_v);
	bool get_can_critical() const;
	void set_skill_critical_rate(double p_rate);
	double get_skill_critical_rate() const;
	void set_ignore_evasion(bool p_v);
	bool get_ignore_evasion() const;
	void set_ignore_guard(bool p_v);
	bool get_ignore_guard() const;
	void set_ignore_guard_state(bool p_v);
	bool get_ignore_guard_state() const;
	void set_ignore_self_status_resistance(bool p_v);
	bool get_ignore_self_status_resistance() const;
	void set_exclude_from_jammer(bool p_v);
	bool get_exclude_from_jammer() const;
	void set_damage_rate_override(int32_t p_mode);
	int32_t get_damage_rate_override() const;
	void set_usable_on_map(bool p_v);
	bool get_usable_on_map() const;
	void set_usable_in_battle(bool p_v);
	bool get_usable_in_battle() const;
	void set_usable_in_test_only(bool p_v);
	bool get_usable_in_test_only() const;
	void set_display_condition_id(const godot::String &p_id);
	godot::String get_display_condition_id() const;
	void set_animations(const godot::TypedArray<SkillAnimationEntry> &p_entries);
	godot::TypedArray<SkillAnimationEntry> get_animations() const;
	void set_cast_actor_animations(const godot::TypedArray<SkillAnimationEntry> &p_entries);
	godot::TypedArray<SkillAnimationEntry> get_cast_actor_animations() const;
	void set_cast_target_animations(const godot::TypedArray<SkillAnimationEntry> &p_entries);
	godot::TypedArray<SkillAnimationEntry> get_cast_target_animations() const;
	void set_reserved_skill_id(const godot::String &p_id);
	godot::String get_reserved_skill_id() const;
	void set_reserved_skill_turns(int32_t p_turns);
	int32_t get_reserved_skill_turns() const;
	void set_exp_gain_rate_modifier(double p_v);
	double get_exp_gain_rate_modifier() const;
	void set_gold_gain_rate_modifier(double p_v);
	double get_gold_gain_rate_modifier() const;
	void set_is_escape_skill(bool p_v);
	bool get_is_escape_skill() const;
	void set_is_map_teleport_skill(bool p_v);
	bool get_is_map_teleport_skill() const;
	void set_is_map_escape_skill(bool p_v);
	bool get_is_map_escape_skill() const;
	void set_forbid_auto_command(bool p_v);
	bool get_forbid_auto_command() const;
	void set_encounter_rate_modifier(double p_v);
	double get_encounter_rate_modifier() const;
	void set_encounter_rate_modifier_steps(int32_t p_steps);
	int32_t get_encounter_rate_modifier_steps() const;
	void set_clear_actor_remaining_actions(bool p_v);
	bool get_clear_actor_remaining_actions() const;
	void set_followup_skill_id(const godot::String &p_id);
	godot::String get_followup_skill_id() const;
	void set_followup_skill_chance(double p_v);
	double get_followup_skill_chance() const;
	void set_mimic_target_action(bool p_v);
	bool get_mimic_target_action() const;
	void set_mimic_previous_action(bool p_v);
	bool get_mimic_previous_action() const;
	void set_exclude_from_mimic(bool p_v);
	bool get_exclude_from_mimic() const;
	bool is_mimic_skill() const { return mimic_target_action || mimic_previous_action; }
	void set_intimidate_target(bool p_v);
	bool get_intimidate_target() const;
	void set_capture_target(bool p_v);
	bool get_capture_target() const;
	void set_release_captured_skill(bool p_v);
	bool get_release_captured_skill() const;
	void set_learn_target_skills(bool p_v);
	bool get_learn_target_skills() const;
	void set_exclude_from_skill_learning(bool p_v);
	bool get_exclude_from_skill_learning() const;
	void set_eat_target(bool p_v);
	bool get_eat_target() const;
	void set_morph_target_to_item(bool p_v);
	bool get_morph_target_to_item() const;
	void set_drop_rate_modifier(double p_v);
	double get_drop_rate_modifier() const;
	void set_steal_trigger_rate(double p_v);
	double get_steal_trigger_rate() const;
	void set_steal_success_rate_modifier(double p_v);
	double get_steal_success_rate_modifier() const;
	void set_steal_gold_min(int32_t p_v);
	int32_t get_steal_gold_min() const;
	void set_steal_gold_max(int32_t p_v);
	int32_t get_steal_gold_max() const;
	void set_scan_target(bool p_v);
	bool get_scan_target() const;
	void set_cover_type(int32_t p_type);
	int32_t get_cover_type() const;
	void set_cover_turns(int32_t p_turns);
	int32_t get_cover_turns() const;
	void set_cover_hp_condition_id(const godot::String &p_id);
	godot::String get_cover_hp_condition_id() const;
	void set_cover_min_hp_rate(double p_v);
	double get_cover_min_hp_rate() const;
	void set_cover_damage_reduction(int32_t p_v);
	int32_t get_cover_damage_reduction() const;
	void set_ignore_target_cover(bool p_v);
	bool get_ignore_target_cover() const;
	void set_min_activations(int32_t p_count);
	int32_t get_min_activations() const;
	void set_max_activations(int32_t p_count);
	int32_t get_max_activations() const;
	void set_extra_activation_skill_type(int32_t p_type);
	int32_t get_extra_activation_skill_type() const;
	void set_affected_by_weapon(bool p_v);
	bool get_affected_by_weapon() const;
	void set_repeat_by_weapon_count(bool p_v);
	bool get_repeat_by_weapon_count() const;
	void set_action_priority(int32_t p_priority);
	int32_t get_action_priority() const;

	void set_element_ids(const godot::PackedStringArray &p_elements);
	godot::PackedStringArray get_element_ids() const;
	void set_invert_element_resistance(bool p_v);
	bool get_invert_element_resistance() const;
	void set_random_element_flag(bool p_v);
	bool get_random_element_flag() const;
	void set_ignore_element_resistance_always(bool p_v);
	bool get_ignore_element_resistance_always() const;
	void set_ignore_element_power_bonus(bool p_v);
	bool get_ignore_element_power_bonus() const;
	void set_success_rate_depends_on_element_resistance(bool p_v);
	bool get_success_rate_depends_on_element_resistance() const;
	void set_neutralize_resist_element_ids(const godot::PackedStringArray &p_elements);
	godot::PackedStringArray get_neutralize_resist_element_ids() const;
	void set_boost_weakness_element_ids(const godot::PackedStringArray &p_elements);
	godot::PackedStringArray get_boost_weakness_element_ids() const;
	void set_skill_tags(const godot::PackedStringArray &p_tags);
	godot::PackedStringArray get_skill_tags() const;

	void set_status_inflicts(const godot::TypedArray<StatusInflictEntry> &p_entries);
	godot::TypedArray<StatusInflictEntry> get_status_inflicts() const;
	void set_critical_status_inflicts(const godot::TypedArray<StatusInflictEntry> &p_entries);
	godot::TypedArray<StatusInflictEntry> get_critical_status_inflicts() const;
	void set_weakness_status_inflicts(const godot::TypedArray<StatusInflictEntry> &p_entries);
	godot::TypedArray<StatusInflictEntry> get_weakness_status_inflicts() const;
	void set_status_removes(const godot::TypedArray<StatusRemoveEntry> &p_entries);
	godot::TypedArray<StatusRemoveEntry> get_status_removes() const;
	void set_invalid_if_no_status_removed(bool p_v);
	bool get_invalid_if_no_status_removed() const;

	void set_revive_target(bool p_v);
	bool get_revive_target() const;
	void set_revive_fail_if_alive(bool p_v);
	bool get_revive_fail_if_alive() const;
	void set_revive_status_inflicts(const godot::TypedArray<StatusInflictEntry> &p_entries);
	godot::TypedArray<StatusInflictEntry> get_revive_status_inflicts() const;

	void set_self_status_inflicts(const godot::TypedArray<StatusInflictEntry> &p_entries);
	godot::TypedArray<StatusInflictEntry> get_self_status_inflicts() const;
	void set_self_status_removes(const godot::TypedArray<StatusRemoveEntry> &p_entries);
	godot::TypedArray<StatusRemoveEntry> get_self_status_removes() const;

	void set_cooldown_turns(int32_t p_turns);
	int32_t get_cooldown_turns() const;
	void set_initial_cooldown_turns(int32_t p_turns);
	int32_t get_initial_cooldown_turns() const;
	void set_battle_cooldown(int32_t p_battles);
	int32_t get_battle_cooldown() const;
	void set_cooldown_tag(const godot::String &p_tag);
	godot::String get_cooldown_tag() const;

	// スキルスロット制・CP設定
	void set_no_skill_slot_required(bool p_v);
	bool get_no_skill_slot_required() const;
	void set_required_cp(int32_t p_cp);
	int32_t get_required_cp() const;
	void set_skill_slot_forbid_tags(const godot::PackedStringArray &p_tags);
	godot::PackedStringArray get_skill_slot_forbid_tags() const;

	// 汎用条件連携
	void set_aoe_condition_id(const godot::String &p_id);
	godot::String get_aoe_condition_id() const;
	void set_hit_condition_id(const godot::String &p_id);
	godot::String get_hit_condition_id() const;
	void set_use_condition_id(const godot::String &p_id);
	godot::String get_use_condition_id() const;
	void set_reflect_condition_id(const godot::String &p_id);
	godot::String get_reflect_condition_id() const;
	void set_ignore_element_resist_actor_condition_id(const godot::String &p_id);
	godot::String get_ignore_element_resist_actor_condition_id() const;
	void set_ignore_element_resist_target_condition_id(const godot::String &p_id);
	godot::String get_ignore_element_resist_target_condition_id() const;
	void set_ignore_element_weakness_actor_condition_id(const godot::String &p_id);
	godot::String get_ignore_element_weakness_actor_condition_id() const;
	void set_ignore_element_weakness_target_condition_id(const godot::String &p_id);
	godot::String get_ignore_element_weakness_target_condition_id() const;
	void set_ignore_status_resist_actor_condition_id(const godot::String &p_id);
	godot::String get_ignore_status_resist_actor_condition_id() const;
	void set_ignore_status_resist_target_condition_id(const godot::String &p_id);
	godot::String get_ignore_status_resist_target_condition_id() const;
	void set_ignore_status_weakness_actor_condition_id(const godot::String &p_id);
	godot::String get_ignore_status_weakness_actor_condition_id() const;
	void set_ignore_status_weakness_target_condition_id(const godot::String &p_id);
	godot::String get_ignore_status_weakness_target_condition_id() const;

	// パッシブ用発動条件 ＆ ステータス変化（状態異常と同じ StatModifierProfile）
	void set_passive_condition_id(const godot::String &p_id);
	godot::String get_passive_condition_id() const;
	void set_required_jobs_for_passive(const godot::TypedArray<JobRequirementEntry> &p_reqs);
	godot::TypedArray<JobRequirementEntry> get_required_jobs_for_passive() const;
	void set_reset_on_new_game_plus(bool p_v);
	bool get_reset_on_new_game_plus() const;
	void set_effect_priority(int32_t p_priority);
	int32_t get_effect_priority() const;
	void set_is_hidden(bool p_v);
	bool get_is_hidden() const;
	void set_stat_changes(const godot::Ref<StatModifierProfile> &p_profile);
	godot::Ref<StatModifierProfile> get_stat_changes() const;
	void set_jammers(const godot::TypedArray<JammerEntry> &p_entries);
	godot::TypedArray<JammerEntry> get_jammers() const;
	bool is_passive() const;

	// コモンイベント呼び出し設定（使用スキル／アイテム用）
	void set_map_common_event_id(const godot::String &p_id);
	godot::String get_map_common_event_id() const;
	void set_battle_pre_common_event_id(const godot::String &p_id);
	godot::String get_battle_pre_common_event_id() const;
	void set_battle_post_common_event_id(const godot::String &p_id);
	godot::String get_battle_post_common_event_id() const;

	// 変化戦闘フィールド＆再行動条件
	void set_battle_field_status_id(const godot::String &p_id);
	godot::String get_battle_field_status_id() const;
	void set_react_on_enemy_defeat(bool p_v);
	bool get_react_on_enemy_defeat() const;
	void set_react_on_weakness(bool p_v);
	bool get_react_on_weakness() const;
	void set_react_on_critical(bool p_v);
	bool get_react_on_critical() const;
	void set_use_cutin(bool p_v);
	bool get_use_cutin() const;

	// 旧方式互換アクセサ
	void set_status_effect_ids(const godot::PackedStringArray &p_ids);
	godot::PackedStringArray get_status_effect_ids() const;
	void set_status_effect_chance(double p_chance);
	double get_status_effect_chance() const;
	void set_status_effect_duration_override(int32_t p_turns);
	int32_t get_status_effect_duration_override() const;

	void set_modifier_id(const godot::String &p_id);
	godot::String get_modifier_id() const;
	void set_modifier_name(const godot::String &p_name);
	godot::String get_modifier_name() const;
	void set_modifier_stat(int32_t p_stat);
	int32_t get_modifier_stat() const;
	void set_modifier_multiplier(double p_multiplier);
	double get_modifier_multiplier() const;
	void set_modifier_flat_bonus(int32_t p_bonus);
	int32_t get_modifier_flat_bonus() const;
	void set_modifier_flat_rate_bonus(double p_bonus);
	double get_modifier_flat_rate_bonus() const;
	void set_modifier_duration(int32_t p_duration);
	int32_t get_modifier_duration() const;
	void set_modifier_chance(double p_chance);
	double get_modifier_chance() const;
	bool has_modifier() const;

	godot::Ref<BattleAction> to_battle_action(int32_t p_actor_id, const godot::PackedInt32Array &p_target_ids) const;
};

} // namespace hrpg

#endif // HRPG_SKILL_DATA_H
