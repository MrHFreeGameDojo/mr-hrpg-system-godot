extends Control
class_name MapEventRunner

## マップイベントコマンドを順次・再帰的に実行するイベントインタプリタ兼オーバーレイUI。
## 対応コマンド:
##   文章の表示 / 選択肢 / 文章のスクロール表示 / バトルの実行 / ショップの実行 /
##   メニューの呼び出し / タイトルへ / フラグ操作 / 通常変数操作 / 小数点変数操作 /
##   文字列変数操作 / 条件分岐

signal event_started()
signal event_finished()
signal message_requested(speaker: String, body: String, options: Dictionary)
signal message_hidden()
signal shop_requested(config: Dictionary)
signal menu_requested()
signal save_requested()
signal erase_event_requested(event_scope_key: String)
signal teleport_requested()
signal enemy_encyclopedia_requested()
signal item_encyclopedia_requested()
signal name_input_requested(config: Dictionary)
signal forged_equipment_ui_requested(mode: String)
signal new_game_plus_reset_requested()
signal battle_requested(enemy_ids: PackedStringArray, can_escape: bool, continue_on_lose: bool)
signal battle_with_audio_requested(enemy_ids: PackedStringArray, can_escape: bool, continue_on_lose: bool, audio_config: Dictionary)
signal transfer_requested(config: Dictionary)
signal return_to_game_title_requested()
signal battle_abort_requested(result: String)

signal _sig_message_done()
signal _sig_choice_picked(choice_idx: int)
signal _sig_scroll_done()
signal _sig_staff_roll_done()
signal _sig_shop_done()
signal _sig_menu_done()
signal _sig_save_done()
signal _sig_teleport_done()
signal _sig_encyclopedia_done()
signal _sig_name_input_done()
signal _sig_forged_ui_done()
signal _sig_battle_done(outcome: String)
signal _sig_transfer_done()
signal _sig_gameover_done()

const MAX_COMMON_EVENT_DEPTH := 32

var _running: bool = false
var _abort_requested: bool = false
var _waiting_message: bool = false
var _waiting_choice: bool = false
var _waiting_scroll: bool = false
var _waiting_staff_roll: bool = false
var _waiting_gameover: bool = false
var _gameover_audio_seq_id: int = 0
var _active_session: MapRuntimeSession = null
var _battle_ally_states: Array = []
var _battle_enemy_states: Array = []
var _battle_manager_ref: Object = null

var _choice_cancel_type: int = -1
var _choice_count: int = 0
var _choice_focused_index: int = -1
var _choice_suppress_cursor_se: bool = false
var _choice_last_input_was_pointer: bool = false

# UI ノード（選択肢 / 文章スクロール / スタッフロール / 共通ゲームオーバー）
var _choice_backdrop: ColorRect = null
var _choice_panel: PanelContainer = null
var _choice_prompt_label: Label = null
var _choice_buttons_box: VBoxContainer = null

var _scroll_overlay: Control = null
var _scroll_clip: Control = null
var _scroll_title_label: Label = null
var _scroll_text_label: Label = null
var _scroll_hint_label: Label = null
var _scroll_speed: float = 48.0
var _scroll_allow_ff: bool = true
var _scroll_y: float = 0.0
var _scroll_pointer_ff: bool = false

var _staff_roll_overlay: StaffRollOverlay = null
var _gameover_overlay: GameOverOverlay = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_overlays()


func is_running() -> bool:
	return _running


func is_waiting_message() -> bool:
	return _waiting_message


func is_showing_choices() -> bool:
	return _waiting_choice


func is_scrolling_text() -> bool:
	return _waiting_scroll or _waiting_staff_roll


func is_showing_staff_roll() -> bool:
	return _waiting_staff_roll


func is_showing_game_over() -> bool:
	return _waiting_gameover


func notify_message_confirmed() -> void:
	if _waiting_message:
		_waiting_message = false
		message_hidden.emit()
		_sig_message_done.emit()


func notify_shop_closed() -> void:
	_sig_shop_done.emit()


func notify_menu_closed() -> void:
	_sig_menu_done.emit()


func notify_save_closed() -> void:
	_sig_save_done.emit()


func notify_teleport_finished() -> void:
	_sig_teleport_done.emit()


func notify_encyclopedia_closed() -> void:
	_sig_encyclopedia_done.emit()


func notify_name_input_finished() -> void:
	_sig_name_input_done.emit()


func notify_forged_equipment_ui_finished() -> void:
	_sig_forged_ui_done.emit()


func notify_battle_finished(outcome: String) -> void:
	_sig_battle_done.emit(outcome)


func notify_transfer_finished() -> void:
	_sig_transfer_done.emit()


## 戦闘中イベントコマンド実行用のバトラー配列・BattleManager参照を設定する
func set_battle_context(ally_states: Array, enemy_states: Array, battle_manager: Object = null) -> void:
	_battle_ally_states = ally_states
	_battle_enemy_states = enemy_states
	_battle_manager_ref = battle_manager


func clear_battle_context() -> void:
	_battle_ally_states = []
	_battle_enemy_states = []
	_battle_manager_ref = null


## エンカウント戦闘敗北など、イベント実行外からも共通のゲームオーバー画面＆タイトル遷移を実行する
func show_game_over_and_return_to_title(config: Dictionary = {}, session: MapRuntimeSession = null) -> void:
	if _waiting_gameover:
		return
	var prev_session := _active_session
	if session != null:
		_active_session = session
	var was_running := _running
	_running = true
	await _show_game_over_and_wait(config)
	_running = was_running
	_active_session = prev_session
	return_to_game_title_requested.emit()


func run_event(ev: MapEventData, session: MapRuntimeSession, map_id: String = "") -> void:
	if ev == null:
		return
	ev.ensure_pages_initialized()
	var scope_key := MapRuntimeSession.build_event_scope_key(map_id, ev.event_id)
	var page := ev.resolve_active_page(session, scope_key)
	if page == null and not ev.pages.is_empty():
		page = ev.pages[0]
	await run_event_page(ev, page, session, map_id)


func run_event_page(ev: MapEventData, page: MapEventPageData, session: MapRuntimeSession, map_id: String = "") -> void:
	if _running or ev == null:
		return
	var cmd_list: Array = page.commands if page != null else ev.commands
	if cmd_list.is_empty():
		return
	_running = true
	_abort_requested = false
	_active_session = session
	event_started.emit()

	var scope_key := MapRuntimeSession.build_event_scope_key(map_id, ev.event_id)
	await _execute_command_list(cmd_list, ev.event_name, session, scope_key)

	_running = false
	_waiting_message = false
	_waiting_choice = false
	_waiting_scroll = false
	_waiting_staff_roll = false
	_waiting_gameover = false
	event_finished.emit()


## ゲーム開始時に自動実行されるイベント（セルフフラグ・セルフ通常変数は一切実行されない）
func run_game_start_event(commands: Array, session: MapRuntimeSession) -> void:
	if _running or commands.is_empty():
		return
	_running = true
	_abort_requested = false
	_active_session = session
	event_started.emit()

	# event_scope_key を空文字にすることで、セルフフラグ・セルフ通常変数の操作を完全無効化する
	await _execute_command_list(commands, "システム", session, "")

	_running = false
	_waiting_message = false
	_waiting_choice = false
	_waiting_scroll = false
	_waiting_staff_roll = false
	_waiting_gameover = false
	event_finished.emit()


## 指定されたコモンイベントIDを単体実行する（マップイベント以外からの呼び出し時は event_scope_key="" を渡す）
func run_common_event(common_event_id: String, session: MapRuntimeSession, event_scope_key: String = "") -> void:
	var clean_id := common_event_id.strip_edges()
	if clean_id.is_empty():
		return
	await run_common_events(PackedStringArray([clean_id]), session, event_scope_key)


## 複数のコモンイベントIDを順番に実行する（存在しないID・未指定IDはエラーなくスキップ）
func run_common_events(common_event_ids: PackedStringArray, session: MapRuntimeSession, event_scope_key: String = "") -> void:
	if _running or common_event_ids.is_empty():
		return
	var ce_db: CommonEventDatabase = session.common_event_db if (session != null and session.common_event_db != null) else DatabaseStorage.load_common_event_database()
	if ce_db == null:
		return
	var resolved_events: Array[CommonEventData] = []
	for raw_id: String in common_event_ids:
		var clean_id := raw_id.strip_edges()
		if clean_id.is_empty():
			continue
		var ev := ce_db.get_event_by_id(clean_id)
		if ev != null and not ev.commands.is_empty():
			resolved_events.append(ev)
	if resolved_events.is_empty():
		return

	_running = true
	_abort_requested = false
	_active_session = session
	event_started.emit()

	for ev: CommonEventData in resolved_events:
		if _abort_requested:
			break
		var speaker := ev.display_name if not ev.display_name.strip_edges().is_empty() else "システム"
		await _execute_command_list(ev.commands, speaker, session, event_scope_key, 1)

	_running = false
	_waiting_message = false
	_waiting_choice = false
	_waiting_scroll = false
	_waiting_staff_roll = false
	_waiting_gameover = false
	event_finished.emit()


func _execute_command_list(commands: Array, default_speaker: String, session: MapRuntimeSession, event_scope_key: String = "", common_depth: int = 0) -> void:
	for raw_cmd in commands:
		if _abort_requested:
			return
		if typeof(raw_cmd) != TYPE_DICTIONARY:
			continue
		var cmd: Dictionary = raw_cmd
		var t := str(cmd.get("type", ""))
		match t:
			MapEventCommand.TYPE_SHOW_TEXT:
				var face_source_type := str(cmd.get("face_source_type", MapEventCommand.TEXT_FACE_SOURCE_ACTOR)).strip_edges()
				if not face_source_type in [
					MapEventCommand.TEXT_FACE_SOURCE_ACTOR,
					MapEventCommand.TEXT_FACE_SOURCE_FACE_DB,
					MapEventCommand.TEXT_FACE_SOURCE_CHARACHIP,
				]:
					face_source_type = MapEventCommand.TEXT_FACE_SOURCE_ACTOR
				var face_actor_id := str(cmd.get("face_actor_id", "")).strip_edges()
				var face_graphic_id := str(cmd.get("face_graphic_id", "")).strip_edges()
				var face_charachip_path := str(cmd.get("face_charachip_path", "")).strip_edges()
				var sp := str(cmd.get("speaker", "")).strip_edges()
				if sp.is_empty():
					if face_source_type == MapEventCommand.TEXT_FACE_SOURCE_ACTOR and not face_actor_id.is_empty() and session != null and session.battler_db != null:
						var ab: BattlerData = session.battler_db.get_battler_by_id(face_actor_id)
						if ab != null and not ab.display_name.is_empty():
							sp = ab.display_name
					if sp.is_empty():
						sp = default_speaker
				var raw_body := str(cmd.get("text", ""))
				var body := session.expand_text_placeholders(raw_body, event_scope_key) if session != null else raw_body
				var text_opts := {
					"position": clampi(int(cmd.get("position", 0)), 0, 3),
					"window_style": clampi(int(cmd.get("window_style", 0)), 0, 1),
					"face_source_type": face_source_type,
					"face_actor_id": face_actor_id,
					"face_graphic_id": face_graphic_id,
					"face_charachip_path": face_charachip_path,
				}
				_waiting_message = true
				message_requested.emit(sp, body, text_opts)
				await _sig_message_done

			MapEventCommand.TYPE_TRANSFER_PLAYER:
				transfer_requested.emit(cmd.duplicate(true))
				await _sig_transfer_done

			MapEventCommand.TYPE_STAFF_ROLL:
				var srid := str(cmd.get("staff_roll_id", ""))
				var sr_db: StaffRollDatabase = session.staff_roll_db if (session != null and session.staff_roll_db != null) else DatabaseStorage.load_staff_roll_database()
				var sr_data: StaffRollData = sr_db.get_staff_roll_by_id(srid) if sr_db != null else null
				var sr_speed := maxf(8.0, float(cmd.get("speed", 52.0)))
				var sr_skip := clampi(int(cmd.get("skip_mode", StaffRollOverlay.SkipMode.FAST_FORWARD)), 0, 2)
				var sr_ff_rate := maxf(1.0, float(cmd.get("fast_forward_rate", 2.5)))
				var sr_bgm_id := str(cmd.get("bgm_id", "")).strip_edges()
				if sr_bgm_id == AudioManager.NONE_AUDIO_ID:
					AudioManager.stop_bgm()
				elif not sr_bgm_id.is_empty():
					AudioManager.play_bgm(sr_bgm_id, true, session.bgm_db if session != null else null)
				await _show_staff_roll_and_wait(sr_data, sr_speed, sr_skip, sr_ff_rate)
				if _abort_requested:
					return
				# 終了後〜タイトル遷移前に挿入された後続イベントコマンドを実行
				var post_cmds: Array = cmd.get("post_commands", [])
				if not post_cmds.is_empty():
					await _execute_command_list(post_cmds, default_speaker, session, event_scope_key, common_depth)
				if _abort_requested:
					return
				if int(cmd.get("after_action", 0)) == 1:
					_abort_requested = true
					return_to_game_title_requested.emit()
					return

			MapEventCommand.TYPE_PLAY_BGM:
				AudioManager.play_bgm(str(cmd.get("audio_id", "")), true, session.bgm_db if session != null else null)

			MapEventCommand.TYPE_PLAY_BGS:
				AudioManager.play_bgs(str(cmd.get("audio_id", "")), false, session.bgs_db if session != null else null)

			MapEventCommand.TYPE_PLAY_ME:
				AudioManager.play_me(str(cmd.get("audio_id", "")), session.me_db if session != null else null)

			MapEventCommand.TYPE_PLAY_SE:
				AudioManager.play_se(str(cmd.get("audio_id", "")), session.se_db if session != null else null)

			MapEventCommand.TYPE_STOP_SE:
				AudioManager.stop_all_se()

			MapEventCommand.TYPE_FADEOUT_BGM:
				AudioManager.fadeout_bgm(maxf(0.0, float(cmd.get("duration_sec", 1.0))))

			MapEventCommand.TYPE_FADEOUT_BGS:
				AudioManager.fadeout_bgs(maxf(0.0, float(cmd.get("duration_sec", 1.0))))

			MapEventCommand.TYPE_SAVE_BGM:
				AudioManager.save_bgm()

			MapEventCommand.TYPE_REPLAY_BGM:
				AudioManager.replay_bgm(session.bgm_db if session != null else null)

			MapEventCommand.TYPE_WAIT:
				var wait_frames := maxi(0, int(cmd.get("frames", 60)))
				if wait_frames > 0 and is_inside_tree():
					await get_tree().create_timer(float(wait_frames) / 60.0).timeout
					if _abort_requested:
						return

			MapEventCommand.TYPE_GAME_OVER:
				await _show_game_over_and_wait({
					"title_text": str(cmd.get("title_text", "GAMEOVER")),
				})
				_abort_requested = true
				return_to_game_title_requested.emit()
				return

			MapEventCommand.TYPE_SHOW_CHOICES:
				var raw_choices: Array = cmd.get("choices", [])
				if raw_choices.is_empty():
					continue
				var prompt_raw := str(cmd.get("prompt", ""))
				var prompt := session.expand_text_placeholders(prompt_raw, event_scope_key) if session != null else prompt_raw
				var cancel_type := int(cmd.get("cancel_type", -1))
				var picked_idx := await _show_choices_and_wait(prompt, raw_choices, cancel_type, session, event_scope_key)
				if _abort_requested:
					return
				if picked_idx >= 0 and picked_idx < raw_choices.size():
					var ch_dict = raw_choices[picked_idx]
					if typeof(ch_dict) == TYPE_DICTIONARY:
						var sub_cmds: Array = ch_dict.get("commands", [])
						if not sub_cmds.is_empty():
							await _execute_command_list(sub_cmds, default_speaker, session, event_scope_key, common_depth)
				elif picked_idx == -2:
					var cancel_cmds: Array = cmd.get("cancel_commands", [])
					if not cancel_cmds.is_empty():
						await _execute_command_list(cancel_cmds, default_speaker, session, event_scope_key, common_depth)

			MapEventCommand.TYPE_SCROLL_TEXT:
				var title_raw := str(cmd.get("title", ""))
				var body_raw := str(cmd.get("text", ""))
				var title_txt := session.expand_text_placeholders(title_raw, event_scope_key) if session != null else title_raw
				var body_txt := session.expand_text_placeholders(body_raw, event_scope_key) if session != null else body_raw
				var speed := maxf(12.0, float(cmd.get("speed", 48.0)))
				var allow_ff := bool(cmd.get("allow_fast_forward", true))
				await _show_scroll_text_and_wait(title_txt, body_txt, speed, allow_ff)

			MapEventCommand.TYPE_BATTLE:
				var eids := PackedStringArray()
				var slot_indices := PackedInt32Array()
				var lv_override_fixed := PackedInt32Array()
				var lv_override_var_keys := PackedStringArray()
				var max_enemy_cnt := EnemyTroopData.MAX_TROOP_ENEMIES
				var esc_rate := 1.0
				var esc_lv_affected := false
				var victory_cond := BattleManager.TROOP_VICTORY_ALL_ENEMIES
				var victory_target_slots := PackedInt32Array()
				var turn_limit_res := BattleManager.TROOP_TURN_RESULT_VICTORY
				var turn_limit_turns := 0
				var troop_id := str(cmd.get("enemy_troop_id", "")).strip_edges()
				if not troop_id.is_empty() and session != null and session.enemy_troop_db != null:
					var troop: EnemyTroopData = session.enemy_troop_db.get_troop_by_id(troop_id)
					if troop != null:
						var spawned_slots: Array = troop.roll_initial_spawn_slots()
						for entry in spawned_slots:
							if entry is Dictionary:
								var se := str(entry.get("enemy_id", "")).strip_edges()
								if not se.is_empty():
									eids.push_back(se)
									slot_indices.push_back(int(entry.get("slot_index", -1)))
									lv_override_fixed.push_back(int(entry.get("override_level_fixed", 0)))
									lv_override_var_keys.push_back(str(entry.get("override_level_var_key", "")))
						max_enemy_cnt = troop.max_enemy_count
						esc_rate = troop.escape_success_rate
						esc_lv_affected = troop.escape_affected_by_enemy_level
						victory_cond = troop.victory_condition
						victory_target_slots = troop.victory_target_slot_indices
						turn_limit_res = troop.turn_limit_result
						turn_limit_turns = troop.turn_limit_turns
				if eids.is_empty():
					var eids_raw: Array = cmd.get("enemy_ids", [])
					for eid in eids_raw:
						var s := str(eid).strip_edges()
						if not s.is_empty():
							eids.push_back(s)
				var can_escape := bool(cmd.get("can_escape", true))
				var continue_on_lose := bool(cmd.get("continue_on_lose", false))
				var battle_audio := _resolve_battle_audio_config(cmd, session)
				battle_audio["troop_id"] = troop_id
				battle_audio["enemy_slot_indices"] = slot_indices
				battle_audio["enemy_level_override_fixed"] = lv_override_fixed
				battle_audio["enemy_level_override_var_keys"] = lv_override_var_keys
				battle_audio["max_enemy_count"] = max_enemy_cnt
				battle_audio["escape_success_rate"] = esc_rate
				battle_audio["escape_affected_by_enemy_level"] = esc_lv_affected
				battle_audio["victory_condition"] = victory_cond
				battle_audio["victory_target_slot_indices"] = victory_target_slots
				battle_audio["turn_limit_result"] = turn_limit_res
				battle_audio["turn_limit_turns"] = turn_limit_turns
				battle_audio["preemptive_mode"] = str(cmd.get("preemptive_mode", "none"))
				battle_audio["battle_background_mode"] = str(cmd.get("battle_background_mode", "map"))
				battle_audio["battle_background_id"] = str(cmd.get("battle_background_id", ""))
				if battle_with_audio_requested.get_connections().is_empty():
					battle_requested.emit(eids, can_escape, continue_on_lose)
				else:
					battle_with_audio_requested.emit(eids, can_escape, continue_on_lose, battle_audio)
				var outcome: String = await _sig_battle_done
				if _abort_requested:
					return
				if outcome == "win":
					var win_cmds: Array = cmd.get("win_commands", [])
					if not win_cmds.is_empty():
						await _execute_command_list(win_cmds, default_speaker, session, event_scope_key, common_depth)
				elif outcome == "escape":
					var esc_cmds: Array = cmd.get("escape_commands", [])
					if not esc_cmds.is_empty():
						await _execute_command_list(esc_cmds, default_speaker, session, event_scope_key, common_depth)
				elif outcome == "abort":
					# ターン経過での中断：勝敗分岐に入らずイベントを続行
					pass
				else:
					# 戦闘敗北時（引き分け含む）: イベント続行 or ゲームオーバー
					if continue_on_lose:
						var lose_cmds: Array = cmd.get("lose_commands", [])
						if not lose_cmds.is_empty():
							await _execute_command_list(lose_cmds, default_speaker, session, event_scope_key, common_depth)
					else:
						await _show_game_over_and_wait()
						_abort_requested = true
						return_to_game_title_requested.emit()
						return

			MapEventCommand.TYPE_SHOP:
				shop_requested.emit(cmd.duplicate(true))
				await _sig_shop_done

			MapEventCommand.TYPE_OPEN_MENU:
				menu_requested.emit()
				await _sig_menu_done

			MapEventCommand.TYPE_OPEN_SAVE:
				save_requested.emit()
				await _sig_save_done

			MapEventCommand.TYPE_ERASE_EVENT:
				if not event_scope_key.strip_edges().is_empty():
					erase_event_requested.emit(event_scope_key)
				_abort_requested = true
				return

			MapEventCommand.TYPE_COMMENT:
				# 実行時は何もしない（エディタ用メモ）
				pass

			MapEventCommand.TYPE_EXECUTE_TELEPORT:
				teleport_requested.emit()
				await _sig_teleport_done

			MapEventCommand.TYPE_EXECUTE_ENEMY_ENCYCLOPEDIA:
				enemy_encyclopedia_requested.emit()
				await _sig_encyclopedia_done

			MapEventCommand.TYPE_EXECUTE_ITEM_ENCYCLOPEDIA:
				item_encyclopedia_requested.emit()
				await _sig_encyclopedia_done

			MapEventCommand.TYPE_NAME_INPUT:
				var ni_cfg := {
					"actor_id": str(cmd.get("actor_id", "")).strip_edges(),
					"max_length": clampi(int(cmd.get("max_length", 8)), NameInputOverlay.MIN_NAME_LENGTH, NameInputOverlay.MAX_NAME_LENGTH),
					"use_initial_name": bool(cmd.get("use_initial_name", true)),
					"allow_cancel": bool(cmd.get("allow_cancel", true)),
				}
				name_input_requested.emit(ni_cfg)
				await _sig_name_input_done

			MapEventCommand.TYPE_FORGED_RECYCLE:
				forged_equipment_ui_requested.emit("recycle")
				await _sig_forged_ui_done

			MapEventCommand.TYPE_FORGED_REFORGE:
				forged_equipment_ui_requested.emit("reforge")
				await _sig_forged_ui_done

			MapEventCommand.TYPE_FORGED_SALVAGE:
				forged_equipment_ui_requested.emit("salvage")
				await _sig_forged_ui_done

			MapEventCommand.TYPE_NG_PLUS_RESET:
				# マップ移動・開始イベント起動はシーン側が制御するため、このコマンド発行で現イベントは終了する
				_abort_requested = true
				new_game_plus_reset_requested.emit()
				return

			MapEventCommand.TYPE_SELECT_DIFFICULTY:
				if session != null:
					var selectable := session.get_selectable_difficulties()
					if not selectable.is_empty():
						var prompt_raw := str(cmd.get("prompt", "戦闘難易度を選択してください"))
						var prompt_txt := session.expand_text_placeholders(prompt_raw, event_scope_key)
						var diff_choices: Array = []
						for d: BattleDifficultyData in selectable:
							var mark := "★ " if d.difficulty_id == session.current_difficulty_id else ""
							var desc := d.description.strip_edges()
							var lbl := "%s%s" % [mark, d.display_name]
							if not desc.is_empty():
								lbl += "  - %s" % desc
							diff_choices.append({ "label": lbl })
						var allow_cancel := bool(cmd.get("allow_cancel", true))
						var cancel_mode := -2 if allow_cancel else -1
						var picked_diff := await _show_choices_and_wait(prompt_txt, diff_choices, cancel_mode, session, event_scope_key)
						if picked_diff >= 0 and picked_diff < selectable.size():
							session.set_current_difficulty_id(selectable[picked_diff].difficulty_id)

			MapEventCommand.TYPE_RETURN_TO_TITLE:
				_abort_requested = true
				return_to_game_title_requested.emit()
				return

			MapEventCommand.TYPE_CALL_COMMON_EVENT:
				var ce_id := str(cmd.get("common_event_id", "")).strip_edges()
				if ce_id.is_empty():
					continue
				if common_depth >= MAX_COMMON_EVENT_DEPTH:
					push_warning("MapEventRunner: コモンイベントの呼び出しネスト上限 (%d) を超えたため '%s' をスキップしました。" % [MAX_COMMON_EVENT_DEPTH, ce_id])
					continue
				var ce_db: CommonEventDatabase = session.common_event_db if (session != null and session.common_event_db != null) else DatabaseStorage.load_common_event_database()
				if ce_db == null:
					continue
				var ce_data: CommonEventData = ce_db.get_event_by_id(ce_id)
				if ce_data == null or ce_data.commands.is_empty():
					continue
				# 呼び出し元の event_scope_key を引き継ぐ（マップイベント由来なら適用、それ以外は空文字のまま無視）
				await _execute_command_list(ce_data.commands, default_speaker, session, event_scope_key, common_depth + 1)

			MapEventCommand.TYPE_CONDITIONAL_BRANCH:
				# マップイベント以外（event_scope_key 空）ではセルフフラグ・セルフ通常変数の参照自体を無視してスキップする
				if event_scope_key.strip_edges().is_empty() and MapEventCommand.is_self_scoped_condition(cmd):
					continue
				var matched := MapEventCommand.evaluate_condition(cmd, session, event_scope_key)
				var branch_cmds: Array = cmd.get("then_commands", []) if matched else cmd.get("else_commands", [])
				if not branch_cmds.is_empty():
					await _execute_command_list(branch_cmds, default_speaker, session, event_scope_key, common_depth)

			_:
				if MapEventCommand.is_battle_command_type(t):
					var b_res := MapEventCommand.apply_battle_command(cmd, session, _battle_ally_states, _battle_enemy_states, _battle_manager_ref)
					var abort_res := str(b_res.get("abort_result", ""))
					if not abort_res.is_empty():
						_abort_requested = true
						battle_abort_requested.emit(abort_res)
						return
				elif MapEventCommand.is_state_command_type(t):
					MapEventCommand.apply_state_command(cmd, session, event_scope_key)


# ============================================================================
# UI 構築（選択肢 / スクロール文章 / ゲームオーバー）
# ============================================================================

func _build_overlays() -> void:
	# 1. 選択肢オーバーレイ
	_choice_backdrop = ColorRect.new()
	_choice_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_choice_backdrop.color = Color(0.02, 0.04, 0.08, 0.55)
	_choice_backdrop.visible = false
	_choice_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_choice_backdrop)

	var choice_center := CenterContainer.new()
	choice_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_choice_backdrop.add_child(choice_center)

	_choice_panel = PanelContainer.new()
	_choice_panel.custom_minimum_size = Vector2(460, 0)
	WindowSkinHelper.apply_window_style(_choice_panel, 8.0, 8.0, 8.0, 8.0)
	choice_center.add_child(_choice_panel)

	var cpad := MarginContainer.new()
	cpad.add_theme_constant_override("margin_left", 18)
	cpad.add_theme_constant_override("margin_top", 16)
	cpad.add_theme_constant_override("margin_right", 18)
	cpad.add_theme_constant_override("margin_bottom", 16)
	_choice_panel.add_child(cpad)

	var cvb := VBoxContainer.new()
	cvb.add_theme_constant_override("separation", 10)
	cpad.add_child(cvb)

	_choice_prompt_label = Label.new()
	_choice_prompt_label.add_theme_font_size_override("font_size", 17)
	_choice_prompt_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.68))
	_choice_prompt_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cvb.add_child(_choice_prompt_label)

	_choice_buttons_box = VBoxContainer.new()
	_choice_buttons_box.add_theme_constant_override("separation", 8)
	cvb.add_child(_choice_buttons_box)

	# 2. 文章のスクロール表示オーバーレイ
	_scroll_overlay = Control.new()
	_scroll_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scroll_overlay.visible = false
	_scroll_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_scroll_overlay.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
			_scroll_pointer_ff = ev.pressed
	)
	add_child(_scroll_overlay)

	var scroll_bg := ColorRect.new()
	scroll_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll_bg.color = Color(0.02, 0.03, 0.07, 0.92)
	scroll_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll_overlay.add_child(scroll_bg)

	_scroll_clip = Control.new()
	_scroll_clip.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scroll_clip.offset_left = 120.0
	_scroll_clip.offset_top = 48.0
	_scroll_clip.offset_right = -120.0
	_scroll_clip.offset_bottom = -72.0
	_scroll_clip.clip_contents = true
	_scroll_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll_overlay.add_child(_scroll_clip)

	var scroll_content := VBoxContainer.new()
	scroll_content.name = "ScrollContent"
	scroll_content.anchor_left = 0.0
	scroll_content.anchor_right = 1.0
	scroll_content.offset_left = 0.0
	scroll_content.offset_right = 0.0
	scroll_content.add_theme_constant_override("separation", 16)
	scroll_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll_clip.add_child(scroll_content)

	_scroll_title_label = Label.new()
	_scroll_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_scroll_title_label.add_theme_font_size_override("font_size", 26)
	_scroll_title_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.65))
	_scroll_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scroll_content.add_child(_scroll_title_label)

	_scroll_text_label = Label.new()
	_scroll_text_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_scroll_text_label.add_theme_font_size_override("font_size", 20)
	_scroll_text_label.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0))
	_scroll_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scroll_content.add_child(_scroll_text_label)

	var scroll_bar := HBoxContainer.new()
	scroll_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	scroll_bar.offset_left = 24.0
	scroll_bar.offset_top = -54.0
	scroll_bar.offset_right = -24.0
	scroll_bar.offset_bottom = -14.0
	scroll_bar.add_theme_constant_override("separation", 12)
	_scroll_overlay.add_child(scroll_bar)

	_scroll_hint_label = Label.new()
	_scroll_hint_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll_hint_label.text = "決定キー / クリック長押しで早送り | Esc でスキップ"
	_scroll_hint_label.modulate = Color(0.72, 0.82, 0.94)
	scroll_bar.add_child(_scroll_hint_label)

	var skip_btn := Button.new()
	skip_btn.text = "スキップ (Esc)"
	skip_btn.custom_minimum_size = Vector2(140, 36)
	skip_btn.pressed.connect(_finish_scroll_text)
	scroll_bar.add_child(skip_btn)

	# 3. スタッフロールオーバーレイ
	_staff_roll_overlay = StaffRollOverlay.new()
	_staff_roll_overlay.staff_roll_finished.connect(func() -> void:
		if _waiting_staff_roll:
			_waiting_staff_roll = false
			_sig_staff_roll_done.emit()
	)
	add_child(_staff_roll_overlay)
	_staff_roll_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# 4. 共通ゲームオーバー画面オーバーレイ（拡張可能設計）
	_gameover_overlay = GameOverOverlay.new()
	_gameover_overlay.finished.connect(func(_action: String) -> void:
		if _waiting_gameover:
			_waiting_gameover = false
			_sig_gameover_done.emit()
	)
	add_child(_gameover_overlay)
	_gameover_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _show_choices_and_wait(prompt: String, choices: Array, cancel_type: int, session: MapRuntimeSession, event_scope_key: String = "") -> int:
	_waiting_choice = true
	_choice_cancel_type = cancel_type
	_choice_count = choices.size()

	_choice_prompt_label.text = prompt
	_choice_prompt_label.visible = not prompt.strip_edges().is_empty()

	for child in _choice_buttons_box.get_children():
		child.queue_free()

	var first_btn: Button = null
	_choice_focused_index = -1
	_choice_last_input_was_pointer = false
	_choice_suppress_cursor_se = true
	var choice_btns: Array[Button] = []
	for i in range(choices.size()):
		var ch = choices[i]
		var lbl := str(ch.get("label", "選択肢%d" % (i + 1))) if typeof(ch) == TYPE_DICTIONARY else str(ch)
		if session != null:
			lbl = session.expand_text_placeholders(lbl, event_scope_key)
		var btn := Button.new()
		btn.text = "%d. %s" % [i + 1, lbl]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(0, 42)
		btn.focus_mode = Control.FOCUS_ALL
		btn.set_meta(&"system_se_kind", "none")
		btn.set_meta(&"system_cursor_se", false)
		WindowSkinHelper.apply_runtime_button_style(btn, false, false, 10.0, 6.0, 10.0, 6.0)
		var idx := i
		btn.focus_entered.connect(func() -> void:
			_on_choice_button_focus_entered(idx)
		)
		btn.pressed.connect(func() -> void:
			_finish_choice(idx, "ok")
		)
		_choice_buttons_box.add_child(btn)
		choice_btns.append(btn)
		if first_btn == null:
			first_btn = btn

	# 上下キーで選択肢内を確実に移動できるように隣り合わせを設定（端はループせず停止）
	for i in range(choice_btns.size()):
		var b := choice_btns[i]
		b.focus_neighbor_top = b.get_path_to(choice_btns[i - 1]) if i > 0 else b.get_path_to(b)
		b.focus_neighbor_bottom = b.get_path_to(choice_btns[i + 1]) if i + 1 < choice_btns.size() else b.get_path_to(b)
		b.focus_neighbor_left = b.get_path_to(b)
		b.focus_neighbor_right = b.get_path_to(b)

	_choice_backdrop.visible = true
	if first_btn != null:
		first_btn.grab_focus()
		_choice_focused_index = 0
	_choice_suppress_cursor_se = false

	var picked: int = await _sig_choice_picked
	return picked


func _on_choice_button_focus_entered(idx: int) -> void:
	if not _waiting_choice:
		return
	var prev_idx := _choice_focused_index
	_choice_focused_index = idx
	if _choice_suppress_cursor_se or _choice_last_input_was_pointer:
		return
	if prev_idx >= 0 and prev_idx != idx:
		_play_choice_system_se(AudioManager.SYSTEM_SE_KIND_CURSOR)


func _play_choice_system_se(kind: String) -> void:
	var sys_db: GameSystemDatabase = _active_session.system_db if (_active_session != null and _active_session.system_db != null) else null
	var se_db: AudioDatabase = _active_session.se_db if (_active_session != null and _active_session.se_db != null) else null
	match kind:
		AudioManager.SYSTEM_SE_KIND_CURSOR:
			AudioManager.play_system_cursor(sys_db, se_db)
		AudioManager.SYSTEM_SE_KIND_OK:
			AudioManager.play_system_ok(sys_db, se_db)
		AudioManager.SYSTEM_SE_KIND_CANCEL:
			AudioManager.play_system_cancel(sys_db, se_db)


func _finish_choice(idx: int, se_kind: String = "ok") -> void:
	if not _waiting_choice:
		return
	_waiting_choice = false
	_choice_focused_index = -1
	_choice_suppress_cursor_se = false
	if not se_kind.is_empty():
		_play_choice_system_se(se_kind)
	_choice_backdrop.visible = false
	_sig_choice_picked.emit(idx)


func _show_scroll_text_and_wait(title_txt: String, body_txt: String, speed: float, allow_ff: bool) -> void:
	_waiting_scroll = true
	_scroll_speed = speed
	_scroll_allow_ff = allow_ff
	_scroll_pointer_ff = false

	_scroll_title_label.text = title_txt
	_scroll_title_label.visible = not title_txt.strip_edges().is_empty()
	_scroll_text_label.text = body_txt
	_scroll_hint_label.text = "決定キー / クリック長押しで早送り | Esc でスキップ" if allow_ff else "Esc でスキップ"

	_scroll_overlay.visible = true
	await get_tree().process_frame

	var content := _scroll_clip.get_node("ScrollContent") as VBoxContainer
	if content != null:
		_scroll_y = _scroll_clip.size.y + 16.0
		content.position = Vector2(0.0, _scroll_y)

	await _sig_scroll_done


func _finish_scroll_text() -> void:
	if not _waiting_scroll:
		return
	_waiting_scroll = false
	_scroll_pointer_ff = false
	_scroll_overlay.visible = false
	_sig_scroll_done.emit()


func _show_staff_roll_and_wait(data: StaffRollData, speed: float, skip_mode: int, ff_rate: float) -> void:
	if _staff_roll_overlay == null:
		return
	_waiting_staff_roll = true
	_staff_roll_overlay.play_staff_roll(data, speed, skip_mode, ff_rate)
	await _sig_staff_roll_done


func _show_game_over_and_wait(config: Dictionary = {}) -> void:
	if _gameover_overlay == null:
		return
	var merged_cfg := config.duplicate(true)
	if merged_cfg.get("background_texture", null) == null:
		var sys_db: GameSystemDatabase = _active_session.system_db if (_active_session != null and _active_session.system_db != null) else (DatabaseStorage.load_database(DatabaseStorage.SYSTEM_DB_FILE) as GameSystemDatabase)
		if sys_db != null:
			var img_path := sys_db.gameover_image_path.strip_edges()
			if not img_path.is_empty():
				var tex := DatabaseStorage.resolve_graphics_subdir_texture(img_path, "gameover")
				if tex != null:
					merged_cfg["background_texture"] = tex
	_waiting_gameover = true
	_gameover_audio_seq_id += 1
	var seq_id := _gameover_audio_seq_id
	_start_gameover_audio_sequence(seq_id)
	_gameover_overlay.show_game_over(merged_cfg)
	await _sig_gameover_done
	_gameover_audio_seq_id += 1
	AudioManager.stop_me(false)
	AudioManager.stop_bgm()


func _start_gameover_audio_sequence(seq_id: int) -> void:
	AudioManager.stop_me(false)
	AudioManager.stop_bgm()
	var sys_db: GameSystemDatabase = _active_session.system_db if (_active_session != null and _active_session.system_db != null) else (DatabaseStorage.load_database(DatabaseStorage.SYSTEM_DB_FILE) as GameSystemDatabase)
	var go_me_id := sys_db.gameover_me_id.strip_edges() if sys_db != null else ""
	var go_bgm_id := sys_db.gameover_bgm_id.strip_edges() if sys_db != null else ""
	var me_db: AudioDatabase = _active_session.me_db if (_active_session != null and _active_session.me_db != null) else DatabaseStorage.load_audio_database(DatabaseStorage.AUDIO_CATEGORY_ME)
	var bgm_db: AudioDatabase = _active_session.bgm_db if (_active_session != null and _active_session.bgm_db != null) else DatabaseStorage.load_audio_database(DatabaseStorage.AUDIO_CATEGORY_BGM)

	if not go_me_id.is_empty() and go_me_id != AudioManager.NONE_AUDIO_ID:
		await AudioManager.play_me_and_wait(go_me_id, false, me_db)
	if not _waiting_gameover or seq_id != _gameover_audio_seq_id:
		return
	if not go_bgm_id.is_empty() and go_bgm_id != AudioManager.NONE_AUDIO_ID:
		AudioManager.play_bgm(go_bgm_id, true, bgm_db)


func _resolve_battle_audio_config(cmd: Dictionary, session: MapRuntimeSession) -> Dictionary:
	var b_bgm := str(cmd.get("battle_bgm_id", "")).strip_edges()
	var v_me := str(cmd.get("victory_me_id", "")).strip_edges()
	var v_bgm := str(cmd.get("victory_bgm_id", "")).strip_edges()

	var def_b_bgm := ""
	var def_v_me := ""
	var def_v_bgm := ""
	if session != null:
		def_b_bgm = session.current_battle_bgm_id
		def_v_me = session.current_victory_me_id
		def_v_bgm = session.current_victory_bgm_id
	else:
		var sys_db := DatabaseStorage.load_database(DatabaseStorage.SYSTEM_DB_FILE) as GameSystemDatabase
		if sys_db != null:
			def_b_bgm = sys_db.battle_bgm_id
			def_v_me = sys_db.victory_me_id
			def_v_bgm = sys_db.victory_bgm_id

	return {
		"battle_bgm_id": b_bgm if not b_bgm.is_empty() else def_b_bgm,
		"victory_me_id": v_me if not v_me.is_empty() else def_v_me,
		"victory_bgm_id": v_bgm if not v_bgm.is_empty() else def_v_bgm,
	}


func _process(delta: float) -> void:
	if not _waiting_scroll or _scroll_clip == null:
		return
	var content := _scroll_clip.get_node_or_null("ScrollContent") as VBoxContainer
	if content == null:
		return

	var mult := 1.0
	if _scroll_allow_ff:
		if _scroll_pointer_ff or Input.is_action_pressed(&"ui_accept"):
			mult = 3.5

	_scroll_y -= _scroll_speed * mult * delta
	content.position = Vector2(0.0, _scroll_y)

	var content_h := maxf(content.size.y, content.get_combined_minimum_size().y)
	if _scroll_y + content_h < -24.0:
		_finish_scroll_text()


func _input(event: InputEvent) -> void:
	if not _waiting_choice:
		return
	if event is InputEventMouseButton or event is InputEventMouseMotion or event is InputEventScreenTouch or event is InputEventScreenDrag:
		_choice_last_input_was_pointer = true
	elif event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion:
		if event is InputEventKey and not (event as InputEventKey).pressed:
			return
		if event is InputEventJoypadButton and not (event as InputEventJoypadButton).pressed:
			return
		_choice_last_input_was_pointer = false


func _unhandled_input(event: InputEvent) -> void:
	if GameOptionsManager.is_cancel_pressed_event(event, false):
		if _waiting_scroll:
			_finish_scroll_text()
			get_viewport().set_input_as_handled()
		elif _waiting_choice:
			if _choice_cancel_type == -2:
				_finish_choice(-2, "cancel")
				get_viewport().set_input_as_handled()
			elif _choice_cancel_type >= 0 and _choice_cancel_type < _choice_count:
				_finish_choice(_choice_cancel_type, "cancel")
				get_viewport().set_input_as_handled()
