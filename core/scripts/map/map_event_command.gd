extends RefCounted
class_name MapEventCommand

const _ScreenTransitionHelper := preload("res://core/scripts/common/screen_transition_helper.gd")

## マップイベントコマンドの定義・生成・評価・要約表示を担うユーティリティクラス。
## 全20種のイベントコマンドを Dictionary ベースで扱い、.tres リソースへの保存・ネスト分岐に完全対応する。

const TYPE_SHOW_TEXT := "show_text"
const TYPE_SHOW_CHOICES := "show_choices"
const TYPE_INPUT_NUMBER := "input_number"
const TYPE_SELECT_ITEM := "select_item"
const TYPE_SCROLL_TEXT := "scroll_text"
const TYPE_BATTLE := "battle"
const TYPE_SHOP := "shop"
const TYPE_BANK := "bank"
const TYPE_ITEM_STORAGE := "item_storage"
const TYPE_OPEN_MENU := "open_menu"
const TYPE_CHANGE_MENU_ACCESS := "change_menu_access"
const TYPE_CHANGE_SAVE_ACCESS := "change_save_access"
const TYPE_CHANGE_ENCOUNTER_ACCESS := "change_encounter_access"
const TYPE_EXECUTE_TELEPORT := "execute_teleport"
const TYPE_EXECUTE_PARTY_FORMATION := "execute_party_formation"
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
const TYPE_CHANGE_MASTERY := "change_mastery"
const TYPE_SET_SKILL_SLOT := "set_skill_slot"
const TYPE_CHANGE_ACTOR_EQUIP_LOCK := "change_actor_equip_lock"
const TYPE_GRANT_RANDOM_ITEM := "grant_random_item"
const TYPE_STASH_INVENTORY := "stash_inventory"
const TYPE_RESTORE_INVENTORY := "restore_inventory"
const TYPE_OPEN_JOB_SCREEN := "open_job_screen"
const TYPE_CHANGE_PARTY := "change_party"
const TYPE_SET_FLAG := "set_flag"
const TYPE_SET_INT_VAR := "set_int_var"
const TYPE_SET_FLOAT_VAR := "set_float_var"
const TYPE_SET_STRING_VAR := "set_string_var"
const TYPE_SET_SELF_FLAG := "set_self_flag"
const TYPE_SET_SELF_INT_VAR := "set_self_int_var"
const TYPE_SET_INT_VAR_PLUS := "set_int_var_plus"
const TYPE_SET_FLOAT_VAR_PLUS := "set_float_var_plus"
const TYPE_SET_STRING_VAR_PLUS := "set_string_var_plus"
const TYPE_CONDITIONAL_BRANCH := "conditional_branch"
const TYPE_LOOP := "loop"
const TYPE_BREAK_LOOP := "break_loop"
const TYPE_EXIT_EVENT := "exit_event"
const TYPE_LABEL := "label"
const TYPE_JUMP_TO_LABEL := "jump_to_label"
const TYPE_TRANSFER_PLAYER := "transfer_player"
const TYPE_SET_VEHICLE_LOCATION := "set_vehicle_location"
const TYPE_VEHICLE_BOARDING := "vehicle_boarding"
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
const TYPE_CHANGE_ACTOR_FORMATION_LOCK := "change_actor_formation_lock"
const TYPE_CHANGE_MAP_NAME_DISPLAY := "change_map_name_display"
const TYPE_CHANGE_TRANSPARENCY := "change_transparency"
const TYPE_CHANGE_FOLLOWERS := "change_followers"
const TYPE_ERASE_EVENT := "erase_event"
const TYPE_OPEN_SAVE := "open_save"
const TYPE_AUTO_SAVE := "auto_save"
const TYPE_OPERATE_SAVE_DATA := "operate_save_data"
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
const TYPE_CHANGE_TILESET := "change_tileset"
const TYPE_GET_LOCATION_INFO := "get_location_info"
const TYPE_CHANGE_WINDOW_SKIN := "change_window_skin"
const TYPE_CHANGE_ACTOR_GRAPHIC := "change_actor_graphic"
const TYPE_CHANGE_VEHICLE_GRAPHIC := "change_vehicle_graphic"
const TYPE_SET_EVENT_LOCATION := "set_event_location"
const TYPE_SET_MOVE_ROUTE := "set_move_route"
const TYPE_GATHER_FOLLOWERS := "gather_followers"
const TYPE_SCROLL_MAP := "scroll_map"
const TYPE_CHANGE_PANORAMA := "change_panorama"
const TYPE_CHANGE_FOG := "change_fog"
const TYPE_SET_WEATHER := "set_weather"
const TYPE_FADEOUT_SCREEN := "fadeout_screen"
const TYPE_FADEIN_SCREEN := "fadein_screen"
const TYPE_TINT_SCREEN := "tint_screen"
const TYPE_FLASH_SCREEN := "flash_screen"
const TYPE_SHAKE_SCREEN := "shake_screen"
const TYPE_SHOW_PICTURE := "show_picture"
const TYPE_MOVE_PICTURE := "move_picture"
const TYPE_ROTATE_PICTURE := "rotate_picture"
const TYPE_TINT_PICTURE := "tint_picture"
const TYPE_ERASE_PICTURE := "erase_picture"
const TYPE_ENABLE_PICTURE_MASK := "enable_picture_mask"
const TYPE_SHOW_MASK := "show_mask"
const TYPE_CLEAR_MASK := "clear_mask"
const TYPE_PLAY_MAP_BGM := "play_map_bgm"
const TYPE_QUICK_NOTICE := "quick_notice"
const TYPE_RECOLLECTION_EFFECT := "recollection_effect"
const TYPE_LETTERBOX_EFFECT := "letterbox_effect"
const TYPE_MAP_LIGHT := "map_light"
const TYPE_SHOW_ANIMATION := "show_animation"
const TYPE_BATTLE_SHOW_ANIMATION := "battle_show_animation"

const TEXT_SOURCE_MODE_OPTIONS: Array[Dictionary] = [
	{ "id": "direct", "label": "文字列を直接指定" },
	{ "id": "string_var", "label": "文字列変数名を参照" },
]

const CINEMA_ACTION_OPTIONS: Array[Dictionary] = [
	{ "id": "show", "label": "表示" },
	{ "id": "hide", "label": "消去" },
]

const MAP_LIGHT_MODE_OPTIONS: Array[Dictionary] = [
	{ "id": "init", "label": "明かり初期化" },
	{ "id": "base", "label": "明かり下地" },
	{ "id": "add", "label": "明かり追加" },
]

const MAP_LIGHT_BASE_OPTIONS: Array[Dictionary] = [
	{ "id": "black", "label": "画面を真っ黒にする" },
	{ "id": "dark", "label": "画面を暗くする" },
	{ "id": "reset", "label": "元に戻す" },
]

const MAP_LIGHT_TARGET_OPTIONS: Array[Dictionary] = [
	{ "id": "player", "label": "プレイヤー" },
	{ "id": "this_event", "label": "このイベント" },
	{ "id": "event_id", "label": "指定のイベントID" },
]

const MAP_LIGHT_RADIUS_MIN := 1
const MAP_LIGHT_RADIUS_MAX := 13


static func clamp_light_radius(radius_tiles: int) -> int:
	return clampi(radius_tiles, MAP_LIGHT_RADIUS_MIN, MAP_LIGHT_RADIUS_MAX)


## 直接指定または文字列変数名参照から表示文字列を解決する共通関数。
static func resolve_text_or_string_var(text_val: String, mode: String, var_key: String, session: MapRuntimeSession) -> String:
	if mode == "string_var":
		if session == null:
			return ""
		var resolved_key := var_key.strip_edges()
		if resolved_key.is_empty():
			return ""
		return session.get_string_var(resolved_key)
	return text_val

const MAP_ANIM_POINT_MODE_OPTIONS: Array[Dictionary] = [
	{ "id": "player", "label": "プレイヤー" },
	{ "id": "this_event", "label": "このイベント" },
	{ "id": "event_id", "label": "イベントID指定" },
	{ "id": "screen_center", "label": "画面中央" },
	{ "id": "direct", "label": "直接座標指定 (X, Y)" },
	{ "id": "variable", "label": "変数で座標指定" },
	{ "id": "same_as_start", "label": "始点と同じ" },
	{ "id": "same_as_mid", "label": "中間点と同じ" },
]

const BATTLE_ANIM_POINT_MODE_OPTIONS: Array[Dictionary] = [
	{ "id": "battler", "label": "バトラー指定" },
	{ "id": "screen_center", "label": "画面中央" },
	{ "id": "direct", "label": "直接座標指定 (X, Y)" },
	{ "id": "variable", "label": "変数で座標指定" },
	{ "id": "same_as_start", "label": "始点と同じ" },
	{ "id": "same_as_mid", "label": "中間点と同じ" },
]

const ANIM_ANCHOR_POS_OPTIONS: Array[Dictionary] = [
	{ "id": AnimationPartData.ANIM_ANCHOR_CENTER, "label": "中央" },
	{ "id": AnimationPartData.ANIM_ANCHOR_HEAD, "label": "頭上" },
	{ "id": AnimationPartData.ANIM_ANCHOR_FEET, "label": "足元" },
]

const EVENT_LOCATION_MODE_OPTIONS: Array[Dictionary] = [
	{ "id": "direct", "label": "直接指定" },
	{ "id": "variable", "label": "変数で指定" },
	{ "id": "swap", "label": "他のイベントと交換" },
]

const MOVE_ROUTE_TARGET_PLAYER := "player"
const MOVE_ROUTE_TARGET_THIS_EVENT := "this_event"
const MOVE_ROUTE_TARGET_EVENT_ID := "event_id"

const MOVE_ROUTE_TARGET_OPTIONS: Array[Dictionary] = [
	{ "id": MOVE_ROUTE_TARGET_PLAYER, "label": "プレイヤー" },
	{ "id": MOVE_ROUTE_TARGET_THIS_EVENT, "label": "このイベント" },
	{ "id": MOVE_ROUTE_TARGET_EVENT_ID, "label": "イベントIDを参照" },
]

const MOVE_ROUTE_ACTION_LIST: Array[Dictionary] = [
	{ "code": "move_down", "label": "下へ移動" },
	{ "code": "move_left", "label": "左へ移動" },
	{ "code": "move_right", "label": "右へ移動" },
	{ "code": "move_up", "label": "上へ移動" },
	{ "code": "move_random", "label": "ランダムに移動" },
	{ "code": "move_toward_player", "label": "プレイヤーに近づく" },
	{ "code": "move_away_from_player", "label": "プレイヤーから遠ざかる" },
	{ "code": "move_forward", "label": "一歩前進" },
	{ "code": "move_backward", "label": "一歩後退" },
	{ "code": "turn_down", "label": "下を向く" },
	{ "code": "turn_left", "label": "左を向く" },
	{ "code": "turn_right", "label": "右を向く" },
	{ "code": "turn_up", "label": "上を向く" },
	{ "code": "turn_90_left", "label": "左に90度回転" },
	{ "code": "turn_90_right", "label": "右に90度回転" },
	{ "code": "turn_180", "label": "180度回転" },
	{ "code": "turn_90_random", "label": "左か右に90度回転" },
	{ "code": "turn_random", "label": "ランダムに方向転換" },
	{ "code": "turn_toward_player", "label": "プレイヤーの方を向く" },
	{ "code": "turn_away_from_player", "label": "プレイヤーの逆を向く" },
	{ "code": "self_flag_on", "label": "セルフフラグON (1〜5)" },
	{ "code": "self_flag_off", "label": "セルフフラグOFF (1〜5)" },
	{ "code": "change_speed", "label": "移動速度の変更" },
	{ "code": "change_frequency", "label": "移動頻度の変更" },
	{ "code": "change_opacity", "label": "不透明度の変更" },
	{ "code": "play_se", "label": "SEの再生" },
]

const SCROLL_DIRECTION_OPTIONS: Array[Dictionary] = [
	{ "id": 0, "label": "下" },
	{ "id": 1, "label": "左" },
	{ "id": 2, "label": "右" },
	{ "id": 3, "label": "上" },
]

const ACTOR_GRAPHIC_SLOT_OPTIONS: Array[Dictionary] = [
	{ "id": "walk_graphic_path", "label": "歩行画像 (graphics/charachip)" },
	{ "id": "map_face_id", "label": "マップ顔画像 (顔画像DB)" },
	{ "id": "battle_face_id", "label": "戦闘顔画像 (顔画像DB)" },
	{ "id": "status_portrait_path", "label": "立ち絵・ステータス (graphics/charapic)" },
	{ "id": "cutin_graphic_path", "label": "立ち絵・カットイン (graphics/charapic)" },
]

const LOCATION_INFO_TYPE_OPTIONS: Array[Dictionary] = [
	{ "id": "terrain_tag", "label": "地形タグ" },
	{ "id": "background_tag", "label": "背景タグ" },
	{ "id": "event_id", "label": "イベントID" },
	{ "id": "layer1_tile_id", "label": "レイヤー1 タイルID" },
	{ "id": "layer2_tile_id", "label": "レイヤー2 タイルID" },
	{ "id": "layer3_tile_id", "label": "レイヤー3 タイルID" },
	{ "id": "region", "label": "リージョン" },
]

const LOCATION_COORD_MODE_OPTIONS: Array[Dictionary] = [
	{ "id": "direct", "label": "直接指定" },
	{ "id": "variable", "label": "変数で指定" },
]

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

const FORCE_ACTION_KIND_OPTIONS: Array[Dictionary] = [
	{ "id": "0", "label": "通常攻撃" }, # EnemyActionPattern.ENEMY_ACTION_ATTACK
	{ "id": "1", "label": "スキル" },   # EnemyActionPattern.ENEMY_ACTION_SKILL
	{ "id": "2", "label": "待機" },     # EnemyActionPattern.ENEMY_ACTION_WAIT
	{ "id": "3", "label": "防御" },     # EnemyActionPattern.ENEMY_ACTION_DEFENSE
	{ "id": "4", "label": "逃げる" },   # EnemyActionPattern.ENEMY_ACTION_ESCAPE (敵のみ)
	{ "id": "5", "label": "仲間を呼ぶ" }, # EnemyActionPattern.ENEMY_ACTION_SUMMON (敵のみ)
	{ "id": "6", "label": "変身" },     # EnemyActionPattern.ENEMY_ACTION_TRANSFORM (敵のみ)
]

## 戦闘行動の強制コマンドの action_kind を後方互換込みで解決する
static func resolve_force_action_kind(cmd: Dictionary) -> int:
	if cmd.has("action_kind"):
		return clampi(int(cmd.get("action_kind", EnemyActionPattern.ENEMY_ACTION_ATTACK)), EnemyActionPattern.ENEMY_ACTION_ATTACK, EnemyActionPattern.ENEMY_ACTION_TRANSFORM)
	var skid := str(cmd.get("skill_id", "")).strip_edges()
	return EnemyActionPattern.ENEMY_ACTION_SKILL if not skid.is_empty() else EnemyActionPattern.ENEMY_ACTION_ATTACK

static func is_enemy_only_force_action_kind(kind: int) -> bool:
	return kind == EnemyActionPattern.ENEMY_ACTION_ESCAPE or kind == EnemyActionPattern.ENEMY_ACTION_SUMMON or kind == EnemyActionPattern.ENEMY_ACTION_TRANSFORM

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
	{ "id": 2, "label": "暗くする" },
	{ "id": 3, "label": "ノベル風" },
]

const BATTLE_TROOP_MAP_ENCOUNTER := "__map_encounter__"

const RATE_SOURCE_OPTIONS: Array[Dictionary] = [
	{ "id": "percent", "label": "割合の直接指定 (%)" },
	{ "id": "float_var", "label": "小数点変数で指定 (1.0=100%)" },
]

## コマンド辞書の倍率設定（割合% 直接指定 or 小数点変数指定）を 0.0 以上の倍率値（1.0 = 100%）へ解決する
static func resolve_rate_multiplier(
		cmd: Dictionary,
		mode_key: String,
		percent_key: String,
		var_key_name: String,
		session: MapRuntimeSession,
		default_percent: float = 100.0) -> float:
	var mode := str(cmd.get(mode_key, "percent")).strip_edges()
	if mode == "float_var":
		if session != null:
			return maxf(0.0, session.get_float_var(str(cmd.get(var_key_name, "1"))))
		return maxf(0.0, default_percent / 100.0)
	return maxf(0.0, float(cmd.get(percent_key, default_percent)) / 100.0)

const TRANSFER_DIRECTION_OPTIONS: Array[Dictionary] = [
	{ "id": -1, "label": "そのまま（維持）" },
	{ "id": 0, "label": "下" },
	{ "id": 1, "label": "左" },
	{ "id": 2, "label": "右" },
	{ "id": 3, "label": "上" },
]

static func get_transfer_fade_options() -> Array[Dictionary]:
	return _ScreenTransitionHelper.TRANSITION_OPTIONS

const STAFF_ROLL_SKIP_OPTIONS: Array[Dictionary] = [
	{ "id": 0, "label": "スキップ禁止" },
	{ "id": 1, "label": "早送り（決定/クリック長押し）" },
	{ "id": 2, "label": "ゆっくり消えてスキップ" },
]

const STAFF_ROLL_AFTER_OPTIONS: Array[Dictionary] = [
	{ "id": 0, "label": "終了後続行（通常イベントへ戻る）" },
	{ "id": 1, "label": "終了後ゲーム側タイトルへ" },
]

const SHOP_CURRENCY_TYPE_OPTIONS: Array[Dictionary] = [
	{ "id": "gold", "label": "所持金 (G)" },
	{ "id": "var_1", "label": "変数通貨 1" },
	{ "id": "var_2", "label": "変数通貨 2" },
	{ "id": "var_3", "label": "変数通貨 3" },
	{ "id": "item_1", "label": "アイテム通貨 1" },
	{ "id": "item_2", "label": "アイテム通貨 2" },
	{ "id": "item_3", "label": "アイテム通貨 3" },
]

static func get_shop_currency_label(currency_type: String) -> String:
	var c := currency_type.strip_edges().to_lower()
	for opt: Dictionary in SHOP_CURRENCY_TYPE_OPTIONS:
		if str(opt["id"]) == c:
			return str(opt["label"])
	return "所持金 (G)"

const ACCESS_PERMISSION_OPTIONS: Array[Dictionary] = [
	{ "id": "deny", "label": "禁止" },
	{ "id": "allow", "label": "許可（デフォルト）" },
]

const ESCAPE_PERMISSION_OPTIONS: Array[Dictionary] = [
	{ "id": 0, "label": "禁止（デフォルト）" },
	{ "id": 1, "label": "許可（テレポート禁止）" },
	{ "id": 2, "label": "許可" },
]

const SAVE_DATA_TARGET_OPTIONS: Array[Dictionary] = [
	{ "id": "slot", "label": "通常セーブスロット" },
	{ "id": "extra", "label": "エクストラセーブ (system_save.json)" },
]

const SAVE_DATA_OP_OPTIONS: Array[Dictionary] = [
	{ "id": "flag", "label": "フラグの操作 (ON/OFF)" },
	{ "id": "int_var", "label": "通常変数の操作 (整数)" },
	{ "id": "float_var", "label": "小数点変数の操作 (小数)" },
	{ "id": "string_var", "label": "文字列変数の操作" },
]

const VEHICLE_TYPE_OPTIONS: Array[Dictionary] = [
	{ "id": "ship", "label": "海上船" },
	{ "id": "airship", "label": "飛行船" },
]

const VEHICLE_LOCATION_MODE_OPTIONS: Array[Dictionary] = [
	{ "id": "direct", "label": "直接設定" },
	{ "id": "variable", "label": "変数設定" },
	{ "id": "remove", "label": "配置を削除" },
]

const ESCAPE_LOCATION_MODE_OPTIONS: Array[Dictionary] = [
	{ "id": "direct", "label": "直接設定" },
	{ "id": "variable", "label": "変数設定" },
	{ "id": "remove", "label": "設定を解除" },
]

const COMMAND_TYPE_LIST: Array[Dictionary] = [
	{ "type": TYPE_SHOW_TEXT, "label": "文章の表示" },
	{ "type": TYPE_SHOW_CHOICES, "label": "選択肢" },
	{ "type": TYPE_INPUT_NUMBER, "label": "数値入力の処理" },
	{ "type": TYPE_SELECT_ITEM, "label": "アイテム選択の処理" },
	{ "type": TYPE_SCROLL_TEXT, "label": "文章のスクロール表示" },
	{ "type": TYPE_QUICK_NOTICE, "label": "クイック通知" },
	{ "type": TYPE_SET_FLAG, "label": "フラグの操作 (ON/OFF)" },
	{ "type": TYPE_SET_INT_VAR, "label": "通常変数の操作 (整数)" },
	{ "type": TYPE_SET_FLOAT_VAR, "label": "小数点変数の操作 (小数)" },
	{ "type": TYPE_SET_STRING_VAR, "label": "文字列変数の操作" },
	{ "type": TYPE_SET_SELF_FLAG, "label": "セルフフラグの操作 (1〜5)" },
	{ "type": TYPE_SET_SELF_INT_VAR, "label": "セルフ通常変数の操作 (1〜5)" },
	{ "type": TYPE_SET_INT_VAR_PLUS, "label": "通常変数の操作＋" },
	{ "type": TYPE_SET_FLOAT_VAR_PLUS, "label": "小数点変数の操作＋" },
	{ "type": TYPE_SET_STRING_VAR_PLUS, "label": "文字列変数の操作＋" },
	{ "type": TYPE_CONTROL_TIMER, "label": "タイマーの操作" },
	{ "type": TYPE_CONDITIONAL_BRANCH, "label": "条件分岐" },
	{ "type": TYPE_LOOP, "label": "ループ" },
	{ "type": TYPE_BREAK_LOOP, "label": "ループの中断" },
	{ "type": TYPE_EXIT_EVENT, "label": "イベント処理の中断" },
	{ "type": TYPE_CALL_COMMON_EVENT, "label": "コモンイベント" },
	{ "type": TYPE_LABEL, "label": "ラベル" },
	{ "type": TYPE_JUMP_TO_LABEL, "label": "ラベルジャンプ" },
	{ "type": TYPE_COMMENT, "label": "コメント文" },
	{ "type": TYPE_CHANGE_GOLD, "label": "所持金の増減" },
	{ "type": TYPE_CHANGE_ITEM, "label": "アイテムの増減" },
	{ "type": TYPE_GRANT_RANDOM_ITEM, "label": "アイテムのランダム獲得" },
	{ "type": TYPE_CHANGE_EQUIPMENT, "label": "装備の増減" },
	{ "type": TYPE_GRANT_FORGED_EQUIP, "label": "錬成装備入手" },
	{ "type": TYPE_STASH_INVENTORY, "label": "アイテムの退避" },
	{ "type": TYPE_RESTORE_INVENTORY, "label": "アイテムの復元" },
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
	{ "type": TYPE_CHANGE_STAT, "label": "能力値の増減" },
	{ "type": TYPE_CHANGE_MASTERY, "label": "極意強化の増減" },
	{ "type": TYPE_CHANGE_SKILL, "label": "スキルの増減" },
	{ "type": TYPE_SET_SKILL_SLOT, "label": "スキルのセット" },
	{ "type": TYPE_CHANGE_ACTOR_EQUIP_LOCK, "label": "味方の装備変更の個別禁止" },
	{ "type": TYPE_CHANGE_EQUIP, "label": "装備の変更" },
	{ "type": TYPE_CHANGE_NAME, "label": "名前の変更" },
	{ "type": TYPE_CHANGE_ACTOR_FORMATION_LOCK, "label": "味方の並び替えの個別禁止" },
	{ "type": TYPE_SET_JOB_UNLOCK_FLAG, "label": "職業転職許可フラグ操作" },
	{ "type": TYPE_CHANGE_JOB, "label": "職業の変更" },
	{ "type": TYPE_CHANGE_JOB_LEVEL, "label": "職業レベルの操作" },
	{ "type": TYPE_LOCK_JOB_TAG, "label": "職業タグのロック" },
	{ "type": TYPE_CHANGE_TITLE, "label": "肩書きの変更" },
	{ "type": TYPE_TRANSFER_PLAYER, "label": "場所移動" },
	{ "type": TYPE_SET_VEHICLE_LOCATION, "label": "乗り物の位置設定" },
	{ "type": TYPE_SET_EVENT_LOCATION, "label": "イベントの位置設定" },
	{ "type": TYPE_SCROLL_MAP, "label": "マップのスクロール" },
	{ "type": TYPE_SET_MOVE_ROUTE, "label": "移動ルートの設定" },
	{ "type": TYPE_VEHICLE_BOARDING, "label": "乗り物の乗降" },
	{ "type": TYPE_CHANGE_TRANSPARENCY, "label": "透明状態の変更" },
	{ "type": TYPE_CHANGE_FOLLOWERS, "label": "隊列歩行の変更" },
	{ "type": TYPE_GATHER_FOLLOWERS, "label": "隊列メンバーの集合" },
	{ "type": TYPE_SHOW_ANIMATION, "label": "アニメーションの表示" },
	{ "type": TYPE_MAP_LIGHT, "label": "マップの明かりの表示" },
	{ "type": TYPE_ERASE_EVENT, "label": "イベントの一時消去" },
	{ "type": TYPE_FADEOUT_SCREEN, "label": "画面のフェードアウト" },
	{ "type": TYPE_FADEIN_SCREEN, "label": "画面のフェードイン" },
	{ "type": TYPE_TINT_SCREEN, "label": "画面の色変更" },
	{ "type": TYPE_FLASH_SCREEN, "label": "画面のフラッシュ" },
	{ "type": TYPE_SHAKE_SCREEN, "label": "画面のシェイク" },
	{ "type": TYPE_WAIT, "label": "ウェイト" },
	{ "type": TYPE_SHOW_PICTURE, "label": "ピクチャの表示" },
	{ "type": TYPE_MOVE_PICTURE, "label": "ピクチャの移動" },
	{ "type": TYPE_ROTATE_PICTURE, "label": "ピクチャの回転" },
	{ "type": TYPE_TINT_PICTURE, "label": "ピクチャの色変更" },
	{ "type": TYPE_ENABLE_PICTURE_MASK, "label": "ピクチャのマスク有効" },
	{ "type": TYPE_ERASE_PICTURE, "label": "ピクチャの消去" },
	{ "type": TYPE_SHOW_MASK, "label": "マスクの表示" },
	{ "type": TYPE_CLEAR_MASK, "label": "マスクの消去" },
	{ "type": TYPE_SET_WEATHER, "label": "天候の設定" },
	{ "type": TYPE_RECOLLECTION_EFFECT, "label": "回想シーンの演出" },
	{ "type": TYPE_LETTERBOX_EFFECT, "label": "上下黒帯の演出" },
	{ "type": TYPE_PLAY_BGM, "label": "BGMの再生" },
	{ "type": TYPE_PLAY_MAP_BGM, "label": "マップBGMの再生" },
	{ "type": TYPE_FADEOUT_BGM, "label": "BGMのフェードアウト" },
	{ "type": TYPE_SAVE_BGM, "label": "BGMの保存" },
	{ "type": TYPE_REPLAY_BGM, "label": "BGMの再開" },
	{ "type": TYPE_PLAY_BGS, "label": "BGSの再生" },
	{ "type": TYPE_FADEOUT_BGS, "label": "BGSのフェードアウト" },
	{ "type": TYPE_PLAY_ME, "label": "MEの再生" },
	{ "type": TYPE_PLAY_SE, "label": "SEの再生" },
	{ "type": TYPE_STOP_SE, "label": "SEの停止" },
	{ "type": TYPE_BATTLE, "label": "バトルの実行" },
	{ "type": TYPE_SHOP, "label": "ショップの実行" },
	{ "type": TYPE_NAME_INPUT, "label": "名前入力の実行" },
	{ "type": TYPE_SELECT_DIFFICULTY, "label": "難易度選択の実行" },
	{ "type": TYPE_OPEN_MENU, "label": "メニューの呼び出し" },
	{ "type": TYPE_OPEN_SAVE, "label": "セーブ画面の呼び出し" },
	{ "type": TYPE_EXECUTE_PARTY_FORMATION, "label": "パーティ編成の実行" },
	{ "type": TYPE_OPEN_JOB_SCREEN, "label": "職業画面の実行" },
	{ "type": TYPE_EXECUTE_TELEPORT, "label": "テレポートの実行" },
	{ "type": TYPE_EXECUTE_ENEMY_ENCYCLOPEDIA, "label": "エネミー図鑑の実行" },
	{ "type": TYPE_EXECUTE_ITEM_ENCYCLOPEDIA, "label": "アイテム図鑑の実行" },
	{ "type": TYPE_BANK, "label": "銀行の実行" },
	{ "type": TYPE_ITEM_STORAGE, "label": "アイテム倉庫の実行" },
	{ "type": TYPE_FORGED_RECYCLE, "label": "錬成装備リサイクルの実行" },
	{ "type": TYPE_FORGED_REFORGE, "label": "錬成装備再錬成の実行" },
	{ "type": TYPE_FORGED_SALVAGE, "label": "錬成装備分解の実行" },
	{ "type": TYPE_STAFF_ROLL, "label": "スタッフロール" },
	{ "type": TYPE_NG_PLUS_RESET, "label": "周回時データ初期化" },
	{ "type": TYPE_NG_PLUS_ITEM_CARRYOVER, "label": "周回時アイテム引き継ぎ" },
	{ "type": TYPE_GAME_OVER, "label": "ゲームオーバー" },
	{ "type": TYPE_RETURN_TO_TITLE, "label": "タイトルへ" },
	{ "type": TYPE_AUTO_SAVE, "label": "オートセーブの実行" },
	{ "type": TYPE_OPERATE_SAVE_DATA, "label": "セーブデータ操作" },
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
	{ "type": TYPE_CHANGE_FORMATION_ACCESS, "label": "並び替えの許可" },
	{ "type": TYPE_CHANGE_WINDOW_SKIN, "label": "ウィンドウ画像の変更" },
	{ "type": TYPE_CHANGE_ACTOR_GRAPHIC, "label": "味方の画像変更" },
	{ "type": TYPE_CHANGE_VEHICLE_GRAPHIC, "label": "乗り物の画像変更" },
	{ "type": TYPE_CHANGE_MAP_NAME_DISPLAY, "label": "マップ名表示の変更" },
	{ "type": TYPE_CHANGE_TILESET, "label": "タイルセットの変更" },
	{ "type": TYPE_CHANGE_BATTLE_BACKGROUND, "label": "戦闘背景の変更" },
	{ "type": TYPE_CHANGE_PANORAMA, "label": "遠景の変更" },
	{ "type": TYPE_CHANGE_FOG, "label": "フォグの変更" },
	{ "type": TYPE_GET_LOCATION_INFO, "label": "指定位置の情報取得" },
	{ "type": TYPE_BATTLE_CHANGE_HP, "label": "バトラーのHP増減" },
	{ "type": TYPE_BATTLE_CHANGE_MP, "label": "バトラーのMP増減" },
	{ "type": TYPE_BATTLE_CHANGE_TP, "label": "バトラーのTP増減" },
	{ "type": TYPE_BATTLE_CHANGE_STATUS, "label": "バトラーの状態異常の操作" },
	{ "type": TYPE_BATTLE_CHANGE_FIELD, "label": "戦闘フィールドの操作" },
	{ "type": TYPE_BATTLE_FULL_RECOVER, "label": "バトラーの全回復" },
	{ "type": TYPE_BATTLE_ENEMY_APPEAR, "label": "バトラーの出現" },
	{ "type": TYPE_BATTLE_ENEMY_TRANSFORM, "label": "バトラーの変身" },
	{ "type": TYPE_BATTLE_SHOW_ANIMATION, "label": "バトル時のアニメーション表示" },
	{ "type": TYPE_BATTLE_FORCE_ACTION, "label": "戦闘行動の強制" },
	{ "type": TYPE_BATTLE_ABORT, "label": "バトルの中断" },
]

const INT_VAR_OP_OPTIONS: Array[Dictionary] = [
	{ "id": "set", "label": "代入 (=)" },
	{ "id": "add", "label": "加算 (+)" },
	{ "id": "sub", "label": "減算 (-)" },
	{ "id": "mul", "label": "乗算 (*)" },
	{ "id": "div", "label": "除算 (/)" },
	{ "id": "mod", "label": "剰余 (%)" },
]

const FLOAT_VAR_OP_OPTIONS: Array[Dictionary] = [
	{ "id": "set", "label": "代入 (=)" },
	{ "id": "add", "label": "加算 (+)" },
	{ "id": "sub", "label": "減算 (-)" },
	{ "id": "mul", "label": "乗算 (*)" },
	{ "id": "div", "label": "除算 (/)" },
]

const STRING_VAR_OP_OPTIONS: Array[Dictionary] = [
	{ "id": "set", "label": "代入" },
	{ "id": "append", "label": "末尾に連結" },
	{ "id": "clear", "label": "空文字列にクリア" },
]

const INT_VAR_PLUS_TARGET_OPTIONS: Array[Dictionary] = [
	{ "id": "int_var", "label": "通常変数 (通常変数名DB)" },
	{ "id": "self_int_var", "label": "セルフ通常変数 (1〜5)" },
]

const INT_VAR_PLUS_SOURCE_OPTIONS: Array[Dictionary] = [
	{ "id": "item_count", "label": "アイテムの個数" },
	{ "id": "equipment_count", "label": "装備の個数 (非錬成装備)" },
	{ "id": "forged_equipment_count", "label": "錬成装備の個数" },
	{ "id": "ally_stat", "label": "味方" },
	{ "id": "battle_battler_stat", "label": "戦闘バトラー" },
	{ "id": "character", "label": "キャラクター" },
	{ "id": "other", "label": "その他" },
]

const VAR_PLUS_BATTLER_STAT_OPTIONS: Array[Dictionary] = [
	{ "id": "current_hp", "label": "現在HP（固定値）" },
	{ "id": "current_mp", "label": "現在MP（固定値）" },
	{ "id": "current_tp", "label": "現在TP（固定値）" },
	{ "id": "max_hp", "label": "最大HP" },
	{ "id": "max_mp", "label": "最大MP" },
	{ "id": "max_tp", "label": "最大TP" },
	{ "id": "attack", "label": "攻撃力" },
	{ "id": "defense", "label": "防御力" },
	{ "id": "magic_attack", "label": "魔法力" },
	{ "id": "magic_defense", "label": "抵抗力" },
	{ "id": "agility", "label": "敏捷性" },
	{ "id": "custom_1", "label": "カスタム1" },
	{ "id": "custom_2", "label": "カスタム2" },
	{ "id": "custom_3", "label": "カスタム3" },
	{ "id": "custom_4", "label": "カスタム4" },
	{ "id": "custom_5", "label": "カスタム5" },
]

const VAR_PLUS_BATTLE_TEAM_OPTIONS: Array[Dictionary] = [
	{ "id": "ally", "label": "味方" },
	{ "id": "enemy", "label": "敵" },
]

const VAR_PLUS_CHARACTER_TARGET_OPTIONS: Array[Dictionary] = [
	{ "id": "player", "label": "プレイヤー" },
	{ "id": "this_event", "label": "このイベント" },
	{ "id": "event_id", "label": "イベントID指定" },
]

const VAR_PLUS_CHARACTER_PROP_OPTIONS: Array[Dictionary] = [
	{ "id": "map_x", "label": "マップX" },
	{ "id": "map_y", "label": "マップY" },
	{ "id": "direction", "label": "向き (下=2, 左=4, 右=6, 上=8)" },
	{ "id": "screen_x", "label": "画面X" },
	{ "id": "screen_y", "label": "画面Y" },
]

const INT_VAR_PLUS_OTHER_OPTIONS: Array[Dictionary] = [
	{ "id": "party_count", "label": "パーティ人数" },
	{ "id": "gold", "label": "所持金" },
	{ "id": "timer", "label": "タイマー (秒数・停止中は-1)" },
]

const FLOAT_VAR_PLUS_SOURCE_OPTIONS: Array[Dictionary] = [
	{ "id": "ally_ratio", "label": "味方" },
	{ "id": "battle_battler_ratio", "label": "戦闘バトラー" },
]

const FLOAT_VAR_PLUS_RATIO_OPTIONS: Array[Dictionary] = [
	{ "id": "hp_rate", "label": "現在HP割合" },
	{ "id": "mp_rate", "label": "現在MP割合" },
	{ "id": "tp_rate", "label": "現在TP割合" },
]

const STRING_VAR_PLUS_SOURCE_OPTIONS: Array[Dictionary] = [
	{ "id": "party_member_id", "label": "パーティ" },
	{ "id": "other", "label": "その他" },
]

const STRING_VAR_PLUS_OTHER_OPTIONS: Array[Dictionary] = [
	{ "id": "map_id", "label": "マップID" },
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
	{ "id": "timer", "label": "タイマー" },
	{ "id": "ally_character", "label": "味方キャラ" },
	{ "id": "battle_battler", "label": "戦闘バトラー" },
	{ "id": "character", "label": "キャラクター" },
	{ "id": "vehicle", "label": "乗り物" },
	{ "id": "forged_equipment_count", "label": "錬成装備の個数" },
	{ "id": "difficulty", "label": "難易度" },
]

const COND_ALLY_SUBTYPE_OPTIONS: Array[Dictionary] = [
	{ "id": "in_party", "label": "パーティにいる" },
	{ "id": "in_battle_members", "label": "戦闘メンバーにいる" },
	{ "id": "in_standby", "label": "控えにいる" },
	{ "id": "name_is", "label": "名前が（文字列）になっている" },
	{ "id": "title_is", "label": "肩書きが（文字列）になっている" },
	{ "id": "has_job", "label": "職業に所属している" },
	{ "id": "has_mastery", "label": "極意強化を習得済み" },
	{ "id": "has_skill", "label": "スキルを習得済み" },
	{ "id": "skill_equipped", "label": "スキルをセット済み" },
	{ "id": "item_equipped", "label": "アイテムをセット済み" },
	{ "id": "equip_equipped", "label": "装備を装備済み" },
	{ "id": "has_status", "label": "状態異常になっている" },
	{ "id": "general_condition", "label": "汎用条件が成立している" },
]

const COND_BATTLE_BATTLER_SUBTYPE_OPTIONS: Array[Dictionary] = [
	{ "id": "hp_rate", "label": "HP割合" },
	{ "id": "mp_rate", "label": "MP割合" },
	{ "id": "tp_rate", "label": "TP割合" },
	{ "id": "hp_value", "label": "HP固定値" },
	{ "id": "mp_value", "label": "MP固定値" },
	{ "id": "tp_value", "label": "TP固定値" },
	{ "id": "has_status", "label": "状態異常になっている" },
	{ "id": "general_condition", "label": "汎用条件が成立している" },
]

const COND_VEHICLE_SUBTYPE_OPTIONS: Array[Dictionary] = [
	{ "id": "ship", "label": "海上船に乗っている" },
	{ "id": "airship", "label": "飛行船に乗っている" },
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
				"transition_type": _ScreenTransitionHelper.TransitionType.SIMPLE_SWITCH,
				"color_r": 0,      # 0〜255
				"color_g": 0,
				"color_b": 0,
			}
		TYPE_SET_VEHICLE_LOCATION:
			return {
				"type": TYPE_SET_VEHICLE_LOCATION,
				"vehicle_type": "ship", # "ship" | "airship"
				"mode": "direct",       # "direct" | "variable" | "remove"
				"map_id_int": 1,        # 直接設定: マップID (1始まりの整数)
				"map_id": "",           # 補助: マップID文字列
				"target_x": 0,          # 直接設定: X座標 (整数)
				"target_y": 0,          # 直接設定: Y座標 (整数)
				"map_id_var_key": "1",  # 変数設定: マップID (通常変数)
				"x_var_key": "1",       # 変数設定: X座標 (通常変数)
				"y_var_key": "1",       # 変数設定: Y座標 (通常変数)
			}
		TYPE_VEHICLE_BOARDING:
			return {
				"type": TYPE_VEHICLE_BOARDING,
				"vehicle_type": "ship", # "ship" | "airship"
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
		TYPE_CHANGE_ACTOR_FORMATION_LOCK:
			return {
				"type": TYPE_CHANGE_ACTOR_FORMATION_LOCK,
				"actor_id": "",
				"locked": true, # true=ON（並び替え禁止） / false=OFF（並び替え可）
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
				"enabled": true, # true=隊列歩行ON（表示） / false=OFF（非表示、ゲーム開始時はOFF）
			}
		TYPE_ERASE_EVENT:
			return {
				"type": TYPE_ERASE_EVENT,
			}
		TYPE_OPEN_SAVE:
			return {
				"type": TYPE_OPEN_SAVE,
			}
		TYPE_AUTO_SAVE:
			return {
				"type": TYPE_AUTO_SAVE,
			}
		TYPE_OPERATE_SAVE_DATA:
			return {
				"type": TYPE_OPERATE_SAVE_DATA,
				"target_kind": "slot",   # "slot" | "extra"
				"slot_idx": 1,           # 1..save_file_count (通常スロット時のみ)
				"op_kind": "flag",       # "flag" | "int_var" | "float_var" | "string_var"
				"flag_key": "1",
				"flag_value": true,
				"int_var_key": "1",
				"int_value": 0,
				"float_var_key": "1",
				"float_value": 0.0,
				"string_var_key": "1",
				"string_value": "",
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
				"actor_source_type": "actor", # "actor" | "string_var"
				"actor_id": "",
				"actor_var_key": "1",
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
				"action_kind": EnemyActionPattern.ENEMY_ACTION_ATTACK, # 0..6
				"skill_id": "",                # action_kind==SKILL 時の使用スキルID
				"summon_battler_id": "",       # action_kind==SUMMON 時の呼ぶ敵バトラーID
				"summon_exp_reduction_rate": 0.0,
				"summon_gold_reduction_rate": 0.0,
				"summon_disable_drop": false,
				"summon_disable_steal": false,
				"summon_disable_item_morph": false,
				"transform_battler_id": "",    # action_kind==TRANSFORM 時の変身先敵バトラーID
				"transform_hp_mp_mode": EnemyActionPattern.TRANSFORM_KEEP_VALUE, # 0..2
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
				"battle_transition_type": _ScreenTransitionHelper.TRANSITION_USE_SYSTEM_DEFAULT, # -1=システムDB既定 / 0..24=共通演出
				"battle_fade_color_use_custom": false, # false=システムDB既定 / true=個別RGB指定
				"battle_fade_color_r": 0,              # 0〜255
				"battle_fade_color_g": 0,
				"battle_fade_color_b": 0,
				"exp_rate_mode": "percent",       # "percent" | "float_var"
				"exp_rate_percent": 100.0,
				"exp_rate_var_key": "1",
				"gold_rate_mode": "percent",      # "percent" | "float_var"
				"gold_rate_percent": 100.0,
				"gold_rate_var_key": "1",
				"drop_rate_mode": "percent",      # "percent" | "float_var"
				"drop_rate_percent": 100.0,
				"drop_rate_var_key": "1",
				"win_commands": [],
				"escape_commands": [],
				"lose_commands": [],
			}
		TYPE_SHOP:
			return {
				"type": TYPE_SHOP,
				"shop_name": "道具・武具屋",
				"currency_type": "gold",           # "gold" | "var_1".."var_3" | "item_1".."item_3"
				"purchase_only": false,
				"sell_only": false,
				"buy_price_rate_mode": "percent",  # "percent" | "float_var"
				"buy_price_rate_percent": 100.0,
				"buy_price_rate_var_key": "1",
				"sell_price_rate_mode": "percent", # "percent" | "float_var"
				"sell_price_rate_percent": 100.0,
				"sell_price_rate_var_key": "1",
				"goods": [],
			}
		TYPE_BANK:
			return {
				"type": TYPE_BANK,
				"bank_name": "銀行",
				"deposit_unit": 1,       # 預入・引出の基本単位（1以上）
				"allow_deposit": true,
				"allow_withdraw": true,
			}
		TYPE_ITEM_STORAGE:
			return {
				"type": TYPE_ITEM_STORAGE,
				"storage_name": "アイテム倉庫",
				"allow_deposit": true,
				"allow_withdraw": true,
				"allow_items": true,
				"allow_equipments": true,
				"allow_forged_equipments": true,
			}
		TYPE_EXECUTE_PARTY_FORMATION:
			return {
				"type": TYPE_EXECUTE_PARTY_FORMATION,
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
				"mode": "direct",       # "direct" | "variable" | "remove"
				"map_id_int": 1,        # 直接設定: マップID (1始まりの整数)
				"map_id": "",           # 補助: マップID文字列
				"target_x": 0,          # 直接設定: X座標 (整数)
				"target_y": 0,          # 直接設定: Y座標 (整数)
				"map_id_var_key": "1",  # 変数設定: マップID (通常変数)
				"x_var_key": "1",       # 変数設定: X座標 (通常変数)
				"y_var_key": "1",       # 変数設定: Y座標 (通常変数)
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
		TYPE_CHANGE_MASTERY:
			return {
				"type": TYPE_CHANGE_MASTERY,
				"operation": "add",      # "add" | "remove"
				"actor_id": "",
				"mastery_id": "",
			}
		TYPE_SET_SKILL_SLOT:
			return {
				"type": TYPE_SET_SKILL_SLOT,
				"operation": "equip",    # "equip" | "unequip"
				"actor_id": "",
				"skill_id": "",
			}
		TYPE_CHANGE_ACTOR_EQUIP_LOCK:
			return {
				"type": TYPE_CHANGE_ACTOR_EQUIP_LOCK,
				"actor_id": "",
				"locked": true,          # true=装備変更禁止 | false=装備変更許可
			}
		TYPE_GRANT_RANDOM_ITEM:
			return {
				"type": TYPE_GRANT_RANDOM_ITEM,
				"candidates": [],        # [{ kind, item_id, equipment_id, forged_equipment_id, count, equip_level, affix_count, priority }]
			}
		TYPE_STASH_INVENTORY:
			return {
				"type": TYPE_STASH_INVENTORY,
				"slot_idx": 1,           # 1..20
			}
		TYPE_RESTORE_INVENTORY:
			return {
				"type": TYPE_RESTORE_INVENTORY,
				"slot_idx": 1,           # 1..20
			}
		TYPE_OPEN_JOB_SCREEN:
			return {
				"type": TYPE_OPEN_JOB_SCREEN,
				"actor_id": "",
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
				"operand_type": "const", # "const" | "int_var" | "random" | "float_var" | "self_int_var"
				"const_value": 1,
				"other_var_key": "1",
				"other_self_slot": 1,
				"rand_min": 1,
				"rand_max": 10,
			}
		TYPE_SET_FLOAT_VAR:
			return {
				"type": TYPE_SET_FLOAT_VAR,
				"var_key": "1",
				"operation": "set", # "set" | "add" | "sub" | "mul" | "div"
				"operand_type": "const", # "const" | "float_var" | "int_var" | "self_int_var"
				"const_value": 1.5,
				"other_var_key": "1",
				"other_self_slot": 1,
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
				"operand_type": "const", # "const" | "int_var" | "self_int_var" | "random" | "float_var"
				"const_value": 1,
				"other_var_key": "1",
				"other_self_slot": 1,
				"rand_min": 1,
				"rand_max": 10,
			}
		TYPE_SET_INT_VAR_PLUS:
			return {
				"type": TYPE_SET_INT_VAR_PLUS,
				"target_type": "int_var",          # "int_var" | "self_int_var"
				"var_key": "1",
				"self_slot": 1,                    # 1..5
				"operation": "set",                # "set" | "add" | "sub" | "mul" | "div" | "mod"
				"source_type": "item_count",       # "item_count" | "equipment_count" | "forged_equipment_count" | "ally_stat" | "battle_battler_stat" | "character" | "other"
				"item_id": "",
				"equipment_id": "",
				"actor_id": "",
				"battler_team": "ally",            # "ally" | "enemy"
				"slot_index": 1,                   # 1..10
				"stat_key": "current_hp",          # 16項目
				"character_target_type": "player", # "player" | "this_event" | "event_id"
				"character_event_id": "",
				"character_prop": "map_x",         # "map_x" | "map_y" | "direction" | "screen_x" | "screen_y"
				"other_kind": "party_count",       # "party_count" | "gold" | "timer"
			}
		TYPE_SET_FLOAT_VAR_PLUS:
			return {
				"type": TYPE_SET_FLOAT_VAR_PLUS,
				"var_key": "1",
				"operation": "set",          # "set" | "add" | "sub" | "mul" | "div"
				"source_type": "ally_ratio", # "ally_ratio" | "battle_battler_ratio"
				"actor_id": "",
				"battler_team": "ally",      # "ally" | "enemy"
				"slot_index": 1,             # 1..10
				"ratio_key": "hp_rate",      # "hp_rate" | "mp_rate" | "tp_rate"
			}
		TYPE_SET_STRING_VAR_PLUS:
			return {
				"type": TYPE_SET_STRING_VAR_PLUS,
				"var_key": "1",
				"operation": "set",               # "set" | "append" | "clear"
				"source_type": "party_member_id", # "party_member_id" | "other"
				"slot_index": 1,                  # 1..10
				"other_kind": "map_id",           # "map_id"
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
				"timer_minutes": 0,
				"timer_seconds": 0,
				"ally_sub_type": "in_party",
				"ally_text_value": "",
				"job_id": "",
				"mastery_id": "",
				"skill_id": "",
				"equipment_id": "",
				"status_id": "",
				"condition_id": "",
				"battler_team": "ally",
				"slot_index": 1,
				"battle_sub_type": "hp_rate",
				"battle_rate_percent": 50.0,
				"battle_fixed_value": 0.0,
				"character_target_type": "player",
				"character_event_id": "",
				"character_direction": MapEventData.Direction.DOWN,
				"vehicle_type": "ship",
				"forged_count_value": 1,
				"difficulty_id": "",
				"then_commands": [],
				"else_commands": [],
			}
		TYPE_LOOP:
			return {
				"type": TYPE_LOOP,
				"commands": [],
			}
		TYPE_INPUT_NUMBER:
			return {
				"type": TYPE_INPUT_NUMBER,
				"var_key": "1",
				"digits": 4,
				"prompt": "",
				"allow_cancel": true,
			}
		TYPE_SELECT_ITEM:
			return {
				"type": TYPE_SELECT_ITEM,
				"var_key": "1",
				"prompt": "",
				"allow_cancel": true,
			}
		TYPE_BREAK_LOOP:
			return {
				"type": TYPE_BREAK_LOOP,
			}
		TYPE_EXIT_EVENT:
			return {
				"type": TYPE_EXIT_EVENT,
			}
		TYPE_LABEL:
			return {
				"type": TYPE_LABEL,
				"label_name": "",
			}
		TYPE_JUMP_TO_LABEL:
			return {
				"type": TYPE_JUMP_TO_LABEL,
				"label_name": "",
			}
		TYPE_CHANGE_TILESET:
			return {
				"type": TYPE_CHANGE_TILESET,
				"tileset_id": "",
			}
		TYPE_GET_LOCATION_INFO:
			return {
				"type": TYPE_GET_LOCATION_INFO,
				"var_key": "1",
				"info_type": "terrain_tag",
				"coord_mode": "direct",
				"target_x": 0,
				"target_y": 0,
				"x_var_key": "1",
				"y_var_key": "1",
			}
		TYPE_CHANGE_WINDOW_SKIN:
			return {
				"type": TYPE_CHANGE_WINDOW_SKIN,
				"window_skin_path": "", # 空 = システムDB既定へ戻す
			}
		TYPE_CHANGE_ACTOR_GRAPHIC:
			return {
				"type": TYPE_CHANGE_ACTOR_GRAPHIC,
				"actor_id": "",
				"slot_key": "walk_graphic_path",
				"graphic_value": "",
			}
		TYPE_CHANGE_VEHICLE_GRAPHIC:
			return {
				"type": TYPE_CHANGE_VEHICLE_GRAPHIC,
				"vehicle_type": "ship", # "ship" | "airship"
				"graphic_path": "",
			}
		TYPE_SET_EVENT_LOCATION:
			return {
				"type": TYPE_SET_EVENT_LOCATION,
				"target_event_id": "", # 空 = このイベント自身
				"mode": "direct",      # "direct" | "variable" | "swap"
				"target_x": 0,
				"target_y": 0,
				"x_var_key": "1",
				"y_var_key": "1",
				"swap_event_id": "",
				"direction": -1,       # -1:そのまま, 0:下, 1:左, 2:右, 3:上
			}
		TYPE_SET_MOVE_ROUTE:
			return {
				"type": TYPE_SET_MOVE_ROUTE,
				"target_type": MOVE_ROUTE_TARGET_THIS_EVENT, # "player" | "this_event" | "event_id"
				"target_event_id": "",                       # target_type == "event_id" 時に参照
				"route": [],                                 # Array[Dictionary] (各ステップ)
				"repeat": false,                             # 動作を繰り返す (wait_for_completion と排他)
				"skippable": false,                          # 移動できない場合は飛ばす
				"wait_for_completion": true,                 # 移動が完了するまでウェイト (repeat と排他)
			}
		TYPE_GATHER_FOLLOWERS:
			return {
				"type": TYPE_GATHER_FOLLOWERS,
			}
		TYPE_SCROLL_MAP:
			return {
				"type": TYPE_SCROLL_MAP,
				"direction": 0,        # 0:下, 1:左, 2:右, 3:上
				"distance": 4,         # タイル数
				"speed": 3,            # 1〜5段階（3=通常）
				"wait_for_completion": true,
			}
		TYPE_CHANGE_PANORAMA:
			return {
				"type": TYPE_CHANGE_PANORAMA,
				"layer_index": 1,      # 1〜5
				"image_path": "",      # graphics/panorama 内（空で消去）
				"scroll_x": 0.0,
				"scroll_y": 0.0,
			}
		TYPE_CHANGE_FOG:
			return {
				"type": TYPE_CHANGE_FOG,
				"layer_index": 1,      # 1〜5
				"image_path": "",      # graphics/fog 内（空で消去）
				"scroll_x": 0.0,
				"scroll_y": 0.0,
				"blend_mode": MapBackdropHelper.BLEND_NORMAL, # 0:通常, 1:加算, 2:減算
			}
		TYPE_SET_WEATHER:
			return {
				"type": TYPE_SET_WEATHER,
				"weather_type": MapWeatherLayer.WEATHER_NONE, # 0:晴れ, 1:雨, 2:雪
				"power": 5,            # 0〜9
				"duration_frames": 60, # 補間フレーム数（0で即時変更）
				"wait_for_completion": false,
			}
		TYPE_FADEOUT_SCREEN:
			return {
				"type": TYPE_FADEOUT_SCREEN,
				"transition_type": _ScreenTransitionHelper.TransitionType.SIMPLE_SWITCH,
				"duration_frames": 30, # 60FPS基準フレーム数（0で即時）
				"color_r": 0,          # 0〜255
				"color_g": 0,
				"color_b": 0,
				"wait_for_completion": true,
			}
		TYPE_FADEIN_SCREEN:
			return {
				"type": TYPE_FADEIN_SCREEN,
				"transition_type": _ScreenTransitionHelper.TransitionType.SIMPLE_SWITCH,
				"duration_frames": 30, # 60FPS基準フレーム数（0で即時）
				"wait_for_completion": true,
			}
		TYPE_TINT_SCREEN:
			return {
				"type": TYPE_TINT_SCREEN,
				"red": 0,              # -255〜255
				"green": 0,            # -255〜255
				"blue": 0,             # -255〜255
				"gray": 0,             # 0〜255（グレースケール強度）
				"duration_frames": 60,
				"wait_for_completion": true,
			}
		TYPE_FLASH_SCREEN:
			return {
				"type": TYPE_FLASH_SCREEN,
				"red": 255,            # 0〜255
				"green": 255,
				"blue": 255,
				"strength": 170,       # 0〜255
				"duration_frames": 30,
				"wait_for_completion": true,
			}
		TYPE_SHAKE_SCREEN:
			return {
				"type": TYPE_SHAKE_SCREEN,
				"power": 5,            # 1〜9
				"speed": 5,            # 1〜9
				"duration_frames": 60,
				"wait_for_completion": true,
			}
		TYPE_SHOW_PICTURE:
			return {
				"type": TYPE_SHOW_PICTURE,
				"picture_id": 1,       # 1〜100
				"image_path": "",      # graphics/picture 内のパス
				"origin": PictureManager.ORIGIN_TOP_LEFT, # 0〜8（9点原点）
				"coord_mode": "direct", # "direct" | "variable"
				"x": 0.0,
				"y": 0.0,
				"x_var_key": "1",
				"y_var_key": "1",
				"scale_x": 100.0,      # 拡大率X (%)
				"scale_y": 100.0,      # 拡大率Y (%)
				"opacity": 255,        # 0〜255
				"blend_mode": PictureManager.BLEND_NORMAL, # 0:通常, 1:加算, 2:減算
				"duration_frames": 0,  # 0で即時表示、1以上で不透明度0→目標へ補間
				"easing_type": PictureManager.EASING_LINEAR, # 0:一定速度, 1:EaseIn, 2:EaseOut, 3:EaseInOut
				"wait_for_completion": false,
			}
		TYPE_MOVE_PICTURE:
			return {
				"type": TYPE_MOVE_PICTURE,
				"picture_id": 1,       # 1〜100
				"origin": PictureManager.ORIGIN_TOP_LEFT, # 0〜8（9点原点）
				"coord_mode": "direct", # "direct" | "variable"
				"x": 0.0,
				"y": 0.0,
				"x_var_key": "1",
				"y_var_key": "1",
				"scale_x": 100.0,
				"scale_y": 100.0,
				"opacity": 255,
				"blend_mode": PictureManager.BLEND_NORMAL,
				"duration_frames": 60,
				"easing_type": PictureManager.EASING_LINEAR,
				"wait_for_completion": true,
			}
		TYPE_ROTATE_PICTURE:
			return {
				"type": TYPE_ROTATE_PICTURE,
				"picture_id": 1,       # 1〜100
				"speed": 0.0,          # 度/フレーム（60FPS基準、正:時計回り / 負:反時計回り / 0:停止）
			}
		TYPE_TINT_PICTURE:
			return {
				"type": TYPE_TINT_PICTURE,
				"picture_id": 1,       # 1〜100
				"red": 0,              # -255〜255
				"green": 0,            # -255〜255
				"blue": 0,             # -255〜255
				"gray": 0,             # 0〜255
				"duration_frames": 60,
				"wait_for_completion": true,
			}
		TYPE_ERASE_PICTURE:
			return {
				"type": TYPE_ERASE_PICTURE,
				"picture_id": 1,       # 1〜100
			}
		TYPE_ENABLE_PICTURE_MASK:
			return {
				"type": TYPE_ENABLE_PICTURE_MASK,
				"picture_id": 1,       # 1〜100
				"mask_layer": 1,       # 1〜5
			}
		TYPE_SHOW_MASK:
			return {
				"type": TYPE_SHOW_MASK,
				"mask_layer": 1,       # 1〜5
				"image_path": "",      # graphics/mask 内の画像パス
				"blend_mode": PictureManager.MASK_BLEND_ADD_VISIBLE, # 0:表示範囲追加, 1:非表示範囲追加
			}
		TYPE_CLEAR_MASK:
			return {
				"type": TYPE_CLEAR_MASK,
				"mask_layer": 1,       # 1〜5
			}
		TYPE_PLAY_MAP_BGM:
			return {
				"type": TYPE_PLAY_MAP_BGM,
			}
		TYPE_QUICK_NOTICE:
			return {
				"type": TYPE_QUICK_NOTICE,
				"top_mode": "direct",      # "direct" | "string_var"
				"top_text": "",
				"top_var_key": "1",
				"main_mode": "direct",     # "direct" | "string_var"
				"main_text": "",
				"main_var_key": "1",
			}
		TYPE_RECOLLECTION_EFFECT:
			return {
				"type": TYPE_RECOLLECTION_EFFECT,
				"action": "show",          # "show" | "hide"
				"duration_frames": 30,
				"wait_for_completion": true,
			}
		TYPE_LETTERBOX_EFFECT:
			return {
				"type": TYPE_LETTERBOX_EFFECT,
				"action": "show",          # "show" | "hide"
				"duration_frames": 30,
				"wait_for_completion": true,
			}
		TYPE_MAP_LIGHT:
			return {
				"type": TYPE_MAP_LIGHT,
				"mode": "base",            # "init" | "base" | "add"
				"base_mode": "dark",       # "black" | "dark" | "reset"
				"target_type": "player",   # "player" | "this_event" | "event_id"
				"event_id": "",
				"radius_tiles": 4,         # 1〜13（範囲外は自動調整）
			}
		TYPE_SHOW_ANIMATION:
			return {
				"type": TYPE_SHOW_ANIMATION,
				"animation_set_id": "",
				"start_point": create_default_animation_point("start", false),
				"mid_enabled": false,
				"mid_point": create_default_animation_point("mid", false),
				"end_point": create_default_animation_point("end", false),
				"wait_for_completion": true,
			}
		TYPE_BATTLE_SHOW_ANIMATION:
			return {
				"type": TYPE_BATTLE_SHOW_ANIMATION,
				"animation_set_id": "",
				"start_point": create_default_animation_point("start", true),
				"mid_enabled": false,
				"mid_point": create_default_animation_point("mid", true),
				"end_point": create_default_animation_point("end", true),
				"wait_for_completion": true,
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
	var equipment_slot_db: EquipmentSlotDatabase = db_context.get("equipment_slot_db", null) as EquipmentSlotDatabase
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
	var mastery_db: MasteryDatabase = db_context.get("mastery_db", null) as MasteryDatabase

	match t:
		TYPE_SHOW_TEXT:
			var sp := str(cmd.get("speaker", "")).strip_edges()
			var body := str(cmd.get("text", "")).replace("\n", " ")
			if body.length() > 30:
				body = body.substr(0, 30) + "…"
			var pos_idx := clampi(int(cmd.get("position", 0)), 0, 3)
			var pos_labels: PackedStringArray = ["下", "中", "上", "全画面"]
			var pos_lbl: String = pos_labels[pos_idx]
			var win_idx := clampi(int(cmd.get("window_style", 0)), 0, 3)
			var win_labels: PackedStringArray = ["標準", "透明", "暗くする", "ノベル風"]
			var win_lbl: String = win_labels[win_idx]
			return "◆文章(%s/%s): %s%s" % [pos_lbl, win_lbl, ("[" + sp + "] ") if not sp.is_empty() else "", body]
		TYPE_TRANSFER_PLAYER:
			var mid := str(cmd.get("map_id", "")).strip_edges()
			var mlbl := mid if not mid.is_empty() else "同一マップ"
			var tr_cfg := _ScreenTransitionHelper.resolve_transfer_transition(cmd)
			var tr_lbl := _ScreenTransitionHelper.get_transition_label(int(tr_cfg["transition_type"]))
			return "◆場所移動: %s (%d, %d) [%s / RGB(%d,%d,%d)]" % [
				mlbl,
				int(cmd.get("target_x", 0)),
				int(cmd.get("target_y", 0)),
				tr_lbl,
				int(tr_cfg["color_r"]),
				int(tr_cfg["color_g"]),
				int(tr_cfg["color_b"]),
			]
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
		TYPE_EXECUTE_PARTY_FORMATION:
			return "◆パーティ編成の実行"
		TYPE_SET_ESCAPE_LOCATION:
			if not cmd.has("mode") and cmd.has("location_id"):
				var legacy_loc_id := str(cmd.get("location_id", "")).strip_edges()
				var legacy_lbl := "なし"
				if not legacy_loc_id.is_empty():
					var loc_db: LocationDatabase = db_context.get("location_db", null) as LocationDatabase
					legacy_lbl = loc_db.get_location_display_name(legacy_loc_id) if loc_db != null else legacy_loc_id
				return "◆エスケープ位置の設定: %s" % legacy_lbl
			var emode := str(cmd.get("mode", "direct")).strip_edges()
			if emode == "remove":
				return "◆エスケープ位置の設定: 設定を解除"
			if emode == "variable":
				var m_var := _format_db_key(str(cmd.get("map_id_var_key", "1")), int_db)
				var x_var := _format_db_key(str(cmd.get("x_var_key", "1")), int_db)
				var y_var := _format_db_key(str(cmd.get("y_var_key", "1")), int_db)
				return "◆エスケープ位置の設定: 変数(Map:%s, X:%s, Y:%s)" % [m_var, x_var, y_var]
			var emid_int := int(cmd.get("map_id_int", 1))
			var ex := int(cmd.get("target_x", 0))
			var ey := int(cmd.get("target_y", 0))
			return "◆エスケープ位置の設定: 直接(MapID:%d, X:%d, Y:%d)" % [emid_int, ex, ey]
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
			if troop_id == BATTLE_TROOP_MAP_ENCOUNTER:
				enemy_desc = "マップのエンカウントと同じ"
			elif not troop_id.is_empty():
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
			var rate_parts := PackedStringArray()
			var fmt_rate := func(prefix: String, m_key: String, p_key: String, v_key: String) -> void:
				var rm := str(cmd.get(m_key, "percent"))
				if rm == "float_var":
					rate_parts.push_back("%s:FloatVar[%s]" % [prefix, _format_db_key(str(cmd.get(v_key, "1")), float_db)])
				else:
					var pv := float(cmd.get(p_key, 100.0))
					if not is_equal_approx(pv, 100.0):
						rate_parts.push_back("%s:%.0f%%" % [prefix, pv])
			fmt_rate.call("EXP", "exp_rate_mode", "exp_rate_percent", "exp_rate_var_key")
			fmt_rate.call("金", "gold_rate_mode", "gold_rate_percent", "gold_rate_var_key")
			fmt_rate.call("Drop", "drop_rate_mode", "drop_rate_percent", "drop_rate_var_key")
			var rate_suffix := (" / " + ", ".join(rate_parts)) if not rate_parts.is_empty() else ""
			var trans_parts := PackedStringArray()
			var b_trans_type := int(cmd.get("battle_transition_type", _ScreenTransitionHelper.TRANSITION_USE_SYSTEM_DEFAULT))
			if b_trans_type >= 0:
				trans_parts.push_back("演出:%s" % _ScreenTransitionHelper.get_transition_label(b_trans_type))
			if bool(cmd.get("battle_fade_color_use_custom", false)):
				trans_parts.push_back("RGB(%d,%d,%d)" % [
					clampi(int(cmd.get("battle_fade_color_r", 0)), 0, 255),
					clampi(int(cmd.get("battle_fade_color_g", 0)), 0, 255),
					clampi(int(cmd.get("battle_fade_color_b", 0)), 0, 255),
				])
			var trans_suffix := (" / 暗転:" + ", ".join(trans_parts)) if not trans_parts.is_empty() else ""
			return "◆バトル: %s (%s / %s%s%s%s)" % [enemy_desc, esc, lose, pre_label, rate_suffix, trans_suffix]
		TYPE_SHOP:
			var goods: Array = cmd.get("goods", [])
			var mode := "売買可"
			if bool(cmd.get("sell_only", false)):
				mode = "売却のみ"
			elif bool(cmd.get("purchase_only", false)):
				mode = "購入のみ"
			var s_rate_parts := PackedStringArray()
			if str(cmd.get("buy_price_rate_mode", "percent")) == "float_var":
				s_rate_parts.push_back("買:FloatVar[%s]" % _format_db_key(str(cmd.get("buy_price_rate_var_key", "1")), float_db))
			elif not is_equal_approx(float(cmd.get("buy_price_rate_percent", 100.0)), 100.0):
				s_rate_parts.push_back("買:%.0f%%" % float(cmd.get("buy_price_rate_percent", 100.0)))
			if str(cmd.get("sell_price_rate_mode", "percent")) == "float_var":
				s_rate_parts.push_back("売:FloatVar[%s]" % _format_db_key(str(cmd.get("sell_price_rate_var_key", "1")), float_db))
			elif not is_equal_approx(float(cmd.get("sell_price_rate_percent", 100.0)), 100.0):
				s_rate_parts.push_back("売:%.0f%%" % float(cmd.get("sell_price_rate_percent", 100.0)))
			var s_rate_str := (" / " + ", ".join(s_rate_parts)) if not s_rate_parts.is_empty() else ""
			var cur_type := str(cmd.get("currency_type", "gold")).strip_edges().to_lower()
			var cur_str := (" / 通貨:%s" % get_shop_currency_label(cur_type)) if (not cur_type.is_empty() and cur_type != "gold") else ""
			return "◆ショップ: %s (%s / 商品%s%s%s)" % [
				str(cmd.get("shop_name", "ショップ")),
				mode,
				("%d品" % goods.size()) if not goods.is_empty() else "DB全品",
				cur_str,
				s_rate_str,
			]
		TYPE_BANK:
			var bank_name := str(cmd.get("bank_name", "銀行")).strip_edges()
			if bank_name.is_empty():
				bank_name = "銀行"
			var can_dep := bool(cmd.get("allow_deposit", true))
			var can_wd := bool(cmd.get("allow_withdraw", true))
			var bank_mode := "預入・引出"
			if can_dep and not can_wd:
				bank_mode = "預入のみ"
			elif not can_dep and can_wd:
				bank_mode = "引出のみ"
			elif not can_dep and not can_wd:
				bank_mode = "閲覧のみ"
			var unit_val := maxi(1, int(cmd.get("deposit_unit", 1)))
			var unit_str := (" / 単位:%d" % unit_val) if unit_val > 1 else ""
			return "◆銀行: %s (%s%s)" % [bank_name, bank_mode, unit_str]
		TYPE_ITEM_STORAGE:
			var st_name := str(cmd.get("storage_name", "アイテム倉庫")).strip_edges()
			if st_name.is_empty():
				st_name = "アイテム倉庫"
			var st_dep := bool(cmd.get("allow_deposit", true))
			var st_wd := bool(cmd.get("allow_withdraw", true))
			var st_mode := "預入・引出"
			if st_dep and not st_wd:
				st_mode = "預入のみ"
			elif not st_dep and st_wd:
				st_mode = "引出のみ"
			elif not st_dep and not st_wd:
				st_mode = "閲覧のみ"
			var kind_parts := PackedStringArray()
			if bool(cmd.get("allow_items", true)):
				kind_parts.push_back("アイテム")
			if bool(cmd.get("allow_equipments", true)):
				kind_parts.push_back("装備")
			if bool(cmd.get("allow_forged_equipments", true)):
				kind_parts.push_back("錬成装備")
			var kind_str := "/".join(kind_parts) if not kind_parts.is_empty() else "対象なし"
			return "◆アイテム倉庫: %s (%s / %s)" % [st_name, st_mode, kind_str]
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
		TYPE_CHANGE_MASTERY:
			var m_aid := str(cmd.get("actor_id", ""))
			var m_aname := _format_target_scope("actor", m_aid, battler_db)
			var mid := str(cmd.get("mastery_id", ""))
			var mname := mid
			if mastery_db != null and not mid.is_empty():
				var md := mastery_db.get_mastery_by_id(mid)
				if md != null and not md.display_name.is_empty():
					mname = md.display_name
			var mop := "忘れる" if str(cmd.get("operation", "add")) == "remove" else "覚える"
			return "◆極意強化の増減: %s に [%s] を%s" % [m_aname if not m_aid.is_empty() else "(未選択)", mname if not mname.is_empty() else "(未選択)", mop]
		TYPE_SET_SKILL_SLOT:
			var s_aid := str(cmd.get("actor_id", ""))
			var s_aname := _format_target_scope("actor", s_aid, battler_db)
			var sid := str(cmd.get("skill_id", ""))
			var sname := sid
			if skill_db != null and not sid.is_empty():
				var sk2: SkillData = skill_db.get_skill_by_id(sid)
				if sk2 != null and not sk2.display_name.is_empty():
					sname = sk2.display_name
			var sop := "セット解除" if str(cmd.get("operation", "equip")) == "unequip" else "セット"
			return "◆スキルのセット: %s → [%s] (%s)" % [s_aname if not s_aid.is_empty() else "(未選択)", sname if not sname.is_empty() else "(未選択)", sop]
		TYPE_CHANGE_ACTOR_EQUIP_LOCK:
			var eq_aid := str(cmd.get("actor_id", ""))
			var eq_aname := _format_target_scope("actor", eq_aid, battler_db)
			var eq_lbl := "装備変更禁止" if bool(cmd.get("locked", true)) else "装備変更許可"
			return "◆味方の装備変更の個別禁止: %s → %s" % [eq_aname if not eq_aid.is_empty() else "(未選択)", eq_lbl]
		TYPE_GRANT_RANDOM_ITEM:
			var cands: Array = cmd.get("candidates", []) if typeof(cmd.get("candidates", null)) == TYPE_ARRAY else []
			return "◆アイテムのランダム獲得: 候補%d件" % cands.size()
		TYPE_STASH_INVENTORY:
			return "◆アイテムの退避: スロット %d" % clampi(int(cmd.get("slot_idx", 1)), 1, 20)
		TYPE_RESTORE_INVENTORY:
			return "◆アイテムの復元: スロット %d" % clampi(int(cmd.get("slot_idx", 1)), 1, 20)
		TYPE_OPEN_JOB_SCREEN:
			var j_aid := str(cmd.get("actor_id", ""))
			var j_aname := _format_target_scope("actor", j_aid, battler_db)
			return "◆職業画面の実行: %s" % (j_aname if not j_aid.is_empty() else "(選択中メンバー)")
		TYPE_CHANGE_PARTY:
			var aid := str(cmd.get("actor_id", ""))
			var aname := _format_target_scope("actor", aid, battler_db)
			var op := str(cmd.get("operation", "add"))
			var op_lbl := ""
			match op:
				"remove":
					op_lbl = "離脱"
				"add_to_reserve":
					op_lbl = "控えに入れる(初期化)" if bool(cmd.get("initialize", false)) else "控えに入れる"
				"move_party_to_reserve":
					op_lbl = "戦闘メンバーにいるなら控えに入れる"
				"move_reserve_to_party":
					op_lbl = "控えメンバーにいるなら戦闘メンバーに入れる"
				_:
					op_lbl = "加入(初期化)" if bool(cmd.get("initialize", false)) else "加入"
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
			elif otype == "float_var":
				rhs_str = "round(FloatVar[%s])" % _format_db_key(str(cmd.get("other_var_key", "1")), float_db)
			elif otype == "self_int_var":
				rhs_str = "SelfIntVar[%d]" % clampi(int(cmd.get("other_self_slot", 1)), 1, 5)
			return "◆通常変数: IntVar[%s] %s %s" % [_format_db_key(str(cmd.get("var_key", "1")), int_db), str(cmd.get("operation", "set")), rhs_str]
		TYPE_SET_FLOAT_VAR:
			var otype := str(cmd.get("operand_type", "const"))
			var rhs_str := str(float(cmd.get("const_value", 0.0)))
			if otype == "float_var":
				rhs_str = "FloatVar[%s]" % _format_db_key(str(cmd.get("other_var_key", "1")), float_db)
			elif otype == "int_var":
				rhs_str = "IntVar[%s]" % _format_db_key(str(cmd.get("other_var_key", "1")), int_db)
			elif otype == "self_int_var":
				rhs_str = "SelfIntVar[%d]" % clampi(int(cmd.get("other_self_slot", 1)), 1, 5)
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
			elif otype == "float_var":
				rhs_str = "round(FloatVar[%s])" % _format_db_key(str(cmd.get("other_var_key", "1")), float_db)
			return "◆セルフ通常変数: SelfIntVar[%d] %s %s" % [slot, str(cmd.get("operation", "set")), rhs_str]
		TYPE_SET_INT_VAR_PLUS:
			var tgt_lbl := ""
			if str(cmd.get("target_type", "int_var")) == "self_int_var":
				tgt_lbl = "SelfIntVar[%d]" % clampi(int(cmd.get("self_slot", 1)), 1, 5)
			else:
				tgt_lbl = "IntVar[%s]" % _format_db_key(str(cmd.get("var_key", "1")), int_db)
			var stype := str(cmd.get("source_type", "item_count"))
			var src_lbl := ""
			match stype:
				"item_count":
					var iid := str(cmd.get("item_id", "")).strip_edges()
					var iname := iid
					if skill_db != null and not iid.is_empty():
						var sk: SkillData = skill_db.get_skill_by_id(iid)
						if sk != null and not sk.display_name.is_empty():
							iname = sk.display_name
					src_lbl = "アイテム所持数[%s]" % (iname if not iname.is_empty() else "未選択")
				"equipment_count":
					var eid := str(cmd.get("equipment_id", "")).strip_edges()
					var ename := eid
					if equipment_db != null and not eid.is_empty():
						var eq: EquipmentData = equipment_db.get_equipment_by_id(eid)
						if eq != null and not eq.display_name.is_empty():
							ename = eq.display_name
					src_lbl = "装備所持数[%s]" % (ename if not ename.is_empty() else "未選択")
				"forged_equipment_count":
					var feid := str(cmd.get("equipment_id", "")).strip_edges()
					var fename := feid
					if equipment_db != null and not feid.is_empty():
						var feq: EquipmentData = equipment_db.get_equipment_by_id(feid)
						if feq != null and not feq.display_name.is_empty():
							fename = feq.display_name
					src_lbl = "錬成装備所持数[%s]" % (fename if not fename.is_empty() else "未選択")
				"ally_stat":
					var aid := str(cmd.get("actor_id", "")).strip_edges()
					var aname := aid
					if battler_db != null and not aid.is_empty():
						var b: BattlerData = battler_db.get_battler_by_id(aid)
						if b != null and not b.display_name.is_empty():
							aname = b.display_name
					src_lbl = "味方[%s].%s" % [aname if not aname.is_empty() else "未選択", _get_option_label(VAR_PLUS_BATTLER_STAT_OPTIONS, str(cmd.get("stat_key", "current_hp")))]
				"battle_battler_stat":
					var team_lbl := "敵" if str(cmd.get("battler_team", "ally")) == "enemy" else "味方"
					var sidx := clampi(int(cmd.get("slot_index", 1)), 1, 10)
					src_lbl = "戦闘%s#%d.%s" % [team_lbl, sidx, _get_option_label(VAR_PLUS_BATTLER_STAT_OPTIONS, str(cmd.get("stat_key", "current_hp")))]
				"character":
					var ct := str(cmd.get("character_target_type", "player"))
					var ct_lbl := "プレイヤー"
					if ct == "this_event":
						ct_lbl = "このイベント"
					elif ct == "event_id":
						var ceid := str(cmd.get("character_event_id", "")).strip_edges()
						ct_lbl = "イベント[%s]" % (ceid if not ceid.is_empty() else "未指定")
					src_lbl = "%s.%s" % [ct_lbl, _get_option_label(VAR_PLUS_CHARACTER_PROP_OPTIONS, str(cmd.get("character_prop", "map_x")))]
				"other":
					src_lbl = _get_option_label(INT_VAR_PLUS_OTHER_OPTIONS, str(cmd.get("other_kind", "party_count")))
				_:
					src_lbl = stype
			return "◆通常変数＋: %s %s %s" % [tgt_lbl, str(cmd.get("operation", "set")), src_lbl]
		TYPE_SET_FLOAT_VAR_PLUS:
			var f_tgt := "FloatVar[%s]" % _format_db_key(str(cmd.get("var_key", "1")), float_db)
			var fstype := str(cmd.get("source_type", "ally_ratio"))
			var ratio_lbl := _get_option_label(FLOAT_VAR_PLUS_RATIO_OPTIONS, str(cmd.get("ratio_key", "hp_rate")))
			var f_src := ""
			if fstype == "battle_battler_ratio":
				var fteam_lbl := "敵" if str(cmd.get("battler_team", "ally")) == "enemy" else "味方"
				var fsidx := clampi(int(cmd.get("slot_index", 1)), 1, 10)
				f_src = "戦闘%s#%d.%s" % [fteam_lbl, fsidx, ratio_lbl]
			else:
				var faid := str(cmd.get("actor_id", "")).strip_edges()
				var faname := faid
				if battler_db != null and not faid.is_empty():
					var fb: BattlerData = battler_db.get_battler_by_id(faid)
					if fb != null and not fb.display_name.is_empty():
						faname = fb.display_name
				f_src = "味方[%s].%s" % [faname if not faname.is_empty() else "未選択", ratio_lbl]
			return "◆小数点変数＋: %s %s %s" % [f_tgt, str(cmd.get("operation", "set")), f_src]
		TYPE_SET_STRING_VAR_PLUS:
			var s_tgt := "StrVar[%s]" % _format_db_key(str(cmd.get("var_key", "1")), str_db)
			var s_op := str(cmd.get("operation", "set"))
			if s_op == "clear":
				return "◆文字列変数＋: %s をクリア" % s_tgt
			var sstype := str(cmd.get("source_type", "party_member_id"))
			var s_src := ""
			if sstype == "other":
				s_src = _get_option_label(STRING_VAR_PLUS_OTHER_OPTIONS, str(cmd.get("other_kind", "map_id")))
			else:
				s_src = "パーティ#%dのバトラーID" % clampi(int(cmd.get("slot_index", 1)), 1, 10)
			return "◆文字列変数＋: %s %s %s" % [s_tgt, s_op, s_src]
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
		TYPE_CHANGE_ACTOR_FORMATION_LOCK:
			var lock_actor_lbl := _format_target_scope("actor", str(cmd.get("actor_id", "")), battler_db)
			return "◆味方の並び替えの個別禁止: %s → %s" % [
				lock_actor_lbl,
				"ON（並び替え禁止）" if bool(cmd.get("locked", true)) else "OFF（並び替え可）",
			]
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
		TYPE_AUTO_SAVE:
			return "◆オートセーブの実行"
		TYPE_OPERATE_SAVE_DATA:
			var sd_target := "system_save.json" if str(cmd.get("target_kind", "slot")) == "extra" else ("スロット %d" % int(cmd.get("slot_idx", 1)))
			var sd_op := str(cmd.get("op_kind", "flag"))
			match sd_op:
				"flag":
					var fk := _format_db_key(str(cmd.get("flag_key", "1")), flag_db)
					var fv := "ON" if bool(cmd.get("flag_value", true)) else "OFF"
					return "◆セーブデータ操作 [%s]: フラグ[%s] = %s" % [sd_target, fk, fv]
				"int_var":
					var ik := _format_db_key(str(cmd.get("int_var_key", "1")), int_db)
					return "◆セーブデータ操作 [%s]: 通常変数[%s] = %d" % [sd_target, ik, int(cmd.get("int_value", 0))]
				"float_var":
					var flk := _format_db_key(str(cmd.get("float_var_key", "1")), float_db)
					return "◆セーブデータ操作 [%s]: 小数点変数[%s] = %.4f" % [sd_target, flk, float(cmd.get("float_value", 0.0))]
				"string_var":
					var sk := _format_db_key(str(cmd.get("string_var_key", "1")), str_db)
					return "◆セーブデータ操作 [%s]: 文字列変数[%s] = \"%s\"" % [sd_target, sk, str(cmd.get("string_value", ""))]
				_:
					return "◆セーブデータ操作 [%s]" % sd_target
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
			var tgt := ""
			if str(cmd.get("actor_source_type", "actor")) == "string_var":
				tgt = "StrVar[%s]" % _format_db_key(str(cmd.get("actor_var_key", "1")), str_db)
			else:
				tgt = _format_target_scope("actor", str(cmd.get("actor_id", "")), battler_db)
			var sl_id := str(cmd.get("slot_id", "")).strip_edges()
			var sl_lbl := sl_id if not sl_id.is_empty() else "自動スロット"
			if equipment_slot_db != null and not sl_id.is_empty():
				var sl_obj: EquipmentSlotData = equipment_slot_db.get_slot_by_id(sl_id)
				if sl_obj != null and not sl_obj.display_name.is_empty():
					sl_lbl = sl_obj.display_name
			var eq_id := str(cmd.get("equipment_id", "")).strip_edges()
			var eq_name := "（解除）"
			if not eq_id.is_empty():
				eq_name = eq_id
				if equipment_db != null:
					var eq_o: EquipmentData = equipment_db.get_equipment_by_id(eq_id)
					if eq_o != null and not eq_o.display_name.is_empty():
						eq_name = eq_o.display_name
			return "◆装備の変更: %s [%s] → %s" % [tgt, sl_lbl, eq_name]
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
			var a_kind := resolve_force_action_kind(cmd)
			var sk_lbl := "通常攻撃"
			match a_kind:
				EnemyActionPattern.ENEMY_ACTION_ATTACK:
					sk_lbl = "通常攻撃"
				EnemyActionPattern.ENEMY_ACTION_SKILL:
					var skid := str(cmd.get("skill_id", "")).strip_edges()
					sk_lbl = skid if not skid.is_empty() else "(スキル未選択)"
					if skill_db != null and not skid.is_empty():
						var sk_obj: SkillData = skill_db.get_skill_by_id(skid)
						if sk_obj != null and not sk_obj.display_name.is_empty():
							sk_lbl = sk_obj.display_name
				EnemyActionPattern.ENEMY_ACTION_WAIT:
					sk_lbl = "待機"
				EnemyActionPattern.ENEMY_ACTION_DEFENSE:
					sk_lbl = "防御"
				EnemyActionPattern.ENEMY_ACTION_ESCAPE:
					sk_lbl = "逃げる"
				EnemyActionPattern.ENEMY_ACTION_SUMMON:
					var sum_id := str(cmd.get("summon_battler_id", "")).strip_edges()
					var sum_name := _format_db_key(sum_id, battler_db) if not sum_id.is_empty() else "(未選択)"
					sk_lbl = "仲間を呼ぶ:%s" % sum_name
				EnemyActionPattern.ENEMY_ACTION_TRANSFORM:
					var tr_id := str(cmd.get("transform_battler_id", "")).strip_edges()
					var tr_name := _format_db_key(tr_id, battler_db) if not tr_id.is_empty() else "(未選択)"
					sk_lbl = "変身:%s" % tr_name
			var tmode := str(cmd.get("target_mode", "last_target"))
			var tgt_lbl := "ラストターゲット"
			if tmode == "random":
				tgt_lbl = "ランダム"
			elif tmode == "index":
				var tteam := str(cmd.get("target_team", "auto"))
				var tprefix := "味方" if tteam == "ally" else ("敵" if tteam == "enemy" else "自動対象")
				tgt_lbl = "%s%d" % [tprefix, clampi(int(cmd.get("target_index", 1)), 1, 10)]
			return "◆戦闘行動の強制: %s%d → [%s] (対象:%s)" % [a_team_lbl, a_idx, sk_lbl, tgt_lbl]
		TYPE_SET_VEHICLE_LOCATION:
			var vtype := MapRuntimeSession.vehicle_key_to_type(str(cmd.get("vehicle_type", "ship")))
			var vname := MapRuntimeSession.get_vehicle_display_name(vtype)
			var mode := str(cmd.get("mode", "direct")).strip_edges()
			if mode == "remove":
				return "◆乗り物の位置設定: [%s] 配置を削除" % vname
			if mode == "variable":
				var m_var := _format_db_key(str(cmd.get("map_id_var_key", "1")), int_db)
				var x_var := _format_db_key(str(cmd.get("x_var_key", "1")), int_db)
				var y_var := _format_db_key(str(cmd.get("y_var_key", "1")), int_db)
				return "◆乗り物の位置設定: [%s] 変数(Map:%s, X:%s, Y:%s)" % [vname, m_var, x_var, y_var]
			var mid_int := int(cmd.get("map_id_int", 1))
			var tx := int(cmd.get("target_x", 0))
			var ty := int(cmd.get("target_y", 0))
			return "◆乗り物の位置設定: [%s] 直接(MapID:%d, X:%d, Y:%d)" % [vname, mid_int, tx, ty]
		TYPE_VEHICLE_BOARDING:
			var vtype := MapRuntimeSession.vehicle_key_to_type(str(cmd.get("vehicle_type", "ship")))
			return "◆乗り物の乗降: [%s]" % MapRuntimeSession.get_vehicle_display_name(vtype)
		TYPE_LOOP:
			var loop_cmds: Array = cmd.get("commands", []) if typeof(cmd.get("commands", [])) == TYPE_ARRAY else []
			return "◆ループ (処理:%d件)" % loop_cmds.size()
		TYPE_BREAK_LOOP:
			return "◆ループの中断"
		TYPE_EXIT_EVENT:
			return "◆イベント処理の中断"
		TYPE_LABEL:
			var lbl_name := str(cmd.get("label_name", "")).strip_edges()
			return "◆ラベル: %s" % (lbl_name if not lbl_name.is_empty() else "(未設定)")
		TYPE_JUMP_TO_LABEL:
			var jmp_name := str(cmd.get("label_name", "")).strip_edges()
			return "◆ラベルジャンプ: → %s" % (jmp_name if not jmp_name.is_empty() else "(未設定)")
		TYPE_INPUT_NUMBER:
			var ni_var := _format_db_key(str(cmd.get("var_key", "1")), int_db)
			var ni_digits := clamp_number_input_digits(int(cmd.get("digits", 4)))
			return "◆数値入力の処理: IntVar[%s] (%d桁)" % [ni_var, ni_digits]
		TYPE_SELECT_ITEM:
			var si_var := _format_db_key(str(cmd.get("var_key", "1")), str_db)
			return "◆アイテム選択の処理: StrVar[%s]" % si_var
		TYPE_CHANGE_TILESET:
			var ts_id := str(cmd.get("tileset_id", "")).strip_edges()
			var ts_label := ts_id if not ts_id.is_empty() else "(未設定)"
			var ts_db: TilesetDatabase = db_context.get("tileset_db", null) as TilesetDatabase
			if ts_db != null and not ts_id.is_empty():
				var found_ts := ts_db.find_by_id(ts_id)
				if found_ts != null:
					ts_label = "%s (%s)" % [found_ts.tileset_name, found_ts.tileset_id]
			return "◆タイルセットの変更: %s" % ts_label
		TYPE_GET_LOCATION_INFO:
			var li_var := _format_db_key(str(cmd.get("var_key", "1")), int_db)
			var info_type := str(cmd.get("info_type", "terrain_tag"))
			var info_label := info_type
			for opt: Dictionary in LOCATION_INFO_TYPE_OPTIONS:
				if str(opt.get("id", "")) == info_type:
					info_label = str(opt.get("label", info_type))
					break
			var coord_mode := str(cmd.get("coord_mode", "direct"))
			var coord_text := ""
			if coord_mode == "variable":
				var x_var := _format_db_key(str(cmd.get("x_var_key", "1")), int_db)
				var y_var := _format_db_key(str(cmd.get("y_var_key", "1")), int_db)
				coord_text = "変数(%s, %s)" % [x_var, y_var]
			else:
				coord_text = "(%d, %d)" % [int(cmd.get("target_x", 0)), int(cmd.get("target_y", 0))]
			return "◆指定位置の情報取得: IntVar[%s] = %s @ %s" % [li_var, info_label, coord_text]
		TYPE_CHANGE_WINDOW_SKIN:
			var ws_path := str(cmd.get("window_skin_path", "")).strip_edges()
			var ws_label := WindowSkinHelper.format_window_skin_display_name(ws_path) if not ws_path.is_empty() else "(システムDB既定に戻す)"
			return "◆ウィンドウ画像の変更: %s" % ws_label
		TYPE_CHANGE_ACTOR_GRAPHIC:
			var ag_aid := str(cmd.get("actor_id", "")).strip_edges()
			var ag_actor := "先頭メンバー" if ag_aid.is_empty() else ag_aid
			var ag_battler_db: BattlerDatabase = db_context.get("battler_db", null) as BattlerDatabase
			if ag_battler_db != null and not ag_aid.is_empty():
				var ag_b := ag_battler_db.get_battler_by_id(ag_aid)
				if ag_b != null:
					ag_actor = ag_b.display_name
			var ag_slot := str(cmd.get("slot_key", "walk_graphic_path"))
			var ag_slot_lbl := ag_slot
			for opt: Dictionary in ACTOR_GRAPHIC_SLOT_OPTIONS:
				if str(opt.get("id", "")) == ag_slot:
					ag_slot_lbl = str(opt.get("label", ag_slot))
					break
			var ag_val := str(cmd.get("graphic_value", "")).strip_edges()
			var ag_val_lbl := "(解除/空)" if ag_val.is_empty() else ag_val.get_file()
			return "◆味方の画像変更: [%s] %s → %s" % [ag_actor, ag_slot_lbl, ag_val_lbl]
		TYPE_CHANGE_VEHICLE_GRAPHIC:
			var vg_type := MapRuntimeSession.vehicle_key_to_type(str(cmd.get("vehicle_type", "ship")))
			var vg_name := MapRuntimeSession.get_vehicle_display_name(vg_type)
			var vg_path := str(cmd.get("graphic_path", "")).strip_edges()
			var vg_lbl := "(システムDB既定に戻す)" if vg_path.is_empty() else vg_path.get_file()
			return "◆乗り物の画像変更: [%s] → %s" % [vg_name, vg_lbl]
		TYPE_SET_EVENT_LOCATION:
			var sel_tid := str(cmd.get("target_event_id", "")).strip_edges()
			var sel_tname := "このイベント" if sel_tid.is_empty() else sel_tid
			var sel_mode := str(cmd.get("mode", "direct"))
			var sel_dir := int(cmd.get("direction", -1))
			var sel_dir_lbl := "そのまま"
			match sel_dir:
				0: sel_dir_lbl = "下"
				1: sel_dir_lbl = "左"
				2: sel_dir_lbl = "右"
				3: sel_dir_lbl = "上"
			if sel_mode == "swap":
				var sw_id := str(cmd.get("swap_event_id", "")).strip_edges()
				return "◆イベントの位置設定: [%s] ⇔ [%s] (向き:%s)" % [sel_tname, sw_id if not sw_id.is_empty() else "(未選択)", sel_dir_lbl]
			if sel_mode == "variable":
				var sx := _format_db_key(str(cmd.get("x_var_key", "1")), int_db)
				var sy := _format_db_key(str(cmd.get("y_var_key", "1")), int_db)
				return "◆イベントの位置設定: [%s] → 変数(%s, %s) (向き:%s)" % [sel_tname, sx, sy, sel_dir_lbl]
			return "◆イベントの位置設定: [%s] → (%d, %d) (向き:%s)" % [sel_tname, int(cmd.get("target_x", 0)), int(cmd.get("target_y", 0)), sel_dir_lbl]
		TYPE_SET_MOVE_ROUTE:
			var mr_norm := normalize_move_route_command(cmd)
			var mr_target_type := str(mr_norm.get("target_type", MOVE_ROUTE_TARGET_THIS_EVENT))
			var mr_target_lbl := "このイベント"
			if mr_target_type == MOVE_ROUTE_TARGET_PLAYER:
				mr_target_lbl = "プレイヤー"
			elif mr_target_type == MOVE_ROUTE_TARGET_EVENT_ID:
				var mr_eid := str(mr_norm.get("target_event_id", "")).strip_edges()
				mr_target_lbl = "イベント:%s" % (mr_eid if not mr_eid.is_empty() else "(未指定)")
			var mr_route: Array = mr_norm.get("route", [])
			var mr_flags: Array[String] = []
			if bool(mr_norm.get("repeat", false)):
				mr_flags.append("繰返")
			if bool(mr_norm.get("skippable", false)):
				mr_flags.append("飛ばす")
			if bool(mr_norm.get("wait_for_completion", false)):
				mr_flags.append("完了待ち")
			var flag_txt := (" [" + "/".join(mr_flags) + "]") if not mr_flags.is_empty() else ""
			var preview_txt := ""
			if not mr_route.is_empty():
				preview_txt = " (%s%s)" % [
					format_move_route_step_summary(mr_route[0] as Dictionary, db_context),
					" …" if mr_route.size() > 1 else "",
				]
			return "◆移動ルートの設定: [%s] %d件%s%s" % [mr_target_lbl, mr_route.size(), preview_txt, flag_txt]
		TYPE_GATHER_FOLLOWERS:
			return "◆隊列メンバーの集合"
		TYPE_SCROLL_MAP:
			var sd := int(cmd.get("direction", 0))
			var sd_lbl := "下"
			match sd:
				1: sd_lbl = "左"
				2: sd_lbl = "右"
				3: sd_lbl = "上"
			var dist := maxi(0, int(cmd.get("distance", 4)))
			var spd := clampi(int(cmd.get("speed", 3)), 1, 5)
			var wt := "完了待ち" if bool(cmd.get("wait_for_completion", true)) else "即時続行"
			return "◆マップのスクロール: %s %dマス (速度:%d, %s)" % [sd_lbl, dist, spd, wt]
		TYPE_CHANGE_PANORAMA:
			var p_layer := clampi(int(cmd.get("layer_index", 1)), 1, MapBackdropHelper.LAYER_COUNT)
			var p_path := str(cmd.get("image_path", "")).strip_edges()
			var p_disp := "(消去)" if p_path.is_empty() else p_path.get_file().get_basename()
			return "◆遠景の変更: レイヤー%d [%s] (X:%s, Y:%s)" % [p_layer, p_disp, str(float(cmd.get("scroll_x", 0.0))), str(float(cmd.get("scroll_y", 0.0)))]
		TYPE_CHANGE_FOG:
			var f_layer := clampi(int(cmd.get("layer_index", 1)), 1, MapBackdropHelper.LAYER_COUNT)
			var f_path := str(cmd.get("image_path", "")).strip_edges()
			var f_disp := "(消去)" if f_path.is_empty() else f_path.get_file().get_basename()
			var f_blend := MapBackdropHelper.get_blend_mode_label(int(cmd.get("blend_mode", MapBackdropHelper.BLEND_NORMAL)))
			return "◆フォグの変更: レイヤー%d [%s] (X:%s, Y:%s, 合成:%s)" % [f_layer, f_disp, str(float(cmd.get("scroll_x", 0.0))), str(float(cmd.get("scroll_y", 0.0))), f_blend]
		TYPE_SET_WEATHER:
			var w_type := clampi(int(cmd.get("weather_type", MapWeatherLayer.WEATHER_NONE)), MapWeatherLayer.WEATHER_NONE, MapWeatherLayer.WEATHER_SNOW)
			var w_lbl := MapWeatherLayer.get_weather_label(w_type)
			var w_pow := clampi(int(cmd.get("power", 5)), MapWeatherLayer.POWER_MIN, MapWeatherLayer.POWER_MAX)
			var w_dur := maxi(0, int(cmd.get("duration_frames", 60)))
			var w_wait := "ウェイトON" if bool(cmd.get("wait_for_completion", false)) else "ウェイトOFF"
			if w_type == MapWeatherLayer.WEATHER_NONE:
				return "◆天候の設定: %s (%dフレーム, %s)" % [w_lbl, w_dur, w_wait]
			return "◆天候の設定: %s (強さ:%d, %dフレーム, %s)" % [w_lbl, w_pow, w_dur, w_wait]
		TYPE_FADEOUT_SCREEN:
			var fo_dur := maxi(0, int(cmd.get("duration_frames", 30)))
			var fo_wait := "ウェイトON" if bool(cmd.get("wait_for_completion", true)) else "ウェイトOFF"
			var fo_tr := _ScreenTransitionHelper.get_transition_label(int(cmd.get("transition_type", _ScreenTransitionHelper.TransitionType.SIMPLE_SWITCH)))
			return "◆画面のフェードアウト: %s / RGB(%d,%d,%d) (%dフレーム, %s)" % [
				fo_tr,
				clampi(int(cmd.get("color_r", 0)), 0, 255),
				clampi(int(cmd.get("color_g", 0)), 0, 255),
				clampi(int(cmd.get("color_b", 0)), 0, 255),
				fo_dur,
				fo_wait,
			]
		TYPE_FADEIN_SCREEN:
			var fi_dur := maxi(0, int(cmd.get("duration_frames", 30)))
			var fi_wait := "ウェイトON" if bool(cmd.get("wait_for_completion", true)) else "ウェイトOFF"
			var fi_tr := _ScreenTransitionHelper.get_transition_label(int(cmd.get("transition_type", _ScreenTransitionHelper.TransitionType.SIMPLE_SWITCH)))
			return "◆画面のフェードイン: %s (%dフレーム, %s)" % [fi_tr, fi_dur, fi_wait]
		TYPE_TINT_SCREEN:
			var ts_dur := maxi(0, int(cmd.get("duration_frames", 60)))
			var ts_wait := "ウェイトON" if bool(cmd.get("wait_for_completion", true)) else "ウェイトOFF"
			return "◆画面の色変更: (%d, %d, %d, 灰:%d) (%dフレーム, %s)" % [
				clampi(int(cmd.get("red", 0)), -255, 255),
				clampi(int(cmd.get("green", 0)), -255, 255),
				clampi(int(cmd.get("blue", 0)), -255, 255),
				clampi(int(cmd.get("gray", 0)), 0, 255),
				ts_dur,
				ts_wait,
			]
		TYPE_FLASH_SCREEN:
			var fl_dur := maxi(0, int(cmd.get("duration_frames", 30)))
			var fl_wait := "ウェイトON" if bool(cmd.get("wait_for_completion", true)) else "ウェイトOFF"
			return "◆画面のフラッシュ: (%d, %d, %d, 強さ:%d) (%dフレーム, %s)" % [
				clampi(int(cmd.get("red", 255)), 0, 255),
				clampi(int(cmd.get("green", 255)), 0, 255),
				clampi(int(cmd.get("blue", 255)), 0, 255),
				clampi(int(cmd.get("strength", 170)), 0, 255),
				fl_dur,
				fl_wait,
			]
		TYPE_SHAKE_SCREEN:
			var sh_dur := maxi(0, int(cmd.get("duration_frames", 60)))
			var sh_wait := "ウェイトON" if bool(cmd.get("wait_for_completion", true)) else "ウェイトOFF"
			return "◆画面のシェイク: 強さ%d 速さ%d (%dフレーム, %s)" % [
				clampi(int(cmd.get("power", 5)), 1, 9),
				clampi(int(cmd.get("speed", 5)), 1, 9),
				sh_dur,
				sh_wait,
			]
		TYPE_SHOW_PICTURE:
			var sp_id := PictureManager.clamp_picture_id(int(cmd.get("picture_id", 1)))
			var sp_img := str(cmd.get("image_path", "")).strip_edges()
			var sp_img_disp := "(未設定)" if sp_img.is_empty() else sp_img.get_file().get_basename()
			var sp_ori := PictureManager.get_origin_label(int(cmd.get("origin", PictureManager.ORIGIN_TOP_LEFT)))
			var sp_pos := "(IntVar[%s], IntVar[%s])" % [_format_db_key(str(cmd.get("x_var_key", "1")), int_db), _format_db_key(str(cmd.get("y_var_key", "1")), int_db)] if str(cmd.get("coord_mode", "direct")) == "variable" else "(%s, %s)" % [str(int(round(float(cmd.get("x", 0.0))))), str(int(round(float(cmd.get("y", 0.0)))))]
			var sp_blend := PictureManager.get_blend_mode_label(int(cmd.get("blend_mode", PictureManager.BLEND_NORMAL)))
			var sp_dur := maxi(0, int(cmd.get("duration_frames", 0)))
			var sp_ease := PictureManager.get_easing_label(int(cmd.get("easing_type", PictureManager.EASING_LINEAR)))
			var sp_wait := "ウェイトON" if bool(cmd.get("wait_for_completion", false)) else "ウェイトOFF"
			var sp_tail := " [%dフレーム/%s, %s]" % [sp_dur, sp_ease, sp_wait] if sp_dur > 0 else ""
			return "◆ピクチャの表示: #%d [%s] %s%s 拡大(%d%%,%d%%) 不透明%d %s%s" % [
				sp_id, sp_img_disp, sp_ori, sp_pos,
				int(round(float(cmd.get("scale_x", 100.0)))),
				int(round(float(cmd.get("scale_y", 100.0)))),
				clampi(int(cmd.get("opacity", 255)), 0, 255),
				sp_blend, sp_tail,
			]
		TYPE_MOVE_PICTURE:
			var mp_id := PictureManager.clamp_picture_id(int(cmd.get("picture_id", 1)))
			var mp_ori := PictureManager.get_origin_label(int(cmd.get("origin", PictureManager.ORIGIN_TOP_LEFT)))
			var mp_pos := "(IntVar[%s], IntVar[%s])" % [_format_db_key(str(cmd.get("x_var_key", "1")), int_db), _format_db_key(str(cmd.get("y_var_key", "1")), int_db)] if str(cmd.get("coord_mode", "direct")) == "variable" else "(%s, %s)" % [str(int(round(float(cmd.get("x", 0.0))))), str(int(round(float(cmd.get("y", 0.0)))))]
			var mp_blend := PictureManager.get_blend_mode_label(int(cmd.get("blend_mode", PictureManager.BLEND_NORMAL)))
			var mp_dur := maxi(0, int(cmd.get("duration_frames", 60)))
			var mp_ease := PictureManager.get_easing_label(int(cmd.get("easing_type", PictureManager.EASING_LINEAR)))
			var mp_wait := "ウェイトON" if bool(cmd.get("wait_for_completion", true)) else "ウェイトOFF"
			return "◆ピクチャの移動: #%d %s%s 拡大(%d%%,%d%%) 不透明%d %s (%dフレーム/%s, %s)" % [
				mp_id, mp_ori, mp_pos,
				int(round(float(cmd.get("scale_x", 100.0)))),
				int(round(float(cmd.get("scale_y", 100.0)))),
				clampi(int(cmd.get("opacity", 255)), 0, 255),
				mp_blend, mp_dur, mp_ease, mp_wait,
			]
		TYPE_ROTATE_PICTURE:
			var rp_id := PictureManager.clamp_picture_id(int(cmd.get("picture_id", 1)))
			var rp_spd := float(cmd.get("speed", 0.0))
			return "◆ピクチャの回転: #%d 速度 %s" % [rp_id, "停止 (0)" if is_zero_approx(rp_spd) else str(rp_spd)]
		TYPE_TINT_PICTURE:
			var tp_id := PictureManager.clamp_picture_id(int(cmd.get("picture_id", 1)))
			var tp_dur := maxi(0, int(cmd.get("duration_frames", 60)))
			var tp_wait := "ウェイトON" if bool(cmd.get("wait_for_completion", true)) else "ウェイトOFF"
			return "◆ピクチャの色変更: #%d (%d, %d, %d, 灰:%d) (%dフレーム, %s)" % [
				tp_id,
				clampi(int(cmd.get("red", 0)), -255, 255),
				clampi(int(cmd.get("green", 0)), -255, 255),
				clampi(int(cmd.get("blue", 0)), -255, 255),
				clampi(int(cmd.get("gray", 0)), 0, 255),
				tp_dur, tp_wait,
			]
		TYPE_ERASE_PICTURE:
			var ep_id := PictureManager.clamp_picture_id(int(cmd.get("picture_id", 1)))
			return "◆ピクチャの消去: #%d" % ep_id
		TYPE_ENABLE_PICTURE_MASK:
			var em_pid := PictureManager.clamp_picture_id(int(cmd.get("picture_id", 1)))
			var em_layer := PictureManager.clamp_mask_layer(int(cmd.get("mask_layer", 1)))
			return "◆ピクチャのマスク有効: #%d → マスクレイヤー%d" % [em_pid, em_layer]
		TYPE_SHOW_MASK:
			var sm_layer := PictureManager.clamp_mask_layer(int(cmd.get("mask_layer", 1)))
			var sm_img := str(cmd.get("image_path", "")).strip_edges()
			var sm_img_disp := "(未設定)" if sm_img.is_empty() else sm_img.get_file().get_basename()
			var sm_blend := PictureManager.get_mask_blend_label(int(cmd.get("blend_mode", PictureManager.MASK_BLEND_ADD_VISIBLE)))
			return "◆マスクの表示: レイヤー%d [%s] (%s)" % [sm_layer, sm_img_disp, sm_blend]
		TYPE_CLEAR_MASK:
			var cm_layer := PictureManager.clamp_mask_layer(int(cmd.get("mask_layer", 1)))
			return "◆マスクの消去: レイヤー%d" % cm_layer
		TYPE_PLAY_MAP_BGM:
			return "◆マップBGMの再生"
		TYPE_QUICK_NOTICE:
			var q_top := ("StrVar[%s]" % _format_db_key(str(cmd.get("top_var_key", "1")), str_db)) if str(cmd.get("top_mode", "direct")) == "string_var" else ("\"%s\"" % str(cmd.get("top_text", "")))
			var q_main := ("StrVar[%s]" % _format_db_key(str(cmd.get("main_var_key", "1")), str_db)) if str(cmd.get("main_mode", "direct")) == "string_var" else ("\"%s\"" % str(cmd.get("main_text", "")))
			return "◆クイック通知: 上部=%s / メイン=%s" % [q_top, q_main]
		TYPE_RECOLLECTION_EFFECT:
			var rc_act := "消去" if str(cmd.get("action", "show")) == "hide" else "表示"
			var rc_dur := maxi(0, int(cmd.get("duration_frames", 30)))
			var rc_wait := "ウェイトON" if bool(cmd.get("wait_for_completion", true)) else "ウェイトOFF"
			return "◆回想シーンの演出: %s (%dフレーム, %s)" % [rc_act, rc_dur, rc_wait]
		TYPE_LETTERBOX_EFFECT:
			var lb_act := "消去" if str(cmd.get("action", "show")) == "hide" else "表示"
			var lb_dur := maxi(0, int(cmd.get("duration_frames", 30)))
			var lb_wait := "ウェイトON" if bool(cmd.get("wait_for_completion", true)) else "ウェイトOFF"
			return "◆上下黒帯の演出: %s (%dフレーム, %s)" % [lb_act, lb_dur, lb_wait]
		TYPE_MAP_LIGHT:
			var ml_mode := str(cmd.get("mode", "base"))
			if ml_mode == "init":
				return "◆マップの明かりの表示: 明かり初期化"
			elif ml_mode == "add":
				var ml_target_type := str(cmd.get("target_type", "player"))
				var ml_target_lbl := "プレイヤー"
				if ml_target_type == "this_event":
					ml_target_lbl = "このイベント"
				elif ml_target_type == "event_id":
					ml_target_lbl = "イベント[%s]" % str(cmd.get("event_id", ""))
				var ml_rad := clamp_light_radius(int(cmd.get("radius_tiles", 4)))
				return "◆マップの明かりの表示: 明かり追加 (%s / 広さ:%dマス)" % [ml_target_lbl, ml_rad]
			var ml_base := str(cmd.get("base_mode", "dark"))
			var ml_base_lbl := "画面を暗くする"
			if ml_base == "black":
				ml_base_lbl = "画面を真っ黒にする"
			elif ml_base == "reset":
				ml_base_lbl = "元に戻す"
			return "◆マップの明かりの表示: 明かり下地 (%s)" % ml_base_lbl
		TYPE_SHOW_ANIMATION, TYPE_BATTLE_SHOW_ANIMATION:
			var is_b := (t == TYPE_BATTLE_SHOW_ANIMATION)
			var anim_db: Object = db_context.get("animation_set_db", null)
			var anim_id := str(cmd.get("animation_set_id", "")).strip_edges()
			var anim_lbl := "(未選択)" if anim_id.is_empty() else _format_animation_set_label(anim_id, anim_db)
			var sp := normalize_animation_point(cmd.get("start_point", {}), "start", is_b)
			var mp_on := bool(cmd.get("mid_enabled", false))
			var mp := normalize_animation_point(cmd.get("mid_point", {}), "mid", is_b)
			var ep := normalize_animation_point(cmd.get("end_point", {}), "end", is_b)
			if not mp_on and str(ep.get("mode", "")) == "same_as_mid":
				ep["mode"] = "same_as_start"
			var s_txt := format_animation_point_summary(sp, is_b, db_context)
			var e_txt := format_animation_point_summary(ep, is_b, db_context)
			var path_txt := "%s → %s → %s" % [s_txt, format_animation_point_summary(mp, is_b, db_context), e_txt] if mp_on else "%s → %s" % [s_txt, e_txt]
			var w_txt := "ウェイトON" if bool(cmd.get("wait_for_completion", true)) else "ウェイトOFF"
			var head := "◆バトル時のアニメーション表示" if is_b else "◆アニメーションの表示"
			return "%s: [%s] %s (%s)" % [head, anim_lbl, path_txt, w_txt]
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
		"timer":
			var t_min := clampi(int(cmd.get("timer_minutes", 0)), 0, 99)
			var t_sec := clampi(int(cmd.get("timer_seconds", 0)), 0, 59)
			return "タイマー %s %d分%02d秒" % [op, t_min, t_sec]
		"ally_character":
			return _format_ally_condition_summary(cmd, db_context)
		"battle_battler":
			return _format_battle_battler_condition_summary(cmd, db_context)
		"character":
			var c_tgt := str(cmd.get("character_target_type", "player"))
			var c_lbl := "プレイヤー"
			if c_tgt == "this_event":
				c_lbl = "このイベント"
			elif c_tgt == "event_id":
				var cid := str(cmd.get("character_event_id", "")).strip_edges()
				c_lbl = "イベント[%s]" % (cid if not cid.is_empty() else "未指定")
			var dir_val := clampi(int(cmd.get("character_direction", MapEventData.Direction.DOWN)), 0, 3)
			var dir_lbl := "下"
			for opt: Dictionary in SCROLL_DIRECTION_OPTIONS:
				if int(opt["id"]) == dir_val:
					dir_lbl = str(opt["label"])
					break
			return "%s の向き == %s" % [c_lbl, dir_lbl]
		"vehicle":
			return _get_option_label(COND_VEHICLE_SUBTYPE_OPTIONS, str(cmd.get("vehicle_type", "ship")))
		"forged_equipment_count":
			return "錬成装備の個数 %s %d" % [op, maxi(0, int(cmd.get("forged_count_value", 1)))]
		"difficulty":
			var difficulty_db: BattleDifficultyDatabase = db_context.get("battle_difficulty_db", null) as BattleDifficultyDatabase
			var diff_id := str(cmd.get("difficulty_id", "")).strip_edges()
			var diff_lbl := diff_id if not diff_id.is_empty() else "(未選択)"
			if difficulty_db != null and not diff_id.is_empty():
				var diff_data: BattleDifficultyData = difficulty_db.get_difficulty_by_id(diff_id)
				if diff_data != null and not diff_data.display_name.is_empty():
					diff_lbl = diff_data.display_name
			return "難易度 == [%s]" % diff_lbl
	return ctype


static func _format_ally_condition_summary(cmd: Dictionary, db_context: Dictionary) -> String:
	var battler_db: BattlerDatabase = db_context.get("battler_db", null) as BattlerDatabase
	var job_db: JobDatabase = db_context.get("job_db", null) as JobDatabase
	var mastery_db: MasteryDatabase = db_context.get("mastery_db", null) as MasteryDatabase
	var skill_db: SkillDatabase = db_context.get("skill_db", null) as SkillDatabase
	var equipment_db: EquipmentDatabase = db_context.get("equipment_db", null) as EquipmentDatabase
	var status_db: StatusEffectDatabase = db_context.get("status_db", null) as StatusEffectDatabase
	var condition_db: ConditionDatabase = db_context.get("condition_db", null) as ConditionDatabase

	var aid := str(cmd.get("actor_id", "")).strip_edges()
	var actor_lbl := aid if not aid.is_empty() else "(未選択)"
	if battler_db != null and not aid.is_empty():
		var bd := battler_db.get_battler_by_id(aid)
		if bd != null and not bd.display_name.is_empty():
			actor_lbl = bd.display_name

	var sub := str(cmd.get("ally_sub_type", "in_party"))
	match sub:
		"in_party":
			return "味方[%s] がパーティにいる" % actor_lbl
		"in_battle_members":
			return "味方[%s] が戦闘メンバーにいる" % actor_lbl
		"in_standby":
			return "味方[%s] が控えにいる" % actor_lbl
		"name_is":
			return "味方[%s] の名前 == \"%s\"" % [actor_lbl, str(cmd.get("ally_text_value", ""))]
		"title_is":
			return "味方[%s] の肩書き == \"%s\"" % [actor_lbl, str(cmd.get("ally_text_value", ""))]
		"has_job":
			var jid := str(cmd.get("job_id", "")).strip_edges()
			var jlbl := job_db.get_job_display_name(jid) if (job_db != null and not jid.is_empty()) else (jid if not jid.is_empty() else "(未選択)")
			return "味方[%s] が職業[%s]に所属" % [actor_lbl, jlbl]
		"has_mastery":
			var mid := str(cmd.get("mastery_id", "")).strip_edges()
			var mlbl := mid if not mid.is_empty() else "(未選択)"
			if mastery_db != null and not mid.is_empty():
				var md := mastery_db.get_mastery_by_id(mid)
				if md != null and not md.display_name.is_empty():
					mlbl = md.display_name
			return "味方[%s] が極意[%s]を習得済み" % [actor_lbl, mlbl]
		"has_skill", "skill_equipped":
			var sid := str(cmd.get("skill_id", "")).strip_edges()
			var slbl := sid if not sid.is_empty() else "(未選択)"
			if skill_db != null and not sid.is_empty():
				var sk := skill_db.get_skill_by_id(sid)
				if sk != null and not sk.display_name.is_empty():
					slbl = sk.display_name
			var verb := "をセット済み" if sub == "skill_equipped" else "を習得済み"
			return "味方[%s] がスキル[%s]%s" % [actor_lbl, slbl, verb]
		"item_equipped":
			var iid := str(cmd.get("item_id", "")).strip_edges()
			var ilbl := iid if not iid.is_empty() else "(未選択)"
			if skill_db != null and not iid.is_empty():
				var isk := skill_db.get_skill_by_id(iid)
				if isk != null and not isk.display_name.is_empty():
					ilbl = isk.display_name
			return "味方[%s] がアイテム[%s]をセット済み" % [actor_lbl, ilbl]
		"equip_equipped":
			var eid := str(cmd.get("equipment_id", "")).strip_edges()
			var elbl := eid if not eid.is_empty() else "(未選択)"
			if equipment_db != null and not eid.is_empty():
				var eq := equipment_db.get_equipment_by_id(eid)
				if eq != null and not eq.display_name.is_empty():
					elbl = eq.display_name
			return "味方[%s] が装備[%s]を装備済み" % [actor_lbl, elbl]
		"has_status":
			var stid := str(cmd.get("status_id", "")).strip_edges()
			var stlbl := stid if not stid.is_empty() else "(未選択)"
			if status_db != null and not stid.is_empty():
				var st := status_db.get_status_effect_by_id(stid)
				if st != null and not st.display_name.is_empty():
					stlbl = st.display_name
			return "味方[%s] が状態異常[%s]" % [actor_lbl, stlbl]
		"general_condition":
			var cid := str(cmd.get("condition_id", "")).strip_edges()
			var clbl := cid if not cid.is_empty() else "(未選択)"
			if condition_db != null and not cid.is_empty():
				var cd := condition_db.get_condition_by_id(cid)
				if cd != null and not cd.display_name.is_empty():
					clbl = cd.display_name
			return "味方[%s] の汎用条件[%s]が成立" % [actor_lbl, clbl]
	return "味方[%s]" % actor_lbl


static func _format_battle_battler_condition_summary(cmd: Dictionary, db_context: Dictionary) -> String:
	var status_db: StatusEffectDatabase = db_context.get("status_db", null) as StatusEffectDatabase
	var condition_db: ConditionDatabase = db_context.get("condition_db", null) as ConditionDatabase
	var team_lbl := "敵" if str(cmd.get("battler_team", "ally")) == "enemy" else "味方"
	var slot_num := clampi(int(cmd.get("slot_index", 1)), 1, 10)
	var b_lbl := "戦闘バトラー[%s#%d]" % [team_lbl, slot_num]
	var sub := str(cmd.get("battle_sub_type", "hp_rate"))
	var op := str(cmd.get("op", ">="))
	match sub:
		"hp_rate", "mp_rate", "tp_rate":
			var r_lbl := _get_option_label(COND_BATTLE_BATTLER_SUBTYPE_OPTIONS, sub)
			return "%s の %s %s %s%%" % [b_lbl, r_lbl, op, str(float(cmd.get("battle_rate_percent", 50.0)))]
		"hp_value", "mp_value":
			var v_lbl := _get_option_label(COND_BATTLE_BATTLER_SUBTYPE_OPTIONS, sub)
			return "%s の %s %s %d" % [b_lbl, v_lbl, op, int(cmd.get("battle_fixed_value", 0))]
		"tp_value":
			return "%s の TP固定値 %s %s" % [b_lbl, op, str(float(cmd.get("battle_fixed_value", 0.0)))]
		"has_status":
			var stid := str(cmd.get("status_id", "")).strip_edges()
			var stlbl := stid if not stid.is_empty() else "(未選択)"
			if status_db != null and not stid.is_empty():
				var st := status_db.get_status_effect_by_id(stid)
				if st != null and not st.display_name.is_empty():
					stlbl = st.display_name
			return "%s が状態異常[%s]" % [b_lbl, stlbl]
		"general_condition":
			var cid := str(cmd.get("condition_id", "")).strip_edges()
			var clbl := cid if not cid.is_empty() else "(未選択)"
			if condition_db != null and not cid.is_empty():
				var cd := condition_db.get_condition_by_id(cid)
				if cd != null and not cd.display_name.is_empty():
					clbl = cd.display_name
			return "%s の汎用条件[%s]が成立" % [b_lbl, clbl]
	return b_lbl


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
			if battle_manager != null:
				var a_team_str := str(cmd.get("actor_team", "enemy"))
				var a_team := BattleManager.BATTLE_TEAM_PLAYER if a_team_str == "ally" else BattleManager.BATTLE_TEAM_ENEMY
				var a_idx := clampi(int(cmd.get("actor_index", 1)), 1, 10)
				var a_kind := resolve_force_action_kind(cmd)
				# 敵以外で敵限定行動（逃げる・仲間を呼ぶ・変身）が指定されている場合はスルー
				if is_enemy_only_force_action_kind(a_kind) and a_team != BattleManager.BATTLE_TEAM_ENEMY:
					return { "handled": true, "abort_result": "" }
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
				if battle_manager.has_method("enqueue_forced_action_ex"):
					var params := {
						"action_kind": a_kind,
						"skill_id": skid,
						"target_mode": tmode_int,
						"target_index_1based": tidx,
						"target_team": tteam_int,
						"summon_battler_id": str(cmd.get("summon_battler_id", "")).strip_edges(),
						"summon_exp_reduction_rate": clampf(float(cmd.get("summon_exp_reduction_rate", 0.0)), 0.0, 1.0),
						"summon_gold_reduction_rate": clampf(float(cmd.get("summon_gold_reduction_rate", 0.0)), 0.0, 1.0),
						"summon_disable_drop": bool(cmd.get("summon_disable_drop", false)),
						"summon_disable_steal": bool(cmd.get("summon_disable_steal", false)),
						"summon_disable_item_morph": bool(cmd.get("summon_disable_item_morph", false)),
						"transform_battler_id": str(cmd.get("transform_battler_id", "")).strip_edges(),
						"transform_hp_mp_mode": clampi(int(cmd.get("transform_hp_mp_mode", 0)), 0, 2),
					}
					battle_manager.call("enqueue_forced_action_ex", a_team, a_idx, params)
				elif battle_manager.has_method("enqueue_forced_action"):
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
		TYPE_SET_INT_VAR_PLUS,
		TYPE_SET_FLOAT_VAR_PLUS,
		TYPE_SET_STRING_VAR_PLUS,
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
		TYPE_CHANGE_ACTOR_FORMATION_LOCK,
		TYPE_CHANGE_MAP_NAME_DISPLAY,
		TYPE_CHANGE_TRANSPARENCY,
		TYPE_CHANGE_FOLLOWERS,
		TYPE_CHANGE_GOLD,
		TYPE_CHANGE_NAME,
		TYPE_CHANGE_TITLE,
		TYPE_CHANGE_STAT,
		TYPE_CHANGE_EQUIP,
		TYPE_CONTROL_TIMER,
		TYPE_SET_VEHICLE_LOCATION,
		TYPE_CHANGE_WINDOW_SKIN,
		TYPE_CHANGE_ACTOR_GRAPHIC,
		TYPE_CHANGE_VEHICLE_GRAPHIC,
		TYPE_CHANGE_MASTERY,
		TYPE_SET_SKILL_SLOT,
		TYPE_CHANGE_ACTOR_EQUIP_LOCK,
		TYPE_GRANT_RANDOM_ITEM,
		TYPE_STASH_INVENTORY,
		TYPE_RESTORE_INVENTORY,
	]


## 状態・変数・パーティ・セルフ変数操作コマンドをセッションへ即時適用する（UI不要・単体テスト共用）
## event_scope_key が空（＝ゲーム開始時自動実行イベントやマップ外コモンイベント等）の場合、セルフフラグおよびセルフ通常変数は安全にスキップ／0返しする。
static func apply_state_command(
		cmd: Dictionary,
		session: MapRuntimeSession,
		event_scope_key: String = "",
		runtime_context: Dictionary = {}) -> void:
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

		TYPE_CHANGE_MASTERY:
			session.change_actor_mastery(
				str(cmd.get("actor_id", "")),
				str(cmd.get("mastery_id", "")),
				str(cmd.get("operation", "add"))
			)

		TYPE_SET_SKILL_SLOT:
			session.set_actor_skill_slot_by_event(
				str(cmd.get("actor_id", "")),
				str(cmd.get("skill_id", "")),
				str(cmd.get("operation", "equip"))
			)

		TYPE_CHANGE_ACTOR_EQUIP_LOCK:
			session.set_actor_equip_locked(
				str(cmd.get("actor_id", "")),
				bool(cmd.get("locked", true))
			)

		TYPE_GRANT_RANDOM_ITEM:
			var raw_cands = cmd.get("candidates", [])
			if typeof(raw_cands) == TYPE_ARRAY:
				session.grant_random_item(raw_cands as Array)

		TYPE_STASH_INVENTORY:
			session.stash_inventory(clampi(int(cmd.get("slot_idx", 1)), 1, 20))

		TYPE_RESTORE_INVENTORY:
			session.restore_inventory(clampi(int(cmd.get("slot_idx", 1)), 1, 20))

		TYPE_CHANGE_PARTY:
			var aid := str(cmd.get("actor_id", ""))
			var op := str(cmd.get("operation", "add"))
			match op:
				"remove":
					session.remove_party_member(aid)
				"add_to_reserve":
					session.add_party_member_to_reserve(aid, bool(cmd.get("initialize", false)))
				"move_party_to_reserve":
					session.move_party_member_to_reserve(aid)
				"move_reserve_to_party":
					session.move_reserve_member_to_party(aid)
				_:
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
				"float_var":
					operand = round_float_to_int(session.get_float_var(str(cmd.get("other_var_key", "1"))))
				"self_int_var":
					operand = read_self_int_var(session, event_scope_key, int(cmd.get("other_self_slot", 1)))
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
				"self_int_var":
					operand = float(read_self_int_var(session, event_scope_key, int(cmd.get("other_self_slot", 1))))
				_:
					operand = float(cmd.get("const_value", 0.0))
			session.operate_float_var(vkey, vop, operand)

		TYPE_SET_STRING_VAR:
			var vkey := str(cmd.get("var_key", "1"))
			var vop := str(cmd.get("operation", "set"))
			var operand: String = ""
			if vop != "clear":
				var otype := str(cmd.get("operand_type", "const"))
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
			# マップイベント／マップイベントから呼び出されたコモンイベント以外では何も実行しない
			if not is_self_var_context_valid(event_scope_key):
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
			# マップイベント／マップイベントから呼び出されたコモンイベント以外では何も実行しない
			if not is_self_var_context_valid(event_scope_key):
				return
			var slot := int(cmd.get("slot", 1))
			var vop := str(cmd.get("operation", "set"))
			var otype := str(cmd.get("operand_type", "const"))
			var operand: int = 0
			match otype:
				"int_var":
					operand = session.get_int_var(str(cmd.get("other_var_key", "1")))
				"self_int_var":
					operand = read_self_int_var(session, event_scope_key, int(cmd.get("other_self_slot", 1)))
				"random":
					var rmin := int(cmd.get("rand_min", 1))
					var rmax := int(cmd.get("rand_max", 10))
					if rmax < rmin:
						var tmp := rmin
						rmin = rmax
						rmax = tmp
					operand = randi_range(rmin, rmax)
				"float_var":
					operand = round_float_to_int(session.get_float_var(str(cmd.get("other_var_key", "1"))))
				_:
					operand = int(cmd.get("const_value", 0))
			operate_self_int_var_safe(session, event_scope_key, slot, vop, operand)

		TYPE_SET_INT_VAR_PLUS:
			var target_type := str(cmd.get("target_type", "int_var"))
			if target_type == "self_int_var" and not is_self_var_context_valid(event_scope_key):
				return
			var stype := str(cmd.get("source_type", "item_count"))
			var value: int = 0
			var in_battle := runtime_context.get("battle_manager", null) != null
			match stype:
				"item_count":
					value = session.get_item_count(str(cmd.get("item_id", "")).strip_edges())
				"equipment_count":
					value = get_equipment_count_filtered(session, str(cmd.get("equipment_id", "")).strip_edges(), false)
				"forged_equipment_count":
					value = get_equipment_count_filtered(session, str(cmd.get("equipment_id", "")).strip_edges(), true)
				"ally_stat":
					var ally_m := resolve_ally_battler_state(session, str(cmd.get("actor_id", "")), runtime_context)
					value = get_battler_stat_int_value(ally_m, str(cmd.get("stat_key", "current_hp")), session, not in_battle)
				"battle_battler_stat":
					var battle_m := resolve_battle_battler_state(str(cmd.get("battler_team", "ally")), int(cmd.get("slot_index", 1)), runtime_context)
					value = get_battler_stat_int_value(battle_m, str(cmd.get("stat_key", "current_hp")), session, not in_battle)
				"character":
					value = resolve_character_info_value(
						str(cmd.get("character_target_type", "player")),
						str(cmd.get("character_event_id", "")),
						str(cmd.get("character_prop", "map_x")),
						event_scope_key,
						runtime_context
					)
				"other":
					match str(cmd.get("other_kind", "party_count")):
						"party_count":
							value = session.party.size()
						"gold":
							value = session.gold
						"timer":
							value = get_timer_total_seconds(session)
						_:
							value = 0
				_:
					value = 0
			var vop := str(cmd.get("operation", "set"))
			if target_type == "self_int_var":
				operate_self_int_var_safe(session, event_scope_key, int(cmd.get("self_slot", 1)), vop, value)
			else:
				session.operate_int_var(str(cmd.get("var_key", "1")), vop, value)

		TYPE_SET_FLOAT_VAR_PLUS:
			var f_op := str(cmd.get("operation", "set"))
			var f_stype := str(cmd.get("source_type", "ally_ratio"))
			var ratio_key := str(cmd.get("ratio_key", "hp_rate"))
			var in_battle_f := runtime_context.get("battle_manager", null) != null
			var ratio_member: BattlerState = null
			if f_stype == "battle_battler_ratio":
				ratio_member = resolve_battle_battler_state(str(cmd.get("battler_team", "ally")), int(cmd.get("slot_index", 1)), runtime_context)
			else:
				ratio_member = resolve_ally_battler_state(session, str(cmd.get("actor_id", "")), runtime_context)
			var ratio_val := get_battler_stat_ratio_value(ratio_member, ratio_key, session, not in_battle_f)
			session.operate_float_var(str(cmd.get("var_key", "1")), f_op, ratio_val)

		TYPE_SET_STRING_VAR_PLUS:
			var s_op := str(cmd.get("operation", "set"))
			var str_val := ""
			if s_op != "clear":
				var s_stype := str(cmd.get("source_type", "party_member_id"))
				if s_stype == "other":
					if str(cmd.get("other_kind", "map_id")) == "map_id":
						str_val = session.current_map_id
				else:
					str_val = get_party_member_battler_id_at(session, int(cmd.get("slot_index", 1)))
			session.operate_string_var(str(cmd.get("var_key", "1")), s_op, str_val)

		TYPE_CHANGE_MENU_ACCESS:
			session.set_system_restriction("menu", not bool(cmd.get("enabled", true)))

		TYPE_CHANGE_SAVE_ACCESS:
			session.set_system_restriction("save", not bool(cmd.get("enabled", true)))

		TYPE_CHANGE_ENCOUNTER_ACCESS:
			session.set_system_restriction("encounter", not bool(cmd.get("enabled", true)))

		TYPE_SET_ESCAPE_LOCATION:
			if not cmd.has("mode") and cmd.has("location_id"):
				session.set_escape_location_id(str(cmd.get("location_id", "")))
				return
			var emode := str(cmd.get("mode", "direct")).strip_edges()
			if emode == "remove":
				session.clear_escape_location()
				return
			var target_map_id := ""
			var target_x := 0
			var target_y := 0
			if emode == "variable":
				var m_num := session.get_int_var(str(cmd.get("map_id_var_key", "1")))
				target_map_id = DatabaseStorage.resolve_map_id_from_numeric_id(m_num)
				target_x = session.get_int_var(str(cmd.get("x_var_key", "1")))
				target_y = session.get_int_var(str(cmd.get("y_var_key", "1")))
			else:
				var m_num := int(cmd.get("map_id_int", 0))
				target_map_id = DatabaseStorage.resolve_map_id_from_numeric_id(m_num)
				if target_map_id.is_empty():
					target_map_id = str(cmd.get("map_id", "")).strip_edges()
				target_x = int(cmd.get("target_x", 0))
				target_y = int(cmd.get("target_y", 0))
			if target_map_id.is_empty():
				return
			var mdata := DatabaseStorage.load_map_by_id(target_map_id, false)
			if mdata != null:
				target_x = clampi(target_x, 0, maxi(0, mdata.width - 1))
				target_y = clampi(target_y, 0, maxi(0, mdata.height - 1))
			else:
				target_x = maxi(0, target_x)
				target_y = maxi(0, target_y)
			session.set_escape_location_point(target_map_id, target_x, target_y)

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

		TYPE_CHANGE_ACTOR_FORMATION_LOCK:
			session.set_actor_formation_locked(
				str(cmd.get("actor_id", "")),
				bool(cmd.get("locked", true))
			)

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
			var resolved_aid := session.resolve_ally_actor_id_by_ref(
				str(cmd.get("actor_source_type", "actor")),
				str(cmd.get("actor_id", "")),
				str(cmd.get("actor_var_key", "1"))
			)
			if resolved_aid.is_empty():
				return
			session.change_actor_equipment_by_event(
				resolved_aid,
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

		TYPE_SET_VEHICLE_LOCATION:
			var vtype := MapRuntimeSession.vehicle_key_to_type(str(cmd.get("vehicle_type", "ship")))
			if vtype == MapRuntimeSession.VEHICLE_NONE:
				return
			var mode := str(cmd.get("mode", "direct")).strip_edges()
			if mode == "remove":
				session.clear_vehicle_location(vtype)
				return
			var target_map_id := ""
			var target_x := 0
			var target_y := 0
			if mode == "variable":
				var m_num := session.get_int_var(str(cmd.get("map_id_var_key", "1")))
				target_map_id = DatabaseStorage.resolve_map_id_from_numeric_id(m_num)
				target_x = session.get_int_var(str(cmd.get("x_var_key", "1")))
				target_y = session.get_int_var(str(cmd.get("y_var_key", "1")))
			else:
				var m_num := int(cmd.get("map_id_int", 0))
				target_map_id = DatabaseStorage.resolve_map_id_from_numeric_id(m_num)
				if target_map_id.is_empty():
					target_map_id = str(cmd.get("map_id", "")).strip_edges()
				target_x = int(cmd.get("target_x", 0))
				target_y = int(cmd.get("target_y", 0))
			if target_map_id.is_empty():
				return
			var mdata := DatabaseStorage.load_map_by_id(target_map_id, false)
			if mdata != null:
				target_x = clampi(target_x, 0, maxi(0, mdata.width - 1))
				target_y = clampi(target_y, 0, maxi(0, mdata.height - 1))
			else:
				target_x = maxi(0, target_x)
				target_y = maxi(0, target_y)
			session.set_vehicle_location(vtype, target_map_id, target_x, target_y)

		TYPE_CHANGE_WINDOW_SKIN:
			session.set_window_skin_path_override(str(cmd.get("window_skin_path", "")))

		TYPE_CHANGE_ACTOR_GRAPHIC:
			session.set_actor_graphic(
				str(cmd.get("actor_id", "")),
				str(cmd.get("slot_key", "walk_graphic_path")),
				str(cmd.get("graphic_value", ""))
			)

		TYPE_CHANGE_VEHICLE_GRAPHIC:
			var vg_vtype := MapRuntimeSession.vehicle_key_to_type(str(cmd.get("vehicle_type", "ship")))
			if vg_vtype != MapRuntimeSession.VEHICLE_NONE:
				session.set_vehicle_walk_graphic_path(vg_vtype, str(cmd.get("graphic_path", "")))


static func is_self_scoped_condition(cmd: Dictionary) -> bool:
	var ctype := str(cmd.get("condition_type", "flag"))
	if ctype == "self_flag" or ctype == "self_int_var":
		return true
	if str(cmd.get("rhs_type", "const")) == "self_int_var":
		return true
	return false


## 条件分岐コマンドの条件式を評価して真偽を返す（UI不要・単体テスト共用）
static func evaluate_condition(
		cmd: Dictionary,
		session: MapRuntimeSession,
		event_scope_key: String = "",
		runtime_context: Dictionary = {}) -> bool:
	if session == null:
		return false
	var ctype := str(cmd.get("condition_type", "flag"))
	var op := str(cmd.get("op", ">="))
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
			if not is_self_var_context_valid(event_scope_key):
				return false
			var actual := session.get_self_flag(event_scope_key, int(cmd.get("self_slot", 1)))
			var expected := bool(cmd.get("expected_flag", true))
			return actual == expected

		"self_int_var":
			if not is_self_var_context_valid(event_scope_key):
				return false
			var lhs: int = read_self_int_var(session, event_scope_key, int(cmd.get("self_slot", 1)))
			var rtype := str(cmd.get("rhs_type", "const"))
			var rhs: int = int(cmd.get("int_value", 0))
			if rtype == "int_var":
				rhs = session.get_int_var(str(cmd.get("rhs_var_key", "2")))
			elif rtype == "self_int_var":
				rhs = read_self_int_var(session, event_scope_key, int(cmd.get("rhs_self_slot", 2)))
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

		"timer":
			return evaluate_timer_condition(cmd, session)

		"ally_character":
			return evaluate_ally_sub_condition(cmd, session, runtime_context)

		"battle_battler":
			return evaluate_battle_battler_sub_condition(cmd, session, runtime_context)

		"character":
			return evaluate_character_direction_condition(cmd, event_scope_key, runtime_context)

		"vehicle":
			var vtype := MapRuntimeSession.vehicle_key_to_type(str(cmd.get("vehicle_type", "ship")))
			if vtype == MapRuntimeSession.VEHICLE_NONE:
				return false
			return session.current_vehicle == vtype

		"forged_equipment_count":
			return _compare_int(session.get_forged_equipment_count(), op, maxi(0, int(cmd.get("forged_count_value", 1))))

		"difficulty":
			return evaluate_difficulty_condition(cmd, session)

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


## ネスト構造を持つコマンドの子コマンド配列一覧を { "commands": Array, "is_loop": bool } 形式で返す。
static func get_child_command_entries(cmd: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var t := str(cmd.get("type", ""))
	match t:
		TYPE_LOOP:
			var loop_cmds = cmd.get("commands", [])
			if typeof(loop_cmds) == TYPE_ARRAY:
				result.append({ "commands": loop_cmds, "is_loop": true })
		TYPE_CONDITIONAL_BRANCH:
			var then_cmds = cmd.get("then_commands", [])
			if typeof(then_cmds) == TYPE_ARRAY:
				result.append({ "commands": then_cmds, "is_loop": false })
			var else_cmds = cmd.get("else_commands", [])
			if typeof(else_cmds) == TYPE_ARRAY:
				result.append({ "commands": else_cmds, "is_loop": false })
		TYPE_SHOW_CHOICES:
			var raw_choices = cmd.get("choices", [])
			if typeof(raw_choices) == TYPE_ARRAY:
				for ch in raw_choices:
					if typeof(ch) == TYPE_DICTIONARY:
						var ch_cmds = (ch as Dictionary).get("commands", [])
						if typeof(ch_cmds) == TYPE_ARRAY:
							result.append({ "commands": ch_cmds, "is_loop": false })
			var cancel_cmds = cmd.get("cancel_commands", [])
			if typeof(cancel_cmds) == TYPE_ARRAY:
				result.append({ "commands": cancel_cmds, "is_loop": false })
		TYPE_BATTLE:
			for key: String in ["win_commands", "escape_commands", "lose_commands"]:
				var b_cmds = cmd.get(key, [])
				if typeof(b_cmds) == TYPE_ARRAY:
					result.append({ "commands": b_cmds, "is_loop": false })
		TYPE_STAFF_ROLL:
			var post_cmds = cmd.get("post_commands", [])
			if typeof(post_cmds) == TYPE_ARRAY:
				result.append({ "commands": post_cmds, "is_loop": false })
	return result


## イベント全体（ネスト配下を含む）から定義済みのラベル名一覧を出現順・重複なしで収集する。
static func collect_label_names(commands: Array) -> PackedStringArray:
	var names := PackedStringArray()
	var seen: Dictionary = {}
	_collect_label_names_recursive(commands, names, seen)
	return names


static func _collect_label_names_recursive(commands: Array, out_names: PackedStringArray, seen: Dictionary) -> void:
	for raw_cmd in commands:
		if typeof(raw_cmd) != TYPE_DICTIONARY:
			continue
		var cmd: Dictionary = raw_cmd
		if str(cmd.get("type", "")) == TYPE_LABEL:
			var lbl := str(cmd.get("label_name", "")).strip_edges()
			if not lbl.is_empty() and not seen.has(lbl):
				seen[lbl] = true
				out_names.push_back(lbl)
		for entry: Dictionary in get_child_command_entries(cmd):
			_collect_label_names_recursive(entry["commands"], out_names, seen)


const NUMBER_INPUT_MIN_DIGITS := 1
const NUMBER_INPUT_MAX_DIGITS := 12


## 数値入力の桁数を 1〜12 の範囲にクランプする。
static func clamp_number_input_digits(digits: int) -> int:
	return clampi(digits, NUMBER_INPUT_MIN_DIGITS, NUMBER_INPUT_MAX_DIGITS)


## 数値入力の値を指定桁数（0 〜 10^digits - 1）および通常変数範囲にクランプする。
static func clamp_number_input_value(value: int, digits: int) -> int:
	var d := clamp_number_input_digits(digits)
	var max_val := 0
	for _i in range(d):
		max_val = max_val * 10 + 9
	return MapRuntimeSession.clamp_int_var(clampi(value, 0, max_val))


## 現在の所持アイテム（個数 > 0）を選択肢配列 { "id": String, "label": String, "count": int } 形式で収集する。
static func collect_selectable_items(session: MapRuntimeSession) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if session == null:
		return result
	var skill_db: SkillDatabase = session.skill_db
	var added: Dictionary = {}
	var non_item_skill_ids: Dictionary = {}
	if skill_db != null:
		for sk: SkillData in skill_db.skills:
			if sk == null:
				continue
			var item_id := sk.skill_id.strip_edges()
			if item_id.is_empty():
				continue
			if sk.action_type != BattleAction.ACTION_TYPE_ITEM:
				non_item_skill_ids[item_id] = true
				continue
			if added.has(item_id):
				continue
			var cnt := session.get_item_count(item_id)
			if cnt <= 0:
				continue
			var disp := sk.display_name if not sk.display_name.strip_edges().is_empty() else item_id
			added[item_id] = true
			result.append({
				"id": item_id,
				"label": "%s ×%d" % [disp, cnt],
				"count": cnt,
			})
	# SkillDatabase 未登録でも inventory_items に残っているアイテムがあればIDで補完（非アイテムスキルは除外）
	for raw_key in session.inventory_items.keys():
		var item_id := str(raw_key).strip_edges()
		if item_id.is_empty() or added.has(item_id) or non_item_skill_ids.has(item_id):
			continue
		var cnt := int(session.inventory_items.get(raw_key, 0))
		if cnt <= 0:
			continue
		added[item_id] = true
		result.append({
			"id": item_id,
			"label": "%s ×%d" % [item_id, cnt],
			"count": cnt,
		})
	return result


## ルートコマンド配列配下から指定ラベル名に一致する最初のラベルへの実行パスを返す。
## 各要素は { "commands": Array, "index": int, "is_loop": bool }。見つからない場合は空配列。
static func find_label_path(commands: Array, target_label: String) -> Array[Dictionary]:
	var clean_target := target_label.strip_edges()
	if clean_target.is_empty():
		return []
	return _find_label_path_recursive(commands, clean_target, false)


static func _find_label_path_recursive(commands: Array, clean_target: String, is_loop: bool) -> Array[Dictionary]:
	for i in range(commands.size()):
		var raw_cmd = commands[i]
		if typeof(raw_cmd) != TYPE_DICTIONARY:
			continue
		var cmd: Dictionary = raw_cmd
		if str(cmd.get("type", "")) == TYPE_LABEL and str(cmd.get("label_name", "")).strip_edges() == clean_target:
			var found: Array[Dictionary] = [
				{
					"commands": commands,
					"index": i,
					"is_loop": is_loop,
				}
			]
			return found
		for entry: Dictionary in get_child_command_entries(cmd):
			var sub_path := _find_label_path_recursive(entry["commands"], clean_target, bool(entry["is_loop"]))
			if not sub_path.is_empty():
				var full_path: Array[Dictionary] = [
					{
						"commands": commands,
						"index": i,
						"is_loop": is_loop,
					}
				]
				full_path.append_array(sub_path)
				return full_path
	return []


## 指定位置の情報取得コマンドで取得する値を解決する（UI不要・単体テスト共用）
static func resolve_location_info_value(
	info_type: String,
	pos: Vector2i,
	map_data: MapData,
	tileset: MapTilesetData,
	event_id_override: int = -1
) -> int:
	if map_data == null or not map_data.is_in_bounds(pos):
		match info_type:
			"layer1_tile_id", "layer2_tile_id", "layer3_tile_id":
				return MapData.EMPTY_TILE
			_:
				return 0
	match info_type:
		"terrain_tag":
			return map_data.get_terrain_tag_at(pos, tileset)
		"background_tag":
			return map_data.get_background_tag_at(pos, tileset)
		"event_id":
			return event_id_override if event_id_override >= 0 else map_data.get_event_numeric_id_at(pos)
		"layer1_tile_id":
			return map_data.get_tile(1, pos)
		"layer2_tile_id":
			return map_data.get_tile(2, pos)
		"layer3_tile_id":
			return map_data.get_tile(3, pos)
		"region":
			return map_data.get_region(pos)
	return 0


## 移動ルートの1ステップ分のデフォルト辞書を生成する（全26種対応）
static func create_default_move_route_step(code: String) -> Dictionary:
	var c := code.strip_edges()
	match c:
		"self_flag_on", "self_flag_off":
			return { "code": c, "slot": 1 }
		"change_speed":
			return { "code": c, "speed": 3 }
		"change_frequency":
			return { "code": c, "frequency": 3 }
		"change_opacity":
			return { "code": c, "opacity": 255 }
		"play_se":
			return { "code": c, "audio_id": "" }
		_:
			for entry: Dictionary in MOVE_ROUTE_ACTION_LIST:
				if str(entry.get("code", "")) == c:
					return { "code": c }
			return { "code": "move_down" }


## 移動ルートコマンド辞書を正規化する（「動作を繰り返す」と「完了までウェイト」の排他も強制適用）
static func normalize_move_route_command(cmd: Dictionary) -> Dictionary:
	var target_type := str(cmd.get("target_type", MOVE_ROUTE_TARGET_THIS_EVENT)).strip_edges()
	if not (target_type in [MOVE_ROUTE_TARGET_PLAYER, MOVE_ROUTE_TARGET_THIS_EVENT, MOVE_ROUTE_TARGET_EVENT_ID]):
		target_type = MOVE_ROUTE_TARGET_THIS_EVENT
	var target_event_id := str(cmd.get("target_event_id", "")).strip_edges()
	var repeat := bool(cmd.get("repeat", false))
	var skippable := bool(cmd.get("skippable", false))
	var wait_for_completion := bool(cmd.get("wait_for_completion", true))
	# 排他制御: 「動作を繰り返す」と「移動が完了するまでウェイト」は同時に ON できない
	if repeat:
		wait_for_completion = false
	var raw_route: Array = cmd.get("route", []) if (cmd.get("route", []) is Array) else []
	var norm_route: Array = []
	for item in raw_route:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var d: Dictionary = item
		var code := str(d.get("code", "")).strip_edges()
		if code.is_empty():
			continue
		var step := create_default_move_route_step(code)
		if str(step.get("code", "")) != code:
			continue
		match code:
			"self_flag_on", "self_flag_off":
				step["slot"] = clampi(int(d.get("slot", 1)), 1, 5)
			"change_speed":
				step["speed"] = clampi(int(d.get("speed", 3)), 1, 5)
			"change_frequency":
				step["frequency"] = clampi(int(d.get("frequency", 3)), 1, 5)
			"change_opacity":
				step["opacity"] = clampi(int(d.get("opacity", 255)), 0, 255)
			"play_se":
				step["audio_id"] = str(d.get("audio_id", "")).strip_edges()
		norm_route.append(step)
	return {
		"type": TYPE_SET_MOVE_ROUTE,
		"target_type": target_type,
		"target_event_id": target_event_id,
		"route": norm_route,
		"repeat": repeat,
		"skippable": skippable,
		"wait_for_completion": wait_for_completion,
	}


## 移動ルート内の1ステップの要約ラベルを返す
static func format_move_route_step_summary(step: Dictionary, db_context: Dictionary = {}) -> String:
	var code := str(step.get("code", "")).strip_edges()
	match code:
		"self_flag_on":
			return "セルフフラグON [%d]" % clampi(int(step.get("slot", 1)), 1, 5)
		"self_flag_off":
			return "セルフフラグOFF [%d]" % clampi(int(step.get("slot", 1)), 1, 5)
		"change_speed":
			var spd := clampi(int(step.get("speed", 3)), 1, 5)
			var spd_lbl := str(spd)
			for opt: Dictionary in MapEventPageData.MOVE_SPEED_OPTIONS:
				if int(opt.get("id", 0)) == spd:
					spd_lbl = str(opt.get("label", spd_lbl))
					break
			return "移動速度の変更 (%s)" % spd_lbl
		"change_frequency":
			var freq := clampi(int(step.get("frequency", 3)), 1, 5)
			var freq_lbl := str(freq)
			for opt: Dictionary in MapEventPageData.MOVE_FREQUENCY_OPTIONS:
				if int(opt.get("id", 0)) == freq:
					freq_lbl = str(opt.get("label", freq_lbl))
					break
			return "移動頻度の変更 (%s)" % freq_lbl
		"change_opacity":
			return "不透明度の変更 (%d)" % clampi(int(step.get("opacity", 255)), 0, 255)
		"play_se":
			var aid := str(step.get("audio_id", "")).strip_edges()
			var se_db: Object = db_context.get("se_db", null)
			var se_lbl := "(未選択)" if aid.is_empty() else _format_db_key(aid, se_db)
			return "SEの再生 (%s)" % se_lbl
	for entry: Dictionary in MOVE_ROUTE_ACTION_LIST:
		if str(entry.get("code", "")) == code:
			return str(entry.get("label", code))
	return code


## アニメーション表示コマンドの点（始点・中間点・終点）のデフォルト辞書を生成する。
static func create_default_animation_point(point_role: String, is_battle: bool) -> Dictionary:
	var default_mode := "screen_center"
	if point_role == "mid":
		default_mode = "same_as_start"
	elif point_role == "end":
		default_mode = "same_as_start"
	elif is_battle:
		default_mode = "battler"
	else:
		default_mode = "this_event"
	return {
		"mode": default_mode,
		"event_id": "",
		"battler_team": "enemy",
		"battler_index": 1,
		"anchor_pos": AnimationPartData.ANIM_ANCHOR_CENTER,
		"x": 0.0,
		"y": 0.0,
		"x_var_key": "1",
		"y_var_key": "1",
	}


## アニメーション表示コマンドの点辞書を安全に正規化する。
static func normalize_animation_point(raw_point: Variant, point_role: String, is_battle: bool) -> Dictionary:
	var base := create_default_animation_point(point_role, is_battle)
	if typeof(raw_point) != TYPE_DICTIONARY:
		return base
	var d: Dictionary = raw_point
	var valid_modes := PackedStringArray()
	var opts := BATTLE_ANIM_POINT_MODE_OPTIONS if is_battle else MAP_ANIM_POINT_MODE_OPTIONS
	for opt: Dictionary in opts:
		var mid := str(opt.get("id", ""))
		if point_role == "start" and (mid == "same_as_start" or mid == "same_as_mid"):
			continue
		if point_role == "mid" and mid == "same_as_mid":
			continue
		valid_modes.push_back(mid)
	var mode := str(d.get("mode", base["mode"])).strip_edges()
	if not valid_modes.has(mode):
		mode = str(base["mode"])
	var team := str(d.get("battler_team", "enemy")).strip_edges()
	if team != "ally" and team != "enemy":
		team = "enemy"
	var anchor := int(d.get("anchor_pos", AnimationPartData.ANIM_ANCHOR_CENTER))
	if anchor < AnimationPartData.ANIM_ANCHOR_CENTER or anchor > AnimationPartData.ANIM_ANCHOR_FEET:
		anchor = AnimationPartData.ANIM_ANCHOR_CENTER
	return {
		"mode": mode,
		"event_id": str(d.get("event_id", "")).strip_edges(),
		"battler_team": team,
		"battler_index": clampi(int(d.get("battler_index", 1)), 1, 10),
		"anchor_pos": anchor,
		"x": float(d.get("x", 0.0)),
		"y": float(d.get("y", 0.0)),
		"x_var_key": str(d.get("x_var_key", "1")).strip_edges() if not str(d.get("x_var_key", "1")).strip_edges().is_empty() else "1",
		"y_var_key": str(d.get("y_var_key", "1")).strip_edges() if not str(d.get("y_var_key", "1")).strip_edges().is_empty() else "1",
	}


## モード選択肢を役割（start/mid/end）でフィルタして返す。
static func get_animation_point_mode_options(point_role: String, is_battle: bool) -> Array[Dictionary]:
	var src := BATTLE_ANIM_POINT_MODE_OPTIONS if is_battle else MAP_ANIM_POINT_MODE_OPTIONS
	var out: Array[Dictionary] = []
	for opt: Dictionary in src:
		var mid := str(opt.get("id", ""))
		if point_role == "start" and (mid == "same_as_start" or mid == "same_as_mid"):
			continue
		if point_role == "mid" and mid == "same_as_mid":
			continue
		out.append(opt)
	return out


static func _format_animation_set_label(set_id: String, anim_db: Object) -> String:
	if anim_db != null and anim_db.has_method("get_set_by_id"):
		var s: AnimationSetData = anim_db.call("get_set_by_id", set_id) as AnimationSetData
		if s != null:
			var disp := s.display_name.strip_edges()
			return disp if not disp.is_empty() else set_id
	return set_id


static func _get_anchor_label(anchor_pos: int) -> String:
	for opt: Dictionary in ANIM_ANCHOR_POS_OPTIONS:
		if int(opt.get("id", -1)) == anchor_pos:
			return str(opt.get("label", "中央"))
	return "中央"


## アニメーション点の要約文字列を生成する（マップ・バトル共通）。
static func format_animation_point_summary(pt: Dictionary, is_battle: bool, db_context: Dictionary = {}) -> String:
	var mode := str(pt.get("mode", "screen_center"))
	var int_db: Object = db_context.get("int_var_name_db", null)
	var anchor_lbl := _get_anchor_label(int(pt.get("anchor_pos", AnimationPartData.ANIM_ANCHOR_CENTER)))
	match mode:
		"player":
			return "プレイヤー(%s)" % anchor_lbl
		"this_event":
			return "このイベント(%s)" % anchor_lbl
		"event_id":
			var eid := str(pt.get("event_id", "")).strip_edges()
			return "イベント[%s](%s)" % [eid if not eid.is_empty() else "未指定", anchor_lbl]
		"battler":
			var team_lbl := "味方" if str(pt.get("battler_team", "enemy")) == "ally" else "敵"
			return "%s#%d(%s)" % [team_lbl, clampi(int(pt.get("battler_index", 1)), 1, 10), anchor_lbl]
		"screen_center":
			return "画面中央"
		"direct":
			return "(%d, %d)" % [int(round(float(pt.get("x", 0.0)))), int(round(float(pt.get("y", 0.0))))]
		"variable":
			return "(IntVar[%s], IntVar[%s])" % [
				_format_db_key(str(pt.get("x_var_key", "1")), int_db),
				_format_db_key(str(pt.get("y_var_key", "1")), int_db),
			]
		"same_as_start":
			return "始点と同じ"
		"same_as_mid":
			return "中間点と同じ"
	return "画面中央" if is_battle else "このイベント"


## マップ・バトル共通でアニメーション点の座標を解決する。
## resolver(pt: Dictionary, anchor_pos: int) -> Variant (Vector2 を返せば採用、null なら画面中央へフォールバック)
static func resolve_animation_point_position(
		pt: Dictionary,
		is_battle: bool,
		session: MapRuntimeSession,
		resolver: Callable,
		screen_center: Vector2,
		start_pos: Vector2,
		mid_pos: Vector2 = Vector2.ZERO,
		has_mid: bool = false) -> Vector2:
	var mode := str(pt.get("mode", "screen_center"))
	var anchor_pos := int(pt.get("anchor_pos", AnimationPartData.ANIM_ANCHOR_CENTER))
	match mode:
		"same_as_start":
			return start_pos
		"same_as_mid":
			return mid_pos if has_mid else start_pos
		"screen_center":
			return screen_center
		"direct":
			return Vector2(float(pt.get("x", 0.0)), float(pt.get("y", 0.0)))
		"variable":
			if session != null:
				return Vector2(
					float(session.get_int_var(str(pt.get("x_var_key", "1")))),
					float(session.get_int_var(str(pt.get("y_var_key", "1"))))
				)
			return screen_center
		"player", "this_event", "event_id", "battler":
			if resolver.is_valid():
				var resolved: Variant = resolver.call(pt, anchor_pos)
				if resolved is Vector2:
					return resolved as Vector2
			return screen_center
	return screen_center if is_battle else start_pos


# ============================================================================
# 変数操作・変数操作＋ 共通ヘルパー関数群
# ============================================================================

static func _get_option_label(options: Array[Dictionary], target_id: String) -> String:
	for opt: Dictionary in options:
		if str(opt.get("id", "")) == target_id:
			return str(opt.get("label", target_id))
	return target_id


## 小数を四捨五入（Math::round 準拠）して通常変数の整数範囲へ安全に変換する。
static func round_float_to_int(value: float) -> int:
	if is_nan(value) or is_inf(value):
		return 0
	var rounded: float = round(value)
	if rounded >= float(MapRuntimeSession.INT_VAR_MAX):
		return MapRuntimeSession.INT_VAR_MAX
	if rounded <= float(MapRuntimeSession.INT_VAR_MIN):
		return MapRuntimeSession.INT_VAR_MIN
	return MapRuntimeSession.clamp_int_var(int(rounded))


## セルフ変数が有効なコンテキスト（マップイベント／マップイベントから呼び出されたコモンイベント）か判定する。
static func is_self_var_context_valid(event_scope_key: String) -> bool:
	return not event_scope_key.strip_edges().is_empty()


## コンテキスト判定付きでセルフ通常変数（1〜5）を読み取る。無効コンテキスト時は 0 を返す。
static func read_self_int_var(session: MapRuntimeSession, event_scope_key: String, slot: int) -> int:
	if session == null or not is_self_var_context_valid(event_scope_key):
		return 0
	var clamped_slot := clampi(slot, MapRuntimeSession.SELF_SLOT_MIN, MapRuntimeSession.SELF_SLOT_MAX)
	return session.get_self_int_var(event_scope_key, clamped_slot)


## コンテキスト判定付きでセルフ通常変数（1〜5）へ書き込む。無効コンテキスト時はスキップして false を返す。
static func write_self_int_var(session: MapRuntimeSession, event_scope_key: String, slot: int, value: int) -> bool:
	if session == null or not is_self_var_context_valid(event_scope_key):
		return false
	var clamped_slot := clampi(slot, MapRuntimeSession.SELF_SLOT_MIN, MapRuntimeSession.SELF_SLOT_MAX)
	session.set_self_int_var(event_scope_key, clamped_slot, value)
	return true


## コンテキスト判定・スロットクランプ付きでセルフ通常変数（1〜5）へ演算を適用する。無効コンテキスト時はスキップして false を返す。
static func operate_self_int_var_safe(session: MapRuntimeSession, event_scope_key: String, slot: int, op: String, operand: int) -> bool:
	if session == null or not is_self_var_context_valid(event_scope_key):
		return false
	var clamped_slot := clampi(slot, MapRuntimeSession.SELF_SLOT_MIN, MapRuntimeSession.SELF_SLOT_MAX)
	session.operate_self_int_var(event_scope_key, clamped_slot, op, operand)
	return true


## 非錬成装備のみ／錬成装備のみを厳密に区別して所持個数を取得する。
static func get_equipment_count_filtered(session: MapRuntimeSession, equip_id: String, forged_only: bool) -> int:
	if session == null:
		return 0
	var clean_id := equip_id.strip_edges()
	if clean_id.is_empty():
		return 0
	var eq: EquipmentData = session.get_equipment_data(clean_id)
	if forged_only:
		if eq != null and not eq.is_forged_equipment:
			return 0
		var cnt := 0
		for inst_raw in session.forged_instances.values():
			var inst := inst_raw as ForgedEquipmentInstance
			if inst != null and inst.base_equipment_id == clean_id:
				cnt += 1
		return cnt
	if eq != null and eq.is_forged_equipment:
		return 0
	return maxi(0, int(session.inventory_equipments.get(clean_id, 0)))


## 指定された味方バトラーID（is_ally 限定）の実行時 BattlerState を解決する。
static func resolve_ally_battler_state(
		session: MapRuntimeSession,
		actor_id: String,
		runtime_context: Dictionary = {}) -> BattlerState:
	var aid := actor_id.strip_edges()
	if aid.is_empty():
		return null
	# 戦闘中なら戦闘側の最新状態を優先参照する
	var battle_allies = runtime_context.get("battle_ally_states", [])
	if battle_allies is Array:
		for raw_b in battle_allies:
			if raw_b is BattlerState:
				var bs := raw_b as BattlerState
				var src := bs.get_source_data()
				if src != null and src.is_ally and src.battler_id == aid:
					return bs
	if session == null:
		return null
	for m: BattlerState in session.party:
		if m == null:
			continue
		var src := m.get_source_data()
		if src != null and src.is_ally and src.battler_id == aid:
			return m
	if session.reserve_actors.has(aid) and session.reserve_actors[aid] is BattlerState:
		var rm := session.reserve_actors[aid] as BattlerState
		var rsrc := rm.get_source_data()
		if rsrc == null or rsrc.is_ally:
			return rm
	return null


## 戦闘中バトラー配列から陣営（"ally" / "enemy"）・スロット番号（1〜10）の BattlerState を解決する。
## 非戦闘中や該当スロット不在時は null を返す。
static func resolve_battle_battler_state(
		team: String,
		slot_index: int,
		runtime_context: Dictionary = {}) -> BattlerState:
	if slot_index < 1 or slot_index > 10:
		return null
	var idx := slot_index - 1
	var raw_allies = runtime_context.get("battle_ally_states", [])
	var raw_enemies = runtime_context.get("battle_enemy_states", [])
	var allies: Array = raw_allies if (raw_allies is Array) else []
	var enemies: Array = raw_enemies if (raw_enemies is Array) else []
	if allies.is_empty() and enemies.is_empty():
		return null
	if team == "enemy":
		# 敵は troop_slot_index 一致を優先（逃走済みは除外）
		for raw_e in enemies:
			if raw_e is BattlerState:
				var eb := raw_e as BattlerState
				if not eb.is_escaped() and eb.get_troop_slot_index() == idx:
					return eb
		if idx < enemies.size() and enemies[idx] is BattlerState:
			var eb2 := enemies[idx] as BattlerState
			if not eb2.is_escaped() and (eb2.get_troop_slot_index() < 0 or eb2.get_troop_slot_index() == idx):
				return eb2
		return null
	if idx < allies.size() and allies[idx] is BattlerState:
		return allies[idx] as BattlerState
	return null


## バトラーの能力値16項目を整数値として取得する（対象不在時は 0）。
static func get_battler_stat_int_value(
		member: BattlerState,
		stat_key: String,
		session: MapRuntimeSession = null,
		sync_condition_ctx: bool = true) -> int:
	if member == null:
		return 0
	if sync_condition_ctx and session != null:
		member.set_condition_context(session.condition_db, session.tag_condition_db, 1)
	match stat_key:
		"current_hp":
			return member.get_current_hp()
		"current_mp":
			return member.get_current_mp()
		"current_tp":
			return round_float_to_int(member.get_current_tp())
		"max_hp":
			return member.get_max_hp()
		"max_mp":
			return member.get_max_mp()
		"max_tp":
			return member.get_max_tp()
		"attack":
			return member.get_effective_attack()
		"defense":
			return member.get_effective_defense()
		"magic_attack":
			return member.get_effective_magic_attack()
		"magic_defense":
			return member.get_effective_magic_defense()
		"agility":
			return member.get_effective_agility()
		"custom_1":
			return member.get_effective_custom_stat_1()
		"custom_2":
			return member.get_effective_custom_stat_2()
		"custom_3":
			return member.get_effective_custom_stat_3()
		"custom_4":
			return member.get_effective_custom_stat_4()
		"custom_5":
			return member.get_effective_custom_stat_5()
	return 0


## バトラーの現在HP/MP/TP割合（0.0〜1.0+）を取得する。対象不在・最大値0以下時はゼロ除算を防ぎ 0.0 を返す。
static func get_battler_stat_ratio_value(
		member: BattlerState,
		ratio_key: String,
		session: MapRuntimeSession = null,
		sync_condition_ctx: bool = true) -> float:
	if member == null:
		return 0.0
	if sync_condition_ctx and session != null:
		member.set_condition_context(session.condition_db, session.tag_condition_db, 1)
	match ratio_key:
		"hp_rate":
			var max_hp := member.get_max_hp()
			if max_hp <= 0:
				return 0.0
			return float(member.get_current_hp()) / float(max_hp)
		"mp_rate":
			var max_mp := member.get_max_mp()
			if max_mp <= 0:
				return 0.0
			return float(member.get_current_mp()) / float(max_mp)
		"tp_rate":
			var max_tp := member.get_max_tp()
			if max_tp <= 0:
				return 0.0
			return float(member.get_current_tp()) / float(max_tp)
	return 0.0


## タイマーの残り秒数（1分あたり+60秒）を返す。停止中またはセッション不在時は -1 を返す。
static func get_timer_total_seconds(session: MapRuntimeSession) -> int:
	if session == null or not session.timer_active:
		return -1
	return clampi(int(ceil(maxf(0.0, session.timer_seconds))), 0, 99 * 60 + 59)


## MapEventData.Direction を向き数値（下=2、左=4、右=6、上=8）へ変換する。
static func convert_direction_to_numpad(dir: int) -> int:
	match dir:
		MapEventData.Direction.DOWN:
			return 2
		MapEventData.Direction.LEFT:
			return 4
		MapEventData.Direction.RIGHT:
			return 6
		MapEventData.Direction.UP:
			return 8
	return 0


## キャラクター（プレイヤー／このイベント／イベントID指定）のマップ座標・向き・画面座標を整数で取得する。
## 対象キャラが存在しない場合は 0 を返す。
static func resolve_character_info_value(
		target_type: String,
		event_id: String,
		prop: String,
		event_scope_key: String,
		runtime_context: Dictionary = {}) -> int:
	var target_node: MapCharacterNode = null
	var resolver = runtime_context.get("character_resolver", Callable())
	if resolver is Callable and (resolver as Callable).is_valid():
		var resolved = (resolver as Callable).call(target_type, event_id, event_scope_key)
		if resolved is MapCharacterNode:
			target_node = resolved as MapCharacterNode
		elif typeof(resolved) == TYPE_DICTIONARY:
			var info := resolved as Dictionary
			match prop:
				"map_x":
					return int(info.get("map_x", 0))
				"map_y":
					return int(info.get("map_y", 0))
				"direction":
					return int(info.get("direction", 0))
				"screen_x":
					return round_float_to_int(float(info.get("screen_x", 0.0)))
				"screen_y":
					return round_float_to_int(float(info.get("screen_y", 0.0)))
				_:
					return 0
	if target_node == null:
		var map_view = runtime_context.get("map_view", null)
		if map_view != null and is_instance_valid(map_view):
			match target_type:
				"player":
					if map_view.has_method("get_player_node"):
						target_node = map_view.call("get_player_node") as MapCharacterNode
				"this_event":
					var parts := event_scope_key.strip_edges().split("::")
					if parts.size() >= 2 and map_view.has_method("find_event_node_by_id"):
						target_node = map_view.call("find_event_node_by_id", parts[parts.size() - 1]) as MapCharacterNode
				"event_id":
					var eid := event_id.strip_edges()
					if not eid.is_empty() and map_view.has_method("find_event_node_by_id"):
						target_node = map_view.call("find_event_node_by_id", eid) as MapCharacterNode
	if target_node == null or not is_instance_valid(target_node):
		return 0
	match prop:
		"map_x":
			return target_node.grid_pos.x
		"map_y":
			return target_node.grid_pos.y
		"direction":
			return convert_direction_to_numpad(target_node.direction)
		"screen_x", "screen_y":
			var half_tile := float(MapCharacterNode.TILE_SIZE) * 0.5
			var center_local := Vector2(half_tile, half_tile)
			var screen_pos: Vector2 = (target_node.get_global_transform_with_canvas() * center_local) if target_node.is_inside_tree() else (target_node.position + center_local)
			return round_float_to_int(screen_pos.x if prop == "screen_x" else screen_pos.y)
	return 0


## 戦闘メンバーのスロット番号（1〜10）に該当する味方バトラーIDを返す（不在・非味方時は空文字）。
static func get_party_member_battler_id_at(session: MapRuntimeSession, slot_index: int) -> String:
	if session == null or slot_index < 1 or slot_index > 10:
		return ""
	var idx := slot_index - 1
	if idx >= session.party.size():
		return ""
	var member := session.party[idx]
	if member == null:
		return ""
	var src := member.get_source_data()
	if src == null or not src.is_ally:
		return ""
	return src.battler_id


## 条件分岐（タイマー）：現在の残り秒数を「a分b秒 (= a * 60 + b 秒)」と比較する。停止中は false。
static func evaluate_timer_condition(cmd: Dictionary, session: MapRuntimeSession) -> bool:
	if session == null or not session.timer_active:
		return false
	var current_sec := get_timer_total_seconds(session)
	if current_sec < 0:
		return false
	var target_min := clampi(int(cmd.get("timer_minutes", 0)), 0, 99)
	var target_sec := clampi(int(cmd.get("timer_seconds", 0)), 0, 59)
	var target_total := target_min * 60 + target_sec
	return _compare_int(current_sec, str(cmd.get("op", ">=")), target_total)


## 指定IDが有効な味方バトラー（戦闘中・パーティ・控え・味方DB）に該当するかを判定する。
static func is_valid_ally_actor_id(
		session: MapRuntimeSession,
		actor_id: String,
		runtime_context: Dictionary = {}) -> bool:
	var aid := actor_id.strip_edges()
	if aid.is_empty():
		return false
	if resolve_ally_battler_state(session, aid, runtime_context) != null:
		return true
	if session != null and session.battler_db != null:
		var bd := session.battler_db.get_battler_by_id(aid)
		if bd != null and bd.is_ally:
			return true
	return false


## 現在の戦闘ターン番号を解決する（非戦闘時は 1）。
static func _resolve_condition_turn_number(runtime_context: Dictionary) -> int:
	var bm = runtime_context.get("battle_manager", null)
	if bm != null and is_instance_valid(bm) and bm.has_method("get_turn_number"):
		return maxi(1, int(bm.call("get_turn_number")))
	return 1


## 状態異常（オートステート含む）・汎用条件評価前にバトラーのコンテキストを最新化する共通ヘルパー。
static func _sync_battler_eval_context(
		member: BattlerState,
		session: MapRuntimeSession,
		runtime_context: Dictionary) -> int:
	var current_turn := _resolve_condition_turn_number(runtime_context)
	if member == null or session == null:
		return current_turn
	var in_battle := runtime_context.get("battle_manager", null) != null
	if session.status_db != null or session.element_db != null:
		member.set_database_context(session.status_db, session.element_db)
	if session.condition_db != null:
		session.condition_db.set_runtime_flags(session.flags)
	member.set_runtime_flags(session.flags)
	if not in_battle:
		member.set_condition_context(session.condition_db, session.tag_condition_db, current_turn)
	else:
		member.set_current_turn_context(current_turn)
	return current_turn


## バトラーが指定状態異常（オートステート含む）にかかっているかを判定する共通ヘルパー。
static func evaluate_battler_has_status(
		member: BattlerState,
		status_id: String,
		session: MapRuntimeSession,
		runtime_context: Dictionary = {}) -> bool:
	var sid := status_id.strip_edges()
	if member == null or sid.is_empty():
		return false
	if session != null and session.status_db != null:
		if session.status_db.get_status_effect_by_id(sid) == null:
			return false
	_sync_battler_eval_context(member, session, runtime_context)
	return member.has_status_effect(sid)


## バトラーに対して汎用条件DBの条件が成立しているかを判定する共通ヘルパー。
static func evaluate_battler_general_condition(
		member: BattlerState,
		condition_id: String,
		session: MapRuntimeSession,
		runtime_context: Dictionary = {}) -> bool:
	var cid := condition_id.strip_edges()
	if member == null or session == null or cid.is_empty():
		return false
	if session.condition_db == null:
		return false
	if session.condition_db.get_condition_by_id(cid) == null:
		return false
	var current_turn := _sync_battler_eval_context(member, session, runtime_context)
	return session.condition_db.evaluate_condition(cid, member, current_turn, session.tag_condition_db)


## 味方キャラが指定極意強化を習得（解放）済みかを判定する共通ヘルパー。
static func has_ally_unlocked_mastery(
		member: BattlerState,
		mastery_id: String,
		session: MapRuntimeSession) -> bool:
	var mid := mastery_id.strip_edges()
	if member == null or mid.is_empty():
		return false
	if session != null and session.mastery_db != null:
		if session.mastery_db.get_mastery_by_id(mid) == null:
			return false
		if member.get_mastery_database() == null:
			member.set_mastery_database(session.mastery_db)
	return member.get_unlocked_mastery_ids().has(mid)


## 指定IDがスキルDB上のスキル・パッシブ（アイテムおよび敵専用行動を除外）か確認する。
static func _is_valid_non_item_skill_id(skill_id: String, session: MapRuntimeSession) -> bool:
	var sid := skill_id.strip_edges()
	if sid.is_empty():
		return false
	if session != null and session.skill_db != null:
		var sk := session.skill_db.get_skill_by_id(sid)
		if sk == null:
			return false
		return sk.action_type != BattleAction.ACTION_TYPE_ITEM and sk.action_type <= BattleAction.ACTION_TYPE_PASSIVE
	return true


## 味方キャラが指定スキル（スキル・パッシブのみ）を習得済みかを判定する共通ヘルパー。
static func has_ally_learned_skill(
		member: BattlerState,
		skill_id: String,
		session: MapRuntimeSession) -> bool:
	var sid := skill_id.strip_edges()
	if member == null or not _is_valid_non_item_skill_id(sid, session):
		return false
	var learned := member.find_learned_skill_by_id(sid)
	if learned == null:
		return false
	return learned.action_type != BattleAction.ACTION_TYPE_ITEM and learned.action_type <= BattleAction.ACTION_TYPE_PASSIVE


## 味方キャラがいずれかの装備スロットに対象装備を装備済みかを判定する共通ヘルパー。
static func has_ally_equipped_item(
		member: BattlerState,
		equipment_id: String,
		session: MapRuntimeSession) -> bool:
	var eid := equipment_id.strip_edges()
	if member == null or eid.is_empty():
		return false
	if session != null and session.equipment_db != null:
		if session.equipment_db.get_equipment_by_id(eid) == null:
			return false
	var equipped := member.get_equipped_items()
	for eq_raw in equipped.values():
		var eq := eq_raw as EquipmentData
		if eq != null and eq.equipment_id.strip_edges() == eid:
			return true
	return false


## 条件分岐（味方キャラ）の各サブ条件を評価する。
static func evaluate_ally_sub_condition(
		cmd: Dictionary,
		session: MapRuntimeSession,
		runtime_context: Dictionary = {}) -> bool:
	if session == null:
		return false
	var aid := str(cmd.get("actor_id", "")).strip_edges()
	if aid.is_empty():
		return false
	var sub := str(cmd.get("ally_sub_type", "in_party"))
	match sub:
		"in_party":
			return session.is_actor_in_party(aid) or session.is_actor_in_standby(aid)
		"in_battle_members":
			return session.is_actor_in_party(aid)
		"in_standby":
			return session.is_actor_in_standby(aid)
		"name_is":
			if not is_valid_ally_actor_id(session, aid, runtime_context):
				return false
			var battle_member := resolve_ally_battler_state(session, aid, runtime_context)
			var actual_name := battle_member.get_display_name() if battle_member != null else session.get_actor_current_name(aid)
			return actual_name == str(cmd.get("ally_text_value", ""))
		"title_is":
			if not is_valid_ally_actor_id(session, aid, runtime_context):
				return false
			return session.get_actor_current_title(aid) == str(cmd.get("ally_text_value", ""))
		"has_job":
			var member := resolve_ally_battler_state(session, aid, runtime_context)
			var jid := str(cmd.get("job_id", "")).strip_edges()
			if member == null or jid.is_empty():
				return false
			if session.job_db != null and session.job_db.get_job_by_id(jid) == null:
				return false
			return member.is_job_active(jid)
		"has_mastery":
			var member := resolve_ally_battler_state(session, aid, runtime_context)
			return has_ally_unlocked_mastery(member, str(cmd.get("mastery_id", "")), session)
		"has_skill":
			var member := resolve_ally_battler_state(session, aid, runtime_context)
			return has_ally_learned_skill(member, str(cmd.get("skill_id", "")), session)
		"skill_equipped":
			if not session.is_skill_slot_system_enabled():
				return false
			var sid := str(cmd.get("skill_id", "")).strip_edges()
			if not _is_valid_non_item_skill_id(sid, session):
				return false
			var member := resolve_ally_battler_state(session, aid, runtime_context)
			if member == null:
				return false
			return member.has_skill_in_slot(sid)
		"item_equipped":
			if not session.is_item_slot_system_enabled():
				return false
			var iid := str(cmd.get("item_id", "")).strip_edges()
			if iid.is_empty():
				return false
			if session.skill_db != null:
				var isk := session.skill_db.get_skill_by_id(iid)
				if isk == null or isk.action_type != BattleAction.ACTION_TYPE_ITEM:
					return false
			var member := resolve_ally_battler_state(session, aid, runtime_context)
			if member == null:
				return false
			return member.has_item_in_slots(iid)
		"equip_equipped":
			var member := resolve_ally_battler_state(session, aid, runtime_context)
			return has_ally_equipped_item(member, str(cmd.get("equipment_id", "")), session)
		"has_status":
			var member := resolve_ally_battler_state(session, aid, runtime_context)
			return evaluate_battler_has_status(member, str(cmd.get("status_id", "")), session, runtime_context)
		"general_condition":
			var member := resolve_ally_battler_state(session, aid, runtime_context)
			return evaluate_battler_general_condition(member, str(cmd.get("condition_id", "")), session, runtime_context)
	return false


## 条件分岐（戦闘バトラー）の各サブ条件を評価する。非戦闘中・対象不在時は false。
static func evaluate_battle_battler_sub_condition(
		cmd: Dictionary,
		session: MapRuntimeSession,
		runtime_context: Dictionary = {}) -> bool:
	var member := resolve_battle_battler_state(
		str(cmd.get("battler_team", "ally")),
		int(cmd.get("slot_index", 1)),
		runtime_context
	)
	if member == null:
		return false
	var sub := str(cmd.get("battle_sub_type", "hp_rate"))
	var op := str(cmd.get("op", ">="))
	var in_battle := runtime_context.get("battle_manager", null) != null
	match sub:
		"hp_rate", "mp_rate", "tp_rate":
			var actual_percent := get_battler_stat_ratio_value(member, sub, session, not in_battle) * 100.0
			var target_percent := float(cmd.get("battle_rate_percent", 50.0))
			return _compare_float(actual_percent, op, target_percent)
		"hp_value":
			var actual_hp := get_battler_stat_int_value(member, "current_hp", session, not in_battle)
			return _compare_int(actual_hp, op, int(cmd.get("battle_fixed_value", 0)))
		"mp_value":
			var actual_mp := get_battler_stat_int_value(member, "current_mp", session, not in_battle)
			return _compare_int(actual_mp, op, int(cmd.get("battle_fixed_value", 0)))
		"tp_value":
			if not in_battle and session != null:
				member.set_condition_context(session.condition_db, session.tag_condition_db, 1)
			return _compare_float(member.get_current_tp(), op, float(cmd.get("battle_fixed_value", 0.0)))
		"has_status":
			return evaluate_battler_has_status(member, str(cmd.get("status_id", "")), session, runtime_context)
		"general_condition":
			return evaluate_battler_general_condition(member, str(cmd.get("condition_id", "")), session, runtime_context)
	return false


## 条件分岐（キャラクター）：対象キャラの向きを判定する。対象不在時は false。
static func evaluate_character_direction_condition(
		cmd: Dictionary,
		event_scope_key: String,
		runtime_context: Dictionary = {}) -> bool:
	var actual_numpad := resolve_character_info_value(
		str(cmd.get("character_target_type", "player")),
		str(cmd.get("character_event_id", "")),
		"direction",
		event_scope_key,
		runtime_context
	)
	if actual_numpad <= 0:
		return false
	var expected_numpad := convert_direction_to_numpad(int(cmd.get("character_direction", MapEventData.Direction.DOWN)))
	if expected_numpad <= 0:
		return false
	return actual_numpad == expected_numpad


## 条件分岐（難易度）：現在の難易度が指定した難易度IDと一致するかを判定する。
## 戦闘難易度DB未読込・空・未設定ID・削除済み（無効）IDの場合は安全に false を返す。
static func evaluate_difficulty_condition(cmd: Dictionary, session: MapRuntimeSession) -> bool:
	if session == null or session.battle_difficulty_db == null:
		return false
	var target_id := str(cmd.get("difficulty_id", "")).strip_edges()
	var current_id := session.current_difficulty_id.strip_edges()
	if target_id.is_empty() or current_id.is_empty():
		return false
	if session.battle_difficulty_db.get_difficulty_by_id(target_id) == null:
		return false
	if session.battle_difficulty_db.get_difficulty_by_id(current_id) == null:
		return false
	return current_id == target_id
