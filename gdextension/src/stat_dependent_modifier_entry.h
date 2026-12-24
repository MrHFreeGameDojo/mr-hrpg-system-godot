#ifndef HRPG_STAT_DEPENDENT_MODIFIER_ENTRY_H
#define HRPG_STAT_DEPENDENT_MODIFIER_ENTRY_H

#include <cstdint>

#include <godot_cpp/classes/resource.hpp>
#include <godot_cpp/core/class_db.hpp>

#include "battle_types.h"

namespace hrpg {

// ステータス変化の「能力値依存能力値増減」1件分の定義。
// 変化量 = 依存する能力値 × 割合（マイナス値も指定可）
class StatDependentModifierEntry : public godot::Resource {
	GDCLASS(StatDependentModifierEntry, godot::Resource)

private:
	int32_t source_stat = DEP_STAT_ATTACK;
	int32_t target_stat = DEP_STAT_ATTACK;
	double rate = 0.0;

protected:
	static void _bind_methods();

public:
	StatDependentModifierEntry() = default;
	~StatDependentModifierEntry() override = default;

	void set_source_stat(int32_t p_stat);
	int32_t get_source_stat() const;

	void set_target_stat(int32_t p_stat);
	int32_t get_target_stat() const;

	void set_rate(double p_rate);
	double get_rate() const;
};

} // namespace hrpg

#endif // HRPG_STAT_DEPENDENT_MODIFIER_ENTRY_H
