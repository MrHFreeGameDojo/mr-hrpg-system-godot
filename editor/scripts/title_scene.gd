extends Control

## ゲーム起動時のタイトル画面コントローラ。
## 使用するゲームデータの選択・新規作成・名称変更・削除・書出・読込と、
## 「スタート」（戦闘画面）・「エディター」（データベース編集画面）への遷移を行う。

const GAME_TITLE_SCENE_PATH := "res://core/scenes/title/game_title_scene.tscn"
const BATTLE_SCENE_PATH := "res://core/scenes/battle/battle_test_scene.tscn"
const EDITOR_SCENE_PATH := "res://editor/scenes/database_editor_scene.tscn"
const MAP_TEST_SCENE_PATH := "res://core/scenes/map/map_prototype_scene.tscn"
const MAP_EDITOR_SCENE_PATH := "res://editor/scenes/map_editor_scene.tscn"
const _DisplayWindowHelper := preload("res://core/scripts/common/display_window_helper.gd")
const _EditorUiThemeHelper := preload("res://editor/scripts/editor_ui_theme_helper.gd")
const _EditorTouchAndKeyboardHelper := preload("res://editor/scripts/editor_touch_and_keyboard_helper.gd")
const MRH_LICENSE_PATH := "res://resources/license_MrH/MrHRPGSystem_License.txt"
const MRH_CREDIT_PATH := "res://resources/license_MrH/MrHRPGSystem_Credit.txt"
const EFFEKSEER_LICENSE_PATH := "res://resources/license_MrH/Effekseer_LICENSE.txt"
const MPLUS_LICENSE_PATH := "res://resources/license_MrH/Mplus_OFL.txt"
const LICENSE_DIR_PATH := "res://resources/license/"
const MIT_LICENSE_PATH := "res://resources/license/MIT_License.txt"
const COPYRIGHT_PATH := "res://resources/license/COPYRIGHT.txt"

@onready var menu_vbox: VBoxContainer = $CenterContainer/PanelContainer/VBoxContainer
@onready var start_button: Button = $CenterContainer/PanelContainer/VBoxContainer/StartButton
@onready var editor_button: Button = $CenterContainer/PanelContainer/VBoxContainer/EditorButton
@onready var quit_button: Button = $CenterContainer/PanelContainer/VBoxContainer/QuitButton
@onready var version_label: Label = get_node_or_null("VersionLabel") as Label

var _game_select_opt: OptionButton = null
var _game_ids: PackedStringArray = PackedStringArray()
var _delete_game_btn: Button = null
var _status_label: Label = null

var _new_game_dialog: ConfirmationDialog = null
var _new_game_name_edit: LineEdit = null
var _new_game_folder_edit: LineEdit = null
var _new_game_validation_label: Label = null
var _new_game_mode_opt: OptionButton = null
var _rename_game_dialog: ConfirmationDialog = null
var _rename_game_edit: LineEdit = null
var _rename_game_folder_edit: LineEdit = null
var _rename_game_validation_label: Label = null
var _delete_game_dialog: ConfirmationDialog = null
var _info_dialog: AcceptDialog = null
var _export_file_dialog: FileDialog = null
var _import_dialog: AcceptDialog = null
var _import_as_new_check: CheckBox = null
var _import_downloads_list: ItemList = null
var _import_download_paths: PackedStringArray = PackedStringArray()
var _import_file_dialog: FileDialog = null
var _game_export_dialog: GameExportDialog = null
var _material_manager_dialog: MaterialManagerDialog = null
var _credits_dialog: AcceptDialog = null
var _credits_text_view: RichTextLabel = null
var _credits_mrh_credit_line: int = 0
var _credits_effekseer_line: int = 0
var _credits_mplus_line: int = 0
var _credits_mit_line: int = 0
var _credits_copyright_line: int = 0
var _credits_loaded: bool = false


func _ready() -> void:
	_DisplayWindowHelper.apply_editor_window_mode(get_tree())
	_EditorUiThemeHelper.apply_editor_theme(self)
	preload("res://core/scripts/common/touch_ui_helper.gd").apply_scrollbar_theme(self)
	_EditorTouchAndKeyboardHelper.attach_to(self)
	GameOptionsManager.set_runtime_input_enabled(false)
	var title_panel := get_node_or_null("CenterContainer/PanelContainer") as PanelContainer
	if title_panel != null:
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.11, 0.14, 0.21, 0.96)
		st.border_color = Color(0.28, 0.36, 0.50, 0.85)
		st.set_border_width_all(1)
		st.set_corner_radius_all(8)
		st.content_margin_left = 18.0
		st.content_margin_right = 18.0
		st.content_margin_top = 10.0
		st.content_margin_bottom = 10.0
		title_panel.add_theme_stylebox_override("panel", st)
	resized.connect(_apply_responsive_title_layout)
	start_button.pressed.connect(_on_start_pressed)
	editor_button.pressed.connect(_on_editor_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	_setup_version_label()

	# Android 等で対象プラットフォーム用の GDExtension (.so / .dll) が未同梱の場合に分かりやすく通知
	if not ClassDB.class_exists(&"BattleManager"):
		start_button.disabled = true
		editor_button.disabled = true
		var warn := Label.new()
		warn.text = "※ GDExtension コアライブラリ (libbattle_core) が読み込まれていません。\nAndroid 実機で実行するには bin/ に arm64 用 .so をビルドして再エクスポートしてください。"
		warn.modulate = Color(1.0, 0.45, 0.45)
		warn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		menu_vbox.add_child(warn)
	else:
		_setup_game_profile_section()
		_setup_game_profile_dialogs()
		_setup_map_menu_buttons()
		start_button.grab_focus()

	_setup_credits_ui()
	call_deferred("_apply_responsive_title_layout")


func _apply_responsive_title_layout() -> void:
	var title_panel := get_node_or_null("CenterContainer/PanelContainer") as PanelContainer
	if title_panel == null:
		return
	var vp_size := size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		var vp := get_viewport()
		if vp != null:
			vp_size = vp.get_visible_rect().size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		return
	# Android や広めの画面では操作ボタン群が1行に収まる幅にし、狭画面でははみ出さないよう縮小
	var desired_w := 680.0 if preload("res://core/scripts/common/touch_ui_helper.gd").is_android_environment() else 560.0
	var max_w := maxf(320.0, vp_size.x - 32.0)
	title_panel.custom_minimum_size = Vector2(minf(desired_w, max_w), 0.0)
	if menu_vbox != null:
		var sep := 5 if vp_size.y <= 680.0 else 6
		menu_vbox.add_theme_constant_override("separation", sep)


func _setup_version_label() -> void:
	if version_label == null:
		version_label = Label.new()
		version_label.name = "VersionLabel"
		version_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		version_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		version_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
		version_label.offset_left = -280.0
		version_label.offset_top = -52.0
		version_label.offset_right = -16.0
		version_label.offset_bottom = -12.0
		version_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		version_label.add_theme_color_override("font_color", Color(0.65, 0.74, 0.86, 0.9))
		version_label.add_theme_font_size_override("font_size", 13)
		version_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		version_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		add_child(version_label)
	version_label.text = AppVersion.get_title_corner_text()


func _setup_map_menu_buttons() -> void:
	if menu_vbox == null or quit_button == null:
		return
	var test_row := HBoxContainer.new()
	test_row.add_theme_constant_override("separation", 8)

	var battle_test_btn := Button.new()
	battle_test_btn.name = "BattleTestButton"
	battle_test_btn.text = "戦闘テスト"
	battle_test_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	battle_test_btn.custom_minimum_size = Vector2(0, 38)
	battle_test_btn.pressed.connect(func() -> void:
		if not _check_active_game_data_version_guard():
			return
		get_tree().change_scene_to_file(BATTLE_SCENE_PATH)
	)
	test_row.add_child(battle_test_btn)

	var map_test_btn := Button.new()
	map_test_btn.text = "マップテスト（プロトタイプ）"
	map_test_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_test_btn.custom_minimum_size = Vector2(0, 38)
	map_test_btn.pressed.connect(func() -> void:
		if not _check_active_game_data_version_guard():
			return
		GameSessionManager.launched_from_game_title = false
		GameSessionManager.recreate_game_session()
		get_tree().change_scene_to_file(MAP_TEST_SCENE_PATH)
	)
	test_row.add_child(map_test_btn)

	menu_vbox.add_child(test_row)
	menu_vbox.move_child(test_row, quit_button.get_index())

	var map_editor_btn := Button.new()
	map_editor_btn.text = "マップ・通行エディター"
	map_editor_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_editor_btn.custom_minimum_size = Vector2(0, 38)
	map_editor_btn.pressed.connect(func() -> void:
		if not _check_active_game_data_version_guard():
			return
		get_tree().change_scene_to_file(MAP_EDITOR_SCENE_PATH)
	)
	menu_vbox.add_child(map_editor_btn)
	menu_vbox.move_child(map_editor_btn, quit_button.get_index())

	var material_manager_btn := Button.new()
	material_manager_btn.name = "MaterialManagerButton"
	material_manager_btn.text = "素材管理"
	material_manager_btn.tooltip_text = "プロジェクト内の音声・エフェクト・画像素材を一覧表示・プレビュー・インポート・エクスポート・削除します。"
	material_manager_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	material_manager_btn.custom_minimum_size = Vector2(0, 38)
	material_manager_btn.pressed.connect(_on_material_manager_pressed)
	menu_vbox.add_child(material_manager_btn)
	menu_vbox.move_child(material_manager_btn, quit_button.get_index())

	var game_export_btn := Button.new()
	game_export_btn.name = "GameExportButton"
	game_export_btn.text = "ゲーム出力"
	game_export_btn.tooltip_text = "プレイヤー用ランタイムと現在のゲームデータから配布用パッケージ (.zip / .apk) を出力します。"
	game_export_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	game_export_btn.custom_minimum_size = Vector2(0, 38)
	game_export_btn.pressed.connect(_on_game_export_pressed)
	menu_vbox.add_child(game_export_btn)
	menu_vbox.move_child(game_export_btn, quit_button.get_index())


func _setup_game_profile_section() -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)

	var select_row := HBoxContainer.new()
	select_row.add_theme_constant_override("separation", 8)

	var lbl := Label.new()
	lbl.text = "使用ゲームデータ:"
	select_row.add_child(lbl)

	_game_select_opt = OptionButton.new()
	_game_select_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_game_select_opt.clip_text = true
	_game_select_opt.item_selected.connect(func(idx: int) -> void:
		if idx >= 0 and idx < _game_ids.size():
			DatabaseStorage.set_active_game_id(_game_ids[idx])
			_update_delete_button_state()
			_refresh_active_game_status()
	)
	select_row.add_child(_game_select_opt)
	box.add_child(select_row)

	var actions_flow := HFlowContainer.new()
	actions_flow.add_theme_constant_override("h_separation", 6)
	actions_flow.add_theme_constant_override("v_separation", 4)

	var new_btn := Button.new()
	new_btn.text = "新規作成"
	new_btn.tooltip_text = "新しいゲームデータを作成して切り替えます。"
	new_btn.pressed.connect(_on_new_game_pressed)
	actions_flow.add_child(new_btn)

	var rename_btn := Button.new()
	rename_btn.text = "名称変更"
	rename_btn.tooltip_text = "現在選択中のゲームデータの名前を変更します。"
	rename_btn.pressed.connect(_on_rename_game_pressed)
	actions_flow.add_child(rename_btn)

	_delete_game_btn = Button.new()
	_delete_game_btn.text = "削除"
	_delete_game_btn.pressed.connect(_on_delete_game_pressed)
	actions_flow.add_child(_delete_game_btn)

	var export_btn := Button.new()
	export_btn.text = "Downloadへ書出"
	export_btn.tooltip_text = "現在選択中のゲームデータを ZIP として Download フォルダへ書き出します。"
	export_btn.pressed.connect(_on_export_pressed)
	actions_flow.add_child(export_btn)

	var import_btn := Button.new()
	import_btn.text = "ストレージから読込"
	import_btn.tooltip_text = "Download フォルダや端末ストレージからゲームデータ (.zip) を読み込みます。"
	import_btn.pressed.connect(_on_open_import_dialog)
	actions_flow.add_child(import_btn)

	box.add_child(actions_flow)

	_status_label = Label.new()
	_status_label.add_theme_font_size_override("font_size", 12)
	_status_label.modulate = Color(0.74, 0.84, 0.96)
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_status_label)

	menu_vbox.add_child(box)
	menu_vbox.move_child(box, start_button.get_index())
	_refresh_game_profile_selector()


func _setup_game_profile_dialogs() -> void:
	_info_dialog = AcceptDialog.new()
	_info_dialog.title = "通知"
	add_child(_info_dialog)

	# 新規ゲームデータ作成ダイアログ
	_new_game_dialog = ConfirmationDialog.new()
	_new_game_dialog.title = "新規ゲームデータ作成"
	_new_game_dialog.ok_button_text = "作成"
	_new_game_dialog.cancel_button_text = "キャンセル"
	var new_vb := VBoxContainer.new()
	new_vb.custom_minimum_size = Vector2(440, 0)
	new_vb.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	new_vb.add_theme_constant_override("separation", 6)

	var name_lbl := Label.new()
	name_lbl.text = "作成するゲームデータの名前:"
	new_vb.add_child(name_lbl)

	_new_game_name_edit = LineEdit.new()
	_new_game_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_new_game_name_edit.placeholder_text = "例: オリジナルRPG"
	_new_game_name_edit.text_changed.connect(func(_t: String) -> void:
		_validate_new_game_inputs()
	)
	new_vb.add_child(_new_game_name_edit)

	var folder_lbl := Label.new()
	folder_lbl.text = "フォルダ名（半角英数のみ）:"
	new_vb.add_child(folder_lbl)

	_new_game_folder_edit = LineEdit.new()
	_new_game_folder_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_new_game_folder_edit.placeholder_text = "例: originalrpg (A-Z, a-z, 0-9 のみ)"
	_new_game_folder_edit.text_changed.connect(func(_t: String) -> void:
		_validate_new_game_inputs()
	)
	new_vb.add_child(_new_game_folder_edit)

	_new_game_validation_label = Label.new()
	_new_game_validation_label.custom_minimum_size = Vector2(440, 38)
	_new_game_validation_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_new_game_validation_label.add_theme_font_size_override("font_size", 12)
	_new_game_validation_label.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	new_vb.add_child(_new_game_validation_label)

	var mode_lbl := Label.new()
	mode_lbl.text = "初期データの内容:"
	new_vb.add_child(mode_lbl)

	_new_game_mode_opt = OptionButton.new()
	_new_game_mode_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_new_game_mode_opt.clip_text = true
	_new_game_mode_opt.add_item("標準テンプレートから作成（サンプル一式を複製）", 0)
	_new_game_mode_opt.add_item("現在選択中のゲームデータを複製して作成", 1)
	_new_game_mode_opt.add_item("空のゲームデータとして新規作成（全DB初期状態）", 2)
	new_vb.add_child(_new_game_mode_opt)

	_new_game_dialog.add_child(new_vb)
	_new_game_dialog.confirmed.connect(_on_new_game_confirmed)
	add_child(_new_game_dialog)

	# 名称変更ダイアログ
	_rename_game_dialog = ConfirmationDialog.new()
	_rename_game_dialog.title = "ゲームデータ名称・フォルダ名変更"
	_rename_game_dialog.ok_button_text = "変更"
	_rename_game_dialog.cancel_button_text = "キャンセル"
	var ren_vb := VBoxContainer.new()
	ren_vb.custom_minimum_size = Vector2(440, 0)
	ren_vb.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	ren_vb.add_theme_constant_override("separation", 6)

	var ren_lbl := Label.new()
	ren_lbl.text = "新しいゲームデータ名:"
	ren_vb.add_child(ren_lbl)
	_rename_game_edit = LineEdit.new()
	_rename_game_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rename_game_edit.placeholder_text = "例: オリジナルRPG"
	_rename_game_edit.text_changed.connect(func(_t: String) -> void:
		_validate_rename_game_inputs()
	)
	ren_vb.add_child(_rename_game_edit)

	var ren_folder_lbl := Label.new()
	ren_folder_lbl.text = "フォルダ名（半角英数のみ）:"
	ren_vb.add_child(ren_folder_lbl)
	_rename_game_folder_edit = LineEdit.new()
	_rename_game_folder_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rename_game_folder_edit.placeholder_text = "例: originalrpg (A-Z, a-z, 0-9 のみ)"
	_rename_game_folder_edit.text_changed.connect(func(_t: String) -> void:
		_validate_rename_game_inputs()
	)
	ren_vb.add_child(_rename_game_folder_edit)

	_rename_game_validation_label = Label.new()
	_rename_game_validation_label.custom_minimum_size = Vector2(440, 38)
	_rename_game_validation_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rename_game_validation_label.add_theme_font_size_override("font_size", 12)
	_rename_game_validation_label.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	ren_vb.add_child(_rename_game_validation_label)

	_rename_game_dialog.add_child(ren_vb)
	_rename_game_dialog.confirmed.connect(_on_rename_game_confirmed)
	add_child(_rename_game_dialog)

	# 削除確認ダイアログ
	_delete_game_dialog = ConfirmationDialog.new()
	_delete_game_dialog.title = "ゲームデータ削除"
	_delete_game_dialog.ok_button_text = "削除する"
	_delete_game_dialog.cancel_button_text = "キャンセル"
	_delete_game_dialog.confirmed.connect(_on_delete_game_confirmed)
	add_child(_delete_game_dialog)

	# 書き出し先選択フォールバック用 FileDialog
	_export_file_dialog = FileDialog.new()
	_export_file_dialog.title = "書き出し先を選択 (ZIP)"
	_export_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_export_file_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	_export_file_dialog.use_native_dialog = true
	_export_file_dialog.filters = PackedStringArray(["*.zip ; MrHRPG ゲームデータパッケージ"])
	_export_file_dialog.file_selected.connect(func(path: String) -> void:
		var res := DatabaseStorage.export_to_zip(path)
		if res.get("ok", false):
			_show_info("書き出し完了", "ゲームデータを書き出しました:\n%s" % str(res.get("path", path)))
		else:
			_show_info("書き出し失敗", str(res.get("error", "不明なエラー")))
	)
	add_child(_export_file_dialog)

	# ストレージから読込ダイアログ
	_import_dialog = AcceptDialog.new()
	_import_dialog.title = "ストレージからゲームデータを読み込み"
	_import_dialog.ok_button_text = "選択したZIPを読み込む"
	_import_dialog.add_button("ファイルを選択...", false, "browse")
	_import_dialog.add_cancel_button("キャンセル")

	var imp_vb := VBoxContainer.new()
	imp_vb.custom_minimum_size = Vector2(460, 260)
	imp_vb.add_theme_constant_override("separation", 8)

	_import_as_new_check = CheckBox.new()
	_import_as_new_check.text = "新しいゲームデータとして共存追加する（OFFで現在のデータへ上書き）"
	_import_as_new_check.button_pressed = true
	imp_vb.add_child(_import_as_new_check)

	var dl_lbl := Label.new()
	dl_lbl.text = "Download フォルダ内のゲームデータ (.zip):"
	imp_vb.add_child(dl_lbl)

	_import_downloads_list = ItemList.new()
	_import_downloads_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_import_downloads_list.item_activated.connect(func(idx: int) -> void:
		if idx >= 0 and idx < _import_download_paths.size():
			_import_dialog.hide()
			_execute_import_zip(_import_download_paths[idx])
	)
	imp_vb.add_child(_import_downloads_list)

	_import_dialog.add_child(imp_vb)
	_import_dialog.confirmed.connect(func() -> void:
		var sel := _import_downloads_list.get_selected_items()
		if sel.is_empty():
			_show_info("未選択", "一覧から ZIP ファイルを選択するか、「ファイルを選択...」を押してください。")
			return
		var idx: int = sel[0]
		if idx >= 0 and idx < _import_download_paths.size():
			_execute_import_zip(_import_download_paths[idx])
	)
	_import_dialog.custom_action.connect(func(action_name: StringName) -> void:
		if action_name == &"browse":
			_import_dialog.hide()
			_import_file_dialog.current_dir = DatabaseStorage.get_downloads_dir()
			_import_file_dialog.popup_centered_ratio(0.75)
	)
	add_child(_import_dialog)

	_import_file_dialog = FileDialog.new()
	_import_file_dialog.title = "読み込むゲームデータ (.zip) を選択"
	_import_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_import_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_import_file_dialog.use_native_dialog = true
	_import_file_dialog.filters = PackedStringArray(["*.zip ; MrHRPG ゲームデータパッケージ"])
	_import_file_dialog.file_selected.connect(func(path: String) -> void:
		_execute_import_zip(path)
	)
	add_child(_import_file_dialog)

	_game_export_dialog = GameExportDialog.new()
	_game_export_dialog.export_completed.connect(func(res: Dictionary) -> void:
		if bool(res.get("ok", false)):
			_update_status("ゲーム出力完了: %s" % str(res.get("path", "")).get_file())
	)
	add_child(_game_export_dialog)


func _refresh_game_profile_selector() -> void:
	if _game_select_opt == null:
		return
	_game_select_opt.clear()
	_game_ids.clear()
	var profiles := DatabaseStorage.list_game_profiles()
	var active_id := DatabaseStorage.get_active_game_id()
	var sel_idx := 0
	for i in range(profiles.size()):
		var gid := str(profiles[i].get("id", ""))
		var gname := str(profiles[i].get("name", gid))
		_game_ids.push_back(gid)
		_game_select_opt.add_item("%s (%s)" % [gname, gid], i)
		if gid == active_id:
			sel_idx = i
	if not _game_ids.is_empty():
		_game_select_opt.select(sel_idx)
	_update_delete_button_state()
	_refresh_active_game_status()


func _refresh_active_game_status() -> void:
	var ver_check := DatabaseStorage.check_game_profile_version_compatible()
	if not bool(ver_check.get("ok", true)):
		if _status_label != null:
			_status_label.modulate = Color(1.0, 0.45, 0.45)
		_update_status(str(ver_check.get("error", "未来バージョンのゲームデータのため読み込めません。")))
	else:
		if _status_label != null:
			_status_label.modulate = Color(0.74, 0.84, 0.96)
		_update_status("選択中: %s" % DatabaseStorage.get_storage_display_path())


func _check_active_game_data_version_guard() -> bool:
	var ver_check := DatabaseStorage.check_game_profile_version_compatible()
	if not bool(ver_check.get("ok", true)):
		var msg := str(ver_check.get("error", "未来バージョンのゲームデータのため読み込めません。"))
		_refresh_active_game_status()
		_show_info("読み込み不可（未来バージョン）", msg)
		return false
	return true


func _update_delete_button_state() -> void:
	if _delete_game_btn == null:
		return
	var active_id := DatabaseStorage.get_active_game_id()
	var reason := DatabaseStorage.get_delete_block_reason(active_id)
	var can_delete := reason.is_empty()
	_delete_game_btn.disabled = not can_delete
	_delete_game_btn.tooltip_text = "現在選択中のゲームデータを削除します。" if can_delete else reason


func _update_status(text: String) -> void:
	if _status_label != null:
		_status_label.text = text


func _show_info(title_text: String, body_text: String) -> void:
	if _info_dialog == null:
		return
	_info_dialog.title = title_text
	_info_dialog.dialog_text = body_text
	_info_dialog.popup_centered()


func _validate_new_game_inputs() -> bool:
	if _new_game_dialog == null:
		return false
	var game_name := _new_game_name_edit.text.strip_edges() if _new_game_name_edit != null else ""
	var folder_name := _new_game_folder_edit.text if _new_game_folder_edit != null else ""
	var ok_btn := _new_game_dialog.get_ok_button()

	if game_name.is_empty():
		if _new_game_validation_label != null:
			_new_game_validation_label.text = "ゲーム名を入力してください。"
			_new_game_validation_label.modulate = Color(1.0, 0.45, 0.45)
		if ok_btn != null:
			ok_btn.disabled = true
		return false

	var check := DatabaseStorage.validate_new_folder_name(folder_name)
	if not check.get("ok", false):
		if _new_game_validation_label != null:
			_new_game_validation_label.text = str(check.get("error", "フォルダ名が不正です。"))
			_new_game_validation_label.modulate = Color(1.0, 0.45, 0.45)
		if ok_btn != null:
			ok_btn.disabled = true
		return false

	if _new_game_validation_label != null:
		_new_game_validation_label.text = "作成先: %s" % DatabaseStorage.get_user_database_dir(folder_name)
		_new_game_validation_label.modulate = Color(0.74, 0.84, 0.96)
	if ok_btn != null:
		ok_btn.disabled = false
	return true


func _on_new_game_pressed() -> void:
	if _new_game_name_edit != null:
		_new_game_name_edit.text = "ゲームデータ%d" % (DatabaseStorage.list_game_profiles().size() + 1)
	if _new_game_folder_edit != null:
		_new_game_folder_edit.text = DatabaseStorage.generate_default_folder_name()
	if _new_game_mode_opt != null:
		_new_game_mode_opt.select(0)
	_validate_new_game_inputs()
	if _new_game_dialog != null:
		_new_game_dialog.reset_size()
		_new_game_dialog.popup_centered()


func _on_new_game_confirmed() -> void:
	if not _validate_new_game_inputs():
		if _new_game_dialog != null:
			_new_game_dialog.reset_size()
			_new_game_dialog.popup_centered()
		return
	var mode_id := _new_game_mode_opt.get_selected_id() if _new_game_mode_opt != null else 0
	var copy_from := DatabaseStorage.get_active_game_id() if mode_id == 1 else ""
	var create_empty := (mode_id == 2)
	var folder_name := _new_game_folder_edit.text if _new_game_folder_edit != null else ""
	var result := DatabaseStorage.create_game_profile_with_result(
		_new_game_name_edit.text,
		folder_name,
		copy_from,
		create_empty
	)
	if not result.get("ok", false):
		_show_info("作成失敗", str(result.get("error", "ゲームデータの作成に失敗しました。")))
		return
	var created_name := str(result.get("name", ""))
	_refresh_game_profile_selector()
	_update_status("ゲームデータ「%s」(%s) を新規作成して切り替えました。" % [created_name, str(result.get("id", ""))])


func _validate_rename_game_inputs() -> bool:
	if _rename_game_dialog == null:
		return false
	var active_id := DatabaseStorage.get_active_game_id()
	var game_name := _rename_game_edit.text.strip_edges() if _rename_game_edit != null else ""
	var folder_name := _rename_game_folder_edit.text if _rename_game_folder_edit != null else active_id
	var ok_btn := _rename_game_dialog.get_ok_button()

	if game_name.is_empty():
		if _rename_game_validation_label != null:
			_rename_game_validation_label.text = "ゲーム名を入力してください。"
			_rename_game_validation_label.modulate = Color(1.0, 0.45, 0.45)
		if ok_btn != null:
			ok_btn.disabled = true
		return false

	if active_id == DatabaseStorage.DEFAULT_GAME_ID:
		if _rename_game_validation_label != null:
			_rename_game_validation_label.text = "※ 標準データ (%s) のフォルダ名は変更できません（ゲーム名のみ変更可）。" % DatabaseStorage.DEFAULT_GAME_ID
			_rename_game_validation_label.modulate = Color(0.74, 0.84, 0.96)
		if ok_btn != null:
			ok_btn.disabled = false
		return true

	if folder_name != active_id:
		var check := DatabaseStorage.validate_new_folder_name(folder_name, active_id)
		if not check.get("ok", false):
			if _rename_game_validation_label != null:
				_rename_game_validation_label.text = str(check.get("error", "フォルダ名が不正です。"))
				_rename_game_validation_label.modulate = Color(1.0, 0.45, 0.45)
			if ok_btn != null:
				ok_btn.disabled = true
			return false
		if _rename_game_validation_label != null:
			_rename_game_validation_label.text = "変更後: %s" % DatabaseStorage.get_user_database_dir(folder_name)
			_rename_game_validation_label.modulate = Color(0.74, 0.84, 0.96)
	else:
		if _rename_game_validation_label != null:
			_rename_game_validation_label.text = "現在地: %s" % DatabaseStorage.get_user_database_dir(folder_name)
			_rename_game_validation_label.modulate = Color(0.74, 0.84, 0.96)

	if ok_btn != null:
		ok_btn.disabled = false
	return true


func _on_rename_game_pressed() -> void:
	if not _check_active_game_data_version_guard():
		return
	var active_id := DatabaseStorage.get_active_game_id()
	if _rename_game_edit != null:
		_rename_game_edit.text = DatabaseStorage.get_active_game_name()
	if _rename_game_folder_edit != null:
		_rename_game_folder_edit.text = active_id
		_rename_game_folder_edit.editable = (active_id != DatabaseStorage.DEFAULT_GAME_ID)
	_validate_rename_game_inputs()
	if _rename_game_dialog != null:
		_rename_game_dialog.reset_size()
		_rename_game_dialog.popup_centered()


func _on_rename_game_confirmed() -> void:
	if not _validate_rename_game_inputs():
		if _rename_game_dialog != null:
			_rename_game_dialog.reset_size()
			_rename_game_dialog.popup_centered()
		return
	var active_id := DatabaseStorage.get_active_game_id()
	var target_folder := ""
	if active_id != DatabaseStorage.DEFAULT_GAME_ID and _rename_game_folder_edit != null:
		target_folder = _rename_game_folder_edit.text
	var result := DatabaseStorage.rename_game_profile_full(active_id, _rename_game_edit.text, target_folder)
	if not result.get("ok", false):
		_show_info("名称変更失敗", str(result.get("error", "ゲームデータの変更に失敗しました。")))
		return
	_refresh_game_profile_selector()
	_update_status("ゲームデータを「%s」(%s) に変更しました。" % [str(result.get("name", "")), str(result.get("id", ""))])


func _on_delete_game_pressed() -> void:
	if _delete_game_dialog == null:
		return
	var active_id := DatabaseStorage.get_active_game_id()
	var block_reason := DatabaseStorage.get_delete_block_reason(active_id)
	if not block_reason.is_empty():
		_show_info("削除できません", block_reason)
		return
	var active_name := DatabaseStorage.get_active_game_name()
	_delete_game_dialog.dialog_text = "ゲームデータ「%s」(%s) を削除しますか？\nこの操作は取り消せません。" % [active_name, active_id]
	_delete_game_dialog.popup_centered()


func _on_delete_game_confirmed() -> void:
	var target_id := DatabaseStorage.get_active_game_id()
	var target_name := DatabaseStorage.get_active_game_name()
	if DatabaseStorage.delete_game_profile(target_id):
		_refresh_game_profile_selector()
		_update_status("ゲームデータ「%s」を削除しました。" % target_name)
	else:
		var reason := DatabaseStorage.get_delete_block_reason(target_id)
		_show_info("削除できません", reason if not reason.is_empty() else "このゲームデータは削除できません。")


func _on_export_pressed() -> void:
	if not _check_active_game_data_version_guard():
		return
	if OS.get_name() == "Android":
		OS.request_permissions()
	var dl_dir := DatabaseStorage.get_downloads_dir()
	var file_name := DatabaseStorage.build_suggested_export_filename()
	var full_path := dl_dir.path_join(file_name)
	var res := DatabaseStorage.export_to_zip(full_path)
	if res.get("ok", false):
		_update_status("Downloadへ書き出しました: %s" % file_name)
		_show_info("書き出し完了", "Download フォルダへ書き出しました:\n%s" % full_path)
	else:
		_export_file_dialog.current_dir = dl_dir
		_export_file_dialog.current_file = file_name
		_export_file_dialog.popup_centered_ratio(0.75)


func _on_open_import_dialog() -> void:
	if OS.get_name() == "Android":
		OS.request_permissions()
	_import_downloads_list.clear()
	_import_download_paths = DatabaseStorage.list_zip_files_in_downloads()
	if _import_download_paths.is_empty():
		_import_downloads_list.add_item("（Downloadフォルダに .zip が見つかりません。「ファイルを選択...」から指定できます）")
		_import_downloads_list.set_item_disabled(0, true)
	else:
		for p: String in _import_download_paths:
			_import_downloads_list.add_item(p.get_file())
		_import_downloads_list.select(0)
	_import_dialog.popup_centered()


func _execute_import_zip(zip_path: String) -> void:
	var as_new := _import_as_new_check.button_pressed if _import_as_new_check != null else true
	var res := DatabaseStorage.import_from_zip(zip_path, as_new)
	if not res.get("ok", false):
		_show_info("読み込み失敗", str(res.get("error", "不明なエラー")))
		return
	_refresh_game_profile_selector()
	var msg := "ゲームデータ「%s」(%d ファイル) を読み込みました。" % [str(res.get("game_name", "")), int(res.get("file_count", 0))]
	_update_status(msg)
	_show_info("読み込み完了", msg)


func _setup_credits_ui() -> void:
	if menu_vbox != null and quit_button != null:
		var credits_btn := Button.new()
		credits_btn.name = "CreditsButton"
		credits_btn.text = "クレジット"
		credits_btn.custom_minimum_size = Vector2(0, 34)
		credits_btn.pressed.connect(_on_credits_pressed)
		menu_vbox.add_child(credits_btn)
		menu_vbox.move_child(credits_btn, quit_button.get_index())

	_credits_dialog = AcceptDialog.new()
	_credits_dialog.title = "クレジット / ライセンス"
	_credits_dialog.ok_button_text = "閉じる"

	var vb := VBoxContainer.new()
	vb.custom_minimum_size = Vector2(560, 340)
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 8)

	var jump_row := HFlowContainer.new()
	jump_row.add_theme_constant_override("h_separation", 6)
	jump_row.add_theme_constant_override("v_separation", 6)

	var jump_mrh_btn := Button.new()
	jump_mrh_btn.text = "MrHRPGSystem (先頭)"
	jump_mrh_btn.pressed.connect(func() -> void:
		if _credits_text_view != null:
			_credits_text_view.scroll_to_line(0)
	)
	jump_row.add_child(jump_mrh_btn)

	var jump_mrh_credit_btn := Button.new()
	jump_mrh_credit_btn.text = "MrHRPGSystem_Credit"
	jump_mrh_credit_btn.pressed.connect(func() -> void:
		if _credits_text_view != null:
			_credits_text_view.scroll_to_line(_credits_mrh_credit_line)
	)
	jump_row.add_child(jump_mrh_credit_btn)

	var jump_effekseer_btn := Button.new()
	jump_effekseer_btn.text = "Effekseer"
	jump_effekseer_btn.pressed.connect(func() -> void:
		if _credits_text_view != null:
			_credits_text_view.scroll_to_line(_credits_effekseer_line)
	)
	jump_row.add_child(jump_effekseer_btn)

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
	hint_lbl.text = "※ スクロールで各ライセンスを閲覧できます"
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


func build_editor_credits_text() -> String:
	var entries: Array[Dictionary] = [
		{ "title": "license_MrH/MrHRPGSystem_License.txt", "path": MRH_LICENSE_PATH },
		{ "title": "license_MrH/MrHRPGSystem_Credit.txt", "path": MRH_CREDIT_PATH },
		{ "title": "license_MrH/Effekseer_LICENSE.txt", "path": EFFEKSEER_LICENSE_PATH },
		{ "title": "license_MrH/Mplus_OFL.txt", "path": MPLUS_LICENSE_PATH },
		{ "title": "license/MIT_License.txt", "path": MIT_LICENSE_PATH },
		{ "title": "license/COPYRIGHT.txt", "path": COPYRIGHT_PATH },
	]

	var sep := "======================================================================"
	var full_text := ""
	_credits_mrh_credit_line = 0
	_credits_effekseer_line = 0
	_credits_mplus_line = 0
	_credits_mit_line = 0
	_credits_copyright_line = 0

	for i in range(entries.size()):
		var entry: Dictionary = entries[i]
		var title := str(entry.get("title", ""))
		var path := str(entry.get("path", ""))
		if i > 0:
			full_text += "\n\n\n"
		var start_line := full_text.count("\n")
		if path == MRH_CREDIT_PATH:
			_credits_mrh_credit_line = start_line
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


func _ensure_credits_loaded() -> void:
	if _credits_loaded or _credits_text_view == null:
		return
	_credits_text_view.text = build_editor_credits_text()
	_credits_loaded = true


func _on_credits_pressed() -> void:
	_ensure_credits_loaded()
	if _credits_text_view != null:
		_credits_text_view.scroll_to_line(0)
	if _credits_dialog != null:
		_DisplayWindowHelper.popup_dialog_responsive(_credits_dialog, 0.82, Vector2i(660, 420))


func _on_material_manager_pressed() -> void:
	if not _check_active_game_data_version_guard():
		return
	if _material_manager_dialog == null:
		_material_manager_dialog = MaterialManagerDialog.new()
		add_child(_material_manager_dialog)
	_material_manager_dialog.open_manager()


func _on_game_export_pressed() -> void:
	if not _check_active_game_data_version_guard():
		return
	if _game_export_dialog != null:
		_game_export_dialog.open_dialog()


func _on_start_pressed() -> void:
	if not _check_active_game_data_version_guard():
		return
	get_tree().change_scene_to_file(GAME_TITLE_SCENE_PATH)


func _on_editor_pressed() -> void:
	if not _check_active_game_data_version_guard():
		return
	get_tree().change_scene_to_file(EDITOR_SCENE_PATH)


func _on_quit_pressed() -> void:
	get_tree().quit()
