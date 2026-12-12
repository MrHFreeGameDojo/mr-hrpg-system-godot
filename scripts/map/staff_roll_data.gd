extends Resource
class_name StaffRollData

## 1パターンのスタッフロール定義（例: 偽エンド用 / 真エンド用など複数作成可能）。

@export var staff_roll_id: String = "staff_roll_main"
@export var display_name: String = "メインスタッフロール"
@export var sections: Array[StaffRollSectionData] = []


func duplicate_data() -> StaffRollData:
	var copy := StaffRollData.new()
	copy.staff_roll_id = staff_roll_id
	copy.display_name = display_name
	for sec: StaffRollSectionData in sections:
		if sec != null:
			copy.sections.append(sec.duplicate_section())
	return copy
