extends SceneTree

const _IconGraphicHelper := preload("res://core/scripts/common/icon_graphic_helper.gd")
const _IconSheetPreview := preload("res://editor/scripts/icon_sheet_preview.gd")

var _passed: int = 0
var _failed: int = 0


func _assert_true(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % label)
	else:
		_failed += 1
		printerr("[FAIL] %s" % label)


func _assert_eq_int(actual: int, expected: int, label: String) -> void:
	if actual == expected:
		_passed += 1
		print("[PASS] %s (actual=%d, expected=%d)" % [label, actual, expected])
	else:
		_failed += 1
		printerr("[FAIL] %s (actual=%d, expected=%d)" % [label, actual, expected])


func _initialize() -> void:
	print("=== アイコン設定DB・4DBアイコン参照・戦闘画面状態異常アイコン 統合テスト開始 ===")
	root.size = Vector2i(1280, 720)
	_test_cpp_icon_data_and_defaults()
	_test_icon_graphic_helper_and_slicing()
	await _test_database_editor_icon_ui()
	await _test_battle_status_icon_display_and_rotation()
	print("=== 結果: PASS=%d / FAIL=%d ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _test_cpp_icon_data_and_defaults() -> void:
	print("--- 1. C++ データ構造・バリデーション・既存互換デフォルト ---")
	var icon_set := IconSetData.new()
	_assert_eq_int(icon_set.icon_set_id, 0, "IconSetData.icon_set_id 初期値 = 0")
	_assert_eq_int(icon_set.h_frames, 1, "IconSetData.h_frames 初期値 = 1")
	_assert_eq_int(icon_set.v_frames, 1, "IconSetData.v_frames 初期値 = 1")

	icon_set.icon_set_id = -5
	icon_set.h_frames = 0
	icon_set.v_frames = -3
	_assert_eq_int(icon_set.icon_set_id, 0, "IconSetData.icon_set_id は負数を 0 にクランプ")
	_assert_eq_int(icon_set.h_frames, 1, "IconSetData.h_frames は最小 1 にクランプ")
	_assert_eq_int(icon_set.v_frames, 1, "IconSetData.v_frames は最小 1 にクランプ")

	icon_set.h_frames = 16
	icon_set.v_frames = 21
	icon_set.image_path = "res://resources/rtp/standard/graphics/icon/MrH_IconSet001.png"
	_assert_eq_int(icon_set.get_total_frames(), 336, "16x21 の総パターン数は 336")
	_assert_true(icon_set.is_valid_pattern_index(0), "パターン 0 は有効")
	_assert_true(icon_set.is_valid_pattern_index(335), "パターン 335 は有効")
	_assert_true(not icon_set.is_valid_pattern_index(-1), "パターン -1 は無効")
	_assert_true(not icon_set.is_valid_pattern_index(336), "パターン 336 は範囲外で無効")

	var idb := IconSetDatabase.new()
	_assert_eq_int(idb.get_next_icon_set_id(), 0, "空DBの次回連番ID = 0")
	idb.icon_sets = [icon_set]
	_assert_eq_int(idb.get_next_icon_set_id(), 1, "ID=0 登録後の次回連番ID = 1")
	_assert_true(idb.is_valid_icon_ref(0, 15), "有効なアイコン参照 (0, 15) を検証できる")
	_assert_true(not idb.is_valid_icon_ref(-1, 0), "icon_set_id=-1 は無効参照")
	_assert_true(not idb.is_valid_icon_ref(99, 0), "未登録IDは无效参照")
	_assert_true(not idb.is_valid_icon_ref(0, 999), "範囲外パターン番号は無効参照")

	# 4つのDBデータクラスの初期値とクランプ
	for cls_name: String in ["SkillData", "StatusEffectData", "EquipmentData", "ElementData"]:
		var inst: Object = ClassDB.instantiate(cls_name)
		_assert_true(inst != null, "%s を生成できる" % cls_name)
		_assert_eq_int(int(inst.get("icon_set_id")), -1, "%s.icon_set_id 既定値 = -1" % cls_name)
		_assert_eq_int(int(inst.get("icon_pattern_index")), 0, "%s.icon_pattern_index 既定値 = 0" % cls_name)
		inst.set("icon_set_id", -10)
		inst.set("icon_pattern_index", -4)
		_assert_eq_int(int(inst.get("icon_set_id")), -1, "%s.icon_set_id 負数は -1 に正規化" % cls_name)
		_assert_eq_int(int(inst.get("icon_pattern_index")), 0, "%s.icon_pattern_index 負数は 0 にクランプ" % cls_name)

	# 既存 .tres（icon_set_id/icon_pattern_index 未記載）の安全読込補完確認
	var legacy_tres_path := "user://tmp_legacy_status_db.tres"
	var lf := FileAccess.open(legacy_tres_path, FileAccess.WRITE)
	if lf != null:
		lf.store_string("[gd_resource type=\"StatusEffectDatabase\" format=3]\n\n[sub_resource type=\"StatusEffectData\" id=\"S_old\"]\nstatus_id = \"old_poison\"\ndisplay_name = \"旧毒\"\n\n[resource]\nstatus_effects = Array[StatusEffectData]([SubResource(\"S_old\")])\n")
		lf.close()
	var legacy_db := ResourceLoader.load(legacy_tres_path, "", ResourceLoader.CACHE_MODE_REPLACE) as StatusEffectDatabase
	_assert_true(legacy_db != null and not legacy_db.status_effects.is_empty(), "icon項目未記載の旧 status_effect_database.tres を読み込める")
	if legacy_db != null and not legacy_db.status_effects.is_empty():
		var st0 := legacy_db.status_effects[0] as StatusEffectData
		_assert_eq_int(st0.icon_set_id, -1, "旧状態異常データの未設定 icon_set_id が -1 で補完される")
		_assert_eq_int(st0.icon_pattern_index, 0, "旧状態異常データの未設定 icon_pattern_index が 0 で補完される")
	if FileAccess.file_exists(legacy_tres_path):
		DirAccess.remove_absolute(legacy_tres_path)

	var loaded_status_db := DatabaseStorage.load_database(DatabaseStorage.STATUS_DB_FILE) as StatusEffectDatabase
	_assert_true(loaded_status_db != null and not loaded_status_db.status_effects.is_empty(), "既存 status_effect_database.tres を読み込める")

	var loaded_icon_db := DatabaseStorage.load_database(DatabaseStorage.ICON_SET_DB_FILE) as IconSetDatabase
	_assert_true(loaded_icon_db != null and loaded_icon_db.get_icon_set_by_id(0) != null, "既定 icon_set_database.tres (ID=0) を読み込める")


func _test_icon_graphic_helper_and_slicing() -> void:
	print("--- 2. 画像ディレクトリ解決・プロジェクト優先・AtlasTexture row-major 切り出し ---")
	_IconGraphicHelper.clear_cache()

	var listed := _IconGraphicHelper.list_icon_image_paths()
	var has_mrh_rtp := false
	for p: String in listed:
		if p.ends_with("rtp/standard/graphics/icon/MrH_IconSet001.png"):
			has_mrh_rtp = true
	_assert_true(has_mrh_rtp, "rtp/standard/graphics/icon 配下の画像が列挙される")

	var candidates := _IconGraphicHelper.resolve_icon_sheet_candidate_paths(
		"res://resources/rtp/standard/graphics/icon/MrH_IconSet001.png",
		"defaultgame"
	)
	_assert_true(candidates.size() >= 3, "フォールバック候補パスが構築される")
	if candidates.size() >= 3:
		_assert_true(candidates[0].begins_with("user://game_data/defaultgame/graphics/icon/"), "最優先が user://.../graphics/icon/ である")
		_assert_true(candidates[1] == "res://resources/defaultgame/graphics/icon/MrH_IconSet001.png", "次点が res://.../graphics/icon/ である")
		_assert_true(candidates[2] == "res://resources/rtp/standard/graphics/icon/MrH_IconSet001.png", "最後が rtp/standard/graphics/icon/ である")

	var idb := IconSetDatabase.new()
	var iset := IconSetData.new()
	iset.icon_set_id = 0
	iset.image_path = "res://resources/rtp/standard/graphics/icon/MrH_IconSet001.png"
	iset.h_frames = 16
	iset.v_frames = 21
	idb.icon_sets = [iset]

	var a0 := _IconGraphicHelper.get_icon_atlas_texture(idb, 0, 0)
	var a1 := _IconGraphicHelper.get_icon_atlas_texture(idb, 0, 1)
	var a16 := _IconGraphicHelper.get_icon_atlas_texture(idb, 0, 16)
	var a_last := _IconGraphicHelper.get_icon_atlas_texture(idb, 0, 335)
	_assert_true(a0 != null and a0.region == Rect2(0, 0, 24, 24), "row-major #0 = (0,0,24,24)")
	_assert_true(a1 != null and a1.region == Rect2(24, 0, 24, 24), "row-major #1 = (24,0,24,24)")
	_assert_true(a16 != null and a16.region == Rect2(0, 24, 24, 24), "row-major #16 = (0,24,24,24)")
	_assert_true(a_last != null and a_last.region == Rect2(360, 480, 24, 24), "row-major #335 = (360,480,24,24)")

	# キャッシュ同一参照の検証
	var a16_again := _IconGraphicHelper.get_icon_atlas_texture(idb, 0, 16)
	_assert_true(a16 == a16_again, "同一アイコン参照はキャッシュ済 AtlasTexture を再利用する")

	# 異常系フォールバック（クラッシュせず null）
	_assert_true(_IconGraphicHelper.get_icon_atlas_texture(idb, -1, 0) == null, "icon_set_id=-1 で null フォールバック")
	_assert_true(_IconGraphicHelper.get_icon_atlas_texture(idb, 42, 0) == null, "存在しない icon_set_id で null フォールバック")
	_assert_true(_IconGraphicHelper.get_icon_atlas_texture(idb, 0, 336) == null, "範囲外 pattern_index で null フォールバック")
	var broken := IconSetData.new()
	broken.icon_set_id = 1
	broken.image_path = "res://resources/rtp/standard/graphics/icon/nonexistent_file_xyz.png"
	broken.h_frames = 4
	broken.v_frames = 4
	idb.icon_sets = [iset, broken]
	_assert_true(_IconGraphicHelper.get_icon_atlas_texture(idb, 1, 0) == null, "画像読込不可で null フォールバック")


func _test_database_editor_icon_ui() -> void:
	print("--- 3. DatabaseEditor アイコン設定タブ & 4DB参照UI検証 ---")
	var scene := load("res://editor/scenes/database_editor_scene.tscn") as PackedScene
	_assert_true(scene != null, "database_editor_scene.tscn を読み込める")
	if scene == null:
		return

	var ed := scene.instantiate()
	root.add_child(ed)
	await process_frame
	await process_frame

	var main_tabs: TabContainer = ed.get_node("MarginContainer/RootVBox/MainTabs")
	var icon_tab_idx := -1
	for i in range(main_tabs.get_tab_count()):
		if main_tabs.get_tab_title(i) == "アイコン設定":
			icon_tab_idx = i
			break
	_assert_true(icon_tab_idx >= 0, "DatabaseEditor に「アイコン設定」タブが存在する")

	if icon_tab_idx >= 0:
		main_tabs.current_tab = icon_tab_idx
		await process_frame
		await process_frame
		var previews := main_tabs.get_tab_control(icon_tab_idx).find_children("*", "Control", true, false)
		var found_grid_preview := false
		for n in previews:
			if n is _IconSheetPreview:
				found_grid_preview = true
				_assert_true((n as _IconSheetPreview).get_cell_pixel_size() == Vector2i(24, 24), "アイコン設定プレビューの1セルサイズが 24x24")
		_assert_true(found_grid_preview, "アイコン設定タブ内に分割グリッドプレビューが存在する")

		# 追加・削除テスト
		var before_cnt: int = ed._icon_set_db.icon_sets.size()
		ed._on_add_icon_set()
		await process_frame
		_assert_eq_int(ed._icon_set_db.icon_sets.size(), before_cnt + 1, "アイコン設定を追加できる")
		ed._on_del_icon_set()
		await process_frame
		_assert_eq_int(ed._icon_set_db.icon_sets.size(), before_cnt, "アイコン設定を削除できる")

	# 4つのDBタブ（スキル=2, 装備=3, 状態異常=5, 属性=8）で横収まり確認
	for tab_i in [2, 3, 5, 8]:
		main_tabs.current_tab = tab_i
		await process_frame
		await process_frame
		var tab_ctrl: Control = main_tabs.get_tab_control(tab_i)
		var found_icon_section := false
		for lbl: Label in tab_ctrl.find_children("*", "Label", true, false):
			if lbl.text.contains("アイコン参照設定"):
				found_icon_section = true
				break
		_assert_true(found_icon_section, "%s に「アイコン参照設定」UIが存在する" % tab_ctrl.name)

	ed.queue_free()
	await process_frame


func _test_battle_status_icon_display_and_rotation() -> void:
	print("--- 4. 戦闘画面 状態異常アイコン表示・36x36(150%)・Nearest・複数ループ・安全更新 ---")
	var packed := load("res://core/scenes/battle/battle_test_scene.tscn") as PackedScene
	_assert_true(packed != null, "battle_test_scene.tscn を読み込める")
	if packed == null:
		return

	var ui := packed.instantiate()
	ui.auto_start_test_battle = false
	root.add_child(ui)
	await process_frame
	await process_frame

	var ctrl: Node = ui.get("controller")
	var bm: BattleManager = ctrl.battle_manager
	bm.auto_finish_presentation = true

	var icon_db := IconSetDatabase.new()
	var iset := IconSetData.new()
	iset.icon_set_id = 0
	iset.display_name = "標準"
	iset.image_path = "res://resources/rtp/standard/graphics/icon/MrH_IconSet001.png"
	iset.h_frames = 16
	iset.v_frames = 21
	icon_db.icon_sets = [iset]
	bm.icon_set_database = icon_db

	var st_unset := StatusEffectData.new()
	st_unset.status_id = "st_unset"
	st_unset.display_name = "アイコン未設定"
	st_unset.icon_set_id = -1

	var st_oob := StatusEffectData.new()
	st_oob.status_id = "st_oob"
	st_oob.display_name = "範囲外アイコン"
	st_oob.icon_set_id = 0
	st_oob.icon_pattern_index = 999

	var st_1 := StatusEffectData.new()
	st_1.status_id = "st_1"
	st_1.display_name = "状態1"
	st_1.is_debuff = true
	st_1.icon_set_id = 0
	st_1.icon_pattern_index = 1

	var st_2 := StatusEffectData.new()
	st_2.status_id = "st_2"
	st_2.display_name = "状態2"
	st_2.is_debuff = true
	st_2.icon_set_id = 0
	st_2.icon_pattern_index = 17

	var st_3 := StatusEffectData.new()
	st_3.status_id = "st_3"
	st_3.display_name = "状態3"
	st_3.is_debuff = false
	st_3.icon_set_id = 0
	st_3.icon_pattern_index = 33

	var sdb := StatusEffectDatabase.new()
	sdb.status_effects = [st_unset, st_oob, st_1, st_2, st_3]
	bm.status_effect_database = sdb

	var hero := BattlerData.new()
	hero.battler_id = "hero"
	hero.display_name = "勇者"
	hero.is_ally = true
	hero.max_hp = 500
	hero.agility = 30

	var enemy := BattlerData.new()
	enemy.battler_id = "slime"
	enemy.display_name = "スライム"
	enemy.is_ally = false
	enemy.max_hp = 500
	enemy.agility = 10
	var pat := EnemyActionPattern.new()
	pat.action_kind = EnemyActionPattern.ENEMY_ACTION_WAIT
	enemy.action_patterns = [pat]

	var party_arr: Array[BattlerData] = [hero]
	var enemy_arr: Array[BattlerData] = [enemy]
	ctrl.start_encounter(party_arr, enemy_arr)
	await process_frame
	await process_frame

	var hero_st: BattlerState = null
	for s in bm.get_all_battler_states():
		if s.get_team() == BattleManager.BATTLE_TEAM_PLAYER:
			hero_st = s
			break
	_assert_true(hero_st != null, "味方 BattlerState が取得できる")
	if hero_st == null:
		ui.queue_free()
		return

	# A. 0個 -> 非表示
	var cards: Dictionary = ui.get("_battler_cards")
	var badge: PanelContainer = cards[hero_st.get_instance_id()]["status_badge"]
	_assert_true(not badge.visible, "状態異常0個時は非表示")

	# B. 未設定 / 範囲外のみ -> 非表示
	hero_st.add_or_refresh_status_effect(st_unset, 3, false)
	hero_st.add_or_refresh_status_effect(st_oob, 3, false)
	ui.call("_refresh_all_ui")
	await process_frame
	cards = ui.get("_battler_cards")
	badge = cards[hero_st.get_instance_id()]["status_badge"]
	_assert_true(not badge.visible, "アイコン未設定・範囲外のみ時は非表示")

	# C. 有効アイコン1個 -> 36x36(150%)・Nearest・固定表示（時間経過でも切り替わらない）
	hero_st.add_or_refresh_status_effect(st_1, 3, false)
	ui.call("_refresh_all_ui")
	await process_frame
	cards = ui.get("_battler_cards")
	badge = cards[hero_st.get_instance_id()]["status_badge"]
	_assert_true(badge.visible, "有効アイコン1個付与時は表示される")
	var icon_rect: TextureRect = badge.get_meta("icon_rect") as TextureRect
	_assert_true(icon_rect.size == Vector2(36, 36), "アイコン表示サイズが 24x24 の 150%% (36x36) である (actual=%s)" % str(icon_rect.size))
	_assert_eq_int(icon_rect.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST, "テクスチャフィルタが NEAREST である")
	var atlas_single := icon_rect.texture as AtlasTexture
	_assert_true(atlas_single != null and atlas_single.region == Rect2(24, 0, 24, 24), "1個目 (#1) の切り出しリージョンが正しい")
	ui.call("_advance_status_icon_rotations")
	_assert_true(icon_rect.texture == atlas_single, "有効アイコン1個時は時間経過でも固定表示のまま")

	# D. 有効アイコン複数 (3個) -> ループ切り替え
	hero_st.add_or_refresh_status_effect(st_2, 3, false)
	hero_st.add_or_refresh_status_effect(st_3, 3, false)
	ui.call("_refresh_all_ui")
	await process_frame
	cards = ui.get("_battler_cards")
	badge = cards[hero_st.get_instance_id()]["status_badge"]
	icon_rect = badge.get_meta("icon_rect") as TextureRect
	var r0 := (icon_rect.texture as AtlasTexture).region
	ui.call("_advance_status_icon_rotations")
	var r1 := (icon_rect.texture as AtlasTexture).region
	ui.call("_advance_status_icon_rotations")
	var r2 := (icon_rect.texture as AtlasTexture).region
	ui.call("_advance_status_icon_rotations")
	var r3 := (icon_rect.texture as AtlasTexture).region
	_assert_true(r0 == Rect2(24, 0, 24, 24) and r1 == Rect2(24, 24, 24, 24) and r2 == Rect2(24, 48, 24, 24) and r3 == r0, "複数状態異常が 1->2->3->1 でループ切り替え表示される")

	# E. インデックスが2の位置で状態異常を2つ解除 -> 範囲外参照なく安全に1個固定表示へ更新される
	ui.call("_advance_status_icon_rotations")
	ui.call("_advance_status_icon_rotations") # index -> 2
	hero_st.remove_status_effect("st_2")
	hero_st.remove_status_effect("st_3")
	ui.call("_refresh_all_ui")
	await process_frame
	cards = ui.get("_battler_cards")
	badge = cards[hero_st.get_instance_id()]["status_badge"]
	icon_rect = badge.get_meta("icon_rect") as TextureRect
	_assert_true(badge.visible and (icon_rect.texture as AtlasTexture).region == Rect2(24, 0, 24, 24), "状態異常解除後も範囲外参照せず残存アイコン (#1) へ安全に更新される")

	# F. 最後の有効アイコンも解除 -> 非表示
	hero_st.remove_status_effect("st_1")
	ui.call("_refresh_all_ui")
	await process_frame
	cards = ui.get("_battler_cards")
	badge = cards[hero_st.get_instance_id()]["status_badge"]
	_assert_true(not badge.visible, "全状態異常解除で非表示に戻る")

	ui.queue_free()
	await process_frame
