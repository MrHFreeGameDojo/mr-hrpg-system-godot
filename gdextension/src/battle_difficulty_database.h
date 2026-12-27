#ifndef HRPG_BATTLE_DIFFICULTY_DATABASE_H
#define HRPG_BATTLE_DIFFICULTY_DATABASE_H

#include <cstdint>

#include <godot_cpp/classes/ref.hpp>
#include <godot_cpp/classes/resource.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/string.hpp>
#include <godot_cpp/variant/typed_array.hpp>

namespace hrpg {

// 戦闘難易度1件分の定義リソース。
// 各割合パラメータは 0.0 を基準とし、実効倍率は max(0.0, 1.0 + 割合) で計算する。
class BattleDifficultyData : public godot::Resource {
	GDCLASS(BattleDifficultyData, godot::Resource)

public:
	enum EscapeMode : int32_t {
		ESCAPE_MODE_UNCHANGED = 0,  // 変更なし
		ESCAPE_MODE_GUARANTEED = 1, // 確定逃走
		ESCAPE_MODE_FORBIDDEN = 2,  // 逃走不可
		ESCAPE_MODE_RATE = 3,       // 割合で設定
	};

	enum PostBattleRecoveryMode : int32_t {
		POST_BATTLE_RECOVERY_UNCHANGED = 0, // 変更なし
		POST_BATTLE_RECOVERY_MODIFIED = 1,  // 変更あり
	};

private:
	godot::String difficulty_id = "difficulty_normal";
	godot::String display_name = godot::String::utf8("ノーマル");
	godot::String description;

	// パラメータ割合（0.0基準）
	double max_hp_rate = 0.0;
	double max_mp_rate = 0.0;
	double attack_rate = 0.0;
	double defense_rate = 0.0;
	double magic_attack_rate = 0.0;
	double magic_defense_rate = 0.0;
	double agility_rate = 0.0;
	double critical_rate = 0.0;
	double custom_stat_1_rate = 0.0;
	double custom_stat_2_rate = 0.0;
	double custom_stat_3_rate = 0.0;
	double custom_stat_4_rate = 0.0;
	double custom_stat_5_rate = 0.0;
	double full_heal_block_rate = 0.0;

	// システム・戦闘ルール補正
	int32_t escape_mode = ESCAPE_MODE_UNCHANGED;
	double escape_rate_modifier = 0.0;
	int32_t post_battle_recovery_mode = POST_BATTLE_RECOVERY_UNCHANGED;
	bool post_battle_revive = false;
	bool post_battle_full_hp = false;
	bool post_battle_full_mp = false;

	// 表示・選択条件（フラグ名DB参照、空欄時は常時選択可能）
	godot::String selectable_flag_key;

protected:
	static void _bind_methods();

public:
	BattleDifficultyData() = default;
	~BattleDifficultyData() override = default;

	static double rate_to_multiplier(double p_rate);

	void set_difficulty_id(const godot::String &p_id);
	godot::String get_difficulty_id() const;
	void set_display_name(const godot::String &p_name);
	godot::String get_display_name() const;
	void set_description(const godot::String &p_desc);
	godot::String get_description() const;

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
	void set_critical_rate(double p_v);
	double get_critical_rate() const;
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
	void set_full_heal_block_rate(double p_v);
	double get_full_heal_block_rate() const;

	void set_escape_mode(int32_t p_mode);
	int32_t get_escape_mode() const;
	void set_escape_rate_modifier(double p_v);
	double get_escape_rate_modifier() const;

	void set_post_battle_recovery_mode(int32_t p_mode);
	int32_t get_post_battle_recovery_mode() const;
	void set_post_battle_revive(bool p_v);
	bool get_post_battle_revive() const;
	void set_post_battle_full_hp(bool p_v);
	bool get_post_battle_full_hp() const;
	void set_post_battle_full_mp(bool p_v);
	bool get_post_battle_full_mp() const;

	void set_selectable_flag_key(const godot::String &p_key);
	godot::String get_selectable_flag_key() const;
};

// 全戦闘難易度を管理するデータベース Resource (battle_difficulty_database.tres)
class BattleDifficultyDatabase : public godot::Resource {
	GDCLASS(BattleDifficultyDatabase, godot::Resource)

private:
	godot::TypedArray<BattleDifficultyData> difficulties;

protected:
	static void _bind_methods();

public:
	BattleDifficultyDatabase() = default;
	~BattleDifficultyDatabase() override = default;

	void set_difficulties(const godot::TypedArray<BattleDifficultyData> &p_list);
	godot::TypedArray<BattleDifficultyData> get_difficulties() const;

	godot::Ref<BattleDifficultyData> get_difficulty_by_id(const godot::String &p_id) const;
	godot::String get_difficulty_display_name(const godot::String &p_id) const;
};

} // namespace hrpg

#endif // HRPG_BATTLE_DIFFICULTY_DATABASE_H
