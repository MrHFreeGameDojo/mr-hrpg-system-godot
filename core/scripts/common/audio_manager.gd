extends Node
class_name AudioManager

## ゲーム全体の BGM / BGS / ME / SE の再生・ループ・ME一時停止＆BGMフェードイン復帰を一元管理するシングルトンノード。
## `class_name AudioManager` の static API を通じて、通常ゲーム実行およびヘッドレス SceneTree テストの双方から同一経路で利用できる。

signal me_finished(audio_id: String)
signal se_played(audio_id: String)
signal me_played(audio_id: String)

const NONE_AUDIO_ID := "__none__"
const SE_POOL_SIZE := 8
const ME_RESUME_FADE_SECONDS := 0.85

const SYSTEM_SE_KIND_CURSOR := "cursor"
const SYSTEM_SE_KIND_OK := "ok"
const SYSTEM_SE_KIND_CANCEL := "cancel"
const SYSTEM_SE_KIND_BUZZER := "buzzer"
const SYSTEM_SE_KIND_SAVE := "save"
const SYSTEM_SE_KIND_LOAD := "load"
const SYSTEM_SE_KIND_SAVE_DELETE := "save_delete"
const SYSTEM_SE_KIND_EQUIP := "equip"
const SYSTEM_SE_KIND_SHOP := "shop"
const SYSTEM_SE_CURSOR_COOLDOWN_MS := 55
const SYSTEM_SE_ACTION_COOLDOWN_MS := 35

static var _instance: AudioManager = null
var _queued_tree_attach: bool = false

var _bgm_player: AudioStreamPlayer = null
var _bgs_player: AudioStreamPlayer = null
var _me_player: AudioStreamPlayer = null
var _se_players: Array[AudioStreamPlayer] = []
var _se_rr_index: int = 0

var _current_bgm_id: String = ""
var _current_bgm_entry: AudioEntryData = null
var _current_bgs_id: String = ""
var _current_me_id: String = ""
var _bgm_target_linear: float = 1.0
var _bgm_target_db: float = 0.0
var _bgs_target_linear: float = 1.0
var _me_target_linear: float = 1.0
var _bgm_master_volume: int = 100
var _bgs_master_volume: int = 100
var _me_master_volume: int = 100
var _se_master_volume: int = 100
var _bgm_paused_by_me: bool = false
var _bgm_fade_tween: Tween = null
var _bgs_fade_tween: Tween = null
var _saved_bgm_state: Dictionary = {}
var _me_generation: int = 0

var _cached_dbs: Dictionary = {} # category -> AudioDatabase
var _cached_system_db: GameSystemDatabase = null
var _system_db_loaded: bool = false
var _last_system_se_frame: int = -1
var _last_system_se_kind: String = ""
var _last_system_se_msec_by_kind: Dictionary = {}
var _last_action_se_msec: int = -1000


func _init() -> void:
	name = "AudioManager"
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_players_initialized()


func _ready() -> void:
	_instance = self
	_ensure_players_initialized()


func _exit_tree() -> void:
	_stop_bgm_impl()
	_stop_bgs_impl()
	_stop_me_impl(false)
	_stop_all_se_impl()
	if _instance == self:
		_instance = null


func _ensure_players_initialized() -> void:
	if _bgm_player != null:
		return
	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.name = "BGMPlayer"
	add_child(_bgm_player)

	_bgs_player = AudioStreamPlayer.new()
	_bgs_player.name = "BGSPlayer"
	add_child(_bgs_player)

	_me_player = AudioStreamPlayer.new()
	_me_player.name = "MEPlayer"
	_me_player.finished.connect(_on_me_finished)
	add_child(_me_player)

	for i in range(SE_POOL_SIZE):
		var se := AudioStreamPlayer.new()
		se.name = "SEPlayer%d" % i
		add_child(se)
		_se_players.append(se)


static func _attach_instance_to_root(inst: AudioManager, tree: SceneTree) -> void:
	if inst == null or not is_instance_valid(inst) or inst.is_inside_tree():
		return
	if tree == null or tree.root == null:
		return
	if tree.root.is_node_ready():
		inst._queued_tree_attach = false
		tree.root.add_child(inst)
	elif not inst._queued_tree_attach:
		inst._queued_tree_attach = true
		tree.root.add_child.call_deferred(inst)


static func ensure_instance() -> AudioManager:
	var tree := Engine.get_main_loop() as SceneTree
	if _instance != null and is_instance_valid(_instance):
		_instance._ensure_players_initialized()
		_attach_instance_to_root(_instance, tree)
		return _instance

	if tree != null and tree.root != null:
		var existing := tree.root.get_node_or_null("AudioManager") as AudioManager
		if existing != null:
			_instance = existing
			_instance._ensure_players_initialized()
			return _instance

	var inst := AudioManager.new()
	_instance = inst
	_attach_instance_to_root(inst, tree)
	return inst


static func invalidate_database_caches() -> void:
	var inst := ensure_instance()
	inst._cached_dbs.clear()
	inst._cached_system_db = null
	inst._system_db_loaded = false


func _get_database(category: String, db_override: AudioDatabase = null) -> AudioDatabase:
	if db_override != null:
		return db_override
	if not _cached_dbs.has(category) or _cached_dbs[category] == null:
		_cached_dbs[category] = DatabaseStorage.load_audio_database(category)
	return _cached_dbs[category] as AudioDatabase


func _find_entry(category: String, audio_id: String, db_override: AudioDatabase = null) -> AudioEntryData:
	var aid := audio_id.strip_edges()
	if aid.is_empty() or aid == NONE_AUDIO_ID:
		return null
	var db := _get_database(category, db_override)
	if db == null:
		return null
	return db.get_entry_by_id(aid)


static func volume_to_linear(volume: int) -> float:
	return clampf(float(volume) / 100.0, 0.0, 1.0)


static func volume_to_db(volume: int) -> float:
	var lin := volume_to_linear(volume)
	if lin <= 0.0001:
		return -80.0
	return linear_to_db(lin)


static func _linear_to_safe_db(lin: float) -> float:
	if lin <= 0.0001:
		return -80.0
	return linear_to_db(lin)


func _get_effective_bgm_linear() -> float:
	return _bgm_target_linear * volume_to_linear(_bgm_master_volume)


func _get_effective_bgs_linear() -> float:
	return _bgs_target_linear * volume_to_linear(_bgs_master_volume)


func _get_effective_me_linear() -> float:
	return _me_target_linear * volume_to_linear(_me_master_volume)


static func set_category_volume(category: String, percent: int) -> void:
	ensure_instance()._set_category_volume_impl(category, percent)


static func get_category_volume(category: String) -> int:
	return ensure_instance()._get_category_volume_impl(category)


static func set_bgm_volume(percent: int) -> void:
	set_category_volume(DatabaseStorage.AUDIO_CATEGORY_BGM, percent)


static func set_bgs_volume(percent: int) -> void:
	set_category_volume(DatabaseStorage.AUDIO_CATEGORY_BGS, percent)


static func set_me_volume(percent: int) -> void:
	set_category_volume(DatabaseStorage.AUDIO_CATEGORY_ME, percent)


static func set_se_volume(percent: int) -> void:
	set_category_volume(DatabaseStorage.AUDIO_CATEGORY_SE, percent)


static func get_bgm_volume() -> int:
	return get_category_volume(DatabaseStorage.AUDIO_CATEGORY_BGM)


static func get_bgs_volume() -> int:
	return get_category_volume(DatabaseStorage.AUDIO_CATEGORY_BGS)


static func get_me_volume() -> int:
	return get_category_volume(DatabaseStorage.AUDIO_CATEGORY_ME)


static func get_se_volume() -> int:
	return get_category_volume(DatabaseStorage.AUDIO_CATEGORY_SE)


func _set_category_volume_impl(category: String, percent: int) -> void:
	var clamped := clampi(percent, 0, 100)
	match category:
		DatabaseStorage.AUDIO_CATEGORY_BGM:
			_bgm_master_volume = clamped
			_bgm_target_db = _linear_to_safe_db(_get_effective_bgm_linear())
			if _bgm_player != null and _bgm_player.playing and not _bgm_paused_by_me and _bgm_fade_tween == null:
				_bgm_player.volume_db = _bgm_target_db
		DatabaseStorage.AUDIO_CATEGORY_BGS:
			_bgs_master_volume = clamped
			if _bgs_player != null and _bgs_player.playing:
				_bgs_player.volume_db = _linear_to_safe_db(_get_effective_bgs_linear())
		DatabaseStorage.AUDIO_CATEGORY_ME:
			_me_master_volume = clamped
			if _me_player != null and _me_player.playing:
				_me_player.volume_db = _linear_to_safe_db(_get_effective_me_linear())
		DatabaseStorage.AUDIO_CATEGORY_SE:
			_se_master_volume = clamped


func _get_category_volume_impl(category: String) -> int:
	match category:
		DatabaseStorage.AUDIO_CATEGORY_BGM:
			return _bgm_master_volume
		DatabaseStorage.AUDIO_CATEGORY_BGS:
			return _bgs_master_volume
		DatabaseStorage.AUDIO_CATEGORY_ME:
			return _me_master_volume
		DatabaseStorage.AUDIO_CATEGORY_SE:
			return _se_master_volume
	return 100


static func build_stream_and_params(entry: AudioEntryData, category: String) -> Dictionary:
	if entry == null:
		return {}
	var raw_path := entry.file_path.strip_edges()
	if raw_path.is_empty():
		return {}
	var resolved_path := DatabaseStorage.resolve_audio_file_path(raw_path)
	if not DatabaseStorage.is_supported_audio_file(resolved_path, category):
		return {}

	var is_bgm_or_bgs := (category == DatabaseStorage.AUDIO_CATEGORY_BGM or category == DatabaseStorage.AUDIO_CATEGORY_BGS)
	var is_bgm_or_me := (category == DatabaseStorage.AUDIO_CATEGORY_BGM or category == DatabaseStorage.AUDIO_CATEGORY_ME)
	var lower := resolved_path.to_lower()

	var stream: AudioStream = null
	var pitch_scale := 1.0
	var is_midi := false

	if lower.ends_with(".mid"):
		if not is_bgm_or_me:
			return {}
		var midi_stream := AudioStreamMidi.new()
		var sf2_path := DatabaseStorage.resolve_soundfont_path()
		if not midi_stream.load_midi_and_soundfont(resolved_path, sf2_path):
			return {}
		midi_stream.loop_enabled = is_bgm_or_bgs
		# .mid 形式では周波数を再生速度倍率として扱い、音程を変えない
		midi_stream.speed_scale = clampf(float(entry.frequency) / 100.0, 0.1, 2.0)
		# .mid 形式のみ音程（半音単位移調）を適用する
		midi_stream.transpose_semitones = clampi(int(entry.pitch_shift), -24, 24)
		stream = midi_stream
		pitch_scale = 1.0
		is_midi = true
	elif lower.ends_with(".ogg"):
		stream = _load_ogg_with_fallback(resolved_path, is_bgm_or_bgs)
		if stream == null:
			return {}
		# .ogg 形式では周波数を再生速度と音程を連動させて変える
		pitch_scale = clampf(float(entry.frequency) / 100.0, 0.1, 2.0)
	else:
		return {}

	return {
		"stream": stream,
		"volume_linear": volume_to_linear(entry.volume),
		"volume_db": volume_to_db(entry.volume),
		"pitch_scale": pitch_scale,
		"is_midi": is_midi,
	}


static func _load_ogg_with_fallback(resolved_path: String, loop_enabled: bool) -> AudioStream:
	if FileAccess.file_exists(resolved_path):
		var st := OggLoopHelper.load_ogg_stream(resolved_path, loop_enabled)
		if st != null:
			return st
	if ResourceLoader.exists(resolved_path):
		var loaded := ResourceLoader.load(resolved_path) as AudioStreamOggVorbis
		if loaded != null:
			var dup := loaded.duplicate() as AudioStreamOggVorbis
			if dup != null:
				dup.loop = loop_enabled
				if loop_enabled:
					var tags := dup.tags
					var ls := int(tags.get("LOOPSTART", tags.get("loopstart", -1)))
					var seq := dup.packet_sequence
					var sr := seq.sampling_rate if seq != null and seq.sampling_rate > 0.0 else 44100.0
					if ls > 0:
						dup.loop_offset = float(ls) / sr
					else:
						dup.loop_offset = 0.0
				return dup
	return null


func _cancel_bgm_fade() -> void:
	if _bgm_fade_tween != null and is_instance_valid(_bgm_fade_tween):
		_bgm_fade_tween.kill()
	_bgm_fade_tween = null


func _cancel_bgs_fade() -> void:
	if _bgs_fade_tween != null and is_instance_valid(_bgs_fade_tween):
		_bgs_fade_tween.kill()
	_bgs_fade_tween = null


static func _should_skip_ogg_playback_on_dummy(stream: AudioStream) -> bool:
	# Godot 4.7.2 の Dummy オーディオドライバー（--headless）で AudioStreamOggVorbis を再生すると
	# stop() / stream = null 後も内部の OggPlayback 4件が ObjectDB リークするため再生のみ抑止する。
	if stream == null or AudioServer.get_driver_name() != "Dummy":
		return false
	return (stream is AudioStreamOggVorbis) or (stream is AudioStreamOggLoopWrapper)


# ============================================================================
# BGM 制御
# ============================================================================

static func play_bgm(audio_id: String, force_restart: bool = true, db_override: AudioDatabase = null) -> bool:
	return ensure_instance()._play_bgm_impl(audio_id, force_restart, db_override)


func _play_bgm_impl(audio_id: String, force_restart: bool, db_override: AudioDatabase) -> bool:
	var aid := audio_id.strip_edges()
	if aid.is_empty() or aid == NONE_AUDIO_ID:
		_stop_bgm_impl()
		return false

	var entry := _find_entry(DatabaseStorage.AUDIO_CATEGORY_BGM, aid, db_override)
	if entry == null:
		_stop_bgm_impl()
		return false

	if not force_restart and not _bgm_paused_by_me and _current_bgm_id == aid and _bgm_player != null and _bgm_player.playing:
		return true

	var ok := _play_bgm_entry_impl(entry, 0.0)
	if ok:
		_current_bgm_id = aid
	return ok


static func play_bgm_entry(entry: AudioEntryData, from_position: float = 0.0) -> bool:
	return ensure_instance()._play_bgm_entry_impl(entry, from_position)


func _play_bgm_entry_impl(entry: AudioEntryData, from_position: float = 0.0) -> bool:
	if entry == null:
		_stop_bgm_impl()
		return false

	var built := build_stream_and_params(entry, DatabaseStorage.AUDIO_CATEGORY_BGM)
	if built.is_empty():
		_stop_bgm_impl()
		return false

	# ME 再生中の割り込みや最初から再生し直す場合はフェード無しで即時再生する
	_cancel_bgm_fade()
	_bgm_paused_by_me = false
	_current_bgm_id = entry.audio_id
	_current_bgm_entry = entry
	_bgm_target_linear = float(built["volume_linear"])
	_bgm_target_db = _linear_to_safe_db(_get_effective_bgm_linear())

	_bgm_player.stop()
	_bgm_player.stream_paused = false
	var bgm_stream: AudioStream = built["stream"] as AudioStream
	if _should_skip_ogg_playback_on_dummy(bgm_stream):
		_bgm_player.stream = null
		return true
	_bgm_player.stream = bgm_stream
	_bgm_player.pitch_scale = float(built["pitch_scale"])
	_bgm_player.volume_db = _bgm_target_db
	_bgm_player.play(maxf(0.0, from_position))
	return true


static func stop_bgm() -> void:
	ensure_instance()._stop_bgm_impl()


func _stop_bgm_impl() -> void:
	_cancel_bgm_fade()
	_bgm_paused_by_me = false
	_current_bgm_id = ""
	_current_bgm_entry = null
	if _bgm_player != null:
		_bgm_player.stop()
		_bgm_player.stream_paused = false
		_bgm_player.stream = null


static func is_bgm_playing() -> bool:
	var inst := ensure_instance()
	return inst._bgm_player != null and inst._bgm_player.playing and not inst._bgm_paused_by_me


static func get_current_bgm_id() -> String:
	return ensure_instance()._current_bgm_id


static func capture_bgm_state() -> Dictionary:
	return ensure_instance()._capture_bgm_state_impl()


func _capture_bgm_state_impl() -> Dictionary:
	var pos := 0.0
	var active := false
	if _bgm_player != null and (_bgm_player.playing or _bgm_paused_by_me) and not _current_bgm_id.is_empty():
		active = true
		pos = _bgm_player.get_playback_position()
	return {
		"audio_id": _current_bgm_id,
		"playing": active,
		"position": pos,
		"entry": _current_bgm_entry,
	}


static func restore_bgm_state(snapshot: Dictionary, db_override: AudioDatabase = null) -> void:
	ensure_instance()._restore_bgm_state_impl(snapshot, db_override)


func _restore_bgm_state_impl(snapshot: Dictionary, db_override: AudioDatabase = null) -> void:
	if snapshot.is_empty() or not bool(snapshot.get("playing", false)):
		_stop_bgm_impl()
		return
	var aid := str(snapshot.get("audio_id", "")).strip_edges()
	if aid.is_empty() or aid == NONE_AUDIO_ID:
		_stop_bgm_impl()
		return
	var entry := _find_entry(DatabaseStorage.AUDIO_CATEGORY_BGM, aid, db_override)
	if entry == null:
		entry = snapshot.get("entry") as AudioEntryData
	if entry == null:
		_stop_bgm_impl()
		return
	var pos := maxf(0.0, float(snapshot.get("position", 0.0)))
	_play_bgm_entry_impl(entry, pos)


## BGMを現在の再生位置・エントリごと一時保存する（イベントコマンド「BGMの保存」）
static func save_bgm() -> void:
	ensure_instance()._saved_bgm_state = capture_bgm_state()


## 保存済みのBGM状態を返す（テスト・確認用）
static func get_saved_bgm_state() -> Dictionary:
	return ensure_instance()._saved_bgm_state.duplicate()


## 保存済みのBGMを再開する（イベントコマンド「BGMの再開」）
static func replay_bgm(db_override: AudioDatabase = null) -> void:
	var inst := ensure_instance()
	if inst._saved_bgm_state.is_empty():
		return
	inst._restore_bgm_state_impl(inst._saved_bgm_state, db_override)


## 再生中のBGMを指定秒数かけてフェードアウトし、完了後に停止する
static func fadeout_bgm(duration_sec: float = 1.0) -> void:
	ensure_instance()._fadeout_bgm_impl(duration_sec)


func _fadeout_bgm_impl(duration_sec: float) -> void:
	_ensure_players_initialized()
	_cancel_bgm_fade()
	var dur := maxf(0.0, duration_sec)
	if dur <= 0.001 or _bgm_player == null or not _bgm_player.playing or not is_inside_tree():
		_stop_bgm_impl()
		return
	var tw := create_tween()
	_bgm_fade_tween = tw
	tw.tween_property(_bgm_player, "volume_db", -80.0, dur)
	tw.tween_callback(func() -> void:
		if _bgm_fade_tween == tw:
			_bgm_fade_tween = null
		_stop_bgm_impl()
	)


# ============================================================================
# BGS 制御
# ============================================================================

static func play_bgs(audio_id: String, force_restart: bool = false, db_override: AudioDatabase = null) -> bool:
	return ensure_instance()._play_bgs_impl(audio_id, force_restart, db_override)


func _play_bgs_impl(audio_id: String, force_restart: bool, db_override: AudioDatabase) -> bool:
	var aid := audio_id.strip_edges()
	if aid.is_empty() or aid == NONE_AUDIO_ID:
		_stop_bgs_impl()
		return false

	var entry := _find_entry(DatabaseStorage.AUDIO_CATEGORY_BGS, aid, db_override)
	if entry == null:
		_stop_bgs_impl()
		return false

	if not force_restart and _current_bgs_id == aid and _bgs_player != null and _bgs_player.playing:
		return true

	var ok := _play_bgs_entry_impl(entry)
	if ok:
		_current_bgs_id = aid
	return ok


static func play_bgs_entry(entry: AudioEntryData) -> bool:
	return ensure_instance()._play_bgs_entry_impl(entry)


func _play_bgs_entry_impl(entry: AudioEntryData) -> bool:
	if entry == null:
		_stop_bgs_impl()
		return false
	var built := build_stream_and_params(entry, DatabaseStorage.AUDIO_CATEGORY_BGS)
	if built.is_empty():
		_stop_bgs_impl()
		return false

	_cancel_bgs_fade()
	_current_bgs_id = entry.audio_id
	_bgs_target_linear = float(built["volume_linear"])
	_bgs_player.stop()
	var bgs_stream: AudioStream = built["stream"] as AudioStream
	if _should_skip_ogg_playback_on_dummy(bgs_stream):
		_bgs_player.stream = null
		return true
	_bgs_player.stream = bgs_stream
	_bgs_player.pitch_scale = float(built["pitch_scale"])
	_bgs_player.volume_db = _linear_to_safe_db(_get_effective_bgs_linear())
	_bgs_player.play()
	return true


static func stop_bgs() -> void:
	ensure_instance()._stop_bgs_impl()


func _stop_bgs_impl() -> void:
	_cancel_bgs_fade()
	_current_bgs_id = ""
	if _bgs_player != null:
		_bgs_player.stop()
		_bgs_player.stream = null


## 再生中のBGSを指定秒数かけてフェードアウトし、完了後に停止する
static func fadeout_bgs(duration_sec: float = 1.0) -> void:
	ensure_instance()._fadeout_bgs_impl(duration_sec)


func _fadeout_bgs_impl(duration_sec: float) -> void:
	_ensure_players_initialized()
	_cancel_bgs_fade()
	var dur := maxf(0.0, duration_sec)
	if dur <= 0.001 or _bgs_player == null or not _bgs_player.playing or not is_inside_tree():
		_stop_bgs_impl()
		return
	var tw := create_tween()
	_bgs_fade_tween = tw
	tw.tween_property(_bgs_player, "volume_db", -80.0, dur)
	tw.tween_callback(func() -> void:
		if _bgs_fade_tween == tw:
			_bgs_fade_tween = null
		_stop_bgs_impl()
	)


static func get_current_bgs_id() -> String:
	return ensure_instance()._current_bgs_id


# ============================================================================
# ME 制御（再生中はBGMを一時停止し、終了後にフェードイン復帰）
# ============================================================================

static func play_me(audio_id: String, db_override: AudioDatabase = null) -> bool:
	return ensure_instance()._play_me_impl(audio_id, db_override)


func _play_me_impl(audio_id: String, db_override: AudioDatabase) -> bool:
	var aid := audio_id.strip_edges()
	if aid.is_empty() or aid == NONE_AUDIO_ID:
		return false

	var entry := _find_entry(DatabaseStorage.AUDIO_CATEGORY_ME, aid, db_override)
	if entry == null:
		return false

	return _play_me_entry_impl(entry, true)


static func play_me_entry(entry: AudioEntryData, pause_bgm: bool = true) -> bool:
	return ensure_instance()._play_me_entry_impl(entry, pause_bgm)


func _play_me_entry_impl(entry: AudioEntryData, pause_bgm: bool = true) -> bool:
	if entry == null:
		return false
	var built := build_stream_and_params(entry, DatabaseStorage.AUDIO_CATEGORY_ME)
	if built.is_empty():
		return false

	var prev_me := _current_me_id
	_me_generation += 1
	_current_me_id = entry.audio_id

	if pause_bgm and _bgm_player != null and (_bgm_player.playing or _bgm_paused_by_me):
		_cancel_bgm_fade()
		_bgm_player.stream_paused = true
		_bgm_paused_by_me = true

	_me_target_linear = float(built["volume_linear"])
	_me_player.stop()
	_me_player.stream = built["stream"] as AudioStream
	_me_player.pitch_scale = float(built["pitch_scale"])
	_me_player.volume_db = _linear_to_safe_db(_get_effective_me_linear())
	_me_player.play()
	me_played.emit(entry.audio_id)
	if not prev_me.is_empty():
		me_finished.emit(prev_me)
	return true


static func stop_me(resume_paused_bgm: bool = false) -> void:
	ensure_instance()._stop_me_impl(resume_paused_bgm)


func _stop_me_impl(resume_paused_bgm: bool) -> void:
	_me_generation += 1
	var prev_me := _current_me_id
	_current_me_id = ""
	if _me_player != null and _me_player.playing:
		_me_player.stop()
	if _me_player != null:
		_me_player.stream = null
	if resume_paused_bgm and _bgm_paused_by_me:
		_resume_paused_bgm_with_fade()
	if not prev_me.is_empty():
		me_finished.emit(prev_me)


static func is_me_playing() -> bool:
	var inst := ensure_instance()
	return inst._me_player != null and inst._me_player.playing


## ME を再生し、鳴り止むまで待機する（無効・停止時は即座に返る）。戻り値は最後まで再生完了したか。
static func play_me_and_wait(audio_id: String, pause_bgm: bool = true, db_override: AudioDatabase = null) -> bool:
	return await ensure_instance()._play_me_and_wait_impl(audio_id, pause_bgm, db_override)


func _play_me_and_wait_impl(audio_id: String, pause_bgm: bool, db_override: AudioDatabase) -> bool:
	var aid := audio_id.strip_edges()
	if aid.is_empty() or aid == NONE_AUDIO_ID:
		return false
	var entry := _find_entry(DatabaseStorage.AUDIO_CATEGORY_ME, aid, db_override)
	if entry == null:
		return false
	if not _play_me_entry_impl(entry, pause_bgm):
		return false

	var my_gen := _me_generation
	while not _current_me_id.is_empty():
		await me_finished
		if my_gen != _me_generation:
			return false
	return my_gen == _me_generation


func _on_me_finished() -> void:
	var finished_id := _current_me_id
	_current_me_id = ""
	if _bgm_paused_by_me:
		_resume_paused_bgm_with_fade()
	me_finished.emit(finished_id)


func _resume_paused_bgm_with_fade() -> void:
	_bgm_paused_by_me = false
	if _bgm_player == null or _bgm_player.stream == null:
		return
	_cancel_bgm_fade()
	_bgm_player.volume_db = -80.0
	_bgm_player.stream_paused = false

	var target_lin := _get_effective_bgm_linear()
	_bgm_target_db = _linear_to_safe_db(target_lin)
	if target_lin <= 0.0001:
		_bgm_player.volume_db = -80.0
		return

	_bgm_fade_tween = create_tween()
	_bgm_fade_tween.tween_method(func(progress: float) -> void:
		if _bgm_player == null:
			return
		var cur_lin := _get_effective_bgm_linear() * clampf(progress, 0.0, 1.0)
		_bgm_player.volume_db = _linear_to_safe_db(cur_lin)
	, 0.0, 1.0, ME_RESUME_FADE_SECONDS)
	_bgm_fade_tween.finished.connect(func() -> void:
		if _bgm_player != null:
			_bgm_target_db = _linear_to_safe_db(_get_effective_bgm_linear())
			_bgm_player.volume_db = _bgm_target_db
		_bgm_fade_tween = null
	)


# ============================================================================
# SE 制御（BGM・ME・BGS と並行再生、ループなし）
# ============================================================================

static func play_se(audio_id: String, db_override: AudioDatabase = null) -> bool:
	return ensure_instance()._play_se_impl(audio_id, db_override)


func _play_se_impl(audio_id: String, db_override: AudioDatabase) -> bool:
	var aid := audio_id.strip_edges()
	if aid.is_empty() or aid == NONE_AUDIO_ID:
		return false
	var entry := _find_entry(DatabaseStorage.AUDIO_CATEGORY_SE, aid, db_override)
	if entry == null:
		return false
	return _play_se_entry_impl(entry)


static func play_se_entry(entry: AudioEntryData) -> bool:
	return ensure_instance()._play_se_entry_impl(entry)


func _play_se_entry_impl(entry: AudioEntryData) -> bool:
	if entry == null:
		return false
	var built := build_stream_and_params(entry, DatabaseStorage.AUDIO_CATEGORY_SE)
	if built.is_empty():
		return false

	var se_stream: AudioStream = built["stream"] as AudioStream
	if _should_skip_ogg_playback_on_dummy(se_stream):
		se_played.emit(entry.audio_id)
		return true
	var player := _acquire_se_player()
	if player == null or not player.is_inside_tree():
		return false
	var se_lin := float(built["volume_linear"]) * volume_to_linear(_se_master_volume)
	player.stop()
	player.stream = se_stream
	player.pitch_scale = float(built["pitch_scale"])
	player.volume_db = _linear_to_safe_db(se_lin)
	player.play()
	se_played.emit(entry.audio_id)
	return true


static func stop_all_se() -> void:
	ensure_instance()._stop_all_se_impl()


func _stop_all_se_impl() -> void:
	for se: AudioStreamPlayer in _se_players:
		if se != null:
			se.stop()
			se.stream = null


static func stop_all_audio() -> void:
	var inst := ensure_instance()
	inst._stop_bgm_impl()
	inst._stop_bgs_impl()
	inst._stop_me_impl(false)
	inst._stop_all_se_impl()


func _acquire_se_player() -> AudioStreamPlayer:
	for se: AudioStreamPlayer in _se_players:
		if se != null and not se.playing:
			return se
	if _se_players.is_empty():
		return null
	var chosen := _se_players[_se_rr_index % _se_players.size()]
	_se_rr_index = (_se_rr_index + 1) % _se_players.size()
	return chosen


# ============================================================================
# システムSE 制御（カーソル移動 / 決定 / キャンセル / ブザー）
# ============================================================================

func _get_system_database(sys_db_override: GameSystemDatabase = null) -> GameSystemDatabase:
	if sys_db_override != null:
		return sys_db_override
	if not _system_db_loaded:
		_system_db_loaded = true
		_cached_system_db = DatabaseStorage.load_database(DatabaseStorage.SYSTEM_DB_FILE) as GameSystemDatabase
	return _cached_system_db


static func get_system_se_id(kind: String, sys_db_override: GameSystemDatabase = null) -> String:
	var sys_db := ensure_instance()._get_system_database(sys_db_override)
	if sys_db == null:
		return ""
	match kind:
		SYSTEM_SE_KIND_CURSOR:
			return str(sys_db.get(&"cursor_se_id")).strip_edges()
		SYSTEM_SE_KIND_OK:
			return str(sys_db.get(&"ok_se_id")).strip_edges()
		SYSTEM_SE_KIND_CANCEL:
			return str(sys_db.get(&"cancel_se_id")).strip_edges()
		SYSTEM_SE_KIND_BUZZER:
			return str(sys_db.get(&"buzzer_se_id")).strip_edges()
		SYSTEM_SE_KIND_SAVE:
			return str(sys_db.get(&"save_se_id")).strip_edges()
		SYSTEM_SE_KIND_LOAD:
			return str(sys_db.get(&"load_se_id")).strip_edges()
		SYSTEM_SE_KIND_SAVE_DELETE:
			return str(sys_db.get(&"save_delete_se_id")).strip_edges()
		SYSTEM_SE_KIND_EQUIP:
			return str(sys_db.get(&"equip_se_id")).strip_edges()
		SYSTEM_SE_KIND_SHOP:
			var shop_val: Variant = sys_db.get(&"shop_se_id")
			return str(shop_val).strip_edges() if shop_val != null else ""
	return ""


static func play_system_cursor(sys_db_override: GameSystemDatabase = null, se_db_override: AudioDatabase = null) -> bool:
	return ensure_instance()._play_system_se_impl(SYSTEM_SE_KIND_CURSOR, sys_db_override, se_db_override)


static func play_system_ok(sys_db_override: GameSystemDatabase = null, se_db_override: AudioDatabase = null) -> bool:
	return ensure_instance()._play_system_se_impl(SYSTEM_SE_KIND_OK, sys_db_override, se_db_override)


static func play_system_cancel(sys_db_override: GameSystemDatabase = null, se_db_override: AudioDatabase = null) -> bool:
	return ensure_instance()._play_system_se_impl(SYSTEM_SE_KIND_CANCEL, sys_db_override, se_db_override)


static func play_system_buzzer(sys_db_override: GameSystemDatabase = null, se_db_override: AudioDatabase = null) -> bool:
	return ensure_instance()._play_system_se_impl(SYSTEM_SE_KIND_BUZZER, sys_db_override, se_db_override)


static func play_system_save(sys_db_override: GameSystemDatabase = null, se_db_override: AudioDatabase = null) -> bool:
	return ensure_instance()._play_system_se_impl(SYSTEM_SE_KIND_SAVE, sys_db_override, se_db_override)


static func play_system_load(sys_db_override: GameSystemDatabase = null, se_db_override: AudioDatabase = null) -> bool:
	return ensure_instance()._play_system_se_impl(SYSTEM_SE_KIND_LOAD, sys_db_override, se_db_override)


static func play_system_save_delete(sys_db_override: GameSystemDatabase = null, se_db_override: AudioDatabase = null) -> bool:
	return ensure_instance()._play_system_se_impl(SYSTEM_SE_KIND_SAVE_DELETE, sys_db_override, se_db_override)


static func play_system_equip(sys_db_override: GameSystemDatabase = null, se_db_override: AudioDatabase = null) -> bool:
	return ensure_instance()._play_system_se_impl(SYSTEM_SE_KIND_EQUIP, sys_db_override, se_db_override)


static func play_system_shop(sys_db_override: GameSystemDatabase = null, se_db_override: AudioDatabase = null) -> bool:
	return ensure_instance()._play_system_se_impl(SYSTEM_SE_KIND_SHOP, sys_db_override, se_db_override)


static func reset_system_se_debounce() -> void:
	var inst := ensure_instance()
	inst._last_system_se_frame = -1
	inst._last_system_se_kind = ""
	inst._last_system_se_msec_by_kind.clear()
	inst._last_action_se_msec = -1000


func _play_system_se_impl(kind: String, sys_db_override: GameSystemDatabase = null, se_db_override: AudioDatabase = null) -> bool:
	var aid := get_system_se_id(kind, sys_db_override)
	if aid.is_empty() or aid == NONE_AUDIO_ID:
		return false

	var cur_frame := Engine.get_process_frames()
	var now_msec := Time.get_ticks_msec()
	var is_cursor := (kind == SYSTEM_SE_KIND_CURSOR)

	if is_cursor:
		# 同フレームに決定・キャンセル・ブザーが鳴っている場合はカーソル音を重ねない
		if _last_system_se_frame == cur_frame and _last_system_se_kind != SYSTEM_SE_KIND_CURSOR and not _last_system_se_kind.is_empty():
			return false
		var last_cursor_msec := int(_last_system_se_msec_by_kind.get(SYSTEM_SE_KIND_CURSOR, -1000))
		if now_msec - last_cursor_msec < SYSTEM_SE_CURSOR_COOLDOWN_MS:
			return false
	else:
		# 同一フレームや極短時間内での決定音・キャンセル音・ブザー音の二重再生を防止
		if _last_system_se_frame == cur_frame and _last_system_se_kind != SYSTEM_SE_KIND_CURSOR and not _last_system_se_kind.is_empty():
			return false
		if now_msec - _last_action_se_msec < SYSTEM_SE_ACTION_COOLDOWN_MS:
			return false

	var entry := _find_entry(DatabaseStorage.AUDIO_CATEGORY_SE, aid, se_db_override)
	if entry == null:
		return false
	var played := _play_se_entry_impl(entry)
	if played:
		_last_system_se_frame = cur_frame
		_last_system_se_kind = kind
		_last_system_se_msec_by_kind[kind] = now_msec
		if not is_cursor:
			_last_action_se_msec = now_msec
	return played


# ============================================================================
# システムDB連携：演出・戦闘・属性相性・反射・ガードSE / レベルアップME 解決＆再生
# ============================================================================

const ELEMENT_SE_EPSILON := 1e-6


## システムDBのプロパティ名から直接SEを再生する（UIボタン連打抑止の対象外）
static func play_system_se_direct(
		prop_name: StringName,
		sys_db_override: GameSystemDatabase = null,
		se_db_override: AudioDatabase = null) -> bool:
	var inst := ensure_instance()
	var sys_db := inst._get_system_database(sys_db_override)
	if sys_db == null:
		return false
	var raw_val: Variant = sys_db.get(prop_name)
	var aid := str(raw_val).strip_edges() if raw_val != null else ""
	if aid.is_empty() or aid == NONE_AUDIO_ID:
		return false
	return inst._play_se_impl(aid, se_db_override)


## システムDBのレベルアップMEを再生する
static func play_system_level_up_me(
		sys_db_override: GameSystemDatabase = null,
		me_db_override: AudioDatabase = null) -> bool:
	var inst := ensure_instance()
	var sys_db := inst._get_system_database(sys_db_override)
	if sys_db == null:
		return false
	var aid := sys_db.level_up_me_id.strip_edges()
	if aid.is_empty() or aid == NONE_AUDIO_ID:
		return false
	return inst._play_me_impl(aid, me_db_override)


## 属性耐性によるダメージ倍率から対応する属性相性SEのIDを解決する（元の効果が回復効果の場合は空文字）
static func resolve_element_affinity_se_id(
		sys_db: GameSystemDatabase,
		element_multiplier: float,
		is_original_heal: bool = false) -> String:
	if sys_db == null or is_original_heal:
		return ""
	if element_multiplier < -ELEMENT_SE_EPSILON:
		return sys_db.element_absorb_se_id.strip_edges()
	if absf(element_multiplier) <= ELEMENT_SE_EPSILON:
		return sys_db.element_null_se_id.strip_edges()
	if element_multiplier < 0.5 - ELEMENT_SE_EPSILON:
		return sys_db.element_super_resist_se_id.strip_edges()
	if element_multiplier < 1.0 - ELEMENT_SE_EPSILON:
		return sys_db.element_resist_se_id.strip_edges()
	if element_multiplier <= 1.0 + ELEMENT_SE_EPSILON:
		return ""
	if element_multiplier <= 1.5 + ELEMENT_SE_EPSILON:
		return sys_db.element_weak_se_id.strip_edges()
	return sys_db.element_super_weak_se_id.strip_edges()


## 反射SEのIDを解決する（ダメージタイプと行動種別が競合する場合はダメージタイプを優先）
static func resolve_reflect_se_id(
		sys_db: GameSystemDatabase,
		damage_type: int,
		action_type: int = -1) -> String:
	if sys_db == null:
		return ""
	if damage_type == SkillData.DAMAGE_TYPE_PHYSICAL:
		return sys_db.physical_reflect_se_id.strip_edges()
	if damage_type == SkillData.DAMAGE_TYPE_MAGIC:
		return sys_db.magic_reflect_se_id.strip_edges()
	if damage_type == SkillData.DAMAGE_TYPE_OTHER:
		return sys_db.other_reflect_se_id.strip_edges()
	# ダメージタイプ未指定（負値）時のみ行動種別へフォールバック
	if action_type == BattleAction.ACTION_TYPE_ATTACK or action_type == BattleAction.ACTION_TYPE_SKILL_PHYSICAL:
		return sys_db.physical_reflect_se_id.strip_edges()
	if action_type == BattleAction.ACTION_TYPE_SKILL_MAGIC:
		return sys_db.magic_reflect_se_id.strip_edges()
	return sys_db.other_reflect_se_id.strip_edges()


## ガードSEのIDを解決する（ステータス変化のガード時SE上書きを優先し、未設定時はシステムDBのスキルガード音へフォールバック）
static func resolve_guard_se_id(
		sys_db: GameSystemDatabase,
		guard_se_override_id: String = "") -> String:
	var ov := guard_se_override_id.strip_edges()
	if not ov.is_empty() and ov != NONE_AUDIO_ID:
		return ov
	if sys_db == null:
		return ""
	return sys_db.skill_guard_se_id.strip_edges()
