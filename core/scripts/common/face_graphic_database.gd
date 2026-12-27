extends Resource
class_name FaceGraphicDatabase

## 全顔画像設定を管理するデータベース Resource (face_graphic_database.tres)。

@export var entries: Array[FaceGraphicData] = []


func get_face_by_id(target_id: String) -> FaceGraphicData:
	var clean := target_id.strip_edges()
	if clean.is_empty():
		return null
	for entry: FaceGraphicData in entries:
		if entry != null and entry.face_id == clean:
			return entry
	return null


func get_face_display_name(target_id: String) -> String:
	var f := get_face_by_id(target_id)
	if f != null and not f.display_name.is_empty():
		return f.display_name
	return target_id
