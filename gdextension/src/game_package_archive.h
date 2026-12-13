#ifndef HRPG_GAME_PACKAGE_ARCHIVE_H
#define HRPG_GAME_PACKAGE_ARCHIVE_H

#include <cstdint>
#include <string>
#include <unordered_map>
#include <vector>

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/classes/resource.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/packed_string_array.hpp>
#include <godot_cpp/variant/string.hpp>

namespace hrpg {

// 暗号化ゲームデータパッケージ (.hrpgpak) の読み込み・復号、およびビルド種別判定を行うランタイム共通クラス。
// プレイヤー用ビルド (editor_build=no) でも利用可能で、読み取り専用 API のみを提供する。
class GamePackageArchive : public godot::RefCounted {
	GDCLASS(GamePackageArchive, godot::RefCounted)

public:
	static constexpr uint32_t FORMAT_VERSION = 1;

private:
	struct EntryMeta {
		uint64_t offset = 0;
		uint64_t size = 0;
		uint32_t checksum = 0;
		uint32_t nonce_seed = 0;
	};

	godot::String package_path;
	godot::PackedByteArray raw_buffer;
	bool opened = false;
	uint8_t derived_key[32] = {};
	uint8_t base_nonce[12] = {};
	std::vector<std::string> ordered_paths;
	std::unordered_map<std::string, EntryMeta> entries;

	bool parse_buffer(const godot::PackedByteArray &p_bytes, const godot::String &p_passphrase);

protected:
	static void _bind_methods();

public:
	GamePackageArchive() = default;
	~GamePackageArchive() override = default;

	// C++ コンパイル時の EDITOR_BUILD 定義有無を返す（エディター用ビルド=true / プレイヤー用ビルド=false）。
	static bool is_editor_build();
	static godot::String get_build_variant();

	// 仮想パスを正規化する（区切り統一、先頭スラッシュ除去、相対トラバーサル排除）。
	static godot::String normalize_virtual_path(const godot::String &p_path);

	bool open_package(const godot::String &p_package_path, const godot::String &p_passphrase = "");
	bool open_package_from_buffer(const godot::PackedByteArray &p_bytes, const godot::String &p_passphrase = "");
	void close_package();

	bool is_open() const;
	godot::String get_package_path() const;
	godot::PackedStringArray list_files() const;
	bool has_file(const godot::String &p_virtual_path) const;
	godot::PackedByteArray read_file(const godot::String &p_virtual_path) const;
	godot::String read_text_file(const godot::String &p_virtual_path) const;
	godot::Dictionary get_manifest() const;
};

#ifdef EDITOR_BUILD

// エディター用ビルド (editor_build=yes) 専用クラス。
// 暗号化パッケージ出力、データ書き込み・DB保存処理、商用禁則素材スキャン処理を集約し、
// プレイヤー用ビルド (editor_build=no) のバイナリからはプリプロセッサで完全に除外する。
class EditorPackageBuilder : public godot::RefCounted {
	GDCLASS(EditorPackageBuilder, godot::RefCounted)

private:
	struct PendingEntry {
		std::string virtual_path;
		godot::PackedByteArray data;
	};

	std::vector<PendingEntry> pending_entries;
	std::unordered_map<std::string, size_t> path_to_index;

protected:
	static void _bind_methods();

public:
	EditorPackageBuilder() = default;
	~EditorPackageBuilder() override = default;

	void clear();
	bool add_file_from_disk(const godot::String &p_virtual_path, const godot::String &p_disk_path);
	bool add_file_bytes(const godot::String &p_virtual_path, const godot::PackedByteArray &p_bytes);
	int32_t get_entry_count() const;
	godot::PackedStringArray get_virtual_paths() const;

	// 登録済みファイルを単一の暗号化パッケージ (.hrpgpak) として出力する。
	godot::Dictionary build_package(const godot::String &p_output_path, const godot::String &p_passphrase = "");

	// エディター専用のファイル・データベース書き込み API
	static godot::Dictionary write_text_file(const godot::String &p_path, const godot::String &p_content);
	static godot::Dictionary write_binary_file(const godot::String &p_path, const godot::PackedByteArray &p_bytes);
	static godot::Dictionary save_database_resource(const godot::Ref<godot::Resource> &p_resource, const godot::String &p_path);

	// 商用禁則素材参照（既定: rtp/notprodact）を高速スキャンする（resources/rtp 配下・ライセンスフォルダ等は自動除外）。
	static godot::Array scan_forbidden_references(
			const godot::PackedStringArray &p_root_dirs,
			const godot::String &p_keyword = "rtp/notprodact",
			bool p_include_scripts = false);
};

#endif // EDITOR_BUILD

} // namespace hrpg

#endif // HRPG_GAME_PACKAGE_ARCHIVE_H
