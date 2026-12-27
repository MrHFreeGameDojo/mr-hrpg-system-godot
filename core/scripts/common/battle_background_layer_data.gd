extends Resource
class_name BattleBackgroundLayerData

## 戦闘背景の1レイヤー分の設定データ。
## 色相・彩度・明度・RGB度合い・ネガポジ反転・ぼかし強度を保持する。

@export var image_path: String = ""
@export var hue: float = 0.0
@export var saturation: float = 0.0
@export var brightness: float = 0.0
@export var red: float = 0.0
@export var green: float = 0.0
@export var blue: float = 0.0
@export var invert_colors: bool = false
@export var blur_strength: float = 0.0
