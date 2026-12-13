extends Control

## ゲーム側のタイトル画面コントローラ。
## 「ニューゲーム」「ロードゲーム」「クレジット」「ゲーム終了」を提供する。
## この画面へ移動するたびにゲームオブジェクト (MapRuntimeSession) を再生成し、
## 未セーブ時のレベル・経験値・所持品・変数・フラグ等を確実に初期化する。
## プレイヤー用ビルド時は開発用確認ダイアログ（全アイテム入手確認）やエディター復帰選択肢を非表示にする。

const MAP_SCENE_PATH := "res://core/scenes/map/map_prototype_scene.tscn"
const MRH_LICENSE_PATH := "res://resources/license_MrH/MrHRPGSystem_License.txt"
const MPLUS_LICENSE_PATH := "res://resources/license_MrH/Mplus_OFL.txt"
const LICENSE_DIR_PATH := "res://resources/license/"
const MIT_LICENSE_PATH := "res://resources/license/MIT_License.txt"
const COPYRIGHT_PATH := "res://resources/license/COPYRIGHT.txt"

@onready var menu_vbox: VBoxContainer = $CenterContainer/PanelContainer/Margin/VBoxContainer
@onready var title_label: Label = $CenterContainer/PanelContainer/Margin/VBoxContainer/TitleLabel
@onready var subtitle_label: Label = $CenterContainer/PanelContainer/Margin/VBoxContainer/SubtitleLabel
@onready var new_game_button: Button = $CenterContainer/PanelContainer/Margin/VBoxContainer/NewGameButton
@onready var load_game_button: Button = $CenterContainer/PanelContainer/Margin/VBoxContainer/LoadGameButton
@onready var quit_game_button: Button = $CenterContainer/PanelContainer/Margin/VBoxContainer/QuitGameButton
@onready var status_label: Label = $CenterContainer/PanelContainer/Margin/VBoxContainer/StatusLabel

var _load_dialog: AcceptDialog = null
var _load_slots_box: VBoxContainer = null
var _new_game_dialog: AcceptDialog = null
var _quit_dialog: AcceptDialog = null
var _credits_button: Button = null
var _credits_dialog: AcceptDialog = null
var _credits_text_view: RichTextLabel = null
var _credits_mrh_line: int = 0
var _credits_mplus_line: int = 0
var _credits_mit_line: int = 0
var _credits_copyright_line: int = 0


func _ready() -> void:
	VirtualGameDataLoader.initialize_if_needed()

	# ゲーム側のタイトル画面へ移動するたびにゲームオブジェクトを完全再生成する
	var session := GameSessionManager.recreate_game_session(not BuildMode.is_player_runtime_build())
	GameSessionManager.launched_from_game_title = true

	_refresh_game_title_header()
	_play_title_bgm()
	_setup_credits_ui()
	_setup_dialogs()

	new_game_button.pressed.connect(_on_new_game_pressed)
	load_game_button.pressed.connect(_on_load_game_pressed)
	quit_game_button.pressed.connect(_on_quit_game_pressed)

	# セーブデータの有無を確認して案内を表示
	var save_count := _count_existing_saves(session)
	if save_count > 0:
		if BuildMode.is_player_runtime_build():
			status_label.text = "セーブデータ: %d 件利用可能" % save_count
		else:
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

	if BuildMode.is_player_runtime_build():
		subtitle_label.visible = false
	else:
		subtitle_label.visible = true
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


func _setup_credits_ui() -> void:
	if menu_vbox != null and quit_game_button != null:
		_credits_button = Button.new()
		_credits_button.name = "CreditsButton"
		_credits_button.text = "クレジット"
		_credits_button.custom_minimum_size = Vector2(0, 44)
		_credits_button.add_theme_font_size_override("font_size", 16)
		_credits_button.pressed.connect(_on_credits_pressed)
		menu_vbox.add_child(_credits_button)
		menu_vbox.move_child(_credits_button, quit_game_button.get_index())

	_credits_dialog = AcceptDialog.new()
	_credits_dialog.title = "クレジット / 権利表記"
	_credits_dialog.ok_button_text = "閉じる"

	var vb := VBoxContainer.new()
	vb.custom_minimum_size = Vector2(760, 460)
	vb.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	vb.add_theme_constant_override("separation", 8)

	var jump_row := HBoxContainer.new()
	jump_row.add_theme_constant_override("separation", 6)

	var jump_staff_btn := Button.new()
	jump_staff_btn.text = "スタッフロール (先頭)"
	jump_staff_btn.pressed.connect(func() -> void:
		if _credits_text_view != null:
			_credits_text_view.scroll_to_line(0)
	)
	jump_row.add_child(jump_staff_btn)

	var jump_mrh_btn := Button.new()
	jump_mrh_btn.text = "MrHRPGSystem"
	jump_mrh_btn.pressed.connect(func() -> void:
		if _credits_text_view != null:
			_credits_text_view.scroll_to_line(_credits_mrh_line)
	)
	jump_row.add_child(jump_mrh_btn)

	var jump_mplus_btn := Button.new()
	jump_mplus_btn.text = "Mplus_OFL"
	jump_mplus_btn.pressed.connect(func() -> void:
		if _credits_text_view != null:
			_credits_text_view.scroll_to_line(_credits_mplus_line)
	)
	jump_row.add_child(jump_mplus_btn)

	var jump_mit_btn := Button.new()
	jump_mit_btn.text = "MIT_License"
	jump_mit_btn.pressed.connect(func() -> void:
		if _credits_text_view != null:
			_credits_text_view.scroll_to_line(_credits_mit_line)
	)
	jump_row.add_child(jump_mit_btn)

	var jump_copy_btn := Button.new()
	jump_copy_btn.text = "COPYRIGHT"
	jump_copy_btn.pressed.connect(func() -> void:
		if _credits_text_view != null:
			_credits_text_view.scroll_to_line(_credits_copyright_line)
	)
	jump_row.add_child(jump_copy_btn)

	var hint_lbl := Label.new()
	hint_lbl.text = "※ スクロールで各権利表記を閲覧できます"
	hint_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint_lbl.modulate = Color(0.74, 0.84, 0.96)
	jump_row.add_child(hint_lbl)
	vb.add_child(jump_row)

	var text_panel := PanelContainer.new()
	text_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(text_panel)

	_credits_text_view = RichTextLabel.new()
	_credits_text_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_credits_text_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_credits_text_view.bbcode_enabled = false
	_credits_text_view.scroll_active = true
	_credits_text_view.selection_enabled = false
	_credits_text_view.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_credits_text_view.add_theme_font_size_override("normal_font_size", 13)
	text_panel.add_child(_credits_text_view)

	_credits_dialog.add_child(vb)
	add_child(_credits_dialog)


func _load_license_text(path: String) -> String:
	if not FileAccess.file_exists(path):
		return "(ライセンスファイルが見つかりません: %s)" % path
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return "(ライセンスファイルを開けませんでした: %s)" % path
	var content := f.get_as_text()
	f.close()
	return content


func _collect_license_folder_paths() -> PackedStringArray:
	var paths := PackedStringArray()
	var seen := {}
	for default_path: String in [MIT_LICENSE_PATH, COPYRIGHT_PATH]:
		if FileAccess.file_exists(default_path):
			paths.push_back(default_path)
			seen[default_path] = true

	var extra := PackedStringArray()
	var dir := DirAccess.open(LICENSE_DIR_PATH)
	if dir != null:
		dir.include_hidden = false
		dir.include_navigational = false
		dir.list_dir_begin()
		var fname := dir.get_next()
		while not fname.is_empty():
			if not dir.current_is_dir() and not fname.ends_with(".import") and not fname.ends_with(".uid"):
				var full_path := LICENSE_DIR_PATH + fname
				if not seen.has(full_path):
					extra.push_back(full_path)
					seen[full_path] = true
			fname = dir.get_next()
		dir.list_dir_end()
	extra.sort()
	for p: String in extra:
		paths.push_back(p)
	return paths


func _format_staff_roll_credits_text() -> String:
	var db := DatabaseStorage.load_staff_roll_database()
	if db == null or db.staff_rolls.is_empty():
		return ""
	var lines := PackedStringArray()
	for sr: StaffRollData in db.staff_rolls:
		if sr == null:
			continue
		var sr_title := sr.display_name.strip_edges()
		if sr_title.is_empty():
			sr_title = sr.staff_roll_id.strip_edges()
		if sr_title.is_empty():
			sr_title = "スタッフロール"
		if not lines.is_empty():
			lines.push_back("")
			lines.push_back("----------------------------------------------------------------------")
		lines.push_back("■ %s" % sr_title)
		for sec: StaffRollSectionData in sr.sections:
			if sec == null:
				continue
			var sec_title := sec.section_title.strip_edges()
			if not sec_title.is_empty():
				lines.push_back("")
				lines.push_back("【%s】" % sec_title)
			for it: StaffRollItemData in sec.items:
				if it == null:
					continue
				var header_parts := PackedStringArray()
				if not it.site_name.strip_edges().is_empty():
					header_parts.push_back(it.site_name.strip_edges())
				if not it.person_name.strip_edges().is_empty():
					header_parts.push_back(it.person_name.strip_edges())
				if not header_parts.is_empty():
					lines.push_back("  " + " / ".join(header_parts))
				if not it.url.strip_edges().is_empty():
					lines.push_back("  " + it.url.strip_edges())
				if not it.notes.strip_edges().is_empty():
					for note_line: String in it.notes.replace("\r\n", "\n").replace("\r", "\n").split("\n"):
						lines.push_back("  " + note_line)
				lines.push_back("")
	return "\n".join(lines).strip_edges()


func build_game_credits_text() -> String:
	var sep := "======================================================================"
	var full_text := ""
	_credits_mrh_line = 0
	_credits_mplus_line = 0
	_credits_mit_line = 0
	_credits_copyright_line = 0

	# 1. スタッフロールDBで指定されたデータ内の権利表記
	var staff_roll_text := _format_staff_roll_credits_text()
	if not staff_roll_text.is_empty():
		full_text += "%s\nスタッフロール / ゲーム権利表記\n%s\n%s" % [sep, sep, staff_roll_text]

	# 2. 従来のライセンスフォルダ群 (resources/license_MrH/, resources/license/)
	var entries: Array[Dictionary] = [
		{ "title": "license_MrH/MrHRPGSystem_License.txt", "path": MRH_LICENSE_PATH },
		{ "title": "license_MrH/Mplus_OFL.txt", "path": MPLUS_LICENSE_PATH },
	]
	for p: String in _collect_license_folder_paths():
		entries.append({ "title": "license/" + p.get_file(), "path": p })

	for entry: Dictionary in entries:
		var title := str(entry.get("title", ""))
		var path := str(entry.get("path", ""))
		if not full_text.is_empty():
			full_text += "\n\n\n"
		var start_line := full_text.count("\n")
		if path == MRH_LICENSE_PATH:
			_credits_mrh_line = start_line
		elif path == MPLUS_LICENSE_PATH:
			_credits_mplus_line = start_line
		elif path == MIT_LICENSE_PATH:
			_credits_mit_line = start_line
		elif path == COPYRIGHT_PATH:
			_credits_copyright_line = start_line

		var body := _load_license_text(path).strip_edges()
		full_text += "%s\n%s\n%s\n%s" % [sep, title, sep, body]

	return full_text


func _on_credits_pressed() -> void:
	if _credits_text_view != null:
		_credits_text_view.text = build_game_credits_text()
		_credits_text_view.scroll_to_line(0)
	if _credits_dialog != null:
		_credits_dialog.reset_size()
		_credits_dialog.popup_centered()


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

	# ニューゲーム初期所持品選択ダイアログ（エディター・テストプレイ時のみ表示）
	if not BuildMode.is_player_runtime_build():
		_new_game_dialog = AcceptDialog.new()
		_new_game_dialog.title = "ニューゲーム設定"
		_new_game_dialog.dialog_text = "ゲームを開始します。\n装備やアイテムをすべて入手した状態で開始しますか？"
		_new_game_dialog.ok_button_text = "キャンセル"
		_new_game_dialog.add_button("全部入手して開始", false, "start_all")
		_new_game_dialog.add_button("入手せず開始（通常）", false, "start_none")
		_new_game_dialog.custom_action.connect(func(action_name: StringName) -> void:
			if action_name == &"start_all":
				_start_new_game_with_options(true)
			elif action_name == &"start_none":
				_start_new_game_with_options(false)
		)
		add_child(_new_game_dialog)

	# ゲーム終了ダイアログ（エディター利用可能時は2択、プレイヤー用ビルド時はアプリ終了のみ）
	_quit_dialog = AcceptDialog.new()
	_quit_dialog.title = "ゲーム終了"
	_quit_dialog.ok_button_text = "キャンセル"
	if BuildMode.is_editor_available():
		_quit_dialog.dialog_text = "終了方法を選択してください。"
		_quit_dialog.add_button("エディター画面に戻る", false, "to_editor")
		_quit_dialog.add_button("アプリ終了", false, "quit_app")
	else:
		_quit_dialog.dialog_text = "ゲームを終了しますか？"
		_quit_dialog.add_button("アプリ終了", false, "quit_app")
	_quit_dialog.custom_action.connect(func(action_name: StringName) -> void:
		if action_name == &"to_editor" and BuildMode.is_editor_available():
			_quit_dialog.hide()
			AudioManager.stop_all_audio()
			GameSessionManager.launched_from_game_title = false
			get_tree().change_scene_to_file(BuildMode.EDITOR_TITLE_SCENE_PATH)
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
	if not BuildMode.is_player_runtime_build():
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


func _start_new_game_with_options(grant_all_items_and_equips: bool) -> void:
	if _new_game_dialog != null:
		_new_game_dialog.hide()
	AudioManager.stop_all_audio()
	GameSessionManager.prepare_new_game(grant_all_items_and_equips)
	get_tree().change_scene_to_file(MAP_SCENE_PATH)


func _on_new_game_pressed() -> void:
	# プレイヤー用ビルド時は「全アイテム入手」確認ダイアログを出さずそのまま通常開始する
	if BuildMode.is_player_runtime_build():
		_start_new_game_with_options(false)
		return
	if _new_game_dialog != null:
		_new_game_dialog.popup_centered()
	else:
		_start_new_game_with_options(false)


func _on_load_game_pressed() -> void:
	_rebuild_load_slot_list()
	if _load_dialog != null:
		_load_dialog.reset_size()
		_load_dialog.popup_centered()


func _on_quit_game_pressed() -> void:
	if _quit_dialog != null:
		_quit_dialog.popup_centered()
