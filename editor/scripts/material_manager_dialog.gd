extends AcceptDialog
class_name MaterialManagerDialog

## プロジェクトデータ内の audios / effects / graphics 素材ファイルを
## 一覧表示・プレビュー・インポート・エクスポート・削除する素材管理ダイアログ。
## Windows / Android 両対応。RTP フォルダ配下は一切表示・操作不可。

signal materials_changed(category: String, subfolder: String)
signal godot_auto_import_finished(success: bool)

const _EditorUiThemeHelper := preload("res://editor/scripts/editor_ui_theme_helper.gd")
const _TouchUiHelper := preload("res://core/scripts/common/touch_ui_helper.gd")
const _EffectAnimationHelper := preload("res://core/scripts/common/effect_animation_helper.gd")
const _IconGraphicHelper := preload("res://core/scripts/common/icon_graphic_helper.gd")
const _WindowSkinHelper := preload("res://core/scripts/common/window_skin_helper.gd")

const CATEGORY_LABELS := {
	"audios": "音声 (audios)",
	"effects": "エフェクト (effects)",
	"graphics": "画像 (graphics)",
}

const SUBFOLDER_LABELS := {
	"": "（直下 / .efkefc）",
	"bgm": "bgm（BGM）",
	"bgs": "bgs（BGS）",
	"me": "me（ME）",
	"se": "se（SE）",
	"Material": "Material（マテリアル）",
	"Model": "Model（モデル）",
	"Texture": "Texture（テクスチャ）",
	"autotile": "autotile（オートタイル）",
	"battleback1": "battleback1（戦闘背景1）",
	"battleback2": "battleback2（戦闘背景2）",
	"battleback3": "battleback3（戦闘背景3）",
	"charachip": "charachip（キャラチップ）",
	"charapic": "charapic（キャラ立ち絵/敵画像）",
	"face": "face（顔画像）",
	"fog": "fog（フォグ）",
	"gameover": "gameover（ゲームオーバー）",
	"icon": "icon（アイコン）",
	"mask": "mask（マスク）",
	"panorama": "panorama（遠景）",
	"picture": "picture（ピクチャ）",
	"tileset": "tileset（タイルセット）",
	"window": "window（ウィンドウ）",
}

var _current_category: String = "audios"
var _current_subfolder: String = "bgm"
var _current_items: Array[Dictionary] = []
var _selected_index: int = -1
var _ui_built: bool = false
var _target_dialog_size: Vector2i = Vector2i(800, 520)
var _last_import_dir: String = ""
var _godot_import_thread: Thread = null
var _godot_import_running: bool = false
var _godot_import_context: Dictionary = {}

# UI ノード
var _project_info_label: Label = null
var _category_buttons: Dictionary = {} # category -> Button
var _subfolder_opt: OptionButton = null
var _ext_info_label: Label = null
var _list_header_label: Label = null
var _file_list: ItemList = null
var _import_btn: Button = null
var _export_btn: Button = null
var _delete_btn: Button = null
var _refresh_btn: Button = null
var _status_label: Label = null

# プレビュー UI
var _preview_info_label: Label = null
var _audio_preview_box: VBoxContainer = null
var _audio_play_btn: Button = null
var _audio_stop_btn: Button = null
var _audio_status_label: Label = null

var _image_preview_box: VBoxContainer = null
var _image_preview_rect: TextureRect = null

var _effect_preview_box: VBoxContainer = null
var _effect_vp_container: SubViewportContainer = null
var _effect_viewport: SubViewport = null
var _effect_backdrop: Node2D = null
var _effect_emitter_root: Node2D = null
var _effect_active_emitter: Node2D = null
var _effect_play_btn: Button = null
var _effect_stop_btn: Button = null
var _effect_status_label: Label = null

var _unsupported_preview_box: VBoxContainer = null
var _unsupported_preview_label: Label = null

# 補助ダイアログ
var _import_file_dialog: FileDialog = null
var _confirm_overwrite_import_dialog: ConfirmationDialog = null
var _pending_import: Dictionary = {}
var _confirm_overwrite_export_dialog: ConfirmationDialog = null
var _pending_export: Dictionary = {}
var _confirm_delete_dialog: ConfirmationDialog = null
var _pending_delete: Dictionary = {}
var _notice_dialog: AcceptDialog = null


func _ready() -> void:
	title = "素材管理 (Material Manager)"
	ok_button_text = "閉じる"
	_EditorUiThemeHelper.apply_editor_theme(self)
	_build_ui()
	visibility_changed.connect(_on_visibility_changed)
	close_requested.connect(_stop_all_previews)
	confirmed.connect(_stop_all_previews)
	canceled.connect(_stop_all_previews)


func _exit_tree() -> void:
	_stop_all_previews()
	if _godot_import_thread != null and _godot_import_thread.is_started():
		_godot_import_thread.wait_to_finish()
	_godot_import_thread = null
	_godot_import_running = false


## 現在のアクティブゲームデータ用プロジェクトルートを返す。
static func get_active_project_material_root() -> String:
	var gid := DatabaseStorage.get_active_game_id()
	if DatabaseStorage.is_using_res_master(gid):
		return DatabaseStorage.get_res_game_dir(gid)
	return DatabaseStorage.get_user_game_dir(gid)


## 素材管理ダイアログを画面サイズに合わせて開く。
func open_manager(initial_category: String = "", initial_subfolder: String = "") -> void:
	if not _ui_built:
		_build_ui()
	_clear_pending_operations()
	_stop_all_previews()
	var target_size := _apply_responsive_dialog_size()
	if not initial_category.is_empty():
		var cats := EditorMaterialManager.get_categories()
		if cats.has(initial_category):
			_current_category = initial_category
			var subs := EditorMaterialManager.get_subfolders(_current_category)
			if not initial_subfolder.is_empty() and subs.has(initial_subfolder):
				_current_subfolder = initial_subfolder
			elif initial_category == "effects" and initial_subfolder == "":
				_current_subfolder = ""
			elif not subs.is_empty():
				_current_subfolder = subs[0]
	_sync_category_buttons()
	_rebuild_subfolder_options()
	_refresh_file_list("")
	popup_centered_clamped(target_size, 0.92)


func _apply_responsive_dialog_size() -> Vector2i:
	var is_android := _TouchUiHelper.is_android_environment()
	var vp_size := Vector2(1280.0, 720.0)
	var tree := get_tree()
	if tree != null and tree.root != null:
		var r := tree.root.get_visible_rect().size
		if r.x > 0.0 and r.y > 0.0:
			vp_size = r
	var target_w := int(clampf(vp_size.x * (0.94 if is_android else 0.82), 540.0, 1060.0))
	var target_h := int(clampf(vp_size.y * (0.90 if is_android else 0.84), 400.0, 640.0))
	min_size = Vector2i(mini(480, target_w), mini(360, target_h))
	var target_size := Vector2i(target_w, target_h)
	_target_dialog_size = target_size
	size = target_size
	return target_size


func _build_ui() -> void:
	if _ui_built:
		return
	_ui_built = true

	var is_android := _TouchUiHelper.is_android_environment()
	var btn_min_h := 44.0 if is_android else 32.0

	var root_vb := VBoxContainer.new()
	root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_theme_constant_override("separation", 8)
	_TouchUiHelper.apply_scrollbar_theme(root_vb)
	add_child(root_vb)

	# プロジェクト情報行
	_project_info_label = Label.new()
	_project_info_label.add_theme_color_override("font_color", Color(0.95, 0.90, 0.70))
	_project_info_label.clip_text = true
	_project_info_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	root_vb.add_child(_project_info_label)

	# 大分類切替行
	var cat_row := HBoxContainer.new()
	cat_row.add_theme_constant_override("separation", 6)
	root_vb.add_child(cat_row)

	var cat_lbl := Label.new()
	cat_lbl.text = "大分類:"
	cat_row.add_child(cat_lbl)

	for cat: String in EditorMaterialManager.get_categories():
		var btn := Button.new()
		btn.toggle_mode = true
		btn.text = str(CATEGORY_LABELS.get(cat, cat))
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0.0, btn_min_h)
		btn.pressed.connect(_on_category_selected.bind(cat))
		cat_row.add_child(btn)
		_category_buttons[cat] = btn

	# サブフォルダ選択行
	var sub_row := HBoxContainer.new()
	sub_row.add_theme_constant_override("separation", 8)
	root_vb.add_child(sub_row)

	var sub_lbl := Label.new()
	sub_lbl.text = "フォルダ:"
	sub_row.add_child(sub_lbl)

	_subfolder_opt = OptionButton.new()
	_subfolder_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_subfolder_opt.custom_minimum_size = Vector2(200.0, btn_min_h)
	_subfolder_opt.item_selected.connect(_on_subfolder_option_selected)
	sub_row.add_child(_subfolder_opt)

	_ext_info_label = Label.new()
	_ext_info_label.add_theme_color_override("font_color", Color(0.72, 0.84, 0.96))
	sub_row.add_child(_ext_info_label)

	root_vb.add_child(HSeparator.new())

	# メイン2ペイン（左: ファイル一覧＆操作 / 右: プレビュー＆基本情報）
	var split := HSplitContainer.new()
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(split)

	# 左ペイン
	var left_vb := VBoxContainer.new()
	left_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_vb.custom_minimum_size = Vector2(200.0, 160.0)
	left_vb.add_theme_constant_override("separation", 6)
	split.add_child(left_vb)

	_list_header_label = Label.new()
	_list_header_label.text = "素材ファイル一覧 (0件)"
	left_vb.add_child(_list_header_label)

	_file_list = ItemList.new()
	_file_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_file_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_file_list.allow_reselect = true
	_file_list.item_selected.connect(_on_file_item_selected)
	_file_list.empty_clicked.connect(func(_pos: Vector2, _btn_idx: int) -> void:
		_clear_selection_and_preview()
	)
	left_vb.add_child(_file_list)

	# 左ペイン下部 操作ボタン（タッチしやすい2段構成）
	var action_grid := GridContainer.new()
	action_grid.columns = 2
	action_grid.add_theme_constant_override("h_separation", 6)
	action_grid.add_theme_constant_override("v_separation", 6)
	left_vb.add_child(action_grid)

	_import_btn = Button.new()
	_import_btn.text = "インポート..."
	_import_btn.tooltip_text = "OSのファイル選択から現在のフォルダへ素材を追加します"
	_import_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_import_btn.custom_minimum_size = Vector2(0.0, btn_min_h)
	_import_btn.pressed.connect(_on_import_pressed)
	action_grid.add_child(_import_btn)

	_export_btn = Button.new()
	_export_btn.text = "エクスポート"
	_export_btn.tooltip_text = "選択中の素材をダウンロードフォルダの MrHRPGSMaterial へ書き出します"
	_export_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_export_btn.custom_minimum_size = Vector2(0.0, btn_min_h)
	_export_btn.disabled = true
	_export_btn.pressed.connect(_on_export_pressed)
	action_grid.add_child(_export_btn)

	_delete_btn = Button.new()
	_delete_btn.text = "削除"
	_delete_btn.tooltip_text = "選択中の素材をプロジェクトデータから削除します"
	_delete_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_delete_btn.custom_minimum_size = Vector2(0.0, btn_min_h)
	_delete_btn.disabled = true
	_delete_btn.pressed.connect(_on_delete_pressed)
	action_grid.add_child(_delete_btn)

	_refresh_btn = Button.new()
	_refresh_btn.text = "一覧を更新"
	_refresh_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_refresh_btn.custom_minimum_size = Vector2(0.0, btn_min_h)
	_refresh_btn.pressed.connect(func() -> void:
		var keep := _get_selected_file_name()
		_refresh_file_list(keep)
		_set_status("一覧を更新しました。")
	)
	action_grid.add_child(_refresh_btn)

	# 右ペイン（プレビュー＆詳細情報）
	var right_panel := PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_panel.custom_minimum_size = Vector2(220.0, 140.0)
	split.add_child(right_panel)

	# 狭い画面でも右ペインのプレビュー切替でダイアログ全体の縦サイズが押し広げられないようスクロールコンテナで包む
	var right_scroll := ScrollContainer.new()
	right_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_TouchUiHelper.apply_scrollbar_theme(right_scroll)
	right_panel.add_child(right_scroll)

	var right_vb := VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vb.add_theme_constant_override("separation", 6)
	right_scroll.add_child(right_vb)

	var preview_title := Label.new()
	preview_title.text = "プレビュー / ファイル情報"
	preview_title.add_theme_color_override("font_color", Color(0.84, 0.92, 1.0))
	right_vb.add_child(preview_title)

	# ファイル情報が長文でもダイアログ縦サイズを押し広げないようスクロール枠に収める
	var info_scroll := ScrollContainer.new()
	info_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_scroll.size_flags_vertical = Control.SIZE_FILL
	info_scroll.custom_minimum_size = Vector2(0.0, 56.0)
	info_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	info_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_TouchUiHelper.apply_scrollbar_theme(info_scroll)
	right_vb.add_child(info_scroll)

	_preview_info_label = Label.new()
	_preview_info_label.text = "ファイルを選択してください。"
	_preview_info_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_preview_info_label.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	info_scroll.add_child(_preview_info_label)

	# 1) 音声プレビュー領域
	_audio_preview_box = VBoxContainer.new()
	_audio_preview_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_audio_preview_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_audio_preview_box.add_theme_constant_override("separation", 8)
	_audio_preview_box.visible = false
	right_vb.add_child(_audio_preview_box)

	var audio_btn_row := HBoxContainer.new()
	audio_btn_row.add_theme_constant_override("separation", 8)
	_audio_preview_box.add_child(audio_btn_row)

	_audio_play_btn = Button.new()
	_audio_play_btn.text = "▶ 再生"
	_audio_play_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_audio_play_btn.custom_minimum_size = Vector2(0.0, btn_min_h)
	_audio_play_btn.pressed.connect(_on_audio_play_pressed)
	audio_btn_row.add_child(_audio_play_btn)

	_audio_stop_btn = Button.new()
	_audio_stop_btn.text = "■ 停止"
	_audio_stop_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_audio_stop_btn.custom_minimum_size = Vector2(0.0, btn_min_h)
	_audio_stop_btn.pressed.connect(_on_audio_stop_pressed)
	audio_btn_row.add_child(_audio_stop_btn)

	var audio_status_scroll := ScrollContainer.new()
	audio_status_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	audio_status_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	audio_status_scroll.custom_minimum_size = Vector2(0.0, 32.0)
	audio_status_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	audio_status_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_TouchUiHelper.apply_scrollbar_theme(audio_status_scroll)
	_audio_preview_box.add_child(audio_status_scroll)

	_audio_status_label = Label.new()
	_audio_status_label.text = "停止中"
	_audio_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_audio_status_label.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_audio_status_label.add_theme_color_override("font_color", Color(0.76, 0.86, 0.96))
	audio_status_scroll.add_child(_audio_status_label)

	# 2) 画像プレビュー領域
	_image_preview_box = VBoxContainer.new()
	_image_preview_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_image_preview_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_image_preview_box.visible = false
	right_vb.add_child(_image_preview_box)

	var img_bg := PanelContainer.new()
	img_bg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	img_bg.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var img_st := StyleBoxFlat.new()
	img_st.bg_color = Color(0.06, 0.08, 0.12, 1.0)
	img_st.border_color = Color(0.24, 0.32, 0.46, 0.9)
	img_st.set_border_width_all(1)
	img_st.set_corner_radius_all(4)
	img_st.set_content_margin_all(8)
	img_bg.add_theme_stylebox_override("panel", img_st)
	_image_preview_box.add_child(img_bg)

	_image_preview_rect = TextureRect.new()
	_image_preview_rect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_image_preview_rect.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_image_preview_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_image_preview_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_image_preview_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	img_bg.add_child(_image_preview_rect)

	# 3) エフェクトプレビュー領域
	_effect_preview_box = VBoxContainer.new()
	_effect_preview_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_effect_preview_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_effect_preview_box.add_theme_constant_override("separation", 6)
	_effect_preview_box.visible = false
	right_vb.add_child(_effect_preview_box)

	_effect_vp_container = SubViewportContainer.new()
	_effect_vp_container.stretch = true
	_effect_vp_container.clip_contents = true
	_effect_vp_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_effect_vp_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_effect_vp_container.custom_minimum_size = Vector2(160.0, 64.0)
	_effect_vp_container.resized.connect(_on_effect_viewport_resized)
	_effect_preview_box.add_child(_effect_vp_container)

	_effect_viewport = SubViewport.new()
	_effect_viewport.transparent_bg = false
	_effect_viewport.handle_input_locally = false
	_effect_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_PARENT_VISIBLE
	_effect_viewport.size = Vector2i(200, 120)
	_effect_viewport.size_changed.connect(_on_effect_viewport_resized)
	_effect_vp_container.add_child(_effect_viewport)

	_effect_backdrop = Node2D.new()
	_effect_backdrop.name = "EffectPreviewBackdrop"
	_effect_backdrop.draw.connect(_draw_effect_backdrop)
	_effect_viewport.add_child(_effect_backdrop)

	_effect_emitter_root = Node2D.new()
	_effect_emitter_root.name = "EffectEmitterRoot"
	_effect_viewport.add_child(_effect_emitter_root)

	var eff_btn_row := HBoxContainer.new()
	eff_btn_row.add_theme_constant_override("separation", 8)
	_effect_preview_box.add_child(eff_btn_row)

	_effect_play_btn = Button.new()
	_effect_play_btn.text = "▶ 再生"
	_effect_play_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_effect_play_btn.custom_minimum_size = Vector2(0.0, btn_min_h)
	_effect_play_btn.pressed.connect(_on_effect_play_pressed)
	eff_btn_row.add_child(_effect_play_btn)

	_effect_stop_btn = Button.new()
	_effect_stop_btn.text = "■ 停止"
	_effect_stop_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_effect_stop_btn.custom_minimum_size = Vector2(0.0, btn_min_h)
	_effect_stop_btn.pressed.connect(_stop_effect_preview)
	eff_btn_row.add_child(_effect_stop_btn)

	# 長い文言（不足素材一覧など）でダイアログ縦幅・横幅が広がらないよう固定高さスクロール枠に収める
	var eff_status_scroll := ScrollContainer.new()
	eff_status_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	eff_status_scroll.size_flags_vertical = Control.SIZE_FILL
	eff_status_scroll.custom_minimum_size = Vector2(0.0, 34.0)
	eff_status_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	eff_status_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_TouchUiHelper.apply_scrollbar_theme(eff_status_scroll)
	_effect_preview_box.add_child(eff_status_scroll)

	_effect_status_label = Label.new()
	_effect_status_label.text = "待機中"
	_effect_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_effect_status_label.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_effect_status_label.add_theme_color_override("font_color", Color(0.76, 0.86, 0.96))
	eff_status_scroll.add_child(_effect_status_label)

	# 4) プレビュー非対応領域（Material / Model 等）
	_unsupported_preview_box = VBoxContainer.new()
	_unsupported_preview_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_unsupported_preview_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_unsupported_preview_box.visible = false
	right_vb.add_child(_unsupported_preview_box)

	var unsup_scroll := ScrollContainer.new()
	unsup_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	unsup_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	unsup_scroll.custom_minimum_size = Vector2(0.0, 48.0)
	unsup_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	unsup_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_TouchUiHelper.apply_scrollbar_theme(unsup_scroll)
	_unsupported_preview_box.add_child(unsup_scroll)

	_unsupported_preview_label = Label.new()
	_unsupported_preview_label.text = "このカテゴリのファイルはプレビュー非対応です。"
	_unsupported_preview_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_unsupported_preview_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_unsupported_preview_label.add_theme_color_override("font_color", Color(0.78, 0.82, 0.88))
	unsup_scroll.add_child(_unsupported_preview_label)

	# 下部ステータス行
	_status_label = Label.new()
	_status_label.text = "準備完了（RTPフォルダ配下の素材は非表示・保護されています）"
	_status_label.clip_text = true
	_status_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_status_label.add_theme_color_override("font_color", Color(0.75, 0.88, 0.98))
	root_vb.add_child(_status_label)

	_build_helper_dialogs()


func _build_helper_dialogs() -> void:
	# インポート用ファイル選択ダイアログ（Windows / Android ネイティブピッカー対応）
	_import_file_dialog = FileDialog.new()
	_import_file_dialog.title = "インポートする素材ファイルを選択"
	_import_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_import_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_import_file_dialog.use_native_dialog = true
	_import_file_dialog.file_selected.connect(_on_import_file_selected)
	_EditorUiThemeHelper.apply_editor_theme(_import_file_dialog)
	add_child(_import_file_dialog)

	# インポート上書き確認
	_confirm_overwrite_import_dialog = ConfirmationDialog.new()
	_confirm_overwrite_import_dialog.title = "ファイルの上書き確認（インポート）"
	_confirm_overwrite_import_dialog.ok_button_text = "上書きする"
	_confirm_overwrite_import_dialog.cancel_button_text = "キャンセル"
	_configure_sub_dialog(_confirm_overwrite_import_dialog)
	_confirm_overwrite_import_dialog.confirmed.connect(func() -> void:
		if not _pending_import.is_empty():
			var pending := _pending_import.duplicate()
			_pending_import.clear()
			_execute_import(str(pending.get("path", "")), true, str(pending.get("category", _current_category)), str(pending.get("subfolder", _current_subfolder)))
	)
	_confirm_overwrite_import_dialog.canceled.connect(func() -> void:
		_pending_import.clear()
	)
	_confirm_overwrite_import_dialog.close_requested.connect(func() -> void:
		_pending_import.clear()
	)
	add_child(_confirm_overwrite_import_dialog)

	# エクスポート上書き確認
	_confirm_overwrite_export_dialog = ConfirmationDialog.new()
	_confirm_overwrite_export_dialog.title = "ファイルの上書き確認（エクスポート）"
	_confirm_overwrite_export_dialog.ok_button_text = "上書きする"
	_confirm_overwrite_export_dialog.cancel_button_text = "キャンセル"
	_configure_sub_dialog(_confirm_overwrite_export_dialog)
	_confirm_overwrite_export_dialog.confirmed.connect(func() -> void:
		if not _pending_export.is_empty():
			var pending := _pending_export.duplicate()
			_pending_export.clear()
			_execute_export(str(pending.get("path", "")), true, str(pending.get("category", _current_category)), str(pending.get("subfolder", _current_subfolder)))
	)
	_confirm_overwrite_export_dialog.canceled.connect(func() -> void:
		_pending_export.clear()
	)
	_confirm_overwrite_export_dialog.close_requested.connect(func() -> void:
		_pending_export.clear()
	)
	add_child(_confirm_overwrite_export_dialog)

	# 削除確認ダイアログ
	_confirm_delete_dialog = ConfirmationDialog.new()
	_confirm_delete_dialog.title = "素材の削除確認"
	_confirm_delete_dialog.ok_button_text = "削除する"
	_confirm_delete_dialog.cancel_button_text = "キャンセル"
	_configure_sub_dialog(_confirm_delete_dialog)
	_confirm_delete_dialog.confirmed.connect(func() -> void:
		if not _pending_delete.is_empty():
			var pending := _pending_delete.duplicate()
			_pending_delete.clear()
			_execute_delete(str(pending.get("path", "")), str(pending.get("category", _current_category)), str(pending.get("subfolder", _current_subfolder)))
	)
	_confirm_delete_dialog.canceled.connect(func() -> void:
		_pending_delete.clear()
	)
	_confirm_delete_dialog.close_requested.connect(func() -> void:
		_pending_delete.clear()
	)
	add_child(_confirm_delete_dialog)

	# 通知・エラー表示ダイアログ
	_notice_dialog = AcceptDialog.new()
	_notice_dialog.title = "素材管理"
	_notice_dialog.ok_button_text = "OK"
	_configure_sub_dialog(_notice_dialog)
	add_child(_notice_dialog)


func _configure_sub_dialog(dlg: AcceptDialog) -> void:
	if dlg == null:
		return
	dlg.dialog_autowrap = true
	_EditorUiThemeHelper.apply_editor_theme(dlg)
	_apply_sub_dialog_size_bounds(dlg)


func _apply_sub_dialog_size_bounds(dlg: AcceptDialog) -> void:
	if dlg == null:
		return
	var max_w := maxi(320, mini(680, _target_dialog_size.x - 40))
	var min_w := mini(420, max_w)
	var max_h := maxi(240, mini(560, _target_dialog_size.y - 20))
	dlg.min_size = Vector2i(min_w, 0)
	dlg.max_size = Vector2i(max_w, max_h)


func _clear_pending_operations() -> void:
	_pending_import.clear()
	_pending_export.clear()
	_pending_delete.clear()
	if _confirm_overwrite_import_dialog != null and _confirm_overwrite_import_dialog.visible:
		_confirm_overwrite_import_dialog.hide()
	if _confirm_overwrite_export_dialog != null and _confirm_overwrite_export_dialog.visible:
		_confirm_overwrite_export_dialog.hide()
	if _confirm_delete_dialog != null and _confirm_delete_dialog.visible:
		_confirm_delete_dialog.hide()


func _on_visibility_changed() -> void:
	if not visible:
		_clear_pending_operations()
		_stop_all_previews()
		if _image_preview_rect != null:
			_image_preview_rect.texture = null


func _sync_category_buttons() -> void:
	for cat_key in _category_buttons.keys():
		var btn: Button = _category_buttons[cat_key] as Button
		if btn != null:
			btn.set_pressed_no_signal(str(cat_key) == _current_category)


func _on_category_selected(category: String) -> void:
	if _godot_import_running:
		_sync_category_buttons()
		return
	if _current_category == category:
		_sync_category_buttons()
		return
	_clear_pending_operations()
	_stop_all_previews()
	_current_category = category
	var subs := EditorMaterialManager.get_subfolders(_current_category)
	_current_subfolder = subs[0] if not subs.is_empty() else ""
	_sync_category_buttons()
	_rebuild_subfolder_options()
	_refresh_file_list("")


func _rebuild_subfolder_options() -> void:
	if _subfolder_opt == null:
		return
	_subfolder_opt.clear()
	var subs := EditorMaterialManager.get_subfolders(_current_category)
	var select_idx := 0
	for i in range(subs.size()):
		var sub := subs[i]
		var label := str(SUBFOLDER_LABELS.get(sub, sub))
		_subfolder_opt.add_item(label, i)
		_subfolder_opt.set_item_metadata(i, sub)
		if sub == _current_subfolder:
			select_idx = i
	if not subs.is_empty():
		_subfolder_opt.select(select_idx)
		_current_subfolder = subs[select_idx]
	_update_allowed_ext_label()


func _on_subfolder_option_selected(idx: int) -> void:
	if _godot_import_running:
		_rebuild_subfolder_options()
		return
	if _subfolder_opt == null or idx < 0 or idx >= _subfolder_opt.item_count:
		return
	_clear_pending_operations()
	_stop_all_previews()
	_current_subfolder = str(_subfolder_opt.get_item_metadata(idx))
	_update_allowed_ext_label()
	_refresh_file_list("")


func _update_allowed_ext_label() -> void:
	if _ext_info_label == null:
		return
	var exts := EditorMaterialManager.get_allowed_extensions(_current_category, _current_subfolder)
	_ext_info_label.text = "許可拡張子: " + ", ".join(exts)


func _refresh_file_list(select_file_name: String = "") -> void:
	_stop_all_previews()
	var project_root := get_active_project_material_root()
	if _project_info_label != null:
		_project_info_label.text = "対象データ: %s  (%s)" % [DatabaseStorage.get_active_game_name(), project_root]

	_current_items.clear()
	_selected_index = -1
	if _file_list != null:
		_file_list.clear()

	var listed: Array[Dictionary] = EditorMaterialManager.list_materials(project_root, _current_category, _current_subfolder)
	var target_select_idx := -1
	for i in range(listed.size()):
		var item: Dictionary = listed[i]
		_current_items.append(item)
		var fname := str(item.get("file_name", ""))
		var size_str := _format_file_size(int(item.get("size_bytes", 0)))
		if _file_list != null:
			_file_list.add_item("%s  (%s)" % [fname, size_str])
		if not select_file_name.is_empty() and fname == select_file_name:
			target_select_idx = i

	if _list_header_label != null:
		var folder_disp := _current_category if _current_subfolder.is_empty() else ("%s/%s" % [_current_category, _current_subfolder])
		_list_header_label.text = "%s (%d件)" % [folder_disp, _current_items.size()]

	if target_select_idx >= 0 and _file_list != null:
		_file_list.select(target_select_idx)
		_on_file_item_selected(target_select_idx)
	else:
		_clear_selection_and_preview()


func _clear_selection_and_preview() -> void:
	_stop_all_previews()
	_selected_index = -1
	if _file_list != null:
		_file_list.deselect_all()
	if _export_btn != null:
		_export_btn.disabled = true
	if _delete_btn != null:
		_delete_btn.disabled = true
	if _preview_info_label != null:
		if _current_items.is_empty():
			_preview_info_label.text = "このフォルダに素材ファイルはありません。\n「インポート...」から追加できます。"
		else:
			_preview_info_label.text = "左の一覧からファイルを選択してください。"
	if _image_preview_rect != null:
		_image_preview_rect.texture = null
	_set_preview_pane_visibility("none")


func _set_preview_pane_visibility(mode: String) -> void:
	if _audio_preview_box != null:
		_audio_preview_box.visible = (mode == "audio")
	if _image_preview_box != null:
		_image_preview_box.visible = (mode == "image")
	if _effect_preview_box != null:
		_effect_preview_box.visible = (mode == "effect")
	if _effect_viewport != null:
		_effect_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_PARENT_VISIBLE if (mode == "effect") else SubViewport.UPDATE_DISABLED
	if _unsupported_preview_box != null:
		_unsupported_preview_box.visible = (mode == "unsupported")


func _get_selected_item() -> Dictionary:
	if _selected_index < 0 or _selected_index >= _current_items.size():
		return {}
	return _current_items[_selected_index]


func _get_selected_file_name() -> String:
	var item := _get_selected_item()
	return str(item.get("file_name", ""))


func _on_file_item_selected(index: int) -> void:
	_stop_all_previews()
	if index < 0 or index >= _current_items.size():
		_clear_selection_and_preview()
		return
	_selected_index = index
	if _export_btn != null:
		_export_btn.disabled = false
	if _delete_btn != null:
		_delete_btn.disabled = false

	var item := _current_items[index]
	var fname := str(item.get("file_name", ""))
	var rel_path := str(item.get("rel_path", ""))
	var full_path := str(item.get("full_path", ""))
	var size_bytes := int(item.get("size_bytes", 0))
	var info_lines := PackedStringArray([
		"ファイル名: " + fname,
		"パス: " + rel_path,
		"サイズ: " + _format_file_size(size_bytes),
	])

	if _current_category == "audios":
		_set_preview_pane_visibility("audio")
		if _preview_info_label != null:
			_preview_info_label.text = "\n".join(info_lines)
		if _audio_status_label != null:
			_audio_status_label.text = "停止中（「▶ 再生」で試聴できます）"
	elif _current_category == "graphics" or (_current_category == "effects" and _current_subfolder == "Texture"):
		_set_preview_pane_visibility("image")
		var tex := _load_image_texture_direct(full_path)
		if _image_preview_rect != null:
			_image_preview_rect.texture = tex
		if tex != null:
			info_lines.push_back("解像度: %d x %d px" % [tex.get_width(), tex.get_height()])
		else:
			info_lines.push_back("※ 画像の読み込みに失敗しました。")
		if _preview_info_label != null:
			_preview_info_label.text = "\n".join(info_lines)
	elif _current_category == "effects" and _current_subfolder.is_empty():
		_set_preview_pane_visibility("effect")
		if _preview_info_label != null:
			_preview_info_label.text = "\n".join(info_lines)
		_on_effect_viewport_resized()
		call_deferred("_on_effect_viewport_resized")
		_play_effect_preview(full_path)
	else:
		# effects/Material, effects/Model などプレビュー非対応形式
		_set_preview_pane_visibility("unsupported")
		if _preview_info_label != null:
			_preview_info_label.text = "\n".join(info_lines)
		if _unsupported_preview_label != null:
			_unsupported_preview_label.text = "この形式（%s）はプレビュー非対応です。\nインポート・エクスポート・削除は通常通り行えます。" % _current_subfolder


func _load_image_texture_direct(file_path: String) -> ImageTexture:
	if file_path.is_empty():
		return null
	var img := Image.new()
	var bytes := FileAccess.get_file_as_bytes(file_path)
	if not bytes.is_empty() and img.load_png_from_buffer(bytes) == OK:
		return ImageTexture.create_from_image(img)
	var global_path := ProjectSettings.globalize_path(file_path)
	if img.load(global_path) == OK:
		return ImageTexture.create_from_image(img)
	return null


func _on_audio_play_pressed() -> void:
	var item := _get_selected_item()
	if item.is_empty():
		return
	var full_path := str(item.get("full_path", ""))
	if full_path.is_empty():
		return
	AudioManager.stop_all_audio()
	var entry := AudioEntryData.new()
	entry.audio_id = "_material_preview"
	entry.file_path = full_path
	entry.volume = 100
	entry.frequency = 100
	entry.pitch_shift = 0
	var ok := false
	match _current_subfolder:
		DatabaseStorage.AUDIO_CATEGORY_BGM:
			ok = AudioManager.play_bgm_entry(entry, 0.0)
		DatabaseStorage.AUDIO_CATEGORY_BGS:
			ok = AudioManager.play_bgs_entry(entry)
		DatabaseStorage.AUDIO_CATEGORY_ME:
			ok = AudioManager.play_me_entry(entry, false)
		DatabaseStorage.AUDIO_CATEGORY_SE:
			ok = AudioManager.play_se_entry(entry)
	if _audio_status_label != null:
		_audio_status_label.text = ("再生中: " + str(item.get("file_name", ""))) if ok else "再生できませんでした（形式またはファイルを確認してください）"


func _on_audio_stop_pressed() -> void:
	AudioManager.stop_all_audio()
	if _audio_status_label != null:
		_audio_status_label.text = "停止中"


func _on_effect_viewport_resized() -> void:
	if _effect_viewport == null:
		return
	if _effect_emitter_root != null:
		_effect_emitter_root.position = Vector2(_effect_viewport.size) * 0.5
	if _effect_backdrop != null:
		_effect_backdrop.queue_redraw()


func _draw_effect_backdrop() -> void:
	if _effect_backdrop == null or _effect_viewport == null:
		return
	var sz := Vector2(_effect_viewport.size)
	_effect_backdrop.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.05, 0.07, 0.11, 1.0), true)
	var center := sz * 0.5
	_effect_backdrop.draw_line(Vector2(0.0, center.y), Vector2(sz.x, center.y), Color(0.22, 0.28, 0.38, 0.55), 1.0)
	_effect_backdrop.draw_line(Vector2(center.x, 0.0), Vector2(center.x, sz.y), Color(0.22, 0.28, 0.38, 0.55), 1.0)


func _on_effect_play_pressed() -> void:
	var item := _get_selected_item()
	if item.is_empty():
		return
	_play_effect_preview(str(item.get("full_path", "")))


func _play_effect_preview(full_path: String) -> void:
	_stop_effect_preview()
	if full_path.is_empty():
		return
	if not ClassDB.class_exists(&"EffekseerEmitter2D") or not ClassDB.class_exists(&"EffekseerEffect"):
		if _effect_status_label != null:
			_effect_status_label.text = "Effekseer プラグインが利用できないためプレビューを表示できません。"
		return
	var missing_deps: PackedStringArray = _find_missing_effect_dependencies(full_path)
	if not missing_deps.is_empty():
		if _effect_status_label != null:
			_effect_status_label.text = "関連素材が不足しているためプレビューできません: " + ", ".join(missing_deps)
		return
	var eff_res := _EffectAnimationHelper.load_effekseer_effect(full_path)
	if eff_res == null:
		if _effect_status_label != null:
			_effect_status_label.text = "エフェクトを読み込めませんでした。"
		return
	var inst: Variant = ClassDB.instantiate(&"EffekseerEmitter2D")
	if not (inst is Node2D):
		if _effect_status_label != null:
			_effect_status_label.text = "エフェクト再生ノードの生成に失敗しました。"
		return
	if _effect_viewport != null and _effect_emitter_root != null:
		_effect_emitter_root.position = Vector2(_effect_viewport.size) * 0.5
	var emitter := inst as Node2D
	emitter.set("effect", eff_res)
	emitter.set("autoplay", false)
	emitter.set("autofree", false)
	emitter.position = Vector2.ZERO
	_effect_emitter_root.add_child(emitter)
	_effect_active_emitter = emitter
	if emitter.has_method("play"):
		emitter.call("play")
	if _effect_status_label != null:
		_effect_status_label.text = "再生中（「▶ 再生」で再再生できます）"


func _find_missing_effect_dependencies(efkefc_path: String) -> PackedStringArray:
	var missing := PackedStringArray()
	if efkefc_path.is_empty():
		return missing
	var deps: PackedStringArray = EditorMaterialManager.extract_efkefc_dependencies(efkefc_path)
	if deps.is_empty():
		return missing
	var base_dir: String = efkefc_path.get_base_dir()
	for dep_rel: String in deps:
		var dep_full: String = base_dir.path_join(dep_rel)
		if FileAccess.file_exists(dep_full) or ResourceLoader.exists(dep_full):
			continue
		var resolved_direct := _EffectAnimationHelper._resolve_dependency_file_path(base_dir, dep_rel)
		if resolved_direct.is_empty():
			missing.push_back(dep_rel)
	return missing


func _stop_effect_preview() -> void:
	if _effect_active_emitter != null and is_instance_valid(_effect_active_emitter):
		if _effect_active_emitter.has_method("stop"):
			_effect_active_emitter.call("stop")
		_effect_active_emitter.set("effect", null)
		if _effect_active_emitter.get_parent() != null:
			_effect_active_emitter.get_parent().remove_child(_effect_active_emitter)
		_effect_active_emitter.queue_free()
	_effect_active_emitter = null
	if _effect_status_label != null:
		_effect_status_label.text = "停止中"


func _stop_all_previews() -> void:
	AudioManager.stop_all_audio()
	_stop_effect_preview()
	if _audio_status_label != null:
		_audio_status_label.text = "停止中"


func _on_import_pressed() -> void:
	if _godot_import_running or _import_file_dialog == null:
		return
	var is_android := (OS.get_name() == "Android")
	if is_android:
		OS.request_permissions()
	# Android のネイティブピッカーは独自拡張子 (.efkefc/.efkmat/.efkmodel) を MIME フィルタで選択不可にする場合があるため Godot 標準 FileDialog を使用
	var is_custom_effekseer_ext := (_current_category == "effects" and _current_subfolder != "Texture")
	_import_file_dialog.use_native_dialog = not (is_android and is_custom_effekseer_ext)
	var exts := EditorMaterialManager.get_allowed_extensions(_current_category, _current_subfolder)
	var patterns := PackedStringArray()
	for ext: String in exts:
		patterns.push_back("*" + ext)
	var filter_str := "%s ; 許可ファイル (%s)" % [", ".join(patterns), ", ".join(exts)]
	_import_file_dialog.filters = PackedStringArray([filter_str])
	_import_file_dialog.current_file = ""
	var start_dir := _last_import_dir
	if start_dir.is_empty() or not DirAccess.dir_exists_absolute(start_dir):
		start_dir = DatabaseStorage.get_downloads_dir()
	if not start_dir.is_empty() and DirAccess.dir_exists_absolute(start_dir):
		_import_file_dialog.current_dir = start_dir
	_import_file_dialog.popup_centered_ratio(0.8)


func _on_import_file_selected(selected_path: String) -> void:
	if selected_path.strip_edges().is_empty():
		return
	var parent_dir := selected_path.get_base_dir()
	if not parent_dir.is_empty() and DirAccess.dir_exists_absolute(parent_dir):
		_last_import_dir = parent_dir
	_execute_import(selected_path, false, _current_category, _current_subfolder)


func _execute_import(source_path: String, overwrite: bool, category: String = "", subfolder: String = "") -> void:
	var target_cat := category if not category.is_empty() else _current_category
	var target_sub := subfolder if not category.is_empty() else _current_subfolder
	var project_root := get_active_project_material_root()
	var res := EditorMaterialManager.import_material(
		source_path,
		project_root,
		target_cat,
		target_sub,
		overwrite
	)
	if bool(res.get("needs_overwrite", false)):
		_pending_import = { "path": source_path, "category": target_cat, "subfolder": target_sub }
		var fname := str(res.get("file_name", source_path.get_file()))
		_apply_sub_dialog_size_bounds(_confirm_overwrite_import_dialog)
		_confirm_overwrite_import_dialog.dialog_text = "同名のファイル「%s」が既に存在します。\n上書きしてもよろしいですか？" % fname
		_confirm_overwrite_import_dialog.popup_centered()
		return
	if not bool(res.get("ok", false)):
		var err_msg := str(res.get("error", "インポートに失敗しました。"))
		_set_status("インポート失敗: " + err_msg)
		_show_notice("インポート失敗", err_msg)
		return

	var imported_name := str(res.get("file_name", ""))
	var dest_path := str(res.get("dest_path", ""))
	var imported_deps_var: Variant = res.get("imported_dependencies", PackedStringArray())
	var imported_deps: PackedStringArray = imported_deps_var if imported_deps_var is PackedStringArray else PackedStringArray()
	var missing_deps_var: Variant = res.get("missing_dependencies", PackedStringArray())
	var missing_deps: PackedStringArray = missing_deps_var if missing_deps_var is PackedStringArray else PackedStringArray()
	_invalidate_editor_material_caches()

	if _can_run_godot_auto_import(dest_path):
		if target_cat == _current_category and target_sub == _current_subfolder:
			_refresh_file_list(imported_name)
		_start_godot_auto_import({
			"imported_name": imported_name,
			"dest_path": dest_path,
			"target_cat": target_cat,
			"target_sub": target_sub,
			"imported_deps": imported_deps,
			"missing_deps": missing_deps,
		})
		return

	_finalize_import_ui(imported_name, target_cat, target_sub, imported_deps, missing_deps, "")


func _can_run_godot_auto_import(dest_path: String) -> bool:
	if not dest_path.begins_with("res://"):
		return false
	var os_name := OS.get_name()
	if os_name != "Windows" and os_name != "macOS" and os_name != "Linux" and os_name != "FreeBSD":
		return false
	var project_dir := ProjectSettings.globalize_path("res://")
	if project_dir.is_empty() or not FileAccess.file_exists(project_dir.path_join("project.godot")):
		return false
	var exe_path := OS.get_executable_path()
	if exe_path.is_empty() or not FileAccess.file_exists(exe_path):
		return false
	return true


func _set_import_busy_state(busy: bool) -> void:
	_godot_import_running = busy
	if _import_btn != null:
		_import_btn.disabled = busy
	if _refresh_btn != null:
		_refresh_btn.disabled = busy
	if _subfolder_opt != null:
		_subfolder_opt.disabled = busy
	for cat_key in _category_buttons.keys():
		var btn: Button = _category_buttons[cat_key] as Button
		if btn != null:
			btn.disabled = busy
	var has_sel := (_selected_index >= 0 and _selected_index < _current_items.size())
	if _export_btn != null:
		_export_btn.disabled = busy or not has_sel
	if _delete_btn != null:
		_delete_btn.disabled = busy or not has_sel


func _start_godot_auto_import(ctx: Dictionary) -> void:
	if _godot_import_thread != null and _godot_import_thread.is_started():
		_godot_import_thread.wait_to_finish()
	_godot_import_context = ctx
	_set_import_busy_state(true)
	var imported_name := str(ctx.get("imported_name", ""))
	_set_status("Godot 側へ自動インポート中... (%s)" % imported_name)
	if _effect_status_label != null and str(ctx.get("target_cat", "")) == "effects":
		_effect_status_label.text = "Godot 側へ自動インポート中です。完了すると自動でプレビュー再生されます..."
	var exe_path := OS.get_executable_path()
	var project_dir := ProjectSettings.globalize_path("res://")
	_godot_import_thread = Thread.new()
	var start_err := _godot_import_thread.start(_run_godot_auto_import_worker.bind(exe_path, project_dir))
	if start_err != OK:
		_godot_import_thread = null
		_on_godot_auto_import_completed(-1, ["スレッド起動に失敗しました (Error %d)" % int(start_err)])


func _run_godot_auto_import_worker(exe_path: String, project_dir: String) -> void:
	var output: Array = []
	var exit_code := OS.execute(exe_path, ["--headless", "--path", project_dir, "--import"], output, true, false)
	call_deferred("_on_godot_auto_import_completed", exit_code, output)


func _on_godot_auto_import_completed(exit_code: int, _output: Array) -> void:
	if _godot_import_thread != null:
		if _godot_import_thread.is_started():
			_godot_import_thread.wait_to_finish()
		_godot_import_thread = null
	var ctx := _godot_import_context.duplicate()
	_godot_import_context.clear()
	_set_import_busy_state(false)

	if not is_inside_tree():
		godot_auto_import_finished.emit(exit_code == 0)
		return

	var imported_name := str(ctx.get("imported_name", ""))
	var target_cat := str(ctx.get("target_cat", _current_category))
	var target_sub := str(ctx.get("target_sub", _current_subfolder))
	var imported_deps_var: Variant = ctx.get("imported_deps", PackedStringArray())
	var imported_deps: PackedStringArray = imported_deps_var if imported_deps_var is PackedStringArray else PackedStringArray()
	var missing_deps_var: Variant = ctx.get("missing_deps", PackedStringArray())
	var missing_deps: PackedStringArray = missing_deps_var if missing_deps_var is PackedStringArray else PackedStringArray()

	_invalidate_editor_material_caches()
	var suffix := "（Godot 自動インポート済）" if exit_code == 0 else ("（Godot 自動インポート失敗: code=%d）" % exit_code)
	_finalize_import_ui(imported_name, target_cat, target_sub, imported_deps, missing_deps, suffix)
	godot_auto_import_finished.emit(exit_code == 0)


func _finalize_import_ui(
		imported_name: String,
		target_cat: String,
		target_sub: String,
		imported_deps: PackedStringArray,
		missing_deps: PackedStringArray,
		status_suffix: String) -> void:
	if target_cat == _current_category and target_sub == _current_subfolder:
		_refresh_file_list(imported_name)
	if not imported_deps.is_empty():
		_set_status("インポート完了%s: %s（関連素材 %d件も自動インポート）" % [status_suffix, imported_name, imported_deps.size()])
	else:
		_set_status("インポート完了%s: %s" % [status_suffix, imported_name])
	if not missing_deps.is_empty():
		var msg_lines := PackedStringArray([
			"エフェクト「%s」をインポートしましたが、以下の関連素材がインポート元に見つかりませんでした。" % imported_name,
			"インポート元フォルダに配置して再インポートするか、素材管理の該当フォルダ（Texture / Material / Model）から追加してください。",
			"",
		])
		for dep_rel: String in missing_deps:
			msg_lines.push_back("・" + dep_rel)
		_show_notice("関連素材の一部が未検出", "\n".join(msg_lines))
	materials_changed.emit(target_cat, target_sub)


func _on_export_pressed() -> void:
	if _godot_import_running:
		return
	var item := _get_selected_item()
	if item.is_empty():
		return
	if OS.get_name() == "Android":
		OS.request_permissions()
	_execute_export(str(item.get("full_path", "")), false, _current_category, _current_subfolder)


func _execute_export(file_path: String, overwrite: bool, category: String = "", subfolder: String = "") -> void:
	var target_cat := category if not category.is_empty() else _current_category
	var target_sub := subfolder if not category.is_empty() else _current_subfolder
	var project_root := get_active_project_material_root()
	var res := EditorMaterialManager.export_material(
		file_path,
		project_root,
		target_cat,
		target_sub,
		overwrite
	)
	if bool(res.get("needs_overwrite", false)):
		_pending_export = { "path": file_path, "category": target_cat, "subfolder": target_sub }
		var dst := str(res.get("dest_path", ""))
		_apply_sub_dialog_size_bounds(_confirm_overwrite_export_dialog)
		_confirm_overwrite_export_dialog.dialog_text = "エクスポート先に同名ファイルが既に存在します。\n上書きしてもよろしいですか？\n\n保存先:\n" + dst
		_confirm_overwrite_export_dialog.popup_centered()
		return
	if not bool(res.get("ok", false)):
		var err_msg := str(res.get("error", "エクスポートに失敗しました。"))
		_set_status("エクスポート失敗: " + err_msg)
		_show_notice("エクスポート失敗", err_msg)
		return

	var dest_path := str(res.get("dest_path", ""))
	_set_status("エクスポート完了: " + dest_path)
	_show_notice("エクスポート完了", "素材ファイルをエクスポートしました。\n\n保存先:\n" + dest_path)


func _on_delete_pressed() -> void:
	if _godot_import_running:
		return
	var item := _get_selected_item()
	if item.is_empty():
		return
	_pending_delete = {
		"path": str(item.get("full_path", "")),
		"category": _current_category,
		"subfolder": _current_subfolder,
	}
	var fname := str(item.get("file_name", ""))
	var rel_path := str(item.get("rel_path", ""))
	_apply_sub_dialog_size_bounds(_confirm_delete_dialog)
	_confirm_delete_dialog.dialog_text = "以下の素材ファイルを削除します。\nこの操作は元に戻せません。よろしいですか？\n\nファイル名: %s\nパス: %s" % [fname, rel_path]
	_confirm_delete_dialog.popup_centered()


func _execute_delete(file_path: String, category: String = "", subfolder: String = "") -> void:
	var target_cat := category if not category.is_empty() else _current_category
	var target_sub := subfolder if not category.is_empty() else _current_subfolder
	_stop_all_previews()
	if _image_preview_rect != null:
		_image_preview_rect.texture = null
	# 削除前にキャッシュを解放し、ファイルハンドル保持による削除失敗を防ぐ
	_invalidate_editor_material_caches()
	var project_root := get_active_project_material_root()
	var res := EditorMaterialManager.delete_material(
		file_path,
		project_root,
		target_cat,
		target_sub
	)
	if not bool(res.get("ok", false)):
		var err_msg := str(res.get("error", "削除に失敗しました。"))
		_set_status("削除失敗: " + err_msg)
		_show_notice("削除失敗", err_msg)
		return

	_invalidate_editor_material_caches()
	if target_cat == _current_category and target_sub == _current_subfolder:
		_refresh_file_list("")
	_set_status("素材ファイルを削除しました: " + file_path.get_file())
	materials_changed.emit(target_cat, target_sub)


func _invalidate_editor_material_caches() -> void:
	AudioManager.invalidate_database_caches()
	_EffectAnimationHelper.clear_cache()
	_IconGraphicHelper.clear_cache()
	FaceGraphicHelper.clear_cache()
	BattleBackgroundHelper.clear_cache()
	_WindowSkinHelper.clear_cache()


func _set_status(msg: String) -> void:
	if _status_label != null:
		_status_label.text = msg


func _show_notice(dialog_title: String, msg: String) -> void:
	if _notice_dialog == null:
		return
	_apply_sub_dialog_size_bounds(_notice_dialog)
	_notice_dialog.title = dialog_title
	_notice_dialog.dialog_text = msg
	_notice_dialog.popup_centered()


static func _format_file_size(bytes: int) -> String:
	if bytes < 1024:
		return "%d B" % bytes
	if bytes < 1024 * 1024:
		return "%.1f KB" % (float(bytes) / 1024.0)
	return "%.2f MB" % (float(bytes) / (1024.0 * 1024.0))
