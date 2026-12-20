#ifndef HRPG_ENEMY_TROOP_DATABASE_H
#define HRPG_ENEMY_TROOP_DATABASE_H

#include <cstdint>

#include <godot_cpp/classes/ref.hpp>
#include <godot_cpp/classes/resource.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_float64_array.hpp>
#include <godot_cpp/variant/packed_string_array.hpp>
#include <godot_cpp/variant/string.hpp>
#include <godot_cpp/variant/typed_array.hpp>
#include <godot_cpp/variant/vector2.hpp>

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
	int32_t max_enemy_count = 10;
	double escape_success_rate = 1.0;
	bool escape_affected_by_enemy_level = false;
	godot::TypedArray<EnemyTroopRandomEntry> random_group_1;
	godot::TypedArray<EnemyTroopRandomEntry> random_group_2;
	godot::TypedArray<EnemyTroopRandomEntry> random_group_3;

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
