#ifndef HRPG_STAT_GROWTH_ENTRY_H
#define HRPG_STAT_GROWTH_ENTRY_H

#include <cstdint>

#include <godot_cpp/classes/resource.hpp>
#include <godot_cpp/core/class_db.hpp>

#include "battle_types.h"

namespace hrpg {

// アイテム使用時の恒久能力値変化 1セット分の定義。
// target_stat は DEP_STAT_MAX_HP (1) ～ DEP_STAT_CUSTOM_5 (12)。
class StatGrowthEntry : public godot::Resource {
	GDCLASS(StatGrowthEntry, godot::Resource)

private:
	int32_t target_stat = DEP_STAT_MAX_HP;
	int32_t min_amount = 0;
	int32_t max_amount = 0;

protected:
	static void _bind_methods();

public:
	StatGrowthEntry() = default;
	~StatGrowthEntry() override = default;

	void set_target_stat(int32_t p_stat);
	int32_t get_target_stat() const;

	void set_min_amount(int32_t p_amount);
	int32_t get_min_amount() const;

	void set_max_amount(int32_t p_amount);
	int32_t get_max_amount() const;
};

} // namespace hrpg

#endif // HRPG_STAT_GROWTH_ENTRY_H
