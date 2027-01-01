#ifndef HRPG_EDITOR_MATERIAL_MANAGER_H
#define HRPG_EDITOR_MATERIAL_MANAGER_H

#ifdef EDITOR_BUILD

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_string_array.hpp>
#include <godot_cpp/variant/string.hpp>
#include <godot_cpp/variant/typed_array.hpp>

namespace hrpg {

// エディター専用：プロジェクトデータ内の audios / effects / graphics 素材ファイルの
// 一覧取得・パス検証・RTP保護・インポート・エクスポート・削除を安全に行うコアマネージャ。
class EditorMaterialManager : public godot::RefCounted {
	GDCLASS(EditorMaterialManager, godot::RefCounted)

protected:
	static void _bind_methods();

public:
	EditorMaterialManager() = default;
	~EditorMaterialManager() override = default;

	// 大分類一覧 ("audios", "effects", "graphics") を返す。
	static godot::PackedStringArray get_categories();

	// 指定大分類のサブフォルダ一覧を返す（effects 直下は空文字 ""）。
	static godot::PackedStringArray get_subfolders(const godot::String &p_category);

	// 指定大分類・サブフォルダで許可される拡張子一覧（小文字ドット付き）を返す。
	static godot::PackedStringArray get_allowed_extensions(
			const godot::String &p_category,
			const godot::String &p_subfolder);

	// 指定大分類・サブフォルダが仕様上の対象フォルダかを検証する。
	static bool is_valid_category_subfolder(
			const godot::String &p_category,
			const godot::String &p_subfolder);

	// ファイル名またはパスの拡張子が指定フォルダで許可されているかを判定する（大文字小文字区別なし）。
	static bool is_allowed_extension(
			const godot::String &p_category,
			const godot::String &p_subfolder,
			const godot::String &p_file_name_or_path);

	// パスのディレクトリセグメントに "rtp"（大文字小文字区別なし）が含まれるかを判定する。
	// p_path_is_file == true の場合は親ディレクトリ部分（およびファイル以外の全セグメント）を検査する。
	static bool is_rtp_protected_path(const godot::String &p_path, bool p_path_is_file = false);

	// プロジェクトルートと大分類・サブフォルダから対象ディレクトリパスを解決する。
	// 不正な指定または RTP 保護対象の場合は空文字を返す。
	static godot::String resolve_target_dir(
			const godot::String &p_project_root,
			const godot::String &p_category,
			const godot::String &p_subfolder);

	// プロジェクトルートからの相対パス（例: "audios/bgm/battle.ogg", "effects/slash.efkefc"）を返す。
	static godot::String build_relative_material_path(
			const godot::String &p_category,
			const godot::String &p_subfolder,
			const godot::String &p_file_name);

	// 指定ファイルパスが対象フォルダ直下の安全な操作対象かを厳格に検証する。
	static bool is_safe_material_file_path(
			const godot::String &p_project_root,
			const godot::String &p_category,
			const godot::String &p_subfolder,
			const godot::String &p_file_path);

	// 指定フォルダ内の許可拡張子素材ファイル一覧を取得する（未存在時は空配列）。
	// 各要素: { "file_name", "full_path", "rel_path", "size_bytes", "modified_time" }
	static godot::TypedArray<godot::Dictionary> list_materials(
			const godot::String &p_project_root,
			const godot::String &p_category,
			const godot::String &p_subfolder);

	// .efkefc / .efk ファイル内に記載された関連素材（Texture / Material / Model）の相対パス一覧を抽出する。
	static godot::PackedStringArray extract_efkefc_dependencies(const godot::String &p_efkefc_path);

	// 外部ファイルを指定フォルダへインポートする。
	// effects 直下 (.efkefc) の場合は、インポート元の相対位置にある関連素材 (Texture / Material / Model) も自動インポートする。
	// 返り値: { "ok", "needs_overwrite", "dest_path", "file_name", "error", "imported_dependencies", "missing_dependencies" }
	static godot::Dictionary import_material(
			const godot::String &p_source_path,
			const godot::String &p_project_root,
			const godot::String &p_category,
			const godot::String &p_subfolder,
			bool p_overwrite = false);

	// エクスポート先ベースフォルダ (<Downloads>/MrHRPGSMaterial) を返す。取得不可時は空文字。
	static godot::String get_export_base_dir();

	// 素材ファイルを <Downloads>/MrHRPGSMaterial/<rel_path> へエクスポートする。
	// 返り値: { "ok", "needs_overwrite", "dest_path", "error" }
	static godot::Dictionary export_material(
			const godot::String &p_file_path,
			const godot::String &p_project_root,
			const godot::String &p_category,
			const godot::String &p_subfolder,
			bool p_overwrite = false);

	// 指定素材ファイルを厳格なパス検証のうえで削除する。
	// 返り値: { "ok", "error" }
	static godot::Dictionary delete_material(
			const godot::String &p_file_path,
			const godot::String &p_project_root,
			const godot::String &p_category,
			const godot::String &p_subfolder);
};

} // namespace hrpg

#endif // EDITOR_BUILD

#endif // HRPG_EDITOR_MATERIAL_MANAGER_H
