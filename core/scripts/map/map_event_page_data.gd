extends Resource
class_name MapEventPageData

## マップイベントの1ページ分の設定（出現条件・グラフィック・半歩ずらし・起動条件・接触判定拡張・コマンド列）。
## 1つの MapEventData に複数ページを設定でき、条件を満たす最後のページが有効になる。

enum GraphicType {
	CHARACHIP = 0, ## キャラクターチップ (3x4)
	TILE = 1,      ## 通常タイル (タイルID 0以上)
	NONE = 2,      ## 画像なし
}

enum Trigger {
	ACTION_BUTTON = 0, ## 決定キー
	PLAYER_TOUCH = 1,  ## プレイヤーから接触
	EVENT_TOUCH = 2,   ## イベントから接触
	AUTORUN = 3,       ## 自動実行
}

const CONDITION_TYPES: Array[Dictionary] = [
	{ "id": "flag", "label": "フラグ (ON/OFF)" },
	{ "id": "self_flag", "label": "セルフフラグ (1〜5)" },
	{ "id": "int_var", "label": "通常変数 (整数)" },
	{ "id": "float_var", "label": "小数点変数 (小数)" },
	{ "id": "string_var", "label": "文字列変数" },
	{ "id": "self_int_var", "label": "セルフ通常変数 (1〜5)" },
	{ "id": "item", "label": "アイテム/装備 所持条件" },
	{ "id": "party", "label": "パーティ加入条件" },
]

const MOVE_SPEED_OPTIONS: Array[Dictionary] = [
	{ "id": 1, "label": "1: 最遅" },
	{ "id": 2, "label": "2: 遅い" },
	{ "id": 3, "label": "3: 通常" },
	{ "id": 4, "label": "4: 速い" },
	{ "id": 5, "label": "5: 最速" },
]

const MOVE_FREQUENCY_OPTIONS: Array[Dictionary] = [
	{ "id": 1, "label": "1: 最低（間隔最長）" },
	{ "id": 2, "label": "2: 低い" },
	{ "id": 3, "label": "3: 通常" },
	{ "id": 4, "label": "4: 高い" },
	{ "id": 5, "label": "5: 最高（毎回移動）" },
]

static func move_speed_to_tiles_per_sec(level: int) -> float:
	match clampi(level, 1, 5):
		1:
			return 1.5
		2:
			return 2.75
		4:
			return 7.0
		5:
			return 11.0
		_:
			return 4.5

static func move_frequency_to_wait_sec(level: int) -> float:
	match clampi(level, 1, 5):
		1:
			return 2.5
		2:
			return 1.6
		4:
			return 0.45
		5:
			return 0.0
		_:
			return 0.95

## 出現条件（複数設定可・すべて満たした場合にページ出現）
@export var conditions: Array = []

## グラフィック設定
@export var graphic_type: int = GraphicType.CHARACHIP
@export var charachip_path: String = ""
## 通常タイル指定時のタイルID（0以上）
@export var tile_id: int = 0
@export var direction: int = 0 # MapEventData.Direction.DOWN

## 表示位置オフセット（半歩ずらし: 0.5タイル単位）
@export var offset_half_left: bool = false
@export var offset_half_up: bool = false

## 移動・すり抜け・起動条件
@export var move_type: int = 0 # MapEventData.MoveType.FIXED
@export var move_speed: int = 3 # 1:最遅 .. 3:通常 .. 5:最速
@export var move_frequency: int = 3 # 1:最長間隔 .. 3:通常 .. 5:毎回移動
@export var through: bool = false
@export var trigger: int = Trigger.ACTION_BUTTON

## 接触判定拡張範囲（決定キー / プレイヤーから接触 / イベントから接触で上下左右に拡張するマス数）
@export var hit_expand_left: int = 0
@export var hit_expand_right: int = 0
@export var hit_expand_up: int = 0
@export var hit_expand_down: int = 0

## イベントのメモ（開発用・ゲーム実行時には表示しない）およびイベントコマンド配列
@export_multiline var message: String = ""
@export var commands: Array = []


func duplicate_page() -> MapEventPageData:
	var copy := MapEventPageData.new()
	copy.conditions = conditions.duplicate(true)
	copy.graphic_type = graphic_type
	copy.charachip_path = charachip_path
	copy.tile_id = tile_id
	copy.direction = direction
	copy.offset_half_left = offset_half_left
	copy.offset_half_up = offset_half_up
	copy.move_type = move_type
	copy.move_speed = clampi(move_speed, 1, 5)
	copy.move_frequency = clampi(move_frequency, 1, 5)
	copy.through = through
	copy.trigger = trigger
	copy.hit_expand_left = hit_expand_left
	copy.hit_expand_right = hit_expand_right
	copy.hit_expand_up = hit_expand_up
	copy.hit_expand_down = hit_expand_down
	copy.message = message
	copy.commands = commands.duplicate(true)
	return copy


static func get_trigger_label(t: int) -> String:
	match t:
		Trigger.PLAYER_TOUCH:
			return "プレイヤーから接触"
		Trigger.EVENT_TOUCH:
			return "イベントから接触"
		Trigger.AUTORUN:
			return "自動実行"
		_:
			return "決定キー"


static func create_default_condition(cond_type: String) -> Dictionary:
	match cond_type:
		"flag":
			return { "type": "flag", "flag_key": "1", "expected_bool": true }
		"self_flag":
			return { "type": "self_flag", "self_slot": 1, "expected_bool": true }
		"int_var":
			return { "type": "int_var", "var_key": "1", "op": ">=", "int_value": 1 }
		"float_var":
			return { "type": "float_var", "var_key": "1", "op": ">=", "float_value": 1.0 }
		"string_var":
			return { "type": "string_var", "var_key": "1", "op": "==", "string_value": "" }
		"self_int_var":
			return { "type": "self_int_var", "self_slot": 1, "op": ">=", "int_value": 1 }
		"item":
			return { "type": "item", "item_kind": "item", "item_id": "", "must_have": true }
		"party":
			return { "type": "party", "actor_id": "", "must_be_in_party": true }
	return { "type": "flag", "flag_key": "1", "expected_bool": true }


static func _compare_int(lhs: int, op: String, rhs: int) -> bool:
	match op:
		"==": return lhs == rhs
		"!=": return lhs != rhs
		">=": return lhs >= rhs
		"<=": return lhs <= rhs
		">": return lhs > rhs
		"<": return lhs < rhs
	return false


static func _compare_float(lhs: float, op: String, rhs: float) -> bool:
	match op:
		"==": return is_equal_approx(lhs, rhs)
		"!=": return not is_equal_approx(lhs, rhs)
		">=": return lhs >= rhs - 1e-6
		"<=": return lhs <= rhs + 1e-6
		">": return lhs > rhs + 1e-6
		"<": return lhs < rhs - 1e-6
	return false


static func _compare_string(lhs: String, op: String, rhs: String) -> bool:
	match op:
		"==": return lhs == rhs
		"!=": return lhs != rhs
		"contains": return lhs.contains(rhs)
		"starts_with": return lhs.begins_with(rhs)
		"ends_with": return lhs.ends_with(rhs)
	return false


## ページに設定されたすべての出現条件を AND 評価する（条件配列が空なら常に true）。
func is_conditions_met(session: MapRuntimeSession, event_scope_key: String = "") -> bool:
	if conditions.is_empty():
		return true
	if session == null:
		return false

	for raw_c in conditions:
		if typeof(raw_c) != TYPE_DICTIONARY:
			continue
		var c: Dictionary = raw_c
		var ctype := str(c.get("type", "flag"))
		match ctype:
			"flag":
				var key := str(c.get("flag_key", "1"))
				var exp_b := bool(c.get("expected_bool", true))
				if session.get_flag(key) != exp_b:
					return false
			"self_flag":
				var slot := int(c.get("self_slot", 1))
				var exp_b := bool(c.get("expected_bool", true))
				if session.get_self_flag(event_scope_key, slot) != exp_b:
					return false
			"int_var":
				var lhs := session.get_int_var(str(c.get("var_key", "1")))
				if not _compare_int(lhs, str(c.get("op", ">=")), int(c.get("int_value", 0))):
					return false
			"float_var":
				var lhs := session.get_float_var(str(c.get("var_key", "1")))
				if not _compare_float(lhs, str(c.get("op", ">=")), float(c.get("float_value", 0.0))):
					return false
			"string_var":
				var lhs := session.get_string_var(str(c.get("var_key", "1")))
				if not _compare_string(lhs, str(c.get("op", "==")), str(c.get("string_value", ""))):
					return false
			"self_int_var":
				var lhs := session.get_self_int_var(event_scope_key, int(c.get("self_slot", 1)))
				if not _compare_int(lhs, str(c.get("op", ">=")), int(c.get("int_value", 0))):
					return false
			"item":
				var kind := str(c.get("item_kind", "item"))
				var iid := str(c.get("item_id", "")).strip_edges()
				var must_have := bool(c.get("must_have", true))
				var owned := session.get_equipment_count(iid) if kind == "equipment" else session.get_item_count(iid)
				var has_it := owned > 0
				if has_it != must_have:
					return false
			"party":
				var aid := str(c.get("actor_id", "")).strip_edges()
				var must_in := bool(c.get("must_be_in_party", true))
				var in_party := false
				if not aid.is_empty():
					for m: BattlerState in session.party:
						if m != null and m.get_source_data() != null and m.get_source_data().battler_id == aid:
							in_party = true
							break
				if in_party != must_in:
					return false
	return true


static func format_condition_summary(cond: Dictionary, db_ctx: Dictionary = {}) -> String:
	var ctype := str(cond.get("type", "flag"))
	match ctype:
		"flag":
			var k := str(cond.get("flag_key", "1"))
			var fdb: Object = db_ctx.get("flag_name_db", null)
			var disp := MapEventCommand._format_db_key(k, fdb)
			return "フラグ[%s] == %s" % [disp, "ON" if bool(cond.get("expected_bool", true)) else "OFF"]
		"self_flag":
			return "セルフフラグ[%d] == %s" % [int(cond.get("self_slot", 1)), "ON" if bool(cond.get("expected_bool", true)) else "OFF"]
		"int_var":
			var k := str(cond.get("var_key", "1"))
			var idb: Object = db_ctx.get("int_var_name_db", null)
			return "通常変数[%s] %s %d" % [MapEventCommand._format_db_key(k, idb), str(cond.get("op", ">=")), int(cond.get("int_value", 0))]
		"float_var":
			var k := str(cond.get("var_key", "1"))
			var fdb: Object = db_ctx.get("float_var_name_db", null)
			return "小数点変数[%s] %s %.2f" % [MapEventCommand._format_db_key(k, fdb), str(cond.get("op", ">=")), float(cond.get("float_value", 0.0))]
		"string_var":
			var k := str(cond.get("var_key", "1"))
			var sdb: Object = db_ctx.get("string_var_name_db", null)
			return "文字列変数[%s] %s \"%s\"" % [MapEventCommand._format_db_key(k, sdb), str(cond.get("op", "==")), str(cond.get("string_value", ""))]
		"self_int_var":
			return "セルフ通常変数[%d] %s %d" % [int(cond.get("self_slot", 1)), str(cond.get("op", ">=")), int(cond.get("int_value", 0))]
		"item":
			var kind := "装備" if str(cond.get("item_kind", "item")) == "equipment" else "アイテム"
			var iid := str(cond.get("item_id", ""))
			var state := "所持" if bool(cond.get("must_have", true)) else "非所持"
			return "%s[%s] %s" % [kind, iid, state]
		"party":
			var aid := str(cond.get("actor_id", ""))
			var bdb: BattlerDatabase = db_ctx.get("battler_db", null) as BattlerDatabase
			var bname := aid
			if bdb != null and not aid.is_empty():
				var b: BattlerData = bdb.get_battler_by_id(aid)
				if b != null and not b.display_name.is_empty():
					bname = "%s(%s)" % [b.display_name, aid]
			var state := "パーティ加入済" if bool(cond.get("must_be_in_party", true)) else "未加入"
			return "仲間[%s] %s" % [bname, state]
	return str(cond)
