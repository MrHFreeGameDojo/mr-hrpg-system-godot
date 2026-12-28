extends RefCounted
class_name MapEventCommand

## マップイベントコマンドの定義・生成・評価・要約表示を担うユーティリティクラス。
## 全20種のイベントコマンドを Dictionary ベースで扱い、.tres リソースへの保存・ネスト分岐に完全対応する。

const TYPE_SHOW_TEXT := "show_text"
const TYPE_SHOW_CHOICES := "show_choices"
const TYPE_SCROLL_TEXT := "scroll_text"
const TYPE_BATTLE := "battle"
const TYPE_SHOP := "shop"
const TYPE_OPEN_MENU := "open_menu"
const TYPE_CHANGE_MENU_ACCESS := "change_menu_access"
const TYPE_CHANGE_SAVE_ACCESS := "change_save_access"
const TYPE_CHANGE_ENCOUNTER_ACCESS := "change_encounter_access"
const TYPE_EXECUTE_TELEPORT := "execute_teleport"
const TYPE_SET_ESCAPE_LOCATION := "set_escape_location"
const TYPE_CHANGE_ESCAPE_ACCESS := "change_escape_access"
const TYPE_CHANGE_TELEPORT_ACCESS := "change_teleport_access"
const TYPE_EXECUTE_ENEMY_ENCYCLOPEDIA := "execute_enemy_encyclopedia"
const TYPE_REGISTER_ENEMY_ENCYCLOPEDIA := "register_enemy_encyclopedia"
const TYPE_EXECUTE_ITEM_ENCYCLOPEDIA := "execute_item_encyclopedia"
const TYPE_REGISTER_ITEM_ENCYCLOPEDIA := "register_item_encyclopedia"
const TYPE_RETURN_TO_TITLE := "return_to_title"
const TYPE_FULL_RECOVER := "full_recover"
const TYPE_CHANGE_HP := "change_hp"
const TYPE_CHANGE_MP := "change_mp"
const TYPE_CHANGE_TP := "change_tp"
const TYPE_CHANGE_STATUS := "change_status"
const TYPE_CHANGE_LEVEL := "change_level"
const TYPE_CHANGE_EXP := "change_exp"
const TYPE_CHANGE_ITEM := "change_item"
const TYPE_CHANGE_EQUIPMENT := "change_equipment"
const TYPE_CHANGE_SKILL := "change_skill"
const TYPE_CHANGE_PARTY := "change_party"
const TYPE_SET_FLAG := "set_flag"
const TYPE_SET_INT_VAR := "set_int_var"
const TYPE_SET_FLOAT_VAR := "set_float_var"
const TYPE_SET_STRING_VAR := "set_string_var"
const TYPE_SET_SELF_FLAG := "set_self_flag"
const TYPE_SET_SELF_INT_VAR := "set_self_int_var"
const TYPE_CONDITIONAL_BRANCH := "conditional_branch"
const TYPE_TRANSFER_PLAYER := "transfer_player"
const TYPE_STAFF_ROLL := "staff_roll"
const TYPE_GAME_OVER := "game_over"
const TYPE_PLAY_BGM := "play_bgm"
const TYPE_PLAY_BGS := "play_bgs"
const TYPE_PLAY_ME := "play_me"
const TYPE_PLAY_SE := "play_se"
const TYPE_CHANGE_BATTLE_BGM := "change_battle_bgm"
const TYPE_CHANGE_VICTORY_ME := "change_victory_me"
const TYPE_CHANGE_VICTORY_BGM := "change_victory_bgm"
const TYPE_SET_ALLY_LEVEL_CAP := "set_ally_level_cap"
const TYPE_SET_ENEMY_LEVEL_CAP := "set_enemy_level_cap"
const TYPE_SELECT_DIFFICULTY := "select_difficulty"
const TYPE_CHANGE_DIFFICULTY := "change_difficulty"
const TYPE_CHANGE_BATTLE_BACKGROUND := "change_battle_background"
const TYPE_CALL_COMMON_EVENT := "call_common_event"
const TYPE_NAME_INPUT := "name_input"
const TYPE_SET_JOB_UNLOCK_FLAG := "set_job_unlock_flag"
const TYPE_CHANGE_JOB := "change_job"
const TYPE_CHANGE_JOB_LEVEL := "change_job_level"
const TYPE_LOCK_JOB_TAG := "lock_job_tag"
const TYPE_GRANT_FORGED_EQUIP := "grant_forged_equip"
const TYPE_FORGED_RECYCLE := "forged_recycle"
const TYPE_FORGED_REFORGE := "forged_reforge"
const TYPE_FORGED_SALVAGE := "forged_salvage"
const TYPE_NG_PLUS_RESET := "ng_plus_reset"
const TYPE_NG_PLUS_ITEM_CARRYOVER := "ng_plus_item_carryover"
const TYPE_COMMENT := "comment"
const TYPE_CHANGE_FORMATION_ACCESS := "change_formation_access"
const TYPE_CHANGE_MAP_NAME_DISPLAY := "change_map_name_display"
const TYPE_CHANGE_TRANSPARENCY := "change_transparency"
const TYPE_CHANGE_FOLLOWERS := "change_followers"
const TYPE_ERASE_EVENT := "erase_event"
const TYPE_OPEN_SAVE := "open_save"
const TYPE_CHANGE_GOLD := "change_gold"
const TYPE_CHANGE_NAME := "change_name"
const TYPE_CHANGE_TITLE := "change_title"
const TYPE_CHANGE_STAT := "change_stat"
const TYPE_CHANGE_EQUIP := "change_equip"
const TYPE_WAIT := "wait"
const TYPE_STOP_SE := "stop_se"
const TYPE_FADEOUT_BGM := "fadeout_bgm"
const TYPE_FADEOUT_BGS := "fadeout_bgs"
const TYPE_SAVE_BGM := "save_bgm"
const TYPE_REPLAY_BGM := "replay_bgm"
const TYPE_CONTROL_TIMER := "control_timer"
const TYPE_BATTLE_CHANGE_HP := "battle_change_hp"
const TYPE_BATTLE_CHANGE_MP := "battle_change_mp"
const TYPE_BATTLE_CHANGE_TP := "battle_change_tp"
const TYPE_BATTLE_CHANGE_STATUS := "battle_change_status"
const TYPE_BATTLE_CHANGE_FIELD := "battle_change_field"
const TYPE_BATTLE_FULL_RECOVER := "battle_full_recover"
const TYPE_BATTLE_ABORT := "battle_abort"
const TYPE_BATTLE_ENEMY_APPEAR := "battle_enemy_appear"
const TYPE_BATTLE_ENEMY_TRANSFORM := "battle_enemy_transform"
const TYPE_BATTLE_FORCE_ACTION := "battle_force_action"

const TRANSFORM_HP_MP_MODE_OPTIONS: Array[Dictionary] = [
	{ "id": "0", "label": "現在値そのまま引き継ぐ" },
	{ "id": "1", "label": "HP・MPを全回復" },
	{ "id": "2", "label": "HP・MP割合を引き継ぐ" },
]

const FORCE_ACTION_TARGET_MODE_OPTIONS: Array[Dictionary] = [
	{ "id": "last_target", "label": "ラストターゲット" },
	{ "id": "random", "label": "ランダム" },
	{ "id": "index", "label": "個別指定 (1〜10)" },
]

const BATTLE_TARGET_SCOPE_OPTIONS: Array[Dictionary] = [
	{ "id": "all_allies", "label": "味方全員" },
	{ "id": "all_enemies", "label": "敵全員" },
	{ "id": "all_battlers", "label": "味方・敵全員" },
	{ "id": "ally_index", "label": "味方単体 (1〜10)" },
	{ "id": "enemy_index", "label": "敵単体 (1〜10)" },
]

const BATTLE_ABORT_RESULT_OPTIONS: Array[Dictionary] = [
	{ "id": "abort", "label": "中断（勝敗なし）" },
	{ "id": "win", "label": "勝利" },
	{ "id": "lose", "label": "敗北" },
	{ "id": "draw", "label": "引き分け" },
]

const CHANGE_STAT_OPTIONS: Array[Dictionary] = [
	{ "id": "max_hp", "label": "最大HP" },
	{ "id": "max_mp", "label": "最大MP" },
	{ "id": "attack", "label": "攻撃力" },
	{ "id": "defense", "label": "防御力" },
	{ "id": "magic_attack", "label": "魔法力" },
	{ "id": "magic_defense", "label": "抵抗力" },
	{ "id": "agility", "label": "素早さ" },
	{ "id": "custom_1", "label": "カスタム1" },
	{ "id": "custom_2", "label": "カスタム2" },
	{ "id": "custom_3", "label": "カスタム3" },
	{ "id": "custom_4", "label": "カスタム4" },
	{ "id": "custom_5", "label": "カスタム5" },
]

const TEXT_POSITION_OPTIONS: Array[Dictionary] = [
	{ "id": 0, "label": "下" },
	{ "id": 1, "label": "中" },
	{ "id": 2, "label": "上" },
	{ "id": 3, "label": "全画面（ノベルゲーム風）" },
]

const TEXT_WINDOW_STYLE_OPTIONS: Array[Dictionary] = [
	{ "id": 0, "label": "デフォルト" },
	{ "id": 1, "label": "透明" },
]

const TRANSFER_DIRECTION_OPTIONS: Array[Dictionary] = [
	{ "id": -1, "label": "そのまま（維持）" },
	{ "id": 0, "label": "下" },
	{ "id": 1, "label": "左" },
	{ "id": 2, "label": "右" },
	{ "id": 3, "label": "上" },
]

const TRANSFER_FADE_OPTIONS: Array[Dictionary] = [
	{ "id": 0, "label": "1. 黒フェード（暗転→移動→明転）" },
	{ "id": 1, "label": "2. 白フェード（白転→移動→明転）" },
	{ "id": 2, "label": "3. フェード切り替え（クロスフェード）" },
	{ "id": 3, "label": "4. 瞬間切り替え（演出なし）" },
]

const STAFF_ROLL_SKIP_OPTIONS: Array[Dictionary] = [
	{ "id": 0, "label": "スキップ禁止" },
	{ "id": 1, "label": "早送り（決定/クリック長押し）" },
	{ "id": 2, "label": "ゆっくり消えてスキップ" },
]

const STAFF_ROLL_AFTER_OPTIONS: Array[Dictionary] = [
	{ "id": 0, "label": "終了後続行（通常イベントへ戻る）" },
	{ "id": 1, "label": "終了後ゲーム側タイトルへ" },
]

const ACCESS_PERMISSION_OPTIONS: Array[Dictionary] = [
	{ "id": "deny", "label": "禁止" },
	{ "id": "allow", "label": "許可（デフォルト）" },
]

const ESCAPE_PERMISSION_OPTIONS: Array[Dictionary] = [
	{ "id": 0, "label": "禁止（デフォルト）" },
	{ "id": 1, "label": "許可（テレポート禁止）" },
	{ "id": 2, "label": "許可" },
]

const COMMAND_TYPE_LIST: Array[Dictionary] = [
	{ "type": TYPE_SHOW_TEXT, "label": "文章の表示" },
	{ "type": TYPE_SHOW_CHOICES, "label": "選択肢" },
	{ "type": TYPE_SCROLL_TEXT, "label": "文章のスクロール表示" },
	{ "type": TYPE_SET_FLAG, "label": "フラグの操作 (ON/OFF)" },
	{ "type": TYPE_SET_INT_VAR, "label": "通常変数の操作 (整数)" },
	{ "type": TYPE_SET_FLOAT_VAR, "label": "小数点変数の操作 (小数)" },
	{ "type": TYPE_SET_STRING_VAR, "label": "文字列変数の操作" },
	{ "type": TYPE_SET_SELF_FLAG, "label": "セルフフラグの操作 (1〜5)" },
	{ "type": TYPE_SET_SELF_INT_VAR, "label": "セルフ通常変数の操作 (1〜5)" },
	{ "type": TYPE_CONDITIONAL_BRANCH, "label": "条件分岐" },
	{ "type": TYPE_CALL_COMMON_EVENT, "label": "コモンイベント" },
	{ "type": TYPE_CHANGE_ITEM, "label": "アイテムの増減" },
	{ "type": TYPE_CHANGE_EQUIPMENT, "label": "装備の増減" },
	{ "type": TYPE_GRANT_FORGED_EQUIP, "label": "錬成装備入手" },
	{ "type": TYPE_REGISTER_ENEMY_ENCYCLOPEDIA, "label": "エネミー図鑑の登録" },
	{ "type": TYPE_REGISTER_ITEM_ENCYCLOPEDIA, "label": "アイテム図鑑の登録" },
	{ "type": TYPE_CHANGE_PARTY, "label": "パーティメンバーの増減" },
	{ "type": TYPE_SET_ALLY_LEVEL_CAP, "label": "味方レベル上限設定" },
	{ "type": TYPE_SET_ENEMY_LEVEL_CAP, "label": "敵レベル上限設定" },
	{ "type": TYPE_CHANGE_HP, "label": "HPの操作" },
	{ "type": TYPE_CHANGE_MP, "label": "MPの操作" },
	{ "type": TYPE_CHANGE_TP, "label": "TPの操作" },
	{ "type": TYPE_CHANGE_STATUS, "label": "状態異常の操作" },
	{ "type": TYPE_FULL_RECOVER, "label": "全回復 (HP/MP/TP/状態異常)" },
	{ "type": TYPE_CHANGE_EXP, "label": "経験値の増減" },
	{ "type": TYPE_CHANGE_LEVEL, "label": "レベルの増減" },
	{ "type": TYPE_CHANGE_SKILL, "label": "スキルの増減" },
	{ "type": TYPE_SET_JOB_UNLOCK_FLAG, "label": "職業転職許可フラグ操作" },
	{ "type": TYPE_CHANGE_JOB, "label": "職業の変更" },
	{ "type": TYPE_CHANGE_JOB_LEVEL, "label": "職業レベルの操作" },
	{ "type": TYPE_LOCK_JOB_TAG, "label": "職業タグのロック" },
	{ "type": TYPE_TRANSFER_PLAYER, "label": "場所移動" },
	{ "type": TYPE_PLAY_BGM, "label": "BGMの再生" },
	{ "type": TYPE_PLAY_BGS, "label": "BGSの再生" },
	{ "type": TYPE_PLAY_ME, "label": "MEの再生" },
	{ "type": TYPE_PLAY_SE, "label": "SEの再生" },
	{ "type": TYPE_BATTLE, "label": "バトルの実行" },
	{ "type": TYPE_SHOP, "label": "ショップの実行" },
	{ "type": TYPE_NAME_INPUT, "label": "名前入力の実行" },
	{ "type": TYPE_SELECT_DIFFICULTY, "label": "難易度選択の実行" },
	{ "type": TYPE_OPEN_MENU, "label": "メニューの呼び出し" },
	{ "type": TYPE_EXECUTE_TELEPORT, "label": "テレポートの実行" },
	{ "type": TYPE_EXECUTE_ENEMY_ENCYCLOPEDIA, "label": "エネミー図鑑の実行" },
	{ "type": TYPE_EXECUTE_ITEM_ENCYCLOPEDIA, "label": "アイテム図鑑の実行" },
	{ "type": TYPE_FORGED_RECYCLE, "label": "錬成装備リサイクルの実行" },
	{ "type": TYPE_FORGED_REFORGE, "label": "錬成装備再錬成の実行" },
	{ "type": TYPE_FORGED_SALVAGE, "label": "錬成装備分解の実行" },
	{ "type": TYPE_STAFF_ROLL, "label": "スタッフロール" },
	{ "type": TYPE_NG_PLUS_RESET, "label": "周回時データ初期化" },
	{ "type": TYPE_NG_PLUS_ITEM_CARRYOVER, "label": "周回時アイテム引き継ぎ" },
	{ "type": TYPE_GAME_OVER, "label": "ゲームオーバー" },
	{ "type": TYPE_RETURN_TO_TITLE, "label": "タイトルへ" },
	{ "type": TYPE_CHANGE_BATTLE_BGM, "label": "戦闘BGMの変更" },
	{ "type": TYPE_CHANGE_VICTORY_ME, "label": "勝利MEの変更" },
	{ "type": TYPE_CHANGE_VICTORY_BGM, "label": "勝利BGMの変更" },
	{ "type": TYPE_CHANGE_SAVE_ACCESS, "label": "セーブの許可" },
	{ "type": TYPE_CHANGE_MENU_ACCESS, "label": "メニューの許可" },
	{ "type": TYPE_CHANGE_TELEPORT_ACCESS, "label": "テレポートの許可" },
	{ "type": TYPE_CHANGE_ESCAPE_ACCESS, "label": "エスケープの許可" },
	{ "type": TYPE_SET_ESCAPE_LOCATION, "label": "エスケープ位置の設定" },
	{ "type": TYPE_CHANGE_ENCOUNTER_ACCESS, "label": "エンカウントの許可" },
	{ "type": TYPE_CHANGE_DIFFICULTY, "label": "難易度の変更" },
	{ "type": TYPE_CHANGE_BATTLE_BACKGROUND, "label": "戦闘背景の変更" },
	{ "type": TYPE_COMMENT, "label": "コメント文" },
	{ "type": TYPE_CHANGE_FORMATION_ACCESS, "label": "並び替えの許可" },
	{ "type": TYPE_CHANGE_MAP_NAME_DISPLAY, "label": "マップ名表示の変更" },
	{ "type": TYPE_CHANGE_TRANSPARENCY, "label": "透明状態の変更" },
	{ "type": TYPE_CHANGE_FOLLOWERS, "label": "隊列歩行の変更" },
	{ "type": TYPE_ERASE_EVENT, "label": "イベントの一時消去" },
	{ "type": TYPE_OPEN_SAVE, "label": "セーブ画面の呼び出し" },
	{ "type": TYPE_CHANGE_GOLD, "label": "所持金の増減" },
	{ "type": TYPE_CHANGE_NAME, "label": "名前の変更" },
	{ "type": TYPE_CHANGE_TITLE, "label": "肩書きの変更" },
	{ "type": TYPE_CHANGE_STAT, "label": "能力値の増減" },
	{ "type": TYPE_CHANGE_EQUIP, "label": "装備の変更" },
	{ "type": TYPE_WAIT, "label": "ウェイト" },
	{ "type": TYPE_STOP_SE, "label": "SEの停止" },
	{ "type": TYPE_FADEOUT_BGM, "label": "BGMのフェードアウト" },
	{ "type": TYPE_FADEOUT_BGS, "label": "BGSのフェードアウト" },
	{ "type": TYPE_SAVE_BGM, "label": "BGMの保存" },
	{ "type": TYPE_REPLAY_BGM, "label": "BGMの再開" },
	{ "type": TYPE_CONTROL_TIMER, "label": "タイマーの操作" },
	{ "type": TYPE_BATTLE_CHANGE_HP, "label": "バトラーのHP増減" },
	{ "type": TYPE_BATTLE_CHANGE_MP, "label": "バトラーのMP増減" },
	{ "type": TYPE_BATTLE_CHANGE_TP, "label": "バトラーのTP増減" },
	{ "type": TYPE_BATTLE_CHANGE_STATUS, "label": "バトラーの状態異常の操作" },
	{ "type": TYPE_BATTLE_CHANGE_FIELD, "label": "戦闘フィールドの操作" },
	{ "type": TYPE_BATTLE_FULL_RECOVER, "label": "バトラーの全回復" },
	{ "type": TYPE_BATTLE_ABORT, "label": "バトルの中断" },
	{ "type": TYPE_BATTLE_ENEMY_APPEAR, "label": "バトラーの出現" },
	{ "type": TYPE_BATTLE_ENEMY_TRANSFORM, "label": "バトラーの変身" },
	{ "type": TYPE_BATTLE_FORCE_ACTION, "label": "戦闘行動の強制" },
]

const SELF_SLOT_OPTIONS: Array[Dictionary] = [
	{ "id": "1", "label": "スロット 1" },
	{ "id": "2", "label": "スロット 2" },
	{ "id": "3", "label": "スロット 3" },
	{ "id": "4", "label": "スロット 4" },
	{ "id": "5", "label": "スロット 5" },
]

const COMPARE_OPS: Array[Dictionary] = [
	{ "id": "==", "label": "等しい (==)" },
	{ "id": "!=", "label": "等しくない (!=)" },
	{ "id": ">=", "label": "以上 (>=)" },
	{ "id": "<=", "label": "以下 (<=)" },
	{ "id": ">", "label": "より大きい (>)" },
	{ "id": "<", "label": "より小さい (<)" },
]

const STRING_COMPARE_OPS: Array[Dictionary] = [
	{ "id": "==", "label": "完全一致 (==)" },
	{ "id": "!=", "label": "不一致 (!=)" },
	{ "id": "contains", "label": "含む (contains)" },
	{ "id": "starts_with", "label": "前方一致 (starts_with)" },
	{ "id": "ends_with", "label": "後方一致 (ends_with)" },
]

const ACTOR_STAT_OPTIONS: Array[Dictionary] = [
	{ "id": "level", "label": "レベル" },
	{ "id": "experience", "label": "経験値" },
	{ "id": "current_hp", "label": "現在HP" },
	{ "id": "current_mp", "label": "現在MP" },
	{ "id": "current_tp", "label": "現在TP" },
	{ "id": "max_hp", "label": "最大HP" },
	{ "id": "max_mp", "label": "最大MP" },
	{ "id": "max_tp", "label": "最大TP" },
	{ "id": "attack", "label": "攻撃力" },
	{ "id": "defense", "label": "防御力" },
	{ "id": "magic_attack", "label": "魔法力" },
	{ "id": "magic_defense", "label": "抵抗力" },
	{ "id": "agility", "label": "素早さ" },
	{ "id": "custom_1", "label": "カスタム1" },
	{ "id": "custom_2", "label": "カスタム2" },
	{ "id": "custom_3", "label": "カスタム3" },
	{ "id": "custom_4", "label": "カスタム4" },
	{ "id": "custom_5", "label": "カスタム5" },
]

const CONDITION_TYPES: Array[Dictionary] = [
	{ "id": "flag", "label": "フラグ (ON/OFF)" },
	{ "id": "int_var", "label": "通常変数 (整数)" },
	{ "id": "float_var", "label": "小数点変数 (小数)" },
	{ "id": "string_var", "label": "文字列変数" },
	{ "id": "self_flag", "label": "セルフフラグ (1〜5)" },
	{ "id": "self_int_var", "label": "セルフ通常変数 (1〜5)" },
	{ "id": "item_count", "label": "アイテム/装備の所持個数" },
	{ "id": "gold", "label": "現在の所持金" },
	{ "id": "actor_stat", "label": "対象主人公の能力値" },
]


const TEXT_FACE_SOURCE_ACTOR := "actor"
const TEXT_FACE_SOURCE_FACE_DB := "face_db"
const TEXT_FACE_SOURCE_CHARACHIP := "charachip"

const TEXT_FACE_SOURCE_OPTIONS: Array = [
	{ "id": TEXT_FACE_SOURCE_ACTOR, "label": "顔画像対象味方（バトラー（味方））" },
	{ "id": TEXT_FACE_SOURCE_FACE_DB, "label": "顔画像直接表示（顔画像設定DB）" },
	{ "id": TEXT_FACE_SOURCE_CHARACHIP, "label": "歩行画像直接表示（graphics/charachip）" },
]

static func create_default(cmd_type: String) -> Dictionary:
	match cmd_type:
		TYPE_SHOW_TEXT:
			return {
				"type": TYPE_SHOW_TEXT,
				"speaker": "",
				"face_source_type": TEXT_FACE_SOURCE_ACTOR, # "actor" | "face_db" | "charachip"
				"face_actor_id": "",       # 味方バトラーID（未指定時は顔画像非表示）
				"face_graphic_id": "",     # 顔画像設定DBのID（未指定時は顔画像非表示）
				"face_charachip_path": "", # graphics/charachip のパス（未指定時は顔画像非表示）
				"text": "こんにちは！",
				"position": 0,     # 0:下, 1:中, 2:上, 3:全画面
				"window_style": 0, # 0:デフォルト, 1:透明
			}
		TYPE_TRANSFER_PLAYER:
			return {
				"type": TYPE_TRANSFER_PLAYER,
				"map_id": "",      # 空 = 同一マップ内移動
				"target_x": 4,
				"target_y": 7,
				"direction": -1,   # -1:そのまま, 0:下, 1:左, 2:右, 3:上
				"fade_type": 0,    # 0:黒フェード, 1:白フェード, 2:クロスフェード, 3:瞬間
			}
		TYPE_STAFF_ROLL:
			return {
				"type": TYPE_STAFF_ROLL,
				"staff_roll_id": "staff_roll_true",
				"bgm_id": "",             # 空=維持, "__none__"=停止, その他=BGM ID
				"speed": 52.0,
				"skip_mode": 1,           # 0:禁止, 1:早送り, 2:ゆっくり消えてスキップ
				"fast_forward_rate": 2.5, # 早送り倍率（小数点）
				"after_action": 0,        # 0:終了後続行, 1:終了後ゲーム側タイトルへ
				"post_commands": [],      # 終了後〜タイトル遷移前に挿入実行するイベントコマンド列
			}
		TYPE_PLAY_BGM:
			return {
				"type": TYPE_PLAY_BGM,
				"audio_id": "",
			}
		TYPE_PLAY_BGS:
			return {
				"type": TYPE_PLAY_BGS,
				"audio_id": "",
			}
		TYPE_PLAY_ME:
			return {
				"type": TYPE_PLAY_ME,
				"audio_id": "",
			}
		TYPE_PLAY_SE:
			return {
				"type": TYPE_PLAY_SE,
				"audio_id": "",
			}
		TYPE_CHANGE_BATTLE_BGM:
			return {
				"type": TYPE_CHANGE_BATTLE_BGM,
				"audio_id": "",
			}
		TYPE_CHANGE_VICTORY_ME:
			return {
				"type": TYPE_CHANGE_VICTORY_ME,
				"audio_id": "",
			}
		TYPE_CHANGE_VICTORY_BGM:
			return {
				"type": TYPE_CHANGE_VICTORY_BGM,
				"audio_id": "",
			}
		TYPE_SET_ALLY_LEVEL_CAP:
			return {
				"type": TYPE_SET_ALLY_LEVEL_CAP,
				"level_cap": 0, # 0=上限なし, 1..999
			}
		TYPE_SET_ENEMY_LEVEL_CAP:
			return {
				"type": TYPE_SET_ENEMY_LEVEL_CAP,
				"level_cap": 0, # 0=上限なし, 1..999
			}
		TYPE_SELECT_DIFFICULTY:
			return {
				"type": TYPE_SELECT_DIFFICULTY,
				"prompt": "戦闘難易度を選択してください",
				"allow_cancel": true,
			}
		TYPE_CHANGE_DIFFICULTY:
			return {
				"type": TYPE_CHANGE_DIFFICULTY,
				"difficulty_id": "",
			}
		TYPE_CHANGE_BATTLE_BACKGROUND:
			return {
				"type": TYPE_CHANGE_BATTLE_BACKGROUND,
				"battle_background_id": "", # ""=上書き解除(マップ設定へ戻す), "__none__"=なし, その他=戦闘背景DB ID
			}
		TYPE_CALL_COMMON_EVENT:
			return {
				"type": TYPE_CALL_COMMON_EVENT,
				"common_event_id": "",
			}
		TYPE_NAME_INPUT:
			return {
				"type": TYPE_NAME_INPUT,
				"actor_id": "",
				"max_length": 8,
				"use_initial_name": true,
				"allow_cancel": true,
			}
		TYPE_SET_JOB_UNLOCK_FLAG:
			return {
				"type": TYPE_SET_JOB_UNLOCK_FLAG,
				"job_id": "",
				"enabled": true,
			}
		TYPE_CHANGE_JOB:
			return {
				"type": TYPE_CHANGE_JOB,
				"actor_id": "",
				"job_ids": [],
			}
		TYPE_CHANGE_JOB_LEVEL:
			return {
				"type": TYPE_CHANGE_JOB_LEVEL,
				"actor_id": "",
				"job_ids": [],
				"target_level": 1,
				"operation": "set", # "set"=代入 | "raise"=引き上げ
			}
		TYPE_LOCK_JOB_TAG:
			return {
				"type": TYPE_LOCK_JOB_TAG,
				"actor_id": "",
				"class_tag": "",
				"locked": true, # true=ロック | false=ロック解除
			}
		TYPE_GRANT_FORGED_EQUIP:
			return {
				"type": TYPE_GRANT_FORGED_EQUIP,
				"equipment_id": "",
				"equip_level": 0,
				"affix_count": 0,
			}
		TYPE_FORGED_RECYCLE:
			return { "type": TYPE_FORGED_RECYCLE }
		TYPE_FORGED_REFORGE:
			return { "type": TYPE_FORGED_REFORGE }
		TYPE_FORGED_SALVAGE:
			return { "type": TYPE_FORGED_SALVAGE }
		TYPE_NG_PLUS_RESET:
			return { "type": TYPE_NG_PLUS_RESET }
		TYPE_NG_PLUS_ITEM_CARRYOVER:
			return { "type": TYPE_NG_PLUS_ITEM_CARRYOVER }
		TYPE_COMMENT:
			return {
				"type": TYPE_COMMENT,
				"text": "",
			}
		TYPE_CHANGE_FORMATION_ACCESS:
			return {
				"type": TYPE_CHANGE_FORMATION_ACCESS,
				"enabled": true, # true=許可（デフォルト） / false=禁止
			}
		TYPE_CHANGE_MAP_NAME_DISPLAY:
			return {
				"type": TYPE_CHANGE_MAP_NAME_DISPLAY,
				"enabled": true, # true=表示する（デフォルト） / false=非表示
			}
		TYPE_CHANGE_TRANSPARENCY:
			return {
				"type": TYPE_CHANGE_TRANSPARENCY,
				"enabled": false, # true=透明にする / false=透明解除（デフォルト）
			}
		TYPE_CHANGE_FOLLOWERS:
			return {
				"type": TYPE_CHANGE_FOLLOWERS,
				"enabled": true, # true=隊列歩行ON（デフォルト） / false=OFF
			}
		TYPE_ERASE_EVENT:
			return {
				"type": TYPE_ERASE_EVENT,
			}
		TYPE_OPEN_SAVE:
			return {
				"type": TYPE_OPEN_SAVE,
			}
		TYPE_CHANGE_GOLD:
			return {
				"type": TYPE_CHANGE_GOLD,
				"operation": "add",      # "add" | "sub"
				"operand_type": "const", # "const" | "int_var"
				"amount": 100,
				"var_key": "1",
			}
		TYPE_CHANGE_NAME:
			return {
				"type": TYPE_CHANGE_NAME,
				"actor_source_type": "actor", # "actor" | "string_var"
				"actor_id": "",
				"actor_var_key": "1",
				"value_source_type": "const", # "const" | "string_var"
				"value": "",
				"value_var_key": "1",
			}
		TYPE_CHANGE_TITLE:
			return {
				"type": TYPE_CHANGE_TITLE,
				"actor_source_type": "actor", # "actor" | "string_var"
				"actor_id": "",
				"actor_var_key": "1",
				"value_source_type": "const", # "const" | "string_var"
				"value": "",
				"value_var_key": "1",
			}
		TYPE_CHANGE_STAT:
			return {
				"type": TYPE_CHANGE_STAT,
				"target_scope": "all",   # "all" | "actor"
				"actor_id": "",
				"stat_key": "attack",
				"operation": "add",      # "add" | "sub"
				"operand_type": "const", # "const" | "int_var"
				"amount": 5,
				"var_key": "1",
			}
		TYPE_CHANGE_EQUIP:
			return {
				"type": TYPE_CHANGE_EQUIP,
				"actor_id": "",
				"slot_id": "",
				"equipment_id": "", # 空=解除
			}
		TYPE_WAIT:
			return {
				"type": TYPE_WAIT,
				"frames": 60, # 60フレーム = 1.0秒
			}
		TYPE_STOP_SE:
			return {
				"type": TYPE_STOP_SE,
			}
		TYPE_FADEOUT_BGM:
			return {
				"type": TYPE_FADEOUT_BGM,
				"duration_sec": 1.0,
			}
		TYPE_FADEOUT_BGS:
			return {
				"type": TYPE_FADEOUT_BGS,
				"duration_sec": 1.0,
			}
		TYPE_SAVE_BGM:
			return {
				"type": TYPE_SAVE_BGM,
			}
		TYPE_REPLAY_BGM:
			return {
				"type": TYPE_REPLAY_BGM,
			}
		TYPE_CONTROL_TIMER:
			return {
				"type": TYPE_CONTROL_TIMER,
				"operation": "start", # "start" | "stop"
				"minutes": 1,         # 0..99
				"seconds": 0,         # 0..59
			}
		TYPE_BATTLE_CHANGE_HP:
			return {
				"type": TYPE_BATTLE_CHANGE_HP,
				"target_scope": "ally_index", # "all_allies" | "all_enemies" | "all_battlers" | "ally_index" | "enemy_index"
				"target_index": 1,            # 1..10
				"operation": "sub",           # "add" | "sub"
				"operand_type": "const",      # "const" | "int_var"
				"amount": 50,
				"var_key": "1",
				"allow_knockout": false,      # false=HP1生存 / true=HP0許可
			}
		TYPE_BATTLE_CHANGE_MP:
			return {
				"type": TYPE_BATTLE_CHANGE_MP,
				"target_scope": "ally_index",
				"target_index": 1,
				"operation": "add",
				"operand_type": "const",
				"amount": 20,
				"var_key": "1",
			}
		TYPE_BATTLE_CHANGE_TP:
			return {
				"type": TYPE_BATTLE_CHANGE_TP,
				"target_scope": "ally_index",
				"target_index": 1,
				"operation": "add",
				"operand_type": "const", # "const" | "int_var" | "float_var"
				"amount": 25.0,
				"var_key": "1",
			}
		TYPE_BATTLE_CHANGE_STATUS:
			return {
				"type": TYPE_BATTLE_CHANGE_STATUS,
				"target_scope": "enemy_index",
				"target_index": 1,
				"operation": "add", # "add" | "remove"
				"status_id": "",
			}
		TYPE_BATTLE_CHANGE_FIELD:
			return {
				"type": TYPE_BATTLE_CHANGE_FIELD,
				"operation": "set", # "set" | "clear"
				"status_id": "",
				"turns": 3,         # 0または-1=永続, 1..99=ターン数
			}
		TYPE_BATTLE_FULL_RECOVER:
			return {
				"type": TYPE_BATTLE_FULL_RECOVER,
				"target_scope": "all_allies",
				"target_index": 1,
			}
		TYPE_BATTLE_ABORT:
			return {
				"type": TYPE_BATTLE_ABORT,
				"result": "abort", # "abort" | "win" | "lose" | "draw"
			}
		TYPE_BATTLE_ENEMY_APPEAR:
			return {
				"type": TYPE_BATTLE_ENEMY_APPEAR,
				"battler_id": "",
				"slot_mode": "empty", # "empty" | "index"
				"slot_index": 1,      # 1..10 (slot_mode == "index" 時)
			}
		TYPE_BATTLE_ENEMY_TRANSFORM:
			return {
				"type": TYPE_BATTLE_ENEMY_TRANSFORM,
				"enemy_index": 1, # 1..10
				"battler_id": "",
				"hp_mp_mode": 0,  # 0:現在値維持, 1:全回復, 2:割合維持
			}
		TYPE_BATTLE_FORCE_ACTION:
			return {
				"type": TYPE_BATTLE_FORCE_ACTION,
				"actor_team": "enemy",         # "ally" | "enemy"
				"actor_index": 1,              # 1..10
				"skill_id": "",                # 空=通常攻撃
				"target_mode": "last_target",  # "last_target" | "random" | "index"
				"target_team": "auto",         # "auto" | "ally" | "enemy"
				"target_index": 1,             # 1..10
			}
		TYPE_GAME_OVER:
			return {
				"type": TYPE_GAME_OVER,
				"title_text": "GAMEOVER",
			}
		TYPE_SHOW_CHOICES:
			return {
				"type": TYPE_SHOW_CHOICES,
				"prompt": "どうしますか？",
				"cancel_type": -1,
				"choices": [
					{ "label": "はい", "commands": [] },
					{ "label": "いいえ", "commands": [] },
				],
			}
		TYPE_SCROLL_TEXT:
			return {
				"type": TYPE_SCROLL_TEXT,
				"title": "",
				"text": "むかしむかし、あるところに……",
				"speed": 48.0,
				"allow_fast_forward": true,
			}
		TYPE_BATTLE:
			return {
				"type": TYPE_BATTLE,
				"enemy_troop_id": "",
				"enemy_ids": ["enemy_goblin"],
				"can_escape": true,
				"continue_on_lose": false,
				"preemptive_mode": "none", # "none" | "random" | "preemptive" | "surprise"
				"battle_bgm_id": "",   # 空=デフォルト, "__none__"=なし
				"victory_me_id": "",   # 空=デフォルト, "__none__"=なし
				"victory_bgm_id": "",  # 空=デフォルト, "__none__"=なし
				"battle_background_mode": "map", # "map"=マップの戦闘背景 | "none"=なし | "db"=戦闘背景DBを参照
				"battle_background_id": "",
				"win_commands": [],
				"escape_commands": [],
				"lose_commands": [],
			}
		TYPE_SHOP:
			return {
				"type": TYPE_SHOP,
				"shop_name": "道具・武具屋",
				"purchase_only": false,
				"goods": [],
			}
		TYPE_OPEN_MENU:
			return {
				"type": TYPE_OPEN_MENU,
			}
		TYPE_CHANGE_MENU_ACCESS:
			return {
				"type": TYPE_CHANGE_MENU_ACCESS,
				"enabled": true, # true=許可（デフォルト） / false=禁止
			}
		TYPE_CHANGE_SAVE_ACCESS:
			return {
				"type": TYPE_CHANGE_SAVE_ACCESS,
				"enabled": true, # true=許可（デフォルト） / false=禁止
			}
		TYPE_CHANGE_ENCOUNTER_ACCESS:
			return {
				"type": TYPE_CHANGE_ENCOUNTER_ACCESS,
				"enabled": true, # true=許可（デフォルト） / false=禁止
			}
		TYPE_EXECUTE_TELEPORT:
			return {
				"type": TYPE_EXECUTE_TELEPORT,
			}
		TYPE_SET_ESCAPE_LOCATION:
			return {
				"type": TYPE_SET_ESCAPE_LOCATION,
				"location_id": "", # ""=なし / 位置設定DBのID
			}
		TYPE_CHANGE_ESCAPE_ACCESS:
			return {
				"type": TYPE_CHANGE_ESCAPE_ACCESS,
				"permission": 0, # 0:禁止（デフォルト）, 1:許可（テレポート禁止）, 2:許可
			}
		TYPE_CHANGE_TELEPORT_ACCESS:
			return {
				"type": TYPE_CHANGE_TELEPORT_ACCESS,
				"enabled": true, # true=許可（デフォルト） / false=禁止
			}
		TYPE_EXECUTE_ENEMY_ENCYCLOPEDIA:
			return {
				"type": TYPE_EXECUTE_ENEMY_ENCYCLOPEDIA,
			}
		TYPE_REGISTER_ENEMY_ENCYCLOPEDIA:
			return {
				"type": TYPE_REGISTER_ENEMY_ENCYCLOPEDIA,
				"battler_id": "",
				"operation": "register", # "register" | "remove"
			}
		TYPE_EXECUTE_ITEM_ENCYCLOPEDIA:
			return {
				"type": TYPE_EXECUTE_ITEM_ENCYCLOPEDIA,
			}
		TYPE_REGISTER_ITEM_ENCYCLOPEDIA:
			return {
				"type": TYPE_REGISTER_ITEM_ENCYCLOPEDIA,
				"entry_kind": "item", # "item" | "equipment"
				"entry_id": "",
				"operation": "register", # "register" | "remove"
			}
		TYPE_RETURN_TO_TITLE:
			return {
				"type": TYPE_RETURN_TO_TITLE,
			}
		TYPE_FULL_RECOVER:
			return {
				"type": TYPE_FULL_RECOVER,
				"target_scope": "all", # "all" | "actor"
				"actor_id": "",
			}
		TYPE_CHANGE_HP:
			return {
				"type": TYPE_CHANGE_HP,
				"target_scope": "all", # "all" | "actor"
				"actor_id": "",
				"operation": "sub",    # "add" | "sub"
				"operand_type": "const", # "const" | "int_var"
				"amount": 20,
				"var_key": "1",
				"allow_knockout": false,
			}
		TYPE_CHANGE_MP:
			return {
				"type": TYPE_CHANGE_MP,
				"target_scope": "all", # "all" | "actor"
				"actor_id": "",
				"operation": "add",    # "add" | "sub"
				"operand_type": "const", # "const" | "int_var"
				"amount": 10,
				"var_key": "1",
			}
		TYPE_CHANGE_TP:
			return {
				"type": TYPE_CHANGE_TP,
				"target_scope": "all", # "all" | "actor"
				"actor_id": "",
				"operation": "add",    # "add" | "sub"
				"operand_type": "const", # "const" | "int_var" | "float_var"
				"amount": 25.0,
				"var_key": "1",
			}
		TYPE_CHANGE_STATUS:
			return {
				"type": TYPE_CHANGE_STATUS,
				"target_scope": "all", # "all" | "actor"
				"actor_id": "",
				"operation": "add",    # "add" | "remove"
				"status_id": "",
			}
		TYPE_CHANGE_LEVEL:
			return {
				"type": TYPE_CHANGE_LEVEL,
				"target_scope": "all",   # "all" | "actor"
				"actor_id": "",
				"operation": "add",      # "add" | "sub"
				"operand_type": "const", # "const" | "int_var"
				"amount": 1,
				"var_key": "1",
			}
		TYPE_CHANGE_EXP:
			return {
				"type": TYPE_CHANGE_EXP,
				"target_scope": "all",   # "all" | "actor"
				"actor_id": "",
				"operation": "add",      # "add" | "sub"
				"operand_type": "const", # "const" | "int_var"
				"amount": 50,
				"var_key": "1",
			}
		TYPE_CHANGE_ITEM:
			return {
				"type": TYPE_CHANGE_ITEM,
				"item_id": "",
				"operation": "add",      # "add" | "sub"
				"operand_type": "const", # "const" | "int_var"
				"amount": 1,
				"var_key": "1",
			}
		TYPE_CHANGE_EQUIPMENT:
			return {
				"type": TYPE_CHANGE_EQUIPMENT,
				"equipment_id": "",
				"operation": "add",      # "add" | "sub"
				"operand_type": "const", # "const" | "int_var"
				"amount": 1,
				"var_key": "1",
			}
		TYPE_CHANGE_SKILL:
			return {
				"type": TYPE_CHANGE_SKILL,
				"target_scope": "actor", # "all" | "actor"
				"actor_id": "",
				"operation": "add",      # "add" | "remove"
				"skill_id": "",
			}
		TYPE_CHANGE_PARTY:
			return {
				"type": TYPE_CHANGE_PARTY,
				"actor_id": "",
				"operation": "add",    # "add" | "remove"
				"initialize": false,
			}
		TYPE_SET_FLAG:
			return {
				"type": TYPE_SET_FLAG,
				"flag_key": "1",
				"operation": "on", # "on" | "off" | "toggle"
			}
		TYPE_SET_INT_VAR:
			return {
				"type": TYPE_SET_INT_VAR,
				"var_key": "1",
				"operation": "set", # "set" | "add" | "sub" | "mul" | "div" | "mod"
				"operand_type": "const", # "const" | "int_var" | "random"
				"const_value": 1,
				"other_var_key": "1",
				"rand_min": 1,
				"rand_max": 10,
			}
		TYPE_SET_FLOAT_VAR:
			return {
				"type": TYPE_SET_FLOAT_VAR,
				"var_key": "1",
				"operation": "set", # "set" | "add" | "sub" | "mul" | "div"
				"operand_type": "const", # "const" | "float_var" | "int_var"
				"const_value": 1.5,
				"other_var_key": "1",
			}
		TYPE_SET_STRING_VAR:
			return {
				"type": TYPE_SET_STRING_VAR,
				"var_key": "1",
				"operation": "set", # "set" | "append" | "clear"
				"operand_type": "const", # "const" | "string_var" | "int_var" | "float_var"
				"const_value": "テキスト",
				"other_var_key": "1",
			}
		TYPE_SET_SELF_FLAG:
			return {
				"type": TYPE_SET_SELF_FLAG,
				"slot": 1,         # 1..5
				"operation": "on", # "on" | "off" | "toggle"
			}
		TYPE_SET_SELF_INT_VAR:
			return {
				"type": TYPE_SET_SELF_INT_VAR,
				"slot": 1,               # 1..5
				"operation": "set",      # "set" | "add" | "sub" | "mul" | "div" | "mod"
				"operand_type": "const", # "const" | "int_var" | "self_int_var" | "random"
				"const_value": 1,
				"other_var_key": "1",
				"other_self_slot": 1,
				"rand_min": 1,
				"rand_max": 10,
			}
		TYPE_CONDITIONAL_BRANCH:
			return {
				"type": TYPE_CONDITIONAL_BRANCH,
				"condition_type": "flag",
				"flag_key": "1",
				"expected_flag": true,
				"self_slot": 1,
				"var_key": "1",
				"op": ">=",
				"rhs_type": "const",
				"int_value": 1,
				"float_value": 1.0,
				"string_value": "",
				"rhs_var_key": "2",
				"rhs_self_slot": 2,
				"item_kind": "item", # "item" | "equipment"
				"item_id": "",
				"count_value": 1,
				"gold_value": 100,
				"actor_id": "",
				"stat_key": "level",
				"stat_value": 1.0,
				"then_commands": [],
				"else_commands": [],
			}
	return { "type": TYPE_SHOW_TEXT, "speaker": "", "text": "" }


static func get_type_label(cmd_type: String) -> String:
	for entry in COMMAND_TYPE_LIST:
		if str(entry["type"]) == cmd_type:
			return str(entry["label"])
	return cmd_type


static func get_stat_label(stat_key: String) -> String:
	for entry in ACTOR_STAT_OPTIONS:
		if str(entry["id"]) == stat_key:
			return str(entry["label"])
	return stat_key


static func _format_db_key(key: String, db_obj: Object) -> String:
	var k := key.strip_edges()
	if db_obj != null and db_obj.has_method("get_display_name_by_id"):
		var disp := str(db_obj.call("get_display_name_by_id", k))
		if not disp.is_empty() and disp != k:
			return "%s:%s" % [k, disp]
	return k


static func _format_target_scope(target_scope: String, actor_id: String, battler_db: BattlerDatabase = null) -> String:
	if target_scope == "all":
		return "パーティ全員"
	var aid := actor_id.strip_edges()
	if aid.is_empty():
		return "先頭味方"
	if battler_db != null:
		var b: BattlerData = battler_db.get_battler_by_id(aid)
		if b != null and not b.display_name.is_empty():
			return b.display_name
	return aid


static func format_summary(cmd: Dictionary, db_context: Dictionary = {}) -> String:
	var t := str(cmd.get("type", ""))
	var flag_db: Object = db_context.get("flag_name_db", null)
	var int_db: Object = db_context.get("int_var_name_db", null)
	var float_db: Object = db_context.get("float_var_name_db", null)
	var str_db: Object = db_context.get("string_var_name_db", null)
	var battler_db: BattlerDatabase = db_context.get("battler_db", null) as BattlerDatabase
	var skill_db: SkillDatabase = db_context.get("skill_db", null) as SkillDatabase
	var equipment_db: EquipmentDatabase = db_context.get("equipment_db", null) as EquipmentDatabase
	var status_db: StatusEffectDatabase = db_context.get("status_db", null) as StatusEffectDatabase
	var troop_db: EnemyTroopDatabase = db_context.get("enemy_troop_db", null) as EnemyTroopDatabase
	var difficulty_db: BattleDifficultyDatabase = db_context.get("battle_difficulty_db", null) as BattleDifficultyDatabase
	var battle_bg_db: BattleBackgroundDatabase = db_context.get("battle_background_db", null) as BattleBackgroundDatabase
	var staff_roll_db: StaffRollDatabase = db_context.get("staff_roll_db", null) as StaffRollDatabase
	var bgm_db: AudioDatabase = db_context.get("bgm_db", null) as AudioDatabase
	var bgs_db: AudioDatabase = db_context.get("bgs_db", null) as AudioDatabase
	var me_db: AudioDatabase = db_context.get("me_db", null) as AudioDatabase
	var se_db: AudioDatabase = db_context.get("se_db", null) as AudioDatabase
	var common_event_db: CommonEventDatabase = db_context.get("common_event_db", null) as CommonEventDatabase
	var job_db: JobDatabase = db_context.get("job_db", null) as JobDatabase

	match t:
		TYPE_SHOW_TEXT:
			var sp := str(cmd.get("speaker", "")).strip_edges()
			var body := str(cmd.get("text", "")).replace("\n", " ")
			if body.length() > 30:
				body = body.substr(0, 30) + "…"
			var pos_idx := clampi(int(cmd.get("position", 0)), 0, 3)
			var pos_labels: PackedStringArray = ["下", "中", "上", "全画面"]
			var pos_lbl: String = pos_labels[pos_idx]
			var win_lbl := "透明" if int(cmd.get("window_style", 0)) == 1 else "標準"
			return "◆文章(%s/%s): %s%s" % [pos_lbl, win_lbl, ("[" + sp + "] ") if not sp.is_empty() else "", body]
		TYPE_TRANSFER_PLAYER:
			var mid := str(cmd.get("map_id", "")).strip_edges()
			var mlbl := mid if not mid.is_empty() else "同一マップ"
			var fade_idx := clampi(int(cmd.get("fade_type", 0)), 0, 3)
			var fade_labels: PackedStringArray = ["黒フェード", "白フェード", "フェード切替", "瞬間"]
			var fade_lbl: String = fade_labels[fade_idx]
			return "◆場所移動: %s (%d, %d) [%s]" % [mlbl, int(cmd.get("target_x", 0)), int(cmd.get("target_y", 0)), fade_lbl]
		TYPE_STAFF_ROLL:
			var srid := str(cmd.get("staff_roll_id", ""))
			var sr_name := srid
			if staff_roll_db != null and not srid.is_empty():
				var sr := staff_roll_db.get_staff_roll_by_id(srid)
				if sr != null and not sr.display_name.is_empty():
					sr_name = sr.display_name
			var aft := "→タイトル" if int(cmd.get("after_action", 0)) == 1 else "→続行"
			var post_cnt: int = (cmd.get("post_commands", []) as Array).size()
			var post_s := " (後続%d件)" % post_cnt if post_cnt > 0 else ""
			var bgm_id := str(cmd.get("bgm_id", "")).strip_edges()
			var bgm_s := ""
			if bgm_id == "__none__":
				bgm_s = " [BGM停止]"
			elif not bgm_id.is_empty():
				bgm_s = " [BGM:%s]" % _format_db_key(bgm_id, bgm_db)
			return "◆スタッフロール: [%s] 速度%.0f %s%s%s" % [sr_name, float(cmd.get("speed", 52.0)), aft, post_s, bgm_s]
		TYPE_CHANGE_MENU_ACCESS:
			return "◆メニューの許可: %s" % ("許可" if bool(cmd.get("enabled", true)) else "禁止")
		TYPE_CHANGE_SAVE_ACCESS:
			return "◆セーブの許可: %s" % ("許可" if bool(cmd.get("enabled", true)) else "禁止")
		TYPE_CHANGE_ENCOUNTER_ACCESS:
			return "◆エンカウントの許可: %s" % ("許可" if bool(cmd.get("enabled", true)) else "禁止")
		TYPE_EXECUTE_TELEPORT:
			return "◆テレポートの実行"
		TYPE_SET_ESCAPE_LOCATION:
			var loc_id := str(cmd.get("location_id", "")).strip_edges()
			var loc_lbl := "なし"
			if not loc_id.is_empty():
				var loc_db: LocationDatabase = db_context.get("location_db", null) as LocationDatabase
				loc_lbl = loc_db.get_location_display_name(loc_id) if loc_db != null else loc_id
			return "◆エスケープ位置の設定: %s" % loc_lbl
		TYPE_CHANGE_ESCAPE_ACCESS:
			var perm := clampi(int(cmd.get("permission", 0)), 0, 2)
			var perm_lbl := "禁止" if perm == 0 else ("許可（テレポート禁止）" if perm == 1 else "許可")
			return "◆エスケープの許可: %s" % perm_lbl
		TYPE_CHANGE_TELEPORT_ACCESS:
			return "◆テレポートの許可: %s" % ("許可" if bool(cmd.get("enabled", true)) else "禁止")
		TYPE_EXECUTE_ENEMY_ENCYCLOPEDIA:
			return "◆エネミー図鑑の実行"
		TYPE_REGISTER_ENEMY_ENCYCLOPEDIA:
			var bid := str(cmd.get("battler_id", ""))
			var bname := _format_db_key(bid, battler_db)
			var op_lbl := "削除" if str(cmd.get("operation", "register")) == "remove" else "登録"
			return "◆エネミー図鑑の登録: %s (%s)" % [bname, op_lbl]
		TYPE_EXECUTE_ITEM_ENCYCLOPEDIA:
			return "◆アイテム図鑑の実行"
		TYPE_REGISTER_ITEM_ENCYCLOPEDIA:
			var ekind := "equipment" if str(cmd.get("entry_kind", "item")) == "equipment" else "item"
			var eid := str(cmd.get("entry_id", ""))
			var ename := eid
			if ekind == "equipment" and equipment_db != null:
				var eq_o: EquipmentData = equipment_db.get_equipment_by_id(eid)
				if eq_o != null and not eq_o.display_name.is_empty():
					ename = eq_o.display_name
			elif ekind == "item" and skill_db != null:
				var sk_o: SkillData = skill_db.get_skill_by_id(eid)
				if sk_o != null and not sk_o.display_name.is_empty():
					ename = sk_o.display_name
			var op_lbl2 := "削除" if str(cmd.get("operation", "register")) == "remove" else "登録"
			var k_lbl := "装備" if ekind == "equipment" else "アイテム"
			return "◆アイテム図鑑の登録: [%s] %s (%s)" % [k_lbl, ename, op_lbl2]
		TYPE_PLAY_BGM:
			var aid := str(cmd.get("audio_id", "")).strip_edges()
			var lbl := "なし（停止）" if (aid.is_empty() or aid == "__none__") else _format_db_key(aid, bgm_db)
			return "◆BGMの再生: %s" % lbl
		TYPE_PLAY_BGS:
			var aid := str(cmd.get("audio_id", "")).strip_edges()
			var lbl := "なし（停止）" if (aid.is_empty() or aid == "__none__") else _format_db_key(aid, bgs_db)
			return "◆BGSの再生: %s" % lbl
		TYPE_PLAY_ME:
			var aid := str(cmd.get("audio_id", "")).strip_edges()
			var lbl := "(未選択)" if (aid.is_empty() or aid == "__none__") else _format_db_key(aid, me_db)
			return "◆MEの再生: %s" % lbl
		TYPE_PLAY_SE:
			var aid := str(cmd.get("audio_id", "")).strip_edges()
			var lbl := "(未選択)" if (aid.is_empty() or aid == "__none__") else _format_db_key(aid, se_db)
			return "◆SEの再生: %s" % lbl
		TYPE_CHANGE_BATTLE_BGM:
			var aid := str(cmd.get("audio_id", "")).strip_edges()
			var lbl := "なし（無音）" if (aid.is_empty() or aid == "__none__") else _format_db_key(aid, bgm_db)
			return "◆戦闘BGMの変更: %s" % lbl
		TYPE_CHANGE_VICTORY_ME:
			var aid := str(cmd.get("audio_id", "")).strip_edges()
			var lbl := "なし（無音）" if (aid.is_empty() or aid == "__none__") else _format_db_key(aid, me_db)
			return "◆勝利MEの変更: %s" % lbl
		TYPE_CHANGE_VICTORY_BGM:
			var aid := str(cmd.get("audio_id", "")).strip_edges()
			var lbl := "なし（無音）" if (aid.is_empty() or aid == "__none__") else _format_db_key(aid, bgm_db)
			return "◆勝利BGMの変更: %s" % lbl
		TYPE_SET_ALLY_LEVEL_CAP:
			var cap := clampi(int(cmd.get("level_cap", 0)), 0, 999)
			return "◆味方レベル上限設定: %s" % ("上限なし (0)" if cap <= 0 else "Lv%d" % cap)
		TYPE_SET_ENEMY_LEVEL_CAP:
			var cap := clampi(int(cmd.get("level_cap", 0)), 0, 999)
			return "◆敵レベル上限設定: %s" % ("上限なし (0)" if cap <= 0 else "Lv%d (動的Lv補正時)" % cap)
		TYPE_SELECT_DIFFICULTY:
			var pr := str(cmd.get("prompt", "戦闘難易度を選択してください")).strip_edges()
			return "◆難易度選択の実行: %s" % (pr if not pr.is_empty() else "一覧表示")
		TYPE_CHANGE_DIFFICULTY:
			var did := str(cmd.get("difficulty_id", "")).strip_edges()
			var dlabel := "デフォルト（無補正）"
			if not did.is_empty():
				dlabel = difficulty_db.get_difficulty_display_name(did) if difficulty_db != null else did
			return "◆難易度の変更: %s" % dlabel
		TYPE_CHANGE_BATTLE_BACKGROUND:
			var bgid := str(cmd.get("battle_background_id", "")).strip_edges()
			var bglbl := "上書き解除（マップ設定に戻す）"
			if bgid == BattleBackgroundHelper.NONE_BG_ID:
				bglbl = "なし"
			elif not bgid.is_empty():
				bglbl = battle_bg_db.get_background_display_name(bgid) if battle_bg_db != null else bgid
			return "◆戦闘背景の変更: %s" % bglbl
		TYPE_GAME_OVER:
			return "◆ゲームオーバー（%s）" % str(cmd.get("title_text", "GAMEOVER"))
		TYPE_SHOW_CHOICES:
			var labels := PackedStringArray()
			for ch in cmd.get("choices", []):
				if typeof(ch) == TYPE_DICTIONARY:
					labels.push_back(str(ch.get("label", "")))
			return "◆選択肢: [%s]" % " / ".join(labels)
		TYPE_SCROLL_TEXT:
			var title := str(cmd.get("title", "")).strip_edges()
			var body := str(cmd.get("text", "")).replace("\n", " ")
			if body.length() > 28:
				body = body.substr(0, 28) + "…"
			return "◆スクロール文章(速度%.0f): %s%s" % [float(cmd.get("speed", 48.0)), ("[" + title + "] ") if not title.is_empty() else "", body]
		TYPE_BATTLE:
			var troop_id := str(cmd.get("enemy_troop_id", "")).strip_edges()
			var enemy_desc := ""
			if not troop_id.is_empty():
				var tname := troop_db.get_troop_display_name(troop_id) if troop_db != null else troop_id
				enemy_desc = "敵グループ[%s]" % tname
			else:
				var eids: Array = cmd.get("enemy_ids", [])
				enemy_desc = "敵=%s" % (", ".join(PackedStringArray(eids)) if not eids.is_empty() else "既定敵")
			var esc := "逃走可" if bool(cmd.get("can_escape", true)) else "逃走不可"
			var lose := "敗北続行" if bool(cmd.get("continue_on_lose", false)) else "敗北時GO"
			var pre_mode := str(cmd.get("preemptive_mode", "none"))
			var pre_label := ""
			match pre_mode:
				"random":
					pre_label = " / 先制:確率"
				"preemptive":
					pre_label = " / 先制確定"
				"surprise":
					pre_label = " / 不意打ち確定"
			return "◆バトル: %s (%s / %s%s)" % [enemy_desc, esc, lose, pre_label]
		TYPE_SHOP:
			var goods: Array = cmd.get("goods", [])
			var mode := "購入のみ" if bool(cmd.get("purchase_only", false)) else "売買可"
			return "◆ショップ: %s (%s / 商品%s)" % [
				str(cmd.get("shop_name", "ショップ")),
				mode,
				("%d品" % goods.size()) if not goods.is_empty() else "DB全品",
			]
		TYPE_OPEN_MENU:
			return "◆メニューの呼び出し"
		TYPE_RETURN_TO_TITLE:
			return "◆タイトルへ（ゲーム側タイトル画面へ戻る）"
		TYPE_FULL_RECOVER:
			var tgt := _format_target_scope(str(cmd.get("target_scope", "all")), str(cmd.get("actor_id", "")), battler_db)
			return "◆全回復: %s (HP/MP/TP/状態異常)" % tgt
		TYPE_CHANGE_HP:
			var tgt := _format_target_scope(str(cmd.get("target_scope", "all")), str(cmd.get("actor_id", "")), battler_db)
			var sign_lbl := "+" if str(cmd.get("operation", "sub")) == "add" else "-"
			var val_str := ("IntVar[%s]" % _format_db_key(str(cmd.get("var_key", "1")), int_db)) if str(cmd.get("operand_type", "const")) == "int_var" else str(int(cmd.get("amount", 0)))
			var ko_lbl := ""
			if str(cmd.get("operation", "sub")) == "sub":
				ko_lbl = " (戦闘不能可)" if bool(cmd.get("allow_knockout", false)) else " (HP1残し)"
			return "◆HP操作: %s %s%s%s" % [tgt, sign_lbl, val_str, ko_lbl]
		TYPE_CHANGE_MP:
			var tgt := _format_target_scope(str(cmd.get("target_scope", "all")), str(cmd.get("actor_id", "")), battler_db)
			var sign_lbl := "+" if str(cmd.get("operation", "add")) == "add" else "-"
			var val_str := ("IntVar[%s]" % _format_db_key(str(cmd.get("var_key", "1")), int_db)) if str(cmd.get("operand_type", "const")) == "int_var" else str(int(cmd.get("amount", 0)))
			return "◆MP操作: %s %s%s" % [tgt, sign_lbl, val_str]
		TYPE_CHANGE_TP:
			var tgt := _format_target_scope(str(cmd.get("target_scope", "all")), str(cmd.get("actor_id", "")), battler_db)
			var sign_lbl := "+" if str(cmd.get("operation", "add")) == "add" else "-"
			var otype := str(cmd.get("operand_type", "const"))
			var val_str := "%.1f" % float(cmd.get("amount", 0.0))
			if otype == "int_var":
				val_str = "IntVar[%s]" % _format_db_key(str(cmd.get("var_key", "1")), int_db)
			elif otype == "float_var":
				val_str = "FloatVar[%s]" % _format_db_key(str(cmd.get("var_key", "1")), float_db)
			return "◆TP操作: %s %s%s" % [tgt, sign_lbl, val_str]
		TYPE_CHANGE_STATUS:
			var tgt := _format_target_scope(str(cmd.get("target_scope", "all")), str(cmd.get("actor_id", "")), battler_db)
			var sid := str(cmd.get("status_id", ""))
			var st_name := sid
			if status_db != null and not sid.is_empty():
				var st: StatusEffectData = status_db.get_status_effect_by_id(sid)
				if st != null and not st.display_name.is_empty():
					st_name = st.display_name
			var op_lbl := "解除" if str(cmd.get("operation", "add")) == "remove" else "付与"
			return "◆状態異常操作: %s に [%s] を%s" % [tgt, st_name if not st_name.is_empty() else "(未選択)", op_lbl]
		TYPE_CHANGE_LEVEL:
			var tgt := _format_target_scope(str(cmd.get("target_scope", "all")), str(cmd.get("actor_id", "")), battler_db)
			var sign_lbl := "+" if str(cmd.get("operation", "add")) == "add" else "-"
			var val_str := ("IntVar[%s]" % _format_db_key(str(cmd.get("var_key", "1")), int_db)) if str(cmd.get("operand_type", "const")) == "int_var" else str(int(cmd.get("amount", 1)))
			return "◆レベル増減: %s %s%s" % [tgt, sign_lbl, val_str]
		TYPE_CHANGE_EXP:
			var tgt := _format_target_scope(str(cmd.get("target_scope", "all")), str(cmd.get("actor_id", "")), battler_db)
			var sign_lbl := "+" if str(cmd.get("operation", "add")) == "add" else "-"
			var val_str := ("IntVar[%s]" % _format_db_key(str(cmd.get("var_key", "1")), int_db)) if str(cmd.get("operand_type", "const")) == "int_var" else str(int(cmd.get("amount", 0)))
			return "◆経験値増減: %s %s%s" % [tgt, sign_lbl, val_str]
		TYPE_CHANGE_ITEM:
			var iid := str(cmd.get("item_id", ""))
			var iname := iid
			if skill_db != null and not iid.is_empty():
				var sk: SkillData = skill_db.get_skill_by_id(iid)
				if sk != null and not sk.display_name.is_empty():
					iname = sk.display_name
			var sign_lbl := "+" if str(cmd.get("operation", "add")) == "add" else "-"
			var val_str := ("IntVar[%s]" % _format_db_key(str(cmd.get("var_key", "1")), int_db)) if str(cmd.get("operand_type", "const")) == "int_var" else str(int(cmd.get("amount", 1)))
			return "◆アイテム増減: [%s] %s%s" % [iname if not iname.is_empty() else "(未選択)", sign_lbl, val_str]
		TYPE_CHANGE_EQUIPMENT:
			var eq_id := str(cmd.get("equipment_id", ""))
			var eq_name := eq_id
			if equipment_db != null and not eq_id.is_empty():
				var eq: EquipmentData = equipment_db.get_equipment_by_id(eq_id)
				if eq != null and not eq.display_name.is_empty():
					eq_name = eq.display_name
			var sign_lbl := "+" if str(cmd.get("operation", "add")) == "add" else "-"
			var val_str := ("IntVar[%s]" % _format_db_key(str(cmd.get("var_key", "1")), int_db)) if str(cmd.get("operand_type", "const")) == "int_var" else str(int(cmd.get("amount", 1)))
			return "◆装備増減: [%s] %s%s" % [eq_name if not eq_name.is_empty() else "(未選択)", sign_lbl, val_str]
		TYPE_CHANGE_SKILL:
			var tgt := _format_target_scope(str(cmd.get("target_scope", "actor")), str(cmd.get("actor_id", "")), battler_db)
			var skid := str(cmd.get("skill_id", ""))
			var sk_name := skid
			if skill_db != null and not skid.is_empty():
				var sk: SkillData = skill_db.get_skill_by_id(skid)
				if sk != null and not sk.display_name.is_empty():
					sk_name = sk.display_name
			var op_lbl := "忘れる" if str(cmd.get("operation", "add")) == "remove" else "覚える"
			return "◆スキル増減: %s に [%s] を%s" % [tgt, sk_name if not sk_name.is_empty() else "(未選択)", op_lbl]
		TYPE_CHANGE_PARTY:
			var aid := str(cmd.get("actor_id", ""))
			var aname := _format_target_scope("actor", aid, battler_db)
			var op_lbl := "離脱" if str(cmd.get("operation", "add")) == "remove" else ("加入(初期化)" if bool(cmd.get("initialize", false)) else "加入")
			return "◆パーティ増減: %s を%s" % [aname if not aid.is_empty() else "(未選択)", op_lbl]
		TYPE_SET_FLAG:
			var op := str(cmd.get("operation", "on"))
			var op_lbl := "ON" if op == "on" else ("OFF" if op == "off" else "反転")
			return "◆フラグ操作: Flag[%s] = %s" % [_format_db_key(str(cmd.get("flag_key", "1")), flag_db), op_lbl]
		TYPE_SET_INT_VAR:
			var otype := str(cmd.get("operand_type", "const"))
			var rhs_str := str(int(cmd.get("const_value", 0)))
			if otype == "int_var":
				rhs_str = "IntVar[%s]" % _format_db_key(str(cmd.get("other_var_key", "1")), int_db)
			elif otype == "random":
				rhs_str = "乱数(%d..%d)" % [int(cmd.get("rand_min", 1)), int(cmd.get("rand_max", 10))]
			return "◆通常変数: IntVar[%s] %s %s" % [_format_db_key(str(cmd.get("var_key", "1")), int_db), str(cmd.get("operation", "set")), rhs_str]
		TYPE_SET_FLOAT_VAR:
			var otype := str(cmd.get("operand_type", "const"))
			var rhs_str := str(float(cmd.get("const_value", 0.0)))
			if otype == "float_var":
				rhs_str = "FloatVar[%s]" % _format_db_key(str(cmd.get("other_var_key", "1")), float_db)
			elif otype == "int_var":
				rhs_str = "IntVar[%s]" % _format_db_key(str(cmd.get("other_var_key", "1")), int_db)
			return "◆小数点変数: FloatVar[%s] %s %s" % [_format_db_key(str(cmd.get("var_key", "1")), float_db), str(cmd.get("operation", "set")), rhs_str]
		TYPE_SET_STRING_VAR:
			var op := str(cmd.get("operation", "set"))
			var vlabel := _format_db_key(str(cmd.get("var_key", "1")), str_db)
			if op == "clear":
				return "◆文字列変数: StrVar[%s] をクリア" % vlabel
			var otype := str(cmd.get("operand_type", "const"))
			var rhs_str := "\"%s\"" % str(cmd.get("const_value", ""))
			if otype == "string_var":
				rhs_str = "StrVar[%s]" % _format_db_key(str(cmd.get("other_var_key", "1")), str_db)
			elif otype == "int_var":
				rhs_str = "IntVar[%s]" % _format_db_key(str(cmd.get("other_var_key", "1")), int_db)
			elif otype == "float_var":
				rhs_str = "FloatVar[%s]" % _format_db_key(str(cmd.get("other_var_key", "1")), float_db)
			return "◆文字列変数: StrVar[%s] %s %s" % [vlabel, op, rhs_str]
		TYPE_SET_SELF_FLAG:
			var op := str(cmd.get("operation", "on"))
			var op_lbl := "ON" if op == "on" else ("OFF" if op == "off" else "反転")
			return "◆セルフフラグ: SelfFlag[%d] = %s" % [clampi(int(cmd.get("slot", 1)), 1, 5), op_lbl]
		TYPE_SET_SELF_INT_VAR:
			var slot := clampi(int(cmd.get("slot", 1)), 1, 5)
			var otype := str(cmd.get("operand_type", "const"))
			var rhs_str := str(int(cmd.get("const_value", 0)))
			if otype == "int_var":
				rhs_str = "IntVar[%s]" % _format_db_key(str(cmd.get("other_var_key", "1")), int_db)
			elif otype == "self_int_var":
				rhs_str = "SelfIntVar[%d]" % clampi(int(cmd.get("other_self_slot", 1)), 1, 5)
			elif otype == "random":
				rhs_str = "乱数(%d..%d)" % [int(cmd.get("rand_min", 1)), int(cmd.get("rand_max", 10))]
			return "◆セルフ通常変数: SelfIntVar[%d] %s %s" % [slot, str(cmd.get("operation", "set")), rhs_str]
		TYPE_CONDITIONAL_BRANCH:
			return "◆条件分岐: " + format_condition_summary(cmd, db_context)
		TYPE_CALL_COMMON_EVENT:
			var ce_id := str(cmd.get("common_event_id", "")).strip_edges()
			if ce_id.is_empty():
				return "◆コモンイベント: (未指定)"
			var ce_name := ce_id
			if common_event_db != null:
				var ce: CommonEventData = common_event_db.get_event_by_id(ce_id)
				if ce != null and not ce.display_name.strip_edges().is_empty():
					ce_name = "%s (%s)" % [ce.display_name, ce_id]
			return "◆コモンイベント: [%s]" % ce_name
		TYPE_NAME_INPUT:
			var ni_aid := str(cmd.get("actor_id", ""))
			var ni_aname := _format_target_scope("actor", ni_aid, battler_db)
			var ni_max := clampi(int(cmd.get("max_length", 8)), 1, 16)
			var ni_init := "ON" if bool(cmd.get("use_initial_name", true)) else "OFF"
			var ni_cancel := "可" if bool(cmd.get("allow_cancel", true)) else "不可"
			return "◆名前入力: %s (最大%d文字 / 初期入力:%s / キャンセル:%s)" % [
				ni_aname if not ni_aid.is_empty() else "(未選択)",
				ni_max,
				ni_init,
				ni_cancel,
			]
		TYPE_SET_JOB_UNLOCK_FLAG:
			var jid := str(cmd.get("job_id", ""))
			var jname := job_db.get_job_display_name(jid) if (job_db != null and not jid.is_empty()) else (jid if not jid.is_empty() else "(未選択)")
			return "◆職業転職許可フラグ: [%s] = %s" % [jname, "ON" if bool(cmd.get("enabled", true)) else "OFF"]
		TYPE_CHANGE_JOB:
			var cj_aname := _format_target_scope("actor", str(cmd.get("actor_id", "")), battler_db)
			var cj_names := PackedStringArray()
			for rj in cmd.get("job_ids", []):
				var sj := str(rj).strip_edges()
				if not sj.is_empty():
					cj_names.push_back(job_db.get_job_display_name(sj) if job_db != null else sj)
			return "◆職業の変更: %s → [%s]" % [cj_aname, ", ".join(cj_names) if not cj_names.is_empty() else "(未選択)"]
		TYPE_CHANGE_JOB_LEVEL:
			var jl_aname := _format_target_scope("actor", str(cmd.get("actor_id", "")), battler_db)
			var jl_names := PackedStringArray()
			for rj in cmd.get("job_ids", []):
				var sj := str(rj).strip_edges()
				if not sj.is_empty():
					jl_names.push_back(job_db.get_job_display_name(sj) if job_db != null else sj)
			var op_lbl := "引き上げ" if str(cmd.get("operation", "set")) == "raise" else "代入"
			return "◆職業レベルの操作: %s [%s] Lv%d (%s)" % [jl_aname, ", ".join(jl_names) if not jl_names.is_empty() else "(未選択)", int(cmd.get("target_level", 1)), op_lbl]
		TYPE_LOCK_JOB_TAG:
			var lt_aname := _format_target_scope("actor", str(cmd.get("actor_id", "")), battler_db)
			var lt_tag := str(cmd.get("class_tag", "")).strip_edges()
			var lt_lbl := "ロック" if bool(cmd.get("locked", true)) else "ロック解除"
			return "◆職業タグのロック: %s [%s] = %s" % [lt_aname, lt_tag if not lt_tag.is_empty() else "(未指定)", lt_lbl]
		TYPE_GRANT_FORGED_EQUIP:
			var fg_id := str(cmd.get("equipment_id", "")).strip_edges()
			var fg_name := fg_id
			if equipment_db != null and not fg_id.is_empty():
				var feq := equipment_db.get_equipment_by_id(fg_id)
				if feq != null and not feq.display_name.is_empty():
					fg_name = feq.display_name
			return "◆錬成装備入手: %s (Lv%d / 効果%d個)" % [fg_name if not fg_name.is_empty() else "(未選択)", clampi(int(cmd.get("equip_level", 0)), 0, 999), clampi(int(cmd.get("affix_count", 0)), 0, 6)]
		TYPE_FORGED_RECYCLE:
			return "◆錬成装備リサイクルの実行"
		TYPE_FORGED_REFORGE:
			return "◆錬成装備再錬成の実行"
		TYPE_FORGED_SALVAGE:
			return "◆錬成装備分解の実行"
		TYPE_NG_PLUS_RESET:
			return "◆周回時データ初期化（暗転→初期化/退避→開始位置移動→開始イベント実行）"
		TYPE_NG_PLUS_ITEM_CARRYOVER:
			return "◆周回時アイテム引き継ぎ（一時退避分を加算復元）"
		TYPE_COMMENT:
			var cbody := str(cmd.get("text", "")).replace("\n", " ").strip_edges()
			if cbody.length() > 36:
				cbody = cbody.substr(0, 36) + "…"
			return "◆コメント: %s" % (cbody if not cbody.is_empty() else "（空）")
		TYPE_CHANGE_FORMATION_ACCESS:
			return "◆並び替えの許可: %s" % ("許可" if bool(cmd.get("enabled", true)) else "禁止")
		TYPE_CHANGE_MAP_NAME_DISPLAY:
			return "◆マップ名表示の変更: %s" % ("ON（表示）" if bool(cmd.get("enabled", true)) else "OFF（非表示）")
		TYPE_CHANGE_TRANSPARENCY:
			return "◆透明状態の変更: %s" % ("透明にする (ON)" if bool(cmd.get("enabled", false)) else "通常に戻す (OFF)")
		TYPE_CHANGE_FOLLOWERS:
			return "◆隊列歩行の変更: %s" % ("ON（表示）" if bool(cmd.get("enabled", true)) else "OFF（非表示）")
		TYPE_ERASE_EVENT:
			return "◆イベントの一時消去"
		TYPE_OPEN_SAVE:
			return "◆セーブ画面の呼び出し"
		TYPE_CHANGE_GOLD:
			var sign_lbl := "+" if str(cmd.get("operation", "add")) == "add" else "-"
			var val_str := ("IntVar[%s]" % _format_db_key(str(cmd.get("var_key", "1")), int_db)) if str(cmd.get("operand_type", "const")) == "int_var" else str(int(cmd.get("amount", 0)))
			return "◆所持金の増減: %s%s G" % [sign_lbl, val_str]
		TYPE_CHANGE_NAME:
			var a_src := str(cmd.get("actor_source_type", "actor"))
			var a_lbl := ("StrVar[%s]" % _format_db_key(str(cmd.get("actor_var_key", "1")), str_db)) if a_src == "string_var" else _format_target_scope("actor", str(cmd.get("actor_id", "")), battler_db)
			var v_lbl := ("StrVar[%s]" % _format_db_key(str(cmd.get("value_var_key", "1")), str_db)) if str(cmd.get("value_source_type", "const")) == "string_var" else ("\"%s\"" % str(cmd.get("value", "")))
			return "◆名前の変更: %s → %s" % [a_lbl, v_lbl]
		TYPE_CHANGE_TITLE:
			var a_src := str(cmd.get("actor_source_type", "actor"))
			var a_lbl := ("StrVar[%s]" % _format_db_key(str(cmd.get("actor_var_key", "1")), str_db)) if a_src == "string_var" else _format_target_scope("actor", str(cmd.get("actor_id", "")), battler_db)
			var v_lbl := ("StrVar[%s]" % _format_db_key(str(cmd.get("value_var_key", "1")), str_db)) if str(cmd.get("value_source_type", "const")) == "string_var" else ("\"%s\"" % str(cmd.get("value", "")))
			return "◆肩書きの変更: %s → %s" % [a_lbl, v_lbl]
		TYPE_CHANGE_STAT:
			var tgt := _format_target_scope(str(cmd.get("target_scope", "all")), str(cmd.get("actor_id", "")), battler_db)
			var stat_lbl := get_stat_label(str(cmd.get("stat_key", "attack")))
			var sign_lbl := "+" if str(cmd.get("operation", "add")) == "add" else "-"
			var val_str := ("IntVar[%s]" % _format_db_key(str(cmd.get("var_key", "1")), int_db)) if str(cmd.get("operand_type", "const")) == "int_var" else str(int(cmd.get("amount", 0)))
			return "◆能力値の増減: %s の %s %s%s" % [tgt, stat_lbl, sign_lbl, val_str]
		TYPE_CHANGE_EQUIP:
			var tgt := _format_target_scope("actor", str(cmd.get("actor_id", "")), battler_db)
			var sl_id := str(cmd.get("slot_id", "")).strip_edges()
			var eq_id := str(cmd.get("equipment_id", "")).strip_edges()
			var eq_name := "（解除）"
			if not eq_id.is_empty():
				eq_name = eq_id
				if equipment_db != null:
					var eq_o: EquipmentData = equipment_db.get_equipment_by_id(eq_id)
					if eq_o != null and not eq_o.display_name.is_empty():
						eq_name = eq_o.display_name
			return "◆装備の変更: %s [%s] → %s" % [tgt, sl_id if not sl_id.is_empty() else "自動スロット", eq_name]
		TYPE_WAIT:
			var f := maxi(0, int(cmd.get("frames", 60)))
			return "◆ウェイト: %dフレーム (%.2f秒)" % [f, float(f) / 60.0]
		TYPE_STOP_SE:
			return "◆SEの停止"
		TYPE_FADEOUT_BGM:
			return "◆BGMのフェードアウト: %.1f秒" % maxf(0.0, float(cmd.get("duration_sec", 1.0)))
		TYPE_FADEOUT_BGS:
			return "◆BGSのフェードアウト: %.1f秒" % maxf(0.0, float(cmd.get("duration_sec", 1.0)))
		TYPE_SAVE_BGM:
			return "◆BGMの保存"
		TYPE_REPLAY_BGM:
			return "◆BGMの再開"
		TYPE_CONTROL_TIMER:
			if str(cmd.get("operation", "start")) == "stop":
				return "◆タイマーの操作: 停止"
			var m := clampi(int(cmd.get("minutes", 0)), 0, 99)
			var s := clampi(int(cmd.get("seconds", 0)), 0, 59)
			return "◆タイマーの操作: 始動 (%02d:%02d)" % [m, s]
		TYPE_BATTLE_CHANGE_HP:
			var bt := format_battle_target_summary(cmd)
			var sign_lbl := "+" if str(cmd.get("operation", "sub")) == "add" else "-"
			var val_str := ("IntVar[%s]" % _format_db_key(str(cmd.get("var_key", "1")), int_db)) if str(cmd.get("operand_type", "const")) == "int_var" else str(abs(int(cmd.get("amount", 0))))
			var ko_lbl := ""
			if str(cmd.get("operation", "sub")) == "sub":
				ko_lbl = " (HP0許可)" if bool(cmd.get("allow_knockout", false)) else " (HP1生存)"
			return "◆バトラーHP増減: %s %s%s%s" % [bt, sign_lbl, val_str, ko_lbl]
		TYPE_BATTLE_CHANGE_MP:
			var bt := format_battle_target_summary(cmd)
			var sign_lbl := "+" if str(cmd.get("operation", "add")) == "add" else "-"
			var val_str := ("IntVar[%s]" % _format_db_key(str(cmd.get("var_key", "1")), int_db)) if str(cmd.get("operand_type", "const")) == "int_var" else str(abs(int(cmd.get("amount", 0))))
			return "◆バトラーMP増減: %s %s%s" % [bt, sign_lbl, val_str]
		TYPE_BATTLE_CHANGE_TP:
			var bt := format_battle_target_summary(cmd)
			var sign_lbl := "+" if str(cmd.get("operation", "add")) == "add" else "-"
			var otype := str(cmd.get("operand_type", "const"))
			var val_str := "%.1f" % absf(float(cmd.get("amount", 0.0)))
			if otype == "int_var":
				val_str = "IntVar[%s]" % _format_db_key(str(cmd.get("var_key", "1")), int_db)
			elif otype == "float_var":
				val_str = "FloatVar[%s]" % _format_db_key(str(cmd.get("var_key", "1")), float_db)
			return "◆バトラーTP増減: %s %s%s" % [bt, sign_lbl, val_str]
		TYPE_BATTLE_CHANGE_STATUS:
			var bt := format_battle_target_summary(cmd)
			var sid := str(cmd.get("status_id", ""))
			var st_name := sid
			if status_db != null and not sid.is_empty():
				var st: StatusEffectData = status_db.get_status_effect_by_id(sid)
				if st != null and not st.display_name.is_empty():
					st_name = st.display_name
			var op_lbl := "解除" if str(cmd.get("operation", "add")) == "remove" else "付与"
			return "◆バトラー状態異常: %s に [%s] を%s" % [bt, st_name if not st_name.is_empty() else "(未選択)", op_lbl]
		TYPE_BATTLE_CHANGE_FIELD:
			if str(cmd.get("operation", "set")) == "clear":
				return "◆戦闘フィールドの操作: 解除"
			var fsid := str(cmd.get("status_id", ""))
			var fst_name := fsid
			if status_db != null and not fsid.is_empty():
				var fst: StatusEffectData = status_db.get_status_effect_by_id(fsid)
				if fst != null and not fst.display_name.is_empty():
					fst_name = fst.display_name
			var t_val := int(cmd.get("turns", 3))
			var t_lbl := "永続" if t_val <= 0 else "%dターン" % t_val
			return "◆戦闘フィールドの操作: [%s] (%s)" % [fst_name if not fst_name.is_empty() else "(未選択)", t_lbl]
		TYPE_BATTLE_FULL_RECOVER:
			return "◆バトラーの全回復: %s" % format_battle_target_summary(cmd)
		TYPE_BATTLE_ABORT:
			var res_id := str(cmd.get("result", "abort"))
			var res_lbl := "中断"
			for opt in BATTLE_ABORT_RESULT_OPTIONS:
				if str(opt["id"]) == res_id:
					res_lbl = str(opt["label"])
					break
			return "◆バトルの中断: %s" % res_lbl
		TYPE_BATTLE_ENEMY_APPEAR:
			var bid := str(cmd.get("battler_id", "")).strip_edges()
			var bname := _format_db_key(bid, battler_db) if not bid.is_empty() else "(未選択)"
			var slot_lbl := "空きスロット" if str(cmd.get("slot_mode", "empty")) == "empty" else ("敵%d" % clampi(int(cmd.get("slot_index", 1)), 1, 10))
			return "◆バトラーの出現: [%s] → %s" % [bname, slot_lbl]
		TYPE_BATTLE_ENEMY_TRANSFORM:
			var eidx := clampi(int(cmd.get("enemy_index", 1)), 1, 10)
			var bid := str(cmd.get("battler_id", "")).strip_edges()
			var bname := _format_db_key(bid, battler_db) if not bid.is_empty() else "(未選択)"
			var mode_id := str(clampi(int(cmd.get("hp_mp_mode", 0)), 0, 2))
			var mode_lbl := "現在値維持"
			for opt in TRANSFORM_HP_MP_MODE_OPTIONS:
				if str(opt["id"]) == mode_id:
					mode_lbl = str(opt["label"])
					break
			return "◆バトラーの変身: 敵%d → [%s] (%s)" % [eidx, bname, mode_lbl]
		TYPE_BATTLE_FORCE_ACTION:
			var a_team_lbl := "味方" if str(cmd.get("actor_team", "enemy")) == "ally" else "敵"
			var a_idx := clampi(int(cmd.get("actor_index", 1)), 1, 10)
			var skid := str(cmd.get("skill_id", "")).strip_edges()
			var sk_lbl := "通常攻撃"
			if not skid.is_empty():
				sk_lbl = skid
				if skill_db != null:
					var sk_obj: SkillData = skill_db.get_skill_by_id(skid)
					if sk_obj != null and not sk_obj.display_name.is_empty():
						sk_lbl = sk_obj.display_name
			var tmode := str(cmd.get("target_mode", "last_target"))
			var tgt_lbl := "ラストターゲット"
			if tmode == "random":
				tgt_lbl = "ランダム"
			elif tmode == "index":
				var tteam := str(cmd.get("target_team", "auto"))
				var tprefix := "味方" if tteam == "ally" else ("敵" if tteam == "enemy" else "自動対象")
				tgt_lbl = "%s%d" % [tprefix, clampi(int(cmd.get("target_index", 1)), 1, 10)]
			return "◆戦闘行動の強制: %s%d → [%s] (対象:%s)" % [a_team_lbl, a_idx, sk_lbl, tgt_lbl]
	return "◆不明コマンド(%s)" % t


static func format_condition_summary(cmd: Dictionary, db_context: Dictionary = {}) -> String:
	var ctype := str(cmd.get("condition_type", "flag"))
	var op := str(cmd.get("op", ">="))
	var flag_db: Object = db_context.get("flag_name_db", null)
	var int_db: Object = db_context.get("int_var_name_db", null)
	var float_db: Object = db_context.get("float_var_name_db", null)
	var str_db: Object = db_context.get("string_var_name_db", null)

	match ctype:
		"flag":
			return "Flag[%s] == %s" % [_format_db_key(str(cmd.get("flag_key", "1")), flag_db), "ON" if bool(cmd.get("expected_flag", true)) else "OFF"]
		"int_var":
			var rhs := ("IntVar[%s]" % _format_db_key(str(cmd.get("rhs_var_key", "2")), int_db)) if str(cmd.get("rhs_type", "const")) == "int_var" else str(int(cmd.get("int_value", 0)))
			return "IntVar[%s] %s %s" % [_format_db_key(str(cmd.get("var_key", "1")), int_db), op, rhs]
		"float_var":
			var rhs := ("FloatVar[%s]" % _format_db_key(str(cmd.get("rhs_var_key", "2")), float_db)) if str(cmd.get("rhs_type", "const")) == "float_var" else str(float(cmd.get("float_value", 0.0)))
			return "FloatVar[%s] %s %s" % [_format_db_key(str(cmd.get("var_key", "1")), float_db), op, rhs]
		"string_var":
			var rhs := ("StrVar[%s]" % _format_db_key(str(cmd.get("rhs_var_key", "2")), str_db)) if str(cmd.get("rhs_type", "const")) == "string_var" else ("\"%s\"" % str(cmd.get("string_value", "")))
			return "StrVar[%s] %s %s" % [_format_db_key(str(cmd.get("var_key", "1")), str_db), op, rhs]
		"self_flag":
			return "SelfFlag[%d] == %s" % [clampi(int(cmd.get("self_slot", 1)), 1, 5), "ON" if bool(cmd.get("expected_flag", true)) else "OFF"]
		"self_int_var":
			var rtype := str(cmd.get("rhs_type", "const"))
			var rhs := str(int(cmd.get("int_value", 0)))
			if rtype == "int_var":
				rhs = "IntVar[%s]" % _format_db_key(str(cmd.get("rhs_var_key", "2")), int_db)
			elif rtype == "self_int_var":
				rhs = "SelfIntVar[%d]" % clampi(int(cmd.get("rhs_self_slot", 2)), 1, 5)
			return "SelfIntVar[%d] %s %s" % [clampi(int(cmd.get("self_slot", 1)), 1, 5), op, rhs]
		"item_count":
			var kind_lbl := "装備" if str(cmd.get("item_kind", "item")) == "equipment" else "アイテム"
			return "%s[%s]所持数 %s %d" % [kind_lbl, str(cmd.get("item_id", "")), op, int(cmd.get("count_value", 1))]
		"gold":
			return "所持金 %s %d G" % [op, int(cmd.get("gold_value", 0))]
		"actor_stat":
			var actor_lbl := str(cmd.get("actor_id", "")).strip_edges()
			if actor_lbl.is_empty():
				actor_lbl = "先頭主人公"
			return "%s の %s %s %s" % [actor_lbl, get_stat_label(str(cmd.get("stat_key", "level"))), op, str(cmd.get("stat_value", 1))]
	return ctype


static func is_battle_command_type(cmd_type: String) -> bool:
	return cmd_type in [
		TYPE_BATTLE_CHANGE_HP,
		TYPE_BATTLE_CHANGE_MP,
		TYPE_BATTLE_CHANGE_TP,
		TYPE_BATTLE_CHANGE_STATUS,
		TYPE_BATTLE_CHANGE_FIELD,
		TYPE_BATTLE_FULL_RECOVER,
		TYPE_BATTLE_ABORT,
		TYPE_BATTLE_ENEMY_APPEAR,
		TYPE_BATTLE_ENEMY_TRANSFORM,
		TYPE_BATTLE_FORCE_ACTION,
	]


## 戦闘イベントコマンドの対象表記（味方全員 / 敵全員 / 全員 / 味方1〜10 / 敵1〜10）を整形する
static func format_battle_target_summary(cmd: Dictionary) -> String:
	var scope := str(cmd.get("target_scope", "ally_index"))
	var idx := clampi(int(cmd.get("target_index", 1)), 1, 10)
	match scope:
		"all_allies":
			return "味方全員"
		"all_enemies":
			return "敵全員"
		"all_battlers":
			return "味方・敵全員"
		"enemy_index":
			return "敵%d" % idx
		_:
			return "味方%d" % idx


## 戦闘イベントコマンド共通のターゲット解決ヘルパー（味方1〜10 / 敵1〜10 のインデックス解決対応）
static func resolve_battle_targets(cmd: Dictionary, ally_states: Array, enemy_states: Array) -> Array[BattlerState]:
	var result: Array[BattlerState] = []
	var scope := str(cmd.get("target_scope", "ally_index"))
	var idx := clampi(int(cmd.get("target_index", 1)), 1, 10) - 1
	match scope:
		"all_allies":
			for a in ally_states:
				if a is BattlerState:
					result.append(a as BattlerState)
		"all_enemies":
			for e in enemy_states:
				if e is BattlerState:
					result.append(e as BattlerState)
		"all_battlers":
			for a in ally_states:
				if a is BattlerState:
					result.append(a as BattlerState)
			for e in enemy_states:
				if e is BattlerState:
					result.append(e as BattlerState)
		"enemy_index":
			# C++ BattleManager::find_battler_by_team_and_index と同じく troop_slot_index 一致を優先
			for e in enemy_states:
				if e is BattlerState:
					var eb := e as BattlerState
					if not eb.is_escaped() and eb.get_troop_slot_index() == idx:
						result.append(eb)
						return result
			if idx >= 0 and idx < enemy_states.size() and enemy_states[idx] is BattlerState:
				result.append(enemy_states[idx] as BattlerState)
		_:
			if idx >= 0 and idx < ally_states.size() and ally_states[idx] is BattlerState:
				result.append(ally_states[idx] as BattlerState)
	return result


## 戦闘中イベントコマンド7種を一括適用する共通実行ヘルパー
static func apply_battle_command(
		cmd: Dictionary,
		session: MapRuntimeSession,
		ally_states: Array,
		enemy_states: Array,
		battle_manager: Object = null) -> Dictionary:
	var t := str(cmd.get("type", ""))
	if not is_battle_command_type(t):
		return { "handled": false, "abort_result": "" }

	match t:
		TYPE_BATTLE_CHANGE_HP:
			var amount: int = 0
			if str(cmd.get("operand_type", "const")) == "int_var" and session != null:
				amount = abs(session.get_int_var(str(cmd.get("var_key", "1"))))
			else:
				amount = abs(int(cmd.get("amount", 0)))
			var delta := amount if str(cmd.get("operation", "sub")) == "add" else -amount
			var allow_ko := bool(cmd.get("allow_knockout", false))
			for m: BattlerState in resolve_battle_targets(cmd, ally_states, enemy_states):
				m.change_hp_by_event(delta, allow_ko)
			return { "handled": true, "abort_result": "" }

		TYPE_BATTLE_CHANGE_MP:
			var amount: int = 0
			if str(cmd.get("operand_type", "const")) == "int_var" and session != null:
				amount = abs(session.get_int_var(str(cmd.get("var_key", "1"))))
			else:
				amount = abs(int(cmd.get("amount", 0)))
			var delta := amount if str(cmd.get("operation", "add")) == "add" else -amount
			for m: BattlerState in resolve_battle_targets(cmd, ally_states, enemy_states):
				m.change_mp_by_event(delta)
			return { "handled": true, "abort_result": "" }

		TYPE_BATTLE_CHANGE_TP:
			var otype := str(cmd.get("operand_type", "const"))
			var amount: float = 0.0
			if otype == "int_var" and session != null:
				amount = absf(float(session.get_int_var(str(cmd.get("var_key", "1")))))
			elif otype == "float_var" and session != null:
				amount = absf(session.get_float_var(str(cmd.get("var_key", "1"))))
			else:
				amount = absf(float(cmd.get("amount", 0.0)))
			var delta := amount if str(cmd.get("operation", "add")) == "add" else -amount
			for m: BattlerState in resolve_battle_targets(cmd, ally_states, enemy_states):
				m.change_tp_by_event(delta)
			return { "handled": true, "abort_result": "" }

		TYPE_BATTLE_CHANGE_STATUS:
			var sid := str(cmd.get("status_id", "")).strip_edges()
			if sid.is_empty():
				return { "handled": true, "abort_result": "" }
			var targets := resolve_battle_targets(cmd, ally_states, enemy_states)
			if str(cmd.get("operation", "add")) == "remove":
				for m: BattlerState in targets:
					m.remove_status_effect(sid)
				return { "handled": true, "abort_result": "" }
			var s_db: StatusEffectDatabase = session.status_db if (session != null and session.status_db != null) else (DatabaseStorage.load_database(DatabaseStorage.STATUS_DB_FILE) as StatusEffectDatabase)
			if s_db != null:
				var st: StatusEffectData = s_db.get_status_effect_by_id(sid)
				if st != null:
					var turns: int = -1 if st.is_permanent else maxi(1, int(st.min_duration))
					for m: BattlerState in targets:
						m.add_or_refresh_status_effect(st, turns, false)
						if st.instant_death_mode == 2 and m.is_alive():
							m.change_hp_by_event(-m.get_current_hp(), true)
			return { "handled": true, "abort_result": "" }

		TYPE_BATTLE_CHANGE_FIELD:
			if battle_manager != null:
				if str(cmd.get("operation", "set")) == "clear":
					if battle_manager.has_method("clear_battle_field"):
						battle_manager.call("clear_battle_field")
				else:
					var fsid := str(cmd.get("status_id", "")).strip_edges()
					var s_db: StatusEffectDatabase = session.status_db if (session != null and session.status_db != null) else (DatabaseStorage.load_database(DatabaseStorage.STATUS_DB_FILE) as StatusEffectDatabase)
					var fst: StatusEffectData = s_db.get_status_effect_by_id(fsid) if (s_db != null and not fsid.is_empty()) else null
					if fst != null and battle_manager.has_method("set_battle_field_by_event"):
						var fturns := int(cmd.get("turns", 3))
						battle_manager.call("set_battle_field_by_event", fst, fturns if fturns > 0 else -1)
			return { "handled": true, "abort_result": "" }

		TYPE_BATTLE_FULL_RECOVER:
			for m: BattlerState in resolve_battle_targets(cmd, ally_states, enemy_states):
				m.full_recover()
			return { "handled": true, "abort_result": "" }

		TYPE_BATTLE_ABORT:
			var res := str(cmd.get("result", "abort"))
			if not res in ["abort", "win", "lose", "draw"]:
				res = "abort"
			return { "handled": true, "abort_result": res }

		TYPE_BATTLE_ENEMY_APPEAR:
			if battle_manager != null and battle_manager.has_method("appear_enemy_by_event"):
				var bid := str(cmd.get("battler_id", "")).strip_edges()
				var slot_1based := 0 if str(cmd.get("slot_mode", "empty")) == "empty" else clampi(int(cmd.get("slot_index", 1)), 1, 10)
				var spawned = battle_manager.call("appear_enemy_by_event", bid, slot_1based)
				if spawned is BattlerState and not enemy_states.has(spawned):
					enemy_states.append(spawned)
			return { "handled": true, "abort_result": "" }

		TYPE_BATTLE_ENEMY_TRANSFORM:
			if battle_manager != null and battle_manager.has_method("transform_enemy_by_event"):
				var eidx := clampi(int(cmd.get("enemy_index", 1)), 1, 10)
				var bid := str(cmd.get("battler_id", "")).strip_edges()
				var hp_mp_mode := clampi(int(cmd.get("hp_mp_mode", 0)), 0, 2)
				battle_manager.call("transform_enemy_by_event", eidx, bid, hp_mp_mode)
			return { "handled": true, "abort_result": "" }

		TYPE_BATTLE_FORCE_ACTION:
			if battle_manager != null and battle_manager.has_method("enqueue_forced_action"):
				var a_team := BattleManager.BATTLE_TEAM_PLAYER if str(cmd.get("actor_team", "enemy")) == "ally" else BattleManager.BATTLE_TEAM_ENEMY
				var a_idx := clampi(int(cmd.get("actor_index", 1)), 1, 10)
				var skid := str(cmd.get("skill_id", "")).strip_edges()
				var tmode_str := str(cmd.get("target_mode", "last_target"))
				var tmode_int := 0
				if tmode_str == "random":
					tmode_int = 1
				elif tmode_str == "index":
					tmode_int = 2
				var tidx := clampi(int(cmd.get("target_index", 1)), 1, 10)
				var tteam_str := str(cmd.get("target_team", "auto"))
				var tteam_int := -1
				if tteam_str == "ally":
					tteam_int = BattleManager.BATTLE_TEAM_PLAYER
				elif tteam_str == "enemy":
					tteam_int = BattleManager.BATTLE_TEAM_ENEMY
				battle_manager.call("enqueue_forced_action", a_team, a_idx, skid, tmode_int, tidx, tteam_int)
			return { "handled": true, "abort_result": "" }

	return { "handled": false, "abort_result": "" }


static func is_state_command_type(cmd_type: String) -> bool:
	return cmd_type in [
		TYPE_FULL_RECOVER,
		TYPE_CHANGE_HP,
		TYPE_CHANGE_MP,
		TYPE_CHANGE_TP,
		TYPE_CHANGE_STATUS,
		TYPE_CHANGE_LEVEL,
		TYPE_CHANGE_EXP,
		TYPE_CHANGE_ITEM,
		TYPE_CHANGE_EQUIPMENT,
		TYPE_CHANGE_SKILL,
		TYPE_CHANGE_PARTY,
		TYPE_SET_FLAG,
		TYPE_SET_INT_VAR,
		TYPE_SET_FLOAT_VAR,
		TYPE_SET_STRING_VAR,
		TYPE_SET_SELF_FLAG,
		TYPE_SET_SELF_INT_VAR,
		TYPE_CHANGE_MENU_ACCESS,
		TYPE_CHANGE_SAVE_ACCESS,
		TYPE_CHANGE_ENCOUNTER_ACCESS,
		TYPE_SET_ESCAPE_LOCATION,
		TYPE_CHANGE_ESCAPE_ACCESS,
		TYPE_CHANGE_TELEPORT_ACCESS,
		TYPE_REGISTER_ENEMY_ENCYCLOPEDIA,
		TYPE_REGISTER_ITEM_ENCYCLOPEDIA,
		TYPE_CHANGE_BATTLE_BGM,
		TYPE_CHANGE_VICTORY_ME,
		TYPE_CHANGE_VICTORY_BGM,
		TYPE_SET_ALLY_LEVEL_CAP,
		TYPE_SET_ENEMY_LEVEL_CAP,
		TYPE_CHANGE_DIFFICULTY,
		TYPE_CHANGE_BATTLE_BACKGROUND,
		TYPE_SET_JOB_UNLOCK_FLAG,
		TYPE_CHANGE_JOB,
		TYPE_CHANGE_JOB_LEVEL,
		TYPE_LOCK_JOB_TAG,
		TYPE_GRANT_FORGED_EQUIP,
		TYPE_NG_PLUS_ITEM_CARRYOVER,
		TYPE_CHANGE_FORMATION_ACCESS,
		TYPE_CHANGE_MAP_NAME_DISPLAY,
		TYPE_CHANGE_TRANSPARENCY,
		TYPE_CHANGE_FOLLOWERS,
		TYPE_CHANGE_GOLD,
		TYPE_CHANGE_NAME,
		TYPE_CHANGE_TITLE,
		TYPE_CHANGE_STAT,
		TYPE_CHANGE_EQUIP,
		TYPE_CONTROL_TIMER,
	]


## 状態・変数・パーティ・セルフ変数操作コマンドをセッションへ即時適用する（UI不要・単体テスト共用）
## event_scope_key が空（＝ゲーム開始時自動実行イベント等）の場合、セルフフラグおよびセルフ通常変数は一切実行しない。
static func apply_state_command(cmd: Dictionary, session: MapRuntimeSession, event_scope_key: String = "") -> void:
	if session == null:
		return
	var t := str(cmd.get("type", ""))
	match t:
		TYPE_FULL_RECOVER:
			session.full_recover_targets(
				str(cmd.get("target_scope", "all")),
				str(cmd.get("actor_id", ""))
			)

		TYPE_CHANGE_HP:
			var amount: int = 0
			if str(cmd.get("operand_type", "const")) == "int_var":
				amount = abs(session.get_int_var(str(cmd.get("var_key", "1"))))
			else:
				amount = abs(int(cmd.get("amount", 0)))
			var delta := amount if str(cmd.get("operation", "sub")) == "add" else -amount
			session.change_hp_targets(
				str(cmd.get("target_scope", "all")),
				str(cmd.get("actor_id", "")),
				delta,
				bool(cmd.get("allow_knockout", false))
			)

		TYPE_CHANGE_MP:
			var amount: int = 0
			if str(cmd.get("operand_type", "const")) == "int_var":
				amount = abs(session.get_int_var(str(cmd.get("var_key", "1"))))
			else:
				amount = abs(int(cmd.get("amount", 0)))
			var delta := amount if str(cmd.get("operation", "add")) == "add" else -amount
			session.change_mp_targets(
				str(cmd.get("target_scope", "all")),
				str(cmd.get("actor_id", "")),
				delta
			)

		TYPE_CHANGE_TP:
			var otype := str(cmd.get("operand_type", "const"))
			var amount: float = 0.0
			if otype == "int_var":
				amount = absf(float(session.get_int_var(str(cmd.get("var_key", "1")))))
			elif otype == "float_var":
				amount = absf(session.get_float_var(str(cmd.get("var_key", "1"))))
			else:
				amount = absf(float(cmd.get("amount", 0.0)))
			var delta := amount if str(cmd.get("operation", "add")) == "add" else -amount
			session.change_tp_targets(
				str(cmd.get("target_scope", "all")),
				str(cmd.get("actor_id", "")),
				delta
			)

		TYPE_CHANGE_STATUS:
			session.change_status_targets(
				str(cmd.get("target_scope", "all")),
				str(cmd.get("actor_id", "")),
				str(cmd.get("status_id", "")),
				str(cmd.get("operation", "add"))
			)

		TYPE_CHANGE_LEVEL:
			var lv_amount: int = 0
			if str(cmd.get("operand_type", "const")) == "int_var":
				lv_amount = abs(session.get_int_var(str(cmd.get("var_key", "1"))))
			else:
				lv_amount = abs(int(cmd.get("amount", 0)))
			var lv_delta := lv_amount if str(cmd.get("operation", "add")) == "add" else -lv_amount
			session.change_level_targets(
				str(cmd.get("target_scope", "all")),
				str(cmd.get("actor_id", "")),
				lv_delta
			)

		TYPE_CHANGE_EXP:
			var exp_amount: int = 0
			if str(cmd.get("operand_type", "const")) == "int_var":
				exp_amount = abs(session.get_int_var(str(cmd.get("var_key", "1"))))
			else:
				exp_amount = abs(int(cmd.get("amount", 0)))
			var exp_delta := exp_amount if str(cmd.get("operation", "add")) == "add" else -exp_amount
			session.change_exp_targets(
				str(cmd.get("target_scope", "all")),
				str(cmd.get("actor_id", "")),
				exp_delta
			)

		TYPE_SET_ALLY_LEVEL_CAP:
			session.set_ally_level_cap(clampi(int(cmd.get("level_cap", 0)), 0, 999))

		TYPE_SET_ENEMY_LEVEL_CAP:
			session.set_enemy_level_cap(clampi(int(cmd.get("level_cap", 0)), 0, 999))

		TYPE_CHANGE_DIFFICULTY:
			session.set_current_difficulty_id(str(cmd.get("difficulty_id", "")))

		TYPE_CHANGE_BATTLE_BACKGROUND:
			session.set_battle_background_override_id(str(cmd.get("battle_background_id", "")))

		TYPE_CHANGE_ITEM:
			var item_amount: int = 0
			if str(cmd.get("operand_type", "const")) == "int_var":
				item_amount = abs(session.get_int_var(str(cmd.get("var_key", "1"))))
			else:
				item_amount = abs(int(cmd.get("amount", 0)))
			var item_delta := item_amount if str(cmd.get("operation", "add")) == "add" else -item_amount
			session.add_item(str(cmd.get("item_id", "")), item_delta)

		TYPE_CHANGE_EQUIPMENT:
			var eq_amount: int = 0
			if str(cmd.get("operand_type", "const")) == "int_var":
				eq_amount = abs(session.get_int_var(str(cmd.get("var_key", "1"))))
			else:
				eq_amount = abs(int(cmd.get("amount", 0)))
			var eq_delta := eq_amount if str(cmd.get("operation", "add")) == "add" else -eq_amount
			session.add_equipment(str(cmd.get("equipment_id", "")), eq_delta)

		TYPE_CHANGE_SKILL:
			session.change_skill_targets(
				str(cmd.get("target_scope", "actor")),
				str(cmd.get("actor_id", "")),
				str(cmd.get("skill_id", "")),
				str(cmd.get("operation", "add"))
			)

		TYPE_CHANGE_PARTY:
			var aid := str(cmd.get("actor_id", ""))
			if str(cmd.get("operation", "add")) == "remove":
				session.remove_party_member(aid)
			else:
				session.add_party_member(aid, bool(cmd.get("initialize", false)))

		TYPE_SET_FLAG:
			var fkey := str(cmd.get("flag_key", "1"))
			var fop := str(cmd.get("operation", "on"))
			if fop == "on":
				session.set_flag(fkey, true)
			elif fop == "off":
				session.set_flag(fkey, false)
			elif fop == "toggle":
				session.toggle_flag(fkey)

		TYPE_SET_INT_VAR:
			var vkey := str(cmd.get("var_key", "1"))
			var vop := str(cmd.get("operation", "set"))
			var otype := str(cmd.get("operand_type", "const"))
			var operand: int = 0
			match otype:
				"int_var":
					operand = session.get_int_var(str(cmd.get("other_var_key", "1")))
				"random":
					var rmin := int(cmd.get("rand_min", 1))
					var rmax := int(cmd.get("rand_max", 10))
					if rmax < rmin:
						var tmp := rmin
						rmin = rmax
						rmax = tmp
					operand = randi_range(rmin, rmax)
				_:
					operand = int(cmd.get("const_value", 0))
			session.operate_int_var(vkey, vop, operand)

		TYPE_SET_FLOAT_VAR:
			var vkey := str(cmd.get("var_key", "1"))
			var vop := str(cmd.get("operation", "set"))
			var otype := str(cmd.get("operand_type", "const"))
			var operand: float = 0.0
			match otype:
				"float_var":
					operand = session.get_float_var(str(cmd.get("other_var_key", "1")))
				"int_var":
					operand = float(session.get_int_var(str(cmd.get("other_var_key", "1"))))
				_:
					operand = float(cmd.get("const_value", 0.0))
			session.operate_float_var(vkey, vop, operand)

		TYPE_SET_STRING_VAR:
			var vkey := str(cmd.get("var_key", "1"))
			var vop := str(cmd.get("operation", "set"))
			var otype := str(cmd.get("operand_type", "const"))
			var operand: String = ""
			match otype:
				"string_var":
					operand = session.get_string_var(str(cmd.get("other_var_key", "1")))
				"int_var":
					operand = str(session.get_int_var(str(cmd.get("other_var_key", "1"))))
				"float_var":
					operand = str(session.get_float_var(str(cmd.get("other_var_key", "1"))))
				_:
					operand = str(cmd.get("const_value", ""))
			session.operate_string_var(vkey, vop, operand)

		TYPE_SET_SELF_FLAG:
			# ゲーム開始時自動実行イベント（event_scope_key 空）では何も実行しない
			if event_scope_key.strip_edges().is_empty():
				return
			var slot := int(cmd.get("slot", 1))
			var sop := str(cmd.get("operation", "on"))
			if sop == "on":
				session.set_self_flag(event_scope_key, slot, true)
			elif sop == "off":
				session.set_self_flag(event_scope_key, slot, false)
			elif sop == "toggle":
				session.toggle_self_flag(event_scope_key, slot)

		TYPE_SET_SELF_INT_VAR:
			# ゲーム開始時自動実行イベント（event_scope_key 空）では何も実行しない
			if event_scope_key.strip_edges().is_empty():
				return
			var slot := int(cmd.get("slot", 1))
			var vop := str(cmd.get("operation", "set"))
			var otype := str(cmd.get("operand_type", "const"))
			var operand: int = 0
			match otype:
				"int_var":
					operand = session.get_int_var(str(cmd.get("other_var_key", "1")))
				"self_int_var":
					operand = session.get_self_int_var(event_scope_key, int(cmd.get("other_self_slot", 1)))
				"random":
					var rmin := int(cmd.get("rand_min", 1))
					var rmax := int(cmd.get("rand_max", 10))
					if rmax < rmin:
						var tmp := rmin
						rmin = rmax
						rmax = tmp
					operand = randi_range(rmin, rmax)
				_:
					operand = int(cmd.get("const_value", 0))
			session.operate_self_int_var(event_scope_key, slot, vop, operand)

		TYPE_CHANGE_MENU_ACCESS:
			session.set_system_restriction("menu", not bool(cmd.get("enabled", true)))

		TYPE_CHANGE_SAVE_ACCESS:
			session.set_system_restriction("save", not bool(cmd.get("enabled", true)))

		TYPE_CHANGE_ENCOUNTER_ACCESS:
			session.set_system_restriction("encounter", not bool(cmd.get("enabled", true)))

		TYPE_SET_ESCAPE_LOCATION:
			session.set_escape_location_id(str(cmd.get("location_id", "")))

		TYPE_CHANGE_ESCAPE_ACCESS:
			session.set_escape_permission(int(cmd.get("permission", 0)))

		TYPE_CHANGE_TELEPORT_ACCESS:
			session.set_teleport_allowed(bool(cmd.get("enabled", true)))

		TYPE_REGISTER_ENEMY_ENCYCLOPEDIA:
			var bid := str(cmd.get("battler_id", ""))
			if str(cmd.get("operation", "register")) == "remove":
				session.unregister_enemy_encyclopedia(bid)
			else:
				session.register_enemy_encyclopedia(bid)

		TYPE_REGISTER_ITEM_ENCYCLOPEDIA:
			var ekind := "equipment" if str(cmd.get("entry_kind", "item")) == "equipment" else "item"
			var eid := str(cmd.get("entry_id", ""))
			if str(cmd.get("operation", "register")) == "remove":
				session.unregister_item_encyclopedia(ekind, eid)
			else:
				session.register_item_encyclopedia(ekind, eid)

		TYPE_CHANGE_BATTLE_BGM:
			session.current_battle_bgm_id = str(cmd.get("audio_id", ""))

		TYPE_CHANGE_VICTORY_ME:
			session.current_victory_me_id = str(cmd.get("audio_id", ""))

		TYPE_CHANGE_VICTORY_BGM:
			session.current_victory_bgm_id = str(cmd.get("audio_id", ""))

		TYPE_SET_JOB_UNLOCK_FLAG:
			session.set_job_unlock_flag(str(cmd.get("job_id", "")), bool(cmd.get("enabled", true)))

		TYPE_CHANGE_JOB:
			session.change_actor_jobs(str(cmd.get("actor_id", "")), cmd.get("job_ids", []), false)

		TYPE_CHANGE_JOB_LEVEL:
			session.change_actor_job_levels(
				str(cmd.get("actor_id", "")),
				cmd.get("job_ids", []),
				int(cmd.get("target_level", 1)),
				str(cmd.get("operation", "set"))
			)

		TYPE_LOCK_JOB_TAG:
			session.lock_actor_job_tag(
				str(cmd.get("actor_id", "")),
				str(cmd.get("class_tag", "")),
				bool(cmd.get("locked", true))
			)

		TYPE_GRANT_FORGED_EQUIP:
			session.grant_forged_equipment(
				str(cmd.get("equipment_id", "")),
				clampi(int(cmd.get("equip_level", 0)), 0, 999),
				clampi(int(cmd.get("affix_count", 0)), 0, 6)
			)

		TYPE_NG_PLUS_ITEM_CARRYOVER:
			session.execute_new_game_plus_item_carryover()

		TYPE_CHANGE_FORMATION_ACCESS:
			session.set_system_restriction("formation", not bool(cmd.get("enabled", true)))

		TYPE_CHANGE_MAP_NAME_DISPLAY:
			session.set_map_name_display_enabled(bool(cmd.get("enabled", true)))

		TYPE_CHANGE_TRANSPARENCY:
			session.set_player_transparent(bool(cmd.get("enabled", false)))

		TYPE_CHANGE_FOLLOWERS:
			session.set_followers_enabled(bool(cmd.get("enabled", true)))

		TYPE_CHANGE_GOLD:
			var gold_amount: int = 0
			if str(cmd.get("operand_type", "const")) == "int_var":
				gold_amount = abs(session.get_int_var(str(cmd.get("var_key", "1"))))
			else:
				gold_amount = abs(int(cmd.get("amount", 0)))
			var gold_delta := gold_amount if str(cmd.get("operation", "add")) == "add" else -gold_amount
			session.add_gold(gold_delta)

		TYPE_CHANGE_NAME:
			var target_aid := session.resolve_ally_actor_id_by_ref(
				str(cmd.get("actor_source_type", "actor")),
				str(cmd.get("actor_id", "")),
				str(cmd.get("actor_var_key", "1"))
			)
			if target_aid.is_empty():
				return
			var new_name := session.get_string_var(str(cmd.get("value_var_key", "1"))) if str(cmd.get("value_source_type", "const")) == "string_var" else str(cmd.get("value", ""))
			if not new_name.is_empty():
				session.set_actor_current_name(target_aid, new_name)

		TYPE_CHANGE_TITLE:
			var target_aid := session.resolve_ally_actor_id_by_ref(
				str(cmd.get("actor_source_type", "actor")),
				str(cmd.get("actor_id", "")),
				str(cmd.get("actor_var_key", "1"))
			)
			if target_aid.is_empty():
				return
			var new_title := session.get_string_var(str(cmd.get("value_var_key", "1"))) if str(cmd.get("value_source_type", "const")) == "string_var" else str(cmd.get("value", ""))
			session.set_actor_current_title(target_aid, new_title)

		TYPE_CHANGE_STAT:
			var stat_amount: int = 0
			if str(cmd.get("operand_type", "const")) == "int_var":
				stat_amount = abs(session.get_int_var(str(cmd.get("var_key", "1"))))
			else:
				stat_amount = abs(int(cmd.get("amount", 0)))
			var stat_delta := stat_amount if str(cmd.get("operation", "add")) == "add" else -stat_amount
			stat_delta = clampi(stat_delta, -999999, 999999)
			session.change_stat_targets(
				str(cmd.get("target_scope", "all")),
				str(cmd.get("actor_id", "")),
				str(cmd.get("stat_key", "attack")),
				stat_delta
			)

		TYPE_CHANGE_EQUIP:
			session.change_actor_equipment_by_event(
				str(cmd.get("actor_id", "")),
				str(cmd.get("slot_id", "")),
				str(cmd.get("equipment_id", ""))
			)

		TYPE_CONTROL_TIMER:
			if str(cmd.get("operation", "start")) == "stop":
				session.stop_timer()
			else:
				session.start_timer(
					clampi(int(cmd.get("minutes", 0)), 0, 99),
					clampi(int(cmd.get("seconds", 0)), 0, 59)
				)


static func is_self_scoped_condition(cmd: Dictionary) -> bool:
	var ctype := str(cmd.get("condition_type", "flag"))
	if ctype == "self_flag" or ctype == "self_int_var":
		return true
	if str(cmd.get("rhs_type", "const")) == "self_int_var":
		return true
	return false


## 条件分岐コマンドの条件式を評価して真偽を返す（UI不要・単体テスト共用）
static func evaluate_condition(cmd: Dictionary, session: MapRuntimeSession, event_scope_key: String = "") -> bool:
	if session == null:
		return false
	var ctype := str(cmd.get("condition_type", "flag"))
	var op := str(cmd.get("op", "=="))
	match ctype:
		"flag":
			var actual := session.get_flag(str(cmd.get("flag_key", "1")))
			var expected := bool(cmd.get("expected_flag", true))
			return actual == expected

		"int_var":
			var lhs: int = session.get_int_var(str(cmd.get("var_key", "1")))
			var rhs: int = session.get_int_var(str(cmd.get("rhs_var_key", "2"))) if str(cmd.get("rhs_type", "const")) == "int_var" else int(cmd.get("int_value", 0))
			return _compare_int(lhs, op, rhs)

		"float_var":
			var lhs: float = session.get_float_var(str(cmd.get("var_key", "1")))
			var rhs: float = session.get_float_var(str(cmd.get("rhs_var_key", "2"))) if str(cmd.get("rhs_type", "const")) == "float_var" else float(cmd.get("float_value", 0.0))
			return _compare_float(lhs, op, rhs)

		"string_var":
			var lhs: String = session.get_string_var(str(cmd.get("var_key", "1")))
			var rhs: String = session.get_string_var(str(cmd.get("rhs_var_key", "2"))) if str(cmd.get("rhs_type", "const")) == "string_var" else str(cmd.get("string_value", ""))
			return _compare_string(lhs, op, rhs)

		"self_flag":
			if event_scope_key.strip_edges().is_empty():
				return false
			var actual := session.get_self_flag(event_scope_key, int(cmd.get("self_slot", 1)))
			var expected := bool(cmd.get("expected_flag", true))
			return actual == expected

		"self_int_var":
			if event_scope_key.strip_edges().is_empty():
				return false
			var lhs: int = session.get_self_int_var(event_scope_key, int(cmd.get("self_slot", 1)))
			var rtype := str(cmd.get("rhs_type", "const"))
			var rhs: int = int(cmd.get("int_value", 0))
			if rtype == "int_var":
				rhs = session.get_int_var(str(cmd.get("rhs_var_key", "2")))
			elif rtype == "self_int_var":
				rhs = session.get_self_int_var(event_scope_key, int(cmd.get("rhs_self_slot", 2)))
			return _compare_int(lhs, op, rhs)

		"item_count":
			var kind := str(cmd.get("item_kind", "item"))
			var iid := str(cmd.get("item_id", ""))
			var owned: int = session.get_equipment_count(iid) if kind == "equipment" else session.get_item_count(iid)
			var target_count: int = int(cmd.get("count_value", 1))
			return _compare_int(owned, op, target_count)

		"gold":
			return _compare_int(session.gold, op, int(cmd.get("gold_value", 0)))

		"actor_stat":
			var member := session.find_party_member(str(cmd.get("actor_id", "")))
			if member == null:
				return false
			var stat_key := str(cmd.get("stat_key", "level"))
			var actual_val := session.get_member_stat_value(member, stat_key)
			var target_val := float(cmd.get("stat_value", 1.0))
			return _compare_float(actual_val, op, target_val)

	return false


static func _compare_int(lhs: int, op: String, rhs: int) -> bool:
	match op:
		"==":
			return lhs == rhs
		"!=":
			return lhs != rhs
		">=":
			return lhs >= rhs
		"<=":
			return lhs <= rhs
		">":
			return lhs > rhs
		"<":
			return lhs < rhs
	return false


static func _compare_float(lhs: float, op: String, rhs: float) -> bool:
	const EPS := 1e-6
	match op:
		"==":
			return absf(lhs - rhs) <= EPS
		"!=":
			return absf(lhs - rhs) > EPS
		">=":
			return lhs + EPS >= rhs
		"<=":
			return lhs - EPS <= rhs
		">":
			return lhs - EPS > rhs
		"<":
			return lhs + EPS < rhs
	return false


static func _compare_string(lhs: String, op: String, rhs: String) -> bool:
	match op:
		"==":
			return lhs == rhs
		"!=":
			return lhs != rhs
		"contains":
			return lhs.contains(rhs)
		"starts_with":
			return lhs.begins_with(rhs)
		"ends_with":
			return lhs.ends_with(rhs)
	return false
