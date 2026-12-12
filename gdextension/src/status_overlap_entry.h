#ifndef HRPG_STATUS_OVERLAP_ENTRY_H
#define HRPG_STATUS_OVERLAP_ENTRY_H

#include <godot_cpp/classes/resource.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/string.hpp>

namespace hrpg {

// 状態異常の重複時に変化または解除するルール 1件分の定義。
// このルールを持つ状態異常が付与されている対象へ trigger_status_id が付与されようとしたとき、
// 元の状態と trigger_status_id は付与されず、result_status_id へ変化する（空文字の場合は元状態を解除のみ）。
class StatusOverlapEntry : public godot::Resource {
	GDCLASS(StatusOverlapEntry, godot::Resource)

private:
	godot::String trigger_status_id;
	godot::String result_status_id;

protected:
	static void _bind_methods();

public:
	StatusOverlapEntry() = default;
	~StatusOverlapEntry() override = default;

	void set_trigger_status_id(const godot::String &p_id);
	godot::String get_trigger_status_id() const;

	void set_result_status_id(const godot::String &p_id);
	godot::String get_result_status_id() const;
};

} // namespace hrpg

#endif // HRPG_STATUS_OVERLAP_ENTRY_H
