#include "icon_set_database.h"

#include <algorithm>

namespace hrpg {

void IconSetData::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_icon_set_id", "id"), &IconSetData::set_icon_set_id);
	ClassDB::bind_method(D_METHOD("get_icon_set_id"), &IconSetData::get_icon_set_id);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "icon_set_id", PROPERTY_HINT_RANGE, "0,999999,1"), "set_icon_set_id", "get_icon_set_id");

	ClassDB::bind_method(D_METHOD("set_display_name", "name"), &IconSetData::set_display_name);
	ClassDB::bind_method(D_METHOD("get_display_name"), &IconSetData::get_display_name);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "display_name"), "set_display_name", "get_display_name");

	ClassDB::bind_method(D_METHOD("set_image_path", "path"), &IconSetData::set_image_path);
	ClassDB::bind_method(D_METHOD("get_image_path"), &IconSetData::get_image_path);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "image_path"), "set_image_path", "get_image_path");

	ClassDB::bind_method(D_METHOD("set_h_frames", "frames"), &IconSetData::set_h_frames);
	ClassDB::bind_method(D_METHOD("get_h_frames"), &IconSetData::get_h_frames);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "h_frames", PROPERTY_HINT_RANGE, "1,4096,1"), "set_h_frames", "get_h_frames");

	ClassDB::bind_method(D_METHOD("set_v_frames", "frames"), &IconSetData::set_v_frames);
	ClassDB::bind_method(D_METHOD("get_v_frames"), &IconSetData::get_v_frames);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "v_frames", PROPERTY_HINT_RANGE, "1,4096,1"), "set_v_frames", "get_v_frames");

	ClassDB::bind_method(D_METHOD("get_total_frames"), &IconSetData::get_total_frames);
	ClassDB::bind_method(D_METHOD("is_valid_pattern_index", "index"), &IconSetData::is_valid_pattern_index);
}

void IconSetData::set_icon_set_id(int32_t p_id) {
	icon_set_id = std::max<int32_t>(0, p_id);
}

int32_t IconSetData::get_icon_set_id() const {
	return icon_set_id;
}

void IconSetData::set_display_name(const godot::String &p_name) {
	display_name = p_name;
}

godot::String IconSetData::get_display_name() const {
	return display_name;
}

void IconSetData::set_image_path(const godot::String &p_path) {
	image_path = p_path;
}

godot::String IconSetData::get_image_path() const {
	return image_path;
}

void IconSetData::set_h_frames(int32_t p_frames) {
	h_frames = std::max<int32_t>(1, p_frames);
}

int32_t IconSetData::get_h_frames() const {
	return h_frames;
}

void IconSetData::set_v_frames(int32_t p_frames) {
	v_frames = std::max<int32_t>(1, p_frames);
}

int32_t IconSetData::get_v_frames() const {
	return v_frames;
}

int32_t IconSetData::get_total_frames() const {
	const int64_t total = static_cast<int64_t>(std::max<int32_t>(1, h_frames)) * static_cast<int64_t>(std::max<int32_t>(1, v_frames));
	return static_cast<int32_t>(std::min<int64_t>(total, 2147483647LL));
}

bool IconSetData::is_valid_pattern_index(int32_t p_index) const {
	return p_index >= 0 && p_index < get_total_frames();
}

void IconSetDatabase::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_icon_sets", "icon_sets"), &IconSetDatabase::set_icon_sets);
	ClassDB::bind_method(D_METHOD("get_icon_sets"), &IconSetDatabase::get_icon_sets);
	const String arr_hint = String::num(Variant::OBJECT) + "/" + String::num(PROPERTY_HINT_RESOURCE_TYPE) + ":IconSetData";
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "icon_sets", PROPERTY_HINT_ARRAY_TYPE, arr_hint), "set_icon_sets", "get_icon_sets");

	ClassDB::bind_method(D_METHOD("get_icon_set_by_id", "icon_set_id"), &IconSetDatabase::get_icon_set_by_id);
	ClassDB::bind_method(D_METHOD("get_next_icon_set_id"), &IconSetDatabase::get_next_icon_set_id);
	ClassDB::bind_method(D_METHOD("is_valid_icon_ref", "icon_set_id", "pattern_index"), &IconSetDatabase::is_valid_icon_ref);
}

void IconSetDatabase::set_icon_sets(const godot::TypedArray<IconSetData> &p_icon_sets) {
	icon_sets = p_icon_sets;
}

godot::TypedArray<IconSetData> IconSetDatabase::get_icon_sets() const {
	return icon_sets;
}

godot::Ref<IconSetData> IconSetDatabase::get_icon_set_by_id(int32_t p_icon_set_id) const {
	if (p_icon_set_id < 0) {
		return godot::Ref<IconSetData>();
	}
	for (int64_t i = 0; i < icon_sets.size(); ++i) {
		const godot::Ref<IconSetData> entry = icon_sets[i];
		if (entry.is_valid() && entry->get_icon_set_id() == p_icon_set_id) {
			return entry;
		}
	}
	return godot::Ref<IconSetData>();
}

int32_t IconSetDatabase::get_next_icon_set_id() const {
	int32_t max_id = -1;
	for (int64_t i = 0; i < icon_sets.size(); ++i) {
		const godot::Ref<IconSetData> entry = icon_sets[i];
		if (entry.is_valid()) {
			max_id = std::max(max_id, entry->get_icon_set_id());
		}
	}
	return max_id + 1;
}

bool IconSetDatabase::is_valid_icon_ref(int32_t p_icon_set_id, int32_t p_pattern_index) const {
	const godot::Ref<IconSetData> entry = get_icon_set_by_id(p_icon_set_id);
	if (!entry.is_valid()) {
		return false;
	}
	if (entry->get_image_path().strip_edges().is_empty()) {
		return false;
	}
	return entry->is_valid_pattern_index(p_pattern_index);
}

} // namespace hrpg
