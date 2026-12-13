#include "game_package_archive.h"

#include <algorithm>
#include <cstring>
#include <unordered_set>

#include <godot_cpp/classes/dir_access.hpp>
#include <godot_cpp/classes/file_access.hpp>
#include <godot_cpp/classes/json.hpp>
#include <godot_cpp/classes/resource_saver.hpp>
#include <godot_cpp/classes/time.hpp>

namespace hrpg {

namespace {

constexpr char MAGIC_BYTES[8] = { 'H', 'R', 'P', 'G', 'P', 'A', 'K', '1' };
constexpr uint32_t HEADER_SIZE = 8 + 4 + 4 + 12 + 8 + 8; // magic + ver + flags + nonce + index_offset + index_size
constexpr const char *DEFAULT_PACKAGE_KEY_MATERIAL = "MrHRPGSystem::GamePackageArchive::v1::DefaultKey";

inline uint32_t rotl32(uint32_t p_v, int p_bits) {
	return (p_v << p_bits) | (p_v >> (32 - p_bits));
}

inline uint32_t read_u32_le(const uint8_t *p_ptr) {
	return static_cast<uint32_t>(p_ptr[0])
			| (static_cast<uint32_t>(p_ptr[1]) << 8)
			| (static_cast<uint32_t>(p_ptr[2]) << 16)
			| (static_cast<uint32_t>(p_ptr[3]) << 24);
}

inline uint64_t read_u64_le(const uint8_t *p_ptr) {
	return static_cast<uint64_t>(read_u32_le(p_ptr))
			| (static_cast<uint64_t>(read_u32_le(p_ptr + 4)) << 32);
}

inline void write_u32_le(std::vector<uint8_t> &p_out, uint32_t p_v) {
	p_out.push_back(static_cast<uint8_t>(p_v & 0xFFu));
	p_out.push_back(static_cast<uint8_t>((p_v >> 8) & 0xFFu));
	p_out.push_back(static_cast<uint8_t>((p_v >> 16) & 0xFFu));
	p_out.push_back(static_cast<uint8_t>((p_v >> 24) & 0xFFu));
}

inline void write_u64_le(std::vector<uint8_t> &p_out, uint64_t p_v) {
	write_u32_le(p_out, static_cast<uint32_t>(p_v & 0xFFFFFFFFull));
	write_u32_le(p_out, static_cast<uint32_t>((p_v >> 32) & 0xFFFFFFFFull));
}

inline void chacha20_quarter_round(uint32_t &a, uint32_t &b, uint32_t &c, uint32_t &d) {
	a += b; d ^= a; d = rotl32(d, 16);
	c += d; b ^= c; b = rotl32(b, 12);
	a += b; d ^= a; d = rotl32(d, 8);
	c += d; b ^= c; b = rotl32(b, 7);
}

void chacha20_block(const uint8_t p_key[32], uint32_t p_counter, const uint8_t p_nonce[12], uint8_t r_out[64]) {
	uint32_t state[16];
	state[0] = 0x61707865u;
	state[1] = 0x3320646eu;
	state[2] = 0x79622d32u;
	state[3] = 0x6b206574u;
	for (int i = 0; i < 8; ++i) {
		state[4 + i] = read_u32_le(p_key + i * 4);
	}
	state[12] = p_counter;
	state[13] = read_u32_le(p_nonce + 0);
	state[14] = read_u32_le(p_nonce + 4);
	state[15] = read_u32_le(p_nonce + 8);

	uint32_t working[16];
	std::memcpy(working, state, sizeof(state));

	for (int round = 0; round < 10; ++round) {
		chacha20_quarter_round(working[0], working[4], working[8], working[12]);
		chacha20_quarter_round(working[1], working[5], working[9], working[13]);
		chacha20_quarter_round(working[2], working[6], working[10], working[14]);
		chacha20_quarter_round(working[3], working[7], working[11], working[15]);
		chacha20_quarter_round(working[0], working[5], working[10], working[15]);
		chacha20_quarter_round(working[1], working[6], working[11], working[12]);
		chacha20_quarter_round(working[2], working[7], working[8], working[13]);
		chacha20_quarter_round(working[3], working[4], working[9], working[14]);
	}

	for (int i = 0; i < 16; ++i) {
		const uint32_t v = working[i] + state[i];
		r_out[i * 4 + 0] = static_cast<uint8_t>(v & 0xFFu);
		r_out[i * 4 + 1] = static_cast<uint8_t>((v >> 8) & 0xFFu);
		r_out[i * 4 + 2] = static_cast<uint8_t>((v >> 16) & 0xFFu);
		r_out[i * 4 + 3] = static_cast<uint8_t>((v >> 24) & 0xFFu);
	}
}

void chacha20_xor_inplace(uint8_t *p_data, size_t p_len, const uint8_t p_key[32], const uint8_t p_base_nonce[12], uint32_t p_entry_seed) {
	if (p_data == nullptr || p_len == 0) {
		return;
	}
	uint8_t nonce[12];
	std::memcpy(nonce, p_base_nonce, 12);
	const uint32_t n2 = read_u32_le(nonce + 8) ^ p_entry_seed;
	nonce[8] = static_cast<uint8_t>(n2 & 0xFFu);
	nonce[9] = static_cast<uint8_t>((n2 >> 8) & 0xFFu);
	nonce[10] = static_cast<uint8_t>((n2 >> 16) & 0xFFu);
	nonce[11] = static_cast<uint8_t>((n2 >> 24) & 0xFFu);

	uint8_t keystream[64];
	uint32_t counter = 1;
	size_t offset = 0;
	while (offset < p_len) {
		chacha20_block(p_key, counter++, nonce, keystream);
		const size_t chunk = std::min<size_t>(64, p_len - offset);
		for (size_t i = 0; i < chunk; ++i) {
			p_data[offset + i] ^= keystream[i];
		}
		offset += chunk;
	}
}

uint32_t fnv1a_32(const uint8_t *p_data, size_t p_len) {
	uint32_t h = 0x811c9dc5u;
	for (size_t i = 0; i < p_len; ++i) {
		h ^= p_data[i];
		h *= 0x01000193u;
	}
	return h;
}

uint64_t fnv1a_64_mix(uint64_t p_seed, const uint8_t *p_data, size_t p_len) {
	uint64_t h = p_seed;
	for (size_t i = 0; i < p_len; ++i) {
		h ^= static_cast<uint64_t>(p_data[i]);
		h *= 0x100000001b3ull;
	}
	return h;
}

void derive_key_256(const godot::String &p_passphrase, const uint8_t p_nonce[12], uint8_t r_key[32]) {
	std::string material = DEFAULT_PACKAGE_KEY_MATERIAL;
	if (!p_passphrase.is_empty()) {
		const godot::CharString utf8 = p_passphrase.utf8();
		material.push_back('|');
		material.append(utf8.get_data(), static_cast<size_t>(utf8.length()));
	}
	const uint8_t *mat_ptr = reinterpret_cast<const uint8_t *>(material.data());
	const size_t mat_len = material.size();

	uint64_t seeds[4] = {
		0xcbf29ce484222325ull,
		0x9e3779b97f4a7c15ull,
		0xd1b54a32d192ed03ull,
		0x94d049bb133111ebull,
	};
	for (int lane = 0; lane < 4; ++lane) {
		uint64_t h = fnv1a_64_mix(seeds[lane], mat_ptr, mat_len);
		h = fnv1a_64_mix(h, p_nonce, 12);
		// 非線形拡散
		for (int iter = 0; iter < 4; ++iter) {
			h ^= (h >> 30);
			h *= 0xbf58476d1ce4e5b9ull;
			h ^= (h >> 27);
			h *= 0x94d049bb133111ebull;
			h ^= (h >> 31);
		}
		for (int b = 0; b < 8; ++b) {
			r_key[lane * 8 + b] = static_cast<uint8_t>((h >> (b * 8)) & 0xFFu);
		}
	}
}

std::string godot_to_std_utf8(const godot::String &p_str) {
	const godot::CharString cs = p_str.utf8();
	return std::string(cs.get_data(), static_cast<size_t>(cs.length()));
}

#ifdef EDITOR_BUILD

bool is_scannable_extension_cpp(const godot::String &p_lower_name, bool p_include_scripts) {
	if (p_lower_name.ends_with(".tres")
			|| p_lower_name.ends_with(".json")
			|| p_lower_name.ends_with(".cfg")
			|| p_lower_name.ends_with(".txt")) {
		return true;
	}
	if (p_include_scripts && (p_lower_name.ends_with(".gd") || p_lower_name.ends_with(".tscn"))) {
		return true;
	}
	return false;
}

bool should_skip_scan_dir_cpp(const godot::String &p_dir_path) {
	const godot::String norm = p_dir_path.replace("\\", "/").trim_suffix("/").to_lower();
	if (norm.ends_with("/.git") || norm.ends_with("/.godot") || norm.ends_with("/godot-cpp")) {
		return true;
	}
	if (norm == "res://resources/rtp"
			|| norm.begins_with("res://resources/rtp/")
			|| norm == "res://resources/license"
			|| norm == "res://resources/license_mrh"
			|| norm == "res://resources/editor/output"
			|| norm.begins_with("res://resources/editor/output/")) {
		return true;
	}
	return false;
}

void scan_dir_recursive_cpp(
		const godot::String &p_dir_path,
		const godot::String &p_keyword,
		bool p_include_scripts,
		std::unordered_set<std::string> &p_visited_files,
		godot::Array &r_matches) {
	const godot::String normalized = p_dir_path.trim_suffix("/");
	if (normalized.is_empty() || should_skip_scan_dir_cpp(normalized)) {
		return;
	}

	godot::Ref<godot::DirAccess> dir = godot::DirAccess::open(normalized);
	if (dir.is_null()) {
		return;
	}
	dir->set_include_hidden(false);
	dir->set_include_navigational(false);
	dir->list_dir_begin();
	godot::String fname = dir->get_next();
	while (!fname.is_empty()) {
		const godot::String full_path = normalized + godot::String("/") + fname;
		if (dir->current_is_dir()) {
			scan_dir_recursive_cpp(full_path, p_keyword, p_include_scripts, p_visited_files, r_matches);
		} else {
			const godot::String lower = fname.to_lower();
			if (is_scannable_extension_cpp(lower, p_include_scripts)) {
				const std::string key = godot_to_std_utf8(full_path);
				if (p_visited_files.insert(key).second) {
					godot::Ref<godot::FileAccess> f = godot::FileAccess::open(full_path, godot::FileAccess::READ);
					if (f.is_valid()) {
						int32_t line_no = 0;
						while (!f->eof_reached()) {
							const godot::String line = f->get_line();
							line_no += 1;
							if (line.containsn(p_keyword)) {
								godot::Dictionary item;
								item["source"] = "cpp_scan";
								item["file_path"] = full_path;
								item["location"] = godot::String("L") + godot::String::num_int64(line_no);
								item["line"] = line_no;
								item["value"] = line.strip_edges();
								r_matches.append(item);
							}
						}
						f->close();
					}
				}
			}
		}
		fname = dir->get_next();
	}
	dir->list_dir_end();
}

#endif // EDITOR_BUILD

} // namespace

// ============================================================================
// GamePackageArchive（ランタイム共通：読み取り・復号専用）
// ============================================================================

void GamePackageArchive::_bind_methods() {
	godot::ClassDB::bind_static_method("GamePackageArchive", godot::D_METHOD("is_editor_build"), &GamePackageArchive::is_editor_build);
	godot::ClassDB::bind_static_method("GamePackageArchive", godot::D_METHOD("get_build_variant"), &GamePackageArchive::get_build_variant);
	godot::ClassDB::bind_static_method("GamePackageArchive", godot::D_METHOD("normalize_virtual_path", "path"), &GamePackageArchive::normalize_virtual_path);

	godot::ClassDB::bind_method(godot::D_METHOD("open_package", "package_path", "passphrase"), &GamePackageArchive::open_package, DEFVAL(""));
	godot::ClassDB::bind_method(godot::D_METHOD("open_package_from_buffer", "bytes", "passphrase"), &GamePackageArchive::open_package_from_buffer, DEFVAL(""));
	godot::ClassDB::bind_method(godot::D_METHOD("close_package"), &GamePackageArchive::close_package);
	godot::ClassDB::bind_method(godot::D_METHOD("is_open"), &GamePackageArchive::is_open);
	godot::ClassDB::bind_method(godot::D_METHOD("get_package_path"), &GamePackageArchive::get_package_path);
	godot::ClassDB::bind_method(godot::D_METHOD("list_files"), &GamePackageArchive::list_files);
	godot::ClassDB::bind_method(godot::D_METHOD("has_file", "virtual_path"), &GamePackageArchive::has_file);
	godot::ClassDB::bind_method(godot::D_METHOD("read_file", "virtual_path"), &GamePackageArchive::read_file);
	godot::ClassDB::bind_method(godot::D_METHOD("read_text_file", "virtual_path"), &GamePackageArchive::read_text_file);
	godot::ClassDB::bind_method(godot::D_METHOD("get_manifest"), &GamePackageArchive::get_manifest);
}

bool GamePackageArchive::is_editor_build() {
#ifdef EDITOR_BUILD
	return true;
#else
	return false;
#endif
}

godot::String GamePackageArchive::get_build_variant() {
#ifdef EDITOR_BUILD
	return "editor";
#else
	return "runtime";
#endif
}

godot::String GamePackageArchive::normalize_virtual_path(const godot::String &p_path) {
	godot::String s = p_path.strip_edges().replace("\\", "/");
	while (s.begins_with("./")) {
		s = s.substr(2);
	}
	while (s.begins_with("/")) {
		s = s.substr(1);
	}
	godot::PackedStringArray parts = s.split("/", false);
	godot::PackedStringArray clean;
	for (int64_t i = 0; i < parts.size(); ++i) {
		const godot::String seg = parts[i];
		if (seg == "." || seg.is_empty()) {
			continue;
		}
		if (seg == "..") {
			if (!clean.is_empty()) {
				clean.remove_at(clean.size() - 1);
			}
			continue;
		}
		clean.push_back(seg);
	}
	return godot::String("/").join(clean);
}

bool GamePackageArchive::open_package(const godot::String &p_package_path, const godot::String &p_passphrase) {
	close_package();
	if (p_package_path.is_empty() || !godot::FileAccess::file_exists(p_package_path)) {
		return false;
	}
	const godot::PackedByteArray bytes = godot::FileAccess::get_file_as_bytes(p_package_path);
	if (!parse_buffer(bytes, p_passphrase)) {
		return false;
	}
	package_path = p_package_path;
	return true;
}

bool GamePackageArchive::open_package_from_buffer(const godot::PackedByteArray &p_bytes, const godot::String &p_passphrase) {
	close_package();
	if (!parse_buffer(p_bytes, p_passphrase)) {
		return false;
	}
	package_path = "<memory>";
	return true;
}

bool GamePackageArchive::parse_buffer(const godot::PackedByteArray &p_bytes, const godot::String &p_passphrase) {
	const int64_t total_size = p_bytes.size();
	if (total_size < static_cast<int64_t>(HEADER_SIZE)) {
		return false;
	}
	const uint8_t *ptr = p_bytes.ptr();
	if (std::memcmp(ptr, MAGIC_BYTES, 8) != 0) {
		return false;
	}
	const uint32_t version = read_u32_le(ptr + 8);
	if (version != FORMAT_VERSION) {
		return false;
	}
	// ptr + 12..15 は予約フラグ
	std::memcpy(base_nonce, ptr + 16, 12);
	const uint64_t index_offset = read_u64_le(ptr + 28);
	const uint64_t index_size = read_u64_le(ptr + 36);

	if (index_offset < HEADER_SIZE || index_offset > static_cast<uint64_t>(total_size)
			|| index_size > static_cast<uint64_t>(total_size) - index_offset
			|| index_size < 4) {
		return false;
	}

	derive_key_256(p_passphrase, base_nonce, derived_key);

	std::vector<uint8_t> index_buf(static_cast<size_t>(index_size));
	std::memcpy(index_buf.data(), ptr + index_offset, static_cast<size_t>(index_size));
	chacha20_xor_inplace(index_buf.data(), index_buf.size(), derived_key, base_nonce, 0xA5A55A5Au);

	size_t cursor = 0;
	const uint32_t count = read_u32_le(index_buf.data() + cursor);
	cursor += 4;
	// 1エントリあたり最低 29 bytes (path_len(4) + 1文字 + meta(24)) 必要なため、それ以上の count は不正/鍵不一致として即拒否
	if (static_cast<uint64_t>(count) > static_cast<uint64_t>((index_buf.size() - cursor) / 29)) {
		close_package();
		return false;
	}

	ordered_paths.clear();
	entries.clear();
	ordered_paths.reserve(count);

	for (uint32_t i = 0; i < count; ++i) {
		if (cursor + 4 > index_buf.size()) {
			close_package();
			return false;
		}
		const uint32_t path_len = read_u32_le(index_buf.data() + cursor);
		cursor += 4;
		if (path_len == 0 || path_len > 4096 || cursor + path_len + 24 > index_buf.size()) {
			close_package();
			return false;
		}
		std::string vpath(reinterpret_cast<const char *>(index_buf.data() + cursor), path_len);
		cursor += path_len;

		EntryMeta meta;
		meta.offset = read_u64_le(index_buf.data() + cursor);
		cursor += 8;
		meta.size = read_u64_le(index_buf.data() + cursor);
		cursor += 8;
		meta.checksum = read_u32_le(index_buf.data() + cursor);
		cursor += 4;
		meta.nonce_seed = read_u32_le(index_buf.data() + cursor);
		cursor += 4;

		if (meta.offset < HEADER_SIZE || meta.offset > index_offset || meta.size > index_offset - meta.offset) {
			close_package();
			return false;
		}
		ordered_paths.push_back(vpath);
		entries[vpath] = meta;
	}

	raw_buffer = p_bytes;
	opened = true;
	return true;
}

void GamePackageArchive::close_package() {
	opened = false;
	package_path = "";
	raw_buffer.clear();
	ordered_paths.clear();
	entries.clear();
	std::memset(derived_key, 0, sizeof(derived_key));
	std::memset(base_nonce, 0, sizeof(base_nonce));
}

bool GamePackageArchive::is_open() const {
	return opened;
}

godot::String GamePackageArchive::get_package_path() const {
	return package_path;
}

godot::PackedStringArray GamePackageArchive::list_files() const {
	godot::PackedStringArray out;
	if (!opened) {
		return out;
	}
	for (const std::string &p : ordered_paths) {
		out.push_back(godot::String::utf8(p.c_str(), static_cast<int64_t>(p.size())));
	}
	return out;
}

bool GamePackageArchive::has_file(const godot::String &p_virtual_path) const {
	if (!opened) {
		return false;
	}
	const std::string key = godot_to_std_utf8(normalize_virtual_path(p_virtual_path));
	return entries.find(key) != entries.end();
}

godot::PackedByteArray GamePackageArchive::read_file(const godot::String &p_virtual_path) const {
	godot::PackedByteArray out;
	if (!opened) {
		return out;
	}
	const std::string key = godot_to_std_utf8(normalize_virtual_path(p_virtual_path));
	auto it = entries.find(key);
	if (it == entries.end()) {
		return out;
	}
	const EntryMeta &meta = it->second;
	if (meta.size == 0) {
		return out;
	}
	if (meta.offset + meta.size > static_cast<uint64_t>(raw_buffer.size())) {
		return out;
	}

	out.resize(static_cast<int64_t>(meta.size));
	uint8_t *dst = out.ptrw();
	std::memcpy(dst, raw_buffer.ptr() + meta.offset, static_cast<size_t>(meta.size));
	chacha20_xor_inplace(dst, static_cast<size_t>(meta.size), derived_key, base_nonce, meta.nonce_seed);

	if (fnv1a_32(dst, static_cast<size_t>(meta.size)) != meta.checksum) {
		return godot::PackedByteArray();
	}
	return out;
}

godot::String GamePackageArchive::read_text_file(const godot::String &p_virtual_path) const {
	const godot::PackedByteArray bytes = read_file(p_virtual_path);
	if (bytes.is_empty()) {
		return "";
	}
	return bytes.get_string_from_utf8();
}

godot::Dictionary GamePackageArchive::get_manifest() const {
	if (!has_file("manifest.json")) {
		return godot::Dictionary();
	}
	const godot::String json_text = read_text_file("manifest.json");
	if (json_text.is_empty()) {
		return godot::Dictionary();
	}
	const godot::Variant parsed = godot::JSON::parse_string(json_text);
	if (parsed.get_type() == godot::Variant::DICTIONARY) {
		return parsed;
	}
	return godot::Dictionary();
}

#ifdef EDITOR_BUILD

// ============================================================================
// EditorPackageBuilder（エディター用ビルド専用：出力・書き込み・スキャン）
// ============================================================================

void EditorPackageBuilder::_bind_methods() {
	godot::ClassDB::bind_method(godot::D_METHOD("clear"), &EditorPackageBuilder::clear);
	godot::ClassDB::bind_method(godot::D_METHOD("add_file_from_disk", "virtual_path", "disk_path"), &EditorPackageBuilder::add_file_from_disk);
	godot::ClassDB::bind_method(godot::D_METHOD("add_file_bytes", "virtual_path", "bytes"), &EditorPackageBuilder::add_file_bytes);
	godot::ClassDB::bind_method(godot::D_METHOD("get_entry_count"), &EditorPackageBuilder::get_entry_count);
	godot::ClassDB::bind_method(godot::D_METHOD("get_virtual_paths"), &EditorPackageBuilder::get_virtual_paths);
	godot::ClassDB::bind_method(godot::D_METHOD("build_package", "output_path", "passphrase"), &EditorPackageBuilder::build_package, DEFVAL(""));

	godot::ClassDB::bind_static_method("EditorPackageBuilder", godot::D_METHOD("write_text_file", "path", "content"), &EditorPackageBuilder::write_text_file);
	godot::ClassDB::bind_static_method("EditorPackageBuilder", godot::D_METHOD("write_binary_file", "path", "bytes"), &EditorPackageBuilder::write_binary_file);
	godot::ClassDB::bind_static_method("EditorPackageBuilder", godot::D_METHOD("save_database_resource", "resource", "path"), &EditorPackageBuilder::save_database_resource);
	godot::ClassDB::bind_static_method(
			"EditorPackageBuilder",
			godot::D_METHOD("scan_forbidden_references", "root_dirs", "keyword", "include_scripts"),
			&EditorPackageBuilder::scan_forbidden_references,
			DEFVAL("rtp/notprodact"),
			DEFVAL(false));
}

void EditorPackageBuilder::clear() {
	pending_entries.clear();
	path_to_index.clear();
}

bool EditorPackageBuilder::add_file_from_disk(const godot::String &p_virtual_path, const godot::String &p_disk_path) {
	if (p_disk_path.is_empty() || !godot::FileAccess::file_exists(p_disk_path)) {
		return false;
	}
	const godot::PackedByteArray bytes = godot::FileAccess::get_file_as_bytes(p_disk_path);
	return add_file_bytes(p_virtual_path, bytes);
}

bool EditorPackageBuilder::add_file_bytes(const godot::String &p_virtual_path, const godot::PackedByteArray &p_bytes) {
	const godot::String norm = GamePackageArchive::normalize_virtual_path(p_virtual_path);
	if (norm.is_empty()) {
		return false;
	}
	const std::string key = godot_to_std_utf8(norm);
	auto it = path_to_index.find(key);
	if (it != path_to_index.end()) {
		pending_entries[it->second].data = p_bytes;
		return true;
	}
	path_to_index[key] = pending_entries.size();
	PendingEntry entry;
	entry.virtual_path = key;
	entry.data = p_bytes;
	pending_entries.push_back(std::move(entry));
	return true;
}

int32_t EditorPackageBuilder::get_entry_count() const {
	return static_cast<int32_t>(pending_entries.size());
}

godot::PackedStringArray EditorPackageBuilder::get_virtual_paths() const {
	godot::PackedStringArray out;
	for (const PendingEntry &e : pending_entries) {
		out.push_back(godot::String::utf8(e.virtual_path.c_str(), static_cast<int64_t>(e.virtual_path.size())));
	}
	return out;
}

godot::Dictionary EditorPackageBuilder::build_package(const godot::String &p_output_path, const godot::String &p_passphrase) {
	godot::Dictionary result;
	if (p_output_path.is_empty()) {
		result["ok"] = false;
		result["error"] = godot::String::utf8("出力先パスが空です。");
		return result;
	}

	const godot::String parent_dir = p_output_path.get_base_dir();
	if (!parent_dir.is_empty()) {
		godot::DirAccess::make_dir_recursive_absolute(parent_dir);
	}

	// ノンス生成（時刻 + ファイル数 + 先頭ハッシュから導出）
	uint8_t base_nonce[12] = {};
	const uint64_t now_usec = godot::Time::get_singleton() != nullptr ? godot::Time::get_singleton()->get_ticks_usec() : 123456789ull;
	uint64_t mix = fnv1a_64_mix(0x9e3779b97f4a7c15ull ^ now_usec, reinterpret_cast<const uint8_t *>(&now_usec), sizeof(now_usec));
	for (const PendingEntry &e : pending_entries) {
		mix = fnv1a_64_mix(mix, reinterpret_cast<const uint8_t *>(e.virtual_path.data()), e.virtual_path.size());
	}
	for (int i = 0; i < 8; ++i) {
		base_nonce[i] = static_cast<uint8_t>((mix >> (i * 8)) & 0xFFu);
	}
	const uint32_t count32 = static_cast<uint32_t>(pending_entries.size());
	base_nonce[8] = static_cast<uint8_t>((count32 ^ 0x5Au) & 0xFFu);
	base_nonce[9] = static_cast<uint8_t>(((count32 >> 8) ^ 0xA5u) & 0xFFu);
	base_nonce[10] = static_cast<uint8_t>(((now_usec >> 16) ^ 0x3Cu) & 0xFFu);
	base_nonce[11] = static_cast<uint8_t>(((now_usec >> 24) ^ 0xC3u) & 0xFFu);

	uint8_t derived_key[32] = {};
	derive_key_256(p_passphrase, base_nonce, derived_key);

	struct WrittenMeta {
		std::string virtual_path;
		uint64_t offset = 0;
		uint64_t size = 0;
		uint32_t checksum = 0;
		uint32_t nonce_seed = 0;
	};

	std::vector<uint8_t> payload_blob;
	std::vector<WrittenMeta> metas;
	metas.reserve(pending_entries.size());

	uint64_t current_offset = HEADER_SIZE;
	for (size_t i = 0; i < pending_entries.size(); ++i) {
		const PendingEntry &e = pending_entries[i];
		const size_t data_size = static_cast<size_t>(e.data.size());

		WrittenMeta wm;
		wm.virtual_path = e.virtual_path;
		wm.offset = current_offset;
		wm.size = static_cast<uint64_t>(data_size);
		wm.checksum = data_size > 0 ? fnv1a_32(e.data.ptr(), data_size) : fnv1a_32(nullptr, 0);
		wm.nonce_seed = fnv1a_32(reinterpret_cast<const uint8_t *>(e.virtual_path.data()), e.virtual_path.size()) ^ static_cast<uint32_t>((i + 1) * 0x9e3779b1u);

		if (data_size > 0) {
			const size_t old_size = payload_blob.size();
			payload_blob.resize(old_size + data_size);
			std::memcpy(payload_blob.data() + old_size, e.data.ptr(), data_size);
			chacha20_xor_inplace(payload_blob.data() + old_size, data_size, derived_key, base_nonce, wm.nonce_seed);
		}
		current_offset += static_cast<uint64_t>(data_size);
		metas.push_back(std::move(wm));
	}

	// インデックス部を構築して暗号化
	std::vector<uint8_t> index_blob;
	write_u32_le(index_blob, static_cast<uint32_t>(metas.size()));
	for (const WrittenMeta &wm : metas) {
		write_u32_le(index_blob, static_cast<uint32_t>(wm.virtual_path.size()));
		index_blob.insert(index_blob.end(), wm.virtual_path.begin(), wm.virtual_path.end());
		write_u64_le(index_blob, wm.offset);
		write_u64_le(index_blob, wm.size);
		write_u32_le(index_blob, wm.checksum);
		write_u32_le(index_blob, wm.nonce_seed);
	}
	chacha20_xor_inplace(index_blob.data(), index_blob.size(), derived_key, base_nonce, 0xA5A55A5Au);

	const uint64_t index_offset = HEADER_SIZE + static_cast<uint64_t>(payload_blob.size());
	const uint64_t index_size = static_cast<uint64_t>(index_blob.size());

	// ヘッダ構築
	std::vector<uint8_t> header_blob;
	header_blob.reserve(HEADER_SIZE);
	header_blob.insert(header_blob.end(), MAGIC_BYTES, MAGIC_BYTES + 8);
	write_u32_le(header_blob, GamePackageArchive::FORMAT_VERSION);
	write_u32_le(header_blob, 1u); // flags: bit0 = encrypted
	header_blob.insert(header_blob.end(), base_nonce, base_nonce + 12);
	write_u64_le(header_blob, index_offset);
	write_u64_le(header_blob, index_size);

	godot::Ref<godot::FileAccess> f = godot::FileAccess::open(p_output_path, godot::FileAccess::WRITE);
	if (f.is_null()) {
		result["ok"] = false;
		result["error"] = godot::String::utf8("パッケージファイルを開けませんでした: ") + p_output_path;
		return result;
	}

	auto store_vec = [&](const std::vector<uint8_t> &p_vec) {
		if (p_vec.empty()) {
			return;
		}
		godot::PackedByteArray chunk;
		chunk.resize(static_cast<int64_t>(p_vec.size()));
		std::memcpy(chunk.ptrw(), p_vec.data(), p_vec.size());
		f->store_buffer(chunk);
	};

	store_vec(header_blob);
	store_vec(payload_blob);
	store_vec(index_blob);
	f->close();

	result["ok"] = true;
	result["path"] = p_output_path;
	result["file_count"] = static_cast<int32_t>(metas.size());
	result["total_bytes"] = static_cast<int64_t>(header_blob.size() + payload_blob.size() + index_blob.size());
	return result;
}

godot::Dictionary EditorPackageBuilder::write_text_file(const godot::String &p_path, const godot::String &p_content) {
	godot::Dictionary result;
	if (p_path.is_empty()) {
		result["ok"] = false;
		result["error"] = godot::String::utf8("書き込み先パスが空です。");
		return result;
	}
	const godot::String parent_dir = p_path.get_base_dir();
	if (!parent_dir.is_empty()) {
		godot::DirAccess::make_dir_recursive_absolute(parent_dir);
	}
	godot::Ref<godot::FileAccess> f = godot::FileAccess::open(p_path, godot::FileAccess::WRITE);
	if (f.is_null()) {
		result["ok"] = false;
		result["error"] = godot::String::utf8("ファイルを開けませんでした: ") + p_path;
		return result;
	}
	f->store_string(p_content);
	f->close();
	result["ok"] = true;
	result["path"] = p_path;
	return result;
}

godot::Dictionary EditorPackageBuilder::write_binary_file(const godot::String &p_path, const godot::PackedByteArray &p_bytes) {
	godot::Dictionary result;
	if (p_path.is_empty()) {
		result["ok"] = false;
		result["error"] = godot::String::utf8("書き込み先パスが空です。");
		return result;
	}
	const godot::String parent_dir = p_path.get_base_dir();
	if (!parent_dir.is_empty()) {
		godot::DirAccess::make_dir_recursive_absolute(parent_dir);
	}
	godot::Ref<godot::FileAccess> f = godot::FileAccess::open(p_path, godot::FileAccess::WRITE);
	if (f.is_null()) {
		result["ok"] = false;
		result["error"] = godot::String::utf8("ファイルを開けませんでした: ") + p_path;
		return result;
	}
	f->store_buffer(p_bytes);
	f->close();
	result["ok"] = true;
	result["path"] = p_path;
	return result;
}

godot::Dictionary EditorPackageBuilder::save_database_resource(const godot::Ref<godot::Resource> &p_resource, const godot::String &p_path) {
	godot::Dictionary result;
	if (p_resource.is_null() || p_path.is_empty()) {
		result["ok"] = false;
		result["error"] = godot::String::utf8("保存対象のリソースまたはパスが無効です。");
		return result;
	}
	const godot::String parent_dir = p_path.get_base_dir();
	if (!parent_dir.is_empty() && !parent_dir.begins_with("res://")) {
		godot::DirAccess::make_dir_recursive_absolute(parent_dir);
	}
	godot::ResourceSaver *saver = godot::ResourceSaver::get_singleton();
	if (saver == nullptr) {
		result["ok"] = false;
		result["error"] = godot::String::utf8("ResourceSaver シングルトンを取得できませんでした。");
		return result;
	}
	const godot::Error err = saver->save(p_resource, p_path);
	result["ok"] = (err == godot::OK);
	result["error_code"] = static_cast<int32_t>(err);
	result["path"] = p_path;
	if (err != godot::OK) {
		result["error"] = godot::String::utf8("リソース保存に失敗しました: ") + p_path;
	}
	return result;
}

godot::Array EditorPackageBuilder::scan_forbidden_references(
		const godot::PackedStringArray &p_root_dirs,
		const godot::String &p_keyword,
		bool p_include_scripts) {
	godot::Array matches;
	if (p_keyword.strip_edges().is_empty()) {
		return matches;
	}
	std::unordered_set<std::string> visited_files;
	for (int64_t i = 0; i < p_root_dirs.size(); ++i) {
		scan_dir_recursive_cpp(p_root_dirs[i], p_keyword, p_include_scripts, visited_files, matches);
	}
	return matches;
}

#endif // EDITOR_BUILD

} // namespace hrpg
