extends Control

## バトラー・スキル・装備・装備スロット・状態異常・汎用条件・汎用タグ判定・属性・システムの9データベースをGUIで編集・保存するゲーム内データベースエディター。

const TITLE_SCENE_PATH := "res://editor/scenes/title_scene.tscn"
const BATTLE_SCENE_PATH := "res://core/scenes/battle/battle_test_scene.tscn"
const _ScreenTransitionHelper := preload("res://core/scripts/common/screen_transition_helper.gd")
const _DisplayWindowHelper := preload("res://core/scripts/common/display_window_helper.gd")
const _EditorUiThemeHelper := preload("res://editor/scripts/editor_ui_theme_helper.gd")
const _EditorTouchAndKeyboardHelper := preload("res://editor/scripts/editor_touch_and_keyboard_helper.gd")

const BATTLER_DB_PATH := "res://resources/defaultgame/data/database/battler_database.tres"
const SKILL_DB_PATH := "res://resources/defaultgame/data/database/skill_database.tres"
const EQUIPMENT_DB_PATH := "res://resources/defaultgame/data/database/equipment_database.tres"
const EQUIPMENT_SLOT_DB_PATH := "res://resources/defaultgame/data/database/equipment_slot_database.tres"
const STATUS_DB_PATH := "res://resources/defaultgame/data/database/status_effect_database.tres"
const CONDITION_DB_PATH := "res://resources/defaultgame/data/database/condition_database.tres"
const TAG_CONDITION_DB_PATH := "res://resources/defaultgame/data/database/tag_condition_database.tres"
const ELEMENT_DB_PATH := "res://resources/defaultgame/data/database/element_database.tres"
const SYSTEM_DB_PATH := "res://resources/defaultgame/data/database/game_system_database.tres"

const EQUIPMENT_CATEGORY_OPTIONS := [
	{ "id": 0, "label": "武器 (Weapon)" },
	{ "id": 1, "label": "防具 (Armor)" },
]

const STAT_REFERENCE_OPTIONS := [
	{ "id": 1, "label": "攻撃力 (Attack)" },
	{ "id": 2, "label": "防御力 (Defense)" },
	{ "id": 3, "label": "魔法力 (MagicAttack)" },
	{ "id": 4, "label": "抵抗力 (MagicDefense)" },
	{ "id": 5, "label": "敏捷性 (Agility)" },
	{ "id": 6, "label": "カスタム1 (Custom1)" },
	{ "id": 7, "label": "カスタム2 (Custom2)" },
	{ "id": 8, "label": "カスタム3 (Custom3)" },
	{ "id": 9, "label": "カスタム4 (Custom4)" },
	{ "id": 10, "label": "カスタム5 (Custom5)" },
]

const COMPARE_MODE_5_OPTIONS := [
	{ "id": 0, "label": "指定なし (None)" },
	{ "id": 1, "label": "指定値以上 (>=)" },
	{ "id": 2, "label": "指定値以下 (<=)" },
	{ "id": 3, "label": "指定値と同じ (==)" },
	{ "id": 4, "label": "指定値の倍数 (% == 0)" },
]

const COMPARE_MODE_4_OPTIONS := [
	{ "id": 0, "label": "指定なし (None)" },
	{ "id": 1, "label": "指定値以上 (>=)" },
	{ "id": 2, "label": "指定値以下 (<=)" },
	{ "id": 3, "label": "指定値と同じ (==)" },
]

const INSTANT_DEATH_OPTIONS := [
	{ "id": 0, "label": "即死でない" },
	{ "id": 1, "label": "全滅状態（全員戦闘不能/全滅状態で全滅）" },
	{ "id": 2, "label": "なったらHPを0にして戦闘不能にする" },
]

const ACTION_RESTRICTION_OPTIONS := [
	{ "id": 0, "label": "なし" },
	{ "id": 1, "label": "敵を攻撃" },
	{ "id": 2, "label": "敵味方を攻撃" },
	{ "id": 3, "label": "味方を攻撃" },
	{ "id": 4, "label": "自分を攻撃" },
	{ "id": 5, "label": "行動不能" },
]

const STATUS_DURATION_CALC_MODE_OPTIONS := [
	{ "id": 0, "label": "上書き（既存ターンを上書き）" },
	{ "id": 1, "label": "加算（既存ターンに加算・上限クランプ）" },
]

const DEP_STAT_SOURCE_OPTIONS := [
	{ "id": 0, "label": "なし（無効）" },
	{ "id": 1, "label": "最大HP" },
	{ "id": 2, "label": "最大MP" },
	{ "id": 3, "label": "攻撃力" },
	{ "id": 4, "label": "防御力" },
	{ "id": 5, "label": "魔法力" },
	{ "id": 6, "label": "抵抗力" },
	{ "id": 7, "label": "敏捷性" },
	{ "id": 8, "label": "カスタム1" },
	{ "id": 9, "label": "カスタム2" },
	{ "id": 10, "label": "カスタム3" },
	{ "id": 11, "label": "カスタム4" },
	{ "id": 12, "label": "カスタム5" },
]

const DEP_STAT_TARGET_OPTIONS := [
	{ "id": 0, "label": "なし（無効）" },
	{ "id": 1, "label": "最大HP" },
	{ "id": 2, "label": "最大MP" },
	{ "id": 3, "label": "攻撃力" },
	{ "id": 4, "label": "防御力" },
	{ "id": 5, "label": "魔法力" },
	{ "id": 6, "label": "抵抗力" },
	{ "id": 7, "label": "敏捷性" },
	{ "id": 8, "label": "カスタム1" },
	{ "id": 9, "label": "カスタム2" },
	{ "id": 10, "label": "カスタム3" },
	{ "id": 11, "label": "カスタム4" },
	{ "id": 12, "label": "カスタム5" },
	{ "id": 13, "label": "HP自動回復（固定値）" },
	{ "id": 14, "label": "MP自動回復（固定値）" },
]

const TAG_DEFAULT_VAL_OPTIONS := [
	{ "id": 0, "label": "0（タグ無しは失敗）" },
	{ "id": 1, "label": "1（タグ無しは成功）" },
]

const BATTLE_MODE_OPTIONS := [
	{ "id": 0, "label": "コマンド式ターン制 (TurnBased)" },
	{ "id": 1, "label": "ゲージ式ATB制 (ATB / 入力中ゲージ停止)" },
]

const ACTION_TYPE_OPTIONS := [
	{ "id": 0, "label": "通常物理攻撃 (Attack)" },
	{ "id": 1, "label": "物理スキル (PhysicalSkill)" },
	{ "id": 2, "label": "魔法スキル (MagicSkill)" },
	{ "id": 3, "label": "回復 (Heal)" },
	{ "id": 4, "label": "防御 (Guard)" },
	{ "id": 5, "label": "待機 (Wait)" },
	{ "id": 6, "label": "状態異常・バフ専用 (BuffDebuff)" },
	{ "id": 7, "label": "アイテム (Item)" },
	{ "id": 8, "label": "パッシブ (Passive / 常時発動・使用不可)" },
]

const STATUS_END_TIMING_OPTIONS := [
	{ "id": 0, "label": "ターン開始時" },
	{ "id": 1, "label": "自分の行動の直前（複数回行動は1回目のみ）" },
	{ "id": 2, "label": "自分の行動が終わった時（複数回行動の全終了後）" },
	{ "id": 3, "label": "ターン終了時（生存・戦闘不能問わず）" },
]

const ITEM_TRANSFORM_MODE_OPTIONS := [
	{ "id": 0, "label": "なし（消費しない・繰り返し使用可能）" },
	{ "id": 1, "label": "スキル（アイテムカテゴリのみ）へ変化" },
	{ "id": 2, "label": "装備へ変化" },
	{ "id": 3, "label": "消滅（1個消費・変化なし）" },
]

const STAT_GROWTH_TARGET_OPTIONS := [
	{ "id": 1, "label": "最大HP" },
	{ "id": 2, "label": "最大MP" },
	{ "id": 3, "label": "攻撃力" },
	{ "id": 4, "label": "防御力" },
	{ "id": 5, "label": "魔法力" },
	{ "id": 6, "label": "抵抗力" },
	{ "id": 7, "label": "敏捷性" },
	{ "id": 8, "label": "カスタム1" },
	{ "id": 9, "label": "カスタム2" },
	{ "id": 10, "label": "カスタム3" },
	{ "id": 11, "label": "カスタム4" },
	{ "id": 12, "label": "カスタム5" },
]

const DAMAGE_TYPE_OPTIONS := [
	{ "id": 0, "label": "その他 (Other)" },
	{ "id": 1, "label": "物理 (Physical)" },
	{ "id": 2, "label": "魔法 (Magic)" },
]

const JAMMER_TRIGGER_OPTIONS := [
	{ "id": 0, "label": "味方が攻撃時発動スキル（対象：味方が攻撃した敵）" },
	{ "id": 1, "label": "敵が攻撃時発動スキル（対象：攻撃した敵・割り込み可）" },
	{ "id": 2, "label": "味方が回復時発動スキル（対象：回復された味方）" },
	{ "id": 3, "label": "敵が回復時発動スキル（対象：回復された敵）" },
	{ "id": 4, "label": "敵が強化時発動スキル（対象：強化された敵）" },
	{ "id": 5, "label": "敵が弱体時発動スキル（対象：弱体された味方）" },
	{ "id": 6, "label": "敵がアイテム使用時発動スキル（対象：使用した敵・割り込み可）" },
	{ "id": 7, "label": "戦闘開始時発動ジャマー（対象：DB設定準拠）" },
	{ "id": 8, "label": "ターン開始時発動ジャマー（対象：DB設定準拠）" },
	{ "id": 9, "label": "ターン終了時発動ジャマー（対象：DB設定準拠）" },
	{ "id": 10, "label": "自分被ダメージ時発動ジャマー（対象：攻撃した敵／対味方無効）" },
	{ "id": 11, "label": "自分回避時発動ジャマー（対象：攻撃した敵／対味方無効）" },
	{ "id": 12, "label": "自分ガード時発動ジャマー（対象：攻撃した敵／対味方無効）" },
	{ "id": 13, "label": "自分与ダメージ時発動ジャマー（対象：攻撃した敵／対味方無効）" },
	{ "id": 14, "label": "自分与クリティカル時発動ジャマー（対象：攻撃した敵／対味方無効）" },
	{ "id": 15, "label": "自身戦闘不能時（対象：とどめをさした敵／対味方無効）" },
	{ "id": 16, "label": "味方戦闘不能時（対象：とどめをさした敵／対味方無効）" },
	{ "id": 17, "label": "敵戦闘不能時（味方による撃破のみ・対象：DB設定準拠）" },
]

const JAMMER_ELEMENT_FILTER_OPTIONS := [
	{ "id": 0, "label": "条件なし" },
	{ "id": 1, "label": "物理攻撃すべて" },
	{ "id": 2, "label": "魔法攻撃すべて" },
	{ "id": 3, "label": "属性DBの特定属性" },
]

const JAMMER_STAT_SOURCE_OPTIONS := [
	{ "id": 0, "label": "発動者（ジャマー保持者）" },
	{ "id": 1, "label": "対象者（トリガーを引いた側／元の対象）" },
]

const EXTRA_SKILL_TYPE_OPTIONS := [
	{ "id": 0, "label": "なし (None)" },
	{ "id": 1, "label": "スキル種別1 (SkillType1)" },
	{ "id": 2, "label": "スキル種別2 (SkillType2)" },
	{ "id": 3, "label": "スキル種別3 (SkillType3)" },
]

const DAMAGE_RATE_OVERRIDE_OPTIONS := [
	{ "id": 0, "label": "上書きなし（判定区分・回復・アイテムの既定を参照）" },
	{ "id": 1, "label": "与える物理ダメージ率" },
	{ "id": 2, "label": "与える魔法ダメージ率" },
	{ "id": 3, "label": "与える回復量" },
	{ "id": 4, "label": "与えるアイテム効果量" },
]

const COVER_TYPE_OPTIONS := [
	{ "id": 0, "label": "なし" },
	{ "id": 1, "label": "1. 自分以外の味方単体を自分がかばう" },
	{ "id": 2, "label": "2. 自分以外の味方全体を自分がかばう" },
	{ "id": 3, "label": "3. 自分以外の味方単体に自分を庇わせる" },
	{ "id": 4, "label": "4. 自分以外の味方単体に対象以外の味方全体を庇わせる" },
	{ "id": 5, "label": "5. 敵単体に自分を庇わせる" },
	{ "id": 6, "label": "6. 敵単体に味方全体を庇わせる" },
]

const ELEMENT_TYPE_OPTIONS := [
	{ "id": 0, "label": "物理（最大値）" },
	{ "id": 1, "label": "魔法（最大値）" },
	{ "id": 2, "label": "その他（最大値）" },
	{ "id": 3, "label": "その他（乗算）" },
]

const TARGET_SCOPE_OPTIONS := [
	{ "id": 0, "label": "敵単体 (SingleEnemy)" },
	{ "id": 1, "label": "敵全体 (AllEnemies)" },
	{ "id": 2, "label": "味方単体 (SingleAlly)" },
	{ "id": 3, "label": "味方全体 (AllAllies)" },
	{ "id": 4, "label": "自分自身 (Self)" },
	{ "id": 5, "label": "味方一人ランダム (RandomAlly)" },
	{ "id": 6, "label": "自分以外味方単体 (SingleAllyExceptSelf)" },
	{ "id": 7, "label": "自分以外味方全体 (AllAlliesExceptSelf)" },
	{ "id": 8, "label": "敵1体ランダム (RandomEnemy)" },
	{ "id": 9, "label": "敵味方全体 (AllBoth)" },
	{ "id": 10, "label": "敵味方ランダム (RandomBoth)" },
	{ "id": 11, "label": "自分以外敵味方全体 (AllBothExceptSelf)" },
	{ "id": 12, "label": "自分と敵単体 (SelfAndSingleEnemy)" },
	{ "id": 13, "label": "自分と敵全体 (SelfAndAllEnemies)" },
	{ "id": 14, "label": "敵横一列 (EnemyRow)" },
	{ "id": 15, "label": "敵縦一列 (EnemyCol)" },
	{ "id": 16, "label": "敵横ランダム一列 (RandomEnemyRow)" },
	{ "id": 17, "label": "敵縦ランダム一列 (RandomEnemyCol)" },
]

@onready var root_vbox: VBoxContainer = $MarginContainer/RootVBox
@onready var header_bar: HBoxContainer = $MarginContainer/RootVBox/HeaderBar
@onready var status_label: Label = $MarginContainer/RootVBox/HeaderBar/StatusLabel
@onready var save_button: Button = $MarginContainer/RootVBox/HeaderBar/SaveButton
@onready var test_battle_button: Button = $MarginContainer/RootVBox/HeaderBar/TestBattleButton
@onready var back_button: Button = $MarginContainer/RootVBox/HeaderBar/BackButton
@onready var main_tabs: TabContainer = $MarginContainer/RootVBox/MainTabs

var _battler_db: BattlerDatabase = null
var _enemy_troop_db: EnemyTroopDatabase = null
var _battle_difficulty_db: BattleDifficultyDatabase = null
var _battle_difficulty_list: ItemList = null
var _battle_difficulty_detail_box: VBoxContainer = null
var _selected_battle_difficulty_idx: int = -1
var _face_graphic_db: FaceGraphicDatabase = null
var _face_graphic_list: ItemList = null
var _face_graphic_detail_box: VBoxContainer = null
var _selected_face_graphic_idx: int = -1
var _battle_background_db: BattleBackgroundDatabase = null
var _battle_background_list: ItemList = null
var _battle_background_detail_box: VBoxContainer = null
var _selected_battle_background_idx: int = -1
var _common_event_db: CommonEventDatabase = null
var _location_db: LocationDatabase = null
var _location_list: ItemList = null
var _location_detail_box: VBoxContainer = null
var _selected_location_idx: int = -1
var _location_pos_picker: MapPositionPickerDialog = null
var _mastery_db: MasteryDatabase = null
var _mastery_list: ItemList = null
var _mastery_detail_box: VBoxContainer = null
var _selected_mastery_idx: int = -1
var _job_db: JobDatabase = null
var _job_list: ItemList = null
var _job_detail_box: VBoxContainer = null
var _selected_job_idx: int = -1
var _forged_effect_db: ForgedEquipmentEffectDatabase = null
var _forged_effect_list: ItemList = null
var _forged_effect_detail_box: VBoxContainer = null
var _forged_effect_profile_editor: StatModifierProfileEditor = null
var _selected_forged_effect_idx: int = -1
var _common_event_list: ItemList = null
var _common_event_detail_box: VBoxContainer = null
var _selected_common_event_idx: int = -1
var _common_event_editor: MapEventCommandEditor = null
var _common_event_editing_target: CommonEventData = null
var _skill_db: SkillDatabase = null
var _equipment_db: EquipmentDatabase = null
var _equipment_slot_db: EquipmentSlotDatabase = null
var _status_db: StatusEffectDatabase = null
var _condition_db: ConditionDatabase = null
var _tag_condition_db: TagConditionDatabase = null
var _element_db: ElementDatabase = null
var _flag_name_db: FlagNameDatabase = null
var _int_var_name_db: IntVarNameDatabase = null
var _float_var_name_db: FloatVarNameDatabase = null
var _string_var_name_db: StringVarNameDatabase = null
var _staff_roll_db: StaffRollDatabase = null
var _bgm_db: AudioDatabase = null
var _bgs_db: AudioDatabase = null
var _me_db: AudioDatabase = null
var _se_db: AudioDatabase = null
var _icon_set_db: IconSetDatabase = null
var _anim_set_db: AnimationSetDatabase = null
var _anim_part_db: AnimationPartDatabase = null
var _anim_set_list: ItemList = null
var _anim_set_detail_box: VBoxContainer = null
var _anim_set_preview: Control = null
var _selected_anim_set_idx: int = -1
var _anim_part_list: ItemList = null
var _anim_part_detail_box: VBoxContainer = null
var _anim_part_preview: Control = null
var _selected_anim_part_idx: int = -1
const _EffectAnimationHelper := preload("res://core/scripts/common/effect_animation_helper.gd")
const _AnimationPreviewControl := preload("res://editor/scripts/animation_preview_control.gd")
var _system_db: GameSystemDatabase = null
var _tileset_db: TilesetDatabase = null

var _is_dirty: bool = false
var _is_rebuilding: bool = false

# 各タブの一覧と詳細コンテナ参照
var _battler_list: ItemList
var _battler_detail_tabs: TabContainer
var _battler_basic_box: VBoxContainer
var _battler_stats_box: VBoxContainer
var _battler_rates_box: VBoxContainer
var _selected_battler_idx: int = -1
var _exp_preview_label: Label = null
var _cumulative_exp_preview_label: Label = null

var _skill_list: ItemList
var _skill_detail_tabs: TabContainer
var _skill_detail_box: VBoxContainer
var _skill_profile_editor: StatModifierProfileEditor
var _selected_skill_idx: int = -1

var _equipment_list: ItemList
var _equipment_basic_box: VBoxContainer
var _equipment_profile_editor: StatModifierProfileEditor
var _selected_equipment_idx: int = -1

var _slot_list: ItemList
var _slot_detail_box: VBoxContainer
var _selected_slot_idx: int = -1

var _status_list: ItemList
var _status_basic_box: VBoxContainer
var _status_profile_editor: StatModifierProfileEditor
var _selected_status_idx: int = -1

var _condition_list: ItemList
var _condition_detail_box: VBoxContainer
var _selected_condition_idx: int = -1

var _tag_condition_list: ItemList
var _tag_condition_detail_box: VBoxContainer
var _selected_tag_condition_idx: int = -1

var _element_list: ItemList
var _element_detail_box: VBoxContainer
var _selected_element_idx: int = -1

var _troop_list: ItemList
var _troop_detail_box: VBoxContainer
var _selected_troop_idx: int = -1

var _flag_name_list: ItemList
var _flag_name_detail_box: VBoxContainer
var _selected_flag_name_idx: int = -1

var _int_var_name_list: ItemList
var _int_var_name_detail_box: VBoxContainer
var _selected_int_var_name_idx: int = -1

var _float_var_name_list: ItemList
var _float_var_name_detail_box: VBoxContainer
var _selected_float_var_name_idx: int = -1

var _string_var_name_list: ItemList
var _string_var_name_detail_box: VBoxContainer
var _selected_string_var_name_idx: int = -1

var _staff_roll_list: ItemList
var _staff_roll_detail_box: VBoxContainer
var _selected_staff_roll_idx: int = -1

var _audio_tab_states: Dictionary = {} # category -> { "list": ItemList, "detail_box": VBoxContainer, "selected_idx": int, "tab_idx": int }
var _audio_picker_dialog: AcceptDialog = null
var _audio_picker_search: LineEdit = null
var _audio_picker_list: ItemList = null
var _audio_picker_all_paths: PackedStringArray = PackedStringArray()
var _audio_picker_filtered_paths: PackedStringArray = PackedStringArray()
var _audio_picker_category: String = "bgm"
var _audio_picker_on_picked: Callable = Callable()

var _icon_set_list: ItemList
var _icon_set_detail_box: VBoxContainer
var _selected_icon_set_idx: int = -1
const _IconGraphicHelper := preload("res://core/scripts/common/icon_graphic_helper.gd")
const _WindowSkinHelper := preload("res://core/scripts/common/window_skin_helper.gd")
const _IconSheetPreview := preload("res://editor/scripts/icon_sheet_preview.gd")
const _IconPatternPickerDialog := preload("res://editor/scripts/icon_pattern_picker_dialog.gd")
var _icon_pattern_picker_dialog: _IconPatternPickerDialog = null

var _system_detail_box: VBoxContainer
var _system_back_row_profile_editor: StatModifierProfileEditor = null
var _selected_formation_party_size: int = 4
var _startup_event_editor: MapEventCommandEditor = null
var _startup_editing_cmds: Array = []
var _system_pos_picker: MapPositionPickerDialog = null
var _charachip_picker_dialog: CharachipPickerDialog = null
const _EnemyGraphicHelper := preload("res://core/scripts/common/enemy_graphic_helper.gd")
const _EnemyGraphicPickerDialog := preload("res://editor/scripts/enemy_graphic_picker_dialog.gd")
var _enemy_graphic_picker_dialog: _EnemyGraphicPickerDialog = null
var _tileset_editor_panel: TilesetDatabaseEditorPanel = null
var _battler_reward_preview_label: Label = null
var _battler_action_preview_label: Label = null
var _unsaved_dialog: AcceptDialog = null
var _reset_dialog: ConfirmationDialog = null
var _reset_button: Button = null

var _list_clipboard_kind: String = ""
var _list_clipboard_item: Variant = null
var _list_clipboard_is_cut: bool = false

# 複数ゲームデータ管理・Download書き出し・ストレージ読み込みUI
var _profile_opt: OptionButton = null
var _profile_ids: PackedStringArray = PackedStringArray()
var _profile_delete_btn: Button = null
var _pending_switch_profile_id: String = ""
var _switch_unsaved_dialog: AcceptDialog = null
var _new_profile_dialog: ConfirmationDialog = null
var _new_profile_name_edit: LineEdit = null
var _new_profile_folder_edit: LineEdit = null
var _new_profile_validation_label: Label = null
var _new_profile_mode_opt: OptionButton = null
var _rename_profile_dialog: ConfirmationDialog = null
var _rename_profile_edit: LineEdit = null
var _rename_profile_folder_edit: LineEdit = null
var _rename_profile_validation_label: Label = null
var _delete_profile_dialog: ConfirmationDialog = null
var _export_file_dialog: FileDialog = null
var _import_dialog: AcceptDialog = null
var _import_as_new_check: CheckBox = null
var _import_downloads_list: ItemList = null
var _import_download_paths: PackedStringArray = PackedStringArray()
var _import_file_dialog: FileDialog = null
var _info_dialog: AcceptDialog = null
var _db_type_prev_btn: Button = null
var _db_type_next_btn: Button = null
var _db_type_opt: OptionButton = null
var _material_manager_btn: Button = null
var _material_manager_dialog: MaterialManagerDialog = null


func _ready() -> void:
	_DisplayWindowHelper.apply_editor_window_mode(get_tree())
	_EditorUiThemeHelper.apply_editor_theme(self)
	save_button.pressed.connect(_on_save_pressed)
	test_battle_button.pressed.connect(_on_test_battle_pressed)
	back_button.pressed.connect(_on_back_pressed)

	_load_databases()
	_setup_game_profile_bar()
	_build_all_tabs()
	_apply_touch_ui_adjustments()
	_setup_database_type_nav_bar()
	_refresh_all_lists()
	_setup_unsaved_confirm_dialog()
	_setup_user_storage_reset_ui()
	_setup_material_manager_ui()
	_setup_transfer_dialogs()
	# TabContainer の初回タブ追加時に tab_changed が発火するため、構築完了後に接続する
	main_tabs.tab_changed.connect(_on_main_tab_changed)
	_sync_database_type_nav_bar()
	_update_header_status("データベースを読み込みました（保存先: %s）" % DatabaseStorage.get_storage_display_path())


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.ctrl_pressed and event.keycode == KEY_S:
			_save_all_databases()
			get_viewport().set_input_as_handled()


func _load_databases() -> void:
	_element_db = DatabaseStorage.load_database(DatabaseStorage.ELEMENT_DB_FILE) as ElementDatabase
	if _element_db == null:
		_element_db = ElementDatabase.new()

	_status_db = DatabaseStorage.load_database(DatabaseStorage.STATUS_DB_FILE) as StatusEffectDatabase
	if _status_db == null:
		_status_db = StatusEffectDatabase.new()

	_tag_condition_db = DatabaseStorage.load_database(DatabaseStorage.TAG_CONDITION_DB_FILE) as TagConditionDatabase
	if _tag_condition_db == null:
		_tag_condition_db = TagConditionDatabase.new()

	_condition_db = DatabaseStorage.load_database(DatabaseStorage.CONDITION_DB_FILE) as ConditionDatabase
	if _condition_db == null:
		_condition_db = ConditionDatabase.new()

	_skill_db = DatabaseStorage.load_database(DatabaseStorage.SKILL_DB_FILE) as SkillDatabase
	if _skill_db == null:
		_skill_db = SkillDatabase.new()

	_equipment_slot_db = DatabaseStorage.load_database(DatabaseStorage.EQUIPMENT_SLOT_DB_FILE) as EquipmentSlotDatabase
	if _equipment_slot_db == null:
		_equipment_slot_db = EquipmentSlotDatabase.new()

	_equipment_db = DatabaseStorage.load_database(DatabaseStorage.EQUIPMENT_DB_FILE) as EquipmentDatabase
	if _equipment_db == null:
		_equipment_db = EquipmentDatabase.new()

	_battler_db = DatabaseStorage.load_database(DatabaseStorage.BATTLER_DB_FILE) as BattlerDatabase
	if _battler_db == null:
		_battler_db = BattlerDatabase.new()

	_enemy_troop_db = DatabaseStorage.load_database(DatabaseStorage.ENEMY_TROOP_DB_FILE) as EnemyTroopDatabase
	if _enemy_troop_db == null:
		_enemy_troop_db = EnemyTroopDatabase.new()

	_battle_difficulty_db = DatabaseStorage.load_database(DatabaseStorage.BATTLE_DIFFICULTY_DB_FILE) as BattleDifficultyDatabase
	if _battle_difficulty_db == null:
		_battle_difficulty_db = BattleDifficultyDatabase.new()

	_face_graphic_db = DatabaseStorage.load_face_graphic_database()
	_battle_background_db = DatabaseStorage.load_battle_background_database()
	_common_event_db = DatabaseStorage.load_common_event_database()
	_location_db = DatabaseStorage.load_location_database()
	_mastery_db = DatabaseStorage.load_mastery_database()
	_job_db = DatabaseStorage.load_job_database()
	_forged_effect_db = DatabaseStorage.load_forged_effect_database()

	_flag_name_db = DatabaseStorage.load_database(DatabaseStorage.FLAG_NAME_DB_FILE) as FlagNameDatabase
	if _flag_name_db == null:
		_flag_name_db = FlagNameDatabase.new()

	_int_var_name_db = DatabaseStorage.load_database(DatabaseStorage.INT_VAR_NAME_DB_FILE) as IntVarNameDatabase
	if _int_var_name_db == null:
		_int_var_name_db = IntVarNameDatabase.new()

	_float_var_name_db = DatabaseStorage.load_database(DatabaseStorage.FLOAT_VAR_NAME_DB_FILE) as FloatVarNameDatabase
	if _float_var_name_db == null:
		_float_var_name_db = FloatVarNameDatabase.new()

	_string_var_name_db = DatabaseStorage.load_database(DatabaseStorage.STRING_VAR_NAME_DB_FILE) as StringVarNameDatabase
	if _string_var_name_db == null:
		_string_var_name_db = StringVarNameDatabase.new()

	_staff_roll_db = DatabaseStorage.load_staff_roll_database()

	_bgm_db = DatabaseStorage.load_audio_database(DatabaseStorage.AUDIO_CATEGORY_BGM)
	_bgs_db = DatabaseStorage.load_audio_database(DatabaseStorage.AUDIO_CATEGORY_BGS)
	_me_db = DatabaseStorage.load_audio_database(DatabaseStorage.AUDIO_CATEGORY_ME)
	_se_db = DatabaseStorage.load_audio_database(DatabaseStorage.AUDIO_CATEGORY_SE)
	_icon_set_db = DatabaseStorage.load_database(DatabaseStorage.ICON_SET_DB_FILE) as IconSetDatabase
	if _icon_set_db == null:
		_icon_set_db = IconSetDatabase.new()

	_anim_set_db = DatabaseStorage.load_database(DatabaseStorage.ANIMATION_SET_DB_FILE) as AnimationSetDatabase
	if _anim_set_db == null:
		_anim_set_db = AnimationSetDatabase.new()

	_anim_part_db = DatabaseStorage.load_database(DatabaseStorage.ANIMATION_PART_DB_FILE) as AnimationPartDatabase
	if _anim_part_db == null:
		_anim_part_db = AnimationPartDatabase.new()

	_system_db = DatabaseStorage.load_database(DatabaseStorage.SYSTEM_DB_FILE) as GameSystemDatabase
	if _system_db == null:
		_system_db = GameSystemDatabase.new()
	if _system_db.game_name.strip_edges().is_empty():
		_system_db.game_name = DatabaseStorage.get_active_game_name()

	_tileset_db = DatabaseStorage.load_tileset_database()


func _mark_dirty() -> void:
	_is_dirty = true
	_update_header_status("未保存の変更があります（保存先: %s）" % DatabaseStorage.get_storage_display_path())


func _update_header_status(message: String) -> void:
	var dirty_prefix := "* " if _is_dirty else ""
	status_label.text = "%s%s" % [dirty_prefix, message]


func _save_all_databases() -> bool:
	var targets := [
		{ "res": _system_db, "file": DatabaseStorage.SYSTEM_DB_FILE, "name": "システムDB" },
		{ "res": _element_db, "file": DatabaseStorage.ELEMENT_DB_FILE, "name": "属性DB" },
		{ "res": _tag_condition_db, "file": DatabaseStorage.TAG_CONDITION_DB_FILE, "name": "汎用タグ判定DB" },
		{ "res": _condition_db, "file": DatabaseStorage.CONDITION_DB_FILE, "name": "汎用条件DB" },
		{ "res": _status_db, "file": DatabaseStorage.STATUS_DB_FILE, "name": "状態異常DB" },
		{ "res": _equipment_slot_db, "file": DatabaseStorage.EQUIPMENT_SLOT_DB_FILE, "name": "装備スロットDB" },
		{ "res": _equipment_db, "file": DatabaseStorage.EQUIPMENT_DB_FILE, "name": "装備DB" },
		{ "res": _skill_db, "file": DatabaseStorage.SKILL_DB_FILE, "name": "スキルDB" },
		{ "res": _battler_db, "file": DatabaseStorage.BATTLER_DB_FILE, "name": "バトラーDB" },
		{ "res": _enemy_troop_db, "file": DatabaseStorage.ENEMY_TROOP_DB_FILE, "name": "敵グループDB" },
		{ "res": _battle_difficulty_db, "file": DatabaseStorage.BATTLE_DIFFICULTY_DB_FILE, "name": "戦闘難易度DB" },
		{ "res": _face_graphic_db, "file": DatabaseStorage.FACE_GRAPHIC_DB_FILE, "name": "顔画像設定DB" },
		{ "res": _battle_background_db, "file": DatabaseStorage.BATTLE_BACKGROUND_DB_FILE, "name": "戦闘背景DB" },
		{ "res": _common_event_db, "file": DatabaseStorage.COMMON_EVENT_DB_FILE, "name": "コモンイベントDB" },
		{ "res": _location_db, "file": DatabaseStorage.LOCATION_DB_FILE, "name": "位置設定DB" },
		{ "res": _mastery_db, "file": DatabaseStorage.MASTERY_DB_FILE, "name": "極意強化DB" },
		{ "res": _job_db, "file": DatabaseStorage.JOB_DB_FILE, "name": "職業DB" },
		{ "res": _forged_effect_db, "file": DatabaseStorage.FORGED_EFFECT_DB_FILE, "name": "錬成装備効果DB" },
		{ "res": _flag_name_db, "file": DatabaseStorage.FLAG_NAME_DB_FILE, "name": "フラグ名DB" },
		{ "res": _int_var_name_db, "file": DatabaseStorage.INT_VAR_NAME_DB_FILE, "name": "通常変数名DB" },
		{ "res": _float_var_name_db, "file": DatabaseStorage.FLOAT_VAR_NAME_DB_FILE, "name": "小数点変数名DB" },
		{ "res": _string_var_name_db, "file": DatabaseStorage.STRING_VAR_NAME_DB_FILE, "name": "文字列変数名DB" },
		{ "res": _staff_roll_db, "file": DatabaseStorage.STAFF_ROLL_DB_FILE, "name": "スタッフロールDB" },
		{ "res": _bgm_db, "file": DatabaseStorage.BGM_DB_FILE, "name": "BGM DB" },
		{ "res": _bgs_db, "file": DatabaseStorage.BGS_DB_FILE, "name": "BGS DB" },
		{ "res": _me_db, "file": DatabaseStorage.ME_DB_FILE, "name": "ME DB" },
		{ "res": _se_db, "file": DatabaseStorage.SE_DB_FILE, "name": "SE DB" },
		{ "res": _icon_set_db, "file": DatabaseStorage.ICON_SET_DB_FILE, "name": "アイコン設定DB" },
		{ "res": _anim_set_db, "file": DatabaseStorage.ANIMATION_SET_DB_FILE, "name": "アニメーションセットDB" },
		{ "res": _anim_part_db, "file": DatabaseStorage.ANIMATION_PART_DB_FILE, "name": "アニメーションパーツDB" },
		{ "res": _tileset_db, "file": DatabaseStorage.TILESET_DB_FILE, "name": "タイルセットDB" },
	]

	if _system_db != null:
		var clean_game_name := _system_db.game_name.strip_edges()
		if clean_game_name.is_empty():
			clean_game_name = DatabaseStorage.get_active_game_name()
		_system_db.game_name = clean_game_name

	var errors: PackedStringArray = PackedStringArray()
	for entry in targets:
		var err: Error = DatabaseStorage.save_database(entry["res"], entry["file"])
		if err != OK:
			errors.push_back("%s (Error %d)" % [entry["name"], err])

	if errors.is_empty():
		AudioManager.invalidate_database_caches()
		_IconGraphicHelper.clear_cache()
		FaceGraphicHelper.clear_cache()
		BattleBackgroundHelper.clear_cache()
		_WindowSkinHelper.clear_cache()
		if _system_db != null and not _system_db.game_name.strip_edges().is_empty():
			DatabaseStorage.rename_game_profile(DatabaseStorage.get_active_game_id(), _system_db.game_name, false)
			_refresh_profile_selector()
		_is_dirty = false
		_update_header_status("全データベースを保存しました（%s）" % DatabaseStorage.get_storage_display_path())
		return true

	_update_header_status("保存失敗: " + ", ".join(errors))
	return false


func _on_save_pressed() -> void:
	_save_all_databases()


func _on_test_battle_pressed() -> void:
	AudioManager.stop_all_audio()
	if _save_all_databases():
		get_tree().change_scene_to_file(BATTLE_SCENE_PATH)


func _setup_user_storage_reset_ui() -> void:
	if header_bar == null:
		return

	_reset_button = Button.new()
	_reset_button.text = "初期データに戻す"
	_reset_button.tooltip_text = "現在のゲームデータの編集内容を削除し、アプリ同梱の初期データへ戻します。"
	_reset_button.visible = DatabaseStorage.is_using_user_storage()
	_reset_button.pressed.connect(func() -> void:
		if _reset_dialog != null:
			_reset_dialog.popup_centered()
	)
	header_bar.add_child(_reset_button)
	header_bar.move_child(_reset_button, back_button.get_index())

	_reset_dialog = ConfirmationDialog.new()
	_reset_dialog.title = "初期データに戻しますか？"
	_reset_dialog.dialog_text = "現在選択中のゲームデータに保存した編集内容を削除し、\nアプリ同梱の初期データへ戻します。よろしいですか？"
	_reset_dialog.ok_button_text = "初期データに戻す"
	_reset_dialog.cancel_button_text = "キャンセル"
	_reset_dialog.confirmed.connect(func() -> void:
		DatabaseStorage.reset_user_databases()
		_load_databases()
		_is_dirty = false
		_refresh_all_lists()
		_update_header_status("変更を破棄し、初期データを再読み込みしました。")
	)
	add_child(_reset_dialog)


func _setup_material_manager_ui() -> void:
	if header_bar == null:
		return
	_material_manager_btn = Button.new()
	_material_manager_btn.name = "MaterialManagerButton"
	_material_manager_btn.text = "素材管理"
	_material_manager_btn.tooltip_text = "プロジェクト内の音声・エフェクト・画像素材を一覧表示・プレビュー・インポート・エクスポート・削除します。"
	_material_manager_btn.pressed.connect(_on_material_manager_pressed)
	header_bar.add_child(_material_manager_btn)
	header_bar.move_child(_material_manager_btn, save_button.get_index())


func _on_material_manager_pressed() -> void:
	if _material_manager_dialog == null:
		_material_manager_dialog = MaterialManagerDialog.new()
		_material_manager_dialog.materials_changed.connect(func(_cat: String, _sub: String) -> void:
			_refresh_all_lists()
			_update_header_status("素材一覧およびキャッシュを更新しました。")
		)
		add_child(_material_manager_dialog)
	_material_manager_dialog.open_manager()


func _setup_game_profile_bar() -> void:
	if root_vbox == null:
		return

	var bar := HFlowContainer.new()
	bar.add_theme_constant_override("h_separation", 6)
	bar.add_theme_constant_override("v_separation", 6)

	var lbl := Label.new()
	lbl.text = "ゲームデータ:"
	bar.add_child(lbl)

	_profile_opt = OptionButton.new()
	_profile_opt.custom_minimum_size = Vector2(240, 0)
	_configure_wrapping_option_button(_profile_opt, false)
	_profile_opt.item_selected.connect(_on_profile_selected)
	bar.add_child(_profile_opt)

	var new_btn := Button.new()
	new_btn.text = "新規作成"
	new_btn.tooltip_text = "新しいゲームデータを作成して切り替えます。"
	new_btn.pressed.connect(func() -> void:
		if _new_profile_name_edit != null:
			_new_profile_name_edit.text = "ゲームデータ%d" % (DatabaseStorage.list_game_profiles().size() + 1)
		if _new_profile_folder_edit != null:
			_new_profile_folder_edit.text = DatabaseStorage.generate_default_folder_name()
		if _new_profile_mode_opt != null:
			_new_profile_mode_opt.select(0)
		_validate_new_profile_inputs()
		if _new_profile_dialog != null:
			_new_profile_dialog.reset_size()
			_new_profile_dialog.popup_centered()
	)
	bar.add_child(new_btn)

	var rename_btn := Button.new()
	rename_btn.text = "名称変更"
	rename_btn.tooltip_text = "現在選択中のゲームデータの名前やフォルダ名を変更します。"
	rename_btn.pressed.connect(func() -> void:
		var active_id := DatabaseStorage.get_active_game_id()
		if _rename_profile_edit != null:
			_rename_profile_edit.text = DatabaseStorage.get_active_game_name()
		if _rename_profile_folder_edit != null:
			_rename_profile_folder_edit.text = active_id
			_rename_profile_folder_edit.editable = (active_id != DatabaseStorage.DEFAULT_GAME_ID)
		_validate_rename_profile_inputs()
		if _rename_profile_dialog != null:
			_rename_profile_dialog.reset_size()
			_rename_profile_dialog.popup_centered()
	)
	bar.add_child(rename_btn)

	_profile_delete_btn = Button.new()
	_profile_delete_btn.text = "削除"
	_profile_delete_btn.pressed.connect(func() -> void:
		if _delete_profile_dialog != null:
			var active_id := DatabaseStorage.get_active_game_id()
			var block_reason := DatabaseStorage.get_delete_block_reason(active_id)
			if not block_reason.is_empty():
				_show_info("削除できません", block_reason)
				return
			var active_name := DatabaseStorage.get_active_game_name()
			_delete_profile_dialog.dialog_text = "ゲームデータ「%s」(%s) を削除しますか？\nこの操作は取り消せません。" % [active_name, active_id]
			_delete_profile_dialog.popup_centered()
	)
	bar.add_child(_profile_delete_btn)

	var sep := VSeparator.new()
	bar.add_child(sep)

	var export_btn := Button.new()
	export_btn.text = "Downloadへ書出"
	export_btn.tooltip_text = "現在のゲームデータ一式を ZIP ファイルとして Download フォルダへ書き出します。"
	export_btn.pressed.connect(_on_export_to_downloads_pressed)
	bar.add_child(export_btn)

	var import_btn := Button.new()
	import_btn.text = "ストレージから読込"
	import_btn.tooltip_text = "Download フォルダや端末ストレージからゲームデータ (.zip) を読み込みます。"
	import_btn.pressed.connect(_on_open_import_dialog)
	bar.add_child(import_btn)

	root_vbox.add_child(bar)
	root_vbox.move_child(bar, main_tabs.get_index())

	# 切り替え時の未保存確認ダイアログ
	_switch_unsaved_dialog = AcceptDialog.new()
	_switch_unsaved_dialog.title = "未保存の変更があります"
	_switch_unsaved_dialog.dialog_text = "現在のゲームデータに未保存の変更があります。\n切り替える前に保存しますか？"
	_switch_unsaved_dialog.ok_button_text = "保存して切り替え"
	_switch_unsaved_dialog.add_button("保存せず切り替え", false, "discard")
	_switch_unsaved_dialog.add_cancel_button("キャンセル")
	_switch_unsaved_dialog.confirmed.connect(func() -> void:
		if _save_all_databases():
			_apply_profile_switch(_pending_switch_profile_id)
	)
	_switch_unsaved_dialog.custom_action.connect(func(action_name: StringName) -> void:
		if action_name == &"discard":
			_switch_unsaved_dialog.hide()
			_apply_profile_switch(_pending_switch_profile_id)
	)
	_switch_unsaved_dialog.canceled.connect(func() -> void:
		_refresh_profile_selector()
	)
	add_child(_switch_unsaved_dialog)

	# 新規ゲームデータ作成ダイアログ
	_new_profile_dialog = ConfirmationDialog.new()
	_new_profile_dialog.title = "新規ゲームデータ作成"
	_new_profile_dialog.ok_button_text = "作成"
	_new_profile_dialog.cancel_button_text = "キャンセル"
	var new_vb := VBoxContainer.new()
	new_vb.custom_minimum_size = Vector2(440, 0)
	new_vb.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	new_vb.add_theme_constant_override("separation", 6)
	var new_lbl := Label.new()
	new_lbl.text = "作成するゲームデータの名前を入力してください:"
	new_vb.add_child(new_lbl)
	_new_profile_name_edit = LineEdit.new()
	_new_profile_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_new_profile_name_edit.placeholder_text = "例: オリジナルRPG"
	_new_profile_name_edit.text_changed.connect(func(_t: String) -> void:
		_validate_new_profile_inputs()
	)
	new_vb.add_child(_new_profile_name_edit)

	var folder_lbl := Label.new()
	folder_lbl.text = "フォルダ名（半角英数のみ）:"
	new_vb.add_child(folder_lbl)
	_new_profile_folder_edit = LineEdit.new()
	_new_profile_folder_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_new_profile_folder_edit.placeholder_text = "例: originalrpg (A-Z, a-z, 0-9 のみ)"
	_new_profile_folder_edit.text_changed.connect(func(_t: String) -> void:
		_validate_new_profile_inputs()
	)
	new_vb.add_child(_new_profile_folder_edit)

	_new_profile_validation_label = Label.new()
	_new_profile_validation_label.custom_minimum_size = Vector2(440, 38)
	_new_profile_validation_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_new_profile_validation_label.add_theme_font_size_override("font_size", 12)
	_new_profile_validation_label.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	new_vb.add_child(_new_profile_validation_label)

	var mode_lbl := Label.new()
	mode_lbl.text = "初期データの内容:"
	new_vb.add_child(mode_lbl)
	_new_profile_mode_opt = OptionButton.new()
	_new_profile_mode_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_new_profile_mode_opt.clip_text = true
	_new_profile_mode_opt.add_item("標準テンプレートから作成（サンプル一式を複製）", 0)
	_new_profile_mode_opt.add_item("現在開いているゲームデータを複製して作成", 1)
	_new_profile_mode_opt.add_item("空のゲームデータとして新規作成（全DB初期状態）", 2)
	new_vb.add_child(_new_profile_mode_opt)
	_new_profile_dialog.add_child(new_vb)
	_new_profile_dialog.confirmed.connect(func() -> void:
		if not _validate_new_profile_inputs():
			if _new_profile_dialog != null:
				_new_profile_dialog.reset_size()
				_new_profile_dialog.popup_centered()
			return
		if _is_dirty:
			_save_all_databases()
		var mode_id := _new_profile_mode_opt.get_selected_id() if _new_profile_mode_opt != null else 0
		var copy_from := DatabaseStorage.get_active_game_id() if mode_id == 1 else ""
		var create_empty := (mode_id == 2)
		var folder_name := _new_profile_folder_edit.text if _new_profile_folder_edit != null else ""
		var result := DatabaseStorage.create_game_profile_with_result(
			_new_profile_name_edit.text,
			folder_name,
			copy_from,
			create_empty
		)
		if not result.get("ok", false):
			_show_info("作成失敗", str(result.get("error", "ゲームデータの作成に失敗しました。")))
			return
		var created_id := str(result.get("id", ""))
		var created_name := str(result.get("name", ""))
		_apply_profile_switch(created_id)
		_update_header_status("ゲームデータ「%s」(%s) を新規作成しました（%s）" % [created_name, created_id, DatabaseStorage.get_storage_display_path()])
	)
	add_child(_new_profile_dialog)

	# 名称変更ダイアログ
	_rename_profile_dialog = ConfirmationDialog.new()
	_rename_profile_dialog.title = "ゲームデータ名称・フォルダ名変更"
	_rename_profile_dialog.ok_button_text = "変更"
	_rename_profile_dialog.cancel_button_text = "キャンセル"
	var ren_vb := VBoxContainer.new()
	ren_vb.custom_minimum_size = Vector2(440, 0)
	ren_vb.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	ren_vb.add_theme_constant_override("separation", 6)

	var ren_lbl := Label.new()
	ren_lbl.text = "新しいゲームデータ名:"
	ren_vb.add_child(ren_lbl)
	_rename_profile_edit = LineEdit.new()
	_rename_profile_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rename_profile_edit.placeholder_text = "例: オリジナルRPG"
	_rename_profile_edit.text_changed.connect(func(_t: String) -> void:
		_validate_rename_profile_inputs()
	)
	ren_vb.add_child(_rename_profile_edit)

	var ren_folder_lbl := Label.new()
	ren_folder_lbl.text = "フォルダ名（半角英数のみ）:"
	ren_vb.add_child(ren_folder_lbl)
	_rename_profile_folder_edit = LineEdit.new()
	_rename_profile_folder_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rename_profile_folder_edit.placeholder_text = "例: originalrpg (A-Z, a-z, 0-9 のみ)"
	_rename_profile_folder_edit.text_changed.connect(func(_t: String) -> void:
		_validate_rename_profile_inputs()
	)
	ren_vb.add_child(_rename_profile_folder_edit)

	_rename_profile_validation_label = Label.new()
	_rename_profile_validation_label.custom_minimum_size = Vector2(440, 38)
	_rename_profile_validation_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rename_profile_validation_label.add_theme_font_size_override("font_size", 12)
	_rename_profile_validation_label.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	ren_vb.add_child(_rename_profile_validation_label)

	_rename_profile_dialog.add_child(ren_vb)
	_rename_profile_dialog.confirmed.connect(func() -> void:
		if not _validate_rename_profile_inputs():
			if _rename_profile_dialog != null:
				_rename_profile_dialog.reset_size()
				_rename_profile_dialog.popup_centered()
			return
		var active_id := DatabaseStorage.get_active_game_id()
		var new_name := _rename_profile_edit.text.strip_edges()
		var target_folder := ""
		if active_id != DatabaseStorage.DEFAULT_GAME_ID and _rename_profile_folder_edit != null:
			target_folder = _rename_profile_folder_edit.text
		var result := DatabaseStorage.rename_game_profile_full(active_id, new_name, target_folder, not _is_dirty)
		if not result.get("ok", false):
			_show_info("名称変更失敗", str(result.get("error", "ゲームデータの変更に失敗しました。")))
			return
		if _system_db != null:
			_system_db.game_name = new_name
			_rebuild_system_detail()
		_refresh_profile_selector()
		_update_header_status("ゲームデータを更新しました（%s）" % DatabaseStorage.get_storage_display_path())
	)
	add_child(_rename_profile_dialog)

	# 削除確認ダイアログ
	_delete_profile_dialog = ConfirmationDialog.new()
	_delete_profile_dialog.title = "ゲームデータ削除"
	_delete_profile_dialog.ok_button_text = "削除する"
	_delete_profile_dialog.cancel_button_text = "キャンセル"
	_delete_profile_dialog.confirmed.connect(func() -> void:
		var cur_id := DatabaseStorage.get_active_game_id()
		var cur_name := DatabaseStorage.get_active_game_name()
		if DatabaseStorage.delete_game_profile(cur_id):
			_apply_profile_switch(DatabaseStorage.get_active_game_id())
			_update_header_status("ゲームデータ「%s」を削除しました（現在: %s）" % [cur_name, DatabaseStorage.get_storage_display_path()])
		else:
			var reason := DatabaseStorage.get_delete_block_reason(cur_id)
			_show_info("削除できません", reason if not reason.is_empty() else "このゲームデータは削除できません。")
	)
	add_child(_delete_profile_dialog)

	_refresh_profile_selector()


func _validate_new_profile_inputs() -> bool:
	if _new_profile_dialog == null:
		return false
	var game_name := _new_profile_name_edit.text.strip_edges() if _new_profile_name_edit != null else ""
	var folder_name := _new_profile_folder_edit.text if _new_profile_folder_edit != null else ""
	var ok_btn := _new_profile_dialog.get_ok_button()

	if game_name.is_empty():
		if _new_profile_validation_label != null:
			_new_profile_validation_label.text = "ゲーム名を入力してください。"
			_new_profile_validation_label.modulate = Color(1.0, 0.45, 0.45)
		if ok_btn != null:
			ok_btn.disabled = true
		return false

	var check := DatabaseStorage.validate_new_folder_name(folder_name)
	if not check.get("ok", false):
		if _new_profile_validation_label != null:
			_new_profile_validation_label.text = str(check.get("error", "フォルダ名が不正です。"))
			_new_profile_validation_label.modulate = Color(1.0, 0.45, 0.45)
		if ok_btn != null:
			ok_btn.disabled = true
		return false

	if _new_profile_validation_label != null:
		_new_profile_validation_label.text = "作成先: %s" % DatabaseStorage.get_user_database_dir(folder_name)
		_new_profile_validation_label.modulate = Color(0.74, 0.84, 0.96)
	if ok_btn != null:
		ok_btn.disabled = false
	return true


func _validate_rename_profile_inputs() -> bool:
	if _rename_profile_dialog == null:
		return false
	var active_id := DatabaseStorage.get_active_game_id()
	var game_name := _rename_profile_edit.text.strip_edges() if _rename_profile_edit != null else ""
	var folder_name := _rename_profile_folder_edit.text if _rename_profile_folder_edit != null else active_id
	var ok_btn := _rename_profile_dialog.get_ok_button()

	if game_name.is_empty():
		if _rename_profile_validation_label != null:
			_rename_profile_validation_label.text = "ゲーム名を入力してください。"
			_rename_profile_validation_label.modulate = Color(1.0, 0.45, 0.45)
		if ok_btn != null:
			ok_btn.disabled = true
		return false

	if active_id == DatabaseStorage.DEFAULT_GAME_ID:
		if _rename_profile_validation_label != null:
			_rename_profile_validation_label.text = "※ 標準データ (%s) のフォルダ名は変更できません（ゲーム名のみ変更可）。" % DatabaseStorage.DEFAULT_GAME_ID
			_rename_profile_validation_label.modulate = Color(0.74, 0.84, 0.96)
		if ok_btn != null:
			ok_btn.disabled = false
		return true

	if folder_name != active_id:
		var check := DatabaseStorage.validate_new_folder_name(folder_name, active_id)
		if not check.get("ok", false):
			if _rename_profile_validation_label != null:
				_rename_profile_validation_label.text = str(check.get("error", "フォルダ名が不正です。"))
				_rename_profile_validation_label.modulate = Color(1.0, 0.45, 0.45)
			if ok_btn != null:
				ok_btn.disabled = true
			return false
		if _rename_profile_validation_label != null:
			_rename_profile_validation_label.text = "変更後: %s" % DatabaseStorage.get_user_database_dir(folder_name)
			_rename_profile_validation_label.modulate = Color(0.74, 0.84, 0.96)
	else:
		if _rename_profile_validation_label != null:
			_rename_profile_validation_label.text = "現在地: %s" % DatabaseStorage.get_user_database_dir(folder_name)
			_rename_profile_validation_label.modulate = Color(0.74, 0.84, 0.96)

	if ok_btn != null:
		ok_btn.disabled = false
	return true


func _refresh_profile_selector() -> void:
	if _profile_opt == null:
		return
	_profile_opt.clear()
	_profile_ids.clear()
	var profiles := DatabaseStorage.list_game_profiles()
	var active_id := DatabaseStorage.get_active_game_id()
	var sel := 0
	for i in range(profiles.size()):
		var gid := str(profiles[i].get("id", ""))
		var gname := str(profiles[i].get("name", gid))
		_profile_ids.push_back(gid)
		_profile_opt.add_item("%s (%s)" % [gname, gid], i)
		if gid == active_id:
			sel = i
	if not _profile_ids.is_empty():
		_profile_opt.select(sel)
	if _profile_delete_btn != null:
		var reason := DatabaseStorage.get_delete_block_reason(active_id)
		var can_delete := reason.is_empty()
		_profile_delete_btn.disabled = not can_delete
		_profile_delete_btn.tooltip_text = "現在選択中のゲームデータを削除します。" if can_delete else reason
	if _reset_button != null:
		_reset_button.visible = DatabaseStorage.is_using_user_storage()


func _on_profile_selected(idx: int) -> void:
	if idx < 0 or idx >= _profile_ids.size():
		return
	var target_id := _profile_ids[idx]
	if target_id == DatabaseStorage.get_active_game_id():
		return
	var ver_check := DatabaseStorage.check_game_profile_version_compatible(target_id)
	if not bool(ver_check.get("ok", true)):
		_refresh_profile_selector()
		_show_info("読み込み不可（未来バージョン）", str(ver_check.get("error", "未来バージョンのゲームデータのため読み込めません。")))
		return
	if _is_dirty and _switch_unsaved_dialog != null:
		_pending_switch_profile_id = target_id
		_switch_unsaved_dialog.popup_centered()
		return
	_apply_profile_switch(target_id)


func _apply_profile_switch(target_id: String) -> void:
	var ver_check := DatabaseStorage.check_game_profile_version_compatible(target_id)
	if not bool(ver_check.get("ok", true)):
		_refresh_profile_selector()
		_show_info("読み込み不可（未来バージョン）", str(ver_check.get("error", "未来バージョンのゲームデータのため読み込めません。")))
		return
	DatabaseStorage.set_active_game_id(target_id)
	_load_databases()
	_is_dirty = false
	_refresh_profile_selector()
	_refresh_all_lists()
	_update_header_status("ゲームデータを切り替えました（%s）" % DatabaseStorage.get_storage_display_path())


func _setup_transfer_dialogs() -> void:
	_info_dialog = AcceptDialog.new()
	_info_dialog.title = "通知"
	add_child(_info_dialog)

	# 書き出し先選択フォールバック用 FileDialog
	_export_file_dialog = FileDialog.new()
	_export_file_dialog.title = "書き出し先を選択 (ZIP)"
	_export_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_export_file_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	_export_file_dialog.use_native_dialog = true
	_export_file_dialog.filters = PackedStringArray(["*.zip ; MrHRPG ゲームデータパッケージ"])
	_export_file_dialog.file_selected.connect(func(path: String) -> void:
		var res := DatabaseStorage.export_to_zip(path, _collect_in_memory_db_map())
		if res.get("ok", false):
			_show_info("書き出し完了", "ゲームデータを書き出しました:\n%s" % str(res.get("path", path)))
		else:
			_show_info("書き出し失敗", str(res.get("error", "不明なエラー")))
	)
	add_child(_export_file_dialog)

	# ストレージから読込ダイアログ（Download一覧 ＋ ファイルピッカー）
	_import_dialog = AcceptDialog.new()
	_import_dialog.title = "ストレージからゲームデータを読み込み"
	_import_dialog.ok_button_text = "選択したZIPを読み込む"
	_import_dialog.add_button("ファイルを選択...", false, "browse")
	_import_dialog.add_cancel_button("キャンセル")

	var vb := VBoxContainer.new()
	vb.custom_minimum_size = Vector2(540, 280)
	vb.add_theme_constant_override("separation", 8)

	_import_as_new_check = CheckBox.new()
	_import_as_new_check.text = "新しいゲームデータとして共存追加する（OFFで現在のデータへ上書き）"
	_import_as_new_check.button_pressed = true
	vb.add_child(_import_as_new_check)

	var dl_lbl := Label.new()
	dl_lbl.text = "Download フォルダ内のゲームデータ (.zip):"
	vb.add_child(dl_lbl)

	_import_downloads_list = ItemList.new()
	_import_downloads_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_import_downloads_list.item_activated.connect(func(idx: int) -> void:
		if idx >= 0 and idx < _import_download_paths.size():
			_import_dialog.hide()
			_execute_import_zip(_import_download_paths[idx])
	)
	vb.add_child(_import_downloads_list)

	_import_dialog.add_child(vb)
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

	# 任意パス参照用 FileDialog（Windows / Android ストレージ対応）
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


func _collect_in_memory_db_map() -> Dictionary:
	return {
		DatabaseStorage.SYSTEM_DB_FILE: _system_db,
		DatabaseStorage.ELEMENT_DB_FILE: _element_db,
		DatabaseStorage.TAG_CONDITION_DB_FILE: _tag_condition_db,
		DatabaseStorage.CONDITION_DB_FILE: _condition_db,
		DatabaseStorage.STATUS_DB_FILE: _status_db,
		DatabaseStorage.EQUIPMENT_SLOT_DB_FILE: _equipment_slot_db,
		DatabaseStorage.EQUIPMENT_DB_FILE: _equipment_db,
		DatabaseStorage.SKILL_DB_FILE: _skill_db,
		DatabaseStorage.BATTLER_DB_FILE: _battler_db,
		DatabaseStorage.ENEMY_TROOP_DB_FILE: _enemy_troop_db,
		DatabaseStorage.BATTLE_DIFFICULTY_DB_FILE: _battle_difficulty_db,
		DatabaseStorage.FACE_GRAPHIC_DB_FILE: _face_graphic_db,
		DatabaseStorage.BATTLE_BACKGROUND_DB_FILE: _battle_background_db,
		DatabaseStorage.COMMON_EVENT_DB_FILE: _common_event_db,
		DatabaseStorage.LOCATION_DB_FILE: _location_db,
		DatabaseStorage.MASTERY_DB_FILE: _mastery_db,
		DatabaseStorage.JOB_DB_FILE: _job_db,
		DatabaseStorage.FORGED_EFFECT_DB_FILE: _forged_effect_db,
		DatabaseStorage.FLAG_NAME_DB_FILE: _flag_name_db,
		DatabaseStorage.INT_VAR_NAME_DB_FILE: _int_var_name_db,
		DatabaseStorage.FLOAT_VAR_NAME_DB_FILE: _float_var_name_db,
		DatabaseStorage.STRING_VAR_NAME_DB_FILE: _string_var_name_db,
		DatabaseStorage.STAFF_ROLL_DB_FILE: _staff_roll_db,
		DatabaseStorage.BGM_DB_FILE: _bgm_db,
		DatabaseStorage.BGS_DB_FILE: _bgs_db,
		DatabaseStorage.ME_DB_FILE: _me_db,
		DatabaseStorage.SE_DB_FILE: _se_db,
		DatabaseStorage.ICON_SET_DB_FILE: _icon_set_db,
		DatabaseStorage.ANIMATION_SET_DB_FILE: _anim_set_db,
		DatabaseStorage.ANIMATION_PART_DB_FILE: _anim_part_db,
		DatabaseStorage.TILESET_DB_FILE: _tileset_db,
	}


func _on_export_to_downloads_pressed() -> void:
	if OS.get_name() == "Android":
		OS.request_permissions()

	var dl_dir := DatabaseStorage.get_downloads_dir()
	var file_name := DatabaseStorage.build_suggested_export_filename()
	var full_path := dl_dir.path_join(file_name)
	var res := DatabaseStorage.export_to_zip(full_path, _collect_in_memory_db_map())
	if res.get("ok", false):
		_update_header_status("Downloadへ書き出しました: %s" % file_name)
		_show_info("書き出し完了", "Download フォルダへ書き出しました:\n%s" % full_path)
	else:
		# Android の Scoped Storage 等で直接書き込めない場合は保存ダイアログを提示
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
		for p in _import_download_paths:
			_import_downloads_list.add_item(p.get_file())
		_import_downloads_list.select(0)

	_import_dialog.popup_centered()


func _execute_import_zip(zip_path: String) -> void:
	var as_new := _import_as_new_check.button_pressed if _import_as_new_check != null else true
	var res := DatabaseStorage.import_from_zip(zip_path, as_new)
	if not res.get("ok", false):
		_show_info("読み込み失敗", str(res.get("error", "不明なエラー")))
		return

	_load_databases()
	_is_dirty = false
	_refresh_profile_selector()
	_refresh_all_lists()
	var msg := "ゲームデータ「%s」(%d ファイル) を読み込みました。" % [str(res.get("game_name", "")), int(res.get("file_count", 0))]
	_update_header_status(msg)
	_show_info("読み込み完了", msg)


func _show_info(title_text: String, body_text: String) -> void:
	if _info_dialog == null:
		return
	_info_dialog.title = title_text
	_info_dialog.dialog_text = body_text
	_info_dialog.popup_centered()


func _setup_unsaved_confirm_dialog() -> void:
	_unsaved_dialog = AcceptDialog.new()
	_unsaved_dialog.title = "未保存の変更があります"
	_unsaved_dialog.dialog_text = "データベースに未保存の変更があります。\nタイトル画面へ戻る前に保存しますか？"
	_unsaved_dialog.ok_button_text = "保存してタイトルに戻る"
	_unsaved_dialog.add_button("保存しないでタイトルに戻る", false, "discard")
	_unsaved_dialog.add_cancel_button("エディター編集を続ける")
	_unsaved_dialog.confirmed.connect(func() -> void:
		if _save_all_databases():
			AudioManager.stop_all_audio()
			get_tree().change_scene_to_file(TITLE_SCENE_PATH)
	)
	_unsaved_dialog.custom_action.connect(func(action_name: StringName) -> void:
		if action_name == &"discard":
			# 未保存の変更が ResourceLoader のキャッシュに残らないようディスクから巻き戻す
			_load_databases()
			_is_dirty = false
			_unsaved_dialog.hide()
			AudioManager.stop_all_audio()
			get_tree().change_scene_to_file(TITLE_SCENE_PATH)
	)
	add_child(_unsaved_dialog)


func _on_back_pressed() -> void:
	if _is_dirty and _unsaved_dialog != null:
		_unsaved_dialog.popup_centered()
		return
	AudioManager.stop_all_audio()
	get_tree().change_scene_to_file(TITLE_SCENE_PATH)


const _TouchUiHelper := preload("res://core/scripts/common/touch_ui_helper.gd")

func _apply_touch_ui_adjustments() -> void:
	_TouchUiHelper.apply_scrollbar_theme(self)
	_TouchUiHelper.apply_tab_container_touch_style(main_tabs)
	_TouchUiHelper.apply_tab_scroll_arrow_icons(main_tabs)
	_EditorTouchAndKeyboardHelper.attach_to(self)


func _setup_database_type_nav_bar() -> void:
	if main_tabs == null:
		return
	var root_vbox := main_tabs.get_parent() as VBoxContainer
	if root_vbox == null:
		return
	if root_vbox.get_node_or_null("DatabaseTypeNavBar") != null:
		return

	var is_touch := _TouchUiHelper.is_touch_environment()
	var btn_w := 76 if is_touch else 60
	var btn_h := 48 if is_touch else 38
	var font_sz := 22 if is_touch else 18

	var nav := HBoxContainer.new()
	nav.name = "DatabaseTypeNavBar"
	nav.add_theme_constant_override("separation", 6)

	var lbl := Label.new()
	lbl.text = "データベースタイプ:"
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nav.add_child(lbl)

	_db_type_prev_btn = Button.new()
	_db_type_prev_btn.name = "DbTypePrevButton"
	_db_type_prev_btn.text = "◀"
	_db_type_prev_btn.tooltip_text = "前のデータベースタイプへ切り替え（左右スクロール）"
	_db_type_prev_btn.custom_minimum_size = Vector2(btn_w, btn_h)
	_db_type_prev_btn.add_theme_font_size_override("font_size", font_sz)
	_db_type_prev_btn.pressed.connect(func() -> void:
		_step_database_type_tab(-1)
	)
	nav.add_child(_db_type_prev_btn)

	_db_type_opt = OptionButton.new()
	_db_type_opt.name = "DbTypeOption"
	_db_type_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_db_type_opt.custom_minimum_size = Vector2(180, btn_h)
	_db_type_opt.add_theme_font_size_override("font_size", 16 if is_touch else 14)
	for i in range(main_tabs.get_tab_count()):
		_db_type_opt.add_item(main_tabs.get_tab_title(i), i)
	_db_type_opt.item_selected.connect(func(idx: int) -> void:
		if idx >= 0 and idx < main_tabs.get_tab_count() and main_tabs.current_tab != idx:
			main_tabs.current_tab = idx
			_scroll_main_tab_into_view(idx)
	)
	nav.add_child(_db_type_opt)

	_db_type_next_btn = Button.new()
	_db_type_next_btn.name = "DbTypeNextButton"
	_db_type_next_btn.text = "▶"
	_db_type_next_btn.tooltip_text = "次のデータベースタイプへ切り替え（左右スクロール）"
	_db_type_next_btn.custom_minimum_size = Vector2(btn_w, btn_h)
	_db_type_next_btn.add_theme_font_size_override("font_size", font_sz)
	_db_type_next_btn.pressed.connect(func() -> void:
		_step_database_type_tab(1)
	)
	nav.add_child(_db_type_next_btn)

	root_vbox.add_child(nav)
	root_vbox.move_child(nav, main_tabs.get_index())


func _step_database_type_tab(delta: int) -> void:
	if main_tabs == null:
		return
	var count := main_tabs.get_tab_count()
	if count <= 0:
		return
	var target := clampi(main_tabs.current_tab + delta, 0, count - 1)
	if target != main_tabs.current_tab:
		main_tabs.current_tab = target
	_scroll_main_tab_into_view(target)
	_sync_database_type_nav_bar()


func _scroll_main_tab_into_view(tab_idx: int) -> void:
	if main_tabs == null:
		return
	var tab_bar := main_tabs.get_tab_bar()
	if tab_bar == null:
		return
	tab_bar.ensure_tab_visible(tab_idx)


func _sync_database_type_nav_bar() -> void:
	if main_tabs == null:
		return
	var count := main_tabs.get_tab_count()
	var cur := main_tabs.current_tab
	if _db_type_opt != null and cur >= 0 and cur < _db_type_opt.item_count and _db_type_opt.selected != cur:
		_db_type_opt.select(cur)
	if _db_type_prev_btn != null:
		_db_type_prev_btn.disabled = (cur <= 0)
	if _db_type_next_btn != null:
		_db_type_next_btn.disabled = (cur >= count - 1)


func _on_main_tab_changed(tab_idx: int) -> void:
	_sync_database_type_nav_bar()
	_scroll_main_tab_into_view(tab_idx)
	# 他タブで属性・状態異常・装備・汎用条件・スキル・バトラー等を追加/変更した内容を即座にフォームへ再反映する
	match tab_idx:
		0:
			_refresh_battler_list()
			_rebuild_battler_detail()
		1:
			_refresh_troop_list()
			_rebuild_troop_detail()
		2:
			_refresh_skill_list()
			_rebuild_skill_detail()
		3:
			_refresh_equipment_list()
			_rebuild_equipment_detail()
		4:
			_refresh_slot_list()
			_rebuild_slot_detail()
		5:
			_refresh_status_list()
			_rebuild_status_detail()
		6:
			_refresh_condition_list()
			_rebuild_condition_detail()
		7:
			_refresh_tag_condition_list()
			_rebuild_tag_condition_detail()
		8:
			_refresh_element_list()
			_rebuild_element_detail()
		9:
			_refresh_flag_name_list()
			_rebuild_flag_name_detail()
		10:
			_refresh_int_var_name_list()
			_rebuild_int_var_name_detail()
		11:
			_refresh_float_var_name_list()
			_rebuild_float_var_name_detail()
		12:
			_refresh_string_var_name_list()
			_rebuild_string_var_name_detail()
		13:
			_rebuild_system_detail()
		14:
			if _tileset_editor_panel != null:
				_tileset_editor_panel.set_database(_tileset_db)
		15:
			_refresh_staff_roll_list()
			_rebuild_staff_roll_detail()
		16:
			_refresh_audio_list(DatabaseStorage.AUDIO_CATEGORY_BGM)
			_rebuild_audio_detail(DatabaseStorage.AUDIO_CATEGORY_BGM)
		17:
			_refresh_audio_list(DatabaseStorage.AUDIO_CATEGORY_BGS)
			_rebuild_audio_detail(DatabaseStorage.AUDIO_CATEGORY_BGS)
		18:
			_refresh_audio_list(DatabaseStorage.AUDIO_CATEGORY_ME)
			_rebuild_audio_detail(DatabaseStorage.AUDIO_CATEGORY_ME)
		19:
			_refresh_audio_list(DatabaseStorage.AUDIO_CATEGORY_SE)
			_rebuild_audio_detail(DatabaseStorage.AUDIO_CATEGORY_SE)
		20:
			_refresh_icon_set_list()
			_rebuild_icon_set_detail()
		23:
			_refresh_battle_difficulty_list()
			_rebuild_battle_difficulty_detail()
		24:
			_refresh_face_graphic_list()
			_rebuild_face_graphic_detail()
		25:
			_refresh_battle_background_list()
			_rebuild_battle_background_detail()
		26:
			_refresh_common_event_list()
			_rebuild_common_event_detail()


# ============================================================================
# タブ初期構築
# ============================================================================

func _build_all_tabs() -> void:
	_build_battler_tab()
	_build_troop_tab()
	_build_job_tab()
	_build_mastery_tab()
	_build_skill_tab()
	_build_equipment_tab()
	_build_equipment_slot_tab()
	_build_forged_effect_tab()
	_build_element_tab()
	_build_status_tab()
	_build_condition_tab()
	_build_tag_condition_tab()
	_build_battle_difficulty_tab()
	_build_location_tab()
	_build_system_tab()
	_build_staff_roll_tab()
	_build_common_event_tab()
	_build_animation_set_tab()
	_build_animation_part_tab()
	_build_face_graphic_tab()
	_build_battle_background_tab()
	_build_icon_set_tab()
	_build_audio_tabs()
	_setup_audio_picker_dialog()
	_build_flag_name_tab()
	_build_int_var_name_tab()
	_build_float_var_name_tab()
	_build_string_var_name_tab()
	_build_tileset_tab()


func _create_split_tab(tab_title: String, on_add: Callable, on_dup: Callable, on_del: Callable) -> Dictionary:
	var split := HSplitContainer.new()
	split.name = tab_title
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.split_offset = 240
	main_tabs.add_child(split)

	var left_vbox := VBoxContainer.new()
	left_vbox.custom_minimum_size = Vector2(200, 0)
	left_vbox.add_theme_constant_override("separation", 4)
	split.add_child(left_vbox)

	var btn_bar := HBoxContainer.new()
	btn_bar.add_theme_constant_override("separation", 4)
	left_vbox.add_child(btn_bar)

	var add_btn := Button.new()
	add_btn.text = "追加"
	add_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_btn.pressed.connect(on_add)
	btn_bar.add_child(add_btn)

	var insert_btn := Button.new()
	insert_btn.text = "挿入"
	insert_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_bar.add_child(insert_btn)

	if on_dup.is_valid():
		var dup_btn := Button.new()
		dup_btn.text = "複製"
		dup_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dup_btn.pressed.connect(on_dup)
		btn_bar.add_child(dup_btn)

	var del_btn := Button.new()
	del_btn.text = "削除"
	del_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	del_btn.pressed.connect(on_del)
	btn_bar.add_child(del_btn)

	var sort_bar := HBoxContainer.new()
	sort_bar.add_theme_constant_override("separation", 4)
	left_vbox.add_child(sort_bar)

	var up_btn := Button.new()
	up_btn.text = "上へ"
	up_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sort_bar.add_child(up_btn)

	var down_btn := Button.new()
	down_btn.text = "下へ"
	down_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sort_bar.add_child(down_btn)

	var list := ItemList.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.allow_rmb_select = true
	_configure_wrapping_item_list(list)
	left_vbox.add_child(list)

	var right_root := PanelContainer.new()
	right_root.custom_minimum_size = Vector2(360, 0)
	right_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(right_root)

	return {
		"list": list,
		"right": right_root,
		"insert_btn": insert_btn,
		"up_btn": up_btn,
		"down_btn": down_btn,
	}


func _make_unique_list_id(existing_ids: PackedStringArray, base_id: String, suffix: String = "_copy") -> String:
	var candidate := base_id + suffix
	if not existing_ids.has(candidate):
		return candidate
	var n := 2
	while true:
		candidate = "%s%s_%d" % [base_id, suffix, n]
		if not existing_ids.has(candidate):
			return candidate
		n += 1
	return candidate


func _make_unique_new_id(existing_ids: PackedStringArray, prefix: String, start_num: int = 1) -> String:
	var n := maxi(1, start_num)
	while true:
		var candidate := "%s%d" % [prefix, n]
		if not existing_ids.has(candidate):
			return candidate
		n += 1
	return "%s%d" % [prefix, n]


func _clone_list_entry(item: Variant) -> Variant:
	if item == null:
		return null
	if item is Object and (item as Object).has_method("duplicate_data"):
		return (item as Object).call("duplicate_data")
	if item is Resource:
		return (item as Resource).duplicate(true)
	return item


func _attach_list_operations(parts: Dictionary, ops: Dictionary) -> void:
	var list: ItemList = parts.get("list") as ItemList
	var insert_btn: Button = parts.get("insert_btn") as Button
	var up_btn: Button = parts.get("up_btn") as Button
	var down_btn: Button = parts.get("down_btn") as Button
	if list == null:
		return

	var kind: String = str(ops.get("kind", ""))
	var get_array: Callable = ops["get_array"]
	var set_array: Callable = ops["set_array"]
	var get_selected: Callable = ops["get_selected"]
	var set_selected: Callable = ops["set_selected"]
	var create_new: Callable = ops["create_new"]
	var duplicate_item: Callable = ops["duplicate_item"]
	var refresh: Callable = ops["refresh"]
	var on_select_changed: Callable = ops.get("on_select_changed", refresh)

	var do_insert := func() -> void:
		var arr: Array = get_array.call()
		var new_item: Variant = create_new.call()
		if new_item == null:
			return
		var sel: int = int(get_selected.call())
		var insert_idx := sel if (sel >= 0 and sel < arr.size()) else arr.size()
		arr.insert(insert_idx, new_item)
		set_array.call(arr)
		set_selected.call(insert_idx)
		_mark_dirty()
		refresh.call()

	var do_move := func(delta: int) -> void:
		var arr: Array = get_array.call()
		var sel: int = int(get_selected.call())
		var target_idx := sel + delta
		if sel < 0 or sel >= arr.size() or target_idx < 0 or target_idx >= arr.size():
			return
		var tmp: Variant = arr[target_idx]
		arr[target_idx] = arr[sel]
		arr[sel] = tmp
		set_array.call(arr)
		set_selected.call(target_idx)
		_mark_dirty()
		refresh.call()

	var do_copy := func() -> void:
		var arr: Array = get_array.call()
		var sel: int = int(get_selected.call())
		if sel < 0 or sel >= arr.size():
			return
		_list_clipboard_kind = kind
		_list_clipboard_item = _clone_list_entry(arr[sel])
		_list_clipboard_is_cut = false

	var do_cut := func() -> void:
		var arr: Array = get_array.call()
		var sel: int = int(get_selected.call())
		if sel < 0 or sel >= arr.size():
			return
		_list_clipboard_kind = kind
		_list_clipboard_item = _clone_list_entry(arr[sel])
		_list_clipboard_is_cut = true
		arr.remove_at(sel)
		set_array.call(arr)
		set_selected.call(mini(sel, arr.size() - 1))
		_mark_dirty()
		refresh.call()

	var do_paste := func() -> void:
		if _list_clipboard_item == null or _list_clipboard_kind != kind:
			return
		var arr: Array = get_array.call()
		var pasted: Variant = duplicate_item.call(_list_clipboard_item, _list_clipboard_is_cut)
		if pasted == null:
			return
		_list_clipboard_is_cut = false
		var sel: int = int(get_selected.call())
		var insert_idx := sel if (sel >= 0 and sel < arr.size()) else arr.size()
		arr.insert(insert_idx, pasted)
		set_array.call(arr)
		set_selected.call(insert_idx)
		_mark_dirty()
		refresh.call()

	if insert_btn != null:
		insert_btn.pressed.connect(do_insert)
	if up_btn != null:
		up_btn.pressed.connect(func() -> void: do_move.call(-1))
	if down_btn != null:
		down_btn.pressed.connect(func() -> void: do_move.call(1))

	var popup := PopupMenu.new()
	popup.add_item("選択位置に挿入", 0)
	popup.add_item("コピー", 1)
	popup.add_item("切り取り", 2)
	popup.add_item("貼り付け", 3)
	list.add_child(popup)

	popup.id_pressed.connect(func(id: int) -> void:
		match id:
			0:
				do_insert.call()
			1:
				do_copy.call()
			2:
				do_cut.call()
			3:
				do_paste.call()
	)

	var open_context_menu := func(local_pos: Vector2) -> void:
		var arr: Array = get_array.call()
		var hit_idx := list.get_item_at_position(local_pos, true)
		if hit_idx >= 0 and hit_idx < arr.size():
			list.select(hit_idx)
			if int(get_selected.call()) != hit_idx:
				set_selected.call(hit_idx)
				on_select_changed.call()
		var sel_now: int = int(get_selected.call())
		var has_sel := (sel_now >= 0 and sel_now < arr.size())
		var can_paste := (_list_clipboard_item != null and _list_clipboard_kind == kind)
		popup.set_item_disabled(1, not has_sel)
		popup.set_item_disabled(2, not has_sel)
		popup.set_item_disabled(3, not can_paste)
		popup.position = Vector2i(list.get_screen_position() + local_pos)
		popup.reset_size()
		popup.popup()

	var press_state := {
		"seq": 0,
		"active": false,
		"start_pos": Vector2.ZERO,
		"pos": Vector2.ZERO,
	}
	list.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
				press_state["active"] = false
				press_state["seq"] = int(press_state["seq"]) + 1
				open_context_menu.call(mb.position)
				list.accept_event()
			elif mb.button_index == MOUSE_BUTTON_LEFT:
				if mb.pressed:
					press_state["active"] = true
					press_state["start_pos"] = mb.position
					press_state["pos"] = mb.position
					var cur_seq := int(press_state["seq"]) + 1
					press_state["seq"] = cur_seq
					get_tree().create_timer(0.55).timeout.connect(func() -> void:
						if bool(press_state["active"]) and int(press_state["seq"]) == cur_seq:
							press_state["active"] = false
							open_context_menu.call(press_state["pos"])
					)
				else:
					press_state["active"] = false
					press_state["seq"] = int(press_state["seq"]) + 1
		elif event is InputEventMouseMotion:
			if bool(press_state["active"]):
				var mm := event as InputEventMouseMotion
				press_state["pos"] = mm.position
				if mm.position.distance_to(press_state["start_pos"]) > 12.0:
					press_state["active"] = false
		elif event is InputEventScreenTouch:
			var st := event as InputEventScreenTouch
			if st.pressed:
				press_state["active"] = true
				press_state["start_pos"] = st.position
				press_state["pos"] = st.position
				var cur_seq := int(press_state["seq"]) + 1
				press_state["seq"] = cur_seq
				get_tree().create_timer(0.55).timeout.connect(func() -> void:
					if bool(press_state["active"]) and int(press_state["seq"]) == cur_seq:
						press_state["active"] = false
						open_context_menu.call(press_state["pos"])
				)
			else:
				press_state["active"] = false
				press_state["seq"] = int(press_state["seq"]) + 1
		elif event is InputEventScreenDrag:
			if bool(press_state["active"]):
				var sd := event as InputEventScreenDrag
				press_state["pos"] = sd.position
				if sd.position.distance_to(press_state["start_pos"]) > 12.0:
					press_state["active"] = false
	)


func _create_scroll_vbox(parent: Node, tab_name: String = "") -> VBoxContainer:
	var scroll := ScrollContainer.new()
	if not tab_name.is_empty():
		scroll.name = tab_name
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(scroll)

	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	scroll.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)
	return vbox


func _build_battler_tab() -> void:
	var parts := _create_split_tab("バトラーDB", _on_add_battler, _on_dup_battler, _on_del_battler)
	_battler_list = parts["list"]
	_battler_list.item_selected.connect(func(idx: int) -> void:
		_selected_battler_idx = idx
		_rebuild_battler_detail()
	)
	_attach_list_operations(parts, {
		"kind": "battler",
		"get_array": func() -> Array: return _battler_db.battlers.duplicate() if _battler_db != null else [],
		"set_array": func(arr: Array) -> void:
			if _battler_db != null:
				_battler_db.battlers = arr,
		"get_selected": func() -> int: return _selected_battler_idx,
		"set_selected": func(idx: int) -> void: _selected_battler_idx = idx,
		"create_new": func() -> Variant:
			var b := BattlerData.new()
			var idx := (_battler_db.battlers.size() if _battler_db != null else 0) + 1
			b.battler_id = "battler_%d" % idx
			b.display_name = "新規バトラー%d" % idx
			return b,
		"duplicate_item": func(src: Variant, is_cut: bool) -> Variant:
			var b := _clone_list_entry(src) as BattlerData
			if b != null and not is_cut and _battler_db != null:
				var ids := PackedStringArray()
				for x in _battler_db.battlers:
					if x != null:
						ids.push_back(x.battler_id)
				b.battler_id = _make_unique_list_id(ids, b.battler_id)
				b.display_name = b.display_name + " (コピー)"
			return b,
		"refresh": func() -> void:
			_refresh_battler_list()
			_rebuild_battler_detail(),
		"on_select_changed": func() -> void: _rebuild_battler_detail(),
	})

	_battler_detail_tabs = TabContainer.new()
	_battler_detail_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_battler_detail_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parts["right"].add_child(_battler_detail_tabs)

	_battler_basic_box = _create_scroll_vbox(_battler_detail_tabs, "基本・レベル/経験値")
	_battler_stats_box = _create_scroll_vbox(_battler_detail_tabs, "能力値・成長率")
	_battler_rates_box = _create_scroll_vbox(_battler_detail_tabs, "各種率・耐性・スキル")


func _build_skill_tab() -> void:
	var parts := _create_split_tab("スキルDB", _on_add_skill, _on_dup_skill, _on_del_skill)
	_skill_list = parts["list"]
	_skill_list.item_selected.connect(func(idx: int) -> void:
		_selected_skill_idx = idx
		_rebuild_skill_detail()
	)
	_attach_list_operations(parts, {
		"kind": "skill",
		"get_array": func() -> Array: return _skill_db.skills.duplicate() if _skill_db != null else [],
		"set_array": func(arr: Array) -> void:
			if _skill_db != null:
				_skill_db.skills = arr,
		"get_selected": func() -> int: return _selected_skill_idx,
		"set_selected": func(idx: int) -> void: _selected_skill_idx = idx,
		"create_new": func() -> Variant:
			var s := SkillData.new()
			var idx := (_skill_db.skills.size() if _skill_db != null else 0) + 1
			s.skill_id = "skill_%d" % idx
			s.display_name = "新規スキル%d" % idx
			return s,
		"duplicate_item": func(src: Variant, is_cut: bool) -> Variant:
			var s := _clone_list_entry(src) as SkillData
			if s != null and not is_cut and _skill_db != null:
				var ids := PackedStringArray()
				for x in _skill_db.skills:
					if x != null:
						ids.push_back(x.skill_id)
				s.skill_id = _make_unique_list_id(ids, s.skill_id)
				s.display_name = s.display_name + " (コピー)"
			return s,
		"refresh": func() -> void:
			_refresh_skill_list()
			_rebuild_skill_detail(),
		"on_select_changed": func() -> void: _rebuild_skill_detail(),
	})

	_skill_detail_tabs = TabContainer.new()
	_skill_detail_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_skill_detail_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parts["right"].add_child(_skill_detail_tabs)

	_skill_detail_box = _create_scroll_vbox(_skill_detail_tabs, "基本設定")

	# 状態異常と同一の定義 (StatModifierProfile / StatModifierProfileEditor) を参照する「ステータス変化」タブ（パッシブ時のみ表示）
	var profile_margin := MarginContainer.new()
	profile_margin.name = "ステータス変化"
	profile_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	profile_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	profile_margin.add_theme_constant_override("margin_left", 10)
	profile_margin.add_theme_constant_override("margin_right", 10)
	profile_margin.add_theme_constant_override("margin_top", 10)
	profile_margin.add_theme_constant_override("margin_bottom", 10)
	_skill_detail_tabs.add_child(profile_margin)

	_skill_profile_editor = StatModifierProfileEditor.new()
	_skill_profile_editor.modified.connect(_mark_dirty)
	profile_margin.add_child(_skill_profile_editor)
	_skill_detail_tabs.set_tab_hidden(1, true)


func _build_equipment_tab() -> void:
	var parts := _create_split_tab("装備DB", _on_add_equipment, _on_dup_equipment, _on_del_equipment)
	_equipment_list = parts["list"]
	_equipment_list.item_selected.connect(func(idx: int) -> void:
		_selected_equipment_idx = idx
		_rebuild_equipment_detail()
	)
	_attach_list_operations(parts, {
		"kind": "equipment",
		"get_array": func() -> Array: return _equipment_db.equipments.duplicate() if _equipment_db != null else [],
		"set_array": func(arr: Array) -> void:
			if _equipment_db != null:
				_equipment_db.equipments = arr,
		"get_selected": func() -> int: return _selected_equipment_idx,
		"set_selected": func(idx: int) -> void: _selected_equipment_idx = idx,
		"create_new": func() -> Variant:
			var eq := EquipmentData.new()
			var idx := (_equipment_db.equipments.size() if _equipment_db != null else 0) + 1
			eq.equipment_id = "equip_%d" % idx
			eq.display_name = "新規装備%d" % idx
			eq.stat_changes = StatModifierProfile.new()
			return eq,
		"duplicate_item": func(src: Variant, is_cut: bool) -> Variant:
			var eq := _clone_list_entry(src) as EquipmentData
			if eq != null:
				if eq.stat_changes == null:
					eq.stat_changes = StatModifierProfile.new()
				if not is_cut and _equipment_db != null:
					var ids := PackedStringArray()
					for x in _equipment_db.equipments:
						if x != null:
							ids.push_back(x.equipment_id)
					eq.equipment_id = _make_unique_list_id(ids, eq.equipment_id)
					eq.display_name = eq.display_name + " (コピー)"
			return eq,
		"refresh": func() -> void:
			_refresh_equipment_list()
			_rebuild_equipment_detail(),
		"on_select_changed": func() -> void: _rebuild_equipment_detail(),
	})

	var detail_tabs := TabContainer.new()
	detail_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parts["right"].add_child(detail_tabs)

	_equipment_basic_box = _create_scroll_vbox(detail_tabs, "基本設定")

	# パッシブ・状態異常と同一の StatModifierProfileEditor を共有する「ステータス変化」タブ
	var profile_margin := MarginContainer.new()
	profile_margin.name = "ステータス変化"
	profile_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	profile_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	profile_margin.add_theme_constant_override("margin_left", 10)
	profile_margin.add_theme_constant_override("margin_right", 10)
	profile_margin.add_theme_constant_override("margin_top", 10)
	profile_margin.add_theme_constant_override("margin_bottom", 10)
	detail_tabs.add_child(profile_margin)

	_equipment_profile_editor = StatModifierProfileEditor.new()
	_equipment_profile_editor.modified.connect(_mark_dirty)
	profile_margin.add_child(_equipment_profile_editor)


func _build_equipment_slot_tab() -> void:
	var parts := _create_split_tab("装備スロットDB", _on_add_slot, Callable(), _on_del_slot)
	_slot_list = parts["list"]
	_slot_list.item_selected.connect(func(idx: int) -> void:
		_selected_slot_idx = idx
		_rebuild_slot_detail()
	)
	_attach_list_operations(parts, {
		"kind": "slot",
		"get_array": func() -> Array: return _equipment_slot_db.slots.duplicate() if _equipment_slot_db != null else [],
		"set_array": func(arr: Array) -> void:
			if _equipment_slot_db != null:
				_equipment_slot_db.slots = arr,
		"get_selected": func() -> int: return _selected_slot_idx,
		"set_selected": func(idx: int) -> void: _selected_slot_idx = idx,
		"create_new": func() -> Variant:
			var sl := EquipmentSlotData.new()
			var idx := (_equipment_slot_db.slots.size() if _equipment_slot_db != null else 0) + 1
			sl.slot_id = "slot_%d" % idx
			sl.display_name = "装備箇所%d" % idx
			return sl,
		"duplicate_item": func(src: Variant, is_cut: bool) -> Variant:
			var sl := _clone_list_entry(src) as EquipmentSlotData
			if sl != null and not is_cut and _equipment_slot_db != null:
				var ids := PackedStringArray()
				for x in _equipment_slot_db.slots:
					if x != null:
						ids.push_back(x.slot_id)
				sl.slot_id = _make_unique_list_id(ids, sl.slot_id)
				sl.display_name = sl.display_name + " (コピー)"
			return sl,
		"refresh": func() -> void:
			_refresh_slot_list()
			_rebuild_slot_detail(),
		"on_select_changed": func() -> void: _rebuild_slot_detail(),
	})
	_slot_detail_box = _create_scroll_vbox(parts["right"])


func _build_status_tab() -> void:
	var parts := _create_split_tab("状態異常DB", _on_add_status, _on_dup_status, _on_del_status)
	_status_list = parts["list"]
	_status_list.item_selected.connect(func(idx: int) -> void:
		_selected_status_idx = idx
		_rebuild_status_detail()
	)
	_attach_list_operations(parts, {
		"kind": "status",
		"get_array": func() -> Array: return _status_db.status_effects.duplicate() if _status_db != null else [],
		"set_array": func(arr: Array) -> void:
			if _status_db != null:
				_status_db.status_effects = arr,
		"get_selected": func() -> int: return _selected_status_idx,
		"set_selected": func(idx: int) -> void: _selected_status_idx = idx,
		"create_new": func() -> Variant:
			var st := StatusEffectData.new()
			var idx := (_status_db.status_effects.size() if _status_db != null else 0) + 1
			st.status_id = "status_%d" % idx
			st.display_name = "新規状態異常%d" % idx
			st.stat_changes = StatModifierProfile.new()
			return st,
		"duplicate_item": func(src: Variant, is_cut: bool) -> Variant:
			var st := _clone_list_entry(src) as StatusEffectData
			if st != null:
				if st.stat_changes == null:
					st.stat_changes = StatModifierProfile.new()
				if not is_cut and _status_db != null:
					var ids := PackedStringArray()
					for x in _status_db.status_effects:
						if x != null:
							ids.push_back(x.status_id)
					st.status_id = _make_unique_list_id(ids, st.status_id)
					st.display_name = st.display_name + " (コピー)"
			return st,
		"refresh": func() -> void:
			_refresh_status_list()
			_rebuild_status_detail(),
		"on_select_changed": func() -> void: _rebuild_status_detail(),
	})

	var detail_tabs := TabContainer.new()
	detail_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parts["right"].add_child(detail_tabs)

	_status_basic_box = _create_scroll_vbox(detail_tabs, "基本設定")

	# 将来の装備等と共通構造の「ステータス変化」タブ
	var profile_margin := MarginContainer.new()
	profile_margin.name = "ステータス変化"
	profile_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	profile_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	profile_margin.add_theme_constant_override("margin_left", 10)
	profile_margin.add_theme_constant_override("margin_right", 10)
	profile_margin.add_theme_constant_override("margin_top", 10)
	profile_margin.add_theme_constant_override("margin_bottom", 10)
	detail_tabs.add_child(profile_margin)

	_status_profile_editor = StatModifierProfileEditor.new()
	_status_profile_editor.modified.connect(_mark_dirty)
	profile_margin.add_child(_status_profile_editor)


func _build_condition_tab() -> void:
	var parts := _create_split_tab("汎用条件DB", _on_add_condition, _on_dup_condition, _on_del_condition)
	_condition_list = parts["list"]
	_condition_list.item_selected.connect(func(idx: int) -> void:
		_selected_condition_idx = idx
		_rebuild_condition_detail()
	)
	_attach_list_operations(parts, {
		"kind": "condition",
		"get_array": func() -> Array: return _condition_db.conditions.duplicate() if _condition_db != null else [],
		"set_array": func(arr: Array) -> void:
			if _condition_db != null:
				_condition_db.conditions = arr,
		"get_selected": func() -> int: return _selected_condition_idx,
		"set_selected": func(idx: int) -> void: _selected_condition_idx = idx,
		"create_new": func() -> Variant:
			var c := ConditionData.new()
			var idx := (_condition_db.conditions.size() if _condition_db != null else 0) + 1
			c.condition_id = "cond_%d" % idx
			c.display_name = "新規汎用条件%d" % idx
			return c,
		"duplicate_item": func(src: Variant, is_cut: bool) -> Variant:
			var c := _clone_list_entry(src) as ConditionData
			if c != null and not is_cut and _condition_db != null:
				var ids := PackedStringArray()
				for x in _condition_db.conditions:
					if x != null:
						ids.push_back(x.condition_id)
				c.condition_id = _make_unique_list_id(ids, c.condition_id)
				c.display_name = c.display_name + " (コピー)"
			return c,
		"refresh": func() -> void:
			_refresh_condition_list()
			_rebuild_condition_detail(),
		"on_select_changed": func() -> void: _rebuild_condition_detail(),
	})
	_condition_detail_box = _create_scroll_vbox(parts["right"])


func _build_tag_condition_tab() -> void:
	var parts := _create_split_tab("汎用タグ判定DB", _on_add_tag_condition, _on_dup_tag_condition, _on_del_tag_condition)
	_tag_condition_list = parts["list"]
	_tag_condition_list.item_selected.connect(func(idx: int) -> void:
		_selected_tag_condition_idx = idx
		_rebuild_tag_condition_detail()
	)
	_attach_list_operations(parts, {
		"kind": "tag_condition",
		"get_array": func() -> Array: return _tag_condition_db.tag_conditions.duplicate() if _tag_condition_db != null else [],
		"set_array": func(arr: Array) -> void:
			if _tag_condition_db != null:
				_tag_condition_db.tag_conditions = arr,
		"get_selected": func() -> int: return _selected_tag_condition_idx,
		"set_selected": func(idx: int) -> void: _selected_tag_condition_idx = idx,
		"create_new": func() -> Variant:
			var tc := TagConditionData.new()
			var idx := (_tag_condition_db.tag_conditions.size() if _tag_condition_db != null else 0) + 1
			tc.tag_condition_id = "tag_cond_%d" % idx
			tc.display_name = "新規タグ判定%d" % idx
			return tc,
		"duplicate_item": func(src: Variant, is_cut: bool) -> Variant:
			var tc := _clone_list_entry(src) as TagConditionData
			if tc != null and not is_cut and _tag_condition_db != null:
				var ids := PackedStringArray()
				for x in _tag_condition_db.tag_conditions:
					if x != null:
						ids.push_back(x.tag_condition_id)
				tc.tag_condition_id = _make_unique_list_id(ids, tc.tag_condition_id)
				tc.display_name = tc.display_name + " (コピー)"
			return tc,
		"refresh": func() -> void:
			_refresh_tag_condition_list()
			_rebuild_tag_condition_detail(),
		"on_select_changed": func() -> void: _rebuild_tag_condition_detail(),
	})
	_tag_condition_detail_box = _create_scroll_vbox(parts["right"])


func _build_element_tab() -> void:
	var parts := _create_split_tab("属性DB", _on_add_element, Callable(), _on_del_element)
	_element_list = parts["list"]
	_element_list.item_selected.connect(func(idx: int) -> void:
		_selected_element_idx = idx
		_rebuild_element_detail()
	)
	_attach_list_operations(parts, {
		"kind": "element",
		"get_array": func() -> Array: return _element_db.elements.duplicate() if _element_db != null else [],
		"set_array": func(arr: Array) -> void:
			if _element_db != null:
				_element_db.elements = arr,
		"get_selected": func() -> int: return _selected_element_idx,
		"set_selected": func(idx: int) -> void: _selected_element_idx = idx,
		"create_new": func() -> Variant:
			var elem := ElementData.new()
			var idx := (_element_db.elements.size() if _element_db != null else 0) + 1
			elem.element_id = "element_%d" % idx
			elem.display_name = "新規属性%d" % idx
			return elem,
		"duplicate_item": func(src: Variant, is_cut: bool) -> Variant:
			var elem := _clone_list_entry(src) as ElementData
			if elem != null and not is_cut and _element_db != null:
				var ids := PackedStringArray()
				for x in _element_db.elements:
					if x != null:
						ids.push_back(x.element_id)
				elem.element_id = _make_unique_list_id(ids, elem.element_id)
				elem.display_name = elem.display_name + " (コピー)"
			return elem,
		"refresh": func() -> void:
			_refresh_element_list()
			_rebuild_element_detail(),
		"on_select_changed": func() -> void: _rebuild_element_detail(),
	})
	_element_detail_box = _create_scroll_vbox(parts["right"])


const _EnemyTroopPreviewControl := preload("res://editor/scripts/enemy_troop_preview_control.gd")

func _build_troop_tab() -> void:
	var parts := _create_split_tab("敵グループDB", _on_add_troop, _on_dup_troop, _on_del_troop)
	_troop_list = parts["list"]
	_troop_list.item_selected.connect(func(idx: int) -> void:
		_selected_troop_idx = idx
		_rebuild_troop_detail()
	)
	_attach_list_operations(parts, {
		"kind": "troop",
		"get_array": func() -> Array: return _enemy_troop_db.troops.duplicate() if _enemy_troop_db != null else [],
		"set_array": func(arr: Array) -> void:
			if _enemy_troop_db != null:
				_enemy_troop_db.troops = arr,
		"get_selected": func() -> int: return _selected_troop_idx,
		"set_selected": func(idx: int) -> void: _selected_troop_idx = idx,
		"create_new": func() -> Variant:
			var tr := EnemyTroopData.new()
			var n := (_enemy_troop_db.troops.size() if _enemy_troop_db != null else 0) + 1
			tr.troop_id = "troop_%d" % n
			tr.display_name = "敵グループ %d" % n
			tr.max_enemy_count = 10
			if _battler_db != null:
				for b: BattlerData in _battler_db.battlers:
					if b != null and not b.is_ally:
						tr.enemy_ids = PackedStringArray([b.battler_id])
						tr.enemy_spawn_rates = PackedFloat64Array([1.0])
						break
			return tr,
		"duplicate_item": func(src: Variant, is_cut: bool) -> Variant:
			var tr := _clone_list_entry(src) as EnemyTroopData
			if tr != null and not is_cut and _enemy_troop_db != null:
				var ids := PackedStringArray()
				for x in _enemy_troop_db.troops:
					if x != null:
						ids.push_back(x.troop_id)
				tr.troop_id = _make_unique_list_id(ids, tr.troop_id)
				tr.display_name = "%s (複製)" % tr.display_name
			return tr,
		"refresh": func() -> void:
			_refresh_troop_list()
			_rebuild_troop_detail(),
		"on_select_changed": func() -> void: _rebuild_troop_detail(),
	})
	_troop_detail_box = _create_scroll_vbox(parts["right"])


func _attach_named_db_list_ops(
		parts: Dictionary,
		kind: String,
		db_getter: Callable,
		prefix_name: String,
		get_sel: Callable,
		set_sel: Callable,
		refresh_fn: Callable,
		rebuild_fn: Callable) -> void:
	_attach_list_operations(parts, {
		"kind": kind,
		"get_array": func() -> Array:
			var db_obj: Object = db_getter.call()
			return db_obj.get("entries") if db_obj != null else [],
		"set_array": func(arr: Array) -> void:
			var db_obj: Object = db_getter.call()
			if db_obj != null:
				db_obj.set("entries", arr),
		"get_selected": get_sel,
		"set_selected": set_sel,
		"create_new": func() -> Variant:
			var db_obj: Object = db_getter.call()
			if db_obj == null:
				return null
			var arr: Array = db_obj.get("entries")
			var next_num := arr.size() + 1
			var candidate_id := str(next_num)
			while db_obj.has_method("has_key") and bool(db_obj.call("has_key", candidate_id)):
				next_num += 1
				candidate_id = str(next_num)
			var item := NamedKeyData.new()
			item.key_id = candidate_id
			item.display_name = "%s %s" % [prefix_name, candidate_id]
			item.description = ""
			return item,
		"duplicate_item": func(src: Variant, is_cut: bool) -> Variant:
			var copy := _clone_list_entry(src) as NamedKeyData
			var db_obj: Object = db_getter.call()
			if copy != null and not is_cut and db_obj != null:
				var ids := PackedStringArray()
				var arr: Array = db_obj.get("entries")
				for x in arr:
					if x is NamedKeyData:
						ids.push_back((x as NamedKeyData).key_id)
				copy.key_id = _make_unique_list_id(ids, copy.key_id)
				copy.display_name = "%s (複製)" % copy.display_name
			return copy,
		"refresh": func() -> void:
			refresh_fn.call()
			rebuild_fn.call(),
		"on_select_changed": rebuild_fn,
	})


func _build_flag_name_tab() -> void:
	var parts := _create_split_tab("フラグ名DB", _on_add_flag_name, _on_dup_flag_name, _on_del_flag_name)
	_flag_name_list = parts["list"]
	_flag_name_list.item_selected.connect(func(idx: int) -> void:
		_selected_flag_name_idx = idx
		_rebuild_flag_name_detail()
	)
	_attach_named_db_list_ops(
		parts,
		"flag_name",
		func() -> Object: return _flag_name_db,
		"フラグ",
		func() -> int: return _selected_flag_name_idx,
		func(idx: int) -> void: _selected_flag_name_idx = idx,
		_refresh_flag_name_list,
		_rebuild_flag_name_detail
	)
	_flag_name_detail_box = _create_scroll_vbox(parts["right"])


func _build_int_var_name_tab() -> void:
	var parts := _create_split_tab("通常変数名DB", _on_add_int_var_name, _on_dup_int_var_name, _on_del_int_var_name)
	_int_var_name_list = parts["list"]
	_int_var_name_list.item_selected.connect(func(idx: int) -> void:
		_selected_int_var_name_idx = idx
		_rebuild_int_var_name_detail()
	)
	_attach_named_db_list_ops(
		parts,
		"int_var_name",
		func() -> Object: return _int_var_name_db,
		"通常変数",
		func() -> int: return _selected_int_var_name_idx,
		func(idx: int) -> void: _selected_int_var_name_idx = idx,
		_refresh_int_var_name_list,
		_rebuild_int_var_name_detail
	)
	_int_var_name_detail_box = _create_scroll_vbox(parts["right"])


func _build_float_var_name_tab() -> void:
	var parts := _create_split_tab("小数点変数名DB", _on_add_float_var_name, _on_dup_float_var_name, _on_del_float_var_name)
	_float_var_name_list = parts["list"]
	_float_var_name_list.item_selected.connect(func(idx: int) -> void:
		_selected_float_var_name_idx = idx
		_rebuild_float_var_name_detail()
	)
	_attach_named_db_list_ops(
		parts,
		"float_var_name",
		func() -> Object: return _float_var_name_db,
		"小数点変数",
		func() -> int: return _selected_float_var_name_idx,
		func(idx: int) -> void: _selected_float_var_name_idx = idx,
		_refresh_float_var_name_list,
		_rebuild_float_var_name_detail
	)
	_float_var_name_detail_box = _create_scroll_vbox(parts["right"])


func _build_staff_roll_tab() -> void:
	var parts := _create_split_tab("スタッフロールDB", _on_add_staff_roll, _on_dup_staff_roll, _on_del_staff_roll)
	_staff_roll_list = parts["list"]
	_staff_roll_list.item_selected.connect(func(idx: int) -> void:
		_selected_staff_roll_idx = idx
		_rebuild_staff_roll_detail()
	)
	_attach_list_operations(parts, {
		"kind": "staff_roll",
		"get_array": func() -> Array:
			var arr: Array = []
			if _staff_roll_db != null:
				for x in _staff_roll_db.staff_rolls:
					arr.append(x)
			return arr,
		"set_array": func(arr: Array) -> void:
			if _staff_roll_db != null:
				var next: Array[StaffRollData] = []
				for x in arr:
					if x is StaffRollData:
						next.append(x as StaffRollData)
				_staff_roll_db.staff_rolls = next,
		"get_selected": func() -> int: return _selected_staff_roll_idx,
		"set_selected": func(idx: int) -> void: _selected_staff_roll_idx = idx,
		"create_new": func() -> Variant:
			var sr := StaffRollData.new()
			var n := (_staff_roll_db.staff_rolls.size() if _staff_roll_db != null else 0) + 1
			sr.staff_roll_id = "staff_roll_%d" % n
			sr.display_name = "スタッフロール%d" % n
			var sec := StaffRollSectionData.new()
			sec.section_title = "制作"
			var it := StaffRollItemData.new()
			sec.items.append(it)
			sr.sections.append(sec)
			return sr,
		"duplicate_item": func(src: Variant, is_cut: bool) -> Variant:
			var sr := _clone_list_entry(src) as StaffRollData
			if sr != null and not is_cut and _staff_roll_db != null:
				var ids := PackedStringArray()
				for x: StaffRollData in _staff_roll_db.staff_rolls:
					if x != null:
						ids.push_back(x.staff_roll_id)
				sr.staff_roll_id = _make_unique_list_id(ids, sr.staff_roll_id)
				sr.display_name = sr.display_name + " (複製)"
			return sr,
		"refresh": func() -> void:
			_refresh_staff_roll_list()
			_rebuild_staff_roll_detail(),
		"on_select_changed": func() -> void: _rebuild_staff_roll_detail(),
	})
	_staff_roll_detail_box = _create_scroll_vbox(parts["right"])


func _build_string_var_name_tab() -> void:
	var parts := _create_split_tab("文字列変数名DB", _on_add_string_var_name, _on_dup_string_var_name, _on_del_string_var_name)
	_string_var_name_list = parts["list"]
	_string_var_name_list.item_selected.connect(func(idx: int) -> void:
		_selected_string_var_name_idx = idx
		_rebuild_string_var_name_detail()
	)
	_attach_named_db_list_ops(
		parts,
		"string_var_name",
		func() -> Object: return _string_var_name_db,
		"文字列変数",
		func() -> int: return _selected_string_var_name_idx,
		func(idx: int) -> void: _selected_string_var_name_idx = idx,
		_refresh_string_var_name_list,
		_rebuild_string_var_name_detail
	)
	_string_var_name_detail_box = _create_scroll_vbox(parts["right"])


func _build_system_tab() -> void:
	var panel := PanelContainer.new()
	panel.name = "システムDB"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_tabs.add_child(panel)

	var sys_tabs := TabContainer.new()
	sys_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sys_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(sys_tabs)

	_system_detail_box = _create_scroll_vbox(sys_tabs, "基本設定")

	# 後列付与ステータス（既存の「ステータス変化」と同じ StatModifierProfileEditor を共用）
	var back_row_margin := MarginContainer.new()
	back_row_margin.name = "後列付与ステータス"
	back_row_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back_row_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	back_row_margin.add_theme_constant_override("margin_left", 10)
	back_row_margin.add_theme_constant_override("margin_right", 10)
	back_row_margin.add_theme_constant_override("margin_top", 10)
	back_row_margin.add_theme_constant_override("margin_bottom", 10)
	sys_tabs.add_child(back_row_margin)

	_system_back_row_profile_editor = StatModifierProfileEditor.new()
	_system_back_row_profile_editor.modified.connect(_mark_dirty)
	back_row_margin.add_child(_system_back_row_profile_editor)

	_startup_event_editor = MapEventCommandEditor.new()
	_startup_event_editor.commands_modified.connect(func() -> void:
		if _system_db != null:
			_system_db.game_start_event_commands = _startup_editing_cmds
		_mark_dirty()
		_rebuild_system_detail()
	)
	add_child(_startup_event_editor)

	_system_pos_picker = MapPositionPickerDialog.new()
	add_child(_system_pos_picker)


func _build_tileset_tab() -> void:
	_tileset_editor_panel = TilesetDatabaseEditorPanel.new()
	_tileset_editor_panel.name = "タイルセットDB"
	_tileset_editor_panel.modified.connect(_mark_dirty)
	main_tabs.add_child(_tileset_editor_panel)
	_tileset_editor_panel.set_database(_tileset_db)


func _refresh_all_lists() -> void:
	_refresh_battler_list()
	_refresh_troop_list()
	_refresh_skill_list()
	_refresh_equipment_list()
	_refresh_slot_list()
	_refresh_status_list()
	_refresh_condition_list()
	_refresh_tag_condition_list()
	_refresh_element_list()
	_refresh_flag_name_list()
	_refresh_int_var_name_list()
	_refresh_float_var_name_list()
	_refresh_string_var_name_list()
	_refresh_staff_roll_list()
	_refresh_icon_set_list()
	_refresh_anim_set_list()
	_refresh_anim_part_list()
	_refresh_battle_difficulty_list()
	_refresh_face_graphic_list()
	_refresh_battle_background_list()
	_refresh_common_event_list()
	_rebuild_battler_detail()
	_rebuild_troop_detail()
	_rebuild_skill_detail()
	_rebuild_equipment_detail()
	_rebuild_slot_detail()
	_rebuild_status_detail()
	_rebuild_condition_detail()
	_rebuild_tag_condition_detail()
	_rebuild_element_detail()
	_rebuild_flag_name_detail()
	_rebuild_int_var_name_detail()
	_rebuild_float_var_name_detail()
	_rebuild_string_var_name_detail()
	_rebuild_system_detail()
	if _tileset_editor_panel != null:
		_tileset_editor_panel.set_database(_tileset_db)
	_rebuild_staff_roll_detail()
	_rebuild_icon_set_detail()
	_rebuild_battle_difficulty_detail()
	_rebuild_face_graphic_detail()
	_rebuild_battle_background_detail()
	_rebuild_common_event_detail()
	_rebuild_anim_set_detail()
	_rebuild_anim_part_detail()
	for cat: String in [
		DatabaseStorage.AUDIO_CATEGORY_BGM,
		DatabaseStorage.AUDIO_CATEGORY_BGS,
		DatabaseStorage.AUDIO_CATEGORY_ME,
		DatabaseStorage.AUDIO_CATEGORY_SE,
	]:
		_refresh_audio_list(cat)
		_rebuild_audio_detail(cat)


# ============================================================================
# バトラーDB 編集
# ============================================================================

func _refresh_battler_list() -> void:
	if _battler_list == null:
		return
	_battler_list.clear()
	for b in _battler_db.battlers:
		if b == null:
			continue
		var side := "味方" if b.is_ally else "敵"
		_battler_list.add_item("[%s] %s (Lv.%d)" % [side, b.display_name, b.level])

	if _battler_db.battlers.is_empty():
		_selected_battler_idx = -1
	else:
		_selected_battler_idx = clampi(_selected_battler_idx, 0, _battler_db.battlers.size() - 1)
		_battler_list.select(_selected_battler_idx)


func _on_add_battler() -> void:
	var b := BattlerData.new()
	var idx := _battler_db.battlers.size() + 1
	b.battler_id = "battler_%d" % idx
	b.display_name = "新規バトラー%d" % idx
	var arr := _battler_db.battlers.duplicate()
	arr.append(b)
	_battler_db.battlers = arr
	_selected_battler_idx = arr.size() - 1
	_mark_dirty()
	_refresh_battler_list()
	_rebuild_battler_detail()


func _on_dup_battler() -> void:
	if _selected_battler_idx < 0 or _selected_battler_idx >= _battler_db.battlers.size():
		return
	var src: BattlerData = _battler_db.battlers[_selected_battler_idx]
	if src == null:
		return
	var copy: BattlerData = src.duplicate(true)
	copy.battler_id = src.battler_id + "_copy"
	copy.display_name = src.display_name + " (コピー)"
	var arr := _battler_db.battlers.duplicate()
	arr.append(copy)
	_battler_db.battlers = arr
	_selected_battler_idx = arr.size() - 1
	_mark_dirty()
	_refresh_battler_list()
	_rebuild_battler_detail()


func _on_del_battler() -> void:
	if _selected_battler_idx < 0 or _selected_battler_idx >= _battler_db.battlers.size():
		return
	var arr := _battler_db.battlers.duplicate()
	arr.remove_at(_selected_battler_idx)
	_battler_db.battlers = arr
	_selected_battler_idx = mini(_selected_battler_idx, arr.size() - 1)
	_mark_dirty()
	_refresh_battler_list()
	_rebuild_battler_detail()


func _rebuild_battler_detail() -> void:
	_is_rebuilding = true
	_clear_children(_battler_basic_box)
	_clear_children(_battler_stats_box)
	_clear_children(_battler_rates_box)
	_exp_preview_label = null
	_cumulative_exp_preview_label = null
	_battler_reward_preview_label = null
	_battler_action_preview_label = null

	if _selected_battler_idx < 0 or _selected_battler_idx >= _battler_db.battlers.size():
		_is_rebuilding = false

		return

	var b: BattlerData = _battler_db.battlers[_selected_battler_idx]
	if b == null:
		_is_rebuilding = false

		return

	# --- サブタブ1: 基本・レベル/経験値 ---
	var id_grid := _create_section_grid(_battler_basic_box, "基本情報", 2)
	_add_text_field(id_grid, "バトラーID", b, "battler_id", _refresh_battler_list)
	_add_bool_field(id_grid, "味方キャラクター（経験値・初期/最終Lv有効）", b, "is_ally", func() -> void:
		_refresh_battler_list()
		call_deferred("_rebuild_battler_detail")
	)
	_add_text_field(id_grid, "表示名", b, "display_name", _refresh_battler_list)
	if b.is_ally:
		_add_text_field(id_grid, "肩書き（味方のみ・ステータス画面に表示）", b, "title_name")

	if b.is_ally:
		var desc_grid := _create_section_grid(_battler_basic_box, "キャラ説明（共通・味方キャラはステータス画面に表示）", 1)
		_add_multiline_text_field_stacked(desc_grid, "キャラ説明", b, "description", "キャラクターの説明文を入力...")

		var gfx_grid := _create_section_grid(_battler_basic_box, "グラフィック設定（味方）", 1)
		_build_walk_graphic_field(gfx_grid, b)
		var face_entries := _get_face_graphic_entries()
		var face_row_grid := _create_section_grid(_battler_basic_box, "顔画像設定（未指定時は歩行画像を使用）", 2)
		_add_string_option_field_stacked(face_row_grid, "顔画像マップ（メニュー・メッセージ用）", b, "map_face_id", face_entries, "未指定（歩行画像を使用）")
		_add_string_option_field_stacked(face_row_grid, "顔画像バトル（戦闘味方ステータス用）", b, "battle_face_id", face_entries, "未指定（歩行画像を使用）")
		var portrait_grid := _create_section_grid(_battler_basic_box, "立ち絵・カットイン（graphics/charapic から指定）", 1)
		_build_image_path_preview_field(
			portrait_grid,
			"立ち絵ステータス画面（文字の背面に表示）",
			b,
			"status_portrait_path",
			"charapic",
			"CharaPic",
			"ファイル名または res://...（graphics/charapic）"
		)
		_build_image_path_preview_field(
			portrait_grid,
			"立ち絵カットイン（未指定時は顔画像バトルを使用）",
			b,
			"cutin_graphic_path",
			"charapic",
			"CharaPic",
			"ファイル名または res://...（graphics/charapic）"
		)
		var ally_anim_grid := _create_section_grid(_battler_basic_box, "アニメーション設定", 1)
		_add_string_option_field_stacked(ally_anim_grid, "武器アニメ（素手時の通常攻撃アニメーションセット・未設定可）", b, "weapon_animation_set_id", _get_anim_set_entries(), "なし（未設定）")

		var ngp_grid := _create_section_grid(_battler_basic_box, "二周目引き継ぎ設定", 1)
		_add_bool_field(ngp_grid, "周回時初期化（OFF=引き継ぎ / ON=レベル・スキル・装備等を初期化）", b, "reset_on_new_game_plus")

		var lv_grid := _create_section_grid(_battler_basic_box, "レベル・経験値（必要EXP = 係数A×Lv² + 係数B×Lv + 係数C）", 2)
		var ally_ref_entries: Array = []
		if _battler_db != null:
			for other_b: BattlerData in _battler_db.battlers:
				if other_b != null and other_b.is_ally and other_b.battler_id != b.battler_id:
					ally_ref_entries.append({ "id": other_b.battler_id, "name": other_b.display_name })
		_add_string_option_field_stacked(
			lv_grid,
			"レベル参照（対象と現在レベル／経験値を共有）",
			b,
			"level_reference_battler_id",
			ally_ref_entries,
			"なし（独立して管理）"
		)
		_add_int_field(lv_grid, "現在/基準レベル", b, "level", 1, 999, _refresh_battler_list)
		_add_int_field(lv_grid, "初期レベル（味方）", b, "initial_level", 1, 999)
		_add_int_field(lv_grid, "最終レベル（味方）", b, "max_level", 1, 999)
		_add_int_field(lv_grid, "現在経験値（味方）", b, "experience", 0, 99999999)
		_add_float_field(lv_grid, "経験値 係数A", b, "exp_coeff_a", 0.0, 10000.0, 0.1, _update_exp_preview.bind(b))
		_add_float_field(lv_grid, "経験値 係数B", b, "exp_coeff_b", 0.0, 10000.0, 0.1, _update_exp_preview.bind(b))
		_add_float_field(lv_grid, "経験値 係数C", b, "exp_coeff_c", 0.0, 100000.0, 0.1, _update_exp_preview.bind(b))
		_exp_preview_label = Label.new()
		_configure_wrapping_label(_exp_preview_label)
		_exp_preview_label.modulate = Color(0.55, 0.85, 1.0)
		_battler_basic_box.add_child(_exp_preview_label)
		_cumulative_exp_preview_label = Label.new()
		_configure_wrapping_label(_cumulative_exp_preview_label)
		_cumulative_exp_preview_label.modulate = Color(0.65, 0.92, 0.78)
		_battler_basic_box.add_child(_cumulative_exp_preview_label)
		_update_exp_preview(b)

		var ally_pts_grid := _create_section_grid(_battler_basic_box, "EP / CP / 職業ポイント・スロット数（味方のみ）", 2)
		_add_int_field(ally_pts_grid, "基本EP（装備必要ポイント上限）", b, "base_ep", 0, 9999, func() -> void:
			call_deferred("_rebuild_battler_detail")
		)
		_add_float_field(ally_pts_grid, "1LvあたりEP成長値（小数点可）", b, "ep_growth", 0.0, 999.0, 0.05, func() -> void:
			call_deferred("_rebuild_battler_detail")
		)
		_add_int_field(ally_pts_grid, "基本CP（極意強化/スキルスロット共用）", b, "base_cp", 0, 99999)
		_add_float_field(ally_pts_grid, "1LvCP成長（小数点可）", b, "cp_growth", 0.0, 9999.0, 0.05)
		_add_int_field(ally_pts_grid, "職業ポイント基本値（整数）", b, "base_job_points", 0, 99999)
		_add_float_field(ally_pts_grid, "1Lv職業ポイント成長値（小数点2桁まで）", b, "job_point_growth", 0.0, 9999.0, 0.01)
		_add_int_field(ally_pts_grid, "最大アイテムスロット数", b, "max_item_slots", 0, 99)
		_add_int_field(ally_pts_grid, "最大スキルスロット数", b, "max_skill_slots", 0, 999)

		var metal_grid := _create_section_grid(_battler_basic_box, "メタルボディ", 1)
		_add_bool_field(metal_grid, "メタルボディ（被ダメを1+追加ダメージへ軽減・会心無効）", b, "is_metal_body")

		# 後方互換：旧「AIで自動行動 (auto_battle_ai)」が ON のデータは「常時オートバトル」へ吸収する
		if b.auto_battle_ai:
			if not b.always_auto_battle:
				b.always_auto_battle = true
			b.auto_battle_ai = false
		var ally_ai_grid := _create_section_grid(_battler_basic_box, "オートバトル設定（味方のみ）", 2)
		_add_bool_field(ally_ai_grid, "常時オートバトル", b, "always_auto_battle")
		_add_bool_field(ally_ai_grid, "作戦変更禁止", b, "lock_auto_tactic")

		_build_initial_equipment_section(_battler_basic_box, b)
		var lock_slot_grid := _create_section_grid(_battler_basic_box, "装備固定（味方のみ・ONにしたスロットはゲーム中で変更・解除不可）", 3)
		_add_string_array_checkboxes(lock_slot_grid, b, "locked_equipment_slot_ids", _get_slot_entries())
		var wslot_grid := _create_section_grid(_battler_basic_box, "武器欄装備可能スロット解放（味方のみ・二刀流用など複数選択可）", 3)
		_add_string_array_checkboxes(wslot_grid, b, "weapon_equipable_slot_ids", _get_slot_entries(), func() -> void:
			call_deferred("_rebuild_battler_detail")
		)
	else:
		var enemy_name_flags_grid := _create_section_grid(_battler_basic_box, "名前表示フラグ（敵のみ）", 2)
		_add_bool_field(enemy_name_flags_grid, "キャラ名判別ワード非表示（A/B/Cを隠す）", b, "hide_name_suffix")
		_add_bool_field(enemy_name_flags_grid, "キャラ名レベル非表示（末尾 LvN を隠す）", b, "hide_name_level")

		_build_enemy_encyclopedia_section(b)

		var desc_grid := _create_section_grid(_battler_basic_box, "キャラ説明（共通・味方キャラはステータス画面に表示）", 1)
		_add_multiline_text_field_stacked(desc_grid, "キャラ説明", b, "description", "キャラクターの説明文を入力...")

		_build_enemy_extra_descriptions_section(b)

		_build_enemy_graphic_section(_battler_basic_box, b)

		var enemy_effect_grid := _create_section_grid(_battler_basic_box, "演出・カットイン・撃破演出設定", 1)
		_build_image_path_preview_field(
			enemy_effect_grid,
			"立ち絵カットイン（graphics/charapic / 未指定時は敵画像を使用）",
			b,
			"cutin_graphic_path",
			"charapic",
			"CharaPic",
			"ファイル名または res://...（graphics/charapic）"
		)
		var defeat_effect_opts := [
			{ "id": BattlerData.DEFEAT_EFFECT_NORMAL, "label": "通常（赤フラッシュ→フェードアウト）" },
			{ "id": BattlerData.DEFEAT_EFFECT_BOSS, "label": "ボス撃破（フラッシュ→下から崩落）" },
			{ "id": BattlerData.DEFEAT_EFFECT_INSTANT, "label": "瞬間消去" },
			{ "id": BattlerData.DEFEAT_EFFECT_KEEP, "label": "消えない" },
		]
		_add_enum_field(enemy_effect_grid, "撃破エフェクト（敵のみ）", b, "defeat_effect", defeat_effect_opts)

		var enemy_anim_grid := _create_section_grid(_battler_basic_box, "アニメーション設定", 1)
		_add_string_option_field_stacked(enemy_anim_grid, "武器アニメ（素手時の通常攻撃アニメーションセット・未設定可）", b, "weapon_animation_set_id", _get_anim_set_entries(), "なし（未設定）")

		var enemy_ignore_grid := _create_section_grid(_battler_basic_box, "補正無効フラグ（敵のみ）", 2)
		_add_bool_field(enemy_ignore_grid, "難易度無効（戦闘難易度のステータス割合補正を無効化）", b, "ignore_battle_difficulty")
		_add_bool_field(enemy_ignore_grid, "みやぶる禁止（ONで「みやぶる」無効）", b, "scan_immune")

		var enemy_lv_grid := _create_section_grid(_battler_basic_box, "レベル・動的レベル補正（敵のみ・基準Lv=0時に補正を適用）", 2)
		_add_int_field(enemy_lv_grid, "現在/基準レベル（敵は0で動的Lv補正）", b, "level", 0, 999, _refresh_battler_list)
		_add_float_field(enemy_lv_grid, "先制攻撃率増加値（±% / 0.1=+10%, -0.1=-10%）", b, "preemptive_rate_bonus", -10.0, 10.0, 0.01)
		_add_int_field(enemy_lv_grid, "Lv0指定時最低補正値", b, "lv0_min_offset", -999, 999)
		_add_int_field(enemy_lv_grid, "Lv0指定時最高補正値", b, "lv0_max_offset", -999, 999)
		_add_float_field(enemy_lv_grid, "Lv最低振れ幅 (0.0基準 / 0.1で-10%)", b, "lv_min_variance", 0.0, 10.0, 0.01)
		_add_float_field(enemy_lv_grid, "Lv最高振れ幅 (0.0基準 / 0.1で+10%)", b, "lv_max_variance", 0.0, 10.0, 0.01)
		_add_int_field(enemy_lv_grid, "最小Lv (1〜999)", b, "enemy_min_level", 1, 999)
		_add_int_field(enemy_lv_grid, "最大Lv (1〜999)", b, "enemy_max_level", 1, 999)

		var reward_grid := _create_section_grid(_battler_basic_box, "獲得報酬設定", 2)
		_add_int_field(reward_grid, "基礎獲得経験値（敵）", b, "reward_exp", 0, 999999, _update_reward_preview.bind(b))
		_add_int_field(reward_grid, "基礎獲得金額（敵）", b, "reward_gold", 0, 999999, _update_reward_preview.bind(b))
		_add_float_field(reward_grid, "獲得EXP 成長係数A (×Lv²)", b, "reward_exp_coeff_a", 0.0, 10000.0, 0.001, _update_reward_preview.bind(b))
		_add_float_field(reward_grid, "獲得EXP 成長係数B (×Lv)", b, "reward_exp_coeff_b", 0.0, 10000.0, 0.001, _update_reward_preview.bind(b))
		_add_float_field(reward_grid, "獲得金額 成長係数A (×Lv²)", b, "reward_gold_coeff_a", 0.0, 10000.0, 0.001, _update_reward_preview.bind(b))
		_add_float_field(reward_grid, "獲得金額 成長係数B (×Lv)", b, "reward_gold_coeff_b", 0.0, 10000.0, 0.001, _update_reward_preview.bind(b))
		_add_bool_field(reward_grid, "獲得経験値補正禁止（Lv差獲得経験値補正を適用しない）", b, "disable_exp_level_diff_correction")
		_add_bool_field(reward_grid, "獲得金額補正禁止（Lv差獲得金額補正を適用しない）", b, "disable_gold_level_diff_correction")
		_add_bool_field(reward_grid, "盗む無効", b, "steal_immune")
		_battler_reward_preview_label = Label.new()
		_configure_wrapping_label(_battler_reward_preview_label)
		_battler_reward_preview_label.modulate = Color(0.55, 0.85, 1.0)
		_battler_basic_box.add_child(_battler_reward_preview_label)
		_update_reward_preview(b)

		_build_drop_item_list_section(_battler_basic_box, "ドロップアイテム（撃破時抽選）", b, "drop_items", true, "_rebuild_battler_detail")
		_build_drop_item_list_section(_battler_basic_box, "盗むアイテム（未設定時はドロップアイテムを参照）", b, "steal_items", false, "_rebuild_battler_detail")
		_build_drop_item_list_section(_battler_basic_box, "アイテム変化（未設定時はドロップアイテムを参照）", b, "item_morph_items", false, "_rebuild_battler_detail")

		var special_skill_entries := _get_non_passive_non_item_skill_entries()
		var enemy_spec_grid := _create_section_grid(_battler_basic_box, "敵専用：・捕獲・食べる・威嚇設定", 2)
		_add_string_option_field_stacked(enemy_spec_grid, "捕獲スキル（パッシブ・アイテム除く）", b, "capture_skill_id", special_skill_entries, "なし（捕獲不可）")
		_add_float_field(enemy_spec_grid, "捕獲率 (0.0〜1.0)", b, "capture_rate", 0.0, 1.0, 0.01)
		_add_string_option_field_stacked(enemy_spec_grid, "食べるスキル（パッシブ・アイテム除く）", b, "eat_skill_id", special_skill_entries, "なし")
		_add_float_field(enemy_spec_grid, "食べる率 (0.0〜1.0 / HP10%以下で最大5倍)", b, "eat_rate", 0.0, 1.0, 0.01)
		_add_float_field(enemy_spec_grid, "威嚇有効度（倍率 / 0.0=無効）", b, "intimidate_effectiveness", 0.0, 10.0, 0.05)

		var metal_grid := _create_section_grid(_battler_basic_box, "メタルボディ", 1)
		_add_bool_field(metal_grid, "メタルボディ（被ダメを1+追加ダメージへ軽減・会心無効）", b, "is_metal_body")

		var summon_tag_grid := _create_section_grid(_battler_basic_box, "仲間呼びタグ", 1)
		_add_text_field(summon_tag_grid, "仲間呼びタグ（空欄=タグ無し）", b, "summon_tag")

		var enemy_fh_sh_grid := _create_section_grid(_battler_basic_box, "敵専用：自動全回復 / シールド値設定", 2)
		var anim_set_entries := _get_anim_set_entries()
		var all_status_entries := _get_status_entries()
		_add_int_field(enemy_fh_sh_grid, "敵HP自動全回復ターン間隔（0以下=無効）", b, "enemy_auto_full_heal_interval", 0, 999)
		_add_int_field(enemy_fh_sh_grid, "阻止値基本（全回復阻止ダメージ閾値）", b, "enemy_full_heal_block_base", 0, 99999999)
		_add_float_field(enemy_fh_sh_grid, "阻止値成長（1Lvあたり成長値）", b, "enemy_full_heal_block_growth", 0.0, 999999.0, 0.5)
		_add_string_option_field_stacked(enemy_fh_sh_grid, "敵HP全回復アニメ", b, "enemy_full_heal_animation_set_id", anim_set_entries, "なし（未設定）")
		_add_int_field(enemy_fh_sh_grid, "シールド値（0以下=シールドなし）", b, "enemy_shield_max", 0, 999)
		_add_string_option_field_stacked(enemy_fh_sh_grid, "敵シールド破壊時付与状態（耐性無視・確定付与）", b, "enemy_shield_break_status_id", all_status_entries, "なし（付与なし）")
		_add_string_option_field_stacked(enemy_fh_sh_grid, "シールド破壊アニメ", b, "enemy_shield_break_animation_set_id", anim_set_entries, "なし（未設定）")

	var start_st_grid := _create_section_grid(_battler_basic_box, "戦闘開始時状態付与（複数選択可・永続／通常解除や自動解除フラグで解除可）", 3)
	_add_string_array_checkboxes(start_st_grid, b, "battle_start_status_ids", _get_status_entries())

	# --- サブタブ2: 能力値・成長率 ---
	var stat_grid := _create_section_grid(_battler_stats_box, "基礎能力値（Lv1基準）", 2)
	_add_int_field(stat_grid, "最大HP", b, "max_hp", 1, 999999)
	_add_int_field(stat_grid, "最大MP", b, "max_mp", 0, 99999)
	_add_int_field(stat_grid, "最大TP", b, "max_tp", 0, 9999)
	_add_int_field(stat_grid, "初期TP", b, "initial_tp", 0, 9999)
	_add_int_field(stat_grid, "攻撃力", b, "attack", 0, 9999)
	_add_int_field(stat_grid, "防御力", b, "defense", 0, 9999)
	_add_int_field(stat_grid, "魔法力", b, "magic_attack", 0, 9999)
	_add_int_field(stat_grid, "抵抗力", b, "magic_defense", 0, 9999)
	_add_int_field(stat_grid, "素早さ", b, "agility", 1, 9999)
	_add_int_field(stat_grid, "カスタム能力値1", b, "custom_stat_1", -9999, 9999)
	_add_int_field(stat_grid, "カスタム能力値2", b, "custom_stat_2", -9999, 9999)
	_add_int_field(stat_grid, "カスタム能力値3", b, "custom_stat_3", -9999, 9999)
	_add_int_field(stat_grid, "カスタム能力値4", b, "custom_stat_4", -9999, 9999)
	_add_int_field(stat_grid, "カスタム能力値5", b, "custom_stat_5", -9999, 9999)

	var growth_grid := _create_section_grid(_battler_stats_box, "1レベルあたりの成長率（小数点指定）", 2)
	_add_float_field(growth_grid, "最大HP成長率", b, "max_hp_growth", 0.0, 9999.0, 0.01)
	_add_float_field(growth_grid, "最大MP成長率", b, "max_mp_growth", 0.0, 999.0, 0.01)
	_add_float_field(growth_grid, "攻撃力成長率", b, "attack_growth", 0.0, 999.0, 0.01)
	_add_float_field(growth_grid, "防御力成長率", b, "defense_growth", 0.0, 999.0, 0.01)
	_add_float_field(growth_grid, "魔法力成長率", b, "magic_attack_growth", 0.0, 999.0, 0.01)
	_add_float_field(growth_grid, "抵抗力成長率", b, "magic_defense_growth", 0.0, 999.0, 0.01)
	_add_float_field(growth_grid, "素早さ成長率", b, "agility_growth", 0.0, 999.0, 0.01)
	_add_float_field(growth_grid, "カスタム1成長率", b, "custom_stat_1_growth", -999.0, 999.0, 0.01)
	_add_float_field(growth_grid, "カスタム2成長率", b, "custom_stat_2_growth", -999.0, 999.0, 0.01)
	_add_float_field(growth_grid, "カスタム3成長率", b, "custom_stat_3_growth", -999.0, 999.0, 0.01)
	_add_float_field(growth_grid, "カスタム4成長率", b, "custom_stat_4_growth", -999.0, 999.0, 0.01)
	_add_float_field(growth_grid, "カスタム5成長率", b, "custom_stat_5_growth", -999.0, 999.0, 0.01)

	# --- サブタブ3: 各種率・耐性・スキル ---
	var phys_grid := _create_section_grid(_battler_rates_box, "物理攻撃のみに影響する率", 2)
	_add_float_field(phys_grid, "命中率", b, "hit_rate", 0.0, 2.0, 0.01)
	_add_float_field(phys_grid, "回避率", b, "evasion_rate", 0.0, 1.0, 0.01)
	_add_float_field(phys_grid, "クリティカル率", b, "critical_rate", 0.0, 1.0, 0.01)
	_add_float_field(phys_grid, "ガード率", b, "guard_rate", 0.0, 1.0, 0.01)

	var eff_grid := _create_section_grid(_battler_rates_box, "ダメージ・回復・アイテム・HP/MP/TP軽減・TPチャージ増加率", 2)
	_add_float_field(eff_grid, "与物理ダメージ増加率", b, "physical_damage_bonus_rate", -0.9, 10.0, 0.01)
	_add_float_field(eff_grid, "与魔法ダメージ増加率", b, "magic_damage_bonus_rate", -0.9, 10.0, 0.01)
	_add_float_field(eff_grid, "与回復量増加率", b, "heal_bonus_rate", -0.9, 10.0, 0.01)
	_add_float_field(eff_grid, "与アイテム効果増加率", b, "item_effect_rate", -1.0, 10.0, 0.01)
	_add_tags_field(eff_grid, "消費ポイント減少タグ（空欄=全スキル）", b, "cost_reduction_tags")
	_add_float_field(eff_grid, "消費HP減少率", b, "hp_cost_reduction_rate", 0.0, 1.0, 0.01)
	_add_float_field(eff_grid, "消費MP減少率", b, "mp_cost_reduction_rate", 0.0, 1.0, 0.01)
	_add_float_field(eff_grid, "消費TP減少率", b, "tp_cost_reduction_rate", 0.0, 1.0, 0.01)
	_add_float_field(eff_grid, "TPチャージ増加率", b, "tp_charge_rate", -1.0, 10.0, 0.01)

	var refl_act_grid := _create_section_grid(_battler_rates_box, "スキル反射率・行動回数追加（状態異常DBと同様仕様）", 2)
	_add_float_field(refl_act_grid, "物理スキル反射率", b, "physical_skill_reflect_rate", 0.0, 1.0, 0.05)
	_add_float_field(refl_act_grid, "魔法スキル反射率", b, "magic_skill_reflect_rate", 0.0, 1.0, 0.05)
	_add_float_field(refl_act_grid, "追加行動確率 (0.0～1.0)", b, "extra_action_chance", 0.0, 1.0, 0.05, _update_battler_action_preview.bind(b))
	_add_int_field(refl_act_grid, "確率判定回数", b, "extra_action_roll_count", 0, 10, _update_battler_action_preview.bind(b))
	_add_int_field(refl_act_grid, "確定増加回数", b, "extra_action_guaranteed", 0, 10, _update_battler_action_preview.bind(b))
	_battler_action_preview_label = Label.new()
	_configure_wrapping_label(_battler_action_preview_label)
	_battler_action_preview_label.modulate = Color(0.55, 0.85, 1.0)
	_battler_rates_box.add_child(_battler_action_preview_label)
	_update_battler_action_preview(b)

	var tag_grid := _create_section_grid(_battler_rates_box, "タグ（スキル判定・味方装備可能判定）", 2)
	_add_tags_field(tag_grid, "スキルタグ（カンマ区切り）", b, "skill_tags")
	if b.is_ally:
		_add_tags_field(tag_grid, "装備タグ（味方のみ・カンマ区切り）", b, "equipment_tags")

	var atk_elem_grid := _create_section_grid(_battler_rates_box, "通常攻撃時の属性（複数選択可）", 3)
	_add_string_array_checkboxes(atk_elem_grid, b, "attack_element_ids", _get_element_entries())

	_build_status_inflict_list_section(
		_battler_rates_box,
		"通常攻撃時に付与する状態（複数設定可・持続ターン0=基本値使用）",
		b,
		"attack_status_inflicts",
		"_rebuild_battler_detail"
	)

	var elem_pow_grid := _create_section_grid(_battler_rates_box, "属性威力上昇率（複数設定可）", 2)
	_add_dictionary_rate_fields(elem_pow_grid, b, "element_power_bonuses", _get_element_entries(), -0.9, 5.0)

	var elem_res_grid := _create_section_grid(_battler_rates_box, "属性耐性（複数設定可: 0.5=半減, 1.0=無効, -0.5=弱点）", 2)
	_add_dictionary_rate_fields(elem_res_grid, b, "element_resistances", _get_element_entries(), -2.0, 3.0)

	var status_res_grid := _create_section_grid(_battler_rates_box, "状態異常耐性（不利な状態異常のみ影響: 0.5=半減, 1.0=無効, -0.5=弱点）", 2)
	_add_dictionary_rate_fields(status_res_grid, b, "status_resistances", _get_debuff_status_entries(), -2.0, 1.0)

	if b.is_ally:
		_build_learnable_skills_section(_battler_rates_box, b)
		_build_learnable_masteries_section(_battler_rates_box, b)
		_build_jammer_list_section(
			_battler_rates_box,
			"ジャマー（カウンター／追撃／割り込み・複数登録可）",
			b,
			"jammers",
			"_rebuild_battler_detail"
		)
		_build_battler_job_section(_battler_rates_box, b)
	else:
		var skill_grid := _create_section_grid(_battler_rates_box, "習得パッシブ（パッシブスキルのみ・複数選択可）", 3)
		_add_string_array_checkboxes(skill_grid, b, "skill_ids", _get_passive_skill_entries())
		_build_jammer_list_section(
			_battler_rates_box,
			"ジャマー（カウンター／追撃／割り込み・複数登録可）",
			b,
			"jammers",
			"_rebuild_battler_detail"
		)
		_build_enemy_action_patterns_section(_battler_rates_box, b)

	_is_rebuilding = false



func _format_comma_int(value: int) -> String:
	var neg := value < 0
	var s := str(absi(value))
	var out := ""
	var n := s.length()
	for i in range(n):
		if i > 0 and (n - i) % 3 == 0:
			out += ","
		out += s[i]
	return ("-" + out) if neg else out


func _update_exp_preview(b: BattlerData) -> void:
	if _exp_preview_label == null or b == null:
		return
	var row1_parts: PackedStringArray = PackedStringArray()
	for lv in range(1, 6):
		row1_parts.push_back("Lv%d=>Lv%d: %s" % [lv, lv + 1, _format_comma_int(b.calculate_required_exp(lv))])
	var row2_parts: PackedStringArray = PackedStringArray([
		"Lv98=>Lv99: %s" % _format_comma_int(b.calculate_required_exp(98)),
		"Lv998=>Lv999: %s" % _format_comma_int(b.calculate_required_exp(998)),
		"Lv9998=>Lv9999: %s" % _format_comma_int(b.calculate_required_exp(9998)),
	])
	_exp_preview_label.text = "  必要EXPプレビュー: " + " / ".join(row1_parts) + "\n  必要EXPプレビュー(高Lv): " + " / ".join(row2_parts)

	if _cumulative_exp_preview_label != null:
		var cum_parts: PackedStringArray = PackedStringArray([
			"Lv98=>Lv99: %s" % _format_comma_int(b.calculate_cumulative_exp(99)),
			"Lv998=>Lv999: %s" % _format_comma_int(b.calculate_cumulative_exp(999)),
			"Lv9998=>Lv9999: %s" % _format_comma_int(b.calculate_cumulative_exp(9999)),
		])
		_cumulative_exp_preview_label.text = "  累計EXPプレビュー: " + " / ".join(cum_parts)


func _update_reward_preview(b: BattlerData) -> void:
	if _battler_reward_preview_label == null or b == null:
		return
	var lv := b.level
	_battler_reward_preview_label.text = "  現在Lv.%d の撃破報酬: %d EXP / %d G（基礎 + 係数A×Lv² + 係数B×Lv）" % [
		lv,
		b.calculate_reward_exp(lv),
		b.calculate_reward_gold(lv),
	]


func _update_battler_action_preview(b: BattlerData) -> void:
	if _battler_action_preview_label == null or b == null:
		return
	var min_act := 1 + b.extra_action_guaranteed
	var max_act := min_act + (b.extra_action_roll_count if b.extra_action_chance > 0.0 else 0)
	_battler_action_preview_label.text = "  → 基礎行動回数プレビュー: %d ～ %d 回行動" % [min_act, max_act]


func _build_status_inflict_list_section(
		parent: VBoxContainer,
		title: String,
		target: Object,
		prop_name: String,
		rebuild_method: String) -> void:
	var header_row := HBoxContainer.new()
	parent.add_child(header_row)

	var header := Label.new()
	header.text = "■ " + title
	_configure_wrapping_label(header)
	header.add_theme_color_override("font_color", Color(0.45, 0.78, 0.98))
	header_row.add_child(header)

	var add_btn := Button.new()
	add_btn.text = "付与状態を追加"
	add_btn.pressed.connect(func() -> void:
		var entry := StatusInflictEntry.new()
		var st_entries := _get_status_entries()
		if not st_entries.is_empty():
			entry.status_id = st_entries[0]["id"]
		entry.chance = 0.5
		entry.duration_override = 0
		var arr: Array = target.get(prop_name).duplicate()
		arr.append(entry)
		target.set(prop_name, arr)
		_mark_dirty()
		call_deferred(rebuild_method)
	)
	header_row.add_child(add_btn)

	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	panel.add_child(vbox)

	var entries: Array = target.get(prop_name)
	if entries.is_empty():
		var empty := Label.new()
		empty.text = "（設定なし）"
		vbox.add_child(empty)
		return

	var status_entries := _get_status_entries()
	for i in range(entries.size()):
		var entry: StatusInflictEntry = entries[i]
		if entry == null:
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		vbox.add_child(row)

		var opt := OptionButton.new()
		_configure_wrapping_option_button(opt, true)
		var ids := PackedStringArray()
		var sel := 0
		for j in range(status_entries.size()):
			var sid: String = status_entries[j]["id"]
			ids.push_back(sid)
			opt.add_item("%s (%s)" % [status_entries[j]["name"], sid], j)
			if sid == entry.status_id:
				sel = j
		if not ids.is_empty():
			opt.select(sel)
		opt.item_selected.connect(func(sel_idx: int) -> void:
			if _is_rebuilding:
				return
			if sel_idx >= 0 and sel_idx < ids.size():
				entry.status_id = ids[sel_idx]
				_mark_dirty()
		)
		row.add_child(opt)

		var ch_lbl := Label.new()
		ch_lbl.text = "付与率"
		row.add_child(ch_lbl)

		var ch_spin := SpinBox.new()
		ch_spin.min_value = 0.0
		ch_spin.max_value = 1.0
		ch_spin.step = 0.05
		ch_spin.custom_minimum_size = Vector2(90, 0)
		ch_spin.value = entry.chance
		ch_spin.value_changed.connect(func(v: float) -> void:
			if _is_rebuilding:
				return
			entry.chance = v
			_mark_dirty()
		)
		row.add_child(ch_spin)

		var dur_lbl := Label.new()
		dur_lbl.text = "ターン上書き(0=基本)"
		row.add_child(dur_lbl)

		var dur_spin := SpinBox.new()
		dur_spin.min_value = 0
		dur_spin.max_value = 99
		dur_spin.step = 1
		dur_spin.rounded = true
		dur_spin.custom_minimum_size = Vector2(80, 0)
		dur_spin.value = entry.duration_override
		dur_spin.value_changed.connect(func(v: float) -> void:
			if _is_rebuilding:
				return
			entry.duration_override = int(round(v))
			_mark_dirty()
		)
		row.add_child(dur_spin)

		var del_btn := Button.new()
		del_btn.text = "削除"
		var idx_to_del := i
		del_btn.pressed.connect(func() -> void:
			var arr: Array = target.get(prop_name).duplicate()
			if idx_to_del >= 0 and idx_to_del < arr.size():
				arr.remove_at(idx_to_del)
				target.set(prop_name, arr)
				_mark_dirty()
				call_deferred(rebuild_method)
		)
		row.add_child(del_btn)


func _build_status_remove_list_section(
		parent: VBoxContainer,
		title: String,
		target: Object,
		prop_name: String,
		rebuild_method: String) -> void:
	var header_row := HBoxContainer.new()
	parent.add_child(header_row)

	var header := Label.new()
	header.text = "■ " + title
	_configure_wrapping_label(header)
	header.add_theme_color_override("font_color", Color(0.45, 0.78, 0.98))
	header_row.add_child(header)

	var add_btn := Button.new()
	add_btn.text = "解除状態を追加"
	add_btn.pressed.connect(func() -> void:
		var entry := StatusRemoveEntry.new()
		var st_entries := _get_status_entries()
		if not st_entries.is_empty():
			entry.status_id = st_entries[0]["id"]
		entry.chance = 1.0
		var arr: Array = target.get(prop_name).duplicate()
		arr.append(entry)
		target.set(prop_name, arr)
		_mark_dirty()
		call_deferred(rebuild_method)
	)
	header_row.add_child(add_btn)

	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	panel.add_child(vbox)

	var entries: Array = target.get(prop_name)
	if entries.is_empty():
		var empty := Label.new()
		empty.text = "（設定なし）"
		vbox.add_child(empty)
		return

	var status_entries := _get_status_entries()
	for i in range(entries.size()):
		var entry: StatusRemoveEntry = entries[i]
		if entry == null:
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		vbox.add_child(row)

		var opt := OptionButton.new()
		_configure_wrapping_option_button(opt, true)
		var ids := PackedStringArray()
		var sel := 0
		for j in range(status_entries.size()):
			var sid: String = status_entries[j]["id"]
			ids.push_back(sid)
			opt.add_item("%s (%s)" % [status_entries[j]["name"], sid], j)
			if sid == entry.status_id:
				sel = j
		if not ids.is_empty():
			opt.select(sel)
		opt.item_selected.connect(func(sel_idx: int) -> void:
			if _is_rebuilding:
				return
			if sel_idx >= 0 and sel_idx < ids.size():
				entry.status_id = ids[sel_idx]
				_mark_dirty()
		)
		row.add_child(opt)

		var ch_lbl := Label.new()
		ch_lbl.text = "解除率"
		row.add_child(ch_lbl)

		var ch_spin := SpinBox.new()
		ch_spin.min_value = 0.0
		ch_spin.max_value = 1.0
		ch_spin.step = 0.05
		ch_spin.custom_minimum_size = Vector2(90, 0)
		ch_spin.value = entry.chance
		ch_spin.value_changed.connect(func(v: float) -> void:
			if _is_rebuilding:
				return
			entry.chance = v
			_mark_dirty()
		)
		row.add_child(ch_spin)

		var del_btn := Button.new()
		del_btn.text = "削除"
		var idx_to_del := i
		del_btn.pressed.connect(func() -> void:
			var arr: Array = target.get(prop_name).duplicate()
			if idx_to_del >= 0 and idx_to_del < arr.size():
				arr.remove_at(idx_to_del)
				target.set(prop_name, arr)
				_mark_dirty()
				call_deferred(rebuild_method)
		)
		row.add_child(del_btn)


# ============================================================================
# スキルDB 編集
# ============================================================================

func _refresh_skill_list() -> void:
	if _skill_list == null:
		return
	_skill_list.clear()
	for s in _skill_db.skills:
		if s == null:
			continue
		var prefix := "[パッシブ] " if s.action_type == 8 else ""
		_skill_list.add_item("%s%s (%s)" % [prefix, s.display_name, s.skill_id])

	if _skill_db.skills.is_empty():
		_selected_skill_idx = -1
	else:
		_selected_skill_idx = clampi(_selected_skill_idx, 0, _skill_db.skills.size() - 1)
		_skill_list.select(_selected_skill_idx)


func _on_add_skill() -> void:
	var s := SkillData.new()
	var idx := _skill_db.skills.size() + 1
	s.skill_id = "skill_%d" % idx
	s.display_name = "新規スキル%d" % idx
	var arr := _skill_db.skills.duplicate()
	arr.append(s)
	_skill_db.skills = arr
	_selected_skill_idx = arr.size() - 1
	_mark_dirty()
	_refresh_skill_list()
	_rebuild_skill_detail()


func _on_dup_skill() -> void:
	if _selected_skill_idx < 0 or _selected_skill_idx >= _skill_db.skills.size():
		return
	var src: SkillData = _skill_db.skills[_selected_skill_idx]
	if src == null:
		return
	var copy: SkillData = src.duplicate(true)
	copy.skill_id = src.skill_id + "_copy"
	copy.display_name = src.display_name + " (コピー)"
	var arr := _skill_db.skills.duplicate()
	arr.append(copy)
	_skill_db.skills = arr
	_selected_skill_idx = arr.size() - 1
	_mark_dirty()
	_refresh_skill_list()
	_rebuild_skill_detail()


func _on_del_skill() -> void:
	if _selected_skill_idx < 0 or _selected_skill_idx >= _skill_db.skills.size():
		return
	var arr := _skill_db.skills.duplicate()
	arr.remove_at(_selected_skill_idx)
	_skill_db.skills = arr
	_selected_skill_idx = mini(_selected_skill_idx, arr.size() - 1)
	_mark_dirty()
	_refresh_skill_list()
	_rebuild_skill_detail()


func _rebuild_skill_detail() -> void:
	_is_rebuilding = true
	_clear_children(_skill_detail_box)

	if _selected_skill_idx < 0 or _selected_skill_idx >= _skill_db.skills.size():
		if _skill_detail_tabs != null:
			_skill_detail_tabs.set_tab_hidden(1, true)
			_skill_detail_tabs.current_tab = 0
		if _skill_profile_editor != null:
			_skill_profile_editor.bind_profile(null, _element_db, _status_db)
		_is_rebuilding = false

		return

	var s: SkillData = _skill_db.skills[_selected_skill_idx]
	if s == null:
		if _skill_detail_tabs != null:
			_skill_detail_tabs.set_tab_hidden(1, true)
			_skill_detail_tabs.current_tab = 0
		if _skill_profile_editor != null:
			_skill_profile_editor.bind_profile(null, _element_db, _status_db)
		_is_rebuilding = false

		return

	var is_passive: bool = (s.action_type == 8)

	var id_grid := _create_section_grid(_skill_detail_box, "スキル基本情報", 2)
	_add_text_field(id_grid, "スキルID", s, "skill_id", _refresh_skill_list)
	_add_text_field(id_grid, "表示名", s, "display_name", _refresh_skill_list)
	_add_enum_field(id_grid, "行動種別", s, "action_type", ACTION_TYPE_OPTIONS, func() -> void:
		_refresh_skill_list()
		call_deferred("_rebuild_skill_detail")
	)

	_add_icon_reference_section(_skill_detail_box, s)

	var desc_grid := _create_section_grid(_skill_detail_box, "説明文", 1)
	_add_multiline_text_field_stacked(desc_grid, "説明文（改行で複数行設定可）", s, "description", "スキルの説明文を入力（Enterで改行）")

	if is_passive:
		if s.stat_changes == null:
			s.stat_changes = StatModifierProfile.new()
		_skill_detail_tabs.set_tab_hidden(1, false)
		_skill_profile_editor.bind_profile(s.stat_changes, _element_db, _status_db, true, _equipment_slot_db, _skill_db, _se_db)

		var p_disp_grid := _create_section_grid(_skill_detail_box, "表示設定（パッシブのみ）", 1)
		_add_bool_field(p_disp_grid, "非表示フラグ（スキル一覧等に非表示）", s, "is_hidden")

		var p_cond_grid := _create_section_grid(_skill_detail_box, "パッシブ発動条件（所持者が非合致時は効果無効・汎用条件DBから選択・パッシブのみ）", 1)
		_add_string_option_field_stacked(p_cond_grid, "パッシブ発動条件（空欄=常時発動）", s, "passive_condition_id", _get_condition_entries(), "なし（常時発動）")

		var p_prio_grid := _create_section_grid(_skill_detail_box, "パッシブ効果優先度設定（パッシブのみ）", 2)
		_add_int_field(p_prio_grid, "効果優先度（高い順に計算・状態異常と統合）", s, "effect_priority", -9999, 9999)

		var p_tag_grid := _create_section_grid(_skill_detail_box, "スキルタグ（汎用条件判定等で使用・パッシブのみ）", 1)
		_add_tags_field(p_tag_grid, "スキルタグ（カンマ区切り）", s, "skill_tags")

		var p_slot_grid := _create_section_grid(_skill_detail_box, "スキルスロット制・CP設定（パッシブのみ）", 2)
		_add_bool_field(p_slot_grid, "スキルセット不要（ONでスロット消費せず常時発動・セット不可）", s, "no_skill_slot_required")
		_add_int_field(p_slot_grid, "必要CP（スキルスロットセット時の消費CP）", s, "required_cp", 0, 99999)

		var p_forbid_grid := _create_section_grid(_skill_detail_box, "スキルセット禁止タグ（同じタグのスキル/パッシブは同時セット不可・パッシブのみ）", 1)
		_add_tags_field(p_forbid_grid, "スキルセット禁止タグ（カンマ区切り・ステータス変化のスキルタグと同書式）", s, "skill_slot_forbid_tags")

		_build_passive_required_jobs_section(_skill_detail_box, s)

		_build_jammer_list_section(
			_skill_detail_box,
			"ジャマー（カウンター／追撃／割り込み・複数登録可・パッシブのみ）",
			s,
			"jammers",
			"_rebuild_skill_detail"
		)

		var passive_note := Label.new()
		passive_note.text = "※パッシブスキルはスキル画面から使用できませんが、習得していて発動条件を満たす間は常時効果が発動します。\n※パッシブの具体的な効果は上の「ステータス変化」タブ（状態異常・装備と同一定義）で設定してください。"
		passive_note.modulate = Color(0.55, 0.88, 0.72)
		passive_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_skill_detail_box.add_child(passive_note)

		_is_rebuilding = false

		return

	_skill_detail_tabs.set_tab_hidden(1, true)
	if _skill_detail_tabs.current_tab == 1:
		_skill_detail_tabs.current_tab = 0
	_skill_profile_editor.bind_profile(null, _element_db, _status_db, false, _equipment_slot_db)

	var use_msg_grid := _create_section_grid(_skill_detail_box, "使用時文章", 1)
	# 要望: スキルの使用時文章は1行目に項目名、2行目に入力欄の2段表示
	_add_text_field_stacked(use_msg_grid, "使用時文章（%1=スキル名, %2=発動者）", s, "use_message", Callable(), "例: %2 の %1！")

	var cond_entries := _get_condition_entries()
	var skill_entries := _get_skill_entries()

	var base_flags_grid := _create_section_grid(_skill_detail_box, "スキル基本フラグ", 2)
	_add_bool_field(base_flags_grid, "自分への状態付与の耐性無視（自身付与時は耐性・弱点倍率を1.0固定）", s, "ignore_self_status_resistance")
	_add_bool_field(base_flags_grid, "ジャマー除外（ON時はいかなるジャマーも反応しない）", s, "exclude_from_jammer")
	_add_bool_field(base_flags_grid, "ものまね除外（ものまね対象外にする）", s, "exclude_from_mimic")
	_add_bool_field(base_flags_grid, "スキルラーニング除外（ラーニング不可にする）", s, "exclude_from_skill_learning")

	var target_grid := _create_section_grid(_skill_detail_box, "対象", 2)
	_add_enum_field(target_grid, "ターゲット範囲（全18種）", s, "target_scope", TARGET_SCOPE_OPTIONS)
	_add_string_option_field_stacked(target_grid, "対象全体化条件（発動者合致で全体化）", s, "aoe_condition_id", cond_entries, "なし")

	var timing_grid := _create_section_grid(_skill_detail_box, "発動条件・タイミング", 2)
	_add_string_option_field_stacked(timing_grid, "スキル表示条件（非合致時はスキル一覧に非表示）", s, "display_condition_id", cond_entries, "なし（常時表示）")
	_add_string_option_field_stacked(timing_grid, "使用条件（発動者非合致で使用不可）", s, "use_condition_id", cond_entries, "なし")
	_add_bool_field(timing_grid, "オートコマンドで使用禁止", s, "forbid_auto_command")
	_add_int_field(timing_grid, "行動優先度（素早さより優先）", s, "action_priority", -999, 999)
	_add_bool_field(timing_grid, "発動タイミング: 移動時", s, "usable_on_map")
	_add_bool_field(timing_grid, "発動タイミング: 戦闘時", s, "usable_in_battle")
	_add_bool_field(timing_grid, "発動タイミング: テスト時限定", s, "usable_in_test_only")
	_add_bool_field(timing_grid, "発動者行動消去（当ターン内の残り行動回数を消去）", s, "clear_actor_remaining_actions")

	var cost_grid := _create_section_grid(_skill_detail_box, "消費HP・消費MP・消費TP・消費所持金・消費率無視・獲得TP", 2)
	_add_tags_field(cost_grid, "消費ポイント減少タグ（カンマ区切り）", s, "cost_reduction_tags")
	_add_float_field(cost_grid, "獲得TP（小数点可）", s, "tp_gain", 0.0, 999.0, 0.1)
	_add_int_field(cost_grid, "消費HP（固定値）", s, "hp_cost", 0, 999999)
	_add_float_field(cost_grid, "消費HP（現在HP割合: 0.1=10%）", s, "hp_cost_current_rate", 0.0, 1.0, 0.01)
	_add_float_field(cost_grid, "消費HP（最大HP割合: 0.1=10%）", s, "hp_cost_max_rate", 0.0, 1.0, 0.01)
	_add_int_field(cost_grid, "消費HP 最低消費量（0=指定なし）", s, "hp_cost_min", 0, 999999)
	_add_int_field(cost_grid, "消費HP 最大消費量（0=指定なし）", s, "hp_cost_max", 0, 999999)
	_add_int_field(cost_grid, "消費MP（固定値）", s, "mp_cost", 0, 9999)
	_add_float_field(cost_grid, "消費MP（現在MP割合）", s, "mp_cost_current_rate", 0.0, 1.0, 0.01)
	_add_float_field(cost_grid, "消費MP（最大MP割合）", s, "mp_cost_max_rate", 0.0, 1.0, 0.01)
	_add_int_field(cost_grid, "消費MP 最低消費量（0=指定なし）", s, "mp_cost_min", 0, 9999)
	_add_int_field(cost_grid, "消費MP 最大消費量（0=指定なし）", s, "mp_cost_max", 0, 9999)
	_add_float_field(cost_grid, "消費TP（固定値）", s, "tp_cost", 0.0, 9999.0, 0.1)
	_add_float_field(cost_grid, "消費TP（現在TP割合）", s, "tp_cost_current_rate", 0.0, 1.0, 0.01)
	_add_float_field(cost_grid, "消費TP（最大TP割合）", s, "tp_cost_max_rate", 0.0, 1.0, 0.01)
	_add_float_field(cost_grid, "消費TP 最低消費量（0=指定なし）", s, "tp_cost_min", 0.0, 9999.0, 0.5)
	_add_float_field(cost_grid, "消費TP 最大消費量（0=指定なし）", s, "tp_cost_max", 0.0, 9999.0, 0.5)
	_add_int_field(cost_grid, "消費所持金（固定値 G）", s, "gold_cost", 0, 99999999)
	_add_float_field(cost_grid, "消費所持金（所持金割合: 0.1=10%）", s, "gold_cost_rate", 0.0, 1.0, 0.01)
	_add_int_field(cost_grid, "消費所持金 最低消費量（0=指定なし）", s, "gold_cost_min", 0, 99999999)
	_add_int_field(cost_grid, "消費所持金 最大消費量（0=指定なし）", s, "gold_cost_max", 0, 99999999)
	_add_string_option_field(cost_grid, "消費変数（参照元: 通常変数名DB）", s, "var_cost_key", _get_int_var_entries(), "なし（消費しない）")
	_add_int_field(cost_grid, "消費変数（固定値）", s, "var_cost", 0, 99999999)
	_add_float_field(cost_grid, "消費変数（現在値割合: 0.1=10%）", s, "var_cost_rate", 0.0, 1.0, 0.01)
	_add_int_field(cost_grid, "消費変数 最低消費量（0=指定なし）", s, "var_cost_min", 0, 99999999)
	_add_int_field(cost_grid, "消費変数 最大消費量（0=指定なし）", s, "var_cost_max", 0, 99999999)
	_add_bool_field(cost_grid, "HP消費率無視（HP消費減少率に影響しない）", s, "ignore_hp_cost_rate")
	_add_bool_field(cost_grid, "MP消費率無視（MP消費減少率に影響しない）", s, "ignore_mp_cost_rate")
	_add_bool_field(cost_grid, "TP消費率無視（TP消費減少率に影響しない）", s, "ignore_tp_cost_rate")

	_build_item_cost_list_section(
		_skill_detail_box,
		"消費アイテム（複数設定可：アイテムIDと消費数のペア）",
		s,
		"item_costs",
		"_rebuild_skill_detail"
	)

	var cd_grid := _create_section_grid(_skill_detail_box, "クールタイム（タグ一致で一括適用・空欄で個別適用）", 2)
	_add_int_field(cd_grid, "クールタイム（ターン数）", s, "cooldown_turns", 0, 99)
	if s.action_type != SkillData.ACTION_TYPE_PASSIVE and s.action_type != SkillData.ACTION_TYPE_ITEM:
		_add_int_field(cd_grid, "クールタイム（戦闘回数 / 0=なし, 1=1戦闘1回, 2〜9=N戦闘に1回）", s, "battle_cooldown", 0, 9)
	_add_int_field(cd_grid, "開始時クールタイム（戦闘開始時ターン数）", s, "initial_cooldown_turns", 0, 99)
	_add_text_field_stacked(cd_grid, "クールタイムタグ", s, "cooldown_tag", Callable(), "例: heavy_slash（空欄=個別）")

	var reserve_grid := _create_section_grid(_skill_detail_box, "発動予約", 2)
	_add_string_option_field_stacked(reserve_grid, "発動予約スキル（指定ターン後に発動）", s, "reserved_skill_id", skill_entries, "なし（予約なし）")
	_add_int_field(reserve_grid, "発動予約ターン（0以下は無効）", s, "reserved_skill_turns", 0, 99)

	var tag_grid := _create_section_grid(_skill_detail_box, "スキルタグ（使用可否・命中可否判定用）", 1)
	_add_tags_field(tag_grid, "スキルタグ（カンマ区切り）", s, "skill_tags")

	if s.action_type != SkillData.ACTION_TYPE_ITEM and s.action_type <= SkillData.ACTION_TYPE_PASSIVE:
		var slot_grid := _create_section_grid(_skill_detail_box, "スキルスロット制・CP設定（使用スキル）", 2)
		_add_bool_field(slot_grid, "スキルセット不要（ONでスロット消費せず常時使用可能・セット不可）", s, "no_skill_slot_required")
		_add_int_field(slot_grid, "必要CP（スキルスロットセット時の消費CP）", s, "required_cp", 0, 99999)
		var forbid_grid := _create_section_grid(_skill_detail_box, "スキルセット禁止タグ（同じタグのスキル/パッシブは同時セット不可）", 1)
		_add_tags_field(forbid_grid, "スキルセット禁止タグ（カンマ区切り・ステータス変化のスキルタグと同書式）", s, "skill_slot_forbid_tags")

	if s.action_type != SkillData.ACTION_TYPE_PASSIVE and s.action_type != SkillData.ACTION_TYPE_ITEM:
		var cutin_grid := _create_section_grid(_skill_detail_box, "カットイン", 1)
		_add_bool_field(cutin_grid, "カットイン使用（発動時に使用者の立ち絵カットインを表示）", s, "use_cutin")

	var anim_entries_section := _create_section_grid(_skill_detail_box, "アニメーション（Effekseer / アニメーションセット参照）", 1)
	_build_skill_animation_list_section(anim_entries_section, "アニメーション（複数設定可）", s, "animations", true)
	_build_skill_animation_list_section(anim_entries_section, "発動時発動側アニメーション（複数設定可）", s, "cast_actor_animations", false)
	_build_skill_animation_list_section(anim_entries_section, "発動時対象側アニメーション（複数設定可）", s, "cast_target_animations", false)

	var weapon_grid := _create_section_grid(_skill_detail_box, "武器影響（装備武器の特性反映・武器本数連撃）", 2)
	_add_bool_field(weapon_grid, "武器特性の影響を受ける（属性付与・状態付与・武器回避/ガード無視・武器吸収等）", s, "affected_by_weapon")
	_add_bool_field(weapon_grid, "武器の数だけ連撃を行う（素手時は1回扱い）", s, "repeat_by_weapon_count")

	var act_count_grid := _create_section_grid(_skill_detail_box, "発動回数", 2)
	_add_int_field(act_count_grid, "最低発動回数", s, "min_activations", 1, 20)
	_add_int_field(act_count_grid, "最大発動回数", s, "max_activations", 1, 20)
	_add_enum_field(act_count_grid, "追加発動用スキル種別", s, "extra_activation_skill_type", EXTRA_SKILL_TYPE_OPTIONS)

	var acc_grid := _create_section_grid(_skill_detail_box, "成功率・無視・計算上書き", 2)
	_add_string_option_field_stacked(acc_grid, "命中条件（対象者非合致で失敗）", s, "hit_condition_id", cond_entries, "なし")
	_add_bool_field(acc_grid, "対象状態無解除時無効（解除できる状態がない時、命中判定を失敗とみなす）", s, "invalid_if_no_status_removed")
	_add_float_field(acc_grid, "成功率 (1.0=100%)", s, "success_rate", 0.0, 2.0, 0.01)
	_add_bool_field(acc_grid, "命中率・回避率の影響を受ける", s, "affected_by_hit_rate")
	_add_bool_field(acc_grid, "回避率無視", s, "ignore_evasion")
	_add_bool_field(acc_grid, "ガード率無視（パッシブガード率）", s, "ignore_guard")
	_add_bool_field(acc_grid, "防御状態無視（防御コマンド・防御フラグ軽減を無視）", s, "ignore_guard_state")
	_add_bool_field(acc_grid, "対象側のかばう無視（敵対象のみ有効）", s, "ignore_target_cover")
	_add_string_option_field_stacked(acc_grid, "反射条件（対象者合致で反射）", s, "reflect_condition_id", cond_entries, "なし")

	var crit_grid := _create_section_grid(_skill_detail_box, "クリティカル", 2)
	_add_bool_field(crit_grid, "クリティカルあり", s, "can_critical")
	_add_float_field(crit_grid, "スキル固有クリティカル率 (0.0～1.0)", s, "skill_critical_rate", 0.0, 1.0, 0.01)

	var dmg_type_grid := _create_section_grid(_skill_detail_box, "ダメージ判定区分・発動者倍率参照", 2)
	_add_enum_field(
		dmg_type_grid,
		"ダメージ判定区分（防御・反射・ガード・回避）",
		s,
		"damage_type",
		DAMAGE_TYPE_OPTIONS,
		Callable(),
		"防御・判定側の攻撃区分を設定します。\n・攻撃/防御ステータス参照の既定値（魔法=魔法力/抵抗力、その他=攻撃力/防御力）\n・パッシブガード率（物理のみ）／回避係数／被物理・被魔法ダメージ軽減\n・反射・被弾/回避時解除・ジャマーの物理/魔法フィルタ判定"
	)
	_add_enum_field(
		dmg_type_grid,
		"発動者倍率の参照上書き（与ダメ・回復・アイテム）",
		s,
		"damage_rate_override",
		DAMAGE_RATE_OVERRIDE_OPTIONS,
		Callable(),
		"防御・反射・回避などの判定区分は変えずに、発動者側の倍率参照先（与物理/与魔法/与回復/与アイテム効果量）のみを上書きします。\n通常は「上書きなし」のままで問題ありません。"
	)
	var dmg_type_hint := Label.new()
	dmg_type_hint.text = "※「ダメージ判定区分」は防御・軽減・反射・ガード・回避の基準、「発動者倍率の参照上書き」は与ダメ/回復/アイテム倍率の参照先だけを変更します（通常は「上書きなし」）。"
	dmg_type_hint.add_theme_font_size_override("font_size", 12)
	dmg_type_hint.add_theme_color_override("font_color", Color(0.74, 0.84, 0.96))
	_configure_wrapping_label(dmg_type_hint)
	_skill_detail_box.add_child(dmg_type_hint)

	_build_stat_reference_list_section(
		_skill_detail_box,
		"攻撃力参照能力値（複数設定可・未設定時は種別既定能力値を参照）",
		s,
		"attack_stat_refs",
		"_rebuild_skill_detail"
	)
	if s.action_type != 3:
		_build_stat_reference_list_section(
			_skill_detail_box,
			"防御力参照能力値（複数設定可・未設定時は種別既定能力値を参照）",
			s,
			"defense_stat_refs",
			"_rebuild_skill_detail"
		)

	var hp_pow_grid := _create_section_grid(_skill_detail_box, "HP威力設定（攻撃力倍率・防御力倍率・固定ダメージ・割合威力・消費量倍率・特効・最大ダメージ）", 2)
	_add_int_field(hp_pow_grid, "固定ダメージ", s, "base_power", 0, 99999)
	_add_float_field(hp_pow_grid, "攻撃力倍率", s, "attack_power_multiplier", 0.0, 20.0, 0.05)
	if s.action_type != 3:
		_add_float_field(hp_pow_grid, "防御力倍率（1.0=通常, 0.0=防御無視）", s, "defense_power_multiplier", 0.0, 10.0, 0.05)
	_add_float_field(hp_pow_grid, "現在HP依存割合威力", s, "current_hp_power_rate", 0.0, 5.0, 0.01)
	_add_float_field(hp_pow_grid, "最大HP依存割合威力", s, "max_hp_power_rate", 0.0, 5.0, 0.01)
	_add_float_field(hp_pow_grid, "HPダメージ消費HP倍率", s, "hp_damage_consumed_hp_multiplier", 0.0, 100.0, 0.05)
	_add_float_field(hp_pow_grid, "HPダメージ消費MP倍率（例:マダンテ=3.0）", s, "hp_damage_consumed_mp_multiplier", 0.0, 100.0, 0.05)
	_add_float_field(hp_pow_grid, "HPダメージ消費TP倍率", s, "hp_damage_consumed_tp_multiplier", 0.0, 100.0, 0.05)
	_add_float_field(hp_pow_grid, "HPダメージ消費金額倍率", s, "hp_damage_consumed_gold_multiplier", 0.0, 100.0, 0.05)
	_add_float_field(hp_pow_grid, "HPダメージ消費変数値倍率", s, "hp_damage_consumed_var_multiplier", 0.0, 100.0, 0.05)
	_add_int_field(hp_pow_grid, "HPメタル系追加ダメージ量", s, "metal_bonus_hp_damage", -9999, 9999)
	_add_string_option_field_stacked(hp_pow_grid, "HP威力特効条件（対象者合致で威力増加）", s, "hp_effective_condition_id", cond_entries, "なし")
	_add_float_field(hp_pow_grid, "HP特効倍率（小数点）", s, "hp_effective_multiplier", 0.0, 20.0, 0.05)
	_add_int_field(hp_pow_grid, "最大ダメージ（0以下=指定なし）", s, "hp_max_damage", 0, 9999999)
	_add_float_field(hp_pow_grid, "HPダメージ分散率（0.2=±20%, 最大1.0）", s, "hp_damage_variance", 0.0, 1.0, 0.01)
	_add_float_field(hp_pow_grid, "HP与ダメージ吸収率（+吸収 / -反動）", s, "hp_damage_drain_rate", -10.0, 10.0, 0.05)
	_add_bool_field(hp_pow_grid, "最大HP超え回復許可（既に超過時は変動なし）", s, "allow_overheal_hp")
	_add_full_width_text_field_below_grid(hp_pow_grid, "HPダメージスクリプト（空欄で既存の設定を適用）", s, "hp_damage_script", "例: max(0, a.atk * atkrate - b.def * defrate)")
	if s.action_type == 3:
		var heal_note := Label.new()
		heal_note.text = "※行動種別が「回復」の場合、回復量は対象の防御力・抵抗力の影響を受けません。"
		_configure_wrapping_label(heal_note)
		heal_note.modulate = Color(0.60, 0.85, 0.98)
		_skill_detail_box.add_child(heal_note)

	var mp_pow_grid := _create_section_grid(_skill_detail_box, "MPダメージ / MP回復設定（すべて0で発動なし・消費量倍率・特効・最大ダメージ・分散率）", 2)
	_add_int_field(mp_pow_grid, "MP固定ダメージ", s, "mp_base_power", 0, 99999)
	_add_float_field(mp_pow_grid, "MP攻撃力倍率", s, "mp_attack_power_multiplier", 0.0, 20.0, 0.05)
	if s.action_type != 3:
		_add_float_field(mp_pow_grid, "MP防御力倍率", s, "mp_defense_power_multiplier", 0.0, 10.0, 0.05)
	_add_float_field(mp_pow_grid, "現在MP依存割合威力", s, "current_mp_power_rate", 0.0, 5.0, 0.01)
	_add_float_field(mp_pow_grid, "最大MP依存割合威力", s, "max_mp_power_rate", 0.0, 5.0, 0.01)
	_add_float_field(mp_pow_grid, "MPダメージ消費HP倍率", s, "mp_damage_consumed_hp_multiplier", 0.0, 100.0, 0.05)
	_add_float_field(mp_pow_grid, "MPダメージ消費MP倍率", s, "mp_damage_consumed_mp_multiplier", 0.0, 100.0, 0.05)
	_add_float_field(mp_pow_grid, "MPダメージ消費TP倍率", s, "mp_damage_consumed_tp_multiplier", 0.0, 100.0, 0.05)
	_add_float_field(mp_pow_grid, "MPダメージ消費金額倍率", s, "mp_damage_consumed_gold_multiplier", 0.0, 100.0, 0.05)
	_add_float_field(mp_pow_grid, "MPダメージ消費変数値倍率", s, "mp_damage_consumed_var_multiplier", 0.0, 100.0, 0.05)
	_add_int_field(mp_pow_grid, "MPメタル系追加ダメージ量", s, "metal_bonus_mp_damage", -9999, 9999)
	_add_string_option_field_stacked(mp_pow_grid, "MP威力特効条件（対象者合致で威力増加）", s, "mp_effective_condition_id", cond_entries, "なし")
	_add_float_field(mp_pow_grid, "MP特効倍率（小数点）", s, "mp_effective_multiplier", 0.0, 20.0, 0.05)
	_add_int_field(mp_pow_grid, "MP最大ダメージ（0以下=指定なし）", s, "mp_max_damage", 0, 9999999)
	_add_float_field(mp_pow_grid, "MPダメージ分散率（0.2=±20%, 最大1.0）", s, "mp_damage_variance", 0.0, 1.0, 0.01)
	_add_float_field(mp_pow_grid, "MP与ダメージ吸収率（+吸収 / -反動）", s, "mp_damage_drain_rate", -10.0, 10.0, 0.05)
	_add_bool_field(mp_pow_grid, "最大MP超え回復許可（既に超過時は変動なし）", s, "allow_overheal_mp")
	_add_full_width_text_field_below_grid(mp_pow_grid, "MPダメージスクリプト（空欄で既存の設定を適用）", s, "mp_damage_script", "例: max(0, a.mat * atkrate - b.mdf * defrate)")

	var tp_pow_grid := _create_section_grid(_skill_detail_box, "TPダメージ / TP回復設定（すべて0で発動なし・消費量倍率・特効・最大ダメージ・分散率）", 2)
	_add_int_field(tp_pow_grid, "TP固定ダメージ", s, "tp_base_power", 0, 9999)
	_add_float_field(tp_pow_grid, "TP攻撃力倍率", s, "tp_attack_power_multiplier", 0.0, 20.0, 0.05)
	if s.action_type != 3:
		_add_float_field(tp_pow_grid, "TP防御力倍率", s, "tp_defense_power_multiplier", 0.0, 10.0, 0.05)
	_add_float_field(tp_pow_grid, "現在TP依存割合威力", s, "current_tp_power_rate", 0.0, 5.0, 0.01)
	_add_float_field(tp_pow_grid, "最大TP依存割合威力", s, "max_tp_power_rate", 0.0, 5.0, 0.01)
	_add_float_field(tp_pow_grid, "TPダメージ消費HP倍率", s, "tp_damage_consumed_hp_multiplier", 0.0, 100.0, 0.05)
	_add_float_field(tp_pow_grid, "TPダメージ消費MP倍率", s, "tp_damage_consumed_mp_multiplier", 0.0, 100.0, 0.05)
	_add_float_field(tp_pow_grid, "TPダメージ消費TP倍率", s, "tp_damage_consumed_tp_multiplier", 0.0, 100.0, 0.05)
	_add_float_field(tp_pow_grid, "TPダメージ消費金額倍率", s, "tp_damage_consumed_gold_multiplier", 0.0, 100.0, 0.05)
	_add_float_field(tp_pow_grid, "TPダメージ消費変数値倍率", s, "tp_damage_consumed_var_multiplier", 0.0, 100.0, 0.05)
	_add_float_field(tp_pow_grid, "TPメタル系追加ダメージ量", s, "metal_bonus_tp_damage", -9999.0, 9999.0, 0.5)
	_add_string_option_field_stacked(tp_pow_grid, "TP威力特効条件（対象者合致で威力増加）", s, "tp_effective_condition_id", cond_entries, "なし")
	_add_float_field(tp_pow_grid, "TP特効倍率（小数点）", s, "tp_effective_multiplier", 0.0, 20.0, 0.05)
	_add_float_field(tp_pow_grid, "TP最大ダメージ（0以下=指定なし）", s, "tp_max_damage", 0.0, 99999.0, 0.5)
	_add_float_field(tp_pow_grid, "TPダメージ分散率（0.2=±20%, 最大1.0）", s, "tp_damage_variance", 0.0, 1.0, 0.01)
	_add_float_field(tp_pow_grid, "TP与ダメージ吸収率（+吸収 / -反動）", s, "tp_damage_drain_rate", -10.0, 10.0, 0.05)
	_add_bool_field(tp_pow_grid, "最大TP超え回復許可（既に超過時は変動なし）", s, "allow_overheal_tp")
	_add_full_width_text_field_below_grid(tp_pow_grid, "TPダメージスクリプト（空欄で既存の設定を適用）", s, "tp_damage_script", "例: max(0, a.atk * 0.5)")

	var cond_grid := _create_section_grid(_skill_detail_box, "耐性・弱点無視条件（汎用条件DBから選択）", 2)
	var always_on_cond_id: String = ConditionDatabase.get_always_on_condition_id()
	_add_string_option_field_stacked(cond_grid, "発動者属性耐性無視（耐性のみ無視・弱点は影響）", s, "ignore_element_resist_actor_condition_id", cond_entries, "なし", always_on_cond_id, "無条件ON")
	_add_string_option_field_stacked(cond_grid, "対象者属性耐性無視（耐性のみ無視・弱点は影響）", s, "ignore_element_resist_target_condition_id", cond_entries, "なし", always_on_cond_id, "無条件ON")
	_add_string_option_field_stacked(cond_grid, "発動者属性弱点無視（弱点のみ無視・耐性は影響）", s, "ignore_element_weakness_actor_condition_id", cond_entries, "なし", always_on_cond_id, "無条件ON")
	_add_string_option_field_stacked(cond_grid, "対象者属性弱点無視（弱点のみ無視・耐性は影響）", s, "ignore_element_weakness_target_condition_id", cond_entries, "なし", always_on_cond_id, "無条件ON")
	_add_string_option_field_stacked(cond_grid, "発動者状態耐性無視（耐性のみ無視・弱点は影響）", s, "ignore_status_resist_actor_condition_id", cond_entries, "なし", always_on_cond_id, "無条件ON")
	_add_string_option_field_stacked(cond_grid, "対象者状態耐性無視（耐性のみ無視・弱点は影響）", s, "ignore_status_resist_target_condition_id", cond_entries, "なし", always_on_cond_id, "無条件ON")
	_add_string_option_field_stacked(cond_grid, "発動者状態弱点無視（弱点のみ無視・耐性は影響）", s, "ignore_status_weakness_actor_condition_id", cond_entries, "なし", always_on_cond_id, "無条件ON")
	_add_string_option_field_stacked(cond_grid, "対象者状態弱点無視（弱点のみ無視・耐性は影響）", s, "ignore_status_weakness_target_condition_id", cond_entries, "なし", always_on_cond_id, "無条件ON")

	var elem_opt_grid := _create_section_grid(_skill_detail_box, "属性拡張オプション（反転・ランダム付与・耐性/威力無視・命中依存）", 2)
	_add_bool_field(elem_opt_grid, "属性耐性反転（属性倍率 1.0 を基準に反転）", s, "invert_element_resistance")
	_add_bool_field(elem_opt_grid, "ランダム属性フラグ（付与属性からランダム1個付与）", s, "random_element_flag")
	_add_bool_field(elem_opt_grid, "属性耐性影響なし（属性耐性・弱点を無視）", s, "ignore_element_resistance_always")
	_add_bool_field(elem_opt_grid, "属性威力影響なし（属性威力上昇率を無視）", s, "ignore_element_power_bonus")
	_add_bool_field(elem_opt_grid, "成功率属性耐性依存（命中率が属性耐性に影響）", s, "success_rate_depends_on_element_resistance")

	var elem_entries := _get_element_entries()
	var elem_grid := _create_section_grid(_skill_detail_box, "付与属性（複数選択可）", 3)
	_add_string_array_checkboxes(elem_grid, s, "element_ids", elem_entries)

	var neut_elem_grid := _create_section_grid(_skill_detail_box, "耐性時威力通常属性（複数選択可：耐性ありの属性の威力を通常化）", 3)
	_add_string_array_checkboxes(neut_elem_grid, s, "neutralize_resist_element_ids", elem_entries)

	var boost_elem_grid := _create_section_grid(_skill_detail_box, "弱点時威力上昇属性（複数選択可：弱点時に属性耐性へさらに-0.5加算/+50%）", 3)
	_add_string_array_checkboxes(boost_elem_grid, s, "boost_weakness_element_ids", elem_entries)

	_build_status_inflict_list_section(
		_skill_detail_box,
		"対象への状態付与（状態ごとに付与率・持続ターン上書き / 0=基本値使用）",
		s,
		"status_inflicts",
		"_rebuild_skill_detail"
	)

	_build_status_inflict_list_section(
		_skill_detail_box,
		"クリティカル時対象への状態付与（クリティカル発生時のみ判定 / 0=基本値使用）",
		s,
		"critical_status_inflicts",
		"_rebuild_skill_detail"
	)

	_build_status_inflict_list_section(
		_skill_detail_box,
		"弱点時対象への状態付与（弱点属性を突いた時のみ判定 / 0=基本値使用）",
		s,
		"weakness_status_inflicts",
		"_rebuild_skill_detail"
	)

	_build_status_remove_list_section(
		_skill_detail_box,
		"対象への状態解除（状態ごとに解除率設定）",
		s,
		"status_removes",
		"_rebuild_skill_detail"
	)

	if s.action_type == 3:
		var rev_grid := _create_section_grid(_skill_detail_box, "対象蘇生（行動種別が「回復」の時のみ有効）", 1)
		_add_bool_field(rev_grid, "対象蘇生（戦闘不能の味方を蘇生する）", s, "revive_target", func() -> void:
			call_deferred("_rebuild_skill_detail")
		)
		if s.revive_target:
			_add_bool_option_field(
				rev_grid,
				"対象が戦闘不能でない場合の命中判定",
				s,
				"revive_fail_if_alive",
				"戦闘不能でない場合も命中判定に成功する",
				"戦闘不能でない場合は命中判定に失敗する"
			)
		_build_status_inflict_list_section(
			_skill_detail_box,
			"対象蘇生時状態付与（蘇生した対象に付与する状態 / 0=基本値使用・行動種別が「回復」の時のみ有効）",
			s,
			"revive_status_inflicts",
			"_rebuild_skill_detail"
		)

	var field_grid := _create_section_grid(_skill_detail_box, "変化戦闘フィールド", 1)
	_add_string_option_field_stacked(
		field_grid,
		"変化戦闘フィールド（状態異常DB参照・敵味方全員適用／ターン終了解除）",
		s,
		"battle_field_status_id",
		_get_status_entries(),
		"なし（未設定）"
	)

	var mimic_grid := _create_section_grid(_skill_detail_box, "ものまね", 2)
	_add_bool_field(mimic_grid, "対象の行動をものまね", s, "mimic_target_action")
	_add_bool_field(mimic_grid, "直前の行動をものまね", s, "mimic_previous_action")

	var enemy_act_grid := _create_section_grid(_skill_detail_box, "威嚇・捕獲・食べる・アイテム変化", 2)
	_add_bool_field(enemy_act_grid, "対象を威嚇（敵のみ強制逃走・報酬なし）", s, "intimidate_target")
	_add_bool_field(enemy_act_grid, "対象を捕獲（敵のみ・捕獲スキル保持・報酬なし）", s, "capture_target")
	_add_bool_field(enemy_act_grid, "捕獲したのを放つ（発動後に捕獲状態を初期化）", s, "release_captured_skill")
	_add_bool_field(enemy_act_grid, "対象を食べる（敵のみ・HP低下で最大5倍・報酬なし）", s, "eat_target")
	_add_bool_field(enemy_act_grid, "対象をアイテム変化（敵のみ・報酬なし）", s, "morph_target_to_item")

	var learn_skill_grid := _create_section_grid(_skill_detail_box, "ラーニング", 1)
	_add_bool_field(learn_skill_grid, "対象のスキルを覚える（敵のみ・スキルラーニング）", s, "learn_target_skills")

	var steal_grid := _create_section_grid(_skill_detail_box, "盗む", 2)
	_add_float_field(steal_grid, "盗み発生率 (0.0～1.0)", s, "steal_trigger_rate", 0.0, 1.0, 0.01)
	_add_float_field(steal_grid, "盗み成功率補正値（0.0=変化なし, 1.0=2倍）", s, "steal_success_rate_modifier", -1.0, 100.0, 0.05)

	var reward_mod_grid := _create_section_grid(_skill_detail_box, "報酬率操作", 2)
	_add_float_field(reward_mod_grid, "経験値獲得率操作（倍率 = 1.0 + 値 / 1.0=2倍, -0.5=0.5倍）", s, "exp_gain_rate_modifier", -1.0, 100.0, 0.05)
	_add_float_field(reward_mod_grid, "金額獲得率操作（倍率 = 1.0 + 値 / 1.0=2倍, -0.5=0.5倍）", s, "gold_gain_rate_modifier", -1.0, 100.0, 0.05)
	_add_float_field(reward_mod_grid, "ドロップ率操作（0.0=変化なし, -0.5=半減, 1.0=2倍）", s, "drop_rate_modifier", -1.0, 100.0, 0.05)

	var cover_grid := _create_section_grid(_skill_detail_box, "かばう関連", 2)
	_add_enum_field(cover_grid, "かばう種別", s, "cover_type", COVER_TYPE_OPTIONS)
	_add_int_field(cover_grid, "かばうターン数", s, "cover_turns", 1, 99)
	_add_float_field(cover_grid, "かばうHP条件（最低HP割合: 0.25=25%以上）", s, "cover_min_hp_rate", 0.0, 1.0, 0.05)
	_add_string_option_field_stacked(cover_grid, "かばうHP条件（汎用条件DB・任意）", s, "cover_hp_condition_id", cond_entries, "なし")
	_add_int_field(cover_grid, "かばうダメージ防御値（肩代わり時のみ軽減）", s, "cover_damage_reduction", 0, 999999)

	var scan_esc_grid := _create_section_grid(_skill_detail_box, "みやぶる・逃走", 2)
	if s.action_type != SkillData.ACTION_TYPE_PASSIVE and s.action_type != SkillData.ACTION_TYPE_ITEM:
		_add_bool_field(scan_esc_grid, "対象をみやぶる（敵のみ・HP/属性耐性/状態耐性を表示）", s, "scan_target")
	_add_bool_field(scan_esc_grid, "逃走（味方: 逃走不可戦闘では選択不可 / 敵: 常に離脱し報酬対象外）", s, "is_escape_skill")

	if s.action_type != SkillData.ACTION_TYPE_PASSIVE and s.action_type != SkillData.ACTION_TYPE_ITEM:
		var enemy_only_grid := _create_section_grid(_skill_detail_box, "敵専用", 2)
		var sg_min_row := HBoxContainer.new()
		sg_min_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		enemy_only_grid.add_child(sg_min_row)
		var sg_min_lbl := Label.new()
		sg_min_lbl.text = "お金を奪う（敵のみ）最小値 (G)"
		_configure_wrapping_label(sg_min_lbl)
		sg_min_row.add_child(sg_min_lbl)
		var sg_min_spin := SpinBox.new()
		sg_min_spin.min_value = 0
		sg_min_spin.max_value = 99999999
		sg_min_spin.step = 1
		sg_min_spin.rounded = true
		sg_min_spin.custom_minimum_size = Vector2(96, 0)
		sg_min_spin.value = s.steal_gold_min
		sg_min_row.add_child(sg_min_spin)

		var sg_max_row := HBoxContainer.new()
		sg_max_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		enemy_only_grid.add_child(sg_max_row)
		var sg_max_lbl := Label.new()
		sg_max_lbl.text = "お金を奪う（敵のみ）最大値 (G)"
		_configure_wrapping_label(sg_max_lbl)
		sg_max_row.add_child(sg_max_lbl)
		var sg_max_spin := SpinBox.new()
		sg_max_spin.min_value = 0
		sg_max_spin.max_value = 99999999
		sg_max_spin.step = 1
		sg_max_spin.rounded = true
		sg_max_spin.custom_minimum_size = Vector2(96, 0)
		sg_max_spin.value = s.steal_gold_max
		sg_max_row.add_child(sg_max_spin)

		sg_min_spin.value_changed.connect(func(v: float) -> void:
			if _is_rebuilding:
				return
			s.steal_gold_min = int(round(v))
			if int(round(sg_max_spin.value)) != s.steal_gold_max:
				sg_max_spin.set_value_no_signal(s.steal_gold_max)
			_mark_dirty()
		)
		sg_max_spin.value_changed.connect(func(v: float) -> void:
			if _is_rebuilding:
				return
			s.steal_gold_max = int(round(v))
			if int(round(sg_min_spin.value)) != s.steal_gold_min:
				sg_min_spin.set_value_no_signal(s.steal_gold_min)
			_mark_dirty()
		)

	var followup_grid := _create_section_grid(_skill_detail_box, "追撃", 2)
	_add_string_option_field_stacked(followup_grid, "追撃スキル（使用後に確率で連続発動）", s, "followup_skill_id", skill_entries, "なし（追撃なし）")
	_add_float_field(followup_grid, "追撃率 (0.0～1.0 / 100回ネスト上限あり)", s, "followup_skill_chance", 0.0, 1.0, 0.01)

	var react_grid := _create_section_grid(_skill_detail_box, "再行動条件", 2)
	_add_bool_field(react_grid, "敵撃破時再行動（敵を撃破した時に再行動）", s, "react_on_enemy_defeat")
	_add_bool_field(react_grid, "弱点突いたら再行動（弱点命中時に再行動）", s, "react_on_weakness")
	_add_bool_field(react_grid, "会心時再行動（クリティカル命中時に再行動）", s, "react_on_critical")

	var map_util_grid := _create_section_grid(_skill_detail_box, "テレポート・エスケープ・エンカウント率操作", 2)
	_add_bool_field(map_util_grid, "テレポート（移動時のみ有効・テレポート画面を呼び出す）", s, "is_map_teleport_skill")
	_add_bool_field(map_util_grid, "エスケープ（移動時のみ有効・エスケープ位置へ移動）", s, "is_map_escape_skill")
	_add_float_field(map_util_grid, "エンカウント率操作（マップ専用 / 0.5=半減, -1.0=2倍）", s, "encounter_rate_modifier", -10.0, 1.0, 0.05)
	_add_int_field(map_util_grid, "エンカウント率操作歩数（マップ上の持続歩数）", s, "encounter_rate_modifier_steps", 0, 9999)

	_build_status_inflict_list_section(
		_skill_detail_box,
		"自分への状態付与（発動者自身へ付与 / 0=基本値使用）",
		s,
		"self_status_inflicts",
		"_rebuild_skill_detail"
	)

	_build_status_remove_list_section(
		_skill_detail_box,
		"自分への状態解除（発動者自身の状態を解除）",
		s,
		"self_status_removes",
		"_rebuild_skill_detail"
	)

	var skill_ce_grid := _create_section_grid(_skill_detail_box, "コモンイベント呼び出し（未指定＝呼び出しなし）", 2)
	var skill_ce_entries := _get_common_event_entries()
	_add_string_option_field_stacked(skill_ce_grid, "移動時コモンイベント呼び出し", s, "map_common_event_id", skill_ce_entries, "なし（未指定）")
	_add_string_option_field_stacked(skill_ce_grid, "戦闘時発動前コモンイベント呼び出し", s, "battle_pre_common_event_id", skill_ce_entries, "なし（未指定）")
	_add_string_option_field_stacked(skill_ce_grid, "戦闘時発動後コモンイベント呼び出し", s, "battle_post_common_event_id", skill_ce_entries, "なし（未指定）")

	if s.action_type == SkillData.ACTION_TYPE_ITEM:
		var ng_item_grid := _create_section_grid(_skill_detail_box, "二周目引き継ぎ設定（アイテムのみ）", 1)
		_add_bool_field(ng_item_grid, "周回時初期化（OFF=引き継ぎ対象として一時退避 / ON=初期化）", s, "reset_on_new_game_plus")

		var poss_grid := _create_section_grid(_skill_detail_box, "所持数設定（アイテムのみ）", 2)
		_add_int_field(poss_grid, "最大所持数（0以下=システムDB参照）", s, "max_possession_count", 0, 999999)
		_add_text_field(poss_grid, "アイテム最大所持数タグ（空欄=共有なし）", s, "max_possession_tag")

		var item_price_grid := _create_section_grid(_skill_detail_box, "アイテム価格設定（アイテムのみ）", 2)
		_add_int_field(item_price_grid, "購入価格（G）", s, "price", 0, 999999999)
		_add_int_field(item_price_grid, "売却価格（G） (-1以下=標準計算)", s, "sell_price", -1, 999999999)

		var cur_price_grid := _create_section_grid(_skill_detail_box, "別通貨での購入・売却価格（システムDBの変数通貨／アイテム通貨に対応・アイテムのみ）", 2)
		_add_int_field(cur_price_grid, "購入価格（変数1）", s, "price_var_1", 0, 999999999)
		_add_int_field(cur_price_grid, "売却価格（変数1） (-1以下=標準計算)", s, "sell_price_var_1", -1, 999999999)
		_add_int_field(cur_price_grid, "購入価格（変数2）", s, "price_var_2", 0, 999999999)
		_add_int_field(cur_price_grid, "売却価格（変数2） (-1以下=標準計算)", s, "sell_price_var_2", -1, 999999999)
		_add_int_field(cur_price_grid, "購入価格（変数3）", s, "price_var_3", 0, 999999999)
		_add_int_field(cur_price_grid, "売却価格（変数3） (-1以下=標準計算)", s, "sell_price_var_3", -1, 999999999)
		_add_int_field(cur_price_grid, "購入価格（アイテム1）", s, "price_item_1", 0, 999999999)
		_add_int_field(cur_price_grid, "売却価格（アイテム1） (-1以下=標準計算)", s, "sell_price_item_1", -1, 999999999)
		_add_int_field(cur_price_grid, "購入価格（アイテム2）", s, "price_item_2", 0, 999999999)
		_add_int_field(cur_price_grid, "売却価格（アイテム2） (-1以下=標準計算)", s, "sell_price_item_2", -1, 999999999)
		_add_int_field(cur_price_grid, "購入価格（アイテム3）", s, "price_item_3", 0, 999999999)
		_add_int_field(cur_price_grid, "売却価格（アイテム3） (-1以下=標準計算)", s, "sell_price_item_3", -1, 999999999)

		_build_transform_after_use_section(_skill_detail_box, "発動後に変化するか（アイテムのみ）", s, "_rebuild_skill_detail")
		var learn_grid := _create_section_grid(_skill_detail_box, "使用時スキル習得（通常スキル・パッシブのみ・複数選択可・アイテムのみ）", 3)
		_add_string_array_checkboxes(learn_grid, s, "learn_skill_ids", _get_normal_and_passive_skill_entries())
		_build_stat_growth_list_section(_skill_detail_box, "使用時能力値変化（対象能力値・最小／最大上昇量・複数設定可・アイテムのみ）", s, "stat_change_entries", "_rebuild_skill_detail")

	_is_rebuilding = false



# ============================================================================
# 装備DB 編集
# ============================================================================

func _refresh_equipment_list() -> void:
	if _equipment_list == null:
		return
	_equipment_list.clear()
	for eq in _equipment_db.equipments:
		if eq == null:
			continue
		var cat := "武器" if eq.equipment_category == 0 else "防具"
		var cond_mark := " [条件]" if not eq.equip_condition_id.is_empty() else ""
		_equipment_list.add_item("[%s/EP:%d/%dG]%s %s" % [cat, eq.required_ep, eq.price, cond_mark, eq.display_name])

	if _equipment_db.equipments.is_empty():
		_selected_equipment_idx = -1
	else:
		_selected_equipment_idx = clampi(_selected_equipment_idx, 0, _equipment_db.equipments.size() - 1)
		_equipment_list.select(_selected_equipment_idx)


func _on_add_equipment() -> void:
	var eq := EquipmentData.new()
	var idx := _equipment_db.equipments.size() + 1
	eq.equipment_id = "equip_%d" % idx
	eq.display_name = "新規装備%d" % idx
	eq.stat_changes = StatModifierProfile.new()
	var arr := _equipment_db.equipments.duplicate()
	arr.append(eq)
	_equipment_db.equipments = arr
	_selected_equipment_idx = arr.size() - 1
	_mark_dirty()
	_refresh_equipment_list()
	_rebuild_equipment_detail()


func _on_dup_equipment() -> void:
	if _selected_equipment_idx < 0 or _selected_equipment_idx >= _equipment_db.equipments.size():
		return
	var src: EquipmentData = _equipment_db.equipments[_selected_equipment_idx]
	if src == null:
		return
	var copy: EquipmentData = src.duplicate(true)
	copy.equipment_id = src.equipment_id + "_copy"
	copy.display_name = src.display_name + " (コピー)"
	if copy.stat_changes == null:
		copy.stat_changes = StatModifierProfile.new()
	var arr := _equipment_db.equipments.duplicate()
	arr.append(copy)
	_equipment_db.equipments = arr
	_selected_equipment_idx = arr.size() - 1
	_mark_dirty()
	_refresh_equipment_list()
	_rebuild_equipment_detail()


func _on_del_equipment() -> void:
	if _selected_equipment_idx < 0 or _selected_equipment_idx >= _equipment_db.equipments.size():
		return
	var arr := _equipment_db.equipments.duplicate()
	arr.remove_at(_selected_equipment_idx)
	_equipment_db.equipments = arr
	_selected_equipment_idx = mini(_selected_equipment_idx, arr.size() - 1)
	_mark_dirty()
	_refresh_equipment_list()
	_rebuild_equipment_detail()


func _rebuild_equipment_detail() -> void:
	if _equipment_basic_box == null:
		return
	_is_rebuilding = true
	_clear_children(_equipment_basic_box)

	if _selected_equipment_idx < 0 or _selected_equipment_idx >= _equipment_db.equipments.size():
		_equipment_profile_editor.bind_profile(null, _element_db, _status_db, true, _equipment_slot_db)
		_is_rebuilding = false

		return

	var eq: EquipmentData = _equipment_db.equipments[_selected_equipment_idx]
	if eq == null:
		_equipment_profile_editor.bind_profile(null, _element_db, _status_db, true, _equipment_slot_db)
		_is_rebuilding = false

		return

	if eq.stat_changes == null:
		eq.stat_changes = StatModifierProfile.new()

	var grid := _create_section_grid(_equipment_basic_box, "装備 基本設定", 2)
	_add_text_field(grid, "装備ID", eq, "equipment_id", _refresh_equipment_list)
	_add_text_field(grid, "表示名", eq, "display_name", _refresh_equipment_list)
	_add_enum_field(grid, "装備種別（武器 / 防具）", eq, "equipment_category", EQUIPMENT_CATEGORY_OPTIONS, _refresh_equipment_list)

	_add_icon_reference_section(_equipment_basic_box, eq)

	var eq_desc_grid := _create_section_grid(_equipment_basic_box, "装備 説明文", 1)
	_add_multiline_text_field_stacked(eq_desc_grid, "説明文（改行で複数行設定可）", eq, "description", "装備の説明文を入力（Enterで改行）")

	var eq_ngp_grid := _create_section_grid(_equipment_basic_box, "二周目引き継ぎ設定", 1)
	_add_bool_field(eq_ngp_grid, "周回時初期化（OFF=引き継ぎ / ON=初期化 ※錬成装備は常に引き継ぎ）", eq, "reset_on_new_game_plus")

	var eq_poss_grid := _create_section_grid(_equipment_basic_box, "所持数設定", 2)
	_add_int_field(eq_poss_grid, "最大所持数（0以下=システムDB参照）", eq, "max_possession_count", 0, 999999, _refresh_equipment_list)
	_add_text_field(eq_poss_grid, "アイテム最大所持数タグ（空欄=共有なし）", eq, "max_possession_tag", _refresh_equipment_list)

	var eq_price_grid := _create_section_grid(_equipment_basic_box, "価格設定", 2)
	_add_int_field(eq_price_grid, "購入価格（G）", eq, "price", 0, 999999999, _refresh_equipment_list)
	_add_int_field(eq_price_grid, "売却価格（G） (-1以下=標準計算)", eq, "sell_price", -1, 999999999)

	var eq_cur_price_grid := _create_section_grid(_equipment_basic_box, "別通貨での購入・売却価格（システムDBの変数通貨／アイテム通貨に対応）", 2)
	_add_int_field(eq_cur_price_grid, "購入価格（変数1）", eq, "price_var_1", 0, 999999999)
	_add_int_field(eq_cur_price_grid, "売却価格（変数1） (-1以下=標準計算)", eq, "sell_price_var_1", -1, 999999999)
	_add_int_field(eq_cur_price_grid, "購入価格（変数2）", eq, "price_var_2", 0, 999999999)
	_add_int_field(eq_cur_price_grid, "売却価格（変数2） (-1以下=標準計算)", eq, "sell_price_var_2", -1, 999999999)
	_add_int_field(eq_cur_price_grid, "購入価格（変数3）", eq, "price_var_3", 0, 999999999)
	_add_int_field(eq_cur_price_grid, "売却価格（変数3） (-1以下=標準計算)", eq, "sell_price_var_3", -1, 999999999)
	_add_int_field(eq_cur_price_grid, "購入価格（アイテム1）", eq, "price_item_1", 0, 999999999)
	_add_int_field(eq_cur_price_grid, "売却価格（アイテム1） (-1以下=標準計算)", eq, "sell_price_item_1", -1, 999999999)
	_add_int_field(eq_cur_price_grid, "購入価格（アイテム2）", eq, "price_item_2", 0, 999999999)
	_add_int_field(eq_cur_price_grid, "売却価格（アイテム2） (-1以下=標準計算)", eq, "sell_price_item_2", -1, 999999999)
	_add_int_field(eq_cur_price_grid, "購入価格（アイテム3）", eq, "price_item_3", 0, 999999999)
	_add_int_field(eq_cur_price_grid, "売却価格（アイテム3） (-1以下=標準計算)", eq, "sell_price_item_3", -1, 999999999)

	var cond_grid := _create_section_grid(_equipment_basic_box, "装備条件（汎用条件DBから選択・非合致時は装備不可）", 2)
	_add_string_option_field_stacked(cond_grid, "装備条件（空欄=条件なし）", eq, "equip_condition_id", _get_condition_entries(), "なし（条件なし）")
	_add_int_field(cond_grid, "必要EP（不足時は装備不可）", eq, "required_ep", 0, 9999, _refresh_equipment_list)

	var slot_entries := _get_slot_entries()
	var allow_grid := _create_section_grid(_equipment_basic_box, "装備可能箇所（複数選択可）", 3)
	_add_string_array_checkboxes(allow_grid, eq, "equipable_slot_ids", slot_entries)

	var block_grid := _create_section_grid(_equipment_basic_box, "同時装備禁止箇所（複数選択可：両手剣・両手杖など）", 3)
	_add_string_array_checkboxes(block_grid, eq, "blocked_slot_ids", slot_entries)

	var eq_anim_grid := _create_section_grid(_equipment_basic_box, "攻撃アニメーション（味方通常攻撃のアニメーションセット）", 1)
	_add_string_option_field_stacked(eq_anim_grid, "攻撃アニメーション（未設定可）", eq, "attack_animation_set_id", _get_anim_set_entries(), "なし（未設定）")

	var skill_grid := _create_section_grid(_equipment_basic_box, "装備時スキル習得（複数選択可）", 3)
	_add_string_array_checkboxes(skill_grid, eq, "granted_skill_ids", _get_skill_entries())

	for old_c in _equipment_basic_box.get_children():
		if old_c.name == "EquipmentGrantedMasteriesGrid" and old_c.is_queued_for_deletion():
			_equipment_basic_box.remove_child(old_c)
	var mastery_grid := _create_section_grid(_equipment_basic_box, "装備時極意強化習得（複数選択可）", 3)
	mastery_grid.name = "EquipmentGrantedMasteriesGrid"
	_add_string_array_checkboxes(mastery_grid, eq, "granted_mastery_ids", _get_mastery_entries())

	var eq_use_grid := _create_section_grid(_equipment_basic_box, "アイテムとして使用するか（スキル内のアイテムカテゴリのみ参照）", 1)
	_add_string_option_field_stacked(eq_use_grid, "アイテム使用時の効果（空欄=使用不可）", eq, "use_item_skill_id", _get_item_skill_entries(), "なし（アイテムとして使用不可）")

	var eq_ce_grid := _create_section_grid(_equipment_basic_box, "コモンイベント呼び出し（未指定＝呼び出しなし）", 2)
	var eq_ce_entries := _get_common_event_entries()
	_add_string_option_field_stacked(eq_ce_grid, "移動時コモンイベント呼び出し", eq, "map_common_event_id", eq_ce_entries, "なし（未指定）")
	_add_string_option_field_stacked(eq_ce_grid, "戦闘時発動前コモンイベント呼び出し", eq, "battle_pre_common_event_id", eq_ce_entries, "なし（未指定）")
	_add_string_option_field_stacked(eq_ce_grid, "戦闘時発動後コモンイベント呼び出し", eq, "battle_post_common_event_id", eq_ce_entries, "なし（未指定）")

	_build_transform_after_use_section(_equipment_basic_box, "発動後に変化するか（アイテムとして使用時）", eq, "_rebuild_equipment_detail")

	_build_equipment_forged_section(_equipment_basic_box, eq)

	_equipment_profile_editor.bind_profile(eq.stat_changes, _element_db, _status_db, true, _equipment_slot_db, _skill_db, _se_db)
	_is_rebuilding = false



# ============================================================================
# 装備スロットDB 編集
# ============================================================================

func _refresh_slot_list() -> void:
	if _slot_list == null:
		return
	_slot_list.clear()
	for sl in _equipment_slot_db.slots:
		if sl == null:
			continue
		_slot_list.add_item("%s (%s)" % [sl.display_name, sl.slot_id])

	if _equipment_slot_db.slots.is_empty():
		_selected_slot_idx = -1
	else:
		_selected_slot_idx = clampi(_selected_slot_idx, 0, _equipment_slot_db.slots.size() - 1)
		_slot_list.select(_selected_slot_idx)


func _on_add_slot() -> void:
	var sl := EquipmentSlotData.new()
	var idx := _equipment_slot_db.slots.size() + 1
	sl.slot_id = "slot_%d" % idx
	sl.display_name = "装備箇所%d" % idx
	var arr := _equipment_slot_db.slots.duplicate()
	arr.append(sl)
	_equipment_slot_db.slots = arr
	_selected_slot_idx = arr.size() - 1
	_mark_dirty()
	_refresh_slot_list()
	_rebuild_slot_detail()


func _on_del_slot() -> void:
	if _selected_slot_idx < 0 or _selected_slot_idx >= _equipment_slot_db.slots.size():
		return
	var arr := _equipment_slot_db.slots.duplicate()
	arr.remove_at(_selected_slot_idx)
	_equipment_slot_db.slots = arr
	_selected_slot_idx = mini(_selected_slot_idx, arr.size() - 1)
	_mark_dirty()
	_refresh_slot_list()
	_rebuild_slot_detail()


func _rebuild_slot_detail() -> void:
	if _slot_detail_box == null:
		return
	_is_rebuilding = true
	_clear_children(_slot_detail_box)

	if _selected_slot_idx < 0 or _selected_slot_idx >= _equipment_slot_db.slots.size():
		_is_rebuilding = false

		return

	var sl: EquipmentSlotData = _equipment_slot_db.slots[_selected_slot_idx]
	if sl == null:
		_is_rebuilding = false

		return

	var grid := _create_section_grid(_slot_detail_box, "装備スロット定義", 2)
	_add_text_field(grid, "スロットID", sl, "slot_id", _refresh_slot_list)
	_add_text_field(grid, "表示名", sl, "display_name", _refresh_slot_list)
	var sl_desc_grid := _create_section_grid(_slot_detail_box, "装備スロット 説明文", 1)
	_add_multiline_text_field_stacked(sl_desc_grid, "説明文（改行で複数行設定可）", sl, "description", "装備スロットの説明文を入力（Enterで改行）")

	_is_rebuilding = false



# ============================================================================
# 状態異常DB 編集
# ============================================================================

func _refresh_status_list() -> void:
	if _status_list == null:
		return
	_status_list.clear()
	for st in _status_db.status_effects:
		if st == null:
			continue
		var tag := "デバフ" if st.is_debuff else "バフ"
		_status_list.add_item("[%s] %s (%s)" % [tag, st.display_name, st.status_id])

	if _status_db.status_effects.is_empty():
		_selected_status_idx = -1
	else:
		_selected_status_idx = clampi(_selected_status_idx, 0, _status_db.status_effects.size() - 1)
		_status_list.select(_selected_status_idx)


func _on_add_status() -> void:
	var st := StatusEffectData.new()
	var idx := _status_db.status_effects.size() + 1
	st.status_id = "status_%d" % idx
	st.display_name = "新規状態異常%d" % idx
	st.stat_changes = StatModifierProfile.new()
	var arr := _status_db.status_effects.duplicate()
	arr.append(st)
	_status_db.status_effects = arr
	_selected_status_idx = arr.size() - 1
	_mark_dirty()
	_refresh_status_list()
	_rebuild_status_detail()


func _on_dup_status() -> void:
	if _selected_status_idx < 0 or _selected_status_idx >= _status_db.status_effects.size():
		return
	var src: StatusEffectData = _status_db.status_effects[_selected_status_idx]
	if src == null:
		return
	var copy: StatusEffectData = src.duplicate(true)
	copy.status_id = src.status_id + "_copy"
	copy.display_name = src.display_name + " (コピー)"
	if copy.stat_changes == null:
		copy.stat_changes = StatModifierProfile.new()
	var arr := _status_db.status_effects.duplicate()
	arr.append(copy)
	_status_db.status_effects = arr
	_selected_status_idx = arr.size() - 1
	_mark_dirty()
	_refresh_status_list()
	_rebuild_status_detail()


func _on_del_status() -> void:
	if _selected_status_idx < 0 or _selected_status_idx >= _status_db.status_effects.size():
		return
	var arr := _status_db.status_effects.duplicate()
	arr.remove_at(_selected_status_idx)
	_status_db.status_effects = arr
	_selected_status_idx = mini(_selected_status_idx, arr.size() - 1)
	_mark_dirty()
	_refresh_status_list()
	_rebuild_status_detail()


func _rebuild_status_detail() -> void:
	_is_rebuilding = true
	_clear_children(_status_basic_box)

	if _selected_status_idx < 0 or _selected_status_idx >= _status_db.status_effects.size():
		_status_profile_editor.bind_profile(null, _element_db, _status_db)
		_is_rebuilding = false

		return

	var st: StatusEffectData = _status_db.status_effects[_selected_status_idx]
	if st == null:
		_status_profile_editor.bind_profile(null, _element_db, _status_db)
		_is_rebuilding = false

		return

	if st.stat_changes == null:
		st.stat_changes = StatModifierProfile.new()

	var grid := _create_section_grid(_status_basic_box, "状態異常 基本情報", 2)
	_add_text_field(grid, "状態異常ID", st, "status_id", _refresh_status_list)
	_add_text_field(grid, "表示名", st, "display_name", _refresh_status_list)
	_add_bool_field(grid, "デバフ（不利な状態異常）として扱う", st, "is_debuff", _refresh_status_list)

	var st_desc_grid := _create_section_grid(_status_basic_box, "状態異常 説明文", 1)
	_add_multiline_text_field_stacked(st_desc_grid, "説明文（改行で複数行設定可）", st, "description", "状態異常の説明文を入力（Enterで改行）")

	_add_icon_reference_section(_status_basic_box, st)

	var disp_grid := _create_section_grid(_status_basic_box, "表示設定", 2)
	_add_bool_field(disp_grid, "非表示フラグ（一覧・耐性表示に非表示）", st, "is_hidden")
	_add_bool_field(disp_grid, "ポップアップの有無（付与・解除時に表示）", st, "popup_enabled")
	_add_text_field(disp_grid, "ポップアップ表示名（空欄=通常名）", st, "popup_display_name", Callable(), "例: 毒")

	var prio_grid := _create_section_grid(_status_basic_box, "状態効果優先度設定", 2)
	_add_int_field(prio_grid, "効果優先度（高い順に計算・パッシブと統合）", st, "effect_priority", -9999, 9999)

	var dur_grid := _create_section_grid(_status_basic_box, "持続ターン", 2)
	_add_int_field(dur_grid, "最低持続ターン", st, "min_duration", 1, 99)
	_add_int_field(dur_grid, "最大持続ターン", st, "max_duration", 1, 99)
	_add_enum_field(dur_grid, "ターン計算方式（重複付与時）", st, "duration_calc_mode", STATUS_DURATION_CALC_MODE_OPTIONS)
	_add_int_field(dur_grid, "持続ターン加算上限（0以下=99扱い / 最大99）", st, "duration_add_max", 0, 99)
	_add_bool_field(dur_grid, "永久持続（付与側で1以上指定時は有限持続）", st, "is_permanent")

	var end_timing_grid := _create_section_grid(_status_basic_box, "終了タイミング", 2)
	_add_enum_field(end_timing_grid, "終了タイミング", st, "end_timing", STATUS_END_TIMING_OPTIONS)

	var msg_grid := _create_section_grid(_status_basic_box, "文章設定（%1=対象名, %2=状態名）", 2)
	_add_text_field_stacked(msg_grid, "発生時文章（味方）", st, "apply_message_ally", Callable(), "例: %1は%2になった！")
	_add_text_field_stacked(msg_grid, "発生時文章（敵）", st, "apply_message_enemy", Callable(), "例: %1に%2を付与した！")
	_add_text_field_stacked(msg_grid, "持続時文章（味方・敵共用）", st, "persist_message", Callable(), "例: %1は%2に苦しんでいる…")
	_add_text_field_stacked(msg_grid, "解除時文章（味方）", st, "remove_message_ally", Callable(), "例: %1の%2が治った！")
	_add_text_field_stacked(msg_grid, "解除時文章（敵）", st, "remove_message_enemy", Callable(), "例: %1の%2が解けた！")

	# 旧データ互換: refer_element_power_bonus が有効で power_bonus_element_ids が未設定なら移行表示
	if st.power_bonus_element_ids.is_empty() and st.refer_element_power_bonus and not st.resist_element_ids.is_empty():
		st.power_bonus_element_ids = st.resist_element_ids.duplicate()

	var elem_pow_link_grid := _create_section_grid(_status_basic_box, "状態付与率の属性威力増加率参照（複数選択可・属性耐性乗算とは独立設定可）", 3)
	_add_string_array_checkboxes(elem_pow_link_grid, st, "power_bonus_element_ids", _get_element_entries())
	var elem_res_link_grid := _create_section_grid(_status_basic_box, "状態耐性の属性耐性乗算（複数選択可）", 3)
	_add_string_array_checkboxes(elem_res_link_grid, st, "resist_element_ids", _get_element_entries())

	var ab_prio_grid := _create_section_grid(_status_basic_box, "オートバトル優先度加算値", 2)
	_add_int_field(ab_prio_grid, "オートバトル優先度加算値（解除・付与の評価に加算）", st, "auto_battle_priority_bonus", -9999, 9999)
	var ab_note := Label.new()
	ab_note.text = "【優先度の目安値】 行動不能: +100 / 自分攻撃: +80 / 味方攻撃: +70 / 敵味方攻撃: +60 / 敵攻撃: +30\n  ※ 基本評価: 味方状態異常解除 +40 / 敵バフ解除 +35 / 敵への状態付与 +35 / 味方へのバフ付与 +30"
	ab_note.modulate = Color(0.76, 0.88, 0.98)
	ab_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_basic_box.add_child(ab_note)

	_build_status_inflict_list_section(
		_status_basic_box,
		"同時付与状態（この状態が付与された際、同時に付与する別状態と持続ターン / 0=基本値）",
		st,
		"simultaneous_status_inflicts",
		"_rebuild_status_detail"
	)

	var share_grid := _create_section_grid(_status_basic_box, "付与先状態異常共有", 1)
	var share_status_entries: Array = []
	if _status_db != null:
		for other_st: StatusEffectData in _status_db.status_effects:
			if other_st != null and other_st.status_id != st.status_id:
				share_status_entries.append({ "id": other_st.status_id, "name": other_st.display_name })
	_add_string_option_field_stacked(
		share_grid,
		"付与先状態異常共有（未設定=自分自身を付与 / メッセージ・ターン・耐性・ATB初期化等は自データ参照）",
		st,
		"shared_target_status_id",
		share_status_entries,
		"なし（自分自身を付与）"
	)

	var rem_grid := _create_section_grid(_status_basic_box, "ダメージ・行動による解除率 (0.0～1.0)", 2)
	_add_float_field(rem_grid, "物理ダメージで解除する確率", st, "remove_on_physical_damage_chance", 0.0, 1.0, 0.05)
	_add_float_field(rem_grid, "魔法ダメージで解除する確率", st, "remove_on_magic_damage_chance", 0.0, 1.0, 0.05)
	_add_float_field(rem_grid, "その他ダメージで解除する確率", st, "remove_on_other_damage_chance", 0.0, 1.0, 0.05)
	_add_float_field(rem_grid, "物理回避で解除する確率", st, "remove_on_physical_evade_chance", 0.0, 1.0, 0.05)
	_add_float_field(rem_grid, "魔法回避で解除する確率", st, "remove_on_magic_evade_chance", 0.0, 1.0, 0.05)
	_add_float_field(rem_grid, "その他回避で解除する確率", st, "remove_on_other_evade_chance", 0.0, 1.0, 0.05)
	_add_float_field(rem_grid, "所持者の与ダメージ時解除率 (0.0～1.0)", st, "remove_on_deal_damage_chance", 0.0, 1.0, 0.05)
	_add_float_field(rem_grid, "ガードで解除率（ガード率軽減時・防御コマンド除外）", st, "remove_on_guard_chance", 0.0, 1.0, 0.05)

	var rem_flag_grid := _create_section_grid(_status_basic_box, "自動解除フラグ", 3)
	_add_bool_field(rem_flag_grid, "移動時解除（マップ移動で解除）", st, "remove_on_map_move")
	_add_bool_field(rem_flag_grid, "戦闘終了時解除", st, "remove_on_battle_end")
	_add_bool_field(rem_flag_grid, "戦闘不能で解除", st, "remove_on_death")

	_build_status_overlap_list_section(
		_status_basic_box,
		"重複時の変化・解除設定（複数設定可：この状態が付与中に指定状態がかかった時）",
		st,
		"overlap_rules",
		"_rebuild_status_detail"
	)

	_build_status_inflict_list_section(
		_status_basic_box,
		"状態解除時付与状態（手動解除時 / 0=基本値使用）",
		st,
		"on_manual_remove_status_inflicts",
		"_rebuild_status_detail"
	)

	_build_status_inflict_list_section(
		_status_basic_box,
		"状態解除時付与状態（自動解除時 / 0=基本値使用）",
		st,
		"on_auto_remove_status_inflicts",
		"_rebuild_status_detail"
	)

	var ko_grid := _create_section_grid(_status_basic_box, "即死状態・行動制限（優先度: 行動不能>自分>味方>敵味方>敵）", 2)
	_add_enum_field(ko_grid, "即死状態", st, "instant_death_mode", INSTANT_DEATH_OPTIONS)
	_add_enum_field(ko_grid, "行動制限", st, "action_restriction", ACTION_RESTRICTION_OPTIONS)
	_add_float_field(ko_grid, "行動制限の発動確率 (0.0～1.0)", st, "action_restriction_chance", 0.0, 1.0, 0.05)

	var atb_reset_grid := _create_section_grid(_status_basic_box, "付与時ATB初期化", 1)
	_add_bool_field(atb_reset_grid, "付与時ATB初期化（付与された瞬間にATBゲージを0にリセット）", st, "reset_atb_on_apply")

	var shield_disable_grid := _create_section_grid(_status_basic_box, "シールド値減少無効", 1)
	_add_bool_field(shield_disable_grid, "シールド値減少無効フラグ（付与中はシールド減少を無効化）", st, "disable_shield_reduction")

	# 旧単一指定の自動移行表示
	if st.effect_value_assignments.is_empty() and st.effect_value_source_stat != 0 and st.effect_value_target_stat != 0 and not is_zero_approx(st.effect_value_source_rate):
		var migrated_assign := StatusEffectValueAssignEntry.new()
		migrated_assign.source_stat = st.effect_value_source_stat
		migrated_assign.source_rate = st.effect_value_source_rate
		migrated_assign.target_stat = st.effect_value_target_stat
		st.effect_value_assignments = [migrated_assign]
	_build_effect_value_assign_list_section(
		_status_basic_box,
		"能力値への効果量代入（発動側能力値・割合・対象側能力値の複数設定可）",
		st,
		"effect_value_assignments",
		"_rebuild_status_detail"
	)

	var ar_grid := _create_section_grid(_status_basic_box, "戦闘不能時自動蘇生（発動時この状態を自動解除）", 2)
	_add_bool_field(ar_grid, "戦闘不能時自動蘇生を有効にする", st, "auto_revive_enabled")
	_add_int_field(ar_grid, "自動蘇生HP（固定値）", st, "auto_revive_hp_flat", 0, 99999)
	_add_float_field(ar_grid, "自動蘇生HP（最大HP割合）", st, "auto_revive_hp_rate", 0.0, 1.0, 0.05)
	_add_float_field(ar_grid, "自動蘇生HP（レベル倍率）", st, "auto_revive_hp_level_rate", 0.0, 100.0, 0.5)

	_build_jammer_list_section(
		_status_basic_box,
		"ジャマー（カウンター／追撃／割り込み・複数登録可）",
		st,
		"jammers",
		"_rebuild_status_detail"
	)

	_status_profile_editor.bind_profile(st.stat_changes, _element_db, _status_db, false, null, _skill_db, _se_db)
	_is_rebuilding = false



# ============================================================================
# 汎用条件DB 編集
# ============================================================================

func _refresh_condition_list() -> void:
	if _condition_list == null:
		return
	_condition_list.clear()
	for c in _condition_db.conditions:
		if c == null:
			continue
		_condition_list.add_item("%s (%s)" % [c.display_name, c.condition_id])

	if _condition_db.conditions.is_empty():
		_selected_condition_idx = -1
	else:
		_selected_condition_idx = clampi(_selected_condition_idx, 0, _condition_db.conditions.size() - 1)
		_condition_list.select(_selected_condition_idx)


func _on_add_condition() -> void:
	var c := ConditionData.new()
	var idx := _condition_db.conditions.size() + 1
	c.condition_id = "cond_%d" % idx
	c.display_name = "新規汎用条件%d" % idx
	var arr := _condition_db.conditions.duplicate()
	arr.append(c)
	_condition_db.conditions = arr
	_selected_condition_idx = arr.size() - 1
	_mark_dirty()
	_refresh_condition_list()
	_rebuild_condition_detail()


func _on_dup_condition() -> void:
	if _selected_condition_idx < 0 or _selected_condition_idx >= _condition_db.conditions.size():
		return
	var src: ConditionData = _condition_db.conditions[_selected_condition_idx]
	if src == null:
		return
	var copy: ConditionData = src.duplicate(true)
	copy.condition_id = src.condition_id + "_copy"
	copy.display_name = src.display_name + " (コピー)"
	var arr := _condition_db.conditions.duplicate()
	arr.append(copy)
	_condition_db.conditions = arr
	_selected_condition_idx = arr.size() - 1
	_mark_dirty()
	_refresh_condition_list()
	_rebuild_condition_detail()


func _on_del_condition() -> void:
	if _selected_condition_idx < 0 or _selected_condition_idx >= _condition_db.conditions.size():
		return
	var arr := _condition_db.conditions.duplicate()
	arr.remove_at(_selected_condition_idx)
	_condition_db.conditions = arr
	_selected_condition_idx = mini(_selected_condition_idx, arr.size() - 1)
	_mark_dirty()
	_refresh_condition_list()
	_rebuild_condition_detail()


func _rebuild_condition_detail() -> void:
	if _condition_detail_box == null:
		return
	_is_rebuilding = true
	_clear_children(_condition_detail_box)

	if _selected_condition_idx < 0 or _selected_condition_idx >= _condition_db.conditions.size():
		_is_rebuilding = false

		return

	var c: ConditionData = _condition_db.conditions[_selected_condition_idx]
	if c == null:
		_is_rebuilding = false

		return

	var id_grid := _create_section_grid(_condition_detail_box, "汎用条件 基本情報", 2)
	_add_text_field(id_grid, "条件ID", c, "condition_id", _refresh_condition_list)
	_add_text_field(id_grid, "表示名", c, "display_name", _refresh_condition_list)

	var tag_grid := _create_section_grid(_condition_detail_box, "汎用タグ判定（複数選択可・すべて成功で合致）", 2)
	_add_string_array_checkboxes(tag_grid, c, "tag_condition_ids", _get_tag_condition_entries())

	var lv_cmp_grid := _create_section_grid(_condition_detail_box, "レベル比較（指定値以上・指定値以下・指定値の倍数を同時設定可）", 3)
	_add_toggle_int_field(lv_cmp_grid, "指定値以上", c, "level_min_enabled", "level_min_value", 1, 9999)
	_add_toggle_int_field(lv_cmp_grid, "指定値以下", c, "level_max_enabled", "level_max_value", 1, 9999)
	_add_toggle_int_field(lv_cmp_grid, "指定値の倍数", c, "level_multiple_enabled", "level_multiple_value", 1, 9999)

	var turn_cmp_grid := _create_section_grid(_condition_detail_box, "現在ターン比較（指定値以上・指定値以下・指定値の倍数を同時設定可）", 3)
	_add_toggle_int_field(turn_cmp_grid, "指定値以上", c, "turn_min_enabled", "turn_min_value", 1, 9999)
	_add_toggle_int_field(turn_cmp_grid, "指定値以下", c, "turn_max_enabled", "turn_max_value", 1, 9999)
	_add_toggle_int_field(turn_cmp_grid, "指定値の倍数", c, "turn_multiple_enabled", "turn_multiple_value", 1, 9999)

	var res_cmp_grid := _create_section_grid(_condition_detail_box, "HP / MP / TP 比較（指定値以上・指定値以下を同時設定可）", 2)
	_add_toggle_int_field(res_cmp_grid, "HP 指定値以上", c, "hp_min_enabled", "hp_min_value", 0, 9999999)
	_add_toggle_int_field(res_cmp_grid, "HP 指定値以下", c, "hp_max_enabled", "hp_max_value", 0, 9999999)
	_add_toggle_int_field(res_cmp_grid, "MP 指定値以上", c, "mp_min_enabled", "mp_min_value", 0, 999999)
	_add_toggle_int_field(res_cmp_grid, "MP 指定値以下", c, "mp_max_enabled", "mp_max_value", 0, 999999)
	_add_toggle_float_field(res_cmp_grid, "TP 指定値以上", c, "tp_min_enabled", "tp_min_value", 0.0, 9999.0, 0.1)
	_add_toggle_float_field(res_cmp_grid, "TP 指定値以下", c, "tp_max_enabled", "tp_max_value", 0.0, 9999.0, 0.1)

	var st_grid := _create_section_grid(_condition_detail_box, "状態異常（かかっているかどうか判定・複数選択可）", 3)
	_add_string_array_checkboxes(st_grid, c, "required_status_ids", _get_status_entries())

	var flag_grid := _create_section_grid(_condition_detail_box, "フラグ条件（フラグ名DB参照・複数選択可・すべてONで成立）", 3)
	_add_string_array_checkboxes(flag_grid, c, "required_flag_ids", _get_flag_entries())

	_is_rebuilding = false



# ============================================================================
# 汎用タグ判定DB 編集
# ============================================================================

func _refresh_tag_condition_list() -> void:
	if _tag_condition_list == null:
		return
	_tag_condition_list.clear()
	for tc in _tag_condition_db.tag_conditions:
		if tc == null:
			continue
		_tag_condition_list.add_item("%s (%s)" % [tc.display_name, tc.tag_condition_id])

	if _tag_condition_db.tag_conditions.is_empty():
		_selected_tag_condition_idx = -1
	else:
		_selected_tag_condition_idx = clampi(_selected_tag_condition_idx, 0, _tag_condition_db.tag_conditions.size() - 1)
		_tag_condition_list.select(_selected_tag_condition_idx)


func _on_add_tag_condition() -> void:
	var tc := TagConditionData.new()
	var idx := _tag_condition_db.tag_conditions.size() + 1
	tc.tag_condition_id = "tag_cond_%d" % idx
	tc.display_name = "新規タグ判定%d" % idx
	var arr := _tag_condition_db.tag_conditions.duplicate()
	arr.append(tc)
	_tag_condition_db.tag_conditions = arr
	_selected_tag_condition_idx = arr.size() - 1
	_mark_dirty()
	_refresh_tag_condition_list()
	_rebuild_tag_condition_detail()


func _on_dup_tag_condition() -> void:
	if _selected_tag_condition_idx < 0 or _selected_tag_condition_idx >= _tag_condition_db.tag_conditions.size():
		return
	var src: TagConditionData = _tag_condition_db.tag_conditions[_selected_tag_condition_idx]
	if src == null:
		return
	var copy: TagConditionData = src.duplicate(true)
	copy.tag_condition_id = src.tag_condition_id + "_copy"
	copy.display_name = src.display_name + " (コピー)"
	var arr := _tag_condition_db.tag_conditions.duplicate()
	arr.append(copy)
	_tag_condition_db.tag_conditions = arr
	_selected_tag_condition_idx = arr.size() - 1
	_mark_dirty()
	_refresh_tag_condition_list()
	_rebuild_tag_condition_detail()


func _on_del_tag_condition() -> void:
	if _selected_tag_condition_idx < 0 or _selected_tag_condition_idx >= _tag_condition_db.tag_conditions.size():
		return
	var arr := _tag_condition_db.tag_conditions.duplicate()
	arr.remove_at(_selected_tag_condition_idx)
	_tag_condition_db.tag_conditions = arr
	_selected_tag_condition_idx = mini(_selected_tag_condition_idx, arr.size() - 1)
	_mark_dirty()
	_refresh_tag_condition_list()
	_rebuild_tag_condition_detail()


func _rebuild_tag_condition_detail() -> void:
	if _tag_condition_detail_box == null:
		return
	_is_rebuilding = true
	_clear_children(_tag_condition_detail_box)

	if _selected_tag_condition_idx < 0 or _selected_tag_condition_idx >= _tag_condition_db.tag_conditions.size():
		_is_rebuilding = false

		return

	var tc: TagConditionData = _tag_condition_db.tag_conditions[_selected_tag_condition_idx]
	if tc == null:
		_is_rebuilding = false

		return

	var id_grid := _create_section_grid(_tag_condition_detail_box, "汎用タグ判定 基本設定", 2)
	_add_text_field(id_grid, "タグ判定ID", tc, "tag_condition_id", _refresh_tag_condition_list)
	_add_text_field(id_grid, "表示名", tc, "display_name", _refresh_tag_condition_list)
	_add_enum_field(id_grid, "タグ無しの初期判定値", tc, "default_value", TAG_DEFAULT_VAL_OPTIONS)

	var tag_grid := _create_section_grid(_tag_condition_detail_box, "成功タグ・失敗タグ（コンマ区切りで複数設定可）", 1)
	_add_tags_field(tag_grid, "成功タグ（合致ごとに +1）", tc, "success_tags")
	_add_tags_field(tag_grid, "失敗タグ（合致ごとに -1）", tc, "fail_tags")

	var tc_entries := _get_tag_condition_entries()
	var chain_grid := _create_section_grid(_tag_condition_detail_box, "連続判定（成功時 / 失敗時の次判定）", 2)
	_add_string_option_field(chain_grid, "判定成功時", tc, "on_success_next_id", tc_entries, "そこで判定をやめる")
	_add_string_option_field(chain_grid, "判定失敗時", tc, "on_fail_next_id", tc_entries, "そこで判定をやめる")

	var note := Label.new()
	note.text = "※判定式: 初期判定値(0/1) + 成功タグ合致数 - 失敗タグ合致数 >= 1 で成功。\n※無限ループ防止のため、連続で100回判定した場合はエラーメッセージを出力してそこで判定を終了します。"
	note.modulate = Color(0.65, 0.80, 0.95)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tag_condition_detail_box.add_child(note)

	_is_rebuilding = false



# ============================================================================
# 属性DB 編集
# ============================================================================

func _refresh_element_list() -> void:
	if _element_list == null:
		return
	_element_list.clear()
	for elem in _element_db.elements:
		if elem == null:
			continue
		_element_list.add_item("%s (%s)" % [elem.display_name, elem.element_id])

	if _element_db.elements.is_empty():
		_selected_element_idx = -1
	else:
		_selected_element_idx = clampi(_selected_element_idx, 0, _element_db.elements.size() - 1)
		_element_list.select(_selected_element_idx)


func _on_add_element() -> void:
	var elem := ElementData.new()
	var idx := _element_db.elements.size() + 1
	elem.element_id = "element_%d" % idx
	elem.display_name = "新規属性%d" % idx
	var arr := _element_db.elements.duplicate()
	arr.append(elem)
	_element_db.elements = arr
	_selected_element_idx = arr.size() - 1
	_mark_dirty()
	_refresh_element_list()
	_rebuild_element_detail()


func _on_del_element() -> void:
	if _selected_element_idx < 0 or _selected_element_idx >= _element_db.elements.size():
		return
	var arr := _element_db.elements.duplicate()
	arr.remove_at(_selected_element_idx)
	_element_db.elements = arr
	_selected_element_idx = mini(_selected_element_idx, arr.size() - 1)
	_mark_dirty()
	_refresh_element_list()
	_rebuild_element_detail()


func _rebuild_element_detail() -> void:
	_is_rebuilding = true
	_clear_children(_element_detail_box)

	if _selected_element_idx >= 0 and _selected_element_idx < _element_db.elements.size():
		var elem: ElementData = _element_db.elements[_selected_element_idx]
		if elem != null:
			var grid := _create_section_grid(_element_detail_box, "属性定義", 2)
			_add_text_field(grid, "属性ID", elem, "element_id", _refresh_element_list)
			_add_text_field(grid, "表示名", elem, "display_name", _refresh_element_list)
			_add_enum_field(grid, "属性タイプ", elem, "element_type", ELEMENT_TYPE_OPTIONS)
			var disp_grid := _create_section_grid(_element_detail_box, "表示設定", 1)
			_add_bool_field(disp_grid, "非表示フラグ（属性一覧・耐性表示から隠す）", elem, "is_hidden")
			_add_icon_reference_section(_element_detail_box, elem)

	if _element_db != null:
		var lim_grid := _create_section_grid(_element_detail_box, "属性耐性の上限・下限設定（全属性共通 / 0.5=半減, 1.0=無効, -0.5=弱点, 1.5=吸収）", 2)
		_add_float_field(lim_grid, "装備・パッシブ合算時 最大耐性値（味方）", _element_db, "ally_equip_passive_max_resistance", -10.0, 10.0, 0.05)
		_add_float_field(lim_grid, "装備・パッシブ合算時 最小耐性値（味方）", _element_db, "ally_equip_passive_min_resistance", -10.0, 10.0, 0.05)
		_add_float_field(lim_grid, "装備・パッシブ合算時 最大耐性値（敵）", _element_db, "enemy_equip_passive_max_resistance", -10.0, 10.0, 0.05)
		_add_float_field(lim_grid, "装備・パッシブ合算時 最小耐性値（敵）", _element_db, "enemy_equip_passive_min_resistance", -10.0, 10.0, 0.05)
		_add_float_field(lim_grid, "最終耐性 最大耐性値（味方）", _element_db, "ally_final_max_resistance", -10.0, 10.0, 0.05)
		_add_float_field(lim_grid, "最終耐性 最小耐性値（味方）", _element_db, "ally_final_min_resistance", -10.0, 10.0, 0.05)
		_add_float_field(lim_grid, "最終耐性 最大耐性値（敵）", _element_db, "enemy_final_max_resistance", -10.0, 10.0, 0.05)
		_add_float_field(lim_grid, "最終耐性 最小耐性値（敵）", _element_db, "enemy_final_min_resistance", -10.0, 10.0, 0.05)

		var formula_note := Label.new()
		formula_note.text = "※最終属性倍率 = (物理[最大値]の最弱倍率) × (魔法[最大値]の最弱倍率) × (その他[最大値]の最弱倍率) × (その他[乗算]の総積)\n※装備・パッシブ合算時、および最終計算後にそれぞれ上記の上限・下限でクランプされます。"
		formula_note.modulate = Color(0.65, 0.85, 0.98)
		formula_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_element_detail_box.add_child(formula_note)

	_is_rebuilding = false



# ============================================================================
# システムDB 編集（ターン制 / ATB 制の切り替え）
# ============================================================================
# 敵グループDB 編集
# ============================================================================

func _refresh_troop_list() -> void:
	if _troop_list == null:
		return
	_troop_list.clear()
	if _enemy_troop_db == null:
		return
	for i in range(_enemy_troop_db.troops.size()):
		var tr: EnemyTroopData = _enemy_troop_db.troops[i]
		if tr == null:
			continue
		_troop_list.add_item("%02d: %s (%s / 敵%d体・上限%d)" % [i + 1, tr.display_name, tr.troop_id, tr.enemy_ids.size(), tr.max_enemy_count])
	if _enemy_troop_db.troops.is_empty():
		_selected_troop_idx = -1
	else:
		_selected_troop_idx = clampi(_selected_troop_idx, 0, _enemy_troop_db.troops.size() - 1)
		_troop_list.select(_selected_troop_idx)


func _on_add_troop() -> void:
	if _enemy_troop_db == null:
		return
	var tr := EnemyTroopData.new()
	var n := _enemy_troop_db.troops.size() + 1
	tr.troop_id = "troop_%d" % n
	tr.display_name = "敵グループ %d" % n
	tr.max_enemy_count = 10
	if _battler_db != null:
		for b: BattlerData in _battler_db.battlers:
			if b != null and not b.is_ally:
				tr.enemy_ids = PackedStringArray([b.battler_id])
				break
	var arr := _enemy_troop_db.troops
	arr.append(tr)
	_enemy_troop_db.troops = arr
	_selected_troop_idx = arr.size() - 1
	_mark_dirty()
	_refresh_troop_list()
	_rebuild_troop_detail()


func _on_dup_troop() -> void:
	if _enemy_troop_db == null or _selected_troop_idx < 0 or _selected_troop_idx >= _enemy_troop_db.troops.size():
		return
	var src: EnemyTroopData = _enemy_troop_db.troops[_selected_troop_idx]
	if src == null:
		return
	var copy: EnemyTroopData = src.duplicate(true) as EnemyTroopData
	copy.troop_id = "%s_copy" % src.troop_id
	copy.display_name = "%s (複製)" % src.display_name
	var arr := _enemy_troop_db.troops
	arr.insert(_selected_troop_idx + 1, copy)
	_enemy_troop_db.troops = arr
	_selected_troop_idx += 1
	_mark_dirty()
	_refresh_troop_list()
	_rebuild_troop_detail()


func _on_del_troop() -> void:
	if _enemy_troop_db == null or _selected_troop_idx < 0 or _selected_troop_idx >= _enemy_troop_db.troops.size():
		return
	var arr := _enemy_troop_db.troops
	arr.remove_at(_selected_troop_idx)
	_enemy_troop_db.troops = arr
	_selected_troop_idx = mini(_selected_troop_idx, arr.size() - 1)
	_mark_dirty()
	_refresh_troop_list()
	_rebuild_troop_detail()


func _rebuild_troop_detail() -> void:
	if _troop_detail_box == null:
		return
	_is_rebuilding = true
	_clear_children(_troop_detail_box)

	if _enemy_troop_db == null or _selected_troop_idx < 0 or _selected_troop_idx >= _enemy_troop_db.troops.size():
		var hint := Label.new()
		hint.text = "左の一覧から敵グループを選択するか、「追加」で新規作成してください。"
		_troop_detail_box.add_child(hint)
		_is_rebuilding = false

		return

	var tr: EnemyTroopData = _enemy_troop_db.troops[_selected_troop_idx]
	var basic_grid := _create_section_grid(_troop_detail_box, "敵グループ基本設定 (enemy_troop_database.tres)", 2)
	_add_text_field(basic_grid, "敵グループID", tr, "troop_id", _refresh_troop_list, "例: troop_goblin")
	_add_text_field(basic_grid, "敵グループ名", tr, "display_name", _refresh_troop_list, "例: ゴブリン小隊")
	_add_int_field(basic_grid, "敵キャラ最大出現数 (1〜10 / 仲間呼び上限)", tr, "max_enemy_count", 1, EnemyTroopData.MAX_TROOP_ENEMIES, func() -> void:
		_refresh_troop_list()
		_rebuild_troop_detail()
	)

	var note := Label.new()
	note.text = "※最初に登場する敵キャラは最大 %d 体まで設定可能です（同じ敵キャラを複数回追加することも可能です）。\n「敵キャラ最大出現数」は戦闘中に同時に出現できる上限数（後続の仲間呼び機能も含む）です。" % EnemyTroopData.MAX_TROOP_ENEMIES
	note.modulate = Color(0.72, 0.86, 0.98)
	_configure_wrapping_label(note)
	_troop_detail_box.add_child(note)

	var preview_hdr := Label.new()
	preview_hdr.text = "■ 配置プレビュー（足元(下端中央)基準 / リアルタイム反映 / 未設定の空スロットは「✕」入り「□」で表示）"
	preview_hdr.add_theme_color_override("font_color", Color(0.45, 0.78, 0.98))
	_configure_wrapping_label(preview_hdr)
	_troop_detail_box.add_child(preview_hdr)

	var preview_ctrl: Control = _EnemyTroopPreviewControl.new()
	preview_ctrl.call("set_preview_data", tr, _battler_db)
	_troop_detail_box.add_child(preview_ctrl)

	var list_hdr := Label.new()
	list_hdr.text = "■ 初期出現敵キャラ一覧（現在 %d / %d 体）" % [tr.enemy_ids.size(), EnemyTroopData.MAX_TROOP_ENEMIES]
	list_hdr.add_theme_color_override("font_color", Color(0.45, 0.78, 0.98))
	_configure_wrapping_label(list_hdr)
	_troop_detail_box.add_child(list_hdr)

	var list_panel := PanelContainer.new()
	list_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_troop_detail_box.add_child(list_panel)

	var list_vb := VBoxContainer.new()
	list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_vb.add_theme_constant_override("separation", 6)
	list_panel.add_child(list_vb)

	# 敵バトラー候補一覧を構築
	var enemy_choices: Array = []
	if _battler_db != null:
		for b: BattlerData in _battler_db.battlers:
			if b != null and not b.is_ally:
				enemy_choices.append({
					"id": b.battler_id,
					"label": "%s (%s / Lv.%d)" % [b.display_name, b.battler_id, b.level],
				})

	# 初期出現敵キャラ一覧の選択肢（通常敵 + ランダムグループ1〜3）
	var slot_choices: Array = enemy_choices.duplicate(true)
	for g_idx in range(1, 4):
		slot_choices.append({
			"id": EnemyTroopData.get_random_group_token(g_idx),
			"label": EnemyTroopData.get_random_group_display_name(g_idx),
		})

	var cur_ids: PackedStringArray = tr.enemy_ids
	if cur_ids.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "（敵キャラが設定されていません。下の「+ 敵キャラを追加」から追加してください）"
		empty_lbl.modulate = Color(0.75, 0.78, 0.85)
		_configure_wrapping_label(empty_lbl)
		list_vb.add_child(empty_lbl)
	else:
		for i in range(cur_ids.size()):
			var row := HBoxContainer.new()
			row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_theme_constant_override("separation", 6)
			list_vb.add_child(row)

			var idx_lbl := Label.new()
			var over_cap_mark := " [上限超過]" if (i + 1 > tr.max_enemy_count) else ""
			idx_lbl.text = "敵%02d%s:" % [i + 1, over_cap_mark]
			idx_lbl.custom_minimum_size = Vector2(96, 0)
			if not over_cap_mark.is_empty():
				idx_lbl.add_theme_color_override("font_color", Color(1.0, 0.65, 0.45))
			row.add_child(idx_lbl)

			var eopt := OptionButton.new()
			_configure_wrapping_option_button(eopt, true)
			var row_opts: Array = slot_choices.duplicate(true)
			var cur_eid := str(cur_ids[i])
			var found_idx := -1
			for j in range(row_opts.size()):
				if str(row_opts[j]["id"]) == cur_eid:
					found_idx = j
					break
			if found_idx < 0:
				row_opts.push_front({ "id": cur_eid, "label": "(未登録) %s" % cur_eid })
				found_idx = 0
			for j in range(row_opts.size()):
				eopt.add_item(str(row_opts[j]["label"]), j)
			eopt.select(found_idx)
			var slot_idx := i
			eopt.item_selected.connect(func(sel: int) -> void:
				if _is_rebuilding or sel < 0 or sel >= row_opts.size():
					return
				var updated := tr.enemy_ids
				if slot_idx >= 0 and slot_idx < updated.size():
					updated[slot_idx] = str(row_opts[sel]["id"])
					tr.enemy_ids = updated
					_mark_dirty()
					_refresh_troop_list()
					preview_ctrl.queue_redraw()
			)
			row.add_child(eopt)

			var spawn_lbl := Label.new()
			spawn_lbl.text = "出現率:"
			row.add_child(spawn_lbl)

			var spawn_spin := SpinBox.new()
			spawn_spin.min_value = 0.0
			spawn_spin.max_value = 1.0
			spawn_spin.step = 0.0001
			spawn_spin.custom_minimum_size = Vector2(96, 0)
			spawn_spin.value = tr.get_enemy_spawn_rate(slot_idx)
			spawn_spin.value_changed.connect(func(v: float) -> void:
				if _is_rebuilding:
					return
				tr.set_enemy_spawn_rate(slot_idx, v)
				_mark_dirty()
			)
			row.add_child(spawn_spin)

			var up_btn := Button.new()
			up_btn.text = "▲"
			up_btn.disabled = (i <= 0)
			up_btn.pressed.connect(func() -> void:
				var updated := tr.enemy_ids
				var rates := _get_padded_troop_spawn_rates(tr)
				var fixed_lvs := _get_padded_troop_level_fixed(tr)
				var var_keys := _get_padded_troop_level_var_keys(tr)
				if slot_idx > 0 and slot_idx < updated.size():
					var tmp := updated[slot_idx - 1]
					updated[slot_idx - 1] = updated[slot_idx]
					updated[slot_idx] = tmp
					var rtmp := rates[slot_idx - 1]
					rates[slot_idx - 1] = rates[slot_idx]
					rates[slot_idx] = rtmp
					var ftmp := fixed_lvs[slot_idx - 1]
					fixed_lvs[slot_idx - 1] = fixed_lvs[slot_idx]
					fixed_lvs[slot_idx] = ftmp
					var vtmp := var_keys[slot_idx - 1]
					var_keys[slot_idx - 1] = var_keys[slot_idx]
					var_keys[slot_idx] = vtmp
					tr.enemy_ids = updated
					tr.enemy_spawn_rates = rates
					tr.enemy_level_override_fixed = fixed_lvs
					tr.enemy_level_override_var_keys = var_keys
					_mark_dirty()
					_rebuild_troop_detail()
			)
			row.add_child(up_btn)

			var down_btn := Button.new()
			down_btn.text = "▼"
			down_btn.disabled = (i >= cur_ids.size() - 1)
			down_btn.pressed.connect(func() -> void:
				var updated := tr.enemy_ids
				var rates := _get_padded_troop_spawn_rates(tr)
				var fixed_lvs := _get_padded_troop_level_fixed(tr)
				var var_keys := _get_padded_troop_level_var_keys(tr)
				if slot_idx >= 0 and slot_idx + 1 < updated.size():
					var tmp := updated[slot_idx + 1]
					updated[slot_idx + 1] = updated[slot_idx]
					updated[slot_idx] = tmp
					var rtmp := rates[slot_idx + 1]
					rates[slot_idx + 1] = rates[slot_idx]
					rates[slot_idx] = rtmp
					var ftmp := fixed_lvs[slot_idx + 1]
					fixed_lvs[slot_idx + 1] = fixed_lvs[slot_idx]
					fixed_lvs[slot_idx] = ftmp
					var vtmp := var_keys[slot_idx + 1]
					var_keys[slot_idx + 1] = var_keys[slot_idx]
					var_keys[slot_idx] = vtmp
					tr.enemy_ids = updated
					tr.enemy_spawn_rates = rates
					tr.enemy_level_override_fixed = fixed_lvs
					tr.enemy_level_override_var_keys = var_keys
					_mark_dirty()
					_rebuild_troop_detail()
			)
			row.add_child(down_btn)

			var dup_btn := Button.new()
			dup_btn.text = "複製"
			dup_btn.disabled = (cur_ids.size() >= EnemyTroopData.MAX_TROOP_ENEMIES)
			dup_btn.pressed.connect(func() -> void:
				var updated := tr.enemy_ids
				var rates := _get_padded_troop_spawn_rates(tr)
				var fixed_lvs := _get_padded_troop_level_fixed(tr)
				var var_keys := _get_padded_troop_level_var_keys(tr)
				if updated.size() < EnemyTroopData.MAX_TROOP_ENEMIES and slot_idx >= 0 and slot_idx < updated.size():
					updated.push_back(updated[slot_idx])
					rates.push_back(rates[slot_idx])
					fixed_lvs.push_back(fixed_lvs[slot_idx])
					var_keys.push_back(var_keys[slot_idx])
					tr.enemy_ids = updated
					tr.enemy_spawn_rates = rates
					tr.enemy_level_override_fixed = fixed_lvs
					tr.enemy_level_override_var_keys = var_keys
					_mark_dirty()
					_refresh_troop_list()
					_rebuild_troop_detail()
			)
			row.add_child(dup_btn)

			var del_btn := Button.new()
			del_btn.text = "削除"
			del_btn.pressed.connect(func() -> void:
				var updated := tr.enemy_ids
				var rates := _get_padded_troop_spawn_rates(tr)
				var fixed_lvs := _get_padded_troop_level_fixed(tr)
				var var_keys := _get_padded_troop_level_var_keys(tr)
				if slot_idx >= 0 and slot_idx < updated.size():
					updated.remove_at(slot_idx)
					if slot_idx < rates.size():
						rates.remove_at(slot_idx)
					if slot_idx < fixed_lvs.size():
						fixed_lvs.remove_at(slot_idx)
					if slot_idx < var_keys.size():
						var_keys.remove_at(slot_idx)
					tr.enemy_ids = updated
					tr.enemy_spawn_rates = rates
					tr.enemy_level_override_fixed = fixed_lvs
					tr.enemy_level_override_var_keys = var_keys
					_mark_dirty()
					_refresh_troop_list()
					_rebuild_troop_detail()
			)
			row.add_child(del_btn)

			# 敵レベル指定サブ行（固定値 / 通常変数上書き）
			var lv_row := HBoxContainer.new()
			lv_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lv_row.add_theme_constant_override("separation", 8)
			list_vb.add_child(lv_row)

			var lv_indent := Label.new()
			lv_indent.text = "    └ 敵レベル指定:"
			lv_indent.modulate = Color(0.76, 0.86, 0.98)
			lv_row.add_child(lv_indent)

			var lv_fixed_lbl := Label.new()
			lv_fixed_lbl.text = "上書き固定値(0=無効):"
			lv_row.add_child(lv_fixed_lbl)

			var lv_fixed_spin := SpinBox.new()
			lv_fixed_spin.min_value = 0
			lv_fixed_spin.max_value = 999
			lv_fixed_spin.step = 1
			lv_fixed_spin.custom_minimum_size = Vector2(78, 0)
			lv_fixed_spin.value = tr.get_enemy_level_override_fixed_at(slot_idx)
			lv_fixed_spin.value_changed.connect(func(v: float) -> void:
				if _is_rebuilding:
					return
				tr.set_enemy_level_override_fixed_at(slot_idx, int(v))
				_mark_dirty()
			)
			lv_row.add_child(lv_fixed_spin)

			var lv_var_lbl := Label.new()
			lv_var_lbl.text = "上書き通常変数:"
			lv_row.add_child(lv_var_lbl)

			var lv_var_opt := OptionButton.new()
			_configure_wrapping_option_button(lv_var_opt, true)
			var var_opts: Array = [{ "id": "", "label": "なし（未指定）" }]
			for ve in _get_int_var_entries():
				var vid := str(ve.get("id", ""))
				var vname := str(ve.get("name", vid))
				var_opts.append({
					"id": vid,
					"label": "%s (%s)" % [vname, vid] if not vname.is_empty() and vname != vid else vid,
				})
			var cur_vk := tr.get_enemy_level_override_var_key_at(slot_idx)
			var found_vk := 0
			var matched_vk := false
			for vi in range(var_opts.size()):
				if str(var_opts[vi]["id"]) == cur_vk:
					found_vk = vi
					matched_vk = true
					break
			if not cur_vk.is_empty() and not matched_vk:
				var_opts.append({ "id": cur_vk, "label": "(未登録) %s" % cur_vk })
				found_vk = var_opts.size() - 1
			for vi in range(var_opts.size()):
				lv_var_opt.add_item(str(var_opts[vi]["label"]), vi)
			lv_var_opt.select(found_vk)
			lv_var_opt.item_selected.connect(func(sel: int) -> void:
				if _is_rebuilding or sel < 0 or sel >= var_opts.size():
					return
				tr.set_enemy_level_override_var_key_at(slot_idx, str(var_opts[sel]["id"]))
				_mark_dirty()
			)
			lv_row.add_child(lv_var_opt)

	# 敵追加行
	var add_row := HBoxContainer.new()
	add_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_row.add_theme_constant_override("separation", 8)
	list_vb.add_child(add_row)

	var add_opt := OptionButton.new()
	_configure_wrapping_option_button(add_opt, true)
	for i in range(slot_choices.size()):
		add_opt.add_item(str(slot_choices[i]["label"]), i)
	add_row.add_child(add_opt)

	var add_btn := Button.new()
	add_btn.text = "+ 敵キャラを追加 (%d/%d)" % [cur_ids.size(), EnemyTroopData.MAX_TROOP_ENEMIES]
	add_btn.disabled = slot_choices.is_empty() or cur_ids.size() >= EnemyTroopData.MAX_TROOP_ENEMIES
	add_btn.pressed.connect(func() -> void:
		var sel := add_opt.get_selected_id()
		if sel >= 0 and sel < slot_choices.size():
			var updated := tr.enemy_ids
			var rates := _get_padded_troop_spawn_rates(tr)
			var fixed_lvs := _get_padded_troop_level_fixed(tr)
			var var_keys := _get_padded_troop_level_var_keys(tr)
			if updated.size() < EnemyTroopData.MAX_TROOP_ENEMIES:
				updated.push_back(str(slot_choices[sel]["id"]))
				rates.push_back(1.0)
				fixed_lvs.push_back(0)
				var_keys.push_back("")
				tr.enemy_ids = updated
				tr.enemy_spawn_rates = rates
				tr.enemy_level_override_fixed = fixed_lvs
				tr.enemy_level_override_var_keys = var_keys
				_mark_dirty()
				_refresh_troop_list()
				_rebuild_troop_detail()
	)
	add_row.add_child(add_btn)

	# 敵1〜10のX/Y座標設定（空スロットの仲間呼び出現位置も含む全スロット）
	var pos_hdr := Label.new()
	pos_hdr.text = "■ 敵1～10 配置座標設定（足元(下端中央)基準 X, Y / 0,0=自動整列、変更は上プレビューにリアルタイム反映）"
	pos_hdr.add_theme_color_override("font_color", Color(0.45, 0.78, 0.98))
	_configure_wrapping_label(pos_hdr)
	_troop_detail_box.add_child(pos_hdr)

	var pos_panel := PanelContainer.new()
	pos_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_troop_detail_box.add_child(pos_panel)

	var pos_vb := VBoxContainer.new()
	pos_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pos_vb.add_theme_constant_override("separation", 6)
	pos_panel.add_child(pos_vb)

	var pos_btn_row := HFlowContainer.new()
	pos_btn_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pos_btn_row.add_theme_constant_override("h_separation", 8)
	pos_btn_row.add_theme_constant_override("v_separation", 6)
	pos_vb.add_child(pos_btn_row)

	var apply_default_pos_btn := Button.new()
	apply_default_pos_btn.text = "デフォルト座標を一括設定"
	apply_default_pos_btn.pressed.connect(func() -> void:
		for si in range(EnemyTroopData.MAX_TROOP_ENEMIES):
			var def_p: Vector2 = _EnemyTroopPreviewControl.get_default_slot_position(si)
			tr.set_enemy_position(si, def_p.x, def_p.y)
		_mark_dirty()
		_rebuild_troop_detail()
	)
	pos_btn_row.add_child(apply_default_pos_btn)

	var auto_stagger_btn := Button.new()
	auto_stagger_btn.text = "千鳥配置で自動整列（体数別横×縦列）"
	auto_stagger_btn.pressed.connect(func() -> void:
		tr.apply_auto_arrange_with_stagger(true)
		_mark_dirty()
		_rebuild_troop_detail()
	)
	pos_btn_row.add_child(auto_stagger_btn)

	var reset_pos_btn := Button.new()
	reset_pos_btn.text = "全座標を (0, 0) 自動整列へリセット"
	reset_pos_btn.pressed.connect(func() -> void:
		tr.enemy_x_positions = PackedFloat64Array()
		tr.enemy_y_positions = PackedFloat64Array()
		_mark_dirty()
		_rebuild_troop_detail()
	)
	pos_btn_row.add_child(reset_pos_btn)

	var reset_form_btn := Button.new()
	reset_form_btn.text = "全列設定を自動判定にリセット"
	reset_form_btn.pressed.connect(func() -> void:
		tr.reset_enemy_formations_to_auto()
		_mark_dirty()
		_rebuild_troop_detail()
	)
	pos_btn_row.add_child(reset_form_btn)

	var tol_row := HFlowContainer.new()
	tol_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tol_row.add_theme_constant_override("h_separation", 12)
	tol_row.add_theme_constant_override("v_separation", 4)
	pos_vb.add_child(tol_row)

	var ry_box := HBoxContainer.new()
	ry_box.add_theme_constant_override("separation", 6)
	tol_row.add_child(ry_box)
	var ry_lbl := Label.new()
	ry_lbl.text = "横列自動判定 Y許容幅(px):"
	ry_box.add_child(ry_lbl)
	var ry_spin := SpinBox.new()
	ry_spin.min_value = 0.0
	ry_spin.max_value = 500.0
	ry_spin.step = 1.0
	ry_spin.value = tr.row_tolerance_y
	ry_spin.custom_minimum_size = Vector2(88, 0)
	ry_spin.value_changed.connect(func(v: float) -> void:
		if _is_rebuilding:
			return
		tr.row_tolerance_y = v
		_mark_dirty()
		preview_ctrl.queue_redraw()
	)
	ry_box.add_child(ry_spin)

	var cx_box := HBoxContainer.new()
	cx_box.add_theme_constant_override("separation", 6)
	tol_row.add_child(cx_box)
	var cx_lbl := Label.new()
	cx_lbl.text = "縦列自動判定 X許容幅(px / 千鳥配置吸収):"
	cx_box.add_child(cx_lbl)
	var cx_spin := SpinBox.new()
	cx_spin.min_value = 0.0
	cx_spin.max_value = 500.0
	cx_spin.step = 1.0
	cx_spin.value = tr.col_tolerance_x
	cx_spin.custom_minimum_size = Vector2(88, 0)
	cx_spin.value_changed.connect(func(v: float) -> void:
		if _is_rebuilding:
			return
		tr.col_tolerance_x = v
		_mark_dirty()
		preview_ctrl.queue_redraw()
	)
	cx_box.add_child(cx_spin)

	var form_note := Label.new()
	form_note.text = "※ 3〜4体: 横2×縦2 / 5〜6体: 横3×縦2 / 7〜8体: 横4×縦2 / 9〜10体: 横5×縦2。横列・縦列を個別設定すると座標自動判定より優先されます。"
	form_note.modulate = Color(0.75, 0.88, 0.96)
	_configure_wrapping_label(form_note)
	pos_vb.add_child(form_note)

	var pos_grid := GridContainer.new()
	pos_grid.columns = 1
	pos_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pos_grid.add_theme_constant_override("h_separation", 12)
	pos_grid.add_theme_constant_override("v_separation", 4)
	pos_vb.add_child(pos_grid)

	for si in range(EnemyTroopData.MAX_TROOP_ENEMIES):
		var prow := HFlowContainer.new()
		prow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		prow.add_theme_constant_override("h_separation", 6)
		prow.add_theme_constant_override("v_separation", 4)
		pos_grid.add_child(prow)

		var eid_for_slot := cur_ids[si].strip_edges() if si < cur_ids.size() else ""
		var slot_state_lbl := Label.new()
		slot_state_lbl.custom_minimum_size = Vector2(96, 0)
		if eid_for_slot.is_empty():
			slot_state_lbl.text = "敵%02d (空):" % (si + 1)
			slot_state_lbl.modulate = Color(0.75, 0.80, 0.88)
		else:
			slot_state_lbl.text = "敵%02d (設定済):" % (si + 1)
			slot_state_lbl.modulate = Color(0.95, 0.90, 0.72)
		prow.add_child(slot_state_lbl)

		var xl := Label.new()
		xl.text = "X:"
		prow.add_child(xl)

		var x_spin := SpinBox.new()
		x_spin.min_value = 0.0
		x_spin.max_value = 9999.0
		x_spin.step = 1.0
		x_spin.custom_minimum_size = Vector2(78, 0)
		x_spin.value = tr.get_enemy_x(si)
		var slot_i := si
		x_spin.value_changed.connect(func(v: float) -> void:
			if _is_rebuilding:
				return
			tr.set_enemy_x(slot_i, v)
			_mark_dirty()
			preview_ctrl.queue_redraw()
		)
		prow.add_child(x_spin)

		var yl := Label.new()
		yl.text = "Y:"
		prow.add_child(yl)

		var y_spin := SpinBox.new()
		y_spin.min_value = 0.0
		y_spin.max_value = 9999.0
		y_spin.step = 1.0
		y_spin.custom_minimum_size = Vector2(78, 0)
		y_spin.value = tr.get_enemy_y(si)
		y_spin.value_changed.connect(func(v: float) -> void:
			if _is_rebuilding:
				return
			tr.set_enemy_y(slot_i, v)
			_mark_dirty()
			preview_ctrl.queue_redraw()
		)
		prow.add_child(y_spin)

		var row_opt := OptionButton.new()
		row_opt.add_item("横:自動", 0)
		row_opt.add_item("横1(前)", 1)
		row_opt.add_item("横2(後)", 2)
		row_opt.add_item("横3", 3)
		row_opt.add_item("横4", 4)
		row_opt.add_item("横5", 5)
		var cur_er := tr.get_enemy_row(si)
		row_opt.selected = clampi(cur_er + 1, 0, 5)
		row_opt.item_selected.connect(func(sel_idx: int) -> void:
			if _is_rebuilding:
				return
			tr.set_enemy_row(slot_i, sel_idx - 1)
			_mark_dirty()
			preview_ctrl.queue_redraw()
		)
		prow.add_child(row_opt)

		var col_opt := OptionButton.new()
		col_opt.add_item("縦:自動", 0)
		for ci in range(1, 6):
			col_opt.add_item("縦%d" % ci, ci)
		var cur_ec := tr.get_enemy_col(si)
		col_opt.selected = clampi(cur_ec + 1, 0, 5)
		col_opt.item_selected.connect(func(sel_idx: int) -> void:
			if _is_rebuilding:
				return
			tr.set_enemy_col(slot_i, sel_idx - 1)
			_mark_dirty()
			preview_ctrl.queue_redraw()
		)
		prow.add_child(col_opt)

	# ランダム敵指定（ランダムグループ1〜3）
	for g_idx in range(1, 4):
		_build_troop_random_group_section(tr, g_idx, "random_group_%d" % g_idx, enemy_choices)

	# 逃走設定
	var esc_grid := _create_section_grid(_troop_detail_box, "逃走設定", 2)
	_add_float_field(esc_grid, "逃走成功率（基本逃走率: 1.0=100%）", tr, "escape_success_rate", 0.0, 1.0, 0.0001)
	_add_bool_field(esc_grid, "敵レベルに影響するか（基本逃走率 × 味方平均Lv ÷ 敵平均Lv）", tr, "escape_affected_by_enemy_level")

	# 勝利条件・ターン経過での勝利判定
	var troop_rule_grid := _create_section_grid(_troop_detail_box, "勝利条件・ターン経過での勝利判定", 2)
	var victory_cond_opts := [
		{ "id": BattleManager.TROOP_VICTORY_ALL_ENEMIES, "label": "敵全体の全滅" },
		{ "id": BattleManager.TROOP_VICTORY_SPECIFIC_ENEMIES, "label": "指定敵の全滅（敵1〜10から複数選択）" },
	]
	_add_enum_field(troop_rule_grid, "勝利条件", tr, "victory_condition", victory_cond_opts)
	var turn_res_opts := [
		{ "id": BattleManager.TROOP_TURN_RESULT_VICTORY, "label": "勝利" },
		{ "id": BattleManager.TROOP_TURN_RESULT_DEFEAT, "label": "敗北" },
		{ "id": BattleManager.TROOP_TURN_RESULT_DRAW, "label": "引き分け" },
		{ "id": BattleManager.TROOP_TURN_RESULT_ABORT, "label": "中断" },
	]
	_add_enum_field(troop_rule_grid, "ターン経過での勝利判定", tr, "turn_limit_result", turn_res_opts)
	_add_int_field(troop_rule_grid, "勝敗条件ターン数（0=無効 / 指定ターン終了時に判定）", tr, "turn_limit_turns", 0, 9999)

	var target_slots_grid := _create_section_grid(_troop_detail_box, "勝利条件「指定敵の全滅」の対象スロット（敵1〜10・複数設定可）", 5)
	var cur_vslots: PackedInt32Array = tr.victory_target_slot_indices
	for vs_i in range(EnemyTroopData.MAX_TROOP_ENEMIES):
		var cb := CheckBox.new()
		cb.text = "敵%d" % (vs_i + 1)
		_configure_wrapping_checkbox(cb)
		cb.button_pressed = cur_vslots.has(vs_i)
		var slot_idx := vs_i
		cb.toggled.connect(func(pressed: bool) -> void:
			if _is_rebuilding:
				return
			var next_arr := PackedInt32Array()
			var existing: PackedInt32Array = tr.victory_target_slot_indices
			for v in existing:
				if int(v) != slot_idx and not next_arr.has(int(v)):
					next_arr.push_back(int(v))
			if pressed:
				next_arr.push_back(slot_idx)
			tr.victory_target_slot_indices = next_arr
			_mark_dirty()
		)
		target_slots_grid.add_child(cb)

	# 職業経験値設定（職業経験値制でのみ有効）
	var troop_job_grid := _create_section_grid(_troop_detail_box, "職業経験値設定（職業経験値制でのみ有効）", 2)
	_add_int_field(troop_job_grid, "職業経験値獲得上限Lv（0=上限なし）", tr, "job_exp_level_cap", 0, 999)
	_add_int_field(troop_job_grid, "獲得職業経験値", tr, "reward_job_exp", 0, 999999)

	# 連戦設定（複数設定可・各エントリに複数条件＋再戦先敵グループ＋連戦前後コモン）
	var troop_ce_entries := _get_common_event_entries()
	_build_troop_chain_section(tr, troop_ce_entries)

	# 敵グループ用コモンイベント呼び出し（8種）
	var troop_ce_grid := _create_section_grid(_troop_detail_box, "コモンイベント呼び出し（未指定＝呼び出しなし）", 2)
	_add_string_option_field_stacked(troop_ce_grid, "戦闘開始時コモンイベント", tr, "common_event_battle_start", troop_ce_entries, "なし（未指定）")
	_add_string_option_field_stacked(troop_ce_grid, "戦闘終了時コモンイベント", tr, "common_event_battle_end", troop_ce_entries, "なし（未指定）")
	_add_string_option_field_stacked(troop_ce_grid, "ターン開始時コモンイベント", tr, "common_event_turn_start", troop_ce_entries, "なし（未指定）")
	_add_string_option_field_stacked(troop_ce_grid, "ターン終了時コモンイベント", tr, "common_event_turn_end", troop_ce_entries, "なし（未指定）")
	_add_string_option_field_stacked(troop_ce_grid, "一行動開始時コモンイベント", tr, "common_event_action_start", troop_ce_entries, "なし（未指定）")
	_add_string_option_field_stacked(troop_ce_grid, "一行動終了時コモンイベント", tr, "common_event_action_end", troop_ce_entries, "なし（未指定）")
	_add_string_option_field_stacked(troop_ce_grid, "戦闘不能時コモンイベント", tr, "common_event_ko", troop_ce_entries, "なし（未指定）")
	_add_string_option_field_stacked(troop_ce_grid, "連戦終了後コモン", tr, "common_event_chain_end", troop_ce_entries, "なし（未指定）")

	_is_rebuilding = false



func _get_troop_entries() -> Array:
	var out: Array = []
	if _enemy_troop_db != null:
		for t: EnemyTroopData in _enemy_troop_db.troops:
			if t != null:
				var tid := t.troop_id.strip_edges()
				var tname := t.display_name.strip_edges()
				out.append({
					"id": tid,
					"name": tname,
					"label": "%s (%s)" % [tname, tid] if not tname.is_empty() else tid,
				})
	return out


func _build_troop_chain_section(tr: EnemyTroopData, ce_entries: Array) -> void:
	var hdr := Label.new()
	hdr.text = "■ 連戦設定（敵グループ全滅後に条件を満たすと別敵グループへ連戦・報酬は全連戦終了時に一括獲得）"
	hdr.add_theme_color_override("font_color", Color(0.55, 0.88, 1.0))
	_configure_wrapping_label(hdr)
	_troop_detail_box.add_child(hdr)

	var panel := PanelContainer.new()
	panel.name = "TroopChainSectionPanel"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_troop_detail_box.add_child(panel)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 8)
	panel.add_child(vb)

	var troop_entries := _get_troop_entries()
	var flag_entries := _get_flag_entries()
	var cond_type_opts := [
		{ "id": BattleManager.CHAIN_COND_PROBABILITY, "label": "A値の確率" },
		{ "id": BattleManager.CHAIN_COND_CHAIN_COUNT_LE, "label": "連戦回数が B値 以下" },
		{ "id": BattleManager.CHAIN_COND_CHAIN_COUNT_GE, "label": "連戦回数が C値 以上" },
		{ "id": BattleManager.CHAIN_COND_CHAIN_COUNT_MOD, "label": "連戦回数が (D値 + (E値 × n)) と同じ" },
		{ "id": BattleManager.CHAIN_COND_FLAG_ON, "label": "フラグが ON" },
		{ "id": BattleManager.CHAIN_COND_FLAG_OFF, "label": "フラグが OFF" },
		{ "id": BattleManager.CHAIN_COND_TURN_LE, "label": "現在ターン数が F値 以下" },
		{ "id": BattleManager.CHAIN_COND_TURN_GE, "label": "現在ターン数が G値 以上" },
		{ "id": BattleManager.CHAIN_COND_TURN_MOD, "label": "現在ターン数が (H値 + (I値 × n)) と同じ" },
	]

	var entries: Array = tr.chain_entries
	if entries.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "（連戦設定は登録されていません。下の「+ 連戦設定を追加」から追加できます）"
		empty_lbl.modulate = Color(0.75, 0.78, 0.85)
		_configure_wrapping_label(empty_lbl)
		vb.add_child(empty_lbl)
	else:
		for ei in range(entries.size()):
			var entry := entries[ei] as EnemyTroopChainEntry
			if entry == null:
				continue
			var card := PanelContainer.new()
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			vb.add_child(card)
			var cvb := VBoxContainer.new()
			cvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cvb.add_theme_constant_override("separation", 6)
			card.add_child(cvb)

			var top_row := HBoxContainer.new()
			top_row.add_theme_constant_override("separation", 8)
			cvb.add_child(top_row)

			var title_lbl := Label.new()
			title_lbl.text = "連戦設定 #%d" % (ei + 1)
			title_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.55))
			title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			top_row.add_child(title_lbl)

			var del_entry_btn := Button.new()
			del_entry_btn.text = "この連戦設定を削除"
			var del_ei := ei
			del_entry_btn.pressed.connect(func() -> void:
				var next_entries: Array[EnemyTroopChainEntry] = []
				for k in range(tr.chain_entries.size()):
					if k != del_ei and tr.chain_entries[k] != null:
						next_entries.append(tr.chain_entries[k])
				tr.chain_entries = next_entries
				_mark_dirty()
				call_deferred("_rebuild_troop_detail")
			)
			top_row.add_child(del_entry_btn)

			var egrid := GridContainer.new()
			egrid.columns = 2
			egrid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			egrid.add_theme_constant_override("h_separation", 10)
			egrid.add_theme_constant_override("v_separation", 6)
			cvb.add_child(egrid)
			_add_string_option_field_stacked(egrid, "再戦先敵グループ", entry, "next_troop_id", troop_entries, "未指定（無効）")
			_add_string_option_field_stacked(egrid, "連戦呼び出し前コモン", entry, "pre_common_event_id", ce_entries, "なし（未指定）")
			_add_string_option_field_stacked(egrid, "連戦呼び出し後コモン", entry, "post_common_event_id", ce_entries, "なし（未指定）")

			var cond_hdr := Label.new()
			cond_hdr.text = "連戦条件（すべて満たす時に発動 / 0件なら無条件発動）"
			cond_hdr.add_theme_font_size_override("font_size", 12)
			cond_hdr.add_theme_color_override("font_color", Color(0.75, 0.90, 0.98))
			_configure_wrapping_label(cond_hdr)
			cvb.add_child(cond_hdr)

			var conds: Array = entry.conditions
			for ci in range(conds.size()):
				var cond := conds[ci] as EnemyTroopChainCondition
				if cond == null:
					continue
				var crow := HBoxContainer.new()
				crow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				crow.add_theme_constant_override("separation", 6)
				cvb.add_child(crow)

				var ctype_opt := OptionButton.new()
				_configure_wrapping_option_button(ctype_opt, true)
				ctype_opt.custom_minimum_size = Vector2(180, 0)
				var sel_ct := 0
				for oi in range(cond_type_opts.size()):
					ctype_opt.add_item(str(cond_type_opts[oi]["label"]), int(cond_type_opts[oi]["id"]))
					if int(cond_type_opts[oi]["id"]) == cond.condition_type:
						sel_ct = oi
				ctype_opt.select(sel_ct)
				ctype_opt.item_selected.connect(func(idx: int) -> void:
					if _is_rebuilding:
						return
					cond.condition_type = ctype_opt.get_item_id(idx)
					_mark_dirty()
					call_deferred("_rebuild_troop_detail")
				)
				crow.add_child(ctype_opt)

				match cond.condition_type:
					BattleManager.CHAIN_COND_PROBABILITY:
						var plbl := Label.new()
						plbl.text = "A値(確率):"
						crow.add_child(plbl)
						var pspin := SpinBox.new()
						pspin.min_value = 0.0
						pspin.max_value = 1.0
						pspin.step = 0.01
						pspin.value = cond.probability
						pspin.value_changed.connect(func(v: float) -> void:
							if _is_rebuilding:
								return
							cond.probability = v
							_mark_dirty()
						)
						crow.add_child(pspin)
					BattleManager.CHAIN_COND_CHAIN_COUNT_LE, BattleManager.CHAIN_COND_CHAIN_COUNT_GE, BattleManager.CHAIN_COND_TURN_LE, BattleManager.CHAIN_COND_TURN_GE:
						var vlbl := Label.new()
						vlbl.text = "値:"
						crow.add_child(vlbl)
						var vspin := SpinBox.new()
						vspin.min_value = 0
						vspin.max_value = 9999
						vspin.step = 1
						vspin.value = cond.value_a
						vspin.value_changed.connect(func(v: float) -> void:
							if _is_rebuilding:
								return
							cond.value_a = int(v)
							_mark_dirty()
						)
						crow.add_child(vspin)
					BattleManager.CHAIN_COND_CHAIN_COUNT_MOD, BattleManager.CHAIN_COND_TURN_MOD:
						var dlbl := Label.new()
						dlbl.text = "基準(D/H):"
						crow.add_child(dlbl)
						var dspin := SpinBox.new()
						dspin.min_value = 0
						dspin.max_value = 9999
						dspin.step = 1
						dspin.value = cond.value_a
						dspin.value_changed.connect(func(v: float) -> void:
							if _is_rebuilding:
								return
							cond.value_a = int(v)
							_mark_dirty()
						)
						crow.add_child(dspin)
						var elbl := Label.new()
						elbl.text = "間隔(E/I):"
						crow.add_child(elbl)
						var espin := SpinBox.new()
						espin.min_value = 0
						espin.max_value = 9999
						espin.step = 1
						espin.value = cond.value_b
						espin.value_changed.connect(func(v: float) -> void:
							if _is_rebuilding:
								return
							cond.value_b = int(v)
							_mark_dirty()
						)
						crow.add_child(espin)
					BattleManager.CHAIN_COND_FLAG_ON, BattleManager.CHAIN_COND_FLAG_OFF:
						var fopt := OptionButton.new()
						_configure_wrapping_option_button(fopt, true)
						fopt.add_item("（フラグ未指定）", 0)
						var sel_fi := 0
						for fi in range(flag_entries.size()):
							var fd: Dictionary = flag_entries[fi]
							fopt.add_item(str(fd["label"]), fi + 1)
							if str(fd["id"]) == cond.flag_key:
								sel_fi = fi + 1
						fopt.select(sel_fi)
						fopt.item_selected.connect(func(idx: int) -> void:
							if _is_rebuilding:
								return
							if idx <= 0 or idx - 1 >= flag_entries.size():
								cond.flag_key = ""
							else:
								cond.flag_key = str(flag_entries[idx - 1]["id"])
							_mark_dirty()
						)
						crow.add_child(fopt)

				var del_cond_btn := Button.new()
				del_cond_btn.text = "削除"
				var del_ci := ci
				del_cond_btn.pressed.connect(func() -> void:
					var next_conds: Array[EnemyTroopChainCondition] = []
					for k in range(entry.conditions.size()):
						if k != del_ci and entry.conditions[k] != null:
							next_conds.append(entry.conditions[k])
					entry.conditions = next_conds
					_mark_dirty()
					call_deferred("_rebuild_troop_detail")
				)
				crow.add_child(del_cond_btn)

			var add_cond_btn := Button.new()
			add_cond_btn.text = "+ 連戦条件を追加"
			add_cond_btn.pressed.connect(func() -> void:
				var nc := EnemyTroopChainCondition.new()
				var arr: Array[EnemyTroopChainCondition] = []
				for existing_c in entry.conditions:
					if existing_c != null:
						arr.append(existing_c)
				arr.append(nc)
				entry.conditions = arr
				_mark_dirty()
				call_deferred("_rebuild_troop_detail")
			)
			cvb.add_child(add_cond_btn)

	var add_entry_btn := Button.new()
	add_entry_btn.name = "AddTroopChainEntryButton"
	add_entry_btn.text = "+ 連戦設定を追加"
	add_entry_btn.pressed.connect(func() -> void:
		var ne := EnemyTroopChainEntry.new()
		var arr: Array[EnemyTroopChainEntry] = []
		for existing_e in tr.chain_entries:
			if existing_e != null:
				arr.append(existing_e)
		arr.append(ne)
		tr.chain_entries = arr
		_mark_dirty()
		call_deferred("_rebuild_troop_detail")
	)
	vb.add_child(add_entry_btn)


func _build_troop_random_group_section(
		tr: EnemyTroopData,
		group_index: int,
		prop_name: String,
		enemy_choices: Array) -> void:
	var hdr := Label.new()
	hdr.text = "■ %s（重み付きランダム抽選リスト）" % EnemyTroopData.get_random_group_display_name(group_index)
	hdr.add_theme_color_override("font_color", Color(0.45, 0.78, 0.98))
	_configure_wrapping_label(hdr)
	_troop_detail_box.add_child(hdr)

	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_troop_detail_box.add_child(panel)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 6)
	panel.add_child(vb)

	var entries: Array = tr.get(prop_name)
	if entries.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "（候補が登録されていません。下の「+ 候補を追加」から敵キャラを追加してください）"
		empty_lbl.modulate = Color(0.75, 0.78, 0.85)
		_configure_wrapping_label(empty_lbl)
		vb.add_child(empty_lbl)
	else:
		for i in range(entries.size()):
			var entry := entries[i] as EnemyTroopRandomEntry
			if entry == null:
				continue
			var row := HBoxContainer.new()
			row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_theme_constant_override("separation", 6)
			vb.add_child(row)

			var idx_lbl := Label.new()
			idx_lbl.text = "候補%02d:" % (i + 1)
			idx_lbl.custom_minimum_size = Vector2(72, 0)
			row.add_child(idx_lbl)

			var eopt := OptionButton.new()
			_configure_wrapping_option_button(eopt, true)
			var row_opts: Array = enemy_choices.duplicate(true)
			var cur_eid := entry.enemy_id
			var found_idx := -1
			for j in range(row_opts.size()):
				if str(row_opts[j]["id"]) == cur_eid:
					found_idx = j
					break
			if found_idx < 0:
				row_opts.push_front({ "id": cur_eid, "label": "(未登録) %s" % cur_eid })
				found_idx = 0
			for j in range(row_opts.size()):
				eopt.add_item(str(row_opts[j]["label"]), j)
			eopt.select(found_idx)
			eopt.item_selected.connect(func(sel: int) -> void:
				if _is_rebuilding or sel < 0 or sel >= row_opts.size():
					return
				entry.enemy_id = str(row_opts[sel]["id"])
				_mark_dirty()
			)
			row.add_child(eopt)

			var w_lbl := Label.new()
			w_lbl.text = "出現優先度:"
			row.add_child(w_lbl)

			var w_spin := SpinBox.new()
			w_spin.min_value = 0.0
			w_spin.max_value = 999999.0
			w_spin.step = 0.01
			w_spin.custom_minimum_size = Vector2(96, 0)
			w_spin.value = entry.weight
			w_spin.value_changed.connect(func(v: float) -> void:
				if _is_rebuilding:
					return
				entry.weight = v
				_mark_dirty()
			)
			row.add_child(w_spin)

			var slot_idx := i
			var del_btn := Button.new()
			del_btn.text = "削除"
			del_btn.pressed.connect(func() -> void:
				var updated: Array = tr.get(prop_name).duplicate()
				if slot_idx >= 0 and slot_idx < updated.size():
					updated.remove_at(slot_idx)
					tr.set(prop_name, updated)
					_mark_dirty()
					_rebuild_troop_detail()
			)
			row.add_child(del_btn)

	var add_row := HBoxContainer.new()
	add_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_row.add_theme_constant_override("separation", 8)
	vb.add_child(add_row)

	var add_opt := OptionButton.new()
	_configure_wrapping_option_button(add_opt, true)
	for i in range(enemy_choices.size()):
		add_opt.add_item(str(enemy_choices[i]["label"]), i)
	add_row.add_child(add_opt)

	var add_btn := Button.new()
	add_btn.text = "+ 候補を追加"
	add_btn.disabled = enemy_choices.is_empty()
	add_btn.pressed.connect(func() -> void:
		var sel := add_opt.get_selected_id()
		if sel >= 0 and sel < enemy_choices.size():
			var updated: Array = tr.get(prop_name).duplicate()
			var new_entry := EnemyTroopRandomEntry.new()
			new_entry.enemy_id = str(enemy_choices[sel]["id"])
			new_entry.weight = 1.0
			updated.push_back(new_entry)
			tr.set(prop_name, updated)
			_mark_dirty()
			_rebuild_troop_detail()
	)
	add_row.add_child(add_btn)


func _get_padded_troop_spawn_rates(tr: EnemyTroopData) -> PackedFloat64Array:
	var rates := PackedFloat64Array()
	if tr == null:
		return rates
	var existing: PackedFloat64Array = tr.enemy_spawn_rates
	for i in range(tr.enemy_ids.size()):
		rates.push_back(existing[i] if i < existing.size() else 1.0)
	return rates


func _get_padded_troop_level_fixed(tr: EnemyTroopData) -> PackedInt32Array:
	var out := PackedInt32Array()
	if tr == null:
		return out
	for i in range(tr.enemy_ids.size()):
		out.push_back(tr.get_enemy_level_override_fixed_at(i))
	return out


func _get_padded_troop_level_var_keys(tr: EnemyTroopData) -> PackedStringArray:
	var out := PackedStringArray()
	if tr == null:
		return out
	for i in range(tr.enemy_ids.size()):
		out.push_back(tr.get_enemy_level_override_var_key_at(i))
	return out


# ============================================================================
# フラグ名DB / 通常変数名DB / 小数点変数名DB / 文字列変数名DB 編集
# ============================================================================

func _refresh_named_db_list(db_obj: Object, list_ctrl: ItemList, cur_idx: int) -> int:
	if list_ctrl == null:
		return -1
	list_ctrl.clear()
	if db_obj == null:
		return -1
	var arr: Array = db_obj.get("entries")
	for i in range(arr.size()):
		var entry: NamedKeyData = arr[i] as NamedKeyData
		if entry == null:
			continue
		list_ctrl.add_item("%02d: [%s] %s" % [i + 1, entry.key_id, entry.display_name])
	if arr.is_empty():
		return -1
	var next_idx := clampi(cur_idx, 0, arr.size() - 1)
	list_ctrl.select(next_idx)
	return next_idx


func _add_named_db_entry(db_obj: Object, prefix_name: String) -> int:
	if db_obj == null:
		return -1
	var arr: Array = db_obj.get("entries")
	var next_num := arr.size() + 1
	var candidate_id := str(next_num)
	while db_obj.has_method("has_key") and bool(db_obj.call("has_key", candidate_id)):
		next_num += 1
		candidate_id = str(next_num)
	var item := NamedKeyData.new()
	item.key_id = candidate_id
	item.display_name = "%s %s" % [prefix_name, candidate_id]
	item.description = ""
	arr.append(item)
	db_obj.set("entries", arr)
	_mark_dirty()
	return arr.size() - 1


func _dup_named_db_entry(db_obj: Object, cur_idx: int) -> int:
	if db_obj == null:
		return -1
	var arr: Array = db_obj.get("entries")
	if cur_idx < 0 or cur_idx >= arr.size():
		return cur_idx
	var src: NamedKeyData = arr[cur_idx] as NamedKeyData
	if src == null:
		return cur_idx
	var copy: NamedKeyData = src.duplicate(true) as NamedKeyData
	copy.key_id = "%s_copy" % src.key_id
	copy.display_name = "%s (複製)" % src.display_name
	arr.insert(cur_idx + 1, copy)
	db_obj.set("entries", arr)
	_mark_dirty()
	return cur_idx + 1


func _del_named_db_entry(db_obj: Object, cur_idx: int) -> int:
	if db_obj == null:
		return -1
	var arr: Array = db_obj.get("entries")
	if cur_idx < 0 or cur_idx >= arr.size():
		return cur_idx
	arr.remove_at(cur_idx)
	db_obj.set("entries", arr)
	_mark_dirty()
	return mini(cur_idx, arr.size() - 1)


func _rebuild_named_db_detail(
		detail_box: VBoxContainer,
		db_obj: Object,
		cur_idx: int,
		section_title: String,
		id_label: String,
		name_label: String,
		on_list_refresh: Callable) -> void:
	if detail_box == null:
		return
	_is_rebuilding = true
	_clear_children(detail_box)

	if db_obj == null:
		_is_rebuilding = false

		return
	var arr: Array = db_obj.get("entries")
	if cur_idx < 0 or cur_idx >= arr.size():
		var hint := Label.new()
		hint.text = "左の一覧から項目を選択するか、「追加」で新規登録してください。"
		detail_box.add_child(hint)
		_is_rebuilding = false

		return

	var entry: NamedKeyData = arr[cur_idx] as NamedKeyData
	var grid := _create_section_grid(detail_box, section_title, 1)
	_add_text_field(grid, id_label, entry, "key_id", on_list_refresh, "例: 1 または boss_defeated")
	_add_text_field(grid, name_label, entry, "display_name", on_list_refresh, "例: ボス撃破済み")
	_add_text_field(grid, "メモ / 説明", entry, "description", Callable(), "用途メモ（任意）")
	_add_bool_field(grid, "周回時初期化（ON=リセット / OFF=二周目へ引き継ぎ）", entry, "reset_on_new_game_plus")

	var note := Label.new()
	note.text = "※ここで登録した項目は、イベントコマンドの操作対象・条件分岐の選択肢として直接参照されます。"
	note.modulate = Color(0.72, 0.86, 0.98)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_box.add_child(note)
	_is_rebuilding = false



func _refresh_flag_name_list() -> void:
	_selected_flag_name_idx = _refresh_named_db_list(_flag_name_db, _flag_name_list, _selected_flag_name_idx)


func _on_add_flag_name() -> void:
	_selected_flag_name_idx = _add_named_db_entry(_flag_name_db, "フラグ")
	_refresh_flag_name_list()
	_rebuild_flag_name_detail()


func _on_dup_flag_name() -> void:
	_selected_flag_name_idx = _dup_named_db_entry(_flag_name_db, _selected_flag_name_idx)
	_refresh_flag_name_list()
	_rebuild_flag_name_detail()


func _on_del_flag_name() -> void:
	_selected_flag_name_idx = _del_named_db_entry(_flag_name_db, _selected_flag_name_idx)
	_refresh_flag_name_list()
	_rebuild_flag_name_detail()


func _rebuild_flag_name_detail() -> void:
	_rebuild_named_db_detail(_flag_name_detail_box, _flag_name_db, _selected_flag_name_idx, "フラグ名定義 (flag_name_database.tres)", "フラグID / 番号", "フラグ名", _refresh_flag_name_list)


func _refresh_int_var_name_list() -> void:
	_selected_int_var_name_idx = _refresh_named_db_list(_int_var_name_db, _int_var_name_list, _selected_int_var_name_idx)


func _on_add_int_var_name() -> void:
	_selected_int_var_name_idx = _add_named_db_entry(_int_var_name_db, "通常変数")
	_refresh_int_var_name_list()
	_rebuild_int_var_name_detail()


func _on_dup_int_var_name() -> void:
	_selected_int_var_name_idx = _dup_named_db_entry(_int_var_name_db, _selected_int_var_name_idx)
	_refresh_int_var_name_list()
	_rebuild_int_var_name_detail()


func _on_del_int_var_name() -> void:
	_selected_int_var_name_idx = _del_named_db_entry(_int_var_name_db, _selected_int_var_name_idx)
	_refresh_int_var_name_list()
	_rebuild_int_var_name_detail()


func _rebuild_int_var_name_detail() -> void:
	_rebuild_named_db_detail(_int_var_name_detail_box, _int_var_name_db, _selected_int_var_name_idx, "通常変数名定義 (int_var_name_database.tres)", "通常変数ID / 番号", "通常変数名", _refresh_int_var_name_list)


func _refresh_float_var_name_list() -> void:
	_selected_float_var_name_idx = _refresh_named_db_list(_float_var_name_db, _float_var_name_list, _selected_float_var_name_idx)


func _on_add_float_var_name() -> void:
	_selected_float_var_name_idx = _add_named_db_entry(_float_var_name_db, "小数点変数")
	_refresh_float_var_name_list()
	_rebuild_float_var_name_detail()


func _on_dup_float_var_name() -> void:
	_selected_float_var_name_idx = _dup_named_db_entry(_float_var_name_db, _selected_float_var_name_idx)
	_refresh_float_var_name_list()
	_rebuild_float_var_name_detail()


func _on_del_float_var_name() -> void:
	_selected_float_var_name_idx = _del_named_db_entry(_float_var_name_db, _selected_float_var_name_idx)
	_refresh_float_var_name_list()
	_rebuild_float_var_name_detail()


func _rebuild_float_var_name_detail() -> void:
	_rebuild_named_db_detail(_float_var_name_detail_box, _float_var_name_db, _selected_float_var_name_idx, "小数点変数名定義 (float_var_name_database.tres)", "小数点変数ID / 番号", "小数点変数名", _refresh_float_var_name_list)


func _refresh_string_var_name_list() -> void:
	_selected_string_var_name_idx = _refresh_named_db_list(_string_var_name_db, _string_var_name_list, _selected_string_var_name_idx)


func _on_add_string_var_name() -> void:
	_selected_string_var_name_idx = _add_named_db_entry(_string_var_name_db, "文字列変数")
	_refresh_string_var_name_list()
	_rebuild_string_var_name_detail()


func _on_dup_string_var_name() -> void:
	_selected_string_var_name_idx = _dup_named_db_entry(_string_var_name_db, _selected_string_var_name_idx)
	_refresh_string_var_name_list()
	_rebuild_string_var_name_detail()


func _on_del_string_var_name() -> void:
	_selected_string_var_name_idx = _del_named_db_entry(_string_var_name_db, _selected_string_var_name_idx)
	_refresh_string_var_name_list()
	_rebuild_string_var_name_detail()


func _rebuild_string_var_name_detail() -> void:
	_rebuild_named_db_detail(_string_var_name_detail_box, _string_var_name_db, _selected_string_var_name_idx, "文字列変数名定義 (string_var_name_database.tres)", "文字列変数ID / 番号", "文字列変数名", _refresh_string_var_name_list)


# ============================================================================
# システムDB 編集
# ============================================================================

func _rebuild_system_detail() -> void:
	if _system_detail_box == null:
		return
	_is_rebuilding = true
	_clear_children(_system_detail_box)

	var info_grid := _create_section_grid(_system_detail_box, "ゲーム基本情報 (resources/defaultgame/data/database/game_system_database.tres)", 2)
	_add_text_field(info_grid, "ゲーム名", _system_db, "game_name", Callable(), "例: オリジナルRPG")
	var ver_preview_lbl := Label.new()
	ver_preview_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ver_preview_lbl.add_theme_color_override("font_color", Color(0.65, 0.88, 1.0))
	var update_ver_preview := func() -> void:
		if _system_db != null and is_instance_valid(ver_preview_lbl):
			ver_preview_lbl.text = "バージョン表示プレビュー: %s（識別数値: %d）" % [
				_system_db.format_game_version_string(),
				_system_db.game_version_id,
			]
	_add_int_field(info_grid, "バージョン（メジャー）", _system_db, "game_version_major", 0, 999999, update_ver_preview)
	_add_int_field(info_grid, "バージョン（マイナー）", _system_db, "game_version_minor", 0, 999999, update_ver_preview)
	_add_int_field(info_grid, "バージョン（サブ）", _system_db, "game_version_sub", 0, 999999, update_ver_preview)
	_add_text_field(info_grid, "バージョン（前置）", _system_db, "game_version_prefix", update_ver_preview, "例: Ver")
	_add_text_field(info_grid, "バージョン（後置）", _system_db, "game_version_suffix", update_ver_preview, "例: beta / a")
	_add_int_field(info_grid, "バージョン（識別数値）", _system_db, "game_version_id", 0, 2147483647, update_ver_preview)
	info_grid.add_child(ver_preview_lbl)
	update_ver_preview.call()
	var staff_roll_opts := _collect_staff_roll_options_for_system()
	_add_string_option_field(info_grid, "クレジット用スタッフロール", _system_db, "credits_staff_roll_id", staff_roll_opts, "(なし)")

	_build_system_window_skin_section()

	var logo_img_grid := _create_section_grid(_system_detail_box, "起動ロゴ画像", 1)
	_build_image_path_preview_field(
		logo_img_grid,
		"ロゴ画像（graphics/picture から指定・ゲーム起動時タイトル直前に表示／未指定時はスキップ）",
		_system_db,
		"logo_image_path",
		"picture",
		"Logo",
		"ファイル名または res://...（graphics/picture）"
	)

	var gameover_img_grid := _create_section_grid(_system_detail_box, "ゲームオーバー画像", 1)
	_build_image_path_preview_field(
		gameover_img_grid,
		"ゲームオーバー画像（graphics/gameover から指定・未指定時は既定背景）",
		_system_db,
		"gameover_image_path",
		"gameover",
		"GameOver",
		"ファイル名または res://...（graphics/gameover）"
	)

	var audio_grid := _create_section_grid(_system_detail_box, "システムオーディオ設定 (BGM / ME)", 2)
	var bgm_opts := _collect_audio_options_for_system(DatabaseStorage.AUDIO_CATEGORY_BGM)
	var me_opts := _collect_audio_options_for_system(DatabaseStorage.AUDIO_CATEGORY_ME)
	_add_string_option_field(audio_grid, "タイトルBGM", _system_db, "title_bgm_id", bgm_opts, "(なし)")
	_add_string_option_field(audio_grid, "戦闘BGM（デフォルト時）", _system_db, "battle_bgm_id", bgm_opts, "(なし)")
	_add_string_option_field(audio_grid, "勝利BGM（デフォルト時）", _system_db, "victory_bgm_id", bgm_opts, "(なし)")
	_add_string_option_field(audio_grid, "勝利ME（デフォルト時）", _system_db, "victory_me_id", me_opts, "(なし)")
	_add_string_option_field(audio_grid, "レベルアップME", _system_db, "level_up_me_id", me_opts, "(なし)")
	_add_string_option_field(audio_grid, "ゲームオーバーBGM", _system_db, "gameover_bgm_id", bgm_opts, "(なし)")
	_add_string_option_field(audio_grid, "ゲームオーバーME", _system_db, "gameover_me_id", me_opts, "(なし)")

	var sys_se_grid := _create_section_grid(_system_detail_box, "システムSE設定 (SE)", 2)
	var se_opts := _collect_audio_options_for_system(DatabaseStorage.AUDIO_CATEGORY_SE)
	_add_string_option_field(sys_se_grid, "ロゴ音", _system_db, "logo_se_id", se_opts, "(なし)")
	_add_string_option_field(sys_se_grid, "カーソル移動音", _system_db, "cursor_se_id", se_opts, "(なし)")
	_add_string_option_field(sys_se_grid, "決定音", _system_db, "ok_se_id", se_opts, "(なし)")
	_add_string_option_field(sys_se_grid, "キャンセル音", _system_db, "cancel_se_id", se_opts, "(なし)")
	_add_string_option_field(sys_se_grid, "ブザー音（選択不能時）", _system_db, "buzzer_se_id", se_opts, "(なし)")
	_add_string_option_field(sys_se_grid, "セーブ音", _system_db, "save_se_id", se_opts, "(なし)")
	_add_string_option_field(sys_se_grid, "ロード音", _system_db, "load_se_id", se_opts, "(なし)")
	_add_string_option_field(sys_se_grid, "セーブ削除音", _system_db, "save_delete_se_id", se_opts, "(なし)")
	_add_string_option_field(sys_se_grid, "装備音", _system_db, "equip_se_id", se_opts, "(なし)")
	_add_string_option_field(sys_se_grid, "アイテム使用音（移動時）", _system_db, "map_item_use_se_id", se_opts, "(なし)")
	_add_string_option_field(sys_se_grid, "スキル使用音（移動時）", _system_db, "map_skill_use_se_id", se_opts, "(なし)")
	_add_string_option_field(sys_se_grid, "ショップ音", _system_db, "shop_se_id", se_opts, "(なし)")

	var battle_basic_se_grid := _create_section_grid(_system_detail_box, "戦闘SE設定 (SE)", 2)
	_add_string_option_field(battle_basic_se_grid, "戦闘開始音", _system_db, "battle_start_se_id", se_opts, "(なし)")
	_add_string_option_field(battle_basic_se_grid, "逃走音", _system_db, "escape_se_id", se_opts, "(なし)")
	_add_string_option_field(battle_basic_se_grid, "レベルアップ音（戦闘終了後）", _system_db, "level_up_se_id", se_opts, "(なし)")
	_add_string_option_field(battle_basic_se_grid, "行動音（戦闘行動前）", _system_db, "action_se_id", se_opts, "(なし)")

	var battle_se_grid := _create_section_grid(_system_detail_box, "戦闘ダメージ・判定・反射SE設定 (SE)", 2)
	_add_string_option_field(battle_se_grid, "敵ダメージ音", _system_db, "enemy_damage_se_id", se_opts, "(なし)")
	_add_string_option_field(battle_se_grid, "味方ダメージ音", _system_db, "ally_damage_se_id", se_opts, "(なし)")
	_add_string_option_field(battle_se_grid, "敵クリティカル音", _system_db, "enemy_critical_se_id", se_opts, "(なし)")
	_add_string_option_field(battle_se_grid, "味方クリティカル音", _system_db, "ally_critical_se_id", se_opts, "(なし)")
	_add_string_option_field(battle_se_grid, "回復音", _system_db, "heal_se_id", se_opts, "(なし)")
	_add_string_option_field(battle_se_grid, "スキルミス音", _system_db, "skill_miss_se_id", se_opts, "(なし)")
	_add_string_option_field(battle_se_grid, "スキルガード音", _system_db, "skill_guard_se_id", se_opts, "(なし)")
	_add_string_option_field(battle_se_grid, "物理反射音", _system_db, "physical_reflect_se_id", se_opts, "(なし)")
	_add_string_option_field(battle_se_grid, "魔法反射音", _system_db, "magic_reflect_se_id", se_opts, "(なし)")
	_add_string_option_field(battle_se_grid, "その他反射音", _system_db, "other_reflect_se_id", se_opts, "(なし)")

	var elem_se_grid := _create_section_grid(_system_detail_box, "属性相性SE設定 (SE / 元の効果が回復の時は鳴らない)", 2)
	_add_string_option_field(elem_se_grid, "大弱点属性音（1.5より大きい）", _system_db, "element_super_weak_se_id", se_opts, "(なし)")
	_add_string_option_field(elem_se_grid, "弱点属性音（1.0より大きく1.5以下）", _system_db, "element_weak_se_id", se_opts, "(なし)")
	_add_string_option_field(elem_se_grid, "耐性属性音（0.5以上1.0未満）", _system_db, "element_resist_se_id", se_opts, "(なし)")
	_add_string_option_field(elem_se_grid, "大耐性属性音（0.0より大きく0.5未満）", _system_db, "element_super_resist_se_id", se_opts, "(なし)")
	_add_string_option_field(elem_se_grid, "無効属性音（0.0）", _system_db, "element_null_se_id", se_opts, "(なし)")
	_add_string_option_field(elem_se_grid, "吸収属性音（0.0未満）", _system_db, "element_absorb_se_id", se_opts, "(なし)")

	var ko_se_grid := _create_section_grid(_system_detail_box, "戦闘不能・撃破演出SE設定 (SE)", 2)
	_add_string_option_field(ko_se_grid, "敵戦闘不能音（撃破エフェクト「通常」のみ）", _system_db, "enemy_ko_se_id", se_opts, "(なし)")
	_add_string_option_field(ko_se_grid, "味方戦闘不能音", _system_db, "ally_ko_se_id", se_opts, "(なし)")
	_add_string_option_field(ko_se_grid, "ボス撃破音フラッシュ（崩落前）", _system_db, "boss_defeat_flash_se_id", se_opts, "(なし)")
	_add_string_option_field(ko_se_grid, "ボス撃破音崩落開始", _system_db, "boss_defeat_collapse_start_se_id", se_opts, "(なし)")
	_add_string_option_field(ko_se_grid, "ボス撃破音崩落中（1秒おき）", _system_db, "boss_defeat_collapse_loop_se_id", se_opts, "(なし)")

	_build_system_initial_position_section()
	_build_system_vehicle_settings_section()

	var startup_ev_grid := _create_section_grid(_system_detail_box, "ゲーム開始時イベント設定", 1)
	var start_cmds: Array = _system_db.game_start_event_commands
	var startup_row := HBoxContainer.new()
	startup_row.add_theme_constant_override("separation", 10)
	startup_ev_grid.add_child(startup_row)

	var startup_lbl := Label.new()
	startup_lbl.text = "ゲーム開始時に自動実行されるイベント（現在 %d 件）" % start_cmds.size()
	startup_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	startup_row.add_child(startup_lbl)

	var edit_startup_btn := Button.new()
	edit_startup_btn.text = "ゲーム開始時イベントを編集..."
	edit_startup_btn.custom_minimum_size = Vector2(220, 36)
	edit_startup_btn.pressed.connect(func() -> void:
		if _startup_event_editor == null or _system_db == null:
			return
		_startup_editing_cmds = _system_db.game_start_event_commands
		_startup_event_editor.open_for_command_list(
			"ゲーム開始時自動実行イベント",
			_startup_editing_cmds,
			true,
			_build_event_editor_db_overrides()
		)
	)
	startup_row.add_child(edit_startup_btn)

	if not start_cmds.is_empty():
		var preview_lines := PackedStringArray()
		var ctx := {
			"battler_db": _battler_db,
			"skill_db": _skill_db,
			"equipment_db": _equipment_db,
			"status_db": _status_db,
			"enemy_troop_db": _enemy_troop_db,
			"flag_name_db": _flag_name_db,
			"int_var_name_db": _int_var_name_db,
			"float_var_name_db": _float_var_name_db,
			"string_var_name_db": _string_var_name_db,
			"staff_roll_db": _staff_roll_db,
			"bgm_db": _bgm_db,
			"bgs_db": _bgs_db,
			"me_db": _me_db,
			"se_db": _se_db,
		}
		var max_preview := mini(start_cmds.size(), 6)
		for i in range(max_preview):
			if typeof(start_cmds[i]) == TYPE_DICTIONARY:
				preview_lines.push_back("  %02d: %s" % [i + 1, MapEventCommand.format_summary(start_cmds[i], ctx)])
		if start_cmds.size() > max_preview:
			preview_lines.push_back("  ...他 %d 件" % (start_cmds.size() - max_preview))
		var preview_lbl := Label.new()
		preview_lbl.text = "\n".join(preview_lines)
		preview_lbl.modulate = Color(0.82, 0.90, 1.0)
		preview_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		startup_ev_grid.add_child(preview_lbl)

	var startup_note := Label.new()
	startup_note.text = "※ゲーム開始時（ニューゲーム）はパーティメンバー0人で開始されます。初期パーティの加入等はゲーム開始時イベントで設定してください。\n※ゲーム開始時イベントにセルフフラグ・セルフ通常変数を挿入しても何も実行されません。"
	startup_note.modulate = Color(0.75, 0.88, 0.98)
	startup_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	startup_ev_grid.add_child(startup_note)

	var save_grid := _create_section_grid(_system_detail_box, "セーブ", 2)
	_add_int_field(save_grid, "セーブファイル数 (4〜100個)", _system_db, "save_file_count", 4, 100)

	var ng_grid := _create_section_grid(_system_detail_box, "周回プレイ設定", 2)
	var ng_int_opts: Array = []
	if _int_var_name_db != null:
		for e_raw in _int_var_name_db.entries:
			var ne := e_raw as NamedKeyData
			if ne != null and not ne.key_id.is_empty():
				ng_int_opts.append({ "id": ne.key_id, "name": ne.display_name })
	_add_string_option_field_stacked(ng_grid, "周回プレイ数記憶通常変数（通常変数名DB参照・未指定可）", _system_db, "ng_plus_count_int_var_key", ng_int_opts, "なし（未指定）")
	_add_bool_field(ng_grid, "周回時所持金初期化（OFF=引き継ぎ / ON=初期化）", _system_db, "reset_gold_on_new_game_plus")

	var custom_show_grid := _create_section_grid(_system_detail_box, "カスタム能力値表示（ON/OFF切替）", 5)
	_add_bool_field(custom_show_grid, "カスタム1表示", _system_db, "show_custom_stat_1")
	_add_bool_field(custom_show_grid, "カスタム2表示", _system_db, "show_custom_stat_2")
	_add_bool_field(custom_show_grid, "カスタム3表示", _system_db, "show_custom_stat_3")
	_add_bool_field(custom_show_grid, "カスタム4表示", _system_db, "show_custom_stat_4")
	_add_bool_field(custom_show_grid, "カスタム5表示", _system_db, "show_custom_stat_5")

	var stat_cap_grid := _create_section_grid(_system_detail_box, "能力値上限（0以下=上限なし）", 3)
	_add_int_field(stat_cap_grid, "最大HP上限", _system_db, "stat_cap_max_hp", 0, 2147483647)
	_add_int_field(stat_cap_grid, "最大MP上限", _system_db, "stat_cap_max_mp", 0, 2147483647)
	_add_int_field(stat_cap_grid, "攻撃力上限", _system_db, "stat_cap_attack", 0, 2147483647)
	_add_int_field(stat_cap_grid, "防御力上限", _system_db, "stat_cap_defense", 0, 2147483647)
	_add_int_field(stat_cap_grid, "魔法力上限", _system_db, "stat_cap_magic_attack", 0, 2147483647)
	_add_int_field(stat_cap_grid, "抵抗力上限", _system_db, "stat_cap_magic_defense", 0, 2147483647)
	_add_int_field(stat_cap_grid, "敏捷性上限", _system_db, "stat_cap_agility", 0, 2147483647)
	_add_int_field(stat_cap_grid, "カスタム1上限", _system_db, "stat_cap_custom_1", 0, 2147483647)
	_add_int_field(stat_cap_grid, "カスタム2上限", _system_db, "stat_cap_custom_2", 0, 2147483647)
	_add_int_field(stat_cap_grid, "カスタム3上限", _system_db, "stat_cap_custom_3", 0, 2147483647)
	_add_int_field(stat_cap_grid, "カスタム4上限", _system_db, "stat_cap_custom_4", 0, 2147483647)
	_add_int_field(stat_cap_grid, "カスタム5上限", _system_db, "stat_cap_custom_5", 0, 2147483647)

	var party_cap_grid := _create_section_grid(_system_detail_box, "パーティ上限", 2)
	_add_int_field(party_cap_grid, "パーティメンバー最大数 (1〜10人)", _system_db, "max_party_members", 1, 10)

	var currency_grid := _create_section_grid(_system_detail_box, "通貨", 2)
	_add_text_field(currency_grid, "お金の単位（デフォルト: G）", _system_db, "currency_unit", Callable(), "G")
	_add_int_field(currency_grid, "所持金上限", _system_db, "max_gold", 0, 999999999999)

	_build_system_shop_currencies_section()

	var poss_cap_grid := _create_section_grid(_system_detail_box, "所持上限", 2)
	_add_int_field(poss_cap_grid, "最大所持数（アイテム・装備の既定上限）", _system_db, "max_possession_count", 1, 999999)
	_add_int_field(poss_cap_grid, "錬成装備所持個数上限 (100〜500個)", _system_db, "forged_equipment_limit", 100, 500)

	_build_system_item_possession_tag_limits_section()

	var sys_feature_grid := _create_section_grid(_system_detail_box, "システム機能ON/OFF", 2)
	_add_bool_field(sys_feature_grid, "アイテムスロット制有効フラグ（ONでスロットセット済みアイテムのみ戦闘で使用可能）", _system_db, "use_item_slots")
	_add_bool_field(sys_feature_grid, "スキルスロット制有効フラグ（ONでメニューに「スキル設定」を表示・スロット制限適用）", _system_db, "use_skill_slots")
	_add_bool_field(sys_feature_grid, "スキルスロット制CP有効フラグ（ONでスロットセット時に必要CPを消費）", _system_db, "use_skill_slot_cp")
	_add_bool_field(sys_feature_grid, "装備EP制有効フラグ（OFFでEPの概念を無効化）", _system_db, "use_equipment_ep")

	var menu_disp_grid := _create_section_grid(_system_detail_box, "メニュー表示ON/OFF", 2)
	_add_bool_field(menu_disp_grid, "メニュー時職業コマンド表示（ONでメニューに「職業」を表示）", _system_db, "show_menu_job_command")
	_add_bool_field(menu_disp_grid, "メニュー時極意強化コマンド表示（ONでメニューに「極意強化」を表示）", _system_db, "show_menu_mastery_command")
	_add_bool_field(menu_disp_grid, "メニュー時並び替えコマンド表示（ONでメニューに表示）", _system_db, "show_menu_formation_command")
	_add_bool_field(menu_disp_grid, "メニュー時テレポートコマンド表示（ONでメニューに表示）", _system_db, "show_menu_teleport_command")

	_build_system_job_section()
	_build_system_name_input_section()
	_build_system_encyclopedia_section()
	_build_system_party_formation_section()

	var preempt_grid := _create_section_grid(_system_detail_box, "先制攻撃・不意打ち設定", 2)
	_add_bool_field(preempt_grid, "先制攻撃判定有効化（OFFで判定なし / ONで確率判定あり）", _system_db, "preemptive_strike_enabled")
	_add_bool_field(preempt_grid, "不意打ち時逃走禁止有効化（不意打ちを受けた戦闘は逃走不可）", _system_db, "disable_escape_on_surprise")
	_add_float_field(preempt_grid, "基礎先制攻撃率（小数点4桁単位 / 0.0500=5%）", _system_db, "base_preemptive_rate", 0.0, 1.0, 0.0001)
	_add_float_field(preempt_grid, "基礎不意打ち率（小数点4桁単位 / 0.0500=5%）", _system_db, "base_surprise_rate", 0.0, 1.0, 0.0001)
	_add_float_field(preempt_grid, "先制攻撃率下限（小数点4桁単位）", _system_db, "preemptive_rate_min", 0.0, 1.0, 0.0001)
	_add_float_field(preempt_grid, "先制攻撃率上限（小数点4桁単位）", _system_db, "preemptive_rate_max", 0.0, 1.0, 0.0001)
	_add_float_field(preempt_grid, "不意打ち率下限（小数点4桁単位）", _system_db, "surprise_rate_min", 0.0, 1.0, 0.0001)
	_add_float_field(preempt_grid, "不意打ち率上限（小数点4桁単位）", _system_db, "surprise_rate_max", 0.0, 1.0, 0.0001)

	var battle_trans_grid := _create_section_grid(_system_detail_box, "バトル開始時の画面遷移・暗転設定", 2)
	_add_enum_field(battle_trans_grid, "バトル開始時の演出", _system_db, "battle_start_transition_type", _ScreenTransitionHelper.TRANSITION_OPTIONS)
	var battle_fade_preview_row := HBoxContainer.new()
	battle_fade_preview_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	battle_fade_preview_row.add_theme_constant_override("separation", 8)
	battle_trans_grid.add_child(battle_fade_preview_row)
	var battle_fade_preview_lbl := Label.new()
	battle_fade_preview_lbl.text = "バトル開始時の暗転色プレビュー"
	battle_fade_preview_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	battle_fade_preview_row.add_child(battle_fade_preview_lbl)
	var battle_fade_preview := ColorRect.new()
	battle_fade_preview.custom_minimum_size = Vector2(96, 28)
	var get_sys_rgb := func(prop: String) -> int:
		var v: Variant = _system_db.get(prop)
		return int(v) if v != null else 0
	battle_fade_preview.color = _ScreenTransitionHelper.make_color_from_rgb(
		get_sys_rgb.call("battle_start_fade_color_r"),
		get_sys_rgb.call("battle_start_fade_color_g"),
		get_sys_rgb.call("battle_start_fade_color_b")
	)
	battle_fade_preview_row.add_child(battle_fade_preview)
	var refresh_battle_fade_preview := func() -> void:
		if _system_db != null and is_instance_valid(battle_fade_preview):
			battle_fade_preview.color = _ScreenTransitionHelper.make_color_from_rgb(
				get_sys_rgb.call("battle_start_fade_color_r"),
				get_sys_rgb.call("battle_start_fade_color_g"),
				get_sys_rgb.call("battle_start_fade_color_b")
			)
	_add_int_field(battle_trans_grid, "バトル開始時の暗転色：赤 (0〜255)", _system_db, "battle_start_fade_color_r", 0, 255, refresh_battle_fade_preview)
	_add_int_field(battle_trans_grid, "バトル開始時の暗転色：緑 (0〜255)", _system_db, "battle_start_fade_color_g", 0, 255, refresh_battle_fade_preview)
	_add_int_field(battle_trans_grid, "バトル開始時の暗転色：青 (0〜255)", _system_db, "battle_start_fade_color_b", 0, 255, refresh_battle_fade_preview)

	var grid := _create_section_grid(_system_detail_box, "ターン/ATB制設定", 2)
	_add_enum_field(grid, "戦闘進行方式（ターン制 / ATB制）", _system_db, "battle_mode", BATTLE_MODE_OPTIONS)
	_add_float_field(grid, "ATB ゲージ速度倍率", _system_db, "atb_speed_scale", 0.1, 10.0, 0.1)
	_add_float_field(grid, "初期ATB（戦闘開始時の初期ゲージ 0.0〜100.0）", _system_db, "initial_atb", 0.0, 100.0, 1.0)
	_add_float_field(grid, "無行動時消費ATB（0.0基準 / 0.5で1.5倍, -0.5で半減）", _system_db, "idle_action_atb_cost_modifier", -1.0, 10.0, 0.05)
	_add_float_field(grid, "敏捷性・ATB揺らぎ（既定: ±0.2 / ターン制敏捷性・ATB消費量に影響）", _system_db, "agility_atb_variance", 0.0, 1.0, 0.01)

	var slip_grid := _create_section_grid(_system_detail_box, "スリップダメージ", 1)
	_add_bool_field(slip_grid, "スリップダメージ戦闘不能許可（OFFでHP1生存）", _system_db, "allow_slip_damage_ko")

	var crit_ignore_grid := _create_section_grid(_system_detail_box, "クリティカル時属性耐性無視", 1)
	_add_bool_field(crit_ignore_grid, "クリティカル時属性耐性無視（耐性無視・弱点は影響）", _system_db, "critical_ignore_element_resist")

	var dmg_formula_grid := _create_section_grid(_system_detail_box, "ダメージ計算式倍率設定（0.01刻み）", 2)
	_add_float_field(dmg_formula_grid, "攻撃力倍率（2.0で2倍）", _system_db, "attack_power_multiplier", 0.5, 4.0, 0.01)
	_add_float_field(dmg_formula_grid, "防御力倍率（1.0で等倍）", _system_db, "defense_power_multiplier", 0.25, 4.0, 0.01)
	_add_float_field(dmg_formula_grid, "会心時威力倍率（2.0で2倍）", _system_db, "critical_power_multiplier", 1.0, 6.0, 0.01)
	_add_float_field(dmg_formula_grid, "会心時防御力倍率（1.0で等倍, 0.0で防御無視）", _system_db, "critical_defense_multiplier", 0.0, 1.0, 0.01)
	_add_float_field(dmg_formula_grid, "二刀流時威力倍率（0.5で半減, 右手は常に等倍）", _system_db, "dual_wield_power_multiplier", 0.0, 1.0, 0.01)
	_add_float_field(dmg_formula_grid, "ガード率発動時ダメージ軽減率（0.5=半減, 1.0=無効）", _system_db, "guard_damage_reduction_rate", 0.0, 1.0, 0.05)

	var refl_mult_grid := _create_section_grid(_system_detail_box, "反射倍率設定（1.0基準 / 0.5で味方→敵2倍・敵→味方半減 / 0指定は反射無効）", 3)
	_add_float_field(refl_mult_grid, "物理反射倍率", _system_db, "reflect_multiplier_physical", 0.0, 100.0, 0.05)
	_add_float_field(refl_mult_grid, "魔法反射倍率", _system_db, "reflect_multiplier_magic", 0.0, 100.0, 0.05)
	_add_float_field(refl_mult_grid, "その他反射倍率", _system_db, "reflect_multiplier_other", 0.0, 100.0, 0.05)

	var script_grid := _create_section_grid(_system_detail_box, "数式スクリプト設定（空欄時は既存の計算式を適用）", 1)
	_add_text_field_stacked(script_grid, "命中率スクリプト（空欄で変動なし／指定時は計算を上書き）", _system_db, "hit_rate_script", Callable(), "例: clamp(success * (1 - b.eva), 0, 1)")
	_add_text_field_stacked(script_grid, "クリティカル率スクリプト（空欄で変動なし／指定時は計算を上書き）", _system_db, "critical_rate_script", Callable(), "例: clamp((skillcri + a.cri) * (1 - b.cev), 0, 1)")
	_add_text_field_stacked(script_grid, "状態付与率スクリプト（空欄で変動なし／既存最終付与率を success として参照）", _system_db, "status_inflict_rate_script", Callable(), "例: clamp(success, 0, 1)")
	_add_text_field_stacked(script_grid, "状態ターン数スクリプト（空欄で変動なし／既存最終持続ターン数を turn として参照）", _system_db, "status_duration_script", Callable(), "例: max(1, round(turn))")

	_build_system_summon_limits_section()

	var post_rec_grid := _create_section_grid(_system_detail_box, "戦闘後回復（複数設定可・難易度側が「変更なし」時に適用）", 3)
	_add_bool_field(post_rec_grid, "蘇生", _system_db, "post_battle_recover_revive")
	_add_bool_field(post_rec_grid, "HP全回復", _system_db, "post_battle_recover_hp")
	_add_bool_field(post_rec_grid, "MP全回復", _system_db, "post_battle_recover_mp")

	var reward_corr_grid := _create_section_grid(_system_detail_box, "経験値・報酬補正設定", 2)
	_add_float_field(reward_corr_grid, "戦闘不能メンバーの経験値獲得率（割合 / 1.0=等倍）", _system_db, "ko_member_exp_rate", 0.0, 10.0, 0.01)
	_add_float_field(reward_corr_grid, "控えメンバーの経験値獲得率（割合 / 1.0=等倍）", _system_db, "reserve_member_exp_rate", 0.0, 10.0, 0.01)
	_add_bool_field(reward_corr_grid, "獲得経験値Lv差補正（パーティ平均Lvと敵Lvの差で経験値を補正）", _system_db, "enable_exp_level_diff_correction")
	_add_bool_field(reward_corr_grid, "獲得金額Lv差補正（パーティ平均Lvと敵Lvの差で金額を補正）", _system_db, "enable_gold_level_diff_correction")

	var learning_keep_grid := _create_section_grid(_system_detail_box, "戦闘後スキルラーニング維持", 1)
	_add_bool_field(learning_keep_grid, "戦闘終了後スキルラーニング維持（ONで永続習得・セーブ対象）", _system_db, "keep_learned_skills_after_battle")

	var defeat_grid := _create_section_grid(_system_detail_box, "戦闘敗北", 2)
	var defeat_cond_opts := [
		{ "id": BattleManager.BATTLE_DEFEAT_ALL_KO, "label": "味方全滅" },
		{ "id": BattleManager.BATTLE_DEFEAT_LEADER_KO, "label": "リーダー戦闘不能" },
	]
	_add_enum_field(defeat_grid, "戦闘敗北条件", _system_db, "battle_defeat_condition", defeat_cond_opts)

	if _system_back_row_profile_editor != null and _system_db != null:
		if _system_db.back_row_stat_changes == null:
			_system_db.back_row_stat_changes = StatModifierProfile.new()
		_system_back_row_profile_editor.bind_profile(_system_db.back_row_stat_changes, _element_db, _status_db, false, _equipment_slot_db, _skill_db, _se_db)

	var note := Label.new()
	note.text = "※ATB制ではコマンド入力中、ATBゲージの増加は自動的に停止します。保存後に「スタート（戦闘）」または「保存して戦闘テスト」で反映されます。"
	note.modulate = Color(0.65, 0.80, 0.95)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_system_detail_box.add_child(note)

	_is_rebuilding = false


func _build_system_party_formation_section() -> void:
	if _system_detail_box == null or _system_db == null:
		return
	var sec_hdr := Label.new()
	sec_hdr.text = "■ 味方パーティ隊列設定（1人〜10人の横列・縦列関係 / 横5体 × 縦2体グリッド）"
	sec_hdr.add_theme_color_override("font_color", Color(0.45, 0.78, 0.98))
	_system_detail_box.add_child(sec_hdr)

	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_system_detail_box.add_child(panel)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 8)
	panel.add_child(vb)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 10)
	vb.add_child(top_row)

	var sel_lbl := Label.new()
	sel_lbl.text = "編集するパーティ人数パターン:"
	top_row.add_child(sel_lbl)

	var size_opt := OptionButton.new()
	for psize in range(1, 11):
		size_opt.add_item("%d人パーティ" % psize, psize)
	_selected_formation_party_size = clampi(_selected_formation_party_size, 1, 10)
	size_opt.selected = _selected_formation_party_size - 1
	size_opt.item_selected.connect(func(idx: int) -> void:
		if _is_rebuilding:
			return
		_selected_formation_party_size = clampi(idx + 1, 1, 10)
		call_deferred("_rebuild_system_detail")
	)
	top_row.add_child(size_opt)

	var reset_btn := Button.new()
	reset_btn.text = "全10パターンを既定の隊列に戻す"
	reset_btn.pressed.connect(func() -> void:
		_system_db.reset_party_formations_to_default()
		_mark_dirty()
		call_deferred("_rebuild_system_detail")
	)
	top_row.add_child(reset_btn)

	var psize := _selected_formation_party_size
	var hint_lbl := Label.new()
	hint_lbl.text = "※ 横列1（前列）は通常配置、横列2（後列）は「後列付与ステータス」タブの効果が適用されます。縦列1〜5は同じ縦ラインの仲間を表します。"
	hint_lbl.modulate = Color(0.75, 0.88, 0.96)
	hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(hint_lbl)

	# メンバー別 横列・縦列設定
	var m_grid := GridContainer.new()
	m_grid.columns = 2
	m_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m_grid.add_theme_constant_override("h_separation", 20)
	m_grid.add_theme_constant_override("v_separation", 4)
	vb.add_child(m_grid)

	for mi in range(psize):
		var mrow := HBoxContainer.new()
		mrow.add_theme_constant_override("separation", 6)
		m_grid.add_child(mrow)

		var mlbl := Label.new()
		mlbl.text = "味方%d:" % (mi + 1)
		mlbl.custom_minimum_size = Vector2(56, 0)
		mrow.add_child(mlbl)

		var r_opt := OptionButton.new()
		r_opt.add_item("横1列（前列）", 0)
		r_opt.add_item("横2列（後列）", 1)
		r_opt.selected = clampi(_system_db.get_party_member_row(psize, mi), 0, 1)
		var mem_idx := mi
		r_opt.item_selected.connect(func(sel_r: int) -> void:
			if _is_rebuilding:
				return
			_system_db.set_party_member_row(psize, mem_idx, sel_r)
			_mark_dirty()
			call_deferred("_rebuild_system_detail")
		)
		mrow.add_child(r_opt)

		var c_opt := OptionButton.new()
		for ci in range(5):
			c_opt.add_item("縦%d列" % (ci + 1), ci)
		c_opt.selected = clampi(_system_db.get_party_member_col(psize, mi), 0, 4)
		c_opt.item_selected.connect(func(sel_c: int) -> void:
			if _is_rebuilding:
				return
			_system_db.set_party_member_col(psize, mem_idx, sel_c)
			_mark_dirty()
			call_deferred("_rebuild_system_detail")
		)
		mrow.add_child(c_opt)

	# 視覚的な 5x2 グリッドプレビュー
	var preview_lbl := Label.new()
	preview_lbl.text = "配置プレビュー（%d人パーティ）:" % psize
	preview_lbl.modulate = Color(0.85, 0.92, 1.0)
	vb.add_child(preview_lbl)

	var grid_preview := GridContainer.new()
	grid_preview.columns = 6
	grid_preview.add_theme_constant_override("h_separation", 4)
	grid_preview.add_theme_constant_override("v_separation", 4)
	vb.add_child(grid_preview)

	var hdr_empty := Label.new()
	hdr_empty.custom_minimum_size = Vector2(96, 0)
	grid_preview.add_child(hdr_empty)
	for ci in range(5):
		var clbl := Label.new()
		clbl.text = "縦%d列" % (ci + 1)
		clbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		clbl.custom_minimum_size = Vector2(88, 0)
		clbl.modulate = Color(0.75, 0.88, 0.98)
		grid_preview.add_child(clbl)

	for r in range(2):
		var rlbl := Label.new()
		rlbl.text = "横1列(前列)" if r == 0 else "横2列(後列)"
		rlbl.custom_minimum_size = Vector2(96, 0)
		rlbl.modulate = Color(0.45, 0.92, 0.72) if r == 0 else Color(0.95, 0.75, 0.45)
		grid_preview.add_child(rlbl)
		for c in range(5):
			var occupants: Array[String] = []
			for mi in range(psize):
				if _system_db.get_party_member_row(psize, mi) == r and _system_db.get_party_member_col(psize, mi) == c:
					occupants.append("味方%d" % (mi + 1))
			var cell := PanelContainer.new()
			cell.custom_minimum_size = Vector2(88, 34)
			var cell_lbl := Label.new()
			cell_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			cell_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			cell_lbl.text = ", ".join(occupants) if not occupants.is_empty() else "—"
			cell_lbl.modulate = Color(1.0, 0.96, 0.82) if not occupants.is_empty() else Color(0.55, 0.58, 0.65)
			cell.add_child(cell_lbl)
			grid_preview.add_child(cell)



func _build_system_name_input_section() -> void:
	if _system_detail_box == null or _system_db == null:
		return
	var hdr := Label.new()
	hdr.text = "■ 名前入力設定"
	hdr.add_theme_color_override("font_color", Color(0.55, 0.88, 1.0))
	_configure_wrapping_label(hdr)
	_system_detail_box.add_child(hdr)

	# 1) 名前入力重複防止味方リスト
	var unique_panel := PanelContainer.new()
	unique_panel.name = "SystemNameInputUniqueAlliesPanel"
	unique_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_system_detail_box.add_child(unique_panel)

	var unique_vb := VBoxContainer.new()
	unique_vb.add_theme_constant_override("separation", 6)
	unique_panel.add_child(unique_vb)

	var unique_lbl := Label.new()
	unique_lbl.text = "名前入力重複防止味方リスト（味方バトラーのみ複数登録可・対象キャラ自身の現在名と同一の場合は許可）"
	_configure_wrapping_label(unique_lbl)
	unique_vb.add_child(unique_lbl)

	var ally_opts: Array[Dictionary] = []
	if _battler_db != null:
		for b: BattlerData in _battler_db.battlers:
			if b != null and b.is_ally and not b.battler_id.is_empty():
				ally_opts.append({ "id": b.battler_id, "label": "%s (%s)" % [b.display_name, b.battler_id] })
	if ally_opts.is_empty():
		ally_opts.append({ "id": "", "label": "（味方バトラー未登録）" })

	var unique_ids: PackedStringArray = _system_db.name_input_unique_ally_ids
	if unique_ids.is_empty():
		var empty_u := Label.new()
		empty_u.text = "（登録されていません。下のボタンから追加できます）"
		empty_u.modulate = Color(0.75, 0.78, 0.85)
		unique_vb.add_child(empty_u)
	else:
		for i in range(unique_ids.size()):
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			unique_vb.add_child(row)

			var opt := OptionButton.new()
			opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_configure_wrapping_option_button(opt, true)
			var sel_i := 0
			for oi in range(ally_opts.size()):
				opt.add_item(str(ally_opts[oi]["label"]), oi)
				if str(ally_opts[oi]["id"]) == str(unique_ids[i]):
					sel_i = oi
			opt.selected = sel_i
			var r_idx := i
			opt.item_selected.connect(func(sel: int) -> void:
				if _is_rebuilding or sel < 0 or sel >= ally_opts.size():
					return
				var next_ids := _system_db.name_input_unique_ally_ids.duplicate()
				if r_idx < next_ids.size():
					next_ids[r_idx] = str(ally_opts[sel]["id"])
					_system_db.name_input_unique_ally_ids = next_ids
					_mark_dirty()
			)
			row.add_child(opt)

			var del_btn := Button.new()
			del_btn.text = "削除"
			del_btn.pressed.connect(func() -> void:
				var next_ids := PackedStringArray()
				var cur_ids := _system_db.name_input_unique_ally_ids
				for k in range(cur_ids.size()):
					if k != r_idx:
						next_ids.push_back(cur_ids[k])
				_system_db.name_input_unique_ally_ids = next_ids
				_mark_dirty()
				call_deferred("_rebuild_system_detail")
			)
			row.add_child(del_btn)

	var add_ally_btn := Button.new()
	add_ally_btn.name = "AddNameInputUniqueAllyButton"
	add_ally_btn.text = "+ 重複防止味方を追加"
	add_ally_btn.disabled = (ally_opts.size() == 1 and str(ally_opts[0]["id"]).is_empty())
	add_ally_btn.pressed.connect(func() -> void:
		var next_ids := _system_db.name_input_unique_ally_ids.duplicate()
		var default_id := str(ally_opts[0]["id"])
		# 未登録の味方があれば先頭から自動選択する
		for opt_entry: Dictionary in ally_opts:
			var cand_id := str(opt_entry["id"])
			if not cand_id.is_empty() and not next_ids.has(cand_id):
				default_id = cand_id
				break
		if not default_id.is_empty():
			next_ids.push_back(default_id)
			_system_db.name_input_unique_ally_ids = next_ids
			_mark_dirty()
			call_deferred("_rebuild_system_detail")
	)
	unique_vb.add_child(add_ally_btn)

	# 2) 名前入力NGワード
	var ng_panel := PanelContainer.new()
	ng_panel.name = "SystemNameInputNgWordsPanel"
	ng_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_system_detail_box.add_child(ng_panel)

	var ng_vb := VBoxContainer.new()
	ng_vb.add_theme_constant_override("separation", 6)
	ng_panel.add_child(ng_vb)

	var ng_lbl := Label.new()
	ng_lbl.text = "名前入力NGワード（完全一致で決定不可・resources/rtp/system/texts/NGWord.txt と併用）"
	_configure_wrapping_label(ng_lbl)
	ng_vb.add_child(ng_lbl)

	var ng_words: PackedStringArray = _system_db.name_input_ng_words
	if ng_words.is_empty():
		var empty_ng := Label.new()
		empty_ng.text = "（登録されていません。下のボタンから追加できます）"
		empty_ng.modulate = Color(0.75, 0.78, 0.85)
		ng_vb.add_child(empty_ng)
	else:
		for i in range(ng_words.size()):
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			ng_vb.add_child(row)

			var ed := LineEdit.new()
			ed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ed.placeholder_text = "禁止ワード（完全一致）"
			ed.text = str(ng_words[i])
			var w_idx := i
			ed.text_changed.connect(func(v: String) -> void:
				if _is_rebuilding:
					return
				var next_words := _system_db.name_input_ng_words.duplicate()
				if w_idx < next_words.size():
					next_words[w_idx] = v
					_system_db.name_input_ng_words = next_words
					_mark_dirty()
			)
			row.add_child(ed)

			var del_btn := Button.new()
			del_btn.text = "削除"
			del_btn.pressed.connect(func() -> void:
				var next_words := PackedStringArray()
				var cur_words := _system_db.name_input_ng_words
				for k in range(cur_words.size()):
					if k != w_idx:
						next_words.push_back(cur_words[k])
				_system_db.name_input_ng_words = next_words
				_mark_dirty()
				call_deferred("_rebuild_system_detail")
			)
			row.add_child(del_btn)

	var add_ng_btn := Button.new()
	add_ng_btn.name = "AddNameInputNgWordButton"
	add_ng_btn.text = "+ NGワードを追加"
	add_ng_btn.pressed.connect(func() -> void:
		var next_words := _system_db.name_input_ng_words.duplicate()
		next_words.push_back("")
		_system_db.name_input_ng_words = next_words
		_mark_dirty()
		call_deferred("_rebuild_system_detail")
	)
	ng_vb.add_child(add_ng_btn)


func _build_system_item_possession_tag_limits_section() -> void:
	if _system_detail_box == null or _system_db == null:
		return
	var hdr := Label.new()
	hdr.text = "■ アイテム所持数タグ設定（複数件設定可・同じタグのアイテム／装備で最大所持数を共有 / 0=制限なし）"
	hdr.add_theme_color_override("font_color", Color(0.55, 0.88, 1.0))
	_configure_wrapping_label(hdr)
	_system_detail_box.add_child(hdr)

	var panel := PanelContainer.new()
	panel.name = "SystemItemPossessionTagLimitsPanel"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_system_detail_box.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	panel.add_child(vb)

	var entries: Array = _system_db.item_possession_tag_limits
	if entries.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "（アイテム所持数タグ設定は登録されていません。下の「+ アイテム所持数タグ設定を追加」から設定できます）"
		empty_lbl.modulate = Color(0.75, 0.78, 0.85)
		vb.add_child(empty_lbl)
	else:
		for i in range(entries.size()):
			var entry := entries[i] as ItemPossessionTagLimitEntry
			if entry == null:
				continue
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			vb.add_child(row)

			var tlbl := Label.new()
			tlbl.text = "タグ文字列:"
			row.add_child(tlbl)

			var ted := LineEdit.new()
			ted.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ted.placeholder_text = "例: potion_group"
			ted.text = entry.tag_name
			ted.text_changed.connect(func(v: String) -> void:
				if _is_rebuilding:
					return
				entry.tag_name = v.strip_edges()
				_mark_dirty()
			)
			row.add_child(ted)

			var clbl := Label.new()
			clbl.text = "最大所持数（0=制限なし）:"
			row.add_child(clbl)

			var cspin := SpinBox.new()
			cspin.min_value = 0
			cspin.max_value = 999999
			cspin.step = 1
			cspin.value = entry.max_count
			cspin.value_changed.connect(func(v: float) -> void:
				if _is_rebuilding:
					return
				entry.max_count = int(v)
				_mark_dirty()
			)
			row.add_child(cspin)

			var del_btn := Button.new()
			del_btn.text = "削除"
			var del_idx := i
			del_btn.pressed.connect(func() -> void:
				var next_arr: Array[ItemPossessionTagLimitEntry] = []
				for k in range(_system_db.item_possession_tag_limits.size()):
					if k != del_idx and _system_db.item_possession_tag_limits[k] != null:
						next_arr.append(_system_db.item_possession_tag_limits[k])
				_system_db.item_possession_tag_limits = next_arr
				_mark_dirty()
				call_deferred("_rebuild_system_detail")
			)
			row.add_child(del_btn)

	var add_btn := Button.new()
	add_btn.name = "AddItemPossessionTagLimitButton"
	add_btn.text = "+ アイテム所持数タグ設定を追加"
	add_btn.pressed.connect(func() -> void:
		var ne := ItemPossessionTagLimitEntry.new()
		var arr: Array[ItemPossessionTagLimitEntry] = []
		for ex in _system_db.item_possession_tag_limits:
			if ex != null:
				arr.append(ex)
		arr.append(ne)
		_system_db.item_possession_tag_limits = arr
		_mark_dirty()
		call_deferred("_rebuild_system_detail")
	)
	vb.add_child(add_btn)


func _build_system_shop_currencies_section() -> void:
	if _system_detail_box == null or _system_db == null:
		return

	# 変数通貨（3個まで設定可）
	var var_hdr := Label.new()
	var_hdr.text = "■ 変数通貨（最大3個まで設定可・通常変数名を参照）"
	var_hdr.add_theme_color_override("font_color", Color(0.55, 0.88, 1.0))
	_configure_wrapping_label(var_hdr)
	_system_detail_box.add_child(var_hdr)

	var var_panel := PanelContainer.new()
	var_panel.name = "SystemVariableCurrenciesPanel"
	var_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_system_detail_box.add_child(var_panel)

	var var_vb := VBoxContainer.new()
	var_vb.add_theme_constant_override("separation", 6)
	var_panel.add_child(var_vb)

	var int_var_opts: Array = [{ "id": "", "label": "（未選択）" }]
	for raw_iv in _get_int_var_entries():
		var iv: Dictionary = raw_iv
		var iv_id := str(iv.get("id", "")).strip_edges()
		if iv_id.is_empty():
			continue
		var iv_name := str(iv.get("name", "")).strip_edges()
		var iv_label := ("%s (%s)" % [iv_name, iv_id]) if not iv_name.is_empty() else iv_id
		int_var_opts.append({ "id": iv_id, "label": iv_label })

	var var_entries: Array = _system_db.variable_currencies
	if var_entries.is_empty():
		var empty_v := Label.new()
		empty_v.text = "（変数通貨は登録されていません）"
		empty_v.modulate = Color(0.75, 0.78, 0.85)
		var_vb.add_child(empty_v)
	else:
		for i in range(var_entries.size()):
			var entry := var_entries[i] as ShopCurrencyEntry
			if entry == null:
				continue
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			var_vb.add_child(row)

			var slot_lbl := Label.new()
			slot_lbl.text = "変数%d 使用変数:" % (i + 1)
			row.add_child(slot_lbl)

			var v_opt := OptionButton.new()
			v_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var sel_idx := 0
			for oi in range(int_var_opts.size()):
				var o: Dictionary = int_var_opts[oi]
				v_opt.add_item(str(o.get("label", "")), oi)
				v_opt.set_item_metadata(oi, str(o.get("id", "")))
				if str(o.get("id", "")) == entry.target_id:
					sel_idx = oi
			v_opt.selected = sel_idx
			v_opt.item_selected.connect(func(idx: int) -> void:
				if _is_rebuilding:
					return
				entry.target_id = str(v_opt.get_item_metadata(idx))
				_mark_dirty()
			)
			row.add_child(v_opt)

			var u_lbl := Label.new()
			u_lbl.text = "単位:"
			row.add_child(u_lbl)

			var u_ed := LineEdit.new()
			u_ed.custom_minimum_size = Vector2(110, 0)
			u_ed.placeholder_text = "例: pt / 枚"
			u_ed.text = entry.unit
			u_ed.text_changed.connect(func(v: String) -> void:
				if _is_rebuilding:
					return
				entry.unit = v.strip_edges()
				_mark_dirty()
			)
			row.add_child(u_ed)

			var del_btn := Button.new()
			del_btn.text = "削除"
			var del_idx := i
			del_btn.pressed.connect(func() -> void:
				var next_arr: Array[ShopCurrencyEntry] = []
				for k in range(_system_db.variable_currencies.size()):
					if k != del_idx and _system_db.variable_currencies[k] != null:
						next_arr.append(_system_db.variable_currencies[k])
				_system_db.variable_currencies = next_arr
				_mark_dirty()
				call_deferred("_rebuild_system_detail")
			)
			row.add_child(del_btn)

	var add_var_btn := Button.new()
	add_var_btn.name = "AddVariableCurrencyButton"
	add_var_btn.text = "+ 変数通貨を追加（%d/3）" % var_entries.size()
	add_var_btn.disabled = (var_entries.size() >= 3)
	add_var_btn.pressed.connect(func() -> void:
		if _system_db.variable_currencies.size() >= 3:
			return
		var ne := ShopCurrencyEntry.new()
		var arr: Array[ShopCurrencyEntry] = []
		for ex in _system_db.variable_currencies:
			if ex != null:
				arr.append(ex)
		arr.append(ne)
		_system_db.variable_currencies = arr
		_mark_dirty()
		call_deferred("_rebuild_system_detail")
	)
	var_vb.add_child(add_var_btn)

	# アイテム通貨（3個まで設定可）
	var item_hdr := Label.new()
	item_hdr.text = "■ アイテム通貨（最大3個まで設定可・スキル（アイテムのみ）を参照）"
	item_hdr.add_theme_color_override("font_color", Color(0.55, 0.88, 1.0))
	_configure_wrapping_label(item_hdr)
	_system_detail_box.add_child(item_hdr)

	var item_panel := PanelContainer.new()
	item_panel.name = "SystemItemCurrenciesPanel"
	item_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_system_detail_box.add_child(item_panel)

	var item_vb := VBoxContainer.new()
	item_vb.add_theme_constant_override("separation", 6)
	item_panel.add_child(item_vb)

	var item_opts: Array = [{ "id": "", "label": "（未選択）" }]
	if _skill_db != null:
		for sk: SkillData in _skill_db.skills:
			if sk != null and sk.action_type == 7 and not sk.skill_id.is_empty():
				item_opts.append({
					"id": sk.skill_id,
					"label": "%s (%s)" % [sk.display_name, sk.skill_id],
				})

	var item_entries: Array = _system_db.item_currencies
	if item_entries.is_empty():
		var empty_i := Label.new()
		empty_i.text = "（アイテム通貨は登録されていません）"
		empty_i.modulate = Color(0.75, 0.78, 0.85)
		item_vb.add_child(empty_i)
	else:
		for i in range(item_entries.size()):
			var entry := item_entries[i] as ShopCurrencyEntry
			if entry == null:
				continue
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			item_vb.add_child(row)

			var slot_lbl := Label.new()
			slot_lbl.text = "アイテム%d 使用アイテム:" % (i + 1)
			row.add_child(slot_lbl)

			var i_opt := OptionButton.new()
			i_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var sel_idx := 0
			for oi in range(item_opts.size()):
				var o: Dictionary = item_opts[oi]
				i_opt.add_item(str(o.get("label", "")), oi)
				i_opt.set_item_metadata(oi, str(o.get("id", "")))
				if str(o.get("id", "")) == entry.target_id:
					sel_idx = oi
			i_opt.selected = sel_idx
			i_opt.item_selected.connect(func(idx: int) -> void:
				if _is_rebuilding:
					return
				entry.target_id = str(i_opt.get_item_metadata(idx))
				_mark_dirty()
			)
			row.add_child(i_opt)

			var u_lbl := Label.new()
			u_lbl.text = "単位:"
			row.add_child(u_lbl)

			var u_ed := LineEdit.new()
			u_ed.custom_minimum_size = Vector2(110, 0)
			u_ed.placeholder_text = "例: 個 / 枚"
			u_ed.text = entry.unit
			u_ed.text_changed.connect(func(v: String) -> void:
				if _is_rebuilding:
					return
				entry.unit = v.strip_edges()
				_mark_dirty()
			)
			row.add_child(u_ed)

			var del_btn := Button.new()
			del_btn.text = "削除"
			var del_idx := i
			del_btn.pressed.connect(func() -> void:
				var next_arr: Array[ShopCurrencyEntry] = []
				for k in range(_system_db.item_currencies.size()):
					if k != del_idx and _system_db.item_currencies[k] != null:
						next_arr.append(_system_db.item_currencies[k])
				_system_db.item_currencies = next_arr
				_mark_dirty()
				call_deferred("_rebuild_system_detail")
			)
			row.add_child(del_btn)

	var add_item_btn := Button.new()
	add_item_btn.name = "AddItemCurrencyButton"
	add_item_btn.text = "+ アイテム通貨を追加（%d/3）" % item_entries.size()
	add_item_btn.disabled = (item_entries.size() >= 3)
	add_item_btn.pressed.connect(func() -> void:
		if _system_db.item_currencies.size() >= 3:
			return
		var ne := ShopCurrencyEntry.new()
		var arr: Array[ShopCurrencyEntry] = []
		for ex in _system_db.item_currencies:
			if ex != null:
				arr.append(ex)
		arr.append(ne)
		_system_db.item_currencies = arr
		_mark_dirty()
		call_deferred("_rebuild_system_detail")
	)
	item_vb.add_child(add_item_btn)


func _build_system_summon_limits_section() -> void:
	if _system_detail_box == null or _system_db == null:
		return
	var hdr := Label.new()
	hdr.text = "■ 仲間呼び最大数（複数設定可・タグ名空欄=タグ無し敵用 / 上限 0 以下=制限なし）"
	hdr.add_theme_color_override("font_color", Color(0.55, 0.88, 1.0))
	_configure_wrapping_label(hdr)
	_system_detail_box.add_child(hdr)

	var panel := PanelContainer.new()
	panel.name = "SystemSummonLimitsPanel"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_system_detail_box.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	panel.add_child(vb)

	var entries: Array = _system_db.summon_limits
	if entries.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "（仲間呼び上限は設定されていません。下の「+ 仲間呼び上限を追加」から設定できます）"
		empty_lbl.modulate = Color(0.75, 0.78, 0.85)
		vb.add_child(empty_lbl)
	else:
		for i in range(entries.size()):
			var entry := entries[i] as SummonLimitEntry
			if entry == null:
				continue
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			vb.add_child(row)

			var tlbl := Label.new()
			tlbl.text = "仲間呼びタグ名:"
			row.add_child(tlbl)

			var ted := LineEdit.new()
			ted.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ted.placeholder_text = "（空欄 = タグ無し）"
			ted.text = entry.tag_name
			ted.text_changed.connect(func(v: String) -> void:
				if _is_rebuilding:
					return
				entry.tag_name = v.strip_edges()
				_mark_dirty()
			)
			row.add_child(ted)

			var clbl := Label.new()
			clbl.text = "仲間呼び数上限:"
			row.add_child(clbl)

			var cspin := SpinBox.new()
			cspin.min_value = 0
			cspin.max_value = 9999
			cspin.step = 1
			cspin.value = entry.max_count
			cspin.value_changed.connect(func(v: float) -> void:
				if _is_rebuilding:
					return
				entry.max_count = int(v)
				_mark_dirty()
			)
			row.add_child(cspin)

			var del_btn := Button.new()
			del_btn.text = "削除"
			var del_idx := i
			del_btn.pressed.connect(func() -> void:
				var next_arr: Array[SummonLimitEntry] = []
				for k in range(_system_db.summon_limits.size()):
					if k != del_idx and _system_db.summon_limits[k] != null:
						next_arr.append(_system_db.summon_limits[k])
				_system_db.summon_limits = next_arr
				_mark_dirty()
				call_deferred("_rebuild_system_detail")
			)
			row.add_child(del_btn)

	var add_btn := Button.new()
	add_btn.name = "AddSummonLimitButton"
	add_btn.text = "+ 仲間呼び上限を追加"
	add_btn.pressed.connect(func() -> void:
		var ne := SummonLimitEntry.new()
		var arr: Array[SummonLimitEntry] = []
		for ex in _system_db.summon_limits:
			if ex != null:
				arr.append(ex)
		arr.append(ne)
		_system_db.summon_limits = arr
		_mark_dirty()
		call_deferred("_rebuild_system_detail")
	)
	vb.add_child(add_btn)


func _build_system_window_skin_section() -> void:
	if _system_detail_box == null or _system_db == null:
		return
	var win_grid := _create_section_grid(_system_detail_box, "ウィンドウ画像設定（graphics/window 優先 / rtp/standard/graphics/window）", 1)

	var opt := OptionButton.new()
	opt.name = "SystemWindowSkinOption"
	_configure_wrapping_option_button(opt, true)
	opt.add_item("（既定: Window.png）", 0)
	opt.set_item_metadata(0, "")

	var skin_paths := _WindowSkinHelper.list_window_skin_paths()
	var current_path := _system_db.window_skin_path.strip_edges()
	if not current_path.is_empty() and not skin_paths.has(current_path):
		skin_paths.push_back(current_path)

	var sel_idx := 0
	for i in range(skin_paths.size()):
		var p := skin_paths[i]
		opt.add_item(_WindowSkinHelper.format_window_skin_display_name(p), i + 1)
		opt.set_item_metadata(i + 1, p)
		if p == current_path:
			sel_idx = i + 1
	opt.select(sel_idx)
	win_grid.add_child(opt)

	var path_edit := LineEdit.new()
	path_edit.name = "SystemWindowSkinPathEdit"
	path_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	path_edit.placeholder_text = "res://resources/rtp/standard/graphics/window/Window.png またはファイル名"
	path_edit.text = current_path
	win_grid.add_child(path_edit)

	var prev_row := HBoxContainer.new()
	prev_row.add_theme_constant_override("separation", 12)
	win_grid.add_child(prev_row)

	var prev_rect := TextureRect.new()
	prev_rect.custom_minimum_size = Vector2(128, 128)
	prev_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	prev_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	prev_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	prev_row.add_child(prev_rect)

	var info_lbl := Label.new()
	info_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_lbl.modulate = Color(0.76, 0.88, 0.98)
	prev_row.add_child(info_lbl)

	var refresh_preview := func() -> void:
		var raw := _system_db.window_skin_path.strip_edges()
		var tex := _WindowSkinHelper.load_window_skin_texture(raw)
		prev_rect.texture = tex
		if tex != null:
			info_lbl.text = "適用スキン: %s (%dx%d)\n※ゲーム本編のウィンドウ・カーソル・選択不可背景・矢印・ポーズサインに使用されます（エディターUIには影響しません）。" % [
				_WindowSkinHelper.resolve_active_window_skin_path(raw).get_file(),
				tex.get_width(),
				tex.get_height(),
			]
		else:
			info_lbl.text = "指定されたウィンドウ画像を読み込めませんでした: %s" % raw

	opt.item_selected.connect(func(idx: int) -> void:
		if _is_rebuilding or _system_db == null:
			return
		var picked := str(opt.get_item_metadata(idx))
		_system_db.window_skin_path = picked
		path_edit.text = picked
		_WindowSkinHelper.clear_cache()
		_mark_dirty()
		refresh_preview.call()
	)
	path_edit.text_changed.connect(func(txt: String) -> void:
		if _is_rebuilding or _system_db == null:
			return
		_system_db.window_skin_path = txt.strip_edges()
		_WindowSkinHelper.clear_cache()
		_mark_dirty()
		refresh_preview.call()
	)
	refresh_preview.call()


func _build_system_initial_position_section() -> void:
	if _system_detail_box == null or _system_db == null:
		return
	var init_pos_grid := _create_section_grid(_system_detail_box, "プレイヤー初期位置設定（ニューゲーム・マップテスト開始地点）", 1)
	var map_entries := DatabaseStorage.list_map_entries()
	var cur_start_map := _system_db.start_map_id.strip_edges()
	var cur_start_x := int(_system_db.start_pos_x)
	var cur_start_y := int(_system_db.start_pos_y)

	var pos_summary_lbl := Label.new()
	if cur_start_map.is_empty() or cur_start_x < 0 or cur_start_y < 0:
		var def_mid := DatabaseStorage.get_default_start_map_id()
		var def_mdata := DatabaseStorage.load_map_by_id(def_mid, true)
		var def_pos := def_mdata.player_start_pos if def_mdata != null else Vector2i.ZERO
		pos_summary_lbl.text = "現在設定: 未設定（既定マップ %s / 座標 (%d, %d) を使用）" % [def_mid, def_pos.x, def_pos.y]
	else:
		var m_title := cur_start_map
		for me: Dictionary in map_entries:
			if str(me.get("map_id", "")) == cur_start_map:
				m_title = "%s [%s]" % [str(me.get("map_name", cur_start_map)), cur_start_map]
				break
		pos_summary_lbl.text = "現在設定: %s / 座標 (%d, %d)" % [m_title, cur_start_x, cur_start_y]
	pos_summary_lbl.modulate = Color(0.86, 0.94, 1.0)
	init_pos_grid.add_child(pos_summary_lbl)

	var pos_ctrl_row := HBoxContainer.new()
	pos_ctrl_row.add_theme_constant_override("separation", 8)
	init_pos_grid.add_child(pos_ctrl_row)

	var map_lbl := Label.new()
	map_lbl.text = "初期マップ:"
	pos_ctrl_row.add_child(map_lbl)

	var map_opt := OptionButton.new()
	_configure_wrapping_option_button(map_opt, true)
	map_opt.add_item("(未設定：既定マップを使用)", 0)
	var sel_map_idx := 0
	for i in range(map_entries.size()):
		var me: Dictionary = map_entries[i]
		var mid := str(me.get("map_id", ""))
		var mname := str(me.get("map_name", mid))
		map_opt.add_item("%s [%s]" % [mname, mid], i + 1)
		if mid == cur_start_map:
			sel_map_idx = i + 1
	map_opt.select(sel_map_idx)
	map_opt.item_selected.connect(func(idx: int) -> void:
		if _is_rebuilding or _system_db == null:
			return
		if idx <= 0:
			_system_db.start_map_id = ""
			_system_db.start_pos_x = -1
			_system_db.start_pos_y = -1
		else:
			var chosen_id := str(map_entries[idx - 1].get("map_id", ""))
			_system_db.start_map_id = chosen_id
			var m_loaded := DatabaseStorage.load_map_by_id(chosen_id, true)
			if _system_db.start_pos_x < 0 or _system_db.start_pos_y < 0:
				var p := m_loaded.player_start_pos if m_loaded != null else Vector2i.ZERO
				_system_db.start_pos_x = p.x
				_system_db.start_pos_y = p.y
		_mark_dirty()
		call_deferred("_rebuild_system_detail")
	)
	pos_ctrl_row.add_child(map_opt)

	var x_lbl := Label.new()
	x_lbl.text = "X:"
	pos_ctrl_row.add_child(x_lbl)
	var x_spin := SpinBox.new()
	x_spin.min_value = 0
	x_spin.max_value = 999
	x_spin.value = maxi(0, cur_start_x)
	x_spin.editable = not cur_start_map.is_empty()
	x_spin.value_changed.connect(func(val: float) -> void:
		if _is_rebuilding or _system_db == null:
			return
		_system_db.start_pos_x = int(val)
		if _system_db.start_pos_y < 0:
			_system_db.start_pos_y = 0
		_mark_dirty()
	)
	pos_ctrl_row.add_child(x_spin)

	var y_lbl := Label.new()
	y_lbl.text = "Y:"
	pos_ctrl_row.add_child(y_lbl)
	var y_spin := SpinBox.new()
	y_spin.min_value = 0
	y_spin.max_value = 999
	y_spin.value = maxi(0, cur_start_y)
	y_spin.editable = not cur_start_map.is_empty()
	y_spin.value_changed.connect(func(val: float) -> void:
		if _is_rebuilding or _system_db == null:
			return
		_system_db.start_pos_y = int(val)
		if _system_db.start_pos_x < 0:
			_system_db.start_pos_x = 0
		_mark_dirty()
	)
	pos_ctrl_row.add_child(y_spin)

	var pos_btn_row := HBoxContainer.new()
	pos_btn_row.add_theme_constant_override("separation", 8)
	init_pos_grid.add_child(pos_btn_row)

	var pick_map_btn := Button.new()
	pick_map_btn.text = "マップを見ながら指定..."
	pick_map_btn.custom_minimum_size = Vector2(210, 34)
	pick_map_btn.pressed.connect(func() -> void:
		if _system_pos_picker == null or _system_db == null:
			return
		var init_mid := _system_db.start_map_id.strip_edges()
		if init_mid.is_empty():
			init_mid = DatabaseStorage.get_default_start_map_id()
		var init_pos := Vector2i(_system_db.start_pos_x, _system_db.start_pos_y)
		if init_pos.x < 0 or init_pos.y < 0:
			var m_loaded := DatabaseStorage.load_map_by_id(init_mid, true)
			init_pos = m_loaded.player_start_pos if m_loaded != null else Vector2i.ZERO
		_system_pos_picker.open_picker(
			init_mid,
			init_pos,
			func(picked_map_id: String, picked_pos: Vector2i) -> void:
				if _system_db == null:
					return
				_system_db.start_map_id = picked_map_id
				_system_db.start_pos_x = picked_pos.x
				_system_db.start_pos_y = picked_pos.y
				_mark_dirty()
				_rebuild_system_detail(),
			{
				"dialog_title": "プレイヤー初期位置をマップから指定",
				"map_label": "初期マップ:",
				"allow_same_map_option": false,
				"tileset_db": _tileset_db,
			}
		)
	)
	pos_btn_row.add_child(pick_map_btn)

	var reset_pos_btn := Button.new()
	reset_pos_btn.text = "未設定に戻す"
	reset_pos_btn.disabled = cur_start_map.is_empty() and cur_start_x < 0 and cur_start_y < 0
	reset_pos_btn.pressed.connect(func() -> void:
		if _system_db == null:
			return
		_system_db.start_map_id = ""
		_system_db.start_pos_x = -1
		_system_db.start_pos_y = -1
		_mark_dirty()
		_rebuild_system_detail()
	)
	pos_btn_row.add_child(reset_pos_btn)


func _build_system_vehicle_settings_section() -> void:
	if _system_detail_box == null or _system_db == null:
		return
	var vehicle_grid := _create_section_grid(_system_detail_box, "乗り物設定（海上船・飛行船の歩行画像と初期位置）", 1)
	_build_single_system_vehicle_block(
		vehicle_grid,
		"海上船",
		"ship_walk_graphic_path",
		"ship_start_map_id",
		"ship_start_pos_x",
		"ship_start_pos_y"
	)
	vehicle_grid.add_child(HSeparator.new())
	_build_single_system_vehicle_block(
		vehicle_grid,
		"飛行船",
		"airship_walk_graphic_path",
		"airship_start_map_id",
		"airship_start_pos_x",
		"airship_start_pos_y"
	)


func _build_single_system_vehicle_block(
		parent: Container,
		vehicle_label: String,
		chip_prop: String,
		map_prop: String,
		x_prop: String,
		y_prop: String) -> void:
	if parent == null or _system_db == null:
		return
	var block := VBoxContainer.new()
	block.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	block.add_theme_constant_override("separation", 6)
	parent.add_child(block)

	var hdr := Label.new()
	hdr.text = "■ %s設定" % vehicle_label
	hdr.add_theme_color_override("font_color", Color(0.68, 0.88, 1.0))
	block.add_child(hdr)

	# 1. 歩行画像 (graphics/charachip)
	var chip_lbl := Label.new()
	chip_lbl.text = "%sの歩行画像（graphics/charachip）:" % vehicle_label
	block.add_child(chip_lbl)

	var chip_hbox := HBoxContainer.new()
	chip_hbox.add_theme_constant_override("separation", 8)
	block.add_child(chip_hbox)

	var current_path := str(_system_db.get(chip_prop)).strip_edges()
	var paths := MapViewNode.list_charachip_paths()
	if not current_path.is_empty() and not paths.has(current_path):
		paths.push_back(current_path)

	var chip_opt := OptionButton.new()
	_configure_wrapping_option_button(chip_opt, true)
	chip_opt.add_item("（未設定）", 0)
	var sel_chip_idx := 0
	for i in range(paths.size()):
		var p: String = paths[i]
		chip_opt.add_item(MapViewNode.format_asset_display_name(p), i + 1)
		chip_opt.set_item_metadata(i + 1, p)
		if p == current_path:
			sel_chip_idx = i + 1
	chip_opt.select(sel_chip_idx)

	var chip_le := LineEdit.new()
	chip_le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chip_le.placeholder_text = "res://...（直接入力可）"
	chip_le.text = current_path

	var prev_box := CharachipPickerDialog.create_preview_box(Vector2(48, 48))
	var preview_panel: PanelContainer = prev_box["panel"]
	var preview_tex: TextureRect = prev_box["texture_rect"]
	var preview_empty: Label = prev_box["empty_label"]
	var update_preview := func(cpath: String) -> void:
		if not is_instance_valid(preview_tex) or not is_instance_valid(preview_empty):
			return
		var trimmed := cpath.strip_edges()
		if trimmed.is_empty():
			preview_tex.texture = null
			preview_tex.visible = false
			preview_empty.text = "未設定"
			preview_empty.visible = true
			return
		var frame_tex := CharachipPickerDialog.create_charachip_frame_texture(trimmed, MapEventData.Direction.DOWN, 1)
		if frame_tex != null:
			preview_tex.texture = frame_tex
			preview_tex.visible = true
			preview_empty.visible = false
		else:
			preview_tex.texture = null
			preview_tex.visible = false
			preview_empty.text = "読込不可"
			preview_empty.visible = true

	var open_chip_picker := func() -> void:
		var picker := _ensure_charachip_picker_dialog()
		var latest_paths := MapViewNode.list_charachip_paths()
		var cur_p := str(_system_db.get(chip_prop)).strip_edges()
		if not cur_p.is_empty() and not latest_paths.has(cur_p):
			latest_paths.push_back(cur_p)
		picker.open_picker(
			latest_paths,
			cur_p,
			true,
			MapEventData.Direction.DOWN,
			"%sの歩行画像 キャラチップ選択" % vehicle_label,
			func(picked_path: String) -> void:
				if _system_db == null:
					return
				_system_db.set(chip_prop, picked_path)
				if is_instance_valid(chip_le):
					chip_le.text = picked_path
				if is_instance_valid(chip_opt):
					var matched := 0
					if not picked_path.is_empty():
						for idx_i in range(1, chip_opt.item_count):
							if str(chip_opt.get_item_metadata(idx_i)) == picked_path:
								matched = idx_i
								break
						if matched == 0:
							matched = chip_opt.item_count
							chip_opt.add_item(MapViewNode.format_asset_display_name(picked_path), matched)
							chip_opt.set_item_metadata(matched, picked_path)
					chip_opt.select(matched)
				update_preview.call(picked_path)
				_mark_dirty()
		)

	CharachipPickerDialog.attach_preview_click(preview_panel, open_chip_picker)
	chip_hbox.add_child(preview_panel)

	var chip_inputs := VBoxContainer.new()
	chip_inputs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chip_inputs.add_theme_constant_override("separation", 4)
	chip_hbox.add_child(chip_inputs)

	var chip_opt_row := HBoxContainer.new()
	chip_opt_row.add_theme_constant_override("separation", 6)
	chip_inputs.add_child(chip_opt_row)
	chip_opt_row.add_child(chip_opt)

	var chip_pick_btn := Button.new()
	chip_pick_btn.text = "選択..."
	chip_pick_btn.pressed.connect(open_chip_picker)
	chip_opt_row.add_child(chip_pick_btn)

	chip_inputs.add_child(chip_le)
	update_preview.call(current_path)

	chip_opt.item_selected.connect(func(idx: int) -> void:
		if _is_rebuilding or _system_db == null:
			return
		var picked := "" if idx == 0 else str(chip_opt.get_item_metadata(idx))
		_system_db.set(chip_prop, picked)
		chip_le.text = picked
		update_preview.call(picked)
		_mark_dirty()
	)
	chip_le.text_changed.connect(func(txt: String) -> void:
		if _is_rebuilding or _system_db == null:
			return
		var trimmed := txt.strip_edges()
		_system_db.set(chip_prop, trimmed)
		update_preview.call(trimmed)
		_mark_dirty()
	)

	# 2. 初期位置（マッププレビューを見ながら指定可／配置なしも選択可）
	var map_entries := DatabaseStorage.list_map_entries()
	var cur_mid := str(_system_db.get(map_prop)).strip_edges()
	var cur_x := int(_system_db.get(x_prop))
	var cur_y := int(_system_db.get(y_prop))
	var is_placed := (not cur_mid.is_empty() and cur_x >= 0 and cur_y >= 0)

	var summary_lbl := Label.new()
	if not is_placed:
		summary_lbl.text = "%sの初期位置: 配置なし" % vehicle_label
	else:
		var m_title := cur_mid
		for me: Dictionary in map_entries:
			if str(me.get("map_id", "")) == cur_mid:
				m_title = "%s [%s]" % [str(me.get("map_name", cur_mid)), cur_mid]
				break
		summary_lbl.text = "%sの初期位置: %s / 座標 (%d, %d)" % [vehicle_label, m_title, cur_x, cur_y]
	summary_lbl.modulate = Color(0.86, 0.94, 1.0)
	block.add_child(summary_lbl)

	var pos_row := HBoxContainer.new()
	pos_row.add_theme_constant_override("separation", 8)
	block.add_child(pos_row)

	var m_lbl := Label.new()
	m_lbl.text = "初期マップ:"
	pos_row.add_child(m_lbl)

	var map_opt := OptionButton.new()
	_configure_wrapping_option_button(map_opt, true)
	map_opt.add_item("（配置なし）", 0)
	var sel_m_idx := 0
	for i in range(map_entries.size()):
		var me: Dictionary = map_entries[i]
		var mid := str(me.get("map_id", ""))
		var mname := str(me.get("map_name", mid))
		map_opt.add_item("%d: %s [%s]" % [i + 1, mname, mid], i + 1)
		if is_placed and mid == cur_mid:
			sel_m_idx = i + 1
	map_opt.select(sel_m_idx)
	map_opt.item_selected.connect(func(idx: int) -> void:
		if _is_rebuilding or _system_db == null:
			return
		if idx <= 0:
			_system_db.set(map_prop, "")
			_system_db.set(x_prop, -1)
			_system_db.set(y_prop, -1)
		else:
			var chosen_id := str(map_entries[idx - 1].get("map_id", ""))
			_system_db.set(map_prop, chosen_id)
			if int(_system_db.get(x_prop)) < 0 or int(_system_db.get(y_prop)) < 0:
				_system_db.set(x_prop, 0)
				_system_db.set(y_prop, 0)
		_mark_dirty()
		call_deferred("_rebuild_system_detail")
	)
	pos_row.add_child(map_opt)

	var xl := Label.new()
	xl.text = "X:"
	pos_row.add_child(xl)
	var x_spin := SpinBox.new()
	x_spin.min_value = 0
	x_spin.max_value = 999
	x_spin.value = maxi(0, cur_x)
	x_spin.editable = is_placed
	x_spin.value_changed.connect(func(val: float) -> void:
		if _is_rebuilding or _system_db == null:
			return
		_system_db.set(x_prop, int(val))
		if int(_system_db.get(y_prop)) < 0:
			_system_db.set(y_prop, 0)
		_mark_dirty()
	)
	pos_row.add_child(x_spin)

	var yl := Label.new()
	yl.text = "Y:"
	pos_row.add_child(yl)
	var y_spin := SpinBox.new()
	y_spin.min_value = 0
	y_spin.max_value = 999
	y_spin.value = maxi(0, cur_y)
	y_spin.editable = is_placed
	y_spin.value_changed.connect(func(val: float) -> void:
		if _is_rebuilding or _system_db == null:
			return
		_system_db.set(y_prop, int(val))
		if int(_system_db.get(x_prop)) < 0:
			_system_db.set(x_prop, 0)
		_mark_dirty()
	)
	pos_row.add_child(y_spin)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)
	block.add_child(btn_row)

	var pick_btn := Button.new()
	pick_btn.text = "マップを見ながら指定..."
	pick_btn.custom_minimum_size = Vector2(210, 34)
	pick_btn.pressed.connect(func() -> void:
		if _system_pos_picker == null or _system_db == null:
			return
		var init_mid := str(_system_db.get(map_prop)).strip_edges()
		if init_mid.is_empty():
			init_mid = DatabaseStorage.get_default_start_map_id()
		var init_pos := Vector2i(maxi(0, int(_system_db.get(x_prop))), maxi(0, int(_system_db.get(y_prop))))
		_system_pos_picker.open_picker(
			init_mid,
			init_pos,
			func(picked_map_id: String, picked_pos: Vector2i) -> void:
				if _system_db == null:
					return
				_system_db.set(map_prop, picked_map_id)
				_system_db.set(x_prop, picked_pos.x)
				_system_db.set(y_prop, picked_pos.y)
				_mark_dirty()
				_rebuild_system_detail(),
			{
				"dialog_title": "%sの初期位置をマップから指定" % vehicle_label,
				"map_label": "初期マップ:",
				"allow_same_map_option": false,
				"tileset_db": _tileset_db,
			}
		)
	)
	btn_row.add_child(pick_btn)

	var clear_btn := Button.new()
	clear_btn.text = "配置なしにする"
	clear_btn.disabled = not is_placed
	clear_btn.pressed.connect(func() -> void:
		if _system_db == null:
			return
		_system_db.set(map_prop, "")
		_system_db.set(x_prop, -1)
		_system_db.set(y_prop, -1)
		_mark_dirty()
		_rebuild_system_detail()
	)
	btn_row.add_child(clear_btn)


# ============================================================================
# 共通フォーム生成ヘルパー
# ============================================================================

func _configure_wrapping_item_list(list: ItemList) -> void:
	if list == null:
		return
	list.icon_mode = ItemList.ICON_MODE_TOP
	list.max_text_lines = 4
	list.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	list.fixed_column_width = 216
	list.resized.connect(func() -> void:
		var target_w := maxi(140, int(list.size.x) - 24)
		if list.fixed_column_width != target_w:
			list.fixed_column_width = target_w
	)


func _configure_wrapping_label(lbl: Label, expand: bool = true) -> void:
	if lbl == null:
		return
	if expand:
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.clip_text = false
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _configure_wrapping_checkbox(cb: CheckBox, expand: bool = true) -> void:
	if cb == null:
		return
	if expand:
		cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cb.clip_text = false
	cb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _configure_wrapping_option_button(opt: OptionButton, expand: bool = true) -> void:
	if opt == null:
		return
	if expand:
		opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opt.fit_to_longest_item = false
	opt.clip_text = false
	opt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _clear_children(node: Node) -> void:
	for child in node.get_children():
		child.queue_free()


func _create_section_grid(parent: VBoxContainer, title: String, columns: int) -> GridContainer:
	var header := Label.new()
	header.text = "■ " + title
	_configure_wrapping_label(header)
	header.add_theme_color_override("font_color", Color(0.45, 0.78, 0.98))
	parent.add_child(header)

	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)

	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_left", 10)
	pad.add_theme_constant_override("margin_top", 8)
	pad.add_theme_constant_override("margin_right", 10)
	pad.add_theme_constant_override("margin_bottom", 8)
	panel.add_child(pad)

	var grid := GridContainer.new()
	grid.columns = columns
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 8)
	pad.add_child(grid)
	return grid


func _add_text_field(
		parent_grid: GridContainer,
		label_text: String,
		target: Object,
		prop_name: String,
		on_changed: Callable = Callable(),
		placeholder: String = "") -> void:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent_grid.add_child(row)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(120, 0)
	_configure_wrapping_label(lbl, false)
	row.add_child(lbl)

	var edit := LineEdit.new()
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.text = str(target.get(prop_name))
	if not placeholder.is_empty():
		edit.placeholder_text = placeholder
	edit.text_changed.connect(func(new_text: String) -> void:
		if _is_rebuilding:
			return
		target.set(prop_name, new_text)
		_mark_dirty()
		if on_changed.is_valid():
			on_changed.call()
	)
	row.add_child(edit)


func _add_int_field(
		parent_grid: GridContainer,
		label_text: String,
		target: Object,
		prop_name: String,
		min_val: int,
		max_val: int,
		on_changed: Callable = Callable()) -> void:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent_grid.add_child(row)

	var lbl := Label.new()
	lbl.text = label_text
	_configure_wrapping_label(lbl)
	row.add_child(lbl)

	var spin := SpinBox.new()
	spin.min_value = min_val
	spin.max_value = max_val
	spin.step = 1
	spin.rounded = true
	spin.custom_minimum_size = Vector2(96, 0)
	spin.value = int(target.get(prop_name))
	spin.value_changed.connect(func(v: float) -> void:
		if _is_rebuilding:
			return
		target.set(prop_name, int(round(v)))
		_mark_dirty()
		if on_changed.is_valid():
			on_changed.call()
	)
	row.add_child(spin)


func _add_float_field(
		parent_grid: GridContainer,
		label_text: String,
		target: Object,
		prop_name: String,
		min_val: float,
		max_val: float,
		step_val: float,
		on_changed: Callable = Callable()) -> void:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent_grid.add_child(row)

	var lbl := Label.new()
	lbl.text = label_text
	_configure_wrapping_label(lbl)
	row.add_child(lbl)

	var spin := SpinBox.new()
	spin.min_value = min_val
	spin.max_value = max_val
	spin.step = step_val
	spin.custom_minimum_size = Vector2(96, 0)
	spin.value = float(target.get(prop_name))
	spin.value_changed.connect(func(v: float) -> void:
		if _is_rebuilding:
			return
		target.set(prop_name, v)
		_mark_dirty()
		if on_changed.is_valid():
			on_changed.call()
	)
	row.add_child(spin)


func _add_bool_field(
		parent_grid: GridContainer,
		label_text: String,
		target: Object,
		prop_name: String,
		on_changed: Callable = Callable()) -> void:
	var cb := CheckBox.new()
	cb.text = label_text
	_configure_wrapping_checkbox(cb)
	cb.button_pressed = bool(target.get(prop_name))
	cb.toggled.connect(func(pressed: bool) -> void:
		if _is_rebuilding:
			return
		target.set(prop_name, pressed)
		_mark_dirty()
		if on_changed.is_valid():
			on_changed.call()
	)
	parent_grid.add_child(cb)


func _add_toggle_int_field(
		parent_grid: GridContainer,
		label_text: String,
		target: Object,
		enabled_prop: String,
		value_prop: String,
		min_val: int,
		max_val: int) -> void:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 6)
	parent_grid.add_child(row)

	var cb := CheckBox.new()
	cb.text = label_text
	_configure_wrapping_checkbox(cb)
	cb.button_pressed = bool(target.get(enabled_prop))
	row.add_child(cb)

	var spin := SpinBox.new()
	spin.min_value = min_val
	spin.max_value = max_val
	spin.step = 1
	spin.rounded = true
	spin.custom_minimum_size = Vector2(96, 0)
	spin.value = int(target.get(value_prop))
	spin.editable = cb.button_pressed
	spin.modulate = Color(1.0, 1.0, 1.0, 1.0) if cb.button_pressed else Color(0.65, 0.65, 0.65, 0.75)
	row.add_child(spin)

	cb.toggled.connect(func(pressed: bool) -> void:
		spin.editable = pressed
		spin.modulate = Color(1.0, 1.0, 1.0, 1.0) if pressed else Color(0.65, 0.65, 0.65, 0.75)
		if _is_rebuilding:
			return
		target.set(enabled_prop, pressed)
		_mark_dirty()
	)
	spin.value_changed.connect(func(v: float) -> void:
		if _is_rebuilding:
			return
		target.set(value_prop, int(round(v)))
		_mark_dirty()
	)


func _add_toggle_float_field(
		parent_grid: GridContainer,
		label_text: String,
		target: Object,
		enabled_prop: String,
		value_prop: String,
		min_val: float,
		max_val: float,
		step_val: float) -> void:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 6)
	parent_grid.add_child(row)

	var cb := CheckBox.new()
	cb.text = label_text
	_configure_wrapping_checkbox(cb)
	cb.button_pressed = bool(target.get(enabled_prop))
	row.add_child(cb)

	var spin := SpinBox.new()
	spin.min_value = min_val
	spin.max_value = max_val
	spin.step = step_val
	spin.custom_minimum_size = Vector2(96, 0)
	spin.value = float(target.get(value_prop))
	spin.editable = cb.button_pressed
	spin.modulate = Color(1.0, 1.0, 1.0, 1.0) if cb.button_pressed else Color(0.65, 0.65, 0.65, 0.75)
	row.add_child(spin)

	cb.toggled.connect(func(pressed: bool) -> void:
		spin.editable = pressed
		spin.modulate = Color(1.0, 1.0, 1.0, 1.0) if pressed else Color(0.65, 0.65, 0.65, 0.75)
		if _is_rebuilding:
			return
		target.set(enabled_prop, pressed)
		_mark_dirty()
	)
	spin.value_changed.connect(func(v: float) -> void:
		if _is_rebuilding:
			return
		target.set(value_prop, v)
		_mark_dirty()
	)


func _build_effect_value_assign_list_section(
		parent: VBoxContainer,
		title: String,
		target: Object,
		prop_name: String,
		rebuild_method: String) -> void:
	var header_row := HBoxContainer.new()
	parent.add_child(header_row)

	var header := Label.new()
	header.text = "■ " + title
	_configure_wrapping_label(header)
	header.add_theme_color_override("font_color", Color(0.45, 0.78, 0.98))
	header_row.add_child(header)

	var add_btn := Button.new()
	add_btn.text = "代入設定を追加"
	add_btn.pressed.connect(func() -> void:
		var entry := StatusEffectValueAssignEntry.new()
		entry.source_stat = 3
		entry.source_rate = 0.2
		entry.target_stat = 13
		var arr: Array = target.get(prop_name).duplicate()
		arr.append(entry)
		target.set(prop_name, arr)
		_mark_dirty()
		call_deferred(rebuild_method)
	)
	header_row.add_child(add_btn)

	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	panel.add_child(vbox)

	var entries: Array = target.get(prop_name)
	if entries.is_empty():
		var empty := Label.new()
		empty.text = "（設定なし）"
		vbox.add_child(empty)
		return

	for i in range(entries.size()):
		var entry: StatusEffectValueAssignEntry = entries[i]
		if entry == null:
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		vbox.add_child(row)

		var src_lbl := Label.new()
		src_lbl.text = "発動側能力値:"
		row.add_child(src_lbl)
		var src_opt := OptionButton.new()
		_configure_wrapping_option_button(src_opt, true)
		var src_sel := 0
		for j in range(DEP_STAT_SOURCE_OPTIONS.size()):
			var o: Dictionary = DEP_STAT_SOURCE_OPTIONS[j]
			src_opt.add_item(str(o["label"]), int(o["id"]))
			if int(o["id"]) == entry.source_stat:
				src_sel = j
		src_opt.select(src_sel)
		src_opt.item_selected.connect(func(sel_idx: int) -> void:
			if _is_rebuilding:
				return
			entry.source_stat = src_opt.get_item_id(sel_idx)
			_mark_dirty()
		)
		row.add_child(src_opt)

		var rate_lbl := Label.new()
		rate_lbl.text = "割合:"
		row.add_child(rate_lbl)
		var rate_spin := SpinBox.new()
		rate_spin.min_value = -100.0
		rate_spin.max_value = 100.0
		rate_spin.step = 0.01
		rate_spin.value = entry.source_rate
		rate_spin.custom_minimum_size = Vector2(90, 0)
		rate_spin.value_changed.connect(func(val: float) -> void:
			if _is_rebuilding:
				return
			entry.source_rate = val
			_mark_dirty()
		)
		row.add_child(rate_spin)

		var dst_lbl := Label.new()
		dst_lbl.text = "対象側能力値:"
		row.add_child(dst_lbl)
		var dst_opt := OptionButton.new()
		_configure_wrapping_option_button(dst_opt, true)
		var dst_sel := 0
		for j in range(DEP_STAT_TARGET_OPTIONS.size()):
			var o: Dictionary = DEP_STAT_TARGET_OPTIONS[j]
			dst_opt.add_item(str(o["label"]), int(o["id"]))
			if int(o["id"]) == entry.target_stat:
				dst_sel = j
		dst_opt.select(dst_sel)
		dst_opt.item_selected.connect(func(sel_idx: int) -> void:
			if _is_rebuilding:
				return
			entry.target_stat = dst_opt.get_item_id(sel_idx)
			_mark_dirty()
		)
		row.add_child(dst_opt)

		var del_btn := Button.new()
		del_btn.text = "削除"
		del_btn.pressed.connect(func() -> void:
			var arr: Array = target.get(prop_name).duplicate()
			if i >= 0 and i < arr.size():
				arr.remove_at(i)
				target.set(prop_name, arr)
				_mark_dirty()
				call_deferred(rebuild_method)
		)
		row.add_child(del_btn)


func _build_stat_growth_list_section(
		parent: VBoxContainer,
		title: String,
		target: Object,
		prop_name: String,
		rebuild_method: String) -> void:
	var header_row := HBoxContainer.new()
	parent.add_child(header_row)

	var header := Label.new()
	header.text = "■ " + title
	_configure_wrapping_label(header)
	header.add_theme_color_override("font_color", Color(0.45, 0.78, 0.98))
	header_row.add_child(header)

	var add_btn := Button.new()
	add_btn.text = "能力値変化を追加"
	add_btn.pressed.connect(func() -> void:
		var entry := StatGrowthEntry.new()
		entry.target_stat = 1
		entry.min_amount = 1
		entry.max_amount = 1
		var arr: Array = target.get(prop_name).duplicate()
		arr.append(entry)
		target.set(prop_name, arr)
		_mark_dirty()
		call_deferred(rebuild_method)
	)
	header_row.add_child(add_btn)

	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	panel.add_child(vbox)

	var entries: Array = target.get(prop_name)
	if entries.is_empty():
		var empty := Label.new()
		empty.text = "（設定なし）"
		vbox.add_child(empty)
		return

	for i in range(entries.size()):
		var entry: StatGrowthEntry = entries[i]
		if entry == null:
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		vbox.add_child(row)

		var stat_lbl := Label.new()
		stat_lbl.text = "対象能力値:"
		row.add_child(stat_lbl)
		var stat_opt := OptionButton.new()
		_configure_wrapping_option_button(stat_opt, true)
		var stat_sel := 0
		for j in range(STAT_GROWTH_TARGET_OPTIONS.size()):
			var o: Dictionary = STAT_GROWTH_TARGET_OPTIONS[j]
			stat_opt.add_item(str(o["label"]), int(o["id"]))
			if int(o["id"]) == entry.target_stat:
				stat_sel = j
		stat_opt.select(stat_sel)
		stat_opt.item_selected.connect(func(sel_idx: int) -> void:
			if _is_rebuilding:
				return
			entry.target_stat = stat_opt.get_item_id(sel_idx)
			_mark_dirty()
		)
		row.add_child(stat_opt)

		var min_lbl := Label.new()
		min_lbl.text = "最小上昇量:"
		row.add_child(min_lbl)
		var min_spin := SpinBox.new()
		min_spin.min_value = -999999
		min_spin.max_value = 999999
		min_spin.step = 1
		min_spin.value = entry.min_amount
		min_spin.custom_minimum_size = Vector2(95, 0)
		min_spin.value_changed.connect(func(val: float) -> void:
			if _is_rebuilding:
				return
			entry.min_amount = int(round(val))
			_mark_dirty()
		)
		row.add_child(min_spin)

		var max_lbl := Label.new()
		max_lbl.text = "最大上昇量:"
		row.add_child(max_lbl)
		var max_spin := SpinBox.new()
		max_spin.min_value = -999999
		max_spin.max_value = 999999
		max_spin.step = 1
		max_spin.value = entry.max_amount
		max_spin.custom_minimum_size = Vector2(95, 0)
		max_spin.value_changed.connect(func(val: float) -> void:
			if _is_rebuilding:
				return
			entry.max_amount = int(round(val))
			_mark_dirty()
		)
		row.add_child(max_spin)

		var del_btn := Button.new()
		del_btn.text = "削除"
		del_btn.pressed.connect(func() -> void:
			var arr: Array = target.get(prop_name).duplicate()
			if i >= 0 and i < arr.size():
				arr.remove_at(i)
				target.set(prop_name, arr)
				_mark_dirty()
				call_deferred(rebuild_method)
		)
		row.add_child(del_btn)


func _build_transform_after_use_section(
		parent: VBoxContainer,
		title: String,
		target: Object,
		rebuild_method: String) -> void:
	var grid := _create_section_grid(parent, title, 1)
	_add_enum_field(grid, "発動後の変化", target, "transform_after_use_mode", ITEM_TRANSFORM_MODE_OPTIONS, func() -> void:
		target.set("transform_after_use_id", "")
		_mark_dirty()
		call_deferred(rebuild_method)
	)
	var mode: int = int(target.get("transform_after_use_mode"))
	if mode == 1:
		_add_string_option_field_stacked(grid, "変化先スキル（アイテムカテゴリのみ）", target, "transform_after_use_id", _get_item_skill_entries(), "（未選択）")
	elif mode == 2:
		_add_string_option_field_stacked(grid, "変化先装備", target, "transform_after_use_id", _get_equipment_entries(), "（未選択）")


func _build_status_overlap_list_section(
		parent: VBoxContainer,
		title: String,
		target: Object,
		prop_name: String,
		rebuild_method: String) -> void:
	var header_row := HBoxContainer.new()
	parent.add_child(header_row)

	var header := Label.new()
	header.text = "■ " + title
	_configure_wrapping_label(header)
	header.add_theme_color_override("font_color", Color(0.45, 0.78, 0.98))
	header_row.add_child(header)

	var add_btn := Button.new()
	add_btn.text = "重複設定を追加"
	add_btn.pressed.connect(func() -> void:
		var entry := StatusOverlapEntry.new()
		var st_entries := _get_status_entries()
		if not st_entries.is_empty():
			entry.trigger_status_id = st_entries[0]["id"]
		entry.result_status_id = ""
		var arr: Array = target.get(prop_name).duplicate()
		arr.append(entry)
		target.set(prop_name, arr)
		_mark_dirty()
		call_deferred(rebuild_method)
	)
	header_row.add_child(add_btn)

	var note := Label.new()
	note.text = "  ※ 重複する状態がかかった時、元の状態と重複する状態は付与されず、変化先状態へ変化（なしの場合は元の状態を解除）します。"
	note.modulate = Color(0.72, 0.84, 0.96)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(note)

	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	panel.add_child(vbox)

	var entries: Array = target.get(prop_name)
	if entries.is_empty():
		var empty := Label.new()
		empty.text = "（設定なし）"
		vbox.add_child(empty)
		return

	var status_entries := _get_status_entries()
	for i in range(entries.size()):
		var entry: StatusOverlapEntry = entries[i]
		if entry == null:
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		vbox.add_child(row)

		var trig_lbl := Label.new()
		trig_lbl.text = "重複する状態:"
		row.add_child(trig_lbl)

		var trig_opt := OptionButton.new()
		_configure_wrapping_option_button(trig_opt, true)
		var trig_ids := PackedStringArray()
		var trig_sel := 0
		for j in range(status_entries.size()):
			var sid: String = status_entries[j]["id"]
			trig_ids.push_back(sid)
			trig_opt.add_item("%s (%s)" % [status_entries[j]["name"], sid], j)
			if sid == entry.trigger_status_id:
				trig_sel = j
		if not trig_ids.is_empty():
			trig_opt.select(trig_sel)
		trig_opt.item_selected.connect(func(sel_idx: int) -> void:
			if _is_rebuilding:
				return
			if sel_idx >= 0 and sel_idx < trig_ids.size():
				entry.trigger_status_id = trig_ids[sel_idx]
				_mark_dirty()
		)
		row.add_child(trig_opt)

		var arrow_lbl := Label.new()
		arrow_lbl.text = "→ 変化先:"
		row.add_child(arrow_lbl)

		var res_opt := OptionButton.new()
		_configure_wrapping_option_button(res_opt, true)
		var res_ids := PackedStringArray([""])
		res_opt.add_item("なし（元状態を解除のみ）", 0)
		var res_sel := 0
		for j in range(status_entries.size()):
			var sid: String = status_entries[j]["id"]
			res_ids.push_back(sid)
			res_opt.add_item("%s (%s)" % [status_entries[j]["name"], sid], j + 1)
			if sid == entry.result_status_id:
				res_sel = j + 1
		res_opt.select(res_sel)
		res_opt.item_selected.connect(func(sel_idx: int) -> void:
			if _is_rebuilding:
				return
			if sel_idx >= 0 and sel_idx < res_ids.size():
				entry.result_status_id = res_ids[sel_idx]
				_mark_dirty()
		)
		row.add_child(res_opt)

		var del_btn := Button.new()
		del_btn.text = "削除"
		var row_idx := i
		del_btn.pressed.connect(func() -> void:
			var arr: Array = target.get(prop_name).duplicate()
			if row_idx >= 0 and row_idx < arr.size():
				arr.remove_at(row_idx)
				target.set(prop_name, arr)
				_mark_dirty()
				call_deferred(rebuild_method)
		)
		row.add_child(del_btn)


func _build_jammer_list_section(
		parent: VBoxContainer,
		title: String,
		target: Object,
		prop_name: String,
		rebuild_method: String) -> void:
	var header_row := HBoxContainer.new()
	parent.add_child(header_row)

	var header := Label.new()
	header.text = "■ " + title
	_configure_wrapping_label(header)
	header.add_theme_color_override("font_color", Color(0.45, 0.78, 0.98))
	header_row.add_child(header)

	var add_btn := Button.new()
	add_btn.text = "ジャマーを追加"
	add_btn.pressed.connect(func() -> void:
		var entry := JammerEntry.new()
		entry.skill_id = JammerEntry.get_normal_attack_skill_id()
		entry.trigger_rate = 1.0
		var arr: Array = target.get(prop_name).duplicate()
		arr.append(entry)
		target.set(prop_name, arr)
		_mark_dirty()
		call_deferred(rebuild_method)
	)
	header_row.add_child(add_btn)

	var note := Label.new()
	note.text = "  ※ 評価順: バトラー（共通） → パッシブスキル → 状態異常（各リスト先頭から評価）。割り込みは「敵が攻撃時」「敵がアイテム使用時」のみ有効です。ジャマーで発動したスキルは連鎖しません。"
	note.modulate = Color(0.72, 0.84, 0.96)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(note)

	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	panel.add_child(vbox)

	var entries: Array = target.get(prop_name)
	if entries.is_empty():
		var empty := Label.new()
		empty.text = "（設定なし）"
		vbox.add_child(empty)
		return

	var skill_entries := _get_active_skill_entries()
	var jammer_skill_entries: Array = [
		{ "id": JammerEntry.get_normal_attack_skill_id(), "name": "通常攻撃" },
	]
	jammer_skill_entries.append_array(skill_entries)
	var elem_entries := _get_element_entries()
	var cond_entries := _get_condition_entries()

	for i in range(entries.size()):
		var entry: JammerEntry = entries[i]
		if entry == null:
			continue
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vbox.add_child(card)

		var card_box := VBoxContainer.new()
		card_box.add_theme_constant_override("separation", 6)
		card.add_child(card_box)

		var top_bar := HBoxContainer.new()
		top_bar.add_theme_constant_override("separation", 6)
		card_box.add_child(top_bar)

		var idx_lbl := Label.new()
		idx_lbl.text = "#%d ジャマー設定" % (i + 1)
		idx_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		idx_lbl.add_theme_color_override("font_color", Color(0.95, 0.82, 0.45))
		top_bar.add_child(idx_lbl)

		var row_idx := i
		var up_btn := Button.new()
		up_btn.text = "↑"
		up_btn.disabled = (i == 0)
		up_btn.pressed.connect(func() -> void:
			var arr: Array = target.get(prop_name).duplicate()
			if row_idx > 0 and row_idx < arr.size():
				var tmp: Variant = arr[row_idx - 1]
				arr[row_idx - 1] = arr[row_idx]
				arr[row_idx] = tmp
				target.set(prop_name, arr)
				_mark_dirty()
				call_deferred(rebuild_method)
		)
		top_bar.add_child(up_btn)

		var down_btn := Button.new()
		down_btn.text = "↓"
		down_btn.disabled = (i >= entries.size() - 1)
		down_btn.pressed.connect(func() -> void:
			var arr: Array = target.get(prop_name).duplicate()
			if row_idx >= 0 and row_idx < arr.size() - 1:
				var tmp: Variant = arr[row_idx + 1]
				arr[row_idx + 1] = arr[row_idx]
				arr[row_idx] = tmp
				target.set(prop_name, arr)
				_mark_dirty()
				call_deferred(rebuild_method)
		)
		top_bar.add_child(down_btn)

		var del_btn := Button.new()
		del_btn.text = "削除"
		del_btn.pressed.connect(func() -> void:
			var arr: Array = target.get(prop_name).duplicate()
			if row_idx >= 0 and row_idx < arr.size():
				arr.remove_at(row_idx)
				target.set(prop_name, arr)
				_mark_dirty()
				call_deferred(rebuild_method)
		)
		top_bar.add_child(del_btn)

		var grid := GridContainer.new()
		grid.columns = 2
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 6)
		card_box.add_child(grid)

		_add_enum_field(grid, "トリガー種別", entry, "trigger_type", JAMMER_TRIGGER_OPTIONS, func() -> void:
			call_deferred(rebuild_method)
		)
		_add_string_option_field_stacked(grid, "発動スキル（通常攻撃 / スキルDB / 空欄=追加効果のみ）", entry, "skill_id", jammer_skill_entries, "（未設定 / 追加効果のみ）")
		_add_enum_field(grid, "対象属性", entry, "element_filter_mode", JAMMER_ELEMENT_FILTER_OPTIONS, func() -> void:
			call_deferred(rebuild_method)
		)
		if entry.element_filter_mode == 3:
			_add_string_option_field_stacked(grid, "対象属性（属性DB）", entry, "target_element_id", elem_entries, "（未設定）")
		else:
			var spacer := Control.new()
			grid.add_child(spacer)

		_add_string_option_field_stacked(grid, "発動条件（汎用条件DB）", entry, "condition_id", cond_entries, "なし（常時可）")
		_add_float_field(grid, "発動率 (0.0～1.0)", entry, "trigger_rate", 0.0, 1.0, 0.05)
		_add_enum_field(grid, "参照能力（スキルに使用する能力）", entry, "stat_source", JAMMER_STAT_SOURCE_OPTIONS)
		if entry.supports_interrupt():
			_add_bool_field(grid, "割り込みフラグ（元の行動前にキャンセルして発動）", entry, "interrupt_flag")
		else:
			var spacer2 := Control.new()
			grid.add_child(spacer2)

		var msg_grid := GridContainer.new()
		msg_grid.columns = 1
		msg_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card_box.add_child(msg_grid)
		_add_text_field_stacked(msg_grid, "発動文（%1=スキル名, %2=保持者名, %3=対象者名 / 空文字可）", entry, "trigger_message", Callable(), "例: %2 の反撃！ %1！")

		# 追加効果項目（計算時は常に自身の能力値を使用）
		var rec_hdr := Label.new()
		rec_hdr.text = "■ 追加効果：自身HP・MP・TP回復（計算時は自身の能力値を使用）"
		rec_hdr.add_theme_color_override("font_color", Color(0.55, 0.90, 0.72))
		card_box.add_child(rec_hdr)

		var rec_grid := GridContainer.new()
		rec_grid.columns = 3
		rec_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rec_grid.add_theme_constant_override("h_separation", 8)
		rec_grid.add_theme_constant_override("v_separation", 4)
		card_box.add_child(rec_grid)

		_add_float_field(rec_grid, "自身HP回復(固定値)", entry, "self_hp_recover_flat", 0.0, 9999999.0, 1.0)
		_add_float_field(rec_grid, "自身HP回復(最大HP割合)", entry, "self_hp_recover_max_rate", 0.0, 10.0, 0.01)
		_add_float_field(rec_grid, "自身HP回復(Lv割合)", entry, "self_hp_recover_level_rate", 0.0, 9999.0, 0.1)
		_add_float_field(rec_grid, "自身MP回復(固定値)", entry, "self_mp_recover_flat", 0.0, 9999999.0, 1.0)
		_add_float_field(rec_grid, "自身MP回復(最大MP割合)", entry, "self_mp_recover_max_rate", 0.0, 10.0, 0.01)
		_add_float_field(rec_grid, "自身MP回復(Lv割合)", entry, "self_mp_recover_level_rate", 0.0, 9999.0, 0.1)
		_add_float_field(rec_grid, "自身TP回復(固定値)", entry, "self_tp_recover_flat", 0.0, 9999999.0, 0.1)
		_add_float_field(rec_grid, "自身TP回復(最大TP割合)", entry, "self_tp_recover_max_rate", 0.0, 10.0, 0.01)
		_add_float_field(rec_grid, "自身TP回復(Lv割合)", entry, "self_tp_recover_level_rate", 0.0, 9999.0, 0.1)

		_build_status_inflict_list_section(
			card_box,
			"自身状態付与（耐性・弱点無視 / 0=基本値使用）",
			entry,
			"self_status_inflicts",
			rebuild_method
		)
		_build_status_remove_list_section(
			card_box,
			"自身状態解除（自身の状態を解除）",
			entry,
			"self_status_removes",
			rebuild_method
		)


func _add_tags_field(
		parent_grid: GridContainer,
		label_text: String,
		target: Object,
		prop_name: String) -> void:
	# 1行目に項目名、2行目に入力欄の2段表示
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 3)
	parent_grid.add_child(box)

	var lbl := Label.new()
	lbl.text = label_text
	_configure_wrapping_label(lbl)
	box.add_child(lbl)

	var edit := LineEdit.new()
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var current_tags: PackedStringArray = target.get(prop_name)
	edit.text = ", ".join(current_tags)
	edit.placeholder_text = "例: physical, magic, sword"
	edit.text_changed.connect(func(new_text: String) -> void:
		if _is_rebuilding:
			return
		var parsed := PackedStringArray()
		for raw in new_text.split(",", false):
			var trimmed := raw.strip_edges()
			if not trimmed.is_empty() and not parsed.has(trimmed):
				parsed.push_back(trimmed)
		target.set(prop_name, parsed)
		_mark_dirty()
	)
	box.add_child(edit)


func _add_enum_field(
		parent_grid: GridContainer,
		label_text: String,
		target: Object,
		prop_name: String,
		options: Array,
		on_changed: Callable = Callable(),
		tooltip_text: String = "") -> void:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent_grid.add_child(row)

	var lbl := Label.new()
	lbl.text = label_text
	if not tooltip_text.is_empty():
		lbl.tooltip_text = tooltip_text
	_configure_wrapping_label(lbl)
	row.add_child(lbl)

	var opt := OptionButton.new()
	opt.custom_minimum_size = Vector2(180, 0)
	if not tooltip_text.is_empty():
		opt.tooltip_text = tooltip_text
	_configure_wrapping_option_button(opt, false)
	var current_id := int(target.get(prop_name))
	var selected_index := 0
	for i in range(options.size()):
		opt.add_item(options[i]["label"], options[i]["id"])
		if options[i]["id"] == current_id:
			selected_index = i
	opt.select(selected_index)
	opt.item_selected.connect(func(idx: int) -> void:
		if _is_rebuilding:
			return
		target.set(prop_name, opt.get_item_id(idx))
		_mark_dirty()
		if on_changed.is_valid():
			on_changed.call()
	)
	row.add_child(opt)


func _add_dictionary_rate_fields(
		parent_grid: GridContainer,
		target: Object,
		prop_name: String,
		entries: Array,
		min_val: float,
		max_val: float) -> void:
	var current_dict: Dictionary = target.get(prop_name)
	if entries.is_empty():
		var empty := Label.new()
		empty.text = "（対象データベースに項目がありません）"
		parent_grid.add_child(empty)
		return

	for item in entries:
		var key: String = item["id"]
		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		parent_grid.add_child(row)

		var lbl := Label.new()
		lbl.text = "%s (%s)" % [item["name"], key]
		_configure_wrapping_label(lbl)
		row.add_child(lbl)

		var spin := SpinBox.new()
		spin.min_value = min_val
		spin.max_value = max_val
		spin.step = 0.05
		spin.custom_minimum_size = Vector2(110, 0)
		spin.value = float(current_dict.get(key, 0.0))
		spin.value_changed.connect(func(v: float) -> void:
			if _is_rebuilding:
				return
			var dict: Dictionary = target.get(prop_name).duplicate()
			if is_zero_approx(v):
				dict.erase(key)
			else:
				dict[key] = v
			target.set(prop_name, dict)
			_mark_dirty()
		)
		row.add_child(spin)


func _add_string_array_checkboxes(
		parent_grid: GridContainer,
		target: Object,
		prop_name: String,
		entries: Array,
		on_changed: Callable = Callable()) -> void:
	var current_arr: PackedStringArray = target.get(prop_name)
	if entries.is_empty():
		var empty := Label.new()
		empty.text = "（対象データベースに項目がありません）"
		_configure_wrapping_label(empty)
		parent_grid.add_child(empty)
		return

	for item in entries:
		var key: String = item["id"]
		var cb := CheckBox.new()
		cb.text = "%s (%s)" % [item["name"], key]
		_configure_wrapping_checkbox(cb)
		cb.tooltip_text = cb.text
		cb.button_pressed = current_arr.has(key)
		cb.toggled.connect(func(pressed: bool) -> void:
			if _is_rebuilding:
				return
			var arr: PackedStringArray = target.get(prop_name)
			var existing_idx := arr.find(key)
			if pressed and existing_idx < 0:
				arr.push_back(key)
			elif not pressed and existing_idx >= 0:
				arr.remove_at(existing_idx)
			target.set(prop_name, arr)
			_mark_dirty()
			if on_changed.is_valid():
				on_changed.call()
		)
		parent_grid.add_child(cb)


func _add_bool_option_field(
		parent_grid: GridContainer,
		label_text: String,
		target: Object,
		prop_name: String,
		false_label: String,
		true_label: String) -> void:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent_grid.add_child(row)

	var lbl := Label.new()
	lbl.text = label_text
	_configure_wrapping_label(lbl)
	row.add_child(lbl)

	var opt := OptionButton.new()
	opt.custom_minimum_size = Vector2(240, 0)
	_configure_wrapping_option_button(opt, false)
	opt.add_item(false_label, 0)
	opt.add_item(true_label, 1)
	opt.select(1 if bool(target.get(prop_name)) else 0)
	opt.item_selected.connect(func(idx: int) -> void:
		if _is_rebuilding:
			return
		target.set(prop_name, opt.get_item_id(idx) == 1)
		_mark_dirty()
	)
	row.add_child(opt)


func _add_string_option_field(
		parent_grid: GridContainer,
		label_text: String,
		target: Object,
		prop_name: String,
		entries: Array,
		empty_label: String = "なし") -> void:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent_grid.add_child(row)

	var lbl := Label.new()
	lbl.text = label_text
	_configure_wrapping_label(lbl)
	row.add_child(lbl)

	var opt := OptionButton.new()
	opt.custom_minimum_size = Vector2(180, 0)
	_configure_wrapping_option_button(opt, false)
	var current_id: String = str(target.get(prop_name))
	var ids: PackedStringArray = PackedStringArray([""])
	opt.add_item(empty_label, 0)
	var sel := 0
	for i in range(entries.size()):
		var eid: String = entries[i]["id"]
		ids.push_back(eid)
		opt.add_item("%s (%s)" % [entries[i]["name"], eid], i + 1)
		if eid == current_id:
			sel = i + 1
	opt.select(sel)
	opt.item_selected.connect(func(idx: int) -> void:
		if _is_rebuilding:
			return
		if idx >= 0 and idx < ids.size():
			target.set(prop_name, ids[idx])
			_mark_dirty()
	)
	row.add_child(opt)


func _build_initial_equipment_section(parent: VBoxContainer, b: BattlerData) -> void:
	var max_ep := int(round(float(b.base_ep) + b.ep_growth * float(maxi(0, b.level - 1))))
	var used_ep := 0
	var init_eq: Dictionary = b.initial_equipment
	for eq_id in init_eq.values():
		var eq_obj := _equipment_db.get_equipment_by_id(str(eq_id))
		if eq_obj != null:
			used_ep += eq_obj.required_ep

	var title := "味方初期装備（現在Lv.%d 最大EP: %d / 消費EP: %d）" % [b.level, max_ep, used_ep]
	var grid := _create_section_grid(parent, title, 2)
	var slots := _get_slot_entries()
	if slots.is_empty():
		var empty := Label.new()
		empty.text = "（装備スロットDBに項目がありません）"
		grid.add_child(empty)
		return

	# 武器欄装備可能スロット解放の合算（味方本体 + 習得パッシブ + 初期装備由来）
	var unlocked_weapon_slots := PackedStringArray()
	for sid in b.weapon_equipable_slot_ids:
		if not sid.is_empty() and not unlocked_weapon_slots.has(sid):
			unlocked_weapon_slots.push_back(sid)
	for entry in b.learnable_skills:
		if entry == null:
			continue
		if entry.learn_level <= 1 or b.level >= entry.learn_level:
			var sk := _skill_db.get_skill_by_id(entry.skill_id)
			if sk != null and sk.action_type == 8 and sk.stat_changes != null:
				for sid in sk.stat_changes.weapon_equipable_slot_ids:
					if not sid.is_empty() and not unlocked_weapon_slots.has(sid):
						unlocked_weapon_slots.push_back(sid)
	for eq_id in init_eq.values():
		var eq_obj := _equipment_db.get_equipment_by_id(str(eq_id))
		if eq_obj != null and eq_obj.stat_changes != null:
			for sid in eq_obj.stat_changes.weapon_equipable_slot_ids:
				if not sid.is_empty() and not unlocked_weapon_slots.has(sid):
					unlocked_weapon_slots.push_back(sid)

	for sl in slots:
		var slot_id: String = sl["id"]
		var weapon_unlocked := unlocked_weapon_slots.has(slot_id)
		var candidates: Array = []
		for eq in _equipment_db.equipments:
			if eq == null:
				continue
			var allowed_by_slot := eq.equipable_slot_ids.is_empty() or eq.equipable_slot_ids.has(slot_id)
			if not allowed_by_slot and weapon_unlocked and eq.equipment_category == 0:
				allowed_by_slot = true
			if allowed_by_slot:
				candidates.append({ "id": eq.equipment_id, "name": "%s [EP:%d]" % [eq.display_name, eq.required_ep] })

		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(row)

		var lbl := Label.new()
		lbl.text = "%s (%s)" % [sl["name"], slot_id]
		_configure_wrapping_label(lbl)
		row.add_child(lbl)

		var opt := OptionButton.new()
		opt.custom_minimum_size = Vector2(180, 0)
		_configure_wrapping_option_button(opt, true)
		var ids := PackedStringArray([""])
		opt.add_item("なし", 0)
		var cur_eq_id := str(init_eq.get(slot_id, ""))
		var sel := 0
		for i in range(candidates.size()):
			ids.push_back(candidates[i]["id"])
			opt.add_item(candidates[i]["name"], i + 1)
			if candidates[i]["id"] == cur_eq_id:
				sel = i + 1
		opt.select(sel)
		opt.item_selected.connect(func(idx: int) -> void:
			if _is_rebuilding:
				return
			var dict: Dictionary = b.initial_equipment.duplicate()
			if idx <= 0:
				dict.erase(slot_id)
			elif idx < ids.size():
				dict[slot_id] = ids[idx]
			b.initial_equipment = dict
			_mark_dirty()
			call_deferred("_rebuild_battler_detail")
		)
		row.add_child(opt)


func _build_enemy_action_patterns_section(parent: VBoxContainer, b: BattlerData) -> void:
	var header_row := HBoxContainer.new()
	parent.add_child(header_row)

	var header := Label.new()
	header.text = "■ 行動パターン（敵のみ・条件全一致AND＆優先度重み抽選）"
	_configure_wrapping_label(header)
	header.add_theme_color_override("font_color", Color(0.45, 0.78, 0.98))
	header_row.add_child(header)

	var add_btn := Button.new()
	add_btn.text = "行動パターンを追加"
	add_btn.pressed.connect(func() -> void:
		var pat := EnemyActionPattern.new()
		pat.action_kind = EnemyActionPattern.ENEMY_ACTION_ATTACK
		pat.priority = 5
		pat.target_strategy = EnemyActionPattern.TARGET_STRATEGY_RANDOM
		var arr: Array = b.action_patterns.duplicate()
		arr.append(pat)
		b.action_patterns = arr
		_mark_dirty()
		call_deferred("_rebuild_battler_detail")
	)
	header_row.add_child(add_btn)

	var info_lbl := Label.new()
	info_lbl.text = "※ 条件リスト内の「敵側」＝プレイヤーパーティ側、「味方側」＝敵パーティ側を指します。優先度差 4 以内 (重み=5-(最大-p)) が確率抽選され、条件を満たす行動がない場合は「待機」します。"
	info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_lbl.add_theme_font_size_override("font_size", 12)
	info_lbl.modulate = Color(0.75, 0.84, 0.95)
	parent.add_child(info_lbl)

	var patterns: Array = b.action_patterns
	if patterns.is_empty():
		var empty_panel := PanelContainer.new()
		empty_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		parent.add_child(empty_panel)
		var empty_lbl := Label.new()
		empty_lbl.text = "（行動パターン未設定：行動時は「待機」になります）"
		empty_panel.add_child(empty_lbl)
		return

	var active_skills := _get_active_skill_entries()
	var enemy_battlers := _get_enemy_battler_entries()
	var cond_entries := _get_condition_entries()

	var action_items := [
		{ "id": EnemyActionPattern.ENEMY_ACTION_ATTACK, "label": "通常攻撃" },
		{ "id": EnemyActionPattern.ENEMY_ACTION_SKILL, "label": "スキル" },
		{ "id": EnemyActionPattern.ENEMY_ACTION_WAIT, "label": "待機" },
		{ "id": EnemyActionPattern.ENEMY_ACTION_DEFENSE, "label": "防御" },
		{ "id": EnemyActionPattern.ENEMY_ACTION_ESCAPE, "label": "逃げる" },
		{ "id": EnemyActionPattern.ENEMY_ACTION_SUMMON, "label": "仲間を呼ぶ" },
		{ "id": EnemyActionPattern.ENEMY_ACTION_TRANSFORM, "label": "変身" },
	]
	var target_items := [
		{ "id": EnemyActionPattern.TARGET_STRATEGY_RANDOM, "label": "ランダム" },
		{ "id": EnemyActionPattern.TARGET_STRATEGY_LOWEST_HP, "label": "HPが最低の対象" },
		{ "id": EnemyActionPattern.TARGET_STRATEGY_HIGHEST_HP, "label": "HPが最高の対象" },
		{ "id": EnemyActionPattern.TARGET_STRATEGY_LOWEST_MAX_HP, "label": "最大HPが最低の対象" },
		{ "id": EnemyActionPattern.TARGET_STRATEGY_HIGHEST_MAX_HP, "label": "最大HPが最高の対象" },
		{ "id": EnemyActionPattern.TARGET_STRATEGY_LOWEST_HP_RATE, "label": "HP割合が最低の対象" },
		{ "id": EnemyActionPattern.TARGET_STRATEGY_HIGHEST_HP_RATE, "label": "HP割合が最高の対象" },
		{ "id": EnemyActionPattern.TARGET_STRATEGY_CONDITION_RANDOM, "label": "汎用条件を満たした対象のうちランダム" },
		{ "id": EnemyActionPattern.TARGET_STRATEGY_DEAD_RANDOM, "label": "戦闘不能の対象のうちランダム" },
		{ "id": EnemyActionPattern.TARGET_STRATEGY_SELF, "label": "自分" },
	]
	var transform_modes := [
		{ "id": EnemyActionPattern.TRANSFORM_KEEP_VALUE, "label": "HP/MPを現在値そのまま引き継ぐ" },
		{ "id": EnemyActionPattern.TRANSFORM_FULL_RECOVER, "label": "HP/MPを全回復する" },
		{ "id": EnemyActionPattern.TRANSFORM_KEEP_RATIO, "label": "HP/MPの割合をそのまま引き継ぐ" },
	]

	for i in range(patterns.size()):
		var pat: EnemyActionPattern = patterns[i]
		if pat == null:
			continue

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		parent.add_child(card)

		var card_vb := VBoxContainer.new()
		card_vb.add_theme_constant_override("separation", 6)
		card.add_child(card_vb)

		# ヘッダ行（番号・行動・優先度・並替/複製/削除）
		var top_row := HFlowContainer.new()
		top_row.add_theme_constant_override("h_separation", 6)
		top_row.add_theme_constant_override("v_separation", 4)
		card_vb.add_child(top_row)

		var idx_lbl := Label.new()
		idx_lbl.text = "#%d" % (i + 1)
		idx_lbl.add_theme_color_override("font_color", Color(0.95, 0.85, 0.45))
		top_row.add_child(idx_lbl)

		var act_lbl := Label.new()
		act_lbl.text = "行動:"
		top_row.add_child(act_lbl)

		var act_opt := OptionButton.new()
		act_opt.custom_minimum_size = Vector2(110, 0)
		_configure_wrapping_option_button(act_opt, false)
		var act_sel := 0
		for j in range(action_items.size()):
			act_opt.add_item(action_items[j]["label"], action_items[j]["id"])
			if int(action_items[j]["id"]) == pat.action_kind:
				act_sel = j
		act_opt.select(act_sel)
		act_opt.item_selected.connect(func(sel_idx: int) -> void:
			if _is_rebuilding:
				return
			pat.action_kind = act_opt.get_item_id(sel_idx)
			if pat.action_kind == EnemyActionPattern.ENEMY_ACTION_SKILL and pat.skill_id.is_empty() and not active_skills.is_empty():
				pat.skill_id = active_skills[0]["id"]
			elif pat.action_kind == EnemyActionPattern.ENEMY_ACTION_SUMMON and pat.summon_battler_id.is_empty() and not enemy_battlers.is_empty():
				pat.summon_battler_id = b.battler_id
			elif pat.action_kind == EnemyActionPattern.ENEMY_ACTION_TRANSFORM and pat.transform_battler_id.is_empty() and not enemy_battlers.is_empty():
				pat.transform_battler_id = enemy_battlers[0]["id"]
			_mark_dirty()
			call_deferred("_rebuild_battler_detail")
		)
		top_row.add_child(act_opt)

		var prio_lbl := Label.new()
		prio_lbl.text = "優先度:"
		top_row.add_child(prio_lbl)

		var prio_spin := SpinBox.new()
		prio_spin.min_value = -999
		prio_spin.max_value = 999
		prio_spin.step = 1
		prio_spin.rounded = true
		prio_spin.custom_minimum_size = Vector2(76, 0)
		prio_spin.value = pat.priority
		prio_spin.value_changed.connect(func(v: float) -> void:
			if _is_rebuilding:
				return
			pat.priority = int(round(v))
			_mark_dirty()
		)
		top_row.add_child(prio_spin)

		var tgt_row := HBoxContainer.new()
		tgt_row.add_theme_constant_override("separation", 8)
		card_vb.add_child(tgt_row)

		var tgt_lbl := Label.new()
		tgt_lbl.text = "行動対象:"
		tgt_row.add_child(tgt_lbl)

		var tgt_opt := OptionButton.new()
		_configure_wrapping_option_button(tgt_opt, true)
		var tgt_sel := 0
		for j in range(target_items.size()):
			tgt_opt.add_item(target_items[j]["label"], target_items[j]["id"])
			if int(target_items[j]["id"]) == pat.target_strategy:
				tgt_sel = j
		tgt_opt.select(tgt_sel)
		tgt_opt.item_selected.connect(func(sel_idx: int) -> void:
			if _is_rebuilding:
				return
			pat.target_strategy = tgt_opt.get_item_id(sel_idx)
			if pat.target_strategy == EnemyActionPattern.TARGET_STRATEGY_CONDITION_RANDOM and pat.target_condition_id.is_empty() and not cond_entries.is_empty():
				pat.target_condition_id = cond_entries[0]["id"]
			_mark_dirty()
			call_deferred("_rebuild_battler_detail")
		)
		tgt_row.add_child(tgt_opt)

		var pat_idx := i
		var up_btn := Button.new()
		up_btn.text = "↑"
		up_btn.disabled = (i == 0)
		up_btn.pressed.connect(func() -> void:
			var arr: Array = b.action_patterns.duplicate()
			if pat_idx > 0 and pat_idx < arr.size():
				var tmp = arr[pat_idx - 1]
				arr[pat_idx - 1] = arr[pat_idx]
				arr[pat_idx] = tmp
				b.action_patterns = arr
				_mark_dirty()
				call_deferred("_rebuild_battler_detail")
		)
		top_row.add_child(up_btn)

		var down_btn := Button.new()
		down_btn.text = "↓"
		down_btn.disabled = (i == patterns.size() - 1)
		down_btn.pressed.connect(func() -> void:
			var arr: Array = b.action_patterns.duplicate()
			if pat_idx >= 0 and pat_idx < arr.size() - 1:
				var tmp = arr[pat_idx + 1]
				arr[pat_idx + 1] = arr[pat_idx]
				arr[pat_idx] = tmp
				b.action_patterns = arr
				_mark_dirty()
				call_deferred("_rebuild_battler_detail")
		)
		top_row.add_child(down_btn)

		var dup_btn := Button.new()
		dup_btn.text = "複製"
		dup_btn.pressed.connect(func() -> void:
			var arr: Array = b.action_patterns.duplicate()
			if pat_idx >= 0 and pat_idx < arr.size():
				var copy_pat: EnemyActionPattern = pat.duplicate(true)
				arr.insert(pat_idx + 1, copy_pat)
				b.action_patterns = arr
				_mark_dirty()
				call_deferred("_rebuild_battler_detail")
		)
		top_row.add_child(dup_btn)

		var del_btn := Button.new()
		del_btn.text = "削除"
		del_btn.pressed.connect(func() -> void:
			var arr: Array = b.action_patterns.duplicate()
			if pat_idx >= 0 and pat_idx < arr.size():
				arr.remove_at(pat_idx)
				b.action_patterns = arr
				_mark_dirty()
				call_deferred("_rebuild_battler_detail")
		)
		top_row.add_child(del_btn)

		# 行動別追加設定行
		if pat.action_kind == EnemyActionPattern.ENEMY_ACTION_SKILL:
			var sk_row := HBoxContainer.new()
			sk_row.add_theme_constant_override("separation", 8)
			card_vb.add_child(sk_row)

			var sk_lbl := Label.new()
			sk_lbl.text = "使用スキル:"
			sk_row.add_child(sk_lbl)

			var sk_opt := OptionButton.new()
			_configure_wrapping_option_button(sk_opt, true)
			var sk_ids := PackedStringArray()
			var sk_sel := 0
			for j in range(active_skills.size()):
				var sid: String = active_skills[j]["id"]
				sk_ids.push_back(sid)
				sk_opt.add_item("%s (%s)" % [active_skills[j]["name"], sid], j)
				if sid == pat.skill_id:
					sk_sel = j
			if not sk_ids.is_empty():
				sk_opt.select(sk_sel)
				if pat.skill_id.is_empty():
					pat.skill_id = sk_ids[sk_sel]
			else:
				sk_opt.add_item("（使用可能なアクティブスキルなし）", 0)
			sk_opt.item_selected.connect(func(sel_idx: int) -> void:
				if _is_rebuilding:
					return
				if sel_idx >= 0 and sel_idx < sk_ids.size():
					pat.skill_id = sk_ids[sel_idx]
					_mark_dirty()
			)
			sk_row.add_child(sk_opt)

		elif pat.action_kind == EnemyActionPattern.ENEMY_ACTION_SUMMON:
			var sum_row := HBoxContainer.new()
			sum_row.add_theme_constant_override("separation", 8)
			card_vb.add_child(sum_row)

			var sum_lbl := Label.new()
			sum_lbl.text = "呼ぶ敵バトラー:"
			sum_row.add_child(sum_lbl)

			var sum_opt := OptionButton.new()
			_configure_wrapping_option_button(sum_opt, true)
			var sum_ids := PackedStringArray()
			var sum_sel := 0
			for j in range(enemy_battlers.size()):
				var eid: String = enemy_battlers[j]["id"]
				sum_ids.push_back(eid)
				sum_opt.add_item("%s (%s)" % [enemy_battlers[j]["name"], eid], j)
				if eid == pat.summon_battler_id:
					sum_sel = j
			if not sum_ids.is_empty():
				sum_opt.select(sum_sel)
				if pat.summon_battler_id.is_empty():
					pat.summon_battler_id = sum_ids[sum_sel]
			sum_opt.item_selected.connect(func(sel_idx: int) -> void:
				if _is_rebuilding:
					return
				if sel_idx >= 0 and sel_idx < sum_ids.size():
					pat.summon_battler_id = sum_ids[sel_idx]
					_mark_dirty()
			)
			sum_row.add_child(sum_opt)

			var sum_reward_row := HFlowContainer.new()
			sum_reward_row.add_theme_constant_override("h_separation", 8)
			sum_reward_row.add_theme_constant_override("v_separation", 4)
			card_vb.add_child(sum_reward_row)

			var exp_red_lbl := Label.new()
			exp_red_lbl.text = "獲得経験値減少率 (0.0〜1.0):"
			sum_reward_row.add_child(exp_red_lbl)

			var exp_red_spin := SpinBox.new()
			exp_red_spin.min_value = 0.0
			exp_red_spin.max_value = 1.0
			exp_red_spin.step = 0.05
			exp_red_spin.custom_minimum_size = Vector2(85, 0)
			exp_red_spin.value = pat.summon_exp_reduction_rate
			exp_red_spin.value_changed.connect(func(v: float) -> void:
				if _is_rebuilding:
					return
				pat.summon_exp_reduction_rate = v
				_mark_dirty()
			)
			sum_reward_row.add_child(exp_red_spin)

			var gold_red_lbl := Label.new()
			gold_red_lbl.text = "獲得金額減少率 (0.0〜1.0):"
			sum_reward_row.add_child(gold_red_lbl)

			var gold_red_spin := SpinBox.new()
			gold_red_spin.min_value = 0.0
			gold_red_spin.max_value = 1.0
			gold_red_spin.step = 0.05
			gold_red_spin.custom_minimum_size = Vector2(85, 0)
			gold_red_spin.value = pat.summon_gold_reduction_rate
			gold_red_spin.value_changed.connect(func(v: float) -> void:
				if _is_rebuilding:
					return
				pat.summon_gold_reduction_rate = v
				_mark_dirty()
			)
			sum_reward_row.add_child(gold_red_spin)

			var sum_flag_row := HFlowContainer.new()
			sum_flag_row.add_theme_constant_override("h_separation", 12)
			sum_flag_row.add_theme_constant_override("v_separation", 4)
			card_vb.add_child(sum_flag_row)

			var dis_drop_cb := CheckBox.new()
			dis_drop_cb.text = "仲間呼び時ドロップ無効"
			dis_drop_cb.button_pressed = pat.summon_disable_drop
			dis_drop_cb.toggled.connect(func(pressed: bool) -> void:
				if _is_rebuilding:
					return
				pat.summon_disable_drop = pressed
				_mark_dirty()
			)
			sum_flag_row.add_child(dis_drop_cb)

			var dis_steal_cb := CheckBox.new()
			dis_steal_cb.text = "仲間呼び時盗む無効"
			dis_steal_cb.button_pressed = pat.summon_disable_steal
			dis_steal_cb.toggled.connect(func(pressed: bool) -> void:
				if _is_rebuilding:
					return
				pat.summon_disable_steal = pressed
				_mark_dirty()
			)
			sum_flag_row.add_child(dis_steal_cb)

			var dis_morph_cb := CheckBox.new()
			dis_morph_cb.text = "仲間呼び時アイテム変化無効"
			dis_morph_cb.button_pressed = pat.summon_disable_item_morph
			dis_morph_cb.toggled.connect(func(pressed: bool) -> void:
				if _is_rebuilding:
					return
				pat.summon_disable_item_morph = pressed
				_mark_dirty()
			)
			sum_flag_row.add_child(dis_morph_cb)

		elif pat.action_kind == EnemyActionPattern.ENEMY_ACTION_TRANSFORM:
			var tr_row := HFlowContainer.new()
			tr_row.add_theme_constant_override("h_separation", 8)
			tr_row.add_theme_constant_override("v_separation", 4)
			card_vb.add_child(tr_row)

			var tr_lbl := Label.new()
			tr_lbl.text = "変身先敵バトラー:"
			tr_row.add_child(tr_lbl)

			var tr_opt := OptionButton.new()
			_configure_wrapping_option_button(tr_opt, true)
			var tr_ids := PackedStringArray()
			var tr_sel := 0
			for j in range(enemy_battlers.size()):
				var eid: String = enemy_battlers[j]["id"]
				tr_ids.push_back(eid)
				tr_opt.add_item("%s (%s)" % [enemy_battlers[j]["name"], eid], j)
				if eid == pat.transform_battler_id:
					tr_sel = j
			if not tr_ids.is_empty():
				tr_opt.select(tr_sel)
				if pat.transform_battler_id.is_empty():
					pat.transform_battler_id = tr_ids[tr_sel]
			tr_opt.item_selected.connect(func(sel_idx: int) -> void:
				if _is_rebuilding:
					return
				if sel_idx >= 0 and sel_idx < tr_ids.size():
					pat.transform_battler_id = tr_ids[sel_idx]
					_mark_dirty()
			)
			tr_row.add_child(tr_opt)

			var mode_lbl := Label.new()
			mode_lbl.text = "HP/MP引継:"
			tr_row.add_child(mode_lbl)

			var mode_opt := OptionButton.new()
			mode_opt.custom_minimum_size = Vector2(190, 0)
			_configure_wrapping_option_button(mode_opt, false)
			var mode_sel := 0
			for j in range(transform_modes.size()):
				mode_opt.add_item(transform_modes[j]["label"], transform_modes[j]["id"])
				if int(transform_modes[j]["id"]) == pat.transform_hp_mp_mode:
					mode_sel = j
			mode_opt.select(mode_sel)
			mode_opt.item_selected.connect(func(sel_idx: int) -> void:
				if _is_rebuilding:
					return
				pat.transform_hp_mp_mode = mode_opt.get_item_id(sel_idx)
				_mark_dirty()
			)
			tr_row.add_child(mode_opt)

		# 行動対象が「汎用条件を満たした対象のうちランダム」のときの条件ID選択
		if pat.target_strategy == EnemyActionPattern.TARGET_STRATEGY_CONDITION_RANDOM:
			var tc_row := HBoxContainer.new()
			tc_row.add_theme_constant_override("separation", 8)
			card_vb.add_child(tc_row)

			var tc_lbl := Label.new()
			tc_lbl.text = "対象判定の汎用条件:"
			tc_row.add_child(tc_lbl)

			var tc_opt := OptionButton.new()
			_configure_wrapping_option_button(tc_opt, true)
			var tc_ids := PackedStringArray([""])
			tc_opt.add_item("（条件未指定：生存対象からランダム）", 0)
			var tc_sel := 0
			for j in range(cond_entries.size()):
				var cid: String = cond_entries[j]["id"]
				tc_ids.push_back(cid)
				tc_opt.add_item("%s (%s)" % [cond_entries[j]["name"], cid], j + 1)
				if cid == pat.target_condition_id:
					tc_sel = j + 1
			tc_opt.select(tc_sel)
			tc_opt.item_selected.connect(func(sel_idx: int) -> void:
				if _is_rebuilding:
					return
				if sel_idx >= 0 and sel_idx < tc_ids.size():
					pat.target_condition_id = tc_ids[sel_idx]
					_mark_dirty()
			)
			tc_row.add_child(tc_opt)

		# 条件リスト（AND）
		_build_enemy_pattern_conditions_ui(card_vb, pat, cond_entries)


func _build_enemy_pattern_conditions_ui(parent: VBoxContainer, pat: EnemyActionPattern, cond_entries: Array) -> void:
	var cond_hdr := HBoxContainer.new()
	cond_hdr.add_theme_constant_override("separation", 8)
	parent.add_child(cond_hdr)

	var cond_title := Label.new()
	cond_title.text = "条件（すべて満たすと成立／空なら常時成立）:"
	_configure_wrapping_label(cond_title)
	cond_title.add_theme_font_size_override("font_size", 13)
	cond_title.modulate = Color(0.78, 0.88, 0.98)
	cond_hdr.add_child(cond_title)

	var add_cond_btn := Button.new()
	add_cond_btn.text = "条件を追加"
	add_cond_btn.pressed.connect(func() -> void:
		var c := EnemyActionCondition.new()
		c.condition_type = EnemyActionCondition.ENEMY_COND_HP_RATE
		c.target_scope = EnemyActionCondition.ENEMY_COND_SCOPE_SELF
		c.min_rate = 0.0
		c.max_rate = 0.5
		var arr: Array = pat.conditions.duplicate()
		arr.append(c)
		pat.conditions = arr
		_mark_dirty()
		call_deferred("_rebuild_battler_detail")
	)
	cond_hdr.add_child(add_cond_btn)

	var cond_list: Array = pat.conditions
	if cond_list.is_empty():
		return

	var cond_type_items := [
		{ "id": EnemyActionCondition.ENEMY_COND_HP_RATE, "label": "HP条件" },
		{ "id": EnemyActionCondition.ENEMY_COND_MP_RATE, "label": "MP条件" },
		{ "id": EnemyActionCondition.ENEMY_COND_TP_RATE, "label": "TP条件" },
		{ "id": EnemyActionCondition.ENEMY_COND_GENERIC, "label": "汎用条件判定" },
		{ "id": EnemyActionCondition.ENEMY_COND_MULTI_ACTION, "label": "複数行動条件" },
		{ "id": EnemyActionCondition.ENEMY_COND_PARTY_LEVEL, "label": "パーティレベル条件" },
		{ "id": EnemyActionCondition.ENEMY_COND_TURN, "label": "ターン数条件" },
	]
	var scope_5_items := [
		{ "id": EnemyActionCondition.ENEMY_COND_SCOPE_SELF, "label": "自分" },
		{ "id": EnemyActionCondition.ENEMY_COND_SCOPE_SINGLE_FOE, "label": "敵側1人" },
		{ "id": EnemyActionCondition.ENEMY_COND_SCOPE_SINGLE_ALLY, "label": "味方側1人" },
		{ "id": EnemyActionCondition.ENEMY_COND_SCOPE_ALL_FOES, "label": "敵側全体" },
		{ "id": EnemyActionCondition.ENEMY_COND_SCOPE_ALL_ALLIES, "label": "味方側全体" },
	]
	var scope_3_items := [
		{ "id": EnemyActionCondition.ENEMY_COND_SCOPE_SELF, "label": "自分" },
		{ "id": EnemyActionCondition.ENEMY_COND_SCOPE_SINGLE_FOE, "label": "敵側1人" },
		{ "id": EnemyActionCondition.ENEMY_COND_SCOPE_SINGLE_ALLY, "label": "味方側1人" },
	]
	var party_lv_modes := [
		{ "id": EnemyActionCondition.PARTY_LEVEL_MODE_RANGE, "label": "設定値A～Bの範囲内" },
		{ "id": EnemyActionCondition.PARTY_LEVEL_MODE_STRONGER, "label": "自分より強い(割合)" },
		{ "id": EnemyActionCondition.PARTY_LEVEL_MODE_WEAKER, "label": "自分より弱い(割合)" },
	]

	for ci in range(cond_list.size()):
		var c: EnemyActionCondition = cond_list[ci]
		if c == null:
			continue

		var row := HFlowContainer.new()
		row.add_theme_constant_override("h_separation", 6)
		row.add_theme_constant_override("v_separation", 4)
		parent.add_child(row)

		var type_opt := OptionButton.new()
		type_opt.custom_minimum_size = Vector2(130, 0)
		_configure_wrapping_option_button(type_opt, false)
		var type_sel := 0
		for j in range(cond_type_items.size()):
			type_opt.add_item(cond_type_items[j]["label"], cond_type_items[j]["id"])
			if int(cond_type_items[j]["id"]) == c.condition_type:
				type_sel = j
		type_opt.select(type_sel)
		type_opt.item_selected.connect(func(sel_idx: int) -> void:
			if _is_rebuilding:
				return
			c.condition_type = type_opt.get_item_id(sel_idx)
			if c.condition_type == EnemyActionCondition.ENEMY_COND_GENERIC:
				if c.target_scope > EnemyActionCondition.ENEMY_COND_SCOPE_SINGLE_ALLY:
					c.target_scope = EnemyActionCondition.ENEMY_COND_SCOPE_SELF
				if c.generic_condition_id.is_empty() and not cond_entries.is_empty():
					c.generic_condition_id = cond_entries[0]["id"]
			_mark_dirty()
			call_deferred("_rebuild_battler_detail")
		)
		row.add_child(type_opt)

		if c.condition_type in [
			EnemyActionCondition.ENEMY_COND_HP_RATE,
			EnemyActionCondition.ENEMY_COND_MP_RATE,
			EnemyActionCondition.ENEMY_COND_TP_RATE,
		]:
			var sc_opt := OptionButton.new()
			var sc_sel := 0
			for j in range(scope_5_items.size()):
				sc_opt.add_item(scope_5_items[j]["label"], scope_5_items[j]["id"])
				if int(scope_5_items[j]["id"]) == c.target_scope:
					sc_sel = j
			sc_opt.select(sc_sel)
			sc_opt.item_selected.connect(func(sel_idx: int) -> void:
				if _is_rebuilding:
					return
				c.target_scope = sc_opt.get_item_id(sel_idx)
				_mark_dirty()
			)
			row.add_child(sc_opt)

			var a_lbl := Label.new()
			a_lbl.text = "割合A:"
			row.add_child(a_lbl)

			var a_spin := SpinBox.new()
			a_spin.min_value = 0.0
			a_spin.max_value = 1.0
			a_spin.step = 0.01
			a_spin.custom_minimum_size = Vector2(78, 0)
			a_spin.value = c.min_rate
			a_spin.value_changed.connect(func(v: float) -> void:
				if _is_rebuilding:
					return
				c.min_rate = v
				_mark_dirty()
			)
			row.add_child(a_spin)

			var tilde := Label.new()
			tilde.text = "～ B:"
			row.add_child(tilde)

			var b_spin := SpinBox.new()
			b_spin.min_value = 0.0
			b_spin.max_value = 1.0
			b_spin.step = 0.01
			b_spin.custom_minimum_size = Vector2(78, 0)
			b_spin.value = c.max_rate
			b_spin.value_changed.connect(func(v: float) -> void:
				if _is_rebuilding:
					return
				c.max_rate = v
				_mark_dirty()
			)
			row.add_child(b_spin)

		elif c.condition_type == EnemyActionCondition.ENEMY_COND_GENERIC:
			var sc_opt := OptionButton.new()
			var sc_sel := 0
			for j in range(scope_3_items.size()):
				sc_opt.add_item(scope_3_items[j]["label"], scope_3_items[j]["id"])
				if int(scope_3_items[j]["id"]) == c.target_scope:
					sc_sel = j
			sc_opt.select(sc_sel)
			sc_opt.item_selected.connect(func(sel_idx: int) -> void:
				if _is_rebuilding:
					return
				c.target_scope = sc_opt.get_item_id(sel_idx)
				_mark_dirty()
			)
			row.add_child(sc_opt)

			var gc_opt := OptionButton.new()
			_configure_wrapping_option_button(gc_opt, true)
			var gc_ids := PackedStringArray()
			var gc_sel := 0
			for j in range(cond_entries.size()):
				var cid: String = cond_entries[j]["id"]
				gc_ids.push_back(cid)
				gc_opt.add_item("%s (%s)" % [cond_entries[j]["name"], cid], j)
				if cid == c.generic_condition_id:
					gc_sel = j
			if not gc_ids.is_empty():
				gc_opt.select(gc_sel)
				if c.generic_condition_id.is_empty():
					c.generic_condition_id = gc_ids[gc_sel]
			else:
				gc_opt.add_item("（汎用条件DBが空です）", 0)
			gc_opt.item_selected.connect(func(sel_idx: int) -> void:
				if _is_rebuilding:
					return
				if sel_idx >= 0 and sel_idx < gc_ids.size():
					c.generic_condition_id = gc_ids[sel_idx]
					_mark_dirty()
			)
			row.add_child(gc_opt)

		elif c.condition_type == EnemyActionCondition.ENEMY_COND_MULTI_ACTION:
			var ma_lbl := Label.new()
			ma_lbl.text = "何回目の行動か (0=回数不問で常に成立):"
			row.add_child(ma_lbl)

			var ma_spin := SpinBox.new()
			ma_spin.min_value = 0
			ma_spin.max_value = 99
			ma_spin.step = 1
			ma_spin.rounded = true
			ma_spin.custom_minimum_size = Vector2(80, 0)
			ma_spin.value = c.action_index
			ma_spin.value_changed.connect(func(v: float) -> void:
				if _is_rebuilding:
					return
				c.action_index = int(round(v))
				_mark_dirty()
			)
			row.add_child(ma_spin)

		elif c.condition_type == EnemyActionCondition.ENEMY_COND_PARTY_LEVEL:
			var pm_opt := OptionButton.new()
			var pm_sel := 0
			for j in range(party_lv_modes.size()):
				pm_opt.add_item(party_lv_modes[j]["label"], party_lv_modes[j]["id"])
				if int(party_lv_modes[j]["id"]) == c.party_level_mode:
					pm_sel = j
			pm_opt.select(pm_sel)
			pm_opt.item_selected.connect(func(sel_idx: int) -> void:
				if _is_rebuilding:
					return
				c.party_level_mode = pm_opt.get_item_id(sel_idx)
				_mark_dirty()
				call_deferred("_rebuild_battler_detail")
			)
			row.add_child(pm_opt)

			if c.party_level_mode == EnemyActionCondition.PARTY_LEVEL_MODE_RANGE:
				var lva_lbl := Label.new()
				lva_lbl.text = "A:"
				row.add_child(lva_lbl)

				var lva_spin := SpinBox.new()
				lva_spin.min_value = 1
				lva_spin.max_value = 999
				lva_spin.step = 1
				lva_spin.rounded = true
				lva_spin.custom_minimum_size = Vector2(76, 0)
				lva_spin.value = c.level_min
				lva_spin.value_changed.connect(func(v: float) -> void:
					if _is_rebuilding:
						return
					c.level_min = int(round(v))
					_mark_dirty()
				)
				row.add_child(lva_spin)

				var lvb_lbl := Label.new()
				lvb_lbl.text = "～ B:"
				row.add_child(lvb_lbl)

				var lvb_spin := SpinBox.new()
				lvb_spin.min_value = 1
				lvb_spin.max_value = 999
				lvb_spin.step = 1
				lvb_spin.rounded = true
				lvb_spin.custom_minimum_size = Vector2(76, 0)
				lvb_spin.value = c.level_max
				lvb_spin.value_changed.connect(func(v: float) -> void:
					if _is_rebuilding:
						return
					c.level_max = int(round(v))
					_mark_dirty()
				)
				row.add_child(lvb_spin)
			else:
				var dr_lbl := Label.new()
				dr_lbl.text = "比較割合 (例:0.2=20%差):"
				row.add_child(dr_lbl)

				var dr_spin := SpinBox.new()
				dr_spin.min_value = 0.0
				dr_spin.max_value = 10.0
				dr_spin.step = 0.01
				dr_spin.custom_minimum_size = Vector2(82, 0)
				dr_spin.value = c.level_diff_rate
				dr_spin.value_changed.connect(func(v: float) -> void:
					if _is_rebuilding:
						return
					c.level_diff_rate = v
					_mark_dirty()
				)
				row.add_child(dr_spin)

		elif c.condition_type == EnemyActionCondition.ENEMY_COND_TURN:
			var ta_lbl := Label.new()
			ta_lbl.text = "ターン = A:"
			row.add_child(ta_lbl)

			var ta_spin := SpinBox.new()
			ta_spin.min_value = 1
			ta_spin.max_value = 999
			ta_spin.step = 1
			ta_spin.rounded = true
			ta_spin.custom_minimum_size = Vector2(76, 0)
			ta_spin.value = c.turn_start
			ta_spin.value_changed.connect(func(v: float) -> void:
				if _is_rebuilding:
					return
				c.turn_start = int(round(v))
				_mark_dirty()
			)
			row.add_child(ta_spin)

			var tb_lbl := Label.new()
			tb_lbl.text = "+ B:"
			row.add_child(tb_lbl)

			var tb_spin := SpinBox.new()
			tb_spin.min_value = 0
			tb_spin.max_value = 999
			tb_spin.step = 1
			tb_spin.rounded = true
			tb_spin.custom_minimum_size = Vector2(76, 0)
			tb_spin.value = c.turn_step
			tb_spin.value_changed.connect(func(v: float) -> void:
				if _is_rebuilding:
					return
				c.turn_step = int(round(v))
				_mark_dirty()
			)
			row.add_child(tb_spin)

			var alpha_lbl := Label.new()
			alpha_lbl.text = "× α (α≧0)"
			row.add_child(alpha_lbl)

		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if c.condition_type != EnemyActionCondition.ENEMY_COND_GENERIC:
			row.add_child(spacer)

		var del_c_btn := Button.new()
		del_c_btn.text = "削除"
		var c_idx := ci
		del_c_btn.pressed.connect(func() -> void:
			var arr: Array = pat.conditions.duplicate()
			if c_idx >= 0 and c_idx < arr.size():
				arr.remove_at(c_idx)
				pat.conditions = arr
				_mark_dirty()
				call_deferred("_rebuild_battler_detail")
		)
		row.add_child(del_c_btn)


func _build_learnable_skills_section(parent: VBoxContainer, b: BattlerData) -> void:
	var header_row := HBoxContainer.new()
	parent.add_child(header_row)

	var header := Label.new()
	header.text = "■ 味方習得スキル（習得レベル 1以下=常時使用可能）"
	_configure_wrapping_label(header)
	header.add_theme_color_override("font_color", Color(0.45, 0.78, 0.98))
	header_row.add_child(header)

	var add_btn := Button.new()
	add_btn.text = "習得スキルを追加"
	add_btn.pressed.connect(func() -> void:
		var entry := SkillLearnEntry.new()
		var sk_entries := _get_skill_entries()
		if not sk_entries.is_empty():
			entry.skill_id = sk_entries[0]["id"]
		entry.learn_level = 1
		var arr: Array = b.learnable_skills.duplicate()
		arr.append(entry)
		b.learnable_skills = arr
		_mark_dirty()
		call_deferred("_rebuild_battler_detail")
	)
	header_row.add_child(add_btn)

	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	panel.add_child(vbox)

	var entries: Array = b.learnable_skills
	if entries.is_empty():
		var empty := Label.new()
		empty.text = "（設定なし）"
		vbox.add_child(empty)
		return

	var sk_entries := _get_skill_entries()
	for i in range(entries.size()):
		var entry: SkillLearnEntry = entries[i]
		if entry == null:
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		vbox.add_child(row)

		var opt := OptionButton.new()
		_configure_wrapping_option_button(opt, true)
		var ids := PackedStringArray()
		var sel := 0
		for j in range(sk_entries.size()):
			var sid: String = sk_entries[j]["id"]
			ids.push_back(sid)
			opt.add_item("%s (%s)" % [sk_entries[j]["name"], sid], j)
			if sid == entry.skill_id:
				sel = j
		if not ids.is_empty():
			opt.select(sel)
		opt.item_selected.connect(func(sel_idx: int) -> void:
			if _is_rebuilding:
				return
			if sel_idx >= 0 and sel_idx < ids.size():
				entry.skill_id = ids[sel_idx]
				_mark_dirty()
		)
		row.add_child(opt)

		var lv_lbl := Label.new()
		lv_lbl.text = "習得Lv(<=1常時)"
		row.add_child(lv_lbl)

		var lv_spin := SpinBox.new()
		lv_spin.min_value = 0
		lv_spin.max_value = 999
		lv_spin.step = 1
		lv_spin.rounded = true
		lv_spin.custom_minimum_size = Vector2(85, 0)
		lv_spin.value = entry.learn_level
		lv_spin.value_changed.connect(func(v: float) -> void:
			if _is_rebuilding:
				return
			entry.learn_level = int(round(v))
			_mark_dirty()
		)
		row.add_child(lv_spin)

		var del_btn := Button.new()
		del_btn.text = "削除"
		var idx_to_del := i
		del_btn.pressed.connect(func() -> void:
			var arr: Array = b.learnable_skills.duplicate()
			if idx_to_del >= 0 and idx_to_del < arr.size():
				arr.remove_at(idx_to_del)
				b.learnable_skills = arr
				_mark_dirty()
				call_deferred("_rebuild_battler_detail")
		)
		row.add_child(del_btn)


func _build_stat_reference_list_section(
		parent: VBoxContainer,
		title: String,
		target: Object,
		prop_name: String,
		rebuild_method: String) -> void:
	var header_row := HBoxContainer.new()
	parent.add_child(header_row)

	var header := Label.new()
	header.text = "■ " + title
	_configure_wrapping_label(header)
	header.add_theme_color_override("font_color", Color(0.45, 0.78, 0.98))
	header_row.add_child(header)

	var add_btn := Button.new()
	add_btn.text = "参照能力値を追加"
	add_btn.pressed.connect(func() -> void:
		var entry := StatReferenceEntry.new()
		entry.stat_type = 1
		entry.multiplier = 1.0
		var arr: Array = target.get(prop_name).duplicate()
		arr.append(entry)
		target.set(prop_name, arr)
		_mark_dirty()
		call_deferred(rebuild_method)
	)
	header_row.add_child(add_btn)

	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	panel.add_child(vbox)

	var entries: Array = target.get(prop_name)
	if entries.is_empty():
		var empty := Label.new()
		empty.text = "（未設定：行動種別・ダメージタイプに応じた標準能力値を自動参照）"
		_configure_wrapping_label(empty)
		vbox.add_child(empty)
		return

	for i in range(entries.size()):
		var entry: StatReferenceEntry = entries[i]
		if entry == null:
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		vbox.add_child(row)

		var opt := OptionButton.new()
		_configure_wrapping_option_button(opt, true)
		var sel := 0
		for j in range(STAT_REFERENCE_OPTIONS.size()):
			opt.add_item(STAT_REFERENCE_OPTIONS[j]["label"], STAT_REFERENCE_OPTIONS[j]["id"])
			if STAT_REFERENCE_OPTIONS[j]["id"] == entry.stat_type:
				sel = j
		opt.select(sel)
		opt.item_selected.connect(func(sel_idx: int) -> void:
			if _is_rebuilding:
				return
			entry.stat_type = opt.get_item_id(sel_idx)
			_mark_dirty()
		)
		row.add_child(opt)

		var m_lbl := Label.new()
		m_lbl.text = "適用倍率"
		row.add_child(m_lbl)

		var m_spin := SpinBox.new()
		m_spin.min_value = -10.0
		m_spin.max_value = 10.0
		m_spin.step = 0.05
		m_spin.custom_minimum_size = Vector2(96, 0)
		m_spin.value = entry.multiplier
		m_spin.value_changed.connect(func(v: float) -> void:
			if _is_rebuilding:
				return
			entry.multiplier = v
			_mark_dirty()
		)
		row.add_child(m_spin)

		var del_btn := Button.new()
		del_btn.text = "削除"
		var idx_to_del := i
		del_btn.pressed.connect(func() -> void:
			var arr: Array = target.get(prop_name).duplicate()
			if idx_to_del >= 0 and idx_to_del < arr.size():
				arr.remove_at(idx_to_del)
				target.set(prop_name, arr)
				_mark_dirty()
				call_deferred(rebuild_method)
		)
		row.add_child(del_btn)


func _add_multiline_text_field_stacked(
		parent_grid: GridContainer,
		label_text: String,
		target: Object,
		prop_name: String,
		placeholder: String = "") -> void:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 3)
	parent_grid.add_child(box)

	var lbl := Label.new()
	lbl.text = label_text
	_configure_wrapping_label(lbl)
	box.add_child(lbl)

	var edit := TextEdit.new()
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.custom_minimum_size = Vector2(0, 76)
	edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	edit.text = str(target.get(prop_name))
	if not placeholder.is_empty():
		edit.placeholder_text = placeholder
	edit.text_changed.connect(func() -> void:
		if _is_rebuilding:
			return
		target.set(prop_name, edit.text)
		_mark_dirty()
	)
	box.add_child(edit)


func _add_full_width_text_field_below_grid(
		grid: GridContainer,
		label_text: String,
		target: Object,
		prop_name: String,
		placeholder: String = "") -> void:
	if grid == null:
		return
	var parent_ctrl := grid.get_parent()
	var container: VBoxContainer = null
	if parent_ctrl is PanelContainer or parent_ctrl is MarginContainer:
		var existing_box := parent_ctrl.get_child(0) as VBoxContainer if parent_ctrl.get_child_count() > 0 else null
		if existing_box == null:
			existing_box = VBoxContainer.new()
			existing_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			existing_box.add_theme_constant_override("separation", 8)
			parent_ctrl.remove_child(grid)
			parent_ctrl.add_child(existing_box)
			existing_box.add_child(grid)
		container = existing_box
	else:
		container = parent_ctrl as VBoxContainer
	if container == null:
		return

	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 3)
	container.add_child(box)

	var lbl := Label.new()
	lbl.text = label_text
	_configure_wrapping_label(lbl)
	box.add_child(lbl)

	var edit := LineEdit.new()
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.text = str(target.get(prop_name))
	if not placeholder.is_empty():
		edit.placeholder_text = placeholder
	edit.text_changed.connect(func(new_text: String) -> void:
		if _is_rebuilding:
			return
		target.set(prop_name, new_text)
		_mark_dirty()
	)
	box.add_child(edit)


func _add_text_field_stacked(
		parent_grid: GridContainer,
		label_text: String,
		target: Object,
		prop_name: String,
		on_changed: Callable = Callable(),
		placeholder: String = "") -> void:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 3)
	parent_grid.add_child(box)

	var lbl := Label.new()
	lbl.text = label_text
	_configure_wrapping_label(lbl)
	box.add_child(lbl)

	var edit := LineEdit.new()
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.text = str(target.get(prop_name))
	if not placeholder.is_empty():
		edit.placeholder_text = placeholder
	edit.text_changed.connect(func(new_text: String) -> void:
		if _is_rebuilding:
			return
		target.set(prop_name, new_text)
		_mark_dirty()
		if on_changed.is_valid():
			on_changed.call()
	)
	box.add_child(edit)


func _add_string_option_field_stacked(
		parent_grid: GridContainer,
		label_text: String,
		target: Object,
		prop_name: String,
		entries: Array,
		empty_label: String = "なし",
		unconditional_on_value: String = "",
		unconditional_on_label: String = "無条件ON") -> void:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 3)
	parent_grid.add_child(box)

	var lbl := Label.new()
	lbl.text = label_text
	_configure_wrapping_label(lbl)
	box.add_child(lbl)

	var opt := OptionButton.new()
	_configure_wrapping_option_button(opt, true)
	var current_id: String = str(target.get(prop_name))
	var ids: PackedStringArray = PackedStringArray([""])
	opt.add_item(empty_label, 0)
	var sel := 0
	var next_idx := 1
	if not unconditional_on_value.is_empty():
		ids.push_back(unconditional_on_value)
		opt.add_item(unconditional_on_label, next_idx)
		if current_id == unconditional_on_value:
			sel = next_idx
		next_idx += 1
	for i in range(entries.size()):
		var eid: String = str(entries[i].get("id", ""))
		var raw_name: Variant = entries[i].get("name", entries[i].get("label", ""))
		var ename: String = "" if raw_name == null else str(raw_name).strip_edges()
		ids.push_back(eid)
		var item_label: String = "%s (%s)" % [ename, eid] if not ename.is_empty() else (eid if not eid.is_empty() else empty_label)
		opt.add_item(item_label, next_idx)
		if eid == current_id:
			sel = next_idx
		next_idx += 1
	opt.select(sel)
	opt.item_selected.connect(func(idx: int) -> void:
		if _is_rebuilding:
			return
		if idx >= 0 and idx < ids.size():
			target.set(prop_name, ids[idx])
			_mark_dirty()
	)
	box.add_child(opt)


func _get_slot_entries() -> Array:
	var list: Array = []
	if _equipment_slot_db != null:
		for sl in _equipment_slot_db.slots:
			if sl != null:
				list.append({ "id": sl.slot_id, "name": sl.display_name })
	return list


func _get_condition_entries() -> Array:
	var list: Array = []
	if _condition_db != null:
		for c in _condition_db.conditions:
			if c != null:
				list.append({ "id": c.condition_id, "name": c.display_name })
	return list


func _get_tag_condition_entries() -> Array:
	var list: Array = []
	if _tag_condition_db != null:
		for tc in _tag_condition_db.tag_conditions:
			if tc != null:
				list.append({ "id": tc.tag_condition_id, "name": tc.display_name })
	return list


func _get_element_entries() -> Array:
	var list: Array = []
	for elem in _element_db.elements:
		if elem != null:
			list.append({ "id": elem.element_id, "name": elem.display_name })
	return list


func _get_status_entries() -> Array:
	var list: Array = []
	for st in _status_db.status_effects:
		if st != null:
			list.append({ "id": st.status_id, "name": st.display_name })
	return list


func _get_debuff_status_entries() -> Array:
	var list: Array = []
	for st in _status_db.status_effects:
		if st != null and st.is_debuff:
			list.append({ "id": st.status_id, "name": st.display_name })
	return list


func _get_skill_entries() -> Array:
	var list: Array = []
	for s in _skill_db.skills:
		if s != null:
			list.append({ "id": s.skill_id, "name": s.display_name })
	return list


func _get_passive_skill_entries() -> Array:
	var list: Array = []
	if _skill_db != null:
		for s in _skill_db.skills:
			if s != null and s.action_type == SkillData.ACTION_TYPE_PASSIVE:
				list.append({ "id": s.skill_id, "name": s.display_name })
	return list


func _get_active_skill_entries() -> Array:
	var list: Array = []
	if _skill_db != null:
		for s in _skill_db.skills:
			if s != null and s.action_type != SkillData.ACTION_TYPE_PASSIVE:
				list.append({ "id": s.skill_id, "name": s.display_name })
	return list


func _get_enemy_battler_entries() -> Array:
	var list: Array = []
	if _battler_db != null:
		for bt in _battler_db.battlers:
			if bt != null and not bt.is_ally:
				list.append({ "id": bt.battler_id, "name": bt.display_name })
	return list


func _get_item_skill_entries() -> Array:
	var list: Array = []
	if _skill_db != null:
		for s in _skill_db.skills:
			if s != null and s.action_type == 7:
				list.append({ "id": s.skill_id, "name": s.display_name })
	return list


func _get_normal_and_passive_skill_entries() -> Array:
	var list: Array = []
	if _skill_db != null:
		for s in _skill_db.skills:
			if s != null and s.action_type != 7:
				list.append({ "id": s.skill_id, "name": s.display_name })
	return list


func _get_non_passive_non_item_skill_entries() -> Array:
	var list: Array = []
	if _skill_db != null:
		for s in _skill_db.skills:
			if s != null and s.action_type != SkillData.ACTION_TYPE_PASSIVE and s.action_type != 7:
				list.append({ "id": s.skill_id, "name": s.display_name })
	return list


func _get_equipment_entries() -> Array:
	var list: Array = []
	if _equipment_db != null:
		for eq in _equipment_db.equipments:
			if eq != null:
				list.append({ "id": eq.equipment_id, "name": eq.display_name })
	return list


func _build_drop_item_list_section(
		parent: VBoxContainer,
		title: String,
		obj: Object,
		prop_name: String,
		show_disable_steal_bonus: bool,
		rebuild_method: String) -> void:
	var header := Label.new()
	header.text = "■ " + title
	_configure_wrapping_label(header)
	header.add_theme_color_override("font_color", Color(0.45, 0.78, 0.98))
	parent.add_child(header)

	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	panel.add_child(vb)

	var entries: Array = obj.get(prop_name)
	var item_entries := _get_item_skill_entries()
	var equip_entries := _get_equipment_entries()

	for i in range(entries.size()):
		var entry: DropItemEntry = entries[i]
		if entry == null:
			continue
		var card_vb := VBoxContainer.new()
		card_vb.add_theme_constant_override("separation", 4)
		vb.add_child(card_vb)

		var row1 := HBoxContainer.new()
		row1.add_theme_constant_override("separation", 8)
		card_vb.add_child(row1)

		var kind_opt := OptionButton.new()
		kind_opt.add_item("アイテム", DropItemEntry.REWARD_KIND_ITEM)
		kind_opt.add_item("装備", DropItemEntry.REWARD_KIND_EQUIPMENT)
		kind_opt.select(1 if entry.reward_kind == DropItemEntry.REWARD_KIND_EQUIPMENT else 0)
		kind_opt.item_selected.connect(func(sel_idx: int) -> void:
			if _is_rebuilding:
				return
			var next_kind := kind_opt.get_item_id(sel_idx)
			entry.reward_kind = next_kind
			var next_list := equip_entries if next_kind == DropItemEntry.REWARD_KIND_EQUIPMENT else item_entries
			entry.target_id = str(next_list[0]["id"]) if not next_list.is_empty() else ""
			_mark_dirty()
			call_deferred(rebuild_method)
		)
		row1.add_child(kind_opt)

		var target_opt := OptionButton.new()
		_configure_wrapping_option_button(target_opt, true)
		var cand_list := equip_entries if entry.reward_kind == DropItemEntry.REWARD_KIND_EQUIPMENT else item_entries
		var sel_idx := 0
		for j in range(cand_list.size()):
			var it = cand_list[j]
			target_opt.add_item("%s (%s)" % [it["name"], it["id"]], j)
			target_opt.set_item_metadata(j, it["id"])
			if str(it["id"]) == entry.target_id:
				sel_idx = j
		if not cand_list.is_empty():
			target_opt.select(sel_idx)
			if entry.target_id.is_empty():
				entry.target_id = str(cand_list[sel_idx]["id"])
		target_opt.item_selected.connect(func(idx: int) -> void:
			if _is_rebuilding:
				return
			entry.target_id = str(target_opt.get_item_metadata(idx))
			_mark_dirty()
		)
		row1.add_child(target_opt)

		var del_btn := Button.new()
		del_btn.text = "削除"
		var row_idx := i
		del_btn.pressed.connect(func() -> void:
			var arr: Array = obj.get(prop_name).duplicate()
			if row_idx >= 0 and row_idx < arr.size():
				arr.remove_at(row_idx)
				obj.set(prop_name, arr)
				_mark_dirty()
				call_deferred(rebuild_method)
		)
		row1.add_child(del_btn)

		var row2 := HBoxContainer.new()
		row2.add_theme_constant_override("separation", 8)
		card_vb.add_child(row2)

		var num_lbl := Label.new()
		num_lbl.text = "確率分子:"
		row2.add_child(num_lbl)

		var num_spin := SpinBox.new()
		num_spin.min_value = 0
		num_spin.max_value = 1000000
		num_spin.step = 1
		num_spin.value = entry.chance_numerator
		num_spin.value_changed.connect(func(val: float) -> void:
			if _is_rebuilding:
				return
			entry.chance_numerator = int(val)
			_mark_dirty()
		)
		row2.add_child(num_spin)

		var slash_lbl := Label.new()
		slash_lbl.text = "/ 分母:"
		row2.add_child(slash_lbl)

		var den_spin := SpinBox.new()
		den_spin.min_value = 1
		den_spin.max_value = 1000000
		den_spin.step = 1
		den_spin.value = entry.chance_denominator
		den_spin.value_changed.connect(func(val: float) -> void:
			if _is_rebuilding:
				return
			entry.chance_denominator = int(val)
			_mark_dirty()
		)
		row2.add_child(den_spin)

		if show_disable_steal_bonus:
			var dis_cb := CheckBox.new()
			dis_cb.text = "盗むスキル追加個数無効"
			dis_cb.button_pressed = entry.disable_steal_bonus_count
			dis_cb.toggled.connect(func(pressed: bool) -> void:
				if _is_rebuilding:
					return
				entry.disable_steal_bonus_count = pressed
				_mark_dirty()
			)
			row2.add_child(dis_cb)

	var add_btn := Button.new()
	add_btn.text = "+ エントリを追加"
	add_btn.pressed.connect(func() -> void:
		var arr: Array = obj.get(prop_name).duplicate()
		var ne := DropItemEntry.new()
		if not item_entries.is_empty():
			ne.reward_kind = DropItemEntry.REWARD_KIND_ITEM
			ne.target_id = str(item_entries[0]["id"])
		elif not equip_entries.is_empty():
			ne.reward_kind = DropItemEntry.REWARD_KIND_EQUIPMENT
			ne.target_id = str(equip_entries[0]["id"])
		ne.chance_numerator = 1
		ne.chance_denominator = 4
		arr.append(ne)
		obj.set(prop_name, arr)
		_mark_dirty()
		call_deferred(rebuild_method)
	)
	vb.add_child(add_btn)


func _get_flag_entries() -> Array:
	var list: Array = []
	if _flag_name_db != null:
		for e in _flag_name_db.entries:
			if e != null:
				list.append({ "id": e.key_id, "name": e.display_name })
	return list


func _get_int_var_entries() -> Array:
	var list: Array = []
	if _int_var_name_db != null:
		for e in _int_var_name_db.entries:
			if e != null:
				list.append({ "id": e.key_id, "name": e.display_name })
	return list


func _ensure_charachip_picker_dialog() -> CharachipPickerDialog:
	if _charachip_picker_dialog == null:
		_charachip_picker_dialog = CharachipPickerDialog.new()
		add_child(_charachip_picker_dialog)
	return _charachip_picker_dialog


func _ensure_enemy_graphic_picker_dialog() -> _EnemyGraphicPickerDialog:
	if _enemy_graphic_picker_dialog == null:
		_enemy_graphic_picker_dialog = _EnemyGraphicPickerDialog.new()
		add_child(_enemy_graphic_picker_dialog)
	return _enemy_graphic_picker_dialog


func _ensure_icon_pattern_picker_dialog() -> _IconPatternPickerDialog:
	if _icon_pattern_picker_dialog == null:
		_icon_pattern_picker_dialog = _IconPatternPickerDialog.new()
		add_child(_icon_pattern_picker_dialog)
	return _icon_pattern_picker_dialog


func _add_icon_reference_section(parent_box: VBoxContainer, target: Object) -> void:
	if parent_box == null or target == null:
		return
	var sec_grid := _create_section_grid(parent_box, "アイコン参照設定（アイコン設定ID ＋ パターン番号）", 1)

	var hbox := HBoxContainer.new()
	hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_theme_constant_override("separation", 10)
	sec_grid.add_child(hbox)

	var left_vb := VBoxContainer.new()
	left_vb.add_theme_constant_override("separation", 2)
	hbox.add_child(left_vb)

	var preview_panel := PanelContainer.new()
	preview_panel.custom_minimum_size = Vector2(44, 44)
	var p_sb := StyleBoxFlat.new()
	p_sb.bg_color = Color(0.10, 0.12, 0.18, 1.0)
	p_sb.border_color = Color(0.38, 0.50, 0.72, 0.9)
	p_sb.set_border_width_all(1)
	p_sb.set_corner_radius_all(4)
	preview_panel.add_theme_stylebox_override("panel", p_sb)
	left_vb.add_child(preview_panel)

	var preview_center := CenterContainer.new()
	preview_panel.add_child(preview_center)

	var preview_tex := TextureRect.new()
	preview_tex.custom_minimum_size = Vector2(36, 36)
	preview_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	preview_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview_center.add_child(preview_tex)

	var preview_status_lbl := Label.new()
	preview_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preview_status_lbl.add_theme_font_size_override("font_size", 10)
	preview_status_lbl.modulate = Color(0.74, 0.84, 0.96)
	left_vb.add_child(preview_status_lbl)

	var right_vb := VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.add_theme_constant_override("separation", 6)
	hbox.add_child(right_vb)

	var row1 := HBoxContainer.new()
	row1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row1.add_theme_constant_override("separation", 6)
	right_vb.add_child(row1)

	var set_lbl := Label.new()
	set_lbl.text = "アイコン設定"
	set_lbl.custom_minimum_size = Vector2(96, 0)
	_configure_wrapping_label(set_lbl, false)
	row1.add_child(set_lbl)

	var set_opt := OptionButton.new()
	_configure_wrapping_option_button(set_opt, true)
	set_opt.add_item("（アイコンなし / -1）", 0)
	set_opt.set_item_metadata(0, -1)

	var cur_set_id: int = int(target.get("icon_set_id"))
	var cur_pat_idx: int = maxi(0, int(target.get("icon_pattern_index")))
	var sel_opt_idx := 0
	if _icon_set_db != null:
		for entry: IconSetData in _icon_set_db.icon_sets:
			if entry == null:
				continue
			var oi := set_opt.item_count
			set_opt.add_item("[ID:%d] %s (%dx%d)" % [entry.icon_set_id, entry.display_name, entry.h_frames, entry.v_frames], oi)
			set_opt.set_item_metadata(oi, entry.icon_set_id)
			if entry.icon_set_id == cur_set_id:
				sel_opt_idx = oi
	if cur_set_id >= 0 and sel_opt_idx == 0:
		var missing_oi := set_opt.item_count
		set_opt.add_item("[ID:%d] (未登録 / 削除済み)" % cur_set_id, missing_oi)
		set_opt.set_item_metadata(missing_oi, cur_set_id)
		sel_opt_idx = missing_oi
	set_opt.select(sel_opt_idx)
	row1.add_child(set_opt)

	var row2 := HBoxContainer.new()
	row2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row2.add_theme_constant_override("separation", 6)
	right_vb.add_child(row2)

	var pat_lbl := Label.new()
	pat_lbl.text = "パターン番号"
	pat_lbl.custom_minimum_size = Vector2(96, 0)
	_configure_wrapping_label(pat_lbl, false)
	row2.add_child(pat_lbl)

	var pat_spin := SpinBox.new()
	pat_spin.min_value = 0
	pat_spin.max_value = 999999
	pat_spin.step = 1
	pat_spin.rounded = true
	pat_spin.custom_minimum_size = Vector2(88, 0)
	pat_spin.value = cur_pat_idx
	row2.add_child(pat_spin)

	var pick_btn := Button.new()
	pick_btn.text = "視覚選択..."
	row2.add_child(pick_btn)

	var clear_btn := Button.new()
	clear_btn.text = "なし"
	row2.add_child(clear_btn)

	var syncing := [false]
	var update_preview := func() -> void:
		var sid := int(target.get("icon_set_id"))
		var pidx := maxi(0, int(target.get("icon_pattern_index")))
		if is_instance_valid(pat_spin):
			pat_spin.editable = (sid >= 0)
		var atlas := _IconGraphicHelper.get_icon_atlas_texture(_icon_set_db, sid, pidx)
		if is_instance_valid(preview_tex):
			preview_tex.texture = atlas
		if is_instance_valid(preview_status_lbl):
			if sid < 0:
				preview_status_lbl.text = "なし"
			elif atlas == null:
				preview_status_lbl.text = "無効/範囲外"
			else:
				preview_status_lbl.text = "#%d" % pidx

	update_preview.call()

	set_opt.item_selected.connect(func(idx: int) -> void:
		if _is_rebuilding or syncing[0]:
			return
		var picked_sid := int(set_opt.get_item_metadata(idx))
		target.set("icon_set_id", picked_sid)
		update_preview.call()
		_mark_dirty()
	)
	pat_spin.value_changed.connect(func(v: float) -> void:
		if _is_rebuilding or syncing[0]:
			return
		target.set("icon_pattern_index", int(round(v)))
		update_preview.call()
		_mark_dirty()
	)

	var open_picker := func() -> void:
		var picker := _ensure_icon_pattern_picker_dialog()
		picker.open_picker(_icon_set_db, int(target.get("icon_set_id")), int(target.get("icon_pattern_index")), func(picked_sid: int, picked_pat: int) -> void:
			target.set("icon_set_id", picked_sid)
			target.set("icon_pattern_index", picked_pat)
			syncing[0] = true
			if is_instance_valid(set_opt):
				var match_i := 0
				for oi in range(set_opt.item_count):
					if int(set_opt.get_item_metadata(oi)) == picked_sid:
						match_i = oi
						break
				set_opt.select(match_i)
			if is_instance_valid(pat_spin):
				pat_spin.value = picked_pat
			syncing[0] = false
			update_preview.call()
			_mark_dirty()
		)

	pick_btn.pressed.connect(open_picker)
	CharachipPickerDialog.attach_preview_click(preview_panel, open_picker)
	preview_panel.tooltip_text = "クリックしてアイコンを一覧から選択"

	clear_btn.pressed.connect(func() -> void:
		target.set("icon_set_id", -1)
		target.set("icon_pattern_index", 0)
		syncing[0] = true
		if is_instance_valid(set_opt):
			set_opt.select(0)
		if is_instance_valid(pat_spin):
			pat_spin.value = 0
		syncing[0] = false
		update_preview.call()
		_mark_dirty()
	)


func _build_enemy_graphic_section(parent_box: VBoxContainer, b: BattlerData) -> void:
	var sec_grid := _create_section_grid(parent_box, "敵画像・拡大率・色合い設定（敵のみ・戦闘画面表示用）", 1)

	var hbox := HBoxContainer.new()
	hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_theme_constant_override("separation", 12)
	sec_grid.add_child(hbox)

	# 左ペイン：敵キャラの画像プレビュー（色相・彩度・明度・RGB反映）
	var left_vb := VBoxContainer.new()
	left_vb.add_theme_constant_override("separation", 4)
	hbox.add_child(left_vb)

	var prev_box := CharachipPickerDialog.create_preview_box(Vector2(116, 116))
	var preview_panel: PanelContainer = prev_box["panel"]
	var preview_tex: TextureRect = prev_box["texture_rect"]
	var preview_empty: Label = prev_box["empty_label"]
	left_vb.add_child(preview_panel)

	var prev_hint := Label.new()
	prev_hint.text = "クリックで選択\n(拡大率 ×%.2f)" % _EnemyGraphicHelper.get_enemy_scale(b)
	prev_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prev_hint.add_theme_font_size_override("font_size", 11)
	prev_hint.modulate = Color(0.72, 0.80, 0.92)
	left_vb.add_child(prev_hint)

	# 右ペイン：パス選択 + 色調整UI
	var right_vb := VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.add_theme_constant_override("separation", 6)
	hbox.add_child(right_vb)

	var opt := OptionButton.new()
	_configure_wrapping_option_button(opt, true)
	opt.add_item("（未指定）", 0)
	var paths := _EnemyGraphicHelper.list_enemy_graphic_paths("all")
	var current_path := str(b.enemy_graphic_path)
	if not current_path.is_empty() and not paths.has(current_path):
		paths.push_back(current_path)
	var sel_idx := 0
	for i in range(paths.size()):
		var p: String = paths[i]
		opt.add_item(_EnemyGraphicHelper.format_asset_display_name(p), i + 1)
		opt.set_item_metadata(i + 1, p)
		if p == current_path:
			sel_idx = i + 1
	opt.select(sel_idx)

	var le := LineEdit.new()
	le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	le.placeholder_text = "res://...（直接入力可）"
	le.text = current_path

	var update_preview := func(img_path: String) -> void:
		if is_instance_valid(prev_hint):
			prev_hint.text = "クリックで選択\n(拡大率 ×%.2f)" % _EnemyGraphicHelper.get_enemy_scale(b)
		if not is_instance_valid(preview_tex) or not is_instance_valid(preview_empty):
			return
		var trimmed := img_path.strip_edges()
		if trimmed.is_empty():
			preview_tex.texture = null
			preview_tex.visible = false
			preview_tex.material = null
			preview_empty.text = "未指定"
			preview_empty.visible = true
			return
		var tex := _EnemyGraphicHelper.load_enemy_texture(trimmed)
		if tex != null:
			preview_tex.texture = tex
			preview_tex.visible = true
			preview_empty.visible = false
			_EnemyGraphicHelper.apply_color_material(preview_tex, b)
		else:
			preview_tex.texture = null
			preview_tex.visible = false
			preview_tex.material = null
			preview_empty.text = "読込不可"
			preview_empty.visible = true

	var color_controls_ref: Array = [{}]

	var open_picker := func() -> void:
		var picker := _ensure_enemy_graphic_picker_dialog()
		var cur_p := str(b.enemy_graphic_path).strip_edges()
		var cur_colors := _EnemyGraphicHelper.get_color_params_from_battler(b)
		var on_picked := func(picked_path: String, picked_colors: Dictionary) -> void:
			b.enemy_graphic_path = picked_path
			_EnemyGraphicHelper.apply_color_params_to_battler(b, picked_colors)
			if is_instance_valid(le):
				le.text = picked_path
			if is_instance_valid(opt):
				var matched := 0
				if not picked_path.is_empty():
					for idx_i in range(1, opt.item_count):
						if str(opt.get_item_metadata(idx_i)) == picked_path:
							matched = idx_i
							break
					if matched == 0:
						matched = opt.item_count
						opt.add_item(_EnemyGraphicHelper.format_asset_display_name(picked_path), matched)
						opt.set_item_metadata(matched, picked_path)
				opt.select(matched)
			var cc: Dictionary = color_controls_ref[0]
			if cc.has("set_params"):
				(cc["set_params"] as Callable).call(picked_colors)
			update_preview.call(picked_path)
			_mark_dirty()
		picker.open_picker(
			cur_p,
			cur_colors,
			true,
			"敵画像・色合い選択",
			on_picked
		)

	CharachipPickerDialog.attach_preview_click(preview_panel, open_picker)
	preview_panel.tooltip_text = "クリックして敵画像・色合い選択ウィンドウを開きます"

	var opt_row := HBoxContainer.new()
	opt_row.add_theme_constant_override("separation", 6)
	right_vb.add_child(opt_row)
	opt_row.add_child(opt)

	var pick_btn := Button.new()
	pick_btn.text = "選択..."
	pick_btn.tooltip_text = "敵画像と色相・色合いを見ながら選べる選択ウィンドウを開きます"
	pick_btn.pressed.connect(open_picker)
	opt_row.add_child(pick_btn)

	right_vb.add_child(le)

	var cc := _EnemyGraphicHelper.create_color_controls(
		_EnemyGraphicHelper.get_color_params_from_battler(b),
		func(new_params: Dictionary) -> void:
			if _is_rebuilding:
				return
			_EnemyGraphicHelper.apply_color_params_to_battler(b, new_params)
			update_preview.call(str(b.enemy_graphic_path))
			_mark_dirty(),
		100.0
	)
	color_controls_ref[0] = cc
	right_vb.add_child(cc["container"])

	update_preview.call(current_path)

	opt.item_selected.connect(func(idx: int) -> void:
		if _is_rebuilding:
			return
		var picked := "" if idx == 0 else str(opt.get_item_metadata(idx))
		b.enemy_graphic_path = picked
		le.text = picked
		update_preview.call(picked)
		_mark_dirty()
	)
	le.text_changed.connect(func(txt: String) -> void:
		if _is_rebuilding:
			return
		var trimmed := txt.strip_edges()
		b.enemy_graphic_path = trimmed
		update_preview.call(trimmed)
		_mark_dirty()
	)


func _build_image_path_preview_field(
		parent_grid: GridContainer,
		label_text: String,
		target: Object,
		prop_name: String,
		subdir_name: String,
		category_label: String,
		placeholder: String = "") -> void:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 4)
	parent_grid.add_child(box)

	var lbl := Label.new()
	lbl.text = label_text
	_configure_wrapping_label(lbl)
	box.add_child(lbl)

	var current_path := str(target.get(prop_name)).strip_edges()
	var paths := DatabaseStorage.list_graphics_subdir_paths(subdir_name)
	var opts: Array = [{ "id": "", "label": "（未指定）" }]
	for p: String in paths:
		opts.append({
			"id": p,
			"label": DatabaseStorage.format_graphics_subdir_display_name(p, category_label),
		})
	var sel_idx := 0
	var matched := false
	for i in range(opts.size()):
		var oid := str(opts[i]["id"])
		if oid == current_path or (not current_path.is_empty() and oid.get_file().to_lower() == current_path.get_file().to_lower() and not current_path.contains("/")):
			sel_idx = i
			matched = true
			break
	if not current_path.is_empty() and not matched:
		opts.append({ "id": current_path, "label": "(直接指定) %s" % current_path.get_file() })
		sel_idx = opts.size() - 1

	var top_row := HBoxContainer.new()
	top_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_theme_constant_override("separation", 8)
	box.add_child(top_row)

	var opt := OptionButton.new()
	opt.name = "%sOption" % prop_name.to_pascal_case()
	_configure_wrapping_option_button(opt, true)
	for i in range(opts.size()):
		opt.add_item(str(opts[i]["label"]), i)
	opt.select(sel_idx)
	top_row.add_child(opt)

	var clear_btn := Button.new()
	clear_btn.text = "クリア"
	clear_btn.custom_minimum_size = Vector2(64, 30)
	top_row.add_child(clear_btn)

	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)

	var le := LineEdit.new()
	le.name = "%sLineEdit" % prop_name.to_pascal_case()
	le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	le.placeholder_text = placeholder if not placeholder.is_empty() else ("graphics/%s/..." % subdir_name)
	le.text = current_path
	row.add_child(le)

	var prev := TextureRect.new()
	prev.custom_minimum_size = Vector2(56, 56)
	prev.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	prev.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(prev)

	var update_prev := func(p: String) -> void:
		if not is_instance_valid(prev):
			return
		var trimmed := p.strip_edges()
		if trimmed.is_empty():
			prev.texture = null
			return
		prev.texture = DatabaseStorage.resolve_graphics_subdir_texture(trimmed, subdir_name)

	opt.item_selected.connect(func(idx: int) -> void:
		if _is_rebuilding or idx < 0 or idx >= opts.size():
			return
		var chosen := str(opts[idx]["id"])
		target.set(prop_name, chosen)
		if is_instance_valid(le):
			le.text = chosen
		update_prev.call(chosen)
		_mark_dirty()
	)

	clear_btn.pressed.connect(func() -> void:
		target.set(prop_name, "")
		if is_instance_valid(opt):
			opt.select(0)
		if is_instance_valid(le):
			le.text = ""
		update_prev.call("")
		_mark_dirty()
	)

	le.text_changed.connect(func(new_text: String) -> void:
		if _is_rebuilding:
			return
		var trimmed := new_text.strip_edges()
		target.set(prop_name, trimmed)
		if is_instance_valid(opt):
			var next_sel := 0
			if not trimmed.is_empty():
				for i in range(1, opts.size()):
					var oid := str(opts[i]["id"])
					if oid == trimmed or (not trimmed.contains("/") and oid.get_file().to_lower() == trimmed.to_lower()):
						next_sel = i
						break
			opt.select(next_sel)
		update_prev.call(trimmed)
		_mark_dirty()
	)
	update_prev.call(current_path)


func _build_walk_graphic_field(parent_grid: GridContainer, b: BattlerData) -> void:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 4)
	parent_grid.add_child(box)

	var lbl := Label.new()
	lbl.text = "歩行画像（味方のみ・マップ用キャラチップ）"
	lbl.modulate = Color(0.84, 0.90, 0.98)
	box.add_child(lbl)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 6)
	box.add_child(hbox)

	var opt := OptionButton.new()
	_configure_wrapping_option_button(opt, true)
	opt.add_item("（未指定 / マップ既定を使用）", 0)
	var paths := MapViewNode.list_charachip_paths()
	var current_path := str(b.walk_graphic_path)
	if not current_path.is_empty() and not paths.has(current_path):
		paths.push_back(current_path)
	var sel_idx := 0
	for i in range(paths.size()):
		var p: String = paths[i]
		opt.add_item(MapViewNode.format_asset_display_name(p), i + 1)
		opt.set_item_metadata(i + 1, p)
		if p == current_path:
			sel_idx = i + 1
	opt.select(sel_idx)

	var le := LineEdit.new()
	le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	le.placeholder_text = "res://...（直接入力可）"
	le.text = current_path

	var prev_box := CharachipPickerDialog.create_preview_box(Vector2(48, 48))
	var preview_panel: PanelContainer = prev_box["panel"]
	var preview_tex: TextureRect = prev_box["texture_rect"]
	var preview_empty: Label = prev_box["empty_label"]
	var update_preview := func(chip_path: String) -> void:
		if not is_instance_valid(preview_tex) or not is_instance_valid(preview_empty):
			return
		var trimmed := chip_path.strip_edges()
		if trimmed.is_empty():
			preview_tex.texture = null
			preview_tex.visible = false
			preview_empty.text = "未指定"
			preview_empty.visible = true
			return
		var frame_tex := CharachipPickerDialog.create_charachip_frame_texture(trimmed, MapEventData.Direction.DOWN, 1)
		if frame_tex != null:
			preview_tex.texture = frame_tex
			preview_tex.visible = true
			preview_empty.visible = false
		else:
			preview_tex.texture = null
			preview_tex.visible = false
			preview_empty.text = "読込不可"
			preview_empty.visible = true

	var open_picker := func() -> void:
		var picker := _ensure_charachip_picker_dialog()
		var latest_paths := MapViewNode.list_charachip_paths()
		var cur_p := str(b.walk_graphic_path).strip_edges()
		if not cur_p.is_empty() and not latest_paths.has(cur_p):
			latest_paths.push_back(cur_p)
		var on_picked := func(picked_path: String) -> void:
			b.walk_graphic_path = picked_path
			if is_instance_valid(le):
				le.text = picked_path
			if is_instance_valid(opt):
				var matched := 0
				if not picked_path.is_empty():
					for idx_i in range(1, opt.item_count):
						if str(opt.get_item_metadata(idx_i)) == picked_path:
							matched = idx_i
							break
					if matched == 0:
						matched = opt.item_count
						opt.add_item(MapViewNode.format_asset_display_name(picked_path), matched)
						opt.set_item_metadata(matched, picked_path)
				opt.select(matched)
			update_preview.call(picked_path)
			_mark_dirty()
		picker.open_picker(
			latest_paths,
			cur_p,
			true,
			MapEventData.Direction.DOWN,
			"歩行画像 キャラチップ選択",
			on_picked
		)

	CharachipPickerDialog.attach_preview_click(preview_panel, open_picker)
	hbox.add_child(preview_panel)

	var inputs_vb := VBoxContainer.new()
	inputs_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inputs_vb.add_theme_constant_override("separation", 4)
	hbox.add_child(inputs_vb)

	var opt_row := HBoxContainer.new()
	opt_row.add_theme_constant_override("separation", 6)
	inputs_vb.add_child(opt_row)
	opt_row.add_child(opt)

	var pick_btn := Button.new()
	pick_btn.text = "選択..."
	pick_btn.tooltip_text = "プレビュー付きのキャラチップ選択ウィンドウを開きます"
	pick_btn.pressed.connect(open_picker)
	opt_row.add_child(pick_btn)

	inputs_vb.add_child(le)

	update_preview.call(current_path)

	opt.item_selected.connect(func(idx: int) -> void:
		if _is_rebuilding:
			return
		var picked := "" if idx == 0 else str(opt.get_item_metadata(idx))
		b.walk_graphic_path = picked
		le.text = picked
		update_preview.call(picked)
		_mark_dirty()
	)
	le.text_changed.connect(func(txt: String) -> void:
		if _is_rebuilding:
			return
		var trimmed := txt.strip_edges()
		b.walk_graphic_path = trimmed
		update_preview.call(trimmed)
		_mark_dirty()
	)


func _build_item_cost_list_section(
		parent: VBoxContainer,
		title: String,
		obj: Object,
		prop_name: String,
		rebuild_method: String) -> void:
	var header := Label.new()
	header.text = "■ " + title
	_configure_wrapping_label(header)
	header.add_theme_color_override("font_color", Color(0.45, 0.78, 0.98))
	parent.add_child(header)

	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	panel.add_child(vb)

	var entries: Array = obj.get(prop_name)
	var item_entries := _get_item_skill_entries()
	if item_entries.is_empty():
		item_entries = _get_skill_entries()

	for i in range(entries.size()):
		var entry: ItemCostEntry = entries[i]
		if entry == null:
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		vb.add_child(row)

		var opt := OptionButton.new()
		_configure_wrapping_option_button(opt, true)
		var sel_idx := 0
		for j in range(item_entries.size()):
			var it = item_entries[j]
			opt.add_item("%s (%s)" % [it["name"], it["id"]], j)
			opt.set_item_metadata(j, it["id"])
			if str(it["id"]) == entry.item_id:
				sel_idx = j
		if not item_entries.is_empty():
			opt.select(sel_idx)
		opt.item_selected.connect(func(idx: int) -> void:
			if _is_rebuilding:
				return
			entry.item_id = str(opt.get_item_metadata(idx))
			_mark_dirty()
		)
		row.add_child(opt)

		var cnt_lbl := Label.new()
		cnt_lbl.text = "消費数:"
		row.add_child(cnt_lbl)

		var spin := SpinBox.new()
		spin.min_value = 1
		spin.max_value = 999
		spin.step = 1
		spin.value = entry.count
		spin.value_changed.connect(func(val: float) -> void:
			if _is_rebuilding:
				return
			entry.count = int(val)
			_mark_dirty()
		)
		row.add_child(spin)

		var del_btn := Button.new()
		del_btn.text = "削除"
		var row_idx := i
		del_btn.pressed.connect(func() -> void:
			var arr: Array = obj.get(prop_name).duplicate()
			if row_idx >= 0 and row_idx < arr.size():
				arr.remove_at(row_idx)
				obj.set(prop_name, arr)
				_mark_dirty()
				call_deferred(rebuild_method)
		)
		row.add_child(del_btn)

	var add_btn := Button.new()
	add_btn.text = "+ 消費アイテムを追加"
	add_btn.pressed.connect(func() -> void:
		var arr: Array = obj.get(prop_name).duplicate()
		var e := ItemCostEntry.new()
		if not item_entries.is_empty():
			e.item_id = str(item_entries[0]["id"])
		e.count = 1
		arr.append(e)
		obj.set(prop_name, arr)
		_mark_dirty()
		call_deferred(rebuild_method)
	)
	vb.add_child(add_btn)


# ============================================================================
# スタッフロールDB 編集
# ============================================================================

func _refresh_staff_roll_list() -> void:
	if _staff_roll_list == null:
		return
	_staff_roll_list.clear()
	if _staff_roll_db == null:
		_selected_staff_roll_idx = -1
		return
	for sr: StaffRollData in _staff_roll_db.staff_rolls:
		if sr == null:
			continue
		var label := "%s [%s] (%dセクション)" % [
			sr.display_name if not sr.display_name.is_empty() else "(無題)",
			sr.staff_roll_id,
			sr.sections.size(),
		]
		_staff_roll_list.add_item(label)
	if _staff_roll_db.staff_rolls.is_empty():
		_selected_staff_roll_idx = -1
	else:
		_selected_staff_roll_idx = clampi(_selected_staff_roll_idx, 0, _staff_roll_db.staff_rolls.size() - 1)
		_staff_roll_list.select(_selected_staff_roll_idx)


func _on_add_staff_roll() -> void:
	if _staff_roll_db == null:
		return
	var sr := StaffRollData.new()
	var n := _staff_roll_db.staff_rolls.size() + 1
	sr.staff_roll_id = "staff_roll_%d" % n
	sr.display_name = "スタッフロール%d" % n
	var sec := StaffRollSectionData.new()
	sec.section_title = "制作"
	var it := StaffRollItemData.new()
	it.site_name = ""
	it.person_name = ""
	it.url = ""
	it.notes = ""
	sec.items.append(it)
	sr.sections.append(sec)
	_staff_roll_db.staff_rolls.append(sr)
	_selected_staff_roll_idx = _staff_roll_db.staff_rolls.size() - 1
	_mark_dirty()
	_refresh_staff_roll_list()
	_rebuild_staff_roll_detail()


func _on_dup_staff_roll() -> void:
	if _staff_roll_db == null or _selected_staff_roll_idx < 0 or _selected_staff_roll_idx >= _staff_roll_db.staff_rolls.size():
		return
	var src: StaffRollData = _staff_roll_db.staff_rolls[_selected_staff_roll_idx]
	if src == null:
		return
	var copy := src.duplicate_data()
	copy.staff_roll_id = "%s_copy_%d" % [src.staff_roll_id, _staff_roll_db.staff_rolls.size() + 1]
	copy.display_name = src.display_name + " (複製)"
	_staff_roll_db.staff_rolls.append(copy)
	_selected_staff_roll_idx = _staff_roll_db.staff_rolls.size() - 1
	_mark_dirty()
	_refresh_staff_roll_list()
	_rebuild_staff_roll_detail()


func _on_del_staff_roll() -> void:
	if _staff_roll_db == null or _selected_staff_roll_idx < 0 or _selected_staff_roll_idx >= _staff_roll_db.staff_rolls.size():
		return
	_staff_roll_db.staff_rolls.remove_at(_selected_staff_roll_idx)
	_selected_staff_roll_idx = mini(_selected_staff_roll_idx, _staff_roll_db.staff_rolls.size() - 1)
	_mark_dirty()
	_refresh_staff_roll_list()
	_rebuild_staff_roll_detail()


func _rebuild_staff_roll_detail() -> void:
	if _staff_roll_detail_box == null:
		return
	_is_rebuilding = true
	_clear_children(_staff_roll_detail_box)

	if _staff_roll_db == null or _selected_staff_roll_idx < 0 or _selected_staff_roll_idx >= _staff_roll_db.staff_rolls.size():
		var empty_lbl := Label.new()
		empty_lbl.text = "左の一覧からスタッフロールを選択するか、「追加」ボタンで新規作成してください。"
		_staff_roll_detail_box.add_child(empty_lbl)
		_is_rebuilding = false

		return

	var sr: StaffRollData = _staff_roll_db.staff_rolls[_selected_staff_roll_idx]
	var base_grid := _create_section_grid(_staff_roll_detail_box, "スタッフロール基本情報 (staff_roll_database.tres)", 2)
	_add_text_field(base_grid, "スタッフロールID", sr, "staff_roll_id", _refresh_staff_roll_list, "例: staff_roll_true")
	_add_text_field(base_grid, "表示名", sr, "display_name", _refresh_staff_roll_list, "例: 真エンド用スタッフロール")

	var hint_lbl := Label.new()
	hint_lbl.text = "※「制作」「画像素材」「音楽素材」「効果音素材」などのセクションを作成し、各セクションにクレジット項目を追加できます。\n※URLはゲーム内のスタッフロール再生時には純粋なテキストとして表示され、クリック・タップしても外部ブラウザは開きません。"
	hint_lbl.modulate = Color(0.75, 0.88, 0.98)
	hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_staff_roll_detail_box.add_child(hint_lbl)

	var sec_hdr_row := HBoxContainer.new()
	sec_hdr_row.add_theme_constant_override("separation", 8)
	_staff_roll_detail_box.add_child(sec_hdr_row)

	var sec_hdr := Label.new()
	sec_hdr.text = "■ セクション一覧（%d件）" % sr.sections.size()
	sec_hdr.add_theme_color_override("font_color", Color(0.55, 0.85, 1.0))
	sec_hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sec_hdr_row.add_child(sec_hdr)

	var add_sec_btn := Button.new()
	add_sec_btn.text = "+ セクションを追加"
	add_sec_btn.pressed.connect(func() -> void:
		var ns := StaffRollSectionData.new()
		ns.section_title = "新規セクション"
		sr.sections.append(ns)
		_mark_dirty()
		_refresh_staff_roll_list()
		call_deferred("_rebuild_staff_roll_detail")
	)
	sec_hdr_row.add_child(add_sec_btn)

	for s_idx in range(sr.sections.size()):
		var sec: StaffRollSectionData = sr.sections[s_idx]
		if sec == null:
			continue
		var sec_panel := PanelContainer.new()
		sec_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_staff_roll_detail_box.add_child(sec_panel)

		var sp := MarginContainer.new()
		sp.add_theme_constant_override("margin_left", 10)
		sp.add_theme_constant_override("margin_top", 8)
		sp.add_theme_constant_override("margin_right", 10)
		sp.add_theme_constant_override("margin_bottom", 8)
		sec_panel.add_child(sp)

		var svb := VBoxContainer.new()
		svb.add_theme_constant_override("separation", 8)
		sp.add_child(svb)

		var top_row := HBoxContainer.new()
		top_row.add_theme_constant_override("separation", 6)
		svb.add_child(top_row)

		var slbl := Label.new()
		slbl.text = "セクション #%d:" % (s_idx + 1)
		top_row.add_child(slbl)

		var title_edit := LineEdit.new()
		title_edit.text = sec.section_title
		title_edit.placeholder_text = "例: 制作 / 画像素材 / 音楽素材 / 効果音素材"
		title_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_edit.text_changed.connect(func(v: String) -> void:
			if _is_rebuilding:
				return
			sec.section_title = v
			_mark_dirty()
		)
		top_row.add_child(title_edit)

		var sec_i := s_idx
		var sec_up_btn := Button.new()
		sec_up_btn.text = "▲"
		sec_up_btn.disabled = (sec_i == 0)
		sec_up_btn.pressed.connect(func() -> void:
			var tmp := sr.sections[sec_i - 1]
			sr.sections[sec_i - 1] = sr.sections[sec_i]
			sr.sections[sec_i] = tmp
			_mark_dirty()
			call_deferred("_rebuild_staff_roll_detail")
		)
		top_row.add_child(sec_up_btn)

		var sec_dn_btn := Button.new()
		sec_dn_btn.text = "▼"
		sec_dn_btn.disabled = (sec_i >= sr.sections.size() - 1)
		sec_dn_btn.pressed.connect(func() -> void:
			var tmp := sr.sections[sec_i + 1]
			sr.sections[sec_i + 1] = sr.sections[sec_i]
			sr.sections[sec_i] = tmp
			_mark_dirty()
			call_deferred("_rebuild_staff_roll_detail")
		)
		top_row.add_child(sec_dn_btn)

		var sec_del_btn := Button.new()
		sec_del_btn.text = "セクション削除"
		sec_del_btn.pressed.connect(func() -> void:
			sr.sections.remove_at(sec_i)
			_mark_dirty()
			_refresh_staff_roll_list()
			call_deferred("_rebuild_staff_roll_detail")
		)
		top_row.add_child(sec_del_btn)

		for i_idx in range(sec.items.size()):
			var it: StaffRollItemData = sec.items[i_idx]
			if it == null:
				continue
			var it_panel := PanelContainer.new()
			it_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			svb.add_child(it_panel)

			var ip := MarginContainer.new()
			ip.add_theme_constant_override("margin_left", 8)
			ip.add_theme_constant_override("margin_top", 6)
			ip.add_theme_constant_override("margin_right", 8)
			ip.add_theme_constant_override("margin_bottom", 6)
			it_panel.add_child(ip)

			var ivb := VBoxContainer.new()
			ivb.add_theme_constant_override("separation", 4)
			ip.add_child(ivb)

			var item_bar := HBoxContainer.new()
			item_bar.add_theme_constant_override("separation", 6)
			ivb.add_child(item_bar)

			var item_lbl := Label.new()
			item_lbl.text = "項目 #%d" % (i_idx + 1)
			item_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			item_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.62))
			item_bar.add_child(item_lbl)

			var item_i := i_idx
			var it_up := Button.new()
			it_up.text = "▲"
			it_up.disabled = (item_i == 0)
			it_up.pressed.connect(func() -> void:
				var tmp := sec.items[item_i - 1]
				sec.items[item_i - 1] = sec.items[item_i]
				sec.items[item_i] = tmp
				_mark_dirty()
				call_deferred("_rebuild_staff_roll_detail")
			)
			item_bar.add_child(it_up)

			var it_dn := Button.new()
			it_dn.text = "▼"
			it_dn.disabled = (item_i >= sec.items.size() - 1)
			it_dn.pressed.connect(func() -> void:
				var tmp := sec.items[item_i + 1]
				sec.items[item_i + 1] = sec.items[item_i]
				sec.items[item_i] = tmp
				_mark_dirty()
				call_deferred("_rebuild_staff_roll_detail")
			)
			item_bar.add_child(it_dn)

			var it_del := Button.new()
			it_del.text = "削除"
			it_del.pressed.connect(func() -> void:
				sec.items.remove_at(item_i)
				_mark_dirty()
				call_deferred("_rebuild_staff_roll_detail")
			)
			item_bar.add_child(it_del)

			var igrid := GridContainer.new()
			igrid.columns = 2
			igrid.add_theme_constant_override("h_separation", 8)
			igrid.add_theme_constant_override("v_separation", 4)
			ivb.add_child(igrid)

			var add_item_line := func(lbl_text: String, val: String, placeholder: String, on_set: Callable) -> void:
				var l := Label.new()
				l.text = lbl_text
				l.custom_minimum_size = Vector2(96, 0)
				igrid.add_child(l)
				var le := LineEdit.new()
				le.text = val
				le.placeholder_text = placeholder
				le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				le.text_changed.connect(func(nv: String) -> void:
					if _is_rebuilding:
						return
					on_set.call(nv)
					_mark_dirty()
				)
				igrid.add_child(le)

			add_item_line.call("サイト名", it.site_name, "例: 素材サイト名", func(v: String) -> void: it.site_name = v)
			add_item_line.call("人物名", it.person_name, "例: 制作者・作者名", func(v: String) -> void: it.person_name = v)
			add_item_line.call("URL (非リンク)", it.url, "例: https://example.com/", func(v: String) -> void: it.url = v)

			var notes_lbl := Label.new()
			notes_lbl.text = "備考（複数行改行可）:"
			ivb.add_child(notes_lbl)

			var notes_edit := TextEdit.new()
			notes_edit.text = it.notes
			notes_edit.custom_minimum_size = Vector2(0, 68)
			notes_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			notes_edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
			notes_edit.text_changed.connect(func() -> void:
				if _is_rebuilding:
					return
				it.notes = notes_edit.text
				_mark_dirty()
			)
			ivb.add_child(notes_edit)

		var add_item_btn := Button.new()
		add_item_btn.text = "+ このセクションにクレジット項目を追加"
		add_item_btn.pressed.connect(func() -> void:
			sec.items.append(StaffRollItemData.new())
			_mark_dirty()
			call_deferred("_rebuild_staff_roll_detail")
		)
		svb.add_child(add_item_btn)

	_is_rebuilding = false



# ============================================================================
# BGM / BGS / ME / SE オーディオDB 共通編集
# ============================================================================

func _get_audio_db_by_category(category: String) -> AudioDatabase:
	match category:
		DatabaseStorage.AUDIO_CATEGORY_BGM:
			return _bgm_db
		DatabaseStorage.AUDIO_CATEGORY_BGS:
			return _bgs_db
		DatabaseStorage.AUDIO_CATEGORY_ME:
			return _me_db
		DatabaseStorage.AUDIO_CATEGORY_SE:
			return _se_db
	return null


func _get_audio_category_meta(category: String) -> Dictionary:
	match category:
		DatabaseStorage.AUDIO_CATEGORY_BGM:
			return {
				"tab": "BGM DB",
				"title": "BGM データベース (bgm_database.tres)",
				"prefix": "bgm",
				"def_name": "新規BGM",
				"exts": ".mid / .ogg",
				"sources": "rtp/maoudamasii/audios/bgm、rtp/kemople/audios/bgm または (プロジェクト)/audios/bgm",
			}
		DatabaseStorage.AUDIO_CATEGORY_BGS:
			return {
				"tab": "BGS DB",
				"title": "BGS データベース (bgs_database.tres)",
				"prefix": "bgs",
				"def_name": "新規BGS",
				"exts": ".ogg",
				"sources": "(プロジェクト)/audios/bgs",
			}
		DatabaseStorage.AUDIO_CATEGORY_ME:
			return {
				"tab": "ME DB",
				"title": "ME データベース (me_database.tres)",
				"prefix": "me",
				"def_name": "新規ME",
				"exts": ".mid / .ogg",
				"sources": "rtp/maoudamasii/audios/me または (プロジェクト)/audios/me",
			}
		DatabaseStorage.AUDIO_CATEGORY_SE:
			return {
				"tab": "SE DB",
				"title": "SE データベース (se_database.tres)",
				"prefix": "se",
				"def_name": "新規SE",
				"exts": ".ogg",
				"sources": "rtp/maoudamasii/audios/se または (プロジェクト)/audios/se",
			}
	return {}


func _collect_staff_roll_options_for_system() -> Array:
	var out: Array = []
	if _staff_roll_db == null:
		return out
	for sr: StaffRollData in _staff_roll_db.staff_rolls:
		if sr != null and not sr.staff_roll_id.strip_edges().is_empty():
			var dname := sr.display_name.strip_edges()
			out.append({
				"id": sr.staff_roll_id,
				"name": dname if not dname.is_empty() else sr.staff_roll_id,
			})
	return out


func _collect_audio_options_for_system(category: String) -> Array:
	var out: Array = []
	var db := _get_audio_db_by_category(category)
	if db == null:
		return out
	for entry: AudioEntryData in db.entries:
		if entry != null and not entry.audio_id.strip_edges().is_empty():
			var dname := entry.display_name.strip_edges()
			out.append({
				"id": entry.audio_id,
				"name": dname if not dname.is_empty() else entry.audio_id,
			})
	return out


func _build_audio_tabs() -> void:
	for cat: String in [
		DatabaseStorage.AUDIO_CATEGORY_BGM,
		DatabaseStorage.AUDIO_CATEGORY_BGS,
		DatabaseStorage.AUDIO_CATEGORY_ME,
		DatabaseStorage.AUDIO_CATEGORY_SE,
	]:
		var meta := _get_audio_category_meta(cat)
		var cat_copy := cat
		var parts := _create_split_tab(
			str(meta["tab"]),
			func() -> void: _on_add_audio_entry(cat_copy),
			func() -> void: _on_dup_audio_entry(cat_copy),
			func() -> void: _on_del_audio_entry(cat_copy)
		)
		var list: ItemList = parts["list"]
		list.item_selected.connect(func(idx: int) -> void:
			_audio_tab_states[cat_copy]["selected_idx"] = idx
			_rebuild_audio_detail(cat_copy)
		)
		var detail_box := _create_scroll_vbox(parts["right"])
		_audio_tab_states[cat_copy] = {
			"list": list,
			"detail_box": detail_box,
			"selected_idx": -1,
		}
		_attach_list_operations(parts, {
			"kind": "audio_%s" % cat_copy,
			"get_array": func() -> Array:
				var db := _get_audio_db_by_category(cat_copy)
				var arr: Array = []
				if db != null:
					for x: AudioEntryData in db.entries:
						arr.append(x)
				return arr,
			"set_array": func(arr: Array) -> void:
				var db := _get_audio_db_by_category(cat_copy)
				if db != null:
					var typed: Array[AudioEntryData] = []
					for x in arr:
						if x is AudioEntryData:
							typed.append(x as AudioEntryData)
					db.entries = Array(typed, TYPE_OBJECT, &"AudioEntryData", null),
			"get_selected": func() -> int:
				return int(_audio_tab_states.get(cat_copy, {}).get("selected_idx", -1)),
			"set_selected": func(idx: int) -> void:
				if _audio_tab_states.has(cat_copy):
					_audio_tab_states[cat_copy]["selected_idx"] = idx,
			"create_new": func() -> Variant:
				var db := _get_audio_db_by_category(cat_copy)
				var m := _get_audio_category_meta(cat_copy)
				if db == null:
					return null
				var entry := AudioEntryData.new()
				entry.audio_id = _generate_unique_audio_id(db, str(m["prefix"]))
				entry.display_name = "%s %d" % [str(m["def_name"]), db.entries.size() + 1]
				return entry,
			"duplicate_item": func(src: Variant, is_cut: bool) -> Variant:
				var db := _get_audio_db_by_category(cat_copy)
				var m := _get_audio_category_meta(cat_copy)
				var copy := _clone_list_entry(src) as AudioEntryData
				if copy != null and not is_cut and db != null:
					copy.audio_id = _generate_unique_audio_id(db, str(m["prefix"]))
					copy.display_name = copy.display_name + " (複製)"
				return copy,
			"refresh": func() -> void:
				_refresh_audio_list(cat_copy)
				_rebuild_audio_detail(cat_copy),
			"on_select_changed": func() -> void: _rebuild_audio_detail(cat_copy),
		})


func _setup_audio_picker_dialog() -> void:
	_audio_picker_dialog = AcceptDialog.new()
	_audio_picker_dialog.title = "音声ファイルを選択"
	_audio_picker_dialog.ok_button_text = "決定"
	_audio_picker_dialog.add_cancel_button("キャンセル")

	var vb := VBoxContainer.new()
	vb.custom_minimum_size = Vector2(680, 440)
	vb.add_theme_constant_override("separation", 8)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 8)
	vb.add_child(top_row)

	var search_lbl := Label.new()
	search_lbl.text = "絞込:"
	top_row.add_child(search_lbl)

	_audio_picker_search = LineEdit.new()
	_audio_picker_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_audio_picker_search.placeholder_text = "ファイル名で検索..."
	_audio_picker_search.text_changed.connect(func(_t: String) -> void:
		_refresh_audio_picker_list()
	)
	top_row.add_child(_audio_picker_search)

	var preview_btn := Button.new()
	preview_btn.text = "▶ 試聴"
	preview_btn.pressed.connect(func() -> void:
		var sel := _audio_picker_list.get_selected_items()
		if sel.is_empty():
			return
		var idx: int = sel[0]
		if idx >= 0 and idx < _audio_picker_filtered_paths.size():
			_preview_audio_raw_file(_audio_picker_category, _audio_picker_filtered_paths[idx])
	)
	top_row.add_child(preview_btn)

	var stop_btn := Button.new()
	stop_btn.text = "■ 停止"
	stop_btn.pressed.connect(func() -> void:
		AudioManager.stop_all_audio()
	)
	top_row.add_child(stop_btn)

	_audio_picker_list = ItemList.new()
	_audio_picker_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_audio_picker_list.item_activated.connect(func(idx: int) -> void:
		if idx >= 0 and idx < _audio_picker_filtered_paths.size():
			var chosen := _audio_picker_filtered_paths[idx]
			_audio_picker_dialog.hide()
			AudioManager.stop_all_audio()
			if _audio_picker_on_picked.is_valid():
				_audio_picker_on_picked.call(chosen)
	)
	vb.add_child(_audio_picker_list)

	_audio_picker_dialog.add_child(vb)
	_audio_picker_dialog.confirmed.connect(func() -> void:
		var sel := _audio_picker_list.get_selected_items()
		AudioManager.stop_all_audio()
		if sel.is_empty():
			return
		var idx: int = sel[0]
		if idx >= 0 and idx < _audio_picker_filtered_paths.size() and _audio_picker_on_picked.is_valid():
			_audio_picker_on_picked.call(_audio_picker_filtered_paths[idx])
	)
	_audio_picker_dialog.canceled.connect(func() -> void:
		AudioManager.stop_all_audio()
	)
	add_child(_audio_picker_dialog)


func _open_audio_file_picker(category: String, current_path: String, on_picked: Callable) -> void:
	if _audio_picker_dialog == null:
		return
	var meta := _get_audio_category_meta(category)
	_audio_picker_category = category
	_audio_picker_on_picked = on_picked
	_audio_picker_dialog.title = "%s 音声ファイル選択 (%s)" % [str(meta["tab"]), str(meta["exts"])]
	_audio_picker_all_paths = DatabaseStorage.list_audio_file_paths(category)
	if _audio_picker_search != null:
		_audio_picker_search.text = ""
	_refresh_audio_picker_list(current_path)
	_audio_picker_dialog.popup_centered()


func _refresh_audio_picker_list(select_path: String = "") -> void:
	if _audio_picker_list == null:
		return
	_audio_picker_list.clear()
	_audio_picker_filtered_paths.clear()
	var query := _audio_picker_search.text.strip_edges().to_lower() if _audio_picker_search != null else ""
	var sel_idx := -1
	for p: String in _audio_picker_all_paths:
		if not query.is_empty() and not p.to_lower().contains(query):
			continue
		var idx := _audio_picker_filtered_paths.size()
		_audio_picker_filtered_paths.push_back(p)
		_audio_picker_list.add_item("%s  (%s)" % [DatabaseStorage.format_audio_file_display_name(p), p])
		if not select_path.is_empty() and p == select_path:
			sel_idx = idx
	if _audio_picker_filtered_paths.is_empty():
		_audio_picker_list.add_item("（該当する音声ファイルがありません）")
		_audio_picker_list.set_item_disabled(0, true)
	elif sel_idx >= 0:
		_audio_picker_list.select(sel_idx)
		_audio_picker_list.ensure_current_is_visible()


func _preview_audio_raw_file(category: String, file_path: String) -> void:
	var temp := AudioEntryData.new()
	temp.audio_id = "_preview"
	temp.file_path = file_path
	temp.volume = 100
	temp.frequency = 100
	temp.pitch_shift = 0
	_preview_audio_entry(category, temp)


func _preview_audio_entry(category: String, entry: AudioEntryData) -> void:
	if entry == null:
		return
	AudioManager.stop_all_audio()
	match category:
		DatabaseStorage.AUDIO_CATEGORY_BGM:
			AudioManager.play_bgm_entry(entry, 0.0)
		DatabaseStorage.AUDIO_CATEGORY_BGS:
			AudioManager.play_bgs_entry(entry)
		DatabaseStorage.AUDIO_CATEGORY_ME:
			AudioManager.play_me_entry(entry, false)
		DatabaseStorage.AUDIO_CATEGORY_SE:
			AudioManager.play_se_entry(entry)


func _generate_unique_audio_id(db: AudioDatabase, prefix: String) -> String:
	var used := {}
	if db != null:
		for e: AudioEntryData in db.entries:
			if e != null:
				used[e.audio_id] = true
	var idx := (db.entries.size() + 1) if db != null else 1
	var candidate := "%s_%02d" % [prefix, idx]
	while used.has(candidate):
		idx += 1
		candidate = "%s_%02d" % [prefix, idx]
	return candidate


func _refresh_audio_list(category: String) -> void:
	var state: Dictionary = _audio_tab_states.get(category, {})
	if state.is_empty():
		return
	var list: ItemList = state["list"]
	var db := _get_audio_db_by_category(category)
	if list == null or db == null:
		return

	list.clear()
	for e: AudioEntryData in db.entries:
		if e == null:
			continue
		var fname := e.file_path.get_file() if not e.file_path.is_empty() else "未設定"
		list.add_item("%s (%s) [%s]" % [e.display_name, e.audio_id, fname])

	var sel_idx := int(state.get("selected_idx", -1))
	if db.entries.is_empty():
		sel_idx = -1
	elif sel_idx < 0 or sel_idx >= db.entries.size():
		sel_idx = 0
	state["selected_idx"] = sel_idx
	if sel_idx >= 0:
		list.select(sel_idx)


func _on_add_audio_entry(category: String) -> void:
	var db := _get_audio_db_by_category(category)
	var meta := _get_audio_category_meta(category)
	if db == null:
		return
	var entry := AudioEntryData.new()
	entry.audio_id = _generate_unique_audio_id(db, str(meta["prefix"]))
	entry.display_name = "%s %d" % [str(meta["def_name"]), db.entries.size() + 1]
	var arr: Array[AudioEntryData] = []
	for x: AudioEntryData in db.entries:
		arr.append(x)
	arr.append(entry)
	db.entries = Array(arr, TYPE_OBJECT, &"AudioEntryData", null)
	_audio_tab_states[category]["selected_idx"] = arr.size() - 1
	_mark_dirty()
	_refresh_audio_list(category)
	_rebuild_audio_detail(category)


func _on_dup_audio_entry(category: String) -> void:
	var db := _get_audio_db_by_category(category)
	var meta := _get_audio_category_meta(category)
	var state: Dictionary = _audio_tab_states.get(category, {})
	var sel_idx := int(state.get("selected_idx", -1))
	if db == null or sel_idx < 0 or sel_idx >= db.entries.size():
		return
	var src: AudioEntryData = db.entries[sel_idx]
	if src == null:
		return
	var copy := src.duplicate(true) as AudioEntryData
	copy.audio_id = _generate_unique_audio_id(db, str(meta["prefix"]))
	copy.display_name = src.display_name + " (複製)"
	var arr: Array[AudioEntryData] = []
	for x: AudioEntryData in db.entries:
		arr.append(x)
	arr.insert(sel_idx + 1, copy)
	db.entries = Array(arr, TYPE_OBJECT, &"AudioEntryData", null)
	state["selected_idx"] = sel_idx + 1
	_mark_dirty()
	_refresh_audio_list(category)
	_rebuild_audio_detail(category)


func _on_del_audio_entry(category: String) -> void:
	var db := _get_audio_db_by_category(category)
	var state: Dictionary = _audio_tab_states.get(category, {})
	var sel_idx := int(state.get("selected_idx", -1))
	if db == null or sel_idx < 0 or sel_idx >= db.entries.size():
		return
	var arr: Array[AudioEntryData] = []
	for i in range(db.entries.size()):
		if i != sel_idx:
			arr.append(db.entries[i])
	db.entries = Array(arr, TYPE_OBJECT, &"AudioEntryData", null)
	state["selected_idx"] = clampi(sel_idx, 0, arr.size() - 1) if not arr.is_empty() else -1
	_mark_dirty()
	_refresh_audio_list(category)
	_rebuild_audio_detail(category)


func _describe_audio_loop_info(category: String, file_path: String) -> String:
	var resolved := DatabaseStorage.resolve_audio_file_path(file_path)
	if resolved.is_empty():
		return "音声ファイルが未設定です。"
	if not DatabaseStorage.is_supported_audio_file(resolved, category):
		return "警告: このカテゴリでは非対応の拡張子です。"
	var lower := resolved.to_lower()
	var is_loop_cat := (category == DatabaseStorage.AUDIO_CATEGORY_BGM or category == DatabaseStorage.AUDIO_CATEGORY_BGS)
	if lower.ends_with(".mid"):
		if not FileAccess.file_exists(resolved):
			return "警告: .mid ファイルが見つかりません (%s)" % resolved
		var ms := AudioStreamMidi.new()
		if not ms.load_midi_and_soundfont(resolved, DatabaseStorage.resolve_soundfont_path()):
			return "警告: MIDI または SoundFont (%s) の読み込みに失敗しました。" % DatabaseStorage.resolve_soundfont_path()
		if not is_loop_cat:
			return "形式: MIDI (.mid) / 単発再生（ループなし）"
		if ms.has_cc111_loop():
			return "形式: MIDI (.mid) / CC 111 ループ位置検出 (Tick=%d / 総Tick=%d)" % [ms.get_loop_start_tick(), ms.get_total_ticks()]
		return "形式: MIDI (.mid) / CC 111 なし（先頭〜末尾で全体ループ / 総Tick=%d）" % ms.get_total_ticks()
	if lower.ends_with(".ogg"):
		if FileAccess.file_exists(resolved):
			var info := OggLoopHelper.parse_vorbis_loop_tags(FileAccess.get_file_as_bytes(resolved))
			var sr := int(info.get("sample_rate", 44100))
			if not is_loop_cat:
				return "形式: Ogg Vorbis (.ogg, %d Hz) / 単発再生（ループなし）" % sr
			if bool(info.get("has_loop_start", false)) or bool(info.get("has_loop_length", false)):
				var ls := int(info.get("loop_start", 0))
				var ll := int(info.get("loop_length", 0))
				return "形式: Ogg Vorbis (.ogg, %d Hz) / LOOPSTART=%d, LOOPLENGTH=%d (終端サンプル=%d)" % [sr, ls, ll, ls + ll]
			return "形式: Ogg Vorbis (.ogg, %d Hz) / ループタグなし（曲全体でループ）" % sr
		elif ResourceLoader.exists(resolved):
			return "形式: Ogg Vorbis (.ogg インポートリソース)"
		return "警告: .ogg ファイルが見つかりません (%s)" % resolved
	return ""


func _rebuild_audio_detail(category: String) -> void:
	var state: Dictionary = _audio_tab_states.get(category, {})
	if state.is_empty():
		return
	var detail_box: VBoxContainer = state["detail_box"]
	var sel_idx := int(state.get("selected_idx", -1))
	var db := _get_audio_db_by_category(category)
	var meta := _get_audio_category_meta(category)
	if detail_box == null or db == null:
		return

	_is_rebuilding = true
	_clear_children(detail_box)

	if sel_idx < 0 or sel_idx >= db.entries.size() or db.entries[sel_idx] == null:
		var empty_lbl := Label.new()
		empty_lbl.text = "左側の「追加」ボタンから %s 項目を作成してください。" % str(meta["tab"])
		detail_box.add_child(empty_lbl)
		_is_rebuilding = false

		return

	var entry: AudioEntryData = db.entries[sel_idx]
	var cat_copy := category

	var basic_grid := _create_section_grid(detail_box, str(meta["title"]), 2)
	_add_text_field(basic_grid, "オーディオID", entry, "audio_id", func() -> void: _refresh_audio_list(cat_copy), "例: bgm_01")
	_add_text_field(basic_grid, "表示名", entry, "display_name", func() -> void: _refresh_audio_list(cat_copy), "例: 通常戦闘曲")

	var file_grid := _create_section_grid(detail_box, "音声ファイル・再生パラメータ", 1)
	var path_row := HBoxContainer.new()
	path_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	path_row.add_theme_constant_override("separation", 8)
	file_grid.add_child(path_row)

	var path_lbl := Label.new()
	path_lbl.text = "ファイルパス:"
	path_lbl.custom_minimum_size = Vector2(120, 0)
	path_row.add_child(path_lbl)

	var path_edit := LineEdit.new()
	path_edit.name = "AudioFilePathEdit"
	path_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	path_edit.custom_minimum_size = Vector2(360, 0)
	path_edit.text = entry.file_path
	path_edit.placeholder_text = "対応拡張子: %s" % str(meta["exts"])
	path_edit.text_changed.connect(func(new_text: String) -> void:
		if _is_rebuilding:
			return
		entry.file_path = new_text
		_mark_dirty()
		_refresh_audio_list(cat_copy)
	)
	path_row.add_child(path_edit)

	var browse_btn := Button.new()
	browse_btn.name = "AudioBrowseButton"
	browse_btn.text = "参照..."
	browse_btn.custom_minimum_size = Vector2(96, 0)
	browse_btn.pressed.connect(func() -> void:
		_open_audio_file_picker(cat_copy, entry.file_path, func(picked_path: String) -> void:
			entry.file_path = picked_path
			if entry.display_name.begins_with(str(meta["def_name"])):
				entry.display_name = picked_path.get_file().get_basename()
			_mark_dirty()
			_refresh_audio_list(cat_copy)
			_rebuild_audio_detail(cat_copy)
		)
	)
	path_row.add_child(browse_btn)

	var preview_row := HBoxContainer.new()
	preview_row.name = "AudioPreviewRow"
	preview_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_row.add_theme_constant_override("separation", 8)
	file_grid.add_child(preview_row)

	var preview_spacer := Control.new()
	preview_spacer.custom_minimum_size = Vector2(120, 0)
	preview_row.add_child(preview_spacer)

	var play_btn := Button.new()
	play_btn.name = "AudioTestPlayButton"
	play_btn.text = "▶ テスト再生"
	play_btn.custom_minimum_size = Vector2(130, 0)
	play_btn.pressed.connect(func() -> void:
		_preview_audio_entry(cat_copy, entry)
	)
	preview_row.add_child(play_btn)

	var stop_btn := Button.new()
	stop_btn.name = "AudioStopButton"
	stop_btn.text = "■ 停止"
	stop_btn.custom_minimum_size = Vector2(100, 0)
	stop_btn.pressed.connect(func() -> void:
		AudioManager.stop_all_audio()
	)
	preview_row.add_child(stop_btn)

	var param_grid := _create_section_grid(detail_box, "音量・周波数・音程", 2)
	_add_int_field(param_grid, "音量 (0〜100)", entry, "volume", 0, 100)
	_add_int_field(param_grid, "周波数 (10〜200%)", entry, "frequency", 10, 200)

	var is_bgm_or_me := (category == DatabaseStorage.AUDIO_CATEGORY_BGM or category == DatabaseStorage.AUDIO_CATEGORY_ME)
	var is_midi_file := entry.file_path.strip_edges().to_lower().ends_with(".mid")
	if is_bgm_or_me and is_midi_file:
		_add_int_field(param_grid, "音程 / 移調 (-24〜+24半音)", entry, "pitch_shift", -24, 24)
	else:
		var pitch_note_lbl := Label.new()
		pitch_note_lbl.text = "音程 / 移調: ※BGM・MEの .mid 形式のみ使用可能"
		pitch_note_lbl.modulate = Color(0.68, 0.74, 0.82)
		param_grid.add_child(pitch_note_lbl)

	var info_lbl := Label.new()
	info_lbl.text = _describe_audio_loop_info(category, entry.file_path)
	info_lbl.modulate = Color(0.84, 0.94, 1.0)
	info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_box.add_child(info_lbl)

	var note_lbl := Label.new()
	note_lbl.text = (
		"※ 参照元: %s（対応拡張子: %s）\n"
		+ "※ 周波数: .mid 形式は音程を変えない再生速度倍率、.ogg 形式は再生速度と音程を連動して変化させます。\n"
		+ "※ サウンドフォント: %s"
	) % [str(meta["sources"]), str(meta["exts"]), DatabaseStorage.resolve_soundfont_path()]
	note_lbl.modulate = Color(0.72, 0.84, 0.96)
	note_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_box.add_child(note_lbl)

	_is_rebuilding = false



# ============================================================================
# アイコン設定DB 編集
# ============================================================================

func _build_icon_set_tab() -> void:
	var parts := _create_split_tab("アイコン設定", _on_add_icon_set, _on_dup_icon_set, _on_del_icon_set)
	_icon_set_list = parts["list"]
	_icon_set_list.item_selected.connect(func(idx: int) -> void:
		_selected_icon_set_idx = idx
		_rebuild_icon_set_detail()
	)
	_attach_list_operations(parts, {
		"kind": "icon_set",
		"get_array": func() -> Array: return _icon_set_db.icon_sets.duplicate() if _icon_set_db != null else [],
		"set_array": func(arr: Array) -> void:
			if _icon_set_db != null:
				_icon_set_db.icon_sets = arr,
		"get_selected": func() -> int: return _selected_icon_set_idx,
		"set_selected": func(idx: int) -> void: _selected_icon_set_idx = idx,
		"create_new": func() -> Variant:
			var entry := IconSetData.new()
			var next_id := _icon_set_db.get_next_icon_set_id() if _icon_set_db != null else 0
			entry.icon_set_id = next_id
			entry.display_name = "アイコン設定 %d" % next_id
			entry.h_frames = 16
			entry.v_frames = 21
			return entry,
		"duplicate_item": func(src: Variant, is_cut: bool) -> Variant:
			var copy := _clone_list_entry(src) as IconSetData
			if copy != null and not is_cut and _icon_set_db != null:
				copy.icon_set_id = _icon_set_db.get_next_icon_set_id()
				copy.display_name = copy.display_name + " (コピー)"
			return copy,
		"refresh": func() -> void:
			_refresh_icon_set_list()
			_rebuild_icon_set_detail(),
		"on_select_changed": func() -> void: _rebuild_icon_set_detail(),
	})
	_icon_set_detail_box = _create_scroll_vbox(parts["right"])


func _refresh_icon_set_list() -> void:
	if _icon_set_list == null or _icon_set_db == null:
		return
	_icon_set_list.clear()
	for entry: IconSetData in _icon_set_db.icon_sets:
		if entry == null:
			continue
		var fname := entry.image_path.get_file() if not entry.image_path.strip_edges().is_empty() else "未指定"
		_icon_set_list.add_item("[%d] %s (%dx%d | %s)" % [
			entry.icon_set_id,
			entry.display_name,
			entry.h_frames,
			entry.v_frames,
			fname,
		])

	if _icon_set_db.icon_sets.is_empty():
		_selected_icon_set_idx = -1
	else:
		_selected_icon_set_idx = clampi(_selected_icon_set_idx, 0, _icon_set_db.icon_sets.size() - 1)
		_icon_set_list.select(_selected_icon_set_idx)


func _on_add_icon_set() -> void:
	if _icon_set_db == null:
		return
	var entry := IconSetData.new()
	var next_id := _icon_set_db.get_next_icon_set_id()
	entry.icon_set_id = next_id
	entry.display_name = "アイコン設定 %d" % next_id
	entry.h_frames = 16
	entry.v_frames = 21
	var arr := _icon_set_db.icon_sets.duplicate()
	arr.append(entry)
	_icon_set_db.icon_sets = arr
	_selected_icon_set_idx = arr.size() - 1
	_mark_dirty()
	_refresh_icon_set_list()
	_rebuild_icon_set_detail()


func _on_dup_icon_set() -> void:
	if _icon_set_db == null or _selected_icon_set_idx < 0 or _selected_icon_set_idx >= _icon_set_db.icon_sets.size():
		return
	var src: IconSetData = _icon_set_db.icon_sets[_selected_icon_set_idx]
	if src == null:
		return
	var copy := src.duplicate(true) as IconSetData
	if copy == null:
		return
	copy.icon_set_id = _icon_set_db.get_next_icon_set_id()
	copy.display_name = copy.display_name + " (コピー)"
	var arr := _icon_set_db.icon_sets.duplicate()
	arr.append(copy)
	_icon_set_db.icon_sets = arr
	_selected_icon_set_idx = arr.size() - 1
	_mark_dirty()
	_refresh_icon_set_list()
	_rebuild_icon_set_detail()


func _on_del_icon_set() -> void:
	if _icon_set_db == null or _selected_icon_set_idx < 0 or _selected_icon_set_idx >= _icon_set_db.icon_sets.size():
		return
	var arr := _icon_set_db.icon_sets.duplicate()
	arr.remove_at(_selected_icon_set_idx)
	_icon_set_db.icon_sets = arr
	_selected_icon_set_idx = mini(_selected_icon_set_idx, arr.size() - 1)
	_mark_dirty()
	_refresh_icon_set_list()
	_rebuild_icon_set_detail()


func _rebuild_icon_set_detail() -> void:
	if _icon_set_detail_box == null:
		return
	_is_rebuilding = true
	_clear_children(_icon_set_detail_box)

	if _icon_set_db == null or _selected_icon_set_idx < 0 or _selected_icon_set_idx >= _icon_set_db.icon_sets.size():
		var empty_lbl := Label.new()
		empty_lbl.text = "左側の「追加」ボタンからアイコン設定を作成してください。"
		empty_lbl.modulate = Color(0.75, 0.80, 0.90)
		_icon_set_detail_box.add_child(empty_lbl)
		_is_rebuilding = false

		return

	var entry: IconSetData = _icon_set_db.icon_sets[_selected_icon_set_idx]
	if entry == null:
		_is_rebuilding = false

		return

	var grid := _create_section_grid(_icon_set_detail_box, "アイコン設定 基本情報", 2)
	_add_int_field(grid, "ID (0始まり連番)", entry, "icon_set_id", 0, 999999, _refresh_icon_set_list)
	_add_text_field(grid, "名前（識別用ラベル）", entry, "display_name", _refresh_icon_set_list)

	var preview_ctrl_ref: Array = [null]
	var preview_info_ref: Array = [null]
	var h_spin_ref: Array = [null]
	var v_spin_ref: Array = [null]

	var refresh_preview := func() -> void:
		var preview: _IconSheetPreview = preview_ctrl_ref[0] as _IconSheetPreview
		var info_lbl: Label = preview_info_ref[0] as Label
		if preview == null:
			return
		var tex := _IconGraphicHelper.load_icon_sheet_texture(entry.image_path)
		preview.set_sheet(tex, entry.h_frames, entry.v_frames, -1)
		if info_lbl != null:
			if tex == null:
				info_lbl.text = "画像未指定または読込不可（合計パターン数: %d）" % entry.get_total_frames()
			else:
				var cell_sz := preview.get_cell_pixel_size()
				info_lbl.text = "画像サイズ: %dx%d px  |  1セル: %dx%d px  |  総パターン数: %d (0〜%d)" % [
					tex.get_width(),
					tex.get_height(),
					cell_sz.x,
					cell_sz.y,
					entry.get_total_frames(),
					maxi(0, entry.get_total_frames() - 1),
				]

	# 横分割数・縦分割数
	for sp_def: Dictionary in [
		{ "label": "横分割数 (h_frames)", "prop": "h_frames", "ref": h_spin_ref },
		{ "label": "縦分割数 (v_frames)", "prop": "v_frames", "ref": v_spin_ref },
	]:
		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(row)

		var lbl := Label.new()
		lbl.text = str(sp_def["label"])
		_configure_wrapping_label(lbl)
		row.add_child(lbl)

		var spin := SpinBox.new()
		spin.min_value = 1
		spin.max_value = 4096
		spin.step = 1
		spin.rounded = true
		spin.custom_minimum_size = Vector2(96, 0)
		spin.value = int(entry.get(str(sp_def["prop"])))
		var prop_name := str(sp_def["prop"])
		spin.value_changed.connect(func(v: float) -> void:
			if _is_rebuilding:
				return
			entry.set(prop_name, maxi(1, int(round(v))))
			_mark_dirty()
			_refresh_icon_set_list()
			refresh_preview.call()
		)
		row.add_child(spin)
		(sp_def["ref"] as Array)[0] = spin

	# 画像パス／画像名選択セクション
	var img_grid := _create_section_grid(_icon_set_detail_box, "アイコン画像設定（graphics/icon 優先 / rtp/standard/graphics/icon）", 1)
	var opt_row := HBoxContainer.new()
	opt_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opt_row.add_theme_constant_override("separation", 6)
	img_grid.add_child(opt_row)

	var opt := OptionButton.new()
	_configure_wrapping_option_button(opt, true)
	opt.add_item("（未指定）", 0)
	opt.set_item_metadata(0, "")
	var icon_paths := _IconGraphicHelper.list_icon_image_paths()
	var current_path := entry.image_path.strip_edges()
	if not current_path.is_empty() and not icon_paths.has(current_path):
		icon_paths.push_back(current_path)
	var sel_idx := 0
	for i in range(icon_paths.size()):
		var p := icon_paths[i]
		opt.add_item(_IconGraphicHelper.format_icon_asset_display_name(p), i + 1)
		opt.set_item_metadata(i + 1, p)
		if p == current_path:
			sel_idx = i + 1
	opt.select(sel_idx)
	opt_row.add_child(opt)

	var auto_btn := Button.new()
	auto_btn.text = "24×24で分割数自動計算"
	opt_row.add_child(auto_btn)

	var path_edit := LineEdit.new()
	path_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	path_edit.placeholder_text = "res://resources/... または ファイル名（例: MrH_IconSet001.png）"
	path_edit.text = current_path
	img_grid.add_child(path_edit)

	opt.item_selected.connect(func(idx: int) -> void:
		if _is_rebuilding:
			return
		var picked := str(opt.get_item_metadata(idx))
		entry.image_path = picked
		path_edit.text = picked
		_IconGraphicHelper.clear_cache()
		_mark_dirty()
		_refresh_icon_set_list()
		refresh_preview.call()
	)
	path_edit.text_changed.connect(func(txt: String) -> void:
		if _is_rebuilding:
			return
		entry.image_path = txt.strip_edges()
		_IconGraphicHelper.clear_cache()
		_mark_dirty()
		_refresh_icon_set_list()
		refresh_preview.call()
	)
	auto_btn.pressed.connect(func() -> void:
		var tex := _IconGraphicHelper.load_icon_sheet_texture(entry.image_path)
		if tex == null:
			return
		var calc_h := maxi(1, int(tex.get_width() / 24))
		var calc_v := maxi(1, int(tex.get_height() / 24))
		entry.h_frames = calc_h
		entry.v_frames = calc_v
		_is_rebuilding = true
		if h_spin_ref[0] != null:
			(h_spin_ref[0] as SpinBox).value = calc_h
		if v_spin_ref[0] != null:
			(v_spin_ref[0] as SpinBox).value = calc_v
		_is_rebuilding = false

		_mark_dirty()
		_refresh_icon_set_list()
		refresh_preview.call()
	)

	# 分割グリッドプレビュー
	var prev_grid := _create_section_grid(_icon_set_detail_box, "分割グリッドプレビュー（row-major: 0始まり 左→右・折り返し）", 1)

	var toolbar := HBoxContainer.new()
	toolbar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toolbar.add_theme_constant_override("separation", 8)
	prev_grid.add_child(toolbar)

	var zoom_lbl := Label.new()
	zoom_lbl.text = "表示倍率:"
	toolbar.add_child(zoom_lbl)

	var zoom_opt := OptionButton.new()
	zoom_opt.add_item("100%", 0)
	zoom_opt.set_item_metadata(0, 1.0)
	zoom_opt.add_item("150%", 1)
	zoom_opt.set_item_metadata(1, 1.5)
	zoom_opt.add_item("200%", 2)
	zoom_opt.set_item_metadata(2, 2.0)
	zoom_opt.select(1)
	toolbar.add_child(zoom_opt)

	var num_check := CheckBox.new()
	num_check.text = "パターン番号表示"
	num_check.button_pressed = true
	toolbar.add_child(num_check)

	var hover_lbl := Label.new()
	hover_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hover_lbl.text = "セルにカーソルを合わせるかクリックするとパターン番号を確認できます"
	hover_lbl.clip_text = true
	hover_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hover_lbl.modulate = Color(0.76, 0.90, 1.0)
	toolbar.add_child(hover_lbl)

	var info_lbl := Label.new()
	info_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_configure_wrapping_label(info_lbl)
	info_lbl.modulate = Color(0.84, 0.92, 0.98)
	prev_grid.add_child(info_lbl)
	preview_info_ref[0] = info_lbl

	var preview_scroll := ScrollContainer.new()
	preview_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_scroll.custom_minimum_size = Vector2(0, 320)
	prev_grid.add_child(preview_scroll)

	var preview := _IconSheetPreview.new()
	preview.set_zoom_scale(1.5)
	preview.pattern_hovered.connect(func(idx: int, row: int, col: int) -> void:
		hover_lbl.text = "カーソル位置: パターン番号 #%d (列 %d, 行 %d)" % [idx, col, row]
	)
	preview.pattern_clicked.connect(func(idx: int) -> void:
		hover_lbl.text = "選択中セル: パターン番号 #%d" % idx
	)
	preview_scroll.add_child(preview)
	preview_ctrl_ref[0] = preview

	zoom_opt.item_selected.connect(func(idx: int) -> void:
		preview.set_zoom_scale(float(zoom_opt.get_item_metadata(idx)))
	)
	num_check.toggled.connect(func(pressed: bool) -> void:
		preview.set_show_numbers(pressed)
	)

	refresh_preview.call()
	_is_rebuilding = false



# ============================================================================
# アニメーションセット / アニメーションパーツ DB 編集 UI
# ============================================================================

const ANIM_START_TARGET_OPTIONS: Array = [
	{ "label": "発動者", "id": 0 },
	{ "label": "対象者", "id": 1 },
	{ "label": "画面中央", "id": 2 },
	{ "label": "全体対象用", "id": 3 },
]

const ANIM_END_TARGET_OPTIONS: Array = [
	{ "label": "発動者", "id": 0 },
	{ "label": "対象者", "id": 1 },
	{ "label": "画面中央", "id": 2 },
	{ "label": "始点と同じ", "id": 3 },
]

const ANIM_ANCHOR_POS_OPTIONS: Array = [
	{ "label": "中央", "id": 0 },
	{ "label": "対象の頭上", "id": 1 },
	{ "label": "対象の足元", "id": 2 },
]


func _get_anim_set_entries() -> Array:
	var out: Array = []
	if _anim_set_db != null:
		for s: AnimationSetData in _anim_set_db.sets:
			if s != null and not s.set_id.is_empty():
				out.append({ "id": s.set_id, "name": s.display_name, "label": "%s (%s)" % [s.display_name, s.set_id] })
	return out


func _get_anim_part_entries() -> Array:
	var out: Array = []
	if _anim_part_db != null:
		for p: AnimationPartData in _anim_part_db.parts:
			if p != null and not p.part_id.is_empty():
				out.append({ "id": p.part_id, "label": "%s (%s)" % [p.display_name, p.part_id] })
	return out


func _get_se_entries() -> Array:
	var out: Array = []
	if _se_db != null:
		for e: AudioEntryData in _se_db.entries:
			if e != null and not e.audio_id.is_empty():
				out.append({ "id": e.audio_id, "label": "%s (%s)" % [e.display_name, e.audio_id] })
	return out


func _build_skill_animation_list_section(
		parent_container: Container,
		title: String,
		skill: SkillData,
		prop_name: String,
		allow_normal_attack: bool) -> void:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 4)
	parent_container.add_child(box)

	var hdr := Label.new()
	hdr.text = "・" + title
	hdr.add_theme_color_override("font_color", Color(0.75, 0.88, 1.0))
	box.add_child(hdr)

	var set_entries := _get_anim_set_entries()
	var list_arr: Array = skill.get(prop_name).duplicate()

	for i in range(list_arr.size()):
		var entry: SkillAnimationEntry = list_arr[i] as SkillAnimationEntry
		if entry == null:
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		box.add_child(row)

		var mode_opt := OptionButton.new()
		mode_opt.add_item("なし", SkillAnimationEntry.SKILL_ANIM_MODE_NONE)
		if allow_normal_attack:
			mode_opt.add_item("通常攻撃のアニメを使用", SkillAnimationEntry.SKILL_ANIM_MODE_NORMAL_ATTACK)
		mode_opt.add_item("アニメセットを参照", SkillAnimationEntry.SKILL_ANIM_MODE_SET)
		var cur_mode_sel := 0
		for mi in range(mode_opt.item_count):
			if mode_opt.get_item_id(mi) == entry.mode:
				cur_mode_sel = mi
				break
		mode_opt.select(cur_mode_sel)

		var set_opt := OptionButton.new()
		_configure_wrapping_option_button(set_opt, true)
		var set_ids: PackedStringArray = PackedStringArray([""])
		set_opt.add_item("（未選択）", 0)
		var sel_set_idx := 0
		for se_i in range(set_entries.size()):
			var sid := str(set_entries[se_i]["id"])
			var idx := set_ids.size()
			set_ids.push_back(sid)
			set_opt.add_item(str(set_entries[se_i]["label"]), idx)
			if sid == entry.animation_set_id:
				sel_set_idx = idx
		if not entry.animation_set_id.is_empty() and sel_set_idx == 0:
			var custom_idx := set_ids.size()
			set_ids.push_back(entry.animation_set_id)
			set_opt.add_item("(未登録) %s" % entry.animation_set_id, custom_idx)
			sel_set_idx = custom_idx
		set_opt.select(sel_set_idx)
		set_opt.disabled = (entry.mode != SkillAnimationEntry.SKILL_ANIM_MODE_SET)

		var row_entry := entry
		mode_opt.item_selected.connect(func(sel_i: int) -> void:
			if _is_rebuilding:
				return
			var new_mode := mode_opt.get_item_id(sel_i)
			row_entry.mode = new_mode
			set_opt.disabled = (new_mode != SkillAnimationEntry.SKILL_ANIM_MODE_SET)
			_mark_dirty()
		)
		set_opt.item_selected.connect(func(sel_i: int) -> void:
			if _is_rebuilding or sel_i < 0 or sel_i >= set_ids.size():
				return
			row_entry.animation_set_id = set_ids[sel_i]
			_mark_dirty()
		)
		row.add_child(mode_opt)
		row.add_child(set_opt)

		var row_idx := i
		var del_btn := Button.new()
		del_btn.text = "削除"
		del_btn.pressed.connect(func() -> void:
			var updated: Array = skill.get(prop_name).duplicate()
			if row_idx >= 0 and row_idx < updated.size():
				updated.remove_at(row_idx)
				skill.set(prop_name, updated)
				_mark_dirty()
				_rebuild_skill_detail()
		)
		row.add_child(del_btn)

	var add_btn := Button.new()
	add_btn.text = "+ アニメーション枠を追加"
	add_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	add_btn.pressed.connect(func() -> void:
		var updated: Array = skill.get(prop_name).duplicate()
		var new_e := SkillAnimationEntry.new()
		new_e.mode = SkillAnimationEntry.SKILL_ANIM_MODE_NONE
		updated.append(new_e)
		skill.set(prop_name, updated)
		_mark_dirty()
		_rebuild_skill_detail()
	)
	box.add_child(add_btn)


func _build_animation_set_tab() -> void:
	var parts := _create_split_tab("アニメーションセット", _on_add_anim_set, _on_dup_anim_set, _on_del_anim_set)
	_anim_set_list = parts["list"]
	_anim_set_list.item_selected.connect(func(idx: int) -> void:
		_selected_anim_set_idx = idx
		_rebuild_anim_set_detail()
	)
	_attach_list_operations(parts, {
		"kind": "anim_set",
		"get_array": func() -> Array: return _anim_set_db.sets.duplicate() if _anim_set_db != null else [],
		"set_array": func(arr: Array) -> void:
			if _anim_set_db != null:
				_anim_set_db.sets = arr,
		"get_selected": func() -> int: return _selected_anim_set_idx,
		"set_selected": func(idx: int) -> void: _selected_anim_set_idx = idx,
		"create_new": func() -> Variant:
			var s := AnimationSetData.new()
			var n := (_anim_set_db.sets.size() if _anim_set_db != null else 0) + 1
			s.set_id = "anim_set_%d" % n
			s.display_name = "新規アニメセット %d" % n
			return s,
		"duplicate_item": func(src: Variant, is_cut: bool) -> Variant:
			var copy := _clone_list_entry(src) as AnimationSetData
			if copy != null and not is_cut and _anim_set_db != null:
				var ids := PackedStringArray()
				for x in _anim_set_db.sets:
					if x != null:
						ids.push_back(x.set_id)
				copy.set_id = _make_unique_list_id(ids, copy.set_id)
				copy.display_name = "%s (複製)" % copy.display_name
			return copy,
		"refresh": func() -> void:
			_refresh_anim_set_list()
			_rebuild_anim_set_detail(),
		"on_select_changed": func() -> void: _rebuild_anim_set_detail(),
	})
	# 戦闘背景DBと同様に、プレビュー欄と設定項目を同一の ScrollContainer 内へ配置し、
	# 下へスクロールすることでプレビュー欄を隠して項目一覧を広く見られるようにする
	var right_scroll_vbox := _create_scroll_vbox(parts["right"])

	_anim_set_preview = _AnimationPreviewControl.new()
	_anim_set_preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_scroll_vbox.add_child(_anim_set_preview)
	_anim_set_preview.set_set_data(null, _anim_part_db, _se_db)

	_anim_set_detail_box = VBoxContainer.new()
	_anim_set_detail_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_anim_set_detail_box.add_theme_constant_override("separation", 10)
	right_scroll_vbox.add_child(_anim_set_detail_box)


func _refresh_anim_set_list() -> void:
	if _anim_set_list == null or _anim_set_db == null:
		return
	_anim_set_list.clear()
	for s: AnimationSetData in _anim_set_db.sets:
		if s == null:
			continue
		_anim_set_list.add_item("%s (%s)" % [s.display_name, s.set_id])
	if _anim_set_db.sets.is_empty():
		_selected_anim_set_idx = -1
	else:
		_selected_anim_set_idx = clampi(_selected_anim_set_idx, 0, _anim_set_db.sets.size() - 1)
		_anim_set_list.select(_selected_anim_set_idx)


func _on_add_anim_set() -> void:
	if _anim_set_db == null:
		return
	var s := AnimationSetData.new()
	var n := _anim_set_db.sets.size() + 1
	s.set_id = "anim_set_%d" % n
	s.display_name = "新規アニメセット %d" % n
	var arr := _anim_set_db.sets.duplicate()
	arr.append(s)
	_anim_set_db.sets = arr
	_selected_anim_set_idx = arr.size() - 1
	_mark_dirty()
	_refresh_anim_set_list()
	_rebuild_anim_set_detail()


func _on_dup_anim_set() -> void:
	if _anim_set_db == null or _selected_anim_set_idx < 0 or _selected_anim_set_idx >= _anim_set_db.sets.size():
		return
	var src: AnimationSetData = _anim_set_db.sets[_selected_anim_set_idx]
	if src == null:
		return
	var copy: AnimationSetData = src.duplicate(true)
	copy.set_id = src.set_id + "_copy"
	copy.display_name = src.display_name + " (コピー)"
	var arr := _anim_set_db.sets.duplicate()
	arr.append(copy)
	_anim_set_db.sets = arr
	_selected_anim_set_idx = arr.size() - 1
	_mark_dirty()
	_refresh_anim_set_list()
	_rebuild_anim_set_detail()


func _on_del_anim_set() -> void:
	if _anim_set_db == null or _selected_anim_set_idx < 0 or _selected_anim_set_idx >= _anim_set_db.sets.size():
		return
	var arr := _anim_set_db.sets.duplicate()
	arr.remove_at(_selected_anim_set_idx)
	_anim_set_db.sets = arr
	_selected_anim_set_idx = mini(_selected_anim_set_idx, arr.size() - 1)
	_mark_dirty()
	_refresh_anim_set_list()
	_rebuild_anim_set_detail()


func _build_anim_part_id_list_section(parent: VBoxContainer, title: String, s: AnimationSetData, prop_name: String) -> void:
	var grid := _create_section_grid(parent, title, 1)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 4)
	grid.add_child(box)

	var part_entries := _get_anim_part_entries()
	var ids: PackedStringArray = s.get(prop_name)
	for i in range(ids.size()):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		box.add_child(row)

		var opt := OptionButton.new()
		_configure_wrapping_option_button(opt, true)
		var opt_ids := PackedStringArray([""])
		opt.add_item("（未選択）", 0)
		var sel := 0
		for pi in range(part_entries.size()):
			var pid := str(part_entries[pi]["id"])
			var idx := opt_ids.size()
			opt_ids.push_back(pid)
			opt.add_item(str(part_entries[pi]["label"]), idx)
			if pid == ids[i]:
				sel = idx
		if not ids[i].is_empty() and sel == 0:
			var custom_idx := opt_ids.size()
			opt_ids.push_back(ids[i])
			opt.add_item("(未登録) %s" % ids[i], custom_idx)
			sel = custom_idx
		opt.select(sel)
		var row_i := i
		opt.item_selected.connect(func(si: int) -> void:
			if _is_rebuilding or si < 0 or si >= opt_ids.size():
				return
			var upd: PackedStringArray = s.get(prop_name)
			if row_i >= 0 and row_i < upd.size():
				upd[row_i] = opt_ids[si]
				s.set(prop_name, upd)
				_mark_dirty()
		)
		row.add_child(opt)

		var del_btn := Button.new()
		del_btn.text = "削除"
		del_btn.pressed.connect(func() -> void:
			var upd: PackedStringArray = s.get(prop_name)
			if row_i >= 0 and row_i < upd.size():
				upd.remove_at(row_i)
				s.set(prop_name, upd)
				_mark_dirty()
				_rebuild_anim_set_detail()
		)
		row.add_child(del_btn)

	var add_btn := Button.new()
	add_btn.text = "+ アニメーションパーツを追加"
	add_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	add_btn.pressed.connect(func() -> void:
		var upd: PackedStringArray = s.get(prop_name)
		upd.push_back(str(part_entries[0]["id"]) if not part_entries.is_empty() else "")
		s.set(prop_name, upd)
		_mark_dirty()
		_rebuild_anim_set_detail()
	)
	box.add_child(add_btn)


func _rebuild_anim_set_detail() -> void:
	if _anim_set_detail_box == null:
		return
	_is_rebuilding = true
	_clear_children(_anim_set_detail_box)
	if _anim_set_db == null or _selected_anim_set_idx < 0 or _selected_anim_set_idx >= _anim_set_db.sets.size():
		if _anim_set_preview != null:
			_anim_set_preview.set_set_data(null, _anim_part_db, _se_db)
		var hint := Label.new()
		hint.text = "左の一覧からアニメーションセットを選択するか、「追加」で新規作成してください。"
		_anim_set_detail_box.add_child(hint)
		_is_rebuilding = false

		return

	var s: AnimationSetData = _anim_set_db.sets[_selected_anim_set_idx]
	if s == null:
		if _anim_set_preview != null:
			_anim_set_preview.set_set_data(null, _anim_part_db, _se_db)
		_is_rebuilding = false

		return

	if _anim_set_preview != null:
		_anim_set_preview.set_set_data(s, _anim_part_db, _se_db)

	var basic := _create_section_grid(_anim_set_detail_box, "アニメーションセット基本設定 (animation_set_database.tres)", 2)
	_add_text_field(basic, "セットID", s, "set_id", _refresh_anim_set_list)
	_add_text_field(basic, "表示名", s, "display_name", _refresh_anim_set_list)
	_add_int_field(basic, "次アニメセット表示ウェイトフレーム数 (60fps)", s, "next_set_wait_frames", 0, 99999)
	var wait_note := Label.new()
	wait_note.text = "※ 0 = 待機せず次セット／ダメージポップアップ等へ進む"
	wait_note.modulate = Color(0.68, 0.76, 0.86)
	_configure_wrapping_label(wait_note)
	basic.add_child(wait_note)

	_build_anim_part_id_list_section(_anim_set_detail_box, "初回再生アニメ（演出開始時に1回だけ再生・複数可）", s, "initial_part_ids")
	_build_anim_part_id_list_section(_anim_set_detail_box, "対象ごと再生のアニメ（対象バトラーごとに再生・複数可）", s, "per_target_part_ids")
	_is_rebuilding = false



func _build_animation_part_tab() -> void:
	var parts := _create_split_tab("アニメーションパーツ", _on_add_anim_part, _on_dup_anim_part, _on_del_anim_part)
	_anim_part_list = parts["list"]
	_anim_part_list.item_selected.connect(func(idx: int) -> void:
		_selected_anim_part_idx = idx
		_rebuild_anim_part_detail()
	)
	_attach_list_operations(parts, {
		"kind": "anim_part",
		"get_array": func() -> Array: return _anim_part_db.parts.duplicate() if _anim_part_db != null else [],
		"set_array": func(arr: Array) -> void:
			if _anim_part_db != null:
				_anim_part_db.parts = arr,
		"get_selected": func() -> int: return _selected_anim_part_idx,
		"set_selected": func(idx: int) -> void: _selected_anim_part_idx = idx,
		"create_new": func() -> Variant:
			var p := AnimationPartData.new()
			var n := (_anim_part_db.parts.size() if _anim_part_db != null else 0) + 1
			p.part_id = "anim_part_%d" % n
			p.display_name = "新規アニメパーツ %d" % n
			return p,
		"duplicate_item": func(src: Variant, is_cut: bool) -> Variant:
			var copy := _clone_list_entry(src) as AnimationPartData
			if copy != null and not is_cut and _anim_part_db != null:
				var ids := PackedStringArray()
				for x in _anim_part_db.parts:
					if x != null:
						ids.push_back(x.part_id)
				copy.part_id = _make_unique_list_id(ids, copy.part_id)
				copy.display_name = "%s (複製)" % copy.display_name
			return copy,
		"refresh": func() -> void:
			_refresh_anim_part_list()
			_rebuild_anim_part_detail(),
		"on_select_changed": func() -> void: _rebuild_anim_part_detail(),
	})
	# 戦闘背景DBと同様に、プレビュー欄と設定項目を同一の ScrollContainer 内へ配置し、
	# 下へスクロールすることでプレビュー欄を隠して項目一覧を広く見られるようにする
	var right_scroll_vbox := _create_scroll_vbox(parts["right"])

	_anim_part_preview = _AnimationPreviewControl.new()
	_anim_part_preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_scroll_vbox.add_child(_anim_part_preview)
	_anim_part_preview.set_part_data(null, _se_db)

	_anim_part_detail_box = VBoxContainer.new()
	_anim_part_detail_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_anim_part_detail_box.add_theme_constant_override("separation", 10)
	right_scroll_vbox.add_child(_anim_part_detail_box)


func _refresh_anim_part_list() -> void:
	if _anim_part_list == null or _anim_part_db == null:
		return
	_anim_part_list.clear()
	for p: AnimationPartData in _anim_part_db.parts:
		if p == null:
			continue
		_anim_part_list.add_item("%s (%s)" % [p.display_name, p.part_id])
	if _anim_part_db.parts.is_empty():
		_selected_anim_part_idx = -1
	else:
		_selected_anim_part_idx = clampi(_selected_anim_part_idx, 0, _anim_part_db.parts.size() - 1)
		_anim_part_list.select(_selected_anim_part_idx)


func _on_add_anim_part() -> void:
	if _anim_part_db == null:
		return
	var p := AnimationPartData.new()
	var n := _anim_part_db.parts.size() + 1
	p.part_id = "anim_part_%d" % n
	p.display_name = "新規アニメパーツ %d" % n
	var arr := _anim_part_db.parts.duplicate()
	arr.append(p)
	_anim_part_db.parts = arr
	_selected_anim_part_idx = arr.size() - 1
	_mark_dirty()
	_refresh_anim_part_list()
	_rebuild_anim_part_detail()


func _on_dup_anim_part() -> void:
	if _anim_part_db == null or _selected_anim_part_idx < 0 or _selected_anim_part_idx >= _anim_part_db.parts.size():
		return
	var src: AnimationPartData = _anim_part_db.parts[_selected_anim_part_idx]
	if src == null:
		return
	var copy: AnimationPartData = src.duplicate(true)
	copy.part_id = src.part_id + "_copy"
	copy.display_name = src.display_name + " (コピー)"
	var arr := _anim_part_db.parts.duplicate()
	arr.append(copy)
	_anim_part_db.parts = arr
	_selected_anim_part_idx = arr.size() - 1
	_mark_dirty()
	_refresh_anim_part_list()
	_rebuild_anim_part_detail()


func _on_del_anim_part() -> void:
	if _anim_part_db == null or _selected_anim_part_idx < 0 or _selected_anim_part_idx >= _anim_part_db.parts.size():
		return
	var arr := _anim_part_db.parts.duplicate()
	arr.remove_at(_selected_anim_part_idx)
	_anim_part_db.parts = arr
	_selected_anim_part_idx = mini(_selected_anim_part_idx, arr.size() - 1)
	_mark_dirty()
	_refresh_anim_part_list()
	_rebuild_anim_part_detail()


func _add_anim_range_field(grid: GridContainer, label_text: String, target: Object, min_prop: String, max_prop: String, min_lim: float, max_lim: float, step_val: float, on_changed: Callable = Callable()) -> void:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 6)
	grid.add_child(row)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(150, 0)
	row.add_child(lbl)

	var min_lbl := Label.new()
	min_lbl.text = "下限:"
	row.add_child(min_lbl)
	var min_spin := SpinBox.new()
	min_spin.min_value = min_lim
	min_spin.max_value = max_lim
	min_spin.step = step_val
	min_spin.custom_minimum_size = Vector2(82, 0)
	min_spin.value = float(target.get(min_prop))
	min_spin.value_changed.connect(func(v: float) -> void:
		if _is_rebuilding:
			return
		target.set(min_prop, v)
		_mark_dirty()
		if on_changed.is_valid():
			on_changed.call()
	)
	row.add_child(min_spin)

	var max_lbl := Label.new()
	max_lbl.text = "上限:"
	row.add_child(max_lbl)
	var max_spin := SpinBox.new()
	max_spin.min_value = min_lim
	max_spin.max_value = max_lim
	max_spin.step = step_val
	max_spin.custom_minimum_size = Vector2(82, 0)
	max_spin.value = float(target.get(max_prop))
	max_spin.value_changed.connect(func(v: float) -> void:
		if _is_rebuilding:
			return
		target.set(max_prop, v)
		_mark_dirty()
		if on_changed.is_valid():
			on_changed.call()
	)
	row.add_child(max_spin)


func _rebuild_anim_part_detail() -> void:
	if _anim_part_detail_box == null:
		return
	_is_rebuilding = true
	_clear_children(_anim_part_detail_box)
	if _anim_part_db == null or _selected_anim_part_idx < 0 or _selected_anim_part_idx >= _anim_part_db.parts.size():
		if _anim_part_preview != null:
			_anim_part_preview.set_part_data(null, _se_db)
		var hint := Label.new()
		hint.text = "左の一覧からアニメーションパーツを選択するか、「追加」で新規作成してください。"
		_anim_part_detail_box.add_child(hint)
		_is_rebuilding = false

		return

	var p: AnimationPartData = _anim_part_db.parts[_selected_anim_part_idx]
	if p == null:
		if _anim_part_preview != null:
			_anim_part_preview.set_part_data(null, _se_db)
		_is_rebuilding = false

		return

	if _anim_part_preview != null:
		_anim_part_preview.set_part_data(p, _se_db, _anim_part_db)

	var on_part_guide_changed := func() -> void:
		if _anim_part_preview != null:
			_anim_part_preview.refresh_guide()

	var basic := _create_section_grid(_anim_part_detail_box, "基本設定 (animation_part_database.tres)", 2)
	_add_text_field(basic, "パーツID", p, "part_id", _refresh_anim_part_list)
	_add_text_field(basic, "表示名", p, "display_name", _refresh_anim_part_list)

	# 再生アニメファイル（effects フォルダから列挙）
	var file_row := HBoxContainer.new()
	file_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	file_row.add_theme_constant_override("separation", 6)
	basic.add_child(file_row)
	var f_lbl := Label.new()
	f_lbl.text = "再生アニメファイル"
	f_lbl.custom_minimum_size = Vector2(130, 0)
	file_row.add_child(f_lbl)
	var f_opt := OptionButton.new()
	_configure_wrapping_option_button(f_opt, true)
	var eff_files: PackedStringArray = _EffectAnimationHelper.list_effect_files()
	var f_ids := PackedStringArray([""])
	f_opt.add_item("（未設定）", 0)
	var sel_f := 0
	for ef: String in eff_files:
		var idx := f_ids.size()
		f_ids.push_back(ef)
		f_opt.add_item(_EffectAnimationHelper.format_effect_display_name(ef), idx)
		if ef == p.effect_file:
			sel_f = idx
	if not p.effect_file.is_empty() and sel_f == 0:
		var custom_idx := f_ids.size()
		f_ids.push_back(p.effect_file)
		f_opt.add_item("(未検出) %s" % p.effect_file, custom_idx)
		sel_f = custom_idx
	f_opt.select(sel_f)
	f_opt.item_selected.connect(func(si: int) -> void:
		if _is_rebuilding or si < 0 or si >= f_ids.size():
			return
		p.effect_file = f_ids[si]
		_mark_dirty()
		if _anim_part_preview != null:
			_anim_part_preview.refresh_guide()
	)
	file_row.add_child(f_opt)
	var f_reload_btn := Button.new()
	f_reload_btn.text = "再読込"
	f_reload_btn.pressed.connect(func() -> void: _rebuild_anim_part_detail())
	file_row.add_child(f_reload_btn)

	_add_int_field(basic, "次アニメパーツ表示ウェイトフレーム数 (60fps)", p, "next_part_wait_frames", 0, 99999)

	# 始点設定
	var start_grid := _create_section_grid(_anim_part_detail_box, "始点設定（基準位置は発動者／対象者のときのみ有効）", 2)
	_add_enum_field(start_grid, "始点基準対象", p, "start_target_type", ANIM_START_TARGET_OPTIONS, func() -> void: call_deferred("_rebuild_anim_part_detail"))
	if p.start_target_type == AnimationPartData.ANIM_TARGET_ACTOR or p.start_target_type == AnimationPartData.ANIM_TARGET_TARGET:
		_add_enum_field(start_grid, "始点基準位置", p, "start_anchor_pos", ANIM_ANCHOR_POS_OPTIONS, on_part_guide_changed)
	else:
		var na_s := Label.new()
		na_s.text = "始点基準位置: （発動者／対象者以外のため無効）"
		na_s.modulate = Color(0.65, 0.70, 0.78)
		start_grid.add_child(na_s)
	_add_anim_range_field(start_grid, "始点X座標ズレ", p, "start_offset_x_min", "start_offset_x_max", -9999.0, 9999.0, 1.0, on_part_guide_changed)
	_add_anim_range_field(start_grid, "始点Y座標ズレ", p, "start_offset_y_min", "start_offset_y_max", -9999.0, 9999.0, 1.0, on_part_guide_changed)
	_add_anim_range_field(start_grid, "横始点拡大率", p, "start_scale_x_min", "start_scale_x_max", 0.0, 2000.0, 0.05)
	_add_anim_range_field(start_grid, "縦始点拡大率", p, "start_scale_y_min", "start_scale_y_max", 0.0, 2000.0, 0.05)
	_add_float_field(start_grid, "始点X軸回転 (度)", p, "start_rot_x", -360.0, 360.0, 1.0)
	_add_float_field(start_grid, "始点Y軸回転 (度)", p, "start_rot_y", -360.0, 360.0, 1.0)
	_add_float_field(start_grid, "始点Z軸回転 (度)", p, "start_rot_z", -360.0, 360.0, 1.0)
	_add_bool_field(start_grid, "移動方向を向く（Z軸自動補正）", p, "start_orient_to_move")

	# 中間点設定（ON時のみ始点→中間点→終点の2区間補間）
	var mid_grid := _create_section_grid(_anim_part_detail_box, "中間点設定（ON時のみ有効・基準位置は発動者／対象者のときのみ有効）", 2)
	_add_bool_field(mid_grid, "中間点を使用する", p, "mid_enabled", func() -> void:
		if not p.mid_enabled and p.end_target_type == AnimationPartData.ANIM_TARGET_SAME_AS_MID:
			p.end_target_type = AnimationPartData.ANIM_TARGET_SAME_AS_START
		call_deferred("_rebuild_anim_part_detail")
	)
	if p.mid_enabled:
		_add_float_field(mid_grid, "中間点の再生位置 (0.01～0.99)", p, "mid_ratio", 0.01, 0.99, 0.01, on_part_guide_changed)
		_add_enum_field(mid_grid, "中間点基準対象", p, "mid_target_type", ANIM_END_TARGET_OPTIONS, func() -> void: call_deferred("_rebuild_anim_part_detail"))
		if p.mid_target_type == AnimationPartData.ANIM_TARGET_ACTOR or p.mid_target_type == AnimationPartData.ANIM_TARGET_TARGET:
			_add_enum_field(mid_grid, "中間点基準位置", p, "mid_anchor_pos", ANIM_ANCHOR_POS_OPTIONS, on_part_guide_changed)
		else:
			var na_m := Label.new()
			na_m.text = "中間点基準位置: （発動者／対象者以外のため無効）"
			na_m.modulate = Color(0.65, 0.70, 0.78)
			mid_grid.add_child(na_m)
		_add_anim_range_field(mid_grid, "中間点X座標ズレ", p, "mid_offset_x_min", "mid_offset_x_max", -9999.0, 9999.0, 1.0, on_part_guide_changed)
		_add_anim_range_field(mid_grid, "中間点Y座標ズレ", p, "mid_offset_y_min", "mid_offset_y_max", -9999.0, 9999.0, 1.0, on_part_guide_changed)
		_add_anim_range_field(mid_grid, "横中間点拡大率", p, "mid_scale_x_min", "mid_scale_x_max", 0.0, 2000.0, 0.05)
		_add_anim_range_field(mid_grid, "縦中間点拡大率", p, "mid_scale_y_min", "mid_scale_y_max", 0.0, 2000.0, 0.05)
		_add_float_field(mid_grid, "中間点X軸回転 (度)", p, "mid_rot_x", -360.0, 360.0, 1.0)
		_add_float_field(mid_grid, "中間点Y軸回転 (度)", p, "mid_rot_y", -360.0, 360.0, 1.0)
		_add_float_field(mid_grid, "中間点Z軸回転 (度)", p, "mid_rot_z", -360.0, 360.0, 1.0)
		_add_bool_field(mid_grid, "移動方向を向く（Z軸自動補正）", p, "mid_orient_to_move")
	else:
		var mid_hint := Label.new()
		mid_hint.text = "※ OFF のため、従来どおり「始点 → 終点」で補間されます。"
		mid_hint.modulate = Color(0.68, 0.76, 0.86)
		_configure_wrapping_label(mid_hint)
		mid_grid.add_child(mid_hint)

	# 終点設定
	var end_target_opts: Array = ANIM_END_TARGET_OPTIONS.duplicate()
	if p.mid_enabled:
		end_target_opts.append({ "label": "中間点と同じ", "id": AnimationPartData.ANIM_TARGET_SAME_AS_MID })
	elif p.end_target_type == AnimationPartData.ANIM_TARGET_SAME_AS_MID:
		p.end_target_type = AnimationPartData.ANIM_TARGET_SAME_AS_START
	var end_grid := _create_section_grid(_anim_part_detail_box, "終点設定（基準位置は発動者／対象者のときのみ有効）", 2)
	_add_enum_field(end_grid, "終点基準対象", p, "end_target_type", end_target_opts, func() -> void: call_deferred("_rebuild_anim_part_detail"))
	if p.end_target_type == AnimationPartData.ANIM_TARGET_ACTOR or p.end_target_type == AnimationPartData.ANIM_TARGET_TARGET:
		_add_enum_field(end_grid, "終点基準位置", p, "end_anchor_pos", ANIM_ANCHOR_POS_OPTIONS, on_part_guide_changed)
	else:
		var na_e := Label.new()
		na_e.text = "終点基準位置: （発動者／対象者以外のため無効）"
		na_e.modulate = Color(0.65, 0.70, 0.78)
		end_grid.add_child(na_e)
	_add_anim_range_field(end_grid, "終点X座標ズレ", p, "end_offset_x_min", "end_offset_x_max", -9999.0, 9999.0, 1.0, on_part_guide_changed)
	_add_anim_range_field(end_grid, "終点Y座標ズレ", p, "end_offset_y_min", "end_offset_y_max", -9999.0, 9999.0, 1.0, on_part_guide_changed)
	_add_anim_range_field(end_grid, "横終点拡大率", p, "end_scale_x_min", "end_scale_x_max", 0.0, 2000.0, 0.05)
	_add_anim_range_field(end_grid, "縦終点拡大率", p, "end_scale_y_min", "end_scale_y_max", 0.0, 2000.0, 0.05)
	_add_float_field(end_grid, "終点X軸回転 (度)", p, "end_rot_x", -360.0, 360.0, 1.0)
	_add_float_field(end_grid, "終点Y軸回転 (度)", p, "end_rot_y", -360.0, 360.0, 1.0)
	_add_float_field(end_grid, "終点Z軸回転 (度)", p, "end_rot_z", -360.0, 360.0, 1.0)
	_add_bool_field(end_grid, "移動方向を向く（Z軸自動補正）", p, "end_orient_to_move")

	# 曲線移動誤差（中間点ON時は前半/後半の2区間対応）
	if p.mid_enabled:
		var curve_grid := _create_section_grid(_anim_part_detail_box, "曲線移動誤差（前半: 始点→中間点 / 後半: 中間点→終点）", 2)
		_add_anim_range_field(curve_grid, "曲線移動X誤差（前半）", p, "curve_offset_x_min", "curve_offset_x_max", -9999.0, 9999.0, 1.0, on_part_guide_changed)
		_add_anim_range_field(curve_grid, "曲線移動Y誤差（前半）", p, "curve_offset_y_min", "curve_offset_y_max", -9999.0, 9999.0, 1.0, on_part_guide_changed)
		_add_anim_range_field(curve_grid, "曲線移動X誤差（後半）", p, "curve_offset_2_x_min", "curve_offset_2_x_max", -9999.0, 9999.0, 1.0, on_part_guide_changed)
		_add_anim_range_field(curve_grid, "曲線移動Y誤差（後半）", p, "curve_offset_2_y_min", "curve_offset_2_y_max", -9999.0, 9999.0, 1.0, on_part_guide_changed)
	else:
		var curve_grid := _create_section_grid(_anim_part_detail_box, "曲線移動誤差（始点→終点の制御点ランダムズレ）", 2)
		_add_anim_range_field(curve_grid, "曲線移動X誤差", p, "curve_offset_x_min", "curve_offset_x_max", -9999.0, 9999.0, 1.0, on_part_guide_changed)
		_add_anim_range_field(curve_grid, "曲線移動Y誤差", p, "curve_offset_y_min", "curve_offset_y_max", -9999.0, 9999.0, 1.0, on_part_guide_changed)

	# 再生終了後連鎖設定
	var chain_grid := _create_section_grid(_anim_part_detail_box, "再生終了後連鎖設定（始点は直前パーツの終了座標を使用・上限10回）", 2)
	var chain_row := HBoxContainer.new()
	chain_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chain_row.add_theme_constant_override("separation", 6)
	chain_grid.add_child(chain_row)
	var c_lbl := Label.new()
	c_lbl.text = "再生終了後再生アニメ"
	c_lbl.custom_minimum_size = Vector2(150, 0)
	c_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chain_row.add_child(c_lbl)
	var c_opt := OptionButton.new()
	c_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c_opt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c_opt.fit_to_longest_item = false
	c_opt.clip_text = true
	c_opt.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	c_opt.autowrap_mode = TextServer.AUTOWRAP_OFF
	var part_entries := _get_anim_part_entries()
	var c_ids := PackedStringArray([""])
	c_opt.add_item("（なし）", 0)
	var sel_c := 0
	for pi in range(part_entries.size()):
		var pid := str(part_entries[pi]["id"])
		var idx := c_ids.size()
		c_ids.push_back(pid)
		c_opt.add_item(str(part_entries[pi]["label"]), idx)
		if pid == p.on_end_part_id:
			sel_c = idx
	if not p.on_end_part_id.is_empty() and sel_c == 0:
		var custom_c_idx := c_ids.size()
		c_ids.push_back(p.on_end_part_id)
		c_opt.add_item("(未登録) %s" % p.on_end_part_id, custom_c_idx)
		sel_c = custom_c_idx
	c_opt.select(sel_c)
	c_opt.item_selected.connect(func(si: int) -> void:
		if _is_rebuilding or si < 0 or si >= c_ids.size():
			return
		p.on_end_part_id = c_ids[si]
		_mark_dirty()
	)
	chain_row.add_child(c_opt)
	_add_int_field(chain_grid, "再生終了前倒しフレーム (60fps)", p, "end_lead_frames", 0, 99999)

	# 再生効果音リスト
	var se_grid := _create_section_grid(_anim_part_detail_box, "再生効果音（SEデータベース参照・再生フレーム数は60fps基準）", 1)
	var se_box := VBoxContainer.new()
	se_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	se_box.add_theme_constant_override("separation", 6)
	se_grid.add_child(se_box)
	var se_entries := _get_se_entries()
	var se_arr: Array = p.se_entries.duplicate()
	for i in range(se_arr.size()):
		var entry: AnimationSeEntry = se_arr[i] as AnimationSeEntry
		if entry == null:
			continue
		var srow := HBoxContainer.new()
		srow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		srow.add_theme_constant_override("separation", 8)
		se_box.add_child(srow)

		var se_lbl := Label.new()
		se_lbl.text = "効果音:"
		se_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		srow.add_child(se_lbl)

		var se_opt := OptionButton.new()
		se_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		se_opt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		se_opt.custom_minimum_size = Vector2(220, 0)
		se_opt.fit_to_longest_item = false
		se_opt.clip_text = true
		se_opt.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		se_opt.autowrap_mode = TextServer.AUTOWRAP_OFF
		var se_ids := PackedStringArray([""])
		se_opt.add_item("（未選択）", 0)
		var sel_se := 0
		for si in range(se_entries.size()):
			var sid := str(se_entries[si]["id"])
			var idx := se_ids.size()
			se_ids.push_back(sid)
			se_opt.add_item(str(se_entries[si]["label"]), idx)
			if sid == entry.se_id:
				sel_se = idx
		if not entry.se_id.is_empty() and sel_se == 0:
			var custom_idx := se_ids.size()
			se_ids.push_back(entry.se_id)
			se_opt.add_item("(未登録) %s" % entry.se_id, custom_idx)
			sel_se = custom_idx
		se_opt.select(sel_se)
		var se_ref := entry
		se_opt.item_selected.connect(func(sel_i: int) -> void:
			if _is_rebuilding or sel_i < 0 or sel_i >= se_ids.size():
				return
			se_ref.se_id = se_ids[sel_i]
			_mark_dirty()
		)
		srow.add_child(se_opt)

		var flbl := Label.new()
		flbl.text = "フレーム:"
		flbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		srow.add_child(flbl)
		var fspin := SpinBox.new()
		fspin.min_value = 0
		fspin.max_value = 9999
		fspin.step = 1
		fspin.custom_minimum_size = Vector2(92, 0)
		fspin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		fspin.value = entry.frame
		fspin.value_changed.connect(func(v: float) -> void:
			if _is_rebuilding:
				return
			se_ref.frame = maxi(0, int(v))
			_mark_dirty()
		)
		srow.add_child(fspin)

		var row_idx := i
		var del_se := Button.new()
		del_se.text = "削除"
		del_se.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		del_se.pressed.connect(func() -> void:
			var upd := p.se_entries.duplicate()
			if row_idx >= 0 and row_idx < upd.size():
				upd.remove_at(row_idx)
				p.se_entries = upd
				_mark_dirty()
				_rebuild_anim_part_detail()
		)
		srow.add_child(del_se)

	var add_se_btn := Button.new()
	add_se_btn.text = "+ 効果音を追加"
	add_se_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	add_se_btn.pressed.connect(func() -> void:
		var upd := p.se_entries.duplicate()
		var ne := AnimationSeEntry.new()
		ne.frame = 0
		upd.append(ne)
		p.se_entries = upd
		_mark_dirty()
		_rebuild_anim_part_detail()
	)
	se_box.add_child(add_se_btn)

	_is_rebuilding = false



# ============================================================================
# 戦闘難易度DB 編集タブ
# ============================================================================

const DIFFICULTY_ESCAPE_MODE_OPTIONS := [
	{ "id": BattleDifficultyData.ESCAPE_MODE_UNCHANGED, "label": "変更なし" },
	{ "id": BattleDifficultyData.ESCAPE_MODE_GUARANTEED, "label": "確定逃走" },
	{ "id": BattleDifficultyData.ESCAPE_MODE_FORBIDDEN, "label": "逃走不可" },
	{ "id": BattleDifficultyData.ESCAPE_MODE_RATE, "label": "割合で設定" },
]

const DIFFICULTY_RECOVERY_MODE_OPTIONS := [
	{ "id": BattleDifficultyData.POST_BATTLE_RECOVERY_UNCHANGED, "label": "変更なし" },
	{ "id": BattleDifficultyData.POST_BATTLE_RECOVERY_MODIFIED, "label": "変更あり" },
]


func _build_battle_difficulty_tab() -> void:
	var parts := _create_split_tab("戦闘難易度DB", _on_add_battle_difficulty, _on_dup_battle_difficulty, _on_del_battle_difficulty)
	_battle_difficulty_list = parts["list"]
	_battle_difficulty_list.item_selected.connect(func(idx: int) -> void:
		_selected_battle_difficulty_idx = idx
		_rebuild_battle_difficulty_detail()
	)
	_attach_list_operations(parts, {
		"kind": "battle_difficulty",
		"get_array": func() -> Array: return _battle_difficulty_db.difficulties.duplicate() if _battle_difficulty_db != null else [],
		"set_array": func(arr: Array) -> void:
			if _battle_difficulty_db != null:
				_battle_difficulty_db.difficulties = arr,
		"get_selected": func() -> int: return _selected_battle_difficulty_idx,
		"set_selected": func(idx: int) -> void: _selected_battle_difficulty_idx = idx,
		"create_new": func() -> Variant:
			var d := BattleDifficultyData.new()
			var n := (_battle_difficulty_db.difficulties.size() if _battle_difficulty_db != null else 0) + 1
			d.difficulty_id = "difficulty_%d" % n
			d.display_name = "難易度 %d" % n
			return d,
		"duplicate_item": func(src: Variant, is_cut: bool) -> Variant:
			var d := _clone_list_entry(src) as BattleDifficultyData
			if d != null and not is_cut and _battle_difficulty_db != null:
				var ids := PackedStringArray()
				for x in _battle_difficulty_db.difficulties:
					if x != null:
						ids.push_back(x.difficulty_id)
				d.difficulty_id = _make_unique_list_id(ids, d.difficulty_id)
				d.display_name = "%s (複製)" % d.display_name
			return d,
		"refresh": func() -> void:
			_refresh_battle_difficulty_list()
			_rebuild_battle_difficulty_detail(),
		"on_select_changed": func() -> void: _rebuild_battle_difficulty_detail(),
	})
	_battle_difficulty_detail_box = _create_scroll_vbox(parts["right"])


func _refresh_battle_difficulty_list() -> void:
	if _battle_difficulty_list == null:
		return
	_battle_difficulty_list.clear()
	if _battle_difficulty_db == null:
		return
	for i in range(_battle_difficulty_db.difficulties.size()):
		var d: BattleDifficultyData = _battle_difficulty_db.difficulties[i]
		if d == null:
			continue
		_battle_difficulty_list.add_item("%02d: %s (%s)" % [i + 1, d.display_name, d.difficulty_id])
	if _battle_difficulty_db.difficulties.is_empty():
		_selected_battle_difficulty_idx = -1
	else:
		_selected_battle_difficulty_idx = clampi(_selected_battle_difficulty_idx, 0, _battle_difficulty_db.difficulties.size() - 1)
		_battle_difficulty_list.select(_selected_battle_difficulty_idx)


func _on_add_battle_difficulty() -> void:
	if _battle_difficulty_db == null:
		return
	var d := BattleDifficultyData.new()
	var n := _battle_difficulty_db.difficulties.size() + 1
	d.difficulty_id = "difficulty_%d" % n
	d.display_name = "難易度 %d" % n
	var arr := _battle_difficulty_db.difficulties
	arr.append(d)
	_battle_difficulty_db.difficulties = arr
	_selected_battle_difficulty_idx = arr.size() - 1
	_mark_dirty()
	_refresh_battle_difficulty_list()
	_rebuild_battle_difficulty_detail()


func _on_dup_battle_difficulty() -> void:
	if _battle_difficulty_db == null or _selected_battle_difficulty_idx < 0 or _selected_battle_difficulty_idx >= _battle_difficulty_db.difficulties.size():
		return
	var src: BattleDifficultyData = _battle_difficulty_db.difficulties[_selected_battle_difficulty_idx]
	if src == null:
		return
	var dup := src.duplicate(true) as BattleDifficultyData
	dup.difficulty_id = "%s_copy" % src.difficulty_id
	dup.display_name = "%s (複製)" % src.display_name
	var arr := _battle_difficulty_db.difficulties
	arr.append(dup)
	_battle_difficulty_db.difficulties = arr
	_selected_battle_difficulty_idx = arr.size() - 1
	_mark_dirty()
	_refresh_battle_difficulty_list()
	_rebuild_battle_difficulty_detail()


func _on_del_battle_difficulty() -> void:
	if _battle_difficulty_db == null or _selected_battle_difficulty_idx < 0 or _selected_battle_difficulty_idx >= _battle_difficulty_db.difficulties.size():
		return
	var arr := _battle_difficulty_db.difficulties
	arr.remove_at(_selected_battle_difficulty_idx)
	_battle_difficulty_db.difficulties = arr
	_selected_battle_difficulty_idx = mini(_selected_battle_difficulty_idx, arr.size() - 1)
	_mark_dirty()
	_refresh_battle_difficulty_list()
	_rebuild_battle_difficulty_detail()


func _rebuild_battle_difficulty_detail() -> void:
	if _battle_difficulty_detail_box == null:
		return
	_clear_children(_battle_difficulty_detail_box)
	if _battle_difficulty_db == null or _selected_battle_difficulty_idx < 0 or _selected_battle_difficulty_idx >= _battle_difficulty_db.difficulties.size():
		return
	var d: BattleDifficultyData = _battle_difficulty_db.difficulties[_selected_battle_difficulty_idx]
	if d == null:
		return

	_is_rebuilding = true

	var basic_grid := _create_section_grid(_battle_difficulty_detail_box, "基本情報", 2)
	_add_text_field(basic_grid, "難易度ID", d, "difficulty_id", _refresh_battle_difficulty_list)
	_add_text_field(basic_grid, "表示名", d, "display_name", _refresh_battle_difficulty_list)

	var desc_grid := _create_section_grid(_battle_difficulty_detail_box, "説明文", 1)
	_add_text_field(desc_grid, "説明文", d, "description")

	var cond_grid := _create_section_grid(_battle_difficulty_detail_box, "選択条件", 1)
	_add_string_option_field_stacked(cond_grid, "選択可能フラグ（未指定時は常時選択可能）", d, "selectable_flag_key", _get_flag_entries(), "指定なし（常時選択可能）")

	var rate_grid := _create_section_grid(_battle_difficulty_detail_box, "敵パラメータ割合補正（0.0基準 / 実効倍率 = max(0.0, 1.0 + 割合) 例: -0.5=0.5倍, 0.5=1.5倍）", 3)
	_add_float_field(rate_grid, "最大HP割合", d, "max_hp_rate", -1.0, 100.0, 0.01)
	_add_float_field(rate_grid, "最大MP割合", d, "max_mp_rate", -1.0, 100.0, 0.01)
	_add_float_field(rate_grid, "攻撃力割合", d, "attack_rate", -1.0, 100.0, 0.01)
	_add_float_field(rate_grid, "防御力割合", d, "defense_rate", -1.0, 100.0, 0.01)
	_add_float_field(rate_grid, "魔法力割合", d, "magic_attack_rate", -1.0, 100.0, 0.01)
	_add_float_field(rate_grid, "抵抗力割合", d, "magic_defense_rate", -1.0, 100.0, 0.01)
	_add_float_field(rate_grid, "敏捷性割合", d, "agility_rate", -1.0, 100.0, 0.01)
	_add_float_field(rate_grid, "クリティカル率割合", d, "critical_rate", -1.0, 100.0, 0.01)
	_add_float_field(rate_grid, "カスタム1割合", d, "custom_stat_1_rate", -1.0, 100.0, 0.01)
	_add_float_field(rate_grid, "カスタム2割合", d, "custom_stat_2_rate", -1.0, 100.0, 0.01)
	_add_float_field(rate_grid, "カスタム3割合", d, "custom_stat_3_rate", -1.0, 100.0, 0.01)
	_add_float_field(rate_grid, "カスタム4割合", d, "custom_stat_4_rate", -1.0, 100.0, 0.01)
	_add_float_field(rate_grid, "カスタム5割合", d, "custom_stat_5_rate", -1.0, 100.0, 0.01)
	_add_float_field(rate_grid, "HP自動全回復阻止値割合", d, "full_heal_block_rate", -1.0, 100.0, 0.01)

	var rule_grid := _create_section_grid(_battle_difficulty_detail_box, "システム・戦闘ルール補正", 2)
	_add_enum_field(rule_grid, "逃走確率", d, "escape_mode", DIFFICULTY_ESCAPE_MODE_OPTIONS, func() -> void:
		call_deferred("_rebuild_battle_difficulty_detail")
	)
	if d.escape_mode == BattleDifficultyData.ESCAPE_MODE_RATE:
		_add_float_field(rule_grid, "逃走確率割合補正 (0.0基準)", d, "escape_rate_modifier", -1.0, 100.0, 0.01)

	_add_enum_field(rule_grid, "戦闘後回復変動", d, "post_battle_recovery_mode", DIFFICULTY_RECOVERY_MODE_OPTIONS, func() -> void:
		call_deferred("_rebuild_battle_difficulty_detail")
	)
	var rec_enabled := (d.post_battle_recovery_mode == BattleDifficultyData.POST_BATTLE_RECOVERY_MODIFIED)
	var rec_box := HBoxContainer.new()
	rec_box.add_theme_constant_override("separation", 16)
	_battle_difficulty_detail_box.add_child(rec_box)

	var rec_lbl := Label.new()
	rec_lbl.text = "戦闘後回復項目（変更あり時のみ有効）:"
	rec_box.add_child(rec_lbl)

	for rec_item: Dictionary in [
		{ "prop": "post_battle_revive", "label": "蘇生" },
		{ "prop": "post_battle_full_hp", "label": "HP全回復" },
		{ "prop": "post_battle_full_mp", "label": "MP全回復" },
	]:
		var cb := CheckBox.new()
		cb.text = str(rec_item["label"])
		cb.button_pressed = bool(d.get(str(rec_item["prop"])))
		cb.disabled = not rec_enabled
		var pname := str(rec_item["prop"])
		cb.toggled.connect(func(v: bool) -> void:
			if _is_rebuilding:
				return
			d.set(pname, v)
			_mark_dirty()
		)
		rec_box.add_child(cb)

	_is_rebuilding = false



# ============================================================================
# 顔画像設定DB 編集タブ
# ============================================================================

func _get_face_graphic_entries() -> Array:
	var out: Array = []
	if _face_graphic_db == null:
		return out
	for entry: FaceGraphicData in _face_graphic_db.entries:
		if entry != null and not entry.face_id.is_empty():
			out.append({ "id": entry.face_id, "name": entry.display_name })
	return out


func _build_face_graphic_tab() -> void:
	var parts := _create_split_tab("顔画像設定DB", _on_add_face_graphic, _on_dup_face_graphic, _on_del_face_graphic)
	_face_graphic_list = parts["list"]
	_face_graphic_list.item_selected.connect(func(idx: int) -> void:
		_selected_face_graphic_idx = idx
		_rebuild_face_graphic_detail()
	)
	_attach_list_operations(parts, {
		"kind": "face_graphic",
		"get_array": func() -> Array: return _face_graphic_db.entries.duplicate() if _face_graphic_db != null else [],
		"set_array": func(arr: Array) -> void:
			if _face_graphic_db != null:
				var typed: Array[FaceGraphicData] = []
				for x in arr:
					if x is FaceGraphicData:
						typed.append(x as FaceGraphicData)
				_face_graphic_db.entries = typed,
		"get_selected": func() -> int: return _selected_face_graphic_idx,
		"set_selected": func(idx: int) -> void: _selected_face_graphic_idx = idx,
		"create_new": func() -> Variant:
			var f := FaceGraphicData.new()
			var n := (_face_graphic_db.entries.size() if _face_graphic_db != null else 0) + 1
			f.face_id = "face_%d" % n
			f.display_name = "顔画像 %d" % n
			return f,
		"duplicate_item": func(src: Variant, is_cut: bool) -> Variant:
			var f := _clone_list_entry(src) as FaceGraphicData
			if f != null and not is_cut and _face_graphic_db != null:
				var ids := PackedStringArray()
				for x: FaceGraphicData in _face_graphic_db.entries:
					if x != null:
						ids.push_back(x.face_id)
				f.face_id = _make_unique_list_id(ids, f.face_id)
				f.display_name = "%s (複製)" % f.display_name
			return f,
		"refresh": func() -> void:
			_refresh_face_graphic_list()
			_rebuild_face_graphic_detail(),
		"on_select_changed": func() -> void: _rebuild_face_graphic_detail(),
	})
	_face_graphic_detail_box = _create_scroll_vbox(parts["right"])


func _refresh_face_graphic_list() -> void:
	if _face_graphic_list == null:
		return
	_face_graphic_list.clear()
	if _face_graphic_db == null:
		return
	for i in range(_face_graphic_db.entries.size()):
		var f: FaceGraphicData = _face_graphic_db.entries[i]
		if f == null:
			continue
		_face_graphic_list.add_item("%02d: %s (%s)" % [i + 1, f.display_name, f.face_id])
	if _face_graphic_db.entries.is_empty():
		_selected_face_graphic_idx = -1
	else:
		_selected_face_graphic_idx = clampi(_selected_face_graphic_idx, 0, _face_graphic_db.entries.size() - 1)
		_face_graphic_list.select(_selected_face_graphic_idx)


func _on_add_face_graphic() -> void:
	if _face_graphic_db == null:
		return
	var f := FaceGraphicData.new()
	var n := _face_graphic_db.entries.size() + 1
	f.face_id = "face_%d" % n
	f.display_name = "顔画像 %d" % n
	_face_graphic_db.entries.append(f)
	_selected_face_graphic_idx = _face_graphic_db.entries.size() - 1
	_mark_dirty()
	_refresh_face_graphic_list()
	_rebuild_face_graphic_detail()


func _on_dup_face_graphic() -> void:
	if _face_graphic_db == null or _selected_face_graphic_idx < 0 or _selected_face_graphic_idx >= _face_graphic_db.entries.size():
		return
	var src: FaceGraphicData = _face_graphic_db.entries[_selected_face_graphic_idx]
	if src == null:
		return
	var dup := src.duplicate(true) as FaceGraphicData
	dup.face_id = "%s_copy" % src.face_id
	dup.display_name = "%s (複製)" % src.display_name
	_face_graphic_db.entries.append(dup)
	_selected_face_graphic_idx = _face_graphic_db.entries.size() - 1
	_mark_dirty()
	_refresh_face_graphic_list()
	_rebuild_face_graphic_detail()


func _on_del_face_graphic() -> void:
	if _face_graphic_db == null or _selected_face_graphic_idx < 0 or _selected_face_graphic_idx >= _face_graphic_db.entries.size():
		return
	_face_graphic_db.entries.remove_at(_selected_face_graphic_idx)
	_selected_face_graphic_idx = mini(_selected_face_graphic_idx, _face_graphic_db.entries.size() - 1)
	_mark_dirty()
	_refresh_face_graphic_list()
	_rebuild_face_graphic_detail()


func _rebuild_face_graphic_detail() -> void:
	if _face_graphic_detail_box == null:
		return
	_clear_children(_face_graphic_detail_box)
	if _face_graphic_db == null or _selected_face_graphic_idx < 0 or _selected_face_graphic_idx >= _face_graphic_db.entries.size():
		return
	var f: FaceGraphicData = _face_graphic_db.entries[_selected_face_graphic_idx]
	if f == null:
		return

	_is_rebuilding = true

	var basic_grid := _create_section_grid(_face_graphic_detail_box, "基本情報・画像ファイル（Graphics/Face・CharaPic・CharaChip を参照）", 2)
	_add_text_field(basic_grid, "顔画像ID", f, "face_id", _refresh_face_graphic_list)
	_add_text_field(basic_grid, "表示名", f, "display_name", _refresh_face_graphic_list)

	# プレビュー枠
	var preview_panel := PanelContainer.new()
	preview_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_face_graphic_detail_box.add_child(preview_panel)

	var preview_hb := HBoxContainer.new()
	preview_hb.add_theme_constant_override("separation", 16)
	preview_panel.add_child(preview_hb)

	var preview_box := PanelContainer.new()
	preview_box.custom_minimum_size = Vector2(128, 128)
	preview_hb.add_child(preview_box)

	var preview_rect := FaceGraphicHelper.create_fitted_face_rect(null, Vector2(120, 120))
	preview_rect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_rect.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview_box.add_child(preview_rect)

	var preview_info := Label.new()
	preview_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	preview_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	preview_hb.add_child(preview_info)

	var update_preview := func() -> void:
		FaceGraphicHelper.clear_cache()
		var tex := FaceGraphicHelper.build_face_texture_from_data(f)
		preview_rect.texture = tex
		if tex == null:
			preview_info.text = "画像未選択または読み込み不可\n（対象フォルダ: graphics/face, graphics/charapic, graphics/charachip）"
		else:
			var r := (tex as AtlasTexture).region if tex is AtlasTexture else Rect2(0, 0, tex.get_width(), tex.get_height())
			preview_info.text = "切り出しプレビュー\nファイル: %s\n切り出し範囲: (%d, %d) サイズ %d × %d" % [
				f.image_path.get_file(), int(r.position.x), int(r.position.y), int(r.size.x), int(r.size.y)
			]

	# 画像ファイル選択
	var img_grid := _create_section_grid(_face_graphic_detail_box, "画像ファイル選択", 1)
	var img_row := HBoxContainer.new()
	img_row.add_theme_constant_override("separation", 8)
	img_grid.add_child(img_row)

	var paths := FaceGraphicHelper.list_face_graphic_paths()
	var img_opts: Array = [{ "id": "", "label": "（未選択）" }]
	for p: String in paths:
		img_opts.append({ "id": p, "label": FaceGraphicHelper.format_asset_display_name(p) })
	var cur_path := f.image_path.strip_edges()
	var found_p := 0
	var matched_p := false
	for pi in range(img_opts.size()):
		if str(img_opts[pi]["id"]) == cur_path:
			found_p = pi
			matched_p = true
			break
	if not cur_path.is_empty() and not matched_p:
		img_opts.append({ "id": cur_path, "label": "(直接指定) %s" % cur_path.get_file() })
		found_p = img_opts.size() - 1

	var img_opt := OptionButton.new()
	_configure_wrapping_option_button(img_opt, true)
	for pi in range(img_opts.size()):
		img_opt.add_item(str(img_opts[pi]["label"]), pi)
	img_opt.select(found_p)
	img_row.add_child(img_opt)

	var path_edit := LineEdit.new()
	path_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	path_edit.text = cur_path
	path_edit.placeholder_text = "画像ファイルパス (res://... / user://...)"
	img_grid.add_child(path_edit)

	img_opt.item_selected.connect(func(sel: int) -> void:
		if _is_rebuilding or sel < 0 or sel >= img_opts.size():
			return
		var chosen := str(img_opts[sel]["id"])
		f.image_path = chosen
		path_edit.text = chosen
		_mark_dirty()
		update_preview.call()
	)
	path_edit.text_changed.connect(func(t: String) -> void:
		if _is_rebuilding:
			return
		f.image_path = t.strip_edges()
		_mark_dirty()
		update_preview.call()
	)

	var slice_grid := _create_section_grid(_face_graphic_detail_box, "分割・パターン・トリミング設定", 2)
	_add_int_field(slice_grid, "横分割数 (1以上)", f, "cols", 1, 64, update_preview)
	_add_int_field(slice_grid, "縦分割数 (1以上)", f, "rows", 1, 64, update_preview)
	_add_int_field(slice_grid, "パターン数 (0始まりインデックス)", f, "pattern_index", 0, 4095, update_preview)
	_add_int_field(slice_grid, "トリミング左上X", f, "trim_x", 0, 8192, update_preview)
	_add_int_field(slice_grid, "トリミング左上Y", f, "trim_y", 0, 8192, update_preview)
	_add_int_field(slice_grid, "トリミング横サイズ (0=分割後元幅)", f, "trim_width", 0, 8192, update_preview)
	_add_int_field(slice_grid, "トリミング縦サイズ (0=分割後元高)", f, "trim_height", 0, 8192, update_preview)

	update_preview.call()
	_is_rebuilding = false



# ============================================================================
# 戦闘背景DB 編集タブ（3層構成・色調/ネガポジ反転/ぼかし対応）
# ============================================================================

func _build_battle_background_tab() -> void:
	var parts := _create_split_tab("戦闘背景DB", _on_add_battle_background, _on_dup_battle_background, _on_del_battle_background)
	_battle_background_list = parts["list"]
	_battle_background_list.item_selected.connect(func(idx: int) -> void:
		_selected_battle_background_idx = idx
		_rebuild_battle_background_detail()
	)
	_attach_list_operations(parts, {
		"kind": "battle_background",
		"get_array": func() -> Array: return _battle_background_db.backgrounds.duplicate() if _battle_background_db != null else [],
		"set_array": func(arr: Array) -> void:
			if _battle_background_db != null:
				var typed: Array[BattleBackgroundData] = []
				for x in arr:
					if x is BattleBackgroundData:
						typed.append(x as BattleBackgroundData)
				_battle_background_db.backgrounds = typed,
		"get_selected": func() -> int: return _selected_battle_background_idx,
		"set_selected": func(idx: int) -> void: _selected_battle_background_idx = idx,
		"create_new": func() -> Variant:
			var bg := BattleBackgroundData.new()
			bg.ensure_layers()
			var n := (_battle_background_db.backgrounds.size() if _battle_background_db != null else 0) + 1
			bg.bg_id = "battle_bg_%d" % n
			bg.display_name = "戦闘背景 %d" % n
			return bg,
		"duplicate_item": func(src: Variant, is_cut: bool) -> Variant:
			var bg := _clone_list_entry(src) as BattleBackgroundData
			if bg != null:
				bg.ensure_layers()
				if not is_cut and _battle_background_db != null:
					var ids := PackedStringArray()
					for x: BattleBackgroundData in _battle_background_db.backgrounds:
						if x != null:
							ids.push_back(x.bg_id)
					bg.bg_id = _make_unique_list_id(ids, bg.bg_id)
					bg.display_name = "%s (複製)" % bg.display_name
			return bg,
		"refresh": func() -> void:
			_refresh_battle_background_list()
			_rebuild_battle_background_detail(),
		"on_select_changed": func() -> void: _rebuild_battle_background_detail(),
	})
	_battle_background_detail_box = _create_scroll_vbox(parts["right"])


func _refresh_battle_background_list() -> void:
	if _battle_background_list == null:
		return
	_battle_background_list.clear()
	if _battle_background_db == null:
		return
	for i in range(_battle_background_db.backgrounds.size()):
		var bg: BattleBackgroundData = _battle_background_db.backgrounds[i]
		if bg == null:
			continue
		_battle_background_list.add_item("%02d: %s (%s)" % [i + 1, bg.display_name, bg.bg_id])
	if _battle_background_db.backgrounds.is_empty():
		_selected_battle_background_idx = -1
	else:
		_selected_battle_background_idx = clampi(_selected_battle_background_idx, 0, _battle_background_db.backgrounds.size() - 1)
		_battle_background_list.select(_selected_battle_background_idx)


func _on_add_battle_background() -> void:
	if _battle_background_db == null:
		return
	var bg := BattleBackgroundData.new()
	bg.ensure_layers()
	var n := _battle_background_db.backgrounds.size() + 1
	bg.bg_id = "battle_bg_%d" % n
	bg.display_name = "戦闘背景 %d" % n
	_battle_background_db.backgrounds.append(bg)
	_selected_battle_background_idx = _battle_background_db.backgrounds.size() - 1
	_mark_dirty()
	_refresh_battle_background_list()
	_rebuild_battle_background_detail()


func _on_dup_battle_background() -> void:
	if _battle_background_db == null or _selected_battle_background_idx < 0 or _selected_battle_background_idx >= _battle_background_db.backgrounds.size():
		return
	var src: BattleBackgroundData = _battle_background_db.backgrounds[_selected_battle_background_idx]
	if src == null:
		return
	var dup := src.duplicate(true) as BattleBackgroundData
	dup.ensure_layers()
	dup.bg_id = "%s_copy" % src.bg_id
	dup.display_name = "%s (複製)" % src.display_name
	_battle_background_db.backgrounds.append(dup)
	_selected_battle_background_idx = _battle_background_db.backgrounds.size() - 1
	_mark_dirty()
	_refresh_battle_background_list()
	_rebuild_battle_background_detail()


func _on_del_battle_background() -> void:
	if _battle_background_db == null or _selected_battle_background_idx < 0 or _selected_battle_background_idx >= _battle_background_db.backgrounds.size():
		return
	_battle_background_db.backgrounds.remove_at(_selected_battle_background_idx)
	_selected_battle_background_idx = mini(_selected_battle_background_idx, _battle_background_db.backgrounds.size() - 1)
	_mark_dirty()
	_refresh_battle_background_list()
	_rebuild_battle_background_detail()


func _rebuild_battle_background_detail() -> void:
	if _battle_background_detail_box == null:
		return
	_clear_children(_battle_background_detail_box)
	if _battle_background_db == null or _selected_battle_background_idx < 0 or _selected_battle_background_idx >= _battle_background_db.backgrounds.size():
		return
	var bg: BattleBackgroundData = _battle_background_db.backgrounds[_selected_battle_background_idx]
	if bg == null:
		return
	bg.ensure_layers()

	_is_rebuilding = true

	var basic_grid := _create_section_grid(_battle_background_detail_box, "基本情報（レイヤー1 → 2 → 3 の順に重ねて描画）", 2)
	_add_text_field(basic_grid, "戦闘背景ID", bg, "bg_id", _refresh_battle_background_list)
	_add_text_field(basic_grid, "表示名", bg, "display_name", _refresh_battle_background_list)

	# 3層合成リアルタイムプレビュー
	var prev_frame := PanelContainer.new()
	prev_frame.custom_minimum_size = Vector2(0, 220)
	prev_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_battle_background_detail_box.add_child(prev_frame)

	var prev_bg := ColorRect.new()
	prev_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	prev_bg.color = Color(0.07, 0.09, 0.14, 1.0)
	prev_frame.add_child(prev_bg)

	var canvas_info := BattleBackgroundHelper.create_layered_canvas(prev_frame)
	var refresh_bg_preview := func() -> void:
		BattleBackgroundHelper.apply_background_to_canvas(canvas_info, bg)

	var layer_tabs := TabContainer.new()
	layer_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_battle_background_detail_box.add_child(layer_tabs)

	for layer_num in [1, 2, 3]:
		var layer: BattleBackgroundLayerData = bg.get_layer(layer_num)
		var l_scroll := VBoxContainer.new()
		l_scroll.name = "レイヤー%d (BattleBack%d)" % [layer_num, layer_num]
		l_scroll.add_theme_constant_override("separation", 8)
		layer_tabs.add_child(l_scroll)

		var img_grid := _create_section_grid(l_scroll, "レイヤー%d 画像ファイル（Graphics/BattleBack%d）" % [layer_num, layer_num], 1)
		var paths := BattleBackgroundHelper.list_layer_graphic_paths(layer_num)
		var img_opts: Array = [{ "id": "", "label": "（なし / 未指定）" }]
		for p: String in paths:
			img_opts.append({ "id": p, "label": BattleBackgroundHelper.format_asset_display_name(p, layer_num) })
		var cur_p := layer.image_path.strip_edges()
		var found_p := 0
		var matched_p := false
		for pi in range(img_opts.size()):
			if str(img_opts[pi]["id"]) == cur_p:
				found_p = pi
				matched_p = true
				break
		if not cur_p.is_empty() and not matched_p:
			img_opts.append({ "id": cur_p, "label": "(直接指定) %s" % cur_p.get_file() })
			found_p = img_opts.size() - 1

		var img_opt := OptionButton.new()
		_configure_wrapping_option_button(img_opt, true)
		for pi in range(img_opts.size()):
			img_opt.add_item(str(img_opts[pi]["label"]), pi)
		img_opt.select(found_p)
		img_grid.add_child(img_opt)

		var path_edit := LineEdit.new()
		path_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		path_edit.text = cur_p
		path_edit.placeholder_text = "画像ファイルパス（空欄で非表示）"
		img_grid.add_child(path_edit)

		img_opt.item_selected.connect(func(sel: int) -> void:
			if _is_rebuilding or sel < 0 or sel >= img_opts.size():
				return
			var chosen := str(img_opts[sel]["id"])
			layer.image_path = chosen
			path_edit.text = chosen
			_mark_dirty()
			refresh_bg_preview.call()
		)
		path_edit.text_changed.connect(func(t: String) -> void:
			if _is_rebuilding:
				return
			layer.image_path = t.strip_edges()
			_mark_dirty()
			refresh_bg_preview.call()
		)

		var fx_grid := _create_section_grid(l_scroll, "色調・エフェクト調整", 2)
		_add_float_field(fx_grid, "色相 (-180〜180)", layer, "hue", -180.0, 180.0, 1.0, refresh_bg_preview)
		_add_float_field(fx_grid, "彩度 (-100〜100)", layer, "saturation", -100.0, 100.0, 1.0, refresh_bg_preview)
		_add_float_field(fx_grid, "明度 (-100〜100)", layer, "brightness", -100.0, 100.0, 1.0, refresh_bg_preview)
		_add_float_field(fx_grid, "赤度合い (-100〜100)", layer, "red", -100.0, 100.0, 1.0, refresh_bg_preview)
		_add_float_field(fx_grid, "緑度合い (-100〜100)", layer, "green", -100.0, 100.0, 1.0, refresh_bg_preview)
		_add_float_field(fx_grid, "青度合い (-100〜100)", layer, "blue", -100.0, 100.0, 1.0, refresh_bg_preview)
		_add_bool_field(fx_grid, "ネガポジ反転", layer, "invert_colors", refresh_bg_preview)
		_add_float_field(fx_grid, "ぼかし (0.0〜10.0)", layer, "blur_strength", 0.0, 10.0, 0.1, refresh_bg_preview)

		var reset_btn := Button.new()
		reset_btn.text = "このレイヤーの色調・エフェクトをリセット"
		reset_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		reset_btn.pressed.connect(func() -> void:
			layer.hue = 0.0
			layer.saturation = 0.0
			layer.brightness = 0.0
			layer.red = 0.0
			layer.green = 0.0
			layer.blue = 0.0
			layer.invert_colors = false
			layer.blur_strength = 0.0
			_mark_dirty()
			_rebuild_battle_background_detail()
		)
		l_scroll.add_child(reset_btn)

	refresh_bg_preview.call()
	_is_rebuilding = false



# ============================================================================
# コモンイベントDB 編集タブ
# ============================================================================

func _get_common_event_entries() -> Array:
	var arr: Array = []
	if _common_event_db == null:
		return arr
	for ev: CommonEventData in _common_event_db.events:
		if ev != null and not ev.event_id.strip_edges().is_empty():
			arr.append({ "id": ev.event_id, "name": ev.display_name })
	return arr


func _build_event_editor_db_overrides() -> Dictionary:
	return {
		"battler_db": _battler_db,
		"skill_db": _skill_db,
		"equipment_db": _equipment_db,
		"status_db": _status_db,
		"enemy_troop_db": _enemy_troop_db,
		"battle_difficulty_db": _battle_difficulty_db,
		"face_graphic_db": _face_graphic_db,
		"battle_background_db": _battle_background_db,
		"common_event_db": _common_event_db,
		"location_db": _location_db,
		"flag_name_db": _flag_name_db,
		"int_var_name_db": _int_var_name_db,
		"float_var_name_db": _float_var_name_db,
		"string_var_name_db": _string_var_name_db,
		"staff_roll_db": _staff_roll_db,
		"bgm_db": _bgm_db,
		"bgs_db": _bgs_db,
		"me_db": _me_db,
		"se_db": _se_db,
	}


func _build_common_event_tab() -> void:
	var parts := _create_split_tab("コモンイベントDB", _on_add_common_event, _on_dup_common_event, _on_del_common_event)
	_common_event_list = parts["list"]
	_common_event_list.item_selected.connect(func(idx: int) -> void:
		_selected_common_event_idx = idx
		_rebuild_common_event_detail()
	)
	_attach_list_operations(parts, {
		"kind": "common_event",
		"get_array": func() -> Array: return _common_event_db.events.duplicate() if _common_event_db != null else [],
		"set_array": func(arr: Array) -> void:
			if _common_event_db != null:
				var typed: Array[CommonEventData] = []
				for x in arr:
					if x is CommonEventData:
						typed.append(x as CommonEventData)
				_common_event_db.events = typed,
		"get_selected": func() -> int: return _selected_common_event_idx,
		"set_selected": func(idx: int) -> void: _selected_common_event_idx = idx,
		"create_new": func() -> Variant:
			var ce := CommonEventData.new()
			var n := (_common_event_db.events.size() if _common_event_db != null else 0) + 1
			ce.event_id = "common_event_%d" % n
			ce.display_name = "コモンイベント %d" % n
			ce.commands = []
			return ce,
		"duplicate_item": func(src: Variant, is_cut: bool) -> Variant:
			var ce := _clone_list_entry(src) as CommonEventData
			if ce != null and not is_cut and _common_event_db != null:
				var ids := PackedStringArray()
				for x: CommonEventData in _common_event_db.events:
					if x != null:
						ids.push_back(x.event_id)
				ce.event_id = _make_unique_list_id(ids, ce.event_id)
				ce.display_name = "%s (複製)" % ce.display_name
			return ce,
		"refresh": func() -> void:
			_refresh_common_event_list()
			_rebuild_common_event_detail(),
		"on_select_changed": func() -> void: _rebuild_common_event_detail(),
	})
	_common_event_detail_box = _create_scroll_vbox(parts["right"])

	_common_event_editor = MapEventCommandEditor.new()
	_common_event_editor.commands_modified.connect(func() -> void:
		_mark_dirty()
		_refresh_common_event_list()
		_rebuild_common_event_detail()
	)
	add_child(_common_event_editor)


func _refresh_common_event_list() -> void:
	if _common_event_list == null:
		return
	_common_event_list.clear()
	if _common_event_db == null:
		return
	for i in range(_common_event_db.events.size()):
		var ev: CommonEventData = _common_event_db.events[i]
		if ev == null:
			continue
		_common_event_list.add_item("%02d: %s (%s) [%d件]" % [i + 1, ev.display_name, ev.event_id, ev.commands.size()])
	if _common_event_db.events.is_empty():
		_selected_common_event_idx = -1
	else:
		_selected_common_event_idx = clampi(_selected_common_event_idx, 0, _common_event_db.events.size() - 1)
		_common_event_list.select(_selected_common_event_idx)


func _on_add_common_event() -> void:
	if _common_event_db == null:
		return
	var ev := CommonEventData.new()
	var n := _common_event_db.events.size() + 1
	var ids := PackedStringArray()
	for x: CommonEventData in _common_event_db.events:
		if x != null:
			ids.push_back(x.event_id)
	ev.event_id = _make_unique_new_id(ids, "common_event_", n)
	ev.display_name = "コモンイベント %d" % n
	ev.commands = []
	_common_event_db.events.append(ev)
	_selected_common_event_idx = _common_event_db.events.size() - 1
	_mark_dirty()
	_refresh_common_event_list()
	_rebuild_common_event_detail()


func _on_dup_common_event() -> void:
	if _common_event_db == null or _selected_common_event_idx < 0 or _selected_common_event_idx >= _common_event_db.events.size():
		return
	var src: CommonEventData = _common_event_db.events[_selected_common_event_idx]
	if src == null:
		return
	var dup := src.duplicate(true) as CommonEventData
	var ids := PackedStringArray()
	for x: CommonEventData in _common_event_db.events:
		if x != null:
			ids.push_back(x.event_id)
	dup.event_id = _make_unique_list_id(ids, src.event_id)
	dup.display_name = "%s (複製)" % src.display_name
	_common_event_db.events.append(dup)
	_selected_common_event_idx = _common_event_db.events.size() - 1
	_mark_dirty()
	_refresh_common_event_list()
	_rebuild_common_event_detail()


func _on_del_common_event() -> void:
	if _common_event_db == null or _selected_common_event_idx < 0 or _selected_common_event_idx >= _common_event_db.events.size():
		return
	_common_event_db.events.remove_at(_selected_common_event_idx)
	_selected_common_event_idx = mini(_selected_common_event_idx, _common_event_db.events.size() - 1)
	_mark_dirty()
	_refresh_common_event_list()
	_rebuild_common_event_detail()


func _rebuild_common_event_detail() -> void:
	if _common_event_detail_box == null:
		return
	_clear_children(_common_event_detail_box)
	if _common_event_db == null or _selected_common_event_idx < 0 or _selected_common_event_idx >= _common_event_db.events.size():
		return
	var ev: CommonEventData = _common_event_db.events[_selected_common_event_idx]
	if ev == null:
		return

	_is_rebuilding = true

	var basic_grid := _create_section_grid(_common_event_detail_box, "コモンイベント基本情報", 2)
	_add_text_field(basic_grid, "コモンイベントID", ev, "event_id", _refresh_common_event_list)
	_add_text_field(basic_grid, "表示名", ev, "display_name", _refresh_common_event_list)

	var cmd_grid := _create_section_grid(_common_event_detail_box, "イベントコマンドリスト（マップイベント・ゲーム開始時イベントと同一仕様）", 1)
	var cmd_row := HBoxContainer.new()
	cmd_row.add_theme_constant_override("separation", 10)
	cmd_grid.add_child(cmd_row)

	var count_lbl := Label.new()
	count_lbl.text = "登録済みイベントコマンド: %d 件" % ev.commands.size()
	count_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cmd_row.add_child(count_lbl)

	var edit_btn := Button.new()
	edit_btn.text = "イベントコマンドを編集..."
	edit_btn.custom_minimum_size = Vector2(220, 38)
	edit_btn.pressed.connect(func() -> void:
		if _common_event_editor == null or ev == null:
			return
		_common_event_editing_target = ev
		_common_event_editor.open_for_command_list(
			"%s (%s)" % [ev.display_name, ev.event_id],
			ev.commands,
			false,
			_build_event_editor_db_overrides()
		)
	)
	cmd_row.add_child(edit_btn)

	var note_lbl := Label.new()
	note_lbl.text = "※セルフフラグ／セルフ通常変数の挙動：マップイベントのコマンド「コモンイベント」から呼び出された場合（ネスト呼び出し含む）は呼び出し元マップイベントのセルフ領域へ適用されます。敵グループ・使用スキル・アイテム・装備などマップイベント以外から呼び出された場合は無視されます。"
	note_lbl.modulate = Color(0.78, 0.88, 0.98)
	note_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cmd_grid.add_child(note_lbl)

	if ev.commands.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "（イベントコマンドはまだ登録されていません。「イベントコマンドを編集...」から追加してください）"
		empty_lbl.modulate = Color(0.72, 0.76, 0.82)
		cmd_grid.add_child(empty_lbl)
	else:
		var db_ctx := _build_event_editor_db_overrides()
		var preview_panel := PanelContainer.new()
		preview_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cmd_grid.add_child(preview_panel)
		var preview_vb := VBoxContainer.new()
		preview_vb.add_theme_constant_override("separation", 4)
		preview_panel.add_child(preview_vb)
		for ci in range(ev.commands.size()):
			var c_item: Variant = ev.commands[ci]
			if typeof(c_item) != TYPE_DICTIONARY:
				continue
			var line_lbl := Label.new()
			line_lbl.text = "%02d: %s" % [ci + 1, MapEventCommand.format_summary(c_item as Dictionary, db_ctx)]
			line_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			preview_vb.add_child(line_lbl)

	_is_rebuilding = false


# ============================================================================
# 位置設定DB（テレポート・エスケープ移動先管理）
# ============================================================================

func _build_location_tab() -> void:
	var parts := _create_split_tab("位置設定DB", _on_add_location, _on_dup_location, _on_del_location)
	_location_list = parts["list"]
	_location_list.item_selected.connect(func(idx: int) -> void:
		_selected_location_idx = idx
		_rebuild_location_detail()
	)
	_attach_list_operations(parts, {
		"kind": "location",
		"get_array": func() -> Array: return _location_db.entries.duplicate() if _location_db != null else [],
		"set_array": func(arr: Array) -> void:
			if _location_db != null:
				var typed: Array[LocationData] = []
				for x in arr:
					if x is LocationData:
						typed.append(x as LocationData)
				_location_db.entries = typed,
		"get_selected": func() -> int: return _selected_location_idx,
		"set_selected": func(idx: int) -> void: _selected_location_idx = idx,
		"create_new": func() -> Variant:
			var loc := LocationData.new()
			var n := (_location_db.entries.size() if _location_db != null else 0) + 1
			loc.location_id = "loc_%d" % n
			loc.display_name = "位置 %d" % n
			return loc,
		"duplicate_item": func(src: Variant, is_cut: bool) -> Variant:
			var loc := _clone_list_entry(src) as LocationData
			if loc != null and not is_cut and _location_db != null:
				var ids := PackedStringArray()
				for x: LocationData in _location_db.entries:
					if x != null:
						ids.push_back(x.location_id)
				loc.location_id = _make_unique_list_id(ids, loc.location_id)
				loc.display_name = "%s (複製)" % loc.display_name
			return loc,
		"refresh": func() -> void:
			_refresh_location_list()
			_rebuild_location_detail(),
		"on_select_changed": func() -> void: _rebuild_location_detail(),
	})
	_location_detail_box = _create_scroll_vbox(parts["right"])
	_location_pos_picker = MapPositionPickerDialog.new()
	add_child(_location_pos_picker)
	_refresh_location_list()
	_rebuild_location_detail()


func _refresh_location_list() -> void:
	if _location_list == null:
		return
	_location_list.clear()
	if _location_db == null:
		return
	for i in range(_location_db.entries.size()):
		var loc: LocationData = _location_db.entries[i]
		if loc == null:
			continue
		var tp_mark := "" if loc.show_in_teleport_command else " [TP非表示]"
		_location_list.add_item("%02d: %s (%s)%s" % [i + 1, loc.display_name, loc.location_id, tp_mark])
	if _location_db.entries.is_empty():
		_selected_location_idx = -1
	else:
		_selected_location_idx = clampi(_selected_location_idx, 0, _location_db.entries.size() - 1)
		_location_list.select(_selected_location_idx)


func _on_add_location() -> void:
	if _location_db == null:
		return
	var loc := LocationData.new()
	var n := _location_db.entries.size() + 1
	var ids := PackedStringArray()
	for x: LocationData in _location_db.entries:
		if x != null:
			ids.push_back(x.location_id)
	loc.location_id = _make_unique_new_id(ids, "loc_", n)
	loc.display_name = "位置 %d" % n
	_location_db.entries.append(loc)
	_selected_location_idx = _location_db.entries.size() - 1
	_mark_dirty()
	_refresh_location_list()
	_rebuild_location_detail()


func _on_dup_location() -> void:
	if _location_db == null or _selected_location_idx < 0 or _selected_location_idx >= _location_db.entries.size():
		return
	var src: LocationData = _location_db.entries[_selected_location_idx]
	if src == null:
		return
	var dup := src.duplicate(true) as LocationData
	var ids := PackedStringArray()
	for x: LocationData in _location_db.entries:
		if x != null:
			ids.push_back(x.location_id)
	dup.location_id = _make_unique_list_id(ids, src.location_id)
	dup.display_name = "%s (複製)" % src.display_name
	_location_db.entries.append(dup)
	_selected_location_idx = _location_db.entries.size() - 1
	_mark_dirty()
	_refresh_location_list()
	_rebuild_location_detail()


func _on_del_location() -> void:
	if _location_db == null or _selected_location_idx < 0 or _selected_location_idx >= _location_db.entries.size():
		return
	_location_db.entries.remove_at(_selected_location_idx)
	_selected_location_idx = mini(_selected_location_idx, _location_db.entries.size() - 1)
	_mark_dirty()
	_refresh_location_list()
	_rebuild_location_detail()


func _rebuild_location_detail() -> void:
	if _location_detail_box == null:
		return
	_clear_children(_location_detail_box)
	if _location_db == null or _selected_location_idx < 0 or _selected_location_idx >= _location_db.entries.size():
		return
	var loc: LocationData = _location_db.entries[_selected_location_idx]
	if loc == null:
		return

	_is_rebuilding = true

	var basic_grid := _create_section_grid(_location_detail_box, "位置設定 基本情報", 2)
	_add_text_field(basic_grid, "位置ID", loc, "location_id", _refresh_location_list)
	_add_text_field(basic_grid, "表示名", loc, "display_name", _refresh_location_list)
	_add_bool_field(basic_grid, "テレポートコマンドで表示", loc, "show_in_teleport_command", _refresh_location_list)

	# 座標設定（マップを見ながら設定可能）
	var pos_grid := _create_section_grid(_location_detail_box, "座標設定（マップID / X / Y / 向き）", 2)
	_add_text_field(pos_grid, "マップID", loc, "map_id")
	_add_enum_field(pos_grid, "向き", loc, "direction", [
		{ "id": -1, "label": "そのまま（維持）" },
		{ "id": 0, "label": "下" },
		{ "id": 1, "label": "左" },
		{ "id": 2, "label": "右" },
		{ "id": 3, "label": "上" },
	])
	_add_int_field(pos_grid, "X座標", loc, "pos_x", 0, 999)
	_add_int_field(pos_grid, "Y座標", loc, "pos_y", 0, 999)

	var pick_btn := Button.new()
	pick_btn.text = "マップを見ながら座標を選択..."
	pick_btn.custom_minimum_size = Vector2(240, 36)
	pick_btn.pressed.connect(func() -> void:
		if _location_pos_picker == null:
			return
		_location_pos_picker.open_picker(
			loc.map_id,
			Vector2i(loc.pos_x, loc.pos_y),
			func(picked_map_id: String, picked_pos: Vector2i) -> void:
				loc.map_id = picked_map_id
				loc.pos_x = picked_pos.x
				loc.pos_y = picked_pos.y
				_mark_dirty()
				call_deferred("_rebuild_location_detail"),
			{ "dialog_title": "テレポート／エスケープ位置をマップから指定", "map_label": "対象マップ:" }
		)
	)
	_location_detail_box.add_child(pick_btn)

	# テレポート条件（複数設定可：フラグ条件 / テスト時限定）
	var cond_hdr := Label.new()
	cond_hdr.text = "■ テレポート条件（複数設定可・すべてAND評価）"
	cond_hdr.add_theme_color_override("font_color", Color(0.55, 0.88, 1.0))
	_location_detail_box.add_child(cond_hdr)

	var cond_panel := PanelContainer.new()
	cond_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_location_detail_box.add_child(cond_panel)
	var cond_vb := VBoxContainer.new()
	cond_vb.add_theme_constant_override("separation", 6)
	cond_panel.add_child(cond_vb)

	var flag_entries: Array = []
	if _flag_name_db != null:
		for fe in _flag_name_db.entries:
			if fe != null:
				flag_entries.append({ "id": fe.key_id, "label": "%s: %s" % [fe.key_id, fe.display_name] })
	if flag_entries.is_empty():
		flag_entries.append({ "id": "1", "label": "フラグ 1" })

	if loc.teleport_conditions.is_empty():
		var empty_c := Label.new()
		empty_c.text = "（条件なし：常に表示可能）"
		empty_c.modulate = Color(0.75, 0.78, 0.85)
		cond_vb.add_child(empty_c)
	else:
		for ci in range(loc.teleport_conditions.size()):
			var cond_dict: Dictionary = loc.teleport_conditions[ci]
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			cond_vb.add_child(row)

			var type_opt := OptionButton.new()
			type_opt.add_item("フラグ条件", 0)
			type_opt.add_item("テスト時限定", 1)
			var cur_ctype := str(cond_dict.get("condition_type", LocationData.COND_TYPE_FLAG))
			type_opt.selected = 1 if cur_ctype == LocationData.COND_TYPE_TEST_ONLY else 0
			var c_idx := ci
			type_opt.item_selected.connect(func(sel: int) -> void:
				if _is_rebuilding:
					return
				loc.teleport_conditions[c_idx]["condition_type"] = LocationData.COND_TYPE_TEST_ONLY if sel == 1 else LocationData.COND_TYPE_FLAG
				_mark_dirty()
				call_deferred("_rebuild_location_detail")
			)
			row.add_child(type_opt)

			if cur_ctype == LocationData.COND_TYPE_FLAG:
				var flag_opt := OptionButton.new()
				flag_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				var sel_flag_idx := 0
				var cur_fkey := str(cond_dict.get("flag_key", "1"))
				for fi in range(flag_entries.size()):
					flag_opt.add_item(str(flag_entries[fi]["label"]), fi)
					if str(flag_entries[fi]["id"]) == cur_fkey:
						sel_flag_idx = fi
				flag_opt.selected = sel_flag_idx
				flag_opt.item_selected.connect(func(sel: int) -> void:
					if _is_rebuilding:
						return
					loc.teleport_conditions[c_idx]["flag_key"] = str(flag_entries[sel]["id"])
					_mark_dirty()
				)
				row.add_child(flag_opt)

				var exp_opt := OptionButton.new()
				exp_opt.add_item("ON", 0)
				exp_opt.add_item("OFF", 1)
				exp_opt.selected = 0 if bool(cond_dict.get("expected", true)) else 1
				exp_opt.item_selected.connect(func(sel: int) -> void:
					if _is_rebuilding:
						return
					loc.teleport_conditions[c_idx]["expected"] = (sel == 0)
					_mark_dirty()
				)
				row.add_child(exp_opt)
			else:
				var t_lbl := Label.new()
				t_lbl.text = "テストプレイ時のみ表示"
				t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row.add_child(t_lbl)

			var del_c_btn := Button.new()
			del_c_btn.text = "削除"
			del_c_btn.pressed.connect(func() -> void:
				loc.teleport_conditions.remove_at(c_idx)
				_mark_dirty()
				call_deferred("_rebuild_location_detail")
			)
			row.add_child(del_c_btn)

	var add_cond_btn := Button.new()
	add_cond_btn.text = "+ テレポート条件を追加"
	add_cond_btn.pressed.connect(func() -> void:
		loc.teleport_conditions.append({
			"condition_type": LocationData.COND_TYPE_FLAG,
			"flag_key": "1",
			"expected": true,
		})
		_mark_dirty()
		call_deferred("_rebuild_location_detail")
	)
	cond_vb.add_child(add_cond_btn)

	# テレポート先イメージ画像（graphics/picture を参照）
	var pic_grid := _create_section_grid(_location_detail_box, "テレポート先イメージ画像（graphics/picture を参照）", 1)
	var pic_entries: Array = []
	for p_path: String in DatabaseStorage.list_picture_files():
		pic_entries.append({ "id": p_path, "name": p_path.get_file() })
	_add_string_option_field_stacked(pic_grid, "イメージ画像（空欄=画像なし）", loc, "picture_image_path", pic_entries, "なし（画像なし）")

	var preview_rect := TextureRect.new()
	preview_rect.custom_minimum_size = Vector2(320, 180)
	preview_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if not loc.picture_image_path.strip_edges().is_empty():
		var p_clean := loc.picture_image_path.strip_edges()
		if p_clean.begins_with("res://") and ResourceLoader.exists(p_clean):
			var r := ResourceLoader.load(p_clean)
			if r is Texture2D:
				preview_rect.texture = r as Texture2D
		elif FileAccess.file_exists(p_clean):
			var img := Image.load_from_file(p_clean)
			if img != null and not img.is_empty():
				preview_rect.texture = ImageTexture.create_from_image(img)
	pic_grid.add_child(preview_rect)

	_is_rebuilding = false


# ============================================================================
# エネミー図鑑・アイテム図鑑 UI（敵バトラー / システムDB）
# ============================================================================

func _build_enemy_encyclopedia_section(b: BattlerData) -> void:
	if _battler_basic_box == null or b == null or b.is_ally:
		return
	var enc_grid := _create_section_grid(_battler_basic_box, "エネミー図鑑設定（敵のみ）", 2)
	_add_text_field(enc_grid, "図鑑表示名（空欄=通常の表示名）", b, "encyclopedia_display_name")

	var enemy_opts: Array = []
	if _battler_db != null:
		for other: BattlerData in _battler_db.battlers:
			if other != null and not other.is_ally and not other.battler_id.is_empty():
				enemy_opts.append({ "id": other.battler_id, "name": "%s (%s)" % [other.display_name, other.battler_id] })
	_add_string_option_field_stacked(enc_grid, "図鑑ID共有（参照先の敵バトラーIDと登録共有）", b, "encyclopedia_shared_battler_id", enemy_opts, "なし（共有しない）")
	_add_text_field(enc_grid, "分類タグ名（非表示・同一タグ識別用）", b, "encyclopedia_category_tag")
	_add_text_field(enc_grid, "分類表示名（図鑑で表示する分類名）", b, "encyclopedia_category_display_name")


func _build_enemy_extra_descriptions_section(b: BattlerData) -> void:
	if _battler_basic_box == null or b == null or b.is_ally:
		return
	# 説明文追加（複数設定可：フラグ条件 + 追加文）
	var ex_hdr := Label.new()
	ex_hdr.text = "■ 説明文追加（複数設定可・フラグ条件ON時に説明文へ追記）"
	ex_hdr.add_theme_color_override("font_color", Color(0.55, 0.88, 1.0))
	_battler_basic_box.add_child(ex_hdr)

	var ex_panel := PanelContainer.new()
	ex_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_battler_basic_box.add_child(ex_panel)
	var ex_vb := VBoxContainer.new()
	ex_vb.add_theme_constant_override("separation", 6)
	ex_panel.add_child(ex_vb)

	var flag_entries: Array = []
	if _flag_name_db != null:
		for fe in _flag_name_db.entries:
			if fe != null:
				flag_entries.append({ "id": fe.key_id, "label": "%s: %s" % [fe.key_id, fe.display_name] })
	if flag_entries.is_empty():
		flag_entries.append({ "id": "1", "label": "フラグ 1" })

	var extras: Array = b.encyclopedia_extra_descriptions
	if extras.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "（追加説明文は登録されていません）"
		empty_lbl.modulate = Color(0.75, 0.78, 0.85)
		ex_vb.add_child(empty_lbl)
	else:
		for i in range(extras.size()):
			var d: Dictionary = extras[i] if typeof(extras[i]) == TYPE_DICTIONARY else {}
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			ex_vb.add_child(row)

			var fopt := OptionButton.new()
			var sel_idx := 0
			var cur_fk := str(d.get("flag_key", "1"))
			for fi in range(flag_entries.size()):
				fopt.add_item(str(flag_entries[fi]["label"]), fi)
				if str(flag_entries[fi]["id"]) == cur_fk:
					sel_idx = fi
			fopt.selected = sel_idx
			var r_idx := i
			fopt.item_selected.connect(func(sel: int) -> void:
				if _is_rebuilding:
					return
				var arr := b.encyclopedia_extra_descriptions.duplicate(true)
				var item: Dictionary = arr[r_idx] if typeof(arr[r_idx]) == TYPE_DICTIONARY else {}
				item["flag_key"] = str(flag_entries[sel]["id"])
				arr[r_idx] = item
				b.encyclopedia_extra_descriptions = arr
				_mark_dirty()
			)
			row.add_child(fopt)

			var ted := LineEdit.new()
			ted.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ted.placeholder_text = "条件成立時に追加する説明文"
			ted.text = str(d.get("text", ""))
			ted.text_changed.connect(func(v: String) -> void:
				if _is_rebuilding:
					return
				var arr := b.encyclopedia_extra_descriptions.duplicate(true)
				var item: Dictionary = arr[r_idx] if typeof(arr[r_idx]) == TYPE_DICTIONARY else {}
				item["text"] = v
				arr[r_idx] = item
				b.encyclopedia_extra_descriptions = arr
				_mark_dirty()
			)
			row.add_child(ted)

			var del_btn := Button.new()
			del_btn.text = "削除"
			del_btn.pressed.connect(func() -> void:
				var arr := b.encyclopedia_extra_descriptions.duplicate(true)
				arr.remove_at(r_idx)
				b.encyclopedia_extra_descriptions = arr
				_mark_dirty()
				call_deferred("_rebuild_battler_detail")
			)
			row.add_child(del_btn)

	var add_ex_btn := Button.new()
	add_ex_btn.text = "+ 説明文追加を追加"
	add_ex_btn.pressed.connect(func() -> void:
		var arr := b.encyclopedia_extra_descriptions.duplicate(true)
		arr.append({ "flag_key": "1", "text": "" })
		b.encyclopedia_extra_descriptions = arr
		_mark_dirty()
		call_deferred("_rebuild_battler_detail")
	)
	ex_vb.add_child(add_ex_btn)


func _build_system_encyclopedia_section() -> void:
	if _system_detail_box == null or _system_db == null:
		return
	var hdr := Label.new()
	hdr.text = "■ エネミー図鑑・アイテム図鑑設定"
	hdr.add_theme_color_override("font_color", Color(0.55, 0.88, 1.0))
	_system_detail_box.add_child(hdr)

	var opt_grid := _create_section_grid(_system_detail_box, "図鑑表示・登録オプション", 2)
	_add_bool_field(opt_grid, "完成率表示", _system_db, "encyclopedia_show_completion_rate")
	_add_bool_field(opt_grid, "敵撃破時登録", _system_db, "encyclopedia_register_on_enemy_defeat")
	_add_bool_field(opt_grid, "メニュー時エネミー図鑑コマンド表示", _system_db, "show_menu_enemy_encyclopedia_command")
	_add_bool_field(opt_grid, "メニュー時アイテム図鑑コマンド表示", _system_db, "show_menu_item_encyclopedia_command")
	_add_bool_field(opt_grid, "戦闘時オートコマンド表示", _system_db, "show_battle_auto_command")

	# エネミー図鑑エネミー並び順
	var e_panel := PanelContainer.new()
	e_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_system_detail_box.add_child(e_panel)
	var e_vb := VBoxContainer.new()
	e_vb.add_theme_constant_override("separation", 6)
	e_panel.add_child(e_vb)
	var e_lbl := Label.new()
	e_lbl.text = "エネミー図鑑エネミー並び順（空の場合は敵バトラーDB順）"
	e_vb.add_child(e_lbl)

	var enemy_opts: Array[Dictionary] = []
	if _battler_db != null:
		for b: BattlerData in _battler_db.battlers:
			if b != null and not b.is_ally and not b.battler_id.is_empty():
				enemy_opts.append({ "id": b.battler_id, "label": "%s (%s)" % [b.display_name, b.battler_id] })
	if enemy_opts.is_empty():
		enemy_opts.append({ "id": "", "label": "（敵未登録）" })

	var e_order: PackedStringArray = _system_db.encyclopedia_enemy_order
	for i in range(e_order.size()):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		e_vb.add_child(row)
		var opt := OptionButton.new()
		opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var sel_i := 0
		for oi in range(enemy_opts.size()):
			opt.add_item(str(enemy_opts[oi]["label"]), oi)
			if str(enemy_opts[oi]["id"]) == str(e_order[i]):
				sel_i = oi
		opt.selected = sel_i
		var r_idx := i
		opt.item_selected.connect(func(sel: int) -> void:
			var arr := _system_db.encyclopedia_enemy_order.duplicate()
			arr[r_idx] = str(enemy_opts[sel]["id"])
			_system_db.encyclopedia_enemy_order = arr
			_mark_dirty()
		)
		row.add_child(opt)
		var up_b := Button.new()
		up_b.text = "↑"
		up_b.disabled = (i == 0)
		up_b.pressed.connect(func() -> void:
			var arr := _system_db.encyclopedia_enemy_order.duplicate()
			var tmp := arr[r_idx - 1]
			arr[r_idx - 1] = arr[r_idx]
			arr[r_idx] = tmp
			_system_db.encyclopedia_enemy_order = arr
			_mark_dirty()
			call_deferred("_rebuild_system_detail")
		)
		row.add_child(up_b)
		var dn_b := Button.new()
		dn_b.text = "↓"
		dn_b.disabled = (i >= e_order.size() - 1)
		dn_b.pressed.connect(func() -> void:
			var arr := _system_db.encyclopedia_enemy_order.duplicate()
			var tmp := arr[r_idx + 1]
			arr[r_idx + 1] = arr[r_idx]
			arr[r_idx] = tmp
			_system_db.encyclopedia_enemy_order = arr
			_mark_dirty()
			call_deferred("_rebuild_system_detail")
		)
		row.add_child(dn_b)
		var del_b := Button.new()
		del_b.text = "削除"
		del_b.pressed.connect(func() -> void:
			var arr := _system_db.encyclopedia_enemy_order.duplicate()
			arr.remove_at(r_idx)
			_system_db.encyclopedia_enemy_order = arr
			_mark_dirty()
			call_deferred("_rebuild_system_detail")
		)
		row.add_child(del_b)
	var add_e_btn := Button.new()
	add_e_btn.text = "+ エネミー並び順を追加"
	add_e_btn.pressed.connect(func() -> void:
		var arr := _system_db.encyclopedia_enemy_order.duplicate()
		arr.push_back(str(enemy_opts[0]["id"]))
		_system_db.encyclopedia_enemy_order = arr
		_mark_dirty()
		call_deferred("_rebuild_system_detail")
	)
	e_vb.add_child(add_e_btn)

	# アイテム図鑑アイテム並び順
	var i_panel := PanelContainer.new()
	i_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_system_detail_box.add_child(i_panel)
	var i_vb := VBoxContainer.new()
	i_vb.add_theme_constant_override("separation", 6)
	i_panel.add_child(i_vb)
	var i_lbl := Label.new()
	i_lbl.text = "アイテム図鑑アイテム並び順（空の場合は全アイテム→全装備順）"
	i_vb.add_child(i_lbl)

	var item_opts: Array[Dictionary] = []
	if _skill_db != null:
		for sk: SkillData in _skill_db.skills:
			if sk != null and sk.action_type == BattleAction.ACTION_TYPE_ITEM and not sk.skill_id.is_empty():
				item_opts.append({ "kind": "item", "id": sk.skill_id, "label": "[アイテム] %s (%s)" % [sk.display_name, sk.skill_id] })
	if _equipment_db != null:
		for eq: EquipmentData in _equipment_db.equipments:
			if eq != null and not eq.equipment_id.is_empty():
				item_opts.append({ "kind": "equipment", "id": eq.equipment_id, "label": "[装備] %s (%s)" % [eq.display_name, eq.equipment_id] })
	if item_opts.is_empty():
		item_opts.append({ "kind": "item", "id": "", "label": "（項目未登録）" })

	var i_order: Array = _system_db.encyclopedia_item_order
	for i in range(i_order.size()):
		var cur_d: Dictionary = i_order[i] if typeof(i_order[i]) == TYPE_DICTIONARY else {}
		var cur_k := str(cur_d.get("kind", "item"))
		var cur_id := str(cur_d.get("id", ""))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		i_vb.add_child(row)
		var opt := OptionButton.new()
		opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var sel_i := 0
		for oi in range(item_opts.size()):
			opt.add_item(str(item_opts[oi]["label"]), oi)
			if str(item_opts[oi]["kind"]) == cur_k and str(item_opts[oi]["id"]) == cur_id:
				sel_i = oi
		opt.selected = sel_i
		var r_idx := i
		opt.item_selected.connect(func(sel: int) -> void:
			var arr := _system_db.encyclopedia_item_order.duplicate(true)
			arr[r_idx] = { "kind": str(item_opts[sel]["kind"]), "id": str(item_opts[sel]["id"]) }
			_system_db.encyclopedia_item_order = arr
			_mark_dirty()
		)
		row.add_child(opt)
		var up_b := Button.new()
		up_b.text = "↑"
		up_b.disabled = (i == 0)
		up_b.pressed.connect(func() -> void:
			var arr := _system_db.encyclopedia_item_order.duplicate(true)
			var tmp: Variant = arr[r_idx - 1]
			arr[r_idx - 1] = arr[r_idx]
			arr[r_idx] = tmp
			_system_db.encyclopedia_item_order = arr
			_mark_dirty()
			call_deferred("_rebuild_system_detail")
		)
		row.add_child(up_b)
		var dn_b := Button.new()
		dn_b.text = "↓"
		dn_b.disabled = (i >= i_order.size() - 1)
		dn_b.pressed.connect(func() -> void:
			var arr := _system_db.encyclopedia_item_order.duplicate(true)
			var tmp: Variant = arr[r_idx + 1]
			arr[r_idx + 1] = arr[r_idx]
			arr[r_idx] = tmp
			_system_db.encyclopedia_item_order = arr
			_mark_dirty()
			call_deferred("_rebuild_system_detail")
		)
		row.add_child(dn_b)
		var del_b := Button.new()
		del_b.text = "削除"
		del_b.pressed.connect(func() -> void:
			var arr := _system_db.encyclopedia_item_order.duplicate(true)
			arr.remove_at(r_idx)
			_system_db.encyclopedia_item_order = arr
			_mark_dirty()
			call_deferred("_rebuild_system_detail")
		)
		row.add_child(del_b)
	var add_i_btn := Button.new()
	add_i_btn.text = "+ アイテム並び順を追加"
	add_i_btn.pressed.connect(func() -> void:
		var arr := _system_db.encyclopedia_item_order.duplicate(true)
		arr.append({ "kind": str(item_opts[0]["kind"]), "id": str(item_opts[0]["id"]) })
		_system_db.encyclopedia_item_order = arr
		_mark_dirty()
		call_deferred("_rebuild_system_detail")
	)
	i_vb.add_child(add_i_btn)


# ============================================================================
# バトラー（味方）：習得極意強化リスト編集
# ============================================================================

func _get_mastery_entries() -> Array:
	var out: Array = []
	if _mastery_db == null:
		return out
	for m: MasteryData in _mastery_db.masteries:
		if m != null and not m.mastery_id.is_empty():
			out.append({ "id": m.mastery_id, "name": m.display_name, "label": "%s (%s)" % [m.display_name, m.mastery_id] })
	return out


func _build_learnable_masteries_section(parent: VBoxContainer, b: BattlerData) -> void:
	if parent == null or b == null:
		return
	var hdr := Label.new()
	hdr.text = "■ 味方習得極意強化（初期習得・レベル別習得設定）"
	hdr.add_theme_color_override("font_color", Color(0.55, 0.88, 1.0))
	_configure_wrapping_label(hdr)
	parent.add_child(hdr)

	var panel := PanelContainer.new()
	panel.name = "BattlerLearnableMasteriesPanel"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	panel.add_child(vb)

	var m_opts := _get_mastery_entries()
	var entries: Array = b.learnable_masteries
	if entries.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "（習得極意強化は登録されていません。下のボタンから追加できます）"
		empty_lbl.modulate = Color(0.75, 0.78, 0.85)
		vb.add_child(empty_lbl)
	else:
		for i in range(entries.size()):
			var entry := entries[i] as BattlerMasteryLearnEntry
			if entry == null:
				continue
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			vb.add_child(row)

			var m_lbl := Label.new()
			m_lbl.text = "極意:"
			row.add_child(m_lbl)

			var opt := OptionButton.new()
			opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_configure_wrapping_option_button(opt, true)
			if m_opts.is_empty():
				opt.add_item("（極意未登録）", 0)
				opt.disabled = true
			else:
				var sel_i := 0
				for oi in range(m_opts.size()):
					opt.add_item(str(m_opts[oi]["label"]), oi)
					if str(m_opts[oi]["id"]) == entry.mastery_id:
						sel_i = oi
				opt.selected = sel_i
				opt.item_selected.connect(func(sel: int) -> void:
					if _is_rebuilding or sel < 0 or sel >= m_opts.size():
						return
					entry.mastery_id = str(m_opts[sel]["id"])
					_mark_dirty()
				)
			row.add_child(opt)

			var lv_lbl := Label.new()
			lv_lbl.text = "習得Lv:"
			row.add_child(lv_lbl)

			var lv_spin := SpinBox.new()
			lv_spin.min_value = 1
			lv_spin.max_value = 999
			lv_spin.step = 1
			lv_spin.value = entry.learn_level
			lv_spin.value_changed.connect(func(v: float) -> void:
				if _is_rebuilding:
					return
				entry.learn_level = clampi(int(v), 1, 999)
				_mark_dirty()
			)
			row.add_child(lv_spin)

			var del_btn := Button.new()
			del_btn.text = "削除"
			var r_idx := i
			del_btn.pressed.connect(func() -> void:
				var next_arr: Array[BattlerMasteryLearnEntry] = []
				for k in range(b.learnable_masteries.size()):
					if k != r_idx and b.learnable_masteries[k] != null:
						next_arr.append(b.learnable_masteries[k])
				b.learnable_masteries = next_arr
				_mark_dirty()
				call_deferred("_rebuild_battler_detail")
			)
			row.add_child(del_btn)

	var add_btn := Button.new()
	add_btn.text = "+ 習得極意強化を追加"
	add_btn.disabled = m_opts.is_empty()
	add_btn.pressed.connect(func() -> void:
		var ne := BattlerMasteryLearnEntry.new()
		if not m_opts.is_empty():
			ne.mastery_id = str(m_opts[0]["id"])
		ne.learn_level = 1
		var arr: Array[BattlerMasteryLearnEntry] = []
		for ex in b.learnable_masteries:
			if ex != null:
				arr.append(ex)
		arr.append(ne)
		b.learnable_masteries = arr
		_mark_dirty()
		call_deferred("_rebuild_battler_detail")
	)
	vb.add_child(add_btn)


# ============================================================================
# 極意強化DB タブ
# ============================================================================

func _build_mastery_tab() -> void:
	var parts := _create_split_tab("極意強化DB", _on_add_mastery, _on_dup_mastery, _on_del_mastery)
	_mastery_list = parts["list"]
	_mastery_list.item_selected.connect(func(idx: int) -> void:
		_selected_mastery_idx = idx
		_rebuild_mastery_detail()
	)
	_attach_list_operations(parts, {
		"kind": "mastery",
		"get_array": func() -> Array: return _mastery_db.masteries.duplicate() if _mastery_db != null else [],
		"set_array": func(arr: Array) -> void:
			if _mastery_db != null:
				var typed: Array[MasteryData] = []
				for x in arr:
					if x is MasteryData:
						typed.append(x as MasteryData)
				_mastery_db.masteries = typed,
		"get_selected": func() -> int: return _selected_mastery_idx,
		"set_selected": func(idx: int) -> void: _selected_mastery_idx = idx,
		"create_new": func() -> Variant:
			var m := MasteryData.new()
			var n := (_mastery_db.masteries.size() if _mastery_db != null else 0) + 1
			m.mastery_id = "mastery_%d" % n
			m.display_name = "極意 %d" % n
			return m,
		"duplicate_item": func(src: Variant, is_cut: bool) -> Variant:
			var m := _clone_list_entry(src) as MasteryData
			if m != null and not is_cut and _mastery_db != null:
				var ids := PackedStringArray()
				for x: MasteryData in _mastery_db.masteries:
					if x != null:
						ids.push_back(x.mastery_id)
				m.mastery_id = _make_unique_list_id(ids, m.mastery_id)
				m.display_name = "%s (複製)" % m.display_name
			return m,
		"refresh": func() -> void:
			_refresh_mastery_list()
			_rebuild_mastery_detail(),
		"on_select_changed": func() -> void: _rebuild_mastery_detail(),
	})
	_mastery_detail_box = _create_scroll_vbox(parts["right"])
	_refresh_mastery_list()
	_rebuild_mastery_detail()


func _refresh_mastery_list() -> void:
	if _mastery_list == null:
		return
	_mastery_list.clear()
	if _mastery_db == null:
		return
	for i in range(_mastery_db.masteries.size()):
		var m := _mastery_db.masteries[i] as MasteryData
		if m != null:
			_mastery_list.add_item("[%s] %s (Lv最大:%d)" % [m.mastery_id, m.display_name, m.get_max_level()])
	if _mastery_db.masteries.is_empty():
		_selected_mastery_idx = -1
	else:
		_selected_mastery_idx = clampi(_selected_mastery_idx, 0, _mastery_db.masteries.size() - 1)
		_mastery_list.select(_selected_mastery_idx)


func _on_add_mastery() -> void:
	if _mastery_db == null:
		return
	var m := MasteryData.new()
	var n := _mastery_db.masteries.size() + 1
	var ids := PackedStringArray()
	for x: MasteryData in _mastery_db.masteries:
		if x != null:
			ids.push_back(x.mastery_id)
	m.mastery_id = _make_unique_new_id(ids, "mastery_", n)
	m.display_name = "極意 %d" % n
	var arr: Array[MasteryData] = []
	for ex in _mastery_db.masteries:
		if ex != null:
			arr.append(ex)
	arr.append(m)
	_mastery_db.masteries = arr
	_selected_mastery_idx = arr.size() - 1
	_mark_dirty()
	_refresh_mastery_list()
	_rebuild_mastery_detail()


func _on_dup_mastery() -> void:
	if _mastery_db == null or _selected_mastery_idx < 0 or _selected_mastery_idx >= _mastery_db.masteries.size():
		return
	var src := _mastery_db.masteries[_selected_mastery_idx] as MasteryData
	if src == null:
		return
	var copy := src.duplicate(true) as MasteryData
	var ids := PackedStringArray()
	for x: MasteryData in _mastery_db.masteries:
		if x != null:
			ids.push_back(x.mastery_id)
	copy.mastery_id = _make_unique_list_id(ids, src.mastery_id)
	copy.display_name = "%s (複製)" % src.display_name
	var arr: Array[MasteryData] = []
	for ex in _mastery_db.masteries:
		if ex != null:
			arr.append(ex)
	arr.insert(_selected_mastery_idx + 1, copy)
	_mastery_db.masteries = arr
	_selected_mastery_idx += 1
	_mark_dirty()
	_refresh_mastery_list()
	_rebuild_mastery_detail()


func _on_del_mastery() -> void:
	if _mastery_db == null or _selected_mastery_idx < 0 or _selected_mastery_idx >= _mastery_db.masteries.size():
		return
	var arr: Array[MasteryData] = []
	for i in range(_mastery_db.masteries.size()):
		if i != _selected_mastery_idx and _mastery_db.masteries[i] != null:
			arr.append(_mastery_db.masteries[i])
	_mastery_db.masteries = arr
	_selected_mastery_idx = mini(_selected_mastery_idx, arr.size() - 1)
	_mark_dirty()
	_refresh_mastery_list()
	_rebuild_mastery_detail()


func _rebuild_mastery_detail() -> void:
	if _mastery_detail_box == null:
		return
	_is_rebuilding = true
	_clear_children(_mastery_detail_box)
	if _mastery_db == null or _selected_mastery_idx < 0 or _selected_mastery_idx >= _mastery_db.masteries.size():
		var hint := Label.new()
		hint.text = "左の一覧から極意強化を選択するか、「+ 追加」で作成してください。"
		_mastery_detail_box.add_child(hint)
		_is_rebuilding = false
		return

	var m := _mastery_db.masteries[_selected_mastery_idx] as MasteryData
	if m == null:
		_is_rebuilding = false
		return

	# 基本情報
	var basic_grid := _create_section_grid(_mastery_detail_box, "極意強化 基本情報 (mastery_database.tres)", 2)
	_add_text_field(basic_grid, "極意ID", m, "mastery_id", _refresh_mastery_list)
	_add_text_field(basic_grid, "名前", m, "display_name", _refresh_mastery_list)
	var m_desc_grid := _create_section_grid(_mastery_detail_box, "極意強化 説明文", 1)
	_add_multiline_text_field_stacked(m_desc_grid, "説明文", m, "description", "極意の説明文を入力")

	# 1) 習得スキル一覧（必要ポイントの直下に累計必要ポイントを自動計算表示）
	var sl_hdr := Label.new()
	sl_hdr.text = "■ 習得スキル一覧（使用スキル・パッシブのみ / 段階順にレベル1〜）"
	sl_hdr.add_theme_color_override("font_color", Color(0.55, 0.88, 1.0))
	_mastery_detail_box.add_child(sl_hdr)

	var sl_panel := PanelContainer.new()
	sl_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mastery_detail_box.add_child(sl_panel)

	var sl_vb := VBoxContainer.new()
	sl_vb.add_theme_constant_override("separation", 8)
	sl_panel.add_child(sl_vb)

	var skill_opts: Array[Dictionary] = []
	if _skill_db != null:
		for sk_raw in _skill_db.skills:
			var sk := sk_raw as SkillData
			if sk != null and sk.action_type != SkillData.ACTION_TYPE_ITEM and sk.action_type <= SkillData.ACTION_TYPE_PASSIVE:
				skill_opts.append({ "id": sk.skill_id, "label": "%s (%s)" % [sk.display_name, sk.skill_id] })
	var cum_labels: Array[Label] = []
	var update_cum_labels := func() -> void:
		var running := 0
		for idx in range(cum_labels.size()):
			var entry_obj := m.skill_learns[idx] as MasterySkillLearnEntry if idx < m.skill_learns.size() else null
			var pts := entry_obj.required_points if entry_obj != null else 0
			running += maxi(0, pts)
			cum_labels[idx].text = "累計必要ポイント: %d" % running

	if m.skill_learns.is_empty():
		var empty_sl := Label.new()
		empty_sl.text = "（習得スキルは登録されていません）"
		empty_sl.modulate = Color(0.75, 0.78, 0.85)
		sl_vb.add_child(empty_sl)
	else:
		for i in range(m.skill_learns.size()):
			var entry := m.skill_learns[i] as MasterySkillLearnEntry
			if entry == null:
				continue
			var card := PanelContainer.new()
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			sl_vb.add_child(card)
			var cvb := VBoxContainer.new()
			cvb.add_theme_constant_override("separation", 4)
			card.add_child(cvb)

			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			cvb.add_child(row)

			var lv_tag := Label.new()
			lv_tag.text = "Lv%d:" % (i + 1)
			lv_tag.custom_minimum_size = Vector2(44, 0)
			row.add_child(lv_tag)

			# 必要ポイント（下に累計必要ポイントを自動表示）
			var pt_vb := VBoxContainer.new()
			pt_vb.add_theme_constant_override("separation", 2)
			row.add_child(pt_vb)

			var pt_row := HBoxContainer.new()
			pt_row.add_theme_constant_override("separation", 4)
			pt_vb.add_child(pt_row)

			var pt_lbl := Label.new()
			pt_lbl.text = "必要ポイント:"
			pt_row.add_child(pt_lbl)

			var pt_spin := SpinBox.new()
			pt_spin.min_value = 0
			pt_spin.max_value = 99999
			pt_spin.step = 1
			pt_spin.value = entry.required_points
			pt_spin.value_changed.connect(func(v: float) -> void:
				if _is_rebuilding:
					return
				entry.required_points = maxi(0, int(v))
				update_cum_labels.call()
				_mark_dirty()
			)
			pt_row.add_child(pt_spin)

			var cum_lbl := Label.new()
			cum_lbl.add_theme_color_override("font_color", Color(0.70, 0.90, 1.0))
			cum_lbl.add_theme_font_size_override("font_size", 12)
			pt_vb.add_child(cum_lbl)
			cum_labels.append(cum_lbl)

			var sk_lbl := Label.new()
			sk_lbl.text = "習得スキル:"
			row.add_child(sk_lbl)

			var sk_opt := OptionButton.new()
			sk_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_configure_wrapping_option_button(sk_opt, true)
			sk_opt.add_item("（なし / ポイント消費段階）", 0)
			var sel_i := 0
			for oi in range(skill_opts.size()):
				sk_opt.add_item(str(skill_opts[oi]["label"]), oi + 1)
				if str(skill_opts[oi]["id"]) == entry.skill_id:
					sel_i = oi + 1
			sk_opt.selected = sel_i
			sk_opt.item_selected.connect(func(sel: int) -> void:
				if _is_rebuilding:
					return
				entry.skill_id = "" if sel <= 0 else str(skill_opts[sel - 1]["id"])
				_mark_dirty()
			)
			row.add_child(sk_opt)

			var r_idx := i
			var up_btn := Button.new()
			up_btn.text = "↑"
			up_btn.disabled = (i == 0)
			up_btn.pressed.connect(func() -> void:
				var arr: Array[MasterySkillLearnEntry] = []
				for ex in m.skill_learns:
					if ex != null:
						arr.append(ex)
				var tmp := arr[r_idx - 1]
				arr[r_idx - 1] = arr[r_idx]
				arr[r_idx] = tmp
				m.skill_learns = arr
				_mark_dirty()
				call_deferred("_rebuild_mastery_detail")
			)
			row.add_child(up_btn)

			var dn_btn := Button.new()
			dn_btn.text = "↓"
			dn_btn.disabled = (i >= m.skill_learns.size() - 1)
			dn_btn.pressed.connect(func() -> void:
				var arr: Array[MasterySkillLearnEntry] = []
				for ex in m.skill_learns:
					if ex != null:
						arr.append(ex)
				var tmp := arr[r_idx + 1]
				arr[r_idx + 1] = arr[r_idx]
				arr[r_idx] = tmp
				m.skill_learns = arr
				_mark_dirty()
				call_deferred("_rebuild_mastery_detail")
			)
			row.add_child(dn_btn)

			var del_btn := Button.new()
			del_btn.text = "削除"
			del_btn.pressed.connect(func() -> void:
				var arr: Array[MasterySkillLearnEntry] = []
				for k in range(m.skill_learns.size()):
					if k != r_idx and m.skill_learns[k] != null:
						arr.append(m.skill_learns[k])
				m.skill_learns = arr
				_mark_dirty()
				_refresh_mastery_list()
				call_deferred("_rebuild_mastery_detail")
			)
			row.add_child(del_btn)
		update_cum_labels.call()

	var add_sl_btn := Button.new()
	add_sl_btn.text = "+ 習得スキル段階を追加"
	add_sl_btn.pressed.connect(func() -> void:
		var ne := MasterySkillLearnEntry.new()
		ne.required_points = 1
		var arr: Array[MasterySkillLearnEntry] = []
		for ex in m.skill_learns:
			if ex != null:
				arr.append(ex)
		arr.append(ne)
		m.skill_learns = arr
		_mark_dirty()
		_refresh_mastery_list()
		call_deferred("_rebuild_mastery_detail")
	)
	sl_vb.add_child(add_sl_btn)

	# 2) 必要極意一覧（解放条件）
	var m_opts := _get_mastery_entries()
	var req_hdr := Label.new()
	req_hdr.text = "■ 必要極意一覧（解放条件：参照先の現在レベルが必要レベル以上か判定）"
	req_hdr.add_theme_color_override("font_color", Color(0.55, 0.88, 1.0))
	_mastery_detail_box.add_child(req_hdr)

	var req_panel := PanelContainer.new()
	req_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mastery_detail_box.add_child(req_panel)
	var req_vb := VBoxContainer.new()
	req_vb.add_theme_constant_override("separation", 6)
	req_panel.add_child(req_vb)

	for i in range(m.required_masteries.size()):
		var entry := m.required_masteries[i] as MasteryRequirementEntry
		if entry == null:
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		req_vb.add_child(row)
		var opt := OptionButton.new()
		opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_configure_wrapping_option_button(opt, true)
		var sel_i := 0
		for oi in range(m_opts.size()):
			opt.add_item(str(m_opts[oi]["label"]), oi)
			if str(m_opts[oi]["id"]) == entry.mastery_id:
				sel_i = oi
		if not m_opts.is_empty():
			opt.selected = sel_i
			opt.item_selected.connect(func(sel: int) -> void:
				if _is_rebuilding or sel < 0 or sel >= m_opts.size():
					return
				entry.mastery_id = str(m_opts[sel]["id"])
				_mark_dirty()
			)
		row.add_child(opt)
		var lv_lbl := Label.new()
		lv_lbl.text = "必要Lv:"
		row.add_child(lv_lbl)
		var lv_spin := SpinBox.new()
		lv_spin.min_value = 1
		lv_spin.max_value = 999
		lv_spin.step = 1
		lv_spin.value = entry.required_level
		lv_spin.value_changed.connect(func(v: float) -> void:
			if _is_rebuilding:
				return
			entry.required_level = clampi(int(v), 1, 999)
			_mark_dirty()
		)
		row.add_child(lv_spin)
		var r_idx := i
		var del_btn := Button.new()
		del_btn.text = "削除"
		del_btn.pressed.connect(func() -> void:
			var arr: Array[MasteryRequirementEntry] = []
			for k in range(m.required_masteries.size()):
				if k != r_idx and m.required_masteries[k] != null:
					arr.append(m.required_masteries[k])
			m.required_masteries = arr
			_mark_dirty()
			call_deferred("_rebuild_mastery_detail")
		)
		row.add_child(del_btn)

	var add_req_btn := Button.new()
	add_req_btn.text = "+ 必要極意を追加"
	add_req_btn.disabled = m_opts.is_empty()
	add_req_btn.pressed.connect(func() -> void:
		var ne := MasteryRequirementEntry.new()
		if not m_opts.is_empty():
			ne.mastery_id = str(m_opts[0]["id"])
		ne.required_level = 1
		var arr: Array[MasteryRequirementEntry] = []
		for ex in m.required_masteries:
			if ex != null:
				arr.append(ex)
		arr.append(ne)
		m.required_masteries = arr
		_mark_dirty()
		call_deferred("_rebuild_mastery_detail")
	)
	req_vb.add_child(add_req_btn)

	# 3) 習得極意一覧（派生・自動解放）
	var unl_hdr := Label.new()
	unl_hdr.text = "■ 習得極意一覧（派生・自動解放：自データの現在レベルが到達時に習得）"
	unl_hdr.add_theme_color_override("font_color", Color(0.55, 0.88, 1.0))
	_mastery_detail_box.add_child(unl_hdr)

	var unl_panel := PanelContainer.new()
	unl_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mastery_detail_box.add_child(unl_panel)
	var unl_vb := VBoxContainer.new()
	unl_vb.add_theme_constant_override("separation", 6)
	unl_panel.add_child(unl_vb)

	for i in range(m.unlock_masteries.size()):
		var entry := m.unlock_masteries[i] as MasteryUnlockEntry
		if entry == null:
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		unl_vb.add_child(row)
		var opt := OptionButton.new()
		opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_configure_wrapping_option_button(opt, true)
		var sel_i := 0
		for oi in range(m_opts.size()):
			opt.add_item(str(m_opts[oi]["label"]), oi)
			if str(m_opts[oi]["id"]) == entry.mastery_id:
				sel_i = oi
		if not m_opts.is_empty():
			opt.selected = sel_i
			opt.item_selected.connect(func(sel: int) -> void:
				if _is_rebuilding or sel < 0 or sel >= m_opts.size():
					return
				entry.mastery_id = str(m_opts[sel]["id"])
				_mark_dirty()
			)
		row.add_child(opt)
		var lv_lbl := Label.new()
		lv_lbl.text = "習得Lv:"
		row.add_child(lv_lbl)
		var lv_spin := SpinBox.new()
		lv_spin.min_value = 1
		lv_spin.max_value = 999
		lv_spin.step = 1
		lv_spin.value = entry.unlock_level
		lv_spin.value_changed.connect(func(v: float) -> void:
			if _is_rebuilding:
				return
			entry.unlock_level = clampi(int(v), 1, 999)
			_mark_dirty()
		)
		row.add_child(lv_spin)
		var r_idx := i
		var del_btn := Button.new()
		del_btn.text = "削除"
		del_btn.pressed.connect(func() -> void:
			var arr: Array[MasteryUnlockEntry] = []
			for k in range(m.unlock_masteries.size()):
				if k != r_idx and m.unlock_masteries[k] != null:
					arr.append(m.unlock_masteries[k])
			m.unlock_masteries = arr
			_mark_dirty()
			call_deferred("_rebuild_mastery_detail")
		)
		row.add_child(del_btn)

	var add_unl_btn := Button.new()
	add_unl_btn.text = "+ 習得極意を追加"
	add_unl_btn.disabled = m_opts.is_empty()
	add_unl_btn.pressed.connect(func() -> void:
		var ne := MasteryUnlockEntry.new()
		if not m_opts.is_empty():
			ne.mastery_id = str(m_opts[0]["id"])
		ne.unlock_level = 1
		var arr: Array[MasteryUnlockEntry] = []
		for ex in m.unlock_masteries:
			if ex != null:
				arr.append(ex)
		arr.append(ne)
		m.unlock_masteries = arr
		_mark_dirty()
		call_deferred("_rebuild_mastery_detail")
	)
	unl_vb.add_child(add_unl_btn)

	_is_rebuilding = false


# ============================================================================
# 職業システム関連 共通ヘルパー＆各既存DB拡張セクション
# ============================================================================

const JOB_SYSTEM_MODE_OPTIONS: Array[Dictionary] = [
	{ "id": JobDatabase.JOB_SYSTEM_NONE, "label": "なし（無効）" },
	{ "id": JobDatabase.JOB_SYSTEM_SYNC_ACTOR_LEVEL, "label": "主人公レベル同期制（シングル）" },
	{ "id": JobDatabase.JOB_SYSTEM_POINT, "label": "職業ポイント制（シングル）" },
	{ "id": JobDatabase.JOB_SYSTEM_EXP, "label": "職業経験値制（シングル）" },
	{ "id": JobDatabase.JOB_SYSTEM_POINT_MULTI, "label": "職業ポイント＋主人公レベル（マルチ）" },
]

const JOB_INHERIT_MODE_OPTIONS: Array[Dictionary] = [
	{ "id": JobDatabase.JOB_INHERIT_SHARED, "label": "他職業共用" },
	{ "id": JobDatabase.JOB_INHERIT_EXCLUSIVE_ALLOW, "label": "専用かつ継承許可" },
	{ "id": JobDatabase.JOB_INHERIT_EXCLUSIVE_FORBID, "label": "専用かつ継承禁止" },
]


func _get_job_entries() -> Array:
	var out: Array = []
	if _job_db == null:
		return out
	for j_raw in _job_db.jobs:
		var j := j_raw as JobData
		if j != null and not j.job_id.is_empty():
			out.append({ "id": j.job_id, "label": "%s (%s)" % [j.display_name, j.job_id] })
	return out


func _get_job_checkbox_entries() -> Array:
	var out: Array = []
	if _job_db == null:
		return out
	for j_raw in _job_db.jobs:
		var j := j_raw as JobData
		if j != null and not j.job_id.is_empty():
			out.append({ "id": j.job_id, "name": j.display_name })
	return out


func _get_ally_checkbox_entries() -> Array:
	var out: Array = []
	if _battler_db == null:
		return out
	for b_raw in _battler_db.battlers:
		var b := b_raw as BattlerData
		if b != null and b.is_ally and not b.battler_id.is_empty():
			out.append({ "id": b.battler_id, "name": b.display_name })
	return out


func _get_skill_label_entries() -> Array:
	var out: Array = []
	if _skill_db == null:
		return out
	for s_raw in _skill_db.skills:
		var s := s_raw as SkillData
		if s != null and s.action_type != SkillData.ACTION_TYPE_ITEM and s.action_type <= SkillData.ACTION_TYPE_PASSIVE:
			out.append({ "id": s.skill_id, "label": "%s (%s)" % [s.display_name, s.skill_id] })
	return out


func _build_job_req_list_ui(
		parent: VBoxContainer,
		title_text: String,
		target: Object,
		prop_name: String,
		rebuild_callable: Callable) -> void:
	var hdr := Label.new()
	hdr.text = title_text
	hdr.add_theme_color_override("font_color", Color(0.75, 0.90, 1.0))
	_configure_wrapping_label(hdr)
	parent.add_child(hdr)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	parent.add_child(vb)

	var j_opts := _get_job_entries()
	var reqs_raw: Array = target.get(prop_name)
	for i in range(reqs_raw.size()):
		var entry := reqs_raw[i] as JobRequirementEntry
		if entry == null:
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		vb.add_child(row)

		var opt := OptionButton.new()
		opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_configure_wrapping_option_button(opt, true)
		var sel_i := 0
		if j_opts.is_empty():
			opt.add_item("（職業未登録）", 0)
			opt.disabled = true
		else:
			for oi in range(j_opts.size()):
				opt.add_item(str(j_opts[oi]["label"]), oi)
				if str(j_opts[oi]["id"]) == entry.job_id:
					sel_i = oi
			opt.selected = sel_i
			opt.item_selected.connect(func(sel: int) -> void:
				if _is_rebuilding or sel < 0 or sel >= j_opts.size():
					return
				entry.job_id = str(j_opts[sel]["id"])
				_mark_dirty()
			)
		row.add_child(opt)

		var lv_lbl := Label.new()
		lv_lbl.text = "必要Lv:"
		row.add_child(lv_lbl)

		var lv_spin := SpinBox.new()
		lv_spin.min_value = 1
		lv_spin.max_value = 999
		lv_spin.step = 1
		lv_spin.value = entry.required_level
		lv_spin.value_changed.connect(func(v: float) -> void:
			if _is_rebuilding:
				return
			entry.required_level = clampi(int(v), 1, 999)
			_mark_dirty()
		)
		row.add_child(lv_spin)

		var r_idx := i
		var del_btn := Button.new()
		del_btn.text = "削除"
		del_btn.pressed.connect(func() -> void:
			var cur: Array = target.get(prop_name)
			var next_arr: Array[JobRequirementEntry] = []
			for k in range(cur.size()):
				if k != r_idx and cur[k] is JobRequirementEntry:
					next_arr.append(cur[k] as JobRequirementEntry)
			target.set(prop_name, next_arr)
			_mark_dirty()
			rebuild_callable.call_deferred()
		)
		row.add_child(del_btn)

	var add_btn := Button.new()
	add_btn.text = "+ 必要職業を追加"
	add_btn.disabled = j_opts.is_empty()
	add_btn.pressed.connect(func() -> void:
		var ne := JobRequirementEntry.new()
		if not j_opts.is_empty():
			ne.job_id = str(j_opts[0]["id"])
		ne.required_level = 1
		var cur: Array = target.get(prop_name)
		var next_arr: Array[JobRequirementEntry] = []
		for ex in cur:
			if ex is JobRequirementEntry:
				next_arr.append(ex as JobRequirementEntry)
		next_arr.append(ne)
		target.set(prop_name, next_arr)
		_mark_dirty()
		rebuild_callable.call_deferred()
	)
	vb.add_child(add_btn)


func _build_battler_job_section(parent: VBoxContainer, b: BattlerData) -> void:
	if parent == null or b == null:
		return
	var hdr := Label.new()
	hdr.text = "■ 職業システム設定（味方のみ）"
	hdr.add_theme_color_override("font_color", Color(0.55, 0.88, 1.0))
	_configure_wrapping_label(hdr)
	parent.add_child(hdr)

	var grid := _create_section_grid(parent, "職業制限・タグ設定", 1)
	_add_tags_field(grid, "クラスチェンジ可能タグ（カンマ区切り・ステータス変化のスキルタグと同書式）", b, "job_change_allowed_tags")
	_add_tags_field(grid, "クラスロックタグ（カンマ区切り・該当タグ職業のLv操作/所属変更を禁止）", b, "job_lock_tags")
	_add_bool_field(grid, "職業変更禁止（ONで所属職業の変更を禁止）", b, "forbid_job_change")

	var forbid_grid := _create_section_grid(parent, "転職禁止職業（複数選択可）", 3)
	_add_string_array_checkboxes(forbid_grid, b, "forbidden_job_ids", _get_job_checkbox_entries())

	var init_panel := PanelContainer.new()
	init_panel.name = "BattlerInitialJobsPanel"
	init_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(init_panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	init_panel.add_child(vb)

	var init_hdr := Label.new()
	init_hdr.text = "初期所属職業（職業・職業Lv・所属済フラグ）"
	init_hdr.add_theme_color_override("font_color", Color(0.75, 0.90, 1.0))
	vb.add_child(init_hdr)

	var j_opts := _get_job_entries()
	var entries: Array = b.initial_jobs
	if entries.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "（初期所属職業は登録されていません）"
		empty_lbl.modulate = Color(0.75, 0.78, 0.85)
		vb.add_child(empty_lbl)
	else:
		for i in range(entries.size()):
			var entry := entries[i] as BattlerInitialJobEntry
			if entry == null:
				continue
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			vb.add_child(row)

			var opt := OptionButton.new()
			opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_configure_wrapping_option_button(opt, true)
			if j_opts.is_empty():
				opt.add_item("（職業未登録）", 0)
				opt.disabled = true
			else:
				var sel_i := 0
				for oi in range(j_opts.size()):
					opt.add_item(str(j_opts[oi]["label"]), oi)
					if str(j_opts[oi]["id"]) == entry.job_id:
						sel_i = oi
				opt.selected = sel_i
				opt.item_selected.connect(func(sel: int) -> void:
					if _is_rebuilding or sel < 0 or sel >= j_opts.size():
						return
					entry.job_id = str(j_opts[sel]["id"])
					_mark_dirty()
				)
			row.add_child(opt)

			var lv_lbl := Label.new()
			lv_lbl.text = "Lv:"
			row.add_child(lv_lbl)

			var lv_spin := SpinBox.new()
			lv_spin.min_value = 1
			lv_spin.max_value = 999
			lv_spin.step = 1
			lv_spin.value = entry.job_level
			lv_spin.value_changed.connect(func(v: float) -> void:
				if _is_rebuilding:
					return
				entry.job_level = clampi(int(v), 1, 999)
				_mark_dirty()
			)
			row.add_child(lv_spin)

			var act_cb := CheckBox.new()
			act_cb.text = "所属済"
			act_cb.button_pressed = entry.is_active
			act_cb.toggled.connect(func(p: bool) -> void:
				if _is_rebuilding:
					return
				entry.is_active = p
				_mark_dirty()
			)
			row.add_child(act_cb)

			var r_idx := i
			var del_btn := Button.new()
			del_btn.text = "削除"
			del_btn.pressed.connect(func() -> void:
				var next_arr: Array[BattlerInitialJobEntry] = []
				for k in range(b.initial_jobs.size()):
					if k != r_idx and b.initial_jobs[k] != null:
						next_arr.append(b.initial_jobs[k])
				b.initial_jobs = next_arr
				_mark_dirty()
				call_deferred("_rebuild_battler_detail")
			)
			row.add_child(del_btn)

	var add_btn := Button.new()
	add_btn.text = "+ 初期所属職業を追加"
	add_btn.disabled = j_opts.is_empty()
	add_btn.pressed.connect(func() -> void:
		var ne := BattlerInitialJobEntry.new()
		if not j_opts.is_empty():
			ne.job_id = str(j_opts[0]["id"])
		ne.job_level = 1
		ne.is_active = b.initial_jobs.is_empty()
		var arr: Array[BattlerInitialJobEntry] = []
		for ex in b.initial_jobs:
			if ex != null:
				arr.append(ex)
		arr.append(ne)
		b.initial_jobs = arr
		_mark_dirty()
		call_deferred("_rebuild_battler_detail")
	)
	vb.add_child(add_btn)


func _build_passive_required_jobs_section(parent: VBoxContainer, s: SkillData) -> void:
	if parent == null or s == null:
		return
	var panel := PanelContainer.new()
	panel.name = "SkillPassiveRequiredJobsPanel"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	panel.add_child(vb)
	_build_job_req_list_ui(
		vb,
		"■ 発動条件職業一覧（パッシブのみ・未設定時は常時有効 / すべての必要職業Lvを満たす時のみ発動）",
		s,
		"required_jobs_for_passive",
		Callable(self, "_rebuild_skill_detail")
	)


func _build_system_job_section() -> void:
	if _system_detail_box == null or _system_db == null:
		return
	var job_grid := _create_section_grid(_system_detail_box, "職業システム設定", 2)
	_add_enum_field(job_grid, "職業システム有効フラグ（動作モード）", _system_db, "job_system_mode", JOB_SYSTEM_MODE_OPTIONS)
	_add_int_field(job_grid, "職業ポイント制最大割振職業数（0=無制限）", _system_db, "job_point_max_allocated_jobs", 0, 999)

	# クラスタグ最大割振数
	var lim_panel := PanelContainer.new()
	lim_panel.name = "SystemJobTagLimitsPanel"
	lim_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_system_detail_box.add_child(lim_panel)
	var lim_vb := VBoxContainer.new()
	lim_vb.add_theme_constant_override("separation", 6)
	lim_panel.add_child(lim_vb)
	var lim_hdr := Label.new()
	lim_hdr.text = "■ クラスタグ最大割振数（0以下=制限なし）"
	lim_hdr.add_theme_color_override("font_color", Color(0.55, 0.88, 1.0))
	lim_vb.add_child(lim_hdr)

	var lim_entries: Array = _system_db.job_tag_allocation_limits
	for i in range(lim_entries.size()):
		var entry := lim_entries[i] as JobTagAllocationLimitEntry
		if entry == null:
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		lim_vb.add_child(row)

		var tag_ed := LineEdit.new()
		tag_ed.placeholder_text = "クラスタグ（1個）"
		tag_ed.text = entry.class_tag
		tag_ed.custom_minimum_size = Vector2(150, 0)
		tag_ed.text_changed.connect(func(v: String) -> void:
			if _is_rebuilding:
				return
			entry.class_tag = v.strip_edges()
			_mark_dirty()
		)
		row.add_child(tag_ed)

		var cap_lbl := Label.new()
		cap_lbl.text = "1職Lv上限:"
		row.add_child(cap_lbl)
		var cap_spin := SpinBox.new()
		cap_spin.min_value = 0
		cap_spin.max_value = 999
		cap_spin.step = 1
		cap_spin.value = entry.job_level_cap
		cap_spin.value_changed.connect(func(v: float) -> void:
			if _is_rebuilding:
				return
			entry.job_level_cap = maxi(0, int(v))
			_mark_dirty()
		)
		row.add_child(cap_spin)

		var cnt_lbl := Label.new()
		cnt_lbl.text = "割振職数上限:"
		row.add_child(cnt_lbl)
		var cnt_spin := SpinBox.new()
		cnt_spin.min_value = 0
		cnt_spin.max_value = 999
		cnt_spin.step = 1
		cnt_spin.value = entry.max_allocated_jobs
		cnt_spin.value_changed.connect(func(v: float) -> void:
			if _is_rebuilding:
				return
			entry.max_allocated_jobs = maxi(0, int(v))
			_mark_dirty()
		)
		row.add_child(cnt_spin)

		var r_idx := i
		var del_btn := Button.new()
		del_btn.text = "削除"
		del_btn.pressed.connect(func() -> void:
			var next_arr: Array[JobTagAllocationLimitEntry] = []
			for k in range(_system_db.job_tag_allocation_limits.size()):
				if k != r_idx and _system_db.job_tag_allocation_limits[k] != null:
					next_arr.append(_system_db.job_tag_allocation_limits[k])
			_system_db.job_tag_allocation_limits = next_arr
			_mark_dirty()
			call_deferred("_rebuild_system_detail")
		)
		row.add_child(del_btn)

	var add_lim_btn := Button.new()
	add_lim_btn.text = "+ クラスタグ最大割振数を追加"
	add_lim_btn.pressed.connect(func() -> void:
		var ne := JobTagAllocationLimitEntry.new()
		var arr: Array[JobTagAllocationLimitEntry] = []
		for ex in _system_db.job_tag_allocation_limits:
			if ex != null:
				arr.append(ex)
		arr.append(ne)
		_system_db.job_tag_allocation_limits = arr
		_mark_dirty()
		call_deferred("_rebuild_system_detail")
	)
	lim_vb.add_child(add_lim_btn)

	# 職業ポイント制タグ選択肢
	var flt_panel := PanelContainer.new()
	flt_panel.name = "SystemJobPointTagFiltersPanel"
	flt_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_system_detail_box.add_child(flt_panel)
	var flt_vb := VBoxContainer.new()
	flt_vb.add_theme_constant_override("separation", 6)
	flt_panel.add_child(flt_vb)
	var flt_hdr := Label.new()
	flt_hdr.text = "■ 職業ポイント制タグ選択肢（メニューの職業タグフィルタ用・1行1タグ）"
	flt_hdr.add_theme_color_override("font_color", Color(0.55, 0.88, 1.0))
	flt_vb.add_child(flt_hdr)

	var filters: PackedStringArray = _system_db.job_point_tag_filters
	for i in range(filters.size()):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		flt_vb.add_child(row)
		var ed := LineEdit.new()
		ed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ed.placeholder_text = "職業タグ（1個）"
		ed.text = str(filters[i])
		var f_idx := i
		ed.text_changed.connect(func(v: String) -> void:
			if _is_rebuilding:
				return
			var next_arr := _system_db.job_point_tag_filters.duplicate()
			if f_idx < next_arr.size():
				next_arr[f_idx] = v.strip_edges()
				_system_db.job_point_tag_filters = next_arr
				_mark_dirty()
		)
		row.add_child(ed)
		var del_btn := Button.new()
		del_btn.text = "削除"
		del_btn.pressed.connect(func() -> void:
			var next_arr := PackedStringArray()
			var cur := _system_db.job_point_tag_filters
			for k in range(cur.size()):
				if k != f_idx:
					next_arr.push_back(cur[k])
			_system_db.job_point_tag_filters = next_arr
			_mark_dirty()
			call_deferred("_rebuild_system_detail")
		)
		row.add_child(del_btn)

	var add_flt_btn := Button.new()
	add_flt_btn.text = "+ タグ選択肢を追加"
	add_flt_btn.pressed.connect(func() -> void:
		var next_arr := _system_db.job_point_tag_filters.duplicate()
		next_arr.push_back("")
		_system_db.job_point_tag_filters = next_arr
		_mark_dirty()
		call_deferred("_rebuild_system_detail")
	)
	flt_vb.add_child(add_flt_btn)


# ============================================================================
# 職業DB タブ
# ============================================================================

func _build_job_tab() -> void:
	var parts := _create_split_tab("職業DB", _on_add_job, _on_dup_job, _on_del_job)
	_job_list = parts["list"]
	_job_list.item_selected.connect(func(idx: int) -> void:
		_selected_job_idx = idx
		_rebuild_job_detail()
	)
	_attach_list_operations(parts, {
		"kind": "job",
		"get_array": func() -> Array: return _job_db.jobs.duplicate() if _job_db != null else [],
		"set_array": func(arr: Array) -> void:
			if _job_db != null:
				var typed: Array[JobData] = []
				for x in arr:
					if x is JobData:
						typed.append(x as JobData)
				_job_db.jobs = typed,
		"get_selected": func() -> int: return _selected_job_idx,
		"set_selected": func(idx: int) -> void: _selected_job_idx = idx,
		"create_new": func() -> Variant:
			var j := JobData.new()
			var n := (_job_db.jobs.size() if _job_db != null else 0) + 1
			j.job_id = "job_%d" % n
			j.display_name = "職業 %d" % n
			return j,
		"duplicate_item": func(src: Variant, is_cut: bool) -> Variant:
			var j := _clone_list_entry(src) as JobData
			if j != null and not is_cut and _job_db != null:
				var ids := PackedStringArray()
				for x: JobData in _job_db.jobs:
					if x != null:
						ids.push_back(x.job_id)
				j.job_id = _make_unique_list_id(ids, j.job_id)
				j.display_name = "%s (複製)" % j.display_name
			return j,
		"refresh": func() -> void:
			_refresh_job_list()
			_rebuild_job_detail(),
		"on_select_changed": func() -> void: _rebuild_job_detail(),
	})
	_job_detail_box = _create_scroll_vbox(parts["right"])
	_refresh_job_list()
	_rebuild_job_detail()


func _refresh_job_list() -> void:
	if _job_list == null:
		return
	_job_list.clear()
	if _job_db == null:
		return
	for i in range(_job_db.jobs.size()):
		var j := _job_db.jobs[i] as JobData
		if j != null:
			var tag_s := " [%s]" % j.class_tag if not j.class_tag.is_empty() else ""
			_job_list.add_item("[%s] %s%s" % [j.job_id, j.display_name, tag_s])
	if _job_db.jobs.is_empty():
		_selected_job_idx = -1
	else:
		_selected_job_idx = clampi(_selected_job_idx, 0, _job_db.jobs.size() - 1)
		_job_list.select(_selected_job_idx)


func _on_add_job() -> void:
	if _job_db == null:
		return
	var j := JobData.new()
	var n := _job_db.jobs.size() + 1
	var ids := PackedStringArray()
	for x: JobData in _job_db.jobs:
		if x != null:
			ids.push_back(x.job_id)
	j.job_id = _make_unique_new_id(ids, "job_", n)
	j.display_name = "職業 %d" % n
	var arr: Array[JobData] = []
	for ex in _job_db.jobs:
		if ex != null:
			arr.append(ex)
	arr.append(j)
	_job_db.jobs = arr
	_selected_job_idx = arr.size() - 1
	_mark_dirty()
	_refresh_job_list()
	_rebuild_job_detail()


func _on_dup_job() -> void:
	if _job_db == null or _selected_job_idx < 0 or _selected_job_idx >= _job_db.jobs.size():
		return
	var src := _job_db.jobs[_selected_job_idx] as JobData
	if src == null:
		return
	var copy := src.duplicate(true) as JobData
	var ids := PackedStringArray()
	for x: JobData in _job_db.jobs:
		if x != null:
			ids.push_back(x.job_id)
	copy.job_id = _make_unique_list_id(ids, src.job_id)
	copy.display_name = "%s (複製)" % src.display_name
	var arr: Array[JobData] = []
	for ex in _job_db.jobs:
		if ex != null:
			arr.append(ex)
	arr.insert(_selected_job_idx + 1, copy)
	_job_db.jobs = arr
	_selected_job_idx += 1
	_mark_dirty()
	_refresh_job_list()
	_rebuild_job_detail()


func _on_del_job() -> void:
	if _job_db == null or _selected_job_idx < 0 or _selected_job_idx >= _job_db.jobs.size():
		return
	var arr: Array[JobData] = []
	for i in range(_job_db.jobs.size()):
		if i != _selected_job_idx and _job_db.jobs[i] != null:
			arr.append(_job_db.jobs[i])
	_job_db.jobs = arr
	_selected_job_idx = mini(_selected_job_idx, arr.size() - 1)
	_mark_dirty()
	_refresh_job_list()
	_rebuild_job_detail()


func _rebuild_job_detail() -> void:
	if _job_detail_box == null:
		return
	_is_rebuilding = true
	_clear_children(_job_detail_box)
	if _job_db == null or _selected_job_idx < 0 or _selected_job_idx >= _job_db.jobs.size():
		var hint := Label.new()
		hint.text = "左の一覧から職業を選択するか、「+ 追加」で作成してください。"
		_job_detail_box.add_child(hint)
		_is_rebuilding = false
		return

	var j := _job_db.jobs[_selected_job_idx] as JobData
	if j == null:
		_is_rebuilding = false
		return

	# 1) 基本情報
	var basic_grid := _create_section_grid(_job_detail_box, "職業 基本情報 (job_database.tres)", 2)
	_add_text_field(basic_grid, "職業ID", j, "job_id", _refresh_job_list)
	_add_text_field(basic_grid, "表示名", j, "display_name", _refresh_job_list)
	_add_text_field(basic_grid, "短縮名", j, "short_name", Callable())

	var job_flags_grid := _create_section_grid(_job_detail_box, "職業フラグ設定", 2)
	_add_bool_field(job_flags_grid, "常時転職可フラグ（OFF時はイベント解放）", j, "always_unlocked")
	_add_bool_field(job_flags_grid, "無所属時能力値補正（Sync制では無視）", j, "apply_stats_when_unequipped")
	_add_bool_field(job_flags_grid, "割り振り専用フラグ（所属不可）", j, "allocation_only")
	_add_text_field(job_flags_grid, "クラスタグ（1個のみ）", j, "class_tag", _refresh_job_list)

	var job_desc_grid := _create_section_grid(_job_detail_box, "職業 説明文", 1)
	_add_multiline_text_field_stacked(job_desc_grid, "説明文", j, "description", "職業の説明文を入力")

	var job_lv_grid := _create_section_grid(_job_detail_box, "レベル設定", 2)
	_add_int_field(job_lv_grid, "最大職業レベル (1〜999)", j, "max_job_level", 1, 999)

	# 2) 能力値割合補正（12種）
	var rate_grid := _create_section_grid(_job_detail_box, "能力値割合補正（0.0基準 / -0.5=半減, 1.0=2倍）", 3)
	_add_float_field(rate_grid, "最大HP割合", j, "max_hp_rate", -1.0, 100.0, 0.05)
	_add_float_field(rate_grid, "最大MP割合", j, "max_mp_rate", -1.0, 100.0, 0.05)
	_add_float_field(rate_grid, "攻撃力割合", j, "attack_rate", -1.0, 100.0, 0.05)
	_add_float_field(rate_grid, "防御力割合", j, "defense_rate", -1.0, 100.0, 0.05)
	_add_float_field(rate_grid, "魔法力割合", j, "magic_attack_rate", -1.0, 100.0, 0.05)
	_add_float_field(rate_grid, "抵抗力割合", j, "magic_defense_rate", -1.0, 100.0, 0.05)
	_add_float_field(rate_grid, "敏捷性割合", j, "agility_rate", -1.0, 100.0, 0.05)
	_add_float_field(rate_grid, "カスタム1割合", j, "custom_stat_1_rate", -1.0, 100.0, 0.05)
	_add_float_field(rate_grid, "カスタム2割合", j, "custom_stat_2_rate", -1.0, 100.0, 0.05)
	_add_float_field(rate_grid, "カスタム3割合", j, "custom_stat_3_rate", -1.0, 100.0, 0.05)
	_add_float_field(rate_grid, "カスタム4割合", j, "custom_stat_4_rate", -1.0, 100.0, 0.05)
	_add_float_field(rate_grid, "カスタム5割合", j, "custom_stat_5_rate", -1.0, 100.0, 0.05)

	# 3) 1Lvあたり能力値成長（12種・小数点2桁）
	var growth_grid := _create_section_grid(_job_detail_box, "1Lvあたり能力値成長（小数点2桁まで / マルチクラス時は×(味方Lv-1)）", 3)
	_add_float_field(growth_grid, "1Lv最大HP成長", j, "max_hp_growth", -10000.0, 10000.0, 0.01)
	_add_float_field(growth_grid, "1Lv最大MP成長", j, "max_mp_growth", -10000.0, 10000.0, 0.01)
	_add_float_field(growth_grid, "1Lv攻撃力成長", j, "attack_growth", -10000.0, 10000.0, 0.01)
	_add_float_field(growth_grid, "1Lv防御力成長", j, "defense_growth", -10000.0, 10000.0, 0.01)
	_add_float_field(growth_grid, "1Lv魔法力成長", j, "magic_attack_growth", -10000.0, 10000.0, 0.01)
	_add_float_field(growth_grid, "1Lv抵抗力成長", j, "magic_defense_growth", -10000.0, 10000.0, 0.01)
	_add_float_field(growth_grid, "1Lv敏捷性成長", j, "agility_growth", -10000.0, 10000.0, 0.01)
	_add_float_field(growth_grid, "1Lvカスタム1成長", j, "custom_stat_1_growth", -10000.0, 10000.0, 0.01)
	_add_float_field(growth_grid, "1Lvカスタム2成長", j, "custom_stat_2_growth", -10000.0, 10000.0, 0.01)
	_add_float_field(growth_grid, "1Lvカスタム3成長", j, "custom_stat_3_growth", -10000.0, 10000.0, 0.01)
	_add_float_field(growth_grid, "1Lvカスタム4成長", j, "custom_stat_4_growth", -10000.0, 10000.0, 0.01)
	_add_float_field(growth_grid, "1Lvカスタム5成長", j, "custom_stat_5_growth", -10000.0, 10000.0, 0.01)

	# 4) 固定値補正・スロット・タグ
	var fixed_grid := _create_section_grid(_job_detail_box, "固定値補正・スロット増加", 2)
	_add_float_field(fixed_grid, "命中率固定値", j, "hit_rate_bonus", -10.0, 10.0, 0.01)
	_add_float_field(fixed_grid, "回避率固定値", j, "evasion_rate_bonus", -10.0, 10.0, 0.01)
	_add_float_field(fixed_grid, "クリティカル率固定値", j, "critical_rate_bonus", -10.0, 10.0, 0.01)
	_add_float_field(fixed_grid, "ガード率固定値", j, "guard_rate_bonus", -10.0, 10.0, 0.01)
	_add_int_field(fixed_grid, "最大アイテムスロット数増加", j, "max_item_slots_bonus", -99, 999)
	var job_tags_grid := _create_section_grid(_job_detail_box, "職業タグ設定（カンマ区切り）", 1)
	_add_tags_field(job_tags_grid, "スキルタグ（カンマ区切り・ステータス変化のスキルタグと同書式）", j, "skill_tags")
	_add_tags_field(job_tags_grid, "装備タグ（カンマ区切り・ステータス変化の装備タグと同書式）", j, "equipment_tags")

	# 5) 職業習得スキル
	var sk_opts := _get_skill_label_entries()
	var j_opts := _get_job_entries()
	var sk_panel := PanelContainer.new()
	sk_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_job_detail_box.add_child(sk_panel)
	var sk_vb := VBoxContainer.new()
	sk_vb.add_theme_constant_override("separation", 6)
	sk_panel.add_child(sk_vb)
	var sk_hdr := Label.new()
	sk_hdr.text = "■ 職業習得スキル（習得Lv・継承可否・必要職業）"
	sk_hdr.add_theme_color_override("font_color", Color(0.55, 0.88, 1.0))
	sk_vb.add_child(sk_hdr)
	for i in range(j.learnable_skills.size()):
		var entry := j.learnable_skills[i] as JobSkillLearnEntry
		if entry == null:
			continue
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sk_vb.add_child(card)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override("separation", 4)
		card.add_child(cvb)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		cvb.add_child(row)

		var opt := OptionButton.new()
		opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_configure_wrapping_option_button(opt, true)
		var sel_i := 0
		for oi in range(sk_opts.size()):
			opt.add_item(str(sk_opts[oi]["label"]), oi)
			if str(sk_opts[oi]["id"]) == entry.skill_id:
				sel_i = oi
		if not sk_opts.is_empty():
			opt.selected = sel_i
			opt.item_selected.connect(func(sel: int) -> void:
				if _is_rebuilding or sel < 0 or sel >= sk_opts.size():
					return
				entry.skill_id = str(sk_opts[sel]["id"])
				_mark_dirty()
			)
		row.add_child(opt)

		var lv_lbl := Label.new()
		lv_lbl.text = "Lv:"
		row.add_child(lv_lbl)
		var lv_spin := SpinBox.new()
		lv_spin.min_value = 1
		lv_spin.max_value = 999
		lv_spin.step = 1
		lv_spin.value = entry.learn_level
		lv_spin.value_changed.connect(func(v: float) -> void:
			if _is_rebuilding:
				return
			entry.learn_level = clampi(int(v), 1, 999)
			_mark_dirty()
		)
		row.add_child(lv_spin)

		var inh_opt := OptionButton.new()
		inh_opt.custom_minimum_size = Vector2(150, 0)
		var inh_sel := 0
		for ii in range(JOB_INHERIT_MODE_OPTIONS.size()):
			inh_opt.add_item(str(JOB_INHERIT_MODE_OPTIONS[ii]["label"]), int(JOB_INHERIT_MODE_OPTIONS[ii]["id"]))
			if int(JOB_INHERIT_MODE_OPTIONS[ii]["id"]) == entry.inherit_mode:
				inh_sel = ii
		inh_opt.selected = inh_sel
		inh_opt.item_selected.connect(func(sel: int) -> void:
			if _is_rebuilding:
				return
			entry.inherit_mode = inh_opt.get_item_id(sel)
			_mark_dirty()
		)
		row.add_child(inh_opt)

		var r_idx := i
		var del_btn := Button.new()
		del_btn.text = "削除"
		del_btn.pressed.connect(func() -> void:
			var arr: Array[JobSkillLearnEntry] = []
			for k in range(j.learnable_skills.size()):
				if k != r_idx and j.learnable_skills[k] != null:
					arr.append(j.learnable_skills[k])
			j.learnable_skills = arr
			_mark_dirty()
			call_deferred("_rebuild_job_detail")
		)
		row.add_child(del_btn)
		_build_job_req_list_ui(cvb, "必要職業（他職業参照可）", entry, "required_jobs", Callable(self, "_rebuild_job_detail"))

	var add_sk_btn := Button.new()
	add_sk_btn.text = "+ 職業習得スキルを追加"
	add_sk_btn.disabled = sk_opts.is_empty()
	add_sk_btn.pressed.connect(func() -> void:
		var ne := JobSkillLearnEntry.new()
		if not sk_opts.is_empty():
			ne.skill_id = str(sk_opts[0]["id"])
		ne.learn_level = 1
		var arr: Array[JobSkillLearnEntry] = []
		for ex in j.learnable_skills:
			if ex != null:
				arr.append(ex)
		arr.append(ne)
		j.learnable_skills = arr
		_mark_dirty()
		call_deferred("_rebuild_job_detail")
	)
	sk_vb.add_child(add_sk_btn)

	# 6) 職業習得極意強化
	var m_opts := _get_mastery_entries()
	var ms_panel := PanelContainer.new()
	ms_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_job_detail_box.add_child(ms_panel)
	var ms_vb := VBoxContainer.new()
	ms_vb.add_theme_constant_override("separation", 6)
	ms_panel.add_child(ms_vb)
	var ms_hdr := Label.new()
	ms_hdr.text = "■ 職業習得極意強化（習得Lv・継承可否・必要職業）"
	ms_hdr.add_theme_color_override("font_color", Color(0.55, 0.88, 1.0))
	ms_vb.add_child(ms_hdr)
	for i in range(j.learnable_masteries.size()):
		var entry := j.learnable_masteries[i] as JobMasteryLearnEntry
		if entry == null:
			continue
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ms_vb.add_child(card)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override("separation", 4)
		card.add_child(cvb)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		cvb.add_child(row)

		var opt := OptionButton.new()
		opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_configure_wrapping_option_button(opt, true)
		var sel_i := 0
		for oi in range(m_opts.size()):
			opt.add_item(str(m_opts[oi]["label"]), oi)
			if str(m_opts[oi]["id"]) == entry.mastery_id:
				sel_i = oi
		if not m_opts.is_empty():
			opt.selected = sel_i
			opt.item_selected.connect(func(sel: int) -> void:
				if _is_rebuilding or sel < 0 or sel >= m_opts.size():
					return
				entry.mastery_id = str(m_opts[sel]["id"])
				_mark_dirty()
			)
		row.add_child(opt)

		var lv_lbl := Label.new()
		lv_lbl.text = "Lv:"
		row.add_child(lv_lbl)
		var lv_spin := SpinBox.new()
		lv_spin.min_value = 1
		lv_spin.max_value = 999
		lv_spin.step = 1
		lv_spin.value = entry.learn_level
		lv_spin.value_changed.connect(func(v: float) -> void:
			if _is_rebuilding:
				return
			entry.learn_level = clampi(int(v), 1, 999)
			_mark_dirty()
		)
		row.add_child(lv_spin)

		var inh_opt := OptionButton.new()
		inh_opt.custom_minimum_size = Vector2(150, 0)
		var inh_sel := 0
		for ii in range(JOB_INHERIT_MODE_OPTIONS.size()):
			inh_opt.add_item(str(JOB_INHERIT_MODE_OPTIONS[ii]["label"]), int(JOB_INHERIT_MODE_OPTIONS[ii]["id"]))
			if int(JOB_INHERIT_MODE_OPTIONS[ii]["id"]) == entry.inherit_mode:
				inh_sel = ii
		inh_opt.selected = inh_sel
		inh_opt.item_selected.connect(func(sel: int) -> void:
			if _is_rebuilding:
				return
			entry.inherit_mode = inh_opt.get_item_id(sel)
			_mark_dirty()
		)
		row.add_child(inh_opt)

		var r_idx := i
		var del_btn := Button.new()
		del_btn.text = "削除"
		del_btn.pressed.connect(func() -> void:
			var arr: Array[JobMasteryLearnEntry] = []
			for k in range(j.learnable_masteries.size()):
				if k != r_idx and j.learnable_masteries[k] != null:
					arr.append(j.learnable_masteries[k])
			j.learnable_masteries = arr
			_mark_dirty()
			call_deferred("_rebuild_job_detail")
		)
		row.add_child(del_btn)
		_build_job_req_list_ui(cvb, "必要職業（他職業参照可）", entry, "required_jobs", Callable(self, "_rebuild_job_detail"))

	var add_ms_btn := Button.new()
	add_ms_btn.text = "+ 職業習得極意強化を追加"
	add_ms_btn.disabled = m_opts.is_empty()
	add_ms_btn.pressed.connect(func() -> void:
		var ne := JobMasteryLearnEntry.new()
		if not m_opts.is_empty():
			ne.mastery_id = str(m_opts[0]["id"])
		ne.learn_level = 1
		var arr: Array[JobMasteryLearnEntry] = []
		for ex in j.learnable_masteries:
			if ex != null:
				arr.append(ex)
		arr.append(ne)
		j.learnable_masteries = arr
		_mark_dirty()
		call_deferred("_rebuild_job_detail")
	)
	ms_vb.add_child(add_ms_btn)

	# 7) 他職業専用スキル継承
	var inh_grid := _create_section_grid(_job_detail_box, "他職業専用スキル継承（職業DB参照・複数選択可）", 3)
	_add_string_array_checkboxes(inh_grid, j, "inherit_exclusive_skill_job_ids", _get_job_checkbox_entries())

	# 8) スキル・極意強化習得レベル参照職業
	var ref_grid := _create_section_grid(_job_detail_box, "スキル・極意強化習得レベル参照職業（複数選択可・自職業Lvと合算）", 3)
	_add_string_array_checkboxes(ref_grid, j, "learn_level_ref_job_ids", _get_job_checkbox_entries())

	# 9) 転職条件・必要経験値
	var req_panel := PanelContainer.new()
	req_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_job_detail_box.add_child(req_panel)
	var req_vb := VBoxContainer.new()
	req_vb.add_theme_constant_override("separation", 6)
	req_panel.add_child(req_vb)
	_build_job_req_list_ui(req_vb, "■ 必要職業一覧（転職・解放条件）", j, "required_jobs", Callable(self, "_rebuild_job_detail"))

	var ally_grid := _create_section_grid(_job_detail_box, "転職可能味方（未選択時は全味方対象）", 3)
	_add_string_array_checkboxes(ally_grid, j, "allowed_ally_ids", _get_ally_checkbox_entries())

	var exp_grid := _create_section_grid(_job_detail_box, "職業必要経験値（職業ポイント制の必要ポイント数と共用）", 2)
	_add_int_field(exp_grid, "職業必要経験値基本", j, "base_job_exp", 0, 999999)
	_add_int_field(exp_grid, "職業必要経験値増加固定値", j, "job_exp_growth_flat", 0, 999999)

	_is_rebuilding = false


# ============================================================================
# 錬成装備システム：装備拡張UI & 錬成装備効果DB タブ
# ============================================================================

func _get_forged_effect_entries() -> Array:
	var out: Array = []
	if _forged_effect_db == null:
		return out
	for e_raw in _forged_effect_db.effects:
		var e := e_raw as ForgedEquipmentEffectData
		if e != null and not e.effect_id.is_empty():
			out.append({ "id": e.effect_id, "label": "%s (%s)" % [e.display_name, e.effect_id] })
	return out


func _get_skill_item_only_entries() -> Array:
	var out: Array = []
	if _skill_db == null:
		return out
	for s_raw in _skill_db.skills:
		var s := s_raw as SkillData
		if s != null and s.action_type == SkillData.ACTION_TYPE_ITEM and not s.skill_id.is_empty():
			out.append({ "id": s.skill_id, "name": s.display_name })
	return out


func _build_equipment_forged_section(parent: VBoxContainer, eq: EquipmentData) -> void:
	if parent == null or eq == null:
		return
	var fg_grid := _create_section_grid(parent, "錬成装備設定（ONでレベル・追加効果付きの個体管理装備になる）", 1)
	_add_bool_field(fg_grid, "錬成装備フラグ", eq, "is_forged_equipment", Callable(self, "_rebuild_equipment_detail"))
	if not eq.is_forged_equipment:
		return

	var price_growth_grid := _create_section_grid(parent, "価格レベル成長値（小数点2桁・0.01刻み / 売却価格は最低1以上保証）", 2)
	_add_float_field(price_growth_grid, "購入価格Lv成長値", eq, "forged_price_level_growth", -100000.0, 100000.0, 0.01)
	_add_float_field(price_growth_grid, "売却価格Lv成長値", eq, "forged_sell_price_level_growth", -100000.0, 100000.0, 0.01)

	var ep_growth_grid := _create_section_grid(parent, "EPレベル成長値（小数点2桁・0.01刻み）", 2)
	_add_float_field(ep_growth_grid, "EP Lv成長値", eq, "forged_ep_level_growth", -1000.0, 1000.0, 0.01)

	var lv_grid := _create_section_grid(parent, "装備レベル依存能力値（小数点2桁まで / Lvごとに加算）", 3)
	_add_float_field(lv_grid, "Lv依存最大HP", eq, "forged_level_max_hp", -100000.0, 100000.0, 0.01)
	_add_float_field(lv_grid, "Lv依存最大MP", eq, "forged_level_max_mp", -100000.0, 100000.0, 0.01)
	_add_float_field(lv_grid, "Lv依存攻撃力", eq, "forged_level_attack", -100000.0, 100000.0, 0.01)
	_add_float_field(lv_grid, "Lv依存防御力", eq, "forged_level_defense", -100000.0, 100000.0, 0.01)
	_add_float_field(lv_grid, "Lv依存魔法力", eq, "forged_level_magic_attack", -100000.0, 100000.0, 0.01)
	_add_float_field(lv_grid, "Lv依存抵抗力", eq, "forged_level_magic_defense", -100000.0, 100000.0, 0.01)
	_add_float_field(lv_grid, "Lv依存敏捷性", eq, "forged_level_agility", -100000.0, 100000.0, 0.01)
	_add_float_field(lv_grid, "Lv依存カスタム1", eq, "forged_level_custom_stat_1", -100000.0, 100000.0, 0.01)
	_add_float_field(lv_grid, "Lv依存カスタム2", eq, "forged_level_custom_stat_2", -100000.0, 100000.0, 0.01)
	_add_float_field(lv_grid, "Lv依存カスタム3", eq, "forged_level_custom_stat_3", -100000.0, 100000.0, 0.01)
	_add_float_field(lv_grid, "Lv依存カスタム4", eq, "forged_level_custom_stat_4", -100000.0, 100000.0, 0.01)
	_add_float_field(lv_grid, "Lv依存カスタム5", eq, "forged_level_custom_stat_5", -100000.0, 100000.0, 0.01)

	# 錬成装備追加効果リスト（最大6スロット）
	var aff_panel := PanelContainer.new()
	aff_panel.name = "EquipmentForgedAffixSlotsPanel"
	aff_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(aff_panel)
	var aff_vb := VBoxContainer.new()
	aff_vb.add_theme_constant_override("separation", 8)
	aff_panel.add_child(aff_vb)

	var aff_hdr := Label.new()
	aff_hdr.text = "■ 錬成装備追加効果リスト（最大6スロット / 効果DBまたはスキルDB[使用スキル・パッシブのみ]）"
	aff_hdr.add_theme_color_override("font_color", Color(0.55, 0.88, 1.0))
	_configure_wrapping_label(aff_hdr)
	aff_vb.add_child(aff_hdr)

	var eff_opts := _get_forged_effect_entries()
	var sk_opts := _get_skill_label_entries()

	for si in range(eq.forged_affix_slots.size()):
		var slot := eq.forged_affix_slots[si] as ForgedEquipmentAffixSlot
		if slot == null:
			continue
		var s_card := PanelContainer.new()
		s_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		aff_vb.add_child(s_card)
		var svb := VBoxContainer.new()
		svb.add_theme_constant_override("separation", 4)
		s_card.add_child(svb)

		var shb := HBoxContainer.new()
		shb.add_theme_constant_override("separation", 8)
		svb.add_child(shb)
		var sl_lbl := Label.new()
		sl_lbl.text = "スロット %d" % (si + 1)
		sl_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sl_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.65))
		shb.add_child(sl_lbl)

		var slot_idx := si
		var del_slot_btn := Button.new()
		del_slot_btn.text = "スロット削除"
		del_slot_btn.pressed.connect(func() -> void:
			var next_slots: Array[ForgedEquipmentAffixSlot] = []
			for k in range(eq.forged_affix_slots.size()):
				if k != slot_idx and eq.forged_affix_slots[k] != null:
					next_slots.append(eq.forged_affix_slots[k])
			eq.forged_affix_slots = next_slots
			_mark_dirty()
			call_deferred("_rebuild_equipment_detail")
		)
		shb.add_child(del_slot_btn)

		for ci in range(slot.candidates.size()):
			var cand := slot.candidates[ci] as ForgedEquipmentAffixCandidate
			if cand == null:
				continue
			var crow := HBoxContainer.new()
			crow.add_theme_constant_override("separation", 6)
			svb.add_child(crow)

			var kind_opt := OptionButton.new()
			kind_opt.custom_minimum_size = Vector2(140, 0)
			kind_opt.add_item("錬成効果DB", ForgedEquipmentEffectDatabase.FORGED_AFFIX_SOURCE_EFFECT)
			kind_opt.add_item("スキル/パッシブ", ForgedEquipmentEffectDatabase.FORGED_AFFIX_SOURCE_SKILL)
			kind_opt.selected = 1 if cand.source_kind == ForgedEquipmentEffectDatabase.FORGED_AFFIX_SOURCE_SKILL else 0
			kind_opt.item_selected.connect(func(sel: int) -> void:
				if _is_rebuilding:
					return
				cand.source_kind = kind_opt.get_item_id(sel)
				cand.source_id = ""
				_mark_dirty()
				call_deferred("_rebuild_equipment_detail")
			)
			crow.add_child(kind_opt)

			var target_opts := sk_opts if cand.source_kind == ForgedEquipmentEffectDatabase.FORGED_AFFIX_SOURCE_SKILL else eff_opts
			var val_opt := OptionButton.new()
			val_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_configure_wrapping_option_button(val_opt, true)
			val_opt.add_item("（未選択）", 0)
			var sel_i := 0
			for oi in range(target_opts.size()):
				val_opt.add_item(str(target_opts[oi]["label"]), oi + 1)
				if str(target_opts[oi]["id"]) == cand.source_id:
					sel_i = oi + 1
			val_opt.selected = sel_i
			val_opt.item_selected.connect(func(sel: int) -> void:
				if _is_rebuilding:
					return
				cand.source_id = "" if sel <= 0 else str(target_opts[sel - 1]["id"])
				_mark_dirty()
			)
			crow.add_child(val_opt)

			var pr_lbl := Label.new()
			pr_lbl.text = "優先度:"
			crow.add_child(pr_lbl)
			var pr_spin := SpinBox.new()
			pr_spin.min_value = 1
			pr_spin.max_value = 9999
			pr_spin.step = 1
			pr_spin.value = cand.priority
			pr_spin.value_changed.connect(func(v: float) -> void:
				if _is_rebuilding:
					return
				cand.priority = maxi(1, int(v))
				_mark_dirty()
			)
			crow.add_child(pr_spin)

			var c_idx := ci
			var del_c_btn := Button.new()
			del_c_btn.text = "削除"
			del_c_btn.pressed.connect(func() -> void:
				var next_c: Array[ForgedEquipmentAffixCandidate] = []
				for k in range(slot.candidates.size()):
					if k != c_idx and slot.candidates[k] != null:
						next_c.append(slot.candidates[k])
				slot.candidates = next_c
				_mark_dirty()
				call_deferred("_rebuild_equipment_detail")
			)
			crow.add_child(del_c_btn)

		var add_c_btn := Button.new()
		add_c_btn.text = "+ 効果候補を追加"
		add_c_btn.pressed.connect(func() -> void:
			var nc := ForgedEquipmentAffixCandidate.new()
			if not eff_opts.is_empty():
				nc.source_kind = ForgedEquipmentEffectDatabase.FORGED_AFFIX_SOURCE_EFFECT
				nc.source_id = str(eff_opts[0]["id"])
			elif not sk_opts.is_empty():
				nc.source_kind = ForgedEquipmentEffectDatabase.FORGED_AFFIX_SOURCE_SKILL
				nc.source_id = str(sk_opts[0]["id"])
			nc.priority = 1
			var arr: Array[ForgedEquipmentAffixCandidate] = []
			for ex in slot.candidates:
				if ex != null:
					arr.append(ex)
			arr.append(nc)
			slot.candidates = arr
			_mark_dirty()
			call_deferred("_rebuild_equipment_detail")
		)
		svb.add_child(add_c_btn)

	var add_slot_btn := Button.new()
	add_slot_btn.text = "+ 追加効果スロットを追加（最大6）"
	add_slot_btn.disabled = eq.forged_affix_slots.size() >= ForgedEquipmentInstance.MAX_AFFIX_SLOTS
	add_slot_btn.pressed.connect(func() -> void:
		if eq.forged_affix_slots.size() >= ForgedEquipmentInstance.MAX_AFFIX_SLOTS:
			return
		var ns := ForgedEquipmentAffixSlot.new()
		var arr: Array[ForgedEquipmentAffixSlot] = []
		for ex in eq.forged_affix_slots:
			if ex != null:
				arr.append(ex)
		arr.append(ns)
		eq.forged_affix_slots = arr
		_mark_dirty()
		call_deferred("_rebuild_equipment_detail")
	)
	aff_vb.add_child(add_slot_btn)

	var item_opts := _get_skill_item_only_entries()
	var rf_grid := _create_section_grid(parent, "再錬成・分解設定（スキルDBのアイテムのみ参照 / 個数 = 基本 + Lv乗算 × 装備Lv）", 3)
	_add_string_option_field_stacked(rf_grid, "追加効果再錬成必要アイテム", eq, "reforge_item_id", item_opts, "なし（消費なし）")
	_add_int_field(rf_grid, "再錬成必要個数基本", eq, "reforge_item_base_count", 0, 9999)
	_add_float_field(rf_grid, "再錬成必要個数Lv乗算", eq, "reforge_item_level_multiplier", 0.0, 100.0, 0.01)
	_add_string_option_field_stacked(rf_grid, "分解時獲得アイテム", eq, "salvage_item_id", item_opts, "なし（獲得なし）")
	_add_int_field(rf_grid, "分解時獲得個数基本", eq, "salvage_item_base_count", 0, 9999)
	_add_float_field(rf_grid, "分解時獲得個数Lv乗算", eq, "salvage_item_level_multiplier", 0.0, 100.0, 0.01)


func _build_forged_effect_tab() -> void:
	var parts := _create_split_tab("錬成装備効果DB", _on_add_forged_effect, _on_dup_forged_effect, _on_del_forged_effect)
	_forged_effect_list = parts["list"]
	_forged_effect_list.item_selected.connect(func(idx: int) -> void:
		_selected_forged_effect_idx = idx
		_rebuild_forged_effect_detail()
	)
	_attach_list_operations(parts, {
		"kind": "forged_effect",
		"get_array": func() -> Array: return _forged_effect_db.effects.duplicate() if _forged_effect_db != null else [],
		"set_array": func(arr: Array) -> void:
			if _forged_effect_db != null:
				var typed: Array[ForgedEquipmentEffectData] = []
				for x in arr:
					if x is ForgedEquipmentEffectData:
						typed.append(x as ForgedEquipmentEffectData)
				_forged_effect_db.effects = typed,
		"get_selected": func() -> int: return _selected_forged_effect_idx,
		"set_selected": func(idx: int) -> void: _selected_forged_effect_idx = idx,
		"create_new": func() -> Variant:
			var e := ForgedEquipmentEffectData.new()
			var n := (_forged_effect_db.effects.size() if _forged_effect_db != null else 0) + 1
			e.effect_id = "fg_eff_%d" % n
			e.display_name = "錬成効果 %d" % n
			e.stat_changes = StatModifierProfile.new()
			return e,
		"duplicate_item": func(src: Variant, is_cut: bool) -> Variant:
			var e := _clone_list_entry(src) as ForgedEquipmentEffectData
			if e != null and not is_cut and _forged_effect_db != null:
				var ids := PackedStringArray()
				for x: ForgedEquipmentEffectData in _forged_effect_db.effects:
					if x != null:
						ids.push_back(x.effect_id)
				e.effect_id = _make_unique_list_id(ids, e.effect_id)
				e.display_name = "%s (複製)" % e.display_name
			return e,
		"refresh": func() -> void:
			_refresh_forged_effect_list()
			_rebuild_forged_effect_detail(),
		"on_select_changed": func() -> void: _rebuild_forged_effect_detail(),
	})

	var detail_tabs := TabContainer.new()
	detail_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parts["right"].add_child(detail_tabs)

	_forged_effect_detail_box = _create_scroll_vbox(detail_tabs, "基本・Lv依存能力値")

	# 装備DB・スキルDBと同一構造で StatModifierProfileEditor を配置する「ステータス変化」タブ
	var prof_margin := MarginContainer.new()
	prof_margin.name = "ステータス変化"
	prof_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prof_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	prof_margin.add_theme_constant_override("margin_left", 10)
	prof_margin.add_theme_constant_override("margin_right", 10)
	prof_margin.add_theme_constant_override("margin_top", 10)
	prof_margin.add_theme_constant_override("margin_bottom", 10)
	detail_tabs.add_child(prof_margin)

	_forged_effect_profile_editor = StatModifierProfileEditor.new()
	_forged_effect_profile_editor.modified.connect(_mark_dirty)
	prof_margin.add_child(_forged_effect_profile_editor)

	_refresh_forged_effect_list()
	_rebuild_forged_effect_detail()


func _refresh_forged_effect_list() -> void:
	if _forged_effect_list == null:
		return
	_forged_effect_list.clear()
	if _forged_effect_db == null:
		return
	for i in range(_forged_effect_db.effects.size()):
		var e := _forged_effect_db.effects[i] as ForgedEquipmentEffectData
		if e != null:
			var aff := (" [%s]" % e.name_affix) if not e.name_affix.is_empty() else ""
			_forged_effect_list.add_item("[%s] %s%s" % [e.effect_id, e.display_name, aff])
	if _forged_effect_db.effects.is_empty():
		_selected_forged_effect_idx = -1
	else:
		_selected_forged_effect_idx = clampi(_selected_forged_effect_idx, 0, _forged_effect_db.effects.size() - 1)
		_forged_effect_list.select(_selected_forged_effect_idx)


func _on_add_forged_effect() -> void:
	if _forged_effect_db == null:
		return
	var e := ForgedEquipmentEffectData.new()
	var n := _forged_effect_db.effects.size() + 1
	var ids := PackedStringArray()
	for x: ForgedEquipmentEffectData in _forged_effect_db.effects:
		if x != null:
			ids.push_back(x.effect_id)
	e.effect_id = _make_unique_new_id(ids, "fg_eff_", n)
	e.display_name = "錬成効果 %d" % n
	e.stat_changes = StatModifierProfile.new()
	var arr: Array[ForgedEquipmentEffectData] = []
	for ex in _forged_effect_db.effects:
		if ex != null:
			arr.append(ex)
	arr.append(e)
	_forged_effect_db.effects = arr
	_selected_forged_effect_idx = arr.size() - 1
	_mark_dirty()
	_refresh_forged_effect_list()
	_rebuild_forged_effect_detail()


func _on_dup_forged_effect() -> void:
	if _forged_effect_db == null or _selected_forged_effect_idx < 0 or _selected_forged_effect_idx >= _forged_effect_db.effects.size():
		return
	var src := _forged_effect_db.effects[_selected_forged_effect_idx] as ForgedEquipmentEffectData
	if src == null:
		return
	var copy := src.duplicate(true) as ForgedEquipmentEffectData
	var ids := PackedStringArray()
	for x: ForgedEquipmentEffectData in _forged_effect_db.effects:
		if x != null:
			ids.push_back(x.effect_id)
	copy.effect_id = _make_unique_list_id(ids, src.effect_id)
	copy.display_name = "%s (複製)" % src.display_name
	var arr: Array[ForgedEquipmentEffectData] = []
	for ex in _forged_effect_db.effects:
		if ex != null:
			arr.append(ex)
	arr.insert(_selected_forged_effect_idx + 1, copy)
	_forged_effect_db.effects = arr
	_selected_forged_effect_idx += 1
	_mark_dirty()
	_refresh_forged_effect_list()
	_rebuild_forged_effect_detail()


func _on_del_forged_effect() -> void:
	if _forged_effect_db == null or _selected_forged_effect_idx < 0 or _selected_forged_effect_idx >= _forged_effect_db.effects.size():
		return
	var arr: Array[ForgedEquipmentEffectData] = []
	for i in range(_forged_effect_db.effects.size()):
		if i != _selected_forged_effect_idx and _forged_effect_db.effects[i] != null:
			arr.append(_forged_effect_db.effects[i])
	_forged_effect_db.effects = arr
	_selected_forged_effect_idx = mini(_selected_forged_effect_idx, arr.size() - 1)
	_mark_dirty()
	_refresh_forged_effect_list()
	_rebuild_forged_effect_detail()


func _rebuild_forged_effect_detail() -> void:
	if _forged_effect_detail_box == null:
		return
	_is_rebuilding = true
	_clear_children(_forged_effect_detail_box)
	if _forged_effect_db == null or _selected_forged_effect_idx < 0 or _selected_forged_effect_idx >= _forged_effect_db.effects.size():
		var hint := Label.new()
		hint.text = "左の一覧から錬成装備効果を選択するか、「+ 追加」で作成してください。"
		_forged_effect_detail_box.add_child(hint)
		if _forged_effect_profile_editor != null:
			_forged_effect_profile_editor.bind_profile(null, _element_db, _status_db, true, _equipment_slot_db, _skill_db)
		_is_rebuilding = false
		return

	var e := _forged_effect_db.effects[_selected_forged_effect_idx] as ForgedEquipmentEffectData
	if e == null:
		_is_rebuilding = false
		return
	if e.stat_changes == null:
		e.stat_changes = StatModifierProfile.new()

	var basic_grid := _create_section_grid(_forged_effect_detail_box, "錬成装備効果 基本情報 (forged_equipment_effect_database.tres)", 3)
	_add_text_field(basic_grid, "効果ID", e, "effect_id", _refresh_forged_effect_list)
	_add_text_field(basic_grid, "表示名", e, "display_name", _refresh_forged_effect_list)
	_add_text_field(basic_grid, "装備名付与名詞", e, "name_affix", _refresh_forged_effect_list, "例: 剛力の / 名匠の")
	var fe_desc_grid := _create_section_grid(_forged_effect_detail_box, "詳細説明文・追加効果説明文", 1)
	_add_multiline_text_field_stacked(fe_desc_grid, "詳細説明文追加効果説明文", e, "detail_description", "装備詳細画面に表示する追加効果説明")

	var lv_grid := _create_section_grid(_forged_effect_detail_box, "装備レベル依存能力値（小数点2桁まで / Lvごとに加算）", 3)
	_add_float_field(lv_grid, "Lv依存最大HP", e, "level_max_hp", -100000.0, 100000.0, 0.01)
	_add_float_field(lv_grid, "Lv依存最大MP", e, "level_max_mp", -100000.0, 100000.0, 0.01)
	_add_float_field(lv_grid, "Lv依存攻撃力", e, "level_attack", -100000.0, 100000.0, 0.01)
	_add_float_field(lv_grid, "Lv依存防御力", e, "level_defense", -100000.0, 100000.0, 0.01)
	_add_float_field(lv_grid, "Lv依存魔法力", e, "level_magic_attack", -100000.0, 100000.0, 0.01)
	_add_float_field(lv_grid, "Lv依存抵抗力", e, "level_magic_defense", -100000.0, 100000.0, 0.01)
	_add_float_field(lv_grid, "Lv依存敏捷性", e, "level_agility", -100000.0, 100000.0, 0.01)
	_add_float_field(lv_grid, "Lv依存カスタム1", e, "level_custom_stat_1", -100000.0, 100000.0, 0.01)
	_add_float_field(lv_grid, "Lv依存カスタム2", e, "level_custom_stat_2", -100000.0, 100000.0, 0.01)
	_add_float_field(lv_grid, "Lv依存カスタム3", e, "level_custom_stat_3", -100000.0, 100000.0, 0.01)
	_add_float_field(lv_grid, "Lv依存カスタム4", e, "level_custom_stat_4", -100000.0, 100000.0, 0.01)
	_add_float_field(lv_grid, "Lv依存カスタム5", e, "level_custom_stat_5", -100000.0, 100000.0, 0.01)

	if _forged_effect_profile_editor != null:
		_forged_effect_profile_editor.bind_profile(e.stat_changes, _element_db, _status_db, true, _equipment_slot_db, _skill_db, _se_db)
	_is_rebuilding = false
