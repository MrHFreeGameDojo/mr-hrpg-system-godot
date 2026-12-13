#ifndef HRPG_EDITOR_ANDROID_APK_TOOLS_H
#define HRPG_EDITOR_ANDROID_APK_TOOLS_H

#ifdef EDITOR_BUILD

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/string.hpp>

namespace hrpg {

// エディター専用：制作者ごとの Android キーストア (.hrpgks) 生成・読込、
// AndroidManifest.xml / resources.arsc のパッケージID・アプリ名書き換え、
// および ZIP アラインメント・APK Signature Scheme v2 署名をプラットフォーム非依存 (Windows / Android) で実行する。
class EditorAndroidApkTools : public godot::RefCounted {
	GDCLASS(EditorAndroidApkTools, godot::RefCounted)

protected:
	static void _bind_methods();

public:
	EditorAndroidApkTools() = default;
	~EditorAndroidApkTools() override = default;

	// パッケージID (URL逆ドメイン形式) の妥当性を検証する。
	static bool is_valid_package_id(const godot::String &p_package_id);

	// 制作者用暗号化キーストア (.hrpgks) を RSA-2048 + 自己署名 X.509 証明書で生成する（外部 keytool 不要）。
	static godot::Dictionary create_creator_keystore(
			const godot::String &p_output_path,
			const godot::String &p_package_id,
			const godot::String &p_app_name,
			const godot::String &p_alias,
			const godot::String &p_passphrase,
			int32_t p_validity_days = 10000);

	// 制作者用キーストア (.hrpgks) を復号してメタ情報を確認する。
	static godot::Dictionary inspect_creator_keystore(
			const godot::String &p_keystore_path,
			const godot::String &p_passphrase);

	// バイナリ AndroidManifest.xml (AXML) のパッケージIDおよびアプリ名を書き換える。
	static godot::PackedByteArray patch_android_manifest_axml(
			const godot::PackedByteArray &p_axml_bytes,
			const godot::String &p_new_package_id,
			const godot::String &p_new_app_name = "");

	// バイナリ resources.arsc のアプリ名およびパッケージ名を書き換える。
	static godot::PackedByteArray patch_android_resources_arsc(
			const godot::PackedByteArray &p_arsc_bytes,
			const godot::String &p_new_app_name,
			const godot::String &p_old_app_name = "MrHRPG Game",
			const godot::String &p_new_package_id = "",
			uint32_t p_label_res_id = 0);

	// ベース APK に extra_entries (virtual_path -> PackedByteArray) を組み込み、
	// パッケージID/アプリ名書き換え・4B/4KBアラインメント・APK v2 署名 (または未署名出力) を行う。
	// p_sign_mode: "native_hrpgks" | "unsigned"
	static godot::Dictionary build_and_sign_apk(
			const godot::String &p_base_apk_path,
			const godot::String &p_output_apk_path,
			const godot::Dictionary &p_extra_entries,
			const godot::String &p_new_package_id = "",
			const godot::String &p_new_app_name = "",
			const godot::String &p_keystore_path = "",
			const godot::String &p_alias = "",
			const godot::String &p_passphrase = "",
			const godot::String &p_sign_mode = "native_hrpgks");
};

} // namespace hrpg

#endif // EDITOR_BUILD

#endif // HRPG_EDITOR_ANDROID_APK_TOOLS_H
