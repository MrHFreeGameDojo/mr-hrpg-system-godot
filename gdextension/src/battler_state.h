#ifndef HRPG_BATTLER_STATE_H
#define HRPG_BATTLER_STATE_H

#include <cstdint>
#include <string>
#include <unordered_map>
#include <unordered_set>
#include <utility>
#include <vector>

#include <godot_cpp/classes/ref.hpp>
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/string.hpp>
#include <godot_cpp/variant/typed_array.hpp>

#include "battle_difficulty_database.h"
#include "battle_types.h"
#include "battler_data.h"
#include "condition_database.h"
#include "element_database.h"
#include "equipment_database.h"
#include "game_system_database.h"
#include "jammer_entry.h"
#include "job_database.h"
#include "mastery_database.h"
#include "skill_data.h"
#include "stat_modifier_profile.h"
#include "stat_reference_entry.h"
#include "stat_resistance_calculator.h"
#include "status_effect_database.h"

namespace hrpg {

// 状態異常付与時の能力値スナップショット 1件分
struct StatusEffectSnapshot {
	int32_t target_stat = DEP_STAT_NONE;
	double value = 0.0;
	double rate = 0.0;
};

// 付与中の状態異常インスタンス
struct ActiveStatusEffect {
	godot::Ref<StatusEffectData> data;
	int32_t remaining_turns = 1;
	bool just_applied = false;
	std::vector<StatusEffectSnapshot> snapshots;
};

// 行動回数追加の1プロファイル分の確率判定スペック
struct ExtraActionRollSpec {
	double chance = 0.0;
	int32_t roll_count = 0;
};

// 武器依存追撃の1ソース分の判定スペック（1個の装備／プロファイルにつき1回のみ適用するため source_key で識別）
struct WeaponFollowupTrigger {
	std::string source_key;
	godot::String skill_id;
	double chance = 0.0;
};

// 戦闘中のバトラー1体ごとの動的状態を保持する RefCounted クラス。
// レベル成長・経験値・単体バフ・状態異常DB・将来の装備用 StatModifierProfile を統一管理する。
class BattlerState : public godot::RefCounted {
	GDCLASS(BattlerState, godot::RefCounted)

public:
	static constexpr double ATB_MAX_GAUGE = 100.0;

private:
	godot::Ref<BattlerData> source_data;
	godot::TypedArray<SkillData> resolved_skills;
	godot::PackedStringArray extra_learned_skill_ids;
	godot::PackedStringArray temp_learned_skill_ids; // 戦闘中スキルラーニングによる一時習得スキルID
	godot::PackedStringArray forgotten_skill_ids;
	godot::String captured_skill_id;                 // 捕獲済みスキルID（キャラごと1枠・戦闘終了後も維持）
	godot::String captured_enemy_name;               // 捕獲した敵の表示名
	godot::String custom_display_name;               // 名前入力等で変更された表示名（空欄時は元DB名を使用）
	int32_t instance_id = -1;
	int32_t team = BATTLE_TEAM_PLAYER;

	int32_t current_level = 1;
	int32_t ally_level_cap = 0; // 味方レベル上限（0以下=上限なし、1〜999=経験値/レベルアップ上限）
	int32_t current_experience = 0;

	int32_t current_hp = 1;
	int32_t current_mp = 0;
	double current_tp = 0.0;

	double atb_gauge = 0.0;
	bool is_guarding = false;
	int32_t auto_battle_tactic = AUTO_TACTIC_BALANCED;
	bool auto_battle_enabled = false;
	bool has_acted_this_turn = false;
	bool escaped_from_battle = false;
	bool overwritten_by_summon = false;
	double reward_multiplier = 1.0;      // 旧互換（exp_reward_multiplierと同期）
	double exp_reward_multiplier = 1.0;  // 獲得経験値倍率 (1.0 - 減少率)
	double gold_reward_multiplier = 1.0; // 獲得金額倍率 (1.0 - 減少率)
	bool drop_disabled = false;          // 仲間呼び時ドロップ無効
	bool steal_disabled = false;         // 仲間呼び時盗む無効
	bool item_morph_disabled = false;    // 仲間呼び時アイテム変化無効
	bool has_been_stolen = false;        // 盗み済みフラグ（1体につき盗み成功1回まで）
	int32_t troop_slot_index = -1;
	int32_t formation_row = 0;               // 横列インデックス (0=前列/横1列, 1=後列/横2列, ...)
	int32_t formation_col = 0;               // 縦列インデックス (0..4=縦1列〜縦5列)
	bool back_row_flag = false;              // 後列配置フラグ (formation_row >= 1)
	int32_t stolen_gold_amount = 0;          // 敵専用：この個体が味方から奪った累計金額
	int32_t full_heal_turn_counter = 0;      // 敵専用：HP自動全回復の経過行動ターン数
	double full_heal_block_damage_accum = 0.0; // 敵専用：全回復阻止のための蓄積ダメージ
	int32_t current_shield = 0;              // 敵専用：現在シールド値
	int32_t max_shield = 0;                  // 敵専用：初期（最大）シールド値

	// 単体モディファイア（後方互換）
	std::vector<StatusModifier> active_modifiers;
	// 状態異常データベース由来の状態異常一覧
	std::vector<ActiveStatusEffect> active_status_effects;
	// アイテム等による恒久能力値ボーナス (DependentStatType -> 加算値)
	std::unordered_map<int32_t, int32_t> permanent_stat_bonuses;
	// 装備アイテム (slot_id -> EquipmentData) ＆ 装備順リスト ＆ 補助プロファイル一覧
	std::unordered_map<std::string, godot::Ref<EquipmentData>> equipped_items;
	std::vector<std::string> equipped_slot_order;
	std::vector<godot::Ref<StatModifierProfile>> equipment_profiles;
	godot::PackedStringArray item_slots; // 味方用：アイテムスロット（最大 max_item_slots 個）
	godot::PackedStringArray equipped_skill_slot_ids; // 味方用：スキルスロット装着済みスキル/パッシブID
	godot::Dictionary mastery_levels; // 味方用：極意ID -> 現在レベル (int32_t)
	godot::PackedStringArray extra_learned_mastery_ids; // イベントコマンド等で追加習得した極意ID
	godot::PackedStringArray forgotten_mastery_ids;     // イベントコマンド等で忘却した極意ID
	// 味方用：職業システム動的状態
	godot::Dictionary job_levels;                 // job_id -> int32_t (0=未割振/未習得, 1..999)
	godot::Dictionary job_exps;                   // job_id -> int32_t (職業経験値制用累計/現在EXP)
	godot::PackedStringArray active_job_ids;      // 現在所属中の職業ID（シングル最大1 / マルチ複数）
	godot::Dictionary runtime_job_tag_locks;      // class_tag -> bool (イベントコマンド「職業タグのロック」)
	int32_t job_points = 0;                       // 職業ポイント制：未使用ポイント
	godot::Dictionary job_allocated_points;       // job_id -> int32_t (職業ポイント制で割り振り済みの累計ポイント)
	godot::PackedStringArray unlocked_job_ids_ctx; // セッション側の職業転職許可フラグONリスト

	// パッシブ発動条件評価・自動付与状態・属性耐性クランプ用のコンテキスト（無限再帰防止ガード付き）
	godot::Ref<ConditionDatabase> condition_db_ctx;
	godot::Ref<TagConditionDatabase> tag_condition_db_ctx;
	godot::Ref<StatusEffectDatabase> status_effect_db_ctx;
	godot::Ref<ElementDatabase> element_db_ctx;
	godot::Ref<EquipmentSlotDatabase> equipment_slot_db_ctx;
	godot::Ref<BattleDifficultyData> battle_difficulty_ctx;
	godot::Ref<GameSystemDatabase> system_db_ctx;
	godot::Ref<MasteryDatabase> mastery_db_ctx;
	godot::Ref<JobDatabase> job_db_ctx;
	godot::Ref<StatusEffectData> battle_field_status_ctx;
	godot::Dictionary runtime_flags_ctx;
	int32_t current_turn_ctx = 1;
	mutable bool is_evaluating_passive_condition = false;
	mutable bool is_evaluating_equip_condition = false;
	mutable bool is_evaluating_auto_status = false;
	mutable bool is_evaluating_dependent_stats = false;
	mutable bool weapon_filter_active = false;
	mutable godot::Ref<EquipmentData> active_weapon_filter;

	// クールタイム管理（個別スキルID用・クールタイムタグ共有用 / ターン単位 ＆ 戦闘回数単位）
	struct CooldownEntry {
		int32_t remaining = 0;
		bool just_set = false;
	};
	std::unordered_map<std::string, CooldownEntry> skill_cooldowns;
	std::unordered_map<std::string, CooldownEntry> tag_cooldowns;
	std::unordered_map<std::string, int32_t> skill_battle_cooldowns;
	std::unordered_map<std::string, int32_t> tag_battle_cooldowns;

	struct PrioritizedProfile {
		int32_t priority = 0;
		godot::Ref<StatModifierProfile> profile;
	};

	std::vector<PrioritizedProfile> collect_sorted_profiles() const;
	std::vector<PrioritizedProfile> collect_sorted_profiles_internal(
			bool p_include_all_weapons,
			const godot::Ref<EquipmentData> &p_only_weapon) const;
	std::vector<std::pair<std::string, godot::Ref<EquipmentData>>> get_ordered_equipped_entries() const;
	int32_t compute_leveled_value(int32_t p_base_value, double p_growth_per_level) const;
	ElementResistanceResult compute_element_resistance_result(
			const godot::String &p_element_id,
			bool p_absorb_priority) const;
	int32_t apply_stat_modifiers(
			int32_t p_base_value,
			int32_t p_stat_type,
			double p_profile_rate_sum,
			int32_t p_profile_flat_sum,
			int32_t p_min_value) const;
	double apply_rate_modifiers(
			double p_base_rate,
			int32_t p_stat_type,
			double p_profile_ratio_sum,
			double p_profile_flat_sum,
			double p_min_value,
			double p_max_value) const;

	bool should_apply_battle_difficulty() const;
	int32_t apply_difficulty_stat_rate(int32_t p_value, double p_rate, int32_t p_min_value) const;
	int32_t apply_system_stat_cap(int32_t p_value, int32_t p_dep_stat) const;
	double get_dependent_source_stat_base_value(int32_t p_dep_stat) const;
	double collect_dependent_and_snapshot_bonus_for_stat(int32_t p_target_dep_stat) const;

	template <typename RateFn, typename FlatFn>
	int32_t compute_prioritized_stat(
			int32_t p_base_value,
			int32_t p_stat_type,
			RateFn &&p_rate_fn,
			FlatFn &&p_flat_fn,
			int32_t p_min_value,
			int32_t p_dep_target_stat = DEP_STAT_NONE) const {
		// 性質ごとの計算フェーズへ分離し、適用順序による結果の差異（非可換性）をなくす
		const std::vector<PrioritizedProfile> sorted = collect_sorted_profiles();
		std::vector<StatModifierEntry> modifiers;
		modifiers.reserve(sorted.size() + active_modifiers.size() + 1);

		for (const auto &entry : sorted) {
			if (entry.profile.is_valid()) {
				modifiers.emplace_back(p_rate_fn(entry.profile), static_cast<double>(p_flat_fn(entry.profile)));
			}
		}

		// 単体モディファイア（後方互換）も同一フェーズ規則へ統合
		for (const auto &mod : active_modifiers) {
			if (mod.stat_type == p_stat_type && mod.remaining_turns > 0) {
				if (mod.multiplier != 1.0) {
					modifiers.push_back(StatModifierEntry::from_multiplier(mod.multiplier));
				}
				if (mod.flat_bonus != 0) {
					modifiers.push_back(StatModifierEntry::from_flat(static_cast<double>(mod.flat_bonus)));
				}
			}
		}

		// 2パス方式：能力値依存能力値増減および状態効果量代入を固定値フェーズへ加算
		if (!is_evaluating_dependent_stats && p_dep_target_stat != DEP_STAT_NONE) {
			const double dep_bonus = collect_dependent_and_snapshot_bonus_for_stat(p_dep_target_stat);
			if (dep_bonus != 0.0) {
				modifiers.push_back(StatModifierEntry::from_flat(dep_bonus));
			}
		}

		const int32_t base_with_perm = p_base_value + get_permanent_stat_bonus(p_dep_target_stat);
		const StatCalculationResult calc = StatResistanceCalculator::calculate_stat_phases(
				static_cast<double>(base_with_perm),
				modifiers,
				static_cast<double>(p_min_value));
		return std::max(p_min_value, static_cast<int32_t>(std::lround(calc.final_value)));
	}

	template <typename RatioFn, typename FlatFn>
	double compute_prioritized_rate(
			double p_base_rate,
			int32_t p_stat_type,
			RatioFn &&p_ratio_fn,
			FlatFn &&p_flat_fn,
			double p_min_value,
			double p_max_value) const {
		const std::vector<PrioritizedProfile> sorted = collect_sorted_profiles();
		std::vector<StatModifierEntry> modifiers;
		modifiers.reserve(sorted.size() + active_modifiers.size());

		for (const auto &entry : sorted) {
			if (entry.profile.is_valid()) {
				modifiers.emplace_back(p_ratio_fn(entry.profile), p_flat_fn(entry.profile));
			}
		}

		for (const auto &mod : active_modifiers) {
			if (mod.stat_type == p_stat_type && mod.remaining_turns > 0) {
				if (mod.multiplier != 1.0) {
					modifiers.push_back(StatModifierEntry::from_multiplier(mod.multiplier));
				}
				if (mod.flat_rate_bonus != 0.0) {
					modifiers.push_back(StatModifierEntry::from_flat(mod.flat_rate_bonus));
				}
			}
		}

		return StatResistanceCalculator::calculate_stat_phases(
				p_base_rate,
				modifiers,
				p_min_value,
				p_max_value).final_value;
	}

	void clamp_resources_to_max(bool p_preserve_overheal = true);

	template <typename Func>
	void for_each_profile(Func &&p_func) const {
		const std::vector<PrioritizedProfile> sorted = collect_sorted_profiles();
		for (const auto &entry : sorted) {
			if (entry.profile.is_valid()) {
				p_func(entry.profile);
			}
		}
	}

	template <typename Func>
	void for_each_profile_for_weapon(
			bool p_filter_by_weapon,
			const godot::Ref<EquipmentData> &p_weapon,
			Func &&p_func) const {
		const std::vector<PrioritizedProfile> sorted = collect_sorted_profiles_internal(!p_filter_by_weapon, p_weapon);
		for (const auto &entry : sorted) {
			if (entry.profile.is_valid()) {
				p_func(entry.profile);
			}
		}
	}

protected:
	static void _bind_methods();

public:
	// 武器依存スキルの連撃時、当該武器1個＋武器以外の防具・パッシブ等のみを参照するためのRAIIスコープ
	class ScopedWeaponFilter {
	private:
		const BattlerState *state = nullptr;
		bool applied = false;
		bool prev_active = false;
		godot::Ref<EquipmentData> prev_weapon;

	public:
		ScopedWeaponFilter(const BattlerState *p_state, bool p_enable, const godot::Ref<EquipmentData> &p_weapon)
				: state(p_state), applied(p_state != nullptr && p_enable) {
			if (applied) {
				prev_active = state->weapon_filter_active;
				prev_weapon = state->active_weapon_filter;
				state->weapon_filter_active = true;
				state->active_weapon_filter = p_weapon;
			}
		}
		~ScopedWeaponFilter() {
			if (applied) {
				state->weapon_filter_active = prev_active;
				state->active_weapon_filter = prev_weapon;
			}
		}
		ScopedWeaponFilter(const ScopedWeaponFilter &) = delete;
		ScopedWeaponFilter &operator=(const ScopedWeaponFilter &) = delete;
	};

	// 防御側・対象側ステータス参照時に一時的に武器フィルタを退避解除するRAIIスコープ
	class ScopedWeaponFilterPause {
	private:
		const BattlerState *state = nullptr;
		bool was_active = false;
		godot::Ref<EquipmentData> prev_weapon;

	public:
		explicit ScopedWeaponFilterPause(const BattlerState *p_state)
				: state(p_state), was_active(p_state != nullptr && p_state->weapon_filter_active) {
			if (was_active) {
				prev_weapon = state->active_weapon_filter;
				state->weapon_filter_active = false;
				state->active_weapon_filter.unref();
			}
		}
		~ScopedWeaponFilterPause() {
			if (was_active) {
				state->weapon_filter_active = true;
				state->active_weapon_filter = prev_weapon;
			}
		}
		ScopedWeaponFilterPause(const ScopedWeaponFilterPause &) = delete;
		ScopedWeaponFilterPause &operator=(const ScopedWeaponFilterPause &) = delete;
	};

	BattlerState() = default;
	~BattlerState() override = default;

	void initialize_from_data(const godot::Ref<BattlerData> &p_data, int32_t p_instance_id, int32_t p_team);

	godot::Ref<BattlerData> get_source_data() const;
	void set_condition_context(
			const godot::Ref<ConditionDatabase> &p_cond_db,
			const godot::Ref<TagConditionDatabase> &p_tag_db,
			int32_t p_current_turn);
	void set_database_context(
			const godot::Ref<StatusEffectDatabase> &p_status_db,
			const godot::Ref<ElementDatabase> &p_element_db);
	void set_equipment_slot_database(const godot::Ref<EquipmentSlotDatabase> &p_slot_db);
	godot::Ref<EquipmentSlotDatabase> get_equipment_slot_database() const;
	void set_battle_difficulty(const godot::Ref<BattleDifficultyData> &p_diff);
	godot::Ref<BattleDifficultyData> get_battle_difficulty() const;
	void set_game_system_database(const godot::Ref<GameSystemDatabase> &p_db);
	godot::Ref<GameSystemDatabase> get_game_system_database() const;
	void set_mastery_database(const godot::Ref<MasteryDatabase> &p_db);
	godot::Ref<MasteryDatabase> get_mastery_database() const;
	void set_job_database(const godot::Ref<JobDatabase> &p_db);
	godot::Ref<JobDatabase> get_job_database() const;
	void set_unlocked_job_ids_context(const godot::PackedStringArray &p_ids);
	godot::PackedStringArray get_unlocked_job_ids_context() const;
	void set_battle_field_status(const godot::Ref<StatusEffectData> &p_status);
	godot::Ref<StatusEffectData> get_battle_field_status() const;
	bool has_reverse_damage() const;
	void set_runtime_flags(const godot::Dictionary &p_flags);
	godot::Dictionary get_runtime_flags() const;
	void set_current_turn_context(int32_t p_current_turn);
	bool is_passive_skill_active(const godot::Ref<SkillData> &p_skill) const;
	bool is_equip_condition_met(const godot::Ref<EquipmentData> &p_equip) const;
	void prepare_for_battle_start(int32_t p_instance_id);
	void set_resolved_skills(const godot::TypedArray<SkillData> &p_skills, bool p_refill_resources = true);
	godot::TypedArray<SkillData> get_learned_skills() const;
	godot::TypedArray<SkillData> get_skills() const;
	godot::Ref<SkillData> find_learned_skill_by_id(const godot::String &p_skill_id) const;
	void set_extra_learned_skill_ids(const godot::PackedStringArray &p_ids);
	godot::PackedStringArray get_extra_learned_skill_ids() const;
	void set_temp_learned_skill_ids(const godot::PackedStringArray &p_ids);
	godot::PackedStringArray get_temp_learned_skill_ids() const;
	bool add_temp_learned_skill_id(const godot::String &p_skill_id);
	void commit_temp_learned_skills();
	void clear_temp_learned_skills();
	void set_captured_skill(const godot::String &p_skill_id, const godot::String &p_enemy_name = godot::String());
	void clear_captured_skill();
	godot::String get_captured_skill_id() const;
	godot::String get_captured_enemy_name() const;
	bool has_captured_skill() const;
	void set_forgotten_skill_ids(const godot::PackedStringArray &p_ids);
	godot::PackedStringArray get_forgotten_skill_ids() const;
	bool learn_skill_by_id(const godot::String &p_skill_id);
	bool forget_skill_by_id(const godot::String &p_skill_id);
	int32_t get_instance_id() const;
	int32_t get_team() const;
	void set_custom_display_name(const godot::String &p_name);
	godot::String get_custom_display_name() const;
	godot::String get_display_name() const;

	// レベル・経験値（経験値は味方側のみ有効）
	int32_t get_level() const;
	int32_t get_max_level() const;
	void set_ally_level_cap(int32_t p_cap);
	int32_t get_ally_level_cap() const;
	int32_t get_effective_max_level() const;
	int32_t get_experience() const;
	int64_t get_required_exp_for_next_level() const;
	bool is_ally_character() const;
	int32_t gain_experience(int32_t p_amount);
	int32_t change_level(int32_t p_delta, bool p_reset_exp_on_change = true);
	int32_t set_level_direct(int32_t p_level, bool p_reset_exp_on_change = true);
	void restore_runtime_state(int32_t p_level, int32_t p_experience, int32_t p_hp, int32_t p_mp, double p_tp);
	void copy_level_and_exp_from(const godot::Ref<BattlerState> &p_source);

	// 隊列（横列・縦列・後列判定）
	void set_formation(int32_t p_row, int32_t p_col);
	int32_t get_formation_row() const;
	int32_t get_formation_col() const;
	void set_back_row_active(bool p_active);
	bool is_back_row() const;

	// 現在のリソース値・実効最大値
	int32_t get_current_hp() const;
	int32_t get_max_hp() const;
	int32_t get_current_mp() const;
	int32_t get_max_mp() const;
	double get_current_tp() const;
	int32_t get_max_tp() const;

	// 実効基本ステータス
	int32_t get_effective_attack() const;
	int32_t get_effective_defense() const;
	int32_t get_effective_magic_attack() const;
	int32_t get_effective_magic_defense() const;
	int32_t get_effective_agility() const;

	// 実効カスタム能力値 1～5
	int32_t get_effective_custom_stat_1() const;
	int32_t get_effective_custom_stat_2() const;
	int32_t get_effective_custom_stat_3() const;
	int32_t get_effective_custom_stat_4() const;
	int32_t get_effective_custom_stat_5() const;

	// 実効物理限定4率
	double get_effective_hit_rate() const;
	double get_effective_evasion_rate() const;
	double get_effective_critical_rate() const;
	double get_effective_guard_rate() const;

	// 実効攻撃・回復・コスト・チャージ・狙われ度
	double get_effective_physical_damage_bonus_rate() const;
	double get_effective_magic_damage_bonus_rate() const;
	double get_effective_heal_bonus_rate() const;
	double get_effective_item_effect_rate() const;
	double get_effective_hp_cost_reduction_rate() const;
	double get_effective_hp_cost_reduction_rate_for_tags(const godot::PackedStringArray &p_skill_tags) const;
	double get_effective_mp_cost_reduction_rate() const;
	double get_effective_mp_cost_reduction_rate_for_tags(const godot::PackedStringArray &p_skill_tags) const;
	double get_effective_tp_cost_reduction_rate_for_tags(const godot::PackedStringArray &p_skill_tags) const;
	double get_effective_tp_charge_rate() const;
	double get_effective_target_weight() const;
	int32_t get_effective_mp_cost(int32_t p_base_mp_cost) const;
	int32_t calculate_effective_mp_cost(
			int32_t p_flat,
			double p_current_rate,
			double p_max_rate,
			int32_t p_min,
			int32_t p_max,
			const godot::PackedStringArray &p_skill_tags,
			bool p_ignore_cost_rate = false) const;
	double calculate_effective_tp_cost(
			double p_flat,
			double p_current_rate,
			double p_max_rate,
			double p_min,
			double p_max,
			const godot::PackedStringArray &p_skill_tags,
			bool p_ignore_cost_rate = false) const;
	int32_t calculate_effective_hp_cost(
			int32_t p_flat,
			double p_current_rate,
			double p_max_rate,
			int32_t p_min,
			int32_t p_max,
			const godot::PackedStringArray &p_skill_tags = godot::PackedStringArray(),
			bool p_ignore_cost_rate = false) const;
	int32_t calculate_effective_gold_cost(
			int32_t p_flat,
			double p_rate,
			int32_t p_min,
			int32_t p_max,
			int32_t p_current_gold) const;
	int64_t calculate_effective_var_cost(
			int64_t p_flat,
			double p_rate,
			int64_t p_min,
			int64_t p_max,
			int64_t p_current_var) const;
	int32_t get_effective_skill_hp_cost(const godot::Ref<SkillData> &p_skill) const;
	int32_t get_effective_skill_gold_cost(const godot::Ref<SkillData> &p_skill, int32_t p_current_gold) const;
	int64_t get_effective_skill_var_cost(const godot::Ref<SkillData> &p_skill, int64_t p_current_var) const;
	int32_t get_effective_skill_mp_cost(const godot::Ref<SkillData> &p_skill) const;
	double get_effective_skill_tp_cost(const godot::Ref<SkillData> &p_skill) const;
	double get_stat_value_by_type(int32_t p_stat_type) const;
	double get_dependent_stat_value(int32_t p_dep_stat) const;
	double evaluate_stat_references(const godot::TypedArray<StatReferenceEntry> &p_refs) const;

	// 武器依存HP/MP吸収・攻撃時異常無解除率・自動行動キャンセル率・メタル系・自動付与状態
	double get_effective_weapon_hp_drain_rate() const;
	double get_effective_weapon_hp_drain_rate_for_weapon(bool p_filter_by_weapon, const godot::Ref<EquipmentData> &p_weapon) const;
	double get_effective_weapon_mp_drain_rate() const;
	double get_effective_weapon_mp_drain_rate_for_weapon(bool p_filter_by_weapon, const godot::Ref<EquipmentData> &p_weapon) const;
	double get_effective_no_status_remove_on_attack_rate() const;
	double get_effective_auto_action_cancel_rate() const;
	bool is_metal_body() const;
	int32_t get_effective_metal_bonus_damage() const;
	double get_effective_encounter_reduction_rate() const;
	double get_effective_full_heal_block_resistance() const;
	double get_effective_shield_damage_resistance() const;
	double get_effective_surprise_reduction_rate() const;
	double get_effective_preemptive_bonus_rate() const;
	bool has_disable_shield_reduction_status() const;
	godot::PackedStringArray get_auto_status_ids_from_passives_and_equipment() const;
	std::vector<godot::Ref<StatusEffectData>> get_active_auto_status_data_list() const;

	// 装備・EP・武器欄装備可能スロット解放 管理
	int32_t get_max_ep() const;
	int32_t get_used_ep() const;
	int32_t get_remaining_ep() const;
	godot::PackedStringArray get_unlocked_weapon_slot_ids(const godot::String &p_exclude_slot_id = "") const;
	bool is_slot_locked(const godot::String &p_slot_id) const;
	bool can_equip(const godot::String &p_slot_id, const godot::Ref<EquipmentData> &p_equip) const;
	bool can_equip_ex(const godot::String &p_slot_id, const godot::Ref<EquipmentData> &p_equip, bool p_ignore_lock) const;
	bool equip_item(const godot::String &p_slot_id, const godot::Ref<EquipmentData> &p_equip);
	bool equip_item_force(const godot::String &p_slot_id, const godot::Ref<EquipmentData> &p_equip);
	void unequip_slot(const godot::String &p_slot_id);
	void clear_equipped_items();
	godot::Dictionary get_equipped_items() const;
	std::vector<godot::Ref<EquipmentData>> get_equipped_weapons() const;
	std::vector<std::pair<std::string, godot::Ref<EquipmentData>>> get_equipped_weapon_entries() const;
	int32_t get_equipped_weapon_count() const;
	godot::PackedStringArray get_equipment_granted_skill_ids() const;

	// 味方用：アイテムスロット管理
	int32_t get_max_item_slots() const;
	godot::PackedStringArray get_item_slots() const;
	void set_item_slots(const godot::PackedStringArray &p_slots);
	bool set_item_slot(int32_t p_index, const godot::String &p_item_id);
	godot::String get_item_slot_at(int32_t p_index) const;
	int32_t find_item_slot_index(const godot::String &p_item_id) const;
	void clear_item_slot(int32_t p_index);
	void clear_all_item_slots();
	bool has_item_in_slots(const godot::String &p_item_id) const;
	bool is_item_slot_system_enabled() const;

	// 味方用：CP・スキルスロット制・極意強化管理
	static godot::PackedStringArray parse_tags_csv(const godot::String &p_raw);
	static bool has_overlapping_tag(const godot::PackedStringArray &p_a, const godot::PackedStringArray &p_b);
	bool is_skill_slot_system_enabled() const;
	bool is_skill_slot_cp_enabled() const;
	bool is_skill_eligible_for_slot(const godot::Ref<SkillData> &p_skill) const;
	bool is_skill_active_by_slot(const godot::Ref<SkillData> &p_skill) const;
	int32_t get_equipment_mastery_cp_bonus() const;
	int32_t get_equipment_mastery_bonus(const godot::String &p_mastery_id) const;
	int32_t get_max_cp() const;
	int32_t get_used_mastery_cp() const;
	int32_t get_used_skill_slot_cp() const;
	int32_t get_used_cp() const;
	int32_t get_remaining_cp() const;
	int32_t get_max_skill_slots() const;
	int32_t get_used_skill_slot_count() const;
	godot::PackedStringArray get_equipped_skill_slot_ids() const;
	void set_equipped_skill_slot_ids(const godot::PackedStringArray &p_ids);
	bool has_skill_in_slot(const godot::String &p_skill_id) const;
	godot::Dictionary check_skill_slot_equip(const godot::String &p_skill_id) const;
	bool equip_skill_slot(const godot::String &p_skill_id);
	bool unequip_skill_slot(const godot::String &p_skill_id);
	void clear_skill_slots();
	godot::Dictionary sanitize_skill_slots();

	int32_t get_raw_mastery_level(const godot::String &p_mastery_id) const;
	int32_t get_mastery_level(const godot::String &p_mastery_id) const;
	void set_mastery_level(const godot::String &p_mastery_id, int32_t p_level);
	godot::Dictionary get_mastery_levels_for_save() const;
	void restore_mastery_levels(const godot::Dictionary &p_dict);
	void clear_mastery_levels();
	void set_extra_learned_mastery_ids(const godot::PackedStringArray &p_ids);
	godot::PackedStringArray get_extra_learned_mastery_ids() const;
	void set_forgotten_mastery_ids(const godot::PackedStringArray &p_ids);
	godot::PackedStringArray get_forgotten_mastery_ids() const;
	void learn_mastery(const godot::String &p_mastery_id);
	void forget_mastery(const godot::String &p_mastery_id);
	godot::PackedStringArray get_equipment_granted_mastery_ids() const;
	godot::PackedStringArray get_unlocked_mastery_ids() const;
	godot::Dictionary sanitize_masteries();
	bool are_mastery_requirements_met(const godot::String &p_mastery_id) const;
	godot::PackedStringArray get_mastery_learned_skill_ids() const;

	// 味方用：職業システム API
	int32_t get_job_system_mode() const;
	bool is_job_system_enabled() const;
	bool is_job_multiclass() const;
	bool is_job_point_mode() const;
	bool is_job_exp_mode() const;
	int32_t get_job_level(const godot::String &p_job_id) const;
	int32_t get_raw_job_level(const godot::String &p_job_id) const;
	void set_job_level_direct(const godot::String &p_job_id, int32_t p_level);
	int32_t get_job_exp(const godot::String &p_job_id) const;
	void set_job_exp(const godot::String &p_job_id, int32_t p_exp);
	int32_t gain_job_exp(const godot::String &p_job_id, int32_t p_amount);
	godot::PackedStringArray get_active_job_ids() const;
	void set_active_job_ids(const godot::PackedStringArray &p_ids);
	void sync_multiclass_active_jobs();
	bool is_job_active(const godot::String &p_job_id) const;
	int32_t get_job_points() const;
	int32_t get_max_job_points() const;
	int32_t get_max_job_points_for_level(int32_t p_level) const;
	void set_job_points(int32_t p_points);
	void add_job_points(int32_t p_delta);
	int32_t get_used_job_points() const;
	int32_t get_allocated_job_count() const;
	int32_t get_allocated_job_count_for_tag(const godot::String &p_tag) const;
	int32_t get_job_level_cap_for_job(const godot::String &p_job_id) const;
	void set_runtime_job_tag_lock(const godot::String &p_tag, bool p_locked);
	bool is_job_tag_locked(const godot::String &p_tag) const;
	bool is_job_locked(const godot::String &p_job_id) const;
	godot::Dictionary get_runtime_job_tag_locks_for_save() const;
	void restore_runtime_job_tag_locks(const godot::Dictionary &p_dict);
	bool are_job_requirements_met(const godot::TypedArray<JobRequirementEntry> &p_reqs) const;
	godot::Dictionary check_job_change(const godot::String &p_job_id, bool p_ignore_unlock_or_req = false) const;
	bool set_job_active(const godot::String &p_job_id, bool p_active, bool p_force = false);
	godot::Dictionary check_job_point_allocate(const godot::String &p_job_id) const;
	bool allocate_job_point_level(const godot::String &p_job_id);
	bool deallocate_job_point_level(const godot::String &p_job_id);
	int32_t reset_all_job_points();
	godot::Dictionary get_job_levels_for_save() const;
	void restore_job_levels(const godot::Dictionary &p_dict);
	godot::Dictionary get_job_exps_for_save() const;
	void restore_job_exps(const godot::Dictionary &p_dict);
	godot::Dictionary get_job_allocated_points_for_save() const;
	void restore_job_allocated_points(const godot::Dictionary &p_dict);
	godot::PackedStringArray get_effective_job_ids_for_stats() const;
	godot::PackedStringArray get_job_learned_skill_ids() const;
	godot::PackedStringArray get_job_learned_mastery_ids() const;
	int32_t get_job_learn_reference_level(const godot::Ref<JobData> &p_job) const;

	// 行動優先度・連続行動・スキル種別発動回数増加
	int32_t get_effective_action_priority() const;
	int32_t get_extra_action_guaranteed_total() const;
	std::vector<ExtraActionRollSpec> get_extra_action_roll_specs() const;
	int32_t get_extra_skill_activations(int32_t p_skill_type) const;

	// 被ダメージ軽減・クリティカル無効・状態異常ターン増減
	double get_effective_physical_damage_reduction_rate() const;
	double get_effective_magic_damage_reduction_rate() const;
	double get_effective_critical_nullify_rate() const;
	int32_t get_effective_inflict_status_turn_bonus() const;
	int32_t get_effective_receive_status_turn_reduction() const;

	// 反射・武器依存無視
	double get_effective_physical_damage_reflect_rate() const;
	double get_effective_magic_damage_reflect_rate() const;
	bool get_ignore_weapon_evasion() const;
	bool get_ignore_weapon_evasion_for_weapon(bool p_filter_by_weapon, const godot::Ref<EquipmentData> &p_weapon) const;
	bool get_ignore_weapon_guard() const;
	bool get_ignore_weapon_guard_for_weapon(bool p_filter_by_weapon, const godot::Ref<EquipmentData> &p_weapon) const;
	double get_effective_physical_skill_reflect_rate() const;
	double get_effective_magic_skill_reflect_rate() const;

	// 属性耐性・属性威力・状態異常耐性・属性弱点影響減少率
	double get_element_resistance(const godot::String &p_element_id) const;
	double get_element_resistance_ex(const godot::String &p_element_id, bool p_absorb_priority) const;
	double get_element_damage_multiplier(const godot::String &p_element_id) const;
	double get_element_damage_multiplier_ex(const godot::String &p_element_id, bool p_absorb_priority) const;
	double get_element_power_bonus(const godot::String &p_element_id) const;
	double get_status_resistance(const godot::String &p_status_id) const;
	double get_effective_element_weakness_reduction_rate() const;

	// タグ・攻撃時属性/状態・報酬・報酬増加率
	godot::PackedStringArray get_effective_skill_tags() const;
	bool has_skill_tag(const godot::String &p_tag) const;
	godot::PackedStringArray get_equipment_tags() const;
	bool has_equipment_tag(const godot::String &p_tag) const;
	godot::PackedStringArray get_attack_element_ids() const;
	godot::TypedArray<StatusInflictEntry> get_attack_status_inflicts() const;
	godot::PackedStringArray get_profile_attack_element_ids() const;
	godot::PackedStringArray get_profile_attack_element_ids_for_weapon(bool p_filter_by_weapon, const godot::Ref<EquipmentData> &p_weapon) const;
	godot::TypedArray<StatusInflictEntry> get_profile_attack_status_inflicts() const;
	godot::TypedArray<StatusInflictEntry> get_profile_attack_status_inflicts_for_weapon(bool p_filter_by_weapon, const godot::Ref<EquipmentData> &p_weapon) const;
	std::vector<WeaponFollowupTrigger> get_weapon_followup_triggers() const;
	int32_t get_effective_reward_exp() const;
	int32_t get_effective_reward_gold() const;
	double get_effective_exp_gain_bonus_rate() const;
	double get_effective_gold_gain_bonus_rate() const;
	double get_effective_drop_rate_bonus_rate() const;
	int32_t get_effective_steal_bonus_count() const;
	double get_effective_steal_bonus_rate() const;

	// 無敵・全滅状態・防御フラグ・回避係数・行動制限
	bool is_invincible() const;
	bool is_in_wipe_state() const;
	bool is_defeated_or_wiped() const;
	bool is_effective_guarding() const;
	double get_effective_guard_damage_multiplier() const;
	godot::String get_effective_guard_se_override_id() const;
	int32_t get_effective_evasion_coefficient(int32_t p_damage_type) const;
	void get_effective_action_restriction(int32_t &r_mode, double &r_chance) const;
	std::vector<godot::Ref<StatusEffectData>> get_active_status_data_list() const;
	std::vector<godot::Ref<StatusEffectData>> get_removable_status_data_list() const;
	// 有効なジャマーを「バトラー（共通） → パッシブスキル → 状態異常」の決定論的順序で収集する
	std::vector<godot::Ref<JammerEntry>> collect_active_jammers() const;
	godot::String format_status_message(const godot::String &p_template, const godot::String &p_status_name) const;

	// 恒久能力値ボーナス（アイテム使用時能力値変化など）
	int32_t add_permanent_stat_bonus(int32_t p_dep_stat, int32_t p_delta);
	int32_t get_permanent_stat_bonus(int32_t p_dep_stat) const;
	godot::Dictionary get_permanent_stat_bonuses_for_save() const;
	void restore_permanent_stat_bonuses(const godot::Dictionary &p_dict);
	static godot::String get_dependent_stat_display_name(int32_t p_dep_stat);

	// 装備プロファイル（将来拡張用）
	void add_equipment_profile(const godot::Ref<StatModifierProfile> &p_profile);
	void clear_equipment_profiles();

	// 状態異常・単体モディファイア・クールタイム管理
	void add_or_refresh_status_effect(const godot::Ref<StatusEffectData> &p_status, int32_t p_turns, bool p_just_applied = false);
	void add_or_refresh_status_effect_ex(
			const godot::Ref<StatusEffectData> &p_status,
			int32_t p_turns,
			bool p_just_applied = false,
			int32_t p_snapshot_target_stat = DEP_STAT_NONE,
			double p_snapshot_value = 0.0);
	void add_or_refresh_status_effect_snapshots(
			const godot::Ref<StatusEffectData> &p_status,
			int32_t p_turns,
			bool p_just_applied,
			const std::vector<StatusEffectSnapshot> &p_snapshots);
	void add_or_refresh_status_effect_snapshots_array(
			const godot::Ref<StatusEffectData> &p_status,
			int32_t p_turns,
			bool p_just_applied,
			const godot::Array &p_snapshots);
	bool has_status_effect(const godot::String &p_status_id) const;
	bool remove_status_effect(const godot::String &p_status_id);
	bool remove_status_effect_with_name(const godot::String &p_status_id, godot::String &r_removed_name);
	bool remove_status_effect_with_data(
			const godot::String &p_status_id,
			godot::Ref<StatusEffectData> &r_removed_data,
			godot::String &r_removed_name);
	void apply_cooldown(const godot::String &p_skill_id, const godot::String &p_cooldown_tag, int32_t p_turns, bool p_just_set = true);
	int32_t get_action_remaining_cooldown(const godot::String &p_skill_id, const godot::String &p_cooldown_tag) const;
	int32_t get_skill_remaining_cooldown(const godot::Ref<SkillData> &p_skill) const;
	void apply_battle_cooldown(const godot::String &p_skill_id, const godot::String &p_cooldown_tag, int32_t p_battles);
	int32_t get_action_remaining_battle_cooldown(const godot::String &p_skill_id, const godot::String &p_cooldown_tag) const;
	int32_t get_skill_remaining_battle_cooldown(const godot::Ref<SkillData> &p_skill) const;
	void tick_battle_cooldowns_on_battle_end();
	godot::Dictionary get_battle_cooldowns_for_save() const;
	void restore_battle_cooldowns(const godot::Dictionary &p_dict);
	bool can_use_skill(const godot::Ref<SkillData> &p_skill) const;
	void tick_cooldowns_on_turn_end();
	void add_or_refresh_modifier(const StatusModifier &p_modifier);
	void apply_modifier(
			const godot::String &p_id,
			const godot::String &p_display_name,
			int32_t p_stat_type,
			double p_multiplier,
			int32_t p_flat_bonus,
			int32_t p_duration,
			bool p_just_applied = false,
			double p_flat_rate_bonus = 0.0);
	bool remove_modifier(const godot::String &p_modifier_id);
	void clear_modifiers();
	std::vector<godot::String> tick_modifiers_on_turn_end();
	std::vector<godot::String> tick_modifiers_on_turn_end_detailed(
			std::vector<godot::Ref<StatusEffectData>> &r_expired_statuses,
			std::vector<godot::String> &r_persist_messages);
	std::vector<godot::String> tick_status_effects_for_timing(
			int32_t p_end_timing,
			std::vector<godot::Ref<StatusEffectData>> &r_expired_statuses,
			std::vector<godot::String> &r_persist_messages);
	godot::Array get_active_modifiers(bool p_include_hidden = false) const;
	godot::PackedStringArray remove_statuses_on_map_move();
	godot::PackedStringArray remove_statuses_on_battle_end();

	// ターン終了時の HP / MP / TP 自動回復（マイナス指定時はダメージ/減少）
	void apply_turn_end_regeneration(int32_t &r_hp_delta, int32_t &r_mp_delta);
	void apply_turn_end_regeneration_detailed(
			int32_t &r_hp_delta,
			int32_t &r_mp_delta,
			double &r_tp_delta,
			bool &r_auto_revived,
			std::vector<godot::Ref<StatusEffectData>> &r_auto_removed_statuses);

	// 被弾時 HP / MP / TP 回復（プラス=回復、マイナス=ダメージ、属性耐性連動）
	void apply_on_hit_recovery(
			int32_t p_hp_damage_taken,
			int32_t &r_hp_delta,
			int32_t &r_mp_delta,
			double &r_tp_delta,
			bool &r_auto_revived,
			std::vector<godot::Ref<StatusEffectData>> &r_auto_removed_statuses);

	// 状態フラグ
	bool is_alive() const;
	bool is_escaped() const;
	void set_escaped_from_battle(bool p_escaped);
	bool is_knocked_out() const;
	void set_reward_multiplier(double p_mult);
	double get_reward_multiplier() const;
	void set_exp_reward_multiplier(double p_mult);
	double get_exp_reward_multiplier() const;
	void set_gold_reward_multiplier(double p_mult);
	double get_gold_reward_multiplier() const;
	void set_drop_disabled(bool p_disabled);
	bool is_drop_disabled() const;
	void set_steal_disabled(bool p_disabled);
	bool is_steal_disabled() const;
	void set_item_morph_disabled(bool p_disabled);
	bool is_item_morph_disabled() const;
	void set_has_been_stolen(bool p_stolen);
	bool get_has_been_stolen() const;
	void set_troop_slot_index(int32_t p_slot_index);
	int32_t get_troop_slot_index() const;
	void add_stolen_gold(int32_t p_amount);
	int32_t get_stolen_gold_amount() const;
	int32_t get_current_shield() const;
	int32_t get_max_shield() const;
	void set_current_shield(int32_t p_v);
	void reset_shield_to_max();
	int32_t get_full_heal_block_threshold() const;
	int32_t get_full_heal_turn_counter() const;
	double get_full_heal_block_damage_accum() const;
	void record_full_heal_block_damage(int32_t p_hp_damage);
	void advance_enemy_full_heal_turn(bool &r_triggered, bool &r_blocked, int32_t &r_healed_amount);
	void transform_to(
			const godot::Ref<BattlerData> &p_new_data,
			int32_t p_hp_mp_mode,
			const godot::TypedArray<SkillData> &p_resolved_skills);
	bool get_is_guarding() const;
	void set_is_guarding(bool p_guarding);
	void set_auto_battle_tactic(int32_t p_tactic);
	int32_t get_auto_battle_tactic() const;
	void set_auto_battle_enabled(bool p_enabled);
	bool get_auto_battle_enabled() const;
	bool is_always_auto_battle() const;
	bool is_overwritten_by_summon() const;
	void set_overwritten_by_summon(bool p_overwritten);
	bool get_has_acted_this_turn() const;
	void set_has_acted_this_turn(bool p_acted);

	// ステータス変更操作
	void full_recover();
	int32_t change_hp_by_event(int32_t p_delta, bool p_allow_knockout);
	int32_t change_mp_by_event(int32_t p_delta);
	double change_tp_by_event(double p_delta);
	godot::Array get_active_status_effects_for_save() const;
	int32_t apply_damage(int32_t p_amount);
	int32_t apply_damage_detailed(
			int32_t p_amount,
			bool &r_auto_revived,
			std::vector<godot::Ref<StatusEffectData>> &r_auto_removed_statuses);
	void force_knockout(
			bool &r_auto_revived,
			std::vector<godot::Ref<StatusEffectData>> &r_auto_removed_statuses);
	int32_t apply_heal(int32_t p_amount);
	int32_t apply_heal_ex(int32_t p_amount, bool p_allow_overheal);
	int32_t revive(int32_t p_hp_amount);
	int32_t apply_mp_change(int32_t p_delta);
	int32_t apply_mp_change_ex(int32_t p_delta, bool p_allow_overheal);
	double apply_tp_change(double p_delta);
	double apply_tp_change_ex(double p_delta, bool p_allow_overheal);
	bool can_pay_cost(int32_t p_mp_cost, double p_tp_cost) const;
	int32_t consume_hp(int32_t p_amount);
	int32_t consume_mp(int32_t p_amount);
	double consume_tp(double p_amount);
	double add_tp(double p_amount);

	// ATB ゲージ操作
	double get_atb_gauge() const;
	double get_atb_ratio() const;
	bool is_atb_ready() const;
	void advance_atb(double p_delta, double p_speed_scale);
	void reset_atb();
	void set_atb_gauge(double p_value);
	void consume_atb_with_multiplier(double p_cost_multiplier);
	void set_atb_gauge_full();

	// UI 同期スナップショット
	godot::Dictionary to_snapshot_dictionary() const;
};

} // namespace hrpg

#endif // HRPG_BATTLER_STATE_H
