#include "battle_manager.h"

#include <algorithm>
#include <cmath>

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

	ClassDB::bind_method(D_METHOD("set_can_escape", "can_escape"), &BattleManager::set_can_escape);
	ClassDB::bind_method(D_METHOD("get_can_escape"), &BattleManager::get_can_escape);
	ADD_PROPERTY(
			PropertyInfo(Variant::BOOL, "can_escape"),
			"set_can_escape",
			"get_can_escape");

	ClassDB::bind_method(D_METHOD("set_is_test_battle", "is_test_battle"), &BattleManager::set_is_test_battle);
	ClassDB::bind_method(D_METHOD("get_is_test_battle"), &BattleManager::get_is_test_battle);
	ADD_PROPERTY(
			PropertyInfo(Variant::BOOL, "is_test_battle"),
			"set_is_test_battle",
			"get_is_test_battle");

	ClassDB::bind_method(D_METHOD("set_party_resources", "gold", "inventory", "enforce"), &BattleManager::set_party_resources, DEFVAL(true));
	ClassDB::bind_method(D_METHOD("get_party_gold"), &BattleManager::get_party_gold);
	ClassDB::bind_method(D_METHOD("get_party_inventory"), &BattleManager::get_party_inventory);
	ClassDB::bind_method(D_METHOD("clear_party_resources"), &BattleManager::clear_party_resources);
	ClassDB::bind_method(D_METHOD("set_runtime_flags", "flags"), &BattleManager::set_runtime_flags);
	ClassDB::bind_method(D_METHOD("get_runtime_flags"), &BattleManager::get_runtime_flags);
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
	ClassDB::bind_method(D_METHOD("attempt_escape", "actor_id"), &BattleManager::attempt_escape, DEFVAL(-1));
	ClassDB::bind_method(D_METHOD("notify_presentation_finished"), &BattleManager::notify_presentation_finished);

	// 照会メソッド
	ClassDB::bind_method(D_METHOD("get_current_state"), &BattleManager::get_current_state);
	ClassDB::bind_method(D_METHOD("get_turn_number"), &BattleManager::get_turn_number);
	ClassDB::bind_method(D_METHOD("get_active_actor_id"), &BattleManager::get_active_actor_id);
	ClassDB::bind_method(D_METHOD("get_battler_state", "battler_id"), &BattleManager::get_battler_state);
	ClassDB::bind_method(D_METHOD("get_all_battler_states"), &BattleManager::get_all_battler_states);
	ClassDB::bind_method(D_METHOD("get_alive_battler_ids", "team"), &BattleManager::get_alive_battler_ids);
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

	BIND_CONSTANT(BATTLE_TEAM_PLAYER);
	BIND_CONSTANT(BATTLE_TEAM_ENEMY);

	// Signal 定義（Godot UI・演出層との疎結合インターフェース）
	ADD_SIGNAL(MethodInfo("battle_started", PropertyInfo(Variant::INT, "mode")));
	ADD_SIGNAL(MethodInfo(
			"state_changed",
			PropertyInfo(Variant::INT, "old_state"),
			PropertyInfo(Variant::INT, "new_state")));
	ADD_SIGNAL(MethodInfo("turn_started", PropertyInfo(Variant::INT, "turn_number")));
	ADD_SIGNAL(MethodInfo(
			"command_requested",
			PropertyInfo(Variant::INT, "actor_id"),
			PropertyInfo(Variant::OBJECT, "actor_state", PROPERTY_HINT_NONE, "", PROPERTY_USAGE_DEFAULT, "BattlerState")));
	ADD_SIGNAL(MethodInfo("action_executed", PropertyInfo(Variant::DICTIONARY, "result")));
	ADD_SIGNAL(MethodInfo(
			"battler_status_changed",
			PropertyInfo(Variant::INT, "battler_id"),
			PropertyInfo(Variant::OBJECT, "state", PROPERTY_HINT_NONE, "", PROPERTY_USAGE_DEFAULT, "BattlerState")));
	ADD_SIGNAL(MethodInfo(
			"atb_updated",
			PropertyInfo(Variant::PACKED_INT32_ARRAY, "battler_ids"),
			PropertyInfo(Variant::PACKED_FLOAT64_ARRAY, "gauges")));
	ADD_SIGNAL(MethodInfo("experience_awarded", PropertyInfo(Variant::DICTIONARY, "summary")));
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

void BattleManager::rebuild_timeline() {
	if (battle_mode == BATTLE_MODE_ATB) {
		timeline = std::make_unique<AtbTimeline>();
	} else {
		timeline = std::make_unique<TurnBasedTimeline>();
	}
	timeline->initialize(battlers);
}

godot::TypedArray<SkillData> BattleManager::resolve_skills_for_battler(
		const godot::Ref<BattlerData> &p_data,
		int32_t p_level,
		const godot::PackedStringArray &p_extra_skill_ids) const {
	godot::TypedArray<SkillData> resolved;
	if (!p_data.is_valid()) {
		return resolved;
	}

	auto push_unique_skill = [&resolved](const godot::Ref<SkillData> &p_skill) {
		if (!p_skill.is_valid()) {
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

		// 2. 敵用（および味方の旧 skill_ids 後方互換）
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
			if (eq.is_valid() && !p_state->equip_item(slot_id, eq)) {
				deferred.emplace_back(slot_id, eq);
			}
		}
		// 他装備による武器スロット解放が必要な装備を2パス目で再試行
		for (const auto &item : deferred) {
			p_state->equip_item(item.first, item.second);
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
	for (const auto &b : battlers) {
		if (b.is_valid()) {
			const godot::PackedStringArray removed = b->remove_statuses_on_battle_end();
			if (!removed.is_empty()) {
				emit_signal("battler_status_changed", b->get_instance_id(), b);
			}
		}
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
				return p_actor->get_display_name() + " は " + ally->get_display_name() + " をかばう態勢に入った！";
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
				return p_actor->get_display_name() + " は味方全体をかばう態勢に入った！";
			}
			break;
		}
		case COVER_TYPE_SINGLE_ALLY_COVERS_SELF: {
			const godot::Ref<BattlerState> ally = pick_first_target_in_team(ally_team, true);
			if (ally.is_valid()) {
				register_pair(ally->get_instance_id(), actor_id);
				return ally->get_display_name() + " は " + p_actor->get_display_name() + " をかばうことになった！";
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
					return ally->get_display_name() + " は仲間の盾となってかばうことになった！";
				}
			}
			break;
		}
		case COVER_TYPE_SINGLE_ENEMY_COVERS_SELF: {
			const godot::Ref<BattlerState> enemy = pick_first_target_in_team(enemy_team, false);
			if (enemy.is_valid()) {
				register_pair(enemy->get_instance_id(), actor_id);
				return enemy->get_display_name() + " を盾にして " + p_actor->get_display_name() + " をかばわせた！";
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
					return enemy->get_display_name() + " を盾にして味方全体をかばわせた！";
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
		return b.is_valid() && (allow_dead || b->is_alive());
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
	for (const auto &b : battlers) {
		if (b.is_valid()) {
			b->set_current_turn_context(turn_number);
		}
	}
	if (timeline) {
		timeline->start_round(battlers);
	}
	emit_signal("turn_started", turn_number);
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
			forced->set_action_name("行動不能");
			forced->set_use_message("%2 は動けない！");
			break;
		case ACTION_RESTRICTION_ATTACK_SELF:
			forced->set_action_type(ACTION_TYPE_ATTACK);
			forced->set_damage_type(DAMAGE_TYPE_PHYSICAL);
			forced->set_target_scope(TARGET_SCOPE_SELF);
			forced->set_action_name("自傷攻撃");
			forced->set_use_message("%2 は自分自身を攻撃してしまった！");
			break;
		case ACTION_RESTRICTION_ATTACK_ALLY:
			forced->set_action_type(ACTION_TYPE_ATTACK);
			forced->set_damage_type(DAMAGE_TYPE_PHYSICAL);
			forced->set_target_scope(TARGET_SCOPE_RANDOM_ALLY);
			forced->set_action_name("味方への攻撃");
			forced->set_use_message("%2 は味方へ攻撃した！");
			break;
		case ACTION_RESTRICTION_ATTACK_ANY:
			forced->set_action_type(ACTION_TYPE_ATTACK);
			forced->set_damage_type(DAMAGE_TYPE_PHYSICAL);
			forced->set_target_scope(TARGET_SCOPE_RANDOM_BOTH);
			forced->set_action_name("混乱攻撃");
			forced->set_use_message("%2 は見境なく攻撃した！");
			break;
		case ACTION_RESTRICTION_ATTACK_ENEMY:
		default:
			forced->set_action_type(ACTION_TYPE_ATTACK);
			forced->set_damage_type(DAMAGE_TYPE_PHYSICAL);
			forced->set_target_scope(TARGET_SCOPE_RANDOM_ENEMY);
			forced->set_action_name("暴走攻撃");
			forced->set_use_message("%2 は暴走して敵を攻撃した！");
			break;
	}

	pending_action = forced;
	change_state(BATTLE_STATE_EXECUTE_ACTION);
	return true;
}

void BattleManager::handle_timeline_tick(double p_delta) {
	if (!timeline) {
		rebuild_timeline();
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
			remaining_actions_for_actor = calculator.roll_action_count(actor);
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
		change_state(BATTLE_STATE_TURN_START);
	}
}

void BattleManager::handle_wait_for_command(double /*p_delta*/) {
	// 仕様: ATB 制においてコマンド入力中は ATB ゲージの増加を停止する
}

void BattleManager::handle_execute_action() {
	const godot::Ref<BattlerState> actor = find_battler_internal(active_actor_id);
	if (!actor.is_valid() || !actor->is_alive() || !pending_action.is_valid()) {
		if (timeline && actor.is_valid()) {
			timeline->on_action_completed(actor);
		}
		pending_action.unref();
		active_actor_id = -1;
		remaining_actions_for_actor = 0;
		change_state(BATTLE_STATE_CHECK_BATTLE_END);
		return;
	}

	bool aoe_expanded = false;
	const int32_t effective_scope = resolve_effective_scope(actor, pending_action, aoe_expanded);
	const std::vector<godot::Ref<BattlerState>> targets = resolve_targets(actor, pending_action, effective_scope);

	ActionExecuteContext exec_ctx;
	exec_ctx.element_db = element_database;
	if (enforce_party_resources) {
		exec_ctx.party_gold = &party_gold;
		exec_ctx.party_inventory = &party_inventory;
	}
	if (!runtime_flags.is_empty()) {
		exec_ctx.runtime_flags = &runtime_flags;
	}
	exec_ctx.resolve_cover_fn = [this](const godot::Ref<BattlerState> &p_orig, int32_t &r_red) {
		return resolve_cover_for_target(p_orig, r_red);
	};

	ActionExecutionResult exec_result = calculator.execute_action(
			actor,
			pending_action,
			targets,
			status_effect_database,
			turn_number,
			condition_database,
			tag_condition_database,
			effective_scope,
			exec_ctx);
	exec_result.aoe_expanded = aoe_expanded;
	exec_result.restricted_action_mode = pending_restricted_mode;
	pending_restricted_mode = ACTION_RESTRICTION_NONE;

	// 行動が成功しかばう種別が設定されている場合はかばう効果を登録
	if (exec_result.succeeded && pending_action->get_cover_type() != COVER_TYPE_NONE) {
		exec_result.applied_cover_summary = apply_cover_effect_from_action(actor, pending_action, targets);
	}

	if (remaining_actions_for_actor > 0) {
		--remaining_actions_for_actor;
	}
	const bool will_continue_multi_action = (remaining_actions_for_actor > 0 && actor->is_alive());
	exec_result.remaining_actions = will_continue_multi_action ? remaining_actions_for_actor : 0;

	if (!will_continue_multi_action) {
		// 全行動完了時（または行動不能時）に自動回復/継続ダメージと状態異常ターン経過を実行
		if (actor->is_alive()) {
			bool regen_auto_revived = false;
			std::vector<godot::Ref<StatusEffectData>> regen_removed;
			actor->apply_turn_end_regeneration_detailed(
					exec_result.actor_regen_hp_delta,
					exec_result.actor_regen_mp_delta,
					regen_auto_revived,
					regen_removed);
			if (!regen_removed.empty()) {
				calculator.handle_removed_statuses(
						actor,
						actor,
						regen_removed,
						false,
						status_effect_database,
						exec_result.self_applied_status_names,
						exec_result.self_applied_status_turns,
						exec_result.status_messages,
						regen_auto_revived,
						0);
			}
		}
		if (actor->is_alive()) {
			std::vector<godot::Ref<StatusEffectData>> expired_statuses;
			std::vector<godot::String> persist_msgs;
			exec_result.expired_modifiers = actor->tick_modifiers_on_turn_end_detailed(expired_statuses, persist_msgs);
			for (const auto &pm : persist_msgs) {
				exec_result.status_messages.push_back(pm);
			}
			if (!expired_statuses.empty()) {
				bool exp_auto_rev = false;
				calculator.handle_removed_statuses(
						actor,
						actor,
						expired_statuses,
						false,
						status_effect_database,
						exec_result.self_applied_status_names,
						exec_result.self_applied_status_turns,
						exec_result.status_messages,
						exp_auto_rev,
						0);
			}
			actor->tick_cooldowns_on_turn_end();
		}
		tick_covers_on_actor_turn_end(actor->get_instance_id());
		if (timeline) {
			timeline->on_action_completed(actor);
		}
		active_actor_id = -1;
		remaining_actions_for_actor = 0;
	}

	// 行動結果およびステータス変更を Godot 側へ通知
	emit_signal("action_executed", convert_execution_result_to_dict(exec_result));
	emit_signal("battler_status_changed", actor->get_instance_id(), actor);
	for (const auto &target_effect : exec_result.target_results) {
		if (target_effect.target_id == actor->get_instance_id()) {
			continue;
		}
		const godot::Ref<BattlerState> target_state = find_battler_internal(target_effect.target_id);
		if (target_state.is_valid()) {
			emit_signal("battler_status_changed", target_state->get_instance_id(), target_state);
		}
	}

	pending_action.unref();

	change_state(BATTLE_STATE_WAIT_FOR_PRESENTATION);
	if (auto_finish_presentation) {
		notify_presentation_finished();
	}
}

void BattleManager::handle_check_battle_end() {
	const bool party_alive = has_alive_battler_in_team(BATTLE_TEAM_PLAYER);
	const bool enemy_alive = has_alive_battler_in_team(BATTLE_TEAM_ENEMY);

	if (!enemy_alive) {
		// 勝利時：撃破した敵のレベル成長込み獲得経験値・獲得金額を集計し、味方の増加率を適用して配分
		int32_t base_exp = 0;
		int32_t base_gold = 0;
		for (const auto &battler : battlers) {
			if (battler.is_valid() && battler->get_team() == BATTLE_TEAM_ENEMY) {
				base_exp += battler->get_effective_reward_exp();
				base_gold += battler->get_effective_reward_gold();
			}
		}

		double exp_bonus_rate = 0.0;
		double gold_bonus_rate = 0.0;
		for (const auto &battler : battlers) {
			if (battler.is_valid() && battler->get_team() == BATTLE_TEAM_PLAYER && battler->is_alive()) {
				exp_bonus_rate += battler->get_effective_exp_gain_bonus_rate();
				gold_bonus_rate += battler->get_effective_gold_gain_bonus_rate();
			}
		}

		const int32_t total_exp = std::max(0, static_cast<int32_t>(std::lround(static_cast<double>(base_exp) * std::max(0.1, 1.0 + exp_bonus_rate))));
		const int32_t total_gold = std::max(0, static_cast<int32_t>(std::lround(static_cast<double>(base_gold) * std::max(0.1, 1.0 + gold_bonus_rate))));

		if (total_exp > 0 || total_gold > 0) {
			godot::Dictionary summary;
			summary["base_exp"] = base_exp;
			summary["exp_bonus_rate"] = exp_bonus_rate;
			summary["total_exp"] = total_exp;
			summary["base_gold"] = base_gold;
			summary["gold_bonus_rate"] = gold_bonus_rate;
			summary["total_gold"] = total_gold;
			godot::Array level_ups;
			for (const auto &battler : battlers) {
				if (battler.is_valid() && battler->get_team() == BATTLE_TEAM_PLAYER && battler->is_alive()) {
					const int32_t gained_lv = battler->gain_experience(total_exp);
					if (gained_lv > 0) {
						battler->set_resolved_skills(
								resolve_skills_for_battler(battler->get_source_data(), battler->get_level(), battler->get_equipment_granted_skill_ids()),
								false);
						godot::Dictionary lv_info;
						lv_info["battler_id"] = battler->get_instance_id();
						lv_info["display_name"] = battler->get_display_name();
						lv_info["new_level"] = battler->get_level();
						lv_info["levels_gained"] = gained_lv;
						level_ups.push_back(lv_info);
					}
					emit_signal("battler_status_changed", battler->get_instance_id(), battler);
				}
			}
			summary["level_ups"] = level_ups;
			emit_signal("experience_awarded", summary);
		}

		apply_battle_end_status_removals();
		active_actor_id = -1;
		remaining_actions_for_actor = 0;
		change_state(BATTLE_STATE_VICTORY);
		emit_signal("battle_ended", BATTLE_STATE_VICTORY);
		return;
	}
	if (!party_alive) {
		apply_battle_end_status_removals();
		active_actor_id = -1;
		remaining_actions_for_actor = 0;
		change_state(BATTLE_STATE_DEFEAT);
		emit_signal("battle_ended", BATTLE_STATE_DEFEAT);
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
		change_state(BATTLE_STATE_TURN_START);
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
	dict["action_name"] = p_result.action_name;
	dict["use_message"] = p_result.use_message;
	dict["activation_count"] = p_result.activation_count;
	dict["actor_hp_delta"] = p_result.actor_hp_delta;
	dict["actor_mp_delta"] = p_result.actor_mp_delta;
	dict["actor_tp_delta"] = p_result.actor_tp_delta;
	dict["actor_gold_delta"] = p_result.actor_gold_delta;
	dict["consumed_items"] = p_result.consumed_items;
	dict["actor_regen_hp_delta"] = p_result.actor_regen_hp_delta;
	dict["actor_regen_mp_delta"] = p_result.actor_regen_mp_delta;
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

void BattleManager::set_can_escape(bool p_can_escape) {
	can_escape = p_can_escape;
}

bool BattleManager::get_can_escape() const {
	return can_escape;
}

void BattleManager::set_is_test_battle(bool p_is_test) {
	is_test_battle = p_is_test;
}

bool BattleManager::get_is_test_battle() const {
	return is_test_battle;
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

void BattleManager::clear_party_resources() {
	enforce_party_resources = false;
	party_gold = 0;
	party_inventory.clear();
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
	if (p_skill->get_usable_in_test_only() && !is_test_battle) {
		return false;
	}
	if (!is_skill_visible_for_battler(p_battler_id, p_skill)) {
		return false;
	}
	if (!battler->can_use_skill(p_skill)) {
		return false;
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
	// 味方側の消費所持金・消費アイテム判定
	if (battler->get_team() == BATTLE_TEAM_PLAYER && enforce_party_resources) {
		const int32_t req_gold = battler->get_effective_skill_gold_cost(p_skill, party_gold);
		if (party_gold < req_gold) {
			return false;
		}
		const godot::TypedArray<ItemCostEntry> item_costs = p_skill->get_item_costs();
		if (!item_costs.is_empty()) {
			godot::Dictionary req_map;
			for (int64_t i = 0; i < item_costs.size(); ++i) {
				const godot::Ref<ItemCostEntry> entry = item_costs[i];
				if (!entry.is_valid() || entry->get_item_id().is_empty() || entry->get_count() <= 0) {
					continue;
				}
				const godot::String iid = entry->get_item_id();
				const int32_t prev = req_map.has(iid) ? static_cast<int32_t>(req_map[iid]) : 0;
				req_map[iid] = prev + entry->get_count();
			}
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
	// ガード率発動時のダメージ軽減率（0.5=半減, 1.0=ダメージ無効）を反映
	calculator.set_guard_damage_reduction_rate(game_system_database->get_guard_damage_reduction_rate());
}

void BattleManager::set_random_seed(int32_t p_seed) {
	calculator.set_seed(static_cast<uint32_t>(p_seed));
}

void BattleManager::start_battle(
		const godot::TypedArray<BattlerData> &p_party,
		const godot::TypedArray<BattlerData> &p_enemies) {
	// ゲームシステムDBの最新設定（ターン制 / ATB 制・速度）を反映
	apply_game_system_settings();
	change_state(BATTLE_STATE_INITIALIZING);

	battlers.clear();
	active_covers.clear();
	battlers.reserve(static_cast<size_t>(p_party.size() + p_enemies.size()));
	turn_number = 0;
	active_actor_id = -1;
	remaining_actions_for_actor = 0;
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
		apply_initial_equipment_and_auto_statuses(state, data);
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
		apply_initial_equipment_and_auto_statuses(state, data);
		battlers.push_back(state);
	}

	rebuild_timeline();
	emit_signal("battle_started", battle_mode);

	if (!has_alive_battler_in_team(BATTLE_TEAM_PLAYER) || !has_alive_battler_in_team(BATTLE_TEAM_ENEMY)) {
		change_state(BATTLE_STATE_CHECK_BATTLE_END);
		return;
	}

	change_state(BATTLE_STATE_TURN_START);
}

void BattleManager::start_battle_by_ids(
		const godot::PackedStringArray &p_party_ids,
		const godot::PackedStringArray &p_enemy_ids) {
	if (!battler_database.is_valid()) {
		godot::UtilityFunctions::push_warning("BattleManager: battler_database が設定されていないため start_battle_by_ids を実行できません。");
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
	battlers.reserve(static_cast<size_t>(p_party_states.size() + p_enemies.size()));
	turn_number = 0;
	active_actor_id = -1;
	remaining_actions_for_actor = 0;
	pending_action.unref();

	int32_t next_instance_id = 1;

	// 既存パーティ（マップ上のHP/MP/TP・レベル・経験値・装備・スキル）をそのまま引き継いで戦闘開始
	for (int64_t i = 0; i < p_party_states.size(); ++i) {
		const godot::Ref<BattlerState> state = p_party_states[i];
		if (!state.is_valid()) {
			continue;
		}
		state->prepare_for_battle_start(next_instance_id++);
		state->set_condition_context(condition_database, tag_condition_database, 1);
		state->set_database_context(status_effect_database, element_database);
		state->set_runtime_flags(runtime_flags);
		const godot::Ref<BattlerData> src_data = state->get_source_data();
		if (src_data.is_valid()) {
			state->set_resolved_skills(
					resolve_skills_for_battler(src_data, state->get_level(), state->get_equipment_granted_skill_ids()),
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
		apply_initial_equipment_and_auto_statuses(state, data);
		battlers.push_back(state);
	}

	rebuild_timeline();
	emit_signal("battle_started", battle_mode);

	if (!has_alive_battler_in_team(BATTLE_TEAM_PLAYER) || !has_alive_battler_in_team(BATTLE_TEAM_ENEMY)) {
		change_state(BATTLE_STATE_CHECK_BATTLE_END);
		return;
	}

	change_state(BATTLE_STATE_TURN_START);
}

void BattleManager::reset_battle() {
	battlers.clear();
	active_covers.clear();
	turn_number = 0;
	active_actor_id = -1;
	remaining_actions_for_actor = 0;
	pending_action.unref();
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
	change_state(BATTLE_STATE_EXECUTE_ACTION);
	return true;
}

bool BattleManager::attempt_escape(int32_t p_actor_id) {
	if (current_state != BATTLE_STATE_WAIT_FOR_COMMAND || !can_escape) {
		return false;
	}
	if (p_actor_id >= 0 && p_actor_id != active_actor_id) {
		return false;
	}
	apply_battle_end_status_removals();
	active_actor_id = -1;
	remaining_actions_for_actor = 0;
	pending_action.unref();
	change_state(BATTLE_STATE_ESCAPED);
	emit_signal("battle_ended", BATTLE_STATE_ESCAPED);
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

} // namespace hrpg
