extends AcceptDialog
class_name GameExportDialog

## エディター側タイトル画面の「ゲーム出力」コマンドから開く配布用ゲーム出力設定・実行ダイアログ。
## Android 出力時は制作者がパッケージURL (ID)・アプリ名・キーストア・エイリアス・パスワードを
## 自由に設定・新規作成でき、Windows / Android 双方のエディタ上で完結動作する。

signal export_completed(result: Dictionary)

const DIALOG_SIZE := Vector2i(740, 560)

var _game_info_label: Label = null
var _output_dir_label: Label = null
var _platform_opt: OptionButton = null
var _encrypt_check: CheckBox = null
var _runtime_status_label: Label = null
var _forbidden_status_label: Label = null
var _log_view: RichTextLabel = null
var _export_btn: Button = null

# Android 制作者設定 UI
var _android_panel: PanelContainer = null
var _pkg_id_edit: LineEdit = null
var _app_name_edit: LineEdit = null
var _sign_mode_opt: OptionButton = null
var _ks_row: HBoxContainer = null
var _ks_path_edit: LineEdit = null
var _alias_row: HBoxContainer = null
var _alias_edit: LineEdit = null
var _pass_row: HBoxContainer = null
var _pass_edit: LineEdit = null
var _create_ks_btn: Button = null
var _ks_browse_dialog: FileDialog = null
var _ks_save_dialog: FileDialog = null


func _ready() -> void:
	title = "ゲーム出力（配布用パッケージ作成）"
	ok_button_text = "閉じる"
	min_size = Vector2i(580, 440)
	size = DIALOG_SIZE
	_build_ui()


func _build_ui() -> void:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(680, 460)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 8)
	scroll.add_child(vb)

	_game_info_label = Label.new()
	_game_info_label.add_theme_font_size_override("font_size", 15)
	_game_info_label.add_theme_color_override("font_color", Color(0.95, 0.92, 0.72))
	vb.add_child(_game_info_label)

	_output_dir_label = Label.new()
	_output_dir_label.custom_minimum_size = Vector2(560, 0)
	_output_dir_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_output_dir_label.add_theme_font_size_override("font_size", 12)
	_output_dir_label.modulate = Color(0.74, 0.84, 0.96)
	_output_dir_label.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	vb.add_child(_output_dir_label)

	vb.add_child(HSeparator.new())

	# 出力プラットフォーム選択
	var plat_row := HBoxContainer.new()
	plat_row.add_theme_constant_override("separation", 8)
	var plat_lbl := Label.new()
	plat_lbl.text = "出力形式:"
	plat_lbl.custom_minimum_size = Vector2(120, 0)
	plat_row.add_child(plat_lbl)

	_platform_opt = OptionButton.new()
	_platform_opt.name = "PlatformOption"
	_platform_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_platform_opt.add_item("Windows 用配布パッケージ (.zip)", 0)
	_platform_opt.add_item("Android 用配布パッケージ (.apk)", 1)
	_platform_opt.item_selected.connect(func(_idx: int) -> void:
		_refresh_status()
	)
	plat_row.add_child(_platform_opt)
	vb.add_child(plat_row)

	# 暗号化オプション
	_encrypt_check = CheckBox.new()
	_encrypt_check.text = "ゲームデータを暗号化して単一パッケージ (game_data.hrpgpak) にまとめる"
	_encrypt_check.button_pressed = false
	vb.add_child(_encrypt_check)

	# Android パッケージ・署名設定パネル
	_android_panel = PanelContainer.new()
	_android_panel.name = "AndroidSettingsPanel"
	_android_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(_android_panel)

	var ap_margin := MarginContainer.new()
	ap_margin.add_theme_constant_override("margin_left", 10)
	ap_margin.add_theme_constant_override("margin_top", 8)
	ap_margin.add_theme_constant_override("margin_right", 10)
	ap_margin.add_theme_constant_override("margin_bottom", 8)
	_android_panel.add_child(ap_margin)

	var ap_vb := VBoxContainer.new()
	ap_vb.add_theme_constant_override("separation", 6)
	ap_margin.add_child(ap_vb)

	var ap_head := Label.new()
	ap_head.text = "■ Android アプリ識別・署名設定（制作者ごとに自由設定可）"
	ap_head.add_theme_font_size_override("font_size", 13)
	ap_head.add_theme_color_override("font_color", Color(0.70, 0.90, 1.0))
	ap_vb.add_child(ap_head)

	# パッケージURL (ID)
	var pkg_row := HBoxContainer.new()
	pkg_row.add_theme_constant_override("separation", 8)
	var pkg_lbl := Label.new()
	pkg_lbl.text = "パッケージURL:"
	pkg_lbl.custom_minimum_size = Vector2(120, 0)
	pkg_row.add_child(pkg_lbl)
	_pkg_id_edit = LineEdit.new()
	_pkg_id_edit.name = "PackageIdEdit"
	_pkg_id_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pkg_id_edit.placeholder_text = "例: com.creator.mygame"
	pkg_row.add_child(_pkg_id_edit)
	ap_vb.add_child(pkg_row)

	# アプリ名
	var app_row := HBoxContainer.new()
	app_row.add_theme_constant_override("separation", 8)
	var app_lbl := Label.new()
	app_lbl.text = "アプリ名:"
	app_lbl.custom_minimum_size = Vector2(120, 0)
	app_row.add_child(app_lbl)
	_app_name_edit = LineEdit.new()
	_app_name_edit.name = "AppNameEdit"
	_app_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_app_name_edit.placeholder_text = "例: オリジナルRPG"
	app_row.add_child(_app_name_edit)
	ap_vb.add_child(app_row)

	# 署名方式
	var sm_row := HBoxContainer.new()
	sm_row.add_theme_constant_override("separation", 8)
	var sm_lbl := Label.new()
	sm_lbl.text = "署名方式:"
	sm_lbl.custom_minimum_size = Vector2(120, 0)
	sm_row.add_child(sm_lbl)
	_sign_mode_opt = OptionButton.new()
	_sign_mode_opt.name = "SignModeOption"
	_sign_mode_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sign_mode_opt.add_item("制作者キーストア (.hrpgks / Windows・Android両対応)", 0)
	_sign_mode_opt.add_item("既存キーストア (.keystore / .jks — PC専用)", 1)
	_sign_mode_opt.add_item("デバッグ署名 (テスト用 — PC専用)", 2)
	_sign_mode_opt.item_selected.connect(func(_idx: int) -> void:
		_update_sign_mode_visibility()
	)
	sm_row.add_child(_sign_mode_opt)
	ap_vb.add_child(sm_row)

	# キーストアパス
	_ks_row = HBoxContainer.new()
	_ks_row.add_theme_constant_override("separation", 6)
	var ks_lbl := Label.new()
	ks_lbl.text = "キーストア:"
	ks_lbl.custom_minimum_size = Vector2(120, 0)
	_ks_row.add_child(ks_lbl)
	_ks_path_edit = LineEdit.new()
	_ks_path_edit.name = "KeystorePathEdit"
	_ks_path_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ks_path_edit.placeholder_text = "user://keystores/mygame_release.hrpgks"
	_ks_row.add_child(_ks_path_edit)
	var ks_browse_btn := Button.new()
	ks_browse_btn.text = "参照..."
	ks_browse_btn.pressed.connect(_on_browse_keystore_pressed)
	_ks_row.add_child(ks_browse_btn)
	ap_vb.add_child(_ks_row)

	# エイリアス & パスワード
	_alias_row = HBoxContainer.new()
	_alias_row.add_theme_constant_override("separation", 8)
	var alias_lbl := Label.new()
	alias_lbl.text = "エイリアス:"
	alias_lbl.custom_minimum_size = Vector2(120, 0)
	_alias_row.add_child(alias_lbl)
	_alias_edit = LineEdit.new()
	_alias_edit.name = "AliasEdit"
	_alias_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_alias_edit.placeholder_text = "例: mygame_key"
	_alias_row.add_child(_alias_edit)
	ap_vb.add_child(_alias_row)

	_pass_row = HBoxContainer.new()
	_pass_row.add_theme_constant_override("separation", 8)
	var pass_lbl := Label.new()
	pass_lbl.text = "パスワード:"
	pass_lbl.custom_minimum_size = Vector2(120, 0)
	_pass_row.add_child(pass_lbl)
	_pass_edit = LineEdit.new()
	_pass_edit.name = "PasswordEdit"
	_pass_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pass_edit.secret = true
	_pass_edit.placeholder_text = "6文字以上（出力時・作成時に入力）"
	_pass_row.add_child(_pass_edit)
	_create_ks_btn = Button.new()
	_create_ks_btn.name = "CreateKeystoreButton"
	_create_ks_btn.text = "キーストア新規作成"
	_create_ks_btn.pressed.connect(_on_create_keystore_pressed)
	_pass_row.add_child(_create_ks_btn)
	ap_vb.add_child(_pass_row)

	# ベースランタイム状態表示
	_runtime_status_label = Label.new()
	_runtime_status_label.custom_minimum_size = Vector2(560, 0)
	_runtime_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_runtime_status_label.add_theme_font_size_override("font_size", 12)
	_runtime_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_runtime_status_label)

	# 商用禁則素材スキャン結果表示
	var scan_row := HBoxContainer.new()
	scan_row.add_theme_constant_override("separation", 8)
	_forbidden_status_label = Label.new()
	_forbidden_status_label.custom_minimum_size = Vector2(360, 0)
	_forbidden_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_forbidden_status_label.add_theme_font_size_override("font_size", 12)
	_forbidden_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scan_row.add_child(_forbidden_status_label)

	var rescan_btn := Button.new()
	rescan_btn.name = "RescanForbiddenButton"
	rescan_btn.text = "商用禁則素材を再チェック"
	rescan_btn.pressed.connect(_run_forbidden_scan)
	scan_row.add_child(rescan_btn)
	vb.add_child(scan_row)

	# 実行ボタン行
	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 8)

	_export_btn = Button.new()
	_export_btn.text = "ゲーム出力を実行"
	_export_btn.custom_minimum_size = Vector2(200, 42)
	_export_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_export_btn.pressed.connect(_on_execute_export_pressed)
	action_row.add_child(_export_btn)

	var open_dir_btn := Button.new()
	open_dir_btn.text = "出力フォルダを開く"
	open_dir_btn.custom_minimum_size = Vector2(160, 42)
	open_dir_btn.pressed.connect(func() -> void:
		var out_dir := GameExporter.get_output_dir(true)
		OS.shell_open(out_dir)
	)
	action_row.add_child(open_dir_btn)
	vb.add_child(action_row)

	# ログ表示欄
	var log_panel := PanelContainer.new()
	log_panel.custom_minimum_size = Vector2(0, 120)
	log_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	log_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(log_panel)

	_log_view = RichTextLabel.new()
	_log_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_log_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log_view.bbcode_enabled = false
	_log_view.scroll_following = true
	_log_view.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_log_view.add_theme_font_size_override("normal_font_size", 12)
	log_panel.add_child(_log_view)

	# キーストア選択・保存ダイアログ
	_ks_browse_dialog = FileDialog.new()
	_ks_browse_dialog.title = "キーストアファイルを選択"
	_ks_browse_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_ks_browse_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_ks_browse_dialog.use_native_dialog = (OS.get_name() != "Android")
	_ks_browse_dialog.filters = PackedStringArray([
		"*.hrpgks ; 制作者キーストア (Windows/Android共通)",
		"*.keystore, *.jks, *.p12 ; Android キーストア (PC用)",
	])
	_ks_browse_dialog.file_selected.connect(func(path: String) -> void:
		if _ks_path_edit != null:
			_ks_path_edit.text = path
		if path.to_lower().ends_with(".hrpgks") and _sign_mode_opt != null:
			_sign_mode_opt.select(0)
			_update_sign_mode_visibility()
		elif not path.to_lower().ends_with(".hrpgks") and _sign_mode_opt != null:
			_sign_mode_opt.select(1)
			_update_sign_mode_visibility()
	)
	add_child(_ks_browse_dialog)

	_ks_save_dialog = FileDialog.new()
	_ks_save_dialog.title = "新規制作者キーストアの保存先を指定"
	_ks_save_dialog.access = FileDialog.ACCESS_USERDATA
	_ks_save_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	_ks_save_dialog.use_native_dialog = false
	_ks_save_dialog.filters = PackedStringArray(["*.hrpgks ; 制作者キーストア"])
	_ks_save_dialog.file_selected.connect(func(path: String) -> void:
		_execute_create_keystore(path)
	)
	add_child(_ks_save_dialog)


func open_dialog() -> void:
	_load_active_game_android_settings()
	_refresh_status()
	_run_forbidden_scan()
	popup_centered_clamped(DIALOG_SIZE, 0.9)


func _load_active_game_android_settings() -> void:
	var settings := GameExporter.load_game_export_settings()
	if _pkg_id_edit != null:
		_pkg_id_edit.text = str(settings.get("package_id", ""))
	if _app_name_edit != null:
		_app_name_edit.text = str(settings.get("app_name", ""))
	if _ks_path_edit != null:
		_ks_path_edit.text = str(settings.get("keystore_path", ""))
	if _alias_edit != null:
		_alias_edit.text = str(settings.get("alias", ""))
	if _pass_edit != null:
		_pass_edit.text = ""

	var mode_str := str(settings.get("sign_mode", "native_hrpgks"))
	if _sign_mode_opt != null:
		match mode_str:
			"external_keystore":
				_sign_mode_opt.select(1)
			"debug":
				_sign_mode_opt.select(2)
			_:
				_sign_mode_opt.select(0)
	_update_sign_mode_visibility()


func _get_selected_sign_mode() -> String:
	if _sign_mode_opt == null:
		return "native_hrpgks"
	match _sign_mode_opt.get_selected_id():
		1:
			return "external_keystore"
		2:
			return "debug"
		_:
			return "native_hrpgks"


func _update_sign_mode_visibility() -> void:
	var mode := _get_selected_sign_mode()
	var uses_ks := (mode != "debug")
	if _ks_row != null:
		_ks_row.visible = uses_ks
	if _alias_row != null:
		_alias_row.visible = uses_ks
	if _pass_row != null:
		_pass_row.visible = uses_ks
	if _create_ks_btn != null:
		_create_ks_btn.visible = (mode == "native_hrpgks")


func _refresh_status() -> void:
	var gid := DatabaseStorage.get_active_game_id()
	var gname := DatabaseStorage.get_active_game_name()
	if _game_info_label != null:
		_game_info_label.text = "出力対象ゲームデータ: %s (%s)" % [gname, gid]
	if _output_dir_label != null:
		_output_dir_label.text = "出力先フォルダ: %s" % GameExporter.get_output_dir(false)

	var info := GameExporter.inspect_runtime_templates()
	var is_win := (_platform_opt == null or _platform_opt.get_selected_id() == 0)
	var ready := bool(info.get("windows_ready", false)) if is_win else bool(info.get("android_ready", false))

	if _android_panel != null:
		_android_panel.visible = not is_win
	_update_sign_mode_visibility()

	if _runtime_status_label != null:
		if is_win:
			if ready:
				var files: Array = info.get("windows_files", [])
				_runtime_status_label.text = "[OK] Windows ベースランタイム検出済み (%d ファイル / %s)" % [files.size(), str(info.get("base_dir", ""))]
				_runtime_status_label.modulate = Color(0.55, 0.92, 0.65)
			else:
				_runtime_status_label.text = "[未配置] resources/editor/output に Windows 用プレイヤーランタイム (Game.exe 等) が見つかりません。"
				_runtime_status_label.modulate = Color(1.0, 0.55, 0.45)
		else:
			if ready:
				_runtime_status_label.text = "[OK] Android ベース APK 検出済み: %s" % str(info.get("android_apk_path", ""))
				_runtime_status_label.modulate = Color(0.55, 0.92, 0.65)
			else:
				_runtime_status_label.text = "[未配置] resources/editor/output に Android 用ベース APK (Game.apk) が見つかりません。"
				_runtime_status_label.modulate = Color(1.0, 0.55, 0.45)

	if _export_btn != null:
		_export_btn.disabled = not ready


func _run_forbidden_scan() -> void:
	var matches := GameExporter.scan_active_game_forbidden_refs()
	if _forbidden_status_label == null:
		return
	if matches.is_empty():
		_forbidden_status_label.text = "商用禁則素材チェック (rtp/notprodact): 検出 0 件"
		_forbidden_status_label.modulate = Color(0.65, 0.92, 0.72)
	else:
		_forbidden_status_label.text = "警告: 商用禁則素材参照 (rtp/notprodact) が %d 件見つかりました（配布前に差し替え推奨）。" % matches.size()
		_forbidden_status_label.modulate = Color(1.0, 0.80, 0.40)


func _on_browse_keystore_pressed() -> void:
	if _ks_browse_dialog == null:
		return
	if _get_selected_sign_mode() == "native_hrpgks":
		GameExporter.get_default_keystore_dir(true)
		_ks_browse_dialog.access = FileDialog.ACCESS_USERDATA
		_ks_browse_dialog.current_dir = GameExporter.get_default_keystore_dir(true)
	else:
		_ks_browse_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_ks_browse_dialog.popup_centered_ratio(0.7)


func _on_create_keystore_pressed() -> void:
	var ks_path := _ks_path_edit.text.strip_edges() if _ks_path_edit != null else ""
	if ks_path.is_empty():
		GameExporter.get_default_keystore_dir(true)
		var pkg := _pkg_id_edit.text.strip_edges() if _pkg_id_edit != null else "game"
		var file_base := pkg.replace(".", "_")
		ks_path = GameExporter.get_default_keystore_dir(true) + "%s.hrpgks" % file_base
		if _ks_path_edit != null:
			_ks_path_edit.text = ks_path
	_execute_create_keystore(ks_path)


func _execute_create_keystore(target_path: String) -> void:
	var pkg_id := _pkg_id_edit.text.strip_edges() if _pkg_id_edit != null else ""
	var app_name := _app_name_edit.text.strip_edges() if _app_name_edit != null else ""
	var alias := _alias_edit.text.strip_edges() if _alias_edit != null else ""
	var pw := _pass_edit.text if _pass_edit != null else ""

	var res := GameExporter.create_creator_keystore(target_path, pkg_id, app_name, alias, pw)
	if bool(res.get("ok", false)):
		if _ks_path_edit != null:
			_ks_path_edit.text = str(res.get("path", target_path))
		_append_log("[キーストア作成完了] %s (Alias: %s, パッケージURL: %s)" % [
			str(res.get("path", target_path)),
			str(res.get("alias", alias)),
			str(res.get("package_id", pkg_id)),
		])
		_save_current_android_settings()
	else:
		_append_log("[キーストア作成失敗] %s" % str(res.get("error", "不明なエラー")))


func _save_current_android_settings() -> void:
	GameExporter.save_game_export_settings(DatabaseStorage.get_active_game_id(), {
		"package_id": _pkg_id_edit.text.strip_edges() if _pkg_id_edit != null else "",
		"app_name": _app_name_edit.text.strip_edges() if _app_name_edit != null else "",
		"sign_mode": _get_selected_sign_mode(),
		"keystore_path": _ks_path_edit.text.strip_edges() if _ks_path_edit != null else "",
		"alias": _alias_edit.text.strip_edges() if _alias_edit != null else "",
	})


func _on_execute_export_pressed() -> void:
	if OS.get_name() == "Android":
		OS.request_permissions()

	var is_win := (_platform_opt == null or _platform_opt.get_selected_id() == 0)
	var encrypt := (_encrypt_check != null and _encrypt_check.button_pressed)
	_append_log("------------------------------------------------------------")
	_append_log("ゲーム出力を開始します... (%s / %s)" % [
		"Windows .zip" if is_win else "Android .apk",
		"暗号化パッケージ" if encrypt else "非暗号化フォルダ構成",
	])

	var res: Dictionary
	if is_win:
		res = GameExporter.export_windows_zip(encrypt)
	else:
		_save_current_android_settings()
		var android_opts := {
			"package_id": _pkg_id_edit.text.strip_edges() if _pkg_id_edit != null else "",
			"app_name": _app_name_edit.text.strip_edges() if _app_name_edit != null else "",
			"sign_mode": _get_selected_sign_mode(),
			"keystore_path": _ks_path_edit.text.strip_edges() if _ks_path_edit != null else "",
			"alias": _alias_edit.text.strip_edges() if _alias_edit != null else "",
			"keystore_password": _pass_edit.text if _pass_edit != null else "",
		}
		res = GameExporter.export_android_apk(encrypt, "", "", "", "", android_opts)

	if bool(res.get("ok", false)):
		_append_log("[完了] 出力ファイル: %s" % str(res.get("path", "")))
		_append_log("  格納ファイル数: %d (ゲームデータ: %d 件)" % [int(res.get("file_count", 0)), int(res.get("game_data_count", 0))])
		if not is_win:
			if not str(res.get("package_id", "")).is_empty():
				_append_log("  [パッケージURL / アプリ名] %s / %s" % [str(res.get("package_id", "")), str(res.get("app_name", ""))])
			var note := str(res.get("sign_note", ""))
			if not note.is_empty():
				_append_log("  [APK署名情報] %s" % note)
	else:
		_append_log("[失敗] %s" % str(res.get("error", "不明なエラー")))

	export_completed.emit(res)


func _append_log(line: String) -> void:
	if _log_view == null:
		return
	if not _log_view.text.is_empty():
		_log_view.text += "\n"
	_log_view.text += line
