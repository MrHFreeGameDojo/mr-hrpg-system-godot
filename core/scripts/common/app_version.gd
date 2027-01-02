extends RefCounted
class_name AppVersion

## アプリケーション (MrHRPGSystem) 自体のバージョン情報を一元管理する共通クラス。
## タイトル画面表示用のバージョンと、内部識別・比較・メタデータ用のバージョンを分けて保持する。

## アプリ名
const APP_NAME := "MrHRPGSystem"
## タイトル画面表示用のアプリバージョン
const DISPLAY_VERSION := "Ver.0.0.15"
## 内部識別・ビルド管理用のバージョン (例: 0.0.0.1)
const IDENTIFIER_VERSION := "0.0.0.15"


## タイトル画面表示用のアプリバージョン文字列を返す。
static func get_display_version() -> String:
	return DISPLAY_VERSION


## 識別用のバージョン文字列を返す。
static func get_identifier_version() -> String:
	return IDENTIFIER_VERSION


## プロジェクト設定 (application/config/version) に設定されたバージョンを返す（未設定時は IDENTIFIER_VERSION）。
static func get_project_version() -> String:
	var configured := str(ProjectSettings.get_setting("application/config/version", "")).strip_edges()
	return configured if not configured.is_empty() else IDENTIFIER_VERSION


## タイトル画面の右下隅に表示するためのテキストを返す。
static func get_title_corner_text() -> String:
	return "%s %s\nID: %s" % [APP_NAME, DISPLAY_VERSION, IDENTIFIER_VERSION]


## 識別用バージョン文字列 ("0.0.0.1" や "Ver.1.2.3" 等) を数値配列 [major, minor, patch, build] へ分解する。
static func parse_identifier_parts(version_text: String = IDENTIFIER_VERSION) -> PackedInt32Array:
	var parts := PackedInt32Array()
	var started := false
	for raw_token: String in version_text.strip_edges().split("."):
		var token := raw_token.strip_edges()
		if token.is_empty():
			if started:
				parts.push_back(0)
			continue
		if token.is_valid_int():
			started = true
			parts.push_back(token.to_int())
			continue
		# 先頭トークンに "Ver" / "v1" 等が付与されている場合は、先頭非数値接頭辞をスキップして数値部を取り出す
		if not started:
			var digits := ""
			var in_digits := false
			for i in range(token.length()):
				var ch := token[i]
				if ch >= "0" and ch <= "9":
					digits += ch
					in_digits = true
				elif in_digits:
					break
			if not digits.is_empty() and digits.is_valid_int():
				started = true
				parts.push_back(digits.to_int())
			continue
		# 数値部開始後に "beta" 等の非数値サフィックスが来た場合は打ち切る
		break
	return parts


## 2つの識別用バージョン文字列を比較する（a < b なら -1、a == b なら 0、a > b なら 1）。
static func compare_identifier_versions(version_a: String, version_b: String) -> int:
	var parts_a := parse_identifier_parts(version_a)
	var parts_b := parse_identifier_parts(version_b)
	var max_len := maxi(parts_a.size(), parts_b.size())
	for i in range(max_len):
		var val_a := parts_a[i] if i < parts_a.size() else 0
		var val_b := parts_b[i] if i < parts_b.size() else 0
		if val_a < val_b:
			return -1
		if val_a > val_b:
			return 1
	return 0
