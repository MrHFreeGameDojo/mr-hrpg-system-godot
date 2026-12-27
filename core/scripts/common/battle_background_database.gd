extends Resource
class_name BattleBackgroundDatabase

## 全戦闘背景を管理するデータベース Resource (battle_background_database.tres)。

@export var backgrounds: Array[BattleBackgroundData] = []


func get_background_by_id(target_id: String) -> BattleBackgroundData:
	var clean := target_id.strip_edges()
	if clean.is_empty():
		return null
	for bg: BattleBackgroundData in backgrounds:
		if bg != null and bg.bg_id == clean:
			bg.ensure_layers()
			return bg
	return null


func get_background_display_name(target_id: String) -> String:
	var bg := get_background_by_id(target_id)
	if bg != null and not bg.display_name.is_empty():
		return bg.display_name
	return target_id
