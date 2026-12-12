#include "audio_database.h"

#include <algorithm>

namespace hrpg {

void AudioEntryData::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_audio_id", "id"), &AudioEntryData::set_audio_id);
	ClassDB::bind_method(D_METHOD("get_audio_id"), &AudioEntryData::get_audio_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "audio_id"), "set_audio_id", "get_audio_id");

	ClassDB::bind_method(D_METHOD("set_display_name", "name"), &AudioEntryData::set_display_name);
	ClassDB::bind_method(D_METHOD("get_display_name"), &AudioEntryData::get_display_name);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "display_name"), "set_display_name", "get_display_name");

	ClassDB::bind_method(D_METHOD("set_file_path", "path"), &AudioEntryData::set_file_path);
	ClassDB::bind_method(D_METHOD("get_file_path"), &AudioEntryData::get_file_path);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "file_path"), "set_file_path", "get_file_path");

	ClassDB::bind_method(D_METHOD("set_volume", "volume"), &AudioEntryData::set_volume);
	ClassDB::bind_method(D_METHOD("get_volume"), &AudioEntryData::get_volume);
	ADD_PROPERTY(
			PropertyInfo(Variant::INT, "volume", PROPERTY_HINT_RANGE, "0,100,1"),
			"set_volume",
			"get_volume");

	ClassDB::bind_method(D_METHOD("set_frequency", "frequency"), &AudioEntryData::set_frequency);
	ClassDB::bind_method(D_METHOD("get_frequency"), &AudioEntryData::get_frequency);
	ADD_PROPERTY(
			PropertyInfo(Variant::INT, "frequency", PROPERTY_HINT_RANGE, "10,200,1"),
			"set_frequency",
			"get_frequency");

	ClassDB::bind_method(D_METHOD("set_pitch_shift", "pitch_shift"), &AudioEntryData::set_pitch_shift);
	ClassDB::bind_method(D_METHOD("get_pitch_shift"), &AudioEntryData::get_pitch_shift);
	ADD_PROPERTY(
			PropertyInfo(Variant::INT, "pitch_shift", PROPERTY_HINT_RANGE, "-24,24,1"),
			"set_pitch_shift",
			"get_pitch_shift");

	BIND_CONSTANT(MIN_VOLUME);
	BIND_CONSTANT(MAX_VOLUME);
	BIND_CONSTANT(MIN_FREQUENCY);
	BIND_CONSTANT(MAX_FREQUENCY);
	BIND_CONSTANT(MIN_PITCH_SHIFT);
	BIND_CONSTANT(MAX_PITCH_SHIFT);
}

void AudioEntryData::set_audio_id(const godot::String &p_id) {
	audio_id = p_id;
}

godot::String AudioEntryData::get_audio_id() const {
	return audio_id;
}

void AudioEntryData::set_display_name(const godot::String &p_name) {
	display_name = p_name;
}

godot::String AudioEntryData::get_display_name() const {
	return display_name;
}

void AudioEntryData::set_file_path(const godot::String &p_path) {
	file_path = p_path;
}

godot::String AudioEntryData::get_file_path() const {
	return file_path;
}

void AudioEntryData::set_volume(int32_t p_volume) {
	volume = std::clamp(p_volume, MIN_VOLUME, MAX_VOLUME);
}

int32_t AudioEntryData::get_volume() const {
	return volume;
}

void AudioEntryData::set_frequency(int32_t p_frequency) {
	frequency = std::clamp(p_frequency, MIN_FREQUENCY, MAX_FREQUENCY);
}

int32_t AudioEntryData::get_frequency() const {
	return frequency;
}

void AudioEntryData::set_pitch_shift(int32_t p_pitch_shift) {
	pitch_shift = std::clamp(p_pitch_shift, MIN_PITCH_SHIFT, MAX_PITCH_SHIFT);
}

int32_t AudioEntryData::get_pitch_shift() const {
	return pitch_shift;
}

void AudioDatabase::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_entries", "entries"), &AudioDatabase::set_entries);
	ClassDB::bind_method(D_METHOD("get_entries"), &AudioDatabase::get_entries);
	ADD_PROPERTY(
			PropertyInfo(Variant::ARRAY, "entries", PROPERTY_HINT_ARRAY_TYPE, "AudioEntryData"),
			"set_entries",
			"get_entries");

	ClassDB::bind_method(D_METHOD("get_entry_by_id", "id"), &AudioDatabase::get_entry_by_id);
	ClassDB::bind_method(D_METHOD("get_display_name_by_id", "id"), &AudioDatabase::get_display_name_by_id);
}

void AudioDatabase::set_entries(const godot::TypedArray<AudioEntryData> &p_entries) {
	entries = p_entries;
}

godot::TypedArray<AudioEntryData> AudioDatabase::get_entries() const {
	return entries;
}

godot::Ref<AudioEntryData> AudioDatabase::get_entry_by_id(const godot::String &p_id) const {
	const godot::String target = p_id.strip_edges();
	if (target.is_empty()) {
		return godot::Ref<AudioEntryData>();
	}
	for (int32_t i = 0; i < entries.size(); ++i) {
		godot::Ref<AudioEntryData> entry = entries[i];
		if (entry.is_valid() && entry->get_audio_id() == target) {
			return entry;
		}
	}
	return godot::Ref<AudioEntryData>();
}

godot::String AudioDatabase::get_display_name_by_id(const godot::String &p_id) const {
	godot::Ref<AudioEntryData> entry = get_entry_by_id(p_id);
	if (entry.is_valid()) {
		const godot::String dname = entry->get_display_name().strip_edges();
		return dname.is_empty() ? entry->get_audio_id() : dname;
	}
	return p_id;
}

} // namespace hrpg
