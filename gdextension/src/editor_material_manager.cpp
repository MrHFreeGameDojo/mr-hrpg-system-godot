#include "editor_material_manager.h"

#ifdef EDITOR_BUILD

#include <godot_cpp/classes/dir_access.hpp>
#include <godot_cpp/classes/file_access.hpp>
#include <godot_cpp/classes/os.hpp>
#include <godot_cpp/classes/project_settings.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>

#include <algorithm>
#include <cstdint>
#include <cstring>
#include <string>
#include <vector>

namespace hrpg {

using namespace godot;

namespace {

static const char *kExportFolderName = "MrHRPGSMaterial";

String normalize_slashes(const String &p_path) {
	String s = p_path.strip_edges().replace("\\", "/");
	while (s.find("//") != -1) {
		// res:// と user:// のスキーム部分は維持する
		int64_t idx = s.find("//");
		if (idx > 0 && s.substr(idx - 1, 1) == ":") {
			int64_t next_idx = s.find("//", idx + 2);
			if (next_idx == -1) {
				break;
			}
			s = s.substr(0, next_idx) + s.substr(next_idx + 1);
		} else {
			s = s.substr(0, idx) + s.substr(idx + 1);
		}
	}
	return s;
}

String ensure_trailing_slash(const String &p_dir) {
	String s = normalize_slashes(p_dir);
	if (s.is_empty()) {
		return "";
	}
	if (!s.ends_with("/")) {
		s += "/";
	}
	return s;
}

bool has_path_traversal_segment(const String &p_path) {
	String norm = normalize_slashes(p_path);
	PackedStringArray parts = norm.split("/", false);
	for (int64_t i = 0; i < parts.size(); ++i) {
		if (parts[i] == "..") {
			return true;
		}
	}
	return false;
}

bool has_rtp_dir_segment(const String &p_path, bool p_path_is_file) {
	String norm = normalize_slashes(p_path);
	if (norm.is_empty()) {
		return false;
	}
	// res:// または user:// プレフィックスを除いたパスセグメントを検査
	String body = norm;
	if (body.begins_with("res://")) {
		body = body.substr(6);
	} else if (body.begins_with("user://")) {
		body = body.substr(7);
	}
	if (p_path_is_file) {
		int64_t last_slash = body.rfind("/");
		if (last_slash < 0) {
			return false;
		}
		body = body.substr(0, last_slash);
	}
	PackedStringArray parts = body.split("/", false);
	for (int64_t i = 0; i < parts.size(); ++i) {
		String seg = parts[i].to_lower();
		if (seg.find("rtp") != -1) {
			return true;
		}
	}
	return false;
}

bool is_safe_single_file_name(const String &p_name) {
	if (p_name.is_empty()) {
		return false;
	}
	if (p_name == "." || p_name == "..") {
		return false;
	}
	if (p_name.find("/") != -1 || p_name.find("\\") != -1 || p_name.find("..") != -1) {
		return false;
	}
	if (p_name.begins_with(".")) {
		return false;
	}
	return true;
}

String globalize_normalized(const String &p_path) {
	ProjectSettings *ps = ProjectSettings::get_singleton();
	String resolved = (ps != nullptr) ? ps->globalize_path(p_path) : p_path;
	return normalize_slashes(resolved);
}

bool paths_refer_to_same_file(const String &p_a, const String &p_b) {
	String ga = globalize_normalized(p_a);
	String gb = globalize_normalized(p_b);
	OS *os = OS::get_singleton();
	if (os != nullptr && os->get_name() == "Windows") {
		return ga.to_lower() == gb.to_lower();
	}
	return ga == gb;
}

uint32_t read_u32_le(const uint8_t *p_data, size_t p_offset) {
	return static_cast<uint32_t>(p_data[p_offset]) |
			(static_cast<uint32_t>(p_data[p_offset + 1]) << 8) |
			(static_cast<uint32_t>(p_data[p_offset + 2]) << 16) |
			(static_cast<uint32_t>(p_data[p_offset + 3]) << 24);
}

int32_t read_i32_le(const uint8_t *p_data, size_t p_offset) {
	return static_cast<int32_t>(read_u32_le(p_data, p_offset));
}

bool is_supported_efk_dependency_ext(const String &p_lower_path) {
	return p_lower_path.ends_with(".png") ||
			p_lower_path.ends_with(".efkmat") ||
			p_lower_path.ends_with(".efkmodel");
}

String normalize_efk_dependency_rel_path(const String &p_raw_path) {
	String norm = normalize_slashes(p_raw_path);
	while (norm.begins_with("./")) {
		norm = norm.substr(2);
	}
	if (norm.is_empty()) {
		return "";
	}
	if (norm.begins_with("/") || norm.begins_with("res://") || norm.begins_with("user://") || norm.find(":") != -1) {
		return "";
	}
	if (has_path_traversal_segment(norm)) {
		return "";
	}
	if (!is_supported_efk_dependency_ext(norm.to_lower())) {
		return "";
	}

	PackedStringArray parts = norm.split("/", false);
	if (parts.is_empty()) {
		return "";
	}
	for (int64_t i = 0; i < parts.size(); ++i) {
		if (!is_safe_single_file_name(parts[i])) {
			return "";
		}
	}

	String out;
	for (int64_t i = 0; i < parts.size(); ++i) {
		if (i > 0) {
			out += "/";
		}
		String seg = parts[i];
		if (i == 0 && parts.size() >= 2) {
			String first_lower = seg.to_lower();
			if (first_lower == "texture") {
				seg = "Texture";
			} else if (first_lower == "material") {
				seg = "Material";
			} else if (first_lower == "model") {
				seg = "Model";
			}
		}
		out += seg;
	}

	if (has_rtp_dir_segment(out, true)) {
		return "";
	}
	return out;
}

void append_unique_dependency(std::vector<String> &r_out, const String &p_rel_path) {
	if (p_rel_path.is_empty()) {
		return;
	}
	for (const String &existing : r_out) {
		if (existing.nocasecmp_to(p_rel_path) == 0) {
			return;
		}
	}
	r_out.push_back(p_rel_path);
}

void parse_skfe_dependencies(const uint8_t *p_data, size_t p_size, std::vector<String> &r_out) {
	if (p_data == nullptr || p_size < 8 || std::memcmp(p_data, "SKFE", 4) != 0) {
		return;
	}
	const int32_t version = read_i32_le(p_data, 4);
	size_t pos = 8;

	auto read_u16_table = [&](bool p_collect) -> bool {
		if (pos + 4 > p_size) {
			return false;
		}
		const int32_t count = read_i32_le(p_data, pos);
		pos += 4;
		if (count < 0 || count > 2048) {
			return false;
		}
		for (int32_t i = 0; i < count; ++i) {
			if (pos + 4 > p_size) {
				return false;
			}
			const int32_t char_count = read_i32_le(p_data, pos);
			pos += 4;
			if (char_count < 0 || char_count > 4096) {
				return false;
			}
			const size_t byte_len = static_cast<size_t>(char_count) * 2;
			if (byte_len > p_size - pos) {
				return false;
			}
			if (p_collect && char_count > 0) {
				std::vector<char16_t> u16(static_cast<size_t>(char_count));
				for (int32_t j = 0; j < char_count; ++j) {
					const size_t off = pos + static_cast<size_t>(j) * 2;
					u16[static_cast<size_t>(j)] = static_cast<char16_t>(
							static_cast<uint16_t>(p_data[off]) |
							(static_cast<uint16_t>(p_data[off + 1]) << 8));
				}
				size_t actual_len = u16.size();
				while (actual_len > 0 && u16[actual_len - 1] == 0) {
					--actual_len;
				}
				if (actual_len > 0) {
					const String raw = String::utf16(u16.data(), static_cast<int64_t>(actual_len));
					append_unique_dependency(r_out, normalize_efk_dependency_rel_path(raw));
				}
			}
			pos += byte_len;
		}
		return true;
	};

	// Color images
	if (!read_u16_table(true)) {
		return;
	}
	// Normal / Distortion images (version >= 9)
	if (version >= 9) {
		if (!read_u16_table(true)) {
			return;
		}
		if (!read_u16_table(true)) {
			return;
		}
	}
	// Wave (sounds: skip)
	if (!read_u16_table(false)) {
		return;
	}
	// Models (version >= 6)
	if (version >= 6) {
		if (!read_u16_table(true)) {
			return;
		}
	}
	// Materials (version >= 1500)
	if (version >= 1500) {
		read_u16_table(true);
	}
}

void parse_edit_xml_dependencies(const uint8_t *p_data, size_t p_size, std::vector<String> &r_out) {
	if (p_data == nullptr || p_size == 0) {
		return;
	}
	size_t i = 0;
	while (i < p_size) {
		// XML タグ間のテキスト要素のみを走査する
		while (i < p_size && p_data[i] != '>') {
			++i;
		}
		if (i >= p_size) {
			break;
		}
		++i; // skip '>'
		const size_t start = i;
		while (i < p_size && p_data[i] != '<') {
			++i;
		}
		const size_t end = i;
		if (end <= start || (end - start) > 512) {
			continue;
		}
		size_t s = start;
		size_t e = end;
		while (s < e && (p_data[s] == ' ' || p_data[s] == '\t' || p_data[s] == '\r' || p_data[s] == '\n')) {
			++s;
		}
		while (e > s && (p_data[e - 1] == ' ' || p_data[e - 1] == '\t' || p_data[e - 1] == '\r' || p_data[e - 1] == '\n')) {
			--e;
		}
		if (e <= s) {
			continue;
		}
		std::string token(reinterpret_cast<const char *>(p_data + s), e - s);
		// バイナリデータを UTF-8 変換すると大量のエラーが出るため、変換前にバイト列レベルで検査する
		bool valid_token = true;
		for (const char ch : token) {
			const unsigned char uc = static_cast<unsigned char>(ch);
			if (uc < 0x20 || uc == 0x7f) {
				valid_token = false;
				break;
			}
		}
		if (!valid_token) {
			continue;
		}
		std::string lower_token = token;
		for (char &ch : lower_token) {
			if (ch >= 'A' && ch <= 'Z') {
				ch = static_cast<char>(ch - 'A' + 'a');
			}
		}
		const auto ends_with_ext = [&lower_token](const char *p_ext) {
			const std::string ext(p_ext);
			return lower_token.size() >= ext.size() &&
					lower_token.compare(lower_token.size() - ext.size(), ext.size(), ext) == 0;
		};
		if (!ends_with_ext(".png") && !ends_with_ext(".efkmat") && !ends_with_ext(".efkmodel")) {
			continue;
		}
		const String raw = String::utf8(token.c_str());
		append_unique_dependency(r_out, normalize_efk_dependency_rel_path(raw));
	}
}

PackedStringArray extract_efkefc_dependencies_from_bytes(const PackedByteArray &p_bytes) {
	PackedStringArray out;
	if (p_bytes.size() < 8) {
		return out;
	}
	const uint8_t *data = p_bytes.ptr();
	const size_t size = static_cast<size_t>(p_bytes.size());
	std::vector<String> deps;

	if (std::memcmp(data, "EFKE", 4) == 0) {
		size_t offset = 8;
		while (offset + 8 <= size) {
			const uint8_t *fourcc = data + offset;
			const uint32_t chunk_size = read_u32_le(data, offset + 4);
			offset += 8;
			if (static_cast<size_t>(chunk_size) > size - offset) {
				break;
			}
			if (std::memcmp(fourcc, "BIN_", 4) == 0) {
				parse_skfe_dependencies(data + offset, static_cast<size_t>(chunk_size), deps);
			} else if (std::memcmp(fourcc, "EDIT", 4) == 0) {
				parse_edit_xml_dependencies(data + offset, static_cast<size_t>(chunk_size), deps);
			}
			offset += static_cast<size_t>(chunk_size);
		}
	} else if (std::memcmp(data, "SKFE", 4) == 0) {
		parse_skfe_dependencies(data, size, deps);
	}

	std::sort(deps.begin(), deps.end(), [](const String &a, const String &b) {
		return a.nocasecmp_to(b) < 0;
	});
	for (const String &dep : deps) {
		out.push_back(dep);
	}
	return out;
}

String resolve_efk_dependency_source_path(const String &p_src_base_dir, const String &p_dep_rel) {
	const String direct = p_src_base_dir + p_dep_rel;
	if (FileAccess::file_exists(direct)) {
		return direct;
	}
	// 大文字小文字を区別するファイルシステム (Android / Linux) 向けに先頭フォルダ小文字も探索
	const int64_t slash_idx = p_dep_rel.find("/");
	if (slash_idx > 0) {
		const String lower_first = p_dep_rel.substr(0, slash_idx).to_lower() + p_dep_rel.substr(slash_idx);
		const String alt = p_src_base_dir + lower_first;
		if (FileAccess::file_exists(alt)) {
			return alt;
		}
		// フォールバック: Texture/Material/Model サブフォルダが無く、インポート元 efkefc と同じ階層に平置きされている場合
		const String flat = p_src_base_dir + p_dep_rel.get_file();
		if (FileAccess::file_exists(flat)) {
			return flat;
		}
	}
	return "";
}

bool copy_binary_file(const String &p_src_path, const String &p_dst_path) {
	const String dst_dir = p_dst_path.get_base_dir();
	const Error mk_err = DirAccess::make_dir_recursive_absolute(dst_dir);
	if (mk_err != OK && mk_err != ERR_ALREADY_EXISTS) {
		return false;
	}
	Ref<FileAccess> rf = FileAccess::open(p_src_path, FileAccess::READ);
	if (rf.is_null()) {
		return false;
	}
	const uint64_t src_len = rf->get_length();
	const PackedByteArray bytes = (src_len > 0) ? rf->get_buffer(static_cast<int64_t>(src_len)) : PackedByteArray();
	rf->close();

	Ref<FileAccess> wf = FileAccess::open(p_dst_path, FileAccess::WRITE);
	if (wf.is_null()) {
		return false;
	}
	if (!bytes.is_empty()) {
		wf->store_buffer(bytes);
	}
	const Error write_err = wf->get_error();
	wf->close();
	return write_err == OK;
}

} // namespace

void EditorMaterialManager::_bind_methods() {
	ClassDB::bind_static_method("EditorMaterialManager", D_METHOD("get_categories"), &EditorMaterialManager::get_categories);
	ClassDB::bind_static_method("EditorMaterialManager", D_METHOD("get_subfolders", "category"), &EditorMaterialManager::get_subfolders);
	ClassDB::bind_static_method("EditorMaterialManager", D_METHOD("get_allowed_extensions", "category", "subfolder"), &EditorMaterialManager::get_allowed_extensions);
	ClassDB::bind_static_method("EditorMaterialManager", D_METHOD("is_valid_category_subfolder", "category", "subfolder"), &EditorMaterialManager::is_valid_category_subfolder);
	ClassDB::bind_static_method("EditorMaterialManager", D_METHOD("is_allowed_extension", "category", "subfolder", "file_name_or_path"), &EditorMaterialManager::is_allowed_extension);
	ClassDB::bind_static_method("EditorMaterialManager", D_METHOD("is_rtp_protected_path", "path", "path_is_file"), &EditorMaterialManager::is_rtp_protected_path, DEFVAL(false));
	ClassDB::bind_static_method("EditorMaterialManager", D_METHOD("resolve_target_dir", "project_root", "category", "subfolder"), &EditorMaterialManager::resolve_target_dir);
	ClassDB::bind_static_method("EditorMaterialManager", D_METHOD("build_relative_material_path", "category", "subfolder", "file_name"), &EditorMaterialManager::build_relative_material_path);
	ClassDB::bind_static_method("EditorMaterialManager", D_METHOD("is_safe_material_file_path", "project_root", "category", "subfolder", "file_path"), &EditorMaterialManager::is_safe_material_file_path);
	ClassDB::bind_static_method("EditorMaterialManager", D_METHOD("list_materials", "project_root", "category", "subfolder"), &EditorMaterialManager::list_materials);
	ClassDB::bind_static_method("EditorMaterialManager", D_METHOD("extract_efkefc_dependencies", "efkefc_path"), &EditorMaterialManager::extract_efkefc_dependencies);
	ClassDB::bind_static_method("EditorMaterialManager", D_METHOD("import_material", "source_path", "project_root", "category", "subfolder", "overwrite"), &EditorMaterialManager::import_material, DEFVAL(false));
	ClassDB::bind_static_method("EditorMaterialManager", D_METHOD("get_export_base_dir"), &EditorMaterialManager::get_export_base_dir);
	ClassDB::bind_static_method("EditorMaterialManager", D_METHOD("export_material", "file_path", "project_root", "category", "subfolder", "overwrite"), &EditorMaterialManager::export_material, DEFVAL(false));
	ClassDB::bind_static_method("EditorMaterialManager", D_METHOD("delete_material", "file_path", "project_root", "category", "subfolder"), &EditorMaterialManager::delete_material);
}

PackedStringArray EditorMaterialManager::get_categories() {
	PackedStringArray out;
	out.push_back("audios");
	out.push_back("effects");
	out.push_back("graphics");
	return out;
}

PackedStringArray EditorMaterialManager::get_subfolders(const String &p_category) {
	PackedStringArray out;
	if (p_category == "audios") {
		out.push_back("bgm");
		out.push_back("bgs");
		out.push_back("me");
		out.push_back("se");
	} else if (p_category == "effects") {
		out.push_back("");
		out.push_back("Material");
		out.push_back("Model");
		out.push_back("Texture");
	} else if (p_category == "graphics") {
		out.push_back("autotile");
		out.push_back("battleback1");
		out.push_back("battleback2");
		out.push_back("battleback3");
		out.push_back("charachip");
		out.push_back("charapic");
		out.push_back("face");
		out.push_back("fog");
		out.push_back("gameover");
		out.push_back("icon");
		out.push_back("mask");
		out.push_back("panorama");
		out.push_back("picture");
		out.push_back("tileset");
		out.push_back("window");
	}
	return out;
}

PackedStringArray EditorMaterialManager::get_allowed_extensions(
		const String &p_category,
		const String &p_subfolder) {
	PackedStringArray out;
	if (!is_valid_category_subfolder(p_category, p_subfolder)) {
		return out;
	}
	if (p_category == "audios") {
		if (p_subfolder == "bgm" || p_subfolder == "me") {
			out.push_back(".mid");
			out.push_back(".ogg");
		} else if (p_subfolder == "bgs" || p_subfolder == "se") {
			out.push_back(".ogg");
		}
	} else if (p_category == "effects") {
		if (p_subfolder.is_empty()) {
			out.push_back(".efkefc");
		} else if (p_subfolder == "Material") {
			out.push_back(".efkmat");
		} else if (p_subfolder == "Model") {
			out.push_back(".efkmodel");
		} else if (p_subfolder == "Texture") {
			out.push_back(".png");
		}
	} else if (p_category == "graphics") {
		out.push_back(".png");
	}
	return out;
}

bool EditorMaterialManager::is_valid_category_subfolder(
		const String &p_category,
		const String &p_subfolder) {
	PackedStringArray subs = get_subfolders(p_category);
	for (int64_t i = 0; i < subs.size(); ++i) {
		if (subs[i] == p_subfolder) {
			return true;
		}
	}
	return false;
}

bool EditorMaterialManager::is_allowed_extension(
		const String &p_category,
		const String &p_subfolder,
		const String &p_file_name_or_path) {
	String clean = p_file_name_or_path.strip_edges();
	if (clean.is_empty()) {
		return false;
	}
	String lower = clean.to_lower();
	if (lower.ends_with(".import")) {
		return false;
	}
	PackedStringArray allowed = get_allowed_extensions(p_category, p_subfolder);
	for (int64_t i = 0; i < allowed.size(); ++i) {
		if (lower.ends_with(allowed[i])) {
			return true;
		}
	}
	return false;
}

bool EditorMaterialManager::is_rtp_protected_path(const String &p_path, bool p_path_is_file) {
	String norm = normalize_slashes(p_path);
	if (has_rtp_dir_segment(norm, p_path_is_file)) {
		return true;
	}
	// res:// / user:// 仮想パスは OS 側ユーザーディレクトリ名（例: C:/Users/artpro/...）での誤判定を避けるため仮想パス側のみで判定する
	if (norm.begins_with("res://") || norm.begins_with("user://")) {
		return false;
	}
	String glob = globalize_normalized(norm);
	if (glob != norm && has_rtp_dir_segment(glob, p_path_is_file)) {
		return true;
	}
	return false;
}

String EditorMaterialManager::resolve_target_dir(
		const String &p_project_root,
		const String &p_category,
		const String &p_subfolder) {
	if (p_project_root.strip_edges().is_empty()) {
		return "";
	}
	if (!is_valid_category_subfolder(p_category, p_subfolder)) {
		return "";
	}
	if (has_path_traversal_segment(p_project_root)) {
		return "";
	}
	String root = ensure_trailing_slash(p_project_root);
	if (is_rtp_protected_path(root, false)) {
		return "";
	}

	String target = root + p_category + String("/");
	if (!p_subfolder.is_empty()) {
		target += p_subfolder + String("/");
	}
	target = ensure_trailing_slash(target);

	if (is_rtp_protected_path(target, false)) {
		return "";
	}
	return target;
}

String EditorMaterialManager::build_relative_material_path(
		const String &p_category,
		const String &p_subfolder,
		const String &p_file_name) {
	if (!is_valid_category_subfolder(p_category, p_subfolder) || !is_safe_single_file_name(p_file_name)) {
		return "";
	}
	if (p_subfolder.is_empty()) {
		return p_category + String("/") + p_file_name;
	}
	return p_category + String("/") + p_subfolder + String("/") + p_file_name;
}

bool EditorMaterialManager::is_safe_material_file_path(
		const String &p_project_root,
		const String &p_category,
		const String &p_subfolder,
		const String &p_file_path) {
	if (p_file_path.strip_edges().is_empty()) {
		return false;
	}
	if (has_path_traversal_segment(p_file_path)) {
		return false;
	}
	if (is_rtp_protected_path(p_file_path, true)) {
		return false;
	}
	String target_dir = resolve_target_dir(p_project_root, p_category, p_subfolder);
	if (target_dir.is_empty()) {
		return false;
	}

	String norm_file = normalize_slashes(p_file_path);
	String file_name = norm_file.get_file();
	if (!is_safe_single_file_name(file_name)) {
		return false;
	}
	if (!is_allowed_extension(p_category, p_subfolder, file_name)) {
		return false;
	}

	String expected_path = target_dir + file_name;
	return paths_refer_to_same_file(norm_file, expected_path);
}

TypedArray<Dictionary> EditorMaterialManager::list_materials(
		const String &p_project_root,
		const String &p_category,
		const String &p_subfolder) {
	TypedArray<Dictionary> result;
	String target_dir = resolve_target_dir(p_project_root, p_category, p_subfolder);
	if (target_dir.is_empty()) {
		return result;
	}
	if (!DirAccess::dir_exists_absolute(target_dir)) {
		return result;
	}

	Ref<DirAccess> dir = DirAccess::open(target_dir);
	if (dir.is_null()) {
		return result;
	}

	std::vector<String> file_names;
	dir->set_include_hidden(false);
	dir->set_include_navigational(false);
	if (dir->list_dir_begin() != OK) {
		return result;
	}

	String fname = dir->get_next();
	while (!fname.is_empty()) {
		if (!dir->current_is_dir()) {
			if (is_safe_single_file_name(fname) && is_allowed_extension(p_category, p_subfolder, fname)) {
				file_names.push_back(fname);
			}
		}
		fname = dir->get_next();
	}
	dir->list_dir_end();

	std::sort(file_names.begin(), file_names.end(), [](const String &a, const String &b) {
		return a.nocasecmp_to(b) < 0;
	});

	for (const String &name : file_names) {
		String full_path = target_dir + name;
		if (!is_safe_material_file_path(p_project_root, p_category, p_subfolder, full_path)) {
			continue;
		}
		int64_t size_bytes = 0;
		Ref<FileAccess> f = FileAccess::open(full_path, FileAccess::READ);
		if (f.is_valid()) {
			size_bytes = static_cast<int64_t>(f->get_length());
			f->close();
		}
		int64_t mod_time = static_cast<int64_t>(FileAccess::get_modified_time(full_path));

		Dictionary item;
		item["file_name"] = name;
		item["full_path"] = full_path;
		item["rel_path"] = build_relative_material_path(p_category, p_subfolder, name);
		item["size_bytes"] = size_bytes;
		item["modified_time"] = mod_time;
		result.push_back(item);
	}

	return result;
}

PackedStringArray EditorMaterialManager::extract_efkefc_dependencies(const String &p_efkefc_path) {
	PackedStringArray out;
	const String clean = p_efkefc_path.strip_edges();
	if (clean.is_empty() || !FileAccess::file_exists(clean)) {
		return out;
	}
	Ref<FileAccess> rf = FileAccess::open(clean, FileAccess::READ);
	if (rf.is_null()) {
		return out;
	}
	const uint64_t len = rf->get_length();
	const PackedByteArray bytes = (len > 0) ? rf->get_buffer(static_cast<int64_t>(len)) : PackedByteArray();
	rf->close();
	return extract_efkefc_dependencies_from_bytes(bytes);
}

Dictionary EditorMaterialManager::import_material(
		const String &p_source_path,
		const String &p_project_root,
		const String &p_category,
		const String &p_subfolder,
		bool p_overwrite) {
	Dictionary out;
	out["ok"] = false;
	out["needs_overwrite"] = false;
	out["dest_path"] = "";
	out["file_name"] = "";
	out["error"] = "";
	out["imported_dependencies"] = PackedStringArray();
	out["missing_dependencies"] = PackedStringArray();

	String src = p_source_path.strip_edges();
	if (src.is_empty() || !FileAccess::file_exists(src)) {
		out["error"] = String::utf8("インポート元ファイルが見つかりません。");
		return out;
	}
	if (!is_valid_category_subfolder(p_category, p_subfolder)) {
		out["error"] = String::utf8("対象カテゴリまたはサブフォルダが不正です。");
		return out;
	}

	String target_dir = resolve_target_dir(p_project_root, p_category, p_subfolder);
	if (target_dir.is_empty()) {
		out["error"] = String::utf8("RTP フォルダ配下または不正な保存先へのインポートは禁止されています。");
		return out;
	}

	String file_name = normalize_slashes(src).get_file();
	if (!is_safe_single_file_name(file_name)) {
		out["error"] = String::utf8("ファイル名が不正です。");
		return out;
	}
	if (!is_allowed_extension(p_category, p_subfolder, file_name)) {
		PackedStringArray exts = get_allowed_extensions(p_category, p_subfolder);
		String ext_list;
		for (int64_t i = 0; i < exts.size(); ++i) {
			if (i > 0) {
				ext_list += ", ";
			}
			ext_list += exts[i];
		}
		out["error"] = String::utf8("許可されていない拡張子です。このフォルダでは ") + ext_list + String::utf8(" のみインポートできます。");
		return out;
	}

	String dst_path = target_dir + file_name;
	if (!is_safe_material_file_path(p_project_root, p_category, p_subfolder, dst_path)) {
		out["error"] = String::utf8("保存先パスの検証に失敗しました（RTP フォルダ配下は操作できません）。");
		return out;
	}

	out["dest_path"] = dst_path;
	out["file_name"] = file_name;

	if (paths_refer_to_same_file(src, dst_path)) {
		out["ok"] = true;
		return out;
	}

	if (FileAccess::file_exists(dst_path) && !p_overwrite) {
		out["needs_overwrite"] = true;
		return out;
	}

	Error mk_err = DirAccess::make_dir_recursive_absolute(target_dir);
	if (mk_err != OK && mk_err != ERR_ALREADY_EXISTS) {
		out["error"] = String::utf8("保存先フォルダの作成に失敗しました (Error ") + String::num_int64(static_cast<int64_t>(mk_err)) + String::utf8(")。");
		return out;
	}

	Ref<FileAccess> rf = FileAccess::open(src, FileAccess::READ);
	if (rf.is_null()) {
		Error read_err = FileAccess::get_open_error();
		out["error"] = String::utf8("インポート元ファイルの読み込みに失敗しました (Error ") + String::num_int64(static_cast<int64_t>(read_err)) + String::utf8(")。");
		return out;
	}
	uint64_t src_len = rf->get_length();
	PackedByteArray bytes = (src_len > 0) ? rf->get_buffer(static_cast<int64_t>(src_len)) : PackedByteArray();
	rf->close();

	// effects 直下 (.efkefc) の場合は、先に依存素材 (Texture / Material / Model) を自動インポートする
	PackedStringArray imported_deps;
	PackedStringArray missing_deps;
	if (p_category == "effects" && p_subfolder.is_empty()) {
		const PackedStringArray deps = extract_efkefc_dependencies_from_bytes(bytes);
		const String src_base_dir = ensure_trailing_slash(normalize_slashes(src).get_base_dir());
		for (int64_t i = 0; i < deps.size(); ++i) {
			const String dep_rel = deps[i];
			const String dst_dep = target_dir + dep_rel;
			if (has_path_traversal_segment(dst_dep) || is_rtp_protected_path(dst_dep, true)) {
				continue;
			}
			const String src_dep = resolve_efk_dependency_source_path(src_base_dir, dep_rel);
			if (src_dep.is_empty()) {
				if (!FileAccess::file_exists(dst_dep)) {
					missing_deps.push_back(dep_rel);
				}
				continue;
			}
			if (paths_refer_to_same_file(src_dep, dst_dep)) {
				continue;
			}
			if (FileAccess::file_exists(dst_dep) && !p_overwrite) {
				continue;
			}
			if (copy_binary_file(src_dep, dst_dep)) {
				imported_deps.push_back(dep_rel);
			} else if (!FileAccess::file_exists(dst_dep)) {
				missing_deps.push_back(dep_rel);
			}
		}
	}

	Ref<FileAccess> wf = FileAccess::open(dst_path, FileAccess::WRITE);
	if (wf.is_null()) {
		Error write_err = FileAccess::get_open_error();
		out["error"] = String::utf8("インポート先ファイルの書き込みに失敗しました (Error ") + String::num_int64(static_cast<int64_t>(write_err)) + String::utf8(")。");
		return out;
	}
	if (!bytes.is_empty()) {
		wf->store_buffer(bytes);
	}
	const Error store_err = wf->get_error();
	wf->close();
	if (store_err != OK) {
		out["error"] = String::utf8("インポート先ファイルの書き込み中にエラーが発生しました (Error ") + String::num_int64(static_cast<int64_t>(store_err)) + String::utf8(")。");
		return out;
	}

	out["ok"] = true;
	out["imported_dependencies"] = imported_deps;
	out["missing_dependencies"] = missing_deps;
	return out;
}

String EditorMaterialManager::get_export_base_dir() {
	OS *os = OS::get_singleton();
	if (os == nullptr) {
		return "";
	}
	String dl_dir = os->get_system_dir(OS::SYSTEM_DIR_DOWNLOADS).strip_edges();
	if (dl_dir.is_empty()) {
		return "";
	}
	return ensure_trailing_slash(dl_dir) + String(kExportFolderName) + String("/");
}

Dictionary EditorMaterialManager::export_material(
		const String &p_file_path,
		const String &p_project_root,
		const String &p_category,
		const String &p_subfolder,
		bool p_overwrite) {
	Dictionary out;
	out["ok"] = false;
	out["needs_overwrite"] = false;
	out["dest_path"] = "";
	out["error"] = "";

	if (!is_safe_material_file_path(p_project_root, p_category, p_subfolder, p_file_path)) {
		out["error"] = String::utf8("エクスポート対象ファイルの検証に失敗しました（対象外または RTP フォルダ配下です）。");
		return out;
	}
	if (!FileAccess::file_exists(p_file_path)) {
		out["error"] = String::utf8("エクスポート対象ファイルが見つかりません。");
		return out;
	}

	String base_dir = get_export_base_dir();
	if (base_dir.is_empty()) {
		out["error"] = String::utf8("ダウンロードフォルダのパスを取得できませんでした。ストレージ権限を確認してください。");
		return out;
	}

	String file_name = normalize_slashes(p_file_path).get_file();
	String rel_path = build_relative_material_path(p_category, p_subfolder, file_name);
	if (rel_path.is_empty()) {
		out["error"] = String::utf8("エクスポート先の相対パスを構築できませんでした。");
		return out;
	}

	String dst_path = base_dir + rel_path;
	out["dest_path"] = dst_path;

	if (paths_refer_to_same_file(p_file_path, dst_path)) {
		out["ok"] = true;
		return out;
	}

	if (FileAccess::file_exists(dst_path) && !p_overwrite) {
		out["needs_overwrite"] = true;
		return out;
	}

	String dst_dir = dst_path.get_base_dir();
	Error mk_err = DirAccess::make_dir_recursive_absolute(dst_dir);
	if (mk_err != OK && mk_err != ERR_ALREADY_EXISTS) {
		out["error"] = String::utf8("出力先フォルダの作成に失敗しました。ダウンロードフォルダへの書き込み権限を確認してください (Error ") +
				String::num_int64(static_cast<int64_t>(mk_err)) + String::utf8("): ") + dst_dir;
		return out;
	}

	Ref<FileAccess> rf = FileAccess::open(p_file_path, FileAccess::READ);
	if (rf.is_null()) {
		Error read_err = FileAccess::get_open_error();
		out["error"] = String::utf8("素材ファイルの読み込みに失敗しました (Error ") + String::num_int64(static_cast<int64_t>(read_err)) + String::utf8(")。");
		return out;
	}
	uint64_t src_len = rf->get_length();
	PackedByteArray bytes = (src_len > 0) ? rf->get_buffer(static_cast<int64_t>(src_len)) : PackedByteArray();
	rf->close();

	Ref<FileAccess> wf = FileAccess::open(dst_path, FileAccess::WRITE);
	if (wf.is_null()) {
		Error write_err = FileAccess::get_open_error();
		out["error"] = String::utf8("ダウンロードフォルダへの書き込みに失敗しました。ストレージ権限や空き容量を確認してください (Error ") +
				String::num_int64(static_cast<int64_t>(write_err)) + String::utf8("): ") + dst_path;
		return out;
	}
	if (!bytes.is_empty()) {
		wf->store_buffer(bytes);
	}
	const Error store_err = wf->get_error();
	wf->close();
	if (store_err != OK) {
		out["error"] = String::utf8("ダウンロードフォルダへの書き込み中にエラーが発生しました (Error ") +
				String::num_int64(static_cast<int64_t>(store_err)) + String::utf8("): ") + dst_path;
		return out;
	}

	out["ok"] = true;
	return out;
}

Dictionary EditorMaterialManager::delete_material(
		const String &p_file_path,
		const String &p_project_root,
		const String &p_category,
		const String &p_subfolder) {
	Dictionary out;
	out["ok"] = false;
	out["error"] = "";

	if (is_rtp_protected_path(p_file_path, true) || is_rtp_protected_path(p_project_root, false)) {
		out["error"] = String::utf8("RTP フォルダ配下のファイルは削除できません。");
		return out;
	}
	if (!is_safe_material_file_path(p_project_root, p_category, p_subfolder, p_file_path)) {
		out["error"] = String::utf8("削除対象パスの検証に失敗しました。対象フォルダ外のファイルは削除できません。");
		return out;
	}
	if (!FileAccess::file_exists(p_file_path)) {
		out["error"] = String::utf8("削除対象のファイルは既に存在しません。");
		return out;
	}

	Error rm_err = DirAccess::remove_absolute(p_file_path);
	if (rm_err != OK) {
		out["error"] = String::utf8("ファイルの削除に失敗しました (Error ") + String::num_int64(static_cast<int64_t>(rm_err)) + String::utf8(")。");
		return out;
	}

	// res:// 配下のファイル削除時、残存する .import サイドカーファイルも併せて削除する
	String norm_file = normalize_slashes(p_file_path);
	if (norm_file.begins_with("res://")) {
		String import_sidecar = norm_file + String(".import");
		if (FileAccess::file_exists(import_sidecar)) {
			DirAccess::remove_absolute(import_sidecar);
		}
	}

	out["ok"] = true;
	return out;
}

} // namespace hrpg

#endif // EDITOR_BUILD
