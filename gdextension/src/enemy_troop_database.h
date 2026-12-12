#ifndef HRPG_ENEMY_TROOP_DATABASE_H
#define HRPG_ENEMY_TROOP_DATABASE_H

#include <cstdint>

#include <godot_cpp/classes/ref.hpp>
#include <godot_cpp/classes/resource.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/packed_string_array.hpp>
#include <godot_cpp/variant/string.hpp>
#include <godot_cpp/variant/typed_array.hpp>

namespace hrpg {

// 敵グループ1件の定義。
// 初期出現する敵キャラは最大10体まで設定可能（同一敵キャラの重複指定可）。
// 後続の「仲間呼び」機能を見据え、敵キャラの最大出現数上限 (max_enemy_count: 1〜10) も保持する。
class EnemyTroopData : public godot::Resource {
	GDCLASS(EnemyTroopData, godot::Resource)

public:
	static constexpr int32_t MAX_TROOP_ENEMIES = 10;

private:
	godot::String troop_id = "troop_1";
	godot::String display_name = "新規敵グループ";
	godot::PackedStringArray enemy_ids;
	int32_t max_enemy_count = 10;

protected:
	static void _bind_methods();

public:
	EnemyTroopData() = default;
	~EnemyTroopData() override = default;

	void set_troop_id(const godot::String &p_id);
	godot::String get_troop_id() const;

	void set_display_name(const godot::String &p_name);
	godot::String get_display_name() const;

	void set_enemy_ids(const godot::PackedStringArray &p_ids);
	godot::PackedStringArray get_enemy_ids() const;

	void set_max_enemy_count(int32_t p_count);
	int32_t get_max_enemy_count() const;

	// 戦闘開始時の有効な出現敵ID一覧（max_enemy_count と MAX_TROOP_ENEMIES で上限適用）
	godot::PackedStringArray get_initial_spawn_enemy_ids() const;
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
