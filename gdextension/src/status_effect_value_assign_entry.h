#ifndef HRPG_STATUS_EFFECT_VALUE_ASSIGN_ENTRY_H
#define HRPG_STATUS_EFFECT_VALUE_ASSIGN_ENTRY_H

#include <cstdint>

#include <godot_cpp/classes/resource.hpp>
#include <godot_cpp/core/class_db.hpp>

#include "battle_types.h"

namespace hrpg {

// 状態異常付与時の「能力値への効果量代入」1セット分の定義。
// 発動者の source_stat × source_rate を、対象者の target_stat へスナップショット代入する。
class StatusEffectValueAssignEntry : public godot::Resource {
	GDCLASS(StatusEffectValueAssignEntry, godot::Resource)

private:
	int32_t source_stat = DEP_STAT_NONE;
	double source_rate = 0.0;
	int32_t target_stat = DEP_STAT_NONE;

protected:
	static void _bind_methods();

public:
	StatusEffectValueAssignEntry() = default;
	~StatusEffectValueAssignEntry() override = default;

	void set_source_stat(int32_t p_stat);
	int32_t get_source_stat() const;

	void set_source_rate(double p_rate);
	double get_source_rate() const;

	void set_target_stat(int32_t p_stat);
	int32_t get_target_stat() const;
};

} // namespace hrpg

#endif // HRPG_STATUS_EFFECT_VALUE_ASSIGN_ENTRY_H
