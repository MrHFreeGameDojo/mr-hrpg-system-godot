extends Resource
class_name LocationData

## テレポート・エスケープ用の位置設定DB 1件分の定義リソース。

const COND_TYPE_FLAG := "flag"
const COND_TYPE_TEST_ONLY := "test_only"

@export var location_id: String = "loc_1"
@export var display_name: String = "新規位置"
## メニュー／スキルのテレポート先選択画面に表示するか
@export var show_in_teleport_command: bool = true
## テレポート条件（複数設定可・すべてAND評価）
## 要素: { "condition_type": "flag" | "test_only", "flag_key": "1", "expected": true }
@export var teleport_conditions: Array[Dictionary] = []
## 移動先マップID
@export var map_id: String = ""
## 移動先X座標
@export var pos_x: int = 0
## 移動先Y座標
@export var pos_y: int = 0
## 移動後の向き (-1:そのまま, 0:下, 1:左, 2:右, 3:上)
@export var direction: int = 0
## テレポート先イメージ画像パス（graphics/picture を参照）
@export var picture_image_path: String = ""
