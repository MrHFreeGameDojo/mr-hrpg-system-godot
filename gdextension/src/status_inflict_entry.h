#ifndef HRPG_STATUS_INFLICT_ENTRY_H
#define HRPG_STATUS_INFLICT_ENTRY_H

#include <cstdint>

#include <godot_cpp/classes/resource.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/string.hpp>

namespace hrpg {

// 攻撃時やスキル実行時に付与する状態異常1件分の設定（状態ID・付与率・持続ターン上書き）。
// duration_override が 0 の場合は状態異常データベース側の基本持続ターンを使用する。
class StatusInflictEntry : public godot::Resource {
	GDCLASS(StatusInflictEntry, godot::Resource)

private:
	godot::String status_id;
	double chance = 1.0;
	int32_t duration_override = 0;

protected:
	static void _bind_methods();

public:
	StatusInflictEntry() = default;
	~StatusInflictEntry() override = default;

	void set_status_id(const godot::String &p_id);
	godot::String get_status_id() const;

	void set_chance(double p_chance);
	double get_chance() const;

	void set_duration_override(int32_t p_turns);
	int32_t get_duration_override() const;
};

} // namespace hrpg

#endif // HRPG_STATUS_INFLICT_ENTRY_H
