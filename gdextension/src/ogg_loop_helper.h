#ifndef HRPG_OGG_LOOP_HELPER_H
#define HRPG_OGG_LOOP_HELPER_H

#include <cstdint>

#include <godot_cpp/classes/audio_frame.hpp>
#include <godot_cpp/classes/audio_stream.hpp>
#include <godot_cpp/classes/audio_stream_ogg_vorbis.hpp>
#include <godot_cpp/classes/audio_stream_playback.hpp>
#include <godot_cpp/classes/ref.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/string.hpp>

namespace hrpg {

class AudioStreamOggLoopWrapper;

// LOOPSTART / LOOPLENGTH 指定位置で 1 サンプル精度シーク折り返しを行う再生オブジェクト。
class AudioStreamPlaybackOggLoopWrapper : public godot::AudioStreamPlayback {
	GDCLASS(AudioStreamPlaybackOggLoopWrapper, godot::AudioStreamPlayback)

private:
	godot::Ref<godot::AudioStreamOggVorbis> inner_stream;
	godot::Ref<godot::AudioStreamPlayback> inner_playback;
	int64_t loop_start_sample = 0;
	int64_t loop_end_sample = 0;
	int32_t stream_sample_rate = 44100;
	double current_stream_sample = 0.0;
	int32_t loop_count = 0;
	bool playing = false;

protected:
	static void _bind_methods();

public:
	AudioStreamPlaybackOggLoopWrapper() = default;
	~AudioStreamPlaybackOggLoopWrapper() override = default;

	void setup(
			const godot::Ref<godot::AudioStreamOggVorbis> &p_inner,
			int64_t p_loop_start_sample,
			int64_t p_loop_end_sample,
			int32_t p_sample_rate);

	void _start(double p_from_pos) override;
	void _stop() override;
	bool _is_playing() const override;
	int32_t _get_loop_count() const override;
	double _get_playback_position() const override;
	void _seek(double p_position) override;
	int32_t _mix(godot::AudioFrame *p_buffer, float p_rate_scale, int32_t p_frames) override;
};

// LOOPSTART + LOOPLENGTH に基づく範囲ループ対応 Ogg Vorbis ラッパーストリーム。
class AudioStreamOggLoopWrapper : public godot::AudioStream {
	GDCLASS(AudioStreamOggLoopWrapper, godot::AudioStream)

private:
	godot::Ref<godot::AudioStreamOggVorbis> inner_stream;
	int64_t loop_start_sample = 0;
	int64_t loop_end_sample = 0;
	int32_t stream_sample_rate = 44100;

protected:
	static void _bind_methods();

public:
	AudioStreamOggLoopWrapper() = default;
	~AudioStreamOggLoopWrapper() override = default;

	void configure(
			const godot::Ref<godot::AudioStreamOggVorbis> &p_inner,
			int64_t p_loop_start_sample,
			int64_t p_loop_end_sample,
			int32_t p_sample_rate);

	godot::Ref<godot::AudioStreamPlayback> _instantiate_playback() const override;
	godot::String _get_stream_name() const override;
	double _get_length() const override;
	bool _is_monophonic() const override;
	bool _has_loop() const override;
};

// Ogg Vorbis バイナリから LOOPSTART / LOOPLENGTH タグ・サンプルレートを解析し、
// ループ設定済み AudioStream を生成するヘルパークラス。
class OggLoopHelper : public godot::RefCounted {
	GDCLASS(OggLoopHelper, godot::RefCounted)

protected:
	static void _bind_methods();

public:
	OggLoopHelper() = default;
	~OggLoopHelper() override = default;

	// Ogg バイト列から LOOPSTART / LOOPLENGTH / sample_rate / total_samples を解析して返す。
	static godot::Dictionary parse_vorbis_loop_tags(const godot::PackedByteArray &p_bytes);

	// ファイルパスから Ogg を読み込み、loop_enabled とタグに応じた AudioStream を生成する。
	static godot::Ref<godot::AudioStream> load_ogg_stream(const godot::String &p_path, bool p_loop_enabled);

	// バイト列から Ogg を読み込み、loop_enabled とタグに応じた AudioStream を生成する。
	static godot::Ref<godot::AudioStream> load_ogg_stream_from_bytes(
			const godot::PackedByteArray &p_bytes,
			bool p_loop_enabled,
			const godot::String &p_debug_name = "");
};

} // namespace hrpg

#endif // HRPG_OGG_LOOP_HELPER_H
