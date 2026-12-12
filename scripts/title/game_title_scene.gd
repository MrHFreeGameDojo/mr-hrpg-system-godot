extends Control

## ゲーム側のタイトル画面コントローラ。
## 「ニューゲーム」「ロードゲーム」「ゲーム終了（エディター画面に戻る / アプリ終了）」を提供する。
## この画面へ移動するたびにゲームオブジェクト (MapRuntimeSession) を再生成し、
## 未セーブ時のレベル・経験値・所持品・変数・フラグ等を確実に初期化する。

const EDITOR_TITLE_SCENE_PATH := "res://scenes/title/title_scene.tscn"
const MAP_SCENE_PATH := "res://scenes/map/map_prototype_scene.tscn"

@onready var title_label: Label = $CenterContainer/PanelContainer/Margin/VBoxContainer/TitleLabel
@onready var subtitle_label: Label = $CenterContainer/PanelContainer/Margin/VBoxContainer/SubtitleLabel
@onready var new_game_button: Button = $CenterContainer/PanelContainer/Margin/VBoxContainer/NewGameButton
@onready var load_game_button: Button = $CenterContainer/PanelContainer/Margin/VBoxContainer/LoadGameButton
@onready var quit_game_button: Button = $CenterContainer/PanelContainer/Margin/VBoxContainer/QuitGameButton
@onready var status_label: Label = $CenterContainer/PanelContainer/Margin/VBoxContainer/StatusLabel

var _load_dialog: AcceptDialog = null
var _load_slots_box: VBoxContainer = null
var _quit_dialog: AcceptDialog = null


func _ready() -> void:
	# ゲーム側のタイトル画面へ移動するたびにゲームオブジェクトを完全再生成する
	var session := GameSessionManager.recreate_game_session()
	GameSessionManager.launched_from_game_title = true

	_refresh_game_title_header()
	_play_title_bgm()
	_setup_dialogs()

	new_game_button.pressed.connect(_on_new_game_pressed)
	load_game_button.pressed.connect(_on_load_game_pressed)
	quit_game_button.pressed.connect(_on_quit_game_pressed)

	# セーブデータの有無を確認して案内を表示
	var save_count := _count_existing_saves(session)
	if save_count > 0:
		status_label.text = "セーブデータ: %d 件利用可能（未セーブ状態はリセット済み）" % save_count
	else:
		status_label.text = "セーブデータはまだありません。「ニューゲーム」で開始できます。"

	new_game_button.grab_focus()


func _refresh_game_title_header() -> void:
	var game_title := DatabaseStorage.get_active_game_name()
	var sys_db := DatabaseStorage.load_database(DatabaseStorage.SYSTEM_DB_FILE) as GameSystemDatabase
	if sys_db != null and not sys_db.game_name.strip_edges().is_empty():
		game_title = sys_db.game_name.strip_edges()
	title_label.text = game_title if not game_title.is_empty() else "MrHRPG Game"
	subtitle_label.text = "データフォルダ: %s" % DatabaseStorage.get_active_game_id()


func _play_title_bgm() -> void:
	AudioManager.invalidate_database_caches()
	AudioManager.stop_bgs()
	AudioManager.stop_me(false)
	var sys_db := DatabaseStorage.load_database(DatabaseStorage.SYSTEM_DB_FILE) as GameSystemDatabase
	var title_bgm_id := sys_db.title_bgm_id.strip_edges() if sys_db != null else ""
	if title_bgm_id.is_empty() or title_bgm_id == AudioManager.NONE_AUDIO_ID:
		AudioManager.stop_bgm()
	else:
		AudioManager.play_bgm(title_bgm_id, true)


func _count_existing_saves(session: MapRuntimeSession) -> int:
	if session == null:
		return 0
	var count := 0
	for slot_idx in range(1, MapRuntimeSession.SAVE_SLOT_COUNT + 1):
		if bool(session.get_slot_summary(slot_idx).get("exists", false)):
			count += 1
	return count


func _setup_dialogs() -> void:
	# ロードゲームダイアログ
	_load_dialog = AcceptDialog.new()
	_load_dialog.title = "ロードゲーム — セーブスロット選択"
	_load_dialog.ok_button_text = "閉じる"

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(560, 360)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_load_dialog.add_child(scroll)

	_load_slots_box = VBoxContainer.new()
	_load_slots_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_load_slots_box.add_theme_constant_override("separation", 8)
	scroll.add_child(_load_slots_box)
	add_child(_load_dialog)

	# ゲーム終了ダイアログ（エディター画面に戻る / アプリ終了 の2択）
	_quit_dialog = AcceptDialog.new()
	_quit_dialog.title = "ゲーム終了"
	_quit_dialog.dialog_text = "終了方法を選択してください。"
	_quit_dialog.ok_button_text = "キャンセル"
	_quit_dialog.add_button("エディター画面に戻る", false, "to_editor")
	_quit_dialog.add_button("アプリ終了", false, "quit_app")
	_quit_dialog.custom_action.connect(func(action_name: StringName) -> void:
		if action_name == &"to_editor":
			_quit_dialog.hide()
			AudioManager.stop_all_audio()
			GameSessionManager.launched_from_game_title = false
			get_tree().change_scene_to_file(EDITOR_TITLE_SCENE_PATH)
		elif action_name == &"quit_app":
			get_tree().quit()
	)
	add_child(_quit_dialog)


func _rebuild_load_slot_list() -> void:
	if _load_slots_box == null:
		return
	for child in _load_slots_box.get_children():
		child.queue_free()

	var session := GameSessionManager.get_or_create_session()
	var dir_lbl := Label.new()
	dir_lbl.text = "保存先: %s" % session.get_save_dir()
	dir_lbl.add_theme_font_size_override("font_size", 12)
	dir_lbl.modulate = Color(0.74, 0.84, 0.96)
	_load_slots_box.add_child(dir_lbl)

	for slot_idx in range(1, MapRuntimeSession.SAVE_SLOT_COUNT + 1):
		var summary := session.get_slot_summary(slot_idx)
		var exists := bool(summary.get("exists", false))

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_load_slots_box.add_child(card)

		var pad := MarginContainer.new()
		pad.add_theme_constant_override("margin_left", 12)
		pad.add_theme_constant_override("margin_top", 8)
		pad.add_theme_constant_override("margin_right", 12)
		pad.add_theme_constant_override("margin_bottom", 8)
		card.add_child(pad)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		pad.add_child(row)

		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(vb)

		var head := Label.new()
		head.text = "スロット %d%s" % [slot_idx, ("  —  " + str(summary.get("saved_at", ""))) if exists else "  —  （空きスロット）"]
		head.add_theme_color_override("font_color", Color(1.0, 0.94, 0.72) if exists else Color(0.68, 0.74, 0.82))
		vb.add_child(head)

		if exists:
			var party_parts := PackedStringArray()
			for p_entry in summary.get("party", []):
				if typeof(p_entry) == TYPE_DICTIONARY:
					party_parts.push_back("%s Lv.%d" % [str(p_entry.get("display_name", "")), int(p_entry.get("level", 1))])
			var info := Label.new()
			info.text = "場所: %s | 所持金: %d G | 時間: %s\n%s" % [
				str(summary.get("map_name", "")),
				int(summary.get("gold", 0)),
				MapRuntimeSession.format_play_time(float(summary.get("play_time_seconds", 0))),
				" / ".join(party_parts),
			]
			info.add_theme_font_size_override("font_size", 12)
			info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			vb.add_child(info)

		var load_btn := Button.new()
		load_btn.text = "ロード"
		load_btn.custom_minimum_size = Vector2(96, 38)
		load_btn.disabled = not exists
		var target_slot := slot_idx
		load_btn.pressed.connect(func() -> void:
			_execute_load_slot(target_slot)
		)
		row.add_child(load_btn)


func _execute_load_slot(slot_idx: int) -> void:
	var res := GameSessionManager.prepare_load_game(slot_idx)
	if not bool(res.get("ok", false)):
		status_label.text = str(res.get("message", "ロードに失敗しました。"))
		return
	if _load_dialog != null:
		_load_dialog.hide()
	AudioManager.stop_all_audio()
	get_tree().change_scene_to_file(MAP_SCENE_PATH)


func _on_new_game_pressed() -> void:
	AudioManager.stop_all_audio()
	GameSessionManager.prepare_new_game()
	get_tree().change_scene_to_file(MAP_SCENE_PATH)


func _on_load_game_pressed() -> void:
	_rebuild_load_slot_list()
	if _load_dialog != null:
		_load_dialog.reset_size()
		_load_dialog.popup_centered()


func _on_quit_game_pressed() -> void:
	if _quit_dialog != null:
		_quit_dialog.popup_centered()
