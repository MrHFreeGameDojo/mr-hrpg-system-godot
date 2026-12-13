#ifndef HRPG_AUDIO_DATABASE_H
#define HRPG_AUDIO_DATABASE_H

#include <cstdint>

#include <godot_cpp/classes/ref.hpp>
#include <godot_cpp/classes/resource.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/string.hpp>
#include <godot_cpp/variant/typed_array.hpp>

namespace hrpg {

// BGM / BGS / ME / SE データベースの1項目定義。
// - volume: 音量 (0〜100, 既定 100)
// - frequency: 周波数 (10〜200%, 既定 100)
//     * .mid 形式では再生速度倍率 (frequency / 100.0) として扱い、音程は変えない。
//     * .ogg 形式では再生速度と音程を連動して変える。
// - pitch_shift: 音程移調 (-24〜+24 半音, 既定 0)
//     * BGM / ME の .mid 形式のみ使用（再生速度を変えずに移調する）。
class AudioEntryData : public godot::Resource {
	GDCLASS(AudioEntryData, godot::Resource)

public:
	static constexpr int32_t MIN_VOLUME = 0;
	static constexpr int32_t MAX_VOLUME = 100;
	static constexpr int32_t MIN_FREQUENCY = 10;
	static constexpr int32_t MAX_FREQUENCY = 200;
	static constexpr int32_t MIN_PITCH_SHIFT = -24;
	static constexpr int32_t MAX_PITCH_SHIFT = 24;

private:
	godot::String audio_id = "audio_1";
	godot::String display_name = godot::String::utf8("新規オーディオ");
	godot::String file_path;
	int32_t volume = 100;
	int32_t frequency = 100;
	int32_t pitch_shift = 0;

protected:
	static void _bind_methods();

public:
	AudioEntryData() = default;
	~AudioEntryData() override = default;

	void set_audio_id(const godot::String &p_id);
	godot::String get_audio_id() const;

	void set_display_name(const godot::String &p_name);
	godot::String get_display_name() const;

	void set_file_path(const godot::String &p_path);
	godot::String get_file_path() const;

	void set_volume(int32_t p_volume);
	int32_t get_volume() const;

	void set_frequency(int32_t p_frequency);
	int32_t get_frequency() const;

	void set_pitch_shift(int32_t p_pitch_shift);
	int32_t get_pitch_shift() const;
};

// BGM / BGS / ME / SE の各種オーディオデータベース共通コンテナ Resource。
class AudioDatabase : public godot::Resource {
	GDCLASS(AudioDatabase, godot::Resource)

private:
	godot::TypedArray<AudioEntryData> entries;

protected:
	static void _bind_methods();

public:
	AudioDatabase() = default;
	~AudioDatabase() override = default;

	void set_entries(const godot::TypedArray<AudioEntryData> &p_entries);
	godot::TypedArray<AudioEntryData> get_entries() const;

	godot::Ref<AudioEntryData> get_entry_by_id(const godot::String &p_id) const;
	godot::String get_display_name_by_id(const godot::String &p_id) const;
};

} // namespace hrpg

#endif // HRPG_AUDIO_DATABASE_H
