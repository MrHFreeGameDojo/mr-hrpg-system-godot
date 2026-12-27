#ifndef HRPG_JAMMER_ENTRY_H
#define HRPG_JAMMER_ENTRY_H

#include <cstdint>

#include <godot_cpp/classes/resource.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/string.hpp>
#include <godot_cpp/variant/typed_array.hpp>

#include "battle_types.h"
#include "status_inflict_entry.h"
#include "status_remove_entry.h"

namespace hrpg {

// バトラー（共通）・パッシブスキル・状態異常の3箇所で共通利用するジャマー設定1件分の Resource。
class JammerEntry : public godot::Resource {
	GDCLASS(JammerEntry, godot::Resource)

private:
	int32_t trigger_type = JAMMER_TRIGGER_ALLY_ATTACK;
	godot::String skill_id;
	int32_t element_filter_mode = JAMMER_ELEMENT_ANY;
	godot::String target_element_id;
	godot::String condition_id;
	double trigger_rate = 1.0;
	godot::String trigger_message;
	int32_t stat_source = JAMMER_STAT_OWNER;
	bool interrupt_flag = false;

	// 追加効果項目（計算時は常に保持者自身の能力値を使用）
	double self_hp_recover_flat = 0.0;
	double self_hp_recover_max_rate = 0.0;
	double self_hp_recover_level_rate = 0.0;
	double self_mp_recover_flat = 0.0;
	double self_mp_recover_max_rate = 0.0;
	double self_mp_recover_level_rate = 0.0;
	double self_tp_recover_flat = 0.0;
	double self_tp_recover_max_rate = 0.0;
	double self_tp_recover_level_rate = 0.0;
	godot::TypedArray<StatusInflictEntry> self_status_inflicts;
	godot::TypedArray<StatusRemoveEntry> self_status_removes;

protected:
	static void _bind_methods();

public:
	JammerEntry() = default;
	~JammerEntry() override = default;

	void set_trigger_type(int32_t p_type);
	int32_t get_trigger_type() const;

	void set_skill_id(const godot::String &p_id);
	godot::String get_skill_id() const;

	void set_element_filter_mode(int32_t p_mode);
	int32_t get_element_filter_mode() const;

	void set_target_element_id(const godot::String &p_id);
	godot::String get_target_element_id() const;

	void set_condition_id(const godot::String &p_id);
	godot::String get_condition_id() const;

	void set_trigger_rate(double p_rate);
	double get_trigger_rate() const;

	void set_trigger_message(const godot::String &p_msg);
	godot::String get_trigger_message() const;

	void set_stat_source(int32_t p_source);
	int32_t get_stat_source() const;

	void set_interrupt_flag(bool p_flag);
	bool get_interrupt_flag() const;

	void set_self_hp_recover_flat(double p_v);
	double get_self_hp_recover_flat() const;
	void set_self_hp_recover_max_rate(double p_v);
	double get_self_hp_recover_max_rate() const;
	void set_self_hp_recover_level_rate(double p_v);
	double get_self_hp_recover_level_rate() const;

	void set_self_mp_recover_flat(double p_v);
	double get_self_mp_recover_flat() const;
	void set_self_mp_recover_max_rate(double p_v);
	double get_self_mp_recover_max_rate() const;
	void set_self_mp_recover_level_rate(double p_v);
	double get_self_mp_recover_level_rate() const;

	void set_self_tp_recover_flat(double p_v);
	double get_self_tp_recover_flat() const;
	void set_self_tp_recover_max_rate(double p_v);
	double get_self_tp_recover_max_rate() const;
	void set_self_tp_recover_level_rate(double p_v);
	double get_self_tp_recover_level_rate() const;

	void set_self_status_inflicts(const godot::TypedArray<StatusInflictEntry> &p_entries);
	godot::TypedArray<StatusInflictEntry> get_self_status_inflicts() const;
	void set_self_status_removes(const godot::TypedArray<StatusRemoveEntry> &p_entries);
	godot::TypedArray<StatusRemoveEntry> get_self_status_removes() const;

	// 追加効果項目が1つ以上設定されているかを返す
	bool has_self_effects() const;
	// 現在のトリガー種別が割り込みフラグに対応しているかを返す
	bool supports_interrupt() const;
	// 実効割り込みフラグ（非対応トリガー種別では常に false を返す）
	bool is_interrupt_effective() const;
	// 発動スキルが「通常攻撃」指定かどうかを返す
	bool is_normal_attack() const;
	// 発動スキルで通常攻撃を指定するための予約IDを返す
	static godot::String get_normal_attack_skill_id();
};

} // namespace hrpg

#endif // HRPG_JAMMER_ENTRY_H
