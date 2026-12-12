#include "status_overlap_entry.h"

namespace hrpg {

void StatusOverlapEntry::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_trigger_status_id", "id"), &StatusOverlapEntry::set_trigger_status_id);
	ClassDB::bind_method(D_METHOD("get_trigger_status_id"), &StatusOverlapEntry::get_trigger_status_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "trigger_status_id"), "set_trigger_status_id", "get_trigger_status_id");

	ClassDB::bind_method(D_METHOD("set_result_status_id", "id"), &StatusOverlapEntry::set_result_status_id);
	ClassDB::bind_method(D_METHOD("get_result_status_id"), &StatusOverlapEntry::get_result_status_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "result_status_id"), "set_result_status_id", "get_result_status_id");
}

void StatusOverlapEntry::set_trigger_status_id(const godot::String &p_id) { trigger_status_id = p_id; }
godot::String StatusOverlapEntry::get_trigger_status_id() const { return trigger_status_id; }
void StatusOverlapEntry::set_result_status_id(const godot::String &p_id) { result_status_id = p_id; }
godot::String StatusOverlapEntry::get_result_status_id() const { return result_status_id; }

} // namespace hrpg
