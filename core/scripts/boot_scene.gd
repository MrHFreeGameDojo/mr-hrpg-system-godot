extends Control

## 起動時のエントリーポイント分岐シーン。
## エディター用ビルド（エディター専用リソースが存在し、かつプレイヤー専用フラグが立っていない場合）は
## エディター側タイトル画面へ、プレイヤー専用ランタイムビルドの場合は即座にゲーム側タイトル画面へ遷移する。


func _ready() -> void:
	VirtualGameDataLoader.initialize_if_needed()
	GameOptionsManager.ensure_initialized(BuildMode.is_player_runtime_build())
	var next_scene := BuildMode.get_entry_scene_path()
	get_tree().change_scene_to_file.call_deferred(next_scene)
