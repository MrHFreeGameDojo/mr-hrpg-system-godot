extends Resource
class_name BattleBackgroundData

## 戦闘背景DB 1件分の定義（レイヤー1〜3の3層構成：奥から 1 -> 2 -> 3 の順に重ね描画）。

@export var bg_id: String = "battle_bg_1"
@export var display_name: String = "新規戦闘背景"
@export var layer1: BattleBackgroundLayerData = null
@export var layer2: BattleBackgroundLayerData = null
@export var layer3: BattleBackgroundLayerData = null


func ensure_layers() -> void:
	if layer1 == null:
		layer1 = BattleBackgroundLayerData.new()
	if layer2 == null:
		layer2 = BattleBackgroundLayerData.new()
	if layer3 == null:
		layer3 = BattleBackgroundLayerData.new()


func get_layer(layer_num: int) -> BattleBackgroundLayerData:
	ensure_layers()
	match layer_num:
		1:
			return layer1
		2:
			return layer2
		3:
			return layer3
	return layer1
