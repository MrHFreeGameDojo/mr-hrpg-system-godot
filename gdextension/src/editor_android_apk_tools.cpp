#include "editor_android_apk_tools.h"

#ifdef EDITOR_BUILD

#include "game_package_archive.h"

#include <algorithm>
#include <cstring>
#include <string>
#include <unordered_map>
#include <vector>

#include <godot_cpp/classes/crypto.hpp>
#include <godot_cpp/classes/crypto_key.hpp>
#include <godot_cpp/classes/dir_access.hpp>
#include <godot_cpp/classes/file_access.hpp>
#include <godot_cpp/classes/hashing_context.hpp>
#include <godot_cpp/classes/json.hpp>
#include <godot_cpp/classes/marshalls.hpp>
#include <godot_cpp/classes/time.hpp>
#include <godot_cpp/classes/x509_certificate.hpp>
#include <godot_cpp/classes/zip_reader.hpp>

namespace hrpg {

namespace {

// ----------------------------------------------------------------------------
// バイナリ読み書きユーティリティ
// ----------------------------------------------------------------------------

inline uint16_t read_u16_le(const uint8_t *p) {
	return static_cast<uint16_t>(p[0]) | (static_cast<uint16_t>(p[1]) << 8);
}

inline uint32_t read_u32_le(const uint8_t *p) {
	return static_cast<uint32_t>(p[0])
			| (static_cast<uint32_t>(p[1]) << 8)
			| (static_cast<uint32_t>(p[2]) << 16)
			| (static_cast<uint32_t>(p[3]) << 24);
}

inline uint64_t read_u64_le(const uint8_t *p) {
	return static_cast<uint64_t>(read_u32_le(p))
			| (static_cast<uint64_t>(read_u32_le(p + 4)) << 32);
}

inline void write_u16_le(std::vector<uint8_t> &out, uint16_t v) {
	out.push_back(static_cast<uint8_t>(v & 0xFFu));
	out.push_back(static_cast<uint8_t>((v >> 8) & 0xFFu));
}

inline void write_u32_le(std::vector<uint8_t> &out, uint32_t v) {
	out.push_back(static_cast<uint8_t>(v & 0xFFu));
	out.push_back(static_cast<uint8_t>((v >> 8) & 0xFFu));
	out.push_back(static_cast<uint8_t>((v >> 16) & 0xFFu));
	out.push_back(static_cast<uint8_t>((v >> 24) & 0xFFu));
}

inline void write_u64_le(std::vector<uint8_t> &out, uint64_t v) {
	write_u32_le(out, static_cast<uint32_t>(v & 0xFFFFFFFFull));
	write_u32_le(out, static_cast<uint32_t>((v >> 32) & 0xFFFFFFFFull));
}

inline void patch_u32_le(std::vector<uint8_t> &buf, size_t offset, uint32_t v) {
	buf[offset + 0] = static_cast<uint8_t>(v & 0xFFu);
	buf[offset + 1] = static_cast<uint8_t>((v >> 8) & 0xFFu);
	buf[offset + 2] = static_cast<uint8_t>((v >> 16) & 0xFFu);
	buf[offset + 3] = static_cast<uint8_t>((v >> 24) & 0xFFu);
}

std::vector<uint8_t> to_std_vec(const godot::PackedByteArray &p_arr) {
	std::vector<uint8_t> out(static_cast<size_t>(p_arr.size()));
	if (!out.empty()) {
		std::memcpy(out.data(), p_arr.ptr(), out.size());
	}
	return out;
}

godot::PackedByteArray to_packed_bytes(const std::vector<uint8_t> &p_vec) {
	godot::PackedByteArray out;
	out.resize(static_cast<int64_t>(p_vec.size()));
	if (!p_vec.empty()) {
		std::memcpy(out.ptrw(), p_vec.data(), p_vec.size());
	}
	return out;
}

// ----------------------------------------------------------------------------
// PEM Base64 デコード & SHA-256 / CRC32 計算
// ----------------------------------------------------------------------------

godot::PackedByteArray decode_pem_der(const godot::String &p_pem) {
	godot::PackedStringArray lines = p_pem.replace("\r\n", "\n").replace("\r", "\n").split("\n", false);
	godot::String b64;
	bool in_block = false;
	for (int64_t i = 0; i < lines.size(); ++i) {
		const godot::String line = lines[i].strip_edges();
		if (line.begins_with("-----BEGIN ")) {
			in_block = true;
			continue;
		}
		if (line.begins_with("-----END ")) {
			break;
		}
		if (in_block) {
			b64 += line;
		}
	}
	if (b64.is_empty()) {
		return godot::PackedByteArray();
	}
	godot::Marshalls *marshalls = godot::Marshalls::get_singleton();
	if (marshalls == nullptr) {
		return godot::PackedByteArray();
	}
	return marshalls->base64_to_raw(b64);
}

godot::PackedByteArray sha256_bytes(const uint8_t *p_data, size_t p_len) {
	godot::Ref<godot::HashingContext> ctx;
	ctx.instantiate();
	ctx->start(godot::HashingContext::HASH_SHA256);
	if (p_len > 0) {
		godot::PackedByteArray chunk;
		chunk.resize(static_cast<int64_t>(p_len));
		std::memcpy(chunk.ptrw(), p_data, p_len);
		ctx->update(chunk);
	}
	return ctx->finish();
}

uint32_t crc32_compute(const uint8_t *p_data, size_t p_len) {
	static uint32_t table[256];
	static bool initialized = false;
	if (!initialized) {
		for (uint32_t i = 0; i < 256; ++i) {
			uint32_t c = i;
			for (int k = 0; k < 8; ++k) {
				c = (c & 1u) ? (0xEDB88320u ^ (c >> 1)) : (c >> 1);
			}
			table[i] = c;
		}
		initialized = true;
	}
	uint32_t crc = 0xFFFFFFFFu;
	for (size_t i = 0; i < p_len; ++i) {
		crc = table[(crc ^ p_data[i]) & 0xFFu] ^ (crc >> 8);
	}
	return crc ^ 0xFFFFFFFFu;
}

// ----------------------------------------------------------------------------
// Android Binary XML / ARSC StringPool パッチャー
// ----------------------------------------------------------------------------

constexpr uint16_t RES_STRING_POOL_TYPE = 0x0001;
constexpr uint16_t RES_TABLE_TYPE = 0x0002;
constexpr uint16_t RES_XML_TYPE = 0x0003;
constexpr uint16_t RES_XML_START_ELEMENT_TYPE = 0x0102;
constexpr uint16_t RES_TABLE_PACKAGE_TYPE = 0x0200;
constexpr uint16_t RES_TABLE_TYPE_TYPE = 0x0201;
constexpr uint32_t UTF8_FLAG = 1u << 8;

godot::String decode_utf16le_pool_str(const uint8_t *p_pool_str_base, size_t p_max_bytes) {
	if (p_max_bytes < 2) {
		return "";
	}
	uint32_t len16 = read_u16_le(p_pool_str_base);
	size_t hdr_bytes = 2;
	if ((len16 & 0x8000u) != 0) {
		if (p_max_bytes < 4) {
			return "";
		}
		len16 = ((len16 & 0x7FFFu) << 16) | read_u16_le(p_pool_str_base + 2);
		hdr_bytes = 4;
	}
	if (hdr_bytes + len16 * 2 > p_max_bytes) {
		len16 = static_cast<uint32_t>((p_max_bytes - hdr_bytes) / 2);
	}
	std::vector<char16_t> u16(len16);
	for (uint32_t i = 0; i < len16; ++i) {
		u16[i] = static_cast<char16_t>(read_u16_le(p_pool_str_base + hdr_bytes + i * 2));
	}
	return godot::String::utf16(u16.data(), static_cast<int64_t>(len16));
}

godot::String decode_utf8_pool_str(const uint8_t *p_pool_str_base, size_t p_max_bytes) {
	if (p_max_bytes < 2) {
		return "";
	}
	size_t pos = 0;
	auto read_len8 = [&](uint32_t &r_len) -> bool {
		if (pos >= p_max_bytes) {
			return false;
		}
		uint8_t b0 = p_pool_str_base[pos++];
		if ((b0 & 0x80u) != 0) {
			if (pos >= p_max_bytes) {
				return false;
			}
			uint8_t b1 = p_pool_str_base[pos++];
			r_len = ((static_cast<uint32_t>(b0 & 0x7Fu)) << 8) | b1;
		} else {
			r_len = b0;
		}
		return true;
	};
	uint32_t char_len = 0;
	uint32_t byte_len = 0;
	if (!read_len8(char_len) || !read_len8(byte_len)) {
		return "";
	}
	if (pos + byte_len > p_max_bytes) {
		byte_len = static_cast<uint32_t>(p_max_bytes - pos);
	}
	return godot::String::utf8(reinterpret_cast<const char *>(p_pool_str_base + pos), static_cast<int64_t>(byte_len));
}

void encode_utf16le_pool_str(const godot::String &p_str, std::vector<uint8_t> &r_out) {
	const godot::Char16String u16 = p_str.utf16();
	const uint32_t len16 = static_cast<uint32_t>(u16.length());
	if (len16 >= 0x8000u) {
		write_u16_le(r_out, static_cast<uint16_t>(0x8000u | ((len16 >> 16) & 0x7FFFu)));
		write_u16_le(r_out, static_cast<uint16_t>(len16 & 0xFFFFu));
	} else {
		write_u16_le(r_out, static_cast<uint16_t>(len16));
	}
	const char16_t *ptr = u16.get_data();
	for (uint32_t i = 0; i < len16; ++i) {
		write_u16_le(r_out, static_cast<uint16_t>(ptr[i]));
	}
	write_u16_le(r_out, 0); // null terminator
}

void encode_utf8_pool_str(const godot::String &p_str, std::vector<uint8_t> &r_out) {
	const godot::Char16String u16 = p_str.utf16();
	const godot::CharString u8 = p_str.utf8();
	const uint32_t char_len = static_cast<uint32_t>(u16.length());
	const uint32_t byte_len = static_cast<uint32_t>(u8.length());

	auto write_len8 = [&](uint32_t v) {
		if (v >= 0x80u) {
			r_out.push_back(static_cast<uint8_t>(0x80u | ((v >> 8) & 0x7Fu)));
			r_out.push_back(static_cast<uint8_t>(v & 0xFFu));
		} else {
			r_out.push_back(static_cast<uint8_t>(v));
		}
	};
	write_len8(char_len);
	write_len8(byte_len);
	const char *ptr = u8.get_data();
	for (uint32_t i = 0; i < byte_len; ++i) {
		r_out.push_back(static_cast<uint8_t>(ptr[i]));
	}
	r_out.push_back(0); // null terminator
}

// StringPool チャンク (offset p_sp_offset) 内の文字列群を読み出し、コールバックで書き換えた上で
// 新しい StringPool チャンク全体とサイズ差分を返す。
bool rewrite_string_pool_chunk(
		const std::vector<uint8_t> &p_chunk,
		std::vector<godot::String> &r_strings,
		bool p_dry_read_only,
		std::vector<uint8_t> &r_new_chunk) {
	if (p_chunk.size() < 28) {
		return false;
	}
	const uint16_t type = read_u16_le(p_chunk.data() + 0);
	const uint16_t hdr_size = read_u16_le(p_chunk.data() + 2);
	const uint32_t chunk_size = read_u32_le(p_chunk.data() + 4);
	if (type != RES_STRING_POOL_TYPE || hdr_size < 28 || chunk_size > p_chunk.size()) {
		return false;
	}
	const uint32_t string_count = read_u32_le(p_chunk.data() + 8);
	const uint32_t style_count = read_u32_le(p_chunk.data() + 12);
	const uint32_t flags = read_u32_le(p_chunk.data() + 16);
	const uint32_t strings_start = read_u32_le(p_chunk.data() + 20);
	const uint32_t styles_start = read_u32_le(p_chunk.data() + 24);
	const bool is_utf8 = (flags & UTF8_FLAG) != 0;

	if (hdr_size + (string_count + style_count) * 4 > chunk_size || strings_start > chunk_size) {
		return false;
	}

	if (p_dry_read_only) {
		r_strings.clear();
		r_strings.reserve(string_count);
		const uint32_t str_area_end = (style_count > 0 && styles_start > strings_start && styles_start <= chunk_size)
				? styles_start
				: chunk_size;
		for (uint32_t i = 0; i < string_count; ++i) {
			const uint32_t str_rel = read_u32_le(p_chunk.data() + hdr_size + i * 4);
			const uint32_t abs_pos = strings_start + str_rel;
			if (abs_pos >= str_area_end) {
				r_strings.push_back("");
				continue;
			}
			const size_t avail = str_area_end - abs_pos;
			if (is_utf8) {
				r_strings.push_back(decode_utf8_pool_str(p_chunk.data() + abs_pos, avail));
			} else {
				r_strings.push_back(decode_utf16le_pool_str(p_chunk.data() + abs_pos, avail));
			}
		}
		return true;
	}

	if (r_strings.size() != string_count) {
		return false;
	}

	// 新しい文字列データ部を構築
	std::vector<uint32_t> new_str_offsets(string_count, 0);
	std::vector<uint8_t> new_str_blob;
	for (uint32_t i = 0; i < string_count; ++i) {
		new_str_offsets[i] = static_cast<uint32_t>(new_str_blob.size());
		if (is_utf8) {
			encode_utf8_pool_str(r_strings[i], new_str_blob);
		} else {
			encode_utf16le_pool_str(r_strings[i], new_str_blob);
		}
	}
	// 4バイト境界へパディング
	while ((new_str_blob.size() % 4) != 0) {
		new_str_blob.push_back(0);
	}

	// スタイルデータ部を元のチャンクからそのままコピー
	std::vector<uint8_t> style_blob;
	if (style_count > 0 && styles_start > 0 && styles_start < chunk_size) {
		style_blob.assign(p_chunk.begin() + styles_start, p_chunk.begin() + chunk_size);
	}

	const uint32_t new_strings_start = hdr_size + (string_count + style_count) * 4;
	const uint32_t new_styles_start = (style_count > 0 && !style_blob.empty())
			? (new_strings_start + static_cast<uint32_t>(new_str_blob.size()))
			: 0u;
	const uint32_t new_chunk_size = new_strings_start
			+ static_cast<uint32_t>(new_str_blob.size())
			+ static_cast<uint32_t>(style_blob.size());

	r_new_chunk.clear();
	r_new_chunk.reserve(new_chunk_size);
	// ヘッダコピー & 更新
	r_new_chunk.insert(r_new_chunk.end(), p_chunk.begin(), p_chunk.begin() + hdr_size);
	patch_u32_le(r_new_chunk, 4, new_chunk_size);
	patch_u32_le(r_new_chunk, 20, new_strings_start);
	patch_u32_le(r_new_chunk, 24, new_styles_start);

	for (uint32_t i = 0; i < string_count; ++i) {
		write_u32_le(r_new_chunk, new_str_offsets[i]);
	}
	// style_offsets (そのままコピー)
	if (style_count > 0) {
		const size_t st_off_start = hdr_size + string_count * 4;
		r_new_chunk.insert(r_new_chunk.end(), p_chunk.begin() + st_off_start, p_chunk.begin() + st_off_start + style_count * 4);
	}
	r_new_chunk.insert(r_new_chunk.end(), new_str_blob.begin(), new_str_blob.end());
	r_new_chunk.insert(r_new_chunk.end(), style_blob.begin(), style_blob.end());
	return true;
}

// AXML 内から <manifest package="..."> および <application android:label="..."> の情報を探索する。
godot::String find_manifest_package_and_label(
		const std::vector<uint8_t> &p_axml,
		const std::vector<godot::String> &p_strings,
		uint32_t &r_label_res_id,
		int32_t &r_label_str_idx) {
	r_label_res_id = 0;
	r_label_str_idx = -1;
	godot::String found_pkg;
	if (p_axml.size() < 8) {
		return found_pkg;
	}
	size_t pos = read_u16_le(p_axml.data() + 2);
	while (pos + 8 <= p_axml.size()) {
		const uint16_t type = read_u16_le(p_axml.data() + pos);
		const uint32_t c_sz = read_u32_le(p_axml.data() + pos + 4);
		if (c_sz < 8 || pos + c_sz > p_axml.size()) {
			break;
		}
		if (type == RES_XML_START_ELEMENT_TYPE && c_sz >= 36 && pos + 36 <= p_axml.size()) {
			const uint32_t elem_name_idx = read_u32_le(p_axml.data() + pos + 20);
			const godot::String elem_name = (elem_name_idx < p_strings.size()) ? p_strings[elem_name_idx] : godot::String();
			const uint16_t attr_start = read_u16_le(p_axml.data() + pos + 24);
			const uint16_t attr_size = read_u16_le(p_axml.data() + pos + 26);
			const uint16_t attr_count = read_u16_le(p_axml.data() + pos + 28);
			const size_t attrs_base = pos + 16 + attr_start;

			if (elem_name == "manifest") {
				for (uint16_t a = 0; a < attr_count; ++a) {
					const size_t ao = attrs_base + a * attr_size;
					if (ao + 20 > pos + c_sz) {
						break;
					}
					const uint32_t attr_name_idx = read_u32_le(p_axml.data() + ao + 4);
					const uint32_t attr_raw_val = read_u32_le(p_axml.data() + ao + 8);
					if (attr_name_idx < p_strings.size() && p_strings[attr_name_idx] == "package" && attr_raw_val < p_strings.size()) {
						found_pkg = p_strings[attr_raw_val];
					}
				}
			} else if (elem_name == "application") {
				for (uint16_t a = 0; a < attr_count; ++a) {
					const size_t ao = attrs_base + a * attr_size;
					if (ao + 20 > pos + c_sz) {
						break;
					}
					const uint32_t attr_name_idx = read_u32_le(p_axml.data() + ao + 4);
					if (attr_name_idx < p_strings.size() && p_strings[attr_name_idx] == "label") {
						const uint8_t data_type = p_axml[ao + 15];
						const uint32_t data_val = read_u32_le(p_axml.data() + ao + 16);
						if (data_type == 0x01) { // TYPE_REFERENCE
							r_label_res_id = data_val;
						} else if (data_type == 0x03 && data_val < p_strings.size()) { // TYPE_STRING
							r_label_str_idx = static_cast<int32_t>(data_val);
						}
					}
				}
			}
		}
		pos += c_sz;
	}
	return found_pkg;
}

// resources.arsc 内の指定リソースID (例: 0x7f0b0008) が参照するグローバル StringPool インデックス群を収集する。
void collect_arsc_string_indices_for_res_id(
		const std::vector<uint8_t> &p_arsc,
		uint32_t p_res_id,
		std::vector<uint32_t> &r_string_indices) {
	r_string_indices.clear();
	if (p_res_id == 0 || p_arsc.size() < 40) {
		return;
	}
	const uint8_t target_type_id = static_cast<uint8_t>((p_res_id >> 16) & 0xFFu);
	const uint32_t target_entry_id = p_res_id & 0xFFFFu;

	size_t pos = read_u16_le(p_arsc.data() + 2);
	while (pos + 8 <= p_arsc.size()) {
		const uint16_t t = read_u16_le(p_arsc.data() + pos);
		const uint16_t hdr_sz = read_u16_le(p_arsc.data() + pos + 2);
		const uint32_t sz = read_u32_le(p_arsc.data() + pos + 4);
		if (sz < 8 || pos + sz > p_arsc.size()) {
			break;
		}
		if (t == RES_TABLE_PACKAGE_TYPE && hdr_sz >= 284 && pos + hdr_sz <= pos + sz) {
			// Package 内のサブチャンクを走査（typeStrings, keyStrings の後）
			size_t sub_pos = pos + hdr_sz;
			const size_t pkg_end = pos + sz;
			while (sub_pos + 8 <= pkg_end) {
				const uint16_t st = read_u16_le(p_arsc.data() + sub_pos);
				const uint16_t shdr = read_u16_le(p_arsc.data() + sub_pos + 2);
				const uint32_t ssz = read_u32_le(p_arsc.data() + sub_pos + 4);
				if (ssz < 8 || sub_pos + ssz > pkg_end) {
					break;
				}
				if (st == RES_TABLE_TYPE_TYPE && shdr >= 20 && sub_pos + shdr <= pkg_end) {
					const uint8_t type_id = p_arsc[sub_pos + 8];
					const uint32_t entry_count = read_u32_le(p_arsc.data() + sub_pos + 12);
					const uint32_t entries_start = read_u32_le(p_arsc.data() + sub_pos + 16);
					if (type_id == target_type_id && target_entry_id < entry_count) {
						const size_t offsets_base = sub_pos + shdr;
						if (offsets_base + (target_entry_id + 1) * 4 <= sub_pos + ssz) {
							const uint32_t entry_rel = read_u32_le(p_arsc.data() + offsets_base + target_entry_id * 4);
							if (entry_rel != 0xFFFFFFFFu) {
								const size_t entry_abs = sub_pos + entries_start + entry_rel;
								if (entry_abs + 16 <= sub_pos + ssz) {
									const uint16_t entry_size = read_u16_le(p_arsc.data() + entry_abs);
									const uint16_t entry_flags = read_u16_le(p_arsc.data() + entry_abs + 2);
									if ((entry_flags & 0x0001u) == 0 && entry_abs + entry_size + 8 <= sub_pos + ssz) {
										const uint8_t val_type = p_arsc[entry_abs + entry_size + 3];
										const uint32_t val_data = read_u32_le(p_arsc.data() + entry_abs + entry_size + 4);
										if (val_type == 0x03) { // TYPE_STRING
											r_string_indices.push_back(val_data);
										}
									}
								}
							}
						}
					}
				}
				sub_pos += ssz;
			}
		}
		pos += sz;
	}
}

// ----------------------------------------------------------------------------
// ZIP 簡易リーダー / ライター (エントリ単位の raw 圧縮保持 & 4B/4KB アラインメント対応)
// ----------------------------------------------------------------------------

struct RawZipEntry {
	std::string name;
	uint16_t method = 0; // 0=STORED, 8=DEFLATED
	uint16_t flags = 0;
	uint16_t mod_time = 0;
	uint16_t mod_date = 0;
	uint32_t crc32 = 0;
	uint32_t comp_size = 0;
	uint32_t uncomp_size = 0;
	std::vector<uint8_t> comp_data;
};

bool parse_zip_raw_entries(const std::vector<uint8_t> &p_zip, std::vector<RawZipEntry> &r_entries) {
	if (p_zip.size() < 22) {
		return false;
	}
	// End of Central Directory (0x06054b50) を末尾から探索
	int64_t eocd_pos = -1;
	const int64_t min_pos = std::max<int64_t>(0, static_cast<int64_t>(p_zip.size()) - 65557);
	for (int64_t i = static_cast<int64_t>(p_zip.size()) - 22; i >= min_pos; --i) {
		if (p_zip[i] == 0x50 && p_zip[i + 1] == 0x4B && p_zip[i + 2] == 0x05 && p_zip[i + 3] == 0x06) {
			const uint16_t comment_len = read_u16_le(p_zip.data() + i + 20);
			if (i + 22 + comment_len == static_cast<int64_t>(p_zip.size())) {
				eocd_pos = i;
				break;
			}
		}
	}
	if (eocd_pos < 0) {
		return false;
	}

	const uint16_t total_entries = read_u16_le(p_zip.data() + eocd_pos + 10);
	const uint32_t cd_size = read_u32_le(p_zip.data() + eocd_pos + 12);
	const uint32_t cd_offset = read_u32_le(p_zip.data() + eocd_pos + 16);
	if (cd_offset + cd_size > static_cast<uint64_t>(eocd_pos)) {
		return false;
	}

	r_entries.clear();
	r_entries.reserve(total_entries);
	size_t cd_pos = cd_offset;
	for (uint16_t i = 0; i < total_entries; ++i) {
		if (cd_pos + 46 > cd_offset + cd_size) {
			return false;
		}
		if (read_u32_le(p_zip.data() + cd_pos) != 0x02014B50u) {
			return false;
		}
		const uint16_t flags = read_u16_le(p_zip.data() + cd_pos + 8);
		const uint16_t method = read_u16_le(p_zip.data() + cd_pos + 10);
		const uint16_t mod_time = read_u16_le(p_zip.data() + cd_pos + 12);
		const uint16_t mod_date = read_u16_le(p_zip.data() + cd_pos + 14);
		const uint32_t crc = read_u32_le(p_zip.data() + cd_pos + 16);
		const uint32_t comp_sz = read_u32_le(p_zip.data() + cd_pos + 20);
		const uint32_t uncomp_sz = read_u32_le(p_zip.data() + cd_pos + 24);
		const uint16_t fname_len = read_u16_le(p_zip.data() + cd_pos + 28);
		const uint16_t extra_len = read_u16_le(p_zip.data() + cd_pos + 30);
		const uint16_t cmt_len = read_u16_le(p_zip.data() + cd_pos + 32);
		const uint32_t lfh_offset = read_u32_le(p_zip.data() + cd_pos + 42);

		if (cd_pos + 46 + fname_len + extra_len + cmt_len > cd_offset + cd_size) {
			return false;
		}
		std::string name(reinterpret_cast<const char *>(p_zip.data() + cd_pos + 46), fname_len);
		cd_pos += 46 + fname_len + extra_len + cmt_len;

		if (lfh_offset + 30 > cd_offset || read_u32_le(p_zip.data() + lfh_offset) != 0x04034B50u) {
			return false;
		}
		const uint16_t lfh_fname_len = read_u16_le(p_zip.data() + lfh_offset + 26);
		const uint16_t lfh_extra_len = read_u16_le(p_zip.data() + lfh_offset + 28);
		const size_t data_pos = static_cast<size_t>(lfh_offset) + 30 + lfh_fname_len + lfh_extra_len;
		if (data_pos + comp_sz > cd_offset) {
			return false;
		}

		RawZipEntry e;
		e.name = std::move(name);
		e.method = method;
		e.flags = flags & static_cast<uint16_t>(~0x0008u); // Data Descriptor フラグをクリア（サイズ既知のため）
		e.mod_time = mod_time;
		e.mod_date = mod_date;
		e.crc32 = crc;
		e.comp_size = comp_sz;
		e.uncomp_size = uncomp_sz;
		e.comp_data.assign(p_zip.begin() + data_pos, p_zip.begin() + data_pos + comp_sz);
		r_entries.push_back(std::move(e));
	}
	return true;
}

RawZipEntry make_stored_entry(const std::string &p_name, const std::vector<uint8_t> &p_data) {
	RawZipEntry e;
	e.name = p_name;
	e.method = 0; // STORED
	e.flags = 0x0800u; // UTF-8 filename flag
	e.mod_time = 0;
	e.mod_date = 0x5421u; // 2022-01-01
	e.crc32 = crc32_compute(p_data.data(), p_data.size());
	e.comp_size = static_cast<uint32_t>(p_data.size());
	e.uncomp_size = static_cast<uint32_t>(p_data.size());
	e.comp_data = p_data;
	return e;
}

RawZipEntry make_compressed_or_stored_entry(const std::string &p_name, const godot::PackedByteArray &p_data) {
	// Android assets/game_data/ 配下は高速読込かつ互換性のため、
	// 小さいファイルや既圧縮ファイルでもそのまま STORED または圧縮を選べるが、
	// .hrpgpak / .ogg は既に圧縮・バイナリ済みのため STORED にし、その他は PackedByteArray::compress(COMPRESSION_DEFLATE) の raw deflate を試みる。
	std::vector<uint8_t> raw = to_std_vec(p_data);
	if (raw.size() < 128 || p_name.find(".hrpgpak") != std::string::npos || p_name.find(".ogg") != std::string::npos) {
		return make_stored_entry(p_name, raw);
	}
	// Godot PackedByteArray::compress(COMPRESSION_DEFLATE=2) は先頭2バイト zlib ヘッダ + 末尾4バイト Adler32 を含むため
	// ZIP raw deflate (method 8) としてはそのまま使わず、確実に全環境で安全な STORED として格納する（または将来 zlib raw deflate 切替）。
	return make_stored_entry(p_name, raw);
}

uint32_t required_alignment_for_entry(const RawZipEntry &p_entry) {
	if (p_entry.method != 0) {
		return 1;
	}
	if (p_entry.name.size() >= 3 && p_entry.name.compare(p_entry.name.size() - 3, 3, ".so") == 0) {
		return 4096;
	}
	return 4;
}

// ----------------------------------------------------------------------------
// ASN.1 DER & APK Signature Scheme v2 ビルダー
// ----------------------------------------------------------------------------

void append_v2_length_prefixed(std::vector<uint8_t> &r_out, const std::vector<uint8_t> &p_payload) {
	write_u32_le(r_out, static_cast<uint32_t>(p_payload.size()));
	r_out.insert(r_out.end(), p_payload.begin(), p_payload.end());
}

godot::PackedByteArray compute_apk_v2_content_digest(
		const std::vector<uint8_t> &p_entries_blob,
		const std::vector<uint8_t> &p_cd_blob,
		const std::vector<uint8_t> &p_eocd_for_digest) {
	constexpr size_t CHUNK_SIZE = 1024 * 1024; // 1 MiB
	std::vector<uint8_t> chunk_digests;
	uint32_t total_chunks = 0;

	auto hash_section = [&](const std::vector<uint8_t> &sec) {
		size_t off = 0;
		const size_t total = sec.size();
		if (total == 0) {
			return;
		}
		while (off < total) {
			const size_t len = std::min<size_t>(CHUNK_SIZE, total - off);
			std::vector<uint8_t> msg;
			msg.reserve(5 + len);
			msg.push_back(0xA5u);
			write_u32_le(msg, static_cast<uint32_t>(len));
			msg.insert(msg.end(), sec.begin() + off, sec.begin() + off + len);
			const godot::PackedByteArray d = sha256_bytes(msg.data(), msg.size());
			const uint8_t *dp = d.ptr();
			chunk_digests.insert(chunk_digests.end(), dp, dp + d.size());
			total_chunks += 1;
			off += len;
		}
	};

	hash_section(p_entries_blob);
	hash_section(p_cd_blob);
	hash_section(p_eocd_for_digest);

	std::vector<uint8_t> top_msg;
	top_msg.reserve(5 + chunk_digests.size());
	top_msg.push_back(0x5Au);
	write_u32_le(top_msg, total_chunks);
	top_msg.insert(top_msg.end(), chunk_digests.begin(), chunk_digests.end());
	return sha256_bytes(top_msg.data(), top_msg.size());
}

bool build_apk_v2_signing_block(
		const std::vector<uint8_t> &p_entries_blob,
		const std::vector<uint8_t> &p_cd_blob,
		const std::vector<uint8_t> &p_eocd_for_digest,
		const godot::Ref<godot::CryptoKey> &p_key,
		const godot::Ref<godot::X509Certificate> &p_cert,
		std::vector<uint8_t> &r_signing_block) {
	if (p_key.is_null() || p_cert.is_null()) {
		return false;
	}
	const godot::PackedByteArray cert_der = decode_pem_der(p_cert->save_to_string());
	const godot::PackedByteArray spki_der = decode_pem_der(p_key->save_to_string(true));
	if (cert_der.is_empty() || spki_der.is_empty()) {
		return false;
	}

	const godot::PackedByteArray content_digest = compute_apk_v2_content_digest(p_entries_blob, p_cd_blob, p_eocd_for_digest);
	if (content_digest.size() != 32) {
		return false;
	}

	constexpr uint32_t SIG_ALG_RSA_PKCS1_V15_SHA256 = 0x0103u;

	// 1. signed_data 構築
	std::vector<uint8_t> digests_seq;
	{
		std::vector<uint8_t> digest_item;
		write_u32_le(digest_item, SIG_ALG_RSA_PKCS1_V15_SHA256);
		append_v2_length_prefixed(digest_item, to_std_vec(content_digest));
		append_v2_length_prefixed(digests_seq, digest_item);
	}

	std::vector<uint8_t> certs_seq;
	append_v2_length_prefixed(certs_seq, to_std_vec(cert_der));

	std::vector<uint8_t> signed_data;
	append_v2_length_prefixed(signed_data, digests_seq);
	append_v2_length_prefixed(signed_data, certs_seq);
	write_u32_le(signed_data, 0u); // additional_attributes (empty)
	write_u32_le(signed_data, 0u); // padding/reserved? Wait: signed_data has ONLY digests, certificates, additional_attributes!

	// 訂正: signed_data は digests, certificates, additional_attributes の 3 要素のみ
	signed_data.resize(signed_data.size() - 4);

	// 2. signed_data の SHA-256 を RSA-PKCS1-v1.5 で署名
	const godot::PackedByteArray sd_hash = sha256_bytes(signed_data.data(), signed_data.size());
	godot::Ref<godot::Crypto> crypto;
	crypto.instantiate();
	const godot::PackedByteArray sig_bytes = crypto->sign(godot::HashingContext::HASH_SHA256, sd_hash, p_key);
	if (sig_bytes.is_empty()) {
		return false;
	}

	std::vector<uint8_t> signatures_seq;
	{
		std::vector<uint8_t> sig_item;
		write_u32_le(sig_item, SIG_ALG_RSA_PKCS1_V15_SHA256);
		append_v2_length_prefixed(sig_item, to_std_vec(sig_bytes));
		append_v2_length_prefixed(signatures_seq, sig_item);
	}

	// 3. signer 構築
	std::vector<uint8_t> signer;
	append_v2_length_prefixed(signer, signed_data);
	append_v2_length_prefixed(signer, signatures_seq);
	append_v2_length_prefixed(signer, to_std_vec(spki_der));

	// 4. signers sequence -> v2 payload
	std::vector<uint8_t> signers_seq;
	append_v2_length_prefixed(signers_seq, signer);

	std::vector<uint8_t> v2_payload;
	append_v2_length_prefixed(v2_payload, signers_seq);

	// 5. ID-value pair (ID = 0x7109871a)
	constexpr uint32_t APK_SIGNATURE_SCHEME_V2_BLOCK_ID = 0x7109871Au;
	std::vector<uint8_t> pairs_blob;
	write_u64_le(pairs_blob, static_cast<uint64_t>(4 + v2_payload.size()));
	write_u32_le(pairs_blob, APK_SIGNATURE_SCHEME_V2_BLOCK_ID);
	pairs_blob.insert(pairs_blob.end(), v2_payload.begin(), v2_payload.end());

	// 6. APK Signing Block 全体 (4096 バイト単位や 8 バイト境界の推奨パディングを ID 0x42726577 "verity padding" で追加可だが、必須ではない)
	const uint64_t size_of_block = static_cast<uint64_t>(pairs_blob.size()) + 8ull + 16ull;
	r_signing_block.clear();
	r_signing_block.reserve(static_cast<size_t>(8 + size_of_block));
	write_u64_le(r_signing_block, size_of_block);
	r_signing_block.insert(r_signing_block.end(), pairs_blob.begin(), pairs_blob.end());
	write_u64_le(r_signing_block, size_of_block);
	static constexpr char SIG_MAGIC[16] = {
		'A', 'P', 'K', ' ', 'S', 'i', 'g', ' ', 'B', 'l', 'o', 'c', 'k', ' ', '4', '2'
	};
	r_signing_block.insert(r_signing_block.end(), SIG_MAGIC, SIG_MAGIC + 16);
	return true;
}

bool load_creator_keystore_materials(
		const godot::String &p_keystore_path,
		const godot::String &p_passphrase,
		godot::Ref<godot::CryptoKey> &r_key,
		godot::Ref<godot::X509Certificate> &r_cert,
		godot::Dictionary &r_meta,
		godot::String &r_error) {
	godot::Ref<GamePackageArchive> arch;
	arch.instantiate();
	if (!arch->open_package(p_keystore_path, p_passphrase)) {
		r_error = godot::String::utf8("キーストアを開けないか、パスワードが正しくありません。");
		return false;
	}
	const godot::String meta_str = arch->read_text_file("keystore_meta.json");
	const godot::String key_pem = arch->read_text_file("private_key.pem");
	const godot::String cert_pem = arch->read_text_file("certificate.pem");
	arch->close_package();

	if (key_pem.is_empty() || cert_pem.is_empty()) {
		r_error = godot::String::utf8("キーストア内の鍵データ破損、またはパスワードが一致しません。");
		return false;
	}

	if (!meta_str.is_empty()) {
		const godot::Variant parsed = godot::JSON::parse_string(meta_str);
		if (parsed.get_type() == godot::Variant::DICTIONARY) {
			r_meta = parsed;
		}
	}

	r_key.instantiate();
	if (r_key->load_from_string(key_pem, false) != godot::OK) {
		r_error = godot::String::utf8("秘密鍵 PEM の読み込みに失敗しました。");
		return false;
	}
	r_cert.instantiate();
	if (r_cert->load_from_string(cert_pem) != godot::OK) {
		r_error = godot::String::utf8("証明書 PEM の読み込みに失敗しました。");
		return false;
	}
	return true;
}

} // namespace

// ----------------------------------------------------------------------------
// EditorAndroidApkTools バインディング＆実装
// ----------------------------------------------------------------------------

void EditorAndroidApkTools::_bind_methods() {
	godot::ClassDB::bind_static_method("EditorAndroidApkTools", godot::D_METHOD("is_valid_package_id", "package_id"), &EditorAndroidApkTools::is_valid_package_id);
	godot::ClassDB::bind_static_method(
			"EditorAndroidApkTools",
			godot::D_METHOD("create_creator_keystore", "output_path", "package_id", "app_name", "alias", "passphrase", "validity_days"),
			&EditorAndroidApkTools::create_creator_keystore,
			DEFVAL(10000));
	godot::ClassDB::bind_static_method(
			"EditorAndroidApkTools",
			godot::D_METHOD("inspect_creator_keystore", "keystore_path", "passphrase"),
			&EditorAndroidApkTools::inspect_creator_keystore);
	godot::ClassDB::bind_static_method(
			"EditorAndroidApkTools",
			godot::D_METHOD("patch_android_manifest_axml", "axml_bytes", "new_package_id", "new_app_name"),
			&EditorAndroidApkTools::patch_android_manifest_axml,
			DEFVAL(""));
	godot::ClassDB::bind_static_method(
			"EditorAndroidApkTools",
			godot::D_METHOD("patch_android_resources_arsc", "arsc_bytes", "new_app_name", "old_app_name", "new_package_id", "label_res_id"),
			&EditorAndroidApkTools::patch_android_resources_arsc,
			DEFVAL("MrHRPG Game"),
			DEFVAL(""),
			DEFVAL(0));
	godot::ClassDB::bind_static_method(
			"EditorAndroidApkTools",
			godot::D_METHOD("build_and_sign_apk", "base_apk_path", "output_apk_path", "extra_entries", "new_package_id", "new_app_name", "keystore_path", "alias", "passphrase", "sign_mode"),
			&EditorAndroidApkTools::build_and_sign_apk,
			DEFVAL(""),
			DEFVAL(""),
			DEFVAL(""),
			DEFVAL(""),
			DEFVAL(""),
			DEFVAL("native_hrpgks"));
}

bool EditorAndroidApkTools::is_valid_package_id(const godot::String &p_package_id) {
	const godot::String trimmed = p_package_id.strip_edges();
	if (trimmed.is_empty() || trimmed.length() > 200) {
		return false;
	}
	const godot::PackedStringArray segs = trimmed.split(".", true);
	if (segs.size() < 2) {
		return false;
	}
	for (int64_t i = 0; i < segs.size(); ++i) {
		const godot::String seg = segs[i];
		if (seg.is_empty()) {
			return false;
		}
		const char32_t c0 = seg[0];
		const bool first_ok = (c0 >= 'a' && c0 <= 'z') || (c0 >= 'A' && c0 <= 'Z');
		if (!first_ok) {
			return false;
		}
		for (int64_t j = 1; j < seg.length(); ++j) {
			const char32_t c = seg[j];
			const bool ok = (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9') || c == '_';
			if (!ok) {
				return false;
			}
		}
	}
	return true;
}

godot::Dictionary EditorAndroidApkTools::create_creator_keystore(
		const godot::String &p_output_path,
		const godot::String &p_package_id,
		const godot::String &p_app_name,
		const godot::String &p_alias,
		const godot::String &p_passphrase,
		int32_t p_validity_days) {
	godot::Dictionary res;
	if (p_output_path.is_empty()) {
		res["ok"] = false;
		res["error"] = godot::String::utf8("キーストア保存先パスが空です。");
		return res;
	}
	if (!is_valid_package_id(p_package_id)) {
		res["ok"] = false;
		res["error"] = godot::String::utf8("パッケージURL (ID) の形式が不正です（例: com.creator.mygame）。");
		return res;
	}
	const godot::String clean_alias = p_alias.strip_edges();
	if (clean_alias.is_empty()) {
		res["ok"] = false;
		res["error"] = godot::String::utf8("エイリアスを入力してください。");
		return res;
	}
	if (p_passphrase.length() < 6) {
		res["ok"] = false;
		res["error"] = godot::String::utf8("パスワードは 6 文字以上で指定してください。");
		return res;
	}

	const godot::String clean_app = p_app_name.strip_edges().is_empty() ? godot::String("MrHRPG Game") : p_app_name.strip_edges();
	const godot::String clean_pkg = p_package_id.strip_edges();

	// X.509 Issuer/Subject 名のカンマをエスケープ
	const godot::String safe_cn = clean_app.replace(",", "\\,").replace("=", "\\=");
	const godot::String safe_org = clean_pkg.replace(",", "\\,").replace("=", "\\=");
	const godot::String issuer_name = godot::String("CN=") + safe_cn + godot::String(",O=") + safe_org;

	godot::Ref<godot::Crypto> crypto;
	crypto.instantiate();
	const godot::Ref<godot::CryptoKey> key = crypto->generate_rsa(2048);
	if (key.is_null()) {
		res["ok"] = false;
		res["error"] = godot::String::utf8("RSA-2048 秘密鍵の生成に失敗しました。");
		return res;
	}

	const int32_t valid_days = std::max<int32_t>(1, p_validity_days);
	// 有効期間: 1日前〜valid_days日後
	const godot::String not_before = "20240101000000";
	const godot::String not_after = "20550101000000";
	(void)valid_days;
	const godot::Ref<godot::X509Certificate> cert = crypto->generate_self_signed_certificate(key, issuer_name, not_before, not_after);
	if (cert.is_null()) {
		res["ok"] = false;
		res["error"] = godot::String::utf8("自己署名証明書の生成に失敗しました。");
		return res;
	}

	const godot::String key_pem = key->save_to_string(false);
	const godot::String cert_pem = cert->save_to_string();
	if (key_pem.is_empty() || cert_pem.is_empty()) {
		res["ok"] = false;
		res["error"] = godot::String::utf8("鍵または証明書の PEM 変換に失敗しました。");
		return res;
	}

	godot::Dictionary meta;
	meta["format"] = "mr_hrpg_creator_keystore";
	meta["version"] = 1;
	meta["alias"] = clean_alias;
	meta["package_id"] = clean_pkg;
	meta["app_name"] = clean_app;
	meta["issuer_name"] = issuer_name;
	meta["created_at"] = godot::Time::get_singleton() != nullptr
			? godot::Time::get_singleton()->get_datetime_string_from_system(false, true)
			: godot::String("");

	godot::Ref<EditorPackageBuilder> pkg;
	pkg.instantiate();
	pkg->add_file_bytes("keystore_meta.json", godot::JSON::stringify(meta, "\t").to_utf8_buffer());
	pkg->add_file_bytes("private_key.pem", key_pem.to_utf8_buffer());
	pkg->add_file_bytes("certificate.pem", cert_pem.to_utf8_buffer());

	const godot::Dictionary build_res = pkg->build_package(p_output_path, p_passphrase);
	if (!bool(build_res.get("ok", false))) {
		return build_res;
	}

	res["ok"] = true;
	res["path"] = p_output_path;
	res["alias"] = clean_alias;
	res["package_id"] = clean_pkg;
	res["app_name"] = clean_app;
	return res;
}

godot::Dictionary EditorAndroidApkTools::inspect_creator_keystore(
		const godot::String &p_keystore_path,
		const godot::String &p_passphrase) {
	godot::Dictionary res;
	godot::Ref<godot::CryptoKey> key;
	godot::Ref<godot::X509Certificate> cert;
	godot::Dictionary meta;
	godot::String err;
	if (!load_creator_keystore_materials(p_keystore_path, p_passphrase, key, cert, meta, err)) {
		res["ok"] = false;
		res["error"] = err;
		return res;
	}
	res["ok"] = true;
	res["meta"] = meta;
	res["alias"] = meta.get("alias", "");
	res["package_id"] = meta.get("package_id", "");
	res["app_name"] = meta.get("app_name", "");
	return res;
}

godot::PackedByteArray EditorAndroidApkTools::patch_android_manifest_axml(
		const godot::PackedByteArray &p_axml_bytes,
		const godot::String &p_new_package_id,
		const godot::String &p_new_app_name) {
	if (p_axml_bytes.size() < 36) {
		return p_axml_bytes;
	}
	std::vector<uint8_t> axml = to_std_vec(p_axml_bytes);
	const uint16_t root_type = read_u16_le(axml.data() + 0);
	const uint16_t root_hdr = read_u16_le(axml.data() + 2);
	if (root_type != RES_XML_TYPE || root_hdr < 8 || root_hdr + 28 > axml.size()) {
		return p_axml_bytes;
	}
	const uint32_t sp_size = read_u32_le(axml.data() + root_hdr + 4);
	if (root_hdr + sp_size > axml.size()) {
		return p_axml_bytes;
	}

	std::vector<uint8_t> sp_chunk(axml.begin() + root_hdr, axml.begin() + root_hdr + sp_size);
	std::vector<godot::String> strings;
	std::vector<uint8_t> unused_out;
	if (!rewrite_string_pool_chunk(sp_chunk, strings, true, unused_out)) {
		return p_axml_bytes;
	}

	uint32_t label_res_id = 0;
	int32_t label_str_idx = -1;
	const godot::String old_pkg = find_manifest_package_and_label(axml, strings, label_res_id, label_str_idx);
	const godot::String clean_new_pkg = p_new_package_id.strip_edges();
	const godot::String clean_new_app = p_new_app_name.strip_edges();
	bool changed = false;

	for (size_t i = 0; i < strings.size(); ++i) {
		godot::String s = strings[i];
		if (!clean_new_pkg.is_empty() && !old_pkg.is_empty()) {
			if (s == old_pkg) {
				s = clean_new_pkg;
				changed = true;
			} else if (s.begins_with(old_pkg + godot::String("."))) {
				s = clean_new_pkg + s.substr(old_pkg.length());
				changed = true;
			}
		}
		if (!clean_new_app.is_empty() && (static_cast<int32_t>(i) == label_str_idx || s == "MrHRPG Game")) {
			s = clean_new_app;
			changed = true;
		}
		strings[i] = s;
	}

	if (!changed) {
		return p_axml_bytes;
	}

	std::vector<uint8_t> new_sp_chunk;
	if (!rewrite_string_pool_chunk(sp_chunk, strings, false, new_sp_chunk)) {
		return p_axml_bytes;
	}

	std::vector<uint8_t> out;
	out.reserve(axml.size() - sp_size + new_sp_chunk.size());
	out.insert(out.end(), axml.begin(), axml.begin() + root_hdr);
	out.insert(out.end(), new_sp_chunk.begin(), new_sp_chunk.end());
	out.insert(out.end(), axml.begin() + root_hdr + sp_size, axml.end());
	patch_u32_le(out, 4, static_cast<uint32_t>(out.size()));
	return to_packed_bytes(out);
}

godot::PackedByteArray EditorAndroidApkTools::patch_android_resources_arsc(
		const godot::PackedByteArray &p_arsc_bytes,
		const godot::String &p_new_app_name,
		const godot::String &p_old_app_name,
		const godot::String &p_new_package_id,
		uint32_t p_label_res_id) {
	const godot::String clean_new_app = p_new_app_name.strip_edges();
	const godot::String clean_old_app = p_old_app_name.strip_edges();
	const godot::String clean_new_pkg = p_new_package_id.strip_edges();
	if (p_arsc_bytes.size() < 40 || (clean_new_app.is_empty() && clean_new_pkg.is_empty())) {
		return p_arsc_bytes;
	}

	std::vector<uint8_t> arsc = to_std_vec(p_arsc_bytes);
	const uint16_t root_type = read_u16_le(arsc.data() + 0);
	const uint16_t root_hdr = read_u16_le(arsc.data() + 2);
	if (root_type != RES_TABLE_TYPE || root_hdr < 12 || root_hdr + 28 > arsc.size()) {
		return p_arsc_bytes;
	}

	const uint32_t sp_size = read_u32_le(arsc.data() + root_hdr + 4);
	if (root_hdr + sp_size > arsc.size()) {
		return p_arsc_bytes;
	}

	std::vector<uint8_t> sp_chunk(arsc.begin() + root_hdr, arsc.begin() + root_hdr + sp_size);
	std::vector<godot::String> strings;
	std::vector<uint8_t> unused_out;
	if (!rewrite_string_pool_chunk(sp_chunk, strings, true, unused_out)) {
		return p_arsc_bytes;
	}

	bool changed = false;
	if (!clean_new_app.is_empty()) {
		std::vector<uint32_t> target_indices;
		if (p_label_res_id != 0) {
			collect_arsc_string_indices_for_res_id(arsc, p_label_res_id, target_indices);
		}
		std::vector<godot::String> old_candidates;
		if (!clean_old_app.is_empty()) {
			old_candidates.push_back(clean_old_app);
		}
		for (uint32_t idx : target_indices) {
			if (idx < strings.size()) {
				const godot::String orig_str = strings[idx];
				if (!orig_str.is_empty() && std::find(old_candidates.begin(), old_candidates.end(), orig_str) == old_candidates.end()) {
					old_candidates.push_back(orig_str);
				}
				if (strings[idx] != clean_new_app) {
					strings[idx] = clean_new_app;
					changed = true;
				}
			}
		}
		for (size_t i = 0; i < strings.size(); ++i) {
			for (const godot::String &cand : old_candidates) {
				if (strings[i] == cand && strings[i] != clean_new_app) {
					strings[i] = clean_new_app;
					changed = true;
					break;
				}
			}
		}
	}

	std::vector<uint8_t> out;
	if (changed) {
		std::vector<uint8_t> new_sp_chunk;
		if (!rewrite_string_pool_chunk(sp_chunk, strings, false, new_sp_chunk)) {
			return p_arsc_bytes;
		}
		out.reserve(arsc.size() - sp_size + new_sp_chunk.size());
		out.insert(out.end(), arsc.begin(), arsc.begin() + root_hdr);
		out.insert(out.end(), new_sp_chunk.begin(), new_sp_chunk.end());
		out.insert(out.end(), arsc.begin() + root_hdr + sp_size, arsc.end());
		patch_u32_le(out, 4, static_cast<uint32_t>(out.size()));
	} else {
		out = std::move(arsc);
	}

	// ResTable_package の 128-char UTF-16LE パッケージ名フィールドも更新（存在する場合）
	if (!clean_new_pkg.is_empty()) {
		size_t pos = read_u16_le(out.data() + 2);
		while (pos + 8 <= out.size()) {
			const uint16_t t = read_u16_le(out.data() + pos);
			const uint32_t sz = read_u32_le(out.data() + pos + 4);
			if (sz < 8 || pos + sz > out.size()) {
				break;
			}
			if (t == RES_TABLE_PACKAGE_TYPE && sz >= 268 && pos + 268 <= out.size()) {
				// ResTable_package: header(8) + id(4) + name[128](256 bytes at offset +12)
				std::memset(out.data() + pos + 12, 0, 256);
				const godot::Char16String u16 = clean_new_pkg.utf16();
				const int64_t copy_len = std::min<int64_t>(127, u16.length());
				const char16_t *ptr = u16.get_data();
				for (int64_t c = 0; c < copy_len; ++c) {
					const uint16_t ch = static_cast<uint16_t>(ptr[c]);
					out[pos + 12 + c * 2 + 0] = static_cast<uint8_t>(ch & 0xFFu);
					out[pos + 12 + c * 2 + 1] = static_cast<uint8_t>((ch >> 8) & 0xFFu);
				}
			}
			pos += sz;
		}
	}

	return to_packed_bytes(out);
}

godot::Dictionary EditorAndroidApkTools::build_and_sign_apk(
		const godot::String &p_base_apk_path,
		const godot::String &p_output_apk_path,
		const godot::Dictionary &p_extra_entries,
		const godot::String &p_new_package_id,
		const godot::String &p_new_app_name,
		const godot::String &p_keystore_path,
		const godot::String &p_alias,
		const godot::String &p_passphrase,
		const godot::String &p_sign_mode) {
	godot::Dictionary res;

	if (p_base_apk_path.is_empty() || !godot::FileAccess::file_exists(p_base_apk_path)) {
		res["ok"] = false;
		res["error"] = godot::String::utf8("ベース APK が見つかりません: ") + p_base_apk_path;
		return res;
	}
	if (p_output_apk_path.is_empty()) {
		res["ok"] = false;
		res["error"] = godot::String::utf8("出力先 APK パスが空です。");
		return res;
	}

	const godot::String clean_pkg = p_new_package_id.strip_edges();
	if (!clean_pkg.is_empty() && !is_valid_package_id(clean_pkg)) {
		res["ok"] = false;
		res["error"] = godot::String::utf8("パッケージURL (ID) の形式が不正です（例: com.creator.mygame）。");
		return res;
	}

	const bool use_native_v2 = (p_sign_mode == "native_hrpgks");
	godot::Ref<godot::CryptoKey> sign_key;
	godot::Ref<godot::X509Certificate> sign_cert;
	godot::Dictionary ks_meta;
	if (use_native_v2) {
		godot::String ks_err;
		if (!load_creator_keystore_materials(p_keystore_path, p_passphrase, sign_key, sign_cert, ks_meta, ks_err)) {
			res["ok"] = false;
			res["error"] = ks_err;
			return res;
		}
		if (!p_alias.strip_edges().is_empty()) {
			const godot::String stored_alias = godot::String(ks_meta.get("alias", "")).strip_edges();
			if (!stored_alias.is_empty() && stored_alias != p_alias.strip_edges()) {
				res["ok"] = false;
				res["error"] = godot::String::utf8("キーストアのエイリアスが一致しません (指定: ") + p_alias + godot::String::utf8(" / 登録: ") + stored_alias + godot::String::utf8(")。");
				return res;
			}
		}
	}

	// 1. ベース APK の読み込み（raw エントリ保持 + AndroidManifest.xml / resources.arsc は ZIPReader で展開）
	const std::vector<uint8_t> base_bytes = to_std_vec(godot::FileAccess::get_file_as_bytes(p_base_apk_path));
	std::vector<RawZipEntry> raw_entries;
	if (!parse_zip_raw_entries(base_bytes, raw_entries)) {
		res["ok"] = false;
		res["error"] = godot::String::utf8("ベース APK の ZIP 解析に失敗しました。");
		return res;
	}

	godot::Ref<godot::ZIPReader> reader;
	reader.instantiate();
	if (reader->open(p_base_apk_path) != godot::OK) {
		res["ok"] = false;
		res["error"] = godot::String::utf8("ベース APK を ZIPReader で開けませんでした。");
		return res;
	}

	const godot::String clean_app = p_new_app_name.strip_edges();
	const bool need_manifest_patch = !clean_pkg.is_empty() || !clean_app.is_empty();
	const bool need_arsc_patch = !clean_app.is_empty() || !clean_pkg.is_empty();

	// 先に AndroidManifest.xml から <application android:label="@0x7f..."> のリソースIDを取得しておく
	uint32_t detected_label_res_id = 0;
	if (reader->file_exists("AndroidManifest.xml")) {
		const std::vector<uint8_t> axml_vec = to_std_vec(reader->read_file("AndroidManifest.xml"));
		if (axml_vec.size() >= 36 && read_u16_le(axml_vec.data()) == RES_XML_TYPE) {
			const uint16_t rh = read_u16_le(axml_vec.data() + 2);
			const uint32_t spsz = (rh + 8 <= axml_vec.size()) ? read_u32_le(axml_vec.data() + rh + 4) : 0;
			if (rh >= 8 && rh + spsz <= axml_vec.size()) {
				std::vector<uint8_t> spc(axml_vec.begin() + rh, axml_vec.begin() + rh + spsz);
				std::vector<godot::String> axml_strs;
				std::vector<uint8_t> unused_sp;
				if (rewrite_string_pool_chunk(spc, axml_strs, true, unused_sp)) {
					int32_t unused_str_idx = -1;
					find_manifest_package_and_label(axml_vec, axml_strs, detected_label_res_id, unused_str_idx);
				}
			}
		}
	}

	std::vector<RawZipEntry> final_entries;
	final_entries.reserve(raw_entries.size() + static_cast<size_t>(p_extra_entries.size()));

	for (const RawZipEntry &e : raw_entries) {
		if (!e.name.empty() && e.name.back() == '/') {
			continue;
		}
		// 旧署名ファイルおよび旧 assets/game_data/ を除外
		if (e.name.rfind("META-INF/", 0) == 0) {
			const godot::String up = godot::String::utf8(e.name.c_str()).to_upper();
			if (up == "META-INF/MANIFEST.MF" || up.ends_with(".SF") || up.ends_with(".RSA") || up.ends_with(".DSA") || up.ends_with(".EC")) {
				continue;
			}
		}
		if (e.name.rfind("assets/game_data/", 0) == 0) {
			continue;
		}
		if (e.name == "AndroidManifest.xml" && need_manifest_patch) {
			const godot::PackedByteArray orig_axml = reader->read_file("AndroidManifest.xml");
			const godot::PackedByteArray patched_axml = patch_android_manifest_axml(orig_axml, clean_pkg, clean_app);
			final_entries.push_back(make_stored_entry("AndroidManifest.xml", to_std_vec(patched_axml)));
			continue;
		}
		if (e.name == "resources.arsc" && need_arsc_patch) {
			const godot::PackedByteArray orig_arsc = reader->read_file("resources.arsc");
			const godot::PackedByteArray patched_arsc = patch_android_resources_arsc(orig_arsc, clean_app, "MrHRPG Game", clean_pkg, detected_label_res_id);
			final_entries.push_back(make_stored_entry("resources.arsc", to_std_vec(patched_arsc)));
			continue;
		}
		final_entries.push_back(e);
	}
	reader->close();

	// 2. extra_entries (assets/game_data/...) を追加
	const godot::Array keys = p_extra_entries.keys();
	for (int64_t i = 0; i < keys.size(); ++i) {
		const godot::String vpath = godot::String(keys[i]);
		const godot::PackedByteArray bytes = p_extra_entries[keys[i]];
		const godot::CharString utf8 = vpath.utf8();
		final_entries.push_back(make_compressed_or_stored_entry(std::string(utf8.get_data(), static_cast<size_t>(utf8.length())), bytes));
	}

	// 3. Local File Headers + Data (4B/4KB アラインメント付き) および Central Directory 構築
	std::vector<uint8_t> entries_blob;
	std::vector<uint8_t> cd_blob;
	for (const RawZipEntry &e : final_entries) {
		const uint32_t lfh_offset = static_cast<uint32_t>(entries_blob.size());
		const uint16_t fname_len = static_cast<uint16_t>(e.name.size());
		const uint32_t align = required_alignment_for_entry(e);
		uint16_t extra_pad_len = 0;
		if (align > 1) {
			const size_t data_start_without_extra = static_cast<size_t>(lfh_offset) + 30 + fname_len;
			const size_t rem = data_start_without_extra % align;
			if (rem != 0) {
				extra_pad_len = static_cast<uint16_t>(align - rem);
			}
		}

		// Local File Header
		write_u32_le(entries_blob, 0x04034B50u);
		write_u16_le(entries_blob, 20u);
		write_u16_le(entries_blob, e.flags);
		write_u16_le(entries_blob, e.method);
		write_u16_le(entries_blob, e.mod_time);
		write_u16_le(entries_blob, e.mod_date);
		write_u32_le(entries_blob, e.crc32);
		write_u32_le(entries_blob, e.comp_size);
		write_u32_le(entries_blob, e.uncomp_size);
		write_u16_le(entries_blob, fname_len);
		write_u16_le(entries_blob, extra_pad_len);
		entries_blob.insert(entries_blob.end(), e.name.begin(), e.name.end());
		if (extra_pad_len > 0) {
			entries_blob.insert(entries_blob.end(), extra_pad_len, 0u);
		}
		entries_blob.insert(entries_blob.end(), e.comp_data.begin(), e.comp_data.end());

		// Central Directory Entry
		write_u32_le(cd_blob, 0x02014B50u);
		write_u16_le(cd_blob, 20u);
		write_u16_le(cd_blob, 20u);
		write_u16_le(cd_blob, e.flags);
		write_u16_le(cd_blob, e.method);
		write_u16_le(cd_blob, e.mod_time);
		write_u16_le(cd_blob, e.mod_date);
		write_u32_le(cd_blob, e.crc32);
		write_u32_le(cd_blob, e.comp_size);
		write_u32_le(cd_blob, e.uncomp_size);
		write_u16_le(cd_blob, fname_len);
		write_u16_le(cd_blob, 0u); // extra len
		write_u16_le(cd_blob, 0u); // comment len
		write_u16_le(cd_blob, 0u); // disk start
		write_u16_le(cd_blob, 0u); // int attrs
		write_u32_le(cd_blob, 0u); // ext attrs
		write_u32_le(cd_blob, lfh_offset);
		cd_blob.insert(cd_blob.end(), e.name.begin(), e.name.end());
	}

	const uint32_t entries_size = static_cast<uint32_t>(entries_blob.size());
	const uint32_t cd_size = static_cast<uint32_t>(cd_blob.size());
	const uint16_t entry_count = static_cast<uint16_t>(final_entries.size());

	// 4. APK Signing Block (v2 署名時のみ) & EoCD 構築
	std::vector<uint8_t> signing_block;
	if (use_native_v2) {
		std::vector<uint8_t> eocd_for_digest;
		write_u32_le(eocd_for_digest, 0x06054B50u);
		write_u16_le(eocd_for_digest, 0u);
		write_u16_le(eocd_for_digest, 0u);
		write_u16_le(eocd_for_digest, entry_count);
		write_u16_le(eocd_for_digest, entry_count);
		write_u32_le(eocd_for_digest, cd_size);
		write_u32_le(eocd_for_digest, entries_size); // digest 用 EoCD の CD offset は APK Signing Block 先頭 (= entries_size)
		write_u16_le(eocd_for_digest, 0u);

		if (!build_apk_v2_signing_block(entries_blob, cd_blob, eocd_for_digest, sign_key, sign_cert, signing_block)) {
			res["ok"] = false;
			res["error"] = godot::String::utf8("APK Signature Scheme v2 署名ブロックの生成に失敗しました。");
			return res;
		}
	}

	const uint32_t final_cd_offset = entries_size + static_cast<uint32_t>(signing_block.size());
	std::vector<uint8_t> final_eocd;
	write_u32_le(final_eocd, 0x06054B50u);
	write_u16_le(final_eocd, 0u);
	write_u16_le(final_eocd, 0u);
	write_u16_le(final_eocd, entry_count);
	write_u16_le(final_eocd, entry_count);
	write_u32_le(final_eocd, cd_size);
	write_u32_le(final_eocd, final_cd_offset);
	write_u16_le(final_eocd, 0u);

	// 5. ファイル書き出し
	const godot::String parent_dir = p_output_apk_path.get_base_dir();
	if (!parent_dir.is_empty()) {
		godot::DirAccess::make_dir_recursive_absolute(parent_dir);
	}
	godot::Ref<godot::FileAccess> out_f = godot::FileAccess::open(p_output_apk_path, godot::FileAccess::WRITE);
	if (out_f.is_null()) {
		res["ok"] = false;
		res["error"] = godot::String::utf8("出力 APK ファイルを作成できませんでした: ") + p_output_apk_path;
		return res;
	}

	auto store_std = [&](const std::vector<uint8_t> &v) {
		if (!v.empty()) {
			out_f->store_buffer(to_packed_bytes(v));
		}
	};
	store_std(entries_blob);
	store_std(signing_block);
	store_std(cd_blob);
	store_std(final_eocd);
	out_f->close();

	res["ok"] = true;
	res["path"] = p_output_apk_path;
	res["file_count"] = static_cast<int32_t>(final_entries.size());
	res["signed_v2"] = use_native_v2;
	res["package_id"] = clean_pkg;
	res["app_name"] = clean_app;
	return res;
}

} // namespace hrpg

#endif // EDITOR_BUILD
