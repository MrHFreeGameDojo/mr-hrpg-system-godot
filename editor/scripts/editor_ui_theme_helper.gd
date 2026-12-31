extends RefCounted
class_name EditorUiThemeHelper

## エディタ画面共通の SystemFont 設定・UIテーマ適用ヘルパー。
## Android版でのフォント欠落およびライセンス問題（Windows標準フォント同梱不可）を避けるため、
## SystemFont に OS 別フォールバック順を指定して安全に日本語描画を行う。
## さらに Android 環境ではタッチ操作しやすい文字サイズ・余白・コントロールサイズを適用する。

const _TouchUiHelper := preload("res://core/scripts/common/touch_ui_helper.gd")

const EDITOR_FONT_NAMES: PackedStringArray = [
	"Yu Gothic UI",
	"Meiryo",
	"Noto Sans CJK JP",
	"sans-serif",
]

const DEFAULT_EDITOR_FONT_SIZE := 14
const ANDROID_EDITOR_FONT_SIZE := 15
const ANDROID_MIN_CONTROL_HEIGHT := 36.0

static var _cached_system_font: SystemFont = null
static var _cached_desktop_theme: Theme = null
static var _cached_android_theme: Theme = null


## エディタUI用の SystemFont を取得（キャッシュ）する。
static func get_editor_system_font() -> SystemFont:
	if _cached_system_font == null:
		var sf := SystemFont.new()
		sf.font_names = EDITOR_FONT_NAMES
		sf.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
		sf.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
		_cached_system_font = sf
	return _cached_system_font


static func _make_control_box(bg: Color, border: Color, pad_h: float, pad_v: float, radius: int = 5) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_color = border
	st.set_border_width_all(1)
	st.set_corner_radius_all(radius)
	st.content_margin_left = pad_h
	st.content_margin_right = pad_h
	st.content_margin_top = pad_v
	st.content_margin_bottom = pad_v
	return st


## エディタUI用の共通 Theme を構築・取得する（PC / Android 自動切替）。
static func get_editor_theme(force_android: Variant = null) -> Theme:
	var use_android: bool = bool(force_android) if force_android != null else _TouchUiHelper.is_android_environment()
	if use_android:
		if _cached_android_theme == null:
			var th := Theme.new()
			th.default_font = get_editor_system_font()
			th.default_font_size = ANDROID_EDITOR_FONT_SIZE

			# スプリッタをタッチで掴みやすくしつつ作業領域を圧迫しない幅に調整
			th.set_constant("separation", "HSplitContainer", 12)
			th.set_constant("separation", "VSplitContainer", 12)

			# パネル・タブ領域に統一感のある見やすいダーク背景を設定
			var panel_box := _make_control_box(Color(0.11, 0.14, 0.20, 0.96), Color(0.24, 0.31, 0.44, 0.85), 8.0, 8.0, 5)
			th.set_stylebox("panel", "PanelContainer", panel_box)
			th.set_stylebox("panel", "TabContainer", panel_box)

			# リスト項目間は誤タップ防止と一覧性のバランスを確保
			var list_panel := _make_control_box(Color(0.09, 0.12, 0.17, 0.98), Color(0.26, 0.34, 0.48, 0.85), 6.0, 6.0, 4)
			var list_selected := _make_control_box(Color(0.20, 0.36, 0.56, 0.95), Color(0.48, 0.70, 0.96, 0.95), 6.0, 4.0, 4)
			th.set_stylebox("panel", "ItemList", list_panel)
			th.set_stylebox("selected", "ItemList", list_selected)
			th.set_stylebox("selected_focus", "ItemList", list_selected)
			th.set_constant("v_separation", "ItemList", 5)
			th.set_constant("h_separation", "ItemList", 8)
			th.set_font_size("font_size", "ItemList", ANDROID_EDITOR_FONT_SIZE)
			th.set_color("font_color", "ItemList", Color(0.92, 0.95, 0.99, 1.0))
			th.set_color("font_selected_color", "ItemList", Color(1.0, 1.0, 1.0, 1.0))

			# ボタン・オプション・メニューボタンは適度な余白と視認性の高いコントラストに調整
			var btn_normal := _make_control_box(Color(0.18, 0.23, 0.32, 0.96), Color(0.36, 0.46, 0.62, 0.9), 10.0, 5.0, 5)
			var btn_hover := _make_control_box(Color(0.24, 0.31, 0.43, 0.98), Color(0.50, 0.64, 0.84, 0.95), 10.0, 5.0, 5)
			var btn_press := _make_control_box(Color(0.16, 0.32, 0.50, 1.0), Color(0.58, 0.78, 1.0, 1.0), 10.0, 5.0, 5)
			var btn_disabled := _make_control_box(Color(0.13, 0.16, 0.22, 0.75), Color(0.25, 0.30, 0.38, 0.6), 10.0, 5.0, 5)
			for tname: String in ["Button", "OptionButton", "MenuButton"]:
				th.set_stylebox("normal", tname, btn_normal)
				th.set_stylebox("hover", tname, btn_hover)
				th.set_stylebox("pressed", tname, btn_press)
				th.set_stylebox("disabled", tname, btn_disabled)
				th.set_font_size("font_size", tname, ANDROID_EDITOR_FONT_SIZE)
				th.set_color("font_color", tname, Color(0.94, 0.96, 1.0, 1.0))
				th.set_color("font_hover_color", tname, Color(1.0, 1.0, 1.0, 1.0))
				th.set_color("font_pressed_color", tname, Color(1.0, 1.0, 1.0, 1.0))
				th.set_color("font_disabled_color", tname, Color(0.55, 0.60, 0.68, 0.85))

			var edit_normal := _make_control_box(Color(0.09, 0.12, 0.18, 0.98), Color(0.34, 0.44, 0.60, 0.9), 8.0, 5.0, 4)
			var edit_focus := _make_control_box(Color(0.11, 0.15, 0.23, 1.0), Color(0.55, 0.78, 1.0, 1.0), 8.0, 5.0, 4)
			for tname: String in ["LineEdit", "TextEdit"]:
				th.set_stylebox("normal", tname, edit_normal)
				th.set_stylebox("focus", tname, edit_focus)
				th.set_font_size("font_size", tname, ANDROID_EDITOR_FONT_SIZE)
				th.set_color("font_color", tname, Color(0.95, 0.97, 1.0, 1.0))
				th.set_color("font_placeholder_color", tname, Color(0.56, 0.64, 0.76, 0.85))

			var chk_normal := _make_control_box(Color(0.13, 0.17, 0.24, 0.35), Color(0.26, 0.34, 0.46, 0.45), 6.0, 4.0, 4)
			var chk_hover := _make_control_box(Color(0.18, 0.24, 0.34, 0.60), Color(0.40, 0.54, 0.74, 0.75), 6.0, 4.0, 4)
			var chk_press := _make_control_box(Color(0.16, 0.28, 0.44, 0.75), Color(0.50, 0.70, 0.95, 0.90), 6.0, 4.0, 4)
			for tname: String in ["CheckBox", "CheckButton"]:
				th.set_font_size("font_size", tname, ANDROID_EDITOR_FONT_SIZE)
				th.set_constant("h_separation", tname, 8)
				th.set_stylebox("normal", tname, chk_normal)
				th.set_stylebox("hover", tname, chk_hover)
				th.set_stylebox("pressed", tname, chk_press)
				th.set_stylebox("hover_pressed", tname, chk_hover)
				th.set_stylebox("focus", tname, chk_hover)
				th.set_color("font_color", tname, Color(0.92, 0.95, 0.99, 1.0))

			th.set_font_size("font_size", "Label", ANDROID_EDITOR_FONT_SIZE)
			th.set_color("font_color", "Label", Color(0.92, 0.95, 0.99, 1.0))

			var popup_panel := _make_control_box(Color(0.10, 0.13, 0.19, 0.98), Color(0.36, 0.48, 0.66, 0.95), 8.0, 6.0, 6)
			th.set_stylebox("panel", "PopupMenu", popup_panel)
			th.set_font_size("font_size", "PopupMenu", ANDROID_EDITOR_FONT_SIZE)
			th.set_constant("v_separation", "PopupMenu", 7)
			th.set_color("font_color", "PopupMenu", Color(0.94, 0.96, 1.0, 1.0))

			# タッチ向けスクロールバーを統合
			th = _TouchUiHelper.create_touch_scrollbar_theme(th, _TouchUiHelper.TOUCH_SCROLLBAR_THICKNESS)
			_cached_android_theme = th
		return _cached_android_theme

	if _cached_desktop_theme == null:
		var th := Theme.new()
		th.default_font = get_editor_system_font()
		th.default_font_size = DEFAULT_EDITOR_FONT_SIZE

		# SplitContainer のドラッグ境界を見やすく操作しやすくする
		th.set_constant("separation", "HSplitContainer", 8)
		th.set_constant("separation", "VSplitContainer", 8)

		# ItemList / Button / LineEdit 等の文字切れや詰まりを緩和する控えめな余白
		th.set_constant("v_separation", "ItemList", 3)
		th.set_constant("h_separation", "ItemList", 6)

		_cached_desktop_theme = th
	return _cached_desktop_theme


## 対象の Control または Window (AcceptDialog 等) にエディタ用 SystemFont テーマを適用する。
## 既存の個別テーマがある場合は複製した上で default_font / Android サイズを上書きし、既存設定を破壊しない。
static func apply_editor_theme(target: Node, force_android: Variant = null) -> void:
	if target == null or not is_instance_valid(target):
		return
	var use_android: bool = bool(force_android) if force_android != null else _TouchUiHelper.is_android_environment()
	var base_theme := get_editor_theme(use_android)
	var target_font_size := ANDROID_EDITOR_FONT_SIZE if use_android else DEFAULT_EDITOR_FONT_SIZE
	if target is Control:
		var ctrl := target as Control
		if ctrl.theme == null or use_android:
			ctrl.theme = base_theme.duplicate() as Theme
		else:
			var dup := ctrl.theme.duplicate() as Theme
			dup.default_font = get_editor_system_font()
			if dup.default_font_size <= 0:
				dup.default_font_size = target_font_size
			ctrl.theme = dup
	elif target is Window:
		var win := target as Window
		if win.theme == null or use_android:
			win.theme = base_theme.duplicate() as Theme
		else:
			var dup := win.theme.duplicate() as Theme
			dup.default_font = get_editor_system_font()
			if dup.default_font_size <= 0:
				dup.default_font_size = target_font_size
			win.theme = dup
