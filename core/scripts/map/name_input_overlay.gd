extends Control
class_name NameInputOverlay

## 味方キャラクターの名前入力オーバーレイUIおよびバリデーションロジック。
## ひらがな / カタカナ / 大文字英字(A-Z) / 小文字英字(a-z) / 数字(0-9) の文字パネルと
## 直接入力（LineEdit）を備え、決定時にNG判定（空白のみ・数字/記号のみ・NGWord.txt・
## システム設定NGワード・重複防止味方リスト）を行う。

signal name_confirmed(actor_id: String, new_name: String)
signal name_cancelled()

const MIN_NAME_LENGTH := 1
const MAX_NAME_LENGTH := 16
const NG_WORD_FILE_PATH := "res://resources/rtp/system/texts/NGWord.txt"

const MODE_HIRAGANA := 0
const MODE_KATAKANA := 1
const MODE_UPPER := 2
const MODE_LOWER := 3
const MODE_DIGITS := 4

const CHAR_MODES: Array[Dictionary] = [
	{ "id": MODE_HIRAGANA, "label": "ひらがな" },
	{ "id": MODE_KATAKANA, "label": "カタカナ" },
	{ "id": MODE_UPPER, "label": "英大 (A-Z)" },
	{ "id": MODE_LOWER, "label": "英小 (a-z)" },
	{ "id": MODE_DIGITS, "label": "数字 (0-9)" },
]

const HIRAGANA_CHARS: Array[String] = [
	"あ", "い", "う", "え", "お", "か", "き", "く", "け", "こ",
	"さ", "し", "す", "せ", "そ", "た", "ち", "つ", "て", "と",
	"な", "に", "ぬ", "ね", "の", "は", "ひ", "ふ", "へ", "ほ",
	"ま", "み", "む", "め", "も", "や", "ゆ", "よ", "わ", "を",
	"ら", "り", "る", "れ", "ろ", "ん", "ぁ", "ぃ", "ぅ", "ぇ",
	"ぉ", "っ", "ゃ", "ゅ", "ょ", "ゎ", "ゔ", "ー", "", "",
	"が", "ぎ", "ぐ", "げ", "ご", "ざ", "じ", "ず", "ぜ", "ぞ",
	"だ", "ぢ", "づ", "で", "ど", "ば", "び", "ぶ", "べ", "ぼ",
	"ぱ", "ぴ", "ぷ", "ぺ", "ぽ",
]

const KATAKANA_CHARS: Array[String] = [
	"ア", "イ", "ウ", "エ", "オ", "カ", "キ", "ク", "ケ", "コ",
	"サ", "シ", "ス", "セ", "ソ", "タ", "チ", "ツ", "テ", "ト",
	"ナ", "ニ", "ヌ", "ネ", "ノ", "ハ", "ヒ", "フ", "ヘ", "ホ",
	"マ", "ミ", "ム", "メ", "モ", "ヤ", "ユ", "ヨ", "ワ", "ヲ",
	"ラ", "リ", "ル", "レ", "ロ", "ン", "ァ", "ィ", "ゥ", "ェ",
	"ォ", "ッ", "ャ", "ュ", "ョ", "ヮ", "ヴ", "ー", "", "",
	"ガ", "ギ", "グ", "ゲ", "ゴ", "ザ", "ジ", "ズ", "ゼ", "ゾ",
	"ダ", "ヂ", "ヅ", "デ", "ド", "バ", "ビ", "ブ", "ベ", "ボ",
	"パ", "ピ", "プ", "ペ", "ポ",
]

const UPPER_CHARS: Array[String] = [
	"A", "B", "C", "D", "E", "F", "G", "H", "I", "J",
	"K", "L", "M", "N", "O", "P", "Q", "R", "S", "T",
	"U", "V", "W", "X", "Y", "Z",
]

const LOWER_CHARS: Array[String] = [
	"a", "b", "c", "d", "e", "f", "g", "h", "i", "j",
	"k", "l", "m", "n", "o", "p", "q", "r", "s", "t",
	"u", "v", "w", "x", "y", "z",
]

const DIGIT_CHARS: Array[String] = [
	"0", "1", "2", "3", "4", "5", "6", "7", "8", "9",
]

var _session: MapRuntimeSession = null
var _target_actor_id: String = ""
var _max_length: int = 8
var _allow_cancel: bool = true
var _ng_file_path: String = NG_WORD_FILE_PATH
var _current_mode: int = MODE_HIRAGANA
var _is_open: bool = false
var _last_input_was_pointer: bool = false
var _last_focused_control: Control = null
var _suppress_cursor_se_until_frame: int = -1

var _panel: PanelContainer = null
var _title_label: Label = null
var _target_label: Label = null
var _count_label: Label = null
var _error_label: Label = null
var _line_edit: LineEdit = null
var _mode_buttons: Array[Button] = []
var _grid_scroll: ScrollContainer = null
var _char_grid: GridContainer = null
var _char_buttons: Array[Button] = []
var _backspace_btn: Button = null
var _clear_btn: Button = null
var _cancel_btn: Button = null
var _confirm_btn: Button = null
var _cancel_hint_label: Label = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()
	var vp := get_viewport()
	if vp != null and not vp.gui_focus_changed.is_connected(_on_gui_focus_changed):
		vp.gui_focus_changed.connect(_on_gui_focus_changed)


func _exit_tree() -> void:
	var vp := get_viewport()
	if vp != null and vp.gui_focus_changed.is_connected(_on_gui_focus_changed):
		vp.gui_focus_changed.disconnect(_on_gui_focus_changed)


func _on_gui_focus_changed(control: Control) -> void:
	if not _is_open or not visible:
		return
	if control == null or (control != self and not is_ancestor_of(control)):
		return
	var prev := _last_focused_control
	_last_focused_control = control
	if prev == null or prev == control:
		return
	if _last_input_was_pointer:
		return
	if Engine.get_process_frames() <= _suppress_cursor_se_until_frame:
		return
	_play_system_se(AudioManager.SYSTEM_SE_KIND_CURSOR)


func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.0, 0.0, 0.0, 0.65)
	add_child(backdrop)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 160)
	margin.add_theme_constant_override("margin_right", 160)
	margin.add_theme_constant_override("margin_top", 44)
	margin.add_theme_constant_override("margin_bottom", 44)
	add_child(margin)

	_panel = PanelContainer.new()
	_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	WindowSkinHelper.apply_window_style(_panel, 16.0, 14.0, 16.0, 14.0)
	margin.add_child(_panel)

	var root_vb := VBoxContainer.new()
	root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_theme_constant_override("separation", 10)
	_panel.add_child(root_vb)

	# ヘッダー行
	var hdr_row := HBoxContainer.new()
	hdr_row.add_theme_constant_override("separation", 12)
	root_vb.add_child(hdr_row)

	_title_label = Label.new()
	_title_label.text = "名前入力"
	_title_label.add_theme_font_size_override("font_size", 22)
	_title_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.68))
	hdr_row.add_child(_title_label)

	_target_label = Label.new()
	_target_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_target_label.add_theme_font_size_override("font_size", 16)
	_target_label.add_theme_color_override("font_color", Color(0.82, 0.92, 1.0))
	hdr_row.add_child(_target_label)

	_count_label = Label.new()
	_count_label.add_theme_font_size_override("font_size", 16)
	_count_label.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0))
	hdr_row.add_child(_count_label)

	root_vb.add_child(HSeparator.new())

	# 入力欄行
	var input_row := HBoxContainer.new()
	input_row.add_theme_constant_override("separation", 8)
	root_vb.add_child(input_row)

	_line_edit = LineEdit.new()
	_line_edit.name = "NameInputLineEdit"
	_line_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_line_edit.custom_minimum_size = Vector2(0, 44)
	_line_edit.focus_mode = Control.FOCUS_CLICK
	_line_edit.placeholder_text = "名前を入力してください"
	_line_edit.add_theme_font_size_override("font_size", 20)
	_line_edit.set_meta(&"system_cursor_se", false)
	_line_edit.text_changed.connect(_on_line_edit_text_changed)
	_line_edit.text_submitted.connect(func(_t: String) -> void:
		confirm_input()
	)
	_line_edit.gui_input.connect(func(ev: InputEvent) -> void:
		if ev.is_action_pressed(&"ui_down", false):
			_focus_first_char_button()
			var vp := get_viewport()
			if vp != null:
				vp.set_input_as_handled()
	)
	input_row.add_child(_line_edit)

	_backspace_btn = Button.new()
	_backspace_btn.name = "NameInputBackspaceButton"
	_backspace_btn.text = "1文字消す"
	_backspace_btn.custom_minimum_size = Vector2(110, 44)
	_backspace_btn.set_meta(&"system_se_kind", "none")
	_backspace_btn.set_meta(&"system_cursor_se", false)
	WindowSkinHelper.apply_runtime_button_style(_backspace_btn, false, false, 8.0, 4.0, 8.0, 4.0)
	_backspace_btn.pressed.connect(_on_backspace_pressed)
	input_row.add_child(_backspace_btn)

	_clear_btn = Button.new()
	_clear_btn.name = "NameInputClearButton"
	_clear_btn.text = "全消去"
	_clear_btn.custom_minimum_size = Vector2(90, 44)
	_clear_btn.set_meta(&"system_se_kind", "none")
	_clear_btn.set_meta(&"system_cursor_se", false)
	WindowSkinHelper.apply_runtime_button_style(_clear_btn, false, false, 8.0, 4.0, 8.0, 4.0)
	_clear_btn.pressed.connect(_on_clear_pressed)
	input_row.add_child(_clear_btn)

	# エラー表示ラベル
	_error_label = Label.new()
	_error_label.name = "NameInputErrorLabel"
	_error_label.custom_minimum_size = Vector2(0, 22)
	_error_label.add_theme_font_size_override("font_size", 14)
	_error_label.add_theme_color_override("font_color", Color(1.0, 0.52, 0.48))
	_error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root_vb.add_child(_error_label)

	# 文字種切替タブ
	var mode_row := HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 6)
	root_vb.add_child(mode_row)

	_mode_buttons.clear()
	for entry: Dictionary in CHAR_MODES:
		var m_id := int(entry["id"])
		var btn := Button.new()
		btn.text = str(entry["label"])
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 36)
		btn.set_meta(&"system_se_kind", "none")
		btn.set_meta(&"system_cursor_se", false)
		btn.pressed.connect(func() -> void:
			_switch_mode(m_id, true)
		)
		mode_row.add_child(btn)
		_mode_buttons.append(btn)

	# 文字グリッド領域（スクロール対応）
	var grid_panel := PanelContainer.new()
	grid_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid_panel.clip_contents = true
	WindowSkinHelper.apply_window_style(grid_panel, 10.0, 10.0, 10.0, 10.0)
	root_vb.add_child(grid_panel)

	_grid_scroll = ScrollContainer.new()
	_grid_scroll.name = "NameInputCharScroll"
	_grid_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_grid_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_grid_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_grid_scroll.follow_focus = true
	grid_panel.add_child(_grid_scroll)

	_char_grid = GridContainer.new()
	_char_grid.columns = 10
	_char_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_char_grid.add_theme_constant_override("h_separation", 6)
	_char_grid.add_theme_constant_override("v_separation", 6)
	_grid_scroll.add_child(_char_grid)

	root_vb.add_child(HSeparator.new())

	# フッター行
	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	root_vb.add_child(btn_row)

	_cancel_hint_label = Label.new()
	_cancel_hint_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cancel_hint_label.add_theme_font_size_override("font_size", 13)
	_cancel_hint_label.modulate = Color(0.75, 0.85, 0.96)
	btn_row.add_child(_cancel_hint_label)

	_cancel_btn = Button.new()
	_cancel_btn.name = "NameInputCancelButton"
	_cancel_btn.text = "キャンセル"
	_cancel_btn.custom_minimum_size = Vector2(140, 42)
	_cancel_btn.set_meta(&"system_se_kind", "none")
	_cancel_btn.set_meta(&"system_cursor_se", false)
	WindowSkinHelper.apply_runtime_button_style(_cancel_btn, false, false, 10.0, 6.0, 10.0, 6.0)
	_cancel_btn.pressed.connect(cancel_input)
	btn_row.add_child(_cancel_btn)

	_confirm_btn = Button.new()
	_confirm_btn.name = "NameInputConfirmButton"
	_confirm_btn.text = "決定"
	_confirm_btn.custom_minimum_size = Vector2(160, 42)
	_confirm_btn.set_meta(&"system_se_kind", "none")
	_confirm_btn.set_meta(&"system_cursor_se", false)
	WindowSkinHelper.apply_runtime_button_style(_confirm_btn, true, false, 10.0, 6.0, 10.0, 6.0)
	_confirm_btn.pressed.connect(confirm_input)
	btn_row.add_child(_confirm_btn)

	_switch_mode(MODE_HIRAGANA, false)


func open_for_actor(
		session: MapRuntimeSession,
		actor_id: String,
		max_length: int = 8,
		use_initial_name: bool = true,
		allow_cancel: bool = true,
		ng_file_path: String = NG_WORD_FILE_PATH) -> void:
	_session = session
	_target_actor_id = actor_id.strip_edges()
	_max_length = clampi(max_length, MIN_NAME_LENGTH, MAX_NAME_LENGTH)
	_allow_cancel = allow_cancel
	_ng_file_path = ng_file_path
	_is_open = true

	var cur_name := ""
	if _session != null and not _target_actor_id.is_empty():
		cur_name = _session.get_actor_current_name(_target_actor_id)

	var init_text := ""
	if use_initial_name and not cur_name.is_empty():
		init_text = cur_name.substr(0, _max_length)

	if _target_label != null:
		_target_label.text = ("対象: %s" % cur_name) if not cur_name.is_empty() else "対象: (未指定)"
	if _line_edit != null:
		_line_edit.max_length = _max_length
		_line_edit.text = init_text
		_line_edit.caret_column = init_text.length()
	if _error_label != null:
		_error_label.text = ""
	if _cancel_btn != null:
		_cancel_btn.modulate = Color(1.0, 1.0, 1.0, 1.0) if _allow_cancel else Color(0.68, 0.68, 0.72, 0.85)
	if _cancel_hint_label != null:
		_cancel_hint_label.text = "キャンセル可（Esc / キャンセルボタンで閉じる）" if _allow_cancel else "※キャンセル不可（有効な名前を入力して決定してください）"

	_update_count_label()
	_last_focused_control = null
	_last_input_was_pointer = false
	_suppress_cursor_se_until_frame = Engine.get_process_frames() + 1
	_switch_mode(MODE_HIRAGANA, false)
	visible = true
	if _grid_scroll != null:
		_grid_scroll.scroll_vertical = 0
	# 画面オープン時の初期フォーカスは文字パネル先頭（「あ」）へ配置し、方向キーですぐ選択できるようにする
	_focus_first_char_button()


func is_open() -> bool:
	return _is_open and visible


func set_input_text(text: String) -> void:
	if _line_edit == null:
		return
	var trimmed := text.substr(0, _max_length) if text.length() > _max_length else text
	_line_edit.text = trimmed
	_line_edit.caret_column = trimmed.length()
	if _error_label != null:
		_error_label.text = ""
	_update_count_label()


func get_input_text() -> String:
	return _line_edit.text if _line_edit != null else ""


func get_error_message() -> String:
	return _error_label.text if _error_label != null else ""


func _switch_mode(mode_id: int, play_se: bool = true) -> void:
	_current_mode = mode_id
	if play_se:
		_suppress_cursor_se_until_frame = Engine.get_process_frames() + 1
		_play_system_se(AudioManager.SYSTEM_SE_KIND_OK)
	var active_mode_btn: Button = null
	for i in range(_mode_buttons.size()):
		var btn := _mode_buttons[i]
		var active := (int(CHAR_MODES[i]["id"]) == _current_mode)
		if active:
			active_mode_btn = btn
		WindowSkinHelper.apply_runtime_button_style(btn, active, false, 6.0, 4.0, 6.0, 4.0)

	if _char_grid == null:
		return
	for child in _char_grid.get_children():
		_char_grid.remove_child(child)
		child.queue_free()
	_char_buttons.clear()

	var chars: Array[String] = _get_chars_for_mode(_current_mode)
	var cols := maxi(1, _char_grid.columns)
	var grid_rows: Array = [] # Array[Array[Button]] (null は空セル)
	for i in range(chars.size()):
		var r := int(i / cols)
		var c := i % cols
		while grid_rows.size() <= r:
			var empty_row: Array = []
			empty_row.resize(cols)
			grid_rows.append(empty_row)
		var ch: String = chars[i]
		if ch.is_empty():
			var spacer := Control.new()
			spacer.custom_minimum_size = Vector2(44, 42)
			spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_char_grid.add_child(spacer)
			grid_rows[r][c] = null
			continue
		var cbtn := Button.new()
		cbtn.text = ch
		cbtn.custom_minimum_size = Vector2(44, 42)
		cbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cbtn.focus_mode = Control.FOCUS_ALL
		cbtn.add_theme_font_size_override("font_size", 18)
		cbtn.set_meta(&"system_se_kind", "none")
		cbtn.set_meta(&"system_cursor_se", false)
		WindowSkinHelper.apply_runtime_button_style(cbtn, false, false, 4.0, 4.0, 4.0, 4.0)
		var captured := ch
		cbtn.pressed.connect(func() -> void:
			_append_character(captured)
		)
		var is_top_row := (r == 0)
		cbtn.focus_entered.connect(_on_char_button_focus_entered.bind(cbtn, is_top_row))
		_char_grid.add_child(cbtn)
		_char_buttons.append(cbtn)
		grid_rows[r][c] = cbtn

	if _grid_scroll != null:
		_grid_scroll.scroll_vertical = 0
	_wire_focus_neighbors(grid_rows, cols)

	if play_se and active_mode_btn != null and active_mode_btn.is_inside_tree():
		active_mode_btn.grab_focus()
		_last_focused_control = active_mode_btn


func _on_char_button_focus_entered(cbtn: Button, is_top_row: bool) -> void:
	if _grid_scroll == null or not is_instance_valid(_grid_scroll):
		return
	if cbtn == null or not is_instance_valid(cbtn) or not cbtn.is_inside_tree():
		return
	if is_top_row:
		_grid_scroll.scroll_vertical = 0
		return
	var scroll_rect := _grid_scroll.get_global_rect()
	var btn_rect := cbtn.get_global_rect()
	if scroll_rect.size.y <= 0.0 or btn_rect.size.y <= 0.0:
		return
	var pad := 8.0
	if btn_rect.position.y < scroll_rect.position.y + pad:
		_grid_scroll.scroll_vertical = maxi(0, _grid_scroll.scroll_vertical - int(ceil(scroll_rect.position.y + pad - btn_rect.position.y)))
	elif btn_rect.end.y > scroll_rect.end.y - pad:
		_grid_scroll.scroll_vertical += int(ceil(btn_rect.end.y - (scroll_rect.end.y - pad)))


func _focus_first_char_button() -> void:
	if not _char_buttons.is_empty():
		var first_btn := _char_buttons[0]
		if first_btn != null and is_instance_valid(first_btn) and first_btn.is_inside_tree():
			first_btn.grab_focus()
			_last_focused_control = first_btn
			return
	if not _mode_buttons.is_empty() and _mode_buttons[0].is_inside_tree():
		_mode_buttons[0].grab_focus()
		_last_focused_control = _mode_buttons[0]


static func _find_nearest_button_in_row(row_arr: Array, col: int) -> Button:
	if col >= 0 and col < row_arr.size() and row_arr[col] is Button:
		return row_arr[col] as Button
	for offset in range(1, row_arr.size()):
		if col - offset >= 0 and row_arr[col - offset] is Button:
			return row_arr[col - offset] as Button
		if col + offset < row_arr.size() and row_arr[col + offset] is Button:
			return row_arr[col + offset] as Button
	return null


func _wire_focus_neighbors(grid_rows: Array, cols: int) -> void:
	var row_count := grid_rows.size()
	var first_char: Button = _char_buttons[0] if not _char_buttons.is_empty() else null

	# 1. 上部補助ボタン行（1文字消す / 全消去）
	var top_mode_first: Button = _mode_buttons[0] if not _mode_buttons.is_empty() else first_char
	var top_mode_last: Button = _mode_buttons[_mode_buttons.size() - 1] if not _mode_buttons.is_empty() else first_char
	if _backspace_btn != null and _clear_btn != null:
		_backspace_btn.focus_neighbor_top = _backspace_btn.get_path_to(_backspace_btn)
		_backspace_btn.focus_neighbor_left = _backspace_btn.get_path_to(_backspace_btn)
		_backspace_btn.focus_neighbor_right = _backspace_btn.get_path_to(_clear_btn)
		if top_mode_last != null:
			_backspace_btn.focus_neighbor_bottom = _backspace_btn.get_path_to(top_mode_last)
		_clear_btn.focus_neighbor_top = _clear_btn.get_path_to(_clear_btn)
		_clear_btn.focus_neighbor_left = _clear_btn.get_path_to(_backspace_btn)
		_clear_btn.focus_neighbor_right = _clear_btn.get_path_to(_clear_btn)
		if top_mode_last != null:
			_clear_btn.focus_neighbor_bottom = _clear_btn.get_path_to(top_mode_last)

	# 2. 文字種切替タブ行
	for i in range(_mode_buttons.size()):
		var mb := _mode_buttons[i]
		mb.focus_neighbor_left = mb.get_path_to(_mode_buttons[i - 1]) if i > 0 else mb.get_path_to(mb)
		mb.focus_neighbor_right = mb.get_path_to(_mode_buttons[i + 1]) if i + 1 < _mode_buttons.size() else mb.get_path_to(mb)
		if _backspace_btn != null and _clear_btn != null:
			var up_t := _clear_btn if i >= _mode_buttons.size() - 1 else _backspace_btn
			mb.focus_neighbor_top = mb.get_path_to(up_t)
		else:
			mb.focus_neighbor_top = mb.get_path_to(mb)
		if row_count > 0:
			var target_col := clampi(int(round(float(i) * float(cols - 1) / float(maxi(1, _mode_buttons.size() - 1)))), 0, cols - 1)
			var down_btn := _find_nearest_button_in_row(grid_rows[0], target_col)
			if down_btn != null:
				mb.focus_neighbor_bottom = mb.get_path_to(down_btn)
		elif _confirm_btn != null:
			mb.focus_neighbor_bottom = mb.get_path_to(_confirm_btn)

	# 3. 文字グリッド各セル
	for r in range(row_count):
		var cur_row: Array = grid_rows[r]
		for c in range(cols):
			if not (cur_row[c] is Button):
				continue
			var btn := cur_row[c] as Button
			# 左
			var left_btn: Button = null
			for lc in range(c - 1, -1, -1):
				if cur_row[lc] is Button:
					left_btn = cur_row[lc] as Button
					break
			btn.focus_neighbor_left = btn.get_path_to(left_btn) if left_btn != null else btn.get_path_to(btn)
			# 右
			var right_btn: Button = null
			for rc in range(c + 1, cols):
				if cur_row[rc] is Button:
					right_btn = cur_row[rc] as Button
					break
			btn.focus_neighbor_right = btn.get_path_to(right_btn) if right_btn != null else btn.get_path_to(btn)
			# 上
			var up_btn: Button = null
			for ur in range(r - 1, -1, -1):
				up_btn = _find_nearest_button_in_row(grid_rows[ur], c)
				if up_btn != null:
					break
			if up_btn != null:
				btn.focus_neighbor_top = btn.get_path_to(up_btn)
			elif not _mode_buttons.is_empty():
				var m_idx := clampi(int(round(float(c) * float(_mode_buttons.size() - 1) / float(maxi(1, cols - 1)))), 0, _mode_buttons.size() - 1)
				btn.focus_neighbor_top = btn.get_path_to(_mode_buttons[m_idx])
			else:
				btn.focus_neighbor_top = btn.get_path_to(btn)
			# 下
			var down_btn: Button = null
			for dr in range(r + 1, row_count):
				down_btn = _find_nearest_button_in_row(grid_rows[dr], c)
				if down_btn != null:
					break
			if down_btn != null:
				btn.focus_neighbor_bottom = btn.get_path_to(down_btn)
			else:
				var footer_t := _cancel_btn if (c < cols / 2 and _cancel_btn != null) else _confirm_btn
				if footer_t != null:
					btn.focus_neighbor_bottom = btn.get_path_to(footer_t)

	# 4. フッター行（キャンセル / 決定）
	var last_row_btn: Button = _char_buttons[_char_buttons.size() - 1] if not _char_buttons.is_empty() else top_mode_first
	if _cancel_btn != null and _confirm_btn != null:
		_cancel_btn.focus_neighbor_left = _cancel_btn.get_path_to(_cancel_btn)
		_cancel_btn.focus_neighbor_right = _cancel_btn.get_path_to(_confirm_btn)
		_cancel_btn.focus_neighbor_bottom = _cancel_btn.get_path_to(_cancel_btn)
		_confirm_btn.focus_neighbor_left = _confirm_btn.get_path_to(_cancel_btn)
		_confirm_btn.focus_neighbor_right = _confirm_btn.get_path_to(_confirm_btn)
		_confirm_btn.focus_neighbor_bottom = _confirm_btn.get_path_to(_confirm_btn)
		if row_count > 0:
			var up_cancel := _find_nearest_button_in_row(grid_rows[row_count - 1], 0)
			var up_confirm := _find_nearest_button_in_row(grid_rows[row_count - 1], cols - 1)
			_cancel_btn.focus_neighbor_top = _cancel_btn.get_path_to(up_cancel if up_cancel != null else last_row_btn)
			_confirm_btn.focus_neighbor_top = _confirm_btn.get_path_to(up_confirm if up_confirm != null else last_row_btn)
		elif last_row_btn != null:
			_cancel_btn.focus_neighbor_top = _cancel_btn.get_path_to(last_row_btn)
			_confirm_btn.focus_neighbor_top = _confirm_btn.get_path_to(last_row_btn)


static func _get_chars_for_mode(mode_id: int) -> Array[String]:
	match mode_id:
		MODE_KATAKANA:
			return KATAKANA_CHARS
		MODE_UPPER:
			return UPPER_CHARS
		MODE_LOWER:
			return LOWER_CHARS
		MODE_DIGITS:
			return DIGIT_CHARS
		_:
			return HIRAGANA_CHARS


func _append_character(ch: String) -> void:
	if _line_edit == null:
		return
	var cur := _line_edit.text
	if cur.length() >= _max_length:
		_play_system_se(AudioManager.SYSTEM_SE_KIND_BUZZER)
		if _error_label != null:
			_error_label.text = "これ以上入力できません（最大 %d 文字）。" % _max_length
		return
	_line_edit.text = cur + ch
	_line_edit.caret_column = _line_edit.text.length()
	if _error_label != null:
		_error_label.text = ""
	_suppress_cursor_se_until_frame = Engine.get_process_frames() + 1
	_play_system_se(AudioManager.SYSTEM_SE_KIND_OK)
	_update_count_label()


func _on_backspace_pressed() -> void:
	if _line_edit == null:
		return
	var cur := _line_edit.text
	if cur.is_empty():
		_play_system_se(AudioManager.SYSTEM_SE_KIND_BUZZER)
		return
	_line_edit.text = cur.substr(0, cur.length() - 1)
	_line_edit.caret_column = _line_edit.text.length()
	if _error_label != null:
		_error_label.text = ""
	_play_system_se(AudioManager.SYSTEM_SE_KIND_CANCEL)
	_update_count_label()


func _on_clear_pressed() -> void:
	if _line_edit == null:
		return
	if _line_edit.text.is_empty():
		return
	_line_edit.text = ""
	_line_edit.caret_column = 0
	if _error_label != null:
		_error_label.text = ""
	_play_system_se(AudioManager.SYSTEM_SE_KIND_CANCEL)
	_update_count_label()


func _on_line_edit_text_changed(_new_text: String) -> void:
	if _error_label != null:
		_error_label.text = ""
	_update_count_label()


func _update_count_label() -> void:
	if _count_label == null:
		return
	var cur_len := _line_edit.text.length() if _line_edit != null else 0
	_count_label.text = "%d / %d 文字" % [cur_len, _max_length]


func confirm_input() -> bool:
	if not _is_open:
		return false
	var candidate := _line_edit.text if _line_edit != null else ""
	if candidate.length() > _max_length:
		candidate = candidate.substr(0, _max_length)
	var check := validate_name(candidate, _session, _target_actor_id, _ng_file_path)
	if not bool(check.get("ok", false)):
		_play_system_se(AudioManager.SYSTEM_SE_KIND_BUZZER)
		if _error_label != null:
			_error_label.text = str(check.get("message", "その名前は使用できません。"))
		return false

	if _session != null and not _target_actor_id.is_empty():
		_session.set_actor_current_name(_target_actor_id, candidate)

	_is_open = false
	visible = false
	_play_system_se(AudioManager.SYSTEM_SE_KIND_OK)
	name_confirmed.emit(_target_actor_id, candidate)
	return true


func cancel_input() -> bool:
	if not _is_open:
		return false
	if not _allow_cancel:
		_play_system_se(AudioManager.SYSTEM_SE_KIND_BUZZER)
		if _error_label != null:
			_error_label.text = "キャンセルできません。名前を決定してください。"
		return false

	_is_open = false
	visible = false
	_play_system_se(AudioManager.SYSTEM_SE_KIND_CANCEL)
	name_cancelled.emit()
	return true


func _input(event: InputEvent) -> void:
	if not _is_open or not visible:
		return
	if event is InputEventMouseButton or event is InputEventMouseMotion or event is InputEventScreenTouch or event is InputEventScreenDrag:
		_last_input_was_pointer = true
	elif event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion:
		var is_press := true
		if event is InputEventKey and not (event as InputEventKey).pressed:
			is_press = false
		elif event is InputEventJoypadButton and not (event as InputEventJoypadButton).pressed:
			is_press = false
		if is_press:
			_last_input_was_pointer = false
			if event.is_action_pressed(&"ui_accept", false) or event.is_action_pressed(&"ui_cancel", false):
				_suppress_cursor_se_until_frame = Engine.get_process_frames() + 1
			elif event.is_action_pressed(&"ui_up", true) or event.is_action_pressed(&"ui_down", true) or event.is_action_pressed(&"ui_left", true) or event.is_action_pressed(&"ui_right", true):
				_suppress_cursor_se_until_frame = -1
	if GameOptionsManager.is_cancel_pressed_event(event, false):
		cancel_input()
		var vp := get_viewport()
		if vp != null:
			vp.set_input_as_handled()


func _play_system_se(kind: String) -> void:
	var sys_db: GameSystemDatabase = _session.system_db if (_session != null and _session.system_db != null) else null
	var se_db: AudioDatabase = _session.se_db if (_session != null and _session.se_db != null) else null
	match kind:
		AudioManager.SYSTEM_SE_KIND_CURSOR:
			AudioManager.play_system_cursor(sys_db, se_db)
		AudioManager.SYSTEM_SE_KIND_OK:
			AudioManager.play_system_ok(sys_db, se_db)
		AudioManager.SYSTEM_SE_KIND_CANCEL:
			AudioManager.play_system_cancel(sys_db, se_db)
		AudioManager.SYSTEM_SE_KIND_BUZZER:
			AudioManager.play_system_buzzer(sys_db, se_db)


# ============================================================================
# バリデーション（UI非依存・単体テスト共用）
# ============================================================================

static func load_ng_words_from_file(path: String = NG_WORD_FILE_PATH) -> PackedStringArray:
	var result := PackedStringArray()
	if path.strip_edges().is_empty() or not FileAccess.file_exists(path):
		return result
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return result
	var raw := f.get_as_text()
	f.close()
	# 先頭UTF-8 BOM除去
	if raw.begins_with("\uFEFF"):
		raw = raw.substr(1)
	raw = raw.replace("\r\n", "\n").replace("\r", "\n")
	for line: String in raw.split("\n"):
		var cleaned := line.strip_edges()
		if not cleaned.is_empty():
			result.push_back(cleaned)
	return result


static func is_whitespace_code(code: int) -> bool:
	return (
		code == 0x20
		or code == 0x09
		or code == 0x0A
		or code == 0x0B
		or code == 0x0C
		or code == 0x0D
		or code == 0x00A0
		or code == 0x3000
	)


static func is_letter_code(code: int) -> bool:
	# ひらがな（ぁ〜ゖ、ゝゞ）
	if (code >= 0x3041 and code <= 0x3096) or code == 0x309D or code == 0x309E:
		return true
	# カタカナ（ァ〜ヺ、ヽヾ）
	if (code >= 0x30A1 and code <= 0x30FA) or code == 0x30FD or code == 0x30FE:
		return true
	# 英字（半角 A-Z / a-z、全角 Ａ-Ｚ / ａ-ｚ）
	if (code >= 0x41 and code <= 0x5A) or (code >= 0x61 and code <= 0x7A):
		return true
	if (code >= 0xFF21 and code <= 0xFF3A) or (code >= 0xFF41 and code <= 0xFF5A):
		return true
	# 漢字（既存DBの初期キャラ名互換用）
	if (code >= 0x4E00 and code <= 0x9FFF) or (code >= 0x3400 and code <= 0x4DBF) or code == 0x3005:
		return true
	return false


static func is_blank_or_whitespace_only(text: String) -> bool:
	if text.is_empty():
		return true
	for i in range(text.length()):
		if not is_whitespace_code(text.unicode_at(i)):
			return false
	return true


## 空白以外の文字が数字・記号のみで構成されている（文字種を1文字も含まない）か判定する
static func is_only_digits_or_symbols(text: String) -> bool:
	var has_non_space := false
	for i in range(text.length()):
		var code := text.unicode_at(i)
		if is_whitespace_code(code):
			continue
		has_non_space = true
		if is_letter_code(code):
			return false
	return has_non_space


## NGワード比較用の正規化：カタカナ→ひらがな統一、英大文字→小文字統一
static func normalize_for_ng_check(text: String) -> String:
	var out := ""
	for i in range(text.length()):
		var code := text.unicode_at(i)
		# カタカナ (ァ〜ヶ: U+30A1..U+30F6) / 繰返し (ヽヾ: U+30FD..U+30FE) -> ひらがなへ統一
		if (code >= 0x30A1 and code <= 0x30F6) or code == 0x30FD or code == 0x30FE:
			code -= 0x60
		# ASCII 大文字 (A..Z) -> 小文字 (a..z)
		elif code >= 0x41 and code <= 0x5A:
			code += 0x20
		# 全角大文字 (Ａ..Ｚ) -> 全角小文字 (ａ..ｚ)
		elif code >= 0xFF21 and code <= 0xFF3A:
			code += 0x20
		out += String.chr(code)
	return out


## 決定時のバリデーション（仕様2の1〜5をすべて検査）
static func validate_name(
		candidate: String,
		session: MapRuntimeSession,
		target_actor_id: String = "",
		ng_file_path: String = NG_WORD_FILE_PATH) -> Dictionary:
	# 1) 空文字、または空白のみ
	if is_blank_or_whitespace_only(candidate):
		return {
			"ok": false,
			"reason": "empty",
			"message": "名前を入力してください（空白のみは使用できません）。",
		}

	# 2) 数字のみ、または記号のみ（数字と記号の組み合わせのみを含む）
	if is_only_digits_or_symbols(candidate):
		return {
			"ok": false,
			"reason": "digits_or_symbols_only",
			"message": "数字や記号のみの名前は使用できません。",
		}

	var norm_candidate := normalize_for_ng_check(candidate)

	# 3) NGワードファイル (NGWord.txt) と完全一致（かな/カナ・大文字/小文字を区別しない）
	var file_ng_words := load_ng_words_from_file(ng_file_path)
	for raw_fng: String in file_ng_words:
		if norm_candidate == normalize_for_ng_check(raw_fng):
			return {
				"ok": false,
				"reason": "ng_word_file",
				"message": "この名前は使用できません（禁止ワード）。",
			}

	# 4) システム設定の「名前入力NGワード」と完全一致（かな/カナ・大文字/小文字を区別しない）
	var sys_db: GameSystemDatabase = session.system_db if session != null else null
	if sys_db != null:
		for raw_ng: String in sys_db.name_input_ng_words:
			var cleaned_ng := raw_ng.strip_edges()
			if not cleaned_ng.is_empty() and norm_candidate == normalize_for_ng_check(cleaned_ng):
				return {
					"ok": false,
					"reason": "ng_word_system",
					"message": "この名前は使用できません（NGワード）。",
				}

	# 5) システム設定の「名前入力重複防止味方リスト」の味方の現在名と完全一致
	#    ※入力対象キャラクター自身の現在の名前と同一の場合は重複とみなさず許可する
	if session != null and sys_db != null:
		var clean_target := target_actor_id.strip_edges()
		var target_current_name := session.get_actor_current_name(clean_target) if not clean_target.is_empty() else ""
		if candidate != target_current_name:
			for raw_ally_id: String in sys_db.name_input_unique_ally_ids:
				var ally_id := raw_ally_id.strip_edges()
				if ally_id.is_empty():
					continue
				if not clean_target.is_empty() and ally_id == clean_target:
					continue
				var other_name := session.get_actor_current_name(ally_id)
				if not other_name.is_empty() and candidate == other_name:
					return {
						"ok": false,
						"reason": "duplicate_ally_name",
						"message": "この名前は他の味方キャラクターと重複しています。",
					}

	return { "ok": true, "reason": "", "message": "" }
