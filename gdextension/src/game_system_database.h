#ifndef HRPG_GAME_SYSTEM_DATABASE_H
#define HRPG_GAME_SYSTEM_DATABASE_H

#include <cstdint>

#include <godot_cpp/classes/resource.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/string.hpp>

#include "battle_types.h"

namespace hrpg {

// ゲーム全体のシステム設定（ターン制 / ATB 制の切り替え、パーティ最大人数、ゲーム開始時イベント等）を保持するデータベース Resource。
// resources/defaultgame/data/database/game_system_database.tres として保存し、BattleManager へ接続して使用する。
class GameSystemDatabase : public godot::Resource {
	GDCLASS(GameSystemDatabase, godot::Resource)

public:
	static constexpr int32_t MIN_PARTY_MEMBERS = 1;
	static constexpr int32_t MAX_PARTY_MEMBERS_LIMIT = 10;

private:
	godot::String game_name;
	int32_t battle_mode = BATTLE_MODE_TURN_BASED;
	double atb_speed_scale = 1.2;
	bool atb_wait_during_input = true;
	double guard_damage_reduction_rate = 0.5; // ガード率発動時のダメージ軽減率 (0.5=半減, 1.0=ダメージ無効)
	bool keep_learned_skills_after_battle = false; // 戦闘終了後スキルラーニング維持（false=戦闘終了時に一時習得スキルを消去）
	bool preemptive_strike_enabled = false;   // 先制攻撃判定有効化（OFFで判定なし、ONで判定あり）
	bool disable_escape_on_surprise = false;  // 不意打ち時逃走禁止有効化
	double base_preemptive_rate = 0.05;       // 基礎先制攻撃率（小数点4桁単位、デフォルト 5.00%）
	double base_surprise_rate = 0.05;         // 基礎不意打ち率（小数点4桁単位、デフォルト 5.00%）
	double ko_member_exp_rate = 0.0;          // 戦闘不能メンバーの経験値獲得率（割合、1.0=等倍）
	double reserve_member_exp_rate = 0.0;     // 控えメンバーの経験値獲得率（割合、1.0=等倍）
	int32_t max_party_members = 4;            // パーティメンバー最大数 (1〜10)
	int32_t max_possession_count = 99;        // アイテム・装備の既定最大所持数
	godot::Array game_start_event_commands;   // ゲーム開始時に自動実行されるイベントコマンド配列

	godot::String start_map_id;               // プレイヤー初期位置のマップID（空欄=map_index既定を使用）
	int32_t start_pos_x = -1;                 // プレイヤー初期位置X座標（-1=マップ側のplayer_start_posを使用）
	int32_t start_pos_y = -1;                 // プレイヤー初期位置Y座標（-1=マップ側のplayer_start_posを使用）

	godot::String title_bgm_id;               // タイトルBGM（BGM DBの audio_id）
	godot::String battle_bgm_id;              // 戦闘BGM デフォルト（BGM DBの audio_id）
	godot::String victory_me_id;              // 勝利ME デフォルト（ME DBの audio_id）
	godot::String victory_bgm_id;             // 勝利BGM デフォルト（BGM DBの audio_id）
	godot::String gameover_me_id;             // ゲームオーバーME（ME DBの audio_id）
	godot::String gameover_bgm_id;            // ゲームオーバーBGM（BGM DBの audio_id）
	godot::String cursor_se_id;               // カーソル移動SE（SE DBの audio_id）
	godot::String ok_se_id;                   // 決定SE（SE DBの audio_id）
	godot::String cancel_se_id;               // キャンセルSE（SE DBの audio_id）
	godot::String buzzer_se_id;               // ブザーSE（SE DBの audio_id）
	godot::String save_se_id;                 // セーブSE（SE DBの audio_id）
	godot::String load_se_id;                 // ロードSE（SE DBの audio_id）
	godot::String save_delete_se_id;          // セーブ削除SE（SE DBの audio_id）
	godot::String equip_se_id;                // 装備SE（SE DBの audio_id）
	godot::String shop_se_id;                 // ショップSE（SE DBの audio_id）
	godot::String window_skin_path;           // ゲーム本編で使用するウィンドウスキン画像パス（128x128）
	godot::String credits_staff_roll_id;      // タイトル画面「クレジット」で表示するスタッフロールID（空欄=表示なし）

protected:
	static void _bind_methods();

public:
	GameSystemDatabase() = default;
	~GameSystemDatabase() override = default;

	void set_game_name(const godot::String &p_name);
	godot::String get_game_name() const;

	void set_battle_mode(int32_t p_mode);
	int32_t get_battle_mode() const;

	void set_atb_speed_scale(double p_scale);
	double get_atb_speed_scale() const;

	void set_atb_wait_during_input(bool p_wait);
	bool get_atb_wait_during_input() const;

	void set_guard_damage_reduction_rate(double p_rate);
	double get_guard_damage_reduction_rate() const;

	void set_keep_learned_skills_after_battle(bool p_keep);
	bool get_keep_learned_skills_after_battle() const;

	void set_preemptive_strike_enabled(bool p_enabled);
	bool get_preemptive_strike_enabled() const;

	void set_disable_escape_on_surprise(bool p_enabled);
	bool get_disable_escape_on_surprise() const;

	void set_base_preemptive_rate(double p_rate);
	double get_base_preemptive_rate() const;

	void set_base_surprise_rate(double p_rate);
	double get_base_surprise_rate() const;

	void set_ko_member_exp_rate(double p_rate);
	double get_ko_member_exp_rate() const;

	void set_reserve_member_exp_rate(double p_rate);
	double get_reserve_member_exp_rate() const;

	void set_max_party_members(int32_t p_count);
	int32_t get_max_party_members() const;

	void set_max_possession_count(int32_t p_count);
	int32_t get_max_possession_count() const;

	void set_game_start_event_commands(const godot::Array &p_commands);
	godot::Array get_game_start_event_commands() const;

	void set_start_map_id(const godot::String &p_id);
	godot::String get_start_map_id() const;

	void set_start_pos_x(int32_t p_x);
	int32_t get_start_pos_x() const;

	void set_start_pos_y(int32_t p_y);
	int32_t get_start_pos_y() const;

	void set_title_bgm_id(const godot::String &p_id);
	godot::String get_title_bgm_id() const;

	void set_battle_bgm_id(const godot::String &p_id);
	godot::String get_battle_bgm_id() const;

	void set_victory_me_id(const godot::String &p_id);
	godot::String get_victory_me_id() const;

	void set_victory_bgm_id(const godot::String &p_id);
	godot::String get_victory_bgm_id() const;

	void set_gameover_me_id(const godot::String &p_id);
	godot::String get_gameover_me_id() const;

	void set_gameover_bgm_id(const godot::String &p_id);
	godot::String get_gameover_bgm_id() const;

	void set_cursor_se_id(const godot::String &p_id);
	godot::String get_cursor_se_id() const;

	void set_ok_se_id(const godot::String &p_id);
	godot::String get_ok_se_id() const;

	void set_cancel_se_id(const godot::String &p_id);
	godot::String get_cancel_se_id() const;

	void set_buzzer_se_id(const godot::String &p_id);
	godot::String get_buzzer_se_id() const;

	void set_save_se_id(const godot::String &p_id);
	godot::String get_save_se_id() const;

	void set_load_se_id(const godot::String &p_id);
	godot::String get_load_se_id() const;

	void set_save_delete_se_id(const godot::String &p_id);
	godot::String get_save_delete_se_id() const;

	void set_equip_se_id(const godot::String &p_id);
	godot::String get_equip_se_id() const;

	void set_shop_se_id(const godot::String &p_id);
	godot::String get_shop_se_id() const;

	void set_window_skin_path(const godot::String &p_path);
	godot::String get_window_skin_path() const;

	void set_credits_staff_roll_id(const godot::String &p_id);
	godot::String get_credits_staff_roll_id() const;
};

} // namespace hrpg

#endif // HRPG_GAME_SYSTEM_DATABASE_H
