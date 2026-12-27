extends Resource
class_name MapEventData

## マップ上に配置されるイベント（NPC・オブジェクト等）の定義データ。
## 複数ページ（MapEventPageData）を持ち、旧フォーマット（pages 未定義）の .tres 読込時は
## レガシーフィールドから 1 ページ目を自動生成して後方互換を維持する。

enum Direction {
	DOWN = 0,  ## キャラチップ 0行目: 下向き
	LEFT = 1,  ## キャラチップ 1行目: 左向き
	RIGHT = 2, ## キャラチップ 2行目: 右向き
	UP = 3,    ## キャラチップ 3行目: 上向き
}

enum MoveType {
	FIXED = 0,  ## その場に固定
	RANDOM = 1, ## ランダムに歩き回る
}

@export var event_id: String = "event_1"
@export var event_name: String = "イベント"
@export var grid_pos: Vector2i = Vector2i(5, 5)
## 後方互換用レガシーフィールド（pages[0] と同期）
@export var charachip_path: String = "res://resources/rtp/notprodact/graphics/charachip/Nakasuma_People_Cat_M.png"
@export var direction: int = Direction.DOWN
@export var move_type: int = MoveType.FIXED
## 基本は false（プレイヤーや他イベントとすり抜け不可）
@export var through: bool = false
## イベントのメモ（開発用・ゲーム実行時には表示しない。pages[0].message と同期）
@export_multiline var message: String = ""
## イベントコマンド列（MapEventCommand の Dictionary 配列）
@export var commands: Array = []
## ページ配列（複数ページ・出現条件・グラフィック・半歩オフセット・起動トリガー・拡張接触判定）
@export var pages: Array[MapEventPageData] = []


## pages が空の既存データ（旧 .tres）を読み込んだ場合に、レガシーフィールドから 1 ページ目を補完する。
func ensure_pages_initialized() -> void:
	var cleaned: Array[MapEventPageData] = []
	for p: MapEventPageData in pages:
		if p != null:
			cleaned.append(p)
	pages = cleaned
	if pages.is_empty():
		var p0 := MapEventPageData.new()
		p0.graphic_type = MapEventPageData.GraphicType.CHARACHIP if not charachip_path.is_empty() else MapEventPageData.GraphicType.NONE
		p0.charachip_path = charachip_path
		p0.direction = direction
		p0.move_type = move_type
		p0.through = through
		p0.trigger = MapEventPageData.Trigger.ACTION_BUTTON
		p0.message = message
		p0.commands = commands.duplicate(true)
		pages.append(p0)


## ページ0の内容をレガシーフィールドへ同期（互換維持）
func sync_legacy_fields_from_first_page() -> void:
	ensure_pages_initialized()
	if pages.is_empty():
		return
	var p0: MapEventPageData = pages[0]
	charachip_path = p0.charachip_path if p0.graphic_type == MapEventPageData.GraphicType.CHARACHIP else ""
	direction = p0.direction
	move_type = p0.move_type
	through = p0.through
	message = p0.message
	commands = p0.commands


## 出現条件を満たす最も優先度の高いページ（末尾優先）を返す。全ページ不成立時は null（非出現）。
func resolve_active_page(session: MapRuntimeSession, event_scope_key: String = "") -> MapEventPageData:
	ensure_pages_initialized()
	if session == null:
		return pages[0] if not pages.is_empty() else null
	for i in range(pages.size() - 1, -1, -1):
		var p: MapEventPageData = pages[i]
		if p != null and p.is_conditions_met(session, event_scope_key):
			return p
	return null


func duplicate_event() -> MapEventData:
	ensure_pages_initialized()
	var copy := MapEventData.new()
	copy.event_id = event_id
	copy.event_name = event_name
	copy.grid_pos = grid_pos
	copy.charachip_path = charachip_path
	copy.direction = direction
	copy.move_type = move_type
	copy.through = through
	copy.message = message
	copy.commands = commands.duplicate(true)
	for p: MapEventPageData in pages:
		if p != null:
			copy.pages.append(p.duplicate_page())
	return copy
