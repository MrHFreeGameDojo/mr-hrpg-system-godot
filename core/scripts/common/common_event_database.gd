extends Resource
class_name CommonEventDatabase

## 全コモンイベントを管理するデータベース Resource (common_event_database.tres)。

@export var events: Array[CommonEventData] = []


func get_event_by_id(target_id: String) -> CommonEventData:
	var clean_id := target_id.strip_edges()
	if clean_id.is_empty():
		return null
	for ev: CommonEventData in events:
		if ev != null and ev.event_id == clean_id:
			return ev
	return null


func get_event_display_name(target_id: String) -> String:
	var ev := get_event_by_id(target_id)
	if ev != null and not ev.display_name.strip_edges().is_empty():
		return ev.display_name
	return target_id
