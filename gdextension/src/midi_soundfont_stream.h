#ifndef HRPG_MIDI_SOUNDFONT_STREAM_H
#define HRPG_MIDI_SOUNDFONT_STREAM_H

#include <cstdint>
#include <memory>
#include <mutex>
#include <vector>

#include <godot_cpp/classes/audio_frame.hpp>
#include <godot_cpp/classes/audio_stream.hpp>
#include <godot_cpp/classes/audio_stream_playback.hpp>
#include <godot_cpp/classes/ref.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/string.hpp>

namespace hrpg {

// SoundFont2 (.sf2) の解析済みデータを保持する共有バンク。
struct SoundFontBank {
	struct SampleHeader {
		uint32_t start = 0;
		uint32_t end = 0;
		uint32_t start_loop = 0;
		uint32_t end_loop = 0;
		uint32_t sample_rate = 44100;
		uint8_t original_pitch = 60;
		int8_t pitch_correction = 0;
		uint16_t sample_link = 0;
		uint16_t sample_type = 1;
	};

	struct ZoneParams {
		uint8_t key_lo = 0;
		uint8_t key_hi = 127;
		uint8_t vel_lo = 0;
		uint8_t vel_hi = 127;
		int32_t start_addr_offset = 0;
		int32_t end_addr_offset = 0;
		int32_t start_loop_offset = 0;
		int32_t end_loop_offset = 0;
		int32_t overriding_root_key = -1;
		int32_t coarse_tune = 0;
		int32_t fine_tune = 0;
		int32_t scale_tuning = 100;
		int32_t sample_modes = 0; // 0: no loop, 1: loop continuous, 3: loop during sustain
		int32_t exclusive_class = 0;
		int32_t pan = 0;                 // -500..+500 (0.1%)
		int32_t initial_attenuation = 0; // centibels (0..1440)
		int32_t attack_tc = -12000;
		int32_t hold_tc = -12000;
		int32_t decay_tc = -12000;
		int32_t sustain_cb = 0;
		int32_t release_tc = -12000;
		int32_t target_id = -1; // instrument index (preset zone) or sample index (inst zone)
		bool has_target = false;
	};

	struct Instrument {
		ZoneParams global_zone;
		std::vector<ZoneParams> zones;
	};

	struct Preset {
		uint16_t preset_num = 0;
		uint16_t bank = 0;
		ZoneParams global_zone;
		std::vector<ZoneParams> zones;
	};

	std::vector<int16_t> samples;
	std::vector<SampleHeader> sample_headers;
	std::vector<Instrument> instruments;
	std::vector<Preset> presets;
	bool valid = false;

	bool load_from_bytes(const uint8_t *p_data, size_t p_size);
	const Preset *find_preset(uint16_t p_bank, uint16_t p_program) const;
};

// 解析済み SMF (.mid) シーケンスデータ。
struct MidiSequenceData {
	enum EventType : uint8_t {
		EVT_NOTE_OFF = 0,
		EVT_NOTE_ON = 1,
		EVT_CONTROL_CHANGE = 2,
		EVT_PROGRAM_CHANGE = 3,
		EVT_PITCH_BEND = 4,
		EVT_TEMPO = 5,
		EVT_CC111_LOOP = 6,
	};

	struct Event {
		int64_t tick = 0;
		uint32_t order = 0;
		uint8_t type = EVT_NOTE_OFF;
		uint8_t channel = 0;
		uint8_t data1 = 0;
		uint8_t data2 = 0;
		uint32_t tempo_us = 500000;
	};

	uint16_t division = 480;
	int64_t total_ticks = 0;
	int64_t loop_start_tick = 0;
	bool has_cc111_loop = false;
	std::vector<Event> events;
	bool valid = false;

	bool load_from_bytes(const uint8_t *p_data, size_t p_size);
};

// SoundFont2 共有キャッシュ管理（重複ロード回避）
class SoundFontCache {
public:
	static std::shared_ptr<SoundFontBank> get_or_load(const godot::String &p_path);
	static void clear_cache();
};

// SoundFont + SMF 再生用 AudioStreamPlayback 実装。
class AudioStreamPlaybackMidi : public godot::AudioStreamPlayback {
	GDCLASS(AudioStreamPlaybackMidi, godot::AudioStreamPlayback)

private:
	struct ChannelState {
		uint8_t bank_msb = 0;
		uint8_t bank_lsb = 0;
		uint8_t program = 0;
		uint8_t volume = 100;
		uint8_t pan = 64;
		uint8_t expression = 127;
		bool sustain = false;
		int16_t pitch_bend = 0; // -8192..+8191
		float pitch_bend_range = 2.0f;
		uint16_t rpn = 0x3FFF;
	};

	struct Voice {
		enum EnvStage : uint8_t {
			ENV_OFF = 0,
			ENV_ATTACK,
			ENV_HOLD,
			ENV_DECAY,
			ENV_SUSTAIN,
			ENV_RELEASE,
		};

		bool active = false;
		bool note_held = false;
		bool sustained = false;
		uint8_t channel = 0;
		uint8_t orig_note = 60;
		uint8_t played_note = 60;
		uint8_t velocity = 100;
		int32_t exclusive_class = 0;

		uint32_t start_sample = 0;
		uint32_t end_sample = 0;
		uint32_t loop_start = 0;
		uint32_t loop_end = 0;
		int32_t sample_modes = 0;
		double sample_pos = 0.0;
		double base_phase_inc = 1.0;

		float base_gain = 1.0f;
		float pan_left = 0.707f;
		float pan_right = 0.707f;

		EnvStage env_stage = ENV_OFF;
		double env_level = 0.0;
		double env_time = 0.0;
		double attack_sec = 0.001;
		double hold_sec = 0.0;
		double decay_sec = 0.001;
		double sustain_level = 1.0;
		double release_sec = 0.02;
		double release_start_level = 0.0;
		uint64_t age = 0;
	};

	static constexpr int32_t MAX_VOICES = 64;
	static constexpr int32_t CHANNEL_COUNT = 16;

	std::shared_ptr<SoundFontBank> sf_bank;
	std::shared_ptr<MidiSequenceData> sequence;
	bool loop_enabled = true;
	double speed_scale = 1.0;
	int32_t transpose_semitones = 0;
	double master_gain = 1.0;

	bool playing = false;
	bool sequence_ended = false;
	int32_t loop_count = 0;
	double current_tick = 0.0;
	size_t event_cursor = 0;
	uint32_t current_tempo_us = 500000;
	uint64_t voice_age_counter = 0;
	double silent_tail_sec = 0.0;

	ChannelState channels[CHANNEL_COUNT];
	std::vector<Voice> voices;
	std::mutex state_mutex;

	void _reset_playback_state(bool p_keep_loop_count);
	void _seek_unlocked(double p_position);
	void _seek_to_tick(double p_target_tick, bool p_apply_events);
	void _handle_midi_event(const MidiSequenceData::Event &p_evt, bool p_trigger_notes);
	void _note_on(uint8_t p_ch, uint8_t p_note, uint8_t p_vel);
	void _note_off(uint8_t p_ch, uint8_t p_note);
	void _release_sustained_voices(uint8_t p_ch);
	void _all_notes_off(uint8_t p_ch, bool p_immediate);
	void _update_voice_env(Voice &v, double dt);
	double _ticks_per_sample(double p_mix_rate) const;

protected:
	static void _bind_methods();

public:
	AudioStreamPlaybackMidi();
	~AudioStreamPlaybackMidi() override = default;

	void setup(
			const std::shared_ptr<SoundFontBank> &p_bank,
			const std::shared_ptr<MidiSequenceData> &p_seq,
			bool p_loop_enabled,
			double p_speed_scale,
			int32_t p_transpose_semitones,
			double p_master_gain = 1.0);

	void set_runtime_params(double p_speed_scale, int32_t p_transpose_semitones, double p_master_gain);

	void _start(double p_from_pos) override;
	void _stop() override;
	bool _is_playing() const override;
	int32_t _get_loop_count() const override;
	double _get_playback_position() const override;
	void _seek(double p_position) override;
	int32_t _mix(godot::AudioFrame *p_buffer, float p_rate_scale, int32_t p_frames) override;
};

// .mid + .sf2 再生用 AudioStream 実装（GDScript から直接生成・AudioStreamPlayer へ設定可能）。
class AudioStreamMidi : public godot::AudioStream {
	GDCLASS(AudioStreamMidi, godot::AudioStream)

private:
	godot::String midi_path;
	godot::String soundfont_path = "res://resources/soundfont/public_domain_benten.sf2";
	bool loop_enabled = true;
	double speed_scale = 1.0;
	int32_t transpose_semitones = 0;

	std::shared_ptr<SoundFontBank> sf_bank;
	std::shared_ptr<MidiSequenceData> sequence;
	double cached_length_sec = 0.0;

	void _compute_cached_length();

protected:
	static void _bind_methods();

public:
	AudioStreamMidi() = default;
	~AudioStreamMidi() override = default;

	bool load_midi_and_soundfont(const godot::String &p_midi_path, const godot::String &p_sf2_path);
	bool load_midi_from_bytes(const godot::PackedByteArray &p_midi_bytes, const godot::String &p_sf2_path);

	void set_loop_enabled(bool p_loop);
	bool is_loop_enabled() const;

	void set_speed_scale(double p_scale);
	double get_speed_scale() const;

	void set_transpose_semitones(int32_t p_semitones);
	int32_t get_transpose_semitones() const;

	bool has_cc111_loop() const;
	int64_t get_loop_start_tick() const;
	int64_t get_total_ticks() const;
	bool is_valid_midi() const;

	godot::Ref<godot::AudioStreamPlayback> _instantiate_playback() const override;
	godot::String _get_stream_name() const override;
	double _get_length() const override;
	bool _is_monophonic() const override;
	bool _has_loop() const override;
};

} // namespace hrpg

#endif // HRPG_MIDI_SOUNDFONT_STREAM_H
