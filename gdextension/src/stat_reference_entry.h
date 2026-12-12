#ifndef HRPG_STAT_REFERENCE_ENTRY_H
#define HRPG_STAT_REFERENCE_ENTRY_H

#include <cstdint>

#include <godot_cpp/classes/resource.hpp>
#include <godot_cpp/core/class_db.hpp>

#include "battle_types.h"

namespace hrpg {

// スキルの攻撃力参照能力値・防御力参照能力値の1件分の定義。
// 対象能力値（攻撃力/防御力/魔法力/抵抗力/敏捷性/カスタム1～5）とその適用倍率を設定する。
class StatReferenceEntry : public godot::Resource {
	GDCLASS(StatReferenceEntry, godot::Resource)

private:
	int32_t stat_type = STAT_TYPE_ATTACK;
	double multiplier = 1.0;

protected:
	static void _bind_methods();

public:
	StatReferenceEntry() = default;
	~StatReferenceEntry() override = default;

	void set_stat_type(int32_t p_type);
	int32_t get_stat_type() const;

	void set_multiplier(double p_mult);
	double get_multiplier() const;
};

} // namespace hrpg

#endif // HRPG_STAT_REFERENCE_ENTRY_H
