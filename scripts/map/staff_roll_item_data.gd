extends Resource
class_name StaffRollItemData

## スタッフロール内の1クレジット項目。
## URLはゲーム内のスタッフロール再生時には純粋なテキストとしてのみ表示され、リンク反応しない。

@export var site_name: String = ""
@export var person_name: String = ""
@export var url: String = ""
@export_multiline var notes: String = ""


func duplicate_item() -> StaffRollItemData:
	var copy := StaffRollItemData.new()
	copy.site_name = site_name
	copy.person_name = person_name
	copy.url = url
	copy.notes = notes
	return copy
