#include "battle_manager.h"

#include <algorithm>
#include <cmath>
#include <map>
#include <random>
#include <unordered_set>

#include <godot_cpp/classes/engine.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/utility_functions.hpp>

namespace hrpg {

BattleManager::BattleManager() {
	rebuild_timeline();
}

void BattleManager::_bind_methods() {
	using namespace godot;

	// プロパティ登録（Inspector からターン制 / ATB の切り替えや速度調整が可能）
	ClassDB::bind_method(D_METHOD("set_battle_mode", "mode"), &BattleManager::set_battle_mode);
	ClassDB::bind_method(D_METHOD("get_battle_mode"), &BattleManager::get_battle_mode);
	ADD_PROPERTY(
			PropertyInfo(Variant::INT, "battle_mode", PROPERTY_HINT_ENUM, "TurnBased:0,ATB:1"),
			"set_battle_mode",
			"get_battle_mode");

	ClassDB::bind_method(D_METHOD("set_atb_speed_scale", "scale"), &BattleManager::set_atb_speed_scale);
	ClassDB::bind_method(D_METHOD("get_atb_speed_scale"), &BattleManager::get_atb_speed_scale);
	ADD_PROPERTY(
			PropertyInfo(Variant::FLOAT, "atb_speed_scale", PROPERTY_HINT_RANGE, "0.1,10.0,0.1"),
			"set_atb_speed_scale",
			"get_atb_speed_scale");

	ClassDB::bind_method(D_METHOD("set_atb_wait_during_input", "wait"), &BattleManager::set_atb_wait_during_input);
	ClassDB::bind_method(D_METHOD("get_atb_wait_during_input"), &BattleManager::get_atb_wait_during_input);
	ADD_PROPERTY(
			PropertyInfo(Variant::BOOL, "atb_wait_during_input"),
			"set_atb_wait_during_input",
			"get_atb_wait_during_input");

	ClassDB::bind_method(D_METHOD("set_auto_finish_presentation", "auto_finish"), &BattleManager::set_auto_finish_presentation);
	ClassDB::bind_method(D_METHOD("get_auto_finish_presentation"), &BattleManager::get_auto_finish_presentation);
	ADD_PROPERTY(
			PropertyInfo(Variant::BOOL, "auto_finish_presentation"),
			"set_auto_finish_presentation",
			"get_auto_finish_presentation");

	ClassDB::bind_method(D_METHOD("set_event_paused", "paused"), &BattleManager::set_event_paused);
	ClassDB::bind_method(D_METHOD("is_event_paused"), &BattleManager::is_event_paused);

	ClassDB::bind_method(D_METHOD("set_can_escape", "can_escape"), &BattleManager::set_can_escape);
	ClassDB::bind_method(D_METHOD("get_can_escape"), &BattleManager::get_can_escape);
	ADD_PROPERTY(
			PropertyInfo(Variant::BOOL, "can_escape"),
			"set_can_escape",
			"get_can_escape");

	ClassDB::bind_method(D_METHOD("set_escape_success_rate", "rate"), &BattleManager::set_escape_success_rate);
	ClassDB::bind_method(D_METHOD("get_escape_success_rate"), &BattleManager::get_escape_success_rate);
	ADD_PROPERTY(
			PropertyInfo(Variant::FLOAT, "escape_success_rate", PROPERTY_HINT_RANGE, "0.0,1.0,0.0001"),
			"set_escape_success_rate",
			"get_escape_success_rate");

	ClassDB::bind_method(D_METHOD("set_escape_affected_by_enemy_level", "affected"), &BattleManager::set_escape_affected_by_enemy_level);
	ClassDB::bind_method(D_METHOD("get_escape_affected_by_enemy_level"), &BattleManager::get_escape_affected_by_enemy_level);
	ADD_PROPERTY(
			PropertyInfo(Variant::BOOL, "escape_affected_by_enemy_level"),
			"set_escape_affected_by_enemy_level",
			"get_escape_affected_by_enemy_level");

	ClassDB::bind_method(D_METHOD("get_effective_escape_rate"), &BattleManager::get_effective_escape_rate);
	ClassDB::bind_method(D_METHOD("is_escape_allowed"), &BattleManager::is_escape_allowed);
	ClassDB::bind_method(D_METHOD("is_preemptive_first_turn_guaranteed_escape"), &BattleManager::is_preemptive_first_turn_guaranteed_escape);

	ClassDB::bind_method(D_METHOD("set_preemptive_mode", "mode"), &BattleManager::set_preemptive_mode);
	ClassDB::bind_method(D_METHOD("get_preemptive_mode"), &BattleManager::get_preemptive_mode);
	ADD_PROPERTY(
			PropertyInfo(Variant::INT, "preemptive_mode", PROPERTY_HINT_ENUM, "None:0,Random:1,ForcePreemptive:2,ForceSurprise:3"),
			"set_preemptive_mode",
			"get_preemptive_mode");
	ClassDB::bind_method(D_METHOD("get_battle_initiative_result"), &BattleManager::get_battle_initiative_result);
	ClassDB::bind_method(D_METHOD("is_surprise_escape_locked"), &BattleManager::is_surprise_escape_locked);
	ClassDB::bind_method(D_METHOD("get_effective_preemptive_rate"), &BattleManager::get_effective_preemptive_rate);
	ClassDB::bind_method(D_METHOD("get_effective_surprise_rate"), &BattleManager::get_effective_surprise_rate);

	ClassDB::bind_method(D_METHOD("set_is_test_battle", "is_test_battle"), &BattleManager::set_is_test_battle);
	ClassDB::bind_method(D_METHOD("get_is_test_battle"), &BattleManager::get_is_test_battle);
	ADD_PROPERTY(
			PropertyInfo(Variant::BOOL, "is_test_battle"),
			"set_is_test_battle",
			"get_is_test_battle");

	ClassDB::bind_method(D_METHOD("set_max_enemy_count", "count"), &BattleManager::set_max_enemy_count);
	ClassDB::bind_method(D_METHOD("get_max_enemy_count"), &BattleManager::get_max_enemy_count);
	ADD_PROPERTY(
			PropertyInfo(Variant::INT, "max_enemy_count", PROPERTY_HINT_RANGE, "1,10,1"),
			"set_max_enemy_count",
			"get_max_enemy_count");
	ClassDB::bind_method(D_METHOD("set_ally_level_cap", "cap"), &BattleManager::set_ally_level_cap);
	ClassDB::bind_method(D_METHOD("get_ally_level_cap"), &BattleManager::get_ally_level_cap);
	ADD_PROPERTY(
			PropertyInfo(Variant::INT, "ally_level_cap", PROPERTY_HINT_RANGE, "0,999,1"),
			"set_ally_level_cap",
			"get_ally_level_cap");
	ClassDB::bind_method(D_METHOD("set_enemy_level_cap", "cap"), &BattleManager::set_enemy_level_cap);
	ClassDB::bind_method(D_METHOD("get_enemy_level_cap"), &BattleManager::get_enemy_level_cap);
	ADD_PROPERTY(
			PropertyInfo(Variant::INT, "enemy_level_cap", PROPERTY_HINT_RANGE, "0,999,1"),
			"set_enemy_level_cap",
			"get_enemy_level_cap");
	ClassDB::bind_method(D_METHOD("set_enemy_spawn_level_overrides", "fixed_levels", "var_keys"), &BattleManager::set_enemy_spawn_level_overrides);
	ClassDB::bind_method(D_METHOD("clear_enemy_spawn_level_overrides"), &BattleManager::clear_enemy_spawn_level_overrides);
	ClassDB::bind_method(D_METHOD("set_enemy_troop_slot_indices", "slot_indices"), &BattleManager::set_enemy_troop_slot_indices);
	ClassDB::bind_method(D_METHOD("refresh_formations"), &BattleManager::refresh_formations);
	ClassDB::bind_method(D_METHOD("update_dynamic_back_rows"), &BattleManager::update_dynamic_back_rows);
	ClassDB::bind_method(D_METHOD("get_front_row_for_team", "team"), &BattleManager::get_front_row_for_team);
	ClassDB::bind_method(
			D_METHOD("set_troop_battle_rules", "victory_condition", "victory_target_slots", "turn_limit_result", "turn_limit_turns"),
			&BattleManager::set_troop_battle_rules);
	ClassDB::bind_method(D_METHOD("clear_troop_battle_rules"), &BattleManager::clear_troop_battle_rules);
	ClassDB::bind_method(D_METHOD("get_troop_victory_condition"), &BattleManager::get_troop_victory_condition);
	ClassDB::bind_method(D_METHOD("get_troop_victory_target_slots"), &BattleManager::get_troop_victory_target_slots);
	ClassDB::bind_method(D_METHOD("get_troop_turn_limit_result"), &BattleManager::get_troop_turn_limit_result);
	ClassDB::bind_method(D_METHOD("get_troop_turn_limit_turns"), &BattleManager::get_troop_turn_limit_turns);
	ClassDB::bind_method(D_METHOD("set_current_troop_id", "troop_id"), &BattleManager::set_current_troop_id);
	ClassDB::bind_method(D_METHOD("get_current_troop_id"), &BattleManager::get_current_troop_id);
	ClassDB::bind_method(D_METHOD("get_chain_battle_count"), &BattleManager::get_chain_battle_count);
	ClassDB::bind_method(D_METHOD("has_pending_chain_battle"), &BattleManager::has_pending_chain_battle);
	ClassDB::bind_method(D_METHOD("get_pending_chain_info"), &BattleManager::get_pending_chain_info);
	ClassDB::bind_method(D_METHOD("proceed_to_chain_battle", "next_troop_id"), &BattleManager::proceed_to_chain_battle);
	ClassDB::bind_method(D_METHOD("get_summon_count_for_tag", "tag"), &BattleManager::get_summon_count_for_tag);
	ClassDB::bind_method(D_METHOD("can_summon_battler_id", "battler_id"), &BattleManager::can_summon_battler_id);
	ClassDB::bind_method(D_METHOD("get_active_battle_field_status"), &BattleManager::get_active_battle_field_status);
	ClassDB::bind_method(D_METHOD("get_active_battle_field_id"), &BattleManager::get_active_battle_field_id);
	ClassDB::bind_method(D_METHOD("get_active_battle_field_name"), &BattleManager::get_active_battle_field_name);
	ClassDB::bind_method(D_METHOD("get_active_battle_field_turns"), &BattleManager::get_active_battle_field_turns);
	ClassDB::bind_method(
			D_METHOD("set_battle_field_by_event", "status", "turns"),
			&BattleManager::set_battle_field_by_event,
			DEFVAL(-1));
	ClassDB::bind_method(D_METHOD("clear_battle_field"), &BattleManager::clear_battle_field);
	ClassDB::bind_method(D_METHOD("get_battle_exp_rate_modifier"), &BattleManager::get_battle_exp_rate_modifier);
	ClassDB::bind_method(D_METHOD("get_battle_gold_rate_modifier"), &BattleManager::get_battle_gold_rate_modifier);
	ClassDB::bind_method(D_METHOD("get_battle_drop_rate_modifier"), &BattleManager::get_battle_drop_rate_modifier);
	ClassDB::bind_method(
			D_METHOD("set_event_reward_rate_multipliers", "exp_mult", "gold_mult", "drop_mult"),
			&BattleManager::set_event_reward_rate_multipliers);
	ClassDB::bind_method(D_METHOD("get_event_exp_rate_multiplier"), &BattleManager::get_event_exp_rate_multiplier);
	ClassDB::bind_method(D_METHOD("get_event_gold_rate_multiplier"), &BattleManager::get_event_gold_rate_multiplier);
	ClassDB::bind_method(D_METHOD("get_event_drop_rate_multiplier"), &BattleManager::get_event_drop_rate_multiplier);
	ClassDB::bind_method(D_METHOD("get_pending_loot_items"), &BattleManager::get_pending_loot_items);
	ClassDB::bind_method(D_METHOD("get_pending_loot_equipments"), &BattleManager::get_pending_loot_equipments);
	ClassDB::bind_method(D_METHOD("get_reserved_skills"), &BattleManager::get_reserved_skills);
	ClassDB::bind_method(D_METHOD("get_action_chain_depth"), &BattleManager::get_action_chain_depth);
	ClassDB::bind_method(D_METHOD("get_max_action_chain_depth"), &BattleManager::get_max_action_chain_depth);

	ClassDB::bind_method(D_METHOD("set_party_resources", "gold", "inventory", "enforce"), &BattleManager::set_party_resources, DEFVAL(true));
	ClassDB::bind_method(D_METHOD("set_party_equipments", "equipments"), &BattleManager::set_party_equipments);
	ClassDB::bind_method(D_METHOD("get_party_equipments"), &BattleManager::get_party_equipments);
	ClassDB::bind_method(D_METHOD("get_party_gold"), &BattleManager::get_party_gold);
	ClassDB::bind_method(D_METHOD("get_party_inventory"), &BattleManager::get_party_inventory);
	ClassDB::bind_method(D_METHOD("clear_party_resources"), &BattleManager::clear_party_resources);
	ClassDB::bind_method(D_METHOD("set_runtime_flags", "flags"), &BattleManager::set_runtime_flags);
	ClassDB::bind_method(D_METHOD("get_runtime_flags"), &BattleManager::get_runtime_flags);
	ClassDB::bind_method(D_METHOD("set_runtime_int_vars", "vars"), &BattleManager::set_runtime_int_vars);
	ClassDB::bind_method(D_METHOD("get_runtime_int_vars"), &BattleManager::get_runtime_int_vars);
	ClassDB::bind_method(D_METHOD("set_runtime_float_vars", "vars"), &BattleManager::set_runtime_float_vars);
	ClassDB::bind_method(D_METHOD("get_runtime_float_vars"), &BattleManager::get_runtime_float_vars);
	ClassDB::bind_method(D_METHOD("get_active_covers"), &BattleManager::get_active_covers);

	ADD_GROUP("Databases", "");

	ClassDB::bind_method(D_METHOD("set_skill_database", "database"), &BattleManager::set_skill_database);
	ClassDB::bind_method(D_METHOD("get_skill_database"), &BattleManager::get_skill_database);
	ADD_PROPERTY(
			PropertyInfo(Variant::OBJECT, "skill_database", PROPERTY_HINT_RESOURCE_TYPE, "SkillDatabase"),
			"set_skill_database",
			"get_skill_database");

	ClassDB::bind_method(D_METHOD("set_battler_database", "database"), &BattleManager::set_battler_database);
	ClassDB::bind_method(D_METHOD("get_battler_database"), &BattleManager::get_battler_database);
	ADD_PROPERTY(
			PropertyInfo(Variant::OBJECT, "battler_database", PROPERTY_HINT_RESOURCE_TYPE, "BattlerDatabase"),
			"set_battler_database",
			"get_battler_database");

	ClassDB::bind_method(D_METHOD("set_element_database", "database"), &BattleManager::set_element_database);
	ClassDB::bind_method(D_METHOD("get_element_database"), &BattleManager::get_element_database);
	ADD_PROPERTY(
			PropertyInfo(Variant::OBJECT, "element_database", PROPERTY_HINT_RESOURCE_TYPE, "ElementDatabase"),
			"set_element_database",
			"get_element_database");

	ClassDB::bind_method(D_METHOD("set_status_effect_database", "database"), &BattleManager::set_status_effect_database);
	ClassDB::bind_method(D_METHOD("get_status_effect_database"), &BattleManager::get_status_effect_database);
	ADD_PROPERTY(
			PropertyInfo(Variant::OBJECT, "status_effect_database", PROPERTY_HINT_RESOURCE_TYPE, "StatusEffectDatabase"),
			"set_status_effect_database",
			"get_status_effect_database");

	ClassDB::bind_method(D_METHOD("set_game_system_database", "database"), &BattleManager::set_game_system_database);
	ClassDB::bind_method(D_METHOD("get_game_system_database"), &BattleManager::get_game_system_database);
	ADD_PROPERTY(
			PropertyInfo(Variant::OBJECT, "game_system_database", PROPERTY_HINT_RESOURCE_TYPE, "GameSystemDatabase"),
			"set_game_system_database",
			"get_game_system_database");

	ClassDB::bind_method(D_METHOD("set_condition_database", "database"), &BattleManager::set_condition_database);
	ClassDB::bind_method(D_METHOD("get_condition_database"), &BattleManager::get_condition_database);
	ADD_PROPERTY(
			PropertyInfo(Variant::OBJECT, "condition_database", PROPERTY_HINT_RESOURCE_TYPE, "ConditionDatabase"),
			"set_condition_database",
			"get_condition_database");

	ClassDB::bind_method(D_METHOD("set_tag_condition_database", "database"), &BattleManager::set_tag_condition_database);
	ClassDB::bind_method(D_METHOD("get_tag_condition_database"), &BattleManager::get_tag_condition_database);
	ADD_PROPERTY(
			PropertyInfo(Variant::OBJECT, "tag_condition_database", PROPERTY_HINT_RESOURCE_TYPE, "TagConditionDatabase"),
			"set_tag_condition_database",
			"get_tag_condition_database");

	ClassDB::bind_method(D_METHOD("set_equipment_database", "database"), &BattleManager::set_equipment_database);
	ClassDB::bind_method(D_METHOD("get_equipment_database"), &BattleManager::get_equipment_database);
	ADD_PROPERTY(
			PropertyInfo(Variant::OBJECT, "equipment_database", PROPERTY_HINT_RESOURCE_TYPE, "EquipmentDatabase"),
			"set_equipment_database",
			"get_equipment_database");

	ClassDB::bind_method(D_METHOD("set_equipment_slot_database", "database"), &BattleManager::set_equipment_slot_database);
	ClassDB::bind_method(D_METHOD("get_equipment_slot_database"), &BattleManager::get_equipment_slot_database);
	ADD_PROPERTY(
			PropertyInfo(Variant::OBJECT, "equipment_slot_database", PROPERTY_HINT_RESOURCE_TYPE, "EquipmentSlotDatabase"),
			"set_equipment_slot_database",
			"get_equipment_slot_database");

	ClassDB::bind_method(D_METHOD("set_enemy_troop_database", "database"), &BattleManager::set_enemy_troop_database);
	ClassDB::bind_method(D_METHOD("get_enemy_troop_database"), &BattleManager::get_enemy_troop_database);
	ADD_PROPERTY(
			PropertyInfo(Variant::OBJECT, "enemy_troop_database", PROPERTY_HINT_RESOURCE_TYPE, "EnemyTroopDatabase"),
			"set_enemy_troop_database",
			"get_enemy_troop_database");

	ClassDB::bind_method(D_METHOD("set_battle_difficulty_database", "database"), &BattleManager::set_battle_difficulty_database);
	ClassDB::bind_method(D_METHOD("get_battle_difficulty_database"), &BattleManager::get_battle_difficulty_database);
	ADD_PROPERTY(
			PropertyInfo(Variant::OBJECT, "battle_difficulty_database", PROPERTY_HINT_RESOURCE_TYPE, "BattleDifficultyDatabase"),
			"set_battle_difficulty_database",
			"get_battle_difficulty_database");

	ClassDB::bind_method(D_METHOD("set_current_difficulty_id", "difficulty_id"), &BattleManager::set_current_difficulty_id);
	ClassDB::bind_method(D_METHOD("get_current_difficulty_id"), &BattleManager::get_current_difficulty_id);
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "current_difficulty_id"), "set_current_difficulty_id", "get_current_difficulty_id");
	ClassDB::bind_method(D_METHOD("get_active_battle_difficulty"), &BattleManager::get_active_battle_difficulty);
	ClassDB::bind_method(D_METHOD("apply_post_battle_difficulty_recovery"), &BattleManager::apply_post_battle_difficulty_recovery);

	ClassDB::bind_method(D_METHOD("set_icon_set_database", "database"), &BattleManager::set_icon_set_database);
	ClassDB::bind_method(D_METHOD("get_icon_set_database"), &BattleManager::get_icon_set_database);
	ADD_PROPERTY(
			PropertyInfo(Variant::OBJECT, "icon_set_database", PROPERTY_HINT_RESOURCE_TYPE, "IconSetDatabase"),
			"set_icon_set_database",
			"get_icon_set_database");

	ClassDB::bind_method(D_METHOD("set_animation_set_database", "database"), &BattleManager::set_animation_set_database);
	ClassDB::bind_method(D_METHOD("get_animation_set_database"), &BattleManager::get_animation_set_database);
	ADD_PROPERTY(
			PropertyInfo(Variant::OBJECT, "animation_set_database", PROPERTY_HINT_RESOURCE_TYPE, "AnimationSetDatabase"),
			"set_animation_set_database",
			"get_animation_set_database");

	ClassDB::bind_method(D_METHOD("set_animation_part_database", "database"), &BattleManager::set_animation_part_database);
	ClassDB::bind_method(D_METHOD("get_animation_part_database"), &BattleManager::get_animation_part_database);
	ADD_PROPERTY(
			PropertyInfo(Variant::OBJECT, "animation_part_database", PROPERTY_HINT_RESOURCE_TYPE, "AnimationPartDatabase"),
			"set_animation_part_database",
			"get_animation_part_database");

	ClassDB::bind_method(D_METHOD("apply_game_system_settings"), &BattleManager::apply_game_system_settings);
	ClassDB::bind_method(D_METHOD("is_skill_visible_for_battler", "battler_id", "skill"), &BattleManager::is_skill_visible_for_battler);
	ClassDB::bind_method(D_METHOD("can_battler_use_skill", "battler_id", "skill"), &BattleManager::can_battler_use_skill);

	// 操作メソッド
	ClassDB::bind_method(D_METHOD("set_random_seed", "seed"), &BattleManager::set_random_seed);
	ClassDB::bind_method(D_METHOD("start_battle", "party", "enemies"), &BattleManager::start_battle);
	ClassDB::bind_method(D_METHOD("start_battle_by_ids", "party_ids", "enemy_ids"), &BattleManager::start_battle_by_ids);
	ClassDB::bind_method(D_METHOD("start_battle_with_party_states", "party_states", "enemies"), &BattleManager::start_battle_with_party_states);
	ClassDB::bind_method(D_METHOD("reset_battle"), &BattleManager::reset_battle);
	ClassDB::bind_method(D_METHOD("submit_action", "action"), &BattleManager::submit_action);
	ClassDB::bind_method(D_METHOD("execute_enemy_ai_turn", "actor_id"), &BattleManager::execute_enemy_ai_turn);
	ClassDB::bind_method(D_METHOD("attempt_escape", "actor_id"), &BattleManager::attempt_escape, DEFVAL(-1));
	ClassDB::bind_method(D_METHOD("notify_presentation_finished"), &BattleManager::notify_presentation_finished);

	// 戦闘イベントコマンド用API
	ClassDB::bind_method(
			D_METHOD("appear_enemy_by_event", "battler_id", "slot_index_1based"),
			&BattleManager::appear_enemy_by_event,
			DEFVAL(0));
	ClassDB::bind_method(
			D_METHOD("transform_enemy_by_event", "enemy_index_1based", "new_battler_id", "hp_mp_mode"),
			&BattleManager::transform_enemy_by_event,
			DEFVAL(0));
	ClassDB::bind_method(
			D_METHOD("enqueue_forced_action", "actor_team", "actor_index_1based", "skill_id", "target_mode", "target_index_1based", "target_team"),
			&BattleManager::enqueue_forced_action,
			DEFVAL(0),
			DEFVAL(1),
			DEFVAL(-1));
	ClassDB::bind_method(
			D_METHOD("enqueue_forced_action_ex", "actor_team", "actor_index_1based", "action_params"),
			&BattleManager::enqueue_forced_action_ex);
	ClassDB::bind_method(D_METHOD("process_forced_action_if_ready"), &BattleManager::process_forced_action_if_ready);
	ClassDB::bind_method(D_METHOD("get_forced_action_queue_size"), &BattleManager::get_forced_action_queue_size);
	ClassDB::bind_method(D_METHOD("clear_forced_action_queue"), &BattleManager::clear_forced_action_queue);
	ClassDB::bind_method(D_METHOD("get_last_target_id", "actor_id"), &BattleManager::get_last_target_id, DEFVAL(-1));

	// 照会メソッド
	ClassDB::bind_method(D_METHOD("get_current_state"), &BattleManager::get_current_state);
	ClassDB::bind_method(D_METHOD("get_turn_number"), &BattleManager::get_turn_number);
	ClassDB::bind_method(D_METHOD("get_active_actor_id"), &BattleManager::get_active_actor_id);
	ClassDB::bind_method(D_METHOD("get_battler_state", "battler_id"), &BattleManager::get_battler_state);
	ClassDB::bind_method(D_METHOD("get_all_battler_states"), &BattleManager::get_all_battler_states);
	ClassDB::bind_method(D_METHOD("get_alive_battler_ids", "team"), &BattleManager::get_alive_battler_ids);
	ClassDB::bind_method(D_METHOD("choose_auto_battle_action", "actor", "tactic"), &BattleManager::choose_auto_battle_action, DEFVAL(-1));
	ClassDB::bind_static_method("BattleManager", D_METHOD("get_auto_tactic_heal_threshold", "tactic"), &BattleManager::get_auto_tactic_heal_threshold);
	BIND_CONSTANT(AUTO_TACTIC_BALANCED);
	BIND_CONSTANT(AUTO_TACTIC_ATTACK);
	BIND_CONSTANT(AUTO_TACTIC_HEAL);
	BIND_CONSTANT(AUTO_TACTIC_SUPPORT);
	BIND_CONSTANT(AUTO_TACTIC_SAVE);
	ClassDB::bind_method(D_METHOD("get_timeline_preview"), &BattleManager::get_timeline_preview);

	// 定数公開（GDScript 側で BattleManager.BATTLE_MODE_ATB 等として参照可能）
	BIND_CONSTANT(BATTLE_MODE_TURN_BASED);
	BIND_CONSTANT(BATTLE_MODE_ATB);

	BIND_CONSTANT(BATTLE_STATE_IDLE);
	BIND_CONSTANT(BATTLE_STATE_INITIALIZING);
	BIND_CONSTANT(BATTLE_STATE_TURN_START);
	BIND_CONSTANT(BATTLE_STATE_TIMELINE_TICK);
	BIND_CONSTANT(BATTLE_STATE_WAIT_FOR_COMMAND);
	BIND_CONSTANT(BATTLE_STATE_EXECUTE_ACTION);
	BIND_CONSTANT(BATTLE_STATE_WAIT_FOR_PRESENTATION);
	BIND_CONSTANT(BATTLE_STATE_CHECK_BATTLE_END);
	BIND_CONSTANT(BATTLE_STATE_VICTORY);
	BIND_CONSTANT(BATTLE_STATE_DEFEAT);
	BIND_CONSTANT(BATTLE_STATE_ESCAPED);
	BIND_CONSTANT(BATTLE_STATE_DRAW);
	BIND_CONSTANT(BATTLE_STATE_ABORTED);

	BIND_CONSTANT(BATTLE_DEFEAT_ALL_KO);
	BIND_CONSTANT(BATTLE_DEFEAT_LEADER_KO);
	BIND_CONSTANT(TROOP_VICTORY_ALL_ENEMIES);
	BIND_CONSTANT(TROOP_VICTORY_SPECIFIC_ENEMIES);
	BIND_CONSTANT(DEFEAT_EFFECT_NORMAL);
	BIND_CONSTANT(DEFEAT_EFFECT_BOSS);
	BIND_CONSTANT(DEFEAT_EFFECT_INSTANT);
	BIND_CONSTANT(DEFEAT_EFFECT_KEEP);
	BIND_CONSTANT(TROOP_TURN_RESULT_VICTORY);
	BIND_CONSTANT(TROOP_TURN_RESULT_DEFEAT);
	BIND_CONSTANT(TROOP_TURN_RESULT_DRAW);
	BIND_CONSTANT(TROOP_TURN_RESULT_ABORT);
	BIND_CONSTANT(CHAIN_COND_PROBABILITY);
	BIND_CONSTANT(CHAIN_COND_CHAIN_COUNT_LE);
	BIND_CONSTANT(CHAIN_COND_CHAIN_COUNT_GE);
	BIND_CONSTANT(CHAIN_COND_CHAIN_COUNT_MOD);
	BIND_CONSTANT(CHAIN_COND_FLAG_ON);
	BIND_CONSTANT(CHAIN_COND_FLAG_OFF);
	BIND_CONSTANT(CHAIN_COND_TURN_LE);
	BIND_CONSTANT(CHAIN_COND_TURN_GE);
	BIND_CONSTANT(CHAIN_COND_TURN_MOD);

	BIND_CONSTANT(BATTLE_TEAM_PLAYER);
	BIND_CONSTANT(BATTLE_TEAM_ENEMY);

	BIND_CONSTANT(ACTION_TYPE_ENEMY_ESCAPE);
	BIND_CONSTANT(ACTION_TYPE_ENEMY_SUMMON);
	BIND_CONSTANT(ACTION_TYPE_ENEMY_TRANSFORM);
	BIND_CONSTANT(MAX_ACTION_CHAIN_DEPTH);

	BIND_CONSTANT(JAMMER_TRIGGER_ALLY_ATTACK);
	BIND_CONSTANT(JAMMER_TRIGGER_ENEMY_ATTACK);
	BIND_CONSTANT(JAMMER_TRIGGER_ALLY_HEAL);
	BIND_CONSTANT(JAMMER_TRIGGER_ENEMY_HEAL);
	BIND_CONSTANT(JAMMER_TRIGGER_ENEMY_BUFF);
	BIND_CONSTANT(JAMMER_TRIGGER_ENEMY_DEBUFF);
	BIND_CONSTANT(JAMMER_TRIGGER_ENEMY_ITEM);
	BIND_CONSTANT(JAMMER_TRIGGER_BATTLE_START);
	BIND_CONSTANT(JAMMER_TRIGGER_TURN_START);
	BIND_CONSTANT(JAMMER_TRIGGER_TURN_END);
	BIND_CONSTANT(JAMMER_TRIGGER_SELF_TAKE_DAMAGE);
	BIND_CONSTANT(JAMMER_TRIGGER_SELF_EVADE);
	BIND_CONSTANT(JAMMER_TRIGGER_SELF_GUARD);
	BIND_CONSTANT(JAMMER_TRIGGER_SELF_DEAL_DAMAGE);
	BIND_CONSTANT(JAMMER_TRIGGER_SELF_DEAL_CRITICAL);
	BIND_CONSTANT(JAMMER_TRIGGER_SELF_DEFEATED);
	BIND_CONSTANT(JAMMER_TRIGGER_ALLY_DEFEATED);
	BIND_CONSTANT(JAMMER_TRIGGER_ENEMY_DEFEATED);
	BIND_CONSTANT(JAMMER_ELEMENT_ANY);
	BIND_CONSTANT(JAMMER_ELEMENT_PHYSICAL_ALL);
	BIND_CONSTANT(JAMMER_ELEMENT_MAGIC_ALL);
	BIND_CONSTANT(JAMMER_ELEMENT_SPECIFIC);
	BIND_CONSTANT(JAMMER_STAT_OWNER);
	BIND_CONSTANT(JAMMER_STAT_SUBJECT);

	BIND_CONSTANT(PREEMPTIVE_MODE_NONE);
	BIND_CONSTANT(PREEMPTIVE_MODE_RANDOM);
	BIND_CONSTANT(PREEMPTIVE_MODE_FORCE_PREEMPTIVE);
	BIND_CONSTANT(PREEMPTIVE_MODE_FORCE_SURPRISE);

	BIND_CONSTANT(INITIATIVE_NORMAL);
	BIND_CONSTANT(INITIATIVE_PREEMPTIVE);
	BIND_CONSTANT(INITIATIVE_SURPRISE);

	// Signal 定義（Godot UI・演出層との疎結合インターフェース）
	ADD_SIGNAL(MethodInfo("battle_started", PropertyInfo(Variant::INT, "mode")));
	ADD_SIGNAL(MethodInfo(
			"battle_initiative_determined",
			PropertyInfo(Variant::INT, "initiative"),
			PropertyInfo(Variant::BOOL, "escape_locked")));
	ADD_SIGNAL(MethodInfo(
			"state_changed",
			PropertyInfo(Variant::INT, "old_state"),
			PropertyInfo(Variant::INT, "new_state")));
	ADD_SIGNAL(MethodInfo("turn_started", PropertyInfo(Variant::INT, "turn_number")));
	ADD_SIGNAL(MethodInfo("turn_ended", PropertyInfo(Variant::INT, "turn_number")));
	ADD_SIGNAL(MethodInfo("status_timing_processed", PropertyInfo(Variant::ARRAY, "messages")));
	ADD_SIGNAL(MethodInfo(
			"command_requested",
			PropertyInfo(Variant::INT, "actor_id"),
			PropertyInfo(Variant::OBJECT, "actor_state", PROPERTY_HINT_NONE, "", PROPERTY_USAGE_DEFAULT, "BattlerState")));
	ADD_SIGNAL(MethodInfo("action_starting", PropertyInfo(Variant::DICTIONARY, "action_info")));
	ADD_SIGNAL(MethodInfo("action_executed", PropertyInfo(Variant::DICTIONARY, "result")));
	ADD_SIGNAL(MethodInfo(
			"battler_knocked_out",
			PropertyInfo(Variant::INT, "battler_id"),
			PropertyInfo(Variant::OBJECT, "state", PROPERTY_HINT_NONE, "", PROPERTY_USAGE_DEFAULT, "BattlerState")));
	ADD_SIGNAL(MethodInfo(
			"battler_status_changed",
			PropertyInfo(Variant::INT, "battler_id"),
			PropertyInfo(Variant::OBJECT, "state", PROPERTY_HINT_NONE, "", PROPERTY_USAGE_DEFAULT, "BattlerState")));
	ADD_SIGNAL(MethodInfo(
			"atb_updated",
			PropertyInfo(Variant::PACKED_INT32_ARRAY, "battler_ids"),
			PropertyInfo(Variant::PACKED_FLOAT64_ARRAY, "gauges")));
	ADD_SIGNAL(MethodInfo("experience_awarded", PropertyInfo(Variant::DICTIONARY, "summary")));
	ADD_SIGNAL(MethodInfo("chain_battle_triggered", PropertyInfo(Variant::DICTIONARY, "chain_info")));
	ADD_SIGNAL(MethodInfo("chain_battle_ended", PropertyInfo(Variant::STRING, "chain_end_common_event_id")));
	ADD_SIGNAL(MethodInfo("battle_ended", PropertyInfo(Variant::INT, "result_state")));
}

void BattleManager::change_state(int32_t p_new_state) {
	if (current_state == p_new_state) {
		return;
	}
	const int32_t old_state = current_state;
	current_state = p_new_state;
	emit_signal("state_changed", old_state, current_state);
}

void BattleManager::reset_alive_tracking() {
	last_known_alive_by_battler.clear();
	for (const auto &b : battlers) {
		if (b.is_valid()) {
			last_known_alive_by_battler[b->get_instance_id()] = b->is_alive();
		}
	}
}

void BattleManager::refresh_alive_tracking_and_emit_ko() {
	std::vector<godot::Ref<BattlerState>> newly_ko;
	for (const auto &b : battlers) {
		if (!b.is_valid()) {
			continue;
		}
		const int32_t bid = b->get_instance_id();
		const bool alive_now = b->is_alive();
		const auto it = last_known_alive_by_battler.find(bid);
		if (it == last_known_alive_by_battler.end()) {
			last_known_alive_by_battler[bid] = alive_now;
		} else {
			if (it->second && !alive_now && !b->is_escaped()) {
				newly_ko.push_back(b);
			}
			it->second = alive_now;
		}
	}
	for (const auto &b : newly_ko) {
		emit_signal("battler_knocked_out", b->get_instance_id(), b);
	}
	update_dynamic_back_rows();
}

void BattleManager::rebuild_timeline() {
	if (battle_mode == BATTLE_MODE_ATB) {
		timeline = std::make_unique<AtbTimeline>();
	} else {
		timeline = std::make_unique<TurnBasedTimeline>();
	}
	if (game_system_database.is_valid()) {
		timeline->set_agility_atb_variance(game_system_database->get_agility_atb_variance());
	}
	timeline->initialize(battlers);
}

godot::TypedArray<SkillData> BattleManager::resolve_skills_for_battler(
		const godot::Ref<BattlerData> &p_data,
		int32_t p_level,
		const godot::PackedStringArray &p_extra_skill_ids,
		const godot::PackedStringArray &p_forgotten_skill_ids) const {
	godot::TypedArray<SkillData> resolved;
	if (!p_data.is_valid()) {
		return resolved;
	}

	auto push_unique_skill = [&resolved, &p_data, &p_forgotten_skill_ids](const godot::Ref<SkillData> &p_skill) {
		if (!p_skill.is_valid()) {
			return;
		}
		if (p_forgotten_skill_ids.has(p_skill->get_skill_id())) {
			return;
		}
		// 敵バトラーの「習得パッシブ」はパッシブスキルのみを解決する（味方側は従来通り変更なし）
		if (!p_data->get_is_ally() && p_skill->get_action_type() != ACTION_TYPE_PASSIVE) {
			return;
		}
		for (int64_t j = 0; j < resolved.size(); ++j) {
			const godot::Ref<SkillData> existing = resolved[j];
			if (existing.is_valid() && existing->get_skill_id() == p_skill->get_skill_id()) {
				return;
			}
		}
		resolved.push_back(p_skill);
	};

	if (skill_database.is_valid()) {
		// 1. 味方用：習得レベル付きスキル (learn_level <= 1 なら常時使用可能)
		if (p_data->get_is_ally()) {
			const godot::TypedArray<SkillLearnEntry> learnable = p_data->get_learnable_skills();
			for (int64_t i = 0; i < learnable.size(); ++i) {
				const godot::Ref<SkillLearnEntry> entry = learnable[i];
				if (!entry.is_valid() || entry->get_skill_id().is_empty()) {
					continue;
				}
				if (entry->get_learn_level() <= 1 || p_level >= entry->get_learn_level()) {
					push_unique_skill(skill_database->get_skill_by_id(entry->get_skill_id()));
				}
			}
		}

		// 2. 敵用（習得パッシブのみ）および味方の旧 skill_ids 後方互換
		const godot::PackedStringArray ids = p_data->get_skill_ids();
		for (int64_t i = 0; i < ids.size(); ++i) {
			push_unique_skill(skill_database->get_skill_by_id(ids[i]));
		}

		// 3. 装備時スキル習得 (granted_skill_ids)
		for (int64_t i = 0; i < p_extra_skill_ids.size(); ++i) {
			push_unique_skill(skill_database->get_skill_by_id(p_extra_skill_ids[i]));
		}
	}

	// 4. BattlerData に直接設定された skills（後方互換）
	const godot::TypedArray<SkillData> direct_skills = p_data->get_skills();
	for (int64_t i = 0; i < direct_skills.size(); ++i) {
		push_unique_skill(direct_skills[i]);
	}

	return resolved;
}

void BattleManager::apply_initial_equipment_and_auto_statuses(
		const godot::Ref<BattlerState> &p_state,
		const godot::Ref<BattlerData> &p_data) {
	if (!p_state.is_valid() || !p_data.is_valid()) {
		return;
	}

	// 0. パッシブ発動条件・動的自動付与状態・属性耐性クランプ用のコンテキストを設定
	p_state->set_condition_context(condition_database, tag_condition_database, std::max(1, turn_number));
	p_state->set_database_context(status_effect_database, element_database);
	p_state->set_equipment_slot_database(equipment_slot_database);
	p_state->set_game_system_database(game_system_database);
	p_state->set_battle_field_status(active_battle_field_status);
	p_state->set_runtime_flags(runtime_flags);
	p_state->set_resolved_skills(
			resolve_skills_for_battler(p_data, p_state->get_level(), godot::PackedStringArray()),
			false);

	// 1. 味方初期装備を装着（EP上限・同時装備禁止箇所・武器スロット解放を考慮し2パスで装着）
	if (p_data->get_is_ally() && equipment_database.is_valid()) {
		const godot::Dictionary init_eq = p_data->get_initial_equipment();
		const godot::Array keys = init_eq.keys();
		std::vector<std::pair<godot::String, godot::Ref<EquipmentData>>> deferred;
		for (int64_t i = 0; i < keys.size(); ++i) {
			const godot::String slot_id = godot::String(keys[i]);
			const godot::String equip_id = godot::String(init_eq[keys[i]]);
			if (slot_id.is_empty() || equip_id.is_empty()) {
				continue;
			}
			const godot::Ref<EquipmentData> eq = equipment_database->get_equipment_by_id(equip_id);
			if (eq.is_valid() && !p_state->equip_item_force(slot_id, eq)) {
				deferred.emplace_back(slot_id, eq);
			}
		}
		// 他装備による武器スロット解放が必要な装備を2パス目で再試行
		for (const auto &item : deferred) {
			p_state->equip_item_force(item.first, item.second);
		}
	}

	// 2. レベル習得スキル + 装備習得スキルを統合設定し、装備・パッシブ補正込みでHP/MP満タン初期化
	p_state->set_resolved_skills(
			resolve_skills_for_battler(p_data, p_state->get_level(), p_state->get_equipment_granted_skill_ids()),
			true);

	// 3. 戦闘開始時状態付与（永続・解除可）および開始時クールタイムを設定
	//    （※パッシブ/装備の自動付与状態は BattlerState の動的永続機構で即時同期するためここでは手動付与しない）
	apply_battle_start_statuses_and_cooldowns(p_state);
}

void BattleManager::apply_battle_start_statuses_and_cooldowns(const godot::Ref<BattlerState> &p_state) {
	if (!p_state.is_valid()) {
		return;
	}
	p_state->set_database_context(status_effect_database, element_database);
	p_state->set_equipment_slot_database(equipment_slot_database);
	p_state->set_runtime_flags(runtime_flags);

	// バトラーの「戦闘開始時状態付与」（持続ターン数は永久 -1、通常の解除・自動解除で解除可能）
	const godot::Ref<BattlerData> src = p_state->get_source_data();
	if (src.is_valid() && status_effect_database.is_valid() && p_state->is_alive()) {
		const godot::PackedStringArray start_ids = src->get_battle_start_status_ids();
		for (int64_t i = 0; i < start_ids.size(); ++i) {
			const godot::Ref<StatusEffectData> st = status_effect_database->get_status_effect_by_id(start_ids[i]);
			if (st.is_valid()) {
				p_state->add_or_refresh_status_effect(st, -1, false);
			}
		}
	}

	// 習得スキルの「開始時クールタイム」をセット（1ターン目からCT適用、1ターン目終了時に1減算）
	const godot::TypedArray<SkillData> skills = p_state->get_skills();
	for (int64_t i = 0; i < skills.size(); ++i) {
		const godot::Ref<SkillData> sk = skills[i];
		if (sk.is_valid() && sk->get_action_type() != ACTION_TYPE_PASSIVE && sk->get_initial_cooldown_turns() > 0) {
			p_state->apply_cooldown(sk->get_skill_id(), sk->get_cooldown_tag(), sk->get_initial_cooldown_turns(), false);
		}
	}
}

void BattleManager::apply_battle_end_status_removals() {
	active_covers.clear();
	clear_battle_field();
	finalize_temp_learned_skills_on_battle_end();
	pending_loot_items.clear();
	pending_loot_equipments.clear();
	for (const auto &b : battlers) {
		if (b.is_valid()) {
			// 戦闘終了時（勝利・逃走・敗北を問わず）に戦闘回数クールタイムを1減算
			b->tick_battle_cooldowns_on_battle_end();
			const godot::PackedStringArray removed = b->remove_statuses_on_battle_end();
			if (!removed.is_empty()) {
				emit_signal("battler_status_changed", b->get_instance_id(), b);
			}
		}
	}
	apply_post_battle_difficulty_recovery();
}

void BattleManager::apply_post_battle_difficulty_recovery() {
	bool do_revive = false;
	bool do_full_hp = false;
	bool do_full_mp = false;
	const godot::Ref<BattleDifficultyData> diff = get_active_battle_difficulty();
	if (diff.is_valid() && diff->get_post_battle_recovery_mode() == BattleDifficultyData::POST_BATTLE_RECOVERY_MODIFIED) {
		do_revive = diff->get_post_battle_revive();
		do_full_hp = diff->get_post_battle_full_hp();
		do_full_mp = diff->get_post_battle_full_mp();
	} else if (game_system_database.is_valid()) {
		// 戦闘難易度で「変更なし」（または難易度未設定）時はシステムDBの「戦闘後回復」を適用
		do_revive = game_system_database->get_post_battle_recover_revive();
		do_full_hp = game_system_database->get_post_battle_recover_hp();
		do_full_mp = game_system_database->get_post_battle_recover_mp();
	}
	if (!do_revive && !do_full_hp && !do_full_mp) {
		return;
	}
	for (const auto &b : battlers) {
		if (!b.is_valid() || b->get_team() != BATTLE_TEAM_PLAYER) {
			continue;
		}
		bool changed = false;
		if (!b->is_alive() && do_revive) {
			b->revive(1);
			changed = true;
		}
		if (b->is_alive()) {
			if (do_full_hp) {
				const int32_t max_hp = b->get_max_hp();
				if (b->get_current_hp() < max_hp) {
					b->apply_heal(max_hp);
					changed = true;
				}
			}
			if (do_full_mp) {
				const int32_t max_mp = b->get_max_mp();
				if (b->get_current_mp() < max_mp) {
					b->apply_mp_change(max_mp);
					changed = true;
				}
			}
		}
		if (changed) {
			emit_signal("battler_status_changed", b->get_instance_id(), b);
		}
	}
}

void BattleManager::notify_battler_atb_reset(int32_t p_battler_id) {
	if (p_battler_id < 0) {
		return;
	}
	// 現在行動中のアクター自身は行動完了時に on_action_completed でリセットされるため、
	// それ以外の行動待機キューに入っているバトラーをタイムラインから除外してゲージ0から再蓄積させる
	if (timeline && p_battler_id != active_actor_id) {
		timeline->on_battler_atb_reset(p_battler_id);
	}
	if (battle_mode == BATTLE_MODE_ATB) {
		emit_atb_update();
	}
}

double BattleManager::get_effective_preemptive_rate() const {
	if (!game_system_database.is_valid()) {
		return 0.0;
	}
	double min_r = std::clamp(game_system_database->get_preemptive_rate_min(), 0.0, 1.0);
	double max_r = std::clamp(game_system_database->get_preemptive_rate_max(), 0.0, 1.0);
	if (min_r > max_r) {
		std::swap(min_r, max_r);
	}
	const double base_rate = std::clamp(game_system_database->get_base_preemptive_rate(), 0.0, 1.0);
	if (base_rate <= 0.0 && min_r <= 0.0) {
		return 0.0;
	}
	const double party_avg = std::max(1.0, get_player_party_average_level());
	const double enemy_avg = std::max(1.0, get_enemy_party_average_level());
	double enemy_bonus_sum = 0.0;
	double ally_preemptive_bonus_sum = 0.0;
	for (const auto &b : battlers) {
		if (!b.is_valid() || !b->is_alive()) {
			continue;
		}
		if (b->get_team() == BATTLE_TEAM_ENEMY) {
			const godot::Ref<BattlerData> src = b->get_source_data();
			if (src.is_valid()) {
				enemy_bonus_sum += src->get_preemptive_rate_bonus();
			}
		} else if (b->get_team() == BATTLE_TEAM_PLAYER) {
			ally_preemptive_bonus_sum += b->get_effective_preemptive_bonus_rate();
		}
	}
	const double enemy_factor = std::max(0.01, 1.0 + enemy_bonus_sum);
	const double ally_factor = std::max(0.0, 1.0 + ally_preemptive_bonus_sum);
	const double rate = base_rate * (party_avg / enemy_avg) / enemy_factor * ally_factor;
	return std::clamp(rate, min_r, max_r);
}

double BattleManager::get_effective_surprise_rate() const {
	if (!game_system_database.is_valid()) {
		return 0.0;
	}
	double min_r = std::clamp(game_system_database->get_surprise_rate_min(), 0.0, 1.0);
	double max_r = std::clamp(game_system_database->get_surprise_rate_max(), 0.0, 1.0);
	if (min_r > max_r) {
		std::swap(min_r, max_r);
	}
	const double base_rate = std::clamp(game_system_database->get_base_surprise_rate(), 0.0, 1.0);
	if (base_rate <= 0.0 && min_r <= 0.0) {
		return 0.0;
	}
	const double party_avg = std::max(1.0, get_player_party_average_level());
	const double enemy_avg = std::max(1.0, get_enemy_party_average_level());
	double enemy_bonus_sum = 0.0;
	double ally_surprise_reduction_sum = 0.0;
	for (const auto &b : battlers) {
		if (!b.is_valid() || !b->is_alive()) {
			continue;
		}
		if (b->get_team() == BATTLE_TEAM_ENEMY) {
			const godot::Ref<BattlerData> src = b->get_source_data();
			if (src.is_valid()) {
				enemy_bonus_sum += src->get_preemptive_rate_bonus();
			}
		} else if (b->get_team() == BATTLE_TEAM_PLAYER) {
			ally_surprise_reduction_sum += b->get_effective_surprise_reduction_rate();
		}
	}
	if (ally_surprise_reduction_sum >= 1.0 - 1e-9) {
		return 0.0;
	}
	const double enemy_factor = std::max(0.0, 1.0 + enemy_bonus_sum);
	const double ally_factor = std::max(0.0, 1.0 - ally_surprise_reduction_sum);
	const double rate = base_rate * (enemy_avg / party_avg) * enemy_factor * ally_factor;
	return std::clamp(rate, min_r, max_r);
}

void BattleManager::evaluate_and_apply_battle_initiative() {
	battle_initiative_result = INITIATIVE_NORMAL;
	surprise_escape_locked = false;

	if (preemptive_mode == PREEMPTIVE_MODE_FORCE_PREEMPTIVE) {
		battle_initiative_result = INITIATIVE_PREEMPTIVE;
	} else if (preemptive_mode == PREEMPTIVE_MODE_FORCE_SURPRISE) {
		battle_initiative_result = INITIATIVE_SURPRISE;
	} else if (preemptive_mode == PREEMPTIVE_MODE_RANDOM) {
		if (game_system_database.is_valid() && game_system_database->get_preemptive_strike_enabled()) {
			const double pre_rate = get_effective_preemptive_rate();
			if (pre_rate > 0.0 && calculator.roll_chance(pre_rate)) {
				battle_initiative_result = INITIATIVE_PREEMPTIVE;
			} else {
				const double sur_rate = get_effective_surprise_rate();
				if (sur_rate > 0.0 && calculator.roll_chance(sur_rate)) {
					battle_initiative_result = INITIATIVE_SURPRISE;
				}
			}
		}
	}

	if (battle_initiative_result == INITIATIVE_PREEMPTIVE) {
		if (battle_mode == BATTLE_MODE_ATB) {
			for (const auto &b : battlers) {
				if (!b.is_valid()) {
					continue;
				}
				if (b->get_team() == BATTLE_TEAM_PLAYER && b->is_alive()) {
					b->set_atb_gauge_full();
				} else {
					b->reset_atb();
				}
			}
			if (timeline) {
				timeline->initialize(battlers);
			}
			emit_atb_update();
		} else if (timeline) {
			timeline->set_first_round_allowed_team(BATTLE_TEAM_PLAYER);
		}
	} else if (battle_initiative_result == INITIATIVE_SURPRISE) {
		if (game_system_database.is_valid() && game_system_database->get_disable_escape_on_surprise()) {
			surprise_escape_locked = true;
		}
		if (battle_mode == BATTLE_MODE_ATB) {
			for (const auto &b : battlers) {
				if (!b.is_valid()) {
					continue;
				}
				if (b->get_team() == BATTLE_TEAM_ENEMY && b->is_alive()) {
					b->set_atb_gauge_full();
				} else {
					b->reset_atb();
				}
			}
			if (timeline) {
				timeline->initialize(battlers);
			}
			emit_atb_update();
		} else if (timeline) {
			timeline->set_first_round_allowed_team(BATTLE_TEAM_ENEMY);
		}
	}
}

godot::Dictionary BattleManager::build_scan_data_for_battler(const godot::Ref<BattlerState> &p_target) const {
	godot::Dictionary data;
	if (!p_target.is_valid()) {
		return data;
	}
	data["battler_id"] = p_target->get_instance_id();
	data["display_name"] = p_target->get_display_name();
	data["level"] = p_target->get_level();
	data["current_hp"] = p_target->get_current_hp();
	data["max_hp"] = p_target->get_max_hp();
	data["current_shield"] = p_target->get_current_shield();
	data["max_shield"] = p_target->get_max_shield();

	godot::Array elem_arr;
	if (element_database.is_valid()) {
		const godot::TypedArray<ElementData> elems = element_database->get_elements();
		for (int64_t i = 0; i < elems.size(); ++i) {
			const godot::Ref<ElementData> el = elems[i];
			if (!el.is_valid() || el->get_element_id().is_empty()) {
				continue;
			}
			const godot::String eid = el->get_element_id();
			const double res = p_target->get_element_resistance(eid);
			const double dmg_mult = p_target->get_element_damage_multiplier(eid);
			godot::Dictionary row;
			row["id"] = eid;
			row["name"] = el->get_display_name().is_empty() ? eid : el->get_display_name();
			row["resistance"] = res;
			row["damage_multiplier"] = dmg_mult;
			elem_arr.push_back(row);
		}
	}
	data["element_resistances"] = elem_arr;

	godot::Array status_arr;
	if (status_effect_database.is_valid()) {
		const godot::TypedArray<StatusEffectData> statuses = status_effect_database->get_status_effects();
		for (int64_t i = 0; i < statuses.size(); ++i) {
			const godot::Ref<StatusEffectData> st = statuses[i];
			if (!st.is_valid() || st->get_status_id().is_empty() || st->get_is_hidden()) {
				continue;
			}
			const godot::String sid = st->get_status_id();
			const double res = p_target->get_status_resistance(sid);
			godot::Dictionary row;
			row["id"] = sid;
			row["name"] = st->get_display_name().is_empty() ? sid : st->get_display_name();
			row["resistance"] = res;
			status_arr.push_back(row);
		}
	}
	data["status_resistances"] = status_arr;
	return data;
}

void BattleManager::rebuild_battler_resolved_skills(const godot::Ref<BattlerState> &p_state, bool p_refill) const {
	if (!p_state.is_valid()) {
		return;
	}
	const godot::Ref<BattlerData> src_data = p_state->get_source_data();
	if (!src_data.is_valid()) {
		return;
	}
	godot::PackedStringArray extra_ids = p_state->get_equipment_granted_skill_ids();
	extra_ids.append_array(p_state->get_extra_learned_skill_ids());
	extra_ids.append_array(p_state->get_temp_learned_skill_ids());
	p_state->set_resolved_skills(
			resolve_skills_for_battler(src_data, p_state->get_level(), extra_ids, p_state->get_forgotten_skill_ids()),
			p_refill);
}

void BattleManager::finalize_temp_learned_skills_on_battle_end() {
	const bool keep_learned = game_system_database.is_valid() && game_system_database->get_keep_learned_skills_after_battle();
	for (const auto &b : battlers) {
		if (!b.is_valid() || b->get_temp_learned_skill_ids().is_empty()) {
			continue;
		}
		if (keep_learned) {
			b->commit_temp_learned_skills();
		} else {
			b->clear_temp_learned_skills();
		}
		rebuild_battler_resolved_skills(b, false);
		emit_signal("battler_status_changed", b->get_instance_id(), b);
	}
}

void BattleManager::record_mimicable_action(
		const godot::Ref<BattlerState> &p_actor,
		const godot::Ref<BattleAction> &p_action) {
	if (!p_actor.is_valid() || !p_action.is_valid()) {
		return;
	}
	const int32_t act_type = p_action->get_action_type();
	if (act_type == ACTION_TYPE_GUARD ||
			act_type == ACTION_TYPE_WAIT ||
			act_type == ACTION_TYPE_ITEM ||
			act_type == ACTION_TYPE_PASSIVE ||
			act_type == ACTION_TYPE_ENEMY_ESCAPE ||
			act_type == ACTION_TYPE_ENEMY_SUMMON ||
			act_type == ACTION_TYPE_ENEMY_TRANSFORM ||
			p_action->get_is_escape_skill() ||
			p_action->is_mimic_skill() ||
			p_action->get_exclude_from_mimic()) {
		return;
	}
	MimicActionRecord rec;
	rec.action = p_action;
	rec.valid = true;
	last_mimicable_action_global = rec;
	last_mimicable_action_by_battler[p_actor->get_instance_id()] = rec;
}

godot::Ref<BattleAction> BattleManager::clone_action_for_derived_cast(
		const godot::Ref<BattleAction> &p_template,
		const godot::Ref<BattlerState> &p_actor,
		const godot::Ref<BattleAction> &p_cost_source,
		const godot::PackedInt32Array &p_preferred_targets) const {
	if (!p_template.is_valid() || !p_actor.is_valid()) {
		return godot::Ref<BattleAction>();
	}
	godot::Ref<BattleAction> copy;
	if (!p_template->get_skill_id().is_empty() && skill_database.is_valid()) {
		const godot::Ref<SkillData> sk = skill_database->get_skill_by_id(p_template->get_skill_id());
		if (sk.is_valid()) {
			copy = sk->to_battle_action(p_actor->get_instance_id(), p_preferred_targets);
		}
	}
	if (!copy.is_valid()) {
		copy.instantiate();
		copy->set_skill_id(p_template->get_skill_id());
		copy->set_action_type(p_template->get_action_type());
		copy->set_damage_type(p_template->get_damage_type());
		copy->set_target_scope(p_template->get_target_scope());
		copy->set_actor_id(p_actor->get_instance_id());
		copy->set_target_ids(p_preferred_targets);
		copy->set_action_name(p_template->get_action_name());
		copy->set_use_message(p_template->get_use_message());
		copy->set_attack_stat_refs(p_template->get_attack_stat_refs());
		copy->set_defense_stat_refs(p_template->get_defense_stat_refs());
		copy->set_attack_power_multiplier(p_template->get_attack_power_multiplier());
		copy->set_defense_power_multiplier(p_template->get_defense_power_multiplier());
		copy->set_base_power(p_template->get_base_power());
		copy->set_current_hp_power_rate(p_template->get_current_hp_power_rate());
		copy->set_max_hp_power_rate(p_template->get_max_hp_power_rate());
		copy->set_hp_damage_consumed_hp_multiplier(p_template->get_hp_damage_consumed_hp_multiplier());
		copy->set_hp_damage_consumed_mp_multiplier(p_template->get_hp_damage_consumed_mp_multiplier());
		copy->set_hp_damage_consumed_tp_multiplier(p_template->get_hp_damage_consumed_tp_multiplier());
		copy->set_hp_damage_consumed_gold_multiplier(p_template->get_hp_damage_consumed_gold_multiplier());
		copy->set_hp_damage_consumed_var_multiplier(p_template->get_hp_damage_consumed_var_multiplier());
		copy->set_hp_effective_condition_id(p_template->get_hp_effective_condition_id());
		copy->set_hp_effective_multiplier(p_template->get_hp_effective_multiplier());
		copy->set_hp_max_damage(p_template->get_hp_max_damage());
		copy->set_hp_damage_variance(p_template->get_hp_damage_variance());
		copy->set_hp_damage_script(p_template->get_hp_damage_script());
		copy->set_mp_attack_power_multiplier(p_template->get_mp_attack_power_multiplier());
		copy->set_mp_defense_power_multiplier(p_template->get_mp_defense_power_multiplier());
		copy->set_mp_base_power(p_template->get_mp_base_power());
		copy->set_current_mp_power_rate(p_template->get_current_mp_power_rate());
		copy->set_max_mp_power_rate(p_template->get_max_mp_power_rate());
		copy->set_mp_damage_consumed_hp_multiplier(p_template->get_mp_damage_consumed_hp_multiplier());
		copy->set_mp_damage_consumed_mp_multiplier(p_template->get_mp_damage_consumed_mp_multiplier());
		copy->set_mp_damage_consumed_tp_multiplier(p_template->get_mp_damage_consumed_tp_multiplier());
		copy->set_mp_damage_consumed_gold_multiplier(p_template->get_mp_damage_consumed_gold_multiplier());
		copy->set_mp_damage_consumed_var_multiplier(p_template->get_mp_damage_consumed_var_multiplier());
		copy->set_mp_effective_condition_id(p_template->get_mp_effective_condition_id());
		copy->set_mp_effective_multiplier(p_template->get_mp_effective_multiplier());
		copy->set_mp_max_damage(p_template->get_mp_max_damage());
		copy->set_mp_damage_variance(p_template->get_mp_damage_variance());
		copy->set_mp_damage_script(p_template->get_mp_damage_script());
		copy->set_tp_attack_power_multiplier(p_template->get_tp_attack_power_multiplier());
		copy->set_tp_defense_power_multiplier(p_template->get_tp_defense_power_multiplier());
		copy->set_tp_base_power(p_template->get_tp_base_power());
		copy->set_current_tp_power_rate(p_template->get_current_tp_power_rate());
		copy->set_max_tp_power_rate(p_template->get_max_tp_power_rate());
		copy->set_tp_damage_consumed_hp_multiplier(p_template->get_tp_damage_consumed_hp_multiplier());
		copy->set_tp_damage_consumed_mp_multiplier(p_template->get_tp_damage_consumed_mp_multiplier());
		copy->set_tp_damage_consumed_tp_multiplier(p_template->get_tp_damage_consumed_tp_multiplier());
		copy->set_tp_damage_consumed_gold_multiplier(p_template->get_tp_damage_consumed_gold_multiplier());
		copy->set_tp_damage_consumed_var_multiplier(p_template->get_tp_damage_consumed_var_multiplier());
		copy->set_tp_effective_condition_id(p_template->get_tp_effective_condition_id());
		copy->set_tp_effective_multiplier(p_template->get_tp_effective_multiplier());
		copy->set_tp_max_damage(p_template->get_tp_max_damage());
		copy->set_tp_damage_variance(p_template->get_tp_damage_variance());
		copy->set_tp_damage_script(p_template->get_tp_damage_script());
		copy->set_tp_gain(p_template->get_tp_gain());
		copy->set_metal_bonus_hp_damage(p_template->get_metal_bonus_hp_damage());
		copy->set_metal_bonus_mp_damage(p_template->get_metal_bonus_mp_damage());
		copy->set_metal_bonus_tp_damage(p_template->get_metal_bonus_tp_damage());
		copy->set_hp_damage_drain_rate(p_template->get_hp_damage_drain_rate());
		copy->set_mp_damage_drain_rate(p_template->get_mp_damage_drain_rate());
		copy->set_tp_damage_drain_rate(p_template->get_tp_damage_drain_rate());
		copy->set_allow_overheal_hp(p_template->get_allow_overheal_hp());
		copy->set_allow_overheal_mp(p_template->get_allow_overheal_mp());
		copy->set_allow_overheal_tp(p_template->get_allow_overheal_tp());
		copy->set_success_rate(p_template->get_success_rate());
		copy->set_affected_by_hit_rate(p_template->get_affected_by_hit_rate());
		copy->set_can_critical(p_template->get_can_critical());
		copy->set_skill_critical_rate(p_template->get_skill_critical_rate());
		copy->set_ignore_evasion(p_template->get_ignore_evasion());
		copy->set_ignore_guard(p_template->get_ignore_guard());
		copy->set_ignore_guard_state(p_template->get_ignore_guard_state());
		copy->set_ignore_self_status_resistance(p_template->get_ignore_self_status_resistance());
		copy->set_exclude_from_jammer(p_template->get_exclude_from_jammer());
		copy->set_damage_rate_override(p_template->get_damage_rate_override());
		copy->set_min_activations(p_template->get_min_activations());
		copy->set_max_activations(p_template->get_max_activations());
		copy->set_extra_activation_skill_type(p_template->get_extra_activation_skill_type());
		copy->set_affected_by_weapon(p_template->get_affected_by_weapon());
		copy->set_repeat_by_weapon_count(p_template->get_repeat_by_weapon_count());
		copy->set_action_priority(p_template->get_action_priority());
		copy->set_reserved_skill_id(p_template->get_reserved_skill_id());
		copy->set_reserved_skill_turns(p_template->get_reserved_skill_turns());
		copy->set_exp_gain_rate_modifier(p_template->get_exp_gain_rate_modifier());
		copy->set_gold_gain_rate_modifier(p_template->get_gold_gain_rate_modifier());
		copy->set_is_escape_skill(p_template->get_is_escape_skill());
		copy->set_clear_actor_remaining_actions(p_template->get_clear_actor_remaining_actions());
		copy->set_battle_field_status_id(p_template->get_battle_field_status_id());
		copy->set_react_on_enemy_defeat(p_template->get_react_on_enemy_defeat());
		copy->set_react_on_weakness(p_template->get_react_on_weakness());
		copy->set_react_on_critical(p_template->get_react_on_critical());
		copy->set_use_cutin(p_template->get_use_cutin());
		copy->set_followup_skill_id(p_template->get_followup_skill_id());
		copy->set_followup_skill_chance(p_template->get_followup_skill_chance());
		copy->set_intimidate_target(p_template->get_intimidate_target());
		copy->set_capture_target(p_template->get_capture_target());
		copy->set_learn_target_skills(p_template->get_learn_target_skills());
		copy->set_eat_target(p_template->get_eat_target());
		copy->set_morph_target_to_item(p_template->get_morph_target_to_item());
		copy->set_drop_rate_modifier(p_template->get_drop_rate_modifier());
		copy->set_steal_trigger_rate(p_template->get_steal_trigger_rate());
		copy->set_steal_success_rate_modifier(p_template->get_steal_success_rate_modifier());
		copy->set_steal_gold_min(p_template->get_steal_gold_min());
		copy->set_steal_gold_max(p_template->get_steal_gold_max());
		copy->set_scan_target(p_template->get_scan_target());
		copy->set_cover_type(p_template->get_cover_type());
		copy->set_cover_turns(p_template->get_cover_turns());
		copy->set_cover_hp_condition_id(p_template->get_cover_hp_condition_id());
		copy->set_cover_min_hp_rate(p_template->get_cover_min_hp_rate());
		copy->set_cover_damage_reduction(p_template->get_cover_damage_reduction());
		copy->set_ignore_target_cover(p_template->get_ignore_target_cover());
		copy->set_element_ids(p_template->get_element_ids());
		copy->set_invert_element_resistance(p_template->get_invert_element_resistance());
		copy->set_random_element_flag(p_template->get_random_element_flag());
		copy->set_ignore_element_resistance_always(p_template->get_ignore_element_resistance_always());
		copy->set_ignore_element_power_bonus(p_template->get_ignore_element_power_bonus());
		copy->set_success_rate_depends_on_element_resistance(p_template->get_success_rate_depends_on_element_resistance());
		copy->set_neutralize_resist_element_ids(p_template->get_neutralize_resist_element_ids());
		copy->set_boost_weakness_element_ids(p_template->get_boost_weakness_element_ids());
		copy->set_skill_tags(p_template->get_skill_tags());
		copy->set_status_inflicts(p_template->get_status_inflicts());
		copy->set_critical_status_inflicts(p_template->get_critical_status_inflicts());
		copy->set_weakness_status_inflicts(p_template->get_weakness_status_inflicts());
		copy->set_status_removes(p_template->get_status_removes());
		copy->set_invalid_if_no_status_removed(p_template->get_invalid_if_no_status_removed());
		copy->set_revive_target(p_template->get_revive_target());
		copy->set_revive_fail_if_alive(p_template->get_revive_fail_if_alive());
		copy->set_revive_status_inflicts(p_template->get_revive_status_inflicts());
		copy->set_self_status_inflicts(p_template->get_self_status_inflicts());
		copy->set_self_status_removes(p_template->get_self_status_removes());
		copy->set_item_learn_skill_ids(p_template->get_item_learn_skill_ids());
		copy->set_item_stat_change_entries(p_template->get_item_stat_change_entries());
		copy->set_aoe_condition_id(p_template->get_aoe_condition_id());
		copy->set_hit_condition_id(p_template->get_hit_condition_id());
		copy->set_reflect_condition_id(p_template->get_reflect_condition_id());
		copy->set_ignore_element_resist_actor_condition_id(p_template->get_ignore_element_resist_actor_condition_id());
		copy->set_ignore_element_resist_target_condition_id(p_template->get_ignore_element_resist_target_condition_id());
		copy->set_ignore_element_weakness_actor_condition_id(p_template->get_ignore_element_weakness_actor_condition_id());
		copy->set_ignore_element_weakness_target_condition_id(p_template->get_ignore_element_weakness_target_condition_id());
		copy->set_ignore_status_resist_actor_condition_id(p_template->get_ignore_status_resist_actor_condition_id());
		copy->set_ignore_status_resist_target_condition_id(p_template->get_ignore_status_resist_target_condition_id());
		copy->set_ignore_status_weakness_actor_condition_id(p_template->get_ignore_status_weakness_actor_condition_id());
		copy->set_ignore_status_weakness_target_condition_id(p_template->get_ignore_status_weakness_target_condition_id());
	}

	// コスト・クールタイムは発動元スキル（ものまね／放つ）側の定義を使用する
	if (p_cost_source.is_valid()) {
		copy->set_hp_cost(p_cost_source->get_hp_cost());
		copy->set_hp_cost_current_rate(p_cost_source->get_hp_cost_current_rate());
		copy->set_hp_cost_max_rate(p_cost_source->get_hp_cost_max_rate());
		copy->set_hp_cost_min(p_cost_source->get_hp_cost_min());
		copy->set_hp_cost_max(p_cost_source->get_hp_cost_max());
		copy->set_mp_cost(p_cost_source->get_mp_cost());
		copy->set_mp_cost_current_rate(p_cost_source->get_mp_cost_current_rate());
		copy->set_mp_cost_max_rate(p_cost_source->get_mp_cost_max_rate());
		copy->set_mp_cost_min(p_cost_source->get_mp_cost_min());
		copy->set_mp_cost_max(p_cost_source->get_mp_cost_max());
		copy->set_tp_cost(p_cost_source->get_tp_cost());
		copy->set_tp_cost_current_rate(p_cost_source->get_tp_cost_current_rate());
		copy->set_tp_cost_max_rate(p_cost_source->get_tp_cost_max_rate());
		copy->set_tp_cost_min(p_cost_source->get_tp_cost_min());
		copy->set_tp_cost_max(p_cost_source->get_tp_cost_max());
		copy->set_gold_cost(p_cost_source->get_gold_cost());
		copy->set_gold_cost_rate(p_cost_source->get_gold_cost_rate());
		copy->set_gold_cost_min(p_cost_source->get_gold_cost_min());
		copy->set_gold_cost_max(p_cost_source->get_gold_cost_max());
		copy->set_item_costs(p_cost_source->get_item_costs());
		copy->set_var_cost_key(p_cost_source->get_var_cost_key());
		copy->set_var_cost(p_cost_source->get_var_cost());
		copy->set_var_cost_rate(p_cost_source->get_var_cost_rate());
		copy->set_var_cost_min(p_cost_source->get_var_cost_min());
		copy->set_var_cost_max(p_cost_source->get_var_cost_max());
		copy->set_cost_reduction_tags(p_cost_source->get_cost_reduction_tags());
		copy->set_ignore_hp_cost_rate(p_cost_source->get_ignore_hp_cost_rate());
		copy->set_ignore_mp_cost_rate(p_cost_source->get_ignore_mp_cost_rate());
		copy->set_ignore_tp_cost_rate(p_cost_source->get_ignore_tp_cost_rate());
		copy->set_cooldown_turns(p_cost_source->get_cooldown_turns());
		copy->set_battle_cooldown(p_cost_source->get_battle_cooldown());
		copy->set_cooldown_tag(p_cost_source->get_cooldown_tag());
		copy->set_use_condition_id(p_cost_source->get_use_condition_id());
	}

	// コピー先のターゲット範囲と指定ターゲットの陣営が矛盾する場合は自動解決に委ねる
	const int32_t copy_scope = copy->get_target_scope();
	const int32_t ally_team = p_actor->get_team();
	const int32_t enemy_team = (ally_team == BATTLE_TEAM_PLAYER) ? BATTLE_TEAM_ENEMY : BATTLE_TEAM_PLAYER;
	godot::PackedInt32Array filtered_targets;
	for (int64_t i = 0; i < p_preferred_targets.size(); ++i) {
		const godot::Ref<BattlerState> t = find_battler_internal(p_preferred_targets[i]);
		if (!t.is_valid()) {
			continue;
		}
		if (copy_scope == TARGET_SCOPE_SINGLE_ALLY || copy_scope == TARGET_SCOPE_SINGLE_ALLY_EXCEPT_SELF) {
			if (t->get_team() == ally_team) {
				filtered_targets.push_back(p_preferred_targets[i]);
			}
		} else if (copy_scope == TARGET_SCOPE_SINGLE_ENEMY ||
				copy_scope == TARGET_SCOPE_SELF_AND_SINGLE_ENEMY ||
				copy_scope == TARGET_SCOPE_ENEMY_ROW ||
				copy_scope == TARGET_SCOPE_ENEMY_COL) {
			if (t->get_team() == enemy_team) {
				filtered_targets.push_back(p_preferred_targets[i]);
			}
		} else {
			filtered_targets.push_back(p_preferred_targets[i]);
		}
	}
	copy->set_target_ids(filtered_targets);
	return copy;
}

godot::String BattleManager::resolve_loot_display_name(int32_t p_reward_kind, const godot::String &p_target_id) const {
	if (p_target_id.is_empty()) {
		return godot::String();
	}
	if (p_reward_kind == DropItemEntry::REWARD_KIND_EQUIPMENT) {
		if (equipment_database.is_valid()) {
			const godot::Ref<EquipmentData> eq = equipment_database->get_equipment_by_id(p_target_id);
			if (eq.is_valid() && !eq->get_display_name().is_empty()) {
				return eq->get_display_name();
			}
		}
	} else {
		if (skill_database.is_valid()) {
			const godot::Ref<SkillData> sk = skill_database->get_skill_by_id(p_target_id);
			if (sk.is_valid() && !sk->get_display_name().is_empty()) {
				return sk->get_display_name();
			}
		}
	}
	return p_target_id;
}

void BattleManager::add_pending_loot(int32_t p_reward_kind, const godot::String &p_target_id, int32_t p_count) {
	if (p_target_id.is_empty() || p_count <= 0) {
		return;
	}
	if (p_reward_kind == DropItemEntry::REWARD_KIND_EQUIPMENT) {
		const int32_t prev = pending_loot_equipments.has(p_target_id) ? static_cast<int32_t>(pending_loot_equipments[p_target_id]) : 0;
		pending_loot_equipments[p_target_id] = prev + p_count;
	} else {
		const int32_t prev = pending_loot_items.has(p_target_id) ? static_cast<int32_t>(pending_loot_items[p_target_id]) : 0;
		pending_loot_items[p_target_id] = prev + p_count;
	}
}

void BattleManager::apply_special_skill_effects(
		const godot::Ref<BattlerState> &p_actor,
		const godot::Ref<BattleAction> &p_action,
		ActionExecutionResult &r_exec_result) {
	if (!p_actor.is_valid() || !p_action.is_valid() || !r_exec_result.succeeded) {
		return;
	}

	// ドロップ率操作（0.0=変化なし、-0.5=50%減少、1.0=2倍）
	if (p_action->get_drop_rate_modifier() != 0.0) {
		battle_drop_rate_modifier += p_action->get_drop_rate_modifier();
	}

	const bool do_intimidate = p_action->get_intimidate_target();
	const bool do_capture = p_action->get_capture_target();
	const bool do_learn = p_action->get_learn_target_skills();
	const bool do_eat = p_action->get_eat_target();
	const bool do_morph = p_action->get_morph_target_to_item();
	const double steal_trigger = p_action->get_steal_trigger_rate();
	const bool do_steal = (steal_trigger > 0.0);
	const int32_t steal_gold_min = p_action->get_steal_gold_min();
	const int32_t steal_gold_max = p_action->get_steal_gold_max();
	const bool do_steal_gold = (p_actor->get_team() == BATTLE_TEAM_ENEMY && (steal_gold_min > 0 || steal_gold_max > 0));
	const bool do_scan = p_action->get_scan_target();

	if (!do_intimidate && !do_capture && !do_learn && !do_eat && !do_morph && !do_steal && !do_steal_gold && !do_scan) {
		return;
	}

	for (auto &effect : r_exec_result.target_results) {
		if (effect.is_missed || effect.is_evaded) {
			continue;
		}
		const godot::Ref<BattlerState> target = find_battler_internal(effect.target_id);
		if (!target.is_valid()) {
			continue;
		}

		// 敵専用：お金を奪う（敵キャラが味方キャラに対して使用した場合のみ有効）
		if (do_steal_gold && target->get_team() == BATTLE_TEAM_PLAYER) {
			const int32_t lo = std::max(0, steal_gold_min);
			const int32_t hi = std::max(lo, steal_gold_max);
			const int32_t rolled = calculator.roll_int_range(lo, hi);
			const int32_t actual = std::min(std::max(0, party_gold), std::max(0, rolled));
			if (actual > 0) {
				party_gold = std::max(0, party_gold - actual);
				p_actor->add_stolen_gold(actual);
				effect.stolen_gold += actual;
				r_exec_result.total_stolen_gold += actual;
			}
		}

		// みやぶる（敵対象かつ「みやぶる禁止」OFFのみ有効。味方対象や禁止ONの敵には無効）
		if (do_scan) {
			const godot::Ref<BattlerData> scan_target_data = target->get_source_data();
			if (target->get_team() != BATTLE_TEAM_ENEMY || (scan_target_data.is_valid() && scan_target_data->get_scan_immune())) {
				effect.scan_failed = true;
			} else {
				effect.scanned = true;
				effect.scan_data = build_scan_data_for_battler(target);
			}
		}

		// 威嚇・捕獲・ラーニング・食べる・盗む・アイテム変化はいずれも敵キャラにのみ有効
		if (target->get_team() != BATTLE_TEAM_ENEMY) {
			continue;
		}
		const godot::Ref<BattlerData> target_data = target->get_source_data();
		if (!target_data.is_valid()) {
			continue;
		}

		// 1. 盗む判定（盗み発生率 > 0、盗む無効OFF、仲間呼び時盗む無効OFF、未盗み済み）
		if (do_steal && !target->is_escaped() && !target_data->get_steal_immune() && !target->is_steal_disabled() && !target->get_has_been_stolen()) {
			if (calculator.roll_chance(steal_trigger)) {
				godot::TypedArray<DropItemEntry> steal_list = target_data->get_steal_items();
				if (steal_list.is_empty()) {
					// フォールバック：未設定時はドロップアイテムを参照
					steal_list = target_data->get_drop_items();
				}
				const double rate_mult = std::max(0.0, 1.0 + p_action->get_steal_success_rate_modifier() + p_actor->get_effective_steal_bonus_rate());
				const int32_t bonus_cnt = p_actor->get_effective_steal_bonus_count();
				for (int64_t i = 0; i < steal_list.size(); ++i) {
					const godot::Ref<DropItemEntry> entry = steal_list[i];
					if (!entry.is_valid() || entry->get_target_id().is_empty()) {
						continue;
					}
					const double p = std::clamp(entry->get_probability() * rate_mult, 0.0, 1.0);
					if (p > 0.0 && calculator.roll_chance(p)) {
						const int32_t qty = 1 + (entry->get_disable_steal_bonus_count() ? 0 : bonus_cnt);
						add_pending_loot(entry->get_reward_kind(), entry->get_target_id(), qty);
						target->set_has_been_stolen(true);
						const godot::String dname = resolve_loot_display_name(entry->get_reward_kind(), entry->get_target_id());
						const godot::String label = (qty > 1) ? (dname + godot::String::utf8("×") + godot::String::num_int64(qty)) : dname;
						effect.stolen_item_names.push_back(label);
						break;
					}
				}
			}
		}

		// 2. スキルラーニング（対象敵のスキルを戦闘中一時習得、ラーニング除外スキルはスキップ）
		if (do_learn && !target->is_escaped()) {
			godot::PackedStringArray candidate_ids;
			auto push_cand = [&](const godot::String &p_sid) {
				const godot::String s = p_sid.strip_edges();
				if (!s.is_empty() && !candidate_ids.has(s)) {
					candidate_ids.push_back(s);
				}
			};
			const godot::TypedArray<SkillData> t_skills = target->get_skills();
			for (int64_t i = 0; i < t_skills.size(); ++i) {
				const godot::Ref<SkillData> sk = t_skills[i];
				if (sk.is_valid()) {
					push_cand(sk->get_skill_id());
				}
			}
			const godot::TypedArray<EnemyActionPattern> patterns = target_data->get_action_patterns();
			for (int64_t i = 0; i < patterns.size(); ++i) {
				const godot::Ref<EnemyActionPattern> pat = patterns[i];
				if (pat.is_valid() && pat->get_action_kind() == EnemyActionPattern::ENEMY_ACTION_SKILL) {
					push_cand(pat->get_skill_id());
				}
			}

			// 発動者が既に習得済みのスキルIDセットを作成
			godot::PackedStringArray owned_ids;
			const godot::TypedArray<SkillData> actor_skills = p_actor->get_skills();
			for (int64_t i = 0; i < actor_skills.size(); ++i) {
				const godot::Ref<SkillData> ask = actor_skills[i];
				if (ask.is_valid()) {
					owned_ids.push_back(ask->get_skill_id());
				}
			}

			bool learned_any = false;
			for (int64_t i = 0; i < candidate_ids.size(); ++i) {
				const godot::String sid = candidate_ids[i];
				if (owned_ids.has(sid) || !skill_database.is_valid()) {
					continue;
				}
				const godot::Ref<SkillData> sk = skill_database->get_skill_by_id(sid);
				if (!sk.is_valid() ||
						sk->get_action_type() == ACTION_TYPE_PASSIVE ||
						sk->get_action_type() == ACTION_TYPE_ITEM ||
						sk->get_exclude_from_skill_learning()) {
					continue;
				}
				if (p_actor->add_temp_learned_skill_id(sid)) {
					owned_ids.push_back(sid);
					effect.learned_skill_names.push_back(sk->get_display_name());
					learned_any = true;
				}
			}
			if (learned_any) {
				rebuild_battler_resolved_skills(p_actor, false);
			}
		}

		// 以下（威嚇・捕獲・食べる・アイテム変化）は対象を戦闘から消去する効果のため生存中のみ判定
		if (!target->is_alive()) {
			continue;
		}

		// 3. 威嚇（敵を強制逃走・報酬なし）
		if (do_intimidate && target->is_alive()) {
			const double eff = target_data->get_intimidate_effectiveness();
			if (eff > 0.0 && calculator.roll_chance(std::clamp(eff, 0.0, 1.0))) {
				target->set_escaped_from_battle(true);
				effect.intimidated = true;
				continue;
			}
		}

		// 4. 捕獲（捕獲スキル設定済みの敵のみ・戦闘から消去・報酬なし・キャラごと上書き保持）
		if (do_capture && target->is_alive()) {
			const godot::String cap_sid = target_data->get_capture_skill_id().strip_edges();
			const double cap_rate = target_data->get_capture_rate();
			if (!cap_sid.is_empty() && cap_rate > 0.0 && skill_database.is_valid()) {
				const godot::Ref<SkillData> cap_sk = skill_database->get_skill_by_id(cap_sid);
				if (cap_sk.is_valid() &&
						cap_sk->get_action_type() != ACTION_TYPE_PASSIVE &&
						cap_sk->get_action_type() != ACTION_TYPE_ITEM) {
					if (calculator.roll_chance(cap_rate)) {
						p_actor->set_captured_skill(cap_sid, target->get_display_name());
						target->set_escaped_from_battle(true);
						effect.captured = true;
						effect.captured_skill_name = cap_sk->get_display_name();
						continue;
					}
				}
			}
		}

		// 5. 食べる（HP割合補正: 100%以上=1倍、10%以下=5倍、線形補間・離脱扱いで報酬なし・食べるスキル永続習得）
		if (do_eat && target->is_alive()) {
			const double base_eat_rate = target_data->get_eat_rate();
			if (base_eat_rate > 0.0) {
				const int32_t mhp = std::max(1, target->get_max_hp());
				const double hp_rate = static_cast<double>(target->get_current_hp()) / static_cast<double>(mhp);
				double hp_mult = 1.0;
				if (hp_rate <= 0.1) {
					hp_mult = 5.0;
				} else if (hp_rate < 1.0) {
					hp_mult = 1.0 + 4.0 * (1.0 - hp_rate) / 0.9;
				}
				const double final_eat_chance = std::clamp(base_eat_rate * hp_mult, 0.0, 1.0);
				if (calculator.roll_chance(final_eat_chance)) {
					target->set_escaped_from_battle(true);
					effect.eaten = true;
					const godot::String eat_sid = target_data->get_eat_skill_id().strip_edges();
					if (!eat_sid.is_empty() && skill_database.is_valid()) {
						const godot::Ref<SkillData> eat_sk = skill_database->get_skill_by_id(eat_sid);
						if (eat_sk.is_valid() &&
								eat_sk->get_action_type() != ACTION_TYPE_PASSIVE &&
								eat_sk->get_action_type() != ACTION_TYPE_ITEM) {
							bool already_owned = false;
							const godot::TypedArray<SkillData> actor_skills = p_actor->get_skills();
							for (int64_t i = 0; i < actor_skills.size(); ++i) {
								const godot::Ref<SkillData> ask = actor_skills[i];
								if (ask.is_valid() && ask->get_skill_id() == eat_sid) {
									already_owned = true;
									break;
								}
							}
							if (!already_owned) {
								p_actor->learn_skill_by_id(eat_sid);
								rebuild_battler_resolved_skills(p_actor, false);
								effect.eaten_learned_skill_name = eat_sk->get_display_name();
							}
						}
					}
					continue;
				}
			}
		}

		// 6. アイテム変化（未設定時はドロップアイテムへフォールバック・戦闘から消去・経験値/金額/通常ドロップ不可・仲間呼び時無効）
		if (do_morph && target->is_alive() && !target->is_item_morph_disabled()) {
			godot::TypedArray<DropItemEntry> morph_list = target_data->get_item_morph_items();
			if (morph_list.is_empty()) {
				morph_list = target_data->get_drop_items();
			}
			for (int64_t i = 0; i < morph_list.size(); ++i) {
				const godot::Ref<DropItemEntry> entry = morph_list[i];
				if (!entry.is_valid() || entry->get_target_id().is_empty()) {
					continue;
				}
				const double p = entry->get_probability();
				if (p > 0.0 && calculator.roll_chance(p)) {
					add_pending_loot(entry->get_reward_kind(), entry->get_target_id(), 1);
					target->set_escaped_from_battle(true);
					effect.morphed_to_item = true;
					effect.morphed_item_name = resolve_loot_display_name(entry->get_reward_kind(), entry->get_target_id());
					break;
				}
			}
		}
	}
}

void BattleManager::roll_victory_drops(
		godot::Dictionary &r_loot_items,
		godot::Dictionary &r_loot_equipments,
		godot::Array &r_loot_display_entries) {
	// まず戦闘中に仮獲得（盗む・アイテム変化）していたアイテム・装備を初期値として引き継ぐ
	r_loot_items = pending_loot_items.duplicate(true);
	r_loot_equipments = pending_loot_equipments.duplicate(true);

	double party_drop_bonus_rate = 0.0;
	int32_t party_bonus_count = 0;
	for (const auto &b : battlers) {
		if (b.is_valid() && b->get_team() == BATTLE_TEAM_PLAYER && b->is_alive()) {
			party_drop_bonus_rate += b->get_effective_drop_rate_bonus_rate();
			party_bonus_count += b->get_effective_steal_bonus_count();
		}
	}
	const double drop_mult = std::max(0.0, 1.0 + party_drop_bonus_rate + battle_drop_rate_modifier) * std::max(0.0, event_drop_rate_multiplier);

	auto add_final_loot = [&](int32_t p_kind, const godot::String &p_id, int32_t p_qty) {
		if (p_id.is_empty() || p_qty <= 0) {
			return;
		}
		if (p_kind == DropItemEntry::REWARD_KIND_EQUIPMENT) {
			const int32_t prev = r_loot_equipments.has(p_id) ? static_cast<int32_t>(r_loot_equipments[p_id]) : 0;
			r_loot_equipments[p_id] = prev + p_qty;
		} else {
			const int32_t prev = r_loot_items.has(p_id) ? static_cast<int32_t>(r_loot_items[p_id]) : 0;
			r_loot_items[p_id] = prev + p_qty;
		}
	};

	auto process_drops_for_enemy = [&](const godot::Ref<BattlerState> &b) {
		if (!b.is_valid() || b->get_team() != BATTLE_TEAM_ENEMY || b->is_escaped() || b->is_drop_disabled()) {
			return;
		}
		const godot::Ref<BattlerData> bdata = b->get_source_data();
		if (!bdata.is_valid()) {
			return;
		}
		const godot::TypedArray<DropItemEntry> drops = bdata->get_drop_items();
		for (int64_t i = 0; i < drops.size(); ++i) {
			const godot::Ref<DropItemEntry> entry = drops[i];
			if (!entry.is_valid() || entry->get_target_id().is_empty()) {
				continue;
			}
			const double p = std::clamp(entry->get_probability() * drop_mult, 0.0, 1.0);
			if (p > 0.0 && calculator.roll_chance(p)) {
				const int32_t qty = 1 + (entry->get_disable_steal_bonus_count() ? 0 : party_bonus_count);
				add_final_loot(entry->get_reward_kind(), entry->get_target_id(), qty);
			}
		}
	};
	for (const auto &b : battlers) {
		process_drops_for_enemy(b);
	}
	for (const auto &b : overwritten_defeated_enemies) {
		process_drops_for_enemy(b);
	}

	// 表示用サマリー配列を構築
	const godot::Array item_keys = r_loot_items.keys();
	for (int64_t i = 0; i < item_keys.size(); ++i) {
		const godot::String iid = godot::String(item_keys[i]);
		const int32_t cnt = static_cast<int32_t>(r_loot_items[iid]);
		if (cnt <= 0) {
			continue;
		}
		godot::Dictionary row;
		row["kind"] = "item";
		row["id"] = iid;
		row["name"] = resolve_loot_display_name(DropItemEntry::REWARD_KIND_ITEM, iid);
		row["count"] = cnt;
		r_loot_display_entries.push_back(row);
	}
	const godot::Array eq_keys = r_loot_equipments.keys();
	for (int64_t i = 0; i < eq_keys.size(); ++i) {
		const godot::String eid = godot::String(eq_keys[i]);
		const int32_t cnt = static_cast<int32_t>(r_loot_equipments[eid]);
		if (cnt <= 0) {
			continue;
		}
		godot::Dictionary row;
		row["kind"] = "equipment";
		row["id"] = eid;
		row["name"] = resolve_loot_display_name(DropItemEntry::REWARD_KIND_EQUIPMENT, eid);
		row["count"] = cnt;
		r_loot_display_entries.push_back(row);
	}
}

godot::String BattleManager::apply_cover_effect_from_action(
		const godot::Ref<BattlerState> &p_actor,
		const godot::Ref<BattleAction> &p_action,
		const std::vector<godot::Ref<BattlerState>> &p_targets) {
	if (!p_actor.is_valid() || !p_action.is_valid()) {
		return godot::String();
	}
	const int32_t ctype = p_action->get_cover_type();
	if (ctype == COVER_TYPE_NONE) {
		return godot::String();
	}

	const int32_t actor_id = p_actor->get_instance_id();
	const int32_t ally_team = p_actor->get_team();
	const int32_t enemy_team = (ally_team == BATTLE_TEAM_PLAYER) ? BATTLE_TEAM_ENEMY : BATTLE_TEAM_PLAYER;
	const int32_t turns = std::max(1, p_action->get_cover_turns());
	const godot::String hp_cond_id = p_action->get_cover_hp_condition_id();
	const double min_hp_rate = p_action->get_cover_min_hp_rate();
	const int32_t dmg_red = p_action->get_cover_damage_reduction();

	auto register_pair = [&](int32_t p_protector_id, int32_t p_protected_id) {
		if (p_protector_id < 0 || p_protected_id < 0 || p_protector_id == p_protected_id) {
			return;
		}
		// 同一ペアがあれば更新
		for (auto &c : active_covers) {
			if (c.protector_id == p_protector_id && c.protected_id == p_protected_id) {
				c.remaining_turns = turns;
				c.just_applied = (p_protector_id == actor_id);
				c.hp_condition_id = hp_cond_id;
				c.min_hp_rate = min_hp_rate;
				c.damage_reduction = dmg_red;
				return;
			}
		}
		ActiveCoverEffect entry;
		entry.protector_id = p_protector_id;
		entry.protected_id = p_protected_id;
		entry.remaining_turns = turns;
		entry.just_applied = (p_protector_id == actor_id);
		entry.hp_condition_id = hp_cond_id;
		entry.min_hp_rate = min_hp_rate;
		entry.damage_reduction = dmg_red;
		active_covers.push_back(entry);
	};

	auto pick_first_target_in_team = [&](int32_t p_team, bool p_exclude_actor) -> godot::Ref<BattlerState> {
		for (const auto &t : p_targets) {
			if (t.is_valid() && t->is_alive() && t->get_team() == p_team && (!p_exclude_actor || t->get_instance_id() != actor_id)) {
				return t;
			}
		}
		const godot::PackedInt32Array raw_ids = p_action->get_target_ids();
		for (int64_t i = 0; i < raw_ids.size(); ++i) {
			const godot::Ref<BattlerState> t = find_battler_internal(raw_ids[i]);
			if (t.is_valid() && t->is_alive() && t->get_team() == p_team && (!p_exclude_actor || t->get_instance_id() != actor_id)) {
				return t;
			}
		}
		for (const auto &b : battlers) {
			if (b.is_valid() && b->is_alive() && b->get_team() == p_team && (!p_exclude_actor || b->get_instance_id() != actor_id)) {
				return b;
			}
		}
		return godot::Ref<BattlerState>();
	};

	switch (ctype) {
		case COVER_TYPE_SELF_COVERS_SINGLE_ALLY: {
			const godot::Ref<BattlerState> ally = pick_first_target_in_team(ally_team, true);
			if (ally.is_valid()) {
				register_pair(actor_id, ally->get_instance_id());
				return p_actor->get_display_name() + godot::String::utf8(" は ") + ally->get_display_name() + godot::String::utf8(" をかばう態勢に入った！");
			}
			break;
		}
		case COVER_TYPE_SELF_COVERS_ALL_ALLIES: {
			bool any = false;
			for (const auto &b : battlers) {
				if (b.is_valid() && b->is_alive() && b->get_team() == ally_team && b->get_instance_id() != actor_id) {
					register_pair(actor_id, b->get_instance_id());
					any = true;
				}
			}
			if (any) {
				return p_actor->get_display_name() + godot::String::utf8(" は味方全体をかばう態勢に入った！");
			}
			break;
		}
		case COVER_TYPE_SINGLE_ALLY_COVERS_SELF: {
			const godot::Ref<BattlerState> ally = pick_first_target_in_team(ally_team, true);
			if (ally.is_valid()) {
				register_pair(ally->get_instance_id(), actor_id);
				return ally->get_display_name() + godot::String::utf8(" は ") + p_actor->get_display_name() + godot::String::utf8(" をかばうことになった！");
			}
			break;
		}
		case COVER_TYPE_SINGLE_ALLY_COVERS_OTHER_ALLIES: {
			const godot::Ref<BattlerState> ally = pick_first_target_in_team(ally_team, true);
			if (ally.is_valid()) {
				const int32_t prot_id = ally->get_instance_id();
				bool any = false;
				for (const auto &b : battlers) {
					if (b.is_valid() && b->is_alive() && b->get_team() == ally_team && b->get_instance_id() != prot_id) {
						register_pair(prot_id, b->get_instance_id());
						any = true;
					}
				}
				if (any) {
					return ally->get_display_name() + godot::String::utf8(" は仲間の盾となってかばうことになった！");
				}
			}
			break;
		}
		case COVER_TYPE_SINGLE_ENEMY_COVERS_SELF: {
			const godot::Ref<BattlerState> enemy = pick_first_target_in_team(enemy_team, false);
			if (enemy.is_valid()) {
				register_pair(enemy->get_instance_id(), actor_id);
				return enemy->get_display_name() + godot::String::utf8(" を盾にして ") + p_actor->get_display_name() + godot::String::utf8(" をかばわせた！");
			}
			break;
		}
		case COVER_TYPE_SINGLE_ENEMY_COVERS_ALL_ALLIES: {
			const godot::Ref<BattlerState> enemy = pick_first_target_in_team(enemy_team, false);
			if (enemy.is_valid()) {
				bool any = false;
				for (const auto &b : battlers) {
					if (b.is_valid() && b->is_alive() && b->get_team() == ally_team) {
						register_pair(enemy->get_instance_id(), b->get_instance_id());
						any = true;
					}
				}
				if (any) {
					return enemy->get_display_name() + godot::String::utf8(" を盾にして味方全体をかばわせた！");
				}
			}
			break;
		}
		default:
			break;
	}
	return godot::String();
}

godot::Ref<BattlerState> BattleManager::resolve_cover_for_target(
		const godot::Ref<BattlerState> &p_orig_target,
		int32_t &r_damage_reduction) const {
	r_damage_reduction = 0;
	if (!p_orig_target.is_valid()) {
		return godot::Ref<BattlerState>();
	}
	const int32_t orig_id = p_orig_target->get_instance_id();
	const godot::Dictionary *flags_ptr = runtime_flags.is_empty() ? nullptr : &runtime_flags;

	for (auto it = active_covers.rbegin(); it != active_covers.rend(); ++it) {
		if (it->protected_id != orig_id || it->remaining_turns <= 0) {
			continue;
		}
		const godot::Ref<BattlerState> protector = find_battler_internal(it->protector_id);
		if (!protector.is_valid() || !protector->is_alive() || protector->get_instance_id() == orig_id) {
			continue;
		}
		// かばう側のHP割合条件チェック
		if (it->min_hp_rate > 0.0) {
			const int32_t max_hp = std::max(1, protector->get_max_hp());
			const double ratio = static_cast<double>(protector->get_current_hp()) / static_cast<double>(max_hp);
			if (ratio + 1e-6 < it->min_hp_rate) {
				continue;
			}
		}
		// かばう側の汎用HP条件チェック
		if (!it->hp_condition_id.is_empty()) {
			if (!condition_database.is_valid()) {
				continue;
			}
			if (!condition_database->evaluate_condition_raw(
						it->hp_condition_id,
						protector.ptr(),
						std::max(1, turn_number),
						tag_condition_database,
						godot::PackedStringArray(),
						flags_ptr)) {
				continue;
			}
		}
		r_damage_reduction = it->damage_reduction;
		return protector;
	}
	return godot::Ref<BattlerState>();
}

void BattleManager::tick_covers_on_actor_turn_end(int32_t p_actor_id) {
	for (auto it = active_covers.begin(); it != active_covers.end();) {
		const godot::Ref<BattlerState> protector = find_battler_internal(it->protector_id);
		if (!protector.is_valid() || !protector->is_alive()) {
			it = active_covers.erase(it);
			continue;
		}
		if (it->protector_id == p_actor_id) {
			if (it->just_applied) {
				it->just_applied = false;
				++it;
				continue;
			}
			--it->remaining_turns;
			if (it->remaining_turns <= 0) {
				it = active_covers.erase(it);
				continue;
			}
		}
		++it;
	}
}

void BattleManager::finish_actor_turn(const godot::Ref<BattlerState> &p_actor, ActionExecutionResult &r_exec_result) {
	if (!p_actor.is_valid()) {
		active_actor_id = -1;
		remaining_actions_for_actor = 0;
		return;
	}
	// 全行動完了時（または行動不能・逃走失敗時）に自動回復/継続ダメージと状態異常ターン経過を実行
	if (p_actor->is_alive()) {
		bool regen_auto_revived = false;
		std::vector<godot::Ref<StatusEffectData>> regen_removed;
		p_actor->apply_turn_end_regeneration_detailed(
				r_exec_result.actor_regen_hp_delta,
				r_exec_result.actor_regen_mp_delta,
				r_exec_result.actor_regen_tp_delta,
				regen_auto_revived,
				regen_removed);
		if (!regen_removed.empty()) {
			calculator.handle_removed_statuses(
					p_actor,
					p_actor,
					regen_removed,
					false,
					status_effect_database,
					r_exec_result.self_applied_status_names,
					r_exec_result.self_applied_status_turns,
					r_exec_result.status_messages,
					regen_auto_revived,
					0);
		}
	}
	if (p_actor->is_alive()) {
		std::vector<godot::Ref<StatusEffectData>> expired_statuses;
		std::vector<godot::String> persist_msgs;
		r_exec_result.expired_modifiers = p_actor->tick_modifiers_on_turn_end_detailed(expired_statuses, persist_msgs);
		for (const auto &pm : persist_msgs) {
			r_exec_result.status_messages.push_back(pm);
		}
		if (!expired_statuses.empty()) {
			bool exp_auto_rev = false;
			calculator.handle_removed_statuses(
					p_actor,
					p_actor,
					expired_statuses,
					false,
					status_effect_database,
					r_exec_result.self_applied_status_names,
					r_exec_result.self_applied_status_turns,
					r_exec_result.status_messages,
					exp_auto_rev,
					0);
		}
		p_actor->tick_cooldowns_on_turn_end();
		// 敵専用：HP自動全回復ターン周期判定（複数回行動でも行動終了時に1のみ加算）
		if (p_actor->get_team() == BATTLE_TEAM_ENEMY && p_actor->is_alive()) {
			bool fh_triggered = false;
			bool fh_blocked = false;
			int32_t fh_amount = 0;
			p_actor->advance_enemy_full_heal_turn(fh_triggered, fh_blocked, fh_amount);
			if (fh_triggered) {
				r_exec_result.enemy_full_heal_triggered = true;
				r_exec_result.enemy_full_heal_amount = fh_amount;
				const godot::Ref<BattlerData> src = p_actor->get_source_data();
				if (src.is_valid()) {
					r_exec_result.enemy_full_heal_animation_set_id = src->get_enemy_full_heal_animation_set_id();
				}
			} else if (fh_blocked) {
				r_exec_result.enemy_full_heal_blocked = true;
			}
		}
	}
	tick_covers_on_actor_turn_end(p_actor->get_instance_id());
	if (timeline) {
		double atb_cost_mult = 1.0;
		if (!actor_performed_real_action_this_turn && game_system_database.is_valid()) {
			// 無行動時消費ATB（0.0基準: 0.5で1.5倍、-0.5で半減）
			atb_cost_mult = std::max(0.0, 1.0 + game_system_database->get_idle_action_atb_cost_modifier());
		}
		timeline->on_action_completed_with_cost(p_actor, atb_cost_mult);
	}
	active_actor_id = -1;
	remaining_actions_for_actor = 0;
	actor_react_count_this_turn = 0;
	actor_performed_real_action_this_turn = false;
	if (battle_mode == BATTLE_MODE_ATB) {
		++atb_turn_action_counter;
	}
}

void BattleManager::emit_action_result_signals(
		const godot::Ref<BattlerState> &p_actor,
		const ActionExecutionResult &p_exec_result,
		const godot::Ref<BattlerState> &p_summoned) {
	emit_signal("action_executed", convert_execution_result_to_dict(p_exec_result));
	if (p_actor.is_valid()) {
		emit_signal("battler_status_changed", p_actor->get_instance_id(), p_actor);
	}
	if (p_summoned.is_valid()) {
		emit_signal("battler_status_changed", p_summoned->get_instance_id(), p_summoned);
	}
	const int32_t actor_id = p_actor.is_valid() ? p_actor->get_instance_id() : -1;
	for (const auto &target_effect : p_exec_result.target_results) {
		if (target_effect.target_id == actor_id) {
			continue;
		}
		const godot::Ref<BattlerState> target_state = find_battler_internal(target_effect.target_id);
		if (target_state.is_valid()) {
			emit_signal("battler_status_changed", target_state->get_instance_id(), target_state);
		}
	}
	refresh_alive_tracking_and_emit_ko();
}

void BattleManager::register_reserved_skill_if_needed(
		const godot::Ref<BattlerState> &p_actor,
		const godot::Ref<BattleAction> &p_action) {
	if (!p_actor.is_valid() || !p_action.is_valid()) {
		return;
	}
	const godot::String res_skill_id = p_action->get_reserved_skill_id().strip_edges();
	const int32_t res_turns = p_action->get_reserved_skill_turns();
	// 0ターン以下または未設定時は予約無効
	if (res_skill_id.is_empty() || res_turns <= 0) {
		return;
	}
	if (skill_database.is_valid() && !skill_database->get_skill_by_id(res_skill_id).is_valid()) {
		return;
	}
	ReservedSkillEntry entry;
	entry.actor_id = p_actor->get_instance_id();
	entry.skill_id = res_skill_id;
	entry.target_ids = p_action->get_target_ids();
	entry.remaining_turns = res_turns;
	reserved_skills.push_back(entry);
}

bool BattleManager::process_followup_queue(
		const godot::Ref<BattlerState> &p_actor,
		const godot::Ref<BattleAction> &p_initial_action,
		const std::vector<godot::Ref<BattlerState>> &p_initial_targets,
		ActionExecutionResult &r_initial_result) {
	if (!p_actor.is_valid() || !p_initial_action.is_valid() || !skill_database.is_valid()) {
		return false;
	}
	if (!p_actor->is_alive() || p_actor->is_escaped()) {
		return false;
	}

	struct QueuedFollowup {
		godot::String skill_id;
		godot::PackedInt32Array target_ids;
		godot::String reason_label;
	};
	std::vector<QueuedFollowup> queue;
	// 武器依存追撃は1個の装備（プロファイルソース）につき1回のみ適用するガード
	std::unordered_set<std::string> triggered_weapon_sources;

	auto enqueue_followups_for_action = [&](const godot::Ref<BattleAction> &p_act, const std::vector<godot::Ref<BattlerState>> &p_tgts) {
		if (!p_act.is_valid() || !p_actor->is_alive() || p_actor->is_escaped()) {
			return;
		}
		godot::PackedInt32Array preferred_targets = p_act->get_target_ids();
		if (preferred_targets.is_empty()) {
			for (const auto &t : p_tgts) {
				if (t.is_valid()) {
					preferred_targets.push_back(t->get_instance_id());
				}
			}
		}

		// 1. スキルの追撃スキル / 追撃率
		const godot::String f_skill_id = p_act->get_followup_skill_id().strip_edges();
		const double f_chance = p_act->get_followup_skill_chance();
		if (!f_skill_id.is_empty() && f_chance > 0.0 && calculator.roll_chance(f_chance)) {
			queue.push_back({ f_skill_id, preferred_targets, godot::String::utf8("追撃") });
		}

		// 2. 武器依存追撃スキル / 武器依存追撃率（1装備につき1回のみ）
		if (p_act->get_affected_by_weapon()) {
			const auto weapon_triggers = p_actor->get_weapon_followup_triggers();
			for (const auto &wt : weapon_triggers) {
				if (triggered_weapon_sources.find(wt.source_key) != triggered_weapon_sources.end()) {
					continue;
				}
				triggered_weapon_sources.insert(wt.source_key);
				if (calculator.roll_chance(wt.chance)) {
					queue.push_back({ wt.skill_id, preferred_targets, godot::String::utf8("武器依存追撃") });
				}
			}
		}
	};

	action_chain_guard.reset(MAX_ACTION_CHAIN_DEPTH);
	enqueue_followups_for_action(p_initial_action, p_initial_targets);

	bool party_escaped_by_followup = false;
	size_t head = 0;
	while (head < queue.size()) {
		if (!p_actor->is_alive() || p_actor->is_escaped()) {
			break;
		}
		if (!has_alive_battler_in_team(BATTLE_TEAM_PLAYER) || !has_alive_battler_in_team(BATTLE_TEAM_ENEMY)) {
			break;
		}

		const QueuedFollowup next_item = queue[head++];
		if (!action_chain_guard.try_enter(next_item.reason_label)) {
			const godot::String err_msg = action_chain_guard.last_error_message;
			godot::UtilityFunctions::push_error(err_msg);
			r_initial_result.chain_limit_exceeded = true;
			r_initial_result.status_messages.push_back(err_msg);
			break;
		}

		const godot::Ref<SkillData> f_skill = skill_database->get_skill_by_id(next_item.skill_id);
		if (!f_skill.is_valid() || f_skill->get_action_type() == ACTION_TYPE_PASSIVE) {
			continue;
		}

		godot::Ref<BattleAction> f_action = f_skill->to_battle_action(p_actor->get_instance_id(), next_item.target_ids);
		if (!f_action.is_valid()) {
			continue;
		}

		ActionExecutionResult f_res;
		f_res.actor_id = p_actor->get_instance_id();
		f_res.action_type = f_action->get_action_type();
		f_res.action_name = f_action->get_action_name();
		f_res.is_followup = true;
		f_res.chain_depth = action_chain_guard.get_depth();

		if (f_action->get_is_escape_skill()) {
			if (p_actor->get_team() == BATTLE_TEAM_ENEMY) {
				p_actor->set_escaped_from_battle(true);
				remaining_actions_for_actor = 0;
				f_res.succeeded = true;
				f_res.actor_escaped = true;
				f_res.use_message = p_actor->get_display_name() + godot::String::utf8(" は逃げ出した！");
				emit_action_result_signals(p_actor, f_res);
				break;
			} else if (can_escape) {
				if (calculator.roll_chance(get_effective_escape_rate())) {
					f_res.succeeded = true;
					f_res.use_message = p_actor->get_display_name() + godot::String::utf8(" は ") + f_action->get_action_name() + godot::String::utf8(" で逃げ出した！");
					emit_action_result_signals(p_actor, f_res);
					party_escaped_by_followup = true;
					break;
				}
				f_res.succeeded = true;
				f_res.escape_failed = true;
				f_res.use_message = p_actor->get_display_name() + godot::String::utf8(" は逃げ出そうとした！しかし逃げられなかった！");
				emit_action_result_signals(p_actor, f_res);
				continue;
			}
			continue;
		}

		bool f_aoe_expanded = false;
		const int32_t f_scope = resolve_effective_scope(p_actor, f_action, f_aoe_expanded);
		const std::vector<godot::Ref<BattlerState>> f_targets = resolve_targets(p_actor, f_action, f_scope);

		ActionExecuteContext f_ctx;
		f_ctx.element_db = element_database;
		f_ctx.skill_db = skill_database;
		f_ctx.system_db = game_system_database;
		f_ctx.formula_int_vars = &runtime_int_vars;
		f_ctx.formula_float_vars = &runtime_float_vars;
		f_ctx.formula_party_gold = party_gold;
		if (enforce_party_resources) {
			f_ctx.party_gold = &party_gold;
			f_ctx.party_inventory = &party_inventory;
			f_ctx.runtime_int_vars = &runtime_int_vars;
		}
		if (!runtime_flags.is_empty()) {
			f_ctx.runtime_flags = &runtime_flags;
		}
		f_ctx.resolve_cover_fn = [this](const godot::Ref<BattlerState> &p_orig, int32_t &r_red) {
			return resolve_cover_for_target(p_orig, r_red);
		};
		f_ctx.on_atb_reset_fn = [this](int32_t p_bid) {
			notify_battler_atb_reset(p_bid);
		};

		f_res = calculator.execute_action(
				p_actor,
				f_action,
				f_targets,
				status_effect_database,
				turn_number,
				condition_database,
				tag_condition_database,
				f_scope,
				f_ctx);
		f_res.aoe_expanded = f_aoe_expanded;
		f_res.is_followup = true;
		f_res.chain_depth = action_chain_guard.get_depth();

		if (f_res.succeeded) {
			battle_exp_rate_modifier += f_action->get_exp_gain_rate_modifier();
			battle_gold_rate_modifier += f_action->get_gold_gain_rate_modifier();
			apply_special_skill_effects(p_actor, f_action, f_res);
			if (f_action->get_cover_type() != COVER_TYPE_NONE) {
				f_res.applied_cover_summary = apply_cover_effect_from_action(p_actor, f_action, f_targets);
			}
			if (f_action->get_clear_actor_remaining_actions()) {
				remaining_actions_for_actor = 0;
			}
			register_reserved_skill_if_needed(p_actor, f_action);
			enqueue_followups_for_action(f_action, f_targets);
		}

		emit_action_result_signals(p_actor, f_res);
	}

	action_chain_guard.reset(MAX_ACTION_CHAIN_DEPTH);
	return party_escaped_by_followup;
}

bool BattleManager::matches_jammer_element_filter(
		const godot::Ref<JammerEntry> &p_jammer,
		const godot::Ref<BattlerState> &p_orig_actor,
		const godot::Ref<BattleAction> &p_orig_action) const {
	if (!p_jammer.is_valid() || !p_orig_action.is_valid()) {
		return false;
	}
	const int32_t mode = p_jammer->get_element_filter_mode();
	if (mode == JAMMER_ELEMENT_ANY) {
		return true;
	}
	if (mode == JAMMER_ELEMENT_PHYSICAL_ALL) {
		return p_orig_action->get_damage_type() == DAMAGE_TYPE_PHYSICAL;
	}
	if (mode == JAMMER_ELEMENT_MAGIC_ALL) {
		return p_orig_action->get_damage_type() == DAMAGE_TYPE_MAGIC;
	}
	if (mode == JAMMER_ELEMENT_SPECIFIC) {
		const godot::String target_elem = p_jammer->get_target_element_id();
		if (target_elem.is_empty()) {
			return false;
		}
		if (p_orig_action->get_element_ids().has(target_elem)) {
			return true;
		}
		if (p_orig_action->get_affected_by_weapon() && p_orig_actor.is_valid()) {
			if (p_orig_actor->get_attack_element_ids().has(target_elem)) {
				return true;
			}
			if (p_orig_actor->get_profile_attack_element_ids().has(target_elem)) {
				return true;
			}
		}
		return false;
	}
	return false;
}

bool BattleManager::evaluate_jammer_condition(
		const godot::Ref<JammerEntry> &p_jammer,
		const godot::Ref<BattlerState> &p_owner,
		const godot::Ref<SkillData> &p_jammer_skill) const {
	if (!p_jammer.is_valid() || !p_owner.is_valid()) {
		return false;
	}
	const godot::String cond_id = p_jammer->get_condition_id();
	if (cond_id.is_empty()) {
		return true;
	}
	if (!condition_database.is_valid()) {
		return false;
	}
	const godot::Dictionary *flags_ptr = runtime_flags.is_empty() ? nullptr : &runtime_flags;
	const godot::PackedStringArray tags = p_jammer_skill.is_valid()
			? p_jammer_skill->get_skill_tags()
			: godot::PackedStringArray();
	return condition_database->evaluate_condition_raw(
			cond_id,
			p_owner.ptr(),
			std::max(1, turn_number),
			tag_condition_database,
			tags,
			flags_ptr);
}

void BattleManager::apply_jammer_self_effects(
		const godot::Ref<BattlerState> &p_owner,
		const godot::Ref<JammerEntry> &p_jammer,
		ActionExecutionResult &r_res) {
	if (!p_owner.is_valid() || !p_jammer.is_valid() || !p_owner->is_alive()) {
		return;
	}
	// 追加効果項目は常に保持者自身の能力値を使用する
	const double owner_max_hp = static_cast<double>(p_owner->get_max_hp());
	const double owner_max_mp = static_cast<double>(p_owner->get_max_mp());
	const double owner_max_tp = static_cast<double>(p_owner->get_max_tp());
	const double owner_lv = static_cast<double>(p_owner->get_level());

	const int32_t heal_hp = static_cast<int32_t>(std::llround(
			p_jammer->get_self_hp_recover_flat()
			+ owner_max_hp * p_jammer->get_self_hp_recover_max_rate()
			+ owner_lv * p_jammer->get_self_hp_recover_level_rate()));
	if (heal_hp > 0) {
		r_res.actor_hp_delta += p_owner->apply_heal(heal_hp);
	}

	const int32_t heal_mp = static_cast<int32_t>(std::llround(
			p_jammer->get_self_mp_recover_flat()
			+ owner_max_mp * p_jammer->get_self_mp_recover_max_rate()
			+ owner_lv * p_jammer->get_self_mp_recover_level_rate()));
	if (heal_mp > 0) {
		r_res.actor_mp_delta += p_owner->apply_mp_change(heal_mp);
	}

	const double heal_tp = p_jammer->get_self_tp_recover_flat()
			+ owner_max_tp * p_jammer->get_self_tp_recover_max_rate()
			+ owner_lv * p_jammer->get_self_tp_recover_level_rate();
	if (heal_tp > 0.0) {
		r_res.actor_tp_delta += p_owner->add_tp(heal_tp);
	}

	if (!p_jammer->get_self_status_removes().is_empty()) {
		bool self_rev = false;
		calculator.apply_status_remove_list(
				p_owner,
				p_owner,
				p_jammer->get_self_status_removes(),
				status_effect_database,
				r_res.self_removed_status_names,
				r_res.self_applied_status_names,
				r_res.self_applied_status_turns,
				r_res.status_messages,
				self_rev);
	}

	if (!p_jammer->get_self_status_inflicts().is_empty()) {
		bool self_rev = false;
		calculator.apply_status_inflict_list(
				p_owner,
				p_owner,
				p_jammer->get_self_status_inflicts(),
				status_effect_database,
				r_res.self_applied_status_names,
				r_res.self_applied_status_turns,
				r_res.status_messages,
				self_rev,
				false,
				false,
				false,
				false,
				0,
				&r_res.self_removed_status_names,
				true /* 状態耐性および弱点を無視して付与 */);
	}
}

bool BattleManager::execute_jammer_action(
		const godot::Ref<BattlerState> &p_owner,
		const godot::Ref<JammerEntry> &p_jammer,
		const godot::PackedInt32Array &p_target_ids,
		const godot::Ref<BattlerState> &p_subject,
		bool p_is_interrupt,
		bool &r_party_escaped,
		bool p_pattern_a,
		bool p_force_fixed_enemy_targets,
		bool p_allow_dead_owner) {
	r_party_escaped = false;
	if (!p_owner.is_valid() || !p_jammer.is_valid()) {
		return false;
	}
	if ((!p_allow_dead_owner && !p_owner->is_alive()) || p_owner->is_escaped()) {
		return false;
	}

	const bool skill_empty = p_jammer->get_skill_id().strip_edges().is_empty();
	const bool has_self_fx = p_jammer->has_self_effects();
	if (skill_empty && !has_self_fx) {
		return false;
	}

	// ジャマー実行中フラグを立て、再帰・連鎖を完全に防止する
	struct ScopedJammerGuard {
		bool *flag;
		explicit ScopedJammerGuard(bool *p_flag) : flag(p_flag) { *flag = true; }
		~ScopedJammerGuard() { *flag = false; }
	};
	ScopedJammerGuard guard(&is_executing_jammer);

	// 発動スキル未設定で追加効果のみ設定されている場合
	if (skill_empty && has_self_fx) {
		godot::String formatted_jammer_msg = p_jammer->get_trigger_message();
		if (!formatted_jammer_msg.is_empty()) {
			const godot::String subj_name = p_subject.is_valid() ? p_subject->get_display_name() : godot::String();
			formatted_jammer_msg = formatted_jammer_msg
					.replace("%1", godot::String())
					.replace("%2", p_owner->get_display_name())
					.replace("%3", subj_name);
		}
		ActionExecutionResult j_res;
		j_res.actor_id = p_owner->get_instance_id();
		j_res.action_type = ACTION_TYPE_WAIT;
		j_res.is_jammer = true;
		j_res.jammer_interrupted = p_is_interrupt;
		j_res.jammer_trigger_type = p_jammer->get_trigger_type();
		j_res.jammer_message = formatted_jammer_msg;
		apply_jammer_self_effects(p_owner, p_jammer, j_res);
		j_res.succeeded = true;
		emit_action_result_signals(p_owner, j_res);
		return true;
	}

	godot::Ref<BattleAction> j_action;
	if (p_jammer->is_normal_attack()) {
		j_action.instantiate();
		j_action->set_skill_id(godot::String(JAMMER_NORMAL_ATTACK_SKILL_ID));
		j_action->set_action_type(ACTION_TYPE_ATTACK);
		j_action->set_damage_type(DAMAGE_TYPE_PHYSICAL);
		j_action->set_target_scope(TARGET_SCOPE_SINGLE_ENEMY);
		j_action->set_actor_id(p_owner->get_instance_id());
		j_action->set_target_ids(p_target_ids);
		j_action->set_affected_by_weapon(true);
		j_action->set_repeat_by_weapon_count(true);
		j_action->set_action_name(godot::String::utf8("通常攻撃"));
		j_action->set_use_message(godot::String::utf8("%2 の %1！"));
		j_action->set_power_multiplier(1.0);
	} else {
		if (!skill_database.is_valid()) {
			return false;
		}
		const godot::Ref<SkillData> j_skill = skill_database->get_skill_by_id(p_jammer->get_skill_id());
		if (!j_skill.is_valid() || j_skill->get_action_type() == ACTION_TYPE_PASSIVE) {
			return false;
		}
		j_action = j_skill->to_battle_action(p_owner->get_instance_id(), p_target_ids);
	}
	if (!j_action.is_valid()) {
		return false;
	}

	// 発動文のフォーマット (%1=スキル名, %2=ジャマー保持者名, %3=対象者名)
	godot::String formatted_jammer_msg = p_jammer->get_trigger_message();
	if (!formatted_jammer_msg.is_empty()) {
		const godot::String subj_name = p_subject.is_valid() ? p_subject->get_display_name() : godot::String();
		formatted_jammer_msg = formatted_jammer_msg
				.replace("%1", j_action->get_action_name())
				.replace("%2", p_owner->get_display_name())
				.replace("%3", subj_name);
	}

	ActionExecutionResult j_res;
	j_res.actor_id = p_owner->get_instance_id();
	j_res.action_type = j_action->get_action_type();
	j_res.skill_id = j_action->get_skill_id();
	j_res.action_name = j_action->get_action_name();
	j_res.is_jammer = true;
	j_res.jammer_interrupted = p_is_interrupt;
	j_res.jammer_trigger_type = p_jammer->get_trigger_type();
	j_res.jammer_message = formatted_jammer_msg;

	if (j_action->get_is_escape_skill()) {
		if (p_owner->get_team() == BATTLE_TEAM_ENEMY) {
			p_owner->set_escaped_from_battle(true);
			j_res.succeeded = true;
			j_res.actor_escaped = true;
			j_res.use_message = p_owner->get_display_name() + godot::String::utf8(" は逃げ出した！");
			apply_jammer_self_effects(p_owner, p_jammer, j_res);
			emit_action_result_signals(p_owner, j_res);
			return true;
		} else if (can_escape) {
			if (calculator.roll_chance(get_effective_escape_rate())) {
				j_res.succeeded = true;
				j_res.use_message = p_owner->get_display_name() + godot::String::utf8(" は ") + j_action->get_action_name() + godot::String::utf8(" で逃げ出した！");
				apply_jammer_self_effects(p_owner, p_jammer, j_res);
				emit_action_result_signals(p_owner, j_res);
				r_party_escaped = true;
				return true;
			}
			j_res.succeeded = true;
			j_res.escape_failed = true;
			j_res.use_message = p_owner->get_display_name() + godot::String::utf8(" は逃げ出そうとした！しかし逃げられなかった！");
			apply_jammer_self_effects(p_owner, p_jammer, j_res);
			emit_action_result_signals(p_owner, j_res);
			return true;
		}
		return false;
	}

	bool j_aoe_expanded = false;
	int32_t j_scope = p_force_fixed_enemy_targets
			? TARGET_SCOPE_SINGLE_ENEMY
			: resolve_effective_scope(p_owner, j_action, j_aoe_expanded);

	if (p_pattern_a) {
		// パターンA（DB設定準拠）：単体対象の場合は対象陣営からランダム1体を選出
		const int32_t owner_team = p_owner->get_team();
		const int32_t opponent_team = (owner_team == BATTLE_TEAM_PLAYER) ? BATTLE_TEAM_ENEMY : BATTLE_TEAM_PLAYER;
		const int32_t owner_id = p_owner->get_instance_id();
		const bool allow_dead = (j_action->get_action_type() == ACTION_TYPE_HEAL && j_action->get_revive_target());
		auto pick_random_id = [this](const std::vector<int32_t> &cands) -> int32_t {
			if (cands.empty()) {
				return -1;
			}
			const int32_t idx = calculator.roll_int_range(0, static_cast<int32_t>(cands.size()) - 1);
			return cands[idx];
		};
		std::vector<int32_t> cands;
		if (j_scope == TARGET_SCOPE_SINGLE_ENEMY ||
				j_scope == TARGET_SCOPE_SELF_AND_SINGLE_ENEMY ||
				j_scope == TARGET_SCOPE_ENEMY_ROW ||
				j_scope == TARGET_SCOPE_ENEMY_COL) {
			for (const auto &b : battlers) {
				if (b.is_valid() && !b->is_escaped() && b->is_alive() && b->get_team() == opponent_team) {
					cands.push_back(b->get_instance_id());
				}
			}
		} else if (j_scope == TARGET_SCOPE_SINGLE_ALLY) {
			for (const auto &b : battlers) {
				if (b.is_valid() && !b->is_escaped() && (allow_dead || b->is_alive()) && b->get_team() == owner_team) {
					cands.push_back(b->get_instance_id());
				}
			}
		} else if (j_scope == TARGET_SCOPE_SINGLE_ALLY_EXCEPT_SELF) {
			for (const auto &b : battlers) {
				if (b.is_valid() && !b->is_escaped() && (allow_dead || b->is_alive()) && b->get_team() == owner_team && b->get_instance_id() != owner_id) {
					cands.push_back(b->get_instance_id());
				}
			}
		}
		if (!cands.empty()) {
			godot::PackedInt32Array rand_ids;
			rand_ids.push_back(pick_random_id(cands));
			j_action->set_target_ids(rand_ids);
		}
	}

	const std::vector<godot::Ref<BattlerState>> j_targets = resolve_targets(p_owner, j_action, j_scope);

	ActionExecuteContext j_ctx;
	j_ctx.element_db = element_database;
	j_ctx.skill_db = skill_database;
	j_ctx.system_db = game_system_database;
	j_ctx.formula_int_vars = &runtime_int_vars;
	j_ctx.formula_float_vars = &runtime_float_vars;
	j_ctx.formula_party_gold = party_gold;
	j_ctx.allow_dead_actor = p_allow_dead_owner;
	if (enforce_party_resources) {
		j_ctx.party_gold = &party_gold;
		j_ctx.party_inventory = &party_inventory;
		j_ctx.runtime_int_vars = &runtime_int_vars;
	}
	if (!runtime_flags.is_empty()) {
		j_ctx.runtime_flags = &runtime_flags;
	}
	if (p_jammer->get_stat_source() == JAMMER_STAT_SUBJECT && p_subject.is_valid()) {
		j_ctx.stat_override_battler = p_subject;
	}
	j_ctx.resolve_cover_fn = [this](const godot::Ref<BattlerState> &p_orig, int32_t &r_red) {
		return resolve_cover_for_target(p_orig, r_red);
	};
	j_ctx.on_atb_reset_fn = [this](int32_t p_bid) {
		notify_battler_atb_reset(p_bid);
	};

	j_res = calculator.execute_action(
			p_owner,
			j_action,
			j_targets,
			status_effect_database,
			turn_number,
			condition_database,
			tag_condition_database,
			j_scope,
			j_ctx);
	j_res.aoe_expanded = j_aoe_expanded;
	j_res.is_jammer = true;
	j_res.jammer_interrupted = p_is_interrupt;
	j_res.jammer_trigger_type = p_jammer->get_trigger_type();
	j_res.jammer_message = formatted_jammer_msg;

	if (j_res.succeeded) {
		battle_exp_rate_modifier += j_action->get_exp_gain_rate_modifier();
		battle_gold_rate_modifier += j_action->get_gold_gain_rate_modifier();
		apply_special_skill_effects(p_owner, j_action, j_res);
		if (j_action->get_cover_type() != COVER_TYPE_NONE) {
			j_res.applied_cover_summary = apply_cover_effect_from_action(p_owner, j_action, j_targets);
		}
		register_reserved_skill_if_needed(p_owner, j_action);
		apply_jammer_self_effects(p_owner, p_jammer, j_res);
	}

	emit_action_result_signals(p_owner, j_res);
	return j_res.succeeded;
}

bool BattleManager::process_timing_jammers(int32_t p_trigger_type) {
	if (is_executing_jammer) {
		return false;
	}
	bool party_escaped_by_jammer = false;
	const std::vector<godot::Ref<BattlerState>> owners = battlers;
	for (const auto &owner : owners) {
		if (!has_alive_battler_in_team(BATTLE_TEAM_PLAYER) || !has_alive_battler_in_team(BATTLE_TEAM_ENEMY)) {
			break;
		}
		if (!owner.is_valid() || !owner->is_alive() || owner->is_escaped()) {
			continue;
		}
		const std::vector<godot::Ref<JammerEntry>> jammers = owner->collect_active_jammers();
		for (const auto &jammer : jammers) {
			if (!has_alive_battler_in_team(BATTLE_TEAM_PLAYER) || !has_alive_battler_in_team(BATTLE_TEAM_ENEMY)) {
				break;
			}
			if (!owner->is_alive() || owner->is_escaped()) {
				break;
			}
			if (!jammer.is_valid() || jammer->get_trigger_type() != p_trigger_type) {
				continue;
			}
			// タイミング系トリガーには元アクションがないため、属性フィルタは「条件なし」のみ一致とする
			if (jammer->get_element_filter_mode() != JAMMER_ELEMENT_ANY) {
				continue;
			}
			godot::Ref<SkillData> j_skill;
			if (!jammer->get_skill_id().strip_edges().is_empty() && !jammer->is_normal_attack()) {
				if (!skill_database.is_valid()) {
					continue;
				}
				j_skill = skill_database->get_skill_by_id(jammer->get_skill_id());
				if (!j_skill.is_valid() || j_skill->get_action_type() == ACTION_TYPE_PASSIVE) {
					continue;
				}
			} else if (!jammer->is_normal_attack() && !jammer->has_self_effects()) {
				continue;
			}
			if (!evaluate_jammer_condition(jammer, owner, j_skill)) {
				continue;
			}
			if (!calculator.roll_chance(jammer->get_trigger_rate())) {
				continue;
			}
			bool escaped_here = false;
			godot::PackedInt32Array empty_ids;
			execute_jammer_action(owner, jammer, empty_ids, owner, false, escaped_here, true /* pattern_a */, false, false);
			if (escaped_here) {
				party_escaped_by_jammer = true;
				break;
			}
		}
		if (party_escaped_by_jammer) {
			break;
		}
	}
	return party_escaped_by_jammer;
}

bool BattleManager::process_interrupt_jammers(
		const godot::Ref<BattlerState> &p_orig_actor,
		const godot::Ref<BattleAction> &p_orig_action,
		const std::vector<godot::Ref<BattlerState>> &p_orig_targets,
		bool &r_party_escaped) {
	r_party_escaped = false;
	if (is_executing_jammer || !p_orig_actor.is_valid() || !p_orig_action.is_valid()) {
		return false;
	}
	if (p_orig_action->get_exclude_from_jammer()) {
		return false;
	}

	const int32_t act_type = p_orig_action->get_action_type();
	const bool is_attack_action = (act_type == ACTION_TYPE_ATTACK ||
			act_type == ACTION_TYPE_SKILL_PHYSICAL ||
			act_type == ACTION_TYPE_SKILL_MAGIC);
	const bool is_item_action = (act_type == ACTION_TYPE_ITEM);
	if (!is_attack_action && !is_item_action) {
		return false;
	}

	const int32_t orig_actor_id = p_orig_actor->get_instance_id();
	const int32_t orig_actor_team = p_orig_actor->get_team();

	// 登録順・ID順で決定論的に走査し、最初に発動した割り込み処理の時点で元の行動をキャンセル済みとして終了する
	const std::vector<godot::Ref<BattlerState>> owners = battlers;
	for (const auto &owner : owners) {
		if (!owner.is_valid() || !owner->is_alive() || owner->is_escaped()) {
			continue;
		}
		if (owner->get_team() == orig_actor_team) {
			continue;
		}
		const int32_t owner_id = owner->get_instance_id();

		bool owner_is_attacked = false;
		if (is_attack_action) {
			for (const auto &t : p_orig_targets) {
				if (t.is_valid() && t->get_instance_id() == owner_id) {
					owner_is_attacked = true;
					break;
				}
			}
		}

		// 評価順: バトラー（共通） → パッシブスキル → 状態異常
		const std::vector<godot::Ref<JammerEntry>> jammers = owner->collect_active_jammers();
		for (const auto &jammer : jammers) {
			if (!jammer.is_valid() || !jammer->is_interrupt_effective()) {
				continue;
			}
			const int32_t trig = jammer->get_trigger_type();
			const bool match = (trig == JAMMER_TRIGGER_ENEMY_ATTACK && is_attack_action && owner_is_attacked) ||
					(trig == JAMMER_TRIGGER_ENEMY_ITEM && is_item_action);
			if (!match) {
				continue;
			}
			if (!matches_jammer_element_filter(jammer, p_orig_actor, p_orig_action)) {
				continue;
			}
			godot::Ref<SkillData> j_skill;
			if (!jammer->is_normal_attack()) {
				if (!skill_database.is_valid()) {
					continue;
				}
				j_skill = skill_database->get_skill_by_id(jammer->get_skill_id());
				if (!j_skill.is_valid() || j_skill->get_action_type() == ACTION_TYPE_PASSIVE) {
					continue;
				}
			}
			if (!evaluate_jammer_condition(jammer, owner, j_skill)) {
				continue;
			}
			if (!calculator.roll_chance(jammer->get_trigger_rate())) {
				continue;
			}

			godot::PackedInt32Array target_ids;
			target_ids.push_back(orig_actor_id);
			if (execute_jammer_action(owner, jammer, target_ids, p_orig_actor, true, r_party_escaped)) {
				return true;
			}
		}
	}
	return false;
}

bool BattleManager::process_post_action_jammers(
		const godot::Ref<BattlerState> &p_orig_actor,
		const godot::Ref<BattleAction> &p_orig_action,
		const std::vector<godot::Ref<BattlerState>> &p_orig_targets,
		const ActionExecutionResult &p_orig_result) {
	if (is_executing_jammer || !p_orig_actor.is_valid() || !p_orig_action.is_valid()) {
		return false;
	}
	if (p_orig_action->get_exclude_from_jammer()) {
		return false;
	}

	const int32_t act_type = p_orig_action->get_action_type();
	const bool is_attack_action = (act_type == ACTION_TYPE_ATTACK ||
			act_type == ACTION_TYPE_SKILL_PHYSICAL ||
			act_type == ACTION_TYPE_SKILL_MAGIC);
	const bool is_heal_action = (act_type == ACTION_TYPE_HEAL);
	const bool is_item_action = (act_type == ACTION_TYPE_ITEM);
	const int32_t orig_actor_id = p_orig_actor->get_instance_id();
	const int32_t orig_actor_team = p_orig_actor->get_team();

	auto push_unique_id = [](godot::PackedInt32Array &r_arr, int32_t p_id) {
		if (p_id >= 0 && !r_arr.has(p_id)) {
			r_arr.push_back(p_id);
		}
	};

	bool party_escaped_by_jammer = false;
	const bool battle_still_ongoing = has_alive_battler_in_team(BATTLE_TEAM_PLAYER) && has_alive_battler_in_team(BATTLE_TEAM_ENEMY);
	const std::vector<godot::Ref<BattlerState>> owners = battlers;
	for (const auto &owner : owners) {
		if (!owner.is_valid() || owner->is_escaped()) {
			continue;
		}
		const int32_t owner_id = owner->get_instance_id();
		const int32_t owner_team = owner->get_team();
		const bool actor_is_ally = (orig_actor_team == owner_team);
		const bool actor_is_enemy = !actor_is_ally;
		const bool owner_alive_initial = owner->is_alive();

		// 評価順: バトラー（共通） → パッシブスキル → 状態異常
		const std::vector<godot::Ref<JammerEntry>> jammers = owner->collect_active_jammers();
		for (const auto &jammer : jammers) {
			if (!jammer.is_valid()) {
				continue;
			}
			// 割り込み有効なジャマーは行動前に判定済みのため行動後には発動させない
			if (jammer->is_interrupt_effective()) {
				continue;
			}

			const int32_t trig = jammer->get_trigger_type();
			const bool is_defeat_trigger = (trig == JAMMER_TRIGGER_SELF_DEFEATED ||
					trig == JAMMER_TRIGGER_ALLY_DEFEATED ||
					trig == JAMMER_TRIGGER_ENEMY_DEFEATED);
			// 勝敗が決した直後は戦闘不能系トリガーのみ評価する
			if (!battle_still_ongoing && !is_defeat_trigger) {
				continue;
			}
			// 自身戦闘不能時のみ、オーナー自身が戦闘不能でも発動を許可する
			if (trig == JAMMER_TRIGGER_SELF_DEFEATED) {
				if (owner_alive_initial) {
					continue;
				}
			} else if (!owner->is_alive()) {
				continue;
			}

			godot::PackedInt32Array target_ids;
			godot::Ref<BattlerState> subject;
			bool use_pattern_a = false;
			bool force_fixed_enemy = false;
			bool allow_dead_owner = false;

			switch (trig) {
				case JAMMER_TRIGGER_ALLY_ATTACK: {
					// 味方が敵を攻撃した時 → 味方が攻撃した敵に対して発動
					if (!is_attack_action || !actor_is_ally) {
						continue;
					}
					for (const auto &t : p_orig_targets) {
						if (t.is_valid() && t->get_team() != owner_team && t->is_alive()) {
							push_unique_id(target_ids, t->get_instance_id());
							if (!subject.is_valid()) {
								subject = t;
							}
						}
					}
					if (target_ids.is_empty()) {
						continue;
					}
					break;
				}
				case JAMMER_TRIGGER_ENEMY_ATTACK: {
					// 敵が自分を攻撃した時 → 攻撃を行った敵に対して発動（非割り込み）
					if (!is_attack_action || !actor_is_enemy) {
						continue;
					}
					bool hit_owner = false;
					for (const auto &t : p_orig_targets) {
						if (t.is_valid() && t->get_instance_id() == owner_id) {
							hit_owner = true;
							break;
						}
					}
					if (!hit_owner) {
						for (const auto &eff : p_orig_result.target_results) {
							if (!eff.is_skill_reflected && eff.target_id == owner_id) {
								hit_owner = true;
								break;
							}
						}
					}
					if (!hit_owner || !p_orig_actor->is_alive()) {
						continue;
					}
					push_unique_id(target_ids, orig_actor_id);
					subject = p_orig_actor;
					break;
				}
				case JAMMER_TRIGGER_ALLY_HEAL: {
					// 味方が味方を回復した時 → 味方が回復した味方に対して発動
					if (!is_heal_action || !actor_is_ally) {
						continue;
					}
					for (const auto &t : p_orig_targets) {
						if (t.is_valid() && t->get_team() == owner_team && t->is_alive()) {
							push_unique_id(target_ids, t->get_instance_id());
							if (!subject.is_valid()) {
								subject = t;
							}
						}
					}
					if (target_ids.is_empty()) {
						continue;
					}
					break;
				}
				case JAMMER_TRIGGER_ENEMY_HEAL: {
					// 敵が敵を回復した時 → 敵が回復させた敵に対して発動
					if (!is_heal_action || !actor_is_enemy) {
						continue;
					}
					for (const auto &t : p_orig_targets) {
						if (t.is_valid() && t->get_team() != owner_team && t->is_alive()) {
							push_unique_id(target_ids, t->get_instance_id());
							if (!subject.is_valid()) {
								subject = t;
							}
						}
					}
					if (target_ids.is_empty()) {
						continue;
					}
					break;
				}
				case JAMMER_TRIGGER_ENEMY_BUFF: {
					// 敵が敵を強化した時（バフ付与） → 敵が強化させた敵に対して発動
					if (!actor_is_enemy) {
						continue;
					}
					for (const auto &eff : p_orig_result.target_results) {
						if (!eff.applied_buff_status) {
							continue;
						}
						const godot::Ref<BattlerState> t = find_battler_internal(eff.target_id);
						if (t.is_valid() && t->get_team() != owner_team && t->is_alive()) {
							push_unique_id(target_ids, t->get_instance_id());
							if (!subject.is_valid()) {
								subject = t;
							}
						}
					}
					if (target_ids.is_empty()) {
						continue;
					}
					break;
				}
				case JAMMER_TRIGGER_ENEMY_DEBUFF: {
					// 敵が味方を弱体した時（デバフ付与） → 敵が弱体させた味方に対して発動
					if (!actor_is_enemy) {
						continue;
					}
					for (const auto &eff : p_orig_result.target_results) {
						if (!eff.applied_debuff_status) {
							continue;
						}
						const godot::Ref<BattlerState> t = find_battler_internal(eff.target_id);
						if (t.is_valid() && t->get_team() == owner_team && t->is_alive()) {
							push_unique_id(target_ids, t->get_instance_id());
							if (!subject.is_valid()) {
								subject = t;
							}
						}
					}
					if (target_ids.is_empty()) {
						continue;
					}
					break;
				}
				case JAMMER_TRIGGER_ENEMY_ITEM: {
					// 敵がアイテムを使用した時 → アイテムを使用した敵に対して発動（非割り込み）
					if (!is_item_action || !actor_is_enemy || !p_orig_actor->is_alive()) {
						continue;
					}
					push_unique_id(target_ids, orig_actor_id);
					subject = p_orig_actor;
					break;
				}
				case JAMMER_TRIGGER_SELF_TAKE_DAMAGE: {
					// 自分が敵からダメージを受けた時 → パターンB（自分を攻撃した敵に固定／対味方無効）
					// ※既存 ENEMY_ATTACK(1) は攻撃対象になった時点で発動（ミス/回避/0ダメでも発動・割り込み可）。
					//   本トリガーは実ダメージ(hp_delta < 0)を受けた時のみ発動する独立トリガー。
					if (!actor_is_enemy || !p_orig_actor->is_alive()) {
						continue;
					}
					bool took_damage = false;
					for (const auto &eff : p_orig_result.target_results) {
						if (!eff.is_skill_reflected && !eff.is_missed && !eff.is_evaded && eff.target_id == owner_id && eff.hp_delta < 0) {
							took_damage = true;
							break;
						}
					}
					if (!took_damage) {
						continue;
					}
					push_unique_id(target_ids, orig_actor_id);
					subject = p_orig_actor;
					force_fixed_enemy = true;
					break;
				}
				case JAMMER_TRIGGER_SELF_EVADE: {
					// 自分が敵の攻撃を回避した時 → パターンB（自分を攻撃した敵に固定／対味方無効）
					if (!actor_is_enemy || !p_orig_actor->is_alive()) {
						continue;
					}
					bool evaded = false;
					for (const auto &eff : p_orig_result.target_results) {
						if (!eff.is_skill_reflected && eff.is_evaded && eff.target_id == owner_id) {
							evaded = true;
							break;
						}
					}
					if (!evaded) {
						continue;
					}
					push_unique_id(target_ids, orig_actor_id);
					subject = p_orig_actor;
					force_fixed_enemy = true;
					break;
				}
				case JAMMER_TRIGGER_SELF_GUARD: {
					// 自分が敵の攻撃をガードした時 → パターンB（自分を攻撃した敵に固定／対味方無効）
					if (!actor_is_enemy || !p_orig_actor->is_alive()) {
						continue;
					}
					bool guarded = false;
					for (const auto &eff : p_orig_result.target_results) {
						if (!eff.is_skill_reflected && !eff.is_missed && !eff.is_evaded && (eff.is_guarded || eff.is_passive_guard) && eff.target_id == owner_id) {
							guarded = true;
							break;
						}
					}
					if (!guarded) {
						continue;
					}
					push_unique_id(target_ids, orig_actor_id);
					subject = p_orig_actor;
					force_fixed_enemy = true;
					break;
				}
				case JAMMER_TRIGGER_SELF_DEAL_DAMAGE: {
					// 自分が敵にダメージを与えた時 → パターンB（自分が攻撃した敵に固定／対味方無効）
					// ※既存 ALLY_ATTACK(0) は味方全員の攻撃アクションで発動（ミス/回避/0ダメでも発動）。
					//   本トリガーは自分自身の行動で実際に敵へHPダメージを与えた時のみ発動する独立トリガー。
					if (orig_actor_id != owner_id) {
						continue;
					}
					for (const auto &eff : p_orig_result.target_results) {
						if (eff.is_skill_reflected || eff.is_missed || eff.is_evaded || eff.hp_delta >= 0) {
							continue;
						}
						const godot::Ref<BattlerState> t = find_battler_internal(eff.target_id);
						if (t.is_valid() && t->get_team() != owner_team && t->is_alive()) {
							push_unique_id(target_ids, t->get_instance_id());
							if (!subject.is_valid()) {
								subject = t;
							}
						}
					}
					if (target_ids.is_empty()) {
						continue;
					}
					force_fixed_enemy = true;
					break;
				}
				case JAMMER_TRIGGER_SELF_DEAL_CRITICAL: {
					// 自分が敵にクリティカルダメージを与えた時 → パターンB（自分が攻撃した敵に固定／対味方無効）
					if (orig_actor_id != owner_id) {
						continue;
					}
					for (const auto &eff : p_orig_result.target_results) {
						if (eff.is_skill_reflected || eff.is_missed || eff.is_evaded || !eff.is_critical || eff.hp_delta >= 0) {
							continue;
						}
						const godot::Ref<BattlerState> t = find_battler_internal(eff.target_id);
						if (t.is_valid() && t->get_team() != owner_team && t->is_alive()) {
							push_unique_id(target_ids, t->get_instance_id());
							if (!subject.is_valid()) {
								subject = t;
							}
						}
					}
					if (target_ids.is_empty()) {
						continue;
					}
					force_fixed_enemy = true;
					break;
				}
				case JAMMER_TRIGGER_SELF_DEFEATED: {
					// 自身が敵によって戦闘不能になった時 → パターンB（とどめをさした敵に固定／対味方無効）
					if (!actor_is_enemy || !p_orig_actor->is_alive()) {
						continue;
					}
					bool self_defeated = false;
					for (const auto &eff : p_orig_result.target_results) {
						if (!eff.is_skill_reflected && eff.target_id == owner_id && eff.defeated) {
							self_defeated = true;
							break;
						}
					}
					if (!self_defeated) {
						continue;
					}
					push_unique_id(target_ids, orig_actor_id);
					subject = p_orig_actor;
					force_fixed_enemy = true;
					allow_dead_owner = true;
					break;
				}
				case JAMMER_TRIGGER_ALLY_DEFEATED: {
					// 自分の味方が敵によって戦闘不能にされた時 → パターンB（とどめをさした敵に固定／対味方無効）
					if (!actor_is_enemy || !p_orig_actor->is_alive()) {
						continue;
					}
					bool ally_defeated = false;
					for (const auto &eff : p_orig_result.target_results) {
						if (eff.is_skill_reflected || !eff.defeated || eff.target_id == owner_id) {
							continue;
						}
						const godot::Ref<BattlerState> t = find_battler_internal(eff.target_id);
						if (t.is_valid() && t->get_team() == owner_team) {
							ally_defeated = true;
							break;
						}
					}
					if (!ally_defeated) {
						continue;
					}
					push_unique_id(target_ids, orig_actor_id);
					subject = p_orig_actor;
					force_fixed_enemy = true;
					break;
				}
				case JAMMER_TRIGGER_ENEMY_DEFEATED: {
					// 自分または味方の誰かが敵を戦闘不能にさせた時（※敵同士は不発動） → パターンA（DB設定準拠）
					if (!actor_is_ally) {
						continue;
					}
					bool enemy_defeated = false;
					for (const auto &eff : p_orig_result.target_results) {
						if (eff.is_skill_reflected || !eff.defeated) {
							continue;
						}
						const godot::Ref<BattlerState> t = find_battler_internal(eff.target_id);
						if (t.is_valid() && t->get_team() != owner_team) {
							enemy_defeated = true;
							if (!subject.is_valid()) {
								subject = t;
							}
						}
					}
					if (!enemy_defeated) {
						continue;
					}
					use_pattern_a = true;
					break;
				}
				default:
					continue;
			}

			if (!matches_jammer_element_filter(jammer, p_orig_actor, p_orig_action)) {
				continue;
			}
			godot::Ref<SkillData> j_skill;
			if (!jammer->get_skill_id().strip_edges().is_empty() && !jammer->is_normal_attack()) {
				if (!skill_database.is_valid()) {
					continue;
				}
				j_skill = skill_database->get_skill_by_id(jammer->get_skill_id());
				if (!j_skill.is_valid() || j_skill->get_action_type() == ACTION_TYPE_PASSIVE) {
					continue;
				}
			} else if (!jammer->is_normal_attack() && !jammer->has_self_effects()) {
				continue;
			}
			if (!evaluate_jammer_condition(jammer, owner, j_skill)) {
				continue;
			}
			if (!calculator.roll_chance(jammer->get_trigger_rate())) {
				continue;
			}

			bool escaped_here = false;
			execute_jammer_action(owner, jammer, target_ids, subject, false, escaped_here, use_pattern_a, force_fixed_enemy, allow_dead_owner);
			if (escaped_here) {
				party_escaped_by_jammer = true;
				break;
			}
		}
		if (party_escaped_by_jammer) {
			break;
		}
	}
	return party_escaped_by_jammer;
}

void BattleManager::process_reserved_skills_on_turn_start() {
	if (reserved_skills.empty() || !skill_database.is_valid()) {
		return;
	}
	std::vector<ReservedSkillEntry> due;
	std::vector<ReservedSkillEntry> remaining;
	remaining.reserve(reserved_skills.size());

	for (auto entry : reserved_skills) {
		--entry.remaining_turns;
		if (entry.remaining_turns <= 0) {
			due.push_back(entry);
		} else {
			remaining.push_back(entry);
		}
	}
	reserved_skills = std::move(remaining);

	for (const auto &entry : due) {
		if (!has_alive_battler_in_team(BATTLE_TEAM_PLAYER) || !has_alive_battler_in_team(BATTLE_TEAM_ENEMY)) {
			break;
		}
		const godot::Ref<BattlerState> actor = find_battler_internal(entry.actor_id);
		if (!actor.is_valid() || !actor->is_alive() || actor->is_escaped()) {
			continue;
		}
		const godot::Ref<SkillData> skill = skill_database->get_skill_by_id(entry.skill_id);
		if (!skill.is_valid() || skill->get_action_type() == ACTION_TYPE_PASSIVE) {
			continue;
		}
		godot::Ref<BattleAction> res_action = skill->to_battle_action(actor->get_instance_id(), entry.target_ids);
		if (!res_action.is_valid()) {
			continue;
		}

		ActionExecutionResult res_exec;
		res_exec.actor_id = actor->get_instance_id();
		res_exec.action_type = res_action->get_action_type();
		res_exec.action_name = res_action->get_action_name();
		res_exec.is_reserved_trigger = true;

		if (res_action->get_is_escape_skill()) {
			if (actor->get_team() == BATTLE_TEAM_ENEMY) {
				actor->set_escaped_from_battle(true);
				res_exec.succeeded = true;
				res_exec.actor_escaped = true;
				res_exec.use_message = actor->get_display_name() + godot::String::utf8(" は逃げ出した！");
				emit_action_result_signals(actor, res_exec);
			} else if (can_escape && calculator.roll_chance(get_effective_escape_rate())) {
				res_exec.succeeded = true;
				res_exec.use_message = actor->get_display_name() + godot::String::utf8(" は予約スキルで逃げ出した！");
				emit_action_result_signals(actor, res_exec);
				apply_battle_end_status_removals();
				active_actor_id = -1;
				remaining_actions_for_actor = 0;
				change_state(BATTLE_STATE_ESCAPED);
				emit_signal("battle_ended", BATTLE_STATE_ESCAPED);
				return;
			}
			continue;
		}

		bool aoe_expanded = false;
		const int32_t eff_scope = resolve_effective_scope(actor, res_action, aoe_expanded);
		const std::vector<godot::Ref<BattlerState>> targets = resolve_targets(actor, res_action, eff_scope);

		ActionExecuteContext exec_ctx;
		exec_ctx.element_db = element_database;
		exec_ctx.skill_db = skill_database;
		exec_ctx.system_db = game_system_database;
		exec_ctx.formula_int_vars = &runtime_int_vars;
		exec_ctx.formula_float_vars = &runtime_float_vars;
		exec_ctx.formula_party_gold = party_gold;
		if (enforce_party_resources) {
			exec_ctx.party_gold = &party_gold;
			exec_ctx.party_inventory = &party_inventory;
			exec_ctx.runtime_int_vars = &runtime_int_vars;
		}
		if (!runtime_flags.is_empty()) {
			exec_ctx.runtime_flags = &runtime_flags;
		}
		exec_ctx.resolve_cover_fn = [this](const godot::Ref<BattlerState> &p_orig, int32_t &r_red) {
			return resolve_cover_for_target(p_orig, r_red);
		};
		exec_ctx.on_atb_reset_fn = [this](int32_t p_bid) {
			notify_battler_atb_reset(p_bid);
		};

		res_exec = calculator.execute_action(
				actor,
				res_action,
				targets,
				status_effect_database,
				turn_number,
				condition_database,
				tag_condition_database,
				eff_scope,
				exec_ctx);
		res_exec.aoe_expanded = aoe_expanded;
		res_exec.is_reserved_trigger = true;

		if (res_exec.succeeded) {
			battle_exp_rate_modifier += res_action->get_exp_gain_rate_modifier();
			battle_gold_rate_modifier += res_action->get_gold_gain_rate_modifier();
			apply_special_skill_effects(actor, res_action, res_exec);
			if (res_action->get_cover_type() != COVER_TYPE_NONE) {
				res_exec.applied_cover_summary = apply_cover_effect_from_action(actor, res_action, targets);
			}
			register_reserved_skill_if_needed(actor, res_action);
		}

		emit_action_result_signals(actor, res_exec);

		if (res_exec.succeeded) {
			ActionExecutionResult dummy_followup_holder;
			if (process_followup_queue(actor, res_action, targets, dummy_followup_holder)) {
				apply_battle_end_status_removals();
				active_actor_id = -1;
				remaining_actions_for_actor = 0;
				change_state(BATTLE_STATE_ESCAPED);
				emit_signal("battle_ended", BATTLE_STATE_ESCAPED);
				return;
			}
		}
	}
}

int32_t BattleManager::find_first_free_enemy_troop_slot() const {
	const int32_t slot_limit = std::clamp(max_enemy_count, 1, EnemyTroopData::MAX_TROOP_ENEMIES);
	bool has_alive[EnemyTroopData::MAX_TROOP_ENEMIES] = {};
	bool has_ko[EnemyTroopData::MAX_TROOP_ENEMIES] = {};
	for (const auto &b : battlers) {
		if (!b.is_valid() || b->get_team() != BATTLE_TEAM_ENEMY || b->is_escaped() || b->is_overwritten_by_summon()) {
			continue;
		}
		const int32_t sidx = b->get_troop_slot_index();
		if (sidx < 0 || sidx >= EnemyTroopData::MAX_TROOP_ENEMIES) {
			continue;
		}
		if (b->is_alive()) {
			has_alive[sidx] = true;
		} else {
			has_ko[sidx] = true;
		}
	}
	// 優先度1: 空いている敵スロット（未配置・または逃走済みのみのスロット）
	for (int32_t i = 0; i < slot_limit; ++i) {
		if (!has_alive[i] && !has_ko[i]) {
			return i;
		}
	}
	// 優先度2: 戦闘不能の敵がいる敵スロット（生存中の敵がいるスロットは上書きしない）
	for (int32_t i = 0; i < slot_limit; ++i) {
		if (!has_alive[i] && has_ko[i]) {
			return i;
		}
	}
	return -1;
}

void BattleManager::remove_ko_enemies_in_slot_for_overwrite(int32_t p_slot_index) {
	if (p_slot_index < 0 || p_slot_index >= EnemyTroopData::MAX_TROOP_ENEMIES) {
		return;
	}
	auto it = battlers.begin();
	while (it != battlers.end()) {
		const godot::Ref<BattlerState> &b = *it;
		if (b.is_valid() &&
				b->get_team() == BATTLE_TEAM_ENEMY &&
				!b->is_alive() &&
				!b->is_escaped() &&
				b->get_troop_slot_index() == p_slot_index) {
			// 上書き前の戦闘不能個体は完全に置換・消滅扱いとし、蘇生対象に残らないようにする
			b->set_overwritten_by_summon(true);
			overwritten_defeated_enemies.push_back(b);
			const int32_t old_id = b->get_instance_id();
			last_known_alive_by_battler.erase(old_id);
			last_mimicable_action_by_battler.erase(old_id);
			it = battlers.erase(it);
		} else {
			++it;
		}
	}
}

godot::Ref<BattlerState> BattleManager::find_battler_internal(int32_t p_battler_id) const {
	for (const auto &battler : battlers) {
		if (battler.is_valid() && battler->get_instance_id() == p_battler_id) {
			return battler;
		}
	}
	return godot::Ref<BattlerState>();
}

int32_t BattleManager::resolve_effective_scope(
		const godot::Ref<BattlerState> &p_actor,
		const godot::Ref<BattleAction> &p_action,
		bool &r_aoe_expanded) const {
	r_aoe_expanded = false;
	if (!p_action.is_valid()) {
		return TARGET_SCOPE_SINGLE_ENEMY;
	}
	int32_t scope = p_action->get_target_scope();
	const godot::String aoe_cond_id = p_action->get_aoe_condition_id();
	if (!aoe_cond_id.is_empty() && condition_database.is_valid() && p_actor.is_valid()) {
		if (condition_database->evaluate_condition(aoe_cond_id, p_actor, turn_number, tag_condition_database, p_action->get_skill_tags())) {
			switch (scope) {
				case TARGET_SCOPE_SINGLE_ALLY:
				case TARGET_SCOPE_RANDOM_ALLY:
					scope = TARGET_SCOPE_ALL_ALLIES;
					r_aoe_expanded = true;
					break;
				case TARGET_SCOPE_SINGLE_ALLY_EXCEPT_SELF:
					scope = TARGET_SCOPE_ALL_ALLIES_EXCEPT_SELF;
					r_aoe_expanded = true;
					break;
				case TARGET_SCOPE_SINGLE_ENEMY:
				case TARGET_SCOPE_RANDOM_ENEMY:
					scope = TARGET_SCOPE_ALL_ENEMIES;
					r_aoe_expanded = true;
					break;
				case TARGET_SCOPE_SELF_AND_SINGLE_ENEMY:
					scope = TARGET_SCOPE_SELF_AND_ALL_ENEMIES;
					r_aoe_expanded = true;
					break;
				default:
					break;
			}
		}
	}
	return scope;
}

std::vector<godot::Ref<BattlerState>> BattleManager::resolve_targets(
		const godot::Ref<BattlerState> &p_actor,
		const godot::Ref<BattleAction> &p_action,
		int32_t p_effective_scope) const {
	std::vector<godot::Ref<BattlerState>> resolved;
	if (!p_action.is_valid() || !p_actor.is_valid()) {
		return resolved;
	}

	const int32_t scope = p_effective_scope;
	const int32_t ally_team = p_actor->get_team();
	const int32_t opponent_team = (ally_team == BATTLE_TEAM_PLAYER)
			? BATTLE_TEAM_ENEMY
			: BATTLE_TEAM_PLAYER;
	const int32_t actor_id = p_actor->get_instance_id();
	const bool allow_dead = (p_action->get_action_type() == ACTION_TYPE_HEAL && p_action->get_revive_target());

	auto is_eligible = [allow_dead](const godot::Ref<BattlerState> &b) -> bool {
		return b.is_valid() && !b->is_escaped() && !b->is_overwritten_by_summon() && (allow_dead || b->is_alive());
	};

	auto push_unique = [&resolved](const godot::Ref<BattlerState> &b) {
		if (!b.is_valid()) {
			return;
		}
		for (const auto &existing : resolved) {
			if (existing.is_valid() && existing->get_instance_id() == b->get_instance_id()) {
				return;
			}
		}
		resolved.push_back(b);
	};

	switch (scope) {
		case TARGET_SCOPE_SELF: {
			if (p_actor->is_alive()) {
				push_unique(p_actor);
			}
			return resolved;
		}

		case TARGET_SCOPE_ALL_ENEMIES:
		case TARGET_SCOPE_RANDOM_ENEMY: {
			for (const auto &b : battlers) {
				if (b.is_valid() && b->is_alive() && b->get_team() == opponent_team) {
					push_unique(b);
				}
			}
			return resolved;
		}

		case TARGET_SCOPE_ALL_ALLIES:
		case TARGET_SCOPE_RANDOM_ALLY: {
			for (const auto &b : battlers) {
				if (is_eligible(b) && b->get_team() == ally_team) {
					push_unique(b);
				}
			}
			return resolved;
		}

		case TARGET_SCOPE_ALL_ALLIES_EXCEPT_SELF: {
			for (const auto &b : battlers) {
				if (is_eligible(b) && b->get_team() == ally_team && b->get_instance_id() != actor_id) {
					push_unique(b);
				}
			}
			return resolved;
		}

		case TARGET_SCOPE_ALL_BOTH:
		case TARGET_SCOPE_RANDOM_BOTH: {
			for (const auto &b : battlers) {
				if (is_eligible(b)) {
					push_unique(b);
				}
			}
			return resolved;
		}

		case TARGET_SCOPE_ALL_BOTH_EXCEPT_SELF: {
			for (const auto &b : battlers) {
				if (is_eligible(b) && b->get_instance_id() != actor_id) {
					push_unique(b);
				}
			}
			return resolved;
		}

		case TARGET_SCOPE_SELF_AND_ALL_ENEMIES: {
			if (p_actor->is_alive()) {
				push_unique(p_actor);
			}
			for (const auto &b : battlers) {
				if (b.is_valid() && b->is_alive() && b->get_team() == opponent_team) {
					push_unique(b);
				}
			}
			return resolved;
		}

		case TARGET_SCOPE_SELF_AND_SINGLE_ENEMY: {
			if (p_actor->is_alive()) {
				push_unique(p_actor);
			}
			const godot::PackedInt32Array target_ids = p_action->get_target_ids();
			bool enemy_added = false;
			for (int64_t i = 0; i < target_ids.size(); ++i) {
				const godot::Ref<BattlerState> t = find_battler_internal(target_ids[i]);
				if (t.is_valid() && t->is_alive() && t->get_team() == opponent_team) {
					push_unique(t);
					enemy_added = true;
					break;
				}
			}
			if (!enemy_added) {
				for (const auto &b : battlers) {
					if (b.is_valid() && b->is_alive() && b->get_team() == opponent_team) {
						push_unique(b);
						break;
					}
				}
			}
			return resolved;
		}

		case TARGET_SCOPE_SINGLE_ALLY_EXCEPT_SELF: {
			const godot::PackedInt32Array target_ids = p_action->get_target_ids();
			for (int64_t i = 0; i < target_ids.size(); ++i) {
				const godot::Ref<BattlerState> t = find_battler_internal(target_ids[i]);
				if (is_eligible(t) && t->get_team() == ally_team && t->get_instance_id() != actor_id) {
					push_unique(t);
					return resolved;
				}
			}
			// 蘇生スキルで明示指定された対象が逃走済み・仲間呼び上書き消滅済み等の場合は別対象へフォールバックしない
			if (allow_dead && !target_ids.is_empty()) {
				return resolved;
			}
			if (allow_dead) {
				for (const auto &b : battlers) {
					if (is_eligible(b) && b->is_knocked_out() && b->get_team() == ally_team && b->get_instance_id() != actor_id) {
						push_unique(b);
						return resolved;
					}
				}
			}
			for (const auto &b : battlers) {
				if (is_eligible(b) && b->get_team() == ally_team && b->get_instance_id() != actor_id) {
					push_unique(b);
					break;
				}
			}
			return resolved;
		}

		case TARGET_SCOPE_SINGLE_ALLY: {
			const godot::PackedInt32Array target_ids = p_action->get_target_ids();
			for (int64_t i = 0; i < target_ids.size(); ++i) {
				const godot::Ref<BattlerState> t = find_battler_internal(target_ids[i]);
				if (is_eligible(t)) {
					push_unique(t);
				}
			}
			// 蘇生スキルで明示指定された対象が逃走済み・仲間呼び上書き消滅済み等の場合は別対象へフォールバックしない
			if (resolved.empty() && allow_dead && !target_ids.is_empty()) {
				return resolved;
			}
			if (resolved.empty() && allow_dead) {
				for (const auto &b : battlers) {
					if (is_eligible(b) && b->is_knocked_out() && b->get_team() == ally_team) {
						push_unique(b);
						break;
					}
				}
			}
			if (resolved.empty()) {
				for (const auto &b : battlers) {
					if (is_eligible(b) && b->get_team() == ally_team) {
						push_unique(b);
						break;
					}
				}
			}
			return resolved;
		}

		case TARGET_SCOPE_ENEMY_ROW: {
			godot::Ref<BattlerState> primary;
			const godot::PackedInt32Array target_ids = p_action->get_target_ids();
			for (int64_t i = 0; i < target_ids.size(); ++i) {
				const godot::Ref<BattlerState> t = find_battler_internal(target_ids[i]);
				if (t.is_valid() && t->is_alive() && t->get_team() == opponent_team) {
					primary = t;
					break;
				}
			}
			if (!primary.is_valid()) {
				for (const auto &b : battlers) {
					if (b.is_valid() && b->is_alive() && b->get_team() == opponent_team) {
						primary = b;
						break;
					}
				}
			}
			if (primary.is_valid()) {
				const int32_t target_row = primary->get_formation_row();
				for (const auto &b : battlers) {
					if (b.is_valid() && b->is_alive() && b->get_team() == opponent_team && b->get_formation_row() == target_row) {
						push_unique(b);
					}
				}
			}
			return resolved;
		}

		case TARGET_SCOPE_ENEMY_COL: {
			godot::Ref<BattlerState> primary;
			const godot::PackedInt32Array target_ids = p_action->get_target_ids();
			for (int64_t i = 0; i < target_ids.size(); ++i) {
				const godot::Ref<BattlerState> t = find_battler_internal(target_ids[i]);
				if (t.is_valid() && t->is_alive() && t->get_team() == opponent_team) {
					primary = t;
					break;
				}
			}
			if (!primary.is_valid()) {
				for (const auto &b : battlers) {
					if (b.is_valid() && b->is_alive() && b->get_team() == opponent_team) {
						primary = b;
						break;
					}
				}
			}
			if (primary.is_valid()) {
				const int32_t target_col = primary->get_formation_col();
				for (const auto &b : battlers) {
					if (b.is_valid() && b->is_alive() && b->get_team() == opponent_team && b->get_formation_col() == target_col) {
						push_unique(b);
					}
				}
			}
			return resolved;
		}

		case TARGET_SCOPE_RANDOM_ENEMY_ROW: {
			// 生存している敵が含まれる横列のみを候補として抽選（空列の無駄打ちを防止）
			std::vector<int32_t> alive_rows;
			for (const auto &b : battlers) {
				if (b.is_valid() && b->is_alive() && b->get_team() == opponent_team) {
					const int32_t r = b->get_formation_row();
					if (std::find(alive_rows.begin(), alive_rows.end(), r) == alive_rows.end()) {
						alive_rows.push_back(r);
					}
				}
			}
			if (!alive_rows.empty()) {
				std::sort(alive_rows.begin(), alive_rows.end());
				const int32_t pick_idx = const_cast<BattleCalculator &>(calculator).roll_int_range(0, static_cast<int32_t>(alive_rows.size()) - 1);
				const int32_t chosen_row = alive_rows[std::clamp(pick_idx, 0, static_cast<int32_t>(alive_rows.size()) - 1)];
				for (const auto &b : battlers) {
					if (b.is_valid() && b->is_alive() && b->get_team() == opponent_team && b->get_formation_row() == chosen_row) {
						push_unique(b);
					}
				}
			}
			return resolved;
		}

		case TARGET_SCOPE_RANDOM_ENEMY_COL: {
			// 生存している敵が含まれる縦列のみを候補として抽選（空列の無駄打ちを防止）
			std::vector<int32_t> alive_cols;
			for (const auto &b : battlers) {
				if (b.is_valid() && b->is_alive() && b->get_team() == opponent_team) {
					const int32_t c = b->get_formation_col();
					if (std::find(alive_cols.begin(), alive_cols.end(), c) == alive_cols.end()) {
						alive_cols.push_back(c);
					}
				}
			}
			if (!alive_cols.empty()) {
				std::sort(alive_cols.begin(), alive_cols.end());
				const int32_t pick_idx = const_cast<BattleCalculator &>(calculator).roll_int_range(0, static_cast<int32_t>(alive_cols.size()) - 1);
				const int32_t chosen_col = alive_cols[std::clamp(pick_idx, 0, static_cast<int32_t>(alive_cols.size()) - 1)];
				for (const auto &b : battlers) {
					if (b.is_valid() && b->is_alive() && b->get_team() == opponent_team && b->get_formation_col() == chosen_col) {
						push_unique(b);
					}
				}
			}
			return resolved;
		}

		case TARGET_SCOPE_SINGLE_ENEMY:
		default: {
			const godot::PackedInt32Array target_ids = p_action->get_target_ids();
			for (int64_t i = 0; i < target_ids.size(); ++i) {
				const godot::Ref<BattlerState> t = find_battler_internal(target_ids[i]);
				if (t.is_valid() && t->is_alive()) {
					push_unique(t);
				}
			}
			if (resolved.empty()) {
				for (const auto &b : battlers) {
					if (b.is_valid() && b->is_alive() && b->get_team() == opponent_team) {
						push_unique(b);
						break;
					}
				}
			}
			return resolved;
		}
	}
}

void BattleManager::_process(double p_delta) {
	// エディタ上の編集中はステートマシンを動かさない
	if (godot::Engine::get_singleton()->is_editor_hint()) {
		return;
	}
	// コモンイベント実行中は戦闘ステートマシンを一時停止する
	if (event_paused) {
		return;
	}

	switch (current_state) {
		case BATTLE_STATE_TURN_START:
			handle_turn_start();
			break;
		case BATTLE_STATE_TIMELINE_TICK:
			handle_timeline_tick(p_delta);
			break;
		case BATTLE_STATE_WAIT_FOR_COMMAND:
			handle_wait_for_command(p_delta);
			break;
		case BATTLE_STATE_EXECUTE_ACTION:
			handle_execute_action();
			break;
		case BATTLE_STATE_CHECK_BATTLE_END:
			handle_check_battle_end();
			break;
		default:
			break;
	}
}

void BattleManager::handle_turn_start() {
	++turn_number;
	update_dynamic_back_rows();
	for (const auto &b : battlers) {
		if (b.is_valid()) {
			b->set_current_turn_context(turn_number);
		}
	}
	if (timeline) {
		timeline->start_round(battlers);
	}
	emit_signal("turn_started", turn_number);
	// 状態異常の終了タイミング: ターン開始時（全バトラー：生存・戦闘不能問わず）
	process_status_end_timing_for_all(STATUS_END_TIMING_TURN_START);
	// 発動予約スキルのターン経過＆期限到達分の実行
	process_reserved_skills_on_turn_start();
	if (current_state == BATTLE_STATE_ESCAPED) {
		return;
	}
	// ジャマー：ターン開始時
	if (process_timing_jammers(JAMMER_TRIGGER_TURN_START)) {
		apply_battle_end_status_removals();
		change_state(BATTLE_STATE_ESCAPED);
		emit_signal("battle_ended", BATTLE_STATE_ESCAPED);
		return;
	}
	if (is_player_defeated() || is_enemy_defeated()) {
		change_state(BATTLE_STATE_CHECK_BATTLE_END);
		return;
	}
	change_state(BATTLE_STATE_TIMELINE_TICK);
}

bool BattleManager::try_begin_restricted_action(const godot::Ref<BattlerState> &p_actor) {
	if (!p_actor.is_valid() || !p_actor->is_alive()) {
		return false;
	}
	int32_t mode = ACTION_RESTRICTION_NONE;
	double chance = 0.0;
	p_actor->get_effective_action_restriction(mode, chance);
	if (mode <= ACTION_RESTRICTION_NONE || !calculator.roll_chance(chance)) {
		return false;
	}
	// 自動行動キャンセル率: 状態異常による自動行動および行動不能をキャンセルして通常行動可能にする
	const double cancel_rate = p_actor->get_effective_auto_action_cancel_rate();
	if (cancel_rate > 0.0 && calculator.roll_chance(cancel_rate)) {
		return false;
	}

	godot::Ref<BattleAction> forced;
	forced.instantiate();
	forced->set_actor_id(p_actor->get_instance_id());
	pending_restricted_mode = mode;

	switch (mode) {
		case ACTION_RESTRICTION_CANNOT_ACT:
			forced->set_action_type(ACTION_TYPE_WAIT);
			forced->set_target_scope(TARGET_SCOPE_SELF);
			forced->set_action_name(godot::String::utf8("行動不能"));
			forced->set_use_message(godot::String::utf8("%2 は動けない！"));
			break;
		case ACTION_RESTRICTION_ATTACK_SELF:
			forced->set_action_type(ACTION_TYPE_ATTACK);
			forced->set_damage_type(DAMAGE_TYPE_PHYSICAL);
			forced->set_target_scope(TARGET_SCOPE_SELF);
			forced->set_affected_by_weapon(true);
			forced->set_repeat_by_weapon_count(true);
			forced->set_action_name(godot::String::utf8("自傷攻撃"));
			forced->set_use_message(godot::String::utf8("%2 は自分自身を攻撃してしまった！"));
			break;
		case ACTION_RESTRICTION_ATTACK_ALLY:
			forced->set_action_type(ACTION_TYPE_ATTACK);
			forced->set_damage_type(DAMAGE_TYPE_PHYSICAL);
			forced->set_target_scope(TARGET_SCOPE_RANDOM_ALLY);
			forced->set_affected_by_weapon(true);
			forced->set_repeat_by_weapon_count(true);
			forced->set_action_name(godot::String::utf8("味方への攻撃"));
			forced->set_use_message(godot::String::utf8("%2 は味方へ攻撃した！"));
			break;
		case ACTION_RESTRICTION_ATTACK_ANY:
			forced->set_action_type(ACTION_TYPE_ATTACK);
			forced->set_damage_type(DAMAGE_TYPE_PHYSICAL);
			forced->set_target_scope(TARGET_SCOPE_RANDOM_BOTH);
			forced->set_affected_by_weapon(true);
			forced->set_repeat_by_weapon_count(true);
			forced->set_action_name(godot::String::utf8("混乱攻撃"));
			forced->set_use_message(godot::String::utf8("%2 は見境なく攻撃した！"));
			break;
		case ACTION_RESTRICTION_ATTACK_ENEMY:
		default:
			forced->set_action_type(ACTION_TYPE_ATTACK);
			forced->set_damage_type(DAMAGE_TYPE_PHYSICAL);
			forced->set_target_scope(TARGET_SCOPE_RANDOM_ENEMY);
			forced->set_affected_by_weapon(true);
			forced->set_repeat_by_weapon_count(true);
			forced->set_action_name(godot::String::utf8("暴走攻撃"));
			forced->set_use_message(godot::String::utf8("%2 は暴走して敵を攻撃した！"));
			break;
	}

	pending_action = forced;
	pre_action_notified = false;
	change_state(BATTLE_STATE_EXECUTE_ACTION);
	return true;
}

void BattleManager::handle_timeline_tick(double p_delta) {
	if (!timeline) {
		rebuild_timeline();
	}

	// イベントコマンド「戦闘行動の強制」の割り込みキューがあればATB/ターン順より最優先で実行
	if (try_pop_and_start_forced_action()) {
		return;
	}

	timeline->tick(p_delta, atb_speed_scale, battlers);
	if (battle_mode == BATTLE_MODE_ATB) {
		emit_atb_update();
	}

	if (timeline->has_ready_battler(battlers)) {
		active_actor_id = timeline->pop_next_ready_battler_id(battlers);
		const godot::Ref<BattlerState> actor = find_battler_internal(active_actor_id);
		if (actor.is_valid() && actor->is_alive()) {
			// 自身の行動順が回ってきたタイミングで前回の防御状態を解除し、今回の行動回数を抽選
			actor->set_is_guarding(false);
			// 状態異常の終了タイミング: 自分の行動の直前（複数回行動でも1回目の直前のみ）
			{
				godot::Array timing_msgs;
				process_status_end_timing_for_battler(actor, STATUS_END_TIMING_BEFORE_ACTION, timing_msgs);
				if (!timing_msgs.is_empty()) {
					emit_signal("status_timing_processed", timing_msgs);
					emit_signal("battler_status_changed", actor->get_instance_id(), actor);
				}
				refresh_alive_tracking_and_emit_ko();
			}
			remaining_actions_for_actor = calculator.roll_action_count(actor);
			current_actor_action_ordinal = 1;
			actor_react_count_this_turn = 0;
			actor_performed_real_action_this_turn = false;
			pending_action.unref();
			pending_restricted_mode = ACTION_RESTRICTION_NONE;

			// 行動制限の判定（行動不能・混乱・魅了等）
			if (try_begin_restricted_action(actor)) {
				return;
			}

			change_state(BATTLE_STATE_WAIT_FOR_COMMAND);
			emit_signal("command_requested", active_actor_id, actor);
			return;
		}
		active_actor_id = -1;
		remaining_actions_for_actor = 0;
	}

	if (timeline->is_round_finished(battlers)) {
		handle_round_end();
	}
}

void BattleManager::handle_wait_for_command(double /*p_delta*/) {
	// 仕様: ATB 制においてコマンド入力中は ATB ゲージの増加を停止する
}

void BattleManager::handle_execute_action() {
	const godot::Ref<BattlerState> actor = find_battler_internal(active_actor_id);
	if (!actor.is_valid() || !actor->is_alive() || !pending_action.is_valid()) {
		if (is_executing_forced_action) {
			pending_action.unref();
			pre_action_notified = false;
			restore_after_forced_action();
			change_state(BATTLE_STATE_CHECK_BATTLE_END);
			return;
		}
		if (timeline && actor.is_valid()) {
			timeline->on_action_completed(actor);
		}
		pending_action.unref();
		pre_action_notified = false;
		active_actor_id = -1;
		remaining_actions_for_actor = 0;
		change_state(BATTLE_STATE_CHECK_BATTLE_END);
		return;
	}

	// 一行動開始時・スキル/アイテム/装備の発動前コモンイベント通知
	if (!pre_action_notified) {
		pre_action_notified = true;
		godot::Dictionary action_info;
		action_info["actor_id"] = actor->get_instance_id();
		action_info["action_type"] = pending_action->get_action_type();
		action_info["skill_id"] = pending_action->get_skill_id();
		action_info["used_equipment_id"] = pending_action->get_used_equipment_id();
		action_info["action_name"] = pending_action->get_action_name();
		emit_signal("action_starting", action_info);
		if (event_paused) {
			return;
		}
	}
	pre_action_notified = false;

	bool aoe_expanded = false;
	const int32_t act_type = pending_action->get_action_type();
	ActionExecutionResult exec_result;
	godot::Ref<BattlerState> newly_summoned_battler;
	godot::Ref<BattleAction> executed_action = pending_action;
	std::vector<godot::Ref<BattlerState>> executed_targets;
	bool party_escaped_now = false;

	if (act_type == ACTION_TYPE_ENEMY_ESCAPE) {
		exec_result.actor_id = actor->get_instance_id();
		exec_result.action_type = act_type;
		exec_result.action_name = pending_action->get_action_name();
		actor->set_escaped_from_battle(true);
		remaining_actions_for_actor = 0;
		exec_result.succeeded = true;
		exec_result.actor_escaped = true;
		exec_result.use_message = actor->get_display_name() + godot::String::utf8(" は逃げ出した！");
		update_dynamic_back_rows();
	} else if (pending_action->get_is_escape_skill()) {
		exec_result.actor_id = actor->get_instance_id();
		exec_result.action_type = act_type;
		exec_result.action_name = pending_action->get_action_name();
		if (actor->get_team() == BATTLE_TEAM_ENEMY) {
			// 敵側：逃走不可設定に関わらず無条件で離脱させ、報酬対象外にする
			actor->set_escaped_from_battle(true);
			remaining_actions_for_actor = 0;
			exec_result.succeeded = true;
			exec_result.actor_escaped = true;
			exec_result.use_message = actor->get_display_name() + godot::String::utf8(" は逃げ出した！");
		} else {
			// 味方側：逃走可能フラグが有効かつ不意打ち逃走禁止でない戦闘のみ逃走処理を実行
			if (!is_escape_allowed()) {
				exec_result.succeeded = false;
				exec_result.escape_failed = true;
				exec_result.failure_reason = godot::String::utf8("この戦闘からは逃げられない！");
				exec_result.use_message = exec_result.failure_reason;
			} else if (calculator.roll_chance(get_effective_escape_rate())) {
				remaining_actions_for_actor = 0;
				exec_result.succeeded = true;
				exec_result.use_message = actor->get_display_name() + godot::String::utf8(" は逃げ出した！");
				party_escaped_now = true;
			} else {
				remaining_actions_for_actor = 0;
				exec_result.succeeded = true;
				exec_result.escape_failed = true;
				exec_result.use_message = actor->get_display_name() + godot::String::utf8(" は逃げ出そうとした！しかし逃げられなかった！");
			}
		}
	} else if (act_type == ACTION_TYPE_ENEMY_SUMMON) {
		exec_result.actor_id = actor->get_instance_id();
		exec_result.action_type = act_type;
		exec_result.action_name = pending_action->get_action_name();
		const godot::String summon_id = pending_action->get_summon_battler_id().strip_edges();
		const godot::Ref<BattlerData> summon_data = (battler_database.is_valid() && !summon_id.is_empty())
				? battler_database->get_battler_by_id(summon_id)
				: godot::Ref<BattlerData>();
		const int32_t summon_slot = can_summon_enemy_data(summon_data) ? find_first_free_enemy_troop_slot() : -1;
		if (summon_slot >= 0) {
			remove_ko_enemies_in_slot_for_overwrite(summon_slot);
			godot::Ref<BattlerState> summoned;
			summoned.instantiate();
			summoned->initialize_from_data(summon_data, next_instance_id_seq++, BATTLE_TEAM_ENEMY);
			const int32_t summoned_lv = resolve_enemy_spawn_level(summon_data, 0, godot::String());
			summoned->set_battle_difficulty(get_active_battle_difficulty());
			summoned->set_game_system_database(game_system_database);
			summoned->set_battle_field_status(active_battle_field_status);
			summoned->set_level_direct(summoned_lv, true);
			summoned->full_recover();
			summoned->set_troop_slot_index(summon_slot);
			apply_initial_equipment_and_auto_statuses(summoned, summon_data);
			const double exp_mult = std::clamp(1.0 - pending_action->get_summon_exp_reduction_rate(), 0.0, 1.0);
			const double gold_mult = std::clamp(1.0 - pending_action->get_summon_gold_reduction_rate(), 0.0, 1.0);
			summoned->set_exp_reward_multiplier(exp_mult);
			summoned->set_gold_reward_multiplier(gold_mult);
			summoned->set_drop_disabled(pending_action->get_summon_disable_drop());
			summoned->set_steal_disabled(pending_action->get_summon_disable_steal());
			summoned->set_item_morph_disabled(pending_action->get_summon_disable_item_morph());
			battlers.push_back(summoned);
			apply_formations_to_battlers();
			const std::string tag_key(summon_data->get_summon_tag().strip_edges().utf8().get_data());
			summon_count_by_tag[tag_key] += 1;
			newly_summoned_battler = summoned;
			exec_result.succeeded = true;
			exec_result.use_message = actor->get_display_name() + godot::String::utf8(" は ") + summoned->get_display_name() + godot::String::utf8(" を呼び出した！");
		} else {
			exec_result.succeeded = false;
			exec_result.failure_reason = godot::String::utf8("仲間呼びの上限に達したため失敗した。");
			exec_result.use_message = actor->get_display_name() + godot::String::utf8(" は仲間を呼んだ！しかし誰も来なかった……");
		}
	} else if (act_type == ACTION_TYPE_ENEMY_TRANSFORM) {
		exec_result.actor_id = actor->get_instance_id();
		exec_result.action_type = act_type;
		exec_result.action_name = pending_action->get_action_name();
		const godot::String trans_id = pending_action->get_transform_battler_id().strip_edges();
		const godot::Ref<BattlerData> trans_data = (battler_database.is_valid() && !trans_id.is_empty())
				? battler_database->get_battler_by_id(trans_id)
				: godot::Ref<BattlerData>();
		if (trans_data.is_valid()) {
			const godot::String old_name = actor->get_display_name();
			const godot::TypedArray<SkillData> new_skills = resolve_skills_for_battler(
					trans_data,
					trans_data->get_level(),
					godot::PackedStringArray());
			actor->transform_to(trans_data, pending_action->get_transform_hp_mp_mode(), new_skills);
			exec_result.succeeded = true;
			exec_result.use_message = old_name + godot::String::utf8(" は ") + actor->get_display_name() + godot::String::utf8(" に変身した！");
		} else {
			exec_result.succeeded = false;
			exec_result.failure_reason = "Transform target not found.";
		}
	} else {
		// ものまね／捕獲したのを放つ の派生行動解決
		bool derived_failed = false;
		bool is_mimic_exec = false;
		godot::String mimic_source_name;
		bool is_capture_release_exec = false;

		if (pending_action->is_mimic_skill()) {
			is_mimic_exec = true;
			godot::Ref<BattleAction> template_action;
			if (pending_action->get_mimic_target_action()) {
				const int32_t pre_scope = resolve_effective_scope(actor, pending_action, aoe_expanded);
				const std::vector<godot::Ref<BattlerState>> pre_targets = resolve_targets(actor, pending_action, pre_scope);
				if (!pre_targets.empty() && pre_targets[0].is_valid()) {
					const auto it = last_mimicable_action_by_battler.find(pre_targets[0]->get_instance_id());
					if (it != last_mimicable_action_by_battler.end() && it->second.valid && it->second.action.is_valid()) {
						template_action = it->second.action;
					}
				}
			}
			if (!template_action.is_valid() && pending_action->get_mimic_previous_action()) {
				if (last_mimicable_action_global.valid && last_mimicable_action_global.action.is_valid()) {
					template_action = last_mimicable_action_global.action;
				}
			}
			if (!template_action.is_valid()) {
				derived_failed = true;
				exec_result.actor_id = actor->get_instance_id();
				exec_result.action_type = act_type;
				exec_result.skill_id = pending_action->get_skill_id();
				exec_result.action_name = pending_action->get_action_name();
				exec_result.is_mimic = true;
				exec_result.succeeded = false;
				exec_result.failure_reason = godot::String::utf8("ものまねできる行動がない！");
			} else {
				executed_action = clone_action_for_derived_cast(template_action, actor, pending_action, pending_action->get_target_ids());
				mimic_source_name = executed_action.is_valid() ? executed_action->get_action_name() : godot::String();
			}
		} else if (pending_action->get_release_captured_skill()) {
			is_capture_release_exec = true;
			const godot::String cap_sid = actor->get_captured_skill_id();
			godot::Ref<SkillData> cap_skill;
			if (!cap_sid.is_empty() && skill_database.is_valid()) {
				cap_skill = skill_database->get_skill_by_id(cap_sid);
			}
			if (!cap_skill.is_valid() ||
					cap_skill->get_action_type() == ACTION_TYPE_PASSIVE ||
					cap_skill->get_action_type() == ACTION_TYPE_ITEM) {
				derived_failed = true;
				exec_result.actor_id = actor->get_instance_id();
				exec_result.action_type = act_type;
				exec_result.skill_id = pending_action->get_skill_id();
				exec_result.action_name = pending_action->get_action_name();
				exec_result.is_capture_release = true;
				exec_result.succeeded = false;
				exec_result.failure_reason = godot::String::utf8("捕獲している敵がいない！");
			} else {
				const godot::Ref<BattleAction> cap_tmpl = cap_skill->to_battle_action(actor->get_instance_id(), pending_action->get_target_ids());
				executed_action = clone_action_for_derived_cast(cap_tmpl, actor, pending_action, pending_action->get_target_ids());
			}
		}

		if (!derived_failed && executed_action.is_valid()) {
			const int32_t effective_scope = resolve_effective_scope(actor, executed_action, aoe_expanded);
			executed_targets = resolve_targets(actor, executed_action, effective_scope);
			if (!executed_targets.empty() && executed_targets[0].is_valid()) {
				const int32_t primary_tid = executed_targets[0]->get_instance_id();
				last_target_id_by_battler[actor->get_instance_id()] = primary_tid;
				last_target_id_global = primary_tid;
			}

			// 行動前割り込みジャマー判定（敵が攻撃時／敵がアイテム使用時 かつ 割り込みフラグ=true）
			bool escaped_by_interrupt = false;
			const bool interrupted_by_jammer = process_interrupt_jammers(actor, executed_action, executed_targets, escaped_by_interrupt);
			if (escaped_by_interrupt) {
				pending_action.unref();
				apply_battle_end_status_removals();
				active_actor_id = -1;
				remaining_actions_for_actor = 0;
				change_state(BATTLE_STATE_ESCAPED);
				emit_signal("battle_ended", BATTLE_STATE_ESCAPED);
				return;
			}

			if (interrupted_by_jammer) {
				exec_result.actor_id = actor->get_instance_id();
				exec_result.action_type = executed_action->get_action_type();
				exec_result.skill_id = executed_action->get_skill_id();
				exec_result.action_name = executed_action->get_action_name();
				exec_result.succeeded = false;
				exec_result.jammer_interrupted = true;
				exec_result.failure_reason = godot::String::utf8("ジャマーにより行動がキャンセルされた");
				exec_result.use_message = actor->get_display_name() + godot::String::utf8(" の ") + executed_action->get_action_name() + godot::String::utf8(" は妨害された！");
			} else {
				ActionExecuteContext exec_ctx;
				exec_ctx.element_db = element_database;
				exec_ctx.skill_db = skill_database;
				exec_ctx.system_db = game_system_database;
				exec_ctx.formula_int_vars = &runtime_int_vars;
				exec_ctx.formula_float_vars = &runtime_float_vars;
				exec_ctx.formula_party_gold = party_gold;
				if (enforce_party_resources) {
					exec_ctx.party_gold = &party_gold;
					exec_ctx.party_inventory = &party_inventory;
					exec_ctx.runtime_int_vars = &runtime_int_vars;
				}
				// アイテム・装備の自己消費は変化ルール（なし/変化/消滅）に従い BattleManager 側で一括処理
				if (executed_action->get_action_type() == ACTION_TYPE_ITEM) {
					exec_ctx.consume_self_item = false;
				}
				if (!runtime_flags.is_empty()) {
					exec_ctx.runtime_flags = &runtime_flags;
				}
				exec_ctx.resolve_cover_fn = [this](const godot::Ref<BattlerState> &p_orig, int32_t &r_red) {
					return resolve_cover_for_target(p_orig, r_red);
				};
				exec_ctx.on_atb_reset_fn = [this](int32_t p_bid) {
					notify_battler_atb_reset(p_bid);
				};

				exec_result = calculator.execute_action(
						actor,
						executed_action,
						executed_targets,
						status_effect_database,
						turn_number,
						condition_database,
						tag_condition_database,
						effective_scope,
						exec_ctx);
				exec_result.aoe_expanded = aoe_expanded;
				exec_result.is_mimic = is_mimic_exec;
				exec_result.mimic_source_action_name = mimic_source_name;
				exec_result.is_capture_release = is_capture_release_exec;

				// 行動が成功した場合：かばう登録・報酬率操作・特殊スキル効果・変化戦闘フィールド・発動予約・再行動判定・発動者行動消去・履歴記録を適用
				if (exec_result.succeeded) {
					if (executed_action->get_action_type() == ACTION_TYPE_ITEM && actor->get_team() == BATTLE_TEAM_PLAYER) {
						apply_item_or_equip_transform_after_use(actor, executed_action, exec_result);
					}
					if (executed_action->get_cover_type() != COVER_TYPE_NONE) {
						exec_result.applied_cover_summary = apply_cover_effect_from_action(actor, executed_action, executed_targets);
					}
					battle_exp_rate_modifier += executed_action->get_exp_gain_rate_modifier();
					battle_gold_rate_modifier += executed_action->get_gold_gain_rate_modifier();
					apply_special_skill_effects(actor, executed_action, exec_result);
					apply_battle_field_from_action(executed_action, exec_result);
					register_reserved_skill_if_needed(actor, executed_action);
					if (executed_action->get_clear_actor_remaining_actions()) {
						remaining_actions_for_actor = 0;
					} else if (actor->is_alive() && actor_react_count_this_turn < MAX_ACTION_CHAIN_DEPTH) {
						// 再行動条件（敵撃破時 / 弱点突いたら / 会心時）
						const bool check_defeat = executed_action->get_react_on_enemy_defeat();
						const bool check_weak = executed_action->get_react_on_weakness();
						const bool check_crit = executed_action->get_react_on_critical();
						if (check_defeat || check_weak || check_crit) {
							godot::String react_reason;
							for (const auto &eff : exec_result.target_results) {
								if (check_defeat && eff.defeated) {
									const godot::Ref<BattlerState> t = find_battler_internal(eff.target_id);
									if (t.is_valid() && t->get_team() != actor->get_team()) {
										react_reason = godot::String::utf8("敵撃破");
										break;
									}
								}
								if (check_weak && !eff.is_missed && eff.element_multiplier > 1.0 + 1e-6) {
									react_reason = godot::String::utf8("弱点命中");
									break;
								}
								if (check_crit && !eff.is_missed && eff.is_critical) {
									react_reason = godot::String::utf8("会心");
									break;
								}
							}
							if (!react_reason.is_empty()) {
								remaining_actions_for_actor += 1;
								++actor_react_count_this_turn;
								exec_result.react_triggered = true;
								exec_result.react_reason = react_reason;
							}
						}
					}
					if (is_capture_release_exec) {
						// 仕様: 「捕獲したのを放つ」発動後に捕獲済みのスキル状態を初期化する
						actor->clear_captured_skill();
					}
					if (!is_mimic_exec) {
						record_mimicable_action(actor, executed_action);
					}
				}
			}
		}
	}
	exec_result.restricted_action_mode = pending_restricted_mode;
	if (act_type != ACTION_TYPE_WAIT && pending_restricted_mode != ACTION_RESTRICTION_CANNOT_ACT) {
		actor_performed_real_action_this_turn = true;
	}
	if (exec_result.used_equipment_id.is_empty() && executed_action.is_valid()) {
		exec_result.used_equipment_id = executed_action->get_used_equipment_id();
	}
	if (exec_result.skill_id.is_empty() && executed_action.is_valid()) {
		exec_result.skill_id = executed_action->get_skill_id();
	}
	pending_restricted_mode = ACTION_RESTRICTION_NONE;

	if (party_escaped_now) {
		emit_action_result_signals(actor, exec_result, newly_summoned_battler);
		pending_action.unref();
		reset_event_battle_queues();
		apply_battle_end_status_removals();
		active_actor_id = -1;
		remaining_actions_for_actor = 0;
		change_state(BATTLE_STATE_ESCAPED);
		emit_signal("battle_ended", BATTLE_STATE_ESCAPED);
		return;
	}

	if (!is_executing_forced_action) {
		if (remaining_actions_for_actor > 0) {
			--remaining_actions_for_actor;
		}
		const bool will_continue_multi_action = (remaining_actions_for_actor > 0 && actor->is_alive());
		if (will_continue_multi_action) {
			++current_actor_action_ordinal;
		}
		exec_result.remaining_actions = will_continue_multi_action ? remaining_actions_for_actor : 0;

		if (!will_continue_multi_action) {
			finish_actor_turn(actor, exec_result);
		}
	} else {
		exec_result.remaining_actions = 0;
	}

	// 行動結果およびステータス変更を Godot 側へ通知
	emit_action_result_signals(actor, exec_result, newly_summoned_battler);

	// 行動後ジャマーの判定・発動（キャンセル済み行動および除外スキル・ジャマー自身は反応しない）
	if (exec_result.succeeded &&
			!exec_result.jammer_interrupted &&
			act_type != ACTION_TYPE_ENEMY_ESCAPE &&
			act_type != ACTION_TYPE_ENEMY_SUMMON &&
			act_type != ACTION_TYPE_ENEMY_TRANSFORM &&
			act_type != ACTION_TYPE_GUARD &&
			act_type != ACTION_TYPE_WAIT &&
			!executed_action->get_is_escape_skill()) {
		if (process_post_action_jammers(actor, executed_action, executed_targets, exec_result)) {
			pending_action.unref();
			apply_battle_end_status_removals();
			active_actor_id = -1;
			remaining_actions_for_actor = 0;
			change_state(BATTLE_STATE_ESCAPED);
			emit_signal("battle_ended", BATTLE_STATE_ESCAPED);
			return;
		}
	}

	// 追撃スキル・武器依存追撃スキルの実行（共通 ActionChainGuard で 100回ネスト上限管理）
	if (exec_result.succeeded &&
			act_type != ACTION_TYPE_ENEMY_ESCAPE &&
			act_type != ACTION_TYPE_ENEMY_SUMMON &&
			act_type != ACTION_TYPE_ENEMY_TRANSFORM &&
			!executed_action->get_is_escape_skill() &&
			actor->is_alive() &&
			!actor->is_escaped()) {
		ActionExecutionResult followup_err_holder;
		const bool escaped_in_followup = process_followup_queue(actor, executed_action, executed_targets, followup_err_holder);
		if (followup_err_holder.chain_limit_exceeded && !followup_err_holder.status_messages.empty()) {
			emit_action_result_signals(actor, followup_err_holder);
		}
		if (escaped_in_followup) {
			pending_action.unref();
			apply_battle_end_status_removals();
			active_actor_id = -1;
			remaining_actions_for_actor = 0;
			change_state(BATTLE_STATE_ESCAPED);
			emit_signal("battle_ended", BATTLE_STATE_ESCAPED);
			return;
		}
	}

	pending_action.unref();
	if (is_executing_forced_action) {
		restore_after_forced_action();
	}

	change_state(BATTLE_STATE_WAIT_FOR_PRESENTATION);
	if (auto_finish_presentation) {
		notify_presentation_finished();
	}
}

void BattleManager::clear_chain_reward_buffers() {
	chain_battle_count = 0;
	pending_chain_info = godot::Dictionary();
	last_chain_end_common_event_id = godot::String();
	accumulated_base_exp = 0;
	accumulated_base_gold = 0;
	accumulated_recovered_gold = 0;
	accumulated_loot_items = godot::Dictionary();
	accumulated_loot_equipments = godot::Dictionary();
}

bool BattleManager::can_summon_enemy_data(const godot::Ref<BattlerData> &p_summon_data) const {
	if (!p_summon_data.is_valid()) {
		return false;
	}
	if (count_alive_enemies() >= max_enemy_count) {
		return false;
	}
	if (find_first_free_enemy_troop_slot() < 0) {
		return false;
	}
	if (game_system_database.is_valid()) {
		const godot::String tag = p_summon_data->get_summon_tag().strip_edges();
		const int32_t limit = game_system_database->get_summon_limit_for_tag(tag);
		if (limit > 0) {
			const int32_t current_cnt = get_summon_count_for_tag(tag);
			if (current_cnt >= limit) {
				return false;
			}
		}
	}
	return true;
}

void BattleManager::accumulate_current_wave_rewards() {
	const double party_avg_lv = get_player_party_average_level();
	const bool sys_exp_corr = game_system_database.is_valid() && game_system_database->get_enable_exp_level_diff_correction();
	const bool sys_gold_corr = game_system_database.is_valid() && game_system_database->get_enable_gold_level_diff_correction();

	auto accumulate_enemy_reward = [&](const godot::Ref<BattlerState> &battler) {
		if (!battler.is_valid() || battler->get_team() != BATTLE_TEAM_ENEMY || battler->is_escaped()) {
			return;
		}
		int32_t enemy_exp = battler->get_effective_reward_exp();
		int32_t enemy_gold = battler->get_effective_reward_gold();
		const godot::Ref<BattlerData> bdata = battler->get_source_data();
		const double enemy_lv = static_cast<double>(std::max(1, battler->get_level()));
		if (sys_exp_corr && (!bdata.is_valid() || !bdata->get_disable_exp_level_diff_correction())) {
			enemy_exp = GameSystemDatabase::apply_level_diff_reward_correction(enemy_exp, enemy_lv, party_avg_lv);
		}
		if (sys_gold_corr && (!bdata.is_valid() || !bdata->get_disable_gold_level_diff_correction())) {
			enemy_gold = GameSystemDatabase::apply_level_diff_reward_correction(enemy_gold, enemy_lv, party_avg_lv);
		}
		accumulated_base_exp += enemy_exp;
		accumulated_base_gold += enemy_gold;
		accumulated_recovered_gold += battler->get_stolen_gold_amount();
	};
	for (const auto &battler : battlers) {
		accumulate_enemy_reward(battler);
	}
	for (const auto &battler : overwritten_defeated_enemies) {
		accumulate_enemy_reward(battler);
	}

	// 現ウェーブのドロップ抽選＋盗み/アイテム変化の仮獲得分を連戦バッファへ合算
	godot::Dictionary wave_items;
	godot::Dictionary wave_equips;
	godot::Array wave_display;
	roll_victory_drops(wave_items, wave_equips, wave_display);
	const godot::Array item_keys = wave_items.keys();
	for (int64_t i = 0; i < item_keys.size(); ++i) {
		const godot::String iid = godot::String(item_keys[i]);
		const int32_t add = static_cast<int32_t>(wave_items[iid]);
		if (add > 0) {
			const int32_t prev = accumulated_loot_items.has(iid) ? static_cast<int32_t>(accumulated_loot_items[iid]) : 0;
			accumulated_loot_items[iid] = prev + add;
		}
	}
	const godot::Array eq_keys = wave_equips.keys();
	for (int64_t i = 0; i < eq_keys.size(); ++i) {
		const godot::String eid = godot::String(eq_keys[i]);
		const int32_t add = static_cast<int32_t>(wave_equips[eid]);
		if (add > 0) {
			const int32_t prev = accumulated_loot_equipments.has(eid) ? static_cast<int32_t>(accumulated_loot_equipments[eid]) : 0;
			accumulated_loot_equipments[eid] = prev + add;
		}
	}
	pending_loot_items.clear();
	pending_loot_equipments.clear();
	overwritten_defeated_enemies.clear();
}

void BattleManager::finalize_victory() {
	// 1. 現ウェーブの撃破報酬（レベル差補正・仲間呼び減少率・ドロップ・盗み込み）を蓄積
	accumulate_current_wave_rewards();

	// 2. 敵グループ連戦判定（現在敵グループの連戦設定を先頭から評価）
	if (!current_troop_id.is_empty() && enemy_troop_database.is_valid() && chain_battle_count < MAX_CHAIN_BATTLES) {
		const godot::Ref<EnemyTroopData> cur_troop = enemy_troop_database->get_troop_by_id(current_troop_id);
		if (cur_troop.is_valid()) {
			const godot::String ce_end = cur_troop->get_common_event_chain_end().strip_edges();
			if (!ce_end.is_empty()) {
				last_chain_end_common_event_id = ce_end;
			}
			const godot::TypedArray<EnemyTroopChainEntry> entries = cur_troop->get_chain_entries();
			const int32_t next_chain_num = chain_battle_count + 1;
			const int32_t cur_turn = std::max(1, turn_number);
			for (int64_t i = 0; i < entries.size(); ++i) {
				const godot::Ref<EnemyTroopChainEntry> entry = entries[i];
				if (!entry.is_valid()) {
					continue;
				}
				const godot::String next_tid = entry->get_next_troop_id().strip_edges();
				if (next_tid.is_empty() || !enemy_troop_database->get_troop_by_id(next_tid).is_valid()) {
					continue;
				}
				if (entry->evaluate_conditions(next_chain_num, cur_turn, runtime_flags)) {
					++chain_battle_count;
					godot::Dictionary info;
					info["chain_count"] = chain_battle_count;
					info["from_troop_id"] = current_troop_id;
					info["next_troop_id"] = next_tid;
					info["pre_common_event_id"] = entry->get_pre_common_event_id();
					info["post_common_event_id"] = entry->get_post_common_event_id();
					info["chain_end_common_event_id"] = last_chain_end_common_event_id;
					pending_chain_info = info.duplicate(true);
					const bool has_listener = !get_signal_connection_list("chain_battle_triggered").is_empty();
					if (has_listener) {
						event_paused = true;
						emit_signal("chain_battle_triggered", info);
					} else {
						emit_signal("chain_battle_triggered", info);
						proceed_to_chain_battle(next_tid);
					}
					return;
				}
			}
		}
	}

	// 3. 連戦終了（または通常勝利）：蓄積した全ウェーブ分の報酬をまとめて獲得・配分
	const int32_t base_exp = accumulated_base_exp;
	const int32_t base_gold = accumulated_base_gold;
	const int32_t recovered_gold = accumulated_recovered_gold;

	double exp_bonus_rate = 0.0;
	double gold_bonus_rate = 0.0;
	double drop_bonus_rate = 0.0;
	for (const auto &battler : battlers) {
		if (battler.is_valid() && battler->get_team() == BATTLE_TEAM_PLAYER && battler->is_alive()) {
			exp_bonus_rate += battler->get_effective_exp_gain_bonus_rate();
			gold_bonus_rate += battler->get_effective_gold_gain_bonus_rate();
			drop_bonus_rate += battler->get_effective_drop_rate_bonus_rate();
		}
	}

	const double total_exp_rate = exp_bonus_rate + battle_exp_rate_modifier;
	const double total_gold_rate = gold_bonus_rate + battle_gold_rate_modifier;
	const double exp_event_mult = std::max(0.0, event_exp_rate_multiplier);
	const double gold_event_mult = std::max(0.0, event_gold_rate_multiplier);
	const int32_t total_exp = std::max(0, static_cast<int32_t>(std::lround(static_cast<double>(base_exp) * std::max(0.0, 1.0 + total_exp_rate) * exp_event_mult)));
	const int32_t reward_gold_scaled = std::max(0, static_cast<int32_t>(std::lround(static_cast<double>(base_gold) * std::max(0.0, 1.0 + total_gold_rate) * gold_event_mult)));
	const int32_t total_gold = reward_gold_scaled + std::max(0, recovered_gold);

	godot::Dictionary loot_items = accumulated_loot_items.duplicate(true);
	godot::Dictionary loot_equipments = accumulated_loot_equipments.duplicate(true);
	godot::Array loot_display_entries;
	const godot::Array item_keys = loot_items.keys();
	for (int64_t i = 0; i < item_keys.size(); ++i) {
		const godot::String iid = godot::String(item_keys[i]);
		const int32_t cnt = static_cast<int32_t>(loot_items[iid]);
		if (cnt <= 0) {
			continue;
		}
		godot::Dictionary row;
		row["kind"] = "item";
		row["id"] = iid;
		row["name"] = resolve_loot_display_name(DropItemEntry::REWARD_KIND_ITEM, iid);
		row["count"] = cnt;
		loot_display_entries.push_back(row);
	}
	const godot::Array eq_keys = loot_equipments.keys();
	for (int64_t i = 0; i < eq_keys.size(); ++i) {
		const godot::String eid = godot::String(eq_keys[i]);
		const int32_t cnt = static_cast<int32_t>(loot_equipments[eid]);
		if (cnt <= 0) {
			continue;
		}
		godot::Dictionary row;
		row["kind"] = "equipment";
		row["id"] = eid;
		row["name"] = resolve_loot_display_name(DropItemEntry::REWARD_KIND_EQUIPMENT, eid);
		row["count"] = cnt;
		loot_display_entries.push_back(row);
	}

	if (total_exp > 0 || total_gold > 0 || recovered_gold > 0 || !loot_items.is_empty() || !loot_equipments.is_empty()) {
		godot::Dictionary summary;
		summary["base_exp"] = base_exp;
		summary["exp_bonus_rate"] = exp_bonus_rate;
		summary["battle_exp_rate_modifier"] = battle_exp_rate_modifier;
		summary["total_exp"] = total_exp;
		summary["base_gold"] = base_gold;
		summary["gold_bonus_rate"] = gold_bonus_rate;
		summary["battle_gold_rate_modifier"] = battle_gold_rate_modifier;
		summary["recovered_gold"] = recovered_gold;
		summary["total_gold"] = total_gold;
		summary["drop_bonus_rate"] = drop_bonus_rate;
		summary["battle_drop_rate_modifier"] = battle_drop_rate_modifier;
		summary["event_exp_rate_multiplier"] = event_exp_rate_multiplier;
		summary["event_gold_rate_multiplier"] = event_gold_rate_multiplier;
		summary["event_drop_rate_multiplier"] = event_drop_rate_multiplier;
		summary["loot_items"] = loot_items;
		summary["loot_equipments"] = loot_equipments;
		summary["loot_display_entries"] = loot_display_entries;
		summary["chain_battle_count"] = chain_battle_count;
		const double ko_exp_rate = game_system_database.is_valid()
				? std::max(0.0, game_system_database->get_ko_member_exp_rate())
				: 0.0;
		const int32_t ko_exp = (ko_exp_rate > 0.0)
				? std::max(0, static_cast<int32_t>(std::lround(static_cast<double>(total_exp) * ko_exp_rate)))
				: 0;
		summary["ko_exp_rate"] = ko_exp_rate;
		summary["ko_exp"] = ko_exp;
		godot::Array level_ups;
		// レベル参照グループごとに付与経験値を重複防止して集約し、共有グループ内で同期する
		auto resolve_root_id = [this](const godot::Ref<BattlerState> &b) -> std::string {
			if (!b.is_valid() || !b->get_source_data().is_valid()) {
				return std::string();
			}
			const godot::String bid = b->get_source_data()->get_battler_id().strip_edges();
			if (bid.is_empty()) {
				return std::string();
			}
			const godot::String root_id = battler_database.is_valid()
					? battler_database->resolve_level_reference_id(bid)
					: bid;
			return std::string(root_id.utf8().get_data());
		};
		std::unordered_map<std::string, int32_t> max_award_by_root;
		std::unordered_map<std::string, godot::Ref<BattlerState>> carrier_by_root;
		for (const auto &battler : battlers) {
			if (!battler.is_valid() || battler->get_team() != BATTLE_TEAM_PLAYER || battler->is_escaped()) {
				continue;
			}
			const bool is_alive_b = battler->is_alive();
			const int32_t award_exp = is_alive_b ? total_exp : ko_exp;
			if (!is_alive_b && award_exp <= 0) {
				continue;
			}
			const std::string root_key = resolve_root_id(battler);
			if (root_key.empty()) {
				const int32_t gained_lv = battler->gain_experience(award_exp);
				if (gained_lv > 0) {
					rebuild_battler_resolved_skills(battler, false);
					godot::Dictionary lv_info;
					lv_info["battler_id"] = battler->get_instance_id();
					lv_info["display_name"] = battler->get_display_name();
					lv_info["new_level"] = battler->get_level();
					lv_info["levels_gained"] = gained_lv;
					level_ups.push_back(lv_info);
				}
				emit_signal("battler_status_changed", battler->get_instance_id(), battler);
				continue;
			}
			auto it = max_award_by_root.find(root_key);
			if (it == max_award_by_root.end() || award_exp > it->second) {
				max_award_by_root[root_key] = award_exp;
				carrier_by_root[root_key] = battler;
			}
		}
		std::unordered_map<std::string, int32_t> prev_levels;
		for (const auto &battler : battlers) {
			if (!battler.is_valid() || battler->get_team() != BATTLE_TEAM_PLAYER) {
				continue;
			}
			const std::string key = std::to_string(battler->get_instance_id());
			prev_levels[key] = battler->get_level();
		}
		for (const auto &kv : carrier_by_root) {
			const std::string &root_key = kv.first;
			const godot::Ref<BattlerState> &carrier = kv.second;
			const int32_t award_exp = max_award_by_root[root_key];
			carrier->gain_experience(award_exp);
			for (const auto &b : battlers) {
				if (!b.is_valid() || b->get_team() != BATTLE_TEAM_PLAYER) {
					continue;
				}
				if (resolve_root_id(b) == root_key && b.ptr() != carrier.ptr()) {
					b->copy_level_and_exp_from(carrier);
				}
			}
		}
		for (const auto &battler : battlers) {
			if (!battler.is_valid() || battler->get_team() != BATTLE_TEAM_PLAYER || battler->is_escaped()) {
				continue;
			}
			const std::string key = std::to_string(battler->get_instance_id());
			const int32_t old_lv = prev_levels[key];
			const int32_t gained_lv = battler->get_level() - old_lv;
			if (gained_lv > 0) {
				rebuild_battler_resolved_skills(battler, false);
				godot::Dictionary lv_info;
				lv_info["battler_id"] = battler->get_instance_id();
				lv_info["display_name"] = battler->get_display_name();
				lv_info["new_level"] = battler->get_level();
				lv_info["levels_gained"] = gained_lv;
				level_ups.push_back(lv_info);
			}
			emit_signal("battler_status_changed", battler->get_instance_id(), battler);
		}
		summary["level_ups"] = level_ups;
		emit_signal("experience_awarded", summary);
	}

	if (chain_battle_count > 0) {
		emit_signal("chain_battle_ended", last_chain_end_common_event_id);
	}

	finalize_battle_end_state(BATTLE_STATE_VICTORY);
}

bool BattleManager::proceed_to_chain_battle(const godot::String &p_next_troop_id) {
	const godot::String next_tid = p_next_troop_id.strip_edges();
	if (next_tid.is_empty() || !enemy_troop_database.is_valid() || !battler_database.is_valid()) {
		event_paused = false;
		return false;
	}
	const godot::Ref<EnemyTroopData> next_troop = enemy_troop_database->get_troop_by_id(next_tid);
	if (!next_troop.is_valid()) {
		event_paused = false;
		return false;
	}

	// 旧敵を除去（味方の現在状態はそのまま維持）
	std::vector<godot::Ref<BattlerState>> remaining_players;
	for (const auto &b : battlers) {
		if (b.is_valid() && b->get_team() == BATTLE_TEAM_PLAYER) {
			remaining_players.push_back(b);
		}
	}
	battlers = remaining_players;

	// 新しい敵グループから敵個体を生成
	const godot::TypedArray<godot::Dictionary> spawn_slots = next_troop->roll_initial_spawn_slots();
	for (int64_t i = 0; i < spawn_slots.size(); ++i) {
		const godot::Dictionary slot_entry = spawn_slots[i];
		const godot::String eid = godot::String(slot_entry.get("enemy_id", ""));
		if (eid.is_empty()) {
			continue;
		}
		const godot::Ref<BattlerData> edata = battler_database->get_battler_by_id(eid);
		if (!edata.is_valid()) {
			continue;
		}
		godot::Ref<BattlerState> estate;
		estate.instantiate();
		estate->initialize_from_data(edata, next_instance_id_seq++, BATTLE_TEAM_ENEMY);
		const int32_t ov_fixed = static_cast<int32_t>(slot_entry.get("override_level_fixed", 0));
		const godot::String ov_var = godot::String(slot_entry.get("override_level_var_key", ""));
		const int32_t resolved_lv = resolve_enemy_spawn_level(edata, ov_fixed, ov_var);
		estate->set_battle_difficulty(get_active_battle_difficulty());
		estate->set_game_system_database(game_system_database);
		estate->set_battle_field_status(active_battle_field_status);
		estate->set_level_direct(resolved_lv, true);
		estate->full_recover();
		const int32_t sidx = static_cast<int32_t>(slot_entry.get("slot_index", static_cast<int32_t>(i)));
		estate->set_troop_slot_index(std::clamp(sidx, 0, EnemyTroopData::MAX_TROOP_ENEMIES - 1));
		apply_initial_equipment_and_auto_statuses(estate, edata);
		if (battle_mode == BATTLE_MODE_ATB && game_system_database.is_valid()) {
			const double init_atb = game_system_database->get_initial_atb();
			if (init_atb > 0.0) {
				estate->set_atb_gauge(init_atb);
			}
		}
		battlers.push_back(estate);
	}

	// 新敵グループのルール・連戦状態を更新
	current_troop_id = next_tid;
	set_max_enemy_count(next_troop->get_max_enemy_count());
	set_escape_success_rate(next_troop->get_escape_success_rate());
	set_escape_affected_by_enemy_level(next_troop->get_escape_affected_by_enemy_level());
	set_troop_battle_rules(
			next_troop->get_victory_condition(),
			next_troop->get_victory_target_slot_indices(),
			next_troop->get_turn_limit_result(),
			next_troop->get_turn_limit_turns());
	apply_formations_to_battlers();
	const godot::String next_ce_end = next_troop->get_common_event_chain_end().strip_edges();
	if (!next_ce_end.is_empty()) {
		last_chain_end_common_event_id = next_ce_end;
	}

	summon_count_by_tag.clear();
	overwritten_defeated_enemies.clear();
	pending_chain_info = godot::Dictionary();
	active_covers.clear();
	active_actor_id = -1;
	remaining_actions_for_actor = 0;
	current_actor_action_ordinal = 1;
	pending_action.unref();
	pre_action_notified = false;
	event_paused = false;

	rebuild_timeline();
	reset_alive_tracking();
	for (const auto &b : battlers) {
		if (b.is_valid() && b->get_team() == BATTLE_TEAM_ENEMY) {
			emit_signal("battler_status_changed", b->get_instance_id(), b);
		}
	}

	if (is_player_defeated() || is_enemy_defeated()) {
		change_state(BATTLE_STATE_CHECK_BATTLE_END);
	} else {
		change_state(BATTLE_STATE_TURN_START);
	}
	return true;
}

void BattleManager::set_current_troop_id(const godot::String &p_troop_id) {
	current_troop_id = p_troop_id.strip_edges();
}

godot::String BattleManager::get_current_troop_id() const {
	return current_troop_id;
}

int32_t BattleManager::get_chain_battle_count() const {
	return chain_battle_count;
}

bool BattleManager::has_pending_chain_battle() const {
	return !pending_chain_info.is_empty();
}

godot::Dictionary BattleManager::get_pending_chain_info() const {
	return pending_chain_info;
}

int32_t BattleManager::get_summon_count_for_tag(const godot::String &p_tag) const {
	const std::string key(p_tag.strip_edges().utf8().get_data());
	const auto it = summon_count_by_tag.find(key);
	if (it == summon_count_by_tag.end()) {
		return 0;
	}
	return it->second;
}

bool BattleManager::can_summon_battler_id(const godot::String &p_battler_id) const {
	const godot::String bid = p_battler_id.strip_edges();
	if (bid.is_empty() || !battler_database.is_valid()) {
		return false;
	}
	return can_summon_enemy_data(battler_database->get_battler_by_id(bid));
}

void BattleManager::finalize_battle_end_state(int32_t p_end_state) {
	reset_event_battle_queues();
	apply_battle_end_status_removals();
	active_actor_id = -1;
	remaining_actions_for_actor = 0;
	change_state(p_end_state);
	emit_signal("battle_ended", p_end_state);
}

void BattleManager::apply_battle_field_from_action(
		const godot::Ref<BattleAction> &p_action,
		ActionExecutionResult &r_exec_result) {
	if (!p_action.is_valid() || !status_effect_database.is_valid()) {
		return;
	}
	const godot::String field_id = p_action->get_battle_field_status_id().strip_edges();
	if (field_id.is_empty()) {
		return;
	}
	const godot::Ref<StatusEffectData> st = status_effect_database->get_status_effect_by_id(field_id);
	if (!st.is_valid()) {
		return;
	}
	const int32_t turns = st->get_is_permanent()
			? -1
			: std::max(1, calculator.roll_int_range(st->get_min_duration(), st->get_max_duration()));
	active_battle_field_status = st;
	active_battle_field_turns = turns;
	sync_battle_field_to_all_battlers();
	r_exec_result.applied_battle_field_name = st->get_display_name();
	r_exec_result.applied_battle_field_turns = turns;
}

void BattleManager::tick_battle_field_on_turn_end() {
	if (!active_battle_field_status.is_valid()) {
		return;
	}
	if (active_battle_field_turns > 0) {
		--active_battle_field_turns;
		if (active_battle_field_turns <= 0) {
			const godot::String expired_name = active_battle_field_status->get_display_name();
			active_battle_field_status.unref();
			active_battle_field_turns = 0;
			sync_battle_field_to_all_battlers();
			godot::Array msgs;
			msgs.push_back(godot::String::utf8("戦闘フィールド「") + expired_name + godot::String::utf8("」の効果が解除された！"));
			emit_signal("status_timing_processed", msgs);
		}
	}
}

void BattleManager::sync_battle_field_to_all_battlers() {
	for (const auto &b : battlers) {
		if (b.is_valid()) {
			b->set_battle_field_status(active_battle_field_status);
			emit_signal("battler_status_changed", b->get_instance_id(), b);
		}
	}
}

void BattleManager::handle_round_end() {
	// 状態異常の終了タイミング: ターン終了時（全バトラー：生存・戦闘不能を問わず処理）
	process_status_end_timing_for_all(STATUS_END_TIMING_TURN_END);
	// 変化戦闘フィールド：ターン終了時に設定ターン数で解除
	tick_battle_field_on_turn_end();
	emit_signal("turn_ended", turn_number);
	// ジャマー：ターン終了時
	if (process_timing_jammers(JAMMER_TRIGGER_TURN_END)) {
		apply_battle_end_status_removals();
		change_state(BATTLE_STATE_ESCAPED);
		emit_signal("battle_ended", BATTLE_STATE_ESCAPED);
		return;
	}

	// ターン終了時の効果（スリップダメージ等）で決着がついた場合は優先順位に従い勝敗判定
	const bool player_lost = is_player_defeated();
	const bool enemy_lost = is_enemy_defeated();
	if (player_lost && enemy_lost) {
		finalize_battle_end_state(BATTLE_STATE_DRAW);
		return;
	}
	if (player_lost) {
		finalize_battle_end_state(BATTLE_STATE_DEFEAT);
		return;
	}
	if (enemy_lost) {
		finalize_victory();
		return;
	}

	// 敵グループ：ターン経過での勝利判定（設定ターン到達時）
	if (troop_turn_limit_turns > 0 && turn_number >= troop_turn_limit_turns) {
		switch (troop_turn_limit_result) {
			case TROOP_TURN_RESULT_VICTORY:
				finalize_victory();
				return;
			case TROOP_TURN_RESULT_DEFEAT:
				finalize_battle_end_state(BATTLE_STATE_DEFEAT);
				return;
			case TROOP_TURN_RESULT_DRAW:
				finalize_battle_end_state(BATTLE_STATE_DRAW);
				return;
			case TROOP_TURN_RESULT_ABORT:
				finalize_battle_end_state(BATTLE_STATE_ABORTED);
				return;
			default:
				break;
		}
	}

	if (battle_mode == BATTLE_MODE_ATB) {
		++turn_number;
		for (const auto &b : battlers) {
			if (b.is_valid()) {
				b->set_current_turn_context(turn_number);
			}
		}
		emit_signal("turn_started", turn_number);
		process_status_end_timing_for_all(STATUS_END_TIMING_TURN_START);
		process_reserved_skills_on_turn_start();
		if (current_state == BATTLE_STATE_ESCAPED) {
			return;
		}
		if (process_timing_jammers(JAMMER_TRIGGER_TURN_START)) {
			apply_battle_end_status_removals();
			change_state(BATTLE_STATE_ESCAPED);
			emit_signal("battle_ended", BATTLE_STATE_ESCAPED);
			return;
		}
		change_state(BATTLE_STATE_TIMELINE_TICK);
	} else {
		change_state(BATTLE_STATE_TURN_START);
	}
}

void BattleManager::handle_check_battle_end() {
	update_dynamic_back_rows();
	// 勝敗判定の優先順位: 1. 引き分け（敵全滅 ＆ 味方全滅） → 2. 敗北（味方全滅） → 3. 勝利（敵全滅）
	const bool player_lost = is_player_defeated();
	const bool enemy_lost = is_enemy_defeated();

	if (player_lost && enemy_lost) {
		finalize_battle_end_state(BATTLE_STATE_DRAW);
		return;
	}
	if (player_lost) {
		finalize_battle_end_state(BATTLE_STATE_DEFEAT);
		return;
	}
	if (enemy_lost) {
		finalize_victory();
		return;
	}

	// イベントコマンド「戦闘行動の強制」の割り込みキューがあれば最優先で実行
	if (try_pop_and_start_forced_action()) {
		return;
	}

	// 連続行動が残っている場合は同じ行動者の次のコマンド入力へ遷移
	if (active_actor_id >= 0 && remaining_actions_for_actor > 0) {
		const godot::Ref<BattlerState> actor = find_battler_internal(active_actor_id);
		if (actor.is_valid() && actor->is_alive()) {
			if (try_begin_restricted_action(actor)) {
				return;
			}
			change_state(BATTLE_STATE_WAIT_FOR_COMMAND);
			emit_signal("command_requested", active_actor_id, actor);
			return;
		}
		if (timeline && actor.is_valid()) {
			timeline->on_action_completed(actor);
		}
		active_actor_id = -1;
		remaining_actions_for_actor = 0;
	}

	if (timeline && timeline->is_round_finished(battlers)) {
		handle_round_end();
	} else if (battle_mode == BATTLE_MODE_ATB) {
		int32_t alive_total = 0;
		for (const auto &b : battlers) {
			if (b.is_valid() && b->is_alive()) {
				++alive_total;
			}
		}
		if (alive_total > 0 && atb_turn_action_counter >= alive_total) {
			atb_turn_action_counter = 0;
			handle_round_end();
		} else {
			change_state(BATTLE_STATE_TIMELINE_TICK);
		}
	} else {
		change_state(BATTLE_STATE_TIMELINE_TICK);
	}
}

void BattleManager::emit_atb_update() {
	godot::PackedInt32Array ids;
	godot::PackedFloat64Array gauges;
	ids.resize(static_cast<int64_t>(battlers.size()));
	gauges.resize(static_cast<int64_t>(battlers.size()));

	for (size_t i = 0; i < battlers.size(); ++i) {
		if (battlers[i].is_valid()) {
			ids[static_cast<int64_t>(i)] = battlers[i]->get_instance_id();
			gauges[static_cast<int64_t>(i)] = battlers[i]->get_atb_ratio();
		} else {
			ids[static_cast<int64_t>(i)] = -1;
			gauges[static_cast<int64_t>(i)] = 0.0;
		}
	}

	emit_signal("atb_updated", ids, gauges);
}

godot::Dictionary BattleManager::convert_execution_result_to_dict(const ActionExecutionResult &p_result) const {
	godot::Dictionary dict;
	dict["actor_id"] = p_result.actor_id;
	dict["action_type"] = p_result.action_type;
	dict["damage_type"] = p_result.damage_type;
	dict["skill_id"] = p_result.skill_id;
	dict["action_name"] = p_result.action_name;
	dict["use_message"] = p_result.use_message;
	dict["activation_count"] = p_result.activation_count;
	dict["actor_hp_delta"] = p_result.actor_hp_delta;
	dict["actor_mp_delta"] = p_result.actor_mp_delta;
	dict["actor_tp_delta"] = p_result.actor_tp_delta;
	dict["actor_gold_delta"] = p_result.actor_gold_delta;
	dict["actor_var_cost_key"] = p_result.actor_var_cost_key;
	dict["actor_var_cost_delta"] = p_result.actor_var_cost_delta;
	dict["consumed_items"] = p_result.consumed_items;
	dict["consumed_equipments"] = p_result.consumed_equipments;
	dict["gained_items"] = p_result.gained_items;
	dict["gained_equipments"] = p_result.gained_equipments;
	dict["used_equipment_id"] = p_result.used_equipment_id;
	dict["transform_result_name"] = p_result.transform_result_name;
	godot::Array item_learned_arr;
	for (const auto &sn : p_result.item_learned_skill_names) {
		item_learned_arr.push_back(sn);
	}
	dict["item_learned_skills"] = item_learned_arr;
	godot::Array item_growth_arr;
	for (const auto &gm : p_result.item_stat_growth_messages) {
		item_growth_arr.push_back(gm);
	}
	dict["item_stat_growth_messages"] = item_growth_arr;
	dict["actor_regen_hp_delta"] = p_result.actor_regen_hp_delta;
	dict["actor_regen_mp_delta"] = p_result.actor_regen_mp_delta;
	dict["actor_regen_tp_delta"] = p_result.actor_regen_tp_delta;
	dict["remaining_actions"] = p_result.remaining_actions;
	dict["succeeded"] = p_result.succeeded;
	dict["failure_reason"] = p_result.failure_reason;
	dict["applied_cover_summary"] = p_result.applied_cover_summary;

	godot::Array targets_array;
	for (const auto &target_effect : p_result.target_results) {
		targets_array.push_back(target_effect.to_dictionary());
	}
	dict["targets"] = targets_array;

	godot::Array self_applied_arr;
	for (size_t i = 0; i < p_result.self_applied_status_names.size(); ++i) {
		godot::Dictionary s;
		s["name"] = p_result.self_applied_status_names[i];
		s["turns"] = (i < p_result.self_applied_status_turns.size()) ? p_result.self_applied_status_turns[i] : 0;
		self_applied_arr.push_back(s);
	}
	dict["self_applied_statuses"] = self_applied_arr;

	godot::Array self_removed_arr;
	for (const auto &name : p_result.self_removed_status_names) {
		self_removed_arr.push_back(name);
	}
	dict["self_removed_statuses"] = self_removed_arr;

	godot::Array expired_array;
	for (const auto &mod_name : p_result.expired_modifiers) {
		expired_array.push_back(mod_name);
	}
	dict["expired_modifiers"] = expired_array;

	godot::Array status_msg_arr;
	for (const auto &m : p_result.status_messages) {
		status_msg_arr.push_back(m);
	}
	dict["status_messages"] = status_msg_arr;
	dict["aoe_expanded"] = p_result.aoe_expanded;
	dict["restricted_action_mode"] = p_result.restricted_action_mode;
	dict["escape_failed"] = p_result.escape_failed;
	dict["is_followup"] = p_result.is_followup;
	dict["is_reserved_trigger"] = p_result.is_reserved_trigger;
	dict["is_jammer"] = p_result.is_jammer;
	dict["jammer_interrupted"] = p_result.jammer_interrupted;
	dict["jammer_trigger_type"] = p_result.jammer_trigger_type;
	dict["jammer_message"] = p_result.jammer_message;
	dict["chain_limit_exceeded"] = p_result.chain_limit_exceeded;
	dict["actor_escaped"] = p_result.actor_escaped;
	dict["chain_depth"] = p_result.chain_depth;
	dict["is_mimic"] = p_result.is_mimic;
	dict["mimic_source_action_name"] = p_result.mimic_source_action_name;
	dict["is_capture_release"] = p_result.is_capture_release;
	dict["total_stolen_gold"] = p_result.total_stolen_gold;
	dict["enemy_full_heal_triggered"] = p_result.enemy_full_heal_triggered;
	dict["enemy_full_heal_blocked"] = p_result.enemy_full_heal_blocked;
	dict["enemy_full_heal_amount"] = p_result.enemy_full_heal_amount;
	dict["enemy_full_heal_animation_set_id"] = p_result.enemy_full_heal_animation_set_id;
	dict["applied_battle_field_name"] = p_result.applied_battle_field_name;
	dict["applied_battle_field_turns"] = p_result.applied_battle_field_turns;
	dict["react_triggered"] = p_result.react_triggered;
	dict["react_reason"] = p_result.react_reason;
	dict["use_cutin"] = p_result.use_cutin;
	return dict;
}

bool BattleManager::has_alive_battler_in_team(int32_t p_team) const {
	// 全員が「戦闘不能」または「全滅状態(INSTANT_DEATH_WIPE_STATE)」であれば全滅とみなす
	for (const auto &battler : battlers) {
		if (battler.is_valid() && battler->get_team() == p_team && !battler->is_defeated_or_wiped()) {
			return true;
		}
	}
	return false;
}

bool BattleManager::is_player_defeated() const {
	const int32_t defeat_cond = game_system_database.is_valid()
			? game_system_database->get_battle_defeat_condition()
			: BATTLE_DEFEAT_ALL_KO;
	if (defeat_cond == BATTLE_DEFEAT_LEADER_KO) {
		for (const auto &battler : battlers) {
			if (battler.is_valid() && battler->get_team() == BATTLE_TEAM_PLAYER) {
				// 先頭（リーダー）が戦闘不能・全滅状態なら敗北
				return battler->is_defeated_or_wiped();
			}
		}
		return true;
	}
	return !has_alive_battler_in_team(BATTLE_TEAM_PLAYER);
}

bool BattleManager::is_enemy_defeated() const {
	if (troop_victory_condition == TROOP_VICTORY_SPECIFIC_ENEMIES && !troop_victory_target_slots.is_empty()) {
		bool found_any_target = false;
		for (const auto &battler : battlers) {
			if (!battler.is_valid() || battler->get_team() != BATTLE_TEAM_ENEMY) {
				continue;
			}
			const int32_t sidx = battler->get_troop_slot_index();
			if (troop_victory_target_slots.has(sidx)) {
				found_any_target = true;
				if (!battler->is_defeated_or_wiped()) {
					return false;
				}
			}
		}
		if (found_any_target) {
			return true;
		}
	}
	return !has_alive_battler_in_team(BATTLE_TEAM_ENEMY);
}

void BattleManager::set_battle_mode(int32_t p_mode) {
	const int32_t normalized = (p_mode == BATTLE_MODE_ATB) ? BATTLE_MODE_ATB : BATTLE_MODE_TURN_BASED;
	if (battle_mode == normalized) {
		return;
	}
	battle_mode = normalized;
	rebuild_timeline();

	// 戦闘中にモードを切り替えた場合、ターン制なら現在の生存者でラウンドを再構築
	if (current_state != BATTLE_STATE_IDLE &&
			current_state != BATTLE_STATE_VICTORY &&
			current_state != BATTLE_STATE_DEFEAT &&
			current_state != BATTLE_STATE_ESCAPED &&
			current_state != BATTLE_STATE_DRAW &&
			current_state != BATTLE_STATE_ABORTED &&
			timeline) {
		timeline->start_round(battlers);
	}
}

int32_t BattleManager::get_battle_mode() const {
	return battle_mode;
}

void BattleManager::set_atb_speed_scale(double p_scale) {
	atb_speed_scale = std::max(0.1, p_scale);
}

double BattleManager::get_atb_speed_scale() const {
	return atb_speed_scale;
}

void BattleManager::set_atb_wait_during_input(bool p_wait) {
	atb_wait_during_input = p_wait;
}

bool BattleManager::get_atb_wait_during_input() const {
	return atb_wait_during_input;
}

void BattleManager::set_auto_finish_presentation(bool p_auto) {
	auto_finish_presentation = p_auto;
}

bool BattleManager::get_auto_finish_presentation() const {
	return auto_finish_presentation;
}

void BattleManager::set_event_paused(bool p_paused) {
	event_paused = p_paused;
}

bool BattleManager::is_event_paused() const {
	return event_paused;
}

void BattleManager::set_can_escape(bool p_can_escape) {
	can_escape = p_can_escape;
}

bool BattleManager::get_can_escape() const {
	return can_escape;
}

void BattleManager::set_escape_success_rate(double p_rate) {
	escape_success_rate = std::clamp(p_rate, 0.0, 1.0);
}

double BattleManager::get_escape_success_rate() const {
	return escape_success_rate;
}

void BattleManager::set_escape_affected_by_enemy_level(bool p_affected) {
	escape_affected_by_enemy_level = p_affected;
}

bool BattleManager::get_escape_affected_by_enemy_level() const {
	return escape_affected_by_enemy_level;
}

double BattleManager::get_effective_escape_rate() const {
	if (!is_escape_allowed()) {
		return 0.0;
	}
	// 先制攻撃1ターン目の確定逃走（ガード節：難易度「逃走不可」以外 かつ 敵グループ逃走率1%以上）
	if (is_preemptive_first_turn_guaranteed_escape()) {
		return 1.0;
	}
	const double base_rate = std::clamp(escape_success_rate, 0.0, 1.0);
	double computed = base_rate;
	if (escape_affected_by_enemy_level) {
		const double enemy_avg = get_enemy_party_average_level();
		if (enemy_avg > 0.0) {
			const double party_avg = std::max(0.0, get_player_party_average_level());
			computed = std::clamp(base_rate * (party_avg / enemy_avg), 0.0, 1.0);
		}
	}
	const godot::Ref<BattleDifficultyData> diff = get_active_battle_difficulty();
	if (!diff.is_valid()) {
		return computed;
	}
	switch (diff->get_escape_mode()) {
		case BattleDifficultyData::ESCAPE_MODE_GUARANTEED:
			return 1.0;
		case BattleDifficultyData::ESCAPE_MODE_FORBIDDEN:
			// is_escape_allowed() を通過するのは「逃走可 かつ 逃走率100% かつ 敵レベル影響OFF」の優先ケースのみ
			return computed;
		case BattleDifficultyData::ESCAPE_MODE_RATE:
			return std::clamp(computed * BattleDifficultyData::rate_to_multiplier(diff->get_escape_rate_modifier()), 0.0, 1.0);
		default:
			return computed;
	}
}

bool BattleManager::is_escape_allowed() const {
	if (!can_escape || surprise_escape_locked) {
		return false;
	}
	const godot::Ref<BattleDifficultyData> diff = get_active_battle_difficulty();
	if (diff.is_valid() && diff->get_escape_mode() == BattleDifficultyData::ESCAPE_MODE_FORBIDDEN) {
		// イベントコマンド側で逃走可 かつ 敵グループの逃走確率が100% かつ 敵レベル影響OFFの場合はそちらを優先
		const bool troop_guaranteed_100 = (escape_success_rate >= 1.0 - 1e-6) && !escape_affected_by_enemy_level;
		if (!troop_guaranteed_100) {
			return false;
		}
	}
	return true;
}

bool BattleManager::is_preemptive_first_turn_guaranteed_escape() const {
	if (!is_escape_allowed()) {
		return false;
	}
	if (battle_initiative_result != INITIATIVE_PREEMPTIVE || turn_number != 1) {
		return false;
	}
	if (escape_success_rate < 0.01 - 1e-9) {
		return false;
	}
	const godot::Ref<BattleDifficultyData> diff = get_active_battle_difficulty();
	if (diff.is_valid() && diff->get_escape_mode() == BattleDifficultyData::ESCAPE_MODE_FORBIDDEN) {
		return false;
	}
	return true;
}

void BattleManager::set_preemptive_mode(int32_t p_mode) {
	preemptive_mode = std::clamp(p_mode, static_cast<int32_t>(PREEMPTIVE_MODE_NONE), static_cast<int32_t>(PREEMPTIVE_MODE_FORCE_SURPRISE));
}

int32_t BattleManager::get_preemptive_mode() const {
	return preemptive_mode;
}

int32_t BattleManager::get_battle_initiative_result() const {
	return battle_initiative_result;
}

bool BattleManager::is_surprise_escape_locked() const {
	return surprise_escape_locked;
}

void BattleManager::set_is_test_battle(bool p_is_test) {
	is_test_battle = p_is_test;
}

bool BattleManager::get_is_test_battle() const {
	return is_test_battle;
}

void BattleManager::set_max_enemy_count(int32_t p_count) {
	max_enemy_count = std::clamp(p_count, 1, EnemyTroopData::MAX_TROOP_ENEMIES);
}

int32_t BattleManager::get_max_enemy_count() const {
	return max_enemy_count;
}

void BattleManager::set_ally_level_cap(int32_t p_cap) {
	ally_level_cap = std::clamp(p_cap, 0, 999);
	for (auto &b : battlers) {
		if (b.is_valid() && b->get_team() == BATTLE_TEAM_PLAYER) {
			b->set_ally_level_cap(ally_level_cap);
		}
	}
}

int32_t BattleManager::get_ally_level_cap() const {
	return ally_level_cap;
}

void BattleManager::set_enemy_level_cap(int32_t p_cap) {
	enemy_level_cap = std::clamp(p_cap, 0, 999);
}

int32_t BattleManager::get_enemy_level_cap() const {
	return enemy_level_cap;
}

void BattleManager::set_enemy_spawn_level_overrides(
		const godot::PackedInt32Array &p_fixed_levels,
		const godot::PackedStringArray &p_var_keys) {
	pending_enemy_level_override_fixed = p_fixed_levels;
	pending_enemy_level_override_var_keys = p_var_keys;
}

void BattleManager::clear_enemy_spawn_level_overrides() {
	pending_enemy_level_override_fixed.clear();
	pending_enemy_level_override_var_keys.clear();
}

int32_t BattleManager::resolve_enemy_spawn_level(
		const godot::Ref<BattlerData> &p_data,
		int32_t p_fixed_override,
		const godot::String &p_var_key_override) const {
	if (!p_data.is_valid()) {
		return 1;
	}
	// 1. 敵レベル上書き通常変数（有効かつ 1 以上）
	const godot::String clean_var_key = p_var_key_override.strip_edges();
	if (!clean_var_key.is_empty() && runtime_int_vars.has(clean_var_key)) {
		const int64_t var_val = static_cast<int64_t>(runtime_int_vars[clean_var_key]);
		if (var_val >= 1) {
			return static_cast<int32_t>(std::clamp<int64_t>(var_val, 1, 999));
		}
	}
	// 2. 敵レベル上書き固定値（1 以上）
	if (p_fixed_override >= 1) {
		return std::clamp(p_fixed_override, 1, 999);
	}
	// 3. 敵バトラー本来の基準Lv（1 以上ならそのまま、0 以下なら動的レベル補正）
	const int32_t base_lv = p_data->get_level();
	if (base_lv >= 1) {
		return std::clamp(base_lv, 1, 999);
	}

	// 4. 動的レベル補正（味方平均レベルは現在の戦闘メンバー全員［戦闘不能者含む］の平均）
	const double party_avg = get_player_party_average_level();
	int32_t min_off = p_data->get_lv0_min_offset();
	int32_t max_off = p_data->get_lv0_max_offset();
	if (min_off > max_off) {
		std::swap(min_off, max_off);
	}

	double min_var = p_data->get_lv_min_variance();
	double max_var = p_data->get_lv_max_variance();
	double mult_low = std::max(0.0, 1.0 - min_var);
	double mult_high = std::max(0.0, 1.0 + max_var);
	if (mult_low > mult_high) {
		std::swap(mult_low, mult_high);
	}

	std::random_device rd;
	std::mt19937 rng(rd());
	int32_t rand_off = min_off;
	if (min_off < max_off) {
		std::uniform_int_distribution<int32_t> off_dist(min_off, max_off);
		rand_off = off_dist(rng);
	}
	double rand_mult = mult_low;
	if (mult_low < mult_high) {
		std::uniform_real_distribution<double> mult_dist(mult_low, mult_high);
		rand_mult = mult_dist(rng);
	}

	const double raw_lv = (party_avg + static_cast<double>(rand_off)) * rand_mult;
	int32_t resolved = static_cast<int32_t>(std::lround(raw_lv));

	int32_t min_lv = std::clamp(p_data->get_enemy_min_level(), 1, 999);
	int32_t max_lv = std::clamp(p_data->get_enemy_max_level(), 1, 999);
	if (min_lv > max_lv) {
		std::swap(min_lv, max_lv);
	}
	resolved = std::clamp(resolved, min_lv, max_lv);
	if (enemy_level_cap >= 1) {
		resolved = std::min(resolved, enemy_level_cap);
	}
	return std::clamp(resolved, 1, 999);
}

void BattleManager::set_enemy_troop_slot_indices(const godot::PackedInt32Array &p_slot_indices) {
	int64_t idx = 0;
	for (auto &b : battlers) {
		if (!b.is_valid() || b->get_team() != BATTLE_TEAM_ENEMY) {
			continue;
		}
		if (idx < p_slot_indices.size()) {
			b->set_troop_slot_index(p_slot_indices[idx]);
		} else {
			b->set_troop_slot_index(static_cast<int32_t>(std::min<int64_t>(idx, EnemyTroopData::MAX_TROOP_ENEMIES - 1)));
		}
		++idx;
	}
	apply_formations_to_battlers();
}

void BattleManager::refresh_formations() {
	apply_formations_to_battlers();
}

void BattleManager::apply_formations_to_battlers() {
	// 味方側: システムDBのパーティ人数別隊列設定 (1〜10人) を適用
	std::vector<godot::Ref<BattlerState>> allies;
	for (const auto &b : battlers) {
		if (b.is_valid() && b->get_team() == BATTLE_TEAM_PLAYER) {
			allies.push_back(b);
		}
	}
	const int32_t ally_count = static_cast<int32_t>(allies.size());
	for (int32_t i = 0; i < ally_count; ++i) {
		const int32_t r = game_system_database.is_valid()
				? game_system_database->get_party_member_row(ally_count, i)
				: GameSystemDatabase::get_default_formation_row(ally_count, i);
		const int32_t c = game_system_database.is_valid()
				? game_system_database->get_party_member_col(ally_count, i)
				: GameSystemDatabase::get_default_formation_col(ally_count, i);
		allies[i]->set_formation(r, c);
	}

	// 敵側: 敵グループDBが存在すれば明示設定優先＋座標自動判定（許容幅付き）を適用
	std::vector<godot::Ref<BattlerState>> enemies;
	for (const auto &b : battlers) {
		if (b.is_valid() && b->get_team() == BATTLE_TEAM_ENEMY) {
			enemies.push_back(b);
		}
	}
	const int32_t enemy_count = static_cast<int32_t>(enemies.size());
	godot::Ref<EnemyTroopData> troop;
	if (!current_troop_id.is_empty() && enemy_troop_database.is_valid()) {
		troop = enemy_troop_database->get_troop_by_id(current_troop_id);
	}
	if (troop.is_valid()) {
		const godot::Dictionary fdict = troop->compute_effective_formations(false);
		const godot::PackedInt32Array rows = fdict.get("rows", godot::PackedInt32Array());
		const godot::PackedInt32Array cols = fdict.get("cols", godot::PackedInt32Array());
		for (int32_t i = 0; i < enemy_count; ++i) {
			const int32_t sidx = std::clamp(enemies[i]->get_troop_slot_index() >= 0 ? enemies[i]->get_troop_slot_index() : i, 0, EnemyTroopData::MAX_TROOP_ENEMIES - 1);
			const int32_t r = (sidx < rows.size()) ? rows[sidx] : (sidx / 5);
			const int32_t c = (sidx < cols.size()) ? cols[sidx] : (sidx % 5);
			enemies[i]->set_formation(r, c);
		}
	} else {
		for (int32_t i = 0; i < enemy_count; ++i) {
			const int32_t r = GameSystemDatabase::get_default_formation_row(enemy_count, i);
			const int32_t c = GameSystemDatabase::get_default_formation_col(enemy_count, i);
			enemies[i]->set_formation(r, c);
		}
	}
	update_dynamic_back_rows();
}

int32_t BattleManager::get_front_row_for_team(int32_t p_team) const {
	// 陣営内の生存・未逃走メンバーのうち最小の奥行き列番号 (formation_row) を返す。全員不能/不在なら -1。
	int32_t front_row = -1;
	for (const auto &b : battlers) {
		if (!b.is_valid() || b->get_team() != p_team || !b->is_alive() || b->is_escaped()) {
			continue;
		}
		const int32_t r = b->get_formation_row();
		if (front_row < 0 || r < front_row) {
			front_row = r;
		}
	}
	return front_row;
}

void BattleManager::update_dynamic_back_rows() {
	// 元の formation_row / formation_col は書き換えず、後列補正の動的フラグ (back_row_flag) のみ再評価する。
	const int32_t teams[2] = { BATTLE_TEAM_PLAYER, BATTLE_TEAM_ENEMY };
	for (int32_t ti = 0; ti < 2; ++ti) {
		const int32_t team = teams[ti];
		const int32_t front_row = get_front_row_for_team(team);
		if (front_row < 0) {
			// 全滅またはメンバー0人の陣営は安全にスキップ
			continue;
		}
		for (const auto &b : battlers) {
			if (!b.is_valid() || b->get_team() != team) {
				continue;
			}
			const bool prev_back = b->is_back_row();
			const bool next_back = (b->get_formation_row() > front_row);
			if (prev_back != next_back) {
				b->set_back_row_active(next_back);
				emit_signal("battler_status_changed", b->get_instance_id(), b);
			}
		}
	}
}

void BattleManager::sync_shared_levels_in_battle() {
	if (!battler_database.is_valid()) {
		return;
	}
	std::unordered_map<std::string, godot::Ref<BattlerState>> root_sources;
	for (const auto &b : battlers) {
		if (!b.is_valid() || b->get_team() != BATTLE_TEAM_PLAYER || !b->get_source_data().is_valid()) {
			continue;
		}
		const godot::String bid = b->get_source_data()->get_battler_id().strip_edges();
		const godot::String root_id = battler_database->resolve_level_reference_id(bid);
		const std::string root_key(root_id.utf8().get_data());
		if (bid == root_id || root_sources.find(root_key) == root_sources.end()) {
			root_sources[root_key] = b;
		}
	}
	for (const auto &b : battlers) {
		if (!b.is_valid() || b->get_team() != BATTLE_TEAM_PLAYER || !b->get_source_data().is_valid()) {
			continue;
		}
		const godot::String bid = b->get_source_data()->get_battler_id().strip_edges();
		const godot::String root_id = battler_database->resolve_level_reference_id(bid);
		const std::string root_key(root_id.utf8().get_data());
		auto it = root_sources.find(root_key);
		if (it != root_sources.end() && it->second.is_valid() && it->second.ptr() != b.ptr()) {
			const int32_t prev_lv = b->get_level();
			b->copy_level_and_exp_from(it->second);
			if (b->get_level() != prev_lv) {
				rebuild_battler_resolved_skills(b, false);
			}
		}
	}
}

void BattleManager::set_troop_battle_rules(
		int32_t p_victory_condition,
		const godot::PackedInt32Array &p_victory_target_slots,
		int32_t p_turn_limit_result,
		int32_t p_turn_limit_turns) {
	troop_victory_condition = (p_victory_condition == TROOP_VICTORY_SPECIFIC_ENEMIES)
			? TROOP_VICTORY_SPECIFIC_ENEMIES
			: TROOP_VICTORY_ALL_ENEMIES;
	troop_victory_target_slots = p_victory_target_slots;
	troop_turn_limit_result = std::clamp(
			p_turn_limit_result,
			static_cast<int32_t>(TROOP_TURN_RESULT_VICTORY),
			static_cast<int32_t>(TROOP_TURN_RESULT_ABORT));
	troop_turn_limit_turns = std::clamp(p_turn_limit_turns, 0, 9999);
}

void BattleManager::clear_troop_battle_rules() {
	troop_victory_condition = TROOP_VICTORY_ALL_ENEMIES;
	troop_victory_target_slots.clear();
	troop_turn_limit_result = TROOP_TURN_RESULT_VICTORY;
	troop_turn_limit_turns = 0;
}

int32_t BattleManager::get_troop_victory_condition() const {
	return troop_victory_condition;
}

godot::PackedInt32Array BattleManager::get_troop_victory_target_slots() const {
	return troop_victory_target_slots;
}

int32_t BattleManager::get_troop_turn_limit_result() const {
	return troop_turn_limit_result;
}

int32_t BattleManager::get_troop_turn_limit_turns() const {
	return troop_turn_limit_turns;
}

godot::Ref<StatusEffectData> BattleManager::get_active_battle_field_status() const {
	return active_battle_field_status;
}

godot::String BattleManager::get_active_battle_field_id() const {
	return active_battle_field_status.is_valid() ? active_battle_field_status->get_status_id() : godot::String();
}

godot::String BattleManager::get_active_battle_field_name() const {
	return active_battle_field_status.is_valid() ? active_battle_field_status->get_display_name() : godot::String();
}

int32_t BattleManager::get_active_battle_field_turns() const {
	return active_battle_field_turns;
}

void BattleManager::set_battle_field_by_event(const godot::Ref<StatusEffectData> &p_status, int32_t p_turns) {
	if (!p_status.is_valid()) {
		clear_battle_field();
		return;
	}
	active_battle_field_status = p_status;
	active_battle_field_turns = (p_turns > 0) ? p_turns : -1;
	sync_battle_field_to_all_battlers();
}

void BattleManager::clear_battle_field() {
	if (!active_battle_field_status.is_valid() && active_battle_field_turns == 0) {
		return;
	}
	active_battle_field_status.unref();
	active_battle_field_turns = 0;
	for (const auto &b : battlers) {
		if (b.is_valid()) {
			b->set_battle_field_status(godot::Ref<StatusEffectData>());
		}
	}
}

double BattleManager::get_battle_exp_rate_modifier() const {
	return battle_exp_rate_modifier;
}

double BattleManager::get_battle_gold_rate_modifier() const {
	return battle_gold_rate_modifier;
}

double BattleManager::get_battle_drop_rate_modifier() const {
	return battle_drop_rate_modifier;
}

void BattleManager::set_event_reward_rate_multipliers(double p_exp_mult, double p_gold_mult, double p_drop_mult) {
	event_exp_rate_multiplier = std::max(0.0, std::isfinite(p_exp_mult) ? p_exp_mult : 1.0);
	event_gold_rate_multiplier = std::max(0.0, std::isfinite(p_gold_mult) ? p_gold_mult : 1.0);
	event_drop_rate_multiplier = std::max(0.0, std::isfinite(p_drop_mult) ? p_drop_mult : 1.0);
}

double BattleManager::get_event_exp_rate_multiplier() const {
	return event_exp_rate_multiplier;
}

double BattleManager::get_event_gold_rate_multiplier() const {
	return event_gold_rate_multiplier;
}

double BattleManager::get_event_drop_rate_multiplier() const {
	return event_drop_rate_multiplier;
}

godot::Dictionary BattleManager::get_pending_loot_items() const {
	return pending_loot_items;
}

godot::Dictionary BattleManager::get_pending_loot_equipments() const {
	return pending_loot_equipments;
}

godot::Array BattleManager::get_reserved_skills() const {
	godot::Array arr;
	for (const auto &entry : reserved_skills) {
		godot::Dictionary d;
		d["actor_id"] = entry.actor_id;
		d["skill_id"] = entry.skill_id;
		d["target_ids"] = entry.target_ids;
		d["remaining_turns"] = entry.remaining_turns;
		arr.push_back(d);
	}
	return arr;
}

int32_t BattleManager::get_action_chain_depth() const {
	return action_chain_guard.get_depth();
}

int32_t BattleManager::get_max_action_chain_depth() const {
	return action_chain_guard.max_depth;
}

void BattleManager::set_party_resources(int32_t p_gold, const godot::Dictionary &p_inventory, bool p_enforce) {
	party_gold = std::max(0, p_gold);
	party_inventory = p_inventory;
	enforce_party_resources = p_enforce;
}

int32_t BattleManager::get_party_gold() const {
	return party_gold;
}

godot::Dictionary BattleManager::get_party_inventory() const {
	return party_inventory;
}

void BattleManager::set_party_equipments(const godot::Dictionary &p_equipments) {
	party_equipments = p_equipments;
}

godot::Dictionary BattleManager::get_party_equipments() const {
	return party_equipments;
}

void BattleManager::process_status_end_timing_for_battler(
		const godot::Ref<BattlerState> &p_battler,
		int32_t p_end_timing,
		godot::Array &r_messages) {
	if (!p_battler.is_valid()) {
		return;
	}
	std::vector<godot::Ref<StatusEffectData>> expired_statuses;
	std::vector<godot::String> persist_msgs;
	const std::vector<godot::String> expired_names = p_battler->tick_status_effects_for_timing(
			p_end_timing,
			expired_statuses,
			persist_msgs);
	for (const auto &pm : persist_msgs) {
		r_messages.push_back(pm);
	}
	for (const auto &en : expired_names) {
		r_messages.push_back(p_battler->get_display_name() + godot::String::utf8(" の ") + en + godot::String::utf8(" が解除された！"));
	}
	if (!expired_statuses.empty()) {
		std::vector<godot::String> applied_names;
		std::vector<int32_t> applied_turns;
		std::vector<godot::String> st_msgs;
		bool auto_rev = false;
		calculator.handle_removed_statuses(
				p_battler,
				p_battler,
				expired_statuses,
				false,
				status_effect_database,
				applied_names,
				applied_turns,
				st_msgs,
				auto_rev,
				0);
		for (const auto &sm : st_msgs) {
			r_messages.push_back(sm);
		}
	}
}

void BattleManager::process_status_end_timing_for_all(int32_t p_end_timing) {
	godot::Array all_msgs;
	for (const auto &b : battlers) {
		if (!b.is_valid() || b->is_escaped()) {
			continue;
		}
		godot::Array b_msgs;
		process_status_end_timing_for_battler(b, p_end_timing, b_msgs);
		if (!b_msgs.is_empty()) {
			for (int64_t i = 0; i < b_msgs.size(); ++i) {
				all_msgs.push_back(b_msgs[i]);
			}
			emit_signal("battler_status_changed", b->get_instance_id(), b);
		}
	}
	if (!all_msgs.is_empty()) {
		emit_signal("status_timing_processed", all_msgs);
	}
	refresh_alive_tracking_and_emit_ko();
}

void BattleManager::apply_item_or_equip_transform_after_use(
		const godot::Ref<BattlerState> &p_actor,
		const godot::Ref<BattleAction> &p_action,
		ActionExecutionResult &r_exec_result) {
	if (!p_action.is_valid()) {
		return;
	}
	const godot::String used_eq_id = p_action->get_used_equipment_id();
	r_exec_result.used_equipment_id = used_eq_id;

	const bool use_slot_system = game_system_database.is_valid() && game_system_database->get_use_item_slots();
	// アイテムスロット制ON時の通常アイテム使用：
	// 装備時点で共有インベントリから減算済みのため、使用時は対象スロットを空にするのみで共有インベントリは一切減算しない。
	if (use_slot_system && used_eq_id.is_empty() && p_action->get_action_type() == ACTION_TYPE_ITEM) {
		const godot::String iid = p_action->get_skill_id().strip_edges();
		if (p_actor.is_valid() && !iid.is_empty()) {
			int32_t slot_idx = p_action->get_item_slot_index();
			if (slot_idx < 0 || p_actor->get_item_slot_at(slot_idx) != iid) {
				slot_idx = p_actor->find_item_slot_index(iid);
			}
			if (slot_idx >= 0) {
				p_actor->clear_item_slot(slot_idx);
			}
		}
		int32_t mode_slot = ITEM_TRANSFORM_DISAPPEAR;
		godot::String target_id_slot;
		if (skill_database.is_valid() && !iid.is_empty()) {
			const godot::Ref<SkillData> sk = skill_database->get_skill_by_id(iid);
			if (sk.is_valid()) {
				mode_slot = sk->get_transform_after_use_mode();
				target_id_slot = sk->get_transform_after_use_id();
			}
		}
		if (mode_slot == ITEM_TRANSFORM_SKILL && !target_id_slot.is_empty()) {
			godot::Ref<SkillData> to_sk = skill_database.is_valid() ? skill_database->get_skill_by_id(target_id_slot) : godot::Ref<SkillData>();
			if (to_sk.is_valid() && to_sk->get_action_type() == ACTION_TYPE_ITEM) {
				if (enforce_party_resources) {
					const int32_t have = party_inventory.has(target_id_slot) ? static_cast<int32_t>(party_inventory[target_id_slot]) : 0;
					party_inventory[target_id_slot] = have + 1;
				}
				const int32_t prev = r_exec_result.gained_items.has(target_id_slot) ? static_cast<int32_t>(r_exec_result.gained_items[target_id_slot]) : 0;
				r_exec_result.gained_items[target_id_slot] = prev + 1;
				r_exec_result.transform_result_name = to_sk->get_display_name();
			}
		} else if (mode_slot == ITEM_TRANSFORM_EQUIPMENT && !target_id_slot.is_empty()) {
			godot::Ref<EquipmentData> to_eq = equipment_database.is_valid() ? equipment_database->get_equipment_by_id(target_id_slot) : godot::Ref<EquipmentData>();
			if (to_eq.is_valid()) {
				if (enforce_party_resources) {
					const int32_t have = party_equipments.has(target_id_slot) ? static_cast<int32_t>(party_equipments[target_id_slot]) : 0;
					party_equipments[target_id_slot] = have + 1;
				}
				const int32_t prev = r_exec_result.gained_equipments.has(target_id_slot) ? static_cast<int32_t>(r_exec_result.gained_equipments[target_id_slot]) : 0;
				r_exec_result.gained_equipments[target_id_slot] = prev + 1;
				r_exec_result.transform_result_name = to_eq->get_display_name();
			}
		}
		return;
	}

	int32_t mode = ITEM_TRANSFORM_DISAPPEAR;
	godot::String target_id;

	if (!used_eq_id.is_empty()) {
		mode = ITEM_TRANSFORM_NONE;
		if (equipment_database.is_valid()) {
			const godot::Ref<EquipmentData> eq = equipment_database->get_equipment_by_id(used_eq_id);
			if (eq.is_valid()) {
				mode = eq->get_transform_after_use_mode();
				target_id = eq->get_transform_after_use_id();
			}
		}
	} else {
		mode = ITEM_TRANSFORM_DISAPPEAR;
		if (skill_database.is_valid() && !p_action->get_skill_id().is_empty()) {
			const godot::Ref<SkillData> sk = skill_database->get_skill_by_id(p_action->get_skill_id());
			if (sk.is_valid()) {
				mode = sk->get_transform_after_use_mode();
				target_id = sk->get_transform_after_use_id();
			}
		}
	}

	if (mode == ITEM_TRANSFORM_NONE) {
		return;
	}

	// 使用元を1個消費（enforce_party_resources 時のみ実際の在庫辞書を更新）
	if (!used_eq_id.is_empty()) {
		if (enforce_party_resources) {
			const int32_t have = party_equipments.has(used_eq_id) ? static_cast<int32_t>(party_equipments[used_eq_id]) : 0;
			const int32_t remain = std::max(0, have - 1);
			if (remain <= 0) {
				party_equipments.erase(used_eq_id);
			} else {
				party_equipments[used_eq_id] = remain;
			}
		}
		const int32_t prev = r_exec_result.consumed_equipments.has(used_eq_id) ? static_cast<int32_t>(r_exec_result.consumed_equipments[used_eq_id]) : 0;
		r_exec_result.consumed_equipments[used_eq_id] = prev + 1;
	} else if (!p_action->get_skill_id().is_empty()) {
		const godot::String iid = p_action->get_skill_id();
		if (enforce_party_resources) {
			const int32_t have = party_inventory.has(iid) ? static_cast<int32_t>(party_inventory[iid]) : 0;
			const int32_t remain = std::max(0, have - 1);
			if (remain <= 0) {
				party_inventory.erase(iid);
			} else {
				party_inventory[iid] = remain;
			}
		}
		const int32_t prev = r_exec_result.consumed_items.has(iid) ? static_cast<int32_t>(r_exec_result.consumed_items[iid]) : 0;
		r_exec_result.consumed_items[iid] = prev + 1;
	}

	// 変化先を1個付与
	if (mode == ITEM_TRANSFORM_SKILL && !target_id.is_empty()) {
		godot::Ref<SkillData> to_sk = skill_database.is_valid() ? skill_database->get_skill_by_id(target_id) : godot::Ref<SkillData>();
		if (to_sk.is_valid() && to_sk->get_action_type() == ACTION_TYPE_ITEM) {
			if (enforce_party_resources) {
				const int32_t have = party_inventory.has(target_id) ? static_cast<int32_t>(party_inventory[target_id]) : 0;
				party_inventory[target_id] = have + 1;
			}
			const int32_t prev = r_exec_result.gained_items.has(target_id) ? static_cast<int32_t>(r_exec_result.gained_items[target_id]) : 0;
			r_exec_result.gained_items[target_id] = prev + 1;
			r_exec_result.transform_result_name = to_sk->get_display_name();
		}
	} else if (mode == ITEM_TRANSFORM_EQUIPMENT && !target_id.is_empty()) {
		godot::Ref<EquipmentData> to_eq = equipment_database.is_valid() ? equipment_database->get_equipment_by_id(target_id) : godot::Ref<EquipmentData>();
		if (to_eq.is_valid()) {
			if (enforce_party_resources) {
				const int32_t have = party_equipments.has(target_id) ? static_cast<int32_t>(party_equipments[target_id]) : 0;
				party_equipments[target_id] = have + 1;
			}
			const int32_t prev = r_exec_result.gained_equipments.has(target_id) ? static_cast<int32_t>(r_exec_result.gained_equipments[target_id]) : 0;
			r_exec_result.gained_equipments[target_id] = prev + 1;
			r_exec_result.transform_result_name = to_eq->get_display_name();
		}
	}
}

void BattleManager::clear_party_resources() {
	enforce_party_resources = false;
	party_gold = 0;
	party_inventory.clear();
	party_equipments.clear();
}

void BattleManager::set_runtime_flags(const godot::Dictionary &p_flags) {
	runtime_flags = p_flags;
	if (condition_database.is_valid()) {
		condition_database->set_runtime_flags(runtime_flags);
	}
	for (const auto &b : battlers) {
		if (b.is_valid()) {
			b->set_runtime_flags(runtime_flags);
		}
	}
}

godot::Dictionary BattleManager::get_runtime_flags() const {
	return runtime_flags;
}

void BattleManager::set_runtime_int_vars(const godot::Dictionary &p_vars) {
	runtime_int_vars = p_vars;
}

godot::Dictionary BattleManager::get_runtime_int_vars() const {
	return runtime_int_vars;
}

void BattleManager::set_runtime_float_vars(const godot::Dictionary &p_vars) {
	runtime_float_vars = p_vars;
}

godot::Dictionary BattleManager::get_runtime_float_vars() const {
	return runtime_float_vars;
}

godot::Array BattleManager::get_active_covers() const {
	godot::Array arr;
	for (const auto &c : active_covers) {
		godot::Dictionary d;
		d["protector_id"] = c.protector_id;
		d["protected_id"] = c.protected_id;
		d["remaining_turns"] = c.remaining_turns;
		d["damage_reduction"] = c.damage_reduction;
		arr.push_back(d);
	}
	return arr;
}

void BattleManager::set_skill_database(const godot::Ref<SkillDatabase> &p_db) {
	skill_database = p_db;
}

godot::Ref<SkillDatabase> BattleManager::get_skill_database() const {
	return skill_database;
}

void BattleManager::set_battler_database(const godot::Ref<BattlerDatabase> &p_db) {
	battler_database = p_db;
}

godot::Ref<BattlerDatabase> BattleManager::get_battler_database() const {
	return battler_database;
}

void BattleManager::set_element_database(const godot::Ref<ElementDatabase> &p_db) {
	element_database = p_db;
}

godot::Ref<ElementDatabase> BattleManager::get_element_database() const {
	return element_database;
}

void BattleManager::set_status_effect_database(const godot::Ref<StatusEffectDatabase> &p_db) {
	status_effect_database = p_db;
}

godot::Ref<StatusEffectDatabase> BattleManager::get_status_effect_database() const {
	return status_effect_database;
}

void BattleManager::set_game_system_database(const godot::Ref<GameSystemDatabase> &p_db) {
	game_system_database = p_db;
	apply_game_system_settings();
}

godot::Ref<GameSystemDatabase> BattleManager::get_game_system_database() const {
	return game_system_database;
}

void BattleManager::set_condition_database(const godot::Ref<ConditionDatabase> &p_db) {
	condition_database = p_db;
}

godot::Ref<ConditionDatabase> BattleManager::get_condition_database() const {
	return condition_database;
}

void BattleManager::set_tag_condition_database(const godot::Ref<TagConditionDatabase> &p_db) {
	tag_condition_database = p_db;
}

godot::Ref<TagConditionDatabase> BattleManager::get_tag_condition_database() const {
	return tag_condition_database;
}

void BattleManager::set_equipment_database(const godot::Ref<EquipmentDatabase> &p_db) {
	equipment_database = p_db;
}

godot::Ref<EquipmentDatabase> BattleManager::get_equipment_database() const {
	return equipment_database;
}

void BattleManager::set_equipment_slot_database(const godot::Ref<EquipmentSlotDatabase> &p_db) {
	equipment_slot_database = p_db;
}

godot::Ref<EquipmentSlotDatabase> BattleManager::get_equipment_slot_database() const {
	return equipment_slot_database;
}

void BattleManager::set_enemy_troop_database(const godot::Ref<EnemyTroopDatabase> &p_db) {
	enemy_troop_database = p_db;
}

godot::Ref<EnemyTroopDatabase> BattleManager::get_enemy_troop_database() const {
	return enemy_troop_database;
}

void BattleManager::set_battle_difficulty_database(const godot::Ref<BattleDifficultyDatabase> &p_db) {
	battle_difficulty_database = p_db;
}

godot::Ref<BattleDifficultyDatabase> BattleManager::get_battle_difficulty_database() const {
	return battle_difficulty_database;
}

void BattleManager::set_current_difficulty_id(const godot::String &p_id) {
	current_difficulty_id = p_id.strip_edges();
}

godot::String BattleManager::get_current_difficulty_id() const {
	return current_difficulty_id;
}

godot::Ref<BattleDifficultyData> BattleManager::get_active_battle_difficulty() const {
	if (!battle_difficulty_database.is_valid() || current_difficulty_id.is_empty()) {
		return godot::Ref<BattleDifficultyData>();
	}
	return battle_difficulty_database->get_difficulty_by_id(current_difficulty_id);
}

void BattleManager::set_icon_set_database(const godot::Ref<IconSetDatabase> &p_db) {
	icon_set_database = p_db;
}

godot::Ref<IconSetDatabase> BattleManager::get_icon_set_database() const {
	return icon_set_database;
}

void BattleManager::set_animation_set_database(const godot::Ref<AnimationSetDatabase> &p_db) {
	animation_set_database = p_db;
}

godot::Ref<AnimationSetDatabase> BattleManager::get_animation_set_database() const {
	return animation_set_database;
}

void BattleManager::set_animation_part_database(const godot::Ref<AnimationPartDatabase> &p_db) {
	animation_part_database = p_db;
}

godot::Ref<AnimationPartDatabase> BattleManager::get_animation_part_database() const {
	return animation_part_database;
}

bool BattleManager::is_skill_visible_for_battler(int32_t p_battler_id, const godot::Ref<SkillData> &p_skill) const {
	const godot::Ref<BattlerState> battler = find_battler_internal(p_battler_id);
	if (!battler.is_valid() || !p_skill.is_valid()) {
		return false;
	}
	if (p_skill->get_action_type() == ACTION_TYPE_PASSIVE && p_skill->get_is_hidden()) {
		return false;
	}
	if (p_skill->get_usable_in_test_only() && !is_test_battle) {
		return false;
	}
	const godot::String disp_cond_id = p_skill->get_display_condition_id();
	if (!disp_cond_id.is_empty()) {
		if (!condition_database.is_valid()) {
			return false;
		}
		const godot::Dictionary *flags_ptr = runtime_flags.is_empty() ? nullptr : &runtime_flags;
		if (!condition_database->evaluate_condition_raw(disp_cond_id, battler.ptr(), std::max(1, turn_number), tag_condition_database, p_skill->get_skill_tags(), flags_ptr)) {
			return false;
		}
	}
	return true;
}

bool BattleManager::can_battler_use_skill(int32_t p_battler_id, const godot::Ref<SkillData> &p_skill) const {
	const godot::Ref<BattlerState> battler = find_battler_internal(p_battler_id);
	if (!battler.is_valid() || !p_skill.is_valid()) {
		return false;
	}
	if (!p_skill->get_usable_in_battle()) {
		return false;
	}
	// 逃走スキル：味方側は逃走不可の戦闘で選択不可にする
	if (p_skill->get_is_escape_skill() && battler->get_team() == BATTLE_TEAM_PLAYER && !can_escape) {
		return false;
	}
	// 捕獲したのを放つ：未捕獲時は使用不可
	if (p_skill->get_release_captured_skill() && !battler->has_captured_skill()) {
		return false;
	}
	if (p_skill->get_usable_in_test_only() && !is_test_battle) {
		return false;
	}
	if (!is_skill_visible_for_battler(p_battler_id, p_skill)) {
		return false;
	}
	if (!battler->can_use_skill(p_skill)) {
		return false;
	}
	// アイテムスロット制：有効時、味方がアイテムを使用する場合はスロットセット必須
	if (battler->get_team() == BATTLE_TEAM_PLAYER &&
			p_skill->get_action_type() == ACTION_TYPE_ITEM &&
			game_system_database.is_valid() &&
			game_system_database->get_use_item_slots()) {
		if (!battler->has_item_in_slots(p_skill->get_skill_id())) {
			return false;
		}
	}
	const godot::String use_cond_id = p_skill->get_use_condition_id();
	if (!use_cond_id.is_empty()) {
		if (!condition_database.is_valid()) {
			return false;
		}
		const godot::Dictionary *flags_ptr = runtime_flags.is_empty() ? nullptr : &runtime_flags;
		if (!condition_database->evaluate_condition_raw(use_cond_id, battler.ptr(), std::max(1, turn_number), tag_condition_database, p_skill->get_skill_tags(), flags_ptr)) {
			return false;
		}
	}
	// 味方側の消費所持金・消費変数・消費アイテム判定
	if (battler->get_team() == BATTLE_TEAM_PLAYER && enforce_party_resources) {
		const int32_t req_gold = battler->get_effective_skill_gold_cost(p_skill, party_gold);
		if (party_gold < req_gold) {
			return false;
		}
		const godot::String var_key = p_skill->get_var_cost_key();
		if (!var_key.is_empty()) {
			const int64_t cur_var = runtime_int_vars.has(var_key) ? static_cast<int64_t>(runtime_int_vars[var_key]) : 0;
			const int64_t req_var = battler->get_effective_skill_var_cost(p_skill, cur_var);
			if (cur_var < req_var) {
				return false;
			}
		}
		godot::Dictionary req_map;
		const bool item_slot_enabled = game_system_database.is_valid() && game_system_database->get_use_item_slots();
		if (!item_slot_enabled && p_skill->get_action_type() == ACTION_TYPE_ITEM && !p_skill->get_skill_id().is_empty()) {
			req_map[p_skill->get_skill_id()] = 1;
		}
		const godot::TypedArray<ItemCostEntry> item_costs = p_skill->get_item_costs();
		if (!item_costs.is_empty()) {
			for (int64_t i = 0; i < item_costs.size(); ++i) {
				const godot::Ref<ItemCostEntry> entry = item_costs[i];
				if (!entry.is_valid() || entry->get_item_id().is_empty() || entry->get_count() <= 0) {
					continue;
				}
				const godot::String iid = entry->get_item_id();
				const int32_t prev = req_map.has(iid) ? static_cast<int32_t>(req_map[iid]) : 0;
				req_map[iid] = prev + entry->get_count();
			}
		}
		if (!req_map.is_empty()) {
			const godot::Array keys = req_map.keys();
			for (int64_t i = 0; i < keys.size(); ++i) {
				const godot::String iid = godot::String(keys[i]);
				const int32_t need = static_cast<int32_t>(req_map[iid]);
				const int32_t have = party_inventory.has(iid) ? static_cast<int32_t>(party_inventory[iid]) : 0;
				if (have < need) {
					return false;
				}
			}
		}
	}
	return true;
}

void BattleManager::apply_game_system_settings() {
	if (!game_system_database.is_valid()) {
		return;
	}
	set_battle_mode(game_system_database->get_battle_mode());
	set_atb_speed_scale(game_system_database->get_atb_speed_scale());
	// コマンド入力中の ATB ゲージ停止を保証
	set_atb_wait_during_input(true);
	// ガード率発動時のダメージ軽減率・クリティカル時属性耐性無視・反射倍率等を計算機へ反映
	calculator.set_guard_damage_reduction_rate(game_system_database->get_guard_damage_reduction_rate());
	calculator.set_game_system_database(game_system_database);
	if (timeline) {
		timeline->set_agility_atb_variance(game_system_database->get_agility_atb_variance());
	}
	for (const auto &b : battlers) {
		if (b.is_valid()) {
			b->set_game_system_database(game_system_database);
		}
	}
}

void BattleManager::set_random_seed(int32_t p_seed) {
	calculator.set_seed(static_cast<uint32_t>(p_seed));
	if (timeline) {
		timeline->set_random_seed(static_cast<uint32_t>(p_seed));
	}
}

void BattleManager::start_battle(
		const godot::TypedArray<BattlerData> &p_party,
		const godot::TypedArray<BattlerData> &p_enemies) {
	// ゲームシステムDBの最新設定（ターン制 / ATB 制・速度）を反映
	apply_game_system_settings();
	change_state(BATTLE_STATE_INITIALIZING);

	battlers.clear();
	active_covers.clear();
	clear_battle_field();
	reserved_skills.clear();
	battle_exp_rate_modifier = 0.0;
	battle_gold_rate_modifier = 0.0;
	battle_drop_rate_modifier = 0.0;
	event_exp_rate_multiplier = 1.0;
	event_gold_rate_multiplier = 1.0;
	event_drop_rate_multiplier = 1.0;
	pending_loot_items.clear();
	pending_loot_equipments.clear();
	summon_count_by_tag.clear();
	overwritten_defeated_enemies.clear();
	clear_chain_reward_buffers();
	last_mimicable_action_global = MimicActionRecord{};
	last_mimicable_action_by_battler.clear();
	reset_event_battle_queues();
	action_chain_guard.reset(MAX_ACTION_CHAIN_DEPTH);
	is_executing_jammer = false;
	actor_react_count_this_turn = 0;
	actor_performed_real_action_this_turn = false;
	atb_turn_action_counter = 0;
	battlers.reserve(static_cast<size_t>(p_party.size() + p_enemies.size()));
	turn_number = 0;
	active_actor_id = -1;
	remaining_actions_for_actor = 0;
	current_actor_action_ordinal = 1;
	next_instance_id_seq = 1;
	pending_action.unref();

	int32_t next_instance_id = 1;

	for (int64_t i = 0; i < p_party.size(); ++i) {
		const godot::Ref<BattlerData> data = p_party[i];
		if (!data.is_valid()) {
			continue;
		}
		godot::Ref<BattlerState> state;
		state.instantiate();
		state->initialize_from_data(data, next_instance_id++, BATTLE_TEAM_PLAYER);
		state->set_ally_level_cap(ally_level_cap);
		apply_initial_equipment_and_auto_statuses(state, data);
		battlers.push_back(state);
	}
	next_instance_id_seq = next_instance_id;
	current_actor_action_ordinal = 1;

	for (int64_t i = 0; i < p_enemies.size(); ++i) {
		const godot::Ref<BattlerData> data = p_enemies[i];
		if (!data.is_valid()) {
			continue;
		}
		godot::Ref<BattlerState> state;
		state.instantiate();
		state->initialize_from_data(data, next_instance_id++, BATTLE_TEAM_ENEMY);
		const int32_t ov_fixed = (i < pending_enemy_level_override_fixed.size()) ? pending_enemy_level_override_fixed[i] : 0;
		const godot::String ov_var = (i < pending_enemy_level_override_var_keys.size()) ? pending_enemy_level_override_var_keys[i] : godot::String();
		const int32_t resolved_lv = resolve_enemy_spawn_level(data, ov_fixed, ov_var);
		state->set_battle_difficulty(get_active_battle_difficulty());
		state->set_level_direct(resolved_lv, true);
		state->full_recover();
		state->set_troop_slot_index(static_cast<int32_t>(std::min<int64_t>(i, EnemyTroopData::MAX_TROOP_ENEMIES - 1)));
		apply_initial_equipment_and_auto_statuses(state, data);
		battlers.push_back(state);
	}
	clear_enemy_spawn_level_overrides();
	apply_formations_to_battlers();
	sync_shared_levels_in_battle();
	next_instance_id_seq = next_instance_id;
	current_actor_action_ordinal = 1;
	event_paused = false;
	pre_action_notified = false;
	reset_alive_tracking();

	// ATB モード：戦闘開始時の初期ATBを設定（先制/不意打ちが発動した場合はそちらが優先上書き）
	if (battle_mode == BATTLE_MODE_ATB && game_system_database.is_valid()) {
		const double init_atb = game_system_database->get_initial_atb();
		if (init_atb > 0.0) {
			for (const auto &b : battlers) {
				if (b.is_valid() && b->is_alive()) {
					b->set_atb_gauge(init_atb);
				}
			}
		}
	}

	rebuild_timeline();
	evaluate_and_apply_battle_initiative();
	emit_signal("battle_started", battle_mode);
	if (battle_initiative_result != INITIATIVE_NORMAL) {
		emit_signal("battle_initiative_determined", battle_initiative_result, surprise_escape_locked);
	}
	// ジャマー：戦闘開始時
	if (process_timing_jammers(JAMMER_TRIGGER_BATTLE_START)) {
		apply_battle_end_status_removals();
		change_state(BATTLE_STATE_ESCAPED);
		emit_signal("battle_ended", BATTLE_STATE_ESCAPED);
		return;
	}

	if (is_player_defeated() || is_enemy_defeated()) {
		change_state(BATTLE_STATE_CHECK_BATTLE_END);
		return;
	}

	change_state(BATTLE_STATE_TURN_START);
}

void BattleManager::start_battle_by_ids(
		const godot::PackedStringArray &p_party_ids,
		const godot::PackedStringArray &p_enemy_ids) {
	if (!battler_database.is_valid()) {
		godot::UtilityFunctions::push_warning(godot::String::utf8("BattleManager: battler_database が設定されていないため start_battle_by_ids を実行できません。"));
		return;
	}
	const godot::TypedArray<BattlerData> party = battler_database->get_battlers_by_ids(p_party_ids);
	const godot::TypedArray<BattlerData> enemies = battler_database->get_battlers_by_ids(p_enemy_ids);
	start_battle(party, enemies);
}

void BattleManager::start_battle_with_party_states(
		const godot::TypedArray<BattlerState> &p_party_states,
		const godot::TypedArray<BattlerData> &p_enemies) {
	apply_game_system_settings();
	change_state(BATTLE_STATE_INITIALIZING);

	battlers.clear();
	active_covers.clear();
	clear_battle_field();
	reserved_skills.clear();
	battle_exp_rate_modifier = 0.0;
	battle_gold_rate_modifier = 0.0;
	battle_drop_rate_modifier = 0.0;
	event_exp_rate_multiplier = 1.0;
	event_gold_rate_multiplier = 1.0;
	event_drop_rate_multiplier = 1.0;
	pending_loot_items.clear();
	pending_loot_equipments.clear();
	summon_count_by_tag.clear();
	overwritten_defeated_enemies.clear();
	clear_chain_reward_buffers();
	last_mimicable_action_global = MimicActionRecord{};
	last_mimicable_action_by_battler.clear();
	reset_event_battle_queues();
	action_chain_guard.reset(MAX_ACTION_CHAIN_DEPTH);
	is_executing_jammer = false;
	actor_react_count_this_turn = 0;
	actor_performed_real_action_this_turn = false;
	atb_turn_action_counter = 0;
	battlers.reserve(static_cast<size_t>(p_party_states.size() + p_enemies.size()));
	turn_number = 0;
	active_actor_id = -1;
	remaining_actions_for_actor = 0;
	current_actor_action_ordinal = 1;
	next_instance_id_seq = 1;
	pending_action.unref();

	int32_t next_instance_id = 1;

	// 既存パーティ（マップ上のHP/MP/TP・レベル・経験値・装備・スキル）をそのまま引き継いで戦闘開始
	for (int64_t i = 0; i < p_party_states.size(); ++i) {
		const godot::Ref<BattlerState> state = p_party_states[i];
		if (!state.is_valid()) {
			continue;
		}
		state->prepare_for_battle_start(next_instance_id++);
		state->set_ally_level_cap(ally_level_cap);
		state->set_condition_context(condition_database, tag_condition_database, 1);
		state->set_database_context(status_effect_database, element_database);
		state->set_equipment_slot_database(equipment_slot_database);
		state->set_game_system_database(game_system_database);
		state->set_battle_field_status(active_battle_field_status);
		state->set_runtime_flags(runtime_flags);
		const godot::Ref<BattlerData> src_data = state->get_source_data();
		if (src_data.is_valid()) {
			godot::PackedStringArray extra_ids = state->get_equipment_granted_skill_ids();
			extra_ids.append_array(state->get_extra_learned_skill_ids());
			state->set_resolved_skills(
					resolve_skills_for_battler(src_data, state->get_level(), extra_ids, state->get_forgotten_skill_ids()),
					false);
		}
		// 戦闘開始時状態付与（永続・解除可）および開始時クールタイム適用
		apply_battle_start_statuses_and_cooldowns(state);
		battlers.push_back(state);
	}

	for (int64_t i = 0; i < p_enemies.size(); ++i) {
		const godot::Ref<BattlerData> data = p_enemies[i];
		if (!data.is_valid()) {
			continue;
		}
		godot::Ref<BattlerState> state;
		state.instantiate();
		state->initialize_from_data(data, next_instance_id++, BATTLE_TEAM_ENEMY);
		const int32_t ov_fixed = (i < pending_enemy_level_override_fixed.size()) ? pending_enemy_level_override_fixed[i] : 0;
		const godot::String ov_var = (i < pending_enemy_level_override_var_keys.size()) ? pending_enemy_level_override_var_keys[i] : godot::String();
		const int32_t resolved_lv = resolve_enemy_spawn_level(data, ov_fixed, ov_var);
		state->set_battle_difficulty(get_active_battle_difficulty());
		state->set_level_direct(resolved_lv, true);
		state->full_recover();
		state->set_troop_slot_index(static_cast<int32_t>(std::min<int64_t>(i, EnemyTroopData::MAX_TROOP_ENEMIES - 1)));
		apply_initial_equipment_and_auto_statuses(state, data);
		battlers.push_back(state);
	}
	clear_enemy_spawn_level_overrides();
	apply_formations_to_battlers();
	sync_shared_levels_in_battle();
	next_instance_id_seq = next_instance_id;
	current_actor_action_ordinal = 1;
	event_paused = false;
	pre_action_notified = false;
	reset_alive_tracking();

	// ATB モード：戦闘開始時の初期ATBを設定（先制/不意打ちが発動した場合はそちらが優先上書き）
	if (battle_mode == BATTLE_MODE_ATB && game_system_database.is_valid()) {
		const double init_atb = game_system_database->get_initial_atb();
		if (init_atb > 0.0) {
			for (const auto &b : battlers) {
				if (b.is_valid() && b->is_alive()) {
					b->set_atb_gauge(init_atb);
				}
			}
		}
	}

	rebuild_timeline();
	evaluate_and_apply_battle_initiative();
	emit_signal("battle_started", battle_mode);
	if (battle_initiative_result != INITIATIVE_NORMAL) {
		emit_signal("battle_initiative_determined", battle_initiative_result, surprise_escape_locked);
	}
	// ジャマー：戦闘開始時
	if (process_timing_jammers(JAMMER_TRIGGER_BATTLE_START)) {
		apply_battle_end_status_removals();
		change_state(BATTLE_STATE_ESCAPED);
		emit_signal("battle_ended", BATTLE_STATE_ESCAPED);
		return;
	}

	if (is_player_defeated() || is_enemy_defeated()) {
		change_state(BATTLE_STATE_CHECK_BATTLE_END);
		return;
	}

	change_state(BATTLE_STATE_TURN_START);
}

void BattleManager::reset_battle() {
	clear_battle_field();
	clear_troop_battle_rules();
	current_troop_id = godot::String();
	summon_count_by_tag.clear();
	overwritten_defeated_enemies.clear();
	clear_chain_reward_buffers();
	battlers.clear();
	active_covers.clear();
	reserved_skills.clear();
	battle_exp_rate_modifier = 0.0;
	battle_gold_rate_modifier = 0.0;
	battle_drop_rate_modifier = 0.0;
	event_exp_rate_multiplier = 1.0;
	event_gold_rate_multiplier = 1.0;
	event_drop_rate_multiplier = 1.0;
	battle_initiative_result = INITIATIVE_NORMAL;
	surprise_escape_locked = false;
	pending_loot_items.clear();
	pending_loot_equipments.clear();
	summon_count_by_tag.clear();
	overwritten_defeated_enemies.clear();
	clear_chain_reward_buffers();
	last_mimicable_action_global = MimicActionRecord{};
	last_mimicable_action_by_battler.clear();
	reset_event_battle_queues();
	action_chain_guard.reset(MAX_ACTION_CHAIN_DEPTH);
	is_executing_jammer = false;
	actor_react_count_this_turn = 0;
	actor_performed_real_action_this_turn = false;
	atb_turn_action_counter = 0;
	turn_number = 0;
	active_actor_id = -1;
	remaining_actions_for_actor = 0;
	current_actor_action_ordinal = 1;
	next_instance_id_seq = 1;
	pending_action.unref();
	event_paused = false;
	pre_action_notified = false;
	last_known_alive_by_battler.clear();
	rebuild_timeline();
	change_state(BATTLE_STATE_IDLE);
}

bool BattleManager::submit_action(const godot::Ref<BattleAction> &p_action) {
	if (current_state != BATTLE_STATE_WAIT_FOR_COMMAND || !p_action.is_valid()) {
		return false;
	}

	if (p_action->get_actor_id() < 0) {
		p_action->set_actor_id(active_actor_id);
	} else if (p_action->get_actor_id() != active_actor_id) {
		return false;
	}

	pending_action = p_action;
	pre_action_notified = false;
	change_state(BATTLE_STATE_EXECUTE_ACTION);
	return true;
}

int32_t BattleManager::count_alive_enemies() const {
	int32_t cnt = 0;
	for (const auto &b : battlers) {
		if (b.is_valid() && b->get_team() == BATTLE_TEAM_ENEMY && b->is_alive()) {
			++cnt;
		}
	}
	return cnt;
}

double BattleManager::get_player_party_average_level() const {
	int64_t sum_lv = 0;
	int32_t count = 0;
	for (const auto &b : battlers) {
		if (b.is_valid() && b->get_team() == BATTLE_TEAM_PLAYER) {
			sum_lv += static_cast<int64_t>(std::max(1, b->get_level()));
			++count;
		}
	}
	if (count <= 0) {
		return 1.0;
	}
	return static_cast<double>(sum_lv) / static_cast<double>(count);
}

double BattleManager::get_enemy_party_average_level() const {
	int64_t sum_lv = 0;
	int32_t count = 0;
	for (const auto &b : battlers) {
		if (b.is_valid() && b->get_team() == BATTLE_TEAM_ENEMY && b->is_alive() && !b->is_escaped()) {
			sum_lv += static_cast<int64_t>(std::max(1, b->get_level()));
			++count;
		}
	}
	if (count <= 0) {
		for (const auto &b : battlers) {
			if (b.is_valid() && b->get_team() == BATTLE_TEAM_ENEMY && !b->is_escaped()) {
				sum_lv += static_cast<int64_t>(std::max(1, b->get_level()));
				++count;
			}
		}
	}
	if (count <= 0) {
		return 0.0;
	}
	return static_cast<double>(sum_lv) / static_cast<double>(count);
}

bool BattleManager::evaluate_enemy_action_condition(
		const godot::Ref<BattlerState> &p_actor,
		const godot::Ref<EnemyActionCondition> &p_cond) const {
	if (!p_actor.is_valid() || !p_cond.is_valid()) {
		return false;
	}

	const int32_t ctype = p_cond->get_condition_type();
	const int32_t scope = p_cond->get_target_scope();
	const godot::Dictionary *flags_ptr = runtime_flags.is_empty() ? nullptr : &runtime_flags;
	const int32_t cur_turn = std::max(1, turn_number);

	if (ctype == EnemyActionCondition::ENEMY_COND_HP_RATE ||
			ctype == EnemyActionCondition::ENEMY_COND_MP_RATE ||
			ctype == EnemyActionCondition::ENEMY_COND_TP_RATE) {
		const double lo = std::min(p_cond->get_min_rate(), p_cond->get_max_rate()) - 1e-6;
		const double hi = std::max(p_cond->get_min_rate(), p_cond->get_max_rate()) + 1e-6;
		auto in_range = [&](const godot::Ref<BattlerState> &b) -> bool {
			if (!b.is_valid()) {
				return false;
			}
			double ratio = 0.0;
			if (ctype == EnemyActionCondition::ENEMY_COND_HP_RATE) {
				const int32_t mhp = b->get_max_hp();
				ratio = (mhp > 0) ? std::clamp(static_cast<double>(b->get_current_hp()) / static_cast<double>(mhp), 0.0, 1.0) : 0.0;
			} else if (ctype == EnemyActionCondition::ENEMY_COND_MP_RATE) {
				const int32_t mmp = b->get_max_mp();
				ratio = (mmp > 0) ? std::clamp(static_cast<double>(b->get_current_mp()) / static_cast<double>(mmp), 0.0, 1.0) : 0.0;
			} else {
				const int32_t mtp = b->get_max_tp();
				ratio = (mtp > 0) ? std::clamp(b->get_current_tp() / static_cast<double>(mtp), 0.0, 1.0) : 0.0;
			}
			return ratio >= lo && ratio <= hi;
		};

		switch (scope) {
			case EnemyActionCondition::ENEMY_COND_SCOPE_SELF:
				return in_range(p_actor);
			case EnemyActionCondition::ENEMY_COND_SCOPE_SINGLE_FOE: {
				for (const auto &b : battlers) {
					if (b.is_valid() && b->get_team() == BATTLE_TEAM_PLAYER && b->is_alive() && in_range(b)) {
						return true;
					}
				}
				return false;
			}
			case EnemyActionCondition::ENEMY_COND_SCOPE_SINGLE_ALLY: {
				for (const auto &b : battlers) {
					if (b.is_valid() && b->get_team() == BATTLE_TEAM_ENEMY && b->is_alive() && in_range(b)) {
						return true;
					}
				}
				return false;
			}
			case EnemyActionCondition::ENEMY_COND_SCOPE_ALL_FOES: {
				bool any = false;
				for (const auto &b : battlers) {
					if (b.is_valid() && b->get_team() == BATTLE_TEAM_PLAYER && b->is_alive()) {
						any = true;
						if (!in_range(b)) {
							return false;
						}
					}
				}
				return any;
			}
			case EnemyActionCondition::ENEMY_COND_SCOPE_ALL_ALLIES: {
				bool any = false;
				for (const auto &b : battlers) {
					if (b.is_valid() && b->get_team() == BATTLE_TEAM_ENEMY && b->is_alive()) {
						any = true;
						if (!in_range(b)) {
							return false;
						}
					}
				}
				return any;
			}
			default:
				return false;
		}
	}

	if (ctype == EnemyActionCondition::ENEMY_COND_GENERIC) {
		const godot::String cid = p_cond->get_generic_condition_id().strip_edges();
		if (cid.is_empty() || !condition_database.is_valid()) {
			return false;
		}
		auto eval_one = [&](const godot::Ref<BattlerState> &b) -> bool {
			return b.is_valid() && condition_database->evaluate_condition_raw(
					cid,
					b.ptr(),
					cur_turn,
					tag_condition_database,
					godot::PackedStringArray(),
					flags_ptr);
		};
		switch (scope) {
			case EnemyActionCondition::ENEMY_COND_SCOPE_SELF:
				return eval_one(p_actor);
			case EnemyActionCondition::ENEMY_COND_SCOPE_SINGLE_FOE: {
				for (const auto &b : battlers) {
					if (b.is_valid() && b->get_team() == BATTLE_TEAM_PLAYER && b->is_alive() && eval_one(b)) {
						return true;
					}
				}
				return false;
			}
			case EnemyActionCondition::ENEMY_COND_SCOPE_SINGLE_ALLY: {
				for (const auto &b : battlers) {
					if (b.is_valid() && b->get_team() == BATTLE_TEAM_ENEMY && b->is_alive() && eval_one(b)) {
						return true;
					}
				}
				return false;
			}
			default:
				return false;
		}
	}

	if (ctype == EnemyActionCondition::ENEMY_COND_MULTI_ACTION) {
		const int32_t idx = p_cond->get_action_index();
		if (idx <= 0) {
			return true;
		}
		return current_actor_action_ordinal == idx;
	}

	if (ctype == EnemyActionCondition::ENEMY_COND_PARTY_LEVEL) {
		const double party_lv = get_player_party_average_level();
		const double my_lv = static_cast<double>(std::max(1, p_actor->get_level()));
		switch (p_cond->get_party_level_mode()) {
			case EnemyActionCondition::PARTY_LEVEL_MODE_RANGE: {
				const int32_t lo = std::min(p_cond->get_level_min(), p_cond->get_level_max());
				const int32_t hi = std::max(p_cond->get_level_min(), p_cond->get_level_max());
				return party_lv >= (static_cast<double>(lo) - 1e-6) && party_lv <= (static_cast<double>(hi) + 1e-6);
			}
			case EnemyActionCondition::PARTY_LEVEL_MODE_STRONGER: {
				const double threshold = my_lv * (1.0 + p_cond->get_level_diff_rate());
				return party_lv >= (threshold - 1e-6);
			}
			case EnemyActionCondition::PARTY_LEVEL_MODE_WEAKER: {
				const double threshold = my_lv * (1.0 - p_cond->get_level_diff_rate());
				return party_lv <= (threshold + 1e-6);
			}
			default:
				return false;
		}
	}

	if (ctype == EnemyActionCondition::ENEMY_COND_TURN) {
		const int32_t start_t = p_cond->get_turn_start();
		const int32_t step_t = p_cond->get_turn_step();
		if (cur_turn < start_t) {
			return false;
		}
		if (step_t <= 0) {
			return cur_turn == start_t;
		}
		return ((cur_turn - start_t) % step_t) == 0;
	}

	return false;
}

bool BattleManager::evaluate_enemy_pattern_conditions(
		const godot::Ref<BattlerState> &p_actor,
		const godot::Ref<EnemyActionPattern> &p_pattern) const {
	if (!p_actor.is_valid() || !p_pattern.is_valid()) {
		return false;
	}
	const godot::TypedArray<EnemyActionCondition> conds = p_pattern->get_conditions();
	for (int64_t i = 0; i < conds.size(); ++i) {
		const godot::Ref<EnemyActionCondition> cond = conds[i];
		if (cond.is_valid() && !evaluate_enemy_action_condition(p_actor, cond)) {
			return false;
		}
	}
	return true;
}

godot::PackedInt32Array BattleManager::resolve_enemy_pattern_targets(
		const godot::Ref<BattlerState> &p_actor,
		const godot::Ref<EnemyActionPattern> &p_pattern,
		const godot::Ref<SkillData> &p_skill,
		bool &r_target_valid) {
	godot::PackedInt32Array result;
	r_target_valid = true;
	if (!p_actor.is_valid() || !p_pattern.is_valid()) {
		r_target_valid = false;
		return result;
	}

	const int32_t kind = p_pattern->get_action_kind();
	if (kind == EnemyActionPattern::ENEMY_ACTION_WAIT ||
			kind == EnemyActionPattern::ENEMY_ACTION_DEFENSE ||
			kind == EnemyActionPattern::ENEMY_ACTION_ESCAPE ||
			kind == EnemyActionPattern::ENEMY_ACTION_SUMMON ||
			kind == EnemyActionPattern::ENEMY_ACTION_TRANSFORM) {
		return result;
	}

	int32_t scope = TARGET_SCOPE_SINGLE_ENEMY;
	if (kind == EnemyActionPattern::ENEMY_ACTION_SKILL) {
		if (!p_skill.is_valid()) {
			r_target_valid = false;
			return result;
		}
		scope = p_skill->get_target_scope();
		const bool needs_single_selection = (scope == TARGET_SCOPE_SINGLE_ENEMY ||
				scope == TARGET_SCOPE_RANDOM_ENEMY ||
				scope == TARGET_SCOPE_SELF_AND_SINGLE_ENEMY ||
				scope == TARGET_SCOPE_ENEMY_ROW ||
				scope == TARGET_SCOPE_ENEMY_COL ||
				scope == TARGET_SCOPE_SINGLE_ALLY ||
				scope == TARGET_SCOPE_RANDOM_ALLY ||
				scope == TARGET_SCOPE_SINGLE_ALLY_EXCEPT_SELF);
		if (!needs_single_selection) {
			return result;
		}
	}

	const int32_t strategy = p_pattern->get_target_strategy();
	const int32_t actor_id = p_actor->get_instance_id();

	if (strategy == EnemyActionPattern::TARGET_STRATEGY_SELF) {
		if (scope == TARGET_SCOPE_SINGLE_ALLY_EXCEPT_SELF) {
			r_target_valid = false;
			return result;
		}
		result.push_back(actor_id);
		return result;
	}

	const bool is_ally_scope = (scope == TARGET_SCOPE_SINGLE_ALLY ||
			scope == TARGET_SCOPE_RANDOM_ALLY ||
			scope == TARGET_SCOPE_SINGLE_ALLY_EXCEPT_SELF);
	const int32_t target_team = is_ally_scope ? BATTLE_TEAM_ENEMY : BATTLE_TEAM_PLAYER;
	const bool exclude_self = (scope == TARGET_SCOPE_SINGLE_ALLY_EXCEPT_SELF);

	const bool is_revive_skill = (kind == EnemyActionPattern::ENEMY_ACTION_SKILL &&
			p_skill.is_valid() &&
			p_skill->get_action_type() == ACTION_TYPE_HEAL &&
			p_skill->get_revive_target());

	if (strategy == EnemyActionPattern::TARGET_STRATEGY_DEAD_RANDOM) {
		// 通常攻撃や非蘇生敵攻撃で戦闘不能対象が指定されても、生存対象には当たらないため蘇生スキル以外は対象なしとする
		if (!is_revive_skill) {
			r_target_valid = false;
			return result;
		}
		std::vector<int32_t> dead_ids;
		for (const auto &b : battlers) {
			if (b.is_valid() && b->get_team() == target_team && b->is_knocked_out()) {
				if (exclude_self && b->get_instance_id() == actor_id) {
					continue;
				}
				dead_ids.push_back(b->get_instance_id());
			}
		}
		if (dead_ids.empty()) {
			r_target_valid = false;
			return result;
		}
		const int32_t pick = calculator.roll_int_range(0, static_cast<int32_t>(dead_ids.size()) - 1);
		result.push_back(dead_ids[static_cast<size_t>(pick)]);
		return result;
	}

	std::vector<godot::Ref<BattlerState>> alive_candidates;
	const bool revive_dead_only = is_revive_skill && p_skill->get_revive_fail_if_alive();
	for (const auto &b : battlers) {
		if (!b.is_valid() || b->get_team() != target_team || b->is_escaped() || b->is_overwritten_by_summon()) {
			continue;
		}
		if (exclude_self && b->get_instance_id() == actor_id) {
			continue;
		}
		if (revive_dead_only) {
			if (b->is_knocked_out()) {
				alive_candidates.push_back(b);
			}
		} else if (is_revive_skill) {
			if (b->is_alive() || b->is_knocked_out()) {
				alive_candidates.push_back(b);
			}
		} else if (b->is_alive()) {
			alive_candidates.push_back(b);
		}
	}
	if (alive_candidates.empty()) {
		r_target_valid = false;
		return result;
	}

	auto pick_random_from = [&](const std::vector<int32_t> &p_ids) {
		if (p_ids.empty()) {
			r_target_valid = false;
			return;
		}
		const int32_t pick = calculator.roll_int_range(0, static_cast<int32_t>(p_ids.size()) - 1);
		result.push_back(p_ids[static_cast<size_t>(pick)]);
	};

	switch (strategy) {
		case EnemyActionPattern::TARGET_STRATEGY_RANDOM: {
			if (target_team == BATTLE_TEAM_PLAYER) {
				double total_w = 0.0;
				std::vector<double> weights;
				weights.reserve(alive_candidates.size());
				for (const auto &c : alive_candidates) {
					const double w = std::max(0.05, c->get_effective_target_weight());
					weights.push_back(w);
					total_w += w;
				}
				const double roll = calculator.roll_double_range(0.0, total_w);
				double acc = 0.0;
				int32_t picked_id = alive_candidates.back()->get_instance_id();
				for (size_t i = 0; i < alive_candidates.size(); ++i) {
					acc += weights[i];
					if (roll <= acc) {
						picked_id = alive_candidates[i]->get_instance_id();
						break;
					}
				}
				result.push_back(picked_id);
			} else {
				const int32_t pick = calculator.roll_int_range(0, static_cast<int32_t>(alive_candidates.size()) - 1);
				result.push_back(alive_candidates[static_cast<size_t>(pick)]->get_instance_id());
			}
			break;
		}
		case EnemyActionPattern::TARGET_STRATEGY_LOWEST_HP:
		case EnemyActionPattern::TARGET_STRATEGY_HIGHEST_HP: {
			const bool want_min = (strategy == EnemyActionPattern::TARGET_STRATEGY_LOWEST_HP);
			int32_t best_val = alive_candidates[0]->get_current_hp();
			for (const auto &c : alive_candidates) {
				const int32_t v = c->get_current_hp();
				if (want_min ? (v < best_val) : (v > best_val)) {
					best_val = v;
				}
			}
			std::vector<int32_t> tied;
			for (const auto &c : alive_candidates) {
				if (c->get_current_hp() == best_val) {
					tied.push_back(c->get_instance_id());
				}
			}
			pick_random_from(tied);
			break;
		}
		case EnemyActionPattern::TARGET_STRATEGY_LOWEST_MAX_HP:
		case EnemyActionPattern::TARGET_STRATEGY_HIGHEST_MAX_HP: {
			const bool want_min = (strategy == EnemyActionPattern::TARGET_STRATEGY_LOWEST_MAX_HP);
			int32_t best_val = alive_candidates[0]->get_max_hp();
			for (const auto &c : alive_candidates) {
				const int32_t v = c->get_max_hp();
				if (want_min ? (v < best_val) : (v > best_val)) {
					best_val = v;
				}
			}
			std::vector<int32_t> tied;
			for (const auto &c : alive_candidates) {
				if (c->get_max_hp() == best_val) {
					tied.push_back(c->get_instance_id());
				}
			}
			pick_random_from(tied);
			break;
		}
		case EnemyActionPattern::TARGET_STRATEGY_LOWEST_HP_RATE:
		case EnemyActionPattern::TARGET_STRATEGY_HIGHEST_HP_RATE: {
			const bool want_min = (strategy == EnemyActionPattern::TARGET_STRATEGY_LOWEST_HP_RATE);
			auto get_hp_rate = [](const godot::Ref<BattlerState> &c) -> double {
				const int32_t mhp = std::max(1, c->get_max_hp());
				return static_cast<double>(c->get_current_hp()) / static_cast<double>(mhp);
			};
			double best_val = get_hp_rate(alive_candidates[0]);
			for (const auto &c : alive_candidates) {
				const double r = get_hp_rate(c);
				if (want_min ? (r < best_val) : (r > best_val)) {
					best_val = r;
				}
			}
			std::vector<int32_t> tied;
			for (const auto &c : alive_candidates) {
				if (std::abs(get_hp_rate(c) - best_val) <= 1e-6) {
					tied.push_back(c->get_instance_id());
				}
			}
			pick_random_from(tied);
			break;
		}
		case EnemyActionPattern::TARGET_STRATEGY_CONDITION_RANDOM: {
			const godot::String cid = p_pattern->get_target_condition_id().strip_edges();
			if (cid.is_empty()) {
				const int32_t pick = calculator.roll_int_range(0, static_cast<int32_t>(alive_candidates.size()) - 1);
				result.push_back(alive_candidates[static_cast<size_t>(pick)]->get_instance_id());
				break;
			}
			if (!condition_database.is_valid()) {
				r_target_valid = false;
				break;
			}
			const godot::Dictionary *flags_ptr = runtime_flags.is_empty() ? nullptr : &runtime_flags;
			const int32_t cur_turn = std::max(1, turn_number);
			std::vector<int32_t> matched;
			for (const auto &c : alive_candidates) {
				if (condition_database->evaluate_condition_raw(
							cid,
							c.ptr(),
							cur_turn,
							tag_condition_database,
							godot::PackedStringArray(),
							flags_ptr)) {
					matched.push_back(c->get_instance_id());
				}
			}
			pick_random_from(matched);
			break;
		}
		default:
			r_target_valid = false;
			break;
	}

	return result;
}

godot::Ref<BattleAction> BattleManager::build_enemy_action_from_pattern(
		const godot::Ref<BattlerState> &p_actor,
		const godot::Ref<EnemyActionPattern> &p_pattern,
		bool &r_executable) {
	r_executable = false;
	if (!p_actor.is_valid() || !p_pattern.is_valid()) {
		return godot::Ref<BattleAction>();
	}

	const int32_t actor_id = p_actor->get_instance_id();
	const int32_t kind = p_pattern->get_action_kind();

	switch (kind) {
		case EnemyActionPattern::ENEMY_ACTION_ATTACK: {
			bool target_ok = false;
			const godot::PackedInt32Array targets = resolve_enemy_pattern_targets(p_actor, p_pattern, godot::Ref<SkillData>(), target_ok);
			if (!target_ok || targets.is_empty()) {
				return godot::Ref<BattleAction>();
			}
			godot::Ref<BattleAction> action;
			action.instantiate();
			action->set_action_type(ACTION_TYPE_ATTACK);
			action->set_damage_type(DAMAGE_TYPE_PHYSICAL);
			action->set_target_scope(TARGET_SCOPE_SINGLE_ENEMY);
			action->set_actor_id(actor_id);
			action->set_affected_by_weapon(true);
			action->set_repeat_by_weapon_count(true);
			action->set_action_name(godot::String::utf8("攻撃"));
			action->set_target_ids(targets);
			action->set_power_multiplier(1.0);
			r_executable = true;
			return action;
		}
		case EnemyActionPattern::ENEMY_ACTION_SKILL: {
			const godot::String sid = p_pattern->get_skill_id().strip_edges();
			if (sid.is_empty() || !skill_database.is_valid()) {
				return godot::Ref<BattleAction>();
			}
			const godot::Ref<SkillData> skill = skill_database->get_skill_by_id(sid);
			if (!skill.is_valid() || skill->get_action_type() == ACTION_TYPE_PASSIVE) {
				return godot::Ref<BattleAction>();
			}
			if (!can_battler_use_skill(actor_id, skill)) {
				return godot::Ref<BattleAction>();
			}
			bool target_ok = false;
			const godot::PackedInt32Array targets = resolve_enemy_pattern_targets(p_actor, p_pattern, skill, target_ok);
			if (!target_ok) {
				return godot::Ref<BattleAction>();
			}
			godot::Ref<BattleAction> action = skill->to_battle_action(actor_id, targets);
			if (!action.is_valid()) {
				return godot::Ref<BattleAction>();
			}
			// ランダム単体スコープのスキルに対しても「HP最低」等のターゲット戦略や「自分」指定を反映できるよう単体化
			if (!targets.is_empty()) {
				const int32_t orig_scope = action->get_target_scope();
				if (orig_scope == TARGET_SCOPE_RANDOM_ENEMY) {
					action->set_target_scope(TARGET_SCOPE_SINGLE_ENEMY);
				} else if (orig_scope == TARGET_SCOPE_RANDOM_ALLY) {
					action->set_target_scope(TARGET_SCOPE_SINGLE_ALLY);
				}
			}
			r_executable = true;
			return action;
		}
		case EnemyActionPattern::ENEMY_ACTION_WAIT: {
			godot::Ref<BattleAction> action;
			action.instantiate();
			action->set_action_type(ACTION_TYPE_WAIT);
			action->set_target_scope(TARGET_SCOPE_SELF);
			action->set_actor_id(actor_id);
			action->set_action_name(godot::String::utf8("待機"));
			action->set_use_message(godot::String::utf8("%2 は様子を見ている。"));
			r_executable = true;
			return action;
		}
		case EnemyActionPattern::ENEMY_ACTION_DEFENSE: {
			godot::Ref<BattleAction> action;
			action.instantiate();
			action->set_action_type(ACTION_TYPE_GUARD);
			action->set_target_scope(TARGET_SCOPE_SELF);
			action->set_actor_id(actor_id);
			action->set_action_name(godot::String::utf8("防御"));
			action->set_tp_gain(15.0);
			action->set_use_message(godot::String::utf8("%2 は身を守っている！"));
			r_executable = true;
			return action;
		}
		case EnemyActionPattern::ENEMY_ACTION_ESCAPE: {
			godot::Ref<BattleAction> action;
			action.instantiate();
			action->set_action_type(ACTION_TYPE_ENEMY_ESCAPE);
			action->set_target_scope(TARGET_SCOPE_SELF);
			action->set_actor_id(actor_id);
			action->set_action_name(godot::String::utf8("逃げる"));
			r_executable = true;
			return action;
		}
		case EnemyActionPattern::ENEMY_ACTION_SUMMON: {
			const godot::String summon_id = p_pattern->get_summon_battler_id().strip_edges();
			if (summon_id.is_empty() || !battler_database.is_valid()) {
				return godot::Ref<BattleAction>();
			}
			const godot::Ref<BattlerData> summon_data = battler_database->get_battler_by_id(summon_id);
			if (!can_summon_enemy_data(summon_data)) {
				return godot::Ref<BattleAction>();
			}
			godot::Ref<BattleAction> action;
			action.instantiate();
			action->set_action_type(ACTION_TYPE_ENEMY_SUMMON);
			action->set_target_scope(TARGET_SCOPE_SELF);
			action->set_actor_id(actor_id);
			action->set_action_name(godot::String::utf8("仲間を呼ぶ"));
			action->set_summon_battler_id(summon_id);
			action->set_summon_exp_reduction_rate(p_pattern->get_summon_exp_reduction_rate());
			action->set_summon_gold_reduction_rate(p_pattern->get_summon_gold_reduction_rate());
			action->set_summon_disable_drop(p_pattern->get_summon_disable_drop());
			action->set_summon_disable_steal(p_pattern->get_summon_disable_steal());
			action->set_summon_disable_item_morph(p_pattern->get_summon_disable_item_morph());
			r_executable = true;
			return action;
		}
		case EnemyActionPattern::ENEMY_ACTION_TRANSFORM: {
			const godot::String trans_id = p_pattern->get_transform_battler_id().strip_edges();
			if (trans_id.is_empty() || !battler_database.is_valid()) {
				return godot::Ref<BattleAction>();
			}
			if (!battler_database->get_battler_by_id(trans_id).is_valid()) {
				return godot::Ref<BattleAction>();
			}
			godot::Ref<BattleAction> action;
			action.instantiate();
			action->set_action_type(ACTION_TYPE_ENEMY_TRANSFORM);
			action->set_target_scope(TARGET_SCOPE_SELF);
			action->set_actor_id(actor_id);
			action->set_action_name(godot::String::utf8("変身"));
			action->set_transform_battler_id(trans_id);
			action->set_transform_hp_mp_mode(p_pattern->get_transform_hp_mp_mode());
			r_executable = true;
			return action;
		}
		default:
			return godot::Ref<BattleAction>();
	}
}

bool BattleManager::execute_enemy_ai_turn(int32_t p_actor_id) {
	if (current_state != BATTLE_STATE_WAIT_FOR_COMMAND || p_actor_id != active_actor_id) {
		return false;
	}
	const godot::Ref<BattlerState> actor = find_battler_internal(p_actor_id);
	if (!actor.is_valid() || !actor->is_alive()) {
		return false;
	}

	struct Candidate {
		godot::Ref<BattleAction> action;
		int32_t priority = 0;
	};
	std::vector<Candidate> candidates;

	const godot::Ref<BattlerData> src = actor->get_source_data();
	if (src.is_valid()) {
		const godot::TypedArray<EnemyActionPattern> patterns = src->get_action_patterns();
		for (int64_t i = 0; i < patterns.size(); ++i) {
			const godot::Ref<EnemyActionPattern> pat = patterns[i];
			if (!pat.is_valid()) {
				continue;
			}
			if (!evaluate_enemy_pattern_conditions(actor, pat)) {
				continue;
			}
			bool executable = false;
			const godot::Ref<BattleAction> act = build_enemy_action_from_pattern(actor, pat, executable);
			if (executable && act.is_valid()) {
				candidates.push_back({ act, pat->get_priority() });
			}
		}
	}

	if (candidates.empty()) {
		// 行動パターン未設定、または条件をすべて満たす候補がない場合は「待機」を行う
		godot::Ref<BattleAction> wait_action;
		wait_action.instantiate();
		wait_action->set_actor_id(p_actor_id);
		wait_action->set_action_type(ACTION_TYPE_WAIT);
		wait_action->set_target_scope(TARGET_SCOPE_SELF);
		wait_action->set_action_name(godot::String::utf8("待機"));
		wait_action->set_use_message(godot::String::utf8("%2 は様子を見ている。"));
		return submit_action(wait_action);
	}

	int32_t max_priority = candidates[0].priority;
	for (const auto &c : candidates) {
		if (c.priority > max_priority) {
			max_priority = c.priority;
		}
	}

	std::vector<Candidate> weighted_candidates;
	std::vector<int32_t> weights;
	int32_t total_weight = 0;
	for (const auto &c : candidates) {
		const int32_t w = std::max(0, 5 - (max_priority - c.priority));
		if (w > 0) {
			weighted_candidates.push_back(c);
			weights.push_back(w);
			total_weight += w;
		}
	}

	if (weighted_candidates.empty() || total_weight <= 0) {
		return submit_action(candidates[0].action);
	}

	const int32_t roll = calculator.roll_int_range(1, total_weight);
	int32_t acc = 0;
	for (size_t i = 0; i < weighted_candidates.size(); ++i) {
		acc += weights[i];
		if (roll <= acc) {
			return submit_action(weighted_candidates[i].action);
		}
	}
	return submit_action(weighted_candidates.back().action);
}

bool BattleManager::attempt_escape(int32_t p_actor_id) {
	if (current_state != BATTLE_STATE_WAIT_FOR_COMMAND || !is_escape_allowed()) {
		return false;
	}
	if (p_actor_id >= 0 && p_actor_id != active_actor_id) {
		return false;
	}

	// 先制攻撃1ターン目の確定逃走条件を満たす場合は乱数判定を行わずに必ず逃走成功とする
	const bool escaped = is_preemptive_first_turn_guaranteed_escape()
			|| calculator.roll_chance(get_effective_escape_rate());
	if (escaped) {
		apply_battle_end_status_removals();
		active_actor_id = -1;
		remaining_actions_for_actor = 0;
		current_actor_action_ordinal = 1;
		next_instance_id_seq = 1;
		pending_action.unref();
		change_state(BATTLE_STATE_ESCAPED);
		emit_signal("battle_ended", BATTLE_STATE_ESCAPED);
		return true;
	}

	// 逃走失敗時：行動を消費してターン終了処理を行い、次アクター／ターンへ進行する
	const godot::Ref<BattlerState> actor = find_battler_internal(active_actor_id);
	ActionExecutionResult exec_result;
	exec_result.actor_id = actor.is_valid() ? actor->get_instance_id() : active_actor_id;
	exec_result.action_type = ACTION_TYPE_WAIT;
	exec_result.action_name = godot::String::utf8("逃走");
	exec_result.use_message = (actor.is_valid() ? actor->get_display_name() : godot::String::utf8("パーティ"))
			+ godot::String::utf8(" は逃げ出そうとした！しかし逃げられなかった！");
	exec_result.succeeded = true;
	exec_result.escape_failed = true;
	exec_result.remaining_actions = 0;

	finish_actor_turn(actor, exec_result);
	pending_action.unref();

	emit_signal("action_executed", convert_execution_result_to_dict(exec_result));
	if (actor.is_valid()) {
		emit_signal("battler_status_changed", actor->get_instance_id(), actor);
	}

	change_state(BATTLE_STATE_WAIT_FOR_PRESENTATION);
	if (auto_finish_presentation) {
		notify_presentation_finished();
	}
	return true;
}

void BattleManager::notify_presentation_finished() {
	if (current_state != BATTLE_STATE_WAIT_FOR_PRESENTATION) {
		return;
	}
	change_state(BATTLE_STATE_CHECK_BATTLE_END);
}

int32_t BattleManager::get_current_state() const {
	return current_state;
}

int32_t BattleManager::get_turn_number() const {
	return turn_number;
}

int32_t BattleManager::get_active_actor_id() const {
	return active_actor_id;
}

godot::Ref<BattlerState> BattleManager::get_battler_state(int32_t p_battler_id) const {
	return find_battler_internal(p_battler_id);
}

godot::TypedArray<BattlerState> BattleManager::get_all_battler_states() const {
	godot::TypedArray<BattlerState> result;
	for (const auto &battler : battlers) {
		if (battler.is_valid()) {
			result.push_back(battler);
		}
	}
	return result;
}

godot::PackedInt32Array BattleManager::get_alive_battler_ids(int32_t p_team) const {
	godot::PackedInt32Array result;
	for (const auto &battler : battlers) {
		if (battler.is_valid() && battler->get_team() == p_team && battler->is_alive()) {
			result.push_back(battler->get_instance_id());
		}
	}
	return result;
}

godot::PackedInt32Array BattleManager::get_timeline_preview() const {
	if (!timeline) {
		return godot::PackedInt32Array();
	}
	return timeline->get_preview_order(battlers);
}

double BattleManager::get_auto_tactic_heal_threshold(int32_t p_tactic) {
	switch (p_tactic) {
		case AUTO_TACTIC_ATTACK:
			return 0.10;
		case AUTO_TACTIC_HEAL:
			return 0.80;
		case AUTO_TACTIC_SUPPORT:
			return 0.40;
		case AUTO_TACTIC_SAVE:
		case AUTO_TACTIC_BALANCED:
		default:
			return 0.50;
	}
}

godot::Ref<BattleAction> BattleManager::choose_auto_battle_action(
		const godot::Ref<BattlerState> &p_actor,
		int32_t p_tactic) {
	auto make_guard = [&p_actor]() -> godot::Ref<BattleAction> {
		godot::Ref<BattleAction> g;
		g.instantiate();
		g->set_action_type(ACTION_TYPE_GUARD);
		g->set_target_scope(TARGET_SCOPE_SELF);
		if (p_actor.is_valid()) {
			g->set_actor_id(p_actor->get_instance_id());
			godot::PackedInt32Array self_ids;
			self_ids.push_back(p_actor->get_instance_id());
			g->set_target_ids(self_ids);
		}
		return g;
	};

	if (!p_actor.is_valid() || !p_actor->is_alive()) {
		return make_guard();
	}

	const int32_t tactic = (p_tactic >= 0) ? p_tactic : p_actor->get_auto_battle_tactic();
	const bool is_support_only = (tactic == AUTO_TACTIC_SUPPORT);
	const bool is_save_mode = (tactic == AUTO_TACTIC_SAVE);
	const double heal_threshold = get_auto_tactic_heal_threshold(tactic);

	const int32_t actor_id = p_actor->get_instance_id();
	const int32_t ally_team = p_actor->get_team();
	const int32_t enemy_team = (ally_team == BATTLE_TEAM_PLAYER) ? BATTLE_TEAM_ENEMY : BATTLE_TEAM_PLAYER;

	std::vector<godot::Ref<BattlerState>> alive_allies;
	std::vector<godot::Ref<BattlerState>> dead_allies;
	std::vector<godot::Ref<BattlerState>> alive_enemies;
	for (const auto &b : battlers) {
		if (!b.is_valid() || b->is_escaped()) {
			continue;
		}
		if (b->get_team() == ally_team) {
			if (b->is_alive()) {
				alive_allies.push_back(b);
			} else {
				dead_allies.push_back(b);
			}
		} else if (b->is_alive()) {
			alive_enemies.push_back(b);
		}
	}

	if (alive_enemies.empty()) {
		return make_guard();
	}

	auto action_restriction_score = [](int32_t mode) -> double {
		switch (mode) {
			case ACTION_RESTRICTION_CANNOT_ACT: return 100.0;
			case ACTION_RESTRICTION_ATTACK_SELF: return 80.0;
			case ACTION_RESTRICTION_ATTACK_ALLY: return 70.0;
			case ACTION_RESTRICTION_ATTACK_ANY: return 60.0;
			case ACTION_RESTRICTION_ATTACK_ENEMY: return 30.0;
			default: return 0.0;
		}
	};

	auto skill_has_cost_or_cooldown = [](const godot::Ref<SkillData> &sk) -> bool {
		if (!sk.is_valid()) {
			return false;
		}
		if (sk->get_hp_cost() > 0 || sk->get_hp_cost_max_rate() > 0.0 ||
				sk->get_mp_cost() > 0 || sk->get_mp_cost_max_rate() > 0.0 ||
				sk->get_tp_cost() > 0.0 || sk->get_gold_cost() > 0 ||
				sk->get_var_cost() > 0 || sk->get_var_cost_rate() > 0.0 ||
				!sk->get_item_costs().is_empty()) {
			return true;
		}
		if (sk->get_cooldown_turns() > 0 || sk->get_initial_cooldown_turns() > 0 || sk->get_battle_cooldown() > 0) {
			return true;
		}
		return false;
	};

	auto can_use_auto_skill = [this, &p_actor, is_save_mode, is_support_only, &skill_has_cost_or_cooldown](const godot::Ref<SkillData> &sk) -> bool {
		if (!sk.is_valid()) {
			return false;
		}
		const int32_t at = sk->get_action_type();
		if (at == ACTION_TYPE_PASSIVE || at == ACTION_TYPE_ITEM) {
			return false;
		}
		if (!sk->get_usable_in_battle() || sk->get_is_map_teleport_skill() || sk->get_is_map_escape_skill()) {
			return false;
		}
		if (sk->get_forbid_auto_command()) {
			return false;
		}
		if (is_save_mode && skill_has_cost_or_cooldown(sk)) {
			return false;
		}
		if (is_support_only && (at == ACTION_TYPE_ATTACK || at == ACTION_TYPE_SKILL_PHYSICAL || at == ACTION_TYPE_SKILL_MAGIC)) {
			return false;
		}
		if (p_actor->get_skill_remaining_cooldown(sk) > 0 || p_actor->get_skill_remaining_battle_cooldown(sk) > 0) {
			return false;
		}
		// コスト支払可能チェック（MP/HP/TP）
		const int32_t hp_cost = sk->get_hp_cost() + static_cast<int32_t>(p_actor->get_max_hp() * sk->get_hp_cost_max_rate());
		if (hp_cost > 0 && p_actor->get_current_hp() <= hp_cost) {
			return false;
		}
		const int32_t mp_cost = p_actor->get_effective_mp_cost(sk->get_mp_cost()) + static_cast<int32_t>(p_actor->get_max_mp() * sk->get_mp_cost_max_rate());
		if (mp_cost > 0 && p_actor->get_current_mp() < mp_cost) {
			return false;
		}
		if (sk->get_tp_cost() > 0.0 && p_actor->get_current_tp() < sk->get_tp_cost()) {
			return false;
		}
		return true;
	};

	auto estimate_attack_damage = [this, &p_actor](const godot::Ref<SkillData> &sk, const godot::Ref<BattlerState> &target) -> double {
		double raw = 0.0;
		const double atk = sk.is_valid() && sk->get_damage_type() == DAMAGE_TYPE_MAGIC
				? static_cast<double>(p_actor->get_effective_magic_attack())
				: static_cast<double>(p_actor->get_effective_attack());
		const double def = sk.is_valid() && sk->get_damage_type() == DAMAGE_TYPE_MAGIC
				? static_cast<double>(target->get_effective_magic_defense())
				: static_cast<double>(target->get_effective_defense());
		if (!sk.is_valid()) {
			// 通常攻撃
			raw = std::max(1.0, atk - def * 0.5);
		} else {
			raw = atk * sk->get_attack_power_multiplier()
					+ static_cast<double>(sk->get_base_power())
					+ static_cast<double>(target->get_max_hp()) * sk->get_max_hp_power_rate()
					+ static_cast<double>(target->get_current_hp()) * sk->get_current_hp_power_rate()
					- def * 0.5 * sk->get_defense_power_multiplier();
			raw = std::max(1.0, raw);
			double elem_mult = 1.0;
			const godot::PackedStringArray elems = sk->get_element_ids();
			if (!elems.is_empty()) {
				bool has_elem = false;
				double best_elem_mult = 0.0;
				for (int64_t i = 0; i < elems.size(); ++i) {
					const godot::String eid = elems[i];
					if (eid.is_empty()) {
						continue;
					}
					// get_element_resistance() は耐性値（0.0=等倍, -0.5=弱点1.5倍, +0.5=半減, +1.0=無効）を返すため (1.0 - resist) で倍率化する
					const double resist_mult = 1.0 - target->get_element_resistance(eid);
					const double power_mult = std::max(0.0, 1.0 + p_actor->get_element_power_bonus(eid));
					const double m = resist_mult * power_mult;
					if (!has_elem || m > best_elem_mult) {
						has_elem = true;
						best_elem_mult = m;
					}
				}
				if (has_elem) {
					elem_mult = best_elem_mult;
				}
			}
			raw *= std::max(0.0, elem_mult);
		}
		if (sk.is_valid()) {
			const int32_t avg_hits = std::max(1, (sk->get_min_activations() + sk->get_max_activations()) / 2);
			raw *= static_cast<double>(avg_hits);
		}
		return std::max(0.0, raw);
	};

	auto estimate_heal_amount = [&p_actor](const godot::Ref<SkillData> &sk, const godot::Ref<BattlerState> &target) -> double {
		const double matk = static_cast<double>(p_actor->get_effective_magic_attack());
		double raw = matk * sk->get_attack_power_multiplier()
				+ static_cast<double>(sk->get_base_power())
				+ static_cast<double>(target->get_max_hp()) * sk->get_max_hp_power_rate()
				+ static_cast<double>(target->get_current_hp()) * sk->get_current_hp_power_rate();
		return std::max(0.0, raw);
	};

	auto is_all_ally_scope = [](int32_t sc) -> bool {
		return sc == TARGET_SCOPE_ALL_ALLIES || sc == TARGET_SCOPE_ALL_ALLIES_EXCEPT_SELF || sc == TARGET_SCOPE_ALL_BOTH;
	};
	auto is_all_enemy_scope = [](int32_t sc) -> bool {
		return sc == TARGET_SCOPE_ALL_ENEMIES ||
				sc == TARGET_SCOPE_SELF_AND_ALL_ENEMIES ||
				sc == TARGET_SCOPE_ALL_BOTH;
	};
	auto is_enemy_row_or_col_scope = [](int32_t sc) -> bool {
		return sc == TARGET_SCOPE_ENEMY_ROW ||
				sc == TARGET_SCOPE_ENEMY_COL ||
				sc == TARGET_SCOPE_RANDOM_ENEMY_ROW ||
				sc == TARGET_SCOPE_RANDOM_ENEMY_COL;
	};
	// 敵の横列（formation_row）または縦列（formation_col）ごとの合計スコアを評価し、
	// 指定列の場合は最良列（合計スコア, 代表敵ID）、ランダム列の場合は全生存列の期待値（平均スコア, 先頭敵ID）を返す。
	auto eval_enemy_line_scope = [&alive_enemies](int32_t sc, auto score_fn) -> std::pair<double, int32_t> {
		const bool by_row = (sc == TARGET_SCOPE_ENEMY_ROW || sc == TARGET_SCOPE_RANDOM_ENEMY_ROW);
		const bool is_random = (sc == TARGET_SCOPE_RANDOM_ENEMY_ROW || sc == TARGET_SCOPE_RANDOM_ENEMY_COL);
		std::map<int32_t, std::pair<double, int32_t>> line_totals;
		for (const auto &en : alive_enemies) {
			const int32_t line_key = by_row ? en->get_formation_row() : en->get_formation_col();
			const double s = score_fn(en);
			auto it = line_totals.find(line_key);
			if (it == line_totals.end()) {
				line_totals[line_key] = { s, en->get_instance_id() };
			} else {
				it->second.first += s;
			}
		}
		if (line_totals.empty()) {
			return { 0.0, -1 };
		}
		if (is_random) {
			double total_sum = 0.0;
			int32_t first_tid = -1;
			for (const auto &kv : line_totals) {
				total_sum += kv.second.first;
				if (first_tid < 0) {
					first_tid = kv.second.second;
				}
			}
			return { total_sum / static_cast<double>(line_totals.size()), first_tid };
		}
		double best_line_score = -1.0;
		int32_t best_line_tid = -1;
		for (const auto &kv : line_totals) {
			if (kv.second.first > best_line_score) {
				best_line_score = kv.second.first;
				best_line_tid = kv.second.second;
			}
		}
		return { std::max(0.0, best_line_score), best_line_tid };
	};

	// 使用可能なスキルを収集
	std::vector<godot::Ref<SkillData>> usable_skills;
	const godot::TypedArray<SkillData> learned = p_actor->get_skills();
	for (int64_t i = 0; i < learned.size(); ++i) {
		const godot::Ref<SkillData> sk = learned[i];
		if (can_use_auto_skill(sk)) {
			usable_skills.push_back(sk);
		}
	}

	auto build_action = [actor_id](const godot::Ref<SkillData> &sk, int32_t target_id) -> godot::Ref<BattleAction> {
		godot::PackedInt32Array tids;
		if (target_id >= 0) {
			tids.push_back(target_id);
		}
		if (!sk.is_valid()) {
			godot::Ref<BattleAction> a;
			a.instantiate();
			a->set_action_type(ACTION_TYPE_ATTACK);
			a->set_damage_type(DAMAGE_TYPE_PHYSICAL);
			a->set_target_scope(TARGET_SCOPE_SINGLE_ENEMY);
			a->set_actor_id(actor_id);
			a->set_target_ids(tids);
			a->set_affected_by_weapon(true);
			a->set_action_name(godot::String::utf8("攻撃"));
			a->set_power_multiplier(1.0);
			return a;
		}
		return sk->to_battle_action(actor_id, tids);
	};

	// ------------------------------------------------------------------------
	// 1. 回復・蘇生・状態異常解除（優先検討）
	// ------------------------------------------------------------------------
	// 1-a. 蘇生技（戦闘不能の味方がいる場合）
	if (!dead_allies.empty()) {
		double best_rev_score = 0.0;
		godot::Ref<SkillData> best_rev_sk;
		int32_t best_rev_tid = -1;
		for (const auto &sk : usable_skills) {
			if (sk->get_action_type() != ACTION_TYPE_HEAL || !sk->get_revive_target()) {
				continue;
			}
			const int32_t sc = sk->get_target_scope();
			if (is_all_ally_scope(sc)) {
				double sum = 0.0;
				for (const auto &da : dead_allies) {
					sum += 500.0 + std::min(static_cast<double>(da->get_max_hp()), estimate_heal_amount(sk, da));
				}
				if (sum > best_rev_score) {
					best_rev_score = sum;
					best_rev_sk = sk;
					best_rev_tid = dead_allies[0]->get_instance_id();
				}
			} else {
				for (const auto &da : dead_allies) {
					const double s = 500.0 + std::min(static_cast<double>(da->get_max_hp()), estimate_heal_amount(sk, da));
					if (s > best_rev_score) {
						best_rev_score = s;
						best_rev_sk = sk;
						best_rev_tid = da->get_instance_id();
					}
				}
			}
		}
		if (best_rev_sk.is_valid()) {
			return build_action(best_rev_sk, best_rev_tid);
		}
	}

	// 1-b. HP回復技（回復ライン以下の味方がいる場合・実効回復量評価）
	std::vector<godot::Ref<BattlerState>> injured_allies;
	for (const auto &a : alive_allies) {
		const double ratio = (a->get_max_hp() > 0) ? (static_cast<double>(a->get_current_hp()) / static_cast<double>(a->get_max_hp())) : 1.0;
		if (ratio <= heal_threshold) {
			injured_allies.push_back(a);
		}
	}
	if (!injured_allies.empty()) {
		double best_heal_score = 0.0;
		godot::Ref<SkillData> best_heal_sk;
		int32_t best_heal_tid = -1;
		for (const auto &sk : usable_skills) {
			if (sk->get_action_type() != ACTION_TYPE_HEAL) {
				continue;
			}
			const int32_t sc = sk->get_target_scope();
			if (is_all_ally_scope(sc)) {
				double eff_total = 0.0;
				for (const auto &a : alive_allies) {
					const double need = static_cast<double>(std::max(0, a->get_max_hp() - a->get_current_hp()));
					if (need <= 0.0) {
						continue;
					}
					const double ratio = static_cast<double>(a->get_current_hp()) / static_cast<double>(std::max(1, a->get_max_hp()));
					const double w = (ratio <= heal_threshold) ? 1.5 : 0.4;
					eff_total += std::min(need, estimate_heal_amount(sk, a)) * w;
				}
				// 回復対象が1人だけの場合は単体回復を優先しやすくする
				if (injured_allies.size() == 1) {
					eff_total *= 0.85;
				}
				if (eff_total > best_heal_score) {
					best_heal_score = eff_total;
					best_heal_sk = sk;
					best_heal_tid = injured_allies[0]->get_instance_id();
				}
			} else if (sc == TARGET_SCOPE_SELF) {
				const double need = static_cast<double>(std::max(0, p_actor->get_max_hp() - p_actor->get_current_hp()));
				const double ratio = static_cast<double>(p_actor->get_current_hp()) / static_cast<double>(std::max(1, p_actor->get_max_hp()));
				if (need > 0.0 && ratio <= heal_threshold) {
					const double s = std::min(need, estimate_heal_amount(sk, p_actor)) * 1.5;
					if (s > best_heal_score) {
						best_heal_score = s;
						best_heal_sk = sk;
						best_heal_tid = actor_id;
					}
				}
			} else {
				for (const auto &a : injured_allies) {
					if (sc == TARGET_SCOPE_SINGLE_ALLY_EXCEPT_SELF && a->get_instance_id() == actor_id) {
						continue;
					}
					const double need = static_cast<double>(std::max(0, a->get_max_hp() - a->get_current_hp()));
					const double s = std::min(need, estimate_heal_amount(sk, a)) * 1.5;
					if (s > best_heal_score) {
						best_heal_score = s;
						best_heal_sk = sk;
						best_heal_tid = a->get_instance_id();
					}
				}
			}
		}
		if (best_heal_sk.is_valid() && best_heal_score > 0.0) {
			return build_action(best_heal_sk, best_heal_tid);
		}
	}

	// 1-c. 味方のデバフ・状態異常解除（優先度加算値・行動制限優先度を反映）
	if (status_effect_database.is_valid()) {
		double best_cure_score = 0.0;
		godot::Ref<SkillData> best_cure_sk;
		int32_t best_cure_tid = -1;
		for (const auto &sk : usable_skills) {
			const godot::TypedArray<StatusRemoveEntry> rems = sk->get_status_removes();
			if (rems.is_empty()) {
				continue;
			}
			const int32_t sc = sk->get_target_scope();
			auto score_cure_target = [&rems, &action_restriction_score](const godot::Ref<BattlerState> &ally) -> double {
				double total = 0.0;
				const auto active = ally->get_active_status_data_list();
				for (const auto &st : active) {
					if (!st.is_valid() || !st->get_is_debuff()) {
						continue;
					}
					for (int64_t ri = 0; ri < rems.size(); ++ri) {
						const godot::Ref<StatusRemoveEntry> re = rems[ri];
						if (re.is_valid() && re->get_status_id() == st->get_status_id()) {
							total += (40.0 + action_restriction_score(st->get_action_restriction()) + static_cast<double>(st->get_auto_battle_priority_bonus())) * re->get_chance();
							break;
						}
					}
				}
				return total;
			};
			if (is_all_ally_scope(sc)) {
				double sum = 0.0;
				int32_t first_id = -1;
				for (const auto &a : alive_allies) {
					if (sc == TARGET_SCOPE_ALL_ALLIES_EXCEPT_SELF && a->get_instance_id() == actor_id) {
						continue;
					}
					const double cs = score_cure_target(a);
					if (cs > 0.0) {
						sum += cs;
						if (first_id < 0) first_id = a->get_instance_id();
					}
				}
				if (sum > best_cure_score) {
					best_cure_score = sum;
					best_cure_sk = sk;
					best_cure_tid = first_id;
				}
			} else if (sc == TARGET_SCOPE_SINGLE_ALLY || sc == TARGET_SCOPE_SINGLE_ALLY_EXCEPT_SELF || sc == TARGET_SCOPE_SELF) {
				for (const auto &a : alive_allies) {
					if (sc == TARGET_SCOPE_SELF && a->get_instance_id() != actor_id) continue;
					if (sc == TARGET_SCOPE_SINGLE_ALLY_EXCEPT_SELF && a->get_instance_id() == actor_id) continue;
					const double cs = score_cure_target(a);
					if (cs > best_cure_score) {
						best_cure_score = cs;
						best_cure_sk = sk;
						best_cure_tid = a->get_instance_id();
					}
				}
			}
		}
		if (best_cure_sk.is_valid() && best_cure_score > 0.0) {
			return build_action(best_cure_sk, best_cure_tid);
		}
	}

	// ------------------------------------------------------------------------
	// 2. 敵のバフ解除（補助行動）
	// ------------------------------------------------------------------------
	if (status_effect_database.is_valid()) {
		double best_dispel_score = 0.0;
		godot::Ref<SkillData> best_dispel_sk;
		int32_t best_dispel_tid = -1;
		for (const auto &sk : usable_skills) {
			const godot::TypedArray<StatusRemoveEntry> rems = sk->get_status_removes();
			if (rems.is_empty()) {
				continue;
			}
			const int32_t sc = sk->get_target_scope();
			if (sc != TARGET_SCOPE_SINGLE_ENEMY && !is_all_enemy_scope(sc) && !is_enemy_row_or_col_scope(sc) && sc != TARGET_SCOPE_RANDOM_ENEMY) {
				continue;
			}
			auto score_dispel_target = [&rems](const godot::Ref<BattlerState> &en) -> double {
				double total = 0.0;
				const auto active = en->get_active_status_data_list();
				for (const auto &st : active) {
					if (!st.is_valid() || st->get_is_debuff()) {
						continue;
					}
					for (int64_t ri = 0; ri < rems.size(); ++ri) {
						const godot::Ref<StatusRemoveEntry> re = rems[ri];
						if (re.is_valid() && re->get_status_id() == st->get_status_id()) {
							total += (35.0 + static_cast<double>(st->get_auto_battle_priority_bonus())) * re->get_chance();
							break;
						}
					}
				}
				return total;
			};
			if (is_all_enemy_scope(sc)) {
				double sum = 0.0;
				int32_t first_id = -1;
				for (const auto &en : alive_enemies) {
					const double ds = score_dispel_target(en);
					if (ds > 0.0) {
						sum += ds;
						if (first_id < 0) first_id = en->get_instance_id();
					}
				}
				if (sum > best_dispel_score) {
					best_dispel_score = sum;
					best_dispel_sk = sk;
					best_dispel_tid = first_id;
				}
			} else if (is_enemy_row_or_col_scope(sc)) {
				const auto res = eval_enemy_line_scope(sc, score_dispel_target);
				if (res.first > best_dispel_score && res.second >= 0) {
					best_dispel_score = res.first;
					best_dispel_sk = sk;
					best_dispel_tid = res.second;
				}
			} else {
				for (const auto &en : alive_enemies) {
					const double ds = score_dispel_target(en);
					if (ds > best_dispel_score) {
						best_dispel_score = ds;
						best_dispel_sk = sk;
						best_dispel_tid = en->get_instance_id();
					}
				}
			}
		}
		if (best_dispel_sk.is_valid() && best_dispel_score > 0.0) {
			return build_action(best_dispel_sk, best_dispel_tid);
		}
	}

	// ------------------------------------------------------------------------
	// 3. 攻撃・補助（範囲と有効対象数を考慮して最高スコアを選出）
	// ------------------------------------------------------------------------
	double best_score = 0.0;
	godot::Ref<SkillData> best_sk;
	bool has_best = false;
	int32_t best_tid = -1;

	const double atk_weight = (tactic == AUTO_TACTIC_ATTACK) ? 1.35 : (tactic == AUTO_TACTIC_HEAL ? 0.85 : 1.0);
	const double sup_weight = (tactic == AUTO_TACTIC_SUPPORT) ? 1.60 : (tactic == AUTO_TACTIC_ATTACK ? 0.45 : 1.0);

	// 通常攻撃候補（補助型以外）
	if (!is_support_only) {
		for (const auto &en : alive_enemies) {
			const double dmg = estimate_attack_damage(godot::Ref<SkillData>(), en);
			const double ehp = static_cast<double>(std::max(1, en->get_current_hp()));
			const double eff = std::min(ehp, dmg) + (dmg >= ehp ? ehp * 0.25 : 0.0);
			const double sc_val = eff * atk_weight;
			if (sc_val > best_score) {
				best_score = sc_val;
				best_sk.unref();
				has_best = true;
				best_tid = en->get_instance_id();
			}
		}
	}

	for (const auto &sk : usable_skills) {
		const int32_t at = sk->get_action_type();
		const int32_t sc = sk->get_target_scope();

		// 攻撃技評価
		if (!is_support_only && (at == ACTION_TYPE_ATTACK || at == ACTION_TYPE_SKILL_PHYSICAL || at == ACTION_TYPE_SKILL_MAGIC)) {
			auto score_attack_enemy = [&estimate_attack_damage, &sk](const godot::Ref<BattlerState> &en) -> double {
				const double dmg = estimate_attack_damage(sk, en);
				const double ehp = static_cast<double>(std::max(1, en->get_current_hp()));
				return std::min(ehp, dmg) + (dmg >= ehp ? ehp * 0.25 : 0.0);
			};
			if (is_all_enemy_scope(sc) || sc == TARGET_SCOPE_RANDOM_ENEMY) {
				double sum = 0.0;
				for (const auto &en : alive_enemies) {
					sum += score_attack_enemy(en);
				}
				if (sc == TARGET_SCOPE_RANDOM_ENEMY && alive_enemies.size() > 1) {
					sum /= static_cast<double>(alive_enemies.size());
				}
				const double sc_val = sum * atk_weight;
				if (sc_val > best_score) {
					best_score = sc_val;
					best_sk = sk;
					has_best = true;
					best_tid = alive_enemies[0]->get_instance_id();
				}
			} else if (is_enemy_row_or_col_scope(sc)) {
				const auto res = eval_enemy_line_scope(sc, score_attack_enemy);
				const double sc_val = res.first * atk_weight;
				if (sc_val > best_score && res.second >= 0) {
					best_score = sc_val;
					best_sk = sk;
					has_best = true;
					best_tid = res.second;
				}
			} else {
				for (const auto &en : alive_enemies) {
					const double sc_val = score_attack_enemy(en) * atk_weight;
					if (sc_val > best_score) {
						best_score = sc_val;
						best_sk = sk;
						has_best = true;
						best_tid = en->get_instance_id();
					}
				}
			}
		}

		// 補助技評価（バフ・デバフ・状態異常付与、既存重複対象は除外）
		if (at == ACTION_TYPE_BUFF_DEBUFF && status_effect_database.is_valid()) {
			const godot::TypedArray<StatusInflictEntry> infs = sk->get_status_inflicts();
			if (infs.is_empty()) {
				continue;
			}
			auto score_inflict_target = [this, &infs, &action_restriction_score](const godot::Ref<BattlerState> &tgt, bool for_enemy) -> double {
				double total = 0.0;
				for (int64_t ii = 0; ii < infs.size(); ++ii) {
					const godot::Ref<StatusInflictEntry> ie = infs[ii];
					if (!ie.is_valid() || ie->get_status_id().is_empty()) {
						continue;
					}
					// 既に同じ状態異常・バフが付与されている対象は無駄な重ねがけを避けるため除外
					if (tgt->has_status_effect(ie->get_status_id())) {
						continue;
					}
					const godot::Ref<StatusEffectData> st = status_effect_database->get_status_effect_by_id(ie->get_status_id());
					if (!st.is_valid()) {
						continue;
					}
					double base = for_enemy ? 35.0 : 30.0;
					base += action_restriction_score(st->get_action_restriction());
					base += static_cast<double>(st->get_auto_battle_priority_bonus());
					total += std::max(0.0, base) * ie->get_chance();
				}
				return total;
			};

			if (is_all_enemy_scope(sc) || is_enemy_row_or_col_scope(sc) || sc == TARGET_SCOPE_SINGLE_ENEMY || sc == TARGET_SCOPE_RANDOM_ENEMY) {
				if (is_all_enemy_scope(sc)) {
					double sum = 0.0;
					for (const auto &en : alive_enemies) sum += score_inflict_target(en, true);
					const double sc_val = sum * sup_weight;
					if (sc_val > best_score) {
						best_score = sc_val;
						best_sk = sk;
						has_best = true;
						best_tid = alive_enemies[0]->get_instance_id();
					}
				} else if (is_enemy_row_or_col_scope(sc)) {
					const auto res = eval_enemy_line_scope(sc, [&score_inflict_target](const godot::Ref<BattlerState> &en) -> double {
						return score_inflict_target(en, true);
					});
					const double sc_val = res.first * sup_weight;
					if (sc_val > best_score && res.second >= 0) {
						best_score = sc_val;
						best_sk = sk;
						has_best = true;
						best_tid = res.second;
					}
				} else {
					for (const auto &en : alive_enemies) {
						const double sc_val = score_inflict_target(en, true) * sup_weight;
						if (sc_val > best_score) {
							best_score = sc_val;
							best_sk = sk;
							has_best = true;
							best_tid = en->get_instance_id();
						}
					}
				}
			} else if (is_all_ally_scope(sc) || sc == TARGET_SCOPE_SINGLE_ALLY || sc == TARGET_SCOPE_SINGLE_ALLY_EXCEPT_SELF || sc == TARGET_SCOPE_SELF) {
				if (is_all_ally_scope(sc)) {
					double sum = 0.0;
					int32_t first_id = -1;
					for (const auto &a : alive_allies) {
						if (sc == TARGET_SCOPE_ALL_ALLIES_EXCEPT_SELF && a->get_instance_id() == actor_id) continue;
						const double s = score_inflict_target(a, false);
						if (s > 0.0) {
							sum += s;
							if (first_id < 0) first_id = a->get_instance_id();
						}
					}
					const double sc_val = sum * sup_weight;
					if (sc_val > best_score) {
						best_score = sc_val;
						best_sk = sk;
						has_best = true;
						best_tid = first_id;
					}
				} else {
					for (const auto &a : alive_allies) {
						if (sc == TARGET_SCOPE_SELF && a->get_instance_id() != actor_id) continue;
						if (sc == TARGET_SCOPE_SINGLE_ALLY_EXCEPT_SELF && a->get_instance_id() == actor_id) continue;
						const double sc_val = score_inflict_target(a, false) * sup_weight;
						if (sc_val > best_score) {
							best_score = sc_val;
							best_sk = sk;
							has_best = true;
							best_tid = a->get_instance_id();
						}
					}
				}
			}
		}
	}

	if (has_best && best_score > 0.0) {
		return build_action(best_sk, best_tid);
	}

	// 4. フォールバック：有効な行動が存在しない場合は「防御」
	return make_guard();
}

// ============================================================================
// 戦闘イベントコマンド用API（敵出現・変身・強制行動キュー割り込み）
// ============================================================================

void BattleManager::reset_event_battle_queues() {
	forced_action_queue.clear();
	is_executing_forced_action = false;
	saved_active_actor_id = -1;
	saved_remaining_actions = 0;
	saved_action_ordinal = 1;
	last_target_id_by_battler.clear();
	last_target_id_global = -1;
}

godot::Ref<BattlerState> BattleManager::find_battler_by_team_and_index(
		int32_t p_team,
		int32_t p_index_1based,
		bool p_alive_only) const {
	if (p_index_1based < 1 || p_index_1based > EnemyTroopData::MAX_TROOP_ENEMIES) {
		return godot::Ref<BattlerState>();
	}
	const int32_t target_slot = p_index_1based - 1;

	// 敵チームはまず troop_slot_index の一致を優先（スロット配置が飛び番でも直感的に一致させる）
	if (p_team == BATTLE_TEAM_ENEMY) {
		for (const auto &b : battlers) {
			if (!b.is_valid() || b->get_team() != BATTLE_TEAM_ENEMY || b->is_escaped()) {
				continue;
			}
			if (p_alive_only && !b->is_alive()) {
				continue;
			}
			if (b->get_troop_slot_index() == target_slot) {
				return b;
			}
		}
	}

	// 味方チーム、および敵スロット未設定時のフォールバック：出現順（0-based）で解決
	int32_t idx = 0;
	for (const auto &b : battlers) {
		if (!b.is_valid() || b->get_team() != p_team || b->is_escaped()) {
			continue;
		}
		if (idx == target_slot) {
			if (p_alive_only && !b->is_alive()) {
				return godot::Ref<BattlerState>();
			}
			return b;
		}
		++idx;
	}
	return godot::Ref<BattlerState>();
}

godot::Ref<BattlerState> BattleManager::appear_enemy_by_event(
		const godot::String &p_battler_id,
		int32_t p_slot_index_1based) {
	const godot::String clean_id = p_battler_id.strip_edges();
	if (clean_id.is_empty() || !battler_database.is_valid()) {
		return godot::Ref<BattlerState>();
	}
	const godot::Ref<BattlerData> enemy_data = battler_database->get_battler_by_id(clean_id);
	if (!enemy_data.is_valid()) {
		return godot::Ref<BattlerState>();
	}
	const int32_t cap = std::clamp(max_enemy_count, 1, EnemyTroopData::MAX_TROOP_ENEMIES);
	if (count_alive_enemies() >= cap) {
		return godot::Ref<BattlerState>();
	}

	int32_t resolved_slot = -1;
	if (p_slot_index_1based <= 0) {
		resolved_slot = find_first_free_enemy_troop_slot();
		if (resolved_slot < 0) {
			return godot::Ref<BattlerState>();
		}
	} else if (p_slot_index_1based <= EnemyTroopData::MAX_TROOP_ENEMIES) {
		resolved_slot = p_slot_index_1based - 1;
		for (const auto &b : battlers) {
			if (b.is_valid() && b->get_team() == BATTLE_TEAM_ENEMY && b->is_alive() && !b->is_escaped() && b->get_troop_slot_index() == resolved_slot) {
				// 指定スロットが既に生存敵で埋まっている場合は安全にスルー
				return godot::Ref<BattlerState>();
			}
		}
	} else {
		return godot::Ref<BattlerState>();
	}

	remove_ko_enemies_in_slot_for_overwrite(resolved_slot);
	godot::Ref<BattlerState> spawned;
	spawned.instantiate();
	spawned->initialize_from_data(enemy_data, next_instance_id_seq++, BATTLE_TEAM_ENEMY);
	const int32_t spawned_lv = resolve_enemy_spawn_level(enemy_data, 0, godot::String());
	spawned->set_battle_difficulty(get_active_battle_difficulty());
	spawned->set_game_system_database(game_system_database);
	spawned->set_battle_field_status(active_battle_field_status);
	spawned->set_level_direct(spawned_lv, true);
	spawned->full_recover();
	spawned->set_troop_slot_index(resolved_slot);
	apply_initial_equipment_and_auto_statuses(spawned, enemy_data);
	battlers.push_back(spawned);
	apply_formations_to_battlers();
	last_known_alive_by_battler[spawned->get_instance_id()] = spawned->is_alive();
	emit_signal("battler_status_changed", spawned->get_instance_id(), spawned);
	return spawned;
}

bool BattleManager::transform_enemy_by_event(
		int32_t p_enemy_index_1based,
		const godot::String &p_new_battler_id,
		int32_t p_hp_mp_mode) {
	const godot::String clean_id = p_new_battler_id.strip_edges();
	if (clean_id.is_empty() || !battler_database.is_valid()) {
		return false;
	}
	const godot::Ref<BattlerState> target = find_battler_by_team_and_index(BATTLE_TEAM_ENEMY, p_enemy_index_1based, true);
	if (!target.is_valid() || !target->is_alive()) {
		return false;
	}
	const godot::Ref<BattlerData> trans_data = battler_database->get_battler_by_id(clean_id);
	if (!trans_data.is_valid()) {
		return false;
	}
	const godot::TypedArray<SkillData> new_skills = resolve_skills_for_battler(
			trans_data,
			trans_data->get_level(),
			godot::PackedStringArray());
	target->transform_to(trans_data, p_hp_mp_mode, new_skills);
	apply_formations_to_battlers();
	refresh_alive_tracking_and_emit_ko();
	emit_signal("battler_status_changed", target->get_instance_id(), target);
	return true;
}

bool BattleManager::enqueue_forced_action(
		int32_t p_actor_team,
		int32_t p_actor_index_1based,
		const godot::String &p_skill_id,
		int32_t p_target_mode,
		int32_t p_target_index_1based,
		int32_t p_target_team) {
	const godot::Ref<BattlerState> actor = find_battler_by_team_and_index(p_actor_team, p_actor_index_1based, true);
	if (!actor.is_valid() || !actor->is_alive() || actor->is_escaped()) {
		return false;
	}
	const godot::String clean_skill_id = p_skill_id.strip_edges();
	ForcedActionEntry entry;
	entry.actor_id = actor->get_instance_id();
	entry.action_kind = clean_skill_id.is_empty()
			? EnemyActionPattern::ENEMY_ACTION_ATTACK
			: EnemyActionPattern::ENEMY_ACTION_SKILL;
	entry.skill_id = clean_skill_id;
	entry.target_mode = std::clamp(p_target_mode, 0, 2);
	entry.target_team = p_target_team;
	entry.target_index_1based = std::clamp(p_target_index_1based, 1, EnemyTroopData::MAX_TROOP_ENEMIES);
	forced_action_queue.push_back(entry);
	return true;
}

bool BattleManager::enqueue_forced_action_ex(
		int32_t p_actor_team,
		int32_t p_actor_index_1based,
		const godot::Dictionary &p_action_params) {
	const godot::Ref<BattlerState> actor = find_battler_by_team_and_index(p_actor_team, p_actor_index_1based, true);
	if (!actor.is_valid() || !actor->is_alive() || actor->is_escaped()) {
		return false;
	}
	const godot::String clean_skill_id = p_action_params.has("skill_id")
			? godot::String(p_action_params["skill_id"]).strip_edges()
			: godot::String();
	int32_t action_kind = p_action_params.has("action_kind")
			? static_cast<int32_t>(p_action_params["action_kind"])
			: (clean_skill_id.is_empty() ? EnemyActionPattern::ENEMY_ACTION_ATTACK : EnemyActionPattern::ENEMY_ACTION_SKILL);
	action_kind = std::clamp(
			action_kind,
			static_cast<int32_t>(EnemyActionPattern::ENEMY_ACTION_ATTACK),
			static_cast<int32_t>(EnemyActionPattern::ENEMY_ACTION_TRANSFORM));

	const bool is_enemy_only = (action_kind == EnemyActionPattern::ENEMY_ACTION_ESCAPE ||
			action_kind == EnemyActionPattern::ENEMY_ACTION_SUMMON ||
			action_kind == EnemyActionPattern::ENEMY_ACTION_TRANSFORM);
	if (is_enemy_only && actor->get_team() != BATTLE_TEAM_ENEMY) {
		return false;
	}

	ForcedActionEntry entry;
	entry.actor_id = actor->get_instance_id();
	entry.action_kind = action_kind;
	entry.skill_id = clean_skill_id;
	entry.target_mode = p_action_params.has("target_mode")
			? std::clamp(static_cast<int32_t>(p_action_params["target_mode"]), 0, 2)
			: 0;
	entry.target_team = p_action_params.has("target_team")
			? static_cast<int32_t>(p_action_params["target_team"])
			: -1;
	entry.target_index_1based = p_action_params.has("target_index_1based")
			? std::clamp(static_cast<int32_t>(p_action_params["target_index_1based"]), 1, EnemyTroopData::MAX_TROOP_ENEMIES)
			: 1;
	entry.summon_battler_id = p_action_params.has("summon_battler_id")
			? godot::String(p_action_params["summon_battler_id"]).strip_edges()
			: godot::String();
	entry.summon_exp_reduction_rate = p_action_params.has("summon_exp_reduction_rate")
			? std::clamp(static_cast<double>(p_action_params["summon_exp_reduction_rate"]), 0.0, 1.0)
			: 0.0;
	entry.summon_gold_reduction_rate = p_action_params.has("summon_gold_reduction_rate")
			? std::clamp(static_cast<double>(p_action_params["summon_gold_reduction_rate"]), 0.0, 1.0)
			: 0.0;
	entry.summon_disable_drop = p_action_params.has("summon_disable_drop")
			? static_cast<bool>(p_action_params["summon_disable_drop"])
			: false;
	entry.summon_disable_steal = p_action_params.has("summon_disable_steal")
			? static_cast<bool>(p_action_params["summon_disable_steal"])
			: false;
	entry.summon_disable_item_morph = p_action_params.has("summon_disable_item_morph")
			? static_cast<bool>(p_action_params["summon_disable_item_morph"])
			: false;
	entry.transform_battler_id = p_action_params.has("transform_battler_id")
			? godot::String(p_action_params["transform_battler_id"]).strip_edges()
			: godot::String();
	entry.transform_hp_mp_mode = p_action_params.has("transform_hp_mp_mode")
			? std::clamp(static_cast<int32_t>(p_action_params["transform_hp_mp_mode"]), 0, 2)
			: static_cast<int32_t>(EnemyActionPattern::TRANSFORM_KEEP_VALUE);

	forced_action_queue.push_back(entry);
	return true;
}

godot::PackedInt32Array BattleManager::resolve_forced_action_target_ids(
		const godot::Ref<BattlerState> &p_actor,
		int32_t p_target_scope,
		const ForcedActionEntry &p_entry) {
	godot::PackedInt32Array ids;
	if (!p_actor.is_valid()) {
		return ids;
	}

	if (p_target_scope == TARGET_SCOPE_SELF) {
		ids.push_back(p_actor->get_instance_id());
		return ids;
	}
	if (p_target_scope == TARGET_SCOPE_ALL_ENEMIES ||
			p_target_scope == TARGET_SCOPE_ALL_ALLIES ||
			p_target_scope == TARGET_SCOPE_ALL_ALLIES_EXCEPT_SELF ||
			p_target_scope == TARGET_SCOPE_ALL_BOTH ||
			p_target_scope == TARGET_SCOPE_ALL_BOTH_EXCEPT_SELF ||
			p_target_scope == TARGET_SCOPE_SELF_AND_ALL_ENEMIES) {
		// 全体系スコープは空配列を渡して resolve_targets に任せる
		return ids;
	}

	const bool is_ally_scope = (p_target_scope == TARGET_SCOPE_SINGLE_ALLY ||
			p_target_scope == TARGET_SCOPE_RANDOM_ALLY ||
			p_target_scope == TARGET_SCOPE_SINGLE_ALLY_EXCEPT_SELF);
	const int32_t actor_team = p_actor->get_team();
	const int32_t default_target_team = is_ally_scope
			? actor_team
			: (actor_team == BATTLE_TEAM_PLAYER ? BATTLE_TEAM_ENEMY : BATTLE_TEAM_PLAYER);
	const int32_t desired_team = (p_entry.target_team == BATTLE_TEAM_PLAYER || p_entry.target_team == BATTLE_TEAM_ENEMY)
			? p_entry.target_team
			: default_target_team;

	auto is_valid_candidate = [&](const godot::Ref<BattlerState> &cand) -> bool {
		if (!cand.is_valid() || !cand->is_alive() || cand->is_escaped()) {
			return false;
		}
		if (p_target_scope == TARGET_SCOPE_SINGLE_ALLY_EXCEPT_SELF && cand->get_instance_id() == p_actor->get_instance_id()) {
			return false;
		}
		return true;
	};

	if (p_entry.target_mode == 0) {
		// 0: ラストターゲット（行動者固有 → 全体直前ターゲットの順に参照）
		int32_t last_tid = -1;
		const auto it = last_target_id_by_battler.find(p_actor->get_instance_id());
		if (it != last_target_id_by_battler.end()) {
			last_tid = it->second;
		} else {
			last_tid = last_target_id_global;
		}
		if (last_tid >= 0) {
			const godot::Ref<BattlerState> last_target = find_battler_internal(last_tid);
			if (is_valid_candidate(last_target) && last_target->get_team() == desired_team) {
				ids.push_back(last_target->get_instance_id());
				return ids;
			}
		}
	} else if (p_entry.target_mode == 2) {
		// 2: 個別指定（1〜10）
		const godot::Ref<BattlerState> picked = find_battler_by_team_and_index(desired_team, p_entry.target_index_1based, true);
		if (is_valid_candidate(picked)) {
			ids.push_back(picked->get_instance_id());
			return ids;
		}
	}

	// 1: ランダム、またはラストターゲット／個別指定が無効時の安全フォールバック
	std::vector<int32_t> pool;
	for (const auto &b : battlers) {
		if (is_valid_candidate(b) && b->get_team() == desired_team) {
			pool.push_back(b->get_instance_id());
		}
	}
	if (!pool.empty()) {
		const size_t ridx = static_cast<size_t>(calculator.roll_int_range(0, static_cast<int32_t>(pool.size()) - 1));
		ids.push_back(pool[ridx]);
	}
	return ids;
}

bool BattleManager::try_pop_and_start_forced_action() {
	if (is_executing_forced_action) {
		return false;
	}
	while (!forced_action_queue.empty()) {
		const ForcedActionEntry entry = forced_action_queue.front();
		forced_action_queue.pop_front();

		const godot::Ref<BattlerState> actor = find_battler_internal(entry.actor_id);
		if (!actor.is_valid() || !actor->is_alive() || actor->is_escaped()) {
			continue;
		}

		godot::Ref<BattleAction> action;
		const int32_t kind = entry.action_kind;
		const bool is_enemy_only = (kind == EnemyActionPattern::ENEMY_ACTION_ESCAPE ||
				kind == EnemyActionPattern::ENEMY_ACTION_SUMMON ||
				kind == EnemyActionPattern::ENEMY_ACTION_TRANSFORM);
		if (is_enemy_only && actor->get_team() != BATTLE_TEAM_ENEMY) {
			continue;
		}

		if (kind == EnemyActionPattern::ENEMY_ACTION_ATTACK) {
			const godot::PackedInt32Array targets = resolve_forced_action_target_ids(actor, TARGET_SCOPE_SINGLE_ENEMY, entry);
			if (targets.is_empty()) {
				continue;
			}
			action.instantiate();
			action->set_action_type(ACTION_TYPE_ATTACK);
			action->set_damage_type(DAMAGE_TYPE_PHYSICAL);
			action->set_target_scope(TARGET_SCOPE_SINGLE_ENEMY);
			action->set_actor_id(actor->get_instance_id());
			action->set_affected_by_weapon(true);
			action->set_repeat_by_weapon_count(true);
			action->set_action_name(godot::String::utf8("攻撃"));
			action->set_target_ids(targets);
			action->set_power_multiplier(1.0);
		} else if (kind == EnemyActionPattern::ENEMY_ACTION_SKILL) {
			if (entry.skill_id.is_empty() || !skill_database.is_valid()) {
				continue;
			}
			const godot::Ref<SkillData> skill = skill_database->get_skill_by_id(entry.skill_id);
			if (!skill.is_valid() || skill->get_action_type() == ACTION_TYPE_PASSIVE) {
				continue;
			}
			const int32_t scope = skill->get_target_scope();
			const godot::PackedInt32Array targets = resolve_forced_action_target_ids(actor, scope, entry);
			action = skill->to_battle_action(actor->get_instance_id(), targets);
			if (!action.is_valid()) {
				continue;
			}
			// ラストターゲット／個別指定で対象IDを解決済みの場合はランダム単体スコープを単体化
			if (!targets.is_empty() && entry.target_mode != 1) {
				const int32_t orig_scope = action->get_target_scope();
				if (orig_scope == TARGET_SCOPE_RANDOM_ENEMY) {
					action->set_target_scope(TARGET_SCOPE_SINGLE_ENEMY);
				} else if (orig_scope == TARGET_SCOPE_RANDOM_ALLY) {
					action->set_target_scope(TARGET_SCOPE_SINGLE_ALLY);
				}
			}
		} else {
			// 待機 / 防御 / 逃げる / 仲間を呼ぶ / 変身 は既存の敵行動パターン生成ロジックを再利用
			godot::Ref<EnemyActionPattern> temp_pat;
			temp_pat.instantiate();
			temp_pat->set_action_kind(kind);
			temp_pat->set_summon_battler_id(entry.summon_battler_id);
			temp_pat->set_summon_exp_reduction_rate(entry.summon_exp_reduction_rate);
			temp_pat->set_summon_gold_reduction_rate(entry.summon_gold_reduction_rate);
			temp_pat->set_summon_disable_drop(entry.summon_disable_drop);
			temp_pat->set_summon_disable_steal(entry.summon_disable_steal);
			temp_pat->set_summon_disable_item_morph(entry.summon_disable_item_morph);
			temp_pat->set_transform_battler_id(entry.transform_battler_id);
			temp_pat->set_transform_hp_mp_mode(entry.transform_hp_mp_mode);
			bool executable = false;
			action = build_enemy_action_from_pattern(actor, temp_pat, executable);
			if (!executable || !action.is_valid()) {
				continue;
			}
		}

		if (!action.is_valid()) {
			continue;
		}

		// 元の行動者・連続行動回数を退避して割り込み実行へ遷移
		saved_active_actor_id = active_actor_id;
		saved_remaining_actions = remaining_actions_for_actor;
		saved_action_ordinal = current_actor_action_ordinal;
		is_executing_forced_action = true;
		active_actor_id = actor->get_instance_id();
		pending_action = action;
		pre_action_notified = false;
		change_state(BATTLE_STATE_EXECUTE_ACTION);
		handle_execute_action();
		return true;
	}
	return false;
}

void BattleManager::restore_after_forced_action() {
	is_executing_forced_action = false;
	active_actor_id = saved_active_actor_id;
	remaining_actions_for_actor = saved_remaining_actions;
	current_actor_action_ordinal = saved_action_ordinal;
	saved_active_actor_id = -1;
	saved_remaining_actions = 0;
	saved_action_ordinal = 1;
}

bool BattleManager::process_forced_action_if_ready() {
	if (current_state == BATTLE_STATE_VICTORY ||
			current_state == BATTLE_STATE_DEFEAT ||
			current_state == BATTLE_STATE_ESCAPED ||
			current_state == BATTLE_STATE_DRAW ||
			current_state == BATTLE_STATE_ABORTED ||
			current_state == BATTLE_STATE_IDLE) {
		return false;
	}
	if (current_state == BATTLE_STATE_EXECUTE_ACTION || current_state == BATTLE_STATE_WAIT_FOR_PRESENTATION) {
		return false;
	}
	return try_pop_and_start_forced_action();
}

int32_t BattleManager::get_forced_action_queue_size() const {
	return static_cast<int32_t>(forced_action_queue.size());
}

void BattleManager::clear_forced_action_queue() {
	forced_action_queue.clear();
}

int32_t BattleManager::get_last_target_id(int32_t p_actor_id) const {
	if (p_actor_id >= 0) {
		const auto it = last_target_id_by_battler.find(p_actor_id);
		if (it != last_target_id_by_battler.end()) {
			return it->second;
		}
	}
	return last_target_id_global;
}

} // namespace hrpg
