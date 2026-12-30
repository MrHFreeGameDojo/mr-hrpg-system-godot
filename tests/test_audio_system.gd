extends SceneTree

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


func _assert_eq_str(actual: String, expected: String, label: String) -> void:
	if actual == expected:
		_passed += 1
		print("[PASS] %s (actual='%s')" % [label, actual])
	else:
		_failed += 1
		printerr("[FAIL] %s (actual='%s', expected='%s')" % [label, actual, expected])


func _assert_near(actual: float, expected: float, label: String, eps: float = 1e-4) -> void:
	if absf(actual - expected) <= eps:
		_passed += 1
		print("[PASS] %s (actual=%.4f, expected=%.4f)" % [label, actual, expected])
	else:
		_failed += 1
		printerr("[FAIL] %s (actual=%.4f, expected=%.4f)" % [label, actual, expected])


func _write_short_test_midi(path: String) -> bool:
	# SMF Format 0, 1 track, division=480, 120BPM, C4 96 ticks (~0.1s) + EndOfTrack
	var trk := PackedByteArray([
		0x00, 0xFF, 0x51, 0x03, 0x07, 0xA1, 0x20,
		0x00, 0x90, 0x3C, 0x50,
		0x60, 0x80, 0x3C, 0x00,
		0x00, 0xFF, 0x2F, 0x00,
	])
	var tl := trk.size()
	var buf := PackedByteArray([
		0x4D, 0x54, 0x68, 0x64, 0x00, 0x00, 0x00, 0x06,
		0x00, 0x00, 0x00, 0x01, 0x01, 0xE0,
		0x4D, 0x54, 0x72, 0x6B,
		(tl >> 24) & 0xFF, (tl >> 16) & 0xFF, (tl >> 8) & 0xFF, tl & 0xFF,
	])
	buf.append_array(trk)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_buffer(buf)
	f.close()
	return true


func _build_synthetic_ogg_header_packet_bytes(loop_start: int, loop_length: int, sample_rate: int = 44100) -> PackedByteArray:
	# Vorbis ID パケット (\x01vorbis) と Comment パケット (\x03vorbis) を格納した最小 Ogg ページ2枚を生成
	var id_pkt := PackedByteArray()
	id_pkt.append(0x01)
	id_pkt.append_array("vorbis".to_ascii_buffer())
	for _i in range(4):
		id_pkt.append(0) # version=0
	id_pkt.append(2) # channels=2
	id_pkt.append_array(_u32_le(sample_rate))
	for _i in range(12):
		id_pkt.append(0)
	id_pkt.append(0x88) # blocksize
	id_pkt.append(0x01) # framing

	var c1 := ("LOOPSTART=%d" % loop_start).to_ascii_buffer()
	var c2 := ("LOOPLENGTH=%d" % loop_length).to_ascii_buffer()
	var vendor := "mrhrpg".to_ascii_buffer()
	var cm_pkt := PackedByteArray()
	cm_pkt.append(0x03)
	cm_pkt.append_array("vorbis".to_ascii_buffer())
	cm_pkt.append_array(_u32_le(vendor.size()))
	cm_pkt.append_array(vendor)
	cm_pkt.append_array(_u32_le(2))
	cm_pkt.append_array(_u32_le(c1.size()))
	cm_pkt.append_array(c1)
	cm_pkt.append_array(_u32_le(c2.size()))
	cm_pkt.append_array(c2)
	cm_pkt.append(0x01)

	var out := PackedByteArray()
	out.append_array(_wrap_ogg_page(id_pkt, 0))
	out.append_array(_wrap_ogg_page(cm_pkt, 100000))
	return out


func _u32_le(v: int) -> PackedByteArray:
	var b := PackedByteArray()
	b.resize(4)
	b[0] = v & 0xFF
	b[1] = (v >> 8) & 0xFF
	b[2] = (v >> 16) & 0xFF
	b[3] = (v >> 24) & 0xFF
	return b


func _wrap_ogg_page(pkt: PackedByteArray, granule: int) -> PackedByteArray:
	var p := PackedByteArray()
	p.append_array("OggS".to_ascii_buffer())
	p.append(0) # version
	p.append(0) # header_type
	for i in range(8):
		p.append((granule >> (i * 8)) & 0xFF)
	p.append_array(_u32_le(1)) # serial
	p.append_array(_u32_le(0)) # seq
	p.append_array(_u32_le(0)) # crc
	p.append(1) # 1 segment (<255)
	p.append(pkt.size())
	p.append_array(pkt)
	return p


func _init() -> void:
	await process_frame
	await _run_all()
	print("==================================================")
	print("AUDIO SYSTEM TEST RESULT: PASS=%d / FAIL=%d" % [_passed, _failed])
	print("==================================================")
	quit(1 if _failed > 0 else 0)


func _run_all() -> void:
	var audio_mgr := AudioManager.ensure_instance()
	_assert_true(audio_mgr != null, "AudioManager singleton initialized")

	# 1. AudioEntryData / AudioDatabase クランプと検索
	var entry := AudioEntryData.new()
	entry.audio_id = "bgm_test"
	entry.display_name = "テスト戦闘"
	entry.volume = 150
	_assert_eq_int(entry.volume, 100, "AudioEntryData volume clamped to 100")
	entry.volume = -10
	_assert_eq_int(entry.volume, 0, "AudioEntryData volume clamped to 0")
	entry.volume = 85
	entry.frequency = 5
	_assert_eq_int(entry.frequency, 10, "AudioEntryData frequency clamped to 10")
	entry.frequency = 300
	_assert_eq_int(entry.frequency, 200, "AudioEntryData frequency clamped to 200")
	entry.frequency = 125
	entry.pitch_shift = 40
	_assert_eq_int(entry.pitch_shift, 24, "AudioEntryData pitch_shift clamped to +24")
	entry.pitch_shift = -40
	_assert_eq_int(entry.pitch_shift, -24, "AudioEntryData pitch_shift clamped to -24")
	entry.pitch_shift = 3

	var adb := AudioDatabase.new()
	var arr: Array[AudioEntryData] = [entry]
	adb.entries = Array(arr, TYPE_OBJECT, &"AudioEntryData", null)
	_assert_true(adb.get_entry_by_id("bgm_test") == entry, "AudioDatabase get_entry_by_id returns matching entry")
	_assert_eq_str(adb.get_display_name_by_id("bgm_test"), "テスト戦闘", "AudioDatabase get_display_name_by_id")

	# 2. GameSystemDatabase オーディオ6項目
	var sys_db := GameSystemDatabase.new()
	sys_db.title_bgm_id = "bgm_title"
	sys_db.battle_bgm_id = "bgm_battle"
	sys_db.victory_me_id = "me_win"
	sys_db.victory_bgm_id = "bgm_win"
	sys_db.gameover_me_id = "me_go"
	sys_db.gameover_bgm_id = "bgm_go"
	_assert_eq_str(sys_db.title_bgm_id, "bgm_title", "GameSystemDatabase title_bgm_id")
	_assert_eq_str(sys_db.battle_bgm_id, "bgm_battle", "GameSystemDatabase battle_bgm_id")
	_assert_eq_str(sys_db.victory_me_id, "me_win", "GameSystemDatabase victory_me_id")
	_assert_eq_str(sys_db.victory_bgm_id, "bgm_win", "GameSystemDatabase victory_bgm_id")
	_assert_eq_str(sys_db.gameover_me_id, "me_go", "GameSystemDatabase gameover_me_id")
	_assert_eq_str(sys_db.gameover_bgm_id, "bgm_go", "GameSystemDatabase gameover_bgm_id")

	# 3. DatabaseStorage オーディオパス解決・拡張子対応・SoundFontパス
	var sf2 := DatabaseStorage.resolve_soundfont_path()
	_assert_true(FileAccess.file_exists(sf2), "SoundFont resolved and exists: %s" % sf2)
	_assert_eq_str(DatabaseStorage.get_rtp_audio_dir("bgm"), "res://resources/rtp/maoudamasii/audios/bgm/", "RTP BGM dir")
	_assert_eq_str(DatabaseStorage.get_rtp_audio_dir("bgs"), "", "RTP BGS dir is empty (project only)")
	_assert_eq_str(DatabaseStorage.get_rtp_audio_dir("me"), "res://resources/rtp/maoudamasii/audios/me/", "RTP ME dir")
	_assert_eq_str(DatabaseStorage.get_rtp_audio_dir("se"), "res://resources/rtp/maoudamasii/audios/se/", "RTP SE dir")
	_assert_true(DatabaseStorage.is_supported_audio_file("a.mid", "bgm"), "BGM supports .mid")
	_assert_true(DatabaseStorage.is_supported_audio_file("a.ogg", "bgm"), "BGM supports .ogg")
	_assert_true(DatabaseStorage.is_supported_audio_file("a.mid", "me"), "ME supports .mid")
	_assert_true(DatabaseStorage.is_supported_audio_file("a.ogg", "me"), "ME supports .ogg")
	_assert_true(not DatabaseStorage.is_supported_audio_file("a.mid", "bgs"), "BGS rejects .mid")
	_assert_true(DatabaseStorage.is_supported_audio_file("a.ogg", "bgs"), "BGS supports .ogg")
	_assert_true(not DatabaseStorage.is_supported_audio_file("a.mid", "se"), "SE rejects .mid")
	_assert_true(DatabaseStorage.is_supported_audio_file("a.ogg", "se"), "SE supports .ogg")

	# 4. AudioStreamMidi + public_domain_benten.sf2 ロード・CC111・音声生成テスト
	var midi_path := "res://resources/rtp/maoudamasii/audios/bgm/Battle03.mid"
	var midi_stream := AudioStreamMidi.new()
	_assert_true(midi_stream.load_midi_and_soundfont(midi_path, sf2), "AudioStreamMidi loads Battle03.mid + SF2")
	_assert_true(midi_stream.has_cc111_loop(), "Battle03.mid CC111 loop detected")
	_assert_true(midi_stream.get_loop_start_tick() >= 0 and midi_stream.get_total_ticks() > 0, "Battle03.mid valid ticks")
	midi_stream.loop_enabled = true
	midi_stream.speed_scale = 1.25
	midi_stream.transpose_semitones = 2
	var pb := midi_stream.instantiate_playback()
	_assert_true(pb != null, "AudioStreamMidi instantiate_playback valid")
	pb.start(0.0)
	_assert_true(pb.is_playing(), "AudioStreamPlaybackMidi is_playing after start")
	var has_signal := false
	for _chunk_i in range(20):
		var frames: PackedVector2Array = pb.mix_audio(1.0, 1024)
		for f: Vector2 in frames:
			if absf(f.x) > 0.0001 or absf(f.y) > 0.0001:
				has_signal = true
				break
		if has_signal:
			break
	_assert_true(has_signal, "AudioStreamPlaybackMidi renders non-silent PCM frames from SF2")
	pb.stop()

	# 5. OggLoopHelper タグパース & 実Oggファイル読み込みテスト
	var syn_ogg := _build_synthetic_ogg_header_packet_bytes(12345, 67890, 48000)
	var tag_info := OggLoopHelper.parse_vorbis_loop_tags(syn_ogg)
	_assert_true(bool(tag_info.get("has_loop_start", false)), "OggLoopHelper detects LOOPSTART")
	_assert_true(bool(tag_info.get("has_loop_length", false)), "OggLoopHelper detects LOOPLENGTH")
	_assert_eq_int(int(tag_info.get("loop_start", 0)), 12345, "OggLoopHelper LOOPSTART value")
	_assert_eq_int(int(tag_info.get("loop_length", 0)), 67890, "OggLoopHelper LOOPLENGTH value")
	_assert_eq_int(int(tag_info.get("sample_rate", 0)), 48000, "OggLoopHelper sample_rate value")

	var ogg_se_path := "res://resources/rtp/maoudamasii/audios/se/Battle01.ogg"
	var ogg_se_stream := OggLoopHelper.load_ogg_stream(ogg_se_path, false)
	_assert_true(ogg_se_stream != null, "OggLoopHelper loads SE Battle01.ogg (non-loop)")
	var ogg_bgm_stream := OggLoopHelper.load_ogg_stream(ogg_se_path, true)
	_assert_true(ogg_bgm_stream != null, "OggLoopHelper loads Ogg with loop=true")

	# 6. AudioManager.build_stream_and_params (周波数・音程の .mid vs .ogg 分岐検証)
	var mid_entry := AudioEntryData.new()
	mid_entry.audio_id = "m1"
	mid_entry.file_path = midi_path
	mid_entry.volume = 80
	mid_entry.frequency = 150
	mid_entry.pitch_shift = -5
	var mid_built: Dictionary = AudioManager.build_stream_and_params(mid_entry, "bgm")
	_assert_true(not mid_built.is_empty(), "build_stream_and_params succeeds for BGM .mid")
	_assert_true(bool(mid_built.get("is_midi", false)), "BGM .mid marked is_midi=true")
	_assert_near(float(mid_built.get("pitch_scale", 0.0)), 1.0, "BGM .mid pitch_scale stays 1.0 (frequency=speed only)")
	var built_mid_stream := mid_built.get("stream") as AudioStreamMidi
	_assert_true(built_mid_stream != null, "Built stream is AudioStreamMidi")
	if built_mid_stream != null:
		_assert_near(built_mid_stream.speed_scale, 1.5, "BGM .mid speed_scale=1.5 from frequency=150")
		_assert_eq_int(built_mid_stream.transpose_semitones, -5, "BGM .mid transpose_semitones=-5")

	var ogg_entry := AudioEntryData.new()
	ogg_entry.audio_id = "o1"
	ogg_entry.file_path = ogg_se_path
	ogg_entry.volume = 90
	ogg_entry.frequency = 120
	ogg_entry.pitch_shift = 7 # .ogg なので無視されること
	var ogg_built: Dictionary = AudioManager.build_stream_and_params(ogg_entry, "se")
	_assert_true(not ogg_built.is_empty(), "build_stream_and_params succeeds for SE .ogg")
	_assert_true(not bool(ogg_built.get("is_midi", true)), "SE .ogg marked is_midi=false")
	_assert_near(float(ogg_built.get("pitch_scale", 0.0)), 1.2, "SE .ogg pitch_scale=1.2 (speed & pitch linked)")

	var bad_bgs := AudioEntryData.new()
	bad_bgs.audio_id = "bgs_bad"
	bad_bgs.file_path = midi_path
	_assert_true(AudioManager.build_stream_and_params(bad_bgs, "bgs").is_empty(), "BGS rejects .mid file")

	# 7. AudioManager 再生・MEポーズ・フェード復帰／再再生フェード無し
	var me_entry := AudioEntryData.new()
	me_entry.audio_id = "me_test"
	me_entry.file_path = "res://resources/rtp/maoudamasii/audios/me/Jingle01.mid"
	me_entry.volume = 100
	me_entry.frequency = 100
	me_entry.pitch_shift = 0
	var test_bgm_db := AudioDatabase.new()
	test_bgm_db.entries = Array([mid_entry], TYPE_OBJECT, &"AudioEntryData", null)
	var test_me_db := AudioDatabase.new()
	test_me_db.entries = Array([me_entry], TYPE_OBJECT, &"AudioEntryData", null)

	_assert_true(AudioManager.play_bgm("m1", true, test_bgm_db), "AudioManager.play_bgm starts MIDI BGM")
	_assert_true(AudioManager.is_bgm_playing(), "BGM is playing")
	_assert_true(AudioManager.play_me("me_test", test_me_db), "AudioManager.play_me starts MIDI ME")
	_assert_true(AudioManager.is_me_playing(), "ME is playing")
	_assert_true(audio_mgr._bgm_paused_by_me and audio_mgr._bgm_player.stream_paused, "BGM paused while ME playing")

	# ME中にBGMを最初から再生し直す -> フェード無しで即復帰
	_assert_true(AudioManager.play_bgm("m1", true, test_bgm_db), "Restart BGM during ME succeeds")
	_assert_true(not audio_mgr._bgm_paused_by_me and not audio_mgr._bgm_player.stream_paused, "BGM resumed immediately without fade when restarted")

	# ME終了時のフェードイン復帰挙動（_on_me_finished トリガー検証）
	_assert_true(AudioManager.play_me("me_test", test_me_db), "AudioManager.play_me pauses BGM again")
	_assert_true(audio_mgr._bgm_paused_by_me and audio_mgr._bgm_player.stream_paused, "BGM paused during second ME")
	audio_mgr._on_me_finished()
	_assert_true(not audio_mgr._bgm_paused_by_me and not audio_mgr._bgm_player.stream_paused, "BGM unpaused on ME finish")
	_assert_true(audio_mgr._bgm_fade_tween != null and audio_mgr._bgm_fade_tween.is_valid(), "BGM fade-in tween started on ME finish")
	AudioManager.stop_all_audio()

	# 8. イベントコマンド生成・適用・要約・セッション永続化
	var session := MapRuntimeSession.new()
	session.initialize_from_databases()
	var cmd_ch_battle := MapEventCommand.create_default(MapEventCommand.TYPE_CHANGE_BATTLE_BGM)
	cmd_ch_battle["audio_id"] = "bgm_boss"
	MapEventCommand.apply_state_command(cmd_ch_battle, session)
	_assert_eq_str(session.current_battle_bgm_id, "bgm_boss", "TYPE_CHANGE_BATTLE_BGM updates session")

	var cmd_ch_vme := MapEventCommand.create_default(MapEventCommand.TYPE_CHANGE_VICTORY_ME)
	cmd_ch_vme["audio_id"] = "me_fanfare"
	MapEventCommand.apply_state_command(cmd_ch_vme, session)
	_assert_eq_str(session.current_victory_me_id, "me_fanfare", "TYPE_CHANGE_VICTORY_ME updates session")

	var cmd_ch_vbgm := MapEventCommand.create_default(MapEventCommand.TYPE_CHANGE_VICTORY_BGM)
	cmd_ch_vbgm["audio_id"] = "bgm_victory"
	MapEventCommand.apply_state_command(cmd_ch_vbgm, session)
	_assert_eq_str(session.current_victory_bgm_id, "bgm_victory", "TYPE_CHANGE_VICTORY_BGM updates session")

	var cmd_battle := MapEventCommand.create_default(MapEventCommand.TYPE_BATTLE)
	_assert_true(cmd_battle.has("battle_bgm_id") and cmd_battle.has("victory_me_id") and cmd_battle.has("victory_bgm_id"), "TYPE_BATTLE has audio fields")
	var cmd_sr := MapEventCommand.create_default(MapEventCommand.TYPE_STAFF_ROLL)
	_assert_true(cmd_sr.has("bgm_id"), "TYPE_STAFF_ROLL has bgm_id field")

	var runner := MapEventRunner.new()
	root.add_child(runner)
	var resolved_default := runner._resolve_battle_audio_config(cmd_battle, session)
	_assert_eq_str(str(resolved_default["battle_bgm_id"]), "bgm_boss", "Battle default resolves current_battle_bgm_id")
	_assert_eq_str(str(resolved_default["victory_me_id"]), "me_fanfare", "Battle default resolves current_victory_me_id")
	_assert_eq_str(str(resolved_default["victory_bgm_id"]), "bgm_victory", "Battle default resolves current_victory_bgm_id")
	cmd_battle["battle_bgm_id"] = "bgm_override"
	var resolved_override := runner._resolve_battle_audio_config(cmd_battle, session)
	_assert_eq_str(str(resolved_override["battle_bgm_id"]), "bgm_override", "Battle command overrides battle_bgm_id")
	runner.free()

	# 9. スモークテスト: 主要シーンの実インスタンス化＆_ready()確認
	for scene_path: String in [
		"res://editor/scenes/database_editor_scene.tscn",
		"res://editor/scenes/map_editor_scene.tscn",
		"res://core/scenes/title/game_title_scene.tscn",
		"res://core/scenes/map/map_prototype_scene.tscn",
		"res://core/scenes/battle/battle_test_scene.tscn",
	]:
		var packed := ResourceLoader.load(scene_path) as PackedScene
		_assert_true(packed != null, "PackedScene loads cleanly: %s" % scene_path)
		if packed != null:
			var inst := packed.instantiate()
			_assert_true(inst != null, "Instantiated scene: %s" % scene_path)
			if inst != null:
				root.add_child(inst)
				await process_frame
				if scene_path.ends_with("database_editor_scene.tscn"):
					var tabs: TabContainer = inst.get_node_or_null("MarginContainer/RootVBox/MainTabs") as TabContainer
					var audio_tab_indices: Array[int] = []
					if tabs != null:
						for ti: int in range(tabs.get_tab_count()):
							var ttitle: String = tabs.get_tab_title(ti)
							if ttitle in ["BGM DB", "BGS DB", "ME DB", "SE DB"]:
								audio_tab_indices.append(ti)
					_assert_true(tabs != null and audio_tab_indices.size() == 4, "DatabaseEditor has BGM/BGS/ME/SE DB tabs (found=%d)" % audio_tab_indices.size())
					if tabs != null and audio_tab_indices.size() == 4:
						for audio_tab_idx: int in audio_tab_indices:
							tabs.current_tab = audio_tab_idx
							await process_frame
							var tab_ctrl: Node = tabs.get_tab_control(audio_tab_idx)
							var browse_btn: Button = null
							var test_play_btn: Button = null
							var test_stop_btn: Button = null
							var wide_path_edit: LineEdit = null
							for b_node in tab_ctrl.find_children("*", "Button", true, false):
								var btn := b_node as Button
								if btn == null:
									continue
								if btn.text == "参照...":
									browse_btn = btn
								elif btn.text == "▶ テスト再生":
									test_play_btn = btn
								elif btn.text == "■ 停止":
									test_stop_btn = btn
							if browse_btn == null:
								for add_n in tab_ctrl.find_children("*", "Button", true, false):
									var ab := add_n as Button
									if ab != null and ab.text.contains("追加"):
										ab.pressed.emit()
										await process_frame
										break
								for b_node in tab_ctrl.find_children("*", "Button", true, false):
									var btn := b_node as Button
									if btn == null:
										continue
									if btn.text == "参照...":
										browse_btn = btn
									elif btn.text == "▶ テスト再生":
										test_play_btn = btn
									elif btn.text == "■ 停止":
										test_stop_btn = btn
							if browse_btn != null and browse_btn.get_parent() is HBoxContainer:
								for sib in browse_btn.get_parent().get_children():
									if sib is LineEdit:
										wide_path_edit = sib as LineEdit
										break
							_assert_true(browse_btn != null and wide_path_edit != null and wide_path_edit.custom_minimum_size.x >= 360.0, "AudioDB tab %d has wide file path edit and browse button on same row" % audio_tab_idx)
							_assert_true(test_play_btn != null and test_stop_btn != null and browse_btn != null and test_play_btn.get_parent() == test_stop_btn.get_parent() and test_play_btn.get_parent() != browse_btn.get_parent(), "AudioDB tab %d places play/stop buttons on next row" % audio_tab_idx)
				elif scene_path.ends_with("map_editor_scene.tscn"):
					_assert_true(inst.get("_map_bgm_btn") != null and inst.get("_map_bgm_dialog") != null, "MapEditorScene initializes Map BGM UI")
				AudioManager.stop_all_audio()
				inst.free()
				await process_frame

	var cmd_editor := MapEventCommandEditor.new()
	root.add_child(cmd_editor)
	await process_frame
	var test_cmds := [
		MapEventCommand.create_default(MapEventCommand.TYPE_PLAY_BGM),
		MapEventCommand.create_default(MapEventCommand.TYPE_PLAY_BGS),
		MapEventCommand.create_default(MapEventCommand.TYPE_PLAY_ME),
		MapEventCommand.create_default(MapEventCommand.TYPE_PLAY_SE),
		MapEventCommand.create_default(MapEventCommand.TYPE_CHANGE_BATTLE_BGM),
		MapEventCommand.create_default(MapEventCommand.TYPE_CHANGE_VICTORY_ME),
		MapEventCommand.create_default(MapEventCommand.TYPE_CHANGE_VICTORY_BGM),
		MapEventCommand.create_default(MapEventCommand.TYPE_BATTLE),
		MapEventCommand.create_default(MapEventCommand.TYPE_STAFF_ROLL),
	]
	cmd_editor.open_for_command_list("オーディオコマンド検証", test_cmds, false)
	await process_frame
	_assert_true(cmd_editor.visible, "MapEventCommandEditor opened with audio commands")
	cmd_editor.hide()
	cmd_editor.free()
	AudioManager.stop_all_audio()

	# 10. マップBGM・セーブデータBGM保存/復元・実MIDI ME終了後のBGM復帰/遷移テスト
	var short_me_path := "user://_test_short_me.mid"
	_assert_true(_write_short_test_midi(short_me_path), "Generated synthetic short MIDI ME file")

	var m2_entry := AudioEntryData.new()
	m2_entry.audio_id = "m2"
	m2_entry.file_path = "res://resources/rtp/maoudamasii/audios/bgm/Field02.mid"
	m2_entry.volume = 85
	m2_entry.frequency = 100
	m2_entry.pitch_shift = 0
	test_bgm_db.entries.append(m2_entry)

	var short_me_entry := AudioEntryData.new()
	short_me_entry.audio_id = "short_me"
	short_me_entry.file_path = short_me_path
	short_me_entry.volume = 100
	short_me_entry.frequency = 100
	short_me_entry.pitch_shift = 0
	test_me_db.entries.append(short_me_entry)

	# マップごとのBGM設定 & MapData 保存/読込チェック
	var map_a := MapData.new()
	map_a.map_id = "test_map_a"
	map_a.bgm_id = "m1"
	var map_b := MapData.new()
	map_b.map_id = "test_map_b"
	map_b.bgm_id = "m2"
	var map_keep := MapData.new()
	map_keep.map_id = "test_map_keep"
	map_keep.bgm_id = ""
	var map_none := MapData.new()
	map_none.map_id = "test_map_none"
	map_none.bgm_id = AudioManager.NONE_AUDIO_ID

	var tmp_map_res_path := "user://_test_map_bgm.tres"
	ResourceSaver.save(map_a, tmp_map_res_path)
	var loaded_map_a := ResourceLoader.load(tmp_map_res_path, "", ResourceLoader.CACHE_MODE_IGNORE) as MapData
	_assert_true(loaded_map_a != null and loaded_map_a.bgm_id == "m1", "MapData saves and loads bgm_id cleanly")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_map_res_path))

	var map_proto_packed := ResourceLoader.load("res://core/scenes/map/map_prototype_scene.tscn") as PackedScene
	var map_proto := map_proto_packed.instantiate()
	root.add_child(map_proto)
	await process_frame
	map_proto._runtime_session.bgm_db = test_bgm_db

	map_proto._apply_map_bgm_on_enter(map_a)
	_assert_eq_str(AudioManager.get_current_bgm_id(), "m1", "Map entry plays configured map BGM (m1)")
	var stream_ref: AudioStream = audio_mgr._bgm_player.stream
	map_proto._refresh_after_state_change()
	map_proto._apply_map_bgm_on_enter(map_a)
	_assert_true(audio_mgr._bgm_player.stream == stream_ref and AudioManager.is_bgm_playing(), "Same-map redraw/re-enter does not restart BGM stream")

	map_proto._apply_map_bgm_on_enter(map_b)
	_assert_eq_str(AudioManager.get_current_bgm_id(), "m2", "Entering different map switches BGM to m2")

	map_proto._apply_map_bgm_on_enter(map_keep)
	_assert_eq_str(AudioManager.get_current_bgm_id(), "m2", "Empty map bgm_id keeps previous playing BGM")

	map_proto._apply_map_bgm_on_enter(map_none)
	_assert_true(not AudioManager.is_bgm_playing() and AudioManager.get_current_bgm_id() == "", "NONE_AUDIO_ID map bgm_id stops BGM")

	# セーブデータへの現在再生中BGM保存・復元
	map_proto._apply_map_bgm_on_enter(map_b)
	var save_res: Dictionary = map_proto._runtime_session.save_to_slot(999, {
		"map_id": map_b.map_id,
		"map_name": "SaveTest",
		"player_x": 1,
		"player_y": 1,
		"player_dir": 0,
		"player_charachip": "",
		"playing_bgm_id": AudioManager.get_current_bgm_id(),
		"playing_bgs_id": "",
	})
	_assert_true(bool(save_res.get("ok", false)), "Save slot 999 succeeds with playing_bgm_id")
	AudioManager.stop_all_audio()
	_assert_eq_str(AudioManager.get_current_bgm_id(), "", "BGM cleared before load test")
	var load_res: Dictionary = map_proto._runtime_session.load_from_slot(999)
	_assert_true(bool(load_res.get("ok", false)), "Load slot 999 succeeds")
	var loaded_ctx: Dictionary = load_res.get("map_context", {})
	_assert_eq_str(str(loaded_ctx.get("playing_bgm_id", "")), "m2", "Loaded map_context contains playing_bgm_id=m2")
	map_proto._on_save_loaded(loaded_ctx)
	_assert_eq_str(AudioManager.get_current_bgm_id(), "m2", "Restoring save restores playing_bgm_id=m2")
	_assert_true(AudioManager.is_bgm_playing(), "Restoring save resumes BGM playback")
	DirAccess.remove_absolute(map_proto._runtime_session.get_save_slot_path(999))
	AudioManager.stop_all_audio()
	map_proto.free()
	await process_frame

	# 実 MIDI BGM スナップショット -> restore_bgm_state (position > 0) デッドロック回避検証
	_assert_true(AudioManager.play_bgm("m1", true, test_bgm_db), "Start MIDI BGM for capture/restore test")
	audio_mgr._bgm_player.seek(0.25)
	await create_timer(0.25).timeout
	var snap := AudioManager.capture_bgm_state()
	_assert_true(bool(snap.get("playing", false)) and float(snap.get("position", 0.0)) > 0.0, "Captured BGM snapshot has position > 0")
	AudioManager.stop_bgm()
	AudioManager.restore_bgm_state(snap)
	_assert_true(AudioManager.is_bgm_playing() and AudioManager.get_current_bgm_id() == "m1", "restore_bgm_state(position>0) resumes MIDI BGM without deadlock")

	# 実 MIDI ME 終了 -> 一時停止中BGMフェード復帰
	var me_done_ok := await AudioManager.play_me_and_wait("short_me", true, test_me_db)
	_assert_true(me_done_ok, "Real MIDI ME completes and fires finished signal")
	_assert_true(not AudioManager.is_me_playing(), "ME player stopped after completion")
	_assert_true(AudioManager.is_bgm_playing() and AudioManager.get_current_bgm_id() == "m1", "Paused BGM automatically resumes after real MIDI ME ends")
	AudioManager.stop_all_audio()

	# Victory ME 終了 -> Victory BGM 遷移
	var bt_packed := ResourceLoader.load("res://core/scenes/battle/battle_test_scene.tscn") as PackedScene
	var bt_inst := bt_packed.instantiate()
	root.add_child(bt_inst)
	await process_frame
	var bt_session := MapRuntimeSession.new()
	bt_session.bgm_db = test_bgm_db
	bt_session.me_db = test_me_db
	bt_inst._event_session = bt_session
	bt_inst._battle_audio_config = {
		"battle_bgm_id": "m1",
		"victory_me_id": "short_me",
		"victory_bgm_id": "m2",
	}
	bt_inst._battle_audio_seq_id += 1
	await bt_inst._play_victory_audio_sequence(bt_inst._battle_audio_seq_id)
	_assert_eq_str(AudioManager.get_current_bgm_id(), "m2", "Victory BGM plays after real MIDI Victory ME completes")
	_assert_true(AudioManager.is_bgm_playing(), "Victory BGM is actively playing")
	AudioManager.stop_all_audio()
	bt_inst.free()
	await process_frame

	# Game Over ME 終了 -> Game Over BGM 遷移
	var go_runner := MapEventRunner.new()
	root.add_child(go_runner)
	var go_session := MapRuntimeSession.new()
	var go_sys := GameSystemDatabase.new()
	go_sys.gameover_me_id = "short_me"
	go_sys.gameover_bgm_id = "m2"
	go_session.system_db = go_sys
	go_session.bgm_db = test_bgm_db
	go_session.me_db = test_me_db
	go_runner._active_session = go_session
	go_runner._waiting_gameover = true
	go_runner._gameover_audio_seq_id += 1
	await go_runner._start_gameover_audio_sequence(go_runner._gameover_audio_seq_id)
	_assert_eq_str(AudioManager.get_current_bgm_id(), "m2", "Game Over BGM plays after real MIDI Game Over ME completes")
	_assert_true(AudioManager.is_bgm_playing(), "Game Over BGM is actively playing")
	go_runner._waiting_gameover = false
	go_runner.queue_free()
	AudioManager.stop_all_audio()
	await process_frame
	await process_frame

	DirAccess.remove_absolute(ProjectSettings.globalize_path(short_me_path))

	var final_mgr := AudioManager.ensure_instance()
	if is_instance_valid(final_mgr):
		final_mgr.free()
	await process_frame
