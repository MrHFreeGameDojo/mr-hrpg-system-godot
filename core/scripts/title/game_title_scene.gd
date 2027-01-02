extends Control

## ゲーム側のタイトル画面コントローラ。
## 「ニューゲーム」「ロードゲーム」「クレジット」「ゲーム終了」を提供する。
## この画面へ移動するたびにゲームオブジェクト (MapRuntimeSession) を再生成し、
## 未セーブ時のレベル・経験値・所持品・変数・フラグ等を確実に初期化する。
## プレイヤー用ビルド時は開発用確認ダイアログ（全アイテム入手確認）やエディター復帰選択肢を非表示にする。

const MAP_SCENE_PATH := "res://core/scenes/map/map_prototype_scene.tscn"
const _DisplayWindowHelper := preload("res://core/scripts/common/display_window_helper.gd")
const MRH_CREDIT_PATH := "res://resources/license_MrH/MrHRPGSystem_Credit.txt"
const EFFEKSEER_LICENSE_PATH := "res://resources/license_MrH/Effekseer_LICENSE.txt"
const MPLUS_LICENSE_PATH := "res://resources/license_MrH/Mplus_OFL.txt"
const LICENSE_DIR_PATH := "res://resources/license/"
const MIT_LICENSE_PATH := "res://resources/license/MIT_License.txt"
const COPYRIGHT_PATH := "res://resources/license/COPYRIGHT.txt"

@onready var title_panel: PanelContainer = $CenterContainer/PanelContainer
@onready var menu_vbox: VBoxContainer = $CenterContainer/PanelContainer/Margin/VBoxContainer
@onready var title_label: Label = $CenterContainer/PanelContainer/Margin/VBoxContainer/TitleLabel
@onready var subtitle_label: Label = $CenterContainer/PanelContainer/Margin/VBoxContainer/SubtitleLabel
@onready var new_game_button: Button = $CenterContainer/PanelContainer/Margin/VBoxContainer/NewGameButton
@onready var load_game_button: Button = $CenterContainer/PanelContainer/Margin/VBoxContainer/LoadGameButton
@onready var quit_game_button: Button = $CenterContainer/PanelContainer/Margin/VBoxContainer/QuitGameButton
@onready var status_label: Label = $CenterContainer/PanelContainer/Margin/VBoxContainer/StatusLabel

enum LoadMenuMode {
	ROOT = 0,
	LOAD_SLOTS = 1,
	SAVE_OPS = 2,
	BACKUP_SLOTS = 3,
	IMPORT_SLOTS = 4,
	DELETE_SLOTS = 5,
}

var _load_overlay: Control = null
var _load_window_panel: PanelContainer = null
var _load_title_label: Label = null
var _load_body_box: VBoxContainer = null
var _load_slots_scroll: ScrollContainer = null
var _load_slots_box: VBoxContainer = null
var _load_slot_back_btn: Button = null
var _load_menu_mode: int = LoadMenuMode.ROOT

var _load_modal_overlay: Control = null
var _load_modal_panel: PanelContainer = null
var _load_modal_title_label: Label = null
var _load_modal_msg_label: Label = null
var _load_modal_buttons_row: HBoxContainer = null
var _load_modal_confirm_callback: Callable = Callable()

var _backup_file_dialog: FileDialog = null
var _import_file_dialog: FileDialog = null
var _pending_backup_slot: int = -1
var _pending_import_slot: int = -1

var _new_game_dialog: AcceptDialog = null
var _quit_overlay: Control = null
var _quit_window_panel: PanelContainer = null
var _quit_buttons: Array[Button] = []
var _options_button: Button = null
var _options_overlay: OptionsOverlay = null
var _credits_button: Button = null
var _credits_overlay: Control = null
var _credits_window_panel: PanelContainer = null
var _credits_text_panel: PanelContainer = null
var _credits_jump_buttons: Array[Button] = []
var _credits_text_view: RichTextLabel = null
var _credits_mrh_line: int = 0
var _credits_effekseer_line: int = 0
var _credits_mplus_line: int = 0
var _credits_mit_line: int = 0
var _credits_copyright_line: int = 0
var _logo_overlay: Control = null
var _logo_tween: Tween = null
var _is_showing_logo: bool = false
var _version_label: Label = null
var _version_block_error: String = ""


func _ready() -> void:
	_DisplayWindowHelper.apply_game_window_mode(get_tree())
	VirtualGameDataLoader.initialize_if_needed()
	GameOptionsManager.ensure_initialized(true)

	_version_block_error = ""
	if VirtualGameDataLoader.has_version_block_error():
		_version_block_error = VirtualGameDataLoader.get_version_block_error()
	elif not BuildMode.is_player_runtime_build():
		var local_ver := DatabaseStorage.check_game_profile_version_compatible()
		if not bool(local_ver.get("ok", true)):
			_version_block_error = str(local_ver.get("error", "未来バージョンのゲームデータのため読み込めません。"))

	var is_version_blocked := not _version_block_error.is_empty()
	if not is_version_blocked:
		# ゲーム側のタイトル画面へ移動するたびにゲームオブジェクトを完全再生成する
		var _session := GameSessionManager.recreate_game_session(not BuildMode.is_player_runtime_build())
	GameSessionManager.launched_from_game_title = true

	_setup_version_label()
	if is_version_blocked:
		title_label.text = DatabaseStorage.get_active_game_name()
		if subtitle_label != null:
			subtitle_label.visible = not BuildMode.is_player_runtime_build()
			subtitle_label.text = "データフォルダ: %s" % DatabaseStorage.get_active_game_id()
		if _version_label != null:
			_version_label.text = ""
			_version_label.visible = false
		if new_game_button != null:
			new_game_button.disabled = true
		if load_game_button != null:
			load_game_button.disabled = true
	else:
		_refresh_game_title_header()
	_setup_options_ui()
	_setup_credits_ui()
	_setup_dialogs()
	_apply_runtime_window_skins()

	new_game_button.pressed.connect(_on_new_game_pressed)
	load_game_button.pressed.connect(_on_load_game_pressed)
	quit_game_button.pressed.connect(_on_quit_game_pressed)

	# セーブデータの有無を確認して案内を表示
	if is_version_blocked:
		if status_label != null:
			status_label.text = _version_block_error
			status_label.add_theme_color_override("font_color", Color(1.0, 0.55, 0.55))
	else:
		_refresh_save_status_label()
	preload("res://core/scripts/common/touch_ui_helper.gd").apply_scrollbar_theme(self)
	preload("res://core/scripts/common/system_se_ui_helper.gd").attach_to_scene(self)

	if is_version_blocked:
		if quit_game_button != null:
			quit_game_button.grab_focus()
		return

	if _try_start_boot_logo():
		return

	_play_title_bgm()
	new_game_button.grab_focus()


func _refresh_save_status_label() -> void:
	if status_label == null:
		return
	var session := GameSessionManager.get_or_create_session()
	var save_count := _count_existing_saves(session)
	if save_count > 0:
		if BuildMode.is_player_runtime_build():
			status_label.text = "セーブデータ: %d 件利用可能" % save_count
		else:
			status_label.text = "セーブデータ: %d 件利用可能（未セーブ状態はリセット済み）" % save_count
	else:
		status_label.text = "セーブデータはまだありません。「ニューゲーム」で開始できます。"


func _input(event: InputEvent) -> void:
	if _is_showing_logo:
		var skip := false
		if event.is_action_pressed("ui_accept", false) or GameOptionsManager.is_cancel_pressed_event(event, false):
			skip = true
		elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
			skip = true
		elif event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
			skip = true
		if skip:
			_finish_boot_logo()
			get_viewport().set_input_as_handled()
		return
	if _credits_overlay != null and _credits_overlay.visible:
		if event.is_action_pressed("ui_down", true):
			_scroll_credits_by(48.0)
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed("ui_up", true):
			_scroll_credits_by(-48.0)
			get_viewport().set_input_as_handled()
			return


func _unhandled_input(event: InputEvent) -> void:
	if _is_showing_logo:
		return
	if _options_overlay != null and _options_overlay.visible:
		return
	if not GameOptionsManager.is_cancel_pressed_event(event, false):
		return
	if _quit_overlay != null and _quit_overlay.visible:
		AudioManager.play_system_cancel()
		_close_quit_overlay()
		get_viewport().set_input_as_handled()
		return
	if _credits_overlay != null and _credits_overlay.visible:
		AudioManager.play_system_cancel()
		_close_credits_overlay()
		get_viewport().set_input_as_handled()
		return
	if _load_modal_overlay != null and _load_modal_overlay.visible:
		AudioManager.play_system_cancel()
		_close_load_modal()
		get_viewport().set_input_as_handled()
		return
	if _load_overlay != null and _load_overlay.visible:
		AudioManager.play_system_cancel()
		_navigate_load_back()
		get_viewport().set_input_as_handled()


func _apply_runtime_window_skins() -> void:
	WindowSkinHelper.clear_cache()
	if title_panel != null:
		WindowSkinHelper.apply_window_style(title_panel, 8.0, 8.0, 8.0, 8.0)
	var title_btns: Array[Button] = [new_game_button, load_game_button, _options_button, _credits_button, quit_game_button]
	for btn: Button in title_btns:
		if btn != null:
			WindowSkinHelper.apply_runtime_button_style(btn, false, btn.disabled, 12.0, 8.0, 12.0, 8.0)
	WindowSkinHelper.bind_vertical_button_neighbors(title_btns)
	if _load_window_panel != null:
		WindowSkinHelper.apply_window_style(_load_window_panel, 12.0, 10.0, 12.0, 10.0)
	if _load_modal_panel != null:
		WindowSkinHelper.apply_window_style(_load_modal_panel, 12.0, 10.0, 12.0, 10.0)
	if _credits_window_panel != null:
		WindowSkinHelper.apply_window_style(_credits_window_panel, 12.0, 10.0, 12.0, 10.0)
	if _credits_text_panel != null:
		WindowSkinHelper.apply_window_style(_credits_text_panel, 10.0, 8.0, 10.0, 8.0)
	if _quit_window_panel != null:
		WindowSkinHelper.apply_window_style(_quit_window_panel, 12.0, 10.0, 12.0, 10.0)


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

	if _version_label != null:
		var ver_text := ""
		if sys_db != null and sys_db.has_method("format_game_version_string"):
			ver_text = str(sys_db.call("format_game_version_string")).strip_edges()
		_version_label.text = ver_text
		_version_label.visible = not ver_text.is_empty()


func _setup_version_label() -> void:
	if _version_label != null:
		return
	_version_label = Label.new()
	_version_label.name = "GameVersionLabel"
	_version_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_version_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_version_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_version_label.offset_left = -320.0
	_version_label.offset_top = -44.0
	_version_label.offset_right = -16.0
	_version_label.offset_bottom = -12.0
	_version_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_version_label.add_theme_color_override("font_color", Color(0.75, 0.84, 0.94, 0.92))
	_version_label.add_theme_font_size_override("font_size", 14)
	_version_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_version_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	add_child(_version_label)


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


## ゲーム初回起動時のみシステムDBのロゴ画像・ロゴ音をタイトル画面の直前に演出表示する
func _try_start_boot_logo(
		sys_db_override: GameSystemDatabase = null,
		se_db_override: AudioDatabase = null) -> bool:
	if GameSessionManager.boot_logo_shown:
		return false
	GameSessionManager.boot_logo_shown = true

	var sys_db := sys_db_override if sys_db_override != null else (DatabaseStorage.load_database(DatabaseStorage.SYSTEM_DB_FILE) as GameSystemDatabase)
	if sys_db == null:
		return false
	var logo_path := sys_db.logo_image_path.strip_edges()
	if logo_path.is_empty():
		return false
	var logo_tex := DatabaseStorage.resolve_graphics_subdir_texture(logo_path, "picture")
	if logo_tex == null:
		return false

	_is_showing_logo = true
	AudioManager.invalidate_database_caches()
	AudioManager.stop_bgm()
	AudioManager.stop_bgs()
	AudioManager.stop_me(false)

	_logo_overlay = Control.new()
	_logo_overlay.name = "BootLogoOverlay"
	_logo_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_logo_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_logo_overlay.z_index = 200
	add_child(_logo_overlay)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.0, 0.0, 0.0, 1.0)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_logo_overlay.add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 48)
	margin.add_theme_constant_override("margin_right", 48)
	margin.add_theme_constant_override("margin_top", 48)
	margin.add_theme_constant_override("margin_bottom", 48)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_logo_overlay.add_child(margin)

	var tex_rect := TextureRect.new()
	tex_rect.name = "BootLogoTexture"
	tex_rect.texture = logo_tex
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex_rect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tex_rect.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tex_rect.modulate = Color(1.0, 1.0, 1.0, 0.0)
	margin.add_child(tex_rect)

	AudioManager.play_system_se_direct(&"logo_se_id", sys_db, se_db_override)

	_logo_tween = create_tween()
	_logo_tween.tween_property(tex_rect, "modulate:a", 1.0, 0.45)
	_logo_tween.tween_interval(1.20)
	_logo_tween.tween_property(tex_rect, "modulate:a", 0.0, 0.45)
	_logo_tween.tween_callback(_finish_boot_logo)
	return true


func _finish_boot_logo() -> void:
	if not _is_showing_logo:
		return
	_is_showing_logo = false
	if _logo_tween != null and _logo_tween.is_valid():
		_logo_tween.kill()
	_logo_tween = null
	if _logo_overlay != null and is_instance_valid(_logo_overlay):
		_logo_overlay.queue_free()
	_logo_overlay = null
	_play_title_bgm()
	if new_game_button != null and is_instance_valid(new_game_button):
		new_game_button.grab_focus()


func _count_existing_saves(session: MapRuntimeSession) -> int:
	if session == null:
		return 0
	var count := 1 if session.has_auto_save() else 0
	for slot_idx in range(1, session.get_save_slot_count() + 1):
		if bool(session.get_slot_summary(slot_idx).get("exists", false)):
			count += 1
	return count


func _setup_options_ui() -> void:
	if menu_vbox != null and quit_game_button != null:
		_options_button = Button.new()
		_options_button.name = "OptionsButton"
		_options_button.text = "オプション"
		_options_button.custom_minimum_size = Vector2(0, 44)
		_options_button.add_theme_font_size_override("font_size", 16)
		_options_button.pressed.connect(_on_options_pressed)
		menu_vbox.add_child(_options_button)
		menu_vbox.move_child(_options_button, quit_game_button.get_index())

	_options_overlay = OptionsOverlay.new()
	_options_overlay.closed.connect(_on_options_closed)
	add_child(_options_overlay)


func _on_options_pressed() -> void:
	if _options_overlay == null:
		return
	_set_title_menu_focus_enabled(false)
	_options_overlay.open_options()


func _on_options_closed() -> void:
	_set_title_menu_focus_enabled(true)
	if _options_button != null and is_instance_valid(_options_button):
		_options_button.grab_focus()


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

	# ゲーム側専用カスタムウィンドウ描画によるクレジット画面オーバーレイ
	_credits_overlay = Control.new()
	_credits_overlay.name = "CreditsOverlay"
	_credits_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_credits_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_credits_overlay.visible = false
	add_child(_credits_overlay)

	var c_bg := ColorRect.new()
	c_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	c_bg.color = Color(0.03, 0.05, 0.09, 0.78)
	_credits_overlay.add_child(c_bg)

	var c_center := CenterContainer.new()
	c_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_credits_overlay.add_child(c_center)

	_credits_window_panel = PanelContainer.new()
	_credits_window_panel.name = "CreditsWindowPanel"
	_credits_window_panel.custom_minimum_size = Vector2(860, 520)
	WindowSkinHelper.apply_window_style(_credits_window_panel, 12.0, 10.0, 12.0, 10.0)
	c_center.add_child(_credits_window_panel)

	var c_pad := MarginContainer.new()
	c_pad.add_theme_constant_override("margin_left", 18)
	c_pad.add_theme_constant_override("margin_top", 14)
	c_pad.add_theme_constant_override("margin_right", 18)
	c_pad.add_theme_constant_override("margin_bottom", 14)
	_credits_window_panel.add_child(c_pad)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 8)
	c_pad.add_child(vb)

	var c_title := Label.new()
	c_title.text = "クレジット / 権利表記"
	c_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c_title.add_theme_font_size_override("font_size", 20)
	c_title.add_theme_color_override("font_color", Color(0.95, 0.92, 0.72))
	vb.add_child(c_title)

	var hint_lbl := Label.new()
	hint_lbl.text = "↑↓: 文章スクロール  /  ←→: ジャンプ先選択  /  決定: 移動  /  Esc: 閉じる"
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_lbl.add_theme_font_size_override("font_size", 12)
	hint_lbl.modulate = Color(0.74, 0.84, 0.96)
	vb.add_child(hint_lbl)

	vb.add_child(HSeparator.new())

	var jump_row := HBoxContainer.new()
	jump_row.add_theme_constant_override("separation", 6)
	vb.add_child(jump_row)

	_credits_jump_buttons.clear()
	var on_close_credits := func() -> void:
		AudioManager.play_system_cancel()
		_close_credits_overlay()
	var jump_defs := [
		{ "name": "CreditsJumpStaffButton", "label": "スタッフロール (先頭)", "action": func() -> void: _scroll_credits_to_line(0) },
		{ "name": "CreditsJumpMrHButton", "label": "MrHRPGSystem", "action": func() -> void: _scroll_credits_to_line(_credits_mrh_line) },
		{ "name": "CreditsJumpEffekseerButton", "label": "Effekseer", "action": func() -> void: _scroll_credits_to_line(_credits_effekseer_line) },
		{ "name": "CreditsJumpMplusButton", "label": "Mplus_OFL", "action": func() -> void: _scroll_credits_to_line(_credits_mplus_line) },
		{ "name": "CreditsJumpMitButton", "label": "MIT_License", "action": func() -> void: _scroll_credits_to_line(_credits_mit_line) },
		{ "name": "CreditsJumpCopyButton", "label": "COPYRIGHT", "action": func() -> void: _scroll_credits_to_line(_credits_copyright_line) },
		{ "name": "CreditsCloseButton", "label": "閉じる", "action": on_close_credits },
	]
	for jdef in jump_defs:
		var jbtn := Button.new()
		jbtn.name = jdef["name"]
		jbtn.text = jdef["label"]
		if str(jdef["name"]) == "CreditsCloseButton":
			jbtn.set_meta(&"system_se_kind", "none")
		jbtn.custom_minimum_size = Vector2(0, 34)
		jbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL if str(jdef["name"]) != "CreditsCloseButton" else Control.SIZE_SHRINK_END
		WindowSkinHelper.apply_runtime_button_style(jbtn, false, false, 8.0, 4.0, 8.0, 4.0)
		jbtn.pressed.connect(jdef["action"])
		jump_row.add_child(jbtn)
		_credits_jump_buttons.append(jbtn)

	for i in range(_credits_jump_buttons.size()):
		var jb := _credits_jump_buttons[i]
		jb.focus_neighbor_top = jb.get_path_to(jb)
		jb.focus_neighbor_bottom = jb.get_path_to(jb)
		jb.focus_neighbor_left = jb.get_path_to(_credits_jump_buttons[i - 1]) if i > 0 else jb.get_path_to(jb)
		jb.focus_neighbor_right = jb.get_path_to(_credits_jump_buttons[i + 1]) if i + 1 < _credits_jump_buttons.size() else jb.get_path_to(jb)

	_credits_text_panel = PanelContainer.new()
	_credits_text_panel.name = "CreditsTextPanel"
	_credits_text_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_credits_text_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	WindowSkinHelper.apply_window_style(_credits_text_panel, 10.0, 8.0, 10.0, 8.0)
	vb.add_child(_credits_text_panel)

	_credits_text_view = RichTextLabel.new()
	_credits_text_view.name = "CreditsTextView"
	_credits_text_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_credits_text_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_credits_text_view.focus_mode = Control.FOCUS_NONE
	_credits_text_view.bbcode_enabled = false
	_credits_text_view.scroll_active = true
	_credits_text_view.selection_enabled = false
	_credits_text_view.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_credits_text_view.add_theme_font_size_override("normal_font_size", 13)
	_credits_text_panel.add_child(_credits_text_view)


func _load_license_text(path: String) -> String:
	if not FileAccess.file_exists(path):
		return "(ライセンスファイルが見つかりません: %s)" % path
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return "(ライセンスファイルを開けませんでした: %s (error=%d))" % [path, FileAccess.get_open_error()]
	var content := f.get_as_text()
	f.close()
	if content.strip_edges().is_empty():
		return "(ライセンスファイルが空です: %s)" % path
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
	if not _version_block_error.is_empty():
		return ""
	var sys_db := DatabaseStorage.load_database(DatabaseStorage.SYSTEM_DB_FILE) as GameSystemDatabase
	var target_sr_id := sys_db.credits_staff_roll_id.strip_edges() if sys_db != null else ""
	return _format_staff_roll_by_id(target_sr_id)


func _format_staff_roll_by_id(target_sr_id: String) -> String:
	var clean_id := target_sr_id.strip_edges()
	if clean_id.is_empty():
		return ""
	var db := DatabaseStorage.load_staff_roll_database()
	if db == null:
		return "(スタッフロールデータベースを読み込めませんでした)"
	var sr := db.get_staff_roll_by_id(clean_id)
	if sr == null:
		return "(指定されたスタッフロールが見つかりません: %s)" % clean_id
	var lines := PackedStringArray()
	var sr_title := sr.display_name.strip_edges()
	if sr_title.is_empty():
		sr_title = sr.staff_roll_id.strip_edges()
	if sr_title.is_empty():
		sr_title = "スタッフロール"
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
	_credits_effekseer_line = 0
	_credits_mplus_line = 0
	_credits_mit_line = 0
	_credits_copyright_line = 0

	# 1. システムDBで指定されたスタッフロールの権利表記
	var staff_roll_text := _format_staff_roll_credits_text()
	if not staff_roll_text.is_empty():
		full_text += "%s\nスタッフロール / ゲーム権利表記\n%s\n%s" % [sep, sep, staff_roll_text]

	# 2. 各種ライセンス群（指定順: Credit -> Effekseer -> Mplus -> MIT -> COPYRIGHT）
	var entries: Array[Dictionary] = [
		{ "title": "license_MrH/MrHRPGSystem_Credit.txt", "path": MRH_CREDIT_PATH },
		{ "title": "license_MrH/Effekseer_LICENSE.txt", "path": EFFEKSEER_LICENSE_PATH },
		{ "title": "license_MrH/Mplus_OFL.txt", "path": MPLUS_LICENSE_PATH },
		{ "title": "license/MIT_License.txt", "path": MIT_LICENSE_PATH },
		{ "title": "license/COPYRIGHT.txt", "path": COPYRIGHT_PATH },
	]

	for entry: Dictionary in entries:
		var title := str(entry.get("title", ""))
		var path := str(entry.get("path", ""))
		if not full_text.is_empty():
			full_text += "\n\n\n"
		var start_line := full_text.count("\n")
		if path == MRH_CREDIT_PATH:
			_credits_mrh_line = start_line
		elif path == EFFEKSEER_LICENSE_PATH:
			_credits_effekseer_line = start_line
		elif path == MPLUS_LICENSE_PATH:
			_credits_mplus_line = start_line
		elif path == MIT_LICENSE_PATH:
			_credits_mit_line = start_line
		elif path == COPYRIGHT_PATH:
			_credits_copyright_line = start_line

		var body := _load_license_text(path).strip_edges()
		full_text += "%s\n%s\n%s\n%s" % [sep, title, sep, body]

	return full_text


func _scroll_credits_to_line(line_idx: int) -> void:
	if _credits_text_view == null:
		return
	_credits_text_view.scroll_to_line(maxi(0, line_idx))


func _scroll_credits_by(delta_px: float) -> void:
	if _credits_text_view == null:
		return
	var vbar := _credits_text_view.get_v_scroll_bar()
	if vbar == null:
		return
	var max_val := maxf(0.0, vbar.max_value - vbar.page)
	vbar.value = clampf(vbar.value + delta_px, vbar.min_value, max_val)


func _on_credits_pressed() -> void:
	if _credits_text_view != null:
		_credits_text_view.text = build_game_credits_text()
		_credits_text_view.scroll_to_line(0)
	if _credits_overlay != null:
		_set_title_menu_focus_enabled(false)
		_credits_overlay.visible = true
		if not _credits_jump_buttons.is_empty():
			_credits_jump_buttons[0].grab_focus()


func _close_credits_overlay() -> void:
	if _credits_overlay != null:
		_credits_overlay.visible = false
	_set_title_menu_focus_enabled(true)
	if _credits_button != null:
		_credits_button.grab_focus()


func _setup_dialogs() -> void:
	# ロードゲーム カスタムウィンドウオーバーレイ（ゲーム側専用ウィンドウ描画）
	_load_overlay = Control.new()
	_load_overlay.name = "LoadGameOverlay"
	_load_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_load_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_load_overlay.visible = false
	add_child(_load_overlay)

	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.03, 0.05, 0.09, 0.78)
	_load_overlay.add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_load_overlay.add_child(center)

	_load_window_panel = PanelContainer.new()
	_load_window_panel.name = "LoadGameWindowPanel"
	_load_window_panel.custom_minimum_size = Vector2(440, 0)
	WindowSkinHelper.apply_window_style(_load_window_panel, 12.0, 10.0, 12.0, 10.0)
	center.add_child(_load_window_panel)

	var wpad := MarginContainer.new()
	wpad.add_theme_constant_override("margin_left", 18)
	wpad.add_theme_constant_override("margin_top", 14)
	wpad.add_theme_constant_override("margin_right", 18)
	wpad.add_theme_constant_override("margin_bottom", 14)
	_load_window_panel.add_child(wpad)

	var wvb := VBoxContainer.new()
	wvb.add_theme_constant_override("separation", 10)
	wpad.add_child(wvb)

	_load_title_label = Label.new()
	_load_title_label.name = "LoadWindowTitleLabel"
	_load_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_load_title_label.add_theme_font_size_override("font_size", 20)
	_load_title_label.add_theme_color_override("font_color", Color(0.95, 0.92, 0.72))
	wvb.add_child(_load_title_label)

	wvb.add_child(HSeparator.new())

	_load_body_box = VBoxContainer.new()
	_load_body_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_load_body_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_load_body_box.add_theme_constant_override("separation", 8)
	wvb.add_child(_load_body_box)

	# 確認・通知用カスタムモーダルウィンドウ（ロード画面内）
	_load_modal_overlay = Control.new()
	_load_modal_overlay.name = "LoadModalOverlay"
	_load_modal_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_load_modal_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_load_modal_overlay.visible = false
	_load_overlay.add_child(_load_modal_overlay)

	var modal_bg := ColorRect.new()
	modal_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal_bg.color = Color(0.02, 0.03, 0.06, 0.72)
	_load_modal_overlay.add_child(modal_bg)

	var modal_center := CenterContainer.new()
	modal_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_load_modal_overlay.add_child(modal_center)

	_load_modal_panel = PanelContainer.new()
	_load_modal_panel.name = "LoadModalPanel"
	_load_modal_panel.custom_minimum_size = Vector2(460, 0)
	WindowSkinHelper.apply_window_style(_load_modal_panel, 12.0, 10.0, 12.0, 10.0)
	modal_center.add_child(_load_modal_panel)

	var mpad := MarginContainer.new()
	mpad.add_theme_constant_override("margin_left", 18)
	mpad.add_theme_constant_override("margin_top", 14)
	mpad.add_theme_constant_override("margin_right", 18)
	mpad.add_theme_constant_override("margin_bottom", 14)
	_load_modal_panel.add_child(mpad)

	var mvb := VBoxContainer.new()
	mvb.add_theme_constant_override("separation", 10)
	mpad.add_child(mvb)

	_load_modal_title_label = Label.new()
	_load_modal_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_load_modal_title_label.add_theme_font_size_override("font_size", 18)
	_load_modal_title_label.add_theme_color_override("font_color", Color(0.95, 0.92, 0.72))
	mvb.add_child(_load_modal_title_label)

	mvb.add_child(HSeparator.new())

	_load_modal_msg_label = Label.new()
	_load_modal_msg_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_load_modal_msg_label.custom_minimum_size = Vector2(400, 0)
	_load_modal_msg_label.add_theme_font_size_override("font_size", 14)
	mvb.add_child(_load_modal_msg_label)

	_load_modal_buttons_row = HBoxContainer.new()
	_load_modal_buttons_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_load_modal_buttons_row.add_theme_constant_override("separation", 12)
	mvb.add_child(_load_modal_buttons_row)

	# 外部バックアップ書き出し用 FileDialog
	_backup_file_dialog = FileDialog.new()
	_backup_file_dialog.title = "セーブデータのバックアップ先を選択"
	_backup_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_backup_file_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	_backup_file_dialog.use_native_dialog = true
	_backup_file_dialog.filters = PackedStringArray(["*.json ; セーブデータ (JSON)"])
	_backup_file_dialog.file_selected.connect(func(path: String) -> void:
		if _pending_backup_slot > 0:
			var slot := _pending_backup_slot
			_pending_backup_slot = -1
			_execute_backup_to_path(slot, path)
	)
	_backup_file_dialog.canceled.connect(func() -> void:
		_pending_backup_slot = -1
	)
	add_child(_backup_file_dialog)

	# 外部セーブファイル読み込み用 FileDialog
	_import_file_dialog = FileDialog.new()
	_import_file_dialog.title = "読み込むセーブファイル (.json) を選択"
	_import_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_import_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_import_file_dialog.use_native_dialog = true
	_import_file_dialog.filters = PackedStringArray(["*.json ; セーブデータ (JSON)"])
	_import_file_dialog.file_selected.connect(func(path: String) -> void:
		if _pending_import_slot > 0:
			var slot := _pending_import_slot
			_pending_import_slot = -1
			_handle_import_file_selected(slot, path)
	)
	_import_file_dialog.canceled.connect(func() -> void:
		_pending_import_slot = -1
	)
	add_child(_import_file_dialog)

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

	# ゲーム終了 カスタムウィンドウオーバーレイ（エディター利用可能時は2択、プレイヤー用ビルド時はアプリ終了のみ）
	_quit_overlay = Control.new()
	_quit_overlay.name = "TitleQuitOverlay"
	_quit_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_quit_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_quit_overlay.visible = false
	add_child(_quit_overlay)

	var q_bg := ColorRect.new()
	q_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	q_bg.color = Color(0.03, 0.05, 0.09, 0.78)
	_quit_overlay.add_child(q_bg)

	var q_center := CenterContainer.new()
	q_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_quit_overlay.add_child(q_center)

	_quit_window_panel = PanelContainer.new()
	_quit_window_panel.name = "TitleQuitWindowPanel"
	_quit_window_panel.custom_minimum_size = Vector2(440, 0)
	WindowSkinHelper.apply_window_style(_quit_window_panel, 12.0, 10.0, 12.0, 10.0)
	q_center.add_child(_quit_window_panel)

	var q_pad := MarginContainer.new()
	q_pad.add_theme_constant_override("margin_left", 18)
	q_pad.add_theme_constant_override("margin_top", 14)
	q_pad.add_theme_constant_override("margin_right", 18)
	q_pad.add_theme_constant_override("margin_bottom", 14)
	_quit_window_panel.add_child(q_pad)

	var q_vb := VBoxContainer.new()
	q_vb.add_theme_constant_override("separation", 10)
	q_pad.add_child(q_vb)

	var q_title := Label.new()
	q_title.text = "ゲーム終了"
	q_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	q_title.add_theme_font_size_override("font_size", 20)
	q_title.add_theme_color_override("font_color", Color(0.95, 0.92, 0.72))
	q_vb.add_child(q_title)
	q_vb.add_child(HSeparator.new())

	var q_msg := Label.new()
	q_msg.text = "終了方法を選択してください。" if BuildMode.is_editor_available() else "ゲームを終了しますか？"
	q_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	q_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	q_msg.add_theme_font_size_override("font_size", 14)
	q_vb.add_child(q_msg)

	_quit_buttons.clear()
	if BuildMode.is_editor_available():
		var to_ed_btn := _create_styled_menu_button("QuitToEditorButton", "エディター画面に戻る", func() -> void:
			_close_quit_overlay()
			AudioManager.stop_all_audio()
			GameOptionsManager.set_runtime_input_enabled(false)
			GameSessionManager.launched_from_game_title = false
			get_tree().change_scene_to_file(BuildMode.EDITOR_TITLE_SCENE_PATH)
		)
		q_vb.add_child(to_ed_btn)
		_quit_buttons.append(to_ed_btn)

	var app_quit_btn := _create_styled_menu_button("QuitAppButton", "アプリ終了", func() -> void:
		get_tree().quit()
	)
	q_vb.add_child(app_quit_btn)
	_quit_buttons.append(app_quit_btn)

	var q_cancel_btn := _create_styled_menu_button("QuitCancelButton", "キャンセル", func() -> void:
		AudioManager.play_system_cancel()
		_close_quit_overlay()
	, 40)
	q_cancel_btn.set_meta(&"system_se_kind", "none")
	q_vb.add_child(q_cancel_btn)
	_quit_buttons.append(q_cancel_btn)
	WindowSkinHelper.bind_vertical_button_neighbors(_quit_buttons)


func _clear_load_body() -> void:
	_load_slots_scroll = null
	_load_slots_box = null
	_load_slot_back_btn = null
	if _load_body_box == null:
		return
	for child in _load_body_box.get_children():
		_load_body_box.remove_child(child)
		child.queue_free()


func _set_title_menu_focus_enabled(enabled: bool) -> void:
	var mode := Control.FOCUS_ALL if enabled else Control.FOCUS_NONE
	for btn: Button in [new_game_button, load_game_button, _options_button, _credits_button, quit_game_button]:
		if btn != null:
			btn.focus_mode = mode


func _create_styled_menu_button(btn_name: String, label_text: String, on_pressed: Callable, min_height: int = 44) -> Button:
	var btn := Button.new()
	btn.name = btn_name
	btn.text = label_text
	btn.custom_minimum_size = Vector2(0, min_height)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.add_theme_font_size_override("font_size", 16)
	WindowSkinHelper.apply_runtime_button_style(btn, false, false, 12.0, 8.0, 12.0, 8.0)
	btn.pressed.connect(on_pressed)
	return btn


func _set_load_menu_mode(mode: int) -> void:
	_load_menu_mode = mode
	_clear_load_body()
	if _load_body_box == null or _load_window_panel == null or _load_title_label == null:
		return

	match mode:
		LoadMenuMode.ROOT:
			_load_title_label.text = "ロードゲーム"
			_load_window_panel.custom_minimum_size = Vector2(440, 0)
			var load_btn := _create_styled_menu_button("LoadModeButton", "ロード", func() -> void:
				AudioManager.play_system_ok()
				_set_load_menu_mode(LoadMenuMode.LOAD_SLOTS)
			)
			load_btn.set_meta(&"system_se_kind", "none")
			var ops_btn := _create_styled_menu_button("SaveOpsModeButton", "セーブ操作", func() -> void:
				AudioManager.play_system_ok()
				_set_load_menu_mode(LoadMenuMode.SAVE_OPS)
			)
			ops_btn.set_meta(&"system_se_kind", "none")
			var close_btn := _create_styled_menu_button("LoadCloseButton", "閉じる", func() -> void:
				AudioManager.play_system_cancel()
				_close_load_overlay()
			, 40)
			close_btn.set_meta(&"system_se_kind", "none")
			_load_body_box.add_child(load_btn)
			_load_body_box.add_child(ops_btn)
			_load_body_box.add_child(close_btn)
			WindowSkinHelper.bind_vertical_button_neighbors([load_btn, ops_btn, close_btn])
			load_btn.grab_focus()
		LoadMenuMode.SAVE_OPS:
			_load_title_label.text = "セーブ操作"
			_load_window_panel.custom_minimum_size = Vector2(460, 0)
			var backup_btn := _create_styled_menu_button("BackupSaveButton", "セーブファイルの外部バックアップ", func() -> void:
				_set_load_menu_mode(LoadMenuMode.BACKUP_SLOTS)
			)
			var import_btn := _create_styled_menu_button("ImportSaveButton", "セーブファイルの外部読み込み", func() -> void:
				_set_load_menu_mode(LoadMenuMode.IMPORT_SLOTS)
			)
			var delete_btn := _create_styled_menu_button("DeleteSaveButton", "セーブファイルの削除", func() -> void:
				_set_load_menu_mode(LoadMenuMode.DELETE_SLOTS)
			)
			var back_btn := _create_styled_menu_button("SaveOpsBackButton", "戻る", func() -> void:
				AudioManager.play_system_cancel()
				_set_load_menu_mode(LoadMenuMode.ROOT)
			, 40)
			back_btn.set_meta(&"system_se_kind", "none")
			_load_body_box.add_child(backup_btn)
			_load_body_box.add_child(import_btn)
			_load_body_box.add_child(delete_btn)
			_load_body_box.add_child(back_btn)
			WindowSkinHelper.bind_vertical_button_neighbors([backup_btn, import_btn, delete_btn, back_btn])
			backup_btn.grab_focus()
		LoadMenuMode.LOAD_SLOTS, LoadMenuMode.BACKUP_SLOTS, LoadMenuMode.IMPORT_SLOTS, LoadMenuMode.DELETE_SLOTS:
			match mode:
				LoadMenuMode.LOAD_SLOTS:
					_load_title_label.text = "ロード — セーブスロット選択"
				LoadMenuMode.BACKUP_SLOTS:
					_load_title_label.text = "セーブファイルの外部バックアップ"
				LoadMenuMode.IMPORT_SLOTS:
					_load_title_label.text = "セーブファイルの外部読み込み"
				LoadMenuMode.DELETE_SLOTS:
					_load_title_label.text = "セーブファイルの削除"
			_load_window_panel.custom_minimum_size = Vector2(640, 460)
			_build_slot_list_view(mode)


func _build_slot_list_view(mode: int) -> void:
	var list_host := Control.new()
	list_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list_host.custom_minimum_size = Vector2(600, 320)
	_load_body_box.add_child(list_host)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list_host.add_child(scroll)
	_load_slots_scroll = scroll

	_load_slots_box = VBoxContainer.new()
	_load_slots_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_load_slots_box.add_theme_constant_override("separation", 8)
	scroll.add_child(_load_slots_box)
	WindowSkinHelper.attach_scroll_arrows(scroll, list_host)

	var back_btn := _create_styled_menu_button("SlotListBackButton", "戻る", func() -> void:
		_navigate_load_back()
	, 40)
	_load_body_box.add_child(back_btn)
	_load_slot_back_btn = back_btn

	_rebuild_load_slot_list(mode, back_btn)


func _rebuild_load_slot_list(mode: int = _load_menu_mode, fallback_focus: Button = null) -> void:
	if _load_slots_box == null:
		return
	if _load_slots_scroll != null:
		_load_slots_scroll.scroll_vertical = 0
	for child in _load_slots_box.get_children():
		_load_slots_box.remove_child(child)
		child.queue_free()

	var session := GameSessionManager.get_or_create_session()
	if not BuildMode.is_player_runtime_build():
		var dir_lbl := Label.new()
		dir_lbl.text = "保存先: %s" % session.get_save_dir()
		dir_lbl.add_theme_font_size_override("font_size", 12)
		dir_lbl.modulate = Color(0.74, 0.84, 0.96)
		_load_slots_box.add_child(dir_lbl)

	var target_default_slot := session.get_default_load_screen_slot()
	var preferred_btn: Button = null
	var preferred_card: Control = null
	var preferred_slot: int = 0
	var first_enabled_btn: Button = null
	var first_enabled_card: Control = null
	var first_enabled_slot: int = 0
	var nav_buttons: Array[Button] = []

	# ロード画面ではオートセーブ用スロットを先頭に追加（通常スロット番号には影響させない）
	if mode == LoadMenuMode.LOAD_SLOTS:
		var auto_summary := session.get_slot_summary(MapRuntimeSession.AUTO_SAVE_SLOT_ID)
		var auto_exists := bool(auto_summary.get("exists", false))
		var auto_card := PanelContainer.new()
		auto_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		WindowSkinHelper.apply_window_style(auto_card, 10.0, 8.0, 10.0, 8.0)
		_load_slots_box.add_child(auto_card)

		var auto_pad := MarginContainer.new()
		auto_pad.add_theme_constant_override("margin_left", 12)
		auto_pad.add_theme_constant_override("margin_top", 8)
		auto_pad.add_theme_constant_override("margin_right", 12)
		auto_pad.add_theme_constant_override("margin_bottom", 8)
		auto_card.add_child(auto_pad)

		var auto_row := HBoxContainer.new()
		auto_row.add_theme_constant_override("separation", 10)
		auto_pad.add_child(auto_row)

		var auto_vb := VBoxContainer.new()
		auto_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		auto_row.add_child(auto_vb)

		var auto_head := Label.new()
		auto_head.text = "オートセーブ%s" % [("  —  " + str(auto_summary.get("saved_at", ""))) if auto_exists else "  —  （未作成）"]
		auto_head.add_theme_color_override("font_color", Color(0.72, 0.94, 1.0) if auto_exists else Color(0.68, 0.74, 0.82))
		auto_vb.add_child(auto_head)

		if auto_exists:
			var auto_party_parts := PackedStringArray()
			for p_entry in auto_summary.get("party", []):
				if typeof(p_entry) == TYPE_DICTIONARY:
					auto_party_parts.push_back("%s Lv.%d" % [str(p_entry.get("display_name", "")), int(p_entry.get("level", 1))])
			var auto_info := Label.new()
			auto_info.text = "場所: %s | 所持金: %d %s | 時間: %s\n%s" % [
				str(auto_summary.get("map_name", "")),
				int(auto_summary.get("gold", 0)),
				session.get_currency_unit(),
				MapRuntimeSession.format_play_time(float(auto_summary.get("play_time_seconds", 0))),
				" / ".join(auto_party_parts),
			]
			auto_info.add_theme_font_size_override("font_size", 12)
			auto_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			auto_vb.add_child(auto_info)

		var auto_btn := Button.new()
		auto_btn.name = "SlotActionButton_Auto"
		auto_btn.custom_minimum_size = Vector2(124, 38)
		auto_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		auto_btn.text = "ロード"
		auto_btn.set_meta(&"system_se_kind", "none")
		auto_btn.disabled = not auto_exists
		auto_btn.pressed.connect(func() -> void:
			if not auto_exists:
				AudioManager.play_system_buzzer()
				return
			AudioManager.play_system_load()
			_execute_load_slot(MapRuntimeSession.AUTO_SAVE_SLOT_ID)
		)
		WindowSkinHelper.apply_runtime_button_style(auto_btn, false, auto_btn.disabled, 10.0, 6.0, 10.0, 6.0)
		var auto_card_ref := auto_card
		auto_btn.focus_entered.connect(func() -> void:
			WindowSkinHelper.ensure_control_visible_in_scroll_safe(_load_slots_scroll, auto_card_ref, auto_card_ref, 4, 4, true)
		)
		auto_row.add_child(auto_btn)
		nav_buttons.append(auto_btn)
		if first_enabled_btn == null and not auto_btn.disabled:
			first_enabled_btn = auto_btn
			first_enabled_card = auto_card_ref
			first_enabled_slot = MapRuntimeSession.AUTO_SAVE_SLOT_ID

	for slot_idx in range(1, session.get_save_slot_count() + 1):
		var summary := session.get_slot_summary(slot_idx)
		var exists := bool(summary.get("exists", false))

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		WindowSkinHelper.apply_window_style(card, 10.0, 8.0, 10.0, 8.0)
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
			info.text = "場所: %s | 所持金: %d %s | 時間: %s\n%s" % [
				str(summary.get("map_name", "")),
				int(summary.get("gold", 0)),
				session.get_currency_unit(),
				MapRuntimeSession.format_play_time(float(summary.get("play_time_seconds", 0))),
				" / ".join(party_parts),
			]
			info.add_theme_font_size_override("font_size", 12)
			info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			vb.add_child(info)

		var action_btn := Button.new()
		action_btn.name = "SlotActionButton_%d" % slot_idx
		action_btn.custom_minimum_size = Vector2(124, 38)
		action_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var target_slot := slot_idx
		match mode:
			LoadMenuMode.LOAD_SLOTS:
				action_btn.text = "ロード"
				action_btn.set_meta(&"system_se_kind", "none")
				action_btn.disabled = not exists
				action_btn.pressed.connect(func() -> void:
					if not exists:
						AudioManager.play_system_buzzer()
						return
					AudioManager.play_system_load()
					_execute_load_slot(target_slot)
				)
			LoadMenuMode.BACKUP_SLOTS:
				action_btn.text = "バックアップ"
				action_btn.disabled = not exists
				action_btn.pressed.connect(func() -> void:
					_start_backup_slot(target_slot)
				)
			LoadMenuMode.IMPORT_SLOTS:
				action_btn.text = "上書き読込" if exists else "ここに読込"
				action_btn.disabled = false
				action_btn.pressed.connect(func() -> void:
					_start_import_to_slot(target_slot)
				)
			LoadMenuMode.DELETE_SLOTS:
				action_btn.text = "削除"
				action_btn.disabled = not exists
				action_btn.pressed.connect(func() -> void:
					_confirm_delete_slot(target_slot)
				)
		WindowSkinHelper.apply_runtime_button_style(action_btn, false, action_btn.disabled, 10.0, 6.0, 10.0, 6.0)
		var card_ref := card
		var slot_num := slot_idx
		action_btn.focus_entered.connect(func() -> void:
			WindowSkinHelper.ensure_control_visible_in_scroll_safe(_load_slots_scroll, card_ref, card_ref, 4, 4, slot_num == 1)
		)
		row.add_child(action_btn)
		nav_buttons.append(action_btn)
		if first_enabled_btn == null and not action_btn.disabled:
			first_enabled_btn = action_btn
			first_enabled_card = card_ref
			first_enabled_slot = slot_num
		if slot_idx == target_default_slot and not action_btn.disabled:
			preferred_btn = action_btn
			preferred_card = card_ref
			preferred_slot = slot_num

	var back_target := fallback_focus if fallback_focus != null else _load_slot_back_btn
	if back_target != null:
		nav_buttons.append(back_target)
	WindowSkinHelper.bind_vertical_button_neighbors(nav_buttons)

	var initial_btn: Button = preferred_btn if preferred_btn != null else first_enabled_btn
	var initial_card: Control = preferred_card if preferred_btn != null else first_enabled_card
	var initial_slot: int = preferred_slot if preferred_btn != null else first_enabled_slot
	if initial_btn != null:
		initial_btn.grab_focus()
		if initial_card != null:
			WindowSkinHelper.ensure_control_visible_in_scroll_safe(_load_slots_scroll, initial_card, initial_card, 4, 4, initial_slot == 1)
	elif back_target != null:
		back_target.grab_focus()


func _navigate_load_back() -> void:
	match _load_menu_mode:
		LoadMenuMode.LOAD_SLOTS, LoadMenuMode.SAVE_OPS:
			_set_load_menu_mode(LoadMenuMode.ROOT)
		LoadMenuMode.BACKUP_SLOTS, LoadMenuMode.IMPORT_SLOTS, LoadMenuMode.DELETE_SLOTS:
			_set_load_menu_mode(LoadMenuMode.SAVE_OPS)
		_:
			_close_load_overlay()


func _close_load_overlay() -> void:
	_close_load_modal()
	if _load_overlay != null:
		_load_overlay.visible = false
	_set_title_menu_focus_enabled(true)
	if load_game_button != null:
		load_game_button.grab_focus()


func _show_load_notice(title_text: String, msg_text: String) -> void:
	_show_load_modal(title_text, msg_text, "OK", Callable(), false)


func _show_load_confirm(title_text: String, msg_text: String, ok_text: String, on_confirm: Callable, ok_se_kind: String = "ok") -> void:
	_show_load_modal(title_text, msg_text, ok_text, on_confirm, true, ok_se_kind)


func _show_load_modal(title_text: String, msg_text: String, ok_text: String, on_confirm: Callable, show_cancel: bool, ok_se_kind: String = "ok") -> void:
	if _load_modal_overlay == null:
		return
	_load_modal_title_label.text = title_text
	_load_modal_msg_label.text = msg_text
	_load_modal_confirm_callback = on_confirm
	for ch in _load_modal_buttons_row.get_children():
		_load_modal_buttons_row.remove_child(ch)
		ch.queue_free()

	var ok_btn := Button.new()
	ok_btn.name = "ModalOkButton"
	ok_btn.text = ok_text
	ok_btn.set_meta(&"system_se_kind", "none")
	ok_btn.custom_minimum_size = Vector2(120, 38)
	WindowSkinHelper.apply_runtime_button_style(ok_btn, false, false, 10.0, 6.0, 10.0, 6.0)
	ok_btn.pressed.connect(func() -> void:
		match ok_se_kind:
			"save_delete":
				AudioManager.play_system_save_delete()
			"save":
				AudioManager.play_system_save()
			"load":
				AudioManager.play_system_load()
			"none":
				pass
			_:
				AudioManager.play_system_ok()
		var cb := _load_modal_confirm_callback
		_close_load_modal()
		if cb.is_valid():
			cb.call()
	)
	_load_modal_buttons_row.add_child(ok_btn)

	if show_cancel:
		var cancel_btn := Button.new()
		cancel_btn.name = "ModalCancelButton"
		cancel_btn.text = "キャンセル"
		cancel_btn.set_meta(&"system_se_kind", "none")
		cancel_btn.custom_minimum_size = Vector2(120, 38)
		WindowSkinHelper.apply_runtime_button_style(cancel_btn, false, false, 10.0, 6.0, 10.0, 6.0)
		cancel_btn.pressed.connect(func() -> void:
			AudioManager.play_system_cancel()
			_close_load_modal()
		)
		_load_modal_buttons_row.add_child(cancel_btn)

		ok_btn.focus_neighbor_left = ok_btn.get_path_to(ok_btn)
		ok_btn.focus_neighbor_right = ok_btn.get_path_to(cancel_btn)
		ok_btn.focus_neighbor_top = ok_btn.get_path_to(ok_btn)
		ok_btn.focus_neighbor_bottom = ok_btn.get_path_to(ok_btn)
		cancel_btn.focus_neighbor_left = cancel_btn.get_path_to(ok_btn)
		cancel_btn.focus_neighbor_right = cancel_btn.get_path_to(cancel_btn)
		cancel_btn.focus_neighbor_top = cancel_btn.get_path_to(cancel_btn)
		cancel_btn.focus_neighbor_bottom = cancel_btn.get_path_to(cancel_btn)

		_load_modal_overlay.visible = true
		cancel_btn.grab_focus()
	else:
		ok_btn.focus_neighbor_left = ok_btn.get_path_to(ok_btn)
		ok_btn.focus_neighbor_right = ok_btn.get_path_to(ok_btn)
		ok_btn.focus_neighbor_top = ok_btn.get_path_to(ok_btn)
		ok_btn.focus_neighbor_bottom = ok_btn.get_path_to(ok_btn)
		_load_modal_overlay.visible = true
		ok_btn.grab_focus()


func _close_load_modal() -> void:
	_load_modal_confirm_callback = Callable()
	if _load_modal_overlay != null:
		_load_modal_overlay.visible = false
	if _load_overlay != null and _load_overlay.visible:
		var back_btn := _load_body_box.get_node_or_null("SlotListBackButton") as Button
		if back_btn != null:
			_rebuild_load_slot_list(_load_menu_mode, back_btn)


func _start_backup_slot(slot_idx: int) -> void:
	var session := GameSessionManager.get_or_create_session()
	if not bool(session.get_slot_summary(slot_idx).get("exists", false)):
		_show_load_notice("バックアップ不可", "スロット %d にはセーブデータがありません。" % slot_idx)
		return
	_pending_backup_slot = slot_idx
	if _backup_file_dialog != null:
		_backup_file_dialog.current_dir = DatabaseStorage.get_downloads_dir()
		_backup_file_dialog.current_file = session.build_suggested_save_backup_filename(slot_idx)
		_backup_file_dialog.popup_centered_ratio(0.75)


func _execute_backup_to_path(slot_idx: int, dest_path: String) -> void:
	var session := GameSessionManager.get_or_create_session()
	var res := session.export_save_slot_to_file(slot_idx, dest_path)
	var ok := bool(res.get("ok", false))
	_show_load_notice("バックアップ完了" if ok else "バックアップ失敗", str(res.get("message", "")))


func _start_import_to_slot(slot_idx: int) -> void:
	_pending_import_slot = slot_idx
	if _import_file_dialog != null:
		_import_file_dialog.current_dir = DatabaseStorage.get_downloads_dir()
		_import_file_dialog.popup_centered_ratio(0.75)


func _handle_import_file_selected(slot_idx: int, src_path: String) -> void:
	var session := GameSessionManager.get_or_create_session()
	var check := session.validate_external_save_file(src_path)
	if not bool(check.get("ok", false)):
		_show_load_notice("読み込み失敗", str(check.get("message", "無効なセーブファイルです。")))
		return
	var exists := bool(session.get_slot_summary(slot_idx).get("exists", false))
	if exists:
		_show_load_confirm(
			"セーブデータ上書き確認",
			"スロット %d には既存のセーブデータがあります。\n選択した外部セーブファイルで上書きしますか？" % slot_idx,
			"上書きする",
			func() -> void:
				_execute_import_to_slot(slot_idx, src_path)
		)
	else:
		_execute_import_to_slot(slot_idx, src_path)


func _execute_import_to_slot(slot_idx: int, src_path: String) -> void:
	var session := GameSessionManager.get_or_create_session()
	var res := session.import_save_slot_from_file(slot_idx, src_path)
	var ok := bool(res.get("ok", false))
	_refresh_save_status_label()
	_rebuild_load_slot_list(_load_menu_mode)
	_show_load_notice("読み込み完了" if ok else "読み込み失敗", str(res.get("message", "")))


func _confirm_delete_slot(slot_idx: int) -> void:
	var session := GameSessionManager.get_or_create_session()
	if not bool(session.get_slot_summary(slot_idx).get("exists", false)):
		_show_load_notice("削除不可", "スロット %d にはセーブデータがありません。" % slot_idx)
		return
	_show_load_confirm(
		"セーブデータ削除確認",
		"スロット %d のセーブデータを削除しますか？\nこの操作は取り消せません。" % slot_idx,
		"削除する",
		func() -> void:
			_execute_delete_slot(slot_idx),
		"save_delete"
	)


func _execute_delete_slot(slot_idx: int) -> void:
	var session := GameSessionManager.get_or_create_session()
	var res := session.delete_save_slot(slot_idx)
	var ok := bool(res.get("ok", false))
	_refresh_save_status_label()
	_rebuild_load_slot_list(_load_menu_mode)
	_show_load_notice("削除完了" if ok else "削除失敗", str(res.get("message", "")))


func _execute_load_slot(slot_idx: int) -> void:
	var res := GameSessionManager.prepare_load_game(slot_idx)
	if not bool(res.get("ok", false)):
		if status_label != null:
			status_label.text = str(res.get("message", "ロードに失敗しました。"))
		_show_load_notice("ロード失敗", str(res.get("message", "ロードに失敗しました。")))
		return
	if _load_overlay != null:
		_load_overlay.visible = false
	# ロード音 (SE) を切断せず鳴り切らせるため、BGM / BGS / ME のみ停止する
	AudioManager.stop_bgm()
	AudioManager.stop_bgs()
	AudioManager.stop_me(false)
	get_tree().change_scene_to_file(MAP_SCENE_PATH)


func _start_new_game_with_options(grant_all_items_and_equips: bool) -> void:
	if _new_game_dialog != null:
		_new_game_dialog.hide()
	AudioManager.stop_all_audio()
	GameSessionManager.prepare_new_game(grant_all_items_and_equips)
	get_tree().change_scene_to_file(MAP_SCENE_PATH)


func _on_new_game_pressed() -> void:
	if not _version_block_error.is_empty():
		return
	# プレイヤー用ビルド時は「全アイテム入手」確認ダイアログを出さずそのまま通常開始する
	if BuildMode.is_player_runtime_build():
		_start_new_game_with_options(false)
		return
	if _new_game_dialog != null:
		_new_game_dialog.popup_centered()
	else:
		_start_new_game_with_options(false)


func _on_load_game_pressed() -> void:
	if not _version_block_error.is_empty():
		return
	if _load_overlay != null:
		_set_title_menu_focus_enabled(false)
		_load_overlay.visible = true
		_set_load_menu_mode(LoadMenuMode.ROOT)


func _on_quit_game_pressed() -> void:
	if _quit_overlay != null:
		_set_title_menu_focus_enabled(false)
		_quit_overlay.visible = true
		if not _quit_buttons.is_empty():
			_quit_buttons[_quit_buttons.size() - 1].grab_focus()


func _close_quit_overlay() -> void:
	if _quit_overlay != null:
		_quit_overlay.visible = false
	_set_title_menu_focus_enabled(true)
	if quit_game_button != null:
		quit_game_button.grab_focus()
