extends Control
class_name GameOverOverlay

## ゲームオーバー画面および入力待機を担う共通制御クラス。
## イベントコマンド「ゲームオーバー」および戦闘敗北（敗北時続行なし）の双方から共通利用する。
## 将来的な背景画像・ロゴ画像表示や、ゲーム/イベント続行分岐にも対応しやすい拡張構造を持つ。

signal finished(action: String) # "title"（将来拡張: "continue" 等）

@export var title_text: String = "GAMEOVER"
@export var subtitle_text: String = "決定キー または クリック でタイトルへ戻ります"
@export var background_texture: Texture2D = null
@export var logo_texture: Texture2D = null
## 将来拡張用: 続行分岐ボタンを表示する場合のフック
@export var allow_continue_branch: bool = false

var _active: bool = false
var _bg_rect: ColorRect = null
var _bg_tex_rect: TextureRect = null
var _logo_tex_rect: TextureRect = null
var _title_label: Label = null
var _subtitle_label: Label = null
var _continue_btn: Button = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()


func _build_ui() -> void:
	_bg_rect = ColorRect.new()
	_bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg_rect.color = Color(0.03, 0.01, 0.02, 0.96)
	_bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg_rect)

	_bg_tex_rect = TextureRect.new()
	_bg_tex_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg_tex_rect.visible = false
	_bg_tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg_tex_rect)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 20)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(vb)

	_logo_tex_rect = TextureRect.new()
	_logo_tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo_tex_rect.custom_minimum_size = Vector2(360, 120)
	_logo_tex_rect.visible = false
	_logo_tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_logo_tex_rect)

	_title_label = Label.new()
	_title_label.text = title_text
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 56)
	_title_label.add_theme_color_override("font_color", Color(0.95, 0.28, 0.28))
	_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_title_label)

	_subtitle_label = Label.new()
	_subtitle_label.text = subtitle_text
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label.add_theme_font_size_override("font_size", 16)
	_subtitle_label.add_theme_color_override("font_color", Color(0.85, 0.85, 0.90))
	_subtitle_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_subtitle_label)

	_continue_btn = Button.new()
	_continue_btn.text = "コンティニュー"
	_continue_btn.custom_minimum_size = Vector2(220, 44)
	_continue_btn.visible = false
	_continue_btn.pressed.connect(func() -> void:
		_complete("continue")
	)
	vb.add_child(_continue_btn)


func is_active() -> bool:
	return _active


## ゲームオーバー画面を表示して入力待ちを開始する。config で将来オプションを上書き可能。
func show_game_over(config: Dictionary = {}) -> void:
	var t_txt := str(config.get("title_text", title_text))
	var s_txt := str(config.get("subtitle_text", subtitle_text))
	var bg_tex: Texture2D = config.get("background_texture", background_texture) as Texture2D
	var lg_tex: Texture2D = config.get("logo_texture", logo_texture) as Texture2D
	var can_cont := bool(config.get("allow_continue_branch", allow_continue_branch))

	if _title_label != null:
		_title_label.text = t_txt if not t_txt.is_empty() else "GAMEOVER"
		_title_label.visible = (bg_tex == null) and (lg_tex == null)
	if _subtitle_label != null:
		_subtitle_label.text = s_txt
		_subtitle_label.visible = (bg_tex == null)
	if _bg_tex_rect != null:
		_bg_tex_rect.texture = bg_tex
		_bg_tex_rect.visible = (bg_tex != null)
	if _logo_tex_rect != null:
		_logo_tex_rect.texture = lg_tex
		_logo_tex_rect.visible = (lg_tex != null)
	if _continue_btn != null:
		_continue_btn.visible = can_cont

	_active = true
	visible = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _complete(action: String = "title") -> void:
	if not _active:
		return
	_active = false
	visible = false
	finished.emit(action)


func _gui_input(event: InputEvent) -> void:
	if not _active:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		AudioManager.play_system_ok()
		accept_event()
		_complete("title")


func _unhandled_input(event: InputEvent) -> void:
	if not _active:
		return
	if GameOptionsManager.is_accept_pressed_event(event, false):
		AudioManager.play_system_ok()
		get_viewport().set_input_as_handled()
		_complete("title")
