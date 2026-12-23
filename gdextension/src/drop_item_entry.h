#ifndef HRPG_DROP_ITEM_ENTRY_H
#define HRPG_DROP_ITEM_ENTRY_H

#include <cstdint>

#include <godot_cpp/classes/resource.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/string.hpp>

namespace hrpg {

// 敵バトラーのドロップアイテム／盗むアイテム／アイテム変化で共用する1件分のエントリ定義。
// アイテム系スキルまたは装備のID、確率分子・分母、盗むスキル追加個数無効フラグを保持する。
class DropItemEntry : public godot::Resource {
	GDCLASS(DropItemEntry, godot::Resource)

public:
	enum RewardKind : int32_t {
		REWARD_KIND_ITEM = 0,      // アイテム系スキル（SkillDatabase参照）
		REWARD_KIND_EQUIPMENT = 1  // 装備（EquipmentDatabase参照）
	};

private:
	int32_t reward_kind = REWARD_KIND_ITEM;
	godot::String target_id;
	int32_t chance_numerator = 1;
	int32_t chance_denominator = 1;
	bool disable_steal_bonus_count = false; // ドロップアイテム用：盗むスキル追加個数無効フラグ

protected:
	static void _bind_methods();

public:
	DropItemEntry() = default;
	~DropItemEntry() override = default;

	void set_reward_kind(int32_t p_kind);
	int32_t get_reward_kind() const;

	void set_target_id(const godot::String &p_id);
	godot::String get_target_id() const;

	void set_chance_numerator(int32_t p_num);
	int32_t get_chance_numerator() const;

	void set_chance_denominator(int32_t p_denom);
	int32_t get_chance_denominator() const;

	void set_disable_steal_bonus_count(bool p_v);
	bool get_disable_steal_bonus_count() const;

	double get_probability() const;
};

} // namespace hrpg

#endif // HRPG_DROP_ITEM_ENTRY_H
