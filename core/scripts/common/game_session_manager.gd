extends RefCounted
class_name GameSessionManager

## ゲームランタイムセッション（ゲームオブジェクト）のライフサイクルを一元管理するクラス。
## ゲーム側のタイトル画面 (game_title_scene.tscn) へ移動するたびに
## recreate_game_session() を呼び出し、未セーブ時のレベル・経験値・装備・アイテム・
## 所持金・フラグ・各種変数を完全に破棄して新規生成する。

static var current_session: MapRuntimeSession = null
static var session_generation_id: int = 0
static var launched_from_game_title: bool = false
static var boot_logo_shown: bool = false
static var pending_load_map_context: Dictionary = {}


## ゲームオブジェクトを破棄して最新のデータベースから再生成する。
static func recreate_game_session(grant_all_items_and_equips: bool = true) -> MapRuntimeSession:
	current_session = null
	pending_load_map_context = {}
	var next_session := MapRuntimeSession.new()
	next_session.initialize_from_databases(grant_all_items_and_equips)
	current_session = next_session
	session_generation_id += 1
	return current_session


## 現在のセッションを取得（未生成時は新規作成する）。
static func get_or_create_session() -> MapRuntimeSession:
	if current_session == null:
		return recreate_game_session()
	return current_session


## ニューゲーム開始準備（再生成済みセッションを使い、ロードコンテキストを空にする）。
static func prepare_new_game(grant_all_items_and_equips: bool = true) -> MapRuntimeSession:
	launched_from_game_title = true
	return recreate_game_session(grant_all_items_and_equips)


## ゲーム側タイトルからセーブスロットをロードして開始準備する。
static func prepare_load_game(slot_idx: int) -> Dictionary:
	launched_from_game_title = true
	var session := get_or_create_session()
	var res := session.load_from_slot(slot_idx)
	if bool(res.get("ok", false)):
		pending_load_map_context = res.get("map_context", {}).duplicate(true)
	else:
		pending_load_map_context = {}
	return res


## マップシーン側でロード済み座標・向き等を1回だけ取り出して消費する。
static func consume_pending_load_map_context() -> Dictionary:
	var ctx := pending_load_map_context.duplicate(true)
	pending_load_map_context = {}
	return ctx


## 現在のセッション生成世代IDを取得（タイトル遷移ごとの再生成検証にも利用可能）。
static func get_generation_id() -> int:
	return session_generation_id
