extends Resource
class_name CommonEventData

## コモンイベント1件分のデータ定義。
## マップイベントやゲーム開始時イベントと同一の Dictionary ベースコマンド配列を保持する。

@export var event_id: String = "common_event_1"
@export var display_name: String = "新規コモンイベント"
@export var commands: Array = []
