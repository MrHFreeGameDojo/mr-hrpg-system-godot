#ifndef HRPG_STATUS_REMOVE_ENTRY_H
#define HRPG_STATUS_REMOVE_ENTRY_H

#include <godot_cpp/classes/resource.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/string.hpp>

namespace hrpg {

// スキル実行時に解除する状態異常1件分の設定（状態ID・解除率）。
class StatusRemoveEntry : public godot::Resource {
	GDCLASS(StatusRemoveEntry, godot::Resource)

private:
	godot::String status_id;
	double chance = 1.0;

protected:
	static void _bind_methods();

public:
	StatusRemoveEntry() = default;
	~StatusRemoveEntry() override = default;

	void set_status_id(const godot::String &p_id);
	godot::String get_status_id() const;

	void set_chance(double p_chance);
	double get_chance() const;
};

} // namespace hrpg

#endif // HRPG_STATUS_REMOVE_ENTRY_H
