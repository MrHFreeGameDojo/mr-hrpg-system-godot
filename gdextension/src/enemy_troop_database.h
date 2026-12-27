#ifndef HRPG_ENEMY_TROOP_DATABASE_H
#define HRPG_ENEMY_TROOP_DATABASE_H

#include <cstdint>

#include <godot_cpp/classes/ref.hpp>
#include <godot_cpp/classes/resource.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_float64_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <godot_cpp/variant/packed_string_array.hpp>
#include <godot_cpp/variant/string.hpp>
#include <godot_cpp/variant/typed_array.hpp>
#include <godot_cpp/variant/vector2.hpp>

#include "battle_types.h"

namespace hrpg {

// 敵グループのランダム敵リスト（ランダムグループ1〜3）1件分のエントリ。
class EnemyTroopRandomEntry : public godot::Resource {
	GDCLASS(EnemyTroopRandomEntry, godot::Resource)

private:
	godot::String enemy_id;
	double weight = 1.0;

protected:
	static void _bind_methods();

public:
	EnemyTroopRandomEntry() = default;
	~EnemyTroopRandomEntry() override = default;

	void set_enemy_id(const godot::String &p_id);
	godot::String get_enemy_id() const;

	void set_weight(double p_weight);
	double get_weight() const;
};

// 敵グループ連戦の条件1件分。
class EnemyTroopChainCondition : public godot::Resource {
	GDCLASS(EnemyTroopChainCondition, godot::Resource)

private:
	int32_t condition_type = CHAIN_COND_PROBABILITY;
	double probability = 1.0; // A値の確率 (0.0〜1.0)
	int32_t value_a = 0;      // B値 / C値 / D値 / F値 / G値 / H値
	int32_t value_b = 1;      // E値 / I値
	godot::String flag_key;   // フラグが ON / OFF 時のフラグキー

protected:
	static void _bind_methods();

public:
	EnemyTroopChainCondition() = default;
	~EnemyTroopChainCondition() override = default;

	void set_condition_type(int32_t p_type);
	int32_t get_condition_type() const;
	void set_probability(double p_prob);
	double get_probability() const;
	void set_value_a(int32_t p_v);
	int32_t get_value_a() const;
	void set_value_b(int32_t p_v);
	int32_t get_value_b() const;
	void set_flag_key(const godot::String &p_key);
	godot::String get_flag_key() const;

	bool evaluate(int32_t p_chain_count, int32_t p_current_turn, const godot::Dictionary &p_flags, double p_rand_01) const;
};

// 敵グループ連戦の1設定分（複数条件AND＋再戦先敵グループ＋連戦前後コモン）。
class EnemyTroopChainEntry : public godot::Resource {
	GDCLASS(EnemyTroopChainEntry, godot::Resource)

private:
	godot::TypedArray<EnemyTroopChainCondition> conditions;
	godot::String next_troop_id;
	godot::String pre_common_event_id;
	godot::String post_common_event_id;

protected:
	static void _bind_methods();

public:
	EnemyTroopChainEntry() = default;
	~EnemyTroopChainEntry() override = default;

	void set_conditions(const godot::TypedArray<EnemyTroopChainCondition> &p_conditions);
	godot::TypedArray<EnemyTroopChainCondition> get_conditions() const;
	void set_next_troop_id(const godot::String &p_id);
	godot::String get_next_troop_id() const;
	void set_pre_common_event_id(const godot::String &p_id);
	godot::String get_pre_common_event_id() const;
	void set_post_common_event_id(const godot::String &p_id);
	godot::String get_post_common_event_id() const;

	bool evaluate_conditions(int32_t p_chain_count, int32_t p_current_turn, const godot::Dictionary &p_flags) const;
};

// 敵グループ1件の定義。
// 初期出現する敵キャラは最大10体まで設定可能（同一敵キャラの重複指定・ランダムグループ1〜3指定可）。
// 後続の「仲間呼び」機能を見据え、敵キャラの最大出現数上限 (max_enemy_count: 1〜10) も保持する。
class EnemyTroopData : public godot::Resource {
	GDCLASS(EnemyTroopData, godot::Resource)

public:
	static constexpr int32_t MAX_TROOP_ENEMIES = 10;
	static constexpr const char *RANDOM_GROUP_1_TOKEN = "__random_group_1__";
	static constexpr const char *RANDOM_GROUP_2_TOKEN = "__random_group_2__";
	static constexpr const char *RANDOM_GROUP_3_TOKEN = "__random_group_3__";

private:
	godot::String troop_id = "troop_1";
	godot::String display_name = godot::String::utf8("新規敵グループ");
	godot::PackedStringArray enemy_ids;
	godot::PackedFloat64Array enemy_spawn_rates;
	godot::PackedFloat64Array enemy_x_positions;
	godot::PackedFloat64Array enemy_y_positions;
	godot::PackedInt32Array enemy_rows; // 明示的な横列設定 (-1=自動判定, 0=前列/横1列, 1=後列/横2列, ...)
	godot::PackedInt32Array enemy_cols; // 明示的な縦列設定 (-1=自動判定, 0..4=縦1列〜縦5列)
	double row_tolerance_y = 48.0;      // 横列自動判定のY座標許容幅（しきい値）
	double col_tolerance_x = 90.0;      // 縦列自動判定のX座標許容幅（千鳥配置吸収用しきい値）
	godot::PackedInt32Array enemy_level_override_fixed;
	godot::PackedStringArray enemy_level_override_var_keys;
	int32_t max_enemy_count = 10;
	double escape_success_rate = 1.0;
	bool escape_affected_by_enemy_level = false;
	godot::TypedArray<EnemyTroopRandomEntry> random_group_1;
	godot::TypedArray<EnemyTroopRandomEntry> random_group_2;
	godot::TypedArray<EnemyTroopRandomEntry> random_group_3;

	// コモンイベント呼び出し設定（空欄＝未指定）
	godot::String common_event_battle_start;
	godot::String common_event_battle_end;
	godot::String common_event_turn_start;
	godot::String common_event_turn_end;
	godot::String common_event_action_start;
	godot::String common_event_action_end;
	godot::String common_event_ko;

	// 勝利条件・ターン経過判定
	int32_t victory_condition = TROOP_VICTORY_ALL_ENEMIES;
	godot::PackedInt32Array victory_target_slot_indices;
	int32_t turn_limit_result = TROOP_TURN_RESULT_VICTORY;
	int32_t turn_limit_turns = 0;

	// 連戦設定（複数設定可）＆ 連戦終了後コモン
	godot::TypedArray<EnemyTroopChainEntry> chain_entries;
	godot::String common_event_chain_end;

	// 職業経験値（職業経験値制でのみ有効）
	int32_t job_exp_level_cap = 0;  // 0以下=上限なし
	int32_t reward_job_exp = 0;

protected:
	static void _bind_methods();

public:
	EnemyTroopData() = default;
	~EnemyTroopData() override = default;

	static godot::String get_random_group_token(int32_t p_group_index);
	static int32_t get_random_group_index_from_token(const godot::String &p_token);
	static godot::String get_random_group_display_name(int32_t p_group_index);

	void set_troop_id(const godot::String &p_id);
	godot::String get_troop_id() const;

	void set_display_name(const godot::String &p_name);
	godot::String get_display_name() const;

	void set_enemy_ids(const godot::PackedStringArray &p_ids);
	godot::PackedStringArray get_enemy_ids() const;

	void set_enemy_spawn_rates(const godot::PackedFloat64Array &p_rates);
	godot::PackedFloat64Array get_enemy_spawn_rates() const;

	void set_enemy_spawn_rate(int32_t p_index, double p_rate);
	double get_enemy_spawn_rate(int32_t p_index) const;

	void set_enemy_x_positions(const godot::PackedFloat64Array &p_xs);
	godot::PackedFloat64Array get_enemy_x_positions() const;

	void set_enemy_y_positions(const godot::PackedFloat64Array &p_ys);
	godot::PackedFloat64Array get_enemy_y_positions() const;

	void set_enemy_position(int32_t p_index, double p_x, double p_y);
	void set_enemy_x(int32_t p_index, double p_x);
	void set_enemy_y(int32_t p_index, double p_y);
	double get_enemy_x(int32_t p_index) const;
	double get_enemy_y(int32_t p_index) const;
	godot::Vector2 get_enemy_position(int32_t p_index) const;
	bool has_custom_enemy_position(int32_t p_index) const;

	// 横列・縦列の明示設定（-1=座標から自動判定）および自動判定許容幅
	void set_enemy_rows(const godot::PackedInt32Array &p_rows);
	godot::PackedInt32Array get_enemy_rows() const;
	void set_enemy_cols(const godot::PackedInt32Array &p_cols);
	godot::PackedInt32Array get_enemy_cols() const;
	void set_enemy_row(int32_t p_index, int32_t p_row);
	int32_t get_enemy_row(int32_t p_index) const;
	void set_enemy_col(int32_t p_index, int32_t p_col);
	int32_t get_enemy_col(int32_t p_index) const;
	void set_enemy_formation(int32_t p_index, int32_t p_row, int32_t p_col);
	void reset_enemy_formations_to_auto();
	void set_row_tolerance_y(double p_v);
	double get_row_tolerance_y() const;
	void set_col_tolerance_x(double p_v);
	double get_col_tolerance_x() const;

	// デフォルト基準座標 / 千鳥配置自動整列 / 自動判定＋明示設定優先の実効列取得
	static godot::Vector2 get_default_slot_position_static(int32_t p_slot_index);
	static int32_t get_auto_arrange_cols(int32_t p_enemy_count);
	static int32_t get_auto_arrange_rows(int32_t p_enemy_count);
	godot::Array compute_auto_arranged_positions(int32_t p_enemy_count) const;
	void apply_auto_arrange_with_stagger(bool p_also_set_explicit_formation = true);
	godot::Dictionary compute_effective_formations(bool p_include_empty_slots = false) const;

	void set_enemy_level_override_fixed(const godot::PackedInt32Array &p_levels);
	godot::PackedInt32Array get_enemy_level_override_fixed() const;
	void set_enemy_level_override_fixed_at(int32_t p_index, int32_t p_level);
	int32_t get_enemy_level_override_fixed_at(int32_t p_index) const;

	void set_enemy_level_override_var_keys(const godot::PackedStringArray &p_keys);
	godot::PackedStringArray get_enemy_level_override_var_keys() const;
	void set_enemy_level_override_var_key_at(int32_t p_index, const godot::String &p_key);
	godot::String get_enemy_level_override_var_key_at(int32_t p_index) const;

	void set_max_enemy_count(int32_t p_count);
	int32_t get_max_enemy_count() const;

	void set_escape_success_rate(double p_rate);
	double get_escape_success_rate() const;

	void set_escape_affected_by_enemy_level(bool p_affected);
	bool get_escape_affected_by_enemy_level() const;

	double calculate_escape_rate(double p_party_avg_level, double p_enemy_avg_level) const;

	void set_random_group_1(const godot::TypedArray<EnemyTroopRandomEntry> &p_entries);
	godot::TypedArray<EnemyTroopRandomEntry> get_random_group_1() const;

	void set_random_group_2(const godot::TypedArray<EnemyTroopRandomEntry> &p_entries);
	godot::TypedArray<EnemyTroopRandomEntry> get_random_group_2() const;

	void set_random_group_3(const godot::TypedArray<EnemyTroopRandomEntry> &p_entries);
	godot::TypedArray<EnemyTroopRandomEntry> get_random_group_3() const;

	void set_common_event_battle_start(const godot::String &p_id);
	godot::String get_common_event_battle_start() const;
	void set_common_event_battle_end(const godot::String &p_id);
	godot::String get_common_event_battle_end() const;
	void set_common_event_turn_start(const godot::String &p_id);
	godot::String get_common_event_turn_start() const;
	void set_common_event_turn_end(const godot::String &p_id);
	godot::String get_common_event_turn_end() const;
	void set_common_event_action_start(const godot::String &p_id);
	godot::String get_common_event_action_start() const;
	void set_common_event_action_end(const godot::String &p_id);
	godot::String get_common_event_action_end() const;
	void set_common_event_ko(const godot::String &p_id);
	godot::String get_common_event_ko() const;

	void set_victory_condition(int32_t p_cond);
	int32_t get_victory_condition() const;
	void set_victory_target_slot_indices(const godot::PackedInt32Array &p_slots);
	godot::PackedInt32Array get_victory_target_slot_indices() const;
	void set_turn_limit_result(int32_t p_result);
	int32_t get_turn_limit_result() const;
	void set_turn_limit_turns(int32_t p_turns);
	int32_t get_turn_limit_turns() const;

	void set_chain_entries(const godot::TypedArray<EnemyTroopChainEntry> &p_entries);
	godot::TypedArray<EnemyTroopChainEntry> get_chain_entries() const;
	void set_common_event_chain_end(const godot::String &p_id);
	godot::String get_common_event_chain_end() const;

	void set_job_exp_level_cap(int32_t p_cap);
	int32_t get_job_exp_level_cap() const;
	void set_reward_job_exp(int32_t p_exp);
	int32_t get_reward_job_exp() const;

	godot::TypedArray<EnemyTroopRandomEntry> get_random_group_entries(int32_t p_group_index) const;
	godot::String roll_random_group_enemy_id(int32_t p_group_index) const;

	// 戦闘開始時の有効な出現敵ID一覧（max_enemy_count と MAX_TROOP_ENEMIES で上限適用）
	godot::PackedStringArray get_initial_spawn_enemy_ids() const;
	// 出現率およびランダムグループを加味して戦闘開始時の出現敵ID一覧を抽選
	godot::PackedStringArray roll_initial_spawn_enemy_ids() const;
	// スロット番号 (0〜9) 付きで出現敵を抽選（座標対応付け用）
	godot::TypedArray<godot::Dictionary> roll_initial_spawn_slots() const;
};

// 全敵グループを管理するデータベース Resource (enemy_troop_database.tres)
class EnemyTroopDatabase : public godot::Resource {
	GDCLASS(EnemyTroopDatabase, godot::Resource)

private:
	godot::TypedArray<EnemyTroopData> troops;

protected:
	static void _bind_methods();

public:
	EnemyTroopDatabase() = default;
	~EnemyTroopDatabase() override = default;

	void set_troops(const godot::TypedArray<EnemyTroopData> &p_troops);
	godot::TypedArray<EnemyTroopData> get_troops() const;

	godot::Ref<EnemyTroopData> get_troop_by_id(const godot::String &p_troop_id) const;
	godot::String get_troop_display_name(const godot::String &p_troop_id) const;
};

} // namespace hrpg

#endif // HRPG_ENEMY_TROOP_DATABASE_H
