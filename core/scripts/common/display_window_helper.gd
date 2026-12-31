extends RefCounted
class_name DisplayWindowHelper

## ゲーム実行画面 (1280x720 固定基準解像度) とエディタ画面 (ウィンドウリサイズ・最大化追従) の
## ウィンドウ設定・ストレッチモード切替を一元管理する共通ヘルパー。

const GAME_BASE_WIDTH := 1280
const GAME_BASE_HEIGHT := 720

# エディタ起動時の推奨初期サイズ（1366x768 環境のタスクバーを考慮し見切れないサイズ）
const EDITOR_INITIAL_WIDTH := 1280
const EDITOR_INITIAL_HEIGHT := 700
const EDITOR_MIN_WIDTH := 1024
const EDITOR_MIN_HEIGHT := 600
const ANDROID_EDITOR_BASE_WIDTH := 1200
const ANDROID_EDITOR_BASE_HEIGHT := 675
const DESKTOP_WORKAREA_MARGIN_X := 24
const DESKTOP_WORKAREA_MARGIN_Y := 48

static var _initial_window_fitted: bool = false
static var _current_mode: String = "" # "editor" | "game"


static func _is_headless() -> bool:
	return DisplayServer.get_name() == "headless"


static func _is_mobile_platform() -> bool:
	var os_name := OS.get_name()
	return os_name == "Android" or os_name == "iOS"


static func get_current_mode() -> String:
	return _current_mode


## エディタ画面用のウィンドウ・ストレッチ設定を適用する。
## デスクトップでは CONTENT_SCALE_MODE_DISABLED で実ウィンドウ解像度に追従し、
## リサイズ・最大化でフルHD等の広い作業領域を有効活用できるようにする。
## モバイル (Android/iOS) では UI が極小化しないよう canvas_items + expand を維持する。
static func apply_editor_window_mode(tree: SceneTree) -> void:
	_current_mode = "editor"
	if tree == null:
		return
	var root := tree.root
	if root == null:
		return

	if _is_mobile_platform():
		root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		root.content_scale_size = Vector2i(ANDROID_EDITOR_BASE_WIDTH, ANDROID_EDITOR_BASE_HEIGHT)
		root.content_scale_factor = 1.0
		return

	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	root.content_scale_size = Vector2i(GAME_BASE_WIDTH, GAME_BASE_HEIGHT)
	root.content_scale_factor = 1.0

	if _is_headless():
		return

	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_RESIZE_DISABLED, false)
	var min_sz := _compute_safe_min_size()
	root.min_size = min_sz

	if not _initial_window_fitted:
		_initial_window_fitted = true
		_fit_initial_desktop_window(root, Vector2i(EDITOR_INITIAL_WIDTH, EDITOR_INITIAL_HEIGHT), min_sz)


## ゲームプレイ画面用のウィンドウ・ストレッチ設定を適用する。
## 基準解像度 1280x720・canvas_items・アスペクト比維持 (keep) を常に復元する。
static func apply_game_window_mode(tree: SceneTree) -> void:
	_current_mode = "game"
	if tree == null:
		return
	var root := tree.root
	if root == null:
		return

	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	root.content_scale_size = Vector2i(GAME_BASE_WIDTH, GAME_BASE_HEIGHT)
	root.content_scale_factor = 1.0

	if _is_headless() or _is_mobile_platform():
		return

	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_RESIZE_DISABLED, false)
	root.min_size = Vector2i(640, 360)
	if not _initial_window_fitted:
		_initial_window_fitted = true
		var desired := Vector2i(GAME_BASE_WIDTH, GAME_BASE_HEIGHT)
		var usable := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
		if usable.size.x > 0 and usable.size.y > 0:
			var max_w := maxi(640, usable.size.x - DESKTOP_WORKAREA_MARGIN_X)
			var max_h := maxi(360, usable.size.y - DESKTOP_WORKAREA_MARGIN_Y)
			if desired.x > max_w or desired.y > max_h:
				var scale_ratio := minf(float(max_w) / float(GAME_BASE_WIDTH), float(max_h) / float(GAME_BASE_HEIGHT))
				desired = Vector2i(
					maxi(640, int(floor(float(GAME_BASE_WIDTH) * scale_ratio))),
					maxi(360, int(floor(float(GAME_BASE_HEIGHT) * scale_ratio)))
				)
		_fit_initial_desktop_window(root, desired, Vector2i(640, 360))


## ダイアログを現在のウィンドウ（または論理ビューポート）内に確実に収まるサイズへ調整して中央表示する。
static func popup_dialog_responsive(dialog: Window, ratio: float = 0.86, min_fallback: Vector2i = Vector2i(640, 420)) -> void:
	if dialog == null:
		return
	var parent_win := dialog.get_tree().root if dialog.get_tree() != null else null
	if parent_win == null or _is_headless():
		dialog.popup_centered_ratio(ratio)
		return
	var host_size: Vector2i = parent_win.size
	if _is_mobile_platform() or parent_win.gui_embed_subwindows:
		var vis_sz := parent_win.get_visible_rect().size
		if vis_sz.x > 0.0 and vis_sz.y > 0.0:
			host_size = Vector2i(int(round(vis_sz.x)), int(round(vis_sz.y)))
	if host_size.x <= 0 or host_size.y <= 0:
		dialog.popup_centered_ratio(ratio)
		return
	var safe_max_w := maxi(320, host_size.x - 32)
	var safe_max_h := maxi(240, host_size.y - 48)
	var target_w := clampi(int(round(float(host_size.x) * ratio)), mini(min_fallback.x, safe_max_w), safe_max_w)
	var target_h := clampi(int(round(float(host_size.y) * ratio)), mini(min_fallback.y, safe_max_h), safe_max_h)
	var safe_min := Vector2i(mini(dialog.min_size.x, safe_max_w), mini(dialog.min_size.y, safe_max_h))
	dialog.min_size = safe_min
	dialog.size = Vector2i(target_w, target_h)
	dialog.popup_centered()


static func _compute_safe_min_size() -> Vector2i:
	var screen_idx := DisplayServer.window_get_current_screen()
	var usable := DisplayServer.screen_get_usable_rect(screen_idx)
	if usable.size.x <= 0 or usable.size.y <= 0:
		return Vector2i(EDITOR_MIN_WIDTH, EDITOR_MIN_HEIGHT)
	var max_w := maxi(640, usable.size.x - DESKTOP_WORKAREA_MARGIN_X)
	var max_h := maxi(420, usable.size.y - DESKTOP_WORKAREA_MARGIN_Y)
	return Vector2i(mini(EDITOR_MIN_WIDTH, max_w), mini(EDITOR_MIN_HEIGHT, max_h))


static func _fit_initial_desktop_window(root: Window, desired: Vector2i, min_sz: Vector2i) -> void:
	var mode := DisplayServer.window_get_mode()
	if mode == DisplayServer.WINDOW_MODE_MAXIMIZED or mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		return

	var screen_idx := DisplayServer.window_get_current_screen()
	var usable := DisplayServer.screen_get_usable_rect(screen_idx)
	if usable.size.x <= 0 or usable.size.y <= 0:
		root.size = desired
		return

	var max_w := maxi(min_sz.x, usable.size.x - DESKTOP_WORKAREA_MARGIN_X)
	var max_h := maxi(min_sz.y, usable.size.y - DESKTOP_WORKAREA_MARGIN_Y)
	var target := Vector2i(
		clampi(desired.x, min_sz.x, max_w),
		clampi(desired.y, min_sz.y, max_h)
	)
	root.size = target
	var centered := usable.position + Vector2i(int(floor(float(usable.size.x - target.x) * 0.5)), int(floor(float(usable.size.y - target.y) * 0.5)))
	centered.x = maxi(usable.position.x, centered.x)
	centered.y = maxi(usable.position.y, centered.y)
	root.position = centered
