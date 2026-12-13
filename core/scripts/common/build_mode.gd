extends RefCounted
class_name BuildMode

## エディター用ビルド / プレイヤー専用ランタイムビルドの判定を一元管理する共通ヘルパー。
## 共通 (core/) 側からエディター (editor/) 側への静的参照 (preload 等) を持たず、
## フィーチャータグ・C++ GDExtension のコンパイル定義・エディターシーン存在有無で安全に分岐する。

const EDITOR_TITLE_SCENE_PATH := "res://editor/scenes/title_scene.tscn"
const GAME_TITLE_SCENE_PATH := "res://core/scenes/title/game_title_scene.tscn"
const MAP_EDITOR_SCENE_PATH := "res://editor/scenes/map_editor_scene.tscn"
const DATABASE_EDITOR_SCENE_PATH := "res://editor/scenes/database_editor_scene.tscn"

# 自動テストからビルド種別を切り替えて検証するためのオーバーライド（null = 通常自動判定）
static var _test_player_runtime_override: Variant = null


## テスト用オーバーライドを設定する（true=プレイヤー版扱い / false=エディター版扱い / null=解除）。
static func set_player_runtime_override_for_test(enabled: Variant) -> void:
	_test_player_runtime_override = enabled


## テスト用オーバーライドを解除する。
static func clear_test_override() -> void:
	_test_player_runtime_override = null


## プレイヤー専用ランタイムビルドとして動作中かどうかを返す。
## エディター起動時やエディターからのテストプレイ時は false、
## プレイヤー用エクスポート（または editor/ 除外・runtime GDExtension 構成）時は true を返す。
static func is_player_runtime_build() -> bool:
	if _test_player_runtime_override != null:
		return bool(_test_player_runtime_override)

	if OS.has_feature("player_build"):
		return true

	if ClassDB.class_exists(&"GamePackageArchive"):
		if not bool(ClassDB.class_call_static(&"GamePackageArchive", &"is_editor_build")):
			return true

	if not has_editor_resources():
		return true

	return false


## エディター機能（エディター画面・DB編集・ゲーム出力等）が利用可能かどうかを返す。
static func is_editor_available() -> bool:
	return not is_player_runtime_build()


## エディター専用シーンがプロジェクト内に存在するかを確認する（静的 preload 不使用）。
static func has_editor_resources() -> bool:
	return ResourceLoader.exists(EDITOR_TITLE_SCENE_PATH) or FileAccess.file_exists(EDITOR_TITLE_SCENE_PATH)


## C++ GDExtension がエディター用ビルド (EDITOR_BUILD) かどうかを返す。
static func is_native_editor_build() -> bool:
	if not ClassDB.class_exists(&"GamePackageArchive"):
		return false
	return bool(ClassDB.class_call_static(&"GamePackageArchive", &"is_editor_build"))


## 起動時に最初に遷移すべきタイトルシーンパスを返す。
static func get_entry_scene_path() -> String:
	if is_editor_available():
		return EDITOR_TITLE_SCENE_PATH
	return GAME_TITLE_SCENE_PATH
