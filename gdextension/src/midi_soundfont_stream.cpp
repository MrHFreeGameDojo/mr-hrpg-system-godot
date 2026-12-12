#include "midi_soundfont_stream.h"

#include <algorithm>
#include <cmath>
#include <cstring>
#include <unordered_map>

#include <godot_cpp/classes/audio_server.hpp>
#include <godot_cpp/classes/file_access.hpp>

namespace hrpg {

namespace {

inline uint16_t read_u16_le(const uint8_t *p) {
	return uint16_t(p[0]) | (uint16_t(p[1]) << 8);
}

inline int16_t read_i16_le(const uint8_t *p) {
	return static_cast<int16_t>(read_u16_le(p));
}

inline uint32_t read_u32_le(const uint8_t *p) {
	return uint32_t(p[0]) | (uint32_t(p[1]) << 8) | (uint32_t(p[2]) << 16) | (uint32_t(p[3]) << 24);
}

inline uint16_t read_u16_be(const uint8_t *p) {
	return (uint16_t(p[0]) << 8) | uint16_t(p[1]);
}

inline uint32_t read_u32_be(const uint8_t *p) {
	return (uint32_t(p[0]) << 24) | (uint32_t(p[1]) << 16) | (uint32_t(p[2]) << 8) | uint32_t(p[3]);
}

inline double timecents_to_sec(int32_t tc) {
	if (tc <= -32768) {
		return 0.0;
	}
	return std::pow(2.0, double(tc) / 1200.0);
}

void apply_generator(SoundFontBank::ZoneParams &zone, uint16_t oper, int16_t amount, bool additive) {
	const uint8_t lo = uint8_t(uint16_t(amount) & 0xFF);
	const uint8_t hi = uint8_t((uint16_t(amount) >> 8) & 0xFF);

	switch (oper) {
		case 0: // startAddrsOffset
			zone.start_addr_offset = additive ? (zone.start_addr_offset + amount) : amount;
			break;
		case 1: // endAddrsOffset
			zone.end_addr_offset = additive ? (zone.end_addr_offset + amount) : amount;
			break;
		case 2: // startloopAddrsOffset
			zone.start_loop_offset = additive ? (zone.start_loop_offset + amount) : amount;
			break;
		case 3: // endloopAddrsOffset
			zone.end_loop_offset = additive ? (zone.end_loop_offset + amount) : amount;
			break;
		case 4: // startAddrsCoarseOffset
			zone.start_addr_offset += int32_t(amount) * 32768;
			break;
		case 12: // endAddrsCoarseOffset
			zone.end_addr_offset += int32_t(amount) * 32768;
			break;
		case 17: // pan
			zone.pan = additive ? (zone.pan + amount) : amount;
			break;
		case 34: // attackVolEnv
			zone.attack_tc = additive ? (zone.attack_tc + amount) : amount;
			break;
		case 35: // holdVolEnv
			zone.hold_tc = additive ? (zone.hold_tc + amount) : amount;
			break;
		case 36: // decayVolEnv
			zone.decay_tc = additive ? (zone.decay_tc + amount) : amount;
			break;
		case 37: // sustainVolEnv
			zone.sustain_cb = additive ? (zone.sustain_cb + amount) : amount;
			break;
		case 38: // releaseVolEnv
			zone.release_tc = additive ? (zone.release_tc + amount) : amount;
			break;
		case 41: // instrument
			zone.target_id = int32_t(uint16_t(amount));
			zone.has_target = true;
			break;
		case 43: // keyRange
			if (additive) {
				zone.key_lo = std::max(zone.key_lo, lo);
				zone.key_hi = std::min(zone.key_hi, hi);
			} else {
				zone.key_lo = lo;
				zone.key_hi = hi;
			}
			break;
		case 44: // velRange
			if (additive) {
				zone.vel_lo = std::max(zone.vel_lo, lo);
				zone.vel_hi = std::min(zone.vel_hi, hi);
			} else {
				zone.vel_lo = lo;
				zone.vel_hi = hi;
			}
			break;
		case 45: // startloopAddrsCoarseOffset
			zone.start_loop_offset += int32_t(amount) * 32768;
			break;
		case 48: // initialAttenuation
			zone.initial_attenuation = additive ? (zone.initial_attenuation + amount) : amount;
			break;
		case 50: // endloopAddrsCoarseOffset
			zone.end_loop_offset += int32_t(amount) * 32768;
			break;
		case 51: // coarseTune
			zone.coarse_tune = additive ? (zone.coarse_tune + amount) : amount;
			break;
		case 52: // fineTune
			zone.fine_tune = additive ? (zone.fine_tune + amount) : amount;
			break;
		case 53: // sampleID
			zone.target_id = int32_t(uint16_t(amount));
			zone.has_target = true;
			break;
		case 54: // sampleModes
			zone.sample_modes = int32_t(uint16_t(amount)) & 0x03;
			break;
		case 56: // scaleTuning
			zone.scale_tuning = additive ? (zone.scale_tuning + amount) : amount;
			break;
		case 57: // exclusiveClass
			zone.exclusive_class = int32_t(uint16_t(amount));
			break;
		case 58: // overridingRootKey
			zone.overriding_root_key = amount;
			break;
		default:
			break;
	}
}

SoundFontBank::ZoneParams merge_preset_and_inst_zone(
		const SoundFontBank::ZoneParams &pzone,
		const SoundFontBank::ZoneParams &izone) {
	SoundFontBank::ZoneParams out = izone;
	out.key_lo = std::max(pzone.key_lo, izone.key_lo);
	out.key_hi = std::min(pzone.key_hi, izone.key_hi);
	out.vel_lo = std::max(pzone.vel_lo, izone.vel_lo);
	out.vel_hi = std::min(pzone.vel_hi, izone.vel_hi);
	out.pan = std::clamp(izone.pan + pzone.pan, -500, 500);
	out.initial_attenuation = std::clamp(izone.initial_attenuation + pzone.initial_attenuation, 0, 1440);
	out.coarse_tune += pzone.coarse_tune;
	out.fine_tune += pzone.fine_tune;
	out.scale_tuning = std::clamp(izone.scale_tuning + pzone.scale_tuning, 0, 1200);
	out.attack_tc += pzone.attack_tc;
	out.hold_tc += pzone.hold_tc;
	out.decay_tc += pzone.decay_tc;
	out.sustain_cb = std::clamp(izone.sustain_cb + pzone.sustain_cb, 0, 1440);
	out.release_tc += pzone.release_tc;
	return out;
}

struct ChunkSlice {
	const uint8_t *ptr = nullptr;
	uint32_t size = 0;
};

struct RawPhdr {
	uint16_t preset = 0;
	uint16_t bank = 0;
	uint16_t bag_ndx = 0;
};

struct RawBag {
	uint16_t gen_ndx = 0;
	uint16_t mod_ndx = 0;
};

struct RawGen {
	uint16_t oper = 0;
	int16_t amount = 0;
};

struct RawInst {
	uint16_t bag_ndx = 0;
};

uint32_t read_vlq(const uint8_t *p_data, size_t p_end, size_t &io_pos) {
	uint32_t val = 0;
	for (int i = 0; i < 4 && io_pos < p_end; ++i) {
		const uint8_t b = p_data[io_pos++];
		val = (val << 7) | uint32_t(b & 0x7F);
		if ((b & 0x80) == 0) {
			break;
		}
	}
	return val;
}

std::mutex g_sf_cache_mutex;
std::unordered_map<std::string, std::shared_ptr<SoundFontBank>> g_sf_cache;

} // namespace

// ============================================================================
// SoundFontBank
// ============================================================================

bool SoundFontBank::load_from_bytes(const uint8_t *p_data, size_t p_size) {
	valid = false;
	samples.clear();
	sample_headers.clear();
	instruments.clear();
	presets.clear();

	if (p_data == nullptr || p_size < 12) {
		return false;
	}
	if (std::memcmp(p_data, "RIFF", 4) != 0 || std::memcmp(p_data + 8, "sfbk", 4) != 0) {
		return false;
	}

	ChunkSlice smpl_chunk;
	ChunkSlice phdr_chunk;
	ChunkSlice pbag_chunk;
	ChunkSlice pgen_chunk;
	ChunkSlice inst_chunk;
	ChunkSlice ibag_chunk;
	ChunkSlice igen_chunk;
	ChunkSlice shdr_chunk;

	size_t pos = 12;
	while (pos + 8 <= p_size) {
		const uint8_t *id = p_data + pos;
		const uint32_t csize = read_u32_le(p_data + pos + 4);
		pos += 8;
		if (pos + csize > p_size) {
			break;
		}
		if (std::memcmp(id, "LIST", 4) == 0 && csize >= 4) {
			const uint8_t *list_type = p_data + pos;
			size_t sub_pos = pos + 4;
			const size_t list_end = pos + csize;
			while (sub_pos + 8 <= list_end) {
				const uint8_t *sub_id = p_data + sub_pos;
				const uint32_t sub_size = read_u32_le(p_data + sub_pos + 4);
				sub_pos += 8;
				if (sub_pos + sub_size > list_end) {
					break;
				}
				if (std::memcmp(list_type, "sdta", 4) == 0 && std::memcmp(sub_id, "smpl", 4) == 0) {
					smpl_chunk = { p_data + sub_pos, sub_size };
				} else if (std::memcmp(list_type, "pdta", 4) == 0) {
					if (std::memcmp(sub_id, "phdr", 4) == 0) {
						phdr_chunk = { p_data + sub_pos, sub_size };
					} else if (std::memcmp(sub_id, "pbag", 4) == 0) {
						pbag_chunk = { p_data + sub_pos, sub_size };
					} else if (std::memcmp(sub_id, "pgen", 4) == 0) {
						pgen_chunk = { p_data + sub_pos, sub_size };
					} else if (std::memcmp(sub_id, "inst", 4) == 0) {
						inst_chunk = { p_data + sub_pos, sub_size };
					} else if (std::memcmp(sub_id, "ibag", 4) == 0) {
						ibag_chunk = { p_data + sub_pos, sub_size };
					} else if (std::memcmp(sub_id, "igen", 4) == 0) {
						igen_chunk = { p_data + sub_pos, sub_size };
					} else if (std::memcmp(sub_id, "shdr", 4) == 0) {
						shdr_chunk = { p_data + sub_pos, sub_size };
					}
				}
				sub_pos += sub_size + (sub_size & 1u);
			}
		}
		pos += csize + (csize & 1u);
	}

	if (smpl_chunk.ptr == nullptr || smpl_chunk.size < 2 ||
			phdr_chunk.ptr == nullptr || pbag_chunk.ptr == nullptr || pgen_chunk.ptr == nullptr ||
			inst_chunk.ptr == nullptr || ibag_chunk.ptr == nullptr || igen_chunk.ptr == nullptr ||
			shdr_chunk.ptr == nullptr) {
		return false;
	}

	// PCM16 サンプル列
	const size_t num_samples = smpl_chunk.size / 2;
	samples.resize(num_samples);
	for (size_t i = 0; i < num_samples; ++i) {
		samples[i] = read_i16_le(smpl_chunk.ptr + i * 2);
	}

	// shdr (46 bytes/record)
	const size_t shdr_count = shdr_chunk.size / 46;
	if (shdr_count < 2) {
		return false;
	}
	sample_headers.resize(shdr_count - 1);
	for (size_t i = 0; i < shdr_count - 1; ++i) {
		const uint8_t *r = shdr_chunk.ptr + i * 46;
		SampleHeader sh;
		sh.start = read_u32_le(r + 20);
		sh.end = read_u32_le(r + 24);
		sh.start_loop = read_u32_le(r + 28);
		sh.end_loop = read_u32_le(r + 32);
		sh.sample_rate = std::max<uint32_t>(1000, read_u32_le(r + 36));
		sh.original_pitch = r[40];
		sh.pitch_correction = static_cast<int8_t>(r[41]);
		sh.sample_link = read_u16_le(r + 42);
		sh.sample_type = read_u16_le(r + 44);
		sample_headers[i] = sh;
	}

	auto parse_bags = [](const ChunkSlice &slice, std::vector<RawBag> &out_bags) {
		const size_t cnt = slice.size / 4;
		out_bags.resize(cnt);
		for (size_t i = 0; i < cnt; ++i) {
			out_bags[i].gen_ndx = read_u16_le(slice.ptr + i * 4);
			out_bags[i].mod_ndx = read_u16_le(slice.ptr + i * 4 + 2);
		}
	};
	auto parse_gens = [](const ChunkSlice &slice, std::vector<RawGen> &out_gens) {
		const size_t cnt = slice.size / 4;
		out_gens.resize(cnt);
		for (size_t i = 0; i < cnt; ++i) {
			out_gens[i].oper = read_u16_le(slice.ptr + i * 4);
			out_gens[i].amount = read_i16_le(slice.ptr + i * 4 + 2);
		}
	};

	std::vector<RawBag> pbags, ibags;
	std::vector<RawGen> pgens, igens;
	parse_bags(pbag_chunk, pbags);
	parse_bags(ibag_chunk, ibags);
	parse_gens(pgen_chunk, pgens);
	parse_gens(igen_chunk, igens);

	// inst (22 bytes/record)
	const size_t inst_count = inst_chunk.size / 22;
	if (inst_count < 2) {
		return false;
	}
	std::vector<RawInst> raw_insts(inst_count);
	for (size_t i = 0; i < inst_count; ++i) {
		raw_insts[i].bag_ndx = read_u16_le(inst_chunk.ptr + i * 22 + 20);
	}
	instruments.resize(inst_count - 1);
	for (size_t i = 0; i < inst_count - 1; ++i) {
		const uint16_t bag_start = raw_insts[i].bag_ndx;
		const uint16_t bag_end = std::min<uint16_t>(raw_insts[i + 1].bag_ndx, uint16_t(ibags.size() > 0 ? ibags.size() - 1 : 0));
		Instrument &inst = instruments[i];
		bool has_global = false;
		for (uint16_t bi = bag_start; bi < bag_end; ++bi) {
			const uint16_t g_start = ibags[bi].gen_ndx;
			const uint16_t g_end = std::min<uint16_t>(ibags[bi + 1].gen_ndx, uint16_t(igens.size()));
			ZoneParams z = has_global ? inst.global_zone : ZoneParams();
			z.has_target = false;
			z.target_id = -1;
			for (uint16_t gi = g_start; gi < g_end; ++gi) {
				apply_generator(z, igens[gi].oper, igens[gi].amount, false);
			}
			if (bi == bag_start && !z.has_target) {
				inst.global_zone = z;
				has_global = true;
			} else if (z.has_target) {
				inst.zones.push_back(z);
			}
		}
	}

	// phdr (38 bytes/record)
	const size_t phdr_count = phdr_chunk.size / 38;
	if (phdr_count < 2) {
		return false;
	}
	std::vector<RawPhdr> raw_phdrs(phdr_count);
	for (size_t i = 0; i < phdr_count; ++i) {
		const uint8_t *r = phdr_chunk.ptr + i * 38;
		raw_phdrs[i].preset = read_u16_le(r + 20);
		raw_phdrs[i].bank = read_u16_le(r + 22);
		raw_phdrs[i].bag_ndx = read_u16_le(r + 24);
	}
	presets.resize(phdr_count - 1);
	for (size_t i = 0; i < phdr_count - 1; ++i) {
		Preset &pr = presets[i];
		pr.preset_num = raw_phdrs[i].preset;
		pr.bank = raw_phdrs[i].bank;
		// Preset レベルのデフォルトオフセットは 0（additive 用）
		ZoneParams p_default;
		p_default.scale_tuning = 0;
		p_default.attack_tc = 0;
		p_default.hold_tc = 0;
		p_default.decay_tc = 0;
		p_default.sustain_cb = 0;
		p_default.release_tc = 0;
		pr.global_zone = p_default;

		const uint16_t bag_start = raw_phdrs[i].bag_ndx;
		const uint16_t bag_end = std::min<uint16_t>(raw_phdrs[i + 1].bag_ndx, uint16_t(pbags.size() > 0 ? pbags.size() - 1 : 0));
		bool has_global = false;
		for (uint16_t bi = bag_start; bi < bag_end; ++bi) {
			const uint16_t g_start = pbags[bi].gen_ndx;
			const uint16_t g_end = std::min<uint16_t>(pbags[bi + 1].gen_ndx, uint16_t(pgens.size()));
			ZoneParams z = has_global ? pr.global_zone : p_default;
			z.has_target = false;
			z.target_id = -1;
			for (uint16_t gi = g_start; gi < g_end; ++gi) {
				apply_generator(z, pgens[gi].oper, pgens[gi].amount, true);
			}
			if (bi == bag_start && !z.has_target) {
				pr.global_zone = z;
				has_global = true;
			} else if (z.has_target) {
				pr.zones.push_back(z);
			}
		}
	}

	valid = !presets.empty() && !samples.empty();
	return valid;
}

const SoundFontBank::Preset *SoundFontBank::find_preset(uint16_t p_bank, uint16_t p_program) const {
	if (presets.empty()) {
		return nullptr;
	}
	for (const Preset &p : presets) {
		if (p.bank == p_bank && p.preset_num == p_program) {
			return &p;
		}
	}
	if (p_bank != 0 && p_bank != 128) {
		for (const Preset &p : presets) {
			if (p.bank == 0 && p.preset_num == p_program) {
				return &p;
			}
		}
	}
	if (p_bank == 128) {
		for (const Preset &p : presets) {
			if (p.bank == 128 && p.preset_num == 0) {
				return &p;
			}
		}
		for (const Preset &p : presets) {
			if (p.bank == 128) {
				return &p;
			}
		}
	}
	for (const Preset &p : presets) {
		if (p.bank == 0 && p.preset_num == 0) {
			return &p;
		}
	}
	return &presets[0];
}

// ============================================================================
// SoundFontCache
// ============================================================================

std::shared_ptr<SoundFontBank> SoundFontCache::get_or_load(const godot::String &p_path) {
	godot::String resolved = p_path.strip_edges();
	if (resolved.is_empty() || !godot::FileAccess::file_exists(resolved)) {
		if (godot::FileAccess::file_exists("res://soundfont/public_domain_benten.sf2")) {
			resolved = "res://soundfont/public_domain_benten.sf2";
		} else if (godot::FileAccess::file_exists("res://resources/soundfont/public_domain_benten.sf2")) {
			resolved = "res://resources/soundfont/public_domain_benten.sf2";
		}
	}
	if (resolved.is_empty() || !godot::FileAccess::file_exists(resolved)) {
		return nullptr;
	}

	const godot::CharString utf8 = resolved.utf8();
	const std::string key(utf8.get_data(), utf8.length());

	{
		std::lock_guard<std::mutex> lock(g_sf_cache_mutex);
		auto it = g_sf_cache.find(key);
		if (it != g_sf_cache.end() && it->second && it->second->valid) {
			return it->second;
		}
	}

	const godot::PackedByteArray bytes = godot::FileAccess::get_file_as_bytes(resolved);
	if (bytes.is_empty()) {
		return nullptr;
	}
	auto bank = std::make_shared<SoundFontBank>();
	if (!bank->load_from_bytes(bytes.ptr(), size_t(bytes.size()))) {
		return nullptr;
	}

	std::lock_guard<std::mutex> lock(g_sf_cache_mutex);
	g_sf_cache[key] = bank;
	return bank;
}

void SoundFontCache::clear_cache() {
	std::lock_guard<std::mutex> lock(g_sf_cache_mutex);
	g_sf_cache.clear();
}

// ============================================================================
// MidiSequenceData
// ============================================================================

bool MidiSequenceData::load_from_bytes(const uint8_t *p_data, size_t p_size) {
	valid = false;
	events.clear();
	total_ticks = 0;
	loop_start_tick = 0;
	has_cc111_loop = false;
	division = 480;

	if (p_data == nullptr || p_size < 14) {
		return false;
	}
	if (std::memcmp(p_data, "MThd", 4) != 0) {
		return false;
	}
	const uint32_t hdr_len = read_u32_be(p_data + 4);
	if (hdr_len < 6 || 8 + hdr_len > p_size) {
		return false;
	}
	// format = read_u16_be(p_data + 8)
	const uint16_t num_tracks = read_u16_be(p_data + 10);
	const uint16_t raw_div = read_u16_be(p_data + 12);
	if ((raw_div & 0x8000) == 0) {
		division = std::max<uint16_t>(1, raw_div);
	} else {
		division = 480;
	}

	size_t pos = 8 + hdr_len;
	uint32_t order_counter = 0;
	int64_t max_tick = 0;

	for (uint16_t trk = 0; trk < num_tracks && pos + 8 <= p_size; ++trk) {
		while (pos + 8 <= p_size && std::memcmp(p_data + pos, "MTrk", 4) != 0) {
			const uint32_t skip_len = read_u32_be(p_data + pos + 4);
			pos += 8 + skip_len;
		}
		if (pos + 8 > p_size) {
			break;
		}
		const uint32_t trk_len = read_u32_be(p_data + pos + 4);
		pos += 8;
		const size_t trk_end = std::min(pos + size_t(trk_len), p_size);

		int64_t tick = 0;
		uint8_t running_status = 0;

		while (pos < trk_end) {
			const uint32_t delta = read_vlq(p_data, trk_end, pos);
			tick += int64_t(delta);
			if (tick > max_tick) {
				max_tick = tick;
			}
			if (pos >= trk_end) {
				break;
			}

			uint8_t status = p_data[pos];
			if (status < 0x80) {
				if (running_status == 0) {
					break;
				}
				status = running_status;
			} else {
				++pos;
				if (status < 0xF0) {
					running_status = status;
				}
			}

			if (status == 0xFF) {
				// Meta Event
				if (pos >= trk_end) {
					break;
				}
				const uint8_t meta_type = p_data[pos++];
				const uint32_t mlen = read_vlq(p_data, trk_end, pos);
				if (pos + mlen > trk_end) {
					break;
				}
				if (meta_type == 0x51 && mlen == 3) {
					const uint32_t us = (uint32_t(p_data[pos]) << 16) | (uint32_t(p_data[pos + 1]) << 8) | uint32_t(p_data[pos + 2]);
					Event evt;
					evt.tick = tick;
					evt.order = order_counter++;
					evt.type = EVT_TEMPO;
					evt.tempo_us = std::max<uint32_t>(1000, us);
					events.push_back(evt);
				} else if (meta_type == 0x2F) {
					pos += mlen;
					break;
				}
				pos += mlen;
			} else if (status == 0xF0 || status == 0xF7) {
				const uint32_t slen = read_vlq(p_data, trk_end, pos);
				pos = std::min(pos + size_t(slen), trk_end);
			} else {
				const uint8_t cmd = status & 0xF0;
				const uint8_t ch = status & 0x0F;
				if (cmd == 0xC0 || cmd == 0xD0) {
					if (pos >= trk_end) {
						break;
					}
					const uint8_t d1 = p_data[pos++];
					if (cmd == 0xC0) {
						Event evt;
						evt.tick = tick;
						evt.order = order_counter++;
						evt.type = EVT_PROGRAM_CHANGE;
						evt.channel = ch;
						evt.data1 = d1;
						events.push_back(evt);
					}
				} else {
					if (pos + 2 > trk_end) {
						break;
					}
					const uint8_t d1 = p_data[pos++];
					const uint8_t d2 = p_data[pos++];
					Event evt;
					evt.tick = tick;
					evt.order = order_counter++;
					evt.channel = ch;
					evt.data1 = d1;
					evt.data2 = d2;

					if (cmd == 0x80 || (cmd == 0x90 && d2 == 0)) {
						evt.type = EVT_NOTE_OFF;
						events.push_back(evt);
					} else if (cmd == 0x90) {
						evt.type = EVT_NOTE_ON;
						events.push_back(evt);
					} else if (cmd == 0xB0) {
						if (d1 == 111) {
							if (!has_cc111_loop || tick < loop_start_tick) {
								has_cc111_loop = true;
								loop_start_tick = tick;
							}
							evt.type = EVT_CC111_LOOP;
							events.push_back(evt);
						} else {
							evt.type = EVT_CONTROL_CHANGE;
							events.push_back(evt);
						}
					} else if (cmd == 0xE0) {
						evt.type = EVT_PITCH_BEND;
						events.push_back(evt);
					}
				}
			}
		}

		pos = trk_end;
	}

	std::sort(events.begin(), events.end(), [](const Event &a, const Event &b) {
		if (a.tick != b.tick) {
			return a.tick < b.tick;
		}
		return a.order < b.order;
	});

	total_ticks = max_tick;
	valid = !events.empty();
	return valid;
}

// ============================================================================
// AudioStreamPlaybackMidi
// ============================================================================

void AudioStreamPlaybackMidi::_bind_methods() {
}

AudioStreamPlaybackMidi::AudioStreamPlaybackMidi() {
	voices.resize(MAX_VOICES);
}

void AudioStreamPlaybackMidi::setup(
		const std::shared_ptr<SoundFontBank> &p_bank,
		const std::shared_ptr<MidiSequenceData> &p_seq,
		bool p_loop_enabled,
		double p_speed_scale,
		int32_t p_transpose_semitones,
		double p_master_gain) {
	std::lock_guard<std::mutex> lock(state_mutex);
	sf_bank = p_bank;
	sequence = p_seq;
	loop_enabled = p_loop_enabled;
	speed_scale = std::clamp(p_speed_scale, 0.05, 8.0);
	transpose_semitones = std::clamp(p_transpose_semitones, -48, 48);
	master_gain = std::clamp(p_master_gain, 0.0, 4.0);
	_reset_playback_state(false);
}

void AudioStreamPlaybackMidi::set_runtime_params(double p_speed_scale, int32_t p_transpose_semitones, double p_master_gain) {
	std::lock_guard<std::mutex> lock(state_mutex);
	speed_scale = std::clamp(p_speed_scale, 0.05, 8.0);
	transpose_semitones = std::clamp(p_transpose_semitones, -48, 48);
	master_gain = std::clamp(p_master_gain, 0.0, 4.0);
}

void AudioStreamPlaybackMidi::_reset_playback_state(bool p_keep_loop_count) {
	for (int i = 0; i < CHANNEL_COUNT; ++i) {
		channels[i] = ChannelState();
		if (i == 9) {
			channels[i].bank_msb = 128;
		}
	}
	for (Voice &v : voices) {
		v.active = false;
	}
	current_tick = 0.0;
	event_cursor = 0;
	current_tempo_us = 500000;
	sequence_ended = false;
	silent_tail_sec = 0.0;
	if (!p_keep_loop_count) {
		loop_count = 0;
	}
}

void AudioStreamPlaybackMidi::_seek_to_tick(double p_target_tick, bool p_apply_events) {
	for (int i = 0; i < CHANNEL_COUNT; ++i) {
		channels[i] = ChannelState();
		if (i == 9) {
			channels[i].bank_msb = 128;
		}
	}
	// ループ・シーク時は鳴っているノートをリリースへ移行（クリックノイズを低減）
	for (Voice &v : voices) {
		if (v.active && v.env_stage != Voice::ENV_RELEASE) {
			v.note_held = false;
			v.sustained = false;
			v.env_stage = Voice::ENV_RELEASE;
			v.release_start_level = v.env_level;
			v.env_time = 0.0;
			v.release_sec = std::min(v.release_sec, 0.03);
		}
	}

	current_tempo_us = 500000;
	event_cursor = 0;
	current_tick = std::max(0.0, p_target_tick);
	sequence_ended = false;
	silent_tail_sec = 0.0;

	if (!sequence || !p_apply_events) {
		return;
	}
	const int64_t target_i64 = int64_t(std::floor(current_tick));
	while (event_cursor < sequence->events.size() && sequence->events[event_cursor].tick < target_i64) {
		_handle_midi_event(sequence->events[event_cursor], false);
		++event_cursor;
	}
}

void AudioStreamPlaybackMidi::_start(double p_from_pos) {
	std::lock_guard<std::mutex> lock(state_mutex);
	if (!sf_bank || !sf_bank->valid || !sequence || !sequence->valid) {
		playing = false;
		return;
	}
	_reset_playback_state(false);
	playing = true;
	if (p_from_pos > 0.0) {
		_seek_unlocked(p_from_pos);
	}
}

void AudioStreamPlaybackMidi::_stop() {
	std::lock_guard<std::mutex> lock(state_mutex);
	playing = false;
	for (Voice &v : voices) {
		v.active = false;
	}
}

bool AudioStreamPlaybackMidi::_is_playing() const {
	return playing;
}

int32_t AudioStreamPlaybackMidi::_get_loop_count() const {
	return loop_count;
}

double AudioStreamPlaybackMidi::_get_playback_position() const {
	if (!sequence || sequence->division == 0) {
		return 0.0;
	}
	const double sec_per_tick = (double(current_tempo_us) / 1000000.0) / double(sequence->division);
	return current_tick * sec_per_tick;
}

void AudioStreamPlaybackMidi::_seek(double p_position) {
	std::lock_guard<std::mutex> lock(state_mutex);
	_seek_unlocked(p_position);
}

void AudioStreamPlaybackMidi::_seek_unlocked(double p_position) {
	if (!sequence || !sequence->valid || sequence->division == 0) {
		return;
	}
	const double target_sec_raw = std::max(0.0, p_position);

	// ループ有効時は再生位置が総曲長を超えていた場合もループ区間内で折り返す
	auto tick_to_sec = [&](int64_t dst_tick) -> double {
		double s = 0.0;
		int64_t pt = 0;
		uint32_t tp = 500000;
		for (const auto &evt : sequence->events) {
			if (evt.tick >= dst_tick) {
				break;
			}
			if (evt.tick > pt) {
				s += double(evt.tick - pt) * (double(tp) / 1000000.0) / double(sequence->division);
				pt = evt.tick;
			}
			if (evt.type == MidiSequenceData::EVT_TEMPO) {
				tp = evt.tempo_us;
			}
		}
		if (dst_tick > pt) {
			s += double(dst_tick - pt) * (double(tp) / 1000000.0) / double(sequence->division);
		}
		return s / std::max(0.05, speed_scale);
	};

	const double total_sec = tick_to_sec(sequence->total_ticks);
	double target_sec = target_sec_raw;
	if (loop_enabled && total_sec > 0.01 && target_sec >= total_sec) {
		const double loop_start_sec = sequence->has_cc111_loop ? tick_to_sec(sequence->loop_start_tick) : 0.0;
		const double loop_span = std::max(0.01, total_sec - loop_start_sec);
		target_sec = loop_start_sec + std::fmod(target_sec - loop_start_sec, loop_span);
	}

	const double scaled_target_sec = target_sec * std::max(0.05, speed_scale);
	double cur_sec = 0.0;
	int64_t prev_tick = 0;
	uint32_t tempo = 500000;
	int64_t target_tick = 0;

	for (const auto &evt : sequence->events) {
		const double dt = double(evt.tick - prev_tick) * (double(tempo) / 1000000.0) / double(sequence->division);
		if (cur_sec + dt >= scaled_target_sec) {
			const double rem_sec = scaled_target_sec - cur_sec;
			const double ticks_per_sec = double(sequence->division) * 1000000.0 / double(tempo);
			target_tick = prev_tick + int64_t(std::floor(rem_sec * ticks_per_sec));
			break;
		}
		cur_sec += dt;
		prev_tick = evt.tick;
		if (evt.type == MidiSequenceData::EVT_TEMPO) {
			tempo = evt.tempo_us;
		}
		target_tick = evt.tick;
	}
	_seek_to_tick(double(target_tick), true);
}

void AudioStreamPlaybackMidi::_handle_midi_event(const MidiSequenceData::Event &p_evt, bool p_trigger_notes) {
	const uint8_t ch = p_evt.channel & 0x0F;
	ChannelState &cs = channels[ch];

	switch (p_evt.type) {
		case MidiSequenceData::EVT_TEMPO:
			current_tempo_us = p_evt.tempo_us;
			break;

		case MidiSequenceData::EVT_PROGRAM_CHANGE:
			cs.program = p_evt.data1 & 0x7F;
			break;

		case MidiSequenceData::EVT_CONTROL_CHANGE: {
			const uint8_t cc = p_evt.data1;
			const uint8_t val = p_evt.data2;
			switch (cc) {
				case 0:
					if (ch != 9) {
						cs.bank_msb = val & 0x7F;
					}
					break;
				case 32:
					cs.bank_lsb = val & 0x7F;
					break;
				case 7:
					cs.volume = val & 0x7F;
					break;
				case 10:
					cs.pan = val & 0x7F;
					break;
				case 11:
					cs.expression = val & 0x7F;
					break;
				case 64:
					cs.sustain = (val >= 64);
					if (!cs.sustain) {
						_release_sustained_voices(ch);
					}
					break;
				case 100:
					cs.rpn = (cs.rpn & 0xFF00) | uint16_t(val & 0x7F);
					break;
				case 101:
					cs.rpn = (uint16_t(val & 0x7F) << 8) | (cs.rpn & 0x00FF);
					break;
				case 6:
					if (cs.rpn == 0x0000) {
						cs.pitch_bend_range = float(val & 0x7F);
					}
					break;
				case 120:
					_all_notes_off(ch, true);
					break;
				case 121:
					cs.volume = 100;
					cs.expression = 127;
					cs.pan = 64;
					cs.pitch_bend = 0;
					cs.sustain = false;
					_release_sustained_voices(ch);
					break;
				case 123:
					_all_notes_off(ch, false);
					break;
				default:
					break;
			}
			break;
		}

		case MidiSequenceData::EVT_PITCH_BEND: {
			const int32_t raw = int32_t(p_evt.data1 & 0x7F) | (int32_t(p_evt.data2 & 0x7F) << 7);
			cs.pitch_bend = int16_t(raw - 8192);
			break;
		}

		case MidiSequenceData::EVT_NOTE_ON:
			if (p_trigger_notes) {
				_note_on(ch, p_evt.data1 & 0x7F, p_evt.data2 & 0x7F);
			}
			break;

		case MidiSequenceData::EVT_NOTE_OFF:
			if (p_trigger_notes) {
				_note_off(ch, p_evt.data1 & 0x7F);
			}
			break;

		default:
			break;
	}
}

void AudioStreamPlaybackMidi::_note_on(uint8_t p_ch, uint8_t p_note, uint8_t p_vel) {
	if (!sf_bank || !sf_bank->valid) {
		return;
	}
	const ChannelState &cs = channels[p_ch];
	const int32_t key_int = (p_ch == 9)
			? int32_t(p_note)
			: std::clamp(int32_t(p_note) + transpose_semitones, 0, 127);
	const uint8_t key = uint8_t(key_int);
	const uint16_t bank = (p_ch == 9) ? 128 : uint16_t(cs.bank_msb);

	const SoundFontBank::Preset *preset = sf_bank->find_preset(bank, cs.program);
	if (preset == nullptr) {
		return;
	}

	double mix_rate = 48000.0;
	if (godot::AudioServer::get_singleton() != nullptr) {
		mix_rate = std::max(1000.0, double(godot::AudioServer::get_singleton()->get_mix_rate()));
	}

	for (const SoundFontBank::ZoneParams &pzone : preset->zones) {
		if (!pzone.has_target || pzone.target_id < 0 || size_t(pzone.target_id) >= sf_bank->instruments.size()) {
			continue;
		}
		if (key < pzone.key_lo || key > pzone.key_hi || p_vel < pzone.vel_lo || p_vel > pzone.vel_hi) {
			continue;
		}
		const SoundFontBank::Instrument &inst = sf_bank->instruments[size_t(pzone.target_id)];
		for (const SoundFontBank::ZoneParams &izone : inst.zones) {
			if (!izone.has_target || izone.target_id < 0 || size_t(izone.target_id) >= sf_bank->sample_headers.size()) {
				continue;
			}
			const SoundFontBank::ZoneParams merged = merge_preset_and_inst_zone(pzone, izone);
			if (key < merged.key_lo || key > merged.key_hi || p_vel < merged.vel_lo || p_vel > merged.vel_hi) {
				continue;
			}
			const SoundFontBank::SampleHeader &sh = sf_bank->sample_headers[size_t(merged.target_id)];
			if (sh.sample_type == 0x8001 || sh.end <= sh.start) {
				continue;
			}

			// 同一 exclusiveClass の既存ボイスを即時ミュート（ハイハット開閉など）
			if (merged.exclusive_class > 0) {
				for (Voice &ev : voices) {
					if (ev.active && ev.channel == p_ch && ev.exclusive_class == merged.exclusive_class) {
						ev.note_held = false;
						ev.sustained = false;
						ev.env_stage = Voice::ENV_RELEASE;
						ev.release_start_level = ev.env_level;
						ev.env_time = 0.0;
						ev.release_sec = 0.008;
					}
				}
			}

			// 空きボイスまたは最も優先度の低いボイスを取得
			Voice *slot = nullptr;
			for (Voice &v : voices) {
				if (!v.active) {
					slot = &v;
					break;
				}
			}
			if (slot == nullptr) {
				Voice *best_steal = &voices[0];
				for (Voice &v : voices) {
					const bool v_rel = (v.env_stage == Voice::ENV_RELEASE);
					const bool b_rel = (best_steal->env_stage == Voice::ENV_RELEASE);
					if (v_rel != b_rel) {
						if (v_rel) {
							best_steal = &v;
						}
					} else if (v.age < best_steal->age) {
						best_steal = &v;
					}
				}
				slot = best_steal;
			}

			const int64_t total_pcm = int64_t(sf_bank->samples.size());
			const int64_t s_start = std::clamp<int64_t>(int64_t(sh.start) + merged.start_addr_offset, 0, total_pcm - 1);
			const int64_t s_end = std::clamp<int64_t>(int64_t(sh.end) + merged.end_addr_offset, s_start + 1, total_pcm);
			const int64_t l_start = std::clamp<int64_t>(int64_t(sh.start_loop) + merged.start_loop_offset, s_start, s_end - 1);
			const int64_t l_end = std::clamp<int64_t>(int64_t(sh.end_loop) + merged.end_loop_offset, l_start + 1, s_end);

			slot->active = true;
			slot->note_held = true;
			slot->sustained = false;
			slot->channel = p_ch;
			slot->orig_note = p_note;
			slot->played_note = key;
			slot->velocity = p_vel;
			slot->exclusive_class = merged.exclusive_class;

			slot->start_sample = uint32_t(s_start);
			slot->end_sample = uint32_t(s_end);
			slot->loop_start = uint32_t(l_start);
			slot->loop_end = uint32_t(l_end);
			slot->sample_modes = (merged.sample_modes == 1 || merged.sample_modes == 3) && (l_end > l_start) ? merged.sample_modes : 0;
			slot->sample_pos = double(s_start);

			const int32_t root_key = (merged.overriding_root_key >= 0 && merged.overriding_root_key <= 127)
					? merged.overriding_root_key
					: int32_t(sh.original_pitch);
			const double semis = double(key_int - root_key) * (double(merged.scale_tuning) / 100.0)
					+ double(merged.coarse_tune)
					+ double(merged.fine_tune + int32_t(sh.pitch_correction)) / 100.0;
			slot->base_phase_inc = (double(sh.sample_rate) * std::pow(2.0, semis / 12.0)) / mix_rate;

			const float vel_norm = float(p_vel) / 127.0f;
			const float atten_gain = float(std::pow(10.0, -double(merged.initial_attenuation) / 500.0));
			slot->base_gain = (vel_norm * vel_norm) * atten_gain * 0.25f;

			const float zone_pan = float(merged.pan) / 500.0f; // -1..1
			const float angle = std::clamp(0.5f + 0.5f * zone_pan, 0.0f, 1.0f) * 1.57079632679f;
			slot->pan_left = std::cos(angle);
			slot->pan_right = std::sin(angle);

			slot->attack_sec = std::max(0.001, timecents_to_sec(merged.attack_tc));
			slot->hold_sec = std::max(0.0, timecents_to_sec(merged.hold_tc));
			slot->decay_sec = std::max(0.001, timecents_to_sec(merged.decay_tc));
			slot->sustain_level = (merged.sustain_cb >= 1440) ? 0.0 : std::pow(10.0, -double(std::max(0, merged.sustain_cb)) / 200.0);
			slot->release_sec = std::max(0.008, timecents_to_sec(merged.release_tc));

			slot->env_stage = Voice::ENV_ATTACK;
			slot->env_level = 0.0;
			slot->env_time = 0.0;
			slot->release_start_level = 0.0;
			slot->age = ++voice_age_counter;
		}
	}
}

void AudioStreamPlaybackMidi::_note_off(uint8_t p_ch, uint8_t p_note) {
	const bool sustain_on = channels[p_ch].sustain;
	for (Voice &v : voices) {
		if (!v.active || v.channel != p_ch || v.orig_note != p_note || !v.note_held) {
			continue;
		}
		v.note_held = false;
		if (sustain_on) {
			v.sustained = true;
		} else if (v.env_stage != Voice::ENV_RELEASE) {
			v.env_stage = Voice::ENV_RELEASE;
			v.release_start_level = v.env_level;
			v.env_time = 0.0;
		}
	}
}

void AudioStreamPlaybackMidi::_release_sustained_voices(uint8_t p_ch) {
	for (Voice &v : voices) {
		if (v.active && v.channel == p_ch && v.sustained) {
			v.sustained = false;
			if (v.env_stage != Voice::ENV_RELEASE) {
				v.env_stage = Voice::ENV_RELEASE;
				v.release_start_level = v.env_level;
				v.env_time = 0.0;
			}
		}
	}
}

void AudioStreamPlaybackMidi::_all_notes_off(uint8_t p_ch, bool p_immediate) {
	for (Voice &v : voices) {
		if (!v.active || v.channel != p_ch) {
			continue;
		}
		v.note_held = false;
		v.sustained = false;
		if (p_immediate) {
			v.active = false;
		} else if (v.env_stage != Voice::ENV_RELEASE) {
			v.env_stage = Voice::ENV_RELEASE;
			v.release_start_level = v.env_level;
			v.env_time = 0.0;
		}
	}
}

void AudioStreamPlaybackMidi::_update_voice_env(Voice &v, double dt) {
	v.env_time += dt;
	switch (v.env_stage) {
		case Voice::ENV_ATTACK:
			if (v.env_time >= v.attack_sec) {
				v.env_level = 1.0;
				v.env_time = 0.0;
				v.env_stage = (v.hold_sec > 0.0) ? Voice::ENV_HOLD : Voice::ENV_DECAY;
			} else {
				v.env_level = v.env_time / v.attack_sec;
			}
			break;
		case Voice::ENV_HOLD:
			v.env_level = 1.0;
			if (v.env_time >= v.hold_sec) {
				v.env_time = 0.0;
				v.env_stage = Voice::ENV_DECAY;
			}
			break;
		case Voice::ENV_DECAY:
			if (v.env_time >= v.decay_sec) {
				v.env_level = v.sustain_level;
				v.env_stage = Voice::ENV_SUSTAIN;
			} else {
				const double t = v.env_time / v.decay_sec;
				v.env_level = 1.0 + (v.sustain_level - 1.0) * t;
			}
			break;
		case Voice::ENV_SUSTAIN:
			v.env_level = v.sustain_level;
			if (v.sustain_level <= 0.0001) {
				v.active = false;
			}
			break;
		case Voice::ENV_RELEASE:
			if (v.env_time >= v.release_sec) {
				v.env_level = 0.0;
				v.active = false;
			} else {
				const double t = v.env_time / v.release_sec;
				v.env_level = v.release_start_level * (1.0 - t);
				if (v.env_level <= 0.001) {
					v.env_level = 0.0;
					v.active = false;
				}
			}
			break;
		default:
			v.active = false;
			break;
	}
}

double AudioStreamPlaybackMidi::_ticks_per_sample(double p_mix_rate) const {
	if (!sequence || sequence->division == 0 || current_tempo_us == 0) {
		return 0.0;
	}
	const double ticks_per_sec = (double(sequence->division) * 1000000.0 / double(current_tempo_us)) * speed_scale;
	return ticks_per_sec / std::max(1000.0, p_mix_rate);
}

int32_t AudioStreamPlaybackMidi::_mix(godot::AudioFrame *p_buffer, float /*p_rate_scale*/, int32_t p_frames) {
	if (p_buffer == nullptr || p_frames <= 0) {
		return 0;
	}

	std::lock_guard<std::mutex> lock(state_mutex);
	if (!playing || !sf_bank || !sf_bank->valid || !sequence || !sequence->valid) {
		playing = false;
		std::memset(p_buffer, 0, sizeof(godot::AudioFrame) * size_t(p_frames));
		return 0;
	}

	double mix_rate = 48000.0;
	if (godot::AudioServer::get_singleton() != nullptr) {
		mix_rate = std::max(1000.0, double(godot::AudioServer::get_singleton()->get_mix_rate()));
	}
	const double dt = 1.0 / mix_rate;
	const int16_t *pcm = sf_bank->samples.data();
	const size_t event_count = sequence->events.size();

	// チャンネルごとの実効ゲインとピッチベンドを事前計算
	float ch_gain[CHANNEL_COUNT];
	float ch_pan_l[CHANNEL_COUNT];
	float ch_pan_r[CHANNEL_COUNT];
	double ch_pitch_mult[CHANNEL_COUNT];
	for (int c = 0; c < CHANNEL_COUNT; ++c) {
		const ChannelState &cs = channels[c];
		const float v = float(cs.volume) / 127.0f;
		const float e = float(cs.expression) / 127.0f;
		ch_gain[c] = (v * v) * (e * e);
		const float pan_norm = float(cs.pan) / 127.0f; // 0..1
		const float ang = pan_norm * 1.57079632679f;
		ch_pan_l[c] = std::cos(ang);
		ch_pan_r[c] = std::sin(ang);
		const double bend_semi = (double(cs.pitch_bend) / 8192.0) * double(cs.pitch_bend_range);
		ch_pitch_mult[c] = std::pow(2.0, bend_semi / 12.0);
	}

	auto refresh_channel_cache = [&](uint8_t c) {
		const ChannelState &cs = channels[c];
		const float v = float(cs.volume) / 127.0f;
		const float e = float(cs.expression) / 127.0f;
		ch_gain[c] = (v * v) * (e * e);
		const float pan_norm = float(cs.pan) / 127.0f;
		const float ang = pan_norm * 1.57079632679f;
		ch_pan_l[c] = std::cos(ang);
		ch_pan_r[c] = std::sin(ang);
		const double bend_semi = (double(cs.pitch_bend) / 8192.0) * double(cs.pitch_bend_range);
		ch_pitch_mult[c] = std::pow(2.0, bend_semi / 12.0);
	};

	const double gain_master = master_gain;

	for (int32_t fi = 0; fi < p_frames; ++fi) {
		if (!sequence_ended) {
			const double tps = _ticks_per_sample(mix_rate);
			current_tick += tps;

			while (event_cursor < event_count && double(sequence->events[event_cursor].tick) <= current_tick) {
				const MidiSequenceData::Event &evt = sequence->events[event_cursor];
				_handle_midi_event(evt, true);
				if (evt.type == MidiSequenceData::EVT_CONTROL_CHANGE || evt.type == MidiSequenceData::EVT_PITCH_BEND) {
					refresh_channel_cache(evt.channel & 0x0F);
				}
				++event_cursor;
			}

			if (event_cursor >= event_count && current_tick >= double(sequence->total_ticks)) {
				if (loop_enabled) {
					const double loop_tick = sequence->has_cc111_loop ? double(sequence->loop_start_tick) : 0.0;
					_seek_to_tick(loop_tick, true);
					for (int c = 0; c < CHANNEL_COUNT; ++c) {
						refresh_channel_cache(uint8_t(c));
					}
					++loop_count;
				} else {
					sequence_ended = true;
					for (int c = 0; c < CHANNEL_COUNT; ++c) {
						channels[c].sustain = false;
						_all_notes_off(uint8_t(c), false);
					}
					for (Voice &v : voices) {
						if (v.active && v.env_stage == Voice::ENV_RELEASE) {
							v.release_sec = std::min(v.release_sec, 0.8);
						}
					}
				}
			}
		}

		double out_l = 0.0;
		double out_r = 0.0;
		bool any_voice_active = false;

		for (Voice &v : voices) {
			if (!v.active) {
				continue;
			}
			_update_voice_env(v, dt);
			if (!v.active) {
				continue;
			}
			any_voice_active = true;

			const uint32_t idx0 = uint32_t(v.sample_pos);
			if (idx0 >= v.end_sample) {
				v.active = false;
				continue;
			}
			uint32_t idx1 = idx0 + 1;
			if (idx1 >= v.end_sample) {
				if (v.sample_modes == 1 || (v.sample_modes == 3 && v.env_stage != Voice::ENV_RELEASE)) {
					idx1 = v.loop_start;
				} else {
					idx1 = idx0;
				}
			}
			const double frac = v.sample_pos - double(idx0);
			const double s0 = double(pcm[idx0]) / 32768.0;
			const double s1 = double(pcm[idx1]) / 32768.0;
			const double sample_val = s0 + (s1 - s0) * frac;

			const uint8_t ch = v.channel;
			const double amp = sample_val * double(v.base_gain) * v.env_level * double(ch_gain[ch]) * gain_master;
			out_l += amp * double(v.pan_left) * double(ch_pan_l[ch]) * 1.414;
			out_r += amp * double(v.pan_right) * double(ch_pan_r[ch]) * 1.414;

			v.sample_pos += v.base_phase_inc * ch_pitch_mult[ch];
			if (v.sample_modes == 1 || (v.sample_modes == 3 && v.env_stage != Voice::ENV_RELEASE)) {
				if (v.sample_pos >= double(v.loop_end) && v.loop_end > v.loop_start) {
					const double loop_len = double(v.loop_end - v.loop_start);
					v.sample_pos = double(v.loop_start) + std::fmod(v.sample_pos - double(v.loop_start), loop_len);
				}
			} else if (v.sample_pos >= double(v.end_sample)) {
				v.active = false;
			}
		}

		// ソフトクリッピング防止
		p_buffer[fi].left = float(std::tanh(out_l));
		p_buffer[fi].right = float(std::tanh(out_r));

		if (sequence_ended) {
			if (!any_voice_active) {
				silent_tail_sec += dt;
				if (silent_tail_sec >= 0.05) {
					playing = false;
					if (fi + 1 < p_frames) {
						std::memset(p_buffer + fi + 1, 0, sizeof(godot::AudioFrame) * size_t(p_frames - fi - 1));
					}
					return fi + 1;
				}
			} else {
				silent_tail_sec = 0.0;
			}
		}
	}

	return p_frames;
}

// ============================================================================
// AudioStreamMidi
// ============================================================================

void AudioStreamMidi::_bind_methods() {
	using namespace godot;

	ClassDB::bind_method(D_METHOD("load_midi_and_soundfont", "midi_path", "sf2_path"), &AudioStreamMidi::load_midi_and_soundfont, DEFVAL(String("res://resources/soundfont/public_domain_benten.sf2")));
	ClassDB::bind_method(D_METHOD("load_midi_from_bytes", "midi_bytes", "sf2_path"), &AudioStreamMidi::load_midi_from_bytes, DEFVAL(String("res://resources/soundfont/public_domain_benten.sf2")));

	ClassDB::bind_method(D_METHOD("set_loop_enabled", "loop"), &AudioStreamMidi::set_loop_enabled);
	ClassDB::bind_method(D_METHOD("is_loop_enabled"), &AudioStreamMidi::is_loop_enabled);
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "loop_enabled"), "set_loop_enabled", "is_loop_enabled");

	ClassDB::bind_method(D_METHOD("set_speed_scale", "scale"), &AudioStreamMidi::set_speed_scale);
	ClassDB::bind_method(D_METHOD("get_speed_scale"), &AudioStreamMidi::get_speed_scale);
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "speed_scale"), "set_speed_scale", "get_speed_scale");

	ClassDB::bind_method(D_METHOD("set_transpose_semitones", "semitones"), &AudioStreamMidi::set_transpose_semitones);
	ClassDB::bind_method(D_METHOD("get_transpose_semitones"), &AudioStreamMidi::get_transpose_semitones);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "transpose_semitones"), "set_transpose_semitones", "get_transpose_semitones");

	ClassDB::bind_method(D_METHOD("has_cc111_loop"), &AudioStreamMidi::has_cc111_loop);
	ClassDB::bind_method(D_METHOD("get_loop_start_tick"), &AudioStreamMidi::get_loop_start_tick);
	ClassDB::bind_method(D_METHOD("get_total_ticks"), &AudioStreamMidi::get_total_ticks);
	ClassDB::bind_method(D_METHOD("is_valid_midi"), &AudioStreamMidi::is_valid_midi);
}

void AudioStreamMidi::_compute_cached_length() {
	cached_length_sec = 0.0;
	if (!sequence || !sequence->valid || sequence->division == 0) {
		return;
	}
	double sec = 0.0;
	int64_t prev_tick = 0;
	uint32_t tempo = 500000;
	for (const auto &evt : sequence->events) {
		if (evt.tick > prev_tick) {
			sec += double(evt.tick - prev_tick) * (double(tempo) / 1000000.0) / double(sequence->division);
			prev_tick = evt.tick;
		}
		if (evt.type == MidiSequenceData::EVT_TEMPO) {
			tempo = evt.tempo_us;
		}
	}
	if (sequence->total_ticks > prev_tick) {
		sec += double(sequence->total_ticks - prev_tick) * (double(tempo) / 1000000.0) / double(sequence->division);
	}
	cached_length_sec = sec / std::max(0.05, speed_scale);
}

bool AudioStreamMidi::load_midi_and_soundfont(const godot::String &p_midi_path, const godot::String &p_sf2_path) {
	if (p_midi_path.is_empty() || !godot::FileAccess::file_exists(p_midi_path)) {
		return false;
	}
	const godot::PackedByteArray bytes = godot::FileAccess::get_file_as_bytes(p_midi_path);
	if (bytes.is_empty()) {
		return false;
	}
	midi_path = p_midi_path;
	set_name(p_midi_path.get_file());
	return load_midi_from_bytes(bytes, p_sf2_path);
}

bool AudioStreamMidi::load_midi_from_bytes(const godot::PackedByteArray &p_midi_bytes, const godot::String &p_sf2_path) {
	if (p_midi_bytes.is_empty()) {
		return false;
	}
	soundfont_path = p_sf2_path;
	sf_bank = SoundFontCache::get_or_load(soundfont_path);
	if (!sf_bank || !sf_bank->valid) {
		return false;
	}
	auto seq = std::make_shared<MidiSequenceData>();
	if (!seq->load_from_bytes(p_midi_bytes.ptr(), size_t(p_midi_bytes.size()))) {
		return false;
	}
	sequence = seq;
	_compute_cached_length();
	return true;
}

void AudioStreamMidi::set_loop_enabled(bool p_loop) {
	loop_enabled = p_loop;
}

bool AudioStreamMidi::is_loop_enabled() const {
	return loop_enabled;
}

void AudioStreamMidi::set_speed_scale(double p_scale) {
	speed_scale = std::clamp(p_scale, 0.05, 8.0);
	_compute_cached_length();
}

double AudioStreamMidi::get_speed_scale() const {
	return speed_scale;
}

void AudioStreamMidi::set_transpose_semitones(int32_t p_semitones) {
	transpose_semitones = std::clamp(p_semitones, -48, 48);
}

int32_t AudioStreamMidi::get_transpose_semitones() const {
	return transpose_semitones;
}

bool AudioStreamMidi::has_cc111_loop() const {
	return sequence && sequence->has_cc111_loop;
}

int64_t AudioStreamMidi::get_loop_start_tick() const {
	return sequence ? sequence->loop_start_tick : 0;
}

int64_t AudioStreamMidi::get_total_ticks() const {
	return sequence ? sequence->total_ticks : 0;
}

bool AudioStreamMidi::is_valid_midi() const {
	return sf_bank && sf_bank->valid && sequence && sequence->valid;
}

godot::Ref<godot::AudioStreamPlayback> AudioStreamMidi::_instantiate_playback() const {
	godot::Ref<AudioStreamPlaybackMidi> pb;
	pb.instantiate();
	pb->setup(sf_bank, sequence, loop_enabled, speed_scale, transpose_semitones, 1.0);
	return pb;
}

godot::String AudioStreamMidi::_get_stream_name() const {
	if (!midi_path.is_empty()) {
		return midi_path.get_file();
	}
	return "MidiSoundFontStream";
}

double AudioStreamMidi::_get_length() const {
	return cached_length_sec;
}

bool AudioStreamMidi::_is_monophonic() const {
	return false;
}

bool AudioStreamMidi::_has_loop() const {
	return loop_enabled;
}

} // namespace hrpg
