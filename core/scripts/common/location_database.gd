extends Resource
class_name LocationDatabase

## テレポート・エスケープの移動先を管理するデータベース Resource (location_database.tres)。

@export var entries: Array[LocationData] = []


func get_location_by_id(target_id: String) -> LocationData:
	var clean := target_id.strip_edges()
	if clean.is_empty():
		return null
	for entry: LocationData in entries:
		if entry != null and entry.location_id == clean:
			return entry
	return null


func get_location_display_name(target_id: String) -> String:
	var loc := get_location_by_id(target_id)
	if loc != null and not loc.display_name.is_empty():
		return loc.display_name
	return target_id
