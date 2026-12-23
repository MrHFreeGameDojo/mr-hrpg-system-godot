#ifndef HRPG_CONDITION_DATABASE_H
#define HRPG_CONDITION_DATABASE_H

#include <cstdint>

#include <godot_cpp/classes/ref.hpp>
#include <godot_cpp/classes/resource.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/packed_string_array.hpp>
#include <godot_cpp/variant/string.hpp>
#include <godot_cpp/variant/typed_array.hpp>

#include "battle_types.h"

namespace hrpg {

class BattlerState;

// 汎用タグ判定 1件分の定義。
// 判定式: 初期判定値(0 or 1) + 成功タグの合致数 - 失敗タグの合致数 >= 1 なら成功。
// 成功時・失敗時それぞれに「そこで終了」または「次の汎用タグ判定IDへ連鎖」を設定可能。
class TagConditionData : public godot::Resource {
	GDCLASS(TagConditionData, godot::Resource)

private:
	godot::String tag_condition_id = "tag_cond_default";
	godot::String display_name = godot::String::utf8("新規タグ判定");
	godot::PackedStringArray success_tags;
	godot::PackedStringArray fail_tags;
	int32_t default_value = 0; // タグ無しの初期判定値 (0 または 1)
	godot::String on_success_next_id; // 空=判定終了、ID指定=続けてそのタグ判定を実行
	godot::String on_fail_next_id;    // 空=判定終了、ID指定=続けてそのタグ判定を実行

protected:
	static void _bind_methods();

public:
	TagConditionData() = default;
	~TagConditionData() override = default;

	void set_tag_condition_id(const godot::String &p_id);
	godot::String get_tag_condition_id() const;

	void set_display_name(const godot::String &p_name);
	godot::String get_display_name() const;

	void set_success_tags(const godot::PackedStringArray &p_tags);
	godot::PackedStringArray get_success_tags() const;

	void set_fail_tags(const godot::PackedStringArray &p_tags);
	godot::PackedStringArray get_fail_tags() const;

	void set_default_value(int32_t p_val);
	int32_t get_default_value() const;

	void set_on_success_next_id(const godot::String &p_id);
	godot::String get_on_success_next_id() const;

	void set_on_fail_next_id(const godot::String &p_id);
	godot::String get_on_fail_next_id() const;
};

// 全汎用タグ判定を単一ファイル (resources/defaultgame/data/database/tag_condition_database.tres) で管理するデータベース
class TagConditionDatabase : public godot::Resource {
	GDCLASS(TagConditionDatabase, godot::Resource)

private:
	godot::TypedArray<TagConditionData> tag_conditions;

protected:
	static void _bind_methods();

public:
	static constexpr int32_t MAX_CHAIN_DEPTH = 100;

	TagConditionDatabase() = default;
	~TagConditionDatabase() override = default;

	void set_tag_conditions(const godot::TypedArray<TagConditionData> &p_list);
	godot::TypedArray<TagConditionData> get_tag_conditions() const;

	godot::Ref<TagConditionData> get_tag_condition_by_id(const godot::String &p_id) const;

	// 指定タグ配列に対して汎用タグ判定を実行（100回連続で判定したらエラーメッセージを出して終了）
	bool evaluate_tag_condition(const godot::String &p_id, const godot::PackedStringArray &p_target_tags) const;
};

// 汎用条件 1件分の定義。
// 汎用タグ判定（複数）、レベル、現在ターン、HP、MP、TP、状態異常（複数）を組み合わせて判定する。
class ConditionData : public godot::Resource {
	GDCLASS(ConditionData, godot::Resource)

private:
	godot::String condition_id = "cond_default";
	godot::String display_name = godot::String::utf8("新規汎用条件");

	// 汎用タグ判定ID（複数設定可：すべて成功で合致）
	godot::PackedStringArray tag_condition_ids;

	// レベル条件（指定値以上・指定値以下・指定値の倍数を独立して同時設定可）
	bool level_min_enabled = false;
	int32_t level_min_value = 1;
	bool level_max_enabled = false;
	int32_t level_max_value = 99;
	bool level_multiple_enabled = false;
	int32_t level_multiple_value = 1;

	// 現在ターン条件（指定値以上・指定値以下・指定値の倍数を独立して同時設定可）
	bool turn_min_enabled = false;
	int32_t turn_min_value = 1;
	bool turn_max_enabled = false;
	int32_t turn_max_value = 99;
	bool turn_multiple_enabled = false;
	int32_t turn_multiple_value = 1;

	// HP条件（指定値以上・指定値以下を独立して同時設定可）
	bool hp_min_enabled = false;
	int32_t hp_min_value = 0;
	bool hp_max_enabled = false;
	int32_t hp_max_value = 0;

	// MP条件（指定値以上・指定値以下を独立して同時設定可）
	bool mp_min_enabled = false;
	int32_t mp_min_value = 0;
	bool mp_max_enabled = false;
	int32_t mp_max_value = 0;

	// TP条件（指定値以上・指定値以下を独立して同時設定可）
	bool tp_min_enabled = false;
	double tp_min_value = 0.0;
	bool tp_max_enabled = false;
	double tp_max_value = 0.0;

	// 旧比較モード互換用（既存 .tres のデシリアライズ互換のみ維持）
	int32_t level_compare_mode = COMPARE_MODE_NONE;
	int32_t level_value = 1;
	int32_t turn_compare_mode = COMPARE_MODE_NONE;
	int32_t turn_value = 1;
	int32_t hp_compare_mode = COMPARE_MODE_NONE;
	int32_t hp_value = 0;
	int32_t mp_compare_mode = COMPARE_MODE_NONE;
	int32_t mp_value = 0;
	int32_t tp_compare_mode = COMPARE_MODE_NONE;
	double tp_value = 0.0;

	void sync_legacy_level();
	void sync_legacy_turn();
	void sync_legacy_hp();
	void sync_legacy_mp();
	void sync_legacy_tp();

	// 状態異常（かかっているかどうか判定・複数設定可：すべて付与中で合致）
	godot::PackedStringArray required_status_ids;
	// フラグ条件（フラグ名DB参照・複数設定可：すべてONで合致）
	godot::PackedStringArray required_flag_ids;

protected:
	static void _bind_methods();

public:
	ConditionData() = default;
	~ConditionData() override = default;

	void set_condition_id(const godot::String &p_id);
	godot::String get_condition_id() const;

	void set_display_name(const godot::String &p_name);
	godot::String get_display_name() const;

	void set_tag_condition_ids(const godot::PackedStringArray &p_ids);
	godot::PackedStringArray get_tag_condition_ids() const;

	// 分離されたレベル条件
	void set_level_min_enabled(bool p_v);
	bool get_level_min_enabled() const;
	void set_level_min_value(int32_t p_val);
	int32_t get_level_min_value() const;
	void set_level_max_enabled(bool p_v);
	bool get_level_max_enabled() const;
	void set_level_max_value(int32_t p_val);
	int32_t get_level_max_value() const;
	void set_level_multiple_enabled(bool p_v);
	bool get_level_multiple_enabled() const;
	void set_level_multiple_value(int32_t p_val);
	int32_t get_level_multiple_value() const;

	// 分離された現在ターン条件
	void set_turn_min_enabled(bool p_v);
	bool get_turn_min_enabled() const;
	void set_turn_min_value(int32_t p_val);
	int32_t get_turn_min_value() const;
	void set_turn_max_enabled(bool p_v);
	bool get_turn_max_enabled() const;
	void set_turn_max_value(int32_t p_val);
	int32_t get_turn_max_value() const;
	void set_turn_multiple_enabled(bool p_v);
	bool get_turn_multiple_enabled() const;
	void set_turn_multiple_value(int32_t p_val);
	int32_t get_turn_multiple_value() const;

	// 分離された HP / MP / TP 条件
	void set_hp_min_enabled(bool p_v);
	bool get_hp_min_enabled() const;
	void set_hp_min_value(int32_t p_val);
	int32_t get_hp_min_value() const;
	void set_hp_max_enabled(bool p_v);
	bool get_hp_max_enabled() const;
	void set_hp_max_value(int32_t p_val);
	int32_t get_hp_max_value() const;

	void set_mp_min_enabled(bool p_v);
	bool get_mp_min_enabled() const;
	void set_mp_min_value(int32_t p_val);
	int32_t get_mp_min_value() const;
	void set_mp_max_enabled(bool p_v);
	bool get_mp_max_enabled() const;
	void set_mp_max_value(int32_t p_val);
	int32_t get_mp_max_value() const;

	void set_tp_min_enabled(bool p_v);
	bool get_tp_min_enabled() const;
	void set_tp_min_value(double p_val);
	double get_tp_min_value() const;
	void set_tp_max_enabled(bool p_v);
	bool get_tp_max_enabled() const;
	void set_tp_max_value(double p_val);
	double get_tp_max_value() const;

	// 旧比較モード互換アクセサ
	void set_level_compare_mode(int32_t p_mode);
	int32_t get_level_compare_mode() const;
	void set_level_value(int32_t p_val);
	int32_t get_level_value() const;

	void set_turn_compare_mode(int32_t p_mode);
	int32_t get_turn_compare_mode() const;
	void set_turn_value(int32_t p_val);
	int32_t get_turn_value() const;

	void set_hp_compare_mode(int32_t p_mode);
	int32_t get_hp_compare_mode() const;
	void set_hp_value(int32_t p_val);
	int32_t get_hp_value() const;

	void set_mp_compare_mode(int32_t p_mode);
	int32_t get_mp_compare_mode() const;
	void set_mp_value(int32_t p_val);
	int32_t get_mp_value() const;

	void set_tp_compare_mode(int32_t p_mode);
	int32_t get_tp_compare_mode() const;
	void set_tp_value(double p_val);
	double get_tp_value() const;

	void set_required_status_ids(const godot::PackedStringArray &p_ids);
	godot::PackedStringArray get_required_status_ids() const;

	void set_required_flag_ids(const godot::PackedStringArray &p_ids);
	godot::PackedStringArray get_required_flag_ids() const;
};

// 全汎用条件を単一ファイル (resources/defaultgame/data/database/condition_database.tres) で管理するデータベース
class ConditionDatabase : public godot::Resource {
	GDCLASS(ConditionDatabase, godot::Resource)

private:
	godot::TypedArray<ConditionData> conditions;
	godot::Dictionary runtime_flags; // ランタイムゲームフラグ辞書 (flag_key -> bool)

protected:
	static void _bind_methods();

public:
	ConditionDatabase() = default;
	~ConditionDatabase() override = default;

	void set_conditions(const godot::TypedArray<ConditionData> &p_list);
	godot::TypedArray<ConditionData> get_conditions() const;

	godot::Ref<ConditionData> get_condition_by_id(const godot::String &p_id) const;

	void set_runtime_flags(const godot::Dictionary &p_flags);
	godot::Dictionary get_runtime_flags() const;

	// 指定バトラー・現在ターン・タグDBを使って汎用条件を評価
	bool evaluate_condition(
			const godot::String &p_condition_id,
			const godot::Ref<BattlerState> &p_battler,
			int32_t p_current_turn,
			const godot::Ref<TagConditionDatabase> &p_tag_db,
			const godot::PackedStringArray &p_extra_tags = godot::PackedStringArray()) const;

	// 内部高速・参照カウント非依存版（BattlerState 自身のパッシブ発動条件評価用）
	bool evaluate_condition_raw(
			const godot::String &p_condition_id,
			const BattlerState *p_battler,
			int32_t p_current_turn,
			const godot::Ref<TagConditionDatabase> &p_tag_db,
			const godot::PackedStringArray &p_extra_tags = godot::PackedStringArray(),
			const godot::Dictionary *p_flags_override = nullptr) const;

	// 弱点/耐性無視系8種の条件設定で「無条件ON」を指定するための予約IDを返す
	static godot::String get_always_on_condition_id();
};

} // namespace hrpg

#endif // HRPG_CONDITION_DATABASE_H
