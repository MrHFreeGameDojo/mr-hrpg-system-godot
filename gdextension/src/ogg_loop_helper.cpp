#include "ogg_loop_helper.h"

#include <algorithm>
#include <cmath>
#include <cstring>
#include <vector>

#include <godot_cpp/classes/audio_server.hpp>
#include <godot_cpp/classes/file_access.hpp>
#include <godot_cpp/classes/ogg_packet_sequence.hpp>
#include <godot_cpp/variant/packed_vector2_array.hpp>
#include <godot_cpp/variant/vector2.hpp>

namespace hrpg {

namespace {

inline uint32_t read_u32_le(const uint8_t *p) {
	return uint32_t(p[0]) | (uint32_t(p[1]) << 8) | (uint32_t(p[2]) << 16) | (uint32_t(p[3]) << 24);
}

inline int64_t read_i64_le(const uint8_t *p) {
	uint64_t v = 0;
	for (int i = 0; i < 8; ++i) {
		v |= uint64_t(p[i]) << (i * 8);
	}
	return static_cast<int64_t>(v);
}

bool parse_int64_ascii(const char *str, size_t len, int64_t &out_val) {
	if (str == nullptr || len == 0) {
		return false;
	}
	size_t idx = 0;
	while (idx < len && (str[idx] == ' ' || str[idx] == '\t' || str[idx] == '\r' || str[idx] == '\n')) {
		++idx;
	}
	if (idx >= len) {
		return false;
	}
	bool neg = false;
	if (str[idx] == '-') {
		neg = true;
		++idx;
	} else if (str[idx] == '+') {
		++idx;
	}
	if (idx >= len || str[idx] < '0' || str[idx] > '9') {
		return false;
	}
	int64_t acc = 0;
	while (idx < len && str[idx] >= '0' && str[idx] <= '9') {
		acc = acc * 10 + (str[idx] - '0');
		++idx;
	}
	out_val = neg ? -acc : acc;
	return true;
}

bool iequals_ascii(const char *a, size_t a_len, const char *b) {
	size_t b_len = std::strlen(b);
	if (a_len != b_len) {
		return false;
	}
	for (size_t i = 0; i < a_len; ++i) {
		char ca = a[i];
		char cb = b[i];
		if (ca >= 'a' && ca <= 'z') {
			ca = char(ca - 'a' + 'A');
		}
		if (cb >= 'a' && cb <= 'z') {
			cb = char(cb - 'a' + 'A');
		}
		if (ca != cb) {
			return false;
		}
	}
	return true;
}

} // namespace

// ============================================================================
// AudioStreamPlaybackOggLoopWrapper
// ============================================================================

void AudioStreamPlaybackOggLoopWrapper::_bind_methods() {
}

void AudioStreamPlaybackOggLoopWrapper::setup(
		const godot::Ref<godot::AudioStreamOggVorbis> &p_inner,
		int64_t p_loop_start_sample,
		int64_t p_loop_end_sample,
		int32_t p_sample_rate) {
	inner_stream = p_inner;
	loop_start_sample = std::max<int64_t>(0, p_loop_start_sample);
	loop_end_sample = std::max<int64_t>(loop_start_sample + 1, p_loop_end_sample);
	stream_sample_rate = std::max<int32_t>(1, p_sample_rate);
	if (inner_stream.is_valid()) {
		inner_playback = inner_stream->instantiate_playback();
	}
}

void AudioStreamPlaybackOggLoopWrapper::_start(double p_from_pos) {
	if (inner_playback.is_null() && inner_stream.is_valid()) {
		inner_playback = inner_stream->instantiate_playback();
	}
	if (inner_playback.is_null()) {
		playing = false;
		return;
	}
	double start_pos = std::max(0.0, p_from_pos);
	double target_sample = start_pos * double(stream_sample_rate);
	const double loop_len = double(loop_end_sample - loop_start_sample);
	if (target_sample >= double(loop_end_sample) && loop_len > 0.0) {
		double excess = std::fmod(target_sample - double(loop_start_sample), loop_len);
		target_sample = double(loop_start_sample) + excess;
		start_pos = target_sample / double(stream_sample_rate);
	}
	inner_playback->start(start_pos);
	current_stream_sample = target_sample;
	loop_count = 0;
	playing = true;
}

void AudioStreamPlaybackOggLoopWrapper::_stop() {
	playing = false;
	if (inner_playback.is_valid()) {
		inner_playback->stop();
	}
}

bool AudioStreamPlaybackOggLoopWrapper::_is_playing() const {
	return playing && inner_playback.is_valid() && inner_playback->is_playing();
}

int32_t AudioStreamPlaybackOggLoopWrapper::_get_loop_count() const {
	return loop_count;
}

double AudioStreamPlaybackOggLoopWrapper::_get_playback_position() const {
	return current_stream_sample / double(stream_sample_rate);
}

void AudioStreamPlaybackOggLoopWrapper::_seek(double p_position) {
	if (inner_playback.is_null()) {
		return;
	}
	double pos = std::max(0.0, p_position);
	double target_sample = pos * double(stream_sample_rate);
	const double loop_len = double(loop_end_sample - loop_start_sample);
	if (target_sample >= double(loop_end_sample) && loop_len > 0.0) {
		double excess = std::fmod(target_sample - double(loop_start_sample), loop_len);
		target_sample = double(loop_start_sample) + excess;
		pos = target_sample / double(stream_sample_rate);
	}
	inner_playback->seek(pos);
	current_stream_sample = target_sample;
}

int32_t AudioStreamPlaybackOggLoopWrapper::_mix(godot::AudioFrame *p_buffer, float p_rate_scale, int32_t p_frames) {
	if (p_frames <= 0 || p_buffer == nullptr) {
		return 0;
	}
	if (!playing || inner_playback.is_null()) {
		std::memset(p_buffer, 0, sizeof(godot::AudioFrame) * size_t(p_frames));
		return p_frames;
	}

	double mix_rate = 48000.0;
	if (godot::AudioServer::get_singleton() != nullptr) {
		mix_rate = std::max(1.0, double(godot::AudioServer::get_singleton()->get_mix_rate()));
	}
	const double rate_scale = std::max(0.01, double(p_rate_scale));
	const double samples_per_out_frame = (double(stream_sample_rate) / mix_rate) * rate_scale;
	const double loop_start_sec = double(loop_start_sample) / double(stream_sample_rate);

	int32_t frames_done = 0;
	int32_t safety_iters = 0;

	while (frames_done < p_frames && safety_iters < 16) {
		++safety_iters;
		if (!inner_playback->is_playing()) {
			inner_playback->start(loop_start_sec);
			current_stream_sample = double(loop_start_sample);
			++loop_count;
		}

		const int32_t remaining = p_frames - frames_done;
		double samples_until_loop = double(loop_end_sample) - current_stream_sample;
		if (samples_until_loop <= 0.5) {
			inner_playback->seek(loop_start_sec);
			current_stream_sample = double(loop_start_sample);
			++loop_count;
			samples_until_loop = double(loop_end_sample - loop_start_sample);
		}

		int32_t max_frames_before_loop = remaining;
		if (samples_per_out_frame > 0.0) {
			double exact_frames = samples_until_loop / samples_per_out_frame;
			if (exact_frames < double(remaining)) {
				max_frames_before_loop = std::max<int32_t>(1, int32_t(std::floor(exact_frames)));
				if (max_frames_before_loop > remaining) {
					max_frames_before_loop = remaining;
				}
			}
		}

		godot::PackedVector2Array chunk = inner_playback->mix_audio(p_rate_scale, max_frames_before_loop);
		const int32_t got = std::min<int32_t>(int32_t(chunk.size()), max_frames_before_loop);
		const godot::Vector2 *src = chunk.ptr();
		for (int32_t i = 0; i < got; ++i) {
			p_buffer[frames_done + i].left = src[i].x;
			p_buffer[frames_done + i].right = src[i].y;
		}
		frames_done += got;
		current_stream_sample += double(got) * samples_per_out_frame;

		if (got < max_frames_before_loop || current_stream_sample >= double(loop_end_sample) - 0.5) {
			inner_playback->seek(loop_start_sec);
			current_stream_sample = double(loop_start_sample);
			++loop_count;
		}
	}

	if (frames_done < p_frames) {
		std::memset(p_buffer + frames_done, 0, sizeof(godot::AudioFrame) * size_t(p_frames - frames_done));
	}
	return p_frames;
}

// ============================================================================
// AudioStreamOggLoopWrapper
// ============================================================================

void AudioStreamOggLoopWrapper::_bind_methods() {
}

void AudioStreamOggLoopWrapper::configure(
		const godot::Ref<godot::AudioStreamOggVorbis> &p_inner,
		int64_t p_loop_start_sample,
		int64_t p_loop_end_sample,
		int32_t p_sample_rate) {
	inner_stream = p_inner;
	loop_start_sample = p_loop_start_sample;
	loop_end_sample = p_loop_end_sample;
	stream_sample_rate = std::max<int32_t>(1, p_sample_rate);
}

godot::Ref<godot::AudioStreamPlayback> AudioStreamOggLoopWrapper::_instantiate_playback() const {
	godot::Ref<AudioStreamPlaybackOggLoopWrapper> pb;
	pb.instantiate();
	pb->setup(inner_stream, loop_start_sample, loop_end_sample, stream_sample_rate);
	return pb;
}

godot::String AudioStreamOggLoopWrapper::_get_stream_name() const {
	if (inner_stream.is_valid()) {
		return inner_stream->get_name();
	}
	return "OggLoopWrapper";
}

double AudioStreamOggLoopWrapper::_get_length() const {
	if (inner_stream.is_valid()) {
		return inner_stream->get_length();
	}
	return 0.0;
}

bool AudioStreamOggLoopWrapper::_is_monophonic() const {
	return false;
}

bool AudioStreamOggLoopWrapper::_has_loop() const {
	return true;
}

// ============================================================================
// OggLoopHelper
// ============================================================================

void OggLoopHelper::_bind_methods() {
	using namespace godot;
	ClassDB::bind_static_method(
			"OggLoopHelper",
			D_METHOD("parse_vorbis_loop_tags", "bytes"),
			&OggLoopHelper::parse_vorbis_loop_tags);
	ClassDB::bind_static_method(
			"OggLoopHelper",
			D_METHOD("load_ogg_stream", "path", "loop_enabled"),
			&OggLoopHelper::load_ogg_stream);
	ClassDB::bind_static_method(
			"OggLoopHelper",
			D_METHOD("load_ogg_stream_from_bytes", "bytes", "loop_enabled", "debug_name"),
			&OggLoopHelper::load_ogg_stream_from_bytes,
			DEFVAL(godot::String("")));
}

godot::Dictionary OggLoopHelper::parse_vorbis_loop_tags(const godot::PackedByteArray &p_bytes) {
	godot::Dictionary out;
	out["has_loop_start"] = false;
	out["has_loop_length"] = false;
	out["loop_start"] = int64_t(0);
	out["loop_length"] = int64_t(0);
	out["sample_rate"] = int32_t(44100);
	out["total_samples"] = int64_t(0);

	const int64_t len = p_bytes.size();
	if (len < 27) {
		return out;
	}
	const uint8_t *data = p_bytes.ptr();

	int32_t sample_rate = 44100;
	bool found_id_header = false;
	bool found_comment_header = false;
	int64_t loop_start = 0;
	int64_t loop_length = 0;
	bool has_loop_start = false;
	bool has_loop_length = false;
	int64_t max_granule = 0;

	std::vector<uint8_t> current_packet;
	int64_t pos = 0;
	int32_t pages_parsed = 0;

	while (pos + 27 <= len) {
		if (data[pos] != 'O' || data[pos + 1] != 'g' || data[pos + 2] != 'g' || data[pos + 3] != 'S') {
			break;
		}
		const int64_t granule = read_i64_le(data + pos + 6);
		if (granule > max_granule) {
			max_granule = granule;
		}
		const uint8_t num_segments = data[pos + 26];
		if (pos + 27 + num_segments > len) {
			break;
		}
		const uint8_t *seg_table = data + pos + 27;
		int64_t payload_offset = pos + 27 + num_segments;
		int64_t total_payload = 0;
		for (int i = 0; i < num_segments; ++i) {
			total_payload += seg_table[i];
		}
		if (payload_offset + total_payload > len) {
			break;
		}

		// ヘッダ解析が完了している場合は最終ページの granule のみ参照するためジャンプ解析してもよいが、
		// コメントパケット取得まではセグメント単位で組み立てる。
		if (!found_comment_header && pages_parsed < 64) {
			int64_t seg_pos = payload_offset;
			for (int i = 0; i < num_segments; ++i) {
				const uint8_t seg_len = seg_table[i];
				if (seg_len > 0) {
					current_packet.insert(current_packet.end(), data + seg_pos, data + seg_pos + seg_len);
					seg_pos += seg_len;
				}
				if (seg_len < 255) {
					// パケット完了
					if (current_packet.size() >= 7 && std::memcmp(current_packet.data() + 1, "vorbis", 6) == 0) {
						const uint8_t pkt_type = current_packet[0];
						if (pkt_type == 0x01 && current_packet.size() >= 16) {
							const uint32_t sr = read_u32_le(current_packet.data() + 12);
							if (sr >= 1000 && sr <= 384000) {
								sample_rate = int32_t(sr);
							}
							found_id_header = true;
						} else if (pkt_type == 0x03 && current_packet.size() >= 15) {
							size_t cpos = 7;
							if (cpos + 4 <= current_packet.size()) {
								const uint32_t vendor_len = read_u32_le(current_packet.data() + cpos);
								cpos += 4;
								if (cpos + vendor_len + 4 <= current_packet.size()) {
									cpos += vendor_len;
									const uint32_t user_cnt = read_u32_le(current_packet.data() + cpos);
									cpos += 4;
									for (uint32_t ci = 0; ci < user_cnt && cpos + 4 <= current_packet.size(); ++ci) {
										const uint32_t item_len = read_u32_le(current_packet.data() + cpos);
										cpos += 4;
										if (cpos + item_len > current_packet.size()) {
											break;
										}
										const char *item = reinterpret_cast<const char *>(current_packet.data() + cpos);
										const char *eq = static_cast<const char *>(std::memchr(item, '=', item_len));
										if (eq != nullptr) {
											const size_t klen = size_t(eq - item);
											const char *val = eq + 1;
											const size_t vlen = item_len - klen - 1;
											int64_t parsed_num = 0;
											if (iequals_ascii(item, klen, "LOOPSTART") && parse_int64_ascii(val, vlen, parsed_num)) {
												loop_start = std::max<int64_t>(0, parsed_num);
												has_loop_start = true;
											} else if (iequals_ascii(item, klen, "LOOPLENGTH") && parse_int64_ascii(val, vlen, parsed_num)) {
												loop_length = std::max<int64_t>(0, parsed_num);
												has_loop_length = true;
											}
										}
										cpos += item_len;
									}
								}
							}
							found_comment_header = true;
						}
					}
					current_packet.clear();
				}
			}
		}

		pos = payload_offset + total_payload;
		++pages_parsed;
	}

	if (found_id_header) {
		out["sample_rate"] = sample_rate;
	}
	out["has_loop_start"] = has_loop_start;
	out["has_loop_length"] = has_loop_length;
	out["loop_start"] = loop_start;
	out["loop_length"] = loop_length;
	out["total_samples"] = max_granule;
	return out;
}

godot::Ref<godot::AudioStream> OggLoopHelper::load_ogg_stream(const godot::String &p_path, bool p_loop_enabled) {
	if (p_path.is_empty() || !godot::FileAccess::file_exists(p_path)) {
		return godot::Ref<godot::AudioStream>();
	}
	const godot::PackedByteArray bytes = godot::FileAccess::get_file_as_bytes(p_path);
	if (bytes.is_empty()) {
		return godot::Ref<godot::AudioStream>();
	}
	return load_ogg_stream_from_bytes(bytes, p_loop_enabled, p_path);
}

godot::Ref<godot::AudioStream> OggLoopHelper::load_ogg_stream_from_bytes(
		const godot::PackedByteArray &p_bytes,
		bool p_loop_enabled,
		const godot::String &p_debug_name) {
	if (p_bytes.is_empty()) {
		return godot::Ref<godot::AudioStream>();
	}
	godot::Ref<godot::AudioStreamOggVorbis> ogg = godot::AudioStreamOggVorbis::load_from_buffer(p_bytes);
	if (ogg.is_null()) {
		return godot::Ref<godot::AudioStream>();
	}
	if (!p_debug_name.is_empty()) {
		ogg->set_name(p_debug_name.get_file());
	}

	if (!p_loop_enabled) {
		ogg->set_loop(false);
		return ogg;
	}

	const godot::Dictionary info = parse_vorbis_loop_tags(p_bytes);
	const bool has_start = bool(info.get("has_loop_start", false));
	const bool has_len = bool(info.get("has_loop_length", false));
	const int64_t loop_start = int64_t(info.get("loop_start", 0));
	const int64_t loop_length = int64_t(info.get("loop_length", 0));
	const int32_t sample_rate = std::max<int32_t>(1, int32_t(info.get("sample_rate", 44100)));
	const int64_t total_samples = int64_t(info.get("total_samples", 0));

	if (!has_start && !has_len) {
		// タグがない場合は曲全体でループ
		ogg->set_loop(true);
		ogg->set_loop_offset(0.0);
		return ogg;
	}

	const int64_t effective_start = has_start ? std::max<int64_t>(0, loop_start) : 0;
	const double start_sec = double(effective_start) / double(sample_rate);
	ogg->set_loop(true);
	ogg->set_loop_offset(start_sec);

	if (has_len && loop_length > 0) {
		int64_t effective_end = effective_start + loop_length;
		if (total_samples > 0 && effective_end > total_samples) {
			effective_end = total_samples;
		}
		// 終端が曲の末尾より手前にある場合はラッパーで正確なループ終端折り返しを行う
		if (total_samples <= 0 || effective_end < total_samples - 64) {
			godot::Ref<AudioStreamOggLoopWrapper> wrapper;
			wrapper.instantiate();
			wrapper->configure(ogg, effective_start, effective_end, sample_rate);
			return wrapper;
		}
	}

	return ogg;
}

} // namespace hrpg
