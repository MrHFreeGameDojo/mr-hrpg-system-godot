extends Resource
class_name FaceGraphicData

## 顔画像設定DB 1件分の定義リソース。
## 分割数・パターン番号・トリミング範囲を保持し、未設定時はデフォルト値で後方互換を維持する。

@export var face_id: String = "face_1"
@export var display_name: String = "新規顔画像"
@export var image_path: String = ""
## 横分割数（1以上）
@export var cols: int = 1
## 縦分割数（1以上）
@export var rows: int = 1
## パターン番号（0始まりインデックス）
@export var pattern_index: int = 0
## トリミング左上X（分割後セル内オフセット）
@export var trim_x: int = 0
## トリミング左上Y（分割後セル内オフセット）
@export var trim_y: int = 0
## トリミング横サイズ（0以下の場合は分割後の元画像幅をそのまま使用）
@export var trim_width: int = 0
## トリミング縦サイズ（0以下の場合は分割後の元画像高さをそのまま使用）
@export var trim_height: int = 0
