extends Resource
class_name StaffRollSectionData

## スタッフロール内の1セクション（「制作」「画像素材」「音楽素材」「効果音素材」など）。

@export var section_title: String = "新規セクション"
@export var items: Array[StaffRollItemData] = []


func duplicate_section() -> StaffRollSectionData:
	var copy := StaffRollSectionData.new()
	copy.section_title = section_title
	for it: StaffRollItemData in items:
		if it != null:
			copy.items.append(it.duplicate_item())
	return copy
