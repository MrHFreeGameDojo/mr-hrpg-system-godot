#ifndef HRPG_GAME_SYSTEM_DATABASE_H
#define HRPG_GAME_SYSTEM_DATABASE_H

#include <cstdint>

#include <godot_cpp/classes/ref.hpp>
#include <godot_cpp/classes/resource.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <godot_cpp/variant/string.hpp>
#include <godot_cpp/variant/typed_array.hpp>

#include "battle_types.h"
#include "job_database.h"
#include "stat_modifier_profile.h"

namespace hrpg {

// 仲間呼び最大数設定の1エントリ（タグ名空欄=タグ無し、max_count<=0=制限なし）
class SummonLimitEntry : public godot::Resource {
	GDCLASS(SummonLimitEntry, godot::Resource)

private:
	godot::String tag_name;
	int32_t max_count = 0;

protected:
	static void _bind_methods();

public:
	SummonLimitEntry() = default;
	~SummonLimitEntry() override = default;

	void set_tag_name(const godot::String &p_tag);
	godot::String get_tag_name() const;
	void set_max_count(int32_t p_count);
	int32_t get_max_count() const;
};

// アイテム所持数タグ設定の1エントリ（タグ文字列ごとの共有最大所持数、max_count<=0=制限なし）
class ItemPossessionTagLimitEntry : public godot::Resource {
	GDCLASS(ItemPossessionTagLimitEntry, godot::Resource)

private:
	godot::String tag_name;
	int32_t max_count = 0;

protected:
	static void _bind_methods();

public:
	ItemPossessionTagLimitEntry() = default;
	~ItemPossessionTagLimitEntry() override = default;

	void set_tag_name(const godot::String &p_tag);
	godot::String get_tag_name() const;
	void set_max_count(int32_t p_count);
	int32_t get_max_count() const;
};

// ショップ用の変数通貨／アイテム通貨の1エントリ（最大3個まで設定可）
class ShopCurrencyEntry : public godot::Resource {
	GDCLASS(ShopCurrencyEntry, godot::Resource)

private:
	godot::String target_id; // 変数通貨=通常変数キー / アイテム通貨=スキルID（アイテムのみ）
	godot::String unit;      // ショップでの表示単位

protected:
	static void _bind_methods();

public:
	ShopCurrencyEntry() = default;
	~ShopCurrencyEntry() override = default;

	void set_target_id(const godot::String &p_id);
	godot::String get_target_id() const;
	void set_unit(const godot::String &p_unit);
	godot::String get_unit() const;
};

// ゲーム全体のシステム設定（ターン制 / ATB 制の切り替え、パーティ最大人数、ゲーム開始時イベント等）を保持するデータベース Resource。
// resources/defaultgame/data/database/game_system_database.tres として保存し、BattleManager へ接続して使用する。
class GameSystemDatabase : public godot::Resource {
	GDCLASS(GameSystemDatabase, godot::Resource)

public:
	static constexpr int32_t MIN_PARTY_MEMBERS = 1;
	static constexpr int32_t MAX_PARTY_MEMBERS_LIMIT = 10;

private:
	godot::String game_name;
	int32_t game_version_major = 1;
	int32_t game_version_minor = 0;
	int32_t game_version_sub = 0;
	godot::String game_version_prefix = "Ver";
	godot::String game_version_suffix;
	int32_t game_version_id = 1;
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
	godot::TypedArray<ItemPossessionTagLimitEntry> item_possession_tag_limits; // タグ別の共有最大所持数設定
	godot::TypedArray<ShopCurrencyEntry> variable_currencies; // ショップ変数通貨（最大3個）
	godot::TypedArray<ShopCurrencyEntry> item_currencies;     // ショップアイテム通貨（最大3個）
	godot::Array game_start_event_commands;   // ゲーム開始時に自動実行されるイベントコマンド配列

	godot::String start_map_id;               // プレイヤー初期位置のマップID（空欄=map_index既定を使用）
	int32_t start_pos_x = -1;                 // プレイヤー初期位置X座標（-1=マップ側のplayer_start_posを使用）
	int32_t start_pos_y = -1;                 // プレイヤー初期位置Y座標（-1=マップ側のplayer_start_posを使用）

	// 乗り物設定（海上船・飛行船の歩行画像および初期位置。map_id空欄または座標<0で配置なし）
	godot::String ship_walk_graphic_path;
	godot::String ship_start_map_id;
	int32_t ship_start_pos_x = -1;
	int32_t ship_start_pos_y = -1;
	godot::String airship_walk_graphic_path;
	godot::String airship_start_map_id;
	int32_t airship_start_pos_x = -1;
	int32_t airship_start_pos_y = -1;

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
	// 追加ME・ロゴ画像・基本SE・戦闘SE・属性相性SE・戦闘不能/撃破SE
	godot::String level_up_me_id;                  // レベルアップME（ME DB）
	godot::String logo_image_path;                 // ロゴ画像（graphics/picture）
	godot::String logo_se_id;                      // ロゴ音（SE DB）
	godot::String map_item_use_se_id;              // 移動時アイテム使用音（SE DB）
	godot::String map_skill_use_se_id;             // 移動時スキル使用音（SE DB）
	godot::String battle_start_se_id;              // 戦闘開始音（SE DB）
	godot::String escape_se_id;                    // 逃走音（SE DB）
	godot::String level_up_se_id;                  // 戦闘終了後レベルアップ音（SE DB）
	godot::String action_se_id;                    // 行動音（SE DB）
	godot::String enemy_damage_se_id;              // 敵ダメージ音（SE DB）
	godot::String ally_damage_se_id;               // 味方ダメージ音（SE DB）
	godot::String enemy_critical_se_id;            // 敵クリティカル音（SE DB）
	godot::String ally_critical_se_id;             // 味方クリティカル音（SE DB）
	godot::String heal_se_id;                      // 回復音（SE DB）
	godot::String skill_miss_se_id;                // スキルミス音（SE DB）
	godot::String skill_guard_se_id;               // スキルガード音（SE DB）
	godot::String physical_reflect_se_id;          // 物理反射音（SE DB）
	godot::String magic_reflect_se_id;             // 魔法反射音（SE DB）
	godot::String other_reflect_se_id;             // その他反射音（SE DB）
	godot::String element_super_weak_se_id;        // 大弱点属性音（> 1.5）
	godot::String element_weak_se_id;              // 弱点属性音（1.0 < x <= 1.5）
	godot::String element_resist_se_id;            // 耐性属性音（0.5 <= x < 1.0）
	godot::String element_super_resist_se_id;      // 大耐性属性音（0.0 < x < 0.5）
	godot::String element_null_se_id;              // 無効属性音（0.0）
	godot::String element_absorb_se_id;            // 吸収属性音（< 0.0）
	godot::String enemy_ko_se_id;                  // 敵戦闘不能音（撃破エフェクト=通常のみ）
	godot::String ally_ko_se_id;                   // 味方戦闘不能音
	godot::String boss_defeat_flash_se_id;         // ボス撃破音フラッシュ
	godot::String boss_defeat_collapse_start_se_id;// ボス撃破音崩落開始
	godot::String boss_defeat_collapse_loop_se_id; // ボス撃破音崩落中（1秒おき）
	godot::String window_skin_path;           // ゲーム本編で使用するウィンドウスキン画像パス（128x128）
	godot::String credits_staff_roll_id;      // タイトル画面「クレジット」で表示するスタッフロールID（空欄=表示なし）

	// 追加システム設定（ゲームオーバー画像・セーブ数・通貨・所持金上限・EP制・先制上下限・スリップ・敗北条件・戦闘後回復・反射倍率・クリ耐性無視・ATB詳細・カスタム表示・能力値上限）
	godot::String gameover_image_path;
	int32_t save_file_count = 5;              // 4〜100（既定5: 従来互換）
	godot::String currency_unit = "G";        // お金の単位（既定 "G"）
	int64_t max_gold = 999999999999LL;        // 所持金上限
	bool use_equipment_ep = true;             // 装備EP制有効フラグ（既定ON: 従来互換）
	double preemptive_rate_min = 0.0;         // 先制攻撃率下限（小数点4桁）
	double preemptive_rate_max = 1.0;         // 先制攻撃率上限（小数点4桁）
	double surprise_rate_min = 0.0;           // 不意打ち率下限（小数点4桁）
	double surprise_rate_max = 1.0;           // 不意打ち率上限（小数点4桁）
	bool allow_slip_damage_ko = true;         // スリップダメージ戦闘不能許可（既定ON: 従来互換）
	int32_t battle_defeat_condition = BATTLE_DEFEAT_ALL_KO; // 0=味方全滅, 1=リーダー戦闘不能
	bool post_battle_recover_revive = false;  // 戦闘後回復：蘇生
	bool post_battle_recover_hp = false;      // 戦闘後回復：HP全回復
	bool post_battle_recover_mp = false;      // 戦闘後回復：MP全回復
	double reflect_multiplier_physical = 1.0; // 物理反射倍率（1.0基準）
	double reflect_multiplier_magic = 1.0;    // 魔法反射倍率（1.0基準）
	double reflect_multiplier_other = 1.0;    // その他反射倍率（1.0基準）
	bool critical_ignore_element_resist = false; // クリティカル時属性耐性無視（耐性無視・弱点影響）
	double initial_atb = 0.0;                 // 初期ATB（0.0〜100.0）
	double agility_atb_variance = 0.2;        // 敏捷性・ATB揺らぎ（既定±0.2）
	double idle_action_atb_cost_modifier = 0.0; // 無行動時消費ATB（0.0基準: 0.5で1.5倍, -0.5で0.5倍）
	bool show_custom_stat_1 = true;
	bool show_custom_stat_2 = true;
	bool show_custom_stat_3 = true;
	bool show_custom_stat_4 = true;
	bool show_custom_stat_5 = true;
	int64_t stat_cap_max_hp = 0;              // 0以下=上限なし
	int64_t stat_cap_max_mp = 0;
	int64_t stat_cap_attack = 0;
	int64_t stat_cap_defense = 0;
	int64_t stat_cap_magic_attack = 0;
	int64_t stat_cap_magic_defense = 0;
	int64_t stat_cap_agility = 0;
	int64_t stat_cap_custom_1 = 0;
	int64_t stat_cap_custom_2 = 0;
	int64_t stat_cap_custom_3 = 0;
	int64_t stat_cap_custom_4 = 0;
	int64_t stat_cap_custom_5 = 0;

	// 仲間呼び最大数・Lv差報酬補正・アイテムスロット制
	godot::TypedArray<SummonLimitEntry> summon_limits;
	bool enable_exp_level_diff_correction = false;
	bool enable_gold_level_diff_correction = false;
	bool use_item_slots = false;
	bool show_menu_teleport_command = false;
	bool show_menu_formation_command = true;
	// 図鑑全体設定
	bool encyclopedia_show_completion_rate = true;
	bool encyclopedia_register_on_enemy_defeat = true;
	godot::PackedStringArray encyclopedia_enemy_order;
	godot::Array encyclopedia_item_order; // [{ "kind": "item" | "equipment", "id": "..." }]
	bool show_menu_enemy_encyclopedia_command = false;
	bool show_menu_item_encyclopedia_command = false;
	bool show_battle_auto_command = false;
	// 名前入力設定（重複防止味方バトラーIDリスト・NGワードリスト）
	godot::PackedStringArray name_input_unique_ally_ids;
	godot::PackedStringArray name_input_ng_words;
	// 極意強化・スキルスロット制設定
	bool show_menu_mastery_command = false;
	bool use_skill_slots = false;
	bool use_skill_slot_cp = false;
	// 職業システム設定
	bool show_menu_job_command = false;
	int32_t job_system_mode = JOB_SYSTEM_NONE;
	int32_t job_point_max_allocated_jobs = 0; // 0以下=制限なし
	godot::TypedArray<JobTagAllocationLimitEntry> job_tag_allocation_limits;
	godot::PackedStringArray job_point_tag_filters;
	// 錬成装備設定（100〜500）
	int32_t forged_equipment_limit = 100;
	// 二周目引き継ぎ設定
	bool reset_gold_on_new_game_plus = false;
	godot::String ng_plus_count_int_var_key;
	// ダメージ計算式倍率設定（0.01刻み）
	double attack_power_multiplier = 2.0;      // 攻撃力倍率 (0.5〜4.0, 既定2.0)
	double defense_power_multiplier = 1.0;     // 防御力倍率 (0.25〜4.0, 既定1.0)
	double critical_power_multiplier = 2.0;    // 会心時威力倍率 (1.0〜6.0, 既定2.0)
	double critical_defense_multiplier = 1.0;  // 会心時防御力倍率 (0.0〜1.0, 既定1.0)
	double dual_wield_power_multiplier = 0.5;  // 二刀流時威力倍率 (0.0〜1.0, 既定0.5)
	// 数式スクリプト設定（空欄時は既存ロジックを適用）
	godot::String hit_rate_script;
	godot::String critical_rate_script;
	godot::String status_inflict_rate_script;
	godot::String status_duration_script;

	// 後列付与ステータス（既存の StatModifierProfile を共用）
	godot::Ref<StatModifierProfile> back_row_stat_changes;

	// 味方パーティ隊列（1人〜10人の全10パターン、各パターン最大10枠: インデックス = (人数-1)*10 + 枠番号）
	// row: 0=前列(横1列), 1=後列(横2列) / col: 0..4=縦1列〜縦5列
	godot::PackedInt32Array party_formation_rows;
	godot::PackedInt32Array party_formation_cols;

	// バトル開始時の画面遷移演出（0〜24: ScreenTransitionHelper::TransitionType）および暗転色（RGB 0〜255）
	int32_t battle_start_transition_type = 0;
	int32_t battle_start_fade_color_r = 0;
	int32_t battle_start_fade_color_g = 0;
	int32_t battle_start_fade_color_b = 0;

protected:
	static void _bind_methods();

public:
	GameSystemDatabase() = default;
	~GameSystemDatabase() override = default;

	void set_game_name(const godot::String &p_name);
	godot::String get_game_name() const;

	void set_game_version_major(int32_t p_v);
	int32_t get_game_version_major() const;
	void set_game_version_minor(int32_t p_v);
	int32_t get_game_version_minor() const;
	void set_game_version_sub(int32_t p_v);
	int32_t get_game_version_sub() const;
	void set_game_version_prefix(const godot::String &p_prefix);
	godot::String get_game_version_prefix() const;
	void set_game_version_suffix(const godot::String &p_suffix);
	godot::String get_game_version_suffix() const;
	void set_game_version_id(int32_t p_id);
	int32_t get_game_version_id() const;
	godot::String format_game_version_string() const;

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

	void set_item_possession_tag_limits(const godot::TypedArray<ItemPossessionTagLimitEntry> &p_entries);
	godot::TypedArray<ItemPossessionTagLimitEntry> get_item_possession_tag_limits() const;
	int32_t get_item_possession_tag_limit(const godot::String &p_tag) const;

	void set_game_start_event_commands(const godot::Array &p_commands);
	godot::Array get_game_start_event_commands() const;

	void set_start_map_id(const godot::String &p_id);
	godot::String get_start_map_id() const;

	void set_start_pos_x(int32_t p_x);
	int32_t get_start_pos_x() const;

	void set_start_pos_y(int32_t p_y);
	int32_t get_start_pos_y() const;

	void set_ship_walk_graphic_path(const godot::String &p_path);
	godot::String get_ship_walk_graphic_path() const;
	void set_ship_start_map_id(const godot::String &p_id);
	godot::String get_ship_start_map_id() const;
	void set_ship_start_pos_x(int32_t p_x);
	int32_t get_ship_start_pos_x() const;
	void set_ship_start_pos_y(int32_t p_y);
	int32_t get_ship_start_pos_y() const;

	void set_airship_walk_graphic_path(const godot::String &p_path);
	godot::String get_airship_walk_graphic_path() const;
	void set_airship_start_map_id(const godot::String &p_id);
	godot::String get_airship_start_map_id() const;
	void set_airship_start_pos_x(int32_t p_x);
	int32_t get_airship_start_pos_x() const;
	void set_airship_start_pos_y(int32_t p_y);
	int32_t get_airship_start_pos_y() const;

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

	void set_gameover_image_path(const godot::String &p_path);
	godot::String get_gameover_image_path() const;
	void set_save_file_count(int32_t p_count);
	int32_t get_save_file_count() const;
	void set_currency_unit(const godot::String &p_unit);
	godot::String get_currency_unit() const;
	void set_max_gold(int64_t p_max_gold);
	int64_t get_max_gold() const;
	void set_use_equipment_ep(bool p_enabled);
	bool get_use_equipment_ep() const;
	void set_preemptive_rate_min(double p_rate);
	double get_preemptive_rate_min() const;
	void set_preemptive_rate_max(double p_rate);
	double get_preemptive_rate_max() const;
	void set_surprise_rate_min(double p_rate);
	double get_surprise_rate_min() const;
	void set_surprise_rate_max(double p_rate);
	double get_surprise_rate_max() const;
	void set_allow_slip_damage_ko(bool p_allow);
	bool get_allow_slip_damage_ko() const;
	void set_battle_defeat_condition(int32_t p_cond);
	int32_t get_battle_defeat_condition() const;
	void set_post_battle_recover_revive(bool p_v);
	bool get_post_battle_recover_revive() const;
	void set_post_battle_recover_hp(bool p_v);
	bool get_post_battle_recover_hp() const;
	void set_post_battle_recover_mp(bool p_v);
	bool get_post_battle_recover_mp() const;
	void set_reflect_multiplier_physical(double p_v);
	double get_reflect_multiplier_physical() const;
	void set_reflect_multiplier_magic(double p_v);
	double get_reflect_multiplier_magic() const;
	void set_reflect_multiplier_other(double p_v);
	double get_reflect_multiplier_other() const;
	void set_critical_ignore_element_resist(bool p_v);
	bool get_critical_ignore_element_resist() const;
	void set_initial_atb(double p_v);
	double get_initial_atb() const;
	void set_agility_atb_variance(double p_v);
	double get_agility_atb_variance() const;
	void set_idle_action_atb_cost_modifier(double p_v);
	double get_idle_action_atb_cost_modifier() const;
	void set_show_custom_stat_1(bool p_v);
	bool get_show_custom_stat_1() const;
	void set_show_custom_stat_2(bool p_v);
	bool get_show_custom_stat_2() const;
	void set_show_custom_stat_3(bool p_v);
	bool get_show_custom_stat_3() const;
	void set_show_custom_stat_4(bool p_v);
	bool get_show_custom_stat_4() const;
	void set_show_custom_stat_5(bool p_v);
	bool get_show_custom_stat_5() const;
	bool is_custom_stat_shown(int32_t p_index) const;
	void set_stat_cap_max_hp(int64_t p_v);
	int64_t get_stat_cap_max_hp() const;
	void set_stat_cap_max_mp(int64_t p_v);
	int64_t get_stat_cap_max_mp() const;
	void set_stat_cap_attack(int64_t p_v);
	int64_t get_stat_cap_attack() const;
	void set_stat_cap_defense(int64_t p_v);
	int64_t get_stat_cap_defense() const;
	void set_stat_cap_magic_attack(int64_t p_v);
	int64_t get_stat_cap_magic_attack() const;
	void set_stat_cap_magic_defense(int64_t p_v);
	int64_t get_stat_cap_magic_defense() const;
	void set_stat_cap_agility(int64_t p_v);
	int64_t get_stat_cap_agility() const;
	void set_stat_cap_custom_1(int64_t p_v);
	int64_t get_stat_cap_custom_1() const;
	void set_stat_cap_custom_2(int64_t p_v);
	int64_t get_stat_cap_custom_2() const;
	void set_stat_cap_custom_3(int64_t p_v);
	int64_t get_stat_cap_custom_3() const;
	void set_stat_cap_custom_4(int64_t p_v);
	int64_t get_stat_cap_custom_4() const;
	void set_stat_cap_custom_5(int64_t p_v);
	int64_t get_stat_cap_custom_5() const;
	int64_t get_stat_cap_for_dependent_stat(int32_t p_dep_stat) const;

	void set_summon_limits(const godot::TypedArray<SummonLimitEntry> &p_entries);
	godot::TypedArray<SummonLimitEntry> get_summon_limits() const;
	int32_t get_summon_limit_for_tag(const godot::String &p_tag) const;
	void set_enable_exp_level_diff_correction(bool p_v);
	bool get_enable_exp_level_diff_correction() const;
	void set_enable_gold_level_diff_correction(bool p_v);
	bool get_enable_gold_level_diff_correction() const;
	void set_use_item_slots(bool p_v);
	bool get_use_item_slots() const;
	void set_show_menu_teleport_command(bool p_v);
	bool get_show_menu_teleport_command() const;
	void set_show_menu_formation_command(bool p_v);
	bool get_show_menu_formation_command() const;
	void set_encyclopedia_show_completion_rate(bool p_v);
	bool get_encyclopedia_show_completion_rate() const;
	void set_encyclopedia_register_on_enemy_defeat(bool p_v);
	bool get_encyclopedia_register_on_enemy_defeat() const;
	void set_encyclopedia_enemy_order(const godot::PackedStringArray &p_ids);
	godot::PackedStringArray get_encyclopedia_enemy_order() const;
	void set_encyclopedia_item_order(const godot::Array &p_entries);
	godot::Array get_encyclopedia_item_order() const;
	void set_show_menu_enemy_encyclopedia_command(bool p_v);
	bool get_show_menu_enemy_encyclopedia_command() const;
	void set_show_menu_item_encyclopedia_command(bool p_v);
	bool get_show_menu_item_encyclopedia_command() const;
	void set_show_battle_auto_command(bool p_v);
	bool get_show_battle_auto_command() const;
	void set_name_input_unique_ally_ids(const godot::PackedStringArray &p_ids);
	godot::PackedStringArray get_name_input_unique_ally_ids() const;
	void set_name_input_ng_words(const godot::PackedStringArray &p_words);
	godot::PackedStringArray get_name_input_ng_words() const;
	void set_show_menu_mastery_command(bool p_v);
	bool get_show_menu_mastery_command() const;
	void set_use_skill_slots(bool p_v);
	bool get_use_skill_slots() const;
	void set_use_skill_slot_cp(bool p_v);
	bool get_use_skill_slot_cp() const;
	void set_show_menu_job_command(bool p_v);
	bool get_show_menu_job_command() const;
	void set_job_system_mode(int32_t p_mode);
	int32_t get_job_system_mode() const;
	void set_job_point_max_allocated_jobs(int32_t p_max);
	int32_t get_job_point_max_allocated_jobs() const;
	void set_job_tag_allocation_limits(const godot::TypedArray<JobTagAllocationLimitEntry> &p_entries);
	godot::TypedArray<JobTagAllocationLimitEntry> get_job_tag_allocation_limits() const;
	godot::Ref<JobTagAllocationLimitEntry> get_job_tag_allocation_limit(const godot::String &p_tag) const;
	void set_job_point_tag_filters(const godot::PackedStringArray &p_tags);
	godot::PackedStringArray get_job_point_tag_filters() const;
	void set_variable_currencies(const godot::TypedArray<ShopCurrencyEntry> &p_entries);
	godot::TypedArray<ShopCurrencyEntry> get_variable_currencies() const;
	godot::Ref<ShopCurrencyEntry> get_variable_currency(int32_t p_index) const;
	void set_item_currencies(const godot::TypedArray<ShopCurrencyEntry> &p_entries);
	godot::TypedArray<ShopCurrencyEntry> get_item_currencies() const;
	godot::Ref<ShopCurrencyEntry> get_item_currency(int32_t p_index) const;
	void set_forged_equipment_limit(int32_t p_limit);
	int32_t get_forged_equipment_limit() const;
	void set_reset_gold_on_new_game_plus(bool p_v);
	bool get_reset_gold_on_new_game_plus() const;
	void set_ng_plus_count_int_var_key(const godot::String &p_key);
	godot::String get_ng_plus_count_int_var_key() const;

	void set_attack_power_multiplier(double p_v);
	double get_attack_power_multiplier() const;
	void set_defense_power_multiplier(double p_v);
	double get_defense_power_multiplier() const;
	void set_critical_power_multiplier(double p_v);
	double get_critical_power_multiplier() const;
	void set_critical_defense_multiplier(double p_v);
	double get_critical_defense_multiplier() const;
	void set_dual_wield_power_multiplier(double p_v);
	double get_dual_wield_power_multiplier() const;

	void set_hit_rate_script(const godot::String &p_script);
	godot::String get_hit_rate_script() const;
	void set_critical_rate_script(const godot::String &p_script);
	godot::String get_critical_rate_script() const;
	void set_status_inflict_rate_script(const godot::String &p_script);
	godot::String get_status_inflict_rate_script() const;
	void set_status_duration_script(const godot::String &p_script);
	godot::String get_status_duration_script() const;

	void set_back_row_stat_changes(const godot::Ref<StatModifierProfile> &p_profile);
	godot::Ref<StatModifierProfile> get_back_row_stat_changes() const;

	void set_party_formation_rows(const godot::PackedInt32Array &p_rows);
	godot::PackedInt32Array get_party_formation_rows() const;
	void set_party_formation_cols(const godot::PackedInt32Array &p_cols);
	godot::PackedInt32Array get_party_formation_cols() const;
	int32_t get_party_member_row(int32_t p_party_size, int32_t p_member_index) const;
	int32_t get_party_member_col(int32_t p_party_size, int32_t p_member_index) const;
	void set_party_member_row(int32_t p_party_size, int32_t p_member_index, int32_t p_row);
	void set_party_member_col(int32_t p_party_size, int32_t p_member_index, int32_t p_col);
	void reset_party_formations_to_default();
	static int32_t get_default_formation_row(int32_t p_party_size, int32_t p_member_index);
	static int32_t get_default_formation_col(int32_t p_party_size, int32_t p_member_index);

	static int32_t calculate_level_diff_coeff(double p_enemy_level, double p_party_avg_level);
	static int32_t apply_level_diff_reward_correction(int32_t p_base_amount, double p_enemy_level, double p_party_avg_level);

	void set_battle_start_transition_type(int32_t p_type);
	int32_t get_battle_start_transition_type() const;
	void set_battle_start_fade_color_r(int32_t p_r);
	int32_t get_battle_start_fade_color_r() const;
	void set_battle_start_fade_color_g(int32_t p_g);
	int32_t get_battle_start_fade_color_g() const;
	void set_battle_start_fade_color_b(int32_t p_b);
	int32_t get_battle_start_fade_color_b() const;

	void set_level_up_me_id(const godot::String &p_id);
	godot::String get_level_up_me_id() const;
	void set_logo_image_path(const godot::String &p_path);
	godot::String get_logo_image_path() const;
	void set_logo_se_id(const godot::String &p_id);
	godot::String get_logo_se_id() const;
	void set_map_item_use_se_id(const godot::String &p_id);
	godot::String get_map_item_use_se_id() const;
	void set_map_skill_use_se_id(const godot::String &p_id);
	godot::String get_map_skill_use_se_id() const;
	void set_battle_start_se_id(const godot::String &p_id);
	godot::String get_battle_start_se_id() const;
	void set_escape_se_id(const godot::String &p_id);
	godot::String get_escape_se_id() const;
	void set_level_up_se_id(const godot::String &p_id);
	godot::String get_level_up_se_id() const;
	void set_action_se_id(const godot::String &p_id);
	godot::String get_action_se_id() const;
	void set_enemy_damage_se_id(const godot::String &p_id);
	godot::String get_enemy_damage_se_id() const;
	void set_ally_damage_se_id(const godot::String &p_id);
	godot::String get_ally_damage_se_id() const;
	void set_enemy_critical_se_id(const godot::String &p_id);
	godot::String get_enemy_critical_se_id() const;
	void set_ally_critical_se_id(const godot::String &p_id);
	godot::String get_ally_critical_se_id() const;
	void set_heal_se_id(const godot::String &p_id);
	godot::String get_heal_se_id() const;
	void set_skill_miss_se_id(const godot::String &p_id);
	godot::String get_skill_miss_se_id() const;
	void set_skill_guard_se_id(const godot::String &p_id);
	godot::String get_skill_guard_se_id() const;
	void set_physical_reflect_se_id(const godot::String &p_id);
	godot::String get_physical_reflect_se_id() const;
	void set_magic_reflect_se_id(const godot::String &p_id);
	godot::String get_magic_reflect_se_id() const;
	void set_other_reflect_se_id(const godot::String &p_id);
	godot::String get_other_reflect_se_id() const;
	void set_element_super_weak_se_id(const godot::String &p_id);
	godot::String get_element_super_weak_se_id() const;
	void set_element_weak_se_id(const godot::String &p_id);
	godot::String get_element_weak_se_id() const;
	void set_element_resist_se_id(const godot::String &p_id);
	godot::String get_element_resist_se_id() const;
	void set_element_super_resist_se_id(const godot::String &p_id);
	godot::String get_element_super_resist_se_id() const;
	void set_element_null_se_id(const godot::String &p_id);
	godot::String get_element_null_se_id() const;
	void set_element_absorb_se_id(const godot::String &p_id);
	godot::String get_element_absorb_se_id() const;
	void set_enemy_ko_se_id(const godot::String &p_id);
	godot::String get_enemy_ko_se_id() const;
	void set_ally_ko_se_id(const godot::String &p_id);
	godot::String get_ally_ko_se_id() const;
	void set_boss_defeat_flash_se_id(const godot::String &p_id);
	godot::String get_boss_defeat_flash_se_id() const;
	void set_boss_defeat_collapse_start_se_id(const godot::String &p_id);
	godot::String get_boss_defeat_collapse_start_se_id() const;
	void set_boss_defeat_collapse_loop_se_id(const godot::String &p_id);
	godot::String get_boss_defeat_collapse_loop_se_id() const;
};

} // namespace hrpg

#endif // HRPG_GAME_SYSTEM_DATABASE_H
