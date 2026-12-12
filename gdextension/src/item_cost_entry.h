#ifndef HRPG_ITEM_COST_ENTRY_H
#define HRPG_ITEM_COST_ENTRY_H

#include <cstdint>

#include <godot_cpp/classes/resource.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/string.hpp>

namespace hrpg {

// アクティブスキル実行時に消費するアイテム1件分の定義（アイテムID・消費数）。
class ItemCostEntry : public godot::Resource {
	GDCLASS(ItemCostEntry, godot::Resource)

private:
	godot::String item_id;
	int32_t count = 1;

protected:
	static void _bind_methods();

public:
	ItemCostEntry() = default;
	~ItemCostEntry() override = default;

	void set_item_id(const godot::String &p_id);
	godot::String get_item_id() const;

	void set_count(int32_t p_count);
	int32_t get_count() const;
};

} // namespace hrpg

#endif // HRPG_ITEM_COST_ENTRY_H
