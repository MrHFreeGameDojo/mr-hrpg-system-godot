extends Resource
class_name StaffRollDatabase

## 複数パターンのスタッフロールを単一ファイル (staff_roll_database.tres) で管理するデータベース。

@export var staff_rolls: Array[StaffRollData] = []


func get_staff_roll_by_id(id: String) -> StaffRollData:
	var target := id.strip_edges()
	if target.is_empty():
		return null
	for sr: StaffRollData in staff_rolls:
		if sr != null and sr.staff_roll_id == target:
			return sr
	return null


func ensure_valid_entries() -> void:
	var cleaned: Array[StaffRollData] = []
	for sr: StaffRollData in staff_rolls:
		if sr != null:
			cleaned.append(sr)
	staff_rolls = cleaned


func duplicate_database() -> StaffRollDatabase:
	var copy := StaffRollDatabase.new()
	for sr: StaffRollData in staff_rolls:
		if sr != null:
			copy.staff_rolls.append(sr.duplicate_data())
	return copy


static func create_default_database() -> StaffRollDatabase:
	var db := StaffRollDatabase.new()

	var main_sr := StaffRollData.new()
	main_sr.staff_roll_id = "staff_roll_true"
	main_sr.display_name = "本番スタッフロール"

	var sec_prod := StaffRollSectionData.new()
	sec_prod.section_title = "制作"
	var it_prod := StaffRollItemData.new()
	it_prod.site_name = "Mr.HRPGSystem Project"
	it_prod.person_name = "開発チーム"
	it_prod.url = "https://example.invalid/mr-hrpg"
	it_prod.notes = "企画・プログラム・システム設計\nご愛顧いただきありがとうございます。"
	sec_prod.items.append(it_prod)

	var sec_gfx := StaffRollSectionData.new()
	sec_gfx.section_title = "画像素材"
	var it_gfx := StaffRollItemData.new()
	it_gfx.site_name = "サンプル素材集"
	it_gfx.person_name = "ドット絵担当"
	it_gfx.url = ""
	it_gfx.notes = "マップチップ・キャラクターチップ"
	sec_gfx.items.append(it_gfx)

	var sec_bgm := StaffRollSectionData.new()
	sec_bgm.section_title = "音楽素材"
	var it_bgm := StaffRollItemData.new()
	it_bgm.site_name = "サンプル音楽工房"
	it_bgm.person_name = "サウンド担当"
	it_bgm.url = ""
	it_bgm.notes = "BGM・ジングル"
	sec_bgm.items.append(it_bgm)

	var sec_se := StaffRollSectionData.new()
	sec_se.section_title = "効果音素材"
	var it_se := StaffRollItemData.new()
	it_se.site_name = "サンプル効果音ラボ"
	it_se.person_name = "SE担当"
	it_se.url = ""
	it_se.notes = "バトル・UI効果音"
	sec_se.items.append(it_se)

	main_sr.sections.append(sec_prod)
	main_sr.sections.append(sec_gfx)
	main_sr.sections.append(sec_bgm)
	main_sr.sections.append(sec_se)
	db.staff_rolls.append(main_sr)

	var fake_sr := StaffRollData.new()
	fake_sr.staff_roll_id = "staff_roll_fake"
	fake_sr.display_name = "仮エンド用スタッフロール"
	var sec_fake := StaffRollSectionData.new()
	sec_fake.section_title = "制作"
	var it_fake := StaffRollItemData.new()
	it_fake.site_name = "Mr.HRPGSystem"
	it_fake.person_name = "？？？"
	it_fake.url = ""
	it_fake.notes = "まだ物語は終わっていない……"
	sec_fake.items.append(it_fake)
	fake_sr.sections.append(sec_fake)
	db.staff_rolls.append(fake_sr)

	return db
