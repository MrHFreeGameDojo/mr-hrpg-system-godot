extends RefCounted
class_name MapDefaultPreset

## MrH_RetroRPG_Base.png 向けのデフォルトタイルセット定義と、
## レイヤー1-3 / ○✕☆通行判定 / プレイヤー＆イベント衝突確認用サンプルマップを生成するヘルパー。

static func create_default_tileset() -> MapTilesetData:
	var ts := MapTilesetData.new()
	ts.tileset_id = "default"
	ts.tileset_name = "RetroRPG Base (32x32 / 8列)"
	ts.texture_path = "res://resources/rtp/notprodact/graphics/tileset/MrH_RetroRPG_Base.png"
	ts.tile_size = 32
	ts.columns = 8
	var tex := ts.load_texture()
	ts.ensure_size_for_texture(tex)

	# Row 0: 海(0)・溶岩(1)・毒沼(2) は通行不可 (✕)、草地・砂・土・石畳・雪(3..7) は通行可 (○)
	for c in [0, 1, 2]:
		ts.set_passability(c, MapTilesetData.Passability.BLOCK)

	# Row 1 (8..15): 各種レンガ壁は通行不可 (✕)
	for c in range(8):
		ts.set_passability(8 + c, MapTilesetData.Passability.BLOCK)

	# Row 2 (16..23): 水面(18)は✕、☆マーク(19)は☆、暗闇/虹(21..23)は✕
	ts.set_passability(18, MapTilesetData.Passability.BLOCK)
	ts.set_passability(19, MapTilesetData.Passability.OVER)
	for c in [21, 22, 23]:
		ts.set_passability(16 + c, MapTilesetData.Passability.BLOCK)

	# Row 12..14 (96..119): 宝箱・クリスタル・扉は✕
	for tid in range(96, 120):
		ts.set_passability(tid, MapTilesetData.Passability.BLOCK)

	# Row 15 (120..127): 左4本の立木(120..123)は✕、右4本の丸木(124..127)は☆(くぐって隠れられる)
	for c in range(4):
		ts.set_passability(120 + c, MapTilesetData.Passability.BLOCK)
	for c in range(4, 8):
		ts.set_passability(120 + c, MapTilesetData.Passability.OVER)

	# Row 16..21 (128..175): 山・瓦礫・城・看板・樽などは✕（20行目の苔床など一部を除く）
	for tid in range(128, 176):
		ts.set_passability(tid, MapTilesetData.Passability.BLOCK)
	for tid in [160, 161, 162, 163]:
		ts.set_passability(tid, MapTilesetData.Passability.ALLOW)

	# Row 22..24 (176..199): 家の屋根系を☆(キャラが裏を通って隠れるテスト用)、壁系は✕
	for tid in [176, 177, 178, 179, 180, 181, 182, 183, 187, 188, 189, 192, 193, 194, 195, 196, 197]:
		ts.set_passability(tid, MapTilesetData.Passability.OVER)
	for tid in [184, 185, 186]:
		ts.set_passability(tid, MapTilesetData.Passability.BLOCK)

	# デフォルトオートタイル設定 (-8: 木柵, -9: 石柵)
	ts.ensure_autotile_arrays()
	ts.set_autotile_texture_path(-8, "res://resources/rtp/notprodact/graphics/autotile/MrH_RetroRPG_Auto1.png")
	ts.set_passability(-8, MapTilesetData.Passability.BLOCK)
	ts.set_autotile_texture_path(-9, "res://resources/rtp/notprodact/graphics/autotile/MrH_RetroRPG_Auto2.png")
	ts.set_passability(-9, MapTilesetData.Passability.BLOCK)

	return ts


static func create_prototype_map() -> MapData:
	var m := MapData.new()
	m.map_id = "prototype_map"
	m.map_name = "プロトタイプテストマップ"
	m.width = 22
	m.height = 16
	m.tileset_id = "default"
	m.player_start_pos = Vector2i(4, 8)
	m.player_charachip_path = "res://resources/rtp/notprodact/graphics/charachip/Nakasuma_Blocka.png"
	m.ensure_layer_sizes()

	# レイヤー1: 全面草地(3) + 外周レンガ壁(8) + 中央石畳道(6) + 右上池(0)
	for y in range(m.height):
		for x in range(m.width):
			if x == 0 or y == 0 or x == m.width - 1 or y == m.height - 1:
				m.set_tile(1, Vector2i(x, y), 8)
			else:
				m.set_tile(1, Vector2i(x, y), 3)

	# 横道と広場（石畳 6 / 砂地 4）
	for x in range(2, 19):
		m.set_tile(1, Vector2i(x, 8), 6)
		m.set_tile(1, Vector2i(x, 9), 6)
	for y in range(4, 13):
		m.set_tile(1, Vector2i(10, y), 4)
		m.set_tile(1, Vector2i(11, y), 4)

	# 右上の池（✕: 0）
	for y in range(2, 6):
		for x in range(15, 20):
			m.set_tile(1, Vector2i(x, y), 0)

	# レイヤー2: 壁障害物・宝箱・☆の木・☆屋根テストゾーン
	# 通行不可の壁柱(9)と宝箱(96)
	m.set_tile(2, Vector2i(7, 5), 9)
	m.set_tile(2, Vector2i(7, 6), 9)
	m.set_tile(2, Vector2i(13, 11), 96)
	m.set_tile(2, Vector2i(14, 11), 96)

	# 家のテスト（上段は☆屋根 176,177,178 → 裏を通れる / 下段は✕壁 184,185,186）
	m.set_tile(2, Vector2i(3, 3), 176)
	m.set_tile(2, Vector2i(4, 3), 177)
	m.set_tile(2, Vector2i(5, 3), 178)
	m.set_tile(2, Vector2i(3, 4), 184)
	m.set_tile(2, Vector2i(4, 4), 185)
	m.set_tile(2, Vector2i(5, 4), 186)

	# ☆マークタイル(19)を道の途中に配置（通れてキャラが下に隠れる確認用）
	m.set_tile(2, Vector2i(8, 8), 19)
	m.set_tile(2, Vector2i(8, 9), 19)

	# レイヤー3: ☆の丸木(124)を並べて木陰トンネルを作成（レイヤー3の☆上層表示テスト）
	for x in range(13, 17):
		m.set_tile(3, Vector2i(x, 7), 124)
	m.set_tile(3, Vector2i(14, 10), 126)

	# イベント配置（プレイヤー・イベント間、イベント同士ともすり抜け不可）
	var ev1 := MapEventData.new()
	ev1.event_id = "ev_cat"
	ev1.event_name = "案内ネコ"
	ev1.grid_pos = Vector2i(6, 7)
	ev1.charachip_path = "res://resources/rtp/notprodact/graphics/charachip/Nakasuma_People_Cat_M.png"
	ev1.direction = MapEventData.Direction.DOWN
	ev1.move_type = MapEventData.MoveType.FIXED
	ev1.through = false
	ev1.message = "ここはマッププロトタイプです！\n☆タイルや☆屋根・丸木の下を歩くとキャラが隠れ、✕の壁や池は通れません。"
	ev1.commands = [
		{
			"type": MapEventCommand.TYPE_SHOW_TEXT,
			"speaker": "案内ネコ",
			"text": "ようこそ！現在の所持金は \\G G です。\nイベントコマンドのテストを行いますか？",
		},
		{
			"type": MapEventCommand.TYPE_SHOW_CHOICES,
			"prompt": "実行したいイベントを選んでください：",
			"cancel_type": 3,
			"choices": [
				{
					"label": "物語のスクロール表示を見る",
					"commands": [
						{
							"type": MapEventCommand.TYPE_SCROLL_TEXT,
							"title": "MrHRPG System 序章",
							"text": "かつてこの世界には\nターン制とATBが交差する\n不思議な大地があった。\n\n冒険者たちは仲間と装備を整え\n数々の試練へと立ち向かっていく……\n\n（決定キー長押しで早送り / Escでスキップ）",
							"speed": 52.0,
							"allow_fast_forward": true,
						},
						{
							"type": MapEventCommand.TYPE_SHOW_TEXT,
							"speaker": "案内ネコ",
							"text": "スクロール表示が完了しました！",
						},
					],
				},
				{
					"label": "メニューを呼び出す",
					"commands": [
						{ "type": MapEventCommand.TYPE_OPEN_MENU },
						{
							"type": MapEventCommand.TYPE_SHOW_TEXT,
							"speaker": "案内ネコ",
							"text": "メニューから戻ってきましたね！",
						},
					],
				},
				{
					"label": "ゲーム側タイトルへ戻る",
					"commands": [
						{
							"type": MapEventCommand.TYPE_SHOW_TEXT,
							"speaker": "案内ネコ",
							"text": "ゲーム側タイトル画面へ戻ります（未セーブ状態は再生成されます）。",
						},
						{ "type": MapEventCommand.TYPE_RETURN_TO_TITLE },
					],
				},
				{
					"label": "今はやめておく",
					"commands": [
						{
							"type": MapEventCommand.TYPE_SHOW_TEXT,
							"speaker": "案内ネコ",
							"text": "また話しかけてくださいね！",
						},
					],
				},
			],
		},
	]

	var ev2 := MapEventData.new()
	ev2.event_id = "ev_mole"
	ev2.event_name = "散歩モグラ"
	ev2.grid_pos = Vector2i(11, 8)
	ev2.charachip_path = "res://resources/rtp/notprodact/graphics/charachip/Nakasuma_BlueMole.png"
	ev2.direction = MapEventData.Direction.LEFT
	ev2.move_type = MapEventData.MoveType.RANDOM
	ev2.through = false
	ev2.message = "ランダム移動NPCサンプル"
	ev2.commands = [
		{
			"type": MapEventCommand.TYPE_SHOW_TEXT,
			"speaker": "散歩モグラ",
			"text": "モグラ：ぼくも3×4キャラチップで歩いてるよ！お互いすり抜けられないからぶつかるね。",
		},
	]

	var ev3 := MapEventData.new()
	ev3.event_id = "ev_devil"
	ev3.event_name = "バトル教官デビル"
	ev3.grid_pos = Vector2i(11, 11)
	ev3.charachip_path = "res://resources/rtp/notprodact/graphics/charachip/Nakasuma_DarkDevil.png"
	ev3.direction = MapEventData.Direction.UP
	ev3.move_type = MapEventData.MoveType.FIXED
	ev3.through = false
	ev3.message = "デビル：イベントバトルのテストをするか？"
	ev3.commands = [
		{
			"type": MapEventCommand.TYPE_SHOW_TEXT,
			"speaker": "バトル教官デビル",
			"text": "イベントコマンド「バトルの実行」を試せるぞ！\nどちらのルールで戦う？",
		},
		{
			"type": MapEventCommand.TYPE_SHOW_CHOICES,
			"prompt": "バトル設定を選択：",
			"cancel_type": 2,
			"choices": [
				{
					"label": "通常バトル（逃走可 / 敗北時イベント続行）",
					"commands": [
						{
							"type": MapEventCommand.TYPE_BATTLE,
							"enemy_ids": ["enemy_goblin"],
							"can_escape": true,
							"continue_on_lose": true,
							"win_commands": [
								{ "type": MapEventCommand.TYPE_SHOW_TEXT, "speaker": "バトル教官デビル", "text": "見事勝利したな！経験値と所持金が反映されたぞ！" },
							],
							"escape_commands": [
								{ "type": MapEventCommand.TYPE_SHOW_TEXT, "speaker": "バトル教官デビル", "text": "うまく逃げ切ったな！" },
							],
							"lose_commands": [
								{ "type": MapEventCommand.TYPE_SHOW_TEXT, "speaker": "バトル教官デビル", "text": "敗北したが、イベント続行設定なのでそのまま戻ってきたぞ。" },
							],
						},
					],
				},
				{
					"label": "真剣勝負（逃走不可 / 敗北時ゲームオーバー）",
					"commands": [
						{
							"type": MapEventCommand.TYPE_BATTLE,
							"enemy_ids": ["enemy_goblin", "enemy_orc"],
							"can_escape": false,
							"continue_on_lose": false,
							"win_commands": [
								{ "type": MapEventCommand.TYPE_SHOW_TEXT, "speaker": "バトル教官デビル", "text": "逃走不可の真剣勝負に打ち勝ったか！素晴らしい！" },
							],
							"escape_commands": [],
							"lose_commands": [],
						},
					],
				},
				{
					"label": "やめておく",
					"commands": [],
				},
			],
		},
	]

	var ev4 := MapEventData.new()
	ev4.event_id = "ev_rabbit"
	ev4.event_name = "屋根裏ウサギ"
	ev4.grid_pos = Vector2i(4, 2)
	ev4.charachip_path = "res://resources/rtp/notprodact/graphics/charachip/Nakasuma_People_Rabbit_F.png"
	ev4.direction = MapEventData.Direction.DOWN
	ev4.move_type = MapEventData.MoveType.FIXED
	ev4.through = false
	ev4.message = "☆上段屋根の背面表示テストNPC"
	ev4.commands = [
		{
			"type": MapEventCommand.TYPE_SHOW_TEXT,
			"speaker": "屋根裏ウサギ",
			"text": "ウサギ：屋根の上段は☆設定だから、ここみたいに屋根の裏に隠れられるよ！",
		},
	]

	var ev5 := MapEventData.new()
	ev5.event_id = "ev_shop"
	ev5.event_name = "道具・武具屋"
	ev5.grid_pos = Vector2i(5, 10)
	ev5.charachip_path = "res://resources/rtp/notprodact/graphics/charachip/Nakasuma_People_Cat_M.png"
	ev5.direction = MapEventData.Direction.UP
	ev5.move_type = MapEventData.MoveType.FIXED
	ev5.through = false
	ev5.message = "いらっしゃいませ！道具と装備を取り揃えています。"
	ev5.commands = [
		{
			"type": MapEventCommand.TYPE_SHOW_TEXT,
			"speaker": "道具・武具屋",
			"text": "いらっしゃいませ！現在の所持金は \\G G です。\nゆっくり見ていってくださいね。",
		},
		{
			"type": MapEventCommand.TYPE_SHOP,
			"shop_name": "プロトタイプ総合ショップ",
			"purchase_only": false,
			"goods": [],
		},
		{
			"type": MapEventCommand.TYPE_SHOW_TEXT,
			"speaker": "道具・武具屋",
			"text": "またのお越しをお待ちしております！",
		},
	]

	var ev6 := MapEventData.new()
	ev6.event_id = "ev_var_tester"
	ev6.event_name = "変数・条件分岐テスト"
	ev6.grid_pos = Vector2i(9, 6)
	ev6.charachip_path = "res://resources/rtp/notprodact/graphics/charachip/Nakasuma_People_Rabbit_F.png"
	ev6.direction = MapEventData.Direction.DOWN
	ev6.move_type = MapEventData.MoveType.FIXED
	ev6.through = false
	ev6.message = "フラグ・通常変数・小数点変数・文字列変数・条件分岐のテストイベントです。"
	ev6.commands = [
		{ "type": MapEventCommand.TYPE_SET_INT_VAR, "var_key": "talk_count", "operation": "add", "operand_type": "const", "const_value": 1 },
		{ "type": MapEventCommand.TYPE_SET_FLOAT_VAR, "var_key": "rate", "operation": "add", "operand_type": "const", "const_value": 0.25 },
		{ "type": MapEventCommand.TYPE_SET_STRING_VAR, "var_key": "rank", "operation": "set", "operand_type": "const", "const_value": "見習い" },
		{
			"type": MapEventCommand.TYPE_CONDITIONAL_BRANCH,
			"condition_type": "flag",
			"flag_key": "visited_var_tester",
			"expected_flag": true,
			"then_commands": [
				{ "type": MapEventCommand.TYPE_SET_STRING_VAR, "var_key": "rank", "operation": "set", "operand_type": "const", "const_value": "常連" },
				{
					"type": MapEventCommand.TYPE_SHOW_TEXT,
					"speaker": "変数テスト係",
					"text": "再訪問ありがとうございます！\n会話回数(\\V[talk_count]) / 小数点(\\F[rate]) / 称号(\\S[rank]) / フラグ(\\B[visited_var_tester])",
				},
			],
			"else_commands": [
				{ "type": MapEventCommand.TYPE_SET_FLAG, "flag_key": "visited_var_tester", "operation": "on" },
				{
					"type": MapEventCommand.TYPE_SHOW_TEXT,
					"speaker": "変数テスト係",
					"text": "初回訪問ですね！フラグ[visited_var_tester]をONにしました。\n会話回数(\\V[talk_count]) / 小数点(\\F[rate]) / 称号(\\S[rank])",
				},
			],
		},
		{
			"type": MapEventCommand.TYPE_CONDITIONAL_BRANCH,
			"condition_type": "gold",
			"op": ">=",
			"gold_value": 500,
			"then_commands": [
				{ "type": MapEventCommand.TYPE_SHOW_TEXT, "speaker": "変数テスト係", "text": "条件分岐[所持金 >= 500G]：満たしています（現在 \\G G）！" },
			],
			"else_commands": [
				{ "type": MapEventCommand.TYPE_SHOW_TEXT, "speaker": "変数テスト係", "text": "条件分岐[所持金 >= 500G]：500G未満です（現在 \\G G）。" },
			],
		},
	]

	m.events = [ev1, ev2, ev3, ev4, ev5, ev6]
	return m
